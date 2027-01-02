class_name EstatePages
extends RefCounted
## Everything you own and owe: accounts, building, workshops, caravans and the moneylender. c is the campaign screen.


static func _bar(w: World, n: float, to := 180.0) -> Control:
	return Kit.bar(n, to, Kit.GREEN if n >= 60 else (Kit.GOLD if n >= 42 else Kit.ROSE), 8)


static func _wealth(c: Campaign, box: Control, st: Dictionary) -> void:
	var r := Kit.row(10)
	box.add_child(r)
	r.add_child(Kit.label("Wealth: %s, %d of 100" % [Estate.how_rich(st.wealth), int(st.wealth)], 14, Kit.CREAM, Kit.semi))
	var b := _bar(c.w, st.wealth)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(b)


static func _line(box: Control, what: String, n: int, big := false) -> void:
	var r := Kit.row(8)
	box.add_child(r)
	r.add_child(Kit.label(what, 16 if big else 14, Kit.CREAM, Kit.semi if big else null))
	r.add_child(Kit.gap())
	r.add_child(Kit.label("%+d" % n if n else "0", 16 if big else 14, Kit.GREEN if n > 0 else (Kit.ROSE if n < 0 else Kit.DIM), Kit.semi))
	r.add_child(Kit.gap(10))


static func home(c: Campaign, back: Callable) -> void:
	var w := c.w
	var lines := Estate.weekly(w)
	var sum: int = lines.reduce(func(a, l): return a + l[1], 0)
	var mine := Reign.mine(w) if w.s.own != "" else []
	var something: bool = not (w.s.fiefs.is_empty() and w.s.leases.is_empty() and w.s.shops.is_empty() and w.s.vans.is_empty() and mine.is_empty() and w.s.ventures.is_empty() and w.s.ships.is_empty())
	var box := c._page("Your estate", null, "" if something else "You own what's on your back and what's under your saddle. Any friendly city will sell you a workshop, or load you a caravan: look for \"Business\" there. Any village will let you farm its taxes for a year.", 1060.0)
	var two := Kit.row(28)
	box.add_child(two)
	var l := Kit.col(4)
	l.custom_minimum_size.x = 400
	two.add_child(l)
	l.add_child(Kit.title("Every week, as things stand", 19))
	var ls := c._scroll(l, clampf(lines.size() * 23.0, 90.0, 340.0))
	ls.add_theme_constant_override("separation", 2)
	lines.sort_custom(func(a, b): return a[1] > b[1])
	for x in lines:
		_line(ls, x[0], x[1])
	_line(l, "Left over", sum, true)
	var days: int = 7 - int(w.s.day) % 7
	c._note(l, "Pay day is in %d day%s. Caravans aren't counted here: they send home what they make when they make it." % [days, "" if days == 1 else "s"])
	var r := Kit.col(4)
	two.add_child(r)
	r.add_child(Kit.title("What you have", 19))
	var v := c._scroll(r, clampf((mine.size() + w.s.fiefs.size() + w.s.leases.size() + w.s.shops.size()) * 52.0 + (w.s.vans.size() + w.s.ventures.size() + w.s.ships.size()) * 74.0, 110.0, 390.0))
	for id in mine:
		_place_row(c, v, id, home.bind(c, back))
	for id in w.s.fiefs + w.s.leases.keys().filter(func(x): return not x in w.s.fiefs):
		_place_row(c, v, id, home.bind(c, back))
	for id in w.s.shops:
		var k: Dictionary = w.s.shops[id]
		var h := Kit.row(10)
		v.add_child(h)
		h.add_child(Icons.of("goods", Estate.SHOPS[k.kind][2], 38))
		h.add_child(Kit.label("%s in %s. %s" % [Estate.SHOPS[k.kind][0], World.data.cities[id].name, "Shut: you're at war there" if w.hostile(w.s.cities[id].realm) else "%d rupees a week at today's prices" % Estate.shop_earns(w, id, k.kind)], 14, Kit.CREAM, null, true))
	for x in w.s.vans:
		var h := Kit.row(10)
		v.add_child(h)
		h.add_child(Icons.of("goods", w.party(x.party).get("good", "cotton") if w.party(x.party).get("good", "") != "" else "cotton", 38))
		h.add_child(Kit.label(van_text(w, x), 14, Kit.CREAM, null, true))
		c._act(h, "Orders", van.bind(c, x, home.bind(c, back))).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	AbroadPages.rows(c, v, home.bind(c, back))
	if not something:
		c._note(v, "Nothing yet.")
	if w.s.debt > 0:
		c._note(r, "You owe the bankers %d rupees." % w.s.debt, Kit.ROSE)
	if not w.s.ledger.is_empty():
		c._act(box, "Last week's accounts", ledger.bind(c, home.bind(c, back)))
	c._act(box, "Back", back)


