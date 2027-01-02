class_name Courting
## Winning somebody over: what they like to hear, meetings, poems, gifts and nights.
## Extra things kept for each person: meet (day), gift (day), poems (the ones they've heard), night (day).

const TALK_EVERY := 3.0
const MEET_EVERY := 4.0
const GIFT_EVERY := 8.0
const POEM_EVERY := 3.0
const MEET_AT := 8.0          ## how fond somebody has to be to meet you alone
const NIGHT_AT := 60.0        ## and to let you stay the night

## tone: [what it's called, for "likes to hear"]
const TONES := {kind = "kindness", honest = "plain truth", brave = "daring", learned = "clever talk", tease = "teasing", boast = "big promises", flatter = "compliments", coin = "good business", hard = "hard words"}
const FROM_LIKES := {battle = {brave = 2, boast = 1, hard = 1}, honour = {honest = 2, brave = 1}, learning = {learned = 2, honest = 1}, trade = {coin = 2, tease = 1}, justice = {honest = 2, kind = 1}, peace = {kind = 2, flatter = 1}, fame = {flatter = 2, boast = 2}}
const FROM_HATES := {lies = {boast = -2, flatter = -1}, cruelty = {hard = -2}, poverty = {coin = 1}}
const FROM_TRAITS := {merry = {tease = 1}, sly = {tease = 1}, proud = {flatter = 1, tease = -1}, kind = {kind = 1, hard = -1}, solemn = {tease = -1, learned = 1}, brave = {brave = 1}, restless = {brave = 1}, honest = {honest = 1, boast = -1}, generous = {kind = 1}, hard = {hard = 1}, clever = {learned = 1}, learned = {learned = 1}, curious = {learned = 1}, vain = {flatter = 1}, greedy = {coin = 1}, loyal = {honest = 1}, doubting = {flatter = -1}}
const POEMS_FOR := {battle = "valour", honour = "valour", learning = "wisdom", justice = "wisdom", trade = "jest", peace = "rain", fame = "love"}
const ABOUT := {love = "love", jest = "the funny side of love", valour = "courage", wisdom = "wisdom", rain = "rain and trees"}
## id: [name, price, who loves it, what happens when it's right]
const GIFTS := {jasmine = ["A string of jasmine", 4, "peace", "It goes into {her} hair at once. All evening you keep finding petals on your sleeve."],
	mynah = ["A mynah that swears in Turki", 40, "trade", "\"What's it saying?\" asks {n}. You tell {them}. {n} teaches it two more before supper."],
	attar = ["Attar of roses from Kannauj", 60, "fame", "One drop on the wrist. {n} holds it out for you to tell {them} what it smells of. It takes you a while to answer."],
	book = ["A book, copied by hand", 90, "learning", "{n} opens it in the middle, reads four lines, and forgets that you're there. It's the best thing that's happened all month."],
	box = ["A sandalwood box with a secret drawer", 100, "trade", "{n} finds the drawer in the time it takes you to sit down. There's a second one. You didn't know about the second one."],
	well = ["A new well for {her} poorest street", 140, "justice", "{n} doesn't thank you. {She} takes you to see it. There's a queue, and it's laughing."],
	dagger = ["A dagger with a jade hilt", 160, "battle", "{n} balances it on one finger, throws it into the doorpost, and looks at you as if you'd only just come in."],
	word = ["Your own ring, and your word with it", 25, "honour", "\"You'll want this back,\" says {n}, closing {her} hand on it. \"You'll have to come and ask.\""]}

static var poems := {}       ## id: {id, about, title, lines}
static var places := {}      ## id: {id, name, pic, loves, where, opens}
static var beats := {}       ## place or "any": [{says, picks: [{tone, text, good, bad}]}]


