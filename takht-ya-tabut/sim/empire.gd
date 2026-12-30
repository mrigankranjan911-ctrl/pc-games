class_name Empire
extends RefCounted
## What makes ruling feel like ruling: the right to rule, faiths, communities, customs, edicts, wonders,
## the royal horse and the seven jewels of a Chakravartin.

var g: Sim
const JEWEL := {"wheel": "The Wheel", "elephant": "The Elephant", "horse": "The Horse", "gem": "The Gem", "queen": "The Queen", "treasurer": "The Treasurer", "heir": "The Adviser"}
const JEWEL_TEXT := {"wheel": "The wheel rolls to the four seas, and nobody stands in front of it.", "elephant": "White, calm, and followed by a great many others.", "horse": "It walks where it likes. Every land that it walks through is yours.",
	"gem": "It lights the camp for a mile around, so that armies think it's morning.", "queen": "She rises before you and rests after you, and she isn't afraid of you.", "treasurer": "He can see gold under the ground. Mostly he sees it in full granaries.", "heir": "The one who can do it without you."}


func _init(sim: Sim) -> void: g = sim


func start() -> void:
	var S := g.S
	S.paths = {}
	S.samaj = {}
	for k in Data.samaj: S.samaj[k] = float(Data.samaj[k].start)
	S.sanad = {}
	S.customs = []
	S.edicts = {}
	S.rested = {}
	S.wonders = []
	S.wonder = {}
	S.horse = {}
	S.net = {}
	S.throne = {}
	S.perks = []


# ------------------------------------------------------------ effects that go into Sim.recalc

func effects() -> Array:
	var S := g.S
	var out := []
	for p in S.paths:
		if S.paths[p] != "leave": out.append(Data.paths[p][S.paths[p]])
	for k in S.sanad: out.append(Data.samaj[k].charter_fx)
	for k in S.perks:
		var id: String = k.substr(1)
		out.append(Data.samaj[id].good if k[0] == "+" else Data.samaj[id].bad)
	for c in S.customs: out.append(Data.customs[c].fx)
	for e in S.edicts: out.append(Data.edicts[e].fx)
	for w in S.wonders: out.append(Data.wonders[w].fx)
	return out


func path_of(p: String) -> String:
	for k in Data.paths:
		if p in Data.paths[k].provinces: return k
	return {"M": "sunnat", "B": "sangha", "X": "cross"}.get(Data.provinces[p].faith, "vishnu")


## Extra unrest in one province from how you treat its faith and customs.
func unrest_in(p: String) -> float:
	var S := g.S
	var u := 0.0
	match S.paths.get(path_of(p), "leave"):
		"honour": u -= 8
		"press": u += 20
	if S.customs.any(func(c): return Data.provinces[p].culture in Data.customs[c].cultures): u -= 6
	return u - (right() - 50) * .12


# ------------------------------------------------------------ the right to rule

func right_reasons() -> Array:
	var S := g.S
	var o := [["You're sitting on it", 30]]
	o.append(["Your birth", int(S.get("birth", 6))])
	if S.flags.has("pedigree"): o.append(["The genealogist's scroll", 12])
	if S.flags.has("selfmade"): o.append(["You've never pretended to be anything else", 7])
	if S.flags.has("crowned"): o.append(["You were crowned", 10])
	o.append(["Years on the throne", mini(14, int((S.t - S.get("landed", 0)) / 14.0))])
	o.append(["Your Iqbal", roundi((S.iqbal - 40) * .2)])
	var priest: String = "ulama" if g.me().faith == "M" else "pandits"
	o.append(["What the %s say" % ("jurists" if priest == "ulama" else "pandits"), roundi((S.mood[priest] - 50) * .25)])
	var royal: Array = g.wives().filter(func(w): return g.ch(w).get("royal", false) or "Safavi" in g.ch(w).name or "Kachhwaha" in g.ch(w).name or "Sisodia" in g.ch(w).name or "Rathore" in g.ch(w).name)
	if royal.size(): o.append(["You married a royal house", 4 + 3 * mini(3, royal.size())])
	if S.wonders.size(): o.append(["What you've built", mini(12, S.wonders.size() * 3)])
	if S.honour: o.append(["Your word", S.honour * 2])
	if S.tyranny > 1: o.append(["Your tyranny", -roundi(S.tyranny * .5)])
	if S.throne.size() and not S.flags.has("crowned"): o.append(["The old king's son is still alive", -10])
	var n: int = jewels().filter(func(j): return j.done).size() if S.flags.has("crowned") else 0
	if n: o.append(["Jewels of the Chakravartin", n * 3])
	return o.filter(func(r): return r[1] != 0)


