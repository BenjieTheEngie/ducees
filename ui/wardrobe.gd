extends Control

const Phone = preload("res://ui/phone_controls.gd")

const S = preload("res://ui/shop_style.gd")
const Stage = preload("res://ui/turntable.gd")
const Backdrop = preload("res://ui/stage_backdrop.gd")
const Closet = preload("res://game/wardrobe.gd")
const Records = preload("res://game/match_records.gd")
const Sounds = preload("res://game/sound_cues.gd")
const MENU := "res://ui/main_menu.tscn"
const PAGE_SIZE := 8
var records_path := Records.PATH
var state: Dictionary
var preview: Dictionary
var category := "hat"
var page := 0
var _root: Control
var _stage: Stage
var _background: Backdrop
var _title: Label
var _flavor: Label
var _wallet: Label
var _pin: Button
var _goal: Button
var _balance: Label
var _wearing: Label
var _collection: Label
var _pager: Label
var _buy: Button
var _reset: Button
var _zoom: Button
var _shopper: Button
var _tabs: Dictionary = {}
var _cells: Array[Dictionary] = []
var _page_buttons: Array[Button] = []
var _receipt: ColorRect
var _receipt_text: Label
var _receipt_confirm: Button
var _quoted_cost := -1
var _audio: AudioStreamPlayer


func _ready() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	state = Closet.profile(records_path)
	preview = state.look.duplicate()
	page = int(Closet.HATS.keys().find(preview.hat) / float(PAGE_SIZE))
	var bg := ColorRect.new()
	bg.color = S.CREAM
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root = Control.new()
	_root.size = Vector2(1152, 648)
	add_child(_root)
	resized.connect(_resize)
	_resize()
	_audio = AudioStreamPlayer.new()
	_audio.volume_db = -13.0
	add_child(_audio)
	_build()
	_refresh()
	_cells[0].button.grab_focus()


func _resize() -> void:
	var factor := minf(size.x / 1152.0, size.y / 648.0)
	_root.scale = Vector2.ONE * factor
	_root.position = (size - _root.size * factor) * 0.5


