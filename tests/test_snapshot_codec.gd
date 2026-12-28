extends SceneTree

const Codec = preload("res://network/snapshot_codec.gd")
const Catalog = preload("res://game/product_catalog.gd")
const Authority = preload("res://game/match_authority.gd")
const Chaos = preload("res://game/chaos_rules.gd")
var checks: int = 0
var failures: int = 0


func _initialize() -> void:
	call_deferred("_run")


func check(condition: bool, message: String) -> void:
	checks += 1
	if condition:
		print("PASS: ", message)
	else:
		failures += 1
		push_error("FAIL: " + message)


func _run() -> void:
	var authority = Authority.new()
	var chaos = Chaos.new()
	var ids: Array[int] = [1, 9, 1500000000, 2147483647]
	var catalog: Array[StringName] = Catalog.product_ids()
	authority.begin(ids, catalog, 8, 300000, 4567, 1000)
	chaos.begin(ids)
	for id in ids:
		var order = authority.orders[id]
		for item in order.required:
			order.collect(item)
		order.checkout()
		order.load_vehicle()
		order.deliver()
		# Preserve non-catalog collection order, not just a bitmask.
		for i in range(7, -1, -1):
			order.collect(order.required[i])
		chaos.players[id]["held"] = Chaos.QUACK if id != 1 else &""
		chaos.players[id]["boost_until"] = 5500
		chaos.players[id]["stun_until"] = 2100
		chaos.players[id]["slow_until"] = 2600
	for i in range(Chaos.MAX_SPILLS):
		chaos.spills[i + 1] = {"owner": ids[i % ids.size()], "position": Vector3(i * 0.75, 0.0, -6.5), "expires": 15000, "hit": {}}
	chaos.stations[1]["ready_at"] = 12000
	var state: Dictionary = authority.snapshot(1250)
	state["chaos"] = chaos.snapshot(1250)
	state["layout_signature"] = {"aisles": [2, 1, 0, 3, 6, 5, 4, 7], "cartons": [0,3,5,6,8,11,12,15,16,19,21,22,24,25,26,27,29,31,32,33]}
	state["poses"] = {}
	for i in range(ids.size()):
		state["poses"][ids[i]] = {"position": Vector3(6.5 + i, 0.75, -12.25), "yaw": 0.5, "pitch": -0.125, "sprint": [100, 0, 128 + 71, 256 + 22][i]}
	state["npc_poses"] = {}
	for name in Codec.NPC_NAMES:
		state["npc_poses"][name] = {"position": Vector3(-13, 0.75, 1.5), "yaw": -0.75}
	var packet: PackedByteArray = Codec.encode(state)
	check(packet.size() == Codec.MAX_PACKET_BYTES, "four players, eight items, and twelve spills fit declared maximum")
	check(packet.size() <= 1000, "snapshot comfortably below ENet MTU with RPC overhead")
	print("Wire bytes: ", packet.size(), " vs variant bytes: ", var_to_bytes(state).size())
	var decoded: Dictionary = Codec.decode(packet)
	check(not decoded.is_empty(), "maximum snapshot decodes")
	check(decoded == state, "all gameplay, poses, layout, and chaos round trip exactly")
	for id in ids:
		check(decoded.get("players", {}).get(id, {}).get("collected") == state["players"][id]["collected"], "pickup order preserved for " + str(id))
	var malformed: PackedByteArray = packet.duplicate()
	malformed[0] = 99
	check(Codec.decode(malformed).is_empty(), "unknown protocol rejected")
	check(Codec.decode(packet.slice(0, packet.size() - 1)).is_empty(), "truncated frame rejected")
	malformed = packet.duplicate()
	malformed.append(0)
	check(Codec.decode(malformed).is_empty(), "oversized frame rejected")
	malformed = packet.duplicate()
	malformed[6] = 5
	check(Codec.decode(malformed).is_empty(), "impossible player count rejected")
	malformed = packet.duplicate()
	malformed[9] = 99
	check(Codec.decode(malformed).is_empty(), "invalid layout entry rejected")
	malformed = packet.duplicate()
	malformed[Codec.HEADER_BYTES + 13] = 9
	check(Codec.decode(malformed).is_empty(), "invalid inventory length rejected")
	malformed = packet.duplicate()
	malformed.encode_float(Codec.HEADER_BYTES + 31, NAN)
	check(Codec.decode(malformed).is_empty(), "nonfinite pose rejected")
	malformed = packet.duplicate()
	malformed.encode_u16(Codec.HEADER_BYTES + 51, 128+256)
	check(Codec.decode(malformed).is_empty(), "simultaneous exhausted and running flags rejected")
	malformed = packet.duplicate()
	malformed[17] = 99
	check(Codec.decode(malformed).is_empty(), "impossible carton id rejected")
	# Smaller snapshots still contain all remaining players and full static layout.
	authority.remove_player(ids[3])
	state["players"].erase(ids[3])
	state["poses"].erase(ids[3])
	state["chaos"]["players"].erase(ids[3])
	state["chaos"]["spills"].clear()
	check(Codec.decode(Codec.encode(state)) == state, "departure and empty spills round trip")
	print("Duckees wire: ", checks - failures, "/", checks, " passed")
	quit(0 if failures == 0 else 1)
