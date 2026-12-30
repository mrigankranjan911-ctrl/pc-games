class_name Sim
extends RefCounted
## The whole game with no screen. All state is in S (plain data), so saving is one line.

const MONTHS := ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]
const SKILLS := ["mar", "dip", "ste", "int", "lrn"]
const SKILL_NAME := {"mar": "War", "dip": "Charm", "ste": "Rule", "int": "Cunning", "lrn": "Learning"}
const STARTS := {
	"T": {"prov": "sambhal", "over": "mughal", "group": "turani", "faith": "M", "name": "Mirza Aslan", "house": "Barlas", "title": "Beg", "minor": "player_t",
		"line": "A Turani beg. You rode with Babur at Panipat, and he's given you Sambhal, which you have to go and take."},
	"R": {"prov": "narwar", "over": "mewar", "group": "rajput", "faith": "H", "name": "Prithvi Singh", "house": "Kachhwaha", "title": "Thakur", "minor": "player_r",
		"line": "A Rajput thakur. You hold Narwar's great rock for Rana Sanga, who has eighty wounds and thinks you're young."},
	"A": {"prov": "ghazipur", "over": "lohani", "group": "afghan", "faith": "M", "name": "Asad Khan", "house": "Lodi", "title": "Khan", "minor": "player_a",
		"line": "An Afghan amir. The Lodis are finished, everybody says so, and you're holding Ghazipur and looking at the map."},
}
const TRAIT_FX := {"loyal": 18, "ambitious": -10, "greedy": -5, "deceitful": -6, "kind": 4, "honest": 4, "vengeful": -3, "jealous": -5, "humble": 5, "proud": -3}

var S := {}
var rng := RandomNumberGenerator.new()
var war: War
var plot: Plots
var ev: Events
var career: Career
var emp: Empire
var fxm := {}  # summed effects of laws and technology


func _init() -> void:
	Data.load_all()
	war = War.new(self)
	plot = Plots.new(self)
	ev = Events.new(self)
	career = Career.new(self)
	emp = Empire.new(self)


# ------------------------------------------------------------ helpers

func me() -> Dictionary: return S.C[S.me]
func ch(id: String) -> Dictionary: return S.C.get(id, {})
func pr(id: String) -> Dictionary: return S.P[id]
func mine() -> Array: return S.P.keys().filter(func(p): return S.P[p].owner == "me")
func owned(r: String) -> Array: return S.P.keys().filter(func(p): return S.P[p].owner == r)
func roll(pct: float) -> bool: return rng.randf() * 100.0 < pct
func pick(a: Array): return a[rng.randi() % a.size()] if a.size() else null
func mod(k: String, base := 0.0) -> float: return fxm.get(k, base)
func age(c: Dictionary) -> int: return int((S.t - c.born) / 12.0)
func year() -> int: return S.get("y0", 1526) + int((S.t + 5) / 12.0)
func month() -> int: return int(S.t + 5) % 12
func date() -> String: return "%s %d" % [MONTHS[month()], year()]
func alive(id: String) -> bool: return S.C.has(id) and S.C[id].alive
func realm_name(r: String) -> String: return S.R[r].name if S.R.has(r) else "nobody"


## Iqbal is hard to add to when you already have plenty.
func shine(v: float) -> void:
	S.iqbal = clampf(S.iqbal + (v * clampf(1.25 - S.iqbal / 100.0, .15, 1.0) if v > 0 else v), 0, 100)


func note(t: String, kind := "") -> void:
	S.log.push_front({"t": S.t, "d": "%s %d" % [MONTHS[month()].left(3), year()], "s": t, "k": kind})
	if S.log.size() > 160:
		S.log.pop_back()


func title() -> String:
	var n := mine().size()
	var m: bool = me().faith == "M"
	if career.on(): return career.rank_name()
	if S.flags.has("samrat"): return "Samrat Chakravartin"
	if S.flags.has("crowned") and n >= 6: return "Padshah" if m else "Maharajadhiraja"
	if n >= 25: return "Padshah" if m else "Maharajadhiraja"
	if n >= 12: return "Sultan" if m else "Maharaja"
	if n >= 5: return "Amir" if m else "Raja"
	return STARTS[S.start].title if STARTS.has(S.start) else ("Khan" if m else "Thakur")


func stage() -> String:
	var n := mine().size()
	if career.on(): return "Regent" if S.career.regent else ("Diwan" if S.career.rank == 4 else "In service")
	if S.flags.has("samrat"): return "Chakravartin"
	if S.throne.size() and S.wars.has(S.throne.r): return "War for the throne"
	if S.flags.has("crowned"): return "Emperor"
	return "Rise" if n < 5 else ("Climb" if n < 12 else "Rule")


func court() -> Array:
	return S.C.keys().filter(func(c): return S.C[c].alive and S.C[c].at == "court" and c != S.me and age(S.C[c]) >= 18)


func wives() -> Array:
	return court().filter(func(c): return S.C[c].get("wife", false))


func can_serve(c: Dictionary, land := false) -> bool:
	if c.sex == "m": return true
	return mod("women") >= (2.0 if land else 1.0)


func holder_of(c: String) -> Array:
	return S.P.keys().filter(func(p): return S.P[p].owner == "me" and S.P[p].holder == c)


# ------------------------------------------------------------ setup

