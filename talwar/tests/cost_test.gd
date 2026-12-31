extends SceneTree
## What a battle costs. Headless: time per frame for the rules, the poses and everything. With a screen: triangles and draws by part.
## godot [--headless] --path . -s res://tests/cost_test.gd -- <a side> [level]
class App:
	const PACES := [0.82, 1.0, 1.2]
	var pace := 1
	var speedo := false
	var janta := false
	var easy_block := false
	var warnings := true
	var sensitivity := 1.0
	var bot := true
	func pause_battle() -> void: pass


func _init() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	var n := int(args[0]) if args else 10
	if args.size() > 1:
		Look.level = int(args[1])
	Field.grass_level = int(args[2]) if args.size() > 2 else 1
	root.size = Vector2i(320, 180)      # counts are the same at any size
	World.load_data()
	Look.hold = true
	Look.step = int(args[3]) if args.size() > 3 else 0
	Look.apply(root)
	seed(5)
	var mine := range(n - 1).map(func(_i): return World.soldier("rajput", 2))
	var theirs := range(n).map(func(_i): return World.soldier("afghan", 2))
	var s := BattleScene.new()
	s.app = App.new()
	s.spec = {mine = mine, theirs = theirs, land = "plains", seed = 7, hero = {hp = 100.0, sword = 3, turban = "c8262c", name = "You", gear = {weapon = "talwar", side = "mace", shield = "steel", coat = "mail", hat = "rajput", head = "m1"}}}
	var t0 := Time.get_ticks_msec()
	root.add_child(s)
	print("opens in %d ms" % (Time.get_ticks_msec() - t0))
	if DisplayServer.get_name() == "headless":
		var parts := {}
		for i in 240:
			await process_frame
		for what in ["everything", "no arms", "no pictures", "rules only"]:
			if what == "no arms":
				for v in s.views: v.arm.active = false
			if what == "no pictures":
				s.set_process(false)
				for v in s.views: v.player.active = false
			var t := Time.get_ticks_usec()
			var rules := 0
			for i in 120:
				await process_frame
			parts[what] = (Time.get_ticks_usec() - t) / 120000.0
			if what == "no pictures":
				s.set_physics_process(false)
		print("%d a side, ms a frame: %s, alive %d" % [n, parts, s.battle.count(0) + s.battle.count(1)])
		quit()
		return
	RenderingServer.render_loop_enabled = false      # needs --fixed-fps
	for i in 200:
		await process_frame
	RenderingServer.render_loop_enabled = true
	s.set_process(false)
	s.set_physics_process(false)
	s.cam.position = s.battle.player.pos + Vector3(0.4, 2.3, -3.2)
	s.cam.look_at(s.battle.player.pos + Vector3(0, 1.2, 8))
	var show := func(what: String):
		for i in 3:
			await RenderingServer.frame_post_draw
		print("%-22s %5d thousand triangles, %4d draws" % [what, Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
	await show.call("everything")
	if args.size() > 3:      # how long one picture takes, for comparing steps
		root.size = Vector2i(960, 540)
		Look.apply(root)
		for i in 2:
			await RenderingServer.frame_post_draw
		var t := Time.get_ticks_usec()
		for i in 4:
			await RenderingServer.frame_post_draw
		print("step %d: %d ms a picture" % [Look.step, (Time.get_ticks_usec() - t) / 4000])
		quit()
		return
	s.world.visible = false
	await show.call("without men")
	for c in s.field.get_children():
		if c is DirectionalLight3D: c.shadow_enabled = false
	await show.call("and no shadows")
	for c in s.field.get_children():
		if c is MultiMeshInstance3D and c.material_override == s.field.grass and s.field.grass: c.visible = false
	await show.call("and no grass")
	for c in s.field.get_children():
		if c is MultiMeshInstance3D: c.visible = false
	await show.call("ground only")
	quit()