func _build() -> void:
	var back := S.button(_root, "‹   Menu", Rect2(28, 22, 116, 45), _back, S.INK, S.PAPER)
	back.name = "Menu"
	S.label(_root, "Locker room", Rect2(163, 15, 300, 57), 36)
	_goal = S.button(_root, "", Rect2(436, 23, 279, 40), _go_to_goal, S.MINT, S.SEA, 16)
	_goal.name = "PinnedGoal"
	_collection = S.label(_root, "", Rect2(720, 22, 202, 45), 17, S.FOG, HORIZONTAL_ALIGNMENT_RIGHT)
	S.panel(_root, Rect2(941, 19, 183, 48), S.GOLD, 14)
	_wallet = S.label(_root, "", Rect2(947, 19, 171, 48), 21, S.INK, HORIZONTAL_ALIGNMENT_CENTER)
	_background = Backdrop.new()
	_root.add_child(_background)
	S.rect(_background, 28, 89, 380, 464)
	_stage = Stage.new()
	_root.add_child(_stage)
	S.rect(_stage, 28, 91, 380, 443)
	S.panel(_root, Rect2(37, 509, 362, 36), Color("0c605f"), 8)
	_wearing = S.label(_root, "", Rect2(30, 511, 376, 32), 15, S.PAPER, HORIZONTAL_ALIGNMENT_CENTER)
	S.button(_root, "‹", Rect2(28, 569, 55, 48), _rotate.bind(-0.52), S.SEA, S.PAPER, 32)
	S.button(_root, "›", Rect2(352, 569, 56, 48), _rotate.bind(0.52), S.SEA, S.PAPER, 32)
	_zoom = S.button(_root, "Zoom in", Rect2(91, 569, 108, 48), _toggle_zoom, S.MINT, S.INK, 17)
	_shopper = S.button(_root, "", Rect2(207, 569, 137, 48), _swap, S.GOLD, S.INK, 16)
	_tabs.hat = S.button(_root, "Hats", Rect2(436, 89, 150, 44), _tab.bind("hat"))
	_tabs.outfit = S.button(_root, "Uniforms", Rect2(597, 89, 150, 44), _tab.bind("outfit"))
	_tabs.skin = S.button(_root, "Blasters", Rect2(758, 89, 127, 44), _tab.bind("skin"))
	_pager = S.label(_root, "", Rect2(946, 88, 111, 44), 17, S.FOG, HORIZONTAL_ALIGNMENT_CENTER)
	_page_buttons.append(S.button(_root, "‹", Rect2(895, 88, 47, 44), _page.bind(-1), S.PAPER, S.INK, 29))
	_page_buttons.append(S.button(_root, "›", Rect2(1062, 88, 47, 44), _page.bind(1), S.PAPER, S.INK, 29))
	for i in range(PAGE_SIZE):
		var bounds := Rect2(436 + (i % 4) * 175, 151 + floori(i / 4.0) * 154, 163, 141)
		var btn := S.button(_root, "", bounds, _select.bind(i))
		btn.name = "Item%d" % i
		var thumb := Stage.new()
		btn.add_child(thumb)
		S.rect(thumb, 13, 8, 137, 76)
		var title := S.label(btn, "", Rect2(1, 85, 161, 25), 17, S.INK, HORIZONTAL_ALIGNMENT_CENTER)
		var price := S.label(btn, "", Rect2(2, 109, 159, 23), 15, S.SEA, HORIZONTAL_ALIGNMENT_CENTER)
		_cells.append({"button": btn, "thumb": thumb, "title": title, "price": price, "id": ""})
	_title = S.label(_root, "", Rect2(437, 461, 469, 37), 29)
	_pin = S.button(_root, "", Rect2(937, 460, 187, 35), _pin_item, S.SEA, S.PAPER, 16)
	_pin.name = "Track"
	_flavor = S.label(_root, "", Rect2(438, 501, 683, 27), 17, S.FOG, HORIZONTAL_ALIGNMENT_LEFT, 500)
	_balance = S.label(_root, "", Rect2(438, 534, 681, 26), 16, S.SEA)
	_reset = S.button(_root, "Reset", Rect2(436, 570, 139, 47), _restore, S.PAPER, S.INK, 18)
	_buy = S.button(_root, "", Rect2(590, 570, 534, 47), _action, S.GOLD, S.INK, 20)
	_buy.name = "Equip"
	_build_receipt()


func _build_receipt() -> void:
	_receipt = ColorRect.new()
	_receipt.color = Color(0.025, 0.1, 0.14, 0.74)
	_root.add_child(_receipt)
	_receipt.size = _root.size
	var ticket := S.panel(_receipt, Rect2(348, 134, 456, 380), S.PAPER, 19, S.INK, 3, 5)
	S.label(ticket, "Confirm purchase", Rect2(29, 22, 398, 49), 30)
	_receipt_text = S.label(ticket, "", Rect2(30, 80, 396, 194), 20)
	_receipt_text.add_theme_constant_override("line_spacing", 7)
	var cancel := S.button(ticket, "Cancel", Rect2(28, 295, 137, 52), _cancel, S.MINT)
	_receipt_confirm = S.button(ticket, "Buy & equip", Rect2(181, 295, 247, 52), _commit, S.GOLD)
	for btn in [cancel, _receipt_confirm]:
		var other: Button = cancel if btn == _receipt_confirm else _receipt_confirm
		btn.focus_next = btn.get_path_to(other)
		btn.focus_previous = btn.get_path_to(other)
		for side in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]:
			btn.set_focus_neighbor(side, btn.get_path_to(other))
	_receipt.hide()


func _page(delta: int) -> void:
	page = posmod(page + delta, 2)
	_refresh()


