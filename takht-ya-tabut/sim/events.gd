class_name Events
extends RefCounted
## Reads events written as plain text, casts them from living people, and applies what they do.

var g: Sim

func _init(sim: Sim) -> void: g = sim


# ------------------------------------------------------------ reading the files

static func parse(text: String, file: String, into: Dictionary) -> void:
	var e := {}
	var o := {}
	for raw in text.split("\n"):
		var l := raw.strip_edges()
		if l == "" or l.begins_with("//"): continue
		if l.begins_with("@"):
			var part := l.substr(1).split("|")
			e = {"id": part[0].strip_edges(), "file": file, "w": 0.0, "cd": 60, "cat": "", "img": "darbar", "if": [], "cast": [], "text": "", "opts": [], "title": "", "pool": "", "when": "", "p": "capital", "r": ""}
			if into.has(e.id): push_error("two events called " + e.id)
			into[e.id] = e
			for seg in part.slice(1):
				for t in seg.strip_edges().split(" ", false):
					var kv := t.split("=", true, 1)
					match kv[0]:
						"w", "cd": e[kv[0]] = float(kv[1])
						"if": e["if"] = Array(kv[1].split(","))
						"cast":
							for c in kv[1].split(";"): e.cast.append([c.get_slice(":", 0), Array(c.get_slice(":", 1).split(","))])
						_: e[kv[0]] = kv[1]
		elif l.begins_with("# "): e.title = l.substr(2)
		elif l.begins_with("* "):
			o = {"t": l.substr(2), "sk": "", "d": 0, "if": [], "ok": ["", ""], "no": ["", ""], "by": ""}
			var a: int = o.t.find("[")
			if a >= 0:
				var s: PackedStringArray = o.t.substr(a + 1, o.t.find("]") - a - 1).split(" ")
				o.sk = s[0]
				o.d = int(s[1])
				o.t = o.t.left(a).strip_edges()
			a = o.t.find("{by ")
			if a >= 0:
				o.by = o.t.substr(a + 4, o.t.find("}", a) - a - 4)
				o.t = (o.t.left(a) + o.t.substr(o.t.find("}", a) + 1)).strip_edges()
			a = o.t.find("{if ")
			if a >= 0:
				o["if"] = Array(o.t.substr(a + 4, o.t.find("}", a) - a - 4).split(","))
				o.t = o.t.left(a).strip_edges()
			e.opts.append(o)
		elif l[0] in ["+", "=", "-"] and l.substr(1, 1) == " ":
			var x := l.substr(2).rsplit("|", true, 1)
			o["no" if l[0] == "-" else "ok"] = [x[0].strip_edges(), x[1].strip_edges() if x.size() > 1 else ""]
		else: e.text += ("\n\n" if e.text != "" else "") + l


# ------------------------------------------------------------ choosing one

func value(k: String) -> Variant:
	var S := g.S
	match k:
		"prov": return g.mine().size()
		"gold", "iqbal", "debt", "mode", "start", "mercy", "honour", "wins", "conq", "kills", "tyranny", "dread": return S[k]
		"year": return g.year()
		"month": return g.month() + 1
		"t": return S.t
		"wives": return g.wives().size()
		"faith": return g.me().faith
		"age": return g.age(g.me())
		"health": return g.me().health
		"overop": return S.over_op
		"over": return S.over
		"schemes": return S.schemes.size()
		"reign": return S.reigns.size()
		"guns", "eleph", "morale": return S.host[k]
		"rank", "merit", "trust", "sus": return S.career.get(k, 0)
		"right": return g.emp.right()
		"wonders": return S.wonders.size()
		"jewels": return S.get("jewels", {}).size()
		"vass": return S.vassals.size()
		"jati": return S.jati
		"patron": return S.career.get("patron", S.get("patron_was", ""))
		"origin": return S.career.get("origin", "")
		"kids": return S.C.values().filter(func(c): return c.alive and c.get("kin", "") == "child").size()
	if k.begins_with("s."): return S.samaj[k.substr(2)]
	if k.begins_with("path."): return S.paths.get(k.substr(5), "leave")
	if k.begins_with("law."): return S.law[k.substr(4)]
	if k.begins_with("mood."): return S.mood[k.substr(5)]
	if k.begins_with("me."): return g.me()[k.substr(3)]
	push_error("unknown value: " + k)
	return 0


