extends StaticBody3D

## A raised lip and striped flaps keep stock visible above the cart in first person.
const Batch = preload("res://store/props/mesh_batch.gd")
static var _lid: ArrayMesh


func _ready() -> void:
	if _lid == null:
		var b := Batch.new()
		var kraft := Color("d99c61")
		var ink := Color("18343c")
		var yellow := Color("ffc52d")
		b.box(Vector3(0,0.78,0), Vector3(0.98,0.04,0.84),Color("694931"))
		for side in [-1, 1]:
			b.box(Vector3(0.478*side,0.89,0),Vector3(0.03,0.27,0.83),kraft)
			b.box(Vector3(0,0.966,0.407*side),Vector3(1.0,0.42,0.032),kraft)
			b.box(Vector3(0,1.099,0.419*side),Vector3(1.0,0.152,0.021),yellow)
			for i in range(6):
				b.frame(Vector3(i*0.16-0.40,1.098,0.429*side),Vector3(0,0,-0.48))
				b.box(Vector3.ZERO,Vector3(0.078,0.132,0.012),ink,0.0)
			b.frame()
		for i in range(3):
			for z in [-0.17,0.17]:
				var x := (i-1)*0.29
				b.box(Vector3(x,0.953,z),Vector3(0.245,0.34,0.29),Color("268b78"),0.018)
				b.box(Vector3(x,1.134,z),Vector3(0.237,0.04,0.288),Color("fff2cc"))
		_lid = b.bake()
	var top := MeshInstance3D.new()
	top.mesh = _lid
	add_child(top)
