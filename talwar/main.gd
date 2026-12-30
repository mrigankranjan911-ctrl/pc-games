extends Node
## Title, character creator, settings, saves, music, and the switch between the campaign and a battle.

const SAVE := "user://campaign.sav"
const SETTINGS := ["easy_block", "warnings", "sensitivity", "volume", "music", "grass", "quality", "janta"]
const PRACTICE_KIT := [
	["Sword and shield", {weapon = "talwar", side = "mace", shield = "steel", coat = "mail", hat = "rajput", head = "m1"}],
	["Sword only", {weapon = "talwar", coat = "jama", hat = "rajput", head = "m1"}],
	["Spear", {weapon = "spear", side = "talwar", coat = "padded", hat = "rajput", head = "m1"}],
	["Bow", {weapon = "bow", side = "talwar", coat = "jama", hat = "rajput", head = "m1"}],
	["Horse and sword", {weapon = "talwar", side = "spear", shield = "hide", coat = "mail", hat = "rajput", head = "m1", horse = "marwari"}],
	["Horse and bow", {weapon = "turkbow", side = "talwar", coat = "padded", hat = "rajput", head = "m1", horse = "marwari"}],
]
const LEVELS := [["Recruit", 0.15, 0.6], ["Soldier", 0.45, 0.85], ["Veteran", 0.78, 1.0]]
const SIZES := [["1 v 1", 1], ["10 v 10", 10], ["25 v 25", 25]]
const LANDS := ["plains", "desert", "hills", "forest", "delta", "coast", "mountain"]
## [harm to the player, seconds of warning, extra enemy skill]
const WILD := [[0.55, 0.36, -0.12], [0.85, 0.30, 0.0], [1.1, 0.24, 0.12]]
const CONTROLS := "Move: W A S D, and the mouse to look.
Attack: move the mouse to a side, hold the left button to draw back, let go to strike. Up chops down, and down thrusts.
Block: click the right button just before the blow lands. Any side will do, because only the timing counts. If you click too early your arm tires and the blow gets through. If you click at the last moment, he reels and you've a free cut.
Ring: when somebody swings at you a ring closes. Block as it shuts.
Feint: press block while your sword is drawn back.
Orders: F1 hold here, F2 follow me, F3 charge.
On a horse: W spurs him on, S reins him in, and Shift holds him to a trot. Q changes weapon. With a bow, hold the left button to draw, aim with the middle of the screen, and let go.
In a street: E talks, Tab opens the town's menu, Shift runs, and L leaves.
In a siege: stay with the ram or the gate crew until the gate's down, then get inside.
On the map: click to ride. Drag or use W A S D to look round, and the wheel to zoom. Shift goes faster, Space waits, Esc is the menu."
const HOW := "You start with a handful of men. Fight bandits, help villages, trade and take pay from lords until people know your name.

Renown lets you lead more men and join a kingdom. An oath brings villages. A city in your own name brings a kingdom, and enemies.

Men eat every day and are paid every week. Buy where a thing's made (green) and sell where it's wanted (gold).

A king passes laws, picks governors and hears petitions. Rule badly and lords plot, and cities go. With Delhi, Agra, ten more cities and enough friends, you can be crowned Emperor.

Companions, lovers and lords all remember what you do. Every one of them can say no."
const PASTS := [["soldier", "Soldier", "Better sword, four old comrades"], ["trader", "Trader", "350 more rupees, bullocks, better prices"], ["scholar", "Scholar", "Talks well, and is trusted at court"], ["noble", "Poor noble", "Charming, with a known name and an empty purse"]]
const FOLK := {H = ["brahmins", "rajputs", "kayasths", "khatris", "jats", "herders", "artisans", "weavers", "outside", "forest", "banjaras", "marathas"],
	M = ["sayyids", "afghans", "turks", "weavers", "artisans", "banjaras", "jats"], S = ["khatris", "jats", "artisans", "outside"], J = ["khatris"], X = ["firangis"]}
