extends SceneTree
## Kings and money, over years. godot --headless --path . -s res://tests/purse_test.gd -- [seed | rules]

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
	if a.is_empty() or a[0] == "rules":
		rules()
	if a.is_empty() or a[0] == "ruin":
		ruin()
	for sd in ([1, 2, 3] if a.is_empty() else ([int(a[0])] if a[0].is_valid_int() else [])):
		years(sd)
	print("PURSE TESTS FAILED: %d" % bad if bad else "ALL PURSE TESTS PASSED")
	quit(1 if bad else 0)


func years(sd: int) -> void:
	var w := begin(sd)
	var first := "start: "
	for r in w.s.realms: first += "%s %d/%+d  " % [r, Purse.weeks(w, r), Purse.over(w, r)]
	print(first)
	var moved := {}
	var was := {}
	for id in w.s.lords: was[id] = w.s.lords[id].realm
	var behind := 0
	var told := 0
	for y in 4:
		for q in 52:
			run(w, 7)
			for r in w.s.realms:
				if w.s.realms[r].alive and w.s.realms[r].owed > 0: behind += 1
		var line := "seed %d, year %d: " % [sd, y + 1]
		for r in w.s.realms:
			if w.s.realms[r].alive: line += "%s %dw%s(%d) " % [r, Purse.weeks(w, r), "!" if w.s.realms[r].owed else "", Purse.cities(w, r).size()]
		print(line)
	var alive: int = w.s.realms.values().filter(func(x): return x.alive).size()
	var share: float = 100.0 * behind / (4.0 * 52.0 * 15.0)
	for id in w.s.lords:
		if w.s.lords[id].realm != was[id]: moved[id] = true
	print("lords who left over pay: %d; other changes: %d" % [w.s.get("left_over_pay", 0), moved.size()])
	var moods := {}
	for r in w.s.realms:
		if w.s.realms[r].alive: for id in Factions.lords(w, r): moods[Factions.word(w.s.lords[id].mood)] = moods.get(Factions.word(w.s.lords[id].mood), 0) + 1
	print("seed %d moods %s; asked: %s" % [sd, moods, w.s.get("asks", {})])
	print("seed %d: %d kingdoms left after four years, wars %d; behind with the pay %.1f%% of the time" % [sd, alive, w.s.wars.size(), share])
	check(alive >= 8 and alive <= 17, "most of the kingdoms are still there after four years: %d" % alive)
	check(share > 0.5 and share < 20.0, "kings run short now and then, not always: %.1f" % share)


## Does calling in a loan hurt? The same half year for six kings, with and without it.
func ruin() -> void:
	var men_ := [0.0, 0.0]
	var gone := [0, 0]
	for r in ["golconda", "mewar", "madurai", "murad", "bijapur", "ahom"]:
		for hit in 2:
			var o := begin(9)
			var had: int = o.s.lords.values().filter(func(l): return l.realm == r).size()
			if hit:
				o.s.money = 9000
				o.s.realms[r].gold = 0.0
				Purse.lend(o, r)
				Purse.shame(o, Purse.owes(o, r))
			run(o, 90)
			men_[hit] += o._strength(r)
			gone[hit] += had - o.s.lords.values().filter(func(l): return l.realm == r).size()
	print("six kings after three months: %d men left alone, %d when ruined; lords gone %d and %d" % [men_[0], men_[1], gone[0], gone[1]])
	check(men_[1] < men_[0] * 0.8, "money can hurt a king")


## Squeezed villages get poorer.
func squeeze() -> void:
	var got := []
	for on in [false, true]:
		var o := begin(9)
		var sum := 0.0
		for i in 20:
			for c in o.s.cities: o.s.cities[c].realm = "mewar" if c == "udaipur" else o.s.cities[c].realm
			o.s.realms.mewar.levy = on
			Estate.week(o)
		for v in o.s.villages:
			if World.data.villages[v].city == "udaipur": sum += o.s.villages[v].wealth
		got.append(sum)
	print("udaipur's villages after twenty weeks: wealth %d, squeezed %d" % got)
	check(got[1] < got[0] - 15.0, "a king's squeeze hurts")


func rules() -> void:
	squeeze()
	# A king who can't pay
	var w := begin(5)
	w.s.realms.bijapur.gold = 0.0
	w.s.realms.bijapur.owed = 5
	var men0: float = w._strength("bijapur")
	for c in Purse.cities(w, "bijapur"): w.s.cities[c].wealth = 0.0
	for i in 12:
		w.s.realms.bijapur.gold = -9999.0
		Purse.week(w)
	print("bijapur unpaid for twelve weeks: %d men, was %d" % [w._strength("bijapur"), men0])
	check(w._strength("bijapur") < men0 * 0.7, "unpaid men go home")
	# Lending
	w = begin(6)
	w.s.money = 9000
	var n := Purse.loan_size(w, "golconda")
	Purse.lend(w, "golconda")
	check(w.s.money == 9000 - n and Purse.owes(w, "golconda").sum == int(n * 1.25), "money's lent")
	var l: Dictionary = Purse.owes(w, "golconda")
	w.s.day = l.due
	w.s.realms.golconda.gold = 90000.0
	Purse.week(w)
	check(w.s.lent.is_empty() and w.s.money > 9000, "and paid back by a king who can")
	Purse.lend(w, "golconda")
	l = Purse.owes(w, "golconda")
	w.s.day = l.due
	w.s.realms.golconda.gold = 10.0
	Purse._due(w, l)
	check(l.late, "a poor king can't")
	Purse.shame(w, l)
	check(w.s.realms.golconda.owed >= 4 and w.s.realms.golconda.rel < 0, "shame costs him, and you")
	# Old saves
	for r in w.s.realms: for k in ["gold", "owed", "levy", "book"]: w.s.realms[r].erase(k)
	w.s.erase("lent")
	w.save("user://purse_test.sav")
	check(w.restore("user://purse_test.sav") and w.s.realms.dara.gold > 1000, "an old save opens with full treasuries")
