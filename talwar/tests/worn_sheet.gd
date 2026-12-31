extends SceneTree
## People in the new gear, close up. godot --path . -s res://tests/worn_sheet.gd -- <folder> hold|swing|war|court|women
var views: Array[FighterView] = []

const HOLD := [{weapon = "katar", shield = "madu"}, {weapon = "pata"}, {weapon = "hengdang"}, {weapon = "tabarzin"}, {weapon = "gandasa"}, {weapon = "trishul"}, {weapon = "rapier"}, {weapon = "sang", shield = "naga"}]
const WAR := [{weapon = "tegha", shield = "rhino", coat = "brigandine", hat = "zhelmet", hands = "dastana", boots = "greaves", jewel = "tigerclaw"}, {weapon = "shashpar", shield = "ambar", coat = "sangamail", hat = "plumed", hands = "giltarm", boots = "mailboots"}, {weapon = "steelbow", side = "zaghnal", coat = "jaushan", hat = "coif", hands = "bracer", boots = "ridingboots"},
	{weapon = "firangi", shield = "target", coat = "buff", hat = "morion", boots = "ridingboots"}, {weapon = "bhuj", shield = "cane", coat = "tigercoat", hat = "padcap", jewel = "tigerclaw"}, {weapon = "dhup", coat = "peti", hat = "peshwai", hands = "mailglove", boots = "sandals"}]
const COURT := [{coat = "kimkhwab", hat = "kalgi", jewel = "mala", jewel2 = "sarpech", hands = "bangles", boots = "mojari"}, {coat = "baburcoat", hat = "karakul", jewel = "kohinoor", boots = "ridingboots"}, {coat = "kanchi", hat = "mukut", jewel = "kundan", boots = "paduka"}, {coat = "muslin", hat = "pearls", jewel = "emerald", boots = "juttis"}, {coat = "muga", hat = "jaapi", jewel = "rudraksha", boots = "sandals"}, {coat = "khilat", hat = "mughal", jewel = "timurruby", jewel2 = "sarpech", boots = "mojari"}]
const WOMEN := [{coat = "paithani", hat = "diadem", jewel = "mala", jewel2 = "nath", hands = "bangles", boots = "juttis"}, {coat = "lehenga", hat = "odhni", jewel = "kundan", hands = "bangles", boots = "nayakshoes"}, {coat = "plate", hat = "plumed", hands = "dastana", boots = "greaves", weapon = "talwar", shield = "steel"}, {coat = "padded", hat = "zhelmet", hands = "bracer", boots = "ridingboots", weapon = "bow"}, {coat = "kimkhwab", hat = "pearls", jewel = "emerald", boots = "mojari"}, {coat = "brigandine", hat = "coif", boots = "mailboots", weapon = "durgavati"}]

func _init() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args()
	var mode: String = a[1]
	var ks: Array = {hold = HOLD, swing = HOLD, war = WAR, court = COURT, women = WOMEN}[mode]
	var world := Node3D.new()
	root.add_child(world)
	world.add_child(Field.new())
	Look.apply(root)
	var cam := Camera3D.new()
	world.add_child(cam)
	cam.fov = 30
	var b := Battle.new(3)
	FighterView.COLOURS = [Color("c8262c"), Color("2f6f5a")]
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for i in ks.size():
		var k: Dictionary = ks[i].duplicate()
		var sex := "f" if mode == "women" else "m"
		k.merge({coat = "jama", hat = "plain", weapon = "khanjar", own = Own.roll(sex, "rajputs", rng)})
		var f := b._recruit(0, {skill = 0.5, gear = k, roll = i * 0.23, sex = sex}, Vector3((i - (ks.size() - 1) / 2.0) * 1.15, 0, 0))
		f.yaw = 0.25 if mode != "swing" else 0.7
		if mode == "swing":
			f.state = Fighter.State.SWING
			f.dir = [Combat.Dir.THRUST, Combat.Dir.RIGHT, Combat.Dir.UP, Combat.Dir.UP, Combat.Dir.LEFT, Combat.Dir.THRUST, Combat.Dir.THRUST, Combat.Dir.THRUST][i]
			f.t = 0.16
		var v := FighterView.new()
		world.add_child(v)
		v.setup(f)
		views.append(v)
	RenderingServer.render_loop_enabled = false
	for n in 50:
		await process_frame
		for v in views:
			v.sync(1.0 / 60.0, 1.0)
	RenderingServer.render_loop_enabled = true
	if a.size() > 2:      # just one of them, close
		var p := views[int(a[2])].position
		cam.position = p + Vector3(0.5, 1.4, 2.9)
		cam.look_at(p + Vector3(0, 1.1, 0))
	else:
		cam.position = Vector3(0, 1.35, 9.6 if ks.size() > 6 else 7.6)
		cam.look_at(Vector3(0, 1.0, 0))
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(a[0] + "/" + mode + ".png")
	quit()
