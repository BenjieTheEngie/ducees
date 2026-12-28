extends SceneTree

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
	print("Duckees drive: ", checks - failures, "/", checks, " passed")
	quit(0 if failures == 0 else 1)


func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error("FAIL: " + message)
	else:
		print("PASS: ", message)
