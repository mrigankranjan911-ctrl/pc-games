class_name Plots
extends RefCounted
## People who want you gone. Rule: nothing here can kill you before two clues have reached you.

var g: Sim
const KIND := {"poison": "poison", "blade": "a knife", "hunt": "an accident on a hunt", "revolt": "a rising"}
const WAY := {
	"poison": {"cup": ["In the lower town an apothecary sold a great deal of datura seed to a man with clean hands. It has no colour in wine.", "Leave the cup. Say that you've sworn off wine till the new moon"],
		"robe": ["A dyer was paid in gold to steep one silk coat. The skin's coming off his hands.", "Take the robe of honour, and don't put it on"],
		"paan": ["A betel-seller's boy was found asleep in the street with green lips. He'd been told not to taste the leaves.", "Take the paan, and palm it to the dog"]},
	"blade": {"bed": ["Somebody has oiled the hinges on the garden side of your bedroom. The household didn't.", "Sleep in the guardroom tonight"],
		"prayer": ["A man's been asking which door you use when you go to pray, and whether you take off your sword.", "Pray in your own rooms today"],
		"bath": ["The bath-house has a new attendant. He has very good shoulders, and he doesn't know where the towels are.", "Send the bath attendants away"]},
	"hunt": {"girth": ["Your groom saw somebody in the tack room at night. Nothing was taken. He's checked twice.", "Change saddles with a trooper"],
		"arrow": ["A fletcher made one arrow with no maker's mark, and was paid as if it were a hundred.", "Keep to the open ground, away from the thickets"],
		"elephant": ["A mahout was seen feeding your elephant something out of a covered dish. He's bought his mother a house.", "Send the elephant away, and ride"]}}
const FEEL := {"poison": "Three cooks in one month have remembered sick mothers in other towns.", "blade": "The guard list has been changed. It's a small change. Nobody will say who asked.", "hunt": "Somebody's very keen that you should get out more. The air, they say. The deer.",
	"revolt": "Grain's going into a fort that isn't expecting a siege."}


func _init(sim: Sim) -> void: g = sim


func month() -> void:
	var S := g.S
	var k: float = {"Calm": .55, "Normal": 1.0, "Wild": 1.5}[S.mode]
	if S.t > 10 and S.plots.size() < 3 and S.mode != "":
		for id in g.court():
			if S.plots.any(func(p): return p.head == id or id in p.backers): continue
			var c := g.ch(id)
			if c.get("hold", false) or "loyal" in c.traits and g.opinion(id) > 12: continue
			var o := g.opinion(id)
			var heir: bool = id == S.heir and "ambitious" in c.traits
			# the mighty are tempted sooner
			var line: float = 32 + (8 if heir else 0) + clampf((g.power(id) - 12) * .6, 0, 15) * (1.0 if "ambitious" in c.traits or "greedy" in c.traits or "vengeful" in c.traits else .4)
			if o >= line: continue
			var p: float = (line + 2 - o) * .10 * k * (1.4 if "ambitious" in c.traits else 1.0) * (1.3 if "vengeful" in c.traits else 1.0) * (1 + g.mod("plot"))
			if g.roll(p): begin(id)
	for p in S.plots.duplicate():
		if S.dead.size(): return
		if not S.plots.has(p): continue
		var c := g.ch(p.head)
		if g.opinion(p.head) > 58 and p.prog < 90:
			S.plots.erase(p)
			g.note("Something that was being whispered has stopped being whispered.", "good")
			continue
		p.prog += 5.0 + c.int * .2 + p.backers.size() * 1.5
		if p.backers.size() < 3 and g.roll(14):
			var b: Array = g.court().filter(func(x): return x != p.head and not x in p.backers and g.opinion(x) < 36 and not g.ch(x).get("hold", false))
			if b.size(): p.backers.append(g.pick(b))
		if p.clues == 0 and p.prog >= 34: clue(p)
		elif p.clues == 1 and p.prog >= 68: clue(p)
		elif p.clues == 2 and not p.named and g.roll(5 + 40 * g.mod("clue")):
			p.named = true
			S.evidence[p.head] = "plot"
			g.note("A name has reached you: %s." % c.name, "bad")
		if p.prog >= 100 and p.clues >= 2 and S.t - p.lastclue >= 2: strike(p)


func begin(id: String, kind := "") -> void:
	var c := g.ch(id)
	g.S.plotted += 1
	if kind == "":
		if g.holder_of(id).size() and g.power(id) > 16 and g.roll(60): kind = "revolt"
		elif "deceitful" in c.traits or "clever" in c.traits or c.sex == "f": kind = "poison" if g.roll(65) else "blade"
		else: kind = "blade" if g.roll(50) else "hunt"
	g.S.plots.append({"id": "p%d" % (g.S.t * 10 + g.S.plots.size()), "head": id, "kind": kind, "way": "" if kind == "revolt" else g.pick(WAY[kind].keys()), "backers": [], "prog": 0.0, "clues": 0, "named": false, "lastclue": -9, "trail": []})


