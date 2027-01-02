class_name Room
extends Town
## Rooms you can walk into: a ruler's hall of audience, and the common room of a sarai. Built from the city's own style.
## You come in at the far end (-z) and the throne, or the hearth, is at the other.

var kind_ := "court"
var tint := Color("8a1f2a")          ## the ruler's colour, for carpets and curtains
var seats: Array = []                ## places to sit: {at, face}
var stands: Array = []               ## places to stand
var H := 6.0
var pillars: Array = []
var sun: DirectionalLight3D


func _ready() -> void:
	rng.seed = seed_ + (7 if kind_ == "court" else 3)
	S = Landmarks.style(id)
	if S.is_empty():
		S = STYLES[STYLE_OF.get(land, "mughal")].duplicate()
		S.merge({kind = "mughal", rise = 1.0, cusps = 5, roof = "flat", kiosks = 0.22, balcony = 0.45, up = [3.0], palace = "hall"})
	field = Field.new()        # only for the colour of its leaves; it's never shown
	field.L = Field.LANDS[land]
	if kind_ == "court":
		_audience()
	else:
		_common_room()
	M.meshes(self)
	_daylight()


func _exit_tree() -> void:
	if is_queued_for_deletion() and is_instance_valid(field):
		field.free()


func _daylight() -> void:
	var L: Dictionary = Field.LANDS[land].duplicate()
	L.fog = 0.0006
	Look.light(self, L, seed_, Vector3(-33, 68, 0), 34.0)
	sun = Look.lamp
	var good := Look.rich()
	sun.light_energy *= 1.05 if kind_ == "court" else 1.2
	var a := Look.air
	a.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	a.ambient_light_color = Color(0.92, 0.85, 0.78) if kind_ == "court" else Color(0.82, 0.72, 0.62)
	a.ambient_light_energy = (0.74 if kind_ == "court" else 0.50) * (0.7 if good else 1.0)
	Look.apply(get_viewport())
	Look.opened()


func lamp(at: Vector3, power := 1.0, reach := 7.0, col := Color(1.0, 0.72, 0.42)) -> void:
	var l := OmniLight3D.new()
	l.position = at
	l.light_color = col
	l.light_energy = power * (1.6 if Look.rich() else 1.0)
	l.omni_range = reach
	l.omni_attenuation = 1.2
	l.light_specular = 0.4
	add_child(l)


# --- Parts -------------------------------------------------------------------

func _stone() -> int:
	match S.kind:
		"mughal", "rajput": return Masonry.MARBLE
		"maratha", "forest", "ahom", "malabar", "eastern", "newar", "ladakhi", "arakan": return Masonry.WOOD
	return Masonry.ASHLAR


func _timber() -> bool:
	return _stone() == Masonry.WOOD


## A row of arches (or posts and beams) along z at x, seen from both sides.
func _arcade(x: float, z0: float, z1: float, n: int, h: float, col: Color, code: int, thick := 0.5) -> void:
	var b := (z1 - z0) / n
	var open := b - (0.62 if kind_ != "court" else 0.34)
	var spring := h * 0.46 if S.rise > 0.0 else h - 0.9
	var rise := minf(h * 0.30, open * 0.5) * (1.15 if S.kind == "deccani" else 1.0) if S.rise > 0.0 else 0.01
	for i in n:
		var z := z0 + b * i
		M.arch(Vector3(x + thick / 2.0, 0, z + b), Vector3(0, 0, -1), Vector3(1, 0, 0), b, h, open, spring, rise, thick, col, code, Color.TRANSPARENT, S.trim if S.rise > 0.0 else Color.TRANSPARENT, S.cusps)
		M.arch(Vector3(x - thick / 2.0, 0, z), Vector3(0, 0, 1), Vector3(-1, 0, 0), b, h, open, spring, rise, 0.02, col, code, Color.TRANSPARENT, S.trim if S.rise > 0.0 else Color.TRANSPARENT, S.cusps)
	for i in n + 1:
		_pillar(Vector3(x, 0, z0 + b * i), spring + 0.12, col, code)


func _pillar(p: Vector3, h: float, col: Color, code: int) -> void:
	var r := 0.36
	var gold := Color(0.88, 0.66, 0.30)
	if _timber():
		M.box(p, Vector3(0.62, 0.34, 0.62), Color(0.60, 0.56, 0.50), Masonry.ASHLAR)
		M.lathe(p + Vector3(0, 0.34, 0), [Vector2(0.30, 0), Vector2(0.24, 0.3), Vector2(0.20, h * 0.4), Vector2(0.25, h * 0.55), Vector2(0.18, h * 0.62), Vector2(0.20, h - 1.0), Vector2(0.32, h - 0.72), Vector2(0.32, h - 0.34)], 12, col, code)
		M.box(p + Vector3(0, h - 0.12, 0), Vector3(0.7, 0.26, 1.3), col.lightened(0.05), Masonry.CARVED if S.kind != "ahom" else code)
	elif S.kind == "southern":
		M.box(p, Vector3(0.72, 0.9, 0.72), col, Masonry.FRIEZE)
		M.lathe(p + Vector3(0, 0.9, 0), [Vector2(0.30, 0), Vector2(0.30, h * 0.34)], 8, col, code)
		M.box(p + Vector3(0, 0.9 + h * 0.34, 0), Vector3(0.62, 0.62, 0.62), col, Masonry.FRIEZE)
		M.lathe(p + Vector3(0, 1.52 + h * 0.34, 0), [Vector2(0.28, 0), Vector2(0.28, h * 0.66 - 2.0), Vector2(0.44, h * 0.66 - 1.7), Vector2(0.44, h * 0.66 - 1.5)], 8, col, code)
	else:      # a bulb at the foot, a fluted shaft, a lotus on top
		M.lathe(p, [Vector2(r * 1.25, 0), Vector2(r * 1.25, 0.16), Vector2(r * 0.8, 0.22), Vector2(r * 1.12, 0.46), Vector2(r * 0.78, 0.74), Vector2(r * 0.70, h * 0.5), Vector2(r * 0.62, h - 0.52), Vector2(r * 0.9, h - 0.30), Vector2(r * 1.2, h - 0.06)], 14, col, code, 0.05)
		M.trim = 2
		M.lathe(p, [Vector2(r * 0.86, 0.72), Vector2(r * 0.86, 0.80)], 12, gold, Masonry.METAL)
		M.lathe(p, [Vector2(r * 0.72, h - 0.60), Vector2(r * 0.78, h - 0.50)], 12, gold, Masonry.METAL)
		M.trim = 0
	M.solids.append({at = Vector2(p.x, p.z), half = Vector2(0.30, 0.30), turn = 0.0, top = 0.9})
	pillars.append(Vector2(p.x, p.z))