static func ledger(c: Campaign, back: Callable) -> void:
	var box := c._page("Last week's accounts", null, "Written by a clerk who dots things twice. What was actually paid.", 640.0)
	var v := c._scroll(box, clampf(c.w.s.ledger.size() * 25.0, 60.0, 380.0))
	var sum := 0
	for x in c.w.s.ledger:
		_line(v, x[0], x[1])
		sum += int(x[1])
	_line(box, "Left over", sum, true)
	c._act(box, "Back", back)


static func _place_row(c: Campaign, v: Control, id: String, back: Callable) -> void:
	var w := c.w
	var is_city: bool = World.data.cities.has(id)
	var st: Dictionary = w.s.cities[id] if is_city else w.s.villages[id]
	var r := Kit.row(10)
	v.add_child(r)
	var t := Kit.col(1)
	r.add_child(t)
	var tag := "" if is_city or id in w.s.fiefs else ", farmed for %d more days" % int(w.s.leases[id] - w.s.day)
	t.add_child(Kit.label((World.data.cities if is_city else World.data.villages)[id].name + tag, 16, Kit.CREAM, Kit.semi))
	var note := "%s. " % World.cap(Estate.how_rich(st.wealth))
	note += "Building: %s, %d days left." % [_name(st.work.id), ceili(st.work.until - w.s.day)] if not st.work.is_empty() else "Nobody's building anything."
	t.add_child(Kit.label(note, 13, Kit.DIM, null, true))
	if not is_city and st.trouble != "none":
		t.add_child(Kit.label(World.TROUBLE[st.trouble], 13, Kit.ROSE, null, true))
	c._act(r, "Look", place.bind(c, id, back)).size_flags_vertical = Control.SIZE_SHRINK_CENTER


## The painting of a building or a workshop, small.
static func _thumb(what: String) -> Control:
	var t := Kit.picture("scenes/e_%s.jpg" % what, Vector2(105, 70))
	t.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	return t


static func _name(what: String) -> String:
	return (Estate.VILLAGE[what] if Estate.VILLAGE.has(what) else Estate.CITY[what])[0].to_lower()


## One village or city: how it's doing, its tax, and what could be built.
static func place(c: Campaign, id: String, back: Callable) -> void:
	var w := c.w
	var is_city: bool = World.data.cities.has(id)
	var d: Dictionary = (World.data.cities if is_city else World.data.villages)[id]
	var st: Dictionary = w.s.cities[id] if is_city else w.s.villages[id]
	var table: Dictionary = Estate.CITY if is_city else Estate.VILLAGE
	var box := c._page("Improve %s" % d.name, null, "", 1040.0)
	_wealth(c, box, st)
	var rents: bool = not is_city and (id in w.s.fiefs or w.s.leases.has(id))
	if is_city:
		c._note(box, "Rich cities pay more, stock more, hold more men and draw more caravans. They grow with trade, low taxes and tolls, contented villages, and what you build.")
	elif rents:
		c._note(box, "It pays you %d rupees a week. Rich villages pay more, and send more young men. They grow with what you build, light rents, and being left in peace." % Estate.rent(w, id))
		var h := c._flow(box)
		for i in 3:
			c._act(h, ("Now: " if st.tax == i else "") + ["Light rent", "The usual rent", "Heavy rent"][i], func():
				st.tax = i
				place(c, id, back), ["Three tenths less for you. They grow richer, and like you more", "What their grandfathers paid", "Two fifths more for you. They grow poorer, and like you less every week"][i], st.tax != i)
	else:
		c._note(box, "Its taxes come to you with %s's. A rich village makes a rich city." % World.data.cities[d.city].name)
	if not st.work.is_empty():
		c._note(box, "Going up now: %s. %d days left." % [_name(st.work.id), ceili(st.work.until - w.s.day)], Kit.GOLD)
	if not is_city and w.s.leases.has(id) and not id in w.s.fiefs:
		c._note(box, "You only farm its taxes, until %s. What you build stays when you go." % World.date(w.s.leases[id]), Kit.ROSE)
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 22)
	g.add_theme_constant_override("v_separation", 8)
	c._scroll(box, 350).add_child(g)
	for b in table:
		var x: Array = table[b]
		var line := Kit.row(10)
		g.add_child(line)
		line.add_child(_thumb(b))
		var t := Kit.col(2)
		t.custom_minimum_size.x = 350
		line.add_child(t)
		var done: bool = Estate.has(st, b)
		t.add_child(Kit.label(x[0] + (". Built" if done else ""), 15, Kit.GREEN if done else Kit.CREAM, Kit.semi))
		t.add_child(Kit.label(x[3] + ".", 13, Kit.DIM, null, true))
		if not done:
			var cost := Estate.cost(w, id, b)
			var why := "One thing at a time" if not st.work.is_empty() else ("You haven't the money" if w.s.money < cost else "")
			c._act(t, "Build: %d rupees, %d days" % [cost, Estate.days(w, id, b)], func():
				Estate.start(w, id, b)
				c.say("The masons are measuring things in %s." % d.name)
				place(c, id, back), why, why == "").size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	c._note(box, "You have %d rupees." % w.s.money)
	c._act(box, "Back", back)