static func _static_init() -> void:
	for l in Story._lines("poems"):
		poems[l[0]] = {id = l[0], about = l[1], title = l[2], lines = l[3].replace(" / ", "\n")}
	var pic := []
	for line in FileAccess.get_file_as_string("res://data/meets.txt").split("\n", false):
		var p := Array(line.substr(1).split("|")).map(func(x): return x.strip_edges())
		match line[0]:
			"@": places[p[0]] = {id = p[0], name = p[1], pic = p[2], loves = p[3].split(" "), where = p[4], opens = ""}
			":": places[places.keys()[-1]].opens = line.substr(1).strip_edges()
			"&":
				pic = []
				beats.get_or_add(p[0], []).append({says = p[1], picks = pic})
			">":
				var a: PackedStringArray = p[1].split(" ! ")
				pic.append({tone = p[0].get_slice("]", 0).trim_prefix("["), text = p[0].get_slice("] ", 1), good = a[0], bad = a[1]})


# --- Rules ---------------------------------------------------------------------

static func state(w: World, id: String) -> Dictionary:
	return w.s.kin[id] if w.s.kin.has(id) else w.s.comps[id]


static func first(w: World, id: String) -> String:
	return w.person(id).name.trim_prefix("Dona ").trim_prefix("Kunwar ").get_slice(" ", 0)


## Puts the name and the right he or she into a line.
static func fill(w: World, id: String, text: String) -> String:
	var f: bool = w.person(id).sex == "f"
	var words := {n = first(w, id), she = "she" if f else "he", her = "her" if f else "his", them = "her" if f else "him", She = "She" if f else "He", Her = "Her" if f else "His", herself = "herself" if f else "himself"}
	return text.format(words)


## How each way of talking goes down with somebody, from -2 to 2.
static func tastes(id: String) -> Dictionary:
	var p: Dictionary = World.data.kin[id] if World.data.kin.has(id) else World.data.comps[id]
	var t := {}
	var add := func(d: Dictionary):
		for k in d:
			t[k] = clampi(t.get(k, 0) + d[k], -2, 2)
	add.call(FROM_LIKES.get(p.likes, {}))
	add.call(FROM_HATES.get(p.hates, {}))
	for x in World.data.people.get(id, {}).get("traits", "").split(","):
		add.call(FROM_TRAITS.get(x.strip_edges(), {}))
	return t


static func worth(taste: int) -> float:
	return {-2: -3.0, -1: -1.0, 0: 1.0, 1: 2.5, 2: 4.0}[taste]


static func poem_taste(id: String) -> String:
	var p: Dictionary = World.data.kin[id] if World.data.kin.has(id) else World.data.comps[id]
	return POEMS_FOR.get(p.likes, "love")


## The better somebody knows you, the less one evening changes.
static func warm(w: World, id: String, n: float) -> int:
	var st := state(w, id)
	var was: float = st.love
	st.love = clampf(st.love + w.warmth(n) * (clampf(1.1 - was / 110.0, 0.35, 1.0) if n > 0.0 else 1.0), -50, 100)
	if w.s.comps.has(id):
		st.like = clampf(st.like + n * 0.4, -50, 100)
	return roundi(st.love - was)


static func known(w: World) -> Array:
	if not w.s.has("poems"):
		w.s.poems = ["lamp"]
	return w.s.poems


static func stage(love: float) -> String:
	if love >= 85: return "Would follow you anywhere"
	if love >= 60: return "In love with you"
	if love >= 40: return "Very fond of you"
	if love >= 22: return "Likes you, and it shows"
	return "Curious about you" if love >= MEET_AT else "Hardly knows you"


## Can you see each other today? Companions have to be with you, or in the same town.
static func near(w: World, id: String) -> bool:
	if w.s.comps.has(id):
		var st: Dictionary = w.s.comps[id]
		return st.state == "with" or st.state in ["", "home"] and st.city == w.s.at
	var k: Dictionary = w.s.kin[id]
	if k.state in ["wed", "lover"] and not k.get("rides", false):
		return w.s.get("home", "") == w.s.at and w.s.at != ""
	return k.get("rides", false) or World.data.lords[World.data.kin[id].house].city == w.s.at