func new_game(start: String, name := "", mode := "Normal", seed := 0, points := {}, who := {}) -> void:
	if seed: rng.seed = seed
	else: rng.randomize()
	var st: Dictionary = who if who.size() else STARTS[start]
	S = {"v": 2, "y0": 1526, "career": {}, "friend": "", "landed": 0, "birth": 8, "jati": "", "t": 0, "start": start, "mode": mode, "me": "you", "heir": "", "P": {}, "R": {}, "C": {}, "gold": 16.0, "debt": 0.0, "iqbal": 25.0,
		"law": {}, "law_wait": 0, "tech": [], "tprog": {}, "focus": "composite", "mood": {}, "flags": {}, "log": [], "queue": [], "later": [], "plots": [], "schemes": [],
		"wars": {}, "truce": {}, "battle": {}, "host": {}, "pool": {}, "harvest": 1.0, "sky": "", "taster": false, "guard": false, "seen": {}, "lastcat": "",
		"over": st.over, "vassals": [], "claims": [], "evidence": {}, "dead": {}, "reigns": [], "kills": 0, "wins": 0, "cards": 0, "mercy": 0, "honour": 0, "aiwars": [], "tyranny": 0.0, "over_op": 55.0, "dread": 0.0, "plotted": 0, "conq": 0, "spouses": 0}
	emp.start()
	for r in Data.realms:
		var d: Dictionary = Data.realms[r].duplicate()
		d.merge({"str": 0.0, "alive": true, "rel": 50.0, "born": -(d.age * 12)})
		S.R[r] = d
	for k in STARTS:
		if k != start:
			var o: Dictionary = STARTS[k]
			S.R[o.minor] = {"id": o.minor, "name": Data.provinces[o.prov].name, "col": {"T": "7fae5f", "R": "d8735f", "A": "a89f4f"}[k], "ruler": o.name + " " + o.house, "born": -30 * 12, "faith": o.faith, "group": o.group,
				"pic": {"T": "rival", "R": "jaswant", "A": "ghazi"}[k], "mar": 12, "dip": 10, "ste": 10, "int": 10, "lrn": 8, "q": .95, "aggr": 0.0, "str": 0.0, "alive": true, "rel": 50.0}
	for p in Data.provinces:
		var d: Dictionary = Data.provinces[p]
		S.P[p] = {"id": p, "owner": "me" if p == st.prov else d.realm, "occ": "", "holder": "", "farm": d.farm, "trade": d.trade, "fort": d.fort, "faith": d.faith,
			"prosp": 55.0, "control": 60.0, "unrest": 15.0, "works": [], "building": {}, "conq": -99, "siege": 0.0}
	if st.prov != "":
		S.P[st.prov].control = 78.0
		S.cap = st.prov
	for r in S.R: S.R[r].str = realm_cap(r)
	S.C.you = {"id": "you", "name": name if name != "" else st.name, "sex": "m", "born": -24 * 12, "group": st.group, "faith": st.faith, "at": "court", "role": "ruler",
		"mar": 11, "dip": 10, "ste": 9, "int": 9, "lrn": 8, "traits": ["brave"], "want": "command", "fear": "", "secret": "none", "pic": {"T": "dara", "R": "jaswant", "A": "ghazi"}.get(start, "guard"), "bio": st.line,
		"alive": true, "health": 100.0, "mods": [], "love": 0.0, "glory": 0.0, "seclevel": 0}
	for k in points: S.C.you[k] += points[k]
	if start == "C":
		_career_world(st)
		return
	for c in Data.people:
		var d: Dictionary = Data.people[c]
		if d.start == "-": S.pool[c] = true
		elif d.start == "*" or d.start == start: add_person(c)
	S.heir = {"T": "zafar", "R": "veeram", "A": "daud"}[start]
	S.C[S.heir].kin = "brother"
	for g in Data.GROUPS: S.mood[g] = 50.0
	S.mood[st.group] = 62.0
	for cat in Data.laws: S.law[cat] = Data.laws[cat].keys()[1] if cat == "land" else Data.laws[cat].keys()[0]
	S.office = {"general": "", "diwan": "todar", "spymaster": "itibar", "envoy": "", "scholar": ""}
	for c in S.C:
		if S.C[c].role == "general": S.office.general = c
	S.office.scholar = "pandit" if st.faith == "H" else "nizamud"
	S.host = {"up": false, "at": S.cap, "path": [], "horse": 900, "foot": 1300, "guns": 0, "eleph": 6, "levy": 0.0, "morale": 75.0, "leader": "you", "siege": ""}
	recalc()
	note("You are %s of %s." % [title(), Data.provinces[S.cap].name], "good")
	S.queue.append({"ev": "opening_" + start, "cast": {}, "p": S.cap, "r": st.over})


## Start with nothing: a servant at one of five courts, in June 1522, aged eighteen.
func new_career(origin: String, court_id: String, name := "", mode := "Normal", seed := 0, points := {}, pic := "") -> void:
	var o: Dictionary = Career.ORIGIN[origin]
	new_game("C", name, mode, seed, points, {"prov": "", "over": "", "group": o.group, "faith": o.faith, "name": o.name, "house": "", "title": "", "minor": "", "line": o.line,
		"origin": origin, "court": court_id, "pic": pic if pic != "" else o.pics[0]})


func _career_world(st: Dictionary) -> void:
	var o: Dictionary = Career.ORIGIN[st.origin]
	var c: Dictionary = Career.COURT[st.court]
	S.y0 = 1522
	S.birth = o.birth
	S.jati = o.jati
	var y: Dictionary = S.C.you
	y.born = -18 * 12
	y.pic = st.pic
	y.traits = o.traits.duplicate()
	y.bio = o.line
	for k in SKILLS: y[k] = y[k] - 1 + o.sk.get(k, 0)
	# 1522: the Lodis still have Delhi, and Babur's still in Kabul
	for p in ["delhi", "agra", "sambhal", "gwalior", "kannauj", "awadh", "jaunpur", "kara", "bayana", "kalpi", "mewat", "lahore", "sirhind", "ghazipur"]: S.P[p].owner = "lodi"
	S.P.narwar.owner = "mewar"
	for r in S.R:
		S.R[r].born += 48
		S.R[r].str = realm_cap(r)
	for id in Data.people:
		var d: Dictionary = Data.people[id]
		if d.start == "-": S.pool[id] = true
		elif d.start == "*" and not (id == "nizamud" and S.R[st.court].faith == "H") or c.cast != "" and d.start == c.cast and not d.role in ["general", "brother"]: add_person(id)
	for id in S.C:
		if id != "you": S.C[id].role = "noble" if S.C[id].role in ["diwan", "spymaster"] else S.C[id].role
	var cult: String = {"bengal": "bengali", "vijaya": "telugu"}.get(st.court, Data.group_of(S.R[st.court].group))
	for i in (6 if c.cast == "" else 3): make_person(Data.group_of(cult), "f" if i == 2 else "m", rng.randi_range(22, 44), cult)
	var f := make_person("hindustani", "m", 20)
	S.friend = f
	S.C[f].merge({"traits": ["loyal", "brave", "merry"], "want": "command", "fear": "being left behind", "secret": "none", "pic": "guard" if st.pic != "guard" else "moti", "mar": 13, "dip": 11, "bio": "You met in the rain on the first day, outside the same shut gate. He had half a melon."}, true)
	var b := make_person(st.group, "m", 20)
	S.C[b].merge({"kin": "brother", "role": "brother", "faith": st.faith, "want": "command", "fear": "being forgotten", "traits": ["brave", "ambitious", "merry"], "bio": "Your cousin. He came along because you were going. He's keeping count of who's paid for dinner."}, true)
	S.heir = b
	# three women of about your own age are at court from the first day
	var young: Array = S.pool.keys().filter(func(x): return Data.people[x].sex == "f" and Data.people[x].age <= 24)
	for i in 3:
		var w: String = pick(young)
		young.erase(w)
		add_person(w)
	for g in Data.GROUPS: S.mood[g] = 50.0
	S.mood[st.group] = 58.0
	for cat in Data.laws: S.law[cat] = Data.laws[cat].keys()[1] if cat == "land" else Data.laws[cat].keys()[0]
	S.office = {"general": "", "diwan": "", "spymaster": "", "envoy": "", "scholar": ""}
	S.host = {"up": false, "at": c.cap, "path": [], "horse": 0, "foot": 0, "guns": 0, "eleph": 0, "levy": 0.0, "morale": 75.0, "leader": "you", "siege": ""}
	career.begin(st.origin, st.court)
	recalc()
	note("You've come to %s with nothing." % c.n)


