extends SceneTree

const Layout = preload("res://store/DuckeesStoreLayout.tscn")
const Stock = preload("res://store/StoreStock.tscn")
const Variation = preload("res://store/store_variation.gd")
var failures: int = 0
var checks: int = 0


func _initialize() -> void:
	call_deferred("_run")


func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error("FAIL: " + message)


# A 25 cm map of real fixture collisions at shopper height. Use a half
# metre radius and expand cartons by the same amount, including corners.
# This tests static access. The physical route test also steers the cart.
func _base_grid(layout: Node3D, extra := 0) -> AStarGrid2D:
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(-80, -112, 161+4*extra, 174)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_MANHATTAN
	grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_MANHATTAN
	grid.update()
	var space := layout.get_world_3d().direct_space_state
	var query := PhysicsShapeQueryParameters3D.new()
	var probe := SphereShape3D.new()
	probe.radius = 0.5
	query.shape = probe
	query.collision_mask = 4
	for x in range(-80,81+extra*4):
		for z in range(-112,62):
			query.transform = Transform3D(Basis.IDENTITY,Vector3(x*0.25,0.65,z*0.25))
			if not space.intersect_shape(query,1).is_empty():
				grid.set_point_solid(Vector2i(x,z))
	return grid


func _routes(grid: AStarGrid2D, variant: Node, stock: Node, seed_value: int) -> void:
	var marked: Array[Vector2i] = []
	for box in variant.get_children():
		var pos := Vector2(box.position.x, box.position.z) * 4.0
		for x in range(ceili(pos.x-4), floori(pos.x+4)+1):
			for z in range(ceili(pos.y-4), floori(pos.y+4)+1):
				var cell := Vector2i(x,z)
				if not grid.is_point_solid(cell):
					grid.set_point_solid(cell)
					marked.append(cell)
	var targets := {"Register 1": Vector2(11.85,-7), "Register 2": Vector2(16.05,-7), "Exit": Vector2(6.8,14.5)}
	for item in stock.get_node("Pickups").get_children():
		targets[item.name] = Vector2(item.position.x, item.position.z)
		if item.reverse_offset != Vector3.ZERO:
			var back: Vector3 = item.position + item.reverse_offset
			targets[str(item.name) + " reverse"] = Vector2(back.x,back.z)
	for name in targets:
		var dest := Vector2i((targets[name] * 4.0).round())
		check(not grid.get_id_path(Vector2i(24,40),dest).is_empty(), "seed %d path to %s" % [seed_value,name])
	for cell in marked:
		grid.set_point_solid(cell,false)


func _run() -> void:
	var layout := Layout.instantiate()
	root.add_child(layout)
	await physics_frame
	await physics_frame
	var grid := _base_grid(layout)
	check(grid.is_point_solid(Vector2i(-10,-71)), "grid sees A3 shelf")
	var stock: Node3D = Stock.instantiate()
	root.add_child(stock)
	var variant: Node3D = Variation.new()
	root.add_child(variant)
	variant.call("configure", stock)
	var signatures: Dictionary = {}
	for seed_value in range(30):
		variant.call("apply", seed_value)
		_routes(grid,variant,stock,seed_value)
		var signature: Dictionary = variant.call("signature")
		signatures[str(signature)] = true
		check(signature["cartons"].size() == 20 and variant.get_child_count() == 20, "twenty obstacles")
		for lane in range(6):
			var middle: float = Variation.LANES[lane%3]
			var a: Vector3 = variant.get_child(lane*2).position
			var b: Vector3 = variant.get_child(lane*2+1).position
			check((a.x-middle)*(b.x-middle) < 0.0 and b.z-a.z > 4.5, "cartons stagger and leave turning space")
			check(1.59 + absf(a.x-middle) - 0.5 >= 1.8 and 1.59 + absf(b.x-middle) - 0.5 >= 1.8, "room to pass either side")
		var ids: Dictionary = {}
		for pickup in stock.get_node("Pickups").get_children():
			ids[pickup.get("item_id")] = true
			var hint: String = pickup.get("location_hint")
			var i: int = Variation.AISLES.find(hint)
			if i >= 0:
				check(absf(absf(pickup.position.x - Variation.X_CENTERS[i]) - 1.12) < 0.01, "trigger follows correct shelf row")
			for obstacle in variant.get_children():
				check(Vector2(pickup.position.x - obstacle.position.x, pickup.position.z - obstacle.position.z).length() > 1.7, "carton cannot obstruct a grocery trigger")
		check(ids.size() == 24, "unique products preserved")
		variant.call("apply", seed_value)
		check(signature == variant.call("signature"), "seed reproducible")
	check(signatures.size() > 8, "multiple meaningful variants")
	variant.call("reset")
	check(variant.get_child_count() == 0, "reset removes obstacles")
	check(stock.get_node("Pickups/Pickup_cereal").get("location_hint") == "A1", "reset restores original hint")
	layout.queue_free()
	stock.queue_free()
	variant.queue_free()
	await process_frame
	for index in [0,1,2]:
		await _extension(index)
	print("Duckees variants: ", checks - failures, "/", checks, " passed")
	quit(0 if failures == 0 else 1)


func _extension(index: int) -> void:
	var layout := Layout.instantiate()
	var stock := Stock.instantiate()
	var variation := Variation.new()
	var wing := preload("res://store/branch.gd").new()
	for node in [layout,stock,variation,wing]:
		root.add_child(node)
	variation.configure(stock)
	wing.build(layout,stock,index,true)
	await physics_frame
	await physics_frame
	var grid := _base_grid(layout,wing.WIDTHS[index])
	var stocked := 0
	for item in stock.get_node("Pickups").get_children():
		if item.reverse_offset != Vector3.ZERO:
			stocked += 1
			check(item.get_child_count() == 3, "two shapes and one marker")
			var face: Vector3 = item.global_position + item.reverse_offset
			check(item.closest_face(face) == face and item.closest_face(item.global_position) == item.global_position, "pick correct approach")
	check(stocked == 16, "all sixteen shelf groceries have a reverse face")
	var displays := stock.find_children("*","MultiMeshInstance3D",true,false)
	displays.append_array(wing.find_children("*","MultiMeshInstance3D",true,false))
	check(not displays.is_empty(), "stock batches exist")
	var sections := {}
	for batch in displays:
		check(batch.multimesh.instance_count == 30, "thirty packages per section")
		sections[batch.get_parent()] = true
	check(sections.size() == 36 + [0,20,24][index], "every section has product meshes")
	# Check actual printed faces, including on headless renderers that
	# do not retain GPU instance transforms.
	for section in sections:
		var sides := Vector2i.ZERO
		var labels := {}
		for tag in section.get_children():
			if tag is Label3D:
				if tag.position.z > 0 and tag.basis.z.z > 0:
					sides.y += 1
				elif tag.position.z < 0 and tag.basis.z.z < 0:
					sides.x += 1
				labels[tag.text] = true
		check(sides == Vector2i(16,16) and labels.size() <= 2, "fifteen outward package labels and one header per face")
	check(wing.racks.size() == 4*index, "additional shelf count")
	for seed_number in range(30):
		variation.apply(seed_number)
		wing.relocate()
		_routes(grid,variation,stock,seed_number)
		for id in wing.slots:
			var item := stock.get_node("Pickups/Pickup_"+id)
			check(item.position == wing.slots[id].point and item.location_hint == wing.slots[id].aisle, "branch pickup and sign after shuffle")
	for node in [layout,stock,variation,wing]:
		node.queue_free()
	await process_frame
