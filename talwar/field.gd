class_name Field
extends Node3D
## The battleground. Seven kinds of land, each with its own ground, grass, trees, light and weather.

const SPAN := 240.0
const CELLS := 121
const LANDS := {
	plains = {soil = Color(0.72, 0.55, 0.36), sod = Color(0.58, 0.72, 0.34), grass = 0.62, tall = 1.0, low = Color(0.10, 0.14, 0.04), high = Color(0.34, 0.44, 0.17), dry = Color(0.55, 0.51, 0.27),
		trees = [["broad", 60], ["neem", 60], ["bush", 110]], leaf = Color(0.64, 0.64, 0.48), leaf2 = Color(0.84, 0.72, 0.43), rocks = 40, hills = 9.0, bumps = 0.7, sun = Color(1.0, 0.88, 0.70), sky = Color(0.25, 0.46, 0.74), haze = Color(0.90, 0.80, 0.66), fog = 0.0022},
	desert = {soil = Color(1.02, 0.76, 0.47), sod = Color(0.94, 0.76, 0.48), grass = 0.34, tall = 0.9, low = Color(0.30, 0.24, 0.10), high = Color(0.57, 0.42, 0.24), dry = Color(0.69, 0.57, 0.34),
		trees = [["babul", 54], ["bush", 70]], leaf = Color(0.67, 0.60, 0.41), leaf2 = Color(0.84, 0.68, 0.38), rocks = 60, hills = 15.0, bumps = 1.2, sun = Color(1.0, 0.90, 0.72), sky = Color(0.27, 0.50, 0.78), haze = Color(0.96, 0.83, 0.62), fog = 0.0030},
	hills = {soil = Color(0.70, 0.52, 0.38), sod = Color(0.70, 0.64, 0.34), grass = 0.55, tall = 1.15, low = Color(0.16, 0.15, 0.05), high = Color(0.48, 0.39, 0.18), dry = Color(0.65, 0.52, 0.27),
		trees = [["neem", 48], ["babul", 40], ["bush", 130]], leaf = Color(0.59, 0.57, 0.40), leaf2 = Color(0.84, 0.66, 0.36), rocks = 150, hills = 38.0, bumps = 1.5, sun = Color(1.0, 0.86, 0.66), sky = Color(0.26, 0.45, 0.72), haze = Color(0.88, 0.76, 0.62), fog = 0.0020},
	forest = {soil = Color(0.52, 0.38, 0.26), sod = Color(0.48, 0.56, 0.27), grass = 0.72, tall = 1.3, low = Color(0.05, 0.09, 0.03), high = Color(0.25, 0.33, 0.12), dry = Color(0.43, 0.42, 0.20),
		trees = [["sal", 210], ["broad", 60], ["bush", 170]], leaf = Color(0.50, 0.59, 0.40), leaf2 = Color(0.74, 0.71, 0.38), rocks = 50, hills = 22.0, bumps = 1.0, sun = Color(1.0, 0.93, 0.76), sky = Color(0.34, 0.54, 0.74), haze = Color(0.72, 0.78, 0.68), fog = 0.0048},
	delta = {soil = Color(0.50, 0.42, 0.31), sod = Color(0.46, 0.62, 0.28), grass = 0.84, tall = 1.25, low = Color(0.05, 0.12, 0.03), high = Color(0.29, 0.44, 0.14), dry = Color(0.47, 0.52, 0.22),
		trees = [["palm", 90], ["broad", 60], ["bush", 100]], leaf = Color(0.53, 0.66, 0.41), leaf2 = Color(0.76, 0.76, 0.41), rocks = 6, hills = 2.5, bumps = 0.4, sun = Color(1.0, 0.95, 0.84), sky = Color(0.42, 0.60, 0.76), haze = Color(0.80, 0.86, 0.84), fog = 0.0042},
	coast = {soil = Color(0.98, 0.82, 0.60), sod = Color(0.68, 0.72, 0.40), grass = 0.46, tall = 1.0, low = Color(0.12, 0.18, 0.05), high = Color(0.39, 0.45, 0.19), dry = Color(0.62, 0.57, 0.31),
		trees = [["palm", 130], ["bush", 90]], leaf = Color(0.62, 0.69, 0.44), leaf2 = Color(0.84, 0.76, 0.41), rocks = 22, hills = 4.0, bumps = 0.6, sun = Color(1.0, 0.94, 0.80), sky = Color(0.22, 0.52, 0.80), haze = Color(0.86, 0.88, 0.84), fog = 0.0022},
	mountain = {soil = Color(0.74, 0.72, 0.72), sod = Color(0.98, 1.0, 1.04), grass = 0.22, tall = 0.8, low = Color(0.20, 0.20, 0.10), high = Color(0.48, 0.39, 0.27), dry = Color(0.60, 0.52, 0.36),
		trees = [["deodar", 200], ["bush", 24]], leaf = Color(0.59, 0.64, 0.59), leaf2 = Color(0.80, 0.76, 0.59), rocks = 130, hills = 62.0, bumps = 1.4, sun = Color(1.0, 0.95, 0.90), sky = Color(0.20, 0.42, 0.74), haze = Color(0.84, 0.88, 0.94), fog = 0.0026},
}
const GROUND_SHADER := "
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D grassy : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dirt : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ground_mask : filter_linear_mipmap, repeat_enable;
uniform vec3 soil;
uniform vec3 sod;
uniform float amount = 0.6;
uniform float trod = 0.0;
uniform float snow = 0.0;
uniform float damp = 0.0;
varying vec3 w;
varying vec3 n;
"+Look.COLOUR+"
void vertex() { w = VERTEX; n = NORMAL; }
void fragment() {
	float mask = texture(ground_mask, w.xz / 47.0).r * 0.65 + texture(ground_mask, w.xz / 13.0 + 0.37).r * 0.35;
	float far = smoothstep(25.0, 90.0, distance(w, CAMERA_POSITION_WORLD));
	vec3 g = mix(texture(grassy, w.xz / 3.1).rgb, texture(grassy, w.xz / 17.0).rgb, 0.25 + far * 0.6);
	vec3 d = mix(texture(dirt, w.xz / 3.7).rgb, texture(dirt, w.zx / 21.0).rgb, 0.3 + far * 0.55);
	float k = smoothstep(1.0 - amount - 0.16, 1.0 - amount + 0.10, mask + (g.g - 0.45) * 0.35);
	k *= smoothstep(0.62, 0.86, n.y);
	k *= mix(1.0, smoothstep(trod, trod * 1.5, length(w.xz) + mask * trod * 0.35), step(1.0, trod));      // feet have worn the grass away
	vec3 sod_col = mix(g * sod * 0.95, vec3(0.40, 0.41, 0.42) * (0.75 + 0.6 * d.g), snow);
	float path = step(1.0, trod) * (1.0 - smoothstep(trod * 0.7, trod * 1.7, length(w.xz) + mask * trod * 0.4));
	vec3 c = mix(d * mix(soil * 0.72, max(soil, vec3(0.80, 0.68, 0.54)) * 1.25, path), sod_col, k) * (0.86 + 0.28 * texture(ground_mask, w.xz / 90.0).r);
	ALBEDO = lit(c);
	float h = mix(d.g, g.g * 0.8, k) * 0.05 * (1.0 - far);
	vec3 dx = dFdx(VERTEX); vec3 dy = dFdy(VERTEX);
	vec3 r1 = cross(dy, NORMAL); vec3 r2 = cross(NORMAL, dx);
	float det = dot(dx, r1);
	NORMAL = normalize(abs(det) * NORMAL - sign(det) * (dFdx(h) * r1 + dFdy(h) * r2));
	float wet = smoothstep(0.62, 0.30, mask) * (1.0 - k) * damp * (1.0 - path);
	ROUGHNESS = mix(1.0, 0.45, wet); SPECULAR = 0.25;
	ALBEDO *= 1.0 - 0.35 * wet;
}"