## Why you can't stay the night, or "".
static func night_bar(w: World, id: String) -> String:
	var st := state(w, id)
	var n := first(w, id)
	if w.bond(id) not in ["wed", "lover"]:
		if w.person(id).likes == "honour" or World.data.people.get(id, {}).get("wed", "") in ["wife", "husband"]:
			return fill(w, id, "{n} won't, before a wedding. {She}'s said so, and {she} means it")
		if st.love < NIGHT_AT:
			return "When %s is in love with you: %d, and you're at %d" % [n, NIGHT_AT, st.love]
	elif st.love < 15:
		return fill(w, id, "{n} would rather not. You've some making up to do")
	if w.s.day - st.get("night", -99.0) < 3:
		return fill(w, id, "Not again so soon. {She} has things to do in the morning")
	return ""


## Everybody who could still be won, nearest first. All of them are grown up and near your age.
static func hopes(w: World) -> Array:
	var out: Array = []
	for id in w.s.kin:
		var st: Dictionary = w.s.kin[id]
		if w.may_court(id) and st.state in ["", "promised"]:
			out.append([w.s.pos.distance_to(World.data.cities[World.data.lords[World.data.kin[id].house].city].at), id])
	for id in w.s.comps:
		var st: Dictionary = w.s.comps[id]
		if w.may_court(id) and st.get("bond", "") == "" and st.state in ["", "with"]:
			out.append([0.0 if st.state == "with" else w.s.pos.distance_to(World.data.cities[st.city].at), id])
	out.sort()
	return out.map(func(x): return x[1])


static func where(w: World, id: String) -> String:
	if w.s.comps.has(id) and w.s.comps[id].state == "home" or w.s.kin.has(id) and w.s.kin[id].state in ["wed", "lover"] and not w.s.kin[id].get("rides", false):
		return "at home in %s" % House.name_(w) if w.s.get("home", "") != "" else "staying with friends, until you find a house"
	if w.s.comps.has(id):
		return "rides with you" if w.s.comps[id].state == "with" else "is out with your caravan" if w.s.comps[id].state == "van" else "at the sarai in %s" % World.data.cities[w.s.comps[id].city].name
	if w.s.kin[id].get("rides", false):
		return "rides with you"
	return "at court in %s" % World.data.cities[World.data.lords[World.data.kin[id].house].city].name


## The next thing worth doing, in plain words.
static func next_step(w: World, id: String) -> String:
	var st := state(w, id)
	var bond := w.bond(id)
	if bond == "wed":
		return ""
	if st.love < MEET_AT:
		return "Sit and talk. At %d {she}'ll meet you alone." % MEET_AT
	if st.love < 40:
		return "Meet {them} alone, bring something {she} likes, and find a poem about %s. At 40 you can speak of marriage." % ABOUT[poem_taste(id)]
	var bar := w.marriage_bar(id)
	if bar != "":
		return bar if w.s.kin.has(id) or World.data.people.get(id, {}).get("wed", "") == "wife" else bar + (" {She} could still share your tent, at %d." % int(w.lover_needs(id)) if st.love < w.lover_needs(id) else " {She} could still share your tent.")
	if w.s.kin.has(id):
		var v := w.family_view(id)
		if v.sum < 50:
			var l: Dictionary = World.data.lords[World.data.kin[id].house]
			return "{She}'d say yes. The family needs %d more: gifts and tasks for %s, or a bigger name for you.%s" % [50 - int(v.sum), l.name, " Or run away together, at 70." if st.love < 70 else " Or run away together."]
		return "Ask the family. They'll say yes."
	return "Ask {them} to marry you." if st.love >= 55 else "A little more: at 55 you can ask {them} to marry you."


# --- Pages -----------------------------------------------------------------------

