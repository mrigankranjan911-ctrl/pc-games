class_name Masonry
extends RefCounted
## Builds walls, arches, domes and roofs into a few big meshes. Colours are screen colours; the material number goes in alpha.

enum { PLASTER, STONE, WOOD, CLOTH, WATER, PAVING, MUD, THATCH, TILES, BRICK, FIGURES, ASHLAR, MARBLE, FRIEZE, FLOOR, BROCADE, RUBBLE, EARTH, JALI, DOOR, CARVED, OLD, METAL, GLOW, PLAIN, STREET, SETTS, CLAY }
const CHUNK := 34.0
static var shader: Shader
static var mat: ShaderMaterial
var dirt := false        ## earth banks up against whatever stands on the ground
var ground := Color(0.66, 0.55, 0.43)
var fine := false    ## small things that needn't be drawn from far off
var trim := 0        ## 2 = carving that needs no shadow, 3 = the same, and gone from far off
var v := {}          ## chunk -> [verts, normals, colours, uvs, order]
var solids: Array = []   ## {at: Vector2, half: Vector2, turn, top}
var turn := 0.0      ## everything is turned and moved by these
var base := Vector3.ZERO
var flip := 1.0      ## -1 builds everything the other way round


func _bin(p: Vector3) -> Array:
	var k := Vector3i(floori(p.x / CHUNK), 1 if fine else trim, floori(p.z / CHUNK))
	if not v.has(k):
		v[k] = [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedVector2Array(), PackedInt32Array()]
	return v[k]


func place(at: Vector3, angle := 0.0) -> void:
	base = at
	turn = angle


func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, col: Color, code := PLASTER, uv0 := Vector2.ZERO, uv1 := Vector2.ZERO, uvs: Array = [], ns: Array = []) -> void:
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
	col.a = (code + 0.5) / 32.0
	var fl := (b - a).cross(c - a).dot(n) > 0.0       # clockwise is the front
	var P := [a, b, c, d]
	var U := uvs if uvs.size() == 4 else [uv0, Vector2(uv1.x, uv0.y), uv1, Vector2(uv0.x, uv1.y)]
	var first: int = bin[0].size()
	for i in 4:
		bin[0].append(P[i])
		bin[1].append(n if ns.is_empty() else _turned(by * (ns[i] as Vector3)))
		bin[2].append(col)
		bin[3].append(U[i])
	for i: int in ([0, 2, 1, 0, 3, 2] if fl else [0, 1, 2, 0, 2, 3]):
		bin[4].append(first + i)


func _turned(n: Vector3) -> Vector3:
	return Vector3(n.x * flip, n.y, n.z).normalized()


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


## A square pole from a to b.
func beam(a: Vector3, b: Vector3, thick: float, col: Color, code := WOOD) -> void:
	var d := (b - a).normalized()
	var s := d.cross(Vector3.UP if absf(d.y) < 0.95 else Vector3.BACK).normalized() * thick * 0.5
	var t := s.cross(d)
	var l := a.distance_to(b)
	for q: Array in [[s, t], [t, -s], [-s, -t], [-t, s]]:
		var o: Vector3 = q[0]
		var e: Vector3 = q[1]
		quad(a + o - e, a + o + e, b + o + e, b + o - e, o, col, code, Vector2.ZERO, Vector2.ONE, [Vector2(0, 0), Vector2(thick, 0), Vector2(thick, l), Vector2(0, l)])
	quad(a - s - t, a + s - t, a + s + t, a - s + t, -d, col.lightened(0.1), code)
	quad(b - s - t, b + s - t, b + s + t, b - s + t, d, col.lightened(0.1), code)


func solid(at: Vector3, size: Vector3) -> void:
	var p := Basis(Vector3.UP, turn) * at + base
	solids.append({at = Vector2(p.x * flip, p.z), half = Vector2(size.x, size.z) * 0.5, turn = turn * flip, top = p.y + size.y})


