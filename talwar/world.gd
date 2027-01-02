class_name World
extends RefCounted
## The whole campaign: places, people, trade, wars and the player's warband. No pictures in here, so tests can run years of it.
## Everything that changes lives in the dictionary s, which is also the save file.

const START := 0.0                       ## 1 March 1658
const PACE := 27.0                       ## map pixels a warband covers in a day, about 50 km
const KM := 1.87                         ## kilometres in a map pixel
const TIER_SKILL := [0.12, 0.34, 0.58, 0.82]
const LANDS := ["sea", "plains", "desert", "hills", "forest", "delta", "coast", "mountain"]
const DEEDS := ["battle", "honour", "learning", "trade", "justice", "peace", "fame", "cruelty", "lies"]
const DHARMIC := ["H", "J", "B", "S"]
const FAITHS := {H = "Hindu", M = "Muslim", X = "Christian", S = "Sikh", J = "Jain", B = "Buddhist"}
const TROUBLE := {
	bandits = "Bandits in the ravine take a tenth of everything.", tiger = "A tiger's taken nine people since the new moon.", tax = "The tax collector's come for the third time this year.",
	debt = "The moneylender owns the seed grain now.", feud = "Two families have stopped speaking, and started sharpening.", drought = "The wells are down to mud.",
	flood = "The river took the stores.", sick = "There's a fever, and no physician.", pirates = "Raiders come up on the tide and take people away.",
}
const MONTHS := [["March", 31], ["April", 30], ["May", 31], ["June", 30], ["July", 31], ["August", 31], ["September", 30], ["October", 31], ["November", 30], ["December", 31], ["January", 31], ["February", 28]]

static var data := {}                    ## read once: table name -> id -> row

var s := {}
var rng := RandomNumberGenerator.new()
var news: Array[Dictionary] = []         ## things to show the player: {kind, ...}


# --- Reading the data files ------------------------------------------------

static func table(name: String, cols: Array) -> Dictionary:
	var out := {}
	var f := FileAccess.open("res://data/%s.txt" % name, FileAccess.READ)
	while f and not f.eof_reached():
		var line := f.get_line()
		if line.strip_edges() == "" or line.begins_with("#"):
			continue
		var p := line.split("|")
		var row := {}
		for i in cols.size():
			row[cols[i]] = p[i].strip_edges() if i < p.size() else ""
		out[row.id] = row
	return out


static func bag(t: String) -> Dictionary:
	var out := {}
	for part in t.split(",", false):
		var w := part.strip_edges().split(" ")
		out[w[0]] = int(w[1]) if w.size() > 1 else 1
	return out


static func load_data() -> void:
	if not data.is_empty():
		return
	Crowns.load_data()
	data.goods = table("goods", ["id", "name", "price", "food"])
	data.realms = table("realms", ["id", "name", "colour", "power", "aggr", "culture", "capital", "wars", "text"])
	data.cities = table("cities", ["id", "name", "x", "y", "realm", "land", "people", "makes", "wants", "pic", "text"])
	data.villages = table("villages", ["id", "name", "city", "bearing", "far", "samaj", "head", "makes", "trouble", "text"])
	data.samaj = table("samaj", ["id", "name", "start", "colour", "good", "bad", "text"])
	data.troops = table("troops", ["id", "samaj", "t0", "t1", "t2", "t3"])
	data.lords = table("lords", ["id", "name", "realm", "rank", "city", "age", "samaj", "faith", "pic", "men", "temper", "wants", "text"])
	data.kin = table("kin", ["id", "name", "sex", "age", "house", "tie", "pic", "samaj", "faith", "likes", "hates", "want", "fear", "secret", "text"])
	data.comps = table("companions", ["id", "name", "sex", "age", "samaj", "faith", "pic", "city", "job", "fight", "skills", "want", "likes", "hates", "clash", "price", "text"])
	for c: Dictionary in data.cities.values():
		c.at = Vector2(float(c.x), float(c.y))
		c.makes = bag(c.makes)
		c.wants = bag(c.wants)
	Terrain.read()
	Terrain.mark_isle(data.cities.colombo.at)
	for v: Dictionary in data.villages.values():
		var way := Vector2.UP.rotated(deg_to_rad(float(v.bearing)))
		var from: Vector2 = data.cities[v.city].at
		v.at = from
		for turn in 24:       # step round until it's on dry land and clear of its neighbours
			var p := from + way.rotated(turn * 0.27 * (1 if turn % 2 else -1)) * maxf(float(v.far) * 30.0, 15.0)
			var clear: bool = land_code(p) != 0
			for o: Dictionary in data.villages.values():
				if o != v and o.has("at") and (o.at as Vector2).distance_to(p) < 9.0:
					clear = false
			if clear:
				v.at = p
				break
	for k: Dictionary in data.comps.values():
		k.skills = bag(k.skills)
	data.events = _read_events()
	data.voices = {}
	for row in FileAccess.get_file_as_string("res://data/voices.txt").split("\n", false):
		var c := row.split("|")
		if c.size() == 3 and not row.begins_with("#"):
			data.voices[c[0] + "/" + c[1]] = c[2]
	data.talks = _read_talks()
	data.petitions = _read_events("petitions")
	data.tales = {}      # "village/1", "village/2a", "village/2b", "village/3"
	for e in _read_events("tales"):
		data.tales[e.id] = e
	data.rumours = {}
	for l in Story._lines("rumours"):
		data.rumours.get_or_add(l[0], []).append(l[1])
	Story.read()
	data.street = _by_kind("street")
	data.guns = _by_kind("guns")
	data.street_lands = {}      # land: {who: [lines]}
	for l in Story._lines("street_lands"):
		data.street_lands.get_or_add(l[0], {}).get_or_add(l[1], []).append(l[2])
	data.fortunes = {}
	for l in Story._lines("fortunes"):
		data.fortunes.get_or_add(l[0], []).append(l[1])
	data.clothes = {}      # garb: {who: [lines]}
	for l in Story._lines("clothes"):
		data.clothes.get_or_add(l[0], {}).get_or_add(l[1], []).append(l[2])
	data.siege_says = _by_kind("siege_says")
	data.promises = table("promises", ["id", "kind", "args", "days", "text", "after", "like", "does"])
	data.people = table("people", ["id", "traits", "past", "want", "fear", "secret", "family", "ends", "wed"])
	for id in data.people:
		if data.comps.has(id):
			data.comps[id].secret = data.people[id].secret
			data.comps[id].fear = data.people[id].fear


## Conversations: {who, moment, needs: [what, n], says, picks: [[tone, line, answer, changes]]}
static func _read_talks() -> Array:
	var out: Array = []
	var t := {}
	for row in FileAccess.get_file_as_string("res://data/talks.txt").split("\n"):
		row = row.strip_edges()
		if row.begins_with("@"):
			var w := row.substr(1).strip_edges().split(" ", false)
			t = {who = w[0], moment = w[1], needs = [], says = "", picks = []}
			if w.size() >= 5 and w[2] == "needs":
				t.needs = [w[3], float(w[4])]
			out.append(t)
		elif row.begins_with(":"):
			t.says += ("\n\n" if t.says != "" else "") + row.substr(1).strip_edges()
		elif row.begins_with(">"):
			var c := row.substr(1).split("|")
			var line := c[0].strip_edges()
			var tone := line.get_slice("]", 0).trim_prefix("[")
			t.picks.append([tone, line.substr(line.find("]") + 1).strip_edges(), c[1].strip_edges() if c.size() > 1 else "", c[2].strip_edges() if c.size() > 2 else ""])
	return out


## What somebody says in passing, or nothing.
func voice(id: String, when: String) -> String:
	return data.voices.get(id + "/" + when, "")


func speak(id: String, when: String, gap := 2.0) -> void:
	var line := voice(id, when)
	if line == "" or s.day - s.get("spoke", -9.0) < gap:
		return
	s.spoke = s.day
	news.append({kind = "news", text = "%s: \"%s\"" % [data.comps[id].name.split(" ")[0], line], big = false})


## The words for a first night in camp, if there are any.
func camp_talk(id: String) -> Dictionary:
	for t in data.talks:
		if t.who == id and t.moment == "camp" and not id + "/camp" in s.get_or_add("talked", []):
			return t
	return {}


## The next conversation somebody has ready for you.
func next_talk(id: String) -> Dictionary:
	var had: Array = s.get_or_add("talked", [])
	for t in data.talks:
		if t.who != id or (id + "/" + t.moment) in had or not _time_for(t.moment, id):
			continue
		if not t.needs.is_empty():
			var st: Dictionary = s.kin[id] if s.kin.has(id) else s.comps[id]
			if float(st.get(t.needs[0], 0.0)) < t.needs[1]:
				continue
		return t
	return {}


## Is this the right time for that conversation?
func _time_for(moment: String, id: String) -> bool:
	if s.kin.has(id):
		var is_: String = s.kin[id].state
		match moment:
			"stranger": return true
			"court1", "court2", "family", "answer", "love1", "love2", "love3": return is_ in ["", "promised"] and may_court(id)
			"married": return is_ == "wed"
			"lover": return is_ not in ["", "promised", "wed"]
			"camp": return false
		return true
	var st: Dictionary = s.comps[id]
	var here: bool = st.state == "with"
	var days: float = s.day - st.get("since", s.day)
	var tie: String = st.get("bond", "")
	match moment:
		"stranger": return not here
		"road1": return here
		"road2": return here and days > 8
		"trouble": return here and days > 16
		"secret": return here
		"quarrel": return here and (days > 45 or s.comps[data.comps[id].clash].state == "with" and days > 5)
		"parting": return here and days > 150 and tie == "" and st.like < 35
		"love1", "love2", "love3": return here and tie == "" and may_court(id)
		"camp": return false       # only once you share a tent
	return true


# --- Sieges ----------------------------------------------------------------------

const EDGE := {tree = 2.05, ram = 1.8, guns = 1.35, mine = 1.05, friend = 1.0}   ## what the wall's worth to them

func best_way() -> String:
	for n in ["friend", "mine", "guns", "ram"]:
		if n in s.camp_at.get("ready", []):
			return n
	return "tree"


## How good the men on the wall are. Hunger takes the edge off.
func wall_quality() -> float:
	return 1.6 - clampf((s.camp_at.get("days", 0) - 8) * 0.025, 0.0, 0.55)


func storm_power(id: String, how: String) -> float:
	return s.cities[id].garrison * 0.8 * wall_quality() * EDGE[how]


func work_days(n: String) -> int:
	var d: int = {ram = 3, guns = 6, mine = 14, friend = 4}[n]
	if n == "mine":
		d -= best("learn") / 2
	elif n == "guns":
		if with_me().any(func(k): return k in ["manucci", "english"]):
			d -= 2
		d = maxi(1, d - int(s.cannon))      # your own are already here
	return d


func work_cost(n: String) -> int:
	return {ram = 40, guns = maxi(0, 600 - 200 * int(s.cannon)), mine = 150, friend = 260}[n]


func would_yield(id: String) -> bool:
	var push: float = power() / maxf(storm_power(id, best_way()), 1.0) * 0.5 + s.camp_at.days * 0.022 + best("talk") * 0.02 + charm() * 0.025 + s.renown / 900.0
	return push > 1.15


## A day outside the walls. Returns what happened: "", "relief", "yield", "cheat" or the work that's finished.
func siege_day(id: String) -> String:
	var k: Dictionary = s.camp_at
	var st: Dictionary = s.cities[id]
	step(1.0)
	k.days += 1
	st.siege = maxf(st.siege, 2.0)
	if k.days > 10:
		st.garrison = maxi(15, st.garrison - ceili(st.garrison * (0.012 if k.days < 20 else 0.028)))
	if k.work != "":
		k.left -= 1
		if k.left <= 0:
			var n: String = k.work
			k.work = ""
			if n == "friend" and rng.randf() > 0.55 + best("talk") * 0.05:
				return "cheat"
			k.ready.append(n)
			return n
	if k.days > 26 and rng.randf() < 0.10:
		return "yield"
	if k.days > 5 and rng.randf() < 0.035:
		return "relief"
	return ""


# --- Promises to your companions ----------------------------------------------

## Something you've said you'll do for one of your people.
func promise(what: String, who: String) -> Dictionary:
	var d: Dictionary = data.promises[what]
	var a: Array = d.args.split(" ", false)
	var q := {kind = d.kind, promise = what, who = who, until = s.day + float(d.days), pos = s.pos, text = d.text}
	match d.kind:
		"pay":
			q.n = int(a[0])
			q.text += " (%d rupees, at the next village or city)" % q.n
		"goods":
			q.good = a[0]
			q.n = int(a[1])
			q.text += " (%d of %s, brought to a village or city)" % [q.n, data.goods[q.good].name.to_lower()]
		"city": q.text += " (in any city)"
		"village": q.text += " (at any village)"
		"fight":
			var at: Vector2 = s.pos
			for i in 24:
				at = s.pos + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(24, 50)
				if land_code(at) != 0:
					break
			var gang := new_party("bandits", at, int(a[0]), float(a[1]))
			gang.home = at
			gang.name = "The men you're after"
			q.gang = gang.id
	s.quests.append(q)
	return q


