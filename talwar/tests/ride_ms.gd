extends SceneTree
## How much the map stutters while a town's built behind it: frame times with and without. args: cities
func _init() -> void:
	await process_frame
	var app = load("res://main.tscn").instantiate()
	root.add_child(app)
	while not app.fetched: await process_frame
	var rng := RandomNumberGenerator.new()
	app.hero = {name = "A", sex = "m", age = 23, faith = "H", samaj = "rajputs", home = "delhi", past = "soldier", face = "-", wild = 1, story = [], own = Own.roll("m", "rajputs", rng)}
	app.begin()
	var c: Campaign = app.campaign
	c.set_process(false)
	for resting in [false, true]:
		Depot.clear()
		for id in Array(OS.get_cmdline_user_args()).filter(func(x): return x[0] != "-"):
			Depot.start(id)
			var all: Array = []
			var last := Time.get_ticks_usec()
			while not Depot.ready(id):
				Depot.effort(resting)
				await process_frame
				all.append((Time.get_ticks_usec() - last) / 1000)
				last = Time.get_ticks_usec()
			var worked: Array = all.filter(func(x): return x > 3)
			worked.sort()
			print("%s resting %s: %d frames, half the pieces under %d ms, 95%% under %d, worst %d, over 25 ms: %d" % [id, resting, all.size(), worked[worked.size() / 2], worked[int(worked.size() * 0.95)], worked[-1], worked.filter(func(x): return x > 25).size()])
	Depot.clear()
	quit()
