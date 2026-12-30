class_name War
extends RefCounted
## Realms, armies, battles, sieges and peace.

var g: Sim
const TAC := {"hold": "Hold the line", "guns": "Let the guns speak", "charge": "Charge", "wheel": "Wheel round their flanks", "feint": "Pretend to run", "eleph": "Send in the elephants"}
const TAC_TIP := {"hold": "Beats a charge. Bad against a flanking move or elephants", "guns": "Beats a charge, a wall and elephants. Terrible if they come round the side", "charge": "Catches a flanking move in the open. Breaks on a wall",
	"wheel": "The Tulughma. Beats a wall and elephants. Caught by a charge", "feint": "Beats a charge and elephants. Useless against men who stand still", "eleph": "Breaks a wall or a charge. Elephants hate being flanked"}
const EDGE := {"hold": {"charge": 1, "hold": 0, "wheel": -1, "eleph": -1}, "guns": {"charge": 1, "hold": 1, "wheel": -2, "eleph": 2}, "charge": {"charge": 0, "hold": -1, "wheel": 2, "eleph": -1},
	"wheel": {"charge": -1, "hold": 2, "wheel": 0, "eleph": 1}, "feint": {"charge": 2, "hold": -2, "wheel": -1, "eleph": 1}, "eleph": {"charge": 1, "hold": 1, "wheel": -2, "eleph": 0}}
const FOE_TAC := {"charge": "massing their horse for a charge", "hold": "digging in behind carts", "wheel": "sliding horsemen out to both wings", "eleph": "bringing the elephants to the front"}
const STANCE := {"back": {"n": "On an elephant, behind the centre", "p": 0, "die": 0.4}, "mid": {"n": "With the reserve, sword drawn", "p": 4, "die": 1.5}, "front": {"n": "In front, where they can all see you", "p": 10, "die": 5.0}}


func _init(sim: Sim) -> void: g = sim


func adj(p: String) -> Array: return Data.geo[p].adj
func R(r: String) -> Dictionary: return g.S.R[r]
func at_war() -> bool: return g.S.wars.size() > 0


func neighbours(who := "me") -> Array:
	var o := {}
	for p in g.owned(who):
		for q in adj(p):
			var w: String = g.S.P[q].owner
			if w != who: o[w] = true
	return o.keys()


func host_power() -> float:
	var h: Dictionary = g.S.host
	var lead: Dictionary = g.ch(h.leader)
	return (h.horse + h.foot * (.42 + (.25 if "matchlock" in g.S.tech else 0.0)) + h.guns * 24 * (1 + g.mod("gun")) + h.eleph * 22 * (1 + g.mod("eleph")) + h.levy) * (1 + g.mod("quality")) * (.6 + h.morale / 190.0) * (1 + (lead.get("mar", 8) - 10) * .015)


func levy_total() -> float:
	var t := 0.0
	for p in g.mine():
		var x: Dictionary = g.S.P[p]
		if x.occ != "": continue
		var stud: float = 1.6 if "stables" in x.works else 1.0
		if x.holder == "": t += x.farm * 22 * stud * clampf(x.control / 75.0, .1, 1.1)
		else: t += x.farm * 80 * clampf(x.control / 75.0, .1, 1.1) * stud * g.mod("levy", 1.0) * clampf((g.opinion(x.holder) - 10) / 60.0, 0, 1.25)
	return t


func foe_power(r: String) -> float: return R(r).str * (.75 if g.owned(r).size() > 2 else .85) * (1 + g.S.t * .0009)


func can_attack(r: String) -> String:
	if g.S.wars.has(r): return "You're already at war."
	if r in g.S.vassals: return "They're your vassal."
	if g.S.truce.get(r, -1) > g.S.t: return "There's a truce for %d more months." % (g.S.truce[r] - g.S.t)
	if not r in neighbours(): return "They aren't your neighbour."
	return ""


func has_claim(r: String) -> bool:
	return g.S.claims.any(func(p): return g.S.P[p].owner == r)


func declare(r: String) -> String:
	var no := can_attack(r)
	if no != "": return no
	if r == g.S.over: free_of_overlord()
	elif not has_claim(r):
		g.S.iqbal = maxf(0, g.S.iqbal - 5)
		g.S.honour -= 1 if R(r).aggr > 0 else 0
	start_war(r, true)
	return ""


func free_of_overlord() -> void:
	if g.S.over == "": return
	g.note("You've sent %s's tribute back, in a very small bag." % R(g.S.over).ruler, "bad")
	g.S.iqbal += 6
	g.S.over = ""


