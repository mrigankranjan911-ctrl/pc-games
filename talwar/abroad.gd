class_name Abroad
extends RefCounted
## Everything that goes over the edge of the map, by road or by sea: foreign caravans, ships, pirates, storms,
## and the money you send out after them.

## Places you can't ride to, but your goods can.
## gate: where the road or the sea lane leaves the map. days: from there to the market. risk: of losing it all out of sight, in 100.
## buys and sells: what a load fetches or costs there, next to its ordinary price here.
const PLACES := {
	isfahan = {name = "Isfahan", land = "Persia", sea = false, gate = Vector2(209, 609), days = 38, risk = 9, realm = "persia", hubs = ["kandahar", "lahore", "multan", "kabul", "delhi"],
		buys = {sugar = 1.26, indigo = 1.17, cotton = 1.17, muslin = 1.05, spice = 1.07, shawls = 1.03, cinnamon = 1.07}, sells = {carpets = 0.70, horses = 0.76, pearls = 0.88, fruit = 0.63},
		text = "The Shah's own city, and half the world, as the people in it will tell you. They want sugar, indigo and plain cloth, and they've more carpets than floors."},
	yarkand = {name = "Yarkand", land = "Turkestan", sea = false, gate = Vector2(1141, 282), days = 30, risk = 13, realm = "ladakh", hubs = ["leh", "srinagar", "lahore"],
		buys = {opium = 1.11, spice = 1.17, indigo = 1.17, cotton = 1.21, sugar = 1.32, pearls = 0.99}, sells = {pashm = 0.63, horses = 0.71, silk = 0.82, salt = 0.58},
		text = "Five passes, each higher than the last and proud of it. On the far side there's a market with Chinese silk, good ponies, and wool that weighs nothing."},
	lhasa = {name = "Lhasa", land = "Tibet", sea = false, gate = Vector2(1649, 903), days = 27, risk = 10, realm = "nepal", hubs = ["kathmandu", "patna", "benares"],
		buys = {rice = 1.46, cotton = 1.24, sugar = 1.32, indigo = 1.11, iron = 1.26, pearls = 1.02}, sells = {pashm = 0.65, salt = 0.53, porcelain = 0.80, silk = 0.85},
		text = "The Newar merchants keep wives in Kathmandu and wives in Lhasa, and walk between the two for their health. Wool, salt and tea bowls come back."},
	hormuz = {name = "Gombroon", land = "the Persian Gulf", sea = true, gate = Vector2(6, 1092), days = 9, risk = 5, realm = "persia", hubs = ["surat", "thatta", "goa", "masulipatnam"],
		buys = {sugar = 1.24, indigo = 1.14, cotton = 1.14, muslin = 1.03, rice = 1.40, pepper = 1.07}, sells = {carpets = 0.76, horses = 0.70, pearls = 0.76, fruit = 0.61},
		text = "The hottest harbour on earth, with Hormuz across the water. Sailors say that there's only a sheet of paper between it and hell, and that somebody's been reading the paper."},
	mocha = {name = "Mocha", land = "the Red Sea", sea = true, gate = Vector2(6, 1668), days = 15, risk = 7, realm = "", hubs = ["surat", "calicut", "goa", "thatta"],
		buys = {cotton = 1.26, muslin = 1.09, rice = 1.51, indigo = 1.21, pepper = 1.11, iron = 1.24, cinnamon = 1.07}, sells = {horses = 0.65, pearls = 0.73, gems = 0.88},
		text = "Coffee, Arab horses and pilgrims. The whole year's trade is done in a few weeks, before the wind changes, at the top of everybody's voice."},
	malacca = {name = "Malacca", land = "the Straits", sea = true, gate = Vector2(1990, 2290), days = 14, risk = 8, realm = "dutch", hubs = ["masulipatnam", "madras", "dhaka", "mrauku", "colombo"],
		buys = {cotton = 1.29, opium = 1.14, muslin = 1.07, iron = 1.22, rice = 1.26, indigo = 1.11}, sells = {porcelain = 0.68, spice = 0.65, silk = 0.80, pepper = 0.78},
		text = "China comes here to meet India, and the Dutch charge them both for the chairs. Porcelain, silk, and cloves that were somebody else's yesterday."},
	batavia = {name = "Batavia", land = "Java", sea = true, gate = Vector2(1560, 2298), days = 21, risk = 10, realm = "dutch", hubs = ["colombo", "masulipatnam", "madras", "mrauku", "surat"],
		buys = {cotton = 1.38, opium = 1.22, muslin = 1.12, indigo = 1.14, rice = 1.17}, sells = {spice = 0.53, pepper = 0.65, porcelain = 0.65, cinnamon = 0.85},
		text = "The Dutch Company's capital, with canals in it, because they missed home. Every clove in the world passes through, and is counted twice."},
}
## Cities that ships go to.
const PORTS := ["surat", "thatta", "goa", "calicut", "colombo", "madras", "masulipatnam", "cuttack", "dhaka", "mrauku"]
## Yours to buy: [name, price, loads, men, timbers, pace, guns, wages a week, about it]
const SHIPS := {
	sambuk = ["A sambuk", 3200, 30, 45, 60.0, 1.12, 2, 22, "One sail, and a crew of cousins. Quick, and not much to hide behind"],
	ghurab = ["A ghurab", 8600, 70, 90, 110.0, 1.0, 10, 48, "Two masts and a beak for ramming with. What the Malabar captains sail"],
	ganj = ["A great ship of Surat", 24000, 190, 200, 200.0, 0.86, 28, 110, "A thousand tons of teak, built to carry pilgrims, pepper and somebody's reputation"],
}
const PACE := 2.6             ## how much faster the wind is than a horse, day and night together
const MOST_SHIPS := 3
const STAKES := [1000, 2500, 6000, 15000]
const ROAD_LOADS := 60
const CHARTER := 0.14         ## what somebody else's captain takes, for room in his hold
const COVER := 0.12           ## what the insurers ask
const NAMES := ["Ganj-i-Sawai", "Fath-i-Darya", "Samudra Devi", "Ilahi Madad", "Lakshmi Prasad", "Rahmani", "Nur-i-Bahr", "Matsya", "Salamati", "Sea Widow"]