func add_person(c: String) -> void:
	var d: Dictionary = Data.people[c].duplicate(true)
	# whoever turns up late in your life has been living too
	if d.sex == "f" and d.start == "-" and S.C.has(S.me): d.age = maxi(d.age, mini(age(me()) - rng.randi_range(3, 9), 42))
	d.merge({"born": S.t - d.age * 12 - rng.randi() % 12, "at": "court", "alive": true, "health": 95.0, "mods": [], "love": 0.0, "glory": 0.0, "seclevel": 0, "since": S.t})
	S.C[c] = d
	S.pool.erase(c)


## A new courtier for when the written cast has run out.
func make_person(group: String, sex := "m", a := 28, culture := "") -> String:
	var id := "x%d" % (S.C.size() + 1)
	var pics := {"turani": ["qaravul", "rival", "murad", "barha"], "irani": ["asad", "dara", "jafar", "salih"], "afghan": ["haidar", "barha", "ghazi", "daulat"],
		"rajput": ["ramsingh", "jaswant", "bahadur", "chandarbhan"], "hindustani": ["clerk", "ilyas", "guard", "raghunath"]}
	var ladies := {"turani": ["gulchehra", "nasrin"], "irani": ["shirin", "yasaman"], "afghan": ["noor_l"], "rajput": ["hansa", "kesar", "rupmati"], "hindustani": ["zohra", "aparna", "janaki"]}
	var pool := ["brave", "craven", "loyal", "ambitious", "greedy", "kind", "deceitful", "honest", "pious", "worldly", "proud", "humble", "vengeful", "merry", "clever"]
	var t := []
	while t.size() < 3:
		var x: String = pick(pool)
		if not x in t and not (x == "craven" and "brave" in t) and not (x == "brave" and "craven" in t) and not (x == "honest" and "deceitful" in t) and not (x == "deceitful" and "honest" in t): t.append(x)
	var surname: String = {"turani": " Beg", "irani": " Mirza", "afghan": " Khan", "rajput": " Singh", "hindustani": ""}[group] if sex == "m" else {"rajput": " Kanwar", "hindustani": ""}.get(group, " Begum")
	var south: bool = culture in ["telugu", "kannada", "tamil", "malayali"]
	var east: bool = culture in ["bengali", "odia", "assamese"]
	var from: String = "south" if south else ("bengali" if east else ("deccani" if culture == "deccani" else group))
	if from != group:
		surname = ""
		pics[group] = {"south": ["vishwanath", "jagannath", "ratnakar", "kavindra"], "bengali": ["shuja", "jagannath", "harinath", "nizam"], "deccani": ["shivaji", "asad", "bahadur", "haidar"]}[from]
		ladies[group] = {"south": ["kamakshi", "ponni", "lalitha"], "bengali": ["madhabi", "meghna", "aparna"], "deccani": ["ahilya", "sumati"]}[from]
	S.C[id] = {"id": id, "name": pick(Data.names[from][sex]) + surname, "sex": sex, "born": S.t - a * 12, "group": group, "faith": "H" if group in ["rajput"] else "M", "at": "court", "role": "noble",
		"mar": rng.randi_range(5, 16), "dip": rng.randi_range(5, 16), "ste": rng.randi_range(5, 16), "int": rng.randi_range(5, 16), "lrn": rng.randi_range(4, 15),
		"traits": t, "want": pick(["land", "command", "gold", "office", "fame", "peace"]), "fear": "being passed over", "secret": pick(["none", "none", "debt", "thief", "lover", "spy"]),
		"pic": pick(pics[group] if sex == "m" else ladies[group]), "bio": "One of the many who come to a rising court to see how high it goes.", "alive": true, "health": 95.0, "mods": [], "love": 0.0, "glory": 0.0, "seclevel": 0, "since": S.t}
	if group == "hindustani" and sex == "m" and roll(50): S.C[id].faith = "H"
	if from in ["south", "deccani"]: S.C[id].faith = "H"
	return id


func recalc() -> void:
	fxm = {}
	var mult := {"land": 1, "trade": 1, "levy": 1, "upkeep": 1, "footup": 1, "siege": 1, "build": 1}
	var all := []
	for cat in S.law: all.append(Data.laws[cat][S.law[cat]].fx)
	for t in S.tech: all.append(Data.techs[t].fx)
	all.append_array(emp.effects())
	for f in all:
		for k in f:
			if mult.has(k): fxm[k] = fxm.get(k, 1.0) * f[k]
			else: fxm[k] = fxm.get(k, 0.0) + f[k]


# ------------------------------------------------------------ people

## Every reason a person has for what they think of you.
func reasons(id: String) -> Array:
	var c := ch(id)
	var out := [["First impressions", 40]]
	out.append(["Your charm", roundi((me().dip - 9) * 1.5)])
	out.append(["Your Iqbal", roundi((S.iqbal - 35) * .2)])
	out.append(["Mood of the " + Data.GROUP_NAME[c.group], roundi((S.mood[c.group] - 50) * .35)])
	for t in c.traits:
		if TRAIT_FX.has(t): out.append(["%s by nature" % t.capitalize(), TRAIT_FX[t]])
	if S.office.values().has(id): out.append(["Holds an office", 8 + (6 if c.want == "office" else 0)])
	var land := holder_of(id)
	if land.size(): out.append(["Holds " + Data.provinces[land[0]].name, 10 + (8 if c.want == "land" else 0)])
	elif c.want == "land" and mine().size() >= 3 and c.sex == "m": out.append(["Wants land and has none", -4 - mini(12, int((S.t - c.get("since", 0)) / 10.0))])
	if c.want == "command":
		if S.host.leader == id: out.append(["Commands the host", 14])
		elif S.office.general != id and mine().size() >= 3: out.append(["Wants a command", -7])
	if c.get("kin", "") != "": out.append(["Your own blood", 6])
	if c.love != 0.0: out.append(["Love" if c.love > 0 else "Bitterness", roundi(c.love * .35)])
	if c.get("wife", false) and wives().size() > 1: out.append(["Shares you with %s" % ("another wife" if wives().size() == 2 else "others"), -5 * (wives().size() - 1) - (6 if "jealous" in c.traits else 0)])
	if mine().size() >= 5: out.append(["Your right to rule", roundi((emp.right() - 50) * .22)])
	if S.tyranny > 1: out.append(["Your tyranny", -roundi(S.tyranny)])
	if S.mercy and "kind" in c.traits: out.append(["Your mercy", S.mercy * 3])
	if S.honour: out.append(["Your word", clampi(S.honour * 2, -12, 10)])
	if c.get("hold", false): out.append(["You know the secret", 12])
	for m in c.mods: out.append([m.t, roundi(m.v)])
	return out.filter(func(r): return r[1] != 0)


func opinion(id: String) -> int:
	var t := 0
	for r in reasons(id): t += int(r[1])
	return clampi(t, 0, 100)


func add_mod(id: String, text: String, v: float, months := 48) -> void:
	if not S.C.has(id) or id == S.me: return
	for m in S.C[id].mods:
		if m.t == text:
			m.v = clampf(m.v + v, -60, 60)
			return
	S.C[id].mods.append({"t": text, "v": v, "d": absf(v) / months})