## A curtain, gathered. o is its top left corner.
func _drape(o: Vector3, r: Vector3, n: Vector3, w: float, h: float, col: Color, tie := true) -> void:
	var k := 14
	var rows := [0.0, 0.55, 0.62, 1.0] if tie else [0.0, 1.0]
	var pinch := [1.0, 0.42, 0.40, 0.72] if tie else [1.0, 1.0]
	for j in rows.size() - 1:
		for i in k:
			var p := func(a: int, b: int) -> Vector3:
				var x := float(a) / k
				return o + r * w * x * pinch[b] - Vector3(0, h * rows[b], 0) + n * (sin(x * TAU * 3.5) * 0.07 * pinch[b])
			var slope := cos((i + 0.5) / k * TAU * 3.5) * 0.75
			M.quad(p.call(i, j + 1), p.call(i + 1, j + 1), p.call(i + 1, j), p.call(i, j), n - r * slope, col.darkened(0.12 * absf(slope)), Masonry.CLOTH)
	if tie:
		M.box(o + r * w * 0.21 - Vector3(0, h * 0.62, 0) , Vector3(0.10 + absf(r.x) * w * 0.42, h * 0.06, 0.10 + absf(r.z) * w * 0.42), Color(0.88, 0.66, 0.30), Masonry.BROCADE)


func _carpet(at: Vector3, s: Vector2, col: Color, edge: Color) -> void:
	for k: Array in [[0.0, 0.012, edge], [0.16, 0.018, col.darkened(0.35)], [0.24, 0.024, col]]:
		var h := s / 2.0 - Vector2(k[0], k[0])
		M.quad(at + Vector3(-h.x, k[1], -h.y), at + Vector3(h.x, k[1], -h.y), at + Vector3(h.x, k[1], h.y), at + Vector3(-h.x, k[1], h.y), Vector3.UP, k[2], Masonry.BROCADE)
	# a woven border and a flower in the middle
	var h2 := s / 2.0 - Vector2(0.17, 0.17)
	var gold := edge.lerp(col, 0.25)
	for q: float in [-1.0, 1.0]:
		for k: Array in [[Vector3(-h2.x, 0.029, q * h2.y), Vector3(h2.x * 2.0, 0, 0), Vector3(0, 0, -q * 0.24)], [Vector3(q * h2.x, 0.03, -h2.y), Vector3(0, 0, h2.y * 2.0), Vector3(-q * 0.24, 0, 0)]]:
			var o: Vector3 = at + k[0]
			M.quad(o, o + k[1], o + k[1] + k[2], o + k[2], Vector3.UP, gold, Masonry.CARVED, Vector2.ZERO, Vector2((k[1] as Vector3).length() / 0.24, 1.0))
	var n := maxi(1, int((s.y - 1.0) / 2.6))
	var r := minf(s.x * 0.26, 0.75)
	for i in n:
		var c := at + Vector3(0, 0.030, -s.y / 2.0 + s.y * (i + 0.5) / n)
		for k: Array in [[1.0, edge.darkened(0.1)], [0.82, col.darkened(0.45)], [0.5, edge]]:
			for j in 8:
				var a0 := TAU * j / 8.0
				var a1 := TAU * (j + 1) / 8.0
				var f := func(a: float, m: float) -> Vector3: return c + Vector3(sin(a) * r, 0.001 * (3.0 - k[0] * 2.0), cos(a) * r * 1.35) * Vector3(m, 1, m)
				M.quad(c, f.call(a0, k[0] * 0.8), f.call((a0 + a1) / 2.0, k[0]), f.call(a1, k[0] * 0.8), Vector3.UP, k[1], Masonry.BROCADE)


