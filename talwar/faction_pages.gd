class_name FactionPages
extends RefCounted
## One page for a court: who stands with whom, what they'll ask for, and what the king will say.


static func court(c: Campaign, r: String, back: Callable) -> void:
	var w := c.w
	var me := court.bind(c, r, back)
	var mine := r == "mine"
	var box := c._page("Your lords" if mine else "The lords of %s" % w.realm_name(r), null, "", 1060.0)
	c._note(box, "Once a month the loudest faction asks for what it wants. Refused twice while they're angry, they leave, sometimes with a city's keys.%s" % (" They'll come to you next %s." if mine else " This court sits next %s.") % Factions.month_word(w, r))
	var v := c._scroll(box, 430)
	var bar := "" if mine else Factions.bar(w, r)
	for k in Factions.KINDS:
		var men := Factions.members(w, r, k)
		if men.is_empty(): continue
		_row(c, v, r, k, men, bar, me)
	if Factions.lords(w, r).is_empty():
		c._note(v, "There's nobody left at this court but the king and his cook.")
	elif bar != "":
		c._note(box, "You can't speak here today: %s." % (bar.left(1).to_lower() + bar.substr(1) if not bar.begins_with("20") else bar), Kit.ROSE)
	c._act(box, "Back", back)


static func _row(c: Campaign, v: Control, r: String, k: String, men: Array, bar: String, me: Callable) -> void:
	var w := c.w
	var d := Factions.demand(w, r, k)
	var n := Factions.mood(w, r, k)
	var row := Kit.row(12)
	v.add_child(row)
	var face := c._face(World.data.lords[men[0]], 84)
	face.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(face)
	var t := Kit.col(2)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(t)
	t.add_child(Kit.label(Factions.KINDS[k].name + ("" if k == "loyal" else ", led by %s" % w.lord_name(men[0])), 17, Kit.GOLD, Kit.semi))
	var push: float = Factions.court(w, r).push.get(k, 0.0)
	var line := "%d in 100 of the court, and %s." % [roundi(Factions.share(w, r, k) * 100.0), Factions.word(n)]
	if not d.is_empty():
		line += " They want %s.%s%s" % [d.text.left(1).to_lower() + d.text.substr(1), "" if r == "mine" else " He'd say yes %d times in 100." % Factions.odds(w, r, k, d), "" if push == 0.0 else (" You've spoken for them." if push > 0.0 else " You've spoken against them.")]
	t.add_child(Kit.label(line, 14, Kit.ROSE if n < 38.0 else Kit.CREAM, null, true))
	var f := Factions.facts(w, r)
	for id in men.slice(0, 2):
		t.add_child(Kit.label("%s: %s" % [w.lord_name(id), Factions.why(w, id, f)[1]], 13, Kit.DIM, null, true))
	if k == "loyal" or d.is_empty(): return
	if r == "mine": return
	var b := c._flow(t)
	c._act(b, "Speak for them", func():
		Factions.speak(w, r, k, 1)
		c.say("You've spoken for them. They'll remember it, and so will the others.")
		me.call(), bar if bar != "" else "About %d better for them. They'll like you, and their rivals won't" % roundi(Factions.voice(w, r)), bar == "")
	c._act(b, "Speak against them", func():
		Factions.speak(w, r, k, -1)
		c.say("You've spoken against them. The room went quiet, and then it didn't.")
		me.call(), bar if bar != "" else "About %d worse for them. They'll be angry with him, and with you" % roundi(Factions.voice(w, r)), bar == "")


const ASK := {
	war = "\"Our swords are getting rusty and our sons are getting married,\" he says. \"Give us a war, and give us %s.\"",
	peace = "\"We've buried enough of them,\" he says. \"They've buried enough of ours. Talk to %s.\"",
	taxes = "He's brought a farmer with him, which isn't done. The farmer doesn't say anything. He turns out his pockets. \"Half's too much,\" says the lord.",
	gold = "\"Nobody's complaining,\" he says, and eight men behind him look as if they are. \"We only wondered when.\"",
	post = "\"If there's no money, there might be a title,\" he says. \"Something with a seal. And a clerk.\"",
}


## Your own lords have come to ask you for something.
static func demand(c: Campaign) -> void:
	var w := c.w
	var a: Dictionary = Factions.court(w, "mine").get("asked", {}) if w.s.own != "" else {}
	if a.is_empty():
		c.close()
		return
	Factions.court(w, "mine").asked = {}
	var men := Factions.members(w, "mine", a.k)
	if men.is_empty():
		c.close()
		return
	var lead: Dictionary = World.data.lords[men[0]]
	var t: String = ASK[a.what]
	if "%s" in t: t = t % w.realm_name(a.who)
	var box := c._page("%s, before your throne" % Factions.KINDS[a.k].name, c._face(lead), "%s has come, with %s behind him.\n\n%s" % [lead.name, "nobody" if men.size() == 1 else ("one other" if men.size() == 2 else "%d others" % (men.size() - 1)), t])
	c._note(box, "They're %d in 100 of your lords' swords, and they're %s." % [roundi(Factions.share(w, "mine", a.k) * 100.0), Factions.word(Factions.mood(w, "mine", a.k))], Kit.CREAM)
	var cost: int = Factions.gift(w) if a.what == "gold" else 0
	var d := {what = a.what, who = a.who, text = a.text}
	c._act(box, {war = "You'll have your war", peace = "I'll make peace", taxes = "A third, then, like everybody else", gold = "Pay them: %d rupees" % cost, post = "Find him a seal and a clerk"}[a.what], func():
		Factions.answer(w, "mine", a.k, d, true)
		c._digest_quiet()
		c._tell(Factions.KINDS[a.k].name, c._face(lead), {war = "They cheer. Somebody at the back has already started to sing. You can see the peace party counting its sons.", peace = "Nobody cheers. One of them sits down on the step and puts his hands over his face, and nobody tells him to get up.",
			taxes = "The farmer puts his pockets back in. He bows to the lord, and then, after thinking about it, to you.", gold = "They count it in the corridor. They'd like you to hear them counting it.", post = "He's Superintendent of the Royal Boats by lunch. You've no boats. He's delighted."}[a.what], c.close),
		{war = "Your other lords may not thank you", peace = "It holds for 120 days", taxes = "You lose two fifths of the extra money, and people notice", gold = "", post = "It costs nothing but a little of your standing"}[a.what], w.s.money >= cost)
	c._act(box, "No", func():
		Factions.answer(w, "mine", a.k, d, false)
		c._digest_quiet()
		c._tell(Factions.KINDS[a.k].name, c._face(lead), "He bows exactly as low as he has to. The others bow exactly as low as he does.", c.close), "They'll be angrier. If they're angry enough and it happens twice, they'll go")
