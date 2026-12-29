extends Control

const Phone = preload("res://ui/phone_controls.gd")

const Closet = preload("res://game/wardrobe.gd")
const Stage = preload("res://ui/turntable.gd")
const S = preload("res://ui/shop_style.gd")
const Backdrop = preload("res://ui/stage_backdrop.gd")
const Rules = preload("res://game/round_rules.gd")
const Records = preload("res://game/round_records.gd")
const MatchRecords = preload("res://game/match_records.gd")

@export_file("*.tscn") var game_scene_path: String = "res://store/StoreGame.tscn"

@onready var mode_option: OptionButton = $CenterContainer/MenuContent/ModeOption
@onready var best_label: Label = $CenterContainer/MenuContent/BestTime
@onready var play_button: Button = $CenterContainer/MenuContent/PlayButton
@onready var practice_button: Button = $CenterContainer/MenuContent/PracticeButton
@onready var multiplayer_button: Button = $CenterContainer/MenuContent/MultiplayerButton
@onready var quit_button: Button = $CenterContainer/MenuContent/QuitButton


func _ready() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().set_meta("van_rally", false)
	mode_option.clear()
	for i in range(Rules.MODE_NAMES.size()):
		mode_option.add_item("%s - %d items" % [Rules.mode_name(i), Rules.item_count(i)], i)
	var selected: int = Rules.valid_mode(int(get_tree().get_meta(Rules.MODE_META, Rules.DEFAULT_MODE)))
	mode_option.select(selected)
	mode_option.item_selected.connect(_update_best)
	_design()
	_update_best(selected)
	play_button.pressed.connect(_on_play_pressed)
	practice_button.pressed.connect(_on_practice_pressed)
	multiplayer_button.pressed.connect(_on_multiplayer_pressed)
	quit_button.pressed.connect(_on_quit_pressed)
	play_button.grab_focus()


func _update_best(index: int) -> void:
	var best: int = Records.best_time(index)
	var stats: Dictionary = MatchRecords.summary(index)
	best_label.text = "Solo best   $%d      Party best   $%d      Practice   %s" % [
		int(stats.best), int(stats.party_best), Rules.format_time(best) if best > 0 else "--:--.-"
	]


	if OS.has_feature("web") or OS.get_cmdline_user_args().has("--phone"):
		best_label.text = "Best   $%d      Practice   %s" % [int(stats.best),Rules.format_time(best) if best > 0 else "--:--.-"]


func _resize() -> void:
	var factor := minf(size.x / 1152.0, size.y / 648.0)
	$CenterContainer.scale = Vector2.ONE * factor
	$CenterContainer.position = (size - Vector2(1152, 648) * factor) * 0.5


