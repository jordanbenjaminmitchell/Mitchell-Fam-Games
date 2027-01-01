extends Control
## Munch Maze: run through a maze, eat every cookie, and stay away from the monsters.
## It is a small roguelite: a run is twelve mazes, and before every maze there are three cards to pick from. The mazes get bigger and faster, with more monsters, and every fourth one has a king.
## Every maze is new, the left half is the mirror of the right one, and there is never a dead end.
## The easy way can not be lost: whoever is caught starts again from the bottom and keeps everything. Hard mode has three hearts.
const Fam := preload("res://scripts/Fam.gd")
const Keys := preload("res://scripts/Keys.gd")
const Cards := preload("res://scripts/MunchCards.gd")
const LAST := 12               # mazes in a run
## Rooms in half of the maze, and rooms from top to bottom, for every maze
const SIZES := [[4, 4], [5, 5], [5, 5], [5, 5], [6, 5], [6, 6], [6, 6], [6, 6], [7, 6], [7, 6], [7, 7], [7, 7]]
const DIRS := [Vector2i.LEFT, Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN]
var RX := 5
var RY := 5
var W := 21
var H := 11
var HOME := Vector2i(10, 5)
var START := Vector2i(9, 9)
## How long every power lasts, in seconds. The bubble stays until it is needed, and poison, the bell and the rainbow work at once.
const POWERS := {star = 7.5, snow = 6.0, shoes = 9.0, jack = 11.0, bubble = 0.0, poison = 0.0}
## These only come with a card.
const MORE := {zoom = 3.0, bell = 0.0, jam = 8.0, ghost = 7.0, coin = 12.0, rainbow = 0.0}
const PALS := {duck = 2.3, rabbit = 4.2, turtle = 4.0, penguin = 4.0, monkey = 3.4}
## The floor, the walls, their light side, and the monsters that live there.
const LANDS := [["meadow", "cfdc9c", "4e7f4b", "6c9d5f", ["meadow", "farm", "town", "snow"]], ["candy", "f6d9dc", "b0476a", "d2718f", ["candy", "town", "ocean", "farm"]], ["snow", "dfeaf1", "5f8fb0", "8fb8d2", ["snow", "space", "candy", "meadow"]],
	["farm", "efdca4", "a8642e", "c98a45", ["farm", "meadow", "town", "candy"]], ["ocean", "bfe0dc", "2a7f7a", "4aa39b", ["ocean", "snow", "space", "farm"]], ["space", "3a3f6e", "8a7ab8", "ab9dd2", ["space", "town", "ocean", "candy"]]]
var main
var app
var rng := RandomNumberGenerator.new()
var state := "ready"          # ready, pick, play, caught, win, crown, over
var page := ""                # hand or book: the cards, and the maze waits
var leaf := 0
var hand: Array = []           # the cards of this run
var table: Array = []          # the cards to pick from
var chosen := ""
var count := {}                # card -> how often, for everything that is counted
var rest := {}                 # card -> seconds until it works again
var used := {}                 # cards that work once in every maze
var todo: Array = []           # what the cards bring, one after the other
var shown: Array = []          # cards that just worked: {id, t}
var pals: Array = []
var flying: Array = []         # cookies on the way: {p, t}
var top := {}                  # how long a power was when it began
var straight := 0
var last_dir := Vector2i.ZERO
var bonked := 0
var bumps := 0                 # how often the player was caught in this maze
var crowned := false           # the king of this maze is gone
var hard := false
var t := 0.0
var level := 1
var score := 0
var record := false
var hearts := 3
var open := PackedByteArray()  # 1 where somebody can walk
var dots := {}                 # cell -> true
var left_over := 0
var dist := PackedInt32Array() # steps from every cell to the player
var home_dist := PackedInt32Array()
var me := {}
var want := Vector2i.ZERO
var foes: Array = []
var gifts := {}                # cell -> kind
var treat := {}                # a cupcake that comes once: {at, t}
var bag: Array = []
var next_gift := 9.0
var on := {}
var chain := 0
var wait := 0.0
var bits: Array = []
var words: Array = []
var shots: Array = []          # drops of poison: {p, foe}
var eaten := 0
var k := 50.0                  # one cell on the screen
var o := Vector2.ZERO
var walls := Control.new()
var press := Vector2(-1, -1)
var slid := false
var steered := false

func best(h := hard) -> int: return Save.cfg.get_value("maze", "best_hard" if h else "best", 0)
func land() -> Array: return LANDS[(level - 1) % LANDS.size()]
func king_maze(l := level) -> bool: return l % 4 == 0
## The sum of everything the cards say about one thing.
func stat(what: String) -> float:
	var out := 0.0
	for id in hand: out += float(Cards.cards()[id].get("stat", {}).get(what, 0.0))
	return out
func most_hearts() -> int: return 3 + int(stat("heart"))
func idx(c: Vector2i) -> int: return c.y * W + c.x
func wrap_x(c: Vector2i) -> Vector2i: return Vector2i(posmod(c.x, W), c.y)
func can_go(c: Vector2i) -> bool:
	c = wrap_x(c)
	return c.y >= 0 and c.y < H and open[idx(c)] == 1

func _ready() -> void:
	rng.randomize()
	walls.mouse_filter = Control.MOUSE_FILTER_IGNORE
	walls.show_behind_parent = true
	walls.draw.connect(paint_walls)
	add_child(walls)
	resized.connect(_size)
	new_maze()
	_size()
	Sound.say(["mz_hi_pc" if Fam.PC else "mz_hi"])

func _size() -> void:
	k = minf((size.x - 24) / W, (size.y - 128) / H)
	o = Vector2((size.x - k * W) / 2, 114 + (size.y - 122 - k * H) / 2)
	walls.size = size
	walls.queue_redraw()
	build()

# ---------------------------------------------------------------- the maze
func set_open(c: Vector2i, v := 1) -> void:
	open[idx(c)] = v
	open[idx(Vector2i(W - 1 - c.x, c.y))] = v

func measure() -> void:
	var q: Array = SIZES[mini(level, SIZES.size()) - 1]
	RX = q[0]
	RY = q[1]
	W = RX * 4 + 1
	H = RY * 2 + 1
	HOME = Vector2i(RX * 2, (RY - 1) / 2 * 2 + 1)
	START = Vector2i(RX * 2 - 1, H - 2)

