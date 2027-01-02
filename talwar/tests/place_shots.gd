extends SceneTree
## Streets without people, quickly. args: folder place... ; env VIEWS = names to keep

func _init() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args()
	RenderingServer.render_loop_enabled = false
	Look.level = 1
	World.load_data()
	for id in a.slice(1):
		var t := Town.new()
		t.id = id
		t.seed_ = absi(hash(id)) % 99991
		if World.data.cities.has(id):
			t.land = World.data.cities[id].land
			t.size = float(World.data.cities[id].people)
		else:
			t.is_city = false
			t.of_city = World.data.villages[id].city
			t.land = World.data.cities[t.of_city].land
		var t0 := Time.get_ticks_msec()
		root.add_child(t)
		print(id, " built in ", Time.get_ticks_msec() - t0, " ms")
		var x: float = t._cross
		var h := t.half
		var views := {street = [Vector3(1.5, 1.75, -h.y + 14), Vector3(-1.5, 2.6, 0)], shop = [Vector3(-t.street + 5.5, 1.7, -h.y + 21), Vector3(-t.street - 0.5, 1.9, -h.y + 25)], square = [Vector3(3, 2.0, x - 17), Vector3(-6, 4, x + 10)], lane = [Vector3(t.street + 7.1 + 1.6, 1.7, -h.y + 12), Vector3(t.street + 7.1 + 1.9, 2.2, 0)], palace = [Vector3(3, 2.4, h.y - 42), Vector3(0, 7, h.y - 10)], air = [Vector3(26, 30, -h.y - 8), Vector3(-4, 0, 12)], big_a = [Vector3(-h.x + 26, 3.0, x - 3), Vector3(-h.x + 17, 5.5, x + 17)], big_b = [Vector3(h.x - 32, 3.0, x + 1), Vector3(h.x - 14, 5, x - 15)], inn = [Vector3(h.x - 14, 1.8, x + 6), Vector3(h.x - 19, 2, x + 24)]}
		if not t.is_city:
			views = {air = [Vector3(14, 11, -h.y - 4), Vector3(0, 1, 4)], street = [Vector3(5, 1.9, -12), Vector3(-4, 1.5, 6)], shrine = [Vector3(-9, 2.2, -7), Vector3(-15, 1.8, -13)], in_ = [t.start + Vector3(0, 1.8, 0), Vector3(0, 1.5, 6)]}
		var only := OS.get_environment("VIEWS")
		for v: String in views:
			if only != "" and not v in only.split(" "):
				continue
			var cam := Camera3D.new()
			t.add_child(cam)
			cam.fov = 64
			cam.look_at_from_position(views[v][0], views[v][1])
			cam.make_current()
			RenderingServer.render_loop_enabled = true
			for k in 3:
				await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/%s_%s.png" % [a[0], id, v])
			RenderingServer.render_loop_enabled = false
		t.queue_free()
		await process_frame
	quit()
