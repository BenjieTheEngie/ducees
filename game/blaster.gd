extends Node3D

## Single shared tool. Only the solo simulation or party host traces shots.
## The local copy on each peer draws the shot confirmed by the host.
const Art = preload("res://store/props/blaster_art.gd")
const Batch = preload("res://store/props/mesh_batch.gd")
const Closet = preload("res://game/wardrobe.gd")
const Sounds = preload("res://game/sound_cues.gd")
const RECHARGE := 5.0
const REACH := 8.0
const STAFF_SECONDS := 2.2
var remaining := 0.0
var feedback := ""
var flash := 0.0
var _color: Color
var _model: MeshInstance3D
var _eyes: Camera3D
var _local := false
var _fp: MeshInstance3D
var _sound: AudioStreamPlayer3D


func setup(look: Dictionary, eyes: Camera3D, local: bool) -> void:
	_eyes = eyes
	_local = local
	var id: String = look.get("skin", Closet.DEFAULT_SKIN)
	_color = Color(Closet.SKINS[id][5])
	_model = MeshInstance3D.new()
	_model.mesh = Art.mesh_for(id)
	add_child(_model)
	_model.position = Vector3(0.284,0.36,-0.60)
	if local:
		_fp = MeshInstance3D.new()
		_fp.mesh = _model.mesh
		_fp.scale = Vector3.ONE * 0.37
		_fp.rotation.y = 0.20
		_fp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		eyes.add_child(_fp)
	_sound = AudioStreamPlayer3D.new()
	_sound.stream = Sounds.quack()
	_sound.volume_db = -5
	_sound.max_distance = 15
	add_child(_sound)
	_pose()


func _physics_process(delta: float) -> void:
	remaining = maxf(0,remaining-delta)
	flash = maxf(0,flash-delta)
	_pose()


func _pose() -> void:
	var recoil := clampf((flash-0.69)/0.16,0,1)
	_model.visible = not _local or not _eyes.current
	_model.position.z = -0.6 + 0.065*recoil
	if _local:
		_fp.visible = visible and _eyes.current
		_fp.position = Vector3(0.193,-0.162,-0.34+0.038*recoil)
		_fp.rotation.x = 0.10 + 0.25*recoil


static func pressed(event: InputEvent) -> bool:
	return event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT


static func origin(body: Node3D) -> Vector3:
	return Vector3(body.global_position.x,1.12,body.global_position.z)


static func aim(body: Node3D) -> Vector3:
	# Assist vertical aim at cart height. Both cameras aim off the cart so a
	# third person camera cannot shoot around a shelf.
	var pitch: float = body.get_node("CameraArm").rotation.x
	return (-body.global_basis.z).rotated(body.global_basis.x, signf(pitch)*maxf(0,absf(pitch)-0.15))


func trace(body: CharacterBody3D, staff: Node, racers: Dictionary = {}) -> Dictionary:
	var start := origin(body)
	var forward := aim(body)
	var end := start + forward*REACH
	var query := PhysicsRayQueryParameters3D.create(start,end,6,[body.get_rid()])
	query.hit_from_inside = true
	var space := body.get_world_3d().direct_space_state
	var wall := space.intersect_ray(query)
	var result := {"point":wall.get("position",end), "rival":0, "worker":-1}
	var closest := INF
	for target in staff.get_children() + racers.values():
		if target == body or target.get("driving_delivery") == true:
			continue
		var offset := origin(target) - start
		var depth := offset.dot(forward)
		if depth < 0.01 or depth >= closest or offset.length() > REACH:
			continue
		if (offset - forward * depth).length() > 0.48 + depth*0.068:
			continue
		query.to = start + offset
		var hit := space.intersect_ray(query)
		if not hit.is_empty() and hit.collider != target:
			continue
		closest = depth
		result.point = query.to
		result.worker = target.get_index() if target.get_parent() == staff else -1
		result.rival = 0 if result.worker >= 0 else racers.find_key(target)
	return result


func play_shot(point: Vector3, message: String) -> void:
	remaining = RECHARGE
	feedback = message
	flash = 0.85
	_sound.play()
	var muzzle := _fp if _local and _eyes.current else _model
	var start := muzzle.to_global(Vector3(0,0,-0.322))
	var offset := point - start
	if offset.length() < 0.04:
		return
	var b := Batch.new()
	b.beam(Vector3.ZERO,offset,0.018,_color,0.009)
	for i in range(6):
		var p := offset*float(i+1)/7.0
		b.ball(p,Vector3.ONE*0.034,Color.WHITE,8,4)
	b.ball(offset,Vector3.ONE*0.105,_color)
	var beam := MeshInstance3D.new()
	beam.mesh = b.bake()
	beam.top_level = true
	add_child(beam)
	beam.global_position = start
	var fade := beam.create_tween()
	fade.tween_property(beam,"transparency",1.0,0.19)
	fade.tween_callback(beam.queue_free)