func right() -> int:
	if g.career.on(): return 0
	if g.S.get("right_t", -1) == g.S.t: return g.S.right_v
	g.S.right_t = g.S.t
	g.S.right_v = 50  # so that nothing below asks for itself
	g.S.right_v = clampi(right_reasons().reduce(func(a, r): return a + int(r[1]), 0), 0, 100)
	return g.S.right_v


# ------------------------------------------------------------ faiths, communities, customs

func honours_room() -> int: return 2 + (2 if g.S.law.faith == "sulh" else 0) + (1 if "translate" in g.S.tech else 0)


func set_path(k: String, how: String) -> String:
	var S := g.S
	if S.paths.get(k, "leave") == how: return ""
	if how == "honour" and S.paths.values().count("honour") >= honours_room(): return "You can honour %d at a time. More would mean nothing. (Peace with all allows two more.)" % honours_room()
	var cost: int = {"honour": 10, "press": 12, "leave": 4}[how]
	if S.iqbal < cost: return "You need %d Iqbal." % cost
	S.iqbal -= cost
	S.paths[k] = how
	if how == "press": S.tyranny += 6
	g.recalc()
	g.note({"honour": "You've honoured %s.", "press": "You've turned against %s.", "leave": "You've left %s to themselves."}[how] % _low(Data.paths[k].name), "bad" if how == "press" else "")
	return ""


func _low(s: String) -> String: return s[0].to_lower() + s.substr(1) if s.begins_with("The ") else s


func charter(k: String) -> String:
	var S := g.S
	var d: Dictionary = Data.samaj[k]
	if S.sanad.has(k): return "They have it already."
	if S.gold < d.gold: return "You need %d lakh." % d.gold
	if S.iqbal < d.iqbal: return "You need %d Iqbal." % d.iqbal
	S.gold -= d.gold
	S.iqbal -= d.iqbal
	S.sanad[k] = S.t
	S.samaj[k] = minf(100, S.samaj[k] + 14)
	S.samaj[d.rival] = maxf(0, S.samaj[d.rival] - 12)
	g.recalc()
	g.note("A charter for the %s: %s." % [d.name if not d.name.begins_with("The ") else d.name.substr(4), d.charter.to_lower()], "good")
	return ""


func slots() -> int:
	var n := g.mine().size()
	return (1 if n >= 4 else 0) + (1 if n >= 12 else 0) + (1 if n >= 24 else 0) + (1 if n >= 40 else 0)


func custom_open(c: String) -> bool:
	return g.mine().filter(func(p): return Data.provinces[p].culture in Data.customs[c].cultures).size() >= 2 or g.me().group in Data.customs[c].cultures


func adopt(c: String) -> String:
	var S := g.S
	if c in S.customs:
		S.customs.erase(c)
		S.iqbal = maxf(0, S.iqbal - 5)
	else:
		if not custom_open(c): return "Hold two provinces of these people first."
		if S.customs.size() >= slots(): return "Your court has room for %d. It grows with the realm (4, 12, 24 and 40 provinces)." % slots()
		if S.iqbal < 10: return "You need 10 Iqbal."
		S.iqbal -= 10
		S.customs.append(c)
		g.note("The court takes up %s." % _low(Data.customs[c].name), "good")
	g.recalc()
	return ""


