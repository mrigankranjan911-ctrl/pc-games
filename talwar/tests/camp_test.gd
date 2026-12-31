extends SceneTree
## The things of 1.2, without a screen: godot --headless --path . -s res://tests/camp_test.gd -- hair|camp|mood|hearts|depot|cheats
var failures := 0
var app
var c: Campaign
var w: World


func check(ok: bool, what: String) -> void:
	if not ok:
		print("  FAILED: ", what)
		failures += 1


func buttons(under: Node) -> Array:
	return under.find_children("*", "Button", true, false).filter(func(b): return not b.is_queued_for_deletion())


func press(under: Node, text: String) -> bool:
	for b in buttons(under):
		if b.text == text:
			b.pressed.emit()
			return true
	for b in buttons(under):
		if b.text.begins_with(text):
			b.pressed.emit()
			return true
	return false


func frames(n: int) -> void:
	for i in n:
		await process_frame


func start(sex := "m", home := "delhi", story := []) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	if app:
		app.queue_free()
		await frames(2)
	app = load("res://main.tscn").instantiate()
	root.add_child(app)
	await frames(2)
	app.hero = {name = "Veer", sex = sex, age = 23, faith = "H", samaj = "rajputs", home = home, past = "soldier", face = "-", wild = 1, story = story, own = Own.roll(sex, "rajputs", rng)}
	app.begin()
	await frames(2)
	c = app.campaign
	w = c.w


func _init() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args()
	for t in (a if a.size() else PackedStringArray(["hair", "camp", "mood", "hearts", "depot", "cheats"])):
		await call(t)
		print(t, " done")
	print("CAMP TESTS FAILED: %d" % failures if failures else "ALL CAMP TESTS PASSED")
	if app: app.queue_free()
	await frames(2)
	Depot.clear()
	quit(1 if failures else 0)


## Which hair and beard can be seen on somebody.
func seen(face: Node) -> String:
	var out: Array = []
	for m in face.find_children("*", "MeshInstance3D", true, false):
		if m.visible and (m.name.to_lower().contains("hair") or m.name.to_lower().contains("lock") or m.name.to_lower().contains("knot") or m.name.to_lower().contains("plait")):
			out.append(String(m.name))
	out.sort()
	return ",".join(out)


## Presses every real button, twice round, and looks at what's on the head each time.
func hair() -> void:
	for sex in ["m", "f"]:
		await start(sex)
		w.s.me.bare = true
		var names: Array = Own.LOCKS[sex].map(func(x): return x[0])
		c._barber()
		await frames(2)
		var looks := {}
		for i in names.size() * 2:
			var k := i % names.size()
			check(press(c, names[k]), "the barber has a %s" % names[k])
			await frames(1)
			check(int(w.s.me.own.locks) == k, "%s is picked" % names[k])
			var st: Array = c.find_children("*", "Studio", true, false)
			check(st.size() > 0, "he shows you your face")
			var v := seen(st[-1])
			if i < names.size(): looks[k] = v
			else: check(looks[k] == v, "%s looks the same the second time" % names[k])
		print("    ", sex, " ", looks)
		check(press(c, "Hold up"), "you can leave the chair")
		# and the same in the creator
		app.campaign.hide()
		app._new_hero()
		await frames(2)
		press(app, "A woman" if sex == "f" else "A man")
		await frames(2)
		var cr: Array = app.find_children("*", "Creator", true, false)
		if cr.is_empty():
			app._creator()
			await frames(2)
			cr = app.find_children("*", "Creator", true, false)
		check(cr.size() > 0, "the creator opens")
		if cr.is_empty(): continue
		press(cr[-1], "Your face")
		await frames(2)
		cr = app.find_children("*", "Creator", true, false)
		var got := {}
		for i in names.size() * 2:
			var k := i % names.size()
			if not press(cr[-1], names[k]):
				if i == 0: print("    creator has: ", buttons(cr[-1]).map(func(b): return b.text))
				check(false, "the creator has %s" % names[k])
				break
			await frames(1)
			var v := seen(cr[-1].find_children("*", "Studio", true, false)[-1])
			if i < names.size(): got[k] = v
			else: check(got[k] == v, "creator: %s again" % names[k])
		check(got == looks, "the creator and the barber agree: %s" % got)


func camp() -> void:
	await start()
	w.add_men("rajput", 1, 14)
	for id in ["cornelia", "juliana", "manucci"]:
		w.s.comps[id].state = "with"
	w.s.kin.gulchehra.merge({state = "wed", rides = true, love = 70.0}, true)
	for where in ["delhi", "", "village"]:
		w.s.at = where if where != "village" else World.data.villages.keys()[0]
		c.close()
		check(press(c, "Camp") or press(c, "Make camp"), "there's a camp button")
		await frames(8)
		check(c.camping(), "camp opens from '%s'" % where)
		if not c.camping(): continue
		var ids: Array = c.street.crowd.filter(func(p): return p.has_meta("comp_id")).map(func(p): return p.get_meta("comp_id"))
		for id in ["cornelia", "juliana", "manucci", "gulchehra"]:
			check(id in ids, id + " is in the camp")
		c._camp()
		await frames(1)
		check(buttons(c).any(func(b): return b.text.contains(World.data.comps.cornelia.name.split(" ")[0])), "Cornelia's on the list")
		for b in buttons(c):
			if b.text.contains(World.data.comps.cornelia.name.split(" ")[0]):
				b.pressed.emit()
				break
		await frames(1)
		check(buttons(c).size() > 1, "and there's something to say to her")
		c.close()
		c._rest_in_camp() if c.get_method_list().any(func(m): return m.name == "_rest_in_camp" and m.args.is_empty()) else null
		await frames(2)
		c.break_camp()
		await frames(2)
		check(not c.camping(), "and it's struck again")
	w.s.at = "delhi"
	w.s.sneaking = true
	c._camp()
	await frames(6)
	check(not c.camping(), "nobody camps in disguise")


