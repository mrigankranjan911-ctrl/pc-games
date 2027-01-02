class_name ArmyPages
extends RefCounted
## Troop trees, promotions, the order of battle, the powder store, and men left on your walls. c is the campaign screen.

const PEOPLE := ["turk", "afghan", "rajput", "hindustani", "deccani", "southern", "eastern", "forest", "hill", "firangi"]
const PEOPLE_NAMES := {turk = "Mughal", afghan = "Afghan", rajput = "Rajput", hindustani = "Hindustani", deccani = "Deccani", southern = "Southern", eastern = "Eastern", forest = "Forest", hill = "Hill", firangi = "Firangi"}
const ARM_COLOURS := {foot = "c9b48a", heavy = "d98a5a", pike = "a9b86a", bow = "7fbf8f", gun = "e6a04a", horse = "8fb0dc", lance = "b79be6", horsebow = "79c9d0"}
const WHERE := {turk = "Delhi, Agra, Lahore and Kabul", afghan = "Kabul and the north-west", rajput = "Rajasthan", hindustani = "villages of the Ganga plain", deccani = "Bijapur, Golconda, Pune and the Deccan", southern = "the far south",
	eastern = "Bengal and Assam", forest = "forest villages", hill = "Nepal and Ladakh", firangi = "Goa and the firangi ports"}
const ROMAN := ["I", "II", "III", "IV", "V", "VI"]
const FAMOUS := Color("ff9d4d")


static func arm_colour(u: String) -> Color:
	return Color(ARM_COLOURS[Army.units[u].arm])


static func weapon_of(u: String) -> String:
	return Army.units[u].weapon.get_slice("/", 0)


## A name you can press.
static func link(u: String, go: Callable, size := 15, tip := "See what he is, and what he can become") -> Button:
	var b := Button.new()
	b.flat = true
	b.text = Army.units[u].name
	b.tooltip_text = tip
	b.add_theme_font_override("font", Kit.semi)
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_color_override("font_color", Kit.GOLD)
	b.add_theme_color_override("font_hover_color", Color("fff0c8"))
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var line := StyleBoxFlat.new()
	line.bg_color = Color.TRANSPARENT
	line.border_color = Color(Kit.GOLD, 0.45)
	line.border_width_bottom = 1
	for k in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(k, line)
	b.pressed.connect(go)
	return b


static func _list(arms: Array) -> String:
	var w := arms.map(func(a): return Army.ARMS[a].to_lower())
	return w[0] if w.size() == 1 else ", ".join(w.slice(0, -1)) + " and " + w[-1]


static func pic(u: String, px: float) -> Control:
	var i := Icons.of("weapon", weapon_of(u), px)
	(i.get_child(0) as Control).modulate = Color(1.55, 1.5, 1.4)      # dark steel, and very small
	return i


# --- The trees ---------------------------------------------------------------

static func trees(c: Campaign, people: String, back: Callable) -> void:
	var w := c.w
	var text := "Famous for %s.%s%s You'll find them in %s." % [_list(Army.famous(people)), " Poor at %s." % _list(Army.weak(people)) if not Army.weak(people).is_empty() else "",
		" They've no %s." % _list(Army.none(people)) if not Army.none(people).is_empty() else "", WHERE[people]]
	var box := c._page("The soldiers of Hindustan", null, "", 1200)
	var tabs := c._flow(box)
	for p: String in PEOPLE:
		var b := c._act(tabs, PEOPLE_NAMES[p], trees.bind(c, p, back))
		b.toggle_mode = true
		b.button_pressed = p == people
	c._note(box, text, Kit.CREAM)
	box.add_child(Tree_.new().setup(people, w, func(u): unit(c, u, trees.bind(c, people, back))))
	var f := c._flow(box)
	for a: String in Army.ARM_ORDER:
		f.add_child(Kit.label("■ " + Army.ARMS[a], 13, Color(ARM_COLOURS[a]), Kit.semi))
	c._note(box, "Each step to the right costs drill or battle, and money. Press anybody to see him.")
	c._act(box, "Back", back)


