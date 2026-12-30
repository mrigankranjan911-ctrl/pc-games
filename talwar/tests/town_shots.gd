extends SceneTree
## Pictures of a town: -- <folder> <city or village id> [plan]
func _init() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args()
	World.load_data()
	root.size = Vector2i(1280, 720)
	var t := Town.new()
	t.id = a[1]
	if World.data.cities.has(a[1]):
		t.land = World.data.cities[a[1]].land
		t.size = float(World.data.cities[a[1]].people)
	else:
		t.is_city = false
		t.size = 16
		t.land = World.data.cities[World.data.villages[a[1]].city].land
	t.seed_ = hash(a[1]) % 9999
	RenderingServer.render_loop_enabled = false
	var t0 := Time.get_ticks_msec()
	root.add_child(t)
	print(a[1], " built in ", Time.get_ticks_msec() - t0, " ms, ", t.shops.size(), " shops, ", t.M.solids.size(), " solids")
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.fov = 68
	cam.far = 500
	var z := t.half.y
	var views := [[Vector3(0, 90, -z - 50), Vector3(0, 0, 0)], [Vector3(1.5, 2.1, -z - 16), Vector3(0, 5, -z)], [Vector3(2.5, 2.1, -z + 14), Vector3(-1, 3.0, 10)], [Vector3(4, 2.3, t._cross - 12), Vector3(-30, 4, t._cross + 12)], [Vector3(-5, 2.1, z - 48), Vector3(1, 5, z - 20)], [Vector3(-2, 2.2, t._cross - 1), Vector3(40, 5, t._cross - 6)]]
	if not t.is_city:
		views = [[Vector3(0, 38, -60), Vector3(0, 0, 2)], [t.start + Vector3(0, 2.1, -4), Vector3(0, 1.5, 5)], [Vector3(9, 2.0, -9), Vector3(-8, 1.6, 9)], [Vector3(-2, 2, 14), Vector3(8, 1.5, -20)]]
	for i in views.size():
		cam.position = views[i][0]
		cam.look_at(views[i][1])
		RenderingServer.render_loop_enabled = true
		for n in 2:
			await RenderingServer.frame_post_draw
		print("  %d draw calls, %d triangles" % [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
		root.get_texture().get_image().save_png("%s/%s%d.png" % [a[0], a[1], i])
		RenderingServer.render_loop_enabled = false
	quit()
