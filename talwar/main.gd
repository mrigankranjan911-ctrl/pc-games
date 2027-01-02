extends Node
## Title, character creator, settings, saves, music, and the switch between the campaign and a battle.

const SAVE := "user://campaign.sav"
const SETTINGS := ["easy_block", "warnings", "sensitivity", "volume", "music", "grass", "quality", "janta", "pace", "speedo", "hints"]
const PRACTICE_KIT := [
	["Sword and shield", {weapon = "talwar", side = "mace", shield = "steel", coat = "mail", hat = "rajput", head = "m1"}],
	["Sword only", {weapon = "talwar", coat = "jama", hat = "rajput", head = "m1"}],
	["Spear", {weapon = "spear", side = "talwar", coat = "padded", hat = "rajput", head = "m1"}],
	["Bow", {weapon = "bow", side = "talwar", coat = "jama", hat = "rajput", head = "m1"}],
	["Horse and sword", {weapon = "talwar", side = "spear", shield = "hide", coat = "mail", hat = "rajput", head = "m1", horse = "marwari"}],
	["Horse and bow", {weapon = "turkbow", side = "talwar", coat = "padded", hat = "rajput", head = "m1", horse = "marwari"}],
	["Matchlock", {weapon = "toradar", side = "talwar", coat = "padded", hat = "rajput", head = "m1"}],
	["Firangi musket", {weapon = "musket", side = "rapier", coat = "buff", hat = "hat", head = "m1"}],
	["Horse, sword and pistol", {weapon = "talwar", side = "pistol", coat = "mail", hat = "rajput", head = "m1", horse = "marwari"}],
	["Pike", {weapon = "pike", side = "talwar", coat = "mail", hat = "rajput", head = "m1"}],
]
const PRACTICE_GUNS := ["None", "One each", "Three each"]
## name, skill, share of the harm you take, how long a blow gives itself away, how many swing at you at once, the pause they leave you after a wound
const LEVELS := [["Recruit", 0.15, 0.33, 0.60, 1, 1.3], ["Soldier", 0.36, 0.42, 0.50, 1, 1.4], ["Veteran", 0.78, 0.85, 0.32, 2, 0.4]]
const PACES := [0.70, 0.84, 1.0]
const SIZES := [["1 v 1", 1], ["10 v 10", 10], ["25 v 25", 25]]
const LANDS := ["plains", "desert", "hills", "forest", "delta", "coast", "mountain"]
## [harm to the player, seconds of warning, extra enemy skill]
const WILD := [[0.33, 0.60, -0.12, 1, 1.3], [0.42, 0.50, -0.05, 1, 1.4], [0.90, 0.30, 0.12, 2, 0.4]]
const CONTROLS := "Move: W A S D, and the mouse to look.
Attack: move the mouse to a side, hold the left button to draw back, let go to strike. Up chops down, and down thrusts.
Block: click the right button just before the blow lands. Any side will do, because only the timing counts. If you click too early your arm tires and the blow gets through. If you click at the last moment, he reels and you've a free cut.

With a shield: keep the right button held and it stays up, stopping blows, arrows and even a horse, until it breaks. It covers your front, not your back, so keep turning to face them. You can strike while you hold it, and it comes back up after. A two-handed weapon or a bow leaves no hand for a shield.
Ring: when somebody swings at you a ring closes. Block as it shuts.
Hits: a white cross means you cut him, grey that his armour took most of it, red a head or a kill, and a blue bar that he blocked. A red arc shows where a blow on you came from.
Feint: press block while your sword is drawn back.
Orders: F1 hold here, F2 follow me, F3 charge. Press 2 first to order only the foot, 3 the shooters, 4 the horse, and 1 for everybody again. F4 tells the guns to hold their fire, or to fire.
With a gun: hold the left button to aim, and let go to fire. Then it loads itself while you stand still, and the ring shows how far along it is. Most can't be loaded in the saddle. Rain puts out a match, but not a flint.
Cannon: your crews fire by themselves. Stand behind one and press E to lay it yourself: aim with the mouse, click to fire, and E to leave it.
On a horse: W spurs him on, S reins him in, and Shift holds him to a trot. E gets you down when he's slow, and up again beside any horse without a rider. Q changes weapon.
With a bow: hold the left button to draw, aim with the middle of the screen, and let go. From the saddle you can shoot ahead, to both sides, and back over your left hip. Walk over arrows in the ground, or a fallen archer, to pick them up. Your baggage, under the pennant where you started, has more, and a fresh shield (E).
Cheats: Ctrl+X gives you 10,000 rupees, and Ctrl+H full health.
In a street: E talks, Tab opens the town's menu, Shift runs, and L leaves.
In a siege: stay with the ram or the gate crew until the gate's down, then get inside.
On the map: click to ride. F forages as you go. Drag or use W A S D to look round, and the wheel to zoom. Shift goes faster, Space waits, Esc is the menu."
const HOW := "You start with a handful of men. Fight bandits, help villages, trade and take pay from lords until people know your name.

