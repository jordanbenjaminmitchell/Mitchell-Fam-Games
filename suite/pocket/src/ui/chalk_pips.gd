class_name ChalkPips
extends Control
## Little blue chalk cubes: one per shot you have left (a number above 12).

var count := 3
var max_count := 3
var flash := 0.0
var font: Font
var words: Font


func _ready() -> void:
	custom_minimum_size = Vector2(140, 30)
	mouse_filter = Control.MOUSE_FILTER_PASS   # hover for the Chalk tooltip


func set_count(c: int, m: int) -> void:
	if c < count:
		flash = 1.0
	count = c
	max_count = maxi(m, c)
	queue_redraw()


func _process(delta: float) -> void:
	if flash > 0.0:
		flash = maxf(0.0, flash - delta * 2.0)
		queue_redraw()


func _draw() -> void:
	if font == null or words == null: return
	var col := PocketPaper.ink(Color(0.3, 0.55, 0.95)).lerp(Color("c4472d"), 1.0 if count <= 2 else flash)
	draw_string(words, Vector2(0, 20), "CHALK", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, PocketPaper.SOFT)
	draw_string(words, Vector2(0, 20), "1 shot left" if count == 1 else "%d shots" % count, HORIZONTAL_ALIGNMENT_RIGHT, size.x, 18, col)
	# One cube for every shot. They close up when there are many
	var n := maxi(max_count, 1)
	var rows := 1 if n <= 8 else 2
	var cols := ceili(n / float(rows))
	var side := minf(minf(28.0, size.x / cols - 4.0), (size.y - 30.0) / rows - 3.0)
	for i in n:
		var r := Rect2(Vector2((i % cols) * (side + 4.0), 30 + int(i / float(cols)) * (side + 3.0)), Vector2(side, side))
		if i < count:
			draw_rect(Rect2(r.position + Vector2(1, 3), r.size), Color(0.13, 0.09, 0.12, 0.25), true)
			draw_rect(r, Color("2f6f9f") if count > 2 else Color("c4472d"), true)
			draw_rect(Rect2(r.position, Vector2(side, side * 0.32)), Color("6fa9cf") if count > 2 else Color("e88a6a"), true)
		else:
			draw_rect(r, Color(1, 0.3, 0.25, flash) if i == count and flash > 0.0 else Color(0.2, 0.13, 0.08, 0.2), false, 2.0)
