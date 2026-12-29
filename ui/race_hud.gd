extends Control

const Phone = preload("res://ui/phone_controls.gd")

## Shared by practice, delivery matches and hosted games. Pins come from the
## actual stock for this match. No score, movement or inventory is set here.
const Blaster = preload("res://game/blaster.gd")
const S = preload("res://ui/shop_style.gd")
const Rules = preload("res://game/round_rules.gd")
const Order = preload("res://game/delivery_order.gd")
const Variation = preload("res://store/store_variation.gd")
const DARK := Color("102f39f5")
const MAP_TILE := Color("29616a")
const MUTED := Color("a7c7c6")
const RIVAL := Color("ff907f")

const District = preload("res://store/district.gd")
var district: District
var branch
var pad: Phone
var map_open := true
var objective := ""
var targets: Dictionary = {}
var nearest := ""
var _locations: Dictionary = {}
var _goals: Dictionary = {}
var _racer: Node3D
var _order: Dictionary = {}
var _practice := false
var _clock := 0
var _scores: Dictionary = {}
var _powers: Dictionary = {}
var _others: Array[Vector2] = []
var _cartons: Array[Vector2] = []
var _notice := ""
var _last_message := ""
var _notice_until := 0
var _boxes: Dictionary = {}
var _distance := 0.0
var _bearing := 0.0
var _map_origin: Vector2
var _map_scale: float


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(queue_redraw)


func bind_level(level: Node, racer: Node3D, pickups: Dictionary, practice := false) -> void:
	_racer = racer
	if Phone.enabled():
		if not pad:
			pad = Phone.new()
			add_child(pad)
		var party_game := level.has_method("use_held_item")
		pad.bind(self,level,racer,party_game)
		if not party_game:
			racer.pad = pad
	district = level.get_node("DeliveryBay")
	branch = level.get_node("Branch")
	_practice = practice
	_order = {}
	_scores = {}
	_powers = {}
	_last_message = ""
	_notice = ""
	_others.clear()
	targets.clear()
	_locations.clear()
	_cartons.clear()
	for item in pickups:
		var spot: Node3D = pickups[item]
		spot.follow(racer)
		var hint := str(spot.get("location_hint")).replace("Fridge / freezer", "Cold case")
		_locations[item] = {"hint":hint, "spot":spot}
	for box in get_tree().get_nodes_in_group("variant_obstacles"):
		if level.is_ancestor_of(box):
			_cartons.append(_flat(box.global_position))
	_goals = {
		"Checkout 1": _flat(level.get_node("CheckoutOne").global_position),
		"Checkout 2": _flat(level.get_node("CheckoutTwo").global_position),
		"Load van": _flat(level.get_node("DeliveryBay/Delivery").global_position),
		"Drop-off": _flat(level.get_node("DeliveryBay/Dropoff").global_position)
	}
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if is_visible_in_tree() and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_M:
		map_open = not map_open
		queue_redraw()
		get_viewport().set_input_as_handled()


func party(scores: Dictionary, effects: Dictionary, others: Array[Vector2]) -> void:
	_scores = scores
	_powers = effects
	_others = others


static func _flat(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)


