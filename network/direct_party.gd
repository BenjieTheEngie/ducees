extends Node

## One host and one guest. SceneMultiplayer owns polling once the peer is attached.
## Signaling stays out of band, so there is no lobby service or shared secret.
const Invite = preload("res://network/invite.gd")
const S = preload("res://ui/shop_style.gd")
const STUN := "stun:stun.cloudflare.com:3478"
const HOST := 1
const GUEST := 2
enum Phase { IDLE, GATHER, INVITE, REPLY, CONNECTING, PLAY }
var phase := Phase.IDLE
var selected := false
var game
var pc: WebRTCPeerConnection
var peer: WebRTCMultiplayerPeer
var session := ""
var local_sdp := ""
var ice := []
var code := ""
var deadline := 0
var settling := 0
var has_public := false
var failure := ""
var switch_btn: Button
var actions := VBoxContainer.new()
var create_btn: Button
var paste_btn: Button
var copy_btn: Button
var cancel_btn: Button
var privacy := Label.new()


func _button(parent: Control, caption: String, action: Callable, bg: Color, fg: Color) -> Button:
	var b := Button.new()
	b.text = caption
	b.custom_minimum_size.y = 40
	S.paint(b, bg, fg, 17)
	b.pressed.connect(action)
	parent.add_child(b)
	return b


func setup(level) -> void:
	game = level
	if OS.has_feature("windows") and not OS.has_feature("editor") and not ClassDB.class_exists("WebRTCLibPeerConnection"):
		var path := OS.get_executable_path().get_base_dir().path_join("webrtc_native.gdextension")
		if FileAccess.file_exists(path):
			GDExtensionManager.load_extension(path)
	var content: VBoxContainer = game.status.get_parent()
	content.custom_minimum_size.x = 500
	switch_btn = _button(content, "Online P2P    •    2 players", toggle, S.NAVY, S.PAPER)
	content.move_child(switch_btn, 1)
	switch_btn.visible = ClassDB.class_exists("WebRTCLibPeerConnection")
	content.add_child(actions)
	content.move_child(actions, game.start_button.get_index())
	actions.add_theme_constant_override("separation", 8)
	create_btn = _button(actions, "Create invite", host, S.GOLD, S.INK)
	copy_btn = _button(actions, "Copy invite", copy, S.GOLD, S.INK)
	paste_btn = _button(actions, "Paste invite", paste, S.SEA, S.PAPER)
	cancel_btn = _button(actions, "Cancel connection", cancel, S.PAPER, S.INK)
	privacy.text = "Share codes privately. They contain your network addresses.\nCloudflare STUN helps find a direct route. No relay."
	privacy.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	privacy.add_theme_font_size_override("font_size", 14)
	privacy.add_theme_color_override("font_color", S.FOG)
	actions.add_child(privacy)
	actions.hide()


func toggle() -> void:
	if game.connected or phase != Phase.IDLE:
		return
	selected = not selected
	game._set_lobby_status("Create an invite or copy your friend’s invite and paste it here." if selected else "Host on LAN or enter the host’s IP address.")


func refresh() -> void:
	switch_btn.visible = not game.connected and ClassDB.class_exists("WebRTCLibPeerConnection")
	switch_btn.text = "Back to LAN    •    2–4 players" if selected else "Online P2P    •    2 players"
	actions.visible = selected and phase != Phase.PLAY
	if not selected:
		game.port_input.show()
		game.mode_option.show()
		return
	game.host_button.hide()
	game.join_button.hide()
	game.port_input.hide()
	game.address_input.hide()
	game.mode_option.visible = game.hosting or phase == Phase.IDLE
	game.start_button.visible = game.hosting and phase == Phase.PLAY
	create_btn.visible = phase == Phase.IDLE
	cancel_btn.visible = phase != Phase.IDLE
	paste_btn.visible = phase in [Phase.IDLE, Phase.INVITE]
	paste_btn.text = "Paste invite" if phase == Phase.IDLE else "Paste reply"
	copy_btn.visible = phase in [Phase.INVITE, Phase.REPLY]
	copy_btn.text = "Copy invite" if phase == Phase.INVITE else "Copy reply"


func copy() -> void:
	if phase not in [Phase.INVITE, Phase.REPLY] or code.is_empty():
		return
	DisplayServer.clipboard_set(code)
	if DisplayServer.clipboard_get() != code:
		game._set_lobby_status("Could not copy. Check clipboard access and try again.")
		return
	var msg := "Invite copied. Send it privately, then paste their reply." if game.hosting else "Reply copied. Send it to the host now and keep this open."
	game._set_lobby_status(msg + _route_note())


func paste() -> void:
	accept_code(DisplayServer.clipboard_get())


