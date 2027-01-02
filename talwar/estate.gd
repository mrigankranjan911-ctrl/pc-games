class_name Estate
extends RefCounted
## The economy: how rich places are, what you can build there, workshops, caravans, loans. Rules only.
## Kept in the save: cities and villages have wealth (0 to 100), built ([ids]), work ({id, until}) and, for cities, trade (loads brought lately).
## s.shops {city: {kind, made}}, s.vans [{...}], s.leases {village: until}, s.debt, s.ledger [[what, rupees]], s.till {what: rupees} since the last pay day.

## id: [name, rupees, days, what it does, wealth, extras]
const VILLAGE := {
	well = ["A stepwell", 120, 15, "Water in a dry year. The village grows richer, and drought can't touch it", 8, {safe = ["drought"], rel = 6}],
	tower = ["A watchtower, and spears for ten men", 180, 15, "Bandits, pirates and tigers go somewhere else", 6, {safe = ["bandits", "pirates", "tiger"], rel = 4}],
	granary = ["A granary", 170, 20, "A flood doesn't mean a hungry year. Two loads of grain are put by for you every week, up to six", 6, {safe = ["flood"], rel = 5}],
	road = ["A raised road to the city", 260, 25, "Rents come in whole, and the city's market feels it", 10, {rent = 0.12, city = 3}],
	mill = ["A workshop for what they make", 380, 30, "Two more loads go to market every week, and the money's yours", 6, {makes = 2}],
	school = ["A school, with a teacher who's paid", 240, 25, "Fewer feuds and debts, and people remember who built it", 8, {safe = ["feud", "debt", "tax"], rel = 10, renown = 4}],
	healer = ["A healer's house", 210, 20, "Fever goes round the village, not through it. Your wounded mend faster too", 6, {safe = ["sick"], rel = 8, mend = 6}],
	house = ["A house of your own", 520, 40, "Rents are up by a tenth, and your name's worth more", 4, {rent = 0.10, renown = 12}],
}
const CITY := {
	sarai = ["A great caravanserai", 700, 30, "More caravans stop here, and they stay a night longer", 10, {draw = 2.0}],
	bazaar = ["A covered bazaar", 950, 40, "A quarter more from the tolls", 10, {tolls = 0.25}],
	canal = ["A canal and waterworks", 1100, 50, "The city can grow, and so can its villages", 12, {villages = 5}],
	karkhana = ["A royal workshop", 1200, 45, "Four loads of the city's best goods go to market every week, for you. Its armourers do finer work", 8, {makes = 4, craft = 0.6}],
	mint = ["A mint", 1500, 55, "90 rupees a week, and your name in everybody's purse", 5, {weekly = 90, standing = 3}],
	walls = ["Higher walls", 1000, 50, "A quarter more men can hold them", 0, {walls = 0.25}],
	stores = ["Siege granaries", 600, 25, "Bread stays cheap in a bad year, and the garrison fills up twice as fast", 4, {fill = 2.0}],
	hospital = ["A hospital", 650, 30, "Six physicians and a garden of herbs. People like you for it", 6, {standing = 4, mend = 10}],
	college = ["A college, and a roof to watch the stars from", 900, 45, "The learned come from all over to disagree with each other", 6, {standing = 5, renown = 25}],
	wonder = ["Something that people will cross the world to see", 6000, 150, "Marble, twenty thousand workmen, and your name", 15, {standing = 14, renown = 150}],
}
## id: [name, rupees, makes, loads a week, what the raw stuff and the workmen cost for a load, lands or cities where it can be]
const SHOPS := {
	loom = ["A weaving shed", 420, "cotton", 1.2, 46, []],
	press = ["A sugar works", 380, "sugar", 2, 29, ["plains", "delta", "coast"]],
	dairy = ["A ghee dairy", 520, "ghee", 1.2, 58, []],
	forge = ["An iron foundry", 560, "iron", 1.2, 62, []],
	paper = ["A paper mill", 600, "paper", 1.2, 58, []],
	vats = ["Indigo vats", 640, "indigo", 1, 84, ["plains", "desert", "hills", "delta"]],
	silk = ["Silk looms", 1100, "silk", 0.7, 270, []],
	shawl = ["A shawl house", 1300, "shawls", 0.7, 340, ["srinagar", "lahore", "kabul", "delhi", "agra", "leh"]],
}
const RENT := ["Light", "What's usual", "Heavy"]
const RENT_TIMES := [0.70, 1.0, 1.40]
const VAN_COST := 700        ## ten bullocks, six drivers, and 400 rupees to trade with
const VAN_CAPITAL := 400
const VAN_LOADS := 10
const VAN_PACE := 0.72


