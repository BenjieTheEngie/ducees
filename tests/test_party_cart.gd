extends SceneTree

## A fixed host route plus controlled obstacle fixtures. The route uses the
## real store, player inputs, physics, checkout and vehicle transition.
const Game = preload("res://network/NetworkGame.tscn")
const Racer = preload("res://network/Racer.tscn")
const Order = preload("res://game/delivery_order.gd")
const Box = preload("res://store/props/StockCarton.tscn")
var checks := 0
var failures := 0
var game
var driver
var order


func _initialize() -> void:
	call_deferred("_run")


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("FAIL: " + label)
	else:
		print("PASS: ", label)


func _steps(n: int, throttle: float, yaw: float) -> void:
	for i in range(n):
		await physics_frame
		driver.simulate(throttle, yaw, 0.0, 1.0/60.0)


func _collision_checks() -> void:
	var room := Node3D.new()
	root.add_child(room)
	var floor_body := StaticBody3D.new()
	floor_body.collision_layer = 4
	var floor_shape := CollisionShape3D.new()
	floor_shape.shape = WorldBoundaryShape3D.new()
	floor_body.add_child(floor_shape)
	room.add_child(floor_body)
	driver = Racer.instantiate()
	room.add_child(driver)
	driver.position = Vector3(0,1,0)
	driver.configure(true, true, Color.WHITE)
	var box := Box.instantiate()
	box.position = Vector3(0,0,-3.5)
	room.add_child(box)
	var staff := Node3D.new()
	room.add_child(staff)
	var worker := preload("res://store/props/HumanShopper.tscn").instantiate()
	staff.add_child(worker)
	var gun = driver.shopper_view.blaster
	worker.position = Vector3(0,0.81,-5)
	await physics_frame
	check(gun.trace(driver,staff).worker == -1, "carton stops shots")
	box.position.x = 5
	var shelf := preload("res://store/props/DuckeesSupermarketShelf.tscn").instantiate()
	room.add_child(shelf)
	shelf.position.z = -3
	await physics_frame
	check(gun.trace(driver,staff).worker == -1, "shelf blocks shots")
	shelf.queue_free()
	await physics_frame
	check(gun.trace(driver,staff).worker == 0, "worker in an open lane")
	worker.position.z = -8.1
	check(gun.trace(driver,staff).worker == -1, "beyond blaster range")
	worker.position.z = 2
	check(gun.trace(driver,staff).worker == -1, "cannot fire backwards")
	worker.position.z = -4
	check(worker.quack(2.2) and worker.collision_layer == 0, "stunned worker lets carts pass")
	check(not worker.quack(2.2), "worker resists chained shots")
	await _steps(139, 0.0, 0.0)
	check(worker.collision_layer == 4 and worker.stun == 0, "worker recovers")
	staff.queue_free()
	box.position.x = 0
	await _steps(90, 1.0, 0.0)
	var front: float = driver.basket.global_position.z - 0.51
	check(absf(front + 3.07) < 0.045, "basket stops at the carton before the shopper reaches it")
	var stopped: float = driver.position.z
	await _steps(33,-1.0,0.0)
	check(driver.position.z - stopped > 0.94, "reversing frees a head-on collision")
	await _steps(20,0.0,0.0)
	box.position = driver.position * Vector3(1,0,1) + Vector3(-1.18,0,-1.06)
	await _steps(22,0.0,PI/2.0)
	var blocked: float = driver.rotation.y
	check(blocked > 0.02 and blocked < 0.55, "side obstacle blocks an in-place turn")
	await _steps(2,0.0,PI/2.0 - 0.1)
	check(driver.rotation.y < blocked - 0.07, "no steering backlog when turning away")
	driver.set_delivery_driving(true)
	await physics_frame
	check(driver.basket.disabled and driver.get_node("Collision").disabled and not driver.get_node("DeliveryVehicleCollision").disabled, "only the van shape collides while driving")
	driver.set_delivery_driving(false)
	await physics_frame
	check(not driver.basket.disabled and not driver.get_node("Collision").disabled and driver.get_node("DeliveryVehicleCollision").disabled, "basket and shopper restored")
	var client = Racer.instantiate()
	room.add_child(client)
	client.configure(false,false,Color.WHITE)
	check(client.basket.disabled and client.get_node("Collision").disabled and client.collision_mask == 0, "clients cannot independently block movement")
	var local = Racer.instantiate()
	room.add_child(local)
	local.configure(true,false,Color.WHITE)
	local.set_process(false)
	local.apply_pose({"position": Vector3.ZERO, "yaw":3.12,"pitch":0.0}, true)
	local.apply_pose({"position": Vector3(0.25,0,0), "yaw":-3.12,"pitch":0.2}, true)
	local._process(0.025)
	check(is_equal_approx(local.position.x,0.125) and absf(local.rotation.y)>3.1, "client blends small updates along the short angle")
	local._process(0.1)
	check(is_equal_approx(local.position.x,0.25) and is_zero_approx(local.camera_arm.rotation.x), "no overshoot or delayed camera pitch")
	local.apply_pose({"position":Vector3(0,0,1),"yaw":0.0,"pitch":0.0}, true, true)
	check(local.position == Vector3(0,0,1), "forced changes snap the client without interpolation")
	local.apply_pose({"position":Vector3(0,0,18),"yaw":0.0,"pitch":0.0}, true)
	check(local.position == Vector3(0,0,18), "large corrections snap immediately")
	room.queue_free()
	await process_frame


