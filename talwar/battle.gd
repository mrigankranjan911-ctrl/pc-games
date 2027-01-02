class_name Battle
extends RefCounted
## The whole fight, one step at a time. Works without a screen, so tests can run hundreds of battles.

enum Order { CHARGE, HOLD, FOLLOW }
const ORDER_NAMES := ["Charge", "Hold here", "Follow me"]
const FIELD := 58.0

var fighters: Array[Fighter] = []
var brains := {}
var player: Fighter
const GROUPS := ["Foot", "Shooters", "Horse"]
var orders: Array[int] = [Order.CHARGE, Order.CHARGE, Order.CHARGE]      ## one for each group
var hold_at := [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var hold_yaw := [0.0, 0.0, 0.0]
var _slots := {}              ## man -> his place among his group
var events: Array[Dictionary] = []
var time := 0.0
var damage_to_player := 1.0
var warning := 0.42          ## how long an enemy gives himself away before he strikes at the player
var at_once := 2             ## how many may swing at the player at the same moment
var breather := 0.0          ## after a wound, nobody new swings at the player for this long
var mercy := 0.0             ## what is left of that
var rng := RandomNumberGenerator.new()
var _near: Array[Fighter] = []
var reserves := [[], []]      ## men still coming up the road, each a dictionary as World.soldier makes
var cap := 28
var guns := Gunfire.new(self)
var level_skill := 0.0        ## added to the enemy, for the difficulty setting
var _call := 0.0


func _init(s := 1) -> void:
	rng.seed = s


func add(team: int, kind: int, skill: float, at: Vector3, yaw: float, human := false) -> Fighter:
	var f := Fighter.new()
	f.id = fighters.size()
	f.team = team
	f.kind = kind
	f.skill = skill
	f.pos = at
	f.yaw = yaw
	f.sex = "f" if kind == 3 else "m"
	f.equip([{}, {coat = "mail", hat = "helmet"}, {coat = "jama"}, {coat = "jama"}][kind])
	f.is_player = human
	fighters.append(f)
	if human:
		player = f
	else:
		brains[f.id] = Brain.new(f, rng.randi())
	return f


## Two lines facing each other. The player, if any, stands in front of team 0.
func line_up(mine: int, theirs: int, skill: float, with_player := true, apart := 34.0) -> void:
	for team in 2:
		var n: int = mine if team == 0 else theirs
		var side := -1.0 if team == 0 else 1.0
		var across := mini(n, 12)
		for i in n:
			var x := (i % across - (mini(n, across) - 1) / 2.0) * 1.7
			var z := side * (apart / 2.0 + (i / across) * 2.2)
			var human := with_player and team == 0 and i == 0
			var at := Vector3(x, 0, z) + Vector3(rng.randf_range(-0.3, 0.3), 0, rng.randf_range(-0.3, 0.3))
			if human:
				at = Vector3(0, 0, side * (apart / 2.0 - 2.5))
			var kind: int = 2 if human else [0, 0, 1, 1, 2][rng.randi() % 5]
			var s := clampf(skill + (0.12 if kind == 2 else 0.0) + rng.randf_range(-0.15, 0.15), 0.02, 0.98)
			add(team, kind, s, at, 0.0 if team == 0 else PI, human)


## Two lines made from lists of men. The player stands in front of the first.
func line_up_from(mine: Array, theirs: Array, hero: Dictionary, apart := 40.0) -> void:
	var me := add(0, hero.get("kind", 2), 0.6, Vector3(0, 0, -apart / 2.0 + 3.0), 0.0, true)
	_dress(me, hero)
	me.max_hp = hero.get("full", 100.0)
	me.hp = clampf(hero.get("hp", 100.0), 15.0, me.max_hp)
	me.might = 1.0 + hero.get("sword", 1) * 0.04
	chest = me.pos + Vector3(3.0, 0, -5.0) if not deck else Vector3(10.5, 0, -7.6)
	for team in 2:
		var men: Array = (mine if team == 0 else theirs).duplicate()
		var line := {front = [], behind = [], left = [], right = [], late = []}
		for m in men:
			line[place_of(m, line)].append(m)
		# However many there's room for, they're a fair sample of the whole
		var all: Array = []
		for p: String in ["front", "behind", "left", "right"]:
			for i in line[p].size():
				all.append([(i + 0.5) / line[p].size(), p, line[p][i]])
		all.sort_custom(func(x, y): return x[0] < y[0])
		var first := all.slice(0, cap)
		reserves[team] = all.slice(cap).map(func(x): return x[2]) + line.late
		if first.is_empty():      # everybody's waiting behind: then nobody is
			first = line.late.slice(0, cap).map(func(m): return [0.0, "front", m])
			reserves[team] = line.late.slice(cap)
		var q := -1.0 if team == 0 else 1.0
		var ranks := 0
		for p: String in ["front", "behind"]:
			var row := first.filter(func(x): return x[1] == p)
			if p == "front":      # shields in the middle of the line, guns and pikes between them
				row.sort_custom(func(x, y): return hash(x[2].get("roll", 0.0)) < hash(y[2].get("roll", 0.0)))
			for i in row.size():
				var n := mini(row.size() - (i / 14) * 14, 14)
				var x := (i % 14 - (n - 1) / 2.0) * 1.8
				_recruit(team, row[i][2], Vector3(x + rng.randf_range(-0.3, 0.3), 0, q * (apart / 2.0 + (ranks + i / 14) * 2.4) + rng.randf_range(-0.4, 0.4)))
			ranks += ceili(row.size() / 14.0)
		for p: String in ["left", "right"]:
			var row := first.filter(func(x): return x[1] == p)
			for i in row.size():
				var out := (-q if p == "left" else q) * (15.5 + (i % 5) * 2.4)
				_recruit(team, row[i][2], Vector3(out + rng.randf_range(-0.3, 0.3), 0, q * (apart / 2.0 + 2.0 + (i / 5) * 4.0)))


## Where he stands: where you've put him, or where his kind usually goes.
static func place_of(m: Dictionary, line: Dictionary) -> String:
	if m.get("place", "") in line:
		return m.place
	if m.get("gear", {}).get("horse", "") != "":
		return "left" if line.left.size() < line.right.size() else "right"
	return "behind" if Gear.find("weapon", m.get("gear", {}).get("weapon", "talwar")).has("bow") else "front"


var fort: Fort
var deck := false            ## on two ships, and not a field
var garrison := 0

## Attackers under the walls, defenders behind the gate and along the top.
func line_up_siege(f: Fort, mine: Array, theirs: Array, hero: Dictionary) -> void:
	fort = f
	var strip := func(m: Dictionary) -> Dictionary:       # nobody rides at a wall
		var d := m.duplicate()
		if d.has("gear"):
			d.gear = d.gear.duplicate()
			d.gear.horse = ""
		return d
	mine = mine.map(strip)
	theirs = theirs.map(strip)
	var h: Dictionary = strip.call(hero)
	var me := add(0, h.get("kind", 2), 0.6, Vector3(0, 0, -f.half.y - 44.0), 0.0, true)
	_dress(me, h)
	me.max_hp = h.get("full", 100.0)
	me.hp = clampf(h.get("hp", 100.0), 15.0, me.max_hp)
	me.might = 1.0 + h.get("sword", 1) * 0.04
	chest = me.pos + Vector3(-4.0, 0, 2.0)
	garrison = theirs.size()
	var up := 0
	if f.prep != "friend":
		up = clampi(theirs.size() / 6, 2, 10)
		if f.prep == "guns":
			up = ceili(up * 0.4)
	for i in mini(mine.size(), cap):
		_recruit(0, mine[i], Vector3((i % 12 - 5.5) * 1.8, 0, -f.half.y - 47.0 - (i / 12) * 2.2))
	reserves[0] = mine.slice(cap)
	# The commander stays till last
	var line := theirs.slice(1) + theirs.slice(0, 1)
	for i in up:
		var d: Dictionary = line.pop_front()
		d.gear = d.get("gear", {}).duplicate()
		if not Gear.find("weapon", d.gear.get("weapon", "talwar")).has("gun"):
			d.gear.merge({weapon = "bow", side = "talwar", shield = ""}, true)
		var x := (9.5 + (i / 2) * 3.4) * (1 if i % 2 else -1)
		var a := _recruit(1, d, Vector3(x, f.wall_h, -f.half.y + 0.2))
		a.perch = f.wall_h
		a.arrows = 60
		a.quiver = 60
	var ground := mini(line.size(), cap - up)
	for i in ground:
		var g := _recruit(1, line[i], Vector3.ZERO)
		g.pos = f.post(self, g) + Vector3(0, 0, rng.randf_range(0.0, 2.0))
	reserves[1] = line.slice(ground)


var _still := {}             ## men walking into something: id -> [time stuck, way round]

func _siege_step(dt: float) -> void:
	var what := fort.push(self, dt)
	if what != "":
		events.append({what = "ram", who = player if player else fighters[0], at = Vector3(0, 1.4, -fort.half.y - 1.2), open = what == "open"})
	if fort.is_open():      # the wall's no use now. Down they come
		for f in fighters:
			if f.perch > 0.0 and f.alive():
				f.perch = maxf(0.0, f.perch - dt * 4.0)
				f.pos.y = f.perch
				f.pos.z = move_toward(f.pos.z, -fort.half.y + 2.6, dt * 1.6)


## Keeps a man clear of the stones, and sends him round if he's stuck on a corner.
func _walls(f: Fighter, was: Vector3, wish: Vector2, dt: float) -> void:
	if f.perch > 0.0:
		f.pos = Vector3(was.x, f.perch, f.pos.z if fort.is_open() else was.z)
		f.vel = Vector3.ZERO
		return
	f.pos.y = 0.0
	f.pos = fort.keep(f.pos, 0.34)
	if f.is_player and not brains.has(f.id):
		return
	var st: Array = _still.get_or_add(f.id, [0.0, 0.0])
	if wish.length() > 0.6 and f.pos.distance_to(was) < dt * 0.9:
		st[0] += dt
		if st[0] > 0.5:
			st[0] = -0.7
			st[1] = [-1.0, 1.0][rng.randi() % 2]
	elif st[0] > 0.0:
		st[0] = 0.0
	elif st[0] < 0.0:
		st[0] = minf(0.0, st[0] + dt)


func _dress(f: Fighter, d: Dictionary) -> void:
	f.name = d.get("name", "")
	f.troop = d.get("troop", -1)
	f.sex = d.get("sex", f.sex)
	if d.has("gear"):
		f.equip(d.gear)
	f.armour = minf(f.armour + d.get("armour", 0.0), 0.8)
	if d.get("dry", false) and (f.weapon.has("gun") or f.other.has("gun")):      # no powder
		f.arrows = 0
		f.quiver = 0
		f.loaded = false
		if f.weapon.has("gun") and not f.other.is_empty():
			f.swap()
	f.look = d


func _recruit(team: int, d: Dictionary, at: Vector3) -> Fighter:
	var skill := clampf(float(d.skill) + rng.randf_range(-0.07, 0.07) + (level_skill if team == 1 else 0.0), 0.02, 0.97)
	var f := add(team, d.get("kind", 0), skill, at, 0.0 if team == 0 else PI)
	_dress(f, d)
	return f


## Fresh men come up from behind when a line thins out.
func _reinforce(dt: float) -> void:
	_call -= dt
	if _call > 0.0:
		return
	_call = 2.0
	for team in 2:
		if reserves[team].is_empty() or on_field(team) > cap * 0.7:
			continue
		for i in mini(7, reserves[team].size()):
			var at := Vector3((i - 3) * 1.9, 0, (-1.0 if team == 0 else 1.0) * 50.0)
			if deck:      # up from below, by the cabin
				at = Vector3(-12.5 + (i % 3) * 1.1, 0, (-1.0 if team == 0 else 1.0) * (3.0 + (i / 3) * 1.6))
			if fort:
				at = Vector3((i - 3) * 1.9, 0, -fort.half.y - 50.0) if team == 0 else Vector3((i - 3) * 1.2, 0, fort.half.y - 30.0)
			var f := _recruit(team, reserves[team].pop_front(), at)
			events.append({what = "arrive", who = f})


func on_field(team: int) -> int:
	var n := 0
	for f in fighters:
		if f.team == team and f.alive():
			n += 1
	return n


func count(team: int) -> int:
	var n: int = reserves[team].size()
	for f in fighters:
		if f.team == team and f.alive():
			n += 1
	return n


func winner() -> int:
	if count(0) == 0:
		return 1
	if fort and fort.is_open() and count(1) <= garrison / 5:      # they've had enough
		return 0
	return 0 if count(1) == 0 else -1


## who: a group, or -1 for everybody.
func give(o: int, who := -1) -> void:
	for g in 3:
		if who >= 0 and g != who:
			continue
		orders[g] = o
		if player:
			hold_at[g] = player.pos
			hold_yaw[g] = player.yaw


## 0 foot, 1 anyone with a bow or a gun, 2 horse.
func group(f: Fighter) -> int:
	return 2 if f.horse else (1 if Gear.shoots(f.weapon) or Gear.shoots(f.other) else 0)


func order_of(f: Fighter) -> int:
	return orders[group(f)]


func in_group(g: int) -> int:
	var n := 0
	for f in fighters:
		if f.team == 0 and f.alive() and not f.is_player and group(f) == g:
			n += 1
	return n


func orders_apply(f: Fighter) -> bool:
	return player != null and player.alive() and f.team == player.team and order_of(f) != Order.CHARGE


func station(f: Fighter):
	if not orders_apply(f):
		return null
	var g := group(f)
	var hold := orders[g] == Order.HOLD
	var centre: Vector3 = hold_at[g] if hold else player.pos
	var facing: float = hold_yaw[g] if hold else player.yaw
	var fwd := Vector3(sin(facing), 0, cos(facing))
	var side := Vector3(-cos(facing), 0, sin(facing))
	if not _slots.has(f.id) or _slots[f.id][0] != g:
		var used := {}
		for id in _slots:
			if _slots[id][0] == g and fighters[id].alive():
				used[_slots[id][1]] = true
		var n := 0
		while used.has(n):
			n += 1
		_slots[f.id] = [g, n]
	var slot: int = _slots[f.id][1]
	if g == 2:      # a wing on each side of the foot
		var q := 1.0 if slot % 2 else -1.0
		return centre - fwd * (3.0 + (slot / 10) * 3.6) + side * q * (11.0 + (slot / 2 % 5) * 2.4)
	return centre - fwd * (1.8 + (slot / 10) * 1.8 + (4.4 if g == 1 else 0.0)) + side * ((slot % 10) - 4.5) * 1.5


func station_yaw(f: Fighter) -> float:
	var g := group(f)
	return hold_yaw[g] if orders[g] == Order.HOLD else player.yaw


func pick_target(me: Fighter) -> Fighter:
	var best: Fighter = null
	var score := INF
	for f in fighters:
		if f.team == me.team or not f.alive():
			continue
		if fort and not (fort.in_sight(me, f) if Gear.shoots(me.weapon) else fort.reachable(me, f)):
			continue
		var s := me.pos.distance_to(f.pos) + absf(me.angle_to(f.pos)) * 0.6
		var brain: Brain = brains.get(me.id)
		if brain and brain.target == f:
			s -= 1.2
		s += crowd(f, me) * 1.1
		if s < score:
			score = s
			best = f
	return best


## How many of this man's friends are already on the same enemy.
func crowd(target: Fighter, me: Fighter) -> int:
	var n := 0
	for b: Brain in brains.values():
		if b.target == target and b.me != me and b.me.alive() and b.me.pos.distance_squared_to(target.pos) < 16.0:
			n += 1
	return n


## At most two men swing at the same enemy at once, so being outnumbered is deadly but not hopeless.
func may_attack(me: Fighter, target: Fighter) -> bool:
	if target.is_player and mercy > 0.0:
		return false
	var n := 0
	for b: Brain in brains.values():
		if b.me != me and b.target == target and b.me.alive() and (b.me.state == Fighter.State.DRAW or b.me.state == Fighter.State.SWING):
			n += 1
	return n < (at_once if target.is_player else 2)


func tell_for(_me: Fighter, target: Fighter) -> float:
	return warning if target.is_player else 0.10


## The most urgent enemy blow coming at this man.
func threat_to(me: Fighter) -> Fighter:
	var best: Fighter = null
	var score := INF
	for f in fighters:
		if f.team == me.team or (f.state != Fighter.State.DRAW and f.state != Fighter.State.SWING) or f.struck:
			continue
		var d := f.pos.distance_to(me.pos)
		if Gear.shoots(f.weapon) or d > f.reach() + 1.3 or absf(f.angle_to(me.pos)) > 0.8 or absf(me.angle_to(f.pos)) > 1.5:
			continue
		if f.state == Fighter.State.SWING:
			if f.swing_part() > Combat.LIVE_TO:
				continue
			d -= 2.0
		if d < score:
			score = d
			best = f
	return best


func step(dt: float, wish := Vector2.ZERO, look := 0.0) -> void:
	time += dt
	mercy -= dt
	_reinforce(dt)
	guns.step(dt)
	if fort:
		_siege_step(dt)
	for f in fighters:
		if not f.alive():
			if f.vel != Vector3.ZERO:
				f.walk(Vector2.ZERO, dt)
			continue
		var stood := f.pos
		var go := wish
		if f.is_player and not brains.has(f.id):
			f.turn_to(look, dt)
		else:
			go = brains[f.id].step(self, dt) if brains.has(f.id) else Vector2.ZERO
			if fort and _still.has(f.id) and _still[f.id][0] < 0.0 and go.length() > 0.5:
				go = Vector2(_still[f.id][1], 0.25)
		f.walk(go, dt)
		if fort:
			_walls(f, stood, go, dt)
		var before := f.swing_part() if f.state == Fighter.State.SWING else 0.0
		var was := f.state
		f.tick(dt)
		if f.state == Fighter.State.DRAW and f.let_go and Gear.shoots(f.weapon) and f.tell <= 0.0:
			if f.weapon.has("gun"): guns.fire(f)
			else: _shoot(f)
		if f.state == Fighter.State.SWING:
			if was != Fighter.State.SWING:
				events.append({what = "swing", who = f})
			if not f.struck:
				_sweep(f, before, f.swing_part())
		if f.horse and f.horse.v > 4.0:
			_trample(f)
	_fly(dt)
	_gather()
	_push_apart()


# --- Arrows ------------------------------------------------------------------

var arrows: Array[Dictionary] = []
var aim := Vector3.FORWARD       ## where the player is looking, for the bow

func _shoot(f: Fighter) -> void:
	var pull := clampf(f.t / f.windup(), 0.0, 1.0)
	f.enter(Fighter.State.RECOVER)
	if pull < 0.35 or f.arrows <= 0:
		return
	f.arrows -= 1
	var from := f.to_world(Vector3(0.05, 1.52, 0.55))
	var way := aim
	var brain: Brain = brains.get(f.id)
	if brain:
		way = brain.shot(from)
	arrows.append({pos = from, vel = way.normalized() * Combat.ARROW_SPEED * (0.45 + 0.55 * pull) + f.vel * 0.7, by = f, hurt = f.weapon.hurt[0] * (0.35 + 0.65 * pull * pull) * (0.82 if guns.rain else 1.0), life = 5.0, id = randi()})
	events.append({what = "loose", who = f})


func _fly(dt: float) -> void:
	for a in arrows:
		a.life -= dt
		a.vel.y -= 9.8 * dt
		var to: Vector3 = a.pos + a.vel * dt
		var by: Fighter = a.by
		var hit: Fighter = null
		var where := ""
		var near := INF
		for o in fighters:
			if o.team == by.team or not o.alive():
				continue
			var d := Vector2(o.pos.x - to.x, o.pos.z - to.z)
			if d.length_squared() > 4.0:
				continue
			var w := _touch(o, a.pos, to, 0.0)
			if w != "" and d.length_squared() < near:
				near = d.length_squared()
				hit = o
				where = w
		if hit and hit.perch > 0.0 and rng.randf() < 0.45:       # behind the battlements
			hit = null
			a.life = 0.0
			events.append({what = "stuck", who = by, at = to, way = a.vel.normalized()})
		elif hit:
			a.life = 0.0
			var facing := absf(hit.angle_to(hit.pos - a.vel))
			if hit.has_shield() and facing < hit.shield.arc and where != "horse" and (hit.state == Fighter.State.BLOCK or (facing < 0.9 and rng.randf() < 0.5)):
				_hurt_shield(hit, a.hurt * 0.5)
				events.append({what = "block", who = by, on = hit, at = to, perfect = false, arrow = true})
			else:
				_wound(by, hit, a.hurt * by.might, by.weapon.get("through", 0.1), where, to, a.vel.normalized() * 0.5, true)
		elif to.y < 0.02 or fort and fort.stops(to):
			a.life = 0.0
			var whole := rng.randf() < 0.75 and not (fort and to.y >= 0.02)      # the rest have snapped
			if whole:
				lying.append({pos = Vector3(to.x, 0, to.z), n = 1, id = a.id, gun = false})
			events.append({what = "stuck", who = by, at = to, way = a.vel.normalized(), id = a.id if whole else 0})
		a.pos = to
	arrows = arrows.filter(func(x): return x.life > 0.0)


# --- What lies about ---------------------------------------------------------

var lying: Array[Dictionary] = []      ## arrows to pick up: {pos, n, id}
var chest := Vector3.INF               ## your baggage, where you started
var chest_left := 3

## You pick up what you walk over, or what you can lean down to from a slow horse.
func _gather() -> void:
	if player == null or not player.alive() or player.quiver == 0 or player.arrows >= player.quiver or player.horse and absf(player.horse.v) > 4.5:
		return
	var gun := player.weapon.has("gun") or player.other.has("gun")
	for a in lying:
		if a.get("gun", false) == gun and a.pos.distance_squared_to(player.pos) < 2.6:
			var n := mini(a.n, player.quiver - player.arrows)
			player.arrows += n
			a.n -= n
			events.append({what = "gather", who = player, gun = gun, n = n, id = a.id, left = a.n})
			if player.arrows >= player.quiver:
				break
	lying = lying.filter(func(a): return a.n > 0)


func by_chest() -> bool:
	return player != null and player.alive() and chest != Vector3.INF and player.pos.distance_to(chest) < 3.0


## What the chest would do for you now, or nothing.
func chest_has() -> String:
	if not by_chest():
		return ""
	if chest_left <= 0:
		return "empty"
	var got: Array = []
	if player.arrows < player.quiver: got.append("powder and shot" if player.weapon.has("gun") or player.other.has("gun") else "arrows")
	if player.kit.get("shield", "") != "" and (player.shield.is_empty() or player.shield_hp < player.shield.hp * 0.7): got.append("a fresh shield")
	return " and ".join(got) if not got.is_empty() else "nothing"


func open_chest() -> bool:
	if chest_has() in ["", "empty", "nothing"]:
		return false
	chest_left -= 1
	player.arrows = player.quiver
	if player.kit.get("shield", "") != "":
		player.shield = Gear.find("shield", player.kit.shield)
		player.shield_hp = player.shield.hp
	events.append({what = "chest", who = player})
	return true


## Down from the saddle. The horse waits where you leave it.
func dismount(f: Fighter) -> Horse:
	if f.horse == null or not f.alive() or absf(f.horse.v) > 3.2 or f.state not in [Fighter.State.READY, Fighter.State.BLOCK, Fighter.State.RECOVER]:
		return null
	var h := f.horse
	h.v = 0.0
	f.horse = null
	f.vel = Vector3.ZERO
	f.pos -= h.forward().cross(Vector3.UP) * 0.85      # by the left stirrup
	f.enter(Fighter.State.RECOVER)
	events.append({what = "down", who = f, horse = h})
	return h


func mount_up(f: Fighter, h: Horse, at: Vector3) -> bool:
	if f.horse or not f.alive() or h.hp <= 0.0 or f.pos.distance_to(at) > 2.8 or f.state not in [Fighter.State.READY, Fighter.State.BLOCK, Fighter.State.RECOVER]:
		return false
	f.horse = h
	h.v = 0.0
	f.pos = Vector3(at.x, f.pos.y, at.z)
	f.vel = Vector3.ZERO
	f.enter(Fighter.State.RECOVER)
	return true


# --- Blows -------------------------------------------------------------------

## Which part of a man a line passes through: head, body, horse or nothing.
func _touch(o: Fighter, a: Vector3, b: Vector3, fat: float) -> String:
	var up := o.seat()
	var lean := o.forward() * 0.04
	var h := Combat.segment_distance(a, b, o.pos + Vector3(0, 1.62 + up, 0) + lean, o.pos + Vector3(0, 1.70 + up, 0) + lean) - Combat.HEAD_RADIUS - fat
	var d := Combat.segment_distance(a, b, o.pos + Vector3(0, 0.25 if up == 0.0 else 0.6 + up, 0), o.pos + Vector3(0, 1.38 + up, 0) + lean) - Combat.BODY_RADIUS - fat
	if minf(h, d) <= 0.0:
		return "head" if h < d else "body"
	if o.horse:
		var f := o.horse.forward()
		if Combat.segment_distance(a, b, o.pos + Vector3(0, 1.05, 0) - f * 0.75, o.pos + Vector3(0, 1.15, 0) + f * 0.85) < 0.36 + fat:
			return "horse"
	return ""


const SHIELD_WEAR := 0.6      ## how much of a blow's strength the shield itself suffers

func _hurt_shield(o: Fighter, n: float) -> void:
	o.shield_hp -= n
	if o.shield_hp <= 0.0 and not o.shield.is_empty():
		o.shield = {}
		events.append({what = "shield_broken", who = o})


func _wound(f: Fighter, o: Fighter, amount: float, through: float, where: String, at: Vector3, push: Vector3, arrow := false) -> void:
	if where == "horse":
		o.horse.hp -= amount * (2.2 if f.weapon.has("long") and not arrow else 0.9)
		events.append({what = "horse_hit", who = f, on = o, at = at})
		if o.horse.hp <= 0.0:
			_unhorse(o)
		return
	var cover := o.helmet if where == "head" else o.armour
	var past := o.has_shield() and o.state == Fighter.State.BLOCK      # the shield was up, but he came round it
	var stopped := cover * (1.0 - through)
	amount *= 1.0 - stopped
	if arrow and where == "head":
		amount *= 1.7
	if o.is_player:
		amount *= damage_to_player
		mercy = breather
	o.hp -= amount
	if not o.horse:
		o.vel += push
	f.hits_landed += 1
	if o.hp <= 0.0:
		o.hp = 0.0
		o.enter(Fighter.State.DEAD)
		o.vel += push * 0.8
		f.kills += 1
		if o.arrows > 3 and not o.is_player:      # what's left in his quiver
			lying.append({pos = o.pos, n = clampi(o.arrows / 2, 2, 10), id = 0, gun = o.weapon.has("gun") or o.other.has("gun")})
		if o.horse:
			events.append({what = "loose_horse", who = o, horse = o.horse})
			o.horse = null
	elif not (arrow and o.state == Fighter.State.SWING):
		o.enter(Fighter.State.STAGGER)
	events.append({what = "hit", who = f, on = o, at = at, head = where == "head", amount = amount, dead = not o.alive(), way = push, arrow = arrow, past = past, cover = cover, stopped = stopped})


func _unhorse(o: Fighter) -> void:
	var h := o.horse
	events.append({what = "horse_down", who = o, horse = h})
	o.horse = null
	o.vel = h.forward() * h.v * 0.5
	o.pos += o.right() * 0.7
	o.hp = maxf(o.hp - 8.0, 1.0)
	o.enter(Fighter.State.STAGGER)


func _trample(f: Fighter) -> void:
	var h := f.horse
	var nose := f.pos + h.forward() * 1.15
	for o in fighters:
		if o.team == f.team or not o.alive() or o.horse or h.trampled.has(o.id) or nose.distance_squared_to(o.pos) > 0.95:
			continue
		h.trampled[o.id] = 1.2
		# A levelled spear stops a horse.
		if o.weapon.has("long") and absf(o.angle_to(f.pos)) < 0.6 and o.state in [Fighter.State.READY, Fighter.State.DRAW] and h.v > 5.0:
			h.hp -= 30.0 + h.v * 7.0
			h.v *= 0.25
			h.rear = 1.0
			events.append({what = "horse_hit", who = o, on = f, at = nose + Vector3(0, 1.2, 0)})
			if h.hp <= 0.0:
				_unhorse(f)
				return
			continue
		# A raised shield takes the horse's shoulder: you're shoved back, bruised, and still covered.
		if o.has_shield() and o.state == Fighter.State.BLOCK and absf(o.angle_to(f.pos)) < o.shield.arc:
			_hurt_shield(o, h.v * 3.0)
			o.hp = maxf(o.hp - h.v * (damage_to_player if o.is_player else 1.0) * (1.0 - o.armour), 1.0)
			o.vel += h.forward() * h.v * 0.4
			h.v *= 0.55
			o.blocks_made += 1
			events.append({what = "block", who = f, on = o, at = o.pos + Vector3(0, 1.2, 0), perfect = false, horse = true})
			continue
		if o.is_player:      # the horse or the sword, not both in one pass
			if f.state == Fighter.State.SWING:
				f.struck = true
			elif f.state == Fighter.State.DRAW:
				f.enter(Fighter.State.READY)
		_wound(f, o, h.v * 3.0, 0.4, "body", o.pos + Vector3(0, 1.1, 0), h.forward() * h.v * 0.55)
		if not events.is_empty() and events[-1].what == "hit":
			events[-1].rode = true
		h.v *= 0.80


func _sweep(f: Fighter, from: float, to: float) -> void:
	if to < Combat.LIVE_FROM or from > Combat.LIVE_TO:
		return
	_near.clear()
	var far: float = f.weapon.reach + 1.7 + (0.6 if f.horse else 0.0)
	for o in fighters:
		if o.team != f.team and o.alive() and o.pos.distance_squared_to(f.pos) < far * far:
			_near.append(o)
	if _near.is_empty():
		return
	var steps := 4
	for i in steps:
		var part := lerpf(from, to, (i + 1.0) / steps)
		if part < Combat.LIVE_FROM or part > Combat.LIVE_TO:
			continue
		var blade := f.blade_at(part)
		var best: Fighter = null
		var where := ""
		var near := INF
		for o in _near:
			if f.pos.distance_to(o.pos) >= near:
				continue
			var w := _touch(o, blade[0], blade[1], 0.06 if f.horse else 0.0)
			if w != "":
				near = f.pos.distance_to(o.pos)
				best = o
				where = w
		if best:
			_meet(f, best, part, where, blade)
			return


func _meet(f: Fighter, o: Fighter, part: float, where: String, blade: Array) -> void:
	f.struck = true
	var head := where == "head"
	var chest := o.pos + Vector3(0, (1.66 if head else 1.2) + (0.0 if where == "horse" else o.seat()), 0)
	var at: Vector3 = Geometry3D.get_closest_point_to_segment(chest, blade[0], blade[1])
	var towards := (o.pos - f.pos).normalized()
	var base: float = f.weapon.hurt[f.dir]
	var angle := absf(o.angle_to(f.pos))
	var kept := Combat.guard_result(o.t, angle) if o.state == Fighter.State.BLOCK and where != "horse" else Combat.Guard.OPEN
	if kept in [Combat.Guard.OPEN, Combat.Guard.STALE] and o.state == Fighter.State.BLOCK and where != "horse" and o.has_shield() and o.t >= Combat.BLOCK_RAISE and angle < o.shield.arc:
		kept = Combat.Guard.BLOCKED
	if kept == Combat.Guard.PARRIED and o.has_shield() and not o.fresh:
		kept = Combat.Guard.BLOCKED
	if kept >= Combat.Guard.BLOCKED:
		o.guard = Combat.block_for(f.dir)
		f.parried = kept == Combat.Guard.PARRIED
		f.enter(Fighter.State.REBOUND)
		f.stop_time = 0.04
		o.blocks_made += 1
		o.guard_rest = 0.0
		if f.parried:
			o.parries += 1
			o.enter(Fighter.State.READY)
		elif o.has_shield():
			_hurt_shield(o, base * f.weapon.get("breaks", 1.0) * SHIELD_WEAR)
		if not f.horse:
			f.vel -= f.forward() * (2.4 if f.parried else 1.4)
		events.append({what = "block", who = f, on = o, at = at, perfect = f.parried})
		return
	var amount := Combat.damage(base, part, (f.vel - o.vel).dot(towards), head, 0.0) * f.might
	if kept == Combat.Guard.STALE:
		amount *= Combat.STALE_CUT
	f.stop_time = 0.0 if f.horse else 0.07
	_wound(f, o, amount, f.weapon.through, where, at, towards * 1.8)


func _push_apart() -> void:
	var n := fighters.size()
	for i in n:
		var a := fighters[i]
		if not a.alive() or a.perch > 0.0:
			if deck:      # whoever falls at the rail falls on this side of it
				a.pos.x = clampf(a.pos.x, -Deck.HALF.x, Deck.HALF.x)
				a.pos.z = clampf(a.pos.z, -Deck.HALF.y, Deck.HALF.y)
			continue
		for j in range(i + 1, n):
			var b := fighters[j]
			var wide := 0.8 + (0.35 if a.horse else 0.0) + (0.35 if b.horse else 0.0)
			if absf(a.pos.x - b.pos.x) > wide or absf(a.pos.z - b.pos.z) > wide or not b.alive() or b.perch > 0.0:
				continue
			var d := b.pos - a.pos
			var gap := d.length()
			var want := wide - (0.08 if a.team != b.team else 0.0)
			if gap < want:
				var push := (d / gap if gap > 0.01 else Vector3(1, 0, 0)) * (want - gap) * 0.5
				var share := 1.0 if a.horse == null and b.horse == null or a.horse and b.horse else (0.3 if a.horse else 1.7)
				a.pos -= push * share
				b.pos += push * (2.0 - share)
		a.pos.y = 0.0
		if deck:
			for m: Vector2 in Deck.MASTS:
				var off := Vector2(a.pos.x, a.pos.z) - m
				if off.length() < 0.75:
					off = m + (off.normalized() if off.length() > 0.01 else Vector2.RIGHT) * 0.75
					a.pos = Vector3(off.x, 0, off.y)
			a.pos.x = clampf(a.pos.x, -Deck.HALF.x, Deck.HALF.x)
			a.pos.z = clampf(a.pos.z, -Deck.HALF.y, Deck.HALF.y)
			continue
		if fort:
			continue
		var flat := Vector2(a.pos.x, a.pos.z)
		if flat.length() > FIELD:
			flat = flat.normalized() * FIELD
			a.pos = Vector3(flat.x, 0, flat.y)
