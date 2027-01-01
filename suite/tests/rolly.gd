extends "res://tests/fingers.gd"
## Rolly Boy: every floor can be done, every sum is right, every word has a picture and a voice, every part does its job, and a trip is never lost.
const Kit_ := preload("res://rolly/Kit.gd")
const Trip_ := preload("res://rolly/Trip.gd")
const Plan := preload("res://rolly/Planner.gd")
const Prac := preload("res://rolly/Practice.gd")
var rng := RandomNumberGenerator.new()

func slug(s: String) -> String: return load("res://scripts/Reader.gd").slug(s)
func voice(line: String) -> bool: return ResourceLoader.exists("res://voice/%s.mp3" % line)

func run() -> void:
	save = root.get_node("Save")
	save.set_meta("bare", true)
	save.enlist(1, -1, "Liam")
	save.cfg.set_value("first", "on", false)
	rng.seed = 11
	depths()
	floors()
	sums()
	words()
	catalog()
	robots()
	physics()
	powers()
	keeping()
	root.size = Vector2i(1080, 2340)
	app = load("res://scenes/App.tscn").instantiate()
	root.add_child(app)
	await frames(5)
	await to_hub()
	root.size = Vector2i(1080, 2340)
	await frames(4)
	await by_finger()
	await learning()
	await the_end()
	print("%d checks, %d wrong" % [done, bad])
	quit(mini(bad, 100))

# ---------------------------------------------------------------- numbers
func depths() -> void:
	var e: Array = Kit_.ends()
	check(e.size() == 80 and e[79] == 20902231, "80 floors to the center")
	for i in range(1, 80): check(e[i] > e[i - 1], "floor %d is deeper" % (i + 1))
	for q in {0: "0 ft", 100: "-100 ft", 1000: "-1,000 ft", 5279: "-5,279 ft", 5280: "-1 mi", 40230: "-7.6 mi", 98425: "-18.6 mi", 1345144: "-255 mi", 9468504: "-1,793 mi", 16909449: "-3,203 mi", 20902231: "-3,959 mi"}.keys():
		var want: String = {0: "0 ft", 100: "-100 ft", 1000: "-1,000 ft", 5279: "-5,279 ft", 5280: "-1 mi", 40230: "-7.6 mi", 98425: "-18.6 mi", 1345144: "-255 mi", 9468504: "-1,793 mi", 16909449: "-3,203 mi", 20902231: "-3,959 mi"}[q]
		check(Kit_.sign_(q) == want, "%d says %s, not %s" % [q, want, Kit_.sign_(q)])
	check(Kit_.sign_(Kit_.depth(79.999)) != "-3,959 mi", "the last number waits until he is there")
	var last := -1.0
	for i in 1600:
		check(Kit_.depth(i / 20.0) >= last, "always down")
		last = Kit_.depth(i / 20.0)

# ---------------------------------------------------------------- floors
func floors() -> void:
	var near := 0
	for s in 120: for st in 8:
		var forks: Array = [""]
		if st >= 2: for q in Kit_.TRACKS[{2: 20, 3: 20, 4: 40, 5: 40, 6: 60, 7: 60}[st]]: forks.append(q[0])
		for tk in forks: for extra in [false, true]:
			var list: Array = Plan.stretch(s, st, tk, extra, s == 0)
			check(list.size() == 10, "ten floors")
			var pairs := 0
			for b in list:
				check(b.holes.size() > 0, "a way out of floor %d" % b.n)
				for h in b.holes:
					check(h.x - h.w / 2 >= 0 and h.x + h.w / 2 <= 640, "hole inside the walls at %d, %d" % [b.n, h.x])
					if h.st:
						pairs += 1
						check(list[b.l].holes.any(func(q): return absf(q.x - h.x) < 1), "the second hole is under the first at %d" % b.n)
						# The easy hole and the double are on different sides of every place he can land
						for a in b.at: for w in b.holes: if not w.st: check((w.x - a) * (h.x - a) < 0, "nothing in the way on %d" % b.n)
				for i in b.holes.size(): for j in i: check(absf(b.holes[i].x - b.holes[j].x) >= (b.holes[i].w + b.holes[j].w) / 2 + 20, "holes apart on %d" % b.n)
				for a in b.at: for h in b.holes: if absf(a - h.home) < h.w / 2 and not b.quiet: near += 1
				for q in b.toys: check(q.a <= q.z and b.holes.all(func(h): return q.z < h.home - h.w / 2 or q.a > h.home + h.w / 2), "%s stays off the holes on %d" % [q.k, b.n])
				for q in b.picks: check(b.holes.all(func(h): return absf(q.x - h.home) > h.w / 2), "treats lie on the floor of %d" % b.n)
				check(not (b.boss and b.toys.size()) and not (b.quiet and (b.toys.size() or b.picks.size())), "nobody else at a boss or a puzzle")
			check(pairs == 2, "two doubles in every land")
	check(near == 0, "no fall goes straight on by accident, %d" % near)

