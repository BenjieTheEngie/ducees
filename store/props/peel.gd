extends MeshInstance3D
const Batch = preload("res://store/props/mesh_batch.gd")
static var model: ArrayMesh

func _ready() -> void:
	if model == null:
		var b := Batch.new()
		var gold := Color("ffbd00")
		b.drum(Vector3.UP*0.06,0.83,0.024,Color("26323b"))
		for i in range(4):
			b.frame(Vector3.ZERO,Vector3(0,i*PI/2,0))
			b.beam(Vector3(0,0.36,0),Vector3(0,0.16,0.43),0.19,gold,0.16)
			b.beam(Vector3(0,0.16,0.43),Vector3(0,0.12,0.86),0.16,Color("ffee75"),0.04)
		b.beam(Vector3(0,0.24,0),Vector3(0.09,0.7,0),0.19,gold,0.09)
		b.ball(Vector3(0.09,0.7,0),Vector3.ONE*0.095,Color("71341b"))
		model = b.bake()
	mesh = model
