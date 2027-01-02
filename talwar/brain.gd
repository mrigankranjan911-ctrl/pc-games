class_name Brain
extends RefCounted
## How a computer fighter thinks. Better skill means quicker, truer blocks and shorter pauses.

var me: Fighter
var target: Fighter
var rng := RandomNumberGenerator.new()

var next_attack := 0.0
var hold_for := 0.0
var notice := 0.0
var seen_threat := -1        ## the attacker and blow being reacted to
var answer := -1
var block_left := 0.0
var circle := 1.0
var circle_left := 0.0
var think := 0.0
var feint := false
var stays := false            ## finishes his own blow instead of pulling out to block
var blocked_before := 0


func _init(f: Fighter, s: int) -> void:
	me = f
	rng.seed = s
	next_attack = rng.randf_range(0.3, 1.2)
	think = rng.randf() * 0.4


func step(b: Battle, dt: float) -> Vector2:
	think -= dt
	next_attack -= dt
	circle_left -= dt
	if circle_left <= 0.0:
		circle_left = rng.randf_range(0.8, 2.4)
		circle = [-1.0, 1.0, 0.0][rng.randi() % 3]
	if target == null or not target.alive() or think <= 0.0:
		think = rng.randf_range(0.4, 0.7)
		target = b.pick_target(me)
	if b.fort:
		var going = _siege(b)
		if going != null:
			_idle()
			return _walk_to(going, dt)
	if target == null:
		return _travel(b, dt)
	var gap := me.pos.distance_to(target.pos)
	_choose_weapon(gap)
	if b.orders_apply(me) and gap > 3.2:
		var far: float = 0.0 if not Gear.shoots(me.weapon) or me.arrows <= 0 or b.guns.hold_fire and me.weapon.has("gun") else _far()
		var o := b.order_of(me)
		if gap < far and not (o == Battle.Order.FOLLOW and b.player.vel.length() > 1.5) and (b.station(me) as Vector3).distance_to(me.pos) < 1.4:
			pass      # in his place, and somebody's in range
		elif o == Battle.Order.HOLD or (o == Battle.Order.FOLLOW and gap > 7.0):
			_idle()
			return _travel(b, dt)
	var d := target.pos - me.pos
	me.turn_to(atan2(d.x, d.z), dt)
	me.pitch = 0.0
	if me.horse and not target.horse:
		me.pitch = -0.55
	elif target.horse and not me.horse:
		me.pitch = 0.32
	_defend(b, dt)
	if me.weapon.has("gun"):
		return _gunner(b, gap)
	if Gear.shoots(me.weapon):
		return _archer(b, gap, dt)
	return _rider(b, gap, dt) if me.horse else _fight(b, gap)


## Where the siege wants him, or null if he should just fight.
func _siege(b: Battle):
	var f := b.fort
	if target and (not f.in_sight(me, target) if Gear.shoots(me.weapon) else not f.reachable(me, target)):
		target = null
	if me.perch > 0.0:
		return me.pos if target == null else null
	if b.orders_apply(me) and not me in f.crew:
		return null
	if not f.is_open():
		if target and (Gear.shoots(me.weapon) or me.pos.distance_to(target.pos) < 5.0) and not me in f.crew:
			return null
		if Gear.shoots(me.other) and me.arrows > 0:
			me.swap()
		return f.post(b, me)
	if target == null:       # nobody in reach: go in, or wait for them
		if me.team == 0:
			return f.way(me.pos, Vector3(clampf(me.pos.x, -4.0, 4.0), 0, f.half.y - 34.0))
		return f.post(b, me)
	if Gear.shoots(me.weapon):
		return null
	var next := f.way(me.pos, target.pos)
	return null if next == target.pos or me.pos.distance_to(target.pos) < 3.0 else next


