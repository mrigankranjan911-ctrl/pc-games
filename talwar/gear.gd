class_name Gear
## Every weapon, shield, coat, hat, jewel and horse: what it does, what it costs and how it looks. The list is data/gear.txt.
## An id can carry a quality after a colon, so "talwar:sharp" is a sharp talwar. No colon is an ordinary one.

## hurt: left, right, overhead, thrust. reach: grip to tip. slow: 1 = a talwar. through: share of armour it ignores.
static var WEAPONS := {}
static var SHIELDS := {}
static var COATS := {}
static var HATS := {}
static var HANDS := {}
static var BOOTS := {}
static var JEWELS := {}
static var HORSES := {}
static var TABLES := {weapon = WEAPONS, side = WEAPONS, shield = SHIELDS, coat = COATS, hat = HATS, hands = HANDS, boots = BOOTS, jewel = JEWELS, jewel2 = JEWELS, horse = HORSES}
static var made := {}          ## things with a quality, worked out once

const SLOTS := [["weapon", "Weapon"], ["side", "Second weapon"], ["shield", "Shield"], ["hat", "Headgear"], ["coat", "Coat"], ["hands", "Hands"], ["boots", "Shoes"], ["jewel", "Charm or jewel"], ["horse", "Horse"]]
const COURT_SLOTS := [["hat", "Headgear"], ["coat", "Robe"], ["jewel", "Jewel"], ["jewel2", "Second jewel"], ["hands", "Hands"], ["boots", "Shoes"], ["weapon", "In your sash"]]

## Quality: [name, how it ranks (below 0 is poor), price, what it changes]. A number is multiplied in, a string is added on.
const QUALITY := {
	blade = {
		rusty = ["Rusty", -2, 0.35, {hurt = 0.80, wear = "1.0"}], chipped = ["Chipped", -1, 0.6, {hurt = 0.90, wear = "0.45"}],
		balanced = ["Balanced", 1, 1.6, {slow = 0.93}], sharp = ["Sharp", 1, 1.7, {hurt = 1.09}], tempered = ["Tempered", 2, 2.4, {hurt = 1.07, through = "0.08"}],
		master = ["Masterwork", 3, 3.8, {hurt = 1.15, slow = 0.95, awe = "1", wear = "-1.0"}], royal = ["Royal", 3, 5.0, {hurt = 1.10, charm = "2", awe = "1", wear = "-0.6"}]},
	bow = {
		cracked = ["Cracked", -2, 0.35, {hurt = 0.80, slow = 1.08}], loose = ["Loose-strung", -1, 0.6, {hurt = 0.90}],
		supple = ["Supple", 1, 1.6, {slow = 0.90}], strong = ["Strong", 1, 1.7, {hurt = 1.09}], tuned = ["Fine", 2, 2.4, {hurt = 1.09, arrows = "6"}],
		master = ["Masterwork", 3, 3.8, {hurt = 1.15, slow = 0.92, arrows = "8"}]},
	gun = {
		rusty = ["Rusty", -2, 0.35, {hurt = 0.85, load = 1.25, aim = 1.5}], worn = ["Worn", -1, 0.6, {aim = 1.35}],
		light = ["Light", 1, 1.6, {load = 0.88}], true_ = ["True", 1, 1.7, {aim = 0.65}], tempered = ["Coiled-steel", 2, 2.4, {hurt = 1.08, through = "0.08", aim = 0.8}],
		master = ["Masterwork", 3, 3.8, {hurt = 1.12, load = 0.86, aim = 0.6, awe = "1"}]},
	shield = {
		cracked = ["Cracked", -2, 0.35, {hp = 0.60}], battered = ["Battered", -1, 0.6, {hp = 0.80}],
		sturdy = ["Sturdy", 1, 1.6, {hp = 1.20}], braced = ["Reinforced", 2, 2.4, {hp = 1.45, weight = "0.01"}], royal = ["Royal", 3, 4.5, {hp = 1.40, awe = "2"}]},
	armour = {
		tattered = ["Tattered", -2, 0.35, {armour = 0.74}], worn = ["Worn", -1, 0.6, {armour = 0.88}],
		thick = ["Sturdy", 1, 1.6, {armour = 1.09}], braced = ["Reinforced", 2, 2.4, {armour = 1.18, weight = "0.01"}],
		master = ["Masterwork", 3, 4.0, {armour = 1.24, weight = "-0.02"}], lordly = ["Lordly", 3, 4.6, {armour = 1.15, awe = "2", charm = "1"}]},
	cloth = {
		stained = ["Stained", -2, 0.3, {charm = "-2"}], faded = ["Faded", -1, 0.6, {charm = "-1"}],
		fine = ["Fine", 1, 1.8, {charm = "1"}], worked = ["Gold-worked", 2, 3.4, {charm = "2"}], imperial = ["Imperial", 3, 7.0, {charm = "3"}]},
	jewel = {
		flawed = ["Flawed", -1, 0.5, {charm = "-1"}], fine = ["Fine", 1, 1.9, {charm = "1"}], flawless = ["Flawless", 3, 4.2, {charm = "2", awe = "1"}]},
	horse = {
		lame = ["Lame", -2, 0.35, {top = 0.78, hp = 0.85}], stubborn = ["Stubborn", -1, 0.65, {turn = 0.84}],
		spirited = ["Spirited", 1, 1.7, {top = 1.06}], champion = ["Champion", 3, 3.4, {top = 1.09, hp = 1.18, turn = 1.05}]}}
