class_name Studio
extends Control
## A portrait painted from the person who fights: lamp on one side, a cool edge on the other, a dark hall behind.

var view := SubViewport.new()
var who: Person
var face := {}
var hat := ""
var live := false
var look_sex := "m"
var turn := 0.0
var left := 8          ## pictures still to take before it rests
var pic := TextureRect.new()


## look: as for People.make, with own in it. live: keep moving, and let the mouse turn the head.
func setup(look: Dictionary, wide: float, live_ := false) -> Studio:
	live = live_
	look_sex = look.own.sex
	custom_minimum_size = Vector2(wide, wide * 1.2)
	view.size = Vector2i(480, 576)
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	add_child(view)
	who = Person.new()
	view.add_child(who)
	who.setup(look)
	who.play("idle-a")
	face = who.face
	hat = look.get("hat", "")
	_room()
	pic.texture = view.get_texture()
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.position = Vector2(wide * .035, wide * 1.2 * .035)
	pic.size = Vector2(wide * .93, wide * 1.2 * .95)
	var m := ShaderMaterial.new()
	m.shader = Look.shader(PAINT)
	pic.material = m
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(pic)
	var f := TextureRect.new()
	f.texture = Kit.tex("ui/arch_f.png" if look.own.sex == "f" else "ui/arch.png")
	f.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	f.size = Vector2(wide, wide * 1.2)
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(f)
	return self


func _room() -> void:
	var good := Look.rich()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.05, 0.035, 0.03)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.50, 0.44) if good else Color(0.56, 0.52, 0.50)
	env.ambient_light_energy = 0.5
	env.tonemap_mode = Environment.TONE_MAPPER_ACES if good else Environment.TONE_MAPPER_FILMIC
	env.ssao_enabled = good
	env.ssao_radius = 0.12
	var we := WorldEnvironment.new()
	we.environment = env
	view.add_child(we)
	for l in [[Vector3(-22, -38, 0), Color(1.0, 0.90, 0.80), 0.90, true], [Vector3(-12, 158, 0), Color(0.62, 0.74, 1.0), 0.8, false], [Vector3(-5, 50, 0), Color(1.0, 0.62, 0.40), 0.35, false]]:
		var s := DirectionalLight3D.new()
		s.rotation_degrees = l[0]
		s.light_color = l[1] if good else (l[1] as Color).lerp(Color.WHITE, 0.62)      # the simple renderer mixes colours harder
		s.light_energy = l[2] * (1.0 if good else 0.40)
		s.shadow_enabled = l[3]
		s.directional_shadow_max_distance = 6.0
		s.shadow_bias = 0.02
		view.add_child(s)
	var back := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(3.4, 3.4)
	back.mesh = q
	var bm := StandardMaterial3D.new()
	bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.albedo_texture = Kit.tex("scenes/darbar.jpg")
	bm.albedo_color = Color(0.30, 0.24, 0.22)
	back.material_override = bm
	back.position = Vector3(0, 1.75, -2.2)
	view.add_child(back)
	var cam := Camera3D.new()
	cam.fov = 14.5
	view.add_child(cam)
	var y := 1.645 if look_sex == "m" else 1.62

	cam.look_at_from_position(Vector3(0, y + 0.01, 2.05), Vector3(0, y - 0.035, 0))
	who.rotation.y = -0.22


func _process(dt: float) -> void:
	if live:
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		# gentle in the middle, right round to the back of the head at the edges
		var x := clampf(get_local_mouse_position().x / size.x * 2.0 - 1.0, -1.0, 1.0)
		var w := x * (0.7 + 2.2 * x * x) if Rect2(Vector2.ZERO, size).has_point(get_local_mouse_position()) else -0.22
		turn = lerpf(turn, w, 1.0 - exp(-dt * 6.0))
		who.rotation.y = turn
		return
	left -= 1
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS if left > 0 else SubViewport.UPDATE_DISABLED
	if left == 6 and who.player:
		who.player.speed_scale = 0.0
	set_process(left > 0)


## Soft brush strokes, so it sits beside the painted portraits. Each dot takes the calmest of four patches round it.
const PAINT := "
shader_type canvas_item;
void fragment() {
	vec2 px = 1.0 / vec2(480.0, 576.0);
	vec3 best = vec3(0.0); float low = 9.0;
	for (int q = 0; q < 4; q++) {
		vec2 s = vec2(q % 2 == 0 ? 1.0 : -1.0, q < 2 ? 1.0 : -1.0);
		vec3 a = vec3(0.0); vec3 b = vec3(0.0);
		for (int i = 0; i < 3; i++) for (int j = 0; j < 3; j++) { vec3 c = texture(TEXTURE, UV + vec2(float(i), float(j)) * s * px).rgb; a += c; b += c * c; }
		a /= 9.0; vec3 v = abs(b / 9.0 - a * a); float e = v.r + v.g + v.b;
		if (e < low) { low = e; best = a; }
	}
	best = mix(best, texture(TEXTURE, UV).rgb, 0.25);
	float grain = fract(sin(dot(floor(UV * vec2(480.0, 576.0) * 0.5), vec2(12.9898, 78.233))) * 43758.5);
	best *= 0.97 + 0.06 * grain;
	vec2 d = UV - vec2(0.5, 0.42);
	best *= 1.0 - smoothstep(0.32, 0.80, length(d)) * 0.65;
	COLOR = vec4(pow(best, vec3(0.94)) * vec3(1.03, 1.0, 0.95), 1.0);
}"
