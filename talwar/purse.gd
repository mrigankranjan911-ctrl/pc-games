class_name Purse
extends RefCounted
## What kings live on. Every ruler has a treasury: cities and villages fill it, soldiers empty it, and a king who can't pay finds out who his friends are.
## In the save: realms[id].gold, owed (weeks behind), levy (is he squeezing?), book (last week, line by line). s.lent [{realm, sum, due}].

const WALL := 0.45        ## a week's pay for a man on a wall
const HOME := 0.35        ## a lord's man at home, who lives on the lord's land
const FIELD := 1.7       ## the same man on campaign, with a horse to feed
const RECRUIT := 8.0
const WEEKS := {strong = 15.0, moderate = 11.0, weak = 8.0}


static func catch_up(w: World) -> void:
	w.s.merge({lent = []})
	for r in w.s.realms:
		var st: Dictionary = w.s.realms[r]
		if not st.has("gold"):
			st.merge({gold = 0.0, owed = 0, levy = false, book = []})
			st.gold = takes(w, r) * WEEKS[World.data.realms[r].power]


static func cities(w: World, r: String) -> Array:
	return w.s.cities.keys().filter(func(c): return w.s.cities[c].realm == r)


static func fighting(w: World, r: String) -> bool:
	return (w.s.realms.keys() + ["mine"]).any(func(o): return w.at_war(r, o))


## Week by week: [[what, rupees]].
static func lines(w: World, r: String) -> Array:
	var st: Dictionary = w.s.realms[r]
	var held := cities(w, r)
	var city := 0.0
	var wall := 0
	for c in held:
		var d: Dictionary = w.s.cities[c]
		city += (60 + sqrt(float(World.data.cities[c].people)) * 9) * Estate.city_times(w, c) * (0.3 if d.siege > 0.0 else 1.0)
		wall += d.garrison
	var land := 0.0
	for v in w.s.villages:
		if w.s.cities[World.data.villages[v].city].realm == r and not Estate.burnt(w, v) and not v in w.s.fiefs and not w.s.leases.has(v):
			land += 14.0 + w.s.villages[v].wealth * 0.5
	var k: float = 1.3 if st.get("levy", false) else 1.0
	var shut: bool = st.get("run", 0.0) > w.s.day      # no banker will advance him a rupee
	# The further a city is from the king, the more of its money stops on the way.
	var leak := (city + land) * k * minf(0.6, 0.065 * (held.size() - 1))
	var home := 0
	var field := 0
	var war := fighting(w, r)
	for id in w.s.lords:
		var l: Dictionary = w.s.lords[id]
		if l.realm != r or l.held != "":
			continue
		var p: Dictionary = w.party(l.party) if l.party >= 0 else {}
		if p.is_empty(): home += l.men
		elif war: field += p.men
		else: home += p.men
	var out := [["Cities and tolls", city * k], ["Villages", land * k]]
	if shut: out.append(["Bankers who won't advance him the taxes", -(city + land) * k * 0.45])
	if leak > 0.0: out.append(["Lost between the village and the treasury", -leak])
	out.append(["Garrisons: %d men" % wall, -wall * WALL])
	out.append(["Lords' men at home: %d" % home, -home * HOME])
	if field > 0: out.append(["Armies on campaign: %d men" % field, -field * FIELD])
	out.append(["The court: elephants, poets, relations", -(city + land) * 0.18])
	return out


static func takes(w: World, r: String) -> float:
	return lines(w, r).reduce(func(a, l): return a + maxf(0.0, l[1]), 0.0)


static func spends(w: World, r: String) -> float:
	return -lines(w, r).reduce(func(a, l): return a + minf(0.0, l[1]), 0.0)


static func over(w: World, r: String) -> float:
	return lines(w, r).reduce(func(a, l): return a + l[1], 0.0)


## How many weeks he could go on paying if nothing came in.
static func weeks(w: World, r: String) -> float:
	return w.s.realms[r].gold / maxf(1.0, spends(w, r))


static func word(w: World, r: String) -> String:
	var owed: int = w.s.realms[r].owed
	if owed > 0:
		return "hasn't paid his men for %d week%s" % [owed, "" if owed == 1 else "s"]
	var n := weeks(w, r)
	if n < 4.0: return "is down to his last few weeks' pay"
	if n < 12.0: return "can pay his men for %d weeks" % int(n)
	return "has half a year's pay put by" if n < 30.0 else "has more money than he can count"


## New soldiers cost money. A king who owes wages gets none.
static func hire(w: World, r: String, n: int) -> bool:
	if not w.s.realms.has(r):
		return true
	var st: Dictionary = w.s.realms[r]
	if st.owed > 0 or st.get("run", 0.0) > w.s.day or st.gold < n * RECRUIT + st.get("cost", 0.0) * 1.8 * (1.0 - float(World.data.realms[r].aggr)):      # a careful king keeps some back. A bold one doesn't
		return false
	st.gold -= n * RECRUIT
	return true


