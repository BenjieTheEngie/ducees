extends SceneTree

const Sprint = preload("res://game/sprint.gd")
const Motion = preload("res://game/drive_motion.gd")
var failures := 0
var checks := 0


func _initialize() -> void:
	var forward := Vector3.FORWARD
	var v := Vector3.ZERO
	for i in range(60):
		v = Motion.step(v, forward, 5.0, 12.0, 19.0, 5.5, 1.0 / 60.0)
	check(is_equal_approx(v.length(), 5.0), "accelerates to target speed")
	var turn := Motion.step(v, Vector3.RIGHT, 5.0, 12.0, 19.0, 5.5, 1.0 / 60.0)
	check(turn.z < -4.5 and turn.x > 0.0, "sharp turn retains lateral momentum")
	check(turn.length() <= 5.0001, "turn cannot create excess speed")
	var low_grip := Motion.step(v, Vector3.RIGHT, 5.0, 12.0, 19.0, 2.0, 0.1)
	var high_grip := Motion.step(v, Vector3.RIGHT, 5.0, 12.0, 19.0, 9.0, 0.1)
	check(absf(low_grip.z) > absf(high_grip.z), "lower grip produces more drift")
	var reverse := Motion.step(v, forward, -2.6, 12.0, 19.0, 5.5, 0.1)
	check(reverse.dot(forward) > 0.0 and reverse.length() < v.length(), "reverse brakes before changing direction")
	for i in range(90):
		turn = Motion.step(turn, Vector3.RIGHT, 0.0, 12.0, 19.0, 5.5, 1.0 / 60.0)
	check(turn.is_zero_approx(), "released throttle eventually stops")
	var a := Motion.step(Vector3.ZERO, forward, 5.0, 12.0, 19.0, 5.5, 0.1)
	var b := Motion.step(Vector3.ZERO, forward, 5.0, 12.0, 19.0, 5.5, 0.05)
	b = Motion.step(b, forward, 5.0, 12.0, 19.0, 5.5, 0.05)
	check(a.is_equal_approx(b), "straight acceleration is frame-rate independent")
	check(Motion.step(Vector3(0, -4, 0), forward, 0.0, 12.0, 19.0, 5.5, 0.1).y == 0.0, "vertical physics remains separate")
	_test_sprint()
	print("Duckees drive: ", checks - failures, "/", checks, " passed")
	quit(0 if failures == 0 else 1)


func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error("FAIL: " + message)
	else:
		print("PASS: ", message)

func _test_sprint() -> void:
	var key := InputEventKey.new()
	key.physical_keycode = KEY_SHIFT
	key.shift_pressed = true
	key.pressed = true
	check(InputMap.event_is_action(key, "sprint"), "physical Shift is bound to sprint")
	for rate in [30, 60, 120]:
		var meter := Sprint.new()
		var dt := 1.0/float(rate)
		check(meter.tick(dt,true,0,false) == 6.0 and meter.charge == 1.0, "idle conserves stamina")
		check(meter.tick(dt,true,-1,false) == 6.0 and not meter.active, "reverse cannot sprint")
		var dash := true
		for i in range(3*rate):
			dash = dash and meter.tick(dt,true,1,false) == 9.0
		check(dash and meter.exhausted and meter.charge == 0.0, "full three-second burst at %d Hz" % rate)
		for i in range(roundi(0.8 * rate)):
			meter.tick(dt,true,1,false)
		check(is_zero_approx(meter.charge) and meter.exhausted, "no rapid stutter after empty")
		for i in range(2*rate):
			meter.tick(dt,true,1,false)
		check(is_equal_approx(meter.charge,0.4) and not meter.exhausted, "available again at 40 percent")
		check(meter.tick(dt,true,1,false) == 9.0 and meter.active, "resumes after recovery")
		var mirror := Sprint.new()
		mirror.display_snapshot(meter.packed())
		check(mirror.active and absf(meter.charge-mirror.charge) <= 0.0051, "replicated meter rounds to nearest percent")
		for i in range(6*rate):
			meter.tick(dt,true,1,true)
		check(is_equal_approx(meter.charge,1.0) and not meter.active, "van rests the shopper")
		for modifier in [0.0,0.40,1.45]:
			check(meter.tick(dt,true,1,false,modifier) == 6.0 and not meter.active and meter.charge==1.0, "no stacking with party effects")
