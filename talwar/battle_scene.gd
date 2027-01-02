class_name BattleScene
extends Node3D
## One battle on the field: camera, controls, sound and pictures around the Battle rules.
## spec: {mine: [men], theirs: [men], hero: {}, land, place, seed, colours: [2], title, harm, warning, skill}

signal ended(result: Dictionary)

var app
var spec := {}
var battle: Battle
var views: Array[FighterView] = []
var field: Field
var playing := false
var paused := false
var over := false
var over_for := 0.0
var done := false
var ground := 0.0

var easy_block: bool:
	get: return app.easy_block
var warnings: bool:
	get: return app.warnings
var sensitivity: float:
	get: return app.sensitivity
var bot: bool:
	get: return app.bot

var cam := Camera3D.new()
var look := 0.0
var tilt := -0.23
var shake := 0.0
var saddle := 0.0
var pull := 0.0
var flick := Vector2.ZERO
var last_dir := Combat.Dir.RIGHT
var hud := Hud.new()
var layer := CanvasLayer.new()
var sounds := {}
var voices: Array[AudioStreamPlayer3D] = []
var next_voice := 0
var drums := AudioStreamPlayer.new()
var horn := AudioStreamPlayer.new()
var world := Node3D.new()
var hits := Hits.new()
var knock := AudioStreamPlayer.new()


func _ready() -> void:
	if spec.has("siege"):
		town = Town.new()
		town.id = spec.siege.city
		town.land = spec.land
		town.size = spec.siege.size
		town.seed_ = absi(hash(town.id)) % 99991
		town.siege = true
		add_child(town)
		field = town.field
		field.colours = spec.get("colours", FighterView.COLOURS)
	else:
		field = Field.new()
	field.land = spec.get("land", "plains")
	field.wet = spec.get("rain", false)
	field.place = spec.get("place", "")
	field.seed_ = spec.get("seed", 1526)
	field.colours = spec.get("colours", FighterView.COLOURS)
	FighterView.COLOURS = field.colours
	if town == null:
		add_child(field)
	add_child(world)
	add_child(cam)
	cam.fov = 68
	cam.near = 0.08
	cam.far = 460
	cam.current = true
	add_child(layer)
	hud.game = self
	layer.add_child(hud)
	add_child(hits)
	add_child(knock)
	sounds.mark = [load("res://assets/sounds/mark0.wav"), load("res://assets/sounds/mark1.wav")]
	for n in ["clang", "hit", "whoosh", "step", "flesh", "mail", "helm"]:
		sounds[n] = range(3).map(func(i): return load("res://assets/sounds/%s%d.wav" % [n, i]))
	sounds.fall = [load("res://assets/sounds/fall.wav")]
	sounds.fizz = [load("res://assets/sounds/fizz.wav")]
	sounds.ram = range(2).map(func(i): return load("res://assets/sounds/ram%d.wav" % i))
	sounds.shot = range(3).map(func(i): return load("res://assets/sounds/shot%d.wav" % i))
	sounds.cannon = range(2).map(func(i): return load("res://assets/sounds/cannon%d.wav" % i))
	for i in 24:
		var v := AudioStreamPlayer3D.new()
		v.unit_size = 5.0
		v.max_distance = 120.0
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

	battle = Battle.new(spec.get("seed", randi()))
	battle.damage_to_player = spec.get("harm", 0.85)
	battle.warning = spec.get("warning", 0.42)
	battle.at_once = spec.get("at_once", 1)
	battle.breather = spec.get("breather", 0.9)
	battle.level_skill = spec.get("skill", 0.0)
	if town:
		battle.line_up_siege(Fort.new(town.half, town.wall_h, town.street, town.M.solids, spec.siege.prep), spec.mine, spec.theirs, spec.hero)
		_works()
	elif spec.get("place", "") == "deck":
		battle.deck = true
		battle.cap = 13
		for m: Dictionary in spec.mine + spec.theirs + [spec.hero]:      # the horses are in the hold
			if m.get("gear", {}).get("horse", "") != "":
				m.gear = m.gear.duplicate()
				m.gear.horse = ""
		battle.line_up_from(spec.mine, spec.theirs, spec.hero, 9.0)
	else:
		battle.line_up_from(spec.mine, spec.theirs, spec.hero, 12.0 if spec.mine.size() + spec.theirs.size() < 4 else 40.0)
	battle.guns.rain = spec.get("rain", false)
	if battle.fort and spec.siege.prep == "guns":
		battle.fort.door = maxf(0.0, 30.0 - 10.0 * spec.siege.get("cannon", 0))      # your own guns have been at it too
	if battle.guns.rain:
		world.add_child(Rain.new())
		_shout.call_deferred("rain")
		var pour: AudioStreamWAV = load("res://assets/sounds/rain.wav")
		pour.loop_mode = AudioStreamWAV.LOOP_FORWARD
		pour.loop_end = int(pour.get_length() * pour.mix_rate)
		var p := AudioStreamPlayer.new()
		p.stream = pour
		p.volume_db = -10
		add_child(p)
		p.play()
		smoke.paint.set_shader_parameter("tint", Color(0.66, 0.68, 0.70))
	add_child(smoke)
	if not town:
		for team in 2:
			var many: int = spec.get("cannon", [0, 0])[team]
			for i in many:
				var side := -1.0 if team == 0 else 1.0
				var c := battle.guns.add_cannon(team, Vector3((i - (many - 1) / 2.0) * 5.0 + 2.5, 0, side * 27.0))
				var v := CannonView.new()
				world.add_child(v)
				v.setup(c)
				cannon.append(v)
	if bot:
		battle.brains[battle.player.id] = Brain.new(battle.player, 5)
	for f in battle.fighters:
		_view(f)
	_baggage()
	look = battle.player.yaw
	playing = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	hud.say(spec.get("title", "Charge!"), 2.5)
	horn.play()
	drums.play()
	_camera(1.0)


