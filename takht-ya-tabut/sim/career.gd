class_name Career
extends RefCounted
## Before you own anything. You serve a king, climb his household, become his diwan, and then he dies.
## S.career is empty once you hold land.

var g: Sim

const ORIGIN := {
	"prince": {"n": "A prince with no kingdom", "who": "Timurid exile", "group": "turani", "faith": "M", "name": "Mirza Aslan", "sk": {"mar": 3, "dip": 1}, "birth": 14, "traits": ["proud", "brave"], "jati": "", "pics": ["rival", "dara", "asad", "aurangzeb"],
		"line": "Timur's blood, four generations down and nine cousins across. You own a good saddle and a family tree."},
	"rajput": {"n": "The third son", "who": "Rajput", "group": "rajput", "faith": "H", "name": "Prithvi Singh", "sk": {"mar": 4}, "birth": 10, "traits": ["brave", "proud"], "jati": "rajputs", "pics": ["jaswant", "ramsingh", "shivaji", "rival"],
		"line": "The first son gets the fort and the second gets the quarrel. You got a sword, and advice."},
	"afghan": {"n": "The horse-dealer's grandson", "who": "Afghan", "group": "afghan", "faith": "M", "name": "Asad Khan", "sk": {"ste": 2, "mar": 2}, "birth": 0, "traits": ["ambitious", "honest"], "jati": "", "pics": ["ghazi", "asad", "ilyas", "rival"],
		"line": "Your grandfather sold horses to kings. He told you what each of them was really like, going by the teeth."},
	"persian": {"n": "The poet who left in a hurry", "who": "Irani", "group": "irani", "faith": "M", "name": "Kamran Shirazi", "sk": {"dip": 3, "lrn": 2}, "birth": 4, "traits": ["worldly", "merry"], "jati": "", "pics": ["dara", "asad", "jagannath", "ghazi"],
		"line": "You wrote a verse about the shah's nose. It was a very good verse, and you've been travelling ever since."},
	"kayasth": {"n": "The clerk's son", "who": "Kayasth", "group": "hindustani", "faith": "H", "name": "Hari Narayan", "sk": {"ste": 4, "int": 1}, "birth": -2, "traits": ["clever", "humble"], "jati": "kayasths", "pics": ["kishandas", "hakimbeg", "clerk", "jagannath"],
		"line": "Eleven generations of keeping other people's accounts. You've noticed something about other people's accounts."},
	"brahmin": {"n": "The runaway scholar", "who": "Brahmin", "group": "hindustani", "faith": "H", "name": "Vishnu Dev", "sk": {"lrn": 4, "int": 1}, "birth": 6, "traits": ["clever", "worldly"], "jati": "brahmins", "pics": ["jagannath", "kishandas", "shivaji", "clerk"],
		"line": "You knew four Vedas by sixteen, and by seventeen you'd asked what they were for. Kashi was glad to see you go."},
	"shepherd": {"n": "The shepherd", "who": "Gadariya", "group": "hindustani", "faith": "H", "name": "Birju", "sk": {"mar": 2, "int": 2, "dip": 1}, "birth": -12, "traits": ["brave", "humble"], "jati": "herders", "pics": ["moti", "clerk", "shivaji", "hakimbeg"],
		"line": "No name, no land, no letters. Two hundred sheep, all alive, through three bad winters. The hard way to begin."},
	"weaver": {"n": "The weaver's boy", "who": "Julaha", "group": "hindustani", "faith": "M", "name": "Kabir Ali", "sk": {"int": 2, "ste": 2, "lrn": 1}, "birth": -10, "traits": ["clever", "honest"], "jati": "weavers", "pics": ["clerk", "hakimbeg", "ilyas", "ghazi"],
		"line": "Your father wove the sash that the king wears. He was paid for half of it. You remember the sum."}}

