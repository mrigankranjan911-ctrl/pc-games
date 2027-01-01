class_name Factions
extends RefCounted
## Every lord wants something, and his king either has it to give or hasn't. Lords who want the same thing stand together at court,
## ask for it once a month, and walk out if they're refused often enough.
## In the save: lords[id].mood (0 to 100: how content he is where he is). realms[r].court = {ask, no, push, heard, word}. Your own court is reign.court.

const KINDS := {
	swords = {name = "The swords", wants = ["battle", "fame", "land"], foe = "quiet"},
	quiet = {name = "The peace party", wants = ["peace", "home", "learning", "justice"], foe = "swords"},
	hungry = {name = "The open hands", wants = ["gold", "office", "throne"], foe = ""},
	loyal = {name = "The king's own men", wants = ["honour"], foe = ""},
}
const WANT := {land = "land", honour = "a king who keeps his word", gold = "money", battle = "a good war", peace = "peace", fame = "his name in a song",
	learning = "books, and quiet to read them in", justice = "fair taxes", office = "a post at court", throne = "the throne", home = "to be left alone at home"}
const MONTH := 28


static func catch_up(w: World) -> void:
	for id in w.s.lords:
		if not w.s.lords[id].has("mood"):
			w.s.lords[id].mood = 52.0 + absi(hash(id)) % 15
	for r in w.s.realms:
		court(w, r)


static func court(w: World, r: String) -> Dictionary:
	var at: Dictionary = w.s.reign if r == "mine" else w.s.realms[r]
	if not at.has("court"):
		at.court = {ask = w.s.day + 10.0 + absi(hash(r)) % MONTH, no = {}, push = {}, heard = {}, word = -99.0, won = -999.0, lost = -999.0}
	return at.court


static func kind_of(id: String) -> String:
	for k in KINDS:
		if World.data.lords[id].wants in KINDS[k].wants: return k
	return "loyal"


## The lords of a realm, its ruler left out.
static func lords(w: World, r: String) -> Array:
	return w.s.lords.keys().filter(func(id): return w.s.lords[id].realm == r and w.s.lords[id].held == "" and World.data.lords[id].rank != "ruler")


static func members(w: World, r: String, k: String) -> Array:
	var a := lords(w, r).filter(func(id): return kind_of(id) == k)
	a.sort_custom(func(x, y): return weight(x) > weight(y))
	return a


static func weight(id: String) -> float:
	return float(World.data.lords[id].men) * (1.5 if World.data.lords[id].rank == "great" else 1.0)


## How much of the court they are, 0 to 1.
static func share(w: World, r: String, k: String) -> float:
	var all := lords(w, r).reduce(func(a, id): return a + weight(id), 0.0) as float
	return 0.0 if all <= 0.0 else (members(w, r, k).reduce(func(a, id): return a + weight(id), 0.0) as float) / all


static func mood(w: World, r: String, k: String) -> float:
	var n := 0.0
	var all := 0.0
	for id in members(w, r, k):
		n += w.s.lords[id].mood * weight(id)
		all += weight(id)
	return n / all if all > 0.0 else 50.0


## What the lords can see for themselves.
static func facts(w: World, r: String) -> Dictionary:
	var held: Array = Purse.cities(w, r)
	var c := court(w, r)
	var f := {war = Purse.fighting(w, r), won = w.s.day - c.won, lost = w.s.day - c.lost, cities = held.size(), lords = lords(w, r).size(),
		books = held.any(func(x): return Estate.has(w.s.cities[x], "college") or Estate.has(w.s.cities[x], "hospital")), heard = c.heard}
	if r == "mine":
		f.owed = 1 if w.s.day - w.s.get("unpaid", -99.0) < 14.0 else 0
		f.weeks = w.s.money / maxf(30.0, w.wages())
		f.levy = int(w.s.reign.laws.tax) == 2
	else:
		f.owed = w.s.realms[r].owed
		f.weeks = Purse.weeks(w, r)
		f.levy = w.s.realms[r].levy
	return f