func test(c: String) -> bool:
	var S := g.S
	if c == "": return true
	if c.begins_with("!"): return not test(c.substr(1))
	match c:
		"war": return S.wars.size() > 0
		"peace": return S.wars.is_empty()
		"vassal": return S.over != ""
		"up": return S.host.up
		"taster", "guard": return S[c]
		"vassals": return S.vassals.size() > 0
		"dread": return S.dread > 0
		"crowned": return S.flags.has("crowned")
		"rise": return g.career.on()
		"spy": return S.office.spymaster != ""
	if c.begins_with("flag."): return S.flags.has(c.substr(5))
	if c.begins_with("wonder."): return c.substr(7) in S.wonders
	if c.begins_with("custom."): return c.substr(7) in S.customs
	if c.begins_with("sanad."): return S.sanad.has(c.substr(6))
	if c.begins_with("tech."): return c.substr(5) in S.tech
	if c.begins_with("realm."): return S.R[c.substr(6)].alive
	if c.begins_with("trait."): return c.substr(6) in g.me().traits
	for op in [">=", "<=", "!=", ">", "<", "="]:
		var i := c.find(op)
		if i > 0:
			var a: Variant = value(c.left(i))
			var b := c.substr(i + op.length())
			if a is String: return (a == b) if op == "=" else a != b
			match op:
				">=": return a >= float(b)
				"<=": return a <= float(b)
				"!=": return a != float(b)
				">": return a > float(b)
				"<": return a < float(b)
				"=": return a == float(b)
	push_error("unknown test: " + c)
	return false


func fits(id: String, f: String) -> bool:
	var c := g.ch(id)
	match f:
		"any": return true
		"noble": return c.role in ["noble", "general", "brother"] and c.get("kin", "") == ""
		"man": return c.sex == "m"
		"woman": return c.sex == "f" and c.get("kin", "") == ""
		"court_her": return g.can_court(id)
		"wife": return c.get("wife", false)
		"close": return c.get("wife", false) or c.get("lover", false)
		"lover": return c.get("lover", false)
		"free_wife": return not c.get("wife", false)
		"free": return not c.get("wife", false) and not c.get("lover", false)
		"kin": return c.get("kin", "") != ""
		"brother": return c.get("kin", "") == "brother"
		"child": return c.get("kin", "") == "child"
		"heir": return id == g.S.heir
		"holder": return g.holder_of(id).size() > 0
		"nokin": return c.get("kin", "") == ""
		"landless": return g.holder_of(id).is_empty()
		"friend": return id == g.S.friend
		"other": return id != g.S.friend
		"leader": return g.S.host.leader == id
	if f in g.S.office: return g.S.office[f] == id
	if f in ["ulama"]: return c.group == f
	for op in ["<", ">", "="]:
		var i := f.find(op)
		if i > 0:
			var k := f.left(i)
			var v := f.substr(i + 1)
			if k == "trait": return v in c.traits
			if k == "id": return id == v
			if op == "=": return str(c.get(k, "")) == v
			var a: float = g.opinion(id) if k == "op" else (g.age(c) if k == "age" else float(c.get(k, 0)))
			return a < float(v) if op == "<" else a > float(v)
	push_error("unknown cast test: " + f)
	return false


func do_cast(e: Dictionary, have := {}) -> Variant:
	var out := have.duplicate()
	for c in e.cast:
		if out.has(c[0]): continue
		var a: Array = g.court().filter(func(id): return not id in out.values() and c[1].all(func(f): return fits(id, f)))
		if a.is_empty(): return null
		out[c[0]] = g.pick(a)
	return out


