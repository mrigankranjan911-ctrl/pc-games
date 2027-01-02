class_name Landmarks
## The buildings that tell you which country you're in. t is the Town they stand in; everything goes through its Masonry.

## Which building tradition each city follows. The rest are Mughal, by the lie of the land.
const KIND_OF := {udaipur = "rajput", jodhpur = "rajput", amber = "rajput", bijapur = "deccani", golconda = "deccani", rajgad = "maratha", deogarh = "forest", srirangapatna = "southern", madurai = "southern",
	calicut = "malabar", goa = "firangi", madras = "firangi", rajmahal = "eastern", dhaka = "eastern", cuttack = "eastern", garhgaon = "ahom",
	benares = "rajput", ujjain = "rajput", masulipatnam = "deccani", kathmandu = "newar", leh = "ladakhi", bastar = "forest", mrauku = "arakan", kandy = "malabar", colombo = "firangi"}
## Ports where the foreign companies keep a street of their own.
const QUARTER := ["surat", "calicut", "dhaka", "madras", "masulipatnam", "mrauku"]

## rise: how pointed the arches are (0 = a flat beam). roof: flat, tile, thatch or curved. kiosks: little domes on walls and roofs. up: heights an upper floor can have.
const STYLES := {
	rajput = {wall = Color(0.80, 0.62, 0.42), wall_code = 1, house = [Color(0.90, 0.84, 0.72), Color(0.86, 0.72, 0.54), Color(0.92, 0.88, 0.80)], trim = Color(0.95, 0.91, 0.83), dome = Color(0.90, 0.84, 0.72), wood = Color(0.40, 0.25, 0.15), pave = Color(0.76, 0.64, 0.50),
		rise = 0.8, cusps = 5, roof = "flat", kiosks = 0.6, balcony = 0.85, up = [3.0, 3.4, 5.8, 5.8], palace = "tiers", a = "cenotaphs", b = "temple3", square = "tank"},
	deccani = {wall = Color(0.42, 0.39, 0.37), wall_code = 1, house = [Color(0.84, 0.78, 0.66), Color(0.76, 0.68, 0.55), Color(0.62, 0.56, 0.50), Color(0.88, 0.82, 0.70)], trim = Color(0.80, 0.74, 0.64), dome = Color(0.74, 0.70, 0.62), wood = Color(0.36, 0.23, 0.14), pave = Color(0.54, 0.49, 0.44),
		rise = 1.35, cusps = 0, roof = "flat", kiosks = 0.0, balcony = 0.3, up = [0.0, 3.0, 3.4], palace = "arches", a = "lotus", b = "temple", square = "fountain"},
	maratha = {wall = Color(0.36, 0.34, 0.33), wall_code = 1, house = [Color(0.80, 0.66, 0.50), Color(0.72, 0.56, 0.42), Color(0.86, 0.76, 0.60)], trim = Color(0.46, 0.30, 0.18), dome = Color(0.62, 0.34, 0.22), wood = Color(0.34, 0.20, 0.12), pave = Color(0.50, 0.45, 0.40),
		rise = 0.5, cusps = 0, roof = "tile", kiosks = 0.0, balcony = 0.6, up = [0.0, 2.8, 2.8], palace = "wada", a = "akhara", b = "basalt", square = "lamps"},
	forest = {wall = Color(0.60, 0.38, 0.27), wall_code = 6, house = [Color(0.70, 0.50, 0.36), Color(0.64, 0.45, 0.33), Color(0.78, 0.62, 0.46)], trim = Color(0.82, 0.70, 0.54), dome = Color(0.66, 0.52, 0.32), wood = Color(0.36, 0.23, 0.13), pave = Color(0.58, 0.44, 0.33),
		rise = 0.0, cusps = 0, roof = "thatch", kiosks = 0.0, balcony = 0.0, up = [0.0, 0.0, 2.6], palace = "timber", a = "grove", b = "shrine", square = "posts"},
	southern = {wall = Color(0.62, 0.58, 0.54), wall_code = 1, house = [Color(0.90, 0.86, 0.76), Color(0.86, 0.74, 0.54), Color(0.78, 0.84, 0.78), Color(0.90, 0.78, 0.66)], trim = Color(0.70, 0.30, 0.20), dome = Color(0.86, 0.72, 0.48), wood = Color(0.38, 0.22, 0.13), pave = Color(0.68, 0.60, 0.50),
		rise = 0.0, cusps = 0, roof = "tile", kiosks = 0.0, balcony = 0.15, up = [0.0, 0.0, 2.8], palace = "nayak", a = "great_temple", b = "mandapa", square = "lamps"},
	malabar = {wall = Color(0.60, 0.36, 0.26), wall_code = 1, house = [Color(0.93, 0.91, 0.84), Color(0.90, 0.87, 0.78), Color(0.84, 0.72, 0.58)], trim = Color(0.42, 0.26, 0.15), dome = Color(0.60, 0.32, 0.20), wood = Color(0.34, 0.20, 0.11), pave = Color(0.66, 0.48, 0.36),
		rise = 0.0, cusps = 0, roof = "tile", steep = 1.45, kiosks = 0.0, balcony = 0.35, up = [0.0, 2.7, 2.7], palace = "timber", a = "mishkal", b = "round_temple", square = "lamps"},
	eastern = {wall = Color(0.68, 0.38, 0.27), wall_code = 9, house = [Color(0.72, 0.42, 0.30), Color(0.80, 0.56, 0.40), Color(0.88, 0.80, 0.66)], trim = Color(0.86, 0.68, 0.50), dome = Color(0.86, 0.80, 0.70), wood = Color(0.40, 0.27, 0.15), pave = Color(0.64, 0.46, 0.35),
		rise = 0.9, cusps = 0, roof = "curved", kiosks = 0.15, balcony = 0.2, up = [0.0, 0.0, 2.8, 3.2], palace = "bangla", a = "many_domes", b = "terracotta", square = "tank"},
	ahom = {wall = Color(0.56, 0.44, 0.31), wall_code = 6, house = [Color(0.74, 0.62, 0.44), Color(0.68, 0.55, 0.38), Color(0.80, 0.70, 0.52)], trim = Color(0.44, 0.29, 0.16), dome = Color(0.68, 0.36, 0.24), wood = Color(0.38, 0.25, 0.14), pave = Color(0.54, 0.47, 0.35),
		rise = 0.0, cusps = 0, roof = "thatch", steep = 1.2, kiosks = 0.0, balcony = 0.0, up = [0.0, 0.0, 0.0, 2.6], palace = "timber", a = "long_hall", b = "dol", square = "tank"},
	firangi = {wall = Color(0.72, 0.62, 0.50), wall_code = 1, house = [Color(0.93, 0.91, 0.86), Color(0.90, 0.74, 0.46), Color(0.62, 0.74, 0.80), Color(0.84, 0.54, 0.42), Color(0.94, 0.92, 0.88)], trim = Color(0.95, 0.94, 0.90), dome = Color(0.72, 0.36, 0.24), wood = Color(0.24, 0.36, 0.30), pave = Color(0.70, 0.62, 0.52),
		rise = 0.9, round = true, cusps = 0, roof = "tile", kiosks = 0.0, balcony = 0.5, up = [2.8, 3.0, 3.0, 5.8], palace = "viceroy", a = "church", b = "warehouse", square = "cross"},
	newar = {wall = Color(0.60, 0.33, 0.24), wall_code = 9, house = [Color(0.68, 0.36, 0.25), Color(0.62, 0.32, 0.23), Color(0.74, 0.44, 0.32)], trim = Color(0.34, 0.20, 0.12), dome = Color(0.90, 0.70, 0.28), wood = Color(0.28, 0.17, 0.10), pave = Color(0.56, 0.38, 0.30),
		rise = 0.0, cusps = 0, roof = "tile", kiosks = 0.0, balcony = 0.7, up = [2.8, 2.8, 5.6, 5.6], palace = "newar", a = "stupa", b = "pagoda", square = "pagodas"},
	ladakhi = {wall = Color(0.70, 0.60, 0.48), wall_code = 6, house = [Color(0.95, 0.93, 0.87), Color(0.90, 0.86, 0.78), Color(0.84, 0.76, 0.64)], trim = Color(0.46, 0.20, 0.14), dome = Color(0.90, 0.70, 0.28), wood = Color(0.34, 0.20, 0.12), pave = Color(0.64, 0.57, 0.48),
		rise = 0.0, cusps = 0, roof = "flat", kiosks = 0.0, balcony = 0.45, up = [0.0, 2.8, 2.8, 5.6], palace = "leh", a = "chortens", b = "gompa", square = "chorten"},
	arakan = {wall = Color(0.45, 0.42, 0.37), wall_code = 1, house = [Color(0.56, 0.38, 0.25), Color(0.66, 0.50, 0.34), Color(0.50, 0.33, 0.22)], trim = Color(0.62, 0.40, 0.22), dome = Color(0.90, 0.70, 0.28), wood = Color(0.32, 0.19, 0.12), pave = Color(0.54, 0.47, 0.39),
		rise = 0.0, cusps = 0, roof = "thatch", steep = 1.3, kiosks = 0.0, balcony = 0.2, up = [0.0, 2.6, 2.6], palace = "pyatthat", a = "bells", b = "ordination", square = "tank"},
}
## Small changes, so that no two cities of one style are the same colour.
const OWN := {
	jodhpur = {house = [Color(0.48, 0.62, 0.80), Color(0.56, 0.68, 0.84), Color(0.88, 0.76, 0.58), Color(0.42, 0.56, 0.76)], wall = Color(0.72, 0.48, 0.34)},
	udaipur = {house = [Color(0.95, 0.93, 0.88), Color(0.93, 0.89, 0.80), Color(0.88, 0.80, 0.68)], wall = Color(0.86, 0.78, 0.64), a = "lake"},
	amber = {house = [Color(0.92, 0.76, 0.52), Color(0.90, 0.68, 0.50), Color(0.94, 0.84, 0.66)], wall = Color(0.84, 0.66, 0.40)},
	bijapur = {a = "great_dome"},
	golconda = {square = "four_towers", wall = Color(0.50, 0.44, 0.40)},
	srirangapatna = {house = [Color(0.88, 0.84, 0.74), Color(0.80, 0.70, 0.56), Color(0.86, 0.80, 0.64)], gopura = Color(0.92, 0.84, 0.66)},
	cuttack = {b = "deul", house = [Color(0.80, 0.52, 0.38), Color(0.86, 0.78, 0.62), Color(0.70, 0.46, 0.34)], wall = Color(0.62, 0.42, 0.33), wall_code = 1},
	madras = {wall = Color(0.82, 0.78, 0.70), house = [Color(0.94, 0.93, 0.89), Color(0.90, 0.86, 0.76), Color(0.86, 0.80, 0.70)], a = "chapel"},
	benares = {house = [Color(0.88, 0.70, 0.50), Color(0.80, 0.56, 0.42), Color(0.92, 0.84, 0.70), Color(0.84, 0.64, 0.56)], wall = Color(0.80, 0.60, 0.44), a = "mosque"},
	ujjain = {house = [Color(0.84, 0.74, 0.60), Color(0.74, 0.66, 0.58), Color(0.90, 0.80, 0.62)], wall = Color(0.58, 0.52, 0.46), b = "basalt"},
	masulipatnam = {house = [Color(0.94, 0.92, 0.86), Color(0.86, 0.76, 0.62), Color(0.72, 0.80, 0.82)], wall = Color(0.62, 0.54, 0.46), b = "warehouse"},
	bastar = {house = [Color(0.66, 0.42, 0.30), Color(0.58, 0.40, 0.30), Color(0.74, 0.56, 0.40)]},
	kandy = {house = [Color(0.95, 0.94, 0.90), Color(0.92, 0.88, 0.78), Color(0.88, 0.78, 0.62)], wall = Color(0.90, 0.88, 0.82), a = "dagoba", b = "tooth", square = "tank"},
	colombo = {house = [Color(0.95, 0.94, 0.90), Color(0.92, 0.82, 0.56), Color(0.90, 0.72, 0.52), Color(0.94, 0.90, 0.82)], wall = Color(0.64, 0.50, 0.40), a = "chapel"},
}
const DARK := Color(0.15, 0.10, 0.08)
const TILE := Color(0.52, 0.355, 0.285)
const THATCH := Color(0.72, 0.60, 0.38)


