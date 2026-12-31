class_name Tents
extends Town
## Your camp for the night: your own tent, a ring of carpets round the big fire for the people you ride with,
## the men's tents and fires, the cook, the barber and the horse lines. It grows with your warband.

var men := 6
var pals := 0                       ## companions and family who want a place by the fire
var tint := Color("a3301f")
var seats: Array = []               ## by the big fire: {at, face}
var mates: Array = []               ## by the men's fires
var fires: Array = []
var food: Array = []                ## what's in the sacks, so that it can stand by the cook
var night: OmniLight3D

const DUSK := {plains = [Color(0.17, 0.21, 0.42), Color(0.88, 0.60, 0.46)], mountain = [Color(0.15, 0.22, 0.44), Color(0.86, 0.60, 0.56)], delta = [Color(0.20, 0.28, 0.42), Color(0.88, 0.62, 0.46)]}
const CANVAS := [Color(0.84, 0.76, 0.62), Color(0.76, 0.66, 0.50), Color(0.88, 0.82, 0.70), Color(0.70, 0.62, 0.50)]


func _ready() -> void:
	rng.seed = seed_
	is_city = false
	S = Landmarks.style(id)
	if S.is_empty():
		S = STYLES[STYLE_OF.get(land, "mughal")].duplicate()
		S.merge({kind = "mughal", rise = 1.0, cusps = 5, roof = "flat"})
	half = Vector2(21, 21)
	field = Field.new()
	field.land = land
	field.seed_ = seed_
	field.place = "hamlet"
	field.dusk = DUSK.get(land, DUSK.plains)
	add_child(field)
	start = Vector3(0, 0, -12.5)
	_mine(Vector3(0, 0, 11.5))
	_ring()
	_lines()
	_cook(Vector3(-10.0, 0, -2.5))
	_barber(Vector3(9.2, 0, 2.0))
	_horse_lines(Vector3(12.5, 0, -11.0))
	_cart(Vector3(-9.0, 0, -11.5), 0.5)
	if men > 25:
		_cart(Vector3(-13.0, 0, -9.0), 1.2)
	M.meshes(self)
	for f in fires:
		_flame(f[0], f[1])
	_lights()


# --- Tents -------------------------------------------------------------------

func _rope(a: Vector3, b: Vector3) -> void:
	var side := (b - a).cross(Vector3.UP).normalized() * 0.012
	M.quad(a - side, a + side, b + side, b - side, Vector3.UP, Color(0.62, 0.52, 0.36), Masonry.PLAIN)


