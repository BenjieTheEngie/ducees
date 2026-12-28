extends Area3D

## One interactable product type at a visible stocked display.
## The stock is separate from this trigger and remains on the shelf.
@export var item_id: StringName = &""
@export var location_hint: String = ""

@onready var marker: Label3D = $Marker
var _requested: bool = false
var _collected: bool = false


func _ready() -> void:
	add_to_group("grocery_pickups")
	marker.hide()
	set_deferred("monitoring", false)
	body_entered.connect(_on_body_entered)


func get_location_hint() -> String:
	return location_hint


func set_requested(requested: bool) -> void:
	_requested = requested
	_collected = false
	marker.text = String(item_id).to_upper()
	marker.visible = requested
	set_deferred("monitoring", requested)


func _on_body_entered(body: Node3D) -> void:
	if not _requested or _collected or not body is CharacterBody3D:
		return
	var manager: Node = get_tree().get_first_node_in_group("shopping_round")
	if manager == null:
		return
	if manager.try_collect(item_id):
		_collected = true
		marker.hide()
		set_deferred("monitoring", false)
