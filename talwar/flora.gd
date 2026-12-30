class_name Flora
## Grows trees, bushes, grass and rocks as meshes. Leaves are cards with a leaf picture, lit as if the crown were round.

const LEAF_SHADER := "
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;
uniform sampler2D leaves : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 dye = vec3(1.0);
uniform vec3 dye2 = vec3(1.0);
uniform float sway = 0.12;
varying float shade;
varying vec3 tint;
%s
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float k = COLOR.r;
	float gust = sin(TIME * 1.1 + w.x * 0.13 + w.z * 0.17) * 0.6 + sin(TIME * 2.7 + w.x * 0.9 + w.y * 1.3) * 0.25;
	VERTEX.x += gust * sway * k;
	VERTEX.z += gust * sway * 0.6 * k;
	VERTEX.y += sin(TIME * 3.3 + w.z * 2.1 + w.x) * 0.02 * k;
	shade = COLOR.g;
	vec3 at = MODEL_MATRIX[3].xyz;
	tint = mix(dye, dye2, fract(sin(dot(at.xz, vec2(12.9898, 78.233))) * 43758.5453) * 0.7 + COLOR.b * 0.3);
}
void fragment() {
	vec4 c = texture(leaves, UV);
	if (c.a < 0.42) discard;
	if (!FRONT_FACING) NORMAL = -NORMAL;
	vec3 k = c.rgb * tint * mix(0.42, 1.12, shade);
	ALBEDO = lit(k);
	ROUGHNESS = 1.0;
	BACKLIGHT = lit(k * vec3(1.05, 1.1, 0.7)) * 0.6 * shade;
}"

const GRASS_SHADER := "
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled, shadows_disabled;
uniform vec3 eye;
uniform float span = 44.0;
uniform sampler2D ground_h : filter_linear, repeat_disable;
uniform sampler2D ground_mask : filter_linear, repeat_enable;
uniform float h_low = 0.0;
uniform float h_range = 1.0;
uniform float h_span = 240.0;
uniform vec3 low;
uniform vec3 high;
uniform vec3 dry;
uniform float amount = 1.0;
uniform float tall = 1.0;
varying vec3 tint;
%s
void vertex() {
	vec3 at = MODEL_MATRIX[3].xyz;
	vec2 p = eye.xz + mod(at.xz - eye.xz + span * 0.5, span) - span * 0.5;
	float r1 = fract(sin(dot(at.xz, vec2(12.9898, 78.233))) * 43758.5453);
	float r2 = fract(r1 * 91.7);
	float mask = texture(ground_mask, p / 47.0).r * 0.65 + texture(ground_mask, p / 13.0 + 0.37).r * 0.35;
	float here = smoothstep(1.0 - amount - 0.14, 1.0 - amount + 0.12, mask);
	float away = distance(p, eye.xz);
	float grow = here * (0.55 + 0.75 * r2) * (1.0 - smoothstep(span * 0.34, span * 0.5, away)) * tall;
	vec3 v = mat3(MODEL_MATRIX) * VERTEX;
	float k = UV.y;
	float gust = sin(TIME * 1.6 + p.x * 0.35 + p.y * 0.22) * 0.5 + sin(TIME * 3.7 + p.x * 1.9) * 0.18;
	v.x += (gust + 0.25) * 0.10 * k * k;
	v.z += gust * 0.05 * k * k;
	v *= vec3(max(grow, 0.0));
	if (grow < 0.12) v = vec3(0.0, -5.0, 0.0);
	float h = texture(ground_h, p / h_span + 0.5).r * h_range + h_low;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(vec3(p.x, h - 0.015, p.y) + v, 1.0)).xyz;
	NORMAL = normalize(vec3(0.0, 1.0, 0.0) + vec3(v.x, 0.0, v.z) * 0.4);
	tint = mix(low, mix(high, dry, clamp(r1 * 1.3 - 0.25 + (0.5 - mask) * 0.8, 0.0, 1.0)), k) * (0.82 + 0.3 * r2);
}
void fragment() {
	if (!FRONT_FACING) NORMAL = -NORMAL;
	ALBEDO = lit(tint);
	ROUGHNESS = 1.0;
	BACKLIGHT = lit(tint) * 0.5;
}"

