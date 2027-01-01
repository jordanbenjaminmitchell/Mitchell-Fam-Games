class_name ScoreEq
extends Control
## The score of a shot, on one card that stays where it is. The numbers pop up one after the
## other, ding, ding, ding, each a little higher, and under every number is a word or two in
## parentheses that says where it came from. Every sunk ball gets its own row, and with more
## than one ball the last row is the whole shot.

signal piece_added(count: int)
signal finished

const STEP := 0.15          # seconds between two dings
const POP := 0.14           # how long a number takes to pop up
const REST := 0.22          # a breath before the next ball
const HOLD := 1.2           # how long the finished card stays up
const FADE := 0.4
const GAP := 20.0
const F_BIG := 34
const F_CAP := 17
const ROW := 70.0
const MOST := 4             # rows on the card. With more balls the oldest row goes

var font: Font
var cap_font: Font
var sfx: Node
var rows: Array = []        # every row is a list of pieces: {text, cap, col, to, w, born, final}
var queue: Array = []
var bounds := Rect2()       # keep the sum inside this area (the table), if set
var t := 0.0
var next_at := 0.0
var done_at := -1.0
var count := 0
var playing := false
var more := false           # another row is coming, so the card waits
var bolts: Array = []
var bolt_t := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	set_process(false)


## How long a row with these steps takes before the next one can start (for the tally).
static func duration(steps: Array) -> float:
	return (_order(steps).size() + 1) * STEP + REST


## Value pieces first, then Chain bonuses, then the multipliers (Chain, Heat, the rest).
static func _order(steps: Array) -> Array:
	var out: Array = []
	for op in ["=", "+", "+c", "×"]:
		for st in steps:
			if st.op == op:
				out.append(st)
	return out


## Adds a row for one ball. The first one starts a new card.
func play(steps: Array, points: int, first: bool, last: bool, instant := false) -> void:
	if first or not playing:
		rows.clear()
		count = 0
		t = 0.0
	flush()
	bolts.clear()
	modulate.a = 1.0
	playing = true
	more = not last
	done_at = -1.0
	next_at = t
	_new_row()
	for st in _order(steps):
		queue.append(_piece_for(st))
	queue.append({"text": "= %d" % points, "cap": "", "col": Color(1.0, 0.86, 0.35), "final": true})
	if instant:
		flush()
	set_process(true)
	queue_redraw()


## The last row: what all the balls made together.
func total(points: int, instant := false) -> void:
	flush()
	more = false
	done_at = -1.0
	next_at = t
	_new_row()
	queue.append({"text": "= %d" % points, "cap": "whole shot", "col": Color(1.0, 0.86, 0.35), "final": true, "big": true})
	if instant:
		flush()
	set_process(true)


func _new_row() -> void:
	rows.append([])
	while rows.size() > MOST:
		rows.pop_front()


func _piece_for(st: Dictionary) -> Dictionary:
	var v: float = st.v
	var txt := ""
	var col := Color.WHITE
	match st.op:
		"=":
			txt = _num(v)
			col = Color(0.95, 0.95, 0.9)
		"+":
			txt = ("+" if v >= 0.0 else "−") + _num(absf(v))
			col = Color(0.45, 0.9, 1.0)
		"+c":
			txt = "+" + _num(v)
			col = Color(0.35, 1.0, 0.75)
		"×":
			txt = "×" + _num(v)
			col = Color(1.0, 0.55, 0.35) if st.src != "chain" and st.src != "heat" else (Color(0.35, 1.0, 0.75) if st.src == "chain" else Color(1.0, 0.6, 0.2))
	return {"text": txt, "cap": _short(String(st.label)), "col": col}


## One or two words, never more.
static func _short(label: String) -> String:
	var w := label.replace("-", " ").split(" ", false)
	return " ".join(w.slice(0, 2)).to_lower()


static func _num(v: float) -> String:
	if absf(v - roundf(v)) < 0.01:
		return str(int(roundf(v)))
	return ("%.2f" % v).rstrip("0").rstrip(".")


func _add(pc: Dictionary, instant := false) -> void:
	pc["born"] = t - (POP if instant else 0.0)
	rows[-1].append(pc)
	_layout()
	count += 1
	if instant:
		return
	if sfx:
		# Ding, ding, ding: one sound, a step higher every time
		sfx.play("score" if pc.get("final", false) else "tick", 0.75 if pc.get("final", false) else 0.7, pow(1.06, mini(count - 1, 16)))
	piece_added.emit(count)


## Everything that is still waiting shows at once.
func flush() -> void:
	while not queue.is_empty():
		_add(queue.pop_front(), true)


func _size_of(pc: Dictionary) -> int:
	return F_BIG + (12 if pc.get("big", false) else 4 if pc.get("final", false) else 0)