static func catch_up(w: World) -> void:
	for id in w.s.villages:
		var v: Dictionary = w.s.villages[id]
		if not v.has("wealth"):
			v.merge({wealth = 30.0 + absi(hash(id)) % 25, built = [], work = {}, tax = 1})
	for id in w.s.cities:
		var c: Dictionary = w.s.cities[id]
		if not c.has("wealth"):
			c.merge({wealth = city_base(id), built = [], work = {}, trade = 6.0})
	w.s.merge({shops = {}, vans = [], leases = {}, debt = 0, ledger = [], till = {}, next_van = 1})
	Purse.catch_up(w)
	Factions.catch_up(w)


static func city_base(id: String) -> float:
	return clampf(26.0 + sqrt(float(World.data.cities[id].people)) * 1.3, 20, 60)


static func how_rich(n: float) -> String:
	if n >= 80: return "rich"
	if n >= 60: return "thriving"
	if n >= 42: return "comfortable"
	return "poor" if n >= 22 else "ruined"


# --- Whose is it? -------------------------------------------------------------

static func village_yours(w: World, id: String) -> bool:
	return id in w.s.fiefs or w.s.leases.has(id) or w.s.cities[World.data.villages[id].city].realm == "mine"


## For events: have you got any of this?
static func owns(w: World, what: String) -> bool:
	match what:
		"van": return not w.s.vans.is_empty()
		"shop": return not w.s.shops.is_empty()
		"debt": return w.s.debt > 0
		"ship": return not w.s.ships.is_empty()
	return first(w, what) != ""


static func first(w: World, what: String) -> String:
	var all: Array = (Reign.mine(w) if w.s.own != "" else []) if what == "city" else w.s.fiefs + w.s.leases.keys()
	return "" if all.is_empty() else all[int(w.s.day) % all.size()]


## What people in the street could say about this place: how it's doing, and what's been built.
static func says(w: World, id: String) -> Array:
	var is_city: bool = World.data.cities.has(id)
	var st: Dictionary = w.s.cities[id] if is_city else w.s.villages[id]
	var kinds: Array = st.built.duplicate()
	if is_city and st.siege > 0.0: kinds = ["besieged city"]
	elif not is_city and st.tax == 2 and village_yours(w, id): kinds.append("squeezed village")
	elif st.wealth >= 60: kinds.append("rich city" if is_city else "rich village")
	elif st.wealth < 28: kinds.append("poor city" if is_city else "poor village")
	var out := []
	for k in kinds: out.append_array(World.data.fortunes.get(k, []))
	return out


static func burnt(w: World, id: String) -> bool:
	return w.s.day - w.s.villages[id].burnt < 60


static func has(place: Dictionary, what: String) -> bool:
	return what in place.get("built", [])


## Adds up an extra over everything that's been built in a place.
static func extra(place: Dictionary, key: String) -> float:
	var n := 0.0
	for id in place.get("built", []):
		n += (VILLAGE[id] if VILLAGE.has(id) else CITY[id])[5].get(key, 0.0)
	return n


# --- Money --------------------------------------------------------------------

## What a village pays the person who holds it, every week.
static func rent(w: World, id: String) -> int:
	if burnt(w, id):
		return 0
	var v: Dictionary = w.s.villages[id]
	var n: float = (14.0 + v.wealth * 0.5 + v.rel * 0.25) * RENT_TIMES[v.tax] * (1.0 + extra(v, "rent"))
	if v.trouble != "none":
		n *= 0.6
	n *= 1.17 if w.good("kayasths") else (0.83 if w.bitter("kayasths") else 1.0)
	n *= 1.0 + minf(0.2, 0.1 * stewards(w))
	n += goods_from(w, World.data.villages[id].makes, World.data.villages[id].city, extra(v, "makes"))
	return maxi(0, roundi(n))


