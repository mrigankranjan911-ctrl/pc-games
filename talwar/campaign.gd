class_name Campaign
extends Control
## The campaign on screen: map, top bar, and a page for each place, meeting and list.

const DAY_SECS := 2.2
var app
var w := World.new()
var map := CampaignMap.new()
var top := HBoxContainer.new()
var foot: Label
var shroud := ColorRect.new()
var host := CenterContainer.new()
var page: PanelContainer
var open := false                 ## a page is showing, so time stands still
var waiting := false
var feed: Array = []
var feed_box := VBoxContainer.new()
var fight := {}                   ## what the present battle is about
var talk_bits: Array = []
var stat_labels := {}
var queue: Array = []
var beat := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	theme = Kit.theme()
	World.load_data()
	talk_bits = _read_talk()
	add_child(map)
	map.w = w
	map.ride.connect(_ride)
	map.centre_now.call_deferred()
	_build_top()
	feed_box.position = Vector2(18, 70)
	feed_box.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(feed_box)
	foot = Kit.label("", 15, Kit.CREAM)
	foot.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	foot.offset_top = -40
	foot.offset_bottom = -14
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	foot.add_theme_constant_override("outline_size", 4)
	foot.add_theme_color_override("font_outline_color", Color(0.08, 0.04, 0.03, 0.9))
	add_child(foot)
	shroud.color = Color(0.05, 0.02, 0.02, 0.45)
	shroud.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(shroud)
	host.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	host.offset_top = 48
	add_child(host)
	close()


func _read_talk() -> Array:
	var out: Array = []
	var f := FileAccess.open("res://data/talk.txt", FileAccess.READ)
	while f and not f.eof_reached():
		var l := f.get_line().strip_edges()
		if l.begins_with("@"):
			out.append({says = "", picks = []})
		elif l.begins_with(":"):
			out[-1].says = l.substr(1).strip_edges()
		elif l.begins_with(">"):
			var p := l.substr(1).split("|")
			out[-1].picks.append([p[0].strip_edges(), p[1].strip_edges()])
	return out


# --- Frame of the screen ---------------------------------------------------

func _build_top() -> void:
	var bar := Kit.panel(Kit.box("chip", 9, Vector4(14, 5, 10, 6)))
	bar.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	bar.offset_left = 8
	bar.offset_right = -8
	bar.offset_top = 6
	bar.add_child(top)
	add_child(bar)
	top.add_theme_constant_override("separation", 6)
	for k in [["date", "play"], ["money", "gold"], ["men", "men"], ["food", "health"], ["renown", "iqbal"], ["morale", "people"]]:
		top.add_child(Kit.icon(k[1], 17))
		var l := Kit.label("", 14, Kit.CREAM, Kit.semi)
		stat_labels[k[0]] = l
		top.add_child(l)
	top.add_child(Kit.gap())
	for b in [["You", _you], ["Warband", _warband], ["Estate", _estate], ["Realms", _kingdoms], ["Hearts", _hearts], ["Journal", _journal], ["Camp", _camp], ["Menu", func(): app.pause_campaign()]]:
		var bt := Kit.button(b[0], b[1])
		bt.add_theme_font_size_override("font_size", 13)
		top.add_child(bt)


func refresh() -> void:
	stat_labels.date.text = World.date(w.s.day)
	stat_labels.money.text = "%d rupees" % w.s.money
	stat_labels.men.text = "%d of %d" % [w.men(), w.max_men()] + (" (%d hurt)" % (w.men() - w.fit_men()) if w.fit_men() < w.men() else "")
	var fd := w.food_days()
	stat_labels.food.text = "%d days%s" % [int(fd), ", foraging" if w.s.get("forage", false) else ""]
	stat_labels.food.add_theme_color_override("font_color", Kit.ROSE if fd < 4 else Kit.CREAM)
	stat_labels.renown.text = "%d renown" % int(w.s.renown)
	stat_labels.morale.text = "spirits %d" % int(w.s.morale)


func _process(dt: float) -> void:
	refresh()
	for f in feed:
		f.left -= dt
		f.label.modulate.a = clampf(f.left, 0, 1)
	for f in feed.filter(func(x): return x.left <= 0):
		f.label.queue_free()
		feed.erase(f)
	foot.visible = street == null
	if street == null:      # the next town goes up while you're on your way, or while you're reading
		Depot.effort(open and Input.get_last_mouse_velocity().length() < 40.0)
		Depot.start(w.s.at if w.s.at != "" else str(w.s.get("goal", "")))
	if open or app.busy() or street:
		return
	if not map.pin.is_empty() and map.pin.at.distance_to(w.s.pos) < 9.0:
		map.pin = {}
	var moving: bool = not w.s.path.is_empty() or w.s.get("hunt", -1) >= 0
	var hold: bool = w.s.get("wait_until", 0.0) > w.s.day
	var fast := 4.0 if Input.is_physical_key_pressed(KEY_SHIFT) else 1.0
	foot.text = "Riding.  Hold Shift to go faster, Space to stop." if moving else ("Waiting.  Space to stop." if waiting or hold else "Click a city, a village or a rider to go there.  Space to wait.")
	if map.hover.has("place"):
		foot.text = _place_tip(map.hover.place)
	elif map.hover.has("band") and not w.party(map.hover.band).is_empty():
		var p := w.party(map.hover.band)
		foot.text = "%s, %d men. %s" % [p.name, p.men, _odds_text(w.power(), w.party_power(p))]
	elif map.hover.is_empty() and not moving and not waiting and not hold:
		var under := Terrain.words((map.get_local_mouse_position() - map.off) / map.zoom, w.s.day)
		if under != "":
			foot.text = "%s.  Click to go there.  Space to wait.  F to %s." % [under, "stop foraging" if w.s.get("forage", false) else "forage"]
	elif moving:
		foot.text = "Sailing, with the wind %s.  Hold Shift to go faster, Space to drop anchor." % ("against you" if Abroad.monsoon(w.s.day) else "behind you") if Abroad.afloat(w) else "Riding through %s.  Hold Shift to go faster, Space to stop." % World.uncap(Terrain.words(w.s.pos, w.s.day))
	if not (moving or waiting or hold):
		return
	var met := w.step(minf(dt, 0.1) / DAY_SECS * fast)
	_digest()
	if not open and met < 0 and Time.get_ticks_msec() - Guard.saved_at > 45000:
		Guard.save(w)
	if met >= 0 and not open:
		meet(met)


var _tip_of: Array = ["", Vector2.INF, 0.0]

func _place_tip(id: String) -> String:
	var at: Vector2 = World.data.cities[id].at if World.data.cities.has(id) else World.data.villages[id].at
	if _tip_of[0] != id or _tip_of[1].distance_to(w.s.pos) > 3.0:      # finding the way isn't free, so once will do
		_tip_of = [id, w.s.pos, w.days_to(at)]
	var days: float = _tip_of[2]
	if days == INF:
		return ("%s isn't a port. Land somewhere and ride." if Abroad.afloat(w) else "%s. There's no way there over land, but ships go from the harbours.") % (World.data.cities[id].name if World.data.cities.has(id) else World.data.villages[id].name)
	if World.data.cities.has(id):
		return "%s, held by %s. About %.1f days away." % [World.data.cities[id].name, w.realm_name(w.s.cities[id].realm), days]
	var v: Dictionary = World.data.villages[id]
	return "%s, a village near %s. About %.1f days away." % [v.name, World.data.cities[v.city].name, days]


func _digest() -> void:
	while not w.news.is_empty():
		var n: Dictionary = w.news.pop_front()
		match n.kind:
			"news": say(n.text, n.get("big", false))
			"arrive", "event", "captive", "left", "reign", "vow", "suitor": queue.append(n)
	if not open and not queue.is_empty():
		var n: Dictionary = queue.pop_front()
		match n.kind:
			"arrive":
				waiting = false
				if World.data.cities.has(n.at):
					city(n.at)
				else:
					village(n.at)
			"event": event(n.event)
			"captive": captive(n.id)
			"reign": ReignPages.told(self, n.what)
			"suitor": House.suitor(self, n.id)
			"vow":
				var o := Story.find(n.tag)
				var box := _page({vow_kept = "A vow kept", vow_broken = "A vow broken"}.get(n.what, "Close now"), _my_face(), Story.vow_says(n.tag, n.what))
				_note(box, "You swore %s." % (o.title[0].to_lower() + o.title.substr(1)) + {vow_kept = " Two skill points, and a name.", vow_broken = " The men have heard."}.get(n.what, ""))
				_act(box, "Go on", close)
			"left":
				var c: Dictionary = World.data.comps[n.id]
				var box := _page(c.name, _face(c), "%s has packed, and is standing by the road.\n\n\"%s\"" % [c.name, w.voice(n.id, "farewell") if w.voice(n.id, "farewell") != "" else "I said that I'd ride with you. I didn't say that I'd watch."])
				_act(box, "Let them go", close)


func say(text: String, big := false) -> void:
	var l := Kit.label(text, 16 if big else 14, Kit.GOLD if big else Kit.CREAM, Kit.semi if big else Kit.body)
	l.add_theme_constant_override("outline_size", 4)
	l.add_theme_color_override("font_outline_color", Color(0.08, 0.04, 0.03, 0.9))
	l.mouse_filter = MOUSE_FILTER_IGNORE
	feed_box.add_child(l)
	feed.append({label = l, left = 11.0 if big else 7.0})
	if feed.size() > 9:
		feed[0].left = minf(feed[0].left, 0.3)


func _unhandled_key_input(e: InputEvent) -> void:
	if app.busy() or not e.pressed or e.echo or (street and not open):
		return
	if e.keycode == KEY_ESCAPE:
		if open and street:
			close()
		elif open and w.s.at == "" and fight.is_empty():
			close()
		elif not open:
			app.pause_campaign()
		get_viewport().set_input_as_handled()
	elif e.keycode == KEY_F and not open and w.s.at == "" and not Abroad.afloat(w):
		w.s.forage = not w.s.get("forage", false)
		say("The men spread out to look for food. You're a third slower. The land here gives about %d in 100 of what they eat." % roundi(w.forage_rate() * 100.0) if w.s.forage else "The men fall in again. No more foraging.", true)
	elif e.keycode == KEY_SPACE and not open:
		if not w.s.path.is_empty() or waiting:
			w.s.path = []
			w.s.goal = ""
			w.s.hunt = -1
			waiting = false
		else:
			waiting = true


func _ride(at: Vector2, place: String, band: int) -> void:
	if open:
		return
	waiting = false
	w.s.hunt = band
	if band >= 0:
		var wet: bool = w.party(band).get("sea", false)
		if wet != Abroad.afloat(w) or wet and w.s.afloat.ship == 0:
			w.s.hunt = -1
			say("The captain won't chase anybody. He's been paid to go to %s." % Abroad.name_of(w.s.afloat.to) if wet and Abroad.afloat(w) else ("They're at sea, and you aren't. For that you need a ship of your own." if wet else "They're on land, and you aren't."))
			return
		w.s.at = ""
		w.s.path = [w.party(band).pos]
		return
	if place != "":
		if w.s.at == place:
			w.news.append({kind = "arrive", at = place})
			_digest()
			return
		at = World.data.cities[place].at if World.data.cities.has(place) else World.data.villages[place].at
	w.go(at, place)


func close() -> void:
	open = false
	shroud.hide()
	host.hide()
	fight = {}
	if not queue.is_empty():
		_digest.call_deferred()


# --- Building a page -------------------------------------------------------

func _page(title: String, picture: Control, text := "", wide := 980.0) -> VBoxContainer:
	open = true
	for c in host.get_children():
		host.remove_child(c)
		c.queue_free()
	shroud.show()
	host.show()
	page = Kit.panel(Kit.box("panel", 24, Vector4(32, 26, 32, 26), true))
	page.custom_minimum_size = Vector2(wide, 0)
	host.add_child(page)
	var row := Kit.row(24)
	page.add_child(row)
	if picture:
		var hold := VBoxContainer.new()
		hold.add_child(picture)
		row.add_child(hold)
	var box := Kit.col(9)
	row.add_child(box)
	box.add_child(Kit.title(title, 30))
	if text != "":
		box.add_child(Kit.label(text, 16, Kit.CREAM, null, true))
	return box


func _face(p: Dictionary, wide := 230.0) -> Control:
	var path := ""
	if p.get("pic", "-") not in ["-", ""]:
		path = "women/%s_t.jpg" % p.pic if ResourceLoader.exists("res://assets/women/%s_t.jpg" % p.pic) else "men/%s.jpg" % p.pic
	if path != "" and ResourceLoader.exists("res://assets/" + path):
		return Kit.portrait(path, wide, p.get("sex", "m") == "f")
	return Crest.new().make(p.get("name", "?"), wide)


func _scene(pic: String, wide := 330.0) -> Control:
	var f := Kit.panel(Kit.box("card", 24, Vector4(9, 9, 9, 9)))
	f.add_child(Kit.picture("scenes/%s.jpg" % pic, Vector2(wide, wide * 1.16), true))
	return f


func _act(box: Control, text: String, f: Callable, tip := "", on := true) -> Button:
	var b := Kit.button(text, func():
		app.click()
		f.call(), tip, on)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	box.add_child(b)
	return b


func _flow(box: Control) -> HFlowContainer:
	var h := HFlowContainer.new()
	h.add_theme_constant_override("h_separation", 8)
	h.add_theme_constant_override("v_separation", 8)
	box.add_child(h)
	return h


func _scroll(box: Control, tall: float) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.custom_minimum_size.y = tall
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.size_flags_horizontal = SIZE_EXPAND_FILL
	box.add_child(sc)
	var v := Kit.col(6)
	sc.add_child(v)
	return v


func _note(box: Control, text: String, c := Kit.DIM) -> void:
	box.add_child(Kit.label(text, 14, c, null, true))


func _tell(title: String, picture: Control, text: String, next: Callable, label := "Go on") -> void:
	var box := _page(title, picture, text)
	_act(box, label, next)


func _odds_text(mine: float, his: float) -> String:
	var r := mine / maxf(his, 0.1)
	if r > 2.5: return "You'd walk over them."
	if r > 1.4: return "The odds are with you."
	if r > 0.8: return "It'd be close."
	return "They'd be too strong for you." if r > 0.45 else "It'd be the end of you."


# --- Cities ----------------------------------------------------------------

func city(id: String) -> void:
	var c: Dictionary = World.data.cities[id]
	var st: Dictionary = w.s.cities[id]
	w.s.at = id
	_check_quests(id)
	_digest_quiet()
	if CrownPages.arrive(self, id):
		return
	if w.hostile(st.realm):
		if w.s.camp_at.get("city", "") == id:
			_siege(id)
			return
		var box := _page(c.name, _scene(c.pic), c.text)
		_note(box, "%s holds it with %d men on the walls, and you're an enemy here. %s" % [World.cap(w.realm_name(st.realm)), st.garrison, _odds_text(w.power(), w.storm_power(id, "tree"))], Kit.ROSE)
		_act(box, "Lay siege", func():
			w.s.camp_at = {city = id, days = 0, ready = [], work = "", left = 0}
			_siege(id), "Surround it, build a ram, dig a mine, or wait till they're hungry", w.fit_men() >= 10)
		_act(box, "Storm the gate now, with a felled tree", storm.bind(id, "tree"), "It's quick, and it's the dearest way in", w.fit_men() >= 10)
		_act(box, "Slip in after dark and trade", _sneak.bind(id))
		for x in Abroad.here(w, id):
			_act(box, "Get back aboard %s" % x.name, AbroadPages.vessel.bind(self, x.id, city.bind(id)))
		_act(box, "Ride on", _go_out)
		return
	_city_home(id)


const WORKS := {
	ram = {name = "Build a covered ram", days = 3, cost = 40, tip = "The gate goes faster. The men under it still have to get there", done = "The ram's ready. The men have painted a face on it."},
	guns = {name = "Bring up siege guns", days = 6, cost = 600, tip = "They crack the gate and clear most of the wall", done = "The guns are up. The gate's cracked, and the wall's gone quiet."},
	mine = {name = "Dig a mine under the gate", days = 14, cost = 150, tip = "Slow, and then very quick", done = "The mine's under the gate and packed with powder. The diggers are standing a long way back."},
	friend = {name = "Buy a friend inside", days = 4, cost = 260, tip = "He might open the gate, or he might keep your money", done = "Somebody inside will lift the bar at midnight. He's given his word, and you've given him the rest."},
}