## [how far it moves him, why, in his own words or the court's]
static func why(w: World, id: String, f: Dictionary) -> Array:
	var d := float(w.s.day)
	match World.data.lords[id].wants:
		"gold":
			if f.owed > 0: return [-36.0, "He hasn't been paid."]
			if f.weeks < 5.0: return [-14.0, "He's heard an echo in the treasury."]
			return [18.0, "He's paid on the day, and now and then before it."] if f.weeks > 12.0 else [0.0, "He's paid. He'd like to be paid more."]
		"land":
			if f.won < 240.0: return [24.0, "There's new land to give, and he's at the front of the queue."]
			if f.lost < 300.0: return [-22.0, "Land's been lost. He's wondering whose goes next."]
			return [-14.0, "There are more lords than land, and nothing left to give him."] if f.lords > f.cities * 2 else [2.0, "He's waiting to be given some."]
		"honour":
			if f.owed >= 2: return [-20.0, "A king who doesn't pay isn't keeping his word."]
			return [-8.0, "They've lost a city, and nobody's gone back for it."] if f.lost < 240.0 else [18.0, "His king's word has held so far."]
		"battle":
			return [18.0, "There's a war on, and he's whistling."] if f.war else [-16.0, "He hasn't drawn his sword since he last cleaned it."]
		"peace":
			return [-18.0, "There's a war on, and it isn't his."] if f.war else [18.0, "Nobody's fighting. He'd like it kept that way."]
		"home":
			return [-14.0, "He's a long way from his own roof, because of somebody's war."] if f.war else [14.0, "He's at home. He asks for nothing else."]
		"fame":
			if f.won < 300.0: return [20.0, "They're singing about the last siege, and he's in the second verse."]
			return [-20.0, "They're singing about the last siege. It isn't that kind of song."] if f.lost < 300.0 else [-8.0, "Nobody's sung about him lately."]
		"learning":
			if f.books: return [18.0, "There's a place for scholars here, and he's always in it."]
			return [-10.0, "The book money's gone on gunpowder."] if f.war else [4.0, "It's quiet enough to read."]
		"justice":
			return [-24.0, "He's seen what the tax men leave behind them."] if f.levy else [14.0, "The taxes are fair, or near enough."]
		"office":
			return [22.0, "He's been given something to be in charge of."] if d - f.heard.get("hungry", -999.0) < 180.0 else [-12.0, "Nobody's asked him to run anything."]
		"throne":
			return [-26.0, "He thinks he'd do it better, and lately he isn't the only one."] if f.owed > 0 or f.cities <= 1 or f.lost < 200.0 else [-4.0, "He thinks he'd do it better. He's waiting."]
	return [0.0, ""]


static func word(n: float) -> String:
	if n < 22.0: return "ready to leave"
	if n < 38.0: return "angry"
	if n < 52.0: return "restless"
	return "content" if n < 72.0 else "his king's man"


static func month_word(w: World, r: String) -> String:
	var n := maxi(1, ceili(court(w, r).ask - w.s.day))
	return "tomorrow" if n == 1 else "in %d days" % n


## Once a week: every lord looks about him.
static func week(w: World) -> void:
	for r in w.s.realms.keys() + (["mine"] if w.s.own != "" else []):
		if r != "mine" and not w.s.realms[r].alive:
			continue
		var f := facts(w, r)
		for id in lords(w, r):
			var l: Dictionary = w.s.lords[id]
			var to: float = 52.0 + why(w, id, f)[0] - (12.0 if f.owed >= 2 else 0.0)
			if r == "mine": to += l.rel * 0.25 + (w.s.reign.standing - 50.0) * 0.3
			l.mood = clampf(l.mood + (to - l.mood) * (0.13 if to < l.mood else 0.08), 0, 100)
		var c := court(w, r)
		if w.s.day >= c.ask:
			c.ask = w.s.day + MONTH
			sit(w, r)


