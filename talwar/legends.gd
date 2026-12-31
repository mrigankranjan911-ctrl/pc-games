class_name Legends
## Nineteen things that aren't for sale. You hear of one in a sarai, go where it's kept, and earn it there.
## w.s.legends holds {id: {heard, won, rest}}; rest is the day when you may try again.

const WAIT := 20.0
static var all := {}

static func _static_init() -> void:
	var now := {}
	for line in FileAccess.get_file_as_string("res://data/legends.txt").split("\n", false):
		var rest := line.substr(2)
		match line[0]:
			"@":
				var p := rest.split(" ")
				now = {id = p[0], slot = p[1], city = p[2], ways = []}
				all[p[0]] = now
			"~": now.hear = rest
			":": now.scene = rest
			">":
				var p := Array(rest.split("|")).map(func(x): return x.strip_edges())
				var says: PackedStringArray = p[3].split(" ! ")
				now.ways.append({text = p[0], takes = Array(p[1].split(" ")), does = p[2], after = says[0], fail = says[1] if says.size() > 1 else "", undoes = p[4] if p.size() > 4 else ""})


static func item(id: String) -> Dictionary:
	return Gear.find(all[id].slot, id)


static func state(w: World, id: String) -> Dictionary:
	return w.s.get_or_add("legends", {}).get_or_add(id, {heard = false, won = false, rest = -99.0})


## The nearest one you haven't heard of.
static func next_story(w: World, city: String) -> String:
	var best := ""
	var d := INF
	for id in all:
		if state(w, id).heard:
			continue
		var n: float = World.data.cities[all[id].city].at.distance_to(World.data.cities[city].at)
		if n < d:
			d = n
			best = id
	return best


## What's kept in this city that you know about and haven't got.
static func here(w: World, city: String) -> Array:
	return all.keys().filter(func(id): return all[id].city == city and state(w, id).heard and not state(w, id).won)


## Can this way be tried at all? Returns [yes, why not, chance in a hundred or -1].
static func may(w: World, way: Dictionary) -> Array:
	var a: Array = way.takes
	match a[0]:
		"pay": return [w.s.money >= int(a[1]), "You have %d rupees" % w.s.money, -1]
		"lord":
			var n := int(w.s.lords[a[1]].rel)
			return [n >= int(a[2]), "%s's opinion of you is %d" % [World.data.lords[a[1]].name, n], -1]
		"samaj":
			var n := int(w.s.samaj[a[1]])
			return [n >= int(a[2]), "%s think of you as %d out of 100" % [World.data.samaj[a[1]].name, n], -1]
		"hold": return [w.s.cities[a[1]].realm == "mine" or w.s.emperor and w.s.cities[a[1]].realm in w.s.reign.get("vassals", []), "It isn't your city", -1]
		"crown": return [w.s.emperor, "You aren't", -1]
		"duel", "fight": return [w.s.hp > 30.0, "You're too badly hurt to fight", -1]
		"skill":
			var have: int = {sword = w.s.skill.sword, charm = w.charm()}.get(a[1], w.best(a[1]) if a[1] in ["talk", "trade", "scout"] else 0)
			return [true, "", clampi(50 + (have - int(a[2])) * 13, 5, 95)]
	return [true, "", -1]


static func win(w: World, id: String, way: Dictionary) -> void:
	var st := state(w, id)
	st.won = true
	st.heard = true
	if way.takes[0] == "pay":
		w.s.money -= int(way.takes[1])
	w.effects(way.does)
	w.s.bag.append([all[id].slot, id])
	w.tell("%s is yours. It's in your bag." % World.cap(item(id).name), true)


## Nyx's painting of where it's kept.
static func view(id: String) -> Control:
	var f := Kit.panel(Kit.box("card", 24, Vector4(9, 9, 9, 9)))
	f.add_child(Kit.picture("legends/%s.jpg" % id, Vector2(450, 300)))
	return f


# --- Pages --------------------------------------------------------------------