## A soldier's ridge tent, open at the front (-z before turning).
func _ridge(at: Vector3, angle: float, w := 1.25, l := 1.7, h := 1.9) -> void:
	M.place(at, angle)
	var c: Color = pick(CANVAS)
	var u := Vector3.UP
	for q: float in [-1.0, 1.0]:
		var n := Vector3(q * h, w, 0).normalized()
		var top := func(z: float) -> Vector3: return Vector3(0, h, z)
		for i in 4:      # the cloth sags between its ropes
			var z0 := lerpf(-l, l, i / 4.0)
			var z1 := lerpf(-l, l, (i + 1) / 4.0)
			var mid0 := Vector3(q * w * 0.5, h * 0.5 - 0.06 * sin(i / 4.0 * PI), z0)
			var mid1 := Vector3(q * w * 0.5, h * 0.5 - 0.06 * sin((i + 1) / 4.0 * PI), z1)
			M.quad(mid0, mid1, top.call(z1), top.call(z0), n, c, Masonry.CLOTH)
			M.quad(Vector3(q * w, 0.12, z0), Vector3(q * w, 0.12, z1), mid1, mid0, n, c.darkened(0.04), Masonry.CLOTH)
		M.quad(Vector3(q * w, 0.0, -l), Vector3(q * w, 0.0, l), Vector3(q * w, 0.13, l), Vector3(q * w, 0.13, -l), Vector3(q, 0.1, 0), c.darkened(0.25), Masonry.CLOTH)
		M.quad(Vector3(q * w, 0, l), Vector3(0, 0, l), Vector3(0, h, l), Vector3(q * w * 0.02, h, l), Vector3(0, 0, 1), c.darkened(0.08), Masonry.CLOTH)
		# the door flaps, thrown back
		M.quad(Vector3(q * w, 0.0, -l), Vector3(q * (w + 0.35), 0.0, -l - 0.5), Vector3(q * (w * 0.62 + 0.2), h * 0.42, -l - 0.32), Vector3(q * w * 0.5, h * 0.5, -l), Vector3(q * 0.5, 0.4, -1), c.lightened(0.05), Masonry.CLOTH)
		for z: float in [-l, 0.0, l]:
			_rope(Vector3(q * w * 0.8, h * 0.2, z), Vector3(q * (w + 0.85), 0.02, z * 1.12))
			M.box(Vector3(q * (w + 0.85), 0, z * 1.12), Vector3(0.05, 0.16, 0.05), S.wood, Masonry.WOOD)
	for z: float in [-l, l]:
		M.box(Vector3(0, 0, z), Vector3(0.07, h + 0.14, 0.07), S.wood, Masonry.WOOD)
	_rope(Vector3(0, h, -l), Vector3(0, 0.02, -l - 1.6))
	M.quad(Vector3(-w * 0.8, 0.03, -l + 0.2), Vector3(w * 0.8, 0.03, -l + 0.2), Vector3(w * 0.8, 0.03, l - 0.2), Vector3(-w * 0.8, 0.03, l - 0.2), u, Color(pick(CLOTHS)).darkened(0.35), Masonry.CLOTH)
	M.solid(Vector3.ZERO, Vector3(w * 2.0, 1.8, l * 2.0))
	M.place(Vector3.ZERO)


