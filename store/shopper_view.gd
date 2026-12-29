extends Node3D

## Camera-only component. Keep collision and all order validation on the racer.
## First person remains the default. The saved preference lasts this session.
const Blaster = preload("res://game/blaster.gd")
var blaster := Blaster.new()
const Art = preload("res://store/props/shopper_art.gd")
const CAMERA_META := &"duckees_chase_view"
const RADIUS := 0.18
var actor: Art
var third_person := false
var delivery := false
var local := false
var _eyes: Camera3D
var _chase: Camera3D
var _probe: PhysicsShapeQueryParameters3D
var _visible_distance := 4.0


func setup(value: Dictionary, cart: Node3D, camera: Camera3D, is_local: bool) -> void:
	local = is_local
	_eyes = camera
	actor = Art.new()
	actor.name = "Shopper"
	add_child(actor)
	actor.dress(value, true)
	add_child(blaster)
	blaster.setup(actor.look, camera, local)
	Art.trim_cart(cart, actor.look.outfit)
	actor.visible = not local
	if not local:
		set_physics_process(false)
		return
	_chase = Camera3D.new()
	_chase.name = "FollowCamera"
	_chase.fov = 68.0
	_chase.near = 0.05
	add_child(_chase)
	_probe = PhysicsShapeQueryParameters3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = RADIUS
	_probe.shape = sphere
	_probe.collision_mask = 4
	_probe.collide_with_areas = false
	third_person = bool(get_tree().get_meta(CAMERA_META, false))
	_apply_view()


func set_delivery(active: bool) -> void:
	delivery = active
	blaster.visible = not active
	blaster._pose()
	_apply_view()


func toggle_view() -> void:
	if not local or delivery:
		return
	third_person = not third_person
	get_tree().set_meta(CAMERA_META, third_person)
	_apply_view()


func _apply_view() -> void:
	actor.visible = not delivery and (third_person or not local)
	if local:
		var follow := third_person and not delivery
		set_physics_process(follow)
		if follow:
			_chase.position = Vector3(0.69, 1.68, 3.35)
			_chase.rotation.x = -0.301
			_chase.make_current()
		else:
			_eyes.make_current()


func _physics_process(delta: float) -> void:
	if not local or not third_person or delivery:
		return
	# Sphere sweep catches shelf corners as well as straight walls. Ease back
	# out to full distance, but retract immediately on an obstruction.
	var pitch := clampf(_eyes.get_parent_node_3d().rotation.x, -0.67, 0.43)
	var origin := Vector3(0.0, 0.56, 0)
	var offset := Vector3(0.66, 1.15, 3.38).rotated(Vector3.RIGHT, pitch)
	_probe.transform = Transform3D(Basis.IDENTITY, to_global(origin))
	_probe.motion = global_basis * offset
	var hit := get_world_3d().direct_space_state.cast_motion(_probe)
	var limit := offset.length() * (hit[0] if not hit.is_empty() else 1.0)
	_visible_distance = minf(limit, _visible_distance + 6.0 * delta)
	actor.visible = _visible_distance > 1.08
	if _visible_distance < 0.55:
		if not _eyes.current:
			_eyes.make_current()
		return
	_chase.position = origin + offset.normalized() * _visible_distance
	_chase.rotation.x = -0.296 + pitch
	if not _chase.current:
		_chase.make_current()
