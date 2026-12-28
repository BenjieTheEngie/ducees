extends Node3D

## One visual layer shared by solo and party scenes. No additional colliders
## or gameplay triggers. All stock, aisles, roles and pickup positions stay put.
const Batch = preload("res://store/props/mesh_batch.gd")
const Floor = preload("res://store/market_floor.gdshader")
const S = preload("res://ui/shop_style.gd")
const TEAL := Color("096966")
const INK := Color("203f4d")
const GOLD := Color("ffbd37")
const CORAL := Color("d95141")
const WHITE := Color("fff8e8")
const GLASS := Color("6298aa")
const METAL := Color("748c8e")
var b := Batch.new()
var _lit := Batch.new()


func _ready() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("92d6f1")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("fff9ed")
	env.ambient_light_energy = 0.76
	var sky := WorldEnvironment.new()
	sky.environment = env
	add_child(sky)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-29, 145, 0)
	fill.light_energy = 0.31
	fill.light_color = Color("ffe6bd")
	add_child(fill)
	var store_light := get_node_or_null("../Level/DirectionalLight3D") as DirectionalLight3D
	if store_light == null:
		store_light = get_node_or_null("../Light") as DirectionalLight3D
	if store_light != null:
		store_light.rotation_degrees = Vector3(-57, -35, 0)
		store_light.light_energy = 0.66
	_store_shell()
	_signs()
	_details()
	_outside()
	var decor := MeshInstance3D.new()
	decor.name = "MarketDecor"
	decor.mesh = b.bake()
	add_child(decor)
	var lamps := MeshInstance3D.new()
	lamps.name = "CeilingPanels"
	lamps.mesh = _lit.bake()
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color("fffef6")
	lamps.material_override = glow
	add_child(lamps)
	b = null
	_lit = null


func _store_shell() -> void:
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(40.0, 41.2)
	floor_mesh.mesh = plane
	var tile := ShaderMaterial.new()
	tile.shader = Floor
	floor_mesh.material_override = tile
	floor_mesh.position = Vector3(0, 0.006, -7.2)
	add_child(floor_mesh)
	var grass := MeshInstance3D.new()
	var lawn := PlaneMesh.new()
	lawn.size = Vector2(250, 250)
	grass.mesh = lawn
	grass.position.y = -0.012
	var green := StandardMaterial3D.new()
	green.albedo_color = Color("8fb963")
	grass.material_override = green
	add_child(grass)
	for path in ["../Level/Floor/MeshInstance3D", "../Floor/Mesh"]:
		var old := get_node_or_null(path) as MeshInstance3D
		if old != null:
			old.hide()
	b.box(Vector3(0, 5.91, -7.2), Vector3(40.4, 0.22, 41.6), Color("d2dfda"))
	for wall in $Perimeter.get_children():
		if not str(wall.name).ends_with("Wall"):
			continue
		var face: MeshInstance3D = wall.get_node("Visual")
		var paint := StandardMaterial3D.new()
		paint.albedo_color = Color("e2dfcc")
		face.material_override = paint
		var dims := face.scale
		var axis := Vector3(0, 0, 1) if dims.x > dims.z else Vector3(1, 0, 0)
		dims.y = 0
		var p: Vector3 = wall.position * Vector3(1,0,1)
		b.box(p + Vector3.UP * 4.63, dims + Vector3.UP * 2.35, WHITE)
		b.box(p + Vector3.UP * 3.68, dims + Vector3.UP * 0.88 + axis * 0.045, TEAL)
		b.box(p + Vector3.UP * 3.16, dims + Vector3.UP * 0.13 + axis * 0.051, GOLD)
		b.box(p + Vector3.UP * 0.33, dims + Vector3.UP * 0.66 + axis * 0.052, TEAL)
		b.box(p + Vector3.UP * 0.09, dims + Vector3.UP * 0.18 + axis * 0.077, INK)
	b.box(Vector3(6, 4.68, 13.4), Vector3(8.04, 2.35, 0.26), TEAL)
	for z in [-25, -19, -13, -7, -1, 5, 11]:
		b.box(Vector3(0, 5.52, z), Vector3(40, 0.41, 0.18), Color("abbfb9"))
		for x in [-17.5, -12.5, -7.5, -2.5, 2.5, 7.5, 12.5, 17.5]:
			b.box(Vector3(x, 5.225, z), Vector3(3.44, 0.16, 0.63), METAL)
			_lit.box(Vector3(x, 5.127, z), Vector3(3.31, 0.049, 0.54), WHITE)
	for x in [-15, -10, -5, 0, 5, 10, 15]:
		b.box(Vector3(x, 5.69, -7.2), Vector3(0.09, 0.2, 41.2), Color("bad1ce"))
	for side in [-1, 1]:
		for i in range(11):
			var pos := Vector3(19.798 * side, 1.874, -25.6 + i * 3.57)
			b.box(pos, Vector3(0.08, 2.05, 3.13), INK)
			b.box(pos - Vector3(side * 0.054, 0, 0), Vector3(0.07, 1.87, 2.94), GLASS if i % 3 else Color("88bacc"))
			b.box(pos - Vector3(side * 0.107, 0, 0), Vector3(0.05, 1.92, 0.085), INK)


