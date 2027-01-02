extends SceneTree
## Runs the campaign for three years without a screen: godot --headless --path talwar -s res://tests/world_test.gd

var failures := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		printerr("FAILED: " + what)


static func hero(over := {}) -> Dictionary:
	var h := {name = "Test", sex = "m", age = 25, faith = "H", samaj = "jats", home = "agra", past = "soldier", face = "", wild = 1}
	h.merge(over, true)
	return h


func _init() -> void:
	World.load_data()
	for t in ["cities", "villages", "lords", "kin", "comps"]:
		print("  ", t, " ", World.data[t].size())
	check(World.data.comps.values().filter(func(c): return c.sex == "f").size() >= 20, "twenty women companions or more")
	for v in World.data.villages.values():
		check(World.land_code(v.at) != 0, v.id + " is on land")
	for a in ["kabul", "dhaka", "madurai", "surat"]:
		for b in World.data.cities:
			var from: Vector2 = World.data.cities[a].at
			for p in World.route(from, World.data.cities[b].at):
				check((p as Vector2).is_finite(), "routes are finite")
	var only := OS.get_cmdline_user_args()
	for part: String in ["years", "trade", "marriage", "saving", "talking", "sieges", "ruling", "past", "kingdoms"]:
		if only.is_empty() or part in only:
			call(part)
	print("WORLD TESTS FAILED: %d" % failures if failures else "ALL WORLD TESTS PASSED")
	quit(1 if failures else 0)


func years() -> void:
	for sd in 3:
		var w := World.new()
		w.begin(hero(), sd + 1)
		w.s.at = "agra"
		var t0 := Time.get_ticks_msec()
		var worst := 0
		var owners := {}
		for i in 1095 * 4:
			var t1 := Time.get_ticks_usec()
			w.step(0.25)
			worst = maxi(worst, Time.get_ticks_usec() - t1)
			w.s.money = 500
		for c in w.s.cities:
			owners[w.s.cities[c].realm] = owners.get(w.s.cities[c].realm, 0) + 1
			for g in w.s.cities[c].mult:
				check(w.s.cities[c].mult[g] >= 0.34 and w.s.cities[c].mult[g] < 3.3, "prices stay sane")
		var falls := w.news.filter(func(n): return n.kind == "news" and "has fallen" in n.text).size()
		print("  three years, seed %d: %d cities changed hands, %d wars now, %d parties, %.0f s, worst step %.1f ms" % [sd, falls, w.s.wars.size(), w.s.parties.size(), (Time.get_ticks_msec() - t0) / 1000.0, worst / 1000.0])
		print("    ", owners)
		check(falls > 0 and falls < 90, "the map changes, but not every week")
		check(owners.size() >= 3, "no realm eats everything in three years")


## A plain trader following the best rumour should live, but not get rich at once.
func trade() -> void:
	var w := World.new()
	w.begin(hero({past = "trader"}), 5)
	w.s.troops.clear()
	w.add_men("hindustani", 0, 4)
	var at := "agra"
	for trip in 12:
		var top := 0.0
		var g := ""
		var to := ""
		for c in w.s.cities:
			var gap: float = World.data.cities[at].at.distance_to(World.data.cities[c].at)
			if c == at or gap > 420: continue
			for x in World.data.goods:
				var gain: float = (w.price(c, x, false) - w.price(at, x, true)) * minf(w.load_max() - 2, w.s.money / w.price(at, x, true)) / gap
				if gain > top:
					top = gain; g = x; to = c
		if to == "": break
		while w.s.goods.get("grain", 0) < 2: w.buy(at, "grain")
		while w.load_now() < w.load_max() and w.buy(at, g): pass
		w.go(World.data.cities[to].at, to)
		for i in 400:
			w.step(0.25)
			if w.s.at == to: break
		check(w.s.at == to, "reaches " + to)
		while g != "grain" and w.sell(to, g): pass
		at = to
	print("  a trader has %d rupees after 12 trips and %d days, starting from 750" % [w.s.money, int(w.s.day)])
	check(w.s.money > 900 and w.s.money < 20000, "trade pays, within reason")


