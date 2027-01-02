class_name Creator
extends Control
## Who you are, in four pages: you, your face, your past, and a last look.

const PAGES := ["You", "Your face", "Your past", "Ready"]

var app
var hero: Dictionary
var at := 0
var step := 0
var group := 0
var studio: Studio
var hold := VBoxContainer.new()
var side := Kit.col(8)
var name_box: LineEdit
var rng := RandomNumberGenerator.new()


func setup(app_, hero_: Dictionary) -> Creator:
	app = app_
	hero = hero_
	rng.randomize()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	if not hero.has("own"):
		hero.own = Own.roll(hero.sex, hero.samaj, rng)
	if not hero.has("story"):
		hero.story = []
	var mid := CenterContainer.new()
	mid.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(mid)
	var p := Kit.panel(Kit.box("panel", 24, Vector4(30, 24, 30, 24), true))
	p.custom_minimum_size = Vector2(1200, 670)
	mid.add_child(p)
	var row := Kit.row(26)
	p.add_child(row)
	hold.add_theme_constant_override("separation", 8)
	row.add_child(hold)
	side.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(side)
	_portrait()
	show_page(0)
	return self


func _portrait() -> void:
	_empty(hold)
	studio = null
	if hero.get("painted", false):
		hold.add_child(Kit.portrait("women/%s_t.jpg" % hero.face if hero.sex == "f" else "men/%s.jpg" % hero.face, 380, hero.sex == "f"))
	else:
		studio = Studio.new().setup(Gear.look_of({coat = "jama", hat = _hat(), own = hero.own}, hero.sex, World.data.samaj[hero.samaj].colour, 0.3), 380, true)
		hold.add_child(studio)
	var who := Kit.label("", 15, Kit.DIM, null, true)
	who.custom_minimum_size.x = 380
	who.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	who.text = "%s, %s, of %s" % [World.data.samaj[hero.samaj].name, World.FAITHS[hero.faith], World.data.cities[hero.home].name]
	if studio:
		who.text += "\nMove the mouse across the picture to turn your head"
	hold.add_child(who)


func _hat() -> String:
	return hero.get("hat", "veil" if hero.sex == "f" else "plain")


func _empty(n: Node) -> void:
	for c in n.get_children():
		n.remove_child(c)
		c.queue_free()


func _keep_name() -> void:
	if name_box and is_instance_valid(name_box):
		hero.name = name_box.text.strip_edges()


func show_page(i: int) -> void:
	_keep_name()
	at = i
	_empty(side)
	var tabs := Kit.row(6)
	side.add_child(tabs)
	for k in PAGES.size():
		var b: Button = app._but(tabs, PAGES[k], show_page.bind(k))
		b.toggle_mode = true
		b.button_pressed = k == at
	var body := Kit.col(8)
	body.size_flags_vertical = SIZE_EXPAND_FILL
	side.add_child(body)
	[_you, _face, _past, _ready_page][at].call(body)
	var foot := Kit.row(8)
	side.add_child(foot)
	app._but(foot, "Back", app.title if at == 0 else show_page.bind(at - 1))
	if at < 3:
		app._but(foot, "Next", show_page.bind(at + 1))
	else:
		app._but(foot, "Ride out", app.begin, "" if hero.story.size() == 8 else "Finish your past first", hero.story.size() == 8)


# --- You -------------------------------------------------------------------------