static var lanes := {}        ## sea roads found already
static var docks := {}


static func name_of(id: String) -> String:
	return PLACES[id].name if PLACES.has(id) else World.data.cities[id].name


## The water a port's boats tie up in.
static func dock(port: String) -> Vector2:
	if not docks.has(port):
		docks[port] = Vector2(Terrain._cell(World.data.cities[port].at, Terrain.sea)) * Terrain.CELL + Vector2(4, 4)
	return docks[port]


static func is_port(id: String) -> bool: return id in PORTS


## The way by sea between two ports, or from a port to where the lane leaves the map.
static func lane(a: String, b: String) -> Array:
	var key := a + ">" + b
	if not lanes.has(key):
		var from: Vector2 = PLACES[a].gate if PLACES.has(a) else dock(a)
		var to: Vector2 = PLACES[b].gate if PLACES.has(b) else dock(b)
		var way := Terrain.route(from, to, true)
		lanes[key] = way
		var back := way.duplicate()
		if not back.is_empty():
			back.pop_back()
			back.reverse()
			back.append(from)
		lanes[b + ">" + a] = back
	return (lanes[key] as Array).duplicate()


static func monsoon(day: float) -> bool:
	var d := int(day) % 365
	return d > 105 and d < 205


## The wind. In the rains it blows the wrong way, and too hard.
static func wind(day: float) -> float:
	return 0.55 if monsoon(day) else 1.0


static func sea_days(a: String, b: String, pace := 1.0, day := 0.0) -> float:
	var from: Vector2 = PLACES[a].gate if PLACES.has(a) else dock(a)
	var n := 0.0
	for p: Vector2 in lane(a, b):
		n += from.distance_to(p)
		from = p
	return n / (World.PACE * PACE * pace * wind(day)) if n > 0.0 else INF


static func catch_up(w: World) -> void:
	for k in {ventures = [], ships = [], afloat = {}, next_venture = 1}.keys():
		if not w.s.has(k):
			w.s[k] = {ventures = [], ships = [], afloat = {}, next_venture = 1}[k]


# --- Who's on the road and on the water ------------------------------------------------

static func afloat(w: World) -> bool: return not w.s.get("afloat", {}).is_empty()


static func my_ship(w: World) -> Dictionary:
	return ship(w, int(w.s.afloat.get("ship", 0))) if afloat(w) else {}


static func ship(w: World, id: int) -> Dictionary:
	for x in w.s.ships:
		if x.id == id:
			return x
	return {}


static func here(w: World, port: String) -> Array:
	return w.s.ships.filter(func(x): return x.port == port and x.job == "")