const MEN := ["player_m1", "player_m2", "player_m3", "player_m4", "player_m5", "player_m6", "player_m7", "player_m8"]
## The head on the battlefield that goes with each portrait
const HEADS := {player_m1 = "m3", player_m2 = "m1", player_m3 = "m3", player_m4 = "m8", player_m5 = "m1", player_m6 = "m7", player_m7 = "m3", player_m8 = "m5",
	noor_l = "f3", taja = "f1", shin_saw = "f3", zoon = "f3", phoolmati = "f2", vaidehi = "f1", nayantara = "f2", laleh = "f3"}
const FACES := ["noor_l", "taja", "shin_saw", "zoon", "phoolmati", "vaidehi", "nayantara", "laleh"]

var easy_block := false
var warnings := true
var sensitivity := 1.0
var volume := 0.8
var music := 0.5
var grass := 1
var quality := 1               ## 0 old renderer, 1 good, 2 best
var janta := false
var bot := false

var ui := CanvasLayer.new()
var root := Control.new()
var screen: Control             ## title, creator or settings
var campaign: Campaign
var scene: BattleScene
var after: Callable
var last_spec := {}
var tune := AudioStreamPlayer.new()
var blip := AudioStreamPlayer.new()
var hero := {}
var name_box: LineEdit
var practice := {size = 0, level = 1, land = 0}


func _ready() -> void:
	randomize()
	World.load_data()
	_load_settings()
	if _right_renderer():
		return
	Look.level = quality
	Look.apply(get_viewport())
	add_child(ui)
	ui.layer = 5
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = Kit.theme()
	ui.add_child(root)
	var m: AudioStreamWAV = load("res://assets/audio/music.wav")
	m.loop_mode = AudioStreamWAV.LOOP_FORWARD
	m.loop_end = int(m.get_length() * m.mix_rate)
	tune.stream = m
	add_child(tune)
	add_child(blip)
	_apply()
	tune.play()
	title()
	_test_options()


func sound(n: String) -> void:
	blip.stream = load("res://assets/audio/%s.wav" % n)
	blip.volume_db = -8
	blip.play()


func click() -> void:
	sound("tap")


func busy() -> bool:
	return screen != null or scene != null


# --- Screens ---------------------------------------------------------------

func _clear() -> void:
	if screen:
		screen.queue_free()
	screen = null


func _screen(picture := "", dim := 0.35) -> Control:
	_clear()
	screen = Control.new()
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(screen)
	if picture != "":
		var t := TextureRect.new()
		t.texture = load("res://assets/scenes/%s.jpg" % picture)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		t.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		screen.add_child(t)
	var c := ColorRect.new()
	c.color = Color(0.06, 0.02, 0.02, dim)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.add_child(c)
	return screen


func _box(head: String, wide := 620.0) -> VBoxContainer:
	var mid := CenterContainer.new()
	mid.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.add_child(mid)
	var p := Kit.panel(Kit.box("panel", 24, Vector4(34, 28, 34, 28), true))
	p.custom_minimum_size.x = wide
	mid.add_child(p)
	var v := Kit.col(10)
	p.add_child(v)
	if head != "":
		v.add_child(Kit.title(head, 32))
	return v


func _but(box: Control, text: String, f: Callable, tip := "", on := true) -> Button:
	var b := Kit.button(text, func():
		click()
		f.call(), tip, on)
	box.add_child(b)
	return b


func _pick(box: Control, head: String, names: Array, now: int, f: Callable, tips: Array = []) -> void:
	var row := Kit.row(8)
	box.add_child(row)
	var l := Kit.label(head, 15, Kit.DIM)
	l.custom_minimum_size.x = 110
	row.add_child(l)
	var flow := HFlowContainer.new()
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 6)
	row.add_child(flow)
	var group := ButtonGroup.new()
	for i in names.size():
		var b := _but(flow, names[i], f.bind(i), tips[i] if i < tips.size() else "")
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = i == now
		b.add_theme_color_override("font_pressed_color", Kit.GOLD)