var town: Town
var smoke := Smoke.new()
var cannon: Array[CannonView] = []
var laying := -1             ## the cannon you have your hands on
var who := -1                ## the men your next order is for: -1 everybody, or a group
var ram: Node3D
var leaves: Array[Node3D] = []
var fallen_door := 0.0
var aside := 0.0

## The gate's two leaves, and the ram.
func _works() -> void:
	var fort := battle.fort
	for q: float in [-1.0, 1.0]:
		var hinge := Node3D.new()
		hinge.position = Vector3(q * Fort.OPEN_W / 2.0, 0, -fort.half.y)
		add_child(hinge)
		var m := Masonry.new()
		m.box(Vector3(-q * 1.3, 0, 0), Vector3(2.58, 6.7, 0.32), Color(0.40, 0.25, 0.14), Masonry.WOOD)
		for y: float in [0.7, 2.6, 4.5]:
			m.box(Vector3(-q * 1.3, y, -0.02), Vector3(2.56, 0.26, 0.42), Color(0.25, 0.23, 0.22))
			for x in 4:       # spikes against elephants
				m.lathe(Vector3(-q * (0.4 + x * 0.6), y + 0.8, -0.16), [Vector2(0.10, -0.08), Vector2(0.10, 0.08), Vector2(0.0, 0.08)], 6, Color(0.30, 0.28, 0.27))
		m.meshes(hinge)
		leaves.append(hinge)
		if fort.is_open():
			hinge.rotation = Vector3(PI / 2.0, 0, 0) if spec.siege.prep == "mine" else Vector3(0, q * 1.7, 0)
	if fort.is_open():
		fallen_door = 9.0
		return
	ram = Node3D.new()
	add_child(ram)
	var m := Masonry.new()
	var wood := Color(0.44, 0.29, 0.17)
	if spec.siege.prep == "ram" or spec.siege.prep == "guns":
		for x: float in [-1.75, 1.75]:
			for z: float in [-2.4, 2.4]:
				m.box(Vector3(x, 0.3, z), Vector3(0.18, 2.5, 0.18), wood, Masonry.WOOD)
				m.solids.clear()
			m.box(Vector3(x, 0.45, 0), Vector3(0.2, 0.22, 5.6), wood, Masonry.WOOD)
			m.quad(Vector3(x * 1.25, 2.6, -3.0), Vector3(x * 1.25, 2.6, 3.0), Vector3(0, 3.6, 3.0), Vector3(0, 3.6, -3.0), Vector3(signf(x) * 0.5, 0.86, 0), Color(0.52, 0.38, 0.26), Masonry.CLOTH)
	m.meshes(ram)
	for x: float in [-1.75, 1.75]:
		for z: float in [-1.9, 1.9]:
			var wheel := MeshInstance3D.new()
			var c := CylinderMesh.new()
			c.top_radius = 0.5
			c.bottom_radius = 0.5
			c.height = 0.16
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color(0.34, 0.22, 0.13)
			c.material = mat
			wheel.mesh = c
			wheel.rotation.z = PI / 2.0
			wheel.position = Vector3(x + signf(x) * 0.12, 0.5, z)
			wheel.name = "wheel%d%d" % [x, z]
			ram.add_child(wheel)
	var log_ := Node3D.new()
	log_.name = "log"
	ram.add_child(log_)
	var beam := MeshInstance3D.new()
	var b := CylinderMesh.new()
	b.top_radius = 0.24
	b.bottom_radius = 0.30
	b.height = 6.4
	var bark := StandardMaterial3D.new()
	bark.albedo_color = Color(0.36, 0.24, 0.15)
	bark.roughness = 1.0
	b.material = bark
	beam.mesh = b
	beam.rotation.x = PI / 2.0
	log_.add_child(beam)
	var cap := MeshInstance3D.new()
	var k := SphereMesh.new()
	k.radius = 0.36
	k.height = 0.8
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.24, 0.23, 0.23)
	iron.metallic = 0.6
	iron.roughness = 0.5
	k.material = iron
	cap.mesh = k
	cap.position.z = 3.2
	log_.add_child(cap)
	log_.position.y = 1.25


