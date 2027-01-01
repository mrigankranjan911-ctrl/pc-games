extends SceneTree
## Four faces from very near: two women, two men, from the front and from three quarters. args: folder name [seed]
func _init() -> void:
	await process_frame
	RenderingServer.render_loop_enabled = false
	var a := OS.get_cmdline_user_args()
	root.size = Vector2i(1800, 1160)
	var w := Node3D.new()
	root.add_child(w)
	w.add_child(Field.new())
	Look.apply(root)
	for i in 4:
		for turn in 2:
			var sex: String = "ffmm"[i]
			var r := RandomNumberGenerator.new()
			r.seed = (int(a[2]) if a.size() > 2 else 3) + i * 7
			var o := Own.roll(sex, ["rajputs", "afghans", "marathas", "brahmins"][i], r)
			o.locks = [2, 0, 1, 13][i]
			o.beard = [0, 0, 1, 3][i]
			o.mark = [["bindi", "kajal"], ["kajal"], [], []][i]
			var p := Person.new()
			w.add_child(p)
			p.setup({body = "m_jama" if sex == "m" else "f_sari", head = sex + "1", own = o, hat = "", dye = "c9b78f", dye2 = "a3301f"})
			p.position = Vector3((i - 1.5) * 0.30, (0.02 if sex == "f" else 0.0) - turn * 0.335, turn * 0.8)
			p.rotation.y = [0.0, 0.75][turn] + 0.05
			p.start("idle-a")
	var cam := Camera3D.new()
	w.add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 1.2 * 1160.0 / 1800.0
	cam.position = Vector3(0, 1.49, 7)
	for i in 6:
		await process_frame
	RenderingServer.render_loop_enabled = true
	for i in 8:
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [a[0], a[1]])
	quit()