## Rings of (radius, height) turned round an upright axis. Round things are lit as round.
func lathe(at: Vector3, rings: Array, sides: int, col: Color, code := PLASTER, ribs := 0.0) -> void:
	var slopes: Array = []
	for i in rings.size() - 1:
		slopes.append(Vector2(rings[i + 1].y - rings[i].y, rings[i].x - rings[i + 1].x).normalized())
	var round_: bool = sides > 8 or (sides == 8 and rings[0].x < 0.8)
	var along := 0.0
	for i in rings.size() - 1:
		var a: Vector2 = rings[i]
		var b: Vector2 = rings[i + 1]
		var slope: Vector2 = slopes[i]
		var low := slope
		var high := slope
		if i > 0 and slope.dot(slopes[i - 1]) > 0.62:
			low = (slope + slopes[i - 1]).normalized()
		if i < slopes.size() - 1 and slope.dot(slopes[i + 1]) > 0.62:
			high = (slope + slopes[i + 1]).normalized()
		var next := along + a.distance_to(b)
		var wide := maxf(a.x, b.x)
		for j in sides:
			var t0 := TAU * j / sides
			var t1 := TAU * (j + 1) / sides
			var d0 := Vector3(cos(t0), 0, sin(t0))
			var d1 := Vector3(cos(t1), 0, sin(t1))
			var mid := (d0 + d1).normalized()
			var e0 := d0 if round_ and ribs == 0.0 else mid
			var e1 := d1 if round_ and ribs == 0.0 else mid
			var c := col.darkened(ribs * (j % 2))
			quad(at + d0 * a.x + Vector3(0, a.y, 0), at + d1 * a.x + Vector3(0, a.y, 0), at + d1 * b.x + Vector3(0, b.y, 0), at + d0 * b.x + Vector3(0, b.y, 0), mid * slope.x + Vector3(0, slope.y, 0), c, code,
				Vector2(t0 * wide, along), Vector2(t1 * wide, next), [], [e0 * low.x + Vector3(0, low.y, 0), e1 * low.x + Vector3(0, low.y, 0), e1 * high.x + Vector3(0, high.y, 0), e0 * high.x + Vector3(0, high.y, 0)])
		along = next


func dome(at: Vector3, r: float, col: Color, sides := 14, onion := 1.0) -> void:
	var rings: Array = [Vector2(r * 0.92, 0)]
	for k: Array in [[1.02, 0.18], [1.06, 0.40], [1.0, 0.64], [0.84, 0.88], [0.58, 1.10], [0.28, 1.28], [0.07, 1.42], [0.03, 1.62]]:
		rings.append(Vector2(r * k[0], r * k[1] * onion))
	lathe(at, rings, sides, col, MARBLE)
	var top: float = r * 1.60 * onion
	lathe(at + Vector3(0, top, 0), [Vector2(0.02, 0), Vector2(r * 0.09, r * 0.09), Vector2(0.02, r * 0.18), Vector2(r * 0.055, r * 0.24), Vector2(0.01, r * 0.45)], 6, Color(0.95, 0.72, 0.30), METAL)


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


## A little domed kiosk on four posts, with eaves.
func chhatri(at: Vector3, r: float, h: float, col: Color, cap: Color) -> void:
	box(at + Vector3(0, -0.12, 0), Vector3(r * 2.3, 0.12, r * 2.3), col, ASHLAR)
	for x in [-1, 1]:
		for z in [-1, 1]:
			var p := at + Vector3(x * r * 0.86, 0, z * r * 0.86)
			box(p, Vector3(0.15, h, 0.15), col, ASHLAR)
			box(p, Vector3(0.24, 0.16, 0.24), col, ASHLAR)
			box(p + Vector3(0, h - 0.18, 0), Vector3(0.28, 0.18, 0.28), col, ASHLAR)
	var e := r * 1.05
	var f := r * 1.38
	for d: Vector3 in [Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(-1, 0, 0)]:
		var q := Vector3(d.z, 0, -d.x)
		quad(at + d * f - q * f + Vector3(0, h - 0.10, 0), at + d * f + q * f + Vector3(0, h - 0.10, 0), at + d * e + q * e + Vector3(0, h + 0.14, 0), at + d * e - q * e + Vector3(0, h + 0.14, 0), d * 0.4 + Vector3.UP, col, ASHLAR)
		quad(at + d * f - q * f + Vector3(0, h - 0.13, 0), at + d * f + q * f + Vector3(0, h - 0.13, 0), at + d * f + q * f + Vector3(0, h - 0.06, 0), at + d * f - q * f + Vector3(0, h - 0.06, 0), d, col, ASHLAR)
	quad(at + Vector3(-f, h - 0.13, -f), at + Vector3(f, h - 0.13, -f), at + Vector3(f, h - 0.13, f), at + Vector3(-f, h - 0.13, f), Vector3.DOWN, col.darkened(0.3), ASHLAR)
	lathe(at + Vector3(0, h + 0.12, 0), [Vector2(r * 1.02, 0), Vector2(r * 1.02, 0.14)], 10, col, ASHLAR)
	dome(at + Vector3(0, h + 0.24, 0), r * 0.92, cap, 12, 0.95)