## Every day: keep some rich strangers coming, some ships at sea, and somebody waiting for both.
static func day(w: World) -> void:
	var n := {road = 0, deep = 0, coast = 0, pirates = 0}
	for p in w.s.parties:
		if p.men <= 0 or p.has("venture"):
			continue
		if p.get("sea", false):
			n["pirates" if p.kind == "bandits" else ("deep" if p.has("far") else "coast")] += 1
		elif p.has("far"):
			n.road += 1
	var rough := monsoon(w.s.day)
	if n.road < 7 and w.rng.randf() < 0.45:
		stranger(w, ["isfahan", "isfahan", "yarkand", "lhasa"][w.rng.randi() % 4])
	if n.deep < (3 if rough else 8) and w.rng.randf() < 0.6:
		stranger(w, ["hormuz", "mocha", "malacca", "batavia"][w.rng.randi() % 4])
	if n.coast < (2 if rough else 7) and w.rng.randf() < 0.6:
		coaster(w)
	if n.pirates < 5 + w.s.wild * 2 and w.rng.randf() < 0.4:
		pirates(w)
	_ventures(w)
	if afloat(w):
		_at_sea(w)


## A caravan or a ship from over the edge, bound for a city, and later home again.
static func stranger(w: World, far: String, from_far := true) -> Dictionary:
	var f: Dictionary = PLACES[far]
	var hubs: Array = f.hubs.filter(func(c): return f.realm == "" or not w.at_war(f.realm, w.s.cities[c].realm))
	if hubs.is_empty():
		return {}
	var city: String = hubs[mini(w.rng.randi() % hubs.size(), w.rng.randi() % hubs.size())]
	var dear: Array = f.sells.keys().filter(func(x): return float(World.data.goods[x].price) > 120.0)
	var good: String = dear[w.rng.randi() % dear.size()]
	var p := w.new_party("caravan", f.gate, w.rng.randi_range(34, 62), 1.45)
	p.far = far
	p.sea = f.sea
	p.city = city
	p.v = 1.0 if f.sea else 0.68
	p.goal = city
	p.realm = f.realm if f.realm != "" and w.s.realms[f.realm].alive else w.s.cities[city].realm
	p.good = good
	p.way_in = true
	p.name = "%s from %s" % ["Ship" if f.sea else "Great caravan", f.name]
	if not from_far:      # one that's just leaving when the game begins
		p.pos = dock(city) if f.sea else World.data.cities[city].at
		_homeward(w, p)
	else:
		p.path = lane(far, city) if f.sea else w.route(p.pos, World.data.cities[city].at)
	return p


static func _homeward(w: World, p: Dictionary) -> void:
	var f: Dictionary = PLACES[p.far]
	var top := 0.0
	for g in f.buys:      # they take home whatever's cheap here
		var gain: float = (f.buys[g] - w.s.cities[p.city].mult[g]) * sqrt(float(World.data.goods[g].price))
		if gain > top or p.good == "":
			top = gain
			p.good = g
	p.way_in = false
	p.goal = p.far
	p.path = lane(p.city, p.far) if f.sea else w.route(p.pos, f.gate)
	p.wait = w.rng.randf_range(3.0, 7.0)
	p.sold = 0
	w.s.cities[p.city].mult[p.good] = minf(w.s.cities[p.city].mult[p.good] * 1.08, 3.2)
	p.name = "%s for %s" % ["Ship" if f.sea else "Great caravan", f.name]


## An ordinary trader, who'd rather be seasick than robbed.
static func coaster(w: World) -> void:
	var from: String = PORTS[w.rng.randi() % PORTS.size()]
	var top := 0.0
	var to := ""
	var good := ""
	for c: String in PORTS:
		if c == from or w.at_war(w.s.cities[c].realm, w.s.cities[from].realm):
			continue
		var l := Estate.best_load(w, from, c)
		var worth: float = l[1] / (sea_days(from, c) + 3.0)
		if worth > top:
			top = worth
			to = c
			good = l[0]
	if to == "":
		return
	var p := w.new_party("caravan", dock(from), w.rng.randi_range(14, 30), 1.15)
	p.sea = true
	p.v = 0.95
	p.realm = w.s.cities[from].realm
	p.from = from
	p.goal = to
	p.good = good
	p.legs = 0
	p.path = lane(from, to)
	p.name = "%s ship for %s" % [World.data.goods[good].name, World.data.cities[to].name]