# ------------------------------------------------------------ edicts and wonders

func edict(e: String) -> String:
	var S := g.S
	var d: Dictionary = Data.edicts[e]
	if S.edicts.has(e): return "It's already been read out."
	if S.rested.get(e, -1) > S.t: return "Not again so soon: %d months." % (S.rested[e] - S.t)
	if S.edicts.size() >= 2: return "Two at a time. The drummers have only so many arms."
	if S.gold < d.gold: return "You need %d lakh." % d.gold
	if S.iqbal < d.iqbal: return "You need %d Iqbal." % d.iqbal
	S.gold -= d.gold
	S.iqbal -= d.iqbal
	S.edicts[e] = S.t + d.months
	S.rested[e] = S.t + d.again
	g.recalc()
	g.ev.apply(d.now, {"cast": {}, "p": S.cap, "r": ""}, d.name)
	S.queue.append({"dyn": {"title": d.name, "img": d.img, "text": d.text, "opts": [{"t": "Let it be done", "act": ["nop"]}]}, "cast": {}})
	return ""


func wonder_cost(w: String) -> int: return roundi(Data.wonders[w].cost * g.mod("build", 1.0))


func wonder_places(w: String) -> Array:
	var t: Array = Data.wonders[w].where
	return g.mine().filter(func(p): return ("any" in t or Data.provinces[p].terrain in t) and g.S.P[p].control >= 45 and g.S.P[p].occ == "")


func raise_wonder(w: String, p: String) -> String:
	var S := g.S
	if w in S.wonders: return "It's already standing."
	if S.wonder.size(): return "Your masons are busy with %s." % _low(Data.wonders[S.wonder.id].name)
	if not p in wonder_places(w): return "It can't stand there."
	if S.gold < wonder_cost(w): return "You need %d lakh." % wonder_cost(w)
	S.gold -= wonder_cost(w)
	S.wonder = {"id": w, "p": p, "left": Data.wonders[w].months}
	g.note("Twenty thousand people have come to %s with hammers." % Data.provinces[p].name, "good")
	return ""


# ------------------------------------------------------------ the royal horse

func horse_cost() -> int: return 40

func horse_ready() -> String:
	var S := g.S
	if S.horse.size(): return "It's already walking."
	if not S.flags.has("crowned"): return "Only a crowned king can send it."
	if S.flags.has("horse_done"): return "It's come home. Once is enough."
	if S.rested.get("horse", -1) > S.t: return "The priests want %d more months." % (S.rested.horse - S.t)
	if g.mine().size() < 20: return "You need twenty provinces for it to be anything but a lost horse."
	if S.gold < horse_cost(): return "You need %d lakh." % horse_cost()
	return ""


func send_horse() -> String:
	var no := horse_ready()
	if no != "": return no
	g.S.gold -= horse_cost()
	g.S.horse = {"from": g.S.t, "next": g.S.t + 2, "met": [], "bowed": 0, "refused": 0}
	g.S.queue.append({"ev": "horse_goes", "cast": {}, "p": g.S.cap, "r": ""})
	return ""


