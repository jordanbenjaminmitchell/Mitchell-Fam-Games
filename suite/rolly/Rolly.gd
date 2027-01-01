extends Control
## Rolly Boy: a marble rolls from hole to hole, all the way down to the middle of the Earth, while Mister Flat and the floor try to squish him.
## Trip.gd plays, Planner.gd builds the floors, and this draws it, listens to fingers and talks. Nothing here ever stops the game to explain it.
const Kit := preload("res://rolly/Kit.gd")
const Trip := preload("res://rolly/Trip.gd")
const Practice := preload("res://rolly/Practice.gd")
const Pic := preload("res://scripts/RollyPic.gd")
const Fam := preload("res://scripts/Fam.gd")
const Keys := preload("res://scripts/Keys.gd")
const TICK := 1.0 / 60
const LANDING := ["wood", "rail", "stone", "thump", "thump", "stone", "metal", "glass"]
const BIGWORDS := {bonk = "Bonk!", ice = "Smash!", crush = "Crunch!", spark = "Zap!"}
var main
var app
var page := "title"            # title, play, jar, bag, gear, end
var trip                       # the one that is played now
var t := 0.0
var acc := 0.0
var k := 0.75                  # how big the board is drawn
var o := Vector2.ZERO
var napping := false           # the phone was put away: wait for a finger
var finger := false
var grip := Vector2.INF        # where the finger was when he dropped. It steers again when it moves
var pressed_new := true        # a finger that was down before a puzzle does not answer it
var bits: Array = []           # {p, v, c, t, r}
var words: Array = []          # {p, s, t}
var rings: Array = []          # {p, r, t, c}
var zaps: Array = []           # [from, to, t]
var boss_x := 320.0
var boss_flat := 0.0
var boss_dizzy := 0.0
var shake := 0.0
var flash := 0.0
var flash_c := Color.WHITE
var tip_s := ""
var tip_t := 9.0
var toast: Array = []          # powers that were just made: [what, name, says]
var toast_t := 0.0
var quiz := {}
var quiz_t := 0.0
var helped := false
var model := {}
var model_t := 9.0
var turn := 0
var rng := RandomNumberGenerator.new()
var fx := {}
var loop := AudioStreamPlayer.new()
var cam := 660.0               # where the floor he is on is drawn
var cam_n := 0
var late := 0.0                # how far the picture is behind
var place := Vector2.ZERO      # the finger right now
var swipes := {}               # finger: where it was in the last moments, [[time, place], ...]
var ghost: Array = []          # where he just was, for the ribbon
var won: Array = []            # marbles that were won on this trip
var old_best := 0
var better := false
var poked := Vector2.ZERO      # the floating at the center
var drift := Vector2.ZERO
var drift_v := Vector2.ZERO
var toys: Array = []           # the boss toys at the center: {p, v, hop}
var jar: Array = []            # marbles in the jar: {id, p, v, a}
var clink := 0.0
var pops: Array = []

func cfg(key: String, other: Variant) -> Variant: return Save.cfg.get_value("rolly", key, other)
func put(key: String, v: Variant) -> void:
	Save.cfg.set_value("rolly", key, v)
	Save.write()
func have(id: String) -> bool: return id == "rolly" or id in cfg("marbles", [])

func _ready() -> void:
	rng.randomize()
	clip_contents = true
	add_child(loop)
	for n in ["wood", "rail", "stone", "thump", "metal", "glass", "plunk", "plink", "warn", "boop", "smash", "ring", "spark", "ice", "bonk"]:
		var p := AudioStreamPlayer.new()
		p.stream = load("res://sfx/rb_%s.wav" % n)
		p.volume_db = -6
		add_child(p, false, Node.INTERNAL_MODE_BACK)
		fx[n] = p
	remove_child(loop)
	add_child(loop, false, Node.INTERNAL_MODE_BACK)
	loop.stream = load("res://sfx/rb_roll.wav")
	loop.volume_db = -60
	resized.connect(_size)
	Art.tidy_pics()
	DirAccess.make_dir_recursive_absolute(Save.folder() + "rolly")
	Sound.tune("meadow")
	_size()
	say(["rb_hi"])

func play(n: String, pitch := 1.0) -> void:
	fx[n].pitch_scale = pitch
	fx[n].play()
func say(lines: Array) -> void: Sound.say(lines)
## Something nice to hear, but only when nobody is talking.
func chat(lines: Array) -> void: if Sound.quiet(): Sound.say(lines)

func _size() -> void:
	k = minf(size.x / 700.0, size.y / 1270.0)
	o = Vector2((size.x - 640 * k) / 2, maxf(0, (size.y - 1270 * k) * 0.3))
	build()

# ---------------------------------------------------------------- trips that are kept
func file(mode: String) -> String: return Save.folder() + "rolly/%s.json" % mode
func keep() -> void:
	if trip == null or trip.state in ["over", "end"]: return
	var d: Dictionary = trip.pack()
	d.turn = turn
	var path := file(trip.mode)
	var f := FileAccess.open(path + ".new", FileAccess.WRITE)
	if f == null: return
	f.store_string(JSON.stringify(d))
	f.close()
	if FileAccess.file_exists(path): DirAccess.rename_absolute(path, path + ".old")
	DirAccess.rename_absolute(path + ".new", path)
func kept(mode: String) -> Dictionary:
	for path in [file(mode), file(mode) + ".old"]:
		if not FileAccess.file_exists(path): continue
		var j := JSON.new()
		if j.parse(FileAccess.get_file_as_string(path)) == OK and j.data is Dictionary and int(j.data.get("v", 0)) == 1: return j.data
	return {}
func forget(mode: String) -> void:
	for e in ["", ".old", ".new"]: if FileAccess.file_exists(file(mode) + e): DirAccess.remove_absolute(file(mode) + e)

func begin(mode: String, fresh := false) -> void:
	trip = Trip.new()
	trip.ev = happened
	var d := {} if fresh else kept(mode)
	if d.is_empty() or not trip.unpack(d):
		trip = Trip.new()
		trip.ev = happened
		trip.mode = mode
		trip.seed_ = rng.randi() % 1000000
		trip.pace = cfg("pace", "normal")
		trip.hard = cfg("hard", false)
		trip.extra = cfg("extra", false)
		trip.skin = cfg("skin", "rolly")
		trip.first = int(cfg("trips", 0)) == 0
		put("trips", int(cfg("trips", 0)) + 1)
		turn = 0
		trip.start()
		say(["rb_go"])
	else: turn = int(d.get("turn", 0))
	put("last", mode)
	old_best = cfg("drops", 0)
	won.clear()
	for a in [bits, words, rings, zaps, ghost, toast]: a.clear()
	quiz = {}
	model = {}
	boss_x = 320
	boss_flat = 0
	cam_n = trip.n
	late = 0
	cam = trip.floor_y()
	swipes.clear()
	page = "play"
	Sound.tune(Kit.LOOK[trip.now().s][5])
	if trip.state == "roll" and trip.now().quiet: happened("quiet")
	build()

func leave() -> void:
	keep()
	main.open("menu")
func _exit_tree() -> void:
	keep()
	Sound.music.volume_db = -15
func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT] and page == "play" and trip and trip.state == "roll":
		keep()
		napping = true
		let_go()

## Back closes what is open first.
func step_back() -> bool:
	if page in ["jar", "bag", "gear"]:
		go_page("title")
		return true
	return false
func go_page(p: String) -> void:
	page = p
	if p == "jar": fill_jar()
	build()

# ---------------------------------------------------------------- tips
## A few words near the bottom. The game goes on, and every tip comes only a few times ever.
func tip(id: String, s: String, many := 1) -> void:
	var seen: Dictionary = cfg("tips", {}).duplicate()
	if int(seen.get(id, 0)) >= many: return
	seen[id] = int(seen.get(id, 0)) + 1
	put("tips", seen)
	tip_s = s
	tip_t = 0
	chat(["rb_tip_" + id])

# ---------------------------------------------------------------- what happens in the trip
func here() -> Vector2: return Vector2(trip.x, ball_y())
func happened(what: String, d = null) -> void:
	match what:
		"drop":
			play("plunk", rng.randf_range(0.95, 1.05))
			ghost.clear()
			if finger: grip = place
			if quiz.size(): quiz = {}
			if d == "double":
				words.append({p = here(), s = "Double!", t = 0.0})
				chat(["rb_double" + ("2" if trip.doubles % 2 else "")])
				if trip.doubles == 1: win("cat")
			elif d in ["smash", "drill"]:
				play("smash")
				shake = 1
				burst(here(), 22, Color(Kit.LOOK[trip.now().s][3]))
		"through": play("plink", 1.0 + 0.12 * d)
		"tock": play("thump", 1.9)
		"ceiling": play("thump", 1.3)
		"jump": Sound.play("boing", 1.7)
		"tap":
			if d > 260: play(LANDING[trip.now().s], 1.35)
		"wall":
			play("thump", 1.6)
			burst(Vector2(616 if d > 0 else 24, ball_y()), 4, Color("fbf3e0"))
		"land":
			settle()
			# A finger that is held farther on, the way he goes, still counts
			if grip != Vector2.INF and absf(trip.vx) > 20:
				var on: float = (grip.x - o.x) / k
				if signf(on - trip.x) == signf(trip.vx) and absf(on - trip.x) > 60:
					grip = Vector2.INF
					steer(place)
			play(LANDING[trip.now().s], rng.randf_range(0.94, 1.06))
			burst(here() + Vector2(0, 20), 5, Color(Kit.LOOK[trip.now().s][4]))
			landed()
		"pop":
			var at := Vector2(d[0].x, shelf(0) - 30)
			play("bonk" if d[1] != "ice" else "ice", rng.randf_range(0.9, 1.15))
			words.append({p = at, s = BIGWORDS[d[1]], t = 0.0})
			burst(at, 12, Color(["f2c14e", "c4472d", "6aa5c9", "5f9f57"][trip.bonks % 4]))
			if d[1] == "bonk": tip("bonk", "Bonk!")
			var n: int = int(cfg("bonks", 0)) + 1
			Save.cfg.set_value("rolly", "bonks", n)
			if n >= 50: win("galaxy")
		"crash":
			play("smash", 1.5)
			burst(Vector2(d.x, shelf(0) - 24), 14, Color("e6c39a"))
		"treat":
			if d == "bolt":
				Sound.play("coin", 1 + (trip.bolts % 8) * 0.05)
				return
			Sound.play("sparkle")
			burst(here(), 10, Color("fff0c0"))
			if d in ["giant", "drill", "jack", "snow", "clock", "bell", "heart"]: chat(["rb_" + d])
		"bubble": Sound.play("pop", 1.3)
		"ring":
			play("ring", clampf(1.5 - d / 700.0, 0.6, 1.4))
			rings.append({p = here(), r = minf(d, 720), t = 0.0, c = Color("ffe9a8")})
		"chill":
			play("ice", 1.3)
			rings.append({p = here(), r = minf(d, 720), t = 0.0, c = Color("bfe6f7")})
		"freeze":
			play("ice", 0.8)
			glow(Color("bfe6f7"), 0.5)
			tip("snow", "Bump the frozen ones!")
		"frost": play("ice", 1.6)
		"spark":
			play("spark", rng.randf_range(0.9, 1.2))
			zaps.append([here(), Vector2(d, shelf(0) - 26), 0.0])
		"popshield":
			Sound.play("splash", 1.2)
			burst(here(), 18, Color("bfe3ee"))
			words.append({p = here(), s = "Pop!", t = 0.0})
		"squish":
			play("boop")
			shake = 0.8
			chat(["rb_boop"] if trip.squishes < 3 or trip.squishes % 3 == 0 else ["rb_flat2"])
		"retry":
			Sound.play("pop")
			if trip.now().quiet: happened("quiet")
			if trip.tries == 2: tip("hole", "Find a hole!", 3)
			keep()
		"lastheart": say(["rb_heart1"])
		"over":
			Sound.play("dizzy")
			say(["rb_over"])
			forget(trip.mode)
			score()
			build.call_deferred()
		"warn": play("warn")
		"cuckoo":
			Sound.play("cluck", 1.3)
			words.append({p = here() - Vector2(0, 30), s = "Cuckoo!", t = 0.0})
		"ready":
			Sound.play("ding", 1.3)
			tip("smash", "Smash is ready!", 3)
		"zoom": words.append({p = here(), s = "Zoom!", t = 0.0})
		"nope":
			Sound.play("boing", 1.3)
			words.append({p = here(), s = "Nope!", t = 0.0})
		"bump":
			Sound.play("bump")
			shake = 0.3
			burst(here(), 6, Color.WHITE)
			if d.k == "prickle": tip("prickle", "Ouch! Prickly!", 2)
		"echo":
			Sound.play("honk", 1.4)
			rings.append({p = Vector2(d.x, shelf(0) - 24), r = 120, t = 0.0, c = Color.WHITE})
		"bossact":
			play(["thump", "rail", "smash", "thump", "smash", "ring", "metal", "smash"][d[0]], 0.8)
			shake = maxf(shake, 0.25)
		"bossbonk":
			# He lands right on its head
			settle()
			play("bonk", 0.7)
			Sound.play("boing", 0.7)
			boss_flat = 1
			boss_dizzy = 1.4
			shake = 1
			words.append({p = Vector2(trip.x, shelf(0) - 100), s = ["Bonk!", "BONK!", "K.O.!"][clampi(d[1], 0, 2)], t = 0.0})
			burst(Vector2(trip.x, shelf(0) - 100), 26, Color("f2c14e"))
			if d[1] == 2: say(["rb_w%d" % d[0]])
		"quiet":
			if trip.mode == "learn": ask()
		"answer": answered(d)
		"pick":
			keep()
			say(["rb_mo%d" % (1 + trip.n / 10 % 3)])
			build.call_deferred()
		"stop":
			keep()
			rested()
			build.call_deferred()
		"end": finished()

