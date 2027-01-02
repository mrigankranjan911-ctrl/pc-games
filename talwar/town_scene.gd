class_name TownScene
extends Node3D
## Walking about in a city or a village: you, the crowd, and the people worth talking to.

var app
var c: Campaign
var w: World
var id := ""
var town: Town
var me := Person.new()
var crowd: Array[Person] = []
var cam := Camera3D.new()
var look := 0.0
var tilt := -0.12
var vel := Vector3.ZERO
var near: Person
var close: Array[Person] = []     ## within talking distance or so
var hud := Control.new()
var layer := CanvasLayer.new()
var asked := false
var step_clock := 0.0
var steps: Array = []
var foot := AudioStreamPlayer.new()
var ready_ := false
var rng := RandomNumberGenerator.new()
var hut_folk := {}
var bubble := StyleBoxFlat.new()

const KINDS := {camp = "one of your men", beggar = "a beggar", child = "a child", clerk = "a clerk", drunk = "a man who's leaning", farmer = "a farmer", foreigner = "a foreigner", guard = "a guard", mulla = "a mulla", porter = "a porter", priest = "a priest", seller = "a stallholder", singer = "a singer", soldier = "a soldier", widow = "a widow"}
var horses: Array[HorseView] = []
var inside := ""                  ## the room you're in
var outside := {}                 ## the street, folded away while you're in one
var doors: Array = []             ## {at, called, words, go}
var door := {}

const WORK := {fruit = "farm-harvest"}
const SELLERS := ["Pepper! Straight off the boat!", "Feel that. Go on, feel it. That's muslin.", "Brass! It'll outlive your sons!", "Pots! If it breaks, you were holding it wrong.", "Grain, grain, honest weight!", "Mangoes from Malihabad, sahib!"]


func _ready() -> void:
	bubble.bg_color = Color(0.96, 0.89, 0.74, 0.94)
	bubble.border_color = Color("8c622c")
	bubble.set_border_width_all(2)
	bubble.set_corner_radius_all(8)
	rng.seed = hash(id) + int(w.s.day)
	Crowd.clear()
	get_viewport().use_occlusion_culling = true
	town = _place()
	add_child(town)
	add_child(me)
	me.setup(_my_look(), true)
	me.position = town.start
	_folk()
	add_child(cam)
	cam.fov = 64
	cam.near = 0.1
	cam.far = 420
	cam.current = true
	add_child(layer)
	layer.layer = 0
	layer.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.draw.connect(_draw_hud)
	for i in 3:
		steps.append(load("res://assets/sounds/step%d.wav" % i))
	foot.volume_db = -20
	add_child(foot)
	ready_ = true
	_camera(1.0)
	grab()


## You, in what you're wearing. The barber and the headgear button change it while you stand there.
func _my_look() -> Dictionary:
	var realm := Color("c8262c") if w.my_realm() == "" else w.realm_colour(w.my_realm())
	return Gear.look_of(c._my_gear(), w.s.me.sex, realm.to_html(false), 0.3)


func dress_me() -> void:
	var at := me.position
	var turn := me.rotation.y
	me.queue_free()
	me = Person.new()
	add_child(me)
	me.setup(_my_look(), true)
	me.position = at
	me.rotation.y = turn


func _place() -> Town:
	return Depot.up[id] if Depot.ready(id) and Depot.up[id].get_parent() == null else TownScene.plan(id)


## Leaving for good: the town goes back to be used again.
func give_back() -> void:
	ready_ = false
	if inside != "":
		for n in [outside.town] + outside.crowd + outside.horses:
			if n != outside.town:
				n.free()
		Depot.back(id, outside.town)
		outside = {}
	else:
		Depot.back("" if town is Tents else id, town)


## A city or a village, laid out but not built. Adding it to the world builds it.
static func plan(id: String) -> Town:
	var town := Town.new()
	town.id = id
	town.seed_ = absi(hash(id)) % 99991
	if World.data.cities.has(id):
		var d: Dictionary = World.data.cities[id]
		town.land = d.land
		town.size = float(d.people)
	else:
		town.is_city = false
		town.size = 12 + absi(hash(id)) % 7
		town.of_city = World.data.villages[id].city
		town.land = World.data.cities[town.of_city].land
	return town


func _folk() -> void:
	if town.is_city:
		_city_folk()
	else:
		_village_folk()


func grab() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _exit_tree() -> void:
	get_viewport().use_occlusion_culling = false
	if not outside.is_empty() and is_queued_for_deletion():
		for n in [outside.town] + outside.crowd + outside.horses:
			n.free()
		outside = {}
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