func new_maze() -> void:
	measure()
	open.resize(W * H)
	open.fill(0)
	var mid := RX * 2
	var row := HOME.y / 2
	# Dig through the left half
	var first := Vector2i(RX - 1, row)
	var been := {first: true}
	var stack: Array = [first]
	set_open(first * 2 + Vector2i.ONE)
	while stack.size():
		var c: Vector2i = stack[-1]
		var ways: Array = DIRS.filter(func(d): return room_ok(c + d) and not been.has(c + d))
		if ways.is_empty():
			stack.pop_back()
			continue
		var d: Vector2i = ways[rng.randi() % ways.size()]
		been[c + d] = true
		set_open(c * 2 + Vector2i.ONE + d)
		set_open((c + d) * 2 + Vector2i.ONE)
		stack.append(c + d)
	# Doors in the middle, and a tunnel from one side to the other
	for r in [row, rng.randi() % row, row + 1 + rng.randi() % (RY - row - 1)]: open[idx(Vector2i(mid, r * 2 + 1))] = 1
	open[idx(Vector2i(0, HOME.y))] = 1
	open[idx(Vector2i(W - 1, HOME.y))] = 1
	# No dead ends: one more door wherever there is only one
	for again in 2: for y in RY: for x in RX:
		var c := Vector2i(x, y) * 2 + Vector2i.ONE
		var shut: Array = DIRS.filter(func(d): return not can_go(c + d) and (room_ok(Vector2i(x, y) + d) or c.x + d.x == mid))
		var doors: int = DIRS.filter(func(d): return can_go(c + d)).size()
		if doors < 2 and shut.size(): set_open(c + shut[rng.randi() % shut.size()])
	for i in RX - 2:
		var c := Vector2i(rng.randi() % RX, rng.randi() % RY)
		var d: Vector2i = DIRS[rng.randi() % 4]
		if room_ok(c + d): set_open(c * 2 + Vector2i.ONE + d)
	home_dist = steps_from(HOME)
	dots.clear()
	for y in H: for x in W: if open[y * W + x]: dots[Vector2i(x, y)] = true
	for c in [START, HOME]: dots.erase(c)
	gifts.clear()
	treat = {}
	eaten = 0
	next_gift = 9
	bag.clear()
	todo.clear()
	used.clear()
	flying.clear()
	straight = 0
	bonked = 0
	bumps = 0
	# Four powers wait near the corners
	for c in [Vector2i(1, 1), Vector2i(W - 2, 1), Vector2i(1, H - 2), Vector2i(W - 2, H - 2)]:
		gifts[c] = draw_gift_kind()
		dots.erase(c)
	# A broom was here
	if stat("clean") > 0:
		var all := dots.keys()
		for i in int(all.size() * minf(0.5, stat("clean"))): dots.erase(all[rng.randi() % all.size()])
	left_over = dots.size()
	put_all()
	for i in int(stat("gifts")): drop_gift()
	pals.clear()
	for id in hand:
		var p: String = Cards.cards()[id].get("pal", "")
		if p != "": pals.append({kind = p, at = START, dir = Vector2i.ZERO, f = 0.0, cool = 0.0, look = 1.0})
	if walls.is_inside_tree(): _size()
	Sound.tune({farm = "meadow"}.get(land()[0], land()[0]))

func room_ok(c: Vector2i) -> bool: return c.x >= 0 and c.x < RX and c.y >= 0 and c.y < RY

