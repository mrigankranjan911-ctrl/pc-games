class_name Fighter
extends RefCounted
## One man in the fight: rules only, no pictures. FighterView draws him.

enum State { READY, DRAW, SWING, RECOVER, BLOCK, REBOUND, STAGGER, DEAD }

const SPEED_FORWARD := 4.0
const SPEED_SIDE := 2.8
const SPEED_BACK := 2.3

var id := 0
var team := 0
var kind := 0                ## 0 footman, 1 soldier, 2 swordsman, 3 woman in light armour
var is_player := false
var hp := 100.0
var max_hp := 100.0
var armour := 0.0            ## body
var helmet := 0.0            ## head
var weapon: Dictionary = Gear.WEAPONS.talwar
var other := {}              ## the second weapon, on the belt or the back
var shield := {}
var shield_hp := 0.0
var arrows := 0
var quiver := 0               ## how many it holds
var loaded := true           ## the gun
var loading := 0.0           ## seconds of ramming done so far
var weight := 0.0            ## slows him down
var draw := 1.0              ## below 1, the bow's drawn quicker
var horse: Horse
var sex := "m"
var kit := {}                ## the ids of all this, for the picture
var might := 1.0             ## how hard he hits
var skill := 0.5             ## 0 raw recruit, 1 master

var pos := Vector3.ZERO
var vel := Vector3.ZERO
var yaw := 0.0
var pitch := 0.0

var state := State.READY
var t := 0.0                 ## time spent in this state
var dir := Combat.Dir.RIGHT  ## attack direction
var guard := Combat.Dir.LEFT ## block direction, seen by this fighter
var let_go := false
var tell := 0.0              ## the give-away moment between deciding to strike and striking
var tell_full := 0.0
var fresh := true      ## this guard went up on a click, so it can parry
var guard_rest := 0.0
var parried := false         ## thrown back by a perfect parry, so it takes longer to recover
var name := ""
var troop := -1              ## which soldier of the warband this is, for the count afterwards
var look := {}               ## turban colour, woman and so on, for the picture
var struck := false          ## this swing has already met something
var perch := 0.0             ## standing this high up, on a wall
var stop_time := 0.0         ## brief freeze when steel meets something
var kills := 0
var blocks_made := 0
var parries := 0
var hits_landed := 0


var was_pos := Vector3.INF   ## one step ago, so that pictures between steps can be drawn
var was_yaw := 0.0
var was_seat := 0.0


func remember() -> void:
	was_pos = pos
	was_yaw = yaw
	was_seat = horse.yaw if horse else 0.0


## Where he is between two steps. part = 1 is now.
func pos_at(part: float) -> Vector3:
	return pos if was_pos.distance_squared_to(pos) > 1.0 else was_pos.lerp(pos, part)


func yaw_at(part: float) -> float:
	return yaw if was_pos == Vector3.INF else lerp_angle(was_yaw, yaw, part)


func forward() -> Vector3:
	return Vector3(sin(yaw), 0, cos(yaw))


func right() -> Vector3:
	return Vector3(-cos(yaw), 0, sin(yaw))


func alive() -> bool:
	return state != State.DEAD


func enter(s: int) -> void:
	state = s
	t = 0.0


func attack(d: int) -> bool:
	if state != State.READY and state != State.BLOCK and not (state == State.RECOVER and t > Combat.RECOVER * 0.5):
		return false
	if weapon.has("gun") and not (loaded and arrows > 0):
		return false
	dir = d
	let_go = false
	struck = false
	enter(State.DRAW)
	return true


func release(warning := 0.0) -> void:
	if not let_go:
		let_go = true
		tell = warning
		tell_full = warning


## Seconds until this man's blow lands, or a large number if none is on its way.
func lands_in() -> float:
	if Gear.shoots(weapon):
		return 99.0
	if state == State.DRAW and let_go:
		return maxf(maxf(tell, windup() - t), 0.0) + Combat.RELEASE * weapon.slow * Combat.CONTACT
	if state == State.SWING and not struck:
		return Combat.RELEASE * weapon.slow * Combat.CONTACT - t
	return 99.0


## `held`: a shield that comes back up because the button is still down. It stops blows, but only a fresh click can parry.
func block(d: int, held := false) -> bool:
	if state == State.BLOCK:
		guard = d
		return true
	if guard_rest > 0.0 and not held:
		return false
	if held and state == State.DRAW:
		return false
	fresh = not held
	# Raising a block also cancels a drawn blow, which is how you feint.
	if state == State.READY or state == State.DRAW or (state == State.RECOVER and t > Combat.RECOVER * 0.4):
		guard = d
		enter(State.BLOCK)
		return true
	return false


func lower() -> void:
	if state == State.BLOCK:
		guard_rest = Combat.GUARD_REST
		enter(State.READY)


func swing_part() -> float:
	return t / (Combat.RELEASE * weapon.slow)


func windup() -> float:
	if weapon.has("gun"):
		return Combat.GUN_LEVEL * (0.7 if weapon.has("hand") else 1.0)
	return Combat.BOW_DRAW * weapon.slow * draw if weapon.has("bow") else Combat.WINDUP * weapon.slow


## How far off he can hit a man, body to body.
func reach() -> float:
	return weapon.reach + 0.88 + (0.35 if horse else 0.0)


func seat() -> float:
	return Combat.SEAT if horse else 0.0


## Takes up the other weapon.
func swap() -> bool:
	if other.is_empty() or state not in [State.READY, State.BLOCK, State.RECOVER]:
		return false
	var w := weapon
	weapon = other
	other = w
	enter(State.RECOVER)
	return true


