extends RefCounted

## Original shop-floor millinery. Local Y = 0 is the hairline, -Z is front.
const Batch = preload("res://store/props/mesh_batch.gd")
const INK := Color("172433")
const IVORY := Color("fff4d4")
const DUCK := Color("ffd144")
const BILL := Color("f67924")
const RED := Color("e33639")
const JADE := Color("07877d")
const COCOA := Color("6a3424")
const SKY := Color("62ced6")
const BRASS := Color("d18a26")
const CREAM := Color("ffe6a8")
static var _cache := {}


static func mesh_for(id: String) -> ArrayMesh:
	if _cache.has(id):
		return _cache[id]
	var b := Batch.new()
	match id:
		"bill": _cap(b)
		"duck": _duck(b)
		"boat": _boat(b)
		"coffee": _coffee(b)
		"western": _western(b)
		"bread": _bread(b)
		"burger": _burger(b)
		"beacon": _beacon(b)
		"lobster": _lobster(b)
		"sundae": _sundae(b)
		"pot": _pot(b)
		"melon": _melon(b)
		"royal": _royal(b)
		"traffic": _traffic(b)
		"winter": _winter(b)
		_: return null
	_cache[id] = b.bake()
	return _cache[id]


static func orbit(id: String) -> ArrayMesh:
	if id != "beacon" and id != "royal":
		return null
	if _cache.has(id + "_fx"):
		return _cache[id + "_fx"]
	var b := Batch.new()
	for i in range(2 if id == "beacon" else 3):
		var a := PI * i if id == "beacon" else TAU * i / 3.0
		var pos := Vector3(cos(a) * 0.365, 0.34 + 0.07 * i, sin(a) * 0.365)
		b.frame(pos, Vector3(0, -a, 0.16))
		if id == "beacon":
			for d in [-1, 1]:
				b.beam(Vector3.ZERO, Vector3(0.054 * d, 0.039, 0), 0.015, IVORY, 0.011)
				b.beam(Vector3(0.054 * d, 0.039, 0), Vector3(0.105 * d, 0.026, 0), 0.012, INK, 0.004)
			b.ball(Vector3.ZERO, Vector3(0.025, 0.023, 0.052), IVORY, 8, 4)
			b.beam(Vector3(0, 0, -0.04), Vector3(0, 0, -0.078), 0.011, BILL, 0.002)
		else:
			b.box(Vector3.ZERO, Vector3(0.097, 0.13, 0.02), DUCK)
			b.box(Vector3(0, 0.038, 0), Vector3(0.1, 0.024, 0.022), RED)
			b.box(Vector3(0, -0.012, 0), Vector3(0.066, 0.016, 0.023), COCOA)
			b.box(Vector3(0, -0.034, 0), Vector3(0.046, 0.01, 0.023), COCOA)
	_cache[id + "_fx"] = b.bake()
	return _cache[id + "_fx"]


static func _cap(b: Batch) -> void:
	b.ball(Vector3(0, 0.025, 0), Vector3(0.278, 0.178, 0.258), JADE, 16)
	b.drum(Vector3(0, -0.014, 0), 0.277, 0.047, Color("075252"), 0.276, 0.94, 16)
	b.ball(Vector3(0, -0.04, -0.24), Vector3(0.251, 0.031, 0.186), DUCK, 16)
	b.ball(Vector3(0, 0.2, 0), Vector3(0.042, 0.02, 0.042), DUCK)
	b.ball(Vector3(0, 0.078, -0.241), Vector3(0.067, 0.058, 0.023), IVORY)
	b.ball(Vector3(0.015, 0.088, -0.266), Vector3(0.012, 0.012, 0.008), INK)
	b.box(Vector3(-0.048, 0.063, -0.261), Vector3(0.077, 0.024, 0.035), BILL)


static func _duck(b: Batch) -> void:
	b.drum(Vector3.ZERO, 0.257, 0.065, BILL, 0.274, 0.92)
	b.ball(Vector3(0, 0.109, 0.028), Vector3(0.303, 0.176, 0.307), DUCK, 16)
	b.ball(Vector3(0, 0.272, -0.112), Vector3(0.199, 0.19, 0.192), DUCK, 16)
	for d in [-1, 1]:
		b.ball(Vector3(0.253 * d, 0.124, 0.04), Vector3(0.076, 0.105, 0.154), Color("ffb82d"))
		b.ball(Vector3(0.087 * d, 0.302, -0.276), Vector3.ONE * 0.025, INK)
		b.ball(Vector3(0.087 * d + 0.006, 0.312, -0.295), Vector3.ONE * 0.0085, Color.WHITE, 8, 4)
	b.ball(Vector3(0, 0.24, -0.316), Vector3(0.127, 0.034, 0.106), BILL)
	b.ball(Vector3(0, 0.214, -0.307), Vector3(0.107, 0.021, 0.086), Color("d85519"))
	b.beam(Vector3(0, 0.15, 0.21), Vector3(0, 0.286, 0.356), 0.103, DUCK, 0.027)
	b.beam(Vector3(0, 0.44, -0.12), Vector3(0.047, 0.511, -0.08), 0.036, Color("ffb82d"), 0.01)