static func pirates(w: World) -> Dictionary:
	var lane_ := lane(PORTS[w.rng.randi() % PORTS.size()], PORTS[w.rng.randi() % PORTS.size()])
	if lane_.is_empty():
		return {}
	var at: Vector2 = lane_[w.rng.randi() % lane_.size()] + Vector2.from_angle(w.rng.randf() * TAU) * w.rng.randf_range(20, 60)
	if not Terrain.salt(at):
		return {}
	for c: String in PORTS:
		if dock(c).distance_to(at) < 30.0:
			return {}
	var grow: float = 1.0 + minf(w.s.day / 250.0, 1.0)
	var p := w.new_party("bandits", at, int(w.rng.randi_range(12, 30) * grow), w.rng.randf_range(1.1, 1.5))
	p.sea = true
	p.home = at
	p.v = 1.02
	p.name = "Arakan raiders" if at.x > 1500.0 and at.y < 1750.0 else ("Sanganian rovers" if at.y < 1450.0 else "Malabar pirates")
	return p


## Somebody of ours has come to the end of the road, or the edge of the map. True if it was one of these.
static func arrived(w: World, p: Dictionary) -> bool:
	if p.has("venture"):
		_venture_in(w, p)
		return true
	if not p.has("far"):
		return false
	if not p.way_in:
		p.men = 0
		return true
	var c: Dictionary = w.s.cities[p.city]
	c.mult[p.good] = maxf(c.mult[p.good] * 0.84, 0.4)
	c.trade += 4.0
	c.wealth = clampf(c.wealth + 0.8, 0, 100)
	if w.s.pos.distance_to(World.data.cities[p.city].at) < 160.0:
		w.tell("%s has come into %s with %s." % [World.cap("a " + World.uncap(p.name)), World.data.cities[p.city].name, World.data.goods[p.good].name.to_lower()])
	_homeward(w, p)
	return true


## What the strangers were carrying, once it's yours. Rupees, and as many loads as you can move.
static func plunder(w: World, p: Dictionary) -> int:
	var n := mini(w.rng.randi_range(6, 11), maxi(0, w.load_max() - w.load_now()))
	if n > 0:
		w.s.goods[p.good] = w.s.goods.get(p.good, 0) + n
	return int(PLACES[p.far].days * 12 + p.men * w.rng.randf_range(16, 30))


# --- Your own money, sent over the edge -------------------------------------------------

## What one trip ought to do, as things stand: what goes, what comes home, how much it clears, how long, and the odds of never seeing it again.
static func guess(w: World, home: String, to: String, stake: int, guards := 20, with := {}) -> Dictionary:
	var sea: bool = PLACES[to].sea if PLACES.has(to) else true
	var hold: int = SHIPS[with.kind][2] if not with.is_empty() else (120 if sea else ROAD_LOADS)
	var out := _leg(w, home, to, float(stake), hold)
	var back := _leg(w, to, home, out.money, hold)
	var freight := 0 if not with.is_empty() or not sea else int(stake * CHARTER)
	var days := 0.0
	if sea:
		days = sea_days(home, to, SHIPS[with.kind][5] if not with.is_empty() else 1.0, w.s.day)
	else:
		days = Terrain.days(World.data.cities[home].at, w.route(World.data.cities[home].at, PLACES[to].gate), World.PACE * 0.72)
	if PLACES.has(to):
		days += PLACES[to].days
	days = days * 2.0 + 8.0
	var wages := int(guards * 0.35 * days / 7.0 * 2.0)
	return {out = out.good, n = out.n, back = back.good, m = back.n, clear = int(back.money) - stake - freight - wages, cost = stake + freight + wages, freight = freight, wages = wages, days = ceili(days), risk = risk(w, to, guards, with)}


## Out of 100, for the part nobody here can see. What happens on the map, you can watch for yourself.
static func risk(w: World, to: String, guards: int, with := {}) -> int:
	if not PLACES.has(to):
		return 4 if monsoon(w.s.day) else 1
	var r: float = PLACES[to].risk * (1.5 - guards / 40.0)
	if PLACES[to].sea:
		r += 9.0 if monsoon(w.s.day) else 0.0
		if not with.is_empty():
			r -= SHIPS[with.kind][6] * 0.12
			r += (1.0 - with.hull / SHIPS[with.kind][4]) * 18.0
	elif int(w.s.day) % 365 > 275:
		r += 4.0
	return clampi(roundi(r * (0.8 if w.good("banjaras") else 1.0)), 1, 60)


