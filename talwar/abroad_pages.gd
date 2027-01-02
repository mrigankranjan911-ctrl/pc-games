class_name AbroadPages
extends RefCounted
## The harbour, your ships, and the page where you send money over the edge of the map. c is the campaign screen.


static func _rows(n: float) -> String: return "%d day%s" % [ceili(n), "" if ceili(n) == 1 else "s"]


## Down at the water.
static func harbour(c: Campaign, id: String, back: Callable) -> void:
	var w := c.w
	var me := harbour.bind(c, id, back)
	var foe: bool = w.hostile(w.s.cities[id].realm)
	var box := c._page("The harbour at %s" % World.data.cities[id].name, c._scene("surat", 250), "Tar, fish, ropes, and men who've been everywhere and remember mostly the food." + (" The rains are on. The wind's against everybody, the sea's high, and the sensible captains are mending nets until September." if Abroad.monsoon(w.s.day) else ""))
	var mine := Abroad.here(w, id)
	if not foe:
		c._act(box, "Take passage to another port", passage.bind(c, id, me), "You, your men and your baggage, on somebody else's ship")
	for x in mine:
		c._act(box, "Your ship %s" % x.name, vessel.bind(c, x.id, me), ship_text(x))
	if not foe:
		var n: int = w.s.ships.size()
		c._act(box, "Buy a ship", yard.bind(c, id, me), "You've %d already, and that's as many as you can keep an eye on" % n if n >= Abroad.MOST_SHIPS else "You can sail her yourself, or send her trading", n < Abroad.MOST_SHIPS)
		c._act(box, "Trade abroad", markets.bind(c, id, me), "Persia, the Red Sea, Malacca and Java, or your own coast")
	var away: Array = w.s.ships.filter(func(x): return not x in mine)
	if not away.is_empty():
		c._note(box, "Elsewhere: %s." % World.list(away.map(func(x): return "%s (%s)" % [x.name, "trading" if x.job == "trade" else "tied up in %s" % World.data.cities[x.port].name])))
	c._act(box, "Back", back)


static func ship_text(x: Dictionary) -> String:
	var d: Array = Abroad.SHIPS[x.kind]
	return "%s. Holds %d loads and %d men, with %d guns. Her timbers are at %d in 100" % [d[0], d[2], d[3], d[6], roundi(x.hull / d[4] * 100.0)]


static func passage(c: Campaign, id: String, back: Callable) -> void:
	var w := c.w
	var heads: int = w.men() + w.with_me().size() + 1
	var box := c._page("Passage from %s" % World.data.cities[id].name, null, "There are %d of you, and the captain counts everybody twice. He goes where you've paid him to go, and nowhere else. Horses travel in the hold, and complain." % heads, 900.0)
	var v := c._scroll(box, 380)
	for s in Abroad.sailings(w, id):
		var cost := Abroad.fare(w, id, s[0])
		var r := Kit.row(12)
		v.add_child(r)
		var t := Kit.label("%s, held by %s: %s" % [World.data.cities[s[0]].name, w.realm_name(w.s.cities[s[0]].realm), _rows(s[1])], 16, Kit.ROSE if w.hostile(w.s.cities[s[0]].realm) else Kit.CREAM)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(t)
		c._act(r, "%d rupees" % cost, func():
			c._leave_street()
			Abroad.board(w, id, s[0])
			c.close()
			c.say("You're at sea, bound for %s." % World.data.cities[s[0]].name, true), "You're enemies there" if w.hostile(w.s.cities[s[0]].realm) else "", w.s.money >= cost)
	c._note(box, "You have %d rupees. Pirates work these waters, and storms come mostly from June to September. You'll be warned the day before." % w.s.money)
	c._act(box, "Back", back)