## A long round cushion, lying across x.
func _bolster(at: Vector3, l: float, r: float, col: Color, along_x := true) -> void:
	var ax := Vector3(1, 0, 0) if along_x else Vector3(0, 0, 1)
	var f := Vector3(0, 0, 1) if along_x else Vector3(1, 0, 0)
	var ring := [[-0.5, 0.0], [-0.49, 0.8], [-0.44, 1.0], [0.44, 1.0], [0.49, 0.8], [0.5, 0.0]]
	for i in ring.size() - 1:
		for j in 12:
			var d0 := f * cos(TAU * j / 12.0) + Vector3.UP * sin(TAU * j / 12.0)
			var d1 := f * cos(TAU * (j + 1) / 12.0) + Vector3.UP * sin(TAU * (j + 1) / 12.0)
			var a: Array = ring[i]
			var b: Array = ring[i + 1]
			var c := at + Vector3.UP * r
			var lean: Vector3 = ax * (b[1] - a[1]) * -1.5
			M.quad(c + ax * l * a[0] + d0 * r * a[1], c + ax * l * b[0] + d0 * r * b[1], c + ax * l * b[0] + d1 * r * b[1], c + ax * l * a[0] + d1 * r * a[1], d0 + d1 + lean, col if i == 2 else Color(0.88, 0.66, 0.30), Masonry.BROCADE, Vector2.ZERO, Vector2.ONE, [], [d0 + lean * 0.3, d0 + lean * 0.3, d1 + lean * 0.3, d1 + lean * 0.3])


## A tall brass stand with flames on it.
func _stand(at: Vector3, h := 1.7) -> void:
	var brass := Color(0.86, 0.62, 0.28)
	M.lathe(at, [Vector2(0.24, 0), Vector2(0.20, 0.06), Vector2(0.05, 0.14), Vector2(0.09, 0.30), Vector2(0.035, 0.42), Vector2(0.035, h * 0.6), Vector2(0.08, h * 0.65), Vector2(0.03, h * 0.70), Vector2(0.03, h - 0.08), Vector2(0.26, h), Vector2(0.27, h + 0.03), Vector2(0.0, h + 0.01)], 12, brass, Masonry.METAL)
	for i in 5:
		var a := TAU * i / 5.0
		var p := at + Vector3(cos(a) * 0.19, h + 0.03, sin(a) * 0.19)
		M.lathe(p, [Vector2(0.018, 0), Vector2(0.026, 0.035), Vector2(0.0, 0.11)], 6, Color(1.0, 0.82, 0.42), Masonry.GLOW)


func _hanging(at: Vector3, drop: float) -> void:
	M.box(at - Vector3(0, drop, 0), Vector3(0.02, drop, 0.02), Color(0.5, 0.38, 0.2), Masonry.METAL)
	var c := at - Vector3(0, drop, 0)
	M.lathe(c - Vector3(0, 0.55, 0), [Vector2(0.03, 0), Vector2(0.17, 0.10), Vector2(0.20, 0.30), Vector2(0.13, 0.46), Vector2(0.03, 0.56)], 10, Color(0.95, 0.58, 0.24), Masonry.GLOW)
	for y: float in [0.09, 0.44]:
		M.lathe(c - Vector3(0, 0.55 - y, 0), [Vector2(0.19, 0), Vector2(0.21, 0.02), Vector2(0.19, 0.05)], 10, Color(0.86, 0.62, 0.28), Masonry.METAL)


## A ceiling of beams, coffers and paint.
func _ceiling(h: Vector2, y: float, col: Color, code: int, every: float) -> void:
	var c := Color(0.62, 0.34, 0.26) if not _timber() else col.darkened(0.25)
	if S.kind in ["mughal", "rajput"] and kind_ == "court":
		c = Color(0.74, 0.66, 0.54)
	M.quad(Vector3(-h.x, y, -h.y), Vector3(h.x, y, -h.y), Vector3(h.x, y, h.y), Vector3(-h.x, y, h.y), Vector3.DOWN, c, Masonry.CARVED if kind_ == "court" else Masonry.WOOD)
	M.trim = 2
	var n := maxi(2, roundi(h.y * 2.0 / every))
	for i in n + 1:
		M.box(Vector3(0, y - 0.26, -h.y + h.y * 2.0 * i / n), Vector3(h.x * 2.0, 0.27, 0.24), col, code)
	for x: float in ([-h.x * 0.75, -h.x * 0.25, h.x * 0.25, h.x * 0.75] if kind_ == "court" else []):
		M.box(Vector3(x, y - 0.18, 0), Vector3(0.18, 0.18, h.y * 2.0), col, code)
	M.trim = 0


