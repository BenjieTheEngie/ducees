extends SceneTree

## Four separate processes: one host and three real ENet clients.
## Tests lobby capacity, complete snapshots, independent orders, rank ties,
## local wallet payouts and keeping the same four peers for the next match.
const GAME: String = "res://network/NetworkGame.tscn"
const PORT: int = 24680
const Records = preload("res://game/match_records.gd")
const Closet = preload("res://game/wardrobe.gd")
const Codec = preload("res://network/snapshot_codec.gd")
var records_path := "user://duckees_four_" + str(OS.get_process_id()) + ".cfg"
var failures: int = 0
var checks: int = 0
var game: Node
var host_role: bool = false


func _initialize() -> void:
	call_deferred("_run")


func check(condition: bool, message: String) -> void:
	checks += 1
	if condition:
		print("PASS: ", message)
	else:
		failures += 1
		push_error("FAIL: " + message)


func wait_until(predicate: Callable, timeout_ms: int = 15000) -> bool:
	var deadline := Time.get_ticks_msec() + timeout_ms
	while Time.get_ticks_msec() < deadline:
		await process_frame
		if predicate.call():
			return true
	return false


func wait_physics(count: int) -> void:
	for i in range(count):
		await physics_frame


func finish() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(records_path))
	print("Duckees four-player ", "host" if host_role else "client", ": ", checks - failures, "/", checks, " passed")
	quit(0 if failures == 0 else 1)


func _run() -> void:
	host_role = OS.get_cmdline_user_args().has("--host")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(records_path))
	if change_scene_to_file(GAME) != OK or not await wait_until(func(): return current_scene != null and current_scene.scene_file_path == GAME):
		check(false, "party scene loads")
		finish()
		return
	game = current_scene
	game.set("party_records_path", records_path)
	# Spend the entire fixture balance, preserving zero as the initial wallet.
	var hat := "beacon" if host_role else "western"
	var outfit := "harbor" if host_role else "spur"
	var skin := "ice" if host_role else "gilt"
	var cost := Closet.price(hat, outfit, Closet.profile(records_path).owned, skin)
	Records.record_match(0, cost, records_path)
	check(Closet.apply(hat, outfit, cost, records_path, host_role, skin).ok, "local wardrobe fixture saved")
	if host_role:
		await run_host()
	else:
		await run_client()
	finish()


func check_looks() -> void:
	var styles: Dictionary = game.get("looks")
	var racers: Dictionary = game.get("racers")
	for id in racers:
		var expected := {"hat":"beacon", "outfit":"harbor","female":true,"skin":"ice"} if id == 1 else {"hat":"western", "outfit":"spur","skin":"gilt"}
		check(styles.get(id) == expected, "shared appearance IDs for " + str(id))
		check(racers[id].shopper_view.actor.look == expected, "racer wears synchronized pieces " + str(id))


func run_host() -> void:
	if not bool(game.call("host_game", PORT)):
		check(false, "host opens server")
		return
	check(true, "host opens server")
	if not await wait_until(func(): return game.get("roster").size() == 4, 20000):
		check(false, "all three clients connected")
		return
	check(true, "all three clients connected")
	game.get_node("UI/Lobby/Center/Panel/Content/Mode").select(0)
	game.call("start_match")
	check(bool(game.get("match_running")) and game.get("racers").size() == 4, "four racers spawned")
	check_looks()
	var roster: Array = game.get("roster").duplicate()
	var authority = game.get("authority")
	var winner: int = int(roster[1])
	# Give exactly one racer a completed delivery by placing that body at
	# physical pickup/checkout/loading/drop-off positions in the test harness.
	var racer: CharacterBody3D = game.get("racers")[winner]
	var state: Dictionary = authority.snapshot(Time.get_ticks_msec())
	var items: Array = state["players"][winner]["required"].duplicate()
	var pickups: Dictionary = game.get("_pickups")
	await create_timer(1.0).timeout
	for item in items:
		racer.global_position = pickups[item]
		racer.velocity = Vector3.ZERO
		await wait_physics(8)
	racer.global_position = game.get_node("CheckoutOne").global_position
	racer.velocity = Vector3.ZERO
	await wait_physics(10)
	racer.global_position = game.get_node("DeliveryBay/Delivery").global_position
	racer.velocity = Vector3.ZERO
	await wait_physics(10)
	check(bool(racer.get("driving_delivery")), "winning racer loads van")
	racer.global_position = game.get_node("DeliveryBay/Dropoff").global_position
	racer.velocity = Vector3.ZERO
	await wait_physics(10)
	state = authority.snapshot(Time.get_ticks_msec())
	for id in roster:
		var expected: int = 45 if int(id) == winner else 0
		check(int(state["players"][id]["earnings"]) == expected, "independent authoritative score for " + str(id))
	await create_timer(0.8).timeout
	authority.deadline_ms = Time.get_ticks_msec()
	check(await wait_until(func(): return bool(game.get("match_finished"))), "shared deadline ends four-player match")
	var rows: Array = game.get("standings")
	check(rows.size() == 4 and int(rows[0]["peer_id"]) == winner, "four-player standings rank winner")
	if rows.size() == 4:
		check(int(rows[1]["place"]) == 2 and int(rows[2]["place"]) == 2 and int(rows[3]["place"]) == 2, "three-way tie shares second place")
	await create_timer(1.0).timeout
	game.call("_next_match")
	check(await wait_until(func(): return not bool(game.get("match_finished")) and game.get("roster").size() == 4), "all four remain connected for replay")
	await create_timer(0.6).timeout
	game.call("start_match")
	check(bool(game.get("match_running")) and game.get("racers").size() == 4, "second four-player match starts")
	check_looks()
	await create_timer(0.6).timeout
	var survivor: int = int(roster[2])
	var original_name: String = game.call("_player_name", survivor)
	var survivor_command: Dictionary = game.get("_inputs").get(survivor, {})
	check(int(survivor_command.get("seq", -1)) > 0 and int(survivor_command.get("seq", -1)) < 999999, "old-match input cannot poison valid replay sequence")
	if not await wait_until(func(): return game.get("racers").size() == 3, 10000):
		check(false, "departing client removed during live replay")
		return
	check(true, "departing client removed during live replay")
	check(game.call("_player_name", survivor) == original_name, "surviving shopper keeps original slot and name")
	check(game.get("authority").orders.size() == 3 and not game.get("authority").orders.has(winner), "departed shopper removed from scoring")
	await create_timer(0.8).timeout
	game.get("authority").deadline_ms = Time.get_ticks_msec()
	check(await wait_until(func(): return bool(game.get("match_finished"))), "remaining party can finish replay")
	check(game.get("standings").size() == 3, "remaining party gets three standings")
	await create_timer(1.5).timeout


