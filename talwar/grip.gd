class_name Grip
## Closes a hand round a handle. Every finger bends joint by joint until it touches, so a thin rein and a thick shaft both look held.
## In the hand's own space y runs to the knuckles, z to the thumb, and the palm faces -x (right) or +x (left).

const FINGERS := ["index", "middle", "ring", "pinky"]
const FLESH := 0.0105        ## half the thickness of a finger
const PALM := 0.027          ## from the wrist line to the skin of the palm
const ACROSS := 0.089        ## how far up the palm the handle lies
static var known := {}


static func centre(side: String, r: float) -> Vector3:
	return Vector3((PALM + r) * (-1.0 if side == "_r" else 1.0), ACROSS, 0.0)


## r: the handle's radius in metres. Below 0 the hand is empty and hangs loosely.
static func close(sk: Skeleton3D, side: String, r: float) -> void:
	var key := "%s%.3f" % [side, r]
	if not known.has(key):
		known[key] = _work_out(sk, side, r)
	for b: int in known[key]:
		sk.set_bone_pose_rotation(b, known[key][b])


static func _work_out(sk: Skeleton3D, side: String, r: float) -> Dictionary:
	var out := {}
	var hand := sk.find_bone("hand" + side)
	var to_hand := sk.get_bone_global_rest(hand).orthonormalized().affine_inverse()
	var sg := -1.0 if side == "_r" else 1.0
	var c := centre(side, maxf(r, 0.0))
	for f: String in FINGERS + ["thumb"]:
		var ids := []
		var rest := []
		for j in ["_01", "_02", "_03", "_04_leaf"]:
			ids.append(sk.find_bone(f + j + side))
			rest.append(to_hand * sk.get_bone_global_rest(ids[-1]))
		var turns := []
		if f == "thumb":
			turns = _thumb(rest, c, r, sg)
		else:
			var slack: float = {index = 0.0, middle = 0.08, ring = 0.16, pinky = 0.24}[f]
			var bent := 0.0
			var at: Vector3 = rest[0].origin
			for j in 3:
				var bone: Vector3 = rest[j + 1].origin - rest[j].origin
				var most: float = [1.45, 1.85, 1.2][j]
				var add := 0.0
				if r < 0.0:
					add = [0.30, 0.42, 0.25][j] + slack
				else:
					while add < most:
						add += 0.03
						var tip := at + Basis(Vector3.BACK, -sg * (bent + add)) * bone
						if _gap(at, tip, c) < r + FLESH:
							add -= 0.03
							break
				bent += add
				turns.append(Basis(Vector3.BACK, -sg * bent))
				at += turns[-1] * bone
		var above := Basis.IDENTITY      # the hand itself, in its own space
		for j in 3:
			var now: Basis = turns[j] * rest[j].basis.orthonormalized()
			out[ids[j]] = (above.inverse() * now).get_rotation_quaternion()
			above = now
	return out


## Nearest the handle's middle comes to a finger bone, seen along the handle.
static func _gap(a: Vector3, b: Vector3, c: Vector3) -> float:
	var p := Vector2(a.x, a.y)
	var d := Vector2(b.x, b.y) - p
	var q := Vector2(c.x, c.y)
	return q.distance_to(p + d * clampf((q - p).dot(d) / d.length_squared(), 0.0, 1.0))


## The thumb goes round the other way and lies across the first finger.
static func _thumb(rest: Array, c: Vector3, r: float, sg: float) -> Array:
	var p := []
	for t: Transform3D in rest:
		p.append(t.origin)
	var long := [p[0].distance_to(p[1]), p[1].distance_to(p[2]), p[2].distance_to(p[3])]
	var goal: Vector3 = Vector3(c.x + sg * (r + 0.012), c.y + 0.020, 0.030) if r >= 0.0 else Vector3(sg * 0.050, 0.108, 0.040)
	var q := p.duplicate()
	q[1] = p[0] + (Vector3(sg * 0.55, 0.45, 0.45)).normalized() * long[0]
	q[2] = q[1] + (Vector3(sg * 0.75, 0.75, 0.1)).normalized() * long[1]
	for i in 12:
		q[3] = goal
		q[2] = q[3] + (q[2] - q[3]).normalized() * long[2]
		q[1] = q[2] + (q[1] - q[2]).normalized() * long[1]
		q[0] = p[0]
		q[1] = q[0] + (q[1] - q[0]).normalized() * long[0]
		q[2] = q[1] + (q[2] - q[1]).normalized() * long[1]
		q[3] = q[2] + (goal - q[2]).normalized() * long[2]
	var turns := []
	for j in 3:
		turns.append(Basis(Quaternion((p[j + 1] - p[j]).normalized(), (q[j + 1] - q[j]).normalized())))
	return turns
