extends SceneTree
## How long the slow things take to open, and which part of each is slow. args: place...
func ms(what: String, f: Callable) -> Variant:
	var t := Time.get_ticks_usec()
	var r = f.call()
	print("%8.0f ms  %s" % [(Time.get_ticks_usec() - t) / 1000.0, what])
	return r

func _init() -> void:
	await process_frame
	var app = ms("main scene", func(): return load("res://main.tscn").instantiate())
	ms("title", func(): root.add_child(app))
	var t0 := Time.get_ticks_msec()
	while not app.fetched: await process_frame
	print("everything fetched after %d ms of title" % (Time.get_ticks_msec() - t0))
	while root.find_children("*", "Warm", true, false).size() or app.find_children("*", "SubViewport", true, false).size(): await process_frame
	print("and warmed after %d ms" % (Time.get_ticks_msec() - t0))
	ms("new hero page", func(): app._new_hero())
	await process_frame
	Story.roll(app.hero)
	ms("begin (world, map, city page)", func(): app.begin())
	await process_frame
	var c: Campaign = app.campaign
	for id in Array(OS.get_cmdline_user_args()).filter(func(x): return not x.begins_with("--")):
		c.w.s.at = id
		c.w.s.pos = World.data.cities[id].at if World.data.cities.has(id) else World.data.villages[id].at
		var worst := 0
		t0 = Time.get_ticks_msec()
		var last := Time.get_ticks_usec()
		while not Depot.ready(id):      # as if you were reading the city's page
			await process_frame
			worst = maxi(worst, Time.get_ticks_usec() - last)
			last = Time.get_ticks_usec()
		print("%8d ms  built behind the page, longest wait for a frame %d ms" % [Time.get_ticks_msec() - t0, worst / 1000])
		ms("enter " + id, func(): c._enter(id))
		ms("  first frame", func(): RenderingServer.force_draw())
		await process_frame
		if World.data.cities.has(id):
			ms("  court", func(): c.street.go_in("court"))
			await process_frame
			ms("  out", func(): c.street.go_out())
			await process_frame
			ms("  inn", func(): c.street.go_in("inn"))
			await process_frame
			ms("  out", func(): c.street.go_out())
			await process_frame
		ms("leave", func(): c._go_out())
		await process_frame
		await process_frame
	Depot.clear()
	c.w.add_men("rajput", 1, 8)
	for place in ["city", "plains", "village"]:
		c.fight = {why = "ambush", men = 10, q = 1.0}
		ms("battle in " + place, func(): c._battle(c.w.their_line("rajput", 10, 1.0), place, "Go"))
		for i in 3: await process_frame
		app._end_battle()
		await process_frame
	quit()