## Turns money into goods in one place, and the goods into money in another.
static func _leg(w: World, from: String, to: String, money: float, hold: int) -> Dictionary:
	var best := {good = "", n = 0, money = money}
	for g in World.data.goods:
		var p: float = float(World.data.goods[g].price)
		var a := _rate(w, from, g, true)
		var b := _rate(w, to, g, false)
		if a <= 0.0 or b <= 0.0:
			continue
		var n := mini(hold, int(money / (p * a)))
		var got: float = money - n * p * a + _sold(from, to, n * p * b)
		if n > 0 and got > best.money:
			best = {good = g, n = n, money = got}
	return best


## What's left of a cargo's worth after the duties, and after everybody's seen how much of it there is.
## Up and down our own coast, everybody else is selling it too.
static func _sold(from: String, to: String, worth: float) -> float:
	return worth * 0.88 / (1.0 + worth / (60000.0 if PLACES.has(to) else (42000.0 if PLACES.has(from) else 7500.0)))


static func _rate(w: World, where: String, g: String, buying: bool) -> float:
	if PLACES.has(where):
		return PLACES[where]["sells" if buying else "buys"].get(g, 0.0)
	return w.s.cities[where].mult[g] * (1.06 if buying else 1.0)


static func cover(stake: int) -> int: return int(stake * COVER)


static func send(w: World, home: String, to: String, stake: int, guards: int, sure: bool, with := {}) -> Dictionary:
	var g := guess(w, home, to, stake, guards, with)
	var v := {id = w.s.next_venture, home = home, to = to, stake = stake, guards = guards, sure = sure, ship = with.get("id", 0), phase = "out", until = 0.0, good = g.out, n = g.n, risk = g.risk, party = -1, since = w.s.day, cost = g.cost + (cover(stake) if sure else 0), worth = 0.0, again = false}
	w.s.next_venture += 1
	w.s.money -= v.cost
	if g.out != "":
		var m: Dictionary = w.s.cities[home].mult
		m[g.out] = minf(m[g.out] * (1.0 + g.n * 0.0016), 3.2)
	v.worth = _leg(w, home, to, float(stake), SHIPS[with.kind][2] if not with.is_empty() else (120 if sea_(to) else ROAD_LOADS)).money
	if not with.is_empty():
		with.job = "trade"
	w.s.ventures.append(v)
	_put_out(w, v, home, to)
	return v


static func sea_(to: String) -> bool: return PLACES[to].sea if PLACES.has(to) else true


static func _put_out(w: World, v: Dictionary, from: String, to: String) -> void:
	var sea := sea_(v.to)
	var at: Vector2 = PLACES[from].gate if PLACES.has(from) else (dock(from) if sea else World.data.cities[from].at)
	var mine := ship(w, v.ship)
	var p := w.new_party("caravan", at, 8 + v.guards, Estate.guard_q(v.guards) + (SHIPS[mine.kind][6] * 0.02 if not mine.is_empty() else 0.0))
	p.venture = v.id
	p.sea = sea
	p.goal = to
	p.good = v.good
	p.realm = w.my_realm()
	p.v = (SHIPS[mine.kind][5] if not mine.is_empty() else 1.0) if sea else 0.72
	p.path = lane(from, to) if sea else w.route(at, PLACES[to].gate if PLACES.has(to) else World.data.cities[to].at)
	p.wait = 0.0 if PLACES.has(from) else 1.0
	p.name = "%s for %s" % ["Your %s" % mine.name if not mine.is_empty() else ("Your goods" if sea else "Your great caravan"), name_of(to)]
	v.party = p.id


static func _venture_in(w: World, p: Dictionary) -> void:
	for v in w.s.ventures.duplicate():
		if v.id != p.venture:
			continue
		p.men = 0
		if v.phase == "out":
			if PLACES.has(v.to):
				v.phase = "away"
				v.until = w.s.day + PLACES[v.to].days * 2 * w.rng.randf_range(0.9, 1.2) + 5
				return
			# One of our own ports: sell, buy, and turn round
			var c: Dictionary = w.s.cities[v.to]
			if v.good != "":
				c.mult[v.good] = maxf(c.mult[v.good] * (1.0 - v.n * (0.0016 if PLACES.has(v.to) else 0.004)), 0.4)
			c.trade += 2.0
			_turn(w, v)
			return
		_home(w, v)


