extends SceneTree
## How long an ordinary person lasts, and what he manages. The stand-in blocks badly and swings slowly, like somebody new to the game.
func _init() -> void:
	World.load_data()
	var a := OS.get_cmdline_user_args()
	for lv in ([int(a[0])] if a.size() else [0, 1, 2]):
		for n in ([int(a[1])] if a.size() > 1 else [1, 10, 25]):
			var life := 0.0; var blows := 0; var landed := 0; var won := 0; var taken := 0; var kills := 0; var long := 0.0
			var runs := (72 if n == 1 else 24) if n < 25 else 10
			for r in runs:
				var b := Battle.new(r + 1)
				b.damage_to_player = [0.6, 0.85, 1.0][lv]
				var L = load("res://main.gd").LEVELS[lv]
				b.damage_to_player = L[2]
				b.warning = L[3]; b.at_once = L[4]; b.breather = L[5]
				seed(r)
				b.line_up_from(range(n - 1).map(func(_i): return World.soldier("rajput", 2)), range(n).map(func(_i): return World.soldier("afghan", lv + 1)), {hp = 100.0, sword = 3, gear = {weapon = "talwar", side = "mace", shield = "steel", coat = "mail", hat = "rajput"}}, 12.0 if n == 1 else 40.0)
				var me := b.player
				me.skill = 0.05
				b.brains[me.id] = Brain.new(me, r)
				var first := -1.0
				while b.time < 180.0 and b.winner() < 0:
					b.step(1.0 / 60.0)
					for e in b.events:
						if e.what == "swing" and e.who == me: blows += 1
						if e.what == "hit" and e.on == me:
							taken += 1
							if first < 0.0: first = b.time
						if e.what == "hit" and e.who == me: landed += 1
					b.events.clear()
					if me.alive() and first >= 0.0: life += 1.0 / 60.0
				won += int(b.winner() == 0)
				kills += me.kills
				long += b.time
			print("%s %2d a side: lives %4.1f s after the first wound, takes %.1f hits, lands %.1f of %.1f blows, brings down %.1f, side wins %d%%, fight lasts %d s" % [["Recruit", "Soldier", "Veteran"][lv], n, life / runs, float(taken) / runs, float(landed) / runs, float(blows) / runs, float(kills) / runs, 100 * won / runs, long / runs])
	quit()
