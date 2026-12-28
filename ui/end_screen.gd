extends Control

@export_file("*.tscn") var main_menu_path: String = "res://ui/main_menu.tscn"

@onready var menu_button: Button = $CenterContainer/EndContent/MenuButton
@onready var subtitle: Label = $CenterContainer/EndContent/Subtitle

const RESULT_META: StringName = &"duckees_round_result"


func _ready() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if get_tree().has_meta(RESULT_META):
		var result: Dictionary = get_tree().get_meta(RESULT_META)
		subtitle.text = "Completion time: %s\nGroceries collected: %d/%d" % [
			str(result.get("time_text", "--:--.-")),
			int(result.get("collected", 0)),
			int(result.get("required", 0))
		]
		get_tree().remove_meta(RESULT_META)
	menu_button.pressed.connect(_on_menu_pressed)
	menu_button.grab_focus()


func _on_menu_pressed() -> void:
	get_tree().change_scene_to_file(main_menu_path)