var land := "plains"
var seed_ := 1526
var place := ""                 ## "village" or "city" puts buildings behind the enemy
var level := 0.0                ## flat out to here, for a town
var colours := [Color(0.85, 0.42, 0.06), Color(0.10, 0.30, 0.22)]
var L: Dictionary
var wet := false              ## the monsoon
var dusk: Array = []           ## the colours of the sky and the haze, if the sun's going down
var grass: ShaderMaterial
var noise := FastNoiseLite.new()
static var grass_level := 2     ## 0 off, 1 light, 2 full


func height(x: float, z: float) -> float:
	if place == "deck":
		return 0.0
	var r := sqrt(x * x + z * z)
	var h: float = noise.get_noise_2d(x * 1.7, z * 1.7) * L.bumps * (smoothstep(-10.0, 30.0, r) if level == 0.0 else smoothstep(level, level + 25.0, r))
	var far := smoothstep(66.0 + level, 210.0 + level, r)
	if far > 0.0:
		h += (noise.get_noise_2d(x * 0.55 + 300.0, z * 0.55) * 0.5 + 0.5) * float(L.hills) * far * 1.6 + absf(noise.get_noise_2d(x * 1.1, z * 1.1 + 500.0)) * float(L.hills) * 0.5 * far
	return h


var made := false
var sun: DirectionalLight3D
var sky: Environment
var stalks: MultiMesh


