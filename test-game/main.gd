extends Node2D

var rules := Rules.new()
var beep := AudioStreamPlayer.new()
var label := Label.new()


func _ready() -> void:
	RenderingServer.set_default_clear_color(Color("1b2230"))
	beep.stream = _make_beep()
	add_child(beep)
	label.position = Vector2(40, 30)
	label.add_theme_font_size_override("font_size", 30)
	add_child(label)
	_refresh()


func _physics_process(delta: float) -> void:
	if rules.step(_direction(), delta):
		beep.pitch_scale = 1.0 + rules.score * 0.12
		beep.play()
	_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_tree().quit()
	elif event.is_action_pressed("ui_accept"):
		rules = Rules.new()


func _direction() -> Vector2:
	var wasd := Vector2(
		float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
		float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W)))
	return wasd + Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")


func _refresh() -> void:
	if rules.won():
		label.text = "It works! Press Enter to play again, or Esc to quit."
	else:
		label.text = "Collect the dots: %d of %d     Move: arrow keys or WASD     Quit: Esc" % [
			rules.score, Rules.GOAL]
	queue_redraw()


func _draw() -> void:
	draw_rect(Rules.AREA, Color("26304a"))
	if not rules.won():
		draw_circle(rules.dot, Rules.DOT_RADIUS, Color("ffd166"))
	var size := Vector2.ONE * Rules.PLAYER_RADIUS * 2.0
	draw_rect(Rect2(rules.player - size / 2.0, size), Color("06d6a0"))


func _make_beep() -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = 22050
	var data := PackedByteArray()
	var count := 3300
	data.resize(count * 2)
	for i in count:
		var fade := 1.0 - float(i) / count
		data.encode_s16(i * 2, int(sin(TAU * 523.25 * i / 22050.0) * fade * 9000.0))
	wav.data = data
	return wav
