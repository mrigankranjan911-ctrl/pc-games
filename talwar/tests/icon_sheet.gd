extends SceneTree
## Takes the pictures in assets/icons. godot --path . -s res://tests/icon_sheet.gd -- <folder> [name...]

var view := SubViewport.new()
var cam := Camera3D.new()
var stage: Node3D
var M: Masonry
var want: Array
var out: String

func _init() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args()
	out = a[0]
	want = Array(a.slice(1))
	World.load_data()
	view.size = Vector2i(512, 512)
	view.transparent_bg = true
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_8X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	view.add_child(cam)
	cam.projection = Camera3D.PROJECTION_PERSPECTIVE
	cam.fov = 22
	cam.near = 0.02
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.2, 0.15, 0.12)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.80, 0.72, 0.66)
	env.ambient_light_energy = 0.75
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	var we := WorldEnvironment.new()
	we.environment = env
	view.add_child(we)
	for l in [[Vector3(-38, -35, 0), Color(1.0, 0.93, 0.82), 1.5], [Vector3(-15, 150, 0), Color(0.65, 0.76, 1.0), 0.9]]:
		var s := DirectionalLight3D.new()
		s.rotation_degrees = l[0]
		s.light_color = l[1]
		s.light_energy = l[2]
		s.shadow_enabled = l[2] > 1.0
		s.directional_shadow_max_distance = 12.0
		view.add_child(s)
	if not want.is_empty() and want[0] == "legends":      # pictures for the legends that nobody has painted
		for id: String in want.slice(1):
			await legend(id)
		quit()
		return
	for g: String in World.data.goods:
		await shoot("goods_" + g, func(): _good(g), Vector3(0.55, 0.62, -1.0), 1.12)
	for w: String in Gear.WEAPONS:
		await shoot("weapon_" + w, func(): _weapon(w), Vector3(0, 0, -1), 1.03)
	for s: String in Gear.SHIELDS:
		await shoot("shield_" + s, func(): _part("shield_" + Gear.SHIELDS[s].model, Color("a3301f")), Vector3(0.0, 0.0, 0.0), 1.1)
	for h: String in Gear.HATS:
		if h != "none":
			await shoot("hat_" + h, func(): _part("hat_" + Gear.HATS[h].model, Color(Gear.HATS[h].get("dye2", "a3301f"))), Vector3(0.65, 0.22, 1.0), 1.12)
	for c: String in Gear.COATS:
		for sx in ["m", "f"]:
			await shoot("coat_" + c + ("_f" if sx == "f" else ""), func(): _coat(c, sx), Vector3(0.25, 0.05, 1.0), 0.0)
	for x in [["hands", Gear.HANDS, Vector3(0.1, 1.0, 0.75)], ["boots", Gear.BOOTS, Vector3(0.75, 0.45, 1.0)], ["jewel", Gear.JEWELS, Vector3(0.15, 0.35, 1.0)]]:
		for g: String in x[1]:
			var from: Vector3 = x[2]
			if g in ["signet", "tansenring", "zihgir"]:
				from = Vector3(0.9, 0.5, 0.5)
			await shoot(x[0] + "_" + g, func(): _worn(x[1][g].model), from, 1.1)
	for h: String in Gear.HORSES:
		await shoot("horse_" + h, func(): _horse(h), Vector3(1.0, 0.16, 0.75), 1.0)
	quit()