## Loaded for the way back.
static func _turn(w: World, v: Dictionary) -> void:
	var mine := ship(w, v.ship)
	var back := _leg(w, v.to, v.home, v.worth, SHIPS[mine.kind][2] if not mine.is_empty() else (120 if sea_(v.to) else ROAD_LOADS))
	v.good = back.good
	v.n = back.n
	v.phase = "back"
	v.spare = v.worth - (back.n * float(World.data.goods[back.good].price) * _rate(w, v.to, back.good, true) if back.good != "" else 0.0)
	_put_out(w, v, v.to, v.home)


static func _home(w: World, v: Dictionary) -> void:
	var got: float = v.get("spare", v.worth)
	if v.good != "":
		got += _sold(v.to, v.home, v.n * float(World.data.goods[v.good].price) * _rate(w, v.home, v.good, false))
		w.s.cities[v.home].mult[v.good] = maxf(w.s.cities[v.home].mult[v.good] * (1.0 - v.n * (0.0016 if PLACES.has(v.to) else 0.004)), 0.4)
	w.s.cities[v.home].trade += 4.0
	w.s.money += int(got)
	var clear := int(got) - int(v.cost)
	Estate.earn(w, "Trade abroad", clear)
	w.s.deeds.trade = w.s.deeds.get("trade", 0.0) + maxf(0.0, clear / 500.0)
	w.add_xp(clampf(clear / 25.0, 5.0, 300.0))
	if PLACES.has(v.to):
		w.add_renown(1)
	w.s.ventures.erase(v)
	w.tell("It's home! What you sent to %s has come back to %s%s and sold for %d rupees. %s" % [name_of(v.to), name_of(v.home), " as %d loads of %s," % [v.n, World.data.goods[v.good].name.to_lower()] if v.good != "" else "", int(got), "You're %d better off." % clear if clear >= 0 else "You're %d worse off." % -clear], true)
	var mine := ship(w, v.ship)
	if mine.is_empty():
		if v.again and w.s.money >= guess(w, v.home, v.to, v.stake, v.guards).cost + (cover(v.stake) if v.sure else 0) and not w.hostile(w.s.cities[v.home].realm):
			send(w, v.home, v.to, v.stake, v.guards, v.sure).again = true
		return
	mine.hull = maxf(5.0, mine.hull - w.rng.randf_range(2, 9) * (2.0 if monsoon(w.s.day) else 1.0))
	mine.job = ""
	mine.port = v.home
	if v.again:
		if mine.hull < SHIPS[mine.kind][4] * 0.5:
			w.tell("%s is leaking too badly to go out again. She's waiting for you in %s." % [mine.name, name_of(v.home)])
		elif w.s.money >= guess(w, v.home, v.to, v.stake, v.guards, mine).cost + (cover(v.stake) if v.sure else 0) and not w.hostile(w.s.cities[v.home].realm):
			send(w, v.home, v.to, v.stake, v.guards, v.sure, mine).again = true


## It's gone. Out of sight, or to somebody with a bigger boat.
static func lost(w: World, v: Dictionary, how: String) -> void:
	w.s.ventures.erase(v)
	var back := int(v.stake * 0.85) if v.sure else 0
	w.s.money += back
	Estate.earn(w, "Trade abroad", back - int(v.cost))
	var mine := ship(w, v.ship)
	var fate := ""
	if not mine.is_empty():
		if w.rng.randf() < 0.55:
			mine.hull = maxf(6.0, mine.hull * 0.4)
			mine.job = ""
			mine.port = v.home
			fate = " %s has limped home without her cargo." % mine.name
		else:
			w.s.ships.erase(mine)
			fate = " %s went down with it." % mine.name
	w.tell("%s%s %s" % [how, fate, "The insurers have paid you %d rupees, and one of them cried." % back if v.sure else "It wasn't insured."], true)


static func robbed(w: World, p: Dictionary) -> void:
	for v in w.s.ventures.duplicate():
		if v.id == p.venture:
			lost(w, v, "%s have taken what you sent to %s, %s." % ["Pirates" if p.get("sea", false) else "Robbers", name_of(v.to), w.near_text(p.pos)])


