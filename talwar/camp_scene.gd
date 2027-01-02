class_name CampScene
extends TownScene
## Your own camp, on foot. Everybody who rides with you is here, by the fire, and can be talked to.

const IDLE := ["sit-cross", "sit-cross-talk", "sit-ground-idle"]


func _place() -> Town:
	var t := Tents.new()
	t.id = w.near_city()
	t.seed_ = 7 + (absi(hash(Vector2i(w.s.pos / 40.0))) % 9973)
	t.land = World.land_at(w.s.pos)
	t.men = w.men()
	t.pals = _guests().size()
	t.food = Mood.foods(w) + ["salt", "sugar", "pepper", "spice"].filter(func(g): return w.s.goods.get(g, 0) > 0)
	t.tint = Color("a3301f") if w.my_realm() == "" else w.realm_colour(w.my_realm()).darkened(0.1)
	return t


func land() -> String:
	return TownScene.land_of(w.near_city())


func _culture() -> String:
	return w.realm_culture(World.data.cities[w.near_city()].realm)


## Wives, husbands and lovers first, then companions.
func _guests() -> Array:
	return c.camp_people()


func _folk() -> void:
	var t: Tents = town
	var mine: Array = w.spouses() + w.lovers()
	var seats: Array = t.seats.duplicate()
	var beside: Array = t.spots.beside.duplicate()
	var i := 0
	for who: String in _guests():
		var p: Dictionary = w.person(who)
		var is_comp: bool = w.s.comps.has(who)
		var look_ := comp_look(p) if is_comp else _great_look(p, p.sex, _culture(), land())
		var talk: Callable = c._my_companion.bind(who) if is_comp else c._my_love.bind(who)
		var called: String = p.name + (", your %s" % c._tie(who) if who in mine else "")
		var hurt: bool = is_comp and w.s.comps[who].hurt > 0
		var s: Dictionary
		var how: String = IDLE[i % 3]
		if who in mine and not beside.is_empty():
			s = beside.pop_front()
			how = ["idle-listening", "idle-a", "idle-talking"][i % 3]
		elif not seats.is_empty():
			s = seats.pop_front()
		elif not beside.is_empty():
			s = beside.pop_front()
			how = "idle-foldarms"
		else:
			break
		if hurt:
			called += " (hurt)"
			how = "sit-ground-idle"
		var k := _key(s.at, s.face, called, look_, talk, how)
		k.set_meta("comp_id", who)
		i += 1
	# the men, as they are
	var kinds: Array = []
	for tr in w.s.troops:
		for n in mini(tr.n, 12):
			kinds.append(tr)
	kinds.shuffle()
	var mates: Array = t.mates
	for k in mini(mini(kinds.size(), mates.size()), 20):
		var mate := _add(mates[k].at, mates[k].face + rng.randf_range(-0.2, 0.2), _soldier(kinds[k]), ["sit-cross", "sit-ground-idle", "sit-cross-talk", "sit-ground-idle"][k % 4])
		mate.set_meta("arm", Army.units[kinds[k].u].arm)
		_give_words(mate, "camp")
	var cook: Dictionary = t.spots.cook
	_key(cook.at, cook.face, "The cook", _look("m", "kurta"), c._pot.bind(c.close), "idle-talking")
	var b: Dictionary = t.spots.barber
	_key(b.at, b.face, "The barber", _look("m", "kurta"), c._barber, "idle-foldarms")
	if w.men() > 0:
		_key(Vector3(3.0, 0, -10.6), PI, "The sentry", _soldier(kinds[0]), c.break_camp, "idle-a", true)
		var ser := _soldier(kinds[-1])
		_key(Vector3(-4.6, 0, 9.0), PI, "The drill sergeant", ser, c._camp, "idle-foldarms", true)
	var realm := (Color("c8262c") if w.my_realm() == "" else w.realm_colour(w.my_realm())).to_html(false)
	var hk: String = w.gear().get("horse", "")
	for n in 1 + mini(3, w.men() / 6):
		var h := HorseView.new()
		var kind: Dictionary = Gear.find("horse", hk) if n == 0 and hk != "" else Gear.HORSES.values()[n % 2]
		h.setup(Horse.new(kind, -0.3 + n * 0.3), realm)
		add_child(h)
		var s: Dictionary = t.spots.horses[n]
		h.position = s.at + Vector3(0, 0.02, 0)
		h.rotation.y = s.face
		t.M.solids.append({at = Vector2(h.position.x, h.position.z), half = Vector2(0.7, 1.0), turn = 0.0, top = 1.8})
		horses.append(h)
	doors.append({at = t.spots.tent.at + Vector3(0, 0, 0.3), called = "Your tent", words = "Go into your tent", go = c._tent})
	doors.append({at = t.start + Vector3(0, 0, -4.6), called = "The road", words = "Strike camp", go = c.break_camp})
	if w.men() > 8:      # somebody always has a drum
		var f: Vector3 = t.mates[0].at
		_add(f + Vector3(0.6, 0, -1.6), PI, _look("m", "kurta"), "drumming")


func _soldier(tr: Dictionary) -> Dictionary:
	var d := Army.man(tr.u)
	var g: Dictionary = d.gear.duplicate()
	if g.get("hat", "") == "helmet":
		g.hat = Gear.HAT_OF.get(_culture(), "plain")
	return Gear.look_of(g, "m", d.turban, rng.randf())


func _tidy() -> void:
	for p in crowd.duplicate():
		if p.has_meta("comp_id") and not p.get_meta("comp_id") in _guests():
			crowd.erase(p)
			p.queue_free()


func _list() -> void:
	c._camp()


func _leave() -> void:
	c.break_camp()


func _way_out() -> String:
	return "L strike camp"
