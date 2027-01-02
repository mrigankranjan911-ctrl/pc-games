class_name House
extends RefCounted
## Your own house in a city: where a wife, a husband, a lover or a friend stays when they don't ride with you.
## In the save: s.home is the city.

const PRICE := 300


static func name_(w: World) -> String:
	return World.data.cities[w.s.home].name if w.s.get("home", "") != "" else ""


static func price(w: World, city: String) -> int:
	return 0 if w.s.cities[city].realm == "mine" else PRICE


## Why it can't be here, or nothing.
static func bar(w: World, city: String) -> String:
	if w.hostile(w.s.cities[city].realm): return "They'd burn it down"
	if w.s.money < price(w, city): return "%d rupees, and you haven't got it" % price(w, city)
	return ""


static func settle(w: World, city: String) -> void:
	w.s.money -= price(w, city)
	var moved: bool = w.s.get("home", "") != "" and w.s.home != city
	w.s.home = city
	for id in w.s.comps:
		if w.s.comps[id].state == "home":
			w.s.comps[id].city = city
	w.tell("Your house is in %s now.%s" % [World.data.cities[city].name, " Everybody's moved, and nobody can find the good lamp." if moved else ""], true)


static func away(w: World) -> Array:
	return (w.spouses() + w.lovers()).filter(func(id): return not w.s.comps.has(id) and not w.s.kin[id].get("rides", false)) + w.s.comps.keys().filter(func(id): return w.s.comps[id].state == "home")


static func send(w: World, id: String) -> void:
	if w.s.comps.has(id):
		w.s.comps[id].state = "home"
		w.s.comps[id].city = w.s.home
	else:
		w.s.kin[id].rides = false


static func fetch(w: World, id: String) -> bool:
	if w.s.comps.has(id):
		if w.with_me().size() >= 8 + w.s.skill.command:
			return false
		w.s.comps[id].state = "with"
	else:
		w.s.kin[id].rides = true
	return true


## The city's been taken by somebody who'd hang you. They get out, and go to the nearest friend.
static func lost(w: World) -> void:
	var was: String = w.s.home
	var free: Array = w.s.cities.keys().filter(func(c): return c != was and not w.hostile(w.s.cities[c].realm))
	if free.is_empty():
		for id in away(w): fetch(w, id)
		w.s.home = ""
		return
	free.sort_custom(func(a, b): return World.data.cities[a].at.distance_to(World.data.cities[was].at) < World.data.cities[b].at.distance_to(World.data.cities[was].at))
	w.s.home = free[0]
	for id in w.s.comps:
		if w.s.comps[id].state == "home": w.s.comps[id].city = free[0]
	w.tell("Your household got out of %s by the river gate, with the silver. They've taken a house in %s." % [World.data.cities[was].name, World.data.cities[free[0]].name], true)


# --- Pages -----------------------------------------------------------------------

static func page(c: Campaign, back: Callable) -> void:
	var w := c.w
	var me := page.bind(c, back)
	var home: String = w.s.get("home", "")
	var box: Control = c._page("Your house" + (" in %s" % name_(w) if home != "" else ""), null, "" if home == "" else "A courtyard, a well, and a gatekeeper who's known you since you had one horse. Whoever isn't riding with you lives here.")
	var who := away(w)
	if home == "":
		c._note(box, "You haven't got one. Buy a house in any friendly city (%d rupees, or nothing in a city of your own), and whoever you love can live there instead of in a tent." % PRICE)
	var v: Control = c._scroll(box, 300)
	for id in who:
		c._person_row(v, w.person(id), "%s%s. %s" % [w.person(id).name, ", your %s" % c._tie(id) if w.bond(id) != "" else "", "Love %d of 100" % int(w.heart(id)) if w.may_court(id) else "Resting"], (c._my_companion if w.s.comps.has(id) else c._my_love).bind(id))
	if who.is_empty() and home != "":
		c._note(v, "There's nobody in it but the cook.")
	if home != "" and w.s.at != home:
		c._act(box, "Show it on the map", c.show_place.bind("city:" + home))
	if w.s.cities.has(w.s.at) and w.s.at != home:
		var b := bar(w, w.s.at)
		c._act(box, "Make your home here in %s%s" % [World.data.cities[w.s.at].name, " (%d rupees)" % price(w, w.s.at) if price(w, w.s.at) > 0 else ""], func():
			settle(w, w.s.at)
			c.app.sound("good")
			c._digest_quiet()
			me.call(), b, b == "")
	elif w.s.own != "" and Reign.mine(w).any(func(x): return x != home):
		var f: Control = c._flow(box)
		for x in Reign.mine(w).filter(func(y): return y != home).slice(0, 8):
			c._act(f, "Move to %s" % World.data.cities[x].name, func():
				settle(w, x)
				c._digest_quiet()
				me.call(), "It's your city, so it costs nothing")
	c._act(box, "Back", back)


