extends "res://tests/kit_test.gd"
## Pictures of blows landing. fp.sh <folder> hit_shots
func _init() -> void:
	var to := OS.get_cmdline_user_args()[0]
	await process_frame
	root.size = Vector2i(1600, 900)
	app = load("res://main.tscn").instantiate()
	root.add_child(app)
	await frames(3)
	Look.hold = true
	Look.step = 0
	app.speedo = false
	RenderingServer.render_loop_enabled = false     # drawn only for the pictures; needs --fixed-fps
	var shots := [["flesh", "jama", "plain", Combat.Dir.RIGHT, 0], ["mail", "mail", "helmet", Combat.Dir.LEFT, 0], ["helmet", "plate", "helmet", Combat.Dir.UP, 0], ["dead", "jama", "plain", Combat.Dir.RIGHT, 80], ["janta", "jama", "plain", Combat.Dir.RIGHT, 0], ["struck", "jama", "plain", Combat.Dir.LEFT, 0]]
	var only := OS.get_cmdline_user_args().slice(1)
	for s in shots:
		if not s[0] in only: continue
		app.janta = s[0] == "janta"
		var b = await duel(0)
		var me: Fighter = b.battle.player
		var foe: Fighter = b.battle.fighters[1]
		var k: Dictionary = foe.kit.duplicate()
		k.merge({coat = s[1], hat = s[2], shield = "", weapon = "talwar"}, true)
		b.views[1].queue_free()
		foe.equip(k)
		foe.horse = null
		foe.look = foe.look.duplicate()
		foe.look.gear = k
		var v := FighterView.new()
		b.world.add_child(v)
		v.setup(foe)
		b.views[1] = v
		foe.pos = me.pos + me.forward() * 1.45
		foe.yaw = me.yaw + PI
		foe.hp -= s[4]
		var by := foe if s[0] == "struck" else me
		for blow in (3 if s[0] == "flesh" else 1):
			by.enter(Fighter.State.READY)
			by.attack(s[3])
			by.release()
			var n := me.hits_landed + foe.hits_landed
			var waited := 0
			while me.hits_landed + foe.hits_landed == n and waited < 90:
				await physics_frame
				waited += 1
			if waited >= 90: print("no hit: ", s[0])
			if blow < 2 and s[0] == "flesh":
				await frames(50)
				foe.hp = maxf(foe.hp, 40)
				foe.pos = me.pos + me.forward() * 1.45
		await frames(2)
		if OS.has_environment("SIDE"):
			b.set_process(false)
			b.hits.set_process(true)
			var mid: Vector3 = (me.pos + foe.pos) * 0.5
			b.cam.position = mid + Vector3(2.0, 1.75 + b.field.height(mid.x, mid.z), -0.9)
			b.cam.look_at(mid + Vector3(0, 0.95 + b.field.height(mid.x, mid.z), 0.4))
		RenderingServer.render_loop_enabled = true
		for i in 3: await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s.png" % [to, s[0]])
		RenderingServer.render_loop_enabled = false
		await frames(5)
	quit()