## Clothes by country: what women and men wear (more often = listed twice), what's on their heads, faces and dyes.
const WEAR := {
	mughal = {f = ["f_ghagra", "f_ghagra", "f_jama"], m = ["m_kurta", "m_kurta", "m_jama"], hats = ["plain", "plain", "mughal", "cap"], veil = 1.0, heads = ["m1", "m7", "m8", "m2", "m10", "m12"], women = ["f1", "f2", "f3", "f4"], cloth = ["d8cdb4", "c9b78f", "b8a888", "a5794a", "7d8a86", "5e6f86", "9a4a38", "cfc4b2"], dyes = ["b5382c", "d9a441", "3f7d6e", "e8dcc0", "4a6a9c", "c96a3a", "7a3b5e", "8fa65a"]},
	afghan = {f = ["f_jama", "f_jama", "f_ghagra"], m = ["m_kurta"], hats = ["afghan", "afghan", "cap"], veil = 1.0, heads = ["m3", "m11", "m9", "m2"], women = ["f1", "f3"], cloth = ["8c7a5e", "a89878", "5e5a4e", "7a4a36", "c9b78f"], dyes = ["7a2a2a", "2f4a5e", "3a5a3e", "5a3a5e"]},
	rajput = {f = ["f_ghagra"], m = ["m_kurta", "m_jama"], hats = ["rajput", "rajput", "rajput", "plain"], veil = 0.95, heads = ["m1", "m2", "m10", "m11", "m8"], women = ["f1", "f2", "f4"], cloth = ["f0e8d6", "e8dcc0", "e4d3a8", "d8cdb4"], dyes = ["c8262c", "e08a1e", "e0a820", "d0407a", "2f8f6a", "8a2a6a"]},
	gujarat = {f = ["f_ghagra", "f_ghagra", "f_sari"], m = ["m_jama", "m_kurta"], hats = ["plain", "deccan", "cap"], veil = 0.8, heads = ["m1", "m8", "m7", "m10"], women = ["f1", "f2", "f4"], cloth = ["f0e8d6", "e8dcc0", "cfc4b2", "d9b878"], dyes = ["a3301f", "2a5a8a", "d9a441", "6a2a4a", "2f7a5a"]},
	deccani = {f = ["f_sari", "f_sari", "f_jama"], m = ["m_jama", "m_kurta", "m_dhoti"], hats = ["deccan", "deccan", "plain", "cap"], veil = 0.4, heads = ["m7", "m5", "m10", "m2", "m12"], women = ["f2", "f4"], cloth = ["e8dcc0", "c9b78f", "a5794a", "6a7a5e", "8a3a3a"], dyes = ["6a2a4a", "2f5a4a", "b5382c", "c98a2a", "3a3a6a"]},
	maratha = {f = ["f_sari"], m = ["m_kurta", "m_dhoti", "m_dhoti"], hats = ["deccan", "deccan", "plain"], veil = 0.1, heads = ["m7", "m12", "m10", "m2"], women = ["f2", "f4"], cloth = ["f0e8d6", "e8dcc0", "d8cdb4", "c96a3a"], dyes = ["2f6a3a", "7a1f3a", "c8641e", "3a2a5a", "a3301f"]},
	forest = {f = ["f_sari"], m = ["m_dhoti", "m_dhoti", "m_dhoti", "m_kurta"], hats = ["plain", "", "", "plain"], veil = 0.0, heads = ["m5", "m7", "m12"], women = ["f2"], cloth = ["d8cdb4", "a5794a", "b8a888", "8c5a3c"], dyes = ["a3301f", "e8dcc0", "c96a3a", "8c5a3c"]},
	southern = {f = ["f_sari"], m = ["m_dhoti", "m_dhoti", "m_dhoti", "m_jama"], hats = ["", "", "plain", ""], veil = 0.0, heads = ["m5", "m7", "m12", "m10"], women = ["f2", "f2", "f4"], cloth = ["f4ecd8", "f0e8d6", "e8dcc0", "e4c98a"], dyes = ["8a1f2a", "c88a1e", "1f6a4a", "5a1f4a", "d8541e", "2a4a7a"]},
	malabar = {f = ["f_sari"], m = ["m_dhoti", "m_dhoti", "m_dhoti", "m_dhoti", "m_kurta"], hats = ["", "", "", "cap"], veil = 0.05, heads = ["m5", "m7", "m12", "m10"], women = ["f2", "f4"], cloth = ["f6f0e0", "f4ecd8", "f0e8d6"], dyes = ["f4ecd8", "f0e8d6", "c8a24a", "8a1f2a", "e8dcc0"]},
	eastern = {f = ["f_sari"], m = ["m_dhoti", "m_kurta", "m_jama"], hats = ["cap", "plain", "", "cap"], veil = 0.45, heads = ["m7", "m5", "m1", "m12"], women = ["f2", "f4"], cloth = ["f4ecd8", "e8dcc0", "b8c0b0", "8a9a9a"], dyes = ["f0e8d6", "c8262c", "2a5a7a", "d9a441", "3f7d6e"]},
	ahom = {f = ["f_sari", "f_sari", "f_jama"], m = ["m_dhoti", "m_dhoti", "m_kurta"], hats = ["plain", "plain", ""], veil = 0.0, heads = ["m1", "m8", "m7"], women = ["f1", "f4"], cloth = ["d8b86a", "e8dcc0", "c9a45a", "f0e8d6"], dyes = ["d8b04a", "c89a3a", "8a1f2a", "2a2a3a", "e8dcc0"]},
	firangi = {f = ["f_sari", "f_sari", "f_jama"], m = ["m_dhoti", "m_kurta", "m_jama"], hats = ["hat", "", "plain", "cap"], veil = 0.35, heads = ["m5", "m7", "m12", "m6"], women = ["f2", "f4", "f3"], cloth = ["f0e8d6", "2a2a30", "5a3a2a", "d8cdb4"], dyes = ["2a4a7a", "8a1f2a", "f0e8d6", "2f6a4a", "c98a2a"]},
	newar = {f = ["f_sari", "f_sari", "f_jama"], m = ["m_kurta", "m_jama", "m_kurta"], hats = ["cap", "cap", "plain", "cap"], veil = 0.0, heads = ["m1", "m8", "m7", "m9"], women = ["f1", "f4"], cloth = ["d8cdb4", "b8a888", "8a7a62", "e8dcc0"], dyes = ["7a1a22", "2a2a30", "a3301f", "c98a2a", "3a4a3a"]},
	ladakhi = {f = ["f_jama"], m = ["m_jama", "m_jama", "m_padded"], hats = ["karakul", "cap", "karakul"], veil = 0.0, heads = ["m8", "m9", "m1"], women = ["f1", "f3"], cloth = ["6a2a30", "7a3a2a", "5a4a3a", "8a6a4a"], dyes = ["7a1f2a", "3a2a5a", "2f5a7a", "c98a2a", "a3301f"]},
	arakan = {f = ["f_sari", "f_sari", "f_jama"], m = ["m_dhoti", "m_dhoti", "m_jama"], hats = ["plain", "", "plain"], veil = 0.0, heads = ["m8", "m1", "m9", "m7"], women = ["f1", "f4"], cloth = ["e8dcc0", "d8b86a", "c9a45a", "b85a3a"], dyes = ["c8262c", "d9a441", "2a5a5a", "7a2a4a", "e8a04a"]},
}
const WEAR_OF := {kabul = "afghan", ahmedabad = "gujarat", surat = "gujarat", burhanpur = "deccani", aurangabad = "deccani", kandahar = "afghan", benares = "mughal", ujjain = "maratha"}


## The country a city belongs to, in clothes, talk and building.
static func land_of(city: String) -> String:
	return WEAR_OF.get(city, Landmarks.KIND_OF.get(city, "mughal"))


