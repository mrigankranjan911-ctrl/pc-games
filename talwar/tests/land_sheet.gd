extends SceneTree
## Pictures of the lands. godot --path talwar -s res://tests/land_sheet.gd -- <folder> plains desert ...

func _init() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	root.size = Vector2i(1280, 720)
	Look.apply(root)
	for land in args.slice(1):
		var f := Field.new()
		f.land = land
		f.place = {plains = "city", hills = "village"}.get(land, "")
		root.add_child(f)
		var cam := Camera3D.new()
		cam.fov = 68
		cam.far = 460
		root.add_child(cam)
		cam.current = true
		cam.position = Vector3(3, f.height(3, 5) + 2.0, 5)
		cam.look_at(Vector3(4, 4.0, 40))
		for i in (1 if OS.has_environment("ONE") else 2):
			if i:
				cam.position = Vector3(44, f.height(44, 30) + 2.0, 30)
				cam.look_at(Vector3(70, 4.0, 20))
			for n in 4:
				await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/%s%d.png" % [args[0], land, i])
		f.free()
		cam.free()
	quit()
