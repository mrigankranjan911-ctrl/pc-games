extends SceneTree
## Pictures of a city's two landmarks and its palace: -- <folder> <city>
func _init() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args()
	World.load_data()
	root.size = Vector2i(1280, 720)
	var t := Town.new()
	t.id = a[1]
	t.land = World.data.cities[a[1]].land
	t.size = float(World.data.cities[a[1]].people)
	t.seed_ = hash(a[1]) % 9999
	RenderingServer.render_loop_enabled = false
	root.add_child(t)
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.fov = 60
	cam.far = 500
	var h := t.half
	var c := t._cross
	var A := Vector3(-h.x + 17.0, 0, c + 17.0)
	var B := Vector3(h.x - 14.0, 0, c - 15.0)
	var P := Vector3(0, 0, h.y - 8.5)
	if a.size() > 2:      # the other way round
		A.x = -A.x
		B.x = -B.x
	var s := -1.0 if a.size() > 2 else 1.0
	var views := [[A + Vector3(9 * s, 5, -23), A + Vector3(0, 6, 0)], [B + Vector3(-19 * s, 5, 10), B + Vector3(0, 6, 0)], [P + Vector3(-9, 13, -30), P + Vector3(0, 11, 0)], [Vector3(-7, 3.2, c - 9), Vector3(1, 3.5, c)]]
	for i in views.size():
		cam.position = views[i][0]
		cam.look_at(views[i][1])
		RenderingServer.render_loop_enabled = true
		for n in 2:
			await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s%d.png" % [a[0], a[1], [0, 3, 4, 5][i]])
		RenderingServer.render_loop_enabled = false
	quit()
