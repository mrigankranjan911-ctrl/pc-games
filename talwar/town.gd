class_name Town
extends Node3D
## Lays out a city or a village from its style, its seed and what it makes. Same bones, different town.

const STYLES := {
	mughal = {wall = Color(0.70, 0.40, 0.31), wall_code = 1, house = [Color(0.86, 0.80, 0.70), Color(0.80, 0.70, 0.56), Color(0.76, 0.52, 0.40), Color(0.88, 0.84, 0.77)], trim = Color(0.93, 0.89, 0.82), dome = Color(0.92, 0.90, 0.86), wood = Color(0.42, 0.27, 0.16), pave = Color(0.70, 0.55, 0.44)},
	hill = {wall = Color(0.62, 0.55, 0.46), wall_code = 1, house = [Color(0.72, 0.62, 0.48), Color(0.66, 0.55, 0.42), Color(0.78, 0.70, 0.58)], trim = Color(0.55, 0.38, 0.24), dome = Color(0.46, 0.60, 0.62), wood = Color(0.36, 0.23, 0.14), pave = Color(0.60, 0.55, 0.48)},
	desert = {wall = Color(0.78, 0.60, 0.42), wall_code = 1, house = [Color(0.82, 0.66, 0.48), Color(0.78, 0.60, 0.44), Color(0.86, 0.74, 0.58)], trim = Color(0.90, 0.80, 0.64), dome = Color(0.30, 0.52, 0.62), wood = Color(0.44, 0.29, 0.17), pave = Color(0.74, 0.60, 0.46)},
	valley = {wall = Color(0.60, 0.50, 0.42), wall_code = 1, house = [Color(0.66, 0.44, 0.32), Color(0.60, 0.40, 0.30), Color(0.72, 0.52, 0.38)], trim = Color(0.45, 0.30, 0.20), dome = Color(0.40, 0.44, 0.40), wood = Color(0.38, 0.25, 0.16), pave = Color(0.58, 0.53, 0.48)},
}
const STYLE_OF := {plains = "mughal", delta = "mughal", coast = "mughal", desert = "desert", hills = "hill", forest = "hill", mountain = "valley"}
const CLOTHS := ["b5382c", "d9a441", "3f7d6e", "e8dcc0", "4a6a9c", "c96a3a", "7a3b5e", "8fa65a"]

var id := ""
var is_city := true
var of_city := ""             ## a village builds the way its city does
var land := "plains"
var size := 100.0              ## thousands of people
var makes: Array = []
var seed_ := 1
var S: Dictionary
var M := Masonry.new()
var rng := RandomNumberGenerator.new()
var spots := {}                ## name -> {at, face}
var shops: Array = []          ## {at, face, good}
var ways: Array = []           ## lines people walk along
var half := Vector2(56, 74)
var field: Field
var start := Vector3(0, 0, -60)
var lamps: Array = []
var wall_h := 8.0
var street := 6.0
var flip := 1.0                ## some cities are laid out the other way round
var siege := false             ## the gate's shut, with its leaves drawn separately


var made := false
var own_solids := 0            ## walls and carts; whatever's been added after them belongs to a visit
var pace := Pace.now()


func _ready() -> void:
	if not made:
		make(Pace.now())


## Builds the whole place. With a pace that rests, it can be done in the background before anybody sees it.
func make(p: Pace) -> void:
	made = true
	pace = p
	rng.seed = seed_
	S = Landmarks.style(id if is_city else of_city)
	if S.is_empty():
		S = STYLES[STYLE_OF.get(land, "mughal")].duplicate()
		S.merge({kind = "mughal", rise = 1.0, cusps = 5, roof = "flat", kiosks = 0.22, balcony = 0.45, up = [0.0, 3.0, 3.0, 3.4, 5.8], palace = "hall", a = "mosque", b = "temple", square = "fountain"})
	M.dirt = is_city
	M.ground = S.pave.lerp(Color(0.70, 0.59, 0.46), 0.5)
	field = Field.new()
	field.land = land
	field.seed_ = seed_
	field.place = "town" if is_city else "hamlet"
	await field.make(pace)
	add_child(field)
	if is_city:
		if Landmarks.KIND_OF.has(id) and (Landmarks.KIND_OF.keys().find(id) % 2) == 1:
			flip = -1.0
			M.flip = -1.0
		await _city()
		if flip < 0.0:
			for s: Dictionary in spots.values() + shops:
				s.at.x = -s.at.x
				s.face = -s.face
				if s.has("seat"):
					s.seat.x = -s.seat.x
			for w in ways:
				for i in 2:
					w[i].x = -w[i].x
	else:
		await _village()
	await M.meshes(self, pace)
	own_solids = M.solids.size()


func pick(a: Array) -> Variant:
	return a[rng.randi() % a.size()]


# --- The city ----------------------------------------------------------------

func _city() -> void:
	var big := clampf(size / 350.0, 0.0, 1.0)
	half = Vector2(lerpf(48, 60, big), lerpf(60, 80, big))
	var hz := half.y
	street = lerpf(5.0, 7.5, big)             # half the width of the main street
	start = Vector3(0, 0, -hz + 9.0)
	_walls(big)
	await pace.rest()
	# Trodden earth between the houses, and paving
	_floor(Vector3(0, 0.012, 0), Vector2(half.x - 1.0, hz - 1.0), Masonry.EARTH, M.ground)
	var paved := Masonry.STREET if S.kind in ["mughal", "eastern", "ahom", "firangi", "maratha", "forest", "newar", "arakan"] and (land != "mountain" or S.kind == "newar") else Masonry.SETTS
	_floor(Vector3(0, 0.03, 0), Vector2(street + 1.0, hz - 1.0), paved)
	var cross := lerpf(-4.0, 6.0, rng.randf())
	_floor(Vector3(0, 0.035, cross), Vector2(half.x - 5.0, 5.0), paved)
	var water: bool = id in ["delhi", "srinagar"]
	if water:     # water down the middle of the street
		for part: Array in [[-hz + 18.0, cross - 6.0], [cross + 6.0, hz - 34.0]]:
			var c: float = (part[0] + part[1]) / 2.0
			var l: float = part[1] - part[0]
			M.box(Vector3(0, 0, c), Vector3(2.6, 0.32, l), S.trim, Masonry.STONE)
			M.quad(Vector3(-0.95, 0.34, part[0] + 0.3), Vector3(0.95, 0.34, part[0] + 0.3), Vector3(0.95, 0.34, part[1] - 0.3), Vector3(-0.95, 0.34, part[1] - 0.3), Vector3.UP, Color(0.28, 0.48, 0.52), Masonry.WATER)
			M.solid(Vector3(0, 0, c), Vector3(2.6, 0.4, l))
	# The square, with a fountain or a well
	_cross = cross
	Landmarks.square(self, S.square, Vector3(0, 0, cross))
	await pace.rest()
	_bend = 0.0 if water else rng.randf_range(0.9, 1.5) * (1.0 if rng.randf() < 0.5 else -1.0)
	# Shops along both sides
	for side: float in [-1.0, 1.0]:
		var z := -hz + 15.0
		var fresh := true                 # nothing stands before this one
		while z < hz - 32.0:
			if absf(z + 2.3 - cross) < 7.5:
				z = cross + 5.4
				fresh = true
				continue
			var gap := rng.randf() < 0.13      # an alley after it
			var back := maxf(0.0, rng.randf_range(-0.25, 0.45))
			var last: bool = gap or z + 4.6 >= hz - 32.0 or absf(z + 4.6 + 2.3 - cross) < 7.5
			_shop(Vector3(side * (street + back) + bend(z + 2.3), 0, z), side, 4.6, fresh, last)
			fresh = gap
			await pace.rest()
			z += 4.6
			if gap:
				z += 2.6
	# The cattle that belong to nobody in particular
	_beast(Vector3(-street - 8.2, 0, cross + 1.6), 1.3, "zebu", 0.95)
	_beast(Vector3(street + 8.2, 0, cross - 2.2), -2.0, "zebu", 0.1)
	_beast(Vector3(street + 8.0, 0, -hz + 24.0), rng.randf_range(-0.3, 0.3), "buffalo" if land != "desert" else "zebu", 0.2)
	# Behind the shops: havelis, in rows with lanes between them
	for side: float in [-1.0, 1.0]:
		var x := street + 7.1 + 3.6
		while x < half.x - 9.0:
			var wide := rng.randf_range(9.0, 12.5)
			var z := -hz + 8.0
			while z < hz - 26.0:
				var deep := rng.randf_range(8.5, 13.0)
				if absf(z + deep / 2.0 - cross) < deep / 2.0 + 5.2:
					z = cross + 5.4
					continue
				var mid := Vector3(side * (x + wide / 2.0), 0, z + deep / 2.0)
				if not _near_big(mid):
					if side > 0.0 and z < cross - 6.0 and id in Landmarks.QUARTER:
						Landmarks.factory(self, mid, Vector3(wide, 0, deep), Color(["d8d8d8", "c8501e", "2a4a8a"][rng.randi() % 3]))
					else:
						await _haveli(mid, Vector3(wide, 0, deep), side)
					await pace.rest()
				z += deep + (3.4 if rng.randf() < 0.45 else 0.05)
			x += wide + 3.6
	await _palace(Vector3(0, 0, hz - 13.0), big)
	await pace.rest()
	_dress(cross)
	await pace.rest()
	Landmarks.build(self, S.a, Vector3(-half.x + 17.0, 0, cross + 17.0), lerpf(0.75, 1.15, big))
	await pace.rest()
	Landmarks.build(self, S.b, Vector3(half.x - 14.0, 0, cross - 15.0), lerpf(0.8, 1.05, big))
	await pace.rest()
	_sarai(Vector3(half.x - 17.0, 0, cross + 17.0))
	await pace.rest()
	# The places that matter
	spots.gate = {at = Vector3(0, 0, -hz + 4.0), face = 0.0}
	spots.court = {at = Vector3(0, 0, hz - 25.0), face = PI}
	spots.sarai = {at = Vector3(half.x - 17.0, 0, cross + 7.5), face = PI}
	spots.square = {at = Vector3(0, 0, cross), face = 0.0}
	var inn := 1.3 + absf(_bend)
	for s: Array in [[-street + inn, -hz + 8.0, hz - 28.0], [street - inn, hz - 28.0, -hz + 8.0], [-2.4, -hz + 9.0, cross - 6.0], [2.4, cross + 6.0, hz - 30.0]]:
		ways.append([Vector3(s[0], 0, s[1]), Vector3(s[0], 0, s[2])])
	ways.append([Vector3(-half.x + 8.0, 0, cross - 2.5), Vector3(half.x - 8.0, 0, cross - 2.5)])
	ways.append([Vector3(half.x - 8.0, 0, cross + 2.5), Vector3(-half.x + 8.0, 0, cross + 2.5)])
	# Trees in the square and by the walls
	var trees: Array = []
	for p: Vector3 in [Vector3(-6.4, 0, cross - 3.6), Vector3(6.4, 0, cross + 3.6), Vector3(-half.x + 6.0, 0, cross - 3.8), Vector3(half.x - 6.0, 0, cross + 3.8), Vector3(-9.5, 0, hz - 27.0), Vector3(9.5, 0, hz - 27.0)]:
		if S.square == "four_towers" and absf(p.x) < 7.0:
			continue
		trees.append(p)
	_trees(trees, "palm" if S.kind in ["southern", "malabar", "firangi", "eastern", "arakan"] else "neem")


## Is this on the ground of the mosque, the temple or the sarai?
func _near_big(p: Vector3) -> bool:
	var cross: float = _cross
	for r: Array in [[-half.x + 17.0, cross + 17.0, 17.0], [half.x - 14.0, cross - 15.0, 12.5], [half.x - 17.0, cross + 17.0, 17.0]]:
		if absf(p.x - r[0]) < r[2] and absf(p.z - r[1]) < r[2]:
			return true
	return false


var _cross := 0.0
var _bend := 0.0

## The main street isn't quite straight. It is where the cross street meets it, and at both ends.
func bend(z: float) -> float:
	var l := half.y - 15.0
	var d := z - _cross
	return _bend * sin(clampf(d / (l - _cross if d > 0.0 else l + _cross), -1.0, 1.0) * PI) * (1.0 if d > 0.0 else -0.8)

func _floor(at: Vector3, h: Vector2, code := Masonry.PAVING, col := Color.TRANSPARENT) -> void:
	var step := 12.0
	var z := -h.y
	var edge: Array = []        # how far each corner is from the middle, and how far the edge is
	if h.y >= h.x:
		edge = [Vector2(-h.x, h.x), Vector2(h.x, h.x), Vector2(h.x, h.x), Vector2(-h.x, h.x)]
	else:
		edge = [Vector2(-h.y, h.y), Vector2(-h.y, h.y), Vector2(h.y, h.y), Vector2(h.y, h.y)]
	while z < h.y:
		var z1 := minf(z + step, h.y)
		M.quad(at + Vector3(-h.x, 0, z), at + Vector3(h.x, 0, z), at + Vector3(h.x, 0, z1), at + Vector3(-h.x, 0, z1), Vector3.UP, S.pave if col.a == 0.0 else col, code, Vector2.ZERO, Vector2.ONE, edge)
		z = z1


func _walls(big: float) -> void:
	var h := lerpf(6.5, 9.0, big)
	wall_h = h
	var c: Color = S.wall
	var X := half.x
	var Z := half.y
	for s: Array in [[Vector3(-X, 0, 0), Vector3(2.4, h, Z * 2.0)], [Vector3(X, 0, 0), Vector3(2.4, h, Z * 2.0)], [Vector3(0, 0, Z), Vector3(X * 2.0, h, 2.4)],
			[Vector3(-X / 2.0 - 3.6, 0, -Z), Vector3(X - 7.2, h, 2.4)], [Vector3(X / 2.0 + 3.6, 0, -Z), Vector3(X - 7.2, h, 2.4)]]:
		_long_box(s[0], s[1], c)
		var lap := 3.0 if s[0].z < 0.0 else 0.0        # it runs on into the gatehouse, so there's no crack between them
		M.solid(s[0] - Vector3(signf(s[0].x) * lap / 2.0, 0, 0), s[1] + Vector3(lap, 0, 0))
	for s: Array in [[Vector3(-X, h, -Z), Vector3(-X, h, Z)], [Vector3(X, h, Z), Vector3(X, h, -Z)], [Vector3(-X, h, Z), Vector3(X, h, Z)], [Vector3(-X, h, -Z), Vector3(-7.2, h, -Z)], [Vector3(7.2, h, -Z), Vector3(X, h, -Z)]]:
		M.merlons(s[0], s[1], c, Masonry.STONE, 1.1)
	for p: Vector3 in [Vector3(-X, 0, -Z), Vector3(X, 0, -Z), Vector3(-X, 0, Z), Vector3(X, 0, Z), Vector3(-X, 0, 0), Vector3(X, 0, 0), Vector3(-X / 2, 0, -Z), Vector3(X / 2, 0, -Z)]:
		_tower(p, 3.4, h + 2.0)
	_gate(Vector3(0, 0, -Z), 1.0, h + 4.5, 14.4)


func _long_box(at: Vector3, s: Vector3, c: Color, code := -1) -> void:
	var along := s.z > s.x
	var l := s.z if along else s.x
	var n := maxi(1, int(l / 16.0))
	for i in n:
		var o := (float(i) + 0.5) / n - 0.5
		M.box(at + (Vector3(0, 0, o * l) if along else Vector3(o * l, 0, 0)), Vector3(s.x if along else l / n, s.y, l / n if along else s.z), c, S.wall_code if code < 0 else code)


func _tower(p: Vector3, r: float, h: float) -> void:
	M.lathe(p, [Vector2(r * 1.15, 0), Vector2(r, h), Vector2(r * 1.12, h + 0.3), Vector2(r * 1.12, h + 0.7), Vector2(0.0, h + 0.7)], 12, S.wall, S.wall_code)
	if S.kiosks > 0.0:
		M.chhatri(p + Vector3(0, h + 0.8, 0), r * 0.52, 2.0, S.trim, S.dome)
	elif S.roof in ["tile", "thatch"] and S.kind != "firangi":
		M.gable(p + Vector3(0, h + 2.2, 0), Vector2(r * 1.5, r * 1.5), 1.7, Landmarks.TILE if S.roof == "tile" else Landmarks.THATCH, Masonry.TILES if S.roof == "tile" else Masonry.THATCH, 0.6, 0.2)
		for x: float in [-1.0, 1.0]:
			for z: float in [-1.0, 1.0]:
				M.box(p + Vector3(x * r * 0.66, h + 0.7, z * r * 0.66), Vector3(0.2, 1.6, 0.2), S.wood, Masonry.WOOD)
	else:
		M.lathe(p + Vector3(0, h + 0.7, 0), [Vector2(r * 1.12, 0), Vector2(r * 1.12, 1.0), Vector2(r * 0.8, 1.0), Vector2(r * 0.8, 0)], 12, S.wall, Masonry.STONE)
	M.solid(p, Vector3(r * 2.0, h, r * 2.0))


