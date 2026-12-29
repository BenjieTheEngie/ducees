extends Node3D

## Shared by the turntable, both gameplay cameras and all party peers.
## The head and legs have their own pivots. Geometry has no collision.
const Closet = preload("res://game/wardrobe.gd")
const Hats = preload("res://store/props/hat_art.gd")
const Batch = preload("res://store/props/mesh_batch.gd")
const INK := Color("172438")
const HAIR := Color("532d27")
const SKIN := Color("e5a16c")
const BONE := Color("fff3d3")
const GOLD := Color("ffc340")
const HAT_Y := 0.689
const HEAD_Y := 0.466
static var _parts := {}
var look: Dictionary = {}
var _head: Node3D
var _orbit: MeshInstance3D
var _legs: Array[Node3D] = []
var _time: float = 0.0
var _stride: float = 0.0
var _pace: float = 0.0
var _cart_pose := false
var _last := Vector3.ZERO


static func _piece(parent: Node3D, key: String, geometry: ArrayMesh, pos := Vector3.ZERO) -> MeshInstance3D:
	if geometry == null:
		return null
	var part := MeshInstance3D.new()
	part.name = key
	part.mesh = geometry
	part.position = pos
	parent.add_child(part)
	return part


func dress(value: Dictionary, pushing := false) -> void:
	var clean := Closet.safe_look(value)
	if clean == look and pushing == _cart_pose:
		return
	look = clean
	_cart_pose = pushing
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_legs.clear()
	_head = Node3D.new()
	_head.name = "HeadPivot"
	_head.position.y = HEAD_Y
	add_child(_head)
	_piece(_head, "Face", face_mesh(look.get("female", false)))
	_piece(_head, "Hat", Hats.mesh_for(look.hat), Vector3.UP * (HAT_Y - HEAD_Y))
	_orbit = _piece(_head, "Orbit", Hats.orbit(look.hat), Vector3.UP * (HAT_Y - HEAD_Y))
	_piece(self, "Uniform", uniform_mesh(look.outfit, pushing))
	for side in [-1, 1]:
		var leg := _piece(self, "LegL" if side == 1 else "LegR", leg_mesh(look.outfit), Vector3(0.146 * side, -0.286, 0))
		_legs.append(leg)
	_last = global_position if is_inside_tree() else Vector3.ZERO


func _process(delta: float) -> void:
	if not is_visible_in_tree() or _head == null:
		return
	_time += delta
	var moved := global_position.distance_to(_last)
	_last = global_position
	var speed := clampf(moved / maxf(delta, 0.001) / 3.6, 0.0, 1.0) if _cart_pose else 0.0
	_pace = lerpf(_pace, speed, 1.0 - exp(-12.0 * delta))
	_stride += delta * (5.5 + _pace * 7.0)
	_head.position.y = HEAD_Y + 0.007 * sin(_time * 2.4) + absf(sin(_stride)) * _pace * 0.017
	_head.rotation.y = 0.085 * sin(_time * 1.45)
	_head.rotation.z = 0.025 * sin(_time * 1.6)
	_legs[0].rotation.x = sin(_stride) * 0.58 * _pace
	_legs[1].rotation.x = -_legs[0].rotation.x
	if _orbit != null:
		_orbit.rotation.y = _time * 1.57
		_orbit.position.y = HAT_Y - HEAD_Y + 0.035 * sin(_time * 3.5)