func _you(v: Control) -> void:
	v.add_child(Kit.title("Who are you?", 28))
	var nr := Kit.row(8)
	v.add_child(nr)
	var nl := Kit.label("Name", 15, Kit.DIM)
	nl.custom_minimum_size.x = 110
	nr.add_child(nl)
	name_box = LineEdit.new()
	name_box.max_length = 24
	name_box.text = hero.name
	name_box.placeholder_text = "Your name"
	name_box.size_flags_horizontal = SIZE_EXPAND_FILL
	nr.add_child(name_box)
	app._pick(v, "You are", ["A man", "A woman"], int(hero.sex == "f"), func(i):
		hero.sex = "f" if i else "m"
		hero.face = app.FACES[0] if i else app.MEN[0]
		hero.erase("hat")
		hero.own = Own.roll(hero.sex, hero.samaj, rng)
		Story.tidy(hero)
		_portrait()
		show_page(0))
	app._slide(v, "Age: %d" % hero.age, hero.age, 18, 30, func(x): hero.age = int(x))
	var sr: Control = v.get_child(-1)
	sr.get_child(1).step = 1
	sr.get_child(1).value_changed.connect(func(x): sr.get_child(0).text = "Age: %d" % int(x))
	var folk: Dictionary = app.FOLK
	var fs: Array = folk.keys()
	app._pick(v, "Faith", fs.map(func(k): return World.FAITHS[k]), fs.find(hero.faith), func(i):
		hero.faith = fs[i]
		if not hero.samaj in folk[hero.faith]:
			hero.samaj = folk[hero.faith][0]
		_changed_people(), ["Any number of wives, of Hindu, Buddhist, Jain or Sikh families", "Up to four wives, of any faith", "Any number of wives, of Hindu, Buddhist, Jain or Sikh families", "Any number of wives, of Hindu, Buddhist, Jain or Sikh families", "One wife"])
	var sm: Array = folk[hero.faith]
	app._pick(v, "People", sm.map(func(k): return World.data.samaj[k].name), sm.find(hero.samaj), func(i):
		hero.samaj = sm[i]
		_changed_people(), sm.map(func(k): return World.data.samaj[k].text))
	var says := Kit.label(World.data.samaj[hero.samaj].text, 14, Kit.DIM, null, true)
	v.add_child(says)
	var lands: Array = LANDS.keys()
	var land := 0
	for i in lands.size():
		if World.data.cities[hero.home].realm in LANDS[lands[i]]:
			land = i
	app._pick(v, "Country", lands, land, func(i):
		var first: String = World.data.realms[LANDS[lands[i]][0]].capital
		if World.data.cities[hero.home].realm not in LANDS[lands[i]]:
			hero.home = first
			_portrait()
			show_page(0))
	var homes: Array = World.data.cities.keys().filter(func(c): return World.data.cities[c].realm in LANDS[lands[land]])
	app._pick(v, "Home", homes.map(func(c): return World.data.cities[c].name), homes.find(hero.home), func(i):
		hero.home = homes[i]
		_portrait()
		show_page(0))
	var ruled := World.data.realms[World.data.cities[hero.home].realm] as Dictionary
	v.add_child(Kit.label("The ruler here is %s. %s" % [World.data.lords.values().filter(func(l): return l.realm == ruled.id and l.rank == "ruler")[0].name, ruled.text], 14, Kit.DIM, null, true))
	app._pick(v, "The world is", ["Calm", "Normal", "Wild"], hero.wild, func(i): hero.wild = i, ["Fewer shocks, gentler blows", "", "More trouble, harder fights"])


const LANDS := {"The north" = ["dara"], "Bengal and the east" = ["shuja", "ahom", "arakan"], "Rajputana" = ["mewar", "marwar", "amber"], "Gujarat" = ["murad"], "The Deccan" = ["aurangzeb", "maratha", "bijapur", "golconda", "gond", "bastar"], "The far south" = ["mysore", "madurai", "calicut", "kandy"], "The mountains" = ["persia", "ladakh", "nepal"], "The foreign ports" = ["firangi", "english", "dutch"]}

var paint_of := ""          ## whose paintings are on show; "" means your own people's


func _changed_people() -> void:
	paint_of = ""
	if not hero.get("touched", false):
		hero.own = Own.roll(hero.sex, hero.samaj, rng)
	Story.tidy(hero)
	_portrait()
	show_page(0)


# --- Your face ---------------------------------------------------------------------

