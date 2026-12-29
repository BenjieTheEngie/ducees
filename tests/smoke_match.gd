extends SceneTree

const Rules = preload("res://game/round_rules.gd")
const Closet = preload("res://game/wardrobe.gd")
const Order = preload("res://game/delivery_order.gd")
const Records = preload("res://game/match_records.gd")
const STORE: String = "res://store/StoreGame.tscn"
const MENU: String = "res://ui/main_menu.tscn"
const END: String = "res://ui/end_screen.tscn"
var failures: int = 0
var checks: int = 0
var records_path: String = "user://duckees_match_smoke_" + str(Time.get_ticks_usec()) + ".cfg"


func _initialize() -> void:
	call_deferred("_run")


func check(condition: bool, message: String) -> void:
	checks += 1
	if condition:
		print("PASS: ", message)
	else:
		failures += 1
		push_error("FAIL: " + message)


func wait_scene(path: String) -> bool:
	for i in range(240):
		await process_frame
		if current_scene != null and current_scene.scene_file_path == path:
			return true
	return false


func wait_physics(frames: int) -> void:
	for i in range(frames):
		await physics_frame


func move_test_player(player: CharacterBody3D, position: Vector3) -> void:
	player.global_position = position
	player.velocity = Vector3.ZERO
	player.get_node("CarriageArm/CarriageBody").call("reset_to_player")


func find_pickup(item: StringName) -> Area3D:
	for node in get_nodes_in_group("grocery_pickups"):
		if node is Area3D and node.get("item_id") == item:
			return node as Area3D
	return null


func finish() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(records_path))
	print("Duckees delivery smoke: ", checks - failures, "/", checks, " passed")
	quit(0 if failures == 0 else 1)


func _run() -> void:
	var catalog: Array[StringName] = [&"Milk", &"Eggs", &"Bread", &"Bananas"]
	var order = Order.new()
	order.begin(catalog, 3, 123)
	var first: Array[StringName] = order.required.duplicate()
	check(order.deliver() == 0 and not order.checkout(), "cannot skip collection")
	for item in first:
		check(order.collect(item), "rules accept requested item")
		check(not order.collect(item), "rules reject duplicate")
	check(order.checkout() and order.earnings == 0, "checkout alone pays nothing")
	check(order.deliver() == 0 and order.load_vehicle(), "load van before driving")
	check(order.deliver() == 45 and order.completed_orders == 1, "delivery pays per order")
	check(order.collected.is_empty() and order.required.size() == 3, "next order resets cart")
	var same: bool = true
	for item in order.required:
		if not first.has(item):
			same = false
	check(not same, "new list differs when possible")
	order.finish()
	check(not order.collect(order.required[0]) and order.deliver() == 0, "finished order rejects actions")

	if change_scene_to_file(MENU) != OK or not await wait_scene(MENU):
		check(false, "menu loads")
		finish()
		return
	current_scene.get_node("CenterContainer/MenuContent/ModeOption").select(0)
	current_scene.call("_on_play_pressed")
	if not await wait_scene(STORE):
		check(false, "main match loads")
		finish()
		return
	await wait_physics(8)
	var manager: Node = current_scene.get_node("RoundManager")
	manager.set("match_records_path", records_path)
	check(Closet.pin("royal", records_path), "pin a goal for the result")
	check(get_nodes_in_group("variant_obstacles").size() == 20, "twenty solid cartons")
	var crew := get_nodes_in_group("restock_crew")
	check(crew.size() == 6 and get_nodes_in_group("npc_shoppers").size() == 9, "six new stockers with three existing shoppers")
	var starts := []
	for worker in crew:
		starts.append(worker.position)
	await wait_physics(16)
	for i in range(crew.size()):
		check(crew[i].position.distance_to(starts[i]) > 0.20, "worker moves on restock route %d" % i)
	check(bool(manager.get("timed_match")), "main mode is timed")
	check(int(manager.call("remaining_ms")) > 290000, "five minute countdown starts")
	var player: CharacterBody3D = current_scene.get_node("Level/tmpPlayer")
	var blaster = player.shopper_view.blaster
	var worker = crew[0]
	move_test_player(player,Vector3(6.8,1,10.4))
	worker.position = Vector3(6.8,0.81,6.4)
	current_scene._fire = true
	await wait_physics(3)
	check(blaster.feedback == "Lane clear!" and worker.stun > 0 and worker.collision_layer == 0, "solo shot clears a restocker")
	var left: float = blaster.remaining
	current_scene._fire = true
	await wait_physics(3)
	check(blaster.remaining < left and blaster.remaining > 4.5, "another click cannot bypass recharge")
	worker.reset_route()
	check(worker.collision_layer == 4 and worker.stun == 0, "reset clears staff effects")
	var display: Node = player.get_node("CarriageArm/CarriageBody/InventoryDisplay")
	var bay: Area3D = current_scene.get_node("DeliveryBay/Delivery")
	var dropoff: Area3D = current_scene.get_node("DeliveryBay/Dropoff")
	var hud = current_scene.get_node("HUD/RaceHud")
	check(hud.targets.size() == 3 and hud.targets.has(hud.nearest), "HUD finds the nearest uncollected target")
	var key := InputEventKey.new()
	key.physical_keycode = KEY_M
	key.pressed = true
	hud._unhandled_input(key)
	check(not hud.map_open, "M hides the map")
	key.echo = true
	hud._unhandled_input(key)
	check(not hud.map_open, "repeat key cannot flicker the map")
	key.echo = false
	hud._unhandled_input(key)
	check(hud.map_open, "M restores the map")
	move_test_player(player, bay.global_position)
	await wait_physics(10)
	check(int(manager.get("match_earnings")) == 0, "delivery before checkout does not pay")
	for cycle in range(2):
		var items: Array = manager.get("required_items").duplicate()
		for item in items:
			var pickup: Area3D = find_pickup(StringName(item))
			if pickup == null:
				check(false, "requested product exists")
				continue
			var pos: Vector3 = pickup.closest_face(player.global_position)
			check(hud.targets.get(str(item)) == Vector2(pos.x, pos.z), "seeded pin for " + str(item))
			move_test_player(player, pos)
			await wait_physics(12)
			check(manager.get("collected_items").has(item), "physical pickup: " + str(item))
		check(hud.targets.size() == 2 and hud.targets.has("Checkout 1") and hud.targets.has("Checkout 2"), "either checkout is valid")
		var checkout: Area3D = current_scene.get_node("CheckoutOne")
		move_test_player(player, checkout.global_position)
		await wait_physics(12)
		check(current_scene.scene_file_path == STORE and bool(manager.get("delivery_pending")), "checkout advances to delivery")
		check(hud.nearest == "Load van" and bay.get_node("Marker").visible and not dropoff.get_node("Marker").visible, "only loading is marked")
		check(int(manager.get("match_earnings")) == cycle * 45, "no money until delivery")
		move_test_player(player, bay.global_position)
		await wait_physics(12)
		check(bool(manager.get("driving_delivery")) and bool(player.get("driving_delivery")), "loading switches to drive mode")
		check(hud.nearest == "Drop-off" and dropoff.get_node("Marker").visible and not bay.get_node("Marker").visible, "clear the bay label while driving")
		check(int(manager.get("match_earnings")) == cycle * 45, "loading pays nothing")
		move_test_player(player, dropoff.global_position)
		await wait_physics(12)
		check(int(manager.get("match_earnings")) == (cycle + 1) * 45, "physical delivery awards cash")
		check(not bool(player.get("driving_delivery")), "delivery returns to cart mode")
		check(int(manager.get("completed_orders")) == cycle + 1, "delivery increments orders")
		check(not bool(manager.get("delivery_pending")), "new order starts without scene reset")
		check(manager.get("collected_items").is_empty() and int(display.call("displayed_count")) == 0, "delivery clears cart")
		check(hud.targets.size() == 3 and hud.targets.has(hud.nearest), "HUD resets to next order")
		check(not bool(manager.call("try_delivery")), "cannot repeat payout")

	# Expire with a checked-out but undelivered order: no extra money.
	for item in manager.get("required_items").duplicate():
		manager.call("try_collect", item)
	check(bool(manager.call("try_checkout")), "third order checked out")
	manager.set("match_duration_seconds", 0.0)
	if not await wait_scene(END):
		check(false, "countdown expires to results")
		finish()
		return
	var subtitle: Label = current_scene.get_node("CenterContainer/EndContent/Subtitle")
	check(subtitle.text.contains("$90") and subtitle.text.contains("Orders delivered: 2"), "results show delivered earnings only")
	check(current_scene.record_label.text.contains("$11,910"), "result reflects only banked money toward pinned hat")
	var stats: Dictionary = Records.summary(0, records_path)
	check(int(stats.get("wallet", 0)) == 90 and int(stats.get("best", 0)) == 90, "take-home money persisted once")
	check(int(stats.get("matches", 0)) == 1, "one completed match saved")
	current_scene.call("_on_replay_pressed")
	if not await wait_scene(STORE):
		check(false, "match replay opens store")
		finish()
		return
	await wait_physics(8)
	manager = current_scene.get_node("RoundManager")
	check(bool(manager.get("timed_match")) and int(manager.get("match_earnings")) == 0, "match replay resets score")
	check(get_nodes_in_group("restock_crew").size() == 6 and get_nodes_in_group("variant_obstacles").size() == 20, "replay has no duplicate crew or cases")
	await _rally()
	finish()