## The thing a faction would ask for today: {what, who, text}, or nothing.
static func demand(w: World, r: String, k: String) -> Dictionary:
	var f := facts(w, r)
	match k:
		"swords":
			if f.war: return {}
			var who := prey(w, r)
			return {} if who == "" else {what = "war", who = who, text = "War with %s" % w.realm_name(who)}
		"quiet":
			if f.war:
				var who := tired_of(w, r)
				if who != "": return {what = "peace", who = who, text = "Peace with %s" % w.realm_name(who)}
			return {what = "taxes", who = "", text = "Lower taxes"} if f.levy else {}
		"hungry":
			if f.owed > 0: return {what = "post", who = "", text = "A post at court for one of them, since there's no money"}
			return {what = "gold", who = "", text = "A share of the treasury"}
	return {}


## The weakest neighbour that it's lawful to pick on.
static func prey(w: World, r: String) -> String:
	var top := ""
	var least := INF
	for o in World.data.realms.keys() + (["mine"] if w.s.own != "" else []):
		if o == r or o != "mine" and not w.s.realms[o].alive or w.at_war(r, o) or w.s.truce.get(World.pair(r, o), -1.0) > w.s.day:
			continue
		if not w.s.reign.is_empty() and (r == "mine" or r in w.s.reign.vassals) and (o == "mine" or o in w.s.reign.vassals):
			continue
		var n: float = w.gap_between(r, o)
		if n < 330.0 and w._strength(o) + n * 0.3 < least:
			least = w._strength(o) + n * 0.3
			top = o
	return top


## The war that's gone on longest. The brothers' war can't be talked away: only one of them gets the throne.
static func tired_of(w: World, r: String) -> String:
	var sons := ["dara", "aurangzeb", "murad", "shuja"]
	var top := ""
	for o in w.s.realms.keys() + (["mine"] if w.s.own != "" else []):
		if o != r and w.at_war(r, o) and not (r in sons and o in sons) and (top == "" or w.s.wars[World.pair(r, o)] < w.s.wars[World.pair(r, top)]):
			top = o
	return top


## The chance in a hundred that the king says yes.
static func odds(w: World, r: String, k: String, d: Dictionary) -> int:
	if d.is_empty(): return 0
	var n: float = 28.0 + share(w, r, k) * 45.0 + court(w, r).push.get(k, 0.0) + clampf(50.0 - mood(w, r, k), 0.0, 40.0) * 0.4
	var likes: String = World.data.lords[w.ruler_of(r)].wants
	var money := Purse.weeks(w, r)
	match d.what:
		"war": n += (18.0 if likes in KINDS.swords.wants + ["throne"] else -14.0) + clampf((money - 8.0) * 3.0, -40.0, 15.0)
		"peace": n += (18.0 if likes in KINDS.quiet.wants else -6.0) + clampf((8.0 - money) * 4.0, -10.0, 30.0)
		"taxes": n += (12.0 if likes == "justice" else 0.0) + clampf((money - 7.0) * 6.0, -45.0, 20.0)
		"gold": n += (-14.0 if likes == "gold" else 0.0) + clampf((money - 9.0) * 5.0, -50.0, 20.0)
		"post": n += 10.0
	return clampi(roundi(n), 3, 95)


## The court sits. The loudest faction asks, and the king answers.
static func sit(w: World, r: String) -> void:
	var c := court(w, r)
	var top := ""
	var loud := 9.0
	for k in ["swords", "quiet", "hungry"]:
		var push: float = c.push.get(k, 0.0)
		var n: float = share(w, r, k) * maxf(0.0, 62.0 - mood(w, r, k)) + push
		if n > loud and not members(w, r, k).is_empty() and not demand(w, r, k).is_empty():
			loud = n
			top = k
	if top == "":
		c.push = {}
		return
	var d := demand(w, r, top)
	if r == "mine":
		w.news.append({kind = "reign", what = "demand"})
		c.asked = {k = top, what = d.what, who = d.who, text = d.text}
		return
	var yes := w.rng.randf() * 100.0 < odds(w, r, top, d)
	var mine: bool = absf(c.push.get(top, 0.0)) > 0.0
	c.push = {}
	answer(w, r, top, d, yes)
	if yes and d.what != "war" and d.what != "peace" or not yes and mine:      # wars and treaties announce themselves
		w.tell("At the court of %s, %s asked for %s. The answer was %s.%s" % [w.realm_name(r), KINDS[top].name.to_lower(), d.text.left(1).to_lower() + d.text.substr(1), "yes" if yes else "no", " They know whose side you were on." if mine else ""], mine)


