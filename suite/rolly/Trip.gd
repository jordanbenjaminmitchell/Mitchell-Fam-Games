extends RefCounted
## One trip to the center of the Earth: the marble, the floors, the roof, and what every part does. Nothing is drawn or said here.
## Whatever happens is told through `ev`, and the screen turns that into pictures and sound.
const Kit := preload("res://rolly/Kit.gd")
const Planner := preload("res://rolly/Planner.gd")
const WIDE := 640.0
const R := 24.0
const LOW := 660.0             # where a floor starts
const TOP := 180.0             # the bottom of the roof
const GAP := 300.0
const TIMES := [6.4, 5.9, 5.5, 5.1, 4.8, 4.5, 4.3, 4.1]
const SLAB := 36.0             # how thick a floor is
## What every marble is made of: how hard it is pulled down, its top speed in a fall, and how well it bounces
const MADE := {rolly = [980.0, 760.0, 0.34], cat = [860.0, 700.0, 0.4], steel = [1480.0, 980.0, 0.14], aggie = [1120.0, 820.0, 0.24], galaxy = [560.0, 480.0, 0.46], glow = [720.0, 580.0, 0.4], shooter = [1240.0, 900.0, 0.26], earth = [1360.0, 900.0, 0.2], gold = [1600.0, 1040.0, 0.12]}
const HOP := 600.0             # how hard he pushes off. A light marble goes higher
const PICK_EVERY := 10         # drops between two parts, at least
const PACES := {slow = 1.5, normal = 0.9, fast = 0.56}
var ev := func(_what: String, _data = null) -> void: pass
# ---- what is kept
var mode := "roll"             # roll is just for fun, learn has a puzzle on the quiet floors
var seed_ := 1
var n := 0                     # floors that are done
var drops := 0
var doubles := 0
var parts := {}                # id: 1 or 2
var skin := "rolly"
var hard := false              # three hearts
var hearts := 3
var shields := 0
var bolts := 0
var smash := 0.0               # 1 is ready
var tracks := {}               # the floor of the fork: what was picked
var pace := "normal"
var first := false             # the very first trip has an easy first pair
var extra := false             # two puzzles in every land
var taken := {}                # treats on this floor that are gone
var state := "roll"            # roll, fall, squish, pick, stop, over, end
var picked_at := 0             # how many drops there were at the last part
var due: Array = []            # stops that are still to come: pick, stop, end
var offer: Array = []
var swaps := 0
var bonks := 0
var squishes := 0
var wishes := 0
# ---- what is going on now
var cache := {}
var x := 200.0
var vx := 0.0
var high := 0.0                # how far he is over the floor
var up := 0.0                  # how fast he goes up
var rolled := 0.0
var size := 1.0
var pressure := 0.0
var t := 0.0
var since := 0.0               # since he landed
var target := -1.0             # where the finger is
var keys := 0.0
var moved := false
var hold := 0.0
var slow := 0.0
var slow_by := 0.0
var clock := 0.0
var safe := 0.0
var giant := 0.0
var jack := 0.0
var tries := 0
var fl := {}                   # what already happened on this floor
var fall := {}                 # {p = how far of it is done, n = floors, y = feet fallen, v = speed, how, hole, half}
var squish := 0.0
var land_ := {}                # what happened in this land
var past: Array = []
var trail: Array = []          # frost: [x, seconds]
var guards := 0
var after := ""                # how he came to this floor
var bt := 0.0                  # the clock of the boss
var stall := 0.0
var wave := -1.0
var streak := 0
var solved := false            # the puzzle on this floor was released
var secs := 18.0

func rank(id: String) -> int: return parts.get(id, 0)
func rivets(f: int) -> int:
	var c := 0
	for p in Kit.PARTS: if p[1] == f: c += rank(p[0])
	return c
func big(f: int) -> bool: return rivets(f) >= 4
func pair(k: String) -> bool: return rivets(int(k[0])) >= 2 and rivets(int(k[1])) >= 2
func val(id: String, one: float, two: float, none := 0.0) -> float: return [none, one, two][rank(id)]
func once(k: String, many := 1) -> bool:
	if fl.get(k, 0) >= many: return false
	fl[k] = fl.get(k, 0) + 1
	return true

func land_of(f: int) -> int: return (f - 1) / 10
func track_for(s: int) -> String: return tracks.get({2: 20, 3: 20, 4: 40, 5: 40, 6: 60, 7: 60}.get(s, 0), "")
## Floor f, counted from 1. There is nothing under the last one.
func board(f: int) -> Dictionary:
	if f < 1 or f > Kit.FLOORS: return {}
	var s := land_of(f)
	if not cache.has(s): cache[s] = Planner.stretch(seed_, s, track_for(s), extra and mode == "learn", first)
	return cache[s][(f - 1) % 10]
func now() -> Dictionary: return board(mini(n + 1, Kit.FLOORS))
func quiz() -> bool: return mode == "learn" and now().quiet
func boss() -> bool: return now().boss

