extends SceneTree
## Writes every everyday movement into a picture, one for men and one for women, so that the graphics card can move a crowd by itself.
## godot --headless --path talwar -s res://tools/bake_crowd.gd
## A row is a moment (24 a second); each bone takes three pixels, the rows of its matrix. The .txt says where each clip begins.

const FPS := 24.0
const CLIPS := ["idle-a", "idle-foldarms", "idle-talking", "idle-subtle", "idle-listening", "sit-ground-idle", "sitting-talking", "walk-relaxed", "walk-female", "walk-formal", "walk-carry", "walk-large", "hammering", "fixing-kneeling", "pray", "farm-harvest", "farm-watering", "farm-plantseed", "drumming", "singing", "dance-reach-hip", "dance-simple", "shovel-dig", "sleeping", "chop-wood", "greeting", "kneel", "idle-shield", "sit-cross", "sit-cross-talk"]
const FROM := {"sit-cross": "idle-subtle", "sit-cross-talk": "idle-talking"}      ## legs folded under, made from people standing

func _init() -> void:
	await process_frame
	for sex in ["m", "f"]:
		var body := People.scene("m_kurta" if sex == "m" else "f_ghagra")
		root.add_child(body)
		var sk: Skeleton3D = body.find_children("*", "Skeleton3D", true, false)[0]
		var mi: MeshInstance3D = body.find_children("*", "MeshInstance3D", true, false)[0]
		var skin := mi.skin
		var ap := AnimationPlayer.new()
		body.add_child(ap)
		ap.root_node = NodePath("..")
		ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		var path := str(body.get_path_to(sk))
		var bones: Array = []
		for i in skin.get_bind_count():
			var b := skin.get_bind_bone(i)
			bones.append(b if b >= 0 else sk.find_bone(skin.get_bind_name(i)))
		var lib := AnimationLibrary.new()
		var rows: Array = []
		var text := ""
		for key: String in CLIPS:
			var file: String = FROM.get(key, key)
			var a := Clips.one("res://assets/anims/%s.glb" % file, file, path, "pelvis")
			lib.add_animation(key, a)
		ap.add_animation_library("", lib)
		for key: String in CLIPS:
			var a := lib.get_animation(key)
			var n := maxi(2, roundi(a.length * FPS))
			var own: Animation = Animation.new() if FROM.has(key) and sex == "m" else null      # the folded poses, for people with faces of their own
			if own:
				own.length = a.length
				own.loop_mode = Animation.LOOP_LINEAR
				for b in sk.get_bone_count():
					own.track_set_path(own.add_track(Animation.TYPE_ROTATION_3D), NodePath("S:" + sk.get_bone_name(b)))
				own.track_set_path(own.add_track(Animation.TYPE_POSITION_3D), NodePath("S:pelvis"))
			text += "%s|%d|%d|%.4f\n" % [key, rows.size(), n, a.length]
			for f in n + 1:
				sk.reset_bone_poses()
				ap.play(key)
				ap.seek(a.length * (f % n if a.loop_mode == Animation.LOOP_LINEAR else mini(f, n - 1)) / n, true)
				if FROM.has(key):
					_fold(sk, key == "sit-cross-talk")
				if own and (f % 3 == 0 or f == n):
					for b in sk.get_bone_count():
						own.rotation_track_insert_key(b, a.length * f / n, sk.get_bone_pose_rotation(b))
					own.position_track_insert_key(sk.get_bone_count(), a.length * f / n, sk.get_bone_pose_position(sk.find_bone("pelvis")))
				var row := PackedFloat32Array()
				for i in bones.size():
					var t: Transform3D = sk.get_bone_global_pose(bones[i]) * skin.get_bind_pose(i)
					for r in 3:
						row.append_array([t.basis.x[r], t.basis.y[r], t.basis.z[r], t.origin[r]])
				rows.append(row)
			if own:
				ResourceSaver.save(own, "res://assets/anims/%s.res" % key, ResourceSaver.FLAG_COMPRESS)
		if "sit" in OS.get_cmdline_user_args():
			quit()
			return
		var all := PackedFloat32Array()
		for r in rows:
			all.append_array(r)
		var im := Image.create_from_data(bones.size() * 3, rows.size(), false, Image.FORMAT_RGBAF, all.to_byte_array())
		im.convert(Image.FORMAT_RGBAH)
		print(sex, " ", im.get_size(), " bones ", bones.size(), " head ", bones.find(sk.find_bone("Head")), " pelvis ", bones.find(sk.find_bone("pelvis")), " mesh at ", sk.global_transform * mi.transform)
		ResourceSaver.save(ImageTexture.create_from_image(im), "res://assets/people/crowd_%s.res" % sex, ResourceSaver.FLAG_COMPRESS)
		var out := FileAccess.open("res://data/crowd_%s.txt" % sex, FileAccess.WRITE)
		out.store_string("# made by tools/bake_crowd.gd: clip|first row|rows|seconds\n" + text)
		body.queue_free()
		await process_frame
	quit()


