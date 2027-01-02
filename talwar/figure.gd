class_name Figure
extends Control
## A soldier head to foot, with everything he carries: the same man who'd stand in your line. Painted once, then left alone.

var view := SubViewport.new()
var man: FighterView
var left := 7


func setup(u: String, size_: Vector2) -> Figure:
	custom_minimum_size = size_
	size_flags_vertical = SIZE_SHRINK_BEGIN
	size_flags_horizontal = SIZE_SHRINK_CENTER
	view.size = Vector2i(size_ * 1.6)
	view.own_world_3d = true
	view.transparent_bg = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	var d := Army.man(u)
	d.gear = Army.outfit(u, 0.37)
	d.roll = 0.37
	var f := Fighter.new()
	f.look = d
	f.id = absi(hash(u)) % 90
	f.equip(d.gear)
	man = FighterView.new()
	view.add_child(man)
	man.setup(f)
	if man.mount:
		view.add_child(man.mount)
	var cam := Camera3D.new()
	cam.fov = 24
	view.add_child(cam)
	var tall: bool = f.weapon.has("pole")
	var mid := Vector3(0, 1.02, 0) if f.horse == null else Vector3(0, 1.20, 0)
	var far := 5.9 if f.horse == null else 8.6
	if tall and f.horse == null:
		mid.y = 1.15
		far = 6.9
	cam.look_at_from_position(mid + Vector3(-0.42 if f.horse == null else -0.95, 0.10, 1.0).normalized() * far, mid)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 0, 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.72, 0.64, 0.60)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	view.add_child(we)
	for l in [[Vector3(-34, -42, 0), Color(1.0, 0.92, 0.80), 1.5], [Vector3(-12, 148, 0), Color(0.60, 0.74, 1.0), 0.9]]:
		var s := DirectionalLight3D.new()
		s.rotation_degrees = l[0]
		s.light_color = l[1]
		s.light_energy = l[2]
		view.add_child(s)
	var t := TextureRect.new()
	t.texture = view.get_texture()
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.size = size_
	t.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(t)
	return self


func _process(_dt: float) -> void:
	if left <= 0:
		return
	left -= 1
	man.sync(0.12, 1.0)
	if left == 0:
		view.render_target_update_mode = SubViewport.UPDATE_DISABLED
		man.process_mode = PROCESS_MODE_DISABLED
