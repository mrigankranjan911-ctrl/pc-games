extends SceneTree
## Does a raised shield keep blows off, for as long as the button's down? With a pretend mouse.
## godot --path talwar --fixed-fps 60 -s res://tests/shield_test.gd -- [kit] [size] [level]

var app


func _init() -> void:
	await process_frame
	app = load("res://main.tscn").instantiate()
	root.add_child(app)
	await frames(3)
	RenderingServer.render_loop_enabled = false
	var a := OS.get_cmdline_user_args()
	app.practice.level = int(a[2]) if a.size() > 2 else 1
	app.practice.size = int(a[1]) if a.size() > 1 else 0
	app.practice.kit = int(a[0]) if a.size() > 0 else 0
	app.easy_block = false
	# Strike from behind it, and it comes back by itself.
	app.start_practice()
	await frames(4)
	app.scene.battle.brains.clear()
	var one: Fighter = app.scene.battle.player
	button(MOUSE_BUTTON_RIGHT, true)
	await frames(60)
	var up := one.state == Fighter.State.BLOCK
	button(MOUSE_BUTTON_LEFT, true)
	await frames(50)
	var drawn := one.state == Fighter.State.DRAW
	button(MOUSE_BUTTON_LEFT, false)
	var swung := false
	for i in 30:
		await physics_frame
		swung = swung or one.state == Fighter.State.SWING
	await frames(60)
	var again := one.state == Fighter.State.BLOCK
	button(MOUSE_BUTTON_RIGHT, false)
	await frames(3)
	print("SHIELD strike: up %s, drawn %s, swung %s, up again %s, down on release %s" % [up, drawn, swung, again, one.state != Fighter.State.BLOCK])
	app._end_battle()
	var why := {}
	var blocked := 0
	var broken := 0
	var ended := 0
	var mounted := 0
	for fight_ in 4:
		app.start_practice()
		await frames(4)
		var g = app.scene
		var b: Battle = g.battle
		var me: Fighter = b.player
		for i in 90 if app.practice.size == 0 else 400:      # let them come
			await physics_frame
			if is_instance_valid(g):
				_face(g, b, me)
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			print("SHIELD the fight hasn't got the mouse")
		mounted += b.fighters.filter(func(o): return o.team != me.team and o.horse != null).size()
		button(MOUSE_BUTTON_RIGHT, true)
		var was := me.state
		var t := 0.0
		var hp := me.hp
		var made := me.blocks_made
		var had := me.has_shield()
		for i in 1500:
			await physics_frame
			if not is_instance_valid(g) or not me.alive():
				ended += 1
				break
			_face(g, b, me)
			if a.size() > 3 and me.state == Fighter.State.BLOCK and me.t > 1.0 and b.threat_to(me):      # a picture of it
				RenderingServer.render_loop_enabled = true
				for n in 3:
					await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png(a[3])
				quit()
				return
			if me.hp < hp:
				var far := 0.0
				for o in b.fighters:
					if o.team != me.team and o.pos.distance_to(me.pos) < 3.2:
						far = maxf(far, absf(me.angle_to(o.pos)))
				var k := "%s, %s, facing %d degrees off" % [Fighter.State.keys()[was], "wounded" if me.state == Fighter.State.STAGGER else "bruised", snappedi(rad_to_deg(far), 15)]
				why[k] = why.get(k, 0) + 1
				me.hp = 100.0
			hp = me.hp
			was = me.state
			t = me.t
			had = me.has_shield()
			if me.shield.is_empty() and app.practice.kit != 9:
				broken += 1
				break
		blocked += me.blocks_made - made
		app._end_battle()
		button(MOUSE_BUTTON_RIGHT, false)
		await frames(2)
	print("SHIELD foes mounted %s, kit %d size %d: blocked %d, broken in %d and over early in %d of 4, hit while %s" % [mounted, app.practice.kit, app.practice.size, blocked, broken, ended, why])
	RenderingServer.render_loop_enabled = true
	var bad := 0
	for k in why:      # in a duel, facing him, with the shield whole, nothing should get past
		if "wounded" in k and "facing 0 " in k:
			bad += why[k]
	print("SHIELD ok" if bad == 0 else "SHIELD FAILED: %d wounds through a raised shield" % bad)
	quit(0 if bad == 0 else 1)


func button(b: int, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = b as MouseButton
	e.pressed = down
	Input.parse_input_event(e)


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func _face(g, b: Battle, me: Fighter) -> void:
	var near := INF
	for o in b.fighters:
		if o.team != me.team and o.alive() and o.pos.distance_to(me.pos) < near:
			near = o.pos.distance_to(me.pos)
			var to := o.pos - me.pos
			g.look = atan2(to.x, to.z)