static func heart_icon(v: float) -> String:
	return "no" if v < 0.0 else ("" if v == 0.0 else ("heart" if v < 5.0 else "heart2"))


## Marks an answer with how it'll go down: one heart, two, or a cross.
static func mark(c: Campaign, b: Button, v: float) -> void:
	var k := heart_icon(v)
	if not c.app.hints or k == "":
		return
	b.icon = Kit.tex("ui/ic_%s.png" % k)
	b.add_theme_constant_override("icon_max_width", 30 if k == "heart2" else 15)
	for s in ["icon_normal_color", "icon_hover_color", "icon_pressed_color"]:
		b.add_theme_color_override(s, Kit.ROSE if k != "no" else Kit.DIM)


## What a written answer does to somebody's feelings.
static func in_words(changes: String) -> float:
	var n := 0.0
	for x in changes.split(",", false):
		var a := x.strip_edges().split(" ")
		if a[0] in ["like", "love"]:
			n += float(a[1])
	return n


static func moved(w: World, id: String, n: int) -> String:
	if n == 0:
		return ""
	return "\n\n%s: love %+d, now %d of 100." % [first(w, id), n, int(state(w, id).love)]


## The heart, what they like to hear, and what to do next.
static func summary(c: Campaign, box: Control, id: String) -> void:
	var w := c.w
	var st := state(w, id)
	var r := Kit.row(8)
	box.add_child(r)
	r.add_child(Kit.icon("heart", 18, Kit.ROSE))
	r.add_child(Kit.bar(maxf(st.love, 0), 200, Kit.ROSE, 9))
	r.add_child(Kit.label("%d of 100. %s" % [int(st.love), stage(st.love)], 14, Kit.CREAM))
	var t := tastes(id)
	var good: Array = t.keys().filter(func(k): return t[k] >= 1)
	good.sort_custom(func(a, b): return t[a] > t[b])
	var bad: Array = t.keys().filter(func(k): return t[k] < 0)
	var text := "Likes %s, and poems about %s." % [World.list(good.slice(0, 3).map(func(k): return TONES[k])), ABOUT[poem_taste(id)]]
	if not bad.is_empty():
		text += " Doesn't like %s." % World.list(bad.map(func(k): return TONES[k]))
	c._note(box, text, Kit.CREAM)
	var next := next_step(w, id)
	if next != "":
		c._note(box, "Next: " + fill(w, id, next), Kit.GOLD)


## Meet, give, recite, stay the night. The same buttons for everybody, wherever you find them.
static func buttons(c: Campaign, box: Control, id: String, back: Callable) -> void:
	var w := c.w
	var st := state(w, id)
	var f := c._flow(box)
	var n := first(w, id)
	var wait := ceili(MEET_EVERY - (w.s.day - st.get("meet", -99.0)))
	c._act(f, "Ask %s to meet you alone" % fill(w, id, "{them}"), pick_place.bind(c, id, back), "%s'll see you again in %d day%s" % [fill(w, id, "{She}"), wait, "" if wait == 1 else "s"] if wait > 0 else ("At %d. You're at %d. Talk first" % [MEET_AT, st.love] if st.love < MEET_AT else "A walk, a boat, a ride, a roof"), wait <= 0 and st.love >= MEET_AT)
	var left := ceili(GIFT_EVERY - (w.s.day - st.get("gift", -99.0)))
	c._act(f, "Give a present", gifts.bind(c, id, back), "Again in %d days, or it stops being a present" % left if left > 0 else "Two hearts on the one that'd please most", left <= 0)
	var fresh := known(w).filter(func(p): return not p in st.get("poems", []))
	c._act(f, "Recite a poem", recite.bind(c, id, back), "Singers in the sarais teach new ones" if fresh.is_empty() else "You know %d that %s hasn't heard" % [fresh.size(), n], not fresh.is_empty() and w.s.day - st.get("said_poem", -99.0) >= POEM_EVERY)
	if not c.app.janta:
		var bar := night_bar(w, id)
		c._act(f, "Spend the night", night.bind(c, id, back), bar if bar != "" else ("It could be found out, and the family would mind" if risky(w, id) else ""), bar == "")


