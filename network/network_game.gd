extends Node3D

const Phone = preload("res://ui/phone_controls.gd")

var direct := preload("res://network/direct_party.gd").new()

## Peer-hosted prototype. Only the host simulates movement and
## scores. Clients submit bounded input and receive server snapshots.
const Authority = preload("res://game/match_authority.gd")
const Order = preload("res://game/delivery_order.gd")
const Catalog = preload("res://game/product_catalog.gd")
const Rules = preload("res://game/round_rules.gd")
const RacerScene = preload("res://network/Racer.tscn")
const Crew = preload("res://store/stock_crew.gd")
const StoreVariation = preload("res://store/store_variation.gd")
const Blaster = preload("res://game/blaster.gd")
var _pending_shots := {}
const Chaos = preload("res://game/chaos_rules.gd")
const ChaosVisuals = preload("res://network/chaos_visuals.gd")
const SnapshotCodec = preload("res://network/snapshot_codec.gd")
const Closet = preload("res://game/wardrobe.gd")
const MatchRecords = preload("res://game/match_records.gd")
const CART_SLOTS: int = 8
const DEFAULT_PORT: int = 24567
const MATCH_MS: int = 300000
const COLORS: Array[Color] = [Color(0.20, 0.51, 0.79), Color(0.79, 0.25, 0.20), Color(0.24, 0.64, 0.38), Color(0.66, 0.33, 0.73)]
const SPAWNS: Array[Vector3] = [Vector3(3.9, 1.0, 11.2), Vector3(5.3, 1.0, 11.2), Vector3(6.7, 1.0, 11.2), Vector3(8.1, 1.0, 11.2)]

@onready var racers_root: Node3D = $Racers
@onready var lobby: Control = $UI/Lobby
@onready var status: Label = $UI/Lobby/Center/Panel/Content/Status
@onready var address_input: LineEdit = $UI/Lobby/Center/Panel/Content/Address
@onready var port_input: SpinBox = $UI/Lobby/Center/Panel/Content/Port
@onready var host_button: Button = $UI/Lobby/Center/Panel/Content/Host
@onready var join_button: Button = $UI/Lobby/Center/Panel/Content/Join
@onready var start_button: Button = $UI/Lobby/Center/Panel/Content/Start
@onready var mode_option: OptionButton = $UI/Lobby/Center/Panel/Content/Mode
@onready var hud: Control = $UI/HUD
const RaceHud = preload("res://ui/race_hud.gd")
const S = preload("res://ui/shop_style.gd")
var race_hud := RaceHud.new()
@onready var leave_button: Button = $UI/HUD/Leave
@onready var results: Control = $UI/Results
@onready var results_label: Label = $UI/Results/Center/Panel/Content/Standings
@onready var lobby_camera: Camera3D = $LobbyCamera

var authority = Authority.new()
var racers: Dictionary = {}
var latest_state: Dictionary = {}
var roster: Array[int] = []
var standings: Array = []
var match_running: bool = false
var match_finished: bool = false
var connected: bool = false
var hosting: bool = false

var _reverse_pickups := {}
var _pickups: Dictionary = {}
var _pickup_nodes: Dictionary = {}
var _checkouts: Array[Vector3] = []
var _delivery: Vector3
const District = preload("res://store/district.gd")
var _inputs: Dictionary = {}
var _cart_models: Dictionary = {}
var _local_yaw: float = 0.0
var _local_pitch: float = 0.0
var _seq: int = 0
var _send_accum: float = 0.0
var _snapshot_accum: float = 0.0
var _mode: int = 1
var _closing: bool = false
var _input_enabled: bool = false
var _variation: Node3D
var chaos = Chaos.new()
var _chaos_visuals: Node3D
var _pending_uses: Dictionary = {}
var _match_id: String = ""
var _snapshot_sequence: int = 0
var _last_snapshot_sequence: int = -1
var _npc_targets: Dictionary = {}
var party_records_path: String = MatchRecords.PATH
var last_party_record: Dictionary = {}
var looks: Dictionary = {}
const Branch = preload("res://store/branch.gd")
var branch: Branch
var branch_id := 0
var _host_addresses := ""
var _build_id := str(ProjectSettings.get_setting("duckees/build_id", "dev"))