## Your own: a pavilion with a scalloped edge, open towards the fire.
func _mine(at: Vector3) -> void:
	M.place(at)
	var u := Vector3.UP
	var gold := Color(0.90, 0.68, 0.30)
	var cream := Color(0.93, 0.87, 0.74)
	var W := 3.4
	var L := 2.8
	var H := 2.7
	var peak := 4.4
	for q: float in [-1.0, 1.0]:      # striped walls
		for i in 7:
			var z0 := lerpf(-L, L, i / 7.0)
			var z1 := lerpf(-L, L, (i + 1) / 7.0)
			M.quad(Vector3(q * W, 0, z0), Vector3(q * W, 0, z1), Vector3(q * W, H, z1), Vector3(q * W, H, z0), Vector3(q, 0, 0), tint if i % 2 else cream, Masonry.CLOTH)
	for i in 8:
		var x0 := lerpf(-W, W, i / 8.0)
		var x1 := lerpf(-W, W, (i + 1) / 8.0)
		M.quad(Vector3(x0, 0, L), Vector3(x1, 0, L), Vector3(x1, H, L), Vector3(x0, H, L), Vector3(0, 0, -1), tint if i % 2 else cream, Masonry.CLOTH)
	# the roof, in panels, and a wavy border hanging from it
	var over := 0.45
	var ring := [Vector3(-W - over, H, -L - over), Vector3(W + over, H, -L - over), Vector3(W + over, H, L + over), Vector3(-W - over, H, L + over)]
	var tip := [Vector3(-0.9, peak, 0), Vector3(0.9, peak, 0), Vector3(0.9, peak, 0), Vector3(-0.9, peak, 0)]
	for i in 4:
		var a: Vector3 = ring[i]
		var b: Vector3 = ring[(i + 1) % 4]
		var ta: Vector3 = tip[i]
		var tb: Vector3 = tip[(i + 1) % 4]
		var n := (b - a).cross(ta - a).normalized()
		if n.y < 0.0:
			n = -n
		var out := Vector3(n.x, 0, n.z).normalized()
		var k := 8
		for j in k:
			var p0 := a.lerp(b, float(j) / k)
			var p1 := a.lerp(b, float(j + 1) / k)
			var t0 := ta.lerp(tb, float(j) / k)
			var t1 := ta.lerp(tb, float(j + 1) / k)
			var m0 := p0.lerp(t0, 0.5) - u * 0.13
			var m1 := p1.lerp(t1, 0.5) - u * 0.13
			var c: Color = tint if j % 2 else tint.lightened(0.12)
			M.quad(p0, p1, m1, m0, n, c, Masonry.CLOTH)
			M.quad(m0, m1, t1, t0, n, c, Masonry.CLOTH)
			for g in 3:
				var e0 := p0.lerp(p1, g / 3.0)
				var e1 := p0.lerp(p1, (g + 1) / 3.0)
				M.quad(e0 - u * 0.16, e1 - u * 0.16, e1, e0, out, gold, Masonry.BROCADE)
				M.quad(e0.lerp(e1, 0.12) - u * 0.16, e0.lerp(e1, 0.88) - u * 0.16, e0.lerp(e1, 0.62) - u * 0.34, e0.lerp(e1, 0.38) - u * 0.34, out, tint.darkened(0.15) if g % 2 else cream, Masonry.CLOTH)
	for q: float in [-1.0, 1.0]:
		for z: float in [-L, L]:
			M.box(Vector3(q * W, 0, z), Vector3(0.11, H, 0.11), gold.darkened(0.25), Masonry.WOOD)
			_rope(Vector3(q * (W + over), H, z * 1.15), Vector3(q * (W + 2.2), 0.02, z * 1.5))
		M.lathe(Vector3(q * 0.9, peak - 0.05, 0), [Vector2(0.05, 0), Vector2(0.16, 0.16), Vector2(0.06, 0.30), Vector2(0.0, 0.62)], 8, gold, Masonry.METAL)
		# curtains tied back at the door
		for i in 5:
			var x := q * (W - 0.12 * i)
			M.quad(Vector3(x, 0.05, -L + 0.02 * (i % 2)), Vector3(x - q * 0.12, 0.05, -L + 0.02 * ((i + 1) % 2)), Vector3(x - q * (0.12 + 0.10 * i), H, -L), Vector3(x - q * 0.10 * i, H, -L), Vector3(q * (0.4 if i % 2 else -0.4), 0, -1), tint.darkened(0.1 * (i % 2)), Masonry.BROCADE)
	# inside
	_rug(Vector3(0, 0.02, 0), Vector2(W * 2.0 - 0.3, L * 2.0 - 0.2), tint.darkened(0.25), gold)
	M.box(Vector3(-1.9, 0.03, 1.3), Vector3(2.4, 0.26, 2.1), cream, Masonry.CLOTH)
	M.box(Vector3(-1.9, 0.29, 1.2), Vector3(2.3, 0.07, 1.8), Color(0.28, 0.36, 0.56), Masonry.BROCADE)
	M.fine = true
	for x: float in [-2.6, -1.9, -1.2]:
		M.prop("throw_pillows_01", Vector3(x, 0.36, 2.0), 0.2 + x, 0.8)
	M.prop("treasure_chest", Vector3(2.4, 0.03, 1.9), PI, 1.0)
	M.prop("chinese_tea_table", Vector3(0.9, 0.03, 0.4), 0.0, 0.8)
	M.prop("metal_jug", Vector3(0.9, 0.34, 0.4), 0.7, 0.8)
	M.prop("brass_goblets", Vector3(0.6, 0.34, 0.3), 0.7, 0.8)
	M.prop("brass_diya_lantern", Vector3(0, H + 0.25, 0.2), 0.0, 1.3)
	M.fine = false
	M.solid(Vector3(-W, 0, 0), Vector3(0.3, 2.7, L * 2.0))
	M.solid(Vector3(W, 0, 0), Vector3(0.3, 2.7, L * 2.0))
	M.solid(Vector3(0, 0, L), Vector3(W * 2.0, 2.7, 0.3))
	M.solids.append({at = Vector2(at.x - 1.9, at.z + 1.3), half = Vector2(1.2, 1.0), turn = 0.0, top = 0.4})
	M.solids.append({at = Vector2(at.x + 0.9, at.z + 0.4), half = Vector2(0.4, 0.3), turn = 0.0, top = 0.4})
	M.solids.append({at = Vector2(at.x + 2.4, at.z + 1.9), half = Vector2(0.6, 0.4), turn = 0.0, top = 0.6})
	M.place(Vector3.ZERO)
	spots.tent = {at = at + Vector3(0, 0, -0.6), face = PI}
	spots.beside = [{at = at + Vector3(-2.3, 0, -3.3), face = PI + 0.3}, {at = at + Vector3(2.3, 0, -3.3), face = PI - 0.3}, {at = at + Vector3(-3.5, 0, -4.0), face = PI + 0.5}, {at = at + Vector3(3.5, 0, -4.0), face = PI - 0.5}]
	for q: float in [-1.0, 1.0]:
		field._banner(at + Vector3(q * 4.6, 0, -3.4), tint)


