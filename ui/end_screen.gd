extends Control

const S = preload("res://ui/shop_style.gd")
const Closet = preload("res://game/wardrobe.gd")
const Rules = preload("res://game/round_rules.gd")
const SoundCues = preload("res://game/sound_cues.gd")
const RESULT_META: StringName = &"duckees_round_result"

@export_file("*.tscn") var main_menu_path: String = "res://ui/main_menu.tscn"

@onready var menu_button: Button = $CenterContainer/EndContent/MenuButton
@onready var replay_button: Button = $CenterContainer/EndContent/ReplayButton
@onready var title: Label = $CenterContainer/EndContent/Title
@onready var subtitle: Label = $CenterContainer/EndContent/Subtitle
@onready var record_label: Label = $CenterContainer/EndContent/RecordLabel

var _replay_path: String = ""


func _ready() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_style_results()
	replay_button.hide()
	record_label.hide()
	if get_tree().has_meta(RESULT_META):
		var result: Dictionary = get_tree().get_meta(RESULT_META)
		if result.get("kind") == "rally":
			title.text = "VAN RALLY"
			subtitle.text = "%d stops   •   %s\nYou   %d    /    Rival   %d" % [result.total,result.time_text,result.wins,result.total-result.wins]
			record_label.show()
			record_label.text = "You won the route!" if result.wins*2 > result.total else "The rival won this route."
		elif str(result.get("kind", "")) == "delivery_match":
			_show_match_result(result)
		else:
			_show_practice_result(result)
		_replay_path = str(result.get("replay_path", ""))
		replay_button.visible = not _replay_path.is_empty() and ResourceLoader.exists(_replay_path)
		get_tree().remove_meta(RESULT_META)
		var sound := AudioStreamPlayer.new()
		sound.stream = SoundCues.checkout_sound()
		sound.volume_db = -9.0
		add_child(sound)
		sound.play()
	menu_button.pressed.connect(_on_menu_pressed)
	replay_button.pressed.connect(_on_replay_pressed)
	if replay_button.visible:
		replay_button.grab_focus()
	else:
		menu_button.grab_focus()


func _style_results() -> void:
	$Background.color = S.INK
	var column := $CenterContainer/EndContent
	var ticket := Panel.new()
	ticket.name = "Receipt"
	ticket.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ticket.add_theme_stylebox_override("panel", S.frame(S.CREAM, 20, S.SEA, 3, 6))
	add_child(ticket)
	move_child(ticket, 1)
	var fit := func() -> void:
		ticket.position = column.global_position - Vector2(34, 30)
		ticket.size = column.size + Vector2(68, 60)
	column.item_rect_changed.connect(fit)
	fit.call()
	for label in [title, subtitle, record_label]:
		label.add_theme_font_override("font", S.font(900 if label == title else 700))
		label.add_theme_color_override("font_color", S.SEA if label == record_label else S.INK)
		label.add_theme_constant_override("line_spacing", 5)
	title.add_theme_font_size_override("font_size", 35)
	S.paint(replay_button, S.GOLD, S.INK, 21, 4)
	S.paint(menu_button, S.SEA, S.PAPER, 17)


func _show_practice_result(result: Dictionary) -> void:
	var mode: int = int(result.get("record_mode", -1))
	var mode_text: String = Rules.mode_name(mode) + "\n" if mode >= 0 else ""
	subtitle.text = "%sCompletion time: %s\nGroceries collected: %d/%d" % [
		mode_text,
		str(result.get("time_text", "--:--.-")),
		int(result.get("collected", 0)),
		int(result.get("required", 0))
	]
	var record: Dictionary = result.get("record", {})
	if not record.is_empty():
		record_label.show()
		if not bool(record.get("saved", false)):
			record_label.text = "Personal record was not saved."
		else:
			var prefix: String = "NEW PERSONAL BEST!" if bool(record.get("new_best", false)) else "PERSONAL BEST"
			record_label.text = "%s  %s\nCompleted runs: %d" % [
				prefix, Rules.format_time(int(record.get("best_ms", 0))), int(record.get("runs", 0))
			]


func _show_match_result(result: Dictionary) -> void:
	title.text = "TIME'S UP!"
	subtitle.text = "Earnings: $%d\nOrders delivered: %d\nGroceries delivered: %d" % [
		int(result.get("earnings", 0)),
		int(result.get("completed_orders", 0)),
		int(result.get("delivered_items", 0))
	]
	var record: Dictionary = result.get("record", {})
	if not record.is_empty():
		record_label.show()
		if bool(record.get("saved", false)):
			var prefix: String = "NEW BEST!" if bool(record.get("new_best", false)) else "MATCH BEST"
			record_label.text = "%s $%d   |   WALLET %s" % [prefix, int(record.get("best", 0)), Closet.cash(int(record.get("wallet", 0)))]
			if not str(result.get("goal", "")).is_empty():
				record_label.text += "\n" + str(result.goal)
		else:
			record_label.text = "Earnings were not saved."


func _on_menu_pressed() -> void:
	var error: Error = get_tree().change_scene_to_file(main_menu_path)
	if error != OK:
		push_error("Cannot return to main menu: %d" % error)


func _on_replay_pressed() -> void:
	if _replay_path.is_empty():
		return
	var error: Error = get_tree().change_scene_to_file(_replay_path)
	if error != OK:
		push_error("Cannot replay shopping round: %d" % error)