# ---------------------------------------------------------------- puzzles
func sums() -> void:
	for op in ["add", "sub"]: for step in range(1, 9):
		var all: Array = Prac.legal(op, step)
		check(all.size() >= 9, "%s %d has %d sums" % [op, step, all.size()])
		for q in all:
			var c: int = Prac.answer(op, q[0], q[1])
			check(c >= 0 and c <= 100, "%s %s" % [op, q])
			for i in 3:
				var f: int = Prac.foil(rng, op, q[0], q[1], step)
				check(f != c and f >= 0 and f <= 100, "a wrong answer for %s %s is %d" % [op, q, f])
			for v in ["n_%d" % c, "now_%d" % c, ("rbp_%d" if op == "add" else "rbm_%d") % q[0], "wi_%d" % q[0], ("pl_%d" if op == "add" else "mi_%d") % q[1]]: check(voice(v), "voice " + v)
			if q[1] > 0: check(voice("w_%d" % q[1]), "voice w_%d" % q[1])
	# The ladder goes up after four good ones, and down again after misses
	var c := ConfigFile.new()
	for i in 4: Prac.note(c, {id = str(i), step = 1, kind = "add"}, true, false)
	check(c.get_value("rolly", "step_add") == 2, "one step up")
	for i in 3: Prac.note(c, {id = str(i), step = 2, kind = "add"}, false, false)
	check(c.get_value("rolly", "step_add") == 1, "one step down")
	Prac.note(c, {id = "x", step = 1, kind = "add"}, true, true)
	check(c.get_value("rolly", "tries_add").is_empty(), "help does not count")

func words() -> void:
	for strand in Kit_.STRANDS:
		var list: Array = Kit_.WORDS.get(strand, Kit_.ASKS.get(strand, []))
		check(list.size() == 16, "%s has %d" % [strand, list.size()])
		for i in 80:
			var q: Dictionary = Prac.word(rng, strand, [])
			check(q.two[q.key] == q.good and q.good.text != q.foil.text, "one right answer in " + q.id)
			for w in q.two:
				check(ResourceLoader.exists("res://art/%s.png" % w.pic), "picture " + w.pic)
			for v in q.lines + q.two[0].lines + q.two[1].lines + q.after: check(voice(v), "voice %s in %s" % [v, q.id])
	for k in Kit_.SAY: check(voice(k), "voice " + k)

# ---------------------------------------------------------------- parts
func catalog() -> void:
	check(Kit_.PARTS.size() == 32 and Kit_.BIG.size() == 8 and Kit_.PAIRS.size() == 28, "32 parts, 8 big toys, 28 pairs")
	var ids := {}
	for p in Kit_.PARTS:
		ids[p[0]] = true
		check(voice("ui_" + slug(p[2])) and voice("ui_" + slug(p[2] + " " + p[3])), "voice for " + p[2])
		check(p[3].split(" ").size() <= 5, "few words: " + p[3])
	check(ids.size() == 32, "all different")
	for a in 8: for b in range(a + 1, 8): check(Kit_.PAIRS.has("%d%d" % [a, b]), "a pair for %d and %d" % [a, b])
	for m in Kit_.MARBLES: check((m[2] == "" or ids.has(m[2])) and load("res://scripts/RollyPic.gd").SKINS.has(m[0]), "marble " + m[1])