## Sitting outside somebody's walls.
func _siege(id: String) -> void:
	var c: Dictionary = World.data.cities[id]
	var st: Dictionary = w.s.cities[id]
	var k: Dictionary = w.s.camp_at
	var box := _page("The siege of %s" % c.name, _scene("siege_wall"), ["Your tents are up. Theirs is the better view.", "They're singing on the wall tonight. It's meant for you, and it's quite good.", "It's gone quiet inside. A dog was barking last week, and now it isn't.", "A woman lowers a basket from the wall every evening. Your men have begun putting bread in it."][mini(k.days / 6, 3)])
	_note(box, "Day %d. %d men on the walls, %s. You've food for %d days." % [k.days, st.garrison, "fed and cheerful" if k.days < 10 else ("on half rations" if k.days < 20 else "eating the horses"), int(w.food_days())])
	if k.days >= 10:
		if k.get("word_day", -9) != k.days:
			k.word_day = k.days
			k.word = w.siege_line("hunger")
		_note(box, "Word from inside: \"%s\"" % k.word)
	var how: String = w.best_way()
	_note(box, "If you stormed it now: %s" % _odds_text(w.power(), w.storm_power(id, how)), Kit.CREAM)
	if k.work != "":
		_note(box, "%s: %d days to go." % [WORKS[k.work].name, k.left], Kit.GOLD)
	for n in WORKS:
		if n in k.ready:
			_note(box, WORKS[n].done, Kit.GREEN)
		elif k.work == "":
			_act(box, "%s: %d rupees, %d days" % [WORKS[n].name, w.work_cost(n), w.work_days(n)], func():
				w.s.money -= w.work_cost(n)
				k.work = n
				k.left = w.work_days(n)
				_siege(id), WORKS[n].tip + (". Your own cannon make it quicker and cheaper" if n == "guns" and w.s.cannon > 0 else ""), w.s.money >= w.work_cost(n))
	var h := _flow(box)
	_act(h, "Wait a day", _siege_days.bind(id, 1))
	_act(h, "Wait five days", _siege_days.bind(id, 5))
	_act(h, "Call on them to surrender", _parley.bind(id), "Every four days", k.days - k.get("asked", -9) >= 4)
	_act(box, "Storm it: %s" % {tree = "with a felled tree", ram = "with the ram", guns = "behind the guns", mine = "blow the mine and go in", friend = "through the open gate"}[how], storm.bind(id, how), "", w.fit_men() >= 10)
	_act(box, "Lift the siege", func():
		w.s.camp_at = {}
		w.s.morale = maxf(0, w.s.morale - 4)
		_go_out())


func _siege_days(id: String, n: int) -> void:
	for i in n:
		var news_ := w.siege_day(id)
		_digest_quiet()
		if news_ == "":
			continue
		if news_ == "relief":
			var realm: String = w.s.cities[id].realm
			var m := int(clampf(w.men() * w.rng.randf_range(0.5, 1.1), 12, 70))
			fight = {why = "relief", men = m, q = 1.5, city = id}
			var box := _page("Dust on the road", _scene("dacoits", 250), "A column's come to save the city: %d men, with drums. They've seen you, and the people on the wall have seen them." % m)
			_act(box, "Turn and fight", func(): _battle(w.their_line(w.realm_culture(realm), m, 1.5, "The captain of the relief"), "", "Drive them off!"))
			_act(box, "Lift the siege and go", func():
				fight = {}
				w.s.camp_at = {}
				_go_out())
		elif news_ == "yield":
			_tell("A white cloth on the gate", _scene(World.data.cities[id].pic), "The commander comes out on foot, with the keys and his cook. \"Feed them first,\" he says. \"Then we'll talk about who's won.\"", _taken.bind(id))
			w.s.camp_at = {}
			w.s.cities[id].garrison = 20
			w.deed("peace", 1)
		elif news_ == "cheat":
			_tell("Your friend inside", _scene("dacoits", 250), "Your friend inside has sent his thanks, and a very small melon. The bar's still on the gate.", _siege.bind(id))
		else:
			_tell("The works", _scene("ravines", 250), WORKS[news_].done, _siege.bind(id))
		return
	_siege(id)


func _parley(id: String) -> void:
	w.s.camp_at.asked = w.s.camp_at.days
	if w.would_yield(id):
		w.s.camp_at = {}
		_tell("A white cloth on the gate", _scene(World.data.cities[id].pic), "He asks for a day to think. Then he asks for an hour. Then the gate opens, and he's wearing his best coat.", _taken.bind(id))
	else:
		_tell("The commander on the wall", null, ["\"I can't hear you,\" he shouts. \"Come closer.\" You've heard about the ones who came closer.", "He says he'll surrender when the river runs uphill, and that he's sent a man to look.", "\"My mother held this wall in her day,\" he calls down. \"She'd want to know who your people are.\"", "He doesn't answer. Somebody empties a pot.", "\"%s\"" % w.siege_line("insult"), "\"%s\"" % w.siege_line("insult"), "\"%s\"" % w.siege_line("parley")][w.rng.randi() % 7], _siege.bind(id))


func _sneak(id: String) -> void:
	if w.rng.randf() < 0.45 + w.best("talk") * 0.05:
		w.s.sneaking = true
		_market(id)
	else:
		_ambush(int(8 + w.men() * 0.3), 1.8, w.realm_culture(w.s.cities[id].realm), "The gate watch", "A guard remembers your face. Then he remembers the price on it.")


## Back to wherever you were: the street, or the list of things to do.
func _city_home(id: String) -> void:
	if street:
		close()
	else:
		_city_menu(id)


var street: TownScene

## Building a city takes a few seconds, so say what's happening first.
func _walk_in(id: String) -> void:
	if app.cover("You ride in to %s" % (World.data.cities[id].name if World.data.cities.has(id) else World.data.villages[id].name), World.data.cities[id].pic if World.data.cities.has(id) else "road"):
		await get_tree().process_frame
		await get_tree().process_frame
		await Depot.take(id)
		_enter(id)
		await get_tree().process_frame
		await get_tree().process_frame
		app.uncover()


func _enter(id: String) -> void:
	close()
	Guard.save(w)
	Guard.doing("a walk in " + (World.data.cities[id].name if World.data.cities.has(id) else World.data.villages[id].name))
	app.streets(true)
	street = TownScene.new()
	street.app = app
	street.c = self
	street.w = w
	street.id = id
	map.hide()
	app.add_child(street)


func _exit_tree() -> void:
	if street:
		street.queue_free()


func _leave_street() -> void:
	if street:
		street.give_back()
		street.queue_free()
		street = null
		map.show()
		app.streets(false)
		Guard.save(w)
		Guard.doing("the map")


func _city_menu(id: String) -> void:
	var c: Dictionary = World.data.cities[id]
	var st: Dictionary = w.s.cities[id]
	var box := _page(c.name, _scene(c.pic), c.text)
	var home: bool = st.realm == "mine"
	_note(box, ("Yours, with %d men on the walls." % st.garrison) if home else "Held by %s, with %d men on the walls.%s" % [w.realm_name(st.realm), st.garrison, " It's under siege." if st.siege > 0 else ""])
	_note(box, w.rumour(id))
	if street == null:
		_act(box, "Walk the streets", _walk_in.bind(id), "Go in on foot. Everything below is also somewhere in the city")
	var h := _flow(box)
	_act(h, "Market", _market.bind(id))
	_act(h, "Business", EstatePages.business.bind(self, id, _city_home.bind(id)), "Workshops, caravans of your own, loans, and improving the city if it's yours")
	if Abroad.is_port(id):
		_act(h, "Harbour", AbroadPages.harbour.bind(self, id, _city_home.bind(id)), "Take passage, buy a ship, or send one over the edge of the map")
	_act(h, "Armourers, tailors, jewellers and horse dealers", _armoury.bind(id, "weapon"), "Weapons, armour, court clothes, jewels and horses")
	_act(h, "Hire soldiers", _hire.bind(id))
	_act(h, "Powder and guns", ArmyPages.arsenal.bind(self, id), "Barrels of powder, and cannon where they're cast")
	if home:
		_act(h, "Barracks", ArmyPages.quarters.bind(self, id), "Leave men on your walls, or fetch them")
	for l in Legends.here(w, id):
		_act(box, "Ask about %s" % Legends.item(l).name, func(): Legends.visit(self, l)).add_theme_color_override("font_color", Color(Gear.RANK_COLOURS[9]))
	_act(h, "Sarai: who's in town?", _people.bind(id))
	_act(h, "Court", _court.bind(id))
	_act(h, "Your house" if w.s.get("home", "") == id else "Houses for sale", House.page.bind(self, _city_home.bind(id)), "Whoever isn't riding with you lives there" if w.s.get("home", "") == id else "Somewhere for the people you love, that isn't a tent")
	_act(h, "Who's here to court?", Courting.page.bind(self, _city_home.bind(id), id), "Everybody in the city who isn't spoken for, and is near your age")
	_act(h, "Rest until morning", func():
		w.s.path = []
		w.step(1.0)
		_digest_quiet()
		w.s.hp = w.full_hp()
		_city_home(id))
	if home:
		var seat := CrownPages.realm_at(id)
		if seat not in ["", "dara"]:
			_act(box, Crowns.thrones[seat].name, CrownPages.throne.bind(self, seat), "You're its %s" % Crowns.title(w, seat) if seat in Crowns.worn(w) else "What it takes to be crowned here")
		var k := _flow(box)
		_act(k, "Hold court: %d waiting" % w.s.reign.waiting, ReignPages.court.bind(self))
		_act(k, "Rule", ReignPages.rule.bind(self), "Laws, governors and other kings")
	if id == "delhi" and home or w.s.emperor and home:
		_act(box, "The Peacock Throne", _throne)
	if street:
		_act(box, "Back to the street", close)
	_act(box, "Leave", _go_out)


func _digest_quiet() -> void:
	for n in w.news.duplicate():
		if n.kind == "news":
			say(n.text, n.get("big", false))
			w.news.erase(n)


func _go_out() -> void:
	w.s.camp_at = {}
	_leave_street()
	var at: Vector2 = w.s.pos
	for d in [Vector2(0, 9), Vector2(9, 0), Vector2(-9, 0), Vector2(0, -9)]:
		if World.land_code(at + d) != 0:
			w.s.pos = at + d
			break
	w.s.at = ""
	w.s.sneaking = false
	close()


func _market(id: String) -> void:
	var c: Dictionary = World.data.cities[id]
	var box := _page("%s market" % c.name, null, "You're carrying %d of %d loads, and you have %d rupees. One load is what a bullock can carry." % [w.load_now(), w.load_max(), w.s.money])
	_note(box, w.rumour(id))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 26)
	grid.add_theme_constant_override("v_separation", 0)
	_scroll(box, 440).add_child(grid)
	for g in World.data.goods:
		var row := Kit.row(8)
		grid.add_child(row)
		var made: bool = c.makes.has(g)
		var want: bool = c.wants.has(g)
		row.add_child(Icons.of("goods", g, 40))
		var n := Kit.label(World.data.goods[g].name + (" (food)" if int(World.data.goods[g].food) > 0 else ""), 15, Kit.GREEN if made else (Kit.GOLD if want else Kit.CREAM))
		n.custom_minimum_size.x = 150
		n.tooltip_text = "Made here, so it's cheap." if made else ("Wanted here, so it sells well." if want else "")
		n.mouse_filter = MOUSE_FILTER_PASS
		row.add_child(n)
		var have := Kit.label(str(w.s.goods.get(g, 0)) if w.s.goods.get(g, 0) else "", 15, Kit.GOLD, Kit.semi)
		have.custom_minimum_size.x = 26
		have.tooltip_text = "You paid about %d a load." % int(w.s.paid.get(g, 0))
		have.mouse_filter = MOUSE_FILTER_PASS
		row.add_child(have)
		var pb := w.price(id, g, true)
		var ps := w.price(id, g, false)
		var b := Kit.button("Buy %d" % pb, _deal.bind(id, g, true), "Hold Shift to buy five", w.s.money >= pb and w.load_now() < w.load_max())
		b.custom_minimum_size.x = 96
		row.add_child(b)
		var s := Kit.button("Sell %d" % ps, _deal.bind(id, g, false), "Hold Shift to sell five", w.s.goods.get(g, 0) > 0)
		s.custom_minimum_size.x = 96
		row.add_child(s)
	_note(box, "Green is made here. Gold is wanted here.")
	var h := _flow(box)
	_act(h, "Buy a pack bullock for 45 rupees (you have %d)" % w.s.animals, func():
		w.s.money -= 45
		w.s.animals += 1
		_market(id), "Each one carries two loads", w.s.money >= 45)
	_act(h, "Back", _go_out if w.s.get("sneaking", false) else _city_home.bind(id))


func _deal(id: String, g: String, buying: bool) -> void:
	for i in (5 if Input.is_physical_key_pressed(KEY_SHIFT) else 1):
		if buying and w.load_now() >= w.load_max():
			break
		if not (w.buy(id, g) if buying else w.sell(id, g)):
			break
	app.sound("cash")
	_market(id)


func _hire(id: String) -> void:
	ArmyPages.hire(self, id)


func _people(id: String) -> void:
	var box := _page("The sarai in %s" % World.data.cities[id].name, _scene("caravanserai" if id != "burhanpur" else "act_gossip", 260), "Travellers, stables, one good cook, and a great many opinions.")
	var v := _scroll(box, 330)
	var none := true
	for cid in w.s.comps:
		var c: Dictionary = World.data.comps[cid]
		var st: Dictionary = w.s.comps[cid]
		if st.city == id and st.state == "":
			none = false
			_person_row(v, c, "%s, %d. %s." % [c.name, int(c.age), c.job], companion.bind(cid, id))
	if none:
		_note(v, "Nobody you'd want to share a tent with. Other cities have other people.")
	_act(box, "Buy the storyteller a drink (12 rupees)", func(): Legends.ask(self, id, _people.bind(id)), "He knows about things that aren't for sale" if Legends.may_ask(w) else "One a night. He has to walk home", Legends.may_ask(w))
	_act(box, "Learn a poem from the singer (20 rupees)", Courting.learn.bind(self, id, _people.bind(id)), "" if Courting.may_learn(w, id) else "One a day, and you have to be able to pay", Courting.may_learn(w, id))
	_act(box, "Back", _city_home.bind(id))


func _person_row(v: Control, p: Dictionary, text: String, f: Callable) -> void:
	var row := Kit.row(12)
	v.add_child(row)
	row.add_child(_face(p, 58))
	var b := _act(row, text, f)
	b.size_flags_horizontal = SIZE_EXPAND_FILL
	b.size_flags_vertical = SIZE_SHRINK_CENTER


func _skills_text(c: Dictionary) -> String:
	var names := {fight = "fighting", trade = "trade", heal = "healing", scout = "scouting", train = "training", talk = "talking", learn = "learning"}
	var parts: Array = ["fighting %d" % (int(c.fight) / 10)]
	for k in c.skills:
		parts.append("%s %d" % [names[k], c.skills[k]])
	return ", ".join(parts)


func companion(cid: String, at: String) -> void:
	var c: Dictionary = World.data.comps[cid]
	var st: Dictionary = w.s.comps[cid]
	st.met = true
	if _remark(cid, "meet", companion.bind(cid, at)):
		return
	var hello := w.voice(cid, "hello")
	var box := _page(c.name, _face(c), c.text + ("\n\n\"%s\"" % hello if hello != "" else ""))
	_note(box, "%s, %s, aged %d. Good at: %s." % [World.data.samaj[c.samaj].name, World.FAITHS[c.faith], int(c.age), _skills_text(c)])
	_note(box, "Admires %s, and can't stand %s. Gets on badly with %s." % [_deed_name(c.likes), _deed_name(c.hates), World.data.comps[c.clash].name])
	var price := int(c.price)
	if w.with_me().size() >= 8 + w.s.skill.command:
		_note(box, "You've as many companions as you can lead. Command would help.", Kit.ROSE)
	else:
		_act(box, "Ride with me. I'll pay %d rupees now" % price, func():
			w.s.money -= price
			st.state = "with"
			st.since = w.s.day
			app.sound("good")
			w.tell("%s rides with you." % c.name, true)
			_digest_quiet()
			_people(at), "", w.s.money >= price)
	if w.may_court(cid):
		Courting.summary(self, box, cid)
	_act(box, "Sit and talk", _talk.bind(cid, companion.bind(cid, at)), "", w.s.day - st.talk > 2)
	if w.may_court(cid):
		Courting.buttons(self, box, cid, companion.bind(cid, at))
	_act(box, "Back", _people.bind(at))


