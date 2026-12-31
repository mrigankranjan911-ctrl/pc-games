class_name Story
## Your life before the game: eight picks, what they give and cost, who has heard about it, and the vow you made.

const STEPS := [["birth", "Where you were born"], ["child", "At ten"], ["teacher", "Who taught you"], ["youth", "At seventeen"], ["loss", "What you lost"], ["road", "How you left"], ["flaw", "What's wrong with you"], ["vow", "What you've sworn"]]
const VOW_DAYS := 730

static var origins: Array = []
static var talks: Array = []


static func read() -> void:
	origins.clear()
	talks.clear()
	for l in _lines("origins"):
		origins.append({step = l[0], id = l[1], title = l[2], text = l[3], who = l[4], does = l[5], tag = l[6]})
	for l in _lines("origin_talks"):
		var picks: Array = []
		for a: String in l.slice(4):
			var p := a.split("/")
			if p.size() >= 4:
				picks.append({text = p[0].strip_edges(), after = p[1].strip_edges(), like = float(p[2]), does = p[3].strip_edges()})
		talks.append({tag = l[0], who = l[1], moment = l[2], says = l[3], picks = picks})


static func _lines(from: String) -> Array:
	var out: Array = []
	var f := FileAccess.open("res://data/%s.txt" % from, FileAccess.READ)
	while f and not f.eof_reached():
		var l := f.get_line().strip_edges(true, false)
		if l != "" and l[0] != "#":
			out.append(l.split("|"))
	return out


static func find(tag: String) -> Dictionary:
	for o in origins:
		if o.tag == tag:
			return o
	return {}


## Every pick at this step that this person could have made.
static func choices(step: String, hero: Dictionary) -> Array:
	return origins.filter(func(o): return o.step == step and open_to(o.who, hero))


## "faith X", "samaj a,b", "sex f", "home delhi" or "after tag". A bare word after a comma belongs to the test before it. Every kind of test has to pass.
static func open_to(who: String, hero: Dictionary) -> bool:
	if who == "any":
		return true
	var kind := ""
	var ok := {}
	for part in who.split(",", false):
		var w := part.strip_edges().split(" ", false)
		if w.size() > 1:
			kind = w[0]
		var is_it: bool = w[-1] in hero.get("story", []) if kind == "after" else str(hero.get(kind, "")) == w[-1]
		ok[kind] = ok.get(kind, false) or is_it
	return not false in ok.values()


## Keeps only the picks that still make sense, after the player changes their mind about something earlier.
static func tidy(hero: Dictionary) -> void:
	var kept: Array = []
	var was: Array = hero.get("story", [])
	hero.story = kept
	for st in STEPS:
		for o in choices(st[0], hero):
			if o.tag in was:
				kept.append(o.tag)
				break


static func picked(hero: Dictionary, step: String) -> Dictionary:
	for t in hero.get("story", []):
		var o := find(t)
		if not o.is_empty() and o.step == step:
			return o
	return {}


static func pick(hero: Dictionary, o: Dictionary) -> void:
	var old := picked(hero, o.step)
	if not old.is_empty():
		hero.story.erase(old.tag)
	hero.story.append(o.tag)
	tidy(hero)


static func roll(hero: Dictionary) -> void:
	hero.story = []
	for st in STEPS:
		hero.story.append(choices(st[0], hero).pick_random().tag)


static func live(w: World) -> void:
	for t in w.s.me.story:
		w.effects(find(t).get("does", ""))
	w.s.cruel_then = w.s.deeds.cruelty


static func give(w: World, item: String) -> void:
	var g := w.gear()
	for slot in ["weapon", "shield", "coat", "hat", "hands", "boots", "jewel", "horse"]:
		if Gear.find(slot, item).is_empty():
			continue
		if g.get(slot, "") != "":
			w.s.bag.append([slot, g[slot]])
		g[slot] = item
		return


# --- What people make of it ----------------------------------------------------

## The next thing that this person has to say about your past, or nothing.
static func remark(w: World, id: String, moment: String) -> Dictionary:
	var had: Array = w.s.get_or_add("remarks", [])
	for t in talks:
		if t.moment == moment and t.tag in w.s.me.get("story", []) and _is(w, id, t.who) and not (t.tag + "/" + id) in had:
			return t
	return {}


static func _is(w: World, id: String, who: String) -> bool:
	if who == id or who == "any":
		return true
	var k := who.split(" ")
	if k.size() < 2:
		return false
	match k[0]:
		"samaj": return w.person(id).get("samaj", "") == k[1]
		"realm": return w.s.lords.has(id) and w.s.lords[id].realm == k[1]
	return false


static func said(w: World, id: String, t: Dictionary) -> void:
	w.s.get_or_add("remarks", []).append(t.tag + "/" + id)


static func answer(w: World, id: String, k: Dictionary) -> void:
	if w.s.lords.has(id):
		w.like_lord(id, w.warmth(k.like))
	elif w.s.kin.has(id):
		w.s.kin[id].love = clampf(w.s.kin[id].love + w.warmth(k.like), -50, 100)
	elif w.s.comps.has(id):
		var st: Dictionary = w.s.comps[id]
		st.like = clampf(st.like + w.warmth(k.like), -100, 100)
		if w.may_court(id) and k.like > 0:
			st.love = minf(100, st.love + w.warmth(k.like) * 0.7)
	w.effects(k.does)