## After every landing: real places that went by, the land that starts here, and the save.
func landed() -> void:
	var was := Kit.depth(trip.n - trip.fall.n)
	var now_ := Kit.depth(trip.n)
	for q in Kit.SIGHTS: if was < q[0] and now_ >= q[0]: chat([q[2]])
	if was < Kit.MILE and now_ >= Kit.MILE: say(["rb_mile"])
	elif trip.n <= 3 and int(cfg("trips", 0)) <= 2: chat(["rb_d%d" % trip.n])
	if trip.n > int(cfg("floor", 0)): Save.cfg.set_value("rolly", "floor", trip.n)
	# What was asked shows its answer for a moment, and the floor waits for it
	if model.size():
		model_t = 0
		trip.hold = maxf(trip.hold, 2.6)
	var b: Dictionary = trip.now()
	boss_flat = 0 if not b.boss else boss_flat
	if b.boss and b.l == 8:
		boss_x = 320
		say(["rb_b%d" % b.s])
		tip("boss", "Drop on his head!", 2)
	if b.holes.size() > 1 and b.holes[1].st: tip("double", "Two holes! One drop!", 2)
	elif b.toys.size() and trip.n >= 2: tip("jump_pc" if Fam.PC else "jump", "Up arrow: jump!" if Fam.PC else "Swipe up to jump!", 3)
	keep()

## Ten floors are done.
func rested() -> void:
	var s: int = trip.n / 10
	Sound.play("win")
	Save.earn(2)
	say(["rb_s%d" % s] if s < 8 else [])
	for m in {2: "steel", 3: "aggie", 6: "glow", 7: "shooter"}: if s >= m: win({2: "steel", 3: "aggie", 6: "glow", 7: "shooter"}[m])
	score()
	Save.log_day("levels")

func win(id: String) -> void:
	if have(id): return
	var l: Array = cfg("marbles", []).duplicate()
	l.append(id)
	put("marbles", l)
	won.append(id)
	Sound.play("sparkle", 0.8)
	toast.append(["marble", id, ""])
	Sound.add(["rb_newmarble"])

## The farthest and the fewest. Only a whole trip counts for the fewest.
func score() -> void:
	put("floor", maxi(int(cfg("floor", 0)), trip.n))

func finished() -> void:
	# Everything is written down before the party starts
	forget(trip.mode)
	better = old_best == 0 or trip.drops < old_best
	if better: Save.cfg.set_value("rolly", "drops", trip.drops)
	Save.cfg.set_value("rolly", "wins", int(cfg("wins", 0)) + 1)
	put("floor", Kit.FLOORS)
	win("earth")
	if trip.drops <= 60: win("gold")
	Save.earn(5)
	Save.log_day("levels")
	page = "end"
	drift = Vector2.ZERO
	drift_v = Vector2(20, -60)
	toys.clear()
	for i in 8: toys.append({p = Vector2.from_angle(TAU * i / 8) * 250, v = Vector2.from_angle(i * 2.4) * 16, hop = 0.0})
	Sound.play("win")
	glow(Color("fff6d8"), 1.0)
	say(["rb_center", "rb_took"] + load("res://scripts/Act.gd").say_num(trip.drops) + ["rb_drops"] + (["rb_record"] if better and old_best > 0 else []) + ["rb_float"])
	Sound.tune("space")
	build.call_deferred()

# ---------------------------------------------------------------- the puzzles
func ask() -> void:
	quiz = Practice.next(rng, cfg("about", "both"), cfg("ops", "both"), turn, Save.cfg)
	turn += 1
	quiz_t = 0
	helped = false
	pressed_new = false
	trip.secs = quiz.secs
	repeat()
	build.call_deferred()
func repeat() -> void:
	if quiz.is_empty(): return
	say(quiz.lines + ["rb_left"] + quiz.two[0].lines + ["rb_right"] + quiz.two[1].lines)
func answered(i: int) -> void:
	if quiz.is_empty(): return
	var right: bool = i == quiz.key
	Practice.note(Save.cfg, quiz, right, helped)
	if not helped:
		if quiz.step > 0: Save.note("%d%s%d" % [quiz.a, "+" if quiz.kind == "add" else "-", quiz.b], right)
		Save.note_std(quiz.std, right)
	Save.write()
	model = quiz.duplicate()
	model.right = right
	model_t = 0
	Sound.play("sparkle" if right else "ding")
	say(([["rb_yes1", "rb_yes2"][turn % 2]] if right else ["rb_look"]) + quiz.after)
	build.call_deferred()

# ---------------------------------------------------------------- fingers
func let_go() -> void:
	finger = false
	swipes.erase(0)
	if trip:
		trip.target = -1
		trip.keys = 0
func smash_at() -> Vector2: return Vector2(size.x - 88, size.y - 104)
func _gui_input(e: InputEvent) -> void:
	if page == "end":
		if e is InputEventMouseButton and e.pressed: poke(e.position)
		return
	if page == "jar":
		if e is InputEventMouseButton and e.pressed: for q in jar: if q.p.distance_to(e.position) < 42: q.v += (q.p - e.position).normalized() * 300 + Vector2(0, -420)
		return
	if page != "play" or trip == null: return
	if e is InputEventScreenTouch and e.index > 0 and e.pressed and e.position.distance_to(smash_at()) < 84: smash()
	if e is InputEventScreenDrag and e.index > 0: swipe(e.index, e.position)
	elif e is InputEventScreenTouch and e.index > 0: swipes[e.index] = [[t, e.position]]
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			napping = false
			if not finger and e.position.distance_to(smash_at()) < 78: return smash()
			finger = true
			swipes[0] = [[t, e.position]]
			grip = Vector2.INF
			pressed_new = true
			steer(e.position)
		else: let_go()
	elif e is InputEventMouseMotion and finger:
		steer(e.position)
		swipe(0, e.position)
## A quick way up with any finger is a jump, also in the middle of steering.
func swipe(who: int, p: Vector2) -> void:
	var list: Array = swipes.get(who, [])
	list.append([t, p])
	while list.size() > 1 and t - list[0][0] > 0.25: list.pop_front()
	swipes[who] = list
	var far: Vector2 = (p - list[0][1]) / k
	if far.y > -56 or -far.y < absf(far.x) * 1.1: return
	swipes[who] = [[t, p]]
	trip.jump()
func steer(p: Vector2) -> void:
	place = p
	if grip != Vector2.INF:
		if trip.state != "roll" or p.distance_to(grip) < 26 * k: return
		grip = Vector2.INF
	if pressed_new: trip.target = clampf((p.x - o.x) / k, 0, 640)
func smash() -> void:
	napping = false
	if not trip.use_smash() and trip.state == "roll": Sound.play("knock")

func _unhandled_key_input(e: InputEvent) -> void:
	if e.is_echo(): return
	if page == "play" and trip:
		if e.keycode in [KEY_LEFT, KEY_RIGHT, KEY_A, KEY_D]:
			napping = false
			pressed_new = pressed_new or e.pressed
			trip.keys = float(Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A))
			if e.pressed: trip.keys = -1.0 if e.keycode in [KEY_LEFT, KEY_A] else 1.0
			return
		if not e.pressed: return
		if trip.state == "roll" and e.keycode in [KEY_SPACE, KEY_DOWN, KEY_S]: smash()
		elif trip.state == "roll" and e.keycode in [KEY_UP, KEY_W]:
			napping = false
			trip.jump()
		elif trip.state == "pick" and e.keycode >= KEY_1 and e.keycode <= KEY_3 and e.keycode - KEY_1 < trip.offer.size(): take(trip.offer[e.keycode - KEY_1])
		elif trip.state == "stop" and e.keycode in [KEY_SPACE, KEY_ENTER]: roll_on("")
		elif trip.state == "over" and e.keycode in [KEY_SPACE, KEY_ENTER]: begin(trip.mode, true)
	elif e.pressed and e.keycode in [KEY_SPACE, KEY_ENTER]:
		if page == "title": begin(cfg("last", "roll"))
		elif page == "end": begin(trip.mode, true)