func _siege_view(dt: float) -> void:
	var fort := battle.fort
	if ram:
		if fort.is_open():
			aside = minf(1.0, aside + dt * 0.4)
		var a := smoothstep(0.0, 1.0, aside)
		ram.position = Vector3(5.6 * smoothstep(0.35, 1.0, a), field.height(0, fort.ram_z), fort.ram_z - 5.0 * a)
		(ram.get_node("log") as Node3D).position.z = 0.5 + sin(fort.ram_swing * PI) * 1.1 - (0.7 * clampf(fort.ram_clock - 0.8, 0.0, 1.2))
	if fort.is_open() and fallen_door < 1.0:
		fallen_door = minf(1.0, fallen_door + dt * 1.6)
		for i in 2:
			var q := -1.0 if i == 0 else 1.0
			leaves[i].rotation = Vector3(fallen_door * fallen_door * PI / 2.0 * 0.97, q * fallen_door * 0.25, 0)


func _view(f: Fighter) -> void:
	var v := FighterView.new()
	world.add_child(v)
	v.setup(f)
	if v.mount:
		world.add_child(v.mount)
	views.append(v)


var strays: Array = []       ## horses without riders
var flying := {}             ## arrow id -> model
var on_ground := {}          ## arrow id -> model, for the ones you can pick up

func _lose_horse(who: Fighter, dead: bool) -> void:
	var m := views[who.id].unhorse()
	if m == null:
		return
	m.at = who.pos
	strays.append(m)
	if dead:
		m.fall()
	else:
		m.gone = 0.0


var trails: Trails

func _arrows(dt: float) -> void:
	var seen := {}
	if trails == null:
		trails = Trails.new()
		world.add_child(trails)
	for a in battle.arrows:
		seen[a.id] = true
		if not flying.has(a.id):
			flying[a.id] = _arrow_model()
		var n: Node3D = flying[a.id]
		var at: Vector3 = a.pos + Vector3(0, field.height(a.pos.x, a.pos.z), 0)
		_point(n, at, a.vel)
		trails.add(a.id, at - a.vel.normalized() * 0.6, 0 if a.by.is_player else (1 if a.by.team == 0 else 2))
	for id in flying.keys():
		if not seen.has(id):
			flying[id].queue_free()
			flying.erase(id)
	trails.draw(dt, cam.global_position)


func _arrow_model() -> Node3D:
	var n := People.scene("arm_arrow")
	People.paint(n, People.cloth(Color.WHITE, Color.WHITE, Color.WHITE))
	n.scale = Vector3(1.6, 1.0, 1.6)
	world.add_child(n)
	return n


func _point(n: Node3D, at: Vector3, way: Vector3) -> void:
	way = way.normalized()
	var side := way.cross(Vector3.UP).normalized() if absf(way.y) < 0.98 else Vector3.RIGHT
	n.transform = Transform3D(Basis(side, way, side.cross(way)) * Basis.from_scale(Vector3(1.6, 1, 1.6)), at - way * 0.6)


var stuck: Array[Node3D] = []

func _exit_tree() -> void:
	if app.scene == null or app.scene == self:      # the next fight may already have the mouse
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


## The horse nearest you that would let you up.
func _spare_horse() -> HorseView:
	var best: HorseView = null
	var near := 2.8
	for m: HorseView in strays:
		if not m.dead and m.visible and m.h.hp > 0.0 and absf(m.h.v) < 3.0 and m.at.distance_to(battle.player.pos) < near:
			near = m.at.distance_to(battle.player.pos)
			best = m
	return best


## What E would do now.
func offer() -> String:
	var me := battle.player
	if me == null or not me.alive() or over:
		return ""
	if laying >= 0:
		var k: float = battle.guns.cannon[laying].load
		return ("Left button  Fire" if k <= 0.0 else "Loading, %d" % ceili(k)) + "      E  Leave it"
	if battle.guns.near(me.pos) >= 0 and me.horse == null: return "E  Lay the gun yourself"
	var c := battle.chest_has()
	if c == "empty": return "Your baggage: empty"
	if c not in ["", "nothing"]: return "E  Take %s from your baggage" % c
	if me.horse: return "E  Get down" if absf(me.horse.v) <= 3.2 else ""
	if _spare_horse(): return "E  Mount"
	return ""


func use() -> void:
	var me := battle.player
	if laying >= 0:
		battle.guns.cannon[laying].by_hand = false
		laying = -1
		return
	if me.horse == null and battle.guns.near(me.pos) >= 0:
		laying = battle.guns.near(me.pos)
		battle.guns.cannon[laying].by_hand = true
		look = battle.guns.cannon[laying].yaw
		tilt = -0.03
		hud.say("Point it, and wait till it's loaded", 1.8)
		return
	if battle.open_chest():
		return
	if me.horse:
		var h := battle.dismount(me)
		if h == null:
			hud.say("He's going too fast to get down. Rein him in with S.", 1.6)
			return
		var m := views[me.id].unhorse()
		m.at = m.position * Vector3(1, 0, 1)
		m.waits = true
		strays.append(m)
		hud.say("On foot. He'll wait here for you.", 1.4)
		return
	var s := _spare_horse()
	if s and battle.mount_up(me, s.h, s.at):
		strays.erase(s)
		s.waits = false
		s.gone = -1.0
		views[me.id].remount(s)
		hud.say("In the saddle", 1.0)


