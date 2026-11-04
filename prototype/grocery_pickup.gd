extends Area3D

## Put this script on a grocery Area3D with a CollisionShape3D child.
## A player touching an item on the current shopping list collects it.

@export var item_id: StringName = &"Milk"
var collected: bool = false


func _ready() -> void:
	add_to_group("grocery_pickups")
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node3D) -> void:
	if collected or not body is CharacterBody3D:
		return

	var round_manager: Node = get_tree().get_first_node_in_group("shopping_round")
	if round_manager == null:
		return

	if round_manager.try_collect(item_id):
		collected = true
		# Defer scene removal until after the Area3D physics signal.
		set_deferred("monitoring", false)
		call_deferred("queue_free")
