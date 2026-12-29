extends CharacterBody3D

const Phone = preload("res://ui/phone_controls.gd")

## Arcade first-person cart pushing: forward/reverse acceleration and A/D steering.
const District = preload("res://store/district.gd")
const Sprint = preload("res://game/sprint.gd")
var pad: Phone
var sprint := Sprint.new()
@export var reverse_speed: float = 2.6
@export var acceleration: float = Sprint.ACCEL
@export var braking: float = Sprint.BRAKE
@export var steering_degrees_per_second: float = 105.0
@export var MOUSE_SENSITIVITY: float = 0.003

const Closet = preload("res://game/wardrobe.gd")
const ShopperView = preload("res://store/shopper_view.gd")
var shopper_view: ShopperView
const VehicleMount = preload("res://store/vehicle_mount.gd")
const DriveMotion = preload("res://game/drive_motion.gd")
var driving_delivery: bool = false
var _vehicle_mount: Node3D
var _camera_position: Vector3
var _camera_rotation: Vector3
@onready var camera_arm: Node3D = $CameraArm


func _ready() -> void:
	if not Phone.enabled():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	add_to_group("local_shopper")
	_camera_position = $CameraArm/Camera.position
	_camera_rotation = $CameraArm/Camera.rotation
	_vehicle_mount = VehicleMount.new()
	_vehicle_mount.name = "VehicleMount"
	add_child(_vehicle_mount)
	shopper_view = ShopperView.new()
	shopper_view.name = "ShopperView"
	add_child(shopper_view)
	shopper_view.position.y = -0.09
	shopper_view.setup(Closet.profile().look, $CarriageArm/CarriageBody/CartVisual, $CameraArm/Camera, true)


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta

	var throttle: float = 0.0
	var boost := Input.is_action_pressed("sprint")
	if pad:
		throttle = pad.axis.y
		rotate_y(-pad.axis.x * deg_to_rad(steering_degrees_per_second)*delta*(0.67 if driving_delivery else 1.0))
		boost = pad.sprinting
	elif Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		throttle = Input.get_axis("move_back", "move_forward")
		var steering: float = Input.get_axis("steer_left", "steer_right")
		rotate_y(-steering * deg_to_rad(steering_degrees_per_second) * delta * (0.67 if driving_delivery else 1.0))

	var speed := sprint.tick(delta, boost, throttle, driving_delivery)
	if driving_delivery:
		speed = 12.0 * District.traction(global_position)
	var target_speed := throttle * (speed if throttle >= 0.0 else reverse_speed * (1.8 if driving_delivery else 1.0))
	var forward: Vector3 = -global_transform.basis.z.normalized()
	var grip: float = 10.6 if driving_delivery else 5.5
	var horizontal := DriveMotion.step(velocity, forward, target_speed, acceleration, braking, grip, delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	move_and_slide()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_V and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		shopper_view.toggle_view()
		get_viewport().set_input_as_handled()
		return
	# The store handles Escape with its pause menu. Preserve the legacy scene's
	# mouse release behavior when it is played on its own.
	if event.is_action_pressed("ui_cancel") and not get_tree().has_group("pause_controller"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED else Input.MOUSE_MODE_CAPTURED
		get_viewport().set_input_as_handled()
		return

	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if driving_delivery:
			return
		rotate_y(-event.relative.x * MOUSE_SENSITIVITY)
		camera_arm.rotate_x(-event.relative.y * MOUSE_SENSITIVITY)
		camera_arm.rotation.x = clampf(camera_arm.rotation.x, deg_to_rad(-85.0), deg_to_rad(85.0))


func set_delivery_driving(active: bool) -> void:
	if driving_delivery == active:
		return
	driving_delivery = active
	if pad:
		pad.reset()
	shopper_view.set_delivery(active)
	velocity = Vector3.ZERO
	_vehicle_mount.call("set_vehicle_active", active, true)
	$PlayerHitbox.set_deferred("disabled", active)
	camera_arm.rotation = Vector3.ZERO
	var camera: Camera3D = $CameraArm/Camera
	camera.position = Vector3(0, 2.65, 5.8) if active else _camera_position
	camera.rotation = Vector3(-0.22, 0, 0) if active else _camera_rotation
	var cart: RigidBody3D = $CarriageArm/CarriageBody
	cart.freeze = active
	cart.visible = not active
	cart.set_deferred("collision_layer", 0 if active else 8)
	cart.set_deferred("collision_mask", 0 if active else 6)
	if not active:
		cart.call("reset_to_player")
