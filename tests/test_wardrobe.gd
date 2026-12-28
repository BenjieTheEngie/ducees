extends SceneTree

const Closet = preload("res://game/wardrobe.gd")
const Records = preload("res://game/match_records.gd")
const Art = preload("res://store/props/shopper_art.gd")
const Locker = preload("res://ui/wardrobe.tscn")
const Racer = preload("res://network/Racer.tscn")
var path := "user://duckees_locker_test_%d.cfg" % OS.get_process_id()
var failures := 0
var checks := 0


func _initialize() -> void:
	call_deferred("_run")


func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error("FAIL: " + message)


func _check_previous_purchase() -> void:
	# Build 18 stored ownership flags and the remaining wallet after paying
	# $245 for Price Regent. Use the old fields without invoking today's shop.
	var previous := ConfigFile.new()
	previous.set_value("scores", "1", 390)
	previous.set_value("profile", "matches", 1)
	previous.set_value("profile", "wallet", 145)
	previous.set_value("closet", "royal", true)
	previous.set_value("closet", "duckees", true)
	previous.set_value("wearing", "hat", "royal")
	previous.set_value("wearing", "outfit", "duckees")
	check(previous.save(path) == OK, "create pre-repricing save")
	var loaded := Closet.profile(path)
	check(loaded.wallet == 145 and loaded.goal.is_empty(), "previous balance with no goal")
	check(loaded.look.hat == "royal" and Closet.price("royal", "duckees", loaded.owned) == 0, "old crown stays equipped and paid for")
	check(Closet.pin("beacon", path), "old profile can set its first goal")
	check(Records.record_match(1, 325, path).saved, "new earnings on old profile")
	var state := Closet.profile(path)
	var scores := Records.summary(1, path)
	check(scores.matches == 2 and scores.best == 390, "previous personal best survives")
	check(state.wallet == 470 and state.look.hat == "royal", "new credit preserves old purchase")
	check(Closet.goal_status(state).contains("$8,530"), "previous cash and new earnings count towards goal")