func start() -> void:
	shields = 0
	hearts = 3
	if skin != "rolly":
		for m in Kit.MARBLES: if m[0] == skin and m[2] != "": gain(m[2], 1)
	x = now().at[0]
	state = "roll"
	reset_floor()

# ---------------------------------------------------------------- moving
func top_speed() -> float: return 380.0 * (1 + val("zip", 0.15, 0.3)) * (1.08 if skin == "shooter" else 1.0)
func made() -> Array: return MADE.get(skin, MADE.rolly)
func pull() -> float: return made()[0] * (1.2 if giant > 0 else 1.0)
func fast() -> bool: return absf(vx) > top_speed() * 0.72
func floor_y() -> float: return lerpf(LOW, TOP + R * 2, pressure)
func hill_y(b: Dictionary, at: float) -> float:
	return 0.0 if b.get("hill", {}).is_empty() else b.hill.h * cos(TAU * (at - b.hill.x) / b.hill.p)
func hole_w(h: Dictionary) -> float:
	var w: float = h.w + (26.0 if tries >= 2 else 0.0)
	if is_stitched(h): w += val("rim", 20, 40) + (24.0 if fl.has("sling") else 0.0)
	return w
## A double can only be done from above.
func is_stitched(h: Dictionary) -> bool: return h.st
func hole_x(h: Dictionary) -> float:
	return h.home + (0.0 if h.slide == 0 else clampf(sin(t * 0.9) * 1.6, -1, 1) * h.slide)

func force_scale() -> float: return [1.0, 0.45, 0.0][rank("treads")]

func step(d: float) -> void:
	t += d
	for k in ["hold", "slow", "safe", "giant", "jack", "stall"]: set(k, maxf(0, get(k) - (d if state == "roll" else 0.0)))
	clock = maxf(0, clock - (d if state == "roll" else 0.0))
	size = move_toward(size, 1.75 if giant > 0 else 1.0, d * 4)
	match state:
		"fall": return falling(d)
		"squish": return squishing(d)
		"roll": pass
		_: return
	since += d
	var b := now()
	var was := x
	# Puzzle and quiet floors roll him to the middle first, and wait for a new finger
	if b.quiet and not fl.has("cradle"):
		x = move_toward(x, 320, d * 420)
		rolled += x - was
		vx = 0
		if x == 320: fl.cradle = 1
		return
	var go := 0.0
	if target >= 0: go = clampf((target - x) * 8.0, -top_speed(), top_speed())
	elif keys != 0: go = keys * top_speed()
	if quiz() and not solved: go = 0
	if go != 0 and absf(go) > 20: moved = true
	var ground := high <= 0
	var rate := 1500.0 * (1 + val("zip", 0.25, 0.5))
	if signf(go) != signf(vx) and absf(vx) > 20: rate = 2100.0 * (1 + val("brakes", 0.4, 0.8))
	elif absf(go) < absf(vx): rate = 1900.0 * (1 + val("brakes", 0.4, 0.8))
	for q in b.slick: if x > q[0] and x < q[1] and not boss(): rate *= 0.4
	if not ground: rate = 620.0
	var old := vx
	# In the air he keeps his speed, unless somebody steers
	if ground or go != 0: vx = move_toward(vx, go, rate * d)
	if fast(): fl.fast = t
	# Turning round and stopping both set things off
	if fl.has("fast") and t - fl.fast < 0.5:
		if signf(vx) != signf(old) and old != 0 and absf(go) > 90: turned()
		if absf(vx) < 15 and absf(go) < 15 and absf(old) >= 15: stopped()
	var push := 0.0
	if not b.quiet:
		if ground: for q in b.belts: if x > q[0] and x < q[1]: push += q[2]
		if ground and not b.hill.is_empty(): push += -b.hill.h * TAU / b.hill.p * sin(TAU * (x - b.hill.x) / b.hill.p) * 300.0
		push += boss_push(b)
	x += (vx + push * force_scale()) * d
	var side := R * minf(size, 1.3)
	if x < side or x > WIDE - side:
		if absf(vx) > 160: wall(signf(vx))
		x = clampf(x, side, WIDE - side)
	rolled += x - was
	travel(absf(x - was), b)
	past.append(x)
	if past.size() > 100: past.pop_front()
	# The sweep between the last place and this one decides, so a fast ball never jumps over a hole
	var hit := fly(d)
	if high <= 5 and up <= 0 and catch_hole(b, was): return
	if hit: spring()
	if not b.quiet:
		crowd(b, d)
		if state != "roll": return
		grab(b, d)
		if state != "roll": return
	if b.boss: act_boss(b, d)
	roof(d, b)

## Up in the air and down again. True when he touches the floor.
func fly(d: float) -> bool:
	if high <= 0 and up <= 0: return false
	up -= pull() * d
	high += up * d
	var room := maxf(0, floor_y() - TOP - R * 2 * size)
	if high > room and up > 0:
		high = room
		up *= -0.3
		ev.call("ceiling")
	if high > 0: return false
	high = 0
	return true