func shoot(name_: String, build: Callable, from: Vector3, room: float) -> void:
	if not want.is_empty() and not want.any(func(x): return name_.begins_with(x)):
		return
	stage = Node3D.new()
	view.add_child(stage)
	M = Masonry.new()
	build.call()
	M.meshes(stage)
	for l: DirectionalLight3D in view.find_children("*", "DirectionalLight3D", true, false):
		l.light_energy = (1.5 if l.shadow_enabled else 0.9) * (0.72 if name_.begins_with("coat") else 1.0)
	for i in 3:
		await process_frame
	var box := AABB()
	var first := true
	for m: VisualInstance3D in stage.find_children("*", "VisualInstance3D", true, false):
		var b := m.global_transform * m.get_aabb()
		box = b if first else box.merge(b)
		first = false
	if name_.begins_with("shield"):      # shields look along whichever way they're thinnest
		var s := box.size
		from = Vector3(1, 0.12, 0.35) if s.x < s.z and s.x < s.y else (Vector3(0.35, 0.12, 1) if s.z < s.y else Vector3(0.1, 1, 0.3))
		print(name_, s)
	if room == 0.0:      # coats: neck to thigh
		box = AABB(Vector3(-0.42, 0.62, -0.2), Vector3(0.84, 0.86, 0.4))
		room = 0.80
	var r := box.size.length() * 0.5 * room
	if name_.begins_with("horse"):
		r = box.size.length() * 0.42
	if name_.begins_with("weapon"):
		r = maxf(box.size.x, box.size.y) * 0.5 * 1.12
		if name_.begins_with("weapon") and Gear.WEAPONS[name_.substr(7)].has("pole"):
			box = AABB(Vector3(-0.72, -0.02, -0.1), Vector3(0.74, 0.74, 0.2))
			r = 0.40
	var mid := box.get_center()
	cam.position = mid + from.normalized() * r / tan(deg_to_rad(11.0))
	cam.look_at(mid)
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var im := view.get_texture().get_image()
	im.convert(Image.FORMAT_RGBA8)
	var used := im.get_used_rect()
	var side := mini(512, int(maxf(used.size.x, used.size.y) * 1.06))
	if room != 0.80:
		var c := used.get_center()
		var sq := Image.create_empty(side, side, false, Image.FORMAT_RGBA8)
		sq.blit_rect(im, Rect2i(c - Vector2i(side / 2, side / 2), Vector2i(side, side)), Vector2i.ZERO)
		im = sq
	im.resize(160, 160, Image.INTERPOLATE_LANCZOS)
	im.fix_alpha_edges()
	im.save_webp(out + "/" + name_ + ".webp", true, 0.88)
	stage.queue_free()
	await process_frame