func start_war(r: String, mine: bool) -> void:
	if g.S.wars.has(r) or not R(r).alive: return
	var cap: String = biggest(r)
	g.S.wars[r] = {"score": 0.0, "from": g.S.t, "mine": mine, "at": cap, "men": 0.0, "wait": 1 if not mine else 2, "asked": -99, "beaten": 0}
	g.note("War with %s." % R(r).name, "bad")
	if not g.S.host.up and mine: raise()


func biggest(r: String) -> String:
	var o := g.owned(r)
	o.sort_custom(func(a, b): return g.S.P[a].farm + g.S.P[a].trade + g.S.P[a].fort * 2 > g.S.P[b].farm + g.S.P[b].trade + g.S.P[b].fort * 2)
	return o[0] if o.size() else ""


func raise() -> void:
	var h: Dictionary = g.S.host
	if h.up: return
	h.up = true
	h.at = g.S.cap
	h.path = []
	h.levy = levy_total()
	g.note("The host gathers at %s: %s men." % [Data.provinces[h.at].name, men()], "")


func men() -> String:
	var h: Dictionary = g.S.host
	return comma(h.horse + h.foot + (h.levy if h.up else 0.0))


static func comma(v: float) -> String:
	var s := str(int(v))
	return s.left(-3) + "," + s.right(3) if s.length() > 3 else s


func stand_down() -> String:
	if at_war(): return "Not while there's a war on."
	var h: Dictionary = g.S.host
	h.up = false
	h.levy = 0.0
	h.path = []
	h.at = g.S.cap
	h.siege = ""
	return ""


const RECRUIT := {"horse": [200, 1.0], "foot": [500, .7], "guns": [5, 3.0], "eleph": [5, 2.5]}


func room() -> int:
	var cap := 2200.0 + g.emp.right() * 14.0
	for p in g.mine(): cap += (g.S.P[p].farm * 95 + 200) * clampf(g.S.P[p].control / 80.0, .2, 1.1)
	return maxi(0, int(cap - g.S.host.horse - g.S.host.foot))


func recruit(k: String) -> String:
	var c: Array = RECRUIT[k]
	if k == "guns" and not "fieldguns" in g.S.tech and not g.S.flags.has("gunner"): return "Needs Field Guns, or somebody who knows how."
	if k in ["horse", "foot"] and room() < c[0]: return "There aren't more men to be had. Take more land."
	if g.S.gold < c[1]: return "You need %.1f lakh." % c[1]
	g.S.gold -= c[1]
	g.S.host[k] += c[0]
	return ""


func route(a: String, b: String) -> Array:
	if a == b: return []
	var from := {a: ""}
	var q := [a]
	while q.size():
		var x: String = q.pop_front()
		if x == b: break
		for y in adj(x):
			if from.has(y): continue
			var o: String = g.S.P[y].owner
			if o == "me" or g.S.wars.has(o) or o in g.S.vassals or o == g.S.over or g.S.P[y].occ == "me":
				from[y] = x
				q.append(y)
	if not from.has(b): return []
	var path := [b]
	while from[path[0]] != a: path.push_front(from[path[0]])
	return path


func march(to: String) -> String:
	var h: Dictionary = g.S.host
	if not h.up: return "The host isn't raised."
	if to == h.at:
		h.path = []
		return ""
	var r := route(h.at, to)
	if r.is_empty(): return "There's no way there through friendly or enemy land."
	h.path = r
	h.siege = ""
	return ""


# ------------------------------------------------------------ each month

func month() -> void:
	var S := g.S
	var h: Dictionary = S.host
	if h.up:
		if h.path.size():
			h.at = h.path.pop_front()
			h.siege = ""
			if S.P[h.at].owner != "me": h.morale -= 1.5
		elif S.P[h.at].owner != "me": h.morale -= 1
		if S.P[h.at].owner == "me": h.morale = minf(90, h.morale + 2)
		h.morale = clampf(h.morale, 5, 100)
	for r in S.wars.keys():
		if not S.wars.has(r): continue
		if S.battle.size() or S.dead.size(): return
		_foe(r)
	if S.battle.size() or S.dead.size(): return
	if h.up and h.path.is_empty() and h.siege == "":
		var x: Dictionary = S.P[h.at]
		if S.wars.has(x.owner) and x.occ != "me": siege_card()
		elif x.occ != "" and x.occ != "me":
			x.occ = ""
			g.note("You've taken back %s." % Data.provinces[h.at].name, "good")
			if S.wars.has(x.owner): S.wars[x.owner].score += 8
	if h.siege != "": _siege_month()
	_realms()


