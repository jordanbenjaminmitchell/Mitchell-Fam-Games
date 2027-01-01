extends RefCounted
## The little puzzles of Roll and Learn. Adding and taking away have a ladder each, and the word puzzles take turns.
const Kit := preload("res://rolly/Kit.gd")
const STDS := {add = [["K.OA.5"], ["K.OA.2"], ["1.OA.6"], ["1.OA.6"], ["1.NBT.4"], ["2.NBT.5"], ["2.NBT.5"], ["2.NBT.5"]], sub = [["K.OA.5"], ["K.OA.2"], ["1.OA.6"], ["1.OA.6"], ["2.NBT.5"], ["2.NBT.5"], ["2.NBT.5"], ["2.NBT.5"]]}
static var _all := {}

## Every sum that belongs on a step of the ladder.
static func legal(op: String, step: int) -> Array:
	var key := op + str(step)
	if _all.has(key): return _all[key]
	var out: Array = []
	for a in range(0, 101):
		for b in range(0, 91):
			var ones := a % 10 + b % 10
			var ok := false
			if op == "add":
				var c := a + b
				match step:
					1: ok = a < 10 and b < 10 and c >= 1 and c <= 5
					2: ok = a < 10 and b < 10 and c >= 6 and c <= 10
					3: ok = a < 10 and b < 10 and c >= 11
					4: ok = a >= 10 and a < 20 and b >= 1 and b < 10 and c <= 20
					5: ok = c <= 50 and (a >= 20 and a < 50 and b >= 1 and b < 10 and ones < 10 or a >= 10 and b >= 10 and a % 10 == 0 and b % 10 == 0)
					6: ok = a >= 10 and a < 40 and b >= 10 and b < 40 and c <= 59 and ones < 10
					7: ok = a >= 10 and a < 90 and b >= 10 and b < 90 and c >= 60 and c < 100 and ones < 10
					8: ok = a >= 10 and a < 100 and b >= 2 and c <= 100 and ones >= 10
			else:
				if b > a: continue
				var low := a % 10 < b % 10
				match step:
					1: ok = a >= 1 and a <= 5
					2: ok = a >= 6 and a <= 10 and b >= 1
					3: ok = a >= 11 and a <= 18 and b < 10 and a - b >= 2 and a - b < 10
					4: ok = a >= 10 and a <= 20 and b >= 1 and b < 10 and a - b >= 10
					5: ok = a >= 20 and a <= 49 and (b >= 1 and b < 10 and not low or b >= 10 and a % 10 == 0 and b % 10 == 0)
					6: ok = a >= 20 and a < 60 and b >= 10 and b < 40 and not low
					7: ok = a >= 60 and a < 100 and b >= 10 and not low
					8: ok = a >= 20 and a < 100 and b >= 2 and low
			if ok: out.append([a, b])
	_all[key] = out
	return out

static func answer(op: String, a: int, b: int) -> int: return a + b if op == "add" else a - b

## A wrong answer that somebody could really get.
static func foil(r: RandomNumberGenerator, op: String, a: int, b: int, step: int) -> int:
	var c := answer(op, a, b)
	var list: Array = [c + 1, c - 1]
	if step >= 5: list.append_array([c + 10, c - 10])
	# Forgot about the ten that was made or opened
	if step == 8: list.append_array([c - 10, c - 10] if op == "add" else [c + 10, c + 10])
	if step in [3] : list.append_array([c + 2, c - 2])
	if b == 0: list = [c + 1]
	list = list.filter(func(q): return q >= 0 and q <= 100 and q != c)
	return list[r.randi() % list.size()]

static func say_word(w: String) -> String:
	for k in ["wd_", "le_"]: if ResourceLoader.exists("res://voice/%s%s.mp3" % [k, w]): return k + w
	return "ui_" + w

## The next puzzle. about is math, words or both, ops is add, sub or both.
static func next(r: RandomNumberGenerator, about: String, ops: String, turn: int, c: ConfigFile) -> Dictionary:
	if about == "math" or about == "both" and turn % 2 == 0:
		var op = ops if ops != "both" else ["add", "sub"][(turn / (2 if about == "both" else 1)) % 2]
		return sum(r, op, clampi(c.get_value("rolly", "step_" + op, 1), 1, 8), c.get_value("rolly", "asked", []))
	return word(r, Kit.STRANDS[(turn / (2 if about == "both" else 1) + int(c.get_value("rolly", "strand", 0))) % 6], c.get_value("rolly", "asked", []))