func _rally() -> void:
	var district = preload("res://store/district.gd")
	change_scene_to_file(MENU)
	await scene_changed
	current_scene.get_node("CenterContainer/MenuContent/VanRally").pressed.emit()
	await scene_changed
	var game = current_scene
	var van = game.player
	var bay = game.get_node("DeliveryBay")
	var before := Records.summary(0, records_path)
	game.round_manager.match_records_path = records_path
	for stop in range(district.STOPS.size()):
		await wait_physics(6)
		check(van.driving_delivery and bay.available and bay.active_stop == stop, "rally launches with one fresh peel")
		check(bay.get_node("Dropoff").position == district.address(stop), "active address matches route")
		check(not bay.drop(van),"no peel at launch pad")
		van.position = Vector3(6.8,1,33)
		check(bay.drop(van) and not bay.drop(van), "one peel per leg")
		van.position = district.address((stop+1)%7)
		await wait_physics(4)
		check(game.round_manager.completed_orders == stop, "wrong house ignored")
		van.position = district.address(stop)
		if stop < district.STOPS.size()-1:
			await wait_physics(4)
			check(game.round_manager.completed_orders == stop+1, "one rally point per arrival")
	if not await wait_scene(END):
		check(false,"rally reaches results")
		return
	check(current_scene.title.text == "VAN RALLY" and current_scene.subtitle.text.contains("7 stops"), "rally scorecard")
	check(Records.summary(0,records_path)==before, "training leaves the wallet unchanged")
	current_scene.replay_button.pressed.emit()
	await scene_changed
	await wait_physics(5)
	check(current_scene.player.driving_delivery and current_scene.round_manager.completed_orders==0,"rally restarts in the van")
	change_scene_to_file(MENU)
	await scene_changed
	check(not get_meta("van_rally"),"normal shopping restored on exit")
