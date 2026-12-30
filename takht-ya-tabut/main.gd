extends Control
## Screens and flow. The rules are all in sim/.

const SPEEDS := [0.0, 2.6, 1.3, .55]
var SAVE := "user://throne.save"
const PAGES := [["you", "You"], ["throne", "Throne"], ["realm", "Realm"], ["people", "People"], ["court", "Court"], ["laws", "Laws"], ["learn", "Learning"], ["war", "War"], ["secrets", "Secrets"], ["log", "Chronicle"]]
const CAREER_PAGES := [["you", "You"], ["throne", "Service"], ["court", "Court"], ["log", "Chronicle"]]
const CAT := {"darbar": "The open court: a petition", "letters": "Word from outside", "crown": "The weight of it", "samaj": "Among your people", "threat": "A warning", "love": "Nobody else is in the room", "court": "At court", "realm": "The realm"}

var g: Sim
var map: MapView
var top: PanelContainer
var side: VBoxContainer
var drawer: PanelContainer
var info: PanelContainer
var foot: PanelContainer
var guide: PanelContainer
var modal: Control
var toast: Label
var speed := 0
var last_speed := 1
var clock := 0.0
var page := ""
var who := ""          # character open in the drawer
var sel := ""          # province
var picking := {}      # who gets a province or an office
var result := {}       # outcome of the card just played
var steps_off := false
var cfg := {"music": .6, "sound": .8, "full": false, "steps": true}
var music: AudioStreamPlayer
var snd := {}
var testing := false  # tests must not touch the player's save


func _ready() -> void:
	if testing: SAVE = "user://test%d.save" % OS.get_process_id()
	theme = Kit.theme()
	Data.load_all()
	_load_cfg()
	music = AudioStreamPlayer.new()
	var m: AudioStreamWAV = load("res://assets/audio/music.wav")
	m.loop_mode = AudioStreamWAV.LOOP_FORWARD
	m.loop_end = int(m.get_length() * m.mix_rate)
	music.stream = m
	add_child(music)
	_volume()
	music.play()
	map = MapView.new()
	map.set_anchors_preset(PRESET_FULL_RECT)
	add_child(map)
	map.picked.connect(_pick)
	map.ordered.connect(_order)
	_build_hud()
	modal = Control.new()
	modal.set_anchors_preset(PRESET_FULL_RECT)
	modal.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(modal)
	toast = Kit.label("", 17, Kit.CREAM, Kit.semi)
	toast.add_theme_constant_override("outline_size", 8)
	toast.add_theme_color_override("font_outline_color", Color("1a0c10"))
	toast.set_anchors_and_offsets_preset(PRESET_CENTER_BOTTOM)
	toast.position.y -= 70
	toast.grow_horizontal = GROW_DIRECTION_BOTH
	toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(toast)
	title_screen()


func _load_cfg() -> void:
	var f := FileAccess.open("user://settings.json", FileAccess.READ)
	if f:
		var d: Variant = JSON.parse_string(f.get_as_text())
		if d is Dictionary: cfg.merge(d, true)
	if cfg.full and DisplayServer.get_name() != "headless": DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)


func _save_cfg() -> void:
	if testing: return
	var f := FileAccess.open("user://settings.json", FileAccess.WRITE)
	if f: f.store_string(JSON.stringify(cfg))


func _volume() -> void:
	music.volume_db = linear_to_db(maxf(.0001, cfg.music * .5))


func sound(n: String) -> void:
	if not snd.has(n):
		var p := AudioStreamPlayer.new()
		p.stream = load("res://assets/audio/%s.wav" % n)
		add_child(p)
		snd[n] = p
	snd[n].volume_db = linear_to_db(maxf(.0001, cfg.sound * .7))
	snd[n].play()


func say(t: String, bad := false) -> void:
	if t == "": return
	toast.text = t
	toast.add_theme_color_override("font_color", Kit.ROSE if bad else Kit.CREAM)
	toast.modulate.a = 1
	var tw := create_tween()
	tw.tween_interval(2.6)
	tw.tween_property(toast, "modulate:a", 0.0, .6)
	if bad: sound("deny")


## Do something that answers "" or why not.
func tryit(err: String, ok := "tap") -> void:
	if err != "": say(err, true)
	else: sound(ok)
	refresh()


# ------------------------------------------------------------ title

func clear(n: Node) -> void:
	for c in n.get_children():
		n.remove_child(c)
		c.queue_free()


func hud(on: bool) -> void:
	for n in [top, side, foot]: n.visible = on
	if not on:
		drawer.visible = false
		info.visible = false
		guide.visible = false
	map.visible = on


func title_screen() -> void:
	hud(false)
	speed = 0
	clear(modal)
	modal.mouse_filter = MOUSE_FILTER_STOP
	var bg := Kit.picture("scenes/title.jpg", Vector2(100, 100))
	bg.set_anchors_preset(PRESET_FULL_RECT)
	modal.add_child(bg)
	var sh := ColorRect.new()
	sh.color = Color(.05, .02, .04, .38)
	sh.set_anchors_preset(PRESET_FULL_RECT)
	modal.add_child(sh)
	var p := Kit.panel(Kit.box("panel", 24, Vector4(46, 40, 46, 40), true))
	p.set_anchors_and_offsets_preset(PRESET_CENTER)
	p.grow_horizontal = GROW_DIRECTION_BOTH
	p.grow_vertical = GROW_DIRECTION_BOTH
	modal.add_child(p)
	var v := Kit.col(10)
	v.custom_minimum_size.x = 400
	p.add_child(v)
	for l in [Kit.title("Takht ya Tabut", 52), Kit.label("The throne, or the coffin", 19, Kit.CREAM, Kit.head), Kit.gap(0, 10)]:
		if l is Label: l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	if FileAccess.file_exists(SAVE): v.add_child(big("Go on", load_game))
	v.add_child(big("New game", new_screen))
	v.add_child(big("How to play", func(): help_screen(title_screen)))
	v.add_child(big("Settings", func(): settings_screen(title_screen)))
	v.add_child(big("Leave", func(): get_tree().quit()))
	var n := Kit.label("Version %s" % ProjectSettings.get_setting("application/config/version"), 13, Kit.DIM)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(n)


func big(t: String, f: Callable) -> Button:
	var b := Kit.button(t, func():
		sound("tap")
		f.call())
	b.add_theme_font_override("font", Kit.head)
	b.add_theme_font_size_override("font_size", 21)
	return b


func sheet(w: float, title: String) -> VBoxContainer:
	clear(modal)
	modal.mouse_filter = MOUSE_FILTER_STOP
	if not map.visible:
		var bg := Kit.picture("scenes/title.jpg", Vector2(100, 100))
		bg.set_anchors_preset(PRESET_FULL_RECT)
		modal.add_child(bg)
	var sh := ColorRect.new()
	sh.color = Color(.05, .02, .04, .55)
	sh.set_anchors_preset(PRESET_FULL_RECT)
	modal.add_child(sh)
	var p := Kit.panel(Kit.box("panel", 24, Vector4(38, 32, 38, 32), true))
	p.set_anchors_and_offsets_preset(PRESET_CENTER)
	p.grow_horizontal = GROW_DIRECTION_BOTH
	p.grow_vertical = GROW_DIRECTION_BOTH
	modal.add_child(p)
	var v := Kit.col(10)
	v.custom_minimum_size.x = w
	p.add_child(v)
	v.add_child(Kit.title(title, 32))
	return v


var ng := {"way": "C", "start": "T", "origin": "shepherd", "court": "mughal", "pic": "", "mode": "Normal", "gift": "mar", "name": ""}

## One picture-and-words button.
func pick_card(w: float, h: float, img: String, face: float, head: String, sub: String, text: String, on: bool, f: Callable) -> Button:
	var b := Button.new()
	b.focus_mode = FOCUS_NONE
	b.custom_minimum_size = Vector2(w, h)
	b.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	for st in ["normal", "hover", "pressed"]: b.add_theme_stylebox_override(st, Kit.box("tab" if on else "chip", 9))
	b.pressed.connect(f)
	var r := Kit.row(10)
	r.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 9)
	r.mouse_filter = MOUSE_FILTER_IGNORE
	b.add_child(r)
	var p := Kit.portrait(img, face)
	p.mouse_filter = MOUSE_FILTER_IGNORE
	p.size_flags_vertical = SIZE_SHRINK_CENTER
	r.add_child(p)
	var c := Kit.col(2)
	c.mouse_filter = MOUSE_FILTER_IGNORE
	c.alignment = BoxContainer.ALIGNMENT_CENTER
	r.add_child(c)
	c.add_child(Kit.label(head, 16, Kit.GOLD, Kit.head, true))
	if sub != "": c.add_child(Kit.label(sub, 13, Kit.CREAM if on else Kit.DIM, null, true))
	if text != "": c.add_child(Kit.label(text, 14, Kit.CREAM, null, true))
	return b


func new_screen() -> void:
	var v := sheet(1110, "Who are you?")
	v.add_theme_constant_override("separation", 8)
	v.add_child(choices([["C", "Start with nothing, at eighteen"], ["L", "Start with one fort, at twenty-four"]], ng.way, func(x):
		ng.way = x
		ng.name = ""
		new_screen()))
	var set_to := func(k: String, x: String):
		ng[k] = x
		if k in ["origin", "start"]:
			ng.name = ""
			ng.pic = ""
		sound("tap")
		new_screen()
	var nm: String
	if ng.way == "C":
		var gr := GridContainer.new()
		gr.columns = 4
		gr.add_theme_constant_override("h_separation", 8)
		gr.add_theme_constant_override("v_separation", 8)
		v.add_child(gr)
		for k in Career.ORIGIN:
			var o: Dictionary = Career.ORIGIN[k]
			gr.add_child(pick_card(271, 92, "men/%s.jpg" % o.pics[0], 62, o.n, "%s  ·  birth %+d" % [o.who, o.birth], "", ng.origin == k, set_to.bind("origin", k)))
		var o: Dictionary = Career.ORIGIN[ng.origin]
		nm = o.name
		var good := []
		for k in o.sk: good.append("%s +%d" % [Sim.SKILL_NAME[k], o.sk[k]])
		v.add_child(Kit.label("%s  %s." % [o.line, ", ".join(good)], 15, Kit.CREAM, null, true))
		v.add_child(Kit.label("Whose gate do you knock on, in June 1522?", 14, Kit.DIM))
		var cs := Kit.row(8)
		v.add_child(cs)
		for k in Career.COURT:
			var c: Dictionary = Career.COURT[k]
			cs.add_child(pick_card(215, 72, "men/%s.jpg" % Data.realms[k].pic, 46, c.n, c.king, "", ng.court == k, set_to.bind("court", k)))
		v.add_child(Kit.label(Career.COURT[ng.court].line, 15, Kit.CREAM, null, true))
	else:
		var h := Kit.row(12)
		v.add_child(h)
		for k in Sim.STARTS:
			var s: Dictionary = Sim.STARTS[k]
			h.add_child(pick_card(362, 226, "men/%s.jpg" % {"T": "dara", "R": "jaswant", "A": "ghazi"}[k], 112, Data.provinces[s.prov].name, s.name + ", 24", s.line, ng.start == k, set_to.bind("start", k)))
		nm = Sim.STARTS[ng.start].name
	var r2 := Kit.row(24)
	v.add_child(r2)
	var a := Kit.col(5)
	r2.add_child(a)
	a.add_child(Kit.label("Your name", 14, Kit.DIM))
	var le := LineEdit.new()
	le.custom_minimum_size.x = 200
	le.text = ng.name if ng.name != "" else nm
	le.max_length = 22
	le.text_changed.connect(func(t): ng.name = t)
	a.add_child(le)
	if ng.way == "C":
		var fc := Kit.col(5)
		r2.add_child(fc)
		fc.add_child(Kit.label("Your face", 14, Kit.DIM))
		var fr := Kit.row(6)
		fc.add_child(fr)
		for x in Career.ORIGIN[ng.origin].pics:
			var on: bool = x == (ng.pic if ng.pic != "" else Career.ORIGIN[ng.origin].pics[0])
			var b := Button.new()
			b.focus_mode = FOCUS_NONE
			b.custom_minimum_size = Vector2(58, 68)
			for st in ["normal", "hover", "pressed"]: b.add_theme_stylebox_override(st, Kit.box("tab" if on else "chip", 9))
			b.pressed.connect(set_to.bind("pic", x))
			var p := Kit.portrait("men/%s.jpg" % x, 44)
			p.position = Vector2(7, 6)
			p.mouse_filter = MOUSE_FILTER_IGNORE
			b.add_child(p)
			fr.add_child(b)
	var b2 := Kit.col(5)
	r2.add_child(b2)
	b2.add_child(Kit.label("You were always good at", 14, Kit.DIM))
	b2.add_child(choices([["mar", "War"], ["dip", "Charm"], ["ste", "Rule"], ["int", "Cunning"], ["lrn", "Learning"]], ng.gift, func(x):
		ng.gift = x
		new_screen()))
	var r3 := Kit.col(5)
	r2.add_child(r3)
	r3.add_child(Kit.label("How rough is fate?", 14, Kit.DIM))
	var ch := choices([["Calm", "Calm"], ["Normal", "Normal"], ["Wild", "Wild"]], ng.mode, func(x):
		ng.mode = x
		new_screen())
	ch.tooltip_text = "Bad monsoons, plots, leagues and invasions come less or more often, and hit softer or harder"
	r3.add_child(ch)
	var e := Kit.row(10)
	v.add_child(e)
	e.add_child(big("Back", title_screen))
	e.add_child(Kit.gap())
	e.add_child(big("Begin: June %d" % (1522 if ng.way == "C" else 1526), func():
		g = Sim.new()
		if ng.way == "C": g.new_career(ng.origin, ng.court, le.text.strip_edges(), ng.mode, 0, {ng.gift: 3}, ng.pic)
		else: g.new_game(ng.start, le.text.strip_edges(), ng.mode, 0, {ng.gift: 3})
		steps_off = not cfg.steps
		start_play()))