func marriage() -> void:
	var w := World.new()
	w.begin(hero(), 2)
	check(w.marriage_bar("gulchehra") != "", "a Hindu can't marry a Muslim")
	check(w.marriage_bar("chandravati") == "", "a Hindu can marry a Hindu")
	check(w.marriage_bar("hemlata") == "", "or a Jain")
	for id in ["chandravati", "padmini", "hansa", "kesar", "charumati"]:
		w.s.kin[id].state = "wed"
	check(w.marriage_bar("rupmati") == "", "and as many as he likes")
	w.begin(hero({faith = "M", samaj = "sayyids"}), 2)
	check(w.marriage_bar("chandravati") == "" and w.marriage_bar("gulchehra") == "", "a Muslim can marry into any faith")
	for id in ["chandravati", "padmini", "hansa", "kesar"]:
		w.s.kin[id].state = "wed"
	check(w.marriage_bar("gulchehra") != "", "but only four")
	w.begin(hero({faith = "X", samaj = "firangis"}), 2)
	w.s.kin.padmini.state = "wed"
	check(w.marriage_bar("hansa") != "", "a Christian marries once")
	w.begin(hero({sex = "f"}), 2)
	check(w.may_court("mankuwar") and not w.may_court("chandravati"), "a woman courts the men")
	w.begin(hero(), 2)
	w.s.kin.hansa.love = 90
	w.take_lover("hansa")
	check(w.s.lords.rajsingh.rel < -30, "her house takes it badly")
	w.begin(hero(), 2)
	w.s.emperor = true
	w.take_lover("hansa")
	check(w.s.lords.rajsingh.rel >= 0, "unless you're emperor")


func saving() -> void:
	var w := World.new()
	w.begin(hero(), 3)
	for i in 40: w.step(0.5)
	check(w.save("user://test.sav"), "saves")
	var o := World.new()
	check(o.restore("user://test.sav") and str(o.s) == str(w.s), "loads the same world back")
	DirAccess.remove_absolute("user://test.sav")


## Every conversation is well formed, comes at the right time, and every promise can be kept.
func talking() -> void:
	for t in World.data.talks:
		var at: String = t.who + "/" + t.moment
		check(World.data.comps.has(t.who) or World.data.kin.has(t.who), at + " is somebody")
		check(t.says != "" and t.picks.size() >= 2, at + " has words and choices")
		for k in t.picks:
			check(k[1] != "" and k[2] != "", at + " answers everything")
			for c: String in k[3].split(",", false):
				var a := c.strip_edges().split(" ")
				check(a[0] in ["like", "love", "learn", "quest", "leave", "goto", "morale", "wait", "money", "food", "deed", "heal", "health", "renown", "goods"], at + " changes: " + c)
				check(a[0] != "quest" or World.data.promises.has(a[1]), at + " promise: " + c)
	var w := World.new()
	w.begin(hero(), 5)
	w.s.money = 99999
	var had: Array = w.s.get_or_add("talked", [])
	for id: String in World.data.villages:      # every village story, both ways through
		if World.data.tales.has(id + "/1"):
			for way in 3:
				w.s.villages[id].tale = {step = 0, path = "", day = -99.0}
				for meeting in 3:
					var t := w.tale(id)
					check(not t.is_empty() and t.options.size() >= 2 and t.text != "", "%s has meeting %d" % [id, meeting + 1])
					if t.is_empty():
						break
					w.tale_told(id, t.options[way % t.options.size()].does)
					check(w.tale(id).is_empty(), id + " waits before the next")
					w.s.day += 13
				check(w.tale(id).is_empty(), id + " ends")
	check(World.data.tales.size() >= 114 * 4, "114 villages have stories")
	for c in World.data.cities:
		check(w.whisper(c) != "", c + " has rumours")
	for id: String in World.data.kin:
		if not World.data.talks.any(func(t): return t.who == id):      # eighteen newer ones have nothing written yet
			continue
		var kst: Dictionary = w.s.kin[id]
		var kept: Dictionary = kst.duplicate()
		kst.love = 80.0
		var seen: Array = []
		for state in ["", "wed", "lover"]:
			kst.state = state
			for i in 14:
				var t := w.next_talk(id)
				if t.is_empty():
					break
				seen.append(t.moment)
				had.append(id + "/" + t.moment)
		check("stranger" in seen and "married" in seen and "lover" in seen and ("answer" in seen) == w.may_court(id), "%s talks in order: %s" % [id, seen])
		w.s.kin[id] = kept
	for f: String in ["kin", "companions", "lords", "cities", "villages", "people"]:      # one id, one person: a second would quietly replace the first
		var ids := {}
		for line in FileAccess.get_file_as_string("res://data/%s.txt" % f).split("\n"):
			if "|" in line and not line.begins_with("#"):
				check(not ids.has(line.get_slice("|", 0)), "%s has only one %s" % [f, line.get_slice("|", 0)])
				ids[line.get_slice("|", 0)] = true
	for id: String in World.data.comps:
		check(World.data.comps.has(World.data.comps[id].clash) and World.data.comps[id].clash != id, id + " has a rival who exists")
		var st: Dictionary = w.s.comps[id]
		check(w.next_talk(id).get("moment", "") == "stranger", id + " starts as a stranger")
		had.append(id + "/stranger")
		check(w.next_talk(id).is_empty(), id + " says no more until hired")
		st.state = "with"
		st.since = w.s.day
		st.like = 60.0
		var order: Array = []
		for d in 60:
			w.s.day += 5
			var t := w.next_talk(id)
			if not t.is_empty():
				order.append(t.moment)
				had.append(id + "/" + t.moment)
		check(order.slice(0, 1) == ["road1"] and "quarrel" in order and not "parting" in order, "%s talks in a sensible order and doesn't leave a friend: %s" % [id, order])
		st.love = 60.0
		if w.may_court(id):
			check(not w.next_talk(id).is_empty() or "love3" in order or "love1" in order or not w.camp_talk(id).is_empty(), id + " has love talks")
		check(w.camp_talk(id).is_empty() == (World.data.people[id].wed == "no"), id + " and the camp")
		st.state = ""
	for n in World.data.promises:
		var q := w.promise(n, "moti" if n.begins_with("ford") else "rupmati")
		if q.kind == "goods":
			w.s.goods[q.good] = q.n
		if q.kind == "fight":
			w.beaten_party(w.party(q.gang))
			check(not q in w.s.quests, n + " is kept by winning")
		else:
			check(w.promise_met(q, "delhi" if q.kind == "city" else "najafgarh"), n + " can be kept")
			check(w.promise_kept(q) != "", n + " ends in words")
	check(w.s.quests.is_empty(), "no promises left over")


