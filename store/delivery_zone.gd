extends Area3D

@export var dropoff: bool = false

@onready var marker: Label3D = $Marker
@onready var pad: MeshInstance3D = $FloorMarker
var _active: bool = false


func _ready() -> void:
	add_to_group("delivery_zones")
	body_entered.connect(_on_body_entered)
	set_active(false)


func set_active(active: bool) -> void:
	_active = active
	marker.visible = active
	marker.text = ("DROP-OFF" if active else "DELIVERY ADDRESS") if dropoff else ("LOAD VAN" if active else "LOADING BAY")
	marker.modulate = Color(1.0, 0.88, 0.24) if active else Color(0.7, 0.75, 0.8)
	pad.visible = active


func _on_body_entered(body: Node3D) -> void:
	if not _active or not body.is_in_group("local_shopper"):
		return
	var manager: Node = get_tree().get_first_node_in_group("shopping_round")
	if manager != null and manager.has_method("try_delivery"):
		if dropoff:
			manager.try_delivery()
		else:
			manager.try_load_vehicle()
