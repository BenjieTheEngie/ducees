extends RefCounted

## Shared scene setup. The party host moves the crew and sends their poses.
const Worker = preload("res://store/props/HumanShopper.tscn")
const MeshBatch = preload("res://store/props/mesh_batch.gd")
const NAMES: Array[String] = ["CrossAisleShopper", "BakeryShopper", "EntranceShopper",
	"DryGoods", "Pantry", "Flour", "Snacks", "Produce", "Bread"]
# Workers cut diagonally between shelf faces in the gaps between cartons.
# Endpoints sit away from the middle of the route so a waiting worker can be passed.
const PATHS := [
	[Vector3(-9.48,0,-18.60), Vector3(-7.84,0,-14.62), 1.63, 0.42],
	[Vector3(-3.73,0,-14.62), Vector3(-5.36,0,-18.82), 1.91, 0.68],
	[Vector3(-5.40,0,0.90), Vector3(-3.73,0,3.42), 1.57, 0.55],
	[Vector3(0.36,0,3.45), Vector3(-1.27,0,0.93), 1.74, 0.38],
	[Vector3(-14.73,0,-1.92), Vector3(-11.95,0,0.65), 1.80, 0.50],
	[Vector3(2.92,0,-14.86), Vector3(5.42,0,-17.1), 1.96, 0.63]
]


static func install(group: Node3D) -> void:
	var parcel := _parcel()
	for i in range(PATHS.size()):
		var row: Array = PATHS[i]
		var npc = Worker.instantiate()
		npc.name = NAMES[i+3]
		npc.waypoints = PackedVector3Array([row[0],row[1]])
		npc.walking_speed = row[2]
		npc.waypoint_wait = row[3]
		npc.vest_color = Color("f37b29") if i%2 == 0 else Color("009785")
		npc.add_to_group("restock_crew")
		var loadout := MeshInstance3D.new()
		loadout.mesh = parcel
		loadout.name = "Stock"
		npc.get_node("Visual").add_child(loadout)
		group.add_child(npc)
		npc.reset_route()


static func _parcel() -> ArrayMesh:
	var b := MeshBatch.new()
	# High-visibility bands and a sealed case with a label and barcode.
	for side in [-1, 1]:
		b.box(Vector3(side*0.182, -0.126, 0), Vector3(0.057,0.63,0.39),Color("ffdd65"))
	b.box(Vector3(0,-0.20,0), Vector3(0.601,0.07,0.401), Color("fff4ca"))
	b.box(Vector3(0,-0.13,-0.434),Vector3(0.62,0.43,0.45),Color("cd884d"),0.018)
	b.box(Vector3(0,-0.13,-0.434),Vector3(0.082,0.434,0.455),Color("edc488"))
	b.box(Vector3(-0.166,-0.12,-0.662),Vector3(0.19,0.13,0.01),Color("fff6da"))
	for i in range(7):
		b.box(Vector3(-0.23 + 0.021*i,-0.12,-0.67), Vector3(0.006 + (i%2)*0.006,0.067,0.006),Color("243740"))
	return b.bake()
