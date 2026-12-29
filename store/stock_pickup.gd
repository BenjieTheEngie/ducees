extends Area3D

## One interactable product type at a visible stocked display.
## The stock is separate from this trigger and remains on the shelf.
@export var item_id: StringName = &""
@export var location_hint: String = ""

@onready var marker: Label3D = $Marker
var reverse_offset := Vector3.ZERO
var _requested: bool = false
var _collected: bool = false
var _shopper: Node3D


func add_reverse(offset: Vector3) -> void:
	if reverse_offset != Vector3.ZERO:
		return
	reverse_offset = offset
	var shape := $CollisionShape3D.duplicate()
	shape.position = offset
	add_child(shape)


func closest_face(from: Vector3) -> Vector3:
	var other := global_position + reverse_offset
	return other if from.distance_squared_to(other) < from.distance_squared_to(global_position) else global_position


# Keep just one marker. Two overlapping billboard labels in a narrow lane
# can obscure both products.
func follow(shopper: Node3D) -> void:
	_shopper = shopper


func _process(_delta: float) -> void:
	if marker.visible and reverse_offset != Vector3.ZERO and is_instance_valid(_shopper):
		marker.position = Vector3.UP * 0.87 + (closest_face(_shopper.global_position) - global_position)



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
