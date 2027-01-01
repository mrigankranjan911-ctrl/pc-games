extends SceneTree
## A ruler sends you after columns of a realm that he isn't at war with: can you find them, fight them and hand it in?
## Then: does every page fit across the screen? godot --path . -s res://tests/quest_test.gd -- [folder for pictures]

var game
var c: Campaign
var bad := 0
var dir := ""


func check(ok: bool, what: String) -> void:
	if not ok:
		bad += 1
		printerr("FAILED: " + what)


func words() -> String:
	return " ".join(c.page.find_children("*", "Label", true, false).map(func(l): return l.text))


func press(starts: String) -> void:
	for b in c.page.find_children("*", "Button", true, false):
		if b.text.begins_with(starts) and not b.disabled:
			b.pressed.emit()
			return
	check(false, "no button '%s'" % starts)


func shot(what: String, page := true) -> void:
	for i in 3: await process_frame
	if page:
		var big: Vector2 = c.page.get_combined_minimum_size()
		check(big.x <= 1260 and big.y <= 716, "%s fits the screen: %d by %d" % [what, big.x, big.y])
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
	w.rng.seed = 4
	w.s.serve = "amber"
	w.s.own = ""
	w.s.at = "amber"
	w.s.pos = World.data.cities.amber.at
	w.s.wars.erase(World.pair("amber", "shuja"))
	w.s.renown = 60
	w.s.skill.charm = 4
	Crowns.road(w, "amber").step = 1
	CrownPages.task(c, "amber", c.close)
	check("no open war" in words(), "he says that there's no war, and that it doesn't matter")
	await shot("1_asked")
	press("I'll do it")
	await shot("2_told")
	c.close()
	for n in 2:
		var mine: Array = w.s.parties.filter(func(p): return p.get("task", "") == "amber" and p.men > 0)
		check(mine.size() == 2 - n, "%d columns to find" % (2 - n))
		for p in mine:
			check(c.map.seen(p), "a column shows on the map from anywhere")
		var at: Vector2 = c.map.scr(Crowns.where(w, "amber"))
		var hit: Dictionary = c.map._under(at + Vector2(20, -38))
		check(hit.has("band"), "the flag can be clicked")
		if n == 0:
			await shot("3_map", false)
		var id: int = hit.get("band", mine[0].id)
		w.s.at = ""
		c._ride(Vector2.ZERO, "", id)
		var met := false
		for i in 900:
			if w.step(0.02) == id:
				met = true
				break
		check(met, "you catch it")
		w.news.clear()
		c.queue.clear()
		var p := w.party(id)
		c.meet(id)
		check("Lead the attack" in " ".join(c.page.find_children("*", "Button", true, false).map(func(b): return b.text)), "you can attack it without a war")
		if n == 0:
			await shot("4_met")
		w.beaten_party(p)
		c.close()
	check(Crowns.road(w, "amber").on.ready and Crowns.can_hand_in(w, "amber"), "two beaten is enough")
	# every page fits across
	w.s.money = 9000
	w.s.at = "delhi"
	w.s.hp = 90.0
	w.step(0.1)
	c.queue.clear()
	w.news.clear()
	var kid := ""
	for id in World.data.kin:
		if w.may_court(id):
			kid = id
			break
	for step: Array in [["you", c._you], ["bag", c._bag], ["warband", c._warband], ["journal", c._journal], ["kingdoms", c._kingdoms], ["hearts", c._hearts], ["estate", c._estate], ["market", c._market.bind("delhi")], ["hire", c._hire.bind("delhi")], ["people", c._people.bind("delhi")], ["court", c._court.bind("delhi")], ["lord", c.lord.bind("dara", c.close)], ["kin", c.kin.bind(kid, c.close)], ["barber", c._barber]]:
		step[1].call()
		await shot("5_" + step[0])
	w.s.fiefs = World.data.villages.keys().slice(0, 7)
	w.s.skill.charm = 10
	c._you()
	await shot("6_you_rich")
	print("QUEST TEST: %d wrong" % bad)
	quit(1 if bad else 0)
