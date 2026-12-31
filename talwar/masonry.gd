class_name Masonry
extends RefCounted
## Builds walls, arches, domes and roofs into a few big meshes. Colours are screen colours; the material number goes in alpha.

enum { PLASTER, STONE, WOOD, CLOTH, WATER, PAVING, MUD, THATCH, TILES, BRICK, FIGURES }
const CHUNK := 34.0
static var shader: Shader
var v := {}          ## chunk -> [verts, normals, colours, uvs]
var solids: Array = []   ## {at: Vector2, half: Vector2, turn, top}
var turn := 0.0      ## everything is turned and moved by these
var base := Vector3.ZERO
var flip := 1.0      ## -1 builds everything the other way round


func _bin(p: Vector3) -> Array:
	var k := Vector2i(floori(p.x / CHUNK), floori(p.z / CHUNK))
	if not v.has(k):
		v[k] = [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedVector2Array()]
	return v[k]


func place(at: Vector3, angle := 0.0) -> void:
	base = at
	turn = angle


func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, col: Color, code := PLASTER, uv0 := Vector2.ZERO, uv1 := Vector2.ZERO) -> void:
	var by := Basis(Vector3.UP, turn)
	a = by * a + base
	b = by * b + base
	c = by * c + base
	d = by * d + base
	n = (by * n).normalized()
	if flip < 0.0:
		a.x = -a.x
		b.x = -b.x
		c.x = -c.x
		d.x = -d.x
		n.x = -n.x
	var bin := _bin((a + c) * 0.5)
	if uv1 == Vector2.ZERO:
		uv1 = Vector2(a.distance_to(b), b.distance_to(c))
	col.a = (code + 0.5) / 16.0
	var fl := (b - a).cross(c - a).dot(n) > 0.0       # clockwise is the front
	var P := [a, b, c, d]
	var U := [uv0, Vector2(uv1.x, uv0.y), uv1, Vector2(uv0.x, uv1.y)]
	for i: int in ([0, 2, 1, 0, 3, 2] if fl else [0, 1, 2, 0, 2, 3]):
		bin[0].append(P[i])
		bin[1].append(n)
		bin[2].append(col)
		bin[3].append(U[i])


## A box standing on y. Corners at the middle of x and z.
func box(at: Vector3, size: Vector3, col: Color, code := PLASTER, top := Color.TRANSPARENT) -> void:
	var h := size * 0.5
	var y0 := at.y
	var y1 := at.y + size.y
	var c := [Vector3(at.x - h.x, 0, at.z - h.z), Vector3(at.x + h.x, 0, at.z - h.z), Vector3(at.x + h.x, 0, at.z + h.z), Vector3(at.x - h.x, 0, at.z + h.z)]
	var ns := [Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0)]
	for i in 4:
		var a: Vector3 = c[i]
		var b: Vector3 = c[(i + 1) % 4]
		var w := a.distance_to(b)
		quad(a + Vector3(0, y0, 0), b + Vector3(0, y0, 0), b + Vector3(0, y1, 0), a + Vector3(0, y1, 0), ns[i], col, code, Vector2(0, y0), Vector2(w, y1))
	quad(c[0] + Vector3(0, y1, 0), c[1] + Vector3(0, y1, 0), c[2] + Vector3(0, y1, 0), c[3] + Vector3(0, y1, 0), Vector3.UP, top if top.a > 0.0 else col, code)
	if y0 > 0.3:
		quad(c[0] + Vector3(0, y0, 0), c[1] + Vector3(0, y0, 0), c[2] + Vector3(0, y0, 0), c[3] + Vector3(0, y0, 0), Vector3.DOWN, col.darkened(0.2), code)


func solid(at: Vector3, size: Vector3) -> void:
	var p := Basis(Vector3.UP, turn) * at + base
	solids.append({at = Vector2(p.x * flip, p.z), half = Vector2(size.x, size.z) * 0.5, turn = turn * flip, top = p.y + size.y})