Renown lets you lead more men and join a kingdom. An oath brings villages. Ask your ruler what he'd have you do: each of the 17 has four tasks, and what you choose changes his kingdom. A gold flag on the map shows where to go.

In every city you can walk through the palace gate to the throne room, and through the inn door to the sarai. Stand near anybody and press E. The sarai has companions, dice and supper for your men.

Your first six battles are the gentlest. After that they mean it. Settings has a slower pace for fights.

There are three ways to a throne. Finish his tasks and be named his heir, take it at night with his own lords, or take a city by storm and call it yours. Every old throne has its own way of making a king.

Mountains and the sea can't be crossed: your men find the passes, roads and fords by themselves, and the quickest way isn't always the shortest. Jungle, hills and sand are slow. Foraging (F) feeds you from the land.

Work you've finished keeps for a year, and a steward pays if the lord's away. The Journal's gold names show on the map. Lords are shown where somebody last saw them, so talk to people of his realm for fresher news.

Love never fades by itself. It falls only when you do something that person can't forgive. Whoever doesn't ride with you lives in your house, which you can buy in any friendly city.

Men eat every day and are paid every week. They like more than one kind of food, and salt. Warband shows what lifts their spirits and what sinks them. Buy where a thing's made (green) and sell where it's wanted (gold).

A king passes laws, picks governors and hears petitions. Rule badly and lords plot, and cities go. With Delhi, Agra, ten more cities and enough friends, you can be crowned Emperor.

Things come in qualities, from rusty and torn to royal: the colour of the name tells you, and so do the numbers. You keep two sets of clothes under You, What you carry. The warrior's garb stops blows, and awe makes your men fight better. The courtier's garb gives charm, which adds to Charisma when you talk to people.

Some thirty things in the land have names of their own. Buy a storyteller a drink in any sarai, and he'll tell you where one is.

Every soldier starts at the bottom of his own people's tree, and you choose the branch. Warband, then Troop trees, shows all ten peoples: what each is famous for, and what they can't do at all. Press any name to see the man. Pikes stop horses, horses ride down guns and bows, guns go through mail, and plain foot with shields beats pikes. Order of battle says who stands where, who comes up later, and who stays behind. Barracks in your own city keeps men on half pay until you want them.

Guns eat powder: a barrel for every eight gunmen in each battle. Any city sells it, and Patna's is cheapest. Cannon are cast in the big cities. In the monsoon, from the middle of June to the end of September, matches go out.

Camp (the button at the top) puts up your tents. Everybody who rides with you is by the fire, and so are the cook and a barber. There's a barber in every sarai too.

Hearts (the button at the top) lists everybody you might win: where they are, how they feel, what they like to hear, and what to do next. Answers they'd love carry two hearts. At 8 they'll meet you alone, for a walk, a boat or a ride. Singers in the sarais teach poems, and each person has a kind they love. At 40 you can ask a family for a marriage. At 60 you can stay the night.

Estate (the button at the top) is what you own and owe. You needn't be a lord to start: Business, in any friendly city, sells you a workshop, lends you money, or loads a caravan of your own, which goes back and forth by itself and shows in gold on the map. More guards mean fewer robberies. Any village will let you farm its taxes for a year.

Trade abroad pays more, takes longer, and doesn't always come home. Look for it under Business: Persia, Turkestan and Tibet by road from any friendly city, and the Gulf, the Red Sea, Malacca and Java from any port. Your goods show in gold until they go over the edge of the map, and come back the same way. Great caravans and foreign ships do the same, and they're rich. Robbing one makes you rich too, and nobody's friend.

