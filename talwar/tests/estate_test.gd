extends SceneTree
## The economy. godot --headless --path . -s res://tests/estate_test.gd -- [rules|prices|shops|vans|lands|old]

var bad := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		bad += 1
		printerr("FAILED: " + what)


func begin(sd := 3, over := {}) -> World:
	var w := World.new()
	var h := {name = "Veer", sex = "m", age = 23, faith = "H", samaj = "rajputs", home = "agra", past = "soldier", face = "-", wild = 1}
	h.merge(over, true)
	w.begin(h, sd)
	w.s.at = "agra"
	return w


func run(w: World, days: int, purse := -1) -> void:
	for i in days * 2:
		w.step(0.5)
		w.s.goods.grain = 5
		if purse >= 0:
			w.s.money = purse


func _init() -> void:
	var only := OS.get_cmdline_user_args()
	for part in ["rules", "prices", "shops", "vans", "lands", "old"]:
		if only.is_empty() or part in only:
			call(part)
	print("ESTATE TESTS FAILED: %d" % bad if bad else "ALL ESTATE TESTS PASSED")
	quit(1 if bad else 0)


func rules() -> void:
	for t in [Estate.VILLAGE, Estate.CITY]:
		for id in t:
			check(t[id].size() == 6 and t[id][5] is Dictionary, "a whole entry: " + id)
	for id in Estate.VILLAGE:
		for x in Estate.VILLAGE[id][5].get("safe", []):
			check(World.TROUBLE.has(x), "a real trouble: " + x)
	var w := begin()
	for id in Estate.SHOPS:
		check(World.data.goods.has(Estate.SHOPS[id][2]), "a real good: " + id)
		check(World.data.cities.keys().any(func(c): return Estate.shop_fits(id, c)), "fits somewhere: " + id)


## Three years: does the land stay alive, and do goods still cost different things in different places?
func prices() -> void:
	for sd in 2:
		var w := begin(sd + 1)
		var line := ""
		for y in 3:
			run(w, 365, 500)
			var spread := 0.0
			for g in World.data.goods:
				var all: Array = w.s.cities.values().map(func(c): return c.mult[g])
				spread += all.max() / all.min()
			var rich: Array = w.s.cities.values().map(func(c): return c.wealth)
			var vill: Array = w.s.villages.values().map(func(v): return v.wealth)
			var trade: Array = w.s.cities.values().map(func(c): return c.trade)
			var built := 0
			for c in w.s.cities.values(): built += c.built.size()
			var mean := func(a: Array) -> float: return a.reduce(func(x, y2): return x + y2, 0.0) / a.size()
			line += "  y%d: spread x%.1f, cities %d (%d-%d), villages %d (%d-%d), trade %.1f, built %d\n" % [y + 1, spread / World.data.goods.size(), mean.call(rich), rich.min(), rich.max(), mean.call(vill), vill.min(), vill.max(), mean.call(trade), built]
			check(mean.call(rich) > 25 and mean.call(rich) < 75, "cities neither starve nor all grow rich")
			check(spread / World.data.goods.size() > 1.8, "it's still worth carrying things")
		print("seed %d\n%s" % [sd + 1, line])


func shops() -> void:
	var w := begin()
	var worth := {}
	for c in World.data.cities:
		var top := ""
		for k in Estate.SHOPS:
			if Estate.shop_fits(k, c) and (top == "" or Estate.shop_earns(w, c, k) * 100 / Estate.SHOPS[k][1] > Estate.shop_earns(w, c, top) * 100 / Estate.SHOPS[top][1]):
				top = k
		worth[c] = [top, Estate.shop_earns(w, c, top), Estate.SHOPS[top][1]]
	var weeks: Array = worth.values().map(func(x): return x[2] / maxf(1.0, x[1]))
	weeks.sort()
	print("best shop in each city pays for itself in %.0f to %.0f weeks, middling %.0f: %s" % [weeks[0], weeks[-1], weeks[13], worth])
	check(weeks[0] > 4.0 and weeks[13] < 26.0, "a workshop's worth having, and isn't a gold mine")