## A city's been stormed. Somebody carries out the money.
static func sacked(w: World, city: String, was: String, by: String) -> void:
	var n: float = 120.0 + w.s.cities[city].wealth * 8.0
	if w.s.realms.has(was):
		var share: float = w.s.realms[was].gold / maxf(1.0, cities(w, was).size() + 1.0) * 0.6
		w.s.realms[was].gold -= share
		n += share
	if w.s.realms.has(by):
		w.s.realms[by].gold += n


## The monsoon. Three weeks' warning, and then it comes or it doesn't.
static func rains(w: World) -> void:
	var day := int(w.s.day) % 365
	var late: Dictionary = w.s.get("rains", {})
	if day == 100 and w.rng.randf() < 0.35 + 0.15 * w.s.wild:
		var c: String = w.s.cities.keys()[w.rng.randi() % w.s.cities.size()]
		w.s.rains = {at = c, fail = w.rng.randf() < 0.6}
		w.tell("The rains are late round %s. Grain dealers have begun to buy. When it's as late as this, it fails three years in five." % World.data.cities[c].name, true)
	elif day == 125 and not late.is_empty():
		w.s.rains = {}
		if not late.fail:
			w.tell("It's raining at last round %s. People are standing out in it with their mouths open." % World.data.cities[late.at].name, true)
			return
		var dry := dry_cities(w, late.at)
		for v in w.s.villages:
			if World.data.villages[v].city in dry:
				w.s.villages[v].wealth = maxf(3.0, w.s.villages[v].wealth * (0.85 if Estate.has(w.s.villages[v], "well") or Estate.has(w.s.villages[v], "granary") else 0.45))
		for c in dry:
			for g in ["grain", "rice", "lentils"]:
				w.s.cities[c].mult[g] = minf(3.2, w.s.cities[c].mult[g] * (1.2 if Estate.has(w.s.cities[c], "stores") else 2.0))
			w.s.cities[c].wealth = maxf(5.0, w.s.cities[c].wealth - 10.0)
		w.tell("The rains have failed from %s. Bread's doubled, and so has the price of being a king there." % " to ".join(PackedStringArray([World.data.cities[dry[0]].name, World.data.cities[dry[-1]].name])) if dry.size() > 1 else "The rains have failed round %s. Bread's doubled." % World.data.cities[dry[0]].name, true)


static func dry_cities(w: World, at: String) -> Array:
	var here: Vector2 = World.data.cities[at].at
	var all: Array = World.data.cities.keys().filter(func(c): return World.data.cities[c].at.distance_to(here) < 260.0)
	all.sort_custom(func(a, b): return World.data.cities[a].at.distance_to(here) < World.data.cities[b].at.distance_to(here))
	return all


static func week(w: World) -> void:
	for r in w.s.realms:
		var st: Dictionary = w.s.realms[r]
		if not st.alive:
			continue
		st.book = lines(w, r)
		st.cost = st.book.reduce(func(a, l): return a - minf(0.0, l[1]), 0.0)
		st.gold += st.book.reduce(func(a, l): return a + l[1], 0.0)
		if st.gold < st.cost * 0.3:       # somebody always waits when it's this low
			st.gold = maxf(0.0, st.gold)
			st.owed += 1
			_unpaid(w, r, st)
		elif st.owed > 0:
			st.owed = maxi(0, st.owed - 1)
			if st.owed == 0:
				w.tell("%s has paid his men again." % World.cap(w.realm_name(r)))
		var n := weeks(w, r)
		if not st.levy and n < 5.0:
			st.levy = true
			w.tell("%s has raised the taxes. There are collectors on every road." % World.cap(w.realm_name(r)), r == w.s.serve)
		elif st.levy and n > 14.0:
			st.levy = false
		if n > 12.0:
			_spend(w, r, st, n)
	for l in w.s.lent.duplicate():
		if w.s.day >= l.due and not l.get("late", false):
			_due(w, l)


## Too much money is a marble dome waiting to happen.
static func _spend(w: World, r: String, st: Dictionary, n: float) -> void:
	var held := cities(w, r).filter(func(c): return w.s.cities[c].work.is_empty() and w.s.cities[c].siege <= 0.0)
	if not held.is_empty() and w.rng.randf() < 0.02 + n * 0.001:
		var c: String = held[w.rng.randi() % held.size()]
		var b := Estate.they_build(w, c, w.s.cities[c])
		if b != "": st.gold -= Estate.CITY[b][1]
	st.gold -= (st.gold - 12.0 * spends(w, r)) * 0.08