func power(id: String) -> float:
	var c := ch(id)
	var p: float = 4.0 + c.glory * .4
	for q in holder_of(id): p += (S.P[q].farm + S.P[q].trade) * .9
	if S.host.leader == id: p += 12
	if S.office.values().has(id): p += 6
	if c.get("kin", "") != "": p += 6
	return p


func faction_power(g: String) -> float:
	var p := 6.0
	if g in Data.NOBLES:
		for c in court():
			if S.C[c].group == g: p += power(c)
	else:
		for q in mine():
			var x: Dictionary = S.P[q]
			match g:
				"merchants": p += x.trade * .8
				"peasants": p += x.farm * .4 + x.unrest * .06
				"ulama": p += 5.0 if x.faith == "M" else 1.0
				"pandits": p += 5.0 if x.faith == "H" else 1.0
	return p


func kill(id: String, how: String) -> void:
	if not alive(id): return
	var c := ch(id)
	c.alive = false
	c.how = how
	c.died = S.t
	leave_posts(id)
	S.plots = S.plots.filter(func(p): return p.head != id)
	for p in S.plots: p.backers.erase(id)
	S.schemes = S.schemes.filter(func(s): return s.get("target", "") != id)
	if S.heir == id: S.heir = best_heir()
	note("%s is dead: %s." % [c.name, how], "bad")


func leave_posts(id: String) -> void:
	for o in S.office:
		if S.office[o] == id: S.office[o] = ""
	for p in S.P:
		if S.P[p].holder == id: S.P[p].holder = ""
	if S.host.leader == id: S.host.leader = S.me


func heirs() -> Array:
	return court().filter(func(c): return S.C[c].get("kin", "") != "" and (S.C[c].sex == "m" or mod("women") >= 2))


func best_heir() -> String:
	var h := heirs()
	if h.is_empty(): return ""
	h.sort_custom(func(a, b): return _heir_score(a) > _heir_score(b))
	return h[0]


func _heir_score(id: String) -> float:
	var c := ch(id)
	return (60.0 if c.kin == "child" else 0.0) + (age(c) if S.law.heir == "eldest" else c.mar + c.dip + c.ste) + (100.0 if S.law.heir == "named" and id == S.heir else 0.0)


## Death of the ruler. The next one takes over with halved luck and everyone's memories.
func die(cause: String, trail := []) -> void:
	if S.dead.size(): return
	if S.heir == "" or not alive(S.heir): S.heir = best_heir()
	S.dead = {"name": me().name, "title": title(), "age": age(me()), "cause": cause, "trail": trail, "prov": mine().size(), "wins": S.wins, "year": year(), "heir": S.heir, "pic": me().pic}
	S.reigns.append(S.dead.duplicate())
	me().alive = false
	S.battle = {}
	S.queue.clear()
	note("%s is dead: %s." % [me().name, cause], "bad")


func succeed() -> bool:
	var h: String = S.dead.get("heir", "")
	if h == "" or not alive(h): return false
	var old: Dictionary = me()
	leave_posts(h)
	S.me = h
	S.dead = {}
	var c := ch(h)
	c.role = "ruler"
	c.love = 0.0
	c.health = maxf(c.health, 80)
	for id in court():
		var x := ch(id)
		for m in x.mods: m.v *= .4
		x.love = 0.0
		if x.get("wife", false):
			x.erase("wife")
			x.role = "noble"
			x.widow = true
		if x.get("kin", "") == "child": x.kin = "brother" if c.get("kin", "") == "child" and x.sex == "m" else "kin"
		if x.get("kin", "") != "": add_mod(id, "It should have been me", -14 if "ambitious" in x.traits else -5, 80)
		if "loyal" in x.traits: add_mod(id, "Loyal to your house", 8, 90)
	S.iqbal = clampf(S.iqbal * .5 + c.glory * .3 + 5, 8, 60)
	S.plots.clear()
	S.schemes.clear()
	S.tyranny *= .3
	S.mercy = 0
	S.honour = 0
	S.host.leader = S.me
	S.over_op = 48.0
	S.heir = best_heir()
	for g in S.mood: S.mood[g] = lerpf(S.mood[g], 48, .5)
	recalc()
	note("%s takes the seat of %s." % [c.name, old.name], "good")
	S.birth = maxi(S.birth, 10) if S.flags.has("crowned") else S.birth
	S.right_t = -1
	if career.on():
		S.career.rank = maxi(0, S.career.rank - 1)
		S.career.merit = float(Career.NEED[S.career.rank])
		if S.career.regent: S.career.regent = 0
		S.career.end = maxi(S.career.end, S.t + 14)
		return true
	S.queue.append({"ev": "accession", "cast": {}, "p": S.cap, "r": S.over})
	return true


# ------------------------------------------------------------ money and land

func crown_limit() -> int:
	return 2 + int(me().ste / 6.0) + (1 if S.law.grant == "crown" else 0) * 3


func income(p: String) -> Dictionary:
	var x: Dictionary = S.P[p]
	var k: float = clampf(x.prosp / 60.0, .2, 1.7) * clampf(x.control / 80.0, .1, 1.1)
	if x.occ != "": k = 0
	var share: float = (1.0 - (mod("holder", .45) if x.holder != "" else 0.0)) * (1.0 - graft())
	var farm: float = x.farm
	var trade: float = x.trade
	for b in x.works:
		farm += Data.buildings[b].fx.get("farm", 0)
		trade += Data.buildings[b].fx.get("trade", 0)
	return {"land": farm * 1.5 * k * soft(mod("land", 1.0)) * share * (1.0 + _of("diwan", "ste") * .008), "trade": trade * 1.0 * k * soft(mod("trade", 1.0)) * share}


## What sticks to clerks' fingers on the way to the capital. It grows with the empire.
func graft() -> float:
	return clampf((mine().size() - 6) * .013, 0, .42) * (.7 if "chancery" in S.tech else 1.0) * (.85 if S.law.grant == "crown" else 1.0)


## Good laws, customs and charters add up, but less and less.
static func soft(x: float) -> float: return x if x < 1.25 else 1.25 + (x - 1.25) * .4


func _of(office: String, sk: String) -> float:
	var c := ch(S.office[office])
	return float(c[sk]) if c.size() else 4.0


func budget() -> Dictionary:
	var land := 0.0
	var trade := 0.0
	for p in mine():
		var i := income(p)
		land += i.land
		trade += i.trade
	var h: Dictionary = S.host
	var k: float = (1.0 if h.up else .5) * mod("upkeep", 1.0)
	var army: float = (h.horse * .00042 + h.foot * .00015 * mod("footup", 1.0) + h.guns * .03 + h.eleph * .03) * k * (1.3 if h.up else 1.0)
	var n := mine().size()
	var house: float = .12 + n * .05 + n * n * .011 + wives().size() * .06 + mod("upkeep_gold") + (.12 if S.taster else 0.0) + (.2 if S.guard else 0.0) + (.15 if "hospital" in S.tech else 0.0)
	var trib: float = .15 * land if S.over != "" else 0.0
	var vas := 0.0
	for r in S.vassals: vas += realm_cap(r) * .00022
	# a full treasury is everybody's business
	var guard: float = maxf(0, n - 5) * .16 + n * n * .004
	var leak: float = maxf(0, S.gold - 60) * .013
	var m: float = trade / 12.0 + vas - army - guard - house - leak - S.debt * .012
	return {"land": land, "trade": trade / 12.0, "army": army, "house": house, "guard": guard, "leak": leak, "tribute": trib, "vassals": vas, "interest": S.debt * .012, "month": m, "year": land - trib + m * 12.0}