func accept_code(text: String, discover := true) -> void:
	if phase not in [Phase.IDLE, Phase.INVITE] or not selected:
		return
	var kind := "offer" if phase == Phase.IDLE else "answer"
	var msg := Invite.unpack(text, game._build_id, kind, session)
	if msg.has("error"):
		game._set_lobby_status(msg.error)
		return
	if kind == "offer":
		if not _begin(false, msg.session, discover):
			return
	else:
		phase = Phase.CONNECTING
		deadline = Time.get_ticks_msec() + 35000
		game._set_lobby_status("Connecting to your guest…")
	if pc.set_remote_description(kind, msg.sdp) != OK:
		_fail("Could not read that connection. Create a new invite.")
		return
	for row in msg.ice:
		if pc.add_ice_candidate(row[0], 0, row[1]) != OK:
			_fail("Could not use the network addresses. Try a new invite.")
			return


func host(discover := true) -> void:
	if not selected or phase != Phase.IDLE:
		return
	var nonce := Crypto.new().generate_random_bytes(16).hex_encode()
	if _begin(true, nonce, discover) and pc.create_offer() != OK:
		_fail("Could not create an invite. Please retry.")


func _begin(is_host: bool, nonce: String, discover: bool) -> bool:
	if game.connected or not ClassDB.class_exists("WebRTCLibPeerConnection"):
		return false
	session = nonce
	pc = WebRTCPeerConnection.new()
	peer = WebRTCMultiplayerPeer.new()
	var config := {"iceServers":[{"urls":[STUN]}]} if discover else {}
	if pc.initialize(config) != OK:
		_fail("WebRTC failed to initialize. Extract the full ZIP.")
		return false
	pc.session_description_created.connect(_description)
	pc.ice_candidate_created.connect(_candidate)
	var err := peer.create_server() if is_host else peer.create_client(GUEST)
	if err != OK or peer.add_peer(pc, GUEST if is_host else HOST) != OK:
		_fail("Could not open a direct connection. Please retry.")
		return false
	phase = Phase.GATHER
	deadline = Time.get_ticks_msec() + 14000
	game.hosting = is_host
	game.connected = true
	if is_host:
		game.roster.assign([HOST])
		game.looks = {HOST: game.Closet.profile(game.party_records_path).look}
	game.multiplayer.multiplayer_peer = peer
	game._set_lobby_status("Finding a route for your invite…" if is_host else "Preparing your reply…")
	return true


func _description(kind: String, sdp: String) -> void:
	if phase != Phase.GATHER:
		return
	if pc.set_local_description(kind, sdp) != OK:
		failure = "Could not prepare a direct connection."
	else:
		local_sdp = sdp


func _candidate(mid: String, _index: int, candidate: String) -> void:
	if phase == Phase.GATHER and ice.size() < 48:
		ice.append([mid, candidate])
		has_public = has_public or candidate.contains(" typ srflx ")
		settling = 0


func _route_note() -> String:
	return "" if has_public else "\nNo public route found. Separate networks may fail."


func _process(_delta: float) -> void:
	if phase in [Phase.IDLE, Phase.PLAY]:
		return
	var now := Time.get_ticks_msec()
	if not failure.is_empty():
		_fail(failure)
		return
	if peer == null or not peer.has_peer(GUEST if game.hosting else HOST):
		_fail("Direct connection failed. Try a fresh invite or switch to LAN.")
		return
	if phase == Phase.GATHER and not local_sdp.is_empty():
		if pc.get_gathering_state() == WebRTCPeerConnection.GATHERING_STATE_COMPLETE or now >= deadline - 1000:
			# Allow queued candidate callbacks to drain before sealing the code.
			if settling == 0:
				settling = now + 150
			elif now >= settling:
				code = Invite.pack(game._build_id, session, "offer" if game.hosting else "answer", local_sdp, ice)
				if code.is_empty():
					_fail("No usable address found. Check your connection and retry.")
					return
				phase = Phase.INVITE if game.hosting else Phase.REPLY
				deadline = now + (300000 if game.hosting else 90000)
				var msg := "Copy the invite and send it to your friend." if game.hosting else "Copy your reply and send it back to the host now."
				game._set_lobby_status(msg + _route_note())
				return
	if now >= deadline:
		_fail("Invite expired. Create a fresh one." if phase == Phase.INVITE else "Direct route timed out. Try again or switch to LAN.")


func linked() -> void:
	phase = Phase.PLAY
	_clear_codes()


func _clear_codes() -> void:
	code = ""
	ice.clear()
	local_sdp = ""
	session = ""
	settling = 0
	has_public = false
	failure = ""


func shutdown() -> void:
	phase = Phase.IDLE
	_clear_codes()
	if pc != null:
		pc.close()
	pc = null
	peer = null


func cancel() -> void:
	_fail("Cancelled. You can start again or return to LAN.")


func _fail(reason: String) -> void:
	game._close_connection()
	game._set_lobby_status(reason)