## Sitting outside a city: the works get done, hunger tells, and it ends.
func sieges() -> void:
	var ends := {}
	for sd in 12:
		var w := World.new()
		w.begin(hero(), sd + 20)
		w.s.money = 5000
		w.add_men("rajput", 2, 60)
		w.s.goods.grain = 60
		var id: String = ["agra", "delhi", "multan"][sd % 3]
		w.s.at = id
		w.s.pos = World.data.cities[id].at
		w.s.camp_at = {city = id, days = 0, ready = [], work = "ram", left = w.work_days("ram")}
		var full: int = w.s.cities[id].garrison
		var before := w.storm_power(id, w.best_way())
		var said := {}
		for d in 45:
			var n := w.siege_day(id)
			said[n] = said.get(n, 0) + 1
			if n == "ram":
				w.s.camp_at.work = "mine"
				w.s.camp_at.left = w.work_days("mine")
			if n == "yield":
				break
		check(said.has("ram") and said.has("mine"), "the works get finished")
		check(w.s.cities[id].garrison < full, "hunger thins the wall")
		check(w.storm_power(id, w.best_way()) < before * 0.7, "waiting and digging helps")
		ends["yield" if said.has("yield") else "stands"] = ends.get("yield" if said.has("yield") else "stands", 0) + 1
	print("  after 45 days: ", ends)


## A good king keeps his crown and a bad one doesn't.
func ruling() -> void:
	check(World.data.petitions.size() >= 12, "there are petitions")
	for kind_ in ["kind", "middling", "hard"]:
		var good_: bool = kind_ == "kind"
		var kept := 0
		var plots := 0
		var ends: Array = []
		for sd in 4:
			var w := World.new()
			w.begin(hero(), sd + 40)
			w.s.renown = 300.0
			w.add_men("rajput", 2, 50)
			w.found("Test", "delhi")
			for c in ["agra", "multan", "lahore", "srinagar", "kabul"]:
				w.take_city(c, "mine")
			for id in w.s.lords:
				if w.s.lords[id].realm == "dara":
					w.s.lords[id].realm = "mine"
			if good_:
				w.s.reign.laws = {tax = 0, faith = 0, posts = 0, tolls = 0, army = 0}
			elif kind_ == "hard":
				w.s.reign.laws = {tax = 2, faith = 2, posts = 1, tolls = 1, army = 1}
			for d in 700:
				w.step(1.0)
				w.s.money = maxi(w.s.money, 300)
				if w.s.own == "":
					break
				for n in w.news.duplicate():
					if n.kind == "reign" and n.what == "plot" and not w.s.reign.plot.is_empty():
						plots += 1
						Reign.plot_ends(w)
				w.news.clear()
				if good_ and d % 10 == 0 and w.s.reign.waiting > 0:
					w.s.reign.waiting -= 1
					Reign.add(w, 2.0)
			var held := Reign.mine(w).size() if w.s.own != "" else 0
			kept += held
			ends.append("%d cities, standing %d" % [held, int(w.s.reign.standing) if w.s.own != "" else 0])
		print("  %s laws, two years: %s, %d plots" % [kind_, ends, plots])
		if good_:
			check(kept >= 14, "a decent king can hold most of it (%d of 24)" % kept)
		elif kind_ == "hard":
			check(kept <= 14, "a hated one can't (%d of 24)" % kept)