func _deed_name(d: String) -> String:
	return {battle = "courage in battle", honour = "a kept word", learning = "learning", trade = "a good bargain", justice = "justice", peace = "peace", fame = "a famous name", cruelty = "cruelty", lies = "broken promises", poverty = "an empty purse"}[d]


# --- Talking ---------------------------------------------------------------

func _talk(id: String, back: Callable) -> void:
	var p := w.person(id)
	var st: Dictionary = w.s.kin[id] if w.s.kin.has(id) else w.s.comps[id]
	if w.s.kin.has(id):
		st.visit = w.s.day
	else:
		st.talk = w.s.day
	var t := w.next_talk(id)
	if not t.is_empty():
		_converse(id, t, back)
		return
	if st.get("love", 0) >= 35 and w.may_court(id) and _remark(id, "love", back):
		return
	if (w.s.kin.has(id) or st.state == "with" and st.like >= 35) and _remark(id, "later", back):
		return
	var bit: Dictionary = talk_bits[w.rng.randi() % talk_bits.size()]
	var box := _page(p.name, _face(p), bit.says)
	var picks: Array = bit.picks.duplicate()
	picks.shuffle()
	for k in picks:
		Courting.mark(self, _act(box, k[0], _answered.bind(id, k, back)), 9.0 if k[1] == p.likes else (-8.0 if k[1] == p.hates or k[1] in ["lies", "cruelty"] else 2.0))


## A written conversation: what you say decides what changes, and it's only had once.
func _converse(id: String, t: Dictionary, back: Callable) -> void:
	var p := w.person(id)
	w.s.talked.append(id + "/" + t.moment)
	var box := _page(p.name, _face(p), "\"%s\"" % t.says if not t.says.contains("\"") else t.says)
	for k in t.picks:
		Courting.mark(self, _act(box, k[1], func():
			var st: Dictionary = w.s.kin[id] if w.s.kin.has(id) else w.s.comps[id]
			var was: float = st.get("love", 0.0)
			var more := ""
			var next := back
			for c: String in k[3].split(",", false):
				var a := c.strip_edges().split(" ")
				match a[0]:
					"like", "love":
						var key := "love" if w.s.kin.has(id) else a[0]
						st[key] = clampf(st[key] + w.warmth(float(a[1])), -50, 100)
						if key == "like" and w.may_court(id) and float(a[1]) > 0.0:
							st.love = minf(100, st.love + w.warmth(float(a[1])) * 0.7)
					"learn":
						st.secret = true
						if p.has("secret") and p.secret != "none":
							more = "\n\nYou know something about %s now that not many do. %s." % [p.name.split(" ")[0], p.secret]
					"quest":
						var q := w.promise(a[1], id)
						more = "\n\nYou've promised: %s. %d days." % [q.text[0].to_lower() + q.text.substr(1), int(q.until - w.s.day)]
					"leave":
						if w.s.comps.has(id) and st.state == "with":
							w.leave(id)
					"goto":
						for o in World.data.talks:
							if o.who == id and o.moment == a[1]:
								next = _converse.bind(id, o, back)
					_: w.effects(c)
			_digest_quiet()
			if w.may_court(id):
				more += Courting.moved(w, id, roundi(st.love - was))
			_tell(p.name, _face(p), (k[2] if k[2] != "" else "Nothing more is said.") + more, next)), Courting.in_words(k[3]))


func _answered(id: String, k: Array, back: Callable) -> void:
	var p := w.person(id)
	var st: Dictionary = w.s.kin[id] if w.s.kin.has(id) else w.s.comps[id]
	var key := "love" if w.s.kin.has(id) else "like"
	var n := 2.0
	var says := "%s thinks about it, and nods."
	if k[1] == p.likes:
		n = 9.0
		says = ["%s laughs out loud, and moves over to make room for you.", "%s looks at you properly for the first time.", "\"Say that again,\" says %s. You do. It's still good."][w.rng.randi() % 3]
	elif k[1] == p.hates or k[1] in ["lies", "cruelty"]:
		n = -8.0
		says = "%s gets up. \"Well. It's late.\" It isn't late."
	elif w.rng.randf() < 0.4:
		n = 4.0
		says = "\"Hm,\" says %s. It's a better sort of hm than last time."
	n = w.warmth(n)
	var was: float = st.get("love", 0.0)
	st[key] = clampf(st[key] + n, -50, 100)
	if key == "like" and w.may_court(id) and n > 0:
		st.love = minf(100, st.love + n * 0.7)
	var text: String = says % p.name.split(" ")[0]
	if st[key] > 45 and not st.get("secret", false) and n > 0:
		st.secret = true
		if p.has("secret") and p.secret != "none":
			text += "\n\nLater, when the lamp's low, you're told something. %s." % p.secret
		elif p.has("fear"):
			text += "\n\nLater, when the lamp's low: \"What I'm most afraid of? %s.\"" % World.cap(p.fear)
	if w.may_court(id):
		text += Courting.moved(w, id, roundi(st.love - was))
	_tell(p.name, _face(p), text, back)


# --- Court, lords and families ---------------------------------------------

func _court(id: String) -> void:
	var st: Dictionary = w.s.cities[id]
	var hall := CrownPages.hall(w, id)
	var box := _page("The court of %s" % World.data.cities[id].name, _scene(hall[0], 200), hall[1])
	var v := _scroll(box, 290)
	for l in World.data.lords.values():
		var ls: Dictionary = w.s.lords[l.id]
		var away: bool = ls.party >= 0
		if l.city == id and ls.realm == st.realm and ls.held == "":
			_person_row(v, l, "%s, %s%s" % [l.name, "once the ruler here" if ls.get("retired", false) else {ruler = "ruler", great = "great noble", zamindar = "zamindar"}[l.rank], " (away with his men)" if away else ""], lord.bind(l.id, _court.bind(id)))
			for k in World.data.kin.values():
				if k.house == l.id and w.s.kin[k.id].state in ["", "promised"]:
					_person_row(v, k, "%s, %d. %s of %s" % [k.name, int(k.age), World.cap(k.tie), l.name], kin.bind(k.id, _court.bind(id)))
	for lid in w.s.lords:
		if w.s.lords[lid].held == st.realm:
			_note(v, "In the cells: %s." % w.lord_name(lid))
	Intel.hear(w, st.realm, w.s.pos)
	_act(box, "Where is everybody?", _where.bind(st.realm, _court.bind(id)), "Where the lords of this realm were last seen. The clerks know, more or less")
	_act(box, "Who wants what", FactionPages.court.bind(self, st.realm, _court.bind(id)), "The factions at this court, what they'll ask for, and a word in the king's ear")
	_act(box, "Back", _city_home.bind(id))


func lord(id: String, back: Callable) -> void:
	var l: Dictionary = World.data.lords[id]
	var st: Dictionary = w.s.lords[id]
	st.met = true
	Intel.hear(w, st.realm, w.s.pos)
	if not (st.party >= 0 and w.s.at != "") and _remark(id, "meet", lord.bind(id, back)):
		return
	var line := _greeting(id) if not (st.party >= 0 and w.s.at != "") else ""
	var box := _page(l.name, _face(l), l.text + ("\n\n\"%s\"" % line if line != "" else ""))
	_note(box, "%s%s, aged %d, %s. He leads up to %d men, and he thinks %s of you." % [{ruler = "Ruler", great = "Great noble", zamindar = "Zamindar"}[l.rank], " of " + w.realm_name(st.realm) if w.realm_name(st.realm) != w.lord_name(id) else "", int(l.age), World.FAITHS[l.faith], int(l.men), _rel_text(st.rel)])
	if st.party >= 0 and w.s.at != "":
		_note(box, "He's out with his men, so you're talking to his steward. Last news of him: %s." % Intel.where(w, id)[1])
		for q in w.s.quests.duplicate():
			if q.get("lord", "") == id and q.get("done", false):
				_act(box, "Tell him it's done: %s" % q.text, _paid.bind(q, back), "The steward has the money, and the seal")
		_act(box, "Back", back)
		return
	if l.rank != "ruler" and st.held == "" and not st.get("retired", false):
		_note(box, "He wants %s. %s He's %s." % [Factions.WANT[l.wants], Factions.why(w, id, Factions.facts(w, st.realm))[1], Factions.word(st.mood)], Kit.ROSE if st.mood < 38.0 else Kit.CREAM)
	var free: bool = w.s.day - st.visit > 12
	_act(box, "Give him a gift worth %d rupees" % _gift(l), func():
		w.s.money -= _gift(l)
		st.visit = w.s.day
		var n := 6 + w.best("talk")
		if l.wants == "gold": n *= 2
		w.like_lord(id, n)
		_tell(l.name, _face(l), "He turns it over twice, looking for the maker's name. He's pleased, and he's trying not to be.", lord.bind(id, back)), "You can do this once every twelve days" + (". Money's what he likes best, so it counts double" if l.wants == "gold" else ""), free and w.s.money >= _gift(l))
	if not w.s.quests.any(func(q): return q.get("lord", "") == id):
		_act(box, "Is there anything you need done?", _task.bind(id, back), "", st.rel > -20)
	for q in w.s.quests.duplicate():
		if q.get("lord", "") == id and q.get("done", false):
			_act(box, "It's done: %s" % q.text, _paid.bind(q, back))
	var to := Factions.whither(w, id) if l.rank != "ruler" and st.realm != "mine" and st.held == "" and st.realm != w.my_realm() else ""
	if to != "":
		var n := Factions.tempt_odds(w, id)
		_act(box, ("Leave him, and come over to me: %d in 100" % n) if to == "mine" else "Tell him he'd do better with %s: %d in 100" % [w.realm_name(to), n], func():
			st.visit = w.s.day
			var ok := Factions.tempt(w, id)
			_digest_quiet()
			_tell(l.name, _face(l), "He looks at the door, and then he shuts it. \"I've been waiting for somebody to ask,\" he says." if ok else "\"I didn't hear that,\" he says, loudly, for the benefit of the curtain.", back), "Better if he likes you and he's unhappy where he is. He takes his men, and perhaps a city's keys. Once every twelve days", free and n > 0)
	if l.rank == "ruler" and st.realm != "mine" and st.held == "":
		var realm: String = st.realm
		if w.s.serve == realm:
			CrownPages.offer(self, box, realm, back)
		if w.s.own == "" and w.s.serve != realm:
			_act(box, "I'll fight for you, for pay", func():
				w.join(realm, 1)
				_digest_quiet()
				_tell(l.name, _face(l), "He looks at your men, and then at your boots. \"Forty rupees a week, and two for each man. Try not to lose them all in the first month.\"", back), "Weekly pay. His wars become yours", w.s.renown >= 15 and w.s.realms[realm].rel > -30)
		if w.s.serve == realm and w.s.rank == 1:
			_act(box, "Take my oath, and give me land", func():
				w.join(realm, 2)
				_digest_quiet()
				_tell(l.name, _face(l), "You put your hands between his. There's a robe, a horse, and a clerk with a paper. A village somewhere has a new master, and it hasn't been told.", back), "Needs 120 renown", w.s.renown >= 120)
		if w.s.serve == realm:
			_act(box, "I'm leaving your service", func():
				w.s.serve = ""
				w.s.rank = 0
				w.s.fiefs.clear()
				w.like_realm(realm, -20)
				w.deed("honour", -2)
				back.call())
		if w.s.own != "" and w.at_war("mine", realm):
			_act(box, "Offer peace for 600 rupees", func():
				w.s.money -= 600
				w.s.wars.erase(World.pair("mine", realm))
				w.s.truce[World.pair("mine", realm)] = w.s.day + 120
				w.deed("peace", 3)
				_tell(l.name, _face(l), "He signs with his left hand, so that he can say it was a mistake.", back), "", w.s.money >= 600)
	_act(box, "Back", back)


func _gift(l: Dictionary) -> int:
	return {ruler = 250, great = 120, zamindar = 50}[l.rank]


func _rel_text(r: float) -> String:
	if r >= 50: return "the world"
	if r >= 20: return "well"
	if r > -10: return "nothing much"
	return "badly" if r > -50 else "about you a good deal, and none of it kind"


func _task(id: String, back: Callable) -> void:
	var l: Dictionary = World.data.lords[id]
	var pick := w.rng.randi() % 3
	var q := {}
	var text := ""
	if pick == 0:
		var near: Array = World.data.villages.values().filter(func(v): return v.city == l.city)
		var v: Dictionary = near[w.rng.randi() % near.size()]
		var gang := w.new_party("bandits", v.at + Vector2(14, 8), int(8 + w.s.renown / 12.0 + w.rng.randi() % 6), 1.2)
		gang.home = v.at
		gang.name = "The gang near %s" % v.name
		q = {kind = "bandits", lord = id, gang = gang.id, pos = v.at, until = w.s.day + 120, text = "Clear the gang near %s for %s" % [v.name, l.name], pay = 120 + int(w.s.renown)}
		text = "\"There's a gang near %s. They've stopped my rents twice, and the second time they gave me a receipt. I don't mind how long it takes you.\"" % v.name
	elif pick == 1:
		var others: Array = World.data.lords.values().filter(func(o): return o.id != id and w.s.lords[o.id].realm == w.s.lords[id].realm and o.city != l.city)
		if others.is_empty():
			others = World.data.lords.values().filter(func(o): return o.id != id and o.rank != "ruler")
		var o: Dictionary = others[w.rng.randi() % others.size()]
		q = {kind = "letter", lord = id, to = o.city, until = w.s.day + 150, pos = World.data.cities[o.city].at, text = "Take a letter from %s to %s" % [l.name, World.data.cities[o.city].name], pay = 70 + int(w.s.pos.distance_to(World.data.cities[o.city].at) / 3.0)}
		text = "\"Take this to %s, in %s. It's sealed. I'll know.\"" % [o.name, World.data.cities[o.city].name]
	else:
		var g: String = World.data.cities[l.city].wants.keys()[w.rng.randi() % World.data.cities[l.city].wants.size()]
		var n := 3 + w.rng.randi() % 3
		q = {kind = "goods", lord = id, good = g, n = n, until = w.s.day + 180, pos = World.data.cities[l.city].at, text = "Bring %d loads of %s to %s in %s" % [n, World.data.goods[g].name.to_lower(), l.name, World.data.cities[l.city].name], pay = int(n * float(World.data.goods[g].price) * 1.9)}
		text = "\"Can you find me %d loads of %s? I've a wedding, an army and a mother-in-law, and they all want it.\"" % [n, World.data.goods[g].name.to_lower()]
	var box := _page(l.name, _face(l), text)
	_note(box, "He'll pay %d rupees." % q.pay)
	_act(box, "I'll do it", func():
		w.s.quests.append(q)
		back.call())
	_act(box, "Not this time", back)


func _check_quests(place: String) -> void:
	for q in w.s.quests.duplicate():
		if q.kind == "letter" and q.to == place:
			w.s.quests.erase(q)
			w.s.money += q.pay
			w.like_lord(q.lord, 8)
			w.add_renown(3)
			w.add_xp(25)
			w.deed("honour", 1)
			w.tell("Letter delivered. You're paid %d rupees." % q.pay, true)
		elif q.kind == "goods" and q.has("lord") and World.data.lords[q.lord].city == place and w.s.goods.get(q.good, 0) >= q.n:
			w.effects("goods %s -%d" % [q.good, q.n])
			w.finished(q)
	_check_promises(place)


## Promises to your own people are settled as soon as you can.
func _check_promises(place: String) -> void:
	for q in w.s.quests.duplicate():
		if q.has("promise") and w.promise_met(q, place):
			w.tell("%s: %s" % [w.person(q.who).name.split(" ")[0], w.promise_kept(q)], true)
			app.sound("good")