static var _bark: StandardMaterial3D


static func bark() -> StandardMaterial3D:
	if _bark == null:
		_bark = StandardMaterial3D.new()
		_bark.albedo_texture = load("res://assets/field/bark.jpg")
		_bark.albedo_color = Color(0.92, 0.86, 0.78)
		_bark.uv1_scale = Vector3(2, 1, 1)
		_bark.roughness = 1.0
	return _bark


static func leaf_material(pic: String, dye: Color, dye2: Color, sway := 0.12) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = LEAF_SHADER.replace("%s", Look.COLOUR)
	m.set_shader_parameter("leaves", load("res://assets/field/%s.png" % pic))
	m.set_shader_parameter("dye", Vector3(dye.r, dye.g, dye.b))
	m.set_shader_parameter("dye2", Vector3(dye2.r, dye2.g, dye2.b))
	m.set_shader_parameter("sway", sway)
	return m


## A bent, tapering branch.
static func _tube(st: SurfaceTool, pts: Array, r0: float, r1: float, sides := 7) -> void:
	var rings: Array = []
	for i in pts.size():
		var t := float(i) / (pts.size() - 1)
		var along: Vector3 = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var x := along.cross(Vector3(0.31, 0.1, 0.94)).normalized()
		var z := x.cross(along)
		var ring: Array = []
		for s in sides + 1:
			var a := TAU * s / sides
			var out := x * cos(a) + z * sin(a)
			ring.append([pts[i] + out * lerpf(r0, r1, t), out, Vector2(float(s) / sides, (pts[i] as Vector3).y * 0.5)])
		rings.append(ring)
	for i in rings.size() - 1:
		for s in sides:
			for q in [[i, s], [i + 1, s], [i + 1, s + 1], [i, s], [i + 1, s + 1], [i, s + 1]]:
				var v: Array = rings[q[0]][q[1]]
				st.set_normal(v[1])
				st.set_uv(v[2])
				st.add_vertex(v[0])


static func _card(st: SurfaceTool, at: Vector3, x: Vector3, y: Vector3, normal: Vector3, shade: float, loose: float, tone: float, anchored := false) -> void:
	var quad := [[-1, 0, 0, 0.5], [1, 0, 1, 0.5]] if false else []
	var c := [[-0.5, -0.5, 0, 1], [0.5, -0.5, 1, 1], [0.5, 0.5, 1, 0], [-0.5, 0.5, 0, 0]]
	quad = [c[0], c[1], c[2], c[0], c[2], c[3]]
	for v in quad:
		var free: float = loose * (v[2] if anchored else 1.0)
		st.set_color(Color(free, shade, tone))
		st.set_normal(normal)
		st.set_uv(Vector2(v[2], v[3]))
		st.add_vertex(at + x * v[0] + y * v[1])


