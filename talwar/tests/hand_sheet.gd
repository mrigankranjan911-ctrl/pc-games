extends SceneTree
## Close pictures of hands and faces. godot --path . -s res://tests/hand_sheet.gd -- <folder> hands|faces|women
var views: Array[FighterView] = []

func _init() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	var mode: String = args[1]
	root.size = Vector2i(640, 560)
	var world := Node3D.new()
	root.add_child(world)
	world.add_child(Field.new())
	Look.apply(root)
	var cam := Camera3D.new()
	world.add_child(cam)
	cam.near = 0.02
	var b := Battle.new(3)
	FighterView.COLOURS = [Color("c8262c"), Color("2f6f5a")]
	var ks: Array
	if mode == "hands":
		ks = [{weapon = "talwar", shield = "steel"}, {weapon = "spear"}, {weapon = "bow", side = "talwar"}, {weapon = "mace"}, {weapon = "axe"}, {weapon = "bow", side = "talwar", draw = true}, {weapon = "talwar", horse = "marwari"}]
	elif mode == "whole":
		ks = [{weapon = "talwar", shield = "steel", coat = "mail", hat = "helmet", head = "m3"}, {weapon = "spear", coat = "padded", hat = "rajput"}, {weapon = "talwar", coat = "plate", hat = "mughal", head = "m11"}, {weapon = "talwar", coat = "jama", hat = "plain", head = "m2"},
			{weapon = "talwar", coat = "jama", hat = "none", head = "f1", sex = "f"}, {weapon = "talwar", coat = "jama", hat = "veil", head = "f2", sex = "f"}, {weapon = "talwar", coat = "mail", hat = "none", head = "f4", sex = "f"}]
	elif mode == "faces":
		for i in 12:
			ks.append({weapon = "talwar", head = "m%d" % (i + 1), hat = ["rajput", "none", "afghan", "helmet", "none", "none", "plain", "none", "mughal", "none", "rajput", "none"][i]})
	else:
		for i in 6:
			ks.append({weapon = "talwar", head = "f%d" % (i % 5 + 1), sex = "f", hat = "veil" if i in [1, 5] else "none"})
	for i in ks.size():
		var k: Dictionary = ks[i]
		k.merge({coat = "jama", hat = "plain", head = "m1"})
		var f := b._recruit(i % 2, {skill = 0.5, gear = k, roll = i * 0.23, sex = k.get("sex", "m")}, Vector3((i - 3) * 2.2, 0, 0))
		f.yaw = 0.0
		var v := FighterView.new()
		world.add_child(v)
		v.setup(f)
		if v.mount:
			world.add_child(v.mount)
			f.horse.yaw = 0.0
		if k.has("draw"):
			f.state = Fighter.State.DRAW
			f.t = 1.0
		views.append(v)
	RenderingServer.render_loop_enabled = false   # skip drawing while the poses settle; needs --fixed-fps
	for n in 50:
		await process_frame
		for v in views:
			v.sync(1.0 / 60.0, 1.0)
	RenderingServer.render_loop_enabled = true
	for i in views.size():
		var v := views[i]
		var sk := v.skeleton
		var spots := [["hand_r", Vector3(-0.25, 0.15, 0.4)], ["hand_r", Vector3(0.42, 0.1, 0.2)], ["hand_l", Vector3(-0.35 if i in [0, 6] else 0.25, 0.15, 0.4 if i else -0.2)]] if mode == "hands" else [["Head", Vector3(0.1, 0.08, 0.75)], ["Head", Vector3(0.62, 0.1, 0.36)], ["Head", Vector3(-0.5, 0.15, -0.5) if mode == "faces" else Vector3(-0.9, 0.1, -1.1)]]
		if mode == "whole":
			spots = [["Head", Vector3(0.15, 0.0, 0.85)], ["Head", Vector3(0.5, 0.1, 2.5)], ["Head", Vector3(-0.8, 0.1, -1.6)]]
		for s in spots.size():
			var at: Vector3 = sk.global_transform * (sk.get_bone_global_pose(sk.find_bone("Head")).origin if mode != "hands" else (v.arm.fist_r if spots[s][0] == "hand_r" else v.arm.fist_l))
			if mode == "whole":
				at.y -= [0.40, 0.75, 0.5][s]
			elif mode != "hands":
				at.y += 0.06
			cam.fov = 28 if mode == "hands" else (40 if mode == "whole" else 32)
			cam.position = at + v.global_basis * spots[s][1]
			cam.look_at(at)
			for n in 2:
				await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/%s_%02d_%d.png" % [args[0], mode, i, s])
	quit()