func _ready() -> void:
	# All traffic is host/client only; explicit roster RPCs replace ENet peer relay.
	# Avoid relaying disconnect messages to peers that are themselves closing.
	var scene_multiplayer := multiplayer as SceneMultiplayer
	if scene_multiplayer != null:
		scene_multiplayer.server_relay = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	branch_id = clampi(int(get_tree().get_meta("branch", 0)),0,2)
	lobby_camera.position = Vector3(9.7, 2.43, 9.1)
	lobby_camera.look_at(Vector3(-3, 1.75, -6.7))
	lobby_camera.make_current()
	_style_panels()
	add_child(direct)
	direct.setup(self)
	race_hud.name = "RaceHud"
	hud.add_child(race_hud)
	S.paint(leave_button, S.CREAM, S.INK, 15)
	_variation = StoreVariation.new()
	_variation.name = "StoreVariation"
	add_child(_variation)
	_variation.call("configure", $Stock)
	_chaos_visuals = ChaosVisuals.new()
	_chaos_visuals.name = "ChaosVisuals"
	add_child(_chaos_visuals)
	_scan_pickups()
	Crew.install($Shoppers)
	_set_npcs_running(false)
	_checkouts = [$CheckoutOne.global_position, $CheckoutTwo.global_position]
	_delivery = $DeliveryBay/Delivery.global_position
	for i in range(Rules.MODE_NAMES.size()):
		mode_option.add_item("%s - %d items" % [Rules.mode_name(i), Rules.item_count(i)])
	mode_option.select(Rules.DEFAULT_MODE)
	mode_option.item_selected.connect(func(_value: int) -> void:
		if hosting and not match_running:
			_broadcast_roster()
	)
	host_button.pressed.connect(func(): host_game(int(port_input.value)))
	join_button.pressed.connect(func(): join_game(address_input.text.strip_edges(), int(port_input.value)))
	start_button.pressed.connect(start_match)
	$UI/Lobby/Center/Panel/Content/Back.pressed.connect(_return_to_menu)
	leave_button.pressed.connect(_return_to_menu)
	$UI/Results/Center/Panel/Content/Menu.pressed.connect(_return_to_menu)
	$UI/Results/Center/Panel/Content/NextMatch.pressed.connect(_next_match)
	multiplayer.peer_connected.connect(_peer_connected)
	multiplayer.peer_disconnected.connect(_peer_disconnected)
	multiplayer.connected_to_server.connect(_connected_to_server)
	multiplayer.connection_failed.connect(_connection_failed)
	multiplayer.server_disconnected.connect(_server_disconnected)
	_set_lobby_status("Host on LAN or enter the host’s IP address.")


func _style_panels() -> void:
	for screen in [lobby, results]:
		var panel: PanelContainer = screen.get_node("Center/Panel")
		var frame := S.frame(S.CREAM, 21, S.INK, 3, 5)
		frame.set_content_margin_all(24)
		panel.add_theme_stylebox_override("panel", frame)
		screen.get_node("Shade").color = Color("0e374781")
		for child in panel.get_node("Content").get_children():
			if child is Label:
				child.add_theme_color_override("font_color", S.SEA if child.name == "Looks" else S.INK)
				child.add_theme_font_override("font", S.font(900 if child.name == "Title" else 700))
			elif child is Button:
				S.paint(child, S.PAPER, S.INK, 16, 2, S.LINE, 1)
	for btn in [host_button, start_button, $UI/Results/Center/Panel/Content/NextMatch]:
		S.paint(btn, S.GOLD, S.INK, 18)
	S.paint(join_button, S.SEA, S.PAPER, 18)
	for edit in [address_input, port_input.get_line_edit()]:
		var base := S.frame(S.PAPER, 9, S.LINE, 1)
		base.set_content_margin_all(8)
		edit.add_theme_stylebox_override("normal", base)
		edit.add_theme_stylebox_override("read_only", base)
		edit.add_theme_color_override("font_color", S.INK)
		edit.add_theme_color_override("font_uneditable_color", S.FOG)
		edit.add_theme_color_override("caret_color", S.INK)
		edit.add_theme_color_override("font_placeholder_color", S.FOG)
		edit.add_theme_color_override("selection_color", S.JADE)
		edit.add_theme_font_override("font", S.font(600))
	mode_option.custom_minimum_size.y = 36


func _scan_pickups() -> void:
	_reverse_pickups.clear()
	_pickups.clear()
	_pickup_nodes.clear()
	for node in get_tree().get_nodes_in_group("grocery_pickups"):
		if node is Area3D:
			var item: StringName = node.get("item_id")
			_pickups[item] = node.global_position
			_pickup_nodes[item] = node
			if node.reverse_offset != Vector3.ZERO:
				_reverse_pickups[item] = node.global_position + node.reverse_offset


func _set_npcs_running(running: bool) -> void:
	for npc in $Shoppers.get_children():
		if running:
			npc.call("reset_route")
		npc.set_physics_process(running and hosting)
		npc.collision_layer = 4 if running and hosting else 0
		npc.collision_mask = 7 if running and hosting else 0


func layout_signature() -> Dictionary:
	return _variation.call("signature")


static func _private_addresses(addresses: PackedStringArray) -> String:
	var usable := PackedStringArray()
	for address in addresses:
		if not address.is_valid_ip_address() or address.contains(":") or usable.has(address):
			continue
		var parts := address.split(".")
		if parts.size() != 4:
			continue
		if parts[0] == "10" or (parts[0] == "192" and parts[1] == "168") or (parts[0] == "172" and int(parts[1]) in range(16, 32)):
			usable.append(address)
	return "   /   ".join(usable)