## The work's done. You've a year to go and say so.
func finished(q: Dictionary) -> void:
	q.done = true
	q.until = s.day + 365.0
	tell("That's done: %s. You've a year to tell him, and his steward will do if he's away." % q.text, true)


## Is this promise kept, now that we're at this place?
func promise_met(q: Dictionary, place: String) -> bool:
	match q.kind:
		"pay": return s.money >= q.n
		"goods": return s.goods.get(q.good, 0) >= q.n
		"city": return data.cities.has(place)
		"village": return data.villages.has(place)
	return false


func promise_kept(q: Dictionary) -> String:
	var d: Dictionary = data.promises[q.promise]
	s.quests.erase(q)
	if q.kind == "pay":
		s.money -= q.n
	elif q.kind == "goods":
		effects("goods %s -%d" % [q.good, q.n])
	effects(d.does)
	if s.kin.has(q.who):
		s.kin[q.who].love = clampf(s.kin[q.who].love + warmth(float(d.like)), -50, 100)
		add_xp(20)
		return d.after
	var st: Dictionary = s.comps[q.who]
	st.like = clampf(st.like + warmth(float(d.like)), -100, 100)
	if may_court(q.who) and float(d.like) > 0:
		st.love = minf(100, st.love + warmth(float(d.like)))
	add_xp(20)
	return d.after


## Lines sorted by who says them, or when.
static func _by_kind(from: String) -> Dictionary:
	var out := {}
	for l in Story._lines(from):
		out.get_or_add(l[0], []).append(l[1])
	return out


func siege_line(moment: String) -> String:
	var pool: Array = data.siege_says.get(moment, [""])
	return pool[rng.randi() % pool.size()]


static func _read_events(from := "events") -> Array:
	var out: Array = []
	var f := FileAccess.open("res://data/%s.txt" % from, FileAccess.READ)
	var e := {}
	while f and not f.eof_reached():
		var line := f.get_line().strip_edges()
		if line.begins_with("@"):
			var w := line.substr(1).strip_edges().split(" ")
			e = {id = w[0], lands = w[1].split(","), text = "", options = []}
			out.append(e)
		elif line.begins_with(":"):
			e.text = line.substr(1).strip_edges()
		elif line.begins_with(">"):
			var p := _bars(line.substr(1))
			e.options.append({text = p[0].strip_edges(), after = p[1].strip_edges(), does = p[2].strip_edges()})
	return out


## Splits at the bars, except the ones inside [square brackets].
static func _bars(line: String) -> Array:
	var out: Array = [""]
	var deep := 0
	for ch in line:
		deep += int(ch == "[") - int(ch == "]")
		if ch == "|" and deep == 0:
			out.append("")
		else:
			out[-1] += ch
	return out


## The kind of land, or 0 where nobody can stand: the sea, and the snows.
static func land_code(p: Vector2) -> int:
	return Terrain.kind(p) if Terrain.open(p) else 0


static func land_at(p: Vector2) -> String:
	var best := ""
	var near := 46.0
	for c: Dictionary in data.cities.values():
		var d: float = (c.at as Vector2).distance_to(p)
		if d < near:
			near = d
			best = c.land
	if best != "":
		return best
	var k := land_code(p)
	return LANDS[k] if k > 0 else "coast"


## The quickest way over land from a to b, as a list of points. Straight on, if there's no way at all.
static func route(a: Vector2, b: Vector2) -> Array:
	var way := Terrain.route(a, b)
	return way if not way.is_empty() else [b]


## Is there water between them?
static func apart(a: Vector2, b: Vector2) -> bool:
	return Terrain.isle(a) != Terrain.isle(b)


# --- A new game ------------------------------------------------------------

## Everybody and everywhere that this save hasn't got yet: all of them in a new game, and the new ones in an old save.
func _places() -> void:
	var old: Array = s.cities.keys()
	for id in data.realms:
		if s.realms.has(id):
			continue
		s.realms[id] = {rel = 0, alive = true, target = "", think = rng.randf_range(4, 20)}
		for o in data.realms[id].wars.split(",", false):
			if not s.realms.has(o) or s.realms[o].alive:
				s.wars[pair(id, o)] = START if old.is_empty() else s.day
	for id in data.cities:
		var c: Dictionary = data.cities[id]
		if not s.cities.has(id):
			var whose: String = c.realm
			if not s.realms[whose].alive:      # its old masters are gone, so it went to somebody near by
				var d := INF
				for o in old:
					if s.cities[o].realm != "mine" and data.cities[o].at.distance_to(c.at) < d:
						d = data.cities[o].at.distance_to(c.at)
						whose = s.cities[o].realm
				if not s.realms[whose].alive:
					whose = "mine"
			var strong := int(60 + sqrt(float(c.people)) * 9)
			s.cities[id] = {realm = whose, garrison = strong, full = strong, mult = {}, rel = 0, siege = 0.0, hire = 6 + int(sqrt(float(c.people)) / 2.0), talk = -99.0}
		for g in data.goods:
			if not s.cities[id].mult.has(g):
				s.cities[id].mult[g] = base_mult(c, g) * rng.randf_range(0.88, 1.14)
	for id in data.villages:
		if not s.villages.has(id):
			s.villages[id] = {rel = 0, men = rng.randi_range(3, 8), burnt = -99.0, trouble = data.villages[id].trouble, quest = ""}
	for id in data.lords:
		if not s.lords.has(id):
			var l: Dictionary = data.lords[id]
			s.lords[id] = {rel = 0, realm = l.realm if s.realms[l.realm].alive else s.cities[l.city].realm, men = int(l.men), held = "", met = false, party = -1, wait = rng.randf_range(0, 12), visit = -99.0}
	for id in data.kin:
		if not s.kin.has(id):
			s.kin[id] = {love = 0, met = false, state = "", visit = -99.0, secret = false}
	for id in data.comps:
		if not s.comps.has(id):
			s.comps[id] = {state = "", like = 30, love = 0, hurt = 0.0, met = false, talk = -99.0, secret = false, city = data.comps[id].city}



func begin(hero: Dictionary, sd := 0) -> void:
	load_data()
	_met.clear()
	rng.seed = sd if sd else randi()
	s = {
		day = START, me = hero, money = 400, animals = 1, renown = 5, morale = 60.0, xp = 0, level = 1, points = 0,
		skill = {sword = 1, command = 1, trade = 1, talk = 1, scout = 1, charm = 1}, hp = 100.0,
		goods = {grain = 2}, gear = start_gear(hero), bag = [], paid = {}, troops = [], comps = {}, kin = {}, lords = {}, realms = {}, cities = {}, villages = {}, parties = [], wars = {},
		samaj = {}, deeds = {}, serve = "", rank = 0, fiefs = [], quests = [], log = [], next_party = 1, next_event = 4.0, truce = {}, own = "", emperor = false, camp_at = {}, reign = {}, wild = hero.get("wild", 1), seen = {}, heard = {}, home = "",
	}
	for d in DEEDS:
		s.deeds[d] = 0
	for id in data.samaj:
		s.samaj[id] = int(data.samaj[id].start)
	s.samaj[hero.samaj] += 15
	_places()
	var home: Dictionary = data.cities[hero.home]
	s.pos = home.at + Vector2(0, 12)
	s.path = []
	s.at = hero.home
	s.line = {}
	s.powder = 0
	s.cannon = 0
	s.quarters = {}
	add_men(data.realms[home.realm].culture, 0, 6)
	if hero.has("story"):
		Story.live(self)
		s.hp = full_hp()
	elif hero.past == "soldier":
		s.skill.sword += 2
		add_men(data.realms[home.realm].culture, 1, 4)
	elif hero.past == "trader":
		s.skill.trade += 2
		s.money += 350
		s.animals += 2
	elif hero.past == "scholar":
		s.skill.talk += 2
		s.deeds.learning += 5
		s.money += 100
	elif hero.past == "noble":
		s.skill.command += 1
		s.skill.charm += 2
		s.renown += 25
		s.money -= 200
	Estate.catch_up(self)
	Abroad.catch_up(self)
	for i in 14:      # the roads and the sea are busy already
		Abroad.stranger(self, Abroad.PLACES.keys()[i % 7], i % 3 > 0)
	for p in s.parties:
		p.wait = 0.0
		p.path = p.path.slice(rng.randi() % maxi(1, p.path.size()))
		if not p.path.is_empty(): p.pos = p.path[0]
	for i in 6:
		Abroad.coaster(self)
		Abroad.pirates(self)
	for i in 16:
		spawn_bandits()
	for i in 20:
		spawn_caravan()
	for id in s.lords:
		if data.lords[id].rank != "zamindar" and rng.randf() < 0.45:
			ride_out(id)
	Intel.day(self)
	Intel.hear(self, home.realm, home.at)
	tell("You ride out of %s with a sword, a few men and somebody else's horse. %s" % [home.name, "The old Emperor's ill, and his four sons are at war." if home.realm in ["dara", "aurangzeb", "shuja", "murad"] else "Far away in Agra the Emperor's ill, and his four sons are at war."])


static func base_mult(c: Dictionary, g: String) -> float:
	if c.makes.has(g):
		return 0.62
	return 1.5 if c.wants.has(g) else 1.0


func tell(text: String, big := false) -> void:
	s.log.push_front([s.day, text])
	if s.log.size() > 80:
		s.log.pop_back()
	news.append({kind = "news", text = text, big = big})


static func pair(a: String, b: String) -> String:
	return a + "+" + b if a < b else b + "+" + a


func at_war(a: String, b: String) -> bool:
	return a != b and s.wars.has(pair(a, b))


func my_realm() -> String:
	return s.own if s.own != "" else s.serve


func hostile(realm: String) -> bool:
	return my_realm() != "" and at_war(my_realm(), realm) or s.realms.get(realm, {rel = 0}).rel <= -60


static func date(day: float) -> String:
	var d := int(day)
	var year := 1658
	var i := 0
	while d >= MONTHS[i][1]:
		d -= MONTHS[i][1]
		i += 1
		if i == 10:
			year += 1
		if i == 12:
			i = 0
	return "%d %s %d" % [d + 1, MONTHS[i][0], year]


func realm_name(id: String) -> String:
	if id == "mine":
		return s.own_name
	return data.realms[id].name if data.realms.has(id) else "nobody"


func realm_colour(id: String) -> Color:
	return Color("d23b2e") if id in ["mine", ""] else Color(data.realms[id].colour)


func realm_culture(id: String) -> String:
	return data.realms[id].culture if data.realms.has(id) else "hindustani"


func ruler_of(realm: String) -> String:
	for id in data.lords:
		if data.lords[id].realm == realm and data.lords[id].rank == "ruler":
			return id
	return ""


func lord_name(id: String) -> String:
	return data.lords[id].name


# --- The warband -----------------------------------------------------------

## tier: 0 raw, 1 trained, 2 good, 3 the best, in whatever shape this people's plain foot or horse take.
func add_men(culture: String, tier: int, n: int) -> void:
	add_unit(Army.was(culture, tier), n)


func add_unit(u: String, n: int, xp := 0.0, hurt := 0) -> void:
	for t in s.troops:
		if t.u == u:
			t.n += n
			t.xp += xp
			t.hurt += hurt
			return
	s.troops.append({u = u, c = Army.units[u].c, t = Army.units[u].rank, n = n, hurt = hurt, xp = xp})
	s.troops.sort_custom(func(x, y): return x.t > y.t if x.t != y.t else x.u < y.u)


func men() -> int:
	var n := 0
	for t in s.troops:
		n += t.n
	return n


func fit_men() -> int:
	var n := 0
	for t in s.troops:
		n += t.n - t.hurt
	return n


func lose_men(n: int) -> void:
	for i in n:
		var pool: Array = s.troops.filter(func(t): return t.n > 0)
		if pool.is_empty():
			return
		var t: Dictionary = pool[-1 - rng.randi() % mini(pool.size(), 2)]
		t.n -= 1
		t.hurt = mini(t.hurt, t.n)
	tidy()


func tidy() -> void:
	s.troops = s.troops.filter(func(t): return t.n > 0)


func max_men() -> int:
	return 20 + s.skill.command * 8 + s.skill.charm * 2 + int(s.renown / 8.0) + (30 if s.own != "" else 0) + (15 if s.rank >= 2 else 0)


func troop_name(t: Dictionary) -> String:
	return Army.units[t.u].name


func with_me() -> Array:
	return s.comps.keys().filter(func(id): return s.comps[id].state == "with")


## Charisma: people warm to you faster, and are slower to walk out.
func warmth(n: float) -> float:
	var c: float = (s.skill.charm if in_armour() else charm()) - 1
	return n * (1.0 + c * 0.07) if n > 0.0 else n * (1.0 - c * 0.03)


func full_hp() -> float:
	return 100.0 + s.get("body", 0.0) + (Gear.find("jewel", gear().jewel).get("health", 0.0) if gear().get("jewel", "") != "" else 0.0)