func choices(list: Array, now: String, f: Callable) -> HBoxContainer:
	var h := Kit.row(6)
	for x in list:
		var b := Kit.button(x[1], func():
			sound("tap")
			f.call(x[0]))
		if x[0] == now:
			for st in ["normal", "hover"]: b.add_theme_stylebox_override(st, Kit.box("tab", 9, Vector4(13, 6, 13, 7)))
		h.add_child(b)
	return h


func start_play() -> void:
	map.g = g
	hud(true)
	page = ""
	who = ""
	sel = ""
	result = {}
	picking = {}
	speed = 0
	map.sel = ""
	map.shown.clear()
	await get_tree().process_frame
	map.centre(g.S.cap, 1.05)
	sound("fanfare")
	refresh()


func save_game(quiet := false) -> void:
	if g == null or g.S.dead.size() or g.S.battle.size():
		if not quiet: say("Not in the middle of that.", true)
		return
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f == null: return say("The save couldn't be written.", true)
	f.store_var(g.save_data())
	f.close()
	if not quiet: say("Saved.")


func load_game() -> void:
	var f := FileAccess.open(SAVE, FileAccess.READ)
	var d: Variant = f.get_var() if f else null
	if not d is Dictionary or not d.has("S"): return say("That save can't be read.", true)
	if d.S.get("v", 1) < 2: return say("That save's from the first prototype. This version can't open it.", true)
	g = Sim.new()
	g.load_data(d)
	steps_off = not cfg.steps
	start_play()


func help_screen(back: Callable) -> void:
	var v := sheet(900, "How to play")
	v.add_theme_constant_override("separation", 7)
	for t in [["The idea", "Serve a king. Become his diwan. Take the throne when he dies, and win the war for it. Then spend the rest of your life trying to be a Chakravartin, a king whose wheels roll everywhere. When you die, you go on as your heir."],
		["In service", "Every season the king wants something. Doing it brings credit, and credit brings rank. As diwan you put friends in charge of provinces: they're the ones that'll open their gates to you. Watch the whispering."],
		["The throne", "The Throne page shows your right to rule and the seven jewels. It's also where you make edicts, raise wonders and send out the royal horse."],
		["Your people", "Honour a faith, give a community a charter, take up a custom. Each one pleases somebody and offends somebody else."],
		["Time, map", "Space stops and starts it, and 1, 2 and 3 set the speed. Drag the map and zoom with the wheel. Click a province to see it. Right-click one to send your host there."],
		["War", "Click a neighbour's province and declare war. March to a fort to besiege it, or on to their army to fight. Make peace on the War page. In battle, your scouts say what they're doing: pick the answer to it, and how near the arrows you'll stand."],
		["Holding land", "You can't hold it alone, so give most of it away, and keep the people you gave it to happy. Big empires leak money, and every few years something comes for them. There's always a letter first."],
		["Staying alive", "Plots leave at least two clues before they strike. The Secrets page keeps them. On the night, the clue tells you which cup, which door or which saddle."],
		["Iqbal", "Your majesty and luck. Winning adds to it. Laws, charters and edicts spend it."]]:
		var r := Kit.row(14)
		var a := Kit.label(t[0], 16, Kit.GOLD, Kit.head)
		a.custom_minimum_size.x = 120
		r.add_child(a)
		r.add_child(Kit.label(t[1], 15, Kit.CREAM, null, true))
		v.add_child(r)
	v.add_child(big("Back", back))


func settings_screen(back: Callable) -> void:
	var v := sheet(460, "Settings")
	for k in [["music", "Music"], ["sound", "Sounds"]]:
		var r := Kit.row(14)
		var l := Kit.label(k[1], 16)
		l.custom_minimum_size.x = 110
		r.add_child(l)
		var s := HSlider.new()
		s.max_value = 1
		s.step = .05
		s.value = cfg[k[0]]
		s.size_flags_horizontal = SIZE_EXPAND_FILL
		s.size_flags_vertical = SIZE_SHRINK_CENTER
		s.value_changed.connect(func(x):
			cfg[k[0]] = x
			_volume()
			_save_cfg())
		r.add_child(s)
		v.add_child(r)
	v.add_child(Kit.button("Full screen: %s" % ("on" if cfg.full else "off"), func():
		cfg.full = not cfg.full
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if cfg.full else DisplayServer.WINDOW_MODE_WINDOWED)
		_save_cfg()
		settings_screen(back)))
	v.add_child(Kit.button("First-steps guide: %s" % ("on" if cfg.steps else "off"), func():
		cfg.steps = not cfg.steps
		steps_off = not cfg.steps
		_save_cfg()
		settings_screen(back)))
	v.add_child(big("Back", back))


func pause_menu() -> void:
	if g == null or not map.visible: return
	speed = 0
	var v := sheet(360, "Stopped")
	v.add_child(big("Go on", close_menu))
	v.add_child(big("Save", func():
		save_game()
		close_menu()))
	v.add_child(big("How to play", func(): help_screen(pause_menu)))
	v.add_child(big("Settings", func(): settings_screen(pause_menu)))
	v.add_child(big("Save, and go to the title", func():
		save_game(true)
		title_screen()))


func close_menu() -> void:
	clear(modal)
	modal.mouse_filter = MOUSE_FILTER_IGNORE
	refresh()


# ------------------------------------------------------------ the clock

func _process(dt: float) -> void:
	if g == null or not map.visible or speed == 0 or modal.get_child_count(): return
	clock += dt
	if clock < SPEEDS[speed]: return
	clock = 0
	var t: int = g.S.t
	g.tick()
	if g.S.t != t and g.month() in [3, 9]:
		sound("cash")
		save_game(true)
	refresh()


func _unhandled_input(e: InputEvent) -> void:
	if not (e is InputEventKey and e.pressed and not e.echo) or g == null or not map.visible: return
	match e.keycode:
		KEY_SPACE: set_speed(0 if speed else last_speed)
		KEY_1, KEY_2, KEY_3: set_speed(e.keycode - KEY_0)
		KEY_F5: save_game()
		KEY_F1: help_screen(close_menu)
		KEY_ESCAPE:
			if modal.get_child_count():
				if not g.busy(): close_menu()
			elif drawer.visible or info.visible:
				page = ""
				who = ""
				picking = {}
				_pick("")
			else: pause_menu()


func set_speed(s: int) -> void:
	if s and g.busy(): return
	speed = s
	if s: last_speed = s
	clock = 0
	_top()


# ------------------------------------------------------------ the frame round the map

func _build_hud() -> void:
	var bar := StyleBoxFlat.new()
	bar.bg_color = Color("1d1218f2")
	bar.border_color = Kit.GOLD.darkened(.35)
	bar.border_width_bottom = 2
	bar.content_margin_left = 12
	bar.content_margin_right = 10
	bar.content_margin_top = 5
	bar.content_margin_bottom = 5
	top = Kit.panel(bar)
	top.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	add_child(top)
	side = Kit.col(4)
	side.position = Vector2(8, 60)
	add_child(side)
	drawer = Kit.panel(Kit.box("panel", 24, Vector4(30, 26, 26, 26), true))
	add_child(drawer)
	info = Kit.panel(Kit.box("panel", 24, Vector4(28, 26, 28, 26), true))
	add_child(info)
	foot = Kit.panel(Kit.box("chip", 9, Vector4(12, 7, 12, 8)))
	foot.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(foot)
	guide = Kit.panel(Kit.box("chip", 9, Vector4(14, 10, 14, 12)))
	add_child(guide)


func refresh() -> void:
	if g == null or not map.visible: return
	map.sel = sel
	map.refresh()
	_top()
	_side()
	_drawer()
	_info()
	_foot()
	_guide()
	_modal()


func stat(ic: String, t: String, tip: String, c := Kit.CREAM) -> Control:
	var r := Kit.row(5)
	r.tooltip_text = tip
	r.mouse_filter = MOUSE_FILTER_STOP
	r.add_child(Kit.icon(ic, 19))
	r.add_child(Kit.label(t, 16, c, Kit.semi))
	return r


func _top() -> void:
	clear(top)
	var S := g.S
	var b := g.budget()
	var h := Kit.row(20)
	top.add_child(h)
	h.add_child(Kit.title("%s %s" % [g.title(), g.me().name], 20))
	if g.career.on():
		var c: Dictionary = S.career
		h.add_child(stat("gold", "%.1f lakh" % S.gold, "Your own purse"))
		h.add_child(stat("iqbal", "%d Iqbal" % S.iqbal, "Majesty, and luck. You've not got much of either yet"))
		h.add_child(stat("health", "%d" % g.me().health, "Your health", Kit.feel(g.me().health)))
		h.add_child(Kit.label("Age %d  ·  trust %d  ·  whispers %d" % [g.age(g.me()), c.trust, c.sus], 15, Kit.ROSE if c.sus > 50 else Kit.DIM))
	else: _top_stats(h, b)
	h.add_child(Kit.gap())
	h.add_child(Kit.label(g.date(), 19, Kit.GOLD, Kit.head))
	_top_clock(h)


func _top_stats(h: HBoxContainer, b: Dictionary) -> void:
	var S := g.S
	h.add_child(stat("gold", "%d lakh  %+.1f" % [S.gold, b.month], "Money, and what each month adds or takes.\nLand revenue comes in April and October.\nAbout %+d lakh over a whole year.%s" % [b.year, "\nYou owe %d lakh." % S.debt if S.debt > 0 else ""], Kit.ROSE if S.gold < 3 else Kit.CREAM))
	h.add_child(stat("men", "%s men" % g.war.men(), "Your own horse and foot%s.\nThe army's spirit: %d of 100." % [", with the nobles' men" if S.host.up else ". The nobles' men join when you call the host", S.host.morale]))
	h.add_child(stat("iqbal", "%d Iqbal" % S.iqbal, "Majesty, and luck. Victories add to it. Laws spend it.\nPeople think better of you when it's high.", Kit.feel(S.iqbal + 10)))
	h.add_child(stat("health", "%d" % g.me().health, "Your health. Your physician puts the odds of your dying in bed this year at %d%%." % roundi(g.yearly_death()), Kit.feel(g.me().health)))
	h.add_child(Kit.label("%s  ·  %s%d %s" % [g.stage(), "%d of 7 jewels  ·  " % S.jewels.size() if S.has("jewels") and not S.flags.has("samrat") else "", g.mine().size(), "province" if g.mine().size() == 1 else "provinces"], 15, Kit.DIM))


