class_name Battle
extends RefCounted
## The whole fight, one step at a time. Works without a screen, so tests can run hundreds of battles.

enum Order { CHARGE, HOLD, FOLLOW }
const ORDER_NAMES := ["Charge", "Hold here", "Follow me"]
const FIELD := 58.0

var fighters: Array[Fighter] = []
var brains := {}
var player: Fighter
var order := Order.CHARGE
var hold_at := Vector3.ZERO
var hold_yaw := 0.0
var events: Array[Dictionary] = []
var time := 0.0
var damage_to_player := 1.0
var warning := 0.30          ## how long an enemy gives himself away before he strikes at the player
var rng := RandomNumberGenerator.new()
var _near: Array[Fighter] = []
var reserves := [[], []]      ## men still coming up the road, each a dictionary as World.soldier makes
var cap := 28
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
	f.armour = [0.0, 0.28, 0.14, 0.14][kind]
	f.pos = at
	f.yaw = yaw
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
	me.hp = clampf(hero.get("hp", 100.0), 15.0, 100.0)
	me.might = 1.0 + hero.get("sword", 1) * 0.04
	for team in 2:
		var men: Array = mine if team == 0 else theirs
		var now := mini(men.size(), cap)
		var across := mini(now, 14)
		for i in now:
			var x := (i % across - (across - 1) / 2.0) * 1.8
			var z := (-1.0 if team == 0 else 1.0) * (apart / 2.0 + (i / across) * 2.4)
			_recruit(team, men[i], Vector3(x + rng.randf_range(-0.3, 0.3), 0, z + rng.randf_range(-0.4, 0.4)))
		reserves[team] = men.slice(now)


func _dress(f: Fighter, d: Dictionary) -> void:
	f.name = d.get("name", "")
	f.troop = d.get("troop", -1)
	f.armour += d.get("armour", 0.0)
	f.look = d


func _recruit(team: int, d: Dictionary, at: Vector3) -> Fighter:
	var skill := clampf(float(d.skill) + rng.randf_range(-0.07, 0.07) + (level_skill if team == 1 else 0.0), 0.02, 0.97)
	var f := add(team, d.kind, skill, at, 0.0 if team == 0 else PI)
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
			var f := _recruit(team, reserves[team].pop_front(), Vector3((i - 3) * 1.9, 0, (-1.0 if team == 0 else 1.0) * 50.0))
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
	return 0 if count(1) == 0 else -1


func give(o: int) -> void:
	order = o as Order
	if player:
		hold_at = player.pos
		hold_yaw = player.yaw


func orders_apply(f: Fighter) -> bool:
	return player != null and player.alive() and f.team == player.team and order != Order.CHARGE


func station(f: Fighter):
	if not orders_apply(f):
		return null
	var centre := hold_at if order == Order.HOLD else player.pos
	var facing := hold_yaw if order == Order.HOLD else player.yaw
	var fwd := Vector3(sin(facing), 0, cos(facing))
	var side := Vector3(-cos(facing), 0, sin(facing))
	var slot := f.id - 1
	return centre - fwd * (1.8 + (slot / 10) * 1.8) + side * ((slot % 10) - 4.5) * 1.5


func station_yaw(_f: Fighter) -> float:
	return hold_yaw if order == Order.HOLD else player.yaw


func pick_target(me: Fighter) -> Fighter:
	var best: Fighter = null
	var score := INF
	for f in fighters:
		if f.team == me.team or not f.alive():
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
	var n := 0
	for b: Brain in brains.values():
		if b.me != me and b.target == target and b.me.alive() and (b.me.state == Fighter.State.DRAW or b.me.state == Fighter.State.SWING):
			n += 1
	return n < 2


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
		if d > 3.1 or absf(f.angle_to(me.pos)) > 0.8 or absf(me.angle_to(f.pos)) > 1.5:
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
	_reinforce(dt)
	for f in fighters:
		if not f.alive():
			if f.vel != Vector3.ZERO:
				f.walk(Vector2.ZERO, dt)
			continue
		if f.is_player and not brains.has(f.id):
			f.turn_to(look, dt)
			f.walk(wish, dt)
		else:
			f.walk(brains[f.id].step(self, dt) if brains.has(f.id) else Vector2.ZERO, dt)
		var before := f.swing_part() if f.state == Fighter.State.SWING else 0.0
		var was := f.state
		f.tick(dt)
		if f.state == Fighter.State.SWING:
			if was != Fighter.State.SWING:
				events.append({what = "swing", who = f})
			if not f.struck:
				_sweep(f, before, f.swing_part())
	_push_apart()


