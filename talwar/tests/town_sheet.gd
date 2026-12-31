extends SceneTree
## Four looks at each town: from the air, the two big buildings, and the palace. args: folder place...

func _init() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args()
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	RenderingServer.render_loop_enabled = false
	game.hero = {name = "Veer Singh", sex = "m", age = 23, faith = "H", samaj = "rajputs", home = "delhi", past = "soldier", face = "-", wild = 1}
	game.begin()
	var c: Campaign = game.campaign
	for id in a.slice(1):
		c.w.s.at = id
		c._enter(id)
		var st: TownScene = c.street
		for i in 3:
			await process_frame
		st.set_process(false)
		st.layer.hide()
		game.ui.hide()
		st.set_physics_process(false)
		var t := st.town
		var x: float = t._cross
		var views := [[Vector3(26, 34, -t.half.y - 12), Vector3(-4, 0, 12)]]
		if World.data.cities.has(id):
			views += [[Vector3(-t.half.x + 24, 3.2, x - 4), Vector3(-t.half.x + 17, 5.5, x + 17)], [Vector3(t.half.x - 34, 3.2, x - 3), Vector3(t.half.x - 14, 5, x - 15)], [Vector3(3, 3.0, t.half.y - 37), Vector3(0, 7, t.half.y - 10)]]
		else:
			views = [[Vector3(14, 11, -t.half.y - 4), Vector3(0, 1, 4)], [Vector3(5, 2.2, -12), Vector3(-4, 1.5, 6)]]
		for i in views.size():
			var cam := Camera3D.new()
			st.add_child(cam)
			cam.fov = 62
			cam.look_at_from_position(views[i][0], views[i][1])
			cam.make_current()
			RenderingServer.render_loop_enabled = true
			for k in 2:
				await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/%s_v%d.png" % [a[0], id, i])
			RenderingServer.render_loop_enabled = false
		print(id, " solids ", t.M.solids.size())
		c._leave_street()
		await process_frame
	quit()
