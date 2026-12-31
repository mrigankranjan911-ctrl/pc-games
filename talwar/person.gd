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
var bits: Array = []         ## a passer-by's meshes; the graphics card moves them
var sex := "m"
var doing := Vector4()
var rate := 1.0


## One of the crowd: no bones, no animation player.
func join(look: Dictionary, sword := false) -> void:
	var n := Crowd.make(look, sword)
	add_child(n)
	bits = n.get_children()
	sex = "f" if str(look.body).begins_with("f_") else "m"


func _do(c: String, speed: float, fresh: bool) -> void:
	var k: Array = Crowd.clips[sex][c]
	var was := doing
	var row := fposmod(Crowd.now * was.z + was.w, maxf(was.y, 1.0))
	rate = speed
	if clip == c and not fresh:       # the same steps, quicker or slower
		doing = Vector4(k[0], k[1], k[2] * speed, row - Crowd.now * k[2] * speed)
	else:
		doing = Vector4(k[0], k[1], k[2] * speed, -Crowd.now * k[2] * speed + (randf() * k[1] if fresh else 0.0))
	for b: MeshInstance3D in bits:
		b.set_instance_shader_parameter("clip_a", doing)
		if clip != c or fresh:
			b.set_instance_shader_parameter("clip_b", was)
			b.set_instance_shader_parameter("since", Crowd.now if not fresh else Crowd.now - 9.0)
	clip = c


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
	if not bits.is_empty():
		if clip != c or absf(speed - rate) > 0.03:
			_do(c, speed, false)
		return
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
	if not bits.is_empty():
		_do(idle_clip, 1.0, true)
		return
	play(idle_clip)
	player.seek(randf() * player.current_animation_length)


## Back in the street after it was folded away.
func resume() -> void:
	if not bits.is_empty():
		var c := clip
		_do(c, rate, true)


## One step of a day in town. me: where the player is.
func live(dt: float, me: Vector3) -> void:
	var away := position.distance_squared_to(me)
	visible = away < 9000.0
	if player:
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