func _set_lobby_status(message: String) -> void:
	$UI/Lobby/Center/Panel/Content/Title.text = Branch.NAMES[branch_id] + ("   /   P2P   •   " if direct.selected else "   /   LAN   •   ") + _build_id
	status.text = message.replace("/4 players", "/2 players") if direct.selected else message
	if hosting and not direct.selected:
		status.text += "\nLAN IP    " + _host_addresses if not _host_addresses.is_empty() else "\nShare your computer’s LAN IP with the other players."
	address_input.visible = not hosting
	host_button.visible = not connected and not hosting
	join_button.visible = host_button.visible
	host_button.disabled = connected or hosting
	join_button.disabled = connected or hosting
	address_input.editable = not connected and not hosting
	port_input.editable = not connected and not hosting
	mode_option.disabled = connected and not hosting
	start_button.visible = hosting
	start_button.disabled = not hosting or roster.size() < 2 or match_running or roster.size() != multiplayer.get_peers().size() + 1
	var guest_list := PackedStringArray()
	for id in roster:
		if looks.has(id):
			var look: Dictionary = looks[id]
			guest_list.append("%s    •    %s  /  %s" % [_player_name(id), Closet.HATS[look.hat][0], Closet.OUTFITS[look.outfit][0]])
	var members: Label = $UI/Lobby/Center/Panel/Content/Looks
	members.text = "\n".join(guest_list)
	members.visible = not guest_list.is_empty()
	direct.refresh()


func host_game(port: int) -> bool:
	if connected or hosting or port < 1024 or port > 65535:
		return false
	var peer := ENetMultiplayerPeer.new()
	var error: Error = peer.create_server(port, Authority.MAX_PLAYERS - 1)
	if error != OK:
		_set_lobby_status("Could not host on port %d (error %d)." % [port, error])
		return false
	multiplayer.multiplayer_peer = peer
	hosting = true
	# Display on the host only. Do not send interface details to peers.
	_host_addresses = _private_addresses(IP.get_local_addresses())
	connected = true
	roster.assign([1])
	looks = {1: Closet.profile(party_records_path).look}
	_set_lobby_status("Hosting on UDP %d. Waiting for friends (1/4)." % port)
	return true


func join_game(address: String, port: int) -> bool:
	if connected or hosting or address.is_empty() or port < 1024 or port > 65535:
		return false
	var peer := ENetMultiplayerPeer.new()
	var error: Error = peer.create_client(address, port)
	if error != OK:
		_set_lobby_status("Could not connect (error %d)." % error)
		return false
	connected = true
	multiplayer.multiplayer_peer = peer
	_set_lobby_status("Connecting to host...")
	return true


func _connected_to_server() -> void:
	if direct.selected:
		direct.linked()
	_set_lobby_status("Connected. Waiting for the host to start.")
	if _can_send_to(1):
		_request_roster.rpc_id(1, Closet.profile(party_records_path).look)


func _connection_failed() -> void:
	if _closing:
		return
	_close_connection()
	if direct.selected:
		_set_lobby_status("Direct connection failed. Try a fresh invite or switch to LAN.")
		return
	_set_lobby_status("Connection failed. Check the host IP, UDP port and firewall.")


func _server_disconnected() -> void:
	if _closing:
		return
	if match_finished:
		# Keep the earned result onscreen, but detach the dead connection.
		if multiplayer.has_multiplayer_peer():
			multiplayer.multiplayer_peer = null
		direct.shutdown()
		connected = false
		hosting = false
		return
	_close_connection()
	_set_lobby_status("Host disconnected. Match ended without a result.")


func _peer_connected(peer_id: int) -> void:
	if not hosting:
		return
	if match_running or match_finished:
		multiplayer.multiplayer_peer.disconnect_peer(peer_id)
		return
	if direct.selected:
		direct.linked()
	_broadcast_roster()


func _peer_disconnected(peer_id: int) -> void:
	if _closing or not hosting:
		return
	if direct.selected:
		# Let SceneMultiplayer finish polling before detaching this peer.
		_direct_departure.call_deferred(direct.peer)
		return
	looks.erase(peer_id)
	if racers.has(peer_id):
		var racer: Node = racers[peer_id]
		racer.queue_free()
		racers.erase(peer_id)
		_inputs.erase(peer_id)
		_cart_models.erase(peer_id)
		authority.remove_player(peer_id)
		chaos.remove_player(peer_id)
		_pending_uses.erase(peer_id)
	if match_running:
		# Keep original slot/name/spawn assignments until the next lobby.
		# Snapshot also removes the departed racer on remaining clients.
		# Send on the next normal physics tick, after ENet removes the peer.
		_snapshot_accum = 0.05
	elif not match_finished:
		_broadcast_roster.call_deferred()


func _direct_departure(old_peer: WebRTCMultiplayerPeer) -> void:
	if not hosting or direct.peer != old_peer:
		return
	if match_finished:
		$UI/Results/Center/Panel/Content/NextMatch.hide()
		_closing = true
		multiplayer.multiplayer_peer = null
		direct.shutdown()
		hosting = false
		connected = false
		_closing = false
		return
	_close_connection()
	_set_lobby_status("Guest disconnected. Create a fresh invite to play again.")


