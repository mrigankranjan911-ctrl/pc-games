class_name ArmModifier
extends SkeletonModifier3D
## Lays the sword arm and the turn of the chest over the walking animation.

var pose: Array = Combat.GUARD
var hips := 0.0            ## turn of the hips towards the direction of travel
var weight := 1.0
var pitch := 0.0
var sword: Node3D
var left := Vector3.ZERO          ## where the left hand goes, in body space
var left_up := Vector3.UP         ## the thumb side of the left hand
var left_front := Vector3.FORWARD ## the knuckles
var left_weight := 0.0
var off_hand: Node3D              ## shield or bow
var is_shield := false
var astride := 0.0                ## turn of the whole body against the horse
var lean := 0.0

var ids := {}


func _bones(sk: Skeleton3D) -> void:
	for n in ["pelvis", "spine_01", "spine_02", "spine_03", "neck_01", "upperarm_r", "lowerarm_r", "hand_r", "upperarm_l", "lowerarm_l", "hand_l"]:
		ids[n] = sk.find_bone(n)


func _process_modification_with_delta(_delta: float) -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	if ids.is_empty():
		_bones(sk)
	if weight > 0.01:
		_apply(sk)
	if left_weight > 0.01:
		_left_arm(sk)
	if sword:
		_hold(sk)
	if off_hand:
		_hold_left(sk)


func _spin(sk: Skeleton3D, bone: String, by: Basis) -> void:
	var g := sk.get_bone_global_pose(ids[bone])
	g.basis = by * g.basis
	sk.set_bone_global_pose(ids[bone], g)


## Body space has x to the right. The skeleton faces +Z, so its x points left.
static func flip(v: Vector3) -> Vector3:
	return Vector3(-v.x, v.y, v.z)


func _apply(sk: Skeleton3D) -> void:
	# Hips follow the feet, the chest stays on the target.
	var turn: float = -pose[3] * weight
	_spin(sk, "pelvis", Basis(Vector3.UP, hips))
	var each := (turn - hips) / 3.0
	for b in ["spine_01", "spine_02", "spine_03"]:
		_spin(sk, b, Basis(Vector3.RIGHT, (lean - pitch * 0.35) / 3.0) * Basis(Vector3.UP, each))
	_spin(sk, "neck_01", Basis(Vector3.UP, -turn * 0.85))

	_limb(sk, "_r", flip(pose[0]), flip(pose[1]).normalized(), flip(pose[2]), weight, -1.0)


func _left_arm(sk: Skeleton3D) -> void:
	_limb(sk, "_l", flip(left), flip(left_up).normalized(), flip(left_front), left_weight, 1.0)


## Two-bone reach. blade: thumb side of the fist. edge: where the knuckles point. out: +1 left arm, -1 right arm.
func _limb(sk: Skeleton3D, s: String, to: Vector3, blade: Vector3, edge: Vector3, w: float, out: float) -> void:
	var up: Transform3D = sk.get_bone_global_pose(ids["upperarm" + s])
	var fore: Transform3D = sk.get_bone_global_pose(ids["lowerarm" + s])
	var hand: Transform3D = sk.get_bone_global_pose(ids["hand" + s])
	var l1 := up.origin.distance_to(fore.origin)
	var l2 := fore.origin.distance_to(hand.origin)
	edge = (edge - blade * edge.dot(blade)).normalized()
	var target: Vector3 = hand.origin.lerp(to, w)
	var reach := target - up.origin
	var d := clampf(reach.length(), absf(l1 - l2) + 0.02, l1 + l2 - 0.005)
	var along := reach.normalized()
	target = up.origin + along * d
	# Elbow: down and out, lifting outwards when the hand is high.
	var high := clampf((target.y - up.origin.y) * 3.0, 0.0, 1.0)
	var pole := Vector3(0.55 * out, -1.0, -0.35).lerp(Vector3(out, 0.0, 0.25), high)
	pole = (pole - along * pole.dot(along)).normalized()
	var a := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
	var elbow := up.origin + along * a + pole * sqrt(maxf(0.0, l1 * l1 - a * a))
	up.basis = _aim(up.basis, elbow - up.origin)
	sk.set_bone_global_pose(ids["upperarm" + s], up)
	fore = sk.get_bone_global_pose(ids["lowerarm" + s])
	fore.basis = _aim(fore.basis, target - fore.origin)
	sk.set_bone_global_pose(ids["lowerarm" + s], fore)
	# The fist: thumb side along the blade, knuckles between the forearm line and the edge.
	hand = sk.get_bone_global_pose(ids["hand" + s])
	var knuckles := (target - elbow).normalized() * 0.75 + edge * 0.45
	knuckles = (knuckles - blade * knuckles.dot(blade)).normalized()
	var fist := Basis(knuckles.cross(blade), knuckles, blade)
	hand.basis = Basis(hand.basis.get_rotation_quaternion().slerp(fist.get_rotation_quaternion(), w))
	sk.set_bone_global_pose(ids["hand" + s], hand)


## A shield rides on the outside of the forearm; a bow sits in the fist.
func _hold_left(sk: Skeleton3D) -> void:
	var hand: Transform3D = sk.get_bone_global_pose(ids["hand_l"])
	var b := hand.basis.orthonormalized()
	if is_shield:
		var fore: Transform3D = sk.get_bone_global_pose(ids["lowerarm_l"])
		var out := flip(left_front).normalized() if left_weight > 0.5 else -b.x
		var up := (fore.basis.y.normalized() * 0.2 + Vector3.UP)
		up = (up - out * up.dot(out)).normalized()
		off_hand.transform = Transform3D(Basis(up.cross(out), up, out), hand.origin.lerp(fore.origin, 0.25) + out * 0.165)
	else:
		off_hand.transform = Transform3D(Basis(b.y.cross(b.z) * -1.0, b.z, b.y).orthonormalized(), hand.origin + b.y * 0.085)


func _aim(from: Basis, dir: Vector3) -> Basis:
	return Basis(Quaternion(from.y.normalized(), dir.normalized())) * from


func _hold(sk: Skeleton3D) -> void:
	var hand: Transform3D = sk.get_bone_global_pose(ids["hand_r"])
	var b := hand.basis.orthonormalized()
	# Sword model: blade +Y, cutting edge +Z.
	sword.transform = Transform3D(Basis(b.y.cross(b.z) * -1.0, b.z, b.y).orthonormalized(), hand.origin + b.y * 0.085 + b.x * 0.03)