func _horse() -> void:
	var S := g.S
	var h: Dictionary = S.horse
	if h.is_empty(): return
	if S.t - h.from >= 14 or h.met.size() >= 6:
		if S.wars.size(): return  # it can't come home while somebody who stopped it is unbeaten
		S.horse = {}
		if h.bowed >= 3:
			S.flags.horse_done = S.t
			S.queue.append({"ev": "horse_home", "cast": {}, "p": S.cap, "r": ""})
		else:
			S.rested.horse = S.t + 48
			S.queue.append({"ev": "horse_lost", "cast": {}, "p": S.cap, "r": ""})
		return
	if S.t < h.next: return
	h.next = S.t + 2
	var a: Array = g.war.neighbours().filter(func(r): return not r in h.met and not r in S.vassals and not S.wars.has(r) and r != S.over)
	if a.is_empty():
		h.bowed += 1
		h.met.append("-%d" % S.t)
		return
	var r: String = g.pick(a)
	h.met.append(r)
	S.queue.append({"dyn": {"title": "The horse has crossed into %s" % S.R[r].name, "img": "horsefair", "text": "It stopped to eat somebody's barley. %s has come out in person to look at it, and at the four hundred riders standing behind it.\n\nIf he lets it pass, he's yours. If he ties it up, it's war." % S.R[r].ruler,
		"opts": [{"t": "Let him decide", "act": ["horse_meets", r], "chance": horse_chance(r), "tip": "Your strength against his, and your right to rule"}, {"t": "Lead it round by another road", "act": ["horse_round", r], "tip": "-6 Iqbal. Everyone will know"}]}, "cast": {}})


func horse_chance(r: String) -> int:
	return clampi(roundi(48 + 26 * log(maxf(.1, g.war._my_full() / maxf(1, g.war.foe_power(r)))) / log(2.0) + (right() - 50) * .5), 5, 95)


func horse_meets(r: String) -> String:
	if g.roll(horse_chance(r)):
		g.S.horse.bowed += 1
		g.S.vassals.append(r)
		g.shine(5)
		return "He bends down, and picks up its feet, one after another, to see whether it needs shoeing. It's the most graceful surrender that you've ever heard of. He'll pay tribute from today."
	g.S.horse.refused += 1
	g.war.start_war(r, false)
	return "He ties it to his own gate, with a red rope, where everyone can see."


func horse_round(_r: String) -> String:
	g.S.iqbal = maxf(0, g.S.iqbal - 6)
	return "The horse doesn't mind. Everybody else has noticed."


# ------------------------------------------------------------ the seven jewels

func under() -> Array:
	return g.S.P.keys().filter(func(p): return g.S.P[p].owner == "me" or g.S.P[p].owner in g.S.vassals)


func quarters() -> int:
	var u := under()
	var n := 0
	for test in [["kabul", "srinagar", "lahore", "peshawar", "multan"], ["hampi", "madurai", "tanjore", "mysore", "calicut", "raichur"], ["gaur", "satgaon", "sonargaon", "cuttack", "chittagong"], ["surat", "ahmedabad", "chaul", "thatta", "goa", "junagadh"]]:
		if test.any(func(p): return p in u): n += 1
	return n


## Each jewel: id, name, parts [what, have, need], done.
func jewels() -> Array:
	var S := g.S
	var m := g.mine()
	var love := 0.0
	for w in g.wives(): love = maxf(love, g.ch(w).love)
	var pros: float = m.reduce(func(a, p): return a + S.P[p].prosp, 0.0) / maxi(1, m.size())
	var low := 100.0
	for k in Data.ESTATES: low = minf(low, S.mood[k])
	var h := g.ch(S.heir)
	var parts := {
		"wheel": [["Provinces under you, vassals' too", under().size(), 48], ["Quarters of Hindustan touched", quarters(), 4]],
		"elephant": [["War elephants", S.host.eleph, 120], ["Battles won", S.wins, 25]],
		"horse": [["The royal horse has come home", 1 if S.flags.has("horse_done") else 0, 1]],
		"gem": [["Lakhs in the treasury", int(S.gold), 300], ["Wonders standing", S.wonders.size(), 3]],
		"queen": [["A wife who loves you", int(love), 60], ["Queens may sit in council (law)", 1 if g.mod("women") >= 1 else 0, 1]],
		"treasurer": [["Average prosperity", int(pros), 62], ["The least happy estate", int(low), 50]],
		"heir": [["Your heir's age", g.age(h) if h.size() else 0, 18], ["Their opinion of you", g.opinion(S.heir) if h.size() and g.alive(S.heir) else 0, 55], ["Your right to rule", right_raw(), 70]]}
	var out := []
	for k in JEWEL:
		out.append({"id": k, "name": JEWEL[k], "text": JEWEL_TEXT[k], "parts": parts[k], "won": S.get("jewels", {}).has(k), "done": S.get("jewels", {}).has(k), "now": parts[k].all(func(x): return x[1] >= x[2])})
	return out


