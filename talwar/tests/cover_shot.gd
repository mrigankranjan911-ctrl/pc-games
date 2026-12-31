extends SceneTree
## The page you see while a place opens. args: folder
func _init() -> void:
	await process_frame
	var app = load("res://main.tscn").instantiate()
	root.add_child(app)
	for i in 3: await process_frame
	var n := 0
	for k in [["The gates of Agra", World.data.cities.agra.pic if World.data.cities.has("agra") else "road"], ["The tents go up", "camp_night"]]:
		app.cover(k[0], k[1])
		for i in 3: await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/cover%d.png" % [OS.get_cmdline_user_args()[0], n])
		n += 1
		app.uncover()
		await process_frame
	quit()