func _top_clock(h: HBoxContainer) -> void:
	var sp := Kit.row(3)
	h.add_child(sp)
	for i in 4:
		var bt := Kit.button("" if i == 0 else str(i), func(): set_speed(i if i else (0 if speed else last_speed)), "Stop (Space)" if i == 0 else "Speed %d" % i)
		bt.custom_minimum_size = Vector2(34, 30)
		if i == 0:
			var ic := Kit.icon("pause" if speed else "play", 14, Kit.CREAM)
			ic.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
			bt.add_child(ic)
		elif speed == i:
			for st in ["normal", "hover"]: bt.add_theme_stylebox_override(st, Kit.box("tab", 9, Vector4(11, 5, 11, 6)))
		sp.add_child(bt)
	var m := Kit.button("", pause_menu, "Menu (Esc)")
	m.custom_minimum_size = Vector2(34, 30)
	var mi := Kit.icon("menu", 16, Kit.CREAM)
	mi.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	m.add_child(mi)
	h.add_child(m)


func alert(p: String) -> int:
	if g.career.on(): return 0
	match p:
		"secrets": return g.S.plots.filter(func(x): return x.clues > 0).size()
		"realm": return maxi(0, g.mine().filter(func(x): return g.S.P[x].holder == "").size() - g.crown_limit())
		"learn": return 1 if g.S.focus == "" else 0
		"war": return g.S.wars.size()
	return 0


func _side() -> void:
	clear(side)
	for p in CAREER_PAGES if g.career.on() else PAGES:
		var b := Kit.button("", func():
			sound("tap")
			page = "" if page == p[0] and who == "" else p[0]
			who = ""
			picking = {}
			refresh(), p[1])
		b.custom_minimum_size = Vector2(62, 54)
		if page == p[0]:
			for st in ["normal", "hover"]: b.add_theme_stylebox_override(st, Kit.box("tab", 9))
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 0)
		v.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.mouse_filter = MOUSE_FILTER_IGNORE
		v.add_child(Kit.icon(p[0], 24))
		var l := Kit.label(p[1], 11, Kit.CREAM)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
		b.add_child(v)
		var n := alert(p[0])
		if n:
			var dot := Kit.label(str(n), 12, Color.WHITE, Kit.semi)
			var st := StyleBoxFlat.new()
			st.bg_color = Kit.RED
			st.set_corner_radius_all(8)
			st.content_margin_left = 5
			st.content_margin_right = 5
			dot.add_theme_stylebox_override("normal", st)
			dot.position = Vector2(43, 3)
			b.add_child(dot)
		side.add_child(b)


func _foot() -> void:
	clear(foot)
	var v := Kit.col(2)
	foot.add_child(v)
	for i in mini(3, g.S.log.size()):
		var l: Dictionary = g.S.log[i]
		v.add_child(Kit.label("%s  %s" % [l.d, l.s], 13, Color({"good": Kit.GREEN, "bad": Kit.ROSE}.get(l.k, Kit.CREAM), 1.0 - i * .25)))
	foot.reset_size()
	foot.position = Vector2(80 if page == "" and who == "" else 570, size.y - foot.get_combined_minimum_size().y - 10)


func _guide() -> void:
	guide.visible = not steps_off and page == "" and who == "" and g.S.reigns.is_empty() and g.S.t < 100
	if not guide.visible: return
	clear(guide)
	var S := g.S
	var v := Kit.col(5)
	v.custom_minimum_size.x = 300
	guide.add_child(v)
	var r := Kit.row()
	v.add_child(r)
	r.add_child(Kit.title("First steps", 18))
	r.add_child(Kit.gap())
	r.add_child(Kit.button("Hide", func():
		steps_off = true
		refresh()))
	var own := g.mine().size()
	if g.career.on():
		var c: Dictionary = S.career
		for s in [["Press Space, and let a season go by", S.t > 3], ["Do what the king wants, and earn credit", c.merit > 0], ["Open Court on the left, and meet people", c.get("seen_court", false)], ["Become %s" % g.career.rank_name(2), c.rank >= 2], ["Become %s: then the kingdom's in your hands" % g.career.rank_name(4), c.rank == 4], ["Win over provinces before the king dies", g.career.sure().size() > 1]]:
			var on: bool = s[1]
			v.add_child(Kit.label(("✓  " if on else "○  ") + s[0], 14, Kit.DIM if on else Kit.CREAM, null, true))
		guide.position = Vector2(82, 60)
		return _fit(3)
	for s in [["Click a neighbour with one province, and look at the odds", own > 1 or S.wars.size() or sel != "" and S.P[sel].owner != "me"], ["Declare war. Your host will gather", S.wars.size() > 0 or own > 1], ["Right-click their fort to march there", S.host.at != S.cap or own > 1],
		["Press Space, and let the months go by", S.t > 1], ["Win, and decide what to do with their lord", own > 1], ["From three provinces, give land to your nobles", g.mine().any(func(p): return S.P[p].holder != "")]]:
		var on: bool = s[1]
		v.add_child(Kit.label(("✓  " if on else "○  ") + s[0], 14, Kit.DIM if on else Kit.CREAM, null, true))
	guide.position = Vector2(82, 60)
	_fit(3)


func _pick(p: String) -> void:
	sel = "" if p == sel else p
	if sel != "": sound("tap")
	refresh()


func _order(p: String) -> void:
	if g.career.on(): return say("You haven't got an army. You've got a horse.", true)
	if not g.S.host.up:
		if g.S.P[p].owner == "me" or g.S.wars.has(g.S.P[p].owner): g.war.raise()
		else: return say("The host isn't raised. Declare war, or call it on the War page.", true)
	var e := g.war.march(p)
	if e == "": say("The host marches for %s: %d %s." % [Data.provinces[p].name, g.S.host.path.size(), "month" if g.S.host.path.size() == 1 else "months"])
	tryit(e, "swipe")


# ------------------------------------------------------------ the province on the right

func _info() -> void:
	info.visible = sel != ""
	if sel == "": return
	clear(info)
	var x: Dictionary = g.S.P[sel]
	var d: Dictionary = Data.provinces[sel]
	var v := Kit.col(7)
	v.custom_minimum_size.x = 286
	info.add_child(v)
	var r := Kit.row()
	v.add_child(r)
	r.add_child(Kit.title(d.name, 27))
	r.add_child(Kit.gap())
	r.add_child(Kit.button("×", func(): _pick("")))
	v.add_child(Kit.label("%s  ·  %s  ·  fort %d" % [d.terrain.capitalize(), {"M": "Muslim", "H": "Hindu", "B": "Buddhist", "X": "Christian"}[x.faith], x.fort], 14, Kit.DIM))
	v.add_child(meter("Farmland", x.farm * 10, Kit.GREEN, str(int(x.farm))))
	v.add_child(meter("Trade", x.trade * 10, Kit.GOLD, str(int(x.trade))))
	if x.owner == "me" or not g.career.on():
		var pa: Dictionary = Data.paths[g.emp.path_of(sel)]
		var how: String = g.S.paths.get(pa.id, "leave")
		var fl := Kit.label("%s%s" % [pa.name, {"leave": "", "honour": "  ·  honoured", "press": "  ·  pressed"}[how]], 14, {"leave": Kit.DIM, "honour": Kit.GREEN, "press": Kit.ROSE}[how], null, true)
		fl.tooltip_text = pa.who
		fl.mouse_filter = MOUSE_FILTER_STOP
		v.add_child(fl)
	if x.owner == "me": _info_mine(v, x)
	else: _info_theirs(v, x)
	_fit(3)


## Wrapped text only knows its height once it has a width, so shrink the panels a few times before the frame is drawn.
func _fit(n: int) -> void:
	info.reset_size()
	info.position = Vector2(size.x - info.size.x - 8, 56)
	guide.reset_size()
	if n: _fit.call_deferred(n - 1)


func meter(n: String, val: float, c: Color, t := "") -> Control:
	var r := Kit.row(8)
	var l := Kit.label(n, 14)
	l.custom_minimum_size.x = 82
	r.add_child(l)
	r.add_child(Kit.bar(val, 140, c))
	r.add_child(Kit.label(t if t != "" else str(roundi(val)), 14, c, Kit.semi))
	return r


func _info_mine(v: Container, x: Dictionary) -> void:
	v.add_child(meter("Prosperity", x.prosp, Kit.feel(x.prosp)))
	v.add_child(meter("Control", x.control, Kit.feel(x.control)))
	v.add_child(meter("Unrest", x.unrest, Kit.feel(100 - x.unrest * 1.3)))
	var i := g.income(sel)
	v.add_child(Kit.label("Brings you %.1f lakh a year" % (i.land + i.trade), 14, Kit.GOLD, Kit.semi))
	if x.occ != "": v.add_child(Kit.label("Held by %s" % g.realm_name(x.occ), 14, Kit.ROSE))
	v.add_child(Kit.rule())
	if x.holder != "":
		v.add_child(face_row(x.holder, "holds it for you"))
		v.add_child(Kit.button("Take it back" , func():
			g.grant(sel, "")
			refresh(), "They won't forget it"))
	else:
		v.add_child(Kit.label("Yours directly" + (". You have more than your clerks can handle" if alert("realm") else ""), 14, Kit.ROSE if alert("realm") else Kit.DIM, null, true))
		if sel != g.S.cap:
			v.add_child(Kit.button("Give it to someone", func():
				picking = {"prov": sel}
				page = "court"
				who = ""
				refresh()))
	v.add_child(Kit.rule())
	if x.building.size(): v.add_child(Kit.label("Building: %s (%d months)" % [Data.buildings[x.building.id].name, x.building.left], 14))
	var f := HFlowContainer.new()
	f.add_theme_constant_override("h_separation", 5)
	f.add_theme_constant_override("v_separation", 5)
	v.add_child(f)
	for b in x.works: f.add_child(Kit.chip(Data.buildings[b].name, Kit.GREEN, Data.buildings[b].text))
	if x.building.is_empty() and x.works.size() < 4:
		for b in Data.buildings:
			if b in x.works: continue
			var bd: Dictionary = Data.buildings[b]
			var bt := Kit.button("%s  %d" % [bd.name, g.build_cost(b)], func(): tryit(g.build(sel, b), "deal"), "%s\n%d lakh, %d months" % [bd.text, g.build_cost(b), bd.months], g.S.gold >= g.build_cost(b))
			bt.add_theme_font_size_override("font_size", 13)
			f.add_child(bt)


