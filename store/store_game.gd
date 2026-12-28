extends Node3D

## Reuse the existing level/player without changing the legacy prototype's spawn.
@onready var player: CharacterBody3D = $Level/tmpPlayer
@onready var spawn_point: Marker3D = $PlayerSpawn


func _ready() -> void:
	player.global_transform = spawn_point.global_transform
	player.velocity = Vector3.ZERO
	var cart: Node = player.get_node_or_null("CarriageArm/CarriageBody")
	if cart != null and cart.has_method("reset_to_player"):
		cart.reset_to_player()