## A husband, wife or lover who stays at home runs things better than a clerk would.
static func stewards(w: World) -> int:
	return w.s.kin.keys().filter(func(id): return w.s.kin[id].state in ["wed", "lover"] and not w.s.kin[id].get("rides", false)).size()


static func goods_from(w: World, g: String, city: String, n: float) -> float:
	return n * float(World.data.goods[g].price) * w.s.cities[city].mult[g] * 0.5 if n > 0.0 else 0.0


## What a farm of the taxes costs for a year, and whether you may have it.
static func lease_cost(w: World, id: String) -> int:
	return int((14.0 + w.s.villages[id].wealth * 0.5) * 30.0 / 10.0) * 10


static func lease_bar(w: World, id: String) -> String:
	var realm: String = w.s.cities[World.data.villages[id].city].realm
	if w.hostile(realm):
		return "Not while you're at war with them"
	if w.s.realms.get(realm, {rel = 0}).rel < -10:
		return "%s doesn't trust you with a clerk's stool" % World.cap(w.realm_name(realm))
	if w.s.leases.size() >= 2 + w.s.skill.trade / 2:
		return "You've as many as you can keep an eye on. More skill in Trade would help"
	return ""


static func shop_bar(w: World, city: String) -> String:
	var realm: String = w.s.cities[city].realm
	if w.s.shops.has(city):
		return "One in each city is all the guilds will stand for"
	if w.hostile(realm):
		return "Not in an enemy's city"
	if w.s.shops.size() >= 2 + w.s.skill.trade:
		return "You've as many as you can keep the books for. More skill in Trade would help"
	return ""


static func shop_fits(kind: String, city: String) -> bool:
	var at: Array = SHOPS[kind][5]
	return at.is_empty() or World.data.cities[city].land in at or city in at


## What a workshop would clear in a week at today's prices.
static func shop_earns(w: World, city: String, kind: String) -> int:
	var d: Array = SHOPS[kind]
	if w.hostile(w.s.cities[city].realm) or w.s.cities[city].siege > 0.0:
		return 0
	var p: float = float(World.data.goods[d[2]].price) * w.s.cities[city].mult[d[2]] * (0.86 + w.best("trade") * 0.008)
	return roundi(d[3] * (p - d[4]))


static func cities_weekly(w: World) -> int:
	var n := 0.0
	for c in Reign.mine(w):
		var st: Dictionary = w.s.cities[c]
		n += extra(st, "weekly")
		var makes: Array = World.data.cities[c].makes.keys()
		var top := ""
		for g in makes:
			if top == "" or float(World.data.goods[g].price) > float(World.data.goods[top].price):
				top = g
		n += minf(goods_from(w, top, c, extra(st, "makes")), 400.0)
	for id in w.s.villages:
		var v: Dictionary = World.data.villages[id]
		if w.s.cities[v.city].realm == "mine" and not burnt(w, id):
			n += goods_from(w, v.makes, v.city, extra(w.s.villages[id], "makes"))
			if not id in w.s.fiefs:
				n += extra(w.s.villages[id], "rent") * 60.0
	return roundi(n)


## A city's money goes up and down with how rich it is and who's come to trade.
static func city_times(w: World, c: String) -> float:
	var st: Dictionary = w.s.cities[c]
	return (0.55 + st.wealth / 110.0) * (1.0 + extra(st, "tolls") + minf(st.trade, 20.0) * 0.006)


static func limit(w: World) -> int:
	var n: float = 250.0 + w.s.renown * 3.0
	for v in w.s.fiefs:
		n += rent(w, v) * 8
	n += w.s.shops.size() * 250 + w.s.vans.size() * 200
	if w.s.own != "":
		n += Reign.mine(w).size() * 500
	return int(minf(n, 8000.0) / 50.0) * 50


static func rate(w: World) -> float:
	return 0.01 if w.good("khatris") else (0.03 if w.bitter("khatris") else 0.02)


static func interest(w: World) -> int:
	return ceili(w.s.debt * rate(w))


## Guards are old soldiers. Drivers hide under the carts.
static func guard_q(guards: int) -> float:
	return 0.6 + 1.3 * guards / float(guards + 6)


static func van_wage(v: Dictionary) -> int:
	return 6 + int(v.guards) * 2 + (12 if v.get("insured", false) else 0)


static func earn(w: World, what: String, n: float) -> void:
	w.s.till[what] = w.s.till.get(what, 0.0) + n


