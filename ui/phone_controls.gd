extends Control

## Portrait and browser chrome are handled by the phone shell. All input is
## in the same landscape canvas coordinates as the HUD, independent of DPI.
const S = preload("res://ui/shop_style.gd")
const INK := Color("102f39e9")
const RADIUS := 94.0
var stick := Vector2.ZERO
var axis := Vector2.ZERO
var sprinting := false
var _drive_id := -1
var _aim_id := -1
var _last := Vector2.ZERO
var _hud
var _level
var _racer
var _party := false
var _driving := false
var _exit_pending := 0.0


static func enabled() -> bool:
	return OS.has_feature("phone") or OS.has_feature("ios") or OS.get_cmdline_user_args().has("--phone")


func bind(hud, level, racer, party: bool) -> void:
	_hud = hud
	_level = level
	_racer = racer
	_party = party
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	reset()
	if _party:
		_level.leave_button.hide()
	_driving = _racer.driving_delivery


func reset() -> void:
	_drive_id = -1
	_aim_id = -1
	_exit_pending = 0
	stick = Vector2.ZERO
	axis = Vector2.ZERO
	sprinting = false
	queue_redraw()


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_PAUSED, NOTIFICATION_VISIBILITY_CHANGED]:
		reset()


func _process(delta: float) -> void:
	if not is_visible_in_tree() or not is_instance_valid(_racer):
		return
	if _driving != _racer.driving_delivery:
		reset()
		_driving = _racer.driving_delivery
	_exit_pending = maxf(0, _exit_pending-delta)
	queue_redraw()


func inset() -> float:
	return clampf((size.x-1152.0)*0.5,0,80)


func origin() -> Vector2:
	return Vector2(146+inset()*0.65,size.y-161)


func fire_center() -> Vector2:
	return Vector2(size.x-130-inset()*0.65,size.y-146)


func _steer(p: Vector2) -> void:
	stick = (p-origin())/RADIUS
	axis.x = signf(stick.x)*clampf((absf(stick.x)-0.16)/0.81,0,1)
	axis.y = -signf(stick.y)*clampf((absf(stick.y)-0.14)/0.54,0,1)
	sprinting = not _driving and stick.y < -1.07


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not is_instance_valid(_racer) or get_tree().paused:
		return
	# Safari synthesizes mouse events for the first finger. Leave these
	# enabled for menus and consume them exclusively during gameplay.
	if event is InputEventMouse:
		get_viewport().set_input_as_handled()
		return
	if not (event is InputEventScreenTouch or event is InputEventScreenDrag):
		return
	get_viewport().set_input_as_handled()
	var p: Vector2 = get_global_transform_with_canvas().affine_inverse()*event.position
	if event is InputEventScreenTouch:
		if event.pressed and not event.canceled:
			_press(event.index,p)
		else:
			if _drive_id == event.index:
				_drive_id = -1
				_steer(origin())
			if _aim_id == event.index:
				_aim_id = -1
	elif event.index == _drive_id:
		_steer(p)
	elif event.index == _aim_id:
		var delta := (p-_last)*0.0042
		_last = p
		if _party and not _driving:
			_level._local_yaw = wrapf(_level._local_yaw-delta.x,-PI,PI)
			_level._local_pitch = clampf(_level._local_pitch-delta.y,-0.85,0.75)
		elif not _driving:
			_racer.rotate_y(-delta.x)
			_racer.camera_arm.rotation.x = clampf(_racer.camera_arm.rotation.x-delta.y,-0.85,0.75)


func _press(id: int,p: Vector2) -> void:
	var right := size.x - p.x - inset()
	if right < 225 and p.y < (257 if _hud.map_open else 95):
		_hud.map_open = not _hud.map_open
		_hud.queue_redraw()
	elif right < 314 and p.y < 95:
		if _party:
			if _exit_pending > 0:
				_level._return_to_menu()
			else:
				_exit_pending = 2.5
		else:
			reset()
			_level._fire = false
			_level.get_node("PauseMenu")._pause()
	elif right < 401 and p.y < 95 and not _driving:
		_racer.shopper_view.toggle_view()
	elif p.distance_to(fire_center()) < 88:
		if _driving:
			if _party:
				_level.use_held_item()
			else:
				_level.get_node("DeliveryBay").drop(_racer)
		elif _party:
			_level.fire_blaster()
		else:
			_level._fire = true
	elif _party and not _driving and p.distance_to(fire_center()+Vector2(-146,0)) < 58:
		_level.use_held_item()
	elif p.x < 305+inset()*0.65 and p.y > size.y-330:
		if _drive_id == -1:
			_drive_id = id
			_steer(p)
	elif _aim_id == -1:
		_aim_id = id
		_last = p