# ---------------------------------------------------------------- picking
func take(id: String) -> void:
	if trip.state != "pick": return
	Sound.play("sparkle")
	var news: Array = trip.gain(id)
	var found: Array = cfg("found", []).duplicate()
	for q in [id] + news: if not q in found: found.append(q)
	put("found", found)
	toast.append(["part", id, ""])
	for q in news: toast.append(["big", q[1], ""] if q.begins_with("B") else ["pair", q, ""])
	if news.any(func(q): return q.begins_with("B")): say(["rb_big"])
	elif news.size(): say(["rb_power"])
	else: say(["ui_" + Reader.slug(Kit.part(id)[2])])
	trip.stop_done()
	keep()
	build.call_deferred()
func roll_on(track: String) -> void:
	if trip.state != "stop": return
	if track != "":
		trip.tracks[trip.n] = track
		for s in [trip.n / 10, trip.n / 10 + 1]: trip.cache.erase(s)
	Sound.tune(Kit.LOOK[trip.now().s][5])
	boss_flat = 0
	trip.stop_done()
	keep()
	build.call_deferred()

# ---------------------------------------------------------------- time
func _process(d: float) -> void:
	d = minf(d, 0.1)
	t += d
	tip_t += d
	model_t += d
	if model_t > 3.4: model = {}
	shake = maxf(0, shake - d * 3)
	flash = maxf(0, flash - d * 1.8)
	boss_flat = move_toward(boss_flat, 0, d * 1.5) if boss_dizzy <= 0 else boss_flat
	boss_dizzy = maxf(0, boss_dizzy - d)
	if toast.size() and (page != "play" or trip.state in ["roll", "fall"]):
		toast_t += d
		if toast_t > 2.2:
			toast.pop_front()
			toast_t = 0
	for q in bits:
		q.t += d
		q.v.y += 900 * d
		q.p += q.v * d
	bits = bits.filter(func(q): return q.t < 0.9)
	for q in words: q.t += d
	words = words.filter(func(q): return q.t < 1.1)
	for q in rings: q.t += d * 2.2
	rings = rings.filter(func(q): return q.t < 1)
	for q in zaps: q[2] += d * 4
	zaps = zaps.filter(func(q): return q[2] < 1)
	match page:
		"play": if trip and not napping: run(d)
		"end": float_on(d)
		"jar": tumble(d)
	var speed := absf(trip.vx) / 400.0 if page == "play" and trip and trip.state == "roll" and not napping else 0.0
	if speed > 0.06 and Save.on("music", true):
		if not loop.playing: loop.play()
		loop.pitch_scale = 0.7 + speed * 0.7
		loop.volume_db = lerpf(-34, -17, minf(1, speed))
	elif loop.playing: loop.stop()
	queue_redraw()

func run(d: float) -> void:
	if quiz.size() and trip.state == "roll":
		quiz_t += d
		# As soon as he has been asked, or a new finger comes down, he can go
		if not trip.solved and (quiz_t > 0.9 and pressed_new and (finger or trip.keys != 0) or quiz_t > 1.5 and Sound.quiet()): trip.solved = true
	acc += d
	while acc >= TICK:
		acc -= TICK
		trip.step(TICK)
		# Everybody else goes on with what they were doing, also while he falls
		if trip.state == "fall": trip.move_toys(trip.now(), TICK)
		if trip.state in ["roll", "fall"] and trip.n + 2 <= Kit.FLOORS: trip.move_toys(trip.board(trip.n + 2), TICK)
		if trip.state == "roll":
			var bell: bool = absf(trip.vx) > 120 and absf(trip.x - 320) < 12 and trip.now().quiet and trip.mode == "roll"
			if bell and t - clink > 0.5:
				clink = t
				Sound.play("ding", rng.randf_range(0.9, 1.3))
				burst(Vector2(320, 560), 8, Color("f2c14e"))
	follow(d)
	if trip.state in ["roll", "fall"]:
		ghost.append(here() + Vector2(0, trip.n * 300.0 - cam))
		if ghost.size() > 14: ghost.pop_front()
	# The boss waits under the closest hole. Once somebody drops, he stays where he is
	if trip.state == "roll" and trip.now().boss:
		var best := 320.0
		for h in trip.now().holes: if absf(h.x - trip.x) < absf(best - trip.x) or best == 320.0: best = h.x
		if boss_dizzy <= 0: boss_x = move_toward(boss_x, best, d * 420)

func burst(p: Vector2, n: int, c: Color) -> void:
	if Art.calm(): n = mini(n, 3)
	for i in n: bits.append({p = p, v = Vector2.from_angle(TAU * i / n + rng.randf()) * rng.randf_range(90, 330) - Vector2(0, 160), c = c.lightened(rng.randf() * 0.35), t = rng.randf() * 0.2, r = rng.randf_range(4, 9)})
	if bits.size() > 150: bits = bits.slice(-150)
func glow(c: Color, a: float) -> void:
	flash = a if not Art.calm() else a * 0.3
	flash_c = c

# ---------------------------------------------------------------- where things are
func falling() -> float: return trip.fall.p * trip.fall.n if trip.state == "fall" else 0.0
## The top of the floor that is i floors below this one.
func shelf(i: int) -> float: return cam + i * 300
## The picture follows him down a little late, so a fall looks like a fall.
func follow(d: float) -> void:
	if trip.state == "fall":
		cam = lerpf(cam, lerpf(lerpf(660.0, 228.0, trip.fall.press), 660, trip.fall.p) - trip.fall.y, 1 - exp(-d * 6))
		return
	cam_n = trip.n
	late *= exp(-d * 6)
	cam = trip.floor_y() + late
## The floor he lands on is the first one now, and it stays where it was on the screen.
func settle() -> void:
	cam += (trip.n - cam_n) * 300.0
	cam_n = trip.n
	late = cam - trip.floor_y()
const BIG := 1.3              # he is drawn a bit bigger than he rolls, so a child can see his face
func ball_y() -> float:
	var r: float = 24 * BIG * trip.size
	if trip.state == "fall":
		return shelf(0) - r + trip.fall.y
	return shelf(0) - r + lay(trip.now(), trip.x) - trip.high
## How a floor bends and leans at x.
func lay(b: Dictionary, x: float) -> float:
	var y: float = trip.hill_y(b, x)
	if b.boss and b == trip.now() and trip.boss_move(b) == "tilt" and trip.stall <= 0:
		var u: Dictionary = trip.boss_turn(b)
		var way := 1.0 if u.turn % 2 == 0 else -1.0
		y += way * (x - 320) * 0.07 * (sin(u.a * PI) + 0.15 * sin(u.w * PI))
	return y

# ---------------------------------------------------------------- drawing
func _draw() -> void:
	match page:
		"play": if trip: draw_play()
		"title": draw_title()
		"jar": draw_jar()
		"bag": draw_bag()
		"gear": draw_gear()
		"end": draw_end()
	draw_toast()

func board_view() -> void:
	draw_set_transform(o + jolt(), 0, Vector2(k, k))
func jolt() -> Vector2: return Vector2(sin(t * 61), cos(t * 47)) * shake * 9 if not Art.calm() else Vector2.ZERO

func draw_play() -> void:
	backdrop()
	board_view()
	var b: Dictionary = trip.now()
	# Floors from the bottom up, so the near one is in front
	for i in range(3, -1, -1): floor_(trip.n + 1 + i, i)
	attack(b)
	for q in rings:
		var r: float = q.r * (1 - pow(1 - q.t, 2))
		draw_arc(q.p, r, 0, TAU, 40, Color(q.c, 0.8 * (1 - q.t)), 12 * (1 - q.t) + 2, true)
	for w in trip.trail: draw_circle(Vector2(w[0], shelf(0) - 4), 9, Color(0.85, 0.96, 1, 0.5 * minf(1, w[1])), true, -1, true)
	hero()
	for q in zaps:
		var z := PackedVector2Array()
		for i in 7: z.append(q[0].lerp(q[1], i / 6.0) + Vector2(0, (i % 2) * 26 - 13) * float(i > 0 and i < 6))
		draw_polyline(z, Color("fff3c4", 1 - q[2]), 9, true)
		draw_polyline(z, Color("b895ff", 1 - q[2]), 4, true)
	for q in bits: draw_colored_polygon(Art.snipped(q.p, q.r * (1 - q.t * 0.6), 7), Color(q.c, 1 - q.t * 0.7))
	var near: float = trip.pressure if trip.state != "fall" else trip.pressure * (1 - trip.fall.p)
	Pic.flat(self, 0, 640, 180, near, t, clampf((trip.x - 320) / 320.0, -1, 1))
	for side in 2:
		# Rubber walls
		var x := -30.0 if side == 0 else 640.0
		draw_rect(Rect2(x, -400, 30, 2000), Color("2a2430"))
		var off := fposmod(shelf(0), 60)
		for i in range(-1, 24): draw_rect(Rect2(x + (22 if side == 0 else 0), i * 60 + off, 8, 34), Color("c4472d") if i % 2 else Color("fbf3e0"))
	if model.size(): show_model()
	elif quiz.size(): question()
	for q in words:
		var sz := int(50 + 26 * maxf(0, 0.25 - q.t) * 4)
		var at: Vector2 = q.p - Vector2(0, 50 + q.t * 60)
		var w := Art.font.get_string_size(q.s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
		at.x = clampf(at.x, w / 2 + 10, 630 - w / 2)
		draw_string_outline(Art.font, at - Vector2(w / 2, 0), q.s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, 16, Color(Art.INK, minf(1, 3 - q.t * 2.7)))
		draw_string(Art.font, at - Vector2(w / 2, 0), q.s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, Color("f2c14e", minf(1, 3 - q.t * 2.7)))
	draw_set_transform(Vector2.ZERO)
	if flash > 0: draw_rect(Rect2(Vector2.ZERO, size), Color(flash_c, flash * 0.5))
	hud()
	if napping: veil_("Tap to roll")
	match trip.state:
		"pick": draw_pick()
		"stop": draw_stop()
		"over": draw_over()

func veil_(s := "") -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.1, 0.07, 0.12, 0.62))
	if s != "": Art.text(self, s, size / 2, 54, Art.INK, 18)

