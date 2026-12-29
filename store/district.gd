extends Node3D

const Batch = preload("res://store/props/mesh_batch.gd")
const S = preload("res://ui/shop_style.gd")
const Vehicle = preload("res://store/props/DeliveryVehicleVisual.tscn")
const Peel = preload("res://store/props/peel.gd")
const NAMES := ["8 Maple","21 Bay","42 Pine","44 Pine","23 Bay","6 Maple","10 Maple"]
const STOPS := [Vector2(6.8,84),Vector2(38,48),Vector2(-24,73),Vector2(38,73),Vector2(-24,48),Vector2(-14,84),Vector2(27.6,84)]
const ROADS := [Rect2(2.3,40,9,49),Rect2(-28,43.5,70,9),Rect2(-28,68.5,70,9),Rect2(-18.5,48,9,41),Rect2(23.1,48,9,41)]
const INK := Color("253949")
const CREAM := Color("fff2d1")
const GOLD := Color("ffbf31")
const SEA := Color("0b6963")
var b := Batch.new()
var active_stop := 0
var opponent: Node3D
var rival_done := false
var rival_delay := 0.0
var launched := false
var rival_slow := 0.0
var _player: Node3D
var available := false
var _target := 0
var _path: Array[Vector2] = []
var _peel: Node3D
var _life := 0.0
var _racing := false
var _posts: Array[Node3D] = []


static func traction(pos: Vector3) -> float:
	if pos.z < 26.5 or (pos.z <= 41 and absf(pos.x-6.8) < 3.6):
		return 1.0
	for road: Rect2 in ROADS:
		if road.has_point(Vector2(pos.x,pos.z)):
			return 1.0
	return 0.33


static func address(number: int) -> Vector3:
	var p: Vector2 = STOPS[number % STOPS.size()]
	return Vector3(p.x,1.1,p.y)


static func route(number: int) -> Array[Vector2]:
	var p: Vector2 = STOPS[number % STOPS.size()]
	var path: Array[Vector2] = [Vector2(6.8,22)]
	if p.x != STOPS[0].x:
		var turn := minf(73.0,p.y)
		path.append(Vector2(6.8,turn))
		if p.y > turn:
			path.append(Vector2(p.x,turn))
	path.append(p)
	return path


func select(number: int) -> void:
	active_stop = number % STOPS.size()
	$Dropoff.position = address(number)
	$Dropoff/Marker.text = NAMES[active_stop].to_upper()
	for i in range(_posts.size()):
		_posts[i].visible = i == active_stop


func _ready() -> void:
	_streets()
	for i in range(STOPS.size()):
		var p: Vector2 = STOPS[i]
		var yaw := PI if p.y == 84 else (-PI/2 if p.x > 0 else PI/2)
		var front := Vector3.BACK.rotated(Vector3.UP,yaw)
		var at := Vector3(p.x,0,p.y)
		_home(at - front*10.5,yaw,i)
		var ring := Node3D.new()
		add_child(ring)
		ring.position = at
		var halo := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 1.87
		torus.outer_radius = 2.14
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = GOLD
		torus.material = mat
		halo.mesh = torus
		ring.add_child(halo)
		ring.position.y = 0.13
		_posts.append(ring)
	for x in [-3.6,17.2]:
		_home(Vector3(x,0,61), PI, 7 if x<0 else 8)
	for x in [-33,-25,-15,27,37,46]:
		_home(Vector3(x,0,33),0,9+int(x+33))
	# Finished road ends, grass shoulders and a continuous outer boundary.
	for x in [-56,69]:
		_fence(Vector3(x,0,57),Vector3(1,1.4,93))
	_fence(Vector3(6.5,0,103),Vector3(126,1.4,1))
	for x in [-29.5,42]:
		_fence(Vector3(x,0,14.4),Vector3(52,1.4,1))
	var mesh := MeshInstance3D.new()
	mesh.mesh = b.bake()
	add_child(mesh)
	b = null
	select(0)


