class_name Fort
extends RefCounted
## The walls of a city in a battle: what stops men and arrows, the gate, the ram, and the way in.
## The gate faces -z. Attackers come from there. Works without a screen.

const CELL := 4.0
const OPEN_W := 5.2             ## width of the gateway

var half := Vector2(56, 74)
var wall_h := 8.0
var street := 6.0
var door := 100.0               ## what's left of the gate
var prep := "ram"               ## ram, tree (a felled trunk), mine, guns, friend (somebody inside)
var ram_z := 0.0
var ram_swing := 0.0            ## 0 to 1, for the picture
var ram_clock := 0.0
var crew: Array[Fighter] = []
var cells := {}
var opened_at := -1.0


func _init(h: Vector2, wall: float, st: float, solids: Array, how := "ram") -> void:
	half = h
	wall_h = wall
	street = st
	prep = how
	ram_z = -half.y - 34.0
	door = {ram = 100.0, tree = 100.0, mine = 0.0, guns = 30.0, friend = 0.0}[how]
	for s in solids:
		if s.top < 0.6:
			continue
		var r: float = (s.half as Vector2).length()
		if absf(s.turn) < 0.01:
			_put(s, s.at - s.half, s.at + s.half)
		else:
			_put(s, s.at - Vector2(r, r), s.at + Vector2(r, r))


## Walls alone, for tests without a town.
static func plain(how := "ram") -> Fort:
	var X := 50.0
	var Z := 64.0
	var w: Array = []
	for b: Array in [[-X, 0, 1.2, Z], [X, 0, 1.2, Z], [0, Z, X, 1.2], [-(X + 2.6) / 2.0, -Z, (X - 2.6) / 2.0, 1.2], [(X + 2.6) / 2.0, -Z, (X - 2.6) / 2.0, 1.2], [-4.9, -Z, 2.3, 2.5], [4.9, -Z, 2.3, 2.5], [-14.0, 0, 6.0, 50.0], [14.0, 0, 6.0, 50.0]]:
		w.append({at = Vector2(b[0], b[1]), half = Vector2(b[2], b[3]), turn = 0.0, top = 8.0})
	return Fort.new(Vector2(X, Z), 8.0, 6.0, w, how)


func _put(s: Dictionary, a: Vector2, b: Vector2) -> void:
	for x in range(floori((a.x - 0.8) / CELL), floori((b.x + 0.8) / CELL) + 1):
		for y in range(floori((a.y - 0.8) / CELL), floori((b.y + 0.8) / CELL) + 1):
			cells.get_or_add(Vector2i(x, y), []).append(s)


func is_open() -> bool:
	return door <= 0.0


func inside(p: Vector3) -> bool:
	return p.z > -half.y


## Keeps a man out of the walls and houses.
func keep(p: Vector3, r: float) -> Vector3:
	for s in cells.get(Vector2i(floori(p.x / CELL), floori(p.z / CELL)), []):
		var l := (Vector2(p.x, p.z) - (s.at as Vector2)).rotated(s.turn)
		var h: Vector2 = s.half
		if absf(l.x) >= h.x + r or absf(l.y) >= h.y + r:
			continue
		var ex := h.x + r - absf(l.x)
		var ey := h.y + r - absf(l.y)
		if ex < ey:
			l.x = (h.x + r) * (1.0 if l.x >= 0.0 else -1.0)
		else:
			l.y = (h.y + r) * (1.0 if l.y >= 0.0 else -1.0)
		var w: Vector2 = l.rotated(-s.turn) + s.at
		p.x = w.x
		p.z = w.y
	if door > 0.0 and absf(p.x) < OPEN_W / 2.0 + 0.4 and absf(p.z + half.y) < 1.0 + r:
		p.z = -half.y + (1.0 + r) * (1.0 if p.z > -half.y else -1.0)
	p.x = clampf(p.x, -half.x - 12.0, half.x + 12.0)
	p.z = clampf(p.z, -half.y - 62.0, half.y - 27.0)
	return p


## Does an arrow at this point stick in something?
func stops(p: Vector3) -> bool:
	if door > 0.0 and absf(p.x) < OPEN_W / 2.0 and absf(p.z + half.y) < 0.6 and p.y < 6.8:
		return true
	for s in cells.get(Vector2i(floori(p.x / CELL), floori(p.z / CELL)), []):
		if p.y < s.top:
			var l := (Vector2(p.x, p.z) - (s.at as Vector2)).rotated(s.turn)
			if absf(l.x) < s.half.x and absf(l.y) < s.half.y:
				return true
	return false


