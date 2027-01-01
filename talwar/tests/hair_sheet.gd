extends SceneTree
## Every hairstyle from the side, from the front and from behind. args: folder m|f [first] [how many] [hat]
func _init() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args()
	var sex: String = a[1]
	root.size = Vector2i(1800, 1080)
	var w := Node3D.new()
	root.add_child(w)
	w.add_child(Field.new())
	Look.apply(root)
	var first := int(a[2]) if a.size() > 2 else 0
	var n: int = int(a[3]) if a.size() > 3 else Own.LOCKS[sex].size()
	for i in n:
		for turn in 3:
			var r := RandomNumberGenerator.new()
			r.seed = 3
			var o := Own.roll(sex, "rajputs", r)
			o.locks = first + i
			o.hair = int(OS.get_environment("HAIR")) if OS.has_environment("HAIR") else o.hair
			o.beard = 0
			var p := Person.new()
			w.add_child(p)
			p.setup({body = "m_jama" if sex == "m" else "f_sari", head = sex + "1", own = o, hat = a[4] if a.size() > 4 else "", dye = "c9b78f", dye2 = "a3301f"})
			p.position = Vector3((i - (n - 1) / 2.0) * 0.40, 0.42 - turn * 0.42, turn * 0.7)
			p.rotation.y = [PI / 2, 0.45, PI * 0.86][turn]
			p.start("idle-a")
	var cam := Camera3D.new()
	w.add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 1.44
	cam.position = Vector3(0, 1.48, 7)
	for i in 10:
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/hair_%s%d%s.png" % [a[0], sex, first, "_" + a[4] if a.size() > 4 else ""])
	quit()
