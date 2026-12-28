extends CharacterBody3D

## Arcade first-person cart pushing: forward/reverse acceleration and A/D steering.
@export var SPEED: float = 5.0
@export var reverse_speed: float = 2.6
@export var acceleration: float = 12.0
@export var braking: float = 19.0
@export var steering_degrees_per_second: float = 105.0
@export var MOUSE_SENSITIVITY: float = 0.003

var _drive_speed: float = 0.0
@onready var camera_arm: Node3D = $CameraArm


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	add_to_group("local_shopper")


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta

	var throttle: float = 0.0
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		throttle = Input.get_axis("move_back", "move_forward")
		var steering: float = Input.get_axis("steer_left", "steer_right")
		rotate_y(-steering * deg_to_rad(steering_degrees_per_second) * delta)

	var target_speed: float = throttle * (SPEED if throttle >= 0.0 else reverse_speed)
	var rate: float = acceleration
	if is_zero_approx(throttle) or (_drive_speed * target_speed < 0.0):
		rate = braking
	_drive_speed = move_toward(_drive_speed, target_speed, rate * delta)
	var forward: Vector3 = -global_transform.basis.z.normalized()
	velocity.x = forward.x * _drive_speed
	velocity.z = forward.z * _drive_speed
	move_and_slide()


func _unhandled_input(event: InputEvent) -> void:
	# The store handles Escape with its pause menu. Preserve the legacy scene's
	# mouse release behavior when it is played on its own.
	if event.is_action_pressed("ui_cancel") and not get_tree().has_group("pause_controller"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED else Input.MOUSE_MODE_CAPTURED
		get_viewport().set_input_as_handled()
		return

	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * MOUSE_SENSITIVITY)
		camera_arm.rotate_x(-event.relative.y * MOUSE_SENSITIVITY)
		camera_arm.rotation.x = clampf(camera_arm.rotation.x, deg_to_rad(-85.0), deg_to_rad(85.0))
