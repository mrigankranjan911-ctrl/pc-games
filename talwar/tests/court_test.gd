extends SceneTree
## Courting, driven through the real pages by pressing their buttons.
## godot --headless --path . -s res://tests/court_test.gd            rules and every button
## ... -s res://tests/court_test.gd -- folder                        and pictures (needs a screen)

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


func press(starts: String) -> bool:
	for b in buttons():
		if b.text.begins_with(starts):
			b.pressed.emit()
			return true
	return false


func shot(what: String) -> void:
	if dir == "":
		return
	for i in 3:
		await process_frame
	RenderingServer.render_loop_enabled = true
	for i in 2:
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [dir, what])
	RenderingServer.render_loop_enabled = false


func start(over := {}) -> World:
	if game.campaign:
		game.campaign.free()
		game.campaign = null
	var h := {name = "Veer Singh", sex = "m", age = 23, faith = "H", samaj = "rajputs", home = "delhi", past = "soldier", face = "-", wild = 1}
	h.merge(over, true)
	game.hero = h
	game.begin()
	c = game.campaign
	c.w.s.money = 5000
	return c.w


## Somebody who reads the hearts: the button with the most, else the first.
func best() -> void:
	var all := buttons()
	var pick: Button = all[0]
	var most := -1
	for b in all:
		var n: int = 0 if b.icon == null else {"ic_heart.png": 1, "ic_heart2.png": 2, "ic_no.png": -2}.get(b.icon.resource_path.get_file(), 0)
		if n > most:
			most = n
			pick = b
	pick.pressed.emit()