func place(kind: String) -> Variant:
	var m := g.mine()
	match kind:
		"capital": return g.S.cap
		"any": return g.pick(m)
		"far": m = m.filter(func(p): return p != g.S.cap)
		"unrest": m = m.filter(func(p): return g.S.P[p].unrest > 38)
		"held": m = m.filter(func(p): return g.S.P[p].holder != "")
		"new": m = m.filter(func(p): return g.S.t - g.S.P[p].conq < 30)
		"host": return g.S.host.at
		"court": return g.S.cap
		_:
			if kind.begins_with("path."): m = m.filter(func(p): return g.emp.path_of(p) == kind.substr(5))
			elif kind.begins_with("culture."): m = m.filter(func(p): return Data.provinces[p].culture in kind.substr(8).split("/"))
			else: m = m.filter(func(p): return Data.provinces[p].terrain == kind)
	return g.pick(m)


func realm(kind: String) -> Variant:
	if kind == "": return ""
	if kind == "patron": return g.career.patron() if g.career.on() else null
	if kind == "over": return g.S.over if g.S.over != "" else null
	if kind == "foe": return g.pick(g.S.wars.keys())
	if kind == "vassal": return g.pick(g.S.vassals)
	var n: Array = g.war.neighbours().filter(func(r): return r != g.S.over and not g.S.wars.has(r) and not r in g.S.vassals)
	return g.pick(n)


func ready(e: Dictionary) -> bool:
	if g.S.seen.has(e.id) and g.S.t - g.S.seen[e.id] < e.cd: return false
	if e.cat == "love" and g.me().sex != "m": return false
	if g.career.on() != (e.when == "rise") and e.when != "any": return false
	return e["if"].all(func(c): return test(c))


func pool(name: String, have: Dictionary) -> String:
	var a := []
	var old := []
	for id in Data.events:
		var e: Dictionary = Data.events[id]
		if e.pool != name: continue
		if not e["if"].all(func(c): return test(c)) or do_cast(e, have) == null: continue
		old.append(id)
		if not g.S.seen.has(id) or g.S.t - g.S.seen[id] > e.cd: a.append(id)
	if a.is_empty():
		old.sort_custom(func(x, y): return g.S.seen.get(x, -999) < g.S.seen.get(y, -999))
		return old[0]
	return g.pick(a)


func month() -> void:
	var S := g.S
	for l in S.later.duplicate():
		if S.t >= l.at:
			S.later.erase(l)
			if l.cast.values().all(func(c): return g.alive(c) and g.ch(c).at == "court"): S.queue.append(l)
	if S.queue.size() or S.battle.size(): return
	# story first, then a draw from everything that fits
	var bag := []
	var total := 0.0
	var love := 0.0
	for id in Data.events:
		var e: Dictionary = Data.events[id]
		if e.cat == "story" and ready(e) and not S.seen.has(id):
			if fire(id): return
		if e.w <= 0 or (e.cat != "" and e.cat == S.lastcat) or not ready(e): continue
		var w: float = e.w * (.35 if S.seen.has(id) else 1.0)
		if e.cat == "threat": w *= {"Calm": .4, "Normal": 1.0, "Wild": 1.8}[S.mode]
		# love needs somebody to be in love with; all of it together is at most a fifth of what can happen
		if e.cat == "love":
			if do_cast(e) == null: continue
			love += w
		bag.append([id, w])
		total += w
	if love > 0:
		var f: float = minf(1.0, (total - love) * .25 / love)
		for b in bag:
			if Data.events[b[0]].cat == "love": b[1] *= f
		total += love * (f - 1.0)
	S.quiet = S.get("quiet", 0) + 1
	if not g.roll(24 + S.quiet * 17): return
	for tries in 8:
		var r := g.rng.randf() * total
		for b in bag:
			r -= b[1]
			if r <= 0:
				if fire(b[0]):
					S.quiet = 0
					return
				break