func draw_gift_kind() -> String:
	if bag.is_empty():
		bag = POWERS.keys()
		for id in hand: if Cards.cards()[id].has("floor"): bag.append(Cards.cards()[id].floor)
		for i in range(bag.size() - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var q = bag[i]
			bag[i] = bag[j]
			bag[j] = q
	return bag.pop_back()

## Everybody back to where they begin.
func put_all() -> void:
	me = {at = START, dir = Vector2i.ZERO, f = 0.0, look = 1.0}
	want = Vector2i.ZERO
	last_dir = Vector2i.ZERO
	var many := mini(3 + RX, 3 + (level - 1) / 2) if hard else mini(6, 2 + (level - 1) / 3)
	many = maxi(1, many - int(stat("fewer")))
	var mid := HOME.x
	var spots := [HOME, HOME + Vector2i.LEFT, HOME + Vector2i.RIGHT, Vector2i(mid, 1) if can_go(Vector2i(mid, 1)) else Vector2i(mid - 1, 1), Vector2i(mid + 1, 1), Vector2i(3, 1), Vector2i(W - 4, 1), Vector2i(1, HOME.y), Vector2i(W - 2, HOME.y), Vector2i(mid - 1, 1)]
	foes = foes.filter(func(f): return f.gone)
	many -= foes.size()
	for i in maxi(0, many):
		var f := {at = spots[i], dir = Vector2i.ZERO, f = 0.0, kind = i, b = Beast.make(land()[4][i % 4]), sent = false, rest = 1.2 + i * 1.6 + stat("sleep"), gone = false, ice = 0.0, king = 0, way = "", cool = 4.0 + i, rush = 0.0}
		# From maze 5 some of them dash, and from maze 7 some hop over the bushes
		if level >= 5 and i % 3 == 1: f.way = "dash"
		if level >= 7 and i % 3 == 2: f.way = "hop"
		if i == 0 and king_maze() and not crowned: f.king = 3
		foes.append(f)
	on.erase("star")
	on.erase("snow")
	on.erase("scare")
	shots.clear()
	dist = steps_from(me.at)

func steps_from(c: Vector2i) -> PackedInt32Array:
	var out := PackedInt32Array()
	out.resize(W * H)
	out.fill(999)
	out[idx(c)] = 0
	var line: Array = [c]
	var i := 0
	while i < line.size():
		var q: Vector2i = line[i]
		i += 1
		for d in DIRS:
			var n := wrap_x(q + d)
			if n.y < 0 or n.y >= H or open[idx(n)] == 0 or out[idx(n)] < 999: continue
			out[idx(n)] = out[idx(q)] + 1
			line.append(n)
	return out

# ---------------------------------------------------------------- buttons
func build() -> void:
	for c in get_children(): if c != walls: c.queue_free()
	walls.visible = state != "pick" and page == ""
	add_child(Btn.make(Rect2(20, 14, 84, 84), "back" if page != "" else "home", "", Color("c4472d"), func():
		if page != "": show_page("")
		else: main.open("menu")))
	if page != "":
		book_page()
		return
	var c := size / 2
	if state in ["play", "caught"] and hand.size():
		var b := Btn.make(Rect2(304, 20, 104, 76), "", "", Color("2f5d8a"), func(): show_page("hand"))
		b.set_meta("read", "My cards")
		b.draw_more = func(q: Btn, m: Vector2):
			Cards.token(q, "card", m - Vector2(20, 0), 58)
			Art.text(q, str(hand.size()), m + Vector2(28, 0), 36, Art.CREAM)
		add_child(b)
	match state:
		"ready":
			var run: Dictionary = saved()
			if run.size():
				var r := big("Keep going", Vector2(c.x - 430, c.y + 10), Color("4e7f4b"), keep_going)
				r.picked = true
				big("Munch!", Vector2(c.x + 10, c.y + 10), Color("2f5d8a"), func(): start(false)).size_px = 54
			else:
				var a := big("Munch!", Vector2(c.x - 210, c.y + 10), Color("4e7f4b"), func(): start(false))
				a.size_px = 54
				a.picked = true
			var h := Btn.make(Rect2(c.x - 430, c.y + 144, 420, 96), "", "", Color("7a3e5d"), func(): start(true))
			h.set_meta("read", "Hard mode")
			h.draw_more = func(q: Btn, m: Vector2):
				Art.text(q, "Hard mode", Vector2(150, m.y), 40, Art.CREAM)
				Art.panel(q, Rect2(268, m.y - 27, 134, 54), Art.CREAM, 0, 0, false)
				for i in 3: Fam.fit(q, Art.pic("e_heart"), Vector2(296 + i * 39, m.y), Vector2(36, 36))
			add_child(h)
			var k2 := Btn.make(Rect2(c.x + 10, c.y + 144, 420, 96), "", "", Color("c98a45"), func(): show_page("book"))
			k2.set_meta("read", "My cards")
			k2.draw_more = func(q: Btn, m: Vector2):
				Cards.token(q, "card", Vector2(64, m.y), 74)
				Art.text(q, "My cards", Vector2(200, m.y), 40, Art.CREAM)
				Art.text(q, "%d of %d" % [Cards.found().size(), Cards.cards().size()], Vector2(346, m.y), 26, Art.CREAM)
			add_child(k2)
		"pick": pick_page()
		"win": big("Pick a card!", Vector2(c.x - 210, c.y + 90), Color("4e7f4b"), next_maze).picked = true
		"crown":
			big("Keep munching!", Vector2(c.x - 430, c.y + 130), Color("4e7f4b"), next_maze).picked = true
			big("The end", Vector2(c.x + 10, c.y + 130), Color("2f5d8a"), func():
				forget()
				state = "ready"
				build())
		"over":
			big("Try again!", Vector2(c.x - 430, c.y + 90), Color("4e7f4b"), func(): start(true)).picked = true
			big("Easy mode", Vector2(c.x + 10, c.y + 90), Color("2f5d8a"), func(): start(false))

func big(s: String, at: Vector2, c: Color, act: Callable) -> Btn:
	var b := Btn.make(Rect2(at, Vector2(420, 112)), "", s, c, act)
	b.size_px = 46
	add_child(b)
	return b

func start(h: bool) -> void:
	hard = h
	level = 1
	score = 0
	hearts = 3
	record = false
	hand.clear()
	count.clear()
	deal()

func next_maze() -> void:
	level += 1
	deal()

# ---------------------------------------------------------------- the cards
func deal() -> void:
	# After a king, one of the cards is always golden
	table = Cards.offer(hand, mini(5, 3 + int(stat("cards"))), level, int(stat("luck")), hard, rng, level > 1 and king_maze(level - 1))
	chosen = ""
	remember()
	if table.is_empty():
		begin()
		return
	state = "pick"
	Sound.play("whoosh")
	Sound.say(["mz_pick"])
	build()

func pick_page() -> void:
	var n := table.size()
	var gap := 20.0
	var w := minf(372, (size.x - 60 - gap * (n - 1)) / n)
	var h := size.y - 262
	var x0 := (size.x - w * n - gap * (n - 1)) / 2
	for i in n:
		var id: String = table[i]
		var b := Btn.make(Rect2(x0 + i * (w + gap), 122, w, h), "", "", Art.CREAM, func(): choose_card(id))
		b.set_meta("id", id)
		b.set_meta("read", Cards.cards()[id].name)
		b.picked = chosen == id
		b.draw_more = func(q: Btn, m: Vector2): Cards.face(q, id, w, h, m.y - (h - 7) / 2)
		add_child(b)
	var t2 := big("Take it!", Vector2(size.x / 2 - 210, size.y - 124), Color("4e7f4b") if chosen != "" else Color("a59c8c"), take_card)
	t2.size = Vector2(420, 106)
	t2.set_meta("take", true)

func choose_card(id: String) -> void:
	if chosen == id: return
	chosen = id
	Sound.play("sparkle", 0.9 + 0.12 * table.find(id))
	Sound.say(["mc_" + id])
	for b in get_children(): if b is Btn:
		if b.has_meta("id"): b.picked = b.get_meta("id") == id
		if b.has_meta("take"): b.color = Color("4e7f4b")
		b.queue_redraw()

func take_card() -> void:
	if chosen == "":
		Sound.play("knock")
		Sound.say(["mz_pick"])
		return
	hand.append(chosen)
	if Cards.cards()[chosen].get("stat", {}).has("heart"): hearts += 1
	var have: Array = Cards.found().duplicate()
	if not chosen in have:
		have.append(chosen)
		Save.cfg.set_value("maze", "cards", have)
	begin()

func begin() -> void:
	table = []
	remember()
	on.clear()
	foes.clear()
	crowned = false
	new_maze()
	state = "play"
	Sound.play("win" if king_maze() else "whoosh")
	if king_maze(): Sound.say(["mz_king"])
	build()
	event("start")

## A run waits for the next visit. It is kept at the start of every maze.
func remember() -> void:
	Save.cfg.set_value("maze", "run", {hard = hard, level = level, score = score, hearts = hearts, hand = hand.duplicate(), count = count.duplicate(), table = table.duplicate()})
	Save.write()

func forget() -> void:
	Save.cfg.set_value("maze", "run", {})
	Save.write()

func saved() -> Dictionary: return Save.cfg.get_value("maze", "run", {})

func keep_going() -> void:
	var r := saved()
	hard = r.hard
	level = r.level
	score = r.score
	hearts = r.hearts
	record = false
	hand = r.hand.filter(func(c): return Cards.cards().has(c))
	count = r.count.duplicate()
	table = r.table.filter(func(c): return Cards.cards().has(c))
	chosen = ""
	if table.is_empty(): begin()
	else:
		state = "pick"
		Sound.say(["mz_pick"])
		build()

func show_page(p: String) -> void:
	page = p
	leaf = 0
	chosen = hand[-1] if p == "hand" and hand.size() else ""
	Sound.play("whoosh")
	build()

## All the cards, or only the ones of this run. A tap reads one.
func book_page() -> void:
	var list: Array = hand if page == "hand" else Cards.cards().keys()
	if page == "book":
		list = list.duplicate()
		list.sort_custom(func(a, b): return int(Cards.cards()[a].rank) < int(Cards.cards()[b].rank))
	var have: Array = list if page == "hand" else Cards.found()
	var wide := size.x - 470
	var s := 96.0
	var nx := int(wide / (s + 12))
	var ny := int((size.y - 240) / (s + 12))
	var per := nx * ny
	leaf = clampi(leaf, 0, maxi(0, (list.size() - 1) / per))
	var x0 := 30 + (wide - nx * (s + 12)) / 2
	for i in mini(per, list.size() - leaf * per):
		var id: String = list[leaf * per + i]
		var c: Dictionary = Cards.cards()[id]
		var mine: bool = id in have
		var b := Btn.make(Rect2(x0 + (i % nx) * (s + 12), 122 + (i / nx) * (s + 12), s, s), "", "", Color(Cards.RANKS[int(c.rank)][1]) if mine else Color("b9ae9c"), func():
			if not mine:
				Sound.play("knock")
				return
			chosen = id
			Sound.say(["mc_" + id])
			for q in get_children(): if q is Btn and q.has_meta("id"):
				q.picked = q.get_meta("id") == id
				q.queue_redraw()
			queue_redraw())
		b.set_meta("id", id)
		b.picked = id == chosen
		b.set_meta("read", c.name if mine else "")
		b.draw_more = func(q: Btn, m: Vector2):
			if mine: Fam.fit(q, Art.pic(c.icon), m, Vector2(70, 70))
			else: Art.text(q, "?", m, 48, Color("8a7f6d"))
		add_child(b)
	if list.size() > per:
		for d in [-1, 1]: if leaf + d >= 0 and (leaf + d) * per < list.size():
			add_child(Btn.make(Rect2(30 + wide / 2 + (60 if d > 0 else -200), size.y - 104, 140, 84), "back" if d < 0 else "next", "", Color("2f5d8a"), func():
				leaf += d
				chosen = ""
				build()))

## Something happened. Every card that waits for it counts, and brings what it says.
func event(what: String) -> void:
	for id in hand:
		var c: Dictionary = Cards.cards()[id]
		if c.get("on", "") != what: continue
		if what == "near":
			if rest.get(id, 0.0) > 0: continue
			rest[id] = float(c.n)
		elif what == "tunnel":
			if rest.get(id, 0.0) > 0: continue
			rest[id] = 5.0
		elif c.n > 1:
			count[id] = count.get(id, 0) + 1
			if count[id] < ceili(c.n * (1 - stat("quick"))): continue
			count[id] = 0
		todo.append({id = id, brings = c.brings, m = int(c.m)})

func bring() -> void:
	var j: Dictionary = todo.pop_front()
	shown.append({id = j.id, t = 0.0})
	if shown.size() > 5: shown.pop_front()
	do_it(j.brings, j.m)

func closest() -> Dictionary:
	var who: Array = foes.filter(func(f): return not f.gone and not f.sent and f.ice <= 0)
	who.sort_custom(func(a, b): return dist[idx(a.at)] < dist[idx(b.at)])
	return who[0] if who.size() else {}

func do_it(what: String, m: int) -> void:
	match what:
		"far":
			var all := dots.keys()
			for i in mini(m, all.size()):
				var j := rng.randi_range(i, all.size() - 1)
				var c: Vector2i = all[j]
				all[j] = all[i]
				fly(c)
				if state != "play": return
		"row":
			for s in [1, -1]:
				var c: Vector2i = me.at
				for i in W:
					if not can_go(c): break
					fly(wrap_x(c))
					if state != "play": return
					c = wrap_x(c + Vector2i(s, 0))
		"ring":
			for y in range(-3, 4): for x in range(-3, 4):
				var c := wrap_x(me.at + Vector2i(x, y))
				if absi(x) + absi(y) <= 4: fly(c)
				if state != "play": return
		"ice1":
			var f := closest()
			if f.size(): f.ice = float(m)
		"home1":
			var f := closest()
			if f.size(): send(f)
		"homeall": for f in foes: if not f.gone: send(f)
		"slow": give("jam", m)
		"scare": give("scare", m)
		"drop": drop_gift()
		"pts": add_score(m, spot(me), "")
		"cake": treat = {at = HOME, t = 14.0}
		"heart":
			if hard and hearts < most_hearts(): hearts += 1
		"poison": potion(spot(me))
		"bell", "rainbow": now(what)
		_: give(what, maxf(m, 2.5) if what == "zoom" else m)

## A power for this many seconds. One that is already working gets longer, never shorter.
func give(kind: String, secs: float) -> void:
	if kind == "bubble":
		on.bubble = on.get("bubble", 0.0) + 1.0
		return
	if kind == "star" and not on.has("star"): scared()
	if kind == "snow": for f in foes: f.ice = maxf(f.ice, secs)
	on[kind] = maxf(on.get(kind, 0.0), secs)
	top[kind] = on[kind]

func send(f: Dictionary) -> void:
	f.sent = true
	f.ice = 0.0
	f.rest = 0.0
	puff(spot(f), 8, Color("fffaf0"))

func scared() -> void:
	chain = 0
	for f in foes: if f.dir != Vector2i.ZERO and not f.sent and not f.gone: turn_round(f)

func potion(p: Vector2) -> void:
	var f := closest()
	if f.size(): shots.append({p = p, foe = f})

## Presents that work at once.
func now(kind: String) -> void:
	match kind:
		"bell":
			Sound.play("ding")
			for f in foes: if not f.gone: send(f)
		"rainbow":
			var list := ["star", "shoes", "snow", "jack", "coin", "bubble"]
			for i in 3: give(list.pop_at(rng.randi() % list.size()), 7)

## A cookie that flies to the player. These do not count for the cards that count cookies, or it would never stop.
func fly(c: Vector2i) -> void:
	if not dots.has(c): return
	if flying.size() < 40: flying.append({p = center(c), t = 0.0})
	eat(c, false)

# ---------------------------------------------------------------- moving
func fast_me() -> float: return minf(6.0, 4.3 + level * 0.12) * (1 + stat("speed")) * (1.5 if on.has("shoes") else 1.0) * (2.0 if on.has("zoom") else 1.0)
func fast(f: Dictionary) -> float:
	if f.sent: return 9.0
	var v := (minf(4.6, 2.75 + level * 0.14) if hard else minf(3.7, 2.4 + level * 0.11)) + maxf(0, level - LAST) * 0.1
	v *= 1 - minf(0.6, stat("foe"))
	# The easy way gets easier in a maze where somebody is caught again and again
	if not hard: v *= maxf(0.5, 1 - 0.07 * bumps)
	if on.has("star") or on.has("scare"): v *= 0.6
	if on.has("jam"): v *= 0.5
	if f.king > 0: v *= 0.9
	if f.rush > 0: v *= 1.7
	return v

func _process(d: float) -> void:
	d = minf(d, 0.05)
	t += d
	for f in foes: if f.ice <= 0: f.b.tick(d)
	match state:
		"play" when page == "": play(d)
		"caught":
			wait -= d
			if wait <= 0: after_caught()
	for b in bits:
		b.t += d
		b.v.y += 620 * d
		b.p += b.v * d
	bits = bits.filter(func(b): return b.t < 0.9)
	for w in words: w.t += d
	words = words.filter(func(w): return w.t < 1.1)
	for q in flying: q.t += d * 3.2
	flying = flying.filter(func(q): return q.t < 1)
	for q in shown: q.t += d
	shown = shown.filter(func(q): return q.t < 1.5)
	queue_redraw()

func play(d: float) -> void:
	for q in on.keys():
		if q == "bubble": continue
		on[q] -= d
		if on[q] <= 0: on.erase(q)
	if not on.has("star"): chain = 0
	for id in rest: rest[id] -= d
	for id in hand:
		var c: Dictionary = Cards.cards()[id]
		if c.get("on", "") == "tick":
			used[id] = used.get(id, 0.0) + d
			if used[id] >= c.n:
				used[id] = 0.0
				todo.append({id = id, brings = c.brings, m = int(c.m)})
	if todo.size(): bring()
	if state != "play": return
	key_way()
	walk_me(d)
	for f in foes: if not f.gone: walk_foe(f, d)
	if state != "play": return
	for p in pals:
		walk_pal(p, d)
		if state != "play": return
	if foes.any(func(f): return not f.gone and not f.sent and f.ice <= 0 and f.rest <= 0 and dist[idx(f.at)] <= 3): event("near")
	if on.has("jack"): fetch()
	if state != "play": return
	for s in shots:
		var to := spot(s.foe) - Vector2(0, k * 0.4)
		s.p = s.p.move_toward(to, 1300 * d)
		if s.p.distance_to(to) < 16:
			if s.foe.king > 0: hit_king(s.foe)
			else: s.foe.gone = true
			s.hit = true
			Sound.play("pop", 0.8)
			puff(to, 20, Color("7fc24f"))
			add_score(100, to, "Poof!")
	shots = shots.filter(func(s): return not s.has("hit"))
	next_gift -= d
	if next_gift < 0:
		next_gift = rng.randf_range(11, 16) * (1 - stat("mail"))
		if gifts.size() < 3: drop_gift()
	if not treat.is_empty():
		treat.t -= d
		if treat.t <= 0: treat = {}

## A new power, somewhere that is not too close.
func drop_gift() -> void:
	var list: Array = []
	for y in H: for x in W:
		var c := Vector2i(x, y)
		if open[idx(c)] and not gifts.has(c) and dist[idx(c)] > 5 and c.x > 0 and c.x < W - 1: list.append(c)
	if list.is_empty(): return
	var c: Vector2i = list[rng.randi() % list.size()]
	gifts[c] = draw_gift_kind()
	puff(center(c), 8, Color(Cards.COLORS[gifts[c]]))
	Sound.play("sparkle", 1.2)

func walk_me(d: float) -> void:
	# Turning round is always possible, at once
	if me.dir != Vector2i.ZERO and want == -me.dir:
		me.at = wrap_x(me.at + me.dir)
		me.dir = want
		me.f = 1 - me.f
		bent()
	var go := fast_me() * d
	while go > 0:
		if me.dir == Vector2i.ZERO or me.f >= 1:
			if me.f >= 1:
				var was: Vector2i = me.at
				me.at = wrap_x(me.at + me.dir)
				me.f = 0.0
				if absi(me.at.x - was.x) > 1: event("tunnel")
				straight += 1
				if straight > 0: event("run")
				arrive()
				if state != "play": return
			if want != Vector2i.ZERO and can_go(me.at + want):
				me.dir = want
				bent()
			elif me.dir != Vector2i.ZERO and not can_go(me.at + me.dir): me.dir = Vector2i.ZERO
			if me.dir == Vector2i.ZERO: return
			if me.dir.x != 0: me.look = signf(me.dir.x)
		var step := minf(go, 1.0 - me.f)
		me.f += step
		go -= step
		if step <= 0.0001: go = 0
		if me.f > 0.999: me.f = 1.0

## Every corner counts for some cards, and ends the run straight ahead.
func bent() -> void:
	if me.dir == last_dir: return
	if last_dir != Vector2i.ZERO and me.dir != -last_dir: event("turn")
	last_dir = me.dir
	straight = 0
	for id in hand: if Cards.cards()[id].get("on", "") == "run": count[id] = 0

func arrive() -> void:
	dist = steps_from(me.at)
	eat(me.at)
	if state != "play": return
	if stat("reach") > 0: for d in DIRS: if can_go(me.at + d): eat(wrap_x(me.at + d))
	for i in range(1, 1 + int(stat("ahead"))):
		if state != "play" or not can_go(me.at + me.dir * i): break
		eat(wrap_x(me.at + me.dir * i))
	if state != "play": return
	if gifts.has(me.at): take(me.at)
	if not treat.is_empty() and treat.at == me.at:
		add_score(1000 if stat("cake") else 200, center(me.at), "")
		Save.earn(1)
		Sound.play("sparkle")
		treat = {}
		event("cake")

func eat(c: Vector2i, counts := true) -> void:
	if not dots.has(c): return
	dots.erase(c)
	eaten += 1
	score += worth(10)
	if counts: event("eat")
	for id in hand:
		var q: Dictionary = Cards.cards()[id]
		if q.get("on", "") == "last" and dots.size() <= q.n and not used.has(id):
			used[id] = true
			todo.append({id = id, brings = q.brings, m = int(q.m)})
	if eaten % 2: Sound.play("chomp", 1.1 + 0.1 * (eaten % 4))
	puff(center(c), 2, Color("c98a45"))
	if eaten == left_over / 2:
		treat = {at = HOME, t = 14.0}
		Sound.play("ding")
	if dots.is_empty(): win()

## Jack brings the cookies that are close by.
func fetch() -> void:
	for y in range(-2, 3): for x in range(-2, 3):
		var c := wrap_x(me.at + Vector2i(x, y))
		if c.y >= 0 and c.y < H and absi(x) + absi(y) < 4 and dots.has(c):
			eat(c)
			if state != "play": return

func take(c: Vector2i) -> void:
	var kind: String = gifts[c]
	gifts.erase(c)
	score += worth(50)
	Sound.play("sparkle")
	Sound.say(["mz_" + kind])
	puff(center(c), 14, Color(Cards.COLORS[kind]))
	if kind == "poison": potion(center(c))
	elif kind in ["bell", "rainbow"]: now(kind)
	else: give(kind, POWERS.get(kind, MORE.get(kind, 0.0)) * (1 + stat("long") + stat("long_" + kind)))
	event("power")
	event(kind)

func turn_round(f: Dictionary) -> void:
	f.at = wrap_x(f.at + f.dir)
	f.dir = -f.dir
	f.f = 1 - f.f

func walk_foe(f: Dictionary, d: float) -> void:
	f.ice = maxf(0, f.ice - d)
	if f.ice <= 0:
		if f.rest > 0: f.rest -= d
		else:
			f.cool -= d
			f.rush -= d
			if f.way == "dash" and f.cool <= 0 and not on.has("star"):
				f.cool = 6.5
				f.rush = 1.2
			f.f += fast(f) * d * (0.55 if f.dir.length_squared() > 1 else 1.0)
			if f.dir == Vector2i.ZERO or f.f >= 1:
				if f.dir != Vector2i.ZERO: f.at = wrap_x(f.at + f.dir)
				f.f = fmod(f.f, 1.0) if f.dir != Vector2i.ZERO else 0.0
				if f.sent and f.at == HOME:
					f.sent = false
					f.rest = 1.6 + stat("stay")
					f.dir = Vector2i.ZERO
				else: f.dir = choose(f)
	if f.sent or f.ice > 0: return
	if on.has("ghost") and not on.has("star") and not on.has("zoom"): return
	if f.dir.length_squared() > 1 and f.f > 0.25 and f.f < 0.75: return       # high up in the air
	if spot(f).distance_to(spot(me)) < k * (0.72 if f.king > 0 else 0.62): meet(f)

func choose(f: Dictionary) -> Vector2i:
	var ways: Array = DIRS.filter(func(d): return can_go(f.at + d))
	if stat("key") > 0 and not f.sent: ways = ways.filter(func(d): return f.at.x + d.x >= 0 and f.at.x + d.x < W)
	if ways.size() > 1: ways.erase(-f.dir)
	if ways.is_empty(): return Vector2i.ZERO
	var map: PackedInt32Array = home_dist if f.sent else dist
	var near := func(a, b): return map[idx(wrap_x(f.at + a))] < map[idx(wrap_x(f.at + b))]
	if f.sent:
		ways.sort_custom(near)
		return ways[0]
	if on.has("star") or on.has("scare"):
		ways.sort_custom(near)
		return ways[-1]
	if on.has("ghost"): return ways[rng.randi() % ways.size()]
	# Over a bush, when that is a good way to come closer
	if f.way == "hop" and f.cool <= 0:
		for d in DIRS:
			var c: Vector2i = f.at + d * 2
			if c.x > 0 and c.x < W - 1 and c.y > 0 and c.y < H - 1 and not can_go(f.at + d) and can_go(c) and dist[idx(c)] + 3 < dist[idx(f.at)]:
				f.cool = 5.0
				return d * 2
	var smart := minf(0.85, 0.48 + level * 0.035) if hard else minf(0.7, 0.4 + level * 0.03)
	smart *= 1 - minf(0.7, stat("silly"))
	var far: int = dist[idx(f.at)]
	match f.kind % 4:
		1: smart *= 0.75                       # goes where the player will be
		2: smart = smart if far < 7 else 0.15   # looks around, and chases from close by
		3: smart = smart if far > 6 else 0.3    # shy up close
	if rng.randf() > smart: return ways[rng.randi() % ways.size()]
	if f.kind % 4 == 1:
		var goal: Vector2i = me.at + me.dir * 4
		ways.sort_custom(func(a, b): return Vector2(f.at + a).distance_to(goal) < Vector2(f.at + b).distance_to(goal))
	else: ways.sort_custom(near)
	return ways[0]

## A king needs three bonks.
func hit_king(f: Dictionary) -> void:
	f.king = maxi(0, f.king - 1 - int(stat("king")))
	Sound.play("bong", 1.3 - f.king * 0.15)
	if f.king > 0:
		send(f)
		words.append({p = spot(f) - Vector2(0, k), s = "%d more!" % f.king, t = 0.0})
		return
	f.gone = true
	crowned = true
	if hard: hearts = mini(hearts + 1, most_hearts())
	puff(spot(f), 30, Color("e9b23b"))
	add_score(2000, spot(f), "")
	Save.earn(3)
	Sound.say(["mz_king_done"])

func meet(f: Dictionary) -> void:
	if state != "play": return       # two at once are still one bump
	if on.has("star") or on.has("zoom"):
		chain += 1
		f.b.bonk(1.3, signf(spot(me).x - spot(f).x), false)
		Sound.play("boing", 0.8 + minf(chain, 8) * 0.12)
		if f.king > 0: hit_king(f)
		else: f.sent = true
		add_score(100 * int(pow(2, mini(chain, 5))) * (2 if stat("bonk") else 1), spot(f), "")
		bonked += 1
		if bonked <= 8: Save.earn(1)
		event("bonk")
		return
	if on.has("bubble"):
		on.bubble -= 1.0
		if on.bubble < 1: on.erase("bubble")
		f.sent = true
		event("saved")
		Sound.play("pop")
		puff(spot(me), 18, Color("bfe3ee"))
		words.append({p = spot(me) - Vector2(0, k), s = "Pop!", t = 0.0})
		return
	state = "caught"
	wait = 1.5
	Sound.play("dizzy")
	bumps += 1
	if hard: hearts -= 1
	keep_best()
	if not hard or hearts > 0: Sound.say(["mz_oops"])

func after_caught() -> void:
	if hard and hearts <= 0:
		state = "over"
		Sound.play("whoosh", 0.7)
		Sound.say(["mz_best" if record else "mz_over"])
		forget()
		build()
		return
	put_all()
	state = "play"
	event("caught")

## Somebody who comes along. Ducks and rabbits look for cookies, monkeys for presents, and the others stay close.
func walk_pal(p: Dictionary, d: float) -> void:
	p.cool -= d
	p.f += PALS[p.kind] * d
	if p.dir == Vector2i.ZERO or p.f >= 1:
		p.at = wrap_x(p.at + p.dir)
		p.f = 0.0
		if p.kind in ["duck", "rabbit"]: fly(p.at)
		elif p.kind == "monkey" and gifts.has(p.at): take(p.at)
		if state != "play": return
		p.dir = pal_way(p)
		if p.dir.x != 0: p.look = signf(p.dir.x)
	if p.kind in ["turtle", "penguin"] and p.cool <= 0:
		for f in foes: if not f.gone and not f.sent and f.ice <= 0 and spot(f).distance_to(spot(p)) < k:
			if p.kind == "penguin":
				f.ice = 4.0
				p.cool = 8.0
			else:
				send(f)
				p.cool = 14.0
			Sound.play("squeak")
			return

func pal_way(p: Dictionary) -> Vector2i:
	var map := steps_from(p.at)
	var goal: Vector2i = me.at
	var far := 999
	if p.kind in ["duck", "rabbit"]:
		for c in dots: if map[idx(c)] < far:
			far = map[idx(c)]
			goal = c
	elif p.kind == "monkey":
		for c in gifts: if map[idx(c)] < far:
			far = map[idx(c)]
			goal = c
	if goal == p.at or (goal == me.at and map[idx(goal)] < 2): return Vector2i.ZERO
	var back := steps_from(goal)
	for d in DIRS: if can_go(p.at + d) and back[idx(wrap_x(p.at + d))] < back[idx(p.at)]: return d
	return Vector2i.ZERO

func win() -> void:
	state = "crown" if level == LAST else "win"
	todo.clear()
	Save.earn(3 if level != LAST else 20)
	score += worth(500 if level != LAST else 10000)
	for id in hand:
		var c: Dictionary = Cards.cards()[id]
		if c.get("on", "") != "win": continue
		count[id] = count.get(id, 0) + 1
		if count[id] >= c.n:
			count[id] = 0
			if c.brings == "pts": score += worth(int(c.m))
			else: do_it(c.brings, int(c.m))
	# Every second maze gives a heart back
	if hard and level % 2 == 0: hearts = maxi(hearts, mini(hearts + 1, most_hearts()))
	if state == "crown": Save.cfg.set_value("maze", "crowns", Save.cfg.get_value("maze", "crowns", 0) + 1)
	keep_best()
	Sound.play("win")
	Sound.say(["mz_crown" if state == "crown" else "mz_win"])
	for i in 50: bits.append({p = Vector2(rng.randf() * size.x, size.y * 0.55), v = Vector2(rng.randf_range(-200, 200), rng.randf_range(-560, -220)), t = 0.0, r = rng.randf_range(5, 10), c = Color(["c4472d", "e9b23b", "4e7f4b", "2f5d8a", "b0476a"][i % 5])})
	build.call_deferred()

func worth(n: int) -> int: return int(n * (1 + stat("rich")) * (2 if on.has("coin") else 1))

func add_score(n: int, p: Vector2, s: String) -> void:
	n = worth(n)
	score += n
	words.append({p = p - Vector2(0, k * 0.7), s = s if s != "" else str(n), t = 0.0})

func keep_best() -> void:
	if score <= best(): return
	record = best() > 0
	Save.cfg.set_value("maze", "best_hard" if hard else "best", score)
	Save.cfg.set_value("maze", "level", maxi(level, Save.cfg.get_value("maze", "level", 0)))
	Save.write()

func _exit_tree() -> void: keep_best()

func puff(p: Vector2, n: int, c: Color) -> void:
	if Art.calm(): return
	for i in n: bits.append({p = p, v = Vector2.from_angle(TAU * i / n + rng.randf()) * rng.randf_range(60, 200) - Vector2(0, 60), t = 0.3, r = rng.randf_range(3, 7), c = c.lightened(rng.randf() * 0.3)})

# ---------------------------------------------------------------- hands
func turn(d: Vector2) -> void:
	if state != "play" or d.length() < 1: return
	steered = true
	want = Vector2i(int(signf(d.x)), 0) if absf(d.x) > absf(d.y) else Vector2i(0, int(signf(d.y)))

## Sliding a finger in any direction runs there. A short tap runs toward the place that was tapped.
func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			press = e.position
			slid = false
		else:
			if press.x >= 0 and not slid: turn(e.position - spot(me))
			press = Vector2(-1, -1)
	elif e is InputEventMouseMotion and press.x >= 0 and e.position.distance_to(press) > 30:
		turn(e.position - press)
		press = e.position
		slid = true

func key_way() -> void:
	if not Fam.PC: return
	var x := float(Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A))
	var y := float(Input.is_key_pressed(KEY_DOWN) or Input.is_key_pressed(KEY_S)) - float(Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_W))
	# With two keys down, the one that was not going yet wins, so corners are easy
	if x != 0 and y != 0:
		if me.dir.x != 0: x = 0
		else: y = 0
	if x != 0 or y != 0: turn(Vector2(x, y))

