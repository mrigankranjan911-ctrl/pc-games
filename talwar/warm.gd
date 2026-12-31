class_name Warm
extends SubViewport
## A tiny picture that nobody sees, drawn behind the title. It holds one of everything, so that the graphics card
## has met every material before you walk into a town, and the first step there isn't the slow one.

var stage := Node3D.new()

func _ready() -> void:
	size = Vector2i(160, 90)
	own_world_3d = true
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(stage)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 1.8, -7)
	cam.rotation = Vector3(-0.08, PI, 0)
	cam.fov = 70
	cam.current = true
	stage.add_child(cam)
	await _all()
	queue_free()


func _all() -> void:
	var f := Field.new()
	f.place = "hamlet"
	f.land = "delta"
	var pace := Pace.new()
	await f.make(pace)
	stage.add_child(f)
	await _look()
	var m := Masonry.new()
	for i in 6:
		m.box(Vector3(-4.0 + i * 1.6, 0, 4), Vector3(1.2, 2, 1), Color(0.8, 0.7, 0.6), [Masonry.PLASTER, Masonry.STONE, Masonry.WATER, Masonry.GLOW, Masonry.CLOTH, Masonry.METAL][i])
	m.meshes(stage)
	await _look()
	m.prop("brass_pot_01", Vector3(0, 0, 0))
	m.meshes(stage)
	await _look()
	for sex: String in ["m", "f"]:
		var p := Person.new()
		stage.add_child(p)
		var r := RandomNumberGenerator.new()
		p.setup({own = Own.roll(sex, "rajputs", r), body = sex + "_jama", head = sex + "1", hat = "veil" if sex == "f" else "plain", dye = "d8cdb4", dye2 = "a3301f", print = 0.9}, true)
		p.position = Vector3(-1.0 if sex == "m" else 1.0, 0, 0)
		p.play("idle-a")
		await _look()
		var q := Person.new()
		stage.add_child(q)
		q.join({body = sex + "_jama", head = sex + "2", hat = "veil" if sex == "f" else "plain", dye = "d8cdb4", dye2 = "a3301f", print = 0.0}, true)
		q.position = Vector3(-2.0 if sex == "m" else 2.0, 0, 1)
		q.start("idle-a")
		await _look()
	var h := HorseView.new()
	h.setup(Horse.new(Gear.HORSES.tattu, 0.0), "a3301f")
	h.position = Vector3(3, 0, 3)
	stage.add_child(h)
	await _look()
	var l := OmniLight3D.new()        # indoors and round a fire, everything's drawn a little differently
	l.position = Vector3(0, 2, 1)
	l.omni_range = 9.0
	stage.add_child(l)
	await _look()


func _look() -> void:
	for i in 2:
		await get_tree().process_frame