func _slide(box: Control, head: String, now: float, low: float, high: float, f: Callable) -> void:
	var row := Kit.row(8)
	box.add_child(row)
	var l := Kit.label(head, 15, Kit.DIM)
	l.custom_minimum_size.x = 110
	row.add_child(l)
	var s := HSlider.new()
	s.min_value = low
	s.max_value = high
	s.step = 0.05
	s.value = now
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.custom_minimum_size.y = 26
	s.value_changed.connect(func(v):
		f.call(v)
		_save_settings())
	row.add_child(s)


func title() -> void:
	_end_battle()
	if campaign:
		campaign.queue_free()
		campaign = null
	var sc := _screen("title", 0.12)
	var side := Kit.col(10)
	side.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	side.offset_left = 90
	side.offset_top = -210
	side.custom_minimum_size.x = 330
	sc.add_child(side)
	var t := Kit.title("Talwar", 84)
	t.add_theme_constant_override("outline_size", 14)
	t.add_theme_color_override("font_outline_color", Color(0.12, 0.03, 0.02, 0.8))
	side.add_child(t)
	var sub := Kit.label("Hindustan, 1658. Four brothers want one throne.", 17, Kit.CREAM)
	sub.add_theme_constant_override("outline_size", 8)
	sub.add_theme_color_override("font_outline_color", Color(0.12, 0.03, 0.02, 0.8))
	side.add_child(sub)
	side.add_child(Kit.gap(0, 10))
	if FileAccess.file_exists(SAVE):
		_but(side, "Carry on", _load_game)
	_but(side, "New campaign", _new_hero)
	_but(side, "Practice fight", _practice)
	_but(side, "How to play", _help.bind(title))
	_but(side, "Settings", _settings.bind(title))
	_but(side, "Quit", func(): get_tree().quit())
	var v := Kit.label("Version %s" % ProjectSettings.get_setting("application/config/version"), 13, Kit.DIM)
	v.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	v.offset_left = -130
	v.offset_top = -34
	sc.add_child(v)


func _help(back: Callable) -> void:
	_screen("title" if campaign == null and scene == null else "", 0.5)
	var v := _box("How to play", 1060)
	v.add_child(Kit.label(HOW, 15, Kit.CREAM, null, true))
	v.add_child(Kit.title("Controls", 20))
	v.add_child(Kit.label(CONTROLS, 14, Kit.CREAM, null, true))
	_but(v, "Back", back)


func _settings(back: Callable) -> void:
	_screen("title" if campaign == null and scene == null else "", 0.5)
	var v := _box("Settings", 760)
	_pick(v, "Blocking", ["By timing", "Automatic"], int(easy_block), func(i): easy_block = i == 1; _save_settings(), ["Click just before the blow lands", "Hold the right button and you'll block most blows"])
	_pick(v, "Timing ring", ["Off", "On"], int(warnings), func(i): warnings = i == 1; _save_settings())
	_pick(v, "Picture", ["Fast", "Good", "Best"], quality, _set_quality, ["For old computers. The game starts again to change to this", "", "Needs a proper graphics card"])
	_pick(v, "Grass", ["None", "Some", "Plenty"], grass, func(i): grass = i; _save_settings(), ["Fastest", "", "Needs a graphics card"])
	_pick(v, "Version", ["Full", "Janta (U/A)"], int(janta), func(i): janta = i == 1; _save_settings(), ["Nights in camp fade to black", "Leaves out lovers and nights in camp"])
	_slide(v, "Mouse speed", sensitivity, 0.2, 3.0, func(x): sensitivity = x)
	_slide(v, "Sound", volume, 0.0, 1.0, func(x): volume = x)
	_slide(v, "Music", music, 0.0, 1.0, func(x): music = x)
	_pick(v, "Screen", ["Window", "Full screen"], int(DisplayServer.window_get_mode() >= DisplayServer.WINDOW_MODE_FULLSCREEN), func(i): DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if i else DisplayServer.WINDOW_MODE_WINDOWED))
	_but(v, "Back", back)