func _foe(r: String) -> void:
	var S := g.S
	var w: Dictionary = S.wars[r]
	if g.owned(r).is_empty():
		S.wars.erase(r)
		return
	w.wait = maxi(0, w.wait - 1)
	R(r).str = minf(g.realm_cap(r), R(r).str + g.realm_cap(r) * .012)
	if w.men <= 0:
		if w.wait == 0 and foe_power(r) > 250:
			w.men = foe_power(r)
			w.at = biggest(r) if S.P[biggest(r)].occ == "" else g.owned(r)[0]
			g.note("%s has taken the field at %s with about %s men." % [R(r).ruler, Data.provinces[w.at].name, comma(snappedf(w.men * 1.4, 100))], "bad")
		else: return
	elif w.wait == 0:
		var mypow: float = host_power()
		var target := ""
		var near := g.owned(r) + g.mine()
		if S.host.up and w.men > mypow * .85: target = S.host.at
		elif w.men > mypow * .6 or not S.host.up:
			var mine_: Array = g.mine().filter(func(p): return S.P[p].occ == "")
			mine_.sort_custom(func(a, b): return _dist(w.at, a) < _dist(w.at, b))
			target = mine_[0] if mine_.size() else ""
		else: target = biggest(r)
		if S.P[w.at].owner == "me" and S.P[w.at].occ == "" and not (S.host.up and S.host.at == w.at):
			_foe_siege(r, w)
		elif target != "" and target != w.at: _foe_step(w, target)
	if S.host.up and S.host.at == w.at and w.men > 0: begin_battle(r)
	_peace_offers(r, w)


func _dist(a: String, b: String) -> float:
	return Vector2(Data.geo[a].x, Data.geo[a].y).distance_to(Vector2(Data.geo[b].x, Data.geo[b].y))


func _foe_step(w: Dictionary, to: String) -> void:
	var best := ""
	for q in adj(w.at):
		if best == "" or _dist(q, to) < _dist(best, to): best = q
	if best != "" and _dist(best, to) < _dist(w.at, to): w.at = best
	w.wait = 1


func _foe_siege(r: String, w: Dictionary) -> void:
	var x: Dictionary = g.S.P[w.at]
	if x.siege <= 0: g.note("%s's men are at the gates of %s." % [R(r).ruler, Data.provinces[w.at].name], "bad")
	x.siege += clampf(w.men / 1800.0, .4, 1.6) / (1.5 + x.fort * 1.4)
	x.prosp = maxf(5, x.prosp - 2)
	if x.siege >= 1:
		x.siege = 0
		x.occ = r
		w.score -= 14
		g.S.iqbal = maxf(0, g.S.iqbal - 4)
		g.note("%s has fallen to %s." % [Data.provinces[w.at].name, R(r).name], "bad")
		if g.mine().all(func(p): return g.S.P[p].occ != ""): w.score = -100


func _peace_offers(r: String, w: Dictionary) -> void:
	if not g.S.wars.has(r) or g.S.t - w.asked < 9 or g.S.t - w.from < 5: return
	if w.score <= -100 or (w.score < -45 and g.roll(30)):
		w.asked = g.S.t
		g.S.queue.append({"ev": "peace_harsh", "cast": {}, "p": _border(r), "r": r})
	elif w.score > 30 and g.roll(25) and R(r).aggr > 0:
		w.asked = g.S.t
		g.S.queue.append({"ev": "peace_sweet", "cast": {}, "p": g.S.cap, "r": r})
	elif g.S.t - w.from > 30 and absf(w.score) < 20 and g.roll(20):
		w.asked = g.S.t
		g.S.queue.append({"ev": "peace_tired", "cast": {}, "p": g.S.cap, "r": r})


func _border(r: String) -> String:
	for p in g.mine():
		if g.S.P[p].occ == r and p != g.S.cap: return p
	for p in g.mine():
		if p != g.S.cap and adj(p).any(func(q): return g.S.P[q].owner == r): return p
	return g.S.cap


# ------------------------------------------------------------ sieges

func siege_odds(how: String, p := "") -> int:
	var h: Dictionary = g.S.host
	var x: Dictionary = g.S.P[p if p != "" else h.at]
	var lead: Dictionary = g.ch(h.leader)
	match how:
		"storm": return clampi(roundi(48 + (lead.mar - 10) * 3 + 14 * log(maxf(.1, host_power() / (380.0 + x.fort * 420.0))) / log(2.0) + minf(15, h.guns * .6)), 3, 95)
		"bribe": return clampi(roundi(58 - x.fort * 7 + (g._of("spymaster", "int") - 9) * 4 + g.S.honour * 2), 5, 92)
	return 0