## kind: broad (mango, banyan), neem, babul (flat thorn tree), sal (tall), palm, deodar, bush
static func tree(kind: String, s: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = s
	var wood := SurfaceTool.new()
	wood.begin(Mesh.PRIMITIVE_TRIANGLES)
	var leaf := SurfaceTool.new()
	leaf.begin(Mesh.PRIMITIVE_TRIANGLES)
	match kind:
		"palm": _palm(wood, leaf, rng)
		"deodar": _deodar(wood, leaf, rng)
		_: _crown(kind, wood, leaf, rng)
	var mesh := wood.commit()
	mesh = leaf.commit(mesh)
	mesh.surface_set_material(0, bark())
	return mesh


static func _crown(kind: String, wood: SurfaceTool, leaf: SurfaceTool, rng: RandomNumberGenerator) -> void:
	# height of trunk, thickness, limbs, spread, crown centre, crown size, cards, card size
	var p: Dictionary = {
		broad = {h = 2.4, r = 0.42, limbs = 7, c = 5.2, size = Vector3(4.3, 2.9, 4.3), n = 210, card = 1.9},
		neem = {h = 3.0, r = 0.26, limbs = 7, c = 6.0, size = Vector3(3.2, 2.9, 3.2), n = 170, card = 1.6},
		babul = {h = 2.2, r = 0.19, limbs = 6, c = 4.1, size = Vector3(3.3, 1.0, 3.3), n = 105, card = 1.35},
		sal = {h = 5.0, r = 0.27, limbs = 8, c = 8.8, size = Vector3(2.3, 4.0, 2.3), n = 165, card = 1.7},
		bush = {h = 0.15, r = 0.05, limbs = 4, c = 0.6, size = Vector3(0.95, 0.65, 0.95), n = 30, card = 0.85},
	}[kind]
	var centre := Vector3(rng.randf_range(-0.4, 0.4) * p.r * 3.0, p.c, rng.randf_range(-0.4, 0.4) * p.r * 3.0)
	var top := Vector3(centre.x * 0.6, p.h, centre.z * 0.6)
	_tube(wood, [Vector3(0, -0.3, 0), Vector3(0.03, p.h * 0.12, 0), top * 0.55 + Vector3(rng.randf_range(-0.1, 0.1), 0, 0), top], p.r * 1.45, p.r * 0.72, 8)
	var tips: Array[Vector3] = []
	for i in p.limbs:
		var a: float = TAU * i / p.limbs + rng.randf_range(-0.35, 0.35)
		var up := rng.randf_range(-0.35, 0.75)
		var flat := sqrt(1.0 - up * up)
		var tip: Vector3 = centre + Vector3(cos(a) * flat, up, sin(a) * flat) * p.size * rng.randf_range(0.6, 0.85)
		var mid := top.lerp(tip, 0.5) + Vector3(0, p.size.y * rng.randf_range(-0.05, 0.2), 0)
		_tube(wood, [top - Vector3(0, p.r * 0.5, 0), mid, tip], p.r * 0.5, p.r * 0.1, 5)
		tips.append(tip)
	# Lumps give the crown its outline, so it isn't an egg.
	var lumps: Array = []
	for t in tips:
		lumps.append([t, rng.randf_range(0.34, 0.5)])
	lumps.append([centre + Vector3(0, p.size.y * 0.45, 0), 0.5])
	lumps.append([centre, 0.55])
	for i in p.n:
		var l: Array = lumps[i % lumps.size()]
		var d := Vector3(rng.randfn(), rng.randfn() * 0.9 + 0.15, rng.randfn()).normalized()
		var at: Vector3 = l[0] + d * p.size * l[1] * sqrt(rng.randf_range(0.35, 1.0))
		var rel: Vector3 = (at - centre) / p.size
		var normal := (rel.normalized() * 0.75 + d * 0.5 + Vector3(0, 0.25, 0)).normalized()
		var face := (normal + Vector3(rng.randfn(), rng.randfn(), rng.randfn()) * 0.55).normalized()
		var x := face.cross(Vector3(rng.randfn(), 1.0, rng.randfn())).normalized()
		var y := x.cross(face)
		var size: float = p.card * rng.randf_range(0.75, 1.25)
		var shade := clampf(0.18 + rel.length() * 0.55 + rel.y * 0.35, 0.05, 1.0)
		_card(leaf, at, x * size, y * size * 0.95, normal, shade, clampf(0.35 + rel.length() * 0.6, 0.0, 1.0), rng.randf())


static func _palm(wood: SurfaceTool, leaf: SurfaceTool, rng: RandomNumberGenerator) -> void:
	var h := rng.randf_range(6.5, 9.0)
	var bend := Vector3(rng.randf_range(-1.4, 1.4), 0, rng.randf_range(-1.4, 1.4))
	var pts: Array = []
	for i in 7:
		var t := i / 6.0
		pts.append(bend * t * t + Vector3(0, h * t - 0.2, 0))
	_tube(wood, pts, 0.24, 0.13, 8)
	var top: Vector3 = pts[-1]
	for i in 17:
		var a := i * 2.399
		var lift := lerpf(1.1, -0.55, i / 16.0)
		var out := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-out.z, 0, out.x)
		var at := top
		var L := rng.randf_range(2.8, 3.5)
		for k in 4:   # each frond droops in four pieces
			var ang := lift - k * 0.42
			var way := out * cos(ang) + Vector3.UP * sin(ang)
			var next := at + way * L / 4.0
			var n := (Vector3.UP * cos(ang) - out * sin(ang) * 0.4).normalized()
			for v in [[at, -0.5, k / 4.0, 1.0], [at, 0.5, k / 4.0, 0.0], [next, 0.5, (k + 1) / 4.0, 0.0], [at, -0.5, k / 4.0, 1.0], [next, 0.5, (k + 1) / 4.0, 0.0], [next, -0.5, (k + 1) / 4.0, 1.0]]:
				leaf.set_color(Color(v[2], 0.45 + 0.5 * (1.0 - i / 16.0), rng.randf() * 0.2))
				leaf.set_normal(n)
				leaf.set_uv(Vector2(v[2], v[3]))
				leaf.add_vertex((v[0] as Vector3) + side * v[1] * 1.25 - Vector3.UP * absf(v[1]) * 0.35)
			at = next