## A great gate: a tall pointed arch you can walk through, towers at the sides, kiosks on top.
func _gate(p: Vector3, turn_sign: float, h: float, w: float) -> void:
	var c: Color = S.wall
	var d := 5.0
	var open := 5.2
	var spring := 4.2
	for s: float in [-1.0, 1.0]:
		var n := Vector3(0, 0, s)
		M.arch(p + Vector3(-w / 2.0 * s * -1.0 * -1.0, 0, d / 2.0 * s) if s > 0 else p + Vector3(w / 2.0, 0, -d / 2.0), Vector3(1.0 if s > 0 else -1.0, 0, 0), n, w, h, open, spring, 2.6, d / 2.0, c, Masonry.ASHLAR, Color.TRANSPARENT, S.trim)
		for q: float in [-1.0, 1.0]:       # blind arches beside the big one
			for y: float in [0.6, 4.6]:
				var o := p + Vector3(q * (w / 2.0 - 2.4) - 1.0 * (1.0 if s > 0 else -1.0), y, (d / 2.0 + 0.02) * s)
				M.niche(o, Vector3(1.0 if s > 0 else -1.0, 0, 0), n, 2.0, 3.2, 1.3, 1.7, 0.7, c.lightened(0.08), Masonry.ASHLAR, S.trim if S.kiosks > 0.0 else c.darkened(0.2), S.trim, 0, Masonry.JALI if y > 1.0 else Masonry.CARVED, 0.16)
		M.merlons(p + Vector3(-w / 2.0, h, d / 2.0 * s), p + Vector3(w / 2.0, h, d / 2.0 * s), c, Masonry.ASHLAR, 1.1)
	M.box(p + Vector3(0, h - 0.3, 0), Vector3(w, 0.3, d), c, Masonry.ASHLAR)
	if S.wall_code == 1:         # bands of carving, and a pale line under the battlements
		for s: float in [-1.0, 1.0]:
			var a := p + Vector3(-w / 2.0 * s, 0, d / 2.0 * s)
			M.strip(a, Vector3(s, 0, 0), Vector3(0, 0, s), w, h - 0.95, 0.7, 0.08, c.lightened(0.10))
			M.strip(a, Vector3(s, 0, 0), Vector3(0, 0, s), w, h - 0.14, 0.14, 0.12, S.trim, Masonry.ASHLAR)
			if h > 9.4:
				M.strip(a, Vector3(s, 0, 0), Vector3(0, 0, s), w, 8.05, 0.5, 0.07, S.trim if S.kiosks > 0.0 else c.lightened(0.15))
	for q: float in [-1.0, 1.0]:
		M.quad(p + Vector3(q * w / 2.0, 0, -d / 2.0), p + Vector3(q * w / 2.0, 0, d / 2.0), p + Vector3(q * w / 2.0, h, d / 2.0), p + Vector3(q * w / 2.0, h, -d / 2.0), Vector3(q, 0, 0), c, Masonry.ASHLAR)
		M.solid(p + Vector3(q * (w / 4.0 + open / 4.0), 0, 0), Vector3((w - open) / 2.0, h, d))
		M.lathe(p + Vector3(q * w / 2.0, 0, 0), [Vector2(2.6, 0), Vector2(2.2, h + 1.0), Vector2(2.6, h + 1.3), Vector2(2.6, h + 1.7), Vector2(0, h + 1.7)], 12, c, Masonry.ASHLAR)
		if S.kiosks > 0.0:
			M.chhatri(p + Vector3(q * w / 2.0, h + 1.8, 0), 1.35, 1.9, S.trim, S.dome)
		elif S.kind == "deccani":
			Landmarks._bulb(M, p + Vector3(q * w / 2.0, h + 1.7, 0), 1.7, S.dome)
		# leaves of the door, standing open
		if siege and p.z < 0.0:
			continue
		M.box(p + Vector3(q * (open / 2.0 - 0.15), 0, turn_sign * 3.4), Vector3(0.25, 4.6, 2.4), S.wood, Masonry.DOOR)
	if S.kiosks > 0.0:
		for i in 5:
			M.chhatri(p + Vector3((i - 2) * 2.0, h + 0.1, 0), 0.62, 1.2, S.trim, S.dome)
	elif S.kind == "southern":        # a tower of gods on top
		var tint: Color = S.get("gopura", Color(0.90, 0.72, 0.56))
		for i in 4:
			M.box(p + Vector3(0, h + i * 1.5, 0), Vector3(w * (0.72 - i * 0.12), 1.3, d * (0.9 - i * 0.14)), tint, Masonry.FIGURES)
			M.box(p + Vector3(0, h + i * 1.5 + 1.3, 0), Vector3(w * (0.72 - i * 0.12) + 0.4, 0.2, d * (0.9 - i * 0.14) + 0.4), tint.darkened(0.2))
		for i in 3:
			M.lathe(p + Vector3((i - 1) * 1.1, h + 6.0, 0), [Vector2(0.1, 0), Vector2(0.34, 0.4), Vector2(0.1, 0.8), Vector2(0.0, 1.6)], 8, Color(0.88, 0.70, 0.32))
	elif S.kind == "firangi":
		M.box(p + Vector3(0, h, 0), Vector3(5.0, 2.4, d * 0.6), S.wall, Masonry.ASHLAR)
		M.gable(p + Vector3(0, h + 2.4, 0), Vector2(5.0, d * 0.6), 1.2, S.trim, Masonry.ASHLAR, 0.2, 1.0)
		M.box(p + Vector3(0, h + 3.4, 0), Vector3(0.18, 1.7, 0.18), S.trim)
		M.box(p + Vector3(0, h + 4.4, 0), Vector3(0.9, 0.18, 0.18), S.trim)
	elif S.roof in ["tile", "thatch"]:
		for q: float in [-1.0, 0.0, 1.0]:
			for z: float in [-1.0, 1.0]:
				M.box(p + Vector3(q * w * 0.34, h, z * d * 0.36), Vector3(0.3, 2.0, 0.3), S.wood, Masonry.WOOD)
		Landmarks.roof(M, S, p + Vector3(0, h + 2.0, 0), Vector2(w * 0.8, d))


func _fountain(p: Vector3) -> void:
	_cross = p.z
	var c: Color = S.trim
	M.lathe(p, [Vector2(3.1, 0), Vector2(3.1, 0.55), Vector2(2.75, 0.55), Vector2(2.75, 0.3)], 8, c, Masonry.STONE)
	M.lathe(p, [Vector2(2.75, 0.42), Vector2(0.0, 0.42)], 8, Color(0.28, 0.48, 0.52), Masonry.WATER)
	M.lathe(p, [Vector2(0.45, 0), Vector2(0.22, 1.1), Vector2(1.05, 1.35), Vector2(1.10, 1.5), Vector2(0.15, 1.42), Vector2(0.12, 2.0), Vector2(0.5, 2.1), Vector2(0.02, 2.2)], 8, c)
	M.solid(p, Vector3(5.6, 0.7, 5.6))


## Stone where the trim's pale, timber where it's dark or painted.
func _trim() -> int:
	return Masonry.ASHLAR if S.trim.get_luminance() > 0.5 else Masonry.WOOD


func _skin() -> int:
	match S.kind:
		"eastern": return Masonry.BRICK if rng.randf() < 0.5 else Masonry.OLD
		"forest", "ahom": return Masonry.MUD
		"newar": return Masonry.BRICK
		"arakan": return Masonry.WOOD
		"deccani": return [Masonry.PLASTER, Masonry.OLD, Masonry.RUBBLE][rng.randi() % 3]
	return Masonry.OLD if rng.randf() < 0.35 else Masonry.PLASTER


const PAINT := ["3f7d78", "35566e", "6e4a30", "7a3a2c", "58704a", "8a6a3a"]     ## what shutters and doors are painted

func _shop(o: Vector3, side: float, w: float, open_a := false, open_b := false) -> void:
	var n := Vector3(-side, 0, 0)
	var r := Vector3(0, 0, 1)
	var u := Vector3.UP
	var c: Color = pick(S.house)
	var code := _skin()
	var tc := _trim()
	var h: float = 4.0 + [0.0, 0.0, 0.25, 0.5, -0.2][rng.randi() % 5]
	var up: float = pick(S.up)
	var trade := shops.size()
	var deep := 2.0
	var open := 3.2
	var x0 := (w - open) / 2.0
	var spring := 1.9 if S.rise > 0.0 else 2.7
	M.arch(o, r, n, w, h, open, spring, maxf(S.rise, 0.01), deep, c, code, Color.TRANSPARENT, S.trim, S.cusps)
	if S.rise == 0.0:
		for q: float in [0.16, 0.5, 0.84]:
			var p := o + r * w * q + n * 0.12
			M.box(p, Vector3(0.22, 2.75, 0.22), S.wood, Masonry.WOOD)
			M.box(p + u * 2.35, Vector3(0.34 + absf(r.x) * 0.5, 0.2, 0.34 + absf(r.z) * 0.5), S.wood, Masonry.WOOD)
	else:               # half pillars where one shop meets the next
		for q: float in [0.0, w]:
			M.box(o + r * q + n * 0.03, Vector3(0.26, h - 0.55, 0.34), S.trim, tc)
			M.box(o + r * q + n * 0.03 + u * (h - 0.75), Vector3(0.40, 0.2, 0.48), S.trim, tc)
	# Inside: a raised floor with a mat, shelves on the back wall
	var top: float = spring + S.rise
	var back := o - n * deep + r * x0
	M.quad(back + u * 0.5, back + r * open + u * 0.5, back + r * open + u * top, back + u * top, n, c.darkened(0.38), code)
	M.quad(back + u * 0.5, back + r * open + u * 0.5, back + r * open + n * deep + u * 0.5, back + n * deep + u * 0.5, u, Color(0.48, 0.40, 0.32), Masonry.FLOOR)
	var mat := Color(pick(CLOTHS))
	M.quad(back + r * 0.35 + n * 0.5 + u * 0.515, back + r * (open - 0.35) + n * 0.5 + u * 0.515, back + r * (open - 0.35) + n * (deep + 0.7) + u * 0.515, back + r * 0.35 + n * (deep + 0.7) + u * 0.515, u, mat.darkened(0.12), Masonry.BROCADE)
	M.fine = true
	for k in 2:
		M.box(back + r * open / 2.0 + n * 0.2 + u * (1.25 + k * 0.62), Vector3(0.38, 0.05, open - 0.1), S.wood, Masonry.WOOD)
	M.fine = false
	for q: Array in [[open_a, o, n, -r], [open_b, o + r * w - n * 7.3, -n, r]]:
		if q[0]:
			_flank(q[1] if q[3] != -r else o, -n if q[3] == -r else n, q[3], 7.3, h, up, c, code)
	M.box(o + n * 0.45 + r * w / 2.0, Vector3(0.9, 0.5, w), (S.wall as Color).lerp(M.ground, 0.45), Masonry.ASHLAR if S.wall_code == 1 else S.wall_code)            # the step where the shopkeeper sits
	M.box(o - n * 4.7 + r * w / 2.0, Vector3(5.2, h, w), c, code)
	M.quad(o + u * h, o + r * w + u * h, o + r * w - n * 2.2 + u * h, o - n * 2.2 + u * h, u, S.trim, tc)
	M.solid(o - n * 3.1 + r * w / 2.0, Vector3(8.0, h, w))
	var cloth := rng.randf() < 0.62
	if S.roof == "flat":
		M.strip(o, r, n, w, h - 0.52, 0.34, 0.05, S.trim)
		M.eave(o, r, n, w, h + 0.14, 0.62 if cloth else 0.95, S.trim, tc)
	else:
		M.box(o - n * 1.6 + r * w / 2.0 + u * h, Vector3(4.6, 0.22, w), S.trim, tc)
	if cloth:
		var a := Color(pick(CLOTHS))
		M.awning(o + r * 0.25, r, n, w - 0.5, 3.3, 2.1, a, a.lightened(0.45) if rng.randf() < 0.5 else a.darkened(0.12))
	if up <= 0.0 and S.roof != "flat":
		Landmarks.roof(M, S, o - n * 1.7 + r * w / 2.0 + u * (h + 0.15), Vector2(4.6, w) if absf(n.x) > 0.5 else Vector2(w, 4.6))
	if up > 0.0:
		_upper(o - n * 0.12, r, n, w, h + 0.2, up, c, code)
	elif S.roof == "flat":
		_parapet(o - n * 0.12, r, n, w, h + 0.1, c, code)
	_goods(o + n * 0.45, r, n, w, trade, back + r * open / 2.0, cloth)
	var rear := o - n * 7.31 + r * w          # the lane behind sees the back of it
	if trade % 3 == 0:
		M.niche(rear - r * (w / 2.0 + 0.7), -r, -n, 1.5, 2.6, 1.0, 2.1, 0.02, S.trim, tc, Color(pick(PAINT)).darkened(0.2), Color.TRANSPARENT, 0, Masonry.DOOR, 0.09)
	else:
		_window(rear - r * (w * 0.5 - 0.65) + u * 1.5, -r, -n, c, code)
	if up > 0.0 and S.roof == "flat":
		_window(rear + n * 1.18 - r * (w * 0.5 - 0.65) + u * (h + 0.7), -r, -n, c, code)
	shops.append({at = o + n * 1.7 + r * w / 2.0, face = atan2(n.x, n.z), good = "", seat = o + n * 0.35 + r * (w / 2.0) + Vector3(0, 0.5, 0)})


func _span(r: Vector3, n: Vector3, along: float, y: float, out: float) -> Vector3:
	return Vector3(absf(r.x) * along + absf(n.x) * out, y, absf(r.z) * along + absf(n.z) * out)


## The side of a house that stands at a corner: a painted foot, blind arches or windows, a string course, a pipe and something leaning on it.
func _flank(o: Vector3, r: Vector3, n: Vector3, w: float, h: float, up: float, c: Color, code: int) -> void:
	var u := Vector3.UP
	var a := o + n * 0.012
	var paint := c.lerp(Color(pick(["8c4a34", "a8875c", "6f7f78", "9a7a56"])), 0.55)
	M.quad(a + u * 0.02, a + r * w + u * 0.02, a + r * w + u * 1.05, a + u * 1.05, n, paint, code, Vector2(0, 0), Vector2(w, 1.05))
	M.strip(o, r, n, w, 1.05, 0.09, 0.05, S.trim, _trim())
	var k := 3
	var door := rng.randi() % 4
	for i in k:
		var x := 0.55 + i * (w - 0.7) / k
		if i == door:
			M.niche(o + r * (x + 0.1) + n * 0.01, r, n, 1.7, 2.75, 1.15, 1.95, 0.40 * S.rise + 0.01, c.lightened(0.05), code, Color(pick(PAINT)).darkened(0.15), S.trim, S.cusps, Masonry.DOOR, 0.10)
		elif (i + door) % 2 == 0:
			_window(o + r * x + u * 1.55, r, n, c, code)
		else:
			M.niche(o + r * x + u * 1.45, r, n, 1.5, 2.1, 1.0, 1.15, 0.45 * S.rise + 0.01, c.lightened(0.06), code, c.darkened(0.22), S.trim, S.cusps, code, 0.07)
	M.strip(o, r, n, w, h - 0.30, 0.22, 0.06, S.trim, _trim())
	if up > 0.0:
		for f in maxi(1, int(up / 2.8)):
			for i in 2:
				_window(o + r * (1.5 + i * 2.5) + n * -0.1 + u * (h + 0.2 + f * 2.8 + 0.55), r, n, c, code)
	M.fine = true
	match rng.randi() % 4:
		0: _ladder(o + r * (w * 0.5) + n * 1.15, o + r * (w * 0.5) + n * 0.07 + u * minf(h - 0.2, 3.6))
		1:
			for i in 9:          # cakes of fuel drying, and a stack of firewood
				M.box(o + r * (w - 1.2) + n * (0.25 + (i % 3) * 0.16) + u * (i / 3) * 0.14, _span(r, n, 1.1, 0.13, 0.13), Color(0.46, 0.34, 0.24), Masonry.WOOD)
		2:
			_pot(o + r * 0.8 + n * 0.5, 1.0)
			_pot(o + r * 1.4 + n * 0.45, 0.7)
		3: M.prop("wooden_crate_01", o + r * (w * 0.7) + n * 0.5, 0.2, 1.3)
	M.fine = false