func _unhandled_key_input(e: InputEvent) -> void:
	if not e.pressed or e.is_echo(): return
	var way: Vector2 = {KEY_LEFT: Vector2.LEFT, KEY_A: Vector2.LEFT, KEY_RIGHT: Vector2.RIGHT, KEY_D: Vector2.RIGHT, KEY_UP: Vector2.UP, KEY_W: Vector2.UP, KEY_DOWN: Vector2.DOWN, KEY_S: Vector2.DOWN}.get(e.keycode, Vector2.ZERO)
	if page != "": return
	if way != Vector2.ZERO and state == "pick": choose_card(table[posmod(table.find(chosen) + (1 if way.x + way.y > 0 else -1), table.size())] if chosen != "" else table[0])
	elif way != Vector2.ZERO: turn(way)
	elif e.keycode in [KEY_SPACE, KEY_ENTER]:
		match state:
			"ready": start(false)
			"win", "crown": next_maze()
			"pick":
				if chosen == "": choose_card(table[0])
				else: take_card()
			"over": start(hard)
			_: return
	else: return
	get_viewport().set_input_as_handled()

# ---------------------------------------------------------------- drawing
func center(c: Vector2i) -> Vector2: return o + (Vector2(c) + Vector2(0.5, 0.5)) * k
func spot(a: Dictionary) -> Vector2: return center(a.at) + Vector2(a.dir) * a.f * k

