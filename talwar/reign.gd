class_name Reign
extends RefCounted
## Ruling: laws, governors, standing, plots, kings who kneel, and losing it all. Rules only.
## Standing is how far people believe you should be on that throne, 0 to 100.

const LAWS := {
	tax = {name = "The land tax", picks = [
		["A quarter", "Little money, and glad villages", {income = 0.70, standing = 0.7, villages = 0.5}],
		["A third", "What people expect", {income = 1.0, standing = 0.0, villages = 0.0}],
		["Half", "A great deal of money, for a while", {income = 1.40, standing = -1.0, villages = -0.7}]]},
	faith = {name = "Faith", picks = [
		["Everyone prays as they like", "The learned approve. Your own priests sulk", {income = 1.0, standing = 0.3}],
		["Your faith first, the rest left alone", "Nobody's pleased, and nobody's in the street", {income = 1.0, standing = 0.0}],
		["Everybody else pays for being everybody else", "Money, and enemies who'll remember it", {income = 1.18, standing = -1.0, other_faiths = -0.8}]]},
	posts = {name = "Who gets the posts", picks = [
		["The great families, as always", "Lords are happy. Nobody else gets in", {lords = 0.35, low = -0.3, standing = 0.1}],
		["Whoever passes the test", "Weavers' sons with keys. The great families mind", {lords = -0.25, low = 0.5, income = 1.08, standing = 0.1}]]},
	tolls = {name = "Roads and tolls", picks = [
		["One toll, at the gate", "Trade grows. The river lords lose their cut", {income = 0.95, traders = 0.5, lords = -0.08}],
		["A toll at every bridge", "More now, and less later", {income = 1.14, traders = -0.6}]]},
	army = {name = "The army", picks = [
		["Paid in coin, on the first", "It costs, and it holds", {pay = 22, garrison = 1.0, standing = 0.2}],
		["Paid in land", "It's cheap. Every captain's a small king", {pay = 0, garrison = 0.75, lords = 0.1}]]},
}


static func begin(w: World) -> void:
	w.s.reign = {laws = {tax = 1, faith = 1, posts = 0, tolls = 0, army = 1}, changed = {}, standing = 48.0 + minf(w.s.renown / 40.0, 14.0), gov = {}, waiting = 1, plot = {}, vassals = [], since = w.s.day, crowned = -1.0, low = 0, lost = 0}


static func law(w: World, id: String) -> Dictionary:
	return LAWS[id].picks[w.s.reign.laws[id]][2]


static func sum(w: World, key: String) -> float:
	var n := 0.0
	for id in LAWS:
		n += law(w, id).get(key, 0.0)
	return n + Crowns.custom(w, key)


static func mine(w: World) -> Array:
	return w.s.cities.keys().filter(func(c): return w.s.cities[c].realm == "mine")


static func add(w: World, n: float) -> void:
	if w.s.get("reign", {}).is_empty():
		return
	w.s.reign.standing = clampf(w.s.reign.standing + n, 0, 100)


static func pass_law(w: World, id: String, pick: int) -> void:
	w.s.reign.laws[id] = pick
	w.s.reign.changed[id] = w.s.day
	add(w, -2)
	w.tell("New law. %s: %s." % [LAWS[id].name, LAWS[id].picks[pick][0].to_lower()], true)


static func income(w: World) -> int:
	var k := 1.0
	for id in LAWS:
		k *= law(w, id).get("income", 1.0)
	var n := 0.0
	for c in mine(w):
		var v: float = (60 + sqrt(float(World.data.cities[c].people)) * 9) * Estate.city_times(w, c)
		var g: String = w.s.reign.gov.get(c, "")
		if g != "" and World.data.comps.has(g):
			v *= 1.10 + World.data.comps[g].skills.get("trade", 0) * 0.03
		elif g == "":
			v *= 0.8       # it sticks to somebody's fingers
		n += v
	n = n * k * Crowns.custom_income(w) * (0.75 + w.s.reign.standing / 200.0)
	n += w.s.reign.vassals.size() * 150 + Estate.cities_weekly(w)
	n -= mine(w).size() * sum(w, "pay") * 2.0
	return int(n)


