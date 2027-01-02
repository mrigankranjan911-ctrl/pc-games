extends SceneTree
## Armies as the kings really field them, same size and same quality: does any people always win? args: [quality] [men] [which quarter 0-3]
func _init() -> void:
	await process_frame
	World.load_data()
	var a := OS.get_cmdline_user_args()
	var q := float(a[0]) if a.size() else 1.6
	var n := int(a[1]) if a.size() > 1 else 24
	var part := int(a[2]) if a.size() > 2 else -1
	var w := World.new()
	var who := ArmyPages.PEOPLE
	var k := 0
	for i in who.size():
		for j in range(i + 1, who.size()):
			k += 1
			if part >= 0 and k % 4 != part:
				continue
			var m := 0.0
			var guns := 0
			for s in 4:
				w.rng.seed = s * 7 + k
				var b := Battle.new(s + 1)
				b.cap = 28
				var mine := w.their_line(who[i], n, q)
				var his := w.their_line(who[j], n, q)
				b.line_up_from(mine, his, {gear = {weapon = "talwar"}})
				b.fighters[0].hp = 0.0
				b.fighters[0].enter(Fighter.State.DEAD)
				while b.winner() < 0 and b.time < 120.0:
					b.step(1.0 / 40.0)
					b.events.clear()
				m += float(b.count(0) - b.count(1)) / n / 4.0
			print("PAIR %s %s %+.2f" % [who[i], who[j], m])
	quit()