## The edge of a flat roof: a pierced screen, battlements or a plain wall.
func _parapet(o: Vector3, r: Vector3, n: Vector3, w: float, y: float, c: Color, code: int) -> void:
	var kind := rng.randi() % 3
	M.box(o - n * 0.1 + r * w / 2.0 + Vector3(0, y, 0), _span(r, n, w, 0.7 if kind != 2 else 0.35, 0.2), c, Masonry.JALI if kind == 0 else code)
	if kind == 2:
		M.merlons(o - n * 0.1 + Vector3(0, y + 0.35, 0), o - n * 0.1 + r * w + Vector3(0, y + 0.35, 0), c, code, 0.42)
	else:
		M.box(o - n * 0.1 + r * w / 2.0 + Vector3(0, y + 0.7, 0), _span(r, n, w, 0.10, 0.30), S.trim, _trim())


## A window: arched, with painted shutters or a stone screen, a sill and a hood.
func _window(o: Vector3, r: Vector3, n: Vector3, c: Color, code: int) -> void:
	var kind := rng.randf()
	var fill := Masonry.DOOR
	var ink := Color(pick(PAINT))
	if kind < 0.34 and S.roof == "flat":
		fill = Masonry.JALI
		ink = S.trim
	elif kind < 0.48:
		fill = Masonry.PLASTER
		ink = Color(0.16, 0.12, 0.10)
	M.niche(o, r, n, 1.3, 2.05, 0.78, 1.15, 0.38 * S.rise + 0.01, c, code, ink, S.trim, 0, fill)
	M.box(o + r * 0.65 + n * 0.14 + Vector3(0, -0.10, 0), _span(r, n, 1.12, 0.10, 0.22), S.trim, _trim())
	if S.roof == "flat":
		M.eave(o + r * 0.02 + n * 0.06, r, n, 1.26, 1.92, 0.34, S.trim, _trim(), 0.0)


## Upper floors: windows, a carved balcony, a parapet.
func _upper(o: Vector3, r: Vector3, n: Vector3, w: float, y: float, h: float, c: Color, code := 0) -> void:
	var u := Vector3.UP
	M.box(o - n * 3.0 + r * w / 2.0 + Vector3(0, y, 0), _span(r, n, w, h, 6.0), c, code)
	var floors := maxi(1, int(h / 2.8))
	for f in floors:
		var by := y + f * 2.8
		if rng.randf() < S.balcony and w > 4.0:
			_jharokha(o + r * w / 2.0 + Vector3(0, by + 0.5, 0), r, n, c)
		else:
			for i in 2:
				_window(o + r * (w * (0.28 + 0.44 * i) - 0.65) + n * 0.02 + Vector3(0, by + 0.55, 0), r, n, c, code)
		if f > 0:
			M.strip(o, r, n, w, by - 0.10, 0.18, 0.06, S.trim, _trim())
	if S.roof != "flat":
		Landmarks.roof(M, S, o - n * 2.6 + r * w / 2.0 + Vector3(0, y + h, 0), Vector2(5.2, w) if absf(n.x) > 0.5 else Vector2(w, 5.2))
		return
	M.strip(o, r, n, w, y + h - 0.42, 0.32, 0.05, S.trim)
	M.eave(o, r, n, w, y + h + 0.10, 0.55, S.trim, _trim(), 0.9)
	M.box(o - n * 3.0 + r * w / 2.0 + Vector3(0, y + h, 0), _span(r, n, w, 0.12, 6.0), S.trim, Masonry.EARTH)
	_parapet(o, r, n, w, y + h + 0.1, c, code)
	if rng.randf() < S.kiosks:
		M.chhatri(o - n * 2.4 + r * w / 2.0 + Vector3(0, y + h + 0.3, 0), 0.95, 1.6, S.trim, S.dome)


## A covered balcony standing out from the wall on brackets, with arches between its posts and a little roof.
func _jharokha(o: Vector3, r: Vector3, n: Vector3, c: Color) -> void:
	var t: Color = S.trim if S.wood != S.trim else c
	var wood: bool = land in ["mountain", "hills"] and S.kind in ["mughal", "maratha"] or S.roof != "flat"
	if wood:
		t = S.wood
	var code := Masonry.WOOD if wood else Masonry.ASHLAR
	var u := Vector3.UP
	var W := 2.1
	var D := 0.85
	M.box(o + n * D / 2.0, _span(r, n, W, 0.12, D), t, code)
	M.eave(o - r * W / 2.0 + n * 0.02, r, n, W, 0.02, D * 0.8, t, code, 0.72)
	M.quad(o - r * W * 0.44 + n * 0.03 + u * 0.12, o + r * W * 0.44 + n * 0.03 + u * 0.12, o + r * W * 0.44 + n * 0.03 + u * 1.9, o - r * W * 0.44 + n * 0.03 + u * 1.9, n, Color(pick(PAINT)).darkened(0.25), Masonry.DOOR)
	var screen: int = Masonry.WOOD if wood else [Masonry.JALI, Masonry.CARVED][rng.randi() % 2]
	M.box(o + n * (D - 0.05) + u * 0.12, _span(r, n, W, 0.55, 0.08), t, screen)
	for q: float in [-1.0, 1.0]:
		M.box(o + r * q * (W / 2.0 - 0.04) + n * D / 2.0 + u * 0.12, _span(r, n, 0.08, 0.55, D - 0.1), t, screen)
	if S.rise > 0.0:
		for i in 2:
			M.arch(o - r * W / 2.0 + r * W / 2.0 * i + n * D + u * 0.67, r, n, W / 2.0, 1.35, W / 2.0 - 0.16, 0.62, 0.42 * S.rise, 0.09, t, code, Color.TRANSPARENT, Color.TRANSPARENT, 3 if S.cusps > 0 else 0)
		for q: float in [-1.0, 1.0]:
			M.arch(o + r * q * W / 2.0 + (n * D if q < 0.0 else Vector3.ZERO) + u * 0.67, -n if q < 0.0 else n, r * q, D, 1.35, D - 0.16, 0.62, 0.42 * S.rise, 0.09, t, code, Color.TRANSPARENT)
	else:
		for x: float in [-W / 2.0 + 0.06, 0.0, W / 2.0 - 0.06]:
			M.box(o + r * x + n * (D - 0.06) + u * 0.67, Vector3(0.11, 1.35, 0.11), t, code)
	M.eave(o - r * (W / 2.0 + 0.2) + n * D, r, n, W + 0.4, 2.10, 0.42, t, code, 0.0)
	M.box(o + n * D / 2.0 + u * 2.02, _span(r, n, W, 0.12, D), t, code)
	if S.roof == "flat" and S.kind != "deccani":
		if S.kind == "rajput" or rng.randf() < 0.4:
			M.bangla(o + n * D * 0.45 + u * 2.32, Vector2(W - 0.7, D - 0.5) if absf(r.x) > 0.5 else Vector2(D - 0.5, W - 0.7), 0.55, S.dome, Masonry.MARBLE)
		else:
			M.dome(o + n * D * 0.45 + u * 2.14, 0.6, S.dome, 10, 0.8)


func _sack(p: Vector3, k := 1.0, col := Color(0.66, 0.55, 0.40), what := Color.TRANSPARENT) -> void:
	if what.a == 0.0:       # tied shut, and slumped
		M.lathe(p, [Vector2(0.20 * k, 0), Vector2(0.31 * k, 0.07 * k), Vector2(0.34 * k, 0.22 * k), Vector2(0.29 * k, 0.45 * k), Vector2(0.17 * k, 0.60 * k), Vector2(0.07 * k, 0.65 * k), Vector2(0.13 * k, 0.74 * k), Vector2(0.03 * k, 0.72 * k)], 12, col, Masonry.CLOTH)
		return
	M.lathe(p, [Vector2(0.22 * k, 0), Vector2(0.32 * k, 0.07 * k), Vector2(0.34 * k, 0.24 * k), Vector2(0.30 * k, 0.46 * k), Vector2(0.35 * k, 0.49 * k), Vector2(0.36 * k, 0.55 * k), Vector2(0.31 * k, 0.57 * k), Vector2(0.27 * k, 0.53 * k)], 12, col, Masonry.CLOTH)
	M.lathe(p + Vector3(0, 0.51 * k, 0), [Vector2(0.29 * k, 0), Vector2(0.18 * k, 0.09 * k), Vector2(0.0, 0.14 * k)], 10, what, Masonry.EARTH)


func _pot(p: Vector3, k := 1.0, col := Color(0.58, 0.37, 0.26)) -> void:
	M.lathe(p, [Vector2(0.12 * k, 0), Vector2(0.27 * k, 0.12 * k), Vector2(0.33 * k, 0.28 * k), Vector2(0.27 * k, 0.45 * k), Vector2(0.14 * k, 0.54 * k), Vector2(0.20 * k, 0.63 * k), Vector2(0.17 * k, 0.63 * k), Vector2(0.10 * k, 0.52 * k)], 14, col, Masonry.CLAY)


## What's for sale: on the step, on the ground in front, on the shelves, and hanging from the awning.
func _goods(o: Vector3, r: Vector3, n: Vector3, w: float, i: int, back: Vector3, cloth: bool) -> void:
	var kind := i % 6
	var u := Vector3.UP
	var any := func(a: Array) -> Variant: return a[rng.randi() % a.size()]
	M.fine = true
	for k in 7:             # the shelves
		for row in 2:
			var p := back + r * (-1.35 + k * 0.45) + n * 0.2 + u * (1.30 + row * 0.62)
			var t := rng.randf() * TAU
			match kind:
				0: M.prop(any.call(["wooden_bowl_01", "ceramic_pot", "jug_01", "antique_ceramic_vase_01"]), p, t, 0.62)
				1: M.box(p, Vector3(0.34, 0.30 + rng.randf() * 0.12, 0.38), Color(pick(CLOTHS)).darkened(0.15), any.call([Masonry.BROCADE, Masonry.CLOTH]))
				2: M.prop(any.call(["brass_vase_01", "brass_vase_02", "brass_pot_01", "metal_jug", "brass_vase_03"]), p, t, 0.72)
				3: M.prop(any.call(["antique_ceramic_vase_01", "ceramic_vase_01", "planter_pot_clay", "jug_01"]), p, t, 0.85)
				4: M.prop(any.call(["wooden_bowl_01", "wicker_basket_02", "wooden_bucket_01"]), p, t, 0.6)
				5: M.prop(any.call(["wicker_basket_02", "carved_wooden_plate", "ceramic_pot"]), p, t, 0.62)
	for k in 5:             # the step
		if k == 2:
			continue
		var p := o + r * (0.55 + k * (w - 1.1) / 4.0) + u * 0.5 + n * 0.10
		var g := p + n * 0.85 - u * 0.5
		var t := rng.randf() * TAU
		match kind:
			0:   # heaps of spice and grain in baskets
				var col: Color = [Color(0.86, 0.58, 0.12), Color(0.66, 0.16, 0.08), Color(0.88, 0.80, 0.60), Color(0.50, 0.55, 0.24), Color(0.46, 0.27, 0.14)][(k + i) % 5]
				M.prop("wicker_basket_02", p, t, 1.5)
				M.lathe(p + u * 0.17, [Vector2(0.23, 0), Vector2(0.13, 0.12), Vector2(0.0, 0.19)], 9, col, Masonry.EARTH)
				_sack(g, 1.0, Color(0.68, 0.58, 0.43), col)
			1:   # cloth, folded and rolled
				for q in 4:
					M.box(p + u * q * 0.11 + r * rng.randf_range(-0.03, 0.03), Vector3(0.46, 0.105, 0.62), Color(CLOTHS[(k + q + i) % CLOTHS.size()]).darkened(0.08), Masonry.BROCADE if (q + k) % 2 else Masonry.CLOTH)
			2:   # brass
				M.prop(any.call(["brass_vase_01", "brass_vase_04", "brass_pot_02", "brass_diya_lantern"]), p, t, 1.0)
				M.prop(any.call(["brass_pot_01", "brass_pan_01", "brass_vase_02"]), p + r * 0.36, t, 1.0)
				if k % 2:
					M.prop("brass_vase_01", g, t, 1.35)
			3:   # clay pots
				_pot(g, rng.randf_range(0.85, 1.15))
				_pot(g + r * 0.55 + n * 0.12, rng.randf_range(0.6, 0.8), Color(0.60, 0.34, 0.24))
				M.prop(any.call(["planter_pot_clay", "ceramic_pot", "antique_ceramic_vase_01"]), p, t, 1.0)
			4:   # sacks, barrels, crates
				if k % 2:
					_sack(g, 1.05, Color(0.66, 0.55, 0.40), Color(0.80, 0.72, 0.52))
					_sack(g + r * 0.62 + n * 0.1, 0.9, Color(0.60, 0.50, 0.37))
				else:
					M.prop("wine_barrel_01", g, t, 0.75)
				M.prop("wooden_crate_01", p, PI / 2.0 if absf(r.z) > 0.5 else 0.0, 0.85)
			5:   # fruit
				M.prop("wooden_crate_01", p, PI / 2.0 if absf(r.z) > 0.5 else 0.0, 0.8)
				var f: String = ["food_pomegranate_01", "food_lime_01", "food_apple_01", "sweet_potato", "yellow_onion"][(k + i) % 5]
				var big := 1.0 if f in ["food_pomegranate_01", "food_apple_01"] else 1.4
				for q in 11:
					M.prop(f, p + u * (0.20 + (0.07 if q > 7 else 0.0)) + r * ((q % 4) * 0.14 - 0.21) + n * ((q / 4) * 0.10 - 0.10), q * 1.7, big)
				if k == 1:
					M.prop("bananas", p + r * 0.62, t, 0.9)
	if cloth and kind == 1:      # lengths of cloth hanging in the sun
		for k in 5:
			var a := o + r * (0.45 + k * (w - 1.3) / 4.0) + n * 1.55 + u * 2.46
			var col := Color(pick(CLOTHS))
			var long := rng.randf_range(0.9, 1.35)
			M.quad(a, a + r * 0.52, a + r * 0.52 - u * long + n * 0.05, a - u * long + n * 0.05, n, col, Masonry.BROCADE if k % 2 else Masonry.CLOTH)
			M.quad(a - u * (long - 0.10) + n * 0.06, a + r * 0.52 - u * (long - 0.10) + n * 0.06, a + r * 0.52 - u * (long + 0.02) + n * 0.065, a - u * (long + 0.02) + n * 0.065, n, Color(0.90, 0.70, 0.30), Masonry.CLOTH)
	elif i % 3 == 0:
		M.prop("wooden_lantern_01" if kind % 2 else "brass_diya_lantern", back + n * 1.75 + u * 2.15, rng.randf() * TAU, 1.0)
	if rng.randf() < 0.30 and S.rise > 0.0:     # marigolds over the arch
		var a := back - r * 1.6 + n * 2.10
		for k in 10:
			var x0 := 3.2 * k / 10.0
			var x1 := 3.2 * (k + 1) / 10.0
			var y0 := 2.62 - absf(sin(x0 / 3.2 * PI * 3.0)) * 0.22
			var y1 := 2.62 - absf(sin(x1 / 3.2 * PI * 3.0)) * 0.22
			M.quad(a + r * x0 + u * (y0 - 0.05), a + r * x1 + u * (y1 - 0.05), a + r * x1 + u * (y1 + 0.05), a + r * x0 + u * (y0 + 0.05), n, Color(0.95, 0.52, 0.06) if k % 2 else Color(0.96, 0.72, 0.10), Masonry.THATCH)
	M.fine = false