## A drink for the storyteller.
static func ask(c: Campaign, city: String, back: Callable) -> void:
	var w := c.w
	var id := next_story(w, city)
	if id == "":
		c._tell("The storyteller", c._scene("caravanserai", 260), "\"I've none left,\" he says. \"You've had them all. I'd have to start telling you about my knees.\"", back)
		return
	w.s.money -= 12
	w.s.told = int(w.s.day)
	state(w, id).heard = true
	var box := c._page("The storyteller", c._scene("caravanserai", 260), "He drinks first. Then he looks round, as if anybody else were listening, and leans in.\n\n%s" % all[id].hear)
	c._gear_row(box, all[id].slot, id, [])
	c._note(box, "It's in %s. You'll find who to ask there on the city's own page. The ones you've heard of are listed under What you carry." % World.data.cities[all[id].city].name, Kit.GOLD)
	c._act(box, "Thank him", back)


## True if the storyteller has something for you tonight.
static func may_ask(w: World) -> bool:
	return w.s.money >= 12 and int(w.s.get("told", -99)) != int(w.s.day)


static func visit(c: Campaign, id: String) -> void:
	var w := c.w
	var l: Dictionary = all[id]
	var d := item(id)
	var st := state(w, id)
	var box := c._page(d.name, view(id), l.scene)
	c._note(box, c._facts(l.slot, id) + ". " + d.text, Kit.GOLD)
	var wait := ceili(st.rest - w.s.day)
	if wait > 0:
		c._note(box, "They've asked you to give it %d more day%s before you try again." % [wait, "" if wait == 1 else "s"], Kit.ROSE)
	for way: Dictionary in l.ways:
		var m := may(w, way)
		var text: String = way.text + ("   (%d in 100)" % m[2] if m[2] >= 0 else "")
		c._act(box, text, func(): _try(c, id, way, m[2]), m[1] if not m[0] else ("You can try again in %d days if it goes wrong" % int(WAIT) if m[2] >= 0 or way.takes[0] in ["duel", "fight"] else ""), m[0] and wait <= 0)
	c._act(box, "Not today", c._city_home.bind(l.city))


static func _try(c: Campaign, id: String, way: Dictionary, chance: int) -> void:
	var w := c.w
	var a: Array = way.takes
	match a[0]:
		"duel":
			c.fight = {why = "legend", legend = id, way = way, men = 1, q = 3.0}
			CrownPages.single(c, a[1], " ".join(a.slice(2)))
			return
		"fight":
			c.fight = {why = "legend", legend = id, way = way, men = int(a[2]), q = float(a[3])}
			c._battle(w.their_line(a[1], int(a[2]), float(a[3]), " ".join(a.slice(4))), "", item(id).name)
			return
	if chance >= 0 and w.rng.randi() % 100 >= chance:
		state(w, id).rest = w.s.day + WAIT
		w.effects(way.undoes)
		c.app.sound("bad")
		c._digest_quiet()
		c._tell(item(id).name, view(id), way.fail, visit.bind(c, id))
		return
	won(c, id, way)


static func won(c: Campaign, id: String, way: Dictionary, first := "") -> void:
	win(c.w, id, way)
	c.app.sound("fanfare")
	c._digest_quiet()
	var box := c._page(item(id).name, view(id), first + way.after)
	c._note(box, "It's in your bag.", Kit.GOLD)
	c._act(box, "Put it on", c._bag)
	c._act(box, "Go on", c._city_home.bind(all[id].city))


static func page(c: Campaign, back: Callable) -> void:
	var w := c.w
	var got := all.keys().filter(func(id): return state(w, id).won).size()
	var known := all.keys().filter(func(id): return state(w, id).heard)
	var box := c._page("Legends you've heard of", null, "There are %d. You've heard of %d, and %d %s yours. Storytellers in sarais know about the rest: the nearest one first." % [all.size(), known.size(), got, "is" if got == 1 else "are"], 1000.0)
	var v := c._scroll(box, 440)
	for id in known:
		var city: String = World.data.cities[all[id].city].name
		c._gear_row(v, all[id].slot, id, [])
		c._note(v, "Yours." if state(w, id).won else "In %s. %s" % [city, all[id].hear], Kit.GOLD if state(w, id).won else Kit.CREAM)
	if known.is_empty():
		c._note(v, "None yet. Buy a storyteller a drink.")
	c._act(box, "Back", back)
