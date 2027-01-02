class_name Deck
extends RefCounted
## Two ships lashed together, and the sea under them. Yours is at the back (z below nothing), theirs in front.

const HALF := Vector2(14.0, 9.4)          ## where you can walk
const MASTS := [Vector2(-5.5, -5.0), Vector2(6.0, -5.0), Vector2(-5.5, 5.0), Vector2(6.0, 5.0)]
const SIDE := 9.9                          ## the outer rail
const SEA := -3.1
const WATER := "
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D waves : filter_linear_mipmap, repeat_enable, hint_normal;
uniform vec3 deep : source_color;
uniform vec3 shallow : source_color;
uniform vec3 haze : source_color;
varying vec3 w;
varying float crest;
float swell(vec2 p, float t) { return sin(p.x * 0.11 + t * 0.9) * 0.34 + sin(p.y * 0.17 - t * 1.1 + p.x * 0.05) * 0.26 + sin((p.x + p.y) * 0.33 + t * 1.7) * 0.10; }
void vertex() {
	w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float near = 1.0 - smoothstep(90.0, 260.0, length(w.xz));
	crest = swell(w.xz, TIME);
	VERTEX.y += crest * near;
	float dx = swell(w.xz + vec2(0.5, 0.0), TIME) - crest;
	float dz = swell(w.xz + vec2(0.0, 0.5), TIME) - crest;
	NORMAL = normalize(vec3(-dx * 2.0 * near, 1.0, -dz * 2.0 * near));
}
void fragment() {
	float d = length(w.xz - CAMERA_POSITION_WORLD.xz);
	vec2 a = texture(waves, w.xz / 9.0 + TIME * vec2(0.021, 0.013)).xy;
	vec2 b = texture(waves, w.xz / 3.7 - TIME * vec2(0.017, 0.031)).xy;
	vec2 m = (a + b - 1.0) * mix(0.85, 0.12, smoothstep(20.0, 220.0, d));
	vec3 n = normalize(NORMAL + (VIEW_MATRIX * vec4(m.x, 0.0, m.y, 0.0)).xyz);
	NORMAL = n;
	float f = pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 4.0);
	vec3 c = mix(deep, shallow, clamp(crest * 0.5 + 0.35 + (m.x + m.y) * 0.3, 0.0, 1.0));
	// Foam on the crests, and where the sea slaps the hulls
	float hull = smoothstep(1.8, 0.0, max(abs(w.x) - 19.0, abs(w.z) - 9.6));
	float foam = smoothstep(0.55, 0.95, crest + a.x * 0.55) * 0.5 + hull * smoothstep(0.42, 0.68, a.y * 0.6 + b.x * 0.5);
	c = mix(mix(c, haze, f * 0.75), vec3(0.86, 0.92, 0.92), clamp(foam, 0.0, 0.85));
	c = mix(c, haze, smoothstep(120.0, 420.0, d));
	ALBEDO = %s;
	ROUGHNESS = mix(0.12, 0.7, clamp(foam, 0.0, 1.0));
	SPECULAR = 0.55;
}"


