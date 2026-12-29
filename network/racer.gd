extends CharacterBody3D

## One host-simulated shopper and basket with a shared rigid transform.
## Clients reconstruct both from the same pose, without separate cart packets.
const Sprint = preload("res://game/sprint.gd")
var sprint := Sprint.new()
const REVERSE_SPEED: float = 2.8
const ACCELERATION := Sprint.ACCEL
const BRAKING := Sprint.BRAKE
const TURN_LIMIT: float = 9.0
const VehicleMount = preload("res://store/vehicle_mount.gd")
const ShopperView = preload("res://store/shopper_view.gd")
var shopper_view: ShopperView
const District = preload("res://store/district.gd")
const DriveMotion = preload("res://game/drive_motion.gd")
var driving_delivery: bool = false
var _vehicle_mount: Node3D
var _is_local: bool = false
var _is_host: bool = false
var _pose_target: Dictionary = {}
const REMOTE_SMOOTHING: float = 22.0
const LOCAL_BLEND_SECONDS := 0.05
var _local_time_left := 0.0
const SNAP_DISTANCE: float = 4.0
const MAX_ARC_STEP := 0.04
var _turn_bias := 0.0
var _sweep := PhysicsShapeQueryParameters3D.new()
@onready var basket: CollisionShape3D = $BasketCollision

@onready var camera_arm: Node3D = $CameraArm
@onready var camera: Camera3D = $CameraArm/Camera
@onready var character_visual: Node3D = $CharacterVisual


func _ready() -> void:
	_vehicle_mount = VehicleMount.new()
	_vehicle_mount.name = "VehicleMount"
	add_child(_vehicle_mount)


func configure(is_local: bool, is_host: bool, color: Color, look: Dictionary = {}) -> void:
	_is_local = is_local
	_is_host = is_host
	collision_layer = 2 if is_host else 0
	collision_mask = 6 if is_host else 0
	$Collision.disabled = not is_host
	basket.disabled = not is_host
	_sweep.shape = basket.shape
	_sweep.exclude = [get_rid()]
	_sweep.collision_mask = collision_mask
	_sweep.collide_with_areas = false
	var tag: Label3D = $CharacterVisual/NameTag
	tag.visible = not is_local
	tag.modulate = color.lightened(0.35)
	if is_local:
		camera.make_current()
	shopper_view = ShopperView.new()
	shopper_view.name = "ShopperView"
	character_visual.add_child(shopper_view)
	shopper_view.setup(look, $Cart, camera, is_local)


func _steer(target_yaw: float, delta: float) -> void:
	var error := angle_difference(rotation.y, target_yaw + _turn_bias)
	var limit := TURN_LIMIT * delta * (0.47 if driving_delivery else 1.0)
	var turn := clampf(error, -limit, limit)
	if is_zero_approx(turn):
		return
	if driving_delivery:
		rotation.y += turn
		return
	# move_and_slide sweeps straight motion. A pivot in place also swings
	# the front of the basket through an arc. Check small rotations first.
	var steps := maxi(1, ceili(absf(turn) / MAX_ARC_STEP))
	var step := turn / steps
	var space := get_world_3d().direct_space_state
	for i in range(steps):
		var proposed := global_transform.rotated_local(Vector3.UP, step)
		_sweep.transform = proposed * basket.transform
		if not space.intersect_shape(_sweep, 1).is_empty():
			# Discard blocked input. The very next opposite input steers away.
			_turn_bias = angle_difference(target_yaw, rotation.y)
			break
		rotation.y += step


func simulate(throttle: float, target_yaw: float, pitch: float, delta: float, speed_scale: float = 1.0, sprint_held := false) -> void:
	if not _is_host:
		return
	_steer(target_yaw, delta)
	camera_arm.rotation.x = 0.0 if driving_delivery else clampf(pitch, -1.35, 1.35)
	var speed := sprint.tick(delta, sprint_held, throttle, driving_delivery, speed_scale)
	if driving_delivery:
		speed = 12.0 * District.traction(global_position)
	var requested := throttle * (speed if throttle >= 0.0 else REVERSE_SPEED * (1.8 if driving_delivery else 1.0)) * speed_scale
	var forward: Vector3 = -global_transform.basis.z.normalized()
	var grip: float = 10.6 if driving_delivery else 5.5
	var horizontal := Vector3.ZERO if speed_scale <= 0.0 else DriveMotion.step(velocity, forward, requested, ACCELERATION, BRAKING, grip, delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	if not is_on_floor():
		velocity += get_gravity() * delta
	move_and_slide()


func pose() -> Dictionary:
	return {"position": global_position, "yaw": rotation.y, "pitch": camera_arm.rotation.x, "sprint": sprint.packed()}


func apply_pose(value: Dictionary, is_local: bool, force_snap: bool = false) -> void:
	sprint.display_snapshot(int(value.get("sprint", 100)))
	var target: Vector3 = value["position"]
	var snap: bool = force_snap or _pose_target.is_empty() or global_position.distance_to(target) > SNAP_DISTANCE
	_pose_target = value
	_local_time_left = LOCAL_BLEND_SECONDS if is_local and not snap else 0.0
	if snap:
		global_position = target
		rotation.y = float(value["yaw"])
	if not is_local:
		camera_arm.rotation.x = float(value["pitch"])


func _process(delta: float) -> void:
	# Blend between host packets on the client only. Keep mouse pitch direct,
	# stop exactly at the confirmed pose and never extrapolate past a wall.
	if _is_host or _pose_target.is_empty():
		return
	var weight: float = 1.0 - exp(-REMOTE_SMOOTHING * delta)
	if _is_local:
		if _local_time_left <= 0.0:
			return
		weight = minf(1.0, delta / _local_time_left)
		_local_time_left = maxf(0.0, _local_time_left - delta)
	global_position = global_position.lerp(_pose_target["position"], weight)
	rotation.y = lerp_angle(rotation.y, float(_pose_target["yaw"]), weight)


func set_stunned(stunned: bool) -> void:
	shopper_view.actor.rotation.z = 0.48 if stunned else 0.0
	$Cart.rotation.z = -0.16 if stunned else 0.0


func set_delivery_driving(active: bool) -> bool:
	if driving_delivery == active:
		return false
	driving_delivery = active
	_turn_bias = 0.0
	basket.set_deferred("disabled", active or not _is_host)
	# Shared loading bay: avoid vehicle-vs-player hardlocks; environment still blocks.
	collision_mask = (4 if active else 6) if _is_host else 0
	velocity = Vector3.ZERO
	_vehicle_mount.call("set_vehicle_active", active, _is_host)
	$Collision.set_deferred("disabled", active or not _is_host)
	$Cart.visible = not active
	$CharacterVisual/NameTag.visible = not _is_local and not active
	shopper_view.set_delivery(active)
	camera_arm.rotation = Vector3.ZERO
	camera.position = Vector3(0, 2.3, 5.8) if active else Vector3.ZERO
	camera.rotation = Vector3(-0.22, 0, 0) if active else Vector3.ZERO
	return true
