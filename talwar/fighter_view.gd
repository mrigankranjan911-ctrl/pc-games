class_name FighterView
extends Node3D
## Draws one fighter: walking clips on the legs, ArmModifier on the sword arm.

static var COLOURS := [Color(0.85, 0.42, 0.06), Color(0.10, 0.30, 0.22)]

## Radius of each handle, in metres
const GRIPS := {talwar = 0.0155, khanda = 0.0155, shamshir = 0.0155, spear = 0.013, axe = 0.014, mace = 0.013, bow = 0.013, katar = 0.012, pata = 0.012, lathi = 0.013, knife = 0.013, pesh = 0.013, khanjar = 0.013, zaghnal = 0.0125, bhuj = 0.013, shashpar = 0.0125,
	greataxe = 0.0145, ballam = 0.014, sang = 0.0125, bhala = 0.0125, trishul = 0.0135, rapier = 0.0125, bamboobow = 0.014, steelbow = 0.013, ankus = 0.013,
	toradar = 0.016, longgun = 0.016, musket = 0.0175, carbine = 0.0165, sherbacha = 0.0165, pistol = 0.015, pike = 0.0165}
## Where the left hand takes hold of a long one, measured along it from the right
const SECOND := {hengdang = -0.16, greataxe = 0.30, pike = -0.55, toradar = 0.40, longgun = 0.42, musket = 0.40, carbine = 0.34, sherbacha = 0.28}

var f: Fighter
var player: AnimationPlayer
var arm := ArmModifier.new()
var clip := ""
var step_clock := 0.0
var step_due := false
var shown: Array = Combat.GUARD
var dead_for := -1.0
var cheer := false
var lift := 0.0              ## height of the ground here
var skeleton: Skeleton3D
var cloth: ShaderMaterial
var mount: HorseView
var arms := {}               ## models by name
var worn := {}               ## where a thing hangs when it isn't in use
var held := ""
var both := false            ## a shaft or a long handle, for two hands if the left one's free
var arrow: Node3D
var skinned: MeshInstance3D
var fall_from := 0.0
var between := 0.0           ## how far this picture is behind the last step, in steps
var going := Vector2.ZERO    ## smoothed speed, so the legs don't twitch
var gait := 0                ## 0 walk, 1 jog, 2 sprint
var heading := 0             ## 0 ahead, 1 back, 2 sideways
var turned := 0.0            ## smoothed turning on the spot
var last_yaw := 0.0
var shield_model: Node3D


func setup(fighter: Fighter) -> void:
	f = fighter
	var kit := f.kit
	var side: String = f.look.get("turban", "")
	if side == "" or f.team == 1 or f.troop >= 0:
		side = COLOURS[f.team].to_html(false)
	var roll: float = f.look.get("roll", fmod(f.id * 0.618, 1.0))
	var o := kit.duplicate()
	if not o.has("coat"):
		o.coat = "kurta"
	if not o.has("head"):
		o.head = People.kin(People.WOMEN[f.id % People.WOMEN.size()], f.id / 4) if f.sex == "f" else People.kin(People.RANKS[f.id % People.RANKS.size()], f.id / 9)
	if f.sex == "f" and o.head[0] != "f":
		o.head = People.kin(People.WOMEN[f.id % People.WOMEN.size()], f.id / 4)
	var look := Gear.look_of(o, f.sex, side, roll)
	if Gear.base(o.coat) in ["padded", "mail", "plate"] and not o.has("dye"):      # soldiers of a house wear its colour
		look.dye = COLOURS[f.team].lerp(Color(look.dye), 0.45).to_html(false)
		look.dye2 = side
	var made := People.make(look)
	add_child(made.node)
	skeleton = made.skeleton
	cloth = made.material
	player = AnimationPlayer.new()
	made.node.add_child(player)
	player.root_node = NodePath("..")
	player.add_animation_library("", Clips.fighting(str(made.node.get_path_to(skeleton))))
	player.playback_default_blend_time = 0.18
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL      # sync() moves it, so far men can move less often
	skeleton.add_child(arm)
	if kit.get("shield", "") != "":
		shield_model = _thing("shield_" + f.shield.model, People.cloth(Color.WHITE, Color(side), Color(side)))
	for w in [f.weapon, f.other]:
		if not w.is_empty() and not arms.has(w.model):
			arms[w.model] = _thing("arm_" + w.model, cloth)
			if w.get("wear", 0.0) != 0.0:
				for mi: MeshInstance3D in arms[w.model].find_children("*", "MeshInstance3D", true, false):
					mi.set_instance_shader_parameter("wear", w.wear)
	if f.arrows > 0 and (f.weapon.has("bow") or f.other.has("bow")):
		var q := _thing("arm_quiver", cloth)
		_hang(q, "spine_02", Vector3(-0.12, 0.10, -0.17), Vector3(0.1, 0, -0.45))
		arrow = _thing("arm_arrow", cloth)
		arrow.visible = false
	if f.horse:
		mount = HorseView.new()
		mount.setup(f.horse, side)
	_take()
	_play("ride" if f.horse else "idle", 1.0)
	player.seek(randf() * 2.0)
	var s := 0.96 + fmod(f.id * 0.37, 0.09)
	made.node.scale = Vector3(s, s, s)
	sync(0.0, 1.0)