static func face_mesh(female := false) -> ArrayMesh:
	var key := "braided" if female else "head"
	if _parts.has(key):
		return _parts[key]
	var b := Batch.new()
	b.box(Vector3(0, 0.0, 0.002), Vector3(0.437 if female else 0.463, 0.477, 0.411), SKIN, 0.079 if female else 0.075, 1.116 if female else 1.068)
	b.box(Vector3(0, 0.15, 0.086), Vector3(0.493, 0.205, 0.316), HAIR, 0.05)
	b.box(Vector3(0, 0.193, -0.065), Vector3(0.48, 0.117, 0.308), HAIR, 0.044)
	b.box(Vector3(0, 0.05, 0.193), Vector3(0.419, 0.243, 0.092), HAIR, 0.05)
	for side in [-1, 1]:
		b.box(Vector3(0.227 * side, 0.073, 0.036), Vector3(0.055, 0.188, 0.217), HAIR, 0.018)
		b.ball(Vector3(0.236 * side, -0.036, -0.001), Vector3(0.054, 0.067, 0.063), SKIN)
		b.box(Vector3(0.096 * side, 0.009, -0.211), Vector3(0.047, 0.072, 0.022), INK, 0.01)
		b.box(Vector3(0.096 * side + 0.007, 0.025, -0.225), Vector3(0.014, 0.018, 0.005), Color.WHITE)
		b.beam(Vector3(0.058 * side, 0.089 if female else 0.077, -0.218), Vector3(0.145 * side, 0.093, -0.215), 0.009 if female else 0.0145, HAIR)
		b.ball(Vector3(0.15 * side, -0.066, -0.206), Vector3(0.041, 0.022, 0.009), Color("e27c56"))
		for i in range(2):
			b.ball(Vector3(side * (0.145 + 0.018 * i), -0.062 - 0.007 * i, -0.218), Vector3.ONE * 0.005, Color("a64d32"), 6, 4)
	b.box(Vector3(0, -0.043, -0.221), Vector3(0.069, 0.053, 0.061), Color("da8553"), 0.014)
	b.beam(Vector3(0.049, -0.129, -0.21), Vector3(-0.041, -0.128, -0.21), 0.011, HAIR)
	b.beam(Vector3(-0.041, -0.128, -0.21), Vector3(-0.077, -0.109, -0.21), 0.011, HAIR)
	b.frame(Vector3(0.086, 0.153, -0.197), Vector3(0, 0, -0.27))
	b.box(Vector3.ZERO, Vector3(0.165, 0.058, 0.052), HAIR, 0.016)
	if female:
		b.frame()
		var chestnut := Color("783725")
		b.box(Vector3(0, -0.019, 0.209), Vector3(0.476, 0.396, 0.106), chestnut, 0.043)
		for side in [-1, 1]:
			b.ball(Vector3(side * 0.222, -0.017, 0.07), Vector3(0.064, 0.191, 0.155), chestnut)
			b.beam(Vector3(side*0.205,0.094,-0.096),Vector3(side*0.214,-0.248,-0.1),0.049,chestnut,0.029)
			b.ball(Vector3(side * 0.234, -0.088, -0.07), Vector3.ONE * 0.027, GOLD)
			b.beam(Vector3(side * 0.094, 0.036, -0.225), Vector3(side * 0.143, 0.055, -0.223), 0.011, INK, 0.004)
			b.beam(Vector3(side * 0.101, 0.031, -0.224), Vector3(side * 0.14, 0.03, -0.224), 0.009, INK, 0.004)
			for j in range(5):
				var p := Vector3(side * (0.176 + 0.019 * (j % 2)), -0.153 - j * 0.078, 0.226 + j * 0.019)
				b.ball(p, Vector3(0.085 - 0.007*j, 0.082, 0.077), chestnut if j % 2 else HAIR)
			b.drum(Vector3(side * 0.18, -0.491, 0.304), 0.059, 0.041, GOLD)
			b.ball(Vector3(side * 0.181, -0.551, 0.313), Vector3(0.054, 0.058, 0.054), chestnut)
		b.beam(Vector3(-0.09, 0.171, -0.196), Vector3(0.216, 0.095, -0.18), 0.063, chestnut, 0.03)
		b.beam(Vector3(0.055, -0.127, -0.217), Vector3(-0.058, -0.124, -0.217), 0.015, Color("ab4444"))
	_parts[key] = b.bake()
	return _parts[key]


static func leg_mesh(id: String) -> ArrayMesh:
	var key := id + "_leg"
	if _parts.has(key):
		return _parts[key]
	var b := Batch.new()
	var data: Array = Closet.OUTFITS[id]
	var pants := Color(data[6])
	b.box(Vector3(0, -0.269, 0), Vector3(0.247, 0.514, 0.283), pants, 0.021, 1.07)
	b.box(Vector3(0, -0.405, 0), Vector3(0.263, 0.066, 0.305), pants.lightened(0.12))
	if data[7] == "cargo":
		b.box(Vector3(0, -0.322, 0), Vector3(0.268, 0.037, 0.313), Color(data[5]))
	b.box(Vector3(0, -0.523, -0.057), Vector3(0.267, 0.15, 0.386), INK, 0.039, 0.934)
	b.box(Vector3(0, -0.594, -0.057), Vector3(0.27, 0.045, 0.383), BONE, 0.02)
	b.box(Vector3(0, -0.521, -0.247), Vector3(0.171, 0.025, 0.013), Color(data[5]))
	_parts[key] = b.bake()
	return _parts[key]