const RANK_COLOURS := {-2: "9a8f86", -1: "b5a89a", 0: "e8c878", 1: "8fc98a", 2: "7fb4e6", 3: "c79af0", 9: "ff9d4d"}

const HAT_OF := {turk = "mughal", afghan = "afghan", rajput = "rajput", hindustani = "plain", deccani = "deccan", southern = "plain", eastern = "cap", forest = "plain", firangi = "hat", hill = "topi"}
const FACES_OF := {turk = ["m3", "m9", "m11", "m8"], afghan = ["m3", "m11", "m9", "m2"], rajput = ["m1", "m2", "m10", "m11", "m8"], hindustani = ["m1", "m7", "m8", "m2", "m10", "m12"], deccani = ["m7", "m5", "m10", "m2", "m12"], southern = ["m7", "m12", "m10", "m5"], eastern = ["m8", "m7", "m9", "m12"], forest = ["m7", "m12", "m5"], firangi = ["m6"], hill = ["m8", "m1", "m9", "m7"]}



static func _static_init() -> void:
	var kind := ""
	var cols: PackedStringArray = []
	for line in FileAccess.get_file_as_string("res://data/gear.txt").split("\n", false):
		if line.begins_with("#"):
			continue
		if line.begins_with("@"):
			kind = line.split(" ")[0].substr(1)
			cols = line.substr(kind.length() + 2).split("|")
			continue
		var p := line.split("|")
		var d := {id = p[0], slot = kind, charm = 0, awe = 0, armour = 0.0, weight = 0.0, rank = 0}
		for i in range(1, cols.size()):
			var v := p[i].strip_edges() if i < p.size() else ""
			match cols[i]:
				"left right over thrust": d.hurt = Array(v.split(" ")).map(func(x): return int(x))
				"health": d.hp = float(v)
				"price", "charm": d[cols[i]] = int(v)
				"reach", "slow", "through", "arc", "weight", "armour", "top", "turn": d[cols[i]] = float(v)
				"man": d.m = v
				"woman": d.f = v
				"made in": d.from = Array(v.split(" ", false))
				"traits":
					for t in v.split(",", false):
						var w := t.strip_edges().split(" ")
						d[w[0]] = true if w.size() == 1 else (w[1] if w[0] in ["dye", "dye2", "look", "wear"] else float(w[1]))
				_: d[cols[i]] = v
		if d.has("wear"):
			d.trim = d.wear
			d.erase("wear")
		if d.get("look", "") == "wootz":
			d.wear = -1.0
		if d.has("legend"):
			d.rank = 9
		TABLES[kind][p[0]] = d


static func base(id: String) -> String:
	return id.get_slice(":", 0)


