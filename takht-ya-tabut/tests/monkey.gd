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
