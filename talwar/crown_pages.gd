class_name CrownPages
extends RefCounted
## The pages for a kingdom's own story: its ruler's four tasks, and the three ways to his throne. c is the campaign screen.


static func ruler(w: World, realm: String) -> Dictionary:
	return World.data.lords[w.ruler_of(realm)]


## Several kingdoms share a painting of their crowning.
const CROWNING := {mewar = "rajput", marwar = "rajput", amber = "rajput", bijapur = "deccan", golconda = "deccan", mysore = "south", madurai = "south", calicut = "malabar", kandy = "malabar", bastar = "gond", arakan = "ahom"}

static func pic_of(realm: String, crowning := false) -> String:
	var own := "crown_" + CROWNING.get(realm, realm) as String if crowning else "court_" + realm
	if ResourceLoader.exists("res://assets/scenes/%s.jpg" % own):
		return own
	return Crowns.thrones[realm].crowning if crowning else Crowns.thrones[realm].pic


# --- Tasks -------------------------------------------------------------------------

## The buttons on a ruler's own page.
static func offer(c: Campaign, box: Control, realm: String, back: Callable) -> void:
	var w := c.w
	var again: Callable = c.lord.bind(w.ruler_of(realm), back)
	if Crowns.on(w, realm):
		if Crowns.can_hand_in(w, realm):
			c._act(box, "It's done: %s" % Crowns.next_task(w, realm).title, func():
				Crowns.hand_in(w, realm)
				outcome(c, realm, again), "Your story with %s" % ruler(w, realm).name)
		else:
			c._note(box, "He's waiting. %s." % Crowns.todo(w, realm), Kit.GOLD)
	elif not Crowns.next_task(w, realm).is_empty():
		var bar := Crowns.bar(w, realm)
		var t := Crowns.next_task(w, realm)
		c._act(box, "What would you have me do? (%d of 4)" % int(t.step), task.bind(c, realm, again), bar if bar != "" else "Part of his own story. What you choose changes the kingdom", bar == "")
	elif w.s.serve == realm:
		var needs := Crowns.heir_needs(w, realm)
		var left: Array = needs.filter(func(n): return not n[1]).map(func(n): return n[0])
		c._act(box, "Who comes after you?", heir.bind(c, realm), "He's got nobody better, and he knows it" if left.is_empty() else "Still to do: %s" % "; ".join(left), left.is_empty())
	if w.s.serve == realm and w.s.rank >= 2:
		c._act(box, "Look at his chair a little too long", coup_page.bind(c, realm, again), "There's a quicker way to a throne. It isn't a nice one")


static func task(c: Campaign, realm: String, back: Callable) -> void:
	var t := Crowns.next_task(c.w, realm)
	var l := ruler(c.w, realm)
	var box: Control = c._page(t.title, c._face(l), t.says)
	var a: Array = t.what
	if a[0] == "fight":
		c._note(box, "You'll fight there alone." if int(a[2]) == 1 else "About %d men are waiting there, and they're good. You've got %d." % [int(a[2]), c.w.fit_men()])
	elif a[0] == "go":
		var far: float = c.w.s.pos.distance_to(Crowns.where(c.w, realm))
		c._note(box, "%s is about %d days' ride." % [Crowns.place_name(a[1]), maxi(1, roundi(c.w.days_to(Crowns.where(c.w, realm))))] if far > 16 else "You needn't go far.")
	elif a[0] == "beat":
		var whose := "robbers" if a[1] == "bandits" else c.w.realm_name(a[1]) + "'s men"
		c._note(box, "They're already in %s's country. A gold flag on the map will show you the nearest: click it, and you'll ride after them." % c.w.realm_name(realm))
		if a[1] != "bandits" and not c.w.at_war(realm, a[1]):
			c._note(box, "There's no open war with %s just now. That doesn't matter: %s have crossed the border, so you can attack these columns anyway." % [c.w.realm_name(a[1]), whose])
	c._act(box, "I'll do it", func():
		Crowns.take(c.w, realm)
		c.app.sound("good")
		if Crowns.here(c.w, c.w.s.at) == "" or not arrive(c, c.w.s.at):
			c._tell(t.title, c._face(l), "%s. It's in your journal, and there's a gold flag on the map." % Crowns.todo(c.w, realm), back))
	c._act(box, "Not yet", back)


