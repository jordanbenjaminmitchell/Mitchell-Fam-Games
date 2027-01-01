class_name PowerSlide
extends VSlider
## How hard to hit: a tall bar that a thumb can push. Green is soft, red is full.
var font: Font
func _init() -> void:
	min_value = 0.02
	max_value = 1.0
	step = 0.01
	focus_mode = Control.FOCUS_NONE
	custom_minimum_size = Vector2(0, 120)
	for n in ["slider", "grabber_area", "grabber_area_highlight"]: add_theme_stylebox_override(n, StyleBoxEmpty.new())
	for n in ["grabber", "grabber_highlight", "grabber_disabled"]: add_theme_icon_override(n, PocketPaper.draw_icon(8, 24, func(_p): return Color(0, 0, 0, 0)))
	value_changed.connect(func(_v): queue_redraw())
func _draw() -> void:
	var r := Rect2(Vector2(4, 4), size - Vector2(8, 8))
	draw_rect(Rect2(r.position + Vector2(1, 4), r.size), Color(0.13, 0.09, 0.12, 0.28))
	draw_rect(r, Color("d8caa8"))
	var part := ratio
	var n := 14
	for i in n:
		var at := (i + 0.5) / n
		var h := r.size.y / n
		var b := Rect2(r.position + Vector2(5, r.size.y - (i + 1) * h + 2), Vector2(r.size.x - 10, h - 4))
		var c := Color("4e7f4b").lerp(Color("e9b23b"), clampf(at * 2, 0, 1)).lerp(Color("c4472d"), clampf(at * 2 - 1, 0, 1))
		draw_rect(b, c if at <= part + 0.03 else Color(0.2, 0.13, 0.08, 0.13))
	var y := r.position.y + r.size.y * (1 - part)
	y = clampf(y, r.position.y + 21, r.end.y - 21)
	PocketPaper.tag(self, Rect2(r.position.x + 3, y - 18, r.size.x - 6, 36), Color(0.5, 0.7, 0.9))
	if font: draw_string(font, Vector2(r.position.x, y + 8), "%d%%" % roundi(value * 100), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 23, PocketPaper.INK)
