class_name CampaignMap
extends Control
## The map: drag or arrow keys to look round, wheel to zoom, click a place, a band or the ground to ride there.

signal ride(at: Vector2, place: String, band: int)

const SIZE := Vector2(2400, 2305)
var w: World
var off := Vector2.ZERO
var zoom := 1.7
var goal_zoom := 1.7
var follow := true
var tex := TextureRect.new()
var over := Control.new()
var drag := false
var moved := 0.0
var hover := {}
var clock := 0.0
var shade: GradientTexture2D
var names: Array = []          ## what's written on the map: [kind, name, at, size, slant]
var ferries: PackedVector2Array = []
var pin := {}                  ## a place somebody has told you about: {at, text, note}


func _ready() -> void:
	clip_contents = true
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	tex.texture = load("res://assets/map/relief.jpg")
	tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(tex)
	over.set_anchors_preset(PRESET_FULL_RECT)
	over.mouse_filter = MOUSE_FILTER_IGNORE
	over.draw.connect(_paint)
	add_child(over)
	shade = GradientTexture2D.new()
	shade.fill = GradientTexture2D.FILL_RADIAL
	shade.fill_from = Vector2(0.5, 0.5)
	shade.fill_to = Vector2(1.0, 0.5)
	shade.gradient = Gradient.new()
	shade.gradient.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	shade.gradient.colors = PackedColorArray([Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.34), Color(1, 1, 1, 0)])


	for l in Story._lines("map_labels"):
		names.append([l[0], l[1], Vector2(float(l[2]), float(l[3])), float(l[4]), deg_to_rad(float(l[5]))])
	Terrain.read()
	for y in Terrain.tall:
		for x in Terrain.wide:
			var f := Terrain.bits[(y * Terrain.wide + x) * 3 + 2]
			if f & Terrain.FORD and not f & Terrain.ROAD:
				ferries.append(Vector2(x, y) * Terrain.CELL + Vector2(4, 4))


## Puts a pin in the map and looks at it.
func show_pin(at: Vector2, text: String, note := "") -> void:
	pin = {at = at, text = text, note = note}
	follow = false
	goal_zoom = maxf(goal_zoom, 1.9)
	zoom = goal_zoom
	off = (size / 2.0 - at * zoom).clamp(size - SIZE * zoom, Vector2.ZERO)


const INKS := {sea = Color(0.72, 0.86, 0.90, 0.75), range = Color(0.20, 0.12, 0.08, 0.80), land = Color(0.24, 0.15, 0.08, 0.62), river = Color(0.10, 0.22, 0.34, 0.85), pass_ = Color(0.30, 0.10, 0.06, 0.95)}

func _written(view: Rect2) -> void:
	for n in names:
		var kind: String = n[0]
		if kind == "river" and zoom < 1.25 or kind == "pass" and zoom < 1.45 or n[3] < 13 and zoom < 1.05:
			continue
		var at := scr(n[2])
		if not view.has_point(at):
			continue
		var px := int(n[3] * clampf(zoom, 0.6, 2.2) * (0.72 if kind != "pass" else 0.62))
		var t: String = n[1].to_upper() if kind in ["sea", "range"] else n[1]
		var wide := Kit.head.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		if kind == "pass":
			var k := 0.8 + zoom * 0.25
			for q in [[1.5, Color(0.95, 0.90, 0.78)], [0.0, INKS.pass_]]:
				var g: float = q[0]
				over.draw_colored_polygon(PackedVector2Array([at + Vector2(-8 * k - g, 4 * k + g), at + Vector2(-3.5 * k, -5 * k - g * 1.5), at + Vector2(1 * k + g, 4 * k + g)]), q[1])
				over.draw_colored_polygon(PackedVector2Array([at + Vector2(-1 * k - g, 4 * k + g), at + Vector2(3.5 * k, -5 * k - g * 1.5), at + Vector2(8 * k + g, 4 * k + g)]), q[1])
			_text(at + Vector2(0, 8 * k + px * 0.7), t, px + 2, Kit.CREAM, Kit.semi)
			continue
		over.draw_set_transform(at, n[4], Vector2.ONE)
		var c: Color = INKS[kind]
		if kind != "sea":
			over.draw_string_outline(Kit.head, Vector2(-wide / 2.0, px * 0.35), t, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 4, Color(0.96, 0.92, 0.78, 0.55))
		over.draw_string(Kit.head, Vector2(-wide / 2.0, px * 0.35), t, HORIZONTAL_ALIGNMENT_LEFT, -1, px, c)
		over.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if zoom > 1.9:
		for f in ferries:
			var at := scr(f)
			if view.has_point(at):
				over.draw_arc(at + Vector2(0, -3), 7.0, 0.35, PI - 0.35, 12, Color(0.16, 0.09, 0.05), 4.0, true)
				over.draw_line(at + Vector2(0, 3), at + Vector2(0, -8), Color(0.16, 0.09, 0.05), 1.6, true)
				over.draw_colored_polygon(PackedVector2Array([at + Vector2(1, -8), at + Vector2(7, -1), at + Vector2(1, -1)]), Color(0.95, 0.88, 0.70))