## The yard outside the arches: a wall, trees, a strip of water. Seen, not walked in.
func _yard(x0: float, side: float, l: float) -> void:
	var w := 9.0
	var y := -0.45
	var g := Color(0.42, 0.50, 0.26)
	var mid := side * (x0 + w / 2.0)
	M.quad(Vector3(mid - w / 2.0, y, -l), Vector3(mid + w / 2.0, y, -l), Vector3(mid + w / 2.0, y, l), Vector3(mid - w / 2.0, y, l), Vector3.UP, S.pave, Masonry.PAVING)
	if kind_ == "court":
		for q: float in [-1.0, 1.0]:
			M.box(Vector3(mid + side * 0.6, y, q * l * 0.52), Vector3(4.4, 0.16, l * 0.84), g, Masonry.THATCH, g)
			M.box(Vector3(mid + side * 0.6, y, q * l * 0.52), Vector3(4.6, 0.14, l * 0.84 + 0.2), S.trim, Masonry.ASHLAR)
		M.box(Vector3(side * (x0 + 1.4), y, 0), Vector3(0.9, 0.12, l * 2.0), S.trim, Masonry.ASHLAR)
		M.quad(Vector3(side * (x0 + 1.4) - 0.3, y + 0.13, -l), Vector3(side * (x0 + 1.4) + 0.3, y + 0.13, -l), Vector3(side * (x0 + 1.4) + 0.3, y + 0.13, l), Vector3(side * (x0 + 1.4) - 0.3, y + 0.13, l), Vector3.UP, Color(0.28, 0.48, 0.52), Masonry.WATER)
	var wx := side * (x0 + w)
	var c: Color = S.wall if kind_ == "court" else S.house[0]
	var h := 4.6
	M.box(Vector3(wx + side * 0.3, y, 0), Vector3(0.6, h, l * 2.0 + 1.0), c, S.wall_code if kind_ == "court" else Masonry.PLASTER)
	var n := roundi(l * 2.0 / 3.4)
	for i in n:
		var z := -l + l * 2.0 * i / n
		var b := l * 2.0 / n
		M.niche(Vector3(wx, y + 0.2, z + (b if side < 0.0 else 0.0)), Vector3(0, 0, -1.0 if side < 0.0 else 1.0), Vector3(-side, 0, 0), b, 3.7, b * 0.6, 1.7, 1.0 * S.rise + 0.02, c, S.wall_code if kind_ == "court" else Masonry.PLASTER, c.darkened(0.3), S.trim, S.cusps, Masonry.PLASTER, 0.2)
	M.merlons(Vector3(wx + side * 0.3, y + h, -l), Vector3(wx + side * 0.3, y + h, l), c, Masonry.PLASTER, 0.7)
	for q: float in [-1.0, 1.0]:       # the ends of the yard
		M.box(Vector3(mid, y, q * (l + 0.3)), Vector3(w + 1.0, h, 0.6), c, S.wall_code if kind_ == "court" else Masonry.PLASTER)
	if S.kiosks > 0.0:
		for q: float in [-0.55, 0.0, 0.55]:
			M.chhatri(Vector3(wx + side * 0.5, y + h, q * l), 0.95, 1.6, S.trim, S.dome)
	var t: Array = []
	for q: float in [-0.7, 0.05, 0.72]:
		t.append(Vector3(mid + side * 1.4, y, q * l))
	_trees(t, "palm" if S.kind in ["southern", "malabar", "firangi", "eastern", "ahom", "arakan"] else "neem", 0.9)


func _walls_round(h: Vector2, y: float, c: Color, code: int) -> void:
	for q: float in [-1.0, 1.0]:
		M.solid(Vector3(0, 0, q * (h.y + 0.5)), Vector3(h.x * 2.0 + 2.0, y, 1.0))
		M.solid(Vector3(q * (h.x + 0.35), 0, 0), Vector3(0.7, 0.8, h.y * 2.0))
	var o := Vector3(h.x, 0, h.y)
	M.quad(o, o - Vector3(h.x * 2.0, 0, 0), o + Vector3(-h.x * 2.0, y, 0), o + Vector3(0, y, 0), Vector3(0, 0, -1), c, code)


# --- The hall of audience ----------------------------------------------------