func mood() -> void:
	await start()
	print("    first day: %.0f aim %.0f %s" % [w.s.morale, Mood.aim(w), Mood.word(Mood.aim(w))])
	check(Mood.aim(w) > 40.0, "an ordinary start is steady")
	for food in [["rice"], ["rice", "lentils", "ghee"], ["grain", "rice", "lentils", "ghee", "fruit", "meat", "salt", "sugar", "pepper"]]:
		for men_ in [8, 30, 60]:
			var x := World.new()
			x.begin(app.hero, 3)
			x.s.money = 90000
			x.add_men("rajput", 1, men_)
			x.s.at = ""
			x.s.goods = {}
			for d in 24 * 30:
				for g in food: x.s.goods[g] = maxi(x.s.goods.get(g, 0), 4)
				x.step(1.0 / 24.0)
			print("    %d men, 30 days on the road, %d kinds: %.0f %s" % [men_, food.size(), x.s.morale, Mood.word(x.s.morale)])
	# an old save knows nothing of the new goods
	var old: Dictionary = w.s.duplicate(true)
	for id in old.cities:
		for k in old.cities[id]:
			if old.cities[id][k] is Dictionary:
				for g in ["lentils", "ghee", "meat"]: old.cities[id][k].erase(g)
	for k in ["taste", "rested", "unpaid"]: old.erase(k)
	w.s = old
	w._catch_up()
	for i in 24 * 9: w.step(1.0 / 24.0)
	c._market("delhi")
	c._warband()
	c._mood(c.close)
	await frames(2)
	check(not Mood.reasons(w).is_empty(), "an old save carries on")


func hearts() -> void:
	for sex in ["m", "f"]:
		await start(sex, "delhi", ["ladies" if sex == "m" else "gallants"])
		check(w.has_past("hearts"), "the weakness counts")
		await start(sex)
		check(not w.has_past("hearts"), "and isn't there without it")
		w.effects("become hearts")
		check(w.has_past("hearts"), "it can be caught later")
		for e in World.data.events:
			var t: String = w.sexed(e.text + " " + " ".join(e.options.map(func(o): return " ".join(o.values().filter(func(v): return v is String)))))
			check(not t.contains("[") and not t.contains("|"), "%s has no brackets left" % e.id)


func depot() -> void:
	await start()
	c.close()
	for id in ["delhi", "agra", "delhi", World.data.villages.keys()[3], "udaipur", "goa", "delhi"]:
		w.s.at = id
		await c._walk_in(id)
		await frames(3)
		check(c.street != null and is_instance_valid(c.street), "you're in " + id)
		var t: Town = c.street.town
		var own: int = t.own_solids
		check(t.M.solids.size() >= own and own > 5, id + " has its walls")
		if World.data.cities.has(id):
			c.street.go_in("court"); await frames(2)
			c.street.go_out(); await frames(2)
			c.street.go_in("inn"); await frames(2)
			c.street.go_out(); await frames(2)
		c._leave_street()
		await frames(2)
		check(t.M.solids.size() == own, id + " is left as it was built")
		check(Depot.up.size() <= Depot.KEEP + 1, "only a few are kept")
	# changing your mind on the road
	c.set_process(false)
	Depot.clear()
	Depot.start("lahore"); await frames(3)
	Depot.start("kabul"); await frames(3)
	check(Depot.doing == "kabul" or Depot.ready("kabul"), "it builds the one you're going to now")
	await Depot.take("kabul")
	check(Depot.ready("kabul") and not Depot.ready("lahore"), "and hurries when you get there")
	Depot.start("agra"); await frames(2)
	Depot.clear()
	await frames(5)
	check(Depot.up.is_empty() and Depot.doing == "", "and can be cleared half way")


func ctrl(k: int) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = k as Key
		e.physical_keycode = k as Key
		e.ctrl_pressed = true
		e.pressed = down
		root.push_input(e)
	await frames(2)


## Ctrl+X and Ctrl+H, on the map, on a page and in a fight.
func cheats() -> void:
	await start()
	c.close()
	var had: int = w.s.money
	w.s.hp = 20.0
	await ctrl(KEY_X)
	await ctrl(KEY_H)
	check(w.s.money == had + 10000, "money on the map")
	check(w.s.hp == w.full_hp(), "health on the map")
	app.fight({mine = [], theirs = [{name = "A bandit", skill = 0.1, turban = "ffffff", gear = {weapon = "talwar", coat = "kurta", hat = "plain", head = "m1"}}], land = "plains", place = "", seed = 1, title = "", colours = [Color.RED, Color.GREEN],
		hero = {hp = 100.0, sword = 3, turban = "c8262c", name = "You", gear = {weapon = "talwar", side = "mace", shield = "hide", coat = "mail", hat = "rajput", head = "m1", horse = "marwari"}}}, func(_r): pass)
	await frames(6)
	var me: Fighter = app.scene.battle.player
	me.hp = 12.0
	me.horse.hp = 5.0
	var held: String = me.weapon.id
	await ctrl(KEY_H)
	await ctrl(KEY_X)
	check(me.hp > 95.0, "health in a fight")
	check(me.horse.hp == me.horse.kind.hp, "and the horse's")
	check(me.weapon.id == held, "Ctrl+X doesn't change your weapon")
	check(w.s.money == had + 20000, "money in a fight")
	app._end_battle()
	await frames(2)
