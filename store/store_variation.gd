extends Node3D

## Keep the physical supermarket footprint fixed and vary stocked aisle
## locations plus a handful of harmless, bypassable carton obstructions.
## Identical seeds generate identical layouts for every peer.
const PAIRS: Array[Vector2i] = [Vector2i(0, 2), Vector2i(1, 3), Vector2i(4, 6), Vector2i(5, 7)]
const AISLES: Array[String] = ["A1", "A2", "A3", "A4", "B1", "B2", "B3", "B4"]
const X_CENTERS: Array[float] = [-10.7, -6.6, -2.5, 1.6, -10.7, -6.6, -2.5, 1.6]
const BOX_CANDIDATES: Array[Vector3] = [
	Vector3(-9, 0, -5.4), Vector3(-0.4, 0, -4.2), Vector3(7.8, 0, -16),
	Vector3(10, 0, 0.4), Vector3(7.6, 0, 3.5), Vector3(-12, 0, -5.5),
	Vector3(4.8, 0, -21.6), Vector3(-4.5, 0, 10.5), Vector3(9.8, 0, -20),
	Vector3(5.5, 0, -3.2)
]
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
	var choices: Array[int] = []
	for i in range(BOX_CANDIDATES.size()):
		choices.append(i)
	for i in range(choices.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: int = choices[i]
		choices[i] = choices[j]
		choices[j] = tmp
	for i in range(4):
		var index: int = choices[i]
		_box_indices.append(index)
		var obstacle: Node3D = OBSTACLE.instantiate()
		obstacle.name = "Carton_%d" % index
		add_child(obstacle)
		obstacle.position = BOX_CANDIDATES[index]
		obstacle.rotation.y = float(rng.randi_range(0, 3)) * PI / 2.0


func signature() -> Dictionary:
	return {"aisles": _mapping.duplicate(), "cartons": _box_indices.duplicate()}