const COURT := {
	"mughal": {"cap": "kabul", "n": "Kabul", "cast": "T", "king": "Babur", "line": "Babur's court: melons, poetry, and a hungry army looking south.", "at": 82, "how": "a fever that no doctor could name", "boy": "Humayun Mirza"},
	"lodi": {"cap": "agra", "n": "Agra", "cast": "A", "king": "Ibrahim Lodi", "line": "The Sultan of Delhi. He's rich, he's proud, and his own nobles are writing to Kabul. The hardest court.", "at": 46, "how": "the field of Panipat, with six thousand men around him", "boy": "Mahmud Lodi"},
	"mewar": {"cap": "chittor", "n": "Chittor", "cast": "R", "king": "Rana Sanga", "line": "One eye, one arm, eighty wounds, and every Rajput in Hindustan behind him.", "at": 67, "how": "poison, and his own nobles gave it to him", "boy": "Ratan Singh"},
	"bengal": {"cap": "gaur", "n": "Gaur", "cast": "", "king": "Nusrat Shah", "line": "Rivers, muslin and mangoes. The richest court in the east, and the quietest knives.", "at": 80, "how": "a knife, on the way home from his father's tomb", "boy": "Firuz Shah"},
	"vijaya": {"cap": "hampi", "n": "Hampi", "cast": "", "king": "Krishnadevaraya", "line": "The City of Victory. Diamonds are sold by the pound in the street. The king's a poet, and he hits like a horse.", "at": 84, "how": "a sickness that came three months after his son's", "boy": "Achyuta"}}

const RANK := {"M": ["Umedwar", "Dahbashi", "Yuzbashi", "Mir Saman", "Diwan"], "H": ["Umedwar", "Nayak", "Shatnayak", "Bhandari", "Pradhan"]}
const RANK_TIP := ["a hopeful: you stand at the back and wait to be useful", "captain of ten", "captain of a hundred", "master of the king's household", "the man who runs the kingdom"]
const NEED := [0, 14, 41, 74, 114]

const DUTY := {
	"mar": {"t": "Ride with the vanguard", "want": "The border's restless, and the king's asking who's got a horse and no wife.", "ok": ["You bring back forty horses and a chief who's changed his mind.", "There's a fight at a ford. You're the third man across, and the first one standing.", "You see the dust before anybody else does. That's all that generalship is, says an old trooper."], "no": ["You arrive a day late, very fast.", "Your horse bolts. It bolts towards the enemy, so it looks better than it was."]},
	"ste": {"t": "Go through the accounts", "want": "There's a hole in the treasury, and the king would like to know the shape of it.", "ok": ["You find four hundred horses that eat, and don't exist.", "The salt tax has been paid twice, to two different men. You find both.", "You turn nine ledgers into one page. The king reads it standing up."], "no": ["You add up the same column for a month. It's a different number each time.", "You find the thief. He's the cousin of someone who asks you to look again."]},
	"dip": {"t": "Make yourself good company", "want": "The king's bored. It's more dangerous than when he's angry.", "ok": ["You tell the one about the mullah and the tiger. He makes you tell it again to the ambassador.", "Two lords who don't speak are both speaking to you.", "You lose to the king at chess, by one move, so well that only he knows."], "no": ["The joke was about somebody's father. The father was there.", "You beat the king at chess. It goes very quiet."]},
	"int": {"t": "Listen at the right doors", "want": "Somebody's been selling the king's letters.", "ok": ["It's the man who fills the inkwells. It's always somebody like that.", "You learn who's sleeping badly, and why. You write none of it down.", "A cook tells you something for a rupee that a lord wouldn't say for a province."], "no": ["You listen at the wrong door. It opens.", "Everybody's story is the same. It's too much the same. You can't prove a thing."]},
	"lrn": {"t": "Write the king's letters", "want": "There's an embassy coming, and the last letter to them had a mistake in it. There was nearly a war.", "ok": ["You put a verse at the end. The answer comes back with a verse, and a treaty.", "You find an old grant in a bad hand that gives the king a whole valley.", "The king signs it without changing a word. Nobody's seen that before."], "no": ["You use the wrong title for a very minor prince. He's now a very angry minor prince.", "It's beautiful. It's also eleven pages."]},
	"gold": {"t": "Buy and sell on the side", "want": "", "ok": ["Horses down, indigo up. You're nobody's servant between dusk and dawn."], "no": ["The camels arrive. The man with the camels doesn't."]}}