func trip(s: int, pace := "normal") -> Object:
	var tr = Trip_.new()
	tr.seed_ = s
	tr.pace = pace
	return tr

## A child: looks first, sometimes goes the wrong way, and is not exact.
func child(tr, doubles: bool) -> void:
	var b: Dictionary = tr.now()
	var best = null
	for h in b.holes:
		if best == null or h.st == doubles and best.st != doubles: best = h
		elif h.st == best.st and absf(h.x - tr.x) < absf(best.x - tr.x): best = h
	var h := hash("%d-%d-%d" % [tr.seed_, tr.n, tr.tries]) % 100
	tr.target = tr.hole_x(best)
	if tr.since < 0.45 + h * 0.006: tr.target = -1
	elif h < 22 and tr.since < 1.9: tr.target = 640 - tr.target
	if tr.can_smash() and h % 5 == 0: tr.use_smash()
func go_on(tr, r: RandomNumberGenerator) -> void:
	match tr.state:
		"pick":
			check(tr.offer.size() >= 2 and tr.offer.all(func(q): return tr.rank(q) < 2), "something new to pick at %d" % tr.n)
			tr.gain(tr.offer[r.randi() % tr.offer.size()])
			tr.stop_done()
		"stop":
			if Kit_.TRACKS.has(tr.n): tr.tracks[tr.n] = Kit_.TRACKS[tr.n][r.randi() % 2][0]
			tr.cache.clear()
			tr.stop_done()
func robots() -> void:
	for pace in ["slow", "normal", "fast"]: for mode in ["roll", "learn"]:
		var sum := [0, 0, 0.0, 0]
		for s in 12:
			var tr = trip(s, pace)
			tr.mode = mode
			tr.first = s == 0
			tr.extra = s % 3 == 0
			tr.start()
			var picks := [0]
			var last := 0
			var ticks := 0
			while tr.state != "end" and ticks < 60 * 60 * 20:
				ticks += 1
				if tr.state == "roll":
					if tr.quiz(): tr.solved = true
					child(tr, s % 2 == 0)
				elif tr.state == "pick":
					picks[0] += 1
					check(tr.drops - last >= 10, "ten drops between two parts, %d" % (tr.drops - last))
					last = tr.drops
				go_on(tr, rng)
				tr.step(1 / 60.0)
				if ticks % 30 == 0: check(is_finite(tr.x) and tr.x >= 20 and tr.x <= 620 and tr.shields <= 3 and tr.smash <= 1, "inside at %d, x %.0f" % [tr.n, tr.x])
			check(tr.state == "end" and tr.n == 80, "%s %s trip %d gets to the center, now at %d" % [pace, mode, s, tr.n])
			check(picks[0] >= 2 and picks[0] <= 7, "%d parts to pick" % picks[0])
			check(tr.drops <= 80 and tr.drops >= 20 and tr.doubles <= 16, "%d drops, %d doubles" % [tr.drops, tr.doubles])
			sum[0] += tr.drops; sum[1] += tr.squishes; sum[2] += ticks / 60.0; sum[3] += tr.bonks
		print("%s %s: %d drops, %.1f squishes, %d seconds, %d bonks" % [pace, mode, sum[0] / 12, sum[1] / 12.0, sum[2] / 12, sum[3] / 12])
	# Somebody who never moves is caught three times, and then it is over. Without hearts it never is
	for hard in [true, false]:
		var tr = trip(3)
		tr.hard = hard
		tr.start()
		tr.n = 4
		tr.reset_floor()
		tr.moved = true
		for i in 60 * 90: tr.step(1 / 60.0)
		check(tr.state == "over" if hard else tr.state != "over" and tr.squishes > 4, "hearts %s: %s after %d" % [hard, tr.state, tr.squishes])
	# A puzzle never squishes anybody
	var tr = trip(5)
	tr.mode = "learn"
	tr.start()
	tr.n = 3
	tr.reset_floor()
	tr.solved = true
	tr.moved = true
	for i in 60 * 120: tr.step(1 / 60.0)
	check(tr.squishes == 0 and tr.n == 3, "a puzzle waits for two minutes")

