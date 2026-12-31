extends SceneTree
## how long a frame of street costs the processor, without drawing, and what's sent to the card
func _init() -> void:
	await process_frame
	var app = load("res://main.tscn").instantiate()
	root.add_child(app)
	root.size = Vector2i(320, 180)
	app.hero = {name = "Test", sex = "m", age = 23, faith = "H", samaj = "rajputs", home = "delhi", past = "soldier", face = "-", wild = 1}
	app.begin()
	Look.hold = true
	Look.step = 3
	for id in OS.get_cmdline_user_args():
		app.campaign.w.s.at = id
		var t := Time.get_ticks_msec()
		app.campaign._enter(id)
		await process_frame
		var ms := Time.get_ticks_msec() - t
		var st = app.campaign.street
		var most := 0.0; var calls := 0.0
		for z in [st.me.position.z, st.town._cross + 14.0]:
			st.me.position = Vector3(3.4, 0, z)
			for i in 4: await RenderingServer.frame_post_draw
			most = maxf(most, Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
			calls = maxf(calls, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		RenderingServer.render_loop_enabled = false
		for i in 20: await process_frame
		t = Time.get_ticks_usec()
		for i in 200: await process_frame
		var us := (Time.get_ticks_usec() - t) / 200.0
		print("COST %s: opens in %d ms, processor %.2f ms a frame, %.0f thousand triangles, %d draws, %d people" % [id, ms, us / 1000.0, most / 1000.0, calls, st.crowd.size()])
		RenderingServer.render_loop_enabled = true
		app.campaign._go_out()
		await process_frame
	quit()