func _broadcast_roster() -> void:
	if not hosting:
		return
	roster.assign([1])
	for id in multiplayer.get_peers():
		if _can_send_to(id) and looks.has(id):
			roster.append(id)
	roster.sort()
	for id in multiplayer.get_peers():
		if _can_send_to(id):
			_receive_roster.rpc_id(id, roster, looks, mode_option.selected, branch_id)
	_set_lobby_status("Lobby: %d/4 players. Start when everyone is ready." % roster.size())


@rpc("any_peer", "call_remote", "reliable")
func _request_roster(look: Dictionary) -> void:
	if hosting and not match_running and not match_finished:
		var id := multiplayer.get_remote_sender_id()
		if id == 1 or not multiplayer.get_peers().has(id):
			return
		looks[id] = Closet.safe_look(look)
		_broadcast_roster()


@rpc("authority", "call_remote", "reliable")
func _receive_roster(ids: Array, styles: Dictionary, selected_mode: int, store_id: int) -> void:
	if hosting or match_running or match_finished:
		return
	roster.assign(ids)
	_read_party_looks(ids, styles)
	branch_id = clampi(store_id,0,2)
	mode_option.select(Rules.valid_mode(selected_mode))
	_set_lobby_status("Lobby: %d/4 players. Waiting for host." % roster.size())


func _read_party_looks(ids: Array, styles: Dictionary) -> void:
	looks.clear()
	for id in ids:
		looks[id] = Closet.safe_look(styles.get(id))


func start_match() -> void:
	if not hosting or match_running or match_finished or roster.size() < 2 or roster.size() != multiplayer.get_peers().size() + 1:
		return
	_mode = Rules.valid_mode(mode_option.selected)
	if not authority.begin(roster, Catalog.product_ids(), Rules.item_count(_mode), MATCH_MS, Time.get_ticks_usec(), Time.get_ticks_msec()):
		_set_lobby_status("Unable to start match.")
		return
	var match_id: String = Crypto.new().generate_random_bytes(16).hex_encode()
	_begin_local_match(roster, _mode, authority.seed_value, match_id)
	for id in multiplayer.get_peers():
		if _can_send_to(id):
			_receive_start.rpc_id(id, roster, _mode, authority.seed_value, match_id, looks, branch_id)
	_send_snapshot()


@rpc("authority", "call_remote", "reliable")
func _receive_start(ids: Array, mode: int, seed_value: int, match_id: String, styles: Dictionary, store_id: int) -> void:
	if connected and not hosting and not match_running and not match_finished and MatchRecords.valid_match_id(match_id):
		_read_party_looks(ids, styles)
		branch_id = clampi(store_id,0,2)
		_begin_local_match(ids, mode, seed_value, match_id)


func _begin_local_match(ids: Array, mode: int, seed_value: int, match_id: String) -> void:
	_match_id = match_id
	last_party_record.clear()
	roster.assign(ids)
	_variation.call("apply", seed_value)
	if branch == null:
		branch = Branch.new()
		branch.name = "Branch"
		add_child(branch)
		branch.build($Store, $Stock, branch_id, true)
	else:
		branch.relocate()
	_scan_pickups()
	_set_npcs_running(true)
	chaos.begin(roster)
	_pending_shots.clear()
	_pending_uses.clear()
	_mode = Rules.valid_mode(mode)
	mode_option.select(_mode)
	match_running = true
	match_finished = false
	standings.clear()
	latest_state.clear()
	_local_yaw = 0.0
	_local_pitch = 0.0
	_seq = 0
	_send_accum = 0.0
	_snapshot_accum = 0.0
	_snapshot_sequence = 0
	_last_snapshot_sequence = -1
	_npc_targets.clear()
	for i in range(roster.size()):
		var id: int = roster[i]
		var racer: CharacterBody3D = RacerScene.instantiate()
		racer.name = "Player_%d" % id
		racers_root.add_child(racer)
		racer.global_position = SPAWNS[i]
		racer.call("configure", id == multiplayer.get_unique_id(), hosting, COLORS[i], looks.get(id, {}))
		racer.get_node("CharacterVisual/NameTag").text = _player_name(id)
		racers[id] = racer
		_cart_models[id] = {}
		_inputs[id] = {"throttle": 0.0, "sprint": false, "yaw": 0.0, "pitch": 0.0, "seq": -1, "time": Time.get_ticks_msec()}
	lobby.hide()
	results.hide()
	race_hud.bind_level(self, racers[multiplayer.get_unique_id()], _pickup_nodes)
	hud.show()
	_input_enabled = true
	if not Phone.enabled():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func fire_blaster() -> void:
	if not match_running or not _input_enabled:
		return
	var shooter = racers.get(multiplayer.get_unique_id())
	if shooter != null and not shooter.driving_delivery and shooter.shopper_view.blaster.remaining <= 0:
		if hosting:
			_pending_shots[1] = true
		elif _can_send_to(1):
			_request_shot.rpc_id(1,_match_id)