func _process(dt: float) -> void:
	clock += dt
	var mid := size / 2.0
	var before := (mid - off) / zoom
	if follow and w:
		before = before.lerp(w.s.pos, 1.0 - exp(-dt * 5.0))
	zoom = lerpf(zoom, goal_zoom, 1.0 - exp(-dt * 9.0))
	var push := Vector2(float(Input.is_physical_key_pressed(KEY_RIGHT) or Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_LEFT) or Input.is_physical_key_pressed(KEY_A)),
		float(Input.is_physical_key_pressed(KEY_DOWN) or Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_UP) or Input.is_physical_key_pressed(KEY_W)))
	if push != Vector2.ZERO:
		follow = false
		before += push * dt * 620.0 / zoom
	off = mid - before * zoom
	off = off.clamp(size - SIZE * zoom, Vector2.ZERO)
	tex.position = off
	tex.size = SIZE * zoom
	hover = _under(get_local_mouse_position()) if is_visible_in_tree() else {}
	over.queue_redraw()


func scr(p: Vector2) -> Vector2:
	return off + p * zoom


func centre_now() -> void:
	follow = true
	off = size / 2.0 - w.s.pos * zoom


func sight() -> float:
	return 120.0 + w.best("scout") * 9.0


## Whoever your ruler sent you after is always on the map: people tell you where they are.
func seen(p: Dictionary) -> bool:
	return p.men > 0 and (p.pos.distance_to(w.s.pos) < sight() * (1.5 if p.get("sea", false) else 1.0) or wanted(p))


func wanted(p: Dictionary) -> bool:
	return p.get("task", "") != "" and p.task == Crowns.active(w)


func _under(m: Vector2) -> Dictionary:
	if w == null:
		return {}
	for p in w.s.parties:
		if seen(p) and (scr(p.pos).distance_to(m) < 13.0 or wanted(p) and Rect2(scr(p.pos) + Vector2(4, -46), Vector2(32, 40)).has_point(m)):      # his flag counts as him
			return {band = p.id}
	for id in World.data.cities:
		if scr(World.data.cities[id].at).distance_to(m) < 20.0:
			return {place = id}
	if zoom > 1.0:
		for id in World.data.villages:
			if scr(World.data.villages[id].at).distance_to(m) < 11.0:
				return {place = id}
	return {}


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP and e.pressed:
			goal_zoom = minf(goal_zoom * 1.15, 4.4)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN and e.pressed:
			goal_zoom = maxf(goal_zoom / 1.15, maxf(size.x / SIZE.x, size.y / SIZE.y))
		elif e.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
			if e.pressed:
				drag = true
				moved = 0.0
			else:
				drag = false
				if moved < 6.0:
					var u := _under(e.position)
					var at: Vector2 = (e.position - off) / zoom
					ride.emit(at, u.get("place", ""), u.get("band", -1))
					follow = true
	elif e is InputEventMouseMotion and drag:
		moved += e.relative.length()
		if moved > 6.0:
			follow = false
			off += e.relative


func _text(at: Vector2, t: String, px: int, c: Color, font: Font) -> void:
	var wide := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var p := at - Vector2(wide / 2.0, 0)
	over.draw_string_outline(font, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 4, Color(0.08, 0.04, 0.03, 0.85))
	over.draw_string(font, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, px, c)


