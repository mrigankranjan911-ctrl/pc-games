class_name Crowns
extends RefCounted
## Every kingdom's own road: four royal tasks for its ruler, and three ways to its throne. Rules only.
## Tasks come from data/missions.txt, thrones from data/thrones.txt.

static var tasks := {}      # realm: [4 tasks]
static var thrones := {}    # realm: throne


static func load_data() -> void:
	if not tasks.is_empty():
		return
	var e := {}
	for line: String in _lines("missions"):
		var t := line.substr(1).strip_edges()
		match line[0]:
			"@":
				var p := _bits(t)
				var head: PackedStringArray = p[0].split(" ")
				e = {realm = head[0], step = int(head[1]), what = Array(p[1].split(" ")), title = p[2], says = "", done = "", picks = []}
				tasks.get_or_add(head[0], []).append(e)
			":": e.says = t
			"~": e.done = t
			">":
				var p := _bits(t)
				var o := {text = p[0], after = p[1], needs = "", does = p[-1]}
				if p.size() > 3:
					o.needs = p[2].trim_prefix("needs ")
				e.picks.append(o)
	for line: String in _lines("thrones"):
		var t := line.substr(1).strip_edges()
		match line[0]:
			"@":
				var p := _bits(t)
				e = {realm = p[0], name = p[1], man = p[2], woman = p[3], pic = p[4], crowning = p[5], needs = [] if p[6] == "-" else Array(p[6].split(", ")), custom = {}}
				if p[7] != "-":
					for k in p[7].split(", "):
						e.custom[k.split(" ")[0]] = float(k.split(" ")[1])
				thrones[p[0]] = e
			":": e.hall = t
			"=": e.words = t
			"^": e.heir = t
			"!": e.coup = t
			"~": e.rite = t


static func _lines(from: String) -> Array:
	var out: Array = []
	var f := FileAccess.open("res://data/%s.txt" % from, FileAccess.READ)
	while f and not f.eof_reached():
		var l := f.get_line().strip_edges()
		if l != "" and l[0] in "@:~>=^!":
			out.append(l)
	return out


static func _bits(t: String) -> Array:
	return Array(t.split("|")).map(func(x): return x.strip_edges())


# --- The four royal tasks --------------------------------------------------------

## {step: tasks finished, on: {the task you're on}, last: the day you finished one}
static func road(w: World, realm: String) -> Dictionary:
	return w.s.get_or_add("roads", {}).get_or_add(realm, {step = 0, on = {}, last = -99.0})


static func next_task(w: World, realm: String) -> Dictionary:
	var r := road(w, realm)
	return tasks[realm][r.step] if r.step < tasks.get(realm, []).size() else {}


## Why he won't give you the next one yet, or "" if he will.
static func bar(w: World, realm: String) -> String:
	var r := road(w, realm)
	if next_task(w, realm).is_empty():
		return "He's nothing left to ask of you"
	if w.s.serve != realm:
		return "You've got to be in his service"
	if r.step >= 2 and w.s.rank < 2:
		return "He keeps this one for a noble who's sworn to him"
	if w.s.day - r.last < 5.0:
		return "Give him a few days"
	return ""


static func take(w: World, realm: String) -> void:
	var t := next_task(w, realm)
	road(w, realm).on = {n = 0, ready = false}
	if t.what[0] == "beat" and t.what[1] != "bandits":
		# There's always one of their columns about, so that you needn't hunt the whole map.
		for i in int(t.what[2]):
			_column(w, t.what[1], realm)
	elif t.what[0] == "beat":
		for i in int(t.what[2]):
			_gang(w, realm)


static func _near(w: World, realm: String) -> Vector2:
	var at: Vector2 = World.data.cities[World.data.realms[realm].capital].at
	for i in 40:
		var p := at + Vector2.from_angle(w.rng.randf() * TAU) * w.rng.randf_range(35, 80)
		if World.land_code(p) != 0:
			return p
	return at


static func _column(w: World, foe: String, realm: String) -> void:
	var p := w.new_party("bandits", _near(w, realm), clampi(int(12 + w.fit_men() * 0.6), 14, 55), 1.7)
	p.realm = foe
	p.home = p.pos
	p.name = "Column of %s" % w.realm_name(foe)
	p.task = realm


static func _gang(w: World, realm: String) -> void:
	var p := w.new_party("bandits", _near(w, realm), clampi(int(10 + w.fit_men() * 0.5), 10, 45), 1.35)
	p.home = p.pos
	p.task = realm