static func pick_place(c: Campaign, id: String, back: Callable) -> void:
	var w := c.w
	var p := w.person(id)
	var box := c._page("Where?", c._face(p), fill(w, id, "{n} looks to see who's listening, and then says yes, before you've finished asking."))
	var city: bool = World.data.cities.has(w.s.at)
	for k in places:
		var d: Dictionary = places[k]
		if d.where == "both" or (d.where == "city") == city:
			mark(c, c._act(box, d.name, meet.bind(c, id, k, back)), 6.0 if p.likes in d.loves else 2.0)
	c._act(box, "Another day", back)


static func meet(c: Campaign, id: String, place: String, back: Callable) -> void:
	var w := c.w
	var d: Dictionary = places[place]
	var st := state(w, id)
	st.meet = w.s.day
	var pool: Array = beats.get(place, []).duplicate()
	var any: Array = beats.any.duplicate()
	pool.shuffle()
	any.shuffle()
	# Things that haven't happened to the two of you yet come first
	var had: Array = st.get_or_add("beats", [])
	any.sort_custom(func(a, b): return not hash(a.says) in had and hash(b.says) in had)
	pool.sort_custom(func(a, b): return not hash(a.says) in had and hash(b.says) in had)
	var turns: Array = pool.slice(0, 1) + any.slice(0, 1)
	for b in turns:
		had.append(hash(b.says))
	var got := warm(w, id, 3.0 if w.person(id).likes in d.loves else 1.0)
	c._tell(d.name, c._scene(d.pic, 300), fill(w, id, d.opens) + moved(w, id, got), _turn.bind(c, id, d, turns, 0, back))


static func _turn(c: Campaign, id: String, d: Dictionary, turns: Array, i: int, back: Callable) -> void:
	var w := c.w
	if i >= turns.size():
		_goodbye(c, id, d, back)
		return
	var b: Dictionary = turns[i]
	var box := c._page(d.name, c._face(w.person(id)), fill(w, id, b.says))
	var t := tastes(id)
	for k in b.picks:
		var v := worth(t.get(k.tone, 0))
		mark(c, c._act(box, fill(w, id, k.text), func():
			if k.tone == "coin":
				w.s.money = maxi(0, w.s.money - 6)
			var got := warm(w, id, v)
			c.app.sound("love" if v >= 2.5 else ("bad" if v < 0.0 else "good"))
			c._tell(d.name, c._face(w.person(id)), fill(w, id, k.good if v >= 1.0 else k.bad) + moved(w, id, got), _turn.bind(c, id, d, turns, i + 1, back))), v * 1.5 if v > 1.0 else v)


static func kiss_odds(w: World, id: String) -> int:
	return clampi(int(state(w, id).love * 1.6) + w.charm() * 2 - 5, 5, 97)


static func _goodbye(c: Campaign, id: String, d: Dictionary, back: Callable) -> void:
	var w := c.w
	var p := w.person(id)
	var box := c._page(d.name, c._scene(d.pic, 300), fill(w, id, "It's late. The lamps are going out, one after another, and neither of you has said anything about it."))
	c._act(box, fill(w, id, "Walk {them} home"), func():
		var got := warm(w, id, 1.0)
		c._tell(p.name, c._face(p), fill(w, id, "You go the long way. {n} knows that it's the long way.") + moved(w, id, got), back), "Always welcome")
	var odds := kiss_odds(w, id)
	c._act(box, fill(w, id, "Kiss {them}   (%d in 100)" % odds), func():
		var yes: bool = w.rng.randi() % 100 < odds
		var got := warm(w, id, 5.0 if yes else -4.0)
		c.app.sound("love" if yes else "bad")
		c._tell(p.name, c._face(p), fill(w, id, ["You'd meant to say something first. {n} hadn't.", "{n} tastes of pomegranate. Somewhere a dog's barking at nothing. Neither of you turns round.", "\"There,\" says {n}, rather out of breath. \"Now you can say goodnight.\" It takes several tries."][w.rng.randi() % 3] if yes else "{n} turns {her} head, and you get an ear. \"Not yet,\" {she} says. \"I'll tell you when.\"") + moved(w, id, got), back))
	if known(w).any(func(x): return not x in state(w, id).get("poems", [])):
		c._act(box, "Say a poem, very quietly", recite.bind(c, id, back))
	if not c.app.janta and night_bar(w, id) == "":
		c._act(box, "\"Don't go home\"", night.bind(c, id, back))


