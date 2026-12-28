extends Node3D

const Vehicle = preload("res://store/props/DeliveryVehicleVisual.tscn")
var _vehicle: Node3D
var _shape: CollisionShape3D


func _ready() -> void:
	_vehicle = Vehicle.instantiate()
	add_child(_vehicle)
	_vehicle.position = Vector3(0, -0.9, 0)
	_vehicle.hide()
	var box := BoxShape3D.new()
	box.size = Vector3(1.8, 1.6, 4.1)
	_shape = CollisionShape3D.new()
	_shape.name = "DeliveryVehicleCollision"
	_shape.shape = box
	_shape.position = Vector3(0, -0.1, 0)
	_shape.disabled = true
	get_parent().add_child.call_deferred(_shape)


func set_vehicle_active(active: bool, physics_owner: bool) -> void:
	_vehicle.visible = active
	_shape.set_deferred("disabled", not active or not physics_owner)
