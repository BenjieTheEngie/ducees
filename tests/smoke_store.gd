extends SceneTree

## Headless integration test for the active, original-asset store.
## Run after --import. The test uses a disposable local records file.
const Rules = preload("res://game/round_rules.gd")
const Records = preload("res://game/round_records.gd")
const MENU: String = "res://ui/main_menu.tscn"
const STORE: String = "res://store/StoreGame.tscn"
const END_SCREEN: String = "res://ui/end_screen.tscn"

var _failures: int = 0
var _checks: int = 0


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, description: String) -> void:
	_checks += 1
	if condition:
		print("PASS: ", description)
	else:
		_failures += 1
		push_error("FAIL: " + description)


func _wait_scene(path: String) -> bool:
	for i in range(180):
		await process_frame
		if current_scene != null and current_scene.scene_file_path == path:
			return true
	return false


func _wait_round() -> Node:
	for i in range(60):
		await physics_frame
		var manager: Node = get_first_node_in_group("shopping_round")
		if manager != null and not manager.get("required_items").is_empty():
			return manager
	return null


func _wait_physics_frames(count: int) -> void:
	for i in range(count):
		await physics_frame


func _find_pickup(item: StringName) -> Area3D:
	for node in get_nodes_in_group("grocery_pickups"):
		if node is Area3D and node.get("item_id") == item:
			return node as Area3D
	return null


func _teleport_test_player(player: CharacterBody3D, position: Vector3) -> void:
	# Only the test harness teleports. Gameplay always uses real movement.
	player.global_position = position
	player.velocity = Vector3.ZERO
	var cart: Node = player.get_node_or_null("CarriageArm/CarriageBody")
	if cart != null:
		cart.call("reset_to_player")