static func answer(w: World, r: String, k: String, d: Dictionary, yes: bool) -> void:
	var c := court(w, r)
	var foe: String = KINDS[k].foe
	var tally: String = d.what + (" yes" if yes else " no")
	w.s.get_or_add("asks", {})[tally] = w.s.asks.get(tally, 0) + 1
	for id in lords(w, r):
		var of := kind_of(id)
		if of == k: w.s.lords[id].mood = clampf(w.s.lords[id].mood + (20.0 if yes else -11.0), 0, 100)
		elif of == foe and yes: w.s.lords[id].mood = clampf(w.s.lords[id].mood - 8.0, 0, 100)
		if r == "mine" and of == k: w.like_lord(id, 6 if yes else -5)
	if yes:
		c.no[k] = 0
		c.heard[k] = w.s.day
		match d.what:
			"war": w.declare(r, d.who)
			"peace":
				w.s.wars.erase(World.pair(r, d.who))
				w.s.truce[World.pair(r, d.who)] = w.s.day + 120
				w.tell("%s and %s have made peace. The peace party wouldn't stop talking until they did." % [World.cap(w.realm_name(r)), w.realm_name(d.who)], w.my_realm() in [r, d.who])
			"taxes":
				if r == "mine": Reign.pass_law(w, "tax", 1)
				else: w.s.realms[r].levy = false
			"gold":
				if r == "mine": w.s.money = maxi(0, w.s.money - gift(w))
				else: w.s.realms[r].gold -= Purse.spends(w, r) * 2.0
			"post":
				if r == "mine": Reign.add(w, -2)
		return
	c.no[k] = c.no.get(k, 0) + 1
	if c.no[k] >= 2 and mood(w, r, k) < 32.0:
		c.no[k] = 0
		walk_out(w, r, k)


## What your own court's open hands expect.
static func gift(w: World) -> int:
	return 120 + members(w, "mine", "hungry").size() * 90


## Refused once too often. The angriest leave, and a man who holds the keys of a city takes them with him.
static func walk_out(w: World, r: String, k: String) -> void:
	var gone := members(w, r, k).filter(func(id): return w.s.lords[id].mood < 36.0).slice(0, 3)
	if gone.is_empty(): return
	var to := Purse.better(w, r)
	if to == "": return
	var lead: String = gone[0]
	var seat: String = World.data.lords[lead].city
	var keys: bool = w.s.cities[seat].realm == r and seat != capital(w, r) and w.s.cities[seat].siege <= 0.0 and w.rng.randf() < (0.6 if World.data.lords[lead].rank == "great" else 0.3)
	for id in gone: move(w, id, to)
	w.s.get_or_add("asks", {})["walked out"] = w.s.asks.get("walked out", 0) + gone.size()
	w.tell("%s %s left %s for %s. They'd asked twice." % [World.list(gone.map(func(id): return w.lord_name(id))), "has" if gone.size() == 1 else "have", w.realm_name(r), w.realm_name(to)], true)
	if keys: open_gates(w, seat, to)


static func capital(w: World, r: String) -> String:
	if World.data.realms.has(r) and w.s.cities[World.data.realms[r].capital].realm == r:
		return World.data.realms[r].capital
	var held := Purse.cities(w, r)
	return held[0] if not held.is_empty() else ""


static func move(w: World, id: String, to: String) -> void:
	w.s.lords[id].realm = to
	w.s.lords[id].mood = 60.0
	var p: Dictionary = w.party(w.s.lords[id].party) if w.s.lords[id].party >= 0 else {}
	if not p.is_empty():
		p.realm = to
		p.path = []