func _run() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var starter := Closet.profile(path)
	check(starter.wallet == 0 and starter.owned.size() == 4, "starter items are free")
	check(not FileAccess.file_exists(path), "previews do not create a save")
	check(Closet.cash(12000) == "$12,000" and Closet.cash(45) == "$45", "currency formatting")
	check(Closet.HATS.royal[1] == 12000 and Closet.HATS.beacon[1] == 9000, "long-term premium goals")
	check(not Closet.apply("royal", "duckees", 12000, path).ok, "insufficient wallet rejected")
	check(not Closet.pin("bill", path) and not Closet.pin("fake", path), "only unowned real items can be pinned")
	check(Closet.pin("royal", path), "pin a goal without spending")
	check(Closet.goal_status(Closet.profile(path)).contains("$12,000"), "fresh premium goal")
	check(not Closet.apply("duckees", "duck", 0, path).ok, "cannot swap item slots")
	check(not Closet.apply("unknown", "duckees", 0, path).ok, "unknown item rejected")
	check(Closet.safe_look({"hat":"xxx", "outfit":"summit"}) == starter.look, "unknown network choice falls back")
	check(Closet.safe_look({"hat":12, "outfit":[]}) == starter.look, "malformed network choice falls back")
	check(Closet.safe_look({"hat":"beacon", "outfit":"harbor", "wallet":500}).size() == 2, "strip untrusted metadata")
	check(Closet.apply("duck", "duckees", 0, path).ok, "free hat equips without money")
	var match_id := "0123456789abcdef0123456789abcdef"
	var total := Closet.price("western", "spur", starter.owned)
	check(total == 4650, "new two-piece price")
	Records.record_match(1, 390, path)
	check(Closet.goal_status(Closet.profile(path)).contains("$11,610"), "first standard match credits goal")
	check(not Closet.apply("royal", "duckees", 245, path).ok, "old price cannot purchase new stock")
	Records.record_match(1, total - 390 - 45, path)
	Records.record_party_match(1, 45, match_id, path)
	check(Closet.profile(path).wallet == total, "both match types fund same wallet")
	check(Closet.goal_status(Closet.profile(path)).contains("$7,350"), "pinned goal survives party and solo results")
	check(not Closet.apply("western", "spur", -1, path).ok, "negative quote rejected")
	check(not Closet.apply("western", "spur", 90, path).ok, "partial quote rejected")
	check(Closet.profile(path).wallet == total, "failed purchases leave wallet alone")
	var shop := Locker.instantiate()
	shop.records_path = path
	root.add_child(shop)
	await process_frame
	check(shop._cells.size() == 8 and shop.preview.hat == "duck", "locker opens on equipped hat")
	shop._cells[4].button.pressed.emit()
	shop._tabs.outfit.pressed.emit()
	shop._cells[3].button.pressed.emit()
	check(shop.preview.hat == "western" and shop.preview.outfit == "spur", "multi-slot try-on")
	check(Closet.profile(path).look.hat == "duck", "unconfirmed look stays temporary")
	shop._pin.pressed.emit()
	check(Closet.profile(path).goal == "spur" and Closet.profile(path).wallet == total, "pin selected uniform only")
	check(Closet.goal_status(Closet.profile(path)).contains("Ready to buy"), "reaching goal never auto-purchases")
	shop._goal.pressed.emit()
	check(shop.category == "outfit" and shop.preview.outfit == "spur" and shop.preview.hat == "duck", "goal returns to just the tracked item")
	shop._tabs.hat.pressed.emit()
	shop._cells[4].button.pressed.emit()
	shop._buy.pressed.emit()
	check(shop._receipt.visible and shop._quoted_cost == total, "full price receipt")
	shop._cancel()
	check(not shop._receipt.visible and Closet.profile(path).wallet == total, "cancel never charges")
	shop._buy.pressed.emit()
	shop._receipt_confirm.pressed.emit()
	shop._commit()
	var saved := Closet.profile(path)
	check(saved.goal.is_empty(), "buying goal clears it")
	check(saved.wallet == 0 and saved.owned.size() == 6, "double click pays only once")
	check(saved.look.hat == "western" and saved.look.outfit == "spur", "reload retains equipped look")
	check(Records.record_party_match(1, 45, match_id, path).duplicate == true, "party receipt preserved")
	check(Records.summary(1, path).wallet == 0, "repeated party payout ignored")
	check(Records.summary(1, path).best == total - 435 and Records.summary(1, path).party_best == 45, "personal bests preserved")
	check(Closet.apply("duck", "duckees", 0, path).ok and Closet.apply("western", "spur", 0, path).ok, "owned pieces freely reusable")
	check(not Closet.apply("western", "spur", total, path).ok, "stale receipt rejected")
	shop._tabs.hat.pressed.emit()
	shop._page_buttons[1].pressed.emit()
	shop._cells[4].button.pressed.emit()
	check(shop.preview.hat == "royal" and shop._buy.disabled, "page two preview with insufficient funds")
	shop._pin.pressed.emit()
	check(Closet.profile(path).goal == "royal", "page two hat tracked")
	shop._pin.pressed.emit()
	check(Closet.profile(path).goal.is_empty(), "unpin item")
	shop._reset.pressed.emit()
	check(shop.preview == saved.look, "reset restores equipped pieces")
	shop._zoom.pressed.emit()
	check(shop._stage.zoomed, "zoom toggled")
	shop.queue_free()
	await process_frame
	var model := Art.new()
	root.add_child(model)
	var combinations := 0
	for hat in Closet.HATS:
		for outfit in Closet.OUTFITS:
			combinations += 1
			for pushing in [false, true]:
				model.dress({"hat":hat, "outfit":outfit}, pushing)
				var head := model.get_node("HeadPivot")
				check(head.has_node("Hat") == (hat != "bare"), "hat presence " + hat)
				check(head.has_node("Orbit") == (hat in ["royal", "beacon"]), "effect presence " + hat)
				check(model.get_node("Uniform").mesh.get_surface_count() == 1, "single batched uniform " + outfit)
				check(model.find_children("*", "CollisionObject3D").is_empty(), "look never changes physics")
				check(model.get_node("Uniform").mesh.get_aabb().size.y < 1.0, "bounded torso " + outfit)
				if hat != "bare":
					var bounds: AABB = head.get_node("Hat").mesh.get_aabb()
					check(bounds.size.x < 1.16 and bounds.end.y < 0.80 and bounds.size.y > 0.08, "bounded hat " + hat)
		await process_frame
	model.queue_free()
	check(combinations == 128, "all pairs rendered")
	var racer := Racer.instantiate()
	root.add_child(racer)
	racer.configure(true, true, Color.WHITE, saved.look)
	var view = racer.shopper_view
	check(not view.actor.visible and racer.camera.current, "first-person default")
	view.toggle_view()
	check(view.actor.visible and view._chase.current, "third-person actor and camera active")
	racer.set_delivery_driving(true)
	check(not view.actor.visible and racer.camera.current and not racer.get_node("Cart").visible, "van takes priority")
	racer.set_delivery_driving(false)
	check(view.actor.visible and view._chase.current and view.actor.look == saved.look, "look and camera restored after delivery")
	view.toggle_view()
	racer.queue_free()
	await process_frame
	var cfg := ConfigFile.new()
	cfg.load(path)
	cfg.set_value("wearing", "hat", "royal")
	cfg.set_value("wearing", "outfit", "removed")
	cfg.save(path)
	check(Closet.profile(path).look == starter.look, "unowned or removed equipment falls back")
	cfg.set_value("profile", "wallet", -40)
	cfg.save(path)
	check(not Closet.apply("bill", "duckees", 0, path).ok, "invalid wallet protected")
	_check_previous_purchase()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("Duckees locker: ", checks - failures, "/", checks, " passed. ", combinations, " combinations in both poses.")
	quit(0 if failures == 0 else 1)