func _audience() -> void:
	half = Vector2(8.2, 13.0)
	H = 5.2 if _timber() else 6.3
	start = Vector3(0, 0, -half.y + 1.6)
	var stone: Color = {southern = Color(0.70, 0.64, 0.55), mughal = Color(0.80, 0.77, 0.72)}.get(S.kind, S.trim if not _timber() else S.wood.lightened(0.08))
	var code := _stone()
	var wall: Color = {mughal = Color(0.80, 0.77, 0.71), rajput = Color(0.90, 0.82, 0.70)}.get(S.kind, S.house[0])
	var skin := Masonry.MARBLE if S.kind in ["mughal", "rajput"] else Masonry.PLASTER
	var gold := Color(0.88, 0.66, 0.30)
	var u := Vector3.UP
	var L := half.y
	var W := half.x
	_floor(Vector3(0, 0, 0), Vector2(W + 0.6, L), Masonry.FLOOR if not _timber() else Masonry.WOOD, Color(0.86, 0.80, 0.72) if not _timber() else S.wood.lightened(0.10))
	M.box(Vector3(0, -0.45, 0), Vector3(W * 2.0 + 1.3, 0.44, L * 2.0), stone, Masonry.ASHLAR)
	for q: float in [-1.0, 1.0]:
		_arcade(q * 3.7, -L, L - 3.2, 5, H, stone, code)
		_arcade(q * W, -L, L - 3.2, 5, H, stone, code)
		# a pierced rail between the outer pillars, and a wall beside the throne
		M.box(Vector3(q * W, 0, -1.6), Vector3(0.12, 0.72, L * 2.0 - 3.4), stone, Masonry.JALI if not _timber() else Masonry.WOOD)
		M.box(Vector3(q * W, 0.72, -1.6), Vector3(0.24, 0.09, L * 2.0 - 3.4), stone, code)
		M.box(Vector3(q * W, 0, L - 1.6), Vector3(0.5, H, 3.2), wall, skin)
		M.niche(Vector3(q * (W - 0.25), 0.5, L - 1.6 + 1.2 * -q), Vector3(0, 0, q), Vector3(-q, 0, 0), 2.4, 4.2, 1.5, 2.0, 0.9 * S.rise + 0.02, wall, skin, stone, S.trim, S.cusps, Masonry.JALI)
		_yard(W + 0.6, q, L)
		for i in 5:
			if i % 2 == 0 or S.kind in ["mughal", "rajput", "deccani"]:
				var b := (L * 2.0 - 3.2) / 5.0
				_drape(Vector3(q * (W - 0.44), H * 0.80, -L + b * i + 0.34), Vector3(0, 0, 1), Vector3(-q, 0, 0), 0.95, H * 0.74, tint)
	_ceiling(half + Vector2(0.4, 0), H, stone, code, 3.27)
	_walls_round(half, H, wall, skin)
	# The end you came in by
	M.arch(Vector3(-W, 0, -L), Vector3(1, 0, 0), Vector3(0, 0, 1), W * 2.0, H, 3.0, 2.5, 1.3 * S.rise + 0.02, 0.5, wall, skin, Color(0.20, 0.14, 0.11), stone, S.cusps, Masonry.DOOR)
	for q: float in [-1.0, 1.0]:
		M.niche(Vector3(q * 5.6 - 1.3, 0.4, -L + 0.01), Vector3(1, 0, 0), Vector3(0, 0, 1), 2.6, 4.2, 1.7, 2.1, 0.9 * S.rise + 0.02, wall, skin, wall.darkened(0.25), stone, S.cusps, Masonry.CARVED)
		_drape(Vector3(q * 1.6 - (0.0 if q > 0.0 else 0.0), 3.9, -L + 0.25), Vector3(q, 0, 0), Vector3(0, 0, 1), 0.9, 3.7, tint)
	# The wall behind the throne
	var back := L - 0.02
	M.niche(Vector3(2.5, 0.6, back), Vector3(-1, 0, 0), Vector3(0, 0, -1), 5.0, H - 0.9, 3.4, 2.6, 1.5 * S.rise + 0.02, stone, code, Color(0.80, 0.72, 0.60) if not _timber() else tint.darkened(0.2), gold, S.cusps, Masonry.CARVED if not _timber() else Masonry.BROCADE, 0.22)
	for q: float in [-1.0, 1.0]:
		M.niche(Vector3(q * 5.4 + 1.2, 0.6, back), Vector3(-1, 0, 0), Vector3(0, 0, -1), 2.4, 4.2, 1.5, 2.1, 0.9 * S.rise + 0.02, wall, skin, stone, stone, S.cusps, Masonry.JALI)
	M.strip(Vector3(W, 0, back), Vector3(-1, 0, 0), Vector3(0, 0, -1), W * 2.0, H - 0.62, 0.42, 0.10, stone)
	_throne_seat(gold, stone, code)
	# The carpet up the middle, and a rail that says how close you may stand
	_carpet(Vector3(0, 0, -2.4), Vector2(2.7, L * 2.0 - 7.4), tint, gold)
	for q: float in [-1.0, 1.0]:
		_carpet(Vector3(q * 5.9, 0, -1.6), Vector2(2.9, 15.0), Color(0.22, 0.30, 0.42) if S.kind != "ahom" else Color(0.6, 0.44, 0.2), Color(0.70, 0.52, 0.30))
		for i in 5:
			var p := Vector3(q * (1.75 + i * 0.44), 0, 5.3)
			M.lathe(p, [Vector2(0.05, 0), Vector2(0.03, 0.08), Vector2(0.03, 0.62), Vector2(0.055, 0.68), Vector2(0.0, 0.78)], 8, gold, Masonry.METAL)
		M.box(Vector3(q * 2.63, 0.50, 5.3), Vector3(1.8, 0.035, 0.035), gold, Masonry.METAL)
		M.solids.append({at = Vector2(q * 2.63, 5.3), half = Vector2(0.95, 0.08), turn = 0.0, top = 0.7})
		_stand(Vector3(q * 2.5, 0, 7.4))
		_stand(Vector3(q * 3.0, 0, -5.4), 1.5)
		lamp(Vector3(q * 2.6, 2.4, 6.9), 1.1, 7.0)
		M.fine = true
		M.prop("brass_vase_04", Vector3(q * 7.4, 0, L - 0.8), 0.4, 1.6)
		M.prop("potted_plant_01" if q > 0.0 else "potted_plant_04", Vector3(q * 7.2, 0, -L + 1.0), q, 1.2)
		M.fine = false
		for i in 5:
			stands.append({at = Vector3(q * (2.45 + (i % 2) * 0.35), 0, 3.7 - i * 1.55), face = -q * PI / 2.0 + q * 0.25})
			stands.append({at = Vector3(q * (6.0 + (i % 2) * 0.5), 0, 4.2 - i * 2.3), face = -q * PI / 2.0 + q * 0.3})
	for z: float in [-7.0, 0.0]:
		_hanging(Vector3(0, H - 0.27, z), 1.3)
	lamp(Vector3(0, 3.6, -3.5), 0.8, 10.0)
	spots.exit = {at = Vector3(0, 0, -L + 0.4), face = 0.0}


