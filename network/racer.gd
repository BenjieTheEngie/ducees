extends CharacterBody3D

## Host-simulated arcade racer. Remote clients receive visual poses; the
## independent cart rigid body from solo is intentionally not replicated yet.
const FORWARD_SPEED: float = 5.5
const REVERSE_SPEED: float = 2.8
const ACCELERATION: float = 11.0
const BRAKING: float = 17.0
const TURN_LIMIT: float = 9.0
const VehicleMount = preload("res://store/vehicle_mount.gd")
const ShopperView = preload("res://store/shopper_view.gd")
var shopper_view: ShopperView
const DriveMotion = preload("res://game/drive_motion.gd")
var driving_delivery: bool = false
var _vehicle_mount: Node3D
var _is_local: bool = false
var _is_host: bool = false
var _pose_target: Dictionary = {}
const REMOTE_SMOOTHING: float = 22.0
const SNAP_DISTANCE: float = 4.0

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
	var tag: Label3D = $CharacterVisual/NameTag
	tag.visible = not is_local
	tag.modulate = color.lightened(0.35)
	if is_local:
		camera.make_current()
	shopper_view = ShopperView.new()
	shopper_view.name = "ShopperView"
	character_visual.add_child(shopper_view)
	shopper_view.setup(look, $Cart, camera, is_local)


func simulate(throttle: float, target_yaw: float, pitch: float, delta: float, speed_scale: float = 1.0) -> void:
	var difference: float = angle_difference(rotation.y, target_yaw)
	var turn_limit: float = TURN_LIMIT * (0.47 if driving_delivery else 1.0)
	rotation.y += clampf(difference, -turn_limit * delta, turn_limit * delta)
	camera_arm.rotation.x = 0.0 if driving_delivery else clampf(pitch, -1.35, 1.35)
	var requested: float = throttle * (FORWARD_SPEED if throttle >= 0.0 else REVERSE_SPEED) * speed_scale * (1.8 if driving_delivery else 1.0)
	var forward: Vector3 = -global_transform.basis.z.normalized()
	var grip: float = 3.4 if driving_delivery else 5.5
	var horizontal := Vector3.ZERO if speed_scale <= 0.0 else DriveMotion.step(velocity, forward, requested, ACCELERATION, BRAKING, grip, delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	if not is_on_floor():
		velocity += get_gravity() * delta
	move_and_slide()


func pose() -> Dictionary:
	return {"position": global_position, "yaw": rotation.y, "pitch": camera_arm.rotation.x}


func apply_pose(value: Dictionary, is_local: bool, force_snap: bool = false) -> void:
	var target: Vector3 = value["position"]
	var snap: bool = is_local or force_snap or _pose_target.is_empty() or global_position.distance_to(target) > SNAP_DISTANCE
	_pose_target = value
	if snap:
		global_position = target
		rotation.y = float(value["yaw"])
	if not is_local:
		camera_arm.rotation.x = float(value["pitch"])


func _process(delta: float) -> void:
	# Remote visuals only: never smooth the host physics body or local camera.
	if _is_host or _is_local or _pose_target.is_empty():
		return
	var weight: float = 1.0 - exp(-REMOTE_SMOOTHING * delta)
	global_position = global_position.lerp(_pose_target["position"], weight)
	rotation.y = lerp_angle(rotation.y, float(_pose_target["yaw"]), weight)


func set_stunned(stunned: bool) -> void:
	shopper_view.actor.rotation.z = 0.48 if stunned else 0.0
	$Cart.rotation.z = -0.16 if stunned else 0.0


func set_delivery_driving(active: bool) -> bool:
	if driving_delivery == active:
		return false
	driving_delivery = active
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