## The tree itself: a card for each kind, joined by lines.
class Tree_ extends Control:
	const WIDE := 176.0
	const TALL := 56.0
	const GAP := Vector2(16, 8)
	var at := {}
	var rows := 0
	var people := ""

	func setup(p: String, w: World, go: Callable) -> Control:
		people = p
		_place(Army.first(p), 0)
		custom_minimum_size = Vector2(6 * (WIDE + GAP.x), rows * (TALL + GAP.y) + 20)
		for i in 6:
			var l := Kit.label(ArmyPages.ROMAN[i], 13, Kit.DIM, Kit.semi)
			l.position = Vector2(i * (WIDE + GAP.x) + WIDE / 2.0 - 6, 0)
			add_child(l)
		for u: String in at:
			add_child(_card(u, w, go))
		return self

	## A branch keeps its row, and each new branch takes the next one down.
	func _place(u: String, row: int) -> void:
		at[u] = Vector2i(Army.units[u].rank, row)
		rows = maxi(rows, row + 1)
		var kids: Array = Army.next[u].duplicate()
		kids.sort_custom(func(x, y): return Army.ARM_ORDER.find(Army.units[x].arm) < Army.ARM_ORDER.find(Army.units[y].arm) if Army.units[x].arm != Army.units[u].arm and Army.units[y].arm != Army.units[u].arm else Army.units[x].arm == Army.units[u].arm)
		for i in kids.size():
			_place(kids[i], row if i == 0 else rows)

	func spot(u: String) -> Vector2:
		return Vector2(at[u].x * (WIDE + GAP.x), 20 + at[u].y * (TALL + GAP.y))

	func _card(u: String, w: World, go: Callable) -> Control:
		var d: Dictionary = Army.units[u]
		var b := Button.new()
		b.position = spot(u)
		b.size = Vector2(WIDE, TALL)
		b.custom_minimum_size = b.size
		b.tooltip_text = d.text
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		for k in ["normal", "hover", "pressed", "focus"]:
			var s := StyleBoxFlat.new()
			s.bg_color = Color(0.17, 0.10, 0.08) if k != "hover" else Color(0.28, 0.17, 0.12)
			s.border_color = ArmyPages.FAMOUS if d.rank == 5 else Color(ArmyPages.arm_colour(u), 0.55)
			s.set_border_width_all(1 if d.rank < 5 else 2)
			s.border_width_left = 5
			s.set_corner_radius_all(4)
			b.add_theme_stylebox_override(k, s)
		b.pressed.connect(func(): go.call(u))
		var i := ArmyPages.pic(u, 40)
		i.position = Vector2(10, 8)
		b.add_child(i)
		var n := Kit.label(d.name, 13, Kit.CREAM, Kit.semi, true)
		n.position = Vector2(56, 4)
		n.size = Vector2(WIDE - 60, 34)
		n.add_theme_constant_override("line_spacing", -3)
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(n)
		var have := 0
		for t in w.s.troops:
			if t.u == u:
				have = t.n
		var l := Kit.label("%d with you" % have if have else Army.ARMS[d.arm], 11, Kit.GREEN if have else ArmyPages.arm_colour(u))
		l.position = Vector2(56, 37)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(l)
		return b

	func _draw() -> void:
		for u: String in at:
			for v: String in Army.next[u]:
				var a := spot(u) + Vector2(WIDE, TALL / 2.0)
				var z := spot(v) + Vector2(0, TALL / 2.0)
				var mid := a.x + GAP.x / 2.0
				var col := Color(ArmyPages.arm_colour(v), 0.8)
				draw_polyline([a, Vector2(mid, a.y), Vector2(mid, z.y), z], col, 2.0)


# --- One kind of soldier -----------------------------------------------------

static func _bars(box: Control, u: String, other := "", wide := 150) -> void:
	var old := Army.facts(other) if other != "" else []
	var now := Army.facts(u)
	for i in now.size():
		var v: float = now[i][1]
		if v <= 1.0 and (old.is_empty() or old[i][1] <= 1.0):
			continue
		var r := Kit.row(8)
		box.add_child(r)
		var l := Kit.label(now[i][0], 13, Kit.DIM)
		l.custom_minimum_size.x = 58
		r.add_child(l)
		r.add_child(Kit.bar(v, wide, Color(ARM_COLOURS[Army.units[u].arm]), 9))
		if other != "":
			var d := roundi(v - old[i][1])
			if absi(d) >= 2:
				r.add_child(Kit.label("%+d" % d, 13, Kit.GREEN if d > 0 else Kit.ROSE, Kit.semi))