func school_rate() -> float:
	var r: float = 1.5 + _of("scholar", "lrn") * .14 + me().lrn * .08
	var k: float = 1.0 + mod("research")
	for p in mine():
		if "school" in S.P[p].works: k += .12
	return r * k * (1.0 + minf(.5, mine().size() * .02))


func realm_cap(r: String) -> float:
	var t := 0.0
	for p in owned(r): t += (S.P[p].farm * 1.1 + S.P[p].trade * .5) * (105.0 if S.R[r].get("aggr", 0) == 0 else 125.0)
	return t * S.R[r].get("q", 1.0)


# ------------------------------------------------------------ the month

func busy() -> bool: return S.queue.size() > 0 or S.battle.size() > 0 or S.dead.size() > 0


func tick() -> void:
	if busy(): return
	S.t += 1
	if career.on():
		_people()
		_schemes()
		war._realms()
		if S.career.rank >= 3: plot.month()
		if not S.dead.size(): career.month()
		if career.on() and not S.dead.size() and S.queue.is_empty(): ev.month()
		return
	_sky()
	_provinces()
	_money()
	_moods()
	_people()
	_learning()
	_schemes()
	war.month()
	plot.month()
	if not S.dead.size(): emp.month()
	if not S.dead.size(): ev.month()


func _sky() -> void:
	match month():
		4:
			var x: float = rng.randf() + {"Calm": .1, "Normal": 0.0, "Wild": -.08}[S.mode]
			S.sky = "failed" if x < .1 else ("weak" if x < .27 else ("flood" if x > .93 else ("good" if x > .66 else "fair")))
			if S.sky in ["failed", "weak"]: S.queue.append({"ev": "monsoon_warning" if "stars" in S.tech or roll(75) else "monsoon_wrong", "cast": {}, "p": S.cap, "r": ""})
		8:
			S.harvest = {"failed": .45, "weak": .75, "fair": 1.0, "good": 1.25, "flood": .8, "": 1.0}[S.sky]
			if S.flags.has("grain") and S.harvest < 1: S.harvest += .15
			for p in mine():
				var x: Dictionary = S.P[p]
				var bad: float = maxf(0, 1.0 - S.harvest) * (.5 if "granary" in x.works else 1.0) * (.4 if S.flags.has("grain") else 1.0)
				x.prosp = clampf(x.prosp - bad * 45 + maxf(0, S.harvest - 1) * 16, 5, 100)
				x.unrest = clampf(x.unrest + bad * 40, 0, 100)
			S.flags.erase("grain")
			if S.sky == "failed": S.queue.append({"ev": "famine", "cast": {}, "p": _worst(), "r": ""})
			elif S.sky != "": note({"weak": "The rains were thin. The harvest will be too.", "fair": "The rains were fair.", "good": "Good rains. The granaries are full.", "flood": "The rivers rose too far, and took the low fields."}[S.sky])


func _worst() -> String:
	var m := mine()
	m.sort_custom(func(a, b): return S.P[a].unrest > S.P[b].unrest)
	return m[0] if m.size() else S.cap


## Control lost to distance, and to being too big for the clerks you have.
func far(p: String) -> float:
	return war._dist(p, S.cap) / 48.0 * (.55 if "dak" in S.tech else 1.0) * (1.0 - minf(.5, mod("speed") * .22))


func overreach() -> float:
	return maxf(0, mine().size() - 7 - me().ste * .5 - (5 if "chancery" in S.tech else 0)) * .9


func _provinces() -> void:
	var crown := mine().filter(func(p): return S.P[p].holder == "")
	var over := maxi(0, crown.size() - crown_limit())
	var reach := overreach()
	for p in mine():
		var x: Dictionary = S.P[p]
		var pop := func(key): return x.works.reduce(func(a, b): return a + Data.buildings[b].fx.get(key, 0), 0.0)
		var h := ch(x.holder)
		var ct: float = 56 + me().ste * 1.0 + mod("control") + (12 if p == S.cap else 0) - x.unrest * .3
		ct += (h.ste * .8 if h.size() else -6.0 * over)
		if S.t - x.conq < 24: ct -= 16
		ct -= far(p) + reach
		x.control = move_toward(x.control, clampf(ct, 5, 100), 3)
		var alien: float = 0.0 if Data.provinces[p].faith == me().faith else 6.0
		var ut: float = 14 + mod("unrest") + pop.call("unrest") + alien + emp.unrest_in(p) + maxf(0, 50 - x.prosp) * .5 + maxf(0, S.tyranny) * .3 - (S.mood.peasants - 50) * .3 - S.mercy * 1.5
		if S.t - x.conq < 24: ut += 24
		if h.size() and "cruel" in h.traits: ut += 8
		if h.size() and "greedy" in h.traits: ut += 5
		x.unrest = move_toward(x.unrest, clampf(ut, 0, 100), 2)
		var pt: float = 56 + mod("prosp") + pop.call("prosp") - x.unrest * .15 - (25 if x.occ != "" else 0) + (h.ste - 9 if h.size() else 0)
		x.prosp = move_toward(x.prosp, clampf(pt, 5, 100), .8)
		if mod("tradegrow") and S.t % 48 == 0 and x.trade < 12: x.trade += 1
		if x.building.size():
			x.building.left -= 1
			if x.building.left <= 0:
				var b: String = x.building.id
				x.building = {}
				x.works.append(b)
				if b == "walls": x.fort += 1
				note("%s: the %s is finished." % [Data.provinces[p].name, Data.buildings[b].name.to_lower()], "good")
		if x.unrest > 58 and roll(5) and not S.flags.has("rising"):
			S.flags.rising = S.t
			S.queue.append({"ev": "rising", "cast": {"a": x.holder} if x.holder != "" else {}, "p": p, "r": ""})
	if S.flags.has("rising") and S.t - S.flags.rising > 8: S.flags.erase("rising")


func _money() -> void:
	var b := budget()
	var d: float = b.month
	if month() in [3, 9]:
		var got: float = b.land * .5 * (S.harvest if month() == 9 else 1.0)
		var tr: float = b.tribute * .5
		d += got - tr
		note("The %s harvest: %.1f lakh in%s." % ["spring" if month() == 3 else "autumn", got, (", %.1f to %s" % [tr, realm_name(S.over)]) if tr > 0 else ""], "good")
	S.gold += d
	if S.gold < 0:
		var need: float = ceilf(-S.gold + 2)
		if S.debt + need <= credit():
			S.gold += need
			S.debt += need
			note("The chest was empty. The bankers lent %d lakh." % need, "bad")
		else:
			S.gold = 0
			S.host.morale = maxf(5, S.host.morale - 15)
			for k in ["horse", "foot"]: S.host[k] = int(S.host[k] * .9)
			S.iqbal = maxf(0, S.iqbal - 3)
			note("There's no money. Men are walking home.", "bad")
	# men drift back to a host at home
	if not S.host.up: S.host.morale = move_toward(S.host.morale, minf(100, 80 + mod("morale")), 4)


