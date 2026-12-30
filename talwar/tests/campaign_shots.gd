extends SceneTree
## Opens every page of the campaign and takes its picture. Needs a screen:
## godot --path talwar --fixed-fps 60 -s res://tests/campaign_shots.gd -- folder

var game
var dir := "/tmp"
var n := 0


func shot(what: String) -> void:
	for i in 3:
		await process_frame
	RenderingServer.render_loop_enabled = true
	for i in 2:
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%02d_%s.png" % [dir, n, what])
	RenderingServer.render_loop_enabled = false
	n += 1


func _init() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args()
	if not a.is_empty():
		dir = a[0]
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	RenderingServer.render_loop_enabled = false
	await shot("title")
	game._new_hero()
	await shot("creator")
	game._settings(game.title)
	await shot("settings")
	game._help(game.title)
	await shot("help")
	game.hero = {name = "Veer Singh", sex = "m", age = 23, faith = "H", samaj = "rajputs", home = "delhi", past = "soldier", face = "-", wild = 1}
	game.begin()
	var c: Campaign = game.campaign
	var w := c.w
	await shot("city")
	w.s.money = 5000
	w.s.renown = 200.0
	for step: Array in [["market", c._market.bind("delhi")], ["hire", c._hire.bind("delhi")], ["people", c._people.bind("delhi")], ["court", c._court.bind("delhi")]]:
		step[1].call()
		await shot(step[0])
	var kin_id := ""
	for id in World.data.kin:
		if w.may_court(id):
			kin_id = id
			break
	c.lord("dara" if World.data.lords.has("dara") else World.data.lords.keys()[0], c.close)
	await shot("lord")
	w.s.kin[kin_id].love = 60.0
	c.kin(kin_id, c.close)
	await shot("kin")
	c._talk(kin_id, c.close)
	await shot("talk")
	var cid: String = World.data.comps.keys()[0]
	c.companion(cid, "delhi")
	await shot("companion")
	w.s.comps[cid].state = "with"
	c._warband()
	await shot("warband")
	c._you()
	await shot("you")
	c._kingdoms()
	await shot("kingdoms")
	c._journal()
	await shot("journal")
	c._throne()
	await shot("throne")
	c.village(World.data.villages.keys()[0])
	await shot("village")
	c._go_out()
	c._camp()
	await shot("camp")
	c.event(World.data.events[0])
	await shot("event")
	c.close()
	c.map.centre_now()
	w.go(World.data.cities.agra.at, "agra")
	for i in 60:
		await process_frame
	await shot("map")
	c.map.goal_zoom = 0.75
	for i in 60:
		await process_frame
	await shot("map_far")
	print("PICTURES DONE")
	quit()
