extends RefCounted
## Everybody in Rolly Boy, cut from paper: the marbles, Mister Flat the roof, Mo the worm, the small baddies and the eight big toys.
## All of it is worked out as points, so it can be drawn inside a picture that is already scaled.
const SKIN := Color("2a8f93")
const DARK := Color(0.13, 0.09, 0.12, 0.28)
## The glass, the two swirls, and what kind of swirl it is
const SKINS := {rolly = ["2a8f93", "f2c14e", "f7ead0", "leaf"], cat = ["9cc9a8", "3f7a45", "f2c14e", "eye"], steel = ["98a4b3", "c9d2dc", "6d7988", "ring"], aggie = ["b9603c", "f0d3a0", "7a3a26", "band"], galaxy = ["3a2f63", "b895ff", "ffe9a8", "stars"],
	glow = ["8fd65a", "e9ffc9", "5fb52f", "leaf"], shooter = ["c4472d", "fbf3e0", "2a2622", "leaf"], earth = ["3f86c0", "5f9f57", "5f9f57", "land"], gold = ["f7ead0", "e9b23b", "d99a2b", "seam"]}

static func disc(c: Vector2, r: float, n := 22) -> PackedVector2Array: return Art.snipped(c, r, n)
static func oval(c: Vector2, rx: float, ry: float, n := 22) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n: out.append(c + Vector2(cos(TAU * i / n) * rx, sin(TAU * i / n) * ry))
	return out
static func box(c: Vector2, w: float, h: float, lean := 0.0) -> PackedVector2Array:
	return PackedVector2Array([c + Vector2(-w / 2 + lean, -h / 2), c + Vector2(w / 2 + lean, -h / 2 + 1), c + Vector2(w / 2, h / 2), c + Vector2(-w / 2 + 1, h / 2)])
static func put(q: CanvasItem, pts: PackedVector2Array, c: Color, lift := 0.0) -> void:
	if lift > 0:
		var low := PackedVector2Array()
		for p in pts: low.append(p + Vector2(lift * 0.35, lift))
		q.draw_colored_polygon(low, DARK)
	q.draw_colored_polygon(pts, c)
static func eyes(q: CanvasItem, c: Vector2, gap: float, r: float, look := Vector2.ZERO, mad := 0.0, shut := false) -> void:
	for s in [-1, 1]:
		var e := c + Vector2(s * gap, 0)
		if shut:
			q.draw_line(e - Vector2(r * 0.8, r * 0.5), e + Vector2(r * 0.8, r * 0.5), Art.INK, maxf(2, r * 0.35), true)
			q.draw_line(e - Vector2(r * 0.8, -r * 0.5), e + Vector2(r * 0.8, -r * 0.5), Art.INK, maxf(2, r * 0.35), true)
			continue
		q.draw_circle(e, r, Color.WHITE, true, -1, true)
		q.draw_circle(e + look * r * 0.4, r * 0.52, Art.INK, true, -1, true)
		q.draw_circle(e + look * r * 0.4 + Vector2(r, -r) * 0.16, r * 0.17, Color.WHITE, true, -1, true)
		if mad > 0: q.draw_line(e + Vector2(-s * r * 1.1, -r * (0.4 + mad * 0.1)), e + Vector2(s * r * 1.1, -r * (1.1 + mad * 0.35)), Art.INK, maxf(3, r * 0.42), true)