func _unhandled_input(event: InputEvent) -> void:
	if not match_running:
		return
	if event.is_action_pressed("ui_cancel") and not event.is_echo():
		_input_enabled = not _input_enabled
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if _input_enabled else Input.MOUSE_MODE_VISIBLE
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_V and _input_enabled:
		var racer: Node = racers.get(multiplayer.get_unique_id())
		if racer != null:
			racer.get("shopper_view").toggle_view()
		get_viewport().set_input_as_handled()
	elif Blaster.pressed(event) and _input_enabled:
		fire_blaster()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("use_item") and not event.is_echo() and _input_enabled:
		use_held_item()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and _input_enabled:
		var local_racer: Node = racers.get(multiplayer.get_unique_id())
		if local_racer != null and bool(local_racer.get("driving_delivery")):
			return
		_local_yaw = wrapf(_local_yaw - event.relative.x * 0.003, -PI, PI)
		_local_pitch = clampf(_local_pitch - event.relative.y * 0.003, -1.35, 1.35)


func _physics_process(delta: float) -> void:
	if not match_running:
		return
	var throttle: float = 0.0
	if _input_enabled:
		throttle = race_hud.pad.axis.y if race_hud.pad else Input.get_axis("move_back", "move_forward")
		var steering_racer: Node = racers.get(multiplayer.get_unique_id())
		var steering_scale: float = 0.67 if steering_racer != null and bool(steering_racer.get("driving_delivery")) else 1.0
		var turn: float = race_hud.pad.axis.x if race_hud.pad else Input.get_axis("steer_left", "steer_right")
		_local_yaw = wrapf(_local_yaw - turn * 1.85 * delta * steering_scale, -PI, PI)
	var local_id: int = multiplayer.get_unique_id()
	if racers.has(local_id):
		racers[local_id].get_node("CameraArm").rotation.x = _local_pitch
	var sprint_held := _input_enabled and (race_hud.pad.sprinting if race_hud.pad else Input.is_action_pressed("sprint"))
	_send_accum += delta
	if hosting:
		_inputs[1] = {"throttle": throttle, "sprint": sprint_held, "yaw": _local_yaw, "pitch": _local_pitch, "seq": _seq, "time": Time.get_ticks_msec()}
	elif _send_accum >= 0.05:
		_send_accum = 0.0
		_seq += 1
		if _can_send_to(1):
			var driving: bool = racers.has(local_id) and bool(racers[local_id].get("driving_delivery"))
			_submit_input.rpc_id(1, _match_id, _seq, throttle, _local_yaw, _local_pitch, driving, sprint_held)
	if not hosting:
		return
	var now: int = Time.get_ticks_msec()
	if authority.tick(now):
		_finish_host_match()
		return
	var positions: Dictionary = _racer_positions()
	chaos.tick(now, positions)
	for id in _pending_uses.keys():
		if racers.has(id):
			var direction: Vector3 = -racers[id].global_transform.basis.z
			var battery: bool = chaos.players[id].held == Chaos.QUACK
			var gun: Blaster = racers[id].shopper_view.blaster
			if chaos.try_use(int(id), now, positions, direction, gun.remaining > 0) and battery:
				_relay_effect(id,Vector3.ZERO,"",-1)
	for id in _pending_shots:
		_shoot(id,now)
	_pending_shots.clear()
	_pending_uses.clear()
	for id in racers:
		var racer: CharacterBody3D = racers[id]
		var command: Dictionary = _inputs[id]
		var drive: float = float(command["throttle"]) if now - int(command["time"]) < 500 else 0.0
		racer.call("simulate", drive, float(command["yaw"]), float(command["pitch"]), delta, chaos.motion_scale(int(id), now), bool(command["sprint"]))
		var prior_phase: int = int(authority.orders[id].phase)
		authority.evaluate_position(int(id), racer.global_position, _pickups, _checkouts, _delivery, District.address(authority.orders[id].completed_orders), now, racer.get_node("BasketCollision").global_position, _reverse_pickups)
		var new_phase: int = int(authority.orders[id].phase)
		if prior_phase != new_phase:
			if new_phase == Order.Phase.DRIVING:
				_switch_host_vehicle(int(id), true)
			elif prior_phase == Order.Phase.DRIVING and new_phase == Order.Phase.SHOPPING:
				_switch_host_vehicle(int(id), false)
	_snapshot_accum += delta
	if _snapshot_accum >= 0.05:
		_snapshot_accum = 0.0
		_send_snapshot()


