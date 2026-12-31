extends SceneTree
## The rooms with people in them, as the player sees them. args: folder kind city...
func _init() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args()
	var app = load("res://main.tscn").instantiate()
	root.add_child(app)
	app.hero = {name = "Test", sex = "m", age = 23, faith = "H", samaj = "rajputs", home = "delhi", past = "soldier", face = "-", wild = 1}
	app.begin()
	Look.hold = true
	var c = app.campaign
	c.w.s.money = 5000
	for id in a.slice(2):
		c.w.s.at = id
		c._enter(id)
		for i in 3: await process_frame
		var st = c.street
		st.go_in(a[1])
		var L: float = st.town.half.y
		var views := [[Vector3(0.5, 0, -L + 3.4), 0.0], [Vector3(-0.8, 0, 2.6), 0.12], [Vector3(0.5, 0, 6.0), 0.12]] if a[1] == "court" else [[Vector3(0.6, 0, -L + 3.0), 0.12], [Vector3(1.0, 0, -1.4), -0.9], [Vector3(1.8, 0, 4.6), 0.0]]
		for i in views.size():
			st.me.position = views[i][0]
			st.look = views[i][1]
			for k in 14: await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/%s_%s_%d.png" % [a[0], id, a[1], i])
		for p in st.crowd.duplicate():      # talk to everybody
			if p.talk.is_valid():
				st.speak(p)
				await process_frame
				c.close()
		await process_frame
		st.go_out()
		for k in 6: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s_%s_9.png" % [a[0], id, a[1]])
		print("people inside ok ", id)
		st.go_in("inn")
		c._leave_street()
		await process_frame
	quit()
