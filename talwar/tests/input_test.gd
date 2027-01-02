extends SceneTree
## Plays with a pretend mouse and keyboard. Needs a screen:
## godot --path talwar --fixed-fps 60 -s res://tests/input_test.gd

var failures := 0
var game


func check(ok: bool, what: String) -> void:
	print("  ", "ok      " if ok else "FAILED  ", what)
	failures += int(not ok)


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func mouse(move: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.relative = move
	Input.parse_input_event(e)


func button(b: int, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = b as MouseButton
	e.pressed = down
	Input.parse_input_event(e)


func key(k: int, down: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = k as Key
	e.physical_keycode = k as Key
	e.pressed = down
	Input.parse_input_event(e)


var app


func duel() -> void:
	app.practice.size = 0
	app.start_practice()
	await frames(4)
	game = app.scene


## Lets the other man swing, and clicks the right button when the blow is this far off.
func parry_at(foe: Fighter, me: Fighter, early: float) -> int:
	await frames(80)
	me.hp = 100.0
	me.guard_rest = 0.0
	foe.state = Fighter.State.READY
	foe.pos = me.pos + me.forward() * 1.35
	foe.yaw = me.yaw + PI
	foe.attack(Combat.Dir.UP)
	await frames(30)
	foe.release()
	for i in 60:
		if foe.lands_in() <= early:
			break
		await frames(1)
	var before := [0, me.blocks_made, me.parries]
	button(MOUSE_BUTTON_RIGHT, true)
	await frames(2)
	button(MOUSE_BUTTON_RIGHT, false)
	await frames(50)
	if me.parries > before[2]:
		return 2
	return 1 if me.blocks_made > before[1] else 0


func _init() -> void:
	await process_frame
	app = load("res://main.tscn").instantiate()
	root.add_child(app)
	await frames(3)
	RenderingServer.render_loop_enabled = false
	app.easy_block = false
	await duel()
	var me: Fighter = game.battle.player
	game.battle.brains.clear()
	var foe: Fighter = game.battle.fighters[1]
	foe.hp = 9999.0
	var moves := [Vector2(-40, 0), Vector2(40, 0), Vector2(0, -40), Vector2(0, 40)]
	for d in 4:
		await frames(80)
		mouse(moves[d])
		await frames(1)
		button(MOUSE_BUTTON_LEFT, true)
		await frames(40)
		check(me.state == Fighter.State.DRAW and me.dir == d, "mouse %s and hold draws a %s" % [moves[d], Combat.DIR_NAMES[d]])
		button(MOUSE_BUTTON_LEFT, false)
		await frames(3)
		check(me.state == Fighter.State.SWING, "letting go strikes")
	check(await parry_at(foe, me, 0.10) == 2, "a click just before the blow is a perfect block")
	check(await parry_at(foe, me, 0.28) >= 1, "a click a little earlier still blocks")
	check(me.hp > 0.0, "and I'm alive")
	await frames(60)
	button(MOUSE_BUTTON_LEFT, true)
	await frames(8)
	button(MOUSE_BUTTON_RIGHT, true)
	await frames(3)
	check(me.state == Fighter.State.BLOCK, "blocking cancels a drawn blow (feint)")
	button(MOUSE_BUTTON_LEFT, false)
	button(MOUSE_BUTTON_RIGHT, false)
	await frames(30)
	foe.pos = me.pos + Vector3(20, 0, 20)
	for pair in [[KEY_W, Vector2(0, 1)], [KEY_S, Vector2(0, -1)], [KEY_A, Vector2(-1, 0)], [KEY_D, Vector2(1, 0)]]:
		key(pair[0], true)
		await frames(20)
		var v := Vector2(me.vel.dot(me.right()), me.vel.dot(me.forward()))
		check(v.normalized().dot(pair[1]) > 0.95 and v.length() > 1.8, "%s moves the right way" % OS.get_keycode_string(pair[0]))
		var on_screen: Vector3 = me.vel * game.cam.global_basis
		check(Vector2(on_screen.x, -on_screen.z).normalized().dot(pair[1]) > 0.9, "and that way on the screen")
		key(pair[0], false)
		await frames(20)
	var yaw_before: float = me.yaw
	mouse(Vector2(200, 0))
	await frames(20)
	check(wrapf(me.yaw - yaw_before, -PI, PI) < -0.3, "mouse right turns right")
	for on in [true, false]:
		key(KEY_ESCAPE, true)
		await frames(2)
		key(KEY_ESCAPE, false)
		await frames(2)
		check(game.paused == on and (app.screen != null) == on, "Esc pauses" if on else "Esc again carries on")
	foe.hp = 1.0
	foe.pos = me.pos + me.forward() * 1.3
	button(MOUSE_BUTTON_LEFT, true)
	await frames(30)
	button(MOUSE_BUTTON_LEFT, false)
	await frames(260)
	check(app.scene == null and app.screen != null, "killing him ends the fight with a result")
	app.practice.size = 1
	app.start_practice()
	await frames(5)
	game = app.scene
	key(KEY_F1, true)
	await frames(2)
	check(game.battle.orders[0] == Battle.Order.HOLD, "F1 orders hold")
	key(KEY_F1, false)
	await frames(200)
	var near := 0
	for f: Fighter in game.battle.fighters:
		near += int(f.team == 0 and f.pos.distance_to(game.battle.hold_at[0]) < 13.0)
	check(near >= 8, "men stay where told (%d of 10)" % near)
	app.title()
	await frames(2)
	await campaign_test()
	print("INPUT TESTS FAILED: %d" % failures if failures else "ALL INPUT TESTS PASSED")
	RenderingServer.render_loop_enabled = true
	quit(1 if failures else 0)


## A whole small adventure through the real screens: ride, meet a gang, fight, save, load.
func campaign_test() -> void:
	app.hero = {name = "Test", sex = "m", age = 23, faith = "H", samaj = "rajputs", home = "agra", past = "soldier", face = "-", wild = 1}
	app.creator = null
	app.begin()
	await frames(2)
	var c: Campaign = app.campaign
	var w := c.w
	check(c.open and w.s.at == "agra", "a new life starts in Agra")
	c._go_out()
	var day: float = w.s.day
	await frames(30)
	check(w.s.day == day, "time stands still until I do something")
	var gang := w.new_party("bandits", w.s.pos + Vector2(10, 0), 5, 0.5)
	gang.home = gang.pos
	c._ride(gang.pos, "", gang.id)
	for i in 400:
		await frames(1)
		if c.open:
			break
	check(c.open, "chasing a gang ends in a meeting")
	app.bot = true
	c.meet(gang.id)
	press(c.page, "Lead the attack")
	await frames(5)
	check(app.scene != null and app.scene.battle.count(1) == 5, "and in a battle with all five of them")
	for i in 60:
		if app.scene == null:
			break
		await frames(60)
	check(app.scene == null and c.open, "the battle ends and the story goes on")
	app.bot = false
	c.close()
	var money: int = w.s.money
	check(w.save("user://test.sav"), "saves")
	var w2 := World.new()
	check(w2.restore("user://test.sav") and w2.s.money == money and w2.men() == w.men(), "and loads the same")
	DirAccess.remove_absolute("user://test.sav")
	app.title()


func press(under: Node, text: String) -> void:
	for b: Button in under.find_children("*", "Button", true, false):
		if b.text.begins_with(text):
			b.pressed.emit()
			return
	check(false, "there's a button called " + text)