## One of them on a cloth, by lamplight.
func legend(id: String) -> void:
	var l: Dictionary = Legends.all[id]
	want = ["nothing"]
	stage = Node3D.new()
	view.add_child(stage)
	M = Masonry.new()
	match l.slot:
		"shield": _part("shield_" + Gear.SHIELDS[id].model, Color("a3301f"))
		"horse": _horse(id)
		_: _weapon(id)
	for i in 2: await process_frame
	var box := AABB()
	var first := true
	for m: VisualInstance3D in stage.find_children("*", "VisualInstance3D", true, false):
		var b := m.global_transform * m.get_aabb()
		box = b if first else box.merge(b)
		first = false
	var mid := box.get_center()
	var big := maxf(box.size.x, box.size.y) * 0.5
	var back := Node3D.new()
	view.add_child(back)
	var C := Masonry.new()
	var horse: bool = l.slot == "horse"
	var dye: Color = {thatta = Color(0.10, 0.28, 0.44), benares = Color(0.52, 0.10, 0.16), masulipatnam = Color(0.44, 0.14, 0.12), kandahar = Color(0.38, 0.22, 0.14), kathmandu = Color(0.20, 0.10, 0.10), leh = Color(0.46, 0.14, 0.12), bastar = Color(0.20, 0.28, 0.16), mrauku = Color(0.50, 0.12, 0.10), kandy = Color(0.62, 0.42, 0.12), colombo = Color(0.16, 0.20, 0.34), surat = Color(0.22, 0.16, 0.30)}.get(l.city, Color(0.5, 0.15, 0.12))
	var away := Vector3(0, 0, 1)
	if l.slot == "shield": away = Vector3(-1, 0, 0) if box.size.x < box.size.z else Vector3(0, 0, -1)
	var r := Vector3.UP.cross(away)
	if horse:
		C.quad(mid + Vector3(-9, -mid.y, -9), mid + Vector3(9, -mid.y, -9), mid + Vector3(9, -mid.y, 9), mid + Vector3(-9, -mid.y, 9), Vector3.UP, Color(0.50, 0.38, 0.26), Masonry.EARTH)
	else:
		var o := mid + away * (maxf(0.12, (box.size * away).length() * 0.5) + 0.03)
		for i in 7:      # folds
			var x0 := (i - 3.5) * big * 0.9
			var x1 := x0 + big * 0.9
			var z0 := away * big * (0.06 if i % 2 else 0.0)
			var z1 := away * big * (0.0 if i % 2 else 0.06)
			C.quad(o + r * x0 + Vector3(0, big * 2.2, 0) + z0, o + r * x1 + Vector3(0, big * 2.2, 0) + z1, o + r * x1 - Vector3(0, big * 2.2, 0) + z1, o + r * x0 - Vector3(0, big * 2.2, 0) + z0, -away, dye, Masonry.BROCADE)
	C.meshes(back)
	view.size = Vector2i(900, 600)
	cam.fov = 26
	var from := (Vector3(-0.75, 0.16, 1.0) if horse else -away + r * 0.22 + Vector3(0, 0.16, 0)).normalized()
	cam.position = mid + from * (box.size.length() * 0.5 if horse else big * 1.16) / tan(deg_to_rad(13.0))
	cam.look_at(mid)
	for s: DirectionalLight3D in view.find_children("*", "DirectionalLight3D", true, false):
		s.look_at_from_position(Vector3.ZERO, -from.rotated(Vector3.UP, 0.7 if s.shadow_enabled else -1.0) - Vector3(0, 0.7 if s.shadow_enabled else 0.2, 0))
		s.light_energy = 1.5 if s.shadow_enabled else 0.35
	for i in 5: await process_frame
	await RenderingServer.frame_post_draw
	var im := view.get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	for y in 600:      # darker at the edges, like a lamp
		for x in 900:
			var d := Vector2((x - 420) / 560.0, (y - 270) / 400.0).length()
			im.set_pixel(x, y, im.get_pixel(x, y) * Color(1.06, 1.0, 0.90) * clampf(1.25 - d * 0.75, 0.25, 1.1))
	im.save_jpg(out + "/" + id + ".jpg", 0.9)
	stage.queue_free()
	back.queue_free()
	await process_frame


func _part(file: String, dye2: Color) -> Node3D:
	var n := People.scene(file)
	People.paint(n, People.cloth(Color("8a5a3a"), Color("e8dcc0"), dye2, 0.9))
	stage.add_child(n)
	return n


func _weapon(w: String) -> void:
	var p := _part("arm_" + Gear.WEAPONS[w].model, Color("a3301f"))
	for mi: MeshInstance3D in p.find_children("*", "MeshInstance3D", true, false):
		mi.set_instance_shader_parameter("wear", Gear.WEAPONS[w].get("wear", 0.0))
	if Gear.WEAPONS[w].get("bow", false):
		var q := _part("arm_quiver", Color("a3301f"))
		q.position = Vector3(0.26, -0.05, 0.26)
	if Gear.WEAPONS[w].has("punch"):      # its blade runs out of the knuckles
		for n in stage.get_children():
			if n is Node3D and not n is MultiMeshInstance3D:
				n.transform = Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3.ZERO) * n.transform
	# lie it corner to corner, broad side on
	var box := AABB()
	var first := true
	for m: VisualInstance3D in stage.find_children("*", "VisualInstance3D", true, false):
		var b := m.global_transform * m.get_aabb()
		box = b if first else box.merge(b)
		first = false
	print(w, " ", box.size)
	var keep := box.size.y
	if Gear.WEAPONS[w].has("pole"):      # the business end is enough
		keep = 1.0
	var flat := Node3D.new()
	view.add_child(flat)
	for n in stage.get_children():
		if n is Node3D and not n is MultiMeshInstance3D:
			var t: Transform3D = n.transform
			t.origin.y -= box.end.y - keep
			t = Transform3D(Basis(Vector3.UP, 0.0 if box.size.x >= box.size.z else PI / 2.0), Vector3.ZERO) * t
			t = Transform3D(Basis(Vector3.BACK, PI / 4.0), Vector3.ZERO) * t
			n.transform = t
	flat.queue_free()


