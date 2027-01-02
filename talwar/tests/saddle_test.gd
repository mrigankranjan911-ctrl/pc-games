extends SceneTree
## Arrows off the ground, the baggage chest, getting down and up, and turning in the saddle. args: [folder for pictures]
var bad := 0
func check(ok: bool, what: String) -> void:
	print("ok      " if ok else "FAILED: ", what)
	bad += int(not ok)
func shot(a: Array, n: String) -> void:
	if a.is_empty(): return
	RenderingServer.render_loop_enabled = true      # drawn only for the pictures: needs --fixed-fps 60
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [a[0], n])
	RenderingServer.render_loop_enabled = false
func _init() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args()
	RenderingServer.render_loop_enabled = false
	# The turn itself
	var f := Fighter.new()
	f.is_player = true
	f.equip({weapon = "bow", side = "talwar", coat = "jama", hat = "plain", horse = "marwari"})
	check(f.horse != null, "he's on a horse")
	var worst := 0.0
	for deg in range(-170, 180, 10):
		for start in [-1.7, 0.0, 2.5]:
			f.yaw = start
			for i in 90: f.turn_to(deg_to_rad(deg), 1.0 / 60.0)
			var rel := wrapf(f.yaw - f.horse.yaw, -PI, PI)
			if deg > -100 and deg < 148: worst = maxf(worst, absf(rel - deg_to_rad(deg)))
	check(worst < 0.02, "he can aim anywhere from his right to well behind his left, wherever he starts (worst %.2f)" % worst)
	f.yaw = 2.5
	for i in 90: f.turn_to(-1.5, 1.0 / 60.0)
	check(absf(f.yaw + 1.5) < 0.02, "from far left to right he doesn't stick")
	var app = load("res://main.tscn").instantiate()
	root.add_child(app)
	await process_frame
	app._clear()
	var men := func(c, n): return range(n).map(func(_i): return World.soldier(c, 2))
	app.fight({mine = men.call("rajput", 3), theirs = men.call("afghan", 3), hero = {hp = 100.0, sword = 3, turban = "c8262c", name = "You", gear = {weapon = "bow", side = "talwar", shield = "", coat = "jama", hat = "rajput", horse = f.kit.horse}}, colours = [Color("c8262c"), Color("2f6f5a")], land = "plains", place = "", seed = 4, title = ""}, func(_r): pass)
	var sc = app.scene
	for i in 6: await process_frame
	var b: Battle = sc.battle
	var me := b.player
	for g in b.fighters:      # nobody interferes
		if g != me: g.pos += Vector3(0, 0, 45.0 * (1 if g.team == 1 else -1)); b.brains.erase(g.id)
	me.arrows = 5
	b.lying.append({pos = me.pos, n = 4, id = 0})
	for i in 5: await physics_frame
	check(me.arrows == 9, "picked up 4 (%d)" % me.arrows)
	for deg in [0, 90, 150, -95]:
		sc.look = me.horse.yaw + deg_to_rad(deg)
		sc.tilt = -0.1
		for i in 50: await physics_frame
		me.enter(Fighter.State.DRAW)
		sc._left = true
		for i in 3: await process_frame
		me.t = 0.9
		if a.size():      # look at him from the front and above
			sc.set_process(false)
			sc.set_physics_process(false)
			me.state = Fighter.State.DRAW
			me.t = 0.9
			for v in sc.views: for k in 20: v.sync(0.05, 1.0)
			me.state = Fighter.State.DRAW
			sc.cam.position = me.pos + Vector3(4.6, 2.8, 4.2) + Vector3(0, sc.ground, 0)
			sc.cam.look_at(me.pos + Vector3(0, 1.9 + sc.ground, 0))
			sc.cam.fov = 34.0
			await shot(a, "turn_%d" % deg)
			sc.set_process(true)
			sc.set_physics_process(true)
		me.enter(Fighter.State.READY)
	sc.look = me.horse.yaw
	for i in 20: await physics_frame
	check(sc.offer().begins_with("E"), "E offers: %s" % sc.offer())
	sc.use()
	for i in 30: await physics_frame
	check(me.horse == null and sc.strays.size() == 1, "down, and the horse waits")
	check(sc.offer() == "E  Mount", "E offers: %s" % sc.offer())
	await shot(a, "down")
	me.pos = b.chest + Vector3(1.0, 0, 1.0)
	for i in 30: await physics_frame
	check("arrows" in sc.offer(), "E offers: %s" % sc.offer())
	await shot(a, "chest")
	sc.use()
	check(me.arrows == me.quiver and b.chest_left == 2, "the chest fills the quiver")
	me.pos = sc.strays[0].at + Vector3(1.2, 0, 0)
	for i in 3: await physics_frame
	sc.use()
	for i in 30: await physics_frame
	check(me.horse != null and sc.strays.is_empty(), "up again")
	await shot(a, "up")
	sc.use()
	me.horse = me.horse
	print("%d failed" % bad)
	quit(bad)