func spring() -> void:
	var v := -up
	up = v * made()[2] if v > 170 else 0.0
	ev.call("tap", v)

## He can hop over small ones, boxes and holes, or come down on a head.
func jump() -> bool:
	if state != "roll" or high > 16 or now().quiet and not fl.has("cradle") or quiz() and not solved: return false
	moved = true
	up = HOP
	high = maxf(high, 0.1)
	ev.call("jump")
	return true

func catch_hole(b: Dictionary, was: float, now_ := false) -> bool:
	if since < 0.12 and not now_: return false
	for h in b.holes:
		var hx := hole_x(h)
		var half := hole_w(h) / 2 - 18
		if maxf(was, x) < hx - half or minf(was, x) > hx + half: continue
		if quiz() and not solved: continue
		x = clampf(x, hx - half, hx + half)
		if quiz(): ev.call("answer", b.holes.find(h))
		drop(2 if is_stitched(h) else 1, "double" if is_stitched(h) else "hole", hx, half)
		return true
	return false

func turned() -> void:
	if not once("turn"): return
	if pair("02"): ring(140)
	if pair("03"): chill(210)
func stopped() -> void:
	if not once("stop"): return
	if rank("watch"): more_time(val("watch", 0.9, 1.5))
	if pair("05"): more_time(0.8)
func wall(side: float) -> void:
	vx = -side * 230
	ev.call("wall", side)
	if once("gong", rank("gong")): ring(150)
	elif once("bankring") and (pair("25") or pair("26")): ring(120)
	if pair("07") and once("sling"): ev.call("sling")
	if track_for(land_of(n + 1)) == "bump" and land_.get("bump", 0) < 2 and once("bumpb"):
		land_.bump = land_.get("bump", 0) + 1
		bubble()

func travel(far: float, b: Dictionary) -> void:
	if b.quiet: return
	fl.far = fl.get("far", 0.0) + far
	land_.far = land_.get("far", 0.0) + far
	if rank("soap") and land_.far > val("soap", 1100, 750) and not land_.has("soap"):
		land_.soap = 1
		bubble()
	if rank("sock") and fl.far > val("sock", 360, 240) * (fl.get("sock", 0) + 1) and once("sock", 2): spark(1, 900)
	if pair("06") and fl.far > 300 and once("dyn"): spark(1, 900)
	if rank("trail") and high <= 0 and far > 0.5 and (trail.is_empty() or absf(trail[-1][0] - x) > 16): trail.append([x, val("trail", 1.1, 2.0)])

# ---------------------------------------------------------------- the roof
func more_time(s: float) -> void:
	hold = minf(3.2, hold + s)
	ev.call("time")
func roof(d: float, b: Dictionary) -> void:
	for q in trail: q[1] -= d
	trail = trail.filter(func(q): return q[1] > 0)
	if n == 0 and not moved: return
	if since < 0.45 or hold > 0: return
	if b.quiet:
		if quiz():
			# Nobody is ever squished for thinking
			if solved and moved: pressure = minf(0.72, pressure + d / secs * 0.72)
			return
		pressure = minf(0.7, pressure + d / 16.0)
		return
	var time: float = TIMES[b.s] * PACES[pace] + (2.0 if b.l == 1 else 0.0) + (2.2 if b.boss else 0.0) + minf(tries, 4) * 1.2
	var less := minf(0.45, val("gear", 0.1, 0.18) + (slow_by if slow > 0 else 0.0) + (0.25 if fl.has("night") else 0.0))
	pressure += d / time * (1 - less) * (0.5 if clock > 0 else 1.0)
	if pressure > 0.65 and once("warn"): warn()
	if pressure > 0.85 and big(5) and once("cuckoo"):
		pressure = 0.55
		ev.call("cuckoo")
	if pressure >= 1: press()

func warn() -> void:
	ev.call("warn")
	if rank("long"): more_time(val("long", 1.0, 1.7))
	if rank("globe"): freeze_all(val("globe", 1.6, 2.6))
	if pair("35"):
		chill(900)
		slow_by = 0.25
		slow = 2
	if pair("56"): spark(2, 900)

func press() -> void:
	squishes += 1
	if shields > 0:
		shields -= 1
		pressure = val("foam", 0.25, 0.0, 0.5)
		safe = 1.4
		fl.erase("warn")
		ev.call("popshield")
		if pair("14"): for q in now().picks.duplicate(): take(now(), q)
		if pair("24"): ring(300)
		if pair("34"): freeze_all(2.2)
		if pair("45"): more_time(1.4)
		return
	state = "squish"
	squish = 0
	vx = 0
	high = 0
	up = 0
	ev.call("squish")