func _rug(at: Vector3, s: Vector2, col: Color, edge: Color) -> void:
	for k: Array in [[0.0, 0.010, edge], [0.13, 0.016, col.darkened(0.35)], [0.20, 0.022, col]]:
		var h := s / 2.0 - Vector2(k[0], k[0])
		M.quad(at + Vector3(-h.x, k[1], -h.y), at + Vector3(h.x, k[1], -h.y), at + Vector3(h.x, k[1], h.y), at + Vector3(-h.x, k[1], h.y), Vector3.UP, k[2], Masonry.BROCADE)


# --- The big fire ------------------------------------------------------------

func _ring() -> void:
	var n := clampi(pals, 5, 14)
	var r := 2.5 + maxf(0.0, n - 7) * 0.24
	M.prop("stone_fire_pit", Vector3.ZERO, 0.0, 1.15)
	_logs(Vector3(0, 0.08, 0), 0.62)
	fires.append([Vector3(0, 0.12, 0), 1.25])
	M.solids.append({at = Vector2.ZERO, half = Vector2(0.75, 0.75), turn = 0.0, top = 0.4})
	for i in n:
		# the gap in the ring faces the way in
		var a := PI + 0.55 + (TAU - 1.1) * (i + 0.5) / n
		var p := Vector3(sin(a), 0, cos(a)) * r
		M.place(p, a)
		_rug(Vector3(0, 0.02, 0), Vector2(1.5, 1.15), Color(pick(CLOTHS)).darkened(0.15), Color(0.80, 0.62, 0.34))
		if i % 2 == 0:
			M.box(Vector3(0, 0.03, 0.52), Vector3(0.9, 0.2, 0.22), Color(pick(CLOTHS)), Masonry.BROCADE)
		M.place(Vector3.ZERO)
		seats.append({at = p, face = a + PI})
	seats.sort_custom(func(a, b): return absf(a.at.x) + a.at.z * 0.2 < absf(b.at.x) + b.at.z * 0.2)
	M.fine = true
	M.prop("metal_jug", Vector3(r * 0.55, 0, r * 0.62), 0.4, 1.0)
	M.prop("wooden_bowl_01", Vector3(-r * 0.5, 0, r * 0.66), 0.4, 1.0)
	M.fine = false


func _logs(at: Vector3, l: float) -> void:
	for i in 5:
		var a := TAU * i / 5.0
		var out := Vector3(sin(a), 0, cos(a))
		var side := Vector3(out.z, 0, -out.x) * 0.055
		var foot := at + out * l
		var top := at + out * 0.05 + Vector3(0, 0.36, 0)
		for k: Array in [[side, Vector3(0, 0.05, 0)], [-side, Vector3(0, 0.05, 0)]]:
			M.quad(foot + k[0], foot + k[1], top + k[1], top + k[0], (k[0] as Vector3).normalized() + Vector3.UP * 0.5, Color(0.20, 0.13, 0.09), Masonry.WOOD)