func _run() -> void:
	_check(Rules.format_time(0) == "00:00.0", "zero timer formatting")
	_check(Rules.format_time(59999) == "00:59.9", "minute boundary")
	_check(Rules.format_time(60000) == "01:00.0", "minute rollover")
	_check(Rules.format_time(125999) == "02:05.9", "multi-minute formatting")
	_check(Rules.item_count(0) == 3 and Rules.item_count(1) == 5 and Rules.item_count(2) == 8, "mode item counts")
	_test_records()

	var menu_error: Error = change_scene_to_file(MENU)
	if menu_error != OK or not await _wait_scene(MENU):
		_check(false, "main menu loads")
		_finish()
		return
	_check(true, "main menu loads")
	var menu: Node = current_scene
	var selector: OptionButton = menu.get_node("CenterContainer/MenuContent/ModeOption")
	selector.select(0)
	menu.call("_on_practice_pressed")
	if not await _wait_scene(STORE):
		_check(false, "Practice loads store")
		_finish()
		return
	_check(true, "Start Shopping loads store")
	var manager: Node = await _wait_round()
	if manager == null:
		_check(false, "round initializes")
		_finish()
		return
	manager.set("record_mode", -1)
	var items: Array = manager.get("required_items").duplicate()
	var player: CharacterBody3D = current_scene.get_node("Level/tmpPlayer")
	_check(items.size() == 3, "Quick shop chooses three items")
	_check(get_nodes_in_group("grocery_pickups").size() == 24, "24 interactable product types")
	var display: Node = player.get_node("CarriageArm/CarriageBody/InventoryDisplay")
	_check(int(display.call("displayed_count")) == 0, "cart starts empty")
	var shoppers: Array[Node] = get_nodes_in_group("npc_shoppers")
	_check(shoppers.size() == 3, "three walking shoppers")
	if not shoppers.is_empty():
		var first_shopper: Node3D = shoppers[0] as Node3D
		var before: Vector3 = first_shopper.global_position
		await _wait_physics_frames(15)
		_check(first_shopper.global_position.distance_to(before) > 0.01, "shopper follows route")
	_check(player.global_position.distance_to(Vector3(6, 1.011, 10)) < 0.8, "entrance spawn")
	var unique: Dictionary = {}
	for item in items:
		unique[item] = true
	_check(unique.size() == items.size(), "shopping list has distinct products")
	_check(not bool(manager.call("try_collect", &"NotAProduct")), "unknown product rejected")
	_check(not bool(manager.call("try_checkout")), "premature checkout rejected")

	manager.call("set_round_paused", true)
	var paused_ms: int = int(manager.call("_elapsed_ms"))
	await create_timer(0.12, true).timeout
	_check(int(manager.call("_elapsed_ms")) == paused_ms, "paused time excluded")
	_check(not bool(manager.call("try_collect", items[0])), "collection rejected while paused")
	manager.call("set_round_paused", false)
	await _wait_physics_frames(4)

	# Exercise the actual Area3D body_entered path for every requested product.
	for item in items:
		var pickup: Area3D = _find_pickup(StringName(item))
		if pickup == null:
			_check(false, "pickup exists: " + str(item))
			continue
		_check(pickup.monitoring, "requested trigger active: " + str(item))
		_teleport_test_player(player, pickup.global_position)
		await _wait_physics_frames(12)
		var collected: Dictionary = manager.get("collected_items")
		_check(collected.has(item), "collision collects: " + str(item))
		_check(int(display.call("displayed_count")) == collected.size(), "cart displays collected items")
		_check(not bool(manager.call("try_collect", item)), "duplicate rejected: " + str(item))

	var all_collected: Dictionary = manager.get("collected_items")
	if all_collected.size() != items.size():
		_check(false, "all requested products collected")
		_finish()
		return
	_check(true, "all requested products collected")
	var checkout: Node3D = current_scene.get_node("CheckoutOne")
	_teleport_test_player(player, checkout.global_position)
	if not await _wait_scene(END_SCREEN):
		_check(false, "checkout collision opens results")
		_finish()
		return
	_check(true, "checkout collision opens results")
	var results: Node = current_scene
	var subtitle: Label = results.get_node("CenterContainer/EndContent/Subtitle")
	_check(subtitle.text.contains("3/3") and subtitle.text.contains("Completion time"), "results show time and collection count")
	results.call("_on_replay_pressed")
	if not await _wait_scene(STORE):
		_check(false, "replay opens fresh round")
		_finish()
		return
	manager = await _wait_round()
	if manager == null:
		_check(false, "replay initializes")
		_finish()
		return
	_check(manager.get("required_items").size() == 3 and manager.get("collected_items").is_empty(), "replay preserves mode and resets progress")
	var fresh_display: Node = current_scene.get_node("Level/tmpPlayer/CarriageArm/CarriageBody/InventoryDisplay")
	_check(int(fresh_display.call("displayed_count")) == 0, "replay clears cart contents")
	_check(int(manager.call("_elapsed_ms")) < 2000, "replay resets clock")
	current_scene.get_node("PauseMenu").call("_main_menu")
	if not await _wait_scene(MENU):
		_check(false, "return to menu from pause")
		_finish()
		return
	_check(true, "return to menu from pause")

	# Exercise menu configuration of the remaining modes without saving records.
	for mode in [1, 2]:
		var mode_menu: Node = current_scene
		var option: OptionButton = mode_menu.get_node("CenterContainer/MenuContent/ModeOption")
		option.select(mode)
		mode_menu.call("_on_practice_pressed")
		if not await _wait_scene(STORE):
			_check(false, "mode loads: " + Rules.mode_name(mode))
			break
		manager = await _wait_round()
		if manager == null:
			_check(false, "mode initializes: " + Rules.mode_name(mode))
			break
		_check(manager.get("required_items").size() == Rules.item_count(mode), "correct list size: " + Rules.mode_name(mode))
		current_scene.get_node("PauseMenu").call("_main_menu")
		if not await _wait_scene(MENU):
			_check(false, "return to menu")
			break
	_finish()


func _test_records() -> void:
	var path: String = "user://duckees_smoke_" + str(Time.get_ticks_usec()) + ".cfg"
	var first: Dictionary = Records.record_run(0, 45000, 3, 3, path)
	_check(bool(first.get("saved")) and bool(first.get("new_best")), "initial record saved")
	var slower: Dictionary = Records.record_run(0, 50000, 3, 3, path)
	_check(not bool(slower.get("new_best")) and int(slower.get("best_ms")) == 45000, "slower run preserves record")
	var faster: Dictionary = Records.record_run(0, 42000, 3, 3, path)
	_check(bool(faster.get("new_best")) and Records.best_time(0, path) == 42000, "faster run updates record")
	_check(Records.best_time(1, path) == 0, "different modes have separate records")
	var invalid: Dictionary = Records.record_run(0, 1000, 2, 3, path)
	_check(not bool(invalid.get("saved")), "incomplete run cannot save record")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _finish() -> void:
	print("Duckees smoke: ", _checks - _failures, "/", _checks, " checks passed")
	quit(0 if _failures == 0 else 1)