## The ground goes by: the color of each land, its stones, and real places behind little windows.
func backdrop() -> void:
	var at: float = trip.n + falling()
	# World heights: the top of floor f is at f * 300
	var cam: float = trip.n * 300.0 - shelf(0)
	var view := Rect2(Vector2.ZERO, size)
	if Save.on("contrast", false): draw_rect(view, Color("fffbea"))
	else:
		for s in 8:
			var y: float = o.y + (s * 3000.0 - cam) * k
			if y > size.y or s < 7 and y + 3000 * k < 0: continue
			var band := PackedVector2Array()
			for i in 15: band.append(Vector2(size.x * i / 14, maxf(-60, y) + (sin(i * 2.3 + s) * 12 if y > -60 else 0.0)))
			band.append_array([Vector2(size.x, size.y + 40), Vector2(0, size.y + 40)])
			draw_colored_polygon(band, Color(Kit.LOOK[s][0]))
		var deep := cam * 0.55
		var first := int(floorf(deep / 150.0)) - 1
		for row in range(first, first + int(size.y / k / 150) + 4):
			for i in 3:
				var h := hash(row * 7 + i * 131)
				var p := o + Vector2(h % 700 - 30, row * 150 - deep + (h / 700) % 130) * k
				var r := (24 + (h / 91) % 44) * k
				# It belongs to the land it is in right now
				var land := clampi(int((cam + (p.y - o.y) / k) / 3000.0), 0, 7)
				if cam + (p.y - o.y) / k < 0: continue
				var c := Color(Kit.LOOK[land][1 + i % 2])
				match land:
					1: draw_rect(Rect2(p - Vector2(r * 2.2, 7 * k), Vector2(r * 4.4, 14 * k)), c)
					3: for z in 2: draw_arc(p, r * (1.4 + z * 0.5), PI * 1.1, PI * 1.9, 14, c, 12 * k, true)
					4: draw_colored_polygon(Pic.disc(p, r, 6), c)
					5: draw_arc(p, r + fmod(t * 14 + h % 50, 50) * k, 0, TAU, 24, c, 7 * k, true)
					6:
						var z := PackedVector2Array()
						for w in 13: z.append(p + Vector2((w - 6) * 24, sin(w * 0.7 + t * 1.6 + h % 9) * 14) * k)
						draw_polyline(z, c, 13 * k, true)
					7: draw_arc(p, r * 1.8, h % 6, h % 6 + 3.6, 18, c, 10 * k, true)
					_: draw_colored_polygon(Pic.disc(p, r, 8), c)
	board_view()
	# Grass and sky, and somebody on the way to the Moon
	var g := -cam
	if g > -300:
		draw_rect(Rect2(-200, g - 1400, 1040, 1400), Color("a9dbe6"))
		for n in ["mid", "near"]: draw_texture_rect_region(Art.pic("meadow_" + n), Rect2(-200, g - 300, 1040, 306), Rect2(300, 0, 1560, 460))
		if t_start() < 2.2:
			var q := t_start() / 2.2
			Art.number(self, Save.face(), Vector2(500, g - 60 - q * q * 900), 70)
			for i in 4: draw_circle(Vector2(500, g - 40 - q * q * 900 + i * 24), 9 - i * 2, Color(1, 1, 1, 0.7), true, -1, true)
	# Windows to places that are really this deep
	if quiz.is_empty() and model.is_empty(): for q in Kit.SIGHTS:
		var f := 0.0
		for i in Kit.FLOORS: if Kit.ends()[i] >= q[0]:
			f = i + inverse_lerp(Kit.depth(i), Kit.depth(i + 1), q[0])
			break
		var y: float = (floorf(f) + 0.5) * 300 - cam - 2
		if y < -100 or y > 1500: continue
		window_(Vector2(120 if int(q[0]) % 20 else 520, y), q)
func t_start() -> float: return trip.t if trip.n == 0 else 99.0