func refresh(order: Dictionary, clock_ms: int, message := "") -> void:
	if not is_instance_valid(_racer):
		return
	_clock = maxi(0, clock_ms)
	if message != _last_message:
		_last_message = message
		if message.begins_with("Still missing") or message.begins_with("Delivered!"):
			_notice = message
			_notice_until = Time.get_ticks_msec() + 2100
		else:
			_notice = ""
	if not _order.is_empty() and int(order.earnings) > int(_order.earnings):
		_notice = "Delivered!   +$%d" % (int(order.earnings) - int(_order.earnings))
		_notice_until = Time.get_ticks_msec() + 2100
	_order = order
	targets.clear()
	match int(order.phase):
		Order.Phase.DRIVING:
			objective = "DRIVE TO DROP-OFF"
			targets["Drop-off"] = _flat(District.address(order.completed_orders))
		Order.Phase.DELIVERY:
			objective = "LOAD THE VAN OUTSIDE"
			targets["Load van"] = _goals["Load van"]
		_:
			objective = "SHOPPING LIST"
			for item in order.required:
				if not order.collected.has(item) and _locations.has(item):
					targets[str(item)] = _flat(_locations[item].spot.closest_face(_racer.global_position))
			if targets.is_empty() and not order.required.is_empty():
				objective = "GO TO CHECKOUT"
				for lane in ["Checkout 1", "Checkout 2"]:
					targets[lane] = _goals[lane]
	nearest = ""
	_distance = INF
	var here := _flat(_racer.global_position)
	for label in targets:
		var offset: Vector2 = targets[label] - here
		if offset.length() < _distance:
			_distance = offset.length()
			nearest = label
			_bearing = _flat(-_racer.global_basis.z).angle_to(offset)
	queue_redraw()


func finish_drive(won: bool) -> void:
	_notice = ("Delivered!    /    " if _order.get("rally",false) else _notice + "    /    ") + ("Beat the rival!" if won else "Rival arrived first")
	_notice_until = Time.get_ticks_msec() + 2400


func _panel(rect: Rect2, color: Color, radius := 11) -> void:
	var key := Vector2i(color.to_rgba32(), radius)
	if not _boxes.has(key):
		_boxes[key] = S.frame(color, radius)
	draw_style_box(_boxes[key], rect)


func _word(pos: Vector2, value: String, px: int, ink: Color, right := 0.0) -> void:
	draw_string(S.font(), pos, value, HORIZONTAL_ALIGNMENT_RIGHT if right > 0 else HORIZONTAL_ALIGNMENT_LEFT, right if right > 0 else -1.0, px, ink)


func _arrow(at: Vector2, heading: float, ink: Color, length: float) -> void:
	var triangle := PackedVector2Array()
	for v in [Vector2(0,-1), Vector2(0.73,0.77), Vector2(0,0.46), Vector2(-0.73,0.77)]:
		triangle.append(at + v.rotated(heading) * length)
	draw_colored_polygon(triangle, ink)