static func _kit_row(u: String, px := 50.0) -> Control:
	var d: Dictionary = Army.units[u]
	var r := Kit.row(5)
	for s in [["weapon", d.weapon], ["weapon", d.side], ["shield", d.shield], ["coat", d.coat], ["hat", d.hat], ["horse", d.horse]]:
		var id: String = s[1].get_slice("/", 0)
		if id == "" or id == "none":
			continue
		var i := Icons.of(s[0], id, px)
		i.tooltip_text = Gear.find(s[0], id).get("name", id)
		i.mouse_filter = Control.MOUSE_FILTER_PASS
		r.add_child(i)
	return r


static func _far(u: String) -> String:
	var top := 0
	var todo: Array = [u]
	while not todo.is_empty():
		var x: String = todo.pop_back()
		top = maxi(top, Army.units[x].rank)
		todo.append_array(Army.next[x])
	return "This way goes to rank %s%s." % [ROMAN[top], ", which is what these people are famous for" if top == 5 else ("" if top > Army.units[u].rank else ", and no further")]


static func unit(c: Campaign, u: String, back: Callable) -> void:
	var d: Dictionary = Army.units[u]
	var box := c._page(d.name, null, d.text, 1060)
	c._note(box, "%s, rank %s. %s" % [Army.ARMS[d.arm], ROMAN[d.rank], PEOPLE_NAMES[d.c]], arm_colour(u))
	var two := Kit.row(36)
	box.add_child(two)
	two.add_child(Figure.new().setup(u, Vector2(210, 330)))
	var l := Kit.col(5)
	l.custom_minimum_size.x = 240
	two.add_child(l)
	_bars(l, u)
	var r := Kit.col(8)
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	two.add_child(r)
	r.add_child(_kit_row(u, 62))
	c._note(r, Army.carries(u), Kit.CREAM)
	c._note(r, "%d rupees to hire where he's found, and %.1f a week." % [c.w.cost_of(u), Army.wage(u)])
	c._note(r, ABOUT[d.arm])
	if d.from != "":
		var f := Kit.row(8)
		r.add_child(f)
		f.add_child(Kit.label("Comes from:", 14, Kit.DIM))
		f.add_child(link(d.from, unit.bind(c, d.from, back)))
	if not Army.next[u].is_empty():
		var f := c._flow(r)
		f.add_child(Kit.label("Can become:", 14, Kit.DIM))
		for v: String in Army.next[u]:
			f.add_child(link(v, unit.bind(c, v, back)))
	else:
		c._note(r, "There's nothing above him.", Kit.GOLD)
	c._act(box, "Back", back)


const ABOUT := {
	foot = "Good at everything for the price, and best of all on a wall. Horse rides him down in the open.",
	heavy = "Mail, a big weapon, and no hurry. He holds the middle. A musket doesn't care about his mail.",
	pike = "He stops horse. Keep swordsmen near him, because anybody who gets past the point has won.",
	bow = "Quick, quiet, and doesn't mind rain as much. A good shield is his bad day.",
	gun = "One shot goes through almost anything. Then he needs eight seconds and somebody to stand in front of him. He eats powder, and rain puts out his match.",
	horse = "Fast, and very hard on gunmen and bowmen. Don't send him at pikes.",
	lance = "The hardest single blow on the field, once every time he turns round. Don't send him at pikes.",
	horsebow = "Rides round people and shoots them. Very hard to catch. Muskets reach him."}


# --- Promotion ---------------------------------------------------------------

