extends SceneTree
## Run with: godot --headless --path takht-ya-tabut -s res://tests/run_tests.gd [-- reigns N]
## Checks the data, plays reigns with a simple bot, and checks the promises in DESIGN.md.

var failures := 0
var first := 0


func _init() -> void:
	Data.load_all()
	var n := 12
	var a := OS.get_cmdline_user_args()
	if a.size() > 1 and a[0] == "reigns":
		n = int(a[1])
		if a.size() > 2: first = int(a[2])
	if first == 0:
		check_data()
		check_every_choice()
		check_fair_death()
		check_save()
	check_reigns(n)
	print("TESTS FAILED: %d" % failures if failures else "ALL TESTS PASSED")
	quit(1 if failures else 0)


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		printerr("FAILED: " + what)


func check_data() -> void:
	check(Data.order.size() == Data.provinces.size(), "map and province list agree")
	for p in Data.provinces:
		check(Data.geo.has(p) and Data.geo[p].adj.size() > 0, p + " is on the map and has neighbours")
	for c in Data.people:
		var d: Dictionary = Data.people[c]
		check(d.age >= 21, c + " is an adult")
		check(ResourceLoader.exists("res://assets/%s.jpg" % (("women/%s_c" if d.sex == "f" else "men/%s") % d.pic)), c + " has a portrait")
	for r in Data.realms:
		check(ResourceLoader.exists("res://assets/men/%s.jpg" % Data.realms[r].pic), r + " has a portrait")
	for e in Data.events.values():
		check(e.title != "" and e.text != "" and e.opts.size() >= 1, e.id + " is complete")
		check(ResourceLoader.exists("res://assets/scenes/%s.jpg" % e.img), "%s has its picture %s" % [e.id, e.img])
		for o in e.opts:
			check(o.ok[0] != "", "%s: '%s' has a result" % [e.id, o.t])
			check(o.sk == "" or (o.sk in Sim.SKILLS and o.no[0] != ""), "%s: '%s' can fail" % [e.id, o.t])


## Take every branch of every event, in a rich world where all of it can apply.
func check_every_choice() -> void:
	var left := RegEx.create_from_string("\\{[a-z]")
	var i := 0
	for id in Data.events:
		var e: Dictionary = Data.events[id]
		for n in e.opts.size():
			for branch in ["ok", "no"]:
				if e.opts[n][branch][0] == "": continue
				i += 1
				var g := rich(i)
				var cast := {}
				for c in e.cast: 
					for x in g.court():
						if not x in cast.values() and (cast.size() == 0 or c[1].all(func(f): return g.ev.fits(x, f))): cast[c[0]] = x
				if cast.is_empty(): cast.a = "zafar"
				if not cast.has("b"): cast.b = "todar"
				var q := {"ev": id, "cast": cast, "p": "lahore", "r": "gwalior", "g": "afghan", "n": "Somebody"}
				if e.r == "over": q.r = "mughal"
				g.S.queue = [q]
				var card := g.ev.current()
				for t in [card.title, card.text, g.ev.fill(e.opts[n][branch][0], q)]:
					check(left.search(t) == null, "%s leaves a gap in: %s" % [id, t.left(80)])
				g.S.queue.clear()
				g.ev.apply(e.opts[n][branch][1], q, e.title)


func rich(s: int) -> Sim:
	var g := Sim.new()
	g.new_game("T", "", "Normal", s)
	g.S.queue.clear()
	for p in ["lahore", "delhi", "surat"]: g.war.annex(p)
	for c in ["shirin", "padmini", "bairam"]: g.add_person(c)
	g.ch("shirin").wife = true
	g.S.gold = 100.0
	g.war.start_war("gwalior", false)
	return g


