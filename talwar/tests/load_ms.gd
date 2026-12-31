extends SceneTree
## What each file costs to load, slowest first.
func _init() -> void:
	await process_frame
	var out := []
	for d in ["people", "town", "field", "horse", "anims"]:
		for f in DirAccess.get_files_at("res://assets/" + d):
			if not f.ends_with(".import"): continue
			var p: String = "res://assets/%s/%s" % [d, f.trim_suffix(".import")]
			var t := Time.get_ticks_usec()
			var r = load(p)
			if r == null: continue
			out.append([(Time.get_ticks_usec() - t) / 1000.0, p])
			keep.append(r)
	for p in ["res://assets/people/crowd_m.res", "res://assets/people/crowd_f.res", "res://main.tscn"]:
		var t := Time.get_ticks_usec()
		keep.append(load(p))
		out.append([(Time.get_ticks_usec() - t) / 1000.0, p])
	out.sort_custom(func(a, b): return a[0] > b[0])
	var all := 0.0
	for o in out: all += o[0]
	print("all %d ms" % all)
	for o in out.slice(0, 24): print("%7.0f  %s" % o)
	quit()
var keep := []