func _release() -> void:
	Input.action_release("move_forward")
	Input.action_release("move_back")
	Input.action_release("sprint")


func _leg(yaw: float, axis: int, target: float, reverse := false, sprinting := false) -> bool:
	_release()
	game._local_yaw = yaw
	for i in range(28):
		await physics_frame
	if absf(angle_difference(driver.rotation.y, yaw)) > 0.04:
		print("Turn blocked at ", driver.position, " current=",driver.rotation.y," intended=",yaw)
		return false
	var initial: float = driver.position[axis]
	var direction := signf(target - initial)
	var key := "move_back" if reverse else "move_forward"
	Input.action_press(key)
	if sprinting:
		Input.action_press("sprint")
	for i in range(460):
		await physics_frame
		if driver.driving_delivery or order.completed_orders > 0:
			_release()
			return true
		var v: float = absf(driver.velocity[axis])
		if (target - driver.position[axis]) * direction <= v*v/(2.0*driver.BRAKING) + 0.015:
			_release()
			for j in range(24):
				await physics_frame
			return absf(driver.position[axis] - target) < 0.23
	_release()
	print("Blocked at ", driver.position, " while driving to ", target)
	return false


func _route() -> void:
	game = Game.instantiate()
	root.add_child(game)
	current_scene = game
	game.hosting = true
	var ids: Array[int] = [1]
	# One controlled shopper, only random interference is suppressed. Stock
	# and carton locations are still generated by the live seed logic.
	game._begin_local_match(ids, 0, 367, "test-route")
	game._set_npcs_running(false)
	var groceries: Array[StringName] = []
	for key in game._pickup_nodes:
		var p: Vector3 = game._pickups[key]
		if is_equal_approx(p.x, 2.72) and p.z > -10.0:
			groceries.append(key)
	check(groceries.size() == 3, "three real pickups on the A4 and B4 route")
	game.authority.begin(ids, groceries, 3, 300000, 367, Time.get_ticks_msec())
	driver = game.racers[1]
	order = game.authority.orders[1]
	check(await _leg(0.09, 2, 7.95), "reach the first product")
	check(order.collected.size() == 1, "collect before the first carton")
	check(await _leg(-0.245, 2, 4.25), "steer wide to pass the carton")
	check(driver.position.x > 4.1, "basket clears the case in B4")
	check(await _leg(0.34, 2, 1.25), "cut back to the shelf")
	check(await _leg(0, 2, -7.6), "cross into second aisle")
	check(order.collected.size() == 3, "cart collects all three groceries in motion")
	check(await _leg(0, 2, -4.95, true), "reverse into cross aisle")
	check(await _leg(-PI/2.0, 0, 11.85), "turn and cross to register")
	check(await _leg(0,2,-6.6), "enter checkout")
	check(order.phase == Order.Phase.DELIVERY and order.earnings == 0, "register checks out without payout")
	check(await _leg(0,2,-4.95,true), "reverse clear of register")
	check(await _leg(PI/2.0,0,6.8), "line up with the exit")
	check(await _leg(PI,2,20.9,false,true), "sprint through doorway to van")
	check(driver.sprint.charge < 0.42, "the sprint to the loading bay draws stamina")
	check(driver.driving_delivery and order.earnings == 0, "physical loading starts van without payout")
	Input.action_press("move_forward")
	for i in range(620):
		await physics_frame
		if order.completed_orders == 1:
			break
	_release()
	check(order.completed_orders == 1 and order.earnings == 45, "cross road and receive exactly one payout")
	check(not driver.driving_delivery and order.collected.is_empty(), "new order and cart after drop-off")
	game.hosting = false
	game.queue_free()
	await process_frame


func _run() -> void:
	await _collision_checks()
	await _route()
	print("Duckees physical route: ",checks-failures,"/",checks," passed")
	quit(0 if failures == 0 else 1)
