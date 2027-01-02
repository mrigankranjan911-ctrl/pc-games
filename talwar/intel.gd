class_name Intel
extends RefCounted
## Where the lords are, as far as you've been told. Nobody knows today's answer: every court has last week's.
## In the save: s.trail {lord: [[day, x, y, city or ""]...]} is the truth, every second day. s.heard {lord: [day, x, y, city]} is what you know.

const KEEP := 9


static func day(w: World) -> void:
	var trail: Dictionary = w.s.get_or_add("trail", {})
	for id in w.s.lords:
		var st: Dictionary = w.s.lords[id]
		var p: Dictionary = w.party(st.party) if st.party >= 0 else {}
		var now: Array = []
		if not p.is_empty() and p.men > 0:
			now = [w.s.day, int(p.pos.x), int(p.pos.y), ""]
			if w.s.at == "" and p.pos.distance_to(w.s.pos) < sight(w):
				know(w, id, now)
		else:
			var c: String = st.held if World.data.cities.has(st.held) else w.seat(id)
			if c == "": c = World.data.lords[id].city
			now = [w.s.day, int(World.data.cities[c].at.x), int(World.data.cities[c].at.y), c]
		if int(w.s.day) % 2 == 0 or not trail.has(id):
			var t: Array = trail.get_or_add(id, [])
			t.append(now)
			if t.size() > KEEP:
				t.pop_front()
	if w.my_realm() != "":      # your own side writes to you
		hear(w, w.my_realm(), w.s.pos)


static func sight(w: World) -> float:
	return 120.0 + w.best("scout") * 9.0


static func know(w: World, id: String, what: Array) -> void:
	var h: Dictionary = w.s.get_or_add("heard", {})
	if not h.has(id) or h[id][0] < what[0]:
		h[id] = what


## Somebody of this realm has told you where the others are. The further off a lord is, the older the news. Returns how many were news to you.
static func hear(w: World, realm: String, from: Vector2, late := 0) -> int:
	var n := 0
	var trail: Dictionary = w.s.get_or_add("trail", {})
	for id in w.s.lords:
		if w.s.lords[id].realm != realm:
			continue
		var t: Array = trail.get(id, [])
		if t.is_empty():
			continue
		var far := Vector2(t[-1][1], t[-1][2]).distance_to(from)
		var old := clampi(int(far / 190.0) + late, 0, t.size() - 1)
		var was: float = w.s.get("heard", {}).get(id, [-99.0])[0]
		know(w, id, t[-1 - old])
		n += int(w.s.heard[id][0] > was)
	return n


## [where to put the pin, what to write by it]
static func where(w: World, id: String) -> Array:
	var st: Dictionary = w.s.lords[id]
	var h: Array = w.s.get("heard", {}).get(id, [])
	var home: String = World.data.lords[id].city
	if st.held == "you":
		return [w.s.pos, "your prisoner"]
	if h.is_empty():
		return [World.data.cities[home].at, "nobody's told you where he is; his home's in %s" % World.data.cities[home].name]
	var at := Vector2(h[1], h[2])
	var ago := int(w.s.day - h[0])
	var when := "today" if ago < 1 else ("yesterday" if ago == 1 else "%d days ago" % ago)
	var stale := ", so he could be anywhere by now" if ago > 20 else ""
	if h[3] != "":
		return [at, "at home in %s %s%s" % [World.data.cities[h[3]].name, when, stale]]
	return [at, "seen %s with his men, %s%s" % [w.near_text(at), when, stale]]