static func _boat(b: Batch) -> void:
	b.box(Vector3(0, 0.045, 0), Vector3(0.524, 0.17, 0.484), IVORY, 0.038, 1.045)
	b.box(Vector3(0, 0.001, 0), Vector3(0.536, 0.033, 0.49), RED)
	b.box(Vector3(0, 0.049, 0), Vector3(0.54, 0.014, 0.505), JADE)
	for d in [-1, 1]:
		b.frame(Vector3(0, 0.159, d * 0.089), Vector3(-d * 0.65, 0, 0))
		b.box(Vector3.ZERO, Vector3(0.495, 0.159, 0.172), IVORY)
	b.frame()
	b.box(Vector3(0, 0.218, 0), Vector3(0.507, 0.024, 0.027), RED)


static func _coffee(b: Batch) -> void:
	b.drum(Vector3(0, 0.02, 0), 0.279, 0.087, INK, 0.26)
	b.drum(Vector3(0, 0.232, 0), 0.183, 0.406, IVORY, 0.237)
	b.drum(Vector3(0, 0.22, 0), 0.21, 0.19, Color("bb7545"), 0.233)
	b.ball(Vector3(0, 0.217, -0.223), Vector3(0.072, 0.081, 0.022), COCOA)
	b.beam(Vector3(-0.022, 0.162, -0.247), Vector3(0.024, 0.272, -0.247), 0.009, CREAM)
	b.drum(Vector3(0, 0.445, 0), 0.263, 0.049, JADE)
	b.drum(Vector3(0, 0.483, 0), 0.232, 0.059, Color("06615c"), 0.221)
	for i in range(4):
		b.beam(Vector3(0.033 * i, 0.495 + 0.045 * i, 0), Vector3(0.033 * (i + 1), 0.495 + 0.045 * (i + 1), 0), 0.021, RED if i % 2 else IVORY)


static func _western(b: Batch) -> void:
	b.drum(Vector3(0, 0.021, 0), 0.455, 0.049, Color("ac5526"), 0.46, 0.84, 16)
	for d in [-1, 1]:
		b.frame(Vector3(0.398 * d, 0.066, 0), Vector3(0, 0, 0.36 * d))
		b.ball(Vector3.ZERO, Vector3(0.12, 0.041, 0.24), Color("bc682f"))
	b.frame()
	b.drum(Vector3(0, 0.15, 0), 0.282, 0.237, Color("d18740"), 0.226, 0.94)
	for d in [-1, 1]:
		b.ball(Vector3(0.102 * d, 0.254, 0), Vector3(0.125, 0.069, 0.199), Color("d18740"))
	b.drum(Vector3(0, 0.094, 0), 0.28, 0.073, COCOA, 0.266, 0.94)
	b.box(Vector3(0, 0.094, -0.263), Vector3(0.135, 0.087, 0.026), DUCK)
	b.box(Vector3(0, 0.094, -0.28), Vector3(0.085, 0.048, 0.018), JADE)


static func _bread(b: Batch) -> void:
	for i in range(4):
		b.drum(Vector3(0, 0.041 * i, 0), 0.259 + 0.012 * i, 0.045, Color("b76e31") if i % 2 else Color("d99546"), -1, 0.91)
	for i in range(12):
		var a := TAU * i / 12
		b.beam(Vector3(cos(a) * 0.257, -0.015, sin(a) * 0.233), Vector3(cos(a) * 0.293, 0.145, sin(a) * 0.266), 0.014, CREAM)
	for i in [-1, 0, 1]:
		b.frame(Vector3(i * 0.142, 0.267 if i != 0 else 0.322, 0.032 if i else -0.077), Vector3(0.08, 0, -i * 0.36))
		b.ball(Vector3.ZERO, Vector3(0.109, 0.293, 0.106), Color("ed9e3e"))
		for j in range(3):
			b.beam(Vector3(-0.052, j * 0.074 - 0.024, -0.094), Vector3(0.05, j * 0.074 + 0.009, -0.091), 0.016, CREAM)
	b.frame()