static func on(w: World, realm: String) -> bool:
	return not road(w, realm).on.is_empty()


## Every day: if the column you're after has been eaten by somebody else, another turns up.
static func day(w: World) -> void:
	var realm := active(w)
	if realm == "":
		return
	var t := next_task(w, realm)
	if t.what[0] == "beat" and not road(w, realm).on.ready and not w.s.parties.any(func(x): return x.get("task", "") == realm and x.men > 0):
		if t.what[1] == "bandits":
			_gang(w, realm)
		else:
			_column(w, t.what[1], realm)


## The realm whose task you're on, if you still serve it.
static func active(w: World) -> String:
	var realm: String = w.s.serve
	return realm if realm != "" and on(w, realm) else ""


static func place_name(id: String) -> String:
	return World.data.cities[id].name if World.data.cities.has(id) else World.data.villages[id].name


## What's left to do, in words.
static func todo(w: World, realm: String) -> String:
	var t := next_task(w, realm)
	var o: Dictionary = road(w, realm).on
	if o.is_empty():
		return ""
	var a: Array = t.what
	match a[0]:
		"go": return "Ride to %s" % place_name(a[1])
		"bring": return "Bring %s loads of %s to %s (you have %d)" % [a[2], World.data.goods[a[1]].name.to_lower(), World.data.cities[World.data.realms[realm].capital].name, w.s.goods.get(a[1], 0)]
		"fight": return ("Fight the champion at %s, alone" if int(a[2]) == 1 else "Fight at %s") % place_name(a[1])
	if o.ready:
		return "Go back and tell %s" % w.lord_name(w.ruler_of(realm))
	return "Beat %s %s (%d so far). The gold flag shows the nearest, %s" % [a[2], "gangs of robbers" if a[1] == "bandits" else "columns of %s" % w.realm_name(a[1]), o.n, w.near_text(where(w, realm))]


## A column that your ruler sent you after: you may fight it whether or not there's a war.
static func is_column(p: Dictionary) -> bool:
	return p.get("task", "") != "" and p.realm != ""


## Where to look for it on the map, or Vector2.INF.
static func where(w: World, realm: String) -> Vector2:
	var t := next_task(w, realm)
	var home: Vector2 = World.data.cities[World.data.realms[realm].capital].at
	if t.what[0] in ["go", "fight"]:
		return World.data.cities[t.what[1]].at if World.data.cities.has(t.what[1]) else World.data.villages[t.what[1]].at
	if t.what[0] == "beat" and not road(w, realm).on.ready:
		var best := Vector2.INF
		for p in w.s.parties:
			if p.get("task", "") == realm and p.men > 0 and (not best.is_finite() or p.pos.distance_to(w.s.pos) < best.distance_to(w.s.pos)):
				best = p.pos
		if best.is_finite():
			return best
	return home


## Is the task finished, or its fight waiting, now that you're here? "done", "fight" or "".
static func here(w: World, place: String) -> String:
	var realm := active(w)
	if realm == "":
		return ""
	var a: Array = next_task(w, realm).what
	if a[0] == "go" and a[1] == place:
		return "done"
	if a[0] == "fight" and a[1] == place:
		return "fight"
	return ""


## Told of every party you beat.
static func beaten(w: World, p: Dictionary) -> void:
	var realm := active(w)
	if realm == "":
		return
	var a: Array = next_task(w, realm).what
	if a[0] != "beat":
		return
	var counts: bool = p.get("task", "") == realm or (p.kind == "bandits" and p.realm == "" if a[1] == "bandits" else p.realm == a[1])
	if not counts:
		return
	var o: Dictionary = road(w, realm).on
	o.n += 1
	if o.n >= int(a[2]) and not o.ready:
		o.ready = true
		w.tell("That's enough of them. %s will want to hear about it." % w.lord_name(w.ruler_of(realm)), true)


## Can you hand it in to him now?
static func can_hand_in(w: World, realm: String) -> bool:
	if not on(w, realm):
		return false
	var a: Array = next_task(w, realm).what
	if a[0] == "bring":
		return w.s.goods.get(a[1], 0) >= int(a[2])
	return a[0] == "beat" and road(w, realm).on.ready


static func hand_in(w: World, realm: String) -> void:
	var a: Array = next_task(w, realm).what
	if a[0] == "bring":
		w.effects("goods %s -%s" % [a[1], a[2]])


