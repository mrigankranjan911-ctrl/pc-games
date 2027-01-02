class_name Terrain
extends RefCounted
## What it's like to travel anywhere on the map: how fast, where there's no way through, and the quickest way round.
## The picture behind it is assets/map/terrain.png, made by tools/topo_map.py from real heights and rivers. One dot is 8 map pixels.

const CELL := 8.0
const ROAD := 1
const RIVER := 2
const PASS := 4
const FORD := 8
const SALT := 16
const TOP := 135.0           ## the fastest ground there is, in hundredths: a good road over a plain
const NAMES := {plains = "open plain", desert = "desert", hills = "hills", forest = "jungle", delta = "wet delta", coast = "the coast", mountain = "mountains"}
## How much of a day's food the land gives men who stop to look for it.
const FORAGE := {plains = 0.55, desert = 0.10, hills = 0.55, forest = 1.15, delta = 0.95, coast = 0.85, mountain = 0.20}

static var wide := 0
static var tall := 0
static var bits: PackedByteArray      ## three to a cell: kind, speed, flags
static var grid: AStarGrid2D
static var sea: AStarGrid2D      ## the same, for ships
static var isles := {}           ## the dots that you can't walk to from Delhi: Ceylon


static func read() -> void:
	if wide > 0:
		return
	var im := (load("res://assets/map/terrain.png") as Texture2D).get_image()
	if im.is_compressed():
		im.decompress()
	im.convert(Image.FORMAT_RGB8)
	wide = im.get_width()
	tall = im.get_height()
	bits = im.get_data()
	grid = AStarGrid2D.new()
	grid.region = Rect2i(0, 0, wide, tall)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	sea = AStarGrid2D.new()
	sea.region = grid.region
	sea.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	sea.update()
	sea.fill_solid_region(sea.region)
	for y in tall:
		for x in wide:
			var v := bits[(y * wide + x) * 3 + 1]
			if bits[(y * wide + x) * 3 + 2] & SALT:
				sea.set_point_solid(Vector2i(x, y), false)
			if v == 0:
				grid.set_point_solid(Vector2i(x, y))
			else:
				grid.set_point_weight_scale(Vector2i(x, y), TOP / v)


## Marks every dot of the island this stands on.
static func mark_isle(p: Vector2) -> void:
	var todo: Array = [_cell(p)]
	while not todo.is_empty():
		var c: Vector2i = todo.pop_back()
		if isles.has(c) or not grid.is_in_boundsv(c) or grid.is_point_solid(c):
			continue
		isles[c] = true
		for d in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			todo.append(c + d)


static func isle(p: Vector2) -> bool: return isles.has(_cell(p))


static func _at(p: Vector2, which: int) -> int:
	var x := int(p.x / CELL)
	var y := int(p.y / CELL)
	return 0 if x < 0 or y < 0 or x >= wide or y >= tall else bits[(y * wide + x) * 3 + which]


static func kind(p: Vector2) -> int: return _at(p, 0)
static func open(p: Vector2) -> bool: return _at(p, 1) > 0
static func flag(p: Vector2, f: int) -> bool: return _at(p, 2) & f > 0
static func salt(p: Vector2) -> bool: return _at(p, 2) & SALT > 0


## 1 is an easy plain. Rain slows the low country from June to September, and snow the passes from December to February.
static func going(p: Vector2, day := -1.0) -> float:
	var v := _at(p, 1) / 100.0
	if day < 0.0:
		return v
	var d := int(day) % 365
	if d > 105 and d < 205 and (_at(p, 0) == 5 or flag(p, RIVER)) and not flag(p, ROAD):
		v *= 0.7
	elif d > 275 and d < 360 and flag(p, PASS):
		v *= 0.6
	return v


## In words, for the line at the foot of the map.
static func words(p: Vector2, day: float) -> String:
	if kind(p) == 0:
		return ""
	if not open(p):
		return "No way through: snow and rock"
	var t := "a road through %s" if flag(p, ROAD) else "%s"
	var out: String = t % NAMES[World.LANDS[kind(p)]]
	if flag(p, PASS):
		out = "a mountain pass"
	elif flag(p, RIVER) and not flag(p, ROAD):
		out = "a ferry" if flag(p, FORD) else "a great river, with no ferry"
	return "%s. Speed %d in 100" % [World.cap(out), roundi(going(p, day) * 100.0)]


static func _cell(p: Vector2, on: AStarGrid2D = grid) -> Vector2i:
	var c := Vector2i(clampi(int(p.x / CELL), 0, wide - 1), clampi(int(p.y / CELL), 0, tall - 1))
	for r in 12:
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var q := c + Vector2i(dx, dy)
				if maxi(absi(dx), absi(dy)) == r and on.is_in_boundsv(q) and not on.is_point_solid(q):
					return q
	return c


## The nearest dry land, however far out you are.
static func _cell_wide(p: Vector2) -> Vector2i:
	var c := Vector2i(int(p.x / CELL), int(p.y / CELL))
	for r in range(1, 120, 2):
		var best := Vector2i(-1, -1)
		for i in r * 8:
			var q := c + Vector2i(Vector2.from_angle(TAU * i / (r * 8.0)) * r)
			if grid.is_in_boundsv(q) and not grid.is_point_solid(q):
				best = q
				break
		if best.x >= 0:
			return best
	return c


## What a straight line costs, in days for somebody who covers one pixel a day on the easiest road, or INF if something's in the way.
static func cost(a: Vector2, b: Vector2, afloat := false) -> float:
	var n := int(a.distance_to(b) / 4.0) + 1
	var sum := 0.0
	for i in n:
		var p := a.lerp(b, (i + 0.5) / n)
		var v := (int(TOP) if salt(p) else 0) if afloat else _at(p, 1)
		if v == 0:
			return INF
		sum += TOP / v
	return sum * a.distance_to(b) / n


## The quickest way from a to b as a list of points, or nothing if there isn't one.
static func route(a: Vector2, b: Vector2, afloat := false) -> Array:
	var d := a.distance_to(b)
	var on := sea if afloat else grid
	if d < CELL * 2.0 and cost(a, b, afloat) < INF:
		return [b]
	if not afloat and isle(a) != isle(b):
		return []
	var cells := on.get_id_path(_cell(a, on), _cell(b, on))
	if cells.is_empty():
		return []
	var pts: Array = [a]
	for i in range(1, cells.size() - 1):
		pts.append(Vector2(cells[i]) * CELL + Vector2(4, 4))
	pts.append(b)
	# Cut the corners wherever a straight line is as quick
	var out: Array = []
	var i := 0
	while i < pts.size() - 1:
		var far := i + 1
		var along := _leg(pts[i], pts[i + 1], afloat)
		for j in range(i + 2, mini(i + 14, pts.size())):
			along += _leg(pts[j - 1], pts[j], afloat)
			if cost(pts[i], pts[j], afloat) <= along * 1.03:
				far = j
		out.append(pts[far])
		i = far
	return out


static func _leg(a: Vector2, b: Vector2, afloat := false) -> float:
	var c := cost(a, b, afloat)
	return c if c < INF else a.distance_to(b) * 4.0


## How many days it takes somebody with this pace along these points.
static func days(from: Vector2, path: Array, pace: float, afloat := false) -> float:
	var n := 0.0
	for p: Vector2 in path:
		n += _leg(from, p, afloat)
		from = p
	return n * 100.0 / TOP / maxf(pace, 1.0)


static func can_reach(a: Vector2, b: Vector2) -> bool:
	return a.distance_to(b) < CELL or isle(a) == isle(b) and not grid.get_id_path(_cell(a), _cell(b)).is_empty()