## A city changes hands with nobody hurt. Its old king won't see it that way.
static func open_gates(w: World, city: String, to: String) -> void:
	var was: String = w.s.cities[city].realm
	w.s.cities[city].realm = to
	lost(w, was, to)
	w.s.get_or_add("asks", {})["gates"] = w.s.asks.get("gates", 0) + 1
	w.tell("The gates of %s were opened in the night, from the inside. It's %s's now." % [World.data.cities[city].name, w.realm_name(to)], true)
	for v in w.s.fiefs.duplicate():
		if World.data.villages[v].city == city and to != w.my_realm(): w.s.fiefs.erase(v)
	if w.s.reign.get("gov", {}).has(city) and to != "mine": Reign.recall(w, city)
	if not w.at_war(was, to) and was in w.s.realms.keys() + ["mine"]: w.s.wars[World.pair(was, to)] = w.s.day
	w.s.truce.erase(World.pair(was, to))


static func lost(w: World, was: String, by: String) -> void:
	if was == "mine" and not w.s.reign.is_empty() or w.s.realms.has(was): court(w, was).lost = w.s.day
	if by == "mine" and not w.s.reign.is_empty() or w.s.realms.has(by): court(w, by).won = w.s.day


# --- You, at somebody's court ---------------------------------------------------

## Why you can't speak today, or nothing.
static func bar(w: World, r: String) -> String:
	if w.s.at == "" or not w.s.cities.has(w.s.at) or w.s.cities[w.s.at].realm != r: return "You'd have to be in one of his cities"
	if w.hostile(r): return "They'd arrest you at the door"
	if w.s.day - court(w, r).word < MONTH: return "You've had your say this month"
	if w.s.renown < 20 and w.s.serve != r: return "Nobody there knows your name yet. 20 renown would do"
	return ""


static func voice(w: World, r: String) -> float:
	return 7.0 + w.best("talk") * 2.0 + w.charm() * 1.5 + minf(w.s.renown / 40.0, 10.0) + (8.0 if w.s.serve == r else 0.0)


static func speak(w: World, r: String, k: String, side: int) -> void:
	var c := court(w, r)
	c.word = w.s.day
	c.push[k] = c.push.get(k, 0.0) + voice(w, r) * side
	for id in members(w, r, k): w.like_lord(id, 7 * side)
	if KINDS[k].foe != "":
		for id in members(w, r, KINDS[k].foe): w.like_lord(id, -4 * side)
	if side < 0:
		for id in members(w, r, k): w.s.lords[id].mood = maxf(0.0, w.s.lords[id].mood - 3.0)
		w.like_realm(r, 3)


## Where a lord would go if you talked him out of his master's service: to you, to the king you serve, or to the nearest who pays.
static func whither(w: World, id: String) -> String:
	var r: String = w.s.lords[id].realm
	if w.my_realm() != "" and w.my_realm() != r: return w.my_realm()
	return Purse.better(w, r)


static func tempt_odds(w: World, id: String) -> int:
	var to := whither(w, id)
	if to == "": return 0
	if to == "mine": return Reign.turn_odds(w, id)
	var l: Dictionary = w.s.lords[id]
	return clampi(int((50.0 - l.mood) * 1.3 + l.rel * 0.5 + w.best("talk") * 2 + w.charm() * 2 - 8 - (12 if World.data.lords[id].rank == "great" else 0)), 0, 90)


## Talk him into leaving. He brings his men, and sometimes a city.
static func tempt(w: World, id: String) -> bool:
	var to := whither(w, id)
	var was: String = w.s.lords[id].realm
	var keys: String = World.data.lords[id].city
	if to == "mine":
		if not Reign.turn(w, id): return false
		w.s.lords[id].mood = 62.0
	else:
		if w.rng.randf() * 100.0 >= tempt_odds(w, id):
			w.like_lord(id, -8)
			w.like_realm(was, -8)
			return false
		move(w, id, to)
		w.like_lord(id, 10)
		w.like_realm(was, -18)
		w.like_realm(to, 10)
		w.add_renown(6)
		w.tell("%s has left %s for %s. Somebody had been talking to him." % [w.lord_name(id), w.realm_name(was), w.realm_name(to)], true)
	w.deed("lies", 1)
	if w.s.cities[keys].realm == was and keys != capital(w, was) and w.rng.randf() < (0.5 if World.data.lords[id].rank == "great" else 0.2):
		open_gates(w, keys, to)
	return true
