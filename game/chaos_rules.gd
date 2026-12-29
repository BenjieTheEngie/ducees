extends RefCounted

## Provisional arcade party powers. Host owns every pickup, effect and timer.
## A spill is a temporary non-solid obstacle; it cannot permanently block an aisle.
const BANANA: StringName = &"Banana peel"
const ENERGY: StringName = &"Energy drink"
const SPILL: StringName = &"Slippery spill"
const QUACK: StringName = &"Quack blaster"
const RESPAWN_MS: int = 12000
const SPILL_LIFETIME_MS: int = 14000
const MAX_SPILLS: int = 12
const PICKUP_RADIUS: float = 0.85
const SPILL_RADIUS: float = 1.05
const QUACK_RANGE: float = 5.0
const KINDS: Array[StringName] = [ENERGY, SPILL, QUACK, ENERGY, SPILL, QUACK]
const POSITIONS: Array[Vector3] = [
	Vector3(4.0, 0, -4.7), Vector3(8.0, 0, -8.0), Vector3(-13.0, 0, -4.2),
	Vector3(10.5, 0, 3.0), Vector3(-6.5, 0, 10.6), Vector3(4.0, 0, -24.0)
]

var players: Dictionary = {}
var stations: Array[Dictionary] = []
var spills: Dictionary = {}
var _next_spill_id: int = 1


func begin(ids: Array[int]) -> void:
	players.clear()
	stations.clear()
	spills.clear()
	_next_spill_id = 1
	for id in ids:
		players[id] = {"held": &"", "boost_until": 0, "slow_until": 0, "stun_until": 0, "use_after": 0}
	for i in range(KINDS.size()):
		stations.append({"kind": KINDS[i], "position": POSITIONS[i], "ready_at": 0})


func vehicle(id: int, driving: bool) -> void:
	var state: Dictionary = players[id]
	if driving and not state.has("saved"):
		state.saved = state.held
		state.held = BANANA
	elif not driving and state.has("saved"):
		state.held = state.saved
		state.erase("saved")
		state.slow_until = 0


func remove_player(id: int) -> void:
	players.erase(id)


func tick(now: int, positions: Dictionary) -> void:
	for spill_id in spills.keys():
		if now >= int(spills[spill_id]["expires"]):
			spills.erase(spill_id)
	for id in players:
		if not positions.has(id):
			continue
		var position: Vector3 = positions[id]
		var player: Dictionary = players[id]
		if not player.has("saved") and player["held"] == &"" and now >= int(player["stun_until"]):
			for station in stations:
				if now < int(station["ready_at"]) or not _near(position, station["position"], PICKUP_RADIUS):
					continue
				player["held"] = station["kind"]
				station["ready_at"] = now + RESPAWN_MS
				break
		for spill_id in spills:
			var spill: Dictionary = spills[spill_id]
			var peel: bool = spill.position.z > 25
			if peel and not player.has("saved"):
				continue
			var hit: Dictionary = spill["hit"]
			if int(spill["owner"]) != int(id) and not hit.has(id) and _near(position, spill["position"], 1.32 if peel else SPILL_RADIUS):
				hit[id] = true
				player["slow_until"] = maxi(int(player["slow_until"]), now + 1600)


func try_use(id: int, now: int, positions: Dictionary, forward: Vector3, can_see: Callable) -> bool:
	if not players.has(id) or not positions.has(id):
		return false
	var player: Dictionary = players[id]
	var held: StringName = player["held"]
	if held == &"" or now < int(player["use_after"]) or now < int(player["stun_until"]):
		return false
	var origin: Vector3 = positions[id]
	if held == ENERGY:
		player["boost_until"] = now + 4500
	elif held == BANANA:
		if not player.has("saved") or origin.z < 29.0 or spills.size() >= MAX_SPILLS:
			return false
		var point := Vector3(origin.x,0,origin.z) - Vector3(forward.x,0,forward.z).normalized()*2.6
		spills[_next_spill_id] = {"owner":id,"position":point,"expires":now+SPILL_LIFETIME_MS,"hit":{}}
		_next_spill_id += 1
	elif held == SPILL:
		if origin.x < -19.2 or origin.x > 19.2 or origin.z < -27.0 or origin.z > 12.7:
			return false
		if spills.size() >= MAX_SPILLS:
			return false
		var point := Vector3(origin.x, 0, origin.z)
		spills[_next_spill_id] = {"owner": id, "position": point, "expires": now + SPILL_LIFETIME_MS, "hit": {}}
		_next_spill_id += 1
	elif held == QUACK:
		var flat := Vector3(forward.x, 0, forward.z).normalized()
		var nearest_id: int = 0
		var nearest_distance: float = QUACK_RANGE + 1.0
		for other in players:
			if int(other) == id or not positions.has(other):
				continue
			var offset: Vector3 = positions[other] - origin
			offset.y = 0
			var distance: float = offset.length()
			if distance <= 0.01 or distance > QUACK_RANGE or distance >= nearest_distance:
				continue
			if flat.dot(offset.normalized()) < 0.78:
				continue
			if can_see.is_valid() and not bool(can_see.call(id, int(other))):
				continue
			nearest_distance = distance
			nearest_id = int(other)
		if nearest_id != 0:
			players[nearest_id]["stun_until"] = maxi(int(players[nearest_id]["stun_until"]), now + 1250)
	else:
		return false
	player["held"] = &""
	player["use_after"] = now + 400
	return true


func motion_scale(id: int, now: int) -> float:
	if not players.has(id):
		return 1.0
	var player: Dictionary = players[id]
	if now < int(player["stun_until"]):
		return 0.0
	var value: float = 1.45 if now < int(player["boost_until"]) else 1.0
	if now < int(player["slow_until"]):
		value *= 0.40
	return value


func snapshot(now: int) -> Dictionary:
	var public_players: Dictionary = {}
	for id in players:
		var player: Dictionary = players[id]
		public_players[id] = {
			"held": player["held"],
			"boost_ms": maxi(0, int(player["boost_until"]) - now),
			"slow_ms": maxi(0, int(player["slow_until"]) - now),
			"stun_ms": maxi(0, int(player["stun_until"]) - now)
		}
	var public_stations: Array[Dictionary] = []
	for station in stations:
		public_stations.append({"kind": station["kind"], "position": station["position"], "available": now >= int(station["ready_at"])})
	var public_spills: Dictionary = {}
	for spill_id in spills:
		var spill: Dictionary = spills[spill_id]
		public_spills[spill_id] = {"position": spill["position"], "owner": spill["owner"]}
	return {"players": public_players, "stations": public_stations, "spills": public_spills}


static func _near(position: Vector3, target: Vector3, radius: float) -> bool:
	if position.y < -0.1 or position.y > 2.4:
		return false
	return Vector2(position.x - target.x, position.z - target.z).length_squared() <= radius * radius
