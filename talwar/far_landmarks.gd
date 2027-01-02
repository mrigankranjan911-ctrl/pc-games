class_name FarLandmarks
## What stands in the cities at the edges of the map: Kathmandu's pagodas, Leh's palace and its chortens, Arakan's bell-shaped stupas, Kandy's white dagobas.

const GOLD := Color(0.90, 0.70, 0.28)
const WHITE := Color(0.95, 0.94, 0.90)
const FLAGS := [Color(0.20, 0.36, 0.72), Color(0.94, 0.94, 0.90), Color(0.78, 0.16, 0.14), Color(0.20, 0.55, 0.30), Color(0.92, 0.74, 0.20)]


static func build(t: Town, what: String, p: Vector3, k: float) -> bool:
	match what:
		"pagoda": pagoda(t, p, 3, k, 5)
		"pagoda2": pagoda(t, p, 2, k * 0.9, 2)
		"stupa": _stupa(t, p, 1.0, true)
		"dagoba": _stupa(t, p, 0.9, false)
		"bells": _bells(t, p)
		"ordination": _ordination(t, p)
		"chortens": _chortens(t, p)
		"gompa": _gompa(t, p, k)
		"tooth": _tooth(t, p)
		_: return false
	return true


static func square(t: Town, what: String, p: Vector3) -> bool:
	match what:
		"pagodas":      # a small temple, a great bell, and a king on a pillar
			pagoda(t, p + Vector3(0, 0, 0.6), 2, 0.36, 3, false)
			_king(t, p + Vector3(3.1, 0, -2.9))
			_bell(t, p + Vector3(-3.3, 0, -2.6))
		"chorten":
			_chorten(t.M, p, 1.35)
			flags(t, p + Vector3(0, 6.4, 0), p + Vector3(-7.5, 4.6, 3.2), 11)
			flags(t, p + Vector3(0, 6.4, 0), p + Vector3(7.5, 4.6, -3.2), 11)
			t.M.solid(p, Vector3(4.2, 3.0, 4.2))
		_: return false
	return true


static func palace(t: Town, c: Vector3) -> bool:
	match t.S.palace:
		"newar": _newar_palace(t, c)
		"leh": _leh_palace(t, c)
		"pyatthat": _pyatthat(t, c)
		_: return false
	return true


# --- Kathmandu -----------------------------------------------------------------