func vans() -> void:
	var clear: Array = []
	var gone := 0
	var trips := 0
	for sd in 8:
		var w := begin(sd + 1)
		w.s.money = 2000
		var best := ""
		var top := 0.0
		for c in World.data.cities:
			if c == "agra" or w.hostile(w.s.cities[c].realm): continue
			var g := Estate.van_guess(w, "agra", c)
			var v: float = g.clear / float(g.days * 2) if g.days < 25 else 0.0
			if v > top:
				top = v
				best = c
		var guess := Estate.van_guess(w, "agra", best)
		var van := Estate.new_van(w, "agra", best, 8 if sd % 2 == 0 else 14)
		for i in 180 * 2:
			w.step(0.5)
			w.s.goods.grain = 5
			w.s.money = maxi(w.s.money, 300)
			if w.s.vans.is_empty(): break
		if w.s.vans.is_empty(): gone += 1
		if w.s.vans.is_empty(): print("  robbed with %d guards after %d days" % [van.guards, w.s.day - van.since])
		trips += van.trips
		var weeks: float = (w.s.day - van.since) / 7.0
		clear.append(roundi(van.made / weeks) - Estate.van_wage(van))
		if sd < 3: print("  agra-%s guess %s, %d trips in %d weeks, %d a week after wages%s" % [best, guess, van.trips, weeks, clear[-1], ", robbed" if w.s.vans.is_empty() else ""])
	print("own caravans clear %s a week; %d of 8 were robbed in half a year" % [clear, gone])
	check(trips > 16, "they get there")
	var sum: float = clear.reduce(func(a, b): return a + b, 0.0) / clear.size()
	check(sum > 25.0 and sum < 160.0, "a caravan pays, within reason: %d" % sum)
	check(gone <= 5, "eight guards see most of them home")


## A village of your own, built up from nothing.
func lands() -> void:
	var w := begin()
	w.s.fiefs.append("sikandra")
	w.s.villages.sikandra.trouble = "none"
	var r0 := Estate.rent(w, "sikandra")
	w.s.money = 9000
	for b in Estate.VILLAGE:
		var had: int = w.s.money
		Estate.start(w, "sikandra", b)
		check(w.s.money < had, "it costs money")
		run(w, Estate.VILLAGE[b][2] + 1)
		check(Estate.has(w.s.villages.sikandra, b), "finished: " + b)
	run(w, 120)
	var r1 := Estate.rent(w, "sikandra")
	print("rent of a village: %d a week as it comes, %d with everything built (wealth %d)" % [r0, r1, w.s.villages.sikandra.wealth])
	check(r1 > r0 * 1.8 and r1 < r0 * 5.0, "building pays, slowly")
	w.s.villages.sikandra.tax = 2
	var was: float = w.s.villages.sikandra.rel
	for i in 29:       # Agra can change hands in a war, and its villages with it: hold on to this one
		run(w, 7)
		if not "sikandra" in w.s.fiefs: w.s.fiefs.append("sikandra")
	print("squeezed: likes you %d, was %d; wealth %d" % [w.s.villages.sikandra.rel, was, w.s.villages.sikandra.wealth])
	check(w.s.villages.sikandra.rel < was - 15, "squeezing them shows")
	# Farming taxes for a year
	var cost := Estate.lease_cost(w, "bateshwar")
	w.s.leases.bateshwar = w.s.day + 365.0
	print("a year of %s's taxes costs %d and brings about %d" % ["bateshwar", cost, Estate.rent(w, "bateshwar") * 52])
	run(w, 370)
	check(not w.s.leases.has("bateshwar"), "a farm of taxes ends")
	check(w.s.ledger.size() > 1, "the accounts are written up")
	# A city of your own
	w = begin(4)
	w.s.money = 20000
	w.found("Mine", "agra")
	var i0 := Reign.income(w)
	for b in ["sarai", "bazaar", "canal", "karkhana", "mint", "walls"]:
		var full: int = w.s.cities.agra.full
		Estate.start(w, "agra", b)
		for i in Estate.CITY[b][2] * 2 + 2:
			w.step(0.5)
			w.s.cities.agra.realm = "mine"
			w.s.money = 9000
			w.s.goods.grain = 5
		if b == "walls": check(w.s.cities.agra.full > full, "higher walls hold more men")
	print("a city: %d a week at first, %d with six things built (wealth %d, standing %d)" % [i0, Reign.income(w), w.s.cities.agra.wealth, w.s.reign.standing])
	print(w.s.reign.laws, w.s.cities.agra, Estate.city_times(w, "agra"), " ", Estate.cities_weekly(w), Reign.mine(w), w.s.reign.gov)
	check(Reign.income(w) > i0 * 1.5, "a city that's built up pays")


func old() -> void:
	var w := begin()
	for id in w.s.cities:
		for k in ["wealth", "built", "work", "trade"]: w.s.cities[id].erase(k)
	for id in w.s.villages:
		for k in ["wealth", "built", "work", "tax"]: w.s.villages[id].erase(k)
	for k in ["shops", "vans", "leases", "debt", "ledger", "till", "next_van"]: w.s.erase(k)
	w.save("user://estate_test.sav")
	check(w.restore("user://estate_test.sav"), "an old save opens")
	run(w, 30)
	check(w.s.cities.agra.wealth > 10, "and has an economy")