static func yard(c: Campaign, id: String, back: Callable) -> void:
	var w := c.w
	var box := c._page("The shipyard", c._scene("e_forge", 250), "An old man with no thumbs is hitting a plank and listening to it. \"Teak,\" he says. \"The English build in oak, and then they build again.\"")
	for k in Abroad.SHIPS:
		var d: Array = Abroad.SHIPS[k]
		c._act(box, "%s: %d rupees" % [d[0], d[1]], func():
			var x := Abroad.buy(w, k, id)
			c._tell(x.name, c._scene("surat", 250), "That's her name. It was there before you were, and it's bad luck to change it. The crew wants %d rupees a week, and hands you a goat as a receipt." % d[7], vessel.bind(c, x.id, back)), "" if w.s.money >= d[1] else "You haven't the money", w.s.money >= d[1])
		c._note(box, "%s. %d loads, %d men, %d guns, and %d rupees a week for her crew." % [d[8], d[2], d[3], d[6], d[7]])
	c._note(box, "You have %d rupees." % w.s.money)
	c._act(box, "Back", back)


## One of yours, tied up in front of you.
static func vessel(c: Campaign, sid: int, back: Callable) -> void:
	var w := c.w
	var x := Abroad.ship(w, sid)
	var me := vessel.bind(c, sid, back)
	var d: Array = Abroad.SHIPS[x.kind]
	var heads: int = w.men() + w.with_me().size() + 1
	var box := c._page(x.name, c._scene("surat", 250), ship_text(x) + ".")
	c._act(box, "Go aboard and sail her yourself", func():
		var port: String = x.port
		c._leave_street()
		Abroad.board(w, port, "", x)
		c.close()
		c.say("%s is under way. Click a port, or any open water." % x.name, true), "There are %d of you, and she holds %d men" % [heads, d[3]] if heads > d[3] else "Click a port or any open water on the map. While she's here with you, her hold's yours to fill at the market", heads <= d[3])
	if not w.hostile(w.s.cities[x.port].realm):
		c._act(box, "Send her trading", markets.bind(c, x.port, me, sid), "To Persia, the Red Sea, Malacca, Java, or along the coast")
		var fix := Abroad.repair_cost(x)
		c._act(box, "Repair her: %d rupees" % fix if fix > 0 else "She's sound", func():
			w.s.money -= fix
			x.hull = d[4]
			vessel(c, sid, back), "A leaky ship's likelier not to come home", fix > 0 and w.s.money >= fix)
		c._act(box, "Sell her for %d rupees" % Abroad.sale(x), func():
			w.s.money += Abroad.sale(x)
			w.s.ships.erase(x)
			back.call())
	c._act(box, "Back", back)


## Everywhere that your money can go from here, best first.
static func markets(c: Campaign, id: String, back: Callable, sid := 0, stake := 2500) -> void:
	var w := c.w
	var x := Abroad.ship(w, sid) if sid > 0 else {}
	var me := func(n: int): markets(c, id, back, sid, n)
	var box := c._page("Trade abroad, from %s" % World.data.cities[id].name, null, "You put up the money, and your people buy what sells there, sell it, and bring home what sells here. You'll see them on the map, in gold, until they go over the edge of it." + ("" if x.is_empty() else " %s will carry it." % x.name), 1080.0)
	var h := c._flow(box)
	for n in Abroad.STAKES:
		c._act(h, ("• " if n == stake else "") + "%d rupees" % n, me.bind(n), "", n != stake)
	var v := c._scroll(box, 372)
	var all: Array = []
	for to in Abroad.PLACES:
		var f: Dictionary = Abroad.PLACES[to]
		if f.sea and not Abroad.is_port(id) or not f.sea and not x.is_empty():
			continue
		if not f.sea and World.apart(World.data.cities[id].at, f.gate):
			continue
		all.append([to, Abroad.guess(w, id, to, stake, 20, x)])
	if not x.is_empty():
		for to: String in Abroad.PORTS:
			if to != id and not w.hostile(w.s.cities[to].realm):
				var g := Abroad.guess(w, id, to, stake, 20, x)
				if g.clear > 0:
					all.append([to, g])
	all.sort_custom(func(a, b): return a[1].clear / float(a[1].days) > b[1].clear / float(b[1].days))
	for a in all.slice(0, 9):
		var g: Dictionary = a[1]
		var r := Kit.row(10)
		v.add_child(r)
		for q in [g.out, g.back]:
			r.add_child(Icons.of("goods", q if q != "" else "gems", 40))
		var t := Kit.col(1)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(t)
		var far: bool = Abroad.PLACES.has(a[0])
		t.add_child(Kit.label("%s%s, there and back in %d days" % [Abroad.name_of(a[0]), ", " + Abroad.PLACES[a[0]].land if far else "", g.days], 16, Kit.CREAM, Kit.semi))
		t.add_child(Kit.label("%s there and %s back. %s" % [World.cap(_load(g.out, g.n)), _load(g.back, g.m), "It should clear about %d rupees." % g.clear if g.clear > 0 else "It'd lose money today."], 13, Kit.DIM if g.clear > 0 else Kit.ROSE, null, true))
		t.add_child(Kit.label("%d in 100 that it's lost out of sight%s" % [g.risk, ", besides what you can see on the map." if far else "."], 13, Kit.GREEN if g.risk < 8 else (Kit.GOLD if g.risk < 16 else Kit.ROSE)))
		c._act(r, "Send it", send.bind(c, id, a[0], stake, 20, true, false, sid, markets.bind(c, id, back, sid, stake)), Abroad.PLACES[a[0]].text if far else "").size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if not Abroad.is_port(id):
		c._note(box, "For Persia by sea, the Red Sea, Malacca and Java, ask in a port: %s." % World.list(Abroad.PORTS.map(func(p): return World.data.cities[p].name)))
	c._act(box, "Back", back)