func _walk_to(spot: Vector3, dt: float) -> Vector2:
	var d := spot - me.pos
	d.y = 0.0
	if d.length() < 0.5:
		me.turn_to(0.0 if me.team == 0 else PI, dt)
		return Vector2.ZERO
	me.turn_to(atan2(d.x, d.z), dt)
	return Vector2(d.normalized().dot(me.right()), d.normalized().dot(me.forward())) * clampf(d.length() / 1.2, 0.35, 1.0)


func _idle() -> void:
	if me.state == Fighter.State.BLOCK:
		me.lower()
	elif me.state == Fighter.State.DRAW:
		me.block(me.guard)


func _travel(b: Battle, dt: float) -> Vector2:
	var spot = b.station(me)
	if spot == null:
		return Vector2.ZERO
	var d: Vector3 = spot - me.pos
	if me.horse:
		me.turn_to(me.horse.yaw, dt)
		return Vector2(0, -1) if d.length() < 2.5 else steer(spot, clampf(d.length() / 14.0, 0.35, 1.0))
	if d.length() < 0.7:
		me.turn_to(b.station_yaw(me), dt)
		return Vector2.ZERO
	me.turn_to(atan2(d.x, d.z), dt)
	var ease_in := clampf(d.length() / 2.0, 0.35, 1.0)
	return Vector2(d.normalized().dot(me.right()), d.normalized().dot(me.forward())) * ease_in


func _defend(b: Battle, dt: float) -> void:
	var threat := b.threat_to(me)
	if threat == null:
		seen_threat = -1
		if me.state == Fighter.State.BLOCK:
			block_left -= dt
			if block_left <= 0.0:
				me.lower()
		return
	var key := threat.id * 8 + int(threat.let_go)
	if key != seen_threat:
		seen_threat = key
		stays = rng.randf() > 0.15 + me.skill * 0.7
		if threat.let_go:
			# He's coming. Aim to have the guard fresh as the blow lands; the raw recruit misjudges it.
			var good := rng.randf() < lerpf(0.34, 0.80, me.skill)
			var early := lerpf(0.26, 0.12, me.skill) + rng.randfn(0.0, lerpf(0.11, 0.04, me.skill))
			answer = 0 if good else -1
			notice = maxf(threat.lands_in() - early, rng.randf_range(0.0, 0.05))
		else:
			# Only a raised sword so far. The nervous put their guard up too soon, and can be baited.
			answer = 0 if rng.randf() < lerpf(0.16, 0.03, me.skill) else -1
			notice = rng.randf_range(0.15, 0.4)
	notice -= dt
	if notice > 0.0 or answer < 0:
		return
	if me.state == Fighter.State.DRAW and stays:
		return
	if me.block(Combat.block_for(threat.dir)):
		block_left = rng.randf_range(0.08, 0.3) + (rng.randf_range(0.2, 0.7) if me.has_shield() else 0.0)


func _fight(b: Battle, gap: float) -> Vector2:
	var move := Vector2.ZERO
	var reach := me.reach() + (0.3 if target.horse else 0.0)
	if me.blocks_made > blocked_before:
		# A good block opens the other man up.
		blocked_before = me.blocks_made
		if rng.randf() < 0.35 + me.skill * 0.6:
			next_attack = lerpf(0.25, 0.03, me.skill)
			block_left = 0.0
			seen_threat = -1
	var wary := seen_threat >= 0 and answer >= 0
	# A spear's levelled before the horse arrives
	var early := 0.95
	if target.horse and me.weapon.has("long"):
		early += clampf(target.vel.dot((me.pos - target.pos).normalized()), 0.0, 11.0) * 0.8
	match me.state:
		Fighter.State.DRAW:
			move.y = 1.0 if gap > reach - 0.4 else 0.1
			if feint and not me.let_go and me.t > 0.22:
				feint = false
				me.block(rng.randi() % 4)
				block_left = 0.05
				next_attack = rng.randf_range(0.05, 0.25)
			elif not me.let_go and me.t >= me.windup() + hold_for and gap < reach + target.vel.dot((me.pos - target.pos).normalized()) * 0.15:
				me.release(b.tell_for(me, target))
				next_attack = rng.randf_range(0.5, 1.3) * lerpf(1.7, 0.75, me.skill)
			elif me.t > 2.5:
				me.block(me.guard)
				block_left = 0.1
		Fighter.State.SWING:
			move.y = 0.7 if gap > 1.2 else 0.0
		_:
			if gap > reach + early:
				move.y = 1.0 if not (target.horse and me.weapon.has("long") and gap < 16.0) else 0.0
			elif next_attack <= 0.0 and not wary and b.may_attack(me, target) and me.attack(_choose()):
				hold_for = rng.randf_range(0.0, 0.12) if rng.randf() < 0.55 else rng.randf_range(0.15, 0.6)
				hold_for += (1.0 - me.skill) * rng.randf_range(0.05, 0.4)
				feint = rng.randf() < me.skill * 0.22
			else:
				move = Vector2(circle * 0.55, clampf((gap - reach - 0.3) * 1.6, -1.0, 1.0))
	return move