func _switch_host_vehicle(id: int, driving: bool) -> void:
	chaos.vehicle(id, driving)
	var racer: CharacterBody3D = racers[id]
	var yaw: float = PI if driving else 0.0
	racer.call("set_delivery_driving", driving)
	racer.global_position = _delivery + Vector3(0, 0, 1.1) if driving else SPAWNS[clampi(roster.find(id), 0, SPAWNS.size() - 1)]
	racer.rotation.y = yaw
	racer.velocity = Vector3.ZERO
	_inputs[id]["throttle"] = 0.0
	_inputs[id]["sprint"] = false
	_inputs[id]["yaw"] = yaw
	_inputs[id]["pitch"] = 0.0
	if id == 1:
		_local_yaw = yaw
		_local_pitch = 0.0


func _racer_positions() -> Dictionary:
	var positions: Dictionary = {}
	for id in racers:
		positions[id] = racers[id].global_position
	return positions


@rpc("any_peer", "call_remote", "reliable")
func _request_shot(match_id: String) -> void:
	var id := multiplayer.get_remote_sender_id()
	if hosting and match_running and match_id == _match_id and id != 1 and racers.has(id):
		_pending_shots[id] = true


func _shoot(id: int, now: int) -> void:
	if not racers.has(id) or not chaos.can_fire(id,now):
		return
	var gun: Blaster = racers[id].shopper_view.blaster
	if gun.remaining > 0:
		return
	var shot := gun.trace(racers[id],$Shoppers,racers)
	var feedback := "Miss"
	if shot.rival != 0:
		feedback = "Quacked!" if chaos.stun(shot.rival,now) else "Protected"
	elif shot.worker >= 0:
		var worker := $Shoppers.get_child(shot.worker)
		if worker.quack(Blaster.STAFF_SECONDS):
			feedback = "Lane clear!"
		else:
			shot.worker = -1
			feedback = "Protected"
	_relay_effect(id,shot.point,feedback,shot.worker)


func _relay_effect(id: int, point: Vector3, feedback: String, worker: int) -> void:
	_shot_effect(_match_id,id,point,feedback,worker)
	for peer in multiplayer.get_peers():
		if _can_send_to(peer):
			_shot_effect.rpc_id(peer,_match_id,id,point,feedback,worker)


@rpc("authority", "call_remote", "reliable")
func _shot_effect(match_id: String, id: int, point: Vector3, feedback: String, worker: int) -> void:
	if match_id != _match_id or not match_running or not racers.has(id):
		return
	var gun: Blaster = racers[id].shopper_view.blaster
	if feedback.is_empty():
		gun.remaining = 0
		return
	if not hosting and worker >= 0 and worker < $Shoppers.get_child_count():
		$Shoppers.get_child(worker).quack(Blaster.STAFF_SECONDS)
	gun.play_shot(point,feedback)


func use_held_item() -> void:
	if not match_running:
		return
	if hosting:
		_pending_uses[1] = true
	elif _can_send_to(1):
		_request_use_item.rpc_id(1, _match_id)


@rpc("any_peer", "call_remote", "reliable")
func _request_use_item(match_id: String) -> void:
	if hosting and match_running and match_id == _match_id:
		var id: int = multiplayer.get_remote_sender_id()
		if racers.has(id) and id != 1:
			_pending_uses[id] = true


@rpc("any_peer", "call_remote", "unreliable_ordered", 0)
func _submit_input(match_id: String, sequence: int, throttle: float, yaw: float, pitch: float, driving: bool, sprint_held: bool) -> void:
	if not hosting or not match_running or match_id != _match_id:
		return
	var id: int = multiplayer.get_remote_sender_id()
	if not _inputs.has(id) or not racers.has(id) or id == 1 or driving != bool(racers[id].get("driving_delivery")):
		return
	if not is_finite(throttle) or not is_finite(yaw) or not is_finite(pitch):
		return
	if sequence <= int(_inputs[id]["seq"]):
		return
	_inputs[id] = {
		"seq": sequence,
		"throttle": clampf(throttle, -1.0, 1.0),
		"sprint": sprint_held,
		"yaw": wrapf(yaw, -PI, PI),
		"pitch": clampf(pitch, -1.35, 1.35),
		"time": Time.get_ticks_msec()
	}


func _send_snapshot() -> void:
	var poses: Dictionary = {}
	for id in racers:
		poses[id] = racers[id].call("pose")
	var state: Dictionary = authority.snapshot(Time.get_ticks_msec())
	state["match_id"] = _match_id
	state["poses"] = poses
	state["layout_signature"] = layout_signature()
	state["chaos"] = chaos.snapshot(Time.get_ticks_msec())
	var npc_poses: Dictionary = {}
	for npc in $Shoppers.get_children():
		npc_poses[str(npc.name)] = {"position": npc.global_position, "yaw": npc.rotation.y}
	state["npc_poses"] = npc_poses
	_apply_snapshot(state)
	var packet: PackedByteArray = SnapshotCodec.encode(state)
	if packet.is_empty():
		push_error("Could not encode party snapshot")
		return
	_snapshot_sequence += 1
	for id in multiplayer.get_peers():
		if _can_send_to(id):
			_receive_snapshot.rpc_id(id, _match_id, _snapshot_sequence, packet)


