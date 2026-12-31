class_name Gear
## Every weapon, shield, coat, hat and horse: what it does, what it costs and how it looks.

## hurt: left, right, overhead, thrust. reach: grip to tip. slow: 1 = a talwar. through: share of armour it ignores.
const WEAPONS := {
	stick = {name = "Lathi", model = "spear", hurt = [15, 15, 19, 12], reach = 0.95, slow = 1.0, through = 0.35, price = 4, blunt = true, text = "A bamboo stick. Every village has forty."},
	talwar = {name = "Talwar", model = "talwar", hurt = [27, 27, 33, 25], reach = 0.87, slow = 1.0, through = 0.0, price = 60, text = "The curved sabre of Hindustan. Good at everything."},
	shamshir = {name = "Shamshir", model = "shamshir", hurt = [32, 32, 32, 14], reach = 0.93, slow = 0.95, through = 0.0, price = 260, text = "Persian steel, curved like a new moon. It cuts beautifully and stabs badly."},
	khanda = {name = "Khanda", model = "khanda", hurt = [29, 29, 38, 30], reach = 0.94, slow = 1.10, through = 0.12, price = 190, text = "The straight, heavy Rajput sword. It asks more of your arm, and more of his."},
	damascus = {name = "Wootz talwar", model = "talwar", hurt = [35, 35, 41, 31], reach = 0.89, slow = 0.94, through = 0.08, price = 900, text = "Watered steel from the Deccan. There's a verse on the blade, and it's about you."},
	axe = {name = "Tabar", model = "axe", hurt = [33, 33, 42, 12], reach = 0.70, slow = 1.14, through = 0.22, price = 80, breaks = 2.6, text = "A saddle axe. Shields don't like it."},
	mace = {name = "Gurz", model = "mace", hurt = [25, 25, 33, 12], reach = 0.68, slow = 1.06, through = 0.72, price = 110, blunt = true, breaks = 1.4, text = "An iron flower on a stick. Mail doesn't help much."},
	spear = {name = "Neza", model = "spear", hurt = [13, 13, 24, 34], reach = 1.36, slow = 1.08, through = 0.15, price = 35, text = "Long, cheap and patient. Thrust with it, on foot or from the saddle."},
	bow = {name = "Bow", model = "bow", hurt = [30, 30, 30, 30], reach = 0.6, slow = 1.0, through = 0.10, price = 90, bow = true, arrows = 24, text = "A horn bow. Hold to draw, let go to loose."},
	turkbow = {name = "Turki bow", model = "bow", hurt = [40, 40, 40, 40], reach = 0.6, slow = 0.85, through = 0.18, price = 420, bow = true, arrows = 30, text = "Horn, sinew and two years of somebody's life. It'll go through a door."},
}
const SHIELDS := {
	small = {name = "Buckler", model = "small", hp = 70, arc = 1.0, price = 30, weight = 0.02, text = "A steel plate the size of a plate."},
	hide = {name = "Hide dhal", model = "hide", hp = 130, arc = 1.25, price = 55, weight = 0.03, text = "Buffalo hide and four brass bosses."},
	dyed = {name = "Lacquered dhal", model = "dyed", hp = 170, arc = 1.35, price = 140, weight = 0.05, text = "Large, light, and in your own colours."},
	steel = {name = "Steel dhal", model = "steel", hp = 270, arc = 1.25, price = 380, weight = 0.06, text = "Heavy. It'll outlive you, which isn't the idea."},
}
const COATS := {
	kurta = {name = "Kurta", m = "m_kurta", f = "f_jama", armour = 0.0, price = 3, weight = 0.0, text = "Cotton. It stops the sun."},
	jama = {name = "Jama", m = "m_jama", f = "f_jama", armour = 0.05, price = 25, weight = 0.0, text = "A good robe, tied at the side. People take you seriously in it."},
	padded = {name = "Quilted chilta", m = "m_padded", f = "f_jama", armour = 0.18, price = 90, weight = 0.03, text = "A coat with a mattress inside. Hot in May. Everything's hot in May."},
	mail = {name = "Mail zirah", m = "m_mail", f = "f_mail", armour = 0.34, price = 420, weight = 0.08, text = "Ten thousand rings, each one closed by hand."},
	plate = {name = "Char-aina", m = "m_plate", f = "f_mail", armour = 0.48, price = 1250, weight = 0.12, text = "Mail with four mirrors of steel strapped over it."},
}
const HATS := {
	none = {name = "Bare head", model = "", armour = 0.0, price = 0, text = "Nothing. People will ask if you're unwell."},
	plain = {name = "Turban", model = "plain", armour = 0.12, price = 6, text = "Nine yards of cotton. It has turned a blade before."},
	cap = {name = "Cap", model = "cap", armour = 0.03, price = 5, text = "Embroidered."},
	mughal = {name = "Court turban", model = "mughal", armour = 0.14, price = 60, text = "With a jewel in front, so they know whom to bow to."},
	rajput = {name = "Rajput safa", model = "rajput", armour = 0.16, price = 30, text = "The bigger the turban, the older the grudge."},
	afghan = {name = "Lungi and kulah", model = "afghan", armour = 0.15, price = 25, text = "Wound round a cap, with a tail down the back."},
	deccan = {name = "Deccani pagri", model = "deccan", armour = 0.14, price = 25, text = "Tilted. It's supposed to be."},
	veil = {name = "Dupatta", model = "veil", armour = 0.02, price = 12, text = "Thin cotton with a gold edge."},
	hat = {name = "Firangi hat", model = "hat", armour = 0.08, price = 40, text = "Wide felt, one feather, no shade for the neck."},
	helmet = {name = "Khud", model = "helmet", armour = 0.46, price = 340, text = "A steel helmet with a mail curtain."},
}
const HORSES := {
	tattu = {name = "Tattu pony", hp = 90, top = 7.0, turn = 1.0, price = 70, colour = "8a6a48", text = "Small, sturdy and full of opinions."},
	marwari = {name = "Marwari", hp = 130, top = 9.2, turn = 1.12, price = 420, colour = "5a3a26", text = "Ears that curl in to touch each other. Won't leave a wounded rider."},
	turki = {name = "Turki", hp = 160, top = 8.8, turn = 0.95, price = 650, colour = "3a2a20", text = "Came over the Khyber with a caravan, and hasn't forgiven it."},
	arabi = {name = "Arab", hp = 135, top = 10.4, turn = 1.08, price = 1600, colour = "b8b0a4", text = "Off the boat at Surat. It cost more than the boatman's house."},
}
const TABLES := {weapon = WEAPONS, side = WEAPONS, shield = SHIELDS, coat = COATS, hat = HATS, horse = HORSES}
const SLOTS := [["weapon", "Weapon"], ["side", "Second weapon"], ["shield", "Shield"], ["coat", "Coat"], ["hat", "Headgear"], ["horse", "Horse"]]

