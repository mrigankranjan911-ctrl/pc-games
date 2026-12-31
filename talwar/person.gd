class_name Person
extends Node3D
## Somebody in the street: stands, works, or walks up and down a line. The player in town is one too.

var skeleton: Skeleton3D
var face := {}               ## the parts of the face, for changing it on the spot
var player: AnimationPlayer
var clip := ""
var line: Array = []         ## two points to walk between
var there := true
var pace := 1.2
var pause := 0.0
var walk_clip := "walk-relaxed"
var idle_clip := "idle-a"
var called := ""             ## name over the head when you're near
var talk: Callable
var home_yaw := 0.0
var turn_to := NAN
var path_side := 0.0
var fighting: AnimationLibrary


## look: what People.make takes
func setup(look: Dictionary, sword := false) -> void:
	var made := People.make(look)
	add_child(made.node)
	skeleton = made.skeleton
	face = made.face
	player = AnimationPlayer.new()
	made.node.add_child(player)
	player.root_node = NodePath("..")
	player.playback_default_blend_time = 0.22
	var sk := str(made.node.get_path_to(skeleton))
	Clips.daily(sk, "idle-a")
	player.add_animation_library("", Clips.town)
	player.add_animation_library("f", Clips.fighting(sk))
	if sword:
		var on := BoneAttachment3D.new()
		on.bone_name = "pelvis"
		skeleton.add_child(on)
		var s := People.scene("arm_talwar")
		People.paint(s, made.material)
		on.add_child(s)
		var rest := skeleton.get_bone_global_rest(skeleton.find_bone("pelvis"))
		s.transform = rest.affine_inverse() * Transform3D(Basis.from_euler(Vector3(-2.2, 0, 0.12)), rest.origin + Vector3(0.20, 0.06, 0.06))


func play(c: String, speed := 1.0) -> void:
	if clip != c:
		clip = c
		if not c.begins_with("f/"):
			Clips.daily(str(player.get_node("..").get_path_to(skeleton)), c)
		player.play(c)
	player.speed_scale = speed


func start(c := "") -> void:
	if c != "":
		idle_clip = c
	home_yaw = rotation.y
	play(idle_clip)
	player.seek(randf() * player.current_animation_length)


## One step of a day in town. me: where the player is.
func live(dt: float, me: Vector3) -> void:
	var away := position.distance_squared_to(me)
	visible = away < 9000.0
	player.active = away < 2800.0
	if line.is_empty():
		if talk.is_valid() and idle_clip.begins_with("idle"):
			var want := home_yaw
			if away < 12.0:
				want = atan2(me.x - position.x, me.z - position.z)
			rotation.y = lerp_angle(rotation.y, want, 1.0 - exp(-dt * 4.0))
		return
	if pause > 0.0:
		pause -= dt
		play(idle_clip)
		return
	var to: Vector3 = line[1] if there else line[0]
	var d := to - position
	d.y = 0.0
	if d.length() < 0.6:
		there = not there
		pause = randf_range(0.0, 4.0)
		return
	if away < 2.2 and d.normalized().dot((me - position).normalized()) > 0.3:      # after you
		play(idle_clip)
		return
	rotation.y = lerp_angle(rotation.y, atan2(d.x, d.z), 1.0 - exp(-dt * 5.0))
	position += d.normalized() * pace * dt
	play(walk_clip, pace / (1.25 if walk_clip != "walk-large" else 1.4))
