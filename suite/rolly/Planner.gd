extends RefCounted
## Builds the floors, ten at a time. The same trip always gives the same floors, and every floor can be done without any parts.
## What the next floor looks like depends on where a ball can land, so a fall never goes straight on into another hole by accident.
const Kit := preload("res://rolly/Kit.gd")
const CREW := [["tick"], ["clunk", "tick"], ["huffy", "prickle"], ["dozer", "tick", "prickle"], ["prickle", "huffy", "tick"], ["pad", "dozer", "prickle"], ["dinghy", "prickle", "huffy"], ["copy", "clunk", "dozer", "prickle"]]
const L := 320.0

static func clear(x: float, from: Array, gap: float) -> bool:
	for q in from: if absf(x - q) < gap: return false
	return true

## A place for a hole that is far enough from everything in the list. Another hole (must) always keeps its distance, and no hole goes into a wall.
static func spot(r: RandomNumberGenerator, rules: Array, w := 130.0, must := -999.0) -> float:
	for ease in [1.0, 0.92, 0.84, 0.74, 0.6, 0.0]:
		var ok: Array = []
		for k in 49:
			var x := 80.0 + k * 10
			var fine := absf(x - must) >= 158 and x >= w / 2 + 6 and x <= 634 - w / 2
			for q in rules: if not clear(x, q[0], q[1] * ease): fine = false
			if fine: ok.append(x)
		if ok.size(): return ok[r.randi() % ok.size()]
	return 560.0 if rules[0][0][0] < L else 80.0

static func hole(x: float, w := 124.0, st := false) -> Dictionary: return {x = x, home = x, w = w, st = st, opt = -1, slide = 0.0}

## The ten floors of one stretch. s counts from 0. track is what was picked at the last fork.
static func stretch(seed_: int, s: int, track: String, extra: bool, first: bool) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = hash("rolly-%d-%d-%s" % [seed_, s, track])
	var out: Array = []
	var at: Array = [200.0 if s == 0 else L]         # where the ball can come down
	for l in range(1, 11):
		var b := {n = s * 10 + l, s = s, l = l, holes = [], belts = [], hill = {}, toys = [], picks = [], boxes = [], boss = l >= 8, quiet = l == 4 or l == 7 and extra, at = at.duplicate(), slick = []}
		match l:
			1: b.holes = [hole(420.0 if s == 0 else spot(r, [[at, 165.0]], 180), 180)]
			2, 5:
				# The double on one side and the easy hole on the other, so neither is in the way of the other
				var left := r.randf() < 0.5
				var st: float = r.randf_range(84, at[0] - 146) if left else r.randf_range(at[0] + 146, 556)
				var one: float = r.randf_range(at[0] + 146, 556) if left else r.randf_range(84, at[0] - 146)
				if first and s == 0 and l == 2:
					st = 130
					one = 565
				b.holes = [hole(one, 146 if s == 0 else 132), hole(st, 122, true)]
			3, 6:
				var st: float = out[-1].holes[1].x
				var one := spot(r, [[[out[-1].holes[0].x], 165.0]], 146, st)
				b.holes = [hole(one, 146 if s == 0 else 132), hole(st, 122)]
			4: b.holes = [hole(141, 150), hole(499, 150)]
			7:
				if extra: b.holes = [hole(141, 150), hole(499, 150)]
				else:
					var one := spot(r, [[at, 150.0], [[L], 165.0]])
					b.holes = [hole(one, 138)]
					if s in [2, 4, 7] and one > 150 and one < 490: b.holes[0].slide = 40.0
			8: b.holes = [hole(spot(r, [[at, 150.0], [[130.0, 510.0], 150.0]], 150), 150)]
			9: b.holes = [hole(130, 138), hole(510, 138)]
			10: b.holes = [hole(L, 190 if s == 7 else 160)]
		fill(r, b, s, l, track)
		# The two ways out of a quiet floor come together again under it
		# A chute under it leads to the middle, where there is a side for each hole
		if l in [1, 4]: at = [L + r.randf_range(-76, 76) if not (first and s == 0) else L]
		elif b.quiet: at = [130.0 if r.randf() < 0.5 else 510.0]
		else: at = b.holes.filter(func(h): return not h.st).map(func(h): return h.x)
		b.out = at.duplicate()
		b.chute = l in [1, 4] or b.quiet
		out.append(b)
	return out

## The parts of the floor without a hole: [from, to]
static func solid(b: Dictionary, room := 16.0) -> Array:
	var out: Array = []
	var x := 26.0
	var list: Array = b.holes.duplicate()
	list.sort_custom(func(p, q): return p.home < q.home)
	for h in list:
		out.append([x, h.home - h.w / 2 - h.slide - room])
		x = h.home + h.w / 2 + h.slide + room
	out.append([x, 614.0])
	return out.filter(func(q): return q[1] - q[0] > 40)

