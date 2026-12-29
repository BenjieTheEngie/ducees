extends SceneTree

## Run with a real display driver, --fixed-fps 60 and --disable-render-loop.
## The solo controller reads captured mouse state, unavailable in headless mode.
## Keep all six workers, three shoppers and the rigid cart active on this route.
const SEED := 367
const Sprint = preload("res://game/sprint.gd")
var driver
var manager
var peak_speed := 0.0
var checks := 0
var failed := false


func _initialize() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Use a desktop display or virtual X display for the solo route.")
		quit(2)
		return
	call_deferred("_run")


func _check(passed: bool, label: String) -> void:
	if failed:
		return
	checks += 1
	if not passed:
		failed = true
		push_error("FAIL: %s at %s, collected %s" % [label, driver.global_position, manager.collected_items.keys()])


func _frames(count: int) -> void:
	for i in range(count):
		await physics_frame


func _key(code: Key, down: bool, shifted := false) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.shift_pressed = shifted
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _release() -> void:
	_key(KEY_W, false)
	_key(KEY_SHIFT, false)
	for action in ["move_forward", "move_back", "steer_left", "steer_right"]:
		Input.action_release(action)


# Steer to a heading and brake before the target. Never write a player pose.
func _leg(degrees: float, axis: int, target: float, reverse := false, sprint := false) -> bool:
	_release()
	if failed:
		return false
	for step in range(135):
		var error := angle_difference(driver.rotation.y, deg_to_rad(degrees))
		if absf(error) < 0.00012:
			break
		var turn := "steer_left" if error > 0 else "steer_right"
		Input.action_press(turn, minf(1.0, absf(error) * 60.0 / deg_to_rad(driver.steering_degrees_per_second)))
		await physics_frame
		Input.action_release(turn)
	if absf(angle_difference(driver.rotation.y, deg_to_rad(degrees))) > 0.001:
		return false
	await _frames(8)
	var direction := signf(target - driver.global_position[axis])
	if sprint:
		_key(KEY_SHIFT, true, true)
		_key(KEY_W, true, true)
	else:
		Input.action_press("move_back" if reverse else "move_forward")
	for step in range(450):
		await physics_frame
		if manager.driving_delivery:
			_release()
			return sprint
		var speed := absf(driver.velocity[axis])
		if sprint:
			peak_speed = maxf(peak_speed, speed)
		if (target - driver.global_position[axis]) * direction <= speed * speed / (2.0 * Sprint.BRAKE):
			_release()
			await _frames(26)
			return absf(driver.global_position[axis] - target) < 0.21
	_release()
	return false


func _run() -> void:
	var chase := OS.get_cmdline_user_args().has("--chase")
	change_scene_to_file("res://ui/main_menu.tscn")
	await scene_changed
	current_scene.mode_option.select(0)
	current_scene.play_button.pressed.emit()
	await scene_changed
	await _frames(6)
	var game = current_scene
	driver = game.player
	manager = game.round_manager
	manager.record_mode = -1
	_check(Input.mouse_mode == Input.MOUSE_MODE_CAPTURED, "Mouse capture")
	if chase:
		_key(KEY_V, true)
		_key(KEY_V, false)
		await _frames(2)
	_check(chase == driver.shopper_view.third_person, "Shopping camera")

	# A reproducible Quick shop order on one shelf face. The player starts
	# at the regular entrance and has to dodge a carton between pickups.
	game.get_node("StoreVariation").apply(SEED)
	var order: Array[StringName] = []
	for pickup in game.get_node("StoreStock/Pickups").get_children():
		if is_equal_approx(pickup.global_position.x, 2.72) and pickup.global_position.z > -10.0:
			order.append(pickup.item_id)
	_check(order.size() == 3, "Three groceries on the route")
	if not failed:
		manager.match_order.begin(order, 3, SEED)
		manager._sync_match_order()
		manager._refresh_pickups()
		manager._update_hud("Quick shop")
		await _frames(10)
	_check(game.get_node("Shoppers").get_child_count() == 9, "All shoppers and workers present")
	_check(game.get_node("StoreVariation").get_child_count() == 20, "All cartons present")
	_check(await _leg(90, 0, 3.32), "Turn to first aisle")
	_check(await _leg(0, 2, 7.7), "First grocery")
	_check(await _leg(-18, 2, 4.05), "Pass carton")
	_check(await _leg(23, 2, 1.54), "Second grocery")
	_check(await _leg(0, 2, -8.70), "Cross to third grocery")
	_check(manager.collected_items.size() == 3, "Collect all three")
	_check(await _leg(0, 2, -4.95, true), "Reverse")
	_check(await _leg(-90, 0, 11.85), "Cross to register")
	_check(await _leg(0, 2, -6.6), "Enter checkout")
	_check(manager.delivery_pending and manager.match_earnings == 0, "Register pays nothing")
	_check(await _leg(0, 2, -4.95, true), "Back out")
	_check(await _leg(90, 0, 6.8), "Turn to exit")
	_check(await _leg(180, 2, 20.9, false, true), "Sprint out")
	_check(peak_speed >= Sprint.DASH - 0.01 and driver.sprint.charge < 0.5, "Shift and W reach sprint speed and use stamina")
	await _frames(6)
	_check(driver.driving_delivery and manager.match_earnings == 0, "Van loaded")
	if not failed:
		Input.action_press("move_forward")
		for step in range(620):
			await physics_frame
			if manager.completed_orders > 0:
				break
	_release()
	await _frames(16)
	_check(manager.match_earnings == 45 and manager.completed_orders == 1, "Paid exactly once")
	_check(driver.global_position.distance_to(game.spawn_point.global_position) < 0.20 and not driver.driving_delivery and manager.collected_items.is_empty(), "Back at spawn with empty cart")
	_check(chase == driver.shopper_view.third_person, "Camera preserved")
	game.queue_free()
	await process_frame
	await process_frame
	print("Duckees solo route (", "chase" if chase else "first person", "): ", checks - int(failed), "/", checks, " passed")
	quit(1 if failed else 0)
