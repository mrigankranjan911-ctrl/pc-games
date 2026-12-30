extends SceneTree
## Presses random buttons on the real screens: godot --headless --path . -s res://tests/monkey.gd -- <seed> <presses>
## Any script error in the output is a failure.

func _initialize() -> void:
	run()


func buttons(n: Node, out: Array) -> void:
	if n is CanvasItem and not n.visible: return
	if n is Button and not n.disabled: out.append(n)
	for c in n.get_children(): buttons(c, out)


func run() -> void:
	var a := OS.get_cmdline_user_args()
	seed(int(a[0]))
	var m: Control = load("res://main.tscn").instantiate()
	m.set("testing", true)
	root.add_child(m)
	await process_frame
	if a.size() > 2 and a[2] == "crown":
		m.g = Sim.new()
		m.g.new_career(Career.ORIGIN.keys()[int(a[0]) % 8], Career.COURT.keys()[int(a[0]) % 5], "", "Wild", int(a[0]))
		m.g.S.queue.clear()
		for p in m.g.owned(m.g.career.patron()): m.g.career.add_support(p, 60)
		m.g.career.seize()
		m.g.S.gold = 400.0
		m.g.S.iqbal = 90.0
		for i in 20: m.g.war.annex(m.g.pick(m.g.war.neighbours().map(func(r): return m.g.owned(r)[0])))
		m.g.S.queue.clear()
		m.start_play()
		for i in 3: await process_frame
	var months := 0
	var games := 0
	var pages := {}
	for i in int(a[1]):
		var b := []
		buttons(m.modal if m.modal.get_child_count() else m, b)
		b = b.filter(func(x): return not x.text in ["Leave"] and not x.text.begins_with("Full screen"))
		if b.is_empty():
			print("FAILED: a screen with no way out")
			break
		if m.modal.get_child_count() == 0 and randf() < .45:
			m._pick(Data.order[randi() % Data.order.size()] if randf() < .5 else m.g.S.cap)
			if randf() < .3: m._order(Data.order[randi() % Data.order.size()])
			m.speed = 3
			m.clock = 9
			var t: int = m.g.S.t
			m._process(1)
			months += int(m.g.S.t != t)
		else:
			var x: Button = b[randi() % b.size()]
			if x.text.begins_with("Begin"): games += 1
			x.pressed.emit()
		pages[m.page] = true
		await process_frame
		await process_frame
	print("monkey %s: %d months, %d games, pages %s" % [a[0], months, games, pages.keys()])
	quit()