Ten cities have a harbour, marked with an anchor. Take passage, or buy a ship, and then sail her yourself or send her trading. Aboard, click a port or open water. Ceylon can only be reached by sea. You're told of a storm the day before, so make for a harbour. From June to September the wind's against you and the storms are worse. Against pirates, give them the guns first if you've powder, and then it's swords on two decks.

Every village and city has a wealth. Yours grow with what you build there, light rents, trade and peace, and shrink with heavy rents, trouble and war. Rich places pay more, send more men and stock better things.

Kings live on money too. Realms (the button at the top) shows what each one earns, spends and has left. A king who can't pay loses soldiers, then lords. He makes peace when he's poor and war when he's rich. You can lend to him in his own city, and if he can't pay you back, you choose what happens to him.\n\nEvery lord wants something: land, money, a war, peace, a post. Lords who want the same thing stand together, and once a month they ask their king for it. Look under His lords, or ask who wants what at his court. You can speak for a faction or against it once a month, and talk an unhappy lord into leaving. He brings his men, and sometimes a city. When you rule, they come to you.

Companions, lovers and lords all remember what you do. Every one of them can say no.

People have heard about your past too. How your vow stands is under You, Your past."
const FOLK := {H = ["brahmins", "rajputs", "kayasths", "khatris", "jats", "herders", "artisans", "weavers", "outside", "forest", "banjaras", "marathas", "nayaks", "hills"],
	M = ["sayyids", "afghans", "turks", "weavers", "artisans", "banjaras", "jats", "rajputs"], S = ["khatris", "jats", "artisans", "outside"], J = ["khatris"], X = ["firangis"]}
const MEN := ["player_m1", "player_m2", "player_m3", "player_m4", "player_m5", "player_m6", "player_m7", "player_m8"]
## The head on the battlefield that goes with each portrait
const HEADS := {player_m1 = "m3", player_m2 = "m1", player_m3 = "m3", player_m4 = "m8", player_m5 = "m1", player_m6 = "m7", player_m7 = "m3", player_m8 = "m5",
	noor_l = "f3", taja = "f1", shin_saw = "f3", zoon = "f3", phoolmati = "f2", vaidehi = "f1", nayantara = "f2", laleh = "f3"}
const FACES := ["noor_l", "taja", "shin_saw", "zoon", "phoolmati", "vaidehi", "nayantara", "laleh"]
## Nyx's paintings: name on the button, faces in battle for a man and a woman, and which of the men's six there are (some went to lords)
const PAINTED := {north = ["Hindustan", "m1", "f1", [3, 5]], punjab = ["Punjab", "m11", "f1", [1, 4, 5, 6]], afghan = ["Afghan", "m3", "f3", [1, 3, 4, 5]], turk = ["Turan and Iran", "m9", "f3", [2, 3, 4, 5, 6]],
	bengal = ["Bengal", "m10", "f4", [1, 2, 3, 5, 6]], forest = ["Forest", "m7", "f2", [1, 2, 3, 4, 6]], deccan = ["Deccan", "m10", "f4", [2, 4, 5, 6]], south = ["South", "m7", "f2", [1, 3, 5, 6]],
	habshi = ["Habshi", "m5", "f2", [1, 2, 3, 4, 5, 6]], firangi = ["Firangi", "m6", "f3", [1, 2, 3, 4, 5, 6]], old = ["Others", "m1", "f1", []]}
const PEOPLES := {jats = "punjab", khatris = "punjab", afghans = "afghan", turks = "turk", sayyids = "turk", marathas = "deccan", forest = "forest", nayaks = "south", hills = "forest", firangis = "firangi", outside = "deccan", weavers = "bengal"}


static func paintings(folk: String, sex: String) -> Array:
	if folk == "old":
		return FACES if sex == "f" else MEN
	return ([1, 2, 3, 4, 5, 6] if sex == "f" else PAINTED[folk][3]).map(func(n): return "p_%s_%d" % [folk, n])


static func battle_head(face: String, sex: String) -> String:
	var p := face.split("_")
	if p.size() == 3 and p[0] == "p" and PAINTED.has(p[1]):
		return PAINTED[p[1]][2 if sex == "f" else 1]
	return HEADS.get(face, "f1" if sex == "f" else "m1")


