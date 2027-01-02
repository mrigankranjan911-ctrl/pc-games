class_name Army
extends RefCounted
## The soldiers of ten peoples: what each can become, what he carries, what he costs, and where he stands in your line.

const ARMS := {foot = "Foot", heavy = "Heavy foot", pike = "Pikes and spears", bow = "Bowmen", gun = "Gunmen", horse = "Horse", lance = "Lancers", horsebow = "Horse archers"}
const ARM_ORDER := ["foot", "heavy", "pike", "bow", "gun", "horse", "lance", "horsebow"]
const ARM_POWER := {foot = 0.9, heavy = 1.0, pike = 1.0, bow = 1.0, gun = 1.25, horse = 1.75, lance = 1.8, horsebow = 1.75}
const ARM_COST := {foot = 1.0, heavy = 1.15, pike = 0.95, bow = 1.0, gun = 1.35, horse = 2.2, lance = 2.25, horsebow = 2.25}
const ARM_WAGE := {foot = 1.0, heavy = 1.1, pike = 1.0, bow = 1.0, gun = 1.25, horse = 1.7, lance = 1.7, horsebow = 1.75}
const POWER := [1.0, 1.5, 2.2, 3.1, 4.2, 5.6]
const COST := [8, 20, 42, 80, 140, 230]
const WAGE := [1.0, 2.0, 3.0, 5.0, 8.0, 12.0]
const SKILL := [0.12, 0.27, 0.43, 0.58, 0.71, 0.82]
const DRILL := [25.0, 55.0, 100.0, 170.0, 280.0]
const OLD := [0, 1, 3, 4]      ## the four ranks there used to be, as ranks now

const PLACES := ["front", "behind", "left", "right", "late", "camp"]
const PLACE_NAMES := {front = "In front", behind = "Behind them", left = "Left wing", right = "Right wing", late = "In reserve", camp = "Guard the camp"}
const USUAL := {foot = "front", heavy = "front", pike = "front", bow = "behind", gun = "front", horse = "right", lance = "left", horsebow = "right"}

static var units := {}
static var trees := {}          ## people -> [ids], lowest rank first
static var next := {}           ## id -> [ids]


static func _static_init() -> void:
	for row in FileAccess.get_file_as_string("res://data/trees.txt").split("\n", false):
		if row.begins_with("#"):
			continue
		var p := row.split("|")
		var u := {id = p[0], c = p[1], arm = p[2], rank = int(p[3]) - 1, name = p[4], from = p[5], weapon = p[6], side = p[7], shield = p[8], coat = p[9], hat = p[10], horse = p[11], more = float(p[12]) / 100.0, text = p[13]}
		units[u.id] = u
		trees.get_or_add(u.c, []).append(u.id)
		next.get_or_add(u.id, [])
		if u.from != "":
			next.get_or_add(u.from, []).append(u.id)


static func first(people: String) -> String:
	return trees[people][0]


static func power(u: String) -> float:
	return POWER[units[u].rank] * ARM_POWER[units[u].arm]


static func cost(u: String) -> float:
	return COST[units[u].rank] * ARM_COST[units[u].arm]


static func wage(u: String) -> float:
	return WAGE[units[u].rank] * ARM_WAGE[units[u].arm]


static func skill(u: String) -> float:
	return clampf(SKILL[units[u].rank] + units[u].more, 0.05, 0.94)


static func mounted(u: String) -> bool:
	return units[u].horse != ""


static func shoots(u: String) -> bool:
	return units[u].arm in ["bow", "gun", "horsebow"]


## How far this people's best branch of an arm goes: 5 is famous, and -1 is none at all.
static func best_rank(people: String, arm: String) -> int:
	var n := -1
	for id in trees[people]:
		if units[id].arm == arm:
			n = maxi(n, units[id].rank)
	return n


static func famous(people: String) -> Array:
	return ARM_ORDER.filter(func(a): return best_rank(people, a) == 5)


static func weak(people: String) -> Array:
	return ARM_ORDER.filter(func(a): return best_rank(people, a) in [1, 2] )


static func none(people: String) -> Array:
	return ARM_ORDER.filter(func(a): return best_rank(people, a) < 0)


## A unit from before there were trees: people and one of four ranks.
static func was(people: String, tier: int) -> String:
	var ids: Array = trees[people]
	var arm: String = {turk = "horse", afghan = "foot", rajput = "foot", hindustani = "foot", deccani = "foot", southern = "foot", eastern = "foot", forest = "foot", firangi = "foot", hill = "foot"}[people]
	for want in range(OLD[mini(tier, 3)], -1, -1):
		for id in ids:
			if units[id].rank == want and units[id].arm in ([arm, "heavy"] if arm == "foot" else [arm]):
				return id
	return ids[0]