func _baggage() -> void:
	if battle.chest == Vector3.INF:
		return
	var m := Masonry.new()
	var o := Vector3.ZERO
	m.box(o, Vector3(1.15, 0.5, 0.62), Color("6b4426"), Masonry.WOOD)
	m.box(o + Vector3(0, 0.5, 0), Vector3(1.20, 0.12, 0.66), Color("7d5230"), Masonry.WOOD)
	for x in [-0.42, 0.42]:
		m.box(o + Vector3(x, 0, 0), Vector3(0.07, 0.64, 0.68), Color("b08d3c"), Masonry.PLASTER)
	for i in 9:      # bundles of arrows leaning on it
		var at := Vector3(0.74 + (i % 3) * 0.05, 0.0, -0.16 + (i / 3) * 0.09)
		m.beam(at, at + Vector3(-0.14, 0.86, 0.02 * (i % 3)), 0.014, Color("c9b07a"))
		m.box(at + Vector3(-0.14, 0.82, 0.02 * (i % 3)), Vector3(0.03, 0.12, 0.03), Color("e8dcc0"), Masonry.PLASTER)
	m.beam(Vector3(-0.9, 0, 0.3), Vector3(-0.9, 2.5, 0.3), 0.035, Color("5a3a20"))      # a pennant, so you can find it
	m.quad(Vector3(-0.9, 2.45, 0.3), Vector3(-0.2, 2.2, 0.3), Vector3(-0.2, 2.2, 0.3), Vector3(-0.9, 1.95, 0.3), Vector3.BACK, field.colours[0], Masonry.PLASTER)
	m.quad(Vector3(-0.9, 1.95, 0.3), Vector3(-0.2, 2.2, 0.3), Vector3(-0.2, 2.2, 0.3), Vector3(-0.9, 2.45, 0.3), Vector3.FORWARD, field.colours[0], Masonry.PLASTER)
	var n := Node3D.new()
	world.add_child(n)
	m.meshes(n)
	n.position = battle.chest + Vector3(0, field.height(battle.chest.x, battle.chest.z), 0)


var picked := 0              ## since the last pause in picking up

func _finish() -> void:
	over = true
	var won := battle.winner() == 0
	for v in views:
		if v.f.alive():
			v.cheer = true
	hud.say("Victory!" if won else "Defeat", 3.0)
	horn.play()


## Counts up who fell. fled: the player gave the order to run.
func finish(fled: bool) -> void:
	if done:
		return
	done = true
	playing = false
	var fallen := {}
	var comps: Array = []
	for f in battle.fighters:
		if f.team == 0 and not f.is_player and (not f.alive() or (fled and randf() < 0.3)):
			if f.troop >= 0:
				fallen[f.troop] = fallen.get(f.troop, 0) + 1
			elif f.look.has("comp"):
				comps.append(f.look.comp)
	var me := battle.player
	ended.emit({won = battle.winner() == 0 and not fled, fled = fled, fallen = fallen, comps = comps, kills = me.kills, blocks = me.blocks_made, parries = me.parries, hp = me.hp, time = battle.time,
		left = battle.count(1), here = battle.count(0)})


func set_paused(on: bool) -> void:
	paused = on
	flick = Vector2.ZERO
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if on else Input.MOUSE_MODE_CAPTURED
	for v in views + strays:
		v.process_mode = Node.PROCESS_MODE_DISABLED if on else Node.PROCESS_MODE_INHERIT


func _input(e: InputEvent) -> void:
	if not playing or paused:
		return
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var m: Vector2 = e.relative
		look -= m.x * 0.0028 * sensitivity
		tilt = clampf(tilt - m.y * 0.0024 * sensitivity, -0.9, 0.7)
		flick += m


func _unhandled_input(e: InputEvent) -> void:
	if not playing:
		return
	if e.is_action_pressed("ui_cancel") and not over:
		app.pause_battle()
		get_viewport().set_input_as_handled()
		return
	if paused or battle.player == null or not battle.player.alive():
		return
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode in [KEY_Q, KEY_X] or e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		if battle.player.swap():
			hud.say(battle.player.weapon.name, 0.8)
			_sound("whoosh", battle.player.pos + Vector3(0, 1.2, 0), -14.0)
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_E:
		use()
	if e is InputEventKey and e.pressed and not e.echo and battle.fighters.size() > 2:
		var g: int = {KEY_1: -1, KEY_2: 0, KEY_3: 1, KEY_4: 2}.get(e.physical_keycode, -2)
		if g >= -1:
			who = g
			hud.say("Everybody" if g < 0 else "%s, %d of them" % [Battle.GROUPS[g], battle.in_group(g)], 1.2)
		if e.keycode == KEY_F4:
			battle.guns.hold_fire = not battle.guns.hold_fire
			hud.say("Hold your fire!" if battle.guns.hold_fire else "Fire!", 1.2)
			horn.play()
		var o: int = {KEY_F1: Battle.Order.HOLD, KEY_F2: Battle.Order.FOLLOW, KEY_F3: Battle.Order.CHARGE}.get(e.keycode, -1)
		if o >= 0:
			battle.give(o, who)
			hud.say(("" if who < 0 else Battle.GROUPS[who] + ": ") + Battle.ORDER_NAMES[o].to_lower().capitalize() + "!", 1.2)
			horn.play()