func _text(p: Vector2, text: String, px: int, color: Color) -> void:
	draw_string(S.font(900),p+Vector2(-130,px*0.34),text,HORIZONTAL_ALIGNMENT_CENTER,260,px,color)


func _draw() -> void:
	if not is_instance_valid(_racer) or not is_visible_in_tree():
		return
	var pos := origin()
	var meter = _racer.sprint
	var tint := S.GOLD if sprinting else S.MINT
	draw_circle(pos,RADIUS,Color("112f3cbb"),true,-1,true)
	draw_circle(pos,RADIUS,S.MINT,false,3,true)
	for i in range(4):
		var angle := i*PI/2
		var tip := pos+Vector2.UP.rotated(angle)*76
		draw_polyline(PackedVector2Array([tip+Vector2(-11,10).rotated(angle),tip,tip+Vector2(11,10).rotated(angle)]),S.MINT,4,true)
	draw_circle(pos+stick.limit_length(1.0)*68,35,tint,true,-1,true)
	var caption := "DRIVE" if _driving else ("REST" if meter.exhausted else "SPRINT")
	draw_style_box(S.frame(INK,14),Rect2(pos+Vector2(-72,-145),Vector2(144,40)))
	_text(pos+Vector2(0,-126),caption,19,S.GOLD)
	if not _driving:
		draw_arc(pos,101,-PI/2,-PI/2+TAU*meter.charge,64,S.GOLD if not meter.exhausted else S.RED,5,true)
	var fire := fire_center()
	var gun = _racer.shopper_view.blaster
	var ready: bool = gun.remaining <= 0
	if _driving:
		ready = _racer.global_position.z >= 29 and (_hud._powers.get("held","") != "" if _party else _hud.district.available)
	var title := ("PEEL" if ready else "WAIT") if _driving else ("QUACK" if ready else "%.1f s" % gun.remaining)
	if _driving and not (_hud._powers.get("held","") != "" if _party else _hud.district.available):
		title = "USED"
	draw_circle(fire,76,INK,true,-1,true)
	draw_circle(fire,67,S.GOLD if ready else S.MINT,true,-1,true)
	_text(fire,title,25,S.INK)
	if not _driving and not ready:
		draw_arc(fire,72,-PI/2,TAU*(1.0-gun.remaining/gun.RECHARGE)-PI/2,56,S.GOLD,6,true)
	if _party and not _driving:
		draw_circle(fire+Vector2(-146,0),50,INK,true,-1,true)
		_text(fire+Vector2(-146,0),"USE",20,S.MINT)
	var menu := Vector2(size.x-inset()-267,53)
	draw_circle(menu,38,INK,true,-1,true)
	if _party:
		_text(menu,"Sure?" if _exit_pending>0 else "Exit",19,S.PAPER)
	else:
		for dx in [-12,4]:
			draw_rect(Rect2(menu+Vector2(dx,-14),Vector2(8,28)),S.PAPER)
	if not _driving:
		var cam := menu - Vector2(86,0)
		draw_circle(cam,38,INK,true,-1,true)
		draw_rect(Rect2(cam+Vector2(-20,-12),Vector2(40,27)),S.PAPER)
		draw_rect(Rect2(cam+Vector2(-10,-17),Vector2(20,6)),S.PAPER)
		draw_circle(cam,10,INK)
		draw_circle(cam,6,S.PAPER)
	if not _hud.map_open:
		draw_style_box(S.frame(INK,20),Rect2(size.x-inset()-207,17,190,71))
		_text(Vector2(size.x-inset()-112,52),"Show map",21,S.MINT)