func _thing(path: String, m: Material) -> Node3D:
	var n := People.scene(path)
	People.paint(n, m)
	skeleton.add_child(n)
	return n


## Fixes a thing to a bone, placed in body space at rest.
func _hang(n: Node3D, bone: String, at: Vector3, turn: Vector3) -> void:
	var on := BoneAttachment3D.new()
	on.bone_name = bone
	skeleton.add_child(on)
	n.reparent(on, false)
	var rest := skeleton.get_bone_global_rest(skeleton.find_bone(bone))
	n.transform = rest.affine_inverse() * Transform3D(Basis.from_euler(turn), rest.origin + at)


## Puts the weapon in use in his hand and the other on his belt or back.
func _take() -> void:
	held = f.weapon.model
	both = f.weapon.has("pole") or f.weapon.has("two") or f.weapon.has("gun") and not f.weapon.has("hand")
	arm.punch = f.weapon.has("punch")
	arm.sleeve = held == "pata"
	for m: String in arms:
		var n: Node3D = arms[m]
		if m == held:
			var was := n.get_parent()
			n.reparent(skeleton, false)
			if was != skeleton:
				was.queue_free()
		elif _long(m):
			_hang(n, "spine_02", Vector3(0.05, 0.0 if m.ends_with("bow") else -0.35, -0.16), Vector3(0, PI / 2.0 if m.ends_with("bow") else 0.0, 0.5))
		else:
			_hang(n, "pelvis", Vector3(0.20, 0.06, 0.06), Vector3(-2.2, 0, 0.12))
	var bow: bool = f.weapon.has("bow")
	arm.sword = null if bow else arms[held]
	arm.is_shield = not bow and shield_model != null
	arm.off_hand = arms[held] if bow else shield_model
	_close_hands()


## Too long for a belt: it goes on the back.
func _long(m: String) -> bool:
	for w in [f.weapon, f.other]:
		if not w.is_empty() and w.model == m:
			return w.has("bow") or w.has("pole") or w.has("two") or w.has("gun") and not w.has("hand")
	return false


func _close_hands() -> void:
	var thick: float = GRIPS.get(held, 0.015)
	arm.grip_r = 0.004 if arm.sword == null else thick
	arm.grip_l = thick if arm.sword == null or both and shield_model == null else 0.011
	Grip.close(skeleton, "_r", arm.grip_r)
	Grip.close(skeleton, "_l", arm.grip_l if arm.off_hand or mount or both else -1.0)
	if arm.sword == null and arm.string.is_empty():
		for i in 2:
			var s := MeshInstance3D.new()
			var c := CylinderMesh.new()
			c.top_radius = 1.0
			c.bottom_radius = 1.0
			c.height = 1.0
			c.radial_segments = 4
			c.rings = 0
			s.mesh = c
			s.material_override = StandardMaterial3D.new()
			s.material_override.albedo_color = Color("cdbb94")
			s.visibility_range_end = 25.0
			skeleton.add_child(s)
			arm.string.append(s)
	for s in arm.string:
		s.visible = arm.sword == null