static func _deodar(wood: SurfaceTool, leaf: SurfaceTool, rng: RandomNumberGenerator) -> void:
	var h := rng.randf_range(9.0, 13.0)
	_tube(wood, [Vector3(0, -0.3, 0), Vector3(0, h * 0.5, 0), Vector3(0, h, 0)], 0.32, 0.03, 7)
	var tiers := 15
	for i in tiers:
		var t := float(i) / tiers
		var y := lerpf(1.3, h - 0.2, t)
		var L := lerpf(3.3, 0.5, pow(t, 0.85)) * rng.randf_range(0.85, 1.12)
		var n := 8 if t < 0.6 else 6
		for j in n:
			var a := TAU * j / n + i * 0.7 + rng.randf_range(-0.2, 0.2)
			var out := Vector3(cos(a), rng.randf_range(-0.3, -0.1), sin(a)).normalized()
			var side := Vector3(-out.z, 0, out.x).normalized()
			var normal := (Vector3(out.x, 0.9, out.z)).normalized()
			_card(leaf, Vector3(0, y, 0) + out * L * 0.5, out * L, side * L * 0.62, normal, 0.35 + 0.6 * t + rng.randf_range(-0.1, 0.1), 0.6, rng.randf(), true)


## One clump of grass, seven bent blades. UV.y runs from root to tip.
static func grass_clump() -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 10:
		var a := i * 2.399
		var out := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-out.z, 0, out.x) * rng.randf_range(0.006, 0.010)
		var root := out * rng.randf_range(0.02, 0.24)
		var h := rng.randf_range(0.16, 0.44)
		var lean := rng.randf_range(0.04, 0.24)
		var mid := root + out * lean * 0.35 + Vector3(0, h * 0.6, 0)
		var tip := root + out * lean + Vector3(0, h, 0)
		for v in [[root - side, 0.0], [root + side, 0.0], [mid + side * 0.75, 0.6], [root - side, 0.0], [mid + side * 0.75, 0.6], [mid - side * 0.75, 0.6], [mid - side * 0.75, 0.6], [mid + side * 0.75, 0.6], [tip, 1.0]]:
			st.set_uv(Vector2(0, v[1]))
			st.set_normal(Vector3.UP)
			st.add_vertex(v[0])
	return st.commit()


static func rock(s: int) -> ArrayMesh:
	var sphere := SphereMesh.new()
	sphere.radius = 0.5
	sphere.height = 1.0
	sphere.radial_segments = 12
	sphere.rings = 7
	var n := FastNoiseLite.new()
	n.seed = s
	n.frequency = 1.3
	var arr := sphere.get_mesh_arrays()
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	for i in vs.size():
		var v := vs[i]
		v *= 1.0 + n.get_noise_3dv(v * 1.5) * 0.75
		v = v.snapped(Vector3(0.09, 0.09, 0.09)).lerp(v, 0.45)   # broken faces
		vs[i] = Vector3(v.x, v.y * 0.7, v.z)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in arr[Mesh.ARRAY_INDEX]:
		st.set_uv(Vector2(vs[i].x + vs[i].y * 0.4, vs[i].z - vs[i].y * 0.4))
		st.set_smooth_group(-1)
		st.add_vertex(vs[i])
	st.generate_normals()
	return st.commit()