## You've come to a place. If your task ends here, it takes over the page.
static func arrive(c: Campaign, place: String) -> bool:
	var what := Crowns.here(c.w, place)
	if what == "":
		return false
	var realm := Crowns.active(c.w)
	if what == "done":
		outcome(c, realm, after_task.bind(c, place))
		return true
	var t := Crowns.next_task(c.w, realm)
	if c.w.s.get("task_wait", -9.0) > c.w.s.day:
		return false
	var a: Array = t.what
	var alone := int(a[2]) == 1
	var n := int(a[2])
	var box: Control = c._page(t.title, c._scene("battle" if not alone else "akhara", 260), "This is the place. They've seen you, and they're getting up." if not alone else "There's a ring of people already, and a man in the middle of it, rolling his shoulders. Nobody else is allowed in.")
	if not alone:
		c._note(box, "%d men against your %d. %s" % [n, c.w.fit_men(), c._odds_text(c.w.power(), n * float(a[3]))])
	c._act(box, "Step into the ring" if alone else "Lead the attack", func():
		c.fight = {why = "task", realm = realm, men = n, q = float(a[3]), place = place}
		single(c, a[4], "The champion") if alone else c._battle(c.w.their_line(a[4], n, float(a[3]), "Their captain"), "", t.title), "Fight it yourself", c.w.s.hp > 30.0)
	if not alone:
		c._act(box, "Send the men in without you", func():
			c.fight = {why = "task", realm = realm, men = n, q = float(a[3]), place = place}
			c._settle(c.w.quick_fight(n, float(a[3]), true)), "Quicker, and it costs more men", c.w.fit_men() > 0)
	c._act(box, "Come back later", func():
		c.w.s.task_wait = c.w.s.day + 0.5
		after_task(c, place))
	return true


static func after_task(c: Campaign, place: String) -> void:
	if World.data.cities.has(place):
		c.city(place)
	else:
		c.village(place)


## One against one.
static func single(c: Campaign, culture: String, name_: String) -> void:
	var foe: Dictionary = World.soldier(culture, 3)
	foe.merge({name = name_, skill = 0.74, chief = true}, true)
	foe.gear.horse = ""
	foe.gear.side = ""
	c._battle([foe], "", "One against one", true)


static func outcome(c: Campaign, realm: String, next: Callable) -> void:
	var t := Crowns.next_task(c.w, realm)
	var l := ruler(c.w, realm)
	var last := int(t.step) == 4
	var box: Control = c._page(t.title, c._scene(pic_of(realm), 250) if last or t.what[0] in ["beat", "bring"] else c._scene(_place_pic(t), 250), t.done)
	for pick: Dictionary in t.picks:
		var ok := Crowns.able(c.w, pick)
		var tip := "" if pick.needs == "" else "Needs %s %s" % [{charm = "Charisma", talk = "Talk"}[pick.needs.split(" ")[0]], pick.needs.split(" ")[1]]
		c._act(box, pick.text, func():
			Crowns.choose(c.w, realm, pick)
			c.app.sound("fanfare" if last else "good")
			c._digest_quiet()
			c._tell(t.title, c._face(l), pick.after + ("\n\nThat was the last thing he had to ask of you. Go back and see him, when you're ready to talk about who comes next." if last else ""), next), tip, ok)


static func _place_pic(t: Dictionary) -> String:
	var id: String = t.what[1]
	if World.data.cities.has(id):
		return World.data.cities[id].pic
	return {delta = "river", coast = "hooghly", mountain = "village_hills", hills = "village_hills", desert = "village_desert", plains = "village_plains"}.get(World.data.cities[World.data.villages[id].city].land, "village")


# --- Three ways to a throne ------------------------------------------------------------

static func heir(c: Campaign, realm: String) -> void:
	var w := c.w
	var l := ruler(w, realm)
	var box: Control = c._page(Crowns.thrones[realm].name, c._scene(pic_of(realm), 270), Crowns.thrones[realm].heir)
	var foes: Array = World.data.realms.keys().filter(func(o): return w.at_war(realm, o)).map(func(o): return w.realm_name(o))
	c._note(box, "You'd have all of his cities and most of his lords%s." % ((", and his war with %s" % " and ".join(foes)) if not foes.is_empty() else ""))
	c._act(box, "I'll take it", func():
		Crowns.heir(w, realm)
		c.app.sound("fanfare")
		c._digest_quiet()
		c._tell("%s is yours" % World.cap(Crowns._kingdom(realm)), c._scene(World.data.cities[World.data.realms[realm].capital].pic), "Nobody shouts. They just start bringing you the letters.\n\n%s means to stay, and to be useful, and not to say \"in my day\" more than twice a week." % l.name, c._city_home.bind(w.s.at) if World.data.cities.has(w.s.at) else c.close))
	c._act(box, "Not me. Not yet", func():
		w.like_lord(l.id, 4)
		w.deed("honour", 1)
		c.lord(l.id, c._court.bind(w.s.at)))


static func coup_page(c: Campaign, realm: String, back: Callable) -> void:
	var w := c.w
	var odds := Crowns.coup_odds(w, realm)
	var n := Crowns.fond(w, realm).size()
	var box: Control = c._page("The quick way", c._scene("camp_night", 260), "You've eaten his bread and you've sworn on his sword. You also know which of the guards has a sick wife, and what time the inner gate's changed.")
	c._note(box, "It works %d times in 100. %s would help you. It's better with more of his lords on your side, more men, and a smoother tongue." % [odds, "Nobody at court" if n == 0 else ("One lord" if n == 1 else "%d lords" % n)], Kit.CREAM)
	c._note(box, "If it fails you lose men, your land and your name here. If it works you're a king that nobody trusts yet.", Kit.ROSE)
	c._act(box, "Tonight", func():
		var ok := Crowns.coup(w, realm)
		c.app.sound("fanfare" if ok else "bad")
		c._digest_quiet()
		if ok:
			c._tell("%s is yours" % World.cap(Crowns._kingdom(realm)), c._scene(pic_of(realm), 260), Crowns.thrones[realm].coup + "\n\nBy the morning it's your name on the orders. People do as you say, and they look at the floor while they're doing it.", c._city_home.bind(w.s.at) if World.data.cities.has(w.s.at) else c.close)
		else:
			c._tell("They were waiting", c._scene("prison", 260), "%s\n\nIt goes wrong at the second door. Somebody'd talked, or somebody'd sneezed. You get out by a drain, with an arrow in you and half of the people that you came in with. They've already begun to paint over your name." % Crowns.thrones[realm].coup.split(". ")[0].trim_suffix("."), c._go_out), "", w.fit_men() >= 6)
	c._act(box, "Look away", back)