## Bow or gun.
static func shoots(w: Dictionary) -> bool:
	return w.has("bow") or w.has("gun")


## Which qualities a thing can have.
static func grade(d: Dictionary) -> String:
	match d.slot:
		"weapon": return "bow" if d.has("bow") else ("gun" if d.has("gun") else "blade")
		"shield", "jewel", "horse": return d.slot
	return "armour" if d.armour >= (0.10 if d.slot in ["coat", "hat"] else 0.03) and d.charm < 2 else "cloth"


static func find(slot: String, id: String) -> Dictionary:
	if not ":" in id:
		return TABLES[slot].get(id, {})
	var key: String = {side = "weapon", jewel2 = "jewel"}.get(slot, slot) + "/" + id
	if not made.has(key):
		made[key] = _make(TABLES[slot].get(base(id), {}), id)
	return made[key]


const PROPER := ["Kashmir", "Bhil", "Turki", "Rajput", "Afghan", "Deccani", "Firangi", "Naga", "Kanchi", "Paithani", "Puneri", "Marwari", "Arab", "Kabuli", "Iraqi", "Manipuri", "Kathiawari", "Bhimthadi", "Lakhi", "Badakhshan", "Kolhapuri", "Tattu", "Tangun"]


static func _make(d: Dictionary, id: String) -> Dictionary:
	if d.is_empty():
		return d
	var q: Array = QUALITY[grade(d)].get(id.get_slice(":", 1), [])
	if q.is_empty():
		return d
	d = d.duplicate(true)
	d.id = id
	var first: String = d.name.get_slice(" ", 0)
	d.name = q[0] + " " + (d.name if first in PROPER else d.name.substr(0, 1).to_lower() + d.name.substr(1))
	d.rank = q[1]
	d.price = maxi(1, int(d.price * q[2]))
	for k in q[3]:
		var v: Variant = q[3][k]
		if k == "hurt":
			d.hurt = d.hurt.map(func(x): return roundi(x * v))
		elif v is String:
			d[k] = float(d.get(k, 0.0)) + float(v)
		else:
			d[k] = d[k] * v
	d.charm = maxi(0, int(d.charm))
	return d


## Gives an ordinary thing a quality. luck: 0 as things come, 1 a palace armoury, -1 a dead bandit.
static func graded(slot: String, id: String, luck: float, rng: RandomNumberGenerator) -> String:
	var d := find(slot, id)
	if d.is_empty() or d.has("legend") or ":" in id or id in ["none", "stick", "kurta"]:
		return id
	var x := rng.randfn(luck * 0.9, 1.0)
	var want := -2 if x < -1.5 else (-1 if x < -0.75 else (0 if x < 0.7 else (1 if x < 1.5 else (2 if x < 2.2 else 3))))
	if want == 0:
		return id
	var all: Dictionary = QUALITY[grade(d)]
	var fit: Array = all.keys().filter(func(k): return all[k][1] == want)
	if fit.is_empty():
		fit = all.keys().filter(func(k): return all[k][1] == signi(want))
	if fit.is_empty() or (want < 0 and grade(d) in ["cloth", "jewel"] and d.charm == 0):
		return id
	return id + ":" + fit[rng.randi() % fit.size()]


## Would they let you in wearing it?
static func courtly(slot: String, id: String) -> bool:
	var d := find(slot, id)
	if d.is_empty():
		return false
	if d.has("court") or d.charm > 0 or slot in ["jewel", "jewel2"]:
		return true
	return slot in ["coat", "hat"] and d.armour < 0.17


## Is it sold where these people live?
static func sold(d: Dictionary, culture: String) -> bool:
	return not d.has("legend") and ("*" in d.from or culture in d.from)