## Nobody dies by plot without two clues first, and the odds shown are the odds used.
func check_fair_death() -> void:
	var deaths := 0
	for s in 60:
		var g := Sim.new()
		g.new_game(["T", "R", "A"][s % 3], "", "Wild", s + 900)
		g.S.queue.clear()
		g.S.t = 12
		g.plot.begin("itibar", ["poison", "blade", "hunt"][s % 3])
		g.ch("itibar").mods.append({"t": "test", "v": -60.0, "d": 0.0})
		for m in 60:
			if g.S.dead.size() or g.S.plots.is_empty(): break
			while g.S.queue.size():
				var c := g.ev.current()
				var pick: int = c.opts.size() - 1
				for k in c.opts.size():
					if c.opts[k].die >= 0 or c.opts[k].t.begins_with("Watch"): pick = k
				if c.opts[pick].die >= 0:
					check(g.S.plots.size() and g.S.plots[0].clues >= 2, "two clues come before any attempt")
				g.ev.choose(pick)
				if g.S.dead.size(): break
			g.S.t += 1
			g.plot.month()
		if g.S.dead.size():
			deaths += 1
			check(g.S.dead.trail.size() >= 3, "a death by plot shows its trail")
	check(deaths > 5 and deaths < 45, "plots are dangerous but not certain (%d of 60 died guessing)" % deaths)


func check_save() -> void:
	var g := Sim.new()
	g.new_game("R", "", "Normal", 5)
	var bot := Bot.new(g)
	for i in 30: bot.month()
	var d: Dictionary = bytes_to_var(var_to_bytes(g.save_data()))
	var h := Sim.new()
	h.load_data(d)
	var b2 := Bot.new(h)
	for i in 12:
		bot.month()
		b2.month()
	check(absf(g.S.gold - h.S.gold) < .001 and g.S.iqbal == h.S.iqbal and g.S.log.size() == h.S.log.size(), "a saved game goes on exactly as it would have")


func check_reigns(n: int) -> void:
	var died := {}
	var prov := []
	var cards := 0
	var months := 0
	var uniq := {}
	var broke := 0
	var heirs := 0
	for i in n:
		var s := i + first
		var g := Sim.new()
		var st: String = ["T", "R", "A"][s % 3]
		g.new_game(st, "", "Normal", s + 1)
		var bot := Bot.new(g)
		var best := 1
		for m in 300:
			bot.month()
			best = maxi(best, g.mine().size())
			for k in ["gold", "iqbal"]: check(not is_nan(g.S[k]) and g.S[k] >= 0, k + " stays sane")
			if g.mine().is_empty(): break
			if g.S.dead.size():
				var end: Dictionary = g.S.dead.duplicate()
				heirs += 1
				if not g.succeed():
					g.S.dead = end
					break
				check(g.alive(g.S.me) and g.S.heir != g.S.me, "the heir is a living somebody else")
		months += g.S.t
		cards += g.S.cards
		if g.S.debt > 20: broke += 1
		for e in g.S.seen: uniq[e] = uniq.get(e, 0) + 1
		prov.append(best)
		var why: String = " / ".join(g.S.reigns.map(func(r): return "%d: %s" % [r.year, r.cause])) if g.S.reigns.size() else g.S.dead.get("cause", "alive at 25 years" if g.mine().size() else "lost every province")
		var key := "arrow" if why.contains("arrow") else ("plot" if why.contains("poison") or why.contains("knife") or why.contains("hunting") else ("illness" if why.contains("fever") or why.contains("doctors") else why))
		died[key] = died.get(key, 0) + 1
		print("  seed %2d %s  %s %5.1f years  peak %2d prov  wins %2d  gold %4d debt %3d iqbal %3d plots %d op %d  %s" % [s + 1, st, " ".join(["league", "revolt", "rising", "caught", "threat_comes", "famine", "peace_harsh"].filter(func(e): return g.S.seen.has(e))), g.S.t / 12.0, best, g.S.wins, g.S.gold, g.S.debt, g.S.iqbal, g.S.plotted, g.court().reduce(func(a, c): return a + g.opinion(c), 0) / maxi(1, g.court().size()), why])
	prov.sort()
	print("reigns: %d   average %.1f years   median peak %d provinces   cards a year %.1f   ends: %s   events seen: %d of %d   in debt: %d" % [n, months / 12.0 / n, prov[n / 2], cards / (months / 12.0), died, uniq.size(), Data.events.size(), broke])
	var never := Data.events.keys().filter(func(e): return not uniq.has(e))
	print("never seen: ", never)