func _paid(q: Dictionary, back: Callable) -> void:
	w.s.quests.erase(q)
	w.s.money += q.pay
	w.like_lord(q.lord, 12)
	w.like_realm(w.s.lords[q.lord].realm, 4)
	w.add_renown(5)
	w.add_xp(40)
	w.deed("honour", 1)
	app.sound("cash")
	_tell(World.data.lords[q.lord].name, _face(World.data.lords[q.lord]), "He counts out %d rupees himself, which is an honour, and does it slowly, which isn't." % q.pay, back)


func kin(id: String, back: Callable) -> void:
	var k: Dictionary = World.data.kin[id]
	var st: Dictionary = w.s.kin[id]
	st.met = true
	if _remark(id, "meet", kin.bind(id, back)):
		return
	var l: Dictionary = World.data.lords[k.house]
	var box := _page(k.name, _face(k), k.text)
	_note(box, "%s, %s, aged %d, %s of %s. Wants %s. Admires %s." % [World.data.samaj[k.samaj].name, World.FAITHS[k.faith], int(k.age), k.tie, l.name, k.want, _deed_name(k.likes)])
	var her := "She" if k.sex == "f" else "He"
	var courting: bool = w.may_court(id) and st.state in ["", "promised"]
	if courting:
		Courting.summary(self, box, id)
	_act(box, "Sit and talk", _talk.bind(id, kin.bind(id, back)), "Once every three days", w.s.day - st.visit >= Courting.TALK_EVERY and w.s.lords[k.house].rel > -50)
	if courting:
		if w.s.lords[k.house].rel > -50:
			Courting.buttons(self, box, id, kin.bind(id, back))
		else:
			_note(box, "%s has told the guards about you. You'd have to make peace with him first." % l.name, Kit.ROSE)
		var bar := w.marriage_bar(id)
		var view := w.family_view(id)
		var cost := w.dowry(id)
		if st.love >= 40:
			_note(box, "The family will agree at 50. You're at %d." % int(view.sum))
			_act(box, "Ask the family for this marriage (%d rupees in gifts)" % cost, _ask_family.bind(id, back), _why_text(view, bar), bar == "" and view.sum >= 50 and w.s.money >= cost)
		if st.love >= 70 and bar == "" and view.sum < 50:
			_act(box, "Run away together", func():
				w.wed(id, false)
				_digest_quiet()
				_tell(k.name, _scene("wedding", 260), "Two horses, one lamp, and a priest who's been paid to be asleep and then paid again to wake up. %s doesn't look back once. You do, twice." % k.name.split(" ")[0], back), "Her family won't forgive it" if k.sex == "f" else "His family won't forgive it")
		if st.love >= 40 and not app.janta:
			var need := w.lover_needs(id)
			_act(box, "Come and live with me, without a wedding", _ask_lover.bind(id, back), "%s'd have to love you very deeply, and the family will take offence" % her if not w.s.emperor else "You're the Emperor. The family will call it an honour", true if need else false)
		if bar != "" and st.love >= 40:
			_note(box, bar, Kit.ROSE)
	_act(box, "Back", back)


func _why_text(view: Dictionary, bar: String) -> String:
	if bar != "":
		return bar
	return "\n".join(view.why.map(func(x): return "%+d  %s" % [int(x[1]), x[0]]))


func _heart(v: float) -> Control:
	var r := Kit.row(8)
	r.add_child(Kit.label("Love", 14, Kit.DIM))
	r.add_child(Kit.bar(maxf(v, 0), 220, Kit.ROSE, 9))
	return r


func _ask_family(id: String, back: Callable) -> void:
	var k: Dictionary = World.data.kin[id]
	w.wed(id, true)
	app.sound("love")
	_digest_quiet()
	_tell("A wedding", _scene({M = "wedding_muslim", X = "wedding_church"}.get(w.s.me.faith, "wedding_hindu"), 300), "Three days, four hundred guests, one elephant with opinions. %s leans over while the priest's looking for his place. \"%s,\" you're told, \"and don't you forget it.\"\n\n%s will ride with you now." % [k.name, World.cap(k.want), k.name.split(" ")[0]], back)


func _ask_lover(id: String, back: Callable) -> void:
	var p := w.person(id)
	var n: String = p.name.split(" ")[0]
	if w.heart(id) < w.lover_needs(id):
		var st: Dictionary = w.s.kin[id] if w.s.kin.has(id) else w.s.comps[id]
		st.love -= 6
		_tell(p.name, _face(p), "\"No,\" says %s, not unkindly. \"I like you. I don't like you more than I like being able to go home.\"" % n, back)
		return
	w.take_lover(id)
	app.sound("love")
	_digest_quiet()
	_tell(p.name, _face(p), "%s is quiet for a long time.\n\n\"Yes,\" you're told. \"Not because you asked. I'd decided on Tuesday.\"" % n, back)


# --- Villages --------------------------------------------------------------

func village(id: String) -> void:
	w.s.at = id
	if CrownPages.arrive(self, id):
		return
	if street and w.s.at == id:
		close()
	else:
		village_menu(id)


func village_menu(id: String) -> void:
	var v: Dictionary = World.data.villages[id]
	var st: Dictionary = w.s.villages[id]
	w.s.at = id
	var realm: String = w.s.cities[v.city].realm
	var burnt: bool = w.s.day - st.burnt < 60
	var pic: String = "famine" if burnt else {delta = "river", coast = "hooghly", mountain = "village_hills", hills = "village_hills", desert = "village_desert", plains = "village_plains"}.get(World.data.cities[v.city].land, "village")
	var box := _page(v.name, _scene(pic), v.text if not burnt else "There's a dog, two walls and a smell of wet ash. It'll be a village again. It isn't one now.")
	_note(box, "%s. Headman: %s. %s They think %s of you.%s" % [World.data.samaj[v.samaj].name, v.head, "It makes %s." % World.data.goods[v.makes].name.to_lower(), _rel_text(st.rel), " This village is yours." if id in w.s.fiefs else ""])
	if burnt:
		_act(box, "Leave them grain (2 loads)", func():
			w.effects("goods grain -2")
			st.burnt -= 25
			st.rel += 15
			w.deed("justice", 2)
			village_menu(id), "", w.s.goods.get("grain", 0) >= 2)
		_act(box, "Ride on", _go_out)
		return
	if street == null:
		_act(box, "Walk into the village", _walk_in.bind(id))
	EstatePages.village_buttons(self, box, id)
	if st.trouble != "none":
		_note(box, World.TROUBLE[st.trouble], Kit.ROSE)
		_act(box, "Help them", _trouble.bind(id))
	var tale := w.tale(id)
	if not tale.is_empty() and st.rel > -40:
		_act(box, "%s wants a word" % v.head if st.tale.step == 0 else "See how %s's business went" % v.head, _tale.bind(id, tale), "This village has a story of its own, in three meetings")
	var cul := "forest" if v.samaj == "forest" else w.realm_culture(realm)
	var cost := w.cost_of(Army.first(cul))
	var n: int = maxi(0, st.men + (2 if w.good("jats") else (-2 if w.bitter("jats") else 0)) + (clampi(w.awe_worn().n / 3, 0, 4) if w.in_armour() and st.men > 0 else 0))
	_act(box, "Take on young men: %d willing, %d rupees each" % [n, cost], func():
		var take := mini(mini(n, w.s.money / cost), w.max_men() - w.men())
		w.add_men(cul, 0, take)
		w.s.money -= take * cost
		st.men -= take
		say("%d men join you." % take)
		village_menu(id), "", n > 0 and w.s.money >= cost and w.men() < w.max_men() and st.rel > -30)
	var g: String = v.makes
	var p := roundi(float(World.data.goods[g].price) * 0.66)
	_act(box, "Buy %s straight from them, %d rupees a load" % [World.data.goods[g].name.to_lower(), p], func():
		w.s.money -= p
		w.s.goods[g] = w.s.goods.get(g, 0) + 1
		w.s.paid[g] = p
		st.sold = [w.s.day, st.get("sold", [0, 0])[1] + 1 if w.s.day - st.get("sold", [-99, 0])[0] < 12 else 1]
		village_menu(id), "Cheaper than any market, but they only have a few loads", w.s.money >= p and w.load_now() < w.load_max() and (w.s.day - st.get("sold", [-99, 0])[0] > 12 or st.sold[1] < 3))
	_act(box, "Buy food: grain at 11 rupees a load", func():
		w.s.money -= 11
		w.s.goods.grain = w.s.goods.get("grain", 0) + 1
		village_menu(id), "", w.s.money >= 11 and w.load_now() < w.load_max())
	_act(box, "Burn it and take everything", _burn.bind(id), "They'll fight. Decent people will hear about it")
	if street:
		_act(box, "Back to the village", close)
	_act(box, "Ride on", _go_out)


## A village's own story: what you say now is there the next time you come.
func _tale(id: String, t: Dictionary) -> void:
	var v: Dictionary = World.data.villages[id]
	var box := _page(v.name, _scene("village", 280), w.sexed(t.text))
	for o in t.options:
		_act(box, w.sexed(o.text), func():
			w.tale_told(id, o.does)
			_digest_quiet()
			_tell(v.name, _scene("village", 280), w.sexed(o.after), village_menu.bind(id)))


## What a lord says when you come in, going by how things are between you.
func _greeting(id: String) -> String:
	var st: Dictionary = w.s.lords[id]
	var pick := "hello"
	if w.s.emperor:
		pick = "emperor"
	elif st.rel <= -20:
		pick = "foe"
	elif w.s.wars.keys().any(func(k): return str(st.realm) in str(k)) and int(w.s.day) % 3 == 0:
		pick = "war"
	elif st.get("heard", false):
		pick = "friend" if st.rel >= 40 and int(w.s.day) % 2 == 0 else ["boast", "gossip"][int(w.s.day / 4.0) % 2]
	var seen: Array = World.data.clothes.get("court" if w.dressed() == "war" else w.dressed(), {}).get("lord", [])
	if st.get("heard", false) and pick in ["boast", "gossip"] and int(w.s.day) % 5 == 0 and not seen.is_empty():
		return seen[absi(hash(id) + int(w.s.day)) % seen.size()]
	st.heard = true
	return w.voice(id, pick)


func _trouble(id: String) -> void:
	var v: Dictionary = World.data.villages[id]
	var st: Dictionary = w.s.villages[id]
	var box := _page(v.name, _scene({tiger = "tiger", bandits = "dacoits", pirates = "pirates", flood = "flood", sick = "hakim", tax = "accounts", drought = "famine"}.get(st.trouble, "village")), World.TROUBLE[st.trouble])
	match st.trouble:
		"bandits", "pirates":
			var n := int(7 + minf(w.s.renown / 10.0, 26) + w.rng.randi() % 5)
			_note(box, "%s says that there are about %d of them. %s" % [v.head, n, _odds_text(w.power(), n * 1.25)])
			_act(box, "Go after them", func():
				fight = {why = "village", village = id, men = n, q = 1.25}
				_battle(w.their_line("hindustani", n, 1.25, "Their chief"), "village", "Clear them out!"))
		"tiger":
			_act(box, "Hunt it on foot", func():
				if w.rng.randf() < 0.5 + w.best("scout") * 0.05 + w.s.skill.sword * 0.03:
					_helped(id, "It comes out of the cane very fast, and it looks at you as if you owe it something. Afterwards your hands shake for an hour. The children want to touch your sleeve.", 10, "battle")
				else:
					w.s.hp = 30.0
					w.lose_men(2)
					_tell(v.name, _scene("tiger"), "It was behind you. Two men are dead, and you've got a shoulder that'll tell you when it's going to rain.", village.bind(id)))
		"tax":
			_act(box, "Have a quiet word with the collector", func():
				if w.rng.randf() < 0.35 + w.best("talk") * 0.07:
					_helped(id, "You talk about roads, weather, and how easily a man can fall off one in the other. He finds a mistake in his sums.", 6, "justice")
				else:
					w.like_realm(w.s.cities[v.city].realm, -6)
					_tell(v.name, _scene("accounts"), "He writes down everything you say, and then he reads it back to you. It sounds worse.", village.bind(id)))
			_act(box, "Pay it for them (90 rupees)", func():
				w.s.money -= 90
				_helped(id, "The headman says nothing at all, and sends his daughter's wedding sweets out to your men.", 5, "justice"), "", w.s.money >= 90)
			_act(box, "Throw him in the pond", func():
				w.like_realm(w.s.cities[v.city].realm, -14)
				w.stand("kayasths", -4)
				w.stand("jats", 5)
				_helped(id, "He can't swim. It's a shallow pond. It takes him some time to find that out.", 6, "justice"))
		"debt":
			_act(box, "Go through the moneylender's book with him", func():
				if w.rng.randf() < 0.3 + w.best("trade") * 0.08:
					_helped(id, "On page nine he's charged interest on the interest on a goat. By page twelve he's offered to close the account.", 5, "learning")
				else:
					_tell(v.name, _scene("mint"), "It's all in order. That's the worst thing about it.", village.bind(id)))
			_act(box, "Buy the debt (130 rupees)", func():
				w.s.money -= 130
				w.stand("khatris", 2)
				_helped(id, "You burn the paper in the square. People watch it as if it were a puppet show.", 9, "justice"), "", w.s.money >= 130)
		"feud":
			_act(box, "Sit both families down", func():
				if w.rng.randf() < 0.35 + w.best("talk") * 0.07:
					_helped(id, "It's about a buffalo. It was always about a buffalo. The buffalo died in 1641.", 6, "peace")
				else:
					w.lose_men(1)
					_tell(v.name, _scene("chowk"), "Somebody brings up the buffalo. You lose a man getting everybody out of the room.", village.bind(id)))
		"drought", "flood":
			_act(box, "Give them four loads of grain or rice", func():
				var left := 4
				for g in ["grain", "rice"]:
					var n := mini(left, w.s.goods.get(g, 0))
					w.effects("goods %s -%d" % [g, n])
					left -= n
				_helped(id, "They take it without a word, and line up without being told. An old woman's counting the children, twice.", 8, "justice"), "You have %d" % (w.s.goods.get("grain", 0) + w.s.goods.get("rice", 0)), w.s.goods.get("grain", 0) + w.s.goods.get("rice", 0) >= 4)
		"sick":
			_act(box, "Stay four days and nurse them", func():
				for i in 4:
					w.step(1.0)
				_digest_quiet()
				if w.rng.randf() < 0.25 + w.best("heal") * 0.08:
					_helped(id, "It was the well. You dig another, on the other side of the shrine, and on the fourth morning somebody asks for breakfast.", 8, "learning")
				else:
					_tell(v.name, _scene("hakim"), "You do what you can. It isn't enough, and they thank you for it, which is hard to listen to.", village.bind(id)), "A good healer helps")
	_act(box, "Not now", village.bind(id))


func _helped(id: String, text: String, renown: float, kind: String) -> void:
	var v: Dictionary = World.data.villages[id]
	var st: Dictionary = w.s.villages[id]
	st.trouble = "none"
	st.rel = mini(100, st.rel + 30)
	st.men += 5
	w.add_renown(renown)
	w.add_xp(35)
	w.deed(kind, 2)
	w.stand(v.samaj, 4)
	w.like_realm(w.s.cities[v.city].realm, 2)
	app.sound("good")
	_digest_quiet()
	_tell(v.name, _scene("village"), text, village.bind(id))


func _burn(id: String) -> void:
	fight = {why = "burn", village = id, men = 14, q = 0.9}
	_battle(w.their_line("hindustani", 14, 0.9, World.data.villages[id].head), "village", "They're only farmers")


# --- Meetings on the road --------------------------------------------------

