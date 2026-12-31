extends SceneTree
## What each town costs to draw from its gate and its square, and how long it takes to open. Run with a screen. Args: cities
func _init() -> void:
	await process_frame
	var app = load("res://main.tscn").instantiate()
	root.add_child(app)
	root.size = Vector2i(640, 360)
	app.hero = {name = "Test", sex = "m", age = 23, faith = "H", samaj = "rajputs", home = "delhi", past = "soldier", face = "-", wild = 1}
	app.begin()
	Look.hold = true
	for id in OS.get_cmdline_user_args():
		var t := Time.get_ticks_msec()
		app.campaign.w.s.at = id
		app.campaign._enter(id)
		await process_frame
		var ms := Time.get_ticks_msec() - t
		var most := 0.0
		var calls := 0.0
		var st = app.campaign.street
		for z in [st.me.position.z, st.town._cross + 14.0]:
			st.me.position = Vector3(0, 0, z)
			for i in 3:
				await RenderingServer.frame_post_draw
			most = maxf(most, Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
			calls = maxf(calls, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		print("COST %s: opens in %d ms, %.0f thousand triangles, %d draws, %d people" % [id, ms, most / 1000.0, calls, st.crowd.size()])
		app.campaign._go_out()
		await process_frame
	quit()
