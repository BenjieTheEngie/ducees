extends CharacterBody3D

## Host-simulated arcade racer. Remote clients receive visual poses; the
## independent cart rigid body from solo is intentionally not replicated yet.
const FORWARD_SPEED: float = 5.5
const REVERSE_SPEED: float = 2.8
const ACCELERATION: float = 11.0
const BRAKING: float = 17.0
const TURN_LIMIT: float = 9.0
var _drive_speed: float = 0.0

@onready var camera_arm: Node3D = $CameraArm
@onready var camera: Camera3D = $CameraArm/Camera
@onready var character_visual: Node3D = $CharacterVisual


func configure(is_local: bool, is_host: bool, color: Color) -> void:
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
	rotation.y += clampf(difference, -TURN_LIMIT * delta, TURN_LIMIT * delta)
	camera_arm.rotation.x = clampf(pitch, -1.35, 1.35)
	var requested: float = throttle * (FORWARD_SPEED if throttle >= 0.0 else REVERSE_SPEED) * speed_scale
	var rate: float = ACCELERATION
	if is_zero_approx(throttle) or requested * _drive_speed < 0.0:
		rate = BRAKING
	_drive_speed = 0.0 if speed_scale <= 0.0 else move_toward(_drive_speed, requested, rate * delta)
	var forward: Vector3 = -global_transform.basis.z.normalized()
	velocity.x = forward.x * _drive_speed
	velocity.z = forward.z * _drive_speed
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