# --- Business in a city -------------------------------------------------------------

static func business(c: Campaign, id: String, back: Callable) -> void:
	var w := c.w
	var me := business.bind(c, id, back)
	var st: Dictionary = w.s.cities[id]
	var foe: bool = w.hostile(st.realm)
	var box := c._page("Business in %s" % World.data.cities[id].name, c._scene("e_" + w.s.shops[id].kind if w.s.shops.has(id) else "e_banker", 250), "The bankers sit on white sheets under the arcade, and know what everything's worth, including you.")
	_wealth(c, box, st)
	c._note(box, "%d caravans have come in lately.%s" % [roundi(st.trade), " Built here: %s." % ", ".join(st.built.map(func(b): return _name(b))) if not st.built.is_empty() else ""])
	if st.realm == "mine":
		c._act(box, "Improve the city", place.bind(c, id, me), "Bazaars, canals, walls, and a monument if you're feeling immortal")
	var k: Dictionary = w.s.shops.get(id, {})
	if k.is_empty():
		var bar := Estate.shop_bar(w, id)
		c._act(box, "Buy a workshop", shops.bind(c, id, me), bar if bar != "" else "You needn't own land. It pays every week", bar == "")
	else:
		var d: Array = Estate.SHOPS[k.kind]
		c._note(box, "You own %s here. It's making %d rupees a week at today's prices, and has made %d in all." % [d[0].to_lower(), Estate.shop_earns(w, id, k.kind), int(k.made)], Kit.CREAM)
		c._act(box, "Sell it for %d rupees" % int(d[1] * 0.6), func():
			w.s.money += int(d[1] * 0.6)
			w.s.shops.erase(id)
			business(c, id, back))
	var room: bool = w.s.vans.size() < Estate.most_vans(w)
	c._act(box, "Send out a caravan of your own: %d rupees" % Estate.VAN_COST, van_to.bind(c, id, me), "Not from an enemy's city" if foe else ("" if room else "You've %d out already. More skill in Trade lets you run more" % w.s.vans.size()), room and not foe)
	if not foe:
		c._act(box, "Trade abroad: Persia, Turkestan, Tibet and over the sea", AbroadPages.markets.bind(c, id, me), "Bigger money, longer roads, and a real chance of never seeing it again")
	for x in w.s.vans:
		if x.a == id or x.b == id:
			c._act(box, "Your caravan: %s" % Estate.van_name(x), van.bind(c, x, me))
	c._act(box, "See the moneylender" + (" (you owe %d)" % w.s.debt if w.s.debt > 0 else ""), bank.bind(c, id, me))
	c._act(box, "Your estate", home.bind(c, me), "Accounts, land, workshops and caravans, all on one page")
	c._act(box, "Back", back)