## p is his middle, roll is how far he has turned, look is where he looks (-1 to 1 each way), flat squishes him.
static func boy(q: CanvasItem, p: Vector2, r: float, roll: float, look := Vector2.ZERO, flat := 0.0, happy := true, skin := "rolly", face := true) -> void:
	var kind: Array = SKINS.get(skin, SKINS.rolly)
	var glass := Color(kind[0])
	var fit := func(pts: PackedVector2Array) -> PackedVector2Array:
		var out := PackedVector2Array()
		for v in pts: out.append(p + Vector2(v.x * (1 + flat * 0.5), v.y * (1 - flat) + r * flat))
		return out
	var round_ := func(c: Vector2, k: float, n: int) -> PackedVector2Array: return fit.call(Art.snipped(c, k, n))
	q.draw_colored_polygon(round_.call(Vector2(r * 0.04, r * 0.13), r, 26), DARK)
	q.draw_colored_polygon(round_.call(Vector2.ZERO, r, 26), glass)
	match kind[3]:
		"leaf", "seam", "eye":
			# Swirls of paper, like in a glass marble
			for i in (2 if kind[3] == "eye" else 4):
				var leaf := PackedVector2Array()
				var a := roll + i * TAU / (2 if kind[3] == "eye" else 4)
				var bend := 0.3 if kind[3] == "eye" else 1.15
				for k in 9: leaf.append(Vector2.from_angle(a + k / 8.0 * bend) * r * (0.1 + 0.84 * k / 8.0))
				for k in range(7, -1, -1): leaf.append(Vector2.from_angle(a + 0.62 * sin(PI * (k / 8.0 * 0.88 + 0.12)) + k / 8.0 * bend) * r * (0.1 + 0.84 * k / 8.0))
				q.draw_colored_polygon(fit.call(leaf), Color(kind[1 + i % 2]))
		"ring": for i in 3: q.draw_polyline(fit.call(_arc(r * (0.9 - i * 0.2), roll + i, roll + i + 2.4)), Color(kind[1 + i % 2]), r * 0.12, true)
		"band", "land":
			for i in 3:
				var a := roll + i * TAU / 3
				var patch := PackedVector2Array()
				for k in 7: patch.append(Vector2.from_angle(a + k * 0.16) * r * 0.95)
				for k in range(6, -1, -1): patch.append(Vector2.from_angle(a + k * 0.16) * r * (0.35 + 0.22 * ((k * 5) % 3) / 2.0))
				q.draw_colored_polygon(fit.call(patch), Color(kind[1 + i % 2]))
		"stars": for i in 7: q.draw_colored_polygon(fit.call(Btn.star(Vector2.from_angle(roll + i * 2.4) * r * (0.35 + 0.08 * i), r * (0.13 + 0.03 * (i % 3)))), Color(kind[1 + i % 2]))
	if face: q.draw_colored_polygon(round_.call(look * r * 0.13 + Vector2(0, r * 0.06), r * 0.7, 22), glass)
	# The shine does not turn with him
	q.draw_polyline(fit.call(_arc(r * 0.8, PI * 1.12, PI * 1.42)), Color(1, 1, 1, 0.75), r * 0.11, true)
	if not face: return
	var f := look * r * 0.13
	for s in [-1, 1]:
		var e := Vector2(s * r * 0.34, -r * 0.14) + f
		q.draw_colored_polygon(round_.call(e, r * (0.3 if s < 0 else 0.27), 18), Color.WHITE)
		q.draw_colored_polygon(round_.call(e + look * r * 0.1 + Vector2(0, r * 0.02), r * 0.15, 14), Art.INK)
		q.draw_colored_polygon(round_.call(e + look * r * 0.1 + Vector2(r * 0.05, -r * 0.05), r * 0.05, 8), Color.WHITE)
		q.draw_colored_polygon(round_.call(Vector2(s * r * 0.6, r * 0.26) + f, r * 0.13, 10), Color("e8836b"))
	var m := Vector2(0, r * 0.25) + f
	var lips := PackedVector2Array()
	if happy: for k in 11: lips.append(m + Vector2.from_angle(PI * k / 10.0) * Vector2(r * 0.27, r * 0.3))
	else: lips = Art.snipped(m + Vector2(0, r * 0.14), r * 0.14, 12)
	q.draw_colored_polygon(fit.call(lips), Color("7a2432"))