## A sloping stone eave on carved brackets, along the bottom of a line o + r * w at height y.
func eave(o: Vector3, r: Vector3, n: Vector3, w: float, y: float, out: float, col: Color, code := ASHLAR, every := 1.15) -> void:
	var u := Vector3.UP
	var drop := out * 0.42
	var a := o + u * y
	quad(a + n * out - u * drop, a + r * w + n * out - u * drop, a + r * w, a, n * 0.45 + u, col, code)
	quad(a + n * out - u * (drop + 0.07), a + r * w + n * out - u * (drop + 0.07), a + r * w + n * out - u * drop, a + n * out - u * drop, n, col, code)
	quad(a - u * 0.07, a + r * w - u * 0.07, a + r * w + n * out - u * (drop + 0.07), a + n * out - u * (drop + 0.07), -n * 0.4 - u, col.darkened(0.30), code)
	if every <= 0.0:
		return
	var k := maxi(1, roundi(w / every))
	var was := trim
	trim = 3
	for i in k:          # brackets, each a curved step
		var c := a + r * (w * (i + 0.5) / k) - u * 0.07
		for s: float in [-0.055, 0.055]:
			quad(c + r * s - u * out * 0.95, c + r * s + n * out * 0.18 - u * out * 0.80, c + r * s + n * out * 0.80 - u * out * 0.36, c + r * s, r * signf(s), col.darkened(0.06), code)
		quad(c - r * 0.055 - u * out * 0.95, c + r * 0.055 - u * out * 0.95, c + r * 0.055 + n * out * 0.18 - u * out * 0.80, c - r * 0.055 + n * out * 0.18 - u * out * 0.80, n - u, col.darkened(0.12), code)
		quad(c - r * 0.055 + n * out * 0.18 - u * out * 0.80, c + r * 0.055 + n * out * 0.18 - u * out * 0.80, c + r * 0.055 + n * out * 0.80 - u * out * 0.36, c - r * 0.055 + n * out * 0.80 - u * out * 0.36, n - u, col.darkened(0.05), code)
	trim = was


## A strip along a wall that stands out a little: carving, a cornice, a painted line.
func strip(o: Vector3, r: Vector3, n: Vector3, w: float, y: float, h: float, out: float, col: Color, code := CARVED) -> void:
	var u := Vector3.UP
	var was := trim
	trim = 2
	var a := o + u * y + n * out
	quad(a, a + r * w, a + r * w + u * h, a + u * h, n, col, code, Vector2(0, 0), Vector2(w * (1.0 / h if code == CARVED else 1.0), 1.0 if code == CARVED else h))
	quad(a + u * h, a + r * w + u * h, a + r * w + u * h - n * out, a + u * h - n * out, u, col, ASHLAR)
	quad(a, a + r * w, a + r * w - n * out, a - n * out, -u, col.darkened(0.35), ASHLAR)
	trim = was


