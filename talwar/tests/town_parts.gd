extends SceneTree
## Which part of a street costs the most triangles. args: cities
func _init() -> void:
	await process_frame
	var app = load("res://main.tscn").instantiate()
	root.add_child(app)
	root.size = Vector2i(320, 180)
	app.hero = {name = "Test", sex = "m", age = 23, faith = "H", samaj = "rajputs", home = "delhi", past = "soldier", face = "-", wild = 1}
	app.begin()
	Look.hold = true
	for id in OS.get_cmdline_user_args():
		app.campaign.w.s.at = id
		app.campaign._enter(id)
		var st = app.campaign.street
		for i in 3: await process_frame
		var g := {}
		for n in st.find_children("*", "GeometryInstance3D", true, false):
			var up: Node = n
			var k := "other"
			while up != st and up != null:
				if up is Field: k = "field"; break
				if up is Person: k = "people" if up != st.me else "me"; break
				if up is HorseView: k = "horses"; break
				if up is Town: k = "town fine" if n.visibility_range_end > 50 else ("town props" if n.visibility_range_end > 0 else ("trees" if n.mesh.get_surface_count() > 1 else "town shell")); break
				up = up.get_parent()
			if not g.has(k): g[k] = []
			g[k].append(n)
		var count := func() -> Array:
			for i in 3: await RenderingServer.frame_post_draw
			return [Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)]
		for oc in [true, false, true]:
			root.use_occlusion_culling = oc
			for i in 6: await RenderingServer.frame_post_draw
			var q: Array = await count.call()
			print("PARTS occlusion ", oc, " ", q)
		var all: Array = await count.call()
		var out := "%s all %d k / %d draws" % [id, all[0], all[1]]
		for k in g:
			var was: Array = g[k].map(func(n): return n.visible)
			for n in g[k]: n.visible = false
			var c: Array = await count.call()
			for i in was.size(): g[k][i].visible = was[i]
			out += " | %s %d k / %d" % [k, all[0] - c[0], all[1] - c[1]]
		Look.lamp.shadow_enabled = false
		var c: Array = await count.call()
		print("PARTS ", out, " | shadows ", int(all[0] - c[0]), " k / ", int(all[1] - c[1]))
		app.campaign._go_out()
		await process_frame
	quit()
