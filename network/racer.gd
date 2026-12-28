extends CharacterBody3D

## Host-simulated arcade racer. Remote clients receive visual poses; the
## independent cart rigid body from solo is intentionally not replicated yet.
const FORWARD_SPEED: float = 5.5
const REVERSE_SPEED: float = 2.8
const ACCELERATION: float = 11.0
const BRAKING: float = 17.0
const TURN_LIMIT: float = 9.0
const VehicleMount = preload("res://store/vehicle_mount.gd")
const DriveMotion = preload("res://game/drive_motion.gd")
var driving_delivery: bool = false
var _vehicle_mount: Node3D
var _is_local: bool = false
var _is_host: bool = false

@onready var camera_arm: Node3D = $CameraArm
@onready var camera: Camera3D = $CameraArm/Camera
@onready var character_visual: Node3D = $CharacterVisual


func _ready() -> void:
	_vehicle_mount = VehicleMount.new()
	_vehicle_mount.name = "VehicleMount"
	add_child(_vehicle_mount)


func configure(is_local: bool, is_host: bool, color: Color) -> void:
	_is_local = is_local
	_is_host = is_host
	collision_layer = 2 if is_host else 0
	collision_mask = 6 if is_host else 0
	character_visual.visible = not is_local
	var shirt: MeshInstance3D = $CharacterVisual/Shirt
	var material: StandardMaterial3D = shirt.material_override.duplicate() as StandardMaterial3D
	material.albedo_color = color
	shirt.material_override = material
	if is_local:
		camera.make_current()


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


func apply_pose(value: Dictionary, is_local: bool) -> void:
	global_position = value["position"]
	rotation.y = float(value["yaw"])
	if not is_local:
		camera_arm.rotation.x = float(value["pitch"])


func set_stunned(stunned: bool) -> void:
	character_visual.rotation.z = 0.48 if stunned else 0.0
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
	character_visual.visible = not _is_local and not active
	camera_arm.rotation = Vector3.ZERO
	camera.position = Vector3(0, 2.3, 5.8) if active else Vector3.ZERO
	camera.rotation = Vector3(-0.22, 0, 0) if active else Vector3.ZERO
	return true
