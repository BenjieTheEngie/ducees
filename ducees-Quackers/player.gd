extends CharacterBody3D


@export var SPEED: float = 5.0
@export var JUMP_VELOCITY: float = 4.5
@export var MOUSE_SENSITIVITY: float = 0.003

var mouse_delta_x: float

func _ready() -> void:
	# lock cursor to invisible and centered
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _physics_process(delta: float) -> void:
	# Add the gravity.
	if not is_on_floor():
		velocity += get_gravity() * delta

	# No jumping
	#if Input.is_action_just_pressed("ui_accept") and is_on_floor():
		#velocity.y = JUMP_VELOCITY

	# Get the input direction and handle the movement/deceleration.
	# As good practice, you should replace UI actions with custom gameplay actions.
	# TODO tweak movement logic - no strafing, slower backpedaling
	# Tweak friction and stopping power, use A-D to steer and maybe the mouse too
	# Should aiming the gun be independent of steering? Disconnect the mouse from steering the
	# cart while gun is equipped?
	var input_dir := Input.get_vector("ui_left", "ui_right", "move_forward", "move_back")
	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	if direction:
		velocity.x = direction.x * SPEED
		velocity.z = direction.z * SPEED
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)
		velocity.z = move_toward(velocity.z, 0, SPEED)
		
	#if mouse_delta_x != 0.0:
		## Calculate torque along the local Y axis (Yaw)
		## A negative multiplier is typically used so moving mouse right turns right
		#var torque_vector = global_transform.basis.y * (-mouse_delta_x * MOUSE_SENSITIVITY)
#
		## Apply the torque force
		#$CarriageArm/CarriageBody.apply_torque(torque_vector)
		#
		## Immediately clear the delta so it doesn't keep accelerating 
		## when the mouse is stationary
		#mouse_delta_x = 0.0

	move_and_slide()
	

func _input(event: InputEvent) -> void:
	# toggle mouse release
	if event.is_action_pressed("ui_cancel"):
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		else:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	
	
	# handle mouse movement while captured
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		# capture mouse delta to apply torque to carriage
		mouse_delta_x = event.relative.x
		
		# rotate body around yaw
		rotate_y(-event.relative.x * MOUSE_SENSITIVITY)
		
		# rotate CameraArm around pitch
		$CameraArm.rotate_x(-event.relative.y * MOUSE_SENSITIVITY)
		$CameraArm.rotation.x = clamp($CameraArm.rotation.x, deg_to_rad(-85), deg_to_rad(85)) # clamp pitch to prevent flipping
