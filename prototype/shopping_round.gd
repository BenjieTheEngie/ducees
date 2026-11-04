extends Node

## Local single-player proof-of-concept for the shopping race loop.
## NOT multiplayer-authoritative yet; multiplayer synchronization comes later.

signal shopping_list_changed
signal round_completed

@export_range(1, 10, 1) var number_of_items: int = 3
@export var status_label: Label

var required_items: Array[StringName] = []
var collected_items: Dictionary = {}
var finished: bool = false


func _ready() -> void:
	add_to_group("shopping_round")
	# Let every grocery Area3D join the tree before choosing the list.
	call_deferred("_start_round")


func _start_round() -> void:
	var available_items: Array[StringName] = []
	var pickups: Array[Node] = get_tree().get_nodes_in_group("grocery_pickups")

	for pickup in pickups:
		var item_id: StringName = StringName(str(pickup.get("item_id")))
		if item_id != &"" and not available_items.has(item_id):
			available_items.append(item_id)

	available_items.shuffle()
	required_items.clear()
	collected_items.clear()
	finished = false

	var count: int = mini(number_of_items, available_items.size())
	for i in range(count):
		required_items.append(available_items[i])

	# For this test, only requested products stay visible / collectible.
	for pickup in pickups:
		var item_id: StringName = StringName(str(pickup.get("item_id")))
		if not required_items.has(item_id):
			pickup.hide()
			pickup.set_deferred("monitoring", false)

	_update_hud("Find the groceries, then reach checkout!")


func try_collect(item_id: StringName) -> bool:
	if finished or not required_items.has(item_id) or collected_items.has(item_id):
		return false

	collected_items[item_id] = true
	shopping_list_changed.emit()
	if collected_items.size() == required_items.size():
		_update_hud("All groceries collected! Head to CHECKOUT.")
	else:
		_update_hud("Collected: %s" % String(item_id))
	return true



func try_checkout() -> bool:
	if finished:
		return false

	if required_items.is_empty() or collected_items.size() < required_items.size():
		_update_hud("Still missing groceries! Return after collecting them.")
		return false

	finished = true
	_update_hud("YOU WIN! Shopping run complete.")
	round_completed.emit()

	# Safely transition to the end screen.
	get_tree().call_deferred(
		"change_scene_to_file",
        "res://ui/end_screen.tscn"
	)

	return true



func _update_hud(message: String) -> void:
	if status_label == null:
		print(message)
		return

	var lines: PackedStringArray = PackedStringArray(["SHOPPING LIST"])
	for item_id in required_items:
		var mark: String = "[X]" if collected_items.has(item_id) else "[ ]"
		lines.append("%s %s" % [mark, String(item_id)])

	lines.append("")
	lines.append(message)
	status_label.text = "\n".join(lines)