func squishing(d: float) -> void:
	squish += d
	if squish < 1.15: return
	tries += 1
	streak = 0
	if hard:
		hearts -= 1
		if hearts <= 0:
			state = "over"
			ev.call("over")
			return
		if hearts == 1: ev.call("lastheart")
	state = "roll"
	x = clear_x(now(), now().at[0])
	reset_floor(true)
	ev.call("retry")

func reset_floor(again := false) -> void:
	pressure = 0
	since = 0
	vx = 0
	high = 0
	up = 0
	hold = val("tea", 0.7, 1.2)
	slow = 0
	clock = 0
	fl = {}
	trail.clear()
	past.clear()
	wave = -1
	bt = 0
	safe = maxf(safe, 0.9)
	guards = 2 if big(6) else 0
	solved = false
	if not again:
		tries = 0
		taken = {}
	moved = moved and n > 0
	if boss() and now().l == 8 and not again and big(4): while shields < 2: bubble()

# ---------------------------------------------------------------- falling
## Where he can stand on a floor: never on a hole.
func clear_x(b: Dictionary, want: float) -> float:
	var at := clampf(want, R + 4, WIDE - R - 4)
	for h in b.holes:
		var edge: float = hole_w(h) / 2 + h.slide + 8
		if absf(at - h.home) < edge:
			var a: float = h.home - edge
			var z: float = h.home + edge
			at = a if (absf(at - a) < absf(at - z) or z > WIDE - R) and a > R else z
	for q in b.boxes: if q.hp > 0 and absf(at - q.x) < 44: at = q.x + (46 if at > q.x else -46)
	return clampf(at, R + 2, WIDE - R - 2)

## How many floors a smash can go through from here. It never skips a boss, a quiet floor or the end of a land.
func room_to_fall(want: int) -> int:
	var c := 1
	while c < want:
		var f := n + 1 + c
		if f > Kit.FLOORS or land_of(f) != land_of(n + 1): break
		var b := board(f)
		if b.quiet or b.l in [4, 8, 9, 10]: break
		c += 1
	return c

func can_smash() -> bool: return state == "roll" and smash >= 1 and not now().quiet
func use_smash() -> bool:
	if not can_smash(): return false
	smash = 0
	drop(room_to_fall(2), "smash", x)
	return true

func drop(many: int, how: String, hx: float, half := 34.0) -> void:
	var quick := since < 3.2
	streak = streak + 1 if quick else 0
	after = how
	# Treats on the floors that go by
	for i in range(1, many):
		var b := board(n + 1 + i)
		var k := rank("pocket") if rank("pocket") < 2 else 9
		var list: Array = b.picks.duplicate()
		list.sort_custom(func(p, q): return p.k == "heart" and q.k != "heart")
		for q in list:
			if k <= 0: break
			k -= 1
			get_treat(q.k, false)
	# He takes his speed along, so he falls in a curve
	fall = {p = 0.0, n = many, how = how, hole = hx, half = half, y = 0.0, v = maxf(70, -up) if how in ["hole", "double"] else 430.0, press = pressure, chute = now().chute and how == "hole"}
	if how == "double": doubles += 1
	state = "fall"
	vx = clampf(vx, -330, 330)
	high = 0
	up = 0
	target = -1 if now().quiet else target
	ev.call("drop", how)
	charge(0.09 * many + (0.16 if how == "double" else 0.0) + (0.04 if quick else 0.0) if how in ["hole", "double"] else 0.0)

func falling(d: float) -> void:
	var was: float = fall.y
	fall.v = minf(made()[1], fall.v + pull() * d)
	fall.y += fall.v * d
	var side := R * minf(size, 1.3)
	var old := x
	if fall.chute:
		# The slide under a quiet floor leads to the middle
		var q := clampf((fall.y - 20) / 240.0, 0, 1)
		x = lerpf(x, lerpf(fall.hole, now().out[0], q * q * (3 - 2 * q)), minf(1, d * 14))
		vx = clampf((x - old) / maxf(d, 0.001), -260, 260)
	else:
		# A finger can lean him a little
		var go := 0.0
		if target >= 0: go = clampf((target - x) * 5.0, -300, 300)
		elif keys != 0: go = keys * 300
		if go != 0: vx = move_toward(vx, go, 420 * d)
		# Down through two holes, or down on the boss: the way is straight
		var narrow: bool = fall.how == "double" and fall.y < 300 + SLAB + R or boss()
		if narrow and fall.y > SLAB: vx = lerpf(vx, (fall.hole - x) * 7, 1 - exp(-d * 9))
		x += vx * d
		if x < side or x > WIDE - side:
			if absf(vx) > 90: ev.call("tock")
			x = clampf(x, side, WIDE - side)
			vx *= -0.6
		# The edges of the hole
		for i in (2 if fall.how == "double" else 1):
			if fall.y < i * 300 - 8 or fall.y > i * 300 + SLAB + R - 8: continue
			# He slides along the edge until he is under it, and then flies on
			if absf(x - fall.hole) > fall.half:
				x = fall.hole + signf(x - fall.hole) * fall.half
				vx *= 1 - 1.5 * d
	rolled += x - old + signf(vx) * 40 * d
	for i in range(1, fall.n): if was < i * 300 and fall.y >= i * 300:
		# Breaking through a floor slows him down
		if fall.how in ["smash", "drill"]: fall.v *= 0.6
		ev.call("through", i)
	fall.p = minf(1, fall.y / (300.0 * fall.n))
	if fall.p < 1: return
	land()