static func _unpaid(w: World, r: String, st: Dictionary) -> void:
	var name_ := World.cap(w.realm_name(r))
	if st.owed == 1:
		w.tell("%s can't pay his army this week." % name_, r == w.s.serve or w.at_war(r, w.my_realm()))
	if st.owed < 2:
		return
	for c in cities(w, r):
		w.s.cities[c].garrison = maxi(15, int(w.s.cities[c].garrison * 0.95))
	for id in w.s.lords:
		var l: Dictionary = w.s.lords[id]
		if l.realm != r or l.held != "":
			continue
		var p: Dictionary = w.party(l.party) if l.party >= 0 else {}
		if p.is_empty(): l.men = int(l.men * 0.94)
		else: p.men = maxi(1, int(p.men * 0.94))
	if st.owed < 4:
		return
	# One lord a week at most, and the hungry ones first.
	var hungry: Array = w.s.lords.keys().filter(func(id): return w.s.lords[id].realm == r and w.s.lords[id].held == "" and World.data.lords[id].rank != "ruler")
	hungry.sort_custom(func(a, b): return hunger(a) > hunger(b))
	for id in hungry:
		if w.rng.randf() < 0.05 * hunger(id):
			var to := better(w, r)
			if to != "":
				leave(w, id, to)
			return


static func hunger(id: String) -> float:
	return {gold = 2.0, land = 1.7, throne = 1.5, office = 1.4, fame = 1.0, battle = 0.8}.get(World.data.lords[id].wants, 0.5)


## The nearest king who pays.
static func better(w: World, r: String) -> String:
	var top := ""
	var near := 330.0
	for o in w.s.realms:
		if o != r and w.s.realms[o].alive and w.s.realms[o].owed == 0 and weeks(w, o) > 8.0:
			var g := w.gap_between(r, o)
			if g < near:
				near = g
				top = o
	if w.s.own != "" and w.s.reign.standing > 50 and w.s.money > w.wages() * 4 and w.gap_between(r, "mine") < near:
		top = "mine"
	return top


static func leave(w: World, id: String, to: String) -> void:
	var was: String = w.s.lords[id].realm
	w.s.lords[id].realm = to
	w.s.left_over_pay = w.s.get("left_over_pay", 0) + 1
	var p: Dictionary = w.party(w.s.lords[id].party) if w.s.lords[id].party >= 0 else {}
	if not p.is_empty():
		p.realm = to
		p.path = []
	w.tell("%s has left %s for %s. He says it isn't about the money. It's about the money." % [w.lord_name(id), w.realm_name(was), w.realm_name(to)], true)


# --- Lending to kings -----------------------------------------------------------

static func loan_size(w: World, r: String) -> int:
	return clampi(int(spends(w, r) * 4.0 / 100.0) * 100, 300, 4000)


static func owes(w: World, r: String) -> Dictionary:
	for l in w.s.lent:
		if l.realm == r: return l
	return {}


static func lend(w: World, r: String) -> void:
	var n := loan_size(w, r)
	w.s.money -= n
	w.s.realms[r].gold += n
	w.s.realms[r].owed = maxi(0, w.s.realms[r].owed - 4)
	w.s.lent.append({realm = r, sum = int(n * 1.25), due = w.s.day + 120.0})
	w.like_realm(r, 14)
	w.like_lord(w.ruler_of(r), 14)
	w.deed("trade", 2)


static func _due(w: World, l: Dictionary) -> void:
	var st: Dictionary = w.s.realms[l.realm]
	if not st.alive:
		w.s.lent.erase(l)
		w.tell("You lent %d rupees to a king who isn't one any more." % l.sum, true)
	elif st.gold > l.sum + spends(w, l.realm) * 2.0:
		st.gold -= l.sum
		w.s.money += l.sum
		Estate.earn(w, "Repaid by %s" % w.realm_name(l.realm), l.sum)
		w.s.lent.erase(l)
		w.tell("%s has paid you back, with interest: %d rupees." % [World.cap(w.realm_name(l.realm)), l.sum], true)
	else:
		l.late = true
		w.tell("%s can't pay back your %d rupees. Go and see his court about it." % [World.cap(w.realm_name(l.realm)), l.sum], true)


static func forgive(w: World, l: Dictionary) -> void:
	w.s.lent.erase(l)
	w.like_realm(l.realm, 30)
	w.like_lord(w.ruler_of(l.realm), 30)
	w.add_renown(15)
	w.deed("honour", 3)


static func wait(w: World, l: Dictionary) -> void:
	l.late = false
	l.sum = int(l.sum * 1.25)
	l.due = w.s.day + 90.0


## Everybody hears that the king can't pay his debts. It's true, which is what makes it unforgivable.
static func shame(w: World, l: Dictionary) -> void:
	w.s.lent.erase(l)
	var st: Dictionary = w.s.realms[l.realm]
	st.gold = 0.0
	st.owed += 4
	st.run = w.s.day + 84.0
	w.like_realm(l.realm, -50)
	w.like_lord(w.ruler_of(l.realm), -60)
	for id in w.s.lords:
		if w.s.lords[id].realm == l.realm and World.data.lords[id].rank != "ruler" and hunger(id) >= 1.4:
			w.like_lord(id, 8)
	w.deed("trade", 3)
	w.stand("khatris", 8)
	w.tell("By evening every banker between Kabul and Goa knows that %s can't pay." % w.realm_name(l.realm), true)
