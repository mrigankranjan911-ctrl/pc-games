extends SceneTree
## Five clean pictures of a place, for judging how it looks. args: folder place...   env ONLY = comma list of pictures

var game
var dir := "/tmp"


func _init() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args()
	dir = a[0]
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	RenderingServer.render_loop_enabled = false
	game.hero = {name = "Veer Singh", sex = "m", age = 23, faith = "H", samaj = "rajputs", home = "delhi", past = "soldier", face = "-", wild = 1}
	game.begin()
	var c: Campaign = game.campaign
	var only := OS.get_environment("ONLY").split(",", false)
	for id in a.slice(1):
		c.w.s.at = id
		c._enter(id)
		var st: TownScene = c.street
		for i in 60:
			await process_frame
		var t := st.town
		var views := {}
		if t.is_city:
			var z := -t.half.y + 15.0 + 4.6 * 2.5
			var x := t.street * (1.0 if t.flip > 0.0 else -1.0)
			views = {street = [Vector3(1.2, 1.9, -t.half.y + 7.0), Vector3(0, 1.9, 10)], shop = [Vector3(x - signf(x) * 5.2, 1.7, z - 2.0), Vector3(x, 1.5, z)],
				wall = [Vector3(x - signf(x) * 2.6, 1.7, -t.half.y + 9.0), Vector3(x + signf(x) * 1.0, 1.9, -t.half.y + 19.0)],
				square = [Vector3(-3.5, 2.2, t._cross + 17.0), Vector3(3, 2.5, t._cross - 4.0)], lane = [Vector3(signf(x) * (t.street + 8.9), 1.8, -t.half.y + 10.0), Vector3(signf(x) * (t.street + 8.9), 2.2, 10)], court = [t.spots.court.at + Vector3(5, 2.0, -16.0), t.spots.court.at + Vector3(0, 4, 8)]}
		else:
			views = {street = [t.start + Vector3(0, 2.0, -4), Vector3(0, 1.6, 4)], hut = [Vector3(8, 1.8, -6), Vector3(17, 1.4, -9)], square = [Vector3(2, 2.0, -9), Vector3(-5, 1.8, 5)], cows = [Vector3(10.6, 1.7, 3.6), Vector3(7.2, 0.8, 6.6)], yard = [Vector3(-7, 1.9, -5), Vector3(-15.5, 1.2, -4)]}
		for v: String in views:
			if not only.is_empty() and v not in only:
				continue
			st.set_process(false)
			st.set_physics_process(false)
			st.layer.visible = false
			c.visible = false
			st.cam.global_position = views[v][0]
			st.cam.look_at(views[v][1])
			RenderingServer.render_loop_enabled = true
			for i in 2:
				await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/%s_%s.png" % [dir, id, v])
			RenderingServer.render_loop_enabled = false
			await process_frame
		c._leave_street()
		await process_frame
	quit()