static func folk(land_: String, sex: String, r: RandomNumberGenerator, rich := false) -> Dictionary:
	var k: Dictionary = WEAR[land_]
	var any := func(a: Array) -> Variant: return a[r.randi() % a.size()]
	if sex == "f":
		var d: String = any.call(k.dyes)
		var d2: String = any.call(k.dyes)
		return {body = any.call(k.f), head = People.kin(any.call(k.women), posmod(hash(r.state), 60)), hat = "veil" if r.randf() < k.veil else "", dye = Color(d).lightened(r.randf() * 0.12).to_html(false), dye2 = d2 if d2 != d else "e0c080", print = 0.8 if r.randf() < (0.6 if land_ in ["rajput", "gujarat"] else 0.35) else 0.0}
	var body: String = any.call(k.m)
	if rich and body != "m_dhoti":
		body = "m_jama"
	var hat: String = any.call(k.hats)
	var white := body == "m_dhoti" and (r.randf() < 0.75 or land_ == "firangi")
	var head: String = People.kin("m4" if r.randf() < 0.14 else any.call(k.heads), posmod(hash(r.state), 60))
	if body == "m_dhoti" and (hat == "hat" or head == "m6"):
		hat = ""
		head = "m7"
	return {body = body, head = head, hat = hat, dye = ["f4ecd8", "ece2cc", "e4d8bc"][r.randi() % 3] if white else any.call(k.cloth), dye2 = any.call(k.dyes), print = 0.9 if rich else 0.0}


# --- Who's about ---------------------------------------------------------------

func _culture() -> String:
	return w.realm_culture(World.data.cities[id if town.is_city else World.data.villages[id].city].realm)


func _look(sex: String, coat := "", rich := false) -> Dictionary:
	var coated := coat in ["padded", "mail"]
	if not coated and town.is_city and rng.randf() < (0.16 if town.S.kind == "firangi" or id in Landmarks.QUARTER else 0.03):
		if sex == "m":
			return {body = "m_jama", head = "m6", hat = "hat", dye = ["2a2a30", "4a3a2a", "3a4a5a"][rng.randi() % 3], dye2 = "f0e8d6"}
	var l := TownScene.folk(land(), sex, rng, rich)
	if sex == "m" and coat != "" and not (coat != "mail" and l.body == "m_dhoti"):
		l.body = "m_" + coat
	if coated:
		l.dye = People.CLOTH[rng.randi() % People.CLOTH.size()]
		l.hat = Gear.HATS[Gear.HAT_OF[_culture()]].model
	return l


func land() -> String:
	return TownScene.land_of(id if town.is_city else World.data.villages[id].city)


func _add(at: Vector3, yaw: float, look_: Dictionary, idle := "idle-a", sword := false) -> Person:
	var p := Person.new()
	add_child(p)
	if not look_.get("own", {}).is_empty() or not Crowd.knows(idle):
		p.setup(look_, sword)
	else:
		p.join(look_, sword)
	p.position = at
	p.rotation.y = yaw
	p.start(idle)
	crowd.append(p)
	return p


## Somebody you can talk to.
func _key(at: Vector3, yaw: float, called: String, look_: Dictionary, talk: Callable, idle := "idle-a", sword := false) -> Person:
	var p := _add(at, yaw, look_, idle, sword)
	p.called = called
	p.talk = talk
	return p


## Steps to the right and forward of a place, whichever way round the town was built.
func _off(x: float, z: float) -> Vector3:
	return Vector3(x * town.flip, 0, z)


func _city_folk() -> void:
	var st: Dictionary = w.s.cities[id]
	var shops := town.shops
	var realm: String = w.realm_colour(st.realm).to_html(false)
	# The ones that matter, near the square where you can find them
	var by := shops.duplicate()
	by.sort_custom(func(a, b): return absf(a.at.z - town._cross) < absf(b.at.z - town._cross))
	var trades := [["The grain and cloth merchant", func(): c._market(id), "idle-talking"], ["The armourer", func(): c._armoury(id, "weapon"), "idle-foldarms"], ["The coat and turban maker", func(): c._armoury(id, "coat"), "idle-a"], ["The jeweller", func(): c._armoury(id, "jewel"), "idle-talking"]]
	for i in trades.size():
		var s: Dictionary = by[i * 2 % by.size()]
		_key(s.at - Vector3(sin(s.face), 0, cos(s.face)) * 0.2, s.face, trades[i][0], _look("m", "jama", true), trades[i][1], trades[i][2])
	var sarai: Vector3 = town.spots.sarai.at
	_key(sarai + _off(-3.0, 3.0), PI, "The horse dealer", _look("m", "jama", true), func(): c._armoury(id, "horse"), "idle-foldarms")
	for i in 3:
		var h := HorseView.new()
		var hk: Dictionary = Gear.HORSES[["tattu", "marwari", "turki", "arabi"][(i + absi(hash(id))) % 4]]
		h.setup(Horse.new(hk, -0.4 + i * 0.5), realm)
		add_child(h)
		h.position = sarai + _off(-7.0 - i * 2.6 + (0 if i < 2 else 1.0), 5.0 + i * 1.3) + Vector3(0, 0.02, 0)
		town.M.solids.append({at = Vector2(h.position.x, h.position.z), half = Vector2(0.7, 1.0), turn = 0.0, top = 1.8})
		horses.append(h)
	_key(Vector3(4.6, 0, -town.half.y + 13.0), -0.6 + PI, "The recruiting officer", _look("m", "mail"), func(): c._hire(id), "idle-foldarms", true)
	var court: Vector3 = town.spots.court.at
	_key(court + Vector3(-3.4, 0, 2.0), PI, "The doorkeeper of the court", _look("m", "jama", true), go_in.bind("court"), "idle-a", true)
	doors.append({at = court + Vector3(0, 0, 2.6), called = "The court", words = "Go into the court", go = go_in.bind("court")})
	doors.append({at = sarai + _off(0.0, 2.2), called = "The sarai", words = "Go into the sarai", go = go_in.bind("inn")})
	if id == "delhi":
		_key(court + Vector3(3.4, 0, 2.0), PI, "The keeper of the throne", _look("m", "jama", true), c._throne, "idle-a")
	var seat := CrownPages.realm_at(id)
	if seat not in ["", "dara"] and st.realm == "mine":
		_key(court + Vector3(3.4, 0, 2.0), PI, "The keeper of the throne", _look("m", "jama", true), CrownPages.throne.bind(c, seat), "idle-a")
	_key(sarai + _off(3.5, 1.0), PI, "The innkeeper's boy", _look("m", "kurta"), go_in.bind("inn"), "idle-talking")
	_key(town.spots.gate.at + Vector3(-3.6, 0, 2.0), 0.4, "The gatekeeper", _look("m", "mail"), _gate_talk, "idle-foldarms", true)
	for i in 4:       # guards at the gates
		var at: Vector3 = (town.spots.gate.at if i < 2 else court + Vector3(0, 0, 5.0)) + Vector3(2.9 if i % 2 else -2.9, 0, 0.0)
		var l := _look("m", "mail")
		l.dye = realm
		l.dye2 = realm
		l.hat = "helmet"
		_give_words(_add(at, 0.0 if i < 2 else PI, l, "idle-a", true), "guard")
	# Shopkeepers calling, customers looking
	for i in shops.size():
		var s: Dictionary = shops[i]
		if i % 3 == 0:
			_give_words(_add(s.seat, s.face, _look("m"), ["sit-cross", "sit-cross-talk", "sit-ground-idle"][i / 3 % 3]), "seller")
		elif i % 4 == 1:
			var p := _add(s.at + Vector3(0, 0, rng.randf_range(-0.8, 0.8)), s.face + PI + rng.randf_range(-0.4, 0.4), _look("f" if rng.randf() < 0.45 else "m"), ["idle-talking", "idle-listening", "idle-a"][i % 3])
			p.called = ""
	_walkers(22 if town.size > 200 else 15)
	var by_side := 2.6 if town.S.square == "four_towers" else 0.0        # out from under the arches
	_add(Vector3(3.8 + by_side, 0, town._cross + 3.8 - by_side), 2.4, _look("m"), "drumming")
	_give_words(_add(Vector3(5.2 + by_side, 0, town._cross + 2.6 - by_side), 2.9, _look("f"), "dance-reach-hip"), "singer")
	for i in 3:
		_add(Vector3(6.8 + by_side + i * 0.8, 0, town._cross + 0.2 - i * 0.9), -0.7 - i * 0.2, _look("f" if i == 1 else "m"), "idle-listening")