func fire(id: String) -> bool:
	var e: Dictionary = Data.events[id]
	var c: Variant = do_cast(e)
	var p: Variant = place(e.p)
	var r: Variant = realm(e.r)
	if c == null or p == null or r == null: return false
	g.S.queue.append({"ev": id, "cast": c, "p": p, "r": r})
	g.S.lastcat = e.cat
	return true


# ------------------------------------------------------------ showing one

func fill(t: String, q: Dictionary) -> String:
	var S := g.S
	for k in q.get("cast", {}):
		var id: String = q.cast[k]
		var c := g.ch(id)
		if c.is_empty(): continue
		var f: bool = c.sex == "f"
		for w in [["he", "he", "she"], ["him", "him", "her"], ["his", "his", "her"], ["He", "He", "She"], ["His", "His", "Her"], ["man", "man", "woman"], ["son", "son", "daughter"], ["himself", "himself", "herself"]]:
			t = t.replace("{%s.%s}" % [k, w[0]], w[2] if f else w[1])
		t = t.replace("{%s}" % k, c.name).replace("{%s.first}" % k, Sim.short(c.name)).replace("{%s.people}" % k, Data.GROUP_NAME[c.group]).replace("{%s.bio}" % k, c.bio).replace("{%s.fear}" % k, c.fear)
		t = t.replace("{%s.land}" % k, ", ".join(g.holder_of(id).map(func(p): return Data.provinces[p].name)))
		if g.holder_of(id).is_empty(): t = t.replace("{%s.land}" % k, "his village")
	if q.get("p", "") != "": t = t.replace("{p}", Data.provinces[q.p].name)
	if q.get("r", "") != "" and S.R.has(q.r): t = t.replace("{r}", S.R[q.r].name).replace("{king}", S.R[q.r].ruler.split(",")[0])
	if q.get("g", "") != "": t = t.replace("{group}", Data.GROUP_NAME[q.g])
	if q.has("n"): t = t.replace("{n}", q.n)
	var m := g.me()
	t = t.replace("{boy}", g.career.boy() if g.career.on() else Career.COURT.get(S.get("patron_was", ""), {}).get("boy", "the old king's son")).replace("{how}", S.career.get("how", "a fever")).replace("{rank}", g.career.rank_name() if g.career.on() else g.title()).replace("{jati}", Data.samaj[S.jati].name if S.jati != "" else "your people")
	return t.replace("{me}", m.name).replace("{title}", g.title()).replace("{cap}", Data.provinces[S.cap].name).replace("{god}", "God" if m.faith == "M" else "the gods").replace("{heir}", g.ch(S.heir).get("name", "nobody"))


func chance(o: Dictionary) -> int:
	return clampi(50 + (g.me()[o.sk] - o.d) * 5, 5, 95)


const TIPS := {"gold": "lakh", "iqbal": "Iqbal", "men": "horse", "foot": "foot", "guns": "guns", "eleph": "elephants", "health": "health", "tech": "learning", "mercy": "mercy", "honour": "honour", "tyranny": "tyranny", "merit": "credit", "trust": "the king's trust", "sus": "whispers"}

## The costs and gains that are certain, in a few words.
const FN_TIPS := {"seize": "Whoever backs you is yours. You fight for the rest, now", "seize_boy": "Whoever backs you is yours. You fight for the rest, now", "regent": "About ten months to win over more provinces", "jagir": "One province of your own, as his vassal. The slow road", "rank": "You're promoted", "flee_king": "You lose a rank"}

