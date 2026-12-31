extends SceneTree
## How much there is to draw: 25 a side seen from behind your own line, and the same with 60 a side. Run with a screen.
func _init() -> void:
	await process_frame
	root.size = Vector2i(1280, 720)
	var world := Node3D.new()
	root.add_child(world)
	world.add_child(Field.new())
	Look.apply(root)
	var cam := Camera3D.new()
	world.add_child(cam)
	cam.position = Vector3(0, 2.4, 8)
	cam.look_at(Vector3(0, 1.0, -8))
	cam.fov = 60
	for i in 4:
		await RenderingServer.frame_post_draw
	var was := Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
	var calls := Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	var b := Battle.new(3)
	for n in 120:
		var o := Gear.outfit(["rajput", "turk", "hindustani", "deccani"][n % 4], n % 4, fmod(n * 0.37, 1.0))
		o.horse = ""
		if "bare" in OS.get_cmdline_user_args():      # what the gloves, boots and jewels cost
			for k in ["hands", "boots", "jewel"]:
				o.erase(k)
		var f := b._recruit(n % 2, {gear = o, skill = 0.5}, Vector3((n / 2 % 25 - 12) * 1.2, 0, (3.0 if n % 2 else -9.0) - (n / 50) * 2.0))
		var v := FighterView.new()
		world.add_child(v)
		v.setup(f)
		v.sync(0.016, 1.0)
		if n in [49, 119]:
			for i in 4:
				await RenderingServer.frame_post_draw
			print("%d men: %d thousand triangles, %d draw calls, over an empty field's %d and %d" % [n + 1, (Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) - was) / 1000, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME) - calls, was / 1000, calls])
	quit()