const WORK := {
	"purse": {"t": "Fill the king's chest", "sk": "ste", "tip": "The king's trust, and a share for you"},
	"friend": {"t": "Put a friend in charge of %s", "sk": "dip", "tip": "%s will be yours when it matters. It gets you noticed"},
	"buy": {"t": "Pay the garrison of %s out of your own pocket", "sk": "", "tip": "5 lakh. %s will be yours. It gets you noticed"},
	"horse": {"t": "Raise horsemen of your own", "sk": "mar", "tip": "4 lakh, 350 riders. It gets you noticed"},
	"king": {"t": "Sit with the king", "sk": "dip", "tip": "His trust. People stop whispering"},
	"skim": {"t": "Let some of it stick to your fingers", "sk": "int", "tip": "About 9 lakh, if nobody counts"},
	"quiet": {"t": "Find out who's talking about you", "sk": "int", "tip": "Fewer whispers"}}


func _init(sim: Sim) -> void: g = sim

func on() -> bool: return g.S.get("career", {}).size() > 0
func patron() -> String: return g.S.career.patron
func king() -> String: return g.S.R[patron()].ruler.split(",")[0]
func rank_name(r := -1) -> String: return RANK["M" if g.S.R[patron()].faith == "M" else "H"][r if r >= 0 else g.S.career.rank]


func begin(origin: String, court_id: String) -> void:
	var S := g.S
	var c: Dictionary = COURT[court_id]
	S.cap = c.cap
	S.host.at = c.cap
	S.career = {"patron": court_id, "origin": origin, "rank": 0, "merit": 0.0, "trust": 30.0 + (8 if S.R[court_id].faith == g.me().faith else 0) + (6 if S.R[court_id].group == g.me().group else 0), "sus": 0.0,
		"next": 1, "want": "", "end": int(c.at), "regent": 0, "since": 0, "spot": ""}
	S.net = {}
	S.gold = 3.0
	S.iqbal = 10.0
	S.queue.append({"ev": "rise_open", "cast": {"a": S.friend}, "p": S.cap, "r": court_id})


func support(p: String) -> float: return g.S.net.get(p, 0.0)


func total_support() -> int:
	var o := g.owned(patron())
	return roundi(o.reduce(func(a, p): return a + support(p), 0.0) / maxi(1, o.size()))


## Provinces that would come over to you today.
func sure() -> Array: return g.owned(patron()).filter(func(p): return support(p) >= 50)


func add_support(p: String, v: float) -> void:
	g.S.net[p] = clampf(support(p) + v, 0, 100)
	if v > 20:
		for q in Data.geo[p].adj:
			if g.S.P[q].owner == patron(): g.S.net[q] = clampf(support(q) + v * .3, 0, 100)