func _face(v: Control) -> void:
	var painted: bool = hero.get("painted", false)
	app._pick(v, "Portrait", ["Shape it yourself", "Choose a painting"], int(painted), func(i):
		hero.painted = i == 1
		_portrait()
		show_page(1), ["The same face rides into battle and walks the streets", "In battle you'll wear the closest face there is"])
	if painted:
		var folk: String = paint_of if paint_of != "" else app.PEOPLES.get(hero.samaj, "north")
		var names: Array = app.PAINTED.keys()
		app._pick(v, "People", names.map(func(k): return app.PAINTED[k][0]), names.find(folk), func(i):
			paint_of = names[i]
			show_page(1))
		var flow := HFlowContainer.new()
		flow.add_theme_constant_override("h_separation", 10)
		flow.add_theme_constant_override("v_separation", 10)
		v.add_child(flow)
		for f in app.paintings(folk, hero.sex):
			var b := Button.new()
			b.custom_minimum_size = Vector2(150, 184)
			var pic := Kit.portrait("women/%s_t.jpg" % f if hero.sex == "f" else "men/%s.jpg" % f, 140, hero.sex == "f")
			pic.position = Vector2(5, 6)
			pic.mouse_filter = MOUSE_FILTER_IGNORE
			b.add_child(pic)
			b.pressed.connect(func():
				hero.face = f
				_portrait())
			flow.add_child(b)
		return
	var o: Dictionary = hero.own
	var top := Kit.row(8)
	v.add_child(top)
	app._but(top, "Surprise me", func():
		hero.own = Own.roll(hero.sex, hero.samaj, rng)
		Own.dress(studio.face, hero.own, studio.hat)
		show_page(1))
	app._but(top, "Plain face", func():
		for k in o.shape:
			o.shape[k] = 0.0
		_redraw()
		show_page(1))
	var hats: Array = ["veil", "none"] if hero.sex == "f" else ["plain", "rajput", "mughal", "afghan", "none"]
	app._but(top, "Change headgear", func():
		hero.hat = hats[(hats.find(_hat()) + 1) % hats.size()]
		_portrait())
	_swatches(v, "Skin", Own.TONES, Own.TONE_NAMES, "tone")
	_swatches(v, "Hair", Own.HAIRS, Own.HAIR_NAMES, "hair")
	_swatches(v, "Eyes", Own.EYES, Own.EYE_NAMES, "eye")
	if hero.sex == "m":
		app._pick(v, "Beard", Own.BEARDS.map(func(b): return b[0]), int(o.beard), func(i):
			o.beard = i
			_redraw())
	var worn := Kit.row(6)
	v.add_child(worn)
	var wl := Kit.label("Hair is worn", 15, Kit.DIM)
	wl.custom_minimum_size.x = 110
	worn.add_child(wl)
	var styles := HFlowContainer.new()
	styles.size_flags_horizontal = SIZE_EXPAND_FILL
	worn.add_child(styles)
	for i in Own.LOCKS[o.sex].size():
		var b: Button = app._but(styles, Own.LOCKS[o.sex][i][0], func():
			o.locks = i
			hero.touched = true
			if _hat() != "none":      # so that you can see it
				hero.hat = "none"
				_portrait()
			else:
				_redraw()
			show_page(1))
		b.toggle_mode = true
		b.button_pressed = i == int(o.get("locks", 0))
	var mr := Kit.row(8)
	v.add_child(mr)
	var ml := Kit.label("Marks", 15, Kit.DIM)
	ml.custom_minimum_size.x = 110
	mr.add_child(ml)
	for m in Own.MARKS:
		if m[0] == "tikka" and o.sex != "f":
			continue
		var b: Button = app._but(mr, m[1], func():
			if m[0] in o.mark:
				o.mark.erase(m[0])
			else:
				o.mark.append(m[0])
			_redraw())
		b.toggle_mode = true
		b.button_pressed = m[0] in o.mark
	var gr := Kit.row(6)
	v.add_child(gr)
	for i in Own.SHAPES.size():
		var b: Button = app._but(gr, Own.SHAPES[i][0], func():
			group = i
			show_page(1))
		b.toggle_mode = true
		b.button_pressed = i == group
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 3)
	v.add_child(grid)
	for s in Own.SHAPES[group][1]:
		var cell := Kit.row(8)
		cell.size_flags_horizontal = SIZE_EXPAND_FILL
		grid.add_child(cell)
		var l := Kit.label(s[1], 14, Kit.DIM)
		l.custom_minimum_size.x = 130
		cell.add_child(l)
		var sl := HSlider.new()
		sl.min_value = 0.0 if s[0] in ["north", "east", "south", "age"] else -1.0
		sl.max_value = 1.0
		sl.step = 0.05
		sl.value = o.shape.get(s[0], 0.0)
		sl.size_flags_horizontal = SIZE_EXPAND_FILL
		sl.custom_minimum_size.y = 24
		sl.value_changed.connect(func(x):
			o.shape[s[0]] = x
			_redraw())
		cell.add_child(sl)


func _redraw() -> void:
	hero.touched = true
	Own.dress(studio.face, hero.own, studio.hat)


func _swatches(v: Control, head: String, cols: Array, names: Array, key: String) -> void:
	var row := Kit.row(6)
	v.add_child(row)
	var l := Kit.label(head, 15, Kit.DIM)
	l.custom_minimum_size.x = 110
	row.add_child(l)
	var all: Array = []
	for i in cols.size():
		var b := Button.new()
		b.custom_minimum_size = Vector2(44, 28)
		b.tooltip_text = names[i]
		var c: Color = (cols[i] as Color).linear_to_srgb() if key != "tone" else (cols[i] as Color).lightened(0.12)
		var paint := func(on: bool):
			for st in ["normal", "hover", "pressed", "focus"]:
				var sb := StyleBoxFlat.new()
				sb.bg_color = c
				sb.set_border_width_all(3 if on else 1)
				sb.border_color = Kit.GOLD if on else Color("6b4a24")
				sb.set_corner_radius_all(4)
				b.add_theme_stylebox_override(st, sb)
		paint.call(i == int(hero.own[key]))
		all.append(paint)
		b.pressed.connect(func():
			hero.own[key] = i
			for k in all.size():
				all[k].call(k == i)
			_redraw())
		row.add_child(b)