static func shops(c: Campaign, id: String, back: Callable) -> void:
	var w := c.w
	var box := c._page("Buy a workshop in %s" % World.data.cities[id].name, null, "It buys its own cotton, pays its own men, and sends you what's left. If the price of what it makes goes up here, so does your share. If you go to war with whoever holds the city, it shuts until you've made it up.", 1000.0)
	var v := c._scroll(box, 420)
	for k in Estate.SHOPS:
		var d: Array = Estate.SHOPS[k]
		if not Estate.shop_fits(k, id):
			continue
		var n := Estate.shop_earns(w, id, k)
		var r := Kit.row(12)
		v.add_child(r)
		r.add_child(_thumb(k))
		var t := Kit.col(1)
		r.add_child(t)
		t.add_child(Kit.label(d[0], 16, Kit.CREAM, Kit.semi))
		var price: float = float(World.data.goods[d[2]].price) * w.s.cities[id].mult[d[2]]
		t.add_child(Kit.label("%s sells for about %d a load here. %s" % [World.data.goods[d[2]].name, int(price), "It would clear %d rupees a week, and pay for itself in %d weeks." % [n, ceili(d[1] / float(n))] if n > 0 else "It would lose money today."], 13, Kit.DIM if n > 0 else Kit.ROSE, null, true))
		c._act(r, "Buy: %d" % d[1], func():
			w.s.money -= d[1]
			w.s.shops[id] = {kind = k, made = 0}
			c.say("You own %s." % d[0].to_lower())
			back.call(), "" if w.s.money >= d[1] else "You haven't the money", w.s.money >= d[1]).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c._note(box, "You have %d rupees." % w.s.money)
	c._act(box, "Back", back)


## Where to? Each road with what it should clear, how long it takes, and who's been seen on it.
static func van_to(c: Campaign, id: String, back: Callable) -> void:
	var w := c.w
	var box := c._page("A caravan from %s" % World.data.cities[id].name, null, "Ten bullocks and six drivers, with 400 rupees to trade with. They go there and back for as long as you like, buying what's cheap and selling it where it isn't. What they make comes to you by banker's letter.", 1040.0)
	var v := c._scroll(box, 420)
	var ways: Array = []
	for to in World.data.cities:
		if to == id or w.hostile(w.s.cities[to].realm) or World.apart(World.data.cities[id].at, World.data.cities[to].at):
			continue
		var g := Estate.van_guess(w, id, to)
		if g.days <= 28 and g.clear > 0:
			ways.append([to, g, g.clear / float(g.days * 2) * 7.0])
	ways.sort_custom(func(a, b): return a[2] > b[2])
	for x in ways.slice(0, 8):
		var g: Dictionary = x[1]
		var r := Kit.row(10)
		v.add_child(r)
		for q in [g.out, g.home]:
			if q != "":
				r.add_child(Icons.of("goods", q, 40))
		var t := Kit.col(1)
		r.add_child(t)
		t.add_child(Kit.label("%s, %d days each way" % [World.data.cities[x[0]].name, g.days], 16, Kit.CREAM, Kit.semi))
		var there: String = World.data.goods[g.out].name.to_lower() if g.out != "" else "nothing"
		var again: String = World.data.goods[g.home].name.to_lower() if g.home != "" else "nothing"
		t.add_child(Kit.label("%s there and %s back. First round trip: about %d rupees. Less later, as prices settle." % [World.cap(there), again, g.clear], 13, Kit.DIM, null, true))
		t.add_child(Kit.label("No gangs seen by this road." if g.gangs == 0 else "%d gang%s near this road, the biggest %d men." % [g.gangs, "" if g.gangs == 1 else "s", g.biggest], 13, Kit.GREEN if g.gangs == 0 else Kit.ROSE))
		c._act(r, "This one", van_who.bind(c, id, x[0], 8, "", true, van_to.bind(c, id, back))).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if ways.is_empty():
		c._note(v, "There's nowhere worth going from here just now.")
	c._act(box, "Back", back)


