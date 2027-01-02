extends SceneTree
## The estate, driven through its real pages. godot --path . -s res://tests/estate_pages_test.gd -- [folder for pictures]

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
	c._estate()
	check("You own what's on your back" in words(), "it tells a beginner where to start")
	await shot("1_nothing")
	press("Back")
	c._city_menu("delhi")
	press("Business")
	await shot("2_business")
	press("Buy a workshop")
	await shot("3_shops")
	press("Buy: ")
	check(w.s.shops.size() == 1, "a workshop's bought")
	press("Send out a caravan")
	await shot("4_where")
	press("This one")
	press("14 guards")
	press("Insurance: yes")
	press("Insurance: no")
	await shot("5_who")
	press("Send it")
	check(w.s.vans.size() == 1 and w.s.vans[0].guards == 14 and w.s.vans[0].insured, "a caravan's gone out as ordered")
	press("Go on")
	press("Your caravan")
	press("Four more guards")
	check(w.party(w.s.vans[0].party).men == 24, "guards join it")
	press("Four fewer")
	await shot("6_van")
	press("Sell up")
	press("Keep it going")
	press("Back")
	press("See the moneylender")
	press("Borrow 200")
	check(w.s.debt == 200, "money's lent")
	await shot("7_bank")
	press("Pay back 200" if w.s.debt > 200 else "Pay back")
	press("Back")
	# A village
	w.like_realm("dara", 10)
	var v: String = World.data.villages.keys().filter(func(x): return World.data.villages[x].city == "delhi")[0]
	w.s.villages[v].trouble = "none"
	c.village_menu(v)
	press("Farm its taxes")
	check(w.s.leases.has(v), "taxes are farmed")
	await shot("8_village")
	press("Improve the village")
	press("Heavy rent")
	press("Build")
	check(not w.s.villages[v].work.is_empty(), "something's being built")
	await shot("9_improve")
	for i in 60:
		w.step(0.5)
		w.s.goods.grain = 6
	check(not w.s.villages[v].built.is_empty(), "it's built")
	w.s.fiefs.append(v)
	c._estate()
	await shot("10_estate")
	press("Last week's accounts")
	await shot("11_accounts")
	press("Back")
	press("Look")
	press("Back")
	press("Back")
	# Meeting your own caravan, and somebody else's
	var mine: Array = w.s.parties.filter(func(p): return p.has("van"))
	if not mine.is_empty():
		c.meet(mine[0].id)
		check(not "Rob them" in " ".join(buttons().map(func(b): return b.text)), "you can't rob yourself")
		press("Give them orders")
		press("Back")
		await shot("12_met")
		press("Ride on")
	var other: Array = w.s.parties.filter(func(p): return p.kind == "caravan" and not p.has("van") and not p.has("far") and not p.get("sea", false) and p.men > 0 and p.good != "")
	c.meet(other[0].id)
	w.s.money = 9000
	w.s.goods = {grain = 1}
	c.meet(other[0].id)
	var had: int = w.s.goods.get(other[0].good, 0)
	press("Buy a load")
	check(w.s.goods.get(other[0].good, 0) == had + 1, "they'll sell from the road")
	await shot("13_theirs")
	press("Ask what")
	press("Go on")
	press("Ride on")
	# The map
	c.close()
	w.s.at = ""
	if not mine.is_empty():
		c.map.zoom = 1.6
		w.s.pos = mine[0].pos + Vector2(30, 20)
		if dir != "":
			for i in 5: await process_frame
			await shot("14_map")
	for t in [Estate.VILLAGE, Estate.CITY, Estate.SHOPS, {banker = 1, caravan = 1}]: for b in t:
		if not ResourceLoader.exists("res://assets/scenes/e_%s.jpg" % b): check(false, "a painting of " + b)
	# A king's purse
	c._kingdoms()
	await shot("20_realms")
	press("His purse")
	await shot("21_purse")
	w.s.at = "delhi"
	w.s.money = 9000
	w.s.realms.dara.gold = 100.0
	w.s.realms.dara.owed = 2
	PursePages.king(c, "dara", c._kingdoms)
	press("Lend him")
	press("Go on")
	w.s.lent[0].late = true
	PursePages.king(c, "dara", c._kingdoms)
	await shot("22_late")
	press("Give him three")
	w.s.lent[0].late = true
	PursePages.king(c, "dara", c._kingdoms)
	press("Tell the bankers")
	press("Go on")
	press("Back")
	# A city of your own
	w.found("Mine", "delhi")
	w.s.at = "delhi"
	c._city_menu("delhi")
	await shot("15_city")
	press("Business")
	press("Improve the city")
	await shot("16_city")
	press("Build")
	check(not w.s.cities.delhi.work.is_empty(), "a city can be built in")
	press("Back")
	press("Your estate")
	await shot("17_king")
	# Every event about what you own does what it says
	for e in World.data.events:
		if e.lands[0].begins_with("own:"):
			for o in e.options:
				w.effects(o.does)
	RenderingServer.render_loop_enabled = true
	print("ESTATE PAGES FAILED: %d" % bad if bad else "ALL ESTATE PAGES PASSED")
	quit(1 if bad else 0)
