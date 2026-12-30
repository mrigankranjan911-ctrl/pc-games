extends SceneTree
## Runs the campaign for three years without a screen: godot --headless --path talwar -s res://tests/world_test.gd

var failures := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		printerr("FAILED: " + what)


static func hero(over := {}) -> Dictionary:
	var h := {name = "Test", sex = "m", age = 25, faith = "H", samaj = "jats", home = "agra", past = "soldier", face = "", wild = 1}
	h.merge(over, true)
	return h


func _init() -> void:
	World.load_data()
	for t in ["cities", "villages", "lords", "kin", "comps"]:
		print("  ", t, " ", World.data[t].size())
	check(World.data.comps.values().filter(func(c): return c.sex == "f").size() == 20, "twenty women companions")
	for v in World.data.villages.values():
		check(World.land_code(v.at) != 0, v.id + " is on land")
	for a in ["kabul", "dhaka", "madurai", "surat"]:
		for b in World.data.cities:
			var from: Vector2 = World.data.cities[a].at
			for p in World.route(from, World.data.cities[b].at):
				check((p as Vector2).is_finite(), "routes are finite")
	var only := OS.get_cmdline_user_args()
	for part: String in ["years", "trade", "marriage", "saving", "talking"]:
		if only.is_empty() or part in only:
			call(part)
	print("WORLD TESTS FAILED: %d" % failures if failures else "ALL WORLD TESTS PASSED")
	quit(1 if failures else 0)


func years() -> void:
	for sd in 3:
		var w := World.new()
		w.begin(hero(), sd + 1)
		w.s.at = "agra"
		var t0 := Time.get_ticks_msec()
		var worst := 0
		var owners := {}
		for i in 1095 * 4:
			var t1 := Time.get_ticks_usec()
			w.step(0.25)
			worst = maxi(worst, Time.get_ticks_usec() - t1)
			w.s.money = 500
		for c in w.s.cities:
			owners[w.s.cities[c].realm] = owners.get(w.s.cities[c].realm, 0) + 1
			for g in w.s.cities[c].mult:
				check(w.s.cities[c].mult[g] >= 0.34 and w.s.cities[c].mult[g] < 3.3, "prices stay sane")
		var falls := w.news.filter(func(n): return n.kind == "news" and "has fallen" in n.text).size()
		print("  three years, seed %d: %d cities changed hands, %d wars now, %d parties, %.0f s, worst step %.1f ms" % [sd, falls, w.s.wars.size(), w.s.parties.size(), (Time.get_ticks_msec() - t0) / 1000.0, worst / 1000.0])
		print("    ", owners)
		check(falls > 0 and falls < 90, "the map changes, but not every week")
		check(owners.size() >= 3, "no realm eats everything in three years")


## A plain trader following the best rumour should live, but not get rich at once.
func trade() -> void:
	var w := World.new()
	w.begin(hero({past = "trader"}), 5)
	w.s.troops.clear()
	w.add_men("hindustani", 0, 4)
	var at := "agra"
	for trip in 12:
		var top := 0.0
		var g := ""
		var to := ""
		for c in w.s.cities:
			var gap: float = World.data.cities[at].at.distance_to(World.data.cities[c].at)
			if c == at or gap > 420: continue
			for x in World.data.goods:
				var gain: float = (w.price(c, x, false) - w.price(at, x, true)) * minf(w.load_max() - 2, w.s.money / w.price(at, x, true)) / gap
				if gain > top:
					top = gain; g = x; to = c
		if to == "": break
		while w.s.goods.get("grain", 0) < 2: w.buy(at, "grain")
		while w.load_now() < w.load_max() and w.buy(at, g): pass
		w.go(World.data.cities[to].at, to)
		for i in 400:
			w.step(0.25)
			if w.s.at == to: break
		check(w.s.at == to, "reaches " + to)
		while g != "grain" and w.sell(to, g): pass
		at = to
	print("  a trader has %d rupees after 12 trips and %d days, starting from 750" % [w.s.money, int(w.s.day)])
	check(w.s.money > 900 and w.s.money < 20000, "trade pays, within reason")