## Rings of (radius, height) turned round an upright axis.
func lathe(at: Vector3, rings: Array, sides: int, col: Color, code := PLASTER, ribs := 0.0) -> void:
	for i in rings.size() - 1:
		var a: Vector2 = rings[i]
		var b: Vector2 = rings[i + 1]
		var slope := Vector2(b.y - a.y, a.x - b.x).normalized()
		for j in sides:
			var t0 := TAU * j / sides
			var t1 := TAU * (j + 1) / sides
			var d0 := Vector3(cos(t0), 0, sin(t0))
			var d1 := Vector3(cos(t1), 0, sin(t1))
			var mid := (d0 + d1).normalized()
			var c := col.darkened(ribs * (j % 2))
			quad(at + d0 * a.x + Vector3(0, a.y, 0), at + d1 * a.x + Vector3(0, a.y, 0), at + d1 * b.x + Vector3(0, b.y, 0), at + d0 * b.x + Vector3(0, b.y, 0), mid * slope.x + Vector3(0, slope.y, 0), c, code,
				Vector2(t0 * a.x, a.y), Vector2(t1 * a.x, b.y))


func dome(at: Vector3, r: float, col: Color, sides := 14, onion := 1.0) -> void:
	var rings: Array = [Vector2(r * 0.92, 0)]
	for k: Array in [[1.02, 0.18], [1.06, 0.40], [1.0, 0.64], [0.84, 0.88], [0.58, 1.10], [0.28, 1.28], [0.07, 1.42], [0.03, 1.62]]:
		rings.append(Vector2(r * k[0], r * k[1] * onion))
	lathe(at, rings, sides, col, PLASTER, 0.05)
	var top: float = r * 1.60 * onion
	lathe(at + Vector3(0, top, 0), [Vector2(0.02, 0), Vector2(r * 0.09, r * 0.09), Vector2(0.02, r * 0.18), Vector2(r * 0.055, r * 0.24), Vector2(0.01, r * 0.45)], 6, Color(0.86, 0.68, 0.30))


## A sloping roof, ridge along the longer side. at is the middle of its foot. ridge: how long the top is, 1 = a plain gable, less = hipped.
func gable(at: Vector3, s: Vector2, rise: float, col: Color, code := TILES, over := 0.5, ridge := 1.0) -> void:
	var along := s.x >= s.y
	var L := maxf(s.x, s.y) / 2.0 + over
	var W := minf(s.x, s.y) / 2.0 + over
	var f := func(l: float, w: float, y: float) -> Vector3: return at + (Vector3(l, y, w) if along else Vector3(w, y, l))
	var foot := -rise * over / maxf(W, 0.1)
	var R := (L - over * 0.4) * ridge
	for q: float in [-1.0, 1.0]:
		var n: Vector3 = f.call(0, q * rise, W) - at
		quad(f.call(-L, q * W, foot), f.call(L, q * W, foot), f.call(R, 0, rise), f.call(-R, 0, rise), n, col, code)
		quad(f.call(-L, q * W, foot), f.call(L, q * W, foot), f.call(L, q * W, foot - 0.16), f.call(-L, q * W, foot - 0.16), f.call(0, q, 0) - at, col.darkened(0.25), code)
		quad(f.call(-L, 0, foot + 0.02), f.call(L, 0, foot + 0.02), f.call(L, q * W, foot - 0.02), f.call(-L, q * W, foot - 0.02), Vector3.DOWN, col.darkened(0.5), code)
		if ridge < 0.99:
			n = f.call(q * rise, 0, L - R) - at
			quad(f.call(q * L, -W, foot), f.call(q * L, W, foot), f.call(q * R, 0, rise), f.call(q * R, 0, rise), n, col.darkened(0.05), code)
		else:        # the wall under the gable
			quad(f.call(q * (L - over), -W + over, 0), f.call(q * (L - over), W - over, 0), f.call(q * (L - over), 0, rise * 0.97), f.call(q * (L - over), 0, rise * 0.97), f.call(q, 0, 0) - at, Color(0.88, 0.84, 0.76), PLASTER)


