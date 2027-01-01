class_name PursePages
extends RefCounted
## A king's money on one page: what comes in, what goes out, what that means, and what you could do about it.


static func king(c: Campaign, r: String, back: Callable) -> void:
	var w := c.w
	var st: Dictionary = w.s.realms[r]
	var who: String = w.ruler_of(r)
	var me := king.bind(c, r, back)
	var box := c._page("The purse of %s" % w.realm_name(r), c._face(World.data.lords[who]) if who != "" else null, "Clerks talk. Bankers talk more. This is what they say comes in and goes out every week.", 940.0)
	var sum := 0.0
	for l in Purse.lines(w, r):
		EstatePages._line(box, l[0], roundi(l[1]))
		sum += l[1]
	EstatePages._line(box, "Left over", roundi(sum), true)
	var n := Purse.weeks(w, r)
	c._note(box, "In the treasury: about %d rupees. %s %s." % [int(st.gold / 50.0) * 50, World.cap(w.realm_name(r)), Purse.word(w, r)], Kit.ROSE if st.owed > 0 or n < 4.0 else (Kit.GOLD if n < 12.0 else Kit.GREEN))
	c._note(box, _means(w, r, n))
	var here: bool = w.s.at != "" and w.s.cities.has(w.s.at) and w.s.cities[w.s.at].realm == r
	var debt := Purse.owes(w, r)
	if r == w.my_realm() or w.hostile(r):
		pass
	elif debt.is_empty():
		var much := Purse.loan_size(w, r)
		var bar := ""
		if not here: bar = "You'd have to be in one of his cities"
		elif n > 9.0: bar = "He doesn't need it"
		elif w.s.money < much: bar = "You haven't got that much"
		c._act(box, "Lend him %d rupees" % much, func():
			Purse.lend(w, r)
			c._tell("A loan to a king", c._scene("darbar"), "It's counted out on a carpet, twice. He thanks you with a great deal of charm. Kings always have charm when they borrow. He'll owe you %d rupees in four months." % int(much * 1.25), me), bar if bar != "" else "He pays his men, and owes you a quarter more in 120 days. If he can't pay by then, you'll have a choice", bar == "")
	elif not debt.get("late", false):
		c._note(box, "He owes you %d rupees, due in %d days." % [debt.sum, maxi(0, ceili(debt.due - w.s.day))], Kit.GOLD)
	else:
		c._note(box, "He owes you %d rupees, and he can't pay." % debt.sum, Kit.ROSE)
		var far := "" if here else "You'd have to be in one of his cities"
		c._act(box, "Forgive it, in front of everybody", func():
			Purse.forgive(w, debt)
			c._tell("Forgiven", c._scene("darbar"), "Nobody breathes. Then he comes down the steps, which he doesn't do for anybody, and takes both your hands.", me), far if far != "" else "He won't forget it, and neither will his court", here)
		c._act(box, "Give him three more months, at a price", func():
			Purse.wait(w, debt)
			me.call(), "He'll owe you %d" % int(debt.sum * 1.25))
		c._act(box, "Tell the bankers that he can't pay", func():
			Purse.shame(w, debt)
			c._tell("By evening", c._scene("darbar"), "You say it in the bazaar, quietly, to one man. By noon there's a queue outside the treasury. His captains are in it.", me), "You lose the money. He loses his treasury, three months of credit, and perhaps his lords. He'll hate you for it")
	c._act(box, "Back", back)


static func _means(w: World, r: String, n: float) -> String:
	var owed: int = w.s.realms[r].owed
	if owed >= 4: return "His lords are reading other kings' letters. The hungry ones will go first."
	if owed >= 2: return "His men are going home, a few every night. If it lasts a month, his lords will start to follow."
	if n < 4.0: return "He can't hire, he's squeezing his villages, and he'd listen to talk of peace."
	if n > 20.0: return "He can afford a war, and somebody at his court will have pointed that out."
	return "War would empty it. So would losing his best city, a failed monsoon, or a closed road."
