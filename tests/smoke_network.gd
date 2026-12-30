extends SceneTree

## Run two separate Godot processes with -- --host / --client.
## Server tests actual client input, then positions that client at the
## existing world triggers to exercise authoritative collection and scoring.
const GAME: String = "res://network/NetworkGame.tscn"
const PORT: int = 24679
const Records = preload("res://game/match_records.gd")
var records_path: String = "user://duckees_party_smoke_" + str(Time.get_ticks_usec()) + ".cfg"
var failures: int = 0
var checks: int = 0
var game: Node
var host_role: bool = false
var rtc := OS.get_cmdline_user_args().has("--rtc")


func _initialize() -> void:
	call_deferred("_run")


func check(condition: bool, message: String) -> void:
	checks += 1
	if condition:
		print("PASS: ", message)
	else:
		failures += 1
		push_error("FAIL: " + message)


func wait_until(predicate: Callable, timeout_ms: int = 10000) -> bool:
	var deadline: int = Time.get_ticks_msec() + timeout_ms
	while Time.get_ticks_msec() < deadline:
		await process_frame
		if predicate.call():
			return true
	return false


func wait_physics(count: int) -> void:
	for i in range(count):
		await physics_frame


func finish() -> void:
	Input.action_release("move_forward")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(records_path))
	print("Duckees network ", "host" if host_role else "client", ": ", checks - failures, "/", checks, " passed")
	quit(0 if failures == 0 else 1)


func _run() -> void:
	host_role = OS.get_cmdline_user_args().has("--host")
	set_meta("branch", 2 if host_role else 0)
	if change_scene_to_file(GAME) != OK or not await wait_until(func(): return current_scene != null and current_scene.scene_file_path == GAME):
		check(false, "party scene loads")
		finish()
		return
	game = current_scene
	game.set("party_records_path", records_path)
	check(true, "party scene loads")
	if host_role:
		await run_host()
	else:
		await run_client()
	finish()


# The test replaces only the two private messages with files in a fresh
# temporary directory. Both processes use real WebRTC data channels.
func exchange() -> bool:
	var dir := OS.get_environment("DUCKEES_SIGNAL_DIR")
	if dir.is_empty() or not game.direct.switch_btn.visible:
		check(false, "WebRTC extension and isolated signal directory available")
		return false
	var offer := dir.path_join("offer")
	var answer := dir.path_join("answer")
	game.direct.switch_btn.pressed.emit()
	if host_role:
		game.direct.host(false)
	else:
		if not await wait_until(func(): return FileAccess.file_exists(offer), 17000):
			check(false, "host sends an invite")
			return false
		game.direct.accept_code(FileAccess.get_file_as_string(offer), false)
	if not await wait_until(func(): return not game.direct.code.is_empty(), 16000):
		check(false, "gather connection information / " + game.status.text)
		return false
	var code: String = game.direct.code
	check(code.length() < 2000, "invite or reply fits a private chat message")
	var dest := offer if host_role else answer
	var handle := FileAccess.open(dest + ".tmp", FileAccess.WRITE)
	handle.store_string(code)
	handle.close()
	if DirAccess.rename_absolute(dest + ".tmp", dest) != OK:
		check(false, "test message delivered")
		return false
	if host_role:
		game.direct.accept_code(code)
		check(game.direct.code == code and game.status.text.contains("reply"), "host rejects own invite without losing it")
		if not await wait_until(func(): return FileAccess.file_exists(answer), 17000):
			check(false, "guest sends a reply")
			return false
		game.direct.accept_code(FileAccess.get_file_as_string(answer), false)
	if not await wait_until(func(): return game.roster.size() == 2, 15000):
		check(false, "P2P lobby / " + game.status.text)
		return false
	check(game.multiplayer.multiplayer_peer is WebRTCMultiplayerPeer and game.direct.code.is_empty(), "direct WebRTC connected and code discarded")
	return true


