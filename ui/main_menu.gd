extends Control

const Rules = preload("res://game/round_rules.gd")
const Records = preload("res://game/round_records.gd")

@export_file("*.tscn") var game_scene_path: String = "res://store/StoreGame.tscn"

@onready var mode_option: OptionButton = $CenterContainer/MenuContent/ModeOption
@onready var best_label: Label = $CenterContainer/MenuContent/BestTime
@onready var play_button: Button = $CenterContainer/MenuContent/PlayButton
@onready var quit_button: Button = $CenterContainer/MenuContent/QuitButton


func _ready() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	mode_option.clear()
	for i in range(Rules.MODE_NAMES.size()):
		mode_option.add_item("%s - %d items" % [Rules.mode_name(i), Rules.item_count(i)], i)
	var selected: int = Rules.valid_mode(int(get_tree().get_meta(Rules.MODE_META, Rules.DEFAULT_MODE)))
	mode_option.select(selected)
	mode_option.item_selected.connect(_update_best)
	_update_best(selected)
	play_button.pressed.connect(_on_play_pressed)
	quit_button.pressed.connect(_on_quit_pressed)
	play_button.grab_focus()


func _update_best(index: int) -> void:
	var best: int = Records.best_time(index)
	best_label.text = "PERSONAL BEST: " + (Rules.format_time(best) if best > 0 else "No completed run")


func _on_play_pressed() -> void:
	if not ResourceLoader.exists(game_scene_path):
		push_error("Cannot find shopping scene: " + game_scene_path)
		return
	get_tree().set_meta(Rules.MODE_META, Rules.valid_mode(mode_option.selected))
	var error: Error = get_tree().change_scene_to_file(game_scene_path)
	if error != OK:
		push_error("Failed to load shopping scene: %s (error %d)" % [game_scene_path, error])


func _on_quit_pressed() -> void:
	get_tree().quit()
