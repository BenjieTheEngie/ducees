extends SceneTree

var failed := 0
var count := 0


func _initialize() -> void:
	call_deferred("_run")


func check(ok: bool, label: String) -> void:
	count += 1
	if not ok:
		failed += 1
		push_error("FAIL: "+label)


func touch(id: int, pos: Vector2, held := true) -> void:
	var event := InputEventScreenTouch.new()
	event.index = id
	event.position = pos
	event.pressed = held
	root.push_input(event, true)


func frames(n := 3) -> void:
	for _i in range(n):
		await physics_frame


func _run() -> void:
	change_scene_to_file("res://ui/main_menu.tscn")
	await scene_changed
	check(not current_scene.multiplayer_button.visible and not current_scene.quit_button.visible, "phone menu")
	current_scene.play_button.pressed.emit()
	await scene_changed
	await frames(8)
	var level = current_scene
	var pad = level.race_hud.pad
	var player = level.player
	var up: Vector2 = pad.origin() + Vector2(0,-122)
	touch(0,up)
	await frames(9)
	check(pad.sprinting and player.sprint.active and player.velocity.z < -0.1, "one thumb accelerates and sprints")
	touch(1,Vector2(600,370))
	var swipe := InputEventScreenDrag.new()
	swipe.position = Vector2(670,390)
	swipe.index = 1
	root.push_input(swipe,true)
	check(player.rotation.y < -0.1 and player.camera_arm.rotation.x < 0, "swipe aims")
	touch(1,swipe.position,false)
	touch(1,pad.fire_center())
	touch(1,pad.fire_center(),false)
	await frames()
	check(player.shopper_view.blaster.remaining > 4.5 and pad.sprinting,"fire while sprinting")
	touch(0,up,false)
	check(pad.axis == Vector2.ZERO and not pad.sprinting,"lift releases")
	var right: float = pad.size.x-pad.inset()
	touch(0,Vector2(right-350,53))
	touch(0,Vector2(right-350,53),false)
	check(player.shopper_view.third_person,"camera")
	touch(0,Vector2(right-90,60))
	touch(0,Vector2(right-90,60),false)
	check(not level.race_hud.map_open,"collapse map")
	touch(0,up)
	touch(1,Vector2(right-267,53))
	check(paused and pad.axis == Vector2.ZERO,"pause releases held controls")
	level.get_node("PauseMenu").resume_button.pressed.emit()
	check(not paused,"resume")
	level.get_node("PauseMenu")._main_menu()
	await scene_changed
	current_scene._rally()
	await scene_changed
	await frames(8)
	pad = current_scene.race_hud.pad
	var p = current_scene.player
	check(p.driving_delivery and pad._driving,"rally starts in van")
	touch(0,pad.origin()+Vector2(0,-88))
	await frames(76)
	check(p.global_position.z > 29.0,"touch throttle drives past curb")
	touch(1,pad.fire_center())
	touch(1,pad.fire_center(),false)
	check(not current_scene.get_node("DeliveryBay").available,"peel")
	touch(0,Vector2.ZERO,false)
	await frames()
	print("Duckees phone: ",count-failed,"/",count," passed")
	quit(0 if failed == 0 else 1)