## A king who can't pay his own men doesn't pay you.
static func service(w: World) -> int:
	return 0 if w.s.realms[w.s.serve].owed > 0 else (40 + w.men() * 2 if w.s.rank == 1 else 60)


## Everything that comes in and goes out on pay day, line by line. Also what the accounts page shows.
static func weekly(w: World) -> Array:
	var out: Array = []
	for v in w.s.fiefs:
		out.append(["Rents of %s" % World.data.villages[v].name, rent(w, v)])
	for v in w.s.leases:
		if not v in w.s.fiefs:
			out.append(["Taxes farmed at %s" % World.data.villages[v].name, rent(w, v)])
	for c in w.s.shops:
		out.append(["%s in %s" % [SHOPS[w.s.shops[c].kind][0].trim_prefix("A ").trim_prefix("An ").capitalize(), World.data.cities[c].name], shop_earns(w, c, w.s.shops[c].kind)])
	if w.s.own != "":
		out.append(["Your cities", Reign.income(w)])
	elif w.s.serve != "":
		out.append(["Pay from %s%s" % [w.realm_name(w.s.serve), ", who can't pay" if w.s.realms[w.s.serve].owed > 0 else ""], service(w)])
	for v in w.s.vans:
		out.append(["Drivers and guards of the %s caravan" % van_name(v), -van_wage(v)])
	if not w.s.ships.is_empty():
		out.append(["Crews of your ships", -Abroad.keep(w)])
	if w.s.debt > 0:
		out.append(["Interest on %d rupees" % w.s.debt, -interest(w)])
	out.append(["Your men and companions", -w.wages()])
	return out


# --- Building -------------------------------------------------------------------

static func start(w: World, place: String, what: String) -> void:
	var is_city: bool = World.data.cities.has(place)
	var d: Array = CITY[what] if is_city else VILLAGE[what]
	var st: Dictionary = w.s.cities[place] if is_city else w.s.villages[place]
	w.s.money -= cost(w, place, what)
	st.work = {id = what, until = w.s.day + days(w, place, what)}


## Masons and carpenters who like you work faster and charge less.
static func cost(w: World, place: String, what: String) -> int:
	var n: int = (CITY[what] if World.data.cities.has(place) else VILLAGE[what])[1]
	return int(n * (0.9 if w.good("artisans") else (1.15 if w.bitter("artisans") else 1.0)))


static func days(w: World, place: String, what: String) -> int:
	var n: int = (CITY[what] if World.data.cities.has(place) else VILLAGE[what])[2]
	return int(n * (0.8 if w.good("artisans") else 1.0))


static func _finish(w: World, place: String, st: Dictionary) -> void:
	var is_city: bool = World.data.cities.has(place)
	var d: Array = CITY[st.work.id] if is_city else VILLAGE[st.work.id]
	st.built.append(st.work.id)
	st.work = {}
	st.wealth = minf(100.0, st.wealth + d[4] * 0.4)
	var mine: bool = st.realm == "mine" if is_city else village_yours(w, place)
	if not mine:
		return
	w.tell("%s is finished in %s." % [d[0], (World.data.cities if is_city else World.data.villages)[place].name], true)
	w.add_renown(d[5].get("renown", 2))
	w.s.mend = w.s.get("mend", 0.0) + d[5].get("mend", 0)
	if is_city:
		Reign.add(w, d[5].get("standing", 1))
		if d[5].has("walls"):
			st.full = int(st.full * 1.25)
	else:
		st.rel = clampf(st.rel + d[5].get("rel", 3), -100, 100)
		if st.trouble in d[5].get("safe", []):
			st.trouble = "none"
		w.stand(World.data.villages[place].samaj, 3)


# --- Time -------------------------------------------------------------------------

static func day(w: World) -> void:
	for id in w.s.villages:
		var v: Dictionary = w.s.villages[id]
		if not v.work.is_empty() and w.s.day >= v.work.until:
			_finish(w, id, v)
	for id in w.s.cities:
		var c: Dictionary = w.s.cities[id]
		if not c.work.is_empty() and w.s.day >= c.work.until:
			_finish(w, id, c)
	for id in w.s.leases.keys():
		var realm: String = w.s.cities[World.data.villages[id].city].realm
		if w.s.day >= w.s.leases[id] or w.hostile(realm):
			w.s.leases.erase(id)
			w.tell("%s's taxes aren't yours to farm any more. %s" % [World.data.villages[id].name, "The year's up." if not w.hostile(realm) else "%s has given them to somebody it isn't fighting." % World.cap(w.realm_name(realm))], true)
	for v in w.s.vans.duplicate():
		_van_day(w, v)