var easy_block := false
var hints := true         ## hearts on answers
var warnings := true
var sensitivity := 1.0
var volume := 0.8
var music := 0.5
var grass := 1
var quality := 1               ## 0 old renderer, 1 good, 2 best
var janta := false
var pace := 1                  ## how fast fights run, of PACES
var speedo := false            ## show how fast the pictures come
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
var creator: Creator
var practice := {size = 0, level = 1, land = 0, kit = 0, mine = 2, theirs = 1, guns = 0, rain = 0}


func _ready() -> void:
	randomize()
	World.load_data()
	_load_settings()
	Guard.begin()
	if _right_renderer():
		return
	Look.level = quality
	Look.step = Look.first_step()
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
	_fetch()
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
	if FileAccess.file_exists(Guard.newest(SAVE)):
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
	Guard.doing("the title")
	if Guard.fell != "":
		_fell(sc)


## The last game stopped by itself. Say so, and say what's been done about it.
func _fell(on: Control) -> void:
	var box := Kit.panel(Kit.box("panel", 24, Vector4(32, 26, 32, 26), true))
	box.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	box.offset_left = 90
	box.offset_top = -176
	box.offset_bottom = -24
	box.offset_right = 760
	var c := Kit.col(8)
	box.add_child(c)
	var said := "The last game stopped by itself during %s." % Guard.fell
	if Guard.bad > 0 and quality == 1 and not Look.rich():
		said += " I've switched to a simpler way of drawing that's easier on graphics drivers."
	if FileAccess.file_exists(Guard.AUTO):
		said += " Your campaign was saved along the way, so \"Carry on\" picks it up."
	c.add_child(Kit.label(said, 15, Kit.CREAM, null, true))
	var row := HBoxContainer.new()
	c.add_child(row)
	_but(row, "Open the log folder", func(): OS.shell_open(ProjectSettings.globalize_path("user://logs")))
	_but(row, "Never mind", func():
		Guard.fell = ""
		box.queue_free())
	on.add_child(box)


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
	_pick(v, "Fights", ["Slower", "Normal", "Faster"], pace, func(i): pace = i; _save_settings())
	_pick(v, "Picture", ["Fast", "Automatic", "Best"], quality, _set_quality, ["For old computers. The game starts again to change to this", "Watches its own speed and gives up fine detail before it lags", "Needs a proper graphics card"])
	_pick(v, "Hearts on answers", ["Hidden", "Shown"], int(hints), func(i): hints = i == 1; _save_settings(), ["You'll have to read people yourself", "Two hearts on what somebody would love to hear, a cross on what they'd hate"])
	_pick(v, "Show speed", ["Off", "On"], int(speedo), func(i): speedo = i == 1; _save_settings(), ["", "Pictures a second, in the corner of a fight"])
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
	if not Guard.on or "--rendering-method" in args or DisplayServer.get_name() == "headless":
		return false
	if Guard.wants_rich(quality) == Look.rich():
		return false
	_again("gl_compatibility" if Look.rich() else "forward_plus")
	return true


func _again(how: String) -> void:
	Guard.done()
	OS.set_restart_on_exit(true, PackedStringArray(["--rendering-method", how]))
	get_tree().quit()


func _set_quality(i: int) -> void:
	quality = i
	if i > 0:          # you've asked for it, so it gets another chance
		Guard.forgive()
	_save_settings()
	Look.level = i
	if Guard.on and Guard.wants_rich(i) != Look.rich():
		if campaign:
			campaign.w.save(SAVE)
		_again("forward_plus" if i else "gl_compatibility")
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
	_pick(v, "Where", LANDS.map(func(s): return World.cap(s)) + ["Two ships"], practice.land, func(i): practice.land = i)
	_pick(v, "You carry", PRACTICE_KIT.map(func(s): return s[0]), practice.get("kit", 0), func(i): practice.kit = i)
	var peoples := ArmyPages.PEOPLE.map(func(p): return ArmyPages.PEOPLE_NAMES[p])
	_pick(v, "Your men", peoples, practice.mine, func(i): practice.mine = i)
	_pick(v, "Their men", peoples, practice.theirs, func(i): practice.theirs = i)
	_pick(v, "Cannon", PRACTICE_GUNS, practice.guns, func(i): practice.guns = i, ["", "Not in a duel", "Not in a duel"])
	_pick(v, "Weather", ["Dry", "Rain"], practice.rain, func(i): practice.rain = i, ["", "Matchlocks misfire in the rain"])
	_but(v, "Fight", start_practice)
	_but(v, "Back", title)