func credit() -> float:
	return roundf((8 + budget().land * .6) * clampf(S.mood.merchants / 50.0, .2, 1.6))


func _moods() -> void:
	for g in Data.GROUPS:
		var t := 50.0 + mod("m." + g)
		if g == me().group: t += 8
		if g == "ulama": t += 5 if me().faith == "M" else -10
		if g == "pandits": t += 5 if me().faith == "H" else -8
		if g in Data.NOBLES and mine().size() >= 4:
			var held := 0
			var total := 0
			for p in mine():
				if S.P[p].holder != "":
					total += 1
					if ch(S.P[p].holder).group == g: held += 1
			if total > 1: t += clampf((float(held) / total - .2) * 40, -8, 16)
		t -= S.tyranny * .5
		S.mood[g] = clampf(move_toward(S.mood[g], t, .7), 0, 100)
	S.iqbal = maxf(0, S.iqbal + (18 + minf(27, mine().size() * 1.2) - S.iqbal) * .014)
	shine(mod("iqbal"))
	S.dread = maxf(0, S.dread - .45)
	S.tyranny = maxf(0, S.tyranny - .25)
	S.law_wait = maxi(0, S.law_wait - 1)
	if S.over != "": S.over_op = move_toward(S.over_op, 52 - maxi(0, mine().size() - 2) * 6, .8)


func _people() -> void:
	for id in S.C:
		var c: Dictionary = S.C[id]
		if not c.alive or c.at == "gone": continue
		for m in c.mods: m.v = move_toward(m.v, 0, m.d)
		c.mods = c.mods.filter(func(m): return absf(m.v) > .5)
		var a := age(c)
		var top := 100.0 - maxf(0, a - 42) * 1.3
		c.health = minf(c.health + 1.5 + mod("health"), top)
		c.love = move_toward(c.love, 0, .12)
		if id == S.me:
			var d := yearly_death()
			if rng.randf() * 1200.0 < d: die("a fever, in his own bed" if c.sex == "m" else "a fever, in her own bed", ["Your physician had put the odds at %d%% for the year." % roundi(d)])
			continue
		if a > 50 and rng.randf() * 1200.0 < (a - 48) * .7: kill(id, "old age and the doctors")
		if a == 18 and c.get("kin", "") == "child" and not c.get("grown", false):
			c.grown = true
			S.queue.append({"ev": "comes_of_age", "cast": {"a": id}, "p": S.cap, "r": ""})
	for w in wives():
		var c := ch(w)
		var kids: int = S.C.values().filter(func(k): return k.get("mother", "") == w).size()
		if c.love > 0 and age(c) < 42 and kids < 4 and roll(3.2): _birth(w)
	if S.heir == "" or not alive(S.heir): S.heir = best_heir()
	# courts draw people as they rise
	var want := mini(26, 9 + mine().size())
	if career.on(): want = 18
	if court().size() < want and roll(20):
		# more women than men are written, so choose which first or the army has nobody to lead it
		var sex := "f" if roll(50) else "m"
		var a: Array = S.pool.keys().filter(func(x): return Data.people[x].sex == sex)
		var id: String
		if a.size(): 
			a.sort_custom(func(x, y): return hash(x + str(S.t)) < hash(y + str(S.t)))
			id = a[0]
			add_person(id)
		else: id = make_person(pick(Data.NOBLES), sex, rng.randi_range(22, 40))
		if career.on():
			note("%s has come to court." % ch(id).name)
			return
		S.queue.append({"ev": "arrival_f" if ch(id).sex == "f" else "arrival", "cast": {"a": id}, "p": S.cap, "r": ""})


func yearly_death() -> float:
	var c := me()
	return maxf(0, age(c) - 44) * .5 + maxf(0, 55 - c.health) * .7


func _birth(w: String) -> void:
	var sex := "m" if roll(52) else "f"
	var id := make_person(me().group, sex, 0)
	var c := ch(id)
	c.merge({"kin": "child", "mother": w, "faith": me().faith, "role": "child", "bio": "Child of %s and %s." % [me().name, ch(w).name]}, true)
	for k in SKILLS: c[k] = clampi(roundi((me()[k] + ch(w)[k]) / 2.0) + rng.randi_range(-3, 3), 3, 19)
	S.queue.append({"ev": "birth", "cast": {"a": w, "b": id}, "p": S.cap, "r": ""})


func _learning() -> void:
	if S.focus == "" or S.focus in S.tech: return
	S.tprog[S.focus] = S.tprog.get(S.focus, 0.0) + school_rate()
	if S.tprog[S.focus] >= Data.techs[S.focus].cost:
		var t: Dictionary = Data.techs[S.focus]
		S.tech.append(t.id)
		S.focus = ""
		recalc()
		S.iqbal += 3
		S.queue.append({"dyn": {"title": t.name, "img": "schoolroom", "text": "%s\n\nThere's always a price. %s" % [t.gift, t.price], "opts": [{"t": "Good. What's next?", "act": ["nop"]}]}})


func tech_open(t: String) -> bool:
	return not t in S.tech and (Data.techs[t].needs == "" or Data.techs[t].needs in S.tech)


# ------------------------------------------------------------ what the player can do. Each returns "" or why not.

func set_law(cat: String, opt: String) -> String:
	var l: Dictionary = Data.laws[cat][opt]
	if S.law[cat] == opt: return "That's already the law."
	if S.law_wait > 0: return "The court's still arguing about the last one (%d months)." % S.law_wait
	if S.iqbal < l.cost: return "You need %d Iqbal." % l.cost
	if opt == "mansab" and not "chancery" in S.tech: return "Needs the Persian Chancery."
	if opt == "guns" and not "fieldguns" in S.tech: return "Needs Field Guns."
	S.iqbal -= l.cost
	S.law[cat] = opt
	S.law_wait = 6
	recalc()
	for k in l.fx:
		if k.begins_with("m."): S.mood[k.substr(2)] = clampf(S.mood[k.substr(2)] + l.fx[k] * .35, 0, 100)
	note("New law: %s." % l.name)
	var anger := ""
	for k in l.fx:
		if k.begins_with("m.") and l.fx[k] <= -14 and k.substr(2) in Data.NOBLES + ["ulama", "pandits"]: anger = k.substr(2)
	if anger != "": S.later.append({"at": S.t + rng.randi_range(2, 5), "ev": "law_anger", "cast": {}, "g": anger, "p": S.cap, "r": ""})
	if opt == "crown":
		for p in mine():
			if S.P[p].holder != "": add_mod(S.P[p].holder, "Your clerks took his rents", -20)
	return ""