## Brick, carved wood, and roofs that go up in steps. steps: how high it stands.
static func pagoda(t: Town, p: Vector3, roofs: int, k: float, steps: int, real := true) -> void:
	var M := t.M
	var brick := Color(0.66, 0.34, 0.24)
	var wood := Color(0.30, 0.18, 0.11)
	var w := 13.5 * k
	for i in steps:
		var s := w - i * 1.05 * k
		M.box(p + Vector3(0, i * 0.75 * k, 0), Vector3(s, 0.75 * k, s), brick.darkened(0.06 * (i % 2)), Masonry.BRICK)
		M.box(p + Vector3(0, (i + 1) * 0.75 * k - 0.1 * k, 0), Vector3(s + 0.14, 0.12 * k, s + 0.14), Color(0.62, 0.56, 0.50), Masonry.ASHLAR)
	M.solid(p, Vector3(w, steps * 0.75 * k, w))
	for i in steps:      # the stair, on the side you come from
		M.box(p + Vector3(-w / 2.0 - 0.1 + i * 0.52 * k, i * 0.75 * k, 0), Vector3(1.0 * k, 0.74 * k, 2.6 * k), Color(0.58, 0.52, 0.47), Masonry.ASHLAR)
		for z: float in [-1.0, 1.0]:      # a pair of guardians to each step
			M.box(p + Vector3(-w / 2.0 + 0.2 + i * 0.52 * k, (i + 1) * 0.75 * k, z * 1.8 * k), Vector3(0.7, 0.9, 0.55) * k, Color(0.52, 0.48, 0.44), Masonry.ASHLAR)
			M.lathe(p + Vector3(-w / 2.0 + 0.05 + i * 0.52 * k, (i + 1) * 0.75 * k + 0.8 * k, z * 1.8 * k), [Vector2(0.18, 0) * k, Vector2(0.30, 0.18) * k, Vector2(0.24, 0.46) * k, Vector2(0.0, 0.56) * k], 8, Color(0.52, 0.48, 0.44), Masonry.ASHLAR)
	var y := steps * 0.75 * k
	var body := 5.6 * k
	for i in roofs:
		var h := (3.0 - i * 0.55) * k
		M.box(p + Vector3(0, y, 0), Vector3(body, h, body), brick, Masonry.BRICK)
		for q: Array in [[Vector3(-1, 0, 0), Vector3(0, 0, 1)], [Vector3(1, 0, 0), Vector3(0, 0, 1)], [Vector3(0, 0, -1), Vector3(1, 0, 0)], [Vector3(0, 0, 1), Vector3(1, 0, 0)]]:
			var n: Vector3 = q[0]
			var r: Vector3 = q[1]
			var at := p + n * (body / 2.0 + 0.04) + Vector3(0, y, 0)
			var deep := absf(n.x) > 0.5
			M.box(at, Vector3(0.14, h * 0.78, body * 0.34) if deep else Vector3(body * 0.34, h * 0.78, 0.14), wood, Masonry.CARVED)
			M.box(at + n * 0.03 + Vector3(0, 0.02, 0), Vector3(0.14, h * 0.62, body * 0.18) if deep else Vector3(body * 0.18, h * 0.62, 0.14), Landmarks.DARK if i == 0 else GOLD.darkened(0.3))
			for z: float in [-0.8, -0.27, 0.27, 0.8]:      # leaning struts under the eaves, each one carved
				var foot := at + r * (z * body / 2.0) + Vector3(0, h - 1.05 * k, 0)
				M.beam(foot, foot + n * 1.25 * k + Vector3(0, 1.0 * k, 0), 0.17 * k, wood.lightened(0.10 if z > 0 else 0.0))
		y += h
		var wide := body + (3.6 - i * 0.5) * k
		M.box(p + Vector3(0, y - 0.1 * k, 0), Vector3(wide, 0.16 * k, wide), wood, Masonry.WOOD)
		M.gable(p + Vector3(0, y, 0), Vector2(wide, wide), (1.9 - i * 0.1) * k, Landmarks.TILE if i < roofs - 1 or not real else GOLD, Masonry.TILES if i < roofs - 1 or not real else Masonry.METAL, 0.3 * k, 0.04)
		y += 1.05 * k
		body -= 1.25 * k
	M.lathe(p + Vector3(0, y + 0.75 * k, 0), [Vector2(0.42, 0) * k, Vector2(0.52, 0.3) * k, Vector2(0.20, 0.7) * k, Vector2(0.36, 0.95) * k, Vector2(0.10, 1.4) * k, Vector2(0.0, 2.3) * k], 10, GOLD, Masonry.METAL)
	if real:
		t.spots.temple = {at = p + Vector3(-w / 2.0 - 3.2, 0, 0), face = -PI / 2.0}


static func _king(t: Town, p: Vector3) -> void:
	var M := t.M
	M.box(p, Vector3(1.4, 0.5, 1.4), Color(0.60, 0.55, 0.50), Masonry.ASHLAR)
	M.lathe(p + Vector3(0, 0.5, 0), [Vector2(0.30, 0), Vector2(0.26, 4.4), Vector2(0.55, 4.7), Vector2(0.62, 5.0)], 8, Color(0.56, 0.51, 0.47), Masonry.ASHLAR)
	M.lathe(p + Vector3(0, 5.5, 0), [Vector2(0.55, 0), Vector2(0.50, 0.25), Vector2(0.26, 0.5), Vector2(0.30, 0.8), Vector2(0.14, 1.0), Vector2(0.20, 1.2), Vector2(0.0, 1.6)], 10, GOLD, Masonry.METAL)
	M.solid(p, Vector3(1.4, 5.0, 1.4))


static func _bell(t: Town, p: Vector3) -> void:
	var M := t.M
	for x: float in [-0.85, 0.85]:
		M.box(p + Vector3(x, 0, 0), Vector3(0.36, 2.9, 0.5), Color(0.58, 0.53, 0.48), Masonry.ASHLAR)
	M.box(p + Vector3(0, 2.8, 0), Vector3(2.5, 0.34, 0.6), Color(0.30, 0.18, 0.11), Masonry.WOOD)
	M.lathe(p + Vector3(0, 1.45, 0), [Vector2(0.56, 0), Vector2(0.44, 0.3), Vector2(0.38, 0.85), Vector2(0.14, 1.2), Vector2(0.0, 1.35)], 14, Color(0.56, 0.44, 0.24), Masonry.METAL)
	M.solid(p, Vector3(2.4, 3.0, 0.7))


