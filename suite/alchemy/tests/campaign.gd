extends "res://alchemy/tests/monkey.gd"
## One finger plays a whole name through the real pages: nine nights, two anchors, the binding, and on to the next name.
func tap(p: Vector2, hold := 2) -> void:
	press(p, true)
	await wait(hold)
	press(p, false)
	await wait(3)
func find(w: String) -> Button:
	for b in m.page.find_children("*", "Button", true, false):
		if not b.is_queued_for_deletion() and (b.get("words") == w or b.get_meta("id", "") == w): return b
	return null
func hit(w: String) -> bool:
	var b := find(w)
	if b == null:
		bad += 1
		print("NO KEY ", w, " on ", m.where, " night ", m.sim.day)
		return false
	await tap(b.get_global_rect().get_center())
	await wait(4)
	return true
func check(ok: bool, what: String) -> void:
	if not ok:
		bad += 1
		print("FAIL ", what)
func go() -> void:
	RenderingServer.render_loop_enabled = false
	rng.seed = 5
	await open()
	m.set_up.voice = false
	await tap(m.page.get_children().filter(func(b): return b.get("picked"))[0].get_global_rect().get_center())
	await wait(5)
	for w in ["Next", "Next", "Start!"]: await hit(w)
	var anchors := 0
	var picked := 0
	var safety := 0
	while m.sim.bound_essences.is_empty() and safety < 1500:
		safety += 1
		match m.where:
			"night":
				if m.page.mode == "anchor":
					anchors += 1
					check(m.page.items.size() > 0, "anchors to pick from")
					await hit("Keep it forever")
				elif not m.page.pop.is_empty(): await tap(m.size / 2, 3)
				elif m.sim.actions > 0:
					var s = m.sim
					var ready: Dictionary = m.page.Prep.ready_experiment(s)
					if not ready.is_empty():
						await hit("mix")
						for k in ready.ingredients: await hit(k)
						await hit("Mix!")
					elif s.day in [2, 4] and s.actions == 2:
						await hit("read" if s.day == 2 else "turret")
						await hit("Keep it!")
					elif s.day in [3, 5, 7] and s.actions == 2:
						await hit("gather")
						await hit("Take it!")
					else:
						await hit("brew")
						await hit("Brew %d" % s.brew_output())
					await wait(20)
				else:
					if m.sim.hp < 75 and m.sim.gold >= 25 and m.sim.purchases.count("repair") < 2 and m.sim.day > 1:
						await hit("shop")
						await tap(find("repair").get_global_rect().get_center())
						await hit("Buy it")
						m.step_back()
						await wait(4)
						continue
					if m.sim.day == 4 and m.sim.night_contract == "":
						await hit("deal")
						await hit("It's a deal")
						await wait(20)
						continue
					await hit("door")
					await wait(5)
					check(m.where == "field", "the door goes to the tower")
			"field": await fight()
			"dawn":
				# Losing a night is part of the game. The robot tries again, like a child would
				if m.sim.phase == "defeat": print("lost night %d, once more" % m.sim.day)
				await hit("Next night" if m.sim.phase == "victory" else "Try this night again" if m.sim.gentle else "New run")
			"charm":
				picked += 1
				check(m.page.cards.size() in [3, 4], "charms to pick from")
				await tap(m.page.cards[rng.randi() % 3].get_global_rect().get_center())
				await hit("Keep it")
			"stone":
				check(m.sim.day == 9, "nine nights")
				await hit("Say the name!")
			_:
				print("lost on ", m.where)
				break
	check(anchors >= 1, "an anchor for every rival that was routed, %d" % anchors)
	check(m.sim.bound_essences == ["Fire"], "Fire is bound")
	check(m.sim.route != "Fire" and m.sim.day == 1, "a new name is ready: " + m.sim.route)
	check(m.where == "stone", "and the stone shows it")
	var book = JSON.parse_string(FileAccess.get_file_as_string((str(Engine.get_meta("alchemy_home", "user://")) + "grimoire.json")))
	check(book.bound_essences == ["Fire"] and book.furthest_night == 9, "the book knows, for the cabinet")
	await hit("Play this one")
	check(m.where == "night" or m.where == "tale", "and it starts")
	check(m.step_back() and m.where == "title", "back goes to the title")
	check(not m.step_back(), "and then out")
	check(picked == 8 or not m.set_up.get("easy", false), "a charm after every night (%d)" % picked)
	# Stardust becomes a stronger tower
	var dust: int = m.mine.dust
	check(dust >= 38, "a whole run brought stardust (%d)" % dust)
	await hit("tower")
	check(m.where == "tower", "the tower page")
	for id in ["wand", "wrist", "walls", "bolts", "shelf"]:
		await hit(id)
		await hit("buy")
	check(m.mine.have.size() == 5 and m.mine.dust == dust - 21, "five upgrades for 22 (%s)" % [m.mine])
	check(m.Keep.tower().have == m.mine.have, "and they are saved")
	check(m.sim.bonuses.get("spellDamage", 0) == 2, "the next run has them")
	for n in 6: for id in m.Boons.TOWER: m.build_up(id)
	m.go("title")
	await wait(5)
	# Two more names, and the Eclipse
	for id in ["Water", "Air"]: if not id in m.sim.bound_essences: m.sim.bound_essences.append(id)
	m.Keep.write_book(m.sim)
	m.sim.gold += 1
	m.sim.choices.append("open")
	m.keep()
	if m.where != "title": m.go("title")
	await wait(5)
	await hit("stone")
	await hit("eclipse")
	check(m.sim.finale and m.where == "charm", "the last night starts with charms")
	var tries := 0
	safety = 0
	while not m.mine.ended and safety < 400 and tries < 12:
		safety += 1
		match m.where:
			"charm":
				await tap(m.page.cards[rng.randi() % 3].get_global_rect().get_center())
				await hit("Keep it")
			"night":
				if not m.page.pop.is_empty(): await tap(m.size / 2, 3)
				elif m.sim.actions > 0:
					await hit("brew")
					await hit("Brew %d" % m.sim.brew_output())
					await wait(20)
				else: await hit("door")
			"field": await fight()
			"dawn":
				tries += 1
				if m.sim.phase == "defeat": await hit("Try again")
				else: break
			_: break
	check(m.mine.ended, "the Eclipse is beaten after %d tries" % tries)
	if m.where == "dawn":
		await hit("The end")
		check(m.where == "stone" and m.page.ending, "the ending")
		await hit("Play on")
		check(not m.sim.finale and m.sim.day == 1 and "open" in m.sim.choices, "and the run that waited is back")
	print("ECLIPSE: won at try %d" % tries)
	print("CAMPAIGN: %d problems, hearts at the end %d" % [bad, m.sim.hp])
	quit(bad)
