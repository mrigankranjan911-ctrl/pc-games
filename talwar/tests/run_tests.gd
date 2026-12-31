extends SceneTree
## Run with: godot --headless --path talwar -s res://tests/run_tests.gd

var failures := 0


## Name a part to run only that: -- arms
func _init() -> void:
	var only := OS.get_cmdline_user_args()
	for part: Callable in [rules, single_blows, duels, battles, arms, keeper]:
		if only.is_empty() or part.get_method() in only:
			part.call()
	print("TESTS FAILED: %d" % failures if failures else "ALL TESTS PASSED")
	quit(1 if failures else 0)


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		printerr("FAILED: " + what)


func rules() -> void:
	check(Combat.block_for(Combat.Dir.LEFT) == Combat.Dir.RIGHT and Combat.block_for(Combat.Dir.UP) == Combat.Dir.UP, "blocks mirror cuts")
	check(Combat.direction_from_mouse(Vector2(30, 5), 2) == Combat.Dir.RIGHT, "mouse right is a right cut")
	check(Combat.direction_from_mouse(Vector2(3, -40), 0) == Combat.Dir.UP, "mouse up is an overhead")
	check(Combat.direction_from_mouse(Vector2(0, 1), 1) == Combat.Dir.RIGHT, "a still mouse keeps the last direction")
	check(Combat.guard_result(0.01, 0.0) == Combat.Guard.OPEN, "a block needs a moment to come up")
	check(Combat.guard_result(0.12, 0.0) == Combat.Guard.PARRIED, "just in time is a perfect parry")
	check(Combat.guard_result(0.35, 0.0) == Combat.Guard.BLOCKED, "a little early still blocks")
	check(Combat.guard_result(1.00, 0.0) == Combat.Guard.STALE, "holding the guard up goes stale")
	check(Combat.guard_result(0.12, 2.5) == Combat.Guard.OPEN, "no blocking behind you")
	check(Combat.damage(27.0, 0.5, 4.0, false, 0.0) > Combat.damage(27.0, 0.5, 0.0, false, 0.0), "moving in hits harder")


## One attacker and one still man, every direction, a range of distances.
func single_blows() -> void:
	for d in 4:
		var line := ""
		for gap: float in [0.8, 1.1, 1.4, 1.6, 1.8, 2.3]:
			for guard in [-1, 0, 1]:   # none, in time, far too early
				var b := Battle.new(1)
				var a := b.add(0, 2, 0.5, Vector3.ZERO, 0.0, true)
				var o := b.add(1, 0, 0.5, Vector3(0, 0, gap), PI, true)
				b.player = a
				if guard == 1:
					o.block(0)
					o.t = 1.0
				a.attack(d)
				a.release()
				for i in 70:
					if guard == 0 and a.lands_in() < 0.16:
						o.block(0)
					b.step(1.0 / 60.0, Vector2.ZERO, a.yaw)
					o.yaw = PI
				var hurt := o.hp < 100.0
				if guard < 0:
					line += "%s=%d " % [gap, int(100 - o.hp)]
					check(hurt == (gap < 1.7) or gap in [1.6, 1.8], "%s reaches sensibly at %.1f m" % [Combat.DIR_NAMES[d], gap])
				elif gap < 1.5:
					check(hurt == (guard == 1), "%s against %s block at %.1f" % [Combat.DIR_NAMES[d], ["a timed", "a stale"][guard], gap])
		print("  damage by distance, ", Combat.DIR_NAMES[d], ": ", line)


func fight(b: Battle, limit := 180.0) -> int:
	while b.winner() < 0 and b.time < limit:
		b.step(1.0 / 60.0)
		b.events.clear()
	return b.winner()


func duels() -> void:
	for pair in [[0.15, 0.78], [0.45, 0.45], [0.78, 0.78], [0.15, 0.15]]:
		var wins := 0
		var secs := 0.0
		var blocked := 0
		var hits := 0
		var n := 60
		for s in n:
			var b := Battle.new(s + 10)
			b.add(0, 0, pair[0], Vector3(0, 0, -4), 0.0)
			b.add(1, 0, pair[1], Vector3(0, 0, 4), PI)
			var w := fight(b)
			check(w >= 0, "a duel ends")
			wins += int(w == 1)
			secs += b.time
			for f in b.fighters:
				blocked += f.blocks_made
				hits += f.hits_landed
		print("  duel skill %.2f v %.2f: second wins %d%%, %.0f s, %.1f hits, %.1f blocks" % [pair[0], pair[1], wins * 100 / n, secs / n, float(hits) / n, float(blocked) / n])
		if pair[0] < pair[1]:
			check(wins > n * 0.75, "the better swordsman usually wins")