## Every pair, switched on with every two parts that can make it, plays a while without trouble, and really does something.
func powers() -> void:
	for key in Kit_.PAIRS:
		var a: Array = Kit_.PARTS.filter(func(p): return p[1] == int(key[0]))
		var b: Array = Kit_.PARTS.filter(func(p): return p[1] == int(key[1]))
		for i in 4:
			var tr = trip(40 + i)
			tr.parts = {a[i][0]: 1, a[(i + 1) % 4][0]: 1, b[i][0]: 1, b[(i + 2) % 4][0]: 1}
			check(tr.pair(key) and not tr.big(int(key[0])), "pair " + key)
			tr.start()
			for n in 60 * 20:
				if tr.state == "roll": child(tr, true)
				elif tr.state in ["pick", "stop"]: tr.stop_done()
				tr.step(1 / 60.0)
			check(tr.n > 3, "goes on with %s, at %d" % [key, tr.n])
	for f in 8:
		var tr = trip(60 + f)
		for p in Kit_.PARTS: if p[1] == f: tr.parts[p[0]] = 2
		check(tr.big(f), "the big toy of family %d" % f)
		tr.start()
		for n in 60 * 40:
			if tr.state == "roll": child(tr, true)
			elif tr.state in ["pick", "stop"]: tr.stop_done()
			tr.step(1 / 60.0)
		check(tr.n > 8, "a full family plays, %d at %d" % [f, tr.n])
	# One at a time
	var say := {}
	var make := func(parts: Dictionary) -> Object:
		var tr = trip(9)
		tr.ev = func(w, _d = null): say[w] = say.get(w, 0) + 1
		tr.start()
		tr.parts = parts
		tr.n = 12
		tr.reset_floor()
		tr.now().toys = [Plan.toy(rng, "tick", 200, 300), Plan.toy(rng, "prickle", 400, 500)]
		tr.now().toys[0].x = 250.0
		tr.now().toys[1].x = 450.0
		tr.x = 320
		say.clear()
		return tr
	var tr = make.call({ding = 2})
	tr.arrive("hole")
	check(say.get("ring", 0) == 1 and tr.now().toys[0].stun > 0, "Ding rings and stuns")
	tr = make.call({cap = 2})
	tr.arrive("hole")
	check(tr.now().toys[0].chill > 0, "Snow Cap chills")
	tr = make.call({plug = 2})
	tr.arrive("hole")
	check(tr.now().toys.filter(func(q): return q.dead).size() == 1, "Plug In zaps one")
	tr = make.call({plug = 1, fork = 1})
	tr.arrive("hole")
	check(tr.now().toys.filter(func(q): return q.dead).size() == 2, "Forked Wire zaps two")
	tr = make.call({globe = 1})
	tr.warn()
	check(tr.now().toys.all(func(q): return q.ice > 0), "Snow Globe freezes")
	tr = make.call({wrap = 2})
	tr.parts = {}
	tr.gain("wrap")
	check(tr.shields == 2, "Bubble Wrap gives bubbles")
	tr.press()
	check(tr.shields == 1 and tr.pressure == 0.5 and tr.state == "roll", "and a bubble saves him")
	tr = make.call({gear = 2, long = 1})
	tr.warn()
	check(tr.hold > 0.9, "Long Bell holds the roof")
	tr = make.call({coat = 1})
	tr.safe = 0
	tr.bump(tr.now().toys[0])
	check(say.get("nope", 0) == 1, "Bouncy Coat says nope")
	tr = make.call({})
	tr.safe = 0
	tr.bump(tr.now().toys[1])
	check(say.get("bump", 0) == 1 and absf(tr.vx) > 100, "a bump pushes")
	# Landing on a head
	tr = make.call({})
	tr.x = 250
	tr.arrive("hole")
	check(tr.now().toys[0].dead and tr.bonks == 1, "bonk")
	tr = make.call({})
	tr.safe = 0
	tr.x = 450
	tr.arrive("hole")
	check(not tr.now().toys[1].dead, "but not on a prickly one")
	# The smash
	tr = make.call({})
	tr.smash = 1
	tr.n = 10
	tr.reset_floor()
	check(tr.use_smash() and tr.fall.n == 2 and tr.smash == 0, "a smash goes through two")
	for q in [[2, 1], [6, 1], [8, 1], [9, 1], [12, 1]]:
		tr = make.call({})
		tr.n = q[0]
		tr.reset_floor()
		check(tr.room_to_fall(3) == q[1], "from floor %d it stops in time, %d" % [q[0], tr.room_to_fall(3)])
	tr = make.call({})
	tr.n = 3
	tr.reset_floor()
	tr.smash = 1
	check(not tr.use_smash(), "no smash on a quiet floor")
	for k in Kit_.PICKS:
		tr = make.call({})
		tr.get_treat(k)
		check(say.get("treat", 0) == 1, "a %s works" % k)