## Every pick works, every vow can be kept, and people have heard.
func past() -> void:
	for t in Story.origins:
		var w := World.new()
		var h := hero({story = [t.tag]})
		w.begin(h, 3)
		check(Story.words(t.does).size() >= 2, t.tag + " gives and costs something")
		check(Story.talks.any(func(x): return x.tag == t.tag), t.tag + " is remembered by somebody")
	for f in ["H", "M", "X"]:
		for sx in ["m", "f"]:
			var h := hero({faith = f, sex = sx, samaj = {H = "outside", M = "afghans", X = "firangis"}[f]})
			for i in 30:
				Story.roll(h)
				check(h.story.size() == 8, "a whole life has eight picks")
			for st in Story.STEPS:
				check(Story.choices(st[0], h).size() >= 6, "at least six picks for " + st[0])
	var h2 := hero({samaj = "outside", story = []})
	Story.pick(h2, Story.find("tannery"))
	h2.samaj = "jats"
	Story.tidy(h2)
	check(h2.story.is_empty(), "a pick that no longer fits is dropped")
	var ways := {
		v_throne = func(w): w.s.emperor = true,
		v_land = func(w): w.s.fiefs.append(World.data.villages.keys()[0]),
		v_prince = func(w): w.s.lords.aurangzeb.held = "dara",
		v_mercy = func(w): w.s.day = 731.0,
		v_house = func(w):
			w.s.kin.rupmati.state = "wed"
			for c in ["ganga", "bijli", "moti", "guard"]: w.s.comps[c].state = "with",
		v_hundred = func(w): w.add_men("rajput", 0, 100),
		v_rich = func(w): w.s.money = 10000,
		v_delhi = func(w): w.s.day = 731.0,
	}
	for v in ways:
		var w := World.new()
		w.begin(hero({story = [v]}), 4)
		Story.watch_vow(w)
		check(w.s.get("vow", "") == "", v + " isn't kept on the first day")
		ways[v].call(w)
		w.news.clear()
		Story.watch_vow(w)
		check(w.s.vow == "vow_kept" and w.news.any(func(n): return n.kind == "vow"), v + " can be kept")
	for v in ["v_mercy", "v_delhi"]:
		var w := World.new()
		w.begin(hero({story = [v]}), 4)
		if v == "v_mercy": w.deed("cruelty", 5)
		else: w.s.cities.delhi.realm = "aurangzeb"
		Story.watch_vow(w)
		check(w.s.vow == "vow_broken", v + " can be broken")
	var w := World.new()
	w.begin(hero({story = ["tannery"]}), 5)
	var t := Story.remark(w, "dara", "meet")
	check(not t.is_empty(), "Dara has heard")
	Story.said(w, "dara", t)
	Story.answer(w, "dara", t.picks[0])
	check(Story.remark(w, "dara", "meet").is_empty() and w.s.lords.dara.rel > 10, "he says it once, and your answer counts")
	for e in World.data.events + World.data.petitions:
		check(e.options.size() >= 2 and e.text != "", e.id + " can be answered")
		if e.lands[0].begins_with("tag:"):
			check(e.lands[0] == "tag:hearts" or not Story.find(e.lands[0].substr(4)).is_empty(), e.id + " belongs to a real pick")
		for o in e.options:
			w.effects(o.does)
	print("  past: %d picks, %d reactions, 8 vows" % [Story.origins.size(), Story.talks.size()])


