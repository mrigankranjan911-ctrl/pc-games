extends SceneTree
## Plays the real screens and saves pictures: xvfb-run godot --path . -s res://tests/shots.gd -- <folder>

var m: Control
var dir := "/tmp/w/"
var n := 0

func _initialize() -> void:
	m = load("res://main.tscn").instantiate()
	m.set("testing", true)
	root.add_child(m)
	run()


func snap(name: String) -> void:
	RenderingServer.render_loop_enabled = false  # waits are undrawn: needs --fixed-fps 60
	for i in 14: await process_frame
	RenderingServer.render_loop_enabled = true
	for i in 4: await process_frame
	root.get_texture().get_image().save_png("%s%s.png" % [dir, name])
	n += 1


func run() -> void:
	await snap("01_title")
	m.new_screen()
	await snap("02_new")
	m.ng.way = "L"
	m.new_screen()
	await snap("02_new_fort")
	m.g = Sim.new()
	m.g.new_career("shepherd", "mughal", "", "Normal", 7)
	await m.start_play()
	await snap("20_career")
	m.g.ev.choose(0)
	m.g.S.queue.append(m.g.career.duty_card())
	m.refresh()
	await snap("21_duty")
	m.g.S.queue.clear()
	m.g.S.career.rank = 4
	m.g.S.gold = 12.0
	m.g.S.queue.append(m.g.career.work_card())
	m.refresh()
	await snap("22_work")
	m.g.S.queue.clear()
	for p in ["kabul", "kandahar", "badakhshan"]: m.g.career.add_support(p, 60)
	m.page = "throne"
	m.sel = "kandahar"
	m.refresh()
	await snap("23_service")
	m.g.career.king_dies()
	m.page = ""
	m.sel = ""
	m.refresh()
	await snap("24_king_dies")
	m.g.S.queue.clear()
	m.g.career.seize()
	m.g.S.flags.crowned = 1
	m.g.S.gold = 60.0
	m.g.S.iqbal = 70.0
	for t in [["throne", "jewels"], ["throne", "edicts"], ["throne", "wonders"], ["people", "paths"], ["people", "samaj"], ["people", "customs"]]:
		m.page = t[0]
		m.tab[t[0]] = t[1]
		m.refresh()
		await snap("25_%s_%s" % t)
	m.page = ""
	for p in ["lahore", "delhi", "agra", "awadh", "gwalior", "mewat", "kannauj"]: m.g.war.annex(p)
	for e in ["council_famine", "well", "d_nose", "coronation_m", "samrat"]:
		m.g.S.queue.append({"ev": e, "cast": {}, "p": "lahore", "r": ""})
		m.refresh()
		await snap("26_" + e)
		m.g.S.queue.clear()
	m.g.add_person("esma")
	m.g.S.queue.append({"ev": "arrival_f", "cast": {"a": "esma"}, "p": "lahore", "r": ""})
	m.refresh()
	await snap("27_arrival")
	m.g.S.queue.clear()
	m.g = Sim.new()
	m.g.new_game("T", "", "Normal", 11, {"mar": 3})
	await m.start_play()
	await snap("03_opening")
	m._choose(0, m.g.ev.current())
	await snap("04_result")
	m.result = {}
	m.g.S.queue.clear()
	m.sel = "kannauj"
	m.refresh()
	await snap("05_map")
	var g: Sim = m.g
	for p in ["you", "realm", "court", "laws", "learn", "war", "secrets"]:
		m.page = p
		m.sel = "sambhal" if p == "realm" else ""
		m.refresh()
		await snap("06_" + p)
	g.war.declare("kannauj")
	g.war.march("kannauj")
	g.add_person("padmini")
	m.who = "padmini"
	m.page = "court"
	m.refresh()
	await snap("07_person")
	m.who = ""
	m.page = ""
	g.S.wars.kannauj.men = 900.0
	g.S.wars.kannauj.at = "kannauj"
	g.S.host.at = "kannauj"
	m.map.centre("kannauj", 1.3)
	m.refresh()
	await snap("08_war")
	g.war.begin_battle("kannauj")
	m.refresh()
	await snap("09_battle")
	g.war.fight("charge")
	m.refresh()
	await snap("10_battle2")
	g.S.battle = {}
	g.S.queue = [{"ev": "two_men", "cast": {"a": "mirhasan", "b": "rustam"}, "p": "sambhal", "r": ""}]
	m.refresh()
	await snap("11_event")
	g.S.queue.clear()
	g.plot.begin("mirhasan", "poison")
	g.S.plots[0].clues = 1
	g.plot.clue(g.S.plots[0])
	m.refresh()
	await snap("12_clue")
	g.S.queue.clear()
	g.S.plots[0].named = true
	g.plot.strike(g.S.plots[0])
	m.refresh()
	await snap("13_strike")
	m.modal.find_children("*", "Button", true, false)[0].pressed.emit()
	await snap("13_strike2")
	g.S.queue.clear()
	g.die("poison, at Mir Hasan Tabrizi's table", ["June 1527: Three cooks in one month have remembered sick mothers in other towns.", "October 1527: In the lower town an apothecary sold a great deal of datura seed.", "February 1528: it was the cup.", "Why: wants land and has none (-9), your tyranny (-6)"])
	m.refresh()
	await snap("14_death")
	m.help_screen(m.close_menu)
	await snap("15_help")
	m.settings_screen(m.close_menu)
	await snap("16_settings")
	m.page = "realm"
	m.sel = "delhi"
	g.S.dead = {}
	m.close_menu()
	var t0 := Time.get_ticks_usec()
	for i in 20: m.refresh()
	print("one redraw of the panels: %.1f ms" % ((Time.get_ticks_usec() - t0) / 20000.0))
	print("shots: ", n)
	quit()
