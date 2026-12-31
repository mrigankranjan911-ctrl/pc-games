extends SceneTree
## Every city and village on foot, and every city's real walls stormed. No screen.
## godot --headless --path talwar -s res://tests/sweep_test.gd -- cities 0 3   (part 0 of 3) | villages 0 3 | sieges 0 3

var failures := 0
var app


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		printerr("FAILED: " + what)


func _init() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args()
	app = load("res://main.tscn").instantiate()
	root.add_child(app)
	await process_frame
	app.hero = {name = "Test", sex = "m", age = 23, faith = "H", samaj = "rajputs", home = "delhi", past = "soldier", face = "-", wild = 1}
	app.begin()
	var c: Campaign = app.campaign
	seed(3)
	var all: Array = World.data.villages.keys() if a[0] == "villages" else World.data.cities.keys()
	for i in all.size():
		if i % int(a[2]) == int(a[1]):
			if a[0] == "sieges":
				storm(all[i], ["tree", "ram", "guns", "mine", "friend"][i % 5])
			else:
				await walk(c, all[i], a[0] == "cities")
	print("SWEEP %s: %s" % [" ".join(a), "FAILED %d" % failures if failures else "ok"])
	quit(1 if failures else 0)


func walk(c: Campaign, id: String, city: bool) -> void:
	c.w.s.at = id
	c._enter(id)
	for i in 3:
		await process_frame
	var st := c.street
	var town: Town = st.town
	var stuck: Array = []
	var start := Vector3(0, 0, town._cross + 7.0) if city else st.me.position
	for i in 6:
		start = town.keep_out(start, 0.45)
	var seen := flood(town, start)
	for p in st.crowd:
		if p.talk.is_valid() and p.called != "":
			# Somewhere within arm's reach of them must be a place that I can walk to.
			var ok := false
			for s: Vector2i in seen:
				if Vector2(s.x * STEP, s.y * STEP).distance_to(Vector2(p.position.x, p.position.z)) < 2.3:
					ok = true
					break
			if not ok:
				stuck.append(p.called)
	check(stuck.is_empty(), "%s: can't get to %s" % [id, ", ".join(stuck)])
	if city:
		var out := 0
		for s: Vector2i in seen:
			out += int(absf(s.x * STEP) > town.half.x + 1.0 or absf(s.y * STEP) > town.half.y + 1.0)
		for s: Vector2i in seen:
			if out and (absf(absf(s.x * STEP) - town.half.x) < 0.6 or absf(absf(s.y * STEP) - town.half.y) < 0.6):
				print("  %s half %s through %s" % [id, town.half, Vector2(s) * STEP])
		check(out == 0, "%s: a way out through the walls" % id)
	check(st.crowd.size() > 12, id + " has people in it")
	if city:
		for what in ["court", "inn"]:      # the rooms: everybody within reach, everybody answers, and you can get out
			st.go_in(what)
			var room: Town = st.town
			var on := flood(room, st.me.position)
			var far_ := []
			for p in st.crowd.duplicate():
				if p.talk.is_valid():
					if not on.keys().any(func(q): return Vector2(q.x * STEP, q.y * STEP).distance_to(Vector2(p.position.x, p.position.z)) < (2.4 if p.has_meta("kind") else 3.2)):
						far_.append(p.called)
					st.speak(p)
					await process_frame
					c.close()
			check(far_.is_empty(), "%s %s: can't get to %s" % [id, what, ", ".join(far_)])
			check(st.crowd.size() >= 5, "%s %s has people in it (%d)" % [id, what, st.crowd.size()])
			check(st.inside == what, "%s: talking keeps you in the %s" % [id, what])
			st.go_out()
			check(st.inside == "" and st.town == town, id + ": back in the street")
	c._go_out()
	await process_frame


const STEP := 0.75

## Everywhere that can be walked to, on a grid.
func flood(town: Town, start: Vector3) -> Dictionary:
	var first := Vector2i(roundi(start.x / STEP), roundi(start.z / STEP))
	var seen := {first: true}
	var edge: Array[Vector2i] = [first]
	var far := maxf(town.half.x, town.half.y) + 4.0 if town.is_city else 45.0
	while not edge.is_empty():
		var s: Vector2i = edge.pop_back()
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n := s + d
			var at := Vector3(n.x * STEP, 0, n.y * STEP)
			var gate := town.is_city and at.z < -town.half.y + 0.5 and absf(at.x) < 3.0        # the open gate is the one way out
			if not seen.has(n) and not gate and absf(at.x) < far and absf(at.z) < far and town.keep_out(at, 0.34).distance_to(at) < 0.12:
				seen[n] = true
				edge.append(n)
	return seen


func men(n: int, tier: int, cul: String) -> Array:
	var out: Array = []
	for i in n:
		out.append(World.soldier(cul, tier))
	return out


func storm(id: String, how: String) -> void:
	var c: Dictionary = World.data.cities[id]
	var town := Town.new()
	town.id = id
	town.size = float(c.people)
	town.siege = true
	root.add_child(town)
	var cul: String = World.data.realms[c.realm].culture
	var b := Battle.new(hash(id) % 1000)
	b.line_up_siege(Fort.new(town.half, town.wall_h, town.street, town.M.solids, how), men(45, 2, "hindustani"), men(40, 1, cul), {gear = {weapon = "talwar"}, hp = 100.0})
	b.brains[b.player.id] = Brain.new(b.player, 5)
	var steps := 0
	var through := 0
	while b.winner() < 0 and b.time < 420.0:
		b.step(1.0 / 30.0)
		steps += 1
		if not b.fort.is_open() and steps % 20 == 0:
			for f in b.fighters:
				through += int(f.alive() and f.team == 0 and b.fort.inside(f.pos))
		b.events.clear()
	var outside := 0
	for f in b.fighters:
		outside += int(f.alive() and f.perch <= 0.0 and f.pos.distance_to(b.fort.keep(f.pos, 0.34)) > 0.25)
	print("  %s by %s: winner %d after %.0f s, left %d v %d" % [id, how, b.winner(), b.time, b.count(0), b.count(1)])
	check(b.winner() >= 0, id + ": the siege ends")
	check(through == 0, id + ": nobody walks through a shut gate")
	check(outside == 0, "%s: nobody's in a wall (%d)" % [id, outside])
	town.free()