func _physics_process(dt: float) -> void:
	if not playing or paused:
		return
	var me := battle.player
	var wish := Vector2.ZERO
	if not bot and me.alive():
		wish = Vector2(float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
			float(Input.is_physical_key_pressed(KEY_W)) - float(Input.is_physical_key_pressed(KEY_S)))
		if laying >= 0:
			wish = Vector2.ZERO
			_lay(me)
		else:
			_sword(me)
		if me.horse and Input.is_physical_key_pressed(KEY_SHIFT):
			wish.y = clampf(wish.y, -1.0, 0.45)      # hold him to a trot
		me.pitch = clampf(tilt + 0.23 + _lean(me, dt), -0.8, 0.7)
		if Gear.shoots(me.weapon):
			_aim_bow(me)
	for f in battle.fighters:
		f.remember()
	for i in (3 if not me.alive() and Input.is_physical_key_pressed(KEY_SPACE) else 1):
		battle.step(dt * app.PACES[app.pace], wish, look)
	_show_events()
	if not over and battle.winner() >= 0:
		_finish()
	if over:
		var was := over_for
		over_for += dt
		if was < 3.0 and over_for >= 3.0:
			finish(false)


func _lay(me: Fighter) -> void:
	var c: Dictionary = battle.guns.cannon[laying]
	if c.out >= 3.0 or me.state == Fighter.State.STAGGER:
		c.by_hand = false
		laying = -1
		return
	c.yaw = rotate_toward(c.yaw, look, get_physics_process_delta_time() * 0.7)
	c.tilt = clampf(tilt + 0.05, -0.05, 0.16)
	me.pos = c.pos - Vector3(sin(c.yaw), 0, cos(c.yaw)) * 1.95 + Vector3(-cos(c.yaw), 0, sin(c.yaw)) * 0.5
	me.vel = Vector3.ZERO
	var left := Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if left and not _left and c.load <= 0.0 and c.shots > 0:
		battle.guns.shoot(c, c.yaw, c.tilt * 0.3)
	_left = left


var lean := 0.0

## From the saddle a cut leans down to a man on foot, and up from the ground at a rider.
func _lean(me: Fighter, dt: float) -> float:
	var want := 0.0
	var near: float = me.reach() + 1.6
	for o in battle.fighters:
		if o.team == me.team or not o.alive() or o.seat() == me.seat():
			continue
		var d := o.pos.distance_to(me.pos)
		if d < near and absf(me.angle_to(o.pos)) < 1.6:
			near = d
			want = atan2(o.seat() - me.seat() - 0.12, maxf(d, 0.9))
	lean = lerpf(lean, want, 1.0 - exp(-dt * 10.0))
	return lean


## The arrow goes where the middle of the screen points.
func _aim_bow(me: Fighter) -> void:
	var ahead := -cam.global_basis.z
	var to := cam.position + ahead * 60.0
	var near := 60.0
	for o in battle.fighters:
		if o.team == me.team or not o.alive():
			continue
		var at := o.pos + Vector3(0, 1.2 + o.pos.y + o.seat() + field.height(o.pos.x, o.pos.z), 0)
		var along := (at - cam.position).dot(ahead)
		if along > 3.0 and along < near and (cam.position + ahead * along).distance_to(at) < 1.0:
			near = along
			to = cam.position + ahead * along
	var gun := me.weapon.has("gun")
	var from := me.to_world(Vector3(0.10, 1.49, 0.7) if gun else Vector3(0.05, 1.52, 0.55)) + Vector3(0, ground, 0)
	var way := to - from
	# The eye allows for the arrow's fall up to 30 paces. Further off, aim high.
	way.y += 4.9 * pow(minf(way.length(), 30.0) / Combat.ARROW_SPEED, 2.0) if near < 60.0 and not gun else 0.0
	battle.aim = way.normalized()
	me.pitch = clampf(asin(clampf(battle.aim.y, -1.0, 1.0)), -0.8, 0.8)


var _left := false
var _right := false
var _want_attack := 0.0
var _want_block := 0.0