func _sweep(f: Fighter, from: float, to: float) -> void:
	if to < Combat.LIVE_FROM or from > Combat.LIVE_TO:
		return
	_near.clear()
	for o in fighters:
		if o.team != f.team and o.alive() and o.pos.distance_squared_to(f.pos) < 6.5:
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
		var head := false
		var near := INF
		for o in _near:
			var lean := o.forward() * 0.04
			var d := Combat.segment_distance(blade[0], blade[1], o.pos + Vector3(0, 0.25, 0), o.pos + Vector3(0, 1.38, 0) + lean) - Combat.BODY_RADIUS
			var h := Combat.segment_distance(blade[0], blade[1], o.pos + Vector3(0, 1.62, 0) + lean, o.pos + Vector3(0, 1.70, 0) + lean) - Combat.HEAD_RADIUS
			var closest := minf(d, h)
			if closest <= 0.0 and f.pos.distance_to(o.pos) < near:
				near = f.pos.distance_to(o.pos)
				best = o
				head = h < d
		if best:
			_meet(f, best, part, head, blade)
			return


func _meet(f: Fighter, o: Fighter, part: float, head: bool, blade: Array) -> void:
	f.struck = true
	var chest := o.pos + Vector3(0, 1.66 if head else 1.2, 0)
	var at: Vector3 = Geometry3D.get_closest_point_to_segment(chest, blade[0], blade[1])
	var kept := Combat.guard_result(o.t, o.angle_to(f.pos)) if o.state == Fighter.State.BLOCK else Combat.Guard.OPEN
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
		f.vel -= f.forward() * (2.4 if f.parried else 1.4)
		events.append({what = "block", who = f, on = o, at = at, perfect = f.parried})
		return
	var towards := (o.pos - f.pos).normalized()
	var amount := Combat.damage(f.dir, part, (f.vel - o.vel).dot(towards), head, o.armour) * f.might
	if kept == Combat.Guard.STALE:
		amount *= Combat.STALE_CUT
	if o.is_player:
		amount *= damage_to_player
	o.hp -= amount
	o.vel += towards * 1.8
	f.stop_time = 0.07
	f.hits_landed += 1
	if o.hp <= 0.0:
		o.hp = 0.0
		o.vel += towards * 1.6
		o.enter(Fighter.State.DEAD)
		f.kills += 1
	else:
		o.enter(Fighter.State.STAGGER)
	events.append({what = "hit", who = f, on = o, at = at, head = head, amount = amount, dead = not o.alive(), way = towards})


func _push_apart() -> void:
	var n := fighters.size()
	for i in n:
		var a := fighters[i]
		if not a.alive():
			continue
		for j in range(i + 1, n):
			var b := fighters[j]
			if absf(a.pos.x - b.pos.x) > 0.8 or absf(a.pos.z - b.pos.z) > 0.8 or not b.alive():
				continue
			var d := b.pos - a.pos
			var gap := d.length()
			var want := 0.72 if a.team != b.team else 0.8
			if gap < want:
				var push := (d / gap if gap > 0.01 else Vector3(1, 0, 0)) * (want - gap) * 0.5
				a.pos -= push
				b.pos += push
		a.pos.y = 0.0
		var flat := Vector2(a.pos.x, a.pos.z)
		if flat.length() > FIELD:
			flat = flat.normalized() * FIELD
			a.pos = Vector3(flat.x, 0, flat.y)