## Once a week: places grow or shrink, and prices feel what's been made.
static func week(w: World) -> void:
	var sums := {}
	var roads := {}
	for id in w.s.villages:
		var v: Dictionary = w.s.villages[id]
		var d: Dictionary = World.data.villages[id]
		var to: float = 41.0 + v.rel * 0.15
		for b in v.built:
			to += VILLAGE[b][4]
		to += [9.0, 0.0, -14.0][v.tax] if village_yours(w, id) else (-14.0 if w.s.realms.get(w.s.cities[d.city].realm, {}).get("levy", false) else 0.0)     # a king short of money squeezes
		to += extra(w.s.cities[d.city], "villages")
		if v.trouble != "none":
			to -= 9.0
			if not village_yours(w, id) and w.rng.randf() < 0.03:
				v.trouble = "none"       # somebody else saw to it, or it wore itself out
		roads[d.city] = roads.get(d.city, 0.0) + extra(v, "city")
		if burnt(w, id):
			to = 5.0
		v.wealth = clampf(v.wealth + (to - v.wealth) * (0.5 if burnt(w, id) else 0.07), 0, 100)
		if id in w.s.fiefs or w.s.leases.has(id):
			v.rel = clampf(v.rel + [0.6, 0.0, -1.1][v.tax], -100, 100)
		sums.get_or_add(d.city, []).append(v.wealth)
		# What the village makes goes to its city
		var m: Dictionary = w.s.cities[d.city].mult
		var made: float = (0.4 + v.wealth / 100.0 + extra(v, "makes") * 0.5) if not burnt(w, id) else -1.5
		m[d.makes] = clampf(m[d.makes] * (1.0 - made * 0.012), 0.35, 3.2)
	for id in w.s.cities:
		var c: Dictionary = w.s.cities[id]
		var to := city_base(id) + minf(c.trade, 20.0) * 1.1
		for b in c.built:
			to += CITY[b][4]
		if sums.has(id):
			var a: Array = sums[id]
			to += (a.reduce(func(x, y): return x + y, 0.0) / a.size() - 40.0) * 0.4
		to += roads.get(id, 0.0)
		if has(c, "stores"):
			for g in World.data.goods:
				if int(World.data.goods[g].food) > 0:
					c.mult[g] = minf(c.mult[g], 1.2)
		if c.siege > 0.0:
			to -= 30.0
		if c.realm == "mine":
			to += {0: 5.0, 1: 0.0, 2: -9.0}[int(w.s.reign.laws.tax)] + (4.0 if int(w.s.reign.laws.tolls) == 0 else -5.0)
		c.wealth = clampf(c.wealth + (to - c.wealth) * 0.07, 0, 100)
		c.trade *= 0.86
	for c in w.s.shops:
		var d: Array = SHOPS[w.s.shops[c].kind]
		w.s.shops[c].made += shop_earns(w, c, w.s.shops[c].kind)
		w.s.cities[c].mult[d[2]] = maxf(0.4, w.s.cities[c].mult[d[2]] * (1.0 - d[3] * 0.008))
	if w.s.debt > limit(w) * 1.5:
		w.stand("khatris", -5)


## Other rulers build as well. Take the city, and it's yours.
static func they_build(w: World, id: String, c: Dictionary) -> String:
	var left: Array = CITY.keys().filter(func(b): return not b in c.built and b != "wonder")
	if left.is_empty():
		return ""
	var b: String = left[w.rng.randi() % left.size()]
	c.work = {id = b, until = w.s.day + CITY[b][2]}
	if World.data.cities[id].at.distance_to(w.s.pos) < 500.0:
		w.tell("%s is building in %s: %s." % [World.cap(w.realm_name(c.realm)), World.data.cities[id].name, CITY[b][0].to_lower()])
	return b


# --- Everybody's caravans ------------------------------------------------------------