static func _newar_palace(t: Town, c: Vector3) -> void:
	var M := t.M
	var brick := Color(0.62, 0.32, 0.23)
	var wood := Color(0.28, 0.17, 0.10)
	for i in 2:
		var w := 32.0 - i * 4.0
		var o := c + Vector3(0, i * 4.2, 1.2)
		M.box(o, Vector3(w, 4.2, 6.0), brick, Masonry.BRICK)
		M.box(o + Vector3(0, 4.05, 0), Vector3(w + 0.2, 0.2, 6.2), wood, Masonry.CARVED)
		for k in 9:
			var x := (k - 4) * w / 9.6
			if i == 0 and k == 4:      # the golden gate
				M.box(o + Vector3(0, 0, -3.1), Vector3(2.8, 3.9, 0.3), GOLD, Masonry.CARVED)
				M.box(o + Vector3(0, 0, -3.22), Vector3(1.4, 2.5, 0.2), Landmarks.DARK)
				continue
			M.box(o + Vector3(x, 1.0, -3.06), Vector3(2.1, 2.3, 0.2), wood, Masonry.CARVED)
			M.box(o + Vector3(x, 1.35, -3.14), Vector3(1.1, 1.5, 0.14), wood.darkened(0.4), Masonry.JALI)
	M.gable(c + Vector3(0, 8.5, 1.2), Vector2(28.5, 6.4), 2.6, Landmarks.TILE, Masonry.TILES, 1.3, 0.86)
	for q: Array in [[-11.0, 3, 0.52], [11.0, 2, 0.5]]:      # towers on the roof
		pagoda(t, c + Vector3(q[0], 8.4, 1.0), q[1], q[2], 1, false)
	M.solid(c + Vector3(0, 0, 1.2), Vector3(32, 9, 6))


# --- Stupas --------------------------------------------------------------------

static func _stupa(t: Town, p: Vector3, k: float, eyes: bool) -> void:
	var M := t.M
	var o := p + Vector3(0, 0, 1.0)
	for i in 3:
		var s := (19.0 - i * 2.6) * k
		M.box(o + Vector3(0, i * 0.8 * k, 0), Vector3(s, 0.8 * k, s), WHITE.darkened(0.05 * (i % 2)), Masonry.PLASTER)
	M.solid(o, Vector3(19.0 * k, 2.4 * k, 19.0 * k))
	var y := 2.4 * k
	var rings: Array = []
	for i in 9:
		var a := PI / 2.0 * i / 8.0
		rings.append(Vector2(cos(a) * 6.0 * k, sin(a) * 4.9 * k))
	M.lathe(o + Vector3(0, y, 0), [Vector2(6.4 * k, 0), Vector2(6.4 * k, 0.5 * k)], 24, WHITE)
	M.lathe(o + Vector3(0, y + 0.5 * k, 0), rings, 24, WHITE)
	if eyes:      # the saffron they throw over it at festivals
		M.lathe(o + Vector3(0, y + 2.6 * k, 0), [Vector2(5.47 * k, 0), Vector2(5.1 * k, 0.7 * k)], 24, Color(0.94, 0.78, 0.36))
	y += 5.1 * k
	M.box(o + Vector3(0, y, 0), Vector3(2.3, 1.8, 2.3) * k, GOLD if eyes else WHITE, Masonry.METAL if eyes else Masonry.PLASTER)
	if eyes:
		for n: Vector3 in [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]:
			var r := Vector3(n.z, 0, n.x)
			var at := o + n * 1.17 * k + Vector3(0, y + 0.95 * k, 0)
			for q: float in [-1.0, 1.0]:
				var m := at + r * q * 0.52 * k
				M.quad(m - r * 0.36 * k, m + Vector3(0, 0.17 * k, 0), m + r * 0.36 * k, m - Vector3(0, 0.13 * k, 0), n, Color(0.97, 0.96, 0.94), Masonry.PLAIN)
				M.quad(m - r * 0.13 * k + n * 0.01, m + Vector3(0, 0.15 * k, 0) + n * 0.01, m + r * 0.13 * k + n * 0.01, m - Vector3(0, 0.11 * k, 0) + n * 0.01, n, Color(0.10, 0.20, 0.50), Masonry.PLAIN)
				M.quad(m - r * 0.44 * k + Vector3(0, 0.26 * k, 0), m + Vector3(0, 0.42 * k, 0), m + r * 0.44 * k + Vector3(0, 0.26 * k, 0), m + Vector3(0, 0.33 * k, 0), n, Color(0.10, 0.07, 0.06), Masonry.PLAIN)
			M.quad(at + Vector3(-0.05, -0.1, 0) * k, at + Vector3(0.05, -0.1, 0) * k, at + Vector3(0.05, -0.5, 0) * k, at + Vector3(-0.05, -0.5, 0) * k, n, Color(0.66, 0.16, 0.10), Masonry.PLAIN)
	y += 1.8 * k
	for i in 9 if eyes else 6:
		var r := (1.15 - i * (0.11 if eyes else 0.16)) * k
		M.lathe(o + Vector3(0, y, 0), [Vector2(r, 0), Vector2(r * 1.04, 0.16 * k), Vector2(r * 0.86, 0.34 * k)], 12, GOLD if eyes else WHITE, Masonry.METAL if eyes else Masonry.PLASTER)
		y += 0.36 * k
	M.lathe(o + Vector3(0, y, 0), [Vector2(0.5, 0) * k, Vector2(0.62, 0.24) * k, Vector2(0.14, 0.6) * k, Vector2(0.0, 1.9) * k], 10, GOLD, Masonry.METAL)
	if eyes:
		for a: float in [0.6, 2.2, 3.8, 5.3]:
			flags(t, o + Vector3(0, y + 0.4, 0), o + Vector3(cos(a) * 11.0 * k, 2.6, sin(a) * 11.0 * k), 15)
	if not t.spots.has("temple"):
		t.spots.temple = {at = p + Vector3(-9.5 * k - 2.4, 0, 1.0), face = -PI / 2.0}