func paint_walls() -> void:
	var l := land()
	Art.scenery(walls, size, 300, {farm = "farm"}.get(l[0], l[0]), size.y - 40)
	walls.draw_rect(Rect2(Vector2.ZERO, size), Color(Color(l[1]).darkened(0.25), 0.55))
	Art.panel(walls, Rect2(o - Vector2(6, 6), Vector2(W, H) * k + Vector2(12, 12)), Color(l[1]))
	# Bushes, all along the walls. First the shadows, so that they never fall on another bush
	var list: Array = []
	for y in H: for x in W:
		var c := Vector2i(x, y)
		if open[idx(c)]: continue
		list.append(center(c))
		for d in [Vector2i.RIGHT, Vector2i.DOWN]:
			var n: Vector2i = c + d
			if n.x < W and n.y < H and not open[idx(n)]: list.append(center(c) + Vector2(d) * k * 0.5)
	for p in list: walls.draw_colored_polygon(Art.snipped(p + Vector2(3, 7), k * 0.37, 11), Color(0.1, 0.08, 0.15, 0.25))
	for p in list: walls.draw_colored_polygon(Art.snipped(p, k * 0.37, 11), Color(l[2]))
	for i in list.size(): walls.draw_colored_polygon(Art.snipped(list[i] - Vector2(k * 0.05, k * 0.08), k * 0.25, 9), Color(l[3]).lightened(0.05 * (i % 3)))
	if l[0] in ["meadow", "candy"]:
		for i in range(0, list.size(), 7): walls.draw_colored_polygon(Art.snipped(list[i] + Vector2(k * 0.08, -k * 0.06), k * 0.075, 6), Color(["f3e2bd", "e9b23b", "e07a8f"][i % 3]))

