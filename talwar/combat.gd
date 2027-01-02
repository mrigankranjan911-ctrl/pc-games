class_name Combat
## The rules of a sword fight. No nodes in here, so all of it can be tested.
## Body space: x = the fighter's right, y = up, z = forward. Metres and seconds.

enum Dir { LEFT, RIGHT, UP, THRUST }
const DIR_NAMES := ["left", "right", "overhead", "thrust"]

const BLADE := 0.87
const WINDUP := 0.46        ## shortest time to draw the blade back
const RELEASE := 0.42       ## the swing itself
const LIVE_FROM := 0.18     ## part of the swing in which the blade can hurt
const LIVE_TO := 0.88
const RECOVER := 0.36
const REBOUND := 0.62       ## attacker thrown back by a good block
const STAGGER := 0.42
const BLOCK_RAISE := 0.03   ## a block works only once the blade is up
const PARRY_TIME := 0.20    ## blocked this soon after raising: a perfect parry
const GUARD_TIME := 0.50    ## blocked this soon: stopped. Later than this the guard is stale and only softens the blow
const GUARD_REST := 0.28    ## pause before the next raise counts, so mashing the button fails
const STALE_CUT := 0.55     ## share of the damage that gets through a stale guard
const REBOUND_PARRY := 1.0
const CONTACT := 0.42       ## part of the swing in which the blow usually lands
enum Guard { OPEN, STALE, BLOCKED, PARRIED }
const BLOCK_ARC := 1.25     ## radians either side of straight ahead
const BODY_RADIUS := 0.27
const HEAD_RADIUS := 0.17
const SEAT := 0.66          ## how much higher a rider sits
const ARROW_SPEED := 46.0
const BOW_DRAW := 0.85      ## seconds to a full draw
const GUN_LEVEL := 0.55     ## seconds to get the gun to the shoulder
const FUSE := 0.10          ## between the trigger and the bang, with a match

## Each pose: hand, blade direction, cutting edge direction, turn of the chest (positive = to the right).
const GUARD := [Vector3(0.27, 1.08, 0.33), Vector3(-0.12, 0.72, 0.68), Vector3(0, -0.6, 0.8), 0.15]
const DRAW := [
	[Vector3(-0.24, 1.40, 0.27), Vector3(-0.75, 0.45, -0.48), Vector3(0.5, 0.1, 0.85), -0.75],
	[Vector3(0.52, 1.40, -0.10), Vector3(0.45, 0.55, -0.70), Vector3(0.7, 0, 0.7), 0.75],
	[Vector3(0.24, 1.84, 0.06), Vector3(0.10, 0.45, -0.89), Vector3(0, 0.9, 0.45), 0.25],
	[Vector3(0.36, 1.26, -0.16), Vector3(-0.10, 0.06, 0.99), Vector3(0, -1, 0), 0.70],
]
const STRIKE := [
	[Vector3(0.22, 1.27, 0.56), Vector3(0.0, 0.02, 1), Vector3(1, 0, 0), -0.05],
	[Vector3(0.12, 1.27, 0.56), Vector3(0.0, 0.02, 1), Vector3(-1, 0, 0), 0.05],
	[Vector3(0.12, 1.52, 0.52), Vector3(0, 0.12, 1), Vector3(0, -1, 0.1), -0.10],
	[Vector3(0.14, 1.36, 0.36), Vector3(-0.02, 0.02, 1), Vector3(0, -1, 0), 0.10],
]
const FOLLOW := [
	[Vector3(0.58, 1.12, 0.22), Vector3(0.93, -0.15, 0.30), Vector3(0.3, 0, -0.95), 0.55],
	[Vector3(-0.28, 1.10, 0.34), Vector3(-0.93, -0.15, 0.30), Vector3(-0.3, 0, -0.95), -0.65],
	[Vector3(-0.02, 0.92, 0.42), Vector3(-0.12, -0.55, 0.82), Vector3(0, -0.8, -0.6), -0.35],
	[Vector3(0.04, 1.38, 0.68), Vector3(-0.02, 0.0, 1), Vector3(0, -1, 0), -0.55],
]
## Drawing a bow: the right hand on the string, by the ear at full draw. The left hand holds the bow out.
const BOW_READY := [Vector3(0.20, 1.02, 0.30), Vector3(0, 1, 0), Vector3(0, 0, 1), 0.35]
const BOW_NOCK := [Vector3(-0.02, 1.44, 0.42), Vector3(0, 1, 0), Vector3(0, 0, 1), 0.75]
const BOW_FULL := [Vector3(0.13, 1.53, -0.02), Vector3(0, 1, 0), Vector3(0, 0, 1), 1.10]
const BOW_HAND := Vector3(-0.06, 1.47, 0.64)
## A gun: carried across the body, levelled with the cheek on the stock, and stood on its butt to ram.
const GUN_CARRY := [Vector3(0.17, 1.02, 0.24), Vector3(-0.50, 0.66, 0.56), Vector3(0.1, -0.66, 0.7), 0.45]
const GUN_AIM := [Vector3(0.12, 1.47, 0.24), Vector3(0, 0.0, 1), Vector3(0, -1, 0), 0.80]
const GUN_KICK := [Vector3(0.15, 1.50, 0.15), Vector3(0, 0.16, 1), Vector3(0, -1, 0.16), 0.90]
const GUN_RAM := [Vector3(0.10, 0.84, 0.36), Vector3(-0.10, 0.97, 0.16), Vector3(0.1, -0.16, 0.97), 0.25]
const PISTOL_CARRY := [Vector3(0.28, 1.14, 0.30), Vector3(-0.10, 0.80, 0.55), Vector3(0, -0.55, 0.8), 0.15]
const PISTOL_AIM := [Vector3(0.17, 1.49, 0.58), Vector3(0, 0, 1), Vector3(0, -1, 0), -0.35]
const PISTOL_KICK := [Vector3(0.18, 1.58, 0.50), Vector3(0, 0.5, 0.86), Vector3(0, -0.86, 0.5), -0.30]
## Which side the defender guards, seen by the defender.
const PARRY := [
	[Vector3(-0.27, 1.06, 0.36), Vector3(-0.12, 0.98, 0.15), Vector3(-0.8, 0, 0.6), -0.35],
	[Vector3(0.44, 1.06, 0.34), Vector3(0.12, 0.98, 0.15), Vector3(0.8, 0, 0.6), 0.30],
	[Vector3(0.34, 1.68, 0.34), Vector3(-0.98, 0.12, 0.12), Vector3(0, 0.9, 0.4), 0.05],
	[Vector3(0.30, 1.22, 0.38), Vector3(-0.80, -0.58, 0.15), Vector3(-0.3, -0.2, 0.9), 0.15],
]


