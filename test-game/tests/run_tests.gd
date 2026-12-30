extends SceneTree
## Run with: godot --headless --path test-game -s res://tests/run_tests.gd

var failures := 0


func _init() -> void:
	var walls := Rules.new(1)
	walls.dot = Vector2(-999, -999)
	for i in 600:
		walls.step(Vector2(-1, -1), 1.0 / 60.0)
	check(walls.player.is_equal_approx(Rules.AREA.position + Vector2.ONE * Rules.PLAYER_RADIUS),
		"the player stops at the walls")

	for s in 50:
		var game := Rules.new(s)
		check(game.player.distance_to(game.dot) >= 200.0, "a dot never starts on the player")
		var steps := 0
		while not game.won() and steps < 5000:
			game.step(game.player.direction_to(game.dot), 1.0 / 60.0)
			steps += 1
		check(game.won() and game.score == Rules.GOAL, "walking to every dot wins (seed %d)" % s)
		check(not game.step(Vector2.RIGHT, 1.0) and game.score == Rules.GOAL, "nothing scores after a win")

	print("TESTS FAILED: %d" % failures if failures else "ALL TESTS PASSED")
	quit(1 if failures else 0)


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		printerr("FAILED: " + what)
