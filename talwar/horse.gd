class_name Horse
extends RefCounted
## A horse under a rider: it has its own mind about stopping and turning.

var kind := {}
var hp := 100.0
var yaw := 0.0
var v := 0.0                 ## metres a second, forwards
var turning := 0.0
var trampled := {}           ## man -> time left before the same horse can hurt him again
var rear := 0.0


func _init(k: Dictionary, facing: float) -> void:
	kind = k
	hp = k.hp
	yaw = facing


func forward() -> Vector3:
	return Vector3(sin(yaw), 0, cos(yaw))


## wish.y: spur on or rein in. wish.x: right or left.
func ride(wish: Vector2, dt: float) -> void:
	rear = maxf(rear - dt, 0.0)
	var top: float = kind.top
	if wish.y > 0.05:
		var want := top * clampf(wish.y, 0.3, 1.0)
		v = move_toward(v, want, dt * (4.6 if v < top * 0.6 else 2.4))
	elif wish.y < -0.05:
		v = move_toward(v, -1.3, dt * (8.5 if v > 0.0 else 2.5))
	else:
		v = move_toward(v, 0.0, dt * 2.2)
	# At a walk it turns on the spot. At a gallop it needs room.
	var rate: float = lerpf(2.5, 1.25, clampf(absf(v) / top, 0.0, 1.0)) * kind.turn
	turning = move_toward(turning, clampf(wish.x, -1.0, 1.0) * rate, dt * 6.5)
	yaw = wrapf(yaw - turning * dt, -PI, PI)
	for k in trampled.keys():
		trampled[k] -= dt
		if trampled[k] <= 0.0:
			trampled.erase(k)