func _can_send_to(id: int) -> bool:
	if _closing or not multiplayer.has_multiplayer_peer():
		return false
	var peer := multiplayer.multiplayer_peer
	if peer == null or peer.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
		return false
	if peer is WebRTCMultiplayerPeer:
		return peer.has_peer(id) and peer.get_peer(id).get("connected", false)
	if not peer is ENetMultiplayerPeer:
		return false
	var endpoint: ENetPacketPeer = peer.get_peer(id)
	return endpoint != null and endpoint.get_state() == ENetPacketPeer.STATE_CONNECTED


@rpc("authority", "call_remote", "unreliable_ordered", 0)
func _receive_snapshot(match_id: String, sequence: int, packet: PackedByteArray) -> void:
	if not match_running or hosting or match_id != _match_id or sequence <= _last_snapshot_sequence:
		return
	var state: Dictionary = SnapshotCodec.decode(packet)
	if state.is_empty():
		return
	state["match_id"] = match_id
	_last_snapshot_sequence = sequence
	_apply_snapshot(state)


func _apply_snapshot(state: Dictionary) -> void:
	latest_state = state
	var chaos_state: Dictionary = state.get("chaos", {})
	_chaos_visuals.call("sync", chaos_state)
	var chaos_players: Dictionary = chaos_state.get("players", {})
	if not hosting:
		var npc_poses: Dictionary = state.get("npc_poses", {})
		for npc in $Shoppers.get_children():
			if npc_poses.has(str(npc.name)):
				var pose: Dictionary = npc_poses[str(npc.name)]
				var target: Vector3 = pose["position"]
				if not _npc_targets.has(str(npc.name)) or npc.global_position.distance_to(target) > 4.0:
					npc.global_position = target
					npc.rotation.y = float(pose["yaw"])
				_npc_targets[str(npc.name)] = pose
	var players: Dictionary = state.get("players", {})
	var poses: Dictionary = state.get("poses", {})
	var local_id: int = multiplayer.get_unique_id()
	for id in racers.keys():
		if not players.has(id):
			racers[id].queue_free()
			racers.erase(id)
			_cart_models.erase(id)
			continue
		var in_vehicle: bool = int(players[id].get("phase", 0)) == Order.Phase.DRIVING
		var changed: bool = bool(racers[id].call("set_delivery_driving", in_vehicle))
		if not hosting and poses.has(id):
			if changed and id == local_id:
				_local_yaw = float(poses[id]["yaw"])
				_local_pitch = 0.0
			racers[id].call("apply_pose", poses[id], id == local_id, changed)
		_sync_cart(int(id), players[id].get("collected", []))
		racers[id].call("set_stunned", int(chaos_players.get(id, {}).get("stun_ms", 0)) > 0)
	if not players.has(local_id):
		return
	var local: Dictionary = players[local_id]
	var required: Array = local.get("required", [])
	var collected: Array = local.get("collected", [])
	var delivering: bool = int(local.get("phase", 0)) == Order.Phase.DELIVERY
	var driving: bool = int(local.get("phase", 0)) == Order.Phase.DRIVING
	for item in _pickup_nodes:
		var marker: Label3D = _pickup_nodes[item].get_node("Marker")
		marker.text = String(item).to_upper()
		marker.visible = not delivering and not driving and required.has(item) and not collected.has(item)
	$DeliveryBay/Delivery.call("set_active", delivering)
	$DeliveryBay/Dropoff.call("set_active", driving)
	if driving:
		$DeliveryBay.select(local.completed_orders)
	var scores := {}
	var others: Array[Vector2] = []
	for id in roster:
		if not players.has(id):
			continue
		scores["You" if id == local_id else _player_name(id)] = players[id].earnings
		if id != local_id and poses.has(id):
			var p: Vector3 = poses[id].position
			others.append(Vector2(p.x, p.z))
	race_hud.party(scores, chaos_players.get(local_id, {}), others)
	race_hud.refresh(local, int(state.get("remaining_ms", 0)))


func _process(delta: float) -> void:
	if hosting or not match_running:
		return
	var weight: float = 1.0 - exp(-22.0 * delta)
	for npc in $Shoppers.get_children():
		if _npc_targets.has(str(npc.name)):
			var target: Dictionary = _npc_targets[str(npc.name)]
			npc.global_position = npc.global_position.lerp(target["position"], weight)
			npc.rotation.y = lerp_angle(npc.rotation.y, float(target["yaw"]), weight)