func run_client() -> void:
	if not bool(game.call("join_game", "127.0.0.1", PORT)):
		check(false, "client connects")
		return
	check(true, "client connects")
	if not await wait_until(func(): return bool(game.get("match_running")) and game.get("latest_state").get("players", {}).size() == 4, 22000):
		check(false, "client receives full four-player snapshot")
		return
	check(true, "client receives full four-player snapshot")
	var id: int = game.get_multiplayer().get_unique_id()
	var first_match_id: String = game.get("_match_id")
	check_looks()
	var roster: Array = game.get("roster").duplicate()
	check(roster.size() == 4 and roster.has(id), "client has shared roster")
	check(game.get("racers").size() == 4, "client renders all four racers")
	check(game.call("layout_signature") == game.get("latest_state").get("layout_signature"), "client matches seeded layout")
	if not await wait_until(func(): return bool(game.get("match_finished")), 20000):
		check(false, "client receives final standings")
		return
	var rows: Array = game.get("standings")
	check(rows.size() == 4, "client receives four final standings")
	var expected: int = 45 if int(roster[1]) == id else 0
	if rows.size() == 4:
		check(int(rows[0]["peer_id"]) == int(roster[1]) and int(rows[0]["earnings"]) == 45, "client sees same winner")
		check(int(rows[1]["place"]) == 2 and int(rows[3]["place"]) == 2, "client sees shared tie")
	check(int(Records.summary(0, records_path).get("wallet", -1)) == expected, "client wallet receives own earnings only")
	if not await wait_until(func(): return bool(game.get("match_running")) and not bool(game.get("match_finished")) and game.get("latest_state").get("players", {}).size() == 4, 15000):
		check(false, "client receives replay without reconnecting")
		return
	check(true, "client receives replay without reconnecting")
	check_looks()
	var new_match_id: String = game.get("_match_id")
	var sequence: int = game.get("_last_snapshot_sequence")
	var packet: PackedByteArray = Codec.encode(game.get("latest_state"))
	game.call("_receive_snapshot", first_match_id, sequence + 999999, packet)
	check(int(game.get("_last_snapshot_sequence")) == sequence, "stale snapshot from first match rejected")
	game.call("_receive_snapshot", new_match_id, sequence, packet)
	check(int(game.get("_last_snapshot_sequence")) == sequence, "duplicate snapshot rejected")
	game.call("_receive_snapshot", new_match_id, sequence + 999999, PackedByteArray([0]))
	check(int(game.get("_last_snapshot_sequence")) == sequence, "malformed snapshot cannot poison sequence")
	game.rpc_id(1, "_submit_input", first_match_id, 999999, 1.0, 0.0, 0.0, false, true)
	game.rpc_id(1, "_request_use_item", first_match_id)
	if id == int(roster[1]):
		await create_timer(1.2).timeout
		game.call("_close_connection")
		check(not bool(game.get("connected")), "voluntary client departure returns to disconnected lobby")
		return
	check(await wait_until(func(): return game.get("latest_state").get("players", {}).size() == 3, 10000), "remaining client sees departed racer removed")
	check(game.get("racers").size() == 3, "remaining client renders only present shoppers")
	check(await wait_until(func(): return bool(game.get("match_finished")), 10000), "remaining client receives replay result")
	check(game.get("standings").size() == 3, "remaining client receives three standings")
