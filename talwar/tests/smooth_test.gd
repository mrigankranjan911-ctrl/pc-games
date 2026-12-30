extends "res://tests/kit_test.gd"
## Is walking and riding even on a fast screen? godot --fixed-fps 144 -s res://tests/smooth_test.gd

func _init() -> void:
	await process_frame
	app = load("res://main.tscn").instantiate()
	root.add_child(app)
	await frames(3)
	RenderingServer.render_loop_enabled = false
	for riding in [false, true]:
		var b = await duel(4 if riding else 0)
		var foe: Fighter = b.battle.fighters[1]
		foe.pos = b.battle.player.pos + Vector3(60, 0, 0)
		key(KEY_W, true)
		await frames(240)
		var v: FighterView = b.views[b.battle.player.id]
		var last := v.position
		var steps: Array = []
		for i in 100:
			await process_frame
			steps.append(Vector2(v.position.x - last.x, v.position.z - last.z).length())
			last = v.position
		key(KEY_W, false)
		var mean: float = steps.reduce(func(a, x): return a + x, 0.0) / steps.size()
		var worst := 0.0
		for x in steps.slice(1):
			worst = maxf(worst, absf(x - mean) / mean)
		check(worst < 0.35, "%s: every picture moves about the same distance (%.3f m, worst off by %d%%)" % ["riding" if riding else "walking", mean, int(worst * 100)])
		await frames(20)
	print("ALL SMOOTH" if failures == 0 else "NOT SMOOTH")
	quit(failures)