func _walkers(n: int) -> void:
	for i in n:
		var way: Array = town.ways[i % town.ways.size()]
		var t := rng.randf()
		var sex := "f" if rng.randf() < 0.42 else "m"
		var l := _look(sex, "", rng.randf() < 0.3)
		var p := _add((way[0] as Vector3).lerp(way[1], t), 0.0, l)
		var side := Vector3(rng.randf_range(-0.9, 0.9), 0, 0) if absf(way[0].x - way[1].x) < 1.0 else Vector3(0, 0, rng.randf_range(-0.9, 0.9))
		p.line = [way[0] + side, way[1] + side]
		p.position += side
		p.there = rng.randf() < 0.5
		p.pace = rng.randf_range(0.95, 1.45)
		p.walk_clip = "walk-female" if sex == "f" else ["walk-relaxed", "walk-formal", "walk-relaxed", "walk-large"][i % 4]
		p.idle_clip = "idle-a"
		var said: Array = (["widow", "farmer", "porter"] if town.is_city else ["farmer", "widow"]) if sex == "f" else (["porter", "clerk", "soldier", "farmer", "mulla", "priest", "beggar", "drunk", "singer"] if town.is_city else ["farmer", "porter", "soldier", "beggar"])
		_give_words(p, "foreigner" if l.get("hat", "") == "hat" and sex == "m" else said[rng.randi() % said.size()])


func _village_folk() -> void:
	var v: Dictionary = World.data.villages[id]
	var st: Dictionary = w.s.villages[id]
	var h: Dictionary = town.spots.headman
	var old := _look("m", "jama")
	old.head = "m4"
	_key(h.at, h.face, "%s, the headman" % v.head, old, func(): c.village_menu(id), "idle-a")
	if st.trouble != "none":
		_key(town.spots.well.at, town.spots.well.face, "A worried woman at the well", _look("f"), c._trouble.bind(id), "idle-talking")
	var y: Dictionary = town.spots.young
	for i in 3:
		var p := _key(y.at + Vector3(i * 1.1, 0, (i % 2) * 0.8), y.face - i * 0.5, "Young men looking for work" if i == 1 else "", _look("m", "kurta"), func(): c.village_menu(id), ["idle-foldarms", "idle-talking", "idle-listening"][i])
		if i != 1:
			p.talk = Callable()
	_add(town.spots.store.at, town.spots.store.face, _look("m", "kurta"), "farm-harvest")
	_add(Vector3(-7.4, 0, 2.0), 0.8, _look("m"), "sit-ground-idle")
	_add(Vector3(-8.0, 0, 3.6), 1.4, _look("m"), "sit-ground-idle")
	_add(Vector3(11.5, 0, 6.0), 2.0, _look("m", "kurta"), "chop-wood")
	_add(Vector3(-9.4, 0, -3.2), 2.6, _look("f"), "farm-watering")
	for i in 3:
		_add(Vector3(-22.0 + i * 20.0, 0, 38.5), PI, _look("f" if i % 2 else "m", "kurta"), "farm-plantseed")
	_walkers(9)


## How a companion looks in three dimensions.
func comp_look(k: Dictionary) -> Dictionary:
	if Faces.has(k.get("pic", "")):
		return Faces.look(k.pic, k.sex)
	for d in w.comp_men([k.id]):
		return Gear.look_of(d.gear, k.sex, d.turban, d.roll)
	return _look(k.sex)


# --- Rooms --------------------------------------------------------------------

## Folds the street away and builds the room. The street is still there when you come out.
func go_in(what: String) -> void:
	if inside != "":
		return
	c.close()
	Guard.doing("a visit to the %s in %s" % ["court" if what == "court" else "sarai", World.data.cities[id].name])
	outside = {town = town, crowd = crowd, horses = horses, doors = doors, at = me.position, look = look, lamp = Look.lamp, air = Look.air}
	for n in [town] + crowd + horses:
		remove_child(n)
	inside = what
	crowd = []
	horses = []
	doors = []
	var r := Room.new()
	r.kind_ = what
	r.id = id
	r.land = town.land
	r.size = town.size
	r.seed_ = town.seed_
	var held: String = w.s.cities[id].realm
	r.tint = Color("8a1f2a").lerp(w.realm_colour(held), 0.35).darkened(0.08)
	town = r
	add_child(r)
	me.position = r.start
	look = 0.0
	tilt = -0.06
	near = null
	if what == "court":
		_court_folk()
	else:
		_inn_folk()
	doors.append({at = r.spots.exit.at, called = "The way out", words = "Back to the street", go = go_out})
	cam.position = me.position + Vector3(0, 2, -1)
	_camera(1.0)
	app.sound("deal")
	asked = true