func _info_theirs(v: Container, x: Dictionary) -> void:
	var r: String = x.owner
	var R: Dictionary = g.S.R[r]
	v.add_child(Kit.rule())
	var h := Kit.row(12)
	v.add_child(h)
	h.add_child(Kit.portrait("men/%s.jpg" % R.pic, 92))
	var c := Kit.col(3)
	h.add_child(c)
	c.add_child(Kit.label(R.ruler, 16, Kit.CREAM, Kit.semi, true))
	c.add_child(Kit.label("%s, %d %s" % [R.name.capitalize() if R.name[0] != "t" else R.name, g.owned(r).size(), "province" if g.owned(r).size() == 1 else "provinces"], 14, Kit.DIM, null, true))
	c.add_child(Kit.label("War %d  Cunning %d" % [R.mar, R.int], 13, Kit.DIM))
	if g.career.on():
		if r == g.career.patron():
			v.add_child(Kit.label("You serve him.", 14, Kit.GOLD))
			v.add_child(meter("Yours", g.career.support(sel), Kit.feel(g.career.support(sel) + 15)))
			v.add_child(Kit.label("At 50 its governor would open the gate to you, whatever the king says." if g.S.career.rank == 4 else "When you're diwan, you'll choose who governs here.", 14, Kit.DIM, null, true))
		return
	var mine: float = g.war.host_power() + (0.0 if g.S.host.up else g.war.levy_total())
	var theirs: float = g.war.foe_power(r)
	var k := mine / maxf(1, theirs)
	v.add_child(Kit.label("Their field army is about %s strong. Yours would be %s." % [War.comma(theirs), War.comma(mine)], 14, Kit.CREAM, null, true))
	v.add_child(Kit.label("They'd crush you" if k < .6 else ("They're stronger" if k < .9 else ("An even fight" if k < 1.2 else ("You're stronger" if k < 1.9 else "You'd walk over them"))), 16, Kit.feel(k * 45), Kit.head))
	if r == g.S.over: v.add_child(Kit.label("Your overlord. %s thinks %s of you." % [R.ruler.split(" ")[0], "well" if g.S.over_op > 60 else ("little" if g.S.over_op < 35 else "nothing much")], 14, Kit.GOLD, null, true))
	if r in g.S.vassals: v.add_child(Kit.label("Your vassal. They pay you every month.", 14, Kit.GREEN, null, true))
	if g.S.wars.has(r): _terms(v, r)
	else:
		var no := g.war.can_attack(r)
		if no == "":
			var tip := "You have a claim, so it costs no Iqbal" if g.war.has_claim(r) else "With no claim, it costs 5 Iqbal and some of your good name"
			if r == g.S.over: tip = "You'd be breaking your oath, in front of everyone"
			v.add_child(Kit.button("Throw off your overlord" if r == g.S.over else "Declare war", func():
				tryit(g.war.declare(r), "fanfare")
				set_speed(0), tip))
			if not sel in g.S.claims and r != g.S.over: v.add_child(Kit.button("Forge a claim (5 lakh, %d%%)" % g.scheme_chance("claim", sel), func(): tryit(g.scheme("claim", sel)), "Takes five months"))
		else: v.add_child(Kit.label(no, 14, Kit.DIM, null, true))


func _terms(v: Container, r: String) -> void:
	var w: Dictionary = g.S.wars[r]
	v.add_child(meter("War", 50 + w.score / 2.0, Kit.feel(50 + w.score / 2.0), "%+d" % w.score))
	v.add_child(Kit.button("March here", func(): _order(sel), "Or right-click the province"))
	for t in g.war.terms(r):
		v.add_child(Kit.button(t.t, func():
			tryit(g.war.make_peace(r, t.id), "deal")
			set_speed(0), "They'd agree" if t.ok else "They'd agree at %+d" % t.need, t.ok))


# ------------------------------------------------------------ the drawer on the left

func _drawer() -> void:
	drawer.visible = page != "" or who != ""
	if not drawer.visible: return
	var keep := 0
	for c in drawer.get_children():
		if c is ScrollContainer and drawer.get_meta("at", "") == page + who + str(picking): keep = c.scroll_vertical
	drawer.set_meta("at", page + who + str(picking))
	clear(drawer)
	var s := ScrollContainer.new()
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	drawer.add_child(s)
	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_right", 10)
	pad.size_flags_horizontal = SIZE_EXPAND_FILL
	s.add_child(pad)
	var v := Kit.col(8)
	pad.add_child(v)
	drawer.position = Vector2(76, 54)
	drawer.size = Vector2(486, size.y - 62)
	if who != "" and g.S.C.has(who): page_person(v)
	else: call("page_" + page, v)
	if keep: s.set_deferred("scroll_vertical", keep)


func face_row(id: String, sub := "", act: Callable = Callable()) -> Control:
	var c := g.ch(id)
	var b := Button.new()
	b.focus_mode = FOCUS_NONE
	b.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	b.custom_minimum_size = Vector2(0, 74)
	b.size_flags_horizontal = SIZE_EXPAND_FILL
	for st in ["normal", "hover", "pressed"]: b.add_theme_stylebox_override(st, Kit.box("chip" if st == "normal" else "btn", 9))
	b.pressed.connect(act if act.is_valid() else func():
		who = id
		if page == "": page = "court"
		sound("tap")
		refresh())
	var r := Kit.row(10)
	r.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 6)
	r.mouse_filter = MOUSE_FILTER_IGNORE
	b.add_child(r)
	var f := Kit.portrait(Kit.face_path(c), 51, c.sex == "f")
	f.mouse_filter = MOUSE_FILTER_IGNORE
	r.add_child(f)
	var v := Kit.col(1)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.mouse_filter = MOUSE_FILTER_IGNORE
	r.add_child(v)
	v.add_child(Kit.label(c.name, 15, Kit.CREAM, Kit.semi))
	v.add_child(Kit.label(sub if sub != "" else role(id), 13, Kit.DIM))
	if id != g.S.me:
		var o := g.opinion(id)
		var l := Kit.label(str(o), 20, Kit.feel(o), Kit.head)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		r.add_child(l)
		r.add_child(Kit.gap(2, 0))
	return b


func role(id: String) -> String:
	var c := g.ch(id)
	var o := []
	if c.get("wife", false): o.append("wife")
	elif c.get("lover", false): o.append("lover")
	if c.get("kin", "") != "": o.append({"brother": "brother", "child": "son" if c.sex == "m" else "daughter"}.get(c.kin, "family"))
	if id == g.S.heir: o.append("heir")
	for k in g.S.office:
		if g.S.office[k] == id: o.append({"general": "general", "diwan": "diwan", "spymaster": "spymaster", "envoy": "envoy", "scholar": "chief scholar"}[k])
	if g.S.host.leader == id: o.append("leads the host")
	for p in g.holder_of(id): o.append(Data.provinces[p].name)
	if o.is_empty() and Data.people.get(id, {}).get("from", "") != "": o.append(Data.people[id].from)
	if o.is_empty(): o.append(Data.GROUP_NAME[c.group].trim_suffix("s"))
	return "%d  ·  %s" % [g.age(c), ", ".join(o)]


func page_you(v: Container) -> void:
	var c := g.me()
	var h := Kit.row(14)
	v.add_child(h)
	h.add_child(Kit.portrait(Kit.face_path(c), 142, c.sex == "f"))
	var t := Kit.col(4)
	h.add_child(t)
	t.add_child(Kit.title(c.name, 24))
	t.add_child(Kit.label("%s %s %s, %d years old" % [g.title(), "to" if g.career.on() else "of", g.career.king() if g.career.on() else Data.provinces[g.S.cap].name, g.age(c)], 14, Kit.DIM, null, true))
	for k in Sim.SKILLS: t.add_child(meter(Sim.SKILL_NAME[k], c[k] * 5, Kit.GOLD, str(c[k])))
	if c.get("wounded", 0) > g.S.t: v.add_child(Kit.label("You're wounded. Arrows are likelier to finish you.", 14, Kit.ROSE))
	v.add_child(Kit.label("Mercy %+d   Your word %+d   Battles won %d" % [g.S.mercy, g.S.honour, g.S.wins], 14))
	v.add_child(Kit.rule())
	v.add_child(Kit.title("If you die tonight", 19))
	if g.S.heir != "": v.add_child(face_row(g.S.heir))
	else: v.add_child(Kit.label("There's nobody. The story ends with you.", 15, Kit.ROSE))
	if g.S.law.heir == "named":
		for x in g.heirs():
			if x != g.S.heir: v.add_child(Kit.button("Name %s heir" % g.ch(x).name, func(): tryit(g.set_heir(x))))
	v.add_child(Kit.rule())
	v.add_child(Kit.title("Your house", 19))
	var fam := g.court().filter(func(x): return g.ch(x).get("kin", "") != "" or g.ch(x).get("wife", false) or g.ch(x).get("lover", false))
	for x in fam: v.add_child(face_row(x))
	for k in g.S.C.values():
		if k.alive and k.get("kin", "") == "child" and g.age(k) < 18: v.add_child(Kit.label("%s, %d, child of %s" % [k.name, g.age(k), g.ch(k.mother).name], 14, Kit.DIM))


func page_realm(v: Container) -> void:
	var b := g.budget()
	v.add_child(Kit.title("The realm"))
	var gr := GridContainer.new()
	gr.columns = 2
	gr.add_theme_constant_override("h_separation", 26)
	gr.add_theme_constant_override("v_separation", 3)
	v.add_child(gr)
	for l in [["Land revenue (April and October)", b.land, "a year"], ["Tolls and trade", b.trade, "a month"], ["Vassals", b.vassals, "a month"], ["The army", -b.army, "a month"], ["Court and clerks", -b.house, "a month"], ["Garrisons", -b.guard, "a month"], ["What a full treasury loses", -b.leak, "a month"], ["Your overlord's share", -b.tribute, "a year"], ["Interest", -b.interest, "a month"]]:
		if absf(l[1]) < .01: continue
		gr.add_child(Kit.label(l[0], 14))
		gr.add_child(Kit.label("%+.1f %s" % [l[1], l[2]], 14, Kit.GREEN if l[1] > 0 else Kit.ROSE, Kit.semi))
	if g.graft() > .02: v.add_child(Kit.label("%d%% of your revenue sticks to somebody's fingers on the way. It grows with the realm. Crown clerks and a Persian Chancery make it less." % roundi(g.graft() * 100), 14, Kit.DIM, null, true))
	var r := Kit.row()
	v.add_child(r)
	r.add_child(Kit.button("Borrow 10", func(): tryit(g.borrow(), "cash"), "The bankers would lend up to %d lakh. 1.2%% a month" % g.credit()))
	if g.S.debt > 0: r.add_child(Kit.button("Pay back (you owe %d)" % g.S.debt, func(): tryit(g.repay(), "cash")))
	if g.S.dread > 20: v.add_child(Kit.label("Your neighbours are frightened of how fast you're growing (%d). Past 34, they start writing to each other." % g.S.dread, 14, Kit.ROSE, null, true))
	v.add_child(Kit.rule())
	v.add_child(Kit.title("Nine factions", 19))
	for x in Data.GROUPS:
		var m: float = g.S.mood[x]
		var c := meter(Data.GROUP_NAME[x], m, Kit.feel(m))
		(c.get_child(0) as Label).custom_minimum_size.x = 92
		var why := []
		for cat in g.S.law:
			var l: Dictionary = Data.laws[cat][g.S.law[cat]]
			if l.fx.has("m." + x): why.append("%s: %+d" % [l.name, l.fx["m." + x]])
		for t in g.S.tech:
			if Data.techs[t].fx.has("m." + x): why.append("%s: %+d" % [Data.techs[t].name, Data.techs[t].fx["m." + x]])
		c.tooltip_text = "\n".join(why) if why.size() else "Nothing you've done has moved them much"
		c.add_child(Kit.label("power %d" % g.faction_power(x), 13, Kit.DIM))
		v.add_child(c)
	v.add_child(Kit.rule())
	v.add_child(Kit.title("Your provinces", 19))
	v.add_child(Kit.label("You can hold %d yourself. You hold %d." % [g.crown_limit(), g.mine().filter(func(p): return g.S.P[p].holder == "").size()], 14, Kit.ROSE if alert("realm") else Kit.DIM))
	v.add_child(choices([["realms", "Realms"], ["order", "Order"], ["wealth", "Wealth"], ["faith", "Faith"]], map.mode, func(m):
		map.mode = m
		refresh()))
	for p in g.mine():
		var x: Dictionary = g.S.P[p]
		var bt := Kit.button("%s   control %d   unrest %d%s" % [Data.provinces[p].name, x.control, x.unrest, "   " + g.ch(x.holder).name if x.holder != "" else ""], func():
			sel = p
			map.centre(p)
			refresh())
		bt.alignment = HORIZONTAL_ALIGNMENT_LEFT
		bt.add_theme_font_size_override("font_size", 13)
		if x.unrest > 50: bt.add_theme_color_override("font_color", Kit.ROSE)
		v.add_child(bt)