## The best the company has at something: you or a companion.
func best(skill: String) -> int:
	var n: int = {trade = s.skill.trade, talk = s.skill.talk, scout = s.skill.scout}.get(skill, 0)
	for id in with_me():
		n = maxi(n, data.comps[id].skills.get(skill, 0))
	for id in s.kin:
		if s.kin[id].state in ["wed", "lover"] and s.kin[id].get("rides", false) and data.kin[id].likes == skill:
			n = maxi(n, 5)
	return n


func good(id: String) -> bool: return s.samaj[id] >= 60
func bitter(id: String) -> bool: return s.samaj[id] <= 30


func stand(id: String, n: float) -> void:
	s.samaj[id] = clampf(s.samaj[id] + n, 0, 100)


func cost_of(u: String) -> int:
	var c := Army.cost(u)
	var who: String = data.troops[Army.units[u].c].samaj
	if who in ["rajputs", "afghans"]:
		c *= 0.75 if good(who) else (1.25 if bitter(who) else 1.0)
	return roundi(c)


## What it costs to fit a man out as the next thing up.
func upgrade_cost(to: String) -> int:
	return maxi(4, roundi(Army.cost(to) * 0.45 * (0.75 if good("artisans") else (1.25 if bitter("artisans") else 1.0))))


func can_upgrade(t: Dictionary) -> int:
	return 0 if Army.next[t.u].is_empty() else mini(int(t.xp / Army.DRILL[t.t]), t.n - t.hurt)


## Promotes as many as are ready and paid for, up to n. Returns how many.
func upgrade(t: Dictionary, to: String, n := 1) -> int:
	if not to in Army.next[t.u]:
		return 0
	n = mini(mini(n, can_upgrade(t)), s.money / upgrade_cost(to))
	if n < 1:
		return 0
	s.money -= n * upgrade_cost(to)
	t.n -= n
	t.xp = maxf(0.0, t.xp - n * Army.DRILL[t.t])
	add_unit(to, n)
	tidy()
	return n


# --- Where they stand, powder, and men left behind ---

func line_for(u: String) -> Dictionary:
	return s.line.get(u, {place = Army.USUAL[Army.units[u].arm], stay = 0})


func set_line(u: String, place: String, stay: int) -> void:
	s.line[u] = {place = place, stay = maxi(0, stay)}


func gunners() -> int:
	var n := 0
	for t in s.troops:
		if Army.units[t.u].arm == "gun" or Army.carries_gun(t.u):
			n += t.n - t.hurt
	return n


## Barrels for one battle: a barrel does for eight men, and a cannon eats one by itself.
func powder_need() -> int:
	return ceili(gunners() / 8.0) + int(s.cannon) + int(hero_gun())


## The monsoon runs from the middle of June to the end of September. The rest of the year it's luck.
func raining() -> bool:
	var d := fmod(s.day, 365.0)
	var land := land_at(s.pos)
	var odds := 0.42 if d > 105 and d < 205 else 0.05
	odds *= {desert = 0.2, delta = 1.3, coast = 1.3, forest = 1.15}.get(land, 1.0)
	return (absi(hash(int(s.day) * 31 + int(s.pos.x / 60.0))) % 1000) / 1000.0 < odds


## How many cannon each side brings: [yours, theirs]
func cannon_for(f: Dictionary) -> Array:
	var mine := mini(int(s.cannon), int(s.powder)) if f.why in ["party", "relief"] else 0
	var his := 0
	if f.why == "party":
		var p := party(f.party)
		if p.kind == "lord" and p.realm != "" and p.men >= 45 and realm_culture(p.realm) in ["turk", "deccani", "firangi", "hindustani"]:
			his = clampi(int(p.men / 65), 1, 3)
	elif f.why == "relief" and f.men >= 80:
		his = 1
	f.their_cannon = his
	return [mine, his]


func hero_gun() -> bool:
	var g := gear()
	return Gear.find("weapon", g.get("weapon", "talwar")).has("gun") or Gear.find("side", g.get("side", "")).has("gun")


## What's left for the guns after a fight.
func burn_powder(cannon_used := true) -> int:
	var used := mini(s.powder, powder_need() - (0 if cannon_used else int(s.cannon)))
	s.powder -= used
	return used


## Leaves men on the walls of your own city. They draw half pay, and the walls are that much stronger.
func quarter(city: String, u: String, n: int) -> void:
	for t in s.troops:
		if t.u == u:
			n = mini(n, t.n)
			var xp: float = t.xp * n / maxf(1.0, t.n)
			t.n -= n
			t.xp -= xp
			t.hurt = mini(t.hurt, t.n)
			var q: Dictionary = s.quarters.get_or_add(city, {})
			q[u] = q.get(u, 0) + n
			s.cities[city].garrison += n
			s.cities[city].full += n
	tidy()


func fetch(city: String, u: String, n: int) -> void:
	var q: Dictionary = s.quarters.get(city, {})
	n = mini(mini(n, q.get(u, 0)), max_men() - men())
	if n < 1:
		return
	q[u] -= n
	if q[u] <= 0:
		q.erase(u)
	if q.is_empty():
		s.quarters.erase(city)
	s.cities[city].garrison = maxi(10, s.cities[city].garrison - n)
	s.cities[city].full = maxi(20, s.cities[city].full - n)
	add_unit(u, n)


func quartered(city: String) -> int:
	var n := 0
	for u in s.quarters.get(city, {}):
		n += s.quarters[city][u]
	return n


func wages() -> int:
	var w := 0
	var pay := 0.0
	for t in s.troops:
		pay += t.n * Army.wage(t.u)
	for c in s.quarters:
		for u in s.quarters[c]:
			pay += s.quarters[c][u] * Army.wage(u) * 0.5
	w += roundi(pay)
	for id in with_me():
		w += 4 + int(data.comps[id].price) / 60
	return int(w * (1.0 + s.get("wage", 0.0) / 100.0))


func power() -> float:
	var p: float = 3.0 + s.skill.sword * 0.6
	for t in s.troops:
		p += (t.n - t.hurt) * Army.power(t.u)
	for id in with_me():
		if s.comps[id].hurt <= 0.0:
			p += float(data.comps[id].fight) / 24.0
	return p * (0.8 + s.morale / 300.0) * (1.0 + awe())


func party_power(p: Dictionary) -> float:
	return p.men * p.q


func load_max() -> int:
	var n: float = 3 + s.animals * 2 + men() / 12.0
	return int(n * (1.5 if good("banjaras") else (0.75 if bitter("banjaras") else 1.0))) + Abroad.hold(self)


func load_now() -> int:
	var n := 0
	for g in s.goods:
		n += s.goods[g]
	return n


func food_days() -> float:
	var stock: float = s.get("larder", 0.0)
	for g in s.goods:
		stock += s.goods[g] * int(data.goods[g].food)
	return stock / maxf(1.0, eats())


func eats() -> float:
	return (men() + with_me().size() + 1) * 0.12 * (0.75 if good("herders") else (1.25 if bitter("herders") else 1.0))


## Pixels a day on easy ground. What the land does to it is pace_at().
func speed() -> float:
	if Abroad.afloat(self):
		return Abroad.my_pace(self)
	var v: float = PACE * (1.0 + best("scout") * 0.025) * (1.0 - minf(men(), 120) * 0.0016)
	if load_now() > load_max():
		v *= 0.55
	if good("marathas"): v *= 1.05
	elif bitter("marathas"): v *= 0.95
	if s.cannon > 0:
		v *= 0.86 - 0.05 * s.cannon
	return v


# --- Time ------------------------------------------------------------------

## Moves the whole world on. Returns the id of a party that has met the player, or -1.
func step(days: float) -> int:
	var before := int(s.day)
	s.day += days
	_move_me(days)
	var met := _move_parties(days)
	if int(s.day) != before:
		_new_day()
	return met


## How fast this company goes here, as a part of its speed.
func ease_at(p: Vector2) -> float:
	if Abroad.afloat(self):
		return 1.0
	var v := Terrain.going(p, s.day)
	match LANDS[Terrain.kind(p)]:
		"forest": v *= 1.25 if good("forest") else (0.85 if bitter("forest") else 1.0)
		"hills", "mountain", "delta": v *= 1.12 if good("hills") else (0.88 if bitter("hills") else 1.0)
	return maxf(v, 0.12) * (0.65 if s.get("forage", false) else 1.0)


func _move_me(days: float) -> void:
	var left := days                     # in days, because every mile costs something different
	while left > 0.0001 and not s.path.is_empty():
		var to: Vector2 = s.path[0]
		var d: float = s.pos.distance_to(to)
		var v := speed() * ease_at(s.pos)
		var go_ := minf(minf(d, 5.0), v * left)
		left -= go_ / v
		if d - go_ < 0.01:
			s.pos = to
			s.path.remove_at(0)
			if s.path.is_empty() and s.get("goal", "") != "":
				s.at = s.goal
				s.goal = ""
				if Abroad.afloat(self):
					Abroad.land(self, s.at)
				news.append({kind = "arrive", at = s.at})
		else:
			s.pos = s.pos.move_toward(to, go_)


## Days on the road, for you, by the quickest way.
func days_to(to: Vector2, from := Vector2.INF) -> float:
	var a: Vector2 = from if from.is_finite() else s.pos
	if Abroad.afloat(self) and not from.is_finite():
		var on := Terrain.route(a, to, true)
		return Terrain.days(a, on, speed(), true) * Terrain.TOP / 100.0 if not on.is_empty() else INF
	var way := Terrain.route(a, to)
	return Terrain.days(a, way, speed() * (0.65 if s.get("forage", false) else 1.0)) if not way.is_empty() else INF


func go(to: Vector2, place := "") -> void:
	if Abroad.afloat(self):
		var why := Abroad.steer(self, to, place)
		if why != "":
			tell(why)
		return
	if place == "" and Terrain.salt(to):
		tell("That's the sea. Ask at the harbour in %s for a ship." % data.cities[Abroad.near_port(self)].name)
		return
	if place == "" and land_code(to) == 0:
		return
	var way := Terrain.route(s.pos, to)
	if way.is_empty():
		tell("There's no way there from here over land. Ships leave from the harbours, and the nearest is %s." % data.cities[Abroad.near_port(self)].name)
		return
	s.path = way
	s.goal = place
	s.at = ""


func new_party(kind: String, at: Vector2, n: int, q: float) -> Dictionary:
	var p := {id = s.next_party, kind = kind, pos = at, path = [], men = n, q = q, wait = 0.0, realm = "", lord = "", goal = "", good = "", v = 1.0}
	p.name = {bandits = "Bandits", caravan = "Caravan"}.get(kind, "Riders")
	s.next_party += 1
	s.parties.append(p)
	return p


var _met := {}      ## parties looked up before, by number. They only ever leave the map dead

func party(id: int) -> Dictionary:
	var was: Dictionary = _met.get(id, {})
	if not was.is_empty() and was.men > 0:
		return was
	for p in s.parties:
		if p.id == id:
			_met[id] = p
			return p
	return {}


func spawn_bandits() -> void:
	var v: Dictionary = data.villages.values()[rng.randi() % data.villages.size()]
	var at: Vector2 = v.at + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(15, 45)
	if land_code(at) == 0:
		return
	var grow: float = 1.0 + minf(s.day / 200.0, 1.2)
	var p := new_party("bandits", at, int(rng.randi_range(5, 15) * grow), rng.randf_range(0.9, 1.35))
	p.home = v.at
	p.name = {desert = "Desert raiders", hills = "Ravine dacoits", forest = "Forest robbers", delta = "River pirates", coast = "Beach raiders", mountain = "Pass robbers"}.get(land_at(at), "Highwaymen")


func spawn_caravan() -> void:
	var ids: Array = data.cities.keys()
	var from: String = ids[rng.randi() % ids.size()]
	for i in 3:      # rich cities, and those with a good caravanserai, send more
		if s.cities[from].wealth + Estate.extra(s.cities[from], "draw") * 20.0 < rng.randf_range(10, 80):
			from = ids[rng.randi() % ids.size()]
	var best_to := ""
	var best_good := ""
	var top := 0.0
	for i in 6:
		var to: String = ids[rng.randi() % ids.size()]
		var gap: float = data.cities[from].at.distance_to(data.cities[to].at)
		if to == from or gap > 700.0 or apart(data.cities[from].at, data.cities[to].at) or at_war(s.cities[from].realm, s.cities[to].realm):
			continue
		for g in data.goods:
			var gain: float = (s.cities[to].mult[g] - s.cities[from].mult[g]) * sqrt(float(data.goods[g].price)) / (gap + 150.0)
			if gain > top:
				top = gain
				best_to = to
				best_good = g
	if best_to == "":
		return
	var p := new_party("caravan", data.cities[from].at, rng.randi_range(10, 26), 1.1)
	p.realm = s.cities[from].realm
	p.goal = best_to
	p.good = best_good
	p.v = 0.72
	p.from = from
	p.name = "%s caravan for %s" % [data.goods[best_good].name, data.cities[best_to].name]
	p.path = route(p.pos, data.cities[best_to].at)
	p.legs = 0
	s.cities[from].mult[best_good] *= 1.04