func drop_shield() -> void:
	if shield_model:
		shield_model.queue_free()
		shield_model = null
		arm.off_hand = null
		arm.is_shield = false
		_close_hands()


## Falls out of the saddle.
func unhorse() -> HorseView:
	var m := mount
	mount = null
	_close_hands()
	fall_from = Combat.SEAT
	clip = ""
	return m


## Up into a saddle.
func remount(m: HorseView) -> void:
	mount = m
	m.rotation.z = 0.0
	_close_hands()
	fall_from = -Combat.SEAT
	clip = ""


func raise_shield() -> void:
	if shield_model == null and not f.shield.is_empty():
		var dye: Color = Color(f.look.get("turban", "")) if f.look.get("turban", "") != "" else COLOURS[f.team]
		shield_model = _thing("shield_" + f.shield.model, People.cloth(Color.WHITE, dye, dye))
		_take()


func _play(c: String, speed: float, blend := 0.18) -> void:
	if clip != c:
		clip = c
		var gaits := ["walk", "jog", "sprint", "back", "left", "right"]
		var part := -1.0
		if c in gaits and player.current_animation in gaits and player.current_animation_length > 0.0:
			part = player.current_animation_position / player.current_animation_length
		player.play(c, blend)
		if part >= 0.0:      # the same foot stays forward
			player.seek(part * player.current_animation_length)
	player.speed_scale = speed


## Blood soaks into his clothes the worse he's hurt.
func bleed(part: float) -> void:
	for mi: GeometryInstance3D in find_children("*", "MeshInstance3D", true, false):
		if mi.material_override == cloth or (mi as MeshInstance3D).get_surface_override_material_count() and (mi as MeshInstance3D).get_active_material(0) == cloth:
			mi.set_instance_shader_parameter("blood", clampf(part, 0.0, 1.0))


func on_hit(head: bool) -> void:
	if f.alive():
		clip = ""
		player.play("hit1" if head else "hit0", 0.05)
		player.speed_scale = 1.1


var owed := 0.0              ## time his limbs haven't been moved for yet

## limbs = false only slides him along; the limbs catch up next time.
func sync(dt: float, alpha: float, limbs := true) -> void:
	between = 1.0 - alpha
	if f.weapon.model != held:
		_take()
	fall_from = move_toward(fall_from, 0.0, dt * 2.6)
	var at := f.pos_at(alpha)
	position = at + Vector3(0, lift + fall_from, 0)
	rotation = Vector3(0, f.yaw_at(alpha), 0)
	if mount:
		mount.position = at + Vector3(0, lift, 0)
		mount.sync(dt, lerp_angle(f.was_seat, f.horse.yaw, alpha) if f.was_pos != Vector3.INF else f.horse.yaw)
		# The hips follow the horse, the chest follows the eyes.
		rotation.y = mount.rotation.y
		position += Vector3(0, Combat.SEAT, 0) + mount.basis * (mount.bob() + Vector3(0, 0, 0.02))
		rotation.z = mount.bank * 0.7
	step_due = false
	owed += dt
	if not limbs:
		return
	dt = owed
	owed = 0.0
	if not f.alive():
		if dead_for < 0.0:
			dead_for = 0.0
			_play("die%d" % (f.id % 3), 1.35, 0.1)
		dead_for += dt
		arm.weight = move_toward(arm.weight, 0.0, dt * 6.0)
		if dead_for > 4.0 and player.active:
			player.active = false
			arm.active = false
		if player.active:
			player.advance(dt)
		return
	_legs(dt)
	_arm(dt)
	player.advance(dt)