# ---------------------------------------------------------------- falling and jumping
func physics() -> void:
	var made := {}
	for m in Kit_.MARBLES:
		check(Trip_.MADE.has(m[0]), "%s is made of something" % m[1])
		var tr = trip(7)
		tr.skin = m[0]
		tr.start()
		tr.n = 12
		tr.reset_floor()
		tr.now().toys = []
		tr.now().boxes = []
		tr.now().belts = []
		tr.now().hill = {}
		# How long a fall takes, and that his speed comes along
		var h: Dictionary = tr.now().holes[0]
		tr.x = h.x
		tr.vx = 200.0 if h.x < 320 else -200.0
		var way: float = signf(tr.vx)
		tr.drop(1, "hole", h.x, h.w / 2 - 18)
		var s := 0.0
		var half := 0.0
		while tr.state == "fall" and s < 3:
			tr.step(1 / 60.0)
			s += 1 / 60.0
			if half == 0 and tr.fall.y > 150: half = s
		check(s > 0.5 and s < 1.25, "%s falls for %.2f seconds" % [m[1], s])
		check(half > s * 0.6, "and faster at the end")
		check((tr.x - h.x) * way > 20, "in a curve, %.0f to the side" % absf(tr.x - h.x))
		made[m[0]] = s
		# A jump goes up and comes down
		tr = trip(7)
		tr.skin = m[0]
		tr.start()
		tr.n = 12
		tr.reset_floor()
		tr.now().toys = []
		tr.hold = 3.0
		check(tr.jump() and not (tr.step(0.1) != null), "%s jumps" % m[1])
		check(not tr.jump(), "but not in the air")
		var top := 0.0
		for i in 240:
			tr.hold = 3.0
			tr.step(1 / 60.0)
			top = maxf(top, tr.high)
		check(top > 90 and top < 480 and tr.high == 0 and tr.n == 12, "%s jumps %.0f high" % [m[1], top])
	check(made.galaxy > made.rolly and made.rolly > made.steel and made.steel > made.gold, "every marble falls its own way, %s" % made)
	# Through every kind of hole he goes on the way he was going, and nothing takes him back to the middle
	for s in 12: for f in range(0, 79): for way in [-1.0, 1.0]:
		var tr = trip(s)
		tr.start()
		tr.n = f
		tr.reset_floor()
		var b: Dictionary = tr.now()
		for h in b.holes:
			tr.n = f
			tr.reset_floor()
			tr.state = "roll"
			tr.x = h.x - way * (h.w / 2 - 20)
			tr.vx = way * 260
			tr.target = h.x
			tr.drop(2 if h.st else 1, "double" if h.st else "hole", h.x, h.w / 2 - 18)
			var last: float = tr.x
			var back := 0.0
			var wall := false
			for i in 200:
				if tr.state != "fall" or tr.n != f: break
				tr.step(1 / 60.0)
				if tr.n != f: break  # down
				wall = wall or tr.x <= 32 or tr.x >= 608
				if not wall: back = maxf(back, (last - tr.x) * way)
				last = tr.x
			check(back < 0.5 and (wall or (last - h.x) * way > 0), "goes on from floor %d, back %.1f, at %.0f from %.0f" % [f + 1, back, last, h.x])
			if tr.state == "roll" and not wall: check(tr.vx * way > 60, "and rolls on below floor %d, %.0f" % [f + 1, tr.vx])
	# Over a small one, down on a head, and over a hole
	var tr = trip(9)
	tr.start()
	tr.n = 12
	tr.reset_floor()
	var tick: Dictionary = Plan.toy(rng, "tick", 200, 300)
	tick.x = 250.0
	tr.now().toys = [tick]
	tr.safe = 0
	tr.x = 250
	tr.high = 120
	tr.up = -10
	tr.hold = 3
	for i in 60: if not tick.dead: tr.step(1 / 60.0)
	check(tick.dead and tr.up > 300, "down on a head is a bonk, and up again")
	tr = trip(9)
	tr.start()
	tr.n = 12
	tr.reset_floor()
	tr.now().toys = []
	tr.now().boxes = []
	var h: Dictionary = tr.now().holes[0]
	var left: bool = h.x > 320
	tr.since = 1
	tr.hold = 3
	tr.x = h.x + (-130 if left else 130)
	tr.target = 620.0 if left else 20.0
	tr.vx = 370.0 if left else -370.0
	tr.jump()
	for i in 24: tr.step(1 / 60.0)
	check(tr.state == "roll" and tr.n == 12, "he can hop over a hole")
	# A heavy roof leaves less room
	tr = trip(9)
	tr.start()
	tr.n = 12
	tr.reset_floor()
	tr.now().toys = []
	tr.hold = 9
	tr.pressure = 0.9
	tr.jump()
	for i in 30:
		tr.step(1 / 60.0)
		check(tr.high <= tr.floor_y() - 180 - 47, "never up into the roof")
	# The small ones stay on their floor and go on walking while he falls
	tr = trip(9)
	tr.start()
	tr.n = 12
	tr.reset_floor()
	tr.drop(1, "hole", tr.now().holes[0].x)
	tr.step(1 / 60.0)
	check(tr.state == "fall", "he falls")