static func able(w: World, pick: Dictionary) -> bool:
	if pick.needs == "":
		return true
	var n: Array = pick.needs.split(" ")
	return (w.charm() if n[0] == "charm" else w.best(n[0])) >= int(n[1])


## Makes the choice, and closes the task.
static func choose(w: World, realm: String, pick: Dictionary) -> void:
	var r := road(w, realm)
	r.step += 1
	r.on = {}
	r.last = w.s.day
	w.effects(pick.does)
	w.like_realm(realm, 8)
	w.add_renown(8 + r.step * 5)
	w.add_xp(60 + r.step * 40)
	w.s.money += 60 + r.step * 60


# --- Three ways to a throne ----------------------------------------------------------

static func title(w: World, realm: String) -> String:
	return thrones[realm].woman if w.s.me.sex == "f" else thrones[realm].man


static func worn(w: World) -> Array:
	return w.s.get("crowns", [])


## What a crowning still needs: [[words, done], ...]
static func needs(w: World, realm: String) -> Array:
	var out: Array = []
	for n: String in thrones[realm].needs:
		var p := n.split(" ")
		match p[0]:
			"city": out.append(["%s in your hands" % World.data.cities[p[1]].name, w.s.cities[p[1]].realm == "mine"])
			"cities":
				var more := Reign.mine(w).size() - 1
				out.append(["%s more %s besides the capital" % [{"1": "One", "2": "Two", "3": "Three"}[p[1]], "city" if p[1] == "1" else "cities"], more >= int(p[1])])
			"renown": out.append(["%s renown (you have %d)" % [p[1], int(w.s.renown)], w.s.renown >= int(p[1])])
			"samaj": out.append(["%s at %s or better (now %d)" % [World.cap(World.data.samaj[p[1]].name), p[2], int(w.s.samaj[p[1]])], w.s.samaj[p[1]] >= int(p[2])])
			"money": out.append(["%s rupees for the day itself" % p[1], w.s.money >= int(p[1])])
			"skill": out.append(["%s of %s in your company" % [{talk = "Talk", trade = "Trade"}[p[1]], p[2]], w.best(p[1]) >= int(p[2])])
			"deed": out.append([{honour = "A name for honour", battle = "A name for battle", learning = "A name for learning", peace = "A name for peace"}[p[1]] + " (%d of %s)" % [int(w.s.deeds.get(p[1], 0)), p[2]], w.s.deeds.get(p[1], 0) >= int(p[2])])
			"lords":
				var n_ := fond(w, realm).size()
				out.append(["%s lords of the old court who wish you well (you have %d)" % [p[1], n_], n_ >= int(p[1])])
			"duel": out.append(["Beat the court's champion, alone", realm in w.s.get("duels", [])])
	return out


static func ready(w: World, realm: String) -> bool:
	return w.s.own != "" and not realm in worn(w) and thrones[realm].needs.size() > 0 and needs(w, realm).all(func(n): return n[1])


## Lords born to this realm who like you, wherever they serve now.
static func fond(w: World, realm: String) -> Array:
	return World.data.lords.keys().filter(func(id): return World.data.lords[id].realm == realm and World.data.lords[id].rank != "ruler" and w.s.lords[id].rel >= 30)


static func crown(w: World, realm: String) -> void:
	for n: String in thrones[realm].needs:
		if n.begins_with("money"):
			w.s.money -= int(n.split(" ")[1])
	w.s.get_or_add("crowns", []).append(realm)
	Reign.add(w, 14)
	w.add_renown(120)
	for id in World.data.lords:
		if World.data.lords[id].realm == realm:
			w.like_lord(id, 12)
	w.tell("You're the %s now." % title(w, realm), true)


## Reads a custom of every crown you wear, for the weekly sums.
static func custom(w: World, key: String) -> float:
	var n := 0.0
	for r in worn(w):
		if w.s.cities[World.data.realms[r].capital].realm == "mine":
			n += thrones[r].custom.get(key, 0.0) if key != "income" else 0.0
	return n


static func custom_income(w: World) -> float:
	var k := 1.0
	for r in worn(w):
		if w.s.cities[World.data.realms[r].capital].realm == "mine":
			k *= thrones[r].custom.get("income", 1.0)
	return k


## What stands between you and being named his heir.
static func heir_needs(w: World, realm: String) -> Array:
	var rel: float = w.s.lords[w.ruler_of(realm)].rel
	return [["All four of his tasks (you've done %d)" % road(w, realm).step, road(w, realm).step >= 4],
		["He'd trust you with anything: 70 (now %d)" % int(rel), rel >= 70],
		["400 renown (you have %d)" % int(w.s.renown), w.s.renown >= 400]]


