extends SceneTree
## The creator with some of the hairstyles picked. args: folder
func _init() -> void:
	await process_frame
	var out: String = OS.get_cmdline_user_args()[0]
	seed(5)
	var app = load("res://main.tscn").instantiate()
	root.add_child(app)
	await process_frame
	app._new_hero()
	for s in [["m", 2, 0.0], ["m", 3, 2.4], ["m", 13, 0.0], ["f", 1, 2.4], ["f", 2, 0.0], ["f", 3, 2.4]]:
		app.hero.sex = s[0]
		app.hero.own = Own.roll(s[0], "rajputs", app.creator.rng)
		app.hero.own.locks = s[1]
		app.hero.hat = "none"
		app.creator._portrait()
		app.creator.show_page(1)
		for i in 14: await process_frame
		if s[2]:
			app.creator.studio.live = false
			app.creator.studio.who.rotation.y = s[2]
			for i in 3: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s%d.png" % [out, s[0], s[1]])
	quit()