func right_raw() -> int: return g.S.get("right_v", 50)


# ------------------------------------------------------------ the month

func month() -> void:
	var S := g.S
	# communities drift to where your laws and charters put them
	for k in S.samaj:
		var t: float = float(Data.samaj[k].start) + (24 if S.sanad.has(k) else 0) + g.mod("s." + k)
		for r in S.sanad:
			if Data.samaj[r].rival == k: t -= 12
		if S.get("jati", "") == k: t += 15
		if k == "sayyids": t += 6 if S.law.faith == "jizya" else 0
		if k == "outside": t += 6 if S.law.justice == "open" else 0
		S.samaj[k] = clampf(move_toward(S.samaj[k], t, .6), 0, 100)
	var perks := []
	if g.mine().size() >= 3:
		for k in S.samaj:
			if S.samaj[k] >= 65: perks.append("+" + k)
			elif S.samaj[k] <= 30 and (k != "outside" or g.mine().size() >= 8): perks.append("-" + k)
	var dirty: bool = perks != S.perks
	S.perks = perks
	for e in S.edicts.keys():
		if S.t >= S.edicts[e]:
			S.edicts.erase(e)
			dirty = true
	if S.wonder.size():
		if S.P[S.wonder.p].owner != "me":
			S.wonder = {}
			g.note("The masons have downed their hammers and gone home.", "bad")
		else:
			S.wonder.left -= 1
			if S.wonder.left <= 0:
				var w: String = S.wonder.id
				S.wonders.append(w)
				dirty = true
				g.shine(12)
				g.note("%s stands at %s." % [Data.wonders[w].name, Data.provinces[S.wonder.p].name], "good")
				S.queue.append({"dyn": {"title": Data.wonders[w].name, "img": Data.wonders[w].img, "text": "%s\n\nIt stands at %s. The last mason puts his mark where only the birds will see it." % [Data.wonders[w].text, Data.provinces[S.wonder.p].name], "opts": [{"t": "Walk round it alone, at dawn", "act": ["nop"], "tip": "+12 Iqbal"}]}, "cast": {}})
				S.wonder = {}
	if dirty: g.recalc()
	_throne()
	_horse()
	_jewels()
	_storm()
	# twice a year the doors open and anybody may ask
	if g.month() in [0, 6] and S.queue.is_empty() and g.mine().size() >= 6: darbar()


func _throne() -> void:
	var S := g.S
	if S.throne.size() and not S.wars.has(S.throne.r) and not S.flags.has("crowned"):
		var won: bool = g.mine().size() >= 4 and (not S.R[S.throne.r].alive or g.owned(S.throne.r).is_empty() or S.throne.r in S.vassals or g.mine().size() >= 6)
		if won and S.queue.is_empty():
			S.flags.crowned = S.t
			S.queue.append({"ev": "coronation_m" if g.me().faith == "M" else "coronation_h", "cast": {}, "p": S.cap, "r": S.throne.r})
			S.throne = {}
	elif S.throne.is_empty() and not S.flags.has("crowned") and S.over == "" and g.mine().size() >= 12 and S.queue.is_empty():
		S.flags.crowned = S.t
		S.queue.append({"ev": "coronation_m" if g.me().faith == "M" else "coronation_h", "cast": {}, "p": S.cap, "r": ""})