# --- The men -----------------------------------------------------------------

func _lines() -> void:
	var tents := clampi(3 + men / 5, 3, 16)
	var spots_: Array = []
	for i in 16:
		var side := -1.0 if i % 2 else 1.0
		var row := i / 2
		spots_.append([Vector3(side * (13.0 + (row / 4) * 5.4), 0, 9.5 - (row % 4) * 5.2 + (row / 4) * 1.8), side])
	for i in tents:
		var p: Vector3 = spots_[i][0]
		if p.distance_to(Vector3(12.5, 0, -11.0)) < 5.0 or p.distance_to(Vector3(-10.0, 0, -2.5)) < 3.6:
			continue
		_ridge(p + Vector3(rng.randf_range(-0.4, 0.4), 0, rng.randf_range(-0.4, 0.4)), spots_[i][1] * -PI / 2.0 + PI + rng.randf_range(-0.12, 0.12))
	var n := clampi(1 + men / 12, 1, 4)
	for i in n:
		var c: Vector3 = [Vector3(8.0, 0, 7.0), Vector3(-8.2, 0, 7.2), Vector3(7.6, 0, -5.2), Vector3(-5.6, 0, -8.6)][i]
		_logs(c + Vector3(0, 0.02, 0), 0.42)
		for k in 9:
			var a := TAU * k / 9.0
			M.box(c + Vector3(sin(a) * 0.55, 0, cos(a) * 0.55), Vector3(0.2, 0.13, 0.17), Color(0.46, 0.43, 0.40), Masonry.RUBBLE)
		fires.append([c + Vector3(0, 0.04, 0), 0.75])
		M.solids.append({at = Vector2(c.x, c.z), half = Vector2(0.5, 0.5), turn = 0.0, top = 0.3})
		for k in 6:
			var a := TAU * (k + 0.3) / 6.0
			mates.append({at = c + Vector3(sin(a), 0, cos(a)) * 1.55, face = a + PI})
	# arms stacked where they can be reached in the dark
	for p: Vector3 in [Vector3(5.0, 0, 9.8), Vector3(-5.2, 0, 9.6)]:
		for k in 6:
			var a := TAU * k / 6.0
			var foot := p + Vector3(sin(a), 0, cos(a)) * 0.42
			var top := p + Vector3(sin(a + PI), 0, cos(a + PI)) * 0.08 + Vector3(0, 1.75, 0)
			var side := Vector3(cos(a), 0, -sin(a)) * 0.018
			M.quad(foot - side, foot + side, top + side, top - side, Vector3(sin(a), 0.2, cos(a)), Color(0.45, 0.30, 0.18), Masonry.WOOD)
			M.quad(top - side * 2.0, top + side * 2.0, top + Vector3(0, 0.26, 0), top + Vector3(0, 0.26, 0), Vector3(sin(a), 0.2, cos(a)), Color(0.72, 0.74, 0.78), Masonry.METAL)