## A wheel standing up. axis is the way the axle points.
func wheel(c: Vector3, axis: Vector3, rad: float, col: Color) -> void:
	var up := Vector3.UP
	var f := axis.cross(up).normalized()
	for i in 12:
		var a0 := TAU * i / 12.0
		var a1 := TAU * (i + 1) / 12.0
		var d0 := f * cos(a0) + up * sin(a0)
		var d1 := f * cos(a1) + up * sin(a1)
		for s: float in [-0.045, 0.045]:
			quad(c + d0 * rad * 0.82 + axis * s, c + d1 * rad * 0.82 + axis * s, c + d1 * rad + axis * s, c + d0 * rad + axis * s, axis * signf(s), col, WOOD)
		quad(c + d0 * rad - axis * 0.045, c + d1 * rad - axis * 0.045, c + d1 * rad + axis * 0.045, c + d0 * rad + axis * 0.045, d0 + d1, col.darkened(0.2), WOOD)
		quad(c + d0 * rad * 0.82 - axis * 0.045, c + d1 * rad * 0.82 - axis * 0.045, c + d1 * rad * 0.82 + axis * 0.045, c + d0 * rad * 0.82 + axis * 0.045, -d0 - d1, col.darkened(0.4), WOOD)
		if i % 2 == 0:
			var t := axis.cross(d0) * 0.035
			for s: float in [-0.02, 0.02]:
				quad(c - t + axis * s, c + t + axis * s, c + t + d0 * rad * 0.84 + axis * s, c - t + d0 * rad * 0.84 + axis * s, axis * signf(s), col, WOOD)
	for s: float in [-0.10, 0.10]:
		quad(c + (f + up) * 0.09 + axis * s, c + (up - f) * 0.09 + axis * s, c - (f + up) * 0.09 + axis * s, c + (f - up) * 0.09 + axis * s, axis * signf(s), col.darkened(0.2), WOOD)


# --- Real things, from photographed models ---------------------------------------

static var stock := {}          ## name -> mesh
static var prop_mat: ShaderMaterial
var tools := {}                 ## chunk -> SurfaceTool


static func load_props() -> void:
	if not stock.is_empty():
		return
	var s: Node = load("res://assets/town/props.glb").instantiate()
	for n in s.get_children():
		if n is MeshInstance3D:
			stock[String(n.name)] = n.mesh
	s.free()
	prop_mat = ShaderMaterial.new()
	prop_mat.shader = Shader.new()
	prop_mat.shader.code = PROP_CODE.replace("%s", Look.COLOUR)
	prop_mat.set_shader_parameter("pics", load("res://assets/town/props_a.webp"))
	prop_mat.set_shader_parameter("bumps", load("res://assets/town/props_n.webp"))


## Stands a thing on at, turned by angle.
func prop(what: String, at: Vector3, angle := 0.0, size := 1.0, tip := 0.0) -> void:
	load_props()
	if not stock.has(what):
		push_error("no such thing: " + what)
		return
	var p := Basis(Vector3.UP, turn) * at + base
	var a := angle + turn
	if flip < 0.0:
		p.x = -p.x
		a = -a
	var k := Vector2i(floori(p.x / CHUNK), floori(p.z / CHUNK))
	if not tools.has(k):
		tools[k] = SurfaceTool.new()
	var b := Basis(Vector3.UP, a)
	if tip != 0.0:
		b = b * Basis(Vector3.RIGHT, tip)
	tools[k].append_from(stock[what], 0, Transform3D(b.scaled(Vector3.ONE * size), p))


const PROP_CODE := "
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back;
uniform sampler2DArray pics : filter_linear_mipmap, repeat_enable;
uniform sampler2DArray bumps : filter_linear_mipmap, repeat_enable;
varying flat float layer;
%s
void vertex() { layer = floor(UV2.x * 64.0); }
void fragment() {
	vec4 t = texture(pics, vec3(UV, layer));
	ALBEDO = lit(t.rgb);
	float metal = step(t.a, 0.5);
	METALLIC = metal * 0.7;
	ROUGHNESS = clamp(metal > 0.5 ? t.a * 2.0 : t.a * 2.0 - 1.0, 0.22, 1.0);
	SPECULAR = 0.3;
	if (length(VERTEX) < 14.0) {
		vec2 m = texture(bumps, vec3(UV, layer)).ag * 2.0 - 1.0;
		vec3 dx = dFdx(VERTEX); vec3 dy = dFdy(VERTEX); vec2 ux = dFdx(UV); vec2 uy = dFdy(UV);
		vec3 a = cross(dy, NORMAL); vec3 b = cross(NORMAL, dx);
		vec3 T = a * ux.x + b * uy.x; vec3 B = a * ux.y + b * uy.y;
		NORMAL = normalize(NORMAL + (T * m.x - B * m.y) * inversesqrt(max(max(dot(T, T), dot(B, B)), 1e-12)) * 0.8);
	}
}
"