static func _burger(b: Batch) -> void:
	var bun := Color("dc8534")
	b.drum(Vector3(0, 0.0, 0), 0.253, 0.084, bun, 0.297)
	for i in range(2):
		var h := 0.068 + i * 0.119
		b.drum(Vector3(0, h, 0), 0.304, 0.068, COCOA, 0.307)
		b.frame(Vector3(0, h + 0.043, 0), Vector3(0, 0.49 + 0.6 * i, 0))
		b.box(Vector3.ZERO, Vector3(0.502, 0.027, 0.509), DUCK)
		b.frame()
		b.drum(Vector3(0, h + 0.07, 0), 0.296, 0.039, RED)
	for i in range(9):
		var a := i * TAU / 9
		b.ball(Vector3(0.24 * cos(a), 0.278, 0.24 * sin(a)), Vector3(0.095, 0.034, 0.115), Color("83b73c"), 8, 4)
	b.ball(Vector3(0, 0.338, 0), Vector3(0.314, 0.126, 0.303), bun, 16, 8)
	for i in range(12):
		var a := i * 2.4
		var r := 0.067 + 0.066 * (i % 3)
		b.ball(Vector3(cos(a) * r, 0.461 - 1.18 * r * r, sin(a) * r), Vector3(0.022, 0.009, 0.01), IVORY, 6, 4)


static func _beacon(b: Batch) -> void:
	b.drum(Vector3(0, 0.025, 0), 0.269, 0.122, Color("254565"), 0.248)
	b.drum(Vector3(0, 0.078, 0), 0.269, 0.04, SKY)
	for i in range(4):
		b.drum(Vector3(0, 0.144 + 0.083 * i, 0), 0.161 - i * 0.012, 0.084, IVORY if i % 2 else RED, 0.149 - i * 0.012)
	b.drum(Vector3(0, 0.443, 0), 0.172, 0.043, INK)
	b.drum(Vector3(0, 0.514, 0), 0.108, 0.103, DUCK, -1, 1, 8)
	for d in [-1, 1]:
		b.box(Vector3(0.093 * d, 0.512, -0.05), Vector3(0.019, 0.115, 0.019), INK)
	b.drum(Vector3(0, 0.613, 0), 0.162, 0.103, RED, 0.019)
	b.ball(Vector3(0, 0.673, 0), Vector3.ONE * 0.029, BRASS)


static func _lobster(b: Batch) -> void:
	var shell := Color("ee4530")
	b.ball(Vector3(0, 0.058, 0), Vector3(0.282, 0.177, 0.28), shell)
	for i in range(3):
		b.ball(Vector3(0, 0.128 + 0.045 * i, 0.146 + 0.077 * i), Vector3(0.185 - i * 0.037, 0.102, 0.095), Color("b92e27"))
	for d in [-1, 1]:
		b.ball(Vector3(0.099 * d, 0.18, -0.2), Vector3.ONE * 0.071, IVORY)
		b.ball(Vector3(0.102 * d, 0.18, -0.26), Vector3.ONE * 0.034, INK)
		b.beam(Vector3(0.197 * d, 0.047, 0), Vector3(0.322 * d, 0.22, -0.02), 0.049, Color("b92e27"))
		b.frame(Vector3(0.338 * d, 0.25, -0.028), Vector3(0, 0, -d * 0.28))
		b.ball(Vector3.ZERO, Vector3(0.094, 0.124, 0.107), shell)
		b.beam(Vector3(d * 0.043, 0.061, 0), Vector3(d * 0.064, 0.219, -0.006), 0.062, shell, 0.016)
		b.beam(Vector3(d * -0.048, 0.04, 0), Vector3(d * -0.078, 0.161, -0.008), 0.052, shell, 0.01)
		b.frame()
		b.beam(Vector3(d * 0.028, 0.14, -0.237), Vector3(d * 0.184, 0.355, -0.333), 0.011, Color("cd242a"), 0.008)