static func toy(r: RandomNumberGenerator, k: String, a: float, z: float) -> Dictionary:
	var half: float = Kit.TOYS[k][1]
	a += half
	z -= half
	if z < a:
		a = (a + z) / 2
		z = a
	return {k = k, x = lerpf(a, z, r.randf()), a = a, z = z, dir = 1 if r.randf() < 0.5 else -1, t = r.randf() * 2.0, go = 0.0, rest = 0.0, stun = 0.0, chill = 0.0, ice = 0.0, dead = false, gone = 0.0, seen = r.randi() % 100}

static func fill(r: RandomNumberGenerator, b: Dictionary, s: int, l: int, track: String) -> void:
	var land: Array = solid(b)
	if b.quiet: return
	var wide: Array = land.filter(func(q): return q[1] - q[0] > 90)
	wide.sort_custom(func(p, q): return p[1] - p[0] > q[1] - q[0])
	# What this land is known for
	if not b.boss and wide.size():
		var q: Array = wide[0]
		var v := 1.0 if r.randf() < 0.5 else -1.0
		if s in [1, 6] or s == 7 and l in [2, 7] or track == "rail" and l in [5, 6]:
			b.belts.append([q[0] + 10, minf(q[1] - 10, q[0] + 230), v * (62.0 + s * 9 if s != 6 else 120.0)])
			if track == "rail" and wide.size() > 1: b.belts.append([wide[1][0] + 10, wide[1][1] - 10, -v * 70.0])
		if s == 3 or s == 5 and l == 7 or s == 7 and l in [5]: b.hill = {h = 13.0 + (l % 3) * 3, p = 340.0, x = b.holes[0].home}
		if track == "ice" and l in [2, 5, 6]: b.slick.append([q[0], q[1]])
	# Who is in the way. They stay on their own piece of floor
	if not b.boss:
		var many := 0 if l == 1 and s < 3 else 1
		if l in [5, 6, 7] and s >= 2: many = 2
		if s == 0 and l in [2, 3]: many = 1 if l == 3 else 0
		if s >= 5 and l in [3, 7]: many = 3
		for i in many:
			if wide.is_empty(): break
			var k: String = CREW[s][r.randi() % CREW[s].size()]
			if k == "copy" and b.toys.any(func(t): return t.k == "copy"): k = "clunk"
			var q: Array = wide[i % wide.size()]
			b.toys.append(toy(r, k, q[0], q[1]))
	# Foam boxes to crash through
	if not b.boss and (s in [0, 2, 4, 7] and l in [3, 6, 7] or track == "yard" and l in [2, 3, 5, 6]):
		for i in (2 if track == "yard" else 1):
			var q: Array = wide[(i + 1) % wide.size()] if wide.size() else [60, 200]
			var x := lerpf(q[0] + 30, q[1] - 30, r.randf())
			if clear(x, b.at, 90) and clear(x, b.boxes.map(func(z): return z.x), 70): b.boxes.append({x = x, hp = 1, gift = ["bolt", "bolt", "snow", "bell", "clock"][r.randi() % 5]})
	# Treats. The long way always has something good on it
	var n := 0
	var put := func(k: String, x: float):
		if b.holes.all(func(h): return absf(x - h.home) > h.w / 2 + 24) and clear(x, b.picks.map(func(z): return z.x), 46) and clear(x, b.boxes.map(func(z): return z.x), 46): b.picks.append({x = x, k = k, id = b.n * 10 + b.picks.size()})
	for q in land:
		if q[1] - q[0] < 60: continue
		if r.randf() < (0.85 if track == "rail" else 0.6) or l == 5: put.call("bolt", lerpf(q[0] + 20, q[1] - 20, r.randf()))
	var good: Array = ["bubble", "snow", "bell", "clock", "jack", "giant", "drill", "bubble"]
	if l == 6 and wide.size(): put.call("heart" if r.randf() < 0.4 else good[r.randi() % good.size()], lerpf(wide[0][0] + 24, wide[0][1] - 24, r.randf()))
	elif not b.boss and l > 1 and r.randf() < 0.42 and land.size():
		var q: Array = land[r.randi() % land.size()]
		put.call(good[r.randi() % good.size()], lerpf(q[0] + 20, q[1] - 20, r.randf()))
	if l == 9: put.call("heart", L + 70.0 * (1 if r.randf() < 0.5 else -1))
	elif track == "pit" and l == 3 and wide.size(): put.call("heart", (wide[0][0] + wide[0][1]) / 2)