func _design() -> void:
	var ui := $CenterContainer/MenuContent
	resized.connect(_resize)
	_resize()
	var profile := Closet.profile()
	var look: Dictionary = profile.look
	var bg := Backdrop.new()
	ui.add_child(bg)
	S.rect(bg, 612, 32, 506, 583)
	var stage := Stage.new()
	ui.add_child(stage)
	S.rect(stage, 620, 31, 490, 563)
	stage.present(look)
	S.label(ui, "%s   /   %s" % [Closet.HATS[look.hat][0], Closet.OUTFITS[look.outfit][0]], Rect2(620, 563, 490, 37), 18, S.PAPER, HORIZONTAL_ALIGNMENT_CENTER)
	var word := S.label(ui, "DUCKEES", Rect2(61, 38, 530, 109), 98, S.INK)
	word.add_theme_font_override("font", S.font(900, true))
	word.add_theme_color_override("font_shadow_color", S.GOLD)
	word.add_theme_constant_override("shadow_offset_x", 1)
	word.add_theme_constant_override("shadow_offset_y", 5)
	for i in range(3):
		S.panel(ui, Rect2(69 + i * 161, 157, 156, 9), [S.RED, S.GOLD, S.SEA][i], 5)
	S.label(ui, "Fill the cart. Beat the clock. Get paid.", Rect2(68, 176, 495, 36), 23, S.SEA)
	var branch := OptionButton.new()
	branch.name = "Branch"
	branch.alignment = HORIZONTAL_ALIGNMENT_CENTER
	ui.add_child(branch)
	for label in ["Market  •  8 aisles", "Harbor  •  12 aisles", "Depot  •  16 aisles"]:
		branch.add_item(label)
	branch.select(clampi(int(get_tree().get_meta("branch", 0)), 0, 2))
	branch.item_selected.connect(func(i: int): get_tree().set_meta("branch", i))
	S.paint(branch, S.PAPER, S.INK, 17, 2, S.LINE, 1)
	S.rect(branch, 68, 236, 235, 48)
	S.paint(mode_option, S.PAPER, S.INK, 16, 2, S.LINE, 1)
	mode_option.alignment = HORIZONTAL_ALIGNMENT_CENTER
	S.rect(mode_option, 313, 236, 235, 48)
	S.paint(play_button, S.GOLD, S.INK, 26, 5)
	S.rect(play_button, 68, 301, 480, 66)
	S.paint(practice_button, S.SEA, S.PAPER, 21)
	S.rect(practice_button, 68, 384, 130, 53)
	var rally := S.button(ui, "Van Rally", Rect2(209,384,148,53), _rally, S.INK, S.GOLD, 18)
	rally.name = "VanRally"
	rally.tooltip_text = "Seven solo drives against a rival. No shopping or wallet payouts."
	S.paint(multiplayer_button, S.SEA, S.PAPER, 21)
	S.rect(multiplayer_button, 368, 384, 180, 53)
	var locker := S.button(ui, "Locker room       •       " + Closet.cash(profile.wallet), Rect2(68, 453, 480, 54), _locker, S.INK, S.PAPER, 21)
	locker.name = "LockerButton"
	S.rect(best_label, 69, 520, 481, 38)
	best_label.add_theme_font_override("font", S.font(700))
	best_label.add_theme_font_size_override("font_size", 16)
	best_label.add_theme_color_override("font_color", S.FOG)
	best_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	S.paint(quit_button, S.PAPER, S.INK, 16, 1, S.LINE, 1)
	S.rect(quit_button, 68, 570, 77, 38)
	if Phone.enabled():
		quit_button.hide()
		if OS.has_feature("web") or OS.get_cmdline_user_args().has("--phone"):
			multiplayer_button.hide()
			S.rect(practice_button,68,384,232,56)
			S.rect(rally,315,384,233,56)
		S.label(ui,"Slide to drive   •   Swipe to aim   •   Tap to fire",Rect2(68,557,500,51),19,S.SEA)
		return
	S.label(ui, "W/S drive   A/D steer   Shift sprint   M map   V view", Rect2(159, 566, 410, 46), 15, S.FOG, HORIZONTAL_ALIGNMENT_LEFT, 600)


func _locker() -> void:
	get_tree().set_meta(Rules.MODE_META, Rules.valid_mode(mode_option.selected))
	get_tree().change_scene_to_file("res://ui/wardrobe.tscn")


func _on_play_pressed() -> void:
	_start_game(false)


func _rally() -> void:
	get_tree().set_meta("van_rally", true)
	_start_game(false)


func _on_practice_pressed() -> void:
	_start_game(true)


func _start_game(practice: bool) -> void:
	if not ResourceLoader.exists(game_scene_path):
		push_error("Cannot find shopping scene: " + game_scene_path)
		return
	get_tree().set_meta(Rules.MODE_META, Rules.valid_mode(mode_option.selected))
	get_tree().set_meta(Rules.PRACTICE_META, practice)
	var error: Error = get_tree().change_scene_to_file(game_scene_path)
	if error != OK:
		push_error("Failed to load shopping scene: %s (error %d)" % [game_scene_path, error])


func _on_multiplayer_pressed() -> void:
	var error: Error = get_tree().change_scene_to_file("res://network/NetworkGame.tscn")
	if error != OK:
		push_error("Cannot open party lobby: %d" % error)


func _on_quit_pressed() -> void:
	get_tree().quit()