## The best thing to carry from one city to another: [good, gain on a load].
static func best_load(w: World, from: String, to: String, purse := INF) -> Array:
	var top := 0.0
	var g := ""
	for x in World.data.goods:
		var p: float = float(World.data.goods[x].price)
		var a: float = p * w.s.cities[from].mult[x] * 1.10
		var gain: float = p * w.s.cities[to].mult[x] * 0.92 - a
		if purse < INF:
			gain *= minf(VAN_LOADS, floorf(purse / a))
		else:
			gain /= sqrt(p)       # dear things are carried by few people
		if gain > top:
			top = gain
			g = x
	return [g, top]


## A trader has come in. He sells, buys something for the way home, and goes round again.
static func arrived(w: World, p: Dictionary) -> void:
	var c: Dictionary = w.s.cities[p.goal]
	if p.good != "":
		c.mult[p.good] = maxf(c.mult[p.good] * 0.90, 0.4)
	c.trade += 1.0
	if p.has("van"):
		_van_arrived(w, p)
		return
	p.legs = p.get("legs", 0) + 1
	var back: String = p.get("from", "")
	var load_ := best_load(w, p.goal, back) if back != "" else ["", 0.0]
	if p.legs >= 5 or load_[0] == "" or w.at_war(c.realm, w.s.cities[back].realm):
		p.men = 0
		return
	send(w, p, p.goal, back, load_[0])
	p.name = "%s %s for %s" % [World.data.goods[load_[0]].name, "ship" if p.get("sea", false) else "caravan", World.data.cities[back].name]


static func send(w: World, p: Dictionary, from: String, to: String, g: String) -> void:
	p.from = from
	p.goal = to
	p.good = g
	p.pos = Abroad.dock(from) if p.get("sea", false) else World.data.cities[from].at
	p.path = Abroad.lane(from, to) if p.get("sea", false) else w.route(p.pos, World.data.cities[to].at)
	p.wait = w.rng.randf_range(0.6, 1.8) + extra(w.s.cities[from], "draw") * 0.3       # a night or two to load
	if g != "":
		w.s.cities[from].mult[g] = minf(w.s.cities[from].mult[g] * 1.04, 3.2)


## Bandits have caught somebody's bullocks.
static func robbed(w: World, p: Dictionary) -> void:
	if p.has("venture"):
		Abroad.robbed(w, p)
		return
	if not p.has("van"):
		return
	for v in w.s.vans.duplicate():
		if v.id == p.van:
			var where: String = World.data.cities[p.goal].name
			var lead: String = v.get("lead", "")
			if v.get("insured", false):
				w.s.money += 550
				earn(w, "Insurance", 550)
			w.tell("Your caravan for %s has been robbed on the road. %s%s" % [where, "The insurers have paid 550 rupees, and asked if you'd considered a different profession." if v.get("insured", false) else "It wasn't insured.", " %s walked home." % World.data.comps[lead].name if lead != "" else ""], true)
			if lead != "":
				free_lead(w, v)
				w.s.comps[lead].hurt = 12.0
			w.s.vans.erase(v)


# --- Your own caravans -------------------------------------------------------------------

static func most_vans(w: World) -> int:
	return 1 + w.s.skill.trade / 2 + (1 if w.good("banjaras") else 0)


static func van_name(v: Dictionary) -> String:
	return "%s and %s" % [World.data.cities[v.a].name, World.data.cities[v.b].name]


## Somebody who can count goes with it: a companion, or a clerk who's hired for it.
static func van_skill(v: Dictionary) -> int:
	return World.data.comps[v.lead].skills.get("trade", 0) if v.get("lead", "") != "" else 1


static func new_van(w: World, a: String, b: String, guards: int, lead := "", insured := false) -> Dictionary:
	var v := {id = w.s.next_van, a = a, b = b, guards = guards, lead = lead, insured = insured, purse = VAN_CAPITAL, paid = 0, load = 0, made = 0, trips = 0, party = -1, since = w.s.day}
	w.s.next_van += 1
	w.s.money -= VAN_COST
	if lead != "":
		w.s.comps[lead].state = "van"
	w.s.vans.append(v)
	_van_leaves(w, v, a, b)
	return v