func _haveli(at: Vector3, s: Vector3, side: float) -> void:
	var c: Color = pick(S.house)
	var code := _skin()
	var tc := _trim()
	var u := Vector3.UP
	var h: float = pick([4.2, 6.8, 7.4, 9.6] if S.roof == "flat" else ([3.4, 3.8, 6.4] if S.kind != "firangi" else [6.2, 6.6, 9.2]))
	M.box(at, Vector3(s.x, h, s.z), c, code)
	M.solid(at, Vector3(s.x, h, s.z))
	if S.roof == "flat":
		M.box(at + Vector3(0, h, 0), Vector3(s.x, 0.12, s.z), S.trim, Masonry.EARTH)
	else:
		Landmarks.roof(M, S, at + Vector3(0, h, 0), Vector2(s.x, s.z), rng.randf() < 0.5)
	for q: float in ([-1.0, 1.0] if S.roof == "flat" else []):
		M.box(at + Vector3(0, h + 0.1, q * (s.z / 2.0 - 0.12)), Vector3(s.x, 0.8, 0.22), c, code)
	# Fronts on the two long sides that face lanes
	for q: float in [-1.0, 1.0]:
		await pace.rest()
		var n := Vector3(q, 0, 0)
		var r := Vector3(0, 0, -q)
		var o := at + n * (s.x / 2.0 + 0.02) - r * s.z / 2.0
		var d := o + r * (s.z / 2.0 - 1.6)
		M.niche(d, r, n, 3.2, 3.6 if S.roof == "flat" else 3.1, 1.7, 1.8, 0.8 * S.rise + 0.01, S.trim, tc, Color(pick(PAINT)).darkened(0.1), S.wall, S.cusps, Masonry.DOOR, 0.16)
		M.box(d + r * 1.6 + n * 0.35, _span(r, n, 2.4, 0.28, 0.6), S.wall, Masonry.ASHLAR)
		M.box(d + r * 1.6 + n * 0.70, _span(r, n, 2.4, 0.14, 0.5), S.wall, Masonry.ASHLAR)
		if S.roof == "flat":
			M.strip(d, r, n, 3.2, 3.22, 0.36, 0.14, S.trim)
			M.strip(o, r, n, s.z, h - 0.42, 0.34, 0.05, S.trim)
			M.eave(o, r, n, s.z, h + 0.10, 0.55, S.trim, tc, 1.3)
			_parapet(o - n * 0.02, r, n, s.z, h + 0.1, c, code)
		else:          # a porch on posts
			for i in int(s.z / 2.4):
				M.box(o + r * (1.2 + i * 2.4) + n * 1.15, Vector3(0.2, 2.5, 0.2), S.wood, Masonry.WOOD)
			var e := o + n * 1.45 + Vector3(0, 2.45, 0)
			var top := o + Vector3(0, 3.15, 0)
			M.quad(e, e + r * s.z, top + r * s.z, top, n + Vector3.UP, Landmarks.TILE if S.roof == "tile" else Landmarks.THATCH, Masonry.TILES if S.roof == "tile" else Masonry.THATCH)
		var floors := int(h / 3.1)
		for f in floors:
			await pace.rest()
			for i in int(s.z / 2.6):
				var x := 1.3 + i * 2.6
				if f == 0 and absf(x - s.z / 2.0) < 2.7 or x > s.z - 1.0:
					continue
				if f > 0 and i == int(s.z / 2.6) / 2 and rng.randf() < S.balcony + 0.25:
					_jharokha(o + r * x + Vector3(0, f * 3.1 + 0.6, 0), r, n, c)
				else:
					_window(o + r * (x - 0.65) + Vector3(0, f * 3.1 + 0.75, 0), r, n, c, code)
			if f > 0:
				M.strip(o, r, n, s.z, f * 3.1 + 0.20, 0.16, 0.05, S.trim, tc)
	for q: float in [-1.0, 1.0]:           # an end that looks on the cross street has windows too
		if absf(at.z + q * s.z / 2.0 - _cross) > 9.0 and not _near_big(at + Vector3(0, 0, q * (s.z / 2.0 + 6.0))):
			continue
		var n := Vector3(0, 0, q)
		var r := Vector3(q, 0, 0)
		var o := at + n * (s.z / 2.0 + 0.02) - r * s.x / 2.0
		for f in int(h / 3.1):
			await pace.rest()
			for i in int(s.x / 2.8):
				_window(o + r * (0.9 + i * 2.8) + Vector3(0, f * 3.1 + 0.75, 0), r, n, c, code)
		if S.roof == "flat":
			M.strip(o, r, n, s.x, h - 0.42, 0.34, 0.05, S.trim)
			M.eave(o, r, n, s.x, h + 0.10, 0.55, S.trim, tc, 1.3)
	for q: float in [-1.0, 1.0]:
		var n := Vector3(q, 0, 0)
		var r := Vector3(0, 0, -q)
		var d := at + n * (s.x / 2.0 + 0.02) - r * 1.6
		M.fine = true         # what people leave by their doors
		for x: float in [0.35, 2.85]:
			if rng.randf() < 0.6:
				var g := d + r * x + n * 0.75
				match rng.randi() % 4:
					0: _pot(g, 0.9)
					1: M.prop("potted_plant_01", g, rng.randf() * TAU, 0.8)
					2: M.prop("wooden_bucket_01", g, 0.0, 0.9)
					3: _sack(g, 0.9)
		M.fine = false
	if S.roof != "flat":
		return
	if rng.randf() < S.kiosks * 1.8:
		M.chhatri(at + Vector3(s.x / 2.0 - 1.6, h + 0.3, s.z / 2.0 - 1.6), 1.0, 1.7, S.trim, S.dome)
	elif rng.randf() < 0.5:         # a room and washing on the roof
		M.box(at + Vector3(-s.x / 4.0, h + 0.1, 0), Vector3(s.x / 2.6, 2.4, s.z / 2.6), c, code)
		var a := at + Vector3(1.0, h + 1.9, -s.z / 3.0)
		for i in 4:
			var p := a + Vector3(0, 0, i * 1.1)
			M.quad(p, p + Vector3(0, 0, 0.9), p + Vector3(0, -1.0, 0.9), p + Vector3(0, -1.0, 0), Vector3(1, 0, 0), Color(pick(CLOTHS)), Masonry.CLOTH)


## A bullock cart at rest, its shafts on the ground.
func _cart(p: Vector3, angle: float) -> void:
	M.place(p, angle)
	var w: Color = S.wood.lightened(0.10)
	var X := Vector3.RIGHT
	for q: float in [-1.0, 1.0]:
		M.wheel(Vector3(q * 0.82, 0.62, 0), X, 0.62, w)
		M.box(Vector3(q * 0.62, 0.86, 0), Vector3(0.07, 0.07, 2.3), w, Masonry.WOOD)
		for i in 5:
			M.box(Vector3(q * 0.66, 0.9, -1.0 + i * 0.5), Vector3(0.05, 0.6, 0.05), w, Masonry.WOOD)
		M.box(Vector3(q * 0.66, 1.42, 0), Vector3(0.05, 0.05, 2.2), w, Masonry.WOOD)
		M.quad(Vector3(q * 0.42 - 0.04, 0.82, 1.1), Vector3(q * 0.42 + 0.04, 0.82, 1.1), Vector3(q * 0.10 + 0.04, 0.10, 3.4), Vector3(q * 0.10 - 0.04, 0.10, 3.4), Vector3.UP, w, Masonry.WOOD)
		M.quad(Vector3(q * 0.42, 0.74, 1.1), Vector3(q * 0.42, 0.86, 1.1), Vector3(q * 0.10, 0.16, 3.4), Vector3(q * 0.10, 0.04, 3.4), X * q, w, Masonry.WOOD)
	M.box(Vector3(0, 0.58, 0), Vector3(1.7, 0.09, 0.09), w, Masonry.WOOD)
	M.box(Vector3(0, 0.84, 0), Vector3(1.35, 0.06, 2.3), w, Masonry.WOOD)
	M.box(Vector3(0, 0.06, 3.35), Vector3(1.5, 0.09, 0.11), w, Masonry.WOOD)
	match rng.randi() % 3:
		0:
			for i in 5:
				_sack(Vector3((i % 2) * 0.5 - 0.25, 0.9, -0.75 + i * 0.36), 0.85)
		1:
			M.lathe(Vector3(0, 0.9, 0), [Vector2(0.72, 0), Vector2(0.86, 0.5), Vector2(0.62, 0.95), Vector2(0.0, 1.15)], 10, Color(0.80, 0.68, 0.40), Masonry.THATCH)
		2:
			for i in 4:
				_pot(Vector3((i % 2) * 0.6 - 0.3, 0.9, -0.5 + (i / 2) * 0.75), 0.95)
	M.solid(Vector3(0, 0, 0.2), Vector3(1.7, 1.6, 2.6))
	M.place(Vector3.ZERO)


## A long cloth hung across the street, sagging in the middle and along its edges.
func _sail(z: float, y: float, lean: float) -> void:
	var c := Color(pick(["d8cbb0", "b0543a", "c79a4a", "8a8f78", "cfc0a0", "7f5a6a"]))
	var long := rng.randf_range(3.2, 4.6)
	var N := 10
	var K := 4
	var W := street + 1.0 + absf(_bend)
	var f := func(i: int, k: int) -> Vector3:
		var t := float(i) / N
		var s := float(k) / K
		var narrow := 1.0 - 0.22 * sin(t * PI)
		return Vector3(lerpf(-W, W, t), y - sin(t * PI) * 0.85 - sin(s * PI) * 0.38 + sin(t * 9.0 + s * 5.0) * 0.05, z + (s - 0.5) * long * narrow + lean * (t - 0.5))
	M.fine = false
	for i in N:
		for k in K:
			var p: Array = [f.call(i, k), f.call(i + 1, k), f.call(i + 1, k + 1), f.call(i, k + 1)]
			var nn := ((p[1] - p[0]) as Vector3).cross(p[3] - p[0]).normalized()
			M.quad(p[0], p[1], p[2], p[3], nn if nn.y > 0.0 else -nn, c if k % 2 else c.darkened(0.05), Masonry.CLOTH)
	M.fine = true


## Strings of marigolds across the street, carts, lamps on posts, and things left about.
func _dress(cross: float) -> void:
	var hz := half.y
	var u := Vector3.UP
	M.fine = true
	var sails := 0
	var z := -hz + 20.0
	while z < hz - 34.0:
		if absf(z - cross) > 9.0:
			var y := rng.randf_range(5.0, 5.8)
			var last := Vector3.INF
			var lean := rng.randf_range(-1.6, 1.6)
			if sails < 5 and rng.randf() < 0.62:       # a cloth slung between the roofs, for shade
				sails += 1
				_sail(z, rng.randf_range(4.9, 5.5), lean)
				z += rng.randf_range(11.0, 17.0)
				continue
			var n := 14
			for i in n + 1:
				var t := float(i) / n
				var p := Vector3(lerpf(-street - 0.1, street + 0.1, t), y - sin(t * PI) * 0.95, z + lean * (t - 0.5))
				if last != Vector3.INF:
					M.quad(last - u * 0.012, p - u * 0.012, p + u * 0.012, last + u * 0.012, Vector3(0, 0, 1), Color(0.5, 0.4, 0.28))
					var m := (last + p) / 2.0
					M.quad(last - u * 0.035, p - u * 0.035, p + u * 0.03, last + u * 0.03, Vector3(0, 0.1, 1), Color(0.86, 0.48, 0.10) if i % 3 else Color(0.90, 0.68, 0.18), Masonry.THATCH)
					var g := m - u * 0.42        # a second string looped under the first
					for q: Array in [[last, last.lerp(g, 0.6) - u * 0.1], [last.lerp(g, 0.6) - u * 0.1, p.lerp(g, 0.6) - u * 0.1], [p.lerp(g, 0.6) - u * 0.1, p]]:
						M.quad(q[0] - u * 0.03, q[1] - u * 0.03, q[1] + u * 0.03, q[0] + u * 0.03, Vector3(0, 0.1, 1), Color(0.90, 0.66, 0.16) if i % 2 else Color(0.84, 0.44, 0.10), Masonry.THATCH)
				last = p
		z += rng.randf_range(11.0, 17.0)
	M.fine = false
	for i in 4:
		var q := -1.0 if i % 2 else 1.0
		var at := Vector3(q * (street - 1.9), 0, lerpf(-hz + 19.0, hz - 38.0, (i + rng.randf_range(0.2, 0.7)) / 4.0))
		if absf(at.z - cross) > 8.0:
			_cart(at, rng.randf_range(-0.25, 0.25) + (PI if rng.randf() < 0.5 else 0.0))
	M.fine = true
	for i in 16:
		var q := -1.0 if i % 2 else 1.0
		var at := Vector3(q * (street - 1.25), 0, rng.randf_range(-hz + 15.0, hz - 34.0))
		if absf(at.z - cross) < 6.0:
			continue
		match rng.randi() % 5:
			0: M.prop("wine_barrel_01", at, 0.0, 0.8)
			1:
				M.prop("wooden_crate_01", at, rng.randf(), 1.2)
				M.prop("wooden_crate_01", at + u * 0.41, rng.randf(), 1.0)
			2: _pot(at, 1.2)
			3: M.prop("painted_wooden_bench", at, -q * PI / 2.0, 0.9)
			4: M.prop("potted_plant_01", at, rng.randf() * TAU, 0.9)
	M.fine = false


func _palace(p: Vector3, big: float) -> void:
	var h := lerpf(8.0, 11.0, big)
	_gate(p + Vector3(0, 0, -9.0), 1.0, h + 2.0, 15.0)
	for q: float in [-1.0, 1.0]:
		var l := half.x - 9.0
		var at := p + Vector3(q * (7.5 + l / 2.0), 0, -9.0)
		_long_box(at, Vector3(l, h, 2.6), S.wall, Masonry.ASHLAR if S.wall_code == 1 else -1)
		M.solid(at, Vector3(l, h, 2.6))
		M.merlons(at + Vector3(-l / 2.0, h, 0), at + Vector3(l / 2.0, h, 0), S.wall, Masonry.ASHLAR, 1.1)
		for i in int(l / 5.0):
			await pace.rest()
			M.niche(at + Vector3(l / 2.0 - i * 5.0 - 1.0, 1.0, -1.31), Vector3(-1, 0, 0), Vector3(0, 0, -1), 3.4, 5.4, 2.2, 2.8, 1.3, S.wall.lightened(0.06), Masonry.ASHLAR, S.wall.darkened(0.25), S.trim, S.cusps, Masonry.JALI if S.roof == "flat" else Masonry.PLASTER, 0.18)
	# The hall of audience seen through the gate
	await pace.rest()
	var c := p + Vector3(0, 0, 4.5)
	if S.palace != "hall":
		Landmarks.palace(self, c)
		return
	M.box(c, Vector3(26, 0.7, 9.0), S.trim, Masonry.ASHLAR)
	M.box(c + Vector3(0, 5.2, 0), Vector3(27, 0.7, 10.0), S.trim, Masonry.MARBLE)
	for i in 9:
		for k in 2:
			M.box(c + Vector3((i - 4) * 3.1, 0.7, -3.9 + k * 4.0), Vector3(0.42, 4.5, 0.42), S.trim, Masonry.MARBLE)
	for i in 8:
		M.arch(c + Vector3((i - 4) * 3.1 + 3.1, 0.7, -4.0), Vector3(-1, 0, 0), Vector3(0, 0, -1), 3.1, 4.5, 2.6, 2.4, 1.4, 0.3, S.trim, Masonry.MARBLE, Color.TRANSPARENT, Color.TRANSPARENT, 7)
	M.quad(c + Vector3(-13, 0.7, 4.0), c + Vector3(13, 0.7, 4.0), c + Vector3(13, 5.2, 4.0), c + Vector3(-13, 5.2, 4.0), Vector3(0, 0, -1), Color(0.62, 0.24, 0.18))
	for i in 5:
		M.chhatri(c + Vector3((i - 2) * 5.6, 6.0, -3.0), 0.9, 1.5, S.trim, S.dome)
	M.solid(c, Vector3(26, 6, 9))


func _mosque(p: Vector3, k: float) -> void:
	var c: Color = S.wall if land in ["plains", "delta", "coast"] else S.house[0]
	var w := 24.0 * k
	M.box(p + Vector3(0, 0, 0), Vector3(w + 3.0, 1.0, 22.0 * k), S.wall, Masonry.ASHLAR, S.trim)
	M.solid(p, Vector3(w + 3.0, 1.0, 22.0 * k))
	for i in 3:
		M.box(p + Vector3(w / 2.0 + 1.5 + 0.35 + i * 0.35, 0, 0), Vector3(0.36, 0.75 - i * 0.25, 7.0), S.trim, Masonry.ASHLAR)
	# Prayer hall on the west side, open to the east
	var h := 7.0 * k
	var x := p.x - w / 2.0 + 3.6
	M.box(Vector3(x - 1.0, 1.0, p.z), Vector3(5.2, h, 20.0 * k), c, Masonry.ASHLAR)
	for i in 5:
		var tall := i == 2
		var ww := 4.0 * k
		M.arch(Vector3(x + 1.65 + (0.5 if tall else 0.0), 1.0, p.z + (2.5 - i) * ww), Vector3(0, 0, -1), Vector3(1, 0, 0), ww, h + (2.4 if tall else 0.0), ww * 0.70, h * (0.62 if tall else 0.42), 1.5 * k, 1.6, c, Masonry.ASHLAR, Color(0.20, 0.14, 0.12), S.trim)
	M.merlons(Vector3(x + 1.6, 1.0 + h, p.z - 10.0 * k), Vector3(x + 1.6, 1.0 + h, p.z + 10.0 * k), c, Masonry.ASHLAR, 0.7)
	for i in 3:
		var r := (3.2 if i == 1 else 2.4) * k
		M.lathe(Vector3(x - 1.0, 1.0 + h, p.z + (i - 1) * 6.6 * k), [Vector2(r * 0.95, 0), Vector2(r * 0.95, 1.0)], 14, S.trim)
		M.dome(Vector3(x - 1.0, 2.0 + h, p.z + (i - 1) * 6.6 * k), r, S.dome, 16, 1.0)
	for q: float in [-1.0, 1.0]:
		var m := Vector3(x + 1.6, 0, p.z + q * 11.2 * k)
		var t := 19.0 * k
		M.lathe(m, [Vector2(1.35, 0), Vector2(1.1, t * 0.4), Vector2(1.5, t * 0.41), Vector2(1.5, t * 0.44), Vector2(1.0, t * 0.44), Vector2(0.85, t * 0.75), Vector2(1.25, t * 0.76), Vector2(1.25, t * 0.79), Vector2(0.8, t * 0.79), Vector2(0.72, t)], 10, c, Masonry.ASHLAR, 0.10)
		M.chhatri(m + Vector3(0, t, 0), 0.85, 1.7, S.trim, S.dome)
	M.lathe(p + Vector3(3.0, 1.0, 0), [Vector2(2.2, 0), Vector2(2.2, 0.4), Vector2(1.9, 0.4), Vector2(1.9, 0.25)], 8, S.trim, Masonry.ASHLAR)
	M.lathe(p + Vector3(3.0, 1.0, 0), [Vector2(1.9, 0.3), Vector2(0, 0.3)], 8, Color(0.28, 0.48, 0.52), Masonry.WATER)