static func sum(r: RandomNumberGenerator, op: String, step: int, last: Array) -> Dictionary:
	var all := legal(op, step)
	var q: Array = all[r.randi() % all.size()]
	for i in 30:
		var id := "%d%s%d" % [q[0], op, q[1]]
		var twin := "%d%s%d" % [q[1], op, q[0]]
		if not id in last and not (op == "add" and twin in last) and (q[1] != 0 or r.randf() < 0.2): break
		q = all[r.randi() % all.size()]
	var a: int = q[0]
	var b: int = q[1]
	var good := answer(op, a, b)
	var ask := "ask_%d_%s%d" % [a, "p" if op == "add" else "m", b]
	var lines: Array = [ask] if a <= 20 and b >= 1 and b <= 10 and ResourceLoader.exists("res://voice/%s.mp3" % ask) else ["wi_%d" % a, ("pl_%d" if op == "add" else "mi_%d") % b]
	return finish(r, {kind = op, step = step, a = a, b = b, id = "%d%s%d" % [a, op, b], text = "%d %s %d" % [a, "+" if op == "add" else "-", b], pic = "", lines = lines, good = {text = str(good), pic = "", lines = ["n_%d" % good]}, foil = num(foil(r, op, a, b, step)),
		after = [("rbp_%d" if op == "add" else "rbm_%d") % a] + (["w_%d" % b] if b > 0 else ["n_0"]) + ["now_%d" % good], secs = 18.0 if step < 5 else 16.0, std = STDS[op][step - 1]})
static func num(n: int) -> Dictionary: return {text = str(n), pic = "", lines = ["n_%d" % n]}
static func pic(w: String) -> Dictionary: return {text = w if w != "icecream" else "ice cream", pic = "e_" + w, lines = [say_word(w)]}

static func word(r: RandomNumberGenerator, strand: String, last: Array) -> Dictionary:
	var list: Array = Kit.WORDS.get(strand, Kit.ASKS.get(strand, []))
	var i := r.randi() % list.size()
	for k in 30:
		if not strand + str(i) in last: break
		i = r.randi() % list.size()
	var q := {kind = strand, step = 0, id = strand + str(i), pic = "", text = "", secs = 18.0, std = Kit.STD[strand]}
	if Kit.ASKS.has(strand):
		var it: Array = list[i]
		q.text = it[0]
		q.lines = ["rbq_%s_%d" % [strand, i]]
		q.good = pic(it[1])
		q.foil = pic(it[2])
		q.after = ["rb_yes1"] + q.good.lines
		return finish(r, q)
	var w: PackedStringArray = list[i].split(" ")
	q.good = pic(w[1])
	q.foil = pic(w[2])
	if strand == "blend":
		var two := w[0].split("+")
		q.text = "%s + %s" % [two[0], two[1]]
		q.lines = ["rb_blend", say_word(two[0]), say_word(two[1])]
		q.after = [say_word(two[0]), say_word(two[1]), q.good.lines[0]]
	else:
		q.text = w[0]
		q.pic = "e_" + w[0]
		q.lines = ["rb_" + strand, say_word(w[0])]
		q.after = [say_word(w[0]), q.good.lines[0]]
	return finish(r, q)

static func finish(r: RandomNumberGenerator, q: Dictionary) -> Dictionary:
	q.key = r.randi() % 2
	q.two = [q.good, q.foil] if q.key == 0 else [q.foil, q.good]
	return q

## Writes down a first try. Four right out of the last five go one step up, three misses out of five one step down.
static func note(c: ConfigFile, q: Dictionary, right: bool, helped: bool) -> void:
	var last: Array = c.get_value("rolly", "asked", []).duplicate()
	last.append(q.id)
	while last.size() > 8: last.pop_front()
	c.set_value("rolly", "asked", last)
	if q.step == 0 or helped: return
	var key: String = "tries_" + q.kind
	var h: Array = c.get_value("rolly", key, []).duplicate()
	h.append(int(right))
	if h.size() > 5: h.pop_front()
	var at: int = c.get_value("rolly", "step_" + q.kind, 1)
	var ok: int = h.reduce(func(s, v): return s + v, 0)
	if h.size() >= 4 and ok >= 4 and at < 8:
		at += 1
		h = []
	elif h.size() - ok >= 3 and at > 1:
		at -= 1
		h = []
	c.set_value("rolly", "step_" + q.kind, at)
	c.set_value("rolly", key, h)