# ---------------------------------------------------------------- saves
func keeping() -> void:
	var tr = trip(21)
	tr.start()
	for i in 60 * 50:
		if tr.state == "roll": child(tr, true)
		if i < 60 * 49: go_on(tr, rng)
		tr.step(1 / 60.0)
		if i % 97 != 0 or tr.state in ["fall", "squish", "end"]: continue
		var text := JSON.stringify(tr.pack())
		var two = Trip_.new()
		check(two.unpack(JSON.parse_string(text)), "opens again at %d" % tr.n)
		check(two.n == tr.n and two.drops == tr.drops and two.parts == tr.parts and two.bolts == tr.bolts and two.tracks == tr.tracks and two.offer == tr.offer and absf(two.smash - tr.smash) < 0.001, "and nothing is lost at %d" % tr.n)
		check(two.now().holes.map(func(h): return h.home) == tr.now().holes.map(func(h): return h.home), "the same floor")
	for junk in [{}, {v = 2}, {v = 1}, {v = 1, mode = 5}]: check(not Trip_.new().unpack(junk), "junk is not a trip")

# ---------------------------------------------------------------- by finger
func there(r, x: float) -> Vector2: return r.o + Vector2(x, 800) * r.k
func by_finger() -> void:
	app.open("arcade")
	await until("arcade")
	check(app.screen.row.size() == 8, "eight cabinets")
	await frames(5)
	app.screen.go("rolly")
	await until("rolly")
	await frames(8)
	var r = app.screen
	check(r.size.y > r.size.x, "it stands upright")
	var view := Rect2(Vector2.ZERO, root.get_visible_rect().size)
	for p in ["title", "jar", "bag", "gear"]:
		r.go_page(p)
		await frames(4)
		for b in buttons(r):
			check(view.grow(2).encloses(b.get_global_rect()), "%s: a button hangs off" % p)
			check(minf(b.size.x, b.size.y) >= 66, "%s: a button is too small, %s" % [p, b.size])
	r.go_page("bag")
	await frames(2)
	app.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await frames(4)
	check(app.where == "rolly" and r.page == "title", "back closes a page first")
	r.rng.seed = 77
	r.begin("roll", true)
	await frames(10)
	var tr = r.trip
	check(tr.n == 0 and tr.state == "roll", "a trip starts")
	await frames(300)
	check(tr.pressure == 0, "the roof waits for the first finger")
	var ticks := 0
	var cards := 0
	tr.picked_at = -6
	while tr.n < 10 and ticks < 60 * 90:
		ticks += 1
		match tr.state:
			"roll":
				var h: Dictionary = tr.now().holes[0]
				if tr.since > 0.4 and ticks % 6 == 0:
					down(there(r, tr.hole_x(h)))
					move(there(r, tr.hole_x(h)) + Vector2(1, 0))
			"pick":
				up(Vector2.ZERO)
				await frames(4)
				var b: Array = buttons(r)
				check(b.size() == tr.offer.size() + 1, "three cards and a swap, %d" % b.size())
				var had: int = tr.parts.size()
				# A finger that rests on a card hears it, and does not take it
				root.get_node("Sound").hush()
				var words: String = b[1].get_meta("read")
				down(middle(b[1]))
				await frames(50)
				check(app.reader.last == words if "reader" in app else load("res://scripts/Reader.gd").me.last == words, "holding a card reads it, " + words)
				up(middle(b[1]))
				await frames(6)
				check(tr.state == "pick" and tr.parts.size() == had and not b[1].disabled, "and listening does not take it")
				await tap(middle(b[0]))
				await frames(4)
				check(tr.parts.size() == had + 1 and tr.state != "pick", "a card is taken")
				cards += 1
		await process_frame
	up(Vector2.ZERO)
	check(cards >= 1, "a card on the way")
	check(tr.n == 10 and tr.state == "stop", "the first land by finger, at %d, %s, %d squishes" % [tr.n, tr.state, tr.squishes])
	await frames(6)
	var wallet: int = save.wallet()
	check(wallet > 0, "a land brings stars")
	# Out in the middle, and back in the same place
	var at := [tr.n, tr.drops, tr.parts.duplicate()]
	await tap(middle(buttons(r).filter(func(b): return b.icon_name == "home")[0]))
	await until("arcade")
	await frames(6)
	check(root.content_scale_size == app.WIDE, "the arcade lies flat again")
	var top: Dictionary = load("res://scripts/Arcade.gd").top("rolly")
	check(top.get("s", "") == "-1,000 ft", "the cabinet knows how deep, %s" % top)
	app.screen.go("rolly")
	await until("rolly")
	await frames(5)
	r = app.screen
	r.begin("roll")
	await frames(4)
	check([r.trip.n, r.trip.drops, r.trip.parts] == at, "and the trip goes on, %d" % r.trip.n)
	# Tips come and go, and nothing ever waits for them
	r.roll_on("")
	await frames(4)
	r.trip.moved = true
	var since: float = r.trip.since
	r.tip("roll", "Roll to the hole!")
	await frames(40)
	check(r.trip.since > since + 0.5, "a tip does not stop the game")
	# The phone is put away
	r.propagate_notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	await frames(2)
	since = r.trip.since
	await frames(60)
	check(r.trip.since == since, "put away means wait")
	await tap(there(r, 320))
	await frames(4)
	check(not r.napping, "a finger wakes it")
	# A swipe up is a jump, a swipe to the side is not
	r.trip.n = 12
	r.trip.state = "roll"
	r.trip.reset_floor()
	r.trip.now().toys = []
	await frames(30)
	r.trip.hold = 3
	r.trip.up = 0
	r.trip.high = 0
	r.trip.now().boxes = []
	r.trip.x = 320.0 + (210.0 if r.trip.now().holes.all(func(h): return h.x < 430) else 0.0)
	r.trip.x = r.trip.clear_x(r.trip.now(), r.trip.x)
	var here: float = r.trip.x
	down(there(r, here))
	for i in 2:
		await process_frame
		move(there(r, here) + Vector2(i * 16, 0))
	check(r.trip.high == 0, "sideways is rolling")
	for i in 7:
		await process_frame
		move(there(r, here) + Vector2(16, -i * 30))
	await frames(3)
	check(r.trip.high > 20 and r.trip.state == "roll", "a swipe up jumps, %.0f high, %s" % [r.trip.high, r.trip.state])
	up(there(r, here))
	await frames(100)
	r.trip.n = 12
	r.trip.state = "roll"
	r.trip.reset_floor()
	r.trip.now().toys = []
	await frames(30)
	# A second finger smashes while the first one steers
	r.trip.smash = 1.0
	r.trip.state = "roll"
	var n: int = r.trip.n
	down(there(r, r.trip.x), 0)
	await frames(2)
	down(r.smash_at(), 1)
	await frames(100)
	up(r.smash_at(), 1)
	up(there(r, 320), 0)
	check(r.trip.n > n, "two fingers: roll and smash, %d and %d" % [n, r.trip.n])
	# Another player has another trip, and takes it along when leaving
	var two: int = save.add_player(-2, "Ezra")
	app.open("arcade")
	await frames(4)
	save.switch_to(two)
	save.cfg.set_value("first", "on", false)
	app.open("rolly")
	await frames(5)
	check(app.screen.kept("roll").is_empty(), "Ezra starts his own")
	app.screen.begin("roll")
	app.screen.keep()
	check(FileAccess.file_exists(save.folder(two) + "rolly/roll.json"), "in his own folder")
	app.open("arcade")
	await frames(4)
	save.switch_to(1)
	save.remove_player(two)
	check(not FileAccess.file_exists(save.folder(two) + "rolly/roll.json"), "a player who leaves takes it along")