## The curved roof of Bengal, with eaves that hang down at the corners like a bent bow.
func bangla(at: Vector3, s: Vector2, rise: float, col: Color, code := BRICK) -> void:
	var along := s.x >= s.y
	var L := maxf(s.x, s.y) / 2.0 + 0.5
	var W := minf(s.x, s.y) / 2.0 + 0.5
	var f := func(l: float, w: float, y: float) -> Vector3: return at + (Vector3(l, y, w) if along else Vector3(w, y, l))
	var N := 8
	var droop := rise * 0.42
	var top := func(l: float, w: float) -> float:        # height of the shell
		return rise * (1.0 - pow(absf(w / W), 1.6)) - droop * pow(absf(l / L), 2.0) + droop * 0.6
	for i in N:
		var l0 := -L + 2.0 * L * i / N
		var l1 := l0 + 2.0 * L / N
		for q: float in [-1.0, 1.0]:
			for k in 3:
				var w0 := q * W * k / 3.0
				var w1 := q * W * (k + 1) / 3.0
				var a: Vector3 = f.call(l0, w0, top.call(l0, w0))
				var b: Vector3 = f.call(l1, w0, top.call(l1, w0))
				var c: Vector3 = f.call(l1, w1, top.call(l1, w1))
				var d: Vector3 = f.call(l0, w1, top.call(l0, w1))
				var n := (b - a).cross(d - a)
				quad(a, b, c, d, n if n.y > 0.0 else -n, col, code)
			var e0: Vector3 = f.call(l0, q * W, top.call(l0, q * W))
			var e1: Vector3 = f.call(l1, q * W, top.call(l1, q * W))
			quad(e0, e1, e1 - Vector3(0, 0.28, 0), e0 - Vector3(0, 0.28, 0), f.call(0, q, 0) - at, col.darkened(0.12), code)
	for q: float in [-1.0, 1.0]:
		for k in 6:
			var w0 := -W + 2.0 * W * k / 6.0
			var w1 := w0 + W / 3.0
			quad(f.call(q * L, w0, -droop), f.call(q * L, w1, -droop), f.call(q * L, w1, top.call(L, w1)), f.call(q * L, w0, top.call(L, w0)), f.call(q, 0, 0) - at, col.darkened(0.10), code)
	quad(f.call(-L, -W, -droop * 0.3), f.call(L, -W, -droop * 0.3), f.call(L, W, -droop * 0.3), f.call(-L, W, -droop * 0.3), Vector3.DOWN, col.darkened(0.5), code)


## A little domed kiosk on four or eight posts.
func chhatri(at: Vector3, r: float, h: float, col: Color, cap: Color) -> void:
	box(at + Vector3(0, -0.12, 0), Vector3(r * 2.3, 0.12, r * 2.3), col)
	for x in [-1, 1]:
		for z in [-1, 1]:
			box(at + Vector3(x * r * 0.86, 0, z * r * 0.86), Vector3(0.17, h, 0.17), col)
	box(at + Vector3(0, h, 0), Vector3(r * 2.7, 0.12, r * 2.7), col)
	dome(at + Vector3(0, h + 0.12, 0), r * 0.92, cap, 10, 0.95)


