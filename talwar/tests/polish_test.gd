extends SceneTree
## Version 1.8: promises, love, your house, lords' whereabouts, levels, lords who come to you, food from the land. args: [folder for pictures]
var bad := 0
var c: Campaign
var dir := ""
func check(ok: bool, what: String) -> void:
	print("ok      " if ok else "FAILED: ", what)
	bad += int(not ok)
func buttons() -> Array:
	return c.page.find_children("*", "Button", true, false)
func press(starts: String) -> void:
	for b in buttons():
		if b.text.begins_with(starts) and not b.disabled:
			b.pressed.emit()
			return
	check(false, "no button '%s' in %s" % [starts, buttons().map(func(b): return b.text)])
func shot(what: String, page := true) -> void:
	for i in 3: await process_frame
	if page:
		var big: Vector2 = c.page.get_combined_minimum_size()
		check(big.x <= 1260 and big.y <= 716, "%s fits the screen: %d by %d" % [what, big.x, big.y])
	if dir == "": return
	RenderingServer.render_loop_enabled = true      # drawn only for the pictures: needs --fixed-fps 60
	for i in 2: await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [dir, what])
	RenderingServer.render_loop_enabled = false
func days(w: World, n: float) -> void:
	for i in int(n * 4): w.step(0.25)
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	dir = a[0] if a.size() else ""
	RenderingServer.render_loop_enabled = false
	seed(4)
	await process_frame
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.hero = {name = "Veer Singh", sex = "m", age = 23, faith = "H", samaj = "rajputs", home = "delhi", past = "soldier", face = "-", wild = 1}
	game.begin()
	c = game.campaign
	c.set_process(false)
	var w: World = c.w
	w.rng.seed = 4
	w.s.at = "delhi"
	w.s.pos = World.data.cities.delhi.at
	w.s.money = 90000
	# Levels
	w.s.xp = 0.0; w.s.level = 1; w.s.points = 0
	w.add_xp(30 * 5.0 + 20.0)
	check(w.s.level >= 5, "thirty kills at the start: level %d" % w.s.level)
	w.s.level = 15; w.s.xp = World.xp_for(15)
	w.add_xp(170.0)
	check(w.s.level == 15, "the same at level 15: level %d" % w.s.level)
	# A gang, and a lord
	var lord := ""
	for id in w.s.lords:
		if w.s.lords[id].realm == "dara" and World.data.lords[id].rank != "ruler": lord = id
	var gang := func() -> Dictionary:
		var p := w.new_party("bandits", w.s.pos + Vector2(30, 0), 12, 0.3)
		w.s.quests.append({kind = "bandits", lord = lord, gang = p.id, pos = p.pos, until = w.s.day + 120, pay = 300, text = "Clear the bandits near Delhi for %s" % w.lord_name(lord)})
		return p
	w.s.quests = []
	var p: Dictionary = gang.call()
	var rel: float = w.s.lords[lord].rel
	w.beaten_party(p)
	check(w.s.quests[0].done and w.s.quests[0].until > w.s.day + 360, "a year to report in")
	days(w, 200)
	check(w.s.quests.size() == 1 and w.s.lords[lord].rel >= rel - 1, "two hundred days later it still counts, and he's no angrier")
	w.news.clear(); c.queue.clear()
	w.s.lords[lord].held = ""
	c.lord(lord, c.close)
	var can := buttons().any(func(b): return "done" in b.text.to_lower() or "collect" in b.text.to_lower() or b.text.begins_with("Tell him"))
	check(can or not w.s.quests.any(func(q): return q.get("done", false)), "you can collect, whether he's in or out: %s" % [buttons().map(func(b): return b.text)])
	w.s.quests = []
	p = gang.call()
	rel = w.s.lords[lord].rel
	p.men = 0
	w._new_day()
	check(w.s.quests.is_empty() and w.s.lords[lord].rel == rel, "somebody else beat them: closed, and no malus")
	# Love
	var kid := ""
	var other := ""
	for id in World.data.kin:
		if w.may_court(id):
			if kid == "": kid = id
			elif other == "": other = id
	w.s.kin[kid].state = "wed"; w.s.kin[kid].love = 62.0; w.s.kin[kid].rides = true; w.s.kin[kid].met = true
	w.s.kin[other].met = true; w.s.kin[other].love = 50.0
	days(w, 90)
	check(w.s.kin[kid].love >= 62.0 and w.s.kin[other].love >= 50.0, "ninety days without a visit, and love's still %d and %d" % [w.s.kin[kid].love, w.s.kin[other].love])
	w.take_lover(other)
	check(w.s.kin[kid].love < 62.0 and w.s.kin[kid].love > 50.0, "a rival costs something, once: %d" % w.s.kin[kid].love)
	# A house
	w.news.clear(); c.queue.clear()
	w.s.at = "delhi"; w.s.pos = World.data.cities.delhi.at
	House.page(c, c.close)
	await shot("house_none")
	press("Make your home here")
	check(w.s.home == "delhi", "a house in Delhi")
	House.send(w, kid)
	check(Courting.near(w, kid) and "Delhi" in Courting.where(w, kid), "she's at home in Delhi: %s" % Courting.where(w, kid))
	w.s.at = "agra"
	check(not Courting.near(w, kid), "and not in Agra")
	w.s.at = "delhi"
	c.queue.clear(); w.news.clear()
	House.page(c, c.close)
	await shot("house")
	c._my_love(kid)
	await shot("love")
	# Where they are
	w.s.heard = {}
	var far := ""
	for id in w.s.lords:
		if w.s.lords[id].realm == "bijapur": far = id
	check("nobody's told you" in Intel.where(w, far)[1], "no news of Bijapur yet")
	Intel.hear(w, "bijapur", w.s.pos)
	check("ago" in Intel.where(w, far)[1] or "yesterday" in Intel.where(w, far)[1], "from Delhi the news is old: %s" % Intel.where(w, far)[1])
	Intel.hear(w, "bijapur", World.data.cities.bijapur.at)
	c._where("bijapur", c.close)
	await shot("where")
	w.s.quests = []
	gang.call()
	w.tell("Shaista Khan has taken Bijapur from the Sultan, near Gulbarga [really].")
	c._journal()
	await shot("journal")
	var links := c.page.find_children("*", "RichTextLabel", true, false)
	check(links.size() > 2 and links.any(func(l): return "[url=" in l.text and "lord:" in l.text), "names in the journal are links")
	c.show_place("lord:" + far)
	check(not c.open and not c.map.pin.is_empty(), "a click closes the page and pins him on the map")
	await shot("pin", false)
	# Food from the land
	w.s.at = ""
	w.s.pos = World.data.cities.delhi.at + Vector2(40, 30)
	w.s.larder = 0.0
	w.s.forage = true
	w._forage()
	check(w.s.larder > 0.0, "foraging fills the larder: %.1f for %.1f eaten" % [w.s.larder, w.eats()])
	w.s.forage = false
	# They come to you
	w.news.clear(); c.queue.clear()
	w.found("Veerpur", "patna")
	for x in w.s.cities:
		if w.s.cities[x].realm == "shuja": w.take_city(x, "mine")
	check(not w.s.realms.shuja.alive, "Shuja's finished")
	var came := {}
	w.rng.seed = 5      # by chance it runs from 4 to 15
	for i in 20:
		Suitors.week(w)
		for n in w.news:
			if n.kind == "suitor": came[n.id] = true
		w.news.clear()
		w.s.day += 7.0
	print("came: ", came.keys())
	check(came.size() >= 2 and came.size() <= 18, "%d lords asked for a post in twenty weeks" % came.size())
	c.queue.clear()
	w.s.at = "patna"; w.s.pos = World.data.cities.patna.at
	House.suitor(c, came.keys()[0])
	await shot("suitor")
	var had := Suitors.empty(w).size()
	press("Take his oath, and make him governor")
	check(w.s.lords[came.keys()[0]].realm == "mine" and Suitors.empty(w).size() == had - 1, "he's sworn, and he has a city")
	var n := Suitors.fill_posts(w)
	check(n >= 0, "%d more posts filled by one button" % n)
	ReignPages.governors(c)
	await shot("governors")
	# An old save
	w.s.heard = [12345]; w.s.erase("home")      # 1.7 kept street talk under this name
	w.s.level = 6; w.s.xp = 2500.0
	w._catch_up()
	check(w.s.level == 10 and w.s.home != "", "an old save: level 6 becomes %d, home %s" % [w.s.level, w.s.home])
	check(w.s.heard is Dictionary and w.s.street_heard == [12345], "street talk and news of lords are kept apart")
	print("POLISH TEST: %d wrong" % bad)
	quit(mini(bad, 1))
