class_name MapView
extends Control
## The painted map: drag or WASD to move, wheel to zoom, click a province, right-click to march.

signal picked(p: String)
signal ordered(p: String)

var g: Sim
var off := Vector2.ZERO
var zoom := 1.0
var goal_zoom := 1.0
var sel := ""
var mode := "realms"
var tex: TextureRect
var over: Control
var mat: ShaderMaterial
var idimg: Image
var pal: Image
var paltex: ImageTexture
var drag := false
var moved := 0.0
var shown := {}  # token positions, eased
var labels := []
var hover := ""


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	idimg = (load("res://assets/map/ids.png") as Texture2D).get_image()
	if idimg.is_compressed(): idimg.decompress()
	pal = Image.create(256, 2, false, Image.FORMAT_RGBA8)
	paltex = ImageTexture.create_from_image(pal)
	mat = ShaderMaterial.new()
	mat.shader = load("res://ui/map.gdshader")
	mat.set_shader_parameter("ids", load("res://assets/map/ids.png"))
	mat.set_shader_parameter("pal", paltex)
	mat.set_shader_parameter("size", Data.map_size)
	tex = TextureRect.new()
	tex.texture = load("res://assets/map/relief.jpg")
	tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	tex.material = mat
	tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tex)
	over = Control.new()
	over.set_anchors_preset(Control.PRESET_FULL_RECT)
	over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	over.draw.connect(_draw_over)
	add_child(over)


func pos(p: String) -> Vector2: return Vector2(Data.geo[p].x, Data.geo[p].y)


func centre(p: String, z := 0.0) -> void:
	if z > 0:
		zoom = z
		goal_zoom = z
	off = size / 2.0 - pos(p) * zoom
	_clamp()


func _clamp() -> void:
	var m := Data.map_size * zoom
	off.x = clampf(off.x, size.x - m.x, 0) if m.x > size.x else (size.x - m.x) / 2
	off.y = clampf(off.y, size.y - m.y, 0) if m.y > size.y else (size.y - m.y) / 2


func refresh() -> void:
	if g == null or g.S.is_empty(): return
	var keys: Array = g.S.R.keys()
	for i in Data.order.size():
		var p: String = Data.order[i]
		var x: Dictionary = g.S.P[p]
		var c: Color
		var a := .46
		match mode:
			"realms":
				if x.owner == "me": c = Color("e8b23a"); a = .58
				else: c = Color(g.S.R[x.owner].col)
			"order":
				c = Color("a83226").lerp(Color("4f9a57"), clampf((x.control - x.unrest * .6) / 75.0, 0, 1)) if x.owner == "me" else Color("77706a")
			"wealth": c = Color("5b4a3a").lerp(Color("f0c040"), clampf((x.farm + x.trade) * x.prosp / 1100.0, 0, 1))
			"faith": c = {"M": Color("3f8f5f"), "H": Color("dc7a2e"), "B": Color("8f4fa0"), "X": Color("e0e0e8")}[x.faith]
		pal.set_pixel(i + 1, 0, Color(c, a))
		var o: float = (keys.find(x.owner) + 2) / 255.0 if x.owner != "me" else 1.0 / 255.0
		pal.set_pixel(i + 1, 1, Color(o, 1.0 if p == sel else 0.0, 1.0 if x.occ != "" else 0.0, 1))
	paltex.update(pal)
	_labels()
	over.queue_redraw()


func _labels() -> void:
	labels = []
	var by := {}
	for p in g.S.P:
		var o: String = g.S.P[p].owner
		if not by.has(o): by[o] = []
		by[o].append(p)
	for o in by:
		# the name goes on the province nearest the middle, so it never lands in the sea
		var mid := Vector2.ZERO
		for p in by[o]: mid += pos(p)
		mid /= by[o].size()
		var best: String = by[o][0]
		for p in by[o]:
			if pos(p).distance_to(mid) < pos(best).distance_to(mid): best = p
		var at := pos(best)
		var n: String = g.me().name.split(" ")[-1] + "'s land" if o == "me" else g.S.R[o].name.trim_prefix("the ")
		if by[o].size() == 1: n = ""  # the town's name is enough
		labels.append([n.to_upper(), at, by[o].size(), o])
	labels.sort_custom(func(a, b): return a[2] > b[2])


func at_mouse(m: Vector2) -> String:
	var q := (m - off) / zoom
	if q.x < 0 or q.y < 0 or q.x >= idimg.get_width() or q.y >= idimg.get_height(): return ""
	var i := roundi(idimg.get_pixelv(Vector2i(q)).r * 255)
	return Data.order[i - 1] if i > 0 and i <= Data.order.size() else ""


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP and e.pressed: _zoom_at(e.position, 1.13)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN and e.pressed: _zoom_at(e.position, 1 / 1.13)
		elif e.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_MIDDLE]:
			if e.pressed:
				drag = true
				moved = 0
			else:
				drag = false
				if moved < 6 and e.button_index == MOUSE_BUTTON_LEFT: picked.emit(at_mouse(e.position))
		elif e.button_index == MOUSE_BUTTON_RIGHT and e.pressed:
			var p := at_mouse(e.position)
			if p != "": ordered.emit(p)
	elif e is InputEventMouseMotion:
		if drag:
			off += e.relative
			moved += e.relative.length()
			_clamp()
		var h := at_mouse(e.position)
		if h != hover:
			hover = h
			tooltip_text = _tip(h)
	elif e is InputEventMagnifyGesture: _zoom_at(e.position, e.factor)
	elif e is InputEventPanGesture:
		off -= e.delta * 12
		_clamp()


