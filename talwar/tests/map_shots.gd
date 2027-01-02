extends SceneTree
## Pictures of the map, near and far: /tmp/fp.sh folder map_shots

func _init() -> void:
	await process_frame
	var dir: String = OS.get_cmdline_user_args()[0]
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.hero = {name = "Veer Singh", sex = "m", age = 23, faith = "H", samaj = "rajputs", home = "delhi", past = "soldier", face = "-", wild = 1}
	game.begin()
	var c: Campaign = game.campaign
	var w := c.w
	c._go_out()
	var n := 0
	for v: Array in [["delhi", 1.7, ""], ["srinagar", 2.2, "srinagar"], ["burhanpur", 0.72, ""], ["patna", 3.4, "dhaka"], ["rajgad", 2.0, "golconda"]]:
		w.s.pos = World.data.cities[v[0]].at + Vector2(0, 8)
		w.s.path = []
		if v[2] != "":
			w.s.pos = World.data.cities[{srinagar = "lahore", dhaka = "patna", golconda = "goa"}[v[2]]].at
			w.go(World.data.cities[v[2]].at, v[2])
		c.map.goal_zoom = v[1]
		c.map.zoom = v[1]
		c.map.follow = false
		c.map.off = c.map.size / 2.0 - World.data.cities[v[0]].at * v[1]
		for i in 4:
			c.map.follow = false
			await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/map%d.png" % [dir, n])
		n += 1
	quit()