static func _load(g: String, n: int) -> String:
	return "%d loads of %s" % [n, World.data.goods[g].name.to_lower()] if g != "" else "silver"


static func send(c: Campaign, id: String, to: String, stake: int, guards: int, sure: bool, again: bool, sid: int, back: Callable) -> void:
	var w := c.w
	var x := Abroad.ship(w, sid) if sid > 0 else {}
	var g := Abroad.guess(w, id, to, stake, guards, x)
	var me := func(n: int, s: bool, a: bool): send(c, id, to, stake, n, s, a, sid, back)
	var far: bool = Abroad.PLACES.has(to)
	var box := c._page("%s to %s" % [World.data.cities[id].name, Abroad.name_of(to)], c._scene({isfahan = "b_persia", hormuz = "b_persia", yarkand = "pirpanjal", lhasa = "camp_snow", malacca = "b_arakan"}.get(to, "surat"), 250), Abroad.PLACES[to].text if far else World.data.cities[to].text)
	box.add_child(Kit.title("Guards", 19))
	var h := c._flow(box)
	for n in [8, 20, 40]:
		c._act(h, ("• " if n == guards else "") + "%d guards" % n, me.bind(n, sure, again), "", n != guards)
	c._act(box, "Insurance: %s" % ("yes, for %d rupees" % Abroad.cover(stake) if sure else "no"), me.bind(guards, not sure, again), "If it's lost, you get %d rupees back" % int(stake * 0.85))
	c._act(box, "When it's home, %s" % ("send it again" if again else "stop and wait for me"), me.bind(guards, sure, not again), "It goes again by itself as long as you can pay for it")
	var all: int = g.cost + (Abroad.cover(stake) if sure else 0)
	c._note(box, "%d rupees now: %d for goods, %d for wages%s%s. You have %d." % [all, stake, g.wages, ", %d for room on somebody's ship" % g.freight if g.freight > 0 else "", ", %d for insurance" % Abroad.cover(stake) if sure else "", w.s.money], Kit.CREAM)
	c._note(box, "About %d days, and it should clear %d rupees. %d in 100 that it's lost out of sight." % [g.days, g.clear - (Abroad.cover(stake) if sure else 0), g.risk], Kit.CREAM)
	c._act(box, "Send it", func():
		Abroad.send(w, id, to, stake, guards, sure, x).again = again
		w.deed("trade", 2)
		c._tell("And off it goes", c._scene("surat" if g.freight > 0 or sid > 0 else "e_caravan", 250), "%s for %s, %d guards, and a letter to your agent there which begins with four lines about his health. Put the day in your journal: it's %s now." % [World.cap(_load(g.out, g.n)), Abroad.name_of(to), guards, World.date(w.s.day)], c._city_home.bind(id)), "" if w.s.money >= all else "You haven't the money", w.s.money >= all)
	c._act(box, "Back", back)