## A wall face w wide and h high with an arch cut in it. o is the bottom left corner, r points along the wall, n out of it.
func arch(o: Vector3, r: Vector3, n: Vector3, w: float, h: float, open_w: float, spring: float, rise: float, depth: float, col: Color, code := PLASTER, inside := Color(0.16, 0.10, 0.08), frame := Color.TRANSPARENT, cusps := 0, fill := PLASTER) -> void:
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
		quad(o + r * a.x + u * a.y, o + r * b.x + u * b.y, o + r * b.x + u * h, o + r * a.x + u * h, n, col, code, Vector2.ZERO, Vector2.ONE, [Vector2(a.x, o.y + a.y), Vector2(b.x, o.y + b.y), Vector2(b.x, o.y + h), Vector2(a.x, o.y + h)])
		quad(o + r * a.x + u * a.y, o + r * b.x + u * b.y, o + r * b.x + u * b.y - n * depth, o + r * a.x + u * a.y - n * depth, Vector3.DOWN, col.darkened(0.25), code)
		if inside.a > 0.0:
			quad(o + r * a.x - n * depth, o + r * b.x - n * depth, o + r * b.x + u * b.y - n * depth, o + r * a.x + u * a.y - n * depth, n, inside, fill, Vector2.ZERO, Vector2.ONE, [Vector2(a.x, 0), Vector2(b.x, 0), Vector2(b.x, b.y), Vector2(a.x, a.y)])
	for x: Array in [[x0, 1.0], [x1, -1.0]]:
		quad(o + r * x[0], o + r * x[0] - n * depth, o + r * x[0] - n * depth + u * spring, o + r * x[0] + u * spring, r * x[1], col.darkened(0.12), code)
	var was := trim
	trim = 3
	if frame.a > 0.0:      # a moulding that stands out round the opening, and a panel round that
		var wide := open_w > 1.4
		var e := 0.13 if wide else 0.07
		var lift := n * (0.07 if wide else 0.04)
		var mid := Vector2((x0 + x1) * 0.5, spring)
		for i in N:
			var a: Vector2 = pts[i]
			var b: Vector2 = pts[i + 1]
			var a2 := a + (a - mid).normalized() * e
			var b2 := b + (b - mid).normalized() * e
			quad(o + r * a.x + u * a.y + lift, o + r * b.x + u * b.y + lift, o + r * b2.x + u * b2.y + lift, o + r * a2.x + u * a2.y + lift, n, frame, ASHLAR)
			if wide:
				quad(o + r * a2.x + u * a2.y, o + r * b2.x + u * b2.y, o + r * b2.x + u * b2.y + lift, o + r * a2.x + u * a2.y + lift, u, frame.darkened(0.1), ASHLAR)
		for x: float in [x0 - e, x1]:
			quad(o + r * x + lift, o + r * (x + e) + lift, o + r * (x + e) + u * spring + lift, o + r * x + u * spring + lift, n, frame, ASHLAR)
			for q: float in ([0.0, e] if wide else []):
				quad(o + r * (x + q), o + r * (x + q) + lift, o + r * (x + q) + lift + u * spring, o + r * (x + q) + u * spring, r * (1.0 if q > 0.0 else -1.0), frame.darkened(0.08), ASHLAR)
		if wide and w - open_w > 0.7:
			var f := 0.07
			var fx0 := maxf(x0 - 0.30, 0.02)
			var fx1 := minf(x1 + 0.30, w - 0.02)
			var top := minf(spring + rise + 0.32, h - 0.08)
			var out := n * 0.035
			quad(o + r * fx0 + out, o + r * (fx0 + f) + out, o + r * (fx0 + f) + u * top + out, o + r * fx0 + u * top + out, n, frame, ASHLAR)
			quad(o + r * (fx1 - f) + out, o + r * fx1 + out, o + r * fx1 + u * top + out, o + r * (fx1 - f) + u * top + out, n, frame, ASHLAR)
			quad(o + r * fx0 + u * (top - f) + out, o + r * fx1 + u * (top - f) + out, o + r * fx1 + u * top + out, o + r * fx0 + u * top + out, n, frame, ASHLAR)
	trim = was