## Once a week.
static func week(w: World) -> void:
	var r: Dictionary = w.s.reign
	var cities := mine(w)
	if cities.is_empty():
		fall(w, "Your last city's gone. You've a horse, some men, and a very good story.")
		return
	add(w, sum(w, "standing") + (50.0 - r.standing) * 0.045 + (w.charm() - 2) * 0.05)
	if r.waiting < 6 and w.rng.randf() < 0.75:
		r.waiting += 1
	if r.waiting >= 5:
		add(w, -0.8)
	# Who likes the laws
	for id in w.s.lords:
		var L: Dictionary = World.data.lords[id]
		if w.s.lords[id].realm == "mine":
			w.like_lord(id, sum(w, "lords") * 2.0 + (0.3 if r.standing > 60 else -0.2))
		if sum(w, "other_faiths") < 0.0 and L.faith != w.s.me.faith:
			w.like_lord(id, sum(w, "other_faiths"))
	for id in ["weavers", "outside", "artisans", "jats"]:
		w.stand(id, sum(w, "low"))
	for id in ["khatris", "banjaras"]:
		w.stand(id, sum(w, "traders"))
	for v in World.data.villages:
		if w.s.cities[World.data.villages[v].city].realm == "mine":
			w.s.villages[v].rel = clampf(w.s.villages[v].rel + sum(w, "villages"), -100, 100)
	for c in cities:
		w.s.cities[c].garrison = mini(w.s.cities[c].garrison, maxi(20, int(w.s.cities[c].full * sum(w, "garrison"))))
	_rebels(w, cities)
	_plot(w)
	if w.s.emperor:
		if w.s.cities.delhi.realm != "mine" or w.s.cities.agra.realm != "mine":
			r.lost += 1
			if r.lost == 1:
				w.tell("You can't be Emperor of Hindustan without Delhi and Agra. People have started to say so.", true)
			elif r.lost > 8:
				w.s.emperor = false
				add(w, -25)
				w.tell("They've stopped reading your name in the mosques. Somebody else's face is on the new coins.", true)
				w.news.append({kind = "reign", what = "deposed"})
		else:
			r.lost = 0


static func _rebels(w: World, cities: Array) -> void:
	var r: Dictionary = w.s.reign
	if r.standing >= 38.0:
		r.low = 0
		return
	r.low += 1
	if r.low == 1:
		w.tell("Two governors have stopped answering letters. A third has answered with a poem.", true)
		return
	if r.standing < 28.0 and r.low > 2 and w.rng.randf() < 0.16 + (28.0 - r.standing) * 0.01:
		var pool := cities.filter(func(c): return c != w.s.at and not _loyal(w, r.gov.get(c, "")))
		if pool.is_empty():
			return
		var c: String = pool[w.rng.randi() % pool.size()]
		var to: String = World.data.cities[c].realm
		if to == "mine" or not w.s.realms[to].alive or to in r.vassals:
			var alive: Array = World.data.realms.keys().filter(func(o): return w.s.realms[o].alive and not o in r.vassals)
			if alive.is_empty():
				return
			alive.sort_custom(func(a, b): return w.gap_between(a, "mine") < w.gap_between(b, "mine"))
			to = alive[0]
		w.tell("%s has shut its gates on your tax men, and sent its keys to %s." % [World.data.cities[c].name, w.realm_name(to)], true)
		w.take_city(c, to)
		w.s.wars[World.pair("mine", to)] = w.s.day
		r.gov.erase(c)


static func _loyal(w: World, g: String) -> bool:
	if g == "":
		return false
	return w.s.comps[g].like > 35 if w.s.comps.has(g) else w.s.lords[g].rel > 25


## Plots grow where you're not loved. There's always a warning first.
static func _plot(w: World) -> void:
	var r: Dictionary = w.s.reign
	if not r.plot.is_empty():
		r.plot.weeks += 1
		if r.plot.weeks >= 3:
			w.news.append({kind = "reign", what = "plot"})
		return
	var odds: float = 0.008 + maxf(0.0, 55.0 - r.standing) * 0.0012 + (0.012 if w.s.emperor else 0.0)
	if w.rng.randf() > odds * (0.6 + 0.4 * w.s.wild):
		return
	var pool: Array = w.s.lords.keys().filter(func(id): return w.s.lords[id].realm == "mine" and w.s.lords[id].held == "" and w.s.lords[id].rel < 40)
	if pool.is_empty():
		pool = w.s.lords.keys().filter(func(id): return w.s.lords[id].held == "" and w.s.lords[id].rel < 0)
	if pool.is_empty():
		return
	pool.sort_custom(func(a, b): return w.s.lords[a].mood < w.s.lords[b].mood)      # the angriest of them
	r.plot = {who = pool[w.rng.randi() % mini(3, pool.size())], weeks = 0, guard = 0.0, known = false}
	w.news.append({kind = "reign", what = "whisper"})


## The chance, in a hundred, that the plot works.
static func plot_odds(w: World) -> int:
	var r: Dictionary = w.s.reign
	return clampi(int(62 - r.standing * 0.3 - r.plot.guard - w.best("talk") * 2 - w.charm()), 5, 85)


static func plot_ends(w: World) -> bool:
	var r: Dictionary = w.s.reign
	var worked := w.rng.randf() * 100.0 < plot_odds(w)
	var who: String = r.plot.who
	r.plot = {}
	if worked:
		w.s.hp = 15.0
		add(w, -14)
		w.s.morale = maxf(0, w.s.morale - 15)
	else:
		add(w, 6)
		w.s.lords[who].held = "you"
		w.s.lords[who].realm = World.data.lords[who].realm if w.s.realms[World.data.lords[who].realm].alive else "mine"
	return worked