func _solid(p: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 4
	var hit := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	hit.shape = shape
	body.position = p + Vector3.UP * size.y/2
	body.add_child(hit)
	add_child(body)


func _fence(p: Vector3, size: Vector3) -> void:
	_solid(p,size)
	b.box(p+Vector3.UP*0.7,size,Color("347050"),0.27)
	b.box(p+Vector3.UP*1.33,size*Vector3(1,0.24,1),Color("649c4b"),0.12)


func _streets() -> void:
	for i in range(ROADS.size()):
		var r: Rect2 = ROADS[i]
		var c := r.get_center()
		b.box(Vector3(c.x,0.005+i*0.002,c.y),Vector3(r.size.x,0.05,r.size.y),Color("3a4852"),0)
		var horizontal := r.size.x > r.size.y
		for j in range(2,int(maxf(r.size.x,r.size.y)),4):
			var pos := Vector3(r.position.x+j if horizontal else c.x,0.054,c.y if horizontal else r.position.y+j)
			if horizontal and (absf(pos.x+14)<5 or absf(pos.x-6.8)<5 or absf(pos.x-27.6)<5):
				continue
			if not horizontal and (absf(pos.z-48)<5 or absf(pos.z-73)<5):
				continue
			b.box(pos,Vector3(1.7,0.014,0.11) if horizontal else Vector3(0.11,0.014,1.7),GOLD)
			for side in [-1,1]:
				b.box(pos+(Vector3(0,0,4.22) if horizontal else Vector3(4.22,0,0))*side,Vector3(4,0.012,0.09) if horizontal else Vector3(0.09,0.012,4),CREAM)
	for i in range(2):
		var z := 48 + i * 25
		for x in [-19.6,1.1,22]:
			var pole := Vector3(x,0,z-5.7)
			b.drum(pole + Vector3.UP*1.8,0.07,3.6,INK)
			b.box(pole + Vector3.UP*3.37,Vector3(3,0.78,0.13),SEA)
			_label(pole + Vector3(0,3.36,-0.08), "BAY ST" if i == 0 else "PINE ST", PI,0.008)
	for x in [-42,-34,-26,-20,-8,0,14,21,34,45,55]:
		for z in [40,66,89,99]:
			_tree(Vector3(x,0,z))
	for x in [-8,20]:
		for z in [55,62,79,85]:
			_tree(Vector3(x,0,z))


func _tree(p: Vector3) -> void:
	b.drum(p+Vector3.UP*1.0,0.2,2.0,Color("795135"))
	b.drum(p+Vector3.UP*0.036,1.72,0.035,Color("78a355"))
	for i in range(3):
		b.drum(p+Vector3.UP*(2.3+i*1.07),1.66-0.32*i,2.01,[Color("226355"),Color("31865a"),Color("55a157")][i],0.13,1,8)


func _label(pos: Vector3, value: String, yaw: float, px: float) -> void:
	var l := Label3D.new()
	l.text = value
	l.font_size = 64
	l.font = S.font(900)
	l.pixel_size = px
	l.position = pos
	l.rotation.y = yaw
	l.outline_size = 0
	add_child(l)


func _home(p: Vector3,yaw: float,i: int) -> void:
	var color: Color = [Color("509dc2"),Color("df6e4b"),Color("edaa38"),Color("4ab597"),Color("ad85b9"),Color("ee8757"),Color("4ba4b0")][i%7]
	var h := 3.65 if i%3 != 2 else 5.84
	_solid(p,Vector3(7,3,8.5) if absf(yaw)==PI/2 else Vector3(8.5,3,7))
	b.frame(p,Vector3(0,yaw,0))
	b.box(Vector3(0,0.02,4.44),Vector3(2.4,0.04,3.3),Color("d7c9a9"))
	b.box(Vector3(0,h/2,0),Vector3(8.5,h,7),color,0.04)
	b.box(Vector3(0,h,0),Vector3(9,0.24,7.4),CREAM)
	b.box(Vector3(0,h+0.91,0),Vector3(9.1,1.7,7.6),INK,0.05,0.44)
	b.box(Vector3(2.62,h+1.23,-0.81),Vector3(0.75,2.04,0.79),Color("aa5847"))
	b.box(Vector3(0,1.21,3.52),Vector3(1.51,2.46,0.17),CREAM)
	b.box(Vector3(0,1.18,3.63),Vector3(1.27,2.36,0.11),SEA)
	b.ball(Vector3(0.42,1.05,3.75),Vector3.ONE*0.086,GOLD)
	b.box(Vector3(0,2.56,3.97),Vector3(2.1,0.18,1.27),CREAM)
	for side in [-1,1]:
		for level in range(2 if h>5 else 1):
			var pos := Vector3(side*2.58,1.7+level*2.42,3.55)
			b.box(pos,Vector3(1.97,1.67,0.18),CREAM)
			b.box(pos+Vector3.BACK*0.1,Vector3(1.72,1.42,0.09),INK)
			b.box(pos+Vector3.BACK*0.16,Vector3(1.74,0.077,0.04),CREAM)
			b.box(pos+Vector3.BACK*0.17,Vector3(0.077,1.44,0.04),CREAM)
		b.box(Vector3(side*2.75,0.33,4.14),Vector3(2.78,0.72,1.03),Color("40864c"),0.19)
	if i < NAMES.size():
		b.box(Vector3(0,3.1,3.58),Vector3(3.6,0.75,0.14),INK)
		_label(p + Vector3(0,3.1,3.67).rotated(Vector3.UP,yaw),NAMES[i].to_upper(),yaw,0.0076)
	b.frame()


func begin_run(number: int, van: Node3D) -> void:
	_player = van
	select(number)
	_path = route(number)
	_target = 1
	_racing = true
	available = true
	rival_done = false
	launched = false
	rival_delay = 0.74
	rival_slow = 0
	if opponent == null:
		opponent = Vehicle.instantiate()
		add_child(opponent)
		var paint := StandardMaterial3D.new()
		paint.albedo_color = Color("e24e3b")
		opponent.get_node("CargoBody").material_override = paint
		opponent.get_node("Cab").material_override = paint
		var tag := Label3D.new()
		tag.text = "RIVAL"
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		tag.position.y = 2.92
		tag.font_size = 56
		tag.pixel_size = 0.009
		tag.modulate = Color("ff8f54")
		opponent.add_child(tag)
	opponent.position = Vector3(4.75,0.1,18.5)
	opponent.rotation.y = PI
	opponent.hide()


func end_run() -> void:
	_racing = false
	available = false
	if is_instance_valid(opponent):
		opponent.hide()
	if is_instance_valid(_peel):
		_peel.queue_free()
		_peel = null


func drop(van: Node3D) -> bool:
	if not available or not _racing or rival_done or van.position.z < 29:
		return false
	_peel = Peel.new()
	add_child(_peel)
	_peel.position = van.position + van.basis.z*2.6
	_peel.position.y = 0.0
	_life = 14.0
	available = false
	return true


func _physics_process(delta: float) -> void:
	for i in range(_posts.size()):
		_posts[i].visible = $Dropoff/Marker.visible and active_stop == i
	if not _racing or rival_done:
		return
	if not launched:
		launched = _player.position.z > 22.04
		if not launched:
			return
	rival_delay -= delta
	if rival_delay > 0:
		return
	var gap := _player.to_local(opponent.global_position)
	opponent.visible = not (absf(gap.x) < 1.95 and gap.z > -3.8 and gap.z < 9.5)
	var here := Vector2(opponent.position.x,opponent.position.z)
	if is_instance_valid(_peel):
		_life -= delta
		if here.distance_to(Vector2(_peel.position.x,_peel.position.z)) < 2.18:
			rival_slow = 1.6
			_life = 0
		if _life <= 0:
			_peel.queue_free()
			_peel = null
	rival_slow = maxf(rival_slow-delta,0)
	var goal := _path[_target] + Vector2(-2.05,0)
	if _target == _path.size()-1:
		goal = _path[_target]
		if _target == 1 and here.y < 76.0:
			goal.x -= 2.05
	var diff := goal-here
	# Brake into the intersection and build speed again after the turn.
	var speed := 15.0
	if _target < _path.size()-1 and diff.length() < 11.5:
		speed = 6.0
	if _target > 1 and here.distance_to(_path[_target-1]+Vector2(-2.05,0)) < 5.5:
		speed = 7.5
	if rival_slow > 0:
		speed = minf(speed,4.0)
	var next := here.move_toward(goal,delta*speed)
	opponent.position = Vector3(next.x,0.1,next.y)
	opponent.rotation.y = lerp_angle(opponent.rotation.y,atan2(-diff.x,-diff.y),minf(1,delta*12))
	if next.distance_to(goal) < 0.05:
		if _target != _path.size()-1:
			rival_delay = 0.27
		_target += 1
		if _target >= _path.size():
			rival_done = true
			opponent.hide()
