extends RigidBody3D

## Physics-owned cart. Top-level keeps the rigid body's transform independent
## from the moving CharacterBody3D parent; chase velocities remain bounded.
@export var target_camera: Camera3D
@export var carriage_forward_offset: float = 1.2
@export var carriage_vertical_offset: float = -0.4
@export var follow_gain: float = 12.0
@export var max_follow_speed: float = 9.0
@export var yaw_gain: float = 12.0
@export var max_turn_degrees: float = 300.0

var _snap_requested: bool = true


func _ready() -> void:
	var original: Transform3D = global_transform
	top_level = true
	global_transform = original
	can_sleep = false


func reset_to_player() -> void:
	# Applied in the physics integration callback, not by teleporting the body
	# every render frame. Also used after the store moves the player to spawn.
	_snap_requested = true
	sleeping = false


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	if not is_instance_valid(target_camera):
		return

	var camera_forward: Vector3 = -target_camera.global_transform.basis.z
	var flat_forward: Vector3 = Vector3(camera_forward.x, 0.0, camera_forward.z).normalized()
	if flat_forward.length_squared() < 0.01:
		return

	var target_position: Vector3 = target_camera.global_position + flat_forward * carriage_forward_offset
	target_position.y += carriage_vertical_offset

	if _snap_requested:
		var target_yaw: float = atan2(-flat_forward.x, -flat_forward.z)
		state.transform = Transform3D(Basis(Vector3.UP, target_yaw), target_position)
		state.linear_velocity = Vector3.ZERO
		state.angular_velocity = Vector3.ZERO
		_snap_requested = false
		return

	var displacement: Vector3 = target_position - state.transform.origin
	state.linear_velocity = (displacement * follow_gain).limit_length(max_follow_speed)

	var current_forward: Vector3 = -state.transform.basis.z
	current_forward.y = 0.0
	current_forward = current_forward.normalized()
	var difference: float = current_forward.signed_angle_to(flat_forward, Vector3.UP)
	var limit: float = deg_to_rad(max_turn_degrees)
	state.angular_velocity = Vector3(0.0, clampf(difference * yaw_gain, -limit, limit), 0.0)