func _init() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args()
	dir = a[0] if not a.is_empty() else ""
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	RenderingServer.render_loop_enabled = false
	game.janta = false
	game.hints = true
	seed(5)
	# Every line has its he or she filled in, whoever it's said to
	var w := start()
	for id in ["hansa", "mankuwar"]:
		for k in Courting.places:
			check(not "{" in Courting.fill(w, id, Courting.places[k].opens), "words filled in: " + k)
		for k in Courting.beats:
			for b in Courting.beats[k]:
				check(b.picks.size() == 3, "three answers: " + b.says.left(30))
				for x in [b.says] + b.picks.map(func(p): return p.text + p.good + p.bad):
					check(not "{" in Courting.fill(w, id, x), "words filled in: " + x.left(40))
				for p in b.picks:
					check(Courting.TONES.has(p.tone), "a known tone: " + p.tone)
		for g in Courting.GIFTS:
			check(not "{" in Courting.fill(w, id, Courting.GIFTS[g][0] + Courting.GIFTS[g][3]), "words filled in: " + g)
	# Everybody has something they like to hear, a poem and a present
	for id in World.data.kin.keys() + World.data.comps.keys():
		check(Courting.tastes(id).values().any(func(v): return v >= 1), "likes something: " + id)
		check(Courting.GIFTS.values().any(func(g): return g[2] == w.person(id).likes), "a present for " + id)
		check(Courting.poems.values().any(func(p): return p.about == Courting.poem_taste(id)), "a poem for " + id)
	for city in World.data.cities:
		w.s.poems = ["lamp"]
		var got := {}
		for i in Courting.poems.size() - 1:
			got[Courting.lesson(w, city)] = true
			w.s.poems.append(Courting.lesson(w, city))
		check(got.size() == Courting.poems.size() - 1 and Courting.lesson(w, city) == "", "every poem can be learnt in " + city)
	# The page for a town, and one of the relatives there
	w = start()
	var hers := Courting.hopes(w).filter(func(id): return w.s.kin.has(id) and Courting.near(w, id))
	var who: String = hers[0] if not hers.is_empty() else "hansa"
	Courting.page(c, c.close, "delhi")
	await shot("1_here")
	Courting.page(c, c.close)
	await shot("2_hearts")
	# Living beside each: how long does it take, reading the hearts and not?
	for reads in [true, false]:
		var line := ""
		for id in ["hansa", "jamuna", "sharika", "cornelia", "ganga"]:
			w = start({samaj = "marathas"})
			var is_comp: bool = w.s.comps.has(id)
			var open := func():
				if is_comp: c._my_companion(id)
				else: c.kin(id, c.close)
			if is_comp:
				w.s.comps[id].state = "with"
				w.s.comps[id].since = w.s.day
			w.s.poems = ["lamp", "banks", "mule", "gate", "potter", "mango"]
			var day := 0
			var reached := {}
			while day < 90 and reached.size() < 3:
				for step: String in ["Sit and talk", "Ask ", "Give a present", "Recite a poem"]:
					open.call()
					if not press(step):
						continue
					for i in 12:
						if words().contains("Next:") or buttons().is_empty() or not c.open:
							break
						if reads: best()
						else:
							var b := buttons()
							b[randi() % b.size()].pressed.emit()
				w.s.day += 1.0
				day += 1
				for at in [40, 60, 85]:
					if w.heart(id) >= at and not reached.has(at):
						reached[at] = day
			line += "%s %s   " % [id, reached]
			if reads:
				check(reached.has(60), "%s is in love within 90 days" % id)
		print("days to 40, 60 and 85, %s: %s" % ["reading the hearts" if reads else "answering at random", line])
	# Nights
	w = start()
	w.s.kin[who].love = 30.0
	c.kin(who, c.close)
	check(not buttons().any(func(b): return b.text == "Spend the night"), "not before she's in love")
	await shot("3_her_page")
	w.s.kin.padmini.love = 72.0
	var night := func(id: String) -> bool:
		c.kin(id, c.close)
		return buttons().any(func(b): return b.text == "Spend the night")
	check(night.call("padmini"), "she's in love, so you can stay")
	w.s.kin.hansa.love = 90.0
	check(not night.call("hansa"), "Hansa cares for honour, so not before a wedding")
	w.s.kin.hansa.state = "wed"
	w.s.kin.hansa.rides = true
	c._my_love("hansa")
	check(press("Spend the night"), "but a wife can ask you in")
	await shot("4_night")
	c._my_love("hansa")
	check(not buttons().any(func(b): return b.text == "Spend the night"), "once in three days")
	w.s.comps.cornelia.state = "with"
	w.s.comps.cornelia.love = 70.0
	c._my_companion("cornelia")
	check(buttons().any(func(b): return b.text == "Spend the night"), "and somebody who rides with you")
	await shot("5_cornelia")
	game.janta = true
	c._my_companion("cornelia")
	check(not c.page.find_children("*", "Button", true, false).any(func(b): return b.text == "Spend the night" or b.text.contains("tent")), "the janta version leaves nights out")
	c._my_love("hansa")
	check(not c.page.find_children("*", "Button", true, false).any(func(b): return b.text == "Spend the night"), "for wives as well")
	game.janta = false
	# Pictures of a meeting
	w.s.kin.padmini.meet = -99.0
	Courting.pick_place(c, "padmini", c.close)
	await shot("6_where")
	Courting.meet(c, "padmini", "garden", c.close)
	await shot("7_garden")
	press("Go on")
	await shot("8_moment")
	best()
	await shot("9_answer")
	Courting._goodbye(c, "padmini", Courting.places.garden, c.close)
	await shot("10_goodbye")
	Courting.gifts(c, "padmini", c.close)
	await shot("11_gifts")
	Courting.recite(c, "padmini", c.close)
	await shot("12_poems")
	# An old save has none of the new things in it
	w = start()
	w.s.erase("poems")
	w.s.samaj.erase("nayaks")
	w.save("user://court_test.sav")
	check(w.restore("user://court_test.sav") and w.s.samaj.has("nayaks"), "an old save learns the new communities")
	Courting.page(c, c.close)
	print("COURTING TESTS FAILED: %d" % bad if bad else "ALL COURTING TESTS PASSED")
	quit(1 if bad else 0)