func meet(pid: int) -> void:
	var p := w.party(pid)
	w.s.hunt = -1
	w.s.path = []
	if p.is_empty():
		return
	if p.lord != "" and w.hostile(p.realm) and not p.lord + "/foe" in w.s.get_or_add("remarks", []) and _taunt(p, pid):
		return
	var foe: bool = p.kind == "bandits" or p.kind == "lord" and w.hostile(p.realm)
	var l: Dictionary = World.data.lords.get(p.lord, {})
	var sea: bool = p.get("sea", false)
	var pic := _face(l) if not l.is_empty() else _scene(("pirates" if p.kind == "bandits" else "surat") if sea else ("dacoits" if p.kind == "bandits" else ("e_caravan" if p.has("far") else "road")), 250)
	var text := ""
	match p.kind:
		"bandits" when Crowns.is_column(p): text = "Drums, a flag, and %d men who've seen yours. They're soldiers of %s, a long way inside somebody else's country, and they aren't going to go home because you ask." % [p.men, w.realm_name(p.realm)]
		"bandits" when sea: text = "A low black ship, a lot of oars, and a man in the bow swinging something with hooks on it. \"Good morning,\" he shouts. \"We'd like to buy everything.\""
		"caravan" when sea and not p.has("venture"): text = "She's sitting low in the water, which means that she's full. Her captain's looking at you through a brass tube, and wishing you were further away."
		"caravan" when p.has("far"): text = "Two hundred camels with bells on, and a cook who's been to more countries than you can name. They aren't worried. They've %d guards, and they've met people like you before." % p.men
		"bandits": text = "\"Your money, your bullocks and that nice coat. We'll leave you the boots.\""
		"caravan": text = "Your own drivers. Somebody's holding the goat. \"All well, huzoor. Mostly.\"" if p.has("van") or p.has("venture") else "The guards have closed up round the bullocks. A fat man on a thin horse is smiling at you very hard."
		"lord": text = "\"You're a long way from anywhere that likes you,\" says %s." % p.name if foe else "%s lifts a hand, and his column stops." % p.name
	var box := _page(p.name, pic, text)
	var own: bool = p.has("van") or p.has("venture")
	if not own:
		_note(box, "%d men against your %d. %s" % [p.men, w.fit_men(), _odds_text(w.power(), w.party_power(p))])
		var big: int = w.cannon_for({why = "party", party = pid, men = p.men})[1]
		if big > 0:
			_note(box, "You can see %s behind their line." % ("a cannon" if big == 1 else "%d cannon" % big), Kit.ROSE)
		if w.raining():
			_note(box, "It's raining. Matches will go out, and bowstrings stretch.", Color("8fb0dc"))
		if w.powder_need() > w.s.powder and w.gunners() > 0:
			_note(box, "You haven't enough powder. Some of your gunmen will have to use their swords.", Kit.ROSE)
	if p.kind == "caravan":
		EstatePages.on_road(self, box, p)
	var spec := {why = "party", party = pid, men = p.men, q = p.q}
	if (foe or not own) and sea and not p.get("guns", false) and not Abroad.my_ship(w).is_empty():
		if foe: _act(box, "Give them the guns first", AbroadPages.broadside.bind(self, p), "It takes two barrels of powder, and they'll shoot back", w.s.powder >= 2)
	if foe or p.kind == "caravan" and not own:
		_act(box, "Lead the attack" if foe else "Rob them", func():
			fight = spec
			_battle(w.their_line(w.realm_culture(p.realm) if p.realm != "" else "hindustani", p.men, p.q, p.name if p.lord != "" else ""), "deck" if sea else "", "Board them!" if sea else "Charge!"), "Fight it yourself" + (", on the deck. Nobody rides" if sea else ""))
		_act(box, "Send the men in without you", func():
			fight = spec
			_settle(w.quick_fight(p.men, p.q, true)), "Quicker, and it costs more men", w.fit_men() > 0)
	if p.kind == "lord" and not foe:
		_act(box, "Stop and talk", lord.bind(p.lord, meet.bind(pid)))
	if foe:
		var cost := int(p.men * p.q * 5)
		if not Crowns.is_column(p): _act(box, "Pay them off (%d rupees)" % cost, func():
			w.s.money -= cost
			p.wait = 4.0
			w.add_renown(-2)
			close(), "", w.s.money >= cost and p.kind == "bandits")
		_act(box, "Run", func():
			if w.rng.randf() < 0.45 + w.best("scout") * 0.05:
				p.wait = 2.5
				say("You lose them in the dust.")
				close()
			else:
				w.lose_men(1 + w.men() / 10)
				p.wait = 1.5
				say("They catch the back of your line.", true)
				close())
	else:
		_act(box, "Ride on", func():
			p.wait = 2.0
			close())


## A lord who's come to fight you has heard about you too. Each says it once.
func _taunt(p: Dictionary, pid: int) -> bool:
	for t in Story.talks:
		if t.moment == "foe" and t.tag in w.s.me.get("story", []) and not (t.tag + "/foe") in w.s.remarks:
			w.s.remarks.append_array([t.tag + "/foe", p.lord + "/foe"])
			var l: Dictionary = World.data.lords[p.lord]
			var box := _page(p.name, _face(l), "\"%s\"" % t.says)
			for k in t.picks:
				_act(box, k.text, func():
					w.effects(k.does)
					_digest_quiet()
					_tell(p.name, _face(l), k.after, meet.bind(pid)))
			return true
	return false


func _ambush(n: int, q: float, cul: String, who: String, text: String) -> void:
	var box := _page(who, _scene("dacoits", 250), text)
	_act(box, "Fight", func():
		fight = {why = "ambush", men = n, q = q}
		_battle(w.their_line(cul, n, q), "city", "Cut your way out!"))


func storm(id: String, how := "tree") -> void:
	var st: Dictionary = w.s.cities[id]
	var q := w.wall_quality()
	fight = {why = "storm", city = id, men = st.garrison, q = q, how = how}
	_battle(w.their_line(w.realm_culture(st.realm), st.garrison, q, "The commander"), "city", {tree = "Get that tree to the gate!", ram = "Push the ram!", guns = "The gate's cracked! Push!", mine = "Through the smoke!", friend = "Quietly. Then not quietly."}[how])


# --- Battle ----------------------------------------------------------------

func _battle(foes: Array, place: String, title: String, alone := false) -> void:
	var spec := {
		rain = w.raining(), cannon = w.cannon_for(fight), mine = [] if alone else w.my_line(160), theirs = foes, title = title, land = World.land_at(w.s.pos), place = place, seed = int(w.s.pos.x * 7 + w.s.pos.y * 13),
		colours = [Color("c8262c") if w.my_realm() == "" else w.realm_colour(w.my_realm()), _foe_colour()],
		hero = {sex = w.s.me.sex, gear = _my_gear(true), hp = w.s.hp, full = w.full_hp(), sword = w.s.skill.sword, turban = World.data.samaj[w.s.me.samaj].colour, name = w.s.me.name},
	}
	if fight.why == "storm":
		spec.siege = {city = fight.city, prep = fight.how, cannon = int(w.s.cannon), size = float(World.data.cities[fight.city].people)}
		spec.land = World.data.cities[fight.city].land
	fight.foes = foes
	_leave_street()
	app.fight(spec, _settle)


## What you have on: which is "war" or "court".
func _dressed(which: String) -> Dictionary:
	var g: Dictionary = w.gear().duplicate()
	if which == "court":
		for k in ["side", "shield"]:
			g[k] = ""
		g.merge(w.court(), true)
	g.head = w.s.me.get("head", "f1" if w.s.me.sex == "f" else "m1")
	g.own = w.s.me.get("own", {})
	return g


func _my_gear(armed := false) -> Dictionary:
	var g := _dressed("war" if armed or w.in_armour() else "court")
	if w.s.me.get("bare", false) and not armed:      # in company; it goes back on for a fight
		g.hat = "none"
	return g


func _my_colour() -> String:
	return "c8262c" if w.my_realm() == "" else w.realm_colour(w.my_realm()).to_html(false)


## You, as you look today: your own face in whatever you're wearing, or the painting you picked.
func _my_face(wide := 230.0) -> Control:
	var me: Dictionary = w.s.me
	if me.get("own", {}).is_empty():
		return _face({name = me.name, pic = me.face, sex = me.sex}, wide)
	return Studio.new().setup(Gear.look_of(_my_gear(), me.sex, _my_colour(), 0.3), wide)


func _foe_colour() -> Color:
	match fight.why:
		"party":
			var p := w.party(fight.party)
			return w.realm_colour(p.realm) if p.realm != "" else Color(0.30, 0.25, 0.22)
		"storm": return w.realm_colour(w.s.cities[fight.city].realm)
	return Color(0.30, 0.27, 0.24)


func _settle(r: Dictionary) -> void:
	var f := fight
	if Abroad.afloat(w):
		Abroad.scrape(w, w.rng.randf_range(3, 12))
	if r.has("hp"):
		w.s.hp = clampf(r.hp, 15.0, w.full_hp())
	var toll := w.after_battle(r, f.men, f.q)
	var lines: Array = []
	if toll.powder > 0:
		lines.append("The guns used %d barrels of powder. %s" % [toll.powder, "You've %d left." % w.s.powder if w.s.powder > 0 else "That was the last of it."])
	if r.get("kills", 0) > 0:
		lines.append("You brought down %d yourself, with %d perfect blocks." % [r.kills, r.get("parries", 0)])
	lines.append("%d of your men are dead, and %d are hurt." % [toll.dead, toll.hurt])
	if r.won and f.get("their_cannon", 0) > 0 and w.s.cannon < ArmyPages.MOST_CANNON:
		w.s.cannon += 1
		w.s.powder += 3
		lines.append("They've left a cannon behind, and three barrels to go with it. It's yours now.")
	if not r.comps.is_empty():
		lines.append("Hurt too: %s." % ", ".join(r.comps.map(func(c): return World.data.comps[c].name)))
	var next: Callable = _after_road
	if r.won:
		app.sound("fanfare")
		var found: Array = w.loot(f.get("foes", [])) if f.why != "burn" else []
		if not found.is_empty():
			w.s.bag.append_array(found)
			lines.append("From the field: %s. It's in your bag." % ", ".join(found.map(func(x): return Gear.find(x[0], x[1]).name)))
		match f.why:
			"party":
				var p := w.party(f.party)
				var what := "the column's money chest" if Crowns.is_column(p) else {caravan = "the caravan", bandits = "the gang", lord = "the column"}[p.kind] as String
				if sea_fight(p): what = "the ship"
				if p.has("far"): lines.append("And %s, from a long way off." % World.data.goods[p.good].name.to_lower())
				lines.append("There are %d rupees in %s." % [w.beaten_party(p), what])
			"village":
				_helped(f.village, "%s\n\nThey've killed a goat for you. It's the only goat." % " ".join(lines), 6, "justice")
				fight = {}
				return
			"burn":
				var v: Dictionary = World.data.villages[f.village]
				w.s.villages[f.village].burnt = w.s.day
				w.s.villages[f.village].rel -= 60
				w.s.money += 90
				w.effects("goods %s 2, goods grain 2" % v.makes)
				w.stand(v.samaj, -12)
				w.like_realm(w.s.cities[v.city].realm, -30)
				w.deed("cruelty", 5)
				lines.append("You take ninety rupees, some grain and a cooking pot. Nobody in your line sings that night.")
			"relief":
				next = _siege.bind(f.city)
				lines.append("The people on the wall have stopped singing.")
				w.s.cities[f.city].garrison = maxi(15, int(w.s.cities[f.city].garrison * 0.85))
			"storm":
				w.s.camp_at = {}
				next = _taken.bind(f.city)
				lines.append("The gate's open.")
			"task":
				next = CrownPages.outcome.bind(self, f.realm, CrownPages.after_task.bind(self, f.place))
				lines.append("That's what you were sent for.")
			"duel":
				w.s.get_or_add("duels", []).append(f.realm)
				next = CrownPages.throne.bind(self, f.realm)
				lines.append("There's a silence, and then the whole city's shouting. You're not sure what. You think it's your name.")
			"legend":
				next = Legends.won.bind(self, f.legend, f.way)
			"ambush": lines.append("You're over the wall before the drums start.")
	else:
		app.sound("bad")
		match f.why:
			"legend": Legends.state(w, f.legend).rest = w.s.day + Legends.WAIT
			"party":
				var p := w.party(f.party)
				p.men = maxi(3, r.get("left", int(p.men * 0.6)))
				p.wait = 6.0
			"relief": w.s.camp_at = {}
			"storm":
				w.s.camp_at = {}
				w.s.cities[f.city].garrison = maxi(8, r.get("left", int(f.men * 0.7)))
		if r.get("fled", false):
			lines.append("You got away with what could run.")
			w.s.morale = maxf(0, w.s.morale - 5)
		else:
			if f.why in ["duel", "task", "legend"] and f.men == 1:
				w.s.hp = 25.0
				next = close if f.why == "task" else (_city_home.bind(Legends.all[f.legend].city) if f.why == "legend" else CrownPages.throne.bind(self, f.realm))
				lines.append("He helps you up himself. \"Come back when that's healed,\" he says. He means it kindly, and that's worse.")
			else:
				w.robbed()
				lines.append("They took your purse and most of your stores, and left you for dead. It's becoming a habit of yours not to be.")
	fight = {}
	_digest_quiet()
	_tell("Victory" if r.won else ("You ran" if r.get("fled", false) else "Beaten"), _scene("c_return" if r.won else "ravines", 260), "\n\n".join(lines), next)


func sea_fight(p: Dictionary) -> bool: return p.get("sea", false)


func _after_road() -> void:
	if World.data.cities.has(w.s.at) or World.data.villages.has(w.s.at):
		_go_out()
	else:
		close()


func _taken(id: String) -> void:
	var c: Dictionary = World.data.cities[id]
	var box := _page("%s is yours" % c.name, _scene(c.pic), "The keys are heavier than they look. Everyone in the square's waiting to hear whose name they should shout.")
	_note(box, w.siege_line("yield"))
	_note(box, w.siege_line("mercy"))
	if w.s.own != "":
		w.take_city(id, "mine")
		w.add_renown(30)
		_act(box, "Mine", _city_home.bind(id))
	else:
		if w.s.serve != "":
			_act(box, "The name of %s" % w.realm_name(w.s.serve), func():
				var r: String = w.s.serve
				w.take_city(id, r)
				w.like_realm(r, 30)
				w.add_renown(30)
				w.s.rank = 2
				w.grant_village(r)
				w.s.money += 600
				_digest_quiet()
				_city_home(id), "Land, money and thanks")
		var name_box := LineEdit.new()
		name_box.text = "%s's kingdom" % w.s.me.name
		name_box.max_length = 28
		box.add_child(name_box)
		_act(box, "My own", func():
			w.found(name_box.text if name_box.text.strip_edges() != "" else "Your kingdom", id)
			app.sound("fanfare")
			_digest_quiet()
			_city_home(id), "Found your own kingdom. Everyone will notice")


func captive(id: String) -> void:
	var l: Dictionary = World.data.lords[id]
	var box := _page(l.name, _face(l), "He's standing in the mud, being dignified about it. His sword's on the ground, with the hilt towards you." + ("\n\n\"%s\"" % w.voice(id, "beaten") if w.voice(id, "beaten") != "" else ""))
	var parting := func(line: String):
		if w.voice(id, line) != "":
			_tell(l.name, _face(l), "\"%s\"" % w.voice(id, line), close)
		else:
			close()
	var price := int(l.men) * 7
	_act(box, "Let him go, with his sword", func():
		w.s.lords[id].held = ""
		w.like_lord(id, 30)
		w.deed("honour", 4)
		w.add_renown(6)
		parting.call("mercy"))
	_act(box, "Ask his family for %d rupees" % price, func():
		w.s.lords[id].held = ""
		w.s.money += price
		w.deed("trade", 1)
		parting.call("ransom"))
	_act(box, "Hand him to your king", func():
		w.s.lords[id].held = w.s.serve
		w.like_realm(w.s.serve, 14)
		w.like_lord(id, -25)
		close(), "", w.s.serve != "")
	_act(box, "Keep him", close, "He can't fight you while you hold him. His family will pay in the end")


func event(e: Dictionary) -> void:
	var pics := {k_goa1 = "inquisition", k_cali3 = "sea_fight", k_ahom3 = "river_war", k_maratha3 = "hill_ambush", comet = "comet", holyman = "saint", wedding = "wedding", tigress = "tiger", flood = "flood", singers = "mushaira", exiles = "famine", clerk = "accounts", sutra = "schoolroom", smith = "bazaar", shrine = "bhangarh", sick = "hakim", horse = "horsefair"}
	var p: String = pics.get(e.id, "road")
	if not ResourceLoader.exists("res://assets/scenes/%s.jpg" % p):
		p = "road"
	var box := _page("On the road", _scene(p, 300), w.sexed(e.text))
	for o in e.options:
		_act(box, w.sexed(o.text), func():
			w.effects(o.does)
			_digest_quiet()
			if o.after == "":
				close()
			else:
				_tell("On the road", _scene(p, 300), w.sexed(o.after), close))