## Every kingdom's story from start to crown, by every road.
func kingdoms() -> void:
	check(Crowns.tasks.size() == 24 and Crowns.thrones.size() == 24, "a story and a throne for all 24 kingdoms: %d, %d" % [Crowns.tasks.size(), Crowns.thrones.size()])
	var words := ["money", "renown", "morale", "food", "men", "samaj", "deed", "standing", "skill", "lord", "realm", "comp", "kin", "give", "health", "wage", "heal", "wait", "goods", "garrison", "war", "peace"]
	var lines: Array = []
	for r in Crowns.tasks:
		check(Crowns.tasks[r].size() == 4, r + " has four tasks")
		for t in Crowns.tasks[r]:
			check(t.says != "" and t.done != "" and t.picks.size() >= 2 and t.picks.any(func(p): return p.needs == ""), "%s %d is whole" % [r, t.step])
			for p in t.picks:
				lines.append(p.does)
	for e in World.data.events:
		if e.lands[0].begins_with("in:"):
			for o in e.options:
				lines.append(o.does)
	for l: String in lines:
		for part in l.split(","):
			var a := part.strip_edges().split(" ")
			check(a[0] in words, "known effect: " + part)
			match a[0]:
				"samaj": check(World.data.samaj.has(a[1]), part)
				"deed": check(a[1] in World.DEEDS, part)
				"lord": check(World.data.lords.has(a[1]), part)
				"realm": check(World.data.realms.has(a[1]), part)
				"goods": check(World.data.goods.has(a[1]), part)
				"garrison": check(World.data.cities.has(a[1]), part)
				"war", "peace": check(World.data.realms.has(a[1]) and World.data.realms.has(a[2]), part)
				"skill": check(a[1] in ["sword", "command", "trade", "talk", "scout", "charm"], part)
	for r: String in World.data.realms:
		var capital: String = World.data.realms[r].capital
		for way in 3:
			var w := World.new()
			w.begin(hero({home = capital}), 40 + way)
			var ruler := w.ruler_of(r)
			w.s.renown = 500
			w.s.money = 9000
			w.add_men("rajput", 2, 30)
			w.join(r, 1)
			for i in 4:
				if i == 2:
					check(Crowns.bar(w, r) != "", "the third task needs an oath")
					w.join(r, 2)
				w.s.day += 6
				check(Crowns.bar(w, r) == "", "%s gives task %d" % [r, i + 1])
				Crowns.take(w, r)
				check(Crowns.todo(w, r) != "" and Crowns.where(w, r).is_finite(), "the task can be read and found")
				var t := Crowns.next_task(w, r)
				match t.what[0]:
					"go": check(Crowns.here(w, t.what[1]) == "done", "arriving finishes it")
					"fight": check(Crowns.here(w, t.what[1]) == "fight", "arriving starts the fight")
					"bring":
						check(not Crowns.can_hand_in(w, r), "nothing to hand in yet")
						w.s.goods[t.what[1]] = 20
						check(Crowns.can_hand_in(w, r), "goods can be handed in")
						Crowns.hand_in(w, r)
					"beat":
						for k in int(t.what[2]):
							var mine: Array = w.s.parties.filter(func(p): return p.get("task", "") == r and p.men > 0)
							check(not mine.is_empty(), "%s task %d has somebody to beat" % [r, i + 1])
							if not mine.is_empty():
								w.beaten_party(mine[0])
						check(Crowns.can_hand_in(w, r), "%s task %d can be handed in" % [r, i + 1])
				var picks: Array = t.picks
				Crowns.choose(w, r, picks[mini(way, picks.size() - 1)])
			check(Crowns.next_task(w, r).is_empty(), "the story ends")
			var before: int = w.s.cities.values().filter(func(c): return c.realm == r).size()
			if way == 0:
				w.s.lords[ruler].rel = 80
				check(Crowns.heir_needs(w, r).all(func(n): return n[1]), "ready to be heir")
				Crowns.heir(w, r)
			elif way == 1:
				for id in World.data.lords:
					if World.data.lords[id].realm == r and id != ruler:
						w.s.lords[id].rel = 60
				var tries := 0
				while w.s.own == "" and tries < 60:
					w.s.serve = r
					w.s.rank = 2
					Crowns.coup(w, r)
					tries += 1
				check(w.s.own == "mine", r + ": a coup can work")
			else:
				w.found("Test", capital)
			if way < 2:
				check(Reign.mine(w).size() == before and not w.s.realms[r].alive, r + ": the whole kingdom comes with the throne")
			if r != "dara":
				check(Crowns.needs(w, r).size() >= 4, r + ": the crown asks for something")
				check(not Crowns.ready(w, r) or way == 0, r + ": it isn't free")
				w.s.duels = [r]
				Crowns.crown(w, r)
				check(r in Crowns.worn(w) and Crowns.title(w, r) != "", r + " is crowned")
			for i in 60 * 4:
				w.step(0.25)
				w.s.money = maxi(w.s.money, 500)
			check(is_finite(w.s.reign.get("standing", 50.0)), "ruling goes on")
	print("  17 kingdoms, three roads each: done")
