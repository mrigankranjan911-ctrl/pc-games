extends SceneTree
## Draws a row of soldiers of every kind. Run with a screen: godot --path . -s res://tests/look_sheet.gd -- <folder> [mode]
var views: Array[FighterView] = []

func man(b: Battle, w: Node3D, at: Vector3, yaw: float, d: Dictionary, team: int) -> FighterView:
	d.merge({skill = 0.5})
	var f := b._recruit(team, d, at)
	f.yaw = yaw
	if f.horse: f.horse.yaw = yaw
	var v := FighterView.new()
	w.add_child(v)
	v.setup(f)
	if v.mount: w.add_child(v.mount)
	views.append(v)
	return v

func _init() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	var mode: String = args[1] if args.size() > 1 else "row"
	root.size = Vector2i(1600, 900)
	var world := Node3D.new()
	root.add_child(world)
	world.add_child(Field.new())
	Look.apply(root)
	var cam := Camera3D.new()
	world.add_child(cam)
	cam.fov = 40
	var b := Battle.new(3)
	FighterView.COLOURS = [Color("c8262c"), Color("2f6f5a")]
	if mode == "row":
		var i := 0
		for c in ["rajput", "turk", "afghan", "deccani", "southern", "eastern", "forest", "firangi", "hindustani"]:
			for tier in 4:
				var o := Gear.outfit(c, tier, 0.13 + tier * 0.21 + i * 0.037)
				o.horse = ""
				man(b, world, Vector3((i - 4.0) * 1.35, 0, -tier * 2.2), 0.25, {gear = o, roll = fmod(i * 0.37 + tier * 0.21, 1.0)}, 0 if i % 2 else 1)
			i += 1
		cam.position = Vector3(0, 3.3, 10.5)
		cam.look_at(Vector3(0, 0.8, -2.0))
	elif mode == "close":
		var ks := [{weapon = "talwar", shield = "steel", coat = "mail", hat = "helmet", head = "m3"}, {weapon = "spear", coat = "padded", hat = "rajput", head = "m1"}, {weapon = "bow", side = "talwar", coat = "jama", hat = "afghan", head = "m2"}, {weapon = "mace", shield = "dyed", coat = "plate", hat = "mughal", head = "m4"}, {weapon = "axe", coat = "kurta", hat = "plain", head = "m7"}]
		for i in ks.size():
			man(b, world, Vector3((i - 2) * 1.1, 0, 0), 0.2, {gear = ks[i], roll = i * 0.23}, i % 2)
		cam.position = Vector3(0, 1.6, 4.6)
		cam.look_at(Vector3(0, 1.0, 0))
	elif mode == "poses":
		var ks := [{weapon = "talwar", shield = "steel"}, {weapon = "spear"}, {weapon = "bow", side = "talwar"}, {weapon = "mace", shield = "hide"}, {weapon = "talwar"}]
		for r in 2:
			for i in ks.size():
				var k: Dictionary = ks[i].duplicate()
				k.merge({coat = "jama", hat = "plain"})
				var v := man(b, world, Vector3((i - 2) * 1.5, 0, -r * 2.6), 0.2 if r == 0 else -1.2, {gear = k, roll = i * 0.23}, i % 2)
				v.f.state = Fighter.State.DRAW if i in [1, 2] else Fighter.State.BLOCK
				v.f.dir = Combat.Dir.THRUST
				v.f.t = 1.0
				if r == 1 and i in [0, 1, 3, 4]:
					v.f.state = Fighter.State.SWING
					v.f.t = 0.18
		cam.position = Vector3(0, 2.6, 7.0)
		cam.look_at(Vector3(0, 1.0, -1.0))
	else:
		var ks := [{weapon = "talwar", shield = "steel", horse = "marwari"}, {weapon = "spear", horse = "arabi"}, {weapon = "bow", side = "talwar", horse = "turki"}, {weapon = "talwar", horse = "tattu"}]
		for i in ks.size():
			var k: Dictionary = ks[i]
			k.merge({coat = ["mail", "jama", "padded", "plate"][i], hat = ["helmet", "rajput", "afghan", "mughal"][i]})
			var v := man(b, world, Vector3((i - 1.5) * 2.7, 0, 0), 1.2, {gear = k, roll = i * 0.23}, i % 2)
			v.f.horse.v = [0.0, 1.5, 4.0, 9.0][i]
			if i:
				v.f.state = Fighter.State.DRAW
				v.f.dir = i % 4
				v.f.t = 1.0
		cam.position = Vector3(0, 2.4, 9.0)
		cam.look_at(Vector3(0, 1.3, 0))
	RenderingServer.render_loop_enabled = false   # skip drawing while the poses settle; needs --fixed-fps
	for n in 50:
		await process_frame
		for v in views:
			v.sync(1.0 / 60.0, 1.0)
	RenderingServer.render_loop_enabled = true
	for n in 3:
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(args[0] + "/look_%s.png" % mode)
	quit()