# --- The vow -------------------------------------------------------------------

static func vow(w: World) -> String:
	for t: String in w.s.me.get("story", []):
		if t.begins_with("v_"):
			return t
	return ""


static func _held(w: World, realm: String) -> int:
	return w.s.cities.values().filter(func(c): return c.realm == realm).size()


## How it stands: [kept, near, broken, words]
static func progress(w: World) -> Array:
	var days := int(w.s.day - World.START)
	match vow(w):
		"v_throne":
			var n := _held(w, "mine")
			return [w.s.emperor, n >= 6, false, "You hold %d cities." % n if n else "You don't hold a city yet."]
		"v_land": return [w.s.own != "" or not w.s.fiefs.is_empty(), false, false, "Nobody's given you a village yet."]
		"v_prince":
			var n := _held(w, "aurangzeb")
			var start: int = World.data.cities.values().filter(func(c): return c.realm == "aurangzeb").size()
			return [n == 0 or w.s.lords.aurangzeb.held != "", n * 2 <= start and n < start, false, "He holds %d %s." % [n, "city" if n == 1 else "cities"]]
		"v_mercy":
			var c: float = w.s.deeds.cruelty - w.s.get("cruel_then", 0.0)
			return [days >= VOW_DAYS, false, c >= 4.0, "%d days kept, of %d.%s" % [days, VOW_DAYS, " It's been close." if c > 0 else ""]]
		"v_house":
			var n := w.with_me().size()
			return [not w.spouses().is_empty() and n >= 4, not w.spouses().is_empty(), false, "It wants a marriage, and four companions at the table. You have %d." % n]
		"v_hundred": return [w.men() >= 100, w.men() >= 75, false, "You lead %d." % w.men()]
		"v_rich": return [w.s.money >= 10000, w.s.money >= 7000, false, "You have %d rupees, and it wants 10,000." % w.s.money]
		"v_delhi": return [days >= VOW_DAYS, false, not w.s.cities.delhi.realm in ["dara", "mine"], "%d days, of %d." % [days, VOW_DAYS]]
	return [false, false, false, ""]


static func watch_vow(w: World) -> void:
	var v := vow(w)
	if v == "" or w.s.get("vow", "") in ["vow_kept", "vow_broken"]:
		return
	var p := progress(w)
	var now := "vow_broken" if p[2] else ("vow_kept" if p[0] else ("vow_near" if p[1] else ""))
	if now == "" or now == w.s.get("vow", ""):
		return
	w.s.vow = now
	match now:
		"vow_kept": w.effects("renown 40, morale 20")
		"vow_broken": w.effects("renown -15, morale -20")
	if now == "vow_kept":
		w.s.points += 2
	for t in talks:
		if t.tag == v and t.moment == now:
			w.news.append({kind = "vow", what = now, tag = v})
			return


static func vow_says(tag: String, what: String) -> String:
	for t in talks:
		if t.tag == tag and t.moment == what:
			return t.says
	return ""


# --- In words ------------------------------------------------------------------

const SKILLS := {sword = "Sword", command = "Command", trade = "Trade", talk = "Talk", scout = "Scouting", charm = "Charisma"}

## Effects as short pieces of text: [[words, good]]
static func words(does: String) -> Array:
	var out: Array = []
	for part in does.split(",", false):
		var w := part.strip_edges().split(" ", false)
		if w.size() < 2:
			continue
		var n := float(w[-1])
		var sg := "%+d" % int(n)
		match w[0]:
			"skill": out.append(["%s %s" % [SKILLS[w[1]], sg], n > 0])
			"money": out.append(["%s rupees" % sg, n > 0])
			"renown": out.append(["Renown %s" % sg, n > 0])
			"morale": out.append(["Morale %s" % sg, n > 0])
			"men": out.append(["%s men" % sg, n > 0])
			"food": out.append(["More food" if n > 0 else "Less food", n > 0])
			"health": out.append(["Health %s" % sg, n > 0])
			"heal": out.append(["Heals %d%% faster" % int(n), n > 0])
			"wage": out.append(["Wages %s%%" % sg, n < 0])
			"samaj": out.append(["%s %s" % [World.data.samaj[w[1]].name, sg], n > 0])
			"realm": out.append(["%s %s" % [World.cap(World.data.realms[w[1]].name), sg], n > 0])
			"lord": out.append(["%s %s" % [World.data.lords[w[1]].name, sg], n > 0])
			"comp": out.append(["%s %s" % [World.data.comps[w[1]].name, sg], n > 0])
			"kin": out.append(["%s %s" % [World.data.kin[w[1]].name, sg], n > 0])
			"deed": out.append([{learning = "Known for learning", justice = "Known to be just", honour = "Known for a kept word" if n > 0 else "Word doubted", peace = "Known for peace", fame = "Famous", cruelty = "Called cruel", lies = "Called a liar"}.get(w[1], World.cap(w[1])), not (n < 0 or w[1] in ["cruelty", "lies"])])
			"goods": out.append(["%s %s" % [World.data.goods[w[1]].name, sg], n > 0])
			"give":
				for slot in ["weapon", "shield", "coat", "hat", "hands", "boots", "jewel", "horse"]:
					var g := Gear.find(slot, w[1])
					if not g.is_empty():
						out.append([g.name, true])
						break
	return out