static func promote(c: Campaign, u: String, back: Callable) -> void:
	var w := c.w
	var t := {}
	for x in w.s.troops:
		if x.u == u:
			t = x
	if t.is_empty():
		back.call()
		return
	var ready := w.can_upgrade(t)
	var box := c._page("Promote: %s" % Army.units[u].name, null, "%d of your %d are ready. You have %d rupees." % [ready, t.n, w.s.money], 1160)
	var row := Kit.row(14)
	box.add_child(row)
	for v: String in Army.next[u]:
		var d: Dictionary = Army.units[v]
		var s := StyleBoxFlat.new()
		s.bg_color = Color(0.15, 0.09, 0.07, 0.9)
		s.border_color = arm_colour(v)
		s.set_border_width_all(1)
		s.border_width_top = 4
		s.set_corner_radius_all(5)
		s.set_content_margin_all(14)
		var p := Kit.panel(s)
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(p)
		var col := Kit.col(6)
		p.add_child(col)
		col.add_child(link(v, unit.bind(c, v, promote.bind(c, u, back)), 18))
		c._note(col, "%s, rank %s" % [Army.ARMS[d.arm], ROMAN[d.rank]], arm_colour(v))
		var half := Kit.row(8)
		col.add_child(half)
		half.add_child(Figure.new().setup(v, Vector2(112, 178)))
		var bars := Kit.col(4)
		half.add_child(bars)
		bars.add_child(_kit_row(v, 38 if Army.next[u].size() < 3 else 30))
		_bars(bars, v, u, 84 if Army.next[u].size() > 2 else 120)
		c._note(col, d.text, Kit.CREAM)
		c._note(col, _far(v), FAMOUS if "famous" in _far(v) else Kit.DIM)
		var cost := w.upgrade_cost(v)
		c._note(col, "%d rupees each, then %.1f a week instead of %.1f." % [cost, Army.wage(v), Army.wage(u)])
		var f := c._flow(col)
		var all := mini(ready, w.s.money / cost)
		var go := func(n: int) -> void:
			w.upgrade(t, v, n)
			c.app.sound("cash")
			if t.n > 0 and w.can_upgrade(t) > 0: promote(c, u, back)
			else: back.call()
		c._act(f, "Promote one", go.bind(1), "", all > 0)
		if all > 1:
			c._act(f, "Promote %d" % all, go.bind(all))
	if ready == 0:
		c._note(box, "Nobody's ready yet. Battles do it, and so does drill in camp. The next man needs %d%% more." % roundi(100.0 * (1.0 - clampf(t.xp / Army.DRILL[t.t], 0.0, 1.0))), Kit.GOLD)
	var b := c._flow(box)
	c._act(b, "See the whole tree", trees.bind(c, Army.units[u].c, promote.bind(c, u, back)))
	c._act(b, "Back", back)


# --- The order of battle -----------------------------------------------------

static func order(c: Campaign, back: Callable) -> void:
	var w := c.w
	var box := c._page("The order of battle", null, "Where each kind stands when a fight begins. About %d of a side fit on the field at once, and the rest come up as men fall." % 28, 1200)
	var two := Kit.row(24)
	box.add_child(two)
	var l := c._scroll(two, 420)
	for t in w.s.troops:
		var u: String = t.u
		var at := w.line_for(u)
		var r := Kit.row(6)
		l.add_child(r)
		r.add_child(pic(u, 34))
		var fit: int = t.n - t.hurt
		var who := Kit.col(0)
		who.custom_minimum_size.x = 176
		r.add_child(who)
		who.add_child(link(u, unit.bind(c, u, order.bind(c, back)), 14))
		who.add_child(Kit.label("%d of %d to the field" % [maxi(0, fit - at.stay), fit], 12, Kit.DIM))
		for q in [["−", 1], ["+", -1]]:
			var b := c._act(r, q[0], func():
				var step: int = q[1] * (5 if Input.is_physical_key_pressed(KEY_SHIFT) else 1)
				w.set_line(u, at.place, clampi(at.stay + step, 0, fit))
				order(c, back), "Keep one back to guard the camp. Shift: five" if q[1] > 0 else "One more to the field. Shift: five", at.stay < fit if q[1] > 0 else at.stay > 0)
			b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		for p: String in ["front", "behind", "left", "right", "late"]:
			var b := c._act(r, {front = "Front", behind = "Behind", left = "Left", right = "Right", late = "Reserve"}[p], func():
				w.set_line(u, p, at.stay)
				order(c, back), PLACE_TIPS[p])
			b.toggle_mode = true
			b.button_pressed = at.place == p
			b.add_theme_font_size_override("font_size", 13)
	if w.s.troops.is_empty():
		c._note(l, "You've nobody to put anywhere.")
	var right := Kit.col(8)
	right.custom_minimum_size.x = 410
	two.add_child(right)
	right.add_child(Plan.new().setup(w))
	var n := w.powder_need()
	if w.gunners() > 0 or w.s.cannon > 0:
		c._note(right, "%d gunners and %d cannon use %d barrels of powder in a battle. You have %d." % [w.gunners(), w.s.cannon, n, w.s.powder], Kit.ROSE if w.s.powder < n else Kit.GREEN)
	for x in advice(w):
		c._note(right, x)
	var f := c._flow(box)
	c._act(f, "Put everybody where they usually stand", func():
		w.s.line = {}
		order(c, back))
	c._act(f, "Back", back)