## A low broad throne under a canopy: a ruler sits on it with his legs folded, among cushions.
func _throne_seat(gold: Color, stone: Color, code: int) -> void:
	var c := Vector3(0, 0, half.y - 3.4)
	var u := Vector3.UP
	for i in 3:
		M.box(c + Vector3(0, i * 0.17, 0.25 - i * 0.05), Vector3(5.6 - i * 0.85, 0.17, 4.4 - i * 0.75), stone, Masonry.CARVED if i == 1 and not _timber() else code, stone)
	_carpet(c + Vector3(0, 0.51, 0.1), Vector2(3.6, 2.6), tint, gold)
	M.solids.append({at = Vector2(c.x, c.z + 0.2), half = Vector2(2.7, 2.1), turn = 0.0, top = 0.5})
	var t := c + Vector3(0, 0.51, 0.35)
	for x: float in [-0.95, 0.95]:
		for z: float in [-0.62, 0.62]:
			M.lathe(t + Vector3(x, 0, z), [Vector2(0.11, 0), Vector2(0.13, 0.08), Vector2(0.06, 0.18), Vector2(0.12, 0.34), Vector2(0.10, 0.42)], 8, gold, Masonry.METAL)
	M.box(t + u * 0.40, Vector3(2.1, 0.14, 1.45), gold, Masonry.CARVED)
	M.box(t + u * 0.54, Vector3(1.96, 0.11, 1.30), tint, Masonry.BROCADE)
	_bolster(t + Vector3(0, 0.65, 0.50), 1.5, 0.19, tint.lightened(0.10))
	for q: float in [-1.0, 1.0]:
		_bolster(t + Vector3(q * 0.82, 0.65, -0.02), 0.7, 0.13, tint, false)
	# its back, a flame of gold
	for i in 9:
		var x0 := -0.98 + i * 0.2178
		var x1 := x0 + 0.2178
		var y := func(x: float) -> float: return 0.62 + 0.78 * pow(maxf(0.0, cos(x * 1.42)), 0.8)
		M.quad(t + Vector3(x0, 0.54, 0.70), t + Vector3(x1, 0.54, 0.70), t + Vector3(x1, 0.54 + y.call(x1), 0.74), t + Vector3(x0, 0.54 + y.call(x0), 0.74), Vector3(0, 0, -1), gold if i % 2 else gold.lightened(0.10), Masonry.CARVED)
	seats.append({at = t + Vector3(0, 0.65, 0.05), face = PI, throne = true})
	# the canopy
	if S.kind in ["ahom", "forest", "malabar", "firangi", "newar", "ladakhi", "arakan"]:
		if S.kind != "firangi":        # a round state umbrella
			M.box(t + Vector3(0, 0, 0.82), Vector3(0.05, 3.2, 0.05), gold, Masonry.METAL)
			M.lathe(t + Vector3(0, 2.75, 0.55), [Vector2(1.25, 0.0), Vector2(1.28, 0.12), Vector2(0.9, 0.45), Vector2(0.4, 0.66), Vector2(0.0, 0.78)], 16, tint, Masonry.BROCADE, 0.12)
			for i in 16:
				var a := TAU * i / 16.0
				M.box(t + Vector3(cos(a) * 1.25, 2.58, 0.55 + sin(a) * 1.25), Vector3(0.07, 0.18, 0.07), gold, Masonry.CLOTH)
		return
	for x: float in [-1.35, 1.35]:
		for z: float in [-0.95, 0.95]:
			M.lathe(t + Vector3(x, 0, z), [Vector2(0.09, 0), Vector2(0.05, 0.10), Vector2(0.075, 0.3), Vector2(0.04, 0.45), Vector2(0.04, 2.3), Vector2(0.09, 2.5)], 8, gold, Masonry.METAL)
	var p := t + u * 2.5
	M.box(p, Vector3(2.95, 0.16, 2.15), gold, Masonry.CARVED)
	for k: Array in [[Vector3(-1.5, 0, -1.1), Vector3(1, 0, 0), 3.0, Vector3(0, 0, -1)], [Vector3(-1.5, 0, 1.1), Vector3(0, 0, -1), 2.2, Vector3(-1, 0, 0)], [Vector3(1.5, 0, -1.1), Vector3(0, 0, 1), 2.2, Vector3(1, 0, 0)]]:
		var n := int(k[2] / 0.3)
		for i in n:         # a scalloped fringe
			var a: Vector3 = p + k[0] + k[1] * (k[2] * i / n)
			var b: Vector3 = p + k[0] + k[1] * (k[2] * (i + 1) / n)
			var m := (a + b) / 2.0 - u * 0.34
			M.quad(a - u * 0.2, b - u * 0.2, b, a, k[3], tint if i % 2 else gold, Masonry.CLOTH)
			M.quad(a - u * 0.2, m, m, b - u * 0.2, k[3], tint if i % 2 else gold, Masonry.CLOTH)
	if S.kind == "deccani":
		M.dome(p + u * 0.16, 0.85, gold, 14, 1.0)
	elif S.kind == "southern":
		for i in 3:
			M.box(p + u * (0.16 + i * 0.28), Vector3(2.3 - i * 0.6, 0.28, 1.6 - i * 0.42), gold, Masonry.CARVED)
	else:
		M.bangla(p + u * 0.16, Vector2(2.7, 1.9), 0.75, gold, Masonry.METAL)
	for x: float in [-1.35, 1.35]:
		M.lathe(p + Vector3(x, 0.16, -0.95), [Vector2(0.05, 0), Vector2(0.10, 0.10), Vector2(0.03, 0.20), Vector2(0.0, 0.36)], 8, gold, Masonry.METAL)


# --- The common room of a sarai ------------------------------------------------

