extends Node3D

const Rules = preload("res://game/round_rules.gd")
const InventoryVisual = preload("res://store/cart_inventory_visual.gd")
const StoreVariation = preload("res://store/store_variation.gd")

## Reuse the existing level/player without changing the legacy prototype's spawn.
@onready var player: CharacterBody3D = $Level/tmpPlayer
@onready var spawn_point: Marker3D = $PlayerSpawn
@onready var round_manager: Node = $RoundManager


func _ready() -> void:
	# Root _ready runs before the round manager's deferred list selection.
	var mode: int = Rules.valid_mode(int(get_tree().get_meta(Rules.MODE_META, Rules.DEFAULT_MODE)))
	round_manager.set("number_of_items", Rules.item_count(mode))
	round_manager.set("record_mode", mode)
	var timed: bool = not bool(get_tree().get_meta(Rules.PRACTICE_META, false))
	round_manager.set("timed_match", timed)
	if timed:
		var variation: Node3D = StoreVariation.new()
		variation.name = "StoreVariation"
		add_child(variation)
		variation.call("configure", $StoreStock)
		variation.call("apply", Time.get_ticks_usec())
	player.global_transform = spawn_point.global_transform
	player.velocity = Vector3.ZERO
	var cart: Node = player.get_node_or_null("CarriageArm/CarriageBody")
	if cart != null and cart.has_method("reset_to_player"):
		cart.reset_to_player()
		var display: Node3D = InventoryVisual.new()
		display.name = "InventoryDisplay"
		cart.add_child(display)
		display.call("bind_round", round_manager)