# --- Lists -----------------------------------------------------------------

func _warband() -> void:
	if app.busy() or not fight.is_empty(): return
	var box := _page("Your warband", null, "%d men, %d a week in pay. They're %s." % [w.men(), w.wages(), Mood.word(w.s.morale)], 1190)
	var row := Kit.row(22)
	box.add_child(row)
	var left := _scroll(row, 420)
	left.size_flags_stretch_ratio = 1.5
	(left.get_parent() as Control).size_flags_stretch_ratio = 1.7
	left.add_child(Kit.title("Soldiers", 20))
	for t in w.s.troops:
		ArmyPages.troop_row(self, left, t, _warband)
	if w.s.troops.is_empty():
		_note(left, "Nobody. Villages have young men, and cities have old soldiers.")
	var mid := _scroll(row, 420)
	mid.add_child(Kit.title("Companions", 20))
	for id in w.with_me():
		var c: Dictionary = World.data.comps[id]
		var st: Dictionary = w.s.comps[id]
		_person_row(mid, c, "%s, %s%s" % [c.name, c.job.to_lower(), " (hurt, %d days)" % ceili(st.hurt) if st.hurt > 0 else ""], _my_companion.bind(id))
	for id in w.s.kin:
		if w.s.kin[id].state in ["wed", "lover"]:
			_person_row(mid, World.data.kin[id], "%s, your %s" % [World.data.kin[id].name, _tie(id)], _my_love.bind(id))
	if w.with_me().is_empty():
		_note(mid, "Look for companions at the sarai in each city.")
	var right := Kit.col(4)
	right.custom_minimum_size.x = 340
	row.add_child(right)
	_mood_sum(right, 262)
	_act(right, "What does all that mean?", _mood.bind(_warband))
	var f := _flow(box)
	_act(f, "Order of battle", ArmyPages.order.bind(self, _warband), "Who stands where, and who stays behind")
	_act(f, "Troop trees", ArmyPages.trees.bind(self, Army.units[w.s.troops[0].u].c if not w.s.troops.is_empty() else "turk", _warband), "Every soldier of ten peoples, and what each can become")
	if w.s.powder > 0 or w.s.cannon > 0 or w.gunners() > 0:
		f.add_child(Kit.label("%d barrels of powder%s. A battle uses %d" % [w.s.powder, ", %d cannon" % w.s.cannon if w.s.cannon else "", w.powder_need()], 14, Kit.ROSE if w.s.powder < w.powder_need() else Kit.DIM))
	if not camping():
		_act(f, "Make camp and walk round", _camp)
	_act(f, "Your house", House.page.bind(self, _warband), "Who's at home, and where that is")
	_act(f, "Stop foraging" if w.s.get("forage", false) else "Forage as we ride", func():
		w.s.forage = not w.s.get("forage", false)
		_warband(), "A third slower. Here the land gives about %d in 100 of what you eat, or half as much again if you wait. Jungle's best, desert's hopeless. F does this on the map" % roundi(w.forage_rate() * 100.0 / (1.5 if w.s.path.is_empty() else 1.0)))
	_act(f, "Close", _back_home)


## The spirits of the men, added up like a bill.
func _mood_sum(box: Control, tall: float, why := false) -> void:
	var now: float = w.s.morale
	var to := Mood.aim(w)
	var head := Kit.row(10)
	box.add_child(head)
	head.add_child(Kit.title("Spirits %d" % roundi(now), 20))
	var b := Kit.bar(now, 130, Kit.feel(now), 9)
	b.size_flags_vertical = SIZE_SHRINK_CENTER
	head.add_child(b)
	var list := _scroll(box, tall)
	list.add_theme_constant_override("separation", 5 if why else 1)
	for r in Mood.reasons(w):
		var line := Kit.row(8)
		list.add_child(line)
		var n := Kit.label("%+d" % r[1] if r[1] != Mood.START else str(int(r[1])), 15, Kit.CREAM if r[1] == Mood.START else (Kit.GREEN if r[1] > 0 else Kit.ROSE), Kit.semi)
		n.custom_minimum_size.x = 36
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		line.add_child(n)
		if why:
			var c := Kit.col(0)
			c.size_flags_horizontal = SIZE_EXPAND_FILL
			line.add_child(c)
			c.add_child(Kit.label(r[0], 15, Kit.CREAM, Kit.semi))
			c.add_child(Kit.label(r[2], 13, Kit.DIM, null, true))
		else:
			var l := Kit.label(r[0], 14)
			l.tooltip_text = r[2]
			l.mouse_filter = MOUSE_FILTER_PASS
			line.add_child(l)
	var way := "They'll stay there." if absf(to - now) < 1.5 else ("Rising to %d over the next days." % roundi(to) if to > now else "Falling to %d over the next days." % roundi(to))
	box.add_child(Kit.label("= %d.  %s" % [roundi(to), way], 15, Kit.GREEN if to > now + 1.5 else (Kit.ROSE if to < now - 1.5 else Kit.GOLD), Kit.semi, true))


## The whole sum, with reasons, and what'd help most.
func _mood(back: Callable) -> void:
	var box := _page("How the men feel", null, "They're %s. %s" % [Mood.word(w.s.morale), Mood.effects(w)], 1100)
	var row := Kit.row(28)
	box.add_child(row)
	var a := Kit.col(4)
	a.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(a)
	_mood_sum(a, 360, true)
	var b := Kit.col(7)
	b.custom_minimum_size.x = 430
	row.add_child(b)
	b.add_child(Kit.title("What would help", 20))
	var tips := Mood.advice(w)
	for t in tips.slice(0, 6):
		b.add_child(Kit.label("+%d   %s" % [roundi(t[1]), t[0]], 15, Kit.GREEN, null, true))
	if tips.is_empty():
		_note(b, "Nothing you're not doing already.")
	b.add_child(Kit.title("What passes", 20))
	_note(b, "A won battle lifts them by 8, a lost one costs 14, supper at an inn gives 8, and a wedding 15. Those wear off, about a tenth of the way back each day.")
	b.add_child(Kit.title("The pot", 20))
	_pot_row(b)
	_act(_flow(box), "Back", back)


## What there is to eat, in pictures.
func _pot_row(box: Control) -> void:
	var f := _flow(box)
	for g in Mood.foods(w) + Mood.TASTES.keys().filter(func(g): return w.s.goods.get(g, 0) > 0):
		var c := Kit.col(0)
		f.add_child(c)
		c.add_child(Icons.of("goods", g, 56))
		var l := Kit.label("%s ×%d" % [World.data.goods[g].name, w.s.goods[g]], 12, Kit.DIM)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		c.add_child(l)
	_note(box, "Enough for %d days." % int(w.food_days()))


func _pot(back: Callable) -> void:
	var had: Array = Mood.foods(w)
	var line: String = "He doesn't look up. \"%s\"" % ("There's a pot, there's water, and there's a philosophy. I'm working on the philosophy." if had.is_empty() else ("It's %s. Yesterday it was %s. I've been calling it different names, and they've noticed." % [World.data.goods[had[0]].name.to_lower(), World.data.goods[had[0]].name.to_lower()] if had.size() == 1 else ("Bring me salt and something that used to have legs, and I'll bring you an army." if had.size() < 4 else "Taste that. Go on. There's men in Delhi with four cooks who won't eat this tonight.")))
	var box := _page("The cook", null, line)
	_pot_row(box)
	_act(box, "How are the men?", _mood.bind(_pot.bind(back)))
	_act(box, "Carry on", back)


func _tie(id: String) -> String:
	if w.bond(id) == "lover":
		return "lover"
	return "wife" if w.person(id).sex == "f" else "husband"


func _back_home() -> void:
	if camping():
		close()
	elif World.data.cities.has(w.s.at):
		city(w.s.at)
	elif World.data.villages.has(w.s.at):
		village(w.s.at)
	else:
		close()


func _warband_or_camp() -> void:
	if camping():
		close()
	else:
		_warband()


## A proper talk if there's one to be had. If you've only just had one, a word in passing, and when there'll be more.
func _sit(box: Control, id: String, left: float, back: Callable) -> void:
	var p := w.person(id)
	if left < 0.0:
		_act(box, "Sit and talk", _talk.bind(id, back))
		return
	_act(box, "Say good evening", func():
		var said: Array = ["hello", "road1", "road2", "pleased"].map(func(k): return w.voice(id, k)).filter(func(l): return l != "")
		var last: int = w.s.get_or_add("said", {}).get(id, -1) + 1
		w.s.said[id] = last
		_tell(p.name, _face(p), "\"%s\"" % said[last % said.size()] if not said.is_empty() else "%s smiles, and moves over to make room by the fire. You both watch it for a while. It's enough." % p.name.split(" ")[0], back))
	_note(box, "You've talked lately. There'll be something new to say in %s." % ("a day" if left <= 1.0 else "%d days" % ceili(left)))


func _my_companion(id: String) -> void:
	var c: Dictionary = World.data.comps[id]
	var st: Dictionary = w.s.comps[id]
	var box := _page(c.name, _face(c), c.text)
	_note(box, "Good at: %s. Admires %s, and can't stand %s." % [_skills_text(c), _deed_name(c.likes), _deed_name(c.hates)])
	_note(box, "Thinks %s of you." % _rel_text(st.like - 20))
	if World.data.people.has(id):
		var deep: Dictionary = World.data.people[id]
		_note(box, "%s. %s" % [World.cap(deep.traits), deep.past])
	if w.may_court(id):
		Courting.summary(self, box, id)
	_sit(box, id, 2.0 - (w.s.day - st.talk), _my_companion.bind(id))
	if w.may_court(id):
		Courting.buttons(self, box, id, _my_companion.bind(id))
	if w.may_court(id) and st.love >= 35 and w.bond(id) == "" and not app.janta and World.data.people.get(id, {}).get("wed", "") != "wife":
		_act(box, "Share my tent", _ask_lover.bind(id, _my_companion.bind(id)))
	if w.may_court(id) and st.love >= 55 and w.bond(id) != "wed":
		var bar := w.marriage_bar(id)
		_act(box, "Marry me", func():
			w.wed(id, false)
			app.sound("love")
			_digest_quiet()
			_tell("A wedding in camp", _scene("wedding", 280), "The cook does the garlands. The drummer does the speech. Somebody's horse eats part of the garlands, and part of the speech.", _my_companion.bind(id)), bar, bar == "")
	House.buttons(self, box, id, _my_companion.bind(id))
	_act(box, "It's time we parted", func():
		if w.voice(id, "farewell") != "":
			w.tell("%s: \"%s\"" % [c.name.split(" ")[0], w.voice(id, "farewell")])
		st.state = ""
		st.city = w.near_city()
		st.bond = ""
		_warband_or_camp())
	_act(box, "Back", _warband_or_camp)


func _my_love(id: String) -> void:
	var k: Dictionary = World.data.kin[id]
	var st: Dictionary = w.s.kin[id]
	var box := _page(k.name, _face(k), k.text)
	_note(box, "Your %s, of the house of %s. Wants %s, and is afraid of %s." % [_tie(id), World.data.lords[k.house].name, k.want, k.fear])
	Courting.summary(self, box, id)
	_sit(box, id, Courting.TALK_EVERY - (w.s.day - st.visit), _my_love.bind(id))
	if Courting.near(w, id):
		Courting.buttons(self, box, id, _my_love.bind(id))
	House.buttons(self, box, id, _my_love.bind(id))
	_act(box, "Back", _warband_or_camp)


func _you() -> void:
	if app.busy() or not fight.is_empty(): return
	var me: Dictionary = w.s.me
	var box := _page(me.name, _my_face(), "%s, %s, aged %d. %s" % [World.data.samaj[me.samaj].name, World.FAITHS[me.faith], int(me.age) + int(w.s.day / 365), "Emperor of Hindustan." if w.s.emperor else ("Ruler of %s." % w.realm_name("mine") if w.s.own != "" else ("In the service of %s." % w.realm_name(w.s.serve) if w.s.serve != "" else "Nobody's servant."))])
	var row := Kit.row(22)
	box.add_child(row)
	var a := Kit.col(5)
	row.add_child(a)
	a.add_child(Kit.title("Skills", 20))
	_note(a, "Level %d. Points to spend: %d. Next level at %d, you have %d." % [w.s.level, w.s.points, ceili(World.xp_for(w.s.level + 1)), int(w.s.xp)])
	for k in [["sword", "Sword", "You hit harder"], ["command", "Command", "8 more men, and one more companion"], ["trade", "Trade", "Better prices"], ["talk", "Talk", "Bargains, bribes and quarrels go your way"], ["charm", "Charisma", "People and families warm to you, and two more men follow you%s" % ("" if w.charm() == w.s.skill.charm else ". Your clothes add %d" % (w.charm() - w.s.skill.charm))], ["scout", "Scouting", "Ride faster, see further, get away"]]:
		var r := Kit.row(8)
		a.add_child(r)
		var l := Kit.label("%s %d" % [k[1], w.s.skill[k[0]]], 15)
		l.custom_minimum_size.x = 92
		r.add_child(l)
		var plus := Kit.button("+", func():
			w.s.skill[k[0]] += 1
			w.s.points -= 1
			_you(), k[2], w.s.points > 0 and w.s.skill[k[0]] < 10)
		plus.size_flags_vertical = SIZE_SHRINK_CENTER
		r.add_child(plus)
		r.add_child(Kit.label(k[2], 13, Kit.DIM, null, true))
	if not w.s.fiefs.is_empty():
		_note(a, "Your villages: %s." % ", ".join(w.s.fiefs.map(func(v): return World.data.villages[v].name)))
	a.size_flags_horizontal = SIZE_EXPAND_FILL      # the left side gives way, so that this one always fits
	var b := _scroll(row, 380)
	b.get_parent().custom_minimum_size.x = 330
	b.get_parent().size_flags_horizontal = SIZE_SHRINK_END
	b.add_child(Kit.title("How people see you", 20))
	for id in World.data.samaj:
		var d: Dictionary = World.data.samaj[id]
		var r := Kit.row(8)
		b.add_child(r)
		var sw := ColorRect.new()
		sw.color = Color(d.colour)
		sw.custom_minimum_size = Vector2(12, 12)
		sw.size_flags_vertical = SIZE_SHRINK_CENTER
		r.add_child(sw)
		var l := Kit.label(d.name, 14)
		l.size_flags_horizontal = SIZE_EXPAND_FILL
		l.tooltip_text = "%s\n\nAt 60 or more: %s.\nAt 30 or less: %s." % [d.text, d.good, d.bad]
		l.mouse_filter = MOUSE_FILTER_PASS
		r.add_child(l)
		r.add_child(Kit.bar(w.s.samaj[id], 90, Kit.feel(w.s.samaj[id])))
		var v := Kit.label(str(roundi(w.s.samaj[id])), 14, Kit.feel(w.s.samaj[id]))
		v.custom_minimum_size.x = 30
		v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		r.add_child(v)
		r.add_child(Control.new())      # clear of the scroll bar
	var foot := _flow(box)
	_act(foot, "What you carry and wear", _bag)
	_act(foot, "Affairs of the heart", Courting.page.bind(self, _you), "Who likes you, where they are, and what to do about it")
	if not me.get("story", []).is_empty():
		_act(foot, "Your past", _your_past)
	_act(foot, "Close", _back_home)


func _your_past() -> void:
	var v := Story.vow(w)
	var box := _page("Your past", _my_face(), "")
	var list := _scroll(box, 430)
	for t in w.s.me.story:
		var o := Story.find(t)
		if o.is_empty():
			continue
		list.add_child(Kit.label(o.title, 17, Kit.GOLD, Kit.semi))
		list.add_child(Kit.label(o.text, 14, Kit.CREAM, null, true))
		if t == v:
			_note(list, {vow_kept = "Kept.", vow_broken = "Broken."}.get(w.s.get("vow", ""), Story.progress(w)[3]), Kit.GOLD)
	_act(box, "Back", _you)


