extends "res://tests/camp_test.gd"
## The things of 1.3, without a screen: godot --headless --path . -s res://tests/gear_test.gd -- items|garbs|shops|legends|saves

func _init() -> void:
	await process_frame
	var only := OS.get_cmdline_user_args()
	for part: String in ["items", "garbs", "shops", "legends", "saves"]:
		if only.is_empty() or part in only:
			await call(part)
	print("GEAR TESTS FAILED: %d" % failures if failures else "ALL GEAR TESTS PASSED")
	quit(1 if failures else 0)


const REAL := ["weapon", "shield", "coat", "hat", "hands", "boots", "jewel", "horse"]

func items() -> void:
	var n := 0
	var made_ := 0
	for slot in REAL:
		for id: String in Gear.TABLES[slot]:
			var d := Gear.find(slot, id)
			n += 1
			check(d.get("text", "") != "" and d.name != "", "%s has words" % id)
			if d.has("legend"):
				check(Legends.all.has(id) and Legends.all[id].slot == slot, "%s has a story" % id)
				continue
			check(id == "none" or World.CRAFTS.values().any(func(c_): return c_.any(func(k): return Gear.sold(d, k))), "%s is sold somewhere" % id)
			for q: String in Gear.QUALITY[Gear.grade(d)]:
				var x := Gear.find(slot, id + ":" + q)
				made_ += 1
				check(x.name != d.name and x.price > 0 and x.slot == slot, "%s:%s is a thing" % [id, q])
				var changed := false
				for k in ["hurt", "slow", "through", "arrows", "hp", "armour", "weight", "charm", "awe", "top", "turn", "load", "aim"]:
					changed = changed or x.get(k) != d.get(k)
				check(changed or q in ["stained", "faded", "flawed"], "%s:%s is different" % [id, q])
				if x.has("armour"):
					check(x.armour <= 0.68, "%s:%s doesn't stop everything" % [id, q])
	print("  %d things, and %d more with a quality" % [n, made_])
	check(n >= 100, "more than a hundred things")
	check(Legends.all.size() >= 31, "%d legends" % Legends.all.size())
	# A sharp one hits harder, and a soldier can carry anything
	var a := Fighter.new()
	a.equip({weapon = "talwar:sharp", shield = "hide:cracked", coat = "mail:master", hat = "helmet:lordly", hands = "dastana", boots = "greaves", horse = "marwari:champion"})
	check(a.weapon.hurt[0] > 27 and a.shield_hp < 130 and a.armour > 0.45 and a.horse.kind.top > 9.2, "quality reaches the fight")
	var b := Fighter.new()
	b.equip({weapon = "bow", hands = "zihgir"})
	var c_ := Fighter.new()
	c_.equip({weapon = "bow"})
	check(b.windup() < c_.windup(), "a thumb ring draws the bow quicker")


func garbs() -> void:
	await start()
	var base := w.charm()
	check(w.court().coat == "jama", "everyone owns one good robe")
	for x in [["coat", "kimkhwab:imperial"], ["hat", "kalgi"], ["jewel", "emerald"], ["jewel2", "sarpech"], ["boots", "mojari"], ["hands", "zihgir"], ["weapon", "khanjar"]]:
		w.wear(x[0], x[1], "court")
	print("  charm %d, Charisma %d to %d" % [w.charm_worn().n, base, w.charm()])
	check(w.charm() >= base + 4, "silk and emeralds are worth something")
	var cold := w.power()
	for x in [["weapon", "tabarzin"], ["coat", "plate:lordly"], ["hat", "plumed"], ["hands", "giltarm"], ["boots", "mailboots"], ["jewel", "tigerclaw"], ["horse", "iraqi"]]:
		w.wear(x[0], x[1])
	print("  awe %d, power %.1f to %.1f" % [w.awe_worn().n, cold, w.power()])
	check(w.awe() > 0.03 and w.awe() <= 0.08 and w.power() > cold, "armour and feathers are worth something")
	check(c._my_gear(true).coat == "plate:lordly" and c._my_gear().coat == "kimkhwab:imperial", "armour for a fight, silk for talking")
	w.s.garb = "war"
	check(c._my_gear().coat == "plate:lordly", "unless you'd rather go armed")
	w.s.garb = "court"
	w.s.bag = [["weapon", "katar"], ["coat", "muslin"], ["jewel", "mala"], ["shield", "naga"], ["hat", "helmet"]]
	c._bag()
	await frames(3)
	check(press(c.host, "Courtier"), "a robe goes on with a click")
	await frames(2)
	check(w.court().coat == "muslin" and ["coat", "kimkhwab:imperial"] in w.s.bag, "and the old one's in the bag")
	check(press(c.host, "At court") and w.court().weapon == "katar", "a katar in the sash")
	check(not Gear.courtly("hat", "helmet") and not Gear.courtly("coat", "plate"), "no helmets in the throne room")
	await frames(2)
	press(c.host, "Legends you've heard of")
	await frames(2)
	check(press(c.host, "Back"), "and back")


