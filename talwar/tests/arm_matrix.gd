extends SceneTree
## Who beats whom: one unit of each arm against the others, equal strength. args: one unit to test against all the rest, or nothing
const SET := ["rajputfoot4", "firangipike4", "southpike4", "forestbow4", "firangigun4", "hindugun4", "turkhorse4", "rajputrider4", "turkbow4"]
func _init() -> void:
	await process_frame
	World.load_data()
	var row := OS.get_cmdline_user_args()
	for a in row:
		var line := "%-14s" % a
		for c in SET:
			if c == a:
				line += "    .   "
				continue
			var m := 0.0
			for s in 2:
				var b := Battle.new(s + 1)
				b.cap = 40
				var x := roundi(30.0 / Army.power(a))
				var y := roundi(30.0 / Army.power(c))
				b.line_up_from(range(x).map(func(_i): return Army.man(a)), range(y).map(func(_i): return Army.man(c)), {gear = {weapon = "talwar"}})
				b.fighters[0].hp = 0.0
				b.fighters[0].enter(Fighter.State.DEAD)
				while b.winner() < 0 and b.time < 100.0:
					b.step(1.0 / 40.0)
					b.events.clear()
				m += (float(b.count(0)) / x - float(b.count(1)) / y) / 2.0
			line += "  %+.2f " % m
		print(line)
	quit()
