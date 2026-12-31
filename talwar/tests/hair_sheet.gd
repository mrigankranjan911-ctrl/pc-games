extends SceneTree
## Every hairstyle, from the side and from behind. args: folder m|f
func _init() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args()
	var sex: String = a[1]
	root.size = Vector2i(1750, 1000)
	var w := Node3D.new()
	root.add_child(w)
	w.add_child(Field.new())
	Look.apply(root)
	var n: int = Own.LOCKS[sex].size()
	for i in n * 2:
		var r := RandomNumberGenerator.new()
		r.seed = 3 + i % n
		var o := Own.roll(sex, "rajputs", r)
		o.locks = i % n
		var p := Person.new()
		w.add_child(p)
		p.setup({body = "m_jama" if sex == "m" else "f_sari", head = sex + "1", own = o, hat = "", dye = "c9b78f", dye2 = "a3301f"})
		p.position = Vector3((i % n - (n - 1) / 2.0) * 0.62, 0 if i < n else -0.75, 0.0 if i < n else 0.6)
		p.rotation.y = 0.55 if i < n else 2.7
		p.start("idle-a")
	var cam := Camera3D.new()
	w.add_child(cam)
	cam.fov = 26
	cam.position = Vector3(0, 1.32, 5.4)
	cam.look_at(Vector3(0, 1.25, 0))
	for i in 10:
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/hair_%s.png" % [a[0], sex])
	quit()
