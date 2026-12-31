class_name Pace
## Lets a long job take a breath between pieces, so that the game goes on moving while a town's being built.
## In a hurry it never stops, and the whole job's done before the caller goes on.

var hurry := false
var slice := 6000               ## microseconds of work before it lets a frame through
var since := 0
var stopped := false
var gap := 1                   ## frames to let through each time
signal never

static func now() -> Pace:
	var p := Pace.new()
	p.hurry = true
	return p


func rest() -> void:
	if hurry or Time.get_ticks_usec() - since < slice:
		return
	for i in gap:
		await (Engine.get_main_loop() as SceneTree).process_frame
		if hurry:
			break
	if stopped:      # nobody wants it any more: the job stays asleep, and is thrown away
		await never
	since = Time.get_ticks_usec()