static func _sundae(b: Batch) -> void:
	b.drum(Vector3(0, 0.036, 0), 0.243, 0.141, Color("bf7334"), 0.295)
	b.drum(Vector3(0, 0.088, 0), 0.301, 0.045, CREAM)
	for d in [-1, 1]:
		b.ball(Vector3(0.122 * d, 0.184, 0), Vector3(0.18, 0.178, 0.217), Color("fb8e9b") if d == 1 else Color("73dabb"))
	b.ball(Vector3(0, 0.359, 0), Vector3.ONE * 0.19, IVORY)
	b.ball(Vector3(0, 0.478, 0), Vector3(0.153, 0.079, 0.15), COCOA)
	b.ball(Vector3(0, 0.583, 0), Vector3.ONE * 0.067, RED)
	b.beam(Vector3(0, 0.618, 0), Vector3(-0.043, 0.704, 0), 0.013, JADE)


static func _pot(b: Batch) -> void:
	var steel := Color("9caebc")
	b.drum(Vector3(0, 0.095, 0), 0.272, 0.233, steel, 0.29, 1.0, 16)
	b.drum(Vector3(0, 0.201, 0), 0.31, 0.04, INK, 0.304)
	b.drum(Vector3(0, 0.249, 0), 0.307, 0.062, Color("ccdae3"), 0.173)
	b.drum(Vector3(0, 0.306, 0), 0.05, 0.082, INK, 0.077)
	for d in [-1, 1]:
		b.box(Vector3(0.337 * d, 0.13, 0), Vector3(0.177, 0.064, 0.119), INK, 0.021)
		b.ball(Vector3(0.185 * d, 0.09, -0.213), Vector3.ONE * 0.024, IVORY)


static func _melon(b: Batch) -> void:
	b.ball(Vector3(0, 0.049, 0), Vector3(0.293, 0.218, 0.271), Color("80bf46"), 16)
	for i in range(8):
		var a := TAU * i / 8
		b.frame(Vector3.ZERO, Vector3(0, a, 0))
		b.beam(Vector3(0, 0.05, -0.279), Vector3(0, 0.187, -0.215), 0.024, Color("27804f"))
		b.beam(Vector3(0, 0.187, -0.215), Vector3(0, 0.27, -0.048), 0.024, Color("27804f"), 0.012)
	b.frame()
	b.drum(Vector3(0, 0.014, 0), 0.3, 0.052, Color("e6f3bd"), -1, 0.96, 16)
	b.drum(Vector3(0, -0.022, 0), 0.297, 0.054, Color("f74c61"), -1, 0.96, 16)
	for i in range(11):
		var a := TAU * i / 11
		b.ball(Vector3(cos(a) * 0.296, -0.02, sin(a) * 0.285), Vector3(0.011, 0.017, 0.012), INK, 6, 4)


static func _royal(b: Batch) -> void:
	b.ball(Vector3(0, 0.09, 0), Vector3(0.246, 0.206, 0.24), Color("902354"))
	b.drum(Vector3(0, 0.06, 0), 0.255, 0.174, BRASS, 0.283)
	b.drum(Vector3(0, 0.016, 0), 0.28, 0.049, DUCK)
	for i in range(8):
		var a := TAU * i / 8
		b.frame(Vector3.ZERO, Vector3(0, a, 0))
		b.beam(Vector3(0, 0.13, -0.248), Vector3(0, 0.33, -0.298), 0.096, DUCK, 0.012, 4)
		b.ball(Vector3(0, 0.335, -0.298), Vector3.ONE * 0.032, IVORY, 8, 5)
		b.ball(Vector3(0, 0.093, -0.27), Vector3(0.043, 0.041, 0.026), SKY if i % 2 else RED, 8, 5)
	b.frame()


static func _traffic(b: Batch) -> void:
	b.box(Vector3(0, 0.002, 0), Vector3(0.587, 0.067, 0.572), INK, 0.023)
	for i in range(5):
		b.drum(Vector3(0, 0.092 + 0.113 * i, 0), 0.224 - 0.037 * i, 0.114, Color("ff601f") if i % 2 == 0 else IVORY, 0.187 - 0.037 * i)


static func _winter(b: Batch) -> void:
	b.ball(Vector3(0, 0.064, 0), Vector3(0.274, 0.215, 0.247), Color("da394d"))
	b.drum(Vector3(0, 0.027, 0), 0.293, 0.124, Color("204366"), 0.284, 0.91, 16)
	for i in range(24):
		var a := i * TAU / 24
		b.beam(Vector3(cos(a) * 0.293, -0.027, sin(a) * 0.265), Vector3(cos(a) * 0.285, 0.08, sin(a) * 0.259), 0.011, Color("31597a"))
	b.drum(Vector3(0, 0.137, 0), 0.269, 0.041, IVORY, 0.251, 0.92, 16)
	b.ball(Vector3(0, 0.309, 0), Vector3.ONE * 0.091, IVORY)