func siege_months(p := "") -> int:
	var x: Dictionary = g.S.P[p if p != "" else g.S.host.at]
	return maxi(1, ceili((1.5 + x.fort * 1.7) * g.mod("siege", 1.0) / (1.0 + minf(.8, g.S.host.guns * .02) + (.15 if g.S.mercy > 2 else 0.0)) - x.siege))


func siege_card() -> void:
	var h: Dictionary = g.S.host
	var x: Dictionary = g.S.P[h.at]
	var n: String = Data.provinces[h.at].name
	var cost: int = 2 + x.fort * 2
	h.siege = h.at
	x.erase("method")
	g.S.queue.append({"dyn": {"title": "The walls of " + n, "img": "siege" if x.fort >= 3 else "hillfort", "text": "%s\n\nYour captains have opinions. They always have the same ones." % ["A mud fort, a moat with goats in it, and some very worried men.", "A decent wall and a well inside. Somebody's thought about this.", "Good stone, high towers and a garrison that's been paid.", "It's on a rock, the way that a crown's on a head.", "Nobody's ever taken it. They've carved that over the gate."][clampi(x.fort - 1, 0, 4)],
		"opts": [{"t": "Sit down and starve them", "act": ["siege_go", "starve"], "tip": "About %d months" % siege_months()}, {"t": "Storm it at dawn", "act": ["siege_go", "storm"], "chance": siege_odds("storm"), "tip": "Costs a tenth of your men if it works, and a quarter if it doesn't"},
			{"t": "Find the man with the key", "act": ["siege_go", "bribe"], "chance": siege_odds("bribe"), "tip": "%d lakh, paid first" % cost, "need": cost}]}})


func siege_go(how: String) -> String:
	var h: Dictionary = g.S.host
	var x: Dictionary = g.S.P[h.at]
	x.method = "starve"
	if how == "storm":
		var won := g.roll(siege_odds("storm"))
		_lose(.1 if won else .25)
		if won:
			take(h.at)
			return "The ladders go up in the dark. By the time that there's light to see by, it's yours, and nobody will talk about the middle part."
		h.morale -= 12
		return "They were awake. You count the men who come back down, and then count again. You'll have to starve them now."
	if how == "bribe":
		g.S.gold -= 2 + x.fort * 2
		if g.roll(siege_odds("bribe")):
			g.S.honour -= 1
			take(h.at)
			return "A small door, a well-oiled hinge. The garrison wakes up under your flag. The man with the key asks for a village a long way away."
		return "He took the money and sent you the key. It's a very nice key. It doesn't fit anything."
	return "The carts are drawn up, the wells are watched and somebody starts a card game. It'll be a while."


func _siege_month() -> void:
	var h: Dictionary = g.S.host
	var x: Dictionary = g.S.P[h.siege]
	if x.occ == "me" or not g.S.wars.has(x.owner):
		h.siege = ""
		return
	x.siege += 1.0
	_lose(.012)
	if siege_months(h.siege) <= 1 and x.siege >= 1: take(h.siege)


func take(p: String) -> void:
	var x: Dictionary = g.S.P[p]
	var r: String = x.owner
	x.occ = "me"
	x.siege = 0.0
	g.S.host.siege = ""
	g.shine(3 + x.fort)
	_glory(3 + x.fort)
	if g.S.wars.has(r): g.S.wars[r].score += 14 + x.fort * 2
	g.note("%s is taken." % Data.provinces[p].name, "good")
	if g.owned(r).all(func(q): return g.S.P[q].occ == "me"): fallen(r)


func _glory(v: float) -> void:
	var l: Dictionary = g.ch(g.S.host.leader)
	l.glory = minf(60, l.glory + v)


func _lose(f: float) -> void:
	var h: Dictionary = g.S.host
	for k in ["horse", "foot", "eleph"]: h[k] = maxi(0, int(h[k] * (1 - f)))
	h.levy *= 1 - f


## Every fort of a realm has fallen: its lord is brought in.
func fallen(r: String) -> void:
	var lord: Dictionary = R(r)
	for p in g.owned(r): annex(p)
	lord.alive = false
	g.S.wars.erase(r)
	g.S.conq += 1
	g.S.iqbal += 6
	var g_: String = Data.group_of(lord.group)
	var who := g.make_person(g_, "m", clampi(int((g.S.t - lord.born) / 12.0), 20, 70))
	var c := g.ch(who)
	c.merge({"name": lord.ruler, "faith": lord.faith, "pic": lord.pic, "want": "land", "bio": "He ruled %s until you came. He's very polite about it." % lord.name}, true)
	for k in Sim.SKILLS: c[k] = lord[k]
	c.at = "jail"
	g.S.queue.append({"ev": "captured", "cast": {"a": who}, "p": g.S.host.at, "r": r})