func _cook(at: Vector3) -> void:
	var u := Vector3.UP
	_logs(at + Vector3(0, 0.02, 0), 0.5)
	fires.append([at + Vector3(0, 0.02, 0), 0.7])
	for q: float in [-1.0, 1.0]:      # the big cauldron on its frame
		M.box(at + Vector3(q * 0.85, 0, 0), Vector3(0.09, 1.55, 0.09), S.wood, Masonry.WOOD)
	M.box(at + Vector3(0, 1.5, 0), Vector3(1.95, 0.09, 0.09), S.wood, Masonry.WOOD)
	M.box(at + Vector3(0, 1.0, 0), Vector3(0.03, 0.5, 0.03), Color(0.2, 0.2, 0.2), Masonry.METAL)
	M.lathe(at + u * 0.52, [Vector2(0.18, 0), Vector2(0.42, 0.12), Vector2(0.46, 0.34), Vector2(0.38, 0.50), Vector2(0.43, 0.54)], 14, Color(0.50, 0.33, 0.20), Masonry.METAL)
	M.lathe(at + u * 0.95, [Vector2(0.38, 0), Vector2(0, 0.02)], 12, Color(0.76, 0.56, 0.24), Masonry.EARTH)
	M.solids.append({at = Vector2(at.x, at.z), half = Vector2(0.9, 0.45), turn = 0.0, top = 0.9})
	# what's really in the stores
	var heap := {grain = Color(0.88, 0.76, 0.48), rice = Color(0.94, 0.91, 0.82), lentils = Color(0.86, 0.52, 0.18), salt = Color(0.95, 0.94, 0.92), sugar = Color(0.72, 0.46, 0.20), pepper = Color(0.18, 0.14, 0.12), spice = Color(0.45, 0.55, 0.30)}
	var x := 0
	M.fine = true
	for g: String in food:
		var p := at + Vector3(-1.9 - (x / 3) * 0.75, 0, -0.9 + (x % 3) * 0.8)
		if heap.has(g):
			_sack(p, 0.95)
			M.lathe(p + u * 0.62, [Vector2(0.20, 0), Vector2(0.0, 0.14)], 9, heap[g], Masonry.EARTH)
		elif g == "fruit":
			M.prop("wooden_crate_01", p, 0.3, 0.85)
			for q in 9:
				M.prop("food_pomegranate_01" if q % 3 else "food_apple_01", p + u * 0.21 + Vector3((q % 3) * 0.14 - 0.14, 0, (q / 3) * 0.12 - 0.12), q * 1.3, 1.0)
		elif g == "ghee":
			_pot(p, 0.9)
		elif g == "meat":
			M.prop("wicker_basket_02", p, 0.0, 1.5)
		x += 1
	for i in 3:
		M.prop(["brass_pot_01", "brass_pan_01", "wooden_bowl_01"][i], at + Vector3(1.4, 0, -0.5 + i * 0.5), i * 1.0, 1.5)
	M.prop("wooden_bucket_01", at + Vector3(1.7, 0, 1.0), 0.0, 1.0)
	M.prop("wine_barrel_01", at + Vector3(-1.4, 0, 1.6), 0.0, 0.9)
	M.fine = false
	spots.cook = {at = at + Vector3(0.2, 0, 0.95), face = 0.8}


func _barber(at: Vector3) -> void:
	_rug(at + Vector3(0, 0.02, 0), Vector2(2.0, 1.7), Color("2f5a4a"), Color(0.80, 0.62, 0.34))
	M.prop("wooden_stool_02", at, 0.3, 1.0)
	M.fine = true
	M.prop("small_wooden_table_01", at + Vector3(0.9, 0, 0.5), 0.0, 0.9)
	M.prop("brass_pan_01", at + Vector3(0.9, 0.55, 0.5), 0.0, 0.9)
	M.prop("metal_jug", at + Vector3(0.7, 0.02, -0.5), 0.0, 0.9)
	M.fine = false
	M.solids.append({at = Vector2(at.x, at.z), half = Vector2(0.25, 0.25), turn = 0.0, top = 0.5})
	spots.barber = {at = at + Vector3(-0.8, 0, 0.35), face = -PI / 2.0}