func page_court(v: Container) -> void:
	if picking.size():
		v.add_child(Kit.title("Who gets %s?" % (Data.provinces[picking.prov].name if picking.has("prov") else "the office of " + picking.office), 22))
		v.add_child(Kit.label("They'll be grateful, and they'll be stronger. Whoever wanted it and didn't get it will remember." if picking.has("prov") else "The number that matters is %s." % Sim.SKILL_NAME[OFFICE_SKILL[picking.office]], 14, Kit.DIM, null, true))
		var a: Array = g.court().filter(func(c): return g.can_serve(g.ch(c), picking.has("prov")))
		if picking.has("office"): a.sort_custom(func(x, y): return g.ch(x)[OFFICE_SKILL[picking.office]] > g.ch(y)[OFFICE_SKILL[picking.office]])
		else: a.sort_custom(func(x, y): return int(g.ch(x).want == "land") * 50 + g.opinion(x) > int(g.ch(y).want == "land") * 50 + g.opinion(y))
		for id in a:
			var c := g.ch(id)
			v.add_child(face_row(id, "%s %d  ·  %s" % [Sim.SKILL_NAME[OFFICE_SKILL[picking.office]], c[OFFICE_SKILL[picking.office]], role(id)] if picking.has("office") else "Rule %d  ·  wants %s  ·  %s" % [c.ste, c.want, role(id)], func():
				var e: String = g.grant(picking.prov, id) if picking.has("prov") else g.appoint(picking.office, id)
				if e == "": picking = {}
				tryit(e, "deal")))
		if g.mod("women") < 2: v.add_child(Kit.label("The law keeps women out. The Laws page can change that.", 13, Kit.DIM, null, true))
		return
	if g.career.on(): g.S.career.seen_court = true
	else: v.add_child(Kit.title("Offices"))
	for o in {} if g.career.on() else g.S.office:
		var id: String = g.S.office[o]
		var r := Kit.row()
		v.add_child(r)
		var n := {"general": "General", "diwan": "Diwan", "spymaster": "Spymaster", "envoy": "Envoy", "scholar": "Scholar"}
		if id != "": r.add_child(face_row(id, "%s  ·  %s %d" % [n[o], Sim.SKILL_NAME[OFFICE_SKILL[o]], g.ch(id)[OFFICE_SKILL[o]]]))
		else:
			var l := Kit.label("%s: nobody" % n[o], 15, Kit.ROSE)
			l.size_flags_horizontal = SIZE_EXPAND_FILL
			r.add_child(l)
		r.add_child(Kit.button("Change", func():
			picking = {"office": o}
			refresh()))
	if not g.career.on(): v.add_child(Kit.rule())
	v.add_child(Kit.title("The court" if not g.career.on() else "The people round %s" % g.career.king()))
	v.add_child(Kit.label("The number is what they think of you, out of 100. Lowest first.", 13, Kit.DIM))
	var a := g.court()
	a.sort_custom(func(x, y): return g.opinion(x) < g.opinion(y))
	var women: Array = a.filter(func(id): return g.can_court(id))
	women.sort_custom(func(x, y): return g.ch(x).love > g.ch(y).love)
	for id in a:
		if not id in women: v.add_child(face_row(id))
	if women.is_empty(): return
	v.add_child(Kit.rule())
	v.add_child(Kit.title("Hearts" if g.me().sex == "f" else "The women of the court", 20))
	v.add_child(Kit.label("Those of about your own age. Each of them wants something, and goes after it with you or without you.", 13, Kit.DIM, null, true))
	for id in women:
		var c := g.ch(id)
		v.add_child(face_row(id, "%s  ·  love %d  ·  wants %s" % ["Your wife" if c.get("wife", false) and c.sex == "f" else ("Your lover" if c.get("lover", false) else role(id)), c.love, c.want]))

const OFFICE_SKILL := {"general": "mar", "diwan": "ste", "spymaster": "int", "envoy": "dip", "scholar": "lrn"}


func page_person(v: Container) -> void:
	var c := g.ch(who)
	var f: bool = c.sex == "f"
	v.add_child(Kit.button("‹ Back", func():
		who = ""
		refresh()))
	var h := Kit.row(14)
	v.add_child(h)
	h.add_child(Kit.portrait(Kit.face_path(c), 148, f))
	var t := Kit.col(4)
	h.add_child(t)
	t.add_child(Kit.title(c.name, 23))
	t.add_child(Kit.label(role(who), 14, Kit.DIM, null, true))
	for k in Sim.SKILLS: t.add_child(meter(Sim.SKILL_NAME[k], c[k] * 5, Kit.GOLD, str(c[k])))
	v.add_child(Kit.label(c.bio, 15, Kit.CREAM, null, true))
	var fl := HFlowContainer.new()
	fl.add_theme_constant_override("h_separation", 5)
	fl.add_theme_constant_override("v_separation", 5)
	v.add_child(fl)
	for x in c.traits: fl.add_child(Kit.chip(x.capitalize()))
	v.add_child(Kit.label("Wants %s.%s" % [{"land": "land", "command": "an army to lead", "gold": "gold", "office": "an office", "learning": "books, and somebody to pay for them", "faith": "a godly king", "fame": "to be remembered", "peace": "to be left in peace"}.get(c.want, c.want), " Afraid of %s." % c.fear if c.fear != "" else ""], 15, Kit.GOLD, null, true))
	if c.seclevel and c.secret != "none": v.add_child(Kit.label("You know the secret.", 14, Kit.ROSE))
	if not c.alive or c.at != "court":
		v.add_child(Kit.label("Dead: %s." % c.get("how", "") if not c.alive else ("In prison." if c.at == "jail" else "Gone."), 15, Kit.ROSE))
		return
	if who == g.S.me: return
	v.add_child(Kit.rule())
	var o := g.opinion(who)
	v.add_child(meter("Opinion", o, Kit.feel(o)))
	if g.can_court(who): v.add_child(meter("Love", clampf(c.love, 0, 100), Kit.ROSE, str(roundi(c.love))))
	var gr := GridContainer.new()
	gr.columns = 2
	gr.add_theme_constant_override("h_separation", 18)
	gr.add_theme_constant_override("v_separation", 1)
	v.add_child(gr)
	for x in g.reasons(who):
		gr.add_child(Kit.label("%+d" % x[1], 14, Kit.GREEN if x[1] > 0 else Kit.ROSE, Kit.semi))
		gr.add_child(Kit.label(x[0], 14))
	v.add_child(meter("Power", g.power(who) * 2, Kit.ROSE if g.power(who) > 22 else Kit.DIM, str(int(g.power(who)))))
	v.add_child(Kit.rule())
	var a := HFlowContainer.new()
	a.add_theme_constant_override("h_separation", 6)
	a.add_theme_constant_override("v_separation", 6)
	v.add_child(a)
	a.add_child(Kit.button("Robe of honour (4)", func(): tryit(g.gift(who), "cash"), "4 lakh. More if they like gold"))
	a.add_child(Kit.button("Win over (2, %d%%)" % g.scheme_chance("sway", who), func(): tryit(g.scheme("sway", who)), "Three months of dinners"))
	a.add_child(Kit.button("Find the secret (2, %d%%)" % g.scheme_chance("secret", who), func(): tryit(g.scheme("secret", who)), "Four months. Everybody has something, nearly"))
	if g.can_court(who):
		if not c.get("wife", false):
			a.add_child(Kit.button("Court her (1, %d%%)" % g.scheme_chance("court", who), func(): tryit(g.scheme("court", who), "love"), "Two months. She may not be interested"))
			a.add_child(Kit.button("Ask her to marry you", func(): ask("marry"), "6 lakh. She'd want to love you a bit first (she's at %d, and 35 would do)" % c.love))
			if not c.get("lover", false): a.add_child(Kit.button("Become lovers", func(): ask("love"), "No treaty, no uncles (she's at %d, and 45 would do)" % c.love))
	if g.career.on(): return
	if g.can_serve(c) and g.S.host.leader != who: a.add_child(Kit.button("Give the host to %s" % ("her" if f else "him"), func():
		g.S.host.leader = who
		tryit("", "deal"), "Your arrows, and your glory, go too"))
	a.add_child(Kit.button("Have %s killed (8, %d%%)" % ["her" if f else "him", g.scheme_chance("murder", who)], func(): tryit(g.scheme("murder", who)), "Seven months. If it fails, everybody will know who sent the man"))
	a.add_child(Kit.button("Arrest", func():
		var m := g.arrest(who)
		who = ""
		say(m)
		refresh(), "You have proof. Nobody can call it tyranny" if g.S.evidence.has(who) else "You have no proof. The whole court will take note"))


func ask(k: String) -> void:
	var e := g.propose(who, k)
	if e == "": sound("love")
	else: say(e)
	refresh()


func page_laws(v: Container) -> void:
	v.add_child(Kit.title("The laws"))
	v.add_child(Kit.label("You have %d Iqbal.%s" % [g.S.iqbal, " The court will hear another change in %d months." % g.S.law_wait if g.S.law_wait else " Each change spends some, and somebody always minds."], 14, Kit.DIM, null, true))
	for cat in Data.law_order:
		v.add_child(Kit.rule())
		v.add_child(Kit.label(Data.LAW_NAME[cat], 18, Kit.GOLD, Kit.head))
		for o in Data.laws[cat]:
			var l: Dictionary = Data.laws[cat][o]
			var on: bool = g.S.law[cat] == o
			var p := Kit.panel(Kit.box("tab" if on else "chip", 9, Vector4(12, 8, 12, 9)))
			v.add_child(p)
			var c := Kit.col(3)
			p.add_child(c)
			var r := Kit.row()
			c.add_child(r)
			r.add_child(Kit.label(l.name, 15, Color.WHITE if on else Kit.CREAM, Kit.semi, true))
			if on: r.add_child(Kit.label("In force", 13, Kit.GOLD))
			else: r.add_child(Kit.button("%d Iqbal" % l.cost, func(): tryit(g.set_law(cat, o), "deal"), "", g.S.iqbal >= l.cost and g.S.law_wait == 0))
			c.add_child(Kit.label(l.text, 14, Kit.CREAM, null, true))
			var e := effects(l.fx)
			if e[0] != "": c.add_child(Kit.label(e[0], 13, Kit.GREEN, null, true))
			if e[1] != "": c.add_child(Kit.label(e[1], 13, Kit.ROSE, null, true))


## Turns an effects table into plain words: what's good, and what isn't.
func effects(fx: Dictionary) -> Array:
	var good := []
	var bad := []
	var pct := {"land": "land revenue", "trade": "trade income", "levy": "nobles' men", "upkeep": "army costs", "footup": "cost of foot soldiers", "siege": "siege time", "build": "building costs"}
	var add := {"control": "control", "unrest": "unrest", "prosp": "prosperity"}
	var frac := {"quality": "army strength", "gun": "gun power", "eleph": "elephants' power", "research": "learning speed", "plot": "plots", "clue": "spies' sharpness", "holder": "of holders' rents stay with them"}
	for k in fx:
		var x: float = fx[k]
		if pct.has(k):
			if x == 1.0: continue
			(good if (x > 1) != (k in ["upkeep", "footup", "siege", "build"]) else bad).append("%+d%% %s" % [roundi((x - 1) * 100), pct[k]])
		elif add.has(k):
			if x != 0: (good if (x > 0) != (k == "unrest") else bad).append("%+d %s" % [x, add[k]])
		elif k == "holder": (good if x <= .45 else bad).append("%d%% %s" % [roundi(x * 100), frac[k]])
		elif frac.has(k):
			if x != 0: (good if (x > 0) != (k == "plot") else bad).append("%+d%% %s" % [roundi(x * 100), frac[k]])
		elif k == "iqbal": (good if x > 0 else bad).append("%s Iqbal every month" % ("a little" if x > 0 else "less"))
		elif k == "upkeep_gold": bad.append("%.1f lakh a month" % x)
		elif k == "women": good.append("women may hold office" + (", land and command" if x >= 2 else ""))
		elif k == "tradegrow": good.append("trade grows by itself")
		elif k == "monsoon": good.append("early warning of bad rains")
		elif k == "speed": good.append("less lost to distance")
		elif k == "health": good.append("you heal faster")
		elif k == "morale": (good if x > 0 else bad).append("%+d army spirit" % x)
		elif k.begins_with("s."): (good if x > 0 else bad).append("%s %+d" % [Data.samaj[k.substr(2)].name, x])
		elif k.begins_with("m."): (good if x > 0 else bad).append("%s %+d" % [Data.GROUP_NAME[k.substr(2)], x])
	return [",  ".join(good), ",  ".join(bad)]