func _choose() -> int:
	# Mostly what the weapon's good at
	var best := 0
	var top := 0.0
	for i in 4:
		var v: float = me.weapon.hurt[i] * rng.randf_range(0.45, 1.0)
		if v > top:
			top = v
			best = i
	return best


func _choose_weapon(gap: float) -> void:
	if me.other.is_empty():
		return
	var near := 4.5 if not me.horse else 5.5
	if me.weapon.model == "pike" and gap < 1.5 and not target.horse or me.other.model == "pike" and gap > 3.4 and target.pos.distance_to(me.pos) > 3.4:
		if me.swap():
			me.t = Combat.RECOVER * 0.5
		return
	if me.weapon.has("gun") and me.arrows > 0 and me.loaded and gap < near and gap > 1.9 and me.state in [Fighter.State.READY, Fighter.State.DRAW]:
		return      # one barrel first, in his face
	if Gear.shoots(me.weapon) and (gap < near or me.arrows <= 0):
		me.swap()
	elif Gear.shoots(me.other) and me.arrows > 0 and gap > near + (6.0 if not me.other.has("hand") or not me.loaded else 1.5) and not (me.other.has("gun") and me.horse and not me.loaded):
		me.swap()


## The way to push the reins to reach a point.
func steer(to: Vector3, pace: float) -> Vector2:
	var d := to - me.pos
	var off := wrapf(atan2(d.x, d.z) - me.horse.yaw, -PI, PI)
	return Vector2(clampf(-off * 2.4, -1.0, 1.0), pace if absf(off) < 1.2 else minf(pace, 0.45))


var past := 0.0              ## riding on after a pass, before turning back

func _rider(b: Battle, gap: float, dt: float) -> Vector2:
	past -= dt
	var h := me.horse
	var way := (target.pos - me.pos).normalized()
	var ahead := h.forward().dot(way)
	var closing := maxf((h.forward() * h.v - target.vel).dot(way), 0.0)
	var reach := me.reach()
	if me.state == Fighter.State.DRAW and not me.let_go and gap < reach + closing * 0.16 and me.t >= me.windup():
		me.release(b.tell_for(me, target) * 0.6)
		next_attack = rng.randf_range(0.3, 0.8)
	elif me.state in [Fighter.State.READY, Fighter.State.RECOVER] and next_attack <= 0.0 and gap < 5.0 + closing * 0.9 and b.may_attack(me, target):
		me.attack(_choose())
	if past > 0.0:
		return Vector2(circle * 0.25, 1.0)
	if gap < 2.4 and ahead < 0.4 and h.v > 4.0:
		past = rng.randf_range(1.0, 1.9)
	# Pass him on the sword side
	var side := h.forward().cross(Vector3.UP)
	var spot := target.pos + target.vel * minf(gap / 9.0, 0.8) - side * 0.95 * (1.0 if gap < 14.0 else 0.0)
	var pace := 1.0
	if gap < 6.0 and target.horse:
		pace = 0.55
	return steer(spot, pace)


var spread := Vector2.ZERO