func _jewels() -> void:
	var S := g.S
	if not S.flags.has("crowned") or S.flags.has("samrat") or S.queue.size(): return
	if not S.has("jewels"): S.jewels = {}
	for j in jewels():
		if j.now and not j.won:
			S.jewels[j.id] = S.t
			g.note("A jewel of the Chakravartin: %s." % j.name.to_lower(), "good")
			var n: int = S.jewels.size()
			S.queue.append({"dyn": {"title": j.name, "img": {"wheel": "embassy", "elephant": "elephantfight", "horse": "horsefair", "gem": "mint", "queen": "zenana", "treasurer": "bazaar", "heir": "schoolroom"}[j.id], "text": "%s\n\nThe old books say that a king with seven jewels is a Chakravartin: one whose wheels roll everywhere. You have %d." % [j.text, n], "opts": [{"t": "Seven, then" if n == 1 else ("%d to go" % (7 - n) if n < 7 else "All of them"), "act": ["jewel_won"], "tip": "+8 Iqbal"}]}, "cast": {}})
			return
	if S.jewels.size() == 7:
		S.flags.samrat = S.t
		S.queue.append({"ev": "samrat" if S.reigns.is_empty() and S.get("patron_was", "") != "" else "samrat_heir", "cast": {}, "p": S.cap, "r": ""})


func jewel_won() -> String:
	g.shine(8)
	return ""


# ------------------------------------------------------------ the open court

func darbar() -> void:
	var a := []
	for id in Data.events:
		var e: Dictionary = Data.events[id]
		if e.cat == "darbar" and g.ev.ready(e): a.append(id)
	var n := 0
	while a.size() and n < 3:
		var id: String = g.pick(a)
		a.erase(id)
		if g.ev.fire(id): n += 1
	g.S.lastcat = ""


# ------------------------------------------------------------ the storms
# An empire that nobody can beat gets five or six of these in a lifetime. Each one sends a letter ahead.

const STORM := {
	"league": {"t": "Three ambassadors have left on the same day", "img": "embassy", "warn": "Nobody said goodbye. The diwan's laid it all out on the carpet: %s, writing to each other in a cipher that a child could read. The child's nine, and she's read it. They're going to come at you together, before you're too big for it to work.", "hit": "They've come", "hitimg": "c_march", "say": "All of them, from different sides, in the same week. There's a map on the floor, and you're crawling about on it with a lamp.\n\n%s"},
	"passes": {"t": "There's no snow on the passes", "img": "bolan", "warn": "It ought to be six feet deep. The shepherds have come down early, and they say that the valley on the other side's full of tents. Every hundred years somebody comes down from there who thinks that Hindustan's his. You should know.", "hit": "They're through the passes", "hitimg": "khyber", "say": "The dust can be seen from two days off. %s has brought everybody, and their brothers, and enough rope to take it all home."},
	"governors": {"t": "Your governors haven't sent their sons to court", "img": "act_gossip", "warn": "They've all got colds, it seems. There's been no letter from %s since the rains. Their granaries are full, and their walls have been mended with your money. There's a name for this, and nobody in the room wants to be the one who says it.", "hit": "The governors' war", "hitimg": "siege", "say": "They've read out the khutba in their own names, on the same Friday. %s. You taught most of them how to do it."},
	"pretender": {"t": "He isn't dead", "img": "caravanserai", "warn": "%s's been seen in a caravanserai, and he'd shaved off his beard. He was paying for everybody's dinner with gold that had the wrong king's face on it. Your own provinces are full of people who remember when things were cheaper.", "hit": "The old house has come home", "hitimg": "b_deccan", "say": "They opened the gates for him. They wept, and threw flowers. %s are his by the end of the week, and nobody had to be asked twice."},
	"vassals": {"t": "Nobody bowed quite low enough", "img": "darbar", "warn": "You noticed it at New Year. %s: each of them was an inch short. An inch is nothing. They'd practised it.", "hit": "The tribute hasn't come", "hitimg": "c_submit", "say": "It's a box. There's an inch of rope in it. %s have thrown out your envoys on the same morning, and they've all got their armies in the field."}}