func annex(p: String) -> void:
	var x: Dictionary = g.S.P[p]
	x.owner = "me"
	x.occ = ""
	x.holder = ""
	x.siege = 0.0
	x.conq = g.S.t
	x.control = 30.0
	g.S.dread = minf(100, g.S.dread + 6.5)
	x.unrest = minf(70, x.unrest + 18 - g.S.mercy * 2)
	x.building = {}
	g.S.claims.erase(p)


# ------------------------------------------------------------ battle: three rounds

func begin_battle(r: String) -> void:
	var S := g.S
	var w: Dictionary = S.wars[r]
	var lead: Dictionary = g.ch(S.host.leader)
	S.battle = {"r": r, "p": S.host.at, "round": 1, "mom": 0, "my": host_power(), "foe": w.men, "log": [], "seen": "", "sure": 0, "foe_tac": "", "stance": "mid", "over": "", "lead": S.host.leader, "auto": S.host.leader != S.me, "mar": lead.mar}
	_foe_plan()
	S.host.path = []
	S.host.siege = ""
	if S.battle.auto:
		while S.battle.over == "":
			var best := "hold"
			for t in tactics():
				if odds(t) > odds(best): best = t
			fight(best)


func _foe_plan() -> void:
	var b: Dictionary = g.S.battle
	var grp: String = R(b.r).group
	var w := {"charge": 3, "hold": 3, "wheel": 2, "eleph": 2}
	if grp in ["turani", "irani"]: w = {"charge": 3, "hold": 2, "wheel": 5, "eleph": 0}
	elif grp == "rajput": w = {"charge": 6, "hold": 2, "wheel": 1, "eleph": 2}
	elif grp in ["bengali", "odia", "sinhala", "burmese", "gond", "assamese"]: w = {"charge": 2, "hold": 3, "wheel": 1, "eleph": 5}
	elif grp == "firangi": w = {"charge": 1, "hold": 6, "wheel": 1, "eleph": 0}
	var bag := []
	for k in w:
		for i in w[k]: bag.append(k)
	b.foe_tac = g.pick(bag)
	b.sure = clampi(52 + int(g._of("spymaster", "int") * 1.6) + int(b.mar), 50, 92)
	b.seen = b.foe_tac if g.roll(b.sure) else g.pick(["charge", "hold", "wheel", "eleph"].filter(func(k): return k != b.foe_tac))


func tactics() -> Array:
	var h: Dictionary = g.S.host
	var o := ["hold", "charge", "feint"]
	if h.guns >= 5: o.insert(1, "guns")
	if h.horse + h.levy > h.foot * .4: o.append("wheel")
	if h.eleph >= 5: o.append("eleph")
	return o


## Odds of winning this round, if the scouts are right about what they saw.
func odds(tac: String, stance := "", foe := "") -> int:
	var b: Dictionary = g.S.battle
	var st: String = stance if stance != "" else b.stance
	var f: String = foe if foe != "" else b.seen
	return clampi(roundi(50 + 24 * log(maxf(.05, b.my / maxf(1, b.foe))) / log(2.0) + EDGE[tac][f] * 11 + (b.mar - R(b.r).mar) * 1.6 + b.mom * 5 + (0 if b.auto else STANCE[st].p)), 4, 96)


func danger(stance: String) -> float:
	var k := 1.0
	if g.S.guard: k *= .7
	if g.me().get("wounded", 0) > g.S.t: k *= 1.5
	return snappedf(STANCE[stance].die * k, .1)


func fight(tac: String) -> void:
	var b: Dictionary = g.S.battle
	var won := g.roll(odds(tac, "", b.foe_tac))
	var line: String
	if won:
		b.mom += 1
		b.foe *= .84
		b.my *= .95
		line = {"hold": "They come on, and break on you like a plate.", "guns": "The guns go off together. When the smoke lifts there's a road through the middle of them.", "charge": "The ground shakes, and they feel it before they hear it.", "wheel": "Your horsemen appear where nobody ought to be. Whole companies turn round to look.", "feint": "You run. They chase. It's the last thing that a lot of them ever do.", "eleph": "The elephants go in. The line that was there isn't."}[tac]
	else:
		b.mom -= 1
		b.my *= .84
		b.foe *= .95
		line = {"hold": "The line bends. Then it's not a line.", "guns": "They're in among the guns before the second volley.", "charge": "You hit them, and stop, and that's the worst thing that a charge can do.", "wheel": "They'd seen it before. They were waiting on the flank.", "feint": "You run. They don't chase. Now you're simply running.", "eleph": "Something frightens the elephants. They come back the way they went, through you."}[tac]
	b.log.append({"won": won, "s": "They were %s. %s" % [FOE_TAC[b.foe_tac], line]})
	if not b.auto:
		var d := danger(b.stance)
		if g.rng.randf() * 100 < d:
			b.log.append({"won": false, "s": "You don't hear the arrow. Nobody ever does. You look down, and there it is."})
			_end(false)
			b.over = "dead"
			b.odds_die = d
			return
		if g.rng.randf() * 100 < d * 3.2:
			g.me().health -= g.rng.randi_range(12, 30)
			g.me().wounded = g.S.t + 6
			b.log.append({"won": false, "s": g.pick(["A lance goes along your ribs. You notice it later, when you try to laugh.", "Your horse is killed under you. Someone gives you his.", "An arrow through the arm. You break it off and use the arm."])})
			if g.me().health <= 0: g.me().health = 6
	b.round += 1
	if b.round > 3 or absi(b.mom) >= 2: _end(b.mom > 0)
	else: _foe_plan()