func month() -> void:
	var S := g.S
	var c: Dictionary = S.career
	if not S.R[patron()].alive or S.P[S.cap].owner != patron():
		_new_master()
		if not on(): return
	S.gold = maxf(0, S.gold + [.05, .12, .25, .45, .9][c.rank] - (.02 * wives_cost()))
	c.trust = move_toward(c.trust, 40, .25)
	c.sus = maxf(0, c.sus - .8)
	if S.t == 46 and not S.flags.has("panipat"): _panipat()
	if S.queue.size(): return
	if c.rank < 4 and c.merit >= NEED[c.rank + 1]:
		S.queue.append({"ev": "rank_%d" % (c.rank + 1), "cast": {"a": S.friend, "b": rival()}, "p": S.cap, "r": patron()})
		return
	if c.rank == 4 and c.sus >= 70 and not S.flags.has("king_knows"):
		S.flags.king_knows = S.t
		S.queue.append({"ev": "king_knows", "cast": {}, "p": S.cap, "r": patron()})
		return
	if S.flags.has("king_knows") and S.t - S.flags.king_knows > 12: S.flags.erase("king_knows")
	if S.t >= c.end and (c.rank == 4 or S.t >= c.end + 20):
		if c.regent: S.queue.append({"ev": "boy_grows", "cast": {}, "p": S.cap, "r": patron()})
		else: king_dies()
		return
	if S.t >= c.next:
		c.next = S.t + 3
		S.queue.append(season())


func wives_cost() -> int: return g.wives().size()


func rival() -> String:
	var a: Array = g.court().filter(func(x): return x != g.S.friend and g.ch(x).sex == "m" and g.ch(x).get("kin", "") == "")
	a.sort_custom(func(x, y): return g.opinion(x) - g.ch(x).ste < g.opinion(y) - g.ch(y).ste)
	return a[0] if a.size() else g.S.friend


# ------------------------------------------------------------ the work of a season

func duty_chance(k: String) -> int:
	if k == "gold": return clampi(48 + (g.me().ste + g.me().int - 18) * 2, 20, 90)
	return clampi(50 + (g.me()[k] - 10) * 6, 10, 95)


func season() -> Dictionary:
	return work_card() if g.S.career.rank == 4 else duty_card()


func duty_card() -> Dictionary:
	var c: Dictionary = g.S.career
	var ks := ["mar", "ste", "dip", "int", "lrn"]
	c.want = g.pick(ks.filter(func(k): return k != c.want))
	var show: Array = ks.filter(func(k): return k != c.want)
	show.sort_custom(func(a, b): return g.me()[a] > g.me()[b])
	show = [c.want, show[0], g.pick(show.slice(1)), "gold"]
	var o := []
	for k in show:
		o.append({"t": DUTY[k].t, "act": ["duty", k], "chance": duty_chance(k), "tip": "It's what the king wants: double the credit" if k == c.want else ("A few lakhs, and no credit" if k == "gold" else "Credit with the king, and you get better at it")})
	return {"dyn": {"title": ["The back of the hall", "Ten men and a tent", "A hundred men, and a door of your own", "The keys of the house"][c.rank], "img": ["darbar", "road", "chowk", "accounts"][c.rank],
		"text": "%s\n\nIt's %s, and you're %d. %s" % [DUTY[c.want].want, g.date(), g.age(g.me()), "You need %d more credit to become %s." % [ceili(NEED[c.rank + 1] - c.merit), rank_name(c.rank + 1)]], "opts": o}, "cast": {}}


func duty(k: String) -> String:
	var S := g.S
	var c: Dictionary = S.career
	var won := g.roll(duty_chance(k))
	if k == "gold":
		if won: S.gold += 3.0 + c.rank * 1.5
		else: S.gold = maxf(0, S.gold - 1)
		return g.pick(DUTY[k]["ok" if won else "no"])
	var m := 0.0
	if won:
		m = 5.0 * (2.0 if k == c.want else 1.0) * (.75 + c.trust / 160.0)
		c.trust = minf(100, c.trust + (4 if k == c.want else 1))
		g.shine(1.5)
	else:
		m = 1.0
		c.trust = maxf(0, c.trust - 2)
	c.merit += m
	if g.roll(38 if won else 26) and g.me()[k] < 18:
		g.me()[k] += 1
	if k == "mar" and not won and g.roll(12):
		g.me().health = maxf(20, g.me().health - 20)
		return g.pick(DUTY[k].no) + " Somebody sews your arm up with a horsehair."
	return g.pick(DUTY[k]["ok" if won else "no"])


