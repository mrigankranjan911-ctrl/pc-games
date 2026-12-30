extends SceneTree
## Riding, the bow, changing weapons, the armoury, talking, and walking in town, with a pretend mouse
## and keyboard. godot --path talwar --fixed-fps 60 -s res://tests/kit_test.gd -- fight|town

var failures := 0
var app


func check(ok: bool, what: String) -> void:
	print("  ", "ok      " if ok else "FAILED  ", what)
	failures += int(not ok)


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func key(k: int, down: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = k as Key
	e.physical_keycode = k as Key
	e.pressed = down
	Input.parse_input_event(e)


func tap(k: int) -> void:
	key(k, true)
	await frames(2)
	key(k, false)
	await frames(2)


func button(b: int, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = b as MouseButton
	e.pressed = down
	Input.parse_input_event(e)


func duel(kit: int):
	app.practice.size = 0
	app.practice.kit = kit
	app.start_practice()
	await frames(4)
	app.scene.battle.brains.clear()
	return app.scene


func _init() -> void:
	await process_frame
	app = load("res://main.tscn").instantiate()
	root.add_child(app)
	await frames(3)
	RenderingServer.render_loop_enabled = false
	var part: String = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "fight"
	if part == "fight":
		await fight()
	else:
		await town()
	print("KIT TESTS FAILED: %d" % failures if failures else "ALL KIT TESTS PASSED (%s)" % part)
	RenderingServer.render_loop_enabled = true
	quit(1 if failures else 0)


func fight() -> void:
	var g = await duel(4)
	var me: Fighter = g.battle.player
	var foe: Fighter = g.battle.fighters[1]
	await on_foot(g, foe)
	foe.pos = me.pos + Vector3(60, 0, 0)
	check(me.horse != null, "I start in the saddle")
	key(KEY_W, true)
	await frames(180)
	var top: float = me.horse.v
	check(top > 7.0, "W spurs it to a gallop (%.1f m/s)" % top)
	var yaw: float = me.horse.yaw
	key(KEY_D, true)
	await frames(40)
	key(KEY_D, false)
	check(wrapf(me.horse.yaw - yaw, -PI, PI) < -0.25, "D turns it right (%.2f)" % wrapf(me.horse.yaw - yaw, -PI, PI))
	key(KEY_SHIFT, true)
	await frames(150)
	check(me.horse.v < top * 0.7 and me.horse.v > 1.5, "Shift holds it to a trot (%.1f)" % me.horse.v)
	key(KEY_SHIFT, false)
	key(KEY_W, false)
	key(KEY_S, true)
	await frames(90)
	key(KEY_S, false)
	check(me.horse.v < 0.3, "S reins it in")
	await frames(60)
	# A cut at a man on foot from the saddle
	foe.hp = 100.0
	var landed := 0
	for way in [Vector2(-40, 0), Vector2(40, 0), Vector2(0, -40)]:
		foe.hp = 100.0
		foe.state = Fighter.State.READY
		foe.pos = me.pos + me.forward() * 1.5 + me.right() * 0.4
		var m := InputEventMouseMotion.new()
		m.relative = way
		Input.parse_input_event(m)
		await frames(1)
		button(MOUSE_BUTTON_LEFT, true)
		await frames(35)
		button(MOUSE_BUTTON_LEFT, false)
		await frames(50)
		landed += int(foe.hp < 100.0)
	check(landed >= 2, "cuts from the saddle reach a man on foot (%d of 3)" % landed)
	var before: String = me.weapon.model
	await tap(KEY_Q)
	await frames(30)
	check(me.weapon.model != before, "Q changes weapon (%s to %s)" % [before, me.weapon.model])
	me.horse.hp = 1.0
	g.battle._unhorse(me)
	await frames(60)
	check(me.horse == null and me.alive(), "losing the horse leaves me standing")
	app.title()
	await frames(3)
	for kit in [3, 5]:
		g = await duel(kit)
		me = g.battle.player
		foe = g.battle.fighters[1]
		await on_foot(g, foe)
		foe.pos = me.pos + me.forward() * 14.0
		foe.hp = 100.0
		foe.shield = {}
		var arrows: int = me.arrows
		var hits := 0
		for i in 4:
			var h := foe.hp
			foe.state = Fighter.State.READY
			button(MOUSE_BUTTON_LEFT, true)
			for k in 75:       # keep the middle of the screen on his chest
				var d: Vector3 = foe.pos + Vector3(0, 1.2 + g.field.height(foe.pos.x, foe.pos.z), 0) - g.cam.position
				g.look = atan2(d.x, d.z)
				g.tilt = atan2(d.y, Vector2(d.x, d.z).length())
				await frames(1)
			button(MOUSE_BUTTON_LEFT, false)
			await frames(75)
			hits += int(foe.hp < h)
			foe.hp = 100.0
			foe.shield = {}
		check(me.arrows == arrows - 4, "four shots use four arrows (%s)" % ("mounted" if me.horse else "on foot"))
		check(hits >= 3, "and hit a still man at 14 m (%d of 4)" % hits)
		app.title()
		await frames(3)


func on_foot(g, f: Fighter) -> void:
	if f.horse:
		g.battle._unhorse(f)
		await frames(90)
	f.hp = 100.0
	f.state = Fighter.State.READY


func town() -> void:
	app.hero = {name = "Test", sex = "m", age = 23, faith = "H", samaj = "rajputs", home = "delhi", past = "soldier", face = "-", wild = 1}
	app.name_box = null
	app.begin()
	await frames(2)
	var c: Campaign = app.campaign
	var w := c.w
	w.s.money = 20000
	c._city_home("delhi")
	press(c.page, "Walk the streets")
	await frames(3)
	var st := c.street
	check(st != null and not c.open, "a city can be walked into")
	var day: float = w.s.day
	var from := st.me.position
	key(KEY_W, true)
	await frames(90)
	key(KEY_W, false)
	check(st.me.position.distance_to(from) > 2.5, "W walks")
	await tap(KEY_SPACE)
	await frames(30)
	check(w.s.day == day, "Space doesn't pass time in the street")
	# Nobody's shut in a wall, and I can't walk out through one
	var stuck := 0
	for p in st.crowd:
		if p.talk.is_valid():
			stuck += int(st.town.keep_out(p.position + Vector3(sin(p.home_yaw), 0, cos(p.home_yaw)) * 1.8, 0.34).distance_to(p.position) > 3.3)
	check(stuck == 0, "everyone worth talking to can be reached (%d can't)" % stuck)
	var out := 0
	for i in 16:
		var a := TAU * i / 16.0
		st.me.position = Vector3(0, 0, st.town._cross + 7.0)
		for k in 900:
			st.me.position = st.town.keep_out(st.me.position + Vector3(sin(a), 0, cos(a)) * 0.09, 0.34)
		out += int(absf(st.me.position.x) > st.town.half.x + 1.0 or absf(st.me.position.z) > st.town.half.y + 1.0)
	check(out == 0, "the walls hold (%d ways out)" % out)
	var smith: Person = st.crowd.filter(func(p): return p.called == "The armourer")[0]
	st.me.position = smith.position + Vector3(sin(smith.home_yaw), 0, cos(smith.home_yaw)) * 1.6
	await frames(4)
	await tap(KEY_E)
	check(c.open, "E opens the armourer's shop")
	var had: int = w.s.money
	var bag: int = w.s.bag.size()
	var buys: Array = c.page.find_children("*", "Button", true, false).filter(func(b): return b.text.begins_with("Buy") and not b.disabled)
	check(not buys.is_empty(), "with something for sale")
	if not buys.is_empty():
		buys[0].pressed.emit()
		await frames(2)
		check(w.s.money < had, "and buying costs money (%d)" % (had - w.s.money))
	await tap(KEY_ESCAPE)
	check(not c.open and c.street != null, "Esc goes back to the street")
	await tap(KEY_ESCAPE)
	check(app.screen != null, "and again pauses")
	await tap(KEY_ESCAPE)
	check(app.screen == null and c.street != null, "and again carries on")
	var talker := ""
	for id in ["moti", "manucci", "gulchehra", "bhagwanti"]:
		if w.next_talk(id) != null and not w.next_talk(id).is_empty():
			talker = id
			break
	check(talker != "", "somebody has something to say (%s)" % talker)
	if talker != "":
		c._converse(talker, w.next_talk(talker), c.close)
		for i in 12:
			var bs: Array = c.page.find_children("*", "Button", true, false) if c.open else []
			if bs.is_empty():
				break
			bs[0].pressed.emit()
			await frames(2)
		check(not c.open, "and a conversation comes to an end")
	await tap(KEY_L)
	check(c.street == null and c.map.visible, "L leaves for the map")
	for v in World.data.villages:
		if World.data.villages[v].city == "delhi":
			w.s.at = v
			c.village(v)
			press(c.page, "Walk into the village")
			await frames(5)
			check(c.street != null and c.street.crowd.size() > 12, "%s has people in it" % World.data.villages[v].name)
			c._go_out()
			await frames(2)
	app.title()


func press(under: Node, text: String) -> void:
	for b: Button in under.find_children("*", "Button", true, false):
		if b.text.begins_with(text):
			b.pressed.emit()
			return
	check(false, "there's a button called " + text)