## Somebody's heard about you. True if they had something to say.
func _remark(id: String, moment: String, back: Callable) -> bool:
	var t := Story.remark(w, id, moment)
	if t.is_empty():
		return false
	Story.said(w, id, t)
	var p: Dictionary = World.data.lords[id] if World.data.lords.has(id) else w.person(id)
	var box := _page(p.name, _face(p), "\"%s\"" % t.says)
	_note(box, "They've heard about you: %s." % Story.find(t.tag).title.to_lower())
	for k in t.picks:
		_act(box, k.text, func():
			Story.answer(w, id, k)
			_digest_quiet()
			_tell(p.name, _face(p), k.after, back))
	return true


# --- Gear ----------------------------------------------------------------------

const GROUPS := [["weapon", "Weapons"], ["shield", "Shields"], ["coat", "Coats and armour"], ["hat", "Headgear"], ["hands", "Hands"], ["boots", "Shoes"], ["jewel", "Jewels"], ["horse", "Horses"]]
const GARBS := {war = "Warrior", court = "Courtier"}
var garb_for := "war"        ## which garb you're shopping for: war, court, or "" for the bag

func _facts(slot: String, g: String) -> String:
	var d := Gear.find(slot, g)
	var out: Array = []
	match slot:
		"weapon", "side":
			if d.has("gun"):
				out = ["Damage %d%s" % [d.hurt[0], " from each of %d bits" % int(d.pellets) if d.has("pellets") else ""], "%d shots" % d.shots, "%.0f seconds to load" % d.load, "good to %d paces" % int(d.far)]
				if d.through > 0.5: out.append("mail hardly slows it")
				if d.has("match"): out.append("no use in the rain")
				if d.has("saddle"): out.append("can be loaded on a horse")
			elif d.has("bow"):
				out = ["Damage %d" % d.hurt[0], "%d arrows" % d.arrows] + (["quick to draw"] if d.slow < 0.9 else (["slow to draw"] if d.slow > 1.07 else []))
			else:
				out = ["Damage %d" % d.hurt.max(), "short" if d.reach < 0.75 else ("very long" if d.reach > 1.2 else "normal reach"), "fast" if d.slow < 0.97 else ("slow" if d.slow > 1.07 else "normal speed")]
				if d.hurt[3] == d.hurt.max() and d.hurt[3] > d.hurt[0] * 1.3: out.append("best at the thrust")
				if d.through > 0.4: out.append("beats armour")
				if d.get("breaks", 1.0) > 2.0: out.append("breaks shields")
				if d.has("two"): out.append("takes both hands, so no shield")
		"shield": out = ["Stops about %d sword cuts before it breaks" % roundi(d.hp / (27.0 * Battle.SHIELD_WEAR))]
		"horse": out = ["%d km an hour" % int(d.top * 3.6), "health %d" % d.hp, "turns well" if d.turn > 1.12 else ("turns slowly" if d.turn < 0.98 else "steady")]
		_:
			if d.armour > 0.0 and not (d.armour < 0.05 and d.charm > 1): out.append("Stops %d%% of a blow%s" % [roundi(d.armour * 100), {coat = " to the body", hat = " to the head"}.get(slot, " more")])
			if d.get("weight", 0.0) > 0.07: out.append("heavy")
			if d.get("draw", 0.0) > 0.0: out.append("a bow's drawn %d%% quicker" % roundi(d.draw * 100))
			if d.get("pace", 0.0) > 0.0: out.append("you're %d%% quicker on your feet" % roundi(d.pace * 100))
			if d.get("health", 0.0) > 0.0: out.append("%d more health" % d.health)
	if d.charm > 0: out.append("charm %d" % d.charm)
	if d.awe > 0: out.append("awe %d" % d.awe)
	return World.cap(", ".join(out)) if not out.is_empty() else "It covers you, and that's all"


## Better or worse than what you have on? Returns [words, good or bad].
func _versus(slot: String, g: String, garb_: String) -> Array:
	var d := Gear.find(slot, g)
	var had := Gear.find(slot, w.garb(garb_).get(slot, ""))
	var out: Array = []
	var sum := 0.0
	var add := func(what: String, n: float, worth: float) -> void:
		if absf(n) >= 0.5:
			out.append("%+d %s" % [roundi(n), what])
			sum += n * worth
	var get_ := func(x: Dictionary, k: String) -> float: return float(x.get(k, 0.0)) if not x.is_empty() else 0.0
	if garb_ == "war":
		match slot:
			"weapon":
				if not had.is_empty() and had.has("bow") == d.has("bow") and had.has("gun") == d.has("gun"):
					add.call("damage", d.hurt.max() - had.hurt.max(), 1.0)
			"shield": add.call("strength", get_.call(d, "hp") - get_.call(had, "hp"), 0.1)
			"horse":
				add.call("km an hour", (get_.call(d, "top") - get_.call(had, "top")) * 3.6, 1.0)
				add.call("health", get_.call(d, "hp") - get_.call(had, "hp"), 0.1)
			_: add.call("% armour", (get_.call(d, "armour") - get_.call(had, "armour")) * 100.0, 1.0)
		add.call("awe", get_.call(d, "awe") - get_.call(had, "awe"), 2.0)
	else:
		add.call("charm", get_.call(d, "charm") - get_.call(had, "charm"), 1.0)
	return [", ".join(out).replace(" % ", "% "), sum]


func _armoury(id: String, slot: String) -> void:
	var box := _page("Armourers, tailors and jewellers of %s" % World.data.cities[id].name, null, "You have %d rupees. What you replace goes into your bag, and you can sell it here." % w.s.money, 1120.0)
	var tabs := _flow(box)
	for g in GROUPS:
		_act(tabs, ("• " if g[0] == slot else "") + g[1], _armoury.bind(id, g[0]))
	_act(tabs, ("• " if slot == "sell" else "") + "Sell (%d)" % w.s.bag.size(), _armoury.bind(id, "sell"))
	if slot in ["weapon", "shield", "horse"] and garb_for == "court" and slot != "weapon":
		garb_for = "war"
	if slot != "sell":
		var f := _flow(box)
		f.add_child(Kit.label("When you buy it:", 14, Kit.DIM))
		for k in [["war", "Wear it with your warrior's garb"], ["court", "Wear it with your courtier's garb"], ["", "Put it in the bag"]]:
			if k[0] == "court" and slot in ["shield", "horse"]:
				continue
			var b := _act(f, k[1], func():
				garb_for = k[0]
				_armoury(id, slot))
			b.toggle_mode = true
			b.button_pressed = garb_for == k[0]
	var list := _scroll(box, 355)
	if slot == "sell":
		if w.s.bag.is_empty():
			_note(list, "Your bag's empty.")
		for i in w.s.bag.size():
			var x: Array = w.s.bag[i]
			var p := w.gear_price(x[0], x[1], false)
			_gear_row(list, x[0], x[1], [["Sell for %d" % p, func():
				w.s.money += p
				w.s.bag.remove_at(i)
				app.sound("cash")
				_armoury(id, "sell"), true]])
	else:
		var any := false
		for x in w.armoury(id):
			if x[0] == slot:
				any = true
				var p := w.gear_price(slot, x[1], true)
				var to := garb_for if garb_for != "court" or Gear.courtly(slot, x[1]) else ""
				var says := "Buy for %d" % p
				_gear_row(list, slot, x[1], [[says, func():
					w.s.money -= p
					w.gear()
					w.bought(id, slot, x[1])
					w.s.bag.append([slot, x[1]])
					app.sound("cash")
					if to != "":
						_wear_from_bag(w.s.bag.size() - 1, slot, to)
					_armoury(id, slot), w.s.money >= p]], to if to != "" else ("war" if garb_for != "court" else "-"))
		if not any:
			_note(list, "Nobody here has any this week. Big cities have more, and the stock changes every seven days.")
	_act(_flow(box), "Back", _city_home.bind(id))


## Quality has a colour: grey for poor, gold for ordinary, green, blue, purple, and orange for a legend.
static func rank_colour(d: Dictionary) -> Color:
	return Color(Gear.RANK_COLOURS[int(d.get("rank", 0))])


## acts: [[label, what it does, can you]]. against: compare it with this garb.
func _gear_row(list: Control, slot: String, g: String, acts: Array, against := "") -> void:
	var d := Gear.find(slot, g)
	var r := Kit.row(12)
	list.add_child(r)
	r.add_child(Icons.of(slot, g, 72, w.s.me.sex))
	var c := Kit.col(0)
	c.size_flags_horizontal = SIZE_EXPAND_FILL
	c.size_flags_vertical = SIZE_SHRINK_CENTER
	r.add_child(c)
	var head := Kit.row(10)
	c.add_child(head)
	head.add_child(Kit.label(d.name, 16, rank_colour(d), Kit.semi))
	if against in GARBS:
		var worn: bool = w.garb(against).get(slot, "") == g or (slot == "weapon" and against == "war" and w.gear().side == g)
		var v := _versus(slot, g, against)
		if worn:
			head.add_child(Kit.label("You have this on", 13, Kit.DIM))
		elif v[0] != "":
			head.add_child(Kit.label(v[0], 13, Kit.feel(90.0 if v[1] > 0 else (50.0 if v[1] == 0 else 8.0))))
	elif against == "-":
		head.add_child(Kit.label("Not for court. It'll go in your bag", 13, Kit.DIM))
	c.add_child(Kit.label(_facts(slot, g) + ".", 14, Kit.CREAM, null, true))
	c.add_child(Kit.label(d.text, 13, Kit.DIM, null, true))
	for a in acts:
		var b := _act(r, a[0], a[1], "", a[2])
		b.custom_minimum_size.x = 112
		b.size_flags_vertical = SIZE_SHRINK_CENTER


func _wear_from_bag(i: int, slot: String, garb_ := "war") -> void:
	var x: Array = w.s.bag[i]
	w.s.bag.remove_at(i)
	w.wear(slot, x[1], garb_)


## One set of clothes: your picture in it, a square for each thing, and what it adds up to.
func _garb_panel(row: Control, which: String) -> void:
	var set_ := w.garb(which)
	var back := StyleBoxFlat.new()
	back.bg_color = Color(1, 0.9, 0.75, 0.05) if which == "war" else Color(0.75, 0.25, 0.35, 0.13)
	back.border_color = Color(Kit.GOLD, 0.45)
	back.set_border_width_all(1)
	back.set_corner_radius_all(6)
	back.content_margin_left = 12
	back.content_margin_right = 12
	back.content_margin_top = 6
	back.content_margin_bottom = 8
	var p := Kit.panel(back)
	p.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(p)
	var c := Kit.col(5)
	p.add_child(c)
	c.add_child(Kit.title({war = "The warrior's garb", court = "The courtier's garb"}[which], 20))
	var top := Kit.row(12)
	c.add_child(top)
	var me: Dictionary = w.s.me
	top.add_child(Studio.new().setup(Gear.look_of(_dressed(which), me.sex, _my_colour(), 0.3), 140) if not me.get("own", {}).is_empty() else _face({name = me.name, pic = me.face, sex = me.sex}, 140))
	var grid := GridContainer.new()
	grid.columns = 5 if which == "war" else 4
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 4)
	top.add_child(grid)
	for k in (Gear.SLOTS if which == "war" else Gear.COURT_SLOTS):
		var id: String = set_.get(k[0], "")
		var has := id != "" and id != "none"
		var cell := Kit.col(0)
		grid.add_child(cell)
		var base: bool = has and id in {coat = ["kurta"], weapon = ["stick"]}.get(k[0], []) or which == "court" and id in World.FREE_COURT
		var b := Button.new()
		b.custom_minimum_size = Vector2(60, 60)
		b.flat = true
		b.size_flags_horizontal = SIZE_SHRINK_CENTER
		cell.add_child(b)
		if has:
			var ic := Icons.of(k[0], id, 60, me.sex)
			b.add_child(ic)
			b.tooltip_text = "%s\n%s.%s" % [Gear.find(k[0], id).name, _facts(k[0], id), "" if base else "\nClick to take it off."]
			if not base:
				b.pressed.connect(func():
					app.click()
					w.wear(k[0], _bare(which, k[0]), which)
					_bag())
		else:
			b.add_child(Icons.empty(60))
			b.tooltip_text = "%s: nothing" % k[1]
		var l := Kit.label(k[1], 12, Kit.DIM)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.add_child(l)
	if which == "war":
		var body := 0.0
		for k in ["coat", "hands", "boots"]:
			body += Gear.find(k, set_.get(k, "")).get("armour", 0.0) if set_.get(k, "") != "" else 0.0
		var a := w.awe_worn()
		var l := Kit.label("Stops %d%% to the body and %d%% to the head. Awe %d: your men fight %.1f%% better." % [roundi(minf(body, 0.68) * 100), roundi(minf(Gear.find("hat", set_.hat).armour, 0.68) * 100), a.n, w.awe() * 100], 14, Kit.CREAM, null, true)
		l.tooltip_text = _sum_text(a.why, "Every point of awe makes your men 0.5% better, up to 8%.")
		l.mouse_filter = MOUSE_FILTER_PASS
		c.add_child(l)
	else:
		var a := w.charm_worn()
		var l := Kit.label("Charm %d: +%d Charisma, so yours is %d. Every %d charm is a point, up to %d." % [a.n, w.charm() - w.s.skill.charm, w.charm(), World.CHARM_STEP, World.CHARM_MOST], 14, Kit.CREAM, null, true)
		l.tooltip_text = _sum_text(a.why, "Three things in one style go together. So do a robe and headgear in the style of the country you're in.")
		l.mouse_filter = MOUSE_FILTER_PASS
		c.add_child(l)


func _sum_text(why: Array, rule: String) -> String:
	return "\n".join(why.map(func(x): return "%+d  %s" % [x[1], x[0]])) + ("\n\n" if not why.is_empty() else "") + rule


## What's left when you take a thing off.
func _bare(which: String, slot: String) -> String:
	if which == "court":
		return {coat = "jama", hat = "veil" if w.s.me.sex == "f" else "plain"}.get(slot, "")
	return {hat = "none", coat = "kurta", weapon = "stick"}.get(slot, "")


func _bag() -> void:
	var box := _page("What you carry", null, "You fight in one set of clothes and talk in the other. You change by yourself: armour for a battle, silk for a throne room.", 1190.0)
	var row := Kit.row(14)
	box.add_child(row)
	_garb_panel(row, "war")
	_garb_panel(row, "court")
	var f := _flow(box)
	f.add_child(Kit.label("In the streets and on the road, wear:", 14, Kit.DIM))
	for k in [["court", "the courtier's garb", "People you meet warm to you faster"], ["war", "the warrior's garb", "People are warier of you, but young men want to follow you: up to 4 more in each village, going by your awe"]]:
		var b := _act(f, k[1], func():
			w.s.garb = k[0]
			_bag(), k[2])
		b.toggle_mode = true
		b.button_pressed = w.in_armour() == (k[0] == "war")
	var list := _scroll(box, 186)
	if w.s.bag.is_empty():
		_note(list, "Your bag's empty. Every city sells arms, clothes and jewels, and the fallen leave some behind.")
	for i in w.s.bag.size():
		var x: Array = w.s.bag[i]
		var acts: Array = []
		if x[0] == "weapon":
			acts.append(["In hand", _put_on.bind(i, "weapon", "war"), true])
			acts.append(["Second", _put_on.bind(i, "side", "war"), true])
			if Gear.courtly("weapon", x[1]):
				acts.append(["At court", _put_on.bind(i, "weapon", "court"), true])
		else:
			acts.append(["Warrior" if x[0] not in ["shield", "horse"] else "Use it", _put_on.bind(i, x[0], "war"), true])
			if x[0] not in ["shield", "horse"] and Gear.courtly(x[0], x[1]):
				acts.append(["Courtier", _put_on.bind(i, x[0] if x[0] != "jewel" or w.court().jewel == "" or w.court().jewel2 != "" else "jewel2", "court"), true])
		_gear_row(list, x[0], x[1], acts, "court" if Gear.find(x[0], x[1]).charm > 1 and x[0] != "weapon" else "war")
	var foot := _flow(box)
	_act(foot, "Legends you've heard of", func(): Legends.page(self, _bag))
	_act(foot, "Back", func():
		if street:
			street.dress_me()
		_you())


func _put_on(i: int, slot: String, which: String) -> void:
	_wear_from_bag(i, slot, which)
	_bag()


