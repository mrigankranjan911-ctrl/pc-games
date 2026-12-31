extends SceneTree
## Arrows and the streaks they leave. args: folder
func _init() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args()
	var app = load("res://main.tscn").instantiate()
	root.add_child(app)
	await process_frame
	var men := func(c, n): return range(n).map(func(_i): return World.soldier(c, 2))
	app._clear()
	app.fight({mine = men.call("rajput", 7), theirs = men.call("afghan", 8), hero = {hp = 100.0, sword = 3, turban = "c8262c", name = "You", gear = {weapon = "talwar", side = "bow", coat = "jama", hat = "rajput"}}, colours = [Color("c8262c"), Color("2f6f5a")], land = "plains", place = "", seed = 4, title = "Arrows"}, func(_r): pass)
	var sc = app.scene
	for i in 10: await process_frame
	var b: Battle = sc.battle
	var n := 0
	for i in 40:
		if i in [4, 10, 16, 22]:
			for f in b.fighters:
				if randf() < 0.45 or f.is_player:
					var way := Vector3(randf_range(-0.12, 0.12), 0.14, 1.0 if f.team == b.player.team else -1.0)
					if f.is_player: way = Vector3(sin(f.yaw), 0.05, cos(f.yaw)) if true else way
					n += 1
					b.arrows.append({pos = Vector3(f.pos.x, 1.5, f.pos.z), vel = way.normalized() * 46.0 * (1.0 if f.is_player else 1.0), by = f, hurt = 10.0, life = 5.0, id = randi()})
		await process_frame
		if i in [13, 26]:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/arrows_%d.png" % [a[0], i])
	quit()