func _ready() -> void:
	if not made:
		make(Pace.now())
	Look.apply(get_viewport())
	Look.opened()


## There's one lamp and one sky that the drawing settings look after: those of the field you're standing in.
func _enter_tree() -> void:
	if sun == null:
		_colours()
		_light()
		sun = Look.lamp
		sky = Look.air
		Look.blades = stalks if stalks else Look.blades
		return
	Look.lamp = sun
	Look.air = sky
	Look.blades = stalks
	if is_node_ready():
		Look.apply(get_viewport())
		Look.opened()


func _colours() -> void:
	L = LANDS[land]
	if wet:
		L = L.duplicate()
		L.merge({sky = Color(0.44, 0.50, 0.55), haze = Color(0.64, 0.69, 0.70), sun = Color(0.86, 0.90, 0.92), fog = L.fog * 2.0 + 0.002}, true)
	if not dusk.is_empty():
		L = L.duplicate()
		L.merge({sky = dusk[0], haze = dusk[1], sun = Color(1.0, 0.76, 0.56), fog = L.fog * 1.2}, true)


## Builds the ground and what grows on it. It can be done before the field's shown, a bit at a time.
func make(pace: Pace) -> void:
	made = true
	_colours()
	if place in ["town", "hamlet"]:
		level = 104.0 if place == "town" else 42.0
	noise.seed = seed_
	noise.frequency = 0.012
	noise.fractal_octaves = 4
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	if place == "deck":
		Deck.build(self, rng)
		return
	var mask := _mask()
	await pace.rest()
	_ground(mask)
	await pace.rest()
	if place != "town":
		_grass(mask)
		await pace.rest()
	for t in L.trees:       # from inside the walls you only see their tops
		await _plant(pace, t[0], t[1] if place != "town" else ceili(t[1] * 0.35), rng)
		await pace.rest()
	_rocks(rng)
	await pace.rest()
	if level > 0.0:
		return
	for team in 2:
		for i in 5:
			_banner(Vector3((i - 2) * 9.0, 0, (-27.0 if team == 0 else 27.0)), colours[team])
	if place == "city":
		_wall(rng)
	elif place == "village":
		_huts(rng)


func _light() -> void:
	if dusk.is_empty():
		Look.light(self, L, seed_)
		if wet:
			Look.lamp.light_energy *= 0.42
			Look.air.ambient_light_energy *= 1.25
		if place in ["town", "hamlet"]:      # pale walls and bare ground throw light back into the shade
			Look.air.ambient_light_energy *= 1.5
			var back := DirectionalLight3D.new()
			back.rotation_degrees = Vector3(24, Look.lamp.rotation_degrees.y + 180.0, 0)
			back.light_color = Color(1.0, 0.86, 0.68)
			back.light_energy = Look.lamp.light_energy * 0.11
			back.light_specular = 0.0
			back.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
			add_child(back)
	else:
		Look.light(self, L, seed_, Vector3(-11, -150, 0), 34.0)
		Look.lamp.light_energy *= 0.72
		Look.air.ambient_light_energy *= 0.85