func hint(x: String, q: Dictionary) -> String:
	var o := []
	for t in x.split(";", false):
		t = t.strip_edges()
		if t.begins_with("fn=") and FN_TIPS.has(t.substr(3)): o.append(FN_TIPS[t.substr(3)])
		var i := maxi(t.rfind("+"), t.rfind("-"))
		if i <= 0: continue
		var k := t.left(i)
		var v := t.substr(i)
		if TIPS.has(k): o.append("%s %s" % [v, TIPS[k]])
		elif k.begins_with("mood."):
			var gr: String = q.get("g", "") if k == "mood.g" else (g.ch(q.cast[k.substr(5)]).group if q.cast.has(k.substr(5)) else k.substr(5))
			if gr != "": o.append("%s %s" % [v, Data.GROUP_NAME[gr]])
		elif k.begins_with("s."): o.append("%s %s" % [v, "you" if k == "s.mine" else Data.samaj[k.substr(2)].name.replace("The people", "people")])
		elif k.begins_with("op.") and q.cast.has(k.substr(3)): o.append("%s %s" % [v, Sim.short(g.ch(q.cast[k.substr(3)]).name)])
		elif k.begins_with("love.") and q.cast.has(k.substr(5)): o.append("%s love" % v)
		elif k.begins_with("prov."): o.append("%s %s" % [v, k.substr(5).replace("prosp", "prosperity")])
	return ", ".join(o)


func need_gold(x: String) -> float:
	for t in x.split(";", false):
		if t.strip_edges().begins_with("gold-"): return float(t.strip_edges().substr(5))
	return 0


## The card at the front of the queue, ready to draw.
func current() -> Dictionary:
	if g.S.queue.is_empty(): return {}
	var q: Dictionary = g.S.queue[0]
	if not q.has("cast"): q.cast = {}
	var out := {"faces": q.cast.values().filter(func(c): return g.S.C.has(c)), "opts": [], "heard": [], "sure": false}
	if q.has("dyn"):
		var pl: Dictionary = g.plot.find(q.dyn.get("plot", ""))
		if pl.size():
			out.heard = pl.trail
			out.sure = pl.named
		out.merge({"title": fill(q.dyn.title, q), "text": fill(q.dyn.text, q), "img": q.dyn.img})
		for o in q.dyn.opts:
			out.opts.append({"t": fill(o.t, q), "tip": fill(o.get("tip", ""), q), "chance": o.get("chance", -1), "die": o.get("chance_die", -1.0), "cost": o.get("need", 0), "ok": g.S.gold >= o.get("need", 0)})
		_credit(out.opts)
		return out
	var e: Dictionary = Data.events[q.ev]
	out.merge({"title": fill(e.title, q), "text": fill(e.text, q), "img": e.img, "cat": e.cat, "who": ""})
	# a woman's own painting is the picture, when the scene is about her
	if q.cast.has("a") and g.ch(q.cast.a).get("sex", "m") == "f" and (e.id == "arrival_f" or e.pool.begins_with("court_") or e.cat == "love"): out.who = g.ch(q.cast.a).pic
	for i in e.opts.size():
		var o: Dictionary = e.opts[i]
		if not o["if"].all(func(c): return test(c)): continue
		out.opts.append({"i": i, "t": fill(o.t, q), "by": g.S.office.get(o.by, "") if o.by != "" else "", "tip": hint(o.ok[1], q) if o.sk == "" else "%s against %d" % [Sim.SKILL_NAME[o.sk], o.d], "chance": chance(o) if o.sk != "" else -1, "die": -1.0, "cost": need_gold(o.ok[1]), "ok": g.S.gold >= need_gold(o.ok[1])})
	_credit(out.opts)
	return out


## Somebody always lends to a king: when he can't pay for anything on the card, the cheapest choice is open on credit.
func _credit(opts: Array) -> void:
	if opts.is_empty() or opts.any(func(o): return o.ok): return
	var least: Dictionary = opts[0]
	for o in opts:
		if o.cost < least.cost: least = o
	least.ok = true
	least.tip = ("You'll borrow the money. " + least.tip).strip_edges()


