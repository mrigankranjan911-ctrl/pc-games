class_name Hud
extends Control
## Health, the four-way sword compass, warnings, orders and the fight log.

var game
var hurt := 0.0
var hurt_from := 0.0
var note := ""
var note_left := 0.0
var log_lines: Array[Dictionary] = []
var vignette := GradientTexture2D.new()

const INK := Color(1.0, 0.95, 0.85)
const GOLD := Color(0.95, 0.74, 0.30)
const RED := Color(0.86, 0.20, 0.13)
const BLUE := Color(0.45, 0.78, 0.98)


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	vignette.fill = GradientTexture2D.FILL_RADIAL
	vignette.fill_from = Vector2(0.5, 0.5)
	vignette.fill_to = Vector2(1.05, 0.5)
	vignette.gradient = Gradient.new()
	vignette.gradient.offsets = PackedFloat32Array([0.0, 0.62, 1.0])
	vignette.gradient.colors = PackedColorArray([Color(0.6, 0, 0, 0), Color(0.6, 0, 0, 0), Color(0.6, 0.02, 0, 1)])


func say(text: String, secs := 2.0) -> void:
	note = text
	note_left = secs


func add_log(text: String, colour: Color) -> void:
	log_lines.push_front({text = text, colour = colour, left = 5.0})
	if log_lines.size() > 6:
		log_lines.pop_back()


func _process(dt: float) -> void:
	hurt = move_toward(hurt, 0.0, dt * 1.6)
	note_left -= dt
	for l in log_lines:
		l.left -= dt
	log_lines = log_lines.filter(func(l): return l.left > 0.0)
	queue_redraw()


func _text(at: Vector2, s: String, size_px: int, colour: Color, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0) -> void:
	var font := get_theme_default_font()
	draw_string_outline(font, at, s, align, width, size_px, 6, Color(0, 0, 0, 0.65 * colour.a))
	draw_string(font, at, s, align, width, size_px, colour)


func _arrow(centre: Vector2, d: int, far: float, big: float, colour: Color) -> void:
	var way: Vector2 = [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN][d]
	var side := Vector2(-way.y, way.x)
	var p := centre + way * far
	var pts := PackedVector2Array([p + way * big, p + side * big * 0.75, p - side * big * 0.75])
	draw_colored_polygon(pts, colour)
	draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[0]]), Color(0, 0, 0, 0.6 * colour.a), 1.5, true)


func _draw() -> void:
	var b: Battle = game.battle
	if b == null or not game.playing:
		return
	var me := b.player
	var mid := size / 2.0
	if hurt > 0.0:
		draw_texture_rect(vignette, Rect2(Vector2.ZERO, size), false, Color(1, 1, 1, hurt * 0.42))
	# Compass
	if me and me.alive():
		for d in 4:
			var on := false
			var c := Color(1, 1, 1, 0.16)
			if (me.state == Fighter.State.DRAW or me.state == Fighter.State.SWING) and me.dir == d:
				on = true
				c = GOLD if me.state == Fighter.State.SWING or me.t >= Combat.WINDUP else Color(GOLD, 0.55)
			elif me.state == Fighter.State.BLOCK and me.guard == d:
				on = true
				c = BLUE
			_arrow(mid, d, 30, 17 if on else 9, c)
		draw_circle(mid, 2.0, Color(1, 1, 1, 0.7))
		if game.warnings:
			var threat := b.threat_to(me)
			if threat:
				_arrow(mid, Combat.block_for(threat.dir), 62, 20, Color(RED, 0.95 if threat.state == Fighter.State.SWING else 0.65))
		# Health
		var w := 260.0
		var at := Vector2(28, size.y - 48)
		draw_rect(Rect2(at - Vector2(3, 3), Vector2(w + 6, 24)), Color(0, 0, 0, 0.55))
		draw_rect(Rect2(at, Vector2(w * me.hp / me.max_hp, 18)), RED.lerp(Color(0.55, 0.72, 0.28), me.hp / me.max_hp))
		draw_rect(Rect2(at - Vector2(3, 3), Vector2(w + 6, 24)), Color(GOLD, 0.7), false, 1.5)
		_text(at + Vector2(6, 14), "%d" % ceili(me.hp), 14, INK)
	# Numbers left
	var mine := b.count(0)
	var theirs := b.count(1)
	_text(Vector2(mid.x - 150, 38), str(mine), 26, FighterView.COLOURS[0].lightened(0.25), HORIZONTAL_ALIGNMENT_RIGHT, 130)
	_text(Vector2(mid.x - 20, 36), "v", 18, INK, HORIZONTAL_ALIGNMENT_CENTER, 40)
	_text(Vector2(mid.x + 20, 38), str(theirs), 26, FighterView.COLOURS[1].lightened(0.45), HORIZONTAL_ALIGNMENT_LEFT, 130)
	if mine > 1 or b.fighters.size() > 2:
		var line: String = "F1 Hold    F2 Follow    F3 Charge       Now: " + Battle.ORDER_NAMES[b.order]
		_text(Vector2(size.x - 420, size.y - 32), line, 15, Color(INK, 0.85), HORIZONTAL_ALIGNMENT_RIGHT, 392)
	for i in log_lines.size():
		_text(Vector2(28, 40 + i * 22), log_lines[i].text, 15, Color(log_lines[i].colour, clampf(log_lines[i].left, 0, 1)))
	if note_left > 0.0:
		_text(Vector2(0, size.y * 0.27), note, 26, Color(INK, clampf(note_left * 2.0, 0, 1)), HORIZONTAL_ALIGNMENT_CENTER, size.x)