func has_shield() -> bool:
	return not shield.is_empty() and not Gear.shoots(weapon)


func equip(o: Dictionary) -> void:
	kit = o
	weapon = Gear.find("weapon", o.get("weapon", "talwar"))
	other = Gear.find("side", o.get("side", ""))
	shield = Gear.find("shield", o.get("shield", ""))
	shield_hp = shield.get("hp", 0)
	var coat: Dictionary = Gear.find("coat", o.get("coat", "kurta"))
	armour = coat.armour
	helmet = minf(Gear.find("hat", o.get("hat", "plain")).armour, 0.68)
	weight = coat.weight + shield.get("weight", 0.0)
	draw = 1.0
	for slot in ["hands", "boots", "jewel"]:
		if o.get(slot, "") != "":
			var d := Gear.find(slot, o[slot])
			armour += d.get("armour", 0.0)
			weight += d.get("weight", 0.0) - d.get("pace", 0.0)
			draw -= d.get("draw", 0.0)
	armour = minf(armour, 0.68)
	weight = maxf(weight, -0.06)
	arrows = int(maxf(maxf(weapon.get("arrows", 0), other.get("arrows", 0)), maxf(weapon.get("shots", 0), other.get("shots", 0))))
	loaded = true
	loading = 0.0
	quiver = arrows
	if o.get("horse", "") != "":
		horse = Horse.new(Gear.find("horse", o.horse), yaw)


## x = to the right, y = forward, each -1 to 1.
func walk(wish: Vector2, dt: float) -> void:
	if wish.length() > 1.0:
		wish = wish.normalized()
	var top := 1.0
	match state:
		State.DRAW: top = 0.85 if not weapon.has("gun") else 0.35
		State.SWING: top = 0.9
		State.BLOCK: top = 0.62
		State.STAGGER, State.REBOUND: top = 0.35
		State.DEAD: top = 0.0
	if horse:
		horse.ride(wish if alive() else Vector2.ZERO, dt)
		vel = horse.forward() * horse.v
		pos += vel * dt
		return
	if has_shield() and state == State.BLOCK:
		top = 0.72
	top *= 1.0 - weight
	var want := right() * wish.x * SPEED_SIDE + forward() * wish.y * (SPEED_FORWARD if wish.y > 0.0 else SPEED_BACK)
	vel = vel.move_toward(want * top, dt * (16.0 if alive() else 9.0))
	pos += vel * dt


func turn_to(wanted: float, dt: float) -> void:
	var rate := 14.0 if is_player else 5.5
	if state == State.SWING:
		rate = 4.0 if is_player else 2.5
	elif state == State.STAGGER:
		rate *= 0.4
	if not horse:
		yaw = rotate_toward(yaw, wanted, rate * dt)
		return
	# In the saddle he turns at the waist, and always round by the horse's head, never through its tail.
	# The bow's in his left hand, so he can shoot back over his left hip but not over his right.
	var far_left := 2.6 if Gear.shoots(weapon) else 2.1
	var far_right := -1.75 if Gear.shoots(weapon) else -2.2
	var want := wrapf(wanted - horse.yaw, -PI, PI)
	if want < far_right and want + TAU - far_left < far_right - want:
		want = far_left
	var now := clampf(wrapf(yaw - horse.yaw, -PI, PI), far_right, far_left)
	yaw = wrapf(horse.yaw + move_toward(now, clampf(want, far_right, far_left), rate * dt), -PI, PI)


func tick(dt: float) -> void:
	if stop_time > 0.0:
		stop_time -= dt
		return
	t += dt
	guard_rest -= dt
	tell -= dt
	if not loaded:
		_ram(dt)
	match state:
		State.DRAW:
			if let_go and tell <= 0.0 and t >= windup() and not Gear.shoots(weapon):
				enter(State.SWING)
		State.SWING:
			if t >= Combat.RELEASE * weapon.slow:
				enter(State.RECOVER)
		State.RECOVER:
			if t >= Combat.RECOVER:
				enter(State.READY)
		State.REBOUND:
			if t >= (Combat.REBOUND_PARRY if parried else Combat.REBOUND):
				enter(State.READY)
		State.STAGGER:
			if t >= Combat.STAGGER:
				enter(State.READY)


## Powder, ball, rod, match. Standing still is quickest, and only a short gun can be loaded in the saddle.
func _ram(dt: float) -> void:
	if not weapon.has("gun") or arrows <= 0 or state not in [State.READY, State.RECOVER]:
		return
	if horse and not weapon.has("saddle"):
		return
	loading += dt * (1.0 if vel.length() < 0.6 else 0.4) * (0.75 if horse else 1.0) * lerpf(0.82, 1.18, skill) / draw
	if loading >= weapon.load:
		loading = 0.0
		loaded = true


func swing_pose_at(part: float) -> Array:
	return Combat.pitched(Combat.swing_pose(dir, part), pitch)


## Where the blade is at a point in the swing: [guard, tip] in the world.
func blade_at(part: float) -> Array:
	var p := swing_pose_at(part)
	var hand := to_world(p[0])
	var along: Vector3 = p[1].normalized()
	return [hand, hand + (right() * along.x + Vector3.UP * along.y + forward() * along.z) * weapon.reach]


func to_world(v: Vector3) -> Vector3:
	return pos + right() * v.x + Vector3.UP * (v.y + seat()) + forward() * v.z


func angle_to(other: Vector3) -> float:
	var d := other - pos
	return wrapf(atan2(d.x, d.z) - yaw, -PI, PI)