func marriage() -> void:
	var w := World.new()
	w.begin(hero(), 2)
	check(w.marriage_bar("gulchehra") != "", "a Hindu can't marry a Muslim")
	check(w.marriage_bar("chandravati") == "", "a Hindu can marry a Hindu")
	check(w.marriage_bar("hemlata") == "", "or a Jain")
	for id in ["chandravati", "padmini", "hansa", "kesar", "charumati"]:
		w.s.kin[id].state = "wed"
	check(w.marriage_bar("rupmati") == "", "and as many as he likes")
	w.begin(hero({faith = "M", samaj = "sayyids"}), 2)
	check(w.marriage_bar("chandravati") == "" and w.marriage_bar("gulchehra") == "", "a Muslim can marry into any faith")
	for id in ["chandravati", "padmini", "hansa", "kesar"]:
		w.s.kin[id].state = "wed"
	check(w.marriage_bar("gulchehra") != "", "but only four")
	w.begin(hero({faith = "X", samaj = "firangis"}), 2)
	w.s.kin.padmini.state = "wed"
	check(w.marriage_bar("hansa") != "", "a Christian marries once")
	w.begin(hero({sex = "f"}), 2)
	check(w.may_court("mankuwar") and not w.may_court("chandravati"), "a woman courts the men")
	w.begin(hero(), 2)
	w.s.kin.hansa.love = 90
	w.take_lover("hansa")
	check(w.s.lords.rajsingh.rel < -30, "her house takes it badly")
	w.begin(hero(), 2)
	w.s.emperor = true
	w.take_lover("hansa")
	check(w.s.lords.rajsingh.rel >= 0, "unless you're emperor")


func saving() -> void:
	var w := World.new()
	w.begin(hero(), 3)
	for i in 40: w.step(0.5)
	check(w.save("user://test.sav"), "saves")
	var o := World.new()
	check(o.restore("user://test.sav") and str(o.s) == str(w.s), "loads the same world back")
	DirAccess.remove_absolute("user://test.sav")


## Every conversation is well formed, comes at the right time, and every promise can be kept.
func talking() -> void:
	for t in World.data.talks:
		var at: String = t.who + "/" + t.moment
		check(World.data.comps.has(t.who) or World.data.kin.has(t.who), at + " is somebody")
		check(t.says != "" and t.picks.size() >= 3, at + " has words and choices")
		for k in t.picks:
			check(k[1] != "" and k[2] != "", at + " answers everything")
			for c: String in k[3].split(",", false):
				var a := c.strip_edges().split(" ")
				check(a[0] in ["like", "love", "learn", "quest", "leave", "goto"], at + " changes: " + c)
				check(a[0] != "quest" or World.data.promises.has(a[1]), at + " promise: " + c)
	var w := World.new()
	w.begin(hero(), 5)
	w.s.money = 9999
	var had: Array = w.s.get_or_add("talked", [])
	for id in World.data.people:
		var st: Dictionary = w.s.comps[id]
		check(w.next_talk(id).get("moment", "") == "stranger", id + " starts as a stranger")
		had.append(id + "/stranger")
		check(w.next_talk(id).is_empty(), id + " says no more until hired")
		st.state = "with"
		st.since = w.s.day
		st.like = 60.0
		var order: Array = []
		for d in 60:
			w.s.day += 5
			var t := w.next_talk(id)
			if not t.is_empty():
				order.append(t.moment)
				had.append(id + "/" + t.moment)
		check(order.slice(0, 1) == ["road1"] and "quarrel" in order and not "parting" in order, "%s talks in a sensible order and doesn't leave a friend: %s" % [id, order])
		st.love = 60.0
		if w.may_court(id):
			check(not w.next_talk(id).is_empty() or "love3" in order or "love1" in order or not w.camp_talk(id).is_empty(), id + " has love talks")
		check(w.camp_talk(id).is_empty() == (World.data.people[id].wed == "no"), id + " and the camp")
		st.state = ""
	for n in World.data.promises:
		var q := w.promise(n, "moti")
		if q.kind == "goods":
			w.s.goods[q.good] = q.n
		if q.kind == "fight":
			w.beaten_party(w.party(q.gang))
			check(not q in w.s.quests, n + " is kept by winning")
		else:
			check(w.promise_met(q, "delhi" if q.kind == "city" else "najafgarh"), n + " can be kept")
			check(w.promise_kept(q) != "", n + " ends in words")
	check(w.s.quests.is_empty(), "no promises left over")
