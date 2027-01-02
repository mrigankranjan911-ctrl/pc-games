extends SceneTree
## Guns, cannon and orders by group, without a screen.
var bad := 0
func check(ok: bool, what: String) -> void:
	print("ok      " if ok else "FAILED: ", what)
	bad += int(not ok)
func men(unit: String, n: int) -> Array:
	return range(n).map(func(_i): return Army.man(unit))
func bout(a: Array, c: Array, s: int, rain := false, cannon := [0, 0]) -> Dictionary:
	var b := Battle.new(s)
	b.line_up_from(a, c, {gear = {weapon = "talwar"}})
	b.fighters[0].hp = 0.0
	b.fighters[0].enter(Fighter.State.DEAD)
	b.guns.rain = rain
	for t in 2:
		for i in cannon[t]: b.guns.add_cannon(t, Vector3(i * 4.0 - 2.0, 0, (-1 if t == 0 else 1) * 28.0))
	var n := {fire = 0, misfire = 0, word = 0, shy = 0, cannon = 0}
	while b.winner() < 0 and b.time < 240.0:
		b.step(1.0 / 60.0)
		for e in b.events:
			if n.has(e.what): n[e.what] += 1
		b.events.clear()
	n.won = b.winner()
	n.left = [b.count(0), b.count(1)]
	n.time = b.time
	return n
func _init() -> void:
	await process_frame
	World.load_data()
	var u := ""
	var gun := ""
	for id in Army.units:
		var d: Dictionary = Army.units[id]
		for s in [["weapon", d.weapon], ["weapon", d.side], ["shield", d.shield], ["coat", d.coat], ["hat", d.hat], ["horse", d.horse]]:
			for g in s[1].split("/", false):
				if Gear.find(s[0], g).is_empty(): u += " %s:%s" % [id, g]
		if d.c == "firangi" and d.arm == "gun" and d.rank == 3: gun = id
	check(u == "", "everything they carry exists%s" % u)
	check(gun != "", "firangi musketeers: %s" % gun)
	var foot := Army.was("rajput", 2)
	print(gun, " v ", foot)
	for i in 3:
		print(bout(men(gun, 12), men(foot, 12), i))
	var wet := bout(men(gun, 12), men(foot, 12), 1, true)
	print("rain ", wet)
	check(wet.misfire > 0, "matches go out in the rain")
	var lance := ""
	for id in Army.units:
		if Army.units[id].c == "rajput" and Army.units[id].arm == "lance" and Army.units[id].rank == 3: lance = id
	print(lance, " ", bout(men(gun, 12), men(lance, 9), 4))
	print("two cannon ", bout(men(foot, 14), men(foot, 20), 5, false, [2, 0]))
	print("no cannon ", bout(men(foot, 14), men(foot, 20), 5))
	print("%d wrong" % bad)
	quit(bad)