## Can one get at the other on foot?
func reachable(a: Fighter, b: Fighter) -> bool:
	return a.pos.y < 1.0 and b.pos.y < 1.0 and (is_open() or inside(a.pos) == inside(b.pos))


## Could an arrow get from one to the other?
func in_sight(a: Fighter, b: Fighter) -> bool:
	if a.pos.y > 1.0 or b.pos.y > 1.0:
		return not inside(a.pos if a.pos.y < 1.0 else b.pos)
	if inside(a.pos) != inside(b.pos):
		return is_open() and absf(a.pos.x) < 2.2 and absf(b.pos.x) < 4.0
	return not inside(a.pos) or absf(a.pos.x) < street and absf(b.pos.x) < street


## The next place to walk to on the way.
func way(from: Vector3, to: Vector3) -> Vector3:
	var g := -half.y
	var a := inside(from)
	if a == inside(to):
		# Round to the main street first if he's behind the wall
		if a and from.z < g + 7.0 and absf(from.x) > street - 1.0:
			return Vector3(signf(from.x) * (street - 2.5), 0, g + 5.5)
		return to
	var side := 1.0 if a else -1.0
	if absf(from.z - g) > 4.2 or absf(from.x) > 2.0:
		var mouth := Vector3(clampf(from.x, -1.5, 1.5), 0, g + side * 3.9)
		if from.distance_to(mouth) > 0.9:
			return mouth
	return Vector3(clampf(from.x, -1.7, 1.7), 0, g - side * 5.0)


func ram_slot(i: int) -> Vector3:
	return Vector3(1.15 if i % 2 else -1.15, 0, ram_z - 1.6 + (i / 2) * 1.5)


## One step of the ram. Returns "hit" when it lands, "open" when the gate goes.
func push(b: Battle, dt: float) -> String:
	if door <= 0.0:
		return ""
	crew = crew.filter(func(f): return f.alive())
	var want := 6
	if crew.size() < want:
		for f in b.fighters:
			if f.team == 0 and f.alive() and not f.is_player and not f in crew and not Gear.shoots(f.weapon) and not Gear.shoots(f.other):
				crew.append(f)
				if crew.size() >= want:
					break
	if crew.is_empty():        # only bowmen left: they'll have to do it
		for f in b.fighters:
			if f.team == 0 and f.alive() and not f.is_player and crew.size() < want:
				crew.append(f)
	var hands := 0
	for f in b.fighters:
		if f.team == 0 and f.alive() and absf(f.pos.x) < 2.6 and absf(f.pos.z - ram_z) < 3.6:
			hands += 1
	var at_gate := -half.y - 4.2
	ram_swing = maxf(ram_swing - dt * 1.6, 0.0)
	if ram_z < at_gate:
		if hands >= 2:
			ram_z = minf(at_gate, ram_z + dt * minf(0.35 + hands * 0.17, 1.6))
		return ""
	if hands < 2:
		return ""
	ram_clock += dt * minf(0.45 + hands * 0.11, 1.3)
	if ram_clock < 2.0:
		return ""
	ram_clock = 0.0
	ram_swing = 1.0
	door -= 13.0 if prep != "tree" else 8.0
	if door <= 0.0:
		opened_at = b.time
		return "open"
	return "hit"


## Where a man waits while the gate's shut.
func post(b: Battle, f: Fighter) -> Vector3:
	if f.team == 0:
		var i := crew.find(f)
		if i >= 0:
			return ram_slot(i)
		var n := f.id % 24
		if Gear.shoots(f.weapon) or Gear.shoots(f.other):
			return Vector3((n - 11.5) * 2.2, 0, -half.y - 27.0 - (f.id % 3) * 1.6)
		return Vector3((n % 8 - 3.5) * 1.7 + (3.0 if n % 8 > 3 else -3.0), 0, minf(ram_z - 7.0, -half.y - 17.0) - (n / 8) * 1.8)
	var k := f.id % 21
	return Vector3((k % 7 - 3) * minf(1.5, street / 4.0), 0, -half.y + 10.0 + (k / 7) * 1.9)