func withdraw() -> void:
	g.S.battle.log.append({"won": false, "s": "You have the drums beat the retreat while there's still somebody to beat them."})
	g.S.battle.fled = true
	_end(false)


func _end(won: bool) -> void:
	var S := g.S
	var b: Dictionary = S.battle
	var w: Dictionary = S.wars[b.r]
	var h: Dictionary = S.host
	b.over = "won" if won else "lost"
	var f0: float = w.men
	if won:
		_lose(clampf(.05 + .06 * (3 - b.mom) + .05 * f0 / maxf(1, b.my), .05, .28))
		R(b.r).str = maxf(100, R(b.r).str - f0 * .55)
		w.men = 0.0
		w.wait = 6
		w.beaten += 1
		w.score += 26
		h.morale = minf(100, h.morale + 14)
		S.wins += 1
		var gain: float = clampf(5 + 6 * f0 / maxf(1, host_power()), 5, 16) + (0 if b.auto else {"back": 0, "mid": 2, "front": 6}[b.stance])
		g.shine(gain * (.55 if b.auto else 1.0))
		b.gain = roundi(gain)
		_glory(gain)
		if g.roll(30 if b.auto else 22) and g.ch(b.lead).mar < 20: g.ch(b.lead).mar += 1
		g.note("Victory at %s over %s." % [Data.provinces[b.p].name, R(b.r).name], "good")
	else:
		_lose(.14 if b.get("fled", false) else .3)
		h.morale = maxf(10, h.morale - 24)
		w.men *= .85
		w.score -= 18
		w.wait = 2
		S.iqbal = maxf(0, S.iqbal - 6)
		g.note("Defeat at %s." % Data.provinces[b.p].name, "bad")
		h.at = _home()
		h.path = []


func _home() -> String:
	for q in adj(g.S.host.at):
		if g.S.P[q].owner == "me" and g.S.P[q].occ == "": return q
	return g.S.cap


## The player closes the battle card.
func close_battle() -> void:
	var b: Dictionary = g.S.battle
	g.S.battle = {}
	var r: String = b.r
	if b.over == "dead":
		g.die("an arrow at %s, %s" % [Data.provinces[b.p].name, "in the front rank" if b.stance == "front" else "while commanding"], ["You chose where to stand: \"%s\"." % STANCE[b.stance].n, "The card said %.1f%% a round. This was round %d." % [b.odds_die, b.round]])
		return
	if b.over == "won":
		if not b.auto and b.foe > b.my * .6 or g.roll(35): g.S.queue.append({"ev": g.ev.pool("victory", {}), "cast": {"a": b.lead} if b.auto else {}, "p": b.p, "r": r})
		elif b.auto: g.S.queue.append({"ev": "general_won", "cast": {"a": b.lead}, "p": b.p, "r": r})


# ------------------------------------------------------------ peace

## What you can ask for, and whether they'd say yes.
func terms(r: String) -> Array:
	var w: Dictionary = g.S.wars[r]
	var occ := g.owned(r).filter(func(p): return g.S.P[p].occ == "me")
	var out := []
	var need := 12 + occ.size() * 12
	if occ.size(): out.append({"id": "land", "t": "Keep what you've taken (%d)" % occ.size(), "need": need, "ok": w.score >= need})
	out.append({"id": "vassal", "t": "They kneel, and pay you tribute", "need": 55 + g.owned(r).size() * 5, "ok": w.score >= 55 + g.owned(r).size() * 5})
	out.append({"id": "gold", "t": "%d lakh, and go home" % tribute(r), "need": 22, "ok": w.score >= 22})
	out.append({"id": "white", "t": "Call it a draw", "need": -12, "ok": w.score >= -12})
	return out


func tribute(r: String) -> int: return 4 + int(g.realm_cap(r) / 420.0)