func start_practice() -> void:
	var n: int = SIZES[practice.size][1]
	var tier: int = practice.level + 1
	var a: Array = []
	var b: Array = []
	var dice := RandomNumberGenerator.new()
	dice.randomize()
	var foes: String = ArmyPages.PEOPLE[practice.theirs]
	if n == 1:
		b.append(Army.man(Army.was(foes, tier) if foes != "turk" else "turkfoot2"))
	else:
		for i in n:
			b.append(Army.man(Army.pick(foes, clampi(tier + dice.randi_range(-1, 1), 0, 5), dice)))
			if i:
				a.append(Army.man(Army.pick(ArmyPages.PEOPLE[practice.mine], dice.randi_range(1, 3), dice)))
	var guns: int = [0, 1, 3][practice.guns] if n > 1 else 0
	var deck: bool = practice.land >= LANDS.size()
	if deck: guns = 0      # they'd go through the deck
	_clear()
	fight({mine = a, theirs = b, rain = practice.rain == 1, cannon = [guns, guns], land = "coast" if deck else LANDS[practice.land], place = "deck" if deck else "", seed = randi() % 9999, title = "Beat him" if n == 1 else "Charge!",
		hero = {hp = 100.0, sword = 3, turban = "c8262c", name = "You", gear = PRACTICE_KIT[practice.get("kit", 0)][1]}, harm = LEVELS[practice.level][2], warning = LEVELS[practice.level][3], at_once = LEVELS[practice.level][4], breather = LEVELS[practice.level][5], colours = [Color("c8262c"), Color("2f6f5a")]}, _practice_over)


func _practice_over(r: Dictionary) -> void:
	_screen("c_return" if r.won else "ravines", 0.5)
	var v := _box("You won" if r.won else "You lost", 560)
	v.add_child(Kit.label("You brought down %d, blocked %d and timed %d of them perfectly, in %d seconds." % [r.kills, r.blocks, r.parries, int(r.time)], 16, Kit.CREAM, null, true))
	_but(v, "Again", start_practice)
	_but(v, "Change the fight", _practice)
	_but(v, "Main menu", title)


# --- A new life --------------------------------------------------------------

func _new_hero() -> void:
	hero = {name = "", sex = "m", age = 23, faith = "H", samaj = "rajputs", home = "delhi", face = MEN[1], wild = 1}
	_creator()


func _creator() -> void:
	_screen("village", 0.55)
	creator = Creator.new().setup(self, hero)
	screen.add_child(creator)


func begin() -> void:
	if creator and is_instance_valid(creator):
		creator._keep_name()
	if hero.name == "":
		hero.name = "Veer" if hero.sex == "m" else "Chandni"
	hero.head = battle_head(hero.face, hero.sex)
	if hero.get("painted", false):
		hero.erase("own")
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
	if not w.restore(Guard.newest(SAVE)) and not w.restore(SAVE):
		_screen("title", 0.5)
		var v := _box("That save won't open", 560)
		v.add_child(Kit.label("It comes from another version of the game, or the file's damaged. Your old file hasn't been touched.", 16, Kit.CREAM, null, true))
		_but(v, "Back", title)
		return
	Guard.fell = ""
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
## A dark page with a line on it, while something big is made ready. False if one's up already.
var covered: CanvasLayer

func cover(words: String, picture := "road") -> bool:
	if covered:
		return false
	covered = CanvasLayer.new()
	covered.layer = 50
	var dark := ColorRect.new()
	dark.color = Color("1c1114")
	dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if ResourceLoader.exists("res://assets/scenes/%s.jpg" % picture):
		var t := TextureRect.new()
		t.texture = load("res://assets/scenes/%s.jpg" % picture)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		t.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		t.modulate = Color(0.62, 0.58, 0.58)
		dark.add_child(t)
	var l := Kit.title(words, 36)
	l.add_theme_constant_override("outline_size", 10)
	l.add_theme_color_override("font_outline_color", Color(0.08, 0.04, 0.03, 0.9))
	l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	dark.add_child(l)
	covered.add_child(dark)
	add_child(covered)
	return true


func uncover() -> void:
	if covered:
		covered.queue_free()
	covered = null