func run_host() -> void:
	if rtc:
		if not await exchange():
			return
	elif not bool(game.call("host_game", PORT)):
		check(false, "host starts ENet server")
		return
	check(true, "host starts party")
	check(not game.address_input.visible, "host never advertises loopback in the join field")
	check(game._private_addresses(PackedStringArray(["127.0.0.1","10.0.0.2","10.0.0.2","::1","172.15.0.9","172.31.0.2","172.32.0.9","192.168.0.7","169.254.0.2","192.0.2.8"])) == "10.0.0.2   /   172.31.0.2   /   192.168.0.7", "host hint filters private IPv4 candidates")
	if not await wait_until(func(): return game.get("roster").size() == 2):
		check(false, "second player joins")
		return
	check(true, "second player joins")
	game.mode_option.select(0)
	game.mode_option.item_selected.emit(0)
	await create_timer(0.3).timeout
	game.call("start_match")
	check(bool(game.get("match_running")), "host starts shared match")
	var roster: Array = game.get("roster")
	var client_id: int = 0
	for peer_id in roster:
		if int(peer_id) != 1:
			client_id = int(peer_id)
	if client_id <= 0 or not game.get("racers").has(client_id):
		check(false, "host creates client racer")
		return
	var client_racer: CharacterBody3D = game.get("racers")[client_id]
	var initial: Vector3 = client_racer.global_position
	if not await wait_until(func(): return client_racer.global_position.distance_to(initial) > 0.65, 15000):
		print("Host diagnostic: ", game.get("_inputs").get(client_id, {}), " initial ", initial, " current ", client_racer.global_position)
		check(false, "remote movement input reaches host")
		return
	check(true, "remote movement input reaches host")
	check(game.call("layout_signature").get("cartons", []).size() == 20, "host creates twenty seeded obstacles")
	check(client_racer.velocity.length() <= 9.05, "host bounds remote movement")
	check(client_racer.sprint.active and client_racer.sprint.charge < 1.0, "host spends remote sprint charge")
	# Wait until client stops its test input before placing at triggers.
	await create_timer(1.5).timeout
	# Place both carts in a clear lane after releasing movement. A client
	# sends only the click. Authority chooses the victim from real poses.
	client_racer.global_position = Vector3(6.8,1,10.4)
	client_racer.velocity = Vector3.ZERO
	game.racers[1].global_position = Vector3(6.8,1,6.4)
	check(await wait_until(func(): return game.chaos.players[1].stun_until > Time.get_ticks_msec(),5000), "guest click stuns host")
	check(client_racer.shopper_view.blaster.remaining > 0, "host owns guest cooldown")
	var expiry: int = game.chaos.players[1].stun_until
	game._shoot(client_id,Time.get_ticks_msec())
	check(game.chaos.players[1].stun_until == expiry, "repeated request cannot stack")
	var authority = game.get("authority")
	var state: Dictionary = authority.snapshot(Time.get_ticks_msec())
	var items: Array = state["players"][client_id]["required"].duplicate()
	var pickups: Dictionary = game.get("_pickups")
	for item in items:
		client_racer.global_position = game._reverse_pickups.get(item,pickups[item])
		client_racer.velocity = Vector3.ZERO
		await wait_physics(8)
		check(authority.snapshot(Time.get_ticks_msec())["players"][client_id]["collected"].has(item), "host validates physical pickup: " + str(item))
	client_racer.global_position = game.get_node("CheckoutOne").global_position
	client_racer.velocity = Vector3.ZERO
	await wait_physics(10)
	state = authority.snapshot(Time.get_ticks_msec())
	check(int(state["players"][client_id]["phase"]) == 1 and int(state["players"][client_id]["earnings"]) == 0, "checkout advances without payout")
	client_racer.global_position = game.get_node("DeliveryBay/Delivery").global_position
	client_racer.velocity = Vector3.ZERO
	await wait_physics(10)
	state = authority.snapshot(Time.get_ticks_msec())
	check(int(state["players"][client_id]["phase"]) == 3 and bool(client_racer.get("driving_delivery")), "host switches client to delivery van")
	check(int(state["players"][client_id]["earnings"]) == 0, "loading does not pay")
	var van_start: Vector3 = client_racer.global_position
	check(await wait_until(func(): return client_racer.global_position.distance_to(van_start) > 0.65, 8000), "remote van movement reaches host")
	check(await wait_until(func(): return not game.chaos.spills.is_empty(), 4500), "client peel accepted by host")
	client_racer.global_position = Vector3(38,1,48)
	client_racer.velocity = Vector3.ZERO
	await wait_physics(8)
	check(authority.orders[client_id].earnings == 0,"incorrect house never pays")
	client_racer.global_position = game.get_node("DeliveryBay/Dropoff").global_position
	client_racer.velocity = Vector3.ZERO
	await wait_physics(10)
	state = authority.snapshot(Time.get_ticks_msec())
	check(int(state["players"][client_id]["earnings"]) == 45 and int(state["players"][1]["earnings"]) == 0, "only delivering racer earns money")
	# The client receives a score update, then a reliable final result.
	await create_timer(0.7).timeout
	authority.deadline_ms = Time.get_ticks_msec()
	if not await wait_until(func(): return bool(game.get("match_finished"))):
		check(false, "host finishes shared match")
		return
	check(true, "host finishes shared match")
	var rows: Array = game.get("standings")
	check(rows.size() == 2 and int(rows[0]["peer_id"]) == client_id and int(rows[0]["earnings"]) == 45, "host ranks by money")
	check(int(Records.summary(0, records_path).get("party_matches", 0)) == 1, "host saves completed party once")
	await create_timer(0.8).timeout
	game.call("_next_match")
	check(await wait_until(func(): return not bool(game.get("match_finished")) and game.get("roster").size() == 2), "host returns to connected lobby")
	await create_timer(0.5).timeout
	game.call("start_match")
	check(bool(game.get("match_running")), "host starts another match without reconnecting")
	if rtc:
		check(await wait_until(func(): return not game.connected and game.lobby.visible, 15000), "guest exit returns host to lobby")
	else:
		await create_timer(1.5).timeout


