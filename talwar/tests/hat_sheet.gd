extends SceneTree
## Every hat from the side and from three quarters behind. args: folder m|f
func _init() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args()
	var sex: String = a[1]
	root.size = Vector2i(1800, 1450)
	var w := Node3D.new()
	root.add_child(w)
	w.add_child(Field.new())
	Look.apply(root)
	var hats: Array = Array(DirAccess.get_files_at("res://assets/people")).filter(func(f): return f.begins_with("hat_") and f.ends_with(".glb")).map(func(f): return f.trim_prefix("hat_").trim_suffix(".glb"))
	print(hats)
	var n: int = hats.size()
	var cols := 8
	for i in n:
		for turn in 2:
			var r := RandomNumberGenerator.new()
			r.seed = 3
			var o := Own.roll(sex, "rajputs", r)
			o.locks = 0
			o.beard = 0
			var p := Person.new()
			w.add_child(p)
			p.setup({body = "m_jama" if sex == "m" else "f_sari", head = sex + "1", own = o, hat = hats[i], dye = "c9b78f", dye2 = "a3301f"})
			var row := int(i / float(cols)) * 2 + turn
			p.position = Vector3((i % cols - (cols - 1) / 2.0) * 0.42, 1.15 - row * 0.46, row * 0.6)
			p.rotation.y = PI / 2 if turn == 0 else PI * 0.86
			p.start("idle-a")
	var cam := Camera3D.new()
	w.add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 2.75
	cam.position = Vector3(0, 1.5, 9.0)
	for i in 10:
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/hats_%s.png" % [a[0], sex])
	quit()