func window_(c: Vector2, q: Array) -> void:
	draw_circle(c, 92, Color("7a4a22"), true, -1, true)
	draw_circle(c, 80, Color({rb_train = "3b3540", rb_cave = "2b2440", rb_lab = "dfe8ee", rb_sea = "1f4f7a"}[q[2]]), true, -1, true)
	match q[2]:
		"rb_train":
			Pic.pic(self, "e_train", c + Vector2(0, 8), 118)
			Pic.pic(self, "av_2", c + Vector2(-26, -34), 44)
			Pic.pic(self, "av_1", c + Vector2(24, -36), 48)
		"rb_cave":
			for i in 5: draw_colored_polygon(PackedVector2Array([c + Vector2(-60 + i * 26, -66), c + Vector2(-44 + i * 26, -66), c + Vector2(-52 + i * 26, -34 + (i % 2) * 14)]), Color("6a5f86"))
			Pic.pic(self, "e_bat", c + Vector2(sin(t * 2) * 18, 0), 62)
		"rb_lab":
			Pic.pic(self, "av_4", c + Vector2(-18, 4), 96)
			for i in 3: draw_circle(c + Vector2(40, 22 - fmod(t * 30 + i * 20, 60)), 5, Color("6fbf73"), true, -1, true)
			Pic.put(self, PackedVector2Array([c + Vector2(30, 20), c + Vector2(50, 20), c + Vector2(60, 52), c + Vector2(20, 52)]), Color("6fbf73"))
		"rb_sea":
			Pic.pic(self, "av_3", c + Vector2(sin(t) * 8, 4), 104)
			for i in 4: draw_circle(c + Vector2(-46 + i * 30, 56 - fmod(t * 34 + i * 31, 120)), 5, Color(1, 1, 1, 0.6), true, -1, true)
	var wide := Art.read.get_string_size(q[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 23).x + 30
	Art.panel(self, Rect2(c + Vector2(-wide / 2, 66), Vector2(wide, 38)), Art.CREAM, 0, 0, false)
	Art.text(self, q[1], c + Vector2(0, 85), 23, Art.INK)

## One floor with everything on it. i is how many floors it is below the one he is on.
func floor_(f: int, i: int) -> void:
	var b: Dictionary = trip.board(f)
	var y := shelf(i)
	if y > 1560 or y < -60 or b.is_empty(): return
	var look: Array = Kit.LOOK[b.s]
	var wood := Color(look[3])
	var top := Color(look[4])
	var dim := Color(1, 1, 1, 1.0 if i == 0 or trip.state == "fall" else 0.92)
	# The dark of every hole, with a bright rim
	for h in b.holes:
		var hx: float = trip.hole_x(h)
		var w: float = trip.hole_w(h) if i == 0 else h.w
		draw_rect(Rect2(hx - w / 2 - 2, y + 2, w + 4, 38), Color(0.08, 0.05, 0.08, 0.5))
	var edge := 0.0
	var list: Array = b.holes.map(func(h): return [trip.hole_x(h) - (trip.hole_w(h) if i == 0 else h.w) / 2, trip.hole_x(h) + (trip.hole_w(h) if i == 0 else h.w) / 2, h])
	list.sort_custom(func(p, q): return p[0] < q[0])
	for h in list + [[640.0, 640.0, null]]:
		slab(b, edge, h[0], y, wood, top)
		edge = h[1]
	for h in b.holes: rim(b, h, y, i)
	if b.slick.size(): for q in b.slick: draw_rect(Rect2(q[0], y - 2, q[1] - q[0], 11), Color("cfeaf7"))
	for q in b.belts:
		draw_rect(Rect2(q[0], y - 3, q[1] - q[0], 15), Color("3b3540"))
		var n := int((q[1] - q[0]) / 30)
		for w in n:
			var x: float = q[0] + fposmod(w * 30 + t * q[2], q[1] - q[0])
			var s := signf(q[2])
			if x > q[0] + 12 and x < q[1] - 12: draw_colored_polygon(PackedVector2Array([Vector2(x - s * 7, y - 1), Vector2(x + s * 7, y + 4.5), Vector2(x - s * 7, y + 10)]), Color("f2c14e"))
	for q in b.picks: Pic.treat(self, q.k, Vector2(q.x, y - 30 + lay(b, q.x) + (0.0 if Art.calm() else sin(t * 3 + q.x) * 5)), 23, t * 1.5)
	for q in b.boxes: if q.hp > 0:
		var c := Vector2(q.x, y - 23 + lay(b, q.x))
		Pic.put(self, Pic.box(c, 46, 46), Color("e6c39a"), 3)
		draw_rect(Rect2(c - Vector2(23, 4), Vector2(46, 8)), Color("c99a68"))
		Art.text(self, "!", c - Vector2(0, 1), 30, Color("7a4a22"))
	for q in b.toys:
		if q.dead:
			if q.gone < 0.5: toy_(q, Vector2(q.x + q.dir * q.gone * 200, y - sin(q.gone * 6.3) * 110 + q.gone * 360))
			continue
		toy_(q, Vector2(q.x, y + lay(b, q.x)))
	# The big toy waits on the next floor, right where he is going to land
	var b0: Dictionary = trip.now()
	if b0.boss and i == 1 or trip.state == "stop" and i == 0 and trip.n % 10 == 0 and trip.n > 0 and boss_flat > 0:
		var s: int = b0.s if b0.boss else b.s - 1
		var hit := 1.0 if trip.state == "fall" and trip.fall.p > 0.9 else boss_flat
		Pic.boss(self, s, Vector2(clampf(boss_x, 110, 530), y), 0.8, t, hit, boss_dizzy > 0 or not b0.boss, 11 - b0.l if b0.boss else 0)
	elif b0.boss and i == 0 and b0.l > 8 and boss_dizzy > 0.06:
		# Hopping off to the floor below
		Pic.boss(self, b0.s, Vector2(clampf(boss_x, 110, 530), y), 0.8 * minf(1, boss_dizzy), t, boss_flat, true, 0)

func toy_(q: Dictionary, foot: Vector2) -> void:
	draw_set_transform(o + jolt() + foot * k, 0, Vector2(k, k) * 1.22)
	Pic.toy(self, q, Vector2.ZERO, t)
	board_view()

func slab(b: Dictionary, a: float, z: float, y: float, wood: Color, top: Color) -> void:
	if z - a < 6: return
	var n := maxi(2, int((z - a) / 26))
	var up := PackedVector2Array()
	var low := PackedVector2Array()
	var soft := PackedVector2Array()
	for i in n + 1:
		var x := lerpf(a, z, i / float(n))
		var d := lay(b, x)
		up.append(Vector2(x, y + d))
		low.append(Vector2(x, y + d + 36 - (4 if i % 2 else 0)))
		soft.append(Vector2(x, y + d + 11 + (4 if i % 2 else 0)))
	low.reverse()
	soft.reverse()
	var shade := PackedVector2Array()
	for p in up + low: shade.append(p + Vector2(3, 10))
	draw_colored_polygon(shade, Color(0.1, 0.06, 0.1, 0.25))
	draw_colored_polygon(up + low, wood)
	draw_colored_polygon(up + soft, top)

func rim(b: Dictionary, h: Dictionary, y: float, i: int) -> void:
	var hx: float = trip.hole_x(h)
	var w: float = trip.hole_w(h) if i == 0 else h.w
	var st: bool = h.st or i > 0 and b.l in [3, 6] and h == b.holes[1]
	for s in [-1, 1]:
		var x: float = hx + s * w / 2
		var d := lay(b, x)
		draw_line(Vector2(x, y + d - 2), Vector2(x, y + d + 34), Color("fbf3e0"), 6, true)
		if st: for j in 3: draw_line(Vector2(x - s * 9, y + d + 2 + j * 12), Vector2(x - s * 9, y + d + 8 + j * 12), Color("f2c14e"), 5, true)
	if i > 0 or trip.state != "roll": return
	var bob := 0.0 if Art.calm() else fmod(t * 1.6, 1.0) * 10
	if b.quiet: return
	# One arrow goes down one floor, two arrows go down two
	for j in (2 if h.st else 1):
		var c := Vector2(hx, y - 34 - j * 24 + bob)
		draw_colored_polygon(PackedVector2Array([c + Vector2(-17, -9), c + Vector2(0, 0), c + Vector2(17, -9), c + Vector2(0, 14)]), Color("f2c14e", 0.95) if h.st else Color(1, 1, 1, 0.75))
	if h.st:
		for j in 9: if j % 2 == 0: draw_line(Vector2(hx, y + 50 + j * 24), Vector2(hx, y + 66 + j * 24), Color("f2c14e", 0.7), 6, true)

## What the boss is doing up here.
func attack(b: Dictionary) -> void:
	if not b.boss or trip.state != "roll": return
	var u: Dictionary = trip.boss_turn(b)
	var y := shelf(0)
	var x: float = u.lane
	var go: bool = u.a > 0 and u.a < 1 and trip.stall <= 0
	var tell: bool = u.w > 0.1 and u.a <= 0
	match trip.boss_move(b):
		"block":
			if tell:
				for i in 6: draw_circle(Vector2(x - 40 + i * 16, y - 4 - absf(sin(t * 14 + i)) * 16 * u.w), 7, Color(Kit.LOOK[b.s][1]), true, -1, true)
			if go and minf(u.a, 1 - u.a) > 0.02:
				var up := minf(1, minf(u.a, 1 - u.a) * 7)
				if b.s == 2:
					draw_rect(Rect2(x - 13, y - 50 * up, 26, 52 * up), Color("b5411f"))
					Pic.put(self, Pic.oval(Vector2(x, y - 62 * up), 44, 36 * up), Color("d9562d"), 4)
					var snap := 10 + 14 * absf(sin(t * 9))
					for s in [-1, 1]: Pic.put(self, PackedVector2Array([Vector2(x + s * 42, y - 66 * up), Vector2(x + s * (30 + snap * 0.6), y - 122 * up), Vector2(x + s * snap * 0.5, y - 128 * up), Vector2(x + s * 12, y - 84 * up)]), Color("e8744a"))
				else:
					var hump := PackedVector2Array()
					for i in 13: hump.append(Vector2(x - cos(PI * i / 12) * 54, y + 2 - sin(PI * i / 12) * 78 * up))
					Pic.put(self, hump, Color("7a4a28") if b.s == 0 else Color("2f6f8f"), 4)
					Pic.eyes(self, Vector2(x, y - 46 * up), 15, 11, Vector2(signf(trip.x - x), 0), 0.8)
					Pic.put(self, Pic.disc(Vector2(x, y - 28 * up), 9, 12), Color("f07f8f") if b.s == 0 else Color("f2c14e"))
		"slam":
			var c := Color("c9d2dc") if b.s == 1 else Color("4aa39b") if u.turn % 2 == 0 else Color("b0476a")
			if tell:
				for i in 7: draw_line(Vector2(x, 210 + i * 62), Vector2(x, 240 + i * 62), Color(1, 1, 1, 0.25 + 0.5 * u.w), 6, true)
				draw_arc(Vector2(x, y - 6), 50, 0, TAU, 26, Color(c, 0.5 + 0.4 * sin(t * 16)), 7, true)
			if u.w > 0.3 and u.w < 1 or go:
				var low: float = y - 24 if go else lerpf(190, 250, u.w)
				if b.s == 1:
					draw_rect(Rect2(x - 15, 150, 30, low - 200), Color("6d7988"))
					Pic.drill(self, Vector2(x, low - 34), 58, t * 3)
				else:
					draw_rect(Rect2(x - 13, 150, 26, maxf(10, low - 200)), c.darkened(0.3))
					Pic.put(self, Pic.box(Vector2(x, low - 30), 96, 44), c, 5)
					Pic.eyes(self, Vector2(x, low - 32), 18, 12, Vector2(0, 1), 0.8)
					draw_rect(Rect2(x - 52, low - 10, 104, 14), Color("2a2622"))
		"wave":
			if go:
				var w: float = lerpf(-40, 680, u.a) if u.turn % 2 == 0 else lerpf(680, -40, u.a)
				for i in 3: draw_arc(Vector2(w, y), 30 + i * 22, PI, TAU, 18, Color(1, 0.9, 0.7, 0.9 - i * 0.25), 11, true)
			elif tell:
				var s := -1.0 if u.turn % 2 == 0 else 1.0
				for i in 3: draw_arc(Vector2(320 + s * 320, y - 30), 20 + i * 24 * u.w, 0, TAU, 20, Color(1, 0.9, 0.7, 0.7), 6, true)
		"wind", "tilt":
			if trip.boss_move(b) == "tilt" and not tell: return
			var s := 1.0 if u.turn % 2 == 0 else -1.0
			for i in 7:
				var p := Vector2(fposmod(i * 101.0 + s * t * (420 if go else 60), 640), y - 44 - (i * 47) % 190)
				var a: float = 0.8 if go else 0.35 + 0.3 * u.w
				draw_line(p, p + Vector2(s * 54, 0), Color(1, 1, 1, a), 7, true)
				draw_colored_polygon(PackedVector2Array([p + Vector2(s * 54, -13), p + Vector2(s * 76, 0), p + Vector2(s * 54, 13)]), Color(1, 1, 1, a))

func hero() -> void:
	var p := here()
	var r: float = 24 * BIG * trip.size
	if trip.state == "fall":
		# Speed lines behind him, the way he goes
		var way := Vector2(-trip.vx, -trip.fall.v).normalized()
		var long: float = trip.fall.v * 0.075
		for i in 3: draw_line(p + way * (r + 8 + (i % 2) * 10) + way.orthogonal() * (i - 1) * 16, p + way * (r + 8 + long + (i % 2) * 16) + way.orthogonal() * (i - 1) * 16, Color(1, 1, 1, minf(0.6, long / 60)), 6, true)
	elif trip.high > 4: draw_colored_polygon(Pic.oval(Vector2(p.x, shelf(0) + lay(trip.now(), p.x) + 2), 30 - minf(18, trip.high * 0.1), 6, 14), Color(0.1, 0.06, 0.1, 0.3))
	if ghost.size() > 2 and (trip.fast() or trip.state == "fall" or trip.streak >= 3):
		for i in ghost.size() - 1:
			var c := Color("f2994a") if trip.streak >= 3 else Color(Pic.SKINS[trip.skin][1])
			draw_circle(ghost[i] - Vector2(0, trip.n * 300.0 - cam), r * 0.85 * i / ghost.size(), Color(c, 0.35 * i / ghost.size()), true, -1, true)
	if trip.jack > 0: Pic.pic(self, "e_jack", p + Vector2(-54 if trip.x > 120 else 54, -6 - absf(sin(t * 9)) * 16), 54)
	for i in trip.guards: Pic.pic(self, "e_ladybug", p + Vector2.from_angle(t * 3 + i * PI) * 52, 24)
	var squash := 0.0
	if trip.state == "squish": squash = 0.82 if trip.squish < 0.8 else 0.82 * (1 - (trip.squish - 0.8) / 0.35)
	elif trip.state == "roll" and trip.since < 0.16: squash = 0.28 * (1 - trip.since / 0.16)
	elif trip.pressure > 0.9: squash = (trip.pressure - 0.9) * 2
	var look := Vector2(clampf(trip.vx / 260.0, -1, 1), 0.2)
	if trip.state == "fall": look = Vector2(clampf(trip.vx / 260.0, -1, 1), 1)
	elif trip.high > 20: look.y = -signf(trip.up) * 0.8
	elif trip.pressure > 0.7: look.y = -0.9
	var blink: bool = trip.safe > 0.1 and trip.since > 1 and fmod(t, 0.2) < 0.08 and not Art.calm()
	if not blink: Pic.boy(self, p, r, trip.rolled / 24.0, look, squash, trip.pressure < 0.72 and trip.state != "squish", trip.skin)
	# The two families he has most of ride along
	var list := range(8).filter(func(f): return trip.rivets(f) > 0)
	list.sort_custom(func(a, c): return trip.rivets(a) > trip.rivets(c))
	for i in mini(2, list.size()): Pic.pic(self, Pic.BIGS[list[i]], p + Vector2((i * 2 - 1) * r * 0.95, r * 0.55), 24 + 8 * float(trip.big(list[i])))
	for i in trip.shields: Pic.bubble(self, p, r + 9 + i * 7)

# ---------------------------------------------------------------- what is always there
func hud() -> void:
	# The ruler: how deep it is, with a real minus
	var deep := Kit.depth(trip.n + falling())
	var s := Kit.sign_(deep)
	Art.panel(self, Rect2(size.x / 2 - 118, 22, 236, 70), Art.CREAM)
	Art.text(self, s, Vector2(size.x / 2, 57), 40, Art.INK)
	# The way down, with a stop for every land
	var x := 20.0
	var a := 250.0
	var z := size.y - 250
	draw_line(Vector2(x, a), Vector2(x, z), Color(Art.CREAM, 0.8), 9, true)
	for i in 9: draw_colored_polygon(Art.snipped(Vector2(x, lerpf(a, z, i / 8.0)), 9, 9), Color(Kit.LOOK[mini(i, 7)][4]) if trip.n >= i * 10 else Color("6d6475"))
	Pic.boy(self, Vector2(x + 2, lerpf(a, z, (trip.n + falling()) / 80.0)), 15, 0.4, Vector2.ZERO, 0, true, trip.skin)
	# Hearts or bubbles, and bolts
	var y := 126.0
	if trip.hard: for i in 3: Fam.fit(self, Art.pic("e_heart"), Vector2(size.x - 104 + i * 38, 46), Vector2(38, 38), Color.WHITE if i < trip.hearts else Color(0.1, 0.1, 0.2, 0.35))
	for i in trip.shields: Pic.bubble(self, Vector2(size.x - 28 - i * 32, 92 if trip.hard else 50), 14)
	Pic.bolt(self, Vector2(size.x - 78, y), 15)
	Art.text(self, str(trip.bolts), Vector2(size.x - 38, y), 32, Art.CREAM)
	# The smash button fills up like a glass
	var c := smash_at()
	var full: bool = trip.smash >= 1 and not trip.now().quiet
	if full and not Art.calm():
		for i in 12: draw_colored_polygon(PackedVector2Array([c + Vector2.from_angle(t + i * TAU / 12 - 0.12) * 66, c + Vector2.from_angle(t + i * TAU / 12) * (88 + sin(t * 8) * 4), c + Vector2.from_angle(t + i * TAU / 12 + 0.12) * 66]), Color("f2c14e"))
	draw_circle(c + Vector2(2, 9), 68, Color("7a241a"), true, -1, true)
	draw_circle(c, 68, Color("d9432d") if full else Color("6d4a48"), true, -1, true)
	if not full and trip.smash > 0: draw_arc(c, 58, PI / 2 - PI * trip.smash, PI / 2 + PI * trip.smash, 40, Color("f2994a"), 15, true)
	Pic.drill(self, c + Vector2(0, -2), 36, t if full else 0.0)
	draw_arc(c, 54, PI * 1.12, PI * 1.45, 10, Color(1, 1, 1, 0.5), 6, true)
	if Fam.PC: Keys.cap(self, Rect2(c + Vector2(-44, 62), Vector2(88, 30)), "Space")
	# What is working now, with the time that is left
	var on := [["giant", trip.giant, 8.0], ["jack", trip.jack, 9.0], ["clock", trip.clock, 4.0]].filter(func(q): return q[1] > 0)
	for i in on.size():
		var p := Vector2(76 + i * 74, size.y - 62)
		Pic.treat(self, on[i][0], p, 25)
		draw_arc(p, 32, -PI / 2, -PI / 2 + TAU * clampf(on[i][1] / on[i][2], 0, 1), 26, Art.CREAM, 6, true)
	if trip.streak >= 3: Art.text(self, "x%d" % trip.streak, Vector2(size.x / 2, 116), 34, Color("f2c14e"))
	# A finger that shows the way, until somebody steers
	if trip.n == 0 and not trip.moved:
		var q := o + Vector2(lerpf(220, 420, 0.5 - 0.5 * cos(t * 2.2)), 800) * k
		if Fam.PC: Keys.arrows(self, o + Vector2(320, 830) * k, 58, Vector2(1, 0))
		else: Fam.fit(self, Art.pic("e_hand"), q, Vector2(92, 92))
	if tip_t < 2.8 and toast.is_empty() and trip.state in ["roll", "fall"]:
		var fade := clampf(minf(tip_t * 5, (2.8 - tip_t) * 4), 0, 1)
		var w := Art.font.get_string_size(tip_s, HORIZONTAL_ALIGNMENT_LEFT, -1, 36).x + 44
		var r := Rect2(Vector2(size.x / 2 - w / 2, size.y - 226 + (1 - fade) * 50), Vector2(w, 62))
		Art.panel(self, r, Color("f2c14e"))
		Art.text(self, tip_s, r.get_center(), 36, Art.INK)

func draw_toast() -> void:
	if toast.is_empty() or page == "play" and not trip.state in ["roll", "fall"]: return
	var q: Array = toast[0]
	var slide := clampf(minf(toast_t * 5, (2.2 - toast_t) * 5), 0, 1)
	var r := Rect2(lerpf(-420, 30, slide), size.y - 300, 390, 100) if page == "play" else Rect2(size.x / 2 - 195, lerpf(-130, 240, slide), 390, 100)
	Art.panel(self, r, Color("f2c14e") if q[0] in ["big", "pair", "marble"] else Art.CREAM)
	var c := r.position + Vector2(62, 49)
	var head := ""
	match q[0]:
		"part":
			Pic.part(self, q[1], c, 76)
			head = Kit.part(q[1])[2]
		"big":
			Pic.pic(self, Pic.BIGS[int(q[1])], c, 88)
			head = Kit.BIG[int(q[1])][0]
		"pair":
			for i in 2: Pic.pic(self, Pic.BIGS[int(q[1][i])], c + Vector2(i * 34 - 17, i * 14 - 7), 58)
			head = Kit.PAIRS[q[1]][0]
		"marble":
			Pic.boy(self, c, 38, t * 2, Vector2.ZERO, 0, true, q[1])
			for m in Kit.MARBLES: if m[0] == q[1]: head = m[1]
	var px := 40
	while Art.font.get_string_size(head, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > 262: px -= 1
	Art.text(self, head, Vector2(r.position.x + 246, r.position.y + 49), px, Art.INK)

# ---------------------------------------------------------------- puzzle pictures (in the size of the board)
func question() -> void:
	var b: Dictionary = trip.now()
	var y := shelf(0)
	var r := Rect2(50, 210, 540, 132)
	Art.panel(self, r, Art.CREAM)
	var c := r.get_center()
	if quiz.pic != "":
		Pic.pic(self, quiz.pic, c - Vector2(90, 0), 108)
		Art.text(self, quiz.text, c + Vector2(80, 0), 62, Art.INK)
	else:
		var px := 78 if quiz.step > 0 else 50
		var out: Array = [quiz.text]
		if quiz.step == 0 and quiz.text.length() > 24:
			# Two lines, broken near the middle
			var w: PackedStringArray = quiz.text.split(" ")
			out = ["", ""]
			for q in w:
				var row := 0 if out[1] == "" and (out[0] + " " + q).length() <= quiz.text.length() / 2 + 3 else 1
				out[row] = (out[row] + " " + q).strip_edges()
			px = 38
		for i in out.size():
			var s := px
			while Art.font.get_string_size(out[i], HORIZONTAL_ALIGNMENT_LEFT, -1, s).x > 500: s -= 1
			Art.text(self, out[i], c + Vector2(0, (i - (out.size() - 1) / 2.0) * 48), s, Art.INK)
	for i in 2:
		var h: Dictionary = b.holes[i]
		var p := Vector2(h.x, y - 128 if y > 470 else y + 100)
		Art.panel(self, Rect2(p - Vector2(88, 66), Vector2(176, 132)), Color("2f5d8a") if i == 0 else Color("7a3e5d"))
		var q: Dictionary = quiz.two[i]
		if q.pic != "":
			Pic.pic(self, q.pic, p - Vector2(0, 14), 84)
			Art.text(self, q.text, p + Vector2(0, 46), 28, Art.CREAM)
		else: Art.text(self, q.text, p, 82, Art.CREAM)
	if helped and quiz.step > 0: dots(quiz, Rect2(60, 360, 520, 120))

## The answer, shown with things to count, while he is already rolling again.
func show_model() -> void:
	var r := Rect2(50, 206, 540, 132 if model.step == 0 else 230)
	Art.panel(self, r, Art.CREAM)
	var c := Vector2(320, 262)
	if model.step > 0:
		var s := "%s = %s" % [model.text, model.good.text]
		Art.text(self, s, c, 64, Art.INK)
		dots(model, Rect2(64, 306, 512, 120))
		return
	var n := 2 if model.pic != "" else 1
	if model.pic != "": Pic.pic(self, model.pic, c - Vector2(110, 0), 100)
	Pic.pic(self, model.good.pic, c + Vector2(110 if n == 2 else 0, -12), 88)
	Art.text(self, model.good.text, c + Vector2(110 if n == 2 else 0, 46), 30, Art.INK)

## Marbles for small numbers, in rows of ten. Tubes of ten and single marbles for big ones.
func dots(q: Dictionary, r: Rect2) -> void:
	var a: int = q.a
	var b: int = q.b
	var all := a + b if q.kind == "add" else a
	if all <= 20:
		var w := minf(50, r.size.x / 10)
		for i in all:
			var p := r.position + Vector2(r.size.x / 2 - w * 4.5 + (i % 10) * w, 26 + (i / 10) * 52)
			var away: bool = q.kind == "sub" and i >= a - b
			draw_circle(p, 19, Color("c4472d") if i < a and not away else Color("2f5d8a") if q.kind == "add" else Color("c9bfa8"), true, -1, true)
			draw_circle(p - Vector2(6, 6), 5, Color(1, 1, 1, 0.6), true, -1, true)
			if away: draw_line(p - Vector2(15, 15), p + Vector2(15, 15), Color("c4472d"), 6, true)
		return
	var sets := [[a, "c4472d"], [b, "2f5d8a"]] if q.kind == "add" else [[a - b, "c4472d"], [b, "c9bfa8"]]
	var x := r.position.x + 8
	for s in sets:
		for i in s[0] / 10:
			draw_rect(Rect2(x, r.position.y + 2, 17, 108), Color(s[1]))
			for z in 9: draw_line(Vector2(x, r.position.y + 12.8 + z * 10.8), Vector2(x + 17, r.position.y + 12.8 + z * 10.8), Color(1, 1, 1, 0.6), 2)
			x += 21
		for i in s[0] % 10: draw_circle(Vector2(x + 8 + (i / 5) * 20, r.position.y + 100 - (i % 5) * 21), 8.5, Color(s[1]), true, -1, true)
		x += 20 * ceili((s[0] % 10) / 5.0) + 26

# ---------------------------------------------------------------- buttons
func add(b: Btn, read := "") -> Btn:
	if read != "": b.set_meta("read", read)
	add_child(b)
	return b
func build() -> void:
	for c in get_children(): c.queue_free()
	var c := size / 2
	var home := Btn.make(Rect2(18, 20, 80, 80), "home", "", Color("c4472d"), leave)
	match page:
		"title":
			add(home)
			var last: String = cfg("last", "roll")
			for i in 2:
				var mode: String = ["roll", "learn"][i]
				var d := kept(mode)
				var r := Rect2(c.x - 220, size.y - 560 + i * 176, 440, 158)
				var b := add(Btn.make(r, "", "", Color("c4472d") if i == 0 else Color("2f5d8a"), begin.bind(mode)), "Just Roll" if i == 0 else "Roll and Learn")
				b.picked = mode == last
				b.draw_more = tile.bind(mode, d)
				if d.size():
					var again := add(Btn.make(Rect2(r.end.x - 86, r.position.y + 42, 76, 76), "again", "", Color("4e7f4b"), begin.bind(mode, true)), "New trip")
					again.size_px = 24
			for i in 3:
				var q: Array = [["jar", "My marbles", "7a3e5d"], ["bag", "My parts", "d9692a"], ["gear", "Settings", "8a5a3a"]][i]
				var b := add(Btn.make(Rect2(c.x - 220 + i * 150, size.y - 192, 140, 128), "", "", Color(q[2]), go_page.bind(q[0])), q[1])
				b.draw_more = func(w: Btn, m: Vector2):
					match q[0]:
						"jar": for z in 3: Pic.boy(w, m + Vector2((z - 1) * 32, 10 - (z % 2) * 28), 23, z, Vector2.ZERO, 0, true, ["steel", "rolly", "shooter"][z])
						"bag": Pic.pic(w, "e_magnet", m, 78)
						"gear": w.glyph_named("gear", m, 34)
		"play":
			if trip == null: return
			match trip.state:
				"pick": pick_keys()
				"stop": stop_keys()
				"over":
					add(home)
					var b := add(Btn.make(Rect2(c.x - 210, c.y + 150, 420, 120), "", "Go again", Color("4e7f4b"), func(): begin(trip.mode, true)))
					b.size_px = 54
					b.picked = true
				_:
					add(home)
					if quiz.size():
						add(Btn.make(Rect2(size.x - 98, 190, 84, 84), "voice", "", Color("2f6f8f"), repeat), "Hear it")
						if quiz.step > 0: add(Btn.make(Rect2(size.x - 98, 286, 84, 84), "hint", "", Color("7a3e5d"), func(): helped = true), "Show me")
		"jar":
			add(Btn.make(home.get_rect(), "back", "", Color("c4472d"), go_page.bind("title")), "Back")
			home.free()
			var w := minf(160, (size.x - 50) / 3)
			for i in Kit.MARBLES.size():
				var m: Array = Kit.MARBLES[i]
				var b := add(Btn.make(Rect2(c.x - w * 1.5 + (i % 3) * w + 5, size.y - 510 + (i / 3) * 162, w - 10, 150), "", "", Color("4e7f4b") if cfg("skin", "rolly") == m[0] else Color("7a3e5d") if have(m[0]) else Color("8d867b"), choose.bind(m[0])), m[1] if have(m[0]) else m[3])
				b.draw_more = func(q: Btn, z: Vector2):
					if have(m[0]): Pic.boy(q, z - Vector2(0, 16), 38, t, Vector2.ZERO, 0, true, m[0])
					else:
						q.draw_circle(z - Vector2(0, 20), 32, Color("6b655c"), true, -1, true)
						Art.text(q, "?", z - Vector2(0, 20), 40, Color("c9bfa8"))
					var s: String = m[1] if have(m[0]) else m[3]
					var px := 23
					while Art.read.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > w - 24 and px > 14: px -= 1
					Art.text(q, s, z + Vector2(0, 50), px, Art.CREAM)
		"bag":
			add(Btn.make(home.get_rect(), "back", "", Color("c4472d"), go_page.bind("title")), "Back")
			home.free()
			var h := minf(118, (size.y - 190) / 8)
			for f in 8:
				var y := 150 + f * h
				var mine: Array = Kit.PARTS.filter(func(p): return p[1] == f)
				for i in 4:
					var p: Array = mine[i]
					var got: bool = p[0] in cfg("found", [])
					var b := add(Btn.make(Rect2(c.x - 246 + i * 96, y, 90, h - 10), "", "", Color(Kit.TINT[f]) if got else Color("8d867b"), func(): pass), p[2] + " " + p[3] if got else "")
					b.draw_more = func(q: Btn, z: Vector2): Pic.part(q, p[0], z, h * 0.56, Color.WHITE if got else Color(0.2, 0.18, 0.2, 0.5))
				var big: bool = "B%d" % f in cfg("found", [])
				var b := add(Btn.make(Rect2(c.x - 246 + 4 * 96 + 6, y, 102, h - 10), "", "", Color("f2c14e") if big else Color("8d867b"), func(): pass), Kit.BIG[f][0] + " " + Kit.BIG[f][1] if big else "")
				b.draw_more = func(q: Btn, z: Vector2): Pic.pic(q, Pic.BIGS[f], z, h * 0.66, Color.WHITE if big else Color(0.2, 0.18, 0.2, 0.5))
		"gear":
			add(Btn.make(home.get_rect(), "back", "", Color("c4472d"), go_page.bind("title")), "Back")
			home.free()
			row(190, "pace", [["slow", "Slow"], ["normal", "Normal"], ["fast", "Fast"]], "normal")
			row(350, "hard", [[false, "Easy"], [true, "3 hearts"]], false)
			row(510, "about", [["math", "Math"], ["words", "Words"], ["both", "Both"]], "both")
			row(670, "ops", [["add", "Add"], ["sub", "Take away"], ["both", "Both"]], "both")
			for i in 2:
				var op: String = ["add", "sub"][i]
				var y := 840 + i * 112
				for s in [-1, 1]:
					add(Btn.make(Rect2(c.x + (60 if s < 0 else 166), y, 92, 92), "minus" if s < 0 else "plus", "", Color("2f5d8a"), func():
						put("step_" + op, clampi(int(cfg("step_" + op, 1)) + s, 1, 8))
						put("tries_" + op, [])
						build()))
		"end":
			var b := add(Btn.make(Rect2(c.x - 220, size.y - 166, 270, 116), "", "Go again", Color("4e7f4b"), func(): begin(trip.mode, true)))
			b.size_px = 44
			add(Btn.make(Rect2(c.x + 66, size.y - 166, 154, 116), "home", "", Color("c4472d"), leave))
			home.free()
	if home and is_instance_valid(home) and not home.is_inside_tree(): home.free()

func row(y: float, key: String, list: Array, other: Variant) -> void:
	var w := 460.0 / list.size()
	for i in list.size():
		var on: bool = cfg(key, other) == list[i][0]
		var b := add(Btn.make(Rect2(size.x / 2 - 230 + i * w, y, w - 8, 92), "", list[i][1], Color("4e7f4b") if on else Color("8d867b"), func():
			put(key, list[i][0])
			build()))
		b.size_px = 34 if list[i][1].length() < 8 else 27
func choose(id: String) -> void:
	if not have(id): return
	put("skin", id)
	build()

func tile(q: Btn, m: Vector2, mode: String, d: Dictionary) -> void:
	var x := 84.0
	if mode == "roll":
		Pic.boy(q, Vector2(x, m.y + 4 - absf(sin(t * 4)) * 14), 46, t * 4, Vector2(0.6, 0), 0, true, cfg("skin", "rolly"))
		q.draw_line(Vector2(x - 54, m.y + 54), Vector2(x + 54, m.y + 54), Color(1, 1, 1, 0.5), 7, true)
	else:
		Pic.boy(q, Vector2(x - 14, m.y + 8), 36, 0.3, Vector2(0.6, -0.5), 0, true, cfg("skin", "rolly"))
		Art.text(q, "+", Vector2(x + 34, m.y - 32), 56, Color("f2c14e"))
		Art.text(q, "Aa", Vector2(x + 42, m.y + 34), 40, Color("f2c14e"))
	var wide := 190.0 if d.size() else 270.0
	var c := 148 + wide / 2
	var s := "Just Roll" if mode == "roll" else "Roll & Learn"
	var px := 52
	while Art.font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > wide: px -= 1
	Art.text(q, s, Vector2(c, m.y - (24 if d.size() else 0)), px, Art.CREAM)
	if d.size(): Art.text(q, Kit.sign_(Kit.depth(int(d.n))), Vector2(c, m.y + 30), 34, Color("f2c14e"))

func pick_keys() -> void:
	var c := size / 2
	for i in trip.offer.size():
		var id: String = trip.offer[i]
		var p: Array = Kit.part(id)
		var b := add(Btn.make(Rect2(c.x - 240, size.y * 0.30 + i * 186, 480, 170), "", "", Color(Kit.TINT[p[1]]), take.bind(id)), p[2] + " " + p[3])
		b.draw_more = part_card.bind(id)
		b.set_meta("rest", true)
		Keys.label(b, str(i + 1))
	var cost: int = trip.swap_cost()
	var s := add(Btn.make(Rect2(c.x - 110, size.y * 0.30 + 570, 220, 92), "", "", Color("8a5a3a") if trip.bolts >= cost else Color("8d867b"), func():
		if trip.swap():
			Sound.play("trade")
			keep()
			build()
		else: Sound.play("knock")), "Swap")
	s.draw_more = func(q: Btn, m: Vector2):
		q.glyph_named("again", m - Vector2(54, 0), 24)
		Pic.bolt(q, m + Vector2(8, 0), 18)
		Art.text(q, str(cost), m + Vector2(56, 0), 42, Art.CREAM)

func part_card(q: Btn, m: Vector2, id: String) -> void:
	var p: Array = Kit.part(id)
	Art.panel(q, Rect2(14, m.y - 62, 124, 124), Art.CREAM, 0, 0, false)
	Pic.part(q, id, Vector2(76, m.y), 96)
	var ink: Color = Art.INK if q.color.get_luminance() > 0.62 else Art.CREAM
	var px := 44
	while Art.font.get_string_size(p[2], HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > 320: px -= 1
	Art.text(q, p[2], Vector2(312, m.y - 36), px, ink)
	px = 29
	while Art.read.get_string_size(p[3], HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > 320: px -= 1
	Art.text(q, p[3], Vector2(312, m.y + 6), px, ink)
	# Four rivets make the big toy of the family
	var n: int = trip.rivets(p[1])
	for i in 4:
		q.draw_circle(Vector2(178 + i * 32, m.y + 50), 12, Color(0, 0, 0, 0.3), true, -1, true)
		if i < n + 2 - trip.rank(id): q.draw_circle(Vector2(178 + i * 32, m.y + 50), 9, Color("f2c14e") if i < n else Color.WHITE, true, -1, true)
	Pic.pic(q, Pic.BIGS[p[1]], Vector2(314, m.y + 48), 44, Color.WHITE if n >= 3 else Color(1, 1, 1, 0.55))
	# And this is what it would light up right now
	var news: Array = trip.opens(p)
	if news.size():
		var at := Vector2(430, m.y + 52)
		q.draw_colored_polygon(Btn.star(at, 33, 0.74, 10), Color("f2c14e"))
		for i in 2: Pic.pic(q, Pic.BIGS[int(news[0][1])] if news[0].begins_with("B") else Pic.BIGS[int(news[0][i])], at + Vector2(i * 20 - 10, i * 6 - 3) * float(not news[0].begins_with("B")), 27)

func draw_pick() -> void:
	veil_()
	var y := size.y * 0.30 - 22
	Pic.mo(self, Vector2(size.x / 2 - 150, y), 1.0, t)
	Art.cut_title(self, "Pick one!", Vector2(size.x / 2 + 66, y - 74), 60, t)

func stop_keys() -> void:
	var c := size / 2
	var fork: Array = Kit.TRACKS.get(trip.n, [])
	for i in fork.size():
		var q: Array = fork[i]
		var b := add(Btn.make(Rect2(c.x - 240, size.y - 470 + i * 142, 480, 130), "", "", Color(["2f6f8f", "7a3e5d"][i]), roll_on.bind(q[0])), q[1] + " " + q[2])
		b.set_meta("rest", true)
		b.draw_more = func(w: Btn, m: Vector2):
			Art.panel(w, Rect2(14, m.y - 46, 92, 92), Art.CREAM, 0, 0, false)
			match q[0]:
				"rail": Pic.bolt(w, Vector2(60, m.y), 34)
				"bump", "star": Pic.bubble(w, Vector2(60, m.y), 34)
				"ice": Pic.pic(w, "e_snow", Vector2(60, m.y), 74)
				"yard": Pic.pic(w, "e_box", Vector2(60, m.y), 74)
				"pit": Pic.pic(w, "e_heart", Vector2(60, m.y), 70)
			Art.text(w, q[1], Vector2(292, m.y - 20), 42, Art.CREAM)
			Art.text(w, q[2], Vector2(292, m.y + 24), 27, Art.CREAM)
	var go := add(Btn.make(Rect2(c.x - 130, size.y - 172, 260, 116), "next", "", Color("4e7f4b"), roll_on.bind("")), "Keep going")
	go.picked = fork.is_empty()
	add(Btn.make(Rect2(18, 20, 80, 80), "home", "", Color("c4472d"), leave))

func draw_stop() -> void:
	veil_()
	var fork: bool = Kit.TRACKS.has(trip.n)
	var r := minf(size.x * 0.34, size.y * (0.15 if fork else 0.2))
	var c := Vector2(size.x / 2, size.y * (0.395 if fork else 0.46))
	Art.cut_title(self, Kit.LANDS[trip.n / 10 if trip.n < 80 else 7], Vector2(size.x / 2, 158), 52, t)
	Art.text(self, Kit.sign_(Kit.depth(trip.n)), Vector2(size.x / 2, 218), 40, Color("f2c14e"))
	Pic.globe(self, c, r, Kit.depth(trip.n) / Kit.CENTER, t, trip.skin)
	if not fork: Pic.boss(self, trip.n / 10 - 1, Vector2(size.x / 2, size.y - 210), 0.55, t, 0.3, true)

func draw_over() -> void:
	veil_()
	var c := size / 2
	Art.panel(self, Rect2(c.x - 240, c.y - 230, 480, 340), Art.CREAM)
	Art.cut_title(self, "What a roll!", c - Vector2(0, 168), 54, t)
	Pic.boy(self, c - Vector2(0, 62), 56, t, Vector2.ZERO, 0.5 + 0.1 * sin(t * 4), true, trip.skin)
	Art.text(self, Kit.sign_(Kit.depth(trip.n)), c + Vector2(0, 50), 56, Color("c4472d"))

func draw_title() -> void:
	# A patch of grass, and everything that is under it
	var g := size.y * 0.33
	draw_texture_rect(Art.pic("meadow_sky"), Rect2(0, 0, 1600 * size.y / 1800, size.y / 2), false)
	draw_texture_rect_region(Art.pic("meadow_mid"), Rect2(0, g - 190, size.x, 194), Rect2(400, 0, size.x * 460 / 194, 460))
	var y := g
	for i in 8:
		var h := (size.y - g) / 8 + 1
		draw_rect(Rect2(0, y, size.x, h), Color(Kit.LOOK[i][0]))
		for j in 7: draw_colored_polygon(Art.snipped(Vector2((hash(i * 9 + j) % 100) / 100.0 * size.x, y + (hash(i + j * 7) % 100) / 100.0 * h), 9 + (j * 5) % 17, 8), Color(Kit.LOOK[i][1 + j % 2]))
		y += h
	var grass := PackedVector2Array()
	for i in 41: grass.append(Vector2(size.x * i / 40, g - (9 if i % 2 else 0)))
	grass.append_array([Vector2(size.x, g + 18), Vector2(0, g + 18)])
	draw_colored_polygon(grass, Color("5f9f57"))
	# He rolls back and forth, and looks down the hole
	var hole := Vector2(size.x * 0.72, g + 4)
	draw_colored_polygon(Pic.oval(hole, 66, 15), Color("2a1210"))
	var x := size.x * (0.36 + 0.13 * sin(t * 0.9))
	Pic.boy(self, Vector2(x, g - 50), 52, x / 52.0, Vector2(cos(t * 0.9) * 0.7, 0.4), 0, true, cfg("skin", "rolly"))
	Art.cut_title(self, "Rolly Boy", Vector2(size.x / 2, 172), 92, t)
	var n: int = cfg("drops", 0)
	var far: int = cfg("floor", 0)
	if n > 0 or far > 0:
		var s := "%d drops" % n if n > 0 else Kit.sign_(Kit.depth(far))
		Art.panel(self, Rect2(size.x - 196, 24, 178, 70), Art.CREAM)
		Art.star(self, Vector2(size.x - 168, 58), 19)
		var px := 32
		while Art.font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > 122: px -= 1
		Art.text(self, s, Vector2(size.x - 84, 59), px, Art.INK)

func draw_gear() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("6d5a66"))
	for i in 24: draw_colored_polygon(Art.snipped(Vector2((i * 137) % int(size.x), (i * 211) % int(size.y)), 22 + i % 5 * 8, 8), Color("7a6674") if i % 2 else Color("5f4d59"))
	Art.cut_title(self, "Settings", Vector2(size.x / 2 + 30, 66), 56, t)
	for q in [["Pace", 166], ["Hearts", 326], ["Learn", 486], ["Math", 646]]: Art.text(self, q[0], Vector2(size.x / 2, q[1]), 30, Art.CREAM)
	for i in 2:
		var op: String = ["add", "sub"][i]
		var y := 840 + i * 112 + 46
		var at: Array = [["2+3", "5-2"], ["6+3", "9-4"], ["7+7", "14-6"], ["13+4", "18-5"], ["32+5", "40-20"], ["23+14", "46-12"], ["52+36", "87-25"], ["47+28", "72-38"]][int(cfg("step_" + op, 1)) - 1]
		Art.text(self, at[i], Vector2(size.x / 2 - 110, y), 54, Color("f2c14e"))

func draw_bag() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("4a4e6a"))
	Art.cut_title(self, "My parts", Vector2(size.x / 2 + 30, 78), 62, t)

# ---------------------------------------------------------------- the jar
func jar_box() -> Rect2: return Rect2(size.x / 2 - 190, 170, 380, maxf(240, size.y - 170 - 560))
func fill_jar() -> void:
	jar.clear()
	var b := jar_box()
	for m in Kit.MARBLES: if have(m[0]): for i in (1 if m[0] != "rolly" else 3): jar.append({id = m[0], p = Vector2(b.get_center().x + rng.randf_range(-80, 80), b.position.y + 30 - jar.size() * 50), v = Vector2.ZERO, a = rng.randf() * 6})
## Real marbles: they fall, roll, knock into each other, and go where the phone is tilted.
func tumble(d: float) -> void:
	var b := jar_box()
	var g := Input.get_accelerometer()
	var pull := Vector2(g.x, -g.y) * 130 if g.length() > 2 else Vector2(0, 1200)
	for step in 3:
		var h := d / 3
		for q in jar:
			q.v = (q.v + pull * h) * (1 - 0.5 * h)
			q.p += q.v * h
			q.a += q.v.x * h / 36
			for axis in 2:
				var lo: float = b.position[axis] + 46 if axis == 0 else -900.0
				var hi: float = b.end[axis] - 46
				if q.p[axis] < lo or q.p[axis] > hi:
					if absf(q.v[axis]) > 160 and t - clink > 0.05:
						clink = t
						play("glass", rng.randf_range(0.9, 1.4))
					q.p[axis] = clampf(q.p[axis], lo, hi)
					q.v[axis] *= -0.45
		for i in jar.size(): for j in range(i + 1, jar.size()):
			var n: Vector2 = jar[j].p - jar[i].p
			var far := n.length()
			if far >= 72 or far < 0.01: continue
			n /= far
			var hit: float = (jar[i].v - jar[j].v).dot(n)
			jar[i].p -= n * (72 - far) / 2
			jar[j].p += n * (72 - far) / 2
			if hit <= 0: continue
			if hit > 110 and t - clink > 0.05:
				clink = t
				play("glass", rng.randf_range(1.1, 1.7))
			jar[i].v -= n * hit * 0.8
			jar[j].v += n * hit * 0.8
func draw_jar() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("5a3f5e"))
	Art.cut_title(self, "My marbles", Vector2(size.x / 2 + 34, 78), 58, t)
	var b := jar_box()
	draw_rect(b.grow(8), Color(0.75, 0.9, 0.95, 0.2))
	for q in jar: if q.p.y > b.position.y - 30: Pic.boy(self, q.p, 36, q.a, Vector2(clampf(q.v.x / 300, -1, 1), 0.2), 0, true, q.id)
	draw_rect(b.grow(8), Color(1, 1, 1, 0.75), false, 9)
	draw_rect(Rect2(b.position + Vector2(18, 24), Vector2(15, b.size.y - 70)), Color(1, 1, 1, 0.35))
	draw_rect(Rect2(b.position - Vector2(22, 30), Vector2(b.size.x + 44, 26)), Color("c98a45"))

# ---------------------------------------------------------------- the middle of the Earth
func poke(p: Vector2) -> void:
	var c := Vector2(size.x / 2, size.y * 0.47)
	for i in toys.size(): if (c + toys[i].p * size.x / 640).distance_to(p) < 70:
		toys[i].hop = 1.0
		toys[i].v += (c + toys[i].p * size.x / 640 - p).normalized() * 90
		play("bonk", 0.8 + i * 0.1)
		return
	drift_v += (c + drift - p).limit_length(200) * 0.9
	Sound.play("pop", 1.2)
func float_on(d: float) -> void:
	drift_v *= 1 - 0.6 * d
	drift_v += -drift * 0.5 * d
	drift += drift_v * d
	for q in toys:
		q.hop = maxf(0, q.hop - d)
		q.v = q.v.limit_length(70)
		q.p += q.v * d
		if q.p.length() > 290 or q.p.length() < 170: q.v = (q.p.normalized() * 240 - q.p) * 0.4 + q.v.rotated(0.5) * 0.3
func draw_end() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("2b1f38"))
	var c := Vector2(size.x / 2, size.y * 0.47)
	var z := size.x / 640
	# The camera pulls back: first only the glow, then the whole cut-open Earth
	for l in [[330.0, "3f7a45"], [327.0, "8b6f6a"], [322.0, "9c5a3a"], [296.0, "9c3f36"], [190.0, "e07a2f"], [84.0, "ffe9a8"]]: draw_circle(c, l[0] * z, Color(l[1]), true, -1, true)
	for i in 7: draw_arc(c, (100 + i * 12) * z, t * 0.2 + i, t * 0.2 + i + 1.8, 18, Color("f6b45a"), 6, true)
	# The way home
	for i in 24: draw_circle(c - Vector2(0, (88 + i * 10.3) * z), 3.5, Color(1, 1, 1, 0.8), true, -1, true)
	Fam.fit(self, Art.pic("t_house0"), c - Vector2(0, 346 * z), Vector2(44, 44))
	for i in toys.size():
		var q: Dictionary = toys[i]
		Pic.boss(self, i, c + q.p * z + Vector2(0, 46 * z), 0.44 * z * (1 + 0.35 * sin(q.hop * PI)), t + i, 0.3 * sin(q.hop * PI), q.hop > 0)
	Pic.boy(self, c + drift, 50 * z, t * 0.7, drift_v.limit_length(200) / 200, 0, true, trip.skin)
	Art.cut_title(self, "The center!", Vector2(size.x / 2, 74), 66, t)
	var r := Rect2(size.x / 2 - 220, 124, 440, 96)
	Art.panel(self, r, Color("f2c14e") if better else Art.CREAM)
	Pic.globe(self, r.position + Vector2(56, 47), 32, 1, t)
	Art.text(self, "%d drops" % trip.drops, r.position + Vector2(210, 47), 48, Art.INK)
	if better and old_best > 0: Art.star(self, r.position + Vector2(394, 46), 28)
	# And what was done the other way up
	var up: int = Save.cfg.get_value("bounce", "jumps", 0)
	if up > 0 and not better:
		Fam.fit(self, Art.pic("e_moon"), r.position + Vector2(336, 47), Vector2(50, 50))
		Art.text(self, str(up), r.position + Vector2(394, 47), 36, Art.INK)