static func style(id: String) -> Dictionary:
	var k: String = KIND_OF.get(id, "")
	if k == "":
		return {}
	var s: Dictionary = STYLES[k].duplicate()
	s.merge(OWN.get(id, {}), true)
	s.kind = k
	return s


## The two big plots, and the middle of the square.
static func build(t: Town, what: String, p: Vector3, k: float) -> void:
	match what:
		"mosque": t._mosque(p, k)
		"temple": t._temple(p, k)
		"temple3": _temple3(t, p, k)
		"cenotaphs": _cenotaphs(t, p)
		"lake": _lake(t, p)
		"lotus": _lotus(t, p, k)
		"great_dome": _great_dome(t, p)
		"akhara": _akhara(t, p)
		"basalt": _basalt(t, p, k)
		"grove": _grove(t, p)
		"shrine": _forest_shrine(t, p)
		"great_temple": _great_temple(t, p)
		"mandapa": _mandapa(t, p)
		"mishkal": _mishkal(t, p)
		"round_temple": _round_temple(t, p)
		"many_domes": _many_domes(t, p)
		"terracotta": _terracotta(t, p, k)
		"deul": _deul(t, p, k)
		"long_hall": _long_hall(t, p)
		"dol": _dol(t, p, k)
		"church": _church(t, p, 1.0)
		"chapel": _church(t, p, 0.72)
		"warehouse": _warehouse(t, p)
		_:
			if not FarLandmarks.build(t, what, p, k):
				push_error("no such landmark: " + what)


static func square(t: Town, what: String, p: Vector3) -> void:
	var M := t.M
	var c: Color = t.S.trim
	match what:
		"four_towers": _four_towers(t, p)
		"tank": tank(t, p, Vector2(3.6, 3.0), false)
		"lamps":       # a stone tower for oil lamps, on a stepped base
			var s := Color(0.40, 0.38, 0.36) if t.S.kind == "maratha" else Color(0.66, 0.61, 0.55)
			for i in 3:
				M.box(p + Vector3(0, i * 0.3, 0), Vector3(4.6 - i * 0.9, 0.3, 4.6 - i * 0.9), s, Masonry.ASHLAR)
			M.lathe(p + Vector3(0, 0.9, 0), [Vector2(0.9, 0), Vector2(0.62, 6.4), Vector2(0.8, 6.6), Vector2(0.5, 7.0), Vector2(0.0, 7.8)], 8, s, Masonry.ASHLAR)
			for i in 6:
				for j in 8:
					var a := TAU * j / 8.0
					var r := 0.92 - i * 0.045
					M.box(p + Vector3(cos(a) * r, 1.7 + i * 0.85, sin(a) * r), Vector3(0.22, 0.12, 0.22), s.lightened(0.12), Masonry.ASHLAR)
					M.box(p + Vector3(cos(a) * r, 1.82 + i * 0.85, sin(a) * r), Vector3(0.10, 0.10, 0.10), Color(1.0, 0.72, 0.30))
			M.solid(p, Vector3(4.6, 1.0, 4.6))
		"posts":       # carved posts for the dead, and drums
			for i in 5:
				var a := TAU * i / 5.0
				_post(M, p + Vector3(cos(a) * 1.7, 0, sin(a) * 1.7), 2.4 + (i % 3) * 0.5, i)
			M.lathe(p, [Vector2(2.5, 0), Vector2(2.4, 0.35), Vector2(0.0, 0.35)], 10, Color(0.60, 0.42, 0.30), Masonry.MUD)
			M.solid(p, Vector3(4.6, 1.0, 4.6))
		"cross":
			for i in 4:
				M.box(p + Vector3(0, i * 0.28, 0), Vector3(4.4 - i * 0.9, 0.28, 4.4 - i * 0.9), c, Masonry.ASHLAR)
			M.box(p + Vector3(0, 1.12, 0), Vector3(0.8, 0.9, 0.8), c)
			M.box(p + Vector3(0, 2.0, 0), Vector3(0.28, 3.4, 0.28), c)
			M.box(p + Vector3(0, 4.3, 0), Vector3(1.7, 0.28, 0.28), c)
			M.solid(p, Vector3(4.4, 1.0, 4.4))
		_:
			if not FarLandmarks.square(t, what, p):
				t._fountain(p)


## A roof on a house: b is the middle of the top of its walls.
static func roof(M: Masonry, S: Dictionary, b: Vector3, s: Vector2, thatch := false) -> void:
	var steep: float = S.get("steep", 1.0)
	var rise := minf(s.x, s.y) * 0.34 * steep
	match S.roof:
		"tile": M.gable(b, s, rise, TILE, Masonry.TILES, 0.55, 0.62 if S.kind != "firangi" else 0.78)
		"thatch": M.gable(b, s, rise * 1.25, THATCH, Masonry.THATCH, 0.7, 0.70)
		"curved": M.bangla(b, s, rise, THATCH if thatch else S.house[0].darkened(0.05), Masonry.THATCH if thatch else Masonry.BRICK)


# --- Shared pieces -------------------------------------------------------------

## A pool with a stone rim. pavilion puts a small one in the middle.
static func tank(t: Town, p: Vector3, h: Vector2, pavilion: bool) -> void:
	var M := t.M
	var c: Color = t.S.trim if t.S.trim.get_luminance() > 0.5 else Color(0.70, 0.64, 0.56)
	for i in 2:
		var g := 0.55 * (1 - i)
		var y := 0.28 * (i + 1)
		for q: float in [-1.0, 1.0]:
			M.box(p + Vector3(q * (h.x + g), 0, 0), Vector3(0.62, y, h.y * 2.0 + g * 2.0 + 0.6), c.darkened(0.06 * i), Masonry.ASHLAR)
			M.box(p + Vector3(0, 0, q * (h.y + g)), Vector3(h.x * 2.0 + g * 2.0 + 0.6, y, 0.62), c.darkened(0.06 * i), Masonry.ASHLAR)
	M.quad(p + Vector3(-h.x, 0.36, -h.y), p + Vector3(h.x, 0.36, -h.y), p + Vector3(h.x, 0.36, h.y), p + Vector3(-h.x, 0.36, h.y), Vector3.UP, Color(0.26, 0.46, 0.44), Masonry.WATER)
	for i in 5:       # lotuses
		var a := i * 2.4
		var o := p + Vector3(cos(a) * h.x * 0.66, 0.37, sin(a) * h.y * 0.66)
		M.lathe(o, [Vector2(0.42, 0), Vector2(0.0, 0.02)], 8, Color(0.30, 0.50, 0.24))
		M.lathe(o, [Vector2(0.05, 0.02), Vector2(0.20, 0.16), Vector2(0.06, 0.24)], 6, Color(0.92, 0.62, 0.70))
	if pavilion:
		M.box(p, Vector3(3.4, 0.9, 3.4), c, Masonry.ASHLAR)
		M.chhatri(p + Vector3(0, 1.0, 0), 1.6, 2.3, t.S.trim, t.S.dome)
	M.solid(p, Vector3(h.x * 2.0 + 1.6, 1.2, h.y * 2.0 + 1.6))


static func _pillar(M: Masonry, p: Vector3, h: float, c: Color, r := 0.24, code := Masonry.ASHLAR) -> void:
	M.lathe(p, [Vector2(r * 1.5, 0), Vector2(r * 1.5, h * 0.12), Vector2(r, h * 0.16), Vector2(r * 0.9, h * 0.45), Vector2(r * 1.15, h * 0.5), Vector2(r * 0.9, h * 0.55), Vector2(r * 0.9, h * 0.82), Vector2(r * 1.8, h * 0.95), Vector2(r * 1.8, h)], 8, c, code)


static func _post(M: Masonry, p: Vector3, h: float, i: int) -> void:
	var w := Color(0.42, 0.27, 0.16)
	M.box(p, Vector3(0.36, h, 0.36), w, Masonry.WOOD)
	for k in 3:
		M.box(p + Vector3(0, h * (0.3 + 0.2 * k), 0), Vector3(0.44, 0.10, 0.44), [Color(0.80, 0.30, 0.16), Color(0.92, 0.84, 0.66), Color(0.20, 0.18, 0.16)][(i + k) % 3], Masonry.WOOD)
	M.lathe(p + Vector3(0, h, 0), [Vector2(0.25, 0), Vector2(0.30, 0.2), Vector2(0.0, 0.55)], 6, Color(0.80, 0.30, 0.16), Masonry.WOOD)


