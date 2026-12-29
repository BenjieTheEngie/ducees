extends Node3D

## Each branch has one layout per scene. Timed rematches shuffle the main
## floor first, then restore the products assigned to the east wing.
const Shelf = preload("res://store/props/DuckeesSupermarketShelf.tscn")
const Case = preload("res://store/props/StockCarton.tscn")
const Batch = preload("res://store/props/mesh_batch.gd")
const Catalog = preload("res://game/product_catalog.gd")
const Tile = preload("res://store/market_floor.gdshader")
const S = preload("res://ui/shop_style.gd")
const NAMES := ["Market", "Harbor", "Depot"]
const WIDTHS := [0, 15, 28]
const ITEMS := ["oats","juice","crackers","sugar","rice","beans","popcorn","tea"]
const INK := Color("1b3a48")
const PAPER := Color("fff3d6")
var index := 0
var racks: Array[Rect2] = []
var slots := {}
var _stock: Node3D
var _batch := Batch.new()
var _accent: Color


func build(layout: Node3D, stock: Node3D, selected: int, traffic: bool) -> void:
	index = clampi(selected,0,2)
	_stock = stock
	var width: float = WIDTHS[index]
	layout.get_node("Perimeter/RightWall").position.x = 20 + width
	_accent = [Color("096966"), Color("146898"), Color("bf4428")][index]
	_batch.box(Vector3(20+width,4.6,-7.2), Vector3(0.25,2.5,41.2), PAPER)
	_batch.box(Vector3(20+width,3.6,-7.2), Vector3(0.35,1.0,41.2), _accent)
	if index:
		_shell(width)
		for i in range(4 * index):
			var origin := Vector3(24.5 + i%2*6.0, 0, -17 if i < 2 else 2)
			if index == 2:
				origin = Vector3(26.5 + i%2*14, 0, -22 + floori(i/2.0)*9.8)
			_rack(origin, i)
			if traffic:
				var box := Case.instantiate()
				box.position = origin + (Vector3(1.42,0,4.1) if index == 1 else Vector3(-3.1,0,1.45))
				add_child(box)
		relocate()
	var art := MeshInstance3D.new()
	art.mesh = _batch.bake()
	add_child(art)
	_batch = null


func relocate() -> void:
	for id in slots:
		var pickup := _stock.get_node("Pickups/Pickup_" + id)
		pickup.position = slots[id].point
		pickup.location_hint = slots[id].aisle


func _shell(w: float) -> void:
	var center := 20 + w * 0.5
	for z in [-27.8,13.4]:
		var body := StaticBody3D.new()
		body.collision_layer = 4
		var bounds := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(w, 5.8, 0.24)
		bounds.shape = shape
		body.position = Vector3(center,2.9,z)
		body.add_child(bounds)
		add_child(body)
		_batch.box(body.position, shape.size, PAPER)
		_batch.box(Vector3(center,3.65,z), Vector3(w,1.1,0.32), _accent)
	var floor_art := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(w,41.2)
	floor_art.mesh = plane
	floor_art.position = Vector3(center,0.006,-7.2)
	var mat := ShaderMaterial.new()
	mat.shader = Tile
	floor_art.material_override = mat
	add_child(floor_art)
	_batch.box(Vector3(center,5.91,-7.2),Vector3(w,0.22,41.6),Color("d2dfda"))
	for z in [-25,-19,-13,-7,-1,5,11]:
		_batch.box(Vector3(center,5.5,z),Vector3(w,0.42,0.22),INK)
		for j in range(3 * index):
			_batch.box(Vector3(20 + (j+0.5)*w/(3*index),5.2,z),Vector3(3.4,0.19,0.61),Color.WHITE)
	for z in [-19,1]:
		_sign(Vector3(20,3.85,z), "HARBOR   /   C" if index == 1 else "DEPOT   /   D", 5.2, PI/2)
	for x in [19.6,20.0]:
		_batch.box(Vector3(x,0.015,-7.2), Vector3(0.16,0.012,41), _accent)