static func _ventures(w: World) -> void:
	for v in w.s.ventures.duplicate():
		if v.phase == "away" and w.s.day >= v.until:
			if w.rng.randf() * 100.0 < v.risk:
				lost(w, v, ["Word has come from %s. There was a storm, and your goods aren't in it any more.", "Word has come from %s. There were more robbers than guards.", "Word has come from %s. Your agent has married, retired, and stopped answering letters."][(0 if PLACES[v.to].sea else 1) if w.rng.randf() < 0.75 else 2] % name_of(v.to))
			else:
				_turn(w, v)
				w.tell("Your goods from %s are back on the map: %d loads of %s, %s." % [name_of(v.to), v.n, World.data.goods[v.good].name.to_lower() if v.good != "" else "silver", w.near_text(PLACES[v.to].gate)], true)
		elif v.phase != "away" and w.party(v.party).is_empty():      # it's been lost some other way
			lost(w, v, "Nobody's heard of what you sent to %s." % name_of(v.to))


# --- Ships of your own -----------------------------------------------------------------

static func buy(w: World, kind: String, port: String) -> Dictionary:
	var d: Array = SHIPS[kind]
	var id := 1
	for x in w.s.ships:
		id = maxi(id, x.id + 1)
	var taken: Array = w.s.ships.map(func(x): return x.name)
	var free: Array = NAMES.filter(func(n): return not n in taken)
	if free.is_empty():
		free = ["%s the %dth" % [NAMES[id % NAMES.size()], 2 + id / NAMES.size()]]
	var x := {id = id, kind = kind, name = free[w.rng.randi() % free.size()], port = port, hull = d[4], job = ""}
	w.s.money -= d[1]
	w.s.ships.append(x)
	return x


static func sale(x: Dictionary) -> int:
	return int(SHIPS[x.kind][1] * 0.55 * (0.4 + 0.6 * x.hull / SHIPS[x.kind][4]))


static func repair_cost(x: Dictionary) -> int:
	return ceili((SHIPS[x.kind][4] - x.hull) / SHIPS[x.kind][4] * SHIPS[x.kind][1] * 0.22)


static func keep(w: World) -> int:
	var n := 0
	for x in w.s.ships:
		n += SHIPS[x.kind][7]
	return n


## Extra room, when your own ship's under you or tied up where you're standing.
static func hold(w: World) -> int:
	var n := 0
	for x in w.s.ships:
		if x.job == "mine" or x.job == "" and x.port == w.s.at and w.s.at != "":
			n += SHIPS[x.kind][2]
	return n


# --- You, at sea ------------------------------------------------------------------------

static func fare(w: World, from: String, to: String) -> int:
	return 15 + ceili(sea_days(from, to, 1.0, w.s.day) * (4 + (w.men() + w.with_me().size()) * 0.8))


## Ports that somebody will take you to.
static func sailings(w: World, from: String) -> Array:
	var out: Array = []
	for c: String in PORTS:
		if c != from:
			var d := sea_days(from, c, 1.0, w.s.day)
			if d < INF:
				out.append([c, d])
	out.sort_custom(func(a, b): return a[1] < b[1])
	return out


static func board(w: World, port: String, to := "", with := {}) -> void:
	w.s.afloat = {ship = with.get("id", 0), name = with.get("name", "a hired ship"), to = to, warned = 0.0}
	if with.is_empty():
		w.s.money -= fare(w, port, to)
	else:
		with.job = "mine"
		with.port = ""
	w.s.forage = false
	w.s.at = ""
	w.s.hunt = -1
	w.s.pos = dock(port)
	w.s.path = lane(port, to) if to != "" else []
	w.s.goal = to


## Steers for a place or a point. Returns what's wrong with the idea, or nothing.
static func steer(w: World, to: Vector2, place := "") -> String:
	var hired: bool = w.s.afloat.ship == 0
	if place != "" and not is_port(place):
		return "%s isn't a port. Land first, and ride." % [World.data.cities[place].name if World.data.cities.has(place) else World.data.villages[place].name]
	if hired and place != w.s.afloat.to:
		return "The captain's going to %s. That's what you paid him for." % name_of(w.s.afloat.to)
	if place == "" and not Terrain.salt(to):
		return "You're at sea. Pick a port to land at."
	var way := Terrain.route(w.s.pos, dock(place) if place != "" else to, true)
	if way.is_empty():
		return "There's no water that way."
	w.s.path = way
	w.s.goal = place
	w.s.at = ""
	return ""


static func land(w: World, port: String) -> void:
	var x := my_ship(w)
	if not x.is_empty():
		x.job = ""
		x.port = port
	w.s.afloat = {}
	w.s.pos = World.data.cities[port].at