func find(id: String) -> Dictionary:
	for p in g.S.plots:
		if p.id == id: return p
	return {}


func suspects(p: Dictionary) -> Array:
	if p.has("sus"):
		var a: Array = p.sus.filter(func(x): return g.alive(x))
		return a
	var o: Array = g.court().filter(func(x): return x != p.head and g.opinion(x) < 55)
	o.sort_custom(func(a, b): return g.opinion(a) < g.opinion(b))
	var s: Array = o.slice(0, 2)
	s.append(p.head)
	s.sort()
	p.sus = s
	return s


func clue(p: Dictionary) -> void:
	p.clues += 1
	p.lastclue = g.S.t
	var t: String
	var sharp: bool = g._of("spymaster", "int") >= 12 or g.mod("clue") >= .25
	if p.clues == 1:
		t = FEEL[p.kind]
		if sharp: t += "\n\n\"It's one of three,\" says your spymaster, and names them: %s." % ", ".join(suspects(p).map(func(x): return g.ch(x).name))
	else:
		t = WAY[p.kind][p.way][0] if p.kind != "revolt" else "Two captains have been offered a year's pay to have a cough on the day that you call them."
		if g.roll(25 + 90 * g.mod("clue") + (15 if sharp else 0)):
			p.named = true
			g.S.evidence[p.head] = "plot"
			t += "\n\nThis time there's a name with it: %s." % g.ch(p.head).name
	p.trail.append("%s: %s" % [g.date(), t.split("\n")[0]])
	var o := [{"t": "Put everyone on it", "act": ["dig", p.id], "chance": dig_odds(p), "tip": "3 lakh. Success gives you the name", "need": 3}]
	if p.named: o = [{"t": "Arrest {a.him} now", "act": ["seize", p.id], "tip": "You have proof. Nobody can call it tyranny"}, {"t": "Give {a.him} what {a.he} wants", "act": ["buy", p.id], "tip": "6 lakh and your pride", "need": 6}]
	o.append({"t": "Watch, and wait", "act": ["nop"], "tip": "The Secrets page keeps every clue"})
	g.S.queue.append({"dyn": {"title": "A small thing" if p.clues == 1 else "Not such a small thing", "img": "act_gossip" if p.clues == 1 else "kitchen", "text": t, "opts": o, "plot": p.id}, "cast": {"a": p.head}})


func dig_odds(p: Dictionary) -> int:
	return clampi(roundi(30 + (g._of("spymaster", "int") - 9) * 5 + p.clues * 8 - (g.ch(p.head).int - 10) * 3 + g.mod("clue") * 40), 8, 95)


func dig(id: String) -> String:
	var p := find(id)
	if p.is_empty(): return "It's gone quiet."
	if g.S.gold < 3: return "You need 3 lakh."
	g.S.gold -= 3
	if g.S.office.spymaster in [p.head] + p.backers: return "Your spymaster looks into it, very thoroughly, and finds nothing at all. Nothing at all."
	if g.roll(dig_odds(p)):
		p.named = true
		g.S.evidence[p.head] = "plot"
		return "It takes nine days and most of the money. The name's %s." % g.ch(p.head).name
	p.prog += 4
	return "Everyone's asked. Everyone's shocked. Someone, now, is being more careful."


func seize(id: String) -> String:
	var p := find(id)
	return g.arrest(p.head) if p.size() else ""


func buy(id: String) -> String:
	var p := find(id)
	if p.is_empty(): return ""
	g.S.gold -= 6
	g.add_mod(p.head, "You paid for their friendship", 20 if "greedy" in g.ch(p.head).traits else 12, 40)
	if g.opinion(p.head) > 34 or g.roll(45):
		g.S.plots.erase(p)
		return "Neither of you mentions it. %s has seconds of everything at dinner, and so do you, and it's nearly funny." % g.ch(p.head).name
	return "The money's taken. The smile stays exactly where it was."


# ------------------------------------------------------------ the attempt