static func _flag(M: Masonry, p: Vector3, h: float, c: Color, wood: Color) -> void:
	M.box(p, Vector3(0.08, h, 0.08), wood, Masonry.WOOD)
	M.quad(p + Vector3(0, h, 0), p + Vector3(-1.9, h - 0.25, 0.25), p + Vector3(-1.4, h - 0.6, 0.18), p + Vector3(0, h - 1.1, 0), Vector3(0, 0, 1), c, Masonry.CLOTH)
	M.quad(p + Vector3(0, h - 0.55, 0), p + Vector3(-1.4, h - 0.6, 0.18), p + Vector3(-1.9, h - 1.0, 0.25), p + Vector3(0, h - 1.1, 0), Vector3(0, 0, 1), c, Masonry.CLOTH)


## A low wall round a court, open in the middle of the south side.
static func _court(t: Town, p: Vector3, h: Vector2, y: float, c: Color, code: int, gap: float) -> void:
	var M := t.M
	for a: Array in [[Vector3(-h.x, 0, 0), Vector3(0.6, y, h.y * 2.0)], [Vector3(h.x, 0, 0), Vector3(0.6, y, h.y * 2.0)], [Vector3(0, 0, h.y), Vector3(h.x * 2.0, y, 0.6)],
			[Vector3(-(h.x + gap) / 2.0, 0, -h.y), Vector3(h.x - gap, y, 0.6)], [Vector3((h.x + gap) / 2.0, 0, -h.y), Vector3(h.x - gap, y, 0.6)]]:
		t._long_box(p + a[0], a[1], c, code)
		M.solid(p + a[0], a[1])
	t._floor(p + Vector3(0, 0.045, 0), h)


# --- Rajasthan -----------------------------------------------------------------

static func _temple3(t: Town, p: Vector3, k: float) -> void:
	var was: Color = t.S.trim
	t._temple(p, k * 0.95, Color(0.93, 0.89, 0.82))
	for q: float in [-1.0, 1.0]:
		var o := p + Vector3(1.0 * k, 1.2, q * 6.6 * k)
		var rings: Array = []
		for i in 9:
			var y := i / 8.0
			rings.append(Vector2(1.7 * k * (1.0 - 0.8 * pow(y, 1.9)), 7.4 * k * y))
		t.M.lathe(o, rings, 12, Color(0.93, 0.89, 0.82), Masonry.ASHLAR, 0.14)
		t.M.lathe(o + Vector3(0, 7.4 * k, 0), [Vector2(0.3, 0), Vector2(0.6, 0.2), Vector2(0.2, 0.6), Vector2(0.0, 1.2)], 10, Color(0.88, 0.70, 0.32))
	t.S.trim = was


## Where the old kings were burnt: great domed kiosks on high plinths.
static func _cenotaphs(t: Town, p: Vector3) -> void:
	var M := t.M
	var c: Color = t.S.trim
	t._floor(p + Vector3(0, 0.045, 0), Vector2(13, 10.5))
	for a: Array in [[Vector3(-6.5, 0, 4.0), 2.9], [Vector3(6.0, 0, 5.0), 2.3], [Vector3(6.5, 0, -4.0), 1.8], [Vector3(-6.0, 0, -4.8), 1.8]]:
		var o: Vector3 = p + a[0]
		var r: float = a[1]
		for i in 3:
			M.box(o + Vector3(0, i * 0.42, 0), Vector3(r * 2.9 - i * 0.7, 0.42, r * 2.9 - i * 0.7), c.darkened(0.05 * i), Masonry.ASHLAR)
		for i in 8:
			var th := TAU * (i + 0.5) / 8.0
			_pillar(M, o + Vector3(cos(th) * r, 1.26, sin(th) * r), r * 1.15, c, 0.17)
		M.lathe(o + Vector3(0, 1.26 + r * 1.15, 0), [Vector2(r * 1.35, 0), Vector2(r * 1.42, 0.14), Vector2(r * 1.05, 0.4), Vector2(r * 1.0, 0.8)], 16, c, Masonry.ASHLAR)
		M.dome(o + Vector3(0, 2.0 + r * 1.15, 0), r * 0.98, t.S.dome, 16, 0.85)
		M.solid(o, Vector3(r * 2.9, 1.3, r * 2.9))


static func _lake(t: Town, p: Vector3) -> void:
	tank(t, p + Vector3(0, 0, 0.5), Vector2(11.5, 8.0), true)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			t.M.chhatri(p + Vector3(x * 12.0, 0.7, 0.5 + z * 8.5), 0.9, 1.8, t.S.trim, t.S.dome)


# --- The Deccan ----------------------------------------------------------------

## A bulb of a dome sitting in stone petals.
static func _bulb(M: Masonry, p: Vector3, r: float, c: Color) -> void:
	for i in 12:
		var a := TAU * i / 12.0
		var d := Vector3(cos(a), 0, sin(a))
		var s := Vector3(-d.z, 0, d.x) * r * 0.27
		M.quad(p + d * r * 0.80 - s, p + d * r * 0.80 + s, p + d * r * 1.13 + s * 0.3 + Vector3(0, r * 0.55, 0), p + d * r * 1.13 - s * 0.3 + Vector3(0, r * 0.55, 0), d + Vector3(0, -0.3, 0), c.darkened(0.12), Masonry.ASHLAR)
	M.lathe(p, [Vector2(r * 0.80, 0), Vector2(r * 0.98, r * 0.35), Vector2(r * 1.05, r * 0.75), Vector2(r * 0.98, r * 1.10), Vector2(r * 0.76, r * 1.42), Vector2(r * 0.42, r * 1.66), Vector2(0.03, r * 1.80)], 18, c, Masonry.PLASTER)
	M.lathe(p + Vector3(0, r * 1.76, 0), [Vector2(0.05, 0), Vector2(r * 0.10, r * 0.10), Vector2(0.02, r * 0.2), Vector2(r * 0.05, r * 0.27), Vector2(0.0, r * 0.5)], 6, Color(0.86, 0.68, 0.30))


static func _minar(M: Masonry, p: Vector3, h: float, r: float, c: Color, dome: Color) -> void:
	M.lathe(p, [Vector2(r * 1.25, 0), Vector2(r * 1.05, h * 0.08), Vector2(r, h * 0.42), Vector2(r * 1.5, h * 0.45), Vector2(r * 1.5, h * 0.50), Vector2(r * 0.92, h * 0.50), Vector2(r * 0.86, h * 0.74), Vector2(r * 1.35, h * 0.77), Vector2(r * 1.35, h * 0.81), Vector2(r * 0.8, h * 0.81), Vector2(r * 0.76, h)], 10, c, Masonry.PLASTER, 0.05)
	_bulb(M, p + Vector3(0, h, 0), r * 0.85, dome)


static func _lotus(t: Town, p: Vector3, k: float) -> void:
	var M := t.M
	var c: Color = t.S.house[0]
	var w := 11.5
	M.box(p + Vector3(0, 0, 1), Vector3(w * 2.0 + 2.0, 0.9, 20.0), t.S.wall, Masonry.ASHLAR, t.S.trim)
	M.solid(p + Vector3(0, 0, 1), Vector3(w * 2.0 + 2.0, 0.9, 20.0))
	for i in 3:
		M.box(p + Vector3(0, 0, -9.4 - i * 0.36), Vector3(6.0, 0.68 - i * 0.22, 0.38), t.S.trim, Masonry.ASHLAR)
	var z := p.z + 3.5
	M.box(Vector3(p.x, 0.9, z + 4.0), Vector3(w * 2.0, 6.5, 4.0), c)
	M.box(Vector3(p.x, 7.0, z + 3.0), Vector3(w * 2.0, 0.4, 6.0), c)
	for i in 5:
		M.arch(Vector3(p.x + w - i * w * 0.4, 0.9, z), Vector3(-1, 0, 0), Vector3(0, 0, -1), w * 0.4, 6.5, w * 0.30, 2.6, 2.0, 1.8, c, Masonry.PLASTER, DARK, t.S.trim)
	M.merlons(Vector3(p.x - w, 7.4, z), Vector3(p.x + w, 7.4, z), c, Masonry.PLASTER, 0.9)
	_bulb(M, Vector3(p.x, 7.4, z + 3.2), 3.6 * maxf(k, 0.9), t.S.dome)
	for q: float in [-1.0, 1.0]:
		_minar(M, Vector3(p.x + q * w, 0, z), 14.0, 0.9, c, t.S.dome)


## The Sultan's tomb that they've only just finished. The dome's as wide as a street is long.
static func _great_dome(t: Town, p: Vector3) -> void:
	var M := t.M
	var c := Color(0.62, 0.56, 0.48)
	var s := 19.0
	var h := 13.0
	p.z += 1.5
	M.box(p, Vector3(s + 4.0, 0.8, s + 2.0), t.S.wall, Masonry.ASHLAR, t.S.trim)
	for n: Array in [[Vector3(0, 0, -1), Vector3(-1, 0, 0)], [Vector3(1, 0, 0), Vector3(0, 0, -1)], [Vector3(-1, 0, 0), Vector3(0, 0, 1)], [Vector3(0, 0, 1), Vector3(1, 0, 0)]]:
		var o: Vector3 = p + n[0] * s / 2.0 - n[1] * s / 2.0 + Vector3(0, 0.8, 0)
		for i in 3:
			var ww := [s * 0.30, s * 0.40, s * 0.30][i] as float
			M.arch(o + n[1] * (s * [0.0, 0.30, 0.70][i]), n[1], n[0], ww, h, ww * 0.72, h * 0.44, h * 0.30, 0.9, c, Masonry.ASHLAR, c.darkened(0.45), t.S.trim)
		M.box(o + n[1] * s / 2.0 + Vector3(0, h, 0) + n[0] * 0.5, Vector3(absf(n[1].x) * (s + 2.0) + 1.0, 0.5, absf(n[1].z) * (s + 2.0) + 1.0), t.S.trim, Masonry.ASHLAR)
		M.merlons(o + n[1] * 1.6 + Vector3(0, h + 0.5, 0), o + n[1] * (s - 1.6) + Vector3(0, h + 0.5, 0), c, Masonry.ASHLAR, 1.3)
	M.box(p + Vector3(0, h + 0.6, 0), Vector3(s, 0.3, s), c, Masonry.ASHLAR)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			var o := p + Vector3(x * s / 2.0, 0, z * s / 2.0)
			M.lathe(o, [Vector2(1.9, 0), Vector2(1.8, h + 3.0)], 8, c, Masonry.ASHLAR)
			for i in 6:
				M.lathe(o + Vector3(0, 1.4 + i * 2.4, 0), [Vector2(1.85, 0), Vector2(2.15, 0.15), Vector2(1.85, 0.3)], 8, t.S.trim)
				for j in 8:
					var a := TAU * (j + 0.5) / 8.0
					M.box(o + Vector3(cos(a) * 1.72, 2.2 + i * 2.4, sin(a) * 1.72), Vector3(0.5, 1.0, 0.5), DARK)
			_bulb(M, o + Vector3(0, h + 3.0, 0), 1.7, t.S.dome)
	_bulb(M, p + Vector3(0, h + 0.9, 0), 8.4, Color(0.68, 0.64, 0.57))
	M.solid(p, Vector3(s + 3.6, h, s + 2.0))