static func my_pace(w: World) -> float:
	var x := my_ship(w)
	var v: float = World.PACE * PACE * wind(w.s.day) * (1.0 + w.best("scout") * 0.01)
	if x.is_empty():
		return v
	return v * SHIPS[x.kind][5] * (0.6 if x.hull < SHIPS[x.kind][4] * 0.35 else 1.0)


static func near_port(w: World) -> String:
	var best := ""
	for c: String in PORTS:
		if best == "" or dock(c).distance_to(w.s.pos) < dock(best).distance_to(w.s.pos):
			best = c
	return best


## Weather. You're always told the day before, and a harbour's always safe.
static func _at_sea(w: World) -> void:
	var a: Dictionary = w.s.afloat
	if a.get("warned", 0.0) > 0.0 and w.s.day >= a.warned:
		a.warned = 0.0
		if dock(near_port(w)).distance_to(w.s.pos) < 26.0:
			w.tell("The storm's gone by outside, and you've watched it from behind a harbour wall, with a hot drink.", true)
			return
		_storm(w)
	elif a.get("warned", 0.0) <= 0.0 and w.rng.randf() < ((0.16 if monsoon(w.s.day) else 0.03) * [0.6, 1.0, 1.4][w.s.wild]):
		a.warned = w.s.day + 1.0
		var p := near_port(w)
		w.tell("The sky's gone yellow in the west, and the gulls have all left. There'll be a storm tomorrow. %s is %.1f days away." % [World.data.cities[p].name, dock(p).distance_to(w.s.pos) / my_pace(w)], true)


static func _storm(w: World) -> void:
	var x := my_ship(w)
	var hard: float = w.rng.randf_range(14, 42) * (1.3 if monsoon(w.s.day) else 1.0)
	w.s.pos = _blown(w)
	w.s.path = []
	w.s.goal = ""
	w.s.morale = clampf(w.s.morale - 4, 0, 100)
	var gone := 0
	for g in w.s.goods.keys():
		if int(World.data.goods[g].food) == 0 and w.rng.randf() < 0.35:
			var n := ceili(w.s.goods[g] * 0.3)
			gone += n
			w.s.goods[g] -= n
			if w.s.goods[g] <= 0:
				w.s.goods.erase(g)
	var over := 0
	if w.men() > 6 and w.rng.randf() < 0.5:
		over = w.rng.randi_range(1, 2 + w.men() / 25)
		w.lose_men(over)
	var text := "The storm finds you. It takes all night about it.%s%s" % [" %d loads have gone over the side." % gone if gone > 0 else "", " So have %d men." % over if over > 1 else (" So has a man." if over == 1 else "")]
	if not x.is_empty():
		x.hull -= hard
		if x.hull <= 0.0:
			w.s.ships.erase(x)
			_wreck(w, text + " %s opens up along the keel, and she's gone in the time it takes to say so." % x.name)
			return
		text += " %s will need a shipwright: her timbers are at %d in 100." % [x.name, roundi(x.hull / SHIPS[x.kind][4] * 100.0)]
	elif hard > 50.0:
		_wreck(w, text + " The captain says something short, and then there isn't a ship.")
		return
	w.tell(text + " You've been blown off your course, so set it again.", true)


static func _blown(w: World) -> Vector2:
	for i in 12:
		var at: Vector2 = w.s.pos + Vector2.from_angle(w.rng.randf() * TAU) * w.rng.randf_range(15, 45)
		if Terrain.salt(at):
			return at
	return w.s.pos


## Washed up on the nearest beach, wet, and alive.
static func _wreck(w: World, text: String) -> void:
	w.s.afloat = {}
	w.s.pos = Vector2(Terrain._cell_wide(w.s.pos)) * Terrain.CELL + Vector2(4, 4)
	w.s.path = []
	w.s.goal = ""
	w.s.hunt = -1
	w.s.goods = {}
	w.s.cannon = 0
	w.s.powder = 0
	w.lose_men(w.men() / 5)
	w.s.hp = maxf(20.0, w.s.hp * 0.5)
	w.tell(text + " You wake up on a beach %s with most of your men, none of your cargo, and a crab." % w.near_text(w.s.pos), true)


## After a fight at sea: a few holes.
static func scrape(w: World, n: float) -> void:
	var x := my_ship(w)
	if not x.is_empty():
		x.hull = maxf(4.0, x.hull - n)