func go_out() -> void:
	if inside == "":
		return
	c.close()
	for n in [town] + crowd + horses:
		n.queue_free()
	inside = ""
	town = outside.town
	crowd = outside.crowd
	horses = outside.horses
	doors = outside.doors
	for n in [town] + crowd + horses:
		add_child(n)
	for p: Person in crowd:
		p.resume()
	me.position = outside.at + Vector3(0, 0, -1.2)
	look = PI
	Look.lamp = outside.lamp
	Look.air = outside.air
	Look.apply(get_viewport())
	Look.opened()
	outside = {}
	near = null
	_camera(1.0)
	app.sound("deal")
	asked = true
	Guard.doing("a walk in " + World.data.cities[id].name)


## Clothes for somebody who matters. seed_: the same person always wears the same thing.
func _great_look(p: Dictionary, sex: String, culture: String, kind: String) -> Dictionary:
	if Faces.has(p.get("pic", "")):
		var f := Faces.look(p.pic, sex)
		if p.get("faith", "") != "C" and p.get("rank", "") != "zamindar" and not str(f.body).ends_with("dhoti") and not str(f.body).ends_with("sari"):
			f.print = 2.0      # brocade
		return f
	var r := RandomNumberGenerator.new()
	r.seed = hash(p.id)
	var l := TownScene.folk(kind, sex, r, true)
	l.dye = ["8a1f2a", "2a4a6a", "3f6a4a", "c9a04a", "6a2a5a", "e8dcc0", "a8481e", "35566e", "d8c8a0"][r.randi() % 9]
	l.dye2 = ["d9a441", "e0c080", "b5382c", "f0e8d6"][r.randi() % 4]
	l.print = 2.0      # brocade
	if sex == "m":
		if p.get("faith", "") == "C" and kind == "firangi":
			return {body = "m_jama", head = "m6", hat = "hat", dye = "2a2a30", dye2 = "f0e8d6", print = 0.0}
		if kind not in ["southern", "malabar", "forest"]:
			l.body = "m_jama"
		l.hat = Gear.HATS[Gear.HAT_OF.get(culture, "plain")].model
		if int(p.age) >= 56:
			l.head = "m4"
		elif l.head in People.KIN.m4:
			l.head = "m1"
	return l


func _court_folk() -> void:
	var r: Room = town
	var held: String = w.s.cities[id].realm
	var culture := w.realm_culture(held)
	var colour: String = w.realm_colour(held).to_html(false)
	var kind := land()
	# Who's at home: lords, best first, then their relatives
	var lords: Array = World.data.lords.values().filter(func(l): return l.city == id and w.s.lords[l.id].realm == held and w.s.lords[l.id].held == "" and w.s.lords[l.id].party < 0)
	var rank := {ruler = 0, great = 1, zamindar = 2}
	lords.sort_custom(func(a, b): return rank[a.rank] + (3 if w.s.lords[a.id].get("retired", false) else 0) < rank[b.rank] + (3 if w.s.lords[b.id].get("retired", false) else 0))
	var spare: Array = r.stands.duplicate()
	var seat: Dictionary = r.seats[0]
	if held != "mine" and not lords.is_empty():
		var l: Dictionary = lords.pop_front()
		_key(seat.at, seat.face, l.name, _great_look(l, l.get("sex", "m"), culture, kind), c.lord.bind(l.id, c.close), "sit-cross-talk")
	elif held == "mine":
		doors.append({at = Vector3(0, 0, r.half.y - 5.9), called = "Your seat", words = "Sit down and rule", go = c._court.bind(id)})
	for i in lords.size():
		if spare.is_empty():
			break
		var s: Dictionary = spare.pop_front()
		_key(s.at, s.face, lords[i].name, _great_look(lords[i], lords[i].get("sex", "m"), culture, kind), c.lord.bind(lords[i].id, c.close), ["idle-a", "idle-foldarms", "idle-listening"][i % 3], true)
	var kin: Array = World.data.kin.values().filter(func(k): return w.s.kin[k.id].state in ["", "promised"] and w.s.lords[k.house].realm == held and World.data.lords[k.house].city == id and w.s.lords[k.house].held == "")
	for i in mini(kin.size(), spare.size()):
		var k: Dictionary = kin[i]
		var s: Dictionary = spare.pop_back()
		_key(s.at, s.face, k.name, _great_look(k, k.sex, culture, kind), c.kin.bind(k.id, c.close), ["idle-listening", "idle-a", "idle-talking"][i % 3])
	# The secretary on the carpet, guards by the throne and the door, and people who want something
	var clerk := _add(Vector3(-1.7, 0, 6.3), PI - 0.5, _look("m", "jama", true), "sit-cross")
	_give_words(clerk, "clerk")
	for q: float in [-1.0, 1.0]:
		for z: float in [r.half.y - 2.6, -r.half.y + 1.0]:
			var g := _look("m", "mail")
			g.dye = colour
			g.dye2 = colour
			g.hat = "helmet"
			_give_words(_add(Vector3(q * (3.1 if z > 0.0 else 2.3), 0, z), PI if z > 0.0 else 0.0, g, "idle-a", true), "guard")
	for i in mini(spare.size(), 9):
		var s: Dictionary = spare[i * 2 % spare.size()] if i * 2 < spare.size() else spare[(i * 2 + 1) % spare.size()]
		var p := _add(s.at, s.face, _look("m", "jama", true), ["idle-listening", "idle-talking", "idle-a", "idle-foldarms"][i % 4], i % 3 == 0)
		_give_words(p, ["clerk", "soldier", "mulla" if kind in ["mughal", "afghan", "deccani"] else "priest"][i % 3])
	_give_words(_add(Vector3(0.7, 0, 3.4), 0.05, _look("m"), "idle-subtle"), "farmer")
	_give_words(_add(Vector3(-0.5, 0, 3.0), 0.1, _look("f"), "idle-listening"), "widow")
	if held in World.data.realms and World.data.realms[held].capital == id and w.s.own != "" or held == "mine" and CrownPages.realm_at(id) != "":
		var realm := CrownPages.realm_at(id)
		_key(Vector3(1.9, 0, 6.2), PI, "The keeper of the throne", _look("m", "jama", true), c._throne if realm == "dara" else CrownPages.throne.bind(c, realm), "idle-a")


