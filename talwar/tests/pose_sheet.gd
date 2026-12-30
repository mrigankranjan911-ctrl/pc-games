extends SceneTree
## Draws every sword pose from the front and the side. Run with a screen:
## godot --path talwar --fixed-fps 60 -s res://tests/pose_sheet.gd -- <folder>

func _init() -> void:
	var folder := OS.get_cmdline_user_args()[0]
	root.size = Vector2i(1500, 900)
	var world := Node3D.new()
	root.add_child(world)
	world.add_child(Field.new())
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 7.6
	world.add_child(cam)
	var views: Array[FighterView] = []
	for i in 24:
		var f := Fighter.new()
		f.id = i
		f.kind = i % 3
		f.team = 0 if i < 12 else 1
		var col := i % 8
		var row := i / 8
		f.pos = Vector3((col - 3.5) * 1.55, 0, 0)
		f.dir = col % 4
		f.guard = col % 4
		f.state = [Fighter.State.DRAW, Fighter.State.SWING, Fighter.State.BLOCK][row]
		f.t = Combat.RELEASE * (0.5 if col < 4 else 0.85) if row == 1 else 1.0
		f.yaw = 0.0 if col < 4 or row == 1 else PI * 0.5
		var v := FighterView.new()
		world.add_child(v)
		v.setup(f)
		v.position = f.pos
		views.append(v)
	for n in 60:
		await process_frame
		for v in views:
			v.sync(1.0 / 60.0, 1.0)
			v.position.y = -2.45 * (v.f.id / 8) + 4.0
	cam.position = Vector3(0, 2.6, 12)
	cam.look_at(Vector3(0, 2.6, 0))
	for n in 4:
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(folder + "/poses.png")
	quit()