func grant(p: String, id: String) -> String:
	var c := ch(id)
	if S.P[p].owner != "me": return "It isn't yours to give."
	if id != "" and not can_serve(c, true): return "The law doesn't let women hold land."
	if S.P[p].holder == id: return ""
	if S.P[p].holder != "": add_mod(S.P[p].holder, "You took back " + Data.provinces[p].name, -26, 80)
	S.P[p].holder = id
	if id == "": return ""
	add_mod(id, "You gave %s %s" % ["her" if c.sex == "f" else "him", Data.provinces[p].name], 14 if c.want == "land" else 8, 90)
	for o in court():
		if o != id and ch(o).want == "land" and holder_of(o).is_empty(): add_mod(o, "Passed over for " + Data.provinces[p].name, -5, 30)
	note("%s now holds %s." % [c.name, Data.provinces[p].name])
	return ""


func appoint(o: String, id: String) -> String:
	if id != "" and not can_serve(ch(id)): return "The law doesn't let women hold office."
	var old: String = S.office[o]
	if old == id: return ""
	for k in S.office:
		if S.office[k] == id and id != "": S.office[k] = ""
	S.office[o] = id
	if old != "": add_mod(old, "Dismissed from office", -16, 60)
	if id != "": add_mod(id, "You gave them an office", 6, 40)
	return ""


func build(p: String, b: String) -> String:
	var d: Dictionary = Data.buildings[b]
	if S.P[p].building.size(): return "They're already building here."
	if b in S.P[p].works: return "It's already here."
	if S.P[p].works.size() >= 4: return "There's no more room."
	var cost := build_cost(b)
	if S.gold < cost: return "You need %d lakh." % cost
	S.gold -= cost
	S.P[p].building = {"id": b, "left": d.months}
	return ""


func build_cost(b: String) -> int: return roundi(Data.buildings[b].cost * mod("build", 1.0))


func gift(id: String) -> String:
	if S.gold < 4: return "You need 4 lakh."
	S.gold -= 4
	add_mod(id, "A robe of honour", 11 if ch(id).want == "gold" or "greedy" in ch(id).traits else 7, 30)
	return ""


func borrow() -> String:
	if S.debt + 10 > credit(): return "The bankers won't go that high."
	S.debt += 10
	S.gold += 10
	return ""


func repay() -> String:
	var x: float = minf(S.debt, minf(10, S.gold))
	if x <= 0: return "There's nothing to pay with."
	S.debt -= x
	S.gold -= x
	if S.debt <= 0: S.mood.merchants = minf(100, S.mood.merchants + 4)
	return ""


func set_heir(id: String) -> String:
	if S.law.heir != "named": return "The law doesn't let you choose. It's \"%s\"." % Data.laws.heir[S.law.heir].name
	S.heir = id
	add_mod(id, "You named them heir", 18, 120)
	for h in heirs():
		if h != id: add_mod(h, "Passed over for the throne", -18, 100)
	return ""


# ------------------------------------------------------------ schemes

const SCHEME := {
	"sway": {"n": "Win them over", "m": 3, "g": 2}, "court": {"n": "Court her", "m": 2, "g": 1}, "secret": {"n": "Find their secret", "m": 4, "g": 2},
	"murder": {"n": "Have them killed", "m": 7, "g": 8}, "claim": {"n": "Forge a claim", "m": 5, "g": 5}}


func scheme_chance(kind: String, target: String) -> int:
	var spy := _of("spymaster", "int")
	match kind:
		"claim": return clampi(roundi(35 + _of("envoy", "dip") * 1.5 + me().lrn * 2), 5, 95)
		"sway": return clampi(roundi(46 + (me().dip - 8) * 5 - (6 if "proud" in ch(target).traits else 0)), 10, 95)
		"court": return clampi(roundi(48 + (me().dip - 8) * 5 + ch(target).love * .3), 10, 95)
		"secret": return clampi(roundi(35 + (spy - 8) * 4 + (me().int - 8) * 3 - (ch(target).int - 10) * 3), 5, 95)
		"murder": return clampi(roundi(30 + (spy - 8) * 4 + (me().int - 8) * 3 - (ch(target).int - 10) * 3 - power(target) * .4), 5, 90)
	return 50


func scheme(kind: String, target: String) -> String:
	if S.schemes.size() >= 2: return "You can only keep two schemes going."
	for s in S.schemes:
		if s.target == target and s.kind == kind: return "That's already under way."
	if S.gold < SCHEME[kind].g: return "You need %d lakh." % SCHEME[kind].g
	if kind == "court" and not can_court(target): return "She isn't someone you can court."
	S.gold -= SCHEME[kind].g
	S.schemes.append({"kind": kind, "target": target, "left": SCHEME[kind].m, "of": SCHEME[kind].m, "p": scheme_chance(kind, target)})
	return ""


func can_court(id: String) -> bool:
	var c := ch(id)
	return c.size() > 0 and c.alive and c.sex != me().sex and c.get("kin", "") == "" and not c.get("widow", false) and age(c) >= 21 and age(me()) >= 18 and absi(age(c) - age(me())) <= 12


func _schemes() -> void:
	for s in S.schemes.duplicate():
		s.left -= 1
		if s.left > 0: continue
		S.schemes.erase(s)
		var won := roll(s.p)
		var c := ch(s.target)
		match s.kind:
			"claim":
				if won:
					S.claims.append(s.target)
					S.queue.append({"dyn": {"title": "A very old document", "img": "accounts", "text": "Your scholars have found a deed proving that %s was promised to your family two hundred years ago. The ink's nearly dry." % Data.provinces[s.target].name, "opts": [{"t": "Hang it where the envoys can see", "act": ["nop"]}]}})
				else:
					S.iqbal = maxf(0, S.iqbal - 4)
					note("The deed to %s was laughed out of the durbar. It named a king who hadn't been born." % Data.provinces[s.target].name, "bad")
			"sway":
				if won: add_mod(s.target, "Your friendship", 16, 70)
				note("%s %s." % [c.name, "has started telling people that you're friends" if won else "enjoyed the dinners, and nothing else"], "good" if won else "")
			"court": S.queue.append({"ev": ev.pool("court_yes" if won else "court_no", {"a": s.target}), "cast": {"a": s.target}, "p": S.cap, "r": ""})
			"secret":
				if won: S.queue.append(secret_card(s.target))
				else:
					if roll(40): add_mod(s.target, "You've been asking about them", -10, 30)
					note("Nobody will talk about %s. That's interesting too." % c.name)
			"murder":
				if won:
					kill(s.target, "an accident that you'd paid for")
					if roll(22): S.queue.append({"ev": "murder_known", "cast": {}, "p": S.cap, "r": "", "n": c.name})
				else: S.queue.append({"ev": "murder_failed", "cast": {"a": s.target}, "p": S.cap, "r": ""})