func strike(p: Dictionary) -> void:
	var c := g.ch(p.head)
	if p.kind == "revolt":
		g.S.plots.erase(p)
		if g.holder_of(p.head).is_empty(): return
		revolt(p.head, p.trail, p.backers)
		return
	var scene: Array = {
		"poison": ["The feast of the new carpets", "mehfil", "%s has asked you to dinner, and has gone to so much trouble. There's Shiraz wine in your own cup. There's a robe of honour across a servant's arms. There's paan in silver leaf, for afterwards."],
		"blade": ["An ordinary day", "morning", "It's a day with nothing written in it. You'll go to prayers, and the bath, and bed. %s bowed to you this morning a little lower than usual."],
		"hunt": ["A good day for a hunt", "hunt", "%s has found a tiger and won't hear of your missing it. Your horse is saddled. Your elephant's painted. There are thickets on both sides of the river, full of birds."]}[p.kind]
	var o := []
	for w in WAY[p.kind]:
		o.append({"t": WAY[p.kind][w][1], "act": ["attempt", p.id, w], "chance_die": strike_odds(p, w)})
	o.append({"t": "Send word that you're ill", "act": ["cry_off", p.id], "tip": "-6 Iqbal. They'll have to begin again"})
	if p.named: o.append({"t": "Smile, and signal the guards", "act": ["seize", p.id], "tip": "You know who it is, and you have proof"})
	g.S.queue.append({"dyn": {"title": scene[0], "img": scene[1], "text": scene[2] % c.name, "opts": o, "plot": p.id}, "cast": {"a": p.head}})


## The risk as your spies see it. If they found the name, it's the truth. Otherwise all three show the average, and only the clue tells you which is safe.
func strike_odds(p: Dictionary, w: String) -> float:
	var bad := bad_odds(p)
	return snappedf((2.0 if w == p.way else bad) if p.named else (bad * 2 + 2) / 3.0, 1)


func bad_odds(p: Dictionary) -> float:
	var b := 55.0
	if p.kind == "poison" and g.S.taster: b *= .45
	if p.kind != "poison" and g.S.guard: b *= .55
	return b


func attempt(id: String, w: String) -> String:
	var p := find(id)
	if p.is_empty(): return ""
	var c := g.ch(p.head)
	var risk := 2.0 if w == p.way else bad_odds(p)
	g.S.plots.erase(p)
	if g.roll(risk):
		var how: String = {"poison": "poison, at %s's table", "blade": "a knife in the back, and %s paid for it", "hunt": "a hunting accident that %s had arranged"}[p.kind] % c.name
		var tr: Array = p.trail.duplicate()
		tr.append("%s: it was %s." % [g.date(), {"cup": "the cup", "robe": "the robe", "paan": "the paan", "bed": "the bedroom door", "prayer": "the door you use for prayers", "bath": "the bath attendant", "girth": "the saddle girth", "arrow": "the arrow from the thicket", "elephant": "the elephant"}[p.way]])
		tr.append("Why: " + why(p.head))
		g.die(how, tr)
		return ""
	g.S.evidence[p.head] = "plot"
	g.S.iqbal = minf(100, g.S.iqbal + 8)
	var line: String = {"cup": "You leave the cup. A moth drinks from it, and doesn't leave.", "robe": "The servant who carried the robe is being sick in the garden.", "paan": "The dog's eaten it. You liked that dog.", "bed": "At three in the morning there's a man in your bedroom, stabbing a pillow very seriously.", "prayer": "At the door that you didn't use, your guards find a man with his shoes on.", "bath": "Under the towels there's a knife as long as your forearm.",
		"girth": "The trooper's saddle goes at the first ditch. The girth's been cut three parts through.", "arrow": "The arrow comes out of the thicket and through the place where you'd have been.", "elephant": "The elephant goes mad at noon. It takes an hour, and a wall."}[p.way] if w == p.way else "It's luck, and nothing else. You'd guessed wrong. %s" % {"poison": "You're ill for a week, and you live.", "blade": "The knife hits a rib.", "hunt": "You land in a river."}[p.kind]
	if w != p.way: g.me().health = maxf(10, g.me().health - 30)
	g.S.queue.push_front({"ev": "caught", "cast": {"a": p.head}, "p": g.S.cap, "r": ""})
	return line


func cry_off(id: String) -> String:
	var p := find(id)
	g.S.iqbal = maxf(0, g.S.iqbal - 6)
	if p.size():
		p.prog = 45.0
		p.clues = 1
		p.way = g.pick(WAY[p.kind].keys())
	return "You lie in bed with nothing wrong with you, listening to them be sorry about it. They'll try something else."


func why(id: String) -> String:
	var r := g.reasons(id).filter(func(x): return x[1] < 0)
	r.sort_custom(func(a, b): return a[1] < b[1])
	return ", ".join(r.slice(0, 3).map(func(x): return "%s (%d)" % [x[0].to_lower(), x[1]])) if r.size() else "ambition, and nothing you did"


func revolt(id: String, _trail := [], backers := []) -> void:
	var c := g.ch(id)
	var land := g.holder_of(id)
	for b in backers: land += g.holder_of(b)
	land = land.filter(func(p): return p != g.S.cap)
	g.S.plots = g.S.plots.filter(func(p): return p.head != id)
	if land.is_empty(): return
	for b in [id] + backers:
		g.leave_posts(b)
		g.ch(b).at = "gone"
	var r := g.war.secede(land, c, "%s's rebels" % Sim.short(c.name))
	g.S.queue.append({"ev": "revolt", "cast": {"a": id}, "p": land[0], "r": r})