func _draw() -> void:
	if state == "pick" or page != "":
		cards_back()
		return
	var crumb := Color("a8642e") if land()[0] != "space" else Color("f3e2bd")
	for c in dots:
		var p := center(c)
		draw_circle(p + Vector2(1, 2), k * 0.155, Color(0.1, 0.08, 0.15, 0.25))
		draw_circle(p, k * 0.155, crumb)
		draw_circle(p - Vector2(k, k) * 0.03, k * 0.035, crumb.darkened(0.45) if land()[0] != "space" else Color("c98a45"))
	for q in flying: Fam.fit(self, Art.pic("e_cookie"), q.p.lerp(spot(me), q.t * q.t) - Vector2(0, sin(q.t * PI) * k), Vector2(k, k) * 0.5)
	for c in gifts: Cards.power(self, gifts[c], center(c) + Vector2(0, 0.0 if Art.calm() else sin(t * 3 + c.x) * 3), k * 0.5)
	if not treat.is_empty() and (treat.t > 3 or fmod(t, 0.4) < 0.25): Fam.fit(self, Art.pic("e_cupcake"), center(treat.at), Vector2(k, k) * 0.95)
	for f in foes: if not f.gone: draw_foe(f)
	for p in pals:
		var at: Vector2 = spot(p) + Vector2(0, k * 0.4)
		Art.shadow(self, at, k * 0.8)
		var hop := 0.0 if p.dir == Vector2i.ZERO or Art.calm() else absf(sin(t * 12)) * 5
		Fam.fit(self, Art.pic("e_" + p.kind), at - Vector2(0, k * 0.42 + hop), Vector2(k, k) * 0.86, Color.WHITE if p.cool <= 0 else Color(1, 1, 1, 0.6))
	if state != "over": hero()
	for s in shots: Cards.power(self, "poison", s.p, 18, false)
	for b in bits: draw_colored_polygon(Art.snipped(b.p, b.r * (1.3 - b.t), 7), b.get("c", Art.CREAM))
	for w in words: Art.text(self, w.s, w.p - Vector2(0, w.t * 40), 34, Art.INK, 12)
	# A card that just worked jumps up over the player
	for i in shown.size():
		var q: Dictionary = shown[i]
		var at := spot(me) - Vector2(-(i - (shown.size() - 1) / 2.0) * 58, k * 1.1 + 34 + minf(q.t, 0.2) * 100)
		var z := 54.0 * (1 + 0.3 * maxf(0, 1 - q.t * 5)) * clampf((1.5 - q.t) * 5, 0, 1)
		at = at.clamp(Vector2(40, 130), size - Vector2(40, 40))
		draw_rect(Rect2(at - Vector2(z, z) / 2 + Vector2(2, 4), Vector2(z, z)), Color(0.1, 0.08, 0.12, 0.3))
		draw_rect(Rect2(at - Vector2(z, z) / 2, Vector2(z, z)), Color(Cards.RANKS[int(Cards.cards()[q.id].rank)][1]))
		Fam.fit(self, Art.pic(Cards.cards()[q.id].icon), at, Vector2(z, z) * 0.84)
	hud()
	match state:
		"ready": card("Munch Maze", ("Best: %s" % commas(best(false)) if best(false) else "Eat every cookie!") + ("     Hard: %s" % commas(best(true)) if best(true) else ""))
		"win": card("Maze %d is done!" % level, "%s points" % commas(score) + ("     The king is next!" if king_maze(level + 1) else ""))
		"crown": card("You munched them all!", "%s points" % commas(score))
		"over": card("New best score!" if record else "Great munching!", "%s points" % commas(score))
	if state == "play" and not steered and t > 0.6:
		var p := spot(me)
		if Fam.PC: Keys.arrows(self, p - Vector2(0, k * 2.4), 44, [Vector2.LEFT, Vector2.UP, Vector2.RIGHT][int(t * 1.6) % 3], false)
		else:
			var f := fmod(t, 1.4) / 1.4
			Fam.fit(self, Art.pic("e_hand"), p + Vector2(lerpf(-10, 150, smoothstep(0.1, 0.8, f)), 30), Vector2(84, 84))

