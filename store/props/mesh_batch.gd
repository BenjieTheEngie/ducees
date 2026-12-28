extends RefCounted

## Flat-shaded, vertex-colored primitives. Bake each moving part into one
## mesh so that a costume with dozens of details has only a few draw calls.
var _verts := PackedVector3Array()
var _colors := PackedColorArray()
var _normals := PackedVector3Array()
var _indices := PackedInt32Array()
var _transform := Transform3D.IDENTITY
static var _material: StandardMaterial3D


func frame(origin := Vector3.ZERO, angles := Vector3.ZERO) -> void:
	_transform = Transform3D(Basis.from_euler(angles), origin)


func face(points: PackedVector3Array, color: Color) -> void:
	var n := (points[2] - points[0]).cross(points[1] - points[0]).normalized()
	var start := _verts.size()
	for p in points:
		_verts.append(_transform * p)
		_colors.append(color)
		_normals.append(_transform.basis * n)
	for index in range(2, points.size()):
		_indices.append(start)
		_indices.append(start + index - 1)
		_indices.append(start + index)


func _join(low: PackedVector3Array, high: PackedVector3Array, color: Color) -> void:
	for i in range(low.size()):
		var j := (i + 1) % low.size()
		face([low[i], low[j], high[j], high[i]], color)


func _box_ring(p: Vector3, width: float, depth: float, r: float) -> PackedVector3Array:
	var verts := PackedVector3Array()
	for x in [1, -1]:
		for z in [x, -x]:
			if x == z:
				verts.append(p + Vector3(x * width, 0, z * (depth - r)))
				verts.append(p + Vector3(x * (width - r), 0, z * depth))
			else:
				verts.append(p + Vector3(-x * (width - r), 0, -z * depth))
				verts.append(p + Vector3(-x * width, 0, -z * (depth - r)))
	return verts


func box(p: Vector3, size: Vector3, c: Color, bevel: float = 0.008, top_scale: float = 1.0) -> void:
	var h := size * 0.5
	var b := minf(bevel, minf(h.x, minf(h.y, h.z)) * 0.75)
	var low := _box_ring(p - Vector3.UP * h.y, h.x - b * 0.6, h.z - b * 0.6, b * 0.5)
	var mid := _box_ring(p - Vector3.UP * (h.y - b), h.x, h.z, b)
	var upper := _box_ring(p + Vector3.UP * (h.y - b), h.x * top_scale, h.z * top_scale, b)
	var high := _box_ring(p + Vector3.UP * h.y, h.x * top_scale - b * 0.6, h.z * top_scale - b * 0.6, b * 0.5)
	_join(low, mid, c)
	_join(mid, upper, c)
	_join(upper, high, c)
	face(high, c)
	low.reverse()
	face(low, c)


func _ring(p: Vector3, x: float, z: float, segments: int) -> PackedVector3Array:
	var result := PackedVector3Array()
	for i in range(segments):
		var a := TAU * i / segments
		result.append(p + Vector3(cos(a) * x, 0, sin(a) * z))
	return result


func drum(p: Vector3, radius: float, height: float, color: Color, top: float = -1.0, depth: float = 1.0, segments: int = 12) -> void:
	var high_radius: float = top if top > 0 else radius
	var low := _ring(p - Vector3.UP * height * 0.5, radius, radius * depth, segments)
	var high := _ring(p + Vector3.UP * height * 0.5, high_radius, high_radius * depth, segments)
	_join(low, high, color)
	face(high, color)
	low.reverse()
	face(low, color)


func ball(p: Vector3, radii: Vector3, color: Color, sides: int = 12, rings: int = 7) -> void:
	var last := PackedVector3Array()
	for i in range(rings + 1):
		var lat := lerpf(-1.50, 1.50, float(i) / rings)
		var ring := _ring(p + Vector3.UP * sin(lat) * radii.y, cos(lat) * radii.x, cos(lat) * radii.z, sides)
		if i == 0:
			var bottom := ring.duplicate()
			bottom.reverse()
			face(bottom, color)
		else:
			_join(last, ring, color)
		last = ring
	face(last, color)


func beam(a: Vector3, b: Vector3, radius: float, color: Color, tip_radius := -1.0, sides := 8) -> void:
	var old := _transform
	_transform = old * Transform3D(Basis(Quaternion(Vector3.UP, (b - a).normalized())), (a + b) / 2.0)
	drum(Vector3.ZERO, radius, a.distance_to(b), color, tip_radius, 1.0, sides)
	_transform = old


func bake() -> ArrayMesh:
	var mesh := ArrayMesh.new()
	if _verts.is_empty():
		return mesh
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _verts
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_INDEX] = _indices
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	if _material == null:
		_material = StandardMaterial3D.new()
		_material.vertex_color_use_as_albedo = true
		_material.vertex_color_is_srgb = true
		_material.roughness = 0.84
	mesh.surface_set_material(0, _material)
	return mesh
