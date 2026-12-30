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
	if target == null:
		return _travel(b, dt)
	var gap := me.pos.distance_to(target.pos)
	if b.orders_apply(me) and gap > 3.2:
		if b.order == Battle.Order.HOLD or (b.order == Battle.Order.FOLLOW and gap > 7.0):
			_idle()
			return _travel(b, dt)
	var d := target.pos - me.pos
	me.turn_to(atan2(d.x, d.z), dt)
	me.pitch = 0.0
	_defend(b, dt)
	return _fight(b, gap)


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
		block_left = rng.randf_range(0.08, 0.3)


func _fight(b: Battle, gap: float) -> Vector2:
	var move := Vector2.ZERO
	var reach := 1.75
	if me.blocks_made > blocked_before:
		# A good block opens the other man up.
		blocked_before = me.blocks_made
		if rng.randf() < 0.35 + me.skill * 0.6:
			next_attack = lerpf(0.25, 0.03, me.skill)
			block_left = 0.0
			seen_threat = -1
	var wary := seen_threat >= 0 and answer >= 0
	match me.state:
		Fighter.State.DRAW:
			move.y = 1.0 if gap > 1.35 else 0.1
			if feint and not me.let_go and me.t > 0.22:
				feint = false
				me.block(rng.randi() % 4)
				block_left = 0.05
				next_attack = rng.randf_range(0.05, 0.25)
			elif not me.let_go and me.t >= Combat.WINDUP + hold_for and gap < reach + target.vel.dot((me.pos - target.pos).normalized()) * 0.15:
				me.release(b.tell_for(me, target))
				next_attack = rng.randf_range(0.5, 1.3) * lerpf(1.7, 0.75, me.skill)
			elif me.t > 2.5:
				me.block(me.guard)
				block_left = 0.1
		Fighter.State.SWING:
			move.y = 0.7 if gap > 1.2 else 0.0
		_:
			if gap > 2.7:
				move.y = 1.0
			elif next_attack <= 0.0 and not wary and b.may_attack(me, target) and me.attack(_choose()):
				hold_for = rng.randf_range(0.0, 0.12) if rng.randf() < 0.55 else rng.randf_range(0.15, 0.6)
				hold_for += (1.0 - me.skill) * rng.randf_range(0.05, 0.4)
				feint = rng.randf() < me.skill * 0.22
			else:
				move = Vector2(circle * 0.55, clampf((gap - 2.05) * 1.6, -1.0, 1.0))
	return move


func _choose() -> int:
	return rng.randi() % 4