func land() -> void:
	var how: String = fall.how
	var s := land_of(n + 1)
	var bonked := boss()
	var old := n
	n += fall.n
	drops += 1
	x = clampf(x, R, WIDE - R)
	var v: float = fall.v
	var side := vx
	due.clear()
	for f in range(old + 1, n + 1):
		if f < Kit.FLOORS and drops - picked_at >= PICK_EVERY and not "pick" in due: due.append("pick")
		if f == Kit.FLOORS: due.append("end")
		elif f % 10 == 0: due.append("stop")
	if bonked: ev.call("bossbonk", [s, (old % 10) - 7])
	if n % 10 == 0:
		land_ = {}
		if rank("wrap") and n < Kit.FLOORS: for i in rank("wrap"): bubble()
	if n >= Kit.FLOORS:
		state = "end"
		due.clear()
		ev.call("end")
		return
	reset_floor()
	state = "roll"
	if not now().quiet:
		vx = side * 0.85
		up = v * made()[2]
	ev.call("land", how)
	if due.size(): return next_stop()
	# Somebody who comes down right over the next hole goes straight on
	if not now().quiet:
		up = -v * 0.7
		if catch_hole(now(), x, true): return
		up = v * made()[2]
	arrive(how)

## Everything that happens when he touches a new floor.
func arrive(how: String) -> void:
	var b := now()
	if b.quiet:
		fl.erase("cradle")
		ev.call("quiet")
		return
	# Right on somebody's head
	for q in b.toys:
		if q.dead or absf(q.x - x) > R * size + Kit.TOYS[q.k][1] + 8: continue
		if Kit.TOYS[q.k][2] or q.ice > 0 or giant > 0:
			pop(q, "bonk")
			up = maxf(up, 360)
		else: bump(q)
	for q in b.boxes: if q.hp > 0 and absf(q.x - x) < R * size + 22:
		crash(q)
		up = maxf(up, 300)
	var dbl := how == "double"
	if rank("sweep"): for q in b.picks.duplicate(): if absf(q.x - x) < val("sweep", 170, 280): take(b, q)
	if big(1): for q in b.picks.duplicate(): take(b, q)
	if dbl or how in ["smash", "drill"]: ring(150 + (val("comet", 80, 160) if dbl else 0.0))
	if big(2): ring(900)
	elif rank("ding"): ring(val("ding", 130, 210))
	elif pair("23"): ring(130)
	if rank("cap"): chill(val("cap", 190, 320))
	elif pair("36"): chill(150)
	if rank("plug"): spark(1, val("plug", 210, 340))
	if dbl:
		if rank("comet"): more_time(val("comet", 1, 2))
		if rank("wish"):
			wishes += 1
			if rank("wish") == 2 or wishes % 2 == 0: bubble()
		if track_for(b.s) == "star" and land_.get("star", 0) < 2:
			land_.star = land_.get("star", 0) + 1
			bubble()
		if big(7): charge(0.5)
		if pair("17"): get_treat("bolt", false)
		if pair("27"): for q in b.toys: stun(q, 1.8)
		if pair("37"): freeze_all(1.8)
		if pair("47"): fl.soap = 1
		if pair("57"): fl.night = 1
		if pair("67"): spark(3, 900)
	if rank("nut") and randf_from(n) < val("nut", 0.45, 0.85): get_treat("bolt", false)

func randf_from(k: int) -> float:
	var r := RandomNumberGenerator.new()
	r.seed = hash("%d-%d" % [seed_, k])
	return r.randf()

# ---------------------------------------------------------------- stops
func next_stop() -> void:
	if due.is_empty():
		state = "roll"
		since = 0
		arrive(after)
		return
	match due[0]:
		"pick":
			swaps = 0
			deal()
			picked_at = drops
			state = "pick"
		"stop": state = "stop"
	ev.call(due[0])
func stop_done() -> void:
	due.pop_front()
	next_stop()

func deal() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = hash("offer-%d-%d-%d" % [seed_, n, swaps])
	var all: Array = Kit.PARTS.filter(func(p): return rank(p[0]) < 2)
	if parts.size() <= 1 and picked_at == 0 and swaps == 0:
		offer = ["magnet", "wrap", "ding"].filter(func(p): return rank(p) < 2)
		if offer.size() == 3: return
	for i in range(all.size() - 1, 0, -1):
		var j := r.randi_range(0, i)
		var q = all[i]
		all[i] = all[j]
		all[j] = q
	offer = []
	var best := -1
	for f in 8: if rivets(f) > 0 and rivets(f) < 4 and (best < 0 or rivets(f) > rivets(best)): best = f
	# One for the family that is growing, one that would light up a pair, and a surprise
	var want: Array = [func(p): return p[1] == best, func(p): return opens(p).size() > 0, func(p): return rivets(p[1]) == 0, func(_p): return true, func(_p): return true, func(_p): return true]
	for w in want:
		for p in all:
			if offer.size() < 3 and not p[0] in offer and w.call(p):
				offer.append(p[0])
				break