func learning() -> void:
	app.open("rolly")
	await frames(5)
	var r = app.screen
	for about in ["math", "words"]:
		r.put("about", about)
		r.begin("learn", true)
		for wrong in [0, 1]:
			r.trip.n = 3 + wrong * 10
			r.trip.state = "roll"
			r.trip.due.clear()
			r.trip.reset_floor()
			r.happened("quiet")
			await frames(60)
			check(r.quiz.size() > 0, "a puzzle about " + about)
			var n: int = r.trip.n
			var bolts: int = r.trip.bolts
			var key: int = r.quiz.key if wrong == 0 else 1 - r.quiz.key
			var x: float = r.trip.now().holes[key].x
			for i in 400:
				if r.trip.n > n: break
				if i % 5 == 0:
					down(there(r, x))
					move(there(r, x) + Vector2(1, 0))
				await process_frame
			up(Vector2.ZERO)
			check(r.trip.n == n + 1, "both answers go on")
			check(r.model.size() > 0 and r.model.right == (wrong == 0), "and the answer is shown")
			check(r.trip.hold > 1, "while the floor waits")
	check(save.cfg.has_section("std"), "the skills page hears about it")
	# Just Roll never asks anything
	r.begin("roll", true)
	r.trip.n = 3
	r.trip.reset_floor()
	r.happened("quiet")
	await frames(5)
	check(r.quiz.is_empty(), "no questions in Just Roll")

