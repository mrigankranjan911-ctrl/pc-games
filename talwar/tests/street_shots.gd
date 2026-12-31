extends SceneTree
## Pictures of walking about in town, and a check of the ways in and out. args: folder place...

var game
var dir := "/tmp"


func shot(what: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 2:
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [dir, what])
	RenderingServer.render_loop_enabled = false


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
	c.w.s.money = 5000
	for id in a.slice(1):
		c.w.s.at = id
		var t := Time.get_ticks_msec()
		c._enter(id)
		var st: TownScene = c.street
		print(id, " built in ", Time.get_ticks_msec() - t, " ms, people ", st.crowd.size())
		for i in 40:
			await process_frame
		await shot(id + "_0start")
		var keys := st.crowd.filter(func(p): return p.talk.is_valid() and p.called != "")
		var k := 1
		if OS.get_environment("WIDE") != "":        # the square and the court only
			for v in [["square", Vector3(0, 0, st.town._cross + 16.0), 0.0 + PI], ["court", st.town.spots.court.at + Vector3(4, 0, 16.0), PI + 0.2]]:
				st.me.position = st.town.keep_out(v[1], 0.34)
				st.look = v[2]
				st.me.rotation.y = v[2]
				for i in 25:
					await process_frame
				await shot(id + "_" + v[0])
			c._leave_street()
			await process_frame
			continue
		for p: Person in keys.slice(0, 4) + keys.slice(-1):
			var out := Vector3(sin(p.home_yaw), 0, cos(p.home_yaw))
			st.me.position = st.town.keep_out(p.position + out * 2.4, 0.34)
			var d: Vector3 = p.position - st.me.position
			st.look = atan2(d.x, d.z) + 0.15
			st.me.rotation.y = st.look
			for i in 25:
				await process_frame
			print("  ", p.called, " near: ", st.near.called if st.near else "nobody")
			await shot("%s_%d" % [id, k])
			k += 1
		if st.near:
			st.speak(st.near)
			for i in 5:
				await process_frame
			print("  page open: ", c.open)
			await shot(id + "_page")
			c.close()
		print("  draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " tris ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
		c._leave_street()
		await process_frame
	quit()