func ride_out(id: String) -> void:
	var l: Dictionary = data.lords[id]
	var st: Dictionary = s.lords[id]
	if st.held != "" or st.party >= 0 or st.men < 8:
		return
	var city := seat(id)
	if city == "":
		return
	var p := new_party("lord", data.cities[city].at + Vector2(rng.randf_range(-9, 9), 9), st.men, {ruler = 2.2, great = 1.95, zamindar = 1.5}[l.rank])
	p.lord = id
	p.realm = st.realm
	p.name = l.name
	p.v = 0.86
	st.party = p.id


## Where a lord lives: his own city, or any that his realm still holds.
func seat(id: String) -> String:
	var home: String = data.lords[id].city
	if s.cities[home].realm == s.lords[id].realm:
		return home
	for c in s.cities:
		if s.cities[c].realm == s.lords[id].realm:
			return c
	return ""


func _move_parties(days: float) -> int:
	var met := -1
	for p in s.parties.duplicate():
		if p.men <= 0:
			continue
		var sea: bool = p.get("sea", false)
		var pace: float = PACE * p.v * days * (Abroad.PACE * Abroad.wind(s.day) if sea else maxf(Terrain.going(p.pos, s.day), 0.12))
		if p.kind == "bandits" and not sea and Terrain.kind(p.pos) in [3, 4, 5, 7]:      # it's their own rough country
			pace *= 1.25
		var me_near: float = p.pos.distance_to(s.pos) if sea == Abroad.afloat(self) else INF
		# Chasing or running from the player.
		var chase := false
		if s.at == "" and p.wait <= 0.0 and me_near < 62.0 and (p.kind == "bandits" or p.kind == "lord" and hostile(p.realm)):
			var mine := power()
			var his := party_power(p)
			if his > mine * 0.9:
				var to: Vector2 = p.pos.move_toward(s.pos, pace * (0.92 if p.kind == "bandits" else 0.9))
				if Terrain.salt(to) if sea else land_code(to) != 0:
					chase = true
					p.pos = to
			elif his < mine * 0.5 and me_near < 30.0:
				chase = true
				var off: Vector2 = p.pos + (p.pos - s.pos).normalized() * pace * 0.85
				if Terrain.salt(off) if sea else land_code(off) != 0:
					p.pos = off
		if not chase and not (p.kind == "caravan" and p.wait > 0.0):
			var left := pace
			while left > 0.0 and not p.path.is_empty():
				var to: Vector2 = p.path[0]
				var d: float = p.pos.distance_to(to)
				if d <= left:
					p.pos = to
					left -= d
					p.path.remove_at(0)
					if p.path.is_empty():
						_arrived(p)
				else:
					p.pos = p.pos.move_toward(to, left)
					left = 0.0
		p.wait -= days
		if me_near < 7.0 and s.at == "" and (chase or s.get("hunt", -1) == p.id) and p.wait <= 0.0:
			met = p.id
	# Follow the party that the player has clicked on.
	if s.get("hunt", -1) >= 0:
		var h := party(s.hunt)
		if h.is_empty() or h.pos.distance_to(s.pos) > 260.0 and h.get("task", "") == "":
			s.hunt = -1
			s.path = []
		else:
			if s.path.is_empty() or s.path[-1].distance_to(h.pos) > 5.0:
				s.path = Terrain.route(s.pos, h.pos, Abroad.afloat(self)) if Abroad.afloat(self) == h.get("sea", false) else []
				if s.path.is_empty() and h.pos.distance_to(s.pos) >= 7.0:
					tell("There's no way to reach them.")
					s.hunt = -1
			if h.pos.distance_to(s.pos) < 7.0:
				met = h.id
	return met


func _arrived(p: Dictionary) -> void:
	if Abroad.arrived(self, p):
		pass
	elif p.kind == "caravan":
		Estate.arrived(self, p)
	elif p.kind == "lord" and p.goal == "home":
		s.lords[p.lord].men = p.men
		s.lords[p.lord].party = -1
		s.lords[p.lord].wait = rng.randf_range(6, 20)
		p.men = 0


func _new_day() -> void:
	s.parties = s.parties.filter(func(p): return p.men > 0)
	_eat()
	Mood.day(self)
	_heal()
	Estate.day(self)
	Abroad.day(self)
	Purse.rains(self)
	if int(s.day) % 7 == 0:
		_pay_day()
		Estate.week(self)
		Purse.week(self)
		Suitors.week(self)
	elif int(s.day) % 7 == 3:
		Factions.week(self)
	_markets()
	_lords()
	_clashes()
	if s.at == "" and not with_me().is_empty() and rng.randf() < 0.22:
		speak(with_me()[rng.randi() % with_me().size()], ["road1", "road2"][rng.randi() % 2], 3.0)
	_realms()
	_household()
	for id in s.villages:
		var v: Dictionary = s.villages[id]
		if rng.randf() < 0.10 and v.men < 6 + v.rel / 10 + v.wealth / 10:
			v.men += 1
		if v.trouble == "none" and rng.randf() < 0.0012 * (1 + s.wild):
			var bad: String = TROUBLE.keys()[rng.randi() % 9]
			if not v.built.any(func(b): return bad in Estate.VILLAGE[b][5].get("safe", [])):
				v.trouble = bad
				if id in s.fiefs or s.leases.has(id):
					tell("Trouble in %s. %s" % [data.villages[id].name, TROUBLE[bad]], true)
	var gangs := 0
	var carts := 0
	for p in s.parties:
		if p.get("sea", false) or p.has("far"):
			continue
		gangs += int(p.kind == "bandits")
		carts += int(p.kind == "caravan")
	if gangs < 14 + s.wild * 7 and rng.randf() < 0.5:
		spawn_bandits()
	if carts < 26 and rng.randf() < 0.9:
		spawn_caravan()
	for q in s.quests.duplicate():
		if q.has("gang") and not q.get("done", false) and not s.parties.any(func(p): return p.id == q.gang and p.men > 0):
			s.quests.erase(q)      # somebody else got there first, and nobody thinks the worse of you
			if q.has("lord"):
				tell("Somebody else has dealt with it: %s. %s doesn't hold it against you." % [q.text, lord_name(q.lord)])
			else:
				tell("Somebody else has dealt with it: %s." % q.text)
				promise_kept(q)
		elif s.day > q.until:
			s.quests.erase(q)
			tell("Too late: %s" % q.text)
			if q.get("done", false):
				continue
			if q.has("lord"):
				like_lord(q.lord, -8)
			elif q.has("who"):
				if s.kin.has(q.who):
					s.kin[q.who].love -= 8.0
				else:
					s.comps[q.who].like -= 8.0
				tell("%s was counting on you. %s -8." % [person(q.who).name.split(" ")[0], "Love" if s.kin.has(q.who) else "Trust"])
				deed("lies", 0.5)
	if s.at == "" and s.day >= s.next_event:
		s.next_event = s.day + rng.randf_range(7, 13) - s.wild * 2
		var here := land_at(s.pos)
		var near := near_city()
		var ground: Array = []      # what's underfoot, for Nyx's events
		if Abroad.afloat(self):
			ground = ["land:sea"]
			here = "sea"
		else:
			if Terrain.flag(s.pos, Terrain.PASS): ground.append("land:pass")
			if Terrain.flag(s.pos, Terrain.RIVER): ground.append("land:river")
			if Terrain.kind(s.pos) in [1, 2, 3, 4, 5, 6, 7] and LANDS[Terrain.kind(s.pos)] in ["forest", "desert"]:
				ground.append("land:jungle" if LANDS[Terrain.kind(s.pos)] == "forest" else "land:desert")
		var pool: Array = data.events.filter(func(e): return (e.lands[0] in ground or here != "sea" and (e.lands[0] == "any" or here in e.lands or "city" in e.lands and data.cities[near].at.distance_to(s.pos) < 45.0 or e.lands[0].begins_with("in:") and data.cities[near].realm in e.lands[0].substr(3).split("+") or e.lands[0].begins_with("tag:") and has_past(e.lands[0].substr(4)) or e.lands[0].begins_with("own:") and Estate.owns(self, e.lands[0].substr(4)))) and not (e.id == "hearts" and has_past("hearts")) and s.day - s.seen.get(e.id, -999.0) > 90)
		if not pool.is_empty():
			var e: Dictionary = pool[rng.randi() % pool.size()]
			var mine := pool.filter(func(x): return x.lands[0].begins_with("tag:"))
			var local := pool.filter(func(x): return x.lands[0].begins_with("in:"))
			if not mine.is_empty() and rng.randf() < 0.2:
				e = mine[rng.randi() % mine.size()]
			elif not ground.is_empty() and rng.randf() < 0.45 and pool.any(func(x): return x.lands[0] in ground):
				var there := pool.filter(func(x): return x.lands[0] in ground)
				e = there[rng.randi() % there.size()]
			elif not local.is_empty() and rng.randf() < 0.5:
				e = local[rng.randi() % local.size()]
			s.seen[e.id] = s.day
			news.append({kind = "event", event = e})
	s.hp = minf(full_hp(), s.hp + (9.0 + best("heal") * 2.0) * (1.0 + s.get("mend", 0.0) / 100.0))
	Story.watch_vow(self)
	Crowns.day(self)
	Intel.day(self)


## What the land gives today, as a part of what the company eats.
func forage_rate() -> float:
	var land: String = LANDS[Terrain.kind(s.pos)]
	return Terrain.FORAGE.get(land, 0.0) * (1.0 + best("scout") * 0.05) * (1.25 if land == "forest" and good("forest") else 1.0) * (1.5 if s.path.is_empty() else 1.0)


func _forage() -> void:
	if not s.get("forage", false) or s.at != "" or Abroad.afloat(self):
		return
	s.larder = minf(s.get("larder", 0.0) + eats() * forage_rate(), eats() * 9.0)
	if LANDS[Terrain.kind(s.pos)] in ["plains", "delta", "coast"]:      # it's somebody's field
		for v in data.villages:
			if data.villages[v].at.distance_to(s.pos) < 22.0 and not v in s.fiefs:
				s.villages[v].rel -= 1
				if not s.get("told_forage", false):
					s.told_forage = true
					tell("The people of %s are watching your men in their fields. They'll like you a little less each day. Nobody owns the jungle." % data.villages[v].name, true)


func _eat() -> void:
	_forage()
	var need := eats()
	var larder: float = s.get("larder", 0.0)
	while larder < need:
		var ate := false
		var kinds: Array = data.goods.keys().filter(func(g): return int(data.goods[g].food) > 0)
		var last := kinds.find(s.get("ate", ""))      # a different sack each time, so that every kind gets used
		for i in kinds.size():
			var g: String = kinds[(last + 1 + i) % kinds.size()]
			if s.goods.get(g, 0) > 0:
				s.ate = g
				s.goods[g] -= 1
				if s.goods[g] == 0:
					s.goods.erase(g)
				larder += int(data.goods[g].food)
				ate = true
				break
		if not ate:
			break
	if larder >= need:
		s.larder = larder - need
		s.hungry = 0
	else:
		s.larder = 0.0
		if s.at != "" and data.cities.has(s.at):     # in a city the men can buy their own supper
			s.money = maxi(0, s.money - ceili(need * 0.8))
			return
		s.hungry = s.get("hungry", 0) + 1
		s.morale = maxf(0.0, s.morale - 7.0)
		if s.hungry == 1:
			tell("There's nothing left to eat. Buy grain, rice or dried fruit.", true)
		if s.hungry > 2 and men() > 0:
			lose_men(1 + men() / 14)
			tell("Hungry men are walking home.")


func _heal() -> void:
	var rate: float = 0.10 + best("heal") * 0.022
	rate *= 1.0 + minf(0.5, s.get("mend", 0.0) * 0.02)      # healers' houses and hospitals
	rate *= 2.0 if good("outside") else (0.7 if bitter("outside") else 1.0)
	var drill: float = (0.12 + best("train") * 0.10) * (1.25 if good("turks") else (0.75 if bitter("turks") else 1.0))
	var nurse: float = 1.0 + best("heal") * 0.1
	for t in s.troops:
		if t.hurt > 0:
			var n: float = t.hurt * rate
			t.hurt -= int(n) + int(rng.randf() < fmod(n, 1.0))
		t.xp += t.n * drill
	for id in s.comps:
		s.comps[id].hurt = maxf(0.0, s.comps[id].hurt - nurse)


func _pay_day() -> void:
	if s.own != "":
		Reign.week(self)
	var due := 0
	var earned := 0
	var lines := Estate.weekly(self)
	for l in lines:
		if l[1] < 0: due -= l[1]
		else: earned += l[1]
	for k in s.till:
		lines.append([k, int(s.till[k])])      # it's in your purse already
	s.till = {}
	s.ledger = lines
	for v in s.villages:
		if Estate.has(s.villages[v], "granary") and Estate.village_yours(self, v) and not Estate.burnt(self, v):
			s.villages[v].kept = mini(6, s.villages[v].get("kept", 0) + 2)
	s.money += earned - due
	if s.money < 0:
		s.money = 0
		s.unpaid = s.day
		s.morale = maxf(0.0, s.morale - 18.0)
		tell("You can't pay the men. They're being polite about it, which is worse.", true)
		if s.morale < 25.0:
			lose_men(1 + men() / 8)
	elif due + earned > 0:
		tell("Pay day: %d rupees in, %d out." % [earned, due])


