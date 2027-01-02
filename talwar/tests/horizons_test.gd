extends SceneTree
## Version 2.0: the new cities and everybody in them, old saves, roads off the map, ships. -- [folder for pictures]
var bad := 0
func check(ok: bool, what: String) -> void:
	print("ok      " if ok else "FAILED: ", what)
	bad += int(not ok)
func _init() -> void:
	RenderingServer.render_loop_enabled = false
	seed(4)
	await process_frame
	World.load_data()
	var D: Dictionary = World.data
	places(D)
	quit(bad)


func places(D: Dictionary) -> void:
	check(D.cities.size() == 38 and D.villages.size() == 114, "%d cities and %d villages" % [D.cities.size(), D.villages.size()])
	var delhi: Vector2 = D.cities.delhi.at
	var lost: Array = []
	for c in D.cities:
		var hub: Vector2 = D.cities.colombo.at if c in ["colombo", "kandy"] else delhi
		if Terrain.route(hub, D.cities[c].at).is_empty(): lost.append(c)
	for v in D.villages:
		var a: Vector2 = D.villages[v].at
		var b: Vector2 = D.cities[D.villages[v].city].at
		if Terrain.route(b, a).is_empty(): lost.append(v)
		for o in D.villages:
			if o != v and D.villages[o].at.distance_to(a) < 8.0: lost.append(v + " sits on " + o)
		if a.distance_to(b) < 11.0: lost.append(v + " is inside " + D.villages[v].city)
	check(lost.is_empty(), "everywhere can be reached on foot: %s" % [lost])
	check(Terrain.route(delhi, D.cities.kandy.at).is_empty() and World.apart(delhi, D.cities.kandy.at), "but not Ceylon")
	var odd: Array = []
	for l: Dictionary in D.lords.values():
		if not D.realms.has(l.realm) or not D.cities.has(l.city) or not D.samaj.has(l.samaj): odd.append(l.id)
	for k: Dictionary in D.kin.values():
		if not D.lords.has(k.house) or not D.samaj.has(k.samaj): odd.append(k.id)
	for k: Dictionary in D.comps.values():
		if not D.cities.has(k.city) or not D.samaj.has(k.samaj): odd.append(k.id)
	for r: Dictionary in D.realms.values():
		if not D.troops.has(r.culture) or not Army.trees.has(r.culture) or D.cities[r.capital].realm != r.id: odd.append(r.id)
		if D.lords.values().filter(func(l): return l.realm == r.id and l.rank == "ruler").size() != 1: odd.append(r.id + " has no ruler")
	for v: Dictionary in D.villages.values():
		if not D.samaj.has(v.samaj) or not D.goods.has(v.makes) or not World.TROUBLE.has(v.trouble) and v.trouble != "none": odd.append(v.id)
		for n in ["1", "2a", "2b"]:
			if not D.tales.has("%s/%s" % [v.id, n]): odd.append(v.id + "/" + n)
		if not D.tales.has(v.id + "/3") and not (D.tales.has(v.id + "/3a") and D.tales.has(v.id + "/3b")): odd.append(v.id + "/3")
	for c: Dictionary in D.cities.values():
		for g in c.makes.keys() + c.wants.keys():
			if not D.goods.has(g): odd.append(c.id + " " + g)
		if not ResourceLoader.exists("res://assets/scenes/%s.jpg" % c.pic): odd.append(c.id + " has no picture")
		if not World.CRAFTS.has(c.id): odd.append(c.id + " has no armourers")
	for id in Legends.all:
		if not D.cities.has(Legends.all[id].city) or Gear.find(Legends.all[id].slot, id).is_empty() or Legends.all[id].ways.is_empty(): odd.append("legend " + id)
	check(odd.is_empty(), "nobody belongs to something that isn't there: %s" % [odd])
	# Every effect in the new writing is one the game knows
	var w := World.new()
	w.begin({name = "Veer", sex = "m", age = 23, faith = "H", samaj = "rajputs", home = "delhi", past = "soldier", face = "-", wild = 1}, 5)
	var all: Array = []
	for t: Dictionary in D.tales.values():
		for o in t.options: all.append([t.id, o.does])
	for e: Dictionary in D.events:
		for o in e.options: all.append([e.id, o.does])
	for id in Legends.all:
		for o in Legends.all[id].ways: all.append(["legend " + id, o.does + "," + o.undoes])
	var wrong: Array = []
	for x in all:
		for part in x[1].split(",", false):
			var a: PackedStringArray = part.strip_edges().split(" ", false)
			if a.size() < 2 and a[0] not in ["none", "-"]: wrong.append(x)
			elif a.size() >= 2:
				match a[0]:
					"samaj": if not D.samaj.has(a[1]): wrong.append(x)
					"deed": if not World.DEEDS.has(a[1]): wrong.append(x)
					"lord": if not D.lords.has(a[1]): wrong.append(x)
					"realm": if not D.realms.has(a[1]): wrong.append(x)
					"goods": if not D.goods.has(a[1]): wrong.append(x)
					"comp": if not D.comps.has(a[1]): wrong.append(x)
					"kin": if not D.kin.has(a[1]): wrong.append(x)
					"money", "renown", "morale", "food", "men", "standing", "skill", "give", "become", "health", "wealth", "powder", "garrison", "war", "peace", "wage", "heal", "wait", "path", "like", "love", "liege", "opinion", "ship", "hull": pass
					_: wrong.append(x)
	check(wrong.is_empty(), "%d choices all do something the game knows: %s" % [all.size(), wrong.slice(0, 12)])
	# An old save: take the new places out again, and let the game find them
	for id in w.s.cities.keys():
		if D.cities[id].realm in ["persia", "nepal", "ladakh", "bastar", "arakan", "kandy", "dutch"] or id in ["thatta", "benares", "ujjain", "masulipatnam"]: w.s.cities.erase(id)
	for r in ["persia", "nepal", "ladakh", "bastar", "arakan", "kandy", "dutch"]: w.s.realms.erase(r)
	for v in w.s.villages.keys():
		if not w.s.cities.has(D.villages[v].city): w.s.villages.erase(v)
	for l in w.s.lords.keys():
		if not w.s.realms.has(D.lords[l].realm): w.s.lords.erase(l)
	for c in w.s.cities:
		for g in ["opium", "cinnamon", "pashm", "carpets", "porcelain"]: w.s.cities[c].mult.erase(g)
	w.s.realms.dara.alive = false
	w._catch_up()
	check(w.s.cities.size() == 38 and w.s.villages.size() == 114 and w.s.realms.persia.alive and w.s.lords.has("rajasinha"), "an old save gains the new places")
	check(w.s.cities.benares.realm != "dara" and w.s.cities.kathmandu.realm == "nepal", "and a city whose masters are gone has gone to somebody near: %s" % w.s.cities.benares.realm)
	check(w.s.cities.delhi.mult.has("carpets") and w.s.cities.leh.has("wealth"), "with prices and wealth")
	for i in 120: w.step(0.25)
	check(true, "and a month goes by in it")