## One of this people at about this rank, as their armies really mix them. Famous branches come more often.
static func pick(people: String, rank: int, rng: RandomNumberGenerator, horses := true, guns := true) -> String:
	for r in range(rank, -1, -1):
		var pool: Array = []
		var sum := 0.0
		for id in trees[people]:
			var u: Dictionary = units[id]
			if u.rank != r or not horses and u.horse != "" or not guns and u.arm == "gun":
				continue
			var k := 1.0 + maxf(0.0, best_rank(people, u.arm) - 2) * 0.35
			pool.append([id, k])
			sum += k
		if pool.is_empty():
			continue
		var at := rng.randf() * sum
		for x in pool:
			at -= x[1]
			if at <= 0.0:
				return x[0]
		return pool[-1][0]
	return trees[people][0]


static func rank_for(roll: float) -> int:
	return 0 if roll < 1.25 else (1 if roll < 1.85 else (2 if roll < 2.6 else (3 if roll < 3.5 else (4 if roll < 4.6 else 5))))


## The same kind of soldier, but no better than this rank. If there's none so green, somebody on foot.
static func lesser(u: String, rank: int, rng: RandomNumberGenerator) -> String:
	var d: Dictionary = units[u]
	while d.rank > rank:
		if d.from == "" or units[d.from].horse == "":
			return pick(d.c, rank, rng, false)
		d = units[d.from]
	return d.id


static func carries_gun(u: String) -> bool:
	for id in (units[u].weapon + "/" + units[u].side).split("/", false):
		if Gear.find("weapon", id).has("gun"):
			return true
	return false


static func _one(list: String, n: int) -> String:
	var p := list.split("/")
	return p[n % p.size()]


static func outfit(u: String, roll: float) -> Dictionary:
	var d: Dictionary = units[u]
	var n := int(roll * 997.0)
	var faces: Array = Gear.FACES_OF[d.c]
	var o := {weapon = _one(d.weapon, n), side = _one(d.side, n / 2), shield = _one(d.shield, n / 3), coat = _one(d.coat, n / 2), hat = _one(d.hat, n / 5), horse = _one(d.horse, n / 7), head = People.kin(faces[n % faces.size()], int(roll * 7919.0))}
	var arms := Gear.find("weapon", o.weapon)
	if arms.has("bow") or arms.has("gun") or arms.has("two"):
		o.shield = ""
	if d.rank >= 4 and n % 3 == 0:
		o.hands = "dastana"
	if d.rank >= 4 and n % 4 == 1 and o.horse == "":
		o.boots = "greaves"
	return o


## The man himself, ready for the field.
static func man(u: String, troop := -1) -> Dictionary:
	var d: Dictionary = units[u]
	var roll := randf()
	return {name = d.name, unit = u, arm = d.arm, troop = troop, skill = skill(u), turban = World.data.samaj[World.data.troops[d.c].samaj].colour, gear = outfit(u, roll), roll = roll}


# --- What the page shows ------------------------------------------------------

## The numbers, each 0 to 100: [name, value]
static func facts(u: String) -> Array:
	var d: Dictionary = units[u]
	var o := outfit(u, 0.0)
	var arm := Gear.find("weapon", o.weapon)
	var shot := 0.0
	var blade := 0.0
	for id in d.weapon.split("/"):
		var x := Gear.find("weapon", id)
		if x.has("gun") or x.has("bow"): shot = maxf(shot, x.hurt[0])
		else: blade = maxf(blade, x.hurt.max())
	for id in d.side.split("/", false):
		var x := Gear.find("weapon", id)
		if x.has("gun") or x.has("bow"): shot = maxf(shot, x.hurt[0])
		else: blade = maxf(blade, x.hurt.max())
	var coat: float = Gear.find("coat", o.coat).armour + Gear.find("hat", o.hat).armour * 0.5
	var shield: float = Gear.find("shield", o.shield).get("hp", 0.0) if o.shield != "" else 0.0
	var ride: float = Gear.find("horse", o.horse).get("top", 0.0) if o.horse != "" else 0.0
	return [["Skill", skill(u) * 100.0], ["Blade", clampf(blade * 1.6, 0.0, 100.0)], ["Shot", clampf(shot, 0.0, 100.0)], ["Armour", clampf(coat * 130.0, 0.0, 100.0)],
		["Shield", clampf(shield / 2.8, 0.0, 100.0)], ["Speed", clampf(ride * 9.0, 0.0, 100.0) if ride > 0.0 else 34.0 - Gear.find("coat", o.coat).weight * 90.0], ["Reach", clampf(arm.reach * 32.0, 0.0, 100.0) if not arm.has("gun") and not arm.has("bow") else 20.0]]


static func carries(u: String) -> String:
	var d: Dictionary = units[u]
	var out: Array = []
	for s in [["weapon", d.weapon], ["weapon", d.side], ["shield", d.shield], ["coat", d.coat], ["hat", d.hat], ["horse", d.horse]]:
		var names: Array = []
		for id in s[1].split("/", false):
			names.append(Gear.find(s[0], id).get("name", id).to_lower())
		if not names.is_empty():
			out.append(" or ".join(names))
	return World.cap(", ".join(out)) + "."