func _fort(p: Vector2, k: float, c: Color) -> void:
	var dark := Color(0.12, 0.06, 0.04)
	over.draw_circle(p + Vector2(0, 5 * k), 14 * k, Color(0, 0, 0, 0.22))
	for q in [[0.0, dark, 1.6], [0.0, c, 0.0]]:
		var g: float = q[2]
		over.draw_rect(Rect2(p + Vector2(-11 * k - g, -3 * k - g), Vector2(22 * k + g * 2, 10 * k + g * 2)), q[1])
		for x in [-8.5, 8.5]:
			over.draw_rect(Rect2(p + Vector2((x - 2.5) * k - g, -8 * k - g), Vector2(5 * k + g * 2, 15 * k + g * 2)), q[1])
			over.draw_circle(p + Vector2(x * k, -8.5 * k), 2.9 * k + g, q[1])
		over.draw_circle(p + Vector2(0, -5 * k), 5.2 * k + g, q[1])
	over.draw_line(p + Vector2(0, -10 * k), p + Vector2(0, -14 * k), dark, 1.6)
	over.draw_rect(Rect2(p + Vector2(-2.2 * k, 1 * k), Vector2(4.4 * k, 6 * k)), dark)


func _hut(p: Vector2, k: float, c: Color) -> void:
	var dark := Color(0.14, 0.08, 0.05)
	over.draw_rect(Rect2(p + Vector2(-4, -1) * k, Vector2(8, 5) * k), dark)
	over.draw_rect(Rect2(p + Vector2(-3, -1) * k, Vector2(6, 4) * k), Color(0.80, 0.62, 0.42))
	over.draw_colored_polygon(PackedVector2Array([p + Vector2(-5.5, -0.5) * k, p + Vector2(0, -5.5) * k, p + Vector2(5.5, -0.5) * k]), dark)
	over.draw_colored_polygon(PackedVector2Array([p + Vector2(-4, -1.2) * k, p + Vector2(0, -4.6) * k, p + Vector2(4, -1.2) * k]), c)


## A small rider with a pennant.
func _rider(p: Vector2, k: float, c: Color, coat: Color, moving: bool) -> void:
	var dark := Color(0.10, 0.05, 0.04)
	var hop := absf(sin(clock * 9.0 + p.x * 0.05)) * 1.6 * k if moving else 0.0
	over.draw_circle(p + Vector2(0, 5 * k), 6.5 * k, Color(0, 0, 0, 0.25))
	var o := p - Vector2(0, hop)
	for q in [[dark, 1.4], [Color.WHITE, 0.0]]:
		var g: float = q[1]
		var hide: Color = dark if g > 0 else Color(0.42, 0.27, 0.17)
		over.draw_line(o + Vector2(-5, 2) * k, o + Vector2(5, 2) * k, hide, 4.4 * k + g * 2)
		over.draw_line(o + Vector2(4.5, 1) * k, o + Vector2(7, -3.5) * k, hide, 2.6 * k + g * 2)
		for x in [-4.5, -2.5, 3.0, 5.0]:
			over.draw_line(o + Vector2(x, 2) * k, o + Vector2(x, 7) * k, hide, 1.3 * k + g * 2)
		over.draw_line(o + Vector2(0, 0.5) * k, o + Vector2(0, -5) * k, dark if g > 0 else coat, 4.0 * k + g * 2)
		over.draw_circle(o + Vector2(0, -7.4) * k, 2.4 * k + g, dark if g > 0 else c)
	over.draw_line(o + Vector2(-2.5, 1) * k, o + Vector2(-2.5, -15) * k, dark, 1.3)
	over.draw_colored_polygon(PackedVector2Array([o + Vector2(-2.5, -15) * k, o + Vector2(-11, -12.4) * k, o + Vector2(-2.5, -9.8) * k]), c)


## A small ship, with one sail if she's a trader's and two if she's big.
func _ship(p: Vector2, k: float, c: Color, sail: Color, moving: bool) -> void:
	var dark := Color(0.10, 0.05, 0.04)
	var roll := sin(clock * 2.2 + p.x * 0.03) * (0.10 if moving else 0.05)
	over.draw_circle(p + Vector2(0, 5 * k), 8.0 * k, Color(0.9, 1, 1, 0.14))
	over.draw_set_transform(p + Vector2(0, 4 * k), roll, Vector2.ONE)
	for q in [[dark, 1.5], [Color(0.45, 0.27, 0.15), 0.0]]:
		var g: float = q[1]
		over.draw_colored_polygon(PackedVector2Array([Vector2(-10 * k - g, -3 * k - g), Vector2(11.5 * k + g * 1.6, -4.5 * k - g), Vector2(6 * k + g, 3 * k + g), Vector2(-6.5 * k - g, 3 * k + g)]), q[0])
	over.draw_line(Vector2(0.5 * k, -3 * k), Vector2(0.5 * k, -19 * k), dark, 1.5)
	over.draw_colored_polygon(PackedVector2Array([Vector2(-8.5 * k, -5 * k), Vector2(6.5 * k, -21.5 * k), Vector2(8.5 * k, -5.5 * k)]), dark)
	over.draw_colored_polygon(PackedVector2Array([Vector2(-6 * k, -6.2 * k), Vector2(5.6 * k, -18.6 * k), Vector2(7.1 * k, -6.6 * k)]), sail)
	over.draw_colored_polygon(PackedVector2Array([Vector2(0.5 * k, -19 * k), Vector2(-6.5 * k, -20.8 * k), Vector2(0.5 * k, -23 * k)]), c)
	over.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Where the roads and the sea lanes leave the map.