func work_chance(k: String) -> int:
	return clampi(56 + (g.me()[WORK[k].sk] - 10) * 5, 10, 95) if WORK[k].sk != "" else -1


func work_card() -> Dictionary:
	var c: Dictionary = g.S.career
	var own := g.owned(patron())
	var weak := own.filter(func(p): return support(p) < 50)
	weak.sort_custom(func(a, b): return g.S.P[a].farm + g.S.P[a].trade - support(a) * .1 > g.S.P[b].farm + g.S.P[b].trade - support(b) * .1)
	c.spot = weak[0] if weak.size() else own[0]
	var near: String = Data.provinces[c.spot].name
	var ks := ["friend"]
	if g.S.gold >= 5: ks.append("buy")
	ks.append("horse" if g.S.gold >= 4 and g.roll(60) else "purse")
	ks.append("quiet" if c.sus > 35 else ("king" if c.trust < 45 else "skim"))
	var o := []
	for k in ks:
		var w: Dictionary = WORK[k]
		o.append({"t": w.t % near if "%s" in w.t else w.t, "act": ["work", k], "chance": work_chance(k), "tip": w.tip % near if "%s" in w.tip else w.tip, "need": {"buy": 5, "horse": 4}.get(k, 0)})
	var s := sure().size()
	if s >= 3 and s * 3 >= own.size(): o.append({"t": "It's time. Take the throne", "act": ["coup"], "tip": "%d of %d provinces would open their gates to you. The rest you'd have to fight" % [s, own.size()]})
	return {"dyn": {"title": "The man who runs the kingdom" if not c.regent else "Regent", "img": "accounts" if g.S.t % 2 else "jharokha",
		"text": "%s\n\nOf %d provinces, %d would follow you today. The king's trust is %d of 100. The whispering about you is at %d." % [g.pick(["The seal's in your sleeve. The king signs what you put in front of him, and lately he's stopped reading it.", "Governors write to the king. The letters come to you.", "You're %d. Men with white beards stand up when you come in." % g.age(g.me()), "Everybody asks how the king is. They're looking at you when they ask it."]), own.size(), s, c.trust, c.sus], "opts": o}, "cast": {}}


func work(k: String) -> String:
	var S := g.S
	var c: Dictionary = S.career
	var won: bool = WORK[k].sk == "" or g.roll(work_chance(k))
	var p: String = c.spot
	var n: String = Data.provinces[p].name if p != "" else ""
	if won and WORK[k].sk != "" and g.roll(25) and g.me()[WORK[k].sk] < 19: g.me()[WORK[k].sk] += 1
	match k:
		"purse":
			S.gold += 4.0 if won else 1.5
			c.trust = clampf(c.trust + (8 if won else -3), 0, 100)
			return "The chest won't close. The king sits on it, to help." if won else "The harvest was thin and so was your excuse."
		"friend":
			c.sus += 9
			if won: add_support(p, 48)
			return "He's an old friend from the hundred. He knows exactly why he's there, and he doesn't mention it." if won else "The king had somebody else in mind for %s. He watches you while he says so." % n
		"buy":
			S.gold -= 5
			c.sus += 7
			add_support(p, 60)
			return "Eleven months' back pay, in your own coin, with your own face behind it. %s will remember who paid." % n
		"horse":
			S.gold -= 4
			c.sus += 8
			S.host.horse += 350 if won else 180
			return "They're good men on good horses. If anybody asks, they're for the king." if won else "Half of them came with no horse, and half of the horses with three legs."
		"king":
			c.trust = clampf(c.trust + (14 if won else 3), 0, 100)
			c.sus = maxf(0, c.sus - (14 if won else 4))
			return "You talk about dogs, and his mother, and what he wanted to be. It's the best evening that you've had in the palace. That makes it worse." if won else "He falls asleep. You sit there till morning, in case."
		"skim":
			if won: S.gold += 9
			else:
				c.trust = maxf(0, c.trust - 14)
				c.sus += 14
			return "The bridge at Kalpi cost nine lakhs more than the bridge at Kalpi." if won else "\"I counted it myself,\" says the king. \"I used to be good at that.\""
		"quiet":
			c.sus = maxf(0, c.sus - (30 if won else 8))
			return "Three men. One wants money, one wants a post, and one wants to be asked nicely." if won else "They know that you're asking. Now they whisper more quietly."
	return ""