func _archer(b: Battle, gap: float, dt: float) -> Vector2:
	var move := Vector2.ZERO
	var far := 46.0
	match me.state:
		Fighter.State.READY, Fighter.State.RECOVER:
			if gap < far and next_attack <= 0.0 and me.arrows > 0 and me.attack(Combat.Dir.THRUST):
				hold_for = rng.randf_range(0.1, 0.7) * (1.6 - me.skill)
				var loose := lerpf(0.050, 0.014, me.skill) * (1.5 if me.horse else 1.0)
				spread = Vector2(rng.randfn(0.0, loose), rng.randfn(0.0, loose * 0.8))
		Fighter.State.DRAW:
			if not me.let_go and me.t > me.windup() + hold_for:
				me.release()
				next_attack = rng.randf_range(0.5, 1.6) * lerpf(1.6, 0.9, me.skill)
	if me.horse:      # round and round, shooting inwards
		var out := (me.pos - target.pos).normalized()
		var spot := target.pos + out.rotated(Vector3.UP, 0.55 if id_side() else -0.55) * 19.0
		return steer(spot, 0.85)
	if me.perch > 0.0:
		return move
	if gap > far - 6.0:
		move.y = 1.0
	elif gap < 9.0:
		move.y = -0.7
	return move


func _far() -> float:
	return minf(me.weapon.far * 1.25, 60.0) if me.weapon.has("gun") else 46.0


func _gunner(b: Battle, gap: float) -> Vector2:
	var far := _far()
	var alone: bool = b.brains.size() < 6
	match me.state:
		Fighter.State.READY, Fighter.State.RECOVER:
			if me.loaded and gap < far and next_attack <= 0.0 and me.arrows > 0 and not (b.guns.hold_fire and me.team == 0 and gap > 6.0) and me.attack(Combat.Dir.THRUST):
				hold_for = rng.randf_range(0.15, 0.6) * (1.6 - me.skill)
				var loose := lerpf(0.030, 0.007, me.skill)
				spread = Vector2(rng.randfn(0.0, loose), rng.randfn(0.0, loose * 0.7))
		Fighter.State.DRAW:
			if not me.let_go and me.t > me.windup() and (gap < 9.0 or b.guns.said(me.team) and me.t > me.windup() + hold_for * 0.4 or alone and me.t > me.windup() + hold_for):
				me.release(Combat.FUSE if me.weapon.has("match") else 0.02)
				next_attack = rng.randf_range(0.1, 0.5)
	if me.horse:      # up to within range, fire, away to load
		var out := (me.pos - target.pos).normalized()
		if me.loaded:
			return steer(target.pos + out.rotated(Vector3.UP, 0.4 if id_side() else -0.4) * 11.0, 0.8)
		return steer(me.pos + out * 20.0, 0.9 if gap < 24.0 else 0.1)
	if me.perch > 0.0:
		return Vector2.ZERO
	if not me.loaded:
		return Vector2(0, -0.6) if gap < 7.0 else Vector2.ZERO
	return Vector2(0, 1.0) if gap > far - 5.0 and me.state != Fighter.State.DRAW else Vector2.ZERO


func id_side() -> bool:
	return me.id % 2 == 0


## Where to point the arrow: ahead of him, and up a little for the drop.
func shot(from: Vector3) -> Vector3:
	if target == null:
		return me.forward()
	var up := target.seat() + 1.15 + target.pos.y
	if me.weapon.has("gun"):
		return (target.pos + Vector3(0, target.seat() + 1.15, 0) - from).normalized().rotated(Vector3.UP, spread.x).rotated(me.right(), spread.y)
	var time := from.distance_to(target.pos) / Combat.ARROW_SPEED
	var to := Vector3(target.pos.x, 0, target.pos.z) + target.vel * time * lerpf(0.5, 1.0, me.skill) + Vector3(0, up + 4.9 * time * time, 0) - me.vel * 0.7 * time
	var way := (to - from).normalized()
	return way.rotated(Vector3.UP, spread.x).rotated(me.right(), spread.y)