func _board(value: String, pos: Vector3, width: float, color: Color, yaw := 0.0) -> void:
	var basis := Basis(Vector3.UP, yaw)
	b.frame(pos, Vector3(0, yaw, 0))
	b.box(Vector3.ZERO, Vector3(width, 0.89, 0.15), color, 0.042)
	b.box(Vector3(0, -0.37, 0), Vector3(width - 0.025, 0.09, 0.168), GOLD)
	for d in [-1, 1]:
		b.box(Vector3(d * width * 0.36, (5.46 - pos.y) / 2.0, 0), Vector3(0.034, 5.46 - pos.y, 0.034), METAL)
		var sign := Label3D.new()
		sign.text = value
		sign.font = S.font(900)
		sign.position = pos + basis * Vector3(0, 0.046, d * 0.09)
		sign.rotation.y = yaw if d == 1 else yaw + PI
		sign.font_size = 84
		sign.pixel_size = minf(0.0076, width * 0.84 / maxf(1.0, sign.font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, 84).x))
		sign.modulate = WHITE
		sign.outline_size = 0
		add_child(sign)
	b.frame()


func _signs() -> void:
	$Wayfinding.hide()
	$Landmarks/DuckeesEntranceStatue/DuckeesSign.hide()
	for i in range(4):
		var x := -10.7 + i * 4.1
		for z in [-7.0, -22.0]:
			_board("A%d" % (i + 1), Vector3(x, 3.22, z), 1.34, TEAL)
		for z in [9.2, -2.6]:
			_board("B%d" % (i + 1), Vector3(x, 3.22, z), 1.34, CORAL)
	_board("BAKERY", Vector3(7.1, 3.16, -24.3), 4.1, Color("9e592e"))
	_board("FRIDGE / FREEZER", Vector3(-12.1, 3.16, -24.3), 7.0, Color("266d91"))
	_board("DELI", Vector3(-16.4, 3.13, -9), 2.9, CORAL, PI * 0.5)
	_board("PRODUCE", Vector3(-16, 3.1, 5.3), 4.15, Color("388448"), PI * 0.5)
	_board("EXIT   /   VANS", Vector3(6, 3.86, 12.99), 6.4, INK)
	_board("DUCKEES", Vector3(6, 4.51, 13.65), 5.0, CORAL)
	for i in range(2):
		var at := Vector3(11.85 if i == 0 else 16.05, 3.24, -7.45)
		_board("CHECKOUT  %d" % (i + 1), at, 3.8, Color("177654"))
		var old := get_node_or_null("../CheckoutOne/Marker" if i == 0 else "../CheckoutTwo/Marker")
		if old != null:
			old.hide()
		for side in [-1, 1]:
			b.box(Vector3(at.x + side * 1.15, 0.021, -7.0), Vector3(0.092, 0.022, 1.9), GOLD)
	for x in [3.6, 8.45]:
		b.box(Vector3(x, 0.012, 5.52), Vector3(0.13, 0.009, 15.19), TEAL)
		b.box(Vector3(x + 0.18, 0.012, 5.52), Vector3(0.074, 0.009, 15.19), GOLD)


