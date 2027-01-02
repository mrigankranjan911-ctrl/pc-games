extends SceneTree
## What each arm is worth, rank for rank and rupee for rupee. args: [rank 1-6] [how many of the plain foot]
func _init() -> void:
	await process_frame
	World.load_data()
	var a := OS.get_cmdline_user_args()
	var rank := int(a[0]) - 1 if a.size() else 3
	var n := int(a[1]) if a.size() > 1 else 14
	var people := String(a[2]) if a.size() > 2 else ""
	var base := "rajputfoot%d" % (rank + 1)
	if not Army.units.has(base): base = Army.was("rajput", 2)
	var purse := n * Army.power(base)
	for id in Army.units:
		var u: Dictionary = Army.units[id]
		if u.rank != rank or people != "" and u.c != people: continue
		var many := maxi(1, roundi(purse / Army.power(id)))
		var won := 0.0
		var left := 0.0
		for s in 4:
			var b := Battle.new(s + 1)
			b.cap = 40
			b.line_up_from(range(many).map(func(_i): return Army.man(id)), range(n).map(func(_i): return Army.man(base)), {gear = {weapon = "talwar"}})
			b.fighters[0].hp = 0.0
			b.fighters[0].enter(Fighter.State.DEAD)
			while b.winner() < 0 and b.time < 150.0:
				b.step(1.0 / 40.0)
				b.events.clear()
			left += (float(b.count(0)) / many - float(b.count(1)) / n) / 4.0
			won += 0.25 if b.winner() == 0 else 0.0
		print("%-20s %-9s %2d men  won %.2f  margin %+.2f" % [id, u.arm, many, won, left])
	quit()