## Four arches and four towers across the middle of the market. You walk under it.
static func _four_towers(t: Town, p: Vector3) -> void:
	var M := t.M
	t._cross = p.z
	var c := Color(0.90, 0.84, 0.70)
	var s := 10.4
	var h := 9.6
	for n: Array in [[Vector3(0, 0, -1), Vector3(-1, 0, 0)], [Vector3(1, 0, 0), Vector3(0, 0, -1)], [Vector3(-1, 0, 0), Vector3(0, 0, 1)], [Vector3(0, 0, 1), Vector3(1, 0, 0)]]:
		var o: Vector3 = p + n[0] * s / 2.0 - n[1] * s / 2.0
		M.arch(o, n[1], n[0], s, h, 6.4, 3.8, 3.0, 1.9, c, Masonry.PLASTER, Color.TRANSPARENT, t.S.trim)
		M.box(o + n[1] * s / 2.0 + Vector3(0, h, 0), Vector3(absf(n[1].x) * (s + 0.8) + 0.5, 0.35, absf(n[1].z) * (s + 0.8) + 0.5), t.S.trim)
		for i in 7:
			M.arch(o + n[1] * (s * i / 7.0) + Vector3(0, h + 0.35, 0), n[1], n[0], s / 7.0, 2.4, 0.95, 1.1, 0.7, 0.5, c, Masonry.PLASTER, DARK)
		M.merlons(o + Vector3(0, h + 2.75, 0), o + n[1] * s + Vector3(0, h + 2.75, 0), c, Masonry.PLASTER, 0.8)
	M.box(p + Vector3(0, h - 0.4, 0), Vector3(s - 0.4, 0.4, s - 0.4), c)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			var o := p + Vector3(x * s / 2.0, 0, z * s / 2.0)
			_minar(M, o, 20.5, 0.95, c, t.S.dome)
			M.solid(o - Vector3(x, 0, z) * 0.35, Vector3(2.5, 9.0, 2.5))


# --- The Maratha hills ---------------------------------------------------------

## A wrestling pit, sword posts, and a shed to sit in.
static func _akhara(t: Town, p: Vector3) -> void:
	var M := t.M
	var wood: Color = t.S.wood
	_court(t, p, Vector2(13, 10.5), 1.5, t.S.wall, Masonry.ASHLAR, 2.6)
	M.box(p + Vector3(-4.5, 0, -1.0), Vector3(8.0, 0.22, 7.0), Color(0.66, 0.34, 0.20), Masonry.MUD)
	for q: float in [-1.0, 1.0]:
		M.box(p + Vector3(-4.5 + q * 4.0, 0, -1.0), Vector3(0.3, 0.42, 7.3), wood, Masonry.WOOD)
		M.box(p + Vector3(-4.5, 0, -1.0 + q * 3.5), Vector3(8.3, 0.42, 0.3), wood, Masonry.WOOD)
	for i in 4:      # clubs, and posts to hit
		var o := p + Vector3(4.0 + i * 1.9, 0, -5.5)
		M.box(o, Vector3(0.26, 1.9, 0.26), wood, Masonry.WOOD)
		M.lathe(o + Vector3(0, 1.1, 0), [Vector2(0.2, 0), Vector2(0.28, 0.1), Vector2(0.28, 0.6), Vector2(0.2, 0.7)], 8, Color(0.74, 0.62, 0.42), Masonry.THATCH)
		M.solid(o, Vector3(0.6, 1.9, 0.6))
	for i in 5:
		M.lathe(p + Vector3(5.0 + i * 0.8, 0, 3.2), [Vector2(0.10, 0), Vector2(0.17, 0.5), Vector2(0.05, 0.75), Vector2(0.05, 1.0), Vector2(0.08, 1.05)], 8, wood.lightened(0.15), Masonry.WOOD)
	var b := p + Vector3(0, 0, 7.4)
	M.box(b + Vector3(0, 0, 1.3), Vector3(22, 3.4, 2.4), t.S.house[0])
	M.solid(b + Vector3(0, 0, 1.0), Vector3(22, 3.4, 3.4))
	for i in 7:
		M.box(b + Vector3((i - 3) * 3.5, 0, -1.5), Vector3(0.24, 3.0, 0.24), wood, Masonry.WOOD)
	M.gable(b + Vector3(0, 3.2, 0), Vector2(23, 6.0), 1.9, TILE, Masonry.TILES, 0.3, 0.9)
	_flag(M, p + Vector3(9.5, 0, 1.0), 9.0, Color(0.93, 0.46, 0.10), wood)


static func _basalt(t: Town, p: Vector3, k: float) -> void:
	var M := t.M
	var c := Color(0.34, 0.32, 0.32)
	M.box(p, Vector3(15 * k, 1.1, 14 * k), c, Masonry.ASHLAR)
	M.solid(p, Vector3(15 * k, 1.1, 14 * k))
	var o := p + Vector3(2.6 * k, 1.1, 0)
	for i in 9:           # a stepped tower, turned a little so that it reads as a star
		var w := (7.6 - i * 0.72) * k
		var y := i * 1.15 * k
		M.box(o + Vector3(0, y, 0), Vector3(w, 1.0 * k, w), c.lightened(0.02 * i), Masonry.ASHLAR)
		M.box(o + Vector3(0, y + 1.0 * k, 0), Vector3(w + 0.35, 0.15 * k, w + 0.35), c.lightened(0.14), Masonry.ASHLAR)
		for q: float in [-1.0, 1.0]:
			M.box(o + Vector3(0, y, q * w * 0.5), Vector3(w * 0.4, 1.0 * k, 0.5), c.lightened(0.05), Masonry.ASHLAR)
			M.box(o + Vector3(q * w * 0.5, y, 0), Vector3(0.5, 1.0 * k, w * 0.4), c.lightened(0.05), Masonry.ASHLAR)
	M.lathe(o + Vector3(0, 10.4 * k, 0), [Vector2(0.7, 0), Vector2(1.0, 0.4), Vector2(0.5, 0.9), Vector2(0.0, 1.9)], 12, Color(0.88, 0.70, 0.32))
	_flag(M, o + Vector3(0.6, 10.6 * k, 0), 3.6, Color(0.93, 0.46, 0.10), t.S.wood)
	var h := p + Vector3(-4.2 * k, 1.1, 0)
	for x: float in [-2.2, 0.0, 2.2]:
		for z: float in [-3.2, -1.1, 1.1, 3.2]:
			_pillar(M, h + Vector3(x * k, 0, z * k), 2.9, c.lightened(0.12), 0.24)
	M.box(h + Vector3(0, 2.9, 0), Vector3(6.2 * k, 0.45, 8.0 * k), c, Masonry.ASHLAR)
	for i in 3:
		M.box(h + Vector3(0, 3.35 + i * 0.4, 0), Vector3((5.4 - i * 1.4) * k, 0.4, (7.0 - i * 1.8) * k), c.lightened(0.05), Masonry.ASHLAR)
	t.spots.temple = {at = p + Vector3(-7.5 * k - 3.0, 0, 0), face = -PI / 2.0}


# --- The forest ----------------------------------------------------------------

static func _round_house(M: Masonry, p: Vector3, r: float, h: float, wall: Color) -> void:
	M.lathe(p, [Vector2(r, 0), Vector2(r * 0.97, h)], 14, wall, Masonry.MUD)
	M.lathe(p + Vector3(0, 0.5, 0), [Vector2(r * 1.01, 0), Vector2(r * 1.01, 0.5)], 14, Color(0.92, 0.86, 0.74), Masonry.MUD)
	M.lathe(p + Vector3(0, h - 0.35, 0), [Vector2(r * 1.42, 0), Vector2(r * 0.9, r * 0.52), Vector2(r * 0.4, r * 1.10), Vector2(0.05, r * 1.45)], 14, THATCH, Masonry.THATCH)
	M.lathe(p + Vector3(0, h - 0.36, 0), [Vector2(r * 1.42, 0), Vector2(r * 0.9, 0.25)], 14, THATCH.darkened(0.5), Masonry.THATCH)
	M.box(p + Vector3(0, 0, -r * 0.94), Vector3(1.1, 1.9, 0.4), DARK)
	M.solid(p, Vector3(r * 1.8, h, r * 1.8))


static func _grove(t: Town, p: Vector3) -> void:
	var M := t.M
	_round_house(M, p + Vector3(-5.5, 0, 3.0), 4.2, 2.7, t.S.house[0])      # where the young people sleep
	_round_house(M, p + Vector3(7.0, 0, 5.5), 2.6, 2.4, t.S.house[1])
	for i in 11:
		_post(M, p + Vector3(-1.0 + (i % 4) * 2.6 + (i / 4) * 0.7, 0, -8.0 + (i / 4) * 2.6), 1.9 + (i * 7 % 5) * 0.35, i)
	t._trees([p + Vector3(1.5, 0, 7.5), p + Vector3(-10.5, 0, -5.5), p + Vector3(11.0, 0, -6.0)], "broad", 1.0)