func make_peace(r: String, how: String) -> String:
	if not g.S.wars.has(r): return "The war's already over."
	match how:
		"land":
			for p in g.owned(r):
				if g.S.P[p].occ == "me": annex(p)
			g.S.conq += 1
			g.S.iqbal += 5
		"vassal":
			g.S.vassals.append(r)
			g.S.iqbal += 10
		"gold": g.S.gold += tribute(r)
		"lose_land":
			for p in g.mine():
				if g.S.P[p].occ == r and p != g.S.cap and g.mine().size() > 1: _hand_over(p, r)
			g.S.iqbal = maxf(0, g.S.iqbal - 8)
		"lose_gold":
			g.S.gold = maxf(0, g.S.gold - 12)
			g.S.iqbal = maxf(0, g.S.iqbal - 6)
		"kneel":
			g.S.over = r
			g.S.over_op = 45
			g.S.iqbal = maxf(0, g.S.iqbal - 15)
	for p in g.S.P:
		if g.S.P[p].occ == "me" and g.S.P[p].owner == r or g.S.P[p].owner == "me" and g.S.P[p].occ == r: g.S.P[p].occ = ""
	g.S.wars.erase(r)
	g.S.truce[r] = g.S.t + 36
	g.S.host.siege = ""
	if g.S.P[g.S.host.at].owner != "me": g.S.host.at = _home()
	g.note("Peace with %s." % R(r).name, "good")
	return ""


func _hand_over(p: String, r: String) -> void:
	var x: Dictionary = g.S.P[p]
	if x.holder != "": g.add_mod(x.holder, "You signed away his land", -25)
	x.owner = r
	x.occ = ""
	x.holder = ""
	x.siege = 0.0


## A province leaves you and becomes its own power.
func secede(p_list: Array, ruler: Dictionary, name: String, start := true) -> String:
	var id := "s%d" % (g.S.R.size() + 1)
	g.S.R[id] = {"id": id, "name": name, "col": g.pick(["a34f4f", "8f6fa8", "a89f4f", "5f8f9f", "b8785f"]), "ruler": ruler.name, "born": ruler.born, "faith": ruler.faith, "group": ruler.group, "pic": ruler.pic,
		"mar": ruler.mar, "dip": ruler.dip, "ste": ruler.ste, "int": ruler.int, "lrn": ruler.lrn, "q": 1.05, "aggr": 0.0, "str": 0.0, "alive": true, "rel": 0.0}
	for p in p_list:
		g.S.P[p].owner = id
		g.S.P[p].occ = ""
		g.S.P[p].holder = ""
	g.S.R[id].str = g.realm_cap(id) * 1.1
	if start: start_war(id, false)
	return id


# ------------------------------------------------------------ everyone else

func _realms() -> void:
	var S := g.S
	for r in S.R.keys():
		var x: Dictionary = S.R[r]
		if not x.alive: continue
		var own := g.owned(r)
		if own.is_empty():
			x.alive = false
			S.vassals.erase(r)
			if S.over == r:
				S.over = ""
				g.note("%s is finished. You don't answer to anyone now." % x.name.capitalize(), "good")
			continue
		if x.has("surge"):
			x.surge *= .97
			if x.surge < g.realm_cap(r): x.erase("surge")
		x.str = minf(maxf(g.realm_cap(r), x.get("surge", 0.0)), x.str + g.realm_cap(r) * .012)
		var a := int((S.t - x.born) / 12.0)
		if a > 45 and not (g.career.on() and r == g.career.patron()) and g.rng.randf() * 1200 < (a - 44) * 1.1: _new_ruler(r)
		if r in S.vassals or S.wars.has(r): continue
		if x.aggr > 0 and g.rng.randf() < .016 * x.aggr and not S.aiwars.any(func(w): return r in [w.a, w.d]): _ai_war(r)
		elif own.size() > 15 and not (g.career.on() and r == g.career.patron()) and g.rng.randf() < .012: _breakaway(r, own)
		if x.aggr > 0 and r != S.over and not S.wars.has(r) and S.truce.get(r, -1) < S.t and not S.flags.has("threat") and S.t > 14 and r in neighbours():
			var edge: float = foe_power(r) / maxf(1, _my_full())
			var ch: float = .012 * x.aggr * clampf(edge - .8, 0, 1.5) * (.35 if S.over != "" else 1.0) * {"Calm": .6, "Normal": 1.0, "Wild": 1.4}[S.mode]
			if S.wars.size() == 0 and g.rng.randf() < ch:
				S.flags.threat = S.t
				S.queue.append({"ev": "threat_gathers", "cast": {}, "p": _border(r), "r": r})
	_league()
	if S.flags.has("threat") and S.t - S.flags.threat > 20: S.flags.erase("threat")
	if S.flags.has("league") and S.t - S.flags.league > 40: S.flags.erase("league")
	for w in S.aiwars.duplicate():
		if S.t < w.till: continue
		S.aiwars.erase(w)
		if not S.R[w.a].alive or not S.R[w.d].alive: continue
		var pa: float = pow(foe_power(w.a), 1.4)
		var pd: float = pow(foe_power(w.d) * 1.15, 1.4)
		if g.rng.randf() < pa / maxf(1, pa + pd): _ai_take(w.a, w.d)
		elif S.R[w.d].aggr > 0 and g.roll(40): _ai_take(w.d, w.a)
		for k in [w.a, w.d]: S.R[k].str *= .75