func _markets() -> void:
	for id in s.cities:
		var m: Dictionary = s.cities[id].mult
		var c: Dictionary = data.cities[id]
		for g in m:
			m[g] = clampf(lerpf(m[g], base_mult(c, g), 0.035) * rng.randf_range(0.975, 1.026), 0.35, 3.2)
		var st: Dictionary = s.cities[id]
		if st.garrison < st.full and st.siege <= 0.0 and rng.randf() < 0.6 and Purse.hire(self, st.realm, 1 + st.full / 90):
			st.garrison = mini(st.full, st.garrison + roundi((1 + st.full / 90) * (1.0 + Estate.extra(st, "fill"))))
		if int(s.day) % 7 == 0:
			st.hire = rng.randi_range(1, 4) + int(st.wealth / 16.0)


# --- Trade -----------------------------------------------------------------

func price(city: String, g: String, buying: bool) -> int:
	var p: float = float(data.goods[g].price) * s.cities[city].mult[g]
	if g in ["cotton", "silk", "muslin", "shawls"]:
		p *= 0.875 if good("weavers") else (1.125 if bitter("weavers") else 1.0)
	var edge: float = 0.19 - best("trade") * 0.011 - (0.03 if good("khatris") else 0.0) + (0.04 if bitter("khatris") else 0.0)
	if data.cities[city].land == "coast" and not buying:
		p *= 1.05 if good("firangis") else (0.95 if bitter("firangis") else 1.0)
	return maxi(1, roundi(p * (1.0 + edge if buying else 1.0 - edge)))


func buy(city: String, g: String) -> bool:
	var p := price(city, g, true)
	if s.money < p:
		return false
	s.money -= p
	s.goods[g] = s.goods.get(g, 0) + 1
	s.paid[g] = lerpf(s.paid.get(g, float(p)), float(p), 1.0 / s.goods[g])
	s.cities[city].mult[g] *= 1.06
	return true


func sell(city: String, g: String) -> bool:
	if s.goods.get(g, 0) < 1:
		return false
	var p := price(city, g, false)
	s.money += p
	var gain: float = p - s.paid.get(g, float(p))
	if gain > 0:
		s.deeds.trade += gain / 250.0
		add_xp(gain / 12.0)
	s.goods[g] -= 1
	if s.goods[g] == 0:
		s.goods.erase(g)
	s.cities[city].mult[g] *= 0.94
	return true


## The best sale known for a good, for the rumours in the market.
## Something people are saying, which may even be true. It changes every three days.
func whisper(city: String) -> String:
	var pool: Array = data.rumours.get(city, []) + data.rumours.get("any", [])
	return pool[(int(s.day / 3.0) * 7 + city.hash() % 97) % pool.size()]


func rumour(city: String) -> String:
	var top := 0.0
	var text := "Nobody in the market's got anything to say."
	for g in data.goods:
		for c in s.cities:
			var gap: float = data.cities[city].at.distance_to(data.cities[c].at)
			if c == city or gap > 420.0 or apart(data.cities[city].at, data.cities[c].at):
				continue
			var gain: float = float(data.goods[g].price) * (s.cities[c].mult[g] - s.cities[city].mult[g]) / sqrt(gap)
			if gain > top:
				top = gain
				text = "%s fetches %d rupees a load in %s, %d days away. It's %d here." % [data.goods[g].name, price(c, g, false), data.cities[c].name, ceili(days_to(data.cities[c].at, data.cities[city].at)), price(city, g, true)]
	return text


# --- Lords, wars and kingdoms ----------------------------------------------

func _lords() -> void:
	for id in s.lords:
		var st: Dictionary = s.lords[id]
		if st.held != "":
			if rng.randf() < 0.02:
				if st.held == "you":
					tell("%s's family has paid, and he's gone home." % lord_name(id))
					s.money += int(float(data.lords[id].men) * 4)
				st.held = ""
				st.men = int(float(data.lords[id].men) * 0.4)
			continue
		var full := int(data.lords[id].men)
		if st.party < 0:
			if st.men < full and rng.randf() < 0.75 and Purse.hire(self, st.realm, 1 + full / 45):
				st.men += 1 + full / 45
			st.wait -= 1
			if st.wait <= 0 and st.men > full * 0.55:
				ride_out(id)
			continue
		var p := party(st.party)
		if p.is_empty():
			st.party = -1
			st.men = 5
			continue
		if not p.path.is_empty():
			continue
		_choose_road(id, p)


func _choose_road(id: String, p: Dictionary) -> void:
	var st: Dictionary = s.lords[id]
	var full := int(data.lords[id].men)
	var home := seat(id)
	if home == "":
		return
	if apart(p.pos, data.cities[home].at):      # he's taken a boat, and his men have taken several
		p.pos = data.cities[home].at
	if p.men < full * 0.45 or rng.randf() < 0.05:
		p.goal = "home"
		p.path = route(p.pos, data.cities[home].at)
		return
	var target: String = s.realms[st.realm].target if s.realms.has(st.realm) else ""
	if target != "" and apart(p.pos, data.cities[target].at):
		target = ""
	if target != "" and data.lords[id].rank != "zamindar" or target != "" and rng.randf() < 0.3:
		if p.pos.distance_to(data.cities[target].at) < 14.0:
			return                       # already in the siege lines
		p.goal = target
		p.path = route(p.pos, data.cities[target].at + Vector2(rng.randf_range(-10, 10), rng.randf_range(6, 11)))
		return
	# Otherwise patrol his own country.
	var near: Array = data.villages.keys().filter(func(v): return s.cities[data.villages[v].city].realm == st.realm and not apart(p.pos, data.villages[v].at))
	if near.is_empty():
		return
	var v: String = near[rng.randi() % near.size()]
	p.goal = "patrol"
	p.path = route(p.pos, data.villages[v].at)


func _clashes() -> void:
	# Lords against lords and bandits.
	var ps: Array = s.parties.filter(func(p): return p.kind != "caravan" and p.men > 0)
	ps.sort_custom(func(x, y): return x.pos.x < y.pos.x)
	for i in ps.size():
		for j in range(i + 1, ps.size()):
			var a: Dictionary = ps[i]
			var b: Dictionary = ps[j]
			if b.pos.x - a.pos.x > 18.5:      # everybody after this is further off still
				break
			if a.men <= 0 or b.men <= 0 or a.pos.distance_squared_to(b.pos) > 330.0:
				continue
			if a.get("sea", false) != b.get("sea", false):
				continue
			var fight: bool = (a.kind == "lord" and b.kind == "lord" and at_war(a.realm, b.realm)) or (a.kind != b.kind and rng.randf() < 0.5)
			if fight:
				_auto(a, b)
	# Bandits and caravans.
	for b in ps:
		if b.kind != "bandits" or b.men <= 0:
			continue
		for c in s.parties:
			if c.kind == "caravan" and c.men > 0 and c.get("sea", false) == b.get("sea", false) and c.pos.distance_squared_to(b.pos) < 500.0 and rng.randf() < 0.25:
				if party_power(b) > party_power(c) * rng.randf_range(0.8, 1.4):
					if c.good != "" and s.cities.has(c.goal):
						s.cities[c.goal].mult[c.good] = minf(s.cities[c.goal].mult[c.good] * 1.12, 3.2)
					c.men = 0
					Estate.robbed(self, c)
				else:
					b.men = int(b.men * 0.7)
				break
		if b.path.is_empty() and rng.randf() < 0.4 and b.men > 0:
			var to: Vector2 = b.home + Vector2.from_angle(rng.randf() * TAU) * 40.0
			if Terrain.salt(to) if b.get("sea", false) else land_code(to) != 0:
				b.path = [to]


func _auto(a: Dictionary, b: Dictionary) -> void:
	var pa := party_power(a) * rng.randf_range(0.8, 1.2)
	var pb := party_power(b) * rng.randf_range(0.8, 1.2)
	var win := a if pa > pb else b
	var lose := b if pa > pb else a
	var odds: float = minf(pa, pb) / maxf(maxf(pa, pb), 1.0)
	win.men = maxi(3, int(win.men * (1.0 - 0.4 * odds)))
	lose.men = int(lose.men * rng.randf_range(0.2, 0.5))
	if lose.kind == "lord":
		var id: String = lose.lord
		var st: Dictionary = s.lords[id]
		if win.kind == "lord":
			if data.lords[id].rank != "zamindar":
				tell("%s has beaten %s %s." % [win.name, lose.name, near_text(lose.pos)])
			if rng.randf() < 0.3:
				st.held = win.realm
				tell("%s is a prisoner of %s." % [lose.name, realm_name(win.realm)])
		st.party = -1
		st.men = maxi(5, lose.men)
		st.wait = rng.randf_range(15, 35)
		lose.men = 0
	elif lose.men < 5:
		lose.men = 0


func near_text(p: Vector2) -> String:
	var best_c := ""
	var d := INF
	for c in data.cities:
		if data.cities[c].at.distance_to(p) < d:
			d = data.cities[c].at.distance_to(p)
			best_c = c
	return "near " + data.cities[best_c].name


func _strength(realm: String) -> float:
	var n := 0.0
	for id in s.lords:
		if s.lords[id].realm == realm and s.lords[id].held == "":
			var p := party(s.lords[id].party) if s.lords[id].party >= 0 else {}
			n += p.men if not p.is_empty() else s.lords[id].men
	return n


func _realms() -> void:
	# Sieges
	for c in s.cities:
		var st: Dictionary = s.cities[c]
		var outside := {}
		for p in s.parties:
			if p.kind == "lord" and p.men > 0 and p.pos.distance_squared_to(data.cities[c].at) < 256.0 and at_war(p.realm, st.realm):
				outside[p.realm] = outside.get(p.realm, 0.0) + party_power(p)
		if outside.is_empty():
			st.siege = maxf(0.0, st.siege - 1.0)
			continue
		var top := ""
		for r in outside:
			if top == "" or outside[r] > outside[top]:
				top = r
		if outside[top] < st.garrison * 1.2:
			continue
		if st.siege == 0.0:
			tell("%s is under siege by %s." % [data.cities[c].name, realm_name(top)])
		st.siege += 1.0
		st.garrison = maxi(10, st.garrison - 2 - st.garrison / 60)
		if st.siege >= 8.0 and rng.randf() < 0.22 and outside[top] * rng.randf_range(0.7, 1.3) > st.garrison * 1.6:
			for p in s.parties:
				if p.kind == "lord" and p.realm == top and p.pos.distance_to(data.cities[c].at) < 16.0:
					p.men = int(p.men * 0.75)
			take_city(c, top)
	# Councils
	for r in data.realms:
		var st: Dictionary = s.realms[r]
		if not st.alive:
			continue
		if not s.cities.values().any(func(x): return x.realm == r):
			_fall(r)
			continue
		st.think -= 1
		if st.target != "" and not at_war(r, s.cities[st.target].realm):
			st.target = ""
		if st.think > 0:
			continue
		st.think = rng.randf_range(14, 30)
		_council(r, st)


func _council(r: String, st: Dictionary) -> void:
	var foes: Array = data.realms.keys().filter(func(o): return s.realms[o].alive and at_war(r, o))
	if s.own != "" and at_war(r, "mine"):
		foes.append("mine")
	var mine := _strength(r)
	st.target = ""
	if not foes.is_empty() and rng.randf() < 0.35 + float(data.realms[r].aggr) * 0.6:
		var score := 0.0
		for c in s.cities:
			if not s.cities[c].realm in foes:
				continue
			var near := INF
			for h in s.cities:
				if s.cities[h].realm == r and not apart(data.cities[h].at, data.cities[c].at):
					near = minf(near, data.cities[h].at.distance_to(data.cities[c].at))
			var v: float = mine / (s.cities[c].garrison * 1.6 + 30.0) / (near + 160.0) * rng.randf_range(0.7, 1.3)
			if v > score:
				score = v
				st.target = c
		if mine < 40 or Purse.weeks(self, r) < 2.0:      # nobody marches for nothing
			st.target = ""
	# Peace, when tired. War, when bored.
	for o in foes:
		if o == "mine":
			continue
		var months: float = (s.day - s.wars[pair(r, o)]) / 30.0
		var throne: bool = r in ["dara", "aurangzeb", "murad", "shuja"] and o in ["dara", "aurangzeb", "murad", "shuja"]
		if rng.randf() < (0.0 if throne else 0.03 * months + (0.25 if Purse.weeks(self, r) < 4.0 else 0.0)) or (throne and mine < 25 and rng.randf() < 0.1):
			s.wars.erase(pair(r, o))
			s.truce[pair(r, o)] = s.day + 120
			tell("%s and %s have made peace." % [cap(realm_name(r)), realm_name(o)])
	var rich := Purse.weeks(self, r)
	if foes.size() < 2 and rich > 9.0 and rng.randf() < float(data.realms[r].aggr) * (0.10 + 0.06 * s.wild) * clampf(rich / 16.0, 0.6, 1.6):
		var near: Array = []
		for o in data.realms:
			if o == r or not s.realms[o].alive or at_war(r, o) or s.truce.get(pair(r, o), -1.0) > s.day:
				continue
			if not s.reign.is_empty() and o in s.reign.vassals and r in s.reign.vassals:
				continue
			if gap_between(r, o) < 330.0:
				near.append(o)
		if s.own != "" and not at_war(r, "mine") and s.truce.get(pair(r, "mine"), -1.0) < s.day and s.realms[r].rel < 10 and gap_between(r, "mine") < 330.0:
			near.append("mine")
		if not near.is_empty():
			declare(r, near[rng.randi() % near.size()])


