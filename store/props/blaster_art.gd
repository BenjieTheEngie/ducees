extends RefCounted

const Closet = preload("res://game/wardrobe.gd")
const Batch = preload("res://store/props/mesh_batch.gd")
const INK := Color("182235")
const WHITE := Color("fff9da")
static var _cache := {}


static func mesh_for(id: String) -> ArrayMesh:
	if _cache.has(id):
		return _cache[id]
	var row: Array = Closet.SKINS.get(id, Closet.SKINS.pond)
	var shell := Color(row[3])
	var band := Color(row[4])
	var duck := Color(row[5])
	var b := Batch.new()
	# Raised cap, pressure chamber, striped bill and ribbed grip.
	b.frame(Vector3(0,-0.123,0.104),Vector3(-0.24,0,0))
	b.box(Vector3.ZERO,Vector3(0.091,0.205,0.105),INK,0.021)
	for i in range(4):
		b.box(Vector3(0,-0.077+i*0.034,0),Vector3(0.099,0.016,0.115),band,0.008)
	b.frame()
	b.beam(Vector3(0,-0.055,-0.085),Vector3(0,-0.145,-0.015),0.016,shell)
	b.beam(Vector3(0,-0.145,-0.015),Vector3(0,-0.145,0.097),0.016,shell)
	b.beam(Vector3(0,-0.063,0.021),Vector3(0,-0.108,0.034),0.014,band)
	b.box(Vector3(0,0,0.04),Vector3(0.178,0.157,0.339),shell,0.045)
	b.beam(Vector3(0,0.01,0.148),Vector3(0,0.01,0.222),0.094,band,0.078,16)
	b.beam(Vector3(0,0.01,0.222),Vector3(0,0.01,0.226),0.055,INK)
	b.beam(Vector3(0,0.01,0.226),Vector3(0,0.01,0.23),0.033,duck)
	b.beam(Vector3(0,0,-0.077),Vector3(0,0,-0.254),0.072,INK)
	for i in range(3):
		var z := -0.107-i*0.042
		b.beam(Vector3(0,0,z),Vector3(0,0,z-0.025),0.091-i*0.005,band if i!=1 else WHITE, -1,16)
	b.beam(Vector3(0,0,-0.23),Vector3(0,0,-0.293),0.084,shell,0.108,16)
	b.beam(Vector3(0,0,-0.293),Vector3(0,0,-0.317),0.11,band,-1,16)
	b.beam(Vector3(0,0,-0.317),Vector3(0,0,-0.32),0.075,INK,-1,16)
	b.beam(Vector3(0,0,-0.32),Vector3(0,0,-0.322),0.046,duck)
	b.ball(Vector3(0,0.086,0.038),Vector3(0.088,0.063,0.113),duck)
	b.ball(Vector3(0,0.146,-0.026),Vector3(0.074,0.073,0.075),duck)
	b.ball(Vector3(0,0.134,-0.106),Vector3(0.055,0.018,0.052),Color("ff792b"))
	b.ball(Vector3(0,0.115,0.127),Vector3(0.046,0.033,0.058),duck)
	for side in [-1,1]:
		b.ball(Vector3(0.06*side,0.163,-0.063),Vector3.ONE*0.014,INK)
		b.ball(Vector3(0.071*side,0.168,-0.065),Vector3.ONE*0.005,WHITE)
		b.ball(Vector3(0.08*side,0.092,0.059),Vector3(0.02,0.033,0.067),duck.darkened(0.14))
		b.box(Vector3(0.09*side,0,0.026),Vector3(0.008,0.075,0.186),INK)
		for i in range(4):
			b.box(Vector3(0.096*side,0,0.084-0.038*i),Vector3(0.008,0.044,0.025),duck if i!=3 else band)
	_cache[id] = b.bake()
	return _cache[id]