func _temple(p: Vector3, k: float, c := Color(0.86, 0.68, 0.50)) -> void:
	if land == "mountain":
		c = Color(0.62, 0.60, 0.56)
	M.box(p, Vector3(15 * k, 1.2, 17 * k), c.darkened(0.12), Masonry.ASHLAR)
	M.solid(p, Vector3(15 * k, 1.2, 17 * k))
	for f: Array in [[Vector3(0, 0, 1), 15.0, 8.5], [Vector3(0, 0, -1), 15.0, 8.5], [Vector3(-1, 0, 0), 17.0, 7.5], [Vector3(1, 0, 0), 17.0, 7.5]]:
		var n: Vector3 = f[0]
		var r := Vector3(n.z, 0, -n.x)
		M.strip(p + n * f[2] * k - r * f[1] * k / 2.0, r, n, f[1] * k, 0.18, 0.8, 0.10, c)
	# Tower: a curved shikhara with ribs
	var t := p + Vector3(2.0 * k, 1.2, 0)
	var rings: Array = []
	for i in 13:
		var y := i / 12.0
		rings.append(Vector2(4.3 * k * (1.0 - 0.80 * pow(y, 1.9)), 15.0 * k * y))
	M.lathe(t, rings, 16, c, Masonry.CARVED, 0.10)
	for i in 8:       # smaller towers against the big one
		var a := TAU * i / 8.0 + PI / 8.0
		var o := t + Vector3(cos(a) * 3.5 * k, 0, sin(a) * 3.5 * k)
		M.lathe(o, [Vector2(1.5 * k, 0), Vector2(1.4 * k, 4.0 * k), Vector2(1.0 * k, 6.5 * k), Vector2(0.4 * k, 8.2 * k), Vector2(0.5 * k, 8.4 * k), Vector2(0.0, 9.0 * k)], 8, c.lightened(0.05), Masonry.CARVED, 0.06)
	M.lathe(t + Vector3(0, 15.0 * k, 0), [Vector2(0.6 * k, 0), Vector2(1.35 * k, 0.3), Vector2(1.35 * k, 0.7), Vector2(0.4 * k, 1.0), Vector2(0.5 * k, 1.5), Vector2(0.02, 2.3)], 16, Color(0.95, 0.72, 0.30), Masonry.METAL)
	var flag := t + Vector3(0, 17.3 * k, 0)
	M.box(flag, Vector3(0.07, 2.2, 0.07), S.wood, Masonry.WOOD)
	M.quad(flag + Vector3(0, 2.2, 0), flag + Vector3(-1.9, 1.75, 0.2), flag + Vector3(-1.9, 1.75, 0.2), flag + Vector3(0, 1.2, 0), Vector3(0, 0, 1), Color(0.90, 0.42, 0.10), Masonry.CLOTH)
	# Porch towards the street
	var o := p + Vector3(-4.4 * k, 1.2, 0)
	for x: float in [-1.6, 1.6]:
		for z: float in [-2.6, -0.9, 0.9, 2.6]:
			M.lathe(o + Vector3(x * k, 0, z * k), [Vector2(0.34, 0), Vector2(0.34, 0.3), Vector2(0.22, 0.5), Vector2(0.22, 2.5), Vector2(0.40, 2.8), Vector2(0.40, 3.0)], 8, c)
	M.box(o + Vector3(0, 3.0, 0), Vector3(4.6 * k, 0.4, 7.0 * k), c, Masonry.ASHLAR)
	for i in 4:
		M.box(o + Vector3(0, 3.4 + i * 0.5, 0), Vector3((4.2 - i * 1.0) * k, 0.5, (6.4 - i * 1.5) * k), c.lightened(0.03 * i), Masonry.ASHLAR)
	for i in 4:
		M.box(p + Vector3(-7.5 * k - 0.2 - i * 0.36, 0, 0), Vector3(0.4, 0.96 - i * 0.24, 5.0), c, Masonry.ASHLAR)
	spots.temple = {at = p + Vector3(-7.5 * k - 3.0, 0, 0), face = -PI / 2.0}


## The travellers' inn: a court with arcades round it.
func _sarai(p: Vector3) -> void:
	var c: Color = pick(S.house)
	var w := 24.0
	_floor(p + Vector3(0, 0.02, 0), Vector2(12, 11))
	for i in 6:
		for q: float in [-1.0, 1.0]:
			var o := p + Vector3(q * 11.0, 0, -10.0 + i * 3.4)
			M.arch(o + Vector3(0, 0, 3.4 if q < 0 else 0.0) + Vector3(q * -0.0, 0, 0), Vector3(0, 0, -1.0 if q < 0 else 1.0), Vector3(-q, 0, 0), 3.4, 3.8, 2.3, 1.8, 0.9, 1.8, c, Masonry.PLASTER, Color(0.20, 0.13, 0.10), S.trim, 5)
	for i in 7:
		M.arch(p + Vector3(w / 2.0 - i * 3.43, 0, 9.5), Vector3(-1, 0, 0), Vector3(0, 0, -1), 3.43, 3.8, 2.3, 1.8, 0.9, 1.8, c, Masonry.PLASTER, Color(0.20, 0.13, 0.10), S.trim, 5)
	for s: Array in [[Vector3(-12.6, 0, 0), Vector3(3.0, 3.8, 21.0)], [Vector3(12.6, 0, 0), Vector3(3.0, 3.8, 21.0)], [Vector3(0, 0, 11.2), Vector3(28.0, 3.8, 3.2)]]:
		M.box(p + s[0] + Vector3(0, 3.8, 0), Vector3(s[1].x + 0.3, 0.25, s[1].z + 0.3), S.trim)
		M.solid(p + s[0], s[1])
	M.box(p + Vector3(-14.0, 0, 0.5), Vector3(0.3, 3.8, 24.0), c)
	M.box(p + Vector3(0, 0, 12.7), Vector3(28.0, 3.8, 0.3), c)
	for q: float in [-1.0, 1.0]:
		M.chhatri(p + Vector3(q * 11.5, 4.1, 10.5), 1.1, 1.8, S.trim, S.dome)
		M.box(p + Vector3(q * 5.0, 0, 2.0), Vector3(2.4, 0.42, 1.3), S.wood, Masonry.WOOD)      # string beds
		M.box(p + Vector3(q * 5.0, 0.42, 2.0), Vector3(2.2, 0.06, 1.1), Color(0.84, 0.76, 0.60), Masonry.CLOTH)


# --- The village -------------------------------------------------------------

const HUTS := {mughal = "mud", hill = "mud", rajput = "round", deccani = "flat", maratha = "tile", forest = "painted", southern = "tile", malabar = "tile", eastern = "curved", ahom = "stilts", firangi = "tile", newar = "tile", ladakhi = "flat", arakan = "stilts"}
const TREE_OF := {mughal = "broad", hill = "broad", deccani = "babul", maratha = "broad", southern = "palm", malabar = "palm", firangi = "palm", eastern = "palm", rajput = "babul", forest = "sal", ahom = "palm", newar = "broad", arakan = "palm"}


func _village() -> void:
	half = Vector2(46, 46)
	start = Vector3(rng.randf_range(-3, 3), 0, -34)
	var kind: String = "round" if land == "desert" else HUTS[S.kind]
	_well(Vector3(5.5, 0, 1.5))
	# The big tree with a platform round it
	var tree := Vector3(-5.0, 0, 5.0)
	M.lathe(tree, [Vector2(3.1, 0), Vector2(3.0, 0.75), Vector2(0.4, 0.75)], 10, Color(0.80, 0.66, 0.50), Masonry.MUD)
	M.solid(tree, Vector3(5.2, 0.8, 5.2))
	_trees([tree], "broad", 1.5)
	spots.headman = {at = tree + Vector3(0.6, 0, -4.3), face = PI}
	spots.square = {at = Vector3(1, 0, 0), face = 0.0}
	var shrine := Vector3(-15.0, 0, -13.0)
	var pond := Vector3.INF
	if S.kind in ["southern", "malabar", "firangi"]:
		# Two rows of houses facing each other down a street, with the temple at the end
		shrine = Vector3(0, 0, 33.0)
		for side: float in [-1.0, 1.0]:
			for i in 7:
				var z := -27.0 + i * 8.0
				if rng.randf() < 0.9:
					_hut(Vector3(side * 15.0, 0, z), -side * PI / 2.0, kind)
					await pace.rest()
				if i % 2 == 0 and rng.randf() < 0.8:
					_hut(Vector3(side * (29.0 + rng.randf() * 3.0), 0, z + rng.randf_range(-1, 1)), -side * PI / 2.0 + rng.randf_range(-0.3, 0.3), kind)
					await pace.rest()
		for x: float in [-9.6, 9.6]:
			ways.append([Vector3(x, 0, -28), Vector3(x, 0, 25)])
			ways.append([Vector3(x, 0, 25), Vector3(x, 0, -28)])
		ways.append([Vector3(-9, 0, -9), Vector3(9, 0, -9)])
	else:
		if S.kind in ["eastern", "ahom", "forest"]:
			pond = Vector3(19.0, 0, 13.0)
			_pond(pond)
		var n := int(clampf(size, 12, 18)) + (3 if pond != Vector3.INF else 0)
		var wild: bool = S.kind in ["forest", "maratha"]
		for i in n:
			var a := TAU * (i + 0.5) / n + rng.randf_range(-0.08, 0.08) - PI / 2.0
			if absf(wrapf(a + PI / 2.0, -PI, PI)) < 0.26:       # the way in
				continue
			var d := (16.2 if i % 2 else 25.0) + rng.randf_range(-1.2, 1.2)
			var at := Vector3(cos(a) * d, 0, sin(a) * d)
			if at.distance_to(pond) < 12.5 or at.distance_to(shrine) < 7.6:
				continue
			_hut(at, -a - PI / 2.0 + rng.randf_range(-0.2, 0.2) * (2.5 if wild else 1.0), kind)
			await pace.rest()
		for r: float in [9.5, 21.0]:
			for i in 6:
				var a0 := TAU * i / 6.0
				var a1 := TAU * (i + 1) / 6.0
				if pond != Vector3.INF and r > 10.0 and i in [0, 5]:
					continue
				ways.append([Vector3(cos(a0) * r, 0, sin(a0) * r), Vector3(cos(a1) * r, 0, sin(a1) * r)])
	for k in 5:
		var a := rng.randf() * TAU
		if S.kind in ["malabar", "firangi", "southern"]:
			a = [0.6, 0.9, 2.2, 2.5, 5.5][k]
		if absf(wrapf(a + PI / 2.0, -PI, PI)) < 0.6:       # not across the way in
			a += 1.4
		_haystack(Vector3(cos(a) * 36.0, 0, sin(a) * 36.0))
	for k in 6:
		_crops(Vector3((k % 3 - 1) * 34.0 + 4.0, 0, 46.0 + (k / 3) * 17.0))
		await pace.rest()
	_shrine(shrine)
	_cart(Vector3(1.2, 0, 11.8), 0.6)
	if TREE_OF.has(S.kind):
		var ts: Array = []
		for i in 9:
			var a := TAU * i / 9.0 + 0.3
			ts.append(Vector3(cos(a) * 40.0, 0, sin(a) * 39.0))
		for p: Vector3 in [Vector3(-22.5, 0, -20.0), Vector3(22.5, 0, -12.0), Vector3(-22.5, 0, 14.0)]:
			ts.append(p)
		_trees(ts, TREE_OF[S.kind])
	# The common: beasts at the trough, beds under the tree, grain on the threshing floor
	var trough := Vector3(7.4, 0, 5.4)
	M.box(trough, Vector3(2.6, 0.55, 0.9), Color(0.62, 0.55, 0.47), Masonry.STONE)
	M.box(trough + Vector3(0, 0.50, 0), Vector3(2.36, 0.06, 0.66), Color(0.16, 0.21, 0.20), Masonry.WATER)
	M.solid(trough, Vector3(2.6, 0.55, 0.9))
	_beast(trough + Vector3(0.6, 0, 1.75), PI + 0.1, "zebu", 0.62)
	if rng.randf() < 0.7:
		_beast(trough + Vector3(-0.7, 0, 1.8), PI - 0.12, "buffalo", 0.60)
	_charpoy(tree + Vector3(3.9, 0, 1.0), 1.4)
	_charpoy(tree + Vector3(-1.2, 0, 4.2), 0.1)
	for i in 4:
		_pot(Vector3(4.0 - i * 0.55, 0, 3.4 + 0.3 * (i % 2)), rng.randf_range(0.7, 0.95))
	var far_ := Vector3(-13.0, 0, 1.0) if S.kind not in ["southern", "malabar", "firangi"] else Vector3(0, 0, 19.0)
	for i in 3:
		_beast(far_ + Vector3(rng.randf_range(-2.5, 2.5), 0, i * 3.4 - 3.4), rng.randf() * TAU, "buffalo" if i == 2 and land != "desert" else "zebu")
	spots.gate = {at = start, face = 0.0}
	spots.store = {at = Vector3(9.0, 0, -7.0), face = -2.2}
	spots.young = {at = Vector3(-3.0, 0, -11.0), face = 0.5}


func _pond(p: Vector3) -> void:
	M.lathe(p, [Vector2(8.6, 0.0), Vector2(7.6, 0.32), Vector2(6.8, 0.10)], 16, Color(0.52, 0.42, 0.30), Masonry.MUD)
	M.lathe(p, [Vector2(6.9, 0.14), Vector2(0.0, 0.14)], 16, Color(0.26, 0.40, 0.34), Masonry.WATER)
	for i in 14:
		var a := i * 2.4
		var d := 1.5 + (i * 37 % 50) / 10.0
		M.lathe(p + Vector3(cos(a) * d, 0.15, sin(a) * d), [Vector2(0.42, 0), Vector2(0.0, 0.03)], 7, Color(0.28, 0.48, 0.22))
		if i % 3 == 0:
			M.lathe(p + Vector3(cos(a) * d, 0.18, sin(a) * d), [Vector2(0.05, 0), Vector2(0.18, 0.15), Vector2(0.05, 0.22)], 6, Color(0.94, 0.70, 0.78))
	M.solid(p, Vector3(12.4, 0.5, 12.4))


