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


func _init() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await frames(3)
	RenderingServer.render_loop_enabled = false
	game.size_pick = 0
	game.easy_block = false
	game.start()
	await frames(5)
	var me: Fighter = game.battle.player
	game.battle.brains.clear()
	var foe: Fighter = game.battle.fighters[1]
	foe.is_player = true    # stands still
	var moves := [Vector2(-40, 0), Vector2(40, 0), Vector2(0, -40), Vector2(0, 40)]
	for d in 4:
		await frames(90)
		mouse(moves[d])
		await frames(1)
		button(MOUSE_BUTTON_LEFT, true)
		await frames(30)
		check(me.state == Fighter.State.DRAW and me.dir == d, "mouse %s and hold draws a %s" % [moves[d], Combat.DIR_NAMES[d]])
		button(MOUSE_BUTTON_LEFT, false)
		await frames(3)
		check(me.state == Fighter.State.SWING, "letting go strikes")
	for d in 4:
		await frames(90)
		mouse(moves[d])
		await frames(1)
		button(MOUSE_BUTTON_RIGHT, true)
		await frames(4)
		check(me.state == Fighter.State.BLOCK and me.guard == d, "right button and mouse %s guards %s" % [moves[d], Combat.DIR_NAMES[d]])
		button(MOUSE_BUTTON_RIGHT, false)
		await frames(3)
		check(me.state == Fighter.State.READY, "letting go lowers the guard")
	button(MOUSE_BUTTON_LEFT, true)
	await frames(8)
	button(MOUSE_BUTTON_RIGHT, true)
	await frames(3)
	check(me.state == Fighter.State.BLOCK, "blocking cancels a drawn blow (feint)")
	button(MOUSE_BUTTON_LEFT, false)
	button(MOUSE_BUTTON_RIGHT, false)
	await frames(10)
	for pair in [[KEY_W, Vector2(0, 1)], [KEY_S, Vector2(0, -1)], [KEY_A, Vector2(-1, 0)], [KEY_D, Vector2(1, 0)]]:
		key(pair[0], true)
		await frames(20)
		var v := Vector2(me.vel.dot(me.right()), me.vel.dot(me.forward()))
		check(v.normalized().dot(pair[1]) > 0.95 and v.length() > 2.0, "%s moves the right way" % OS.get_keycode_string(pair[0]))
		var on_screen: Vector3 = me.vel * game.cam.global_basis
		check(Vector2(on_screen.x, -on_screen.z).normalized().dot(pair[1]) > 0.9, "and that way on the screen")
		key(pair[0], false)
		await frames(20)
	var yaw_before: float = me.yaw
	mouse(Vector2(200, 0))
	await frames(20)
	check(wrapf(me.yaw - yaw_before, -PI, PI) < -0.3, "mouse right turns right")
	key(KEY_ESCAPE, true)
	await frames(2)
	key(KEY_ESCAPE, false)
	check(paused and game.menu.visible, "Esc pauses")
	key(KEY_ESCAPE, true)
	await frames(2)
	check(not paused and not game.menu.visible, "Esc again carries on")
	foe.hp = 1.0
	foe.pos = me.pos + me.forward() * 1.3
	foe.state = Fighter.State.READY
	button(MOUSE_BUTTON_LEFT, true)
	await frames(30)
	button(MOUSE_BUTTON_LEFT, false)
	await frames(260)
	check(game.battle.winner() == 0 and game.menu.visible, "killing him ends the fight with a result")
	game.size_pick = 1
	game.start()
	await frames(5)
	key(KEY_F1, true)
	await frames(2)
	check(game.battle.order == Battle.Order.HOLD, "F1 orders hold")
	key(KEY_F1, false)
	await frames(240)
	var near := 0
	for f: Fighter in game.battle.fighters:
		near += int(f.team == 0 and f.pos.distance_to(game.battle.hold_at) < 13.0)
	check(near >= 8, "men stay where told (%d of 10)" % near)
	print("INPUT TESTS FAILED: %d" % failures if failures else "ALL INPUT TESTS PASSED")
	RenderingServer.render_loop_enabled = true
	quit(1 if failures else 0)