func _coat(c: String, sx: String) -> void:
	var look := Gear.look_of({coat = c, hat = "none"}, sx, "d9a441", 0.3)
	if not Gear.COATS[c].has("dye"):
		look.dye = {kurta = "e8dcc0", jama = "2f5a7a", padded = "8a3a2a", mail = "5a2a2a", plate = "3a2a4a"}.get(c, "8a6a4a")
	look.head = sx + "1"
	var p := People.make(look)
	stage.add_child(p.node)
	for k in p.face:
		p.face[k].visible = false


## A pair of boots, a jewel, one bracer: by itself, where it would be on you.
func _worn(what: String) -> void:
	var n := People.scene("worn_%s_m" % what)
	People.paint(n, People.cloth(Color("8a5a3a"), Color("e8dcc0"), Color("a3301f"), 0.0))
	stage.add_child(n)
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		if str(mi.name) in ["lowerarm_r", "hand_r"]:
			mi.free()


func _horse(h: String) -> void:
	var v := HorseView.new()
	v.setup(Horse.new(Gear.HORSES[h], 0.0), "a3301f")
	stage.add_child(v)


# --- Goods -----------------------------------------------------------------

func _sack(at: Vector3, c: Color, heap: Color, s := 1.0) -> void:
	var u := Vector3.UP
	M.lathe(at, [Vector2(0.16 * s, 0), Vector2(0.25 * s, 0.08 * s), Vector2(0.26 * s, 0.24 * s), Vector2(0.20 * s, 0.38 * s), Vector2(0.235 * s, 0.44 * s), Vector2(0.21 * s, 0.46 * s)], 16, c, Masonry.CLOTH)
	M.lathe(at + u * 0.40 * s, [Vector2(0.21 * s, 0), Vector2(0.16 * s, 0.08 * s), Vector2(0.07 * s, 0.14 * s), Vector2(0.0, 0.155 * s)], 16, heap, Masonry.EARTH)


func _bowl(at: Vector3, heap: Color, s := 1.0, code := Masonry.EARTH) -> void:
	M.lathe(at, [Vector2(0.09 * s, 0), Vector2(0.11 * s, 0.02 * s), Vector2(0.22 * s, 0.11 * s), Vector2(0.25 * s, 0.17 * s), Vector2(0.23 * s, 0.17 * s)], 18, Color(0.80, 0.56, 0.24), Masonry.METAL)
	M.lathe(at + Vector3(0, 0.15 * s, 0), [Vector2(0.23 * s, 0), Vector2(0.15 * s, 0.06 * s), Vector2(0.0, 0.10 * s)], 18, heap, code)


func _bolt(at: Vector3, size: Vector3, c: Color, code: int) -> void:      # folded cloth
	for i in 4:
		var h := size.y / 4.0
		M.box(at + Vector3((i % 2) * 0.012, i * h, 0), Vector3(size.x, h * 0.86, size.z), c.darkened(0.05 * (i % 2)), code)
		M.box(at + Vector3((i % 2) * 0.012, i * h + h * 0.86, 0), Vector3(size.x * 0.985, h * 0.14, size.z * 0.985), c.darkened(0.45 if code != Masonry.PLAIN else 0.14), code)


func _ball(at: Vector3, r: float, c: Color, code: int, n := 10) -> void:
	var p: Array = []
	for i in 7:
		var a := PI * i / 6.0
		p.append(Vector2(sin(a) * r, (1.0 - cos(a)) * r))
	M.lathe(at, p, n, c, code)


