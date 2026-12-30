class_name Crest
extends Control
## A painted shield for people whose portrait hasn't been made yet. The pattern comes from the name.

var who := ""


func make(name_: String, wide: float) -> Crest:
	who = name_
	custom_minimum_size = Vector2(wide, wide * 1.2)
	size_flags_horizontal = SIZE_SHRINK_BEGIN
	size_flags_vertical = SIZE_SHRINK_BEGIN
	return self


func _draw() -> void:
	var h := absi(hash(who))
	var hues := [Color("8f2f2a"), Color("2f5d50"), Color("284a7a"), Color("9a6a24"), Color("5f3570"), Color("35505c")]
	var a: Color = hues[h % 6]
	var b: Color = hues[(h / 7 + 1 + h % 6) % 6].lightened(0.25)
	var s := size
	var r := Rect2(s * 0.035, s * 0.93)
	draw_rect(r, Color("1d1214"))
	var c := s * Vector2(0.5, 0.48)
	var R := s.x * 0.36
	draw_circle(c, R * 1.12, Kit.GOLD.darkened(0.25))
	draw_circle(c, R * 1.04, a)
	match h / 11 % 4:
		0:
			for i in 8:
				var d := Vector2.from_angle(TAU * i / 8)
				draw_colored_polygon(PackedVector2Array([c, c + d.rotated(0.2) * R, c + d.rotated(-0.2) * R]), b)
		1: draw_circle(c, R * 0.62, b)
		2: draw_colored_polygon(PackedVector2Array([c + Vector2(0, -R * 0.8), c + Vector2(R * 0.6, 0), c + Vector2(0, R * 0.8), c + Vector2(-R * 0.6, 0)]), b)
		3:
			draw_circle(c, R * 0.66, b)
			draw_circle(c + Vector2(R * 0.24, 0), R * 0.56, a)
	for i in 4:      # the four bosses of a dhal
		draw_circle(c + Vector2.from_angle(PI / 4 + i * PI / 2) * R * 0.42, R * 0.09, Kit.GOLD)
	if s.x > 120:
		draw_string(Kit.head, Vector2(0, s.y * 0.94), who.split(" ")[0], HORIZONTAL_ALIGNMENT_CENTER, s.x, int(s.x * 0.10), Kit.GOLD)
	draw_texture_rect(Kit.tex("ui/arch.png"), Rect2(Vector2.ZERO, s), false)