## Take too much too fast, and the neighbours stop hating each other for long enough to hate you.
func _league() -> void:
	var S := g.S
	if S.dread < 34 or S.flags.has("league") or S.t < 20: return
	if g.rng.randf() > (S.dread - 28) * .0022 * {"Calm": .6, "Normal": 1.0, "Wild": 1.4}[S.mode]: return
	var a: Array = neighbours().filter(func(r): return r != S.over and not r in S.vassals and not S.wars.has(r) and g.owned(r).size() >= 2)
	if a.is_empty(): return
	a.sort_custom(func(x, y): return foe_power(x) > foe_power(y))
	S.flags.league = S.t
	S.flags.leaguers = a.slice(0, 3)
	S.queue.append({"ev": "league", "cast": {}, "p": _border(a[0]), "r": a[0]})


func _my_full() -> float:
	return host_power() + (0.0 if g.S.host.up else levy_total())


func _ai_war(r: String) -> void:
	var best := ""
	for n in neighbours(r):
		if n == "me" or n in g.S.vassals or n == g.S.over and r == g.S.over: continue
		if R(n).str < R(r).str * 1.05 and (best == "" or R(n).str < R(best).str or g.roll(25)): best = n
	if best != "": g.S.aiwars.append({"a": r, "d": best, "till": g.S.t + g.rng.randi_range(4, 9)})


func _ai_take(a: String, d: String) -> void:
	var c := g.owned(d).filter(func(p): return adj(p).any(func(q): return g.S.P[q].owner == a) and g.S.P[p].occ == "")
	if c.is_empty(): return
	c.sort_custom(func(x, y): return g.S.P[x].fort < g.S.P[y].fort)
	g.S.P[c[0]].owner = a
	g.S.P[c[0]].occ = ""
	var near: bool = neighbours().has(a) or neighbours().has(d) or g.career.on() and g.career.patron() in [a, d]
	if near: g.note("%s has taken %s from %s." % [R(a).name.capitalize() if R(a).name[0] != "t" else R(a).name[0].to_upper() + R(a).name.substr(1), Data.provinces[c[0]].name, R(d).name])


func _new_ruler(r: String) -> void:
	var x: Dictionary = R(r)
	var old: String = x.ruler
	var gp: String = Data.group_of(x.group)
	x.ruler = "%s, son of %s" % [g.pick(Data.names[gp].m), old.split(",")[0]]
	x.born = g.S.t - g.rng.randi_range(22, 38) * 12
	for k in Sim.SKILLS: x[k] = g.rng.randi_range(7, 16)
	if r in g.S.vassals and g.roll(40):
		g.S.vassals.erase(r)
		g.note("%s is dead, and his son has stopped paying tribute." % old, "bad")
	elif r in neighbours() or r == g.S.over: g.note("%s is dead. %s rules %s." % [old, x.ruler.split(",")[0], x.name])
	if x.aggr > .8 and g.owned(r).size() > 6 and g.roll(45): _breakaway(r, g.owned(r))


func _breakaway(r: String, own: Array) -> void:
	var p: String = g.pick(own.filter(func(q): return q != biggest(r)))
	if p == null or p == "": return
	var gp: String = Data.group_of(Data.provinces[p].culture)
	var ru := {"name": g.pick(Data.names[gp].m) + {"rajput": " Singh", "afghan": " Khan", "turani": " Beg", "irani": " Mirza"}.get(gp, " Rai"), "born": g.S.t - 35 * 12, "faith": Data.provinces[p].faith, "group": gp, "pic": g.pick(["haidar", "ramsingh", "bahadur", "ghazi", "barha"]), "mar": 11, "dip": 10, "ste": 10, "int": 10, "lrn": 9}
	secede([p], ru, Data.provinces[p].name, false)
	if r in neighbours() or p in neighbours(): g.note("%s has broken away from %s." % [Data.provinces[p].name, R(r).name])
