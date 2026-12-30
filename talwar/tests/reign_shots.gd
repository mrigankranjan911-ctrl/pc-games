extends "res://tests/campaign_shots.gd"
## Pictures of the ruling, siege and conversation pages.

func _init() -> void:
	await process_frame
	dir = OS.get_cmdline_user_args()[0]
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	RenderingServer.render_loop_enabled = false
	game._new_hero()
	await shot("creator")
	game.hero = {name = "Veer Singh", sex = "m", age = 23, faith = "H", samaj = "rajputs", home = "delhi", past = "soldier", face = "-", wild = 1}
	game.begin()
	var c: Campaign = game.campaign
	var w := c.w
	w.s.money = 5000
	w.s.renown = 300.0
	w.s.comps.ganga.state = "with"
	w.s.comps.bijli.state = "with"
	c._you()
	await shot("you")
	c._my_companion("ganga")
	await shot("companion")
	c._converse("ganga", w.next_talk("ganga"), c.close)
	await shot("talk")
	w.s.at = "patna"
	w.s.camp_at = {city = "patna", days = 13, ready = ["ram"], work = "mine", left = 9}
	c._siege("patna")
	await shot("siege")
	w.s.camp_at = {}
	w.found("The kingdom of Veer", "delhi")
	w.take_city("agra", "mine")
	w.s.at = "delhi"
	c._city_menu("delhi")
	await shot("city")
	ReignPages.rule(c)
	await shot("rule")
	ReignPages.laws(c)
	await shot("laws")
	ReignPages.governors(c)
	await shot("governors")
	ReignPages.kings(c)
	await shot("kings")
	ReignPages.court(c)
	await shot("court")
	w.s.reign.plot = {who = "sinsini", weeks = 0, guard = 0.0, known = true, named = true}
	ReignPages.plot(c)
	await shot("plot")
	print("PICTURES DONE")
	quit()