func fight() -> void:
	var f = m.page
	var s = m.sim
	while m.where == "field" and is_instance_valid(f) and s.phase == "siege":
		if f.resting: await tap(f.find_children("*", "Button", true, false)[0].get_global_rect().get_center())
		await wait(rng.randi_range(8, 18))
		if m.where != "field" or s.phase != "siege": break
		if f.card:
			f.meet_over(true)
			continue
		if s.clock > 18 and s.deployments_left > 0 and s.turret.life <= 0:
			await tap(spot(f, "Turret"))
			await tap(f.px(s.PADS[1]))
			continue
		var foes: Array = s.enemies.filter(func(e): return e.hp > 0 and e.x > 222 and e.x < 925)
		if foes.is_empty(): continue
		if foes.size() > 3 and rng.randf() < 0.3:
			if rng.randf() < 0.5 and f.help_rest <= 0:
				await tap(spot(f, "bulb"))
				continue
			for q in f.slots: if s.POTIONS.has(q[1]) and rng.randf() < 0.4:
				await tap(q[0].get_center())
				await tap(f.px(Vector2(foes[foes.size() / 2].x - 20, 430)))
				break
			continue
		if s.burst >= 100 and foes.size() > 3:
			await tap(spot(f, "moon"))
			check(s.stats.get("bursts", 0) > 0, "a tap on the moon lets it go")
			continue
		foes.sort_custom(func(a, b): return a.x < b.x)
		for e in foes: if e.kind == "eclipse" and (e.tell >= 0 or foes[0].x > 400): foes[0] = e
		await tap(f.px(Vector2(foes[0].x, foes[0].y - 17)), 14)
	for i in 400:
		if m.where != "field": return
		await process_frame
	check(false, "the siege ends")
func spot(f, w: String) -> Vector2:
	for q in f.slots: if q[1] == w: return q[0].get_center()
	return Vector2(1, 400)