func _sign(p: Vector3, value: String, w: float, yaw: float) -> void:
	_batch.frame(p,Vector3(0,yaw,0))
	_batch.box(Vector3.ZERO,Vector3(w,0.88,0.16),_accent)
	_batch.box(Vector3(0,-0.43,0),Vector3(w,0.09,0.19),S.GOLD)
	for side in [-1,1]:
		_batch.box(Vector3(side*w*0.4,(5.8-p.y)/2.0,0),Vector3(0.03,5.8-p.y,0.03),INK)
		var l := Label3D.new()
		l.position = p + Vector3(0,0,side*0.1).rotated(Vector3.UP,yaw)
		l.rotation.y = yaw if side == 1 else yaw+PI
		l.text = value
		l.font = S.font(900)
		l.font_size = 72
		l.pixel_size = 0.007
		l.outline_size = 0
		add_child(l)
	_batch.frame()


func _rack(p: Vector3, i: int) -> void:
	var yaw := PI/2 if index == 1 else 0.0
	if (index == 1 and i%2 == 0) or (index == 2 and floori(i/2.0)%2 == 1):
		yaw += PI
	var x_axis := Vector3.RIGHT.rotated(Vector3.UP,yaw)
	var z_axis := Vector3.BACK.rotated(Vector3.UP,yaw)
	var id: String = ITEMS[i]
	var aisle := ("C" if index == 1 else "D") + str(i+1)
	slots[id] = {"point":p - z_axis * 1.14 + Vector3.UP,"aisle":aisle}
	var length := 5 if index == 1 else 3
	var dims := Vector2(0.92,14.8) if index == 1 else Vector2(8.8,0.92)
	racks.append(Rect2(Vector2(p.x,p.z)-dims/2,dims))
	_sign(p, aisle + "   " + id.to_upper(), 4.6, yaw)
	if index == 1:
		_sign(p + Vector3.UP * 3.94 - x_axis * 6.7, aisle, 1.6, yaw+PI/2)
		_sign(p + Vector3.UP * 3.94 + x_axis * 6.7, aisle, 1.6, yaw+PI/2)
	var product := load(Catalog.model_path(StringName(id.capitalize()))) as PackedScene
	for n in range(length):
		var unit := Shelf.instantiate()
		unit.position = p + x_axis * ((n - (length-1)*0.5)*3.0)
		unit.rotation.y = yaw
		_batch.frame(unit.position,Vector3(0,yaw,0))
		_batch.box(Vector3(0,1.13,0.469),Vector3(2.78,1.98,0.026), INK)
		_batch.box(Vector3(0,1.61,0.492),Vector3(2.78,0.63,0.027),_accent)
		_batch.box(Vector3(0,1.28,0.508),Vector3(2.78,0.049,0.03),S.GOLD)
		_batch.frame()
		var banner := Label3D.new()
		banner.position = unit.position + z_axis*0.53 + Vector3.UP*1.61
		banner.rotation.y = yaw
		banner.text = aisle + "   /   " + id.to_upper()
		banner.font = S.font(900)
		banner.font_size = 48
		banner.pixel_size = 0.005
		banner.outline_size = 0
		add_child(banner)
		add_child(unit)
		for k in range(9):
			var model := product.instantiate()
			unit.add_child(model)
			model.position = Vector3((k%3-1)*0.79,0.3375+floori(k/3.0)*0.49,-0.08)
	# Fill the old display with the product that remains in that aisle.
	var aisle_root := _stock.get_node("Shelves")
	for group in aisle_root.get_children():
		var first = group.get_child(0)
		for display in group.get_children():
			if display.get_child(0).scene_file_path == product.resource_path:
				var replacement := first.duplicate()
				replacement.transform = display.transform
				group.remove_child(display)
				display.queue_free()
				group.add_child(replacement)
