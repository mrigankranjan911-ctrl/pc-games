extends SceneTree
func _init() -> void:
	go.call_deferred()
func go() -> void:
	var a := OS.get_cmdline_user_args()
	var app: Node = load("res://main.tscn").instantiate()
	root.add_child(app)
	for i in 30: await process_frame
	app._practice()
	for i in 20: await process_frame
	root.get_texture().get_image().save_png(a[0] + "/practice.png")
	app.practice.merge({size = 1, kit = 6, guns = 1, rain = 1}, true)
	app.start_practice()
	RenderingServer.render_loop_enabled = false      # needs --fixed-fps
	for i in 420: await process_frame
	RenderingServer.render_loop_enabled = true
	for i in 6: await process_frame
	root.get_texture().get_image().save_png(a[0] + "/fight.png")
	print("ALL DONE")
	quit()
