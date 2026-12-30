class_name Bot
extends RefCounted
## A plain, sensible player. Not clever: it's there to push every part of the game.

var g: Sim

func _init(sim: Sim) -> void: g = sim


func month() -> void:
	var guard := 0
	while g.busy() and guard < 60:
		guard += 1
		if g.S.dead.size(): return
		if g.S.battle.size(): battle()
		elif g.S.queue.size(): card()
	decide()
	g.tick()


func battle() -> void:
	var b: Dictionary = g.S.battle
	while b.over == "":
		b.stance = "back" if b.my > b.foe * 1.4 else "mid"
		var best := "hold"
		for t in g.war.tactics():
			if g.war.odds(t) > g.war.odds(best): best = t
		g.war.fight(best)
	g.war.close_battle()


func card() -> void:
	var c := g.ev.current()
	var best := 0
	var score := -999.0
	for i in c.opts.size():
		var o: Dictionary = c.opts[i]
		if not o.ok: continue
		var s: float = g.rng.randf() * 20
		if o.chance >= 0: s += (o.chance - 50) * .4
		if o.die >= 0: s -= o.die
		if o.t.begins_with("Smile") or o.t.begins_with("Arrest"): s += 40 if g.S.t % 3 else -60
		if o.t.begins_with("It's time. Take"): s += 60 if g.career.sure().size() * 2 >= g.owned(g.career.patron()).size() or g.age(g.me()) >= 25 else -60
		if o.t == "Take the throne" or o.t.begins_with("Take the throne from"): s += 60
		if o.tip.contains("double the credit"): s += 14
		if o.t.begins_with("Let him decide"): s += 15
		if s > score:
			score = s
			best = i
	g.ev.choose(best)


func decide() -> void:
	var S := g.S
	if g.career.on(): return
	reign()
	for p in g.mine():
		if S.P[p].holder == "" and p != S.cap and g.mine().filter(func(x): return S.P[x].holder == "").size() > g.crown_limit():
			var a: Array = g.court().filter(func(c): return g.can_serve(g.ch(c), true) and g.holder_of(c).size() == 0 and g.ch(c).role in ["noble", "general", "brother"])
			a.sort_custom(func(x, y): return g.opinion(x) > g.opinion(y))
			if a.size(): g.grant(p, a[0])
		if S.gold > 45 and S.P[p].works.size() < 3: g.build(p, g.pick(Data.buildings.keys()))
	if S.focus == "":
		var t: Array = Data.techs.keys().filter(func(x): return g.tech_open(x))
		if t.size(): S.focus = g.pick(t)
	if S.iqbal > 45 and S.law_wait == 0 and g.roll(20):
		var cat: String = g.pick(Data.law_order)
		g.set_law(cat, g.pick(Data.laws[cat].keys()))
	if S.schemes.is_empty() and S.gold > 8 and g.roll(30):
		var w: Array = g.court().filter(func(c): return g.can_court(c) and not g.ch(c).get("wife", false))
		if w.size(): g.scheme("court", w[0])
		elif g.roll(70): g.scheme("sway", g.pick(g.court()))
		else:
			var low := g.court()
			low.sort_custom(func(x, y): return g.opinion(x) < g.opinion(y))
			if low.size(): g.scheme("murder" if S.gold > 20 else "secret", low[0])
	for w in g.court():
		if g.can_court(w) and g.ch(w).love > 36 and not g.ch(w).get("wife", false) and g.wives().size() < 3: g.propose(w, "marry" if hash(w) % 3 else "love")
	if S.gold > 10 and g.war.room() > 300 and g.budget().year > 1:
		g.war.recruit("horse")
		g.war.recruit("foot")
	if S.debt > 0 and S.gold > 15: g.repay()
	var h: Dictionary = S.host
	if S.wars.is_empty():
		if h.up: g.war.stand_down()
		if S.gold > 9 and S.t > 4:
			var full: float = g.war.host_power() + g.war.levy_total()
			for r in g.war.neighbours():
				if r != S.over and g.war.can_attack(r) == "" and g.war.foe_power(r) * 1.25 < full:
					g.war.declare(r)
					break
	else:
		if not h.up: g.war.raise()
		var r: String = S.wars.keys()[0]
		for x in S.wars: if S.wars[x].men > S.wars[r].men: r = x
		var w: Dictionary = S.wars[r]
		for t in g.war.terms(r):
			if t.ok and t.id == "vassal" and g.roll(50):
				g.war.make_peace(r, t.id)
				return
			if t.ok and (t.id == "land" and (S.t - w.from > 14 or h.morale < 40) or t.id == "white" and (h.morale < 25 or S.gold < 1)):
				g.war.make_peace(r, t.id)
				return
		if h.siege == "" and h.path.is_empty():
			var to := ""
			if w.men > 0 and w.men < g.war.host_power() * 1.05: to = w.at
			else:
				for p in g.owned(r):
					if S.P[p].occ != "me" and (to == "" or g.war._dist(h.at, p) < g.war._dist(h.at, to)): to = p
			if to != "": g.war.march(to)


## The slower business of being an emperor.
func reign() -> void:
	var S := g.S
	if S.gold > 14 and g.roll(25):
		var need := ["honour", "charter", "custom", "wonder", "edict"]
		match g.pick(need):
			"honour": g.emp.set_path(g.pick(Data.paths.keys()), "honour")
			"charter": g.emp.charter(g.pick(Data.samaj.keys()))
			"custom": g.emp.adopt(g.pick(Data.customs.keys()))
			"edict": g.emp.edict(g.pick(Data.edicts.keys()))
	if S.gold > 30 and S.wonder.is_empty():
		for w in Data.wonders:
			var at: Array = g.emp.wonder_places(w)
			if at.size() and not w in S.wonders and S.gold > g.emp.wonder_cost(w) * .5:
				if g.emp.raise_wonder(w, at[0]) == "": break
	if S.gold > 150 and S.host.eleph < 130: g.war.recruit("eleph")
	if S.iqbal > 50 and S.law_wait == 0 and g.mod("women") < 1: 
		for cat in Data.laws:
			for o in Data.laws[cat]:
				if Data.laws[cat][o].fx.get("women", 0) >= 1: g.set_law(cat, o)
	if g.emp.horse_ready() == "" and S.gold > 60: g.emp.send_horse()
