extends CanvasLayer

const Phone = preload("res://ui/phone_controls.gd")

## Local-only pause overlay. CanvasLayer processes input even when the tree
## is paused, and the round manager excludes the pause duration from results.
@onready var overlay: Control = $Overlay
@onready var resume_button: Button = $Overlay/Center/Buttons/Resume
@onready var restart_button: Button = $Overlay/Center/Buttons/Restart
@onready var menu_button: Button = $Overlay/Center/Buttons/MainMenu


func _ready() -> void:
	add_to_group("pause_controller")
	process_mode = Node.PROCESS_MODE_ALWAYS
	overlay.hide()
	if Phone.enabled():
		$Overlay/Center/Buttons/Controls.text = "Slide to drive. Push up past the ring to sprint.\nSwipe to aim. Tap Quack to clear a lane."
		for button in [resume_button,restart_button,menu_button]:
			button.custom_minimum_size.y = 76
	resume_button.pressed.connect(_resume)
	restart_button.pressed.connect(_restart)
	menu_button.pressed.connect(_main_menu)


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED] and is_node_ready() and Phone.enabled() and not get_tree().paused:
		_pause()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and not event.is_echo():
		var manager: Node = get_tree().get_first_node_in_group("shopping_round")
		if manager != null and bool(manager.get("finished")):
			return
		if get_tree().paused:
			_resume()
		else:
			_pause()
		get_viewport().set_input_as_handled()


func _set_clock_pause(paused: bool) -> void:
	var manager: Node = get_tree().get_first_node_in_group("shopping_round")
	if manager != null and manager.has_method("set_round_paused"):
		manager.set_round_paused(paused)


func _pause() -> void:
	_set_clock_pause(true)
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	overlay.show()
	resume_button.grab_focus()


func _resume() -> void:
	overlay.hide()
	_set_clock_pause(false)
	get_tree().paused = false
	if not Phone.enabled():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _restart() -> void:
	get_tree().paused = false
	var error: Error = get_tree().reload_current_scene()
	if error != OK:
		get_tree().paused = true
		push_error("Cannot restart round: %d" % error)


func _main_menu() -> void:
	get_tree().paused = false
	var error: Error = get_tree().change_scene_to_file("res://ui/main_menu.tscn")
	if error != OK:
		get_tree().paused = true
		push_error("Cannot return to main menu: %d" % error)