## A string of prayer flags.
static func flags(t: Town, a: Vector3, b: Vector3, n: int) -> void:
	var M := t.M
	var r := b - a
	var side := Vector3(-r.z, 0, r.x).normalized()
	var flat := Vector3(r.x, 0, r.z).normalized()
	var last := a
	for i in range(1, n + 1):
		var f := float(i) / n
		var p := a.lerp(b, f) - Vector3(0, sin(f * PI) * r.length() * 0.07, 0)
		M.beam(last, p, 0.025, Color(0.30, 0.26, 0.22), Masonry.PLAIN)
		var m := last.lerp(p, 0.5)
		var sway := side * 0.10 * (1.0 if i % 2 else -1.0)
		M.quad(m - flat * 0.24, m + flat * 0.24, m + flat * 0.24 - Vector3(0, 0.44, 0) + sway, m - flat * 0.24 - Vector3(0, 0.44, 0) + sway, side, FLAGS[i % 5], Masonry.CLOTH)
		M.quad(m + flat * 0.24, m - flat * 0.24, m - flat * 0.24 - Vector3(0, 0.44, 0) + sway, m + flat * 0.24 - Vector3(0, 0.44, 0) + sway, -side, FLAGS[i % 5], Masonry.CLOTH)
		last = p


static func _chorten(M: Masonry, p: Vector3, k: float) -> void:
	for i in 4:
		var s := (2.6 - i * 0.42) * k
		M.box(p + Vector3(0, (0 if i == 0 else 0.7 + (i - 1) * 0.28) * k, 0), Vector3(s, 0.7 * k if i == 0 else 0.28 * k, s), WHITE)
	M.lathe(p + Vector3(0, 1.54 * k, 0), [Vector2(0.62, 0) * k, Vector2(0.86, 0.75) * k, Vector2(0.72, 1.15) * k, Vector2(0.24, 1.32) * k], 14, WHITE)
	M.lathe(p + Vector3(0, 2.86 * k, 0), [Vector2(0.26, 0) * k, Vector2(0.06, 1.2) * k], 8, Color(0.74, 0.28, 0.16))
	M.lathe(p + Vector3(0, 4.02 * k, 0), [Vector2(0.26, 0) * k, Vector2(0.22, 0.1) * k, Vector2(0.08, 0.14) * k, Vector2(0.12, 0.3) * k, Vector2(0.0, 0.52) * k], 10, GOLD, Masonry.METAL)
	M.box(p + Vector3(0, 0.26 * k, 0), Vector3(2.64, 0.10, 2.64) * k, Color(0.66, 0.24, 0.16))