func _sword(me: Fighter) -> void:
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	var left := Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	var right := Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	_want_attack -= get_physics_process_delta_time()
	# Blocking is all in the timing: a fresh click raises a fresh guard, and any side will do.
	if right and not _right:
		_want_block = 0.12
	_want_block -= get_physics_process_delta_time()
	if easy_block and right:
		var threat := battle.threat_to(me)
		if threat and threat.lands_in() < 0.15 and (me.state != Fighter.State.BLOCK or me.t > 0.3 and me.has_shield()):
			if me.state == Fighter.State.BLOCK:
				me.enter(Fighter.State.READY)
			me.guard_rest = 0.0
			_want_block = 0.05
		elif me.state == Fighter.State.BLOCK and me.t > 0.3 and threat == null and not me.has_shield():
			me.lower()
	if _want_block > 0.0:
		var threat := battle.threat_to(me)
		if me.block(Combat.block_for(threat.dir) if threat else Combat.Dir.LEFT):
			_want_block = 0.0
	# A shield stays up for as long as the button's down, and comes back by itself after a blow, a wound or a parry.
	if right and _want_block <= 0.0 and not left and _want_attack <= 0.0 and me.has_shield() and me.state != Fighter.State.BLOCK:
		me.block(Combat.Dir.LEFT, true)
	if not right and me.state == Fighter.State.BLOCK and me.t > Combat.GUARD_TIME:
		me.lower()
	if Gear.shoots(me.weapon):
		if left and not _left:
			_want_attack = 0.25
		if _want_attack > 0.0 and me.arrows > 0 and me.attack(Combat.Dir.THRUST):
			_want_attack = 0.0
		if right and me.state == Fighter.State.DRAW:      # ease the string
			me.enter(Fighter.State.READY)
		elif not left and me.state == Fighter.State.DRAW:
			me.release(Combat.FUSE if me.weapon.has("match") else 0.0)
		if left and not _left and me.weapon.has("gun") and not me.loaded and me.arrows > 0:
			hud.say("Still loading. Stand still, it's quicker." if not me.horse or me.weapon.has("saddle") else "It can't be loaded in the saddle.", 1.2)
		_left = left
		_right = right
		return
	if left and not _left:
		last_dir = Combat.direction_from_mouse(flick, last_dir)
		_want_attack = 0.25   # a click slightly too early still counts
	if _want_attack > 0.0 and (not right or me.has_shield()) and me.attack(last_dir):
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
			"ram":
				_sound("clang", e.at, 3.0)
				_sound("fall", e.at, 6.0)
				hits.burst("chips", _lift(e.at + Vector3(0, 0.4, 0)), Vector3.UP)
				if me_near(e.at):
					shake = maxf(shake, 0.9 if e.open else 0.45)
				if e.open:
					hud.say("The gate's down! In!", 3.0)
					horn.play()
			"arrive":
				_view(who)
			"swing":
				_sound("whoosh", who.pos + Vector3(0, 1.4, 0), -8.0 if who.is_player else -13.0)
			"loose":
				_sound("whoosh", who.pos + Vector3(0, 1.4, 0), -6.0 if who.is_player else -14.0)
			"word":
				if e.team == 0:
					hud.add_log(["Fire!", "Give fire!", "Now! Fire!"].pick_random(), Hud.GOLD)
					_shout("volley")
			"fire":
				var way: Vector3 = e.way
				smoke.shot(_lift(e.at), way, _lift(e.at) - way * 1.0, e.gun in ["pistol", "carbine"])
				views[who.id].kick = 1.0
				_sound("shot", e.at, 5.0 if who.is_player else -1.0)
				for i in e.ends.size():
					if e.ends[i].y < 0.15 and i < 3:
						smoke.dust(_lift(e.ends[i]))
				if who.is_player:
					shake = maxf(shake, 0.8)
			"misfire":
				smoke.fizz(_lift(e.at) - who.forward() * 1.0)
				_sound("fizz", e.at, 0.0 if who.is_player else -8.0)
				if who.is_player:
					hud.say("The match is wet. Nothing.", 1.6)
				elif who.team == 0:
					_shout("misfire")
			"cannon":
				smoke.cannon(_lift(e.at), e.way)
				cannon[e.id].fired()
				_sound("cannon", e.at, 9.0)
				if battle.guns.cannon[e.id].team == 0:
					_shout("cannon")
				for i in mini(e.ends.size(), 4):
					smoke.dust(_lift(Vector3(e.ends[i].x, 0.0, e.ends[i].z)), e.ends.size() == 1)
				if me_near(e.at):
					shake = maxf(shake, 1.0)
			"spiked":
				hud.say("They've spiked one of your guns" if e.team == 0 else "One of their guns is silenced", 2.0)
			"shy":
				if who.is_player:
					hud.say("He shies at the noise", 1.0)
			"stuck":
				var n := _arrow_model()
				_point(n, e.at + Vector3(0, field.height(e.at.x, e.at.z), 0) + e.way * 0.1, e.way)
				stuck.append(n)
				if e.get("id", 0) != 0:
					on_ground[e.id] = n
				if stuck.size() > 90:
					stuck.pop_front().queue_free()
			"gather":
				picked += e.n
				hud.say(("Powder and shot for %d more" % picked) if e.gun else "%d arrow%s picked up" % [picked, "" if picked == 1 else "s"], 1.2)
				_sound("step", who.pos, -8.0)
				if on_ground.has(e.id) and is_instance_valid(on_ground[e.id]):
					stuck.erase(on_ground[e.id])
					on_ground[e.id].queue_free()
				on_ground.erase(e.id)
			"chest":
				views[who.id].raise_shield()
				hud.say("What you needed, and a strap that holds. %s" % ["The chest's empty now.", "There's enough for one more visit.", "There's enough for two more."][battle.chest_left], 2.5)
				_sound("clang", who.pos + Vector3(0, 0.6, 0), -10.0)
			"horse_hit":
				_sound("flesh", e.at, 1.0 if mine else -6.0)
				hits.burst("dust" if app.janta else "drops", _lift(e.at), Vector3.UP)
				if who.is_player:
					hud.mark("horse", "Horse")
					_knock(0, -4.0)
					hud.add_log("You hit the horse", Hud.GOLD)
			"horse_down":
				_lose_horse(who, true)
				_sound("fall", who.pos, 0.0)
				if who.is_player:
					hud.say("Your horse is down. Up, and fight on foot!", 2.5)
					shake = 1.0
			"loose_horse":
				_lose_horse(who, false)
			"shield_broken":
				_sound("clang", who.pos + Vector3(0, 1.3, 0), 0.0 if mine else -6.0)
				views[who.id].drop_shield()
				if who.is_player:
					hud.say("Your shield is broken", 1.6)
			"block":
				_sound("clang", e.at, 2.0 if mine else -5.0)
				hits.burst("flash" if e.perfect and mine else "sparks", _lift(e.at), Vector3.UP)
				if who.is_player:
					hud.mark("block", "Horse stopped" if e.has("horse") else "Shield" if e.on.has_shield() and not e.perfect else "Blocked")
				if mine:
					shake = maxf(shake, 0.35)
				if e.on.is_player and e.perfect:
					hud.parry_glow = 1.0
					hud.add_log("Perfect block. He's open!", Hud.BLUE)
			"hit":
				_show_hit(e)
				views[e.on.id].on_hit(e.head)
				if e.on.is_player:
					hud.hurt = 1.0
					shake = maxf(shake, 0.7)
					hud.struck_from(wrapf(e.on.angle_to(who.pos), -PI, PI))
					hud.add_log("You took %d%s%s" % [roundi(e.amount), (" from a cannon" if e.has("cannon") else (" from a ball" if e.has("ball") else " from an arrow")) if e.arrow else "", (", ridden down" if e.has("rode") else (", to the head" if e.head else "")) + (", from outside your shield" if e.past else "")], Hud.RED.lightened(0.25))
				elif who.is_player:
					shake = maxf(shake, 0.3)
					var kind: String = "kill" if e.dead else ("head" if e.head else ("armour" if e.stopped >= 0.3 else "flesh"))
					hud.mark(kind, "%d" % roundi(e.amount), e.on)
					_knock(1 if e.dead else 0, 0.0 if e.dead else -2.0)
					hud.add_log("%d damage, %s%s" % [roundi(e.amount), ("cannon" if e.has("cannon") else ("ball" if e.has("ball") else "arrow")) if e.get("arrow", false) else Combat.DIR_NAMES[who.dir], (", to the head" if e.head else "") + (". His armour took the rest" if e.stopped >= 0.3 and not e.dead else "")], Hud.GOLD)
				if e.dead:
					_sound("fall", e.on.pos, -3.0)
					if who.is_player:
						hud.say("Enemy down", 0.9)
					elif e.on.is_player:
						hud.say("You're down. Your men fight on. Hold Space to hurry.", 4.0)
	battle.events.clear()