func declare(a: String, b: String) -> void:
	s.wars[pair(a, b)] = s.day
	tell("%s has gone to war with %s." % [cap(realm_name(a)), realm_name(b)], my_realm() in [a, b])


## "a, b and c"
static func list(a: Array) -> String:
	return "".join(a) if a.size() < 2 else ", ".join(a.slice(0, -1)) + " and " + str(a[-1])


static func cap(t: String) -> String:
	return t.left(1).to_upper() + t.substr(1)


static func uncap(t: String) -> String:
	return t.left(1).to_lower() + t.substr(1)


func gap_between(a: String, b: String) -> float:
	var d := INF
	for x in s.cities:
		if s.cities[x].realm == a:
			for y in s.cities:
				if s.cities[y].realm == b and not apart(data.cities[x].at, data.cities[y].at):
					d = minf(d, data.cities[x].at.distance_to(data.cities[y].at))
	return d


func take_city(c: String, by: String) -> void:
	var was: String = s.cities[c].realm
	s.cities[c].realm = by
	s.cities[c].siege = 0.0
	s.cities[c].garrison = int(s.cities[c].full * 0.45)
	if s.quarters.has(c):
		tell("The %d men you'd left in %s are gone with it." % [quartered(c), data.cities[c].name], true)
		s.quarters.erase(c)
	Purse.sacked(self, c, was, by)
	Factions.lost(self, was, by)
	s.cities[c].wealth = maxf(8.0, s.cities[c].wealth - 14.0)
	s.cities[c].work = {}
	tell("%s has fallen to %s." % [data.cities[c].name, realm_name(by)], true)
	for v in s.fiefs.duplicate():
		if data.villages[v].city == c and by != my_realm():
			s.fiefs.erase(v)
			tell("You've lost the village of %s with it." % data.villages[v].name)
	if s.get("home", "") == c and hostile(by):
		House.lost(self)
	if s.realms.has(was) and not s.cities.values().any(func(x): return x.realm == was):
		_fall(was)


func _fall(r: String) -> void:
	s.realms[r].alive = false
	s.realms[r].target = ""
	tell("%s is finished. Its lords are looking for new masters." % cap(realm_name(r)), true)
	for k in s.wars.keys():
		if r in k.split("+"):
			s.wars.erase(k)
	if s.serve == r:
		s.serve = ""
		s.rank = 0
	for id in s.lords:
		if s.lords[id].realm == r:
			var to: String = s.cities[data.lords[id].city].realm
			if data.lords[id].rank == "ruler":
				s.lords[id].held = to
			elif to == "mine":      # they'll come and ask, one by one
				s.lords[id].mood = minf(s.lords[id].mood, 30.0)
				s.get_or_add("suitors", {}).erase(id)
			else:
				s.lords[id].realm = to
				var p := party(s.lords[id].party) if s.lords[id].party >= 0 else {}
				if not p.is_empty():
					p.realm = to


# --- People's opinions -----------------------------------------------------

func like_lord(id: String, n: float) -> void:
	s.lords[id].rel = clampf(s.lords[id].rel + n, -100, 100)


func like_realm(id: String, n: float) -> void:
	if s.realms.has(id):
		s.realms[id].rel = clampf(s.realms[id].rel + n, -100, 100)


## Something the player did. Companions and sweethearts all have a view on it.
func deed(kind: String, n := 1.0) -> void:
	s.deeds[kind] = s.deeds.get(kind, 0) + n
	for id in with_me():
		var c: Dictionary = data.comps[id]
		if c.likes == kind:
			s.comps[id].like = minf(100, s.comps[id].like + n * 2.5)
			speak(id, "pleased")
		if c.hates == kind:
			s.comps[id].like = maxf(-100, s.comps[id].like - n * 5.0)
			if s.comps[id].like < 5:
				leave(id)
			else:
				speak(id, "angry", 0.0)
	for id in s.kin:
		var k: Dictionary = s.kin[id]
		if k.met and data.kin[id].likes == kind:
			k.love = minf(100, k.love + n * 0.8)
		elif k.met and data.kin[id].hates == kind and k.love > -50.0:
			var less := minf(n * 2.5, 6.0)
			k.love = maxf(-50, k.love - less)
			if less >= 1.0 and k.love > 5.0:
				tell("%s has heard what you did, and can't forgive %s. Love -%d." % [data.kin[id].name.split(" ")[0], kind, roundi(less)])


func leave(id: String) -> void:
	s.comps[id].state = "gone" if s.comps[id].love < 40 else "gone"
	news.append({kind = "left", id = id})
	tell("%s has left you." % data.comps[id].name, true)


## All the experience it takes to be at this level. The first ones come in an afternoon. Each after that takes a quarter more than the last.
static func xp_for(level: int) -> float:
	return 100.0 * (pow(1.25, level - 1) - 1.0)


