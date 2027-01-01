extends RefCounted
## The cards of Munch Maze. Their rules, pictures and words come from tools/munch_cards.py.
## Every card shows a picture of when it works and what it brings, so nobody has to read.
const Fam := preload("res://scripts/Fam.gd")
const RANKS := [["Common", "4aa39b"], ["Rare", "7a3e5d"], ["Golden", "e9b23b"]]
const PAPER := {star = "", bubble = "", poison = "", snow = "res://art/k_snowball.png", shoes = "res://art/e_shoe.png", jack = "res://art/e_jack.png",
	zoom = "res://art/e_rocket.png", bell = "res://art/e_bell.png", jam = "res://art/e_jam.png", ghost = "res://art/e_ghost.png", coin = "res://art/e_gem.png", rainbow = "res://art/e_rainbow.png"}
const COLORS := {star = "e9b23b", snow = "8fbfe0", shoes = "7a3e5d", jack = "e07a2f", bubble = "6aa5c9", poison = "5f9f3f", zoom = "c4472d", bell = "e9b23b", jam = "b0476a", ghost = "8a7ab8", coin = "4aa39b", rainbow = "e07a8f"}
const PLAIN := {gift = "e_gift", cookie = "e_cookie", cake = "e_cupcake", clock = "e_clock", heart = "e_heart", flag = "e_flag", home = "e_house", snail = "e_snail", bed = "e_bed", shoe = "e_shoe", dizzy = "monster_meadow_dizzy", m = "monster_meadow",
	duck = "e_duck", rabbit = "e_rabbit", turtle = "e_turtle", penguin = "e_penguin", monkey = "e_monkey", cup = "sticker_trophy", left = "e_cookie"}
static var all := {}

static func cards() -> Dictionary:
	if all.is_empty(): all = JSON.parse_string(FileAccess.get_file_as_string("res://data/munch.json"))
	return all

static func found() -> Array: return Save.cfg.get_value("maze", "cards", [])

## Different cards that are not in the hand yet. Later mazes have more rare and golden ones.
static func offer(hand: Array, n: int, level: int, luck: int, hard: bool, rng: RandomNumberGenerator, gold := false) -> Array:
	var out: Array = []
	var deck := cards()
	for i in n:
		var odds := [70.0 - minf(level, 12) * 2.5 - luck * 18, 26.0 + minf(level, 12) * 1.6 + luck * 10, 4.0 + minf(level, 12) * 0.9 + luck * 8]
		var roll: float = rng.randf() * (odds[0] + odds[1] + odds[2])
		var rank: int = 2 if gold and i == 0 else 0 if roll < odds[0] else 1 if roll < odds[0] + odds[1] else 2
		var list: Array = []
		for r in [rank, 1, 0, 2]:
			list = deck.keys().filter(func(c): return int(deck[c].rank) == r and not c in hand and not c in out and (hard or not deck[c].hard))
			if list.size(): break
		if list.is_empty(): break
		out.append(list[rng.randi() % list.size()])
	return out

static func power(q: CanvasItem, kind: String, c: Vector2, r: float, plate := true) -> void:
	if plate:
		q.draw_colored_polygon(Art.snipped(c + Vector2(2, 5), r, 18), Color(0.1, 0.08, 0.12, 0.28))
		q.draw_colored_polygon(Art.snipped(c, r, 18), Art.CREAM)
		q.draw_colored_polygon(Art.snipped(c, r * 0.86, 18), Color(COLORS[kind]).lightened(0.35))
	match kind:
		"star": Art.star(q, c, r * 0.6)
		"bubble":
			q.draw_arc(c, r * 0.5, 0, TAU, 24, Color.WHITE, r * 0.11, true)
			q.draw_arc(c, r * 0.3, 3.5, 4.5, 8, Color.WHITE, r * 0.13, true)
		"poison":
			q.draw_rect(Rect2(c + Vector2(-0.18, -0.72) * r, Vector2(0.36, 0.5) * r), Color("e3eef0"))
			q.draw_rect(Rect2(c + Vector2(-0.24, -0.86) * r, Vector2(0.48, 0.2) * r), Color("8a5a3a"))
			q.draw_colored_polygon(Art.snipped(c + Vector2(0, 0.16) * r, r * 0.56, 18), Color("e3eef0"))
			q.draw_colored_polygon(Art.snipped(c + Vector2(0, 0.2) * r, r * 0.46, 18), Color("5fb52f"))
		_: Fam.fit(q, Fam.pic(PAPER[kind]), c, Vector2(r, r) * 1.3)