static func venture_text(w: World, v: Dictionary) -> String:
	var p := w.party(v.party)
	var what := _load(v.good, v.n)
	match v.phase:
		"away": return "%s: over the edge of the map, and trading. Expect word about %s." % [Abroad.name_of(v.to), World.date(v.until)]
		"back": return "%s: on the way home to %s with %s, %s." % [Abroad.name_of(v.to), Abroad.name_of(v.home), what, w.near_text(p.pos) if not p.is_empty() else "somewhere"]
	return "%s: on the way out with %s, %s." % [Abroad.name_of(v.to), what, w.near_text(p.pos) if not p.is_empty() else "somewhere"]


## For the estate page.
static func rows(c: Campaign, v: Control, back: Callable) -> void:
	var w := c.w
	for x in w.s.ventures:
		var h := Kit.row(10)
		v.add_child(h)
		h.add_child(Icons.of("goods", x.good if x.good != "" else "gems", 38))
		h.add_child(Kit.label("Trade with " + venture_text(w, x), 14, Kit.CREAM, null, true))
		c._act(h, "Again: %s" % ("yes" if x.again else "no"), func():
			x.again = not x.again
			back.call(), "Whether it goes out again by itself when it's home").size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for x in w.s.ships:
		var h := Kit.row(10)
		v.add_child(h)
		h.add_child(Icons.of("goods", "cotton", 38))
		h.add_child(Kit.label("%s. %s. %s." % [x.name, {trade = "Trading", mine = "Under your feet"}.get(x.job, "Tied up in %s" % World.data.cities[x.port].name if x.port != "" else ""), ship_text(x)], 14, Kit.CREAM, null, true))


## You've met rich strangers.
static func on_road(c: Campaign, box: Control, p: Dictionary) -> void:
	var w := c.w
	var f: Dictionary = Abroad.PLACES[p.far]
	var g: Dictionary = World.data.goods[p.good]
	c._note(box, "They're carrying %s %s %s." % [g.name.to_lower(), "from %s to" % f.name if p.way_in else "home to", World.data.cities[p.city].name if p.way_in else f.name])
	var cost := roundi(float(g.price) * (f.sells[p.good] * 1.25 if p.way_in else w.s.cities[p.city].mult[p.good] * 1.15))
	var left: int = 10 - int(p.get("sold", 0))
	c._act(box, "Buy a load of %s for %d rupees" % [g.name.to_lower(), cost], func():
		w.s.money -= cost
		w.s.goods[p.good] = w.s.goods.get(p.good, 0) + 1
		w.s.paid[p.good] = cost
		p.sold = int(p.get("sold", 0)) + 1
		c.meet(p.id), "They'll part with %d more" % left if left > 0 else "That's all they'll sell", left > 0 and w.s.money >= cost and w.load_now() < w.load_max())
	c._act(box, "Ask about %s" % f.name, func(): c._tell(p.name, c._scene("b_persia" if p.far in ["isfahan", "hormuz"] else "e_caravan", 250), f.text + "\n\nThey pay well there for %s." % World.list(f.buys.keys().slice(0, 4).map(func(x): return World.data.goods[x].name.to_lower())), c.meet.bind(p.id)))


## Before you board them: what guns are for.
static func broadside(c: Campaign, p: Dictionary) -> void:
	var w := c.w
	var x := Abroad.my_ship(w)
	w.s.powder -= 2
	p.guns = true
	var hit := mini(p.men - 3, int(p.men * Abroad.SHIPS[x.kind][6] * w.rng.randf_range(0.007, 0.016)) + 1)
	p.men -= hit
	Abroad.scrape(w, w.rng.randf_range(2, 8))
	c.app.sound("cannon")
	c.say("The guns go off one after another, like a large man falling downstairs. %d fewer of them." % hit, true)
	c.meet(p.id)