## The pair powers and the big toy that this part would switch on.
func opens(p: Array) -> Array:
	var f: int = p[1]
	var out: Array = []
	# A part always comes with both of its rivets
	var was := rivets(f)
	var then := was + 2 - rank(p[0])
	if was < 4 and then >= 4: out.append("B%d" % f)
	if was < 2 and then >= 2: for g in 8: if g != f and rivets(g) >= 2: out.append(Kit.pair_key(f, g))
	return out

func swap_cost() -> int: return [3, 2, 1][rank("belt")]
func swap() -> bool:
	if bolts < swap_cost(): return false
	bolts -= swap_cost()
	swaps += 1
	deal()
	return true

func gain(id: String, many := 2) -> Array:
	var news := opens(Kit.part(id))
	parts[id] = mini(2, rank(id) + many)
	if id == "wrap":
		bubble()
		if rank(id) == 2: bubble()
	return news

func bubble() -> void:
	if shields >= 3: return
	shields += 1
	ev.call("bubble")

func charge(k: float) -> void:
	var was := smash
	smash = minf(1, smash + k)
	if smash >= 1 and was < 1: ev.call("ready")

# ---------------------------------------------------------------- treats
func reach() -> float: return val("magnet", 120, 200, 44) + (110.0 if pair("01") and fast() else 0.0) + (900.0 if jack > 0 else 0.0) + (20.0 if giant > 0 else 0.0)
func grab(b: Dictionary, d: float) -> void:
	for q in b.picks.duplicate():
		if taken.has(q.id): continue
		var far := absf(q.x - x)
		if far > reach(): continue
		if far > 46: q.x = move_toward(q.x, x, d * 760)
		else: take(b, q)
		if state != "roll": return

func take(b: Dictionary, q: Dictionary) -> void:
	if taken.has(q.id): return
	taken[q.id] = 1
	b.picks.erase(q)
	if once("pick"):
		if pair("12"): ring(150)
		if pair("13"): chill(230)
		if pair("15"):
			slow_by = 0.25
			slow = 2
		if pair("16"): spark(1, 900)
	get_treat(q.k)

func get_treat(k: String, here := true) -> void:
	ev.call("treat", k)
	match k:
		"bolt":
			bolts = mini(99, bolts + 1)
			charge(0.07)
		"bubble": bubble()
		"heart":
			if hard and hearts < 3: hearts += 1
			else: bubble()
		"snow": if here: freeze_all(4)
		"bell": if here: ring(900)
		"clock": clock = 4
		"jack": jack = 9
		"giant": giant = 8
		"drill": if here and state == "roll": drop(room_to_fall(3), "drill", x)

# ---------------------------------------------------------------- rings, snow and sparks
func alive() -> Array: return now().toys.filter(func(q): return not q.dead)
func flinch() -> void: if boss() and once("flinch", 2): stall = 0.6
func stun(q: Dictionary, s: float) -> void: q.stun = maxf(q.stun, s + val("deep", 0.5, 1.0))
func ring(rad: float) -> void:
	rad += val("deep", 70, 140)
	ev.call("ring", rad)
	flinch()
	for q in alive():
		if absf(q.x - x) > rad: continue
		stun(q, 1.1)
		q.x = clampf(q.x + signf(q.x - x) * 50, q.a, q.z)
		if pair("23"): cold(q)
	for q in now().boxes: if q.hp > 0 and absf(q.x - x) < rad: crash(q)
	if once("ring"):
		if pair("25"): more_time(0.8)
		if pair("26"): spark(1, 900)

func cold(q: Dictionary) -> void:
	if big(3): q.ice = maxf(q.ice, 2.2)
	else: q.chill = maxf(q.chill, 1.8)
func chill(rad: float) -> void:
	ev.call("chill", rad)
	flinch()
	for q in alive(): if absf(q.x - x) < rad: cold(q)
	if pair("36") and once("snowlight"): spark(1, 900)
func freeze_all(s: float) -> void:
	ev.call("freeze")
	flinch()
	for q in alive(): q.ice = maxf(q.ice, s)
func spark(many: int, rad: float) -> void:
	var list := alive().filter(func(q): return absf(q.x - x) < rad)
	list.sort_custom(func(p, q): return absf(p.x - x) < absf(q.x - x))
	if list.is_empty():
		var wood: Array = now().boxes.filter(func(q): return q.hp > 0 and absf(q.x - x) < rad)
		if wood.size():
			ev.call("spark", wood[0].x)
			crash(wood[0])
		elif boss(): flinch()
		return
	for i in mini(list.size(), many + rank("fork")):
		ev.call("spark", list[i].x)
		pop(list[i], "spark")