func run_client() -> void:
	if rtc:
		if not await exchange():
			return
	elif not bool(game.call("join_game", "127.0.0.1", PORT)):
		check(false, "client starts ENet connection")
		return
	check(true, "client starts party connection")
	if not await wait_until(func(): return bool(game.get("match_running")) and not game.get("latest_state").is_empty(), 15000):
		check(false, "client receives match start and snapshot")
		return
	check(true, "client receives match start and snapshot")
	check(game.mode_option.selected == 0, "client follows order size selected by host")
	check(game.branch.index == 2 and game.branch.racks.size() == 8, "guest uses host Depot branch")
	check(game.call("layout_signature") == game.get("latest_state").get("layout_signature", {}), "client matches host seeded layout")
	check(game.get("latest_state").get("npc_poses", {}).size() == 9, "client receives three shoppers and six crew")
	check(game.get("latest_state").get("chaos", {}).get("stations", []).size() == 6, "client receives six power-up stations")
	var id: int = game.get_multiplayer().get_unique_id()
	var initial_state: Dictionary = game.get("latest_state")
	check(initial_state["players"].size() == 2 and initial_state["players"].has(id), "client receives both racers")
	var hud = game.get_node("UI/HUD/RaceHud")
	check(hud.targets.size() == 3 and hud._scores.size() == 2 and hud._others.size() == 1, "client sees own list and the other racer")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	Input.action_press("move_forward")
	Input.action_press("sprint")
	print("Client input diagnostic: axis=", Input.get_axis("move_back", "move_forward"), " enabled=", game.get("_input_enabled"))
	await create_timer(0.9).timeout
	Input.action_release("move_forward")
	Input.action_release("sprint")
	check(game.racers[id].sprint.charge < 0.97, "remote meter follows host")
	check(await wait_until(func(): return game.racers[1].position.distance_to(Vector3(6.8,1,6.4)) < 0.3,5000), "client sees aligned host")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	game._unhandled_input(click)
	check(await wait_until(func(): return game.racers[id].shopper_view.blaster.feedback == "Quacked!",3000), "guest receives confirmed hit")
	check(await wait_until(func(): return game.latest_state.chaos.players[1].stun_ms > 0,2500), "stun replicated to guest")
	if not await wait_until(func(): return int(game.get("latest_state").get("players", {}).get(id, {}).get("phase", -1)) == 3, 15000):
		check(false, "client receives van mode")
		return
	check(true, "client receives van mode")
	check(game.latest_state.chaos.players[id].held == &"Banana peel","client sees a peel")
	Input.action_press("move_forward")
	await wait_until(func(): return game.racers[id].global_position.z > 32, 3000)
	game.use_held_item()
	check(await wait_until(func(): return not game.latest_state.chaos.spills.is_empty(),3000),"host replicates peel to client")
	Input.action_release("move_forward")
	if not await wait_until(func(): return int(game.get("latest_state").get("players", {}).get(id, {}).get("earnings", 0)) == 45, 15000):
		check(false, "client receives authoritative delivery score")
		return
	check(true, "client receives authoritative delivery score")
	if not await wait_until(func(): return bool(game.get("match_finished")), 15000):
		check(false, "client receives reliable final standings")
		return
	var rows: Array = game.get("standings")
	check(rows.size() == 2 and int(rows[0]["peer_id"]) == id and int(rows[0]["earnings"]) == 45, "client sees own win")
	var stats: Dictionary = Records.summary(0, records_path)
	check(int(stats.get("wallet", 0)) == 45 and int(stats.get("party_best", 0)) == 45, "client receives take-home money")
	var duplicate: Dictionary = Records.record_party_match(0, 45, str(game.get("_match_id")), records_path)
	check(bool(duplicate.get("duplicate", false)) and int(duplicate.get("wallet", 0)) == 45, "duplicate party result cannot pay twice")
	check(await wait_until(func(): return bool(game.get("match_running")) and not bool(game.get("match_finished")), 10000), "client joins replay without reconnecting")
	if bool(game.get("match_running")):
		check(await wait_until(func(): return int(game.get("latest_state").get("players", {}).get(id, {}).get("earnings", -1)) == 0), "next match starts with fresh score")
	if rtc:
		game._close_connection()
		await create_timer(0.35).timeout
