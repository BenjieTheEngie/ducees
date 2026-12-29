extends Node3D

## Rebuild only changed pickup/spill visuals from the host's snapshots.
const Chaos = preload("res://game/chaos_rules.gd")
var _stations: Dictionary = {}
var _spills: Dictionary = {}


func clear() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_stations.clear()
	_spills.clear()


func sync(state: Dictionary) -> void:
	var stations: Array = state.get("stations", [])
	for i in range(stations.size()):
		var station: Dictionary = stations[i]
		if not _stations.has(i):
			_stations[i] = _make_station(StringName(station["kind"]), station["position"])
		var node: Node3D = _stations[i]
		node.visible = bool(station["available"])
	var spills: Dictionary = state.get("spills", {})
	for id in _spills.keys():
		if not spills.has(id):
			var old: Node3D = _spills[id]
			remove_child(old)
			old.queue_free()
			_spills.erase(id)
	for id in spills:
		if not _spills.has(id):
			_spills[id] = _make_spill(spills[id]["position"])


func _make_station(kind: StringName, position_value: Vector3) -> Node3D:
	var root := Node3D.new()
	add_child(root)
	root.position = position_value
	var color: Color = Color(0.2, 0.9, 0.45)
	if kind == Chaos.SPILL:
		color = Color(0.24, 0.70, 0.95)
	elif kind == Chaos.QUACK:
		color = Color(1.0, 0.73, 0.18)
	var base := CylinderMesh.new()
	base.top_radius = 0.48
	base.bottom_radius = 0.48
	base.height = 0.07
	base.radial_segments = 20
	_add_mesh(root, base, Vector3(0, 0.045, 0), color.darkened(0.32))
	var token := CylinderMesh.new()
	token.top_radius = 0.19
	token.bottom_radius = 0.24
	token.height = 0.42
	token.radial_segments = 12
	_add_mesh(root, token, Vector3(0, 0.37, 0), color)
	var label := Label3D.new()
	label.text = String(kind).to_upper()
	label.position.y = 0.95
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 54
	label.pixel_size = 0.006
	label.outline_size = 8
	label.modulate = color
	root.add_child(label)
	return root


func _make_spill(position_value: Vector3) -> Node3D:
	if position_value.z > 25:
		var peel := preload("res://store/props/peel.gd").new()
		add_child(peel)
		peel.position = position_value
		return peel
	var root := Node3D.new()
	add_child(root)
	root.position = position_value
	var mesh := CylinderMesh.new()
	mesh.top_radius = Chaos.SPILL_RADIUS
	mesh.bottom_radius = Chaos.SPILL_RADIUS
	mesh.height = 0.024
	mesh.radial_segments = 12
	_add_mesh(root, mesh, Vector3(0, 0.025, 0), Color(0.18, 0.62, 0.90))
	var label := Label3D.new()
	label.text = "SLIPPERY!"
	label.position.y = 0.35
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 40
	label.pixel_size = 0.004
	label.outline_size = 6
	root.add_child(label)
	return root


func _add_mesh(root: Node3D, mesh: Mesh, position_value: Vector3, color: Color) -> void:
	var instance := MeshInstance3D.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.7
	instance.mesh = mesh
	instance.material_override = mat
	root.add_child(instance)
	instance.position = position_value
