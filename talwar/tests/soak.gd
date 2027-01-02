extends SceneTree
## A robot plays for a long time: rides, walks about, talks, presses whatever button is there, and fights. Any script error is a crash waiting to happen.
## godot --headless --path . -s res://tests/soak.gd -- seed rounds
var app
var r := RandomNumberGenerator.new()
var pressed := 0
var trail: Array = []


func buttons(n: Node, out: Array) -> Array:
	for c in n.get_children():
		if c.is_queued_for_deletion() or (c is CanvasItem and not c.visible):
			continue
		if c is Button and not c.disabled:
			out.append(c)
		buttons(c, out)
	return out


func press(within: Node, avoid: Array = []) -> bool:
	var all := buttons(within, []).filter(func(b): return not avoid.any(func(a): return b.text.begins_with(a)))
	if all.is_empty():
		return false
	var b: Button = all[r.randi() % all.size()]
	trail.append(b.text)
	if trail.size() > 14:
		trail.pop_front()
	pressed += 1
	b.pressed.emit()
	return true


func frames(n: int) -> void:
	for i in n:
		await process_frame


func fight() -> void:
	var s = app.scene
	if s == null:
		return
	app.bot = true
	trail.append("[fight %d v %d]" % [s.spec.mine.size() + 1, s.spec.theirs.size()])
	var from := Time.get_ticks_msec()
	while app.scene and Time.get_ticks_msec() - from < 25000:
		Engine.time_scale = 8.0
		await process_frame
		if app.scene and app.scene.battle and r.randf() < 0.0008:
			app.scene.finish(true)
	Engine.time_scale = 1.0
	if app.scene:
		app.scene.finish(true)
	app.bot = false
	await frames(3)


func _init() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args()
	r.seed = int(a[0])
	seed(r.seed)
	app = load("res://main.tscn").instantiate()
	root.add_child(app)
	await process_frame
	app.practice.size = r.randi() % 2
	var faiths := ["H", "M", "S", "J", "X"]
	app.hero = {name = "Soak", sex = "f" if r.randf() < 0.4 else "m", age = 23, faith = faiths[r.randi() % 5], samaj = "rajputs", home = World.data.cities.keys()[r.randi() % World.data.cities.size()], past = "soldier", face = "-", wild = r.randi() % 3}
	app.begin()
	var c = app.campaign
	c.w.s.money = 60000
	c.w.s.renown = 400.0
	if a.size() > 2:       # a sailor: owns a ship, and is mostly at sea
		var port: String = Abroad.PORTS[r.randi() % Abroad.PORTS.size()]
		Abroad.buy(c.w, Abroad.SHIPS.keys()[r.randi() % 3], port)
		c.w.s.pos = World.data.cities[port].at
	var from := Time.get_ticks_msec()
	for round_ in int(a[1]):
		c = app.campaign
		if c == null:
			app._load_game() if FileAccess.file_exists(app.SAVE) else app.begin()
			c = app.campaign
		await frames(2)
		if app.scene:
			await fight()
			continue
		if app.screen:
			if not press(app.screen, ["Quit", "Save and leave", "Fast", "Best", "Automatic", "Full screen", "Window"]) or r.randf() < 0.3:
				app._clear()
			continue
		if c.open:
			if not press(c.host):
				c.close()
			continue
		if c.street:
			var st = c.street
			for i in 6:
				st.walk(Vector2(r.randf_range(-1, 1), 1), true, 0.05)
			var talkers: Array = st.crowd.filter(func(p): return p.talk.is_valid())
			var x := r.randf()
			if x < 0.75 and talkers.size():
				var p = talkers[r.randi() % talkers.size()]
				trail.append("[talk %s]" % p.called)
				st.me.position = p.position + Vector3(0.8, 0, 0.8)
				await frames(2)
				st.speak(p)
			elif x < 0.85:
				c._go_out()
			else:
				press(c.top, ["Menu"])
			continue
		var x := r.randf()
		if a.size() > 2 and x < 0.7:
			var port: String = Abroad.PORTS[r.randi() % Abroad.PORTS.size()]
			if Abroad.afloat(c.w):
				trail.append("[steer to %s]" % port)
				Abroad.steer(c.w, Abroad.dock(port), port)
				for i in 40:
					if not c.open and not c.street and not app.busy():
						c._process(0.1)
			else:
				var mine: Array = c.w.s.ships.filter(func(v): return v.job == "" and v.port != "")
				if mine.size():
					trail.append("[board at %s]" % mine[0].port)
					c.w.s.pos = World.data.cities[mine[0].port].at
					Abroad.board(c.w, mine[0].port, "", mine[0])
				else:
					trail.append("[harbour %s]" % port)
					c.w.s.pos = World.data.cities[port].at
					c._ride(c.w.s.pos, port, -1)
			await frames(2)
			continue
		if x < 0.2:
			press(c.top)
		elif x < 0.6:
			var id: String = World.data.cities.keys()[r.randi() % World.data.cities.size()] if r.randf() < 0.6 else World.data.villages.keys()[r.randi() % World.data.villages.size()]
			trail.append("[to %s]" % id)
			c.w.s.pos = World.data.cities[id].at if World.data.cities.has(id) else World.data.villages[id].at
			c._ride(c.w.s.pos, id, -1)
			await frames(3)
		else:
			trail.append("[days pass]")
			c.waiting = true
			for i in 30:
				if not c.open and not c.street and not app.busy():
					c._process(0.1)
			c.waiting = false
		if round_ % 100 == 0:
			print("SOAK %d: round %d, day %d, %d s, memory %d MB, objects %d, nodes %d, orphans %d" % [r.seed, round_, c.w.s.day, (Time.get_ticks_msec() - from) / 1000, OS.get_static_memory_usage() / 1048576, Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)])
	print("SOAK %d done: %d buttons, day %d, memory %d MB, nodes %d, orphans %d" % [r.seed, pressed, app.campaign.w.s.day if app.campaign else -1, OS.get_static_memory_usage() / 1048576, Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)])
	quit()