## The same arch as a shallow niche or a shut window on a wall that's already there.
func niche(o: Vector3, r: Vector3, n: Vector3, w: float, h: float, open_w: float, spring: float, rise: float, col: Color, code: int, ink: Color, frame := Color.TRANSPARENT, cusps := 0, fill := PLASTER, out := 0.11) -> void:
	var u := Vector3.UP
	var a := o + n * out
	var was := trim
	trim = 2
	arch(a, r, n, w, h, open_w, spring, rise, out - 0.012, col, code, ink, frame, cusps, fill)
	quad(a, a + u * h, a + u * h - n * out, a - n * out, -r, col.darkened(0.1), code)
	quad(a + r * w, a + r * w + u * h, a + r * w + u * h - n * out, a + r * w - n * out, r, col.darkened(0.1), code)
	quad(a + u * h, a + r * w + u * h, a + r * w + u * h - n * out, a + u * h - n * out, u, col, code)
	quad(a, a + r * w, a + r * w - n * out, a - n * out, -u, col.darkened(0.3), code)
	trim = was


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


static func material() -> ShaderMaterial:
	if mat == null:
		shader = Shader.new()
		shader.code = CODE.replace("%s", Look.COLOUR)
		mat = ShaderMaterial.new()
		mat.shader = shader
		mat.set_shader_parameter("walls", load("res://assets/town/walls_a.webp"))
		mat.set_shader_parameter("bumps", load("res://assets/town/walls_n.webp"))
	return mat


## Dust and damp where a wall meets the ground, dark at the wall and fading out.
func skirts() -> void:
	var was := [turn, base, flip, trim, fine]
	flip = 1.0
	trim = 3
	for s: Dictionary in solids:
		if s.top < 2.4 or s.half.x < 0.7 or s.half.y < 0.7:
			continue
		place(Vector3(s.at.x, 0, s.at.y), s.turn)
		for i in 4:
			var n := Basis(Vector3.UP, i * PI / 2.0) * Vector3(0, 0, 1)
			var r := n.cross(Vector3.UP) * -1.0
			var w: float = s.half.x if i % 2 == 0 else s.half.y
			var d: float = s.half.y if i % 2 == 0 else s.half.x
			var k := maxi(1, int(w * 2.0 / 5.0))
			for j in k:
				var x0 := -w + 2.0 * w * j / k
				var x1 := x0 + 2.0 * w / k
				var e0 := 0.5 if j == 0 else 0.0
				var e1 := 0.5 if j == k - 1 else 0.0
				var o := n * d
				quad(o + r * (x0 - e0) + n * 0.75 + Vector3(0, 0.042, 0), o + r * (x1 + e1) + n * 0.75 + Vector3(0, 0.042, 0), o + r * x1 + Vector3(0, 0.13, 0), o + r * x0 + Vector3(0, 0.13, 0), Vector3.UP * 2.0 + n * 0.3, ground, EARTH)
				var bin := _bin(Basis(Vector3.UP, turn) * ((o + r * (x0 - e0) + n * 0.75 + o + r * x1) * 0.5) + base)
				var code: float = bin[2][-1].a
				for q in 2:
					var c := ground.darkened(0.55)
					c.a = code
					bin[2][bin[2].size() - 1 - q] = c
	turn = was[0]
	base = was[1]
	flip = was[2]
	trim = was[3]
	fine = was[4]


func meshes(into: Node3D, pace := Pace.now()) -> void:
	if dirt:
		skirts()
	var m := material()
	for k in v:
		var a: Array = []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v[k][0]
		a[Mesh.ARRAY_NORMAL] = v[k][1]
		a[Mesh.ARRAY_COLOR] = v[k][2]
		a[Mesh.ARRAY_TEX_UV] = v[k][3]
		a[Mesh.ARRAY_INDEX] = v[k][4]
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		var n := MeshInstance3D.new()
		n.mesh = am
		n.material_override = m
		if k.y > 0:
			if k.y != 2:
				n.visibility_range_end = 62.0 if k.y == 1 else 84.0
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		into.add_child(n)
		await pace.rest()
	v.clear()
	for k in tools:
		var n := MeshInstance3D.new()
		tools[k].index()
		n.mesh = tools[k].commit()
		n.material_override = prop_mat
		n.visibility_range_end = 46.0
		n.visibility_range_end_margin = 4.0
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		into.add_child(n)
		await pace.rest()
	tools.clear()
	hide_behind(into)


