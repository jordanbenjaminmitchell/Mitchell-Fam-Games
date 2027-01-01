extends SceneTree
## Research, the levels, the choice of tables and their prizes.
var failures := 0
func check(c: bool, m: String) -> void:
	print("  ", "ok  " if c else "FAIL ", m)
	if not c: failures += 1
func _initialize() -> void: call_deferred("_go")
func fresh(levels := {}, h := 0, s := 77) -> RunState:
	var r := RunState.new()
	r.use_research(levels)
	r.start(s, "maple", h)
	r.begin_table()
	return r
func _go() -> void:
	var was := FileAccess.get_file_as_string(Research.PATH)
	var q := Research.new()
	check(Research.ALL.size() == 20 and Research.levels() == 31, "20 upgrades, 31 levels")
	for id in Research.ALL:
		var u: Dictionary = Research.ALL[id]
		if u.has("needs"): check(Research.ALL.has(u.needs) and Research.ALL[u.needs].group == u.group, "%s comes after one of its own row" % id)
		if u.has("more"): check(u.more.size() == u.cost.size(), "%s explains every level" % id)
	check(not q.can_buy("chalkbox"), "nothing without Notes")
	q.notes = 1000
	check(not q.can_buy("refill"), "later ones wait for the first")
	var spent := 0
	for pass_no in 4: for id in Research.ALL: while q.can_buy(id):
		spent += q.price(id)
		q.buy(id)
	check(spent == Research.total_cost() and q.done() == Research.levels() and not q.any_to_buy(), "all of it can be bought, for %d Notes" % spent)
	var again := Research.new()
	again.load_file()
	check(again.have == q.have and again.notes == 1000 - spent, "it is remembered")
	var a := fresh()
	var full := fresh(q.have)
	check(full.chalk == a.chalk + 3, "Chalk Box")
	check(full.money >= a.money + 6, "Seed Money")
	check(full.perk_slots() == 7 and a.perk_slots() == 6, "Seventh Slot")
	check(full.heat == 2 and full.score == int(full.target() * 0.16), "Warm Cloth and Head Start")
	check(full.pocket_scale() > a.pocket_scale() * 1.1, "Polished Pockets")
	check(full.imbues.size() == 1 and full.tools.size() == 1 and full.starter_picks.size() == 3, "the gifts at the start")
	check(full.starter_picks.all(func(k): return int(Catalog.PERKS[k].r) <= 1), "no rare first Element")
	var pick: String = full.starter_picks[1]
	check(full.pick_starter(pick) and full.perks == [pick] and not full.pick_starter(pick), "one of three, once")
	full.roll_shop()
	check(full.shop.filter(func(i): return i.type == "perk").size() == 4 and full.reroll_cost == 0, "Longer Shelf and Free Look")
	full.money = 50
	full.reroll()
	check(full.money == 50 and full.reroll_cost == 2, "only the first is free")
	check(full.table_refill() == a.table_refill() + 1, "Fresh Tip")
	var miss := {"scored": false, "foul": "Miss", "potted": [], "total": 0}
	var c0 := full.chalk
	full.apply_shot(miss, false, 9, true)
	check(full.chalk == c0, "Free Miss")
	full.apply_shot(miss, false, 9, true)
	check(full.chalk == c0 - 1, "but only one")
	full.chalk = 1
	var out := full.apply_shot(miss, false, 9, true)
	check(out.get("second_wind", false) and full.chalk == 3 and not out.over, "Second Wind")
	full.chalk = 1
	full.apply_shot(miss, false, 9, true)
	full.chalk = 1
	check(full.apply_shot(miss, false, 9, true).over, "twice, and then it is over")
	check(is_equal_approx(Scorer.start_chain({"perks": [], "chain0": 0.5}), 1.5), "Quick Chain")
	# A run without it is exactly the run it was
	check(fresh({}, 0, 5).plan.map(func(t): return t.id) == fresh(q.have, 0, 5).plan.map(func(t): return t.id), "a seed deals the same tables with or without Research")
	# Levels
	var easy := fresh({}, -1)
	check(easy.target() < a.target() and easy.chalk == a.chalk + 3 and easy.table_refill() == a.table_refill() + 1, "Relaxed is easier")
	check(Catalog.level_of(-1).name == "Relaxed" and Catalog.level_of(0).name == "Classic", "the levels have names")
	# Two tables to choose from
	var kinds := {}
	for s in 60:
		var r := fresh({}, 0, 100 + s)
		for n in 8:
			r.table_index = n
			r.tables_cleared = n
			var two := r.next_choices()
			var fixed: bool = int(Catalog.BOSSES[r.plan[n + 1].id].tier) == 9
			if two.size() != (1 if fixed else 2): check(false, "seed %d table %d has %d choices" % [s, n, two.size()])
			if fixed: continue
			if two[0].id == two[1].id or two[0].target != two[1].target or two[0].prize == two[1].prize: check(false, "two different tables with different prizes")
			if Catalog.BOSSES[two[0].id].tier != Catalog.BOSSES[two[1].id].tier: check(false, "both of the same tier")
			var i := s % 2
			var id: String = two[i].id
			r.choose_next(i)
			kinds[r.plan[n + 1].prize] = true
			if r.plan[n + 1].id != id or not r.chosen_next(): check(false, "the choice holds")
			var back := RunState.new()
			if not back.load_dict(JSON.parse_string(JSON.stringify(r.to_dict()))) or back.plan[n + 1].id != id: check(false, "and is saved")
		if r.plan.map(func(t): return t.id).size() != 9: check(false, "nine tables")
	check(kinds.size() == RunState.PRIZES.size(), "every prize turns up (%s)" % ", ".join(kinds.keys()))
	for k in RunState.PRIZES:
		var r := fresh()
		r.plan[0]["prize"] = k
		r.score = r.target()
		var before := [r.money, r.chalk, r.imbues.size(), r.perks.size(), r.notes_won]
		r.payout()
		var got := {"money": r.money - before[0] >= 9, "chalk": r.chalk == before[1] + 2, "isotope": r.imbues.size() == 1, "element": r.perks.size() == 1, "notes": r.notes_won == before[4] + 3}
		check(got[k], "the prize is paid: " + k)
	# In the game
	var g: Node = load("res://pocket/main.tscn").instantiate()
	root.add_child(g)
	for i in 3: await process_frame
	g.research.have = {}
	g.research.notes = 3
	g._show_research()
	await process_frame
	var b: Button = g.overlay.find_child("buy_chalkbox", true, false)
	b.pressed.emit()
	await process_frame
	check(g.research.level("chalkbox") == 1 and g.research.notes == 1, "a tap buys it")
	g.settings.level = -1
	g._new_run()
	check(g.run.chalk == 9 and g.run.handicap == -1, "and the next run has it (%d)" % g.run.chalk)
	g._show_shop([["Table cleared", 4]])
	g._show_next()
	await process_frame
	var want: String = g.run.next_choices()[1].id
	(g.overlay.find_child("choose_1", true, false) as Button).pressed.emit()
	await process_frame
	check(g.run.table_index == 1 and g.run.current().id == want, "the second table is the one that opens")
	RunState.clear_save()
	var f := FileAccess.open(Research.PATH, FileAccess.WRITE)
	f.store_string(was)
	f.close()
	print("research tests: %d failures" % failures)
	quit(1 if failures else 0)