## The rows are centered on the middle of the table, and the card never leaves it.
func _layout() -> void:
	var area := bounds if bounds.has_area() else Rect2(Vector2.ZERO, get_viewport_rect().size)
	var mid := area.get_center()
	for r in rows.size():
		var widths: Array = []
		var wide := -GAP
		var shrink := 1.0
		for pc in rows[r]:
			var w := maxf(font.get_string_size(pc.text, HORIZONTAL_ALIGNMENT_LEFT, -1, _size_of(pc)).x, cap_font.get_string_size("(%s)" % pc.cap, HORIZONTAL_ALIGNMENT_LEFT, -1, F_CAP).x if pc.cap != "" else 0.0)
			widths.append(w)
			wide += w + GAP
		shrink = minf(1.0, (area.size.x - 60.0) / maxf(1.0, wide))
		var x := mid.x - wide * shrink * 0.5
		for i in rows[r].size():
			rows[r][i]["to"] = Vector2(x, mid.y + (r - (rows.size() - 1) * 0.5) * ROW)
			rows[r][i]["w"] = widths[i] * shrink
			rows[r][i]["k"] = shrink
			x += (widths[i] + GAP) * shrink


func _process(delta: float) -> void:
	t += delta
	while playing and t >= next_at and not queue.is_empty():
		_add(queue.pop_front())
		next_at += STEP
	if playing and done_at < 0.0 and queue.is_empty() and not more:
		done_at = t
	if done_at >= 0.0 and t > done_at + HOLD:
		modulate.a = clampf(1.0 - (t - done_at - HOLD) / FADE, 0.0, 1.0)
		if modulate.a <= 0.0:
			playing = false
			set_process(false)
			rows.clear()
			finished.emit()
	bolt_t -= delta
	if count >= 8 and bolt_t <= 0.0:
		bolt_t = 0.05
		_new_bolts()
	queue_redraw()


## Fast-forward: show the whole sum at once.
func finish_now() -> void:
	flush()


func _panel_rect() -> Rect2:
	var r := Rect2()
	var first := true
	for row in rows:
		for pc in row:
			var p: Vector2 = pc.to
			var box := Rect2(p - Vector2(0, 32), Vector2(pc.w, 62))
			r = box if first else r.merge(box)
			first = false
	return r.grow_individual(22, 10, 22, 10)


func _new_bolts() -> void:
	bolts.clear()
	if Fx.minimal_particles:
		return
	var r := _panel_rect()
	for k in 5:
		var side := randi() % 4
		var p := Vector2(randf_range(r.position.x, r.end.x), r.position.y if side == 0 else r.end.y) if side < 2 else Vector2(r.position.x if side == 2 else r.end.x, randf_range(r.position.y, r.end.y))
		var dir := (p - r.get_center()).normalized()
		var pts := PackedVector2Array([p])
		for s in 4:
			p += dir * randf_range(8, 16) + dir.orthogonal() * randf_range(-9, 9)
			pts.append(p)
		bolts.append(pts)


func _draw() -> void:
	if rows.all(func(q): return q.is_empty()):
		return
	var r := _panel_rect()
	# More sheets of paper look out behind it as the sum grows
	var sheets := clampi(count / 3, 0, 4)
	for k in sheets: PocketPaper.tag(self, r.grow(4.0 + (sheets - 1 - k) * 5.0), [Color(1, 0.3, 0.2), Color(1, 0.55, 0.15), Color(1, 0.8, 0.2), Color(0.8, 0.4, 1.0)][k])
	PocketPaper.tag(self, r, Color(1.0, 0.8, 0.2))
	for b in bolts:
		draw_polyline(b, Color("e9b23b"), 5.0, true)
		draw_polyline(b, PocketPaper.CREAM, 2.0, true)
	for row in rows:
		for pc in row:
			var a := clampf((t - float(pc.born)) / POP, 0.0, 1.0)
			var fs := _size_of(pc)
			# It pops up right where it belongs
			var big := 1.0 + (1.0 - a) * 0.55
			var mid: Vector2 = pc.to + Vector2(pc.w * 0.5, 0)
			draw_set_transform(mid, 0.0, Vector2.ONE * big * pc.k)
			var tw := font.get_string_size(pc.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			draw_string(font, Vector2(-tw * 0.5, fs * 0.2), pc.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, PocketPaper.ink(pc.col))
			if pc.cap != "":
				draw_set_transform(mid, 0.0, Vector2.ONE * pc.k)
				var cap := "(%s)" % pc.cap
				var cw := cap_font.get_string_size(cap, HORIZONTAL_ALIGNMENT_LEFT, -1, F_CAP).x
				draw_string(cap_font, Vector2(-cw * 0.5, 27.0), cap, HORIZONTAL_ALIGNMENT_LEFT, -1, F_CAP, PocketPaper.SOFT)
	draw_set_transform(Vector2.ZERO)