## Tells the engine what can't be seen through, so that nothing behind a house is drawn.
func hide_behind(into: Node3D) -> void:
	var pts := PackedVector3Array()
	var idx := PackedInt32Array()
	for s: Dictionary in solids:
		if s.top < 3.2 or s.half.x < 0.8 or s.half.y < 0.8:
			continue
		var first := pts.size()
		var h: Vector2 = s.half - Vector2(0.25, 0.25)
		for y: float in [0.0, s.top - 0.3]:
			for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var p := Basis(Vector3.UP, s.turn) * Vector3(q.x * h.x, 0, q.y * h.y)
				pts.append(Vector3(s.at.x + p.x, y, s.at.y + p.z))
		for i in 4:
			var j := (i + 1) % 4
			for q: int in [i, j, j + 4, i, j + 4, i + 4]:
				idx.append(first + q)
		for q: int in [4, 5, 6, 4, 6, 7]:
			idx.append(first + q)
	if idx.is_empty():
		return
	var o := ArrayOccluder3D.new()
	o.set_arrays(pts, idx)
	var n := OccluderInstance3D.new()
	n.occluder = o
	into.add_child(n)


## Photographed materials laid over the painted colours. Each has its own size in metres; the sheet holds them in the enum's order.
const CODE := "
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
uniform sampler2DArray walls : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray bumps : filter_linear_mipmap, repeat_enable;
const float SIZE[28] = float[](3.2, 2.5, 1.5, 0.9, 3.0, 2.1, 3.0, 1.8, 2.2, 0.95, 1.0, 2.6, 2.8, 1.8, 2.4, 1.1, 2.4, 3.4, 0.8, 1.5, 1.0, 3.6, 1.0, 1.0, 1.0, 1.7, 2.1, 1.6);
const float DEEP[28] = float[](0.8, 1.0, 1.0, 0.5, 0.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.2, 0.8, 1.0, 0.8, 0.7, 1.0, 0.8, 1.0, 1.1, 1.0, 1.0, 0.0, 0.0, 0.0, 1.0, 1.0, 0.25);
varying flat int kind;
varying vec3 w;
%s
float h2(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
void vertex() { kind = int(floor(COLOR.a * 32.0)); w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 c = COLOR.rgb;
	float far = length(VERTEX);
	bool floor_ = kind == 5 || kind == 14 || kind == 17 || kind == 25 || kind == 26;
	vec2 p = floor_ ? w.xz : vec2(UV.x, -UV.y);
	int layer = kind == 20 ? 10 : (kind == 21 ? 4 : (kind == 14 ? 12 : (kind == 25 ? 14 : (kind == 26 ? 5 : (kind == 27 ? 6 : kind)))));
	float big = texture(walls, vec3(vec2(w.x + w.z, w.y * 0.7 + w.z * 0.3) * 0.045, 0.0)).g * 2.0;
	ROUGHNESS = 0.92; SPECULAR = 0.2; METALLIC = 0.0;
	vec3 n = vec3(0.5, 0.5, 1.0);
	if ((kind < 22 || kind > 24) && kind != 4 && kind != 10 && kind != 13) {
		vec4 t = texture(walls, vec3(p / SIZE[kind], float(layer)));
		vec3 d = t.rgb * 2.0;
		if (kind == 20) d = mix(vec3(0.62), vec3(1.12), smoothstep(0.35, 0.62, t.g));
		c *= d;
		ROUGHNESS = clamp(t.a, 0.25, 1.0);
		if (far < 34.0) n.xy = texture(bumps, vec3(p / SIZE[kind], float(layer))).ag;
		if (kind == 25 || kind == 26) {      // paving, worn down into the earth here and there, and lost in dust at its edges
			vec4 e = texture(walls, vec3(w.xz / 3.4, 17.0));
			vec3 dust = mix(COLOR.rgb, vec3(0.70, 0.59, 0.46), 0.5) * e.rgb * 2.0;
			float lie = texture(walls, vec3(w.xz * 0.11 + 0.3, 6.0)).g + texture(walls, vec3(w.zx * 0.037, 0.0)).g - 1.0;
			float edge = UV.y - abs(UV.x);
			float worn = smoothstep(0.02, 0.22, lie * 2.2 + 0.0 + (0.5 - t.g) * 0.55 + 0.75 * smoothstep(2.4, 0.2, edge));
			c = mix(c, dust, worn);
			n.xy = mix(n.xy, vec2(0.5), worn * 0.85);
			ROUGHNESS = mix(ROUGHNESS, 0.96, worn);
		} else if (kind == 27) {
			c *= 0.84 + 0.30 * big; ROUGHNESS = 0.66;
		} else if (kind != 3 && kind != 15) {
			c *= 0.84 + 0.18 * big;
			if (!floor_) {
				if (kind == 0 || kind == 21 || kind == 6) {      // rain runs down plaster, and it comes away from the brick low down
					float run = texture(walls, vec3((w.x + w.z) * 0.42, w.y * 0.035, 0.0)).g;
					c *= mix(vec3(0.80, 0.77, 0.73), vec3(1.0), smoothstep(0.36, 0.52, run));
					if (kind == 21 && far < 60.0) {
						float gone = texture(walls, vec3(vec2(w.x + w.z, w.y) * 0.23, 4.0)).g + texture(walls, vec3(vec2(w.x + w.z, w.y) * 0.9, 0.0)).g * 0.35;
						float bare = smoothstep(0.02, 0.05, 0.585 - gone + 0.10 * smoothstep(1.8, 0.0, w.y));
						vec3 brick = texture(walls, vec3(p / 0.95, 9.0)).rgb * 2.0 * vec3(0.60, 0.42, 0.33);
						c = mix(c, brick, bare * 0.9);
						if (far < 34.0) n.xy = mix(n.xy, texture(bumps, vec3(p / 0.95, 9.0)).ag, bare);
					}
				}
				float low = w.y + (big - 1.0) * 0.9;
				c *= mix(vec3(0.60, 0.53, 0.46), vec3(1.0), smoothstep(-0.1, 1.3, low));
			}
		}
	} else if (kind == 4) {
		vec2 a = texture(bumps, vec3(w.xz * 0.35 + TIME * 0.03, 6.0)).ag + texture(bumps, vec3(w.zx * 0.22 - TIME * 0.022, 6.0)).ag - 1.0;
		n.xy = 0.5 + a * 0.35; c *= 0.62; ROUGHNESS = 0.07; SPECULAR = 0.7;
	} else if (kind == 10 || kind == 13) {     // painted figures in niches, carved in the round
		vec2 q = UV / vec2(2.6, 1.3); q.y = -q.y;
		vec4 t = texture(walls, vec3(q, 13.0));
		if (far < 50.0) n.xy = texture(bumps, vec3(q, 13.0)).ag;
		vec2 id = floor(UV / vec2(0.65, 1.3)); float r = h2(id + 3.0);
		vec3 paint = r < 0.2 ? vec3(0.26, 0.50, 0.50) : (r < 0.4 ? vec3(0.70, 0.27, 0.20) : (r < 0.6 ? vec3(0.86, 0.64, 0.26) : (r < 0.8 ? vec3(0.86, 0.78, 0.66) : vec3(0.32, 0.40, 0.62))));
		float man = smoothstep(0.42, 0.62, t.g) * step(abs(fract(UV.x / 0.65) - 0.5), 0.385);
		if (kind == 10) c = mix(c, mix(paint, c, c.r - c.b > 0.42 ? 0.9 : 0.45), man);
		c *= 0.42 + 0.92 * t.g;
		c *= 0.82 + 0.2 * big;
	} else if (kind == 22) { METALLIC = 0.75; ROUGHNESS = 0.32; SPECULAR = 0.5; c *= 0.9 + 0.2 * big; }
	else if (kind == 23) { EMISSION = lit(c) * 1.6; }
	ALBEDO = lit(clamp(c, 0.0, 1.0) * 0.77);
	if (!FRONT_FACING) NORMAL = -NORMAL;
	if (far < 34.0 && n.xy != vec2(0.5)) {      // lean the light the way the photograph says
		vec3 dx = dFdx(VERTEX); vec3 dy = dFdy(VERTEX);
		vec2 ux = dFdx(p); vec2 uy = dFdy(p);
		vec3 a = cross(dy, NORMAL); vec3 b = cross(NORMAL, dx);
		vec3 T = a * ux.x + b * uy.x; vec3 B = a * ux.y + b * uy.y;
		float k = inversesqrt(max(max(dot(T, T), dot(B, B)), 1e-12));
		vec2 m = (n.xy * 2.0 - 1.0) * (kind == 4 ? 1.0 : DEEP[kind]) * clamp(1.6 - far * 0.045, 0.0, 1.0);
		NORMAL = normalize(NORMAL + (T * m.x - B * m.y) * k);
	}
}
"
