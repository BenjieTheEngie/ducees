extends RefCounted

## Versioned, bounded wire format for frequent unreliable state updates.
## All gameplay values still come from the host. Static names/positions are
## implied by the shared game version, not serialized on every update.
const Catalog = preload("res://game/product_catalog.gd")
const Chaos = preload("res://game/chaos_rules.gd")
const Sprint = preload("res://game/sprint.gd")
const Variation = preload("res://store/store_variation.gd")
const Crew = preload("res://store/stock_crew.gd")
const VERSION: int = 3
const MAX_PLAYERS: int = 4
const MAX_ITEMS: int = 8
const NPC_NAMES: Array[String] = Crew.NAMES
const POWERS: Array[StringName] = [&"", Chaos.ENERGY, Chaos.SPILL, Chaos.QUACK, Chaos.BANANA]
const HEADER_BYTES: int = 17 + Variation.CARTON_COUNT
const PLAYER_BYTES: int = 60
const NPC_BYTES: int = 16
const NPC_COUNT: int = 9
const SPILL_BYTES: int = 20
const MAX_PACKET_BYTES: int = HEADER_BYTES + MAX_PLAYERS * PLAYER_BYTES + NPC_COUNT * NPC_BYTES + Chaos.MAX_SPILLS * SPILL_BYTES


static func encode(state: Dictionary) -> PackedByteArray:
	var players: Dictionary = state["players"]
	var chaos: Dictionary = state["chaos"]
	var spills: Dictionary = chaos["spills"]
	if players.size() > MAX_PLAYERS or spills.size() > Chaos.MAX_SPILLS:
		return PackedByteArray()
	if state["layout_signature"]["cartons"].size() != Variation.CARTON_COUNT or state["layout_signature"]["aisles"].size() != 8 or state["npc_poses"].size() != NPC_COUNT:
		return PackedByteArray()
	var catalog: Array[StringName] = Catalog.product_ids()
	var stream := StreamPeerBuffer.new()
	stream.put_u8(VERSION)
	stream.put_u8(int(state["active"]))
	stream.put_u32(int(state["remaining_ms"]))
	stream.put_u8(players.size())
	stream.put_u8(spills.size())
	var station_mask: int = 0
	for i in range(Chaos.KINDS.size()):
		if chaos["stations"][i]["available"]:
			station_mask |= 1 << i
	stream.put_u8(station_mask)
	for value in state["layout_signature"]["aisles"]:
		stream.put_u8(int(value))
	for value in state["layout_signature"]["cartons"]:
		stream.put_u8(int(value))
	for id in players:
		var player: Dictionary = players[id]
		var pose: Dictionary = state["poses"][id]
		var effects: Dictionary = chaos["players"][id]
		stream.put_u32(int(id))
		stream.put_u8(int(player["phase"]))
		stream.put_u32(int(player["earnings"]))
		stream.put_u16(int(player["completed_orders"]))
		stream.put_u16(int(player["delivered_items"]))
		if not _write_items(stream, player["required"], catalog) or not _write_items(stream, player["collected"], catalog):
			return PackedByteArray()
		_write_vector(stream, pose["position"])
		stream.put_float(float(pose["yaw"]))
		stream.put_float(float(pose["pitch"]))
		var sprint := int(pose["sprint"])
		if not Sprint.valid(sprint):
			return PackedByteArray()
		stream.put_u16(sprint)
		stream.put_u8(POWERS.find(StringName(effects["held"])))
		for key in ["boost_ms", "slow_ms", "stun_ms"]:
			stream.put_u16(int(effects[key]))
	for name in NPC_NAMES:
		var pose: Dictionary = state["npc_poses"][name]
		_write_vector(stream, pose["position"])
		stream.put_float(float(pose["yaw"]))
	for id in spills:
		stream.put_u32(int(id))
		_write_vector(stream, spills[id]["position"])
		stream.put_u32(int(spills[id]["owner"]))
	return stream.data_array


