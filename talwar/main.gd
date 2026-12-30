extends Node3D
## Runs the menus, camera, controls, sound and pictures around a Battle.

const LEVELS := [["Recruit", 0.15, 0.6], ["Soldier", 0.45, 0.85], ["Veteran", 0.78, 1.0]]
const SIZES := [["Duel: 1 v 1", 1, 1], ["Skirmish: 10 v 10", 10, 10], ["Battle: 25 v 25", 25, 25]]
const CONTROLS := "Move  W A S D
Attack  Move the mouse in a direction, hold the left button to draw back, let go to strike.
             Right or left cuts from that side, up chops down, down thrusts.
Block  Hold the right button and move the mouse to the side the blow is coming from.
             Up stops an overhead, down stops a thrust.
Feint  Press block while your sword is drawn back.
Orders  F1 Hold here   F2 Follow me   F3 Charge
Pause  Esc"

var battle: Battle
var views: Array[FighterView] = []
var playing := false
var over := false
var over_for := 0.0
var level := 1
var size_pick := 0
var easy_block := false
var warnings := true
var sensitivity := 1.0
var volume := 0.8

var cam := Camera3D.new()
var look := 0.0
var tilt := -0.23
var shake := 0.0
var flick := Vector2.ZERO
var last_dir := Combat.Dir.RIGHT
var hud := Hud.new()
var menu := PanelContainer.new()
var sounds := {}
var voices: Array[AudioStreamPlayer3D] = []
var next_voice := 0
var drums := AudioStreamPlayer.new()
var horn := AudioStreamPlayer.new()
var bot := false              ## the computer plays for you; used for testing
var world := Node3D.new()


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	_load_settings()
	add_child(Field.new())
	add_child(world)
	add_child(cam)
	cam.fov = 68
	cam.near = 0.08
	cam.far = 420
	cam.position = Vector3(-7, 2.2, -9)
	cam.look_at(Vector3(0, 1.5, 12))
	var layer := CanvasLayer.new()
	add_child(layer)
	hud.game = self
	layer.add_child(hud)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(centre)
	centre.add_child(menu)
	for n in ["clang", "hit", "whoosh", "step"]:
		sounds[n] = range(3).map(func(i): return load("res://assets/sounds/%s%d.wav" % [n, i]))
	sounds.fall = [load("res://assets/sounds/fall.wav")]
	for i in 24:
		var v := AudioStreamPlayer3D.new()
		v.unit_size = 5.0
		v.max_distance = 60.0
		add_child(v)
		voices.append(v)
	var loop: AudioStreamWAV = load("res://assets/sounds/drums.wav")
	loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
	loop.loop_end = int(loop.get_length() * loop.mix_rate)
	drums.stream = loop
	drums.volume_db = -15
	add_child(drums)
	horn.stream = load("res://assets/sounds/horn.wav")
	horn.volume_db = -9
	add_child(horn)
	_apply_volume()
	_title()
	_test_options()


# --- Menus ---------------------------------------------------------------

func _panel(title: String, sub := "") -> VBoxContainer:
	for c in menu.get_children():
		menu.remove_child(c)
		c.queue_free()
	menu.show()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.10, 0.07, 0.05, 0.90)
	sb.border_color = Color(0.80, 0.58, 0.22)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(26)
	menu.add_theme_stylebox_override("panel", sb)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	box.custom_minimum_size.x = 620
	menu.add_child(box)
	_label(box, title, 38, Hud.GOLD, true)
	if sub != "":
		_label(box, sub, 16, Color(0.9, 0.84, 0.74), true)
	return box


func _label(box: Control, text: String, px: int, colour := Hud.INK, centre := false) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", colour)
	if centre:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(l)