## The table that the cards lie on.
func cards_back() -> void:
	Art.scenery(self, size, 300, {farm = "farm"}.get(land()[0], land()[0]), size.y - 40)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.16, 0.12, 0.22, 0.55))
	if page == "":
		Art.cut_title(self, "Pick a card!", Vector2(size.x / 2, 62), 60, t)
		Art.panel(self, Rect2(size.x - 250, 24, 224, 66), Art.CREAM)
		if king_maze():
			Cards.king(self, Vector2(size.x - 218, 58), 58)
			Art.text(self, "Maze %d" % level, Vector2(size.x - 116, 57), 32, Color("c4472d"))
		else: Art.text(self, "Maze %d of %d" % [level, LAST] if level <= LAST else "Maze %d" % level, Vector2(size.x - 138, 57), 30, Art.INK)
		return
	Art.cut_title(self, "My cards", Vector2(size.x / 2, 62), 60, t)
	if page == "book":
		Art.panel(self, Rect2(size.x - 220, 24, 194, 66), Art.CREAM)
		Art.text(self, "%d of %d" % [Cards.found().size(), Cards.cards().size()], Vector2(size.x - 123, 57), 32, Art.INK)
	var r := Rect2(size.x - 410, 122, 372, size.y - 160)
	if chosen != "":
		Art.panel(self, r, Art.CREAM)
		draw_set_transform(r.position)
		Cards.face(self, chosen, r.size.x, r.size.y, 0)
		draw_set_transform(Vector2.ZERO)