func _legs(dt: float) -> void:
	going = going.lerp(Vector2(f.vel.dot(f.right()), f.vel.dot(f.forward())), 1.0 - exp(-dt * 14.0))
	var local := going
	var speed := local.length()
	if dt > 0.0:
		turned = lerpf(turned, wrapf(f.yaw - last_yaw, -PI, PI) / dt, 1.0 - exp(-dt * 9.0))
	last_yaw = f.yaw
	if mount:
		_ride(dt)
		return
	var hips := 0.0
	if f.state == Fighter.State.STAGGER and f.t < 0.3:
		pass
	elif cheer and speed < 0.3:
		_play("win", 1.0)
	elif speed < 0.35 and absf(turned) > 1.3:      # feet step round with the body
		_play("left" if turned > 0.0 else "right", clampf(absf(turned) / 3.0, 0.6, 1.2), 0.15)
	elif speed < 0.35:
		_play("idle", 1.0, 0.25)
	else:
		var a := atan2(local.x, local.y)   # 0 ahead, positive to the right
		var off := absf(a)
		if off < (1.25 if heading == 0 else 0.95):
			heading = 0
		elif off > (1.95 if heading == 1 else 2.25):
			heading = 1
		else:
			heading = 2
		if speed > (5.0 if gait == 2 else 5.5):
			gait = 2
		elif speed > (2.1 if gait >= 1 else 2.5):
			gait = 1
		else:
			gait = 0
		if heading == 0:
			if gait == 2:
				_play("sprint", clampf(speed / 6.0, 0.8, 1.2))
			elif gait == 1:
				_play("jog", clampf(speed / 3.7, 0.7, 1.3))
			else:
				_play("walk", clampf(speed / 1.35, 0.7, 1.7))
			hips = -a
		elif heading == 1:
			_play("back", clampf(speed / 1.9, 0.6, 1.5))
			hips = -wrapf(a - PI, -PI, PI)
		else:
			_play("right" if a > 0.0 else "left", clampf(speed / 2.3, 0.6, 1.5))
			hips = -(a - signf(a) * PI / 2.0)
		step_clock += dt * speed
		if step_clock > 1.45:
			step_clock = 0.0
			step_due = true
	arm.hips = lerp_angle(arm.hips, hips, 1.0 - exp(-dt * 10.0))
	arm.lean = lerpf(arm.lean, clampf(local.y * 0.035, -0.05, 0.16), 1.0 - exp(-dt * 8.0))


func _ride(dt: float) -> void:
	step_due = false
	if not (f.state == Fighter.State.STAGGER and f.t < 0.3):
		_play("ride", 1.0)
	arm.hips = 0.0
	var gallop := clampf(f.horse.v / 9.0, 0.0, 1.0)
	arm.lean = lerpf(arm.lean, 0.10 + gallop * 0.22 - (0.25 if f.horse.rear > 0.0 else 0.0), 1.0 - exp(-dt * 5.0))
	step_due = mount.beat_due


const SPEAR_READY := [Vector3(0.20, 0.98, 0.20), Vector3(-0.42, 0.58, 0.70), Vector3(0, -0.77, 0.64), 0.35]