const SECRETS := {
	"none": "There's nothing. You've had someone go through the letters, the laundry and the cook. There's nobody quite so suspicious as an innocent person.",
	"thief": "Eleven villages pay their rent to a man who doesn't exist. He has {a.his} handwriting.",
	"spy": "A letter goes north every new moon, sewn into a saddle. It's about you. It's rather well written.",
	"lover": "There's a garden gate, and a lamp, and someone whose husband commands a thousand horse.",
	"heretic": "In a locked box, under the prayer book, there's another book. It would interest a judge.",
	"killer": "The last master of the house didn't die of fever. Two people knew. One of them drinks.",
	"debt": "{a.He} owes more than {a.he} owns, to people who don't write letters."}


func secret_card(id: String) -> Dictionary:
	var c := ch(id)
	var o := [{"t": "Tell {a.him}, privately, that you know", "act": ["hold", id], "tip": "%s won't move against you while you hold it, and won't love you for it" % c.name}, {"t": "Say nothing. Keep it", "act": ["keep", id], "tip": "+ Cunning"}]
	if c.secret == "none": o = [{"t": "Feel slightly ashamed", "act": ["nop"]}]
	elif c.secret in ["thief", "spy", "killer"]: o.append({"t": "Have {a.him} arrested for it", "act": ["arrest_for", id], "tip": "Lawful: nobody can call it tyranny"})
	c.seclevel = 1
	return {"dyn": {"title": "What %s is hiding" % c.name, "img": "act_gossip", "text": SECRETS[c.secret], "opts": o}, "cast": {"a": id}}


# ------------------------------------------------------------ actions that cards call by name

func act(a: Array) -> String:
	match a[0]:
		"nop": return ""
		"hold":
			ch(a[1]).hold = true
			add_mod(a[1], "You threatened them", -10, 40)
			return "%s goes the colour of old paper. \"Of course,\" you hear. \"Anything.\"" % ch(a[1]).name
		"keep":
			S.evidence[a[1]] = "secret"
			return "It's more useful in your pocket."
		"arrest_for":
			S.evidence[a[1]] = "secret"
			return arrest(a[1])
		"judge": return judge(a[1], a[2])
	if a[0] in ["duty", "work", "coup"]: return career.callv(a[0], a.slice(1))
	if emp.has_method(a[0]): return emp.callv(a[0], a.slice(1))
	if war.has_method(a[0]): return war.callv(a[0], a.slice(1))
	if plot.has_method(a[0]): return plot.callv(a[0], a.slice(1))
	push_error("no such action: " + str(a))
	return ""


func arrest(id: String) -> String:
	var c := ch(id)
	var just: bool = S.evidence.has(id)
	var p := 88 if holder_of(id).is_empty() else 66
	if not just:
		S.tyranny += 14
		S.mood[c.group] = maxf(0, S.mood[c.group] - 12)
	if not roll(p):
		if holder_of(id).size():
			plot.revolt(id, [])
			return "%s was warned an hour before, and rode for home. He's shut the gates." % c.name if c.sex == "m" else "%s was warned an hour before, and rode for home. She's shut the gates." % c.name
		c.at = "gone"
		leave_posts(id)
		return "%s went out of a window with a bag already packed." % c.name
	leave_posts(id)
	c.at = "jail"
	S.queue.push_front({"dyn": {"title": "%s, in chains" % c.name, "img": "prison", "text": "%s\n\n%s" % ["Everyone's read the proof. The court's quiet, and waiting to see what sort of king you are." if just else "There isn't any proof. Everyone knows it, and they're all being very careful with their faces.", "{a.He} looks at you, and not at the guards."],
		"opts": [{"t": "Death", "act": ["judge", id, "kill"], "tip": "Fear. %s" % ("Lawful" if just else "Murder with a drum")}, {"t": "Exile, tonight", "act": ["judge", id, "exile"]}, {"t": "Pardon {a.him}, in front of everyone", "act": ["judge", id, "pardon"], "tip": "Mercy. Some people never forget it, and some never forgive it"}]}, "cast": {"a": id}})
	return "Taken at breakfast, without a sound."


func judge(id: String, how: String) -> String:
	var c := ch(id)
	S.plots = S.plots.filter(func(p): return p.head != id)
	match how:
		"kill":
			S.mercy -= 1
			kill(id, "beheaded on your order")
			for o in court():
				if ch(o).group == c.group: add_mod(o, "You executed " + c.name, -8 if S.evidence.has(id) else -18, 60)
			S.iqbal += 2
			return "It's quick. Afterwards the court talks about the weather, all of it, all at once."
		"exile":
			c.at = "gone"
			return "By morning there's only the rug. Exiles write letters, though."
		"pardon":
			c.at = "court"
			S.mercy += 1
			S.iqbal += 3
			add_mod(id, "You spared their life", -20 if "proud" in c.traits and "vengeful" in c.traits else 34, 140)
			return "You cut the rope yourself. %s" % ("The eyes don't thank you." if "vengeful" in c.traits else "Nobody in the hall breathes for a moment. Then everybody does.")
	return ""


func propose(id: String, kind: String) -> String:
	var c := ch(id)
	if not can_court(id): return "That can't be."
	if c.get("wife", false) or c.get(kind if kind == "marry" else "lover", false): return "She already is."
	if c.get("asked", -9) > S.t - 4: return "You asked her a moment ago. Give her a few months."
	c.asked = S.t
	var need := 35 if kind == "marry" else 45
	if kind == "marry" and wives().size() >= 4: return "The law, and good sense, stop at four."
	if c.love < need:
		c.love -= 6
		return "%s laughs, not unkindly. \"Ask me when you know me.\"" % short(c.name)
	if kind == "marry":
		if S.gold < 6: return "A wedding needs 6 lakh."
		S.gold -= 6
		c.wife = true
		c.erase("lover")
		c.love += 10
		S.iqbal += 6
		S.mood[c.group] = minf(100, S.mood[c.group] + 10)
		for w in wives():
			if w != id: ch(w).love -= 14
		S.queue.append({"ev": "wedding", "cast": {"a": id}, "p": S.cap, "r": ""})
	else:
		c.lover = true
		c.love += 8
		S.queue.append({"ev": "lovers", "cast": {"a": id}, "p": S.cap, "r": ""})
	return ""


func save_data() -> Dictionary: return {"S": S, "rng": rng.state, "seed": rng.seed}


func load_data(d: Dictionary) -> void:
	S = d.S
	# a game begun in an older version meets the people written since
	for c in Data.people:
		if Data.people[c].start == "-" and not S.C.has(c) and not S.pool.has(c): S.pool[c] = true
	rng.seed = d.seed
	rng.state = d.rng
	recalc()


## "Mir Hasan Tabrizi" is Mir Hasan. "Zafar Mirza" is Zafar.
static func short(n: String) -> String:
	var a := n.split(" ")
	return " ".join(a.slice(0, 2)) if a[0] in ["Mir", "Mirza", "Lala", "Mulla", "Raja", "Rana", "Rai", "Rao", "Shaikh", "Sheikh", "Sayyid", "Khwaja", "Bibi", "Kunwar", "Amir", "Malik", "Rani", "Pandit", "Hakim", "Seth", "Ustad", "Qazi", "Maulana", "Shah", "Bhai", "Thakur"] else a[0]
