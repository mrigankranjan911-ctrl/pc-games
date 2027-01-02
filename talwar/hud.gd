class_name Hud
extends Control
## Health, the four-way sword compass, warnings, orders and the fight log.

var game
var hurt := 0.0
var parry_glow := 0.0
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


var mark_kind := ""
var mark_text := ""
var mark_left := 0.0
var foe: Fighter             ## the man you hit last, with his health over his head
var foe_left := 0.0
var from_way := 0.0          ## where the last blow on you came from
var from_left := 0.0
const MARKS := {flesh = Color(1.0, 0.95, 0.85), head = Color(1.0, 0.42, 0.25), kill = Color(0.95, 0.16, 0.10), armour = Color(0.72, 0.78, 0.86), block = Color(0.45, 0.78, 0.98), horse = Color(0.95, 0.74, 0.30)}


## A sign in the middle of the screen: your blow met something.
func mark(kind: String, text: String, on: Fighter = null) -> void:
	mark_kind = kind
	mark_text = text
	mark_left = 0.9 if kind == "kill" else 0.65
	if on:
		foe = on
		foe_left = 3.0


func struck_from(way: float) -> void:
	from_way = way
	from_left = 1.3


func _marks(mid: Vector2) -> void:
	if mark_left > 0.0:
		var c := Color(MARKS[mark_kind], clampf(mark_left * 3.0, 0.0, 1.0))
		var big := 1.0 + maxf(mark_left - 0.5, 0.0) * 1.6
		if mark_kind == "block":      # a bar: stopped
			for w in [[8.0, Color(0, 0, 0, c.a * 0.6)], [4.0, c]]:
				draw_line(mid + Vector2(-20, -22) * big, mid + Vector2(20, -22) * big, w[1], w[0])
		else:
			for q in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
				for w in [[7.0, Color(0, 0, 0, c.a * 0.6)], [3.5 if mark_kind != "kill" else 5.0, c]]:
					draw_line(mid + q * 9.0 * big, mid + q * (22.0 if mark_kind == "kill" else 17.0) * big, w[1], w[0])
		_text(mid + Vector2(34, -26), mark_text, 26 if mark_kind in ["head", "kill"] else 21, c)
	if from_left > 0.0:
		var a := -from_way - PI / 2.0
		draw_arc(mid, 118.0, a - 0.34, a + 0.34, 20, Color(RED, clampf(from_left, 0.0, 0.9)), 9.0, true)
	if foe and foe_left > 0.0 and foe.alive():
		var at: Vector3 = foe.pos + Vector3(0, 2.08 + foe.seat() + game.field.height(foe.pos.x, foe.pos.z) + foe.pos.y, 0)
		if not game.cam.is_position_behind(at):
			var p: Vector2 = game.cam.unproject_position(at) * size / Vector2(game.get_viewport().get_visible_rect().size)
			var fade := clampf(foe_left, 0.0, 1.0)
			draw_rect(Rect2(p - Vector2(35, 4), Vector2(70, 8)), Color(0, 0, 0, 0.6 * fade))
			draw_rect(Rect2(p - Vector2(34, 3), Vector2(68 * foe.hp / foe.max_hp, 6)), Color(RED, fade))


func add_log(text: String, colour: Color) -> void:
	log_lines.push_front({text = text, colour = colour, left = 5.0})
	if log_lines.size() > 6:
		log_lines.pop_back()


func _process(dt: float) -> void:
	hurt = move_toward(hurt, 0.0, dt * 1.6)
	parry_glow = move_toward(parry_glow, 0.0, dt * 2.5)
	note_left -= dt
	mark_left -= dt
	foe_left -= dt
	from_left -= dt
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


func _bar(at: Vector2, part: float, label: String, colour: Color) -> void:
	draw_rect(Rect2(at + Vector2(0, -11), Vector2(160, 13)), Color(0, 0, 0, 0.55))
	draw_rect(Rect2(at + Vector2(1, -10), Vector2(158 * clampf(part, 0.0, 1.0), 11)), colour)
	_text(at + Vector2(168, 1), label, 13, Color(INK, 0.8))


