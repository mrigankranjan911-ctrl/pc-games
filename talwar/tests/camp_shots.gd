extends SceneTree
## The camp and the new pages. args: folder what... (camp, pages, women)
var game
var dir := ""
var n := 0

func shot(what: String, frames := 4) -> void:
	for i in frames:
		await process_frame
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [dir, what])
	RenderingServer.render_loop_enabled = false


func _init() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args()
	dir = a[0]
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	RenderingServer.render_loop_enabled = false      # needs --fixed-fps
	Look.hold = true
	Look.step = 1
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var woman := "women" in a
	game.hero = {name = "Veer Singh", sex = "f" if woman else "m", age = 23, faith = "H", samaj = "rajputs", home = "delhi", past = "soldier", face = "-", wild = 1, story = ["ladies"], own = Own.roll("f" if woman else "m", "rajputs", rng)}
	game.begin()
	var c: Campaign = game.campaign
	var w := c.w
	w.s.money = 5000
	w.s.renown = 200.0
	w.s.goods = {rice = 6, lentils = 2, ghee = 1, fruit = 1, salt = 1}
	if "poor" in a:
		w.s.goods = {rice = 6}
		w.s.morale = 34.0
	w.add_men("rajput", 1, 14)
	w.add_men("hindustani", 2, 8)
	for id in (["cornelia", "juliana", "manucci", "amrita"] + World.data.comps.keys().slice(0, 4)).filter(func(x): return w.s.comps.has(x)):
		w.s.comps[id].state = "with"
	w.s.kin.gulchehra.merge({state = "wed", rides = true, love = 70.0}, true)
	c._go_out()
	if "gear" in a:      # the things, two garbs and the legends
		w.s.bag = [["weapon", "katar:fine"], ["weapon", "khanda:rusty"], ["coat", "kimkhwab"], ["coat", "mail:battered"], ["hat", "kalgi"], ["jewel", "mala"], ["boots", "mojari"], ["hands", "bangles"], ["weapon", "raktapaan"], ["shield", "steel:royal"]]
		c._bag()
		await shot("g_bag")
		c._armoury("delhi", "weapon")
		await shot("g_weapons")
		c._armoury("delhi", "coat")
		await shot("g_coats")
		Legends.state(w, "prithvibow").heard = true
		Legends.state(w, "raktapaan").heard = true
		Legends.page(c, c._bag)
		await shot("g_legends")
		Legends.visit(c, "prithvibow")
		await shot("g_visit")
		w.s.at = "delhi"
		Legends.ask(c, "delhi", c._bag)
		await shot("g_teller")
	elif "talk" in a:      # a lord, a village's story, a conversation, the inn
		c.lord("dara", c.close)
		await shot("t_lord")
		w.s.at = "najafgarh"
		c.village_menu("najafgarh")
		await shot("t_village")
		c._tale("najafgarh", w.tale("najafgarh"))
		await shot("t_tale")
		w.s.talked = ["cornelia/stranger", "cornelia/road1"]
		c._my_companion("cornelia")
		await shot("t_page")
		w.s.day += 9
		c._talk("cornelia", c.close)
		await shot("t_talk")
	elif "pages" in a:
		c._market("delhi")
		await shot("p_market")
		c._armoury("delhi", "weapon")
		await shot("p_armoury")
		c._bag()
		await shot("p_bag")
		c._warband()
		await shot("p_warband")
		c._mood(c.close)
		await shot("p_mood")
		c._barber()
		await shot("p_barber", 12)
		c._pot(c.close)
		await shot("p_pot")
		for e in World.data.events:
			if e.id == "p_hearts1":
				c.event(e)
		await shot("p_event")
	else:
		if a.size() > 2 and World.data.cities.has(a[-1]):
			w.s.pos = World.data.cities[a[-1]].at + Vector2(0, 12)
		c._make_camp()
		var t: TownScene = c.street
		await shot("c_start", 20)
		for v in [["fire", Vector3(0.6, 0, -4.6), 0.0, -0.10], ["tent", Vector3(0, 0, 5.6), 0.0, 0.0], ["cook", Vector3(-6.4, 0, -4.6), -1.2, -0.12], ["men", Vector3(4.6, 0, 4.0), 0.9, -0.1], ["horses", Vector3(8.0, 0, -7.6), 2.2, -0.05]]:
			t.me.position = v[1]
			t.look = v[2]
			t.tilt = v[3]
			await shot("c_" + v[0], 20)
		c._camp()
		await shot("c_list")
	quit()
