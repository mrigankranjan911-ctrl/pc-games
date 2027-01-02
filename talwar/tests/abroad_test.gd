extends SceneTree
## Trade over the edge of the map, ships, pirates and storms.
var bad := 0
func check(ok: bool, what: String) -> void:
	print("ok      " if ok else "FAILED: ", what)
	bad += int(not ok)
func fresh(home := "surat", sd := 5) -> World:
	var w := World.new()
	w.begin({name = "Veer", sex = "m", age = 23, faith = "H", samaj = "rajputs", home = home, past = "trader", face = "-", wild = 1}, sd)
	w.s.money = 60000
	return w
func _init() -> void:
	await process_frame
	var w := fresh()
	var none: Array = []
	var far: Array = []
	for a: String in Abroad.PORTS:
		if Abroad.dock(a).distance_to(World.data.cities[a].at) > 90.0: far.append(a)
		for b: String in Abroad.PORTS + Abroad.PLACES.keys().filter(func(x): return Abroad.PLACES[x].sea):
			if a != b:
				var way := Abroad.lane(a, b)
				if way.is_empty(): none.append(a + ">" + b)
	check(none.is_empty() and far.is_empty(), "every port can sail to every other, and off the map %s %s" % [none, far])
	for p in [["surat", "goa"], ["surat", "colombo"], ["colombo", "dhaka"], ["surat", "hormuz"], ["madras", "batavia"]]:
		print("        %s to %s: %.1f days" % [p[0], p[1], Abroad.sea_days(p[0], p[1])])
	for g in ["isfahan", "yarkand", "lhasa"]:
		for c in Abroad.PLACES[g].hubs:
			if Terrain.route(Abroad.PLACES[g].gate, World.data.cities[c].at).is_empty(): none.append(g + ">" + c)
	check(none.is_empty(), "and there's a road from every gate to its cities %s" % [none])
	var kinds := {far = 0, sea = 0, pirates = 0}
	for p in w.s.parties:
		kinds.far += int(p.has("far"))
		kinds.sea += int(p.get("sea", false) and p.kind == "caravan")
		kinds.pirates += int(p.get("sea", false) and p.kind == "bandits")
	check(kinds.far > 6 and kinds.sea > 5 and kinds.pirates > 0, "the roads and the sea are busy on the first day: %s" % kinds)
	# What it pays
	for home in ["surat", "kandahar", "lahore", "kathmandu", "masulipatnam", "dhaka", "leh", "delhi"]:
		for to in Abroad.PLACES:
			if Abroad.PLACES[to].sea and not Abroad.is_port(home): continue
			var t: Array = []
			for stake in [1000, 6000]:
				var g := Abroad.guess(w, home, to, stake)
				t.append("%5d -> %5d (%3d%%) %s/%s" % [stake, g.clear, 100 * g.clear / stake, g.out, g.back])
			var g := Abroad.guess(w, home, to, 1000)
			print("        %-12s %-9s %3d days, %2d%% lost   %s" % [home, to, g.days, g.risk, "   ".join(t)])
	for place in [["road", "lahore", "isfahan"], ["sea", "surat", "hormuz"], ["coast", "surat", "colombo"]]:
		var got := 0
		var home_ := 0
		var n := 0
		var took := 0.0
		for i in 3:
			var x := fresh(place[1], 30 + i)
			var ship := {}
			if place[0] == "coast": ship = Abroad.buy(x, "ghurab", place[1])
			var before: int = x.s.money
			var v := Abroad.send(x, place[1], place[2], 2500, 20, false, ship)
			var d := 0
			x.s.at = place[1]
			while x.s.ventures.has(v) and d < 400:
				x.s.till = {}
				Abroad.day(x)
				x._move_parties(1.0)
				x.s.day += 1.0
				d += 1
				if d % 5 == 0: x._clashes()
				x.s.parties = x.s.parties.filter(func(p): return p.men > 0)
			n += 1
			took += d
			got += x.s.money - before
			home_ += int(x.s.money > before)
			if place[0] == "coast" and x.s.ships.size() > 0: check(x.s.ships[0].job == "" and x.s.ships[0].port == "surat", "the ship's back in harbour")
		check(home_ > 0 and took / n < 300, "%s: %d of %d trips made money, %d rupees each on 2,500, in %d days" % [place[0], home_, n, got / n, took / n])
	# Passage, and your own ship
	w = fresh("surat", 9)
	var x := Abroad.buy(w, "ghurab", "surat")
	check(w.load_max() > 70, "her hold's yours while you're in port: %d loads" % w.load_max())
	var was: int = w.s.money
	Abroad.board(w, "surat", "colombo")
	check(Abroad.afloat(w) and w.s.money < was, "a passage to Colombo costs %d" % (was - w.s.money))
	w.go(Vector2(700, 1500))
	check(w.s.goal == "colombo", "and the captain won't be told where to go")
	w.s.parties = w.s.parties.filter(func(p): return p.kind != "bandits")
	var t := 0.0
	while Abroad.afloat(w) and t < 60.0:
		w.step(0.1)
		if w.s.path.is_empty() and Abroad.afloat(w): w.go(Vector2.ZERO, "colombo")
		t += 0.1
	check(w.s.at == "colombo" and not Abroad.afloat(w) and t < 30.0, "you land in Colombo after %.1f days" % t)
	w._go_ashore() if w.has_method("_go_ashore") else null
	w.go(World.data.cities.kandy.at, "kandy")
	check(not w.s.path.is_empty(), "and can walk to Kandy")
	w.s.pos = World.data.cities.surat.at
	w.s.at = "surat"
	w.s.path = []
	Abroad.board(w, "surat", "", x)
	w.go(Vector2(760, 1560))
	check(w.s.path.size() > 0 and w.days_to(World.data.cities.goa.at) < 30.0 and w.days_to(World.data.cities.delhi.at) == INF, "your own ship goes where you point her")
	w.go(World.data.cities.delhi.at, "delhi")
	check(w.s.goal != "delhi", "but not to Delhi")
	for i in 5: w.step(0.1)
	var hull: float = x.hull
	w.s.goods = {cotton = 20}
	Abroad._storm(w)
	check(x.hull < hull and Terrain.salt(w.s.pos), "a storm hurts her: %d to %d" % [hull, x.hull])
	x.hull = 3.0
	Abroad._storm(w)
	check(not Abroad.afloat(w) and Terrain.open(w.s.pos) and w.s.ships.is_empty() and w.s.goods.is_empty(), "and a bad one puts you on a beach %s" % w.near_text(w.s.pos))
	# Pirates find you
	w = fresh("surat", 9)
	x = Abroad.buy(w, "ganj", "surat")
	Abroad.board(w, "surat", "goa", x)
	for i in 10: w.step(0.1)
	var p := {}
	while p.is_empty(): p = Abroad.pirates(w)
	p.pos = w.s.pos + Vector2(-20, 0)
	p.men = 60
	var met := -1
	for i in 40:
		if met < 0: met = w.step(0.1)
	check(met == p.id, "pirates catch a slow ship")
	var rich := Abroad.stranger(w, "hormuz")
	was = w.s.money
	var loot := w.beaten_party(rich)
	check(loot > 500, "and a rich one's worth robbing: %d rupees, and %s" % [loot, w.s.goods])
	for sd in 3:      # a fight on deck comes to an end, and nobody's in the water
		var b := Battle.new(sd)
		b.deck = true
		b.cap = 13
		var men := func(u, k): return range(k).map(func(_i): return Army.man(u))
		b.line_up_from(men.call("rajputfoot3", 22) + men.call("firangigun3", 8), men.call("afghanfoot3", 30), {gear = {weapon = "talwar", coat = "jama"}}, 9.0)
		b.brains[b.player.id] = Brain.new(b.player, 5)
		var out := 0
		while b.winner() < 0 and b.time < 400.0:
			b.step(1.0 / 60.0)
			if int(b.time * 60.0) % 30 == 0:
				for f in b.fighters:
					out += int(absf(f.pos.x) > Deck.HALF.x + 0.5 or absf(f.pos.z) > Deck.HALF.y + 0.5)
		check(b.winner() >= 0 and out == 0, "a boarding fight, 31 against 30, is over in %d seconds, and %d went overboard" % [b.time, out])
	# A year, and saving in the middle of it all
	Abroad.send(w, "surat", "mocha", 1000, 20, true, {})
	check(w.save("user://abroad.sav"), "saved at sea")
	var y := World.new()
	y.restore("user://abroad.sav") ; print(y.s.afloat, y.s.ventures.size(), w.s.afloat)
	check(Abroad.afloat(y) and y.s.ventures.size() == 1, "and opened again at sea")
	if "x" in OS.get_cmdline_user_args(): quit(bad); return
	w = fresh("delhi", 12)
	w.s.at = "delhi"
	var t0 := Time.get_ticks_msec()
	var most := 0
	for i in 365 * 2:
		w.step(0.5)
		w.news.clear()
		most = maxi(most, w.s.parties.size())
	var seen := {}
	for q in w.s.parties:
		var k := "%s%s%s" % [q.kind, " sea" if q.get("sea", false) else "", " far" if q.has("far") else ""]
		seen[k] = seen.get(k, 0) + 1
	check(most < 220, "a year goes by in %.1f s, with at most %d parties: %s" % [(Time.get_ticks_msec() - t0) / 1000.0, most, seen])
	quit(bad)