func _inn_folk() -> void:
	var r: Room = town
	var k: Dictionary = r.spots.keeper
	_key(k.at, k.face, "The innkeeper", _look("m", "kurta"), _inn, "idle-talking")
	var seats: Array = r.seats.duplicate()
	var stands: Array = r.stands.duplicate()
	var here: Array = w.s.comps.keys().filter(func(x): return w.s.comps[x].city == id and w.s.comps[x].state == "")
	for i in here.size():
		var d: Dictionary = World.data.comps[here[i]]
		var s: Dictionary = stands[i / 2] if i % 2 and i / 2 < 3 else seats.pop_at(mini(2 + i, seats.size() - 1))
		var p := _key(s.at, s.face, d.name, comp_look(d), c.companion.bind(here[i], id), ["sit-cross", "idle-foldarms", "sit-ground-idle", "idle-listening"][i % 4], i % 2 == 1 and float(d.fight) > 45)
		p.set_meta("comp", here[i])
	stands = stands.slice(3)
	var s: Dictionary = seats.pop_back()
	_key(s.at, s.face, "A man with dice", _look("m", "kurta"), _dice, "sit-cross")
	s = seats.pop_back()
	_key(s.at, s.face, "A traveller", _look("m", "jama", true), _traveller, "sit-cross-talk")
	s = stands.pop_front()
	_key(s.at, s.face, "Men looking for a master", _look("m", "padded"), c._hire.bind(id), "idle-foldarms", true)
	_add(s.at + Vector3(0.9, 0, 0.35), s.face + 0.4, _look("m", "kurta"), "idle-listening", true)
	for i in mini(seats.size(), 8):
		s = seats[i]
		_give_words(_add(s.at, s.face, _look("f" if i % 5 == 3 else "m"), ["sit-cross", "sit-ground-idle", "sit-cross-talk", "sit-cross"][i % 4]), ["porter", "soldier", "clerk", "widow", "drunk", "farmer", "singer", "porter"][i])
	var at: Vector3 = r.spots.music.at
	_add(at + Vector3(0.7, 0, 0.4), PI, _look("m"), "drumming")
	_give_words(_add(at + Vector3(-0.9, 0, 0.3), PI - 0.3, _look("m"), "sit-ground-idle"), "singer")
	_give_words(_add(at + Vector3(-0.1, 0, -0.9), PI, _look("f"), "dance-reach-hip"), "singer")
	_add(Vector3(-3.3, 0, r.half.y - 1.75), 0.0, _look("m"), "idle-talking")       # the cook
	var chair := _free_spot(r)
	_key(chair, atan2(-chair.x, -chair.z), "The barber", _look("m", "kurta"), c._barber, "idle-talking")


## Somewhere to stand that nobody's using, near the way in.
func _free_spot(r: Room) -> Vector3:
	for z in 8:
		for q: float in [1.0, -1.0]:
			var at := Vector3(q * 1.9, 0, -r.half.y + 2.2 + z * 0.8)
			var moved: Vector3 = r.keep_out(at, 0.45)
			if moved.distance_to(at) < 0.05 and crowd.all(func(p): return p.position.distance_to(at) > 1.1):
				return at
	return Vector3(1.6, 0, -r.half.y + 2.4)


## Dice for money. The house odds are on the button.
func _dice() -> void:
	var day := int(w.s.day)
	var d: Dictionary = w.s.get_or_add("dice", {day = -1, n = 0})
	if d.day != day:
		d.day = day
		d.n = 0
	var box := c._page("A man with dice", null, "He's got three fingers on one hand, and he throws with that one. \"Two dice each, high total takes the money. Ties are mine, because it's my mat.\"")
	c._note(box, "You'd win 44 times in 100. You have %d rupees." % w.s.money)
	for stake: int in [20, 100, 400]:
		c._act(box, "Play for %d rupees" % stake, func():
			d.n += 1
			var a := [w.rng.randi_range(1, 6), w.rng.randi_range(1, 6)]
			var b := [w.rng.randi_range(1, 6), w.rng.randi_range(1, 6)]
			var won: bool = a[0] + a[1] > b[0] + b[1]
			w.s.money += stake if won else -stake
			app.sound("cash" if won else "bad")
			c._tell("You throw %d and %d. He throws %d and %d." % [a[0], a[1], b[0], b[1]], null, ("You're %d rupees up. He looks at his own dice as though they'd been introduced to him under a false name." if won else "You're %d rupees down. \"Somebody has to be,\" he says kindly.") % stake, _dice), "He's had enough of you for today" if d.n >= 6 else "", w.s.money >= stake and d.n < 6)
	c._act(box, "Leave it", c.close)


func _traveller() -> void:
	var box := c._page("A traveller", null, "\"I've come a long way to sit on this floor,\" the traveller says, moving over to make room.")
	c._note(box, w.rumour(id))
	c._note(box, "\"%s\"" % w.whisper(id))
	var news: Array = w.s.realms.keys().filter(func(r): return w.s.realms[r].alive)
	var a: String = news[absi(hash(int(w.s.day / 3.0)) + hash(id)) % news.size()]
	var foes: Array = news.filter(func(o): return o != a and w.at_war(a, o)).map(func(o): return w.realm_name(o))
	c._note(box, "%s is %s." % [World.cap(w.realm_name(a)), "at war with " + ", ".join(foes) if not foes.is_empty() else "at peace, for now"])
	c._act(box, "Where can I find people worth hiring?", func():
		var free: Array = w.s.comps.keys().filter(func(x): return w.s.comps[x].state == "" and w.s.comps[x].city != id)
		free.sort_custom(func(x, y): return World.data.cities[w.s.comps[x].city].at.distance_to(w.s.pos) < World.data.cities[w.s.comps[y].city].at.distance_to(w.s.pos))
		var said: Array = free.slice(0, 3).map(func(x): return "%s, %s, was in %s." % [World.data.comps[x].name, World.data.comps[x].job.to_lower(), World.data.cities[w.s.comps[x].city].name])
		c._tell("A traveller", null, "\n".join(said) if not said.is_empty() else "\"You've got all the good ones already.\"", _traveller))
	c._act(box, "Safe roads to you", c.close)


# --- Small talk ----------------------------------------------------------------