func _common_room() -> void:
	half = Vector2(6.6, 8.6)
	H = 4.3
	start = Vector3(0, 0, -half.y + 1.5)
	var u := Vector3.UP
	var L := half.y
	var W := half.x
	var wall: Color = S.house[0]
	var skin := _skin()
	var wood: Color = S.wood
	_floor(Vector3.ZERO, half + Vector2(0.4, 0), Masonry.PAVING if not _timber() else Masonry.EARTH, S.pave)
	M.box(Vector3(0, -0.45, 0), Vector3(W * 2.0 + 1.0, 0.44, L * 2.0), S.trim, Masonry.ASHLAR)
	_arcade(W, -L, L, 4, H, wall if not _timber() else wood, skin if not _timber() else Masonry.WOOD, 0.45)
	M.box(Vector3(W, 0, 0), Vector3(0.3, 0.5, L * 2.0), wall, skin)
	M.box(Vector3(W, 0.5, 0), Vector3(0.42, 0.08, L * 2.0), wood, Masonry.WOOD)
	_yard(W + 0.5, 1.0, L)
	# The blind side: a wall of alcoves where people sleep
	var o := Vector3(-W, 0, L)
	for i in 4:
		var b := L * 2.0 / 4.0
		var a := o - Vector3(0, 0, b * i)
		M.arch(a, Vector3(0, 0, -1), Vector3(1, 0, 0), b, H, 2.8, 1.7, 1.0 * S.rise + 0.4, 1.7, wall, skin, wall.darkened(0.45), S.trim, 0)
		M.box(a + Vector3(-0.85, 0, -b / 2.0), Vector3(1.7, 0.5, 2.8), wall.darkened(0.1), skin)
		M.quad(a + Vector3(-1.65, 0.52, -b / 2.0 - 1.35), a + Vector3(-0.05, 0.52, -b / 2.0 - 1.35), a + Vector3(-0.05, 0.52, -b / 2.0 + 1.35), a + Vector3(-1.65, 0.52, -b / 2.0 + 1.35), u, Color(pick(CLOTHS)).darkened(0.2), Masonry.BROCADE)
		_bolster(a + Vector3(-0.85, 0.52, -b / 2.0 + 1.1), 1.1, 0.13, Color(pick(CLOTHS)))
		if i in [1, 2]:
			seats.append({at = a + Vector3(-0.55, 0.53, -b / 2.0 - 0.1), face = PI / 2.0})
	_ceiling(half + Vector2(0.3, 0), H, wood, Masonry.WOOD, 1.15)
	M.box(Vector3(0, H - 0.62, 0), Vector3(0.34, 0.36, L * 2.0), wood.darkened(0.1), Masonry.WOOD)
	for z: float in [-3.6, 2.6]:
		_pillar(Vector3(0, 0, z), H - 0.5, wood.lightened(0.05), Masonry.WOOD)
	_walls_round(half, H, wall, skin)
	for q: float in [-1.0]:
		M.solid(Vector3(-W - 0.5, 0, 0), Vector3(1.0, 3.0, L * 2.0))
	M.arch(Vector3(-W, 0, -L), Vector3(1, 0, 0), Vector3(0, 0, 1), W * 2.0, H, 1.9, 2.1, 0.8 * S.rise + 0.02, 0.4, wall, skin, Color(0.40, 0.28, 0.18), S.trim, 0, Masonry.DOOR)
	# The kitchen end: a hearth, pots, jars and shelves
	var back := L - 0.02
	M.box(Vector3(-2.6, 0, back - 0.55), Vector3(3.4, 0.62, 1.1), wall.darkened(0.12), Masonry.MUD)
	for x: float in [-3.5, -2.6, -1.7]:
		M.lathe(Vector3(x, 0.62, back - 0.55), [Vector2(0.30, 0), Vector2(0.33, 0.12), Vector2(0.20, 0.12)], 12, wall.darkened(0.3), Masonry.MUD)
		M.lathe(Vector3(x, 0.63, back - 0.55), [Vector2(0.19, 0.02), Vector2(0.0, 0.05)], 8, Color(1.0, 0.42, 0.10), Masonry.GLOW)
	M.solid(Vector3(-2.6, 0, back - 0.55), Vector3(3.6, 0.7, 1.3))
	M.arch(Vector3(-0.7, 1.5, back - 0.02), Vector3(-1, 0, 0), Vector3(0, 0, -1), 3.8, H - 1.5, 3.0, 0.4, 0.8, 0.02, wall.darkened(0.35), skin, Color(0.13, 0.09, 0.07), S.trim, 0)
	M.fine = true
	M.prop("brass_pot_01", Vector3(-3.5, 0.74, back - 0.55), 0.3, 1.6)
	M.prop("brass_pan_01", Vector3(-1.7, 0.74, back - 0.55), 1.3, 1.4)
	M.prop("metal_jug", Vector3(-1.0, 0.62, back - 0.6), 1.0, 1.2)
	for i in 4:
		_pot(Vector3(0.1 + i * 0.62, 0, back - 0.45), 1.25 - (i % 2) * 0.25)
	for i in 3:
		_sack(Vector3(5.7, 0, back - 0.6 - i * 0.62), 1.0 - i * 0.08)
	M.prop("wine_barrel_01", Vector3(4.7, 0, back - 0.6), 0.0, 0.9)
	M.prop("wine_barrel_01", Vector3(3.95, 0, back - 0.55), 1.0, 0.9)
	M.prop("wicker_basket_02", Vector3(4.4, 0.85, back - 0.6), 0.0, 1.5)
	for k in 2:
		var y := 1.55 + k * 0.62
		M.box(Vector3(3.2, y, back - 0.2), Vector3(4.6, 0.05, 0.36), wood, Masonry.WOOD)
		for i in 9:
			M.prop(pick(["brass_vase_01", "jug_01", "ceramic_pot", "metal_jug", "wooden_bowl_01", "brass_goblets", "antique_ceramic_vase_01"]), Vector3(1.2 + i * 0.5, y + 0.05, back - 0.22), rng.randf() * TAU, 0.8)
	M.fine = false
	# String beds round low tables, carpets, water pipes
	for g: Array in [[Vector3(3.4, 0, -4.4), 0], [Vector3(-3.3, 0, -1.4), 1], [Vector3(3.3, 0, 1.6), 2]]:
		var c: Vector3 = g[0]
		_carpet(c, Vector2(3.9, 3.7), Color(pick(["8a1f2a", "2a4a6a", "6a2a4a", "2f5a4a"])), Color(0.74, 0.56, 0.32))
		M.fine = true
		M.prop("round_wooden_table_01" if g[1] != 1 else "chinese_tea_table", c, 0.4, 0.62 if g[1] != 1 else 0.8)
		M.fine = false
		M.solids.append({at = Vector2(c.x, c.z), half = Vector2(0.45, 0.45), turn = 0.0, top = 0.5})
		_hookah(c + Vector3(0.95, 0, -0.75))
		for i in 4:
			var a: float = TAU * (i + 0.5) / 4.0 + g[1]
			var p := c + Vector3(sin(a), 0, cos(a)) * 1.35
			seats.append({at = p, face = a + PI})
			if i % 2 == 0:
				_bolster(p + Vector3(sin(a), 0, cos(a)) * 0.42, 0.9, 0.12, Color(pick(CLOTHS)), absf(sin(a)) < 0.6)
	for p: Vector3 in [Vector3(5.2, 0, -7.2), Vector3(-5.2, 0, 5.6)]:
		_bed(p, 0.0 if p.x > 0.0 else PI / 2.0)
	_carpet(Vector3(-1.9, 0, 4.2), Vector2(3.4, 2.4), Color("7a3b5e"), Color(0.80, 0.62, 0.34))       # where the music is
	spots.music = {at = Vector3(-1.9, 0.03, 4.4), face = PI}
	for z: float in [-5.8, -0.4, 5.0]:
		_hanging(Vector3(1.6 if z < 0.0 else -0.9, H - 0.3, z), 0.75)
	lamp(Vector3(1.6, 2.6, -4.6), 0.95, 6.5)
	lamp(Vector3(-1.4, 2.6, 2.6), 1.0, 6.5)
	lamp(Vector3(-2.6, 1.1, back - 1.3), 1.3, 4.5, Color(1.0, 0.50, 0.20))
	spots.keeper = {at = Vector3(2.4, 0, back - 1.5), face = PI}
	spots.exit = {at = Vector3(0, 0, -L + 0.4), face = 0.0}
	for s: Array in [[Vector3(1.0, 0, -1.2), 2.4], [Vector3(-1.2, 0, -5.2), 0.6], [Vector3(4.9, 0, 4.8), -2.2], [Vector3(1.1, 0, 5.0), -2.6], [Vector3(-4.6, 0, -6.4), 0.8]]:
		stands.append({at = s[0], face = s[1]})