## Somebody in your line has something to say about it. Once a fight for each kind of moment.
var shouted := {}

func _shout(moment: String) -> void:
	if moment in shouted or not World.data.get("guns", {}).has(moment):
		return
	shouted[moment] = true
	hud.add_log("\"%s\"" % (World.data.guns[moment] as Array).pick_random(), Hud.INK)


func me_near(at: Vector3) -> bool:
	return battle.player.pos.distance_squared_to(at) < 900.0


func _sound(n: String, at: Vector3, db: float) -> void:
	at.y += field.height(at.x, at.z)
	var v := voices[next_voice]
	next_voice = (next_voice + 1) % voices.size()
	v.stream = sounds[n].pick_random()
	v.pitch_scale = randf_range(0.92, 1.09)
	v.volume_db = db
	v.position = at
	v.play()


## Your own blows are heard close by, wherever the eye is.
func _knock(n: int, db: float) -> void:
	knock.stream = sounds.mark[n]
	knock.volume_db = db
	knock.play()


func _lift(at: Vector3) -> Vector3:
	return at + Vector3(0, field.height(at.x, at.z), 0)


## Steel on steel, or steel on a man. What it struck decides what you see and hear.
func _show_hit(e: Dictionary) -> void:
	var who: Fighter = e.who
	var on: Fighter = e.on
	var close := who.is_player or on.is_player
	var steel: bool = e.cover >= 0.3                 # mail, plate or a helmet
	var soft: bool = e.stopped < 0.3 or e.dead      # enough of it got through
	var at := _lift(e.at)
	var way: Vector3 = e.way.normalized() if e.way.length() > 0.01 else Vector3.UP
	if who.is_player and not e.arrow:                # the blood follows the blade
		way = who.right() * [1.0, -1.0, 0.0, 0.0][who.dir] + way * 0.6
	_sound(("helm" if e.head else "mail") if steel else "flesh", e.at, 4.0 if close else -5.0)
	if steel and soft:
		_sound("flesh", e.at, 1.0 if close else -9.0)
	var near := cam.position.distance_squared_to(at) < 1200.0
	if near and steel:
		hits.burst("sparks", at, -way + Vector3(0, 0.5, 0))
	if near and app.janta:
		hits.burst("dust", at, way + Vector3(0, 0.4, 0))
	elif near:
		hits.burst("blood" if soft else "drops", at, way + Vector3(0, 0.45, 0))
		if soft or e.dead:
			hits.stain(on.pos + way * randf_range(0.2, 0.9), randf_range(0.35, 0.6) + (0.5 if e.dead else 0.0), field)
	if not app.janta:
		views[on.id].bleed(1.0 - on.hp / on.max_hp)