## The renderer is chosen when the game starts, so the game starts itself again when it's the wrong one.
func _right_renderer() -> bool:
	var args := OS.get_cmdline_args()
	if OS.has_feature("editor") or "--rendering-method" in args or DisplayServer.get_name() == "headless":
		return false
	if quality == 0 and Look.rich():
		OS.set_restart_on_exit(true, PackedStringArray(["--rendering-method", "gl_compatibility"]))
		get_tree().quit()
		return true
	return false


func _set_quality(i: int) -> void:
	var was := quality
	quality = i
	_save_settings()
	Look.level = i
	if (i == 0) != (was == 0) and not OS.has_feature("editor"):
		if campaign:
			campaign.w.save(SAVE)
		OS.set_restart_on_exit(true, PackedStringArray(["--rendering-method", "gl_compatibility" if i == 0 else "forward_plus"]))
		get_tree().quit()
		return
	Look.apply(get_viewport())


func _load_settings() -> void:
	var c := ConfigFile.new()
	if c.load("user://settings.cfg") == OK:
		for k in SETTINGS:
			set(k, c.get_value("play", k, get(k)))


func _save_settings() -> void:
	var c := ConfigFile.new()
	for k in SETTINGS:
		c.set_value("play", k, get(k))
	c.save("user://settings.cfg")
	_apply()


func _apply() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume, 0.0001)))
	tune.volume_db = linear_to_db(maxf(music, 0.0001)) - 9
	Field.grass_level = grass


# --- Practice --------------------------------------------------------------

func _practice() -> void:
	_screen("akhara", 0.45)
	var v := _box("Practice fight", 800)
	_pick(v, "How many", SIZES.map(func(s): return s[0]), practice.size, func(i): practice.size = i)
	_pick(v, "Against", LEVELS.map(func(s): return s[0]), practice.level, func(i): practice.level = i)
	_pick(v, "Where", LANDS.map(func(s): return World.cap(s)), practice.land, func(i): practice.land = i)
	_pick(v, "You carry", PRACTICE_KIT.map(func(s): return s[0]), practice.get("kit", 0), func(i): practice.kit = i)
	_but(v, "Fight", start_practice)
	_but(v, "Back", title)


func start_practice() -> void:
	var n: int = SIZES[practice.size][1]
	var tier: int = practice.level + 1
	var a: Array = []
	var b: Array = []
	for i in n:
		b.append(World.soldier("afghan", tier))
		if i:
			a.append(World.soldier("rajput", 2))
	_clear()
	fight({mine = a, theirs = b, land = LANDS[practice.land], place = "", seed = randi() % 9999, title = "Beat him" if n == 1 else "Charge!",
		hero = {hp = 100.0, sword = 3, turban = "c8262c", name = "You", gear = PRACTICE_KIT[practice.get("kit", 0)][1]}, harm = LEVELS[practice.level][2], colours = [Color("c8262c"), Color("2f6f5a")]}, _practice_over)


func _practice_over(r: Dictionary) -> void:
	_screen("c_return" if r.won else "ravines", 0.5)
	var v := _box("You won" if r.won else "You lost", 560)
	v.add_child(Kit.label("You brought down %d, blocked %d and timed %d of them perfectly, in %d seconds." % [r.kills, r.blocks, r.parries, int(r.time)], 16, Kit.CREAM, null, true))
	_but(v, "Again", start_practice)
	_but(v, "Change the fight", _practice)
	_but(v, "Main menu", title)


# --- A new life --------------------------------------------------------------

func _new_hero() -> void:
	hero = {name = "", sex = "m", age = 23, faith = "H", samaj = "rajputs", home = "delhi", past = "soldier", face = MEN[1], wild = 1}
	_creator()