static func _forest_shrine(t: Town, p: Vector3) -> void:
	var M := t.M
	var c := Color(0.62, 0.40, 0.30)
	for i in 3:
		M.box(p + Vector3(0, i * 0.5, 0), Vector3(9.0 - i * 1.6, 0.5, 9.0 - i * 1.6), c, Masonry.ASHLAR)
	M.box(p + Vector3(0, 1.5, 0), Vector3(3.6, 2.8, 3.6), Color(0.80, 0.34, 0.20))
	M.box(p + Vector3(-1.75, 1.5, 0), Vector3(0.3, 2.0, 1.1), DARK)
	M.gable(p + Vector3(0, 4.3, 0), Vector2(3.8, 3.8), 2.2, THATCH, Masonry.THATCH, 0.7, 0.25)
	for q: float in [-1.0, 1.0]:      # clay horses for the god
		for i in 3:
			var o := p + Vector3(-3.6 + i * 1.5, 0.5, q * 3.7)
			M.box(o + Vector3(0, 0.5, 0), Vector3(0.95, 0.42, 0.36), Color(0.72, 0.40, 0.26))
			M.box(o + Vector3(-0.46, 0.75, 0), Vector3(0.24, 0.72, 0.24), Color(0.72, 0.40, 0.26))
			M.box(o + Vector3(-0.62, 1.35, 0), Vector3(0.5, 0.22, 0.2), Color(0.72, 0.40, 0.26))
			for x: float in [-0.36, 0.36]:
				M.box(o + Vector3(x, 0, 0), Vector3(0.14, 0.52, 0.32), Color(0.66, 0.36, 0.23))
	_flag(M, p + Vector3(1.0, 6.2, 0), 3.0, Color(0.86, 0.20, 0.12), t.S.wood)
	M.solid(p, Vector3(9.0, 1.5, 9.0))
	t.spots.temple = {at = p + Vector3(-7.5, 0, 0), face = -PI / 2.0}


# --- The south -----------------------------------------------------------------

## A gate tower crowded with painted gods. The way through runs along z.
static func gopuram(t: Town, p: Vector3, w: float, h: float, tint: Color, through := true) -> void:
	var M := t.M
	var d := w * 0.62
	var c := Color(0.66, 0.61, 0.55)
	var base := h * 0.24
	for s: float in [-1.0, 1.0]:
		var r := Vector3(s, 0, 0)
		M.arch(p + Vector3(-s * w / 2.0, 0, s * d / 2.0), r, Vector3(0, 0, s), w, base, 3.0, minf(base - 0.7, 3.8), 0.02, d / 2.0 if through else 0.8, c, Masonry.ASHLAR, Color.TRANSPARENT if through else DARK)
		M.quad(p + Vector3(s * w / 2.0, 0, -d / 2.0), p + Vector3(s * w / 2.0, 0, d / 2.0), p + Vector3(s * w / 2.0, base, d / 2.0), p + Vector3(s * w / 2.0, base, -d / 2.0), Vector3(s, 0, 0), c, Masonry.ASHLAR)
		for i in 5:
			for q: float in [-1.0, 1.0]:
				M.box(p + Vector3(q * (w / 2.0 - 0.3 - i * (w / 2.0 - 2.2) / 5.0), 0, s * d / 2.0), Vector3(0.28, base, 0.3), c.lightened(0.06), Masonry.ASHLAR)
		M.solid(p + Vector3(s * (w / 4.0 + 0.75), 0, 0), Vector3(w / 2.0 - 1.5, h, d)) if through else M.solid(p, Vector3(w, h, d))
	var n := 6
	var y := base
	for i in n:
		var k := 1.0 - i * 0.115
		var fh := h * 0.66 / n
		M.box(p + Vector3(0, y, 0), Vector3(w * k + 0.5, fh * 0.16, d * k + 0.5), tint.darkened(0.18))
		M.box(p + Vector3(0, y + fh * 0.16, 0), Vector3(w * k, fh * 0.84, d * k), tint, Masonry.FIGURES)
		for q: float in [-1.0, 1.0]:        # little pavilions at the corners and the middle
			for x: float in [-1.0, 0.0, 1.0]:
				M.box(p + Vector3(x * (w * k / 2.0 - 0.35), y + fh * 0.16, q * (d * k / 2.0)), Vector3(0.75 if x else 1.25, fh * 0.70, 0.5), tint.lightened(0.10), Masonry.FIGURES)
		y += fh
	var bw := w * 0.40
	var bd := d * 0.40
	var N := 8
	for i in N:          # the barrel on top
		var a0 := PI * i / N
		var a1 := PI * (i + 1) / N
		var b0 := Vector3(0, sin(a0) * h * 0.10, -cos(a0) * bd * 0.62)
		var b1 := Vector3(0, sin(a1) * h * 0.10, -cos(a1) * bd * 0.62)
		M.quad(p + Vector3(-bw / 2.0, y, 0) + b0, p + Vector3(bw / 2.0, y, 0) + b0, p + Vector3(bw / 2.0, y, 0) + b1, p + Vector3(-bw / 2.0, y, 0) + b1, Vector3(0, sin((a0 + a1) / 2.0), -cos((a0 + a1) / 2.0)), tint.lightened(0.05))
		for q: float in [-1.0, 1.0]:
			M.quad(p + Vector3(q * bw / 2.0, y, 0), p + Vector3(q * bw / 2.0, y, 0) + b0, p + Vector3(q * bw / 2.0, y, 0) + b1, p + Vector3(q * bw / 2.0, y, 0), Vector3(q, 0, 0), Color(0.80, 0.36, 0.22))
	for i in 5:
		M.lathe(p + Vector3((i - 2) * bw / 5.0, y + h * 0.098, 0), [Vector2(0.06, 0), Vector2(0.17, 0.2), Vector2(0.05, 0.42), Vector2(0.10, 0.52), Vector2(0.0, 0.95)], 6, Color(0.88, 0.70, 0.32))


static func _vimana(M: Masonry, p: Vector3, w: float, n: int, c: Color, gold := true) -> void:
	for i in n:
		var k := w * (1.0 - i * 0.17)
		M.box(p + Vector3(0, i * 1.7, 0), Vector3(k, 1.45, k), c, Masonry.FIGURES if i else Masonry.ASHLAR)
		M.box(p + Vector3(0, i * 1.7 + 1.45, 0), Vector3(k + 0.4, 0.25, k + 0.4), c.darkened(0.15))
	M.lathe(p + Vector3(0, n * 1.7, 0), [Vector2(w * 0.26, 0), Vector2(w * 0.32, w * 0.10), Vector2(w * 0.28, w * 0.22), Vector2(w * 0.12, w * 0.32), Vector2(0.05, w * 0.36), Vector2(0.12, w * 0.40), Vector2(0.0, w * 0.52)], 8, Color(0.88, 0.70, 0.32) if gold else c)


static func _great_temple(t: Town, p: Vector3) -> void:
	var M := t.M
	var c := Color(0.68, 0.62, 0.55)
	var tint: Color = t.S.get("gopura", Color(0.90, 0.72, 0.56))
	_court(t, p, Vector2(13, 11), 4.2, c, Masonry.ASHLAR, 5.0)
	for q: float in [-1.0, 1.0]:      # red and white stripes, as on every temple wall
		for i in 9:
			M.quad(p + Vector3(q * (5.3 + i * 0.85), 0.2, -11.32), p + Vector3(q * (5.3 + i * 0.85 + 0.42), 0.2, -11.32), p + Vector3(q * (5.3 + i * 0.85 + 0.42), 4.1, -11.32), p + Vector3(q * (5.3 + i * 0.85), 4.1, -11.32), Vector3(0, 0, -1), Color(0.72, 0.24, 0.17) if i % 2 else Color(0.92, 0.88, 0.80))
	gopuram(t, p + Vector3(0, 0, -11.0), 10.2, 21.0, tint)
	var back := p + Vector3(0, 0, 11.0)
	gopuram(t, back, 8.0, 14.0, tint, false)
	# The hall of pillars, and the god's own house behind it
	var h := p + Vector3(0, 0, 0.5)
	M.box(h, Vector3(11, 0.7, 8.6), c, Masonry.ASHLAR)
	for x in 4:
		for z in 4:
			_pillar(M, h + Vector3((x - 1.5) * 3.2, 0.7, (z - 1.5) * 2.5), 3.2, c.lightened(0.08), 0.27)
	M.box(h + Vector3(0, 3.9, 0), Vector3(11.6, 0.5, 9.2), c, Masonry.ASHLAR)
	M.solid(h, Vector3(11, 0.7, 8.6))
	_vimana(M, p + Vector3(0, 0.7, 6.4), 4.4, 4, Color(0.88, 0.76, 0.58))
	M.box(p + Vector3(8.6, 0, -4.0), Vector3(0.3, 7.5, 0.3), Color(0.86, 0.66, 0.28))        # the flag post
	M.box(p + Vector3(-9.0, 0, 2.0), Vector3(3.0, 0.8, 3.0), c, Masonry.ASHLAR)
	t.spots.temple = {at = p + Vector3(0, 0, -14.5), face = PI}


static func _mandapa(t: Town, p: Vector3) -> void:
	var M := t.M
	var c := Color(0.68, 0.62, 0.55)
	tank(t, p + Vector3(1.5, 0, 0), Vector2(7.5, 7.5), false)
	var o := p + Vector3(1.5, 0, 0)
	M.box(o, Vector3(4.0, 1.1, 4.0), c, Masonry.ASHLAR)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			_pillar(M, o + Vector3(x * 1.5, 1.1, z * 1.5), 2.3, c, 0.2)
	M.box(o + Vector3(0, 3.4, 0), Vector3(4.2, 0.35, 4.2), c, Masonry.ASHLAR)
	_vimana(M, o + Vector3(0, 3.75, 0), 3.0, 2, Color(0.88, 0.76, 0.58))


# --- Malabar -------------------------------------------------------------------