## Take an option. Gives back what happened.
func choose(n: int) -> Dictionary:
	var card := current()
	var q: Dictionary = g.S.queue.pop_front()
	g.S.cards += 1
	var before := snap()
	var short: float = card.opts[n].cost - g.S.gold
	if short > 0:
		g.S.debt += short
		g.S.gold += short
	if q.has("dyn"):
		var t := g.act(q.dyn.opts[n].act)
		return {"text": fill(t, q), "changes": diff(before), "won": true}
	g.S.seen[q.ev] = g.S.t
	var o: Dictionary = Data.events[q.ev].opts[card.opts[n].i]
	var won: bool = o.sk == "" or g.roll(chance(o))
	for x in card.opts:
		var a: String = x.get("by", "")
		if a != "": g.add_mod(a, "You took their advice" if x.i == o_index(card, n) else "You didn't listen", 6 if x.i == o_index(card, n) else -3, 24)
	if o.sk != "" and won and g.roll(14) and g.me()[o.sk] < 20:
		g.me()[o.sk] += 1
	var res: Array = o.ok if won else o.no
	var text := fill(res[0], q)
	apply(res[1], q, Data.events[q.ev].title)
	return {"text": text, "changes": diff(before), "won": won, "checked": o.sk != ""}


func o_index(card: Dictionary, n: int) -> int: return card.opts[n].i


func snap() -> Dictionary:
	var d := {"gold": g.S.gold, "iqbal": g.S.iqbal, "horse": g.S.host.horse, "foot": g.S.host.foot, "guns": g.S.host.guns, "elephants": g.S.host.eleph, "health": g.me().health}
	for k in Sim.SKILLS: d[Sim.SKILL_NAME[k]] = g.me()[k]
	for k in Data.GROUPS: d[Data.GROUP_NAME[k]] = g.S.mood[k]
	return d


func diff(a: Dictionary) -> String:
	var b := snap()
	var o := []
	for k in a:
		var v: float = b[k] - a[k]
		if absf(v) >= .5: o.append("%+d %s" % [roundi(v), "lakh" if k == "gold" else ("Iqbal" if k == "iqbal" else k)])
	return "   ".join(o)


# ------------------------------------------------------------ doing things