func pop(q: Dictionary, why: String) -> void:
	if q.dead: return
	q.dead = true
	bonks += 1
	charge(0.14)
	ev.call("pop", [q, why])
	if why == "bonk" or bonks % 3 == 0: get_treat("bolt", false)
func crash(q: Dictionary) -> void:
	q.hp = 0
	ev.call("crash", q)
	get_treat(q.gift)

# ---------------------------------------------------------------- the small ones
func bump(q: Dictionary) -> void:
	if safe > 0: return
	safe = 1.0
	q.rest = 1.6
	if pair("46") and once("plasma"): spark(2, 900)
	if fl.has("soap") and fl.soap == 1:
		fl.soap = 2
		return ev.call("nope", q)
	if once("coat", rank("coat")): return ev.call("nope", q)
	if guards > 0:
		guards -= 1
		return ev.call("nope", q)
	if rank("fuse") and once("fuse", 1 if rank("fuse") == 1 else 9):
		ev.call("spark", q.x)
		pop(q, "spark")
	var side := signf(x - q.x) if x != q.x else 1.0
	vx = side * 300
	ev.call("bump", q)

func crowd(b: Dictionary, d: float) -> void:
	move_toys(b, d)
	for q in b.toys:
		if q.dead: continue
		if absf(q.x - x) > R * size + Kit.TOYS[q.k][1] - 8: 
			if rank("ball") and q.ice <= 0 and q.stun <= 0 and absf(q.x - x) < val("ball", 110, 160) and once("ball", rank("ball")):
				q.ice = 1.8
				ev.call("frost", q)
			continue
		# Over them, or down on their heads
		if high > 46 or high > 14 and up > 0: continue
		if high > 6 and up < -60:
			if Kit.TOYS[q.k][2] or q.ice > 0 or giant > 0: pop(q, "bonk")
			else: bump(q)
			up = 430
			continue
		if giant > 0: pop(q, "crush")
		elif q.ice > 0 or q.stun > 0: pop(q, "ice" if q.ice > 0 else "bonk")
		elif q.rest > 0: continue
		elif fast() and (big(0) or once("stripe", [0, 1, 9][rank("stripe")])):
			stun(q, 0.6)
			ev.call("zoom", q)
		elif fast() and pair("04"): pop(q, "crush")
		else: bump(q)
	for q in b.boxes:
		if q.hp <= 0 or absf(q.x - x) > R * size + 22 or high > 44: continue
		if high > 6 and up < -60:
			crash(q)
			up = 380
			continue
		if absf(vx) > 230 or rank("boxes") or giant > 0:
			crash(q)
			if rank("boxes") == 2: bolts += 1
			if state != "roll": return
		else:
			x = q.x + (R * size + 22) * (1 if x > q.x else -1)
			vx = 0

## They also walk on the floor below, so a drop can be timed to land on somebody.
func move_toys(b: Dictionary, d: float) -> void:
	for q in b.toys:
		if q.dead:
			q.gone += d
			continue
		q.stun = maxf(0, q.stun - d)
		q.ice = maxf(0, q.ice - d)
		q.chill = maxf(0, q.chill - d)
		q.rest = maxf(0, q.rest - d)
		if q.stun > 0 or q.ice > 0: continue
		for w in trail: if b == now() and absf(w[0] - q.x) < 26: cold(q)
		var k := d * (0.45 if q.chill > 0 else 1.0)
		q.t += k
		var here := b == now()
		match q.k:
			"tick", "clunk", "dozer", "dinghy", "prickle":
				var v: float = {tick = 88.0, clunk = 150.0, dozer = 125.0, dinghy = 70.0, prickle = 62.0}[q.k]
				if q.go > 0: q.go -= k
				else:
					q.x += q.dir * v * k
					if q.x <= q.a or q.x >= q.z:
						q.x = clampf(q.x, q.a, q.z)
						q.dir = -q.dir
						q.go = {tick = 0.4, clunk = 1.7, dozer = 1.6, dinghy = 1.4, prickle = 0.8}[q.k]
			"huffy":
				# Puffs his cheeks first, then rolls to where Rolly was
				if q.go > 0:
					q.go -= k
					q.x = clampf(q.x + q.dir * 170 * k, q.a, q.z)
					if q.go <= 0: q.t = 0
				elif q.t > 2.4 and here:
					q.dir = signf(x - q.x) if x != q.x else 1.0
					q.go = 0.8
			"pad":
				if q.t > 3.4:
					q.t = 0
					if here and absf(x - q.x) < 170 and safe <= 0 and since > 1:
						vx = clampf(vx + signf(x - q.x) * 330, -430, 430)
						ev.call("echo", q)
			"copy":
				if here and past.size() > 90 and since > 1.5: q.x = clampf(move_toward(q.x, past[past.size() - 90], 260 * k), q.a, q.z)