func _creator() -> void:
	if name_box and is_instance_valid(name_box):
		hero.name = name_box.text
	_screen("village", 0.55)
	var v := _box("Who are you?", 1180)
	var row := Kit.row(26)
	v.add_child(row)
	var left := Kit.col(8)
	left.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	row.add_child(left)
	var all: Array = FACES if hero.sex == "f" else MEN
	left.add_child(Kit.portrait("women/%s_t.jpg" % hero.face if hero.sex == "f" else "men/%s.jpg" % hero.face, 230, hero.sex == "f"))
	_but(left, "Another face", func():
		hero.face = all[(all.find(hero.face) + 1) % all.size()]
		_creator())
	var f := Kit.col(8)
	f.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(f)
	var nr := Kit.row(8)
	f.add_child(nr)
	var nl := Kit.label("Name", 15, Kit.DIM)
	nl.custom_minimum_size.x = 110
	nr.add_child(nl)
	name_box = LineEdit.new()
	name_box.max_length = 24
	name_box.text = hero.name
	name_box.placeholder_text = "Your name"
	name_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nr.add_child(name_box)
	_pick(f, "You are", ["A man", "A woman"], int(hero.sex == "f"), func(i):
		hero.sex = "f" if i else "m"
		hero.face = FACES[0] if i else MEN[0]
		_creator())
	_slide(f, "Age: %d" % hero.age, hero.age, 18, 30, func(x): hero.age = int(x))
	var sl: HSlider = f.get_child(-1).get_child(1)
	sl.step = 1
	sl.value_changed.connect(func(x): f.get_child(2).get_child(0).text = "Age: %d" % int(x))
	var fs: Array = FOLK.keys()
	_pick(f, "Faith", fs.map(func(k): return World.FAITHS[k]), fs.find(hero.faith), func(i):
		hero.faith = fs[i]
		if not hero.samaj in FOLK[hero.faith]:
			hero.samaj = FOLK[hero.faith][0]
		_creator(), ["Any number of wives, of Hindu, Buddhist, Jain or Sikh families", "Up to four wives, of any faith", "Any number of wives, of Hindu, Buddhist, Jain or Sikh families", "Any number of wives, of Hindu, Buddhist, Jain or Sikh families", "One wife"])
	var sm: Array = FOLK[hero.faith]
	_pick(f, "People", sm.map(func(k): return World.data.samaj[k].name), sm.find(hero.samaj), func(i): hero.samaj = sm[i], sm.map(func(k): return World.data.samaj[k].text))
	var homes: Array = World.data.cities.keys().filter(func(c): return World.data.cities[c].realm == "dara")
	_pick(f, "Home", homes.map(func(c): return World.data.cities[c].name), homes.find(hero.home), func(i): hero.home = homes[i])
	_pick(f, "Before this", PASTS.map(func(p): return p[1]), PASTS.map(func(p): return p[0]).find(hero.past), func(i): hero.past = PASTS[i][0], PASTS.map(func(p): return p[2]))
	_pick(f, "The world is", ["Calm", "Normal", "Wild"], hero.wild, func(i): hero.wild = i, ["Fewer shocks, gentler blows", "", "More trouble, harder fights"])
	var foot := Kit.row(8)
	v.add_child(foot)
	_but(foot, "Ride out", begin)
	_but(foot, "Back", title)


func begin() -> void:
	if name_box and is_instance_valid(name_box):
		hero.name = name_box.text.strip_edges()
	if hero.name == "":
		hero.name = "Veer" if hero.sex == "m" else "Chandni"
	hero.head = HEADS.get(hero.face, "m1")
	var w := World.new()
	w.begin(hero)
	_open(w)
	campaign.city(hero.home)


func _open(w: World) -> void:
	_clear()
	campaign = Campaign.new()
	campaign.app = self
	campaign.w = w
	root.add_child(campaign)


