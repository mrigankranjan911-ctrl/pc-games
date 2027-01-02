extends SceneTree
## Pictures of guns in use. args: <folder> [rain]. Needs --fixed-fps 60.
var out := ""
var sc
func shot(n: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [out, n])
	RenderingServer.render_loop_enabled = false
func look_from(at: Vector3, to: Vector3, fov := 40.0) -> void:
	sc.set_process(false)
	sc.set_physics_process(false)
	sc.cam.position = at + Vector3(0, sc.ground, 0)
	sc.cam.look_at(to + Vector3(0, sc.ground, 0))
	sc.cam.fov = fov
func back() -> void:
	sc.set_process(true)
	sc.set_physics_process(true)
func _init() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args()
	out = a[0]
	RenderingServer.render_loop_enabled = false
	var app = load("res://main.tscn").instantiate()
	root.add_child(app)
	await process_frame
	app._clear()
	var wet: bool = a.size() > 1 and a[1] == "rain"
	var men := func(u, n): return range(n).map(func(_i): return Army.man(u))
	app.fight({mine = men.call("firangigun4", 8) + men.call("firangipike4", 3), theirs = men.call("rajputfoot4", 8) + men.call("rajputrider4", 3), hero = {hp = 100.0, sword = 3, turban = "c8262c", name = "You", gear = {weapon = "toradar", side = "talwar", coat = "jama", hat = "mughal", head = "m3"}}, land = "plains", title = "", rain = wet, cannon = [1, 1], seed = 5}, func(_r): pass)
	sc = app.scene
	for i in 10: await process_frame
	var b: Battle = sc.battle
	var me := b.player
	b.give(Battle.Order.HOLD)
	if wet:
		for i in 60: await physics_frame
		await shot("rain")
		quit()
		return
	me.enter(Fighter.State.DRAW)
	for i in 30: await physics_frame
	sc.set_physics_process(false)
	me.enter(Fighter.State.DRAW)
	for i in 40: await process_frame
	await shot("sights")
	look_from(me.pos + Vector3(-1.9, 1.7, 2.2), me.pos + Vector3(0, 1.25, 0.2), 38.0)
	await shot("aim")
	back()
	me.state = Fighter.State.DRAW
	me.t = 1.0
	me.release()
	for i in 3: await physics_frame
	look_from(me.pos + Vector3(-3.4, 1.8, 1.2), me.pos + Vector3(0, 1.3, 1.0), 45.0)
	await shot("fire")
	back()
	var fired := false
	for i in 400:
		await physics_frame
		for f in b.fighters:
			if f.team == 0 and not f.is_player and not f.loaded: fired = true
		if fired: break
	for i in 6: await physics_frame
	var g: Fighter
	for f in b.fighters:
		if f.team == 0 and not f.is_player and f.weapon.has("gun") and not f.loaded: g = f
	if g:
		look_from(g.pos + Vector3(-7.0, 2.6, 6.0), g.pos + Vector3(0, 1.2, 1.5), 50.0)
		await shot("volley")
		back()
		for i in 60: await physics_frame
		look_from(g.pos + Vector3(-1.9, 1.6, 2.1), g.pos + Vector3(0, 1.0, 0), 38.0)
		await shot("ram")
		back()
	var c: Dictionary = b.guns.cannon[0]
	c.load = 0.0
	look_from(c.pos + Vector3(-3.4, 2.0, -2.6), c.pos + Vector3(0, 0.8, 0.3), 45.0)
	await shot("cannon")
	back()
	me.pos = c.pos + Vector3(0.5, 0, -1.9)
	sc.use()
	for i in 30: await physics_frame
	b.guns.shoot(c, c.yaw, 0.02)
	for i in 2: await physics_frame
	await shot("cannon_fire")
	for i in 20: await physics_frame
	await shot("cannon_smoke")
	quit()
