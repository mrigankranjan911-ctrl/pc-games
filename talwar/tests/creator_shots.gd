extends SceneTree
## Pictures of the character creator, your past, and people who've heard about it.

var app
var out := "/tmp/cr"


func shot(name: String) -> void:
	for i in 14:
		await process_frame
	root.get_texture().get_image().save_png("%s/%s.png" % [out, name])


func _init() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		out = a[0]
	seed(5)
	app = load("res://main.tscn").instantiate()
	root.add_child(app)
	await process_frame
	app._new_hero()
	await shot("1_you")
	app.creator.show_page(1)
	await shot("2_face")
	app.creator.show_page(2)
	await shot("3_past")
	for t in ["tannery", "climber", "pandit", "deserter", "bookhanged", "letter", "honest"]:
		app.hero.samaj = "outside"
		app.creator.choose(Story.find(t))
	await shot("4_vow")
	app.creator.choose(Story.find("v_delhi"))
	await shot("5_ready")
	app.hero.name = "Arjun"
	app.creator.name_box = null
	app.begin()
	var c = app.campaign
	c.w.s.lords.dara.party = -1
	c.lord("dara", c.close)
	await shot("6_dara")
	c._you()
	await shot("7_you")
	c._your_past()
	await shot("8_past")
	app.hero = {}
	app._new_hero()
	app.hero.sex = "f"
	app.hero.own = Own.roll("f", "rajputs", app.creator.rng)
	app.creator._portrait()
	app.creator.show_page(1)
	await shot("9_woman")
	app.hero.painted = true
	app.hero.face = "p_north_2"
	app.creator._portrait()
	app.creator.show_page(1)
	await shot("10_painted")
	c = app.campaign
	if is_instance_valid(c):
		c.queue_free()
	app.hero.name = "Tara"
	app.creator.name_box = null
	app.begin()
	c = app.campaign
	c.w.s.lords.kaul.party = -1
	c.lord("kaul", c.close)
	await shot("11_lord")
	c.village_menu(World.data.villages.keys()[0])
	await shot("12_village")
	quit()
