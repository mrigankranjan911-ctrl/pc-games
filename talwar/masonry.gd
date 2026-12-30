class_name Masonry
extends RefCounted
## Builds walls, arches, domes and roofs into a few big meshes. Colours are screen colours; the material number goes in alpha.

enum { PLASTER, STONE, WOOD, CLOTH, WATER, PAVING, MUD, THATCH }
const CHUNK := 34.0
static var shader: Shader
var v := {}          ## chunk -> [verts, normals, colours, uvs]
var solids: Array = []   ## {at: Vector2, half: Vector2, turn, top}
var turn := 0.0      ## everything is turned and moved by these
var base := Vector3.ZERO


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
	var bin := _bin((a + c) * 0.5)
	if uv1 == Vector2.ZERO:
		uv1 = Vector2(a.distance_to(b), b.distance_to(c))
	col.a = (code + 0.5) / 8.0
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
	solids.append({at = Vector2(p.x, p.z), half = Vector2(size.x, size.z) * 0.5, turn = turn, top = p.y + size.y})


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
void vertex() { kind = int(floor(COLOR.a * 8.0)); w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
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