func the_end() -> void:
	var r = app.screen
	r.begin("roll", true)
	r.trip.n = 79
	r.trip.drops = 62
	r.trip.state = "roll"
	r.trip.reset_floor()
	r.trip.x = 320
	for i in 200:
		if r.page == "end": break
		r.trip.target = 320.0
		await process_frame
	check(r.page == "end" and r.trip.n == 80, "the center")
	check(r.cfg("drops", 0) == 63 and r.have("earth") and not r.have("gold"), "63 drops, and the Little Earth")
	check(r.kept("roll").is_empty(), "the trip is done")
	await frames(60)
	await tap(r.size / 2)
	await frames(30)
	check(load("res://scripts/Arcade.gd").top("rolly").s == "63 drops", "the cabinet says so")
	# Fewer is better, more changes nothing
	for q in [[70, 63], [58, 58]]:
		r.begin("roll", true)
		r.trip.n = 80
		r.trip.drops = q[0]
		r.happened("end")
		check(r.cfg("drops", 0) == q[1], "%d drops leave the record at %d" % q)
	check(r.have("gold"), "and 58 wins the Golden Seam")
	app.open("menu")
	await frames(6)
	check(root.get_node("Sound").missing.is_empty(), "silent lines: %s" % [root.get_node("Sound").missing])
