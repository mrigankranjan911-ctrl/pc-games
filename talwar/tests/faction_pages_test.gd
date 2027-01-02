extends SceneTree
## Courts and factions, driven through their real pages. godot --path . -s res://tests/faction_pages_test.gd -- [folder for pictures]

var game
var c: Campaign
var bad := 0
var dir := ""


func check(ok: bool, what: String) -> void:
	if not ok:
		bad += 1
		printerr("FAILED: " + what)


func buttons() -> Array:
	return c.page.find_children("*", "Button", true, false).filter(func(b): return not b.disabled)


func words() -> String:
	return " ".join(c.page.find_children("*", "Label", true, false).map(func(l): return l.text))


func press(starts: String, last := false) -> bool:
	var all := buttons()
	if last: all.reverse()
	for b in all:
		if b.text.begins_with(starts):
			b.pressed.emit()
			return true
	bad += 1
	printerr("FAILED: no button '%s' among %s" % [starts, buttons().map(func(x): return x.text)])
	return false


func shot(what: String) -> void:
	for i in 3: await process_frame
	check(c.page.get_combined_minimum_size().y <= 700, "%s fits the screen: %d tall" % [what, c.page.get_combined_minimum_size().y])
	if dir == "":
		return
	RenderingServer.render_loop_enabled = true
	for i in 2: await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [dir, what])
	RenderingServer.render_loop_enabled = false


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	dir = a[0] if a.size() else ""
	RenderingServer.render_loop_enabled = false
	seed(4)
	await process_frame
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.hero = {name = "Veer Singh", sex = "m", age = 23, faith = "H", samaj = "rajputs", home = "delhi", past = "soldier", face = "-", wild = 1}
	game.begin()
	c = game.campaign
	var w: World = c.w
	w.s.money = 9000
	w.s.at = "delhi"
	c.close()
	w.s.renown = 60
	w.rng.seed = 4
	w.s.realms.bijapur.owed = 2
	w.s.realms.bijapur.levy = true
	for i in 120:
		w.step(0.5)
		w.s.goods.grain = 5
	w.s.at = "bijapur"
	w.s.hp = 90.0
	if w.s.realms.bijapur.alive and w.s.cities.bijapur.realm == "bijapur":
		for id in Factions.lords(w, "bijapur"): w.s.lords[id].held = ""      # whoever was taken has been let go
	c.close()
	c._kingdoms()
	await shot("1_realms")
	press("His lords")
	await shot("2_dara")
	press("Back")
	c._court("bijapur")
	await shot("3_hall")
	press("Who wants what")
	await shot("4_bijapur")
	press("Speak")
	check("You've spoken" in words(), "the page says so")
	await shot("5_spoken")
	c.lord("shahaji", c._court.bind("bijapur"))
	await shot("6_lord")
	w.s.lords.shahaji.mood = 5.0
	w.s.lords.shahaji.held = ""
	w.s.lords.shahaji.realm = "bijapur"
	w.s.lords.shahaji.rel = 60.0
	w.s.lords.shahaji.party = -1
	c.lord("shahaji", c._court.bind("bijapur"))
	await shot("7_tempt")
	press("Tell him he'd do better")
	await shot("8_answer")
	# Your own lords come to you
	w.s.own = "mine"
	w.s.own_name = "the Kingdom of Delhi"
	Reign.begin(w)
	for x in ["delhi", "agra", "lahore"]: w.s.cities[x].realm = "mine"
	w.s.at = "delhi"
	for id in ["jafar", "bahadur", "raghunath", "qilich", "katehr", "rajauri", "sinsini", "mahabat"]: Factions.move(w, id, "mine")
	w.s.reign.laws.tax = 2
	ReignPages.rule(c)
	await shot("9_rule")
	press("Your lords")
	await shot("10_yours")
	w.s.money = 5000
	for q in [["swords", "war", "amber"], ["quiet", "peace", "amber"], ["quiet", "taxes", ""], ["hungry", "gold", ""], ["hungry", "post", ""]]:
		for yes in [true, false]:
			if q[1] == "peace": w.s.wars[World.pair("mine", "amber")] = w.s.day
			Factions.court(w, "mine").asked = {k = q[0], what = q[1], who = q[2], text = "x"}
			FactionPages.demand(c)
			if yes: await shot("11_" + q[1])
			buttons()[0 if yes else -1].pressed.emit()
			await shot("12_%s_%s" % [q[1], yes])
			press("Go on")
	check(int(w.s.reign.laws.tax) == 1, "the tax came down")
	print("FACTION PAGES FAILED: %d" % bad if bad else "ALL FACTION PAGES PASSED")
	quit(1 if bad else 0)