## What clothes and jewels add up to. set: {slot: id}. here: whose country you're in, or "".
## Returns {n, why: [[what, how much]]}.
static func total(what: String, set_: Dictionary, here := "") -> Dictionary:
	var why: Array = []
	var n := 0
	var styles := {}
	for slot in set_:
		var d := find(slot, set_[slot]) if TABLES.has(slot) and set_[slot] != "" else {}
		if d.is_empty():
			continue
		var v := int(d.get(what, 0))
		if v != 0:
			n += v
			why.append([d.name, v])
		if slot not in ["horse", "jewel", "jewel2"]:
			for c in d.from:
				if c != "*":
					styles[c] = styles.get(c, 0) + 1
	var best := ""
	for c in styles:
		if styles[c] >= 3 and (best == "" or styles[c] > styles[best] or c == here):
			best = c
	if best != "":
		n += 2
		why.append(["All of one style: %s" % STYLE_NAMES[best], 2])
	if what == "charm" and here != "":
		var local := 0
		for slot in ["coat", "hat"]:
			var d := find(slot, set_.get(slot, ""))
			if not d.is_empty() and here in d.from:
				local += 1
		if local == 2:
			n += 2
			why.append(["You're dressed the way they dress here", 2])
	return {n = n, why = why, style = best}


const STYLE_NAMES := {turk = "Mughal", afghan = "Afghan", rajput = "Rajput", hindustani = "Hindustani", deccani = "Deccani", southern = "southern", eastern = "eastern", forest = "Gond", hill = "hill", firangi = "firangi"}

