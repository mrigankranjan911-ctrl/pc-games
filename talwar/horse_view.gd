class_name HorseView
extends Node3D
## Draws a horse and moves its legs to match the ground it covers.

const SIZE := 0.97
var h: Horse
var player: AnimationPlayer
var skeleton: Skeleton3D
var clip := ""
var bank := 0.0
var spine := -1
var gone := -1.0            ## seconds since it lost its rider or its life
var dead := false
var waits := false          ## its rider got down, and it stands where he left it
var at := Vector3.ZERO
var beat := 0.0
var beat_due := false
var phase := randf()


func setup(horse: Horse, cloth: String) -> void:
	h = horse
	var model: Node3D = load("res://assets/horse/horse.glb").instantiate()
	add_child(model)
	model.scale = Vector3.ONE * SIZE
	skeleton = model.find_children("*", "Skeleton3D", true, false)[0]
	People.paint(model, People.cloth(Color(h.kind.colour).srgb_to_linear(), Color("c9a14a"), Color(cloth)))
	player = AnimationPlayer.new()
	model.add_child(player)
	player.root_node = NodePath("..")
	player.add_animation_library("", Clips.horses(str(model.get_path_to(skeleton))))
	player.playback_default_blend_time = 0.25
	spine = skeleton.find_bone("spine_2")
	_play("idle", 1.0)
	player.seek(phase * 2.5)


func _play(c: String, speed: float) -> void:
	if clip != c:
		var was := 0.0
		if player.is_playing() and player.current_animation_length > 0.0:
			was = player.current_animation_position / player.current_animation_length
		clip = c
		player.play(c)
		if c in ["walk", "trot", "run"]:
			player.seek(was * player.current_animation_length)
	player.speed_scale = speed


func sync(dt: float, facing := INF) -> void:
	beat_due = false
	if dead:
		return
	rotation.y = h.yaw if facing == INF else facing
	bank = lerpf(bank, h.turning * clampf(h.v / 9.0, 0.0, 1.0) * 0.11, 1.0 - exp(-dt * 5.0))
	rotation.z = bank
	var v := absf(h.v)
	if h.rear > 0.0:
		_play("rear", 1.6)
	elif v < 0.25 and absf(h.turning) < 0.3:
		_play("idle", 1.0)
	elif v < 2.4:
		_play("walk", maxf(v, 0.8) / 1.55 * signf(h.v + 0.01))
	elif v < 5.4:
		_play("trot", clampf(v / 3.9, 0.75, 1.4))
	else:
		_play("run", clampf(v / 8.6, 0.72, 1.25))
	beat += dt * v
	if v > 0.6 and beat > (1.9 if v > 5.4 else 0.85):
		beat = 0.0
		beat_due = true


## How far the back has moved from where it stands at rest.
func bob() -> Vector3:
	var p := skeleton.get_bone_global_pose(spine).origin - skeleton.get_bone_global_rest(spine).origin
	return Vector3(0, p.y * SIZE, p.z * SIZE * 0.5)


func fall() -> void:
	dead = true
	gone = 0.0
	clip = ""
	player.play("die", 0.1)
	player.speed_scale = 1.5
	rotation.z = 0.0


## Runs on by itself after losing its rider.
func wander(dt: float) -> void:
	gone += dt
	if dead:
		if gone > 3.0:
			player.active = false
		return
	if waits:
		gone = 0.0
		h.ride(Vector2.ZERO, dt)
		sync(dt)
		return
	h.ride(Vector2(sin(gone * 0.7 + phase * 6.0) * 0.35, 0.8 if gone < 9.0 else (-0.2 if h.v > 0.3 else 0.0)), dt)
	at += h.forward() * h.v * dt
	sync(dt)
