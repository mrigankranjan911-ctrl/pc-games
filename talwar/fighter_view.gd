class_name FighterView
extends Node3D
## Draws one fighter: walking clips on the legs, ArmModifier on the sword arm.

const MODELS := ["footman", "soldier", "swordsman", "woman"]
const CLIPS := {
	idle = "idle-sword", jog = "jog", walk = "walk", back = "walk-backwards", left = "strafe-left", right = "strafe-right",
	hit0 = "hit-chest", hit1 = "hit-head", die0 = "death-b", die1 = "death-c", die2 = "death-d", win = "victory",
}
const LOOPS := ["idle", "jog", "walk", "back", "left", "right", "win"]
static var COLOURS := [Color(0.85, 0.42, 0.06), Color(0.10, 0.30, 0.22)]
static var library: AnimationLibrary
static var team_mats := {}

var f: Fighter
var player: AnimationPlayer
var arm := ArmModifier.new()
var body: MeshInstance3D
var clip := ""
var step_clock := 0.0
var step_due := false
var shown: Array = Combat.GUARD
var dead_for := -1.0
var cheer := false
var lift := 0.0              ## height of the ground here
var flinch := 0.0
var _last := -1


static func _load_library(sk_path: String) -> void:
	library = AnimationLibrary.new()
	for key: String in CLIPS:
		var scene: Node = load("res://assets/anims/%s.glb" % CLIPS[key]).instantiate()
		var ap: AnimationPlayer = scene.find_children("*", "AnimationPlayer", true, false)[0]
		var a: Animation = ap.get_animation(ap.get_animation_list()[0]).duplicate(true)
		for i in range(a.get_track_count() - 1, -1, -1):
			var bone := String(a.track_get_path(i).get_concatenated_subnames())
			var place := a.track_get_type(i) == Animation.TYPE_POSITION_3D
			if bone == "head":
				bone = "Head"
			if bone.contains("leaf") or a.track_get_type(i) == Animation.TYPE_SCALE_3D or (place and bone != "pelvis"):
				a.remove_track(i)
			else:
				a.track_set_path(i, NodePath(sk_path + ":" + bone))
		a.loop_mode = Animation.LOOP_LINEAR if key in LOOPS else Animation.LOOP_NONE
		library.add_animation(key, a)
		scene.free()


func setup(fighter: Fighter) -> void:
	f = fighter
	var model: Node3D = load("res://assets/models/%s.glb" % MODELS[f.kind]).instantiate()
	add_child(model)
	var sk: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]
	if library == null:
		_load_library(str(model.get_path_to(sk)))
	player = AnimationPlayer.new()
	model.add_child(player)
	player.root_node = NodePath("..")
	player.add_animation_library("", library)
	player.playback_default_blend_time = 0.18
	body = sk.find_children("*", "MeshInstance3D", true, false)[0]
	_dress()
	sk.add_child(arm)
	var sword: Node3D = load("res://assets/models/talwar.glb").instantiate()
	sk.add_child(sword)
	arm.sword = sword
	_play("idle", 1.0)
	player.seek(randf() * 2.0)
	var s := 0.96 + fmod(f.id * 0.37, 0.09)
	scale = Vector3(s, s, s)
	sync(0.0, 1.0)


func _dress() -> void:
	for i in body.mesh.get_surface_count():
		var m: BaseMaterial3D = body.mesh.surface_get_material(i)
		var n := m.resource_name
		if n != "Team" and not n.begins_with("MI_Ranger") and not n.begins_with("MI_Peasant"):
			continue
		var turban: String = "a3101a" if f.is_player and not f.look.has("turban") else f.look.get("turban", "")
		var key := "%s/%d/%d/%s/%s" % [n, f.kind, f.team, turban, COLOURS[f.team]]
		if not team_mats.has(key):
			var c: BaseMaterial3D = m.duplicate()
			c.albedo_color = (Color(turban) if turban != "" else COLOURS[f.team]) if n == "Team" else Color.WHITE.lerp(COLOURS[f.team].lightened(0.25), 0.72)
			team_mats[key] = c
		body.set_surface_override_material(i, team_mats[key])


func _play(c: String, speed: float, blend := 0.18) -> void:
	if clip != c:
		clip = c
		player.play(c, blend)
	player.speed_scale = speed


func on_hit(head: bool) -> void:
	flinch = 1.0
	if f.alive():
		clip = ""
		player.play("hit1" if head else "hit0", 0.05)
		player.speed_scale = 1.1


func sync(dt: float, _alpha: float) -> void:
	position = f.pos + Vector3(0, lift, 0)
	rotation.y = f.yaw
	step_due = false
	if not f.alive():
		if dead_for < 0.0:
			dead_for = 0.0
			_play("die%d" % (f.id % 3), 1.35, 0.1)
		dead_for += dt
		arm.weight = move_toward(arm.weight, 0.0, dt * 6.0)
		if dead_for > 4.0 and player.active:
			player.active = false
			arm.active = false
		return
	_legs(dt)
	_arm(dt)


func _legs(dt: float) -> void:
	var local := Vector2(f.vel.dot(f.right()), f.vel.dot(f.forward()))
	var speed := local.length()
	var hips := 0.0
	if f.state == Fighter.State.STAGGER and f.t < 0.3:
		pass
	elif cheer and speed < 0.3:
		_play("win", 1.0)
	elif speed < 0.35:
		_play("idle", 1.0, 0.22)
	else:
		var a := atan2(local.x, local.y)   # 0 ahead, positive to the right
		if absf(a) < 1.1:
			if speed > 2.3:
				_play("jog", clampf(speed / 3.7, 0.7, 1.3))
			else:
				_play("walk", clampf(speed / 1.35, 0.7, 1.7))
			hips = -a
		elif absf(a) > 2.1:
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


func _arm(dt: float) -> void:
	var goal: Array = Combat.GUARD
	var rate := 12.0
	match f.state:
		Fighter.State.DRAW:
			goal = Combat.pitched(Combat.DRAW[f.dir], f.pitch * 0.5)
			rate = 13.0
		Fighter.State.SWING:
			goal = f.swing_pose_at(f.swing_part())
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
	shown = Combat.mix(shown, goal, 1.0 - exp(-dt * rate))
	arm.pose = shown
	arm.pitch = lerpf(arm.pitch, f.pitch, 1.0 - exp(-dt * 12.0))