static func heir(w: World, realm: String) -> void:
	_inherit(w, realm, 0)
	Reign.add(w, 16)
	w.add_renown(80)


## In a hundred.
static func coup_odds(w: World, realm: String) -> int:
	return clampi(8 + fond(w, realm).size() * 11 + Factions.lords(w, realm).filter(func(id): return w.s.lords[id].mood < 38.0).size() * 4 + w.best("talk") * 3 + w.charm() * 2 + w.s.skill.sword + road(w, realm).step * 3 + int(w.fit_men() / 5.0), 5, 85)


static func coup(w: World, realm: String) -> bool:
	var ruler := w.ruler_of(realm)
	if w.rng.randf() * 100.0 < coup_odds(w, realm):
		_inherit(w, realm, 30)
		w.s.lords[ruler].held = "you"
		w.like_lord(ruler, -90)
		Reign.add(w, -14)
		w.deed("lies", 4)
		w.deed("cruelty", 1)
		w.add_renown(40)
		return true
	w.lose_men(3 + w.fit_men() / 4)
	w.s.hp = 20.0
	w.s.serve = ""
	w.s.rank = 0
	w.s.fiefs.clear()
	w.like_lord(ruler, -120)
	w.like_realm(realm, -90)
	w.deed("lies", 4)
	return false


## His whole kingdom becomes yours. Lords who dislike you more than `strict` allows walk out to the nearest king.
static func _inherit(w: World, realm: String, strict: int) -> void:
	var ruler := w.ruler_of(realm)
	var cap_: String = World.data.realms[realm].capital
	if w.s.cities[cap_].realm != realm:
		for c in w.s.cities:
			if w.s.cities[c].realm == realm:
				cap_ = c
				break
	var foes: Array = World.data.realms.keys().filter(func(o): return o != realm and w.at_war(realm, o))
	var towns: Array = w.s.cities.keys().filter(func(c): return w.s.cities[c].realm == realm)
	w.s.own = "mine"
	w.s.own_name = _kingdom(realm)
	w.s.serve = ""
	w.s.rank = 0
	if w.s.reign.is_empty():
		Reign.begin(w)
	for c in towns:
		var keep: int = w.s.cities[c].garrison
		w.s.cities[c].realm = "mine"
		w.s.cities[c].siege = 0.0
		w.s.cities[c].garrison = keep
	for id in w.s.lords:
		if w.s.lords[id].realm == realm and id != ruler and w.s.lords[id].held == "":
			if w.s.lords[id].rel >= strict - 40:
				w.s.lords[id].realm = "mine"
				var p := w.party(w.s.lords[id].party) if w.s.lords[id].party >= 0 else {}
				if not p.is_empty():
					p.realm = "mine"
	w.s.realms[realm].alive = false
	w.s.realms[realm].target = ""
	for k in w.s.wars.keys():
		if realm in k.split("+"):
			w.s.wars.erase(k)
	var left: Array = w.s.lords.keys().filter(func(id): return w.s.lords[id].realm == realm and id != ruler)
	var others: Array = World.data.realms.keys().filter(func(o): return w.s.realms[o].alive)
	others.sort_custom(func(a, b): return w.gap_between(a, "mine") < w.gap_between(b, "mine"))
	for id in left:
		if not others.is_empty():
			w.s.lords[id].realm = others[0]
			var p := w.party(w.s.lords[id].party) if w.s.lords[id].party >= 0 else {}
			if not p.is_empty():
				p.realm = others[0]
	if left.size() > 0:
		w.tell("%d of the old lords have ridden off to find somebody they like better." % left.size(), true)
	w.s.lords[ruler].realm = "mine"
	w.s.lords[ruler].retired = strict == 0
	for f in foes:
		if w.s.realms[f].alive:
			w.s.wars[World.pair("mine", f)] = w.s.day
	w.tell("%s is yours, with %d %s." % [World.cap(w.realm_name(realm)), towns.size(), "city" if towns.size() == 1 else "cities"], true)


static func _kingdom(realm: String) -> String:
	return {dara = "Hindustan", aurangzeb = "the Deccan", shuja = "Bengal", murad = "Gujarat", maratha = "Swarajya", firangi = "Portuguese India", english = "Madras", ahom = "Assam", gond = "Deogarh", nepal = "the valley of Nepal", dutch = "Dutch Ceylon"}.get(realm, World.data.realms[realm].name)