const PLACE_TIPS := {front = "The first line", behind = "Close behind the first line", left = "The left wing", right = "The right wing", late = "They come up when men fall"}


## One or two things worth knowing about this mix.
static func advice(w: World) -> Array:
	var n := {}
	var all := 0
	for t in w.s.troops:
		var go := maxi(0, t.n - t.hurt - w.line_for(t.u).stay)
		n[Army.units[t.u].arm] = n.get(Army.units[t.u].arm, 0) + go
		all += go
	var got := func(a: Array) -> float: return a.reduce(func(x, k): return x + n.get(k, 0), 0) / maxf(1.0, all)
	var out: Array = []
	if all < 6: return out
	if got.call(["pike"]) < 0.08: out.append("You've hardly any pikes. Horse will go where it likes.")
	if got.call(["bow", "gun", "horsebow"]) < 0.12: out.append("Almost nobody here can hurt a man he can't touch.")
	if got.call(["bow", "gun"]) > 0.55: out.append("More than half of you shoot for a living. Somebody has to stand in front.")
	if got.call(["horse", "lance", "horsebow"]) > 0.6: out.append("This is nearly all horse. It's wonderful in the open and useless at a gate.")
	if out.is_empty(): out.append("A good mix. Every kind of enemy has somebody here who's bad for him.")
	return out.slice(0, 2)


## The field from above.
class Plan extends Control:
	var w: World
	func setup(world: World) -> Control:
		w = world
		custom_minimum_size = Vector2(410, 236)
		return self
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.24, 0.27, 0.15))
		draw_rect(Rect2(Vector2.ZERO, size), Color(Kit.GOLD, 0.4), false, 1.0)
		var font := Kit.semi
		draw_string(font, Vector2(0, 20), "The enemy", HORIZONTAL_ALIGNMENT_CENTER, size.x, 13, Color(Kit.ROSE, 0.9))
		var line := {front = [], behind = [], left = [], right = [], late = []}
		for t in w.s.troops:
			var at := w.line_for(t.u)
			for i in maxi(0, t.n - t.hurt - at.stay):
				line[at.place].append(Color(ArmyPages.ARM_COLOURS[Army.units[t.u].arm]))
		var rows := {front = [Vector2(205, 78), 16], behind = [Vector2(205, 128), 16], left = [Vector2(48, 82), 4], right = [Vector2(362, 82), 4], late = [Vector2(205, 200), 22]}
		for p in rows:
			var many: int = rows[p][1]
			var show: Array = line[p].slice(0, many * 3)
			for i in show.size():
				var n := mini(show.size() - (i / many) * many, many)
				var o: Vector2 = rows[p][0] + Vector2((i % many - (n - 1) / 2.0) * 14.0, (i / many) * 11.0)
				draw_circle(o, 4.2, show[i])
			draw_string(font, rows[p][0] + Vector2(-100, -12), "%s %d" % [{front = "Front", behind = "Behind", left = "Left", right = "Right", late = "Reserve"}[p], line[p].size()], HORIZONTAL_ALIGNMENT_CENTER, 200, 12, Color(Kit.CREAM, 0.8))
		for i in w.s.cannon:
			draw_rect(Rect2(205 + (i - (w.s.cannon - 1) / 2.0) * 40 - 7, 164, 14, 7), Color("d8b070"))
		draw_circle(Vector2(205, 44), 5.0, Color.WHITE)
		draw_string(font, Vector2(214, 48), "You", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE)


# --- Hiring, powder, cannon ----------------------------------------------------

