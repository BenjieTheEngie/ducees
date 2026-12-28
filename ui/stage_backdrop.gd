extends Control

## Illustrated backdrop built at native canvas resolution.
const S = preload("res://ui/shop_style.gd")
var zoomed := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func _oval(center: Vector2, dims: Vector2, color: Color) -> void:
	var pts := PackedVector2Array()
	for i in range(96):
		pts.append(center + Vector2.from_angle(TAU * i / 96.0) * dims)
	draw_colored_polygon(pts, color)


func _shine(center: Vector2, span: float, color: Color) -> void:
	var pts := PackedVector2Array()
	for i in range(8):
		var v := Vector2(cos(i * TAU / 8), sin(i * TAU / 8))
		pts.append(center + v * (span if i % 2 == 0 else span * 0.28) * Vector2(0.77, 1))
	draw_colored_polygon(pts, color)


func _draw() -> void:
	var w := size.x
	var h := size.y
	draw_style_box(S.frame(Color("0c605f"), 24), Rect2(0, 0, w, h))
	var center := Vector2(w * 0.5, h * 0.447)
	var r := minf(w * 0.465, h * 0.451)
	draw_circle(center, r, Color("127473"), true, -1, true)
	draw_circle(center, r * 0.86, Color("21877e"), true, -1, true)
	for i in range(19):
		var a := TAU * float(i) / 19.0
		var p := Vector2.from_angle(a) * r * 0.838
		draw_line(center + p * 0.71, center + p, Color("299083"), 3.0, true)
	for v in [Vector3(0.155, 0.26, 13), Vector3(0.829, 0.328, 19), Vector3(0.24, 0.16, 5), Vector3(0.77, 0.167, 7), Vector3(0.18, 0.657, 7), Vector3(0.87, 0.59, 9)]:
		_shine(Vector2(w * v.x, h * v.y), v.z, S.GOLD if v.z > 9 else S.MINT)
	if not zoomed:
		var pad := Vector2(w * 0.5, h * 0.851)
		var rx := minf(w * 0.397, h * 0.305)
		_oval(pad + Vector2(0, 14), Vector2(rx + 5, 30), Color("0a4043"))
		_oval(pad + Vector2(0, 8), Vector2(rx, 29), Color("cf8433"))
		_oval(pad, Vector2(rx, 29), S.GOLD)
		_oval(pad, Vector2(rx - 8, 23), Color("ffe18c"))
		_oval(pad + Vector2(0, -1), Vector2(rx * 0.67, 13), Color("d89e47"))