## A mosque in the Malabar way: tiled roofs one on top of another, like a stack of hats.
static func _mishkal(t: Town, p: Vector3) -> void:
	var M := t.M
	var c := Color(0.92, 0.90, 0.84)
	var o := p + Vector3(0, 0, 2.0)
	M.box(o, Vector3(20, 0.9, 16), t.S.wall, Masonry.ASHLAR)
	M.solid(o, Vector3(20, 0.9, 16))
	var y := 0.9
	for i in 3:
		var w := 17.0 - i * 4.2
		var d := 13.0 - i * 3.4
		M.box(o + Vector3(0, y, 0), Vector3(w, 3.0, d), c if i == 0 else Color(0.36, 0.54, 0.56))
		for s: float in [-1.0, 1.0]:
			for k in int(w / 1.9):
				var x := -w / 2.0 + 1.0 + k * 1.9
				M.box(o + Vector3(x, y + 0.5, s * (d / 2.0 + 0.02)), Vector3(0.85, 1.9, 0.1), t.S.wood, Masonry.WOOD)
				if i == 0:
					M.box(o + Vector3(x + 0.95, y, s * (d / 2.0 + 1.2)), Vector3(0.24, 2.7, 0.24), t.S.wood, Masonry.WOOD)
		M.gable(o + Vector3(0, y + 2.75, 0), Vector2(w, d), 2.4 if i < 2 else 3.4, TILE, Masonry.TILES, 1.7 if i == 0 else 1.0, 0.55)
		y += 4.3
	for i in 3:
		M.box(o + Vector3(0, 0, -8.2 - i * 0.36), Vector3(4.4, 0.68 - i * 0.22, 0.38), c, Masonry.ASHLAR)


static func _round_temple(t: Town, p: Vector3) -> void:
	var M := t.M
	var c := Color(0.62, 0.38, 0.28)
	M.box(p, Vector3(18, 0.6, 18), c, Masonry.ASHLAR)
	M.solid(p, Vector3(18, 0.6, 18))
	M.lathe(p + Vector3(1.5, 0.6, 0), [Vector2(4.4, 0), Vector2(4.4, 3.0)], 18, Color(0.90, 0.84, 0.72))
	M.lathe(p + Vector3(1.5, 3.2, 0), [Vector2(6.4, 0), Vector2(4.0, 2.2), Vector2(1.6, 4.6), Vector2(0.05, 6.2)], 18, TILE, Masonry.TILES)
	M.lathe(p + Vector3(1.5, 9.2, 0), [Vector2(0.1, 0), Vector2(0.4, 0.4), Vector2(0.1, 0.8), Vector2(0.0, 1.6)], 8, Color(0.88, 0.70, 0.32))
	for i in 14:       # rows of lamps on a wooden screen
		var a := TAU * i / 14.0
		M.box(p + Vector3(1.5 + cos(a) * 5.6, 0.6, sin(a) * 5.6), Vector3(0.2, 2.7, 0.2), t.S.wood, Masonry.WOOD)
	var g := p + Vector3(-7.4, 0.6, 0)
	for z: float in [-2.6, 2.6]:
		M.box(g + Vector3(0, 0, z), Vector3(2.4, 2.8, 2.6), Color(0.90, 0.84, 0.72))
	M.gable(g + Vector3(0, 2.8, 0), Vector2(3.0, 8.4), 2.4, TILE, Masonry.TILES, 0.7, 0.72)
	for i in 3:
		M.box(p + Vector3(-9.2 - i * 0.36, 0, 0), Vector3(0.38, 0.45 - i * 0.14, 3.6), c, Masonry.ASHLAR)
	t.spots.temple = {at = p + Vector3(-11.6, 0, 0), face = -PI / 2.0}


# --- Bengal, Orissa and the Brahmaputra ----------------------------------------

static func _many_domes(t: Town, p: Vector3) -> void:
	var M := t.M
	var c := Color(0.70, 0.40, 0.28)
	var o := p + Vector3(0, 0, 3.0)
	var w := 22.0
	var d := 11.0
	var h := 5.6
	M.box(o, Vector3(w + 2.0, 0.6, d + 6.0), c.darkened(0.1), Masonry.BRICK)
	M.solid(o, Vector3(w + 2.0, 0.6, d + 6.0))
	M.box(o + Vector3(0, 0.6, 0.4), Vector3(w, h - 0.8, d - 0.8), c, Masonry.BRICK)
	for i in 5:
		M.arch(o + Vector3(w / 2.0 - i * w / 5.0, 0.6, -d / 2.0), Vector3(-1, 0, 0), Vector3(0, 0, -1), w / 5.0, h - 0.4, 2.3, 2.2, 1.3, 1.0, c, Masonry.BRICK, DARK, t.S.trim)
	for s: float in [-1.0, 1.0]:        # the edge of the roof bends like a boat
		for i in 10:
			var x0 := -w / 2.0 + w * i / 10.0
			var x1 := x0 + w / 10.0
			var y0 := h + 0.2 + 0.8 * (1.0 - pow(x0 / (w / 2.0), 2.0))
			var y1 := h + 0.2 + 0.8 * (1.0 - pow(x1 / (w / 2.0), 2.0))
			M.quad(o + Vector3(x0, h - 0.4, s * d / 2.0), o + Vector3(x1, h - 0.4, s * d / 2.0), o + Vector3(x1, y1, s * d / 2.0), o + Vector3(x0, y0, s * d / 2.0), Vector3(0, 0, s), c.lightened(0.05), Masonry.CARVED)
			M.quad(o + Vector3(x0, y0, s * d / 2.0), o + Vector3(x1, y1, s * d / 2.0), o + Vector3(x1, y1 - 0.1, 0), o + Vector3(x0, y0 - 0.1, 0), Vector3.UP, c, Masonry.BRICK)
	for i in 5:
		for k in 2:
			M.dome(o + Vector3((i - 2) * w / 5.0, h + 0.6 + (0.4 if i in [1, 2, 3] else 0.0), (k - 0.5) * 4.8), 1.75, t.S.dome, 12, 0.72)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			M.lathe(o + Vector3(x * w / 2.0, 0, z * d / 2.0), [Vector2(1.2, 0), Vector2(1.05, h + 1.2), Vector2(1.3, h + 1.4), Vector2(0.9, h + 1.8), Vector2(0.0, h + 2.8)], 8, c, Masonry.BRICK)


static func _terracotta(t: Town, p: Vector3, k: float) -> void:
	var M := t.M
	var c := Color(0.74, 0.40, 0.27)
	M.box(p, Vector3(15 * k, 1.0, 15 * k), c.darkened(0.1), Masonry.BRICK)
	M.solid(p, Vector3(15 * k, 1.0, 15 * k))
	var o := p + Vector3(0, 1.0, 0)
	var w := 11.0 * k
	M.box(o, Vector3(w - 0.4, 4.4, w - 0.4), c, Masonry.FRIEZE)
	for i in 3:
		M.arch(o + Vector3(-w / 2.0, 0, -w / 2.0 + i * w / 3.0), Vector3(0, 0, 1), Vector3(-1, 0, 0), w / 3.0, 4.4, 2.0, 1.9, 0.8, 1.0, c, Masonry.FRIEZE, DARK)
	M.bangla(o + Vector3(0, 4.4, 0), Vector2(w, w), 2.6, c, Masonry.BRICK)
	var b := o + Vector3(0, 6.2, 0)
	M.lathe(b, [Vector2(2.1 * k, 0), Vector2(2.1 * k, 2.6)], 8, c, Masonry.FRIEZE)
	M.bangla(b + Vector3(0, 2.6, 0), Vector2(4.2, 4.2) * k, 1.8, c.lightened(0.05), Masonry.BRICK)
	M.lathe(b + Vector3(0, 4.2, 0), [Vector2(0.1, 0), Vector2(0.45, 0.4), Vector2(0.12, 0.9), Vector2(0.0, 1.9)], 8, Color(0.88, 0.70, 0.32))
	for i in 3:
		M.box(p + Vector3(-7.5 * k - 0.2 - i * 0.36, 0, 0), Vector3(0.38, 0.76 - i * 0.25, 5.0), c, Masonry.BRICK)
	t.spots.temple = {at = p + Vector3(-7.5 * k - 3.0, 0, 0), face = -PI / 2.0}


## The tall white tower of an Orissa temple, with a stepped hall in front.
static func _deul(t: Town, p: Vector3, k: float) -> void:
	var M := t.M
	var c := Color(0.88, 0.80, 0.68)
	M.box(p, Vector3(18 * k, 0.9, 13 * k), c.darkened(0.15), Masonry.ASHLAR)
	M.solid(p, Vector3(18 * k, 0.9, 13 * k))
	var o := p + Vector3(4.2 * k, 0.9, 0)
	var rings: Array = []
	for i in 15:
		var y := i / 14.0
		rings.append(Vector2(3.9 * k * (1.0 - 0.45 * pow(y, 4.0) - 0.10 * y), 19.0 * k * y))
	M.lathe(o, rings, 20, c, Masonry.ASHLAR, 0.18)
	M.lathe(o + Vector3(0, 19.0 * k, 0), [Vector2(1.5, 0), Vector2(2.7, 0.5), Vector2(2.7, 1.1), Vector2(1.2, 1.7), Vector2(0.6, 2.2), Vector2(0.0, 3.4)], 20, c.darkened(0.06), Masonry.ASHLAR, 0.12)
	_flag(M, o + Vector3(0, 22.0 * k, 0), 2.6, Color(0.90, 0.30, 0.12), t.S.wood)
	var h := p + Vector3(-3.8 * k, 0.9, 0)
	M.box(h, Vector3(8.0 * k, 3.6, 8.0 * k), c, Masonry.FRIEZE)
	M.box(h + Vector3(-4.02 * k, 0, 0), Vector3(0.2, 2.6, 1.6), DARK)
	for i in 8:
		var w := (8.8 - i * 0.98) * k
		M.box(h + Vector3(0, 3.6 + i * 0.55, 0), Vector3(w, 0.42, w), c.darkened(0.04 * (i % 2)), Masonry.ASHLAR)
	M.lathe(h + Vector3(0, 8.0, 0), [Vector2(1.0, 0), Vector2(1.3, 0.5), Vector2(0.4, 1.1), Vector2(0.0, 1.9)], 14, c, Masonry.ASHLAR)
	t.spots.temple = {at = p + Vector3(-9.0 * k - 3.0, 0, 0), face = -PI / 2.0}