func battles() -> void:
	for size in [10, 25]:
		var wins := 0
		var secs := 0.0
		var cost := 0
		var steps := 0
		var worst := 0
		for s in 6:
			var b := Battle.new(s + 1)
			b.line_up(size, size, 0.45, false)
			while b.winner() < 0 and b.time < 240.0:
				var t0 := Time.get_ticks_usec()
				b.step(1.0 / 60.0)
				var took := Time.get_ticks_usec() - t0
				cost += took
				worst = maxi(worst, took)
				steps += 1
				b.events.clear()
				for f in b.fighters:
					if not f.pos.is_finite():
						check(false, "positions stay finite")
						return
			check(b.winner() >= 0, "a battle of %d ends" % size)
			wins += int(b.winner() == 0)
			secs += b.time
		print("  battle %d v %d: first side wins %d of 6, %.0f s, rules cost %.2f ms a step (worst %.1f)" % [size, size, wins, secs / 6, cost / 1000.0 / steps, worst / 1000.0])


## The part that gives up fine detail on a slow computer.
func keeper() -> void:
	var run := func(ms: float, gpu: float, secs: float) -> void:
		for i in int(secs * 1000.0 / ms):
			Look.judge(root, ms / 1000.0, gpu)
	Look.level = 1
	Look.step = 0
	Look.opened()
	run.call(16.6, 5.0, 10.0)
	check(Look.step == 0, "a quick computer keeps everything")
	run.call(50.0, 48.0, 3.0)
	check(Look.step >= 2, "a slow one sheds detail within three seconds (step %d)" % Look.step)
	run.call(50.0, 48.0, 10.0)
	check(Look.step == Look.STEPS.size() - 1, "and goes as low as it must")
	run.call(16.6, 4.0, 60.0)
	check(Look.step == Look.best_step, "it climbs back, but never to a step that failed")
	Look.step = 0
	Look.best_step = 0
	Look.opened()
	Look.thin = false
	run.call(30.0, 4.0, 2.0)
	check(Look.thin and Look.step == 0, "when the processor's slow, far men move in fewer frames first")


## Every culture and tier with its real weapons, shields, bows and horses.
func arms() -> void:
	for pair in [["rajput", "turk"], ["afghan", "deccani"], ["southern", "eastern"], ["forest", "firangi"], ["hindustani", "turk"]]:
		var secs := 0.0
		var wins := 0
		var count := {}
		var cost := 0
		var steps := 0
		for s in 4:
			seed(s + 5)
			var lines := [[], []]
			for t in 2:
				for i in 25:
					lines[t].append({skill = 0.45, gear = Gear.outfit(pair[t], 1 + i % 3, randf())})
			var b := Battle.new(s + 3)
			b.line_up_from(lines[0], lines[1], {gear = {weapon = "talwar", coat = "mail", horse = "marwari" if s % 2 else ""}})
			b.player.is_player = false
			b.brains[b.player.id] = Brain.new(b.player, 3)
			while b.winner() < 0 and b.time < 240.0:
				var t0 := Time.get_ticks_usec()
				b.step(1.0 / 60.0)
				cost += Time.get_ticks_usec() - t0
				steps += 1
				for e in b.events:
					count[e.what] = count.get(e.what, 0) + 1
				b.events.clear()
			check(b.winner() >= 0, "%s v %s ends (left %d v %d)" % [pair[0], pair[1], b.count(0), b.count(1)])
			for f in b.fighters:
				check(f.pos.is_finite() and f.pos.length() < 400.0, "nobody leaves the field")
			wins += int(b.winner() == 0)
			secs += b.time
		print("  %s v %s: first wins %d of 4, %.0f s, %.2f ms a step, %s" % [pair[0], pair[1], wins, secs / 4, cost / 1000.0 / steps, count])