func _arm(dt: float) -> void:
	if f.weapon.has("bow") and not cheer:
		_bow(dt)
		return
	if arrow:
		arrow.visible = false
	arm.drawn = false
	var goal: Array = Combat.GUARD
	var rate := 12.0
	if f.weapon.has("gun") and not cheer:
		_gun(dt)
		return
	match f.state:
		Fighter.State.DRAW:
			goal = Combat.pitched(Combat.DRAW[f.dir], f.pitch * 0.5)
			rate = 13.0
		Fighter.State.SWING:
			goal = f.swing_pose_at(maxf(f.swing_part() - between / 60.0 / (Combat.RELEASE * f.weapon.slow), 0.0))
			rate = 60.0
		Fighter.State.RECOVER:
			goal = Combat.mix(Combat.FOLLOW[f.dir], Combat.GUARD, smoothstep(0.0, 1.0, f.t / Combat.RECOVER))
			rate = 14.0
		Fighter.State.BLOCK:
			goal = Combat.PARRY[f.guard]
			rate = 24.0
		Fighter.State.REBOUND:
			var back := sin(clampf(f.t / Combat.REBOUND, 0.0, 1.0) * PI)
			goal = Combat.mix(Combat.GUARD, Combat.DRAW[f.dir], back * 0.8)
			rate = 16.0
		Fighter.State.STAGGER:
			rate = 7.0
	if cheer:
		rate = 3.0
		arm.weight = move_toward(arm.weight, 0.0, dt * 3.0)
	else:
		arm.weight = move_toward(arm.weight, 0.55 if f.state == Fighter.State.STAGGER else 1.0, dt * 6.0)
	if both and not mount and not arm.is_shield and is_same(goal, Combat.GUARD):
		if held != "hengdang":
			goal = SPEAR_READY      # the shaft across the body, where both hands reach it
	shown = Combat.mix(shown, goal, 1.0 - exp(-dt * rate))
	arm.pose = shown
	if mount:      # the sword arm works from the shoulders, so turn with the look
		arm.pose = shown.duplicate()
		var turn := wrapf(f.yaw - f.horse.yaw, -PI, PI)
		var by := Basis(Vector3.UP, -turn)
		for i in 3:
			arm.pose[i] = by * shown[i]
		arm.pose[3] = shown[3] - turn
	arm.astride = wrapf(f.yaw - f.horse.yaw, -PI, PI) if mount else 0.0
	_other_hand(dt)
	arm.pitch = lerpf(arm.pitch, f.pitch, 1.0 - exp(-dt * 12.0))


var kick := 0.0             ## the shoulder takes it
var level := 0.0             ## how far the gun's up

func _gun(dt: float) -> void:
	var hand: bool = f.weapon.has("hand")
	var goal: Array = Combat.PISTOL_CARRY if hand else Combat.GUN_CARRY
	var rate := 9.0
	kick = move_toward(kick, 0.0, dt * 3.4)
	var aiming := f.state == Fighter.State.DRAW
	level = move_toward(level, 1.0 if aiming or kick > 0.3 else 0.0, dt * 5.0)
	if aiming:
		goal = Combat.pitched(Combat.PISTOL_AIM if hand else Combat.GUN_AIM, f.pitch)
		rate = 15.0
	elif kick > 0.0:
		goal = Combat.pitched(Combat.PISTOL_KICK if hand else Combat.GUN_KICK, f.pitch)
		rate = 32.0
	elif not f.loaded and f.arrows > 0 and not mount and not hand and f.state == Fighter.State.READY and f.vel.length() < 0.6:
		goal = Combat.GUN_RAM
		rate = 6.0
	arm.weight = move_toward(arm.weight, 0.55 if f.state == Fighter.State.STAGGER else 1.0, dt * 6.0)
	shown = Combat.mix(shown, goal, 1.0 - exp(-dt * rate))
	arm.pose = shown.duplicate()
	var turn := wrapf(f.yaw - f.horse.yaw, -PI, PI) if mount else 0.0
	arm.astride = turn
	if mount:
		var by := Basis(Vector3.UP, -turn)
		for i in 3:
			arm.pose[i] = by * shown[i]
		arm.pose[3] = shown[3] - turn
	arm.pitch = 0.0
	arm.shaft = 0.0
	if hand or mount and not aiming:
		_left(Vector3(-0.06, 1.12, 0.36) if mount else Vector3(-0.30, 1.05, 0.22), Vector3(0.25, 0.9, 0.3), Vector3(0.2, 0.0, 1.0), 0.9 if mount else 0.0, dt, 14.0)
		return
	arm.shaft = SECOND.get(held, 0.38)
	if goal == Combat.GUN_RAM:      # the rod, down and up
		arm.shaft = 0.50 + 0.15 * sin(f.loading * 5.0)
	_left(arm.pose[0] + arm.pose[1].normalized() * arm.shaft, arm.pose[1], Vector3(0.6, -0.2, 0.6), 0.95, dt, 14.0)


