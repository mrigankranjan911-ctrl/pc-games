extends SceneTree
## Which part of opening a town or a battle is slow.
func _init() -> void:
	await process_frame
	World.load_data()
	Masonry.load_props(); Masonry.material(); Crowd.ready()
	var t := Time.get_ticks_usec()
	var lap := func(what: String):
		print("%7.0f ms  %s" % [(Time.get_ticks_usec() - t) / 1000.0, what])
	for land in ["plains", "desert"]:
		for place in ["town", "hamlet", ""]:
			t = Time.get_ticks_usec()
			var f := Field.new()
			f.land = land; f.place = place
			root.add_child(f)
			lap.call("field %s %s" % [land, place])
			f.queue_free()
			await process_frame
	for id in ["delhi", "delhi", "udaipur", "madurai"]:
		t = Time.get_ticks_usec()
		var w := Town.new()
		w.id = id; w.seed_ = absi(hash(id)) % 99991; w.land = World.data.cities[id].land; w.size = World.data.cities[id].people
		root.add_child(w)
		lap.call("town " + id)
		w.queue_free()
		await process_frame
	var r := RandomNumberGenerator.new()
	r.seed = 4
	t = Time.get_ticks_usec()
	for i in 40:
		var n := Crowd.make(TownScene.folk("mughal", "f" if i % 3 == 0 else "m", r), false)
		n.free()
	lap.call("40 people of the crowd")
	t = Time.get_ticks_usec()
	for i in 40:
		var p := People.make(TownScene.folk("mughal", "f" if i % 3 == 0 else "m", r))
		p.node.free()
	lap.call("40 whole people")
	quit()
