class_name ReignPages
extends RefCounted
## The pages for ruling. c is the campaign screen they're drawn on.


static func _word(n: float) -> String:
	if n >= 80: return "They'd follow you off a wall."
	if n >= 62: return "People say your name when they mean the law."
	if n >= 45: return "You're the king until somebody better comes."
	if n >= 30: return "There's a joke going round about you. Nobody will tell you what it is."
	return "They've begun to call you \"the present ruler\"."


static func rule(c: Campaign) -> void:
	var w := c.w
	var r: Dictionary = w.s.reign
	var box: Control = c._page(w.realm_name("mine") if not w.s.emperor else "The Empire", c._scene("darbar", 250), _word(r.standing))
	c._note(box, "Standing %d of 100. %d cities, %d kings paying tribute, and %d rupees a week before your men are paid." % [int(r.standing), Reign.mine(w).size(), r.vassals.size(), Reign.income(w)], Kit.CREAM)
	if w.s.emperor:
		var left: Array = World.data.realms.keys().filter(func(x): return w.s.realms[x].alive and not x in r.vassals)
		c._note(box, "Still standing upright: %s." % ", ".join(left.map(func(x): return w.realm_name(x))) if not left.is_empty() else "There's nobody left to kneel.", Kit.GOLD)
	var h: Control = c._flow(box)
	c._act(h, "Your lords", FactionPages.court.bind(c, "mine", rule.bind(c)), "Who stands with whom, and what they want")
	c._act(h, "Laws", laws.bind(c))
	c._act(h, "Governors", governors.bind(c))
	c._act(h, "Other kings", kings.bind(c))
	if not r.plot.is_empty() and r.plot.known:
		c._act(box, "Deal with the plot", plot.bind(c))
	c._act(box, "Close", c._back_home)


static func laws(c: Campaign) -> void:
	var w := c.w
	var r: Dictionary = w.s.reign
	var box: Control = c._page("Laws", null, "A law takes twenty days to settle before you can change it again, and people never like a change.")
	var v: Control = c._scroll(box, 440)
	for id in Reign.LAWS:
		v.add_child(Kit.title(Reign.LAWS[id].name, 19))
		for i in Reign.LAWS[id].picks.size():
			var p: Array = Reign.LAWS[id].picks[i]
			var on: bool = r.laws[id] == i
			var wait: int = 20 - int(w.s.day - r.changed.get(id, -99.0))
			c._act(v, ("Now: " if on else "") + p[0], func():
				Reign.pass_law(w, id, i)
				c._digest_quiet()
				laws(c), p[1] + ("" if wait <= 0 or on else ". %d days to wait" % wait), not on and wait <= 0)
	c._act(box, "Back", rule.bind(c))


static func governors(c: Campaign) -> void:
	var w := c.w
	var box: Control = c._page("Governors", null, "A city without a governor loses a fifth of its money to people who are only looking after it. A companion you trust won't turn on you. A lord might.")
	var v: Control = c._scroll(box, 420)
	for city in Reign.mine(w):
		var g: String = w.s.reign.gov.get(city, "")
		var who: String = "nobody" if g == "" else (World.data.comps[g].name if World.data.comps.has(g) else w.lord_name(g))
		c._act(v, "%s: %s" % [World.data.cities[city].name, who], choose.bind(c, city), "%d men on the walls" % w.s.cities[city].garrison)
	var none := Suitors.empty(w).size()
	c._act(box, "Fill every empty post for me", func():
		var n := Suitors.fill_posts(w)
		c.say("%d posts filled.%s" % [n, "" if none == n else " There aren't enough lords for the rest. More will come: they always do, when there's land."], true)
		governors(c), "The best of your lords who has nothing to do. %d cities have nobody" % none, none > 0)
	c._act(box, "Back", rule.bind(c))


static func choose(c: Campaign, city: String) -> void:
	var w := c.w
	var box: Control = c._page("Who'll hold %s?" % World.data.cities[city].name, null)
	var v: Control = c._scroll(box, 420)
	for id in w.with_me():
		var k: Dictionary = World.data.comps[id]
		c._person_row(v, k, "%s. %s. Trade %d" % [k.name, "Loyal" if w.s.comps[id].like > 55 else ("Steady" if w.s.comps[id].like > 35 else "Not to be trusted yet"), k.skills.get("trade", 0)], func():
			Reign.appoint(w, city, id)
			governors(c))
	for id in w.s.lords:
		if w.s.lords[id].realm == "mine" and w.s.lords[id].held == "" and not id in w.s.reign.gov.values():
			var l: Dictionary = World.data.lords[id]
			c._person_row(v, l, "%s. He thinks %s of you" % [l.name, c._rel_text(w.s.lords[id].rel)], func():
				Reign.appoint(w, city, id)
				governors(c))
	if w.s.reign.gov.has(city):
		c._act(box, "Call the governor back", func():
			Reign.recall(w, city)
			governors(c))
	c._act(box, "Back", governors.bind(c))