func _button(box: Control, text: String, act: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size.y = 40
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(act)
	box.add_child(b)
	return b


func _choice(box: Control, name_: String, options: Array, now: int, act: Callable) -> void:
	var row := HBoxContainer.new()
	box.add_child(row)
	var l := Label.new()
	l.text = name_
	l.custom_minimum_size.x = 190
	row.add_child(l)
	var group := ButtonGroup.new()
	for i in options.size():
		var b := _button(row, options[i], act.bind(i))
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = i == now


func _slider(box: Control, name_: String, now: float, low: float, high: float, act: Callable) -> void:
	var row := HBoxContainer.new()
	box.add_child(row)
	var l := Label.new()
	l.text = name_
	l.custom_minimum_size.x = 190
	row.add_child(l)
	var s := HSlider.new()
	s.min_value = low
	s.max_value = high
	s.step = 0.05
	s.value = now
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.custom_minimum_size.y = 28
	s.value_changed.connect(act)
	row.add_child(s)


func _title() -> void:
	playing = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	drums.stop()
	var box := _panel("TALWAR", "Combat test. Rough art, sword fighting only.")
	_choice(box, "Fight", SIZES.map(func(s): return s[0]), size_pick, func(i): size_pick = i)
	_choice(box, "Enemies", LEVELS.map(func(s): return s[0]), level, func(i): level = i)
	_options(box)
	_button(box, "FIGHT", start).grab_focus()
	_button(box, "How to fight", _help)
	_button(box, "Quit", func(): get_tree().quit())


func _options(box: Control) -> void:
	_choice(box, "Block direction", ["I choose it", "Automatic"], int(easy_block), func(i): easy_block = i == 1; _save_settings())
	_choice(box, "Red warning arrow", ["Off", "On"], int(warnings), func(i): warnings = i == 1; _save_settings())
	_slider(box, "Mouse speed", sensitivity, 0.2, 3.0, func(v): sensitivity = v; _save_settings())
	_slider(box, "Sound", volume, 0.0, 1.0, func(v): volume = v; _apply_volume(); _save_settings())


func _help() -> void:
	var box := _panel("How to fight")
	_label(box, CONTROLS, 17)
	_button(box, "Back", _pause_menu if playing else _title).grab_focus()


func _pause_menu() -> void:
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var box := _panel("Paused")
	_options(box)
	_button(box, "Carry on", _resume).grab_focus()
	_button(box, "How to fight", _help)
	_button(box, "Start again", start)
	_button(box, "Main menu", _title)


func _resume() -> void:
	menu.hide()
	get_tree().paused = false
	flick = Vector2.ZERO
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _finish() -> void:
	over = true
	var won := battle.winner() == 0
	for v in views:
		if v.f.alive():
			v.cheer = true
	hud.say("Victory!" if won else "Defeat", 3.0)
	horn.play()


func _result() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var won := battle.winner() == 0
	var me := battle.player
	var box := _panel("Victory" if won else "Defeat", "%d of your side standing, %d of theirs." % [battle.count(0), battle.count(1)])
	_label(box, "You: %d killed, %d blows landed, %d blocked, in %d seconds." % [me.kills, me.hits_landed, me.blocks_made, int(battle.time)], 18, Hud.INK, true)
	_button(box, "Fight again", start).grab_focus()
	_button(box, "Main menu", _title)


func _load_settings() -> void:
	var c := ConfigFile.new()
	if c.load("user://settings.cfg") == OK:
		easy_block = c.get_value("play", "easy_block", easy_block)
		warnings = c.get_value("play", "warnings", warnings)
		sensitivity = c.get_value("play", "sensitivity", sensitivity)
		volume = c.get_value("play", "volume", volume)


func _save_settings() -> void:
	var c := ConfigFile.new()
	for k in ["easy_block", "warnings", "sensitivity", "volume"]:
		c.set_value("play", k, get(k))
	c.save("user://settings.cfg")


func _apply_volume() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume, 0.0001)))


# --- The fight -----------------------------------------------------------

func start() -> void:
	for v in views:
		v.queue_free()
	views.clear()
	battle = Battle.new(randi())
	battle.damage_to_player = LEVELS[level][2]
	battle.line_up(SIZES[size_pick][1], SIZES[size_pick][2], LEVELS[level][1], true, 12.0 if size_pick == 0 else 34.0)
	if bot:
		battle.brains[battle.player.id] = Brain.new(battle.player, 5)
	for f in battle.fighters:
		var v := FighterView.new()
		world.add_child(v)
		v.setup(f)
		views.append(v)
	look = battle.player.yaw
	tilt = -0.23
	playing = true
	over = false
	over_for = 0.0
	menu.hide()
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	hud.log_lines.clear()
	hud.say("Defeat your opponent" if size_pick == 0 else "Charge!", 2.0)
	horn.play()
	drums.play()
	_camera(1.0)


