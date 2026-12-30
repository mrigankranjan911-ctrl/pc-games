extends SceneTree
## Storms a city many times without a screen: godot --headless --path talwar -s res://tests/siege_test.gd -- ram

var failures := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		printerr("FAILED: " + what)


func men(n: int, tier: int, cul: String) -> Array:
	var out: Array = []
	for i in n:
		out.append(World.soldier(cul, tier))
	return out


func _init() -> void:
	World.load_data()
	seed(7)
	var how: String = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "ram"
	for sd in 2:
		var b := Battle.new(sd + 3)
		b.line_up_siege(Fort.plain(how), men(60, 2, "hindustani"), men(60, 1, "hindustani"), {gear = {weapon = "talwar"}, hp = 100.0})
		b.brains[b.player.id] = Brain.new(b.player, 5)
		var t0 := Time.get_ticks_usec()
		var steps := 0
		var opened := -1.0
		var through := 0
		var outside := 0
		while b.winner() < 0 and b.time < 420.0:
			b.step(1.0 / 60.0)
			steps += 1
			if opened < 0.0 and b.fort.is_open():
				opened = b.time
			if not b.fort.is_open() and steps % 30 == 0:
				for f in b.fighters:
					if f.alive() and f.team == 0 and b.fort.inside(f.pos):
						through += 1
			b.events.clear()
		for f in b.fighters:
			if f.alive() and f.perch <= 0.0 and f.pos.distance_to(b.fort.keep(f.pos, 0.34)) > 0.2:
				outside += 1
		print("  %s: winner %d after %.0f s, gate went at %.0f s, left %d v %d, %.2f ms a step" % [how, b.winner(), b.time, opened, b.count(0), b.count(1), (Time.get_ticks_usec() - t0) / 1000.0 / steps])
		check(b.winner() >= 0, how + ": it ends")
		check(opened >= 0.0 or b.winner() == 1, how + ": the gate goes, or we lose")
		check(through == 0, how + ": nobody walks through a shut gate (%d)" % through)
		check(outside == 0, how + ": nobody's in a wall (%d)" % outside)
		if b.winner() < 0:
			for f in b.fighters:
				if f.alive():
					print("    ", f.team, " ", f.pos.snapped(Vector3.ONE * 0.1), " ", f.weapon.model, " perch ", f.perch)
	print("SIEGE TESTS FAILED: %d" % failures if failures else "ALL SIEGE TESTS PASSED")
	quit(1 if failures else 0)