static func kings(c: Campaign) -> void:
	var w := c.w
	var r: Dictionary = w.s.reign
	var box: Control = c._page("Other kings", null, "Your letters go out with a robe of honour. Whoever puts it on is yours. Asking and being refused costs you.")
	var v: Control = c._scroll(box, 420)
	for id in World.data.realms:
		if not w.s.realms[id].alive:
			continue
		var name_: String = World.cap(w.realm_name(id))
		if id in r.vassals:
			c._note(v, "%s wears your robe, and pays 150 rupees a week." % name_, Kit.GREEN)
			continue
		var war := w.at_war("mine", id)
		v.add_child(Kit.label("%s%s" % [name_, ", at war with you" if war else ""], 17, Kit.GOLD, Kit.semi))
		var h: Control = c._flow(v)
		c._act(h, "Send the robe: %d in 100" % Reign.kneel_odds(w, id), func():
			var ok := Reign.kneel(w, id)
			r.changed["robe_" + id] = w.s.day
			c._digest_quiet()
			if Reign.whole(w):
				samrat(c)
			else:
				c._tell(name_, c._scene("c_submit"), "He puts it on. It's a little long in the sleeve. He bows, and the whole hall hears his knees." if ok else "The robe comes back. Somebody's wiped a horse with it.", kings.bind(c)), "Once in thirty days", w.s.day - r.changed.get("robe_" + id, -99.0) > 30 and Reign.kneel_odds(w, id) > 0)
		if war:
			c._act(h, "Offer peace: 600 rupees", func():
				w.s.money -= 600
				w.s.wars.erase(World.pair("mine", id))
				w.s.truce[World.pair("mine", id)] = w.s.day + 120
				w.deed("peace", 3)
				kings(c), "", w.s.money >= 600)
		else:
			c._act(h, "Declare war", func():
				w.declare("mine", id)
				if w.s.truce.get(World.pair("mine", id), -1.0) > w.s.day:
					w.deed("lies", 3)
					Reign.add(w, -6)
				c._digest_quiet()
				kings(c), "You've a truce, and people will remember it" if w.s.truce.get(World.pair("mine", id), -1.0) > w.s.day else "")
	c._act(box, "Back", rule.bind(c))


## People waiting to be heard.
static func court(c: Campaign) -> void:
	var w := c.w
	var r: Dictionary = w.s.reign
	if r.waiting <= 0:
		c._tell("Your court", c._scene("darbar"), "The hall's empty. A man's asleep behind a pillar. He says that he's a petitioner, but he can't remember about what.", c._city_home.bind(w.s.at))
		return
	var pool: Array = World.data.petitions.filter(func(e): return w.s.day - w.s.seen.get("p_" + e.id, -999.0) > 150)
	if pool.is_empty():
		pool = World.data.petitions
	var e: Dictionary = pool[w.rng.randi() % pool.size()]
	w.s.seen["p_" + e.id] = w.s.day
	var box: Control = c._page("Your court", c._scene("darbar", 260), e.text)
	c._note(box, "%d more waiting." % (r.waiting - 1))
	for o in e.options:
		var cost := 0
		for part in o.does.split(","):
			if part.strip_edges().begins_with("money -"):
				cost = -int(part.strip_edges().split(" ")[1])
		c._act(box, o.text, func():
			r.waiting -= 1
			w.effects(o.does)
			w.add_xp(12)
			c._digest_quiet()
			c._tell("Your court", c._scene("darbar"), o.after, court.bind(c) if r.waiting > 0 else c._city_home.bind(w.s.at)), "%d rupees" % cost if cost else "", w.s.money >= cost)
	c._act(box, "That's enough for today", c._city_home.bind(w.s.at))


