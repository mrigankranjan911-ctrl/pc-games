class_name Gunfire
extends RefCounted
## Powder in the field: shots, volleys, misfires, frightened horses and cannon. Rules only, no pictures.

const DAMP := 0.38           ## how often a match fails in the rain
const CREW_NEAR := 2.6
const RAKE := {name = "Field gun", load = 11.0, far = 105.0, hurt = 150.0, grape = 24.0}

var b: Battle
var rain := false
var cannon: Array[Dictionary] = []      ## {team, pos, yaw, load, out, by_hand, id}
var volley := [-9.0, -9.0]              ## when each side last heard the word
var hold_fire := false                  ## your own gunmen wait for you


func _init(battle: Battle) -> void:
	b = battle


func step(dt: float) -> void:
	for team in 2:
		_word(team)
	for c in cannon:
		_serve(c, dt)


# --- Hand guns ---------------------------------------------------------------

## Gunmen in a body level, wait for each other, and fire together.
func _word(team: int) -> void:
	var ready := 0
	var loaded := 0
	var oldest := 0.0
	for f in b.fighters:
		if f.team != team or not f.alive() or f.is_player or not f.weapon.has("gun") or not f.loaded:
			continue
		loaded += 1
		if f.state == Fighter.State.DRAW and f.t > f.windup():
			ready += 1
			oldest = maxf(oldest, f.t)
	if ready == 0 or b.time - volley[team] < 1.2:
		return
	if ready >= maxi(1, ceili(loaded * 0.7)) or oldest > 2.6:
		volley[team] = b.time
		if ready >= 4:
			b.events.append({what = "word", who = b.fighters[0], team = team, n = ready})


func said(team: int) -> bool:
	return b.time - volley[team] < 0.45


func fire(f: Fighter) -> void:
	var early := f.t < f.windup() * 0.8
	f.enter(Fighter.State.RECOVER)
	if early or not f.loaded or f.arrows <= 0:
		return
	var from := f.to_world(Vector3(0.10, 1.49, 0.30 + (0.4 if f.weapon.has("hand") else 1.0)))
	if rain and f.weapon.has("match") and b.rng.randf() < DAMP:
		f.loading = f.weapon.load * 0.55        # a new match and fresh priming, and the ball's still down there
		f.loaded = false
		b.events.append({what = "misfire", who = f, at = from})
		return
	f.loaded = false
	f.loading = 0.0
	f.arrows -= 1
	var way := b.aim
	var brain: Brain = b.brains.get(f.id)
	if brain:
		way = brain.shot(from)
	way = way.normalized()
	var wild: float = f.weapon.aim * lerpf(1.5, 0.7, f.skill) * (1.0 if f.vel.length() < 0.8 else 2.2) * (1.5 if f.horse else 1.0)
	var n := int(f.weapon.get("pellets", 1))
	var ends: Array = []
	for i in n:
		var w := way.rotated(Vector3.UP, b.rng.randfn(0.0, wild)).rotated(f.right(), b.rng.randfn(0.0, wild * 0.8))
		ends.append(ball(f, from, w, f.weapon.hurt[0], f.weapon.far, f.weapon.through, f.might))
	b.events.append({what = "fire", who = f, at = from, way = way, ends = ends, gun = f.weapon.model})
	_frighten(f.team, from, 13.0, 0.22)


## Follows one ball till it meets something. Returns where.
func ball(f: Fighter, from: Vector3, way: Vector3, hurt: float, far: float, through: float, might := 1.0) -> Vector3:
	var run := far * 2.2
	var end := from + way * run
	if way.y < -0.001:
		var d := from.y / -way.y
		if d < run:
			run = d
			end = from + way * d
	if b.fort:
		var d := 1.0
		while d < run:
			if b.fort.stops(from + way * d):
				run = d
				end = from + way * d
				break
			d += 0.5
	var hit: Fighter = null
	var where := ""
	var near := run + 0.5
	for o in b.fighters:
		if o.team == f.team or not o.alive():
			continue
		var along := (o.pos + Vector3(0, 1.2, 0) - from).dot(way)
		if along < 0.2 or along > near or (from + way * along).distance_to(o.pos + Vector3(0, 1.1 + o.seat(), 0)) > 2.4:
			continue
		var w := b._touch(o, from + way * maxf(0.0, along - 1.3), from + way * (along + 1.3), 0.02)
		if w != "":
			near = along
			hit = o
			where = w
	if hit == null:
		return end
	end = from + way * near
	if hit.perch > 0.0 and b.rng.randf() < 0.45:
		return end
	if hit.is_player:
		hurt *= 0.75        # nobody can block what he can't see coming
	hurt *= clampf(1.0 - (near - far) / far, 0.3, 1.0) if near > far else 1.0
	var facing := absf(hit.angle_to(from))
	if where != "horse" and hit.has_shield() and facing < hit.shield.arc and hit.state == Fighter.State.BLOCK:
		b._hurt_shield(hit, hurt * 0.9)          # a dhal turns an arrow. It only slows a ball
		hurt *= 0.45
		b.events.append({what = "block", who = f, on = hit, at = end, perfect = false, arrow = true})
	b._wound(f, hit, hurt * might, through, where, end, way * 2.4, true)
	if not b.events.is_empty() and b.events[-1].what == "hit":
		b.events[-1].ball = true
	return end


## Horses that haven't been drilled to it don't like the noise.
func _frighten(team: int, at: Vector3, far: float, odds: float) -> void:
	for o in b.fighters:
		if o.team == team or o.horse == null or not o.alive() or o.pos.distance_to(at) > far or o.horse.rear > 0.0:
			continue
		if b.rng.randf() < odds * (1.0 - o.skill * 0.7):
			o.horse.v *= 0.3
			o.horse.rear = 1.0
			b.events.append({what = "shy", who = o})


