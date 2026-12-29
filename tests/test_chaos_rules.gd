extends SceneTree

const Chaos = preload("res://game/chaos_rules.gd")
var failures: int = 0
var checks: int = 0


func _initialize() -> void:
	call_deferred("_run")


func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error("FAIL: " + message)


func _run() -> void:
	var rules = Chaos.new()
	var ids: Array[int] = [1, 2]
	rules.begin(ids)
	var positions: Dictionary = {1: Vector3(4, 1, -4.7), 2: Vector3(7, 1, -4.7)}
	var now: int = 1000
	rules.tick(now, positions)
	check(rules.players[1]["held"] == Chaos.ENERGY, "energy pickup requires proximity")
	check(rules.players[2]["held"] == &"", "distant player cannot collect")
	check(rules.try_use(1, now, positions, Vector3.FORWARD), "energy consumed")
	check(is_equal_approx(rules.motion_scale(1, now), 1.45), "temporary boost applied")
	check(not rules.try_use(1, now, positions, Vector3.FORWARD), "cannot reuse item")
	check(is_equal_approx(rules.motion_scale(1, now + 4600), 1.0), "boost expires")
	positions[1] = Vector3(8, 1, -8)
	now += 5000
	rules.tick(now, positions)
	check(rules.players[1]["held"] == Chaos.SPILL, "collect spill kit")
	check(rules.try_use(1, now, positions, Vector3.FORWARD), "deploy spill")
	check(rules.spills.size() == 1, "one temporary obstacle")
	positions[2] = positions[1]
	rules.tick(now + 1, positions)
	check(is_equal_approx(rules.motion_scale(2, now + 1), 0.4), "rival slips")
	check(is_equal_approx(rules.motion_scale(1, now + 1), 1.0), "owner unaffected")
	rules.tick(now + 1800, positions)
	check(is_equal_approx(rules.motion_scale(2, now + 1800), 1.0), "same spill cannot stun-lock")
	rules.tick(now + Chaos.SPILL_LIFETIME_MS, positions)
	check(rules.spills.is_empty(), "obstacle expires")
	now += Chaos.SPILL_LIFETIME_MS + 100
	positions[1] = Vector3(-13, 1, -4.2)
	positions[2] = Vector3(-13, 1, -7.2)
	# The owner might have automatically collected a replenished spill while waiting.
	rules.players[1]["held"] = &""
	rules.tick(now, positions)
	check(rules.players[1]["held"] == Chaos.QUACK, "collect spare charge")
	check(not rules.try_use(1,now,positions,Vector3.FORWARD), "full charge preserves spare")
	check(rules.try_use(1,now,positions,Vector3.FORWARD,true), "cooldown consumes spare")
	check(rules.stun(2,now) and not rules.can_fire(2,now), "stun blocks firing")
	check(not rules.stun(2,now+500), "hit cannot extend stun")
	check(is_zero_approx(rules.motion_scale(2,now+999)), "brief stun")
	check(rules.can_fire(2,now+1000) and rules.motion_scale(2,now+1000)==1.0, "full control during immunity")
	check(not rules.stun(2,now+4499) and rules.stun(2,now+4500), "recovery expires")
	now += Chaos.RESPAWN_MS + 100
	rules.tick(now,positions)
	check(rules.players[1].held == Chaos.QUACK, "station replenishes")
	check(not rules.try_use(999, now, positions, Vector3.FORWARD), "unknown player rejected")
	rules.players[1].held = Chaos.ENERGY
	rules.vehicle(1,true)
	rules.vehicle(2,true)
	now += 5000
	check(not rules.can_fire(1,now) and not rules.stun(2,now), "drivers protected")
	positions[1] = Vector3(6.8,1,22)
	check(not rules.try_use(1,now,positions,Vector3.BACK),"protected loading zone")
	positions[1].z = 36
	check(rules.try_use(1,now,positions,Vector3.BACK),"van drops a peel behind it")
	check(not rules.try_use(1,now+500,positions,Vector3.BACK),"one peel per van trip")
	positions[1].z = 33.4
	positions[2] = positions[1]
	rules.tick(now+1,positions)
	check(rules.motion_scale(1,now+1)==1.0 and is_equal_approx(rules.motion_scale(2,now+1),0.4),"only opposing driver slowed")
	rules.tick(now+1800,positions)
	check(rules.motion_scale(2,now+1800)==1.0,"same peel cannot hit a rival twice")
	rules.vehicle(1,false)
	check(rules.players[1].held==Chaos.ENERGY,"in-store item survives delivery")
	rules.tick(now+15000,positions)
	check(rules.spills.is_empty(),"expired peel removed")
	rules.remove_player(2)
	check(not rules.snapshot(now)["players"].has(2), "disconnect removes powers")
	print("Duckees chaos: ", checks - failures, "/", checks, " passed")
	quit(0 if failures == 0 else 1)