func _hookah(p: Vector3) -> void:
	M.lathe(p, [Vector2(0.10, 0), Vector2(0.15, 0.08), Vector2(0.13, 0.20), Vector2(0.04, 0.30), Vector2(0.025, 0.36), Vector2(0.045, 0.44), Vector2(0.02, 0.52), Vector2(0.02, 0.72), Vector2(0.08, 0.76), Vector2(0.09, 0.82), Vector2(0.0, 0.82)], 10, Color(0.30, 0.44, 0.62) if rng.randf() < 0.5 else Color(0.86, 0.62, 0.28), Masonry.METAL)
	M.lathe(p, [Vector2(0.05, 0.825), Vector2(0.0, 0.85)], 6, Color(1.0, 0.45, 0.12), Masonry.GLOW)


func _bed(p: Vector3, angle: float) -> void:
	M.place(p, angle)
	for x: float in [-0.45, 0.45]:
		for z: float in [-0.92, 0.92]:
			M.lathe(Vector3(x, 0, z), [Vector2(0.05, 0), Vector2(0.035, 0.12), Vector2(0.06, 0.24), Vector2(0.05, 0.48)], 8, S.wood, Masonry.WOOD)
		M.box(Vector3(x, 0.36, 0), Vector3(0.07, 0.08, 1.8), S.wood, Masonry.WOOD)
	for z: float in [-0.92, 0.92]:
		M.box(Vector3(0, 0.36, z), Vector3(0.9, 0.08, 0.07), S.wood, Masonry.WOOD)
	M.quad(Vector3(-0.43, 0.41, -0.9), Vector3(0.43, 0.41, -0.9), Vector3(0.43, 0.41, 0.9), Vector3(-0.43, 0.41, 0.9), Vector3.UP, Color(0.84, 0.76, 0.60), Masonry.CLOTH)
	_bolster(Vector3(0, 0.42, 0.7), 0.7, 0.09, Color(pick(CLOTHS)))
	M.solid(Vector3.ZERO, Vector3(1.0, 0.5, 2.0))
	M.solids[-1].top = 0.5
	M.place(Vector3.ZERO)


func keep_out(p: Vector3, r: float) -> Vector3:
	p = super(p, r)
	return Vector3(clampf(p.x, -half.x + r, half.x - r), p.y, clampf(p.z, -half.y + 0.5, half.y - 0.5))


## Keeps the camera from going through a pillar: it slides round.
func round_pillars(p: Vector3) -> Vector3:
	for q: Vector2 in pillars:
		var d := Vector2(p.x, p.z) - q
		if d.length() < 0.72:
			d = d.normalized() * 0.72 if d.length() > 0.01 else Vector2(0.72, 0)
			p.x = q.x + d.x
			p.z = q.y + d.y
	return p