## A row of them, as you see by every road in Ladakh, and a long wall of stones with prayers cut into them.
static func _chortens(t: Town, p: Vector3) -> void:
	for i in 5:
		_chorten(t.M, p + Vector3((i - 2) * 4.1, 0, 4.0), 1.25 if i == 2 else 1.0)
	t.M.solid(p + Vector3(0, 0, 4.0), Vector3(20, 3, 3))
	t._long_box(p + Vector3(0, 0, -3.0), Vector3(17, 1.1, 2.2), Color(0.58, 0.53, 0.48), Masonry.ASHLAR)
	t.M.solid(p + Vector3(0, 0, -3.0), Vector3(17, 1.1, 2.2))
	var r := RandomNumberGenerator.new()
	r.seed = 5
	for i in 30:
		t.M.box(p + Vector3(r.randf_range(-8, 8), 1.08, -3.0 + r.randf_range(-0.8, 0.8)), Vector3(r.randf_range(0.4, 0.8), 0.14, r.randf_range(0.3, 0.6)), Color(0.66, 0.60, 0.54).darkened(r.randf() * 0.25), Masonry.ASHLAR)
	flags(t, p + Vector3(-9.0, 5.4, 4.0), p + Vector3(9.0, 5.4, 4.0), 24)
	for q: float in [-9.0, 9.0]:
		t.M.box(p + Vector3(q, 0, 4.0), Vector3(0.14, 5.5, 0.14), Color(0.36, 0.24, 0.15), Masonry.WOOD)


## Walls that lean in, black-edged windows, a red band under the roof.
static func _leaning(t: Town, p: Vector3, s: Vector3, floors: int, windows: int, col: Color, band := true) -> void:
	var M := t.M
	var h := s.y / floors
	for i in floors:
		var w := s.x * (1.0 - 0.018 * i)
		var d := s.z * (1.0 - 0.028 * i)
		var o := p + Vector3(0, i * h, 0)
		M.box(o, Vector3(w, h, d), col.darkened(0.03 * (i % 2)))
		for n: Array in [[Vector3(0, 0, -1), Vector3(1, 0, 0), w, d, windows], [Vector3(0, 0, 1), Vector3(1, 0, 0), w, d, windows], [Vector3(1, 0, 0), Vector3(0, 0, 1), d, w, maxi(1, int(windows * s.z / s.x))], [Vector3(-1, 0, 0), Vector3(0, 0, 1), d, w, maxi(1, int(windows * s.z / s.x))]]:
			var side: bool = absf(n[0].x) > 0.5
			for k in int(n[4]):
				var at: Vector3 = o + n[0] * (n[3] / 2.0 + 0.02) + n[1] * ((k + 0.5) / n[4] - 0.5) * (n[2] - 0.8) + Vector3(0, h * 0.28, 0)
				M.box(at, Vector3(0.10, h * 0.56, 1.0) if side else Vector3(1.0, h * 0.56, 0.10), Color(0.13, 0.10, 0.09))
				M.box(at + n[0] * 0.03 + Vector3(0, 0.10, 0), Vector3(0.10, h * 0.42, 0.62) if side else Vector3(0.62, h * 0.42, 0.10), Color(0.36, 0.20, 0.13), Masonry.WOOD)
				M.box(at + n[0] * 0.10 + Vector3(0, h * 0.57, 0), Vector3(0.34, 0.12, 1.2) if side else Vector3(1.2, 0.12, 0.34), Color(0.58, 0.22, 0.14), Masonry.WOOD)
	if band:
		var top := p + Vector3(0, s.y, 0)
		var w2 := s.x * (1.0 - 0.018 * (floors - 1)) + 0.14
		var d2 := s.z * (1.0 - 0.028 * (floors - 1)) + 0.14
		M.box(top - Vector3(0, 0.55, 0), Vector3(w2, 0.55, d2), Color(0.44, 0.15, 0.12), Masonry.THATCH)
		M.box(top, Vector3(w2 + 0.2, 0.16, d2 + 0.2), Color(0.90, 0.87, 0.80))