func _inn() -> void:
	var box := c._page("The sarai", c._scene("caravanserai", 260), "\"A bed's two rupees, and the bugs are free,\" says the innkeeper. \"They all say they're going to Agra. Nobody ever says why.\"")
	c._note(box, w.rumour(id))
	c._note(box, "\"%s\"" % w.whisper(id))
	c._act(box, "Buy the storyteller a drink (12 rupees)", func(): Legends.ask(c, id, _inn), "He knows about things that aren't for sale" if Legends.may_ask(w) else "One a night. He has to walk home", Legends.may_ask(w))
	c._act(box, "Learn a poem from the singer (20 rupees)", Courting.learn.bind(c, id, _inn), "" if Courting.may_learn(w, id) else "One a day, and you have to be able to pay", Courting.may_learn(w, id))
	c._act(box, "Who's here to court?", Courting.page.bind(c, _inn, id), "The innkeeper's wife knows everybody who isn't spoken for")
	c._act(box, "Rest until morning", func():
		w.s.path = []
		w.step(1.0)
		c._digest_quiet()
		w.s.hp = w.full_hp()
		c.close())
	var men: int = w.men()
	var cost := 10 + men * 2
	var fed: bool = w.s.get("feast", -9) >= int(w.s.day) - 3
	c._act(box, "Buy supper for all your men (%d rupees)" % cost, func():
		w.s.money -= cost
		w.s.feast = int(w.s.day)
		w.s.morale = minf(100.0, w.s.morale + 8.0)
		app.sound("cash")
		c._tell("The sarai", c._scene("caravanserai", 260), "%d men, two cauldrons and one song, which has forty verses. They'll complain about the road tomorrow, and mean it less." % maxi(men, 1), c.close), "Raises their spirits. Once every four days" if not fed else "They've only just eaten here", w.s.money >= cost and not fed)
	c._act(box, "Who's in town?", c._people.bind(id))
	c._act(box, "Thank you", c.close)


func _gate_talk() -> void:
	var box := c._page("The gate", null, "The gatekeeper has a list, and you're not on it, and it doesn't matter.")
	c._act(box, "Leave the city", c._go_out)
	c._act(box, "What should I see here?", func():
		c._tell("The gatekeeper", null, World.data.cities[id].text, c.close))
	c._act(box, "Stay a while", c.close)


# --- Moving about --------------------------------------------------------------

func busy() -> bool:
	return c.open or app.screen != null


func _input(e: InputEvent) -> void:
	if busy() or not e is InputEventMouseMotion or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	look -= e.relative.x * 0.0028 * app.sensitivity
	tilt = clampf(tilt - e.relative.y * 0.0024 * app.sensitivity, -0.9, 0.5)


func _unhandled_input(e: InputEvent) -> void:
	if busy() or not visible:
		return
	if e.is_action_pressed("ui_cancel"):
		app.pause_campaign()
		get_viewport().set_input_as_handled()
	elif e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_E, KEY_ENTER:
				if near:
					speak(near)
				elif not door.is_empty():
					app.click()
					door.go.call()
			KEY_TAB:
				_list()
			KEY_L:
				_leave()


func _list() -> void:
	c._city_menu(id) if town.is_city else c.village_menu(id)


func _leave() -> void:
	if inside != "":
		go_out()
	else:
		c._go_out()


## What this passer-by has to say. Nobody says the same thing twice in one visit.
func _chat(p: Person, kind: String) -> void:
	if p.get_meta("left", 0.0) > 0.0:
		return
	var pool: Array = World.data.street.get(kind, [])
	if pool.is_empty():
		return
	var said: Array = w.s.get_or_add("street_heard", [])
	var fresh := pool.filter(func(l): return not hash(l) in said)
	if fresh.is_empty():
		for l in pool:
			said.erase(hash(l))
		fresh = pool
	# About half the time it's something that you'd only hear in this country.
	var local: Array = World.data.street_lands.get(land(), {}).get(kind, []).filter(func(l): return not hash(l) in said)
	if not local.is_empty() and rng.randf() < 0.55:
		fresh = local
	# Now and then it's about what you're wearing.
	var kin_: String = {child = "child", soldier = "soldier", guard = "soldier", camp = "soldier", seller = "merchant", clerk = "merchant", widow = "woman", singer = "woman" if p.sex == "f" else "innkeeper", mulla = "priest", priest = "priest", porter = "innkeeper"}.get(kind, "")
	var on: Array = World.data.clothes.get(w.dressed(), {}).get(kin_, []).filter(func(l): return not hash(l) in said)
	if not on.is_empty() and rng.randf() < 0.22:
		fresh = on
	# Or how the place is doing.
	var luck: Array = Estate.says(w, id).filter(func(l): return not hash(l) in said) if kind != "child" and World.data.fortunes.size() and (w.s.cities.has(id) or w.s.villages.has(id)) else []
	if not luck.is_empty() and rng.randf() < 0.25:
		fresh = luck
	# Or guns. Everybody has an opinion about guns.
	var arm: String = p.get_meta("arm", "")
	var bang: String = ("gunner" if arm == "gun" else ("archer" if arm in ["bow", "horsebow"] else ["oldsword", "mates"][rng.randi() % 2])) if kind == "camp" else {soldier = ["gunner", "oldsword", "archer"][rng.randi() % 3], guard = "oldsword", widow = "wife"}.get(kind, "")
	var guns: Array = World.data.guns.get(bang, []).filter(func(l): return not hash(l) in said)
	if not guns.is_empty() and rng.randf() < (0.4 if arm in ["gun", "bow", "horsebow"] else 0.18):
		fresh = guns
	var l: String = fresh[rng.randi() % fresh.size()]
	said.append(hash(l))
	p.set_meta("says", l)
	p.set_meta("left", 3.0 + l.length() * 0.05)


func _give_words(p: Person, kind: String) -> void:
	p.set_meta("kind", kind)
	p.talk = _chat.bind(p, kind)


func speak(p: Person) -> void:
	if p.has_meta("kind"):
		app.click()
		p.talk.call()
		return
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	app.click()
	p.talk.call()


func _process(dt: float) -> void:
	if not ready_ or not visible:
		return
	dt = minf(dt, 0.05)
	var stop := busy()
	if stop:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		asked = true
	elif asked:
		asked = false
		_tidy()
		grab()
	var wish := Vector2.ZERO
	if not stop:
		wish = Vector2(float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)), float(Input.is_physical_key_pressed(KEY_W)) - float(Input.is_physical_key_pressed(KEY_S)))
	walk(wish, Input.is_physical_key_pressed(KEY_SHIFT), dt)
	Crowd.tick(dt)
	near = null
	close.clear()
	var best := 3.4
	for p in crowd:
		p.live(dt, me.position)
		var d := p.position.distance_to(me.position)
		if d > 13.0:
			continue
		close.append(p)
		if p.has_meta("left"):
			p.set_meta("left", p.get_meta("left") - dt)
		if p.has_meta("kind"):
			d += 0.8       # somebody with business comes first
		if p.talk.is_valid() and d < best:
			best = d
			near = p
		d = p.position.distance_to(me.position)
		if d < 0.62 and d > 0.01 and p.position.y < 0.3:
			me.position += (me.position - p.position).normalized() * (0.62 - d)
	door = {}
	if near == null:
		for d in doors:
			if (d.at as Vector3).distance_to(me.position) < 2.6:
				door = d
	for h in horses:
		h.sync(dt)
	_camera(dt)
	hud.queue_redraw()