func _gates(view: Rect2) -> void:
	for id in Abroad.PLACES:
		var f: Dictionary = Abroad.PLACES[id]
		var at := scr((f.gate as Vector2).clamp(Vector2(70, 46), SIZE - Vector2(70, 84)))
		if not view.has_point(at):
			continue
		var t: String = "To %s" % f.name
		if f.sea:
			over.draw_arc(at, 9, 0, TAU, 20, Color(0.95, 0.92, 0.8, 0.8), 1.6, true)
			for i in 4:
				var d := Vector2.from_angle(TAU * i / 4.0)
				over.draw_colored_polygon(PackedVector2Array([at + d * 15.0, at + d.orthogonal() * 3.2, at - d.orthogonal() * 3.2]), Color(0.95, 0.92, 0.8, 0.9))
		else:
			over.draw_line(at + Vector2(0, 10), at + Vector2(0, -14), Color(0.16, 0.09, 0.05), 4.0, true)
			over.draw_colored_polygon(PackedVector2Array([at + Vector2(-15, -14), at + Vector2(10, -14), at + Vector2(17, -9), at + Vector2(10, -4), at + Vector2(-15, -4)]), Color(0.16, 0.09, 0.05))
			over.draw_colored_polygon(PackedVector2Array([at + Vector2(-13.5, -12.5), at + Vector2(9.5, -12.5), at + Vector2(15, -9), at + Vector2(9.5, -5.5), at + Vector2(-13.5, -5.5)]), Color(0.80, 0.62, 0.38))
		_text(at + Vector2(0, 30), t, 15, Kit.CREAM, Kit.semi)
	if zoom > 1.1:
		for c: String in Abroad.PORTS:      # an anchor by every harbour
			var at := scr(World.data.cities[c].at) + Vector2(21, -4)
			if view.has_point(at):
				for q in [[Color(0.10, 0.05, 0.04, 0.9), 4.0], [Color(0.95, 0.92, 0.8), 1.8]]:
					over.draw_line(at + Vector2(0, -6), at + Vector2(0, 7), q[0], q[1], true)
					over.draw_line(at + Vector2(-4, -3), at + Vector2(4, -3), q[0], q[1], true)
					over.draw_arc(at + Vector2(0, 1), 6.5, 0.35, PI - 0.35, 12, q[0], q[1], true)