## A wall face w wide and h high with an arch cut in it. o is the bottom left corner, r points along the wall, n out of it.
func arch(o: Vector3, r: Vector3, n: Vector3, w: float, h: float, open_w: float, spring: float, rise: float, depth: float, col: Color, code := PLASTER, inside := Color(0.16, 0.10, 0.08), frame := Color.TRANSPARENT, cusps := 0) -> void:
	var u := Vector3.UP
	var x0 := (w - open_w) * 0.5
	var x1 := x0 + open_w
	quad(o, o + r * x0, o + r * x0 + u * h, o + u * h, n, col, code, Vector2(0, o.y), Vector2(x0, o.y + h))
	quad(o + r * x1, o + r * w, o + r * w + u * h, o + r * x1 + u * h, n, col, code, Vector2(x1, o.y), Vector2(w, o.y + h))
	var pts: Array = []
	var N := 12
	for i in N + 1:
		var t := float(i) / N
		var s := absf(t * 2.0 - 1.0)
		var y := spring + rise * (pow(1.0 - s * s, 0.62) * 0.86 + 0.14 * (1.0 - s))
		if cusps > 0:
			y -= absf(sin(t * PI * cusps)) * -0.10 + 0.10
		pts.append(Vector2(x0 + open_w * t, maxf(y, spring)))
	for i in N:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		quad(o + r * a.x + u * a.y, o + r * b.x + u * b.y, o + r * b.x + u * h, o + r * a.x + u * h, n, col, code, Vector2(a.x, o.y + a.y), Vector2(b.x, o.y + h))
		quad(o + r * a.x + u * a.y, o + r * b.x + u * b.y, o + r * b.x + u * b.y - n * depth, o + r * a.x + u * a.y - n * depth, Vector3.DOWN, col.darkened(0.25), code)
		if inside.a > 0.0:
			quad(o + r * a.x - n * depth, o + r * b.x - n * depth, o + r * b.x + u * b.y - n * depth, o + r * a.x + u * a.y - n * depth, n, inside, PLASTER)
	for x: Array in [[x0, 1.0], [x1, -1.0]]:
		quad(o + r * x[0], o + r * x[0] - n * depth, o + r * x[0] - n * depth + u * spring, o + r * x[0] + u * spring, r * x[1], col.darkened(0.12), code)
	if frame.a > 0.0:      # a pale line round the panel
		var e := 0.09
		var fx0 := x0 - 0.22
		var fx1 := x1 + 0.22
		var top := minf(spring + rise + 0.3, h - 0.12)
		var out := n * 0.015
		quad(o + r * fx0 + out, o + r * (fx0 + e) + out, o + r * (fx0 + e) + u * top + out, o + r * fx0 + u * top + out, n, frame)
		quad(o + r * (fx1 - e) + out, o + r * fx1 + out, o + r * fx1 + u * top + out, o + r * (fx1 - e) + u * top + out, n, frame)
		quad(o + r * fx0 + u * (top - e) + out, o + r * fx1 + u * (top - e) + out, o + r * fx1 + u * top + out, o + r * fx0 + u * top + out, n, frame)


## Pointed battlements along a line.
func merlons(from: Vector3, to: Vector3, col: Color, code := STONE, size := 0.9) -> void:
	var d := to - from
	var n := maxi(1, int(d.length() / (size * 1.5)))
	var r := d.normalized()
	var out := r.cross(Vector3.UP)
	for i in n:
		var c := from + d * ((i + 0.5) / n)
		var w := size * 0.5
		for s in [1, -1]:
			var o: Vector3 = out * 0.16 * s
			quad(c - r * w + o, c + r * w + o, c + r * w + Vector3(0, size * 0.75, 0) + o, c - r * w + Vector3(0, size * 0.75, 0) + o, out * s, col, code)
			quad(c - r * w + Vector3(0, size * 0.75, 0) + o, c + r * w + Vector3(0, size * 0.75, 0) + o, c + Vector3(0.0, size * 1.3, 0) + o, c + Vector3(0, size * 1.3, 0) + o, out * s, col, code)
		quad(c - r * w + out * 0.16, c - r * w - out * 0.16, c + Vector3(0, size * 1.3, 0) - out * 0.16, c + Vector3(0, size * 1.3, 0) + out * 0.16, -r + Vector3.UP, col, code)
		quad(c + r * w + out * 0.16, c + r * w - out * 0.16, c + Vector3(0, size * 1.3, 0) - out * 0.16, c + Vector3(0, size * 1.3, 0) + out * 0.16, r + Vector3.UP, col, code)


## A sloping cloth on two poles in front of a shop.
func awning(o: Vector3, r: Vector3, n: Vector3, w: float, y: float, out: float, col: Color, col2: Color) -> void:
	var k := maxi(3, int(w / 0.55))
	for i in k:
		var a := w * i / k
		var b := w * (i + 1) / k
		var c := col if i % 2 else col2
		var sag := func(x: float) -> float: return -0.16 * sin(PI * x / w)
		var p0 := o + r * a + Vector3(0, y, 0)
		var p1 := o + r * b + Vector3(0, y, 0)
		var q0 := o + r * a + n * out + Vector3(0, y - 0.75 + sag.call(a), 0)
		var q1 := o + r * b + n * out + Vector3(0, y - 0.75 + sag.call(b), 0)
		quad(p0, p1, q1, q0, n * 0.4 + Vector3.UP, c, CLOTH)
		quad(q0, q1, q1 + Vector3(0, -0.22, 0), q0 + Vector3(0, -0.22, 0), n, c.darkened(0.1), CLOTH)
	for x in [0.08, w - 0.08]:
		var p: Vector3 = o + r * x + n * (out - 0.05)
		box(p, Vector3(0.09, y - 0.78, 0.09), Color(0.42, 0.28, 0.17), WOOD)


