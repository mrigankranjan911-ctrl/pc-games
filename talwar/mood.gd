class_name Mood
## What the men think of all this. Every reason has a number, and the numbers add up to where their spirits are heading.
## What's just happened (a win, a lost fight, a feast) is on top of that, and wears off.

const START := 45.0
const TASTES := {salt = [3.0, "Salt"], sugar = [3.0, "Sugar"], pepper = [3.0, "Pepper and spice"], spice = [3.0, "Pepper and spice"]}

static func word(m: float) -> String:
	return "singing" if m > 70 else ("steady" if m > 40 else ("grumbling" if m > 20 else "counting the exits"))


static func foods(w: World) -> Array:
	return World.data.goods.keys().filter(func(g): return int(World.data.goods[g].food) > 0 and w.s.goods.get(g, 0) > 0)


## [[what, how much, why]]
static func reasons(w: World) -> Array:
	var s: Dictionary = w.s
	var out: Array = [["Where any band starts", START, "Men who've signed up, been fed once and not yet met you."]]
	var add := func(what: String, n: float, why: String) -> void:
		if absf(n) >= 0.5:
			out.append([what, roundf(n), why])
	add.call("Your command", s.skill.command * 2.0, "2 for each point of Command.")
	add.call("Your charisma", s.skill.charm * 1.0, "1 for each point of Charisma.")
	add.call("The way you look on the field", minf(6.0, w.awe_worn().n * 0.5), "1 for every 2 awe in your warrior's garb, up to 6.")
	add.call("Your name", minf(8.0, s.renown / 50.0), "1 for every 50 renown, up to 8. They like to say whose men they are.")
	var had := foods(w)
	var names: Array = had.map(func(g): return World.data.goods[g].name.to_lower())
	if s.get("hungry", 0) > 0:
		add.call("Empty pots", -25.0, "There's nothing to eat at all.")
	elif had.is_empty():
		add.call("The last of the sacks", -10.0, "The stores are empty, and they've counted the ladles.")
	elif had.size() == 1:
		add.call("Nothing but %s" % names[0], -6.0, "%s for breakfast, and %s for supper." % [World.cap(names[0]), names[0]])
	else:
		add.call("%d kinds of food" % had.size(), [2.0, 6.0, 9.0, 12.0, 14.0][mini(had.size() - 2, 4)], "In the sacks: %s." % ", ".join(names))
	var spiced := {}
	for g in TASTES:
		if s.get("taste", {}).get(g, 0.0) > 0.0 or s.goods.get(g, 0) > 0:
			spiced[TASTES[g][1]] = TASTES[g][0]
	for k in spiced:
		add.call("%s in the pot" % k, spiced[k], "One load lasts a small band for weeks.")
	if s.day - s.get("unpaid", -99.0) < 14.0:
		add.call("You didn't pay them", -15.0, "It takes them two weeks to forget. Pay day's every seventh day.")
	elif s.day - World.START > 7.0:
		add.call("Paid on time", 4.0, "Every seven days, and they've noticed.")
	var road := road_days(w)
	if road <= 3.0:
		add.call("Rested", 4.0, "They've slept under a roof, or near one, in the last three days.")
	elif road > 10.0:
		add.call("%d days on the road" % int(road), -minf(10.0, (road - 10.0) * 0.7), "Any city or village will cure it, and so will a day's rest in camp.")
	var many: int = w.men() - (20 + s.skill.command * 8)
	if many > 0:
		add.call("Too many for you to know", -minf(12.0, many * 0.35), "With your Command, you can keep %d men's names straight." % (20 + s.skill.command * 8))
	if w.men() > 0:
		add.call("The wounded", -10.0 * float(w.men() - w.fit_men()) / w.men(), "It's hard to sleep near it. A healer helps.")
	if s.deeds.get("cruelty", 0.0) > 2.0:
		add.call("What you've had them do", -minf(6.0, s.deeds.cruelty * 0.4), "They were there.")
	if not s.camp_at.is_empty():
		add.call("Sitting outside a wall", -minf(8.0, s.camp_at.get("days", 0) * 0.5), "Sieges are dull, and then they aren't.")
	return out


static func road_days(w: World) -> float:
	return w.s.day - w.s.get("rested", w.s.day)


static func aim(w: World) -> float:
	var n := 0.0
	for r in reasons(w):
		n += r[1]
	return clampf(n, 0.0, 100.0)


## Once a day.
static func day(w: World) -> void:
	var s: Dictionary = w.s
	if s.at != "":
		s.rested = s.day
	elif not s.has("rested"):
		s.rested = s.day
	var left: Dictionary = s.get_or_add("taste", {})
	var pinch := (w.men() + 2) / 14.0
	for g in TASTES:
		if left.get(g, 0.0) > 0.0:
			left[g] = left[g] - pinch
		elif s.goods.get(g, 0) > 0 and s.at == "":
			s.goods[g] -= 1
			if s.goods[g] == 0:
				s.goods.erase(g)
			left[g] = 45.0
	var to := aim(w)
	s.morale = move_toward(s.morale, to, 0.6 + absf(to - s.morale) * 0.10)
	if s.morale < 18.0 and w.men() > 4 and w.rng.randf() < 0.35:
		w.lose_men(1)
		w.tell("One of the men's gone in the night. The mood's bad: look at Warband to see why.")


## What would help most, best first: [[what to do, gain]]
static func advice(w: World) -> Array:
	var s: Dictionary = w.s
	var out: Array = []
	var had := foods(w)
	var n := had.size()
	var worth: Array = [-10.0, -6.0, 2.0, 6.0, 9.0, 12.0, 14.0]
	if n < 6:
		var lack: Array = World.data.goods.keys().filter(func(g): return int(World.data.goods[g].food) > 0 and not g in had)
		out.append(["Buy another kind of food (%s)" % " or ".join(lack.slice(0, 2).map(func(g): return World.data.goods[g].name.to_lower())), worth[n + 1] - worth[n]])
	var spiced := {}
	for g in TASTES:
		if s.get("taste", {}).get(g, 0.0) > 0.0 or s.goods.get(g, 0) > 0:
			spiced[TASTES[g][1]] = true
	for k in [["Salt", "salt"], ["Sugar", "sugar"], ["Pepper and spice", "pepper"]]:
		if not spiced.has(k[0]):
			out.append(["Buy a load of %s" % k[1], 3.0])
	if road_days(w) > 10.0:
		out.append(["Rest a day in camp, or sleep in a town", minf(10.0, (road_days(w) - 10.0) * 0.7) + 4.0])
	if s.day - s.get("unpaid", -99.0) < 14.0:
		out.append(["Have %d rupees ready on the next pay day" % w.wages(), 15.0])
	if s.day - s.get("feast", -9.0) > 4.0:
		out.append(["Buy them supper at an inn (it wears off)", 8.0])
	if s.points > 0:
		out.append(["Put a spare skill point into Command", 2.0])
	out.sort_custom(func(a, b): return a[1] > b[1])
	return out


static func effects(w: World) -> String:
	var m: float = w.s.morale
	var p := roundi((m - 60.0) / 3.0)
	return "Right now they fight %s in battles you don't lead yourself%s." % ["%d%% %s" % [absi(p), "better" if p > 0 else "worse"] if p != 0 else "as well as they should", ". Under 18, men start to slip away at night" if m < 40.0 else ""]
