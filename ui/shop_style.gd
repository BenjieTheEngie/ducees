extends RefCounted

## A common system for the menu, locker and receipts.
const INK := Color("132f39")
const NAVY := Color("103643")
const SEA := Color("096a69")
const JADE := Color("38bf9f")
const MINT := Color("d2efe1")
const CREAM := Color("fff6df")
const PAPER := Color("fffcf3")
const GOLD := Color("ffcb48")
const RED := Color("cd493f")
const FOG := Color("536d6e")
const LINE := Color("d6e0d5")


static var _fonts := {}


static func font(weight := 800, italic := false) -> Font:
	var key := weight + (1 if italic else 0)
	if _fonts.has(key):
		return _fonts[key]
	var result := SystemFont.new()
	result.font_names = PackedStringArray(["Arial", "Liberation Sans", "DejaVu Sans"])
	result.font_weight = weight
	result.font_italic = italic
	_fonts[key] = result
	return result


static func frame(color: Color, radius := 12, outline := Color.TRANSPARENT, border := 0, lift := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(radius)
	s.set_border_width_all(border)
	s.border_color = outline
	s.shadow_color = Color(0.04, 0.14, 0.17, 0.22)
	s.shadow_size = 1 if lift > 0 else 0
	s.shadow_offset = Vector2(0, lift)
	return s


static func rect(c: Control, x: float, y: float, w: float, h: float) -> void:
	c.position = Vector2(x, y)
	c.size = Vector2(w, h)


static func panel(parent: Node, pos: Rect2, color: Color, radius := 12, line := Color.TRANSPARENT, border := 0, lift := 0) -> Panel:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", frame(color, radius, line, border, lift))
	parent.add_child(p)
	p.position = pos.position
	p.size = pos.size
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


static func label(parent: Node, value: String, pos: Rect2, px: int, color := INK, align := HORIZONTAL_ALIGNMENT_LEFT, weight := 800) -> Label:
	var l := Label.new()
	parent.add_child(l)
	l.text = value
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_color_override("font_color", color)
	l.add_theme_font_override("font", font(weight))
	l.add_theme_font_size_override("font_size", px)
	l.position = pos.position
	l.size = pos.size
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func paint(btn: Button, bg: Color, fg: Color, px := 18, lift := 3, line := Color.TRANSPARENT, border := 0) -> void:
	btn.add_theme_font_override("font", font())
	btn.add_theme_font_size_override("font_size", px)
	for key in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
		btn.add_theme_color_override(key, fg)
	btn.add_theme_color_override("font_disabled_color", FOG)
	btn.add_theme_stylebox_override("normal", frame(bg, 11, line, border, lift))
	btn.add_theme_stylebox_override("hover", frame(bg.lerp(GOLD, 0.19), 11, line, border, lift))
	btn.add_theme_stylebox_override("pressed", frame(bg.darkened(0.08), 11, line, border))
	btn.add_theme_stylebox_override("disabled", frame(LINE))
	var focus := frame(Color.TRANSPARENT, 11, Color("f0902d"), 3)
	focus.draw_center = false
	btn.add_theme_stylebox_override("focus", focus)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


static func button(parent: Node, value: String, pos: Rect2, callback: Callable, bg := PAPER, fg := INK, px := 18, lift := 3) -> Button:
	var btn := Button.new()
	parent.add_child(btn)
	btn.text = value
	paint(btn, bg, fg, px, lift)
	btn.position = pos.position
	btn.size = pos.size
	btn.pressed.connect(callback)
	return btn