func _tab(slot: String) -> void:
	category = slot
	page = 0 if category != "hat" else floori(Closet.HATS.keys().find(preview.hat) / 8.0)
	_refresh()


func _select(index: int) -> void:
	if category == "skin" and _cells[index].id == Closet.DEFAULT_SKIN:
		preview.erase("skin")
	else:
		preview[category] = _cells[index].id
	_refresh()


func _restore() -> void:
	preview = state.look.duplicate()
	_tab(category)


func _rotate(by: float) -> void:
	_stage.spin(by)


func _toggle_zoom() -> void:
	_stage.toggle_zoom()
	_stage.size.y = 418 if _stage.zoomed else 443
	_background.zoomed = _stage.zoomed
	_background.queue_redraw()
	_zoom.text = "Full body" if _stage.zoomed else "Zoom in"


func _pin_item() -> void:
	if _receipt.visible or not _pin.visible:
		return
	var key: String = preview.get(category, Closet.DEFAULT_SKIN)
	var clear: bool = state.goal == key
	var saved := Closet.pin("" if clear else key, records_path)
	state = Closet.profile(records_path)
	_refresh("" if saved else "Could not save the locker goal.")


func _go_to_goal() -> void:
	if _receipt.visible or state.goal.is_empty():
		return
	preview = state.look.duplicate()
	var slot := "hat" if Closet.HATS.has(state.goal) else ("skin" if Closet.SKINS.has(state.goal) else "outfit")
	preview[slot] = state.goal
	_tab(slot)


func _swap() -> void:
	if preview.get("female", false):
		preview.erase("female")
	else:
		preview["female"] = true
	_refresh("Choose Equip look to save your shopper.")


func _refresh(message := "") -> void:
	_shopper.text = "‹   Female   ›" if preview.get("female", false) else "‹   Male   ›"
	var skin: String = preview.get("skin", Closet.DEFAULT_SKIN)
	if category == "skin":
		_stage.show_blaster(skin)
	else:
		_stage.present(preview)
	_shopper.disabled = category == "skin"
	_wallet.text = "Wallet   " + Closet.cash(state.wallet)
	_goal.visible = not state.goal.is_empty()
	if _goal.visible:
		var target: Array = Closet.HATS[state.goal] if Closet.HATS.has(state.goal) else (Closet.SKINS[state.goal] if Closet.SKINS.has(state.goal) else Closet.OUTFITS[state.goal])
		_goal.text = "Goal    /    " + str(target[0])
	_pin.visible = state.readable and not state.owned.has(preview.get(category, Closet.DEFAULT_SKIN))
	_pin.text = "Unpin goal" if state.goal == preview.get(category, Closet.DEFAULT_SKIN) else ("Track hat" if category == "hat" else ("Track finish" if category == "skin" else "Track uniform"))
	_collection.text = "%d of %d owned" % [state.owned.size(), Closet.HATS.size() + Closet.OUTFITS.size() + Closet.SKINS.size()]
	_wearing.text = "%s   /   %s" % [Closet.HATS[preview.hat][0], Closet.OUTFITS[preview.outfit][0]]
	if category == "skin":
		_wearing.text = "QUACK BLASTER    /    " + Closet.SKINS[skin][0]
	var catalog: Dictionary = {"hat": Closet.HATS, "outfit": Closet.OUTFITS, "skin": Closet.SKINS}[category]
	for key in _tabs:
		S.paint(_tabs[key], S.INK if key == category else S.PAPER, S.PAPER if key == category else S.INK)
	_pager.text = "%d  /  2" % (page + 1) if category == "hat" else ""
	for btn in _page_buttons:
		btn.visible = category == "hat"
	for i in range(PAGE_SIZE):
		var cell := _cells[i]
		var id: String = catalog.keys()[page * PAGE_SIZE + i]
		var selected: bool = preview.get(category, Closet.DEFAULT_SKIN) == id
		var worn: bool = state.look.get(category, Closet.DEFAULT_SKIN) == id
		var owned: bool = state.owned.has(id)
		if cell.id != id:
			cell.id = id
			cell.thumb.thumbnail(id, category == "outfit")
		cell.title.text = catalog[id][0]
		cell.price.text = "Equipped" if worn else ("Owned" if owned else Closet.cash(catalog[id][1]))
		cell.price.add_theme_color_override("font_color", S.SEA if owned else S.FOG)
		S.paint(cell.button, S.MINT if selected else S.PAPER, S.INK, 17, 3, S.SEA if selected else S.LINE, 3 if selected else 1)
	_title.text = catalog[preview.get(category, Closet.DEFAULT_SKIN)][0]
	_flavor.text = catalog[preview.get(category, Closet.DEFAULT_SKIN)][2]
	var cost := Closet.price(preview.hat, preview.outfit, state.owned, preview.get("skin", Closet.DEFAULT_SKIN))
	var changed: bool = preview != state.look
	_buy.disabled = not state.readable or not changed or state.wallet < cost
	_reset.disabled = not changed
	_buy.text = "Equipped" if not changed else ("Equip look" if cost == 0 else "Buy & equip   •   " + Closet.cash(cost))
	_balance.text = "Swipe the preview to rotate." if Phone.enabled() else "Drag the preview to rotate.  Q / E turn the view."
	if not state.readable:
		_balance.text = "Could not read your save. Purchases disabled."
	elif cost > state.wallet:
		_balance.text = "Full look    /    %s to go    /    %d%% saved" % [Closet.cash(cost - state.wallet), floori(100.0 * state.wallet / cost)]
	elif cost > 0:
		_balance.text = "Your balance after purchase will be %s." % Closet.cash(state.wallet - cost)
	elif changed:
		_balance.text = "All pieces are in your locker."
	if not message.is_empty():
		_balance.text = message