# --- Winning people over ---------------------------------------------------------

## Will this lord leave his master for you? A number out of a hundred.
static func turn_odds(w: World, id: String) -> int:
	var st: Dictionary = w.s.lords[id]
	return clampi(int((50.0 - st.mood) * 0.7 + st.rel * 0.9 + (w.s.reign.standing - 50) * 0.6 + w.charm() * 4 + w.best("talk") * 2 - 22 - (15 if World.data.lords[id].rank == "great" else 0)), 0, 95)


static func turn(w: World, id: String) -> bool:
	var was: String = w.s.lords[id].realm
	if w.rng.randf() * 100.0 >= turn_odds(w, id):
		w.like_lord(id, -8)
		return false
	w.s.lords[id].realm = "mine"
	var p := w.party(w.s.lords[id].party) if w.s.lords[id].party >= 0 else {}
	if not p.is_empty():
		p.realm = "mine"
		p.path = []
	w.like_realm(was, -18)
	add(w, 2)
	w.tell("%s has come over to you, with %d men and a list of complaints." % [w.lord_name(id), int(World.data.lords[id].men)], true)
	return true


static func strength(w: World) -> float:
	var n := w.power() + w._strength("mine") * 1.6
	for c in mine(w):
		n += w.s.cities[c].garrison * 0.6
	return n


static func kneel_odds(w: World, realm: String) -> int:
	var his: float = w._strength(realm) * 1.7 + 40.0
	for c in w.s.cities:
		if w.s.cities[c].realm == realm:
			his += w.s.cities[c].garrison * 0.8
	var ratio := strength(w) / his
	return clampi(int((ratio - 1.4) * 34.0 + (w.s.reign.standing - 50) * 0.5 + (22 if w.s.emperor else 0) + w.s.realms[realm].rel * 0.25 + w.charm() * 1.5), 0, 95)


static func kneel(w: World, realm: String) -> bool:
	if w.rng.randf() * 100.0 >= kneel_odds(w, realm):
		w.like_realm(realm, -12)
		return false
	w.s.reign.vassals.append(realm)
	w.s.wars.erase(World.pair("mine", realm))
	w.s.truce[World.pair("mine", realm)] = 1.0e9
	add(w, 5)
	w.add_renown(40)
	w.tell("%s has knelt, and pays you tribute." % World.cap(w.realm_name(realm)), true)
	return true


## Every king gone or kneeling: Samrat Chakravartin, the wheel-turner.
static func whole(w: World) -> bool:
	return w.s.emperor and World.data.realms.keys().all(func(r): return not w.s.realms[r].alive or r in w.s.reign.vassals)


static func crown(w: World) -> void:
	w.s.emperor = true
	w.s.reign.crowned = w.s.day
	add(w, 15)
	w.add_renown(500)
	for r in ["dara", "aurangzeb", "shuja", "murad"]:
		if w.s.realms[r].alive and not r in w.s.reign.vassals:
			w.s.wars[World.pair("mine", r)] = w.s.day
	w.tell("Your name's been read from every pulpit in Hindustan. You're the Emperor.", true)


static func fall(w: World, why: String) -> void:
	for g in w.s.reign.gov.values():
		if w.s.comps.has(g) and w.s.comps[g].state == "gov":
			w.s.comps[g].state = ""
	for k in w.s.wars.keys():
		if "mine" in k.split("+"):
			w.s.wars.erase(k)
	for id in w.s.lords:
		if w.s.lords[id].realm == "mine":
			w.s.lords[id].realm = w.s.cities[World.data.lords[id].city].realm
			var p := w.party(w.s.lords[id].party) if w.s.lords[id].party >= 0 else {}
			if not p.is_empty():
				p.realm = w.s.lords[id].realm
	w.s.own = ""
	w.s.emperor = false
	w.s.reign = {}
	w.s.renown *= 0.6
	w.tell(why, true)
	w.news.append({kind = "reign", what = "fallen"})


static func appoint(w: World, city: String, who: String) -> void:
	recall(w, city)
	for c in w.s.reign.gov.keys():
		if w.s.reign.gov[c] == who:
			w.s.reign.gov.erase(c)
	w.s.reign.gov[city] = who
	if w.s.comps.has(who):
		w.s.comps[who].state = "gov"
		w.s.comps[who].like = minf(100, w.s.comps[who].like + 6)
	else:
		w.like_lord(who, 12)


static func recall(w: World, city: String) -> void:
	var g: String = w.s.reign.gov.get(city, "")
	if g != "" and w.s.comps.has(g):
		w.s.comps[g].state = "with"
	elif g != "":
		w.like_lord(g, -10)
	w.s.reign.gov.erase(city)