## The left hand: shield, spear shaft, reins, or nothing.
func _other_hand(dt: float) -> void:
	var to := Vector3(-0.30, 1.05, 0.22)
	var up := Vector3(0.25, 0.9, 0.3)
	var front := Vector3(-0.35, 0.0, 1.0)
	var w := 0.0
	if arm.is_shield:
		w = 1.0
		to = Vector3(-0.27, 1.14, 0.27)
		front = Vector3(-0.55, 0.05, 0.85)
		match f.state:
			Fighter.State.BLOCK:
				to = Vector3(-0.08, 1.36, 0.42)
				front = Vector3(-0.05, 0.1, 1.0)
			Fighter.State.SWING, Fighter.State.DRAW:
				to = Vector3(-0.30, 1.18, 0.22)
				front = Vector3(-0.7, 0.05, 0.75)
	elif mount:
		w = 0.9
		to = Vector3(-0.06, 1.12, 0.36)
		front = Vector3(0.2, 0.0, 1.0)
	elif both and f.state != Fighter.State.STAGGER:
		w = 0.95
		to = shown[0] + shown[1].normalized() * SECOND.get(held, 0.34 if f.dir != Combat.Dir.THRUST or f.state != Fighter.State.SWING else 0.10) + Vector3(0, 0, 0.0)
		up = shown[1]
		front = Vector3(0.6, -0.2, 0.6)
	if cheer:
		w = 0.0
	arm.shaft = 0.0
	if both and not arm.is_shield and not mount and w > 0.0:
		arm.shaft = SECOND.get(held, 0.34 if f.dir != Combat.Dir.THRUST or f.state != Fighter.State.SWING else 0.16)
	_left(to, up, front, w, dt, 14.0)


func _left(to: Vector3, up: Vector3, front: Vector3, w: float, dt: float, rate: float) -> void:
	var k := 1.0 - exp(-dt * rate)
	if both and not arm.is_shield:
		k = 1.0
	arm.left = arm.left.lerp(to, k) if arm.left_weight > 0.02 else to
	arm.left_up = arm.left_up.lerp(up, k)
	arm.left_front = arm.left_front.lerp(front, k)
	arm.left_weight = move_toward(arm.left_weight, w * arm.weight, dt * 6.0)


func _bow(dt: float) -> void:
	var goal: Array = Combat.BOW_READY
	var to := Vector3(-0.28, 1.08, 0.34)
	var up := Vector3(0.45, 0.85, 0.2)
	var rate := 10.0
	var drawing := f.state == Fighter.State.DRAW
	if drawing:
		var pull := clampf(f.t / f.windup(), 0.0, 1.0)
		goal = Combat.pitched(Combat.mix(Combat.BOW_NOCK, Combat.BOW_FULL, smoothstep(0.15, 1.0, pull)), f.pitch)
		to = Combat.pitched([Combat.BOW_HAND, Vector3.UP, Vector3.UP, 0.0], f.pitch)[0]
		up = Vector3(0.12, 1.0, 0.0)
		rate = 16.0
	elif f.state == Fighter.State.RECOVER and f.t < 0.2:
		goal = Combat.mix(Combat.BOW_FULL, Combat.BOW_READY, 0.15)
		to = Combat.BOW_HAND
		rate = 20.0
	arm.weight = move_toward(arm.weight, 0.55 if f.state == Fighter.State.STAGGER else 1.0, dt * 6.0)
	shown = Combat.mix(shown, goal, 1.0 - exp(-dt * rate))
	arm.pose = shown.duplicate()
	var turn := wrapf(f.yaw - f.horse.yaw, -PI, PI) if mount else 0.0
	var by := Basis(Vector3.UP, -turn)
	arm.astride = turn
	if mount:
		for i in 3:
			arm.pose[i] = by * shown[i]
		arm.pose[3] = shown[3] - turn
	arm.pitch = 0.0
	_left(by * to, by * up, by * Vector3(0, 0, 1), 1.0, dt, 14.0)
	if arrow:
		arrow.visible = drawing and f.arrows > 0
	arm.arrow = arrow
	arm.drawn = drawing
	arm.shaft = 0.0