static func _arc(r: float, a: float, b: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in 9: out.append(Vector2.from_angle(lerpf(a, b, k / 8.0)) * r)
	return out

# ---------------------------------------------------------------- Mister Flat, who is the roof
## near goes from 0 (far away) to 1 (touching). His teeth are foam.
static func flat(q: CanvasItem, x0: float, x1: float, y: float, near: float, t: float, look: float, mad := true) -> void:
	var deep := 190.0
	q.draw_rect(Rect2(x0 - 30, y - deep, x1 - x0 + 60, deep), Color("4a3350"))
	for i in 6: q.draw_rect(Rect2(x0 - 30 + i * (x1 - x0 + 60) / 6 + 4, y - deep, (x1 - x0 + 60) / 6 - 8, deep - 20), Color("573d5e"))
	var puff := 20.0 + 16 * near
	var n := 12
	var w := (x1 - x0) / n
	for i in n:
		var c := Vector2(x0 + (i + 0.5) * w, y - 2)
		put(q, PackedVector2Array([c + Vector2(-w * 0.5, -puff), c + Vector2(w * 0.5, -puff), c + Vector2(w * 0.4, -5), c + Vector2(0, 2), c + Vector2(-w * 0.4, -5)]), Color("fbf3e0") if i % 2 else Color("e3d2ae"))
	q.draw_rect(Rect2(x0 - 30, y - puff - 12, x1 - x0 + 60, 14), Color("33223a"))
	var c := Vector2((x0 + x1) / 2, y - puff - 66 + sin(t * (3 + near * 9)) * (2 + near * 4))
	eyes(q, c, 74, 27, Vector2(look, 0.9), 1.0 + near if mad else 0.0)
	# A little mustache that goes up when he gets close
	for s in [-1, 1]: put(q, PackedVector2Array([c + Vector2(0, 30), c + Vector2(s * 34, 24), c + Vector2(s * 62, 22 - near * 22), c + Vector2(s * 36, 42)]), Color("2a1b2e"))

# ---------------------------------------------------------------- Mo the worm, who has the parts
static func mo(q: CanvasItem, foot: Vector2, k: float, t: float) -> void:
	for i in 5:
		var c := foot + Vector2(sin(t * 2 + i * 0.7) * 5 * k + i * 2 * k, -i * 21 * k)
		put(q, disc(c, (27 - i * 0.8) * k, 18), Color("e79aae") if i % 2 == 0 else Color("d97f97"), 4 * k)
	var h := foot + Vector2(sin(t * 2 + 3.5) * 5 * k + 10 * k, -108 * k)
	put(q, disc(h, 33 * k, 20), Color("e79aae"), 4 * k)
	eyes(q, h + Vector2(3, -3) * k, 12 * k, 10 * k, Vector2(-0.4, 0.5))
	q.draw_arc(h + Vector2(3, 10) * k, 10 * k, 0.2, PI - 0.2, 10, Color("7a2432"), 4 * k, true)
	# A hard hat with a lamp
	var hat := PackedVector2Array()
	for i in 13: hat.append(h + Vector2(-cos(PI * i / 12) * 36, -14 - sin(PI * i / 12) * 30) * k)
	put(q, hat, Color("f2c14e"), 2 * k)
	q.draw_rect(Rect2(h + Vector2(-42, -18) * k, Vector2(84, 8) * k), Color("d99a2b"))
	q.draw_circle(h + Vector2(0, -30) * k, 9 * k, Color("fffbe0"), true, -1, true)

# ---------------------------------------------------------------- the small ones
## foot is on the floor. s is the baddie from the trip.
static func toy(q: CanvasItem, s: Dictionary, foot: Vector2, t: float) -> void:
	var k := 1.0
	var hurt: bool = s.stun > 0
	var c := foot - Vector2(0, 24)
	var walk = t * 9 + s.seen
	var look := Vector2(s.dir, 0.1)
	q.draw_colored_polygon(oval(foot + Vector2(0, 2), 30, 6, 14), DARK)
	match s.k:
		"tick":
			# A windup beetle with a key on its back
			var a := t * 4 if not hurt else 0.0
			q.draw_line(c + Vector2(0, -20), c + Vector2(0, -38), Color("c98a45"), 5, true)
			q.draw_line(c + Vector2(-cos(a) * 15, -40), c + Vector2(cos(a) * 15, -40), Color("f2c14e"), 9, true)
			for i in 3: q.draw_line(c + Vector2(-16 + i * 16, 10), c + Vector2(-16 + i * 16 + sin(walk + i * 2) * 7, 24), Art.INK, 5, true)
			var shell := PackedVector2Array()
			for i in 13: shell.append(c + Vector2(-cos(PI * i / 12) * 27, 12 - sin(PI * i / 12) * 36))
			put(q, shell, Color("c4472d"), 3)
			q.draw_line(c + Vector2(0, -23), c + Vector2(0, 11), Color("8f2f1d"), 4)
			for p in [[-13, -4], [12, -6], [-9, 6], [14, 5]]: q.draw_circle(c + Vector2(p[0], p[1]), 4, Color("8f2f1d"), true, -1, true)
			eyes(q, c + Vector2(s.dir * 18, -2), 8, 8, look, 0.6, hurt)
		"clunk":
			# A mine cart with a grumpy face and nobody in it
			for x in [-17, 17]: q.draw_circle(c + Vector2(x, 17), 9, Color("2a2622"), true, -1, true)
			put(q, PackedVector2Array([c + Vector2(-36, -22), c + Vector2(36, -22), c + Vector2(28, 14), c + Vector2(-28, 14)]), Color("6d7988"), 3)
			q.draw_rect(Rect2(c + Vector2(-38, -27), Vector2(76, 8)), Color("4b5563"))
			for p in [[-20, -32, 9], [-4, -35, 11], [14, -32, 10]]: put(q, disc(c + Vector2(p[0], p[1]), p[2], 7), Color("e9b23b"))
			eyes(q, c + Vector2(0, -7), 12, 9, look, 0.9, hurt)
			q.draw_line(c + Vector2(-9, 8), c + Vector2(9, 7), Art.INK, 4, true)
		"huffy":
			# Puffs his cheeks, then blows himself across the floor
			var full: float = clampf((s.t - 1.5) / 0.9, 0, 1) if s.go <= 0 else 0.3
			var r := 23 + full * 8 + sin(t * 30) * full
			put(q, disc(c + Vector2(0, 2 - full * 6), r, 20), Color("8a7bb0"), 3)
			for x in [-1, 1]: put(q, disc(c + Vector2(x * r * 0.72, 7 - full * 6), 6 + full * 7, 12), Color("e79aae"))
			eyes(q, c + Vector2(0, -7 - full * 6), 9, 8, look, 0.5, hurt)
			put(q, disc(c + Vector2(0, 8 - full * 6), 4 + full * 2, 10), Color("3b2f5c"))
			put(q, PackedVector2Array([c + Vector2(-4, -r), c + Vector2(4, -r), c + Vector2(9, -r - 14), c + Vector2(-2, -r - 9)]), Color("5f9f57"))
		"dozer":
			# A sleepy wheel
			var nap: bool = s.go > 0
			put(q, disc(c + Vector2(0, -6), 31, 22), Color("3b3540"), 3)
			for i in 8: q.draw_line(c + Vector2(0, -6) + Vector2.from_angle(s.x * 0.033 + i * TAU / 8) * 24, c + Vector2(0, -6) + Vector2.from_angle(s.x * 0.033 + i * TAU / 8) * 31, Color("6d6475"), 6)
			put(q, disc(c + Vector2(0, -6), 21, 18), Color("d8cfbd"))
			if nap and not hurt:
				for x in [-8, 8]: q.draw_arc(c + Vector2(x, -9), 6, 0.2, PI - 0.2, 8, Art.INK, 3.5, true)
				for i in 2: Art.text(q, "z", c + Vector2(26 + i * 13, -36 - i * 14 - fmod(t * 9, 9)), 24 + i * 8, Art.CREAM)
			else: eyes(q, c + Vector2(0, -9), 8, 7, look, 0.8, hurt)
			q.draw_arc(c + Vector2(0, 2), 6, PI + 0.3, TAU - 0.3, 8, Art.INK, 3, true)
		"prickle":
			# Not one to land on
			for i in 9:
				var d := Vector2.from_angle(PI + PI * (i + 0.5) / 9)
				put(q, PackedVector2Array([c + Vector2(0, 14) + d * 24 + d.orthogonal() * 7, c + Vector2(0, 14) + d * (48 + sin(t * 6 + i) * 3), c + Vector2(0, 14) + d * 24 - d.orthogonal() * 7]), Color("f7ead0") if i % 2 else Color("e0c48c"))
			var back := PackedVector2Array()
			for i in 13: back.append(c + Vector2(0, 16) + Vector2(-cos(PI * i / 12) * 30, -sin(PI * i / 12) * 34))
			put(q, back, Color("7a3e5d"), 2)
			eyes(q, c + Vector2(s.dir * 9, 2), 9, 8, look, 1.2, hurt)
			put(q, PackedVector2Array([c + Vector2(s.dir * 9 - 8, 13), c + Vector2(s.dir * 9 + 8, 13), c + Vector2(s.dir * 9, 19)]), Color("fbf3e0"))
		"pad":
			# Echo sings, and the sound gives a shove
			var full := clampf((s.t - 2.2) / 1.2, 0, 1)
			put(q, box(c + Vector2(0, 16), 52, 16), Color("4a4e8a"), 3)
			var horn := PackedVector2Array([c + Vector2(-9, 10), c + Vector2(-26 - full * 6, -24), c + Vector2(26 + full * 6, -24), c + Vector2(9, 10)])
			put(q, horn, Color("e9b23b"))
			q.draw_colored_polygon(oval(c + Vector2(0, -24), 26 + full * 6, 8, 16), Color("7a4a22"))
			eyes(q, c + Vector2(0, -6), 8, 7, look, 0.4, hurt)
			for i in 3: if full > i * 0.3: q.draw_arc(c + Vector2(0, -24), 22 + i * 15 + fmod(t * 20, 15), PI * 1.15, PI * 1.85, 12, Color(1, 1, 1, 0.75 - i * 0.2), 4, true)
		"dinghy":
			var bob := sin(t * 4 + s.seen) * 3
			c.y += bob
			put(q, PackedVector2Array([c + Vector2(-40, -8), c + Vector2(40, -8), c + Vector2(26, 18), c + Vector2(-26, 18)]), Color("b9c4cf"), 3)
			q.draw_line(c + Vector2(4, -8), c + Vector2(4, -50), Color("7a4a22"), 5)
			put(q, PackedVector2Array([c + Vector2(6, -50), c + Vector2(6 + s.dir * 28, -38), c + Vector2(6, -26)]), Color("c4472d"))
			eyes(q, c + Vector2(0, 2), 12, 9, look, 0.7, hurt)
		"copy":
			boy(q, c, 24, s.x / 24.0, look, 0.0, false, "shooter")
			for i in 3: q.draw_circle(c - Vector2(s.dir * (34 + i * 13), 0), 4 - i, Color(1, 1, 1, 0.5), true, -1, true)
	if hurt: for i in 3: q.draw_colored_polygon(Btn.star(c + Vector2(cos(t * 5 + i * 2.1) * 26, -42 + sin(t * 5 + i * 2.1) * 7), 8), Color("f2c14e"))
	if s.ice > 0:
		put(q, box(c - Vector2(0, 2), 74, 64), Color(0.72, 0.9, 1.0, 0.62))
		for w in [[-24, -22, -24, 8], [-12, -24, -12, -6], [22, -4, 22, 20]]: q.draw_line(c + Vector2(w[0], w[1]), c + Vector2(w[2], w[3]), Color(1, 1, 1, 0.9), 5, true)
	elif s.chill > 0: for i in 4: q.draw_circle(c + Vector2(-24 + i * 16, -30 + (i % 2) * 8 + sin(t * 5 + i) * 3), 4, Color("dff1fa"), true, -1, true)

# ---------------------------------------------------------------- the eight big toys
## foot is where it stands, k its size, flat how much it is squashed (0 to 1), keys how many turns it has left.
static func boss(q: CanvasItem, no: int, foot: Vector2, k: float, t: float, flat_ := 0.0, dizzy := false, keys := 0) -> void:
	var at := func(x: float, y: float) -> Vector2: return foot + Vector2(x * (1 + flat_ * 0.45), y * (1 - flat_ * 0.62)) * k
	var shape := func(list: Array) -> PackedVector2Array:
		var out := PackedVector2Array()
		for p in list: out.append(at.call(p[0], p[1]))
		return out
	var egg := func(x: float, y: float, rx: float, ry: float, n := 24) -> PackedVector2Array: return oval(at.call(x, y), rx * k * (1 + flat_ * 0.45), ry * k * (1 - flat_ * 0.62), n)
	var sway := sin(t * 2.4) * 4
	var look := Vector2(sin(t * 0.9) * 0.6, -0.7)
	q.draw_colored_polygon(oval(foot, 92 * k, 13 * k), DARK)
	if keys > 0:
		# The key that goes round on top
		var a := t * 3
		q.draw_line(at.call(0, -150), at.call(0, -186), Color("c98a45"), 9 * k, true)
		for s in [-1, 1]: put(q, oval(at.call(0, -194) + Vector2(cos(a) * 20 * s, 0) * k, maxf(3, absf(cos(a)) * 17) * k, 14 * k, 14), Color("f2c14e"))
	match no:
		0: # Pip: a round mole with a very pink nose
			put(q, egg.call(0, -72, 76, 78), Color("6b5148"), 6 * k)
			put(q, egg.call(0, -48, 48, 46), Color("8d7062"))
			for s in [-1, 1]:
				put(q, shape.call([[s * 62, -70], [s * 104, -58 + sway], [s * 108, -36 + sway], [s * 64, -40]]), Color("e79aae"))
				for i in 3: put(q, shape.call([[s * (96 + i * 5), -62 + i * 11 + sway], [s * (116 + i * 2), -56 + i * 11 + sway], [s * (97 + i * 4), -52 + i * 11 + sway]]), Color("fbf3e0"))
			eyes(q, at.call(0, -104), 25 * k, 13 * k, look, 0.5, dizzy)
			put(q, egg.call(sway, -80, 23, 18), Color("f07f8f"), 3 * k)
			for s in [-1, 1]: for i in 2: q.draw_line(at.call(s * 22, -76 + i * 9), at.call(s * 58, -84 + i * 18), Art.INK, 3 * k, true)
			put(q, shape.call([[-13, -52], [13, -52], [11, -33], [-11, -33]]), Color("fbf3e0"))
			q.draw_line(at.call(0, -52), at.call(0, -34), Color("c9bfa8"), 2 * k)
			put(q, shape.call([[-60, -128], [60, -128], [46, -150], [-46, -150]]), Color("2f5d8a"))
		1: # Bit: a windup drill with goggles
			put(q, shape.call([[-26, -44], [26, -44], [4, 0], [-4, 0]]), Color("c9d2dc"), 4 * k)
			for i in 3: q.draw_line(at.call(-24 + i * 7, -38 + i * 13), at.call(24 - i * 7, -46 + i * 13), Color("8c99a8"), 5 * k)
			put(q, shape.call([[-58, -148], [58, -148], [64, -46], [-64, -46]]), Color("e9b23b"), 5 * k)
			q.draw_colored_polygon(shape.call([[-62, -72], [62, -72], [63, -56], [-63, -56]]), Color("2a2622"))
			for i in 5: q.draw_colored_polygon(shape.call([[-58 + i * 25, -72], [-46 + i * 25, -72], [-52 + i * 25, -56], [-64 + i * 25, -56]]), Color("f2c14e"))
			for s in [-1, 1]:
				put(q, egg.call(s * 26, -112, 27, 27), Color("7a4a22"))
				q.draw_line(at.call(s * 60, -104), at.call(s * 88, -84 + sway * s), Color("6d7988"), 13 * k, true)
			eyes(q, at.call(0, -112), 26 * k, 20 * k, look, 0.3, dizzy)
			q.draw_arc(at.call(0, -88), 12 * k, 0.3, PI - 0.3, 10, Art.INK, 5 * k, true)
		2: # Old Crab, who lives in Coral Bay and is here on vacation
			var tx := Art.pic("monster_ocean_dizzy" if dizzy else "monster_ocean")
			var w := 250 * k * (1 + flat_ * 0.4)
			var h := 250 * k * (1 - flat_ * 0.55)
			q.draw_texture_rect(tx, Rect2(foot.x - w / 2, foot.y - h * 0.97, w, h), false)
		3: # Dough: a big rolling pin with a chef's hat
			for s in [-1, 1]: put(q, shape.call([[s * 84, -88], [s * 122, -84 + sway * s], [s * 122, -60 + sway * s], [s * 84, -56]]), Color("7a4a22"), 3 * k)
			put(q, shape.call([[-92, -118], [92, -118], [96, -26], [-96, -26]]), Color("e6c39a"), 6 * k)
			for i in 3: q.draw_line(at.call(-90, -102 + i * 28), at.call(90, -104 + i * 29), Color("d1a877"), 4 * k)
			put(q, shape.call([[-34, -116], [34, -116], [36, -140], [-36, -140]]), Color("fbf3e0"))
			for p in [[-24, -152, 20], [4, -162, 25], [28, -150, 19]]: put(q, egg.call(p[0], p[1], p[2], p[2]), Color("fbf3e0"))
			eyes(q, at.call(0, -84), 30 * k, 17 * k, look, 0.0, dizzy)
			put(q, egg.call(0, -52, 24, 12), Color("7a2432"))
			for s in [-1, 1]: put(q, egg.call(s * 58, -60, 13, 9), Color("e8836b"))
		4: # Snap and Pop: two rubber stamps who finish each other's sentences
			for s in [-1, 1]:
				var c: Color = Color("4aa39b") if s < 0 else Color("b0476a")
				var up := maxf(0, sin(t * 4 + s)) * 16
				put(q, shape.call([[s * 48 - 42, -26 - up], [s * 48 + 42, -26 - up], [s * 48 + 44, -4 - up], [s * 48 - 44, -4 - up]]), Color("2a2622"), 4 * k)
				put(q, shape.call([[s * 48 - 38, -98 - up], [s * 48 + 38, -98 - up], [s * 48 + 42, -26 - up], [s * 48 - 42, -26 - up]]), c)
				put(q, egg.call(s * 48, -122 - up, 24, 27), c.darkened(0.2))
				eyes(q, at.call(s * 48, -74 - up), 15 * k, 13 * k, look, 0.7, dizzy)
				q.draw_arc(at.call(s * 48, -48 - up), 11 * k, 0.2, PI - 0.2, 10, Art.INK, 5 * k, true)
		5: # Boom: a drum with sticks for arms
			for s in [-1, 1]:
				var hit := maxf(0, sin(t * 5 + s * 1.5))
				q.draw_line(at.call(s * 78, -74), at.call(s * 62, -150 + hit * 30), Color("d8a25a"), 9 * k, true)
				put(q, egg.call(s * 62, -150 + hit * 30, 13, 13), Color("fbf3e0"))
			put(q, shape.call([[-80, -114], [80, -114], [72, -6], [-72, -6]]), Color("c4472d"), 6 * k)
			for i in 6: q.draw_line(at.call(-78 + i * 31, -108), at.call(-63 + i * 27 * 0.98, -12), Color("f2c14e"), 4 * k)
			put(q, egg.call(0, -114, 82, 20), Color("fbf3e0"))
			q.draw_colored_polygon(shape.call([[-76, -26], [76, -26], [74, -8], [-74, -8]]), Color("2f5d8a"))
			put(q, egg.call(0, -64, 52, 34), Color("d9692a"))
			eyes(q, at.call(0, -72), 22 * k, 15 * k, look, 0.6, dizzy)
			put(q, egg.call(0, -46, 15, 9), Color("7a2432"))
		6: # Captain Compass, who is sure about everything
			put(q, egg.call(0, -84, 80, 80, 30), Color("d99a2b"), 6 * k)
			put(q, egg.call(0, -84, 66, 66, 30), Color("fbf3e0"))
			for i in 8: q.draw_line(at.call(0, -84) + Vector2.from_angle(i * TAU / 8) * 54 * k, at.call(0, -84) + Vector2.from_angle(i * TAU / 8) * 64 * k, Art.INK, 4 * k)
			var a := sin(t * 1.7) * 1.2 + (t * 9 if dizzy else 0.0)
			var d := Vector2.from_angle(a)
			var m: Vector2 = at.call(0, -58)
			for s in [-1, 1]: q.draw_colored_polygon(PackedVector2Array([m + d * s * 50 * k, m + d.orthogonal() * 10 * k, m - d.orthogonal() * 10 * k]), Color("c4472d") if s > 0 else Color("2f5d8a"))
			eyes(q, at.call(0, -104), 24 * k, 15 * k, d, 0.4, dizzy)
			put(q, shape.call([[-66, -146], [66, -146], [52, -176], [0, -192], [-52, -176]]), Color("2f3f63"), 3 * k)
			put(q, egg.call(0, -168, 12, 12), Color("f2c14e"))
			for s in [-1, 1]: put(q, shape.call([[s * 16, -12], [s * 52, -12], [s * 58, 0], [s * 14, 0]]), Color("2a2622"))
		7: # The Upside-Down Arcade: a cabinet on its head
			put(q, shape.call([[-70, -168], [70, -168], [78, -8], [-78, -8]]), Color("2f6f8f"), 6 * k)
			put(q, shape.call([[-60, -34], [60, -34], [64, -12], [-64, -12]]), Color("f2c14e"))
			put(q, shape.call([[-54, -124], [54, -124], [58, -46], [-58, -46]]), Color("1f2333"))
			eyes(q, at.call(0, -80), 24 * k, 17 * k, look, 1.0, dizzy)
			var z := PackedVector2Array()
			for i in 9: z.append(at.call(-30 + i * 7.5, -106 + (i % 2) * 8))
			q.draw_polyline(z, Color("7fd6a0"), 5 * k, true)
			for s in [-1, 1]: q.draw_line(at.call(s * 38, -168), at.call(s * 38 + sway, -196), Color("fbf3e0"), 6 * k, true)
			put(q, egg.call(-38 + sway, -200, 12, 12), Color("c4472d"))
			put(q, egg.call(38 + sway, -200, 12, 12), Color("5f9f57"))
			for i in 5: q.draw_circle(at.call(-44 + i * 22, -146), 7 * k, Color(["c4472d", "f2c14e", "5f9f57", "6aa5c9", "b0476a"][(i + int(t * 4)) % 5]), true, -1, true)
	if dizzy: for i in 4: q.draw_colored_polygon(Btn.star(at.call(cos(t * 5 + i * 1.57) * 74, -172 + sin(t * 5 + i * 1.57) * 16), 15 * k), Color("f2c14e"))

# ---------------------------------------------------------------- treats and parts
static func bolt(q: CanvasItem, c: Vector2, r: float, turn := 0.0) -> void:
	var hex := PackedVector2Array()
	for i in 6: hex.append(c + Vector2.from_angle(turn + i * TAU / 6) * r)
	put(q, hex, Color("e9b23b"), r * 0.18)
	q.draw_circle(c, r * 0.5, Color("b9822a"), true, -1, true)
	q.draw_circle(c, r * 0.3, Color("fbe39a"), true, -1, true)
static func flash(q: CanvasItem, c: Vector2, r: float, col := Color("f2c14e")) -> void:
	put(q, PackedVector2Array([c + Vector2(0.15, -1) * r, c + Vector2(-0.55, 0.12) * r, c + Vector2(-0.05, 0.12) * r, c + Vector2(-0.2, 1) * r, c + Vector2(0.55, -0.2) * r, c + Vector2(0.05, -0.2) * r]), col, r * 0.1)
static func bubble(q: CanvasItem, c: Vector2, r: float, a := 1.0) -> void:
	q.draw_circle(c, r, Color(0.75, 0.92, 0.97, 0.32 * a), true, -1, true)
	q.draw_arc(c, r, 0, TAU, 28, Color(1, 1, 1, 0.9 * a), maxf(2, r * 0.1), true)
	q.draw_arc(c, r * 0.72, 3.5, 4.5, 8, Color(1, 1, 1, 0.95 * a), maxf(2, r * 0.14), true)
static func drill(q: CanvasItem, c: Vector2, r: float, t := 0.0) -> void:
	put(q, PackedVector2Array([c + Vector2(-0.6, -0.5) * r, c + Vector2(0.6, -0.5) * r, c + Vector2(0, 1) * r]), Color("c9d2dc"), r * 0.1)
	for i in 3:
		var y := -0.35 + i * 0.36 + fmod(t, 0.36)
		var w := 0.6 * (1 - (y + 0.5) / 1.5)
		if y < 0.8: q.draw_line(c + Vector2(-w, y) * r, c + Vector2(w, y - 0.16) * r, Color("7d8a99"), r * 0.13)
	put(q, box(c + Vector2(0, -0.72 * r), r * 1.3, r * 0.46), Color("c4472d"))

const TREATS := {heart = "e_heart", snow = "e_snow", bell = "e_bell", clock = "e_clock", jack = "e_jack"}
static func treat(q: CanvasItem, k: String, c: Vector2, r: float, t := 0.0) -> void:
	if k == "bolt": return bolt(q, c, r * 0.72, t)
	q.draw_colored_polygon(disc(c + Vector2(1, 5), r, 18), DARK)
	q.draw_colored_polygon(disc(c, r, 18), Art.CREAM)
	q.draw_colored_polygon(disc(c, r * 0.87, 18), Color({bubble = "9fd6e6", heart = "f3b0b0", snow = "b9dcf0", bell = "f6d68a", clock = "d8c3a0", jack = "f2b27a", giant = "b895ff", drill = "f09a7f"}.get(k, "fbf3e0")))
	match k:
		"bubble": bubble(q, c, r * 0.55)
		"giant":
			boy(q, c + Vector2(0, r * 0.06), r * 0.52, 0.4)
			for s in [-1, 1]: put(q, PackedVector2Array([c + Vector2(s * 0.5, -0.62) * r, c + Vector2(s * 0.84, -0.3) * r, c + Vector2(s * 0.84, -0.7) * r]), Color("c4472d"))
		"drill": drill(q, c, r * 0.66, t)
		_: pic(q, TREATS[k], c, r * 1.3)
static func pic(q: CanvasItem, name: String, c: Vector2, s: float, tint := Color.WHITE) -> void:
	var tx := Art.pic(name)
	var z := tx.get_size() * s / maxf(tx.get_width(), tx.get_height())
	q.draw_texture_rect(tx, Rect2(c - z / 2, z), false, tint)

const ICONS := {zip = "e_skateboard", brakes = "e_steering", treads = "shoe_boots", stripe = "r_car1", magnet = "e_magnet", sweep = "e_broom", belt = "e_hammer", ding = "e_bell", gong = "e_drum", boxes = "e_box", deep = "e_horn", cap = "hat_beanie", trail = "e_skate", ball = "k_snowball", globe = "e_snowman",
	coat = "e_coat", foam = "e_sponge", soap = "e_soap", tea = "e_mug", watch = "e_watch", long = "e_clock", sock = "e_sock", fuse = "e_fire", rim = "e_ring", pocket = "e_pants", comet = "e_rocket", wish = "e_moon"}
const BIGS := ["r_car2", "e_truck", "e_drum", "e_snowman", "e_bus", "e_bird", "e_ladybug", "e_star"]
static func part(q: CanvasItem, id: String, c: Vector2, s: float, tint := Color.WHITE) -> void:
	if ICONS.has(id): return pic(q, ICONS[id], c, s, tint)
	var ink := tint != Color.WHITE
	match id:
		"nut": bolt(q, c, s * 0.42, 0.3)
		"wrap": bubble(q, c, s * 0.44)
		"gear":
			for i in 8: q.draw_line(c, c + Vector2.from_angle(TAU * i / 8) * s * 0.48, tint if ink else Color("7d8a99"), s * 0.17, true)
			q.draw_circle(c, s * 0.34, tint if ink else Color("7d8a99"), true, -1, true)
			q.draw_circle(c, s * 0.13, Art.CREAM, true, -1, true)
		"plug": flash(q, c, s * 0.5, tint if ink else Color("f2c14e"))
		"fork": for i in 2: flash(q, c + Vector2((i - 0.5) * s * 0.42, (i - 0.5) * s * 0.16), s * 0.4, tint if ink else Color(["f2c14e", "b895ff"][i]))

## The whole Earth, cut open. The layers are as thick as they really are, and the dot is where Rolly is.
static func globe(q: CanvasItem, c: Vector2, r: float, deep: float, t := 0.0, skin := "rolly") -> void:
	q.draw_circle(c + Vector2(4, 9), r, DARK, true, -1, true)
	for l in [[1.0, "3f7a45"], [0.995, "8b6f6a"], [0.99, "9c5a3a"], [0.896, "9c3f36"], [0.547, "e07a2f"], [0.191, "ffe9a8"]]: q.draw_circle(c, r * l[0], Color(l[1]), true, -1, true)
	for i in 5: q.draw_arc(c, r * (0.25 + i * 0.06), t * 0.3 + i, t * 0.3 + i + 1.7, 16, Color("f6b45a"), r * 0.02, true)
	var at := c - Vector2(0, r * (1 - deep))
	for i in int(deep * 26) + 1: q.draw_circle(c - Vector2(0, r * (1 - i / 26.0)), r * 0.012, Color.WHITE, true, -1, true)
	boy(q, at, maxf(13, r * 0.1), t, Vector2(0, 0.8), 0.0, true, skin)