func _action() -> void:
	if _buy.disabled or _receipt.visible:
		return
	_quoted_cost = Closet.price(preview.hat, preview.outfit, state.owned, preview.get("skin", Closet.DEFAULT_SKIN))
	if _quoted_cost == 0:
		_commit()
		return
	var lines := PackedStringArray()
	for row in [[preview.hat, Closet.HATS], [preview.outfit, Closet.OUTFITS], [preview.get("skin", Closet.DEFAULT_SKIN), Closet.SKINS]]:
		var entry: Array = row[1][row[0]]
		lines.append("%s    %s" % [entry[0], "Owned" if state.owned.has(row[0]) else Closet.cash(entry[1])])
	lines.append("Total   " + Closet.cash(_quoted_cost))
	lines.append("Wallet   %s   →   %s" % [Closet.cash(state.wallet), Closet.cash(state.wallet - _quoted_cost)])
	_receipt_text.text = "\n".join(lines)
	_receipt.show()
	_receipt_confirm.grab_focus()


func _commit() -> void:
	if _quoted_cost < 0:
		return
	var result := Closet.apply(preview.hat, preview.outfit, _quoted_cost, records_path, preview.get("female", false), preview.get("skin", Closet.DEFAULT_SKIN))
	_quoted_cost = -1
	_receipt.hide()
	state = Closet.profile(records_path)
	_audio.stream = Sounds.pickup_sound() if result.ok else Sounds.denied_sound()
	_audio.play()
	_refresh("Look saved. Ready for your next shift!" if result.ok else result.message)
	_cells[0].button.grab_focus()


func _cancel() -> void:
	_receipt.hide()
	_quoted_cost = -1
	_buy.grab_focus()


func _back() -> void:
	if _receipt.visible:
		_cancel()
	else:
		get_tree().change_scene_to_file(MENU)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_back()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo and not _receipt.visible:
		if event.physical_keycode in [KEY_Q, KEY_E]:
			_rotate(0.52 if event.physical_keycode == KEY_E else -0.52)