## Who'd come with you from this city: [unit, how many]
static func for_hire(w: World, id: String) -> Array:
	var st: Dictionary = w.s.cities[id]
	var cul := w.realm_culture(st.realm)
	var out: Array = []
	for u: String in Army.trees[cul]:
		var d: Dictionary = Army.units[u]
		var n := 0
		if d.rank == 1:
			n = st.hire if d.horse == "" else st.hire / 2
		elif d.rank == 2 and Army.best_rank(cul, d.arm) >= 4:
			n = st.hire / 3
		elif d.rank == 2:
			n = st.hire / 5
		if d.rank in [1, 2]:
			out.append([u, n])
	return out


static func hire(c: Campaign, id: String) -> void:
	var w := c.w
	var st: Dictionary = w.s.cities[id]
	var cul := w.realm_culture(st.realm)
	var box := c._page("Men looking for work", null, "They're sitting outside the wrestling pit, pretending that they aren't waiting. You've room for %d more, and %d rupees." % [maxi(0, w.max_men() - w.men()), w.s.money], 1000)
	var v := c._scroll(box, 380)
	for x in for_hire(w, id):
		var u: String = x[0]
		var n: int = x[1]
		var cost := w.cost_of(u) * 13 / 10
		var r := Kit.row(10)
		v.add_child(r)
		r.add_child(pic(u, 44))
		var who := Kit.col(0)
		who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(who)
		var l := link(u, unit.bind(c, u, hire.bind(c, id)))
		l.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		who.add_child(l)
		who.add_child(Kit.label("%s, rank %s. %.1f a week" % [Army.ARMS[Army.units[u].arm], ROMAN[Army.units[u].rank], Army.wage(u)], 13, arm_colour(u)))
		var take := 1 if Army.units[u].rank == 1 and Army.units[u].horse == "" else (2 if Army.units[u].rank == 1 else 3)
		var can: bool = n > 0 and w.s.money >= cost and w.men() < w.max_men()
		for many in [1, 5]:
			c._act(r, "Hire %s, %d rupees" % ["one" if many == 1 else "five", cost * many], func():
				for i in many:
					if st.hire < take or w.s.money < cost or w.men() >= w.max_men(): break
					w.s.money -= cost
					st.hire -= take
					w.add_unit(u, 1)
				c.app.sound("cash")
				hire(c, id), "", can if many == 1 else can and n >= 5 and w.s.money >= cost * 5 and w.men() + 5 <= w.max_men())
		r.add_child(Kit.label("%d here" % n, 14, Kit.DIM))
	var f := c._flow(box)
	c._act(f, "Troop trees", trees.bind(c, cul, hire.bind(c, id)), "What each of them can become")
	c._act(f, "Back", c._city_home.bind(id))


const FOUNDRIES := ["agra", "delhi", "lahore", "burhanpur", "aurangabad", "bijapur", "golconda", "goa", "dhaka", "patna", "surat", "ahmedabad", "kandahar", "masulipatnam", "colombo", "benares"]
const MOST_CANNON := 4

static func powder_price(w: World, id: String) -> int:
	return roundi((15 if id == "patna" else 24) * (1.3 if w.s.cities[id].siege > 0.0 else 1.0))


static func cannon_price(w: World) -> int:
	return 2400 + 600 * int(w.s.cannon)


static func arsenal(c: Campaign, id: String) -> void:
	var w := c.w
	var made: bool = id in FOUNDRIES and w.s.cities.has(id)
	var box := c._page("Powder and guns", null, "A dark shed, a long way from the kitchens. Nobody here has a pipe, and only some of them have eyebrows.", 900)
	c._note(box, "You have %d barrels of powder, %d cannon, and %d rupees. A battle would use %d barrels: one for every eight gunmen, and one for each cannon." % [w.s.powder, w.s.cannon, w.s.money, w.powder_need()], Kit.CREAM)
	var said: Array = World.data.guns.lord
	c._note(box, "The master of the guns is talking to somebody's treasurer. \"%s\"" % said[(int(w.s.day) + hash(id)) % said.size()])
	var cost := powder_price(w, id)
	var f := c._flow(box)
	for n: int in [1, 5, 20]:
		c._act(f, "%d barrel%s, %d rupees" % [n, "" if n == 1 else "s", cost * n], func():
			w.s.money -= cost * n
			w.s.powder += n
			c.app.sound("cash")
			arsenal(c, id), "Patna has the cheapest in the world. That's where the saltpetre comes from" if id != "patna" else "Nobody sells it cheaper than this", w.s.money >= cost * n and w.s.powder + n <= 200)
	box.add_child(Kit.title("Cannon", 19))
	c._note(box, "A light field gun with its bullocks and its crew. Round shot goes through a whole file of men, and close up it fires scrap. Your crews serve it by themselves, or you can lay it with your own hands. It slows you down on the road, and it can't come to a siege except to help the siege guns.")
	if made:
		var k := cannon_price(w)
		c._act(box, "Have one cast, %d rupees" % k, func():
			w.s.money -= k
			w.s.cannon += 1
			c.app.sound("cash")
			arsenal(c, id), "You can take %d at most" % MOST_CANNON, w.s.money >= k and w.s.cannon < MOST_CANNON)
	else:
		c._note(box, "Nobody casts them here. Ask in %s." % ", ".join(FOUNDRIES.filter(func(x): return World.data.cities.has(x)).slice(0, 9).map(func(x): return World.data.cities[x].name)), Kit.GOLD)
	if w.s.cannon > 0:
		c._act(box, "Sell one, 1200 rupees", func():
			w.s.cannon -= 1
			w.s.money += 1200
			c.app.sound("cash")
			arsenal(c, id))
	c._act(box, "Back", c._city_home.bind(id))


