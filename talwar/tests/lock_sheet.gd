extends SceneTree
## Hairstyles by number from the front, three quarters, the side and behind. args: folder name sex hair hat number...
func _init() -> void:
	await process_frame
	RenderingServer.render_loop_enabled = false
	var a := OS.get_cmdline_user_args()
	root.size = Vector2i(1800, 1300)
	var w := Node3D.new()
	root.add_child(w)
	w.add_child(Field.new())
	Look.apply(root)
	var n := a.size() - 5
	for i in n:
		for turn in 3:
			var r := RandomNumberGenerator.new()
			r.seed = 11 + i
			var o := Own.roll(a[2], "rajputs", r)
			o.locks = int(a[5 + i])
			o.hair = int(a[3])
			o.beard = 0
			var p := Person.new()
			w.add_child(p)
			p.setup({body = "m_jama" if a[2] == "m" else "f_sari", head = a[2] + "1", own = o, hat = "" if a[4] == "-" else a[4], dye = "c9b78f", dye2 = "a3301f"})
			p.position = Vector3((i - (n - 1) / 2.0) * 0.36, 0.20 - turn * 0.335, turn * 0.8)
			p.rotation.y = [0.05, 1.15, 2.7][turn]
			p.start("idle-a")
	var cam := Camera3D.new()
	w.add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 0.36 * n * 1300.0 / 1800.0
	cam.position = Vector3(0, 1.47, 7)
	for i in 6:
		await process_frame
	RenderingServer.render_loop_enabled = true
	for i in 8:
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [a[0], a[1]])
	quit()
