extends SceneTree
## A robot that plays like a person with the prediction lines on: it tries several shots, sees exactly what each would do,
## and takes a good one. SEE is how many it looks at; SLIP is how often it takes the second best or worse.
## godot --headless --script res://pocket/tests/planner.gd -- runs see slip level research seed0
var rng := RandomNumberGenerator.new()
var see := 24
var slip := 0.15
var level := 0
var lab := 0
var bought := {}

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var runs := int(a[0]) if a.size() > 0 else 4
	see = int(a[1]) if a.size() > 1 else 24
	slip = float(a[2]) if a.size() > 2 else 0.15
	level = int(a[3]) if a.size() > 3 else 0
	lab = int(a[4]) if a.size() > 4 else 0
	var s0 := int(a[5]) if a.size() > 5 else 1
	var ends := []
	var wins := 0
	var shots := []
	for r in runs:
		var q := play(s0 + r)
		ends.append(q[0])
		shots.append(q[2])
		wins += int(q[1])
		if OS.get_environment("LOUD") != "": print(q[3])
	ends.sort()
	print("PLANNER see=%d slip=%.2f level=%d lab=%d: %d of %d runs won. Tables cleared: %s. Shots per run: %s" % [see, slip, level, lab, wins, runs, ends, shots])
	quit()

func play(s: int) -> Array:
	rng.seed = s * 7919
	var run := RunState.new()
	if run.has_method("use_research") and lab > 0: run.use_research(fake_lab(lab))
	run.start(s, "maple", level)
	if run.starter_picks.size(): run.pick_starter(run.starter_picks[0])
	var total := 0
	var line := "run %d:" % s
	while true:
		run.begin_table()
		var ok := table(run)
		total += run.shots_taken
		line += " T%d[%s %d/%d sh%d ch%d]" % [run.table_index + 1, run.current().id, run.score, run.target(), run.shots_taken, run.chalk]
		if not ok: return [run.table_index, false, total, line + " perks=" + str(run.perks)]
		run.payout()
		if run.table_index >= run.plan.size() - 1: return [run.plan.size(), true, total, line + " WIN perks=" + str(run.perks)]
		shop(run)
		run.advance_table()
	return []

func fake_lab(points: int) -> Dictionary:
	var out := {}
	var R = load("res://pocket/src/game/research.gd")
	var left := points
	for pass_no in 6:
		for id in R.ALL:
			var lv := int(out.get(id, 0))
			if lv < R.ALL[id].cost.size() and left >= R.ALL[id].cost[lv] and R.open_for(id, out):
				left -= R.ALL[id].cost[lv]
				out[id] = lv + 1
	return out

func shop(run: RunState) -> void:
	run.roll_shop()
	run.choose_next(rng.randi() % maxi(1, run.next_choices().size()))
	while run.chalk < 5 and run.money >= run.chalk_price(): run.buy_chalk()
	for loop in 4:
		var best := -1
		for i in run.shop.size():
			var it: Dictionary = run.shop[i]
			if it.type != "perk" or it.sold or run.money < it.cost: continue
			if not Catalog.PERKS[it.id].has("fx") and rng.randf() < 0.6: continue
			if best < 0 or int(Catalog.PERKS[it.id].r) > int(Catalog.PERKS[run.shop[best].id].r): best = i
		if best >= 0 and run.perks.size() < run.perk_slots():
			run.buy(best)
			continue
		if run.perks.size() < run.perk_slots() and run.money >= run.reroll_cost + 6: run.reroll()
		else: break
	for i in run.shop.size():
		var it: Dictionary = run.shop[i]
		if it.type == "imbue" and not it.sold and run.money >= it.cost + 3:
			if it.has("ball"): run.buy(i)
			else:
				var free: Array = run.imbue_targets()
				if free.size(): run.buy_imbue(i, free[free.size() - 1])
	while run.chalk < 9 and run.money >= run.chalk_price() + 2: run.buy_chalk()

func table(run: RunState) -> bool:
	while true:
		var sim := PoolSim.new(run.build_layout())
		sim.add_ball(0, Rack.HEAD)
		var r := RandomNumberGenerator.new()
		r.seed = run.rack_seed()
		Rack.build(sim, r, run.ball_set)
		run.apply_physics(sim)
		var is_break := true
		while true:
			var ci := sim.index_of(0)
			if sim.alive[ci] == 0:
				sim.alive[ci] = 1
				sim.pos[ci] = AutoPlayer.place_spot(sim, run, rng, false)
				sim.vel[ci] = Vector2.ZERO
			var pick := think(sim, run, is_break)
			sim.strike(pick.dir, AutoPlayer.speed(pick.power), 0.0, 0.0)
			sim.events.clear()
			sim.settle()
			var ctx := run.shot_ctx(pick.power, sim, is_break)
			ctx["events"] = sim.events
			ctx["cue_end"] = sim.pos[ci]
			var res: Dictionary = Scorer.score(ctx)
			var ev: Array = sim.events.duplicate()
			var out := run.apply_shot(res, is_break, sim.object_balls_left(), sim.alive[ci] == 1)
			is_break = false
			if out.cleared: return true
			if out.over or run.shots_taken > 120: return false
			if out.rack_cleared: break
			run.board_turn(sim, ev)
			if out.get("layout_changed", false): sim.layout = run.build_layout()
			run.apply_physics(sim)
			sim.events.clear()
	return false

func think(sim: PoolSim, run: RunState, is_break: bool) -> Dictionary:
	var ci := sim.index_of(0)
	var tries: Array = []
	if is_break:
		for i in maxi(4, see / 3): tries.append({"dir": (Rack.FOOT - Rack.HEAD).normalized().rotated(rng.randf_range(-0.12, 0.12)), "power": rng.randf_range(0.7, 1.0)})
	else:
		for c in AutoPlayer.candidates(sim, run).slice(0, 5):
			for p in [0.35, 0.6, 0.85]: tries.append({"dir": c.dir.rotated(rng.randf_range(-0.004, 0.004)), "power": p})
		while tries.size() < see:
			# Somewhere near a ball, the way a person sweeps the line over the table
			var k := rng.randi() % sim.count()
			if sim.alive[k] == 0 or sim.num[k] == 0: continue
			var d: Vector2 = sim.pos[k] - sim.pos[ci]
			tries.append({"dir": d.normalized().rotated(rng.randf_range(-1, 1) * 24.0 / maxf(d.length(), 30)), "power": rng.randf_range(0.3, 1.0)})
		tries = tries.slice(0, see)
	var good := []
	for q in tries:
		var s := sim.clone()
		s.strike(q.dir, AutoPlayer.speed(q.power), 0.0, 0.0)
		s.events.clear()
		s.settle()
		var ctx := run.shot_ctx(q.power, sim, is_break)
		ctx["events"] = s.events
		ctx["cue_end"] = s.pos[ci]
		var r: Dictionary = Scorer.score(ctx)
		q.v = float(r.total) - float(r.get("penalty", 0)) - (run.target() * 0.15 if s.alive[ci] == 0 else 0.0) + (1.0 if r.scored else 0.0)
		good.append(q)
	good.sort_custom(func(a, b): return a.v > b.v)
	return good[mini(good.size() - 1, 1 + rng.randi() % 3)] if rng.randf() < slip else good[0]