## Where grass grows and where it doesn't. Shared by the ground and the grass, so they agree.
func _mask() -> ImageTexture:
	var n := FastNoiseLite.new()
	n.seed = seed_ + 5
	n.frequency = 0.02
	n.fractal_octaves = 4
	return ImageTexture.create_from_image(n.get_seamless_image(256, 256))


func _ground(mask: Texture2D) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var around := 120
	var radii: Array[float] = [0.0]
	while radii[-1] < 430.0:
		radii.append(radii[-1] + maxf(1.3, radii[-1] * 0.052))
	for r in radii:
		for a in around + 1:
			var x := cos(TAU * a / around) * r
			var z := sin(TAU * a / around) * r
			st.add_vertex(Vector3(x, height(x, z), z))
	for i in radii.size() - 1:
		for a in around:
			var p := i * (around + 1) + a
			for q in [p, p + around + 1, p + around + 2, p, p + around + 2, p + 1]:
				st.add_index(q)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = Look.shader(GROUND_SHADER)
	m.set_shader_parameter("grassy", load("res://assets/field/ground_grass.jpg"))
	m.set_shader_parameter("dirt", load("res://assets/field/ground_dirt.jpg"))
	m.set_shader_parameter("ground_mask", mask)
	m.set_shader_parameter("soil", _plain(L.soil))
	m.set_shader_parameter("sod", _plain(L.sod))
	m.set_shader_parameter("amount", maxf(L.grass, 0.6 if land == "mountain" else 0.0) * (1.0 if level == 0.0 else 0.62))
	m.set_shader_parameter("trod", 84.0 if place == "town" else (24.0 if place == "hamlet" else 0.0))
	m.set_shader_parameter("damp", {delta = 1.0, forest = 0.5, coast = 0.4}.get(land, 0.0))
	m.set_shader_parameter("snow", 1.0 if land == "mountain" else 0.0)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _grass(mask: Texture2D) -> void:
	if grass_level == 0:
		return
	var im := Image.create(CELLS, CELLS, false, Image.FORMAT_RF)
	for y in CELLS:
		for x in CELLS:
			im.set_pixel(x, y, Color(height(((x + 0.5) / CELLS - 0.5) * SPAN, ((y + 0.5) / CELLS - 0.5) * SPAN), 0, 0))
	grass = ShaderMaterial.new()
	grass.shader = Look.shader(Flora.GRASS_SHADER)
	grass.set_shader_parameter("ground_h", ImageTexture.create_from_image(im))
	grass.set_shader_parameter("ground_mask", mask)
	grass.set_shader_parameter("h_span", SPAN)
	grass.set_shader_parameter("amount", L.grass * (0.55 if place == "hamlet" else 1.0))
	for k in ["tall", "low", "high", "dry"]:
		grass.set_shader_parameter(k, _plain(L[k]) if L[k] is Color else L[k])
	var span := 46.0 if grass_level == 2 else 34.0
	grass.set_shader_parameter("span", span)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = Flora.grass_clump()
	mm.instance_count = 21000 if grass_level == 2 else 7000
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in mm.instance_count:
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf() * TAU), Vector3(rng.randf() * span, 0, rng.randf() * span)))
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	stalks = mm
	if is_inside_tree():
		Look.blades = mm
	node.material_override = grass
	node.custom_aabb = AABB(Vector3(-300, -20, -300), Vector3(600, 80, 600))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


func _process(_dt: float) -> void:
	Look.keep_pace(get_viewport())
	var cam := get_viewport().get_camera_3d()
	if cam and grass:
		var ahead := -cam.global_basis.z
		grass.set_shader_parameter("eye", cam.global_position + Vector3(ahead.x, 0, ahead.z).normalized() * 13.0)