func shops() -> void:
	await start()
	var seen := {}
	var ranks := {}
	for id: String in World.data.cities:
		var most := 0
		for week in 30:
			w.s.day = World.START + week * 7
			var stock := w.armoury(id)
			most = maxi(most, stock.size())
			for x in stock:
				seen[x[0] + "/" + Gear.base(x[1])] = true
				ranks[Gear.find(x[0], x[1]).rank] = ranks.get(Gear.find(x[0], x[1]).rank, 0) + 1
				check(not Gear.find(x[0], x[1]).has("legend"), "no legends in a shop")
		check(most >= 12, "%s has things to sell (%d)" % [id, most])
	var never: Array = []
	for slot in REAL:
		for id in Gear.TABLES[slot]:
			if not Gear.TABLES[slot][id].has("legend") and id != "none" and not seen.has(slot + "/" + id):
				never.append(id)
	print("  by quality: ", ranks, "  never seen: ", never)
	check(never.is_empty(), "everything turns up somewhere")
	w.s.money = 90000
	for tab in ["weapon", "shield", "coat", "hat", "hands", "boots", "jewel", "horse", "sell"]:
		for to in ["war", "court", ""]:
			c.garb_for = to
			c._armoury("delhi", tab)
			await frames(1)
			for b in buttons(c.host):
				if b.text.begins_with("Buy for") and not b.disabled:
					b.pressed.emit()
					break
			await frames(1)
	check(w.s.bag.size() > 5, "buying fills the bag")
	c._bag()
	await frames(2)
	c._armoury("delhi", "sell")
	await frames(1)
	var had: int = w.s.money
	check(press(c.host, "Sell for") and w.s.money > had, "and selling empties it")
	var found := {}
	for i in 60:
		for x in w.loot(w.their_line("turk", 20, 2.0, "A chief")):
			found[Gear.find(x[0], x[1]).rank] = found.get(Gear.find(x[0], x[1]).rank, 0) + 1
	print("  loot by quality: ", found)


func legends() -> void:
	await start()
	w.s.money = 5000
	for i in Legends.all.size():
		w.s.told = -99
		w.s.money = 5000
		check(Legends.may_ask(w), "he'll talk for a drink")
		Legends.ask(c, "agra", c._people.bind("agra"))
		await frames(1)
	check(Legends.next_story(w, "agra") == "", "he runs out")
	for id: String in Legends.all:
		var l: Dictionary = Legends.all[id]
		for way: Dictionary in l.ways:
			var a: Array = way.takes
			w.s.money = 9000
			w.s.hp = 100.0
			match a[0]:
				"lord":
					check(not Legends.may(w, way)[0], "%s: strangers can't" % id)
					w.s.lords[a[1]].rel = 80
				"samaj": w.s.samaj[a[1]] = 90
				"hold": w.s.cities[a[1]].realm = "mine"
				"crown": w.s.emperor = true
				"skill":
					var m := Legends.may(w, way)
					check(m[2] >= 5 and m[2] <= 95, "%s: the odds are there to see" % id)
			check(Legends.may(w, way)[0], "%s: %s can be done" % [id, a[0]])
			w.effects(way.undoes)
			Legends.visit(c, id)
			await frames(1)
			if a[0] in ["duel", "fight"]:
				c.fight = {why = "legend", legend = id, way = way, men = 1, q = 1.0}
				c._settle({won = true, comps = [], fallen = {}, kills = 1, hp = 60.0})
				await frames(1)
				press(c.host, "Go on")
			else:
				Legends._try(c, id, way, -1)
			await frames(1)
			check(Legends.state(w, id).won and [l.slot, id] in w.s.bag, "%s: won by %s" % [id, a[0]])
			w.s.bag = []
			Legends.state(w, id).won = false
			c.fight = {}
			w.s.emperor = false
		Legends.state(w, id).won = true
	Legends.page(c, c._bag)
	await frames(2)
	var st := Legends.state(w, "raktapaan")
	st.won = false
	c.fight = {why = "legend", legend = "raktapaan", way = Legends.all.raktapaan.ways[0], men = 1, q = 3.0}
	c._settle({won = false, comps = [], fallen = {}, kills = 0, hp = 10.0})
	await frames(1)
	check(not st.won and st.rest > w.s.day, "lose, and you have to wait")


func saves() -> void:
	await start()
	for k in ["court", "garb", "legends", "bought", "told"]:
		w.s.erase(k)
	w.s.gear = {weapon = "damascus", side = "", shield = "steel", coat = "plate", hat = "helmet", horse = "arabi"}
	w.s.bag = [["coat", "mail"], ["weapon", "spear"]]
	c._bag()
	await frames(2)
	c._you()
	await frames(2)
	c._armoury("agra", "jewel")
	await frames(2)
	check(w.court().hat == "plain" and w.awe_worn().n > 0 and w.power() > 0, "a save from 1.2 still opens")
	w.wear("jewel", "taviz")
	check(w.full_hp() > 100.0, "a taviz helps")
	check(w.save("user://gear_test.sav"), "saved")
