class_name Kit
extends RefCounted
## Colours, fonts and small widgets shared by every screen.

const GOLD := Color("e6bf72")
const CREAM := Color("f3e6c8")
const DIM := Color("b9a68c")
const INK := Color("2c1716")
const BROWN := Color("6d4a34")
const RED := Color("a83226")
const ROSE := Color("ef8d78")
const GREEN := Color("93c98a")
const DGREEN := Color("3c6b3a")

static var head: Font = load("res://assets/fonts/gloock.ttf")
static var body: Font = load("res://assets/fonts/inter.ttf")
static var semi: Font = load("res://assets/fonts/inter_semibold.ttf")
static var cache := {}


static func tex(path: String) -> Texture2D:
	if not cache.has(path): cache[path] = load("res://assets/%s" % path) if ResourceLoader.exists("res://assets/%s" % path) else null
	return cache[path]


static func box(name: String, m: int, pad := Vector4(10, 6, 10, 6), tile := false) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = tex("ui/%s.png" % name)
	s.set_texture_margin_all(m)
	if tile:
		s.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
		s.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	s.content_margin_left = pad.x
	s.content_margin_top = pad.y
	s.content_margin_right = pad.z
	s.content_margin_bottom = pad.w
	return s


static func theme() -> Theme:
	var t := Theme.new()
	t.default_font = body
	t.default_font_size = 15
	for k in [["normal", "btn"], ["hover", "btn_h"], ["pressed", "btn_p"], ["disabled", "btn_d"], ["focus", ""]]:
		t.set_stylebox(k[0], "Button", box(k[1], 9, Vector4(13, 6, 13, 7)) if k[1] != "" else StyleBoxEmpty.new())
	t.set_color("font_color", "Button", CREAM)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_disabled_color", "Button", Color("958779"))
	t.set_color("font_color", "Label", CREAM)
	var tip := StyleBoxFlat.new()
	tip.bg_color = Color("1b1014")
	tip.border_color = Color("8c622c")
	tip.set_border_width_all(1)
	tip.set_content_margin_all(9)
	t.set_stylebox("panel", "TooltipPanel", tip)
	t.set_color("font_color", "TooltipLabel", CREAM)
	t.set_font_size("font_size", "TooltipLabel", 14)
	var bar := StyleBoxFlat.new()
	bar.bg_color = Color("8c622c")
	bar.set_corner_radius_all(3)
	bar.content_margin_left = 6
	var trough := StyleBoxFlat.new()
	trough.bg_color = Color(0, 0, 0, .22)
	trough.set_corner_radius_all(3)
	trough.content_margin_left = 6
	for k in ["grabber", "grabber_highlight", "grabber_pressed"]: t.set_stylebox(k, "VScrollBar", bar)
	t.set_stylebox("scroll", "VScrollBar", trough)
	var le := StyleBoxFlat.new()
	le.bg_color = Color("fbf1d9")
	le.border_color = BROWN
	le.set_border_width_all(1)
	le.set_content_margin_all(8)
	t.set_stylebox("normal", "LineEdit", le)
	t.set_color("font_color", "LineEdit", INK)
	t.set_color("caret_color", "LineEdit", INK)
	var rail := StyleBoxFlat.new()
	rail.bg_color = Color(1, 1, 1, .13)
	rail.set_corner_radius_all(3)
	rail.content_margin_top = 3
	rail.content_margin_bottom = 3
	t.set_stylebox("slider", "HSlider", rail)
	var full: StyleBoxFlat = rail.duplicate()
	full.bg_color = GOLD.darkened(.3)
	t.set_stylebox("grabber_area", "HSlider", full)
	t.set_stylebox("grabber_area_highlight", "HSlider", full)
	t.set_color("font_placeholder_color", "LineEdit", Color(INK, .5))
	return t


static func label(s: String, size := 15, col := CREAM, font: Font = null, wrap := false) -> Label:
	var l := Label.new()
	l.text = s
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	if font: l.add_theme_font_override("font", font)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


static func title(s: String, size := 24, col := GOLD) -> Label:
	return label(s, size, col, head)


static func button(s: String, f: Callable, tip := "", on := true) -> Button:
	var b := Button.new()
	b.text = s
	b.tooltip_text = tip
	b.disabled = not on
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if on else Control.CURSOR_ARROW
	b.pressed.connect(f)
	return b


static func row(gap := 8) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", gap)
	return h


static func col(gap := 6) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", gap)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return v


static func gap(w := 0, h := 0) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(w, h)
	if w == 0 and h == 0: c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return c


static func icon(name: String, size := 18, colr := GOLD) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex("ui/ic_%s.png" % name)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(size, size)
	t.modulate = colr
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


static func rule(c := Color("8c622c")) -> ColorRect:
	var r := ColorRect.new()
	r.color = Color(c, .6)
	r.custom_minimum_size = Vector2(0, 1)
	return r


static func panel(style: StyleBox) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", style)
	return p


static func chip(s: String, c := CREAM, tip := "") -> PanelContainer:
	var p := panel(box("chip", 9, Vector4(9, 3, 9, 4)))
	p.add_child(label(s, 13, c))
	p.tooltip_text = tip
	return p


## A picture cropped to fill its space.
static func picture(path: String, size: Vector2, top := false) -> TextureRect:
	var t := TextureRect.new()
	var full := tex(path)
	if full and top:
		var a := AtlasTexture.new()
		a.atlas = full
		var fw := full.get_width()
		var fh: float = minf(full.get_height(), fw * size.y / size.x)
		a.region = Rect2((fw - fh * size.x / size.y) / 2.0, 0, fh * size.x / size.y, fh)
		t.texture = a
	else: t.texture = full
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	t.custom_minimum_size = size
	t.clip_contents = true
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


static func face_path(c: Dictionary) -> String:
	if c.sex == "f" and ResourceLoader.exists("res://assets/women/%s_t.jpg" % c.pic): return "women/%s_t.jpg" % c.pic
	return "men/%s.jpg" % c.pic


## A portrait in its painted arch.
static func portrait(path: String, w: float, female := false) -> Control:
	var h := w * 1.2
	var c := Control.new()
	c.custom_minimum_size = Vector2(w, h)
	c.mouse_filter = Control.MOUSE_FILTER_PASS
	var p := picture(path, Vector2(w * .93, h * .95), true)
	p.position = Vector2(w * .035, h * .035)
	p.size = Vector2(w * .93, h * .95)
	c.add_child(p)
	var f := TextureRect.new()
	f.texture = tex("ui/arch_f.png" if female else "ui/arch.png")
	f.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	f.size = Vector2(w, h)
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(f)
	return c


static func bar(v: float, w: float, c: Color, h := 7) -> Control:
	var b := ColorRect.new()
	b.color = Color(0, 0, 0, .45)
	b.custom_minimum_size = Vector2(w, h)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var f := ColorRect.new()
	f.color = c
	f.size = Vector2(w * clampf(v / 100.0, 0, 1), h)
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(f)
	return b


static func feel(v: float) -> Color:
	return ROSE if v < 35 else (GOLD if v < 60 else GREEN)


static func signed(v: float) -> String: return "%+d" % roundi(v)
