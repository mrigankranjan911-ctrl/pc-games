extends SceneTree
## Lords, what they want, and bringing a king down by talking. godot --headless --path . -s res://tests/faction_test.gd -- [rules | realm]

var bad := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		bad += 1
		printerr("FAILED: " + what)


func begin(sd: int) -> World:
	var w := World.new()
	w.begin({name = "Veer", sex = "m", age = 23, faith = "H", samaj = "rajputs", home = "agra", past = "soldier", face = "-", wild = 1}, sd)
	w.s.at = "agra"
	return w


func run(w: World, days: int) -> void:
	for i in days * 2:
		w.step(0.5)
		w.s.goods.grain = 5
		w.s.money = maxi(w.s.money, 300)


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	if a.is_empty() or a[0] == "rules": rules()
	for r in (["bijapur", "golconda", "mewar", "aurangzeb"] if a.is_empty() else ([a[0]] if a[0] != "rules" else [])): talk(r)
	print("FACTION TESTS FAILED: %d" % bad if bad else "ALL FACTION TESTS PASSED")
	quit(1 if bad else 0)


func rules() -> void:
	var w := begin(4)
	for id in w.s.lords:
		check(w.s.lords[id].has("mood"), id + " has a mood")
		var y := Factions.why(w, id, Factions.facts(w, w.s.lords[id].realm))
		check(World.data.lords[id].rank == "ruler" or y[1] != "", id + " can say why")
		check(Factions.WANT.has(World.data.lords[id].wants), id + "'s want has words")
	var two := 0
	for r in w.s.realms:
		var sum := 0.0
		var n := 0
		for k in Factions.KINDS:
			sum += Factions.share(w, r, k)
			n += int(not Factions.members(w, r, k).is_empty())
		check(Factions.lords(w, r).is_empty() or absf(sum - 1.0) < 0.01, r + "'s shares add up")
		two += int(n >= 2)
	print("%d of %d courts have two or more factions" % [two, w.s.realms.size()])
	# Every demand, yes and no, at a king's court and at yours
	for what in [["swords", "war"], ["quiet", "peace"], ["quiet", "taxes"], ["hungry", "gold"], ["hungry", "post"]]:
		for yes in [true, false]:
			var o := begin(5)
			var r := "bijapur"
			var foe := "golconda"
			if what[1] == "peace": o.s.wars[World.pair(r, foe)] = o.s.day
			else: o.s.wars.erase(World.pair(r, foe))
			o.s.realms[r].levy = true
			var m := Factions.mood(o, r, what[0])
			Factions.answer(o, r, what[0], {what = what[1], who = foe, text = ""}, yes)
			if not Factions.members(o, r, what[0]).is_empty():
				check((Factions.mood(o, r, what[0]) > m) == yes, "%s %s moves them" % [what[1], yes])
			if what[1] == "war": check(o.at_war(r, foe) == yes, "war follows")
			if what[1] == "peace": check(o.at_war(r, foe) != yes, "peace follows")
			if what[1] == "taxes": check(o.s.realms[r].levy != yes, "taxes follow")
	# Speaking moves the odds, both ways
	var d := {what = "gold", who = "", text = "x"}
	w.s.at = "delhi"
	w.s.renown = 60
	check(Factions.bar(w, "dara") == "", "you may speak: " + Factions.bar(w, "dara"))
	var was := Factions.odds(w, "dara", "hungry", d)
	Factions.speak(w, "dara", "hungry", 1)
	check(Factions.odds(w, "dara", "hungry", d) > was, "speaking helps")
	check(Factions.bar(w, "dara") != "", "once a month")
	# Refused twice, they go
	var o := begin(6)
	for id in Factions.members(o, "bijapur", "swords"): o.s.lords[id].mood = 20.0
	var had := Factions.lords(o, "bijapur").size()
	for i in 2: Factions.answer(o, "bijapur", "swords", {what = "war", who = "golconda", text = ""}, false)
	check(Factions.lords(o, "bijapur").size() < had, "they walk out")
	# Opening the gates moves a city and starts a war
	Factions.open_gates(o, "surat", "marwar")
	check(o.s.cities.surat.realm == "marwar" and o.at_war("marwar", "murad"), "the gates open")
	# Your own court
	o.s.own = "mine"
	o.s.own_name = "Agra"
	Reign.begin(o)
	o.s.cities.agra.realm = "mine"
	for id in ["jafar", "bahadur", "raghunath"]: Factions.move(o, id, "mine")
	run(o, 120)
	check(not Factions.facts(o, "mine").is_empty() and o.s.reign.has("court"), "your lords have a court too")
	# An old save has no moods
	var z: World = begin(7)
	for id in z.s.lords: z.s.lords[id].erase("mood")
	for r in z.s.realms: z.s.realms[r].erase("court")
	Estate.catch_up(z)
	run(z, 40)
	check(z.s.lords.jafar.has("mood"), "old saves catch up")


## A man with a good tongue and no sword works on one king for a year. What's left, against the same year without him?
func talk(r: String) -> void:
	var out := [[0, 0, 0, 0], [0, 0, 0, 0], [0, 0, 0, 0]]
	for sd in 4: for me in 3:      # six worlds, because one proves nothing
		var w := begin(11 + sd)
		w.s.skill.talk = 6
		w.s.skill.charm = 4
		w.s.renown = 150.0
		w.s.money = 6000
		if me == 2:      # and he's called in a loan first
			w.s.realms[r].gold = 0.0
			Purse.lend(w, r)
			Purse.shame(w, Purse.owes(w, r))
		var spent := 0
		var went := 0
		for half in 26:      # once a fortnight he's in one of this king's cities
			run(w, 14)
			if not me or not w.s.realms[r].alive: continue
			var held := Purse.cities(w, r)
			w.s.at = held[half % held.size()]
			w.s.realms[r].rel = maxf(w.s.realms[r].rel, -50.0)      # he takes care not to be banned
			if Factions.bar(w, r) == "":
				var top := ""      # against whoever's angriest, so that they're refused
				for k in ["swords", "quiet", "hungry"]:
					if not Factions.demand(w, r, k).is_empty() and (top == "" or Factions.mood(w, r, k) < Factions.mood(w, r, top)): top = k
				if top != "": Factions.speak(w, r, top, -1)
			var men := Factions.lords(w, r).filter(func(id): return World.data.lords[id].city in held)
			men.sort_custom(func(a, b): return Factions.tempt_odds(w, a) > Factions.tempt_odds(w, b))
			for id in men.slice(0, 2):      # the two likeliest: a present, or the question
				if Factions.tempt_odds(w, id) >= 45:
					went += int(Factions.tempt(w, id))
				else:
					w.like_lord(id, (6 + w.best("talk")) * (2 if World.data.lords[id].wants == "gold" else 1))
					spent += {great = 120, zamindar = 50}[World.data.lords[id].rank]
		var got := [Purse.cities(w, r).size(), Factions.lords(w, r).size(), int(w._strength(r)), int(not w.s.realms[r].alive)]
		for i in 4: out[me][i] += got[i]
		if me and sd == 0: print("%s: talked away %d lords, for %d rupees in presents" % [r, went, spent])
	print("%s after a year in four worlds, [cities, lords, men, times finished]: left alone %s, talked at %s, and ruined first %s" % [r, out[0], out[1], out[2]])
	check(r == "mewar" or out[1][1] < out[0][1] * 0.85, "talking hurts " + r)      # Mewar's lords want honour, and honour isn't for sale
	check(out[2][1] < out[0][1] * 0.75, "money and talk together hurt " + r)