## Turns a bone so that it points along dir, with its back (what's behind you when you stand) towards back.
func _aim(sk: Skeleton3D, bone: String, child: String, dir: Vector3, back := Vector3.ZERO) -> void:
	var b := sk.find_bone(bone)
	var g := sk.get_bone_global_pose(b)
	var c := sk.get_bone_global_pose(sk.find_bone(child)).origin
	dir = dir.normalized()
	if back == Vector3.ZERO:
		g.basis = Basis(Quaternion((c - g.origin).normalized(), dir)) * g.basis
	else:
		var r := sk.get_bone_global_rest(b)
		var d0 := (sk.get_bone_global_rest(sk.find_bone(child)).origin - r.origin).normalized()
		var frame := func(d: Vector3, k: Vector3) -> Basis:
			var z := (k - d * k.dot(d)).normalized()
			return Basis(d.cross(z), d, z)
		g.basis = (frame.call(dir, back) as Basis) * (frame.call(d0, Vector3(0, 0, -1)) as Basis).inverse() * r.basis
	sk.set_bone_global_pose(b, g)


func _fold(sk: Skeleton3D, talking: bool) -> void:
	var p := sk.find_bone("pelvis")
	var at := sk.get_bone_global_pose(p)
	at.origin = Vector3(0, 0.15, at.origin.z)
	sk.set_bone_global_pose(p, at)
	for q: Array in [["_l", 1.0, 0.40], ["_r", -1.0, 0.24]]:
		var s: String = q[0]
		var hip := sk.get_bone_global_pose(sk.find_bone("thigh" + s)).origin
		var thigh := Vector3(q[1] * 0.76, 0.0, 0.64).normalized()
		var knee := hip + thigh * 0.43
		var shin := (Vector3(q[1] * -0.10, 0.07, q[2]) - knee).normalized()
		_aim(sk, "thigh" + s, "calf" + s, thigh, shin)
		_aim(sk, "calf" + s, "foot" + s, shin, -thigh)
		if talking and q[1] < 0.0:
			continue
		var sh := sk.get_bone_global_pose(sk.find_bone("upperarm" + s)).origin
		var el := sk.get_bone_global_pose(sk.find_bone("lowerarm" + s)).origin
		var ha := sk.get_bone_global_pose(sk.find_bone("hand" + s)).origin
		var a := sh.distance_to(el)
		var b := el.distance_to(ha)
		var to := knee + Vector3(q[1] * -0.04, 0.13, 0.0)
		var d := clampf(sh.distance_to(to), 0.1, (a + b) * 0.995)
		var n := (to - sh).normalized()
		var x := (a * a - b * b + d * d) / (2.0 * d)
		var out := Vector3(q[1], -0.3, -0.5)
		out = (out - n * out.dot(n)).normalized()
		var elbow := sh + n * x + out * sqrt(maxf(a * a - x * x, 0.0))
		_aim(sk, "upperarm" + s, "lowerarm" + s, elbow - sh)
		_aim(sk, "lowerarm" + s, "hand" + s, to - elbow)
