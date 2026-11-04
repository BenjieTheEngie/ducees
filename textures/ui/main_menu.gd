extends Control

## The game scene in the current Quackers branch is in the project root.
## If you placed it in prototype/, change this path in the Inspector.
@export_file("*.tscn") var game_scene_path: String = "res://shopping_prototype.tscn"

@onready var play_button: Button = $CenterContainer/MenuContent/PlayButton
@onready var quit_button: Button = $CenterContainer/MenuContent/QuitButton


func _ready() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	play_button.pressed.connect(_on_play_pressed)
	quit_button.pressed.connect(_on_quit_pressed)
	play_button.grab_focus()


func _on_play_pressed() -> void:
	if not ResourceLoader.exists(game_scene_path):
		push_error("Cannot find shopping scene: " + game_scene_path)
		return
	get_tree().change_scene_to_file(game_scene_path)


func _on_quit_pressed() -> void:
	get_tree().quit()