func apply(s: String, q: Dictionary, label := "") -> void:
	var S := g.S
	label = fill(label, q)
	for raw in s.split(";", false):
		var t := raw.strip_edges()
		if t == "": continue
		if "=" in t:
			var k := t.get_slice("=", 0)
			var v := t.substr(k.length() + 1)
			match k:
				"next":
					var at := v.split("@")
					S.later.append({"at": S.t + int(at[1]) if at.size() > 1 else S.t, "ev": at[0], "cast": q.cast.duplicate(), "p": q.get("p", S.cap), "r": q.get("r", ""), "g": q.get("g", "")})
				"now": S.queue.push_front({"ev": v, "cast": q.cast.duplicate(), "p": q.get("p", S.cap), "r": q.get("r", "")})
				"flag": S.flags[v] = S.t
				"unflag": S.flags.erase(v)
				"law":
					S.law[v.get_slice(":", 0)] = v.get_slice(":", 1)
					g.recalc()
				"arrive":
					if S.pool.has(v): g.add_person(v)
				"fn": call("fn_" + v, q)
				_:
					if k.begins_with("plot."): g.plot.begin(q.cast[k.substr(5)], v if v != "any" else "")
					else: push_error("unknown effect: " + t)
			continue
		var i := maxi(t.rfind("+"), t.rfind("-"))
		if i <= 0:
			_do(t, q)
			continue
		var k := t.left(i)
		var v := float(t.substr(i))
		var who := k.get_slice(".", 1)
		if k.begins_with("op."):
			if who == "all":
				for c in g.court(): g.add_mod(c, label, v, 40)
			elif q.cast.has(who): g.add_mod(q.cast[who], label, v, 50)
		elif k.begins_with("love."):
			if q.cast.has(who): g.ch(q.cast[who]).love = clampf(g.ch(q.cast[who]).love + v, -100, 100)
		elif k.begins_with("mood."):
			var gr: String = who
			if who == "g": gr = q.get("g", "")
			elif q.cast.has(who): gr = g.ch(q.cast[who]).group
			if S.mood.has(gr): S.mood[gr] = clampf(S.mood[gr] + v, 0, 100)
		elif k.begins_with("s."):
			if who == "mine": who = S.jati
			if S.samaj.has(who): S.samaj[who] = clampf(S.samaj[who] + v, 0, 100)
		elif k == "support":
			if g.career.on():
				var o_: Array = g.owned(g.career.patron())
				if o_.size(): g.career.add_support(g.pick(o_), v)
		elif k.begins_with("prov."):
			var x: Dictionary = S.P[q.p]
			x[who] = clampf(x[who] + v, 0, 12 if who in ["farm", "trade"] else 100)
		elif k.begins_with("all."):
			for p in g.mine(): S.P[p][who] = clampf(S.P[p][who] + v, 0, 100)
		elif k.begins_with("me."): g.me()[who] = clampi(g.me()[who] + int(v), 1, 20)
		elif k.begins_with("glory."): g.ch(q.cast[who]).glory += v
		elif k == "score.r":
			if S.wars.has(q.r): S.wars[q.r].score += v
		else:
			match k:
				"gold": S.gold = maxf(0, S.gold + v)
				"iqbal": g.shine(v)
				"men": S.host.horse = maxi(0, S.host.horse + int(v))
				"foot": S.host.foot = maxi(0, S.host.foot + int(v))
				"guns", "eleph": S.host[k] = maxi(0, S.host[k] + int(v))
				"morale": S.host.morale = clampf(S.host.morale + v, 5, 100)
				"health":
					g.me().health += v
					if g.me().health <= 0: g.die("a body that had been asked for too much", ["It began with this: %s." % label])
				"merit", "trust", "sus":
					if g.career.on(): S.career[k] = clampf(S.career[k] + v, 0, 400 if k == "merit" else 100)
				"overop": S.over_op = clampf(S.over_op + v, 0, 100)
				"mercy", "honour": S[k] = clampi(S[k] + int(v), -6, 6)
				"tyranny", "dread": S[k] = clampf(S[k] + v, 0, 100)
				"tech":
					if S.focus != "": S.tprog[S.focus] = maxf(0, S.tprog.get(S.focus, 0.0) + v)
				"debt": S.debt = maxf(0, S.debt + v)
				"foe": if S.R.has(q.r): S.R[q.r].str = maxf(60, S.R[q.r].str * (1 + v / 100.0))
				_: push_error("unknown effect: " + t)


func _do(t: String, q: Dictionary) -> void:
	var S := g.S
	var k := t.get_slice(".", 0)
	var id: String = q.cast.get(t.get_slice(".", 1), "")
	match k:
		"kill": g.kill(id, "the business of \"%s\"" % Data.events[q.ev].title.to_lower())
		"leave":
			g.leave_posts(id)
			g.ch(id).at = "gone"
		"join": g.ch(id).at = "court"
		"jail":
			S.evidence[id] = "event"
			g.arrest(id)
		"give": g.grant(q.p, id)
		"ungive": g.S.P[q.p].holder = ""
		"wife":
			g.ch(id).wife = true
			S.mood[g.ch(id).group] = minf(100, S.mood[g.ch(id).group] + 8)
		"lover": g.ch(id).lover = true
		"unlove":
			g.ch(id).erase("lover")
			g.ch(id).love = -20
		"general": g.appoint("general", id)
		"evidence": S.evidence[id] = "event"
		"stopplot": S.plots = S.plots.filter(func(p): return p.head != id)
		"clue":
			for p in S.plots:
				if p.clues < 2:
					g.plot.clue(p)
					break
		"calm": S.plots = S.plots.filter(func(p): return p.prog > 60)
		"warnow": g.war.start_war(q.r, false)
		"claim": S.claims.append(q.p)
		"free": g.war.free_of_overlord()
		"nothing": pass
		_: push_error("unknown effect: " + t)


