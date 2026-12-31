extends SceneTree
## A sheet of made-up faces. -- folder m|f
func _init() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args()
	root.size = Vector2i(1280, 720)
	var g := GridContainer.new()
	g.columns = 5
	root.add_child(g)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var i := 0
	for k in ["afghans", "rajputs", "brahmins", "marathas", "forest", "turks", "jats", "firangis", "weavers", "khatris"]:
		var own := Own.roll(a[1], k, rng)
		if a[1] == "m": own.beard = i % 8
		if i % 4 == 1: own.mark.append("scar")
		if i % 4 == 2: own.mark.append("tilak" if a[1] == "m" else "bindi")
		var o := {own = own, coat = ["jama", "kurta", "mail"][i % 3], hat = (["rajput", "none", "plain", "mughal"] if a[1] == "m" else ["veil", "none"])[i % (4 if a[1] == "m" else 2)]}
		g.add_child(Studio.new().setup(Gear.look_of(o, a[1], "a3301f", i * 0.13), 250))
		i += 1
	for n in 12:
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/faces_%s.png" % [a[0], a[1]])
	quit()