## What a soldier of this people and rank carries. roll: 0 to 1, so the same man always gets the same things.
static func outfit(culture: String, tier: int, roll: float) -> Dictionary:
	var n := int(roll * 97.0)
	var o := {weapon = "talwar", side = "", shield = "", coat = ["kurta", "jama", "padded", "mail"][tier], hat = HAT_OF.get(culture, "plain"), horse = "", head = People.kin(FACES_OF[culture][n % FACES_OF[culture].size()], int(roll * 7919.0))}
	if n % 7 == 3 and culture != "firangi":
		o.head = People.kin("m4", int(roll * 7919.0))
	match tier:
		0: o.weapon = ["stick", "spear", "talwar", "axe"][n % 4]
		1:
			o.weapon = ["spear", "talwar", "talwar", "axe"][n % 4]
			o.shield = "hide" if n % 3 else ""
		2:
			o.weapon = "talwar" if n % 4 else "mace"
			o.shield = "hide" if n % 2 else "dyed"
		3:
			o.weapon = ["talwar", "mace", "khanda"][n % 3]
			o.shield = "steel" if n % 2 else "dyed"
			o.hat = "helmet" if n % 3 else o.hat
			if n % 4 == 0:
				o.coat = "plate"
	match culture:
		"turk":      # riders and horse archers
			if tier >= 1 and n % 5 < 3: o.horse = ["", "tattu", "turki", "turki"][tier]
			if tier >= 1 and n % 5 < 2: o.merge({side = o.weapon, weapon = "turkbow" if tier > 1 else "bow"}, true)
			if tier == 3: o.weapon = ("shamshir" if n % 4 else "shashpar") if not find("weapon", o.weapon).has("bow") else o.weapon
			if tier == 3 and o.coat == "mail": o.coat = ["mail", "jaushan", "brigandine"][n % 3]
			if o.hat == "helmet" and n % 5 == 0: o.hat = "plumed"
			if tier == 2 and n % 4 == 0: o.hat = "coif"
		"afghan":
			if tier >= 2 and n % 5 < 3: o.horse = ["", "", "tattu", "turki"][tier]
			if tier == 1 and n % 3 == 0: o.merge({side = "talwar", weapon = "bow"}, true)
			if tier >= 1 and n % 7 == 1: o.weapon = "axe"
			if tier == 2 and n % 4 == 1: o.hat = "coif"
			if tier == 3 and o.coat == "mail" and n % 2: o.coat = "jaushan"
		"rajput":
			if tier >= 2 and n % 2: o.horse = "marwari"
			if tier >= 2: o.weapon = "khanda" if n % 3 else ("bhala" if o.horse != "" else "talwar")
			if tier >= 2 and n % 9 == 2: o.weapon = ["sosun", "tegha"][n % 2]
			if tier == 1 and n % 5 == 1: o.weapon = "sang"
			if o.hat == "helmet" and n % 2: o.hat = "zhelmet"
			if tier == 3 and n % 6 == 1: o.coat = "brigandine"
		"forest":
			o.coat = ["kurta", "kurta", "jama", "padded"][tier]
			o.hat = "plain" if n % 2 else "none"
			o.weapon = "axe" if n % 3 == 0 else ("ballam" if n % 3 == 1 else o.weapon)
			if tier == 2 and n % 2: o.coat = "leather"
			if tier == 3 and n % 5 == 0: o.coat = "tigercoat"
			if n % 2: o.merge({side = "axe", weapon = "bhilbow"}, true)
		"deccani":
			o.shield = "small" if n % 3 == 0 and tier else o.shield
			if tier >= 2 and n % 5 < 2: o.horse = "bhimthadi"
			if tier >= 2 and n % 4 == 0: o.weapon = "pata" if o.horse == "" else "bhala"
			if tier >= 2 and n % 4 == 2: o.weapon = ["dhup", "firangi"][n % 3 % 2]
			if o.weapon == "pata": o.shield = ""
			if tier == 1 and n % 3 == 1: o.hat = "padcap"
		"southern":
			o.weapon = "spear" if n % 2 else ("khanda" if tier > 1 else "aruval")
			if tier == 2: o.coat = "peti"
			if tier == 3 and n % 5 == 2: o.weapon = "trishul"
			if tier < 2 and n % 4 == 0: o.merge({side = "stick", weapon = "bow"}, true)
		"eastern":
			o.weapon = "spear" if n % 3 else (["dao", "dao", "kora", "hengdang"][tier])
			o.shield = "" if o.weapon == "hengdang" else (("naga" if n % 4 == 3 else "cane") if tier < 3 and tier > 0 else o.shield)
			if n % 4 == 1: o.merge({side = "talwar", weapon = "bow"}, true)
		"hill":
			if tier == 0: o.weapon = "khukuri" if n % 2 else "stick"
			else: o.weapon = "kora" if n % 4 == 0 and tier > 1 else "khukuri"
			if tier < 3: o.shield = "cane" if n % 2 and tier else o.shield
			if n % 3 == 1 and tier < 3: o.coat = "chuba"
			if n % 4 == 1 and tier: o.merge({side = "khukuri", weapon = "turkbow" if tier > 1 else "bow"}, true)
			if tier == 3 and n % 5 == 0: o.horse = "tangun"
		"hindustani":
			if tier in [1, 2] and n % 4 == 1: o.merge({side = "talwar", weapon = "bow"}, true)
			if tier == 3 and n % 2: o.horse = "tattu"
		"firangi":
			o.shield = "" if n % 2 else "small"
			o.weapon = ("rapier" if n % 3 == 0 else "firangi") if tier > 1 else "talwar"
			if tier == 2: o.coat = "buff"
			if tier >= 2 and n % 3: o.hat = "morion"
			if o.shield != "" and tier > 1: o.shield = "target"
	if find("weapon", o.weapon).has("bow") or find("weapon", o.weapon).has("two"):
		o.shield = ""
	if tier == 3:
		if n % 3 == 0: o.hands = "dastana"
		if n % 4 == 1: o.boots = "greaves"
	return o


## The colours and models for the picture. dye2 is the side's colour.
static func look_of(o: Dictionary, sex: String, dye2: String, roll: float) -> Dictionary:
	var coat := find("coat", o.get("coat", "jama"))
	var hat := find("hat", o.get("hat", "plain"))
	var wear: Array = []
	if coat.has("trim"):
		wear.append(coat.trim)
	for slot in ["hands", "boots", "jewel", "jewel2"]:
		var d := find(slot, o.get(slot, "")) if o.get(slot, "") != "" else {}
		if not d.is_empty() and not d.model in wear:
			wear.append(d.model)
	return {own = o.get("own", {}), body = coat[sex], head = o.get("head", "f1" if sex == "f" else "m1"), hat = hat.model, hat_dye = hat.get("dye2", ""), wear = wear,
		dye = o.get("dye", coat.get("dye", People.CLOTH[int(roll * 997.0) % People.CLOTH.size()])), dye2 = coat.get("dye2", dye2), side = dye2, print = coat.get("print", 0.9 if o.has("dye") else 0.0)}