static func build(field: Field, rng: RandomNumberGenerator) -> void:
	var mi := MeshInstance3D.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var radii: Array[float] = [0.0]
	while radii[-1] < 900.0:
		radii.append(radii[-1] + maxf(2.2, radii[-1] * 0.075))
	for r in radii:
		for a in 73:
			st.add_vertex(Vector3(cos(TAU * a / 72.0) * r, 0, sin(TAU * a / 72.0) * r))
	for i in radii.size() - 1:
		for a in 72:
			var p := i * 73 + a
			for q in [p, p + 73, p + 74, p, p + 74, p + 1]:
				st.add_index(q)
	st.generate_normals()
	mi.mesh = st.commit()
	var n := FastNoiseLite.new()
	n.seed = field.seed_
	n.frequency = 0.022
	n.fractal_octaves = 4
	var im := n.get_seamless_image(256, 256)
	im.bump_map_to_normal_map(7.0)
	im.generate_mipmaps()
	var m := ShaderMaterial.new()
	m.shader = Look.shader(WATER.replace("ALBEDO = %s;", "ALBEDO = lit(c);").replace("varying vec3 w;", Look.COLOUR + "\nvarying vec3 w;"))
	m.set_shader_parameter("waves", ImageTexture.create_from_image(im))
	m.set_shader_parameter("deep", Color(0.02, 0.10, 0.14) if not field.wet else Color(0.06, 0.10, 0.11))
	m.set_shader_parameter("shallow", Color(0.06, 0.30, 0.34) if not field.wet else Color(0.16, 0.23, 0.23))
	m.set_shader_parameter("haze", field.L.haze)
	mi.material_override = m
	mi.position.y = SEA
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	field.add_child(mi)
	var M := Masonry.new()
	hull(M, -1.0, Color("7a5232"), Color("efe2c2"), field.colours[0], rng)
	hull(M, 1.0, Color("4a3426"), Color("9c3a28") if rng.randf() < 0.5 else Color("54463c"), field.colours[1], rng)
	for i in 7:      # planks across, and ropes that hold the two together
		var x := -12.0 + i * 4.0 + rng.randf_range(-0.6, 0.6)
		M.box(Vector3(x, 0.005, 0), Vector3(0.7, 0.05, 1.9), Color("8d6a45").lightened(rng.randf() * 0.1), Masonry.WOOD)
		M.beam(Vector3(x + 1.5, 0.35, -0.9), Vector3(x + 1.9, 0.12, 0.9), 0.045, Color("b39a6a"), Masonry.THATCH)
	M.meshes(field)
	for z in [-1.0, 1.0]:
		field._banner(Vector3(-17.0, 2.0, z * 5.0), field.colours[0 if z < 0.0 else 1])
		field._banner(Vector3(18.0, 1.0, z * 5.0), field.colours[0 if z < 0.0 else 1])