func _process(dt: float) -> void:
	flick = flick.lerp(Vector2.ZERO, 1.0 - exp(-dt * 7.0))
	if not playing or paused:
		return
	_arrows(dt)
	if hud.note_left <= 0.0:
		picked = 0
	for m: HorseView in strays:
		if m.gone < 40.0:
			m.wander(dt)
			m.position = m.at + Vector3(0, field.height(m.at.x, m.at.z), 0)
		elif not m.dead:
			m.visible = false
	var part := Engine.get_physics_interpolation_fraction()
	for v in views:
		if v.dead_for < 6.0:
			var on := v.f.pos_at(part)
			v.lift = field.height(on.x, on.z)
			var far := cam.position.distance_squared_to(v.position)
			var every := 1 if v.f.is_player or far < 150.0 else (2 if far < 700.0 else 3)
			if Look.thin:
				every = mini(every * 2, 4) if not v.f.is_player and far > 40.0 else every
			if far > 40.0 and not cam.is_position_in_frustum(v.position + Vector3(0, 1, 0)):
				every = 6
			v.sync(dt, part, (Engine.get_process_frames() + v.f.id) % every == 0)
		if v.mount:
			v.mount.visible = v.visible or v.dead_for >= 0.0
		if v.step_due and v.position.distance_squared_to(cam.position) < 200.0:
			_sound("step", v.position, -14.0 if v.f.is_player else -19.0)
		if v.f.loading > 0.0 and fmod(v.f.loading, 1.9) < dt and v.dead_for < 0.0 and v.position.distance_squared_to(cam.position) < 120.0:
			_sound("ram", v.position + Vector3(0, 1.2, 0), -6.0 if v.f.is_player else -14.0)
	for c in cannon:
		c.sync(dt, field.height(c.c.pos.x, c.c.pos.z))
	if battle.fort:
		_siege_view(dt)
	_camera(dt)


var eye := Vector3.ZERO
var follow: Fighter
var follow_wait := 0.0
var dead_wait := 0.0

func _camera(dt: float) -> void:
	var me := battle.player
	if bot:
		look = lerp_angle(look, me.yaw, 1.0 - exp(-dt * 5.0))
	shake = move_toward(shake, 0.0, dt * 3.0)
	# When you're down, the eye goes on with one of your men
	var on := me.pos_at(Engine.get_physics_interpolation_fraction())
	if not me.alive() and dead_wait > 2.5:
		if follow == null or not follow.alive() and follow_wait > 1.5:
			follow_wait = 0.0
			var near := INF
			for f in battle.fighters:
				if f.team == me.team and f.alive():
					var d := f.pos.distance_to(eye) - (6.0 if f.state == Fighter.State.SWING else 0.0) - (f.pos.z * 0.8 if town else 0.0)
					if d < near:
						near = d
						follow = f
		if follow:
			follow_wait += dt if not follow.alive() else 0.0
			on = follow.pos_at(Engine.get_physics_interpolation_fraction())
			if town and not follow.horse:
				look = lerp_angle(look, follow.yaw, 1.0 - exp(-dt * 1.2))
	elif not me.alive():
		dead_wait += dt
	eye = on if me.alive() else eye.lerp(on, 1.0 - exp(-dt * 3.0))
	var ahead := Vector3(sin(look) * cos(tilt), sin(tilt), cos(look) * cos(tilt))
	var side := Vector3(-cos(look), 0, sin(look))
	saddle = lerpf(saddle, 1.0 if me.horse else 0.0, 1.0 - exp(-dt * 4.0))
	pull = lerpf(pull, 1.0 if Gear.shoots(me.weapon) and me.state == Fighter.State.DRAW else 0.0, 1.0 - exp(-dt * 6.0))
	var up_by := (2.12 if me.alive() else 2.6) + 0.72 * saddle
	var back := (2.6 if me.alive() else 4.2) + 1.35 * saddle - 0.8 * pull
	cam.fov = 68.0 - 14.0 * pull + (clampf(me.horse.v / 10.0, 0.0, 1.0) * 7.0 if me.horse else 0.0)
	ground = lerpf(ground, field.height(eye.x, eye.z), 1.0 - exp(-dt * 9.0))
	var at := eye + Vector3(0, up_by, 0) + side * (0.45 + 0.2 * pull) - ahead * back
	at.y = maxf(at.y + ground, field.height(at.x, at.z) + 0.3)
	if town:
		var head := eye + Vector3(0, 1.7 + ground, 0)
		at = head.lerp(at, town.clear_way(head, at))
	at += Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 0.035 * shake * shake
	cam.position = cam.position.lerp(at, 1.0 - exp(-dt * 26.0))
	cam.look_at(cam.position + ahead)
	if battle.deck:      # she rolls, a little
		cam.rotation.z += sin(battle.time * 0.8) * 0.014
		cam.position.y += sin(battle.time * 0.63) * 0.05
	for v in views:   # nobody's back fills the screen
		v.visible = v.f.is_player or cam.position.distance_squared_to(v.position + Vector3(0, 1.5, 0)) > 1.5