## kind: mud (a hipped thatch or flat roof), round, flat (stone), tile, painted (mud, with white figures), curved, stilts
func _hut(at: Vector3, angle: float, kind := "mud") -> void:
	M.place(at, angle)
	var c: Color = [Color(0.76, 0.58, 0.42), Color(0.72, 0.54, 0.40), Color(0.82, 0.70, 0.56), Color(0.70, 0.50, 0.38)][rng.randi() % 4]
	if land == "mountain":
		c = Color(0.56, 0.42, 0.32)
	var Z := Vector3(0, 0, 1)
	if kind == "round" and rng.randf() < 0.7:
		var n := 1 + rng.randi() % 2
		for i in n:
			var q := Vector3((i - (n - 1) / 2.0) * 5.0, 0, 0)
			var r := rng.randf_range(1.9, 2.3)
			M.lathe(q, [Vector2(r, 0), Vector2(r * 0.97, 2.0)], 14, c, Masonry.MUD)
			M.lathe(q + Vector3(0, 0.15, 0), [Vector2(r * 1.012, 0), Vector2(r * 1.012, 0.4)], 14, Color(0.93, 0.88, 0.78), Masonry.MUD)
			M.lathe(q + Vector3(0, 1.65, 0), [Vector2(r * 1.40, 0), Vector2(r * 0.85, r * 0.55), Vector2(r * 0.35, r * 1.1), Vector2(0.04, r * 1.4)], 14, Color(0.72, 0.60, 0.40), Masonry.THATCH)
			M.lathe(q + Vector3(0, 1.64, 0), [Vector2(r * 1.40, 0), Vector2(r * 0.9, 0.2)], 14, Color(0.34, 0.27, 0.18), Masonry.THATCH)
			var wood := Color(0.44, 0.33, 0.23)
			M.box(q + Vector3(0, 0, r * 0.90), Vector3(1.62, 1.92, 0.34), c.lightened(0.05), Masonry.MUD)       # the thick jamb that holds the door
			_door(q + Vector3(0, 0.02, r * 0.90 + 0.17), Color(0.90, 0.85, 0.75), wood)
			_disc_ring(q, r, Color(0.90, 0.85, 0.75))
			M.lathe(q + Vector3(0, 1.65 + r * 1.36, 0), [Vector2(0.20, 0), Vector2(0.24, 0.12), Vector2(0.10, 0.30), Vector2(0.02, 0.42)], 9, Color(0.50, 0.40, 0.27), Masonry.THATCH)
			M.solid(q, Vector3(r * 1.8, 2.2, r * 1.8))
		_floor(Vector3(0, 0.025, 3.3), Vector2(3.4, 1.9), Masonry.EARTH, c.lerp(Color(0.72, 0.60, 0.46), 0.6))
		for q: float in [-1.0, 1.0]:           # a low wall round the yard, whitewashed along the top
			M.box(Vector3(q * 3.9, 0, 3.0), Vector3(0.30, 0.75, 3.6), c, Masonry.MUD)
			M.box(Vector3(q * 3.9, 0.75, 3.0), Vector3(0.38, 0.08, 3.66), Color(0.86, 0.80, 0.70), Masonry.MUD)
			M.solid(Vector3(q * 3.9, 0, 3.0), Vector3(0.35, 0.8, 3.6))
		if n == 1 and rng.randf() < 0.5:
			_charpoy(Vector3(2.7, 0, 3.0), 1.5)
		for i in 3:
			if rng.randf() < 0.6:
				_pot(Vector3(-3.2 + i * 0.5, 0, 1.9 + 0.3 * (i % 2)), rng.randf_range(0.6, 0.9))
		if rng.randf() < 0.3:
			_beast(Vector3(5.0, 0, 2.6), rng.randf() * TAU)
		M.place(Vector3.ZERO)
		return
	if kind == "stilts":
		var w := rng.randf_range(6.0, 8.5)
		var wood := Color(0.46, 0.32, 0.20)
		for x in 4:
			for z in 3:
				M.box(Vector3((x - 1.5) * w / 3.3, 0, (z - 1) * 2.1), Vector3(0.2, 3.4, 0.2), wood, Masonry.WOOD)
		M.box(Vector3(0, 1.3, 0.4), Vector3(w, 0.16, 5.6), wood.lightened(0.12), Masonry.WOOD)
		M.box(Vector3(0, 1.46, -0.5), Vector3(w - 0.4, 2.0, 3.6), Color(0.74, 0.62, 0.42), Masonry.THATCH)
		_door(Vector3(w * 0.16, 1.46, 1.31), Color(0.66, 0.56, 0.38), wood.lightened(0.1))
		_barred(Vector3(-w * 0.22, 2.2, 1.31), Vector3(1, 0, 0), Vector3(0, 0, 1), wood.lightened(0.1), Color(0.66, 0.56, 0.38))
		M.trim = 2
		for i in 6:          # the bamboo frame that holds the matting
			M.box(Vector3(-w / 2.0 + 0.25 + i * (w - 0.5) / 5.0, 1.46, 1.33), Vector3(0.07, 2.0, 0.06), wood.lightened(0.2), Masonry.WOOD)
		for y: float in [1.95, 2.75]:
			M.box(Vector3(0, y, 1.32), Vector3(w - 0.4, 0.06, 0.04), wood.lightened(0.2), Masonry.WOOD)
		for q: float in [-1.0, 1.0]:        # a rail along the front, open at the steps
			for i in 2:
				var x0 := -w / 2.0 + 0.1 if q < 0.0 else w * 0.16 + 0.75
				var x1 := w * 0.16 - 0.75 if q < 0.0 else w / 2.0 - 0.1
				M.beam(Vector3(x0, 1.85 + i * 0.35, 3.1), Vector3(x1, 1.85 + i * 0.35, 3.1), 0.06, wood.lightened(0.15), Masonry.WOOD)
			M.beam(Vector3(w * 0.16 + q * 0.75, 1.46, 3.1), Vector3(w * 0.16 + q * 0.75, 2.3, 3.1), 0.09, wood, Masonry.WOOD)
		M.trim = 0
		var t := Color(0.58, 0.49, 0.33).lerp(Color(0.44, 0.39, 0.32), rng.randf())
		M.gable(Vector3(0, 3.3, 0.2), Vector2(w, 5.4), 2.5, t, Masonry.THATCH, 0.7, 0.88)
		M.beam(Vector3(-w * 0.52, 5.78, 0.2), Vector3(w * 0.52, 5.78, 0.2), 0.3, t.darkened(0.15), Masonry.THATCH)
		_ladder(Vector3(w * 0.16, 0, 3.85), Vector3(w * 0.16, 1.62, 3.2))
		if rng.randf() < 0.5:
			_beast(Vector3(-w * 0.1, 0, 0.2), rng.randf() * TAU, "buffalo" if rng.randf() < 0.5 else "zebu")
		_log_pile(Vector3(w * 0.38, 0, -0.6), PI / 2.0, 4)
		for i in 3:
			M.lathe(Vector3(-w * 0.3 + i * 0.6, 0, 0.3), [Vector2(0.10, 0), Vector2(0.26, 0.2), Vector2(0.12, 0.45)], 8, Color(0.62, 0.36, 0.23))
		M.solid(Vector3(0, 0, -0.1), Vector3(w, 3.4, 4.6))
		M.place(Vector3.ZERO)
		return
	var w := rng.randf_range(5.5, 7.5)
	var d := rng.randf_range(4.2, 5.2)
	var h := rng.randf_range(2.45, 2.8)
	var code := Masonry.MUD
	var wood := Color(0.40, 0.28, 0.19).lerp(Color(0.52, 0.44, 0.36), rng.randf())
	if kind == "tile":
		c = Color(pick(S.house)).lerp(Color(0.80, 0.74, 0.64), 0.35)
		code = Masonry.OLD if rng.randf() < 0.4 else Masonry.PLASTER
		w += 0.8
	elif kind == "flat":
		c = [Color(0.60, 0.54, 0.47), Color(0.54, 0.48, 0.43), Color(0.70, 0.62, 0.52)][rng.randi() % 3]
		code = Masonry.RUBBLE if rng.randf() < 0.6 else Masonry.STONE
	elif kind != "painted" and rng.randf() < 0.3:       # limewashed, some time ago
		c = Color(pick(["d9cdb6", "cdbb98", "c9a77c", "b7b6a4"]))
	M.box(Vector3.ZERO, Vector3(w, h, d), c, code)
	M.solid(Vector3.ZERO, Vector3(w, h, d))
	var F := d / 2.0
	var X := Vector3(1, 0, 0)
	var earth := c.lerp(Color(0.62, 0.50, 0.38), 0.6)
	# The raised floor in front, with a rounded lip and a step
	M.box(Vector3(0, 0, F + 0.8), Vector3(w, 0.35, 1.6), earth, Masonry.MUD, earth.lightened(0.06))
	M.box(Vector3(0, 0, F + 1.8), Vector3(1.5, 0.17, 0.45), earth.darkened(0.06), Masonry.MUD)
	# The door, with the colour round it that the family gives it each year
	var side := 0.0 if rng.randf() < 0.5 else (w * 0.16 if rng.randf() < 0.5 else -w * 0.16)
	var lime := Color(0.88, 0.83, 0.73) if kind != "flat" else c.lightened(0.08)
	_door(Vector3(side, 0.35, F), lime, wood)
	for q: float in [-1.0, 1.0]:
		_barred(Vector3(side + q * w * (0.33 - 0.10 * q * signf(side)), 1.2, F), X, Z, wood, lime)
	if kind == "painted":        # white figures on red mud
		M.quad(Vector3(-w / 2.0, 0.36, F + 0.012), Vector3(w / 2.0, 0.36, F + 0.012), Vector3(w / 2.0, 2.2, F + 0.012), Vector3(-w / 2.0, 2.2, F + 0.012), Z, Color(0.62, 0.36, 0.25), Masonry.MUD)
		_dancers(w, side, F + 0.02)
	elif kind != "flat":
		var band := Color(pick(["8c4a34", "a06a3c", "6f7f78", "7a5a44", "94a0a0", "b08a50"])).lerp(c, 0.35)
		M.quad(Vector3(-w / 2.0, 0.36, F + 0.012), Vector3(w / 2.0, 0.36, F + 0.012), Vector3(w / 2.0, 0.86, F + 0.012), Vector3(-w / 2.0, 0.86, F + 0.012), Z, band, code)
		if rng.randf() < 0.6:
			_border(w, side, F + 0.02, lime)
	# The other three walls: small high windows, fuel drying, wood stacked up
	for q: float in [-1.0, 1.0]:
		var n := Vector3(q, 0, 0)
		if rng.randf() < 0.6:
			_barred(Vector3(q * w / 2.0, 1.55, rng.randf_range(-0.8, 0.8)), Vector3(0, 0, -q), n, wood, lime, 0.5)
		if rng.randf() < 0.45 and kind != "stilts":
			_dung(Vector3(q * (w / 2.0 + 0.02), 0.55, -d * 0.38), Vector3(0, 0, 1), n, d * 0.7)
		elif rng.randf() < 0.5:
			_log_pile(Vector3(q * (w / 2.0 + 0.32), 0, 0.2), PI / 2.0, 3)
	_barred(Vector3(w * 0.2, 1.55, -F), Vector3(-1, 0, 0), Vector3(0, 0, -1), wood, lime, 0.5)
	# A lean-to at the side for the animals
	var lean := 0.0
	if rng.randf() < 0.5:
		lean = 1.0 if rng.randf() < 0.5 else -1.0
		_lean_to(Vector3(lean * w / 2.0, 0, -0.3), lean, d - 1.0, h, kind, c, wood)
	var posts := 3 + int(w > 6.6)
	var thatch := [Color(0.60, 0.50, 0.34), Color(0.52, 0.44, 0.32), Color(0.66, 0.55, 0.36), Color(0.46, 0.40, 0.32)][rng.randi() % 4] as Color
	if land == "mountain":
		thatch = Color(0.44, 0.36, 0.28)
	var flat_ := kind in ["flat", "round"] or land in ["desert", "hills"] and kind == "mud" or kind == "mud" and rng.randf() < 0.3
	var eave := 2.16
	for i in posts:
		var x := -w / 2.0 + 0.25 + i * (w - 0.5) / (posts - 1)
		if absf(x - side) < 0.7:
			continue
		M.beam(Vector3(x, 0.35, F + 1.42), Vector3(x + rng.randf_range(-0.05, 0.05), eave, F + 1.42), 0.13, wood, Masonry.WOOD)
		for q: float in [-1.0, 1.0]:
			M.beam(Vector3(x, eave - 0.34, F + 1.42), Vector3(x + q * 0.32, eave, F + 1.42), 0.07, wood, Masonry.WOOD)
	M.beam(Vector3(-w / 2.0 - 0.15, eave + 0.05, F + 1.42), Vector3(w / 2.0 + 0.15, eave + 0.03, F + 1.42), 0.14, wood, Masonry.WOOD)
	if kind == "tile":
		M.gable(Vector3(0, h - 0.05, 0.5), Vector2(w, d + 1.6), 2.0 * S.get("steep", 1.0), _tile(), Masonry.TILES, 0.5, 0.72)
	elif kind == "curved":
		M.bangla(Vector3(0, h - 0.12, 0.4), Vector2(w, d + 1.4), 1.9, thatch, Masonry.THATCH)
	elif flat_:        # a flat roof of beams and beaten earth, with a low wall round it, and life going on up there
		var rim := c.darkened(0.05)
		M.box(Vector3(0, h, 0), Vector3(w + 0.16, 0.22, d + 0.16), c.darkened(0.16), code)
		for q: float in [-1.0, 1.0]:
			M.box(Vector3(q * w / 2.0, h + 0.22, 0), Vector3(0.26, 0.30, d + 0.16), rim, code)
			M.box(Vector3(0, h + 0.22, q * F), Vector3(w - 0.2, 0.30 if q < 0.0 else 0.22, 0.26), rim, code)
		M.trim = 3
		for i in int(w / 0.62):
			M.box(Vector3(-w / 2.0 + 0.4 + i * 0.62, h - 0.16, F + 0.10), Vector3(0.12, 0.12, 0.5), wood, Masonry.WOOD)
		M.trim = 0
		_slope(Vector3(-w / 2.0 - 0.25, h - 0.2, F), Vector3(w / 2.0 + 0.25, h - 0.2, F), Vector3(0, -0.5, 1.95), thatch)
		if rng.randf() < 0.6:
			_ladder(Vector3(w / 2.0 - 0.9, 0.0, F + 2.5) if lean != 1.0 and rng.randf() < 0.3 else Vector3(-w * 0.2, 0, -F - 1.0), Vector3(-w * 0.2, h + 0.75, -F - 0.06))
		match rng.randi() % 4:
			0: M.quad(Vector3(-1.5, h + 0.25, -1.2), Vector3(0.6, h + 0.25, -1.2), Vector3(0.6, h + 0.25, 0.5), Vector3(-1.5, h + 0.25, 0.5), Vector3.UP, Color(0.60, 0.16, 0.10), Masonry.EARTH)       # chillies in the sun
			1:
				for i in 4:
					_sheaf(Vector3(-w * 0.3 + i * 0.7, h + 0.2, -0.6 + 0.2 * (i % 2)), 1.0, thatch.lightened(0.15))
			2: _pot(Vector3(w * 0.3, h + 0.2, 0.3), 1.2)
	else:
		_hipped(Vector2(w, d), h, thatch)
	_front_yard(w, F, c, code, kind, lean)
	M.place(Vector3.ZERO)


func _tile() -> Color:
	return Color(pick(["7f5646", "72503f", "8f6a58", "6c5448", "7a5c4e"]))


## A plank door in a wooden frame, with a wash of lime round it.
func _door(o: Vector3, lime: Color, wood: Color) -> void:
	var X := Vector3(1, 0, 0)
	var n := Vector3(0, 0, 1)
	var z := n * 0.016
	M.quad(o + z - X * 0.86, o + z + X * 0.86, o + z + X * 0.80 + Vector3(0, 2.10, 0), o + z - X * 0.80 + Vector3(0, 2.10, 0), n, lime, Masonry.MUD)
	var paint := Color(pick(["6a4a34", "4f6a64", "7a3a2c", "5a4a3c", "3f5870", "6a4a34"]))
	if rng.randf() < 0.35:       # standing open on a dark room
		M.quad(o + n * 0.03 - X * 0.44, o + n * 0.03 + X * 0.44, o + n * 0.03 + X * 0.44 + Vector3(0, 1.74, 0), o + n * 0.03 - X * 0.44 + Vector3(0, 1.74, 0), n, Color(0.09, 0.07, 0.06))
		for q: float in [-1.0, 1.0]:
			var e := o + n * 0.04 + X * q * 0.44
			var t := e + n * 0.40 + X * q * 0.14
			M.quad(e, t, t + Vector3(0, 1.72, 0), e + Vector3(0, 1.72, 0), X * -q, paint, Masonry.DOOR, Vector2.ZERO, Vector2(0.44, 1.72))
	else:
		M.quad(o + n * 0.03 - X * 0.44, o + n * 0.03 + X * 0.44, o + n * 0.03 + X * 0.44 + Vector3(0, 1.74, 0), o + n * 0.03 - X * 0.44 + Vector3(0, 1.74, 0), n, paint, Masonry.DOOR, Vector2(-0.44, 0), Vector2(0.44, 1.74))
	for q: float in [-1.0, 1.0]:
		M.box(o + X * q * 0.50 + n * 0.05, Vector3(0.13, 1.76, 0.12), wood, Masonry.WOOD)
	M.box(o + n * 0.06 + Vector3(0, 1.74, 0), Vector3(1.36, 0.15, 0.15), wood.darkened(0.08), Masonry.WOOD)
	M.trim = 3
	for i in 9:       # mango leaves on a string over the door
		var x := -0.56 + i * 0.14
		var y := 1.72 - 0.10 * (1.0 - pow(x / 0.56, 2.0))
		M.quad(o + Vector3(x - 0.035, y, 0.15), o + Vector3(x + 0.035, y, 0.15), o + Vector3(x, y - 0.16, 0.16), o + Vector3(x, y - 0.16, 0.16), n, Color(0.34, 0.42, 0.20) if i % 3 else Color(0.84, 0.50, 0.14), Masonry.CLOTH)
	M.trim = 0


