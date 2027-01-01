extends SceneTree
## Classic and Wide screen layouts: geometry, and the running game following it.

var failures := 0

const PIXEL_8 := Vector2(2400, 1080)
const HOLE := 110.0


func check(c: bool, m: String) -> void:
	print("  ", "ok  " if c else "FAIL ", m)
	if not c:
		failures += 1


func _initialize() -> void:
	call_deferred("_go")


func _go() -> void:
	_geometry()
	await _in_game()
	print("layout tests: %d failures" % failures)
	quit(1 if failures > 0 else 0)


func _geometry() -> void:
	for q in [[Vector2(1600, 900), 0.0], [Vector2(1280, 720), 0.0], [PIXEL_8, HOLE], [Vector2(2340, 1080), 60.0], [Vector2(3440, 1440), 0.0], [Vector2(1024, 768), 0.0]]:
		var f := ScreenFit.solve(q[0], q[1])
		var table := Rect2(ScreenFit.TABLE_BOX.position + f.table_offset, ScreenFit.TABLE_BOX.size)
		var all := Rect2(Vector2.ZERO, f.view)
		var say := "%dx%d" % [q[0].x, q[0].y]
		check(absf(table.get_center().x - f.view.x * 0.5) <= 1.5, say + ": the table is in the middle")
		for k in ["hud", "left", "right"]:
			check(all.encloses(f[k]) and not table.intersects(f[k]), "%s: %s is on the screen and off the table" % [say, k])
		check(f.left.size.x >= 205 and f.right.size.x == f.left.size.x, say + ": both sides are wide enough (%.0f)" % f.left.size.x)
		check(f.left.position.x >= minf(q[1], f.left.position.x + 1) - 0.5, say + ": the camera hole stays clear")
		check(f.perks_pos.y >= table.end.y and f.perks_pos.y + f.perks_size.y <= 900, say + ": the Elements fit below")


func _in_game() -> void:
	var g: Node = load("res://pocket/main.tscn").instantiate()
	g.debug_window = Vector2i(PIXEL_8)
	g.debug_hole = HOLE
	root.add_child(g)
	for i in 3: await process_frame
	check(g.fit.wide and root.content_scale_aspect == Window.CONTENT_SCALE_ASPECT_EXPAND, "a wide phone is filled to the edges")
	check(g.room_rect.size == Vector2(2000, 900), "the room fills the wider screen")
	check(g.view.position == g.TABLE_ORIGIN + g.fit.table_offset, "the table moved")
	g._new_run()
	g.run.perks.assign(["golden", "bank", "catalyst", "heat", "streak", "ricochet"])
	g.run.tools.assign(Catalog.ITEMS.keys().slice(0, 5))
	g._refresh_hud()
	for i in 3: await process_frame
	check(g.perk_row.get_child_count() == 6, "six Element slots")
	for n in ["hud", "left_panel", "right_panel", "bottom_bar"]:
		var c: Control = g.get(n)
		var r := Rect2(c.position, c.size * c.scale)
		check(Rect2(0, 0, 2000, 900).encloses(r), "%s is on the screen %s" % [n, r])
	check(g.left_panel.scale.y > 0.8, "the left side stays readable with a full kit (%.2f)" % g.left_panel.scale.y)
	check(g.touch_shoot.get_global_rect().size.y >= 100, "SHOOT is big enough for a thumb")
	g._show_settings(g._show_title)
	for i in 2: await process_frame
	var p: Control = _first_panel(g.overlay)
	check(absf(p.position.x + p.size.x * 0.5 - 1000.0) <= 1.0, "pop-ups centre on the wider screen")
	g.debug_window = Vector2i(1600, 900)
	g.debug_hole = 0.0
	g._apply_screen_layout()
	for i in 2: await process_frame
	check(not g.fit.wide and g.view.position == g.TABLE_ORIGIN, "and back again")
	check(absf(p.position.x + p.size.x * 0.5 - 800.0) <= 1.0, "an open pop-up follows the change")
	g.queue_free()
	await process_frame


func _first_panel(n: Node) -> Control:
	for c in n.get_children():
		if c is PanelContainer:
			return c
	return null
