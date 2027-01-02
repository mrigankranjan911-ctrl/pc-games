extends SceneTree
## The trees, promotion by branch, powder, quarters, and a save from before all that. args: [folder for pictures]
var bad := 0
func check(ok: bool, what: String) -> void:
	print("ok      " if ok else "FAILED: ", what)
	bad += int(not ok)
func shot(a: Array, n: String) -> void:
	if a.is_empty(): return
	RenderingServer.render_loop_enabled = true      # drawn only for the pictures: needs --fixed-fps 60
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [a[0], n])
	RenderingServer.render_loop_enabled = false
func _init() -> void:
	await process_frame
	RenderingServer.render_loop_enabled = false
	var a := OS.get_cmdline_user_args()
	var app = load("res://main.tscn").instantiate()
	root.add_child(app)
	await process_frame
	# The trees hang together
	var loose: Array = []
	for u in Army.units:
		var d: Dictionary = Army.units[u]
		if d.from == "" and d.rank != 0 or d.from != "" and (not Army.units.has(d.from) or Army.units[d.from].rank != d.rank - 1 or Army.units[d.from].c != d.c): loose.append(u)
	check(loose.is_empty(), "every branch grows from the rank below %s" % [loose])
	for p in ArmyPages.PEOPLE:
		var arms := {}
		var top := 0
		for u in Army.trees[p]:
			arms[Army.units[u].arm] = true
			top = maxi(top, Army.units[u].rank)
		check(arms.size() >= 4 and top == 5 and not Army.famous(p).is_empty(), "%s: %d arms, famous for %s, poor at %s" % [p, arms.size(), Army.famous(p), Army.weak(p)])
	app.hero = {name = "Test", sex = "m", age = 25, faith = "H", samaj = "rajputs", home = "delhi", face = "-", wild = 1, past = "soldier"}
	app.begin()
	for i in 5: await process_frame
	var c: Campaign = app.campaign
	var w := c.w
	check(w.men() == 10, "you start with ten men (%d)" % w.men())
	w.s.money = 90000
	w.s.skill.command = 10
	w.s.renown = 400
	w.s.troops.clear()
	w.add_unit("rajput1", 12)
	w.s.troops[0].xp = 500.0
	var t: Dictionary = w.s.troops[0]
	check(w.upgrade(t, "turkgun2") == 0, "nobody turns into another people's soldier")
	check(w.upgrade(t, "rajputrider2", 5) == 5 and t.n == 7, "five become squires")
	check(w.upgrade(t, "rajputbow2", 4) == 4, "four become bowmen")
	w.add_unit("firangigun4", 20)
	w.add_unit("firangipike3", 10)
	w.add_unit("deccanheavy4", 8)
	w.add_unit("turkbow4", 6)
	w.add_unit("rajputrider4", 7)
	w.s.powder = 2
	check(w.powder_need() == 3, "twenty gunners want three barrels (%d)" % w.powder_need())
	var line := w.my_line(200)
	check(line.filter(func(m): return m.get("dry", false)).size() == 4, "and with two, four of them have none")
	w.s.cannon = 2
	w.s.powder = 30
	w.set_line("firangipike3", "left", 4)
	line = w.my_line(200)
	check(line.filter(func(m): return m.get("unit", "") == "firangipike3").size() == 6, "four pikemen stay in camp")
	var b := Battle.new(3)
	b.cap = 80
	b.line_up_from(line, w.their_line("afghan", 30, 2.0), {gear = {weapon = "talwar"}})
	var left := b.fighters.filter(func(f): return f.team == 0 and f.look.get("unit", "") == "firangipike3")
	check(left.size() == 6 and left.all(func(f): return f.pos.x > 10.0), "and the rest are on the left wing")
	# Enemy strength is still what the map says it is
	for q in [1.0, 2.0, 3.0]:
		var sum := 0.0
		for m in w.their_line("turk", 300, q): sum += Army.power(m.unit)
		check(absf(sum / 300.0 / q - 1.0) < 0.22, "300 Mughals of strength %.0f come to %.2f each" % [q, sum / 300.0])
	# Quarters
	w.s.own = "x" if w.s.own == "" else w.s.own
	w.s.cities["delhi"].realm = "mine"
	var g: int = w.s.cities.delhi.garrison
	var pay := w.wages()
	w.quarter("delhi", "firangigun4", 10)
	check(w.s.cities.delhi.garrison == g + 10 and w.quartered("delhi") == 10 and w.wages() < pay, "ten men stay in Delhi for half pay")
	w.fetch("delhi", "firangigun4", 4)
	check(w.s.cities.delhi.garrison == g + 6, "and four come back")
	# An old save
	var old: Dictionary = w.s.duplicate(true)
	for k in ["line", "powder", "cannon", "quarters"]: old.erase(k)
	old.troops = [{c = "turk", t = 3, n = 4, hurt = 1, xp = 20.0}, {c = "rajput", t = 1, n = 9, hurt = 0, xp = 5.0}, {c = "eastern", t = 2, n = 3, hurt = 0, xp = 0.0}]
	var keep := w.s
	w.s = old
	w._catch_up()
	check(w.men() == 16 and w.s.troops[0].u == "turkhorse5" and w.s.troops[0].hurt == 1, "sixteen men from an old save: %s" % [w.s.troops.map(func(x): return x.u)])
	w.s = keep
	# Every page opens
	for x in w.s.troops: x.xp = 900.0
	for p in ArmyPages.PEOPLE:
		ArmyPages.trees(c, p, c.close)
		await process_frame
		var tree: Control = c.host.find_children("*", "Control", true, false).filter(func(n): return n is ArmyPages.Tree_)[0]
		check(tree.get_combined_minimum_size().y < 480, "%s tree fits (%d tall)" % [p, tree.get_combined_minimum_size().y])
		if p in ["turk", "firangi", "hindustani"]: await shot(a, "tree_" + p)
	ArmyPages.promote(c, "rajput1", c.close)
	RenderingServer.render_loop_enabled = not a.is_empty()
	for i in 9: await process_frame
	await shot(a, "promote")
	for u in ["firangigun4", "rajputrider6", "deccanheavy6"]:
		ArmyPages.unit(c, u, c.close)
		RenderingServer.render_loop_enabled = not a.is_empty()
		for i in 9: await process_frame
		await shot(a, "unit_" + u)
	ArmyPages.order(c, c.close)
	await process_frame
	await shot(a, "order")
	c._warband()
	await process_frame
	await shot(a, "warband")
	ArmyPages.hire(c, "delhi")
	await process_frame
	await shot(a, "hire")
	ArmyPages.arsenal(c, "agra")
	await process_frame
	await shot(a, "arsenal")
	ArmyPages.quarters(c, "delhi")
	await process_frame
	await shot(a, "quarters")
	c.close()
	print("ARMY TEST: %d wrong" % bad)
	quit(bad)