## A hall on posts, long enough to lose a clerk in.
static func _long_hall(t: Town, p: Vector3) -> void:
	var M := t.M
	var wood: Color = t.S.wood
	var o := p + Vector3(0, 0, 2.0)
	for x in 9:
		for z in 4:
			M.box(o + Vector3((x - 4) * 2.8, 0, (z - 1.5) * 3.6), Vector3(0.42, 5.6, 0.42), wood, Masonry.WOOD)
	M.box(o + Vector3(0, 1.4, 0), Vector3(24, 0.3, 12.4), wood.lightened(0.10), Masonry.WOOD)
	M.box(o + Vector3(0, 1.7, 2.6), Vector3(23, 3.4, 6.0), t.S.house[0], Masonry.THATCH)
	for s: float in [-1.0, 1.0]:
		M.box(o + Vector3(0, 2.4, s * 6.0), Vector3(24, 0.14, 0.14), wood, Masonry.WOOD)
	M.gable(o + Vector3(0, 5.4, 0), Vector2(25, 13), 5.6, THATCH, Masonry.THATCH, 1.2, 0.86)
	for i in 5:
		M.box(o + Vector3(0, 0, -6.6 - i * 0.4), Vector3(3.0, 1.4 - i * 0.27, 0.42), wood, Masonry.WOOD)
	M.solid(o, Vector3(24, 1.7, 12.4))


static func _dol(t: Town, p: Vector3, k: float) -> void:
	var M := t.M
	var c := Color(0.68, 0.34, 0.24)
	M.lathe(p, [Vector2(8.0 * k, 0), Vector2(8.0 * k, 0.8), Vector2(0, 0.8)], 8, c.darkened(0.15), Masonry.BRICK)
	M.solid(p, Vector3(13.0 * k, 0.8, 13.0 * k))
	var o := p + Vector3(1.0, 0.8, 0)
	M.lathe(o, [Vector2(4.6 * k, 0), Vector2(4.6 * k, 3.6), Vector2(5.0 * k, 3.8), Vector2(5.0 * k, 4.2)], 8, c, Masonry.FRIEZE)
	M.lathe(o + Vector3(0, 4.2, 0), [Vector2(4.4 * k, 0), Vector2(4.6 * k, 1.6), Vector2(4.2 * k, 3.6), Vector2(3.1 * k, 5.6), Vector2(1.6 * k, 7.0), Vector2(0.3, 7.6)], 16, c, Masonry.BRICK, 0.10)
	M.lathe(o + Vector3(0, 11.7, 0), [Vector2(0.2, 0), Vector2(0.75, 0.6), Vector2(0.25, 1.2), Vector2(0.5, 1.6), Vector2(0.12, 2.1), Vector2(0.0, 3.6)], 10, Color(0.90, 0.72, 0.30))
	var h := p + Vector3(-5.4 * k, 0.8, 0)
	M.box(h, Vector3(3.4, 2.8, 4.4), c, Masonry.BRICK)
	M.box(h + Vector3(-1.72, 0, 0), Vector3(0.2, 2.0, 1.2), DARK)
	M.bangla(h + Vector3(0, 2.8, 0), Vector2(4.4, 3.4), 1.4, c, Masonry.BRICK)
	t.spots.temple = {at = p + Vector3(-8.0 * k - 3.0, 0, 0), face = -PI / 2.0}


# --- The Franks ----------------------------------------------------------------

static func _church(t: Town, p: Vector3, k: float) -> void:
	var M := t.M
	var c := Color(0.95, 0.93, 0.88)
	var g := Color(0.80, 0.74, 0.62)
	var w := 13.0 * k
	var l := 20.0
	var h := 9.5 * k
	var o := p + Vector3(0, 0, 1.0)
	var f := o + Vector3(0, 0, -l / 2.0)
	M.box(o, Vector3(w, h, l), c)
	M.gable(o + Vector3(0, h, 0.4), Vector2(w, l), 3.4 * k, TILE, Masonry.TILES, 0.45, 1.0)
	for i in 5:
		for q: float in [-1.0, 1.0]:
			M.arch(o + Vector3(q * (w / 2.0 + 0.02), 2.4, -l / 2.0 + 2.4 + i * 3.6 + (1.1 if q > 0 else 0.0)), Vector3(0, 0, -q), Vector3(q, 0, 0), 1.1, h * 0.5, 0.75, h * 0.3, 0.5, 0.3, g, Masonry.PLASTER, DARK)
			M.box(o + Vector3(q * (w / 2.0 + 0.3), 0, -l / 2.0 + 0.6 + i * 3.6 + 3.2), Vector3(0.6, h * 0.8, 0.6), c.darkened(0.04))
	# The front
	M.arch(f + Vector3(2.0, 0, -0.25), Vector3(-1, 0, 0), Vector3(0, 0, -1), 4.0, 6.0 * k, 2.0, 2.9 * k, 1.0, 0.5, g, Masonry.ASHLAR, t.S.get("wood", DARK).darkened(0.3))
	M.lathe(f + Vector3(0, h * 0.80, -0.05), [Vector2(1.2, 0), Vector2(1.2, 0.1)], 14, g)
	M.box(f + Vector3(0, h * 0.70, -0.2), Vector3(1.6, 1.6, 0.3), DARK)
	for x: float in [-1.0, 1.0]:
		M.box(f + Vector3(x * w * 0.30, 0, -0.2), Vector3(0.6, h, 0.6), g, Masonry.ASHLAR)
	M.box(f + Vector3(0, h, -0.1), Vector3(w + 0.6, 0.45, 1.0), g, Masonry.ASHLAR)
	var y := h + 0.45
	for i in 4:
		M.box(f + Vector3(0, y, -0.1), Vector3(w * (0.62 - i * 0.14), 0.95 * k, 0.7), c)
		M.box(f + Vector3(0, y + 0.95 * k, -0.1), Vector3(w * (0.62 - i * 0.14) + 0.3, 0.16, 0.85), g, Masonry.ASHLAR)
		y += 0.95 * k + 0.16
	M.box(f + Vector3(0, y, -0.1), Vector3(0.2, 1.9, 0.2), g)
	M.box(f + Vector3(0, y + 1.1, -0.1), Vector3(1.1, 0.2, 0.2), g)
	for x: float in [-1.0, 1.0]:
		var b := f + Vector3(x * (w / 2.0 + 1.5 * k), 0, 1.5 * k)
		var s := 3.4 * k
		if k < 0.9 and x > 0.0:      # the English could only pay for one
			continue
		M.box(b, Vector3(s, h * 1.35, s), c)
		M.box(b + Vector3(0, h, 0), Vector3(s + 0.4, 0.3, s + 0.4), g, Masonry.ASHLAR)
		for n: Vector3 in [Vector3(0, 0, -1), Vector3(x, 0, 0), Vector3(0, 0, 1), Vector3(-x, 0, 0)]:
			var r := Vector3(n.z, 0, -n.x)
			M.arch(b + n * (s / 2.0 + 0.02) - r * 0.8 * k + Vector3(0, h * 1.06, 0), r, n, 1.6 * k, h * 0.26, 1.1 * k, h * 0.13, 0.5 * k, 0.5, g, Masonry.PLASTER, DARK)
		M.box(b + Vector3(0, h * 1.35, 0), Vector3(s + 0.5, 0.35, s + 0.5), g, Masonry.ASHLAR)
		M.lathe(b + Vector3(0, h * 1.35 + 0.35, 0), [Vector2(s * 0.62, 0), Vector2(s * 0.40, 1.5 * k), Vector2(0.05, 4.4 * k)], 8, TILE, Masonry.TILES)
		M.box(b + Vector3(0, h * 1.35 + 4.4 * k, 0), Vector3(0.12, 1.3, 0.12), g)
		M.solid(b, Vector3(s, h, s))
	M.solid(o, Vector3(w + 1.2, h, l))
	for i in 3:
		M.box(f + Vector3(0, 0, -0.9 - i * 0.4), Vector3(6.0, 0.42 - i * 0.14, 0.42), g, Masonry.ASHLAR)
	t.spots.church = {at = f + Vector3(0, 0, -3.5), face = PI}


static func _warehouse(t: Town, p: Vector3) -> void:
	var M := t.M
	var c := Color(0.90, 0.84, 0.72)
	for i in 2:
		var o := p + Vector3(1.0, 0, (i - 0.5) * 10.0)
		M.box(o, Vector3(16, 5.0, 8.0), c)
		M.gable(o + Vector3(0, 5.0, 0), Vector2(16, 8), 2.8, TILE, Masonry.TILES, 0.5, 0.92)
		M.arch(o + Vector3(-8.03, 0, -1.7), Vector3(0, 0, 1), Vector3(-1, 0, 0), 3.4, 4.4, 2.5, 2.5, 1.1, 0.5, t.S.trim, Masonry.PLASTER, t.S.wood)
		for k in 4:
			M.box(o + Vector3(-4.5 + k * 3.4, 3.2, -4.03 if i == 0 else 4.03), Vector3(1.0, 0.9, 0.12), DARK)
		M.solid(o, Vector3(16, 5.0, 8.0))
	for i in 7:         # barrels and crates
		var o := p + Vector3(-9.2 + (i % 2) * 0.9, 0, -4.5 + i * 1.0 + (1.0 if i > 3 else 0.0))
		if i % 3 == 2:
			M.box(o, Vector3(0.9, 0.8, 0.9), Color(0.56, 0.40, 0.24), Masonry.WOOD)
		else:
			M.lathe(o, [Vector2(0.28, 0), Vector2(0.38, 0.45), Vector2(0.28, 0.9), Vector2(0.0, 0.9)], 9, Color(0.46, 0.31, 0.19), Masonry.WOOD)
	t.spots.temple = {at = p + Vector3(-11.0, 0, 3.0), face = -PI / 2.0}


