class_name Suitors
extends RefCounted
## Lords who come to you: because their king's finished, because you hold the city they were born in, or because they've had enough of him.
## In the save: s.suitors {lord: the day you may hear from him again}.

const WAIT := 90.0
const SEND := 120.0


## How much he wants to, 0 to 100, and why.
static func pull(w: World, id: String) -> Array:
	var l: Dictionary = World.data.lords[id]
	var st: Dictionary = w.s.lords[id]
	var why: Array = []
	var was: String = st.realm
	var held := Purse.cities(w, was).size()
	if held == 0: why.append([60, "His king's finished, and he's got men to feed and nobody to follow."])
	elif w.at_war("mine", was) and Reign.strength(w) > (w._strength(was) * 1.7 + held * 40.0) * 2.0: why.append([24, "He's seen your army and he's seen his king's, and he can count."])
	if w.s.cities[l.city].realm == "mine": why.append([44, "You hold %s, where his father's buried. He'd like to go home." % World.data.cities[l.city].name])
	if st.mood < 45.0: why.append([45.0 - st.mood, "He's had nothing from his king but letters."])
	if st.rel > 10.0: why.append([st.rel * 0.4, "He's always spoken well of you, even when it wasn't wise."])
	if st.rel < -10.0: why.append([st.rel * 0.45, ""])
	why.append([(w.s.reign.standing - 48.0) * 0.5, "People say that your word's good."])
	if empty(w).size() > 0: why.append([10, "He's heard that you've more cities than people to keep them."])
	var n := 0.0
	for x in why: n += x[0]
	why = why.filter(func(x): return x[1] != "" and x[0] > 0.0)
	why.sort_custom(func(a, b): return a[0] > b[0])
	return [clampf(n, 0.0, 100.0), why[0][1] if not why.is_empty() else ""]


## Your cities without a governor.
static func empty(w: World) -> Array:
	return Reign.mine(w).filter(func(c): return w.s.reign.gov.get(c, "") == "")


static func week(w: World) -> void:
	if w.s.own == "" or w.s.reign.is_empty():
		return
	var book: Dictionary = w.s.get_or_add("suitors", {})
	var ready: Array = []
	for id in w.s.lords:
		var st: Dictionary = w.s.lords[id]
		if st.realm == "mine" or st.held != "" or st.get("retired", false) or book.get(id, -1.0) > w.s.day or World.data.lords[id].rank == "ruler" and w.s.realms.get(st.realm, {alive = false}).alive:
			continue
		if World.data.lords[id].rank == "ruler":
			continue      # a king doesn't ask for a post
		var p: float = pull(w, id)[0]
		if p >= 34.0 and w.rng.randf() < p / 130.0:
			ready.append([p, id])
	ready.sort()
	ready.reverse()
	for x in ready.slice(0, 2):
		book[x[1]] = w.s.day + WAIT
		w.news.append({kind = "suitor", id = x[1]})
	# One of your own, with nothing to do, looks at a city with nobody in it
	if ready.is_empty() and not empty(w).is_empty() and w.rng.randf() < 0.35:
		var idle: Array = w.s.lords.keys().filter(func(id): return w.s.lords[id].realm == "mine" and w.s.lords[id].held == "" and not w.s.lords[id].get("retired", false) and not id in w.s.reign.gov.values() and book.get(id, -1.0) < w.s.day)
		if not idle.is_empty():
			idle.sort_custom(func(a, b): return w.s.lords[a].mood + w.s.lords[a].rel < w.s.lords[b].mood + w.s.lords[b].rel)
			book[idle[0]] = w.s.day + WAIT
			w.news.append({kind = "suitor", id = idle[0]})


## The city he'd like best: his own, or the nearest to it.
static func wish(w: World, id: String) -> String:
	var free := empty(w)
	if free.is_empty():
		return ""
	var at: Vector2 = World.data.cities[World.data.lords[id].city].at
	free.sort_custom(func(a, b): return World.data.cities[a].at.distance_to(at) < World.data.cities[b].at.distance_to(at))
	return free[0]


static func take(w: World, id: String, city := "", village := "") -> void:
	var was: String = w.s.lords[id].realm
	if was != "mine":
		Factions.move(w, id, "mine")
		w.s.lords[id].men = maxi(w.s.lords[id].men, int(float(World.data.lords[id].men) * 0.5))
		if w.s.realms.has(was) and w.s.realms[was].alive:
			w.like_realm(was, -8)
		w.tell("%s has sworn to you, with %d men." % [w.lord_name(id), w.s.lords[id].men], true)
		w.add_renown(4)
	w.s.lords[id].mood = 82.0 if city != "" else (74.0 if village != "" else 50.0)
	w.like_lord(id, 18 if city != "" else (12 if village != "" else 2))
	if city != "":
		Reign.appoint(w, city, id)
	if village != "":
		w.s.fiefs.erase(village)


static func refuse(w: World, id: String) -> void:
	w.like_lord(id, -10)
	w.s.get_or_add("suitors", {})[id] = w.s.day + SEND
	if w.s.lords[id].realm == "mine":
		w.s.lords[id].mood = maxf(0.0, w.s.lords[id].mood - 8.0)


## The best man for every empty post: companions you trust first, then lords who think well of you. Returns how many were filled.
static func fill_posts(w: World) -> int:
	var n := 0
	for c in empty(w):
		var best := ""
		var top := 20.0
		for id in w.s.lords:
			var st: Dictionary = w.s.lords[id]
			if st.realm != "mine" or st.held != "" or st.get("retired", false) or id in w.s.reign.gov.values():
				continue
			var v: float = 50.0 + st.rel * 0.6 + st.mood * 0.3 - World.data.cities[World.data.lords[id].city].at.distance_to(World.data.cities[c].at) * 0.02
			if v > top:
				top = v
				best = id
		if best != "":
			Reign.appoint(w, c, best)
			n += 1
	return n