func _draw() -> void:
	if _order.is_empty() or not is_instance_valid(_racer):
		return
	var left := 0.0
	if pad:
		# Allow landscape camera cutouts and leave room for the home indicator.
		left = pad.inset()
		draw_set_transform(Vector2(left,0))
	var items: Array = _order.required
	var got: Array = _order.collected
	var shopping := objective == "SHOPPING LIST"
	var rally: bool = _order.get("rally",false)
	_panel(Rect2(17, 17, 238, 52), DARK)
	_word(Vector2(31, 51), Rules.format_time(_clock), 25, RIVAL if _clock < 30000 and not _practice and not rally else S.PAPER)
	_word(Vector2(138, 51), "Van Rally" if rally else ("Practice" if _practice else "$%d" % _order.earnings), 18 if _practice or rally else 24, S.GOLD, 102)
	_panel(Rect2(17, 76, 238, 39 + 25 * items.size() if shopping else 39), S.PAPER)
	_word(Vector2(31, 101), objective, 16, S.SEA)
	if shopping:
		_word(Vector2(180, 101), "%d / %d" % [got.size(), items.size()], 16, S.SEA, 60)
		for i in range(items.size()):
			var item = items[i]
			var done := got.has(item)
			var y := 126 + 25 * i
			var current := str(item) == nearest
			if current:
				_panel(Rect2(24, y - 18, 224, 23), S.GOLD, 5)
			draw_circle(Vector2(38, y - 6), 6, S.SEA if done else S.INK, done, -1.0 if done else 1.8, true)
			if done:
				draw_polyline(PackedVector2Array([Vector2(35,y-6),Vector2(37,y-4),Vector2(41,y-8)]), S.PAPER, 1.5, true)
			_word(Vector2(53,y), str(item), 17, S.FOG if done else S.INK)
			_word(Vector2(146,y), str(_locations.get(item, {}).get("hint", "")), 15, S.INK if current else S.SEA, 94)
	if rally:
		_panel(Rect2(17,121,238,30),DARK)
		_word(Vector2(31,142),"Stop   %d / %d" % [_order.completed_orders+1,District.STOPS.size()],15,S.MINT)
		_word(Vector2(124,142),"Wins   %d" % _order.wins,15,S.GOLD,115)
	elif not _practice:
		var y := 121 + (25 * items.size() if shopping else 0)
		_panel(Rect2(17,y,238,30), DARK, 9)
		_word(Vector2(31,y+21), "Delivered   %d" % _order.completed_orders, 15, S.MINT)
		_word(Vector2(134,y+21), "+$%d / order" % (Order.BASE_PAY + Order.ITEM_PAY * items.size()), 14, S.GOLD, 106)
	if _order.phase == Order.Phase.DRIVING:
		_drive_panel()
	if pad:
		draw_set_transform(Vector2.ZERO)
	if map_open:
		_draw_map()
	if not _scores.is_empty():
		if pad:
			draw_set_transform(Vector2(0,35))
		_draw_party()
		draw_set_transform(Vector2.ZERO)
	if pad and _order.phase != Order.Phase.DRIVING:
		_draw_blaster()
	elif _order.phase != Order.Phase.DRIVING and (_scores.is_empty() or Input.mouse_mode != Input.MOUSE_MODE_VISIBLE):
		_draw_blaster()
		_draw_sprint()
	if not pad:
		_panel(Rect2(17, size.y-48, 215, 32), DARK, 9)
		_word(Vector2(30, size.y-26), "M   Map     /     " + ("W S   Drive" if _order.phase == Order.Phase.DRIVING else "V   Camera"), 15, S.PAPER)
	if not nearest.is_empty():
		var cx := floorf(size.x * 0.5)
		if pad:
			draw_set_transform(Vector2(0,-31))
		_panel(Rect2(cx-115, size.y-63, 230, 46), DARK, 23)
		_arrow(Vector2(cx-88, size.y-40), _bearing, S.GOLD, 13)
		_word(Vector2(cx-65,size.y-34), nearest, 18, S.PAPER)
		_word(Vector2(cx+37,size.y-34), "%d m" % ceili(_distance), 17, S.GOLD, 56)
	draw_set_transform(Vector2.ZERO)
	if _notice != "" and Time.get_ticks_msec() < _notice_until:
		var span := S.font().get_string_size(_notice, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 32
		var x := (size.x - span) / 2
		_panel(Rect2(x, 18, span, 36), S.GOLD)
		_word(Vector2(x+16,42), _notice, 16, S.INK)


func _draw_blaster() -> void:
	var gun: Blaster = _racer.shopper_view.blaster
	var y := size.y-161
	var ready := gun.remaining <= 0
	var tint := S.GOLD if ready else S.MINT
	if not pad:
		_panel(Rect2(17,y,215,41),DARK,9)
		_panel(Rect2(29,y+9,53,22),tint,5)
		_word(Vector2(39,y+25),"LMB",13,S.INK)
		_word(Vector2(91,y+25),"Quack" if ready else "Charge",15,S.PAPER)
		_word(Vector2(157,y+25),"Ready" if ready else "%.1fs" % gun.remaining,14,tint,62)
	var camera := get_viewport().get_camera_3d()
	if not camera:
		return
	var aim := Blaster.origin(_racer) + Blaster.aim(_racer)*5.5
	if camera.is_position_behind(aim):
		return
	var center := camera.unproject_position(aim) * size / get_viewport_rect().size
	draw_circle(center,3,DARK)
	draw_circle(center,1.7,Color.WHITE)
	draw_arc(center,10,0,TAU,32,DARK,3,true)
	draw_arc(center,10,-PI/2,TAU*(1-gun.remaining/Blaster.RECHARGE)-PI/2,32,tint,2,true)
	if gun.flash > 0:
		_panel(Rect2(center.x-65,center.y+35,130,31),DARK)
		_word(center+Vector2(-53,56),gun.feedback,15,S.GOLD,106)


func _draw_sprint() -> void:
	var meter = _racer.get("sprint")
	if meter == null:
		return
	var y := size.y - 113.0
	var color := RIVAL if meter.exhausted else (S.GOLD if meter.active else S.JADE)
	var label := "Recover" if meter.exhausted else ("Sprinting" if meter.active else "Sprint")
	_panel(Rect2(17, y, 215, 58), DARK, 11)
	_panel(Rect2(29, y+9, 53, 21), color if meter.active else S.MINT, 5)
	_word(Vector2(35, y+24), "SHIFT", 13, S.INK)
	_word(Vector2(91, y+25), label, 15, S.PAPER)
	_word(Vector2(166, y+25), "%d%%" % roundi(meter.charge*100.0), 14, S.PAPER, 53)
	for i in range(10):
		var x := 29.0 + 19.35*i
		_panel(Rect2(x, y+38, 17, 9), MAP_TILE, 3)
		var ratio := clampf(meter.charge * 10.0 - i, 0.0, 1.0)
		if ratio > 0.01:
			_panel(Rect2(x, y+38, 17*ratio, 9), color, 3)


func _draw_party() -> void:
	var x := size.x - 214
	if pad:
		x -= 245 + pad.inset()
	var h := 16 + 23 * _scores.size()
	_panel(Rect2(x,68,197,h), DARK)
	var y := 91
	for name_tag in _scores:
		var ink := S.GOLD if name_tag == "You" else S.PAPER
		_word(Vector2(x+14,y), name_tag, 16, ink)
		_word(Vector2(x+99,y), "$%d" % _scores[name_tag], 16, ink, 82)
		y += 23
	var held := str(_powers.get("held",""))
	_panel(Rect2(x,76+h,197,35), S.GOLD if held != "" else DARK)
	_word(Vector2(x+14,99+h), ("Use   " if pad else "F    ") + held if held != "" else ("Peel used" if _order.phase == Order.Phase.DRIVING else "Find a power-up"), 16, S.INK if held != "" else MUTED)
	for effect in [["stun_ms", "Quacked!"], ["slow_ms","Slipped!"], ["boost_ms","Speed boost"]]:
		var ms := int(_powers.get(effect[0], 0))
		if ms > 0:
			_panel(Rect2(x,118+h,197,32), DARK)
			_word(Vector2(x+14,140+h), "%s   %.1f s" % [effect[1], ms / 1000.0], 15, S.GOLD)
			break
	if not pad and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE:
		_panel(Rect2(17,size.y-92,304,36), DARK)
		_word(Vector2(30,size.y-68), "Clock running!   Esc to steer again", 16, S.GOLD)


func _pin(point: Vector2) -> Vector2:
	return _map_origin + point * _map_scale


func _draw_map() -> void:
	var x := size.x - 214 - (pad.inset() if pad else 0.0)
	var y := 14.0 if pad else size.y - 256
	_panel(Rect2(x,y,197,239), DARK, 16)
	var pos := _flat(_racer.global_position)
	var outside: bool = _order.phase in [Order.Phase.DELIVERY, Order.Phase.DRIVING] or pos.y > 13.4
	var w: float = branch.WIDTHS[branch.index]
	_map_scale = minf(174.0/(40.0+w), 3.45 if outside else 4.19)
	_map_origin = Vector2(x+98-w*0.5*_map_scale, y+38 + 27.8*_map_scale + (0 if outside else (174.0-41.2*_map_scale)*0.5))
	if _order.phase == Order.Phase.DRIVING:
		_road_map(x,y,pos)
		return
	_word(Vector2(x+14,y+24), "DELIVERY" if outside else "STORE MAP", 14, S.PAPER)
	_word(Vector2(x+129,y+24), "Tap" if pad else "M", 14, MUTED, 51)
	var top_left := _pin(Vector2(-20,-27.8))
	draw_rect(Rect2(top_left, Vector2(40+w,41.2)*_map_scale), MAP_TILE)
	for rack: Rect2 in branch.racks:
		draw_rect(Rect2(_pin(rack.position),rack.size*_map_scale),MUTED)
	for i in range(8):
		var far := i < 4
		var start := _pin(Vector2(Variation.X_CENTERS[i], -22.2 if far else -2.5))
		draw_rect(Rect2(start - Vector2(3,0), Vector2(6, _map_scale*(15.0 if far else 11.7))), MUTED)
	for surface in [Rect2(-19,-26,14,2),Rect2(2.5,-26,9,2),Rect2(-18,-18,2,18),Rect2(-18,3,4,4),Rect2(13,-16,2,8),Rect2(17,-16,2,8)]:
		draw_rect(Rect2(_pin(surface.position), surface.size * _map_scale), MUTED)
	draw_line(_pin(Vector2(2,13.4)),_pin(Vector2(10,13.4)),S.JADE,3)
	if outside:
		draw_rect(Rect2(_pin(Vector2(0,13.4)),Vector2(12,13)*_map_scale),MAP_TILE)
		draw_rect(Rect2(_pin(Vector2(3.5,26.3)),Vector2(6.6,2)*_map_scale),MAP_TILE)
	for carton in _cartons:
		draw_rect(Rect2(_pin(carton)-Vector2(2,2),Vector2(4,4)),Color("dfa273"))
	for point in _others:
		if _inside(point, outside) or (point.x>20 and point.x<=20+w and point.y<=13.5):
			draw_circle(_pin(point), 4, RIVAL, true, -1, true)
	for item in targets:
		var p := _pin(targets[item])
		draw_circle(p, 4.5, S.GOLD, true, -1, true)
		if item == nearest:
			draw_circle(p, 7.2, S.GOLD, false, 1.25, true)
	var marker := _pin(pos).clamp(Vector2(x+10,y+35), Vector2(x+187,y+216))
	_arrow(marker, -_racer.global_rotation.y, S.INK, 12)
	_arrow(marker, -_racer.global_rotation.y, Color.WHITE, 9)
	draw_circle(Vector2(x+19,y+222),4,S.GOLD)
	_word(Vector2(x+29,y+227), "Goal", 13, S.PAPER)
	if not _scores.is_empty():
		draw_circle(Vector2(x+83,y+222),4,RIVAL)
		_word(Vector2(x+93,y+227), "Rival", 13, S.PAPER)
	_arrow(Vector2(x+145,y+222),0,Color.WHITE,7)
	_word(Vector2(x+155,y+227),"You",13,S.PAPER)


static func _inside(point: Vector2, outside: bool) -> bool:
	return absf(point.x) <= 20 and point.y >= -28 and point.y <= (27.5 if outside else 13.5)


func _drive_panel() -> void:
	var index := int(_order.completed_orders) % District.STOPS.size()
	var here := _flat(_racer.global_position)
	var road := District.traction(_racer.global_position) > 0.5
	_panel(Rect2(17,159,238,87),DARK)
	_word(Vector2(31,185),District.NAMES[index] + " St",21,S.GOLD)
	_word(Vector2(31,211),"%d km/h" % roundi(_racer.velocity.length()*3.6),16,S.PAPER)
	_word(Vector2(128,211),"On road" if road else "On grass",15,S.MINT if road else RIVAL)
	var guide := "Follow the gold line"
	var stop: Vector2 = District.STOPS[index]
	if absf(here.x-stop.x)<4:
		guide = "Enter gold ring" if _distance < 12 else "Follow Maple"
	elif absf(here.x-6.8) < 5:
		var turn := minf(73,stop.y)
		guide = ("Left" if stop.x>6.8 else "Right") + (" on Bay" if turn==48 else " on Pine")
		guide += "   •   %d m" % ceili(turn-here.y) if turn-here.y>9 else "   •   Turn now"
		if here.y > turn+5 or -_racer.global_basis.z.z < 0.5:
			guide = "Follow the gold line"
	elif stop.y == 84:
		guide = "Turn toward Maple"
	else:
		guide = "Enter gold ring" if _distance<12 else "Follow the gold line"
	_word(Vector2(31,234),guide,15,S.PAPER)
	if not _scores.is_empty():
		return
	if pad:
		_panel(Rect2(17,253,238,43),DARK)
		var status := "Rival delivered" if district.rival_done else ("Rival slipped!" if district.rival_slow > 0 else "Beat the red van")
		_word(Vector2(31,281),status,18,S.GOLD)
		return
	_panel(Rect2(17,size.y-140,238,82),DARK)
	var rival := "Rival delivered" if district.rival_done else ("Rival on route" if district.launched else "W   Start driving")
	if district.rival_slow>0 and not district.rival_done:
		rival = "Rival slipped!  %.1fs" % district.rival_slow
	_word(Vector2(31,size.y-114),rival,16,RIVAL)
	var tip := "F    Drop banana peel" if here.y>=29 else "Peel arms past curb"
	_word(Vector2(31,size.y-91),tip if district.available and not district.rival_done else "Peel spent" if not district.available else "Finish the route",16,S.GOLD)
	_word(Vector2(31,size.y-70),"Beat the red van",14,S.PAPER)


func _road_map(x: float, y: float, pos: Vector2) -> void:
	_map_scale = 2.14
	_map_origin = Vector2(x+84,y+1)
	_word(Vector2(x+14,y+24),"DELIVERY",14,S.PAPER)
	_word(Vector2(x+131,y+24),"Tap" if pad else "M",14,MUTED,48)
	draw_rect(Rect2(_pin(Vector2(3.3,21)),Vector2(7,20)*_map_scale),MAP_TILE)
	for road: Rect2 in District.ROADS:
		draw_rect(Rect2(_pin(road.position),road.size*_map_scale),MAP_TILE)
	for stop: Vector2 in District.STOPS:
		draw_circle(_pin(stop),3,MUTED)
	var path := District.route(_order.completed_orders)
	for i in range(1,path.size()):
		draw_line(_pin(path[i-1]),_pin(path[i]),S.GOLD,2.25,true)
	draw_circle(_pin(path.back()),6,S.GOLD)
	draw_circle(_pin(path.back()),9,S.PAPER,false,1.4,true)
	if is_instance_valid(district.opponent) and not district.rival_done:
		draw_circle(_pin(_flat(district.opponent.position)),4,RIVAL)
	for p in _others:
		if p.y >= 20:
			draw_circle(_pin(p),4,RIVAL)
	var marker := _pin(pos).clamp(Vector2(x+10,y+35),Vector2(x+187,y+205))
	_arrow(marker,-_racer.global_rotation.y,S.INK,11)
	_arrow(marker,-_racer.global_rotation.y,Color.WHITE,8)
	draw_circle(Vector2(x+19,y+221),4,S.GOLD)
	_word(Vector2(x+29,y+226),"Stop",13,S.PAPER)
	draw_circle(Vector2(x+83,y+221),4,RIVAL)
	_word(Vector2(x+93,y+226),"Rival",13,S.PAPER)
	_arrow(Vector2(x+145,y+221),0,Color.WHITE,7)
	_word(Vector2(x+155,y+226),"You",13,S.PAPER)