## The big things that every street needs are fetched while the title's up.
const FIRST := ["assets/people/own_m.glb", "assets/people/own_f.glb", "assets/people/m_padded.glb", "assets/people/f_jama.glb", "assets/people/hat_plain.glb", "assets/people/hat_veil.glb", "assets/anims/idle-a.glb"]
const EARLY := ["assets/town/walls_a.webp", "assets/town/walls_n.webp", "assets/town/props_a.webp", "assets/town/props_n.webp", "assets/town/props.glb", "assets/people/cloth.webp", "assets/people/crowd_m.res", "assets/people/crowd_f.res"]
var kept: Array = []
var fetched := false

func _fetch() -> void:
	if DisplayServer.get_name() == "headless" and not "--fetch" in OS.get_cmdline_user_args():
		return
	# Your own face first, for the page where you make it. Then the towns, then everybody and everything in them.
	var all: Array = FIRST + EARLY
	for d in ["people", "anims", "horse", "field"]:
		for f in ResourceLoader.list_directory("res://assets/" + d):
			if not "assets/%s/%s" % [d, f] in all and not f.ends_with("/"):
				all.append("assets/%s/%s" % [d, f])
	for i in range(0, all.size(), 6):
		var few: Array = all.slice(i, i + 6)
		for p in few:
			ResourceLoader.load_threaded_request("res://" + p)
		for p in few:
			while ResourceLoader.load_threaded_get_status("res://" + p) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				await get_tree().process_frame
			if ResourceLoader.load_threaded_get_status("res://" + p) == ResourceLoader.THREAD_LOAD_LOADED:
				kept.append(ResourceLoader.load_threaded_get("res://" + p))
	fetched = true
	if scene == null and (campaign == null or campaign.street == null):
		add_child(Warm.new())


func streets(on: bool) -> void:
	tune.volume_db = linear_to_db(maxf(music, 0.0001)) - (16 if on else 9)


# --- Battles -----------------------------------------------------------------

func fight(spec: Dictionary, then: Callable) -> void:
	var wild: Array = WILD[campaign.w.s.wild if campaign else 1]
	spec.harm = spec.get("harm", wild[0])
	spec.warning = spec.get("warning", wild[1])
	spec.at_once = spec.get("at_once", wild[3])
	spec.breather = spec.get("breather", wild[4])
	spec.skill = wild[2] if campaign else 0.0
	if campaign and campaign.w.s.wild < 2:      # the first six fights are gentler, less so each time
		var green := clampf(1.0 - campaign.w.s.get("fights", 0) / 6.0, 0.0, 1.0)
		spec.harm *= 1.0 - 0.35 * green
		spec.warning += 0.15 * green
		spec.breather += 0.4 * green
		spec.skill -= 0.08 * green
	after = then
	if campaign:
		Guard.save(campaign.w)
	Guard.doing("a battle")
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
	Guard.doing("the end of a battle")
	after.call(r)
	if campaign:
		Guard.save(campaign.w)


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


const CHEAT_MONEY := 10000

## Cheats, asked for by Mrigank. Ctrl+X: money. Ctrl+H: full health, for you and your horse.
func _input(e: InputEvent) -> void:
	if not (e is InputEventKey and e.pressed and not e.echo and e.ctrl_pressed and not e.alt_pressed and e.keycode in [KEY_X, KEY_H]):
		return
	if get_viewport().gui_get_focus_owner() is LineEdit or not (scene or campaign):
		return
	get_viewport().set_input_as_handled()
	var said := ""
	if e.keycode == KEY_X:
		if campaign:
			campaign.w.s.money += CHEAT_MONEY
			said = "%d rupees, from nowhere at all" % CHEAT_MONEY
		else:
			said = "Money is for the campaign"
	else:
		if campaign:
			campaign.w.s.hp = campaign.w.full_hp()
		if scene and scene.battle and scene.battle.player and scene.battle.player.alive():
			var me: Fighter = scene.battle.player
			me.hp = me.max_hp
			if me.horse:
				me.horse.hp = maxf(me.horse.hp, me.horse.kind.hp)
		said = "Good as new"
	if scene:
		scene.hud.say(said, 1.4)
	elif campaign:
		campaign.say(said, true)


func _unhandled_key_input(e: InputEvent) -> void:
	if e.pressed and e.keycode == KEY_ESCAPE and screen and (scene or campaign):
		if scene:
			resume_battle()
		else:
			_clear()
		get_viewport().set_input_as_handled()


func _exit_tree() -> void:
	Depot.clear()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_EXIT_TREE:
		Guard.done()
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