static func van_who(c: Campaign, a: String, b: String, guards: int, lead: String, sure: bool, back: Callable) -> void:
	var w := c.w
	var g := Estate.van_guess(w, a, b)
	var box := c._page("%s to %s" % [World.data.cities[a].name, World.data.cities[b].name], null, "Who goes with it?")
	var again := func(n: int, who: String, s: bool): van_who(c, a, b, n, who, s, back)
	box.add_child(Kit.title("Guards", 19))
	var h := c._flow(box)
	for n in [4, 8, 14, 20]:
		c._act(h, ("• " if n == guards else "") + "%d guards" % n, again.bind(n, lead, sure), "%d rupees a week" % (n * 2), n != guards)
	c._note(box, "Gangs count heads before they jump out. %s" % ("Nobody's been seen on this road lately." if g.gangs == 0 else "The biggest gang seen near it has %d men." % g.biggest))
	box.add_child(Kit.title("Who counts the money?", 19))
	var v := c._scroll(box, 150)
	c._act(v, ("• " if lead == "" else "") + "A clerk. He's honest, up to a point", again.bind(guards, "", sure), "", lead != "")
	for id in w.with_me():
		var k: Dictionary = World.data.comps[id]
		c._act(v, ("• " if lead == id else "") + "%s, Trade %d" % [k.name, k.skills.get("trade", 0)], again.bind(guards, id, sure), "They'll leave you to go with it, and come back when you sell up", lead != id)
	c._act(box, "Insurance: %s" % ("yes" if sure else "no"), again.bind(guards, lead, not sure), "12 rupees a week. If it's robbed, you get 550 back")
	var wage := 6 + guards * 2 + (12 if sure else 0)
	c._note(box, "That's %d rupees now, and %d a week in wages. You have %d." % [Estate.VAN_COST, wage, w.s.money], Kit.CREAM)
	c._act(box, "Send it", func():
		Estate.new_van(w, a, b, guards, lead, sure)
		w.deed("trade", 1)
		c._tell("The bells go first", c._scene("e_caravan", 250), "Ten bullocks, six drivers, %d guards and one goat that nobody will admit to owning. You can see them on the map, in gold." % guards, business.bind(c, a, c._city_home.bind(a))), "" if w.s.money >= Estate.VAN_COST else "You haven't the money", w.s.money >= Estate.VAN_COST)
	c._act(box, "Back", back)


static func van_text(w: World, x: Dictionary) -> String:
	var p: Dictionary = w.party(x.party)
	var where := "Waiting in %s for the war to end." % World.data.cities[x.stuck].name if x.get("stuck", "") != "" else "On the road to %s%s." % [World.data.cities[p.goal].name if not p.is_empty() else "somewhere", " with %d loads of %s" % [x.load, World.data.goods[p.good].name.to_lower()] if not p.is_empty() and x.load > 0 else ""]
	var weeks: float = maxf(1.0, (w.s.day - x.since) / 7.0)
	return "%s. %s %d trips, and %d rupees sent home: about %d a week before wages of %d." % [Estate.van_name(x), where, x.trips, x.made, int(x.made / weeks), Estate.van_wage(x)]


static func van(c: Campaign, x: Dictionary, back: Callable) -> void:
	var w := c.w
	var lead: String = x.get("lead", "")
	var box := c._page("Your caravan: %s" % Estate.van_name(x), c._scene("e_caravan", 250), van_text(w, x))
	c._note(box, "%d guards. %s keeps the money.%s" % [x.guards, World.data.comps[lead].name if lead != "" else "A clerk", " Insured." if x.get("insured", false) else " Not insured."], Kit.CREAM)
	var h := c._flow(box)
	c._act(h, "Four more guards", func():
		x.guards += 4
		_men(w, x)
		van(c, x, back), "8 rupees more a week", x.guards < 24)
	c._act(h, "Four fewer", func():
		x.guards -= 4
		_men(w, x)
		van(c, x, back), "8 rupees less a week", x.guards >= 8)
	c._act(h, "Stop the insurance" if x.get("insured", false) else "Insure it", func():
		x.insured = not x.get("insured", false)
		van(c, x, back), "12 rupees a week. If it's robbed, you get 550 back")
	if x.get("closing", false):
		c._note(box, "They'll sell up at the next city.", Kit.GOLD)
		c._act(box, "Keep it going after all", func():
			x.closing = false
			van(c, x, back))
	elif x.get("stuck", "") == "":
		c._act(box, "Sell up when it gets there", func():
			x.closing = true
			van(c, x, back), "You get the trading money back, and 220 rupees for the bullocks")
	else:
		c._act(box, "Sell up now", func():
			w.s.money += x.purse + 220
			Estate.free_lead(w, x)
			w.s.vans.erase(x)
			back.call(), "%d rupees" % (x.purse + 220))
	c._act(box, "Back", back)


static func _men(w: World, x: Dictionary) -> void:
	var p: Dictionary = w.party(x.party)
	if not p.is_empty():
		p.men = 6 + x.guards
		p.q = Estate.guard_q(x.guards)


