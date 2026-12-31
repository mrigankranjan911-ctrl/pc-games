extends SceneTree
## Pictures of rooms on their own. args: folder kind city...
func _init() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args()
	World.load_data()
	Look.hold = true
	for id in a.slice(2):
		var r := Room.new()
		r.kind_ = a[1]
		r.id = id
		r.land = World.data.cities[id].land
		r.seed_ = absi(hash(id)) % 99991
		var cam := Camera3D.new()
		root.add_child(r)
		root.add_child(cam)
		cam.fov = 64
		var L := r.half.y
		var views := [[Vector3(0.6, 1.9, -L + 0.8), Vector3(0, 1.5, L)], [Vector3(-2.2, 1.8, 0.0), Vector3(3.0, 1.2, 8.0)]] if a[1] == "court" else [[Vector3(0.8, 1.9, -L + 0.8), Vector3(-0.8, 1.2, L)], [Vector3(4.5, 1.9, 3.5), Vector3(-4.0, 0.9, -4.0)]]
		for i in views.size():
			cam.position = views[i][0]
			cam.look_at(views[i][1])
			for k in 5: await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/%s_%s_%d.png" % [a[0], id, a[1], i])
		print("tris ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
		cam.free()
		r.free()
	quit()
