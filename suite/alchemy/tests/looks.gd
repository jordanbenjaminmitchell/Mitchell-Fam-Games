extends SceneTree
## Opens every page in an interesting state and takes its picture. OUT=folder. Needs --fixed-fps, because drawing is off in between.
var m
var out := OS.get_environment("OUT")
func _initialize() -> void: go()
func wait(n: int) -> void: for i in n: await process_frame
func snap(n: String) -> void:
	RenderingServer.render_loop_enabled = true
	await wait(5)
	root.get_texture().get_image().save_png(out + "/" + n + ".png")
	RenderingServer.render_loop_enabled = false
func go() -> void:
	m = load("res://alchemy/main.tscn").instantiate()
	root.add_child(m)
	RenderingServer.render_loop_enabled = false
	await wait(3)
	m.set_up = {tale = true, met = m.words.foes.keys(), easy = false}
	m.mine = {dust = 34, have = {"wand": 2, "walls": 1, "shelf": 1}, ended = false}
	m.sim = m.new_sim()
	await wait(10)
	m.go("title")
	await wait(40)
	await snap("a_title")
	m.go("tower")
	await wait(40)
	await snap("b_tower")
	m.sim.charm_picks = 1
	m.go("charm")
	await wait(20)
	m.page.cards[1].pressed.emit()
	await wait(30)
	await snap("c_charm")
	var n := 0
	for d in [2, 5, 8]:
		var s = m.Keep.fresh(false, false, {"wand": 2})
		s.day = d
		s.charm_picks = 0
		for id in ["cat_whisker", "fire_bead", "round_lens", "popcorn", "bell"].slice(0, d): 
			s.charms.append(id)
			s.apply_effect(s.Boons.CHARMS[id].effect)
		s.stock.Acid = 3
		s.stock.Flood = 2
		s.choose_route("Fire")
		s._build_schedule()
		m.sim = s
		if d == 5:
			m.go("night")
			await wait(20)
			await snap("d_night")
		m.go("field")
		await play(900 if d == 2 else 1200)
		await snap("e_field%d" % d)
		n += 1
	var s = m.sim
	s.bound_essences = ["Fire", "Water", "Air"]
	s.phase = "planning"
	m.go("stone")
	await wait(20)
	await snap("f_stone")
	m.last_night()
	while m.sim.charm_picks > 0: m.sim.Boons.take(m.sim, m.sim.Boons.offer(m.sim)[0])
	m.go("night")
	await wait(20)
	await snap("g_last")
	m.go("field")
	await play(1, true)
	await snap("h_eclipse")
	m.sim.burst = 100.0
	m.page.moonburst()
	await wait(9)
	await snap("h_burst")
	m.sim.phase = "victory"
	m.sim.stats.best_combo = 14
	m.go("dawn")
	await wait(90)
	await snap("i_won")
	quit()
## Zaps the first foe, as a person would.
func play(frames: int, tell := false) -> void:
	for i in 4000:
		await process_frame
		var p = m.page
		if p.card: p.meet_over(true)
		if m.where != "field" or m.sim.phase != "siege": return
		var foes: Array = m.sim.enemies.filter(func(e): return e.hp > 0 and e.x < 920)
		if foes.size() and i % 14 == 0:
			foes.sort_custom(func(a, b): return a.x < b.x)
			p.use("Spell", Vector2(maxf(224, foes[0].x), clampf(foes[0].y - 17, 308, 460)))
		if tell:
			if m.sim.enemies.any(func(e): return e.kind == "eclipse" and e.tell > 0 and e.tell < 1.2): return
		elif i > frames and m.sim.combo >= 3 or i > frames + 500: return