# --- Cannon ------------------------------------------------------------------

func add_cannon(team: int, at: Vector3) -> Dictionary:
	var c := {team = team, pos = at, yaw = 0.0 if team == 0 else PI, load = b.rng.randf_range(1.0, 2.5), out = 0.0, by_hand = false, tilt = 0.0, id = cannon.size(), shots = 24}
	cannon.append(c)
	return c


func near(at: Vector3) -> int:
	for c in cannon:
		if c.team == 0 and c.out < 3.0 and c.pos.distance_to(at) < 2.6:
			return c.id
	return -1


func _serve(c: Dictionary, dt: float) -> void:
	if c.out >= 3.0:
		return
	# Men at the wheels with nobody to stop them: the gun's spiked
	var foes := 0
	var friends := 0
	for f in b.fighters:
		if f.alive() and f.pos.distance_squared_to(c.pos) < CREW_NEAR * CREW_NEAR:
			if f.team == c.team: friends += 1
			else: foes += 1
	if foes > 0 and friends == 0:
		c.out += dt
		if c.out >= 3.0:
			b.events.append({what = "spiked", who = b.fighters[0], team = c.team, at = c.pos, id = c.id})
		return
	c.out = maxf(0.0, c.out - dt)
	c.load = maxf(0.0, c.load - dt)
	if c.by_hand or c.shots <= 0:
		return
	var at: Variant = _mark(c)
	if at == null:
		return
	var d: Vector3 = at - c.pos
	c.yaw = rotate_toward(c.yaw, atan2(d.x, d.z), dt * 0.5)
	if c.load <= 0.0 and absf(wrapf(atan2(d.x, d.z) - c.yaw, -PI, PI)) < 0.03:
		var flat := Vector2(d.x, d.z).length()
		shoot(c, c.yaw + b.rng.randfn(0.0, 0.022), atan2(1.1 - 0.95, flat) + b.rng.randfn(0.0, 0.006))


## The thickest crowd it can reach.
func _mark(c: Dictionary) -> Variant:
	var best: Variant = null
	var top := 0.0
	for f in b.fighters:
		if f.team == c.team or not f.alive() or f.perch > 0.0:
			continue
		var d: float = f.pos.distance_to(c.pos)
		if d < 7.0 or d > RAKE.far:
			continue
		var v := 1.0
		for o in b.fighters:
			if o == f or not o.alive():
				continue
			var gap := o.pos.distance_squared_to(f.pos)
			if gap < 12.0:
				v += 1.0 if o.team != c.team else -1.6
		v += 0.01 * (60.0 - d)
		if v > top:
			top = v
			best = f.pos + f.vel * (0.25 + d / 160.0)
	return best


## Round shot goes through people. Close up it's loaded with everything in the smithy.
func shoot(c: Dictionary, yaw: float, tilt: float) -> void:
	c.load = RAKE.load
	c.shots -= 1
	c.yaw = yaw
	var way := Vector3(sin(yaw) * cos(tilt), sin(tilt), cos(yaw) * cos(tilt))
	var from: Vector3 = c.pos + Vector3(0, 0.95, 0) + way * 1.3
	var by: Fighter = b.player if c.by_hand else null
	for f in b.fighters:      # your gunners' work is theirs, not yours
		if f.team == c.team and not f.is_player and (by == null or not by.alive() and f.alive()):
			by = f
	if by == null:
		by = b.player if c.team == 0 else b.fighters[0]
	var first := b.events.size()
	var ends: Array = []
	var close := false
	for f in b.fighters:
		if f.team != c.team and f.alive() and f.pos.distance_to(c.pos) < RAKE.grape and absf(wrapf(atan2(f.pos.x - c.pos.x, f.pos.z - c.pos.z) - yaw, -PI, PI)) < 0.25:
			close = true
	if close:
		for i in 14:
			var w := way.rotated(Vector3.UP, b.rng.randfn(0.0, 0.075)).rotated(Vector3(-cos(yaw), 0, sin(yaw)), b.rng.randfn(0.0, 0.03))
			ends.append(ball(by, from, w, 62.0, 24.0, 0.5))
	else:
		ends.append(_round(by, from, way))
	for i in range(first, b.events.size()):
		if b.events[i].what == "hit":
			b.events[i].cannon = true
	b.events.append({what = "cannon", who = by, at = from, way = way, ends = ends, team = c.team, id = c.id, by_hand = c.by_hand})
	_frighten(c.team, ends[0], 9.0, 0.7)
	_frighten(1 - c.team, from, 8.0, 0.25)


func _round(f: Fighter, from: Vector3, way: Vector3) -> Vector3:
	var left := RAKE.hurt as float
	var end := from + way * RAKE.far
	var hits: Array = []
	for o in b.fighters:
		if o.team == f.team or not o.alive() or o.perch > 0.0:
			continue
		var along := (o.pos - from).dot(way)
		if along < 1.0 or along > RAKE.far:
			continue
		# It skips along the ground past the first graze, so height hardly matters
		var p := from + way * along
		if Vector2(p.x - o.pos.x, p.z - o.pos.z).length() < (0.85 if o.horse else 0.48):
			hits.append([along, o])
	hits.sort_custom(func(x, y): return x[0] < y[0])
	for h in hits:
		var o: Fighter = h[1]
		var at := o.pos + Vector3(0, 1.1, 0)
		if o.horse:
			b._wound(f, o, left * 1.2, 0.9, "horse", at, way * 3.0, true)
		b._wound(f, o, left * (0.5 if o.horse else 1.0), 0.95, "body", at, way * 5.0, true)
		end = at
		left *= 0.72
		if left < 45.0:
			break
	return end
