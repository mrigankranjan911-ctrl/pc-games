extends "res://tests/campaign_shots.gd"
## The pages of every kingdom's story. Args: a folder for pictures, or "all" to open every page without pictures.

func _init() -> void:
	await process_frame
	dir = OS.get_cmdline_user_args()[0]
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	if dir != "all":
		RenderingServer.render_loop_enabled = false
		game._new_hero()
		game.hero.home = "calicut"
		game.creator._portrait()
		game.creator.show_page(0)
		await shot("creator")
	var tall := 0.0
	var worst := ""
	for r: String in (World.data.realms.keys() if dir == "all" else ["mewar"]):
		var cap_: String = World.data.realms[r].capital
		game.hero = {name = "Veer Singh", sex = "m", age = 23, faith = "H", samaj = "rajputs", home = cap_, past = "soldier", face = "-", wild = 1}
		game.begin()
		var c: Campaign = game.campaign
		var w := c.w
		w.s.renown = 500.0
		w.s.money = 9000
		var ruler := w.ruler_of(r)
		w.s.lords[ruler].party = -1
		w.join(r, 2)
		c._court(cap_)
		if dir != "all": await shot("court")
		var back := c._court.bind(cap_)
		for i in 4:
			w.s.day += 6
			c.lord(ruler, back)
			if dir != "all" and i == 0: await shot("lord")
			CrownPages.task(c, r, back)
			if dir != "all" and i == 0: await shot("task")
			Crowns.take(w, r)
			c._journal()
			if dir != "all" and i == 0: await shot("journal")
			var t := Crowns.next_task(w, r)
			if t.what[0] == "fight":
				check_(CrownPages.arrive(c, t.what[1]))
				if dir != "all": await shot("fight")
			CrownPages.outcome(c, r, c.close)
			for n in 3: await process_frame
			var h: float = c.host.get_combined_minimum_size().y if c.get("host") else 0.0
			if h > tall:
				tall = h
				worst = "%s %d" % [r, i + 1]
			if dir != "all" and i in [0, 3]: await shot("outcome%d" % i)
			Crowns.choose(w, r, t.picks[0])
		w.s.lords[ruler].rel = 80
		c.lord(ruler, back)
		if dir != "all": await shot("lord_after")
		CrownPages.heir(c, r)
		if dir != "all": await shot("heir")
		CrownPages.coup_page(c, r, back)
		if dir != "all": await shot("coup")
		Crowns.heir(w, r)
		c._city_menu(cap_)
		if dir != "all": await shot("city")
		if r != "dara":
			CrownPages.throne(c, r)
			if dir != "all": await shot("throne")
			Crowns.crown(w, r)
			c._tell(Crowns.title(w, r), c._scene(CrownPages.pic_of(r, true), 300), Crowns.thrones[r].rite, c.close)
			if dir != "all": await shot("crowned")
			CrownPages.throne(c, r)
		c._court(cap_)
		c._journal()
		c._kingdoms()
		if dir != "all": await shot("kingdoms")
	print("PAGES DONE, tallest %d at %s" % [tall, worst])
	quit()


func check_(ok: bool) -> void:
	if not ok:
		printerr("FAILED: the fight didn't start")