static func gifts(c: Campaign, id: String, back: Callable) -> void:
	var w := c.w
	var p := w.person(id)
	var box := c._page("A present for %s" % first(w, id), c._face(p), "")
	for g in GIFTS:
		var d: Array = GIFTS[g]
		var right: bool = p.likes == d[2]
		mark(c, c._act(box, "%s   (%d rupees)" % [fill(w, id, d[0]), d[1]], func():
			w.s.money -= d[1]
			state(w, id).gift = w.s.day
			var got := warm(w, id, 6.0 if right else 2.0)
			c.app.sound("love" if right else "good")
			c._tell(p.name, c._face(p), fill(w, id, d[3] if right else "\"That's kind of you,\" says {n}, and {she} means it. It goes on the shelf, with the other kind things.") + moved(w, id, got), back), "", w.s.money >= d[1]), 6.0 if right else 2.0)
	c._act(box, "Keep your money", back)


static func recite(c: Campaign, id: String, back: Callable) -> void:
	var w := c.w
	var p := w.person(id)
	var st := state(w, id)
	var box := c._page("A poem for %s" % first(w, id), c._face(p), "")
	c._note(box, fill(w, id, "Each one only works once on the same person."))
	for q in known(w):
		if q in st.get("poems", []):
			continue
		var d: Dictionary = poems[q]
		var right: bool = d.about == poem_taste(id)
		mark(c, c._act(box, "%s   (about %s)" % [d.title, ABOUT[d.about]], func():
			st.get_or_add("poems", []).append(q)
			st.said_poem = w.s.day
			var got := warm(w, id, 6.0 if right else (3.0 if d.about == "love" else 1.0))
			c.app.sound("love" if right else "good")
			c._tell(d.title, c._face(p), d.lines + "\n\n" + fill(w, id, ["{n} doesn't say a word. {She} asks you for it again, slowly, and this time you can see {them} learning it.", "{n} finishes the last line with you, one beat late, as if {she}'d always known it.", "\"Who else have you said that to?\" asks {n}. Nobody. {She} can tell."][w.rng.randi() % 3] if right else "\"It's very well made,\" says {n}. {She} liked your voice better than the poem.") + moved(w, id, got), back)), 6.0 if right else 2.0)
	c._act(box, "Think better of it", back)


# --- Nights ----------------------------------------------------------------------

static func risky(w: World, id: String) -> bool:
	return w.s.kin.has(id) and w.bond(id) in ["", "promised"] and not w.s.emperor


static func night(c: Campaign, id: String, back: Callable) -> void:
	var w := c.w
	var p := w.person(id)
	var t := w.camp_talk(id) if w.bond(id) != "" else {}
	var text := w.evening(id, back_in_camp(w, id))
	if risky(w, id):
		var house: String = World.data.kin[id].house
		if w.rng.randi() % 100 < maxi(8, 32 - w.best("scout") * 3):
			w.like_lord(house, -18)
			text += "\n\nYou're seen going over the wall. By noon %s has been told, by four people." % World.data.lords[house].name
			w.tell("%s knows where you spent the night." % World.cap(World.data.lords[house].name))
		else:
			text += "\n\nYou're over the wall before the first call to prayer, with one boot on. Nobody sees."
	c.app.sound("love")
	c._digest_quiet()
	c._tell(p.name, c._face(p), text + "\n\n" + "%s: love %d of 100." % [first(w, id), int(state(w, id).love)], c._converse.bind(id, t, back) if not t.is_empty() else back)