# ------------------------------------------------------------ the crisis

func king_dies() -> void:
	var c: Dictionary = g.S.career
	g.S.flags.king_dead = g.S.t
	g.S.queue.append({"ev": "king_dies", "cast": {"a": g.S.friend}, "p": g.S.cap, "r": patron(), "n": king()})
	c.how = COURT.get(patron(), {}).get("how", "a fever")


func boy() -> String: return COURT.get(patron(), {}).get("boy", "the king's nephew")


func fn_regent() -> void:
	var c: Dictionary = g.S.career
	c.regent = g.S.t
	c.end = g.S.t + 10
	c.trust = 60.0
	c.sus = 0.0
	g.S.R[patron()].ruler = boy()
	for p in g.owned(patron()): g.S.net[p] = clampf(support(p) + 12, 0, 100)


func coup() -> String:
	g.S.honour -= 1
	var b := boy()
	seize("You didn't wait for him to die.")
	return "By noon the drums are beating in your name. In some places. In others they've shut the gates, and sent for %s." % b


## The realm splits. What supports you is yours. The rest follows the old king's house, and you fight for it.
func seize(_why := "") -> void:
	var S := g.S
	var r := patron()
	var c: Dictionary = S.career
	var all := g.owned(r)
	all.sort_custom(func(a, b): return support(a) > support(b))
	var yes: Array = all.filter(func(p): return support(p) >= 50)
	if yes.size() < 2: yes = all.slice(0, mini(2, all.size()))
	if S.cap in all and not S.cap in yes and (c.regent or c.rank == 4): yes.append(S.cap)
	if yes.size() == all.size() and all.size() > 2: yes.erase(all[-1] if all[-1] != S.cap else all[-2])
	for p in yes:
		var x: Dictionary = S.P[p]
		x.owner = "me"
		x.occ = ""
		x.control = 55.0 + support(p) * .2
		x.unrest = 22.0
	if not S.cap in yes: S.cap = yes[0]
	S.R[r].ruler = boy() if S.R[r].ruler != boy() else S.R[r].ruler
	S.R[r].aggr = 0.0
	S.R[r].mar = clampi(S.R[r].mar - 4, 8, 14)
	S.R[r].born = S.t - 27 * 12
	S.R[r].str = g.realm_cap(r) * .85
	_landed(yes)
	S.throne = {"r": r, "from": S.t}
	S.gold += 14 + yes.size() * 2
	S.iqbal = maxf(S.iqbal, 32)
	S.host.horse += 500 + yes.size() * 70
	S.host.foot += 700 + yes.size() * 120
	S.host.eleph += 8
	if g.owned(r).size():
		g.war.start_war(r, false)
		S.wars[r].wait = 4
		g.war.raise()
	g.note("You've claimed the throne of %s." % S.R[r].name, "good")


## Leave with one province, as somebody's vassal. The slow road.
func jagir() -> void:
	var S := g.S
	var r := patron()
	var all := g.owned(r).filter(func(p): return p != S.cap)
	if all.is_empty(): all = g.owned(r)
	all.sort_custom(func(a, b): return support(a) > support(b))
	var yes: Array = all.slice(0, 1) + all.slice(1, 3).filter(func(p): return support(p) >= 60)
	for p in yes:
		S.P[p].owner = "me"
		S.P[p].control = 74.0
	S.cap = yes[0]
	S.R[r].ruler = boy()
	_landed(yes)
	S.over = r
	S.over_op = 55.0
	S.gold += 8
	S.iqbal = maxf(S.iqbal, 25)
	S.host.horse += 500
	S.host.foot += 800
	g.note("You've left court with %s, and your own seal." % Data.provinces[S.cap].name, "good")