func _kingdoms() -> void:
	if app.busy() or not fight.is_empty(): return
	var box := _page("The kingdoms", null)
	var v := _scroll(box, 470)
	var ids: Array = (["mine"] if w.s.own != "" else []) + World.data.realms.keys()
	for id in ids:
		if id != "mine" and not w.s.realms[id].alive:
			continue
		var r := Kit.row(12)
		v.add_child(r)
		var sw := ColorRect.new()
		sw.color = w.realm_colour(id)
		sw.custom_minimum_size = Vector2(8, 46)
		r.add_child(sw)
		var held: Array = w.s.cities.keys().filter(func(c): return w.s.cities[c].realm == id).map(func(c): return World.data.cities[c].name)
		var foes: Array = (World.data.realms.keys() + ["mine"]).filter(func(o): return w.at_war(id, o)).map(func(o): return w.realm_name(o))
		var t := Kit.col(1)
		r.add_child(t)
		var lord_: String = w.ruler_of(id) if id != "mine" else ""
		t.add_child(Kit.label("%s%s" % [World.cap(w.realm_name(id)), "  ·  %s" % w.lord_name(lord_) if lord_ != "" and World.cap(w.realm_name(id)) != w.lord_name(lord_) else ""], 17, Kit.GOLD, Kit.semi))
		if id != "mine":
			_note(t, World.data.realms[id].text)
		if id != "mine":
			_note(t, "%s %s." % [World.cap(w.realm_name(id)), Purse.word(w, id)], Kit.ROSE if w.s.realms[id].owed > 0 else Kit.DIM)
			_act(r, "His purse", PursePages.king.bind(self, id, _kingdoms)).size_flags_vertical = SIZE_SHRINK_CENTER
			_act(r, "Where they are", _where.bind(id, _kingdoms)).size_flags_vertical = SIZE_SHRINK_CENTER
			_act(r, "His lords", FactionPages.court.bind(self, id, _kingdoms)).size_flags_vertical = SIZE_SHRINK_CENTER
		_note(t, "Holds %s.%s%s" % [", ".join(held), " At war with %s." % ", ".join(foes) if not foes.is_empty() else "", " Thinks %s of you." % _rel_text(w.s.realms[id].rel) if id != "mine" else ""], Kit.CREAM)
	if w.s.own != "":
		_act(box, "Rule your kingdom", ReignPages.rule.bind(self))
	_act(box, "Close", _back_home)


func _estate() -> void:
	if app.busy() or not fight.is_empty(): return
	EstatePages.home(self, _back_home)


func _hearts() -> void:
	if app.busy() or not fight.is_empty(): return
	Courting.page(self, _back_home)


func _journal() -> void:
	if app.busy() or not fight.is_empty(): return
	var box := _page("Journal", null)
	box.add_child(Kit.title("Promises", 20))
	if w.s.quests.is_empty():
		_note(box, "None. Lords at court usually need something.")
	else:
		_note(box, "Click any name in gold to see it on the map.")
	for q in w.s.quests:
		var t := "%s. %s" % [q.text, "Done. Go and collect, any time in the next %d days." % int(q.until - w.s.day) if q.get("done", false) else "%d days left." % int(q.until - w.s.day)]
		if q.has("lord"):
			t += " Last news of %s: %s." % [w.lord_name(q.lord), Intel.where(w, q.lord)[1]]
		_links(box, t)
	CrownPages.journal(self, box)
	box.add_child(Kit.title("The road to the Peacock Throne", 20))
	for n in w.throne_needs():
		_note(box, ("Done: " if n[1] else "Still to do: ") + n[0], Kit.GREEN if n[1] else Kit.DIM)
	box.add_child(Kit.title("News", 20))
	var v := _scroll(box, 190)
	for l in w.s.log:
		_links(v, "%s: %s" % [World.date(l[0]), l[1]], Kit.DIM)
	_act(box, "Close", _back_home)


# --- Names you can click ---------------------------------------------------------

static var _names: Array = []      # [what to look for, "city:agra"], longest first

static func _all_names() -> Array:
	if _names.is_empty():
		for c in World.data.cities.values(): _names.append([c.name, "city:" + c.id])
		for v in World.data.villages.values(): _names.append([v.name, "village:" + v.id])
		for l in World.data.lords.values(): _names.append([l.name, "lord:" + l.id])
		_names.sort_custom(func(a, b): return a[0].length() > b[0].length())
	return _names


## Text in which every city, village and lord is a link to the map.
func _links(box: Control, text: String, c := Kit.CREAM) -> RichTextLabel:
	var taken: Array = []
	for n in _all_names():
		var at := text.find(n[0])
		while at >= 0:
			var end: int = at + n[0].length()
			var whole: bool = (at == 0 or not _letter(text[at - 1])) and (end >= text.length() or not _letter(text[end]))
			if whole and not taken.any(func(x): return at < x[1] and end > x[0]):
				taken.append([at, end, n[1]])
			at = text.find(n[0], end)
	taken.sort()
	var out := ""
	var last := 0
	for x in taken:
		out += text.substr(last, x[0] - last).replace("[", "[lb]") + "[url=%s][color=#%s]%s[/color][/url]" % [x[2], Kit.GOLD.to_html(false), text.substr(x[0], x[1] - x[0])]
		last = x[1]
	out += text.substr(last).replace("[", "[lb]")
	var l := RichTextLabel.new()
	l.bbcode_enabled = true
	l.fit_content = true
	l.scroll_active = false
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = SIZE_EXPAND_FILL
	l.add_theme_font_override("normal_font", Kit.body)
	l.add_theme_font_size_override("normal_font_size", 15)
	l.add_theme_color_override("default_color", c)
	l.mouse_filter = MOUSE_FILTER_PASS
	l.text = out
	l.meta_clicked.connect(func(m): show_place(str(m)))
	box.add_child(l)
	return l


static func _letter(t: String) -> bool:
	return t.to_lower() != t.to_upper()


## Goes to the map, and puts a pin in it.
func show_place(what: String) -> void:
	var p := what.split(":")
	if street:
		if camping(): break_camp()
		if w.s.at != "" and street: _go_out()
	close()
	waiting = false
	match p[0]:
		"city": map.show_pin(World.data.cities[p[1]].at, World.data.cities[p[1]].name, "%.1f days' ride" % w.days_to(World.data.cities[p[1]].at))
		"village": map.show_pin(World.data.villages[p[1]].at, World.data.villages[p[1]].name, "%.1f days' ride" % w.days_to(World.data.villages[p[1]].at))
		"lord":
			var at := Intel.where(w, p[1])
			map.show_pin(at[0], w.lord_name(p[1]), World.cap(at[1]))


## A realm's lords, and where each was last seen.
func _where(realm: String, back: Callable) -> void:
	var box := _page("The lords of %s" % w.realm_name(realm), null, "What you've been told, and when. It gets better every time you talk to one of them, and older every day you don't.")
	var v := _scroll(box, 440)
	var ids: Array = w.s.lords.keys().filter(func(id): return w.s.lords[id].realm == realm)
	ids.sort_custom(func(a, b): return w.s.get("heard", {}).get(a, [-99.0])[0] > w.s.get("heard", {}).get(b, [-99.0])[0])
	for id in ids:
		_person_row(v, World.data.lords[id], "%s: %s" % [w.lord_name(id), Intel.where(w, id)[1]], show_place.bind("lord:" + id))
	if ids.is_empty():
		_note(v, "There aren't any left.")
	_act(box, "Back", back)


# --- Camp ------------------------------------------------------------------------

func camping() -> bool:
	return street is CampScene


## Everybody by the fire: wives, husbands and lovers who ride with you, then companions.
func camp_people() -> Array:
	var loves: Array = (w.spouses() + w.lovers()).filter(func(id): return w.s.comps[id].state == "with" if w.s.comps.has(id) else w.s.kin[id].get("rides", false))
	return loves + w.with_me().filter(func(id): return not id in loves)


## The button at the top. It pitches the camp, or if you're standing in it, lists everything there.
func _camp() -> void:
	if app.busy() or not fight.is_empty(): return
	if camping():
		_camp_list()
		return
	if Abroad.afloat(w):
		say("Tents don't pitch well on a deck. Land first.", true)
		return
	if w.s.get("sneaking", false):
		say("You're supposed to be a cloth merchant tonight. Cloth merchants don't pitch forty tents.", true)
		return
	if street and street.inside != "":
		say("Finish indoors first. L takes you back to the street.", true)
		return
	_pitch()


func _pitch() -> void:
	if app.cover("The tents go up" if w.s.at == "" else "You go back out to the camp by the gate", "camp_snow" if World.land_at(w.s.pos) == "mountain" else "camp_night"):
		await get_tree().process_frame
		await get_tree().process_frame
		_make_camp()
		await get_tree().process_frame
		await get_tree().process_frame
		app.uncover()


func _make_camp() -> void:
	close()
	_leave_street()
	waiting = false
	Guard.save(w)
	Guard.doing("the camp")
	app.streets(true)
	street = CampScene.new()
	street.app = app
	street.c = self
	street.w = w
	street.id = "camp"
	map.hide()
	app.add_child(street)


## Back to the road, or to the town that you camped outside.
func break_camp() -> void:
	if not camping():
		return
	close()
	_leave_street()
	if World.data.cities.has(w.s.at):
		city(w.s.at)
	elif World.data.villages.has(w.s.at):
		village(w.s.at)


func _camp_list() -> void:
	var box := _page("Camp", _scene("camp_snow" if World.land_at(w.s.pos) == "mountain" else "camp_night", 280), "Fires, tents, somebody tuning something. The men are arguing about which of the four princes snores.")
	var who := camp_people()
	if not who.is_empty():
		box.add_child(Kit.title("By the fire", 20))
		var v := _scroll(box, minf(210.0, 68.0 * ceili(who.size() / 2.0)))
		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 12)
		grid.size_flags_horizontal = SIZE_EXPAND_FILL
		v.add_child(grid)
		for id in who:
			var hold := Kit.col(0)
			hold.size_flags_horizontal = SIZE_EXPAND_FILL
			grid.add_child(hold)
			var is_comp: bool = w.s.comps.has(id)
			var new_talk: bool = w.s.day - (w.s.comps[id].talk if is_comp else w.s.kin[id].visit) > (2 if is_comp else 5)
			_person_row(hold, w.person(id), "%s%s" % [w.person(id).name, "  •" if new_talk else ""], _my_companion.bind(id) if is_comp else _my_love.bind(id))
		_note(box, "A dot means that they've got something to talk about.")
	else:
		_note(box, "Nobody you'd call a friend rides with you yet. The sarai in each city is the place to look.")
	var f := _flow(box)
	_act(f, "Rest until morning", _rest_in_camp)
	_act(f, "Drill the men for three days", func():
		w.s.path = []
		for i in 3:
			w.step(1.0)
		for t in w.s.troops:
			t.xp += t.n * (1.2 + w.best("train") * 0.5)
		_digest_quiet()
		_tell("Three days' drill", null, "Left foot, other left foot. By the third morning they can turn round without anybody being hurt, and the sergeant's voice has gone.", _camp_list), "They learn faster with a companion who trains")
	_act(f, "The cook's pot", _pot.bind(_camp_list))
	_act(f, "The barber", _barber)
	_act(f, "How are the men?", _mood.bind(_camp_list))
	_act(f, "Your bag", _bag)
	var g := _flow(box)
	_act(g, "Walk round the camp", close)
	_act(g, "Strike camp", break_camp)


func _rest_in_camp() -> void:
	w.s.path = []
	w.step(1.0)
	w.s.rested = w.s.day
	w.s.hp = w.full_hp()
	_digest_quiet()
	_tell("Morning", null, ["Somebody's burnt the porridge, and somebody else is singing about it. You feel better than you did.", "Mist on the horses. The watch says that nothing came near but a fox, and that it seemed disappointed.", "You slept through the drum. Nobody's going to mention it."][int(w.s.day) % 3], close)


func _tent() -> void:
	var box := _page("Your tent", null, "A lamp, a carpet and a box with a lock. It's the only place in the camp where nobody asks you anything.")
	_act(box, "Rest until morning", _rest_in_camp, "Heals you, and lets the men get over the road")
	for id in w.spouses() + w.lovers():
		if id in camp_people():
			_act(box, "Send for %s" % w.person(id).name.split(" ")[0], _my_companion.bind(id) if w.s.comps.has(id) else _my_love.bind(id))
	_act(box, "What you carry and wear", _bag)
	_act(box, "Your past", _your_past) if not w.s.me.get("story", []).is_empty() else null
	_act(box, "Out", close)


## Hair, beard and marks, in the campaign that you're already playing.
func _barber() -> void:
	var me: Dictionary = w.s.me
	var done := func():
		if street:
			street.dress_me()
		close()
	if me.get("own", {}).is_empty():
		var p := _page("The barber", _my_face(), "He walks right round you, twice. \"I can't cut a painting,\" he says.")
		_note(p, "Your portrait's a painting, so he can't change it. You can have a face of your own instead, the one that you fight and walk about with, and then he can. The painting's kept, and you can go back to it here.")
		_act(p, "Show me my own face", func():
			me.own = me.get("own_kept", {})
			if me.own.is_empty():
				me.own = Own.roll(me.sex, me.samaj, w.rng)
			_barber())
		_act(p, "Another day", close)
		return
	var o: Dictionary = me.own
	var bare: bool = me.get("bare", false)
	var look_ := Gear.look_of(_my_gear(), me.sex, "c8262c", 0.3)
	look_.hat = ""      # it comes off in the chair
	var face_ := Studio.new().setup(look_, 270, true)
	var box := _page("The barber", face_, "\"Sit, sit. Who did this to you last time? No, don't tell me. I'd have to go and find him.\"")
	var again := func():
		Own.dress(face_.face, o, "")
	var choose := func(head: String, names: Array, key: String, now: int):
		var r := Kit.row(8)
		box.add_child(r)
		var l := Kit.label(head, 15, Kit.DIM)
		l.custom_minimum_size.x = 70
		r.add_child(l)
		var f := _flow(r)
		f.size_flags_horizontal = SIZE_EXPAND_FILL
		var all: Array = []
		for i in names.size():
			var b := _act(f, names[i], func():
				o[key] = i
				for k in all.size():
					all[k].button_pressed = k == i
				again.call())
			b.toggle_mode = true
			b.button_pressed = i == now
			all.append(b)
	choose.call("Hair", Own.LOCKS[o.sex].map(func(x): return x[0]), "locks", int(o.get("locks", 0)))
	if me.sex == "m":
		choose.call("Beard", Own.BEARDS.map(func(x): return x[0]), "beard", int(o.get("beard", 0)))
	choose.call("Colour", Own.HAIR_NAMES, "hair", int(o.get("hair", 0)))
	if me.has("face") and me.get("painted", false):
		_act(box, "That isn't me. Try another face", func():
			me.own = Own.roll(me.sex, me.samaj, w.rng)
			_barber())
		_act(box, "Go back to my painting", func():
			me.own_kept = me.own
			me.own = {}
			done.call())
	if w.gear().get("hat", "none") != "none":
		var hb := _act(box, "Go bareheaded in towns and in camp: %s" % ("yes" if bare else "no"), func():
			me.bare = not bare
			_barber(), "Otherwise a turban or a veil covers most of it. It goes back on for a fight")
		hb.toggle_mode = true
		hb.button_pressed = bare
	_act(box, "Hold up the mirror", done)


func _throne() -> void:
	if w.s.emperor:
		_tell("The Peacock Throne", _scene("throne"), "It's cold, it's hard, and there's a ruby that catches your sleeve. Every morning there's a queue.", _city_home.bind(w.s.at))
		return
	var box := _page("The Peacock Throne", _scene("throne"), "Seven years to make, and more gold than some countries have. It's empty this morning. It's looking at you.")
	var ready := true
	for n in w.throne_needs():
		ready = ready and n[1]
		_note(box, ("Done: " if n[1] else "Still to do: ") + n[0], Kit.GREEN if n[1] else Kit.DIM)
	_act(box, "Sit down", func():
		Reign.crown(w)
		app.sound("fanfare")
		_digest_quiet()
		_tell("Emperor", _scene("crowning"), "They read your name out, and they put it on the coins, and the drums go on until it's dark. An old man near the back says that he remembers you, from when you had six men and somebody else's horse.\n\nNow you've only got to keep it.", _city_home.bind("delhi")), "", ready)
	_act(box, "Not yet", _city_home.bind(w.s.at))
