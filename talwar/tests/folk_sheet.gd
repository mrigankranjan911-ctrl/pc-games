extends SceneTree
## People of each land in the street, front and back. args: folder land...

func _init() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	root.size = Vector2i(1600, 900)
	for land in args.slice(1):
		var world := Node3D.new()
		root.add_child(world)
		world.add_child(Field.new())
		Look.apply(root)
		var cam := Camera3D.new()
		world.add_child(cam)
		cam.fov = 40
		var looks: Array = []
		var r := RandomNumberGenerator.new()
		r.seed = 5
		if land == "bodies":
			for i in 6:
				looks.append([{body = "f_sari", head = "f2", hat = "", dye = "a3301f", dye2 = "3f7d6e"}, {body = "m_dhoti", head = "m5", hat = "", dye = "e8dcc0", dye2 = "e8dcc0"}, {body = "f_sari", head = "f4", hat = "", dye = "3f7d6e", dye2 = "d9a441"}][i % 3])
		else:
			for i in 14:
				looks.append(TownScene.folk(land, "f" if i % 2 else "m", r))
		for i in looks.size():
			var p := Person.new()
			world.add_child(p)
			p.setup(looks[i], false)
			var back: bool = i >= looks.size() - 3
			var n := mini(looks.size(), 7)
			p.position = Vector3((i % n - (n - 1) / 2.0) * 0.85, 0, -(i / n) * 1.5)
			p.rotation.y = PI if back else 0.15
			p.start("idle-a")
		cam.position = Vector3(0, 1.75, 5.9 if land != "bodies" else 4.4)
		cam.look_at(Vector3(0, 0.95, 0))
		for i in 12:
			await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/folk_%s.png" % [args[0], land])
		world.queue_free()
		await process_frame
	quit()