const HAT_OF := {turk = "mughal", afghan = "afghan", rajput = "rajput", hindustani = "plain", deccani = "deccan", southern = "plain", eastern = "cap", forest = "plain", firangi = "hat"}
const FACES_OF := {turk = ["m3", "m9", "m11", "m8"], afghan = ["m3", "m11", "m9", "m2"], rajput = ["m1", "m2", "m10", "m11", "m8"], hindustani = ["m1", "m7", "m8", "m2", "m10", "m12"], deccani = ["m7", "m5", "m10", "m2", "m12"], southern = ["m7", "m12", "m10", "m5"], eastern = ["m8", "m7", "m9", "m12"], forest = ["m7", "m12", "m5"], firangi = ["m6"]}


static func find(slot: String, id: String) -> Dictionary:
	return TABLES[slot].get(id, {})


## What a soldier of this people and rank carries. roll: 0 to 1, so the same man always gets the same things.
static func outfit(culture: String, tier: int, roll: float) -> Dictionary:
	var n := int(roll * 97.0)
	var o := {weapon = "talwar", side = "", shield = "", coat = ["kurta", "jama", "padded", "mail"][tier], hat = HAT_OF.get(culture, "plain"), horse = "", head = FACES_OF[culture][n % FACES_OF[culture].size()]}
	if n % 7 == 3 and culture != "firangi":
		o.head = "m4"
	match tier:
		0: o.weapon = ["stick", "spear", "talwar", "axe"][n % 4]
		1:
			o.weapon = ["spear", "talwar", "talwar", "axe"][n % 4]
			o.shield = "hide" if n % 3 else ""
		2:
			o.weapon = "talwar" if n % 4 else "mace"
			o.shield = "hide" if n % 2 else "dyed"
		3:
			o.weapon = ["talwar", "mace", "khanda"][n % 3]
			o.shield = "steel" if n % 2 else "dyed"
			o.hat = "helmet" if n % 3 else o.hat
			if n % 4 == 0:
				o.coat = "plate"
	match culture:
		"turk":      # riders and horse archers
			if tier >= 1 and n % 5 < 3: o.horse = ["", "tattu", "turki", "turki"][tier]
			if tier >= 1 and n % 5 < 2: o.merge({side = o.weapon, weapon = "turkbow" if tier > 1 else "bow"}, true)
			if tier == 3: o.weapon = "shamshir" if not find("weapon", o.weapon).has("bow") else o.weapon
		"afghan":
			if tier >= 2 and n % 5 < 3: o.horse = ["", "", "tattu", "turki"][tier]
			if tier == 1 and n % 3 == 0: o.merge({side = "talwar", weapon = "bow"}, true)
		"rajput":
			if tier >= 2 and n % 2: o.horse = "marwari"
			if tier >= 2: o.weapon = "khanda" if n % 3 else ("spear" if o.horse != "" else "talwar")
		"forest":
			o.coat = ["kurta", "kurta", "jama", "padded"][tier]
			o.hat = "plain" if n % 2 else "none"
			o.weapon = "axe" if n % 3 == 0 else o.weapon
			if n % 2: o.merge({side = "axe", weapon = "bow"}, true)
		"deccani":
			o.shield = "small" if n % 3 == 0 and tier else o.shield
			if tier >= 2 and n % 5 < 2: o.horse = "tattu"
		"southern":
			o.weapon = "spear" if n % 2 else "khanda"
			if tier < 2 and n % 4 == 0: o.merge({side = "stick", weapon = "bow"}, true)
		"eastern":
			o.weapon = "spear" if n % 3 else "talwar"
			if n % 4 == 1: o.merge({side = "talwar", weapon = "bow"}, true)
		"hindustani":
			if tier in [1, 2] and n % 4 == 1: o.merge({side = "talwar", weapon = "bow"}, true)
			if tier == 3 and n % 2: o.horse = "tattu"
		"firangi":
			o.shield = "" if n % 2 else "small"
			o.weapon = "khanda" if tier > 1 else "talwar"
	if find("weapon", o.weapon).has("bow"):
		o.shield = ""
	return o


## The colours and models for the picture. dye2 is the side's colour.
static func look_of(o: Dictionary, sex: String, dye2: String, roll: float) -> Dictionary:
	var coat: Dictionary = COATS[o.get("coat", "jama")]
	var fancy: bool = o.get("coat", "") in ["jama", "plate"]
	return {own = o.get("own", {}), body = coat[sex], head = o.get("head", "f1" if sex == "f" else "m1"), hat = HATS[o.get("hat", "plain")].model, dye = o.get("dye", People.CLOTH[int(roll * 997.0) % People.CLOTH.size()]), dye2 = dye2, print = (0.9 if fancy or o.has("dye") else 0.0)}