## The two buttons that go on everybody's page.
static func buttons(c: Campaign, box: Control, id: String, back: Callable) -> void:
	var w := c.w
	var out: bool = id in away(w)
	if out:
		c._note(box, "At home in %s, running the place better than you did." % name_(w) if w.s.get("home", "") != "" else "Staying with friends, until you find a house.")
		c._act(box, "Ride with me again", func():
			if not fetch(w, id): c.say("There's no room in the company for one more.", true)
			back.call())
	elif w.s.get("home", "") != "":
		c._act(box, "Stay at our house in %s" % name_(w), func():
			send(w, id)
			back.call(), "Safe, and you'll always know where to look")
	else:
		c._act(box, "Find a house for us", page.bind(c, back), "Buy one in any friendly city")


## A lord at the gate, with his men behind him.
static func suitor(c: Campaign, id: String) -> void:
	var w := c.w
	var l: Dictionary = World.data.lords[id]
	if w.s.own == "" or w.s.lords[id].held != "":
		c.close()
		return
	var mine: bool = w.s.lords[id].realm == "mine"
	var want := Suitors.wish(w, id)
	var box: Control = c._page("%s asks to see you" % l.name, c._face(l), "He's come with six men and no drums. %s\n\n\"%s\"" % [Suitors.pull(w, id)[1] if not mine else "He's yours already, and he's bored.", "There's nobody in %s but clerks. Give it to me, and you'll hear nothing from it but money." % World.data.cities[want].name if want != "" else "I don't ask for a city. I ask for something to do."])
	c._note(box, "%s, aged %d. He leads up to %d men, wants %s, and thinks %s of you." % [{great = "Great noble", zamindar = "Zamindar", ruler = "Once a king"}[l.rank], int(l.age), int(l.men), Factions.WANT[l.wants], c._rel_text(w.s.lords[id].rel)])
	var done := func(text: String):
		c._digest_quiet()
		c._tell(l.name, c._face(l), text, c.close)
	var n := 0
	if want != "":
		var near := Suitors.empty(w)
		near.sort_custom(func(a, b): return a == want and b != want or World.data.cities[a].people.to_int() > World.data.cities[b].people.to_int() and b != want)
		for x in near.slice(0, 3):
			c._act(box, "Take his oath, and make him governor of %s" % World.data.cities[x].name, func():
				Suitors.take(w, id, x)
				c.app.sound("fanfare")
				done.call("He puts his hands between yours. They're shaking a little, which he'd deny. By evening his baggage is on the road to %s." % World.data.cities[x].name), "A governor stops a fifth of its money going astray" + (". It's his home" if x == l.city else ""))
			n += 1
	if not w.s.fiefs.is_empty():
		var v: String = w.s.fiefs[-1]
		c._act(box, "Give him the village of %s to live on" % World.data.villages[v].name, func():
			Suitors.take(w, id, "", v)
			done.call("He asks how many wells it has. It's the right question."), "You lose its rent, and he's content for a good while")
	c._act(box, "His oath's enough for now" if not mine else "Be patient", func():
		if mine: w.s.lords[id].mood = maxf(0.0, w.s.lords[id].mood - 3.0)
		else: Suitors.take(w, id)
		done.call("He swears it. He'd hoped for more, and he looks round your hall as if he were measuring it."), "He joins you, and he'll ask again" if not mine else "")
	c._act(box, "Not at this court" if not mine else "No", func():
		Suitors.refuse(w, id)
		done.call("He bows, and he puts his shoes on very slowly, in case you change your mind."))
