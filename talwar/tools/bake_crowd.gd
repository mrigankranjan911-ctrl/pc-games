extends SceneTree
## Writes every everyday movement into a picture, one for men and one for women, so that the graphics card can move a crowd by itself.
## godot --headless --path talwar -s res://tools/bake_crowd.gd
## A row is a moment (24 a second); each bone takes three pixels, the rows of its matrix. The .txt says where each clip begins.

const FPS := 24.0
const CLIPS := ["idle-a", "idle-foldarms", "idle-talking", "idle-subtle", "idle-listening", "sit-ground-idle", "sitting-talking", "walk-relaxed", "walk-female", "walk-formal", "walk-carry", "walk-large", "hammering", "fixing-kneeling", "pray", "farm-harvest", "farm-watering", "farm-plantseed", "drumming", "singing", "dance-reach-hip", "dance-simple", "shovel-dig", "sleeping", "chop-wood", "greeting", "kneel", "idle-shield"]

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
			var a := Clips.one("res://assets/anims/%s.glb" % key, key, path, "pelvis")
			lib.add_animation(key, a)
		ap.add_animation_library("", lib)
		for key: String in CLIPS:
			var a := lib.get_animation(key)
			var n := maxi(2, roundi(a.length * FPS))
			text += "%s|%d|%d|%.4f\n" % [key, rows.size(), n, a.length]
			for f in n + 1:
				sk.reset_bone_poses()
				ap.play(key)
				ap.seek(a.length * (f % n if a.loop_mode == Animation.LOOP_LINEAR else mini(f, n - 1)) / n, true)
				var row := PackedFloat32Array()
				for i in bones.size():
					var t: Transform3D = sk.get_bone_global_pose(bones[i]) * skin.get_bind_pose(i)
					for r in 3:
						row.append_array([t.basis.x[r], t.basis.y[r], t.basis.z[r], t.origin[r]])
				rows.append(row)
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
