extends Node

## Local single-player proof-of-concept for the shopping race loop.
## NOT multiplayer-authoritative yet; multiplayer synchronization comes later.

signal shopping_list_changed
signal hud_updated(order: Dictionary, time_ms: int, message: String)
signal round_completed

const Closet = preload("res://game/wardrobe.gd")
const Rules = preload("res://game/round_rules.gd")
const Records = preload("res://game/round_records.gd")
const SoundCues = preload("res://game/sound_cues.gd")
const Order = preload("res://game/delivery_order.gd")
const MatchRecords = preload("res://game/match_records.gd")

@export_range(1, 10, 1) var number_of_items: int = 3
@export var status_label: Label
@export var show_unrequested_products: bool = false
@export var show_location_hints: bool = true
@export var record_mode: int = -1
@export var timed_match: bool = false
@export_range(1.0, 900.0, 1.0) var match_duration_seconds: float = 300.0
var match_records_path: String = MatchRecords.PATH
var match_order = Order.new()
var match_earnings: int = 0
var completed_orders: int = 0
var delivery_pending: bool = false
var driving_delivery: bool = false
var rally := false
var rally_wins := 0
const District = preload("res://store/district.gd")

var required_items: Array[StringName] = []
var collected_items: Dictionary = {}
var finished: bool = false
var item_locations: Dictionary = {}

# Monotonic clock; excludes time spent in the pause menu.
const RESULT_META: StringName = &"duckees_round_result"
var _round_started_ms: int = -1
var _paused_at_ms: int = -1
var _paused_total_ms: int = 0
var _last_display_tenth: int = -1
var _hud_message: String = ""
var _audio: AudioStreamPlayer
var _pickup_cue: AudioStreamWAV
var _denied_cue: AudioStreamWAV


func _ready() -> void:
	add_to_group("shopping_round")
	_audio = AudioStreamPlayer.new()
	_audio.volume_db = -9.0
	add_child(_audio)
	_pickup_cue = SoundCues.pickup_sound()
	_denied_cue = SoundCues.denied_sound()
	# Let every grocery Area3D join the tree before choosing the list.
	call_deferred("_start_round")


func _start_round() -> void:
	var available_items: Array[StringName] = []
	item_locations.clear()
	var pickups: Array[Node] = get_tree().get_nodes_in_group("grocery_pickups")

	for pickup in pickups:
		var item_id: StringName = StringName(str(pickup.get("item_id")))
		if item_id != &"" and not available_items.has(item_id):
			available_items.append(item_id)
			if pickup.has_method("get_location_hint"):
				item_locations[item_id] = str(pickup.get_location_hint())

	finished = false
	match_earnings = 0
	completed_orders = 0
	delivery_pending = false
	driving_delivery = false
	if rally:
		match_order.phase = Order.Phase.DRIVING
		driving_delivery = true
	elif timed_match:
		match_order.begin(available_items, number_of_items, Time.get_ticks_usec())
		_sync_match_order()
	else:
		available_items.shuffle()
		required_items.clear()
		collected_items.clear()
		var count: int = mini(number_of_items, available_items.size())
		for i in range(count):
			required_items.append(available_items[i])

	_refresh_pickups()
	# Reset any result from an earlier run before starting a fresh clock.
	if get_tree().has_meta(RESULT_META):
		get_tree().remove_meta(RESULT_META)
	_round_started_ms = Time.get_ticks_msec()
	_paused_at_ms = -1
	_paused_total_ms = 0
	_last_display_tenth = -1
	if rally:
		_update_hud("Beat the rival van")
	elif required_items.is_empty():
		_update_hud("No grocery pickups are configured in this level.")
	elif timed_match:
		_update_hud("Fill the order, checkout, then deliver outside!")
	else:
		_update_hud("Find the groceries, then reach checkout!")
	shopping_list_changed.emit()


func _refresh_pickups() -> void:
	var pickups: Array[Node] = get_tree().get_nodes_in_group("grocery_pickups")
	# The stocked store keeps all product visuals; only requested markers are active.
	# Legacy pickups remain compatible with the original prototype.
	for pickup in pickups:
		var item_id: StringName = StringName(str(pickup.get("item_id")))
		var requested: bool = not finished and not delivery_pending and not driving_delivery and required_items.has(item_id) and not collected_items.has(item_id)
		if pickup.has_method("set_requested"):
			pickup.set_requested(requested)
		elif not requested:
			if not show_unrequested_products:
				pickup.hide()
			pickup.set_deferred("monitoring", false)

	for zone in get_tree().get_nodes_in_group("delivery_zones"):
		if zone.has_method("set_active"):
			var active_phase: bool = driving_delivery if bool(zone.get("dropoff")) else delivery_pending
			zone.set_active(timed_match and active_phase and not finished)


