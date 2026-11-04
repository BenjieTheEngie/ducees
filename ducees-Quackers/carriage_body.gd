extends RigidBody3D


@export var target_camera: Camera3D
@export var turn_speed: float = 150.0  # Adjust to change responsiveness
@export var carriage_forward_offset: float = 1.2
@export var carriage_vertical_offset: float = -0.4


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	if not target_camera:
		return
 
	# calculate target horizontal path, ignoring camera pitch
	var cam_forward = -target_camera.global_transform.basis.z
	var flat_forward = Vector3(cam_forward.x, 0.0, cam_forward.z).normalized()
	
	# position carriage based on offsets
	var base_target_pos = target_camera.global_position + (flat_forward * carriage_forward_offset)
	var final_target_pos = base_target_pos + Vector3(0.0, carriage_vertical_offset, 0.0)
	
	# apply linear physics velocity 'chase' target pos
	state.linear_velocity = (final_target_pos - global_position) / state.step


	# calculate the angle between the carriage forward (-z) and target forward
	var current_forward = -global_transform.basis.z
	
	# use signed_angle_to to find spin
	var angle_diff = current_forward.signed_angle_to(flat_forward, Vector3.UP)
	
	# apply the rotation exclusively to yaw
	state.angular_velocity.y = angle_diff / state.step
	