static func back_in_camp(w: World, id: String) -> bool:
	return w.s.at == "" or w.s.comps.has(id) and w.s.comps[id].state == "with" and not World.data.cities.has(w.s.at)


# --- Who's out there ---------------------------------------------------------------

## Everybody you might win: where they are, how it stands, what to do next.
static func page(c: Campaign, back: Callable, only := "") -> void:
	var w := c.w
	var all := hopes(w)
	if only != "":
		all = all.filter(func(id): return near(w, id))
	var box := c._page("Affairs of the heart" if only == "" else "Who's here in %s?" % World.data.cities[only].name, null, "" if not all.is_empty() else "Nobody that you could court, just now.", 1040.0)
	var v := c._scroll(box, 470)
	if only == "":
		for id in w.spouses() + w.lovers():
			c._person_row(v, w.person(id), "%s, your %s. %s. Love %d" % [w.person(id).name, c._tie(id), World.cap(where(w, id)), int(w.heart(id))], (c._my_companion if w.s.comps.has(id) else c._my_love).bind(id))
	var met := all.filter(func(id): return state(w, id).get("met", false) or state(w, id).love > 0)
	met.sort_custom(func(a, b): return w.heart(a) > w.heart(b))
	for id in met + all.filter(func(x): return not x in met).slice(0, 12 if only == "" else 99):
		var p := w.person(id)
		var here := near(w, id)
		var r := Kit.row(12)
		v.add_child(r)
		r.add_child(c._face(p, 62))
		var t := Kit.col(2)
		r.add_child(t)
		t.add_child(Kit.label("%s, %d, %s" % [p.name, int(p.age), where(w, id)], 16, Kit.CREAM, Kit.semi))
		t.add_child(Kit.label(("%d of 100. %s. " % [int(w.heart(id)), stage(w.heart(id))] if id in met else "You haven't met. ") + (fill(w, id, next_step(w, id)) if id in met else p.text), 13, Kit.DIM, null, true))
		var go: Callable = c._my_companion.bind(id) if w.s.comps.has(id) and w.s.comps[id].state == "with" else (c.companion.bind(id, w.s.at) if w.s.comps.has(id) else c.kin.bind(id, page.bind(c, back, only)))
		var b := c._act(r, "Go and see %s" % fill(w, id, "{them}"), go, "" if here else World.cap(where(w, id)), here)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if only == "":
		c._act(box, "Your house", House.page.bind(c, page.bind(c, back)), "Where they stay when they don't ride with you")
	c._act(box, "Back", back)


## A singer teaches the poem that belongs to the town.
static func lesson(w: World, city: String) -> String:
	var i: int = World.data.cities.keys().find(city)
	for k in poems.size():
		var id: String = poems.keys()[(i + k * 4) % poems.size()]
		if not id in known(w):
			return id
	return ""


static func learn(c: Campaign, city: String, back: Callable) -> void:
	var w := c.w
	var id := lesson(w, city)
	w.s.money -= 20
	w.s.learnt = int(w.s.day)
	known(w).append(id)
	c.app.sound("good")
	c._tell(poems[id].title, c._scene("mushaira", 260), "The singer makes you say it back until you've got the breathing right.\n\n%s\n\nIt's about %s." % [poems[id].lines, ABOUT[poems[id].about]], back)


static func may_learn(w: World, city: String) -> bool:
	return w.s.money >= 20 and int(w.s.get("learnt", -99)) != int(w.s.day) and lesson(w, city) != ""