static func _leh_palace(t: Town, c: Vector3) -> void:
	var M := t.M
	var mud := Color(0.78, 0.68, 0.55)
	# it stands on the rock, and it's the same colour as the rock
	for i in 5:
		M.box(c + Vector3((i % 2) * 1.6 - 0.8, i * 1.1, 2.6 + i * 0.5), Vector3(42.0 - i * 2.6, 1.15, 14.0 - i * 1.4), Color(0.56, 0.48, 0.39).lightened(0.04 * (i % 3)), Masonry.EARTH)
	_leaning(t, c + Vector3(0, 5.4, 4.2), Vector3(30, 9.0, 8.0), 3, 11, mud, false)
	_leaning(t, c + Vector3(2.0, 14.4, 4.6), Vector3(24, 8.4, 7.0), 3, 9, mud.lightened(0.04), false)
	_leaning(t, c + Vector3(3.5, 22.8, 5.0), Vector3(16, 7.6, 6.0), 3, 6, mud.lightened(0.08))
	_leaning(t, c + Vector3(-9.5, 14.4, 4.8), Vector3(7.0, 4.6, 6.0), 2, 3, WHITE)
	for x: float in [-4.0, 11.0]:
		M.lathe(c + Vector3(x, 30.5, 5.0), [Vector2(0.4, 0), Vector2(0.5, 0.9), Vector2(0.2, 1.3), Vector2(0.0, 2.0)], 10, GOLD, Masonry.METAL)
	for k in 3:      # balconies on the south
		M.box(c + Vector3(-7.0 + k * 7.5, 11.0, -0.2), Vector3(3.0, 0.2, 1.5), Color(0.34, 0.20, 0.12), Masonry.WOOD)
		M.box(c + Vector3(-7.0 + k * 7.5, 11.2, -0.85), Vector3(3.0, 0.8, 0.1), Color(0.42, 0.24, 0.14), Masonry.JALI)
	flags(t, c + Vector3(-4, 31.5, 5.0), c + Vector3(-20, 9.0, -2.0), 26)
	flags(t, c + Vector3(11, 31.5, 5.0), c + Vector3(20, 9.0, -2.0), 26)
	M.solid(c + Vector3(0, 0, 2.6), Vector3(42, 20, 14))


static func _gompa(t: Town, p: Vector3, k: float) -> void:
	var M := t.M
	M.box(p, Vector3(15, 1.0, 13), Color(0.62, 0.55, 0.46), Masonry.ASHLAR)
	M.solid(p, Vector3(15, 1.0, 13))
	_leaning(t, p + Vector3(1.0, 1.0, 0), Vector3(11.0, 6.4, 9.0), 2, 4, WHITE)
	_leaning(t, p + Vector3(2.6, 7.5, 0), Vector3(5.6, 3.0, 5.6), 1, 2, Color(0.60, 0.20, 0.15))
	M.gable(p + Vector3(2.6, 10.6, 0), Vector2(5.6, 5.6), 1.4, GOLD, Masonry.METAL, 0.6, 0.3)
	for z: float in [-1.5, 1.5]:
		M.box(p + Vector3(-5.4, 1.0, z * 1.5), Vector3(0.36, 3.2, 0.36), Color(0.62, 0.18, 0.12), Masonry.WOOD)
		M.lathe(p + Vector3(-6.4, 1.0, z * 2.3), [Vector2(0.3, 0), Vector2(0.44, 0.1), Vector2(0.44, 1.0), Vector2(0.3, 1.1)], 12, GOLD, Masonry.CARVED)      # prayer wheels
	M.box(p + Vector3(-5.0, 4.2, 0), Vector3(1.6, 0.4, 6.0), Color(0.34, 0.42, 0.50), Masonry.CARVED)
	M.box(p + Vector3(-4.56, 1.0, 0), Vector3(0.12, 2.5, 1.7), Landmarks.DARK)
	for i in 3:
		M.box(p + Vector3(-7.7 - i * 0.36, 0, 0), Vector3(0.38, 0.76 - i * 0.25, 4.0), Color(0.62, 0.55, 0.46), Masonry.ASHLAR)
	t.spots.temple = {at = p + Vector3(-10.4, 0, 0), face = -PI / 2.0}


# --- Arakan --------------------------------------------------------------------

static func _bellstupa(M: Masonry, p: Vector3, r: float, c: Color) -> void:
	M.lathe(p, [Vector2(r * 1.25, 0), Vector2(r * 1.25, r * 0.3), Vector2(r * 1.1, r * 0.34), Vector2(r * 1.1, r * 0.6), Vector2(r, r * 0.64), Vector2(r * 0.94, r * 1.0), Vector2(r * 0.80, r * 1.5), Vector2(r * 0.46, r * 1.95), Vector2(r * 0.34, r * 2.1),
		Vector2(r * 0.40, r * 2.2), Vector2(r * 0.24, r * 2.5), Vector2(r * 0.28, r * 2.6), Vector2(r * 0.14, r * 3.0), Vector2(0.0, r * 3.7)], 16, c, Masonry.ASHLAR)


