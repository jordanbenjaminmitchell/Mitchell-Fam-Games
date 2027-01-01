extends Control
## A charm for every night that was won. Three on the table, one to keep.
const P := preload("res://alchemy/scripts/paper.gd")
const Key := preload("res://alchemy/scripts/key.gd")
const RANK := [["Common", P.TEAL], ["Rare", P.PURPLE], ["Golden", P.GOLD]]
var g
var s
var t := 0.0
var at := ""
var cards: Array = []
var went := -1.0
func _ready() -> void:
	s = g.sim
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	g.sounds.tune("dawn")
	g.say(["u_charm"])
	resized.connect(build)
	build()
func back() -> bool: return false
func build() -> void:
	for c in get_children(): c.queue_free()
	cards = []
	add_child(Key.make(Rect2(20, 16, 84, 84), "home", "", P.RED, func():
		g.sounds.play("tap")
		g.go("title")))
	var all: Array = s.Boons.offer(s)
	var n := all.size()
	var w := minf(372, (size.x - 60 - 20 * (n - 1)) / n)
	var h := size.y - 290
	var x0 := (size.x - w * n - 20 * (n - 1)) / 2
	for i in n:
		var id: String = all[i]
		var b := Key.make(Rect2(x0 + i * (w + 20), 136, w, h), "", "", P.CREAM, func():
			if at == id: return
			g.sounds.play("sparkle", 0.9 + 0.12 * i)
			at = id
			g.say(["h_" + id])
			for q in cards:
				q.picked = q.get_meta("id") == id
				q.queue_redraw()
			keep.faint = false
			keep.queue_redraw())
		b.set_meta("id", id)
		b.picked = at == id
		b.draw_more = face.bind(id, w, h)
		add_child(b)
		cards.append(b)
	keep = Key.make(Rect2(size.x / 2 - 230, size.y - 130, 460, 108), "", "Keep it", P.GREEN, take)
	keep.size_px = 46
	keep.faint = at == ""
	add_child(keep)
var keep: Button
func face(q: Button, m: Vector2, id: String, w: float, h: float) -> void:
	var c: Dictionary = s.Boons.CHARMS[id]
	var words: Array = g.words.charms[id]
	var dip := m.y - (h - 7) / 2
	var col: Color = RANK[c.r][1]
	var mid := Vector2(w / 2, 34 + h * 0.24 + dip)
	if c.r > 0: q.draw_colored_polygon(P.star_points(mid, h * 0.27, 0.78, 14, 0.2), Color(col, 0.3))
	P.fit(q, "h_" + id, mid, Vector2(w - 60, h * 0.44))
	P.panel(q, Rect2(w / 2 - 62, 12 + dip, 124, 34), col, false)
	P.text(q, RANK[c.r][0], Vector2(w / 2, 29 + dip), 23, P.INK if c.r == 2 else P.CREAM)
	P.text(q, words[0], Vector2(w / 2, h * 0.6 + dip), P.size_for(words[0], w - 40, 40), P.RED)
	P.para(q, words[1], Rect2(26, h * 0.67 + dip, w - 52, h * 0.27), 28, P.INK, true)
func take() -> void:
	if at == "":
		g.sounds.play("knock")
		return
	if not s.Boons.take(s, at): return
	g.sounds.play("win")
	g.keep()
	at = ""
	if s.charm_picks > 0: build()
	else: g.carry_on()
func _process(d: float) -> void:
	t += d
	queue_redraw()
func _draw() -> void:
	var bg := P.pic("shop")
	var z := maxf(size.x / bg.get_width(), size.y / bg.get_height())
	draw_texture_rect(bg, Rect2(0, 0, bg.get_width() * z, bg.get_height() * z), false, Color(0.9, 0.75, 0.66))
	P.title(self, "Pick a charm", Vector2(size.x / 2, 66), 60, t)
	if s.charm_picks > 1: P.text(self, "%d to pick" % s.charm_picks, Vector2(size.x - 120, 58), 30, P.INK, true)