func _horse_lines(at: Vector3) -> void:
	var w: Color = S.wood
	M.place(at, 0.35)
	for x: float in [-3.4, 0.0, 3.4]:
		M.box(Vector3(x, 0, 0), Vector3(0.12, 1.15, 0.12), w, Masonry.WOOD)
	M.box(Vector3(0, 1.0, 0), Vector3(7.0, 0.06, 0.06), Color(0.62, 0.52, 0.36), Masonry.WOOD)
	for x: float in [-2.2, 1.6]:
		M.lathe(Vector3(x, 0, 0.75), [Vector2(0.75, 0), Vector2(0.62, 0.26), Vector2(0.0, 0.5)], 9, Color(0.78, 0.68, 0.36), Masonry.THATCH)
	M.solid(Vector3.ZERO, Vector3(7.0, 1.1, 0.4))
	M.place(Vector3.ZERO)
	var by := Basis(Vector3.UP, 0.35)
	spots.horses = []
	for i in 4:
		spots.horses.append({at = at + by * Vector3(-2.7 + i * 1.8, 0, -1.5), face = 0.35 + (0.12 if i % 2 else -0.1)})


# --- Fire and light ------------------------------------------------------------

const FLAME := "
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
instance uniform float phase = 0.0;
float h(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float n(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void vertex() {      // always side on
	vec3 to = CAMERA_POSITION_WORLD - (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	to.y = 0.0; to = normalize(to);
	float s = length(MODEL_MATRIX[0].xyz);
	mat4 m = mat4(vec4(vec3(to.z, 0.0, -to.x) * s, 0.0), vec4(0.0, s, 0.0, 0.0), vec4(to * s, 0.0), MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = VIEW_MATRIX * m;
}
void fragment() {
	vec2 p = vec2(UV.x - 0.5, 1.0 - UV.y);
	float t = TIME * 1.6 + phase;
	p.x += (n(vec2(p.y * 3.0 - t * 1.4, t * 0.6)) - 0.5) * 0.30 * p.y;
	float f = n(vec2(p.x * 7.0 + phase, p.y * 4.0 - t * 2.2)) * 0.6 + n(vec2(p.x * 14.0, p.y * 9.0 - t * 3.6)) * 0.4;
	float body = 1.0 - abs(p.x) * (3.0 + p.y * 5.0);
	float a = smoothstep(0.12, 0.75, body * (1.12 - p.y) + (f - 0.5) * 0.9 * (0.3 + p.y));
	a *= smoothstep(0.0, 0.07, p.y) * smoothstep(1.0, 0.7, p.y);
	ALBEDO = mix(vec3(0.95, 0.16, 0.02), vec3(1.0, 0.72, 0.26), a * (1.0 - p.y * 0.6)) * a * 1.1;
}"
static var flame: ShaderMaterial

func _flame(at: Vector3, big: float) -> void:
	if flame == null:
		flame = ShaderMaterial.new()
		flame.shader = Shader.new()
		flame.shader.code = FLAME
	var q := QuadMesh.new()
	q.size = Vector2(1.05, 1.25)
	q.center_offset = Vector3(0, 0.6, 0)
	var n := MeshInstance3D.new()
	n.mesh = q
	n.material_override = flame
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.position = at
	n.scale = Vector3.ONE * big
	add_child(n)
	n.set_instance_shader_parameter("phase", at.x * 1.7 + at.z)


func _lights() -> void:
	for i in mini(fires.size(), 5):
		var l := OmniLight3D.new()
		l.position = (fires[i][0] as Vector3) + Vector3(0, 0.9, 0)
		l.light_color = Color(1.0, 0.56, 0.24)
		l.omni_range = 9.0 if i == 0 else 5.5
		l.omni_attenuation = 1.1
		l.light_energy = (2.4 if i == 0 else 1.5) * (1.5 if Look.rich() else 1.0)
		l.light_specular = 0.2
		add_child(l)
		if i == 0:
			night = l
	var t := OmniLight3D.new()
	t.position = spots.tent.at + Vector3(0, 2.3, 0.6)
	t.light_color = Color(1.0, 0.74, 0.44)
	t.omni_range = 5.0
	t.light_energy = 1.3
	add_child(t)


func _process(_dt: float) -> void:
	if night:
		var t := Time.get_ticks_msec() * 0.001
		night.light_energy = (2.4 + 0.28 * sin(t * 9.0) + 0.22 * sin(t * 15.7 + 1.0)) * (1.5 if Look.rich() else 1.0)