func _input(e: InputEvent) -> void:
	if not playing or get_tree().paused:
		return
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var m: Vector2 = e.relative
		look -= m.x * 0.0028 * sensitivity
		tilt = clampf(tilt - m.y * 0.0024 * sensitivity, -0.9, 0.7)
		flick += m
		var me := battle.player
		if me and me.alive() and me.state == Fighter.State.BLOCK and not easy_block and flick.length() > 14.0:
			last_dir = Combat.direction_from_mouse(flick, last_dir)
			me.block(last_dir)


func _unhandled_input(e: InputEvent) -> void:
	if not playing:
		return
	if e.is_action_pressed("ui_cancel") and not over:
		if get_tree().paused:
			_resume()
		else:
			_pause_menu()
		get_viewport().set_input_as_handled()
		return
	if get_tree().paused or battle.player == null or not battle.player.alive():
		return
	if e is InputEventKey and e.pressed and not e.echo and battle.fighters.size() > 2:
		var o: int = {KEY_F1: Battle.Order.HOLD, KEY_F2: Battle.Order.FOLLOW, KEY_F3: Battle.Order.CHARGE}.get(e.keycode, -1)
		if o >= 0:
			battle.give(o)
			hud.say(Battle.ORDER_NAMES[o] + "!", 1.2)
			horn.play()


func _physics_process(dt: float) -> void:
	if not playing or get_tree().paused:
		return
	var me := battle.player
	var wish := Vector2.ZERO
	if not bot and me.alive():
		wish = Vector2(float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
			float(Input.is_physical_key_pressed(KEY_W)) - float(Input.is_physical_key_pressed(KEY_S)))
		_sword(me)
		me.pitch = clampf(tilt + 0.23, -0.6, 0.6)
	battle.step(dt, wish, look)
	_show_events()
	if not over and battle.winner() >= 0:
		_finish()
	if over:
		var was := over_for
		over_for += dt
		if was < 3.2 and over_for >= 3.2:
			_result()


var _left := false
var _right := false
var _want_attack := 0.0

func _sword(me: Fighter) -> void:
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	var left := Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	var right := Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	_want_attack -= get_physics_process_delta_time()
	if right:
		if me.state != Fighter.State.BLOCK:
			var d := last_dir
			if easy_block:
				var threat := battle.threat_to(me)
				d = Combat.block_for(threat.dir) if threat else Combat.Dir.LEFT
			else:
				d = Combat.direction_from_mouse(flick, last_dir)
			if me.block(d):
				last_dir = d
		elif easy_block:
			var threat := battle.threat_to(me)
			if threat:
				me.block(Combat.block_for(threat.dir))
	elif me.state == Fighter.State.BLOCK:
		me.lower()
	if left and not _left:
		last_dir = Combat.direction_from_mouse(flick, last_dir)
		_want_attack = 0.25   # a click slightly too early still counts
	if _want_attack > 0.0 and not right and me.attack(last_dir):
		_want_attack = 0.0
	if not left and me.state == Fighter.State.DRAW:
		me.release()
	_left = left
	_right = right


func _show_events() -> void:
	for e in battle.events:
		var who: Fighter = e.who
		var mine: bool = who.is_player or (e.has("on") and e.on.is_player)
		match e.what:
			"swing":
				_sound("whoosh", who.pos + Vector3(0, 1.4, 0), -8.0 if who.is_player else -13.0)
			"block":
				_sound("clang", e.at, 2.0 if mine else -5.0)
				_burst(e.at, Color(1.0, 0.80, 0.35), 10, 3.4, 0.022, true)
				if mine:
					shake = maxf(shake, 0.35)
			"hit":
				_sound("hit", e.at, 2.0 if mine else -5.0)
				_burst(e.at, Color(0.42, 0.02, 0.01), 14, 2.4, 0.03, false)
				views[e.on.id].on_hit(e.head)
				if e.on.is_player:
					hud.hurt = 1.0
					shake = maxf(shake, 0.9)
				elif who.is_player:
					shake = maxf(shake, 0.3)
					hud.add_log("%d damage, %s%s" % [int(e.amount), Combat.DIR_NAMES[who.dir], ", to the head" if e.head else ""], Hud.GOLD)
				if e.dead:
					_sound("fall", e.on.pos, -3.0)
					if who.is_player:
						hud.say("Enemy down", 0.9)
					elif e.on.is_player:
						hud.say("You have fallen", 2.5)
	battle.events.clear()