func page_learn(v: Container) -> void:
	v.add_child(Kit.title("Learning"))
	v.add_child(Kit.label("Your scholars do %.1f a month. A better chief scholar, schools and strangers with odd ideas all help." % g.school_rate(), 14, Kit.DIM, null, true))
	for road in ["War", "Land", "Court", "Learning"]:
		v.add_child(Kit.rule())
		v.add_child(Kit.label(road, 18, Kit.GOLD, Kit.head))
		for t in Data.techs:
			var d: Dictionary = Data.techs[t]
			if d.road != road: continue
			var done: bool = t in g.S.tech
			var open := g.tech_open(t)
			var p := Kit.panel(Kit.box("tab" if g.S.focus == t else "chip", 9, Vector4(12, 8, 12, 9)))
			p.modulate.a = 1.0 if done or open else .55
			v.add_child(p)
			var c := Kit.col(3)
			p.add_child(c)
			var r := Kit.row()
			c.add_child(r)
			r.add_child(Kit.label(d.name, 15, Kit.GREEN if done else Kit.CREAM, Kit.semi, true))
			if done: r.add_child(Kit.label("Known", 13, Kit.GREEN))
			elif g.S.focus == t: r.add_child(Kit.bar(g.S.tprog.get(t, 0.0) / d.cost * 100, 90, Kit.GOLD))
			elif open: r.add_child(Kit.button("Study", func():
				g.S.focus = t
				tryit("")))
			else: r.add_child(Kit.label("after " + Data.techs[d.needs].name, 13, Kit.DIM))
			c.add_child(Kit.label(d.gift, 14, Kit.CREAM, null, true))
			c.add_child(Kit.label(d.price, 14, Kit.DIM, null, true))
			var e := effects(d.fx)
			if e[0] != "": c.add_child(Kit.label(e[0], 13, Kit.GREEN, null, true))
			if e[1] != "": c.add_child(Kit.label(e[1], 13, Kit.ROSE, null, true))


func page_war(v: Container) -> void:
	var h: Dictionary = g.S.host
	v.add_child(Kit.title("The host"))
	v.add_child(face_row(h.leader, "leads the host  ·  War %d" % g.ch(h.leader).mar))
	if h.leader != g.S.me: v.add_child(Kit.button("Lead it yourself", func():
		g.S.host.leader = g.S.me
		tryit("", "deal"), "The glory's yours again, and so are the arrows"))
	else: v.add_child(Kit.label("To send somebody else, open them on the Court page.", 13, Kit.DIM))
	v.add_child(meter("Spirit", h.morale, Kit.feel(h.morale)))
	for k in [["horse", "Horse"], ["foot", "Foot"], ["guns", "Guns"], ["eleph", "Elephants"]]:
		var r := Kit.row()
		v.add_child(r)
		var l := Kit.label("%s  %s" % [k[1], War.comma(h[k[0]])], 15)
		l.size_flags_horizontal = SIZE_EXPAND_FILL
		r.add_child(l)
		var c: Array = War.RECRUIT[k[0]]
		r.add_child(Kit.button("+%d  (%.1f)" % c, func(): tryit(g.war.recruit(k[0])), "%.1f lakh" % c[1]))
	v.add_child(Kit.label("Room for %s more horse and foot. %s men would come from your nobles." % [War.comma(g.war.room()), War.comma(h.levy if h.up else g.war.levy_total())], 14, Kit.DIM, null, true))
	if h.up: v.add_child(Kit.button("Send them home", func(): tryit(g.war.stand_down()), "It costs half as much to keep them at home"))
	else: v.add_child(Kit.button("Call the host", func():
		g.war.raise()
		tryit("", "fanfare")))
	v.add_child(Kit.rule())
	v.add_child(Kit.title("Wars", 19))
	if g.S.wars.is_empty(): v.add_child(Kit.label("None, today. Click a neighbour on the map to see if you could take them.", 14, Kit.DIM, null, true))
	for r in g.S.wars:
		v.add_child(Kit.label("%s, against %s" % [g.S.R[r].ruler, g.S.R[r].name], 16, Kit.CREAM, Kit.semi, true))
		_war_terms(v, r)


func _war_terms(v: Container, r: String) -> void:
	var w: Dictionary = g.S.wars[r]
	v.add_child(meter("How it stands", 50 + w.score / 2.0, Kit.feel(50 + w.score / 2.0), "%+d" % w.score))
	for t in g.war.terms(r):
		v.add_child(Kit.button(t.t, func(): tryit(g.war.make_peace(r, t.id), "deal"), "They'd agree" if t.ok else "They'd agree at %+d" % t.need, t.ok))


func page_secrets(v: Container) -> void:
	v.add_child(Kit.title("Secrets"))
	var sp: String = g.S.office.spymaster
	if sp != "": v.add_child(face_row(sp, "your spymaster  ·  Cunning %d" % g.ch(sp).int))
	else: v.add_child(Kit.label("You have no spymaster. You're the last to hear everything.", 15, Kit.ROSE, null, true))
	for k in [["taster", "A taster", "More than halves the danger of poison. 0.12 lakh a month"], ["guard", "A picked bodyguard", "Nearly halves the danger of a knife, and helps against arrows. 0.2 lakh a month"]]:
		var r := Kit.row()
		v.add_child(r)
		r.add_child(Kit.label("%s: %s" % [k[1], "yes" if g.S[k[0]] else "no"], 15, Kit.CREAM, null, true))
		r.add_child(Kit.button("Dismiss" if g.S[k[0]] else "Hire", func():
			g.S[k[0]] = not g.S[k[0]]
			tryit(""), k[2]))
	v.add_child(Kit.rule())
	v.add_child(Kit.title("What you've heard", 19))
	var known: Array = g.S.plots.filter(func(p): return p.clues > 0)
	if known.is_empty(): v.add_child(Kit.label("Nothing. It's either very good news or very bad.", 14, Kit.DIM, null, true))
	for p in known:
		var b := Kit.panel(Kit.box("chip", 9, Vector4(12, 10, 12, 10)))
		v.add_child(b)
		var c := Kit.col(6)
		b.add_child(c)
		for t in p.trail: c.add_child(Kit.label(t, 14, Kit.CREAM, null, true))
		if p.named:
			c.add_child(face_row(p.head, "is behind it"))
			c.add_child(Kit.button("Arrest, with proof", func():
				say(g.plot.seize(p.id))
				refresh()))
		else:
			if g._of("spymaster", "int") >= 12: c.add_child(Kit.label("One of: %s" % ", ".join(g.plot.suspects(p).map(func(x): return g.ch(x).name)), 14, Kit.GOLD, null, true))
			c.add_child(Kit.button("Dig (3 lakh, %d%%)" % g.plot.dig_odds(p), func():
				say(g.plot.dig(p.id))
				refresh(), "", g.S.gold >= 3))
	v.add_child(Kit.rule())
	v.add_child(Kit.title("What you're doing", 19))
	if g.S.schemes.is_empty(): v.add_child(Kit.label("Nothing, for once. Open someone on the Court page.", 14, Kit.DIM, null, true))
	for s in g.S.schemes: v.add_child(Kit.label("%s: %s, %d months left, %d%%" % [Sim.SCHEME[s.kind].n, Data.provinces[s.target].name if s.kind == "claim" else g.ch(s.target).name, s.left, s.p], 14, Kit.CREAM, null, true))


func page_log(v: Container) -> void:
	v.add_child(Kit.title("The chronicle"))
	for l in g.S.log:
		var r := Kit.row(10)
		v.add_child(r)
		var d := Kit.label(l.d, 13, Kit.DIM)
		d.custom_minimum_size.x = 66
		r.add_child(d)
		r.add_child(Kit.label(l.s, 14, {"good": Kit.GREEN, "bad": Kit.ROSE}.get(l.k, Kit.CREAM), null, true))


# ------------------------------------------------------------ in service

func page_rise(v: Container) -> void:
	var c: Dictionary = g.S.career
	var cr := g.career
	v.add_child(Kit.title("In the service of %s" % cr.king(), 23))
	for i in Career.NEED.size():
		var on: bool = i == c.rank
		var p := Kit.panel(Kit.box("tab" if on else "chip", 9, Vector4(12, 6, 12, 7)))
		p.modulate.a = 1.0 if i <= c.rank + 1 else .6
		v.add_child(p)
		var r := Kit.row(10)
		p.add_child(r)
		r.add_child(Kit.label(cr.rank_name(i), 17, Color.WHITE if on else (Kit.GREEN if i < c.rank else Kit.CREAM), Kit.head))
		r.add_child(Kit.label(Career.RANK_TIP[i], 14, Kit.CREAM if on else Kit.DIM, null, true))
	if c.rank < 4: v.add_child(meter("Credit", (c.merit - Career.NEED[c.rank]) * 100.0 / (Career.NEED[c.rank + 1] - Career.NEED[c.rank]), Kit.GOLD, "%d of %d" % [c.merit, Career.NEED[c.rank + 1]]))
	v.add_child(meter("Trust", c.trust, Kit.feel(c.trust)))
	v.add_child(Kit.label("What %s thinks of you. The more he trusts you, the more credit you get for the same work." % cr.king(), 13, Kit.DIM, null, true))
	v.add_child(meter("Whispers", c.sus, Kit.feel(90 - c.sus)))
	v.add_child(Kit.label("What people say about you behind doors. At 70 the king hears it. It fades by itself, slowly.", 13, Kit.DIM, null, true))
	v.add_child(Kit.rule())
	var own := g.owned(cr.patron())
	v.add_child(Kit.title("If he died tonight", 19))
	v.add_child(Kit.label("%d of his %d provinces would open their gates to you." % [cr.sure().size(), own.size()], 16, Kit.CREAM, Kit.semi, true))
	v.add_child(Kit.label("You need the seal of a %s before you can choose who governs what." % cr.rank_name(4).to_lower() if c.rank < 4 else "Put friends in charge, or pay a garrison yourself. When three provinces, and a third of them all, are yours, you needn't wait for him to die.", 14, Kit.DIM, null, true))
	own.sort_custom(func(a, b): return cr.support(a) > cr.support(b))
	for p in own:
		var m := meter(Data.provinces[p].name, cr.support(p), Kit.GREEN if cr.support(p) >= 50 else Kit.GOLD)
		(m.get_child(0) as Label).custom_minimum_size.x = 130
		v.add_child(m)


# ------------------------------------------------------------ the throne

func fx_lines(c: Container, fx: Dictionary) -> void:
	var e := effects(fx)
	if e[0] != "": c.add_child(Kit.label(e[0], 13, Kit.GREEN, null, true))
	if e[1] != "": c.add_child(Kit.label(e[1], 13, Kit.ROSE, null, true))


## A chip with a heading, a text and whatever is added after.
func block(v: Container, head: String, text: String, on := false, right: Control = null) -> VBoxContainer:
	var p := Kit.panel(Kit.box("tab" if on else "chip", 9, Vector4(12, 8, 12, 9)))
	v.add_child(p)
	var c := Kit.col(3)
	p.add_child(c)
	var r := Kit.row()
	c.add_child(r)
	r.add_child(Kit.label(head, 15, Color.WHITE if on else Kit.CREAM, Kit.semi, true))
	if right: r.add_child(right)
	if text != "": c.add_child(Kit.label(text, 14, Kit.CREAM, null, true))
	return c


var tab := {"throne": "jewels", "people": "paths"}

