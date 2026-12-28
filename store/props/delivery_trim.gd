extends Node3D

const Batch = preload("res://store/props/mesh_batch.gd")
const S = preload("res://ui/shop_style.gd")
static var _paint: ArrayMesh


func _ready() -> void:
	if _paint == null:
		var b := Batch.new()
		b.box(Vector3(0, 0.45, 2.22), Vector3(2.11,0.19,0.2), S.INK, 0.04)
		b.box(Vector3(0, 0.67, 2.205), Vector3(2.036,0.27,0.051), S.SEA)
		b.box(Vector3(0, 0.67, 2.24), Vector3(0.46,0.16,0.022), S.GOLD)
		b.box(Vector3(0, 1.5, 2.21), Vector3(0.022,1.4,0.045), S.FOG)
		b.box(Vector3(0, 1.19, 2.242), Vector3(1.7,0.35,0.04), S.SEA,0.018)
		b.box(Vector3(0, 0.985, 2.24), Vector3(1.7,0.056,0.032), S.GOLD)
		for d in [-1,1]:
			b.box(Vector3(0.43*d,1.75,2.225),Vector3(0.7,0.49,0.065),S.INK,0.043)
			b.box(Vector3(0.43*d,1.75,2.26),Vector3(0.621,0.411,0.032),Color("33718a"),0.035)
			b.box(Vector3(0.43*d,1.88,2.282),Vector3(0.574,0.065,0.022),Color("6398a6"))
			b.box(Vector3(0.91*d,0.948,2.241), Vector3(0.13,0.62,0.064),S.INK)
			b.box(Vector3(0.91*d,1.058,2.281),Vector3(0.091,0.318,0.031), Color("ea3429"))
			b.box(Vector3(0.91*d,0.788,2.281),Vector3(0.091,0.116,0.031),S.GOLD)
			b.box(Vector3(0.13*d,0.868,2.225),Vector3(0.14,0.062,0.053),S.INK)
			b.box(Vector3(1.009*d,0.71,0.6),Vector3(0.038,0.31,3.21),S.SEA)
			b.box(Vector3(1.009*d,0.901,0.6),Vector3(0.038,0.065,3.21),S.GOLD)
			b.box(Vector3(0.966*d,1.5,-1.471),Vector3(0.069,0.461,0.879),S.INK)
			b.box(Vector3(1.12*d,1.39,-1.95),Vector3(0.251,0.241,0.158),S.INK,0.035)
			b.box(Vector3(0.7*d,0.891,-2.067),Vector3(0.343,0.16,0.077),S.GOLD)
			for z in [-1.4,1.4]:
				b.beam(Vector3(1.098*d,0.43,z),Vector3(1.139*d,0.43,z),0.21,S.FOG)
				b.beam(Vector3(1.148*d,0.43,z),Vector3(1.161*d,0.43,z),0.115,S.GOLD)
		_paint = b.bake()
	var trim := MeshInstance3D.new()
	trim.mesh = _paint
	add_child(trim)
	var label := Label3D.new()
	label.font = S.font(900, true)
	label.font_size = 72
	label.outline_size = 0
	label.pixel_size = 0.0035
	label.text = "DUCKEES"
	label.position = Vector3(0,1.19,2.272)
	add_child(label)