func _sound(n: String, at: Vector3, db: float) -> void:
	var v := voices[next_voice]
	next_voice = (next_voice + 1) % voices.size()
	v.stream = sounds[n].pick_random()
	v.pitch_scale = randf_range(0.92, 1.09)
	v.volume_db = db
	v.position = at
	v.play()


func _burst(at: Vector3, colour: Color, n: int, speed: float, size: float, glow: bool) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = n
	p.lifetime = 0.45
	p.direction = Vector3.UP
	p.spread = 85
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, -9, 0)
	var m := SphereMesh.new()
	m.radius = size
	m.height = size * 2
	m.radial_segments = 5
	m.rings = 3
	var mat := StandardMaterial3D.new()
	mat.albedo_color = colour
	if glow:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.material = mat
	p.mesh = m
	world.add_child(p)
	p.global_position = at
	p.emitting = true
	p.finished.connect(p.queue_free)


func _process(dt: float) -> void:
	flick = flick.lerp(Vector2.ZERO, 1.0 - exp(-dt * 7.0))
	if not playing or get_tree().paused:
		return
	for v in views:
		v.sync(dt, 1.0)
		if v.step_due and v.position.distance_squared_to(cam.position) < 200.0:
			_sound("step", v.position, -14.0 if v.f.is_player else -19.0)
	_camera(dt)


func _camera(dt: float) -> void:
	var me := battle.player
	if bot:
		look = lerp_angle(look, me.yaw, 1.0 - exp(-dt * 5.0))
	shake = move_toward(shake, 0.0, dt * 3.0)
	var ahead := Vector3(sin(look) * cos(tilt), sin(tilt), cos(look) * cos(tilt))
	var side := Vector3(-cos(look), 0, sin(look))
	var up_by := 2.12 if me.alive() else 2.6
	var back := 2.6 if me.alive() else 4.2
	var at := me.pos + Vector3(0, up_by, 0) + side * 0.45 - ahead * back
	at.y = maxf(at.y, 0.3)
	at += Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 0.035 * shake * shake
	cam.position = cam.position.lerp(at, 1.0 - exp(-dt * 26.0))
	cam.look_at(cam.position + ahead)
	for v in views:   # nobody's back fills the screen
		v.visible = v.f.is_player or cam.position.distance_squared_to(v.position + Vector3(0, 1.5, 0)) > 1.5


# --- Testing from the command line: -- --bot --fight=1 --shots=folder ----

func _test_options() -> void:
	var args := OS.get_cmdline_user_args()
	for a in args:
		if a == "--bot":
			bot = true
		if a.begins_with("--fight="):
			size_pick = int(a.trim_prefix("--fight="))
			start.call_deferred()
		if a == "--help-page":
			_help()
		if a.begins_with("--shots="):
			_shots(a.trim_prefix("--shots="))


func _shots(folder: String) -> void:
	# Skips drawing between pictures. Needs --fixed-fps 60, and would have to go if the game used GPU particles.
	for i in 18:
		RenderingServer.render_loop_enabled = false
		var from := Time.get_ticks_usec()
		for n in 40:
			await get_tree().process_frame
		var each := (Time.get_ticks_usec() - from) / 40000.0
		RenderingServer.render_loop_enabled = true
		for n in 4:
			await RenderingServer.frame_post_draw
		print("game logic %.1f ms a frame, %d draw calls, %d triangles" % [each, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
		get_viewport().get_texture().get_image().save_png("%s/%02d.png" % [folder, i])
	get_tree().quit()
