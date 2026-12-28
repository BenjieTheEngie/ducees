extends CharacterBody3D

## Predictable local walking obstacle. Waypoints stay in open corridors;
## this is deliberately not full navigation AI or multiplayer replication.
@export var waypoints: PackedVector3Array
@export_range(0.5, 3.0, 0.1) var walking_speed: float = 1.35
@export var vest_color: Color = Color(0.2, 0.52, 0.75, 1)
@export_range(0.0, 3.0, 0.1) var waypoint_wait: float = 0.35

@onready var visual: Node3D = $Visual
@onready var vest: MeshInstance3D = $Visual/Vest
var _next_index: int = 1
var _wait_remaining: float = 0.0
var _stuck_time: float = 0.0
var _stride: float = 0.0
var _last_position := Vector3.ZERO
var _stride_amount := 0.0
const Batch = preload("res://store/props/mesh_batch.gd")
static var _face: ArrayMesh


func _ready() -> void:
	add_to_group("npc_shoppers")
	var mat: StandardMaterial3D = vest.material_override.duplicate() as StandardMaterial3D
	mat.albedo_color = vest_color
	vest.material_override = mat
	$Visual/Cap.material_override = mat
	$Visual/Brim.material_override = mat
	# Keep shoes above the floor. All peers animate from actual displacement.
	visual.position.y = 0.1
	_last_position = position
	if _face == null:
		var b := Batch.new()
		for side in [-1, 1]:
			b.ball(Vector3(side*0.073,0.504,-0.157), Vector3(0.022,0.032,0.015), Color("251f24"), 8, 4)
			b.box(Vector3(side*0.073,0.557,-0.153),Vector3(0.064,0.015,0.022),Color("55362e"))
			b.ball(Vector3(side*0.176,0.468,0), Vector3(0.037,0.049,0.035), Color("d6976c"),8,4)
		b.box(Vector3(0,0.448,-0.184),Vector3(0.045,0.046,0.04),Color("d49775"))
		b.box(Vector3(0,0.392,-0.161),Vector3(0.079,0.015,0.022),Color("673a2b"))
		_face = b.bake()
	var face := MeshInstance3D.new()
	face.mesh = _face
	visual.add_child(face)


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta
	velocity.x = 0.0
	velocity.z = 0.0

	if waypoints.size() >= 2:
		if _wait_remaining > 0.0:
			_wait_remaining = maxf(0.0, _wait_remaining - delta)
		else:
			var parent_3d: Node3D = get_parent() as Node3D
			var target: Vector3 = parent_3d.to_global(waypoints[_next_index])
			var offset: Vector3 = target - global_position
			offset.y = 0.0
			if offset.length() < 0.20:
				_advance_waypoint()
			else:
				var direction: Vector3 = offset.normalized()
				velocity.x = direction.x * walking_speed
				velocity.z = direction.z * walking_speed
				var yaw: float = atan2(-direction.x, -direction.z)
				rotation.y = lerp_angle(rotation.y, yaw, minf(1.0, delta * 7.0))

	var previous: Vector3 = global_position
	var moving: bool = Vector2(velocity.x, velocity.z).length_squared() > 0.01
	move_and_slide()
	var displacement: Vector3 = global_position - previous
	displacement.y = 0.0
	if moving:
		if displacement.length() < delta * 0.1:
			_stuck_time += delta
			# Turn back or move to the next open corridor waypoint if blocked.
			if _stuck_time >= (0.50 if is_in_group("restock_crew") else 1.3):
				_advance_waypoint()
		else:
			_stuck_time = 0.0


func _process(delta: float) -> void:
	var distance := Vector2(position.x - _last_position.x, position.z - _last_position.z).length()
	_last_position = position
	var walking := distance > 0.0005 and distance < 1.0
	if walking:
		_stride += distance * 6.1
	_stride_amount = move_toward(_stride_amount, 1.0 if walking else 0.0, delta*9.0)
	var stride := sin(_stride) * _stride_amount
	visual.position.y = 0.10 + absf(stride) * 0.033
	$Visual/LegL.rotation.x = stride * 0.37
	$Visual/LegR.rotation.x = -stride * 0.37
	$Visual/LegL.position.z = -stride * 0.086
	$Visual/LegR.position.z = stride * 0.086
	$Visual/ShoeL.position.z = -0.06 - stride * 0.18
	$Visual/ShoeR.position.z = -0.06 + stride * 0.18


func _advance_waypoint() -> void:
	_next_index = (_next_index + 1) % waypoints.size()
	_wait_remaining = waypoint_wait
	_stuck_time = 0.0


func reset_route() -> void:
	_next_index = 1
	_wait_remaining = 0.0
	_stuck_time = 0.0
	_stride = 0.0
	velocity = Vector3.ZERO
	visual.position.y = 0.10
	if waypoints.size() >= 2:
		position = waypoints[0] + Vector3(0, 0.81, 0)
		var offset: Vector3 = waypoints[1] - waypoints[0]
		rotation.y = atan2(-offset.x, -offset.z)