static func decode(packet: PackedByteArray) -> Dictionary:
	if packet.size() < HEADER_BYTES or packet.size() > MAX_PACKET_BYTES:
		return {}
	var stream := StreamPeerBuffer.new()
	stream.data_array = packet
	if stream.get_u8() != VERSION:
		return {}
	var active: int = stream.get_u8()
	var remaining: int = stream.get_u32()
	var player_count: int = stream.get_u8()
	var spill_count: int = stream.get_u8()
	var station_mask: int = stream.get_u8()
	var expected: int = HEADER_BYTES + player_count * PLAYER_BYTES + NPC_COUNT * NPC_BYTES + spill_count * SPILL_BYTES
	if active > 1 or remaining > 300000 or player_count > MAX_PLAYERS or spill_count > Chaos.MAX_SPILLS or packet.size() != expected or station_mask >= (1 << Chaos.KINDS.size()):
		return {}
	var aisles: Array[int] = []
	var cartons: Array[int] = []
	for i in range(8):
		var aisle: int = stream.get_u8()
		if aisle >= 8 or aisles.has(aisle):
			return {}
		aisles.append(aisle)
	for i in range(Variation.CARTON_COUNT):
		var carton: int = stream.get_u8()
		if carton >= Variation.CANDIDATES or cartons.has(carton):
			return {}
		cartons.append(carton)
	var catalog: Array[StringName] = Catalog.product_ids()
	var players: Dictionary = {}
	var poses: Dictionary = {}
	var effects: Dictionary = {}
	for i in range(player_count):
		var id: int = stream.get_u32()
		var phase: int = stream.get_u8()
		var earnings: int = stream.get_u32()
		var orders: int = stream.get_u16()
		var delivered: int = stream.get_u16()
		var required: Variant = _read_items(stream, catalog)
		var collected: Variant = _read_items(stream, catalog)
		var position: Vector3 = _read_vector(stream)
		var yaw: float = stream.get_float()
		var pitch: float = stream.get_float()
		var sprint := stream.get_u16()
		if not Sprint.valid(sprint):
			return {}
		var held: int = stream.get_u8()
		var boost: int = stream.get_u16()
		var slow: int = stream.get_u16()
		var stun: int = stream.get_u16()
		if id == 0 or players.has(id) or phase > 3 or required == null or collected == null or not position.is_finite() or not is_finite(yaw) or not is_finite(pitch) or held >= POWERS.size():
			return {}
		for item in collected:
			if not required.has(item):
				return {}
		players[id] = {"phase": phase, "earnings": earnings, "completed_orders": orders, "delivered_items": delivered, "required": required, "collected": collected}
		poses[id] = {"position": position, "yaw": yaw, "pitch": pitch, "sprint": sprint}
		effects[id] = {"held": POWERS[held], "boost_ms": boost, "slow_ms": slow, "stun_ms": stun}
	var npc_poses: Dictionary = {}
	for name in NPC_NAMES:
		var position: Vector3 = _read_vector(stream)
		var yaw: float = stream.get_float()
		if not position.is_finite() or not is_finite(yaw):
			return {}
		npc_poses[name] = {"position": position, "yaw": yaw}
	var spills: Dictionary = {}
	for i in range(spill_count):
		var id: int = stream.get_u32()
		var position: Vector3 = _read_vector(stream)
		var owner: int = stream.get_u32()
		if id == 0 or spills.has(id) or not position.is_finite() or owner == 0:
			return {}
		spills[id] = {"position": position, "owner": owner}
	var stations: Array[Dictionary] = []
	for i in range(Chaos.KINDS.size()):
		stations.append({"kind": Chaos.KINDS[i], "position": Chaos.POSITIONS[i], "available": bool(station_mask & (1 << i))})
	return {"active": bool(active), "remaining_ms": remaining, "players": players, "poses": poses, "layout_signature": {"aisles": aisles, "cartons": cartons}, "chaos": {"players": effects, "stations": stations, "spills": spills}, "npc_poses": npc_poses}


static func _write_items(stream: StreamPeerBuffer, items: Array, catalog: Array[StringName]) -> bool:
	if items.size() > MAX_ITEMS:
		return false
	stream.put_u8(items.size())
	for i in range(MAX_ITEMS):
		var id: int = catalog.find(StringName(items[i])) if i < items.size() else 255
		if id < 0:
			return false
		stream.put_u8(id)
	return true


static func _read_items(stream: StreamPeerBuffer, catalog: Array[StringName]) -> Variant:
	var count: int = stream.get_u8()
	if count > MAX_ITEMS:
		return null
	var items: Array[StringName] = []
	for i in range(MAX_ITEMS):
		var id: int = stream.get_u8()
		if i >= count:
			if id != 255:
				return null
		elif id >= catalog.size() or items.has(catalog[id]):
			return null
		else:
			items.append(catalog[id])
	return items


static func _write_vector(stream: StreamPeerBuffer, value: Vector3) -> void:
	stream.put_float(value.x)
	stream.put_float(value.y)
	stream.put_float(value.z)


static func _read_vector(stream: StreamPeerBuffer) -> Vector3:
	return Vector3(stream.get_float(), stream.get_float(), stream.get_float())