func _spread(meshes: Array, n: int, from: float, to: float, small: float, big: float, rng: RandomNumberGenerator, shadow: bool, clump := 0.0, sink := 0.0) -> void:
	var mms: Array[MultiMesh] = []
	for m: Mesh in meshes:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = m
		mm.instance_count = ceili(float(n) / meshes.size())
		mms.append(mm)
	var centre := Vector2.ZERO
	if level > 0.0:
		from = level + 3.0
		to = maxf(to, level + 95.0)
	for i in mms.size() * mms[0].instance_count:
		var p := Vector2.ZERO
		for attempt in 12:
			if clump > 0.0 and i % 5 and centre != Vector2.ZERO:
				p = centre + Vector2(rng.randfn(), rng.randfn()) * clump
			else:
				p = Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf_range(from * from, to * to))
				centre = p
			if p.length() > from and not (level == 0.0 and place != "" and p.y > 20.0 and p.y < 110.0 and absf(p.x) < 75.0):
				break
		var s := rng.randf_range(small, big)
		mms[i % mms.size()].set_instance_transform(i / mms.size(), Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.9, 1.12), s)), Vector3(p.x, height(p.x, p.y) - sink * s, p.y)))
	for mm in mms:
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		if not shadow or place == "town":
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)


func _plant(pace: Pace, kind: String, n: int, rng: RandomNumberGenerator) -> void:
	var pic: String = {broad = "leaf_broad", sal = "leaf_broad", bush = "leaf_fine", neem = "leaf_fine", babul = "leaf_fine", palm = "frond", deodar = "needles"}[kind]
	var mat := Flora.leaf_material(pic, L.leaf, L.leaf2, 0.05 if kind == "bush" else 0.13)
	var meshes: Array = []
	for i in 3:
		var m := Flora.tree(kind, seed_ + i * 17 + kind.length())
		m.surface_set_material(1, mat)
		meshes.append(m)
		await pace.rest()
	if kind == "bush":
		_spread(meshes, n, 24.0, 120.0, 0.7, 1.7, rng, false, 5.0)
	else:
		_spread(meshes, n, 50.0 if land == "forest" else 61.0, 165.0, 0.8, 1.35, rng, true, 11.0)


func _rocks(rng: RandomNumberGenerator) -> void:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/field/ground_dirt.jpg")
	m.albedo_color = Color(0.95, 0.88, 0.80) if land != "desert" else Color(1.0, 0.82, 0.62)
	m.roughness = 1.0
	var meshes: Array = []
	for i in 3:
		var r := Flora.rock(i + 2)
		r.surface_set_material(0, m)
		meshes.append(r)
	_spread(meshes, L.rocks, 26.0, 130.0, 0.4, 2.6, rng, true, 4.0, 0.12)


func _material(c: Color, pic := "ground_dirt.jpg", scale_ := 0.4) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/field/" + pic)
	m.albedo_color = c
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * scale_
	m.roughness = 1.0
	return m


func _solid(mesh: Mesh, m: Material, at: Vector3, turn := 0.0) -> void:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = m
	n.position = at
	n.rotation.y = turn
	add_child(n)


