extends Control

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
	replay_button.hide()
	record_label.hide()
	if get_tree().has_meta(RESULT_META):
		var result: Dictionary = get_tree().get_meta(RESULT_META)
		if str(result.get("kind", "")) == "delivery_match":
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
			record_label.text = "%s $%d   |   WALLET $%d" % [prefix, int(record.get("best", 0)), int(record.get("wallet", 0))]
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