## Shittaung: a stone hill with a hundred bells on it.
static func _bells(t: Town, p: Vector3) -> void:
	var M := t.M
	var c := Color(0.46, 0.43, 0.38)
	var o := p + Vector3(0, 0, 1.5)
	for i in 3:
		var w := 22.0 - i * 5.0
		var d := 17.0 - i * 4.0
		M.box(o + Vector3(0, i * 2.3, 0), Vector3(w, 2.3, d), c.lightened(0.03 * i), Masonry.ASHLAR)
		M.box(o + Vector3(0, i * 2.3 + 2.1, 0), Vector3(w + 0.3, 0.24, d + 0.3), c.lightened(0.10), Masonry.CARVED)
		if i < 2:
			for s: float in [-1.0, 1.0]:
				for k in 6 - i:
					_bellstupa(M, o + Vector3(((k + 0.5) / (6 - i) - 0.5) * (w - 1.6), (i + 1) * 2.3, s * (d / 2.0 - 1.0)), 0.72, c.lightened(0.06))
				for k in 3 - i:
					_bellstupa(M, o + Vector3(s * (w / 2.0 - 1.1), (i + 1) * 2.3, ((k + 0.5) / (3 - i) - 0.5) * (d - 5.0)), 0.72, c.lightened(0.06))
	_bellstupa(M, o + Vector3(0, 6.9, 0), 3.0, c.lightened(0.08))
	M.lathe(o + Vector3(0, 6.9 + 10.6, 0), [Vector2(0.4, 0), Vector2(0.3, 0.3), Vector2(0.0, 1.4)], 10, GOLD, Masonry.METAL)
	for x: float in [-4.6, 4.6]:
		_bellstupa(M, o + Vector3(x, 6.9, 0), 1.3, c.lightened(0.06))
	M.box(o + Vector3(0, 0, -8.6), Vector3(4.0, 3.4, 0.9), c.lightened(0.12), Masonry.CARVED)
	M.box(o + Vector3(0, 0, -9.08), Vector3(1.7, 2.3, 0.1), Landmarks.DARK)
	M.solid(o, Vector3(22, 5, 18))
	t.spots.temple = {at = o + Vector3(0, 0, -11.6), face = 0.0}


static func _ordination(t: Town, p: Vector3) -> void:
	var M := t.M
	var c := Color(0.50, 0.46, 0.41)
	M.box(p, Vector3(14, 0.9, 14), c, Masonry.ASHLAR)
	M.solid(p, Vector3(14, 0.9, 14))
	M.lathe(p + Vector3(0, 0.9, 0), [Vector2(6.0, 0), Vector2(6.0, 2.0), Vector2(5.4, 2.3), Vector2(4.8, 3.4), Vector2(3.0, 4.5), Vector2(2.2, 4.8)], 8, c.lightened(0.05), Masonry.ASHLAR)
	_bellstupa(M, p + Vector3(0, 5.6, 0), 1.9, c.lightened(0.10))
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0
		_bellstupa(M, p + Vector3(cos(a) * 5.0, 3.0, sin(a) * 5.0), 0.55, c.lightened(0.08))
	M.box(p + Vector3(-5.9, 0.9, 0), Vector3(1.6, 2.7, 2.4), c.lightened(0.12), Masonry.CARVED)
	M.box(p + Vector3(-6.72, 0.9, 0), Vector3(0.1, 1.9, 1.2), Landmarks.DARK)


