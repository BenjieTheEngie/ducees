extends Control

@export_file("*.tscn") var main_menu_path: String = "res://ui/main_menu.tscn"

@onready var menu_button: Button = $CenterContainer/EndContent/MenuButton


func _ready() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	menu_button.pressed.connect(_on_menu_pressed)
	menu_button.grab_focus()


func _on_menu_pressed() -> void:
	get_tree().change_scene_to_file(main_menu_path)