func add_xp(n: float) -> void:
	s.xp += n
	var up := 0
	while s.xp >= xp_for(s.level + 1):
		s.level += 1
		s.points += 1
		up += 1
	if up > 0:
		tell("%s. You've %d skill point%s to spend under You." % ["You're level %d" % s.level if up == 1 else "%s levels at once! You're level %d" % [cap(["", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine"][mini(up, 9)]), s.level], s.points, "" if s.points == 1 else "s"], true)


func add_renown(n: float) -> void:
	s.renown = maxf(0, s.renown + n)
	if n >= 5:
		deed("fame", n / 5.0)


# --- Marriage, by the law of each faith ------------------------------------

func spouses() -> Array:
	return s.kin.keys().filter(func(id): return s.kin[id].state == "wed") + s.comps.keys().filter(func(id): return s.comps[id].get("bond", "") == "wed")


func lovers() -> Array:
	return s.kin.keys().filter(func(id): return s.kin[id].state == "lover") + s.comps.keys().filter(func(id): return s.comps[id].get("bond", "") == "lover")


func person(id: String) -> Dictionary:
	return data.kin[id] if data.kin.has(id) else data.comps[id]


func heart(id: String) -> float:
	return s.kin[id].love if s.kin.has(id) else s.comps[id].love


func bond(id: String) -> String:
	return s.kin[id].state if s.kin.has(id) else s.comps[id].get("bond", "")


## Why this marriage can't happen, or "" if it can. A woman may have one husband, as was the law everywhere here but Malabar.
func marriage_bar(id: String) -> String:
	var p := person(id)
	var mine: String = s.me.faith
	var n := spouses().size()
	if not may_court(id):
		return "This isn't that sort of friendship."
	if s.me.sex == "f":
		if n > 0:
			return "You're married already."
	elif mine == "M" and n >= 4:
		return "Your faith allows four wives, and you have four."
	elif mine == "X" and n >= 1:
		return "Your church allows one wife."
	if mine in DHARMIC and not p.faith in DHARMIC:
		return "Your priests will only marry you to a Hindu, Buddhist, Jain or Sikh."
	return ""


func may_court(id: String) -> bool:
	var p := person(id)
	return p.sex != s.me.sex and int(p.age) >= 18 and int(s.me.age) >= 18 and absi(int(p.age) - int(s.me.age)) <= 11 and (data.people[id].wed != "no" if data.people.has(id) else not id in NOT_FOR_YOU)


## They like you well enough, but no. Everyone here has a life that isn't you.
const NOT_FOR_YOU := ["zheng_lan", "meghna", "cornelia", "tulsi", "gupse", "khurshid", "ilyas", "clerk", "e_ava"]


func dowry(id: String) -> int:
	return {ruler = 2500, great = 1100, zamindar = 450}[data.lords[data.kin[id].house].rank]


## What the family makes of the match, from about -50 to 150. They agree at 50.
func family_view(id: String) -> Dictionary:
	var k: Dictionary = data.kin[id]
	var l: Dictionary = data.lords[k.house]
	var why: Array = [["Your name", minf(s.renown / {ruler = 7.0, great = 5.0, zamindar = 3.0}[l.rank], 60)], ["What %s thinks of you" % l.name, s.lords[k.house].rel * 0.6], ["Your way with words", best("talk") * 1.5], ["Your charm, and your clothes", charm() * 2.5]]
	if s.me.samaj == l.samaj:
		why.append(["You're one of their own people", 18])
	elif l.samaj in ["brahmins", "rajputs"] and s.me.samaj in ["outside", "weavers", "forest", "herders"]:
		why.append(["What they say about your birth, which is their failing and not yours", -25])
	if s.me.faith != l.faith:
		why.append(["Another faith", -15])
	if spouses().size() > 0:
		why.append(["You have a wife already", -8 * spouses().size()])
	if hostile(s.lords[k.house].realm):
		why.append(["You're at war with them", -45])
	if s.emperor:
		why.append(["You're the Emperor", 80])
	elif s.own != "":
		why.append(["You're a king", 35])
	elif s.fiefs.size() > 0:
		why.append(["You hold land", 10])
	var sum := 0.0
	for w in why:
		sum += w[1]
	return {sum = sum, why = why}


func wed(id: String, pay: bool) -> void:
	if s.kin.has(id):
		var k: Dictionary = data.kin[id]
		if pay:
			s.money -= dowry(id)
			like_lord(k.house, 30)
			like_realm(s.lords[k.house].realm, 10)
			tell("You've married %s. %s calls you family now." % [k.name, lord_name(k.house)], true)
		else:
			like_lord(k.house, -60)
			like_realm(s.lords[k.house].realm, -20)
			tell("You and %s rode off before dawn, and were married by noon. %s has sworn something about your head." % [k.name, lord_name(k.house)], true)
		s.kin[id].state = "wed"
		s.kin[id].rides = true
	else:
		s.comps[id].bond = "wed"
		tell("You've married %s, in front of the whole camp." % data.comps[id].name, true)
	_jealous(id)
	s.morale = minf(100, s.morale + 15)
	add_renown(10 if pay else 4)


## Living together unmarried. The highborn do it only for love, and their houses take it badly, unless you're emperor.
func take_lover(id: String) -> void:
	if s.kin.has(id):
		s.kin[id].state = "lover"
		s.kin[id].rides = true
		_jealous(id)
		var h: String = data.kin[id].house
		if s.emperor:
			tell("%s has come to live at your court. Her house has decided to be honoured." % data.kin[id].name, true)
		else:
			like_lord(h, -45)
			like_realm(s.lords[h].realm, -12)
			tell("%s has left home to ride with you. The house of %s is calling it an insult." % [data.kin[id].name, lord_name(h)], true)
	else:
		s.comps[id].bond = "lover"
		_jealous(id)
		tell("You and %s share a tent now. The camp's pretending that it hasn't noticed." % data.comps[id].name)


func lover_needs(id: String) -> float:
	return (55.0 if s.emperor else 85.0) if s.kin.has(id) else 55.0


## Love stays where it is. Only something you've done can lower it.
func _household() -> void:
	for id in spouses() + lovers():
		var st: Dictionary = s.kin[id] if s.kin.has(id) else s.comps[id]
		if st.love < 10 and rng.randf() < 0.04:
			if s.kin.has(id):
				st.state = "gone"
			else:
				st.bond = ""
				leave(id)
			tell("%s has gone, and left a very short letter." % person(id).name, true)


## A rival under the same roof: the others mind once, when it happens, and say so.
func _jealous(new_one: String) -> void:
	for o in spouses() + lovers():
		if o == new_one:
			continue
		var n := -6.0 if has_past("hearts") else -4.0
		var st: Dictionary = s.kin[o] if s.kin.has(o) else s.comps[o]
		st.love = maxf(0.0, st.love + n)
		tell("%s has heard about you and %s. Love %d." % [person(o).name.split(" ")[0], person(new_one).name.split(" ")[0], int(n)])


## An evening together. The game looks away.
func evening(id: String, camp := true) -> String:
	var st: Dictionary = s.kin[id] if s.kin.has(id) else s.comps[id]
	if s.day - st.get("night", -99.0) < 3:
		return "%s is asleep already. It's been a long march." % person(id).name
	st.night = s.day
	st.love = minf(100, st.love + 4)
	s.morale = minf(100, s.morale + 2)
	if not camp:
		return ["The lamp goes out. Much later a watchman calls the hour, and gets it wrong.", "You talk until the birds start, and then you don't talk.", "Somebody has locked the door, and neither of you remembers which of you it was.", "There's one candle, and then there isn't. In the morning the whole house is very careful to be looking at something else."][rng.randi() % 4]
	return ["The lamp goes out. In the morning somebody's left your boots outside the tent, side by side, to be tactful.", "You talk until the watch changes, and then you don't talk.", "The flap's tied. Your captain finds something to do on the other side of camp.", "There's laughing for a while, then the lamp's out. You're late to the march, and nobody says a word."][rng.randi() % 4]


# --- Service, land and the throne ------------------------------------------

func join(realm: String, rank: int) -> void:
	if s.serve != "" and s.serve != realm:
		like_realm(s.serve, -30)
		deed("lies", 3)
	s.serve = realm
	s.rank = rank
	if rank >= 2:
		grant_village(realm)
	tell("You serve %s now, %s." % [realm_name(realm), "as a hired captain" if rank == 1 else "as a noble with land"], true)


func grant_village(realm: String) -> void:
	var pool: Array = data.villages.keys().filter(func(v): return s.cities[data.villages[v].city].realm == realm and not v in s.fiefs)
	if not pool.is_empty():
		pool.sort_custom(func(a, b): return data.villages[a].at.distance_squared_to(s.pos) < data.villages[b].at.distance_squared_to(s.pos))
		s.fiefs.append(pool[0])
		tell("The village of %s is yours to keep, and to answer for." % data.villages[pool[0]].name, true)


func found(name_: String, city: String) -> void:
	s.own = "mine"
	s.own_name = name_
	var was: String = s.cities[city].realm
	s.serve = ""
	s.rank = 0
	take_city(city, "mine")
	if s.get("home", "") == "":
		s.home = city
	Reign.begin(self)
	if s.realms.has(was) and s.realms[was].alive:
		s.wars[pair("mine", was)] = s.day
	add_renown(60)


## What's still missing before the world calls you emperor.
func throne_needs() -> Array:
	var held := 0
	for c in s.cities:
		held += int(s.cities[c].realm == "mine")
	var fond := 0
	for id in s.lords:
		fond += int(s.lords[id].rel >= 30 and s.lords[id].held == "")
	return [["A kingdom of your own", s.own != ""], ["Delhi and Agra", s.cities.delhi.realm == "mine" and s.cities.agra.realm == "mine"], ["Twelve cities (you have %d)" % held, held >= 12],
		["A great name: 800 renown (you have %d)" % int(s.renown), s.renown >= 800], ["Fifteen lords who wish you well (you have %d)" % fond, fond >= 15],
		["Six communities at 60 or better (you have %d)" % s.samaj.values().filter(func(v): return v >= 60).size(), s.samaj.values().filter(func(v): return v >= 60).size() >= 6]]


# --- Gear --------------------------------------------------------------------

static func start_gear(hero: Dictionary) -> Dictionary:
	var g := {weapon = "talwar", side = "", shield = "", coat = "jama", hat = "plain", horse = ""}
	match hero.get("past", ""):
		"soldier": g.merge({shield = "hide", coat = "padded"}, true)
		"trader", "merchant": g.merge({horse = "tattu"}, true)
		"hunter": g.merge({side = "bow"}, true)
	if hero.get("sex", "m") == "f":
		g.hat = "veil"
	if hero.has("hat"):
		g.hat = hero.hat
	return g


## The warrior's garb: what you fight in. Older saves have no gear.
func gear() -> Dictionary:
	if not s.has("gear"):
		s.gear = start_gear(s.me)
		s.bag = []
	return s.gear


## The courtier's garb: what you talk in. It starts as your own coat and hat, if they'd let you in wearing them.
func court() -> Dictionary:
	if not s.has("court"):
		var g := gear()
		s.court = {coat = "jama", hat = g.hat if Gear.courtly("hat", g.hat) else "plain", weapon = "", hands = "", boots = "", jewel = "", jewel2 = ""}
	return s.court


## In towns and on the road you wear one or the other. At court, you always change.
func in_armour() -> bool:
	return s.get("garb", "court") == "war"


## What people notice about your clothes: legend, foreign, royal, poor, war or court.
func dressed() -> String:
	var on := garb("war" if in_armour() else "court")
	var ranks: Array = []
	for slot in on:
		var d := Gear.find(slot, on[slot]) if on[slot] != "" and Gear.TABLES.has({side = "weapon", jewel2 = "jewel"}.get(slot, slot)) else {}
		if d.has("legend"):
			return "legend"
		if slot in ["coat", "hat"] and not d.is_empty():
			ranks.append(d)
	if ranks.any(func(d): return "firangi" in d.from and not "*" in d.from) and here_style() != "firangi":
		return "foreign"
	if ranks.any(func(d): return int(d.get("rank", 0)) >= 3 or int(d.price) >= 900):
		return "royal"
	if ranks.any(func(d): return int(d.get("rank", 0)) <= -1):
		return "poor"
	return "war" if in_armour() else "court"


func garb(name_: String) -> Dictionary:
	return court() if name_ == "court" else gear()


## Whose country is this, as far as clothes go?
func here_style() -> String:
	var at: String = s.at
	if data.villages.has(at):
		at = data.villages[at].city
	return CRAFTS[at][0] if CRAFTS.has(at) else ""


func charm_worn() -> Dictionary:
	return Gear.total("charm", court(), here_style())


func awe_worn() -> Dictionary:
	return Gear.total("awe", gear())


const CHARM_STEP := 4       ## this much charm in what you wear is worth a point of Charisma
const CHARM_MOST := 6

## Your Charisma, dressed for it.
func charm() -> int:
	return s.skill.charm + clampi(charm_worn().n / CHARM_STEP, 0, CHARM_MOST)


## How much better your men fight behind somebody dressed like that: 0 to 0.08.
func awe() -> float:
	return clampf(awe_worn().n * 0.005, 0.0, 0.08)


## Whose workshops a city has. The first is also how people there dress.
const CRAFTS := {kabul = ["afghan", "turk"], lahore = ["turk", "afghan", "hindustani"], multan = ["afghan", "hindustani"], srinagar = ["turk", "hindustani"], delhi = ["turk", "hindustani", "rajput"], agra = ["turk", "hindustani", "rajput"],
	patna = ["eastern", "hindustani"], rajmahal = ["eastern", "hindustani"], dhaka = ["eastern", "turk"], cuttack = ["eastern", "southern"], udaipur = ["rajput"], jodhpur = ["rajput"], amber = ["rajput", "turk"],
	ahmedabad = ["hindustani", "rajput"], surat = ["hindustani", "firangi", "turk"], burhanpur = ["deccani", "turk"], aurangabad = ["turk", "deccani"], deogarh = ["forest", "hindustani"], rajgad = ["deccani", "rajput"], bijapur = ["deccani", "turk"],
	golconda = ["deccani", "southern"], goa = ["firangi", "deccani"], srirangapatna = ["southern", "deccani"], madurai = ["southern"], calicut = ["southern", "firangi"], madras = ["firangi", "southern"], garhgaon = ["eastern", "forest"],
	thatta = ["hindustani", "afghan"], benares = ["hindustani", "eastern"], ujjain = ["rajput", "hindustani"], masulipatnam = ["deccani", "firangi", "southern"], kandahar = ["turk", "afghan"], kathmandu = ["hill", "eastern"], leh = ["hill", "turk"],
	bastar = ["forest", "southern"], mrauku = ["eastern", "firangi"], kandy = ["southern"], colombo = ["firangi", "southern"]}


## What a city's armourers have this week: big cities stock better things.
func armoury(id: String) -> Array:
	var c: Dictionary = data.cities[id]
	var r := RandomNumberGenerator.new()
	r.seed = hash(id) + int(s.day / 7.0) * 7919
	var big := clampf(float(c.people) / 100.0, 0.0, 2.0)
	var top := 90.0 + float(c.people) * 9.0
	var out: Array = []
	for slot in ["weapon", "shield", "coat", "hat", "hands", "boots", "jewel", "horse"]:
		for g in Gear.TABLES[slot]:
			var d: Dictionary = Gear.TABLES[slot][g]
			if d.price <= 0 or d.has("legend"):
				r.randf()
				continue
			var local: bool = CRAFTS[id].any(func(k): return Gear.sold(d, k))
			var luck := r.randf()
			if not (local and luck < (0.9 if d.price < 60 else 0.72) or not local and luck < 0.05 + big * 0.06):
				continue
			if d.price >= 60 and d.price > top * r.randf_range(0.5, 1.6):
				continue
			out.append([slot, Gear.graded(slot, g, -0.25 + big * 0.5 + Estate.extra(s.cities[id], "craft"), r)])
			if big > 0.6 and r.randf() < 0.22:      # and the good one, from under the counter
				var better := Gear.graded(slot, g, 1.6, r)
				if Gear.find(slot, better).rank > 0 and better != out[-1][1]:
					out.append([slot, better])
	var gone: Array = s.get("bought", {}).get("%s/%d" % [id, int(s.day / 7.0)], [])
	out = out.filter(func(x): return not x[0] + "/" + x[1] in gone)
	out.sort_custom(func(a, b): return Gear.find(a[0], a[1]).price < Gear.find(b[0], b[1]).price if a[0] == b[0] else a[0] < b[0])
	return out


## The fine ones and the worn ones are the only one of their kind.
func bought(id: String, slot: String, g: String) -> void:
	if ":" in g:
		var k := "%s/%d" % [id, int(s.day / 7.0)]
		if not s.get("bought", {}).has(k):
			s.bought = {k: []}
		s.bought[k].append(slot + "/" + g)


func gear_price(slot: String, g: String, buying: bool) -> int:
	var p: float = Gear.find(slot, g).price
	var k: float = 1.0 - s.skill.trade * 0.02
	return maxi(1, int(p * k)) if buying else maxi(1, int(p * (0.40 + s.skill.trade * 0.02)))


## Puts a thing on. What you had there goes in the bag.
func wear(slot: String, g: String, garb_ := "war") -> void:
	var set_ := garb(garb_)
	var old: String = set_.get(slot, "")
	if old != "" and Gear.find(slot, old).get("price", 0) > 0 and not (garb_ == "court" and old in FREE_COURT):
		s.bag.append([{side = "weapon", jewel2 = "jewel"}.get(slot, slot), old])
	set_[slot] = g


const FREE_COURT := ["jama", "plain", "veil"]      ## what the courtier's garb is made up from when there's nothing better


## Was that in your past, or has it become true since? "hearts" is a weakness for a pretty face, whichever kind you like.
func has_past(tag: String) -> bool:
	var mine: Array = s.me.get("story", [])
	return "ladies" in mine or "gallants" in mine if tag == "hearts" else tag in mine


## Some stories are told of a man and of a woman: [hers|his] takes the first word for a man's story, the second for a woman's.
func sexed(text: String) -> String:
	var out := ""
	for i in text.split("[").size():
		var part := text.split("[")[i]
		var end := part.find("]")
		if i == 0 or end < 0 or not "|" in part.substr(0, end):
			out += ("[" if i else "") + part
			continue
		out += part.substr(0, end).split("|")[int(s.me.sex == "f")] + part.substr(end + 1)
	return out


## What the fallen leave. Better enemies leave better things.
func loot(foes: Array) -> Array:
	var out: Array = []
	var pick := foes.duplicate()
	pick.shuffle()
	for d in pick.slice(0, 3 + int(s.skill.scout / 3.0)):
		var g: Dictionary = d.get("gear", {})
		var slots := ["weapon", "shield", "coat", "hat", "hands", "boots", "horse"].filter(func(k): return g.get(k, "") != "" and Gear.find(k, g[k]).get("price", 0) >= 25 and not Gear.find(k, g[k]).has("legend"))
		if slots.is_empty() or rng.randf() > 0.6:
			continue
		slots.sort_custom(func(a, b): return Gear.find(a, g[a]).price > Gear.find(b, g[b]).price)
		var k: String = slots[0] if rng.randf() < 0.35 else slots[rng.randi() % slots.size()]
		out.append([k, Gear.graded(k, g[k], -0.7 + float(d.get("skill", 0.3)) * 1.3 + (0.8 if d.get("chief", false) else 0.0), rng)])
	return out


# --- Battles on the map ----------------------------------------------------

## What the player's side sends in: one entry for each man, best first.
func my_line(cap_ := 60) -> Array:
	var out: Array = []
	out.append_array(comp_men(with_me().filter(func(id): return s.comps[id].hurt <= 0.0 and float(data.comps[id].fight) >= 30)))
	for i in s.troops.size():
		var t: Dictionary = s.troops[i]
		var at := line_for(t.u)
		for n in t.n - t.hurt - at.stay:
			var m := Army.man(t.u, i)
			m.place = at.place
			out.append(m)
	# Powder goes round until it's gone
	var left: int = maxi(0, s.powder - int(s.cannon)) * 8
	for d in out:
		if Gear.find("weapon", d.gear.get("weapon", "")).has("gun") or Gear.find("side", d.gear.get("side", "")).has("gun"):
			left -= 1
			if left < 0:
				d.dry = true
	if out.size() > cap_:
		out.resize(cap_)
	for d in out:
		d.skill = minf(d.skill + awe(), 0.97)
	return out


## Companions as fighters, with what they wear.
func comp_men(ids: Array) -> Array:
	var out: Array = []
	for id: String in ids:
		var c: Dictionary = data.comps[id]
		var f := float(c.fight) / 100.0
		var cul: String = realm_culture(data.cities[c.city].realm) if c.samaj != "firangis" else "firangi"
		var g := Gear.outfit(cul, 3 if f > 0.75 else (2 if f > 0.55 else 1), fmod(absf(hash(id)) * 0.00001, 1.0))
		if c.sex == "f":
			g.merge({hat = "veil" if f < 0.6 else "afghan", head = People.kin(People.WOMEN[hash(id) % People.WOMEN.size()], hash(id) / 4)}, true)
		if int(c.age) >= 50 and c.sex == "m":
			g.head = "m4"
		if Faces.has(c.pic):
			g.own = Faces.own(c.pic, c.sex)
		out.append({name = c.name, comp = id, sex = c.sex, skill = f * 0.95, turban = data.samaj[c.samaj].colour, gear = g, roll = fmod(absf(hash(id)) * 0.00013, 1.0)})
	return out


static func soldier(culture: String, tier: int, troop := -1) -> Dictionary:
	var roll := randf()
	return {name = data.troops[culture]["t%d" % tier], troop = troop, skill = TIER_SKILL[tier], turban = data.samaj[data.troops[culture].samaj].colour, gear = Gear.outfit(culture, tier, roll), roll = roll}


## A line of n men whose average strength is about q.
func their_line(culture: String, n: int, q: float, chief := "") -> Array:
	var out: Array = []
	for i in n:
		var roll := q * rng.randf_range(0.5, 1.55)
		var u := Army.pick(culture, Army.rank_for(roll), rng)
		if Army.mounted(u):      # a man on a horse counts for nearly two, so he's a greener man
			u = Army.lesser(u, Army.rank_for(roll / 1.6), rng)
		out.append(Army.man(u))
	if chief != "" and not out.is_empty():
		out[0] = {name = chief, troop = -1, skill = 0.72, turban = "d8b24a", chief = true, roll = rng.randf(), gear = {weapon = "damascus", shield = "steel", coat = "plate" if q > 1.5 else "mail", hat = "mughal", head = "m3", horse = "turki" if q > 1.4 else ""}}
		for l in data.lords.values():
			if l.name == chief and Faces.has(l.pic):
				out[0].gear.own = Faces.own(l.pic, l.get("sex", "m"))
	return out


## Applies a battle's result to the warband. r: {won, share, fallen: {troop: n}, comps: [ids], kills}
func after_battle(r: Dictionary, foe_men: int, foe_q: float) -> Dictionary:
	var dead := 0
	var hurt := 0
	var save := 0.38 + best("heal") * 0.05
	for i in r.fallen:
		var t: Dictionary = s.troops[i]
		for n in r.fallen[i]:
			if rng.randf() < save:
				t.hurt += 1
				hurt += 1
			else:
				t.n -= 1
				dead += 1
		t.hurt = mini(t.hurt, t.n)
	for id in r.comps:
		s.comps[id].hurt = rng.randf_range(4, 14)
		speak(id, "hurt", 0.0)
	var worth: float = foe_men * foe_q
	s.fights = s.get("fights", 0) + 1
	if r.won:
		var xp := worth * 9.0 / maxf(1.0, men())
		for t in s.troops:
			t.xp += t.n * xp * (1.25 if good("turks") else 1.0)
		add_renown(clampf(worth / 9.0 * clampf(worth / maxf(power(), 1.0), 0.4, 2.0), 1, 45))
		s.morale = minf(100, s.morale + 8)
		deed("battle", 1 + worth / 60.0)
	else:
		s.morale = maxf(0, s.morale + warmth(-14.0))
	add_xp(worth * (0.9 if r.won else 0.3) + r.get("kills", 0) * 5.0)
	tidy()
	return {dead = dead, hurt = hurt, powder = burn_powder(r.has("kills"))}


## Settles a fight without the 3D battle.
func quick_fight(foe_men: int, foe_q: float, away := false) -> Dictionary:
	var mine := power() * (0.85 if away else 1.0) * rng.randf_range(0.85, 1.15)
	var his := foe_men * foe_q * rng.randf_range(0.85, 1.15)
	var won := mine > his
	var hurt := clampf((his / maxf(mine, 0.1)) * 0.55, 0.05, 0.9) if won else rng.randf_range(0.6, 0.9)
	var fallen := {}
	for i in s.troops.size():
		var t: Dictionary = s.troops[i]
		var n := 0
		for k in t.n - t.hurt:
			n += int(rng.randf() < hurt * [1.0, 0.9, 0.8, 0.7, 0.58, 0.46][t.t])
		if n:
			fallen[i] = n
	var down: Array = with_me().filter(func(id): return s.comps[id].hurt <= 0 and rng.randf() < hurt * 0.4)
	return {won = won, fallen = fallen, comps = down, kills = 0}


## Beaten: the winners take what they like and leave you by the road.
func robbed() -> void:
	s.money = int(s.money * 0.45)
	for g in s.goods.keys():
		s.goods[g] = int(s.goods[g] / 3.0)
		if s.goods[g] == 0:
			s.goods.erase(g)
	s.hp = 25.0
	s.renown = maxf(0, s.renown - 3)
	s.path = []
	s.hunt = -1


func beaten_party(p: Dictionary) -> int:
	Crowns.beaten(self, p)
	var loot := int(p.men * p.q * rng.randf_range(3.0, 6.0))
	if p.has("far"):
		loot = Abroad.plunder(self, p)
		stand("banjaras", -8)
		stand("khatris", -8)
		like_realm(p.realm, -25)
		deed("cruelty", 2)
	elif p.kind == "caravan":
		loot = 40
		var n := mini(rng.randi_range(3, 6), maxi(0, load_max() - load_now()))
		if n > 0:
			s.goods[p.good] = s.goods.get(p.good, 0) + n
		stand("banjaras", -6)
		stand("khatris", -4)
		like_realm(p.realm, -12)
		deed("cruelty", 2)
	elif p.kind == "lord":
		var st: Dictionary = s.lords[p.lord]
		st.party = -1
		st.men = 5
		st.wait = 30
		like_lord(p.lord, -12)
		like_realm(p.realm, -6)
		if my_realm() != "":
			for r in data.realms:
				if at_war(r, p.realm):
					like_realm(r, 6)
		if rng.randf() < 0.45:
			st.held = "you"
			news.append({kind = "captive", id = p.lord})
	else:
		for r in s.cities:
			if data.cities[r].at.distance_to(p.pos) < 70:
				s.cities[r].rel += 2
				like_realm(s.cities[r].realm, 1)
		deed("justice", 1)
		for q in s.quests.duplicate():
			if q.get("gang", -1) == p.id and q.has("who"):
				tell("%s: %s" % [person(q.who).name.split(" ")[0], promise_kept(q)], true)
			elif q.kind == "bandits" and not q.get("done", false) and (q.gang == p.id if q.has("gang") else p.pos.distance_to(q.pos) < 90):
				finished(q)
	p.men = 0
	s.money += loot
	return loot


## Runs a list of effects such as "money -20, samaj jats 4, morale 5".
func effects(text: String) -> void:
	for part in text.split(",", false):
		var w := part.strip_edges().split(" ", false)
		if w.size() < 2:
			continue
		match w[0]:
			"money": s.money = maxi(0, s.money + int(w[1]))
			"renown": add_renown(float(w[1]))
			"morale": s.morale = clampf(s.morale + float(w[1]), 0, 100)
			"food": s.larder = s.get("larder", 0.0) + float(w[1]) * 3
			"men":
				if int(w[1]) < 0:
					lose_men(-int(w[1]))
				else:
					add_men(realm_culture(s.cities[near_city()].realm), 0, int(w[1]))
			"samaj": stand(w[1], float(w[2]))
			"deed": deed(w[1], float(w[2]))
			"standing": Reign.add(self, float(w[1]))
			"skill": s.skill[w[1]] = clampi(s.skill[w[1]] + int(w[2]), 0, 10)
			"lord": like_lord(w[1], float(w[2]))
			"realm":
				like_realm(w[1], float(w[2]))
			"comp": s.comps[w[1]].like = clampf(s.comps[w[1]].like + float(w[2]), -100, 100)
			"kin": s.kin[w[1]].love = clampf(s.kin[w[1]].love + float(w[2]), -50, 100)
			"give": Story.give(self, w[1])
			"become" when not has_past(w[1]):
				var tag: String = {hearts = "gallants" if s.me.sex == "f" else "ladies"}.get(w[1], w[1])
				s.me.get_or_add("story", []).append(tag)
				effects(Story.find(tag).does)
				tell("Something new about you: %s. It's on your page, under Your past." % Story.find(tag).title.to_lower(), true)
			"health": s.body = clampf(s.get("body", 0.0) + float(w[1]), -40, 40)
			"wealth":      # wealth 5, or wealth delhi 5: a town, a village, or wherever you are
				var place: String = w[1] if w.size() > 2 else (s.at if s.at != "" else near_city())
				if place in ["land", "city"]: place = Estate.first(self, place)
				if place == "": continue
				var st: Dictionary = s.cities[place] if s.cities.has(place) else s.villages[place]
				st.wealth = clampf(st.wealth + float(w[-1]), 0, 100)
			"powder": s.powder = clampi(s.powder + int(w[1]), 0, 200)
			"garrison": s.cities[w[1]].garrison = clampi(s.cities[w[1]].garrison + int(w[2]), 15, 900)
			"war":
				if s.realms[w[1]].alive and s.realms[w[2]].alive:
					declare(w[1], w[2])
			"peace" when at_war(w[1], w[2]):
				s.wars.erase(pair(w[1], w[2]))
				s.truce[pair(w[1], w[2])] = s.day + 200
				tell("%s and %s have made peace." % [cap(realm_name(w[1])), realm_name(w[2])], true)
			"wage": s.wage = s.get("wage", 0.0) + float(w[1])
			"heal": s.mend = s.get("mend", 0.0) + float(w[1])
			"wait": s.wait_until = s.day + float(w[1])
			"goods":
				s.goods[w[1]] = maxi(0, s.goods.get(w[1], 0) + int(w[2]))
				if s.goods[w[1]] == 0:
					s.goods.erase(w[1])


## The next meeting of a village's own story, or nothing. It takes a while between them.
func tale(id: String) -> Dictionary:
	var had: Dictionary = s.villages[id].get_or_add("tale", {step = 0, path = "", day = -99.0})
	if had.step >= 3 or had.step > 0 and s.day - had.day < 12.0:
		return {}
	var which := "%s/%d" % [id, had.step + 1]      # some third meetings are the same whichever way you got there
	return data.tales.get(which, data.tales.get(which + had.path, {}))


func tale_told(id: String, does: String) -> void:
	var had: Dictionary = s.villages[id].tale
	had.step += 1
	had.day = s.day
	for part in does.split(",", false):
		var a := part.strip_edges().split(" ", false)
		if a.size() == 2 and a[0] == "path":
			had.path = a[1]
	s.villages[id].rel += 4
	effects(does)


func near_city() -> String:
	var best_c := "delhi"
	var d := INF
	for c in data.cities:
		if data.cities[c].at.distance_to(s.pos) < d:
			d = data.cities[c].at.distance_to(s.pos)
			best_c = c
	return best_c


# --- Saving ----------------------------------------------------------------

func save(path: String) -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_var({version = 2, s = s})
	return true


## Saves from before a lord or a relative was written don't know them yet.
func _catch_up() -> void:
	var new: Array = data.cities.keys().filter(func(c): return not s.cities.has(c))
	_places()
	Estate.catch_up(self)
	Abroad.catch_up(self)
	if not new.is_empty():      # a save from before 2.0
		tell("News from the edges of the map: %s. They were always there. You'd only to look." % list(new.map(func(c): return data.cities[c].name)), true)
	if not s.has("line"):      # a save from before 1.9: the men become what they'd have been
		s.line = {}
		s.powder = 0
		s.cannon = 0
		s.quarters = {}
		var old: Array = s.troops
		s.troops = []
		for t in old:
			add_unit(Army.was(t.c, t.t), t.n, t.xp, t.hurt)
	if s.get("heard") is Array:      # street talk and news of lords once shared this name
		s.street_heard = s.heard
		s.erase("heard")
	if not s.has("heard"):      # a save from before 1.8
		s.heard = {}
		if s.own != "" and s.get("home", "") == "":
			for c in s.cities:
				if s.cities[c].realm == "mine" and (s.get("home", "") == "" or float(data.cities[c].people) > float(data.cities[s.home].people)):
					s.home = c
		for q in s.quests:
			if q.get("done", false):
				q.until = s.day + 365.0
		# What you'd learnt counts on the new curve too, but for four levels at most
		s.xp = clampf(s.xp, xp_for(s.level), xp_for(s.level + 4))
		add_xp(0.0)
	for id in data.samaj:
		if not s.samaj.has(id):
			s.samaj[id] = int(data.samaj[id].start)


func restore(path: String) -> bool:
	load_data()
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return false
	var d = f.get_var()
	if not d is Dictionary or d.get("version") != 2:
		return false
	s = d.s
	_met.clear()
	_catch_up()
	rng.randomize()
	return true
