extends SceneTree
## Mana Lance, Void Needle and Chain Spark hit the foe that was tapped, wherever on its body the finger lands, and never cost mana for nothing.
## And a foe that was never met before shows a little slip while the night goes on.
var bad := 0
var done := 0
func _initialize() -> void: go()
func check(ok: bool, what: String) -> void:
	done += 1
	if not ok:
		bad += 1
		print("FAIL: ", what)
func wait(n: int) -> void: for i in n: await process_frame
func tap(f, p: Vector2) -> void:
	f.down(p, -1)
	await wait(1)
	f.up(p, -1)
	await wait(2)
func go() -> void:
	var m = load("res://alchemy/main.tscn").instantiate()
	root.add_child(m)
	await wait(5)
	m.set_up.tale = true
	m.set_up.met = m.words.foes.keys()
	m.go("field")
	await wait(10)
	var f = m.page
	var s = m.sim
	s.schedule.clear()
	for spell in ["Lance", "VoidNeedle", "Chain"]:
		if not spell in s.unlocked_spells: s.unlocked_spells.append(spell)
		f.make_slots()
		for kind in ["minion", "bruiser", "flyer", "runner"]:
			for part in [0.15, 0.5, 0.9]:
				s.enemies.clear()
				s.events.clear()
				s.mana = 100
				s.spell_cooldowns.clear()
				s.cast_cooldown = 0
				var e = s.spawn(kind, 600)
				e.base_speed = 0.0
				await wait(3)
				var hp: float = e.hp
				f.chosen = "Spell"
				f.press_slot(spell)
				check(f.chosen == spell, spell + " can be picked")
				# Somewhere on the picture of the foe, from the feet to the top of the head
				await tap(f, f.px(Vector2(e.x + 14, e.y)) - Vector2(0, f.TALL[kind] * f.k * part))
				check(e.hp < hp, "%s hits a %s tapped at %d%% of its height, %.0f and %.0f" % [spell, kind, part * 100, hp, e.hp])
				check(s.mana < 95, "and it costs mana")
				check(f.chosen == "Spell", "and the wand is back in hand")
	# Nobody there: nothing is spent
	s.enemies.clear()
	s.mana = 50
	s.max_mana()
	s.spell_cooldowns.clear()
	f.chosen = "Lance"
	var had: float = s.mana
	await tap(f, f.px(Vector2(600, 430)))
	check(s.mana >= had, "no foe, no mana spent")
	# Somebody new never stops the night
	f.chosen = "Spell"
	m.set_up.met = []
	f.wait_for_me = false
	s.spawn("bruiser", 800)
	await wait(5)
	check(f.tip_kind == "bruiser" and "bruiser" in m.set_up.met, "a slip for somebody new, %s" % f.tip_kind)
	var clock: float = s.clock + s.held
	var x: float = s.enemies[0].x
	await wait(60)
	check(s.enemies[0].x < x, "and it keeps walking")
	check(f.find_children("Meet", "", true, false).is_empty(), "nothing covers the field")
	await wait(400)
	check(f.tip_kind == "", "the slip goes away by itself")
	print("ALL PASSED, %d checks" % done if bad == 0 else "%d FAILED of %d" % [bad, done])
	quit(mini(bad, 100))
