extends Node3D

## Visual mirror of the local shopping inventory. This does not own gameplay
## state, alter the cart collider, or remove stock from shelves.
const Catalog = preload("res://game/product_catalog.gd")
const MAX_SLOTS: int = 8
var _manager: Node
var _models: Dictionary = {}


func bind_round(manager: Node) -> void:
	_manager = manager
	if not _manager.is_connected("shopping_list_changed", _sync):
		_manager.connect("shopping_list_changed", _sync)
	_sync()


func displayed_count() -> int:
	return _models.size()


func _sync() -> void:
	if not is_instance_valid(_manager):
		return
	var collected: Dictionary = _manager.get("collected_items")
	for item_id in _models.keys():
		if not collected.has(item_id):
			var stale: Node = _models[item_id]
			if is_instance_valid(stale):
				stale.queue_free()
			_models.erase(item_id)

	var slot: int = 0
	for item_id in collected:
		if slot >= MAX_SLOTS:
			break
		var path: String = Catalog.model_path(StringName(item_id))
		if path.is_empty():
			continue
		var visual: Node3D
		if _models.has(item_id):
			visual = _models[item_id] as Node3D
		else:
			var packed: PackedScene = load(path) as PackedScene
			if packed == null:
				push_warning("Cart visual is missing for " + str(item_id))
				continue
			visual = packed.instantiate() as Node3D
			if visual == null:
				continue
			add_child(visual)
			_models[item_id] = visual
		var row: int = floori(float(slot) / 2.0)
		visual.position = Vector3(-0.165 + 0.33 * float(slot % 2), -0.225, -0.345 + 0.23 * float(row))
		visual.scale = Vector3.ONE * 0.54
		slot += 1