## People who've joined you don't go on sitting there.
func _tidy() -> void:
	for p in crowd.duplicate():
		if p.has_meta("comp") and w.s.comps[p.get_meta("comp")].state != "":
			crowd.erase(p)
			p.queue_free()


func walk(wish: Vector2, run: bool, dt: float) -> void:
	var ahead := Vector3(sin(look), 0, cos(look))
	var right := Vector3(-cos(look), 0, sin(look))
	var want := (ahead * wish.y + right * wish.x).limit_length(1.0) * (5.2 if run else 2.6)
	vel = vel.lerp(want, 1.0 - exp(-dt * 9.0))
	me.position = town.keep_out(me.position + vel * dt, 0.34)
	me.position.y = 0.0 if town.is_city else maxf(town.field.height(me.position.x, me.position.z), 0.0)
	var v := vel.length()
	if v > 0.4:
		me.rotation.y = lerp_angle(me.rotation.y, atan2(vel.x, vel.z), 1.0 - exp(-dt * 11.0))
	if v < 0.35:
		me.play("idle-a")
	elif v < 3.4:
		me.play("f/walk", v / 1.45)
	else:
		me.play("f/jog", v / 4.0)
	step_clock += v * dt
	if step_clock > (0.85 if v < 3.4 else 1.4):
		step_clock = 0.0
		foot.stream = steps.pick_random()
		foot.pitch_scale = randf_range(0.9, 1.1)
		foot.play()


func _camera(dt: float) -> void:
	var ahead := Vector3(sin(look) * cos(tilt), sin(tilt), cos(look) * cos(tilt))
	var side := Vector3(-cos(look), 0, sin(look))
	var head := me.position + Vector3(0, 1.62, 0)
	var at := head + side * 0.42 - ahead * 3.0 + Vector3(0, 0.22, 0)
	at.y = maxf(at.y, 0.25)
	at = head.lerp(at, town.clear_way(head, at))
	cam.position = cam.position.lerp(at, 1.0 - exp(-dt * 18.0))
	if inside != "":
		cam.position = (town as Room).round_pillars(cam.position)
	cam.look_at(cam.position + ahead)
	me.visible = cam.position.distance_to(head) > 0.7


func _way_out() -> String:
	return "L back outside" if inside != "" else "L leave"


func _draw_hud() -> void:
	if busy():
		return
	var font: Font = Kit.semi
	var s := hud.size
	var line := func(at: Vector2, text: String, px: int, colour: Color, wide := -1.0) -> void:
		var al := HORIZONTAL_ALIGNMENT_CENTER if wide > 0.0 else HORIZONTAL_ALIGNMENT_LEFT
		hud.draw_string_outline(font, at, text, al, wide, px, 6, Color(0, 0, 0, 0.7))
		hud.draw_string(font, at, text, al, wide, px, colour)
	var names: Array = []        # where names already stand, nearest first, so that they never print over one another
	var order := close
	order.sort_custom(func(a, b): return a.position.distance_squared_to(me.position) < b.position.distance_squared_to(me.position))
	for p: Person in order:
		if p.get_meta("left", 0.0) > 0.0 and p.position.distance_to(me.position) < 13.0 and not cam.is_position_behind(p.position + Vector3(0, 2.0, 0)):
			var b := cam.unproject_position(p.position + Vector3(0, 2.05, 0)).clamp(Vector2(230, 90), s - Vector2(230, 170))
			var words: String = p.get_meta("says")
			var tall := font.get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_CENTER, 400, 17).y
			hud.draw_style_box(bubble, Rect2(b - Vector2(214, tall + 8), Vector2(428, tall + 18)))
			hud.draw_multiline_string(font, b + Vector2(-200, 16 - tall), words, HORIZONTAL_ALIGNMENT_CENTER, 400, 17, -1, Color(0.16, 0.08, 0.05))
		if p.called == "" or p.position.distance_to(me.position) > 13.0:
			continue
		var at := p.position + Vector3(0, 2.15, 0)
		if cam.is_position_behind(at):
			continue
		var q := cam.unproject_position(at)
		var on := p == near
		var half := font.get_string_size(p.called, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x * 0.5 + 6.0
		if names.any(func(o): return absf(o.x - q.x) < o.z + half and absf(o.y - q.y) < 17.0):
			continue
		names.append(Vector3(q.x, q.y, half))
		line.call(q - Vector2(160, 0), p.called, 17 if on else 14, Color(0.98, 0.80, 0.38) if on else Color(1, 0.95, 0.85, 0.8), 320.0)
	for d in doors:
		var at: Vector3 = d.at + Vector3(0, 2.3, 0)
		if (d.at as Vector3).distance_to(me.position) < 16.0 and not cam.is_position_behind(at):
			line.call(cam.unproject_position(at) - Vector2(160, 0), d.called, 17 if d == door else 14, Color(0.98, 0.80, 0.38) if d == door else Color(0.80, 0.90, 1.0, 0.85), 320.0)
	if near == null and not door.is_empty():
		line.call(Vector2(0, s.y * 0.80), "E   %s" % door.words, 21, Color(1, 0.95, 0.85), s.x)
	if near:
		var who: String = near.get_meta("kind", "")
		line.call(Vector2(0, s.y * 0.80), "E   Talk to %s" % (KINDS[who] if who != "" else near.called[0].to_lower() + near.called.substr(1) if near.called.begins_with("The ") or near.called.begins_with("A ") or near.called.begins_with("Young") or near.called.begins_with("Men ") else near.called.split(",")[0]), 21, Color(1, 0.95, 0.85), s.x)
	line.call(Vector2(24, s.y - 24), "WASD walk    Shift run    E talk    Tab everything in one list    %s    Esc pause" % _way_out(), 14, Color(1, 0.95, 0.85, 0.85))
