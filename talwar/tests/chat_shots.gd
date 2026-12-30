extends SceneTree
## A passer-by talking, and your own face in the street and in a fight. args: folder


func _init() -> void:
	await process_frame
	var dir := OS.get_cmdline_user_args()[0]
	seed(8)
	var app = load("res://main.tscn").instantiate()
	root.add_child(app)
	app._new_hero()
	app.hero.name = "Arjun"
	Story.roll(app.hero)
	app.creator = null
	app.begin()
	var c: Campaign = app.campaign
	c._enter("delhi")
	var st: TownScene = c.street
	for i in 20: await process_frame
	var p: Person = st.crowd.filter(func(x): return x.get_meta("kind", "") in ["porter", "clerk", "soldier", "farmer", "mulla"])[0]
	st.me.position = p.position + Vector3(0.5, 0, -1.9)
	st.look = 0.0
	st.near = p
	st.speak(p)
	for i in 8: await process_frame
	root.get_texture().get_image().save_png(dir + "/chat.png")
	st.cam.set_process(false)
	st.set_process(false)
	st.me.rotation.y = 0.0
	st.cam.position = st.me.position + Vector3(0.35, 1.65, 1.3)
	st.cam.look_at(st.me.position + Vector3(0, 1.52, 0))
	st.me.visible = true
	for i in 3: await process_frame
	root.get_texture().get_image().save_png(dir + "/me.png")
	quit()