func page_throne(v: Container) -> void:
	if g.career.on(): return page_rise(v)
	var S := g.S
	var E := g.emp
	v.add_child(Kit.title("The throne"))
	var rt := E.right()
	var m := meter("Right to rule", rt, Kit.feel(rt))
	(m.get_child(0) as Label).custom_minimum_size.x = 104
	v.add_child(m)
	v.add_child(Kit.label("Whether people think that you ought to be there. It moves unrest everywhere, and what the nobles dare.", 13, Kit.DIM, null, true))
	v.add_child(choices([["jewels", "Seven jewels"], ["right", "Why"], ["edicts", "Edicts"], ["wonders", "Wonders"]], tab.throne, func(x):
		tab.throne = x
		refresh()))
	v.add_child(Kit.rule())
	match tab.throne:
		"right":
			var gr := GridContainer.new()
			gr.columns = 2
			gr.add_theme_constant_override("h_separation", 18)
			v.add_child(gr)
			for x in E.right_reasons():
				gr.add_child(Kit.label("%+d" % x[1], 15, Kit.GREEN if x[1] > 0 else Kit.ROSE, Kit.semi))
				gr.add_child(Kit.label(x[0], 15))
		"jewels":
			if not S.flags.has("crowned"):
				v.add_child(Kit.label("First you've got to be crowned. Win the war for the throne, or hold twelve provinces and bow to nobody.", 15, Kit.CREAM, null, true))
			else:
				v.add_child(Kit.label("They call you Samrat Chakravartin." if S.flags.has("samrat") else "Win all seven, and you're a Chakravartin. Once a jewel's won, it's yours, and your heirs keep it.", 15, Kit.GOLD, null, true))
				if S.horse.size(): v.add_child(Kit.label("The royal horse is out walking. %d have let it pass." % S.horse.bowed, 14, Kit.GREEN, null, true))
			for j in E.jewels():
				var c := block(v, j.name, j.text, j.done, Kit.label("Won", 14, Kit.GOLD, Kit.semi) if j.done else null)
				if j.done: continue
				for p in j.parts:
					var r := Kit.row(8)
					c.add_child(r)
					var l := Kit.label(p[0], 13, Kit.GREEN if p[1] >= p[2] else Kit.DIM)
					l.custom_minimum_size.x = 210
					r.add_child(l)
					r.add_child(Kit.bar(clampf(p[1] * 100.0 / p[2], 0, 100), 90, Kit.GREEN if p[1] >= p[2] else Kit.GOLD))
					r.add_child(Kit.label("%d of %d" % [p[1], p[2]], 13, Kit.CREAM))
				if j.id == "horse":
					var no := E.horse_ready()
					c.add_child(Kit.button("Send out the royal horse (%d lakh)" % E.horse_cost(), func():
						tryit(E.send_horse(), "fanfare"), "It walks for a year or so. Each king it reaches must let it pass and pay you tribute, or tie it up and fight. Three must bow" if no == "" else no, no == ""))
		"edicts":
			v.add_child(Kit.label("Read out by drummers in every town. Two at a time, and each needs a rest before you can use it again.", 14, Kit.DIM, null, true))
			for e in Data.edicts:
				var d: Dictionary = Data.edicts[e]
				var on: bool = S.edicts.has(e)
				var wait: int = maxi(0, S.rested.get(e, -1) - S.t)
				var cost := ", ".join([["%d lakh" % d.gold, d.gold], ["%d Iqbal" % d.iqbal, d.iqbal]].filter(func(x): return x[1]).map(func(x): return x[0]))
				var c := block(v, d.name, "", on, Kit.label("%d months left" % (S.edicts[e] - S.t), 13, Kit.GOLD) if on else (Kit.label("in %d months" % wait, 13, Kit.DIM) if wait else Kit.button(cost if cost != "" else "Free", func(): tryit(E.edict(e), "fanfare"), "Lasts %d months" % d.months, S.gold >= d.gold and S.iqbal >= d.iqbal)))
				fx_lines(c, d.fx)
				c.add_child(Kit.label("At once: " + g.ev.hint(d.now, {"cast": {}, "p": S.cap, "r": ""}), 13, Kit.DIM, null, true))
		"wonders":
			if S.wonder.size(): v.add_child(Kit.label("%s is rising at %s: %d months." % [Data.wonders[S.wonder.id].name, Data.provinces[S.wonder.p].name, S.wonder.left], 15, Kit.GOLD, null, true))
			for w in Data.wonders:
				var d: Dictionary = Data.wonders[w]
				var on: bool = w in S.wonders
				var at: Array = E.wonder_places(w)
				var spot: String = sel if sel in at else (S.cap if S.cap in at else (at[0] if at.size() else ""))
				var c := block(v, d.name, d.text, on, Kit.label("Standing", 13, Kit.GOLD) if on else (null if at.is_empty() or S.wonder.size() else Kit.button("%d lakh" % E.wonder_cost(w), func(): tryit(E.raise_wonder(w, spot), "deal"), "%d months, at %s. Click another province on the map to choose it" % [d.months, Data.provinces[spot].name], S.gold >= E.wonder_cost(w))))
				if at.is_empty() and not on: c.add_child(Kit.label("It needs %s that you control well." % " or ".join(d.where.map(func(x): return {"any": "a province", "plains": "plains", "hills": "hills", "desert": "desert", "coast": "a coast", "delta": "a delta", "mountain": "mountains"}.get(x, x))), 13, Kit.DIM, null, true))
				fx_lines(c, d.fx)


# ------------------------------------------------------------ faiths, communities, customs

func page_people(v: Container) -> void:
	var S := g.S
	var E := g.emp
	v.add_child(Kit.title("Your people"))
	v.add_child(Kit.label("You have %d lakh and %d Iqbal." % [S.gold, S.iqbal], 14, Kit.DIM))
	v.add_child(choices([["paths", "Faiths"], ["samaj", "Communities"], ["customs", "Customs"]], tab.people, func(x):
		tab.people = x
		refresh()))
	v.add_child(Kit.rule())
	match tab.people:
		"paths":
			v.add_child(Kit.label("You can honour %d at a time. It calms their provinces. Pressing one pleases its rivals, and its own provinces will hate you." % E.honours_room(), 14, Kit.DIM, null, true))
			var held := {}
			for p in g.mine(): held[E.path_of(p)] = held.get(E.path_of(p), 0) + 1
			var ks := Data.paths.keys()
			ks.sort_custom(func(a, b): return held.get(a, 0) > held.get(b, 0))
			for k in ks:
				var d: Dictionary = Data.paths[k]
				var how: String = S.paths.get(k, "leave")
				var c := block(v, d.name, d.who, how == "honour", Kit.label("%d %s" % [held[k], "province" if held[k] == 1 else "provinces"], 13, Kit.GOLD) if held.has(k) else null)
				c.add_child(Kit.label("To honour them: %s" % d.how, 13, Kit.DIM, null, true))
				if how != "press": fx_lines(c, d.honour)
				else: fx_lines(c, d.press)
				var r := Kit.row(6)
				c.add_child(r)
				for x in [["honour", "Honour (10)"], ["leave", "Leave be (4)"], ["press", "Press (12)"]]:
					var ef := effects(d.press) if x[0] == "press" else ["", ""]
					var b := Kit.button(x[1], func(): tryit(E.set_path(k, x[0]), "deal"), "%s Iqbal%s" % [x[1].get_slice("(", 1).trim_suffix(")"), ".\n%s\n%s\n+20 unrest in their provinces" % ef if x[0] == "press" else ""], how != x[0])
					b.add_theme_font_size_override("font_size", 13)
					r.add_child(b)
		"samaj":
			v.add_child(Kit.label("Above 65 they stand by you, and it shows. Below 30 they make sure that it hurts. A charter's for ever, and one other community minds each of them.", 14, Kit.DIM, null, true))
			for k in Data.samaj:
				var d: Dictionary = Data.samaj[k]
				var has: bool = S.sanad.has(k)
				var st: float = S.samaj[k]
				var c := block(v, d.name + ("  ·  your own people" if S.jati == k else ""), d.who, false, Kit.label(str(int(st)), 19, Kit.feel(st), Kit.head))
				var good := effects(d.good)
				var bad := effects(d.bad)
				if st >= 65: c.add_child(Kit.label("Now: " + ",  ".join([good[0], good[1]].filter(func(x): return x != "")), 13, Kit.GREEN, null, true))
				elif st <= 30: c.add_child(Kit.label("Now: " + ",  ".join([bad[0], bad[1]].filter(func(x): return x != "")), 13, Kit.ROSE, null, true))
				c.add_child(Kit.label("%s: %s" % [d.charter, d.says], 14, Kit.GOLD if has else Kit.CREAM, null, true))
				fx_lines(c, d.charter_fx)
				if has: c.add_child(Kit.label("They have your charter.", 13, Kit.GOLD))
				else: c.add_child(Kit.button("Grant the charter: %d lakh, %d Iqbal" % [d.gold, d.iqbal], func(): tryit(E.charter(k), "deal"), "%s won't like it" % Data.samaj[d.rival].name, S.gold >= d.gold and S.iqbal >= d.iqbal))
		"customs":
			v.add_child(Kit.label("What your court wears, eats and swears by. There's room for %d, and it grows with the realm. Provinces that share a custom with you are calmer." % E.slots(), 14, Kit.DIM, null, true))
			for k in Data.customs:
				var d: Dictionary = Data.customs[k]
				var on: bool = k in S.customs
				var open := E.custom_open(k)
				var c := block(v, d.name, d.text, on, Kit.button("Give it up" if on else "10 Iqbal", func(): tryit(E.adopt(k), "deal"), "Costs 5 Iqbal" if on else "", on or (S.iqbal >= 10 and S.customs.size() < E.slots())) if open or on else null)
				c.modulate.a = 1.0 if open or on else .6
				if not open and not on: c.add_child(Kit.label("Hold two provinces where they live: %s." % ", ".join(d.cultures.map(func(x): return x.capitalize())), 13, Kit.DIM, null, true))
				fx_lines(c, d.fx)


# ------------------------------------------------------------ cards

func _modal() -> void:
	if result.size(): return _result()
	if g.S.battle.size(): return _battle()
	if g.S.queue.size(): return _card()
	if g.S.dead.size(): return _death()
	if g.mine().is_empty() and not g.career.on(): return _lost()
	if modal.get_child_count():
		clear(modal)
		modal.mouse_filter = MOUSE_FILTER_IGNORE


## A parchment card with a tall picture on the left. Returns the column on the right.
func parchment(img: String, w := 880.0, h := 500.0) -> VBoxContainer:
	speed = 0
	var fresh := modal.get_child_count() == 0
	clear(modal)
	modal.mouse_filter = MOUSE_FILTER_STOP
	var sh := ColorRect.new()
	sh.color = Color(.05, .02, .04, .45)
	sh.set_anchors_preset(PRESET_FULL_RECT)
	modal.add_child(sh)
	var p := Kit.panel(Kit.box("card", 36, Vector4(38, 38, 38, 38), true))
	p.set_anchors_and_offsets_preset(PRESET_CENTER)
	p.grow_horizontal = GROW_DIRECTION_BOTH
	p.grow_vertical = GROW_DIRECTION_BOTH
	modal.add_child(p)
	var r := Kit.row(0)
	r.custom_minimum_size = Vector2(w, h)
	p.add_child(r)
	var pic := Kit.picture(img if "/" in img else "scenes/%s.jpg" % img, Vector2(312, h), "/" in img)
	pic.size_flags_vertical = SIZE_FILL
	r.add_child(pic)
	var line := ColorRect.new()
	line.color = Color("8c622c")
	line.custom_minimum_size.x = 2
	r.add_child(line)
	var m := MarginContainer.new()
	for k in ["left", "right"]: m.add_theme_constant_override("margin_" + k, 24)
	for k in ["top", "bottom"]: m.add_theme_constant_override("margin_" + k, 18)
	m.size_flags_horizontal = SIZE_EXPAND_FILL
	r.add_child(m)
	var v := Kit.col(10)
	m.add_child(v)
	if fresh:
		modal.modulate.a = 0
		create_tween().tween_property(modal, "modulate:a", 1.0, .16)
	return v


func ptext(v: Container, t: String, s := 17) -> void:
	for para in t.split("\n\n", false):
		var l := Kit.label(para, s, Kit.INK, null, true)
		l.add_theme_constant_override("line_spacing", 4)
		v.add_child(l)