static func arrow(q: CanvasItem, c: Vector2, s: float, col := Color("4e7f4b"), turn := 0.0) -> void:
	var p := PackedVector2Array()
	for v in [Vector2(-0.5, -0.17), Vector2(0, -0.17), Vector2(0, -0.44), Vector2(0.5, 0), Vector2(0, 0.44), Vector2(0, 0.17), Vector2(-0.5, 0.17)]: p.append(c + (v * s).rotated(turn))
	q.draw_colored_polygon(p, col)

## One small picture: a thing, and maybe a number or a sign on a scrap of paper in its corner.
static func token(q: CanvasItem, tok: String, c: Vector2, s: float) -> void:
	var what := tok.get_slice(":", 0)
	var sign_ := tok.get_slice(":", 1) if ":" in tok else ""
	var box := Vector2(s, s) * 0.92
	if what[0] == "@": power(q, what.substr(1), c, s * 0.46)
	elif PLAIN.has(what): Fam.fit(q, Art.pic(PLAIN[what]), c, box)
	else: match what:
		"star": Art.star(q, c, s * 0.42)
		"me": Art.number(q, Save.face(), c + Vector2(0, s * 0.44), s * 0.88)
		"go": arrow(q, c, s * 0.62)
		"straight": arrow(q, c, s * 0.9, Color("2f5d8a"))
		"corner":
			var w := s * 0.16
			q.draw_polyline(PackedVector2Array([c + Vector2(-0.36, 0.38) * s, c + Vector2(-0.36, -0.14) * s, c + Vector2(0.08, -0.14) * s]), Color("2f5d8a"), w)
			q.draw_rect(Rect2(c + Vector2(-0.36, -0.14) * s - Vector2(w, w) / 2, Vector2(w, w)), Color("2f5d8a"))
			q.draw_colored_polygon(PackedVector2Array([c + Vector2(0.06, -0.4) * s, c + Vector2(0.44, -0.14) * s, c + Vector2(0.06, 0.12) * s]), Color("2f5d8a"))
		"row":
			for i in 3: Fam.fit(q, Art.pic("e_cookie"), c + Vector2((i - 1) * s * 0.34, s * 0.14), box * 0.36)
			arrow(q, c + Vector2(0.24, -0.22) * s, s * 0.44)
			arrow(q, c + Vector2(-0.24, -0.22) * s, s * 0.44, Color("4e7f4b"), PI)
		"around":
			for i in 6: Fam.fit(q, Art.pic("e_cookie"), c + Vector2.from_angle(TAU * i / 6) * s * 0.35, box * 0.3)
			Art.number(q, Save.face(), c + Vector2(0, s * 0.2), s * 0.42)
		"ice":
			Fam.fit(q, Art.pic("monster_meadow"), c, box * 0.8)
			q.draw_rect(Rect2(c - box * 0.43, box * 0.86), Color(0.72, 0.9, 1.0, 0.62))
			q.draw_line(c + Vector2(-0.3, -0.3) * s, c + Vector2(-0.3, 0.05) * s, Color(1, 1, 1, 0.9), s * 0.05, true)
		"scare":
			Fam.fit(q, Art.pic("monster_meadow_dizzy"), c + Vector2(0.14, 0) * s, box * 0.72)
			for i in 3: q.draw_line(c + Vector2(-0.46, -0.2 + i * 0.2) * s, c + Vector2(-0.24, -0.2 + i * 0.2) * s, Color("2f5d8a"), s * 0.06, true)
		"near":
			Fam.fit(q, Art.pic("monster_meadow"), c - Vector2(0.2, 0) * s, box * 0.62)
			Art.number(q, Save.face(), c + Vector2(0.27, 0.3) * s, s * 0.52)
		"caught":
			Art.number(q, Save.face(), c + Vector2(0, 0.42) * s, s * 0.74)
			for i in 3: Art.star(q, c + Vector2((i - 1) * 0.3, -0.36 if i == 1 else -0.28) * s, s * 0.11)
		"pop":
			for i in 8: q.draw_line(c + Vector2.from_angle(TAU * i / 8) * s * 0.26, c + Vector2.from_angle(TAU * i / 8) * s * 0.44, Color("6aa5c9"), s * 0.07, true)
			q.draw_circle(c, s * 0.13, Color("6aa5c9"))
		"tunnel":
			for i in 2:
				var m := c + Vector2((i * 2 - 1) * 0.27, 0.02) * s
				q.draw_circle(m - Vector2(0, 0.06) * s, s * 0.21, Color("3a2f45"))
				q.draw_rect(Rect2(m - Vector2(0.21, 0.06) * s, Vector2(0.42, 0.36) * s), Color("3a2f45"))
			arrow(q, c + Vector2(0, 0.06) * s, s * 0.5, Color("e9b23b"))
		"king": king(q, c, s)
		"what": Art.text(q, "?", c, int(s * 0.9), Color("c4472d"))
		"card": for i in 3: Art.panel(q, Rect2(c + Vector2(-0.44 + i * 0.22, -0.34 + absi(i - 1) * 0.06) * s, Vector2(0.4, 0.6) * s), [Color("4aa39b"), Color("7a3e5d"), Color("e9b23b")][i])
		"gold": Art.panel(q, Rect2(c - Vector2(0.28, 0.4) * s, Vector2(0.56, 0.8) * s), Color("e9b23b"))
	if sign_ != "":
		var big := sign_.length() > 3
		var fs := int(s * (0.3 if big else 0.4))
		var w := maxf(s * 0.5, Art.font.get_string_size(sign_, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + s * 0.18)
		var at := c + Vector2(s * 0.3, s * 0.3)
		q.draw_rect(Rect2(at - Vector2(w / 2, s * 0.19) + Vector2(1, 3), Vector2(w, s * 0.4)), Color(0.1, 0.08, 0.12, 0.3))
		q.draw_rect(Rect2(at - Vector2(w / 2, s * 0.19), Vector2(w, s * 0.4)), Color("fffaf0"))
		Art.text(q, sign_, at + Vector2(0, s * 0.01), fs, Color("c4472d"))

static func king(q: CanvasItem, c: Vector2, s: float) -> void:
	Fam.fit(q, Art.pic("monster_meadow"), c + Vector2(0, 0.08) * s, Vector2(s, s) * 0.84)
	Fam.fit(q, Art.pic("hat_crown"), c - Vector2(0, 0.36) * s, Vector2(s, s) * 0.44)

## When this happens, you get that.
static func strip(q: CanvasItem, id: String, r: Rect2) -> void:
	var c: Dictionary = cards()[id]
	var a: Array = c.get("when", [])
	var b: Array = c.then
	var n := a.size() + b.size() + (0.8 if a.size() else 0.0)
	var s := minf(r.size.y, r.size.x / n)
	var x := r.get_center().x - s * n / 2 + s / 2
	for k in a:
		token(q, k, Vector2(x, r.get_center().y), s)
		x += s
	if a.size():
		arrow(q, Vector2(x - s * 0.1, r.get_center().y), s * 0.56)
		x += s * 0.8
	for k in b:
		token(q, k, Vector2(x, r.get_center().y), s)
		x += s

static func para(q: CanvasItem, s: String, r: Rect2, fs: int, col: Color) -> void:
	# Smaller words until they fit in the box
	while fs > 14 and Art.read.get_multiline_string_size(s, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, fs).y > r.size.y: fs -= 1
	var h: float = Art.read.get_multiline_string_size(s, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, fs).y
	q.draw_multiline_string(Art.read, Vector2(r.position.x, r.get_center().y - h / 2 + Art.read.get_ascent(fs)), s, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, fs, -1, col)

## A whole card, drawn on a button of this size.
static func face(q: CanvasItem, id: String, w: float, h: float, dip: float) -> void:
	var c: Dictionary = cards()[id]
	var rank: Array = RANKS[int(c.rank)]
	var mid := Vector2(w / 2, h * 0.245 + dip)
	if c.rank > 0: q.draw_colored_polygon(Btn.star_shape(mid, h * 0.235), Color(Color(rank[1]), 0.35))
	Fam.fit(q, Art.pic(c.icon), mid, Vector2(w * 0.62, h * 0.31))
	Art.panel(q, Rect2(w / 2 - 64, 10 + dip, 128, 34), Color(rank[1]), 0, 0, false)
	Art.text(q, rank[0], Vector2(w / 2, 27 + dip), 23, Art.INK if c.rank == 2 else Art.CREAM)
	var fs := 38
	while fs > 20 and Art.font.get_string_size(c.name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > w - 44: fs -= 1
	var wide: float = Art.font.get_string_size(c.name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	q.draw_string(Art.font, Vector2((w - wide) / 2, h * 0.47 + dip + fs * 0.33), c.name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("c4472d"))
	q.draw_rect(Rect2(20, h * 0.54 + dip, w - 40, h * 0.2), Color("efe0bd"))
	strip(q, id, Rect2(28, h * 0.55 + dip, w - 56, h * 0.18))
	para(q, c.text, Rect2(24, h * 0.755 + dip, w - 48, h * 0.19), 27, Art.INK)