func full() -> float:
	var S := g.S
	return g.war.host_power() + g.war.levy_total() * (0.0 if S.host.up else 1.0)


func _names(a: Array, land := false) -> String:
	var n := a.map(func(r): return Data.provinces[r].name if land else g.S.R[r].name)
	return n[0] if n.size() == 1 else ", ".join(n.slice(0, -1)) + " and " + n[-1]


func _storm() -> void:
	var S := g.S
	if S.over != "" or g.mine().size() < 9 or not S.flags.has("crowned"): return
	if not S.has("storm"): S.storm = {"next": S.t + g.rng.randi_range(26, 44), "kind": "", "last": "", "n": 0}
	var s: Dictionary = S.storm
	if S.t < s.next or S.queue.size(): return
	if s.kind != "":
		_break()
		return
	if S.wars.size() > 1: return
	# what could go wrong now?
	var can := {}
	var out: Array = g.war.neighbours().filter(func(r): return not r in S.vassals and not S.wars.has(r) and g.owned(r).size() >= 2)
	out.sort_custom(func(a, b): return S.R[a].str > S.R[b].str)
	if out.size() >= 2: can.league = out.slice(0, 3)
	for r in ["uzbek", "safavid"]:
		if S.R.has(r) and S.R[r].alive and g.owned(r).size() and not S.wars.has(r) and not r in S.vassals and ("kabul" in under() or "lahore" in under()): can.passes = [r]
	var gov: Array = g.mine().filter(func(p): return S.P[p].holder != "" and p != S.cap)
	gov.sort_custom(func(a, b): return g.opinion(S.P[a].holder) - g.far(a) < g.opinion(S.P[b].holder) - g.far(b))
	if gov.size() >= 5: can.governors = gov.slice(0, clampi(gov.size() / 4, 2, 6))
	var sore: Array = g.mine().filter(func(p): return p != S.cap and not S.P[p].holder in S.office.values())
	sore.sort_custom(func(a, b): return S.P[a].unrest - S.P[a].control > S.P[b].unrest - S.P[b].control)
	if S.get("patron_was", "") != "" and s.n < 5 and not S.flags.has("pretender"): can.pretender = sore.slice(0, clampi(sore.size() / 5, 2, 6))
	var vs: Array = S.vassals.filter(func(r): return S.R[r].alive and not S.wars.has(r))
	if vs.size() >= 3 and right() < 85: can.vassals = vs.slice(0, maxi(2, vs.size() / 2))
	if can.size() > 1: can.erase(s.last)
	if can.is_empty():
		s.next = S.t + 8
		return
	s.kind = g.pick(can.keys())
	s.who = can[s.kind]
	s.force = {"Calm": .75, "Normal": 1.0, "Wild": 1.25}[S.mode] * minf(1.25, .8 + s.n * .1)
	s.next = S.t + 5
	s.last = s.kind
	var d: Dictionary = STORM[s.kind]
	var price := storm_price()
	var o := [{"t": "Spend whatever it takes to stop it", "act": ["storm_pay"], "need": price, "chance": clampi(24 + (g.me().dip - 8) * 4 + right() / 4, 10, 80), "tip": "%d lakh. If it works, it's over. If it doesn't, there are still fewer of them" % price},
		{"t": "Get ready, and say nothing", "act": ["storm_ready"], "tip": "8 lakh. You'll have five months, and they'll have lost the surprise", "need": 8},
		{"t": "Hit them now, before they're ready", "act": ["storm_first"], "tip": "War today. They're at four fifths of their strength"},
		{"t": "It's only talk", "act": ["storm_talk"], "tip": "It's never only talk"}]
	var about: String = S.patron_was if s.kind == "pretender" else ""
	S.queue.append({"dyn": {"title": d.t, "img": d.img, "text": d.warn % (boy_name(about) if about != "" else _names(s.who, s.kind == "governors")) if "%s" in d.warn else d.warn, "opts": o}, "cast": {}})


