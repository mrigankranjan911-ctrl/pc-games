extends SceneTree
## Pictures of the sea: the map, the harbour and its pages, and a boarding fight. args: <folder> <map|pages|fight>. Needs --fixed-fps 60.
var out := ""
var sc
func shot(n: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [out, n])
	RenderingServer.render_loop_enabled = false
func look_from(at: Vector3, to: Vector3, fov := 60.0) -> void:
	sc.set_process(false)
	sc.set_physics_process(false)
	sc.cam.position = at
	sc.cam.look_at(to)
	sc.cam.fov = fov
func tall(c: Campaign, n: String) -> void:
	await process_frame
	await process_frame
	if c.page.size.y > 716 or c.page.size.x > 1260: print("FAILED: %s is %s" % [n, c.page.size])
	await shot(n)
func _init() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args()
	out = a[0]
	RenderingServer.render_loop_enabled = false
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	if a[1] == "fight":
		game._clear()
		var men := func(u, n): return range(n).map(func(_i): return Army.man(u))
		game.fight({mine = men.call("rajputfoot4", 9) + men.call("firangigun4", 4), theirs = men.call("afghanfoot3", 8) + men.call("rajputfoot2", 5), hero = {hp = 100.0, sword = 3, turban = "c8262c", name = "You", gear = {weapon = "talwar", shield = "steel", coat = "jama", hat = "mughal", head = "m3", horse = "turki"}}, land = "coast", place = "deck", title = "", seed = 5}, func(_r): pass)
		sc = game.scene
		for i in 10: await physics_frame
		await shot("start")
		look_from(Vector3(-30, 11, -24), Vector3(0, 2, 0), 50.0)
		await shot("ships")
		sc.set_process(true)
		sc.set_physics_process(true)
		for i in 200: await physics_frame
		await shot("melee")
		look_from(Vector3(11, 4.5, -2.5), Vector3(-2, 0.8, 1), 60.0)
		await shot("deck")
		quit()
		return
	game.hero = {name = "Veer Singh", sex = "m", age = 23, faith = "H", samaj = "rajputs", home = "surat", past = "trader", face = "-", wild = 1}
	game.begin()
	var c: Campaign = game.campaign
	var w := c.w
	w.s.money = 40000
	if a[1] == "map":
		c._go_out()
		var x := Abroad.buy(w, "ghurab", "surat")
		Abroad.send(w, "surat", "hormuz", 2500, 20, true)
		Abroad.board(w, "surat", "", x)
		w.go(World.data.cities.goa.at, "goa")
		for i in 22: w.step(0.1)
		w.news.clear()
		c.close()
		w.s.parties = w.s.parties.filter(func(p): return p.pos.distance_to(w.s.pos) > 160.0)
		for i in 3: await process_frame
		c.set_process(false)
		for v in [["own", w.s.pos, 2.0], ["west", Vector2(500, 1150), 0.9], ["persia", Vector2(360, 640), 1.5], ["south", Vector2(1500, 2100), 0.9], ["bay", Vector2(1700, 1450), 1.3]]:
			c.map.goal_zoom = v[2]
			c.map.zoom = v[2]
			c.map.follow = false
			c.map.off = (c.map.size / 2.0 - v[1] * v[2]).clamp(c.map.size - c.map.SIZE * v[2], Vector2.ZERO)
			for p in w.s.parties:
				if v[0] != "own" and (p.get("sea", false) or p.has("far")): p.van = -1      # show everybody, for once
			await process_frame
			await shot(v[0])
		quit()
		return
	w.s.at = "surat"
	AbroadPages.harbour(c, "surat", c.close)
	await tall(c, "harbour")
	AbroadPages.yard(c, "surat", c.close)
	await tall(c, "yard")
	var x := Abroad.buy(w, "ghurab", "surat")
	AbroadPages.vessel(c, x.id, c.close)
	await tall(c, "vessel")
	AbroadPages.passage(c, "surat", c.close)
	await tall(c, "passage")
	AbroadPages.markets(c, "surat", c.close)
	await tall(c, "markets")
	AbroadPages.send(c, "surat", "hormuz", 2500, 20, true, true, 0, c.close)
	await tall(c, "send")
	Abroad.send(w, "surat", "hormuz", 2500, 20, true)
	Abroad.send(w, "surat", "isfahan", 2500, 20, true)
	EstatePages.home(c, c.close)
	await tall(c, "estate")
	c._market("surat")
	await tall(c, "market")
	c._city_menu("surat")
	await tall(c, "city")
	var p := Abroad.stranger(w, "isfahan")
	c.meet(p.id)
	await tall(c, "caravan")
	Abroad.board(w, "surat", "", x)
	w.s.powder = 5
	p = Abroad.pirates(w)
	while p.is_empty(): p = Abroad.pirates(w)
	c.meet(p.id)
	await tall(c, "pirates")
	quit()