## A small window with wooden bars, and sometimes a pair of shutters. o is the middle of its sill.
func _barred(o: Vector3, r: Vector3, n: Vector3, wood: Color, lime: Color, k := 0.72) -> void:
	var u := Vector3.UP
	var e := k / 2.0
	var t := k * 1.05
	M.quad(o + n * 0.014 - r * (e + 0.16) - u * 0.14, o + n * 0.014 + r * (e + 0.16) - u * 0.14, o + n * 0.014 + r * (e + 0.16) + u * (t + 0.16), o + n * 0.014 - r * (e + 0.16) + u * (t + 0.16), n, lime, Masonry.MUD)
	M.quad(o + n * 0.02 - r * e, o + n * 0.02 + r * e, o + n * 0.02 + r * e + u * t, o + n * 0.02 - r * e + u * t, n, Color(0.07, 0.055, 0.05))
	M.trim = 3
	for i in 4:
		M.box(o + n * 0.05 + r * (-e + k * (i + 0.5) / 4.0), _span(r, n, 0.045, t, 0.04), wood, Masonry.WOOD)
	for q: float in [-1.0, 1.0]:
		M.box(o + n * 0.05 + r * q * (e + 0.04), _span(r, n, 0.09, t, 0.10), wood, Masonry.WOOD)
	M.box(o + n * 0.06 + u * t, _span(r, n, k + 0.34, 0.11, 0.13), wood.darkened(0.06), Masonry.WOOD)
	M.box(o + n * 0.07 - u * 0.09, _span(r, n, k + 0.26, 0.09, 0.17), wood, Masonry.WOOD)
	if k > 0.6 and rng.randf() < 0.55:
		var paint := Color(pick(["6a4a34", "4f6a64", "7a3a2c", "3f5870"]))
		for q: float in [-1.0, 1.0]:
			var a := o + n * 0.10 + r * q * (e + 0.05)
			var b := a + r * q * k * 0.44 + n * 0.12
			M.quad(a, b, b + u * t, a + u * t, n, paint, Masonry.DOOR, Vector2.ZERO, Vector2(k * 0.5, t))
	M.trim = 0


## A row of painted points and dots over the band at the foot of the wall.
func _border(w: float, side: float, z: float, ink: Color) -> void:
	M.trim = 3
	var n := Vector3(0, 0, 1)
	var k := int(w / 0.30)
	for i in k:
		var x := -w / 2.0 + 0.15 + i * (w - 0.3) / (k - 1)
		if absf(x - side) < 0.9:
			continue
		M.quad(Vector3(x - 0.13, 0.88, z), Vector3(x + 0.13, 0.88, z), Vector3(x, 1.05, z), Vector3(x, 1.05, z), n, ink)
		M.quad(Vector3(x - 0.025, 1.09, z), Vector3(x + 0.025, 1.09, z), Vector3(x + 0.025, 1.14, z), Vector3(x - 0.025, 1.14, z), n, ink)
	M.trim = 0


func _dancers(w: float, side: float, z: float) -> void:
	M.trim = 3
	var n := Vector3(0, 0, 1)
	var ink := Color(0.90, 0.86, 0.77)
	for i in int(w / 0.5):
		var x := -w / 2.0 + 0.35 + i * 0.5
		if absf(x - side) < 1.0 or absf(absf(x - side) - w * 0.33) < 0.62:
			continue
		var y := 0.72 + 0.12 * (i % 2)
		for t: Array in [[0.16, 0.34, 0.11, 0.0], [0.34, 0.54, 0.0, 0.11]]:      # two triangles, as the Warli draw a body
			M.quad(Vector3(x - t[2], y + t[0], z), Vector3(x + t[2], y + t[0], z), Vector3(x + t[3], y + t[1], z), Vector3(x - t[3], y + t[1], z), n, ink)
		for l: Array in [[-0.04, 0.16, -0.11, 0.0], [0.04, 0.16, 0.12, 0.0], [-0.10, 0.53, -0.24, 0.42], [0.10, 0.53, 0.25, 0.64]]:
			M.quad(Vector3(x + l[0] - 0.012, y + l[1], z), Vector3(x + l[0] + 0.012, y + l[1], z), Vector3(x + l[2] + 0.012, y + l[3], z), Vector3(x + l[2] - 0.012, y + l[3], z), n, ink)
		_disc(Vector3(x, y + 0.61, z), Vector3(1, 0, 0), n, 0.055, ink)
	M.quad(Vector3(-w / 2.0, 2.12, z), Vector3(w / 2.0, 2.12, z), Vector3(w / 2.0, 2.18, z), Vector3(-w / 2.0, 2.18, z), n, ink)
	M.trim = 0


## Triangles and dots painted round a round house.
func _disc_ring(q: Vector3, r: float, ink: Color) -> void:
	M.trim = 3
	var k := 30
	for i in k:
		var a := (i + 0.5) * TAU / k
		var n := Vector3(cos(a), 0, sin(a))
		if n.z > 0.86:
			continue
		var s := Vector3(-n.z, 0, n.x) * 0.15
		var o := q + n * (r * 1.005 + 0.012)
		M.quad(o - s + Vector3(0, 0.58, 0), o + s + Vector3(0, 0.58, 0), o + Vector3(0, 0.80, 0), o + Vector3(0, 0.80, 0), n, ink)
		_disc(o + Vector3(0, 1.0, 0), s.normalized(), n, 0.04, ink)
	M.trim = 0


func _disc(c: Vector3, r: Vector3, n: Vector3, rad: float, col: Color, code := Masonry.PLASTER) -> void:
	var at := func(i: int) -> Vector3: return c + (r * cos(i * TAU / 8.0) + Vector3.UP * sin(i * TAU / 8.0)) * rad
	for i: int in [0, 2, 4, 6]:
		M.quad(c, at.call(i), at.call(i + 1), at.call(i + 2), n, col, code)


## Cakes of fuel slapped on a wall to dry.
func _dung(o: Vector3, r: Vector3, n: Vector3, w: float) -> void:
	M.trim = 3
	for row in 3:
		for i in int(w / 0.34):
			if rng.randf() < 0.14:
				continue
			_disc(o + r * (i * 0.34 + 0.15 * (row % 2)) + Vector3(0, row * 0.33 + rng.randf_range(-0.03, 0.03), 0), r, n, rng.randf_range(0.11, 0.145), Color(0.38, 0.29, 0.20).lightened(rng.randf() * 0.08), Masonry.EARTH)
	M.trim = 0


func _log_pile(p: Vector3, angle: float, rows := 2) -> void:
	M.fine = true
	var a := Vector3(cos(angle), 0, -sin(angle))
	var b := Vector3(-a.z, 0, a.x)
	for row in rows:
		for i in 4 - row % 2:
			var o := p + b * ((i - 1.5 + 0.5 * (row % 2)) * 0.14) + Vector3(0, 0.07 + row * 0.125, 0)
			var l := rng.randf_range(0.55, 0.75)
			M.beam(o - a * l, o + a * l, 0.12, Color(0.42, 0.32, 0.23).lightened(rng.randf() * 0.12), Masonry.WOOD)
	M.fine = false


func _sheaf(p: Vector3, k: float, col: Color) -> void:
	M.lathe(p, [Vector2(0.26 * k, 0), Vector2(0.15 * k, 0.45 * k), Vector2(0.28 * k, 0.95 * k), Vector2(0.0, 0.85 * k)], 9, col, Masonry.THATCH)


## Two poles and rungs, leaning.
func _ladder(foot: Vector3, top: Vector3) -> void:
	var wood := Color(0.48, 0.38, 0.27)
	var d := top - foot
	var r := Vector3(d.z, 0, -d.x).normalized() * 0.21 if absf(d.x) + absf(d.z) > 0.01 else Vector3(0.21, 0, 0)
	M.fine = true
	M.beam(foot - r, top - r * 0.85, 0.07, wood, Masonry.WOOD)
	M.beam(foot + r, top + r * 0.85, 0.07, wood, Masonry.WOOD)
	var k := int(d.length() / 0.32)
	for i in range(1, k):
		var o := foot + d * (float(i) / k)
		M.beam(o - r * 1.15, o + r * 1.15, 0.045, wood.lightened(0.06), Masonry.WOOD)
	M.fine = false


## A sloping cover of thatch: a and b are its upper corners, down is how it falls.
func _slope(a: Vector3, b: Vector3, down: Vector3, col: Color, code := Masonry.THATCH) -> void:
	var n := (b - a).cross(down)
	if n.y < 0.0:
		n = -n
	var u := Vector3(0, 0.13, 0)
	M.quad(a + down + u, b + down + u, b + u, a + u, n, col, code)
	M.quad(a + down - u * 0.4, b + down - u * 0.4, b - u * 0.4, a - u * 0.4, -n, col.darkened(0.45), code)
	M.quad(a + down - u * 0.4, b + down - u * 0.4, b + down + u, a + down + u, Vector3(down.x, 0, down.z), col.darkened(0.2), code)
	for e: Array in [[a, a - b], [b, b - a]]:
		M.quad(e[0] - u * 0.4, e[0] + down - u * 0.4, e[0] + down + u, e[0] + u, e[1], col.darkened(0.2), code)


func _lean_to(o: Vector3, q: float, d: float, h: float, kind: String, c: Color, wood: Color) -> void:
	var wide := rng.randf_range(2.0, 2.6)
	var col := _tile() if kind == "tile" else Color(0.55, 0.46, 0.33)
	_slope(o + Vector3(0, h - 0.15, -d / 2.0 - 0.3), o + Vector3(0, h - 0.15, d / 2.0 + 0.3), Vector3(q * (wide + 0.3), -0.72, 0), col, Masonry.TILES if kind == "tile" else Masonry.THATCH)
	for i in 3:
		var z := -d / 2.0 + i * d / 2.0
		M.beam(o + Vector3(q * wide, 0, z), o + Vector3(q * wide, h - 0.82, z), 0.12, wood, Masonry.WOOD)
	M.beam(o + Vector3(q * wide, h - 0.84, -d / 2.0 - 0.2), o + Vector3(q * wide, h - 0.84, d / 2.0 + 0.2), 0.11, wood, Masonry.WOOD)
	M.box(o + Vector3(q * wide / 2.0, 0, -d / 2.0), Vector3(wide, h - 0.75, 0.22), c.darkened(0.06), Masonry.MUD)
	if rng.randf() < 0.5:        # a manger with cut fodder
		M.box(o + Vector3(q * 0.45, 0, 0.1), Vector3(0.7, 0.55, 1.7), c.darkened(0.1), Masonry.MUD)
		M.box(o + Vector3(q * 0.45, 0.5, 0.1), Vector3(0.5, 0.13, 1.5), Color(0.56, 0.52, 0.26), Masonry.THATCH)
		_beast(o + Vector3(q * (wide * 0.5 + 0.5), 0, d / 2.0 - 0.2), PI + q * 0.5)
	else:
		_log_pile(o + Vector3(q * 0.6, 0, -d * 0.2), 0.0 if wide > 2.2 else PI / 2.0, 4)
		for i in 3:
			_sheaf(o + Vector3(q * (wide - 0.5), 0, -d * 0.3 + i * 0.55), 1.1, Color(0.66, 0.57, 0.36))
	M.solid(o + Vector3(q * wide / 2.0, 0, -0.3), Vector3(wide, h - 0.8, d * 0.8))


## A hipped roof of thatch, thick at the eaves, tied down along the ridge.
func _hipped(s: Vector2, h: float, t: Color) -> void:
	var y0 := h - 0.35
	var y1 := h + 1.9
	var f := s.y / 2.0 + 1.8
	var b := -s.y / 2.0 - 0.6
	var x := s.x / 2.0 + 0.6
	var u := Vector3(0, 0.2, 0)
	M.quad(Vector3(-x, y0, f), Vector3(x, y0, f), Vector3(x * 0.66, y1, 0), Vector3(-x * 0.66, y1, 0), Vector3(0, 1, 0.9), t, Masonry.THATCH)
	M.quad(Vector3(-x, y0, b), Vector3(x, y0, b), Vector3(x * 0.66, y1, 0), Vector3(-x * 0.66, y1, 0), Vector3(0, 1, -0.9), t, Masonry.THATCH)
	for q: float in [-1.0, 1.0]:
		M.quad(Vector3(q * x, y0, f), Vector3(q * x, y0, b), Vector3(q * x * 0.66, y1, 0), Vector3(q * x * 0.66, y1, 0), Vector3(q, 0.6, 0), t.darkened(0.06), Masonry.THATCH)
		M.quad(Vector3(q * x, y0, f) - u, Vector3(q * x, y0, b) - u, Vector3(q * x, y0, b), Vector3(q * x, y0, f), Vector3(q, 0, 0), t.darkened(0.2), Masonry.THATCH)
	for z: Array in [[f, 1.0], [b, -1.0]]:
		M.quad(Vector3(-x, y0, z[0]) - u, Vector3(x, y0, z[0]) - u, Vector3(x, y0, z[0]), Vector3(-x, y0, z[0]), Vector3(0, 0, z[1]), t.darkened(0.2), Masonry.THATCH)
	M.quad(Vector3(-x, y0 - 0.02, b), Vector3(x, y0 - 0.02, b), Vector3(x, y0 - 0.02, f), Vector3(-x, y0 - 0.02, f), Vector3.DOWN, t.darkened(0.45), Masonry.THATCH)
	M.beam(Vector3(-x * 0.68, y1, 0), Vector3(x * 0.68, y1, 0), 0.34, t.darkened(0.16), Masonry.THATCH)
	M.trim = 3
	for i in 5:
		var at := -x * 0.6 + i * x * 0.3
		M.beam(Vector3(at - 0.16, y1 - 0.26, 0.34), Vector3(at + 0.16, y1 + 0.24, -0.02), 0.05, Color(0.44, 0.34, 0.24), Masonry.WOOD)
		M.beam(Vector3(at + 0.16, y1 - 0.26, 0.34), Vector3(at - 0.16, y1 + 0.24, -0.02), 0.05, Color(0.44, 0.34, 0.24), Masonry.WOOD)
	M.trim = 0


## In front of the house: a wall or a fence at the sides, a bed, pots, whatever was being done.
func _front_yard(w: float, F: float, c: Color, code: int, kind: String, lean: float) -> void:
	for q: float in [-1.0, 1.0]:
		if q == lean or rng.randf() < 0.25:
			continue
		var x := q * (w / 2.0 + 0.35)
		var long := rng.randf_range(2.6, 3.6)
		if kind in ["painted", "curved"] or rng.randf() < 0.45:
			_fence(Vector3(x, 0, F + 0.2), Vector3(x, 0, F + 0.2 + long))
		else:
			var t := rng.randf_range(0.7, 1.05)
			M.box(Vector3(x, 0, F + 0.2 + long / 2.0), Vector3(0.32, t, long), c.darkened(0.04), code)
			M.box(Vector3(x, t, F + 0.2 + long / 2.0), Vector3(0.42, 0.09, long + 0.08), c.darkened(0.14), Masonry.MUD)
		M.solid(Vector3(x, 0, F + 0.2 + long / 2.0), Vector3(0.35, 0.9, long))
	for i in 3:          # water pots on the raised floor
		if rng.randf() < 0.6:
			_pot(Vector3(w / 2.0 - 0.6 - i * 0.5, 0.35, F + 0.4), rng.randf_range(0.6, 0.85))
	if S.kind in ["southern", "malabar"]:
		_kolam(Vector3(0, 0.05, F + 2.9))
	if rng.randf() < 0.45:
		_charpoy(Vector3(-w / 4.0 * (1.0 if rng.randf() < 0.5 else -1.0), 0, F + 2.6), rng.randf_range(-0.3, 0.3))
	M.fine = true
	for i in 3:
		var g := Vector3(rng.randf_range(-w / 2.0, w / 2.0), 0, F + rng.randf_range(2.1, 3.2))
		match rng.randi() % 8:
			0: _sack(g, 0.7)
			1: M.prop("wicker_basket_02", g, rng.randf() * TAU, 1.4)
			2: M.prop("wooden_bucket_01", g, 0.0, 0.9)
			3: _pot(g, 0.9)
			4: M.prop("spinning_whorl_01", g, rng.randf() * TAU, 0.8)
			5: _log_pile(g, rng.randf() * 3.0, 2)
			6:          # a stone mortar and its pestle
				M.lathe(g, [Vector2(0.22, 0), Vector2(0.26, 0.28), Vector2(0.20, 0.30), Vector2(0.12, 0.14), Vector2(0.0, 0.13)], 12, Color(0.50, 0.47, 0.43), Masonry.STONE)
				M.beam(g + Vector3(0, 0.15, 0), g + Vector3(0.3, 1.2, 0.1), 0.06, Color(0.44, 0.32, 0.22), Masonry.WOOD)
			7:          # a hearth, with ash and soot
				M.lathe(g, [Vector2(0.28, 0), Vector2(0.26, 0.22), Vector2(0.17, 0.23), Vector2(0.14, 0.05), Vector2(0.0, 0.05)], 10, Color(0.40, 0.31, 0.25), Masonry.MUD)
				_pot(g + Vector3(0, 0.20, 0), 0.55, Color(0.17, 0.14, 0.12))
	M.fine = false
	M.trim = 0