## The block that stops an attack: a cut from the attacker's right arrives on the defender's left.
static func block_for(attack: int) -> int:
	match attack:
		Dir.LEFT: return Dir.RIGHT
		Dir.RIGHT: return Dir.LEFT
	return attack


static func direction_from_mouse(move: Vector2, previous: int) -> int:
	if move.length() < 4.0:
		return previous
	if absf(move.x) > absf(move.y):
		return Dir.RIGHT if move.x > 0.0 else Dir.LEFT
	return Dir.UP if move.y < 0.0 else Dir.THRUST


static func mix(a: Array, b: Array, t: float) -> Array:
	return [a[0].lerp(b[0], t), turn(a[1], b[1], t), turn(a[2], b[2], t), lerpf(a[3], b[3], t)]


static func turn(a: Vector3, b: Vector3, t: float) -> Vector3:
	a = a.normalized()
	b = b.normalized()
	if a.dot(b) < -0.98:
		b = (b + Vector3(0.05, 0.2, 0.05)).normalized()
	return a.slerp(b, t) if a.dot(b) < 0.9999 else b


## The swing: slow start, fast through the target, ending wide.
static func swing_pose(dir: int, t: float) -> Array:
	t = clampf(t, 0.0, 1.0)
	var k := t * t * (3.0 - 2.0 * t)
	if k < 0.5:
		return mix(DRAW[dir], STRIKE[dir], k * 2.0)
	return mix(STRIKE[dir], FOLLOW[dir], k * 2.0 - 1.0)


## Raises or lowers a pose with the look angle, pivoting at the shoulders.
static func pitched(pose: Array, pitch: float) -> Array:
	var pivot := Vector3(0, 1.42, 0)
	var turned := Basis(Vector3.RIGHT, -pitch)
	return [pivot + turned * (pose[0] - pivot), turned * pose[1], turned * pose[2], pose[3]]


## Early and late contact is weaker. Moving into the blow makes it stronger, backing away softens it.
static func damage(base: float, t: float, closing_speed: float, head: bool, armour: float) -> float:
	var arc := 1.0
	if t < 0.35:
		arc = 0.55
	elif t > 0.75:
		arc = 0.75
	var speed := clampf(1.0 + closing_speed * 0.09, 0.6, 1.9)
	return base * arc * speed * (1.7 if head else 1.0) * (1.0 - armour)


## Blocking is all timing: any side will do, if the guard has only just gone up.
static func guard_result(raised_for: float, angle_to_attacker: float) -> int:
	if raised_for < BLOCK_RAISE or absf(angle_to_attacker) > BLOCK_ARC:
		return Guard.OPEN
	if raised_for <= PARRY_TIME:
		return Guard.PARRIED
	return Guard.BLOCKED if raised_for <= GUARD_TIME else Guard.STALE


## Shortest distance between segments p1-q1 and p2-q2.
static func segment_distance(p1: Vector3, q1: Vector3, p2: Vector3, q2: Vector3) -> float:
	var c := Geometry3D.get_closest_points_between_segments(p1, q1, p2, q2)
	return c[0].distance_to(c[1])
