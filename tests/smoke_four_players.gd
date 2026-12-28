extends SceneTree

## Four separate processes: one host and three real ENet clients.
## Tests lobby capacity, complete snapshots, independent orders, rank ties,
## local wallet payouts and keeping the same four peers for the next match.
const GAME: String = "res://network/NetworkGame.tscn"
const PORT: int = 24680
const Records = preload("res://game/match_records.gd")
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
	if host_role:
		await run_host()
	else:
		await run_client()
	finish()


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
	await create_timer(2.0).timeout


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
	var roster: Array = game.get("roster")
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
	check(await wait_until(func(): return bool(game.get("match_running")) and not bool(game.get("match_finished")) and game.get("latest_state").get("players", {}).size() == 4, 15000), "client receives replay without reconnecting")