func _sync_match_order() -> void:
	required_items.assign(match_order.required)
	collected_items = match_order.collected.duplicate()
	match_earnings = match_order.earnings
	completed_orders = match_order.completed_orders
	delivery_pending = match_order.phase == Order.Phase.DELIVERY
	driving_delivery = match_order.phase == Order.Phase.DRIVING


func _process(_delta: float) -> void:
	if finished or _round_started_ms < 0:
		return
	if timed_match and not rally and remaining_ms() <= 0:
		_finish_match()
		return
	if status_label == null and not hud_updated.has_connections():
		return
	var tenth: int = floori(float(_elapsed_ms()) / 100.0)
	if tenth != _last_display_tenth:
		_last_display_tenth = tenth
		_update_hud(_hud_message)


func set_round_paused(paused: bool) -> void:
	if finished or _round_started_ms < 0:
		return
	var now: int = Time.get_ticks_msec()
	if paused and _paused_at_ms < 0:
		_paused_at_ms = now
	elif not paused and _paused_at_ms >= 0:
		_paused_total_ms += now - _paused_at_ms
		_paused_at_ms = -1


func _elapsed_ms() -> int:
	if _round_started_ms < 0:
		return 0
	var end_ms: int = _paused_at_ms if _paused_at_ms >= 0 else Time.get_ticks_msec()
	return maxi(0, end_ms - _round_started_ms - _paused_total_ms)


func remaining_ms() -> int:
	return maxi(0, roundi(match_duration_seconds * 1000.0) - _elapsed_ms())


func _action_allowed() -> bool:
	if finished or _round_started_ms < 0 or _paused_at_ms >= 0:
		return false
	if timed_match and not rally and remaining_ms() <= 0:
		_finish_match()
		return false
	return true


func _format_elapsed(ms: int) -> String:
	return Rules.format_time(ms)


func _play_cue(cue: AudioStreamWAV) -> void:
	if is_instance_valid(_audio):
		_audio.stream = cue
		_audio.play()


func try_collect(item_id: StringName) -> bool:
	if not _action_allowed() or delivery_pending or driving_delivery or not required_items.has(item_id) or collected_items.has(item_id):
		return false

	if timed_match:
		if not match_order.collect(item_id):
			return false
		_sync_match_order()
	else:
		collected_items[item_id] = true
	_play_cue(_pickup_cue)
	shopping_list_changed.emit()
	if collected_items.size() == required_items.size():
		_update_hud("All groceries collected! Head to CHECKOUT.")
	else:
		_update_hud("Collected: %s" % String(item_id))
	return true



func try_checkout() -> bool:
	if not _action_allowed() or delivery_pending or driving_delivery:
		return false

	if required_items.is_empty() or collected_items.size() < required_items.size():
		_play_cue(_denied_cue)
		_update_hud("Still missing groceries! Return after collecting them.")
		return false

	if timed_match:
		if not match_order.checkout():
			return false
		_sync_match_order()
		_refresh_pickups()
		_play_cue(_pickup_cue)
		_update_hud("Checkout complete! Load your van outside.")
		shopping_list_changed.emit()
		return true

	var final_ms: int = _elapsed_ms()
	finished = true
	# SceneTree survives scene changes; the result is consumed by EndScreen.
	var replay_path: String = ""
	if get_tree().current_scene != null:
		replay_path = get_tree().current_scene.scene_file_path
	var record: Dictionary = {}
	if record_mode >= 0:
		record = Records.record_run(record_mode, final_ms, collected_items.size(), required_items.size())
	get_tree().set_meta(RESULT_META, {
		"time_text": _format_elapsed(final_ms),
		"elapsed_ms": final_ms,
		"collected": collected_items.size(),
		"required": required_items.size(),
		"record_mode": record_mode,
		"record": record,
		"replay_path": replay_path
	})
	_update_hud("YOU WIN! Shopping run complete.")
	round_completed.emit()

	# Safely transition to the end screen.
	get_tree().call_deferred(
		"change_scene_to_file",
		"res://ui/end_screen.tscn"
	)

	return true