## A string bed on turned legs.
func _charpoy(p: Vector3, angle: float) -> void:
	var b := Basis(Vector3.UP, angle)
	var wood := Color(0.44, 0.31, 0.21)
	M.fine = true
	for x: float in [-0.92, 0.92]:
		for z: float in [-0.44, 0.44]:
			M.lathe(p + b * Vector3(x, 0, z), [Vector2(0.03, 0), Vector2(0.05, 0.16), Vector2(0.035, 0.28), Vector2(0.055, 0.42), Vector2(0.0, 0.50)], 7, wood, Masonry.WOOD)
		M.beam(p + b * Vector3(x, 0.38, -0.44), p + b * Vector3(x, 0.38, 0.44), 0.06, wood, Masonry.WOOD)
	for z: float in [-0.44, 0.44]:
		M.beam(p + b * Vector3(-0.92, 0.38, z), p + b * Vector3(0.92, 0.38, z), 0.06, wood, Masonry.WOOD)
	for y: Array in [[0.40, 1.0], [0.37, -1.0]]:
		M.quad(p + b * Vector3(-0.90, y[0], -0.42), p + b * Vector3(0.90, y[0], -0.42), p + b * Vector3(0.90, y[0], 0.42), p + b * Vector3(-0.90, y[0], 0.42), Vector3(0, y[1], 0), Color(0.74, 0.65, 0.48), Masonry.CLOTH)
	if rng.randf() < 0.6:       # a folded quilt
		M.box(p + b * Vector3(0.62, 0.41, 0), Vector3(0.40, 0.09, 0.60), Color(pick(["8a4a3a", "4f6a78", "b08a4a", "6a5a74"])), Masonry.CLOTH)
	M.fine = false


## Stakes with branches woven through them.
func _fence(a: Vector3, b: Vector3) -> void:
	var k := maxi(2, int(a.distance_to(b) / 0.55))
	var wood := Color(0.44, 0.35, 0.26)
	M.trim = 2
	for i in k + 1:
		var p := a.lerp(b, float(i) / k)
		M.beam(p, p + Vector3(rng.randf_range(-0.07, 0.07), rng.randf_range(0.95, 1.25), rng.randf_range(-0.07, 0.07)), 0.07, wood.lightened(rng.randf() * 0.1), Masonry.WOOD)
	for row in 5:
		for i in k:
			var off := Vector3(0.05, 0, 0) * (1.0 if (i + row) % 2 else -1.0)
			var y := 0.18 + row * 0.19
			M.beam(a.lerp(b, float(i) / k) + Vector3(0, y + rng.randf_range(-0.03, 0.03), 0) - off, a.lerp(b, float(i + 1) / k) + Vector3(0, y + rng.randf_range(-0.03, 0.03), 0) + off, 0.05, wood.lightened(rng.randf() * 0.16), Masonry.WOOD)
	M.trim = 0


## The pattern in rice flour that the women of the south draw before the door each morning.
func _kolam(p: Vector3) -> void:
	M.fine = true
	var ink := Color(0.93, 0.91, 0.86)
	for i in 8:
		var a := i * TAU / 8.0
		var d := Vector3(cos(a), 0, sin(a))
		var s := Vector3(-d.z, 0, d.x)
		for t: Array in [[0.10, 0.34, 0.11], [0.34, 0.60, 0.11]]:
			var w0: float = 0.0 if t[0] < 0.2 else t[2]
			var w1: float = t[2] - w0
			for q: float in [-1.0, 1.0]:
				M.quad(p + d * t[0] + s * q * w0, p + d * (t[0] + 0.02) + s * q * (w0 + 0.03), p + d * t[1] + s * q * (w1 + 0.03), p + d * (t[1] + 0.02) + s * q * w1, Vector3.UP, ink, Masonry.PLAIN)
	M.fine = false


const HIDES := ["d8cfc0", "c9bda8", "a89a88", "8a5f40", "6e4a34", "b48a62", "4a4038"]


## A cow or a buffalo, nodding and whisking its tail. turned: which way it faces.
func _beast(at: Vector3, angle: float, kind := "zebu", graze := -1.0) -> void:
	if Engine.has_meta("no_cattle"):
		return
	if herd.is_empty():
		var s: Node = load("res://assets/town/cattle.glb").instantiate()
		for n in s.get_children():
			if n is MeshInstance3D:
				herd[String(n.name)] = n.mesh
		s.free()
		hide_shader = Shader.new()
		hide_shader.code = HIDE.replace("%s", Look.COLOUR)
	var p := Basis(Vector3.UP, M.turn) * at + M.base
	var a := angle + M.turn
	M.solid(at, Vector3(0.9, 1.4, 1.1))
	var n := MeshInstance3D.new()
	n.mesh = herd[kind]
	n.position = Vector3(p.x * flip, p.y, p.z)
	n.rotation.y = a * flip
	n.scale = Vector3.ONE * rng.randf_range(0.88, 1.04)
	var m := ShaderMaterial.new()
	m.shader = hide_shader
	m.set_shader_parameter("coat", Color(pick(HIDES)) if kind == "zebu" else Color("2e2b2c").lightened(rng.randf() * 0.07))
	m.set_shader_parameter("phase", rng.randf() * 20.0)
	m.set_shader_parameter("graze", graze if graze >= 0.0 else (rng.randf_range(0.7, 1.0) if rng.randf() < 0.5 else rng.randf() * 0.25))
	n.material_override = m
	n.visibility_range_end = 90.0
	add_child(n)


static var herd := {}
static var hide_shader: Shader
const HIDE := "
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back;
uniform vec3 coat; uniform float phase; uniform float graze;
%s
float n3(vec3 p) { return sin(p.x * 3.1 + sin(p.y * 2.3 + 1.0)) * sin(p.y * 2.7 + sin(p.z * 3.3)) * sin(p.z * 2.9 + 0.7); }
varying vec3 w;
void vertex() {
	w = VERTEX;
	if (UV.x > 0.001) {
		float a = UV.x * (graze * 0.95 + 0.05 * sin(TIME * 0.9 + phase) * sin(TIME * 0.37 + phase * 2.0) + 0.03 * graze * sin(TIME * 3.1 + phase));
		float s = sin(a); float c = cos(a);
		float y = VERTEX.y - 0.98; float z = VERTEX.z - 0.62;
		VERTEX = vec3(VERTEX.x, 0.98 + y * c - z * s, 0.62 + z * c + y * s);
		NORMAL = vec3(NORMAL.x, NORMAL.y * c - NORMAL.z * s, NORMAL.z * c + NORMAL.y * s);
	}
	if (UV.y > 0.001) VERTEX.x += UV.y * UV.y * 0.55 * sin(TIME * 1.7 + phase) * smoothstep(0.1, 0.8, sin(TIME * 0.31 + phase));
}
void fragment() {
	vec3 c = mix(COLOR.rgb, coat, step(0.5, COLOR.a));
	float n = n3(w * 2.2 + phase) + 0.5 * n3(w * 7.0);
	c *= 0.90 + 0.16 * n;
	c *= mix(0.62, 1.0, smoothstep(0.05, 0.95, w.y));       // dust and shade below
	c = mix(c, c * 0.72, smoothstep(0.55, 0.95, UV.x) * 0.5);
	ALBEDO = lit(clamp(c, 0.0, 1.0) * 0.8);
	ROUGHNESS = 0.78; SPECULAR = 0.25;
}
"


func _well(p: Vector3) -> void:
	var c := Color(0.72, 0.58, 0.46)
	M.lathe(p, [Vector2(1.5, 0), Vector2(1.5, 0.8), Vector2(1.15, 0.8), Vector2(1.15, 0.2)], 12, c, Masonry.STONE)
	M.lathe(p, [Vector2(1.15, 0.35), Vector2(0, 0.35)], 12, Color(0.12, 0.20, 0.22), Masonry.WATER)
	for q: float in [-1.0, 1.0]:
		M.box(p + Vector3(q * 1.35, 0.8, 0), Vector3(0.2, 1.7, 0.2), Color(0.42, 0.28, 0.17), Masonry.WOOD)
	M.box(p + Vector3(0, 2.4, 0), Vector3(3.0, 0.16, 0.16), Color(0.42, 0.28, 0.17), Masonry.WOOD)
	M.lathe(p + Vector3(0.3, 1.1, 0), [Vector2(0.12, 0), Vector2(0.17, 0.3)], 7, Color(0.50, 0.34, 0.20), Masonry.WOOD)
	M.box(p + Vector3(0.3, 1.4, 0), Vector3(0.03, 1.0, 0.03), Color(0.7, 0.6, 0.4))
	M.solid(p, Vector3(2.8, 0.9, 2.8))
	spots.well = {at = p + Vector3(-2.4, 0, -1.4), face = 1.0}


func _haystack(p: Vector3) -> void:
	M.lathe(p, [Vector2(1.7, 0), Vector2(1.9, 0.8), Vector2(1.5, 2.0), Vector2(0.7, 2.9), Vector2(0.05, 3.3)], 10, Color(0.80, 0.68, 0.38), Masonry.THATCH)
	M.solid(p, Vector3(3.2, 2.5, 3.2))


func _shrine(p: Vector3) -> void:
	var c := Color(0.92, 0.88, 0.80)
	if S.kind in ["newar", "ladakhi", "arakan"] or of_city in ["kandy", "colombo"]:
		_chorten(p)
		return
	M.box(p, Vector3(3.6, 0.6, 3.6), c.darkened(0.15), Masonry.STONE)
	M.box(p + Vector3(0, 0.6, 0), Vector3(2.4, 2.1, 2.4), c)
	M.arch(p + Vector3(-0.8, 0.6, 1.22), Vector3(1, 0, 0), Vector3(0, 0, 1), 1.6, 2.0, 0.9, 1.1, 0.4, 0.5, c, Masonry.PLASTER, Color(0.45, 0.16, 0.10), Color(0.80, 0.36, 0.16), 3)
	if rng.randf() < 0.65:
		M.lathe(p + Vector3(0, 2.7, 0), [Vector2(1.35, 0), Vector2(1.2, 0.9), Vector2(0.7, 2.0), Vector2(0.3, 2.6), Vector2(0.4, 2.75), Vector2(0.0, 3.1)], 8, Color(0.88, 0.60, 0.36), Masonry.PLASTER, 0.12)
	else:
		M.dome(p + Vector3(0, 2.7, 0), 1.2, Color(0.50, 0.66, 0.54), 12)
	M.solid(p, Vector3(3.6, 3.0, 3.6))



## The small stupa at the edge of a Buddhist village, the way each country builds it.
func _chorten(p: Vector3) -> void:
	var white := Color(0.93, 0.91, 0.86)
	var gold := Color(0.86, 0.64, 0.24)
	var stone := Color(0.66, 0.62, 0.56)
	match S.kind:
		"ladakhi":     # steps, a pot and thirteen red rings
			for i in 4:
				M.box(p + Vector3(0, i * 0.42, 0), Vector3(3.6 - i * 0.5, 0.42, 3.6 - i * 0.5), white if i else stone, Masonry.PLASTER)
			M.lathe(p + Vector3(0, 1.68, 0), [Vector2(0.75, 0), Vector2(1.05, 1.1), Vector2(0.55, 1.5)], 12, white, Masonry.PLASTER)
			M.lathe(p + Vector3(0, 3.18, 0), [Vector2(0.36, 0), Vector2(0.12, 1.5), Vector2(0.3, 1.55), Vector2(0.0, 1.9)], 8, Color(0.66, 0.24, 0.16), Masonry.PLASTER)
		"newar":       # a low dome, a square face, a gilded spire
			M.box(p, Vector3(3.6, 0.5, 3.6), Color(0.60, 0.34, 0.26), Masonry.BRICK)
			M.lathe(p + Vector3(0, 0.5, 0), [Vector2(1.55, 0), Vector2(1.5, 0.5), Vector2(1.1, 1.1), Vector2(0.4, 1.4)], 14, white, Masonry.PLASTER)
			M.box(p + Vector3(0, 1.85, 0), Vector3(0.9, 0.6, 0.9), gold)
			M.lathe(p + Vector3(0, 2.45, 0), [Vector2(0.5, 0), Vector2(0.1, 1.3), Vector2(0.24, 1.35), Vector2(0.0, 1.7)], 10, gold)
		"arakan":      # one long bell of dark stone
			M.lathe(p, [Vector2(1.8, 0), Vector2(1.8, 0.6), Vector2(1.45, 0.6), Vector2(1.4, 1.3), Vector2(0.9, 2.3), Vector2(0.5, 2.9), Vector2(0.18, 4.1), Vector2(0.0, 4.5)], 10, stone.darkened(0.1), Masonry.STONE)
		_:             # a white bubble, a box and a needle
			M.box(p, Vector3(3.6, 0.5, 3.6), stone, Masonry.STONE)
			M.lathe(p + Vector3(0, 0.5, 0), [Vector2(1.6, 0), Vector2(1.6, 0.3), Vector2(1.4, 0.3), Vector2(1.45, 0.9), Vector2(1.0, 1.8), Vector2(0.35, 2.1)], 14, white, Masonry.PLASTER)
			M.box(p + Vector3(0, 2.55, 0), Vector3(0.8, 0.45, 0.8), white)
			M.lathe(p + Vector3(0, 3.0, 0), [Vector2(0.3, 0), Vector2(0.06, 1.2), Vector2(0.0, 1.4)], 8, white)
	M.solid(p, Vector3(3.6, 3.0, 3.6))


func _crops(at: Vector3) -> void:
	for i in 14:
		var z := at.z + i * 1.05
		var c := Color(0.56, 0.60, 0.26) if land != "desert" else Color(0.74, 0.64, 0.34)
		for k in 6:
			var x := at.x - 13.0 + k * 4.4
			var y := field.height(x + 2.2, z)
			for lean: float in [-0.22, 0.22]:
				M.quad(Vector3(x, y - 0.1, z), Vector3(x + 4.3, y - 0.1, z), Vector3(x + 4.3, y + rng.randf_range(0.65, 0.95), z + lean), Vector3(x, y + rng.randf_range(0.65, 0.95), z + lean), Vector3(0, 0.8, 0.5), c.lightened(rng.randf() * 0.15), Masonry.THATCH)


func _trees(at: Array, kind: String, k := 1.0) -> void:
	var pic := "leaf_broad" if kind == "broad" else "leaf_fine"
	var mat := Flora.leaf_material(pic, field.L.leaf, field.L.leaf2, 0.13)
	for i in at.size():
		var m := Flora.tree(kind, seed_ + i * 31)
		m.surface_set_material(1, mat)
		var n := MeshInstance3D.new()
		n.mesh = m
		n.position = Vector3(at[i].x * flip, at[i].y, at[i].z)
		n.rotation.y = i * 1.7
		n.scale = Vector3.ONE * k * rng.randf_range(0.65, 0.85)
		add_child(n)
		if k == 1.0:
			M.solid(at[i], Vector3(0.9, 3.0, 0.9))


# --- Walking into things -----------------------------------------------------

## Pushes a round body out of every wall it touches.
func keep_out(p: Vector3, r: float) -> Vector3:
	for s in M.solids:
		var d := Vector2(p.x, p.z) - (s.at as Vector2)
		if absf(d.x) > s.half.x + s.half.y + r or absf(d.y) > s.half.x + s.half.y + r:
			continue
		var l := d.rotated(s.turn)
		var near := Vector2(clampf(l.x, -s.half.x, s.half.x), clampf(l.y, -s.half.y, s.half.y))
		var off := l - near
		if off.length_squared() >= r * r:
			continue
		if off.length_squared() > 0.00001:
			l = near + off.normalized() * r
		else:           # inside: out by the nearest side
			var ex: float = s.half.x - absf(l.x)
			var ey: float = s.half.y - absf(l.y)
			if ex < ey:
				l.x = (s.half.x + r) * signf(l.x)
			else:
				l.y = (s.half.y + r) * signf(l.y)
		var w: Vector2 = l.rotated(-s.turn) + s.at
		p.x = w.x
		p.z = w.y
	var lim := half + (Vector2(-1, 14) if is_city else Vector2(8, 8))
	p.x = clampf(p.x, -lim.x, lim.x)
	p.z = clampf(p.z, -lim.y, lim.y if not is_city else half.y - 2.0)
	return p


## How far a camera can go from a point before it hits a wall.
func clear_way(from: Vector3, to: Vector3) -> float:
	for i in range(1, 13):
		var q := from.lerp(to, i / 12.0)
		for s in M.solids:
			if q.y > s.top + 0.15:
				continue
			var l := (Vector2(q.x, q.z) - (s.at as Vector2)).rotated(s.turn)
			if absf(l.x) < s.half.x + 0.25 and absf(l.y) < s.half.y + 0.25:
				return maxf((i - 1) / 12.0, 0.08)
	return 1.0