## A foreign trader's house among the others.
static func factory(t: Town, at: Vector3, s: Vector3, flag: Color) -> void:
	var M := t.M
	var c: Color = [Color(0.94, 0.92, 0.87), Color(0.90, 0.80, 0.58), Color(0.72, 0.80, 0.82)][t.rng.randi() % 3]
	var g := Color(0.96, 0.95, 0.91)
	var h := 6.4
	M.box(at, Vector3(s.x, h, s.z), c)
	M.solid(at, Vector3(s.x, h, s.z))
	M.gable(at + Vector3(0, h, 0), Vector2(s.x, s.z), minf(s.x, s.z) * 0.30, TILE, Masonry.TILES, 0.5, 0.7)
	for q: float in [-1.0, 1.0]:
		var n := Vector3(q, 0, 0)
		var o := at + n * (s.x / 2.0)
		M.box(o + n * 0.05 + Vector3(0, 3.1, 0), Vector3(0.3, 0.2, s.z), g)
		for i in int(s.z / 2.3):
			var z := -s.z / 2.0 + 1.2 + i * 2.3
			for f in 2:
				if f == 0 and i == int(s.z / 2.3) / 2:
					M.box(o + Vector3(0, 0, z), Vector3(0.24, 2.4, 1.3), Color(0.22, 0.36, 0.30), Masonry.WOOD)
					continue
				M.box(o + Vector3(0, 1.0 + f * 3.1, z), Vector3(0.14, 1.5, 0.95), g)
				M.box(o + Vector3(0, 1.1 + f * 3.1, z), Vector3(0.20, 1.3, 0.72), Color(0.20, 0.24, 0.26))
				for k: float in [-1.0, 1.0]:
					M.box(o + Vector3(q * 0.06, 1.05 + f * 3.1, z + k * 0.70), Vector3(0.12, 1.4, 0.42), Color(0.22, 0.38, 0.32), Masonry.WOOD)
	_flag(M, at + Vector3(0, h, s.z / 2.0 - 0.6), 6.0, flag, Color(0.40, 0.28, 0.18))


# --- Behind the palace gate ----------------------------------------------------

static func palace(t: Town, c: Vector3) -> void:
	var M := t.M
	var S := t.S
	var u := Vector3.UP
	if FarLandmarks.palace(t, c):
		return
	match S.palace:
		"tiers":           # a cliff of balconies
			for i in 4:
				var w := 34.0 - i * 6.5
				var h := 5.0
				var o := c + Vector3((i % 2) * 2.0 - 1.0, i * h, 1.0 + i * 0.9)
				M.box(o, Vector3(w, h, 8.0 - i), S.house[0])
				M.box(o + u * h, Vector3(w + 0.6, 0.25, 8.6 - i), S.trim)
				for k in int(w / 3.6):
					var at := o + Vector3(w / 2.0 - 1.9 - k * 3.6, 1.0, -(8.0 - i) / 2.0 - 0.02)
					if (k + i) % 2 == 0:
						t._jharokha(at, Vector3(-1, 0, 0), Vector3(0, 0, -1), S.house[0])
					else:
						M.arch(at + Vector3(0.6, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, -1), 1.2, 2.4, 0.75, 1.3, 0.4, 0.3, S.trim, Masonry.PLASTER, DARK)
				for q: float in [-1.0, 1.0]:
					M.chhatri(o + Vector3(q * (w / 2.0 - 1.4), h + 0.35, 0), 1.2, 1.9, S.trim, S.dome)
			M.solid(c + Vector3(0, 0, 1), Vector3(36, 20, 9))
		"arches":          # three huge arches in dark stone
			M.box(c + Vector3(0, 0, 2.6), Vector3(32, 13, 3.6), S.house[2])
			for i in 3:
				var w := [9.0, 12.0, 9.0][i] as float
				M.arch(c + Vector3([15.0, 6.0, -6.0][i], 0, -1.6), Vector3(-1, 0, 0), Vector3(0, 0, -1), w, 13.0, w * 0.74, 5.6, 4.6, 2.0, S.house[0], Masonry.PLASTER, Color(0.30, 0.22, 0.18), S.trim)
			M.merlons(c + Vector3(-15, 13, -1.6), c + Vector3(15, 13, -1.6), S.house[0], Masonry.PLASTER, 1.3)
			_bulb(M, c + Vector3(0, 13, 1.5), 3.4, S.dome)
			for q: float in [-1.0, 1.0]:
				_minar(M, c + Vector3(q * 15.6, 0, -1.4), 16.0, 0.95, S.house[0], S.dome)
			M.solid(c + Vector3(0, 0, 1), Vector3(33, 12, 6))
		"nayak":           # fat white pillars, scalloped arches and domes
			var w := Color(0.95, 0.90, 0.78)
			M.box(c, Vector3(32, 0.8, 9.0), w.darkened(0.1), Masonry.ASHLAR)
			M.quad(c + Vector3(-16, 0.8, 4.0), c + Vector3(16, 0.8, 4.0), c + Vector3(16, 9.5, 4.0), c + Vector3(-16, 9.5, 4.0), Vector3(0, 0, -1), Color(0.74, 0.40, 0.26))
			for i in 8:
				M.lathe(c + Vector3((i - 3.5) * 4.4, 0.8, -3.6), [Vector2(0.95, 0), Vector2(0.95, 0.5), Vector2(0.72, 0.7), Vector2(0.68, 5.0), Vector2(1.0, 5.4), Vector2(1.0, 5.8)], 14, w)
			for i in 7:
				M.arch(c + Vector3((i - 3) * 4.4 + 2.2, 5.6, -3.6), Vector3(-1, 0, 0), Vector3(0, 0, -1), 4.4, 4.0, 3.6, 0.6, 2.0, 0.7, w, Masonry.PLASTER, Color.TRANSPARENT, S.trim, 7)
			M.box(c + Vector3(0, 9.6, 0), Vector3(33, 0.6, 9.4), w)
			for i in 3:
				M.dome(c + Vector3((i - 1) * 10.0, 10.2, 0), 4.0 if i == 1 else 2.9, S.dome, 18, 0.85)
			M.solid(c, Vector3(32, 8, 9))
		"bangla":
			M.box(c, Vector3(28, 0.9, 9.0), S.trim, Masonry.ASHLAR)
			for i in 9:
				M.arch(c + Vector3(13.5 - i * 3.0, 0.9, -3.8), Vector3(-1, 0, 0), Vector3(0, 0, -1), 3.0, 4.6, 2.2, 2.3, 1.2, 0.4, S.trim, Masonry.PLASTER, Color.TRANSPARENT, Color.TRANSPARENT, 5)
			M.quad(c + Vector3(-13.5, 0.9, 3.8), c + Vector3(13.5, 0.9, 3.8), c + Vector3(13.5, 5.5, 3.8), c + Vector3(-13.5, 5.5, 3.8), Vector3(0, 0, -1), S.house[0], Masonry.FIGURES)
			M.bangla(c + Vector3(0, 5.5, 0), Vector2(28, 9.0), 3.6, S.house[2], Masonry.PLASTER)
			for q: float in [-1.0, 1.0]:
				M.chhatri(c + Vector3(q * 15.5, 5.0, -2.5), 1.3, 2.0, S.trim, S.dome)
				M.box(c + Vector3(q * 15.5, 0, -2.5), Vector3(3.0, 4.9, 3.0), S.house[0], Masonry.BRICK)
			M.solid(c, Vector3(30, 5, 9))
		"viceroy":
			var w := Color(0.94, 0.92, 0.87)
			M.box(c, Vector3(30, 9.6, 7.0), w)
			M.box(c + u * 4.7, Vector3(30.4, 0.3, 7.4), S.wall, Masonry.ASHLAR)
			for f in 2:
				for i in 9:
					var at := c + Vector3(14.6 - i * 3.24, 0.4 + f * 4.7, -3.52)
					M.arch(at, Vector3(-1, 0, 0), Vector3(0, 0, -1), 3.24, 4.2, 1.7 if f == 0 else 1.2, 2.3 if f == 0 else 2.1, 0.8 if f == 0 else 0.4, 0.7, w, Masonry.PLASTER, Color(0.20, 0.24, 0.26), S.wall)
			M.gable(c + u * 9.6, Vector2(30, 7), 3.0, TILE, Masonry.TILES, 0.6, 0.86)
			M.box(c + Vector3(0, 9.6, -3.4), Vector3(6.0, 2.6, 0.8), w)
			M.box(c + Vector3(0, 10.2, -3.9), Vector3(1.8, 1.7, 0.2), Color(0.72, 0.20, 0.16))
			_flag(M, c + Vector3(0, 12.2, -3.4), 5.0, Color(0.95, 0.94, 0.90), S.wood)
			M.solid(c, Vector3(30, 9, 7))
		_:                 # wada and timber: tiled or thatched halls on wooden posts
			var tile: bool = S.roof == "tile"
			var rc := TILE if tile else THATCH
			var code := Masonry.TILES if tile else Masonry.THATCH
			for i in 2:
				var w := 30.0 - i * 9.0
				var y := i * 4.6
				M.box(c + Vector3(0, y, 1.5), Vector3(w, 4.4, 5.0), S.house[i], Masonry.PLASTER if tile else Masonry.MUD)
				for k in int(w / 2.8) + 1:
					M.box(c + Vector3(-w / 2.0 + k * 2.8, y, -3.0), Vector3(0.36, 4.2, 0.36), S.wood, Masonry.WOOD)
				M.box(c + Vector3(0, y + 4.1, -3.0), Vector3(w + 0.6, 0.35, 0.4), S.wood, Masonry.WOOD)
				M.box(c + Vector3(0, y, -0.6), Vector3(w, 0.35, 5.4), S.wood.lightened(0.08), Masonry.WOOD)
				M.gable(c + Vector3(0, y + 4.4, 0), Vector2(w, 9.0), 2.0 if i == 0 else 4.0 * S.get("steep", 1.0), rc, code, 1.0, 0.9 if i == 0 else 0.7)
				for k in 5:
					M.box(c + Vector3((k - 2) * w / 5.4, y + 0.7, -1.02), Vector3(1.3, 2.4, 0.12), DARK if k == 2 else S.wood, Masonry.WOOD)
			_flag(M, c + Vector3(11, 5, -3.0), 8.0, {maratha = Color(0.93, 0.46, 0.10), malabar = Color(0.80, 0.16, 0.14), ahom = Color(0.90, 0.76, 0.30)}.get(S.kind, Color(0.86, 0.24, 0.14)), S.wood)
			M.solid(c, Vector3(30, 5, 8))
