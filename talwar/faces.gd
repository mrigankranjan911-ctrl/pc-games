class_name Faces
## Makes the people who have a painting look like their painting. The table is data/faces.txt.

static var all := {}


static func table() -> Dictionary:
	if all.is_empty():
		for l in FileAccess.get_file_as_string("res://data/faces.txt").split("\n", false):
			if l[0] in ["#", "@"]:
				continue
			var p := l.strip_edges().split("|")
			var shape := {}
			for s in p[11].split(",", false):
				var q := s.split(" ")
				shape[q[0]] = float(q[1])
			var hat := p[7].split(":")
			all[p[0]] = {tone = int(p[1]), hair = int(p[2]), eye = int(p[3]), beard = int(p[4]), locks = int(p[5]), body = p[6], hat = "" if hat[0] == "-" else hat[0], hat_dye = hat[1] if hat.size() > 1 else "", dye = p[8], dye2 = p[9], mark = Array(p[10].split(",", false)), shape = shape}
	return all


static func has(pic: String) -> bool:
	return table().has(pic)


## The face alone, as numbers, as if they'd sculpted it themselves.
static func own(pic: String, sex: String) -> Dictionary:
	var f: Dictionary = table()[pic]
	var r := RandomNumberGenerator.new()
	r.seed = hash(pic)
	# the table says what stands out in the painting; the rest differs a little by chance
	var shape := {}
	for g in Own.SHAPES:
		for s in g[1]:
			shape[s[0]] = snappedf(clampf(r.randfn() * 0.24, -0.6, 0.6), 0.05)
	shape.merge({north = 0.0, east = 0.0, south = 0.0, age = 0.0}, true)
	shape.merge(f.shape, true)
	var o := {sex = sex, tone = f.tone, hair = f.hair, eye = f.eye, beard = f.beard if sex == "m" else 0, locks = f.locks, mark = f.mark.duplicate(), shape = shape}
	if f.tone <= 1 and f.shape.get("north", 0.0) >= 0.7 or f.tone <= 1 and f.shape.get("east", 0.0) >= 0.9:
		o.skin = Color(.61, .415, .325) if f.tone == 0 else Color(.56, .365, .265)      # paler than the sliders go
	elif f.tone < 4:
		o.tone += 2 if sex == "m" and f.tone in [1, 2] else 1      # the paintings are lit by lamps
	return o


## The whole person in their own clothes. worn: what they fight in, if that's what's wanted.
static func look(pic: String, sex: String, worn := {}) -> Dictionary:
	var f: Dictionary = table()[pic]
	var l := {body = sex + "_" + f.body, hat = f.hat, hat_dye = f.hat_dye, dye = f.dye, dye2 = f.dye2, print = 0.0, head = "f1" if sex == "f" else "m1"}
	if not worn.is_empty():
		var at_war: bool = str(worn.get("hat", "")) in ["helmet", "turbanhelm", "coif", "plumed", "morion", "padcap"]
		for k in worn:
			if k not in ["head", "beard", "own"] and not (k in ["hat", "hat_dye"] and not at_war):
				l[k] = worn[k]
		if at_war:
			l.hat_dye = worn.get("hat_dye", "")
	l.own = own(pic, sex)
	return l
