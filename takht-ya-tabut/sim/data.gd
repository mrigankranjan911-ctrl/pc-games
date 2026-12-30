class_name Data
extends RefCounted
## Reads the plain-text tables in data/.

static var provinces := {}
static var realms := {}
static var people := {}
static var laws := {}      # category -> {option id -> law}
static var law_order := []
static var techs := {}
static var buildings := {}
static var names := {}
static var geo := {}
static var order := []
static var map_size := Vector2.ZERO
static var events := {}
static var paths := {}
static var samaj := {}
static var customs := {}
static var edicts := {}
static var wonders := {}

const NOBLES := ["turani", "irani", "afghan", "rajput", "hindustani"]
const ESTATES := ["ulama", "pandits", "merchants", "peasants"]
const GROUPS := ["turani", "irani", "afghan", "rajput", "hindustani", "ulama", "pandits", "merchants", "peasants"]
const GROUP_NAME := {"turani": "Turanis", "irani": "Iranis", "afghan": "Afghans", "rajput": "Rajputs", "hindustani": "Hindustanis",
	"ulama": "Ulama", "pandits": "Pandits", "merchants": "Merchants", "peasants": "Peasants"}
const LAW_NAME := {"land": "Land revenue", "grant": "Land grants", "faith": "Faith", "army": "The army", "justice": "Justice",
	"trade": "Trade", "women": "Women of the house", "heir": "Succession", "spies": "Spies"}


static func rows(file: String) -> Array:
	var out := []
	for l in FileAccess.get_file_as_string("res://data/%s.txt" % file).split("\n"):
		if l.strip_edges() != "" and not l.begins_with("#"):
			out.append(l.split("|"))
	return out


static func fx(s: String) -> Dictionary:
	var d := {}
	for t in s.split(" ", false):
		var kv: PackedStringArray = t.split("=")
		d[kv[0]] = float(kv[1])
	return d


## The nearest noble faction for a culture that has none of its own at court.
static func group_of(culture: String) -> String:
	return culture if culture in NOBLES else ("irani" if culture == "firangi" else "hindustani")


static func load_all() -> void:
	if provinces.size():
		return
	for r in rows("provinces"):
		provinces[r[0]] = {"id": r[0], "name": r[1], "realm": r[4], "terrain": r[5], "farm": float(r[6]), "trade": float(r[7]), "fort": int(r[8]), "faith": r[9], "culture": r[10]}
	for r in rows("realms"):
		realms[r[0]] = {"id": r[0], "name": r[1], "col": r[2], "ruler": r[3], "age": int(r[4]), "faith": r[5], "group": r[6], "pic": r[7],
			"mar": int(r[8]), "dip": int(r[9]), "ste": int(r[10]), "int": int(r[11]), "lrn": int(r[12]), "q": float(r[13]), "aggr": float(r[14])}
	for r in rows("people"):
		var sk: PackedStringArray = r[8].split(" ")
		people[r[0]] = {"id": r[0], "name": r[1], "sex": r[2], "age": int(r[3]), "group": Data.group_of(r[4]), "from": {"firangi": "From abroad", "assamese": "Assamese", "deccani": "Deccani", "gond": "Gond"}.get(r[4], ""), "faith": r[5], "start": r[6], "role": r[7],
			"mar": int(sk[0]), "dip": int(sk[1]), "ste": int(sk[2]), "int": int(sk[3]), "lrn": int(sk[4]),
			"traits": Array(r[9].split(",")), "want": r[10], "fear": r[11], "secret": r[12], "pic": r[13], "bio": r[14]}
	for r in rows("laws"):
		if not laws.has(r[0]):
			laws[r[0]] = {}
			law_order.append(r[0])
		laws[r[0]][r[1]] = {"id": r[1], "name": r[2], "cost": int(r[3]), "fx": fx(r[4]), "text": r[5]}
	for r in rows("techs"):
		techs[r[0]] = {"id": r[0], "road": r[1], "name": r[2], "needs": "" if r[3] == "-" else r[3], "cost": float(r[4]), "fx": fx(r[5]), "gift": r[6], "price": r[7]}
	for r in rows("buildings"):
		buildings[r[0]] = {"id": r[0], "name": r[1], "cost": float(r[2]), "months": int(r[3]), "fx": fx(r[4]), "text": r[5]}
	for r in rows("names"):
		names[r[0]] = {"m": r[1].split(","), "f": r[2].split(",")}
	for r in rows("paths"):
		paths[r[0]] = {"id": r[0], "name": r[1], "faith": r[2], "provinces": Array(r[3].split(",")), "honour": fx(r[4]), "press": fx(r[5]), "who": r[6], "how": r[7]}
	for r in rows("samaj"):
		samaj[r[0]] = {"id": r[0], "name": r[1], "start": int(r[2]), "good": fx(r[3]), "bad": fx(r[4]), "charter": r[5], "gold": int(r[6].get_slice(",", 0)), "iqbal": int(r[6].get_slice(",", 1)), "charter_fx": fx(r[7]), "rival": r[8], "who": r[9], "says": r[10]}
	for r in rows("customs"):
		customs[r[0]] = {"id": r[0], "name": r[1], "cultures": Array(r[2].split(",")), "fx": fx(r[3]), "text": r[4]}
	for r in rows("edicts"):
		edicts[r[0]] = {"id": r[0], "name": r[1], "gold": int(r[2]), "iqbal": int(r[3]), "months": int(r[4]), "again": int(r[5]), "fx": fx(r[6]), "now": r[7], "img": r[8], "text": r[9]}
	for r in rows("wonders"):
		wonders[r[0]] = {"id": r[0], "name": r[1], "where": Array(r[2].split(",")), "cost": int(r[3]), "months": int(r[4]), "fx": fx(r[5]), "img": r[6], "text": r[7]}
	var m: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/map.json"))
	geo = m.geo
	order = m.order
	map_size = Vector2(m.w, m.h)
	for f in ["events_court", "events_realm", "events_life", "events_story", "events_rise", "events_samaj", "events_throne", "events_love"]:
		Events.parse(FileAccess.get_file_as_string("res://data/%s.txt" % f), f, events)