## The bow's sight closes as the string comes back.
func _cross(me: Fighter, mid: Vector2) -> void:
	var pull := clampf(me.t / me.windup(), 0.0, 1.0) if me.state == Fighter.State.DRAW else 0.0
	var gap := lerpf(26.0, 6.0, pull)
	var c := GOLD if pull >= 1.0 else Color(INK, 0.85)
	if me.weapon.has("gun") and not me.loaded:
		c = Color(INK, 0.35)
		draw_arc(mid, 20.0, -PI / 2.0, -PI / 2.0 + TAU * clampf(me.loading / me.weapon.load, 0.0, 1.0), 32, Color(GOLD, 0.8), 3.0, true)
	for way in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		draw_line(mid + way * gap, mid + way * (gap + 9.0), Color(0, 0, 0, 0.6), 4.0)
		draw_line(mid + way * gap, mid + way * (gap + 9.0), c, 2.0)


## The ring closes on the middle as a blow comes in. Block when it turns gold.
func _ring(b: Battle, me: Fighter, mid: Vector2) -> void:
	if me.state == Fighter.State.BLOCK:
		var k := clampf(1.0 - me.t / Combat.GUARD_TIME, 0.0, 1.0)
		if me.has_shield():      # up for as long as you hold it: a solid ring, open where the shield doesn't reach
			draw_arc(mid, 26.0, -PI / 2.0 - me.shield.arc, -PI / 2.0 + me.shield.arc, 40, Color(BLUE, 0.95), 4.0, true)
		elif k > 0.0:
			draw_arc(mid, 26.0, -PI / 2.0, -PI / 2.0 + TAU * k, 40, Color(BLUE, 0.95), 4.0, true)
		else:
			draw_arc(mid, 26.0, 0, TAU, 40, Color(0.6, 0.6, 0.6, 0.5), 2.0, true)
	elif me.guard_rest > 0.0:
		draw_arc(mid, 26.0, 0, TAU, 40, Color(0.6, 0.6, 0.6, 0.4), 2.0, true)
	if parry_glow > 0.0:
		draw_arc(mid, 26.0 + (1.0 - parry_glow) * 40.0, 0, TAU, 48, Color(1, 0.95, 0.7, parry_glow), 5.0, true)
	if not game.warnings:
		return
	for f in b.fighters:
		if f.team == me.team or not f.alive() or f.pos.distance_squared_to(me.pos) > 9.0 or absf(f.angle_to(me.pos)) > 0.8:
			continue
		var left := f.lands_in()
		if left > 0.9 or left < -0.02:
			continue
		var now := left <= Combat.GUARD_TIME - 0.05
		var perfect := left <= Combat.PARRY_TIME
		draw_arc(mid, 26.0 + maxf(left, 0.0) * 150.0, 0, TAU, 48, Color(1, 1, 1, 0.95) if perfect else (Color(GOLD, 0.95) if now else Color(RED, 0.75)), 3.5, true)
		var way := wrapf(me.angle_to(f.pos), -PI, PI)
		if absf(way) > 1.0:    # somebody behind you
			var p := mid + Vector2(sin(-way), -cos(way)) * 74.0
			draw_circle(p, 8.0, Color(RED, 0.9))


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
		if Gear.shoots(me.weapon):
			_cross(me, mid)
		for d in (0 if Gear.shoots(me.weapon) else 4):
			var on := false
			var c := Color(1, 1, 1, 0.16)
			if (me.state == Fighter.State.DRAW or me.state == Fighter.State.SWING) and me.dir == d:
				on = true
				c = GOLD if me.state == Fighter.State.SWING or me.t >= me.windup() else Color(GOLD, 0.55)
			_arrow(mid, d, 30, 17 if on else 9, c)
		draw_circle(mid, 2.0, Color(1, 1, 1, 0.7))
		_ring(b, me, mid)
		_marks(mid)
		# Health
		var w := 260.0
		var at := Vector2(28, size.y - 48)
		draw_rect(Rect2(at - Vector2(3, 3), Vector2(w + 6, 24)), Color(0, 0, 0, 0.55))
		draw_rect(Rect2(at, Vector2(w * me.hp / me.max_hp, 18)), RED.lerp(Color(0.55, 0.72, 0.28), me.hp / me.max_hp))
		draw_rect(Rect2(at - Vector2(3, 3), Vector2(w + 6, 24)), Color(GOLD, 0.7), false, 1.5)
		_text(at + Vector2(6, 14), "%d" % ceili(me.hp), 14, INK)
		var y := at.y - 14.0
		if me.horse:
			_bar(Vector2(28, y), me.horse.hp / me.horse.kind.hp, "Horse", Color("a5794a"))
			y -= 22.0
		if not me.shield.is_empty():
			_bar(Vector2(28, y), me.shield_hp / me.shield.hp, "Shield", Color("8a9aa8"))
			y -= 22.0
		var arms: String = me.weapon.name
		if Gear.shoots(me.weapon):
			arms += "   %d of %d %s" % [me.arrows, me.quiver, "shots" if me.weapon.has("gun") else "arrows"]
			if me.weapon.has("gun") and me.arrows > 0:
				arms += "   loaded" if me.loaded else "   loading %d%%" % int(100.0 * me.loading / me.weapon.load)
		if not me.other.is_empty():
			arms += "      Q: " + me.other.name
		_text(Vector2(28, y), arms, 15, Color(INK, 0.9))
		var can: String = game.offer()
		if can != "":
			_text(Vector2(0, size.y - 34), can, 18, GOLD, HORIZONTAL_ALIGNMENT_CENTER, size.x)
	# Numbers left
	var mine := b.count(0)
	var theirs := b.count(1)
	_text(Vector2(mid.x - 150, 38), str(mine), 26, FighterView.COLOURS[0].lightened(0.25), HORIZONTAL_ALIGNMENT_RIGHT, 130)
	_text(Vector2(mid.x - 20, 36), "v", 18, INK, HORIZONTAL_ALIGNMENT_CENTER, 40)
	_text(Vector2(mid.x + 20, 38), str(theirs), 26, FighterView.COLOURS[1].lightened(0.4), HORIZONTAL_ALIGNMENT_LEFT, 130)
	if b.fort and not b.fort.is_open():
		var gw := 220.0
		_text(Vector2(mid.x - 150, 66), "The gate", 15, Color(INK, 0.9), HORIZONTAL_ALIGNMENT_CENTER, 300)
		draw_rect(Rect2(mid.x - gw / 2.0 - 2, 74, gw + 4, 12), Color(0, 0, 0, 0.55))
		draw_rect(Rect2(mid.x - gw / 2.0, 76, gw * b.fort.door / 100.0, 8), Color("a5794a"))
	if mine > 1 or b.fighters.size() > 2:
		for i in 4:
			var g: int = i - 1
			var n := b.in_group(g) if g >= 0 else b.in_group(0) + b.in_group(1) + b.in_group(2)
			if n == 0 and g >= 0:
				continue
			var doing: String = Battle.ORDER_NAMES[b.orders[g]] if g >= 0 else ("" if b.orders[0] != b.orders[1] or b.orders[1] != b.orders[2] else Battle.ORDER_NAMES[b.orders[0]])
			var mine_: bool = game.who == g
			_text(Vector2(size.x - 420, size.y - 124 + i * 21), "%d  %s  %d   %s" % [i + 1, Battle.GROUPS[g] if g >= 0 else "Everybody", n, doing], 15, GOLD if mine_ else Color(INK, 0.7), HORIZONTAL_ALIGNMENT_RIGHT, 392)
		var line: String = "F1 Hold    F2 Follow    F3 Charge" + ("    F4 " + ("Fire" if b.guns.hold_fire else "Hold fire") if b.in_group(1) > 0 else "")
		_text(Vector2(size.x - 420, size.y - 30), line, 15, Color(INK, 0.85), HORIZONTAL_ALIGNMENT_RIGHT, 392)
	if game.app.speedo:
		_text(Vector2(size.x - 420, 28), "%d pictures a second, detail step %d of 6" % [Engine.get_frames_per_second(), Look.step + 1], 14, Color(INK, 0.8), HORIZONTAL_ALIGNMENT_RIGHT, 392)
	for i in log_lines.size():
		_text(Vector2(28, 40 + i * 22), log_lines[i].text, 15, Color(log_lines[i].colour, clampf(log_lines[i].left, 0, 1)))
	if note_left > 0.0:
		_text(Vector2(0, size.y * 0.27), note, 26, Color(INK, clampf(note_left * 2.0, 0, 1)), HORIZONTAL_ALIGNMENT_CENTER, size.x)
