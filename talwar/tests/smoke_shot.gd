extends SceneTree
## Cannon smoke by itself. args: <folder>
func _init():
	await process_frame
	var s := Smoke.new()
	root.add_child(s)
	var c := Camera3D.new()
	root.add_child(c)
	c.position = Vector3(6, 2, 2)
	c.look_at(Vector3(0, 1, 2))
	await process_frame
	s.cannon(Vector3(0, 1, 0), Vector3(0, 0, 1))
	s.shot(Vector3(0, 1, -2), Vector3(0, 0, 1), Vector3(0, 1, -3))
	for i in 60:
		await process_frame
		if i in [1, 20, 58]:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/s%d.png" % [OS.get_cmdline_user_args()[0], i])
	quit()
