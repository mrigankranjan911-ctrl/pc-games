extends SceneTree
func _init() -> void:
	await process_frame
	var app = load("res://main.tscn").instantiate()
	root.add_child(app)
	var a := OS.get_cmdline_user_args()
	print("STATE fell='%s' bad=%d rich=%s" % [Guard.fell, Guard.bad, Look.rich()])
	if a[0] == "die":
		app.hero = {name = "Test", sex = "m", age = 23, faith = "H", samaj = "rajputs", home = "delhi", past = "soldier", face = "-", wild = 1}
		app.begin()
		app.campaign.w.s.money = 7777
		app.campaign.w.s.at = "delhi"
		app.campaign._enter("delhi")
		await process_frame
		OS.crash("on purpose") if a.size() > 1 else OS.kill(OS.get_process_id())
	else:
		for i in 6: await process_frame
		if DisplayServer.get_name() != "headless":
			root.get_texture().get_image().save_png("/tmp/fell.png")
		app._load_game()
		print("STATE money ", app.campaign.w.s.money, " at ", app.campaign.w.s.at)
		app.title()
		app.queue_free()
		await process_frame
		print("STATE mark left: ", FileAccess.file_exists(Guard.MARK))
		quit()