func meshes(into: Node3D) -> void:
	if shader == null:
		shader = Shader.new()
		shader.code = CODE.replace("%s", Look.COLOUR)
	var m := ShaderMaterial.new()
	m.shader = shader
	for k in v:
		var a: Array = []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v[k][0]
		a[Mesh.ARRAY_NORMAL] = v[k][1]
		a[Mesh.ARRAY_COLOR] = v[k][2]
		a[Mesh.ARRAY_TEX_UV] = v[k][3]
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		var n := MeshInstance3D.new()
		n.mesh = am
		n.material_override = m
		into.add_child(n)
	v.clear()


const CODE := "
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
varying flat int kind;
varying vec3 w;
%s
float h2(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float noise(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y); }
void vertex() { kind = int(floor(COLOR.a * 16.0)); w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 c = COLOR.rgb;
	float near = clamp(1.5 - length(VERTEX) * 0.022, 0.0, 1.0);
	vec2 flatp = abs(NORMAL.y) > 2.0 ? w.xz : UV;
	float big = noise(w.xz * 0.45 + w.y * 0.6);
	float fine = noise(UV * 9.0);
	float h = 0.0;
	ROUGHNESS = 0.95; SPECULAR = 0.15; METALLIC = 0.0;
	if (kind == 0 || kind == 6) {
		c *= 0.86 + 0.18 * big + 0.07 * (fine - 0.5) * near;
		float streak = noise(vec2(UV.x * 3.1, UV.y * 0.35));
		c *= 1.0 - 0.16 * smoothstep(0.55, 0.9, streak);
		c *= mix(vec3(0.70, 0.62, 0.54), vec3(1.0), smoothstep(0.0, 0.9, w.y + big * 0.5));
		h = (noise(UV * 3.0) * 0.6 + fine * 0.4) * 0.018;
		if (kind == 6) c *= 0.88 + 0.24 * noise(UV * vec2(3.0, 14.0));
	} else if (kind == 1) {
		vec2 b = vec2(UV.x / 0.66, UV.y / 0.32);
		b.x += 0.5 * mod(floor(b.y), 2.0);
		vec2 f = fract(b); vec2 id = floor(b);
		float edge = min(min(f.x, 1.0 - f.x) * 0.66, min(f.y, 1.0 - f.y) * 0.32);
		c *= 0.84 + 0.26 * h2(id + 7.0);
		c *= 1.0 - 0.38 * near * (1.0 - smoothstep(0.0, 0.028, edge));
		h = smoothstep(0.0, 0.035, edge) * 0.022 + h2(id) * 0.008 + fine * 0.004;
		c *= 0.86 + 0.2 * big;
		c *= mix(vec3(0.74, 0.68, 0.62), vec3(1.0), smoothstep(0.0, 1.0, w.y + big * 0.5));
	} else if (kind == 2) { c *= 0.80 + 0.30 * noise(UV * vec2(30.0, 2.5)); }
	else if (kind == 3) { c *= 0.93 + 0.10 * sin(UV.x * 160.0) * near; ROUGHNESS = 1.0; }
	else if (kind == 4) {
		float r = noise(w.xz * 2.2 + TIME * 0.35) + noise(w.xz * 3.7 - TIME * 0.28);
		c *= 0.8 + 0.25 * r; ROUGHNESS = 0.08; SPECULAR = 0.7;
	} else if (kind == 5) {
		vec2 b = w.xz / vec2(0.86, 0.58); b.x += 0.5 * mod(floor(b.y), 2.0); vec2 f = fract(b);
		float edge = min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y));
		c *= 0.84 + 0.24 * h2(floor(b)); c *= 1.0 - 0.28 * near * (1.0 - smoothstep(0.0, 0.05, edge));
		h = smoothstep(0.0, 0.07, edge) * 0.016 + noise(w.xz * 9.0) * 0.004;
		c = mix(c, vec3(0.60, 0.48, 0.36), 0.55 * smoothstep(0.45, 0.75, noise(w.xz * 0.22)));
	} else if (kind == 8) {      // clay tiles, in rows that lap
		vec2 b = UV / vec2(0.24, 0.32); vec2 f = fract(b);
		float round_ = sin(f.x * 3.14159);
		float lap = smoothstep(0.0, 0.18, f.y);
		c *= mix(0.92, (0.62 + 0.46 * round_) * (0.66 + 0.34 * lap), near) * (0.82 + 0.32 * h2(floor(b)));
		c = mix(c, vec3(0.34, 0.30, 0.24), 0.45 * smoothstep(0.55, 0.85, big));
		h = (round_ * 0.03 + lap * 0.012);
	} else if (kind == 9) {      // small flat bricks
		vec2 b = vec2(UV.x / 0.27, UV.y / 0.075);
		b.x += 0.5 * mod(floor(b.y), 2.0);
		vec2 f = fract(b);
		float edge = min(min(f.x, 1.0 - f.x) * 0.27, min(f.y, 1.0 - f.y) * 0.075);
		c *= 0.80 + 0.32 * h2(floor(b));
		c = mix(c, c * 1.25 + 0.05, near * (1.0 - smoothstep(0.003, 0.010, edge)));
		c *= 0.84 + 0.24 * big;
		h = smoothstep(0.0, 0.010, edge) * 0.008;
	} else if (kind == 10) {     // rows of painted figures in niches
		vec2 b = UV / vec2(0.62, 0.95); vec2 id = floor(b); vec2 f = fract(b) - vec2(0.5, 0.0);
		float r = h2(id + 3.0);
		float body = smoothstep(0.24, 0.19, abs(f.x + 0.05 * sin(f.y * 9.0 + r * 6.0)) + 0.10 * abs(f.y - 0.38)) * step(0.06, f.y) * step(f.y, 0.62);
		float head_ = smoothstep(0.13, 0.10, length((f - vec2(0.0, 0.70)) * vec2(0.65, 1.0)));
		float arms = smoothstep(0.06, 0.03, abs(f.y - 0.50 - abs(f.x) * (r - 0.4))) * step(abs(f.x), 0.36);
		float man = max(max(body, head_), arms);
		vec3 paint = r < 0.2 ? vec3(0.30, 0.56, 0.52) : (r < 0.4 ? vec3(0.78, 0.30, 0.22) : (r < 0.6 ? vec3(0.90, 0.68, 0.26) : (r < 0.8 ? vec3(0.88, 0.82, 0.70) : vec3(0.36, 0.44, 0.66))));
		float show = near * 0.85 + 0.15;
		vec3 niche = c * (0.62 + 0.38 * smoothstep(0.30, 0.46, abs(f.x)));
		vec3 fig = mix(c * 1.12, paint, c.r - c.b > 0.42 ? 0.05 : 0.62);
		c = mix(c * 0.95, mix(niche, fig * (0.78 + 0.3 * f.y), man), show);
		c *= 0.86 + 0.2 * big;
		h = man * 0.05 + smoothstep(0.34, 0.46, abs(f.x)) * 0.03;
	} else { c *= 0.70 + 0.5 * noise(UV * vec2(26.0, 2.0)); c *= 0.85 + 0.2 * big; }
	ALBEDO = lit(c * 0.72);
	if (!FRONT_FACING) NORMAL = -NORMAL;
	if (near > 0.1 && h > 0.0) {
		vec3 dx = dFdx(VERTEX); vec3 dy = dFdy(VERTEX);
		vec3 r1 = cross(dy, NORMAL); vec3 r2 = cross(NORMAL, dx);
		float det = dot(dx, r1);
		h *= near;
		NORMAL = normalize(abs(det) * NORMAL - sign(det) * (dFdx(h) * r1 + dFdy(h) * r2));
	}
}
"
