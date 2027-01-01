extends SceneTree
## Painted people above, the same people in three dimensions below. args: folder name painting...
func _init() -> void:
	await process_frame
	RenderingServer.render_loop_enabled = false
	var a := OS.get_cmdline_user_args()
	root.size = Vector2i(1800, 1000)
	var w := Node3D.new()
	root.add_child(w)
	w.add_child(Field.new())
	var board := MeshInstance3D.new()      # a plain board behind them
	board.mesh = BoxMesh.new()
	board.mesh.size = Vector3(8, 8, 0.1)
	board.mesh.material = StandardMaterial3D.new()
	board.mesh.material.albedo_color = Color(0.30, 0.27, 0.24)
	board.position.z = -0.8
	board.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	w.add_child(board)
	Look.apply(root)
	var ids := a.slice(2)
	var see := root.get_visible_rect().size
	var t0 := Time.get_ticks_usec()
	for i in ids.size():
		var lady := ResourceLoader.exists("res://assets/women/%s_t.jpg" % ids[i])
		var p := Person.new()
		w.add_child(p)
		p.setup(Faces.look(ids[i], "f" if lady else "m"))
		p.position = Vector3((i - (ids.size() - 1) / 2.0) * 0.46, 0, 0)
		p.rotation.y = 0.25
		p.start("idle-a")
		var r := TextureRect.new()
		r.texture = load("res://assets/%s.jpg" % ("women/%s_t" % ids[i] if lady else "men/" + ids[i]))
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		r.clip_contents = true
		r.position = Vector2(see.x / ids.size() * i, 0)
		r.size = Vector2(see.x / ids.size() - 4, see.y * 0.5)
		root.add_child(r)
	print("made %d in %d ms" % [ids.size(), (Time.get_ticks_usec() - t0) / 1000])
	var cam := Camera3D.new()
	w.add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 0.46 * ids.size() * 1000.0 / 1800.0
	cam.position = Vector3(0, 1.64 + cam.size * 0.25, 7)
	for i in 6:
		await process_frame
	RenderingServer.render_loop_enabled = true
	for i in 6:
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [a[0], a[1]])
	quit()
