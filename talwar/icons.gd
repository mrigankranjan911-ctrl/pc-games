class_name Icons
## Pictures of things you can buy, wear and eat. They're photographs of the game's own models: tests/icon_sheet.gd takes them.

static func path(kind: String, id: String, sex := "m") -> String:
	if kind == "side":
		kind = "weapon"
	if kind == "coat" and sex == "f":
		id = "mail_f" if id in ["mail", "plate"] else "jama_f"
	return "icons/%s_%s.webp" % [kind, id]


static func of(kind: String, id: String, px := 48.0, sex := "m") -> Control:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.13, 0.08, 0.06)
	s.border_color = Color(0.55, 0.42, 0.24)
	s.set_border_width_all(1)
	s.set_corner_radius_all(5)
	s.set_content_margin_all(3)
	var p := Kit.panel(s)
	p.custom_minimum_size = Vector2(px, px)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var t := TextureRect.new()
	t.texture = Kit.tex(path(kind, id, sex))
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(px - 6, px - 6)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(t)
	return p