func try_load_vehicle() -> bool:
	if not timed_match or not _action_allowed() or not delivery_pending or not match_order.load_vehicle():
		return false
	_sync_match_order()
	_refresh_pickups()
	_update_hud("Van loaded! Drive along the road to the drop-off.")
	shopping_list_changed.emit()
	return true


func try_delivery() -> bool:
	if not timed_match or not _action_allowed() or not driving_delivery:
		return false
	if rally:
		var bay = get_parent().get_node("DeliveryBay")
		if bay.active_stop != completed_orders:
			return false
		if not bay.rival_done:
			rally_wins += 1
		completed_orders += 1
		if completed_orders == District.STOPS.size():
			finished = true
			get_tree().set_meta(RESULT_META, {
				"kind":"rally", "wins":rally_wins, "total":completed_orders,
				"time_text": Rules.format_time(_elapsed_ms()), "replay_path":get_parent().scene_file_path
			})
			get_tree().call_deferred("change_scene_to_file","res://ui/end_screen.tscn")
		else:
			_play_cue(SoundCues.checkout_sound())
			_update_hud("Next delivery")
			shopping_list_changed.emit()
		return true
	var pay: int = match_order.deliver()
	if pay <= 0:
		return false
	_sync_match_order()
	_refresh_pickups()
	_play_cue(SoundCues.checkout_sound())
	_update_hud("Delivered! +$%d. New shopping list ready." % pay)
	shopping_list_changed.emit()
	return true


func _finish_match() -> void:
	if finished:
		return
	finished = true
	match_order.finish()
	_refresh_pickups()
	var replay_path: String = ""
	if get_tree().current_scene != null:
		replay_path = get_tree().current_scene.scene_file_path
	var record: Dictionary = {}
	if record_mode >= 0:
		record = MatchRecords.record_match(record_mode, match_earnings, match_records_path)
	get_tree().set_meta(RESULT_META, {
		"kind": "delivery_match",
		"goal": Closet.goal_status(Closet.profile(match_records_path)),
		"earnings": match_earnings,
		"completed_orders": completed_orders,
		"delivered_items": match_order.delivered_items,
		"record_mode": record_mode,
		"record": record,
		"replay_path": replay_path
	})
	_update_hud("Time's up!")
	round_completed.emit()
	get_tree().call_deferred("change_scene_to_file", "res://ui/end_screen.tscn")


func _update_hud(message: String) -> void:
	_hud_message = message
	if hud_updated.has_connections():
		hud_updated.emit({
			"required": required_items, "collected": collected_items.keys(),
			"phase": match_order.phase if timed_match else Order.Phase.SHOPPING,
			"earnings": match_earnings, "completed_orders": completed_orders,
			"rally": rally, "wins": rally_wins
		}, remaining_ms() if timed_match and not rally else _elapsed_ms(), message)
		if status_label == null:
			return
	if status_label == null:
		print(message)
		return

	var lines: PackedStringArray = PackedStringArray()
	if timed_match:
		lines.append("MATCH  %s  |  $%d" % [_format_elapsed(remaining_ms()), match_earnings])
		lines.append("Delivered: %d orders" % completed_orders)
		lines.append("DRIVE TO DROP-OFF" if driving_delivery else ("LOAD VAN OUTSIDE" if delivery_pending else "SHOPPING LIST"))
	else:
		lines.append("SHOPPING LIST")
	for item_id in required_items:
		var mark: String = "[X]" if collected_items.has(item_id) else "[ ]"
		var location: String = str(item_locations.get(item_id, ""))
		if show_location_hints and not location.is_empty():
			lines.append("%s %s  (%s)" % [mark, String(item_id), location])
		else:
			lines.append("%s %s" % [mark, String(item_id)])
	lines.append("Collected: %d/%d" % [collected_items.size(), required_items.size()])

	lines.append("")
	if not timed_match and _round_started_ms >= 0:
		var display_ms: int = _elapsed_ms()
		if finished and get_tree().has_meta(RESULT_META):
			var result: Dictionary = get_tree().get_meta(RESULT_META)
			display_ms = int(result.get("elapsed_ms", display_ms))
		lines.append("TIME: %s" % _format_elapsed(display_ms))
	lines.append(message)
	status_label.text = "\n".join(lines)