func _good(g: String) -> void:
	var jute := Color(0.70, 0.56, 0.36)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(g)
	match g:
		"grain": _sack(Vector3.ZERO, jute, Color(0.86, 0.66, 0.28))
		"rice": _sack(Vector3.ZERO, jute.lightened(0.15), Color(0.97, 0.95, 0.88))
		"lentils": _sack(Vector3.ZERO, jute.darkened(0.1), Color(0.90, 0.44, 0.12))
		"salt":
			_sack(Vector3.ZERO, Color(0.62, 0.60, 0.56), Color(0.98, 0.98, 1.0))
			for i in 3:
				M.box(Vector3(0.33, i * 0.0, -0.18 + i * 0.16), Vector3(0.13, 0.13, 0.13), Color(0.96, 0.92, 0.92), Masonry.MARBLE)
		"pepper": _sack(Vector3.ZERO, jute, Color(0.10, 0.08, 0.07))
		"fruit":
			M.prop("wooden_crate_01", Vector3.ZERO, 0.2, 1.0)
			for i in 14:
				M.prop(["food_pomegranate_01", "food_apple_01", "food_pomegranate_01"][i % 3], Vector3((i % 4) * 0.12 - 0.18, 0.20 + (i / 8) * 0.07, (i / 4 % 2) * 0.13 - 0.08 + rng.randf() * 0.03), i * 1.7, 1.35)
			M.prop("bananas", Vector3(0.05, 0.30, -0.12), 0.6, 1.2)
		"meat":      # strips on a cord
			for q: float in [-0.36, 0.36]:
				M.box(Vector3(q, 0, 0), Vector3(0.045, 0.62, 0.045), Color(0.42, 0.28, 0.16), Masonry.WOOD)
			M.box(Vector3(0, 0.56, 0), Vector3(0.84, 0.035, 0.035), Color(0.42, 0.28, 0.16), Masonry.WOOD)
			for i in 6:
				var l := 0.28 + rng.randf() * 0.13
				M.box(Vector3(-0.27 + i * 0.108, 0.56 - l, -0.01), Vector3(0.075, l, 0.03), Color(0.44, 0.12, 0.08).lightened(rng.randf() * 0.10), Masonry.OLD)
		"ghee":
			M.lathe(Vector3.ZERO, [Vector2(0.10, 0), Vector2(0.23, 0.10), Vector2(0.25, 0.22), Vector2(0.15, 0.36), Vector2(0.18, 0.42), Vector2(0.155, 0.42)], 18, Color(0.62, 0.33, 0.18), Masonry.MUD)
			M.lathe(Vector3(0, 0.40, 0), [Vector2(0.155, 0), Vector2(0.10, 0.045), Vector2(0, 0.06)], 16, Color(1.0, 0.82, 0.30), Masonry.PLAIN)
			M.lathe(Vector3(0.30, 0, -0.16), [Vector2(0.06, 0), Vector2(0.11, 0.05), Vector2(0.10, 0.05)], 14, Color(0.80, 0.56, 0.24), Masonry.METAL)
			M.lathe(Vector3(0.30, 0.04, -0.16), [Vector2(0.10, 0), Vector2(0, 0.02)], 14, Color(1.0, 0.80, 0.28), Masonry.PLAIN)
		"sugar":      # cones of jaggery
			for p in [Vector3(-0.17, 0, 0.05), Vector3(0.17, 0, 0.08), Vector3(0.0, 0, -0.17)]:
				M.lathe(p, [Vector2(0.15, 0), Vector2(0.15, 0.05), Vector2(0.06, 0.30), Vector2(0.0, 0.33)], 14, Color(0.72, 0.42, 0.14).lightened(rng.randf() * 0.15), Masonry.EARTH)
		"cotton":
			M.lathe(Vector3.ZERO, [Vector2(0.18, 0), Vector2(0.27, 0.10), Vector2(0.29, 0.24), Vector2(0.27, 0.25)], 16, Color(0.60, 0.42, 0.22), Masonry.THATCH)
			for i in 16:
				var a := i * 2.4
				_ball(Vector3(sin(a) * 0.06 * sqrt(i), 0.33 - 0.0072 * i, cos(a) * 0.06 * sqrt(i)), 0.075, Color(0.99, 0.98, 0.95), Masonry.PLAIN)
		"iron":
			for i in 6:
				var row := 0 if i < 3 else (1 if i < 5 else 2)
				var x: float = [-0.17, 0.0, 0.17, -0.085, 0.085, 0.0][i]
				M.box(Vector3(x, row * 0.105, 0), Vector3(0.15, 0.095, 0.46), Color(0.33, 0.34, 0.38), Masonry.METAL)
		"paper":
			for i in 9:
				M.box(Vector3(rng.randf_range(-0.012, 0.012), i * 0.022, rng.randf_range(-0.012, 0.012)), Vector3(0.44, 0.017, 0.32), Color(0.95, 0.89, 0.72).darkened(0.09 * (i % 2)), Masonry.PLAIN)
			M.box(Vector3(0, 0, 0), Vector3(0.05, 0.215, 0.335), Color(0.64, 0.16, 0.12), Masonry.PLAIN)
			M.box(Vector3(0, 0, 0), Vector3(0.455, 0.212, 0.05), Color(0.64, 0.16, 0.12), Masonry.PLAIN)
		"indigo":
			for i in 7:
				M.box([Vector3(-0.17, 0, 0.09), Vector3(0.02, 0, 0.09), Vector3(0.20, 0, 0.07), Vector3(-0.09, 0, -0.10), Vector3(0.11, 0, -0.10), Vector3(-0.06, 0.12, 0.02), Vector3(0.12, 0.12, 0.02)][i], Vector3(0.165, 0.115, 0.155), Color(0.07, 0.10, 0.36).lightened(rng.randf() * 0.10), Masonry.EARTH)
		"spice":
			for k in [[Vector3(-0.22, 0, 0.12), Color(0.95, 0.62, 0.08)], [Vector3(0.24, 0, 0.12), Color(0.72, 0.14, 0.06)], [Vector3(0.0, 0, -0.22), Color(0.42, 0.24, 0.10)]]:
				_bowl(k[0], k[1], 0.86)
		"silk":
			_bolt(Vector3(0, 0, 0), Vector3(0.50, 0.12, 0.32), Color(0.66, 0.08, 0.24), Masonry.BROCADE)
			_bolt(Vector3(0.02, 0.125, 0), Vector3(0.47, 0.12, 0.30), Color(0.10, 0.42, 0.36), Masonry.BROCADE)
			_bolt(Vector3(-0.01, 0.25, 0), Vector3(0.45, 0.11, 0.29), Color(0.86, 0.60, 0.14), Masonry.BROCADE)
		"muslin":
			for i in 3:
				_bolt(Vector3(0.01 * (i % 2), i * 0.11, 0), Vector3(0.48 - i * 0.02, 0.105, 0.31), Color(0.99, 0.98, 0.95), Masonry.PLAIN)
			M.box(Vector3(0.1, 0, 0), Vector3(0.045, 0.335, 0.325), Color(0.90, 0.72, 0.34), Masonry.PLAIN)
		"shawls":
			for i in 3:
				_bolt(Vector3(0.012 * (i % 2), i * 0.10, 0), Vector3(0.50, 0.095, 0.34), [Color(0.30, 0.12, 0.32), Color(0.88, 0.80, 0.64), Color(0.62, 0.16, 0.12)][i], Masonry.BROCADE if i != 1 else Masonry.CLOTH)
				for k in 11:      # the fringe
					M.box(Vector3(-0.23 + k * 0.046, i * 0.10 - 0.005, -0.185), Vector3(0.012, 0.055, 0.02), Color(0.93, 0.80, 0.50), Masonry.PLAIN)
		"saffron":
			_bowl(Vector3.ZERO, Color(0.66, 0.08, 0.03), 1.0)
			for i in 46:
				var a := i * 2.4
				var r := 0.030 * sqrt(i)
				M.box(Vector3(sin(a) * r, 0.245 - r * 0.42, cos(a) * r), Vector3(0.06 if i % 2 else 0.007, 0.010, 0.007 if i % 2 else 0.06), Color(0.82, 0.12 + 0.18 * rng.randf(), 0.03), Masonry.PLAIN)
		"pearls":
			_bowl(Vector3.ZERO, Color(0.72, 0.66, 0.62), 1.0, Masonry.PLAIN)
			for i in 26:
				var a := i * 2.4
				var r := 0.040 * sqrt(i)
				_ball(Vector3(sin(a) * r, 0.215 - r * 0.40, cos(a) * r), 0.036, Color(0.99, 0.96, 0.93), Masonry.MARBLE, 9)
		"gems":
			_bolt(Vector3.ZERO, Vector3(0.62, 0.05, 0.50), Color(0.16, 0.08, 0.10), Masonry.PLAIN)
			var cols := [Color(0.90, 0.04, 0.12), Color(0.04, 0.62, 0.30), Color(0.12, 0.24, 0.90), Color(0.95, 0.96, 1.0), Color(0.90, 0.04, 0.12)]
			for i in 5:
				var p: Vector3 = [Vector3(-0.17, 0.05, 0.08), Vector3(0.04, 0.05, 0.13), Vector3(0.20, 0.05, -0.02), Vector3(-0.03, 0.05, -0.10), Vector3(0.12, 0.05, -0.16)][i]
				var s: float = [0.11, 0.12, 0.10, 0.12, 0.08][i]
				M.lathe(p, [Vector2(0, 0), Vector2(s * 0.95, s * 0.75)], 8, cols[i].darkened(0.35), Masonry.PLAIN)
				M.lathe(p + Vector3(0, s * 0.75, 0), [Vector2(s * 0.95, 0), Vector2(s * 0.60, s * 0.42)], 8, cols[i], Masonry.PLAIN)
				M.lathe(p + Vector3(0, s * 1.17, 0), [Vector2(s * 0.60, 0), Vector2(0, 0.001)], 8, cols[i].lightened(0.35), Masonry.PLAIN)
		"opium":      # balls of it, wrapped in petals, in a crate
			M.box(Vector3(0, 0, 0), Vector3(0.62, 0.16, 0.46), Color(0.48, 0.32, 0.19), Masonry.WOOD)
			for i in 11:
				_ball(Vector3((i % 4) * 0.145 - 0.215 + (0.07 if i > 7 else 0.0), 0.13 if i < 8 else 0.235, (i / 4 % 2) * 0.17 - 0.085 + (0.085 if i > 7 else 0.0)), 0.078, Color(0.30, 0.17, 0.09).lightened(rng.randf() * 0.10), Masonry.EARTH, 11)
			for q: float in [-0.24, 0.24]:
				M.box(Vector3(0, 0, q), Vector3(0.64, 0.21, 0.025), Color(0.56, 0.39, 0.24), Masonry.WOOD)
		"cinnamon":   # quills, tied
			for i in 19:
				var ring := 0 if i == 0 else (1 if i < 7 else 2)
				var a := i * TAU / (6.0 if ring == 1 else 12.0)
				var at := Vector3(0, 0.16 + sin(a) * ring * 0.055, cos(a) * ring * 0.055)
				M.beam(at - Vector3(0.34 + rng.randf() * 0.03, 0, 0), at + Vector3(0.34 + rng.randf() * 0.03, 0, 0), 0.050, Color(0.62, 0.34, 0.16).lightened(rng.randf() * 0.14), Masonry.WOOD)
			for x: float in [-0.18, 0.18]:
				M.beam(Vector3(x - 0.02, 0.16, 0), Vector3(x + 0.02, 0.16, 0), 0.29, Color(0.84, 0.74, 0.52), Masonry.THATCH)
		"pashm":      # a great soft bale, tied with rope
			M.lathe(Vector3.ZERO, [Vector2(0.24, 0), Vector2(0.33, 0.09), Vector2(0.28, 0.20), Vector2(0.34, 0.32), Vector2(0.24, 0.46), Vector2(0, 0.50)], 14, Color(0.90, 0.85, 0.76), Masonry.CLOTH)
			M.lathe(Vector3(0, 0.185, 0), [Vector2(0.295, 0), Vector2(0.295, 0.03)], 14, Color(0.44, 0.30, 0.18), Masonry.THATCH)
			for i in 9:
				var a := i * 2.4
				_ball(Vector3(sin(a) * 0.055 * sqrt(i), 0.44 - 0.006 * i, cos(a) * 0.055 * sqrt(i)), 0.07, Color(0.95, 0.91, 0.84), Masonry.PLAIN)
		"carpets":    # two rolls and one laid out
			for i in 7:
				M.box(Vector3(0, 0, -0.16), Vector3(0.84 - i * 0.10, 0.012 + i * 0.003, 0.56 - i * 0.075), [Color(0.48, 0.06, 0.08), Color(0.90, 0.78, 0.54), Color(0.10, 0.14, 0.34), Color(0.90, 0.78, 0.54), Color(0.56, 0.08, 0.08), Color(0.12, 0.30, 0.26), Color(0.90, 0.72, 0.34)][i], Masonry.BROCADE if i % 2 == 0 else Masonry.PLAIN)
			for i in 2:
				var z := 0.24 + i * 0.16
				M.beam(Vector3(-0.40, 0.09, z), Vector3(0.40, 0.09, z), 0.16, [Color(0.60, 0.10, 0.10), Color(0.14, 0.20, 0.44)][i], Masonry.BROCADE)
				for x: float in [-0.41, 0.41]:
					M.beam(Vector3(x - 0.012, 0.09, z), Vector3(x + 0.012, 0.09, z), 0.15, Color(0.93, 0.84, 0.64), Masonry.PLAIN)
		"porcelain":
			var w := Color(0.95, 0.96, 0.98)
			var b := Color(0.13, 0.24, 0.62)
			M.lathe(Vector3(-0.16, 0, 0), [Vector2(0.09, 0), Vector2(0.20, 0.14), Vector2(0.22, 0.28), Vector2(0.12, 0.44), Vector2(0.075, 0.50), Vector2(0.12, 0.60), Vector2(0.10, 0.60)], 22, w, Masonry.PLAIN)
			for q: Array in [[0.10, 0.176, 0.014], [0.27, 0.2235, 0.03], [0.34, 0.187, 0.014], [0.49, 0.084, 0.02]]:
				M.lathe(Vector3(-0.16, q[0], 0), [Vector2(q[1], 0), Vector2(q[1] + 0.002, q[2])], 22, b, Masonry.PLAIN)
			for i in 8:
				var a := TAU * i / 8.0
				_ball(Vector3(-0.16 + cos(a) * 0.205, 0.165, sin(a) * 0.205), 0.030, b, Masonry.PLAIN, 7)
			M.lathe(Vector3(0.24, 0, -0.10), [Vector2(0.06, 0), Vector2(0.07, 0.03), Vector2(0.18, 0.12), Vector2(0.21, 0.17), Vector2(0.19, 0.17), Vector2(0.0, 0.10)], 22, w, Masonry.PLAIN)
			M.lathe(Vector3(0.24, 0.135, -0.10), [Vector2(0.189, 0), Vector2(0.200, 0.018)], 22, b, Masonry.PLAIN)
		"horses":
			var v := HorseView.new()
			v.setup(Horse.new(Gear.HORSES.marwari, 0.0), "a3301f")
			v.rotation.y = 2.2
			stage.add_child(v)