func _load_game() -> void:
	var w := World.new()
	if not w.restore(SAVE):
		_screen("title", 0.5)
		var v := _box("That save won't open", 560)
		v.add_child(Kit.label("It comes from another version of the game, or the file's damaged. Your old file hasn't been touched.", 16, Kit.CREAM, null, true))
		_but(v, "Back", title)
		return
	_open(w)
	if w.s.at != "":
		campaign._back_home()


func pause_campaign() -> void:
	if campaign == null or not campaign.fight.is_empty():
		return
	_screen("", 0.5)
	var v := _box("Paused", 460)
	_but(v, "Carry on", _clear)
	_but(v, "Save", func():
		var ok := campaign.w.save(SAVE)
		_clear()
		campaign.say("Saved." if ok else "Couldn't save. Is the disk full?", true))
	_but(v, "How to play", _help.bind(pause_campaign))
	_but(v, "Settings", _settings.bind(pause_campaign))
	_but(v, "Save and leave", func():
		if campaign.w.save(SAVE):
			title())


## The street has its own sky and camera, so the map's music goes quieter.
func streets(on: bool) -> void:
	tune.volume_db = linear_to_db(maxf(music, 0.0001)) - (16 if on else 9)


# --- Battles -----------------------------------------------------------------

func fight(spec: Dictionary, then: Callable) -> void:
	var wild: Array = WILD[campaign.w.s.wild if campaign else 1]
	spec.harm = spec.get("harm", wild[0])
	spec.warning = wild[1]
	spec.skill = wild[2] if campaign else 0.0
	after = then
	scene = BattleScene.new()
	scene.app = self
	scene.spec = spec
	scene.ended.connect(_fought)
	if campaign:
		campaign.hide()
	tune.stop()
	add_child(scene)


func _fought(r: Dictionary) -> void:
	_end_battle()
	after.call(r)


func _end_battle() -> void:
	if scene:
		scene.queue_free()
		scene = null
	_clear()
	if campaign:
		campaign.show()
	if not tune.playing:
		tune.play()


func pause_battle() -> void:
	scene.set_paused(true)
	_screen("", 0.4)
	var v := _box("Paused", 460)
	_but(v, "Carry on", resume_battle)
	_but(v, "Controls", _help.bind(pause_battle))
	_but(v, "Settings", _settings.bind(pause_battle))
	_but(v, "Sound the retreat" if campaign else "Give up", func(): scene.finish(true), "You leave the field. Some of the men won't.")


func resume_battle() -> void:
	_clear()
	scene.set_paused(false)


func _unhandled_key_input(e: InputEvent) -> void:
	if e.pressed and e.keycode == KEY_ESCAPE and screen and (scene or campaign):
		if scene:
			resume_battle()
		else:
			_clear()
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT and scene and scene.playing and not scene.paused and not bot:
		pause_battle()


# --- Testing: -- --bot --fight=1 --land=2 --shots=folder ---------------------

func _test_options() -> void:
	for a in OS.get_cmdline_user_args():
		if a == "--bot":
			bot = true
		if a.begins_with("--land="):
			practice.land = int(a.trim_prefix("--land="))
		if a.begins_with("--fight="):
			practice.size = int(a.trim_prefix("--fight="))
			start_practice.call_deferred()
		if a.begins_with("--shots="):
			_shots(a.trim_prefix("--shots="))


func _shots(folder: String) -> void:
	for i in 14:
		RenderingServer.render_loop_enabled = false
		var from := Time.get_ticks_usec()
		for n in 50:
			await get_tree().process_frame
		var each := (Time.get_ticks_usec() - from) / 50000.0
		RenderingServer.render_loop_enabled = true
		for n in 3:
			await RenderingServer.frame_post_draw
		print("game logic %.1f ms a frame, %d draw calls, %d triangles" % [each, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
		get_viewport().get_texture().get_image().save_png("%s/%02d.png" % [folder, i])
	get_tree().quit()