# --- Men on your own walls -----------------------------------------------------

static func quarters(c: Campaign, id: String) -> void:
	var w := c.w
	var q: Dictionary = w.s.quarters.get(id, {})
	var box := c._page("The barracks of %s" % World.data.cities[id].name, null, "Men you leave here draw half pay and stand on the walls. They'll wait for you, unless the city falls.", 1100)
	c._note(box, "%d on the walls, and %d of them are your own. %d ride with you, and you've room for %d more." % [w.s.cities[id].garrison, w.quartered(id), w.men(), maxi(0, w.max_men() - w.men())], Kit.CREAM)
	var two := Kit.row(28)
	box.add_child(two)
	for side in 2:
		var v := c._scroll(two, 380)
		v.add_child(Kit.title("With you" if side == 0 else "In the barracks", 19))
		var list: Array = w.s.troops.map(func(t): return [t.u, t.n]) if side == 0 else q.keys().map(func(u): return [u, q[u]])
		for x in list:
			var r := Kit.row(8)
			v.add_child(r)
			r.add_child(pic(x[0], 34))
			var l := link(x[0], unit.bind(c, x[0], quarters.bind(c, id)), 14)
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			r.add_child(l)
			r.add_child(Kit.label(str(x[1]), 15))
			for n: int in [1, 5]:
				if n == 5 and x[1] < 2: continue
				var many := mini(n, x[1])
				c._act(r, ("Leave %d" if side == 0 else "Take %d") % many, func():
					if side == 0: w.quarter(id, x[0], many)
					else: w.fetch(id, x[0], many)
					quarters(c, id), "", side == 0 or w.men() < w.max_men())
		if list.is_empty():
			c._note(v, "Nobody.")
	c._act(box, "Back", c._city_home.bind(id))


# --- The warband's list ----------------------------------------------------------

static func troop_row(c: Campaign, box: Control, t: Dictionary, back: Callable) -> void:
	var w := c.w
	var r := Kit.row(8)
	box.add_child(r)
	r.add_child(pic(t.u, 34))
	r.add_child(Kit.label(str(t.n), 17, Kit.CREAM, Kit.semi))
	var who := Kit.col(0)
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(who)
	var l := link(t.u, unit.bind(c, t.u, back))
	l.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	who.add_child(l)
	who.add_child(Kit.label("%s %s%s" % [Army.ARMS[Army.units[t.u].arm], ROMAN[t.t], ", %d hurt" % t.hurt if t.hurt else ""], 12, arm_colour(t.u)))
	if not Army.next[t.u].is_empty():
		var n := w.can_upgrade(t)
		var b := c._act(r, "Promote: %d ready" % n if n else "Training %d%%" % roundi(100.0 * clampf(t.xp / Army.DRILL[t.t], 0.0, 1.0)), promote.bind(c, t.u, back), "Compare what they can become")
		if n: b.add_theme_color_override("font_color", Kit.GREEN)
	c._act(r, "Dismiss", func():
		t.n -= 1
		t.hurt = mini(t.hurt, t.n)
		w.tidy()
		back.call())