func _details() -> void:
	for i in range(6):
		var a := i * TAU / 6.0
		var p := Vector3(-16 + 1.42 * cos(a), 1.06, 5.3 + 1.42 * sin(a))
		for j in range(9):
			var pos := p + Vector3((j % 3 - 1) * 0.218, 0, (floori(j / 3.0) - 1) * 0.213)
			b.ball(pos, Vector3.ONE * 0.116, [CORAL, Color("8ac047"), Color("f39836")][i % 3], 8, 5)
			b.beam(pos + Vector3.UP * 0.089, pos + Vector3(0.022, 0.148, 0), 0.013, Color("375733"))
	for i in range(15):
		var x := 2.97 + i * 0.59
		b.box(Vector3(x, 2.46, -25), Vector3(0.592, 0.13, 1.87), CORAL if i % 2 else WHITE)
		b.box(Vector3(x, 2.31, -24.1), Vector3(0.59, 0.28, 0.079), CORAL if i % 2 else WHITE)
		for j in range(2):
			b.ball(Vector3(x, 1.439, -24.66 - j * 0.45), Vector3(0.23, 0.11, 0.127), Color("dd8b40"), 8, 5)
	for i in range(11):
		b.box(Vector3(-18.5 + i * 1.28, 1.26, -24.148), Vector3(0.06, 1.066, 0.053), INK)
		b.box(Vector3(-18.38 + i * 1.28, 1.36, -24.106), Vector3(0.047, 0.34, 0.055), WHITE)
	for x in [14.1, 18.0]:
		b.box(Vector3(x, 0.549, -8.064), Vector3(1.56, 0.935, 0.091), TEAL)
		b.box(Vector3(x, 1.49, -9.1), Vector3(0.12, 0.44, 0.124), INK)
		b.box(Vector3(x, 1.789, -9.1), Vector3(0.684, 0.424, 0.109), INK)
		b.box(Vector3(x, 1.79, -9.036), Vector3(0.586, 0.33, 0.029), Color("6de5b5"))
		for j in range(3):
			b.box(Vector3(x, 1.68 + j * 0.098, -9.011), Vector3(0.46 - j * 0.074, 0.042, 0.012), TEAL)
		b.box(Vector3(x, 0.998, -8.035), Vector3(1.575, 0.082, 0.09), GOLD)
	for i in range(9):
		b.box(Vector3(-16.986, 1.31, -16.89 + i * 1.944), Vector3(2.59, 0.102, 1.713), INK)
		for j in range(3):
			b.ball(Vector3(-16.89, 1.416, -17.29 + i * 1.944 + j * 0.409), Vector3(0.71, 0.124, 0.173), Color("db7969") if i % 2 else GOLD, 9, 5)


func _outside() -> void:
	for offset in range(8):
		b.box(Vector3(4.02 + offset * 0.58, 0.036, 15.59), Vector3(0.316, 0.015, 2.13), WHITE)
	for x in [-1.76, 1.2, 8.6, 11.37, 14.08]:
		b.box(Vector3(x, 0.036, 20.86), Vector3(0.082, 0.014, 5.5), WHITE)
	for side in [-1, 1]:
		b.box(Vector3(6.8 + side * 3.21, 0.042, 33.61), Vector3(0.087, 0.014, 14.1), WHITE)
		b.box(Vector3(6.8 + side * 4.296, 0.006, 34.5), Vector3(1.6, 0.05, 15.82), Color("c5c6b5"))
		for i in range(5):
			var p := Vector3(6.8 + (7.2 + (i % 2) * 1.3) * side, 0, 28.1 + i * 4.2)
			b.drum(p + Vector3.UP * 1.05, 0.262, 2.08, Color("77533d"), 0.201)
			for j in range(3):
				b.drum(p + Vector3.UP * (2.3 + j * 1.01), 1.51 - 0.308 * j, 1.95, Color("287c5e") if j % 2 else Color("469d64"), 0.15, 0.97, 8)
	for i in range(3):
		var x := -4.6 + 11.4 * i
		var paint: Color = [Color("d6754a"), Color("5ca5bf"), Color("e5b443")][i]
		b.box(Vector3(x, 1.817, 45), Vector3(8.14, 3.645, 6.0), paint)
		b.box(Vector3(x, 3.626, 45), Vector3(8.53, 0.23, 6.48), WHITE)
		b.box(Vector3(x, 4.414, 45), Vector3(8.62, 1.511, 6.56), INK, 0.035, 0.57)
		b.box(Vector3(x, 1.173, 41.93), Vector3(1.346, 2.396, 0.215), CORAL if i == 1 else TEAL)
		b.box(Vector3(x, 2.6, 41.5), Vector3(2.08, 0.19, 1.32), WHITE)
		b.ball(Vector3(x + 0.48, 1.24, 41.8), Vector3.ONE * 0.11, GOLD)
		for d in [-1, 1]:
			var px: float = x + d * 2.38
			b.box(Vector3(px, 1.836, 41.89), Vector3(1.662, 1.585, 0.145), WHITE)
			b.box(Vector3(px, 1.836, 41.799), Vector3(1.48, 1.409, 0.105), INK)
			b.box(Vector3(px, 1.836, 41.704), Vector3(0.079, 1.427, 0.115), WHITE)
			b.box(Vector3(px, 1.836, 41.704), Vector3(1.5, 0.081, 0.115), WHITE)
