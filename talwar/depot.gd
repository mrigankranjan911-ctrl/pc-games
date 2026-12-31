class_name Depot
## Towns that are built already, or being built while you ride towards them. The last few stay up, so going back is quick.

const KEEP := 3
static var up: Dictionary = {}      ## id: Town, oldest first
static var doing := ""
static var pace: Pace
static var half: Town             ## the one that's being built


## Starts on a town in the background, a few milliseconds a frame. Safe to call again and again.
static func start(id: String) -> void:
	if doing != "" and doing != id and id != "" and not up.has(id):      # you've changed your mind on the road
		stop()
	if id == "" or up.has(id) or doing != "" or not (World.data.cities.has(id) or World.data.villages.has(id)):
		return
	doing = id
	pace = Pace.new()
	var t := TownScene.plan(id)
	half = t
	await t.make(pace)
	doing = ""
	pace = null
	half = null
	_put(id, t)


## How hard to work: gently while the map's moving, harder when there's only a page to look at.
static func effort(resting: bool) -> void:
	if pace:
		pace.slice = 22000 if resting else 4000
		pace.gap = 1 if resting else 2


static func ready(id: String) -> bool:
	return up.has(id)


## Forget the one that's half built.
static func stop() -> void:
	if doing == "":
		return
	pace.stopped = true
	if half.field and half.field.get_parent() == null:
		half.field.free()
	half.free()
	doing = ""
	pace = null
	half = null


## The town, built. If it's half built, the rest is done at once.
static func take(id: String) -> Town:
	if doing != id:
		stop()
	if doing != "" and pace:
		pace.hurry = true
		while doing != "":
			await (Engine.get_main_loop() as SceneTree).process_frame
	if not up.has(id):
		var t := TownScene.plan(id)
		t.make(Pace.now())
		_put(id, t)
	return up[id]


static func _put(id: String, t: Town) -> void:
	up[id] = t
	for k in up.keys():
		if up.size() <= KEEP:
			break
		if k != id and up[k].get_parent() == null:
			up[k].free()
			up.erase(k)


## Hands a town back when you leave. It's kept as it was built, without the people and horses who stood in it.
static func back(id: String, t: Town) -> void:
	if id == "" or up.get(id, t) != t:
		t.queue_free()
		return
	t.M.solids.resize(t.own_solids)
	if t.get_parent():
		t.get_parent().remove_child(t)
	up.erase(id)      # to the young end of the line
	_put(id, t)


static func clear() -> void:
	stop()
	for k in up.keys():
		if is_instance_valid(up[k]) and up[k].get_parent() == null:
			up[k].free()
			up.erase(k)