func card(a: String, b: String) -> void:
	var c := size / 2
	var wide := maxf(660, Art.font.get_string_size(a, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x + 90)
	Art.panel(self, Rect2(c + Vector2(-wide / 2, -200), Vector2(wide, 250 if not state in ["ready", "crown"] else 190 if state == "ready" else 300)), Art.CREAM)
	Art.text(self, a, c - Vector2(0, 130), 64, Art.INK)
	Art.text(self, b, c - Vector2(0, 50), 36, Color("c4472d"))
	if state == "crown":
		# The cards that did it
		var n := mini(hand.size(), 13)
		for i in n: Fam.fit(self, Art.pic(Cards.cards()[hand[i]].icon), c + Vector2((i - (n - 1) / 2.0) * minf(64, 700.0 / n), 32), Vector2(52, 52))
		for i in 2: Fam.fit(self, Art.pic("sticker_trophy"), c + Vector2((i * 2 - 1) * (wide / 2 + 20), -120), Vector2(150, 150))

func draw_foe(f: Dictionary) -> void:
	var p := spot(f) + Vector2(0, k * 0.42)
	var tall := k * (1.3 if f.king == 0 else 1.75)
	if f.dir.length_squared() > 1: p.y -= sin(clampf(f.f, 0, 1) * PI) * k * 0.9
	if f.rush > 0 and not f.sent and not Art.calm(): for i in 3: draw_line(p + Vector2(-f.dir.x * k * 0.5 - absf(f.dir.y) * (i - 1) * 12, -tall * (0.25 + i * 0.2)), p + Vector2(-f.dir.x * k * 1.1 - absf(f.dir.y) * (i - 1) * 12, -tall * (0.25 + i * 0.2) - f.dir.y * k * 0.5), Color(1, 1, 1, 0.75), 4, true)
	if f.sent:
		# On the way home: only small and dizzy
		f.b.dizzy = maxf(f.b.dizzy, 0.5)
		draw_set_transform(Vector2.ZERO)
		f.b.paint(self, p, 0.0, tall * 0.62)
		hat(f, p, tall * 0.62)
		return
	if on.has("star") and state == "play":
		var blink: bool = on.star < 2.0 and fmod(t, 0.3) < 0.15
		draw_arc(p - Vector2(0, tall * 0.45), tall * 0.62, 0, TAU, 26, Color("fffdf0") if blink else Color("e9b23b"), 5, true)
		f.b.dizzy = maxf(f.b.dizzy, 0.12)
	f.b.paint(self, p, 0.0, tall)
	hat(f, p, tall)
	if f.ice > 0:
		var a := 1.0 if f.ice > 1.2 or fmod(t, 0.3) < 0.2 else 0.5
		var r := Rect2(p - Vector2(tall * 0.52, tall * 1.02), Vector2(tall, tall) * 1.05)
		draw_rect(r, Color(0.72, 0.9, 1.0, 0.6 * a))
		draw_line(r.position + Vector2(8, 10), r.position + Vector2(8, r.size.y * 0.5), Color(1, 1, 1, 0.9 * a), 4, true)
		draw_line(r.position + Vector2(17, 9), r.position + Vector2(17, r.size.y * 0.32), Color(1, 1, 1, 0.9 * a), 4, true)
		for i in 4: draw_colored_polygon(Art.snipped(r.position + Vector2((i + 0.5) * r.size.x / 4, 1), r.size.x * 0.14, 8), Color(1, 1, 1, a))

## Kings wear a crown, hoppers have bunny ears and dashers a propeller. That is how everybody can tell.
func hat(f: Dictionary, p: Vector2, tall: float) -> void:
	var n: String = "hat_crown" if f.king > 0 else {dash = "hat_propeller", hop = "hat_ears"}.get(f.way, "")
	if n == "": return
	var box: Array = Beast.BODY[f.b.world]
	Fam.fit(self, Art.pic(n), Beast.at(Vector2((box[0] + box[2]) / 2.0, box[1] + 8), p, tall) - Vector2(0, tall * 0.08), Vector2(tall, tall) * (0.5 if f.king > 0 else 0.42))
	if f.king > 0: for i in f.king: Fam.fit(self, Art.pic("e_heart"), p + Vector2((i - (f.king - 1) / 2.0) * 20, 8), Vector2(19, 19))

func hero() -> void:
	var p := spot(me) + Vector2(0, k * 0.42)
	var tall := k * 1.06
	var go: bool = me.dir != Vector2i.ZERO and state == "play"
	Art.shadow(self, p, tall)
	if on.has("shoes") and go and not Art.calm(): for i in 3: draw_line(p - Vector2(me.dir) * k * 0.5 + Vector2(-abs(me.dir.y) * (i - 1) * 9, -tall * (0.2 + i * 0.25) * absi(me.dir.x)), p - Vector2(me.dir) * k * 1.0 + Vector2(-abs(me.dir.y) * (i - 1) * 9, -tall * (0.2 + i * 0.25) * absi(me.dir.x)), Color(1, 1, 1, 0.7), 4, true)
	var lean := 0.0 if Art.calm() else (sin(t * 16) * 0.1 if go else sin(t * 3) * 0.03)
	if state == "caught" and not Art.calm(): lean = (1.5 - wait) * 9
	var up := absf(sin(t * 16)) * 5 if go and not Art.calm() else 0.0
	if state == "win": up = absf(sin(t * 7)) * 16
	draw_set_transform_matrix(Transform2D(lean, p - Vector2(0, up + tall * 0.5)) * Transform2D(0, Vector2(0, tall * 0.5)))
	Art.number(self, Save.face(), Vector2.ZERO, tall)
	draw_set_transform(Vector2.ZERO)
	var c := p - Vector2(0, tall * 0.55)
	if on.has("ghost"): draw_circle(c, tall * 0.7, Color(0.8, 0.75, 1, 0.45))
	if on.has("zoom"): Fam.fit(self, Art.pic("e_rocket"), p + Vector2(-me.look * k * 0.5, -tall * 0.1), Vector2(k, k) * 0.7)
	if on.has("bubble"):
		draw_circle(c, tall * 0.78, Color(0.75, 0.92, 1, 0.28))
		draw_arc(c, tall * 0.78, 0, TAU, 32, Color(1, 1, 1, 0.95), 4, true)
	if on.has("star"): for i in 3: Art.star(self, c + Vector2.from_angle(t * 4 + i * TAU / 3) * tall * 0.8, 9)
	if on.has("jack"): Fam.fit(self, Art.pic("e_jack"), p - Vector2(me.look * k * 0.62, k * 0.2), Vector2(k, k) * 0.6)

func hud() -> void:
	var c := size.x / 2
	if state == "ready": return
	Art.panel(self, Rect2(c - 150, 18, 300, 78), Art.CREAM)
	Art.text(self, commas(score), Vector2(c, 48), 44, Art.INK)
	Art.text(self, ("Best " + commas(maxi(best(), score))) if best() > 0 else "points", Vector2(c, 80), 21, Color("c4472d"))
	Art.panel(self, Rect2(120, 26, 170, 62), Art.CREAM)
	Art.text(self, "Maze %d" % level, Vector2(205, 46 if level <= LAST else 57), 30, Art.INK)
	if level <= LAST: for i in LAST: draw_circle(Vector2(139 + i * 12, 74), 4.0 if not king_maze(i + 1) else 6.0, Color("4e7f4b") if i < level - 1 else Color("c4472d") if i == level - 1 else Color("cbbd9d"), true, -1, true)
	if hard:
		if most_hearts() > 3 or hearts > 3:
			Fam.fit(self, Art.pic("e_heart"), Vector2(432, 57), Vector2(38, 38))
			Art.text(self, str(hearts), Vector2(465, 57), 30, Art.INK, 16)
		else: for i in 3: Fam.fit(self, Art.pic("e_heart"), Vector2(428 + i * 27, 57), Vector2(32, 32), Color.WHITE if i < hearts else Color(0.1, 0.1, 0.2, 0.4))
	# The powers that are working, and the time they have left
	var x := size.x - 60
	for q in on:
		if not Cards.COLORS.has(q) or x < c + 190: continue
		Cards.power(self, q, Vector2(x, 56), 30)
		if q == "bubble":
			if on.bubble > 1: Art.text(self, str(int(on.bubble)), Vector2(x, 56), 34, Color("2f5d8a"))
		else: draw_arc(Vector2(x, 56), 36, -PI / 2, -PI / 2 + TAU * clampf(on[q] / top.get(q, 1.0), 0, 1), 30, Color("c4472d"), 7, true)
		x -= 84

func commas(n: int) -> String: return preload("res://scripts/Bounce.gd").commas(n)