func _tip(p: String) -> String:
	if p == "": return ""
	var x: Dictionary = g.S.P[p]
	return "%s\n%s" % [Data.provinces[p].name, "Yours" + (", held by " + g.ch(x.holder).name if x.holder != "" else "") if x.owner == "me" else g.S.R[x.owner].name.capitalize() + ", " + g.S.R[x.owner].ruler]


func _zoom_at(m: Vector2, f: float) -> void:
	var z := clampf(zoom * f, .42, 2.4)
	off = m - (m - off) * (z / zoom)
	zoom = z
	_clamp()


func _process(dt: float) -> void:
	if not is_visible_in_tree(): return
	var v := Vector2(Input.get_axis("ui_left", "ui_right"), Input.get_axis("ui_up", "ui_down"))
	if get_viewport().gui_get_focus_owner() == null:
		v += Vector2(float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)), float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W)))
	if v != Vector2.ZERO:
		off -= v * 620 * dt
	_clamp()
	tex.position = off
	tex.size = Data.map_size * zoom
	mat.set_shader_parameter("zoom", zoom)
	mat.set_shader_parameter("pulse", sin(Time.get_ticks_msec() / 260.0))
	over.queue_redraw()


func _draw_over() -> void:
	if g == null or g.S.is_empty(): return
	var F := Kit.head
	var taken: Array[Rect2] = []
	for l in labels:
		if l[0] == "": continue
		var s: float = clampf((9 + sqrt(l[2]) * 7.0) * (zoom * .85 + .25), 11, 46)
		var q: Vector2 = off + l[1] * zoom + Vector2(0, -12)
		var w := F.get_string_size(l[0], HORIZONTAL_ALIGNMENT_LEFT, -1, int(s)).x
		var box := Rect2(q - Vector2(w / 2, s * .8), Vector2(w, s))
		if taken.any(func(x): return x.intersects(box)): continue
		taken.append(box)
		over.draw_string_outline(F, q - Vector2(w / 2, 0), l[0], HORIZONTAL_ALIGNMENT_LEFT, -1, int(s), int(s / 4), Color(1, .95, .8, .5))
		over.draw_string(F, q - Vector2(w / 2, 0), l[0], HORIZONTAL_ALIGNMENT_LEFT, -1, int(s), Color(.16, .06, .05, .92))
	for p in Data.order:
		var q := off + pos(p) * zoom
		if not Rect2(Vector2(-40, -40), size + Vector2(80, 80)).has_point(q): continue
		var x: Dictionary = g.S.P[p]
		var cap: bool = p == g.S.cap
		var r := 5.5 if cap else 3.4
		over.draw_circle(q, r + 1.6, Color(.12, .05, .05))
		over.draw_circle(q, r, Color("f7d774") if x.owner == "me" else Color("efe3c6"))
		if x.fort >= 3: over.draw_arc(q, r + 3.4, 0, TAU, 20, Color(.12, .05, .05, .8), 1.4)
		if zoom > .82 or cap or p == sel:
			var n: String = Data.provinces[p].name
			var fs := 13 if zoom < 1.4 else 15
			var w := Kit.semi.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			over.draw_string_outline(Kit.semi, q + Vector2(-w / 2, 20), n, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 5, Color(1, .96, .84, .75))
			over.draw_string(Kit.semi, q + Vector2(-w / 2, 20), n, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(.14, .06, .05))
	var h: Dictionary = g.S.host
	if h.up:
		var a := pos(h.at)
		for n in h.path:
			over.draw_dashed_line(off + a * zoom, off + pos(n) * zoom, Color("7a1f18"), 4, 9)
			a = pos(n)
		_token("me", pos(h.at) + Vector2(-14, -10), g.war.men(), Color("a83226"), h.siege != "")
	for r in g.S.wars:
		var w: Dictionary = g.S.wars[r]
		if w.men > 0: _token(r, pos(w.at) + Vector2(16, -8), War.comma(snappedf(w.men * 1.4, 100)), Color(g.S.R[r].col).darkened(.35), false)


func _token(id: String, at: Vector2, txt: String, c: Color, siege: bool) -> void:
	shown[id] = shown.get(id, at).lerp(at, .08) if shown.has(id) else at
	var q: Vector2 = off + shown[id] * zoom
	over.draw_line(q, q + Vector2(0, -46), Color(.12, .05, .05), 4)
	over.draw_line(q, q + Vector2(0, -46), Color("e6bf72"), 2)
	var wave := sin(Time.get_ticks_msec() / 230.0 + at.x) * 2.5
	var pts := PackedVector2Array([q + Vector2(1, -46), q + Vector2(30, -44 + wave), q + Vector2(24, -35 + wave), q + Vector2(31, -26 + wave), q + Vector2(1, -24)])
	over.draw_colored_polygon(pts, c)
	over.draw_polyline(pts, Color("e6bf72"), 1.5)
	over.draw_circle(q + Vector2(12, -35 + wave * .5), 4.5, Color("e6bf72"))
	var w := Kit.semi.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
	over.draw_rect(Rect2(q + Vector2(-w / 2 - 6, 2), Vector2(w + 12, 18)), Color(.1, .04, .05, .92))
	over.draw_string(Kit.semi, q + Vector2(-w / 2, 16), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Kit.CREAM)
	if siege: over.draw_arc(q + Vector2(0, -8), 26, 0, TAU, 26, Color("ef8d78"), 2)