## One ship. q is which side of the join she's on.
static func hull(M: Masonry, q: float, wood: Color, cloth: Color, flag: Color, rng: RandomNumberGenerator) -> void:
	var mid := q * 5.0
	var deck := wood.lightened(0.22)
	# The deck, plank by plank: it narrows at both ends
	var ends: Array = [[-20.5, 2.6], [-14.5, 4.65], [-7.0, 4.85], [7.0, 4.85], [14.5, 4.5], [19.5, 2.2], [23.0, 0.25]]
	for i in ends.size() - 1:
		var a: Array = ends[i]
		var b: Array = ends[i + 1]
		for k in 9:
			var s0 := k / 9.0 * 2.0 - 1.0
			var s1 := (k + 1) / 9.0 * 2.0 - 1.0
			M.quad(Vector3(a[0], 0, mid + a[1] * s1), Vector3(b[0], 0, mid + b[1] * s1), Vector3(b[0], 0, mid + b[1] * s0), Vector3(a[0], 0, mid + a[1] * s0), Vector3.UP, deck.darkened(rng.randf() * 0.16), Masonry.WOOD)
		for s in [-1.0, 1.0]:      # her sides, in strakes, and a pale wale along them
			var out := Vector3(0, 0, s)
			for w in 4:
				var y0 := 0.02 - w * 0.9
				var y1 := y0 - 0.9
				var in0 := 1.0 - w * w * 0.035
				var in1 := 1.0 - (w + 1) * (w + 1) * 0.035
				M.quad(Vector3(a[0], y1, mid + a[1] * s * in1), Vector3(b[0], y1, mid + b[1] * s * in1), Vector3(b[0], y0, mid + b[1] * s * in0), Vector3(a[0], y0, mid + a[1] * s * in0), (out + Vector3(0, -0.15, 0)).normalized(), wood.darkened(0.1 * w) if w != 1 else wood.lightened(0.18), Masonry.WOOD)
			var inner: bool = s == -q and a[0] > -14.6 and b[0] < 14.6
			var tall := 0.24 if inner else 1.0
			M.beam(Vector3(a[0], tall, mid + a[1] * s), Vector3(b[0], tall, mid + b[1] * s), 0.17, wood.lightened(0.12), Masonry.WOOD)
			if not inner:
				var many := int((b[0] - a[0]) / 1.1)
				for k in many:
					var t := (k + 0.5) / many
					var at := Vector3(lerpf(a[0], b[0], t), 0, mid + lerpf(a[1], b[1], t) * s)
					M.beam(at, at + Vector3(0, 1.0, 0), 0.09, wood.darkened(0.1), Masonry.WOOD)
				M.beam(Vector3(a[0], 0.5, mid + a[1] * s), Vector3(b[0], 0.5, mid + b[1] * s), 0.07, wood, Masonry.WOOD)
	for w in 4:      # and her flat stern
		var h0 := 2.6 * (1.0 - w * w * 0.035)
		var h1 := 2.6 * (1.0 - (w + 1) * (w + 1) * 0.035)
		M.quad(Vector3(-20.5, -0.88 - w * 0.9, mid - h1), Vector3(-20.5, -0.88 - w * 0.9, mid + h1), Vector3(-20.5, 0.02 - w * 0.9, mid + h0), Vector3(-20.5, 0.02 - w * 0.9, mid - h0), Vector3.LEFT, wood.darkened(0.08 * w), Masonry.WOOD)
	# The stern: a cabin you can't climb, with carved windows and a lantern
	M.box(Vector3(-17.6, 0, mid), Vector3(5.2, 2.0, 5.6), wood.lightened(0.05), Masonry.WOOD, deck)
	M.box(Vector3(-15.0, 1.9, mid), Vector3(0.3, 0.22, 7.4), wood.lightened(0.3), Masonry.CARVED)
	for k in 3:
		M.box(Vector3(-14.96, 0.55, mid + (k - 1) * 2.1), Vector3(0.1, 1.1, 1.0), Color("2b1c13"), Masonry.JALI)
	for k in 8:
		M.beam(Vector3(-20.0 + k * 0.72, 2.0, mid - 2.7), Vector3(-20.0 + k * 0.72, 2.8, mid - 2.7), 0.08, wood, Masonry.WOOD)
		M.beam(Vector3(-20.0 + k * 0.72, 2.0, mid + 2.7), Vector3(-20.0 + k * 0.72, 2.8, mid + 2.7), 0.08, wood, Masonry.WOOD)
	for s in [-2.7, 2.7]:
		M.beam(Vector3(-20.1, 2.8, mid + s), Vector3(-14.9, 2.8, mid + s), 0.12, wood.lightened(0.15), Masonry.WOOD)
	M.lathe(Vector3(-20.2, 2.9, mid), [Vector2(0.1, 0), Vector2(0.26, 0.12), Vector2(0.24, 0.5), Vector2(0.05, 0.72)], 8, Color("d8a83c"), Masonry.METAL)
	M.beam(Vector3(21.0, 0.4, mid), Vector3(28.5, 2.9, mid), 0.34, wood.darkened(0.1), Masonry.WOOD)      # the beak
	for at: Vector2 in MASTS:
		if signf(at.y) != q:
			continue
		var big := 1.0 if at.x > 0 else 0.84
		var foot := Vector3(at.x, 0, at.y)
		M.lathe(foot, [Vector2(0.34, 0), Vector2(0.30, 1.0), Vector2(0.24, 11.0 * big), Vector2(0.14, 17.0 * big), Vector2(0, 17.1 * big)], 10, Color("9a7650"), Masonry.WOOD)
		M.lathe(foot, [Vector2(0.50, 0), Vector2(0.50, 0.3), Vector2(0.34, 0.34)], 10, wood.darkened(0.15), Masonry.WOOD)
		# A lateen sail on a long slanting yard, half let go
		var low := foot + Vector3(-5.4 * big, 6.0, -0.45 * q)
		var high := foot + Vector3(5.6 * big, 17.6 * big, -0.45 * q)
		M.beam(low, high, 0.20, Color("7d5b3a"), Masonry.WOOD)
		var clew := foot + Vector3(6.2 * big, 5.6, -1.9 * q)
		for i in 7:
			var a0 := low.lerp(high, i / 7.0)
			var a1 := low.lerp(high, (i + 1) / 7.0)
			for j in 5:
				var k := [a0.lerp(clew, j / 5.0), a1.lerp(clew, j / 5.0), a1.lerp(clew, (j + 1) / 5.0), a0.lerp(clew, (j + 1) / 5.0)]
				for v in 4:      # the wind's in it
					var u: float = (j + int(v > 1)) / 5.0
					var t: float = (i + int(v == 1 or v == 2)) / 7.0
					k[v] += Vector3(0, 0, -q * 2.0 * sin(PI * u) * sin(PI * clampf(t, 0.08, 0.92)))
				var col := cloth.darkened(0.10 if i % 2 else 0.0)
				var nrm: Vector3 = (k[1] - k[0]).cross(k[3] - k[0]).normalized()
				M.quad(k[0], k[1], k[2], k[3], nrm, col, Masonry.CLOTH)
				var gap := nrm * 0.05
				M.quad(k[3] - gap, k[2] - gap, k[1] - gap, k[0] - gap, -nrm, col.darkened(0.12), Masonry.CLOTH)
		for s in [-1.0, 1.0]:      # shrouds, with somebody's washing line of a ladder
			for k in 3:
				M.beam(foot + Vector3(-1.3 + k * 1.3, 1.0, s * 4.7), foot + Vector3(0, 12.0 * big, 0), 0.045, Color("4b3b28"), Masonry.THATCH)
			for k in 7:
				var u := (k + 1) / 9.0
				M.beam((foot + Vector3(-1.3, 1.0, s * 4.7)).lerp(foot + Vector3(0, 12.0 * big, 0), u), (foot + Vector3(1.3, 1.0, s * 4.7)).lerp(foot + Vector3(0, 12.0 * big, 0), u), 0.035, Color("4b3b28"), Masonry.THATCH)
		var top := foot + Vector3(0, 17.0 * big, 0)
		for d in [1.0, -1.0]:
			M.quad(top, top + Vector3(-3.0, -0.35, 0.2), top + Vector3(-3.0, -0.5, 0.2), top + Vector3(0, -1.0, 0), Vector3(0, 0, d), flag, Masonry.CLOTH)
	# Guns run out along the far rail, with shot beside them, and things nobody's had time to stow
	for i in 5:
		var at := Vector3(-11.0 + i * 5.4, 0, q * (SIDE - 1.0))
		M.box(at, Vector3(0.62, 0.34, 1.0), wood.darkened(0.25), Masonry.WOOD)
		M.beam(at + Vector3(0, 0.48, -q * 0.55), at + Vector3(0, 0.52, q * 1.25), 0.27, Color("35373a"), Masonry.METAL)
	M.box(Vector3(0.4, 0, mid + q * 0.2), Vector3(2.6, 0.28, 2.2), wood.darkened(0.2), Masonry.WOOD, wood.darkened(0.4))      # the hatch
	for i in 4:
		M.beam(Vector3(-0.7 + i * 0.73, 0.30, mid + q * 0.2 - 1.0), Vector3(-0.7 + i * 0.73, 0.30, mid + q * 0.2 + 1.0), 0.10, wood.lightened(0.15), Masonry.WOOD)
	for i in 3:      # coils of rope
		var at := Vector3([-9.0, 9.4, 11.5][i], 0, mid + q * [3.2, 2.9, 3.4][i])
		for k in 3:
			M.lathe(at + Vector3(0, k * 0.09, 0), [Vector2(0.28, 0), Vector2(0.46, 0.0), Vector2(0.48, 0.05), Vector2(0.46, 0.09), Vector2(0.28, 0.09)], 12, Color("b59a66"), Masonry.THATCH)
	for i in 3:
		M.lathe(Vector3(-12.6 + i * 0.9, 0, mid + q * 3.3), [Vector2(0.30, 0), Vector2(0.38, 0.42), Vector2(0.30, 0.86), Vector2(0, 0.86)], 12, wood.lightened(0.1), Masonry.WOOD)