## What the court of this city looks like, and what you can do about its throne. Returns [title picture, text].
static func hall(w: World, city: String) -> Array:
	for realm in World.data.realms:
		if World.data.realms[realm].capital == city:
			if w.s.cities[city].realm == realm:
				return [pic_of(realm), Crowns.thrones[realm].hall + "\n\n" + Crowns.thrones[realm].words]
			if w.s.cities[city].realm == "mine":
				return [pic_of(realm), "It's your hall now. There's a chair at the end of it, and everybody's being careful not to look at who's in it.\n\n" + Crowns.thrones[realm].words]
	return ["darbar", "The hall smells of rosewater and wet umbrellas. Everyone's standing in order of importance, and everyone thinks that there's been a mistake."]


static func realm_at(city: String) -> String:
	for realm in World.data.realms:
		if World.data.realms[realm].capital == city:
			return realm
	return ""


## The throne of the kingdom whose capital this is.
static func throne(c: Campaign, realm: String) -> void:
	var w := c.w
	var t: Dictionary = Crowns.thrones[realm]
	var city: String = World.data.realms[realm].capital
	if realm in Crowns.worn(w):
		c._tell(t.name, c._scene(pic_of(realm), 270), "It's yours, %s. %s" % [Crowns.title(w, realm), t.words], c._city_home.bind(city))
		return
	var box: Control = c._page(t.name, c._scene(pic_of(realm), 200), "You hold the city. That isn't the same as being the %s, and everyone here knows it to the inch." % Crowns.title(w, realm))
	c._note(box, t.words, Kit.CREAM)
	for n in Crowns.needs(w, realm):
		c._note(box, ("Done: " if n[1] else "Still to do: ") + n[0], Kit.GREEN if n[1] else Kit.DIM)
	if "duel" in t.needs and not realm in w.s.get("duels", []):
		c._act(box, "Fight the champion, alone", duel.bind(c, realm), "One against one, on foot, with everybody watching", w.s.hp > 50.0)
	c._act(box, "Be crowned", func():
		Crowns.crown(w, realm)
		c.app.sound("fanfare")
		c._digest_quiet()
		c._tell(Crowns.title(w, realm), c._scene(pic_of(realm, true), 300), t.rite, c._city_home.bind(city)), "", Crowns.ready(w, realm))
	c._act(box, "Not yet", c._city_home.bind(city))


static func duel(c: Campaign, realm: String) -> void:
	c.fight = {why = "duel", realm = realm, men = 1, q = 3.0}
	single(c, w_culture(realm), "The champion of %s" % World.data.cities[World.data.realms[realm].capital].name)


static func w_culture(realm: String) -> String:
	return World.data.realms[realm].culture


## For the journal: your part in the story of the kingdom that you serve, or the crown that you're after.
static func journal(c: Campaign, box: Control) -> void:
	var w := c.w
	var realm: String = w.s.serve
	if realm != "":
		box.add_child(Kit.title("In the service of %s" % w.realm_name(realm), 20))
		if Crowns.on(w, realm):
			c._note(box, "%s: %s." % [Crowns.next_task(w, realm).title, Crowns.todo(w, realm)], Kit.GOLD)
		elif not Crowns.next_task(w, realm).is_empty():
			var bar := Crowns.bar(w, realm)
			c._note(box, "%s has something to ask of you. You've done %d of 4.%s" % [w.lord_name(w.ruler_of(realm)), Crowns.road(w, realm).step, " %s." % bar if bar != "" else ""], Kit.CREAM)
		else:
			for n in Crowns.heir_needs(w, realm):
				c._note(box, ("Done: " if n[1] else "To be named heir: ") + n[0], Kit.GREEN if n[1] else Kit.DIM)
	elif w.s.own != "":
		for r in World.data.realms:
			if r != "dara" and w.s.cities[World.data.realms[r].capital].realm == "mine" and not r in Crowns.worn(w):
				var left: Array = Crowns.needs(w, r).filter(func(n): return not n[1]).map(func(n): return n[0])
				c._note(box, "%s: %s" % [Crowns.thrones[r].name, "ready. Go to %s and be crowned" % World.data.cities[World.data.realms[r].capital].name if left.is_empty() else "; ".join(left)], Kit.GOLD if left.is_empty() else Kit.DIM)
