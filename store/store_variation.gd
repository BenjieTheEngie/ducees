extends Node3D

## Keep the physical supermarket footprint fixed and vary stocked aisle
## locations and the side to pass each staggered pair of stock cartons.
## Identical seeds generate identical layouts for every peer.
const PAIRS: Array[Vector2i] = [Vector2i(0, 2), Vector2i(1, 3), Vector2i(4, 6), Vector2i(5, 7)]
const AISLES: Array[String] = ["A1", "A2", "A3", "A4", "B1", "B2", "B3", "B4"]
const X_CENTERS: Array[float] = [-10.7, -6.6, -2.5, 1.6, -10.7, -6.6, -2.5, 1.6]
# Each of six interior passages gets two cartons, one on each side.
# A 3.18 m passage keeps at least 1.81 m free beside a 1 m carton.
const LANES := [-8.65, -4.55, -0.45]
const OFFSET := 0.72
const WEAVES := 6
const FLANKS: Array[Vector3] = [
	Vector3(-11.90,0,-12.80), Vector3(2.90,0,-12.80),
	Vector3(-11.89,0,3.77), Vector3(2.90,0,4.75)
]
const OPEN_FLOOR: Array[Vector3] = [
	Vector3(10.4,0,0.6), Vector3(10.5,0,-18.3), Vector3(3.4,0,-21.12),
	Vector3(-4.5,0,10.65), Vector3(-8.9,0,10.65), Vector3(-1.2,0,10.7),
	Vector3(11.9,0,-13.4), Vector3(14.9,0,3.0)
]
const EXTRA := 4
const CARTON_COUNT := WEAVES * 2 + 4 + EXTRA
const CANDIDATES := WEAVES * 4 + 4 + 8
const OBSTACLE = preload("res://store/props/StockCarton.tscn")
var _stock: Node3D
var _original_aisles: Dictionary = {}
var _original_pickups: Dictionary = {}
var _mapping: Array[int] = []
var _box_indices: Array[int] = []


func configure(stock: Node3D) -> void:
	_stock = stock
	_original_aisles.clear()
	_original_pickups.clear()
	for aisle in AISLES:
		var group: Node3D = _stock.get_node("Shelves/Aisle_" + aisle)
		_original_aisles[aisle] = group.position
	for pickup in _stock.get_node("Pickups").get_children():
		_original_pickups[pickup.name] = {"position": pickup.position, "hint": str(pickup.get("location_hint"))}


func reset() -> void:
	if not is_instance_valid(_stock):
		return
	for aisle in AISLES:
		_stock.get_node("Shelves/Aisle_" + aisle).position = _original_aisles[aisle]
	for pickup in _stock.get_node("Pickups").get_children():
		var original: Dictionary = _original_pickups[pickup.name]
		pickup.position = original["position"]
		pickup.set("location_hint", original["hint"])
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_mapping.assign([0, 1, 2, 3, 4, 5, 6, 7])
	_box_indices.clear()


func apply(seed_value: int) -> void:
	reset()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for pair in PAIRS:
		if rng.randi_range(0, 1) == 1:
			_mapping[pair.x] = pair.y
			_mapping[pair.y] = pair.x
	for i in range(AISLES.size()):
		var target: int = _mapping[i]
		var shift := Vector3(X_CENTERS[target] - X_CENTERS[i], 0, 0)
		_stock.get_node("Shelves/Aisle_" + AISLES[i]).position = _original_aisles[AISLES[i]] + shift
		for pickup in _stock.get_node("Pickups").get_children():
			var original: Dictionary = _original_pickups[pickup.name]
			if str(original["hint"]) == AISLES[i]:
				pickup.position = original["position"] + shift
				pickup.set("location_hint", AISLES[target])
	for passage in range(WEAVES):
		var side := rng.randi_range(0, 1)
		var lane: float = LANES[passage % LANES.size()]
		var first := -20.12 if passage < 3 else -0.51
		var second := -12.95 if passage < 3 else 4.79
		var dx := OFFSET if side == 1 else -OFFSET
		_place(passage*4 + side, Vector3(lane+dx, 0, first), 0.0)
		_place(passage*4 + 2 + 1-side, Vector3(lane-dx, 0, second), PI)
	for i in range(FLANKS.size()):
		_place(WEAVES*4+i, FLANKS[i], PI if i < 2 else 0.0)
	var choices: Array[int] = []
	for i in range(OPEN_FLOOR.size()):
		choices.append(i)
	for i in range(EXTRA):
		var j: int = choices.pop_at(rng.randi_range(0, choices.size()-1))
		_place(WEAVES*4+FLANKS.size()+j, OPEN_FLOOR[j], float(rng.randi_range(0,3))*PI/2.0)


func _place(index: int, center: Vector3, yaw: float) -> void:
	_box_indices.append(index)
	var obstacle: Node3D = OBSTACLE.instantiate()
	obstacle.name = "Carton_%d" % index
	obstacle.position = center
	obstacle.rotation.y = yaw
	add_child(obstacle)


func signature() -> Dictionary:
	return {"aisles": _mapping.duplicate(), "cartons": _box_indices.duplicate()}