static func _van_leaves(w: World, v: Dictionary, from: String, to: String) -> void:
	var p: Dictionary = w.party(v.party)
	if p.is_empty():
		p = w.new_party("caravan", World.data.cities[from].at, 6 + v.guards, 1.0)
		p.van = v.id
		p.v = VAN_PACE
		v.party = p.id
	p.men = 6 + v.guards
	p.q = guard_q(v.guards)
	p.realm = w.my_realm()
	var pick := best_load(w, from, to, v.purse)
	var g: String = pick[0]
	v.load = 0
	v.paid = 0
	if g != "":
		var each: float = float(World.data.goods[g].price) * w.s.cities[from].mult[g] * (1.12 - van_skill(v) * 0.008)
		v.load = mini(VAN_LOADS, int(v.purse / each))
		v.paid = int(v.load * each)
		v.purse -= v.paid
	send(w, p, from, to, g if v.load > 0 else "")
	p.name = "Your caravan for %s" % World.data.cities[to].name


static func _van_arrived(w: World, p: Dictionary) -> void:
	for v in w.s.vans:
		if v.id != p.van:
			continue
		var at: String = p.goal
		if v.load > 0:
			var got: float = v.load * float(World.data.goods[p.good].price) * w.s.cities[at].mult[p.good] * (0.90 + van_skill(v) * 0.010)
			v.purse += int(got)
		v.trips += 1
		v.load = 0
		var over: int = v.purse - VAN_CAPITAL
		if over > 0:
			v.purse = VAN_CAPITAL
			v.made += over
			w.s.money += over
			earn(w, "Caravans", over)
			w.s.deeds.trade = w.s.deeds.get("trade", 0.0) + over / 500.0
			w.add_xp(over / 25.0)
			w.tell("Your caravan has reached %s. A banker's letter has brought you %d rupees." % [World.data.cities[at].name, over])
		else:
			w.tell("Your caravan has reached %s, and made nothing by it." % World.data.cities[at].name)
		if v.get("closing", false):
			w.tell("You've sold the bullocks, and paid off the drivers. That's %d rupees back." % (v.purse + 220), true)
			w.s.money += v.purse + 220
			free_lead(w, v)
			w.s.vans.erase(v)
			p.men = 0
			return
		var next: String = v.b if at == v.a else v.a
		if w.hostile(w.s.cities[next].realm):
			w.tell("Your caravan's waiting in %s. There's a war on the other end of the road." % World.data.cities[at].name)
			v.stuck = at
			p.men = 0
			v.party = -1
			return
		_van_leaves(w, v, at, next)
		return
	p.men = 0


## A caravan that was waiting for the war to end sets off again.
static func _van_day(w: World, v: Dictionary) -> void:
	if v.get("stuck", "") == "":
		return
	var at: String = v.stuck
	var next: String = v.b if at == v.a else v.a
	if not w.hostile(w.s.cities[next].realm) and not w.hostile(w.s.cities[at].realm):
		v.stuck = ""
		_van_leaves(w, v, at, next)


static func free_lead(w: World, v: Dictionary) -> void:
	var lead: String = v.get("lead", "")
	if lead != "" and w.s.comps[lead].state == "van":
		if w.with_me().size() < 8 + w.s.skill.command:
			w.s.comps[lead].state = "with"
		else:
			w.s.comps[lead].state = ""
			w.s.comps[lead].city = w.near_city()


## What a trip should clear, and how many gangs have been seen by the road.
static func van_guess(w: World, a: String, b: String) -> Dictionary:
	var there := best_load(w, a, b, VAN_CAPITAL)
	var back := best_load(w, b, a, VAN_CAPITAL)
	var way: Array = w.route(World.data.cities[a].at, World.data.cities[b].at)
	var last: Vector2 = World.data.cities[a].at
	var gangs := {}
	for q in way:
		for p in w.s.parties:
			if p.kind == "bandits" and p.men > 0 and not p.get("sea", false) and Geometry2D.get_closest_point_to_segment(p.pos, last, q).distance_to(p.pos) < 45.0:
				gangs[p.id] = p.men
		last = q
	var days_ := Terrain.days(World.data.cities[a].at, way, World.PACE * VAN_PACE) + 1.2
	return {out = there[0], home = back[0], clear = int(there[1] + back[1]), days = ceili(days_), gangs = gangs.size(), biggest = gangs.values().max() if not gangs.is_empty() else 0}