static func bank(c: Campaign, id: String, back: Callable) -> void:
	var w := c.w
	var most := Estate.limit(w)
	var box := c._page("The moneylender", c._scene("e_banker", 250), "\"Money's like a wife's brother,\" he says. \"Easy to let in.\"")
	c._note(box, "He'll trust you with %d rupees in all, going by your name and what you own. You owe him %s. The interest is %d in 100, every week, taken on pay day." % [most, "nothing" if w.s.debt == 0 else "%d" % w.s.debt, roundi(100.0 * Estate.rate(w))], Kit.CREAM)
	var h := c._flow(box)
	for n in [200, 500, 1000, 2500]:
		if n <= most or n == 200:
			c._act(h, "Borrow %d" % n, func():
				w.s.debt += n
				w.s.money += n
				bank(c, id, back), "%d rupees a week in interest" % ceili(n * Estate.rate(w)) if w.s.debt + n <= most else "He won't go that far", w.s.debt + n <= most)
	if w.s.debt > 0:
		var h2 := c._flow(box)
		for n in [200, 1000, w.s.debt]:
			if n < w.s.debt or n == w.s.debt and h2.get_child_count() == [200, 1000].filter(func(m): return m < w.s.debt).size():
				c._act(h2, "Pay back %s" % ("all of it" if n == w.s.debt else str(n)), func():
					w.s.debt -= n
					w.s.money -= n
					if w.s.debt == 0: w.stand("khatris", 3)
					bank(c, id, back), "", w.s.money >= n)
	c._act(box, "Back", back)


# --- On a village's own page -----------------------------------------------------------

static func village_buttons(c: Campaign, box: Control, id: String) -> void:
	var w := c.w
	var st: Dictionary = w.s.villages[id]
	var me := c.village_menu.bind(id)
	_wealth(c, box, st)
	if Estate.village_yours(w, id):
		if st.get("kept", 0) > 0:
			c._act(box, "Fetch your grain from the granary (%d loads)" % st.kept, func():
				var n: int = mini(st.kept, w.load_max() - w.load_now())
				w.s.goods.grain = w.s.goods.get("grain", 0) + n
				st.kept -= n
				c.village_menu(id), "", w.load_now() < w.load_max())
		var doing := "" if st.work.is_empty() else " (%s, %d days left)" % [_name(st.work.id), ceili(st.work.until - w.s.day)]
		c._act(box, "Improve the village%s" % doing, place.bind(c, id, me), "Wells, granaries, roads, a house of your own" + (", and what they pay" if id in w.s.fiefs or w.s.leases.has(id) else ""))
	elif st.rel > -20:
		var cost := Estate.lease_cost(w, id)
		var bar := Estate.lease_bar(w, id)
		if bar == "" and w.s.money < cost: bar = "You haven't the money"
		c._act(box, "Farm its taxes for a year: %d rupees" % cost, func():
			w.s.money -= cost
			w.s.leases[id] = w.s.day + 365.0
			c.say("The taxes of %s are yours for a year. So are its problems." % World.data.villages[id].name)
			c.village_menu(id), bar if bar != "" else "You pay the king now, and collect about %d rupees a week. You can build here too" % Estate.rent(w, id), bar == "")


# --- Caravans on the road -----------------------------------------------------------------

## Buying from somebody else's bullocks, or looking over your own.
static func on_road(c: Campaign, box: Control, p: Dictionary) -> void:
	var w := c.w
	var again := c.meet.bind(p.id)
	if p.has("van"):
		for x in w.s.vans:
			if x.id == p.van:
				c._note(box, van_text(w, x), Kit.CREAM)
				c._act(box, "Give them orders", van.bind(c, x, again))
		return
	if p.has("venture"):
		for x in w.s.ventures:
			if x.id == p.venture:
				c._note(box, AbroadPages.venture_text(w, x), Kit.CREAM)
		return
	if p.good == "":
		return
	if p.has("far"):
		AbroadPages.on_road(c, box, p)
		return
	var g: Dictionary = World.data.goods[p.good]
	c._note(box, "They're carrying %s from %s to %s." % [g.name.to_lower(), World.data.cities[p.from].name if p.get("from", "") != "" else "far away", World.data.cities[p.goal].name])
	var cost := roundi(float(g.price) * (w.s.cities[p.from].mult[p.good] if p.get("from", "") != "" else 1.0) * 1.12)
	var left: int = 4 - int(p.get("sold", 0))
	c._act(box, "Buy a load of %s for %d rupees" % [g.name.to_lower(), cost], func():
		w.s.money -= cost
		w.s.goods[p.good] = w.s.goods.get(p.good, 0) + 1
		w.s.paid[p.good] = cost
		p.sold = int(p.get("sold", 0)) + 1
		again.call(), "They'll part with %d more" % left if left > 0 else "That's all they'll sell", left > 0 and w.s.money >= cost and w.load_now() < w.load_max())
	c._act(box, "Ask what the roads are saying", func():
		c._tell(p.name, c._scene("e_caravan", 250), w.rumour(p.goal), again))