func boy_name(r: String) -> String: return Career.COURT.get(r, {}).get("boy", "The old king's son")
func storm_price() -> int: return 12 + int(g.mine().size() * 1.6)


func storm_pay() -> String:
	var s: Dictionary = g.S.storm
	g.S.gold -= storm_price()
	if g.roll(clampi(24 + (g.me().dip - 8) * 4 + right() / 4, 10, 80)):
		_calm()
		return "It takes nineteen letters, two weddings and a pension for somebody's horse. In the autumn nothing happens. Nobody'll ever know how much it cost."
	s.force *= .7
	return "Half of them take the money and go home. The other half take the money."


func storm_ready() -> String:
	g.S.gold -= 8
	g.S.storm.force *= .85
	g.S.host.morale = minf(100, g.S.host.morale + 12)
	return "The smiths work through the night, with blankets hung over the windows. You send everybody birthday presents."


func storm_first() -> String:
	g.S.storm.force *= .8
	g.S.iqbal = maxf(0, g.S.iqbal - 2)
	_break()
	return "You're in the saddle before the ink's dry. Nobody's ever ready for the man who doesn't wait."


func storm_talk() -> String: return "Everybody's very relieved to hear you say so. You notice that they're all buying grain."


func _calm() -> void:
	var s: Dictionary = g.S.storm
	s.kind = ""
	s.n += 1
	s.next = g.S.t + g.rng.randi_range(40, 72)


func _break() -> void:
	var S := g.S
	var s: Dictionary = S.storm
	var kind: String = s.kind
	var who: Array = s.who
	var might: float = full() * s.force
	_calm()
	var d: Dictionary = STORM[kind]
	var rs := []
	match kind:
		"league", "vassals", "passes":
			who = who.filter(func(r): return S.R[r].alive and not S.wars.has(r))
			if who.is_empty(): return
			for r in who:
				if r in S.vassals: S.vassals.erase(r)
				S.R[r].str = maxf(S.R[r].str, might * (1.15 if kind == "passes" else 1.3 / who.size()) / .75)
				S.R[r].surge = S.R[r].str
				g.war.start_war(r, false)
				rs.append(r)
		"governors", "pretender":
			who = who.filter(func(p): return S.P[p].owner == "me" and p != S.cap)
			if who.is_empty(): return
			var c: Dictionary
			if kind == "governors":
				c = g.ch(S.P[who[0]].holder) if S.P[who[0]].holder != "" else {}
				for p in who:
					var h: String = S.P[p].holder
					if h == "": continue
					who += g.holder_of(h).filter(func(q): return not q in who)
					g.leave_posts(h)
					g.ch(h).at = "gone"
			else: S.flags.pretender = S.t
			if c.is_empty(): c = {"name": boy_name(S.patron_was), "group": S.R[S.patron_was].group, "faith": S.R[S.patron_was].faith, "pic": "rival", "mar": 12, "dip": 12, "ste": 10, "int": 11, "lrn": 9, "born": S.t - 34 * 12}
			var r: String = g.war.secede(who, c, "%s's party" % Sim.short(c.name) if kind == "governors" else "The old house of %s" % S.R[S.patron_was].name.trim_prefix("the "))
			S.R[r].str = maxf(S.R[r].str, might * .75)
			S.R[r].surge = S.R[r].str
			rs = who
	g.shine(-3)
	S.queue.append({"dyn": {"title": d.hit, "img": d.hitimg, "text": (d.say % _names(rs, kind in ["governors", "pretender"])) if "%s" in d.say else d.say, "opts": [{"t": "\"Bring me my horse\"", "act": ["nop"], "tip": "War"}]}, "cast": {}})
