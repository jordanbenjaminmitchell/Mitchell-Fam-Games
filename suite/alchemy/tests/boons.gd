extends SceneTree
## Charms, the tower, combos, the Moonburst, Dark nights, the Eclipse, and that all of it is saved.
const Siege := preload("res://alchemy/engine/siege.gd")
const Boons := preload("res://alchemy/engine/boons.gd")
const Checkpoint := preload("res://alchemy/engine/run_checkpoint.gd")
var n := 0
var bad := 0
func ok(c: bool, m: String) -> void:
	n += 1
	if not c:
		bad += 1
		print("FAIL ", m)
func fight(s, secs: float, zap := true) -> void:
	for i in int(secs * 60):
		if s.phase != "siege": return
		s.tick(1.0 / 60)
		if zap and i % 20 == 0:
			var f: Array = s.enemies.filter(func(e): return e.hp > 0 and e.x < 925 and e.x > 222)
			f.sort_custom(func(a, b): return a.x < b.x)
			if f.size(): s.cast("Spell", Vector2(f[0].x, clampf(f[0].y - 17, 308, 460)))
func _initialize() -> void:
	var words: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://alchemy/data/words.json"))
	ok(Boons.CHARMS.size() == 36, "36 charms")
	ok(Boons.TOWER.size() == 18 and Boons.levels() == 49, "18 upgrades with 49 levels (%d)" % Boons.levels())
	for id in Boons.CHARMS:
		ok(words.charms.has(id), "words for " + id)
		ok(ResourceLoader.exists("res://alchemy/art/h_%s.png" % id), "a picture of " + id)
		ok(ResourceLoader.exists("res://alchemy/voice/h_%s.mp3" % id), "a voice for " + id)
		# Every charm must change something that can be measured
		var a := Siege.new(5)
		a.set_pace()
		a.charm_picks = 1
		a.charm_offer = [id]
		var was: Dictionary = a.bonuses.duplicate()
		ok(Boons.take(a, id) and a.charms == [id] and a.charm_picks == 0, "take " + id)
		ok(a.bonuses != was or a.actions > 2, id + " does something")
		ok(not Boons.take(a, id), id + " only once")
		a.hp = 30.0
		a.gold = 400
		a.start()
		fight(a, 30)
		ok(a.hp >= 0 and is_finite(a.hp) and is_finite(a.mana), id + " plays a night")
	for id in Boons.TOWER:
		ok(words.tower.has(id) and ResourceLoader.exists("res://alchemy/voice/w_%s.mp3" % id), "words and voice for " + id)
		var c: Array = Boons.TOWER[id].cost
		for i in c.size() - 1: ok(c[i] < c[i + 1], id + " gets dearer")
	for m in ["title", "night", "siege", "storm", "eclipse", "rival", "dawn", "lost", "stone", "ending"]: ok(ResourceLoader.exists("res://alchemy/sfx/music_%s.ogg" % m), "music " + m)
	# An offer stays the same until it is taken, and it is three different ones
	for i in 200:
		var s := Siege.new(1000 + i)
		s.day = 1 + i % 9
		s.charm_picks = 1
		if i % 2: s.bonuses.charmPick = 1
		var o: Array = Boons.offer(s).duplicate()
		ok(o.size() == (4 if i % 2 else 3) and o == Boons.offer(s) and range(o.size()).all(func(k): return o.count(o[k]) == 1), "offer %d" % i)
	var all := Siege.new(3)
	all.charm_picks = 40
	while all.charm_picks > 4: Boons.take(all, Boons.offer(all)[0])
	ok(all.charms.size() == 36 and Boons.offer(all).is_empty(), "a run can hold every charm")
	# The tower
	var full := {}
	for id in Boons.TOWER: full[id] = 99
	var t := Siege.new(9)
	Boons.build(t, full)
	ok(t.bonuses.spellDamage == 10 and t.actions == 3 and t.gold == 75 + 80 and t.stock.Fire == 6 and t.deployments_left == 2 and t.brew_output() == 5 and t.mana == t.max_mana(), "a finished tower")
	# Combos and the Moonburst
	var s := Siege.new(21)
	s.set_pace()
	s.start()
	s.clock = 1.0
	for i in 12: s.spawn("minion", 600 + i * 10)
	for e in s.enemies.duplicate(): s.damage(e, 999, "Spell", true)
	ok(s.combo == 12 and s.frenzy > 0 and s.stats.best_combo == 12, "a combo of twelve (%d)" % s.combo)
	ok(s.events.any(func(e): return e.type == "combo" and e.n == 5) and s.events.any(func(e): return e.type == "frenzy"), "it is cheered for")
	for i in 240: s.tick(1.0 / 60)
	ok(s.combo == 0, "and it runs out")
	ok(not Boons.fire_burst(s), "no Moonburst before it is full")
	s.burst = 100
	var b: Dictionary = s.spawn("bruiser", 500)
	var hp: float = b.hp
	ok(Boons.fire_burst(s) and b.hp < hp - 40 and b.stun > 1 and b.x > 500 and s.burst == 0, "Moonburst")
	var quiet := Siege.new(21)
	quiet.start()
	quiet.spawn("minion", 600)
	quiet.damage(quiet.enemies[-1], 999, "Spell", true)
	ok(quiet.combo == 0 and quiet.burst == 0, "without it the old rules are the same")
	# Last stand
	var l := Siege.new(4)
	l.set_pace()
	l.bonuses.lastStand = 1
	l.start()
	l.spawn("bruiser", 236)
	l.hp = 1.0
	l.hurt_tower(l.enemies[0], 50)
	l.tick(1.0 / 60)
	ok(l.phase == "siege" and l.hp >= 20, "the tower gets up")
	l.hurt_tower(l.enemies[0], 500)
	l.tick(1.0 / 60)
	ok(l.phase == "defeat", "but only once")
	# Levels
	var hearts := []
	for q in [[true, false], [false, false], [false, true]]:
		var x := Siege.new(8)
		x.gentle = q[0]
		x.dark = q[1]
		x.day = 7
		x.set_pace()
		hearts.append(x.spawn("minion").max_hp)
	ok(hearts[0] < hearts[1] and hearts[1] < hearts[2], "easy, full and dark nights get tougher %s" % [hearts])
	# The Eclipse
	ok(not Boons.ready(["Fire", "Water"]) and Boons.ready(["Fire", "Water", "Air"]), "three names call it")
	var z := Siege.new(77)
	z.bound_essences = ["Fire", "Moon", "Air"]
	Boons.build(z, full)
	Boons.last_night(z)
	ok(z.day == 10 and z.finale and z.charm_picks == 5 and "Moon" in z.active_essences, "the last night")
	while z.charm_picks > 0: Boons.take(z, Boons.offer(z)[0])
	z.set_pace()
	z.start()
	fight(z, 6)
	ok(Boons.boss_alive(z), "it is there")
	var boss: Dictionary = z.enemies.filter(func(e): return e.kind == "eclipse")[0]
	var told := false
	for i in 1500:
		z.hp = 100
		z.tick(1.0 / 60)
		if boss.tell > 0:
			told = true
			break
	ok(told, "it tells before the beam")
	z.hp = 100
	z.damage(boss, 70, "Spell", true)
	ok(boss.tell < 0 and z.stats.beams_stopped == 1, "enough hits stop the beam")
	for i in 3000:
		z.hp = 100
		z.tick(1.0 / 60)
	ok(z.phase == "siege" and z.clock < 30, "the sun stays away while it is there")
	# saved in the middle, and the same after
	ok(Checkpoint.write("user://t.dat", z, {}), "saved")
	var y = Checkpoint.read("user://t.dat").get("sim")
	ok(y != null and y.charms == z.charms and y.finale and Boons.boss_alive(y) and y.burst == z.burst, "and read again")
	var yb: Dictionary = y.enemies.filter(func(e): return e.kind == "eclipse")[0]
	y.damage(yb, 99999, "Spell", true)
	y.hp = 100
	y.tick(1.0 / 60)
	y.tick(1.0 / 60)
	ok(y.phase == "victory" and y.pending_binding == "" and not y.next_night(), "without it the sun comes up at once")
	ok(Boons.dust(y) > 30, "and there is a lot of stardust (%d)" % Boons.dust(y))
	# An old save, from before all this, still opens
	var old := Siege.new(5)
	var snap: Dictionary = Checkpoint.snapshot(old, {})
	for k in Checkpoint.NEWER: if k in ["charms", "charm_offer", "charm_picks", "lively", "combo", "combo_left", "frenzy", "burst", "stood", "finale", "schedule_extra", "hold_clock", "dark"]: snap.fields.erase(k)
	ok(not Checkpoint.restore(snap).is_empty(), "an older run still opens")
	print("BOONS: %d checks, %d failures" % [n, bad])
	quit(1 if bad else 0)
