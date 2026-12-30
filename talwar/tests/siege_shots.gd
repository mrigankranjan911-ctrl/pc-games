extends SceneTree
## Pictures of a siege: -- folder city prep
var game

func _init() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args()
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	RenderingServer.render_loop_enabled = false
	game.hero = {name = "Veer Singh", sex = "m", age = 23, faith = "H", samaj = "rajputs", home = "delhi", past = "soldier", face = "-", wild = 1}
	game.begin()
	var c: Campaign = game.campaign
	c.w.add_men("rajput", 2, 60)
	c.w.s.at = a[1]
	c.w.s.cities[a[1]].garrison = 70
	game.bot = true
	c.storm(a[1], a[2])
	var t := Time.get_ticks_usec()
	for i in 9:
		for n in (90 if i == 0 else 330):
			if game.scene == null: break
			await process_frame
		if game.scene == null: break
		RenderingServer.render_loop_enabled = true
		for n in 2:
			await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%02d.png" % [a[0], i])
		RenderingServer.render_loop_enabled = false
		var b: Battle = game.scene.battle
		print("%.0f s, gate %.0f, %d v %d, draws %d, tris %d" % [b.time, b.fort.door, b.count(0), b.count(1), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	quit()
