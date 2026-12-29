extends SceneTree

## Desktop integration test. Drive each route on throttle and steering alone.
const District = preload("res://store/district.gd")
var player
var bay
var manager
var hits := 0
var turns := 0


func _initialize() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("A desktop or virtual X display is needed for mouse capture")
		quit(2)
		return
	call_deferred("_run")


func _leg(target: Vector2, last: bool, number: int) -> bool:
	var delta_pos := target - Vector2(player.position.x,player.position.z)
	var heading := atan2(-delta_pos.x,-delta_pos.y)
	for i in range(180):
		var error := angle_difference(player.rotation.y, heading)
		if absf(error)<0.001:
			break
		var action := "steer_left" if error>0 else "steer_right"
		Input.action_press(action,minf(1,absf(error)*60.0/deg_to_rad(105.0*0.67)))
		await physics_frame
		Input.action_release(action)
	Input.action_press("move_forward")
	var slipped := false
	for i in range(530):
		await physics_frame
		if not is_instance_valid(manager) or manager.completed_orders > number:
			Input.action_release("move_forward")
			return last
		if bay.available and player.position.z > 32:
			for down in [true,false]:
				var key := InputEventKey.new()
				key.physical_keycode = KEY_F
				key.keycode = KEY_F
				key.pressed = down
				Input.parse_input_event(key)
				Input.flush_buffered_events()
		if not slipped and bay.rival_slow > 0:
			hits += 1
			slipped = true
		var distance := target.distance_to(Vector2(player.position.x,player.position.z))
		if not last and distance < player.velocity.length_squared()/44.0 + 0.08:
			Input.action_release("move_forward")
			for frame in range(36):
				await physics_frame
			turns += 1
			return target.distance_to(Vector2(player.position.x,player.position.z)) < 0.4
	Input.action_release("move_forward")
	return false


func _run() -> void:
	change_scene_to_file("res://ui/main_menu.tscn")
	await scene_changed
	current_scene.get_node("CenterContainer/MenuContent/VanRally").pressed.emit()
	await scene_changed
	player = current_scene.player
	bay = current_scene.get_node("DeliveryBay")
	manager = current_scene.round_manager
	for i in range(District.STOPS.size()):
		for frame in range(8):
			await physics_frame
		var path := District.route(i)
		for j in range(1,path.size()):
			if not await _leg(path[j],j==path.size()-1,i):
				push_error("FAIL: van at %s missed %s on leg %d" % [player.position,path[j],i])
				quit(1)
				return
		print("Delivered ",District.NAMES[i])
	for frame in range(12):
		await process_frame
	print("Rally: seven stops, ",turns," turns, ",hits," rivals slowed")
	if hits < 7 or turns != 8 or current_scene == null or current_scene.title.text != "VAN RALLY":
		quit(1)
		return
	print(current_scene.subtitle.text)
	for i in range(60):
		OS.delay_msec(10)
		await process_frame
	quit(0)