func _paint() -> void:
	if w == null:
		return
	var view := Rect2(Vector2(-60, -60), size + Vector2(120, 120))
	for id in w.s.cities:
		var c := w.realm_colour(w.s.cities[id].realm)
		var r := 74.0 * zoom
		over.draw_texture_rect(shade, Rect2(scr(World.data.cities[id].at) - Vector2(r, r), Vector2(r, r) * 2), false, Color(c, 0.62))
	_written(view)
	_gates(view)
	# The road ahead
	if not w.s.path.is_empty():
		var from := scr(w.s.pos)
		for p in w.s.path:
			var to := scr(p)
			over.draw_dashed_line(from, to, Color(0.95, 0.80, 0.45, 0.9), 2.5, 8.0)
			from = to
		over.draw_arc(from, 7, 0, TAU, 20, Kit.GOLD, 2.5, true)
	if zoom > 0.95:
		for id in World.data.villages:
			var v: Dictionary = World.data.villages[id]
			var p := scr(v.at)
			if not view.has_point(p):
				continue
			var st: Dictionary = w.s.villages[id]
			var burnt: bool = w.s.day - st.burnt < 60
			_hut(p, 1.15 if zoom < 1.8 else 1.5, Color(0.2, 0.17, 0.15) if burnt else (Color("d23b2e") if id in w.s.fiefs else Color(0.86, 0.74, 0.40)))
			if st.trouble != "none" and p.distance_to(scr(w.s.pos)) < sight() * zoom:
				_text(p + Vector2(8, -5), "!", 15, Kit.ROSE, Kit.head)
			if zoom > 1.75 or hover.get("place", "") == id:
				_text(p + Vector2(0, 17), v.name, 12, Color(0.96, 0.90, 0.78), Kit.body)
	for id in w.s.cities:
		var p := scr(World.data.cities[id].at)
		if not view.has_point(p):
			continue
		var st: Dictionary = w.s.cities[id]
		_fort(p, 0.8 if zoom < 0.9 else 1.12, w.realm_colour(st.realm).lightened(0.12))
		if st.siege > 0:
			_text(p + Vector2(0, -20), "siege", 13, Kit.ROSE, Kit.semi)
	var here := scr(w.s.pos)
	over.draw_arc(here, sight() * zoom, 0, TAU, 90, Color(1, 0.95, 0.8, 0.16), 1.5, true)
	for q in w.s.quests:
		if q.has("pos"):
			_text(scr(q.pos) + Vector2(0, -12), "?", 22, Kit.GOLD, Kit.head)
	var mine := Crowns.active(w)
	if mine != "":
		var f := scr(Crowns.where(w, mine)) + Vector2(12, -16)
		over.draw_line(f, f + Vector2(0, -24), Color("3a2412"), 3.0, true)
		over.draw_colored_polygon(PackedVector2Array([f + Vector2(0, -25), f + Vector2(20, -19), f + Vector2(0, -12)]), Kit.GOLD)
	if not pin.is_empty():
		var at := scr(pin.at)
		over.draw_arc(at, 15.0 + sin(clock * 3.0) * 3.0, 0, TAU, 32, Color(Kit.GOLD, 0.9), 2.5, true)
		_text(at + Vector2(0, -26), pin.text, 17, Kit.GOLD, Kit.semi)
		if pin.note != "":
			_text(at + Vector2(0, 46), pin.note, 13, Kit.CREAM, Kit.body)
	for p in w.s.parties:
		var own: bool = p.has("van") or p.has("venture")
		if not seen(p) and not own:      # your own men write to you
			continue
		var at := scr(p.pos)
		var c: Color = Color(0.25, 0.22, 0.2) if p.kind == "bandits" else w.realm_colour(p.realm)
		if p.get("sea", false):
			_ship(at, 1.0, c.lightened(0.1), Color("ffcf3f") if own else (Color(0.30, 0.24, 0.22) if p.kind == "bandits" else Color(0.95, 0.90, 0.78)), not p.path.is_empty())
		else: _rider(at, 1.25 if p.has("far") else 1.0, c.lightened(0.1), {bandits = Color(0.35, 0.18, 0.14), caravan = Color("ffcf3f") if own else Color(0.86, 0.78, 0.6)}.get(p.kind, c.darkened(0.2)), not p.path.is_empty())
		if own:
			over.draw_arc(at + Vector2(0, 5), 9, 0, TAU, 20, Color(Kit.GOLD, 0.9), 1.6, true)
		var foe: bool = p.kind == "bandits" or w.hostile(p.realm)
		if zoom > 1.2 or hover.get("band", -1) == p.id or wanted(p):
			_text(at + Vector2(0, 24 if wanted(p) else -20), ("%s, %d" % [p.name, p.men]) if hover.get("band", -1) == p.id or wanted(p) else str(p.men), 12, Kit.ROSE if foe else Kit.CREAM, Kit.body)
	if w.s.at == "":
		over.draw_arc(here + Vector2(0, 5), 11, 0, TAU, 24, Color(Kit.GOLD, 0.9), 2.0, true)
	if Abroad.afloat(w): _ship(here, 1.45, Color("d8222c"), Color("f4e6c0"), not w.s.path.is_empty())
	else: _rider(here, 1.35, Color("d8222c"), Color("f1e3c4"), not w.s.path.is_empty())
	for id in w.s.cities:
		var p := scr(World.data.cities[id].at)
		if view.has_point(p):
			_text(p + Vector2(0, 26), World.data.cities[id].name, 18 if zoom > 0.9 else 14, Kit.CREAM, Kit.head)
