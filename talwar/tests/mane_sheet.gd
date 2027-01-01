extends SceneTree
## The ready-made hair, each piece by itself: from the side, from the front and from behind. args: folder m|f [first] [how many]
func _init() -> void:
	await process_frame
	RenderingServer.render_loop_enabled = false
	var a := OS.get_cmdline_user_args()
	var sex: String = a[1]
	root.size = Vector2i(1800, 1080)
	var w := Node3D.new()
	root.add_child(w)
	w.add_child(Field.new())
	Look.apply(root)
	var all: Array = Own.MANES[sex].keys().slice(int(a[2]), int(a[2]) + int(a[3]))
	for i in all.size():
		for turn in 3:
			var r := RandomNumberGenerator.new()
			r.seed = 3
			var o := Own.roll(sex, "rajputs", r)
			o.locks = 0
			o.beard = 0
			o.hair = [0, 1, 2, 5][i % 4]
			var p := Person.new()
			w.add_child(p)
			p.setup({body = "m_jama" if sex == "m" else "f_sari", head = sex + "1", own = o, hat = "", dye = "c9b78f", dye2 = "a3301f"})
			for q: Node in p.find_children("*", "MeshInstance3D", true, false):
				if str(q.name).begins_with("Hair") or str(q.name).begins_with("Mane"):
					q.visible = str(q.name) == all[i]
			p.position = Vector3((i - (all.size() - 1) / 2.0) * 0.40, 0.42 - turn * 0.42, turn * 0.7)
			p.rotation.y = [PI / 2, 0.45, PI * 0.86][turn]
			p.start("idle-a")
	var cam := Camera3D.new()
	w.add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 1.44
	cam.position = Vector3(0, 1.48, 7)
	for i in 6:
		await process_frame
	RenderingServer.render_loop_enabled = true
	for i in 6:
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/mane_%s%s.png" % [a[0], sex, a[2]])
	quit()