func _box(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b


## A city wall with towers, a pointed gate and domes showing over the top.
func _wall(rng: RandomNumberGenerator) -> void:
	var stone := _material(Color(0.95, 0.50, 0.36) if land in ["plains", "desert"] else Color(0.80, 0.68, 0.55))
	var pale := _material(Color(1.25, 1.17, 1.05))
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.10, 0.06, 0.04)
	var z := 64.0
	_solid(_box(Vector3(150, 11, 3)), stone, Vector3(0, 4.0, z))
	var merlon := _box(Vector3(1.5, 1.5, 0.8))
	for i in 50:
		_solid(merlon, stone, Vector3(-73.5 + i * 3.0, 10.2, z - 1.0))
	for x in [-72, -36, -9, 9, 36, 72]:
		var c := CylinderMesh.new()
		c.top_radius = 4.0
		c.bottom_radius = 4.8
		c.height = 16.0
		_solid(c, stone, Vector3(x, 6.5, z - 1.0))
		var d := SphereMesh.new()
		d.radius = 3.4
		d.height = 5.6
		d.is_hemisphere = true
		_solid(d, pale, Vector3(x, 14.4, z - 1.0))
	_solid(_box(Vector3(6.0, 6.5, 0.6)), dark, Vector3(0, 3.0, z - 1.6))
	var arch := CylinderMesh.new()
	arch.top_radius = 3.0
	arch.bottom_radius = 3.0
	arch.height = 0.6
	var n := MeshInstance3D.new()
	n.mesh = arch
	n.material_override = dark
	n.position = Vector3(0, 6.2, z - 1.6)
	n.rotation.x = PI / 2.0
	add_child(n)
	for i in 9:
		var r := rng.randf_range(4.0, 9.0)
		var x := rng.randf_range(-65, 65)
		var back := z + rng.randf_range(16, 45)
		var h := rng.randf_range(9, 17)
		_solid(_box(Vector3(r * 2.2, h * 2.0, r * 2.2)), pale if i % 2 else stone, Vector3(x, 0, back))
		var d := SphereMesh.new()
		d.radius = r
		d.height = r * 2.1
		_solid(d, pale, Vector3(x, h + r * 0.4, back))
		var spike := CylinderMesh.new()
		spike.top_radius = 0.02
		spike.bottom_radius = 0.3
		spike.height = 3.0
		_solid(spike, dark, Vector3(x, h + r * 1.4 + 1.4, back))


func _huts(rng: RandomNumberGenerator) -> void:
	var mud := _material(Color(1.15, 0.85, 0.62))
	var thatch := _material(Color(1.0, 0.86, 0.52), "ground_grass.jpg", 0.6)
	var door := StandardMaterial3D.new()
	door.albedo_color = Color(0.13, 0.08, 0.05)
	for i in 16:
		var x := (i % 8 - 3.5) * 13.0 + rng.randf_range(-3, 3)
		var z := 62.0 + (i / 8) * 13.0 + rng.randf_range(-3, 3)
		var turn := rng.randf_range(-0.4, 0.4)
		var size := Vector3(rng.randf_range(4.5, 7.0), 2.6, rng.randf_range(4.0, 5.0))
		var y := height(x, z)
		_solid(_box(size + Vector3(0, 1.0, 0)), mud, Vector3(x, y + 0.8, z), turn)
		var roof := PrismMesh.new()
		roof.size = Vector3(size.z + 1.6, 2.0, size.x + 1.2)
		_solid(roof, thatch, Vector3(x, y + 3.5, z), turn + PI / 2.0)
		_solid(_box(Vector3(1.0, 1.8, 0.1)), door, Vector3(x, y + 0.9, z) + Vector3(0, 0, -size.z / 2.0 - 0.03).rotated(Vector3.UP, turn), turn)


func _banner(at: Vector3, colour: Color) -> void:
	at.y = height(at.x, at.z)
	var pole := CylinderMesh.new()
	pole.top_radius = 0.03
	pole.bottom_radius = 0.045
	pole.height = 5.4
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.32, 0.22, 0.13)
	_solid(pole, wood, at + Vector3(0, 2.6, 0))
	var flag := MeshInstance3D.new()
	var p := PlaneMesh.new()
	p.size = Vector2(1.9, 1.3)
	p.subdivide_width = 8
	p.orientation = PlaneMesh.FACE_Z
	flag.mesh = p
	var m := ShaderMaterial.new()
	m.shader = Look.shader("shader_type spatial; render_mode cull_disabled; uniform vec3 c : source_color; void vertex() { float k = VERTEX.x + 0.95; VERTEX.z += sin(TIME * 5.0 - k * 3.2 + MODEL_MATRIX[3].x) * 0.16 * k; VERTEX.y *= 1.0 - k * 0.42; } void fragment() { ALBEDO = c; ROUGHNESS = 0.9; }")
	m.set_shader_parameter("c", colour)
	flag.material_override = m
	flag.position = at + Vector3(0.97, 4.6, 0)
	add_child(flag)


static func _plain(c: Color) -> Vector3:
	return Vector3(c.r, c.g, c.b)