static func uniform_mesh(id: String, pushing: bool) -> ArrayMesh:
	var key := id + ("_push" if pushing else "_idle")
	if _parts.has(key):
		return _parts[key]
	var row: Array = Closet.OUTFITS[id]
	var base := Color(row[3])
	var panel := Color(row[4])
	var tape := Color(row[5])
	var pants := Color(row[6])
	var cut: String = row[7]
	var b := Batch.new()
	b.box(Vector3(0, -0.305, 0), Vector3(0.554, 0.186, 0.355), pants, 0.032)
	b.box(Vector3(0, -0.056, 0), Vector3(0.537, 0.525, 0.344), base, 0.032, 1.091)
	b.drum(Vector3(0, 0.213, 0), 0.117, 0.139, SKIN)
	b.drum(Vector3(0, 0.194, 0), 0.157, 0.042, base.darkened(0.12), 0.145)
	b.box(Vector3(0, -0.299, 0), Vector3(0.551, 0.065, 0.363), INK)
	b.box(Vector3(0, -0.299, -0.187), Vector3(0.099, 0.064, 0.019), GOLD)
	for d in [-1, 1]:
		var x: float = d
		b.frame(Vector3(0.336 * x, 0.075, -0.054 if pushing else 0.0), Vector3(0.87 if pushing else 0.0, 0, 0.127 * x))
		b.box(Vector3.ZERO, Vector3(0.178, 0.265, 0.272), base, 0.028)
		b.box(Vector3(0, -0.105, 0), Vector3(0.185, 0.049, 0.276), tape, 0.011)
		b.frame()
		if pushing:
			b.beam(Vector3(x * 0.35, 0.02, -0.112), Vector3(x * 0.332, 0.052, -0.343), 0.083, SKIN, 0.071)
			b.beam(Vector3(x * 0.332, 0.052, -0.343), Vector3(x * 0.282, 0.191, -0.49), 0.071, SKIN, 0.062)
			b.ball(Vector3(x * 0.282, 0.2, -0.5), Vector3(0.086, 0.069, 0.084), SKIN)
		else:
			b.beam(Vector3(x * 0.354, -0.012, 0), Vector3(x * 0.384, -0.268, -0.06), 0.084, SKIN, 0.071)
			b.box(Vector3(x * 0.384, -0.307, -0.07), Vector3(0.152, 0.171, 0.175), SKIN, 0.031)
			b.ball(Vector3(x * 0.359, -0.292, -0.158), Vector3(0.04, 0.051, 0.035), SKIN)
			if d == 1:
				b.box(Vector3(x * 0.38, -0.207, -0.055), Vector3(0.163, 0.057, 0.163), INK)
				b.box(Vector3(x * 0.38, -0.207, -0.136), Vector3(0.081, 0.051, 0.021), tape)
		b.frame(Vector3(0.067 * x, 0.151, -0.192), Vector3(0, 0, x * -0.43))
		b.box(Vector3.ZERO, Vector3(0.099, 0.081, 0.025), base.lightened(0.17))
		b.frame()
	match cut:
		"apron", "bib":
			if cut == "bib":
				for i in range(4):
					b.box(Vector3(0, 0.093 - i * 0.091, 0), Vector3(0.565, 0.032, 0.373), tape)
			b.box(Vector3(0, -0.107, -0.194), Vector3(0.43, 0.406, 0.037), panel)
			b.box(Vector3(0, -0.352, -0.193), Vector3(0.564, 0.302 if cut == "apron" else 0.163, 0.04), panel)
			b.box(Vector3(0, -0.248, 0), Vector3(0.569, 0.067, 0.401), panel)
			for x in [-0.176, 0.176]:
				b.box(Vector3(x, 0.145, -0.187), Vector3(0.058, 0.162, 0.053), panel)
				b.box(Vector3(x, 0.057, -0.217), Vector3(0.041, 0.035, 0.012), GOLD)
				b.box(Vector3(x, -0.045, 0.184), Vector3(0.057, 0.481, 0.041), panel)
			b.box(Vector3(0, -0.234, -0.222), Vector3(0.341, 0.151, 0.021), panel.darkened(0.21))
			b.box(Vector3(0, -0.167, -0.239), Vector3(0.346, 0.026, 0.01), tape)
			b.box(Vector3(0, -0.234, -0.235), Vector3(0.009, 0.116, 0.011), tape)
			if cut == "apron":
				b.ball(Vector3(0, -0.05, -0.22), Vector3(0.064, 0.054, 0.014), GOLD)
				b.ball(Vector3(-0.025, -0.037, -0.234), Vector3.ONE * 0.008, INK)
				b.box(Vector3(-0.059, -0.064, -0.234), Vector3(0.063, 0.022, 0.02), Color("ef6a1d"))
				b.box(Vector3(0, -0.465, -0.221), Vector3(0.551, 0.018, 0.01), tape)
		"vest", "smock":
			b.box(Vector3(0, -0.067, 0.095), Vector3(0.584, 0.538, 0.214), panel)
			for d in [-1, 1]:
				var x: float = d * 0.171
				b.box(Vector3(x, -0.065, -0.107), Vector3(0.237, 0.529, 0.203), panel)
				b.box(Vector3(0.062 * d, -0.065, -0.214), Vector3(0.023, 0.5, 0.014), tape)
				b.box(Vector3(x, -0.193, -0.214), Vector3(0.168, 0.13, 0.02), panel.darkened(0.18))
				b.box(Vector3(x, -0.139, -0.232), Vector3(0.167, 0.022, 0.018), tape)
			b.box(Vector3(0, 0.064, 0.205), Vector3(0.581, 0.045, 0.022), tape)
			if cut == "smock":
				b.box(Vector3(0, -0.259, 0), Vector3(0.598, 0.216, 0.421), panel, 0.023)
				b.box(Vector3(0, -0.317, 0), Vector3(0.605, 0.034, 0.434), tape)
				b.box(Vector3(0, -0.103, -0.208), Vector3(0.156, 0.329, 0.012), panel)
				for d in [-1, 1]:
					b.ball(Vector3(0.032 * d, -0.034, -0.235), Vector3(0.035, 0.047, 0.014), tape)
		"western":
			b.box(Vector3(0, 0.118, 0), Vector3(0.589, 0.12, 0.383), panel, 0.016)
			for d in [-1, 1]:
				b.frame(Vector3(0.137 * d, 0.056, -0.195), Vector3(0, 0, -d * 0.213))
				b.box(Vector3.ZERO, Vector3(0.285, 0.07, 0.022), panel)
				b.box(Vector3(0, -0.035, -0.009), Vector3(0.289, 0.018, 0.021), tape)
				b.frame()
				b.box(Vector3(d * 0.152, -0.087, -0.188), Vector3(0.134, 0.143, 0.02), base.darkened(0.11))
			for i in range(5):
				b.ball(Vector3(0, 0.106 - 0.082 * i, -0.222), Vector3.ONE * 0.013, tape)
		"zip":
			for i in range(3):
				b.box(Vector3(0, 0.043 - i * 0.05, 0), Vector3(0.587, 0.049, 0.383), tape if i == 1 else panel)
			b.box(Vector3(0, -0.052, -0.197), Vector3(0.031, 0.495, 0.024), INK)
			b.box(Vector3(0, 0.109, -0.218), Vector3(0.022, 0.078, 0.02), GOLD)
			b.box(Vector3(0, -0.267, 0), Vector3(0.562, 0.066, 0.367), panel)
		"plaid":
			for i in range(5):
				b.box(Vector3(0, 0.129 - i * 0.096, 0), Vector3(0.572, 0.031, 0.38), panel)
				b.box(Vector3(-0.209 + 0.105 * i, -0.063, 0), Vector3(0.036, 0.455, 0.386), base.darkened(0.23))
			for d in [-1, 1]:
				b.box(Vector3(0.184 * d, -0.056, 0), Vector3(0.071, 0.513, 0.414), pants)
				b.box(Vector3(0.184 * d, -0.068, -0.21), Vector3(0.085, 0.061, 0.023), tape)
		"cargo":
			for x in [-0.172, 0.172]:
				b.box(Vector3(x, -0.04, 0), Vector3(0.077, 0.497, 0.39), tape)
				b.box(Vector3(x, -0.281, -0.208), Vector3(0.156, 0.133, 0.1), panel)
			b.box(Vector3(0, -0.137, 0), Vector3(0.573, 0.078, 0.407), tape)
			b.box(Vector3(0, -0.137, 0), Vector3(0.58, 0.028, 0.415), BONE)
	if cut != "apron":
		b.box(Vector3(-0.163, 0.071, -0.229), Vector3(0.132, 0.07, 0.022), BONE)
		b.box(Vector3(-0.169, 0.071, -0.243), Vector3(0.084, 0.014, 0.009), INK)
	_parts[key] = b.bake()
	return _parts[key]


static func trim_cart(cart: Node3D, outfit: String) -> void:
	var row: Array = Closet.OUTFITS.get(outfit, Closet.OUTFITS[Closet.DEFAULT_OUTFIT])
	for child in ["Handle", "HandleBadge", "HandleArmL", "HandleArmR"]:
		var item := cart.get_node_or_null(child) as MeshInstance3D
		if item != null:
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color(row[5] if child == "HandleBadge" else row[4])
			item.material_override = mat