static func told(c: Campaign, what: String) -> void:
	var w := c.w
	match what:
		"demand": FactionPages.demand(c)
		"whisper":
			if w.s.reign.is_empty() or w.s.reign.plot.is_empty(): return
			w.s.reign.plot.known = true
			var box: Control = c._page("A whisper", c._scene("act_gossip", 270), ["Your taster's asked for a pay rise, and he won't say why.", "The barber's found a second razor in his bag. It isn't his.", "A letter's come to you by mistake. It's about you, and it calls you \"the obstacle\"."][w.rng.randi() % 3])
			c._note(box, "Somebody means to kill you. You've about two weeks. As things stand it would work %d times in 100." % Reign.plot_odds(w), Kit.ROSE)
			c._act(box, "Do something about it", plot.bind(c))
			c._act(box, "Carry on as you were", c.close)
		"plot":
			if w.s.reign.is_empty() or w.s.reign.plot.is_empty(): return
			var who: String = w.lord_name(w.s.reign.plot.who)
			if Reign.plot_ends(w):
				c._digest_quiet()
				c._tell("The cup", c._scene("hakim"), "It's the sherbet. You're ten days on your back, and you hear yourself being buried twice. When you can stand, %s has already sent his condolences.\n\nYou're alive. It's cost you a good deal of what people thought of you." % who, c.close)
			else:
				c._digest_quiet()
				c._tell("The cup", c._scene("prison"), "The page who brings it is crying. You ask him to put it down, and then you ask who gave it to him.\n\n%s is in the cells by midnight. He says he only wanted to see if it was sweet enough." % who, c.close)
		"deposed":
			c._tell("Emperor no longer", c._scene("jharokha"), "There's a crowd under the balcony, and it isn't looking at you. The drums that beat the hours for you beat them for somebody else now.\n\nYou've still got your cities. You've still got your men. Take Delhi and Agra back, and they'll remember how the prayer went.", c.close)
		"fallen":
			c._tell("The end of a kingdom", c._scene("road"), "The seal goes into the river, so that nobody else can use it. The clerks ask who they should send the bills to.\n\nYou came into this with six men and somebody else's horse. You know the way from here.", c.close)


static func plot(c: Campaign) -> void:
	var w := c.w
	var p: Dictionary = w.s.reign.plot
	if p.is_empty():
		c.close()
		return
	var box: Control = c._page("The plot", c._scene("act_gossip", 260), "You know there's somebody. As things stand, it would work %d times in 100." % Reign.plot_odds(w))
	c._act(box, "Double the guard and change the cooks: 150 rupees", func():
		w.s.money -= 150
		p.guard += 18
		p.guarded = true
		plot(c), "It helps", w.s.money >= 150 and not p.get("guarded", false))
	c._act(box, "Pay for the name: 220 rupees", func():
		w.s.money -= 220
		p.named = true
		p.guard += 10
		plot(c), "And then you'll know who it is", w.s.money >= 220 and not p.get("named", false))
	if p.get("named", false):
		var who: String = p.who
		c._note(box, "It's %s." % w.lord_name(who), Kit.ROSE)
		c._act(box, "Arrest him tonight", func():
			w.s.lords[who].held = "you"
			w.s.reign.plot = {}
			for id in w.s.lords:
				if w.s.lords[id].realm == "mine" and id != who:
					w.like_lord(id, -4)
			c._tell("The plot", c._scene("prison"), "He's in bed with his boots on. He asks who told you. You say that everybody did.", c.close), "Your other lords won't like it")
		c._act(box, "Ask him to dinner", func():
			var n: float = 0.30 + w.charm() * 0.06 + w.best("talk") * 0.03
			if w.rng.randf() < n:
				w.like_lord(who, 45)
				w.s.reign.plot = {}
				Reign.add(w, 4)
				c._tell("Dinner", c._scene("mehfil"), "You put your cup in front of him, and you take his. You both look at the cups. Then he laughs until he has to hold the table.\n\nHe's yours now. He's rather good company.", c.close)
			else:
				p.guard -= 10
				c._tell("Dinner", c._scene("mehfil"), "He eats very little. He says it's his stomach. He's stopped meeting your eye by the rice.", plot.bind(c)), "It works better if people like you")
	c._act(box, "Leave it", c.close)


static func samrat(c: Campaign) -> void:
	var w := c.w
	w.tell("There's nobody left to kneel. They're calling you Samrat Chakravartin, the one whose wheels roll everywhere.", true)
	var with_: Array = w.with_me().map(func(id): return World.data.comps[id].name)
	var years := int((w.s.day) / 365.0)
	var home := "You go home alone, as it turns out."
	var loves := w.spouses() + w.lovers()
	if not loves.is_empty():
		home = "%s is waiting up, and wants to know whether you've eaten." % ", ".join(loves.map(func(id): return w.person(id).name))
	c._tell("Samrat Chakravartin", c._scene("jubilee"), "From Kabul to Madurai there isn't a gate that would shut on you. It took you %d years%s.\n\n%s\n\nYou can go on ruling. Keeping it is a different game." % [maxi(years, 1), ", and " + ", ".join(with_) if not with_.is_empty() else "", home], c.close)
