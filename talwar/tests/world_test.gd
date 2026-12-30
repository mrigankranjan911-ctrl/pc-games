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
	years()
	trade()
	marriage()
	saving()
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
