class_name Rules
extends RefCounted
## The game's rules, kept apart from drawing and input so they can be tested.

const AREA := Rect2(40, 110, 1200, 570)
const SPEED := 420.0
const PLAYER_RADIUS := 22.0
const DOT_RADIUS := 12.0
const GOAL := 5

var player := AREA.get_center()
var dot := Vector2.ZERO
var score := 0
var _rng := RandomNumberGenerator.new()


func _init(rng_seed: int = -1) -> void:
	if rng_seed >= 0:
		_rng.seed = rng_seed
	else:
		_rng.randomize()
	_place_dot()


func won() -> bool:
	return score >= GOAL


## Moves the player. Returns true if a dot was collected.
func step(direction: Vector2, delta: float) -> bool:
	if won():
		return false
	var inner := AREA.grow(-PLAYER_RADIUS)
	player = (player + direction.limit_length() * SPEED * delta).clamp(inner.position, inner.end)
	if player.distance_to(dot) > PLAYER_RADIUS + DOT_RADIUS:
		return false
	score += 1
	if not won():
		_place_dot()
	return true


func _place_dot() -> void:
	var inner := AREA.grow(-DOT_RADIUS * 2.0)
	dot = player
	while dot.distance_to(player) < 200.0:
		dot = Vector2(
			_rng.randf_range(inner.position.x, inner.end.x),
			_rng.randf_range(inner.position.y, inner.end.y))