func _sync_cart(id: int, collected: Array) -> void:
	var models: Dictionary = _cart_models.get(id, {})
	for item in models.keys():
		if not collected.has(item):
			var stale: Node = models[item]
			if is_instance_valid(stale):
				stale.queue_free()
			models.erase(item)
	var cart: Node3D = racers[id].get_node("Cart")
	var slot: int = 0
	for item in collected:
		if slot >= CART_SLOTS:
			break
		if not models.has(item):
			var path: String = Catalog.model_path(StringName(item))
			if path.is_empty():
				continue
			var packed: PackedScene = load(path) as PackedScene
			if packed == null:
				continue
			var visual: Node3D = packed.instantiate() as Node3D
			cart.add_child(visual)
			models[item] = visual
		var model: Node3D = models[item]
		model.position = Vector3(-0.165 + 0.33 * float(slot % 2), -0.225, -0.345 + 0.23 * floorf(float(slot) / 2.0))
		model.scale = Vector3.ONE * 0.54
		slot += 1
	_cart_models[id] = models


func _finish_host_match() -> void:
	var final_rows: Array[Dictionary] = authority.standings()
	var final_state: Dictionary = authority.snapshot(Time.get_ticks_msec())
	final_state["match_id"] = _match_id
	for id in multiplayer.get_peers():
		if _can_send_to(id):
			_receive_finish.rpc_id(id, final_rows, final_state)
	_show_results(final_rows, final_state)


@rpc("authority", "call_remote", "reliable")
func _receive_finish(rows: Array, final_state: Dictionary) -> void:
	if match_running and not hosting and str(final_state.get("match_id", "")) == _match_id:
		_show_results(rows, final_state)


func _show_results(rows: Array, final_state: Dictionary) -> void:
	if match_finished or str(final_state.get("match_id", "")) != _match_id:
		return
	latest_state = final_state
	standings = rows
	match_running = false
	match_finished = true
	_set_npcs_running(false)
	_input_enabled = false
	hud.hide()
	results.show()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var lines: PackedStringArray = PackedStringArray()
	for row in rows:
		lines.append("#%d  %s   $%d   (%d deliveries)" % [int(row["place"]), _player_name(int(row["peer_id"])), int(row["earnings"]), int(row["orders"])])
	lines.append("")
	var local_id: int = multiplayer.get_unique_id()
	var player_results: Dictionary = final_state.get("players", {})
	if player_results.has(local_id):
		last_party_record = MatchRecords.record_party_match(_mode, int(player_results[local_id].get("earnings", 0)), _match_id, party_records_path)
		if bool(last_party_record.get("saved", false)):
			lines.append("TAKE-HOME MONEY ADDED | WALLET " + Closet.cash(int(last_party_record.get("wallet", 0))))
			var goal := Closet.goal_status(Closet.profile(party_records_path))
			if not goal.is_empty():
				lines.append(goal)
		else:
			lines.append("Local earnings could not be saved.")
	$UI/Results/Center/Panel/Content/NextMatch.visible = hosting
	results_label.text = "\n".join(lines)


func _player_name(id: int) -> String:
	if id == 1:
		return "Host"
	var index: int = roster.find(id)
	return "Shopper %d" % (index + 1) if index >= 0 else "Shopper"


func _next_match() -> void:
	if not hosting or not match_finished:
		return
	for id in multiplayer.get_peers():
		if _can_send_to(id):
			_receive_lobby_reset.rpc_id(id, _match_id)
	_reset_to_lobby()
	_broadcast_roster()


@rpc("authority", "call_remote", "reliable")
func _receive_lobby_reset(match_id: String) -> void:
	if not hosting and match_finished and match_id == _match_id:
		_reset_to_lobby()
		_set_lobby_status("Connected. Waiting for the next match.")
		if _can_send_to(1):
			_request_roster.rpc_id(1, Closet.profile(party_records_path).look)


func _reset_to_lobby() -> void:
	for racer in racers.values():
		if is_instance_valid(racer):
			racers_root.remove_child(racer)
			racer.queue_free()
	racers.clear()
	_inputs.clear()
	_cart_models.clear()
	latest_state.clear()
	_npc_targets.clear()
	standings.clear()
	_variation.call("reset")
	_scan_pickups()
	for item in _pickup_nodes:
		_pickup_nodes[item].get_node("Marker").hide()
	$DeliveryBay/Delivery.call("set_active", false)
	$DeliveryBay/Dropoff.call("set_active", false)
	_set_npcs_running(false)
	_chaos_visuals.call("clear")
	chaos = Chaos.new()
	_pending_uses.clear()
	authority = Authority.new()
	_match_id = ""
	last_party_record.clear()
	match_running = false
	match_finished = false
	_input_enabled = false
	lobby.show()
	hud.hide()
	results.hide()
	lobby_camera.make_current()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _close_connection() -> void:
	_closing = true
	if multiplayer.has_multiplayer_peer():
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = null
	direct.shutdown()
	_reset_to_lobby()
	roster.clear()
	looks.clear()
	connected = false
	hosting = false
	_closing = false


func _return_to_menu() -> void:
	_close_connection()
	get_tree().change_scene_to_file("res://ui/main_menu.tscn")


func _exit_tree() -> void:
	_closing = true
	if multiplayer.has_multiplayer_peer() and (hosting or connected):
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = null
	if is_instance_valid(direct):
		direct.shutdown()