func _landed(yes: Array) -> void:
	var S := g.S
	S.patron_was = patron()
	S.career = {}
	S.landed = S.t
	S.host.at = S.cap
	S.host.leader = S.me
	S.host.morale = 80.0
	g.appoint("general", S.friend)
	for o in {"diwan": "ste", "spymaster": "int", "envoy": "dip", "scholar": "lrn"}:
		var sk: String = {"diwan": "ste", "spymaster": "int", "envoy": "dip", "scholar": "lrn"}[o]
		var a: Array = g.court().filter(func(x): return g.can_serve(g.ch(x)) and not x in S.office.values() and g.ch(x).get("kin", "") == "")
		a.sort_custom(func(x, y): return g.ch(x)[sk] + g.opinion(x) * .1 > g.ch(y)[sk] + g.opinion(y) * .1)
		if a.size(): g.appoint(o, a[0])
	# the governors who opened their gates hold their provinces for you
	var spare: Array = yes.filter(func(p): return p != S.cap)
	while spare.size() > g.crown_limit() - 1:
		var p: String = spare.pop_back()
		var gp: String = Data.group_of(Data.provinces[p].culture)
		if g.roll(45): gp = g.me().group
		var id := g.make_person(gp, "m", g.rng.randi_range(28, 48))
		g.ch(id).bio = "He held %s for the old king, and opened the gate to you. He'd like that remembered." % Data.provinces[p].name
		S.P[p].holder = id
		g.add_mod(id, "He backed you when it mattered", 14, 90)
	g.recalc()


func _new_master() -> void:
	var S := g.S
	var c: Dictionary = S.career
	var to: String = S.P[S.cap].owner
	if to == "me" or not S.R[to].alive: return
	var old: String = S.R[c.patron].name
	if S.R[c.patron].alive and g.owned(c.patron).size():
		S.cap = g.war.biggest(c.patron)
		S.host.at = S.cap
		g.note("The court has fled to %s, and you with it." % Data.provinces[S.cap].name, "bad")
		return
	c.patron = to
	c.trust = 30.0
	c.end = maxi(c.end, S.t + 24)
	S.net = {}
	g.note("There's no more %s. You bow to %s now." % [old, king()], "bad")


# ------------------------------------------------------------ the world turns over in April 1526

func _panipat() -> void:
	var S := g.S
	S.flags.panipat = S.t
	if S.R.lodi.alive and S.R.mughal.alive:
		var got := []
		for p in g.owned("lodi"):
			var to: String = {"player_t": "mughal", "player_r": "mewar", "player_a": "lohani", "lodi": "mughal"}.get(Data.provinces[p].realm, Data.provinces[p].realm)
			if patron() == "lodi" and to != "mughal": continue
			S.P[p].owner = to
			got.append(to)
		for r in got:
			S.R[r].alive = true
			S.R[r].str = g.realm_cap(r)
		S.R.mughal.str = g.realm_cap("mughal")
	if patron() == "lodi":
		if S.P[S.cap].owner != "lodi" and g.owned("lodi").size():
			S.cap = g.war.biggest("lodi")
			S.host.at = S.cap
		S.career.end = S.t
		S.queue.append({"ev": "panipat_lodi", "cast": {"a": S.friend}, "p": S.cap, "r": "lodi"})
	elif patron() == "mughal":
		S.cap = "agra" if S.P.agra.owner == "mughal" else S.cap
		S.host.at = S.cap
		S.queue.append({"ev": "panipat_mughal", "cast": {"a": S.friend}, "p": S.cap, "r": "mughal"})
	else: S.queue.append({"ev": "panipat_far", "cast": {}, "p": S.cap, "r": patron()})