func fn_rank(_q):
	g.S.career.rank = mini(4, g.S.career.rank + 1)
	g.S.career.merit = maxf(g.S.career.merit, Career.NEED[g.S.career.rank])
	g.shine(5)
func fn_seize(_q): g.career.seize()
func fn_seize_boy(_q):
	g.S.honour -= 2
	g.S.tyranny += 10
	for p in g.owned(g.career.patron()): g.S.net[p] = clampf(g.career.support(p) + 22, 0, 100)
	g.career.seize()
func fn_regent(_q): g.career.fn_regent()
func fn_jagir(_q): g.career.jagir()
func fn_flee_king(_q):
	g.S.career.trust = 25.0
	g.S.career.sus = 20.0
	g.S.career.rank = 3
	g.S.career.merit = 80.0
	g.S.net = {}
func fn_darbar_end(_q): g.S.flags.erase("darbar")
func fn_peace_land(q): g.war.make_peace(q.r, "lose_land")
func fn_peace_gold(q): g.war.make_peace(q.r, "lose_gold")
func fn_peace_kneel(q): g.war.make_peace(q.r, "kneel")
func fn_peace_white(q): g.war.make_peace(q.r, "white")
func fn_peace_tribute(q): g.war.make_peace(q.r, "gold")

## Babur against Rana Sanga, spring 1527. Your men on either side of the scale.
func fn_khanwa_for(q): _khanwa(q.r, .16)
func fn_khanwa_out(_q): _khanwa("", 0.0)
func fn_khanwa_against(_q): _khanwa("mewar" if g.S.over == "mughal" else "mughal", .14)

func _khanwa(side: String, help: float) -> void:
	var p := .58 + (help if side == "mughal" else (-help if side == "mewar" else 0.0))
	var won := g.rng.randf() < p
	var a := "mughal" if won else "mewar"
	var d := "mewar" if won else "mughal"
	for i in 2: g.war._ai_take(a, d)
	g.S.R[d].str *= .45
	g.S.R[a].str *= .8
	g.S.flags["khanwa_mughal" if won else "khanwa_mewar"] = g.S.t
	var mine: bool = side == a
	if side != "": 
		g.S.host.horse = int(g.S.host.horse * (.9 if mine else .72))
		g.shine(12 if mine else -4)
		if mine: g.S.gold += 8
	g.S.queue.push_front({"dyn": {"title": "Khanwa", "img": "battle", "text": "%s\n\n%s" % [
		"Babur's carts are chained together, with the guns between them. Rana Sanga's horsemen come on all morning, wave after wave, and all morning the carts are still there. By evening the greatest army in Hindustan is a line of dust going west." if won else "Rana Sanga's charge goes through the carts like a river through a fence. They say that Babur had poured away his wine and sworn off it for ever before the battle. They say that he asked for some afterwards.",
		("You were there, on the winning side. For the rest of your life you'll only have to say the name of the place." if mine else "You were there, on the losing side, and you brought most of your people home. That's worth something. It isn't worth much.") if side != "" else "You weren't there. Everyone's very polite about it."],
		"opts": [{"t": "So that's how the world is now", "act": ["nop"]}]}, "cast": {}})


func fn_league(_q):
	for r in g.S.flags.get("leaguers", []): g.war.start_war(r, false)
func fn_league_one(q): g.war.start_war(q.r, false)
func fn_guard(_q): g.S.guard = true
func fn_taster(_q): g.S.taster = true

## A match made by letter: a noblewoman of your own age arrives already fond of you.
func fn_bride(_q):
	var free: Array = g.S.pool.keys().filter(func(c): return Data.people[c].sex == "f" and Data.people[c].role == "noble")
	var id: String
	if free.size():
		id = g.pick(free)
		g.add_person(id)
	else: id = g.make_person(g.pick(Data.NOBLES), "f", clampi(g.age(g.me()) - 1, 22, 34))
	g.ch(id).love = 38.0
	g.S.queue.push_front({"ev": "arrival_f", "cast": {"a": id}, "p": g.S.cap, "r": ""})
