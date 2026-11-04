extends Area3D

## A player can finish only once all shopping-list items are collected.

func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node3D) -> void:
	if not body is CharacterBody3D:
		return

	var round_manager: Node = get_tree().get_first_node_in_group("shopping_round")
	if round_manager != null:
		round_manager.try_checkout()
