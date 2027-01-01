extends SceneTree
## Do people look alike? args: folder heads|rolled m|f : every ready-made head, or eighteen people made by chance
func _init() -> void:
	await process_frame
	RenderingServer.render_loop_enabled = false      # needs --fixed-fps
	var a := OS.get_cmdline_user_args()
	root.size = Vector2i(1800, 1160)
	var w := Node3D.new()
	root.add_child(w)
	w.add_child(Field.new())
	Look.apply(root)
	var heads := People.FACES.keys().filter(func(k): return str(k)[0] == a[2])
	var n: int = heads.size() if a[1] == "heads" else 18
	var wide := ceili(n / 3.0)
	for i in n:
		var l := {body = "m_jama" if a[2] == "m" else "f_sari", head = str(heads[i]) if a[1] == "heads" else a[2] + "1", hat = "", dye = "c9b78f", dye2 = "a3301f"}
		if a[1] != "heads":
			var r := RandomNumberGenerator.new()
			r.seed = 100 + i
			l.own = Own.roll(a[2], ["rajputs", "afghans", "marathas", "brahmins", "turks", "forest"][i % 6], r)
		var p := Person.new()
		w.add_child(p)
		p.setup(l)
		p.position = Vector3((i % wide - (wide - 1) / 2.0) * 0.33, 0.36 - (i / wide) * 0.345, (i / wide) * 0.8)
		p.rotation.y = 0.3
		p.start("idle-a")
	var cam := Camera3D.new()
	w.add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = maxf(wide * 0.35 * 1160.0 / 1800.0, 1.1)
	cam.position = Vector3(0, 1.55, 7)
	for i in 6:
		await process_frame
	RenderingServer.render_loop_enabled = true
	for i in 6:
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s_%s.png" % [a[0], a[1], a[2]])
	quit()