# --- Your past ------------------------------------------------------------------------

func _past(v: Control) -> void:
	var steps := HFlowContainer.new()
	steps.add_theme_constant_override("h_separation", 5)
	steps.add_theme_constant_override("v_separation", 5)
	v.add_child(steps)
	for i in Story.STEPS.size():
		var o := Story.picked(hero, Story.STEPS[i][0])
		var b := Kit.button(str(i + 1) + ("" if o.is_empty() else " ✓"), func():
			app.click()
			step = i
			show_page(2), Story.STEPS[i][1] + ("" if o.is_empty() else ": " + o.title))
		b.toggle_mode = true
		b.button_pressed = i == step
		steps.add_child(b)
	app._but(steps, "Roll a whole life", func():
		Story.roll(hero)
		show_page(3))
	v.add_child(Kit.title(Story.STEPS[step][1], 24))
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	var list := Kit.col(6)
	list.size_flags_horizontal = SIZE_EXPAND_FILL
	sc.add_child(list)
	var now := Story.picked(hero, Story.STEPS[step][0])
	for o: Dictionary in Story.choices(Story.STEPS[step][0], hero):
		var card := PanelContainer.new()
		var sb := StyleBoxFlat.new()
		var on: bool = not now.is_empty() and now.tag == o.tag
		sb.bg_color = Color(0.35, 0.16, 0.08, 0.75) if on else Color(0.10, 0.05, 0.04, 0.55)
		sb.border_color = Kit.GOLD if on else Color("6b4a24")
		sb.set_border_width_all(2 if on else 1)
		sb.set_corner_radius_all(5)
		sb.set_content_margin_all(9)
		card.add_theme_stylebox_override("panel", sb)
		card.mouse_default_cursor_shape = CURSOR_POINTING_HAND
		card.mouse_filter = MOUSE_FILTER_PASS
		list.add_child(card)
		var c := Kit.col(3)
		card.add_child(c)
		c.add_child(Kit.label(o.title, 17, Kit.GOLD, Kit.semi))
		c.add_child(Kit.label(o.text, 14, Kit.CREAM, null, true))
		c.add_child(_effects_row(o.does))
		for n in card.find_children("*", "Control", true, false):
			n.mouse_filter = MOUSE_FILTER_IGNORE
		card.gui_input.connect(func(e):
			if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not e.pressed:
				choose(o))


func choose(o: Dictionary) -> void:
	app.click()
	Story.pick(hero, o)
	for i in Story.STEPS.size():
		if Story.picked(hero, Story.STEPS[i][0]).is_empty():
			step = i
			show_page(2)
			return
	show_page(3)


static func _effects_row(does: String) -> Control:
	var f := HFlowContainer.new()
	f.add_theme_constant_override("h_separation", 14)
	f.add_theme_constant_override("v_separation", 0)
	for w in Story.words(does):
		f.add_child(Kit.label(w[0], 13, Color("9fc27a") if w[1] else Kit.ROSE))
	return f


# --- A last look ------------------------------------------------------------------------

func _ready_page(v: Control) -> void:
	v.add_child(Kit.title(hero.name if hero.name != "" else "The story so far", 28))
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	var list := Kit.col(7)
	list.size_flags_horizontal = SIZE_EXPAND_FILL
	sc.add_child(list)
	for i in Story.STEPS.size():
		var o := Story.picked(hero, Story.STEPS[i][0])
		var r := Kit.row(10)
		list.add_child(r)
		var c := Kit.col(1)
		c.size_flags_horizontal = SIZE_EXPAND_FILL
		r.add_child(c)
		if o.is_empty():
			c.add_child(Kit.label(Story.STEPS[i][1] + ": not chosen yet", 15, Kit.ROSE))
		else:
			c.add_child(Kit.label(o.title, 15, Kit.GOLD, Kit.semi))
			c.add_child(_effects_row(o.does))
		app._but(r, "Change" if not o.is_empty() else "Choose", func():
			step = i
			show_page(2))
	v.add_child(Kit.label("People will have heard about some of this. They won't all have heard the same thing.", 14, Kit.DIM, null, true))