func option(t: String, sub: String, num: String, col: Color, on: bool, f: Callable, by := "") -> Button:
	var b := Button.new()
	b.focus_mode = FOCUS_NONE
	b.disabled = not on
	b.mouse_default_cursor_shape = CURSOR_POINTING_HAND if on else CURSOR_ARROW
	for st in [["normal", "opt"], ["hover", "opt_h"], ["pressed", "opt_h"], ["disabled", "opt_d"]]: b.add_theme_stylebox_override(st[0], Kit.box(st[1], 9))
	b.pressed.connect(f)
	var r := Kit.row(12)
	r.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 0)
	r.offset_left = 15
	r.offset_right = -14
	r.mouse_filter = MOUSE_FILTER_IGNORE
	b.add_child(r)
	if by != "":
		var p := Kit.portrait(Kit.face_path(g.ch(by)), 34, g.ch(by).sex == "f")
		p.size_flags_vertical = SIZE_SHRINK_CENTER
		p.mouse_filter = MOUSE_FILTER_IGNORE
		r.add_child(p)
		sub = "%s says so" % g.ch(by).name + (".  " + sub if sub != "" else "")
	var c := Kit.col(0)
	c.alignment = BoxContainer.ALIGNMENT_CENTER
	c.mouse_filter = MOUSE_FILTER_IGNORE
	r.add_child(c)
	c.add_child(Kit.label(t, 16, Kit.INK if on else Color("8d7a66"), Kit.semi, true))
	if sub != "": c.add_child(Kit.label(sub, 13, Kit.BROWN, null, true))
	if num != "":
		var l := Kit.label(num, 24, col, Kit.head)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		r.add_child(l)
	b.custom_minimum_size = Vector2(0, (62 if sub != "" else 46) + (20 if t.length() > (44 if num != "" else 58) else 0))
	return b


func odds_col(p: float) -> Color: return Kit.RED if p < 40 else (Color("9a6a14") if p < 62 else Kit.DGREEN)


func _card() -> void:
	var c := g.ev.current()
	if c.get("who", "") != "": c.img = "women/%s_c.jpg" % c.who
	var v := parchment(c.img)
	if modal.get_meta("ev", "") != c.title:
		sound("msg")
		modal.set_meta("ev", c.title)
	var h := Kit.row(12)
	v.add_child(h)
	var tv := Kit.col(0)
	tv.size_flags_horizontal = SIZE_EXPAND_FILL
	h.add_child(tv)
	if CAT.has(c.get("cat", "")): tv.add_child(Kit.label(CAT[c.cat], 14, Kit.BROWN, Kit.semi))
	tv.add_child(Kit.label(c.title, 29, Kit.RED, Kit.head, true))
	for id in c.faces.slice(0, 2):
		if c.get("who", "") != "" and g.ch(id).pic == c.who: continue
		var f := Kit.portrait(Kit.face_path(g.ch(id)), 62 if c.opts.size() > 4 else 84, g.ch(id).sex == "f")
		f.tooltip_text = "%s\n%s%s" % [g.ch(id).name, role(id), "\nThinks %d of you" % g.opinion(id) if g.ch(id).at == "court" else ""]
		h.add_child(f)
	var body := Kit.col(10)
	v.add_child(body)
	ptext(body, c.text)
	if c.heard.size():
		var hv := Kit.col(5)
		hv.visible = false
		v.add_child(hv)
		for t in c.heard: hv.add_child(Kit.label(t.replace("\n\n", " "), 14, Kit.INK, null, true))
		var r := Kit.row()
		v.add_child(r)
		r.add_child(Kit.button("What you've heard", func():
			hv.visible = not hv.visible
			body.visible = not hv.visible))
		r.add_child(Kit.label("The risks below are what your spies are sure of" if c.sure else "The risks below are for a blind guess. What you've heard says more", 13, Kit.BROWN, null, true))
	var sp := Control.new()
	sp.size_flags_vertical = SIZE_EXPAND_FILL
	v.add_child(sp)
	for i in c.opts.size():
		var o: Dictionary = c.opts[i]
		var num := ""
		var col := Kit.INK
		var sub: String = o.tip
		if o.chance >= 0:
			num = "%d%%" % o.chance
			col = odds_col(o.chance)
		elif o.die >= 0:
			num = "%d%% risk" % roundi(o.die)
			col = odds_col(100 - o.die * 1.4)
		if not o.ok: sub = "You can't afford it"
		v.add_child(option(o.t, sub, num, col, o.ok, func(): _choose(i, c), o.get("by", "")))


func _choose(i: int, c: Dictionary) -> void:
	var r := g.ev.choose(i)
	r.img = c.img
	r.title = c.title
	if g.S.dead.size(): sound("bad")
	elif r.get("checked", false): sound("good" if r.won else "bad")
	else: sound("tap")
	result = r if r.text != "" else {}
	refresh()


func _result() -> void:
	var v := parchment(result.img)
	v.add_child(Kit.label(result.title, 29, Kit.RED, Kit.head, true))
	if result.get("checked", false): v.add_child(Kit.label("It works." if result.won else "It doesn't.", 16, Kit.DGREEN if result.won else Kit.RED, Kit.semi))
	ptext(v, result.text, 19)
	if result.changes != "": v.add_child(Kit.label(result.changes, 15, Kit.BROWN, Kit.semi, true))
	var sp := Control.new()
	sp.size_flags_vertical = SIZE_EXPAND_FILL
	v.add_child(sp)
	v.add_child(option("Go on", "", "", Kit.INK, true, func():
		result = {}
		sound("tap")
		if not g.busy(): set_speed(last_speed)
		refresh()))


func _battle() -> void:
	var b: Dictionary = g.S.battle
	var R: Dictionary = g.S.R[b.r]
	var v := parchment("battle", 940, 540)
	v.add_theme_constant_override("separation", 7)
	var h := Kit.row(12)
	v.add_child(h)
	var hc := Kit.col(3)
	h.add_child(hc)
	hc.add_child(Kit.label("The battle of " + Data.provinces[b.p].name, 27, Kit.RED, Kit.head, true))
	hc.add_child(Kit.label("%s against %s" % [g.ch(b.lead).name, R.ruler], 15, Kit.BROWN, Kit.semi, true))
	var t: float = b.my + b.foe
	var bars := Control.new()
	bars.custom_minimum_size = Vector2(360, 16)
	bars.draw.connect(func():
		var w: float = bars.size.x
		bars.draw_rect(Rect2(0, 0, w, 16), Color(R.col).darkened(.25))
		bars.draw_rect(Rect2(0, 0, w * b.my / maxf(1, t), 16), Color("d9a02c"))
		bars.draw_rect(Rect2(0, 0, w, 16), Kit.INK, false, 2))
	hc.add_child(bars)
	hc.add_child(Kit.label("Your strength %s, theirs %s" % [War.comma(b.my), War.comma(b.foe)], 14, Kit.INK))
	h.add_child(Kit.portrait("men/%s.jpg" % R.pic, 84))
	for l in b.log.slice(-3): v.add_child(Kit.label(l.s, 15, Kit.DGREEN if l.won else Kit.RED, null, true))
	var sp := Control.new()
	sp.size_flags_vertical = SIZE_EXPAND_FILL
	if b.over != "":
		v.add_child(Kit.label({"won": "The field is yours.", "lost": "It's lost. Get them home.", "dead": "It goes quiet."}[b.over], 24, Kit.DGREEN if b.over == "won" else Kit.RED, Kit.head))
		if b.over == "won": v.add_child(Kit.label("%s will sing about it. About +%d Iqbal before the shine wears off." % ["They" if not b.auto else "They'll sing about %s. You" % g.ch(b.lead).name.split(" ")[0], b.get("gain", 0)] if not b.auto else "The song will be about %s." % g.ch(b.lead).name, 15, Kit.INK, null, true))
		v.add_child(sp)
		v.add_child(option("Go on", "", "", Kit.INK, true, func():
			sound("fanfare" if b.over == "won" else "bad")
			g.war.close_battle()
			refresh()))
		return
	v.add_child(Kit.label("Round %d of 3. Your scouts say they're %s. (They're right about %d%% of the time.)" % [b.round, War.FOE_TAC[b.seen], b.sure], 16, Kit.INK, Kit.semi, true))
	v.add_child(Kit.label("Where are you? The risk is for each round", 14, Kit.BROWN))
	var st := Kit.row(6)
	v.add_child(st)
	for k in War.STANCE:
		var s: Dictionary = War.STANCE[k]
		var o := option(s.n, "%.1f%% to die%s" % [g.war.danger(k), ", +%d to win" % s.p if s.p else ""], "", Kit.INK, true, func():
			b.stance = k
			sound("tap")
			_battle())
		o.size_flags_horizontal = SIZE_EXPAND_FILL
		o.custom_minimum_size = Vector2(120, 80)
		if b.stance == k: o.add_theme_stylebox_override("normal", Kit.box("opt_h", 9))
		else: o.modulate = Color(1, 1, 1, .8)
		st.add_child(o)
	v.add_child(Kit.label("What do you do? The number's your chance of winning the round, if the scouts are right", 14, Kit.BROWN))
	var gr := GridContainer.new()
	gr.columns = 2
	gr.add_theme_constant_override("h_separation", 6)
	gr.add_theme_constant_override("v_separation", 6)
	v.add_child(gr)
	for k in g.war.tactics():
		var p := g.war.odds(k)
		var o := option(War.TAC[k], "", "%d%%" % p, odds_col(p), true, func():
			var n: int = b.mom
			g.war.fight(k)
			sound("good" if b.mom > n else "bad")
			_battle())
		o.tooltip_text = War.TAC_TIP[k]
		o.custom_minimum_size = Vector2(268, 46)
		o.size_flags_horizontal = SIZE_EXPAND_FILL
		gr.add_child(o)
	if b.round > 1:
		var o := option("Beat the retreat", "", "", Kit.INK, true, func():
			g.war.withdraw()
			_battle())
		o.custom_minimum_size = Vector2(268, 46)
		o.tooltip_text = "Lose the battle, and save more of the men"
		gr.add_child(o)


func _death() -> void:
	var d: Dictionary = g.S.dead
	var v := parchment("chhath", 900, 520)
	music.pitch_scale = .82
	var h := Kit.row(16)
	v.add_child(h)
	h.add_child(Kit.portrait("men/%s.jpg" % d.pic if ResourceLoader.exists("res://assets/men/%s.jpg" % d.pic) else "women/%s_t.jpg" % d.pic, 104))
	var c := Kit.col(2)
	h.add_child(c)
	c.add_child(Kit.label("%s %s" % [d.title, d.name], 29, Kit.RED, Kit.head, true))
	c.add_child(Kit.label("Dead at %d, in %d." % [d.age, d.year], 16, Kit.BROWN, Kit.semi))
	c.add_child(Kit.label("%d %s. %d battles won." % [d.prov, "province" if d.prov == 1 else "provinces", d.wins], 16, Kit.BROWN))
	ptext(v, "It was %s." % d.cause, 20)
	if d.trail.size():
		v.add_child(Kit.label("How it came", 16, Kit.BROWN, Kit.head))
		for t in d.trail: v.add_child(Kit.label(t, 15, Kit.INK, null, true))
	var sp := Control.new()
	sp.size_flags_vertical = SIZE_EXPAND_FILL
	v.add_child(sp)
	if d.heir != "" and g.alive(d.heir):
		var x := g.ch(d.heir)
		v.add_child(option("Take the chair, as %s" % x.name, "%s, %d. War %d, Charm %d, Rule %d, Cunning %d" % [{"child": "Your child", "brother": "Your brother"}.get(x.get("kin", ""), "Of your blood"), g.age(x), x.mar, x.dip, x.ste, x.int], "", Kit.INK, true, func():
			music.pitch_scale = 1
			g.succeed()
			sound("fanfare")
			refresh()))
	else: v.add_child(Kit.label("There's nobody left to sit in the chair.", 18, Kit.RED, Kit.head))
	v.add_child(option("Let the story end here", "", "", Kit.INK, true, func():
		music.pitch_scale = 1
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
		title_screen()))


func _lost() -> void:
	var v := parchment("road")
	v.add_child(Kit.label("There's no land left", 29, Kit.RED, Kit.head))
	ptext(v, "They take the seal, and the good carpet. They let you keep the horse. The road out of %s is full of men who were once kings of somewhere, and every one of them knows exactly what he did wrong." % Data.provinces[g.S.cap].name)
	v.add_child(option("Start again", "", "", Kit.INK, true, title_screen))