## A teak hall with a spire of seven roofs, every edge of it gilded.
static func _pyatthat(t: Town, c: Vector3) -> void:
	var M := t.M
	var teak := Color(0.36, 0.20, 0.12)
	var red := Color(0.56, 0.17, 0.12)
	M.box(c + Vector3(0, 0, 0.6), Vector3(32, 1.4, 10), Color(0.52, 0.48, 0.42), Masonry.ASHLAR)
	for i in 12:
		for z: float in [-3.4, 0.4]:
			M.lathe(c + Vector3((i - 5.5) * 2.7, 1.4, z), [Vector2(0.30, 0), Vector2(0.26, 4.2)], 10, red, Masonry.WOOD)
	M.box(c + Vector3(0, 1.4, 3.0), Vector3(30, 4.0, 4.4), teak, Masonry.CARVED)
	M.gable(c + Vector3(0, 5.4, 0.8), Vector2(31, 9.4), 2.4, Landmarks.TILE.darkened(0.15), Masonry.TILES, 0.9, 0.92)
	M.gable(c + Vector3(0, 7.2, 0.8), Vector2(22, 6.4), 2.3, Landmarks.TILE.darkened(0.15), Masonry.TILES, 0.8, 0.9)
	var y := 9.0
	for i in 6:
		var w := 6.0 - i * 0.85
		M.box(c + Vector3(0, y, 0.8), Vector3(w * 0.72, 0.9, w * 0.72), red, Masonry.CARVED)
		M.gable(c + Vector3(0, y + 0.9, 0.8), Vector2(w, w), w * 0.20, Landmarks.TILE.darkened(0.2), Masonry.TILES, 0.25, 0.1)
		for x: float in [-1.0, 1.0]:
			for z: float in [-1.0, 1.0]:
				M.lathe(c + Vector3(x * (w / 2.0 + 0.2), y + 0.85, 0.8 + z * (w / 2.0 + 0.2)), [Vector2(0.10, 0), Vector2(0.14, 0.2), Vector2(0.0, 0.8)], 6, GOLD, Masonry.METAL)
		y += 1.55
	M.lathe(c + Vector3(0, y, 0.8), [Vector2(0.4, 0), Vector2(0.5, 0.4), Vector2(0.14, 1.0), Vector2(0.0, 3.0)], 10, GOLD, Masonry.METAL)
	for q: float in [-1.0, 1.0]:
		M.lathe(c + Vector3(q * 15.5, 9.2, 0.8), [Vector2(0.14, 0), Vector2(0.2, 0.3), Vector2(0.0, 1.5)], 8, GOLD, Masonry.METAL)
	M.solid(c + Vector3(0, 0, 0.6), Vector3(32, 6, 10))


# --- Kandy ----------------------------------------------------------------------

## The Temple of the Tooth, behind its wall of white clouds.
static func _tooth(t: Town, p: Vector3) -> void:
	var M := t.M
	M.box(p, Vector3(17, 1.1, 15), Color(0.64, 0.58, 0.52), Masonry.ASHLAR)
	M.solid(p, Vector3(17, 1.1, 15))
	for i in 9:      # the top of the wall goes up and down like water
		var z := (i - 4) * 1.7
		if i == 4:
			continue
		M.box(p + Vector3(-8.2, 1.1, z), Vector3(0.4, 1.0, 1.7), WHITE)
		M.lathe(p + Vector3(-8.2, 2.1, z), [Vector2(0.62, 0), Vector2(0.42, 0.4), Vector2(0.0, 0.62)], 10, WHITE)
	M.box(p + Vector3(1.8, 1.1, 0), Vector3(10.5, 4.2, 11), WHITE)
	for i in 6:
		M.box(p + Vector3(-4.6, 1.1, (i - 2.5) * 2.1), Vector3(0.34, 3.3, 0.34), Color(0.44, 0.27, 0.16), Masonry.CARVED)
	for i in 5:
		M.box(p + Vector3(-3.48, 1.9, (i - 2) * 2.2), Vector3(0.1, 1.9, 1.0), Landmarks.DARK if i == 2 else Color(0.60, 0.22, 0.14), Masonry.CARVED)
	M.gable(p + Vector3(1.0, 5.2, 0), Vector2(13, 12), 2.5, Landmarks.TILE, Masonry.TILES, 0.9, 0.4)
	M.box(p + Vector3(1.8, 6.6, 0), Vector3(5.0, 2.2, 5.0), WHITE)
	M.gable(p + Vector3(1.8, 8.8, 0), Vector2(5.4, 5.4), 2.6, GOLD, Masonry.METAL, 0.9, 0.08)
	M.lathe(p + Vector3(1.8, 11.4, 0), [Vector2(0.3, 0), Vector2(0.4, 0.3), Vector2(0.1, 0.7), Vector2(0.0, 1.6)], 8, GOLD, Masonry.METAL)
	M.lathe(p + Vector3(-5.6, 1.1, -5.6), [Vector2(1.9, 0), Vector2(1.9, 3.8)], 8, WHITE)      # the eight-sided room
	M.lathe(p + Vector3(-5.6, 4.9, -5.6), [Vector2(2.9, 0), Vector2(1.2, 1.7), Vector2(0.0, 2.9)], 8, Landmarks.TILE, Masonry.TILES)
	for i in 3:
		M.box(p + Vector3(-8.7 - i * 0.36, 0, 0), Vector3(0.38, 0.84 - i * 0.28, 3.0), Color(0.64, 0.58, 0.52), Masonry.ASHLAR)
	t.spots.temple = {at = p + Vector3(-11.4, 0, 0), face = -PI / 2.0}
