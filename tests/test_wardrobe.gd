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


func _run() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var starter := Closet.profile(path)
	check(starter.wallet == 0 and starter.owned.size() == 4, "starter items are free")
	check(not FileAccess.file_exists(path), "previews do not create a save")
	check(not Closet.apply("royal", "duckees", 245, path).ok, "insufficient wallet rejected")
	check(not Closet.apply("duckees", "duck", 0, path).ok, "cannot swap item slots")
	check(not Closet.apply("unknown", "duckees", 0, path).ok, "unknown item rejected")
	check(Closet.safe_look({"hat":"xxx", "outfit":"summit"}) == starter.look, "unknown network choice falls back")
	check(Closet.safe_look({"hat":12, "outfit":[]}) == starter.look, "malformed network choice falls back")
	check(Closet.safe_look({"hat":"beacon", "outfit":"harbor", "wallet":500}).size() == 2, "strip untrusted metadata")
	check(Closet.apply("duck", "duckees", 0, path).ok, "free hat equips without money")
	var match_id := "0123456789abcdef0123456789abcdef"
	Records.record_match(1, 155, path)
	Records.record_party_match(1, 45, match_id, path)
	check(Closet.profile(path).wallet == 200, "both match types fund same wallet")
	check(not Closet.apply("western", "spur", -1, path).ok, "negative quote rejected")
	check(not Closet.apply("western", "spur", 90, path).ok, "partial quote rejected")
	check(Closet.profile(path).wallet == 200, "failed purchases leave wallet alone")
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
	shop._buy.pressed.emit()
	check(shop._receipt.visible and shop._quoted_cost == 200, "full price receipt")
	shop._cancel()
	check(not shop._receipt.visible and Closet.profile(path).wallet == 200, "cancel never charges")
	shop._buy.pressed.emit()
	shop._receipt_confirm.pressed.emit()
	shop._commit()
	var saved := Closet.profile(path)
	check(saved.wallet == 0 and saved.owned.size() == 6, "double click pays only once")
	check(saved.look.hat == "western" and saved.look.outfit == "spur", "reload retains equipped look")
	check(Records.record_party_match(1, 45, match_id, path).duplicate == true, "party receipt preserved")
	check(Records.summary(1, path).wallet == 0, "repeated party payout ignored")
	check(Records.summary(1, path).best == 155 and Records.summary(1, path).party_best == 45, "personal bests preserved")
	check(Closet.apply("duck", "duckees", 0, path).ok and Closet.apply("western", "spur", 0, path).ok, "owned pieces freely reusable")
	check(not Closet.apply("western", "spur", 200, path).ok, "stale receipt rejected")
	shop._tabs.hat.pressed.emit()
	shop._page_buttons[1].pressed.emit()
	shop._cells[4].button.pressed.emit()
	check(shop.preview.hat == "royal" and shop._buy.disabled, "page two preview with insufficient funds")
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
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("Duckees locker: ", checks - failures, "/", checks, " passed. ", combinations, " combinations in both poses.")
	quit(0 if failures == 0 else 1)
