extends Control
## The tower, where stardust becomes upgrades that stay for good. Four shelves of them on the left, one up close on the right.
const P := preload("res://alchemy/scripts/paper.gd")
const Key := preload("res://alchemy/scripts/key.gd")
const Boons := preload("res://alchemy/engine/boons.gd")
const ROWS := {wand = ["Wand", P.PURPLE], tower = ["Tower", P.RED], shop = ["Shop", P.GREEN], luck = ["Luck", P.ORANGE]}
var g
var t := 0.0
var at := "wand"
var pads: Array = []
var buy: Button
func _ready() -> void:
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	g.sounds.tune("stone")
	g.say(["u_tower"])
	resized.connect(build)
	build()
func back() -> bool: return false
func side() -> Rect2: return Rect2(size.x - 404, 112, 384, size.y - 132)
func build() -> void:
	for c in get_children(): c.queue_free()
	pads = []
	add_child(Key.make(Rect2(20, 16, 84, 84), "home", "", P.RED, func():
		g.sounds.play("tap")
		g.go("title")))
	var wide := size.x - 404 - 20 - 20 - 112
	var each := minf(190, (wide - 4 * 12) / 5)
	var h := (size.y - 132 - 3 * 12) / 4
	for r in 4:
		var i := 0
		for id in Boons.TOWER:
			if Boons.TOWER[id].row != Boons.ROWS[r]: continue
			var b := Key.make(Rect2(132 + i * (each + 12), 112 + r * (h + 12), each, h), "", "", P.CREAM, func():
				at = id
				g.sounds.play("tap")
				g.say(["w_" + id])
				for q in pads:
					q.picked = q.get_meta("id") == id
					q.queue_redraw()
				button())
			b.set_meta("id", id)
			b.picked = id == at
			b.draw_more = face.bind(id, each, h)
			add_child(b)
			pads.append(b)
			i += 1
	button()
func face(q: Button, m: Vector2, id: String, w: float, h: float) -> void:
	var dip := m.y - (h - 7) / 2
	var lv: int = g.mine.have.get(id, 0)
	var most: int = Boons.TOWER[id].cost.size()
	P.fit(q, Boons.TOWER[id].pic, Vector2(w / 2, h * 0.34 + dip), Vector2(w - 30, h * 0.52), Color.WHITE if lv > 0 or g.can_build(id) else Color(1, 1, 1, 0.55))
	var words: String = g.words.tower[id][0]
	P.text(q, words, Vector2(w / 2, h * 0.7 + dip), P.size_for(words, w - 12, 22), P.INK)
	for i in most:
		var c := Vector2(w / 2 + (i - (most - 1) / 2.0) * 22, h * 0.86 + dip)
		q.draw_circle(c, 8, P.GOLD if i < lv else Color(0.2, 0.13, 0.08, 0.2), true, -1, true)
	if g.can_build(id): P.star(q, Vector2(w - 22, 24 + dip), 15)
func button() -> void:
	if buy: buy.queue_free()
	buy = null
	var r := side()
	var price: int = g.price(at)
	if price <= 0: return
	buy = Key.make(Rect2(r.position.x + 24, r.end.y - 124, r.size.x - 48, 102), "", "", P.GREEN, func():
		if g.build_up(at):
			g.sounds.play("win", 1.15)
			build()
		else: g.sounds.play("knock"))
	buy.faint = not g.can_build(at)
	buy.set_meta("id", "buy")
	buy.draw_more = func(q, m):
		P.fit(q, "i_dust", Vector2(64, m.y), Vector2(66, 66))
		P.text(q, "Build: %d" % price, Vector2(m.x + 34, m.y), 40, P.CREAM)
	add_child(buy)
func _process(d: float) -> void:
	t += d
	queue_redraw()
func _draw() -> void:
	var bg := P.pic("night")
	var z := maxf(size.x / bg.get_width(), size.y / bg.get_height())
	draw_texture_rect(bg, Rect2(0, 0, bg.get_width() * z, bg.get_height() * z), false)
	P.title(self, "Your tower", Vector2(310, 58), 58, t)
	var n := str(int(g.mine.dust))
	var w := 92 + P.wide(n, 38)
	P.panel(self, Rect2(size.x - 20 - w, 18, w, 76), P.CREAM)
	P.fit(self, "i_dust", Vector2(size.x - w + 24, 56), Vector2(64, 64))
	P.text(self, n, Vector2(size.x - 20 - (w - 72) / 2 - 8, 56), 38, P.PURPLE)
	var h := (size.y - 132 - 3 * 12) / 4
	for r in 4:
		var q: Array = ROWS[Boons.ROWS[r]]
		P.panel(self, Rect2(20, 112 + r * (h + 12), 100, h - 7), q[1])
		P.text(self, q[0], Vector2(70, 112 + r * (h + 12) + h / 2 - 4), P.size_for(q[0], 92, 30), P.CREAM)
	var s := side()
	P.panel(self, s, P.CREAM)
	var x := s.get_center().x
	var lv: int = g.mine.have.get(at, 0)
	var most: int = Boons.TOWER[at].cost.size()
	P.fit(self, Boons.TOWER[at].pic, Vector2(x, s.position.y + 108), Vector2(250, 176))
	P.text(self, g.words.tower[at][0], Vector2(x, s.position.y + 228), P.size_for(g.words.tower[at][0], s.size.x - 40, 42), P.RED)
	P.para(self, g.words.tower[at][1], Rect2(s.position.x + 28, s.position.y + 262, s.size.x - 56, 96), 29, P.INK, true)
	P.text(self, "Level %d of %d" % [lv, most] if lv < most else "All done!", Vector2(x, s.end.y - 152), 26, P.GREEN if lv >= most else P.GREY)