# ---------------------------------------------------------------- the bosses
## Every boss does one thing, tells it first, and always leaves a way: [what, seconds of warning, seconds it lasts, seconds of rest]
const MOVES := [["block", 1.1, 1.4, 1.5], ["slam", 1.2, 0.5, 1.5], ["block", 1.1, 1.2, 1.3], ["tilt", 1.0, 2.0, 1.2], ["slam", 1.1, 0.5, 1.0], ["wave", 1.1, 1.5, 1.3], ["wind", 1.0, 2.2, 1.2], ["mix", 1.1, 1.4, 1.5]]
func boss_move(b: Dictionary) -> String:
	var m: String = MOVES[b.s][0]
	return ["block", "tilt", "none"][b.l - 8] if m == "mix" else m
## Where in its turn it is: {w = warning 0 to 1, a = acting 0 to 1, lane, turn}
func boss_turn(b: Dictionary) -> Dictionary:
	var m: Array = MOVES[b.s]
	var all: float = m[1] + m[2] + m[3]
	var q := fmod(bt, all)
	var turn := int(bt / all)
	var spots := [220.0, 420.0] if b.l != 8 else [(b.at[0] + b.holes[0].x) / 2, 640 - (b.at[0] + b.holes[0].x) / 2]
	return {w = clampf(q / m[1], 0, 1), a = clampf((q - m[1]) / m[2], 0, 1) if q > m[1] else 0.0, lane = spots[turn % 2], turn = turn}
func act_boss(b: Dictionary, d: float) -> void:
	if stall > 0: return
	var was := boss_turn(b)
	bt += d
	var u := boss_turn(b)
	if was.w < 1 and u.w >= 1: ev.call("bossact", [b.s, u.lane])
	if u.a <= 0 or u.a >= 1: return
	match boss_move(b):
		"block":
			if absf(x - u.lane) < R * size + 34 and high < 62:
				x = u.lane + (R * size + 34) * (1 if x > u.lane else -1)
				vx = 0
		"slam":
			if absf(x - u.lane) < R + 46 and safe <= 0 and giant <= 0:
				safe = 1.2
				vx = (1 if x > u.lane else -1) * 380
				ev.call("bump", {x = u.lane, k = "boss"})
		"wave":
			var w := lerpf(-40, 680, u.a) if u.turn % 2 == 0 else lerpf(680, -40, u.a)
			if absf(w - x) < 26 and safe <= 0 and high < 36:
				safe = 0.7
				vx = (1 if u.turn % 2 == 0 else -1) * 360
				ev.call("echo", {x = x})
func boss_push(b: Dictionary) -> float:
	if not b.boss or stall > 0: return 0
	var u := boss_turn(b)
	if u.a <= 0 or u.a >= 1: return 0
	var way := 1.0 if u.turn % 2 == 0 else -1.0
	match boss_move(b):
		"tilt": return way * 150 * sin(u.a * PI)
		"wind": return way * 170 * sin(u.a * PI)
	return 0

# ---------------------------------------------------------------- keeping it
const KEPT := ["mode", "seed_", "n", "drops", "doubles", "parts", "skin", "hard", "hearts", "shields", "bolts", "smash", "tracks", "pace", "first", "extra", "state", "due", "offer", "swaps", "bonks", "squishes", "wishes", "x", "after", "picked_at"]
func pack() -> Dictionary:
	var d := {v = 1}
	for k in KEPT: d[k] = get(k)
	d.taken = taken.keys()
	d.x = x
	return d
func unpack(d: Dictionary) -> bool:
	if int(d.get("v", 0)) != 1: return false
	# A trip from before the parts were ten drops apart
	if not d.has("picked_at"): d.picked_at = d.get("drops", 0)
	for k in KEPT:
		if not d.has(k): return false
		var was = get(k)
		var v = d[k]
		if was is int: set(k, int(v))
		elif was is float: set(k, float(v))
		elif typeof(was) == typeof(v): set(k, v.duplicate() if v is Dictionary or v is Array else v)
		else: return false
	if n < 0 or n >= Kit.FLOORS: return false
	for k in parts.keys(): parts[k] = clampi(int(parts[k]), 1, 2)
	for k in parts.keys(): if Kit.part(k).is_empty(): parts.erase(k)
	var tr := {}
	for k in tracks: tr[int(k)] = str(tracks[k])
	tracks = tr
	if not state in ["roll", "pick", "stop"]: state = "roll"
	if state != "roll" and due.is_empty(): state = "roll"
	offer = offer.filter(func(q): return not Kit.part(str(q)).is_empty())
	if state == "pick" and offer.is_empty(): deal()
	reset_floor()
	x = clear_x(now(), x)
	for k in d.get("taken", []): taken[int(k)] = 1
	now().picks = now().picks.filter(func(q): return not taken.has(q.id))
	return true
