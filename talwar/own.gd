class_name Own
## The face you sculpt yourself. It's kept as plain numbers: {sex, tone, hair, eye, beard, mark, shape = {name: -1 to 1}}.

const TONES := [Color(.66, .41, .30), Color(.58, .35, .225), Color(.50, .285, .175), Color(.42, .225, .13), Color(.34, .172, .098), Color(.27, .13, .072), Color(.19, .092, .054), Color(.115, .06, .038)]
const TONE_NAMES := ["Fair", "Wheat", "Honey", "Brown", "Tan", "Deep", "Dark", "Ebony"]
const HAIRS := [Color(.012, .010, .009), Color(.035, .018, .010), Color(.085, .036, .016), Color(.20, .055, .018), Color(.26, .25, .235), Color(.40, .245, .095), Color(.235, .078, .026), Color(.56, .54, .50)]
const HAIR_NAMES := ["Black", "Dark brown", "Brown", "Henna", "Grey", "Blond", "Auburn", "White"]
const EYES := [Color(.030, .014, .007), Color(.075, .034, .013), Color(.12, .075, .030), Color(.075, .095, .050), Color(.10, .13, .15)]
const EYE_NAMES := ["Black", "Brown", "Hazel", "Green", "Grey"]
## moustache, turned-up ends, beard, chin beard, stubble, how far it hangs in metres
const BEARDS := [["Clean", 0, 0, 0, 0, 0, 0], ["Stubble", 0, 0, 0, 0, 1, 0], ["Moustache", 1, 0, 0, 0, .5, .01], ["Curled moustache", 1, 1, 0, 0, .3, .02], ["Chin beard", 1, 0, 0, 1, .4, .03], ["Short beard", 1, 0, 1, 0, .3, 0], ["Full beard", 1, 0, 1, 0, .3, .035], ["Long beard", 1, 1, 1, 0, .3, .085]]
## The pieces of strands that each beard is put together from
const PIECES := [[], [], ["BeardLip"], ["BeardLip", "BeardCurl"], ["BeardLip", "BeardChin"], ["BeardLip", "BeardShort"], ["BeardLip", "BeardFull"], ["BeardLip", "BeardCurl", "BeardLong"]]
## The pictures on the ready-made hair
const MANES := {
	f = {ManeKnot = "rehmanpolanski_hair_bun_brown", ManeBraid = "braid01", ManeTwin = "elvs_double_mh_braid", ManeFrench = "elvs_french_braid_variation", ManeCoil = "elvs_reverse_french_braid_bun", ManePony = "ponytail01", ManeLong = "long01", ManeSleek = "culturalibre_hair_01", ManeCurl = "toigo_curled_under_bob", ManeBlunt = "toigo_blunt_bob",
		ManeDrawn = "rehmanpolanski_hair_bun_brown", ManePlait = "braid01", ManePlaits = "elvs_double_mh_braid", ManeInvert = "toigo_inverted_bob", ManeFringe = "toigo_blunt_bob_with_bangs"},
	m = {ManeShort = "short01", ManeCrop = "short02", ManeSide = "short04", ManeSwept = "short03", ManeSlick = "culturalibre_hair_02", ManeTousled = "culturalibre_hair_05", ManeLong = "long01", ManeSleek = "culturalibre_hair_01", ManePony = "ponytail01", ManeTop = "rehmanpolanski_hair_bun_brown", ManeInvert = "toigo_inverted_bob", ManeFringe = "toigo_blunt_bob_with_bangs", ManeKnot = "rehmanpolanski_hair_bun_brown", ManeDrawn = "rehmanpolanski_hair_bun_brown", ManePlait = "braid01"}}
## How the hair's worn, and the pieces of it. A veil goes over a knot; a turban covers all but what hangs at the neck.
const LOCKS := {
	m = [["Combed back", ["ManeSlick"]], ["Cropped", ["ManeCrop"]], ["To the shoulders", ["ManeSleek"]], ["Topknot", ["ManeTop"]], ["Curls", ["HairCurl"]], ["Shaved, one lock", ["HairLock"]], ["Shaved", []], ["Tousled", ["ManeTousled"]], ["Side locks", ["ManeShort", "NapeZulf"]], ["Tied back", ["ManePony"]], ["Half tied up", ["ManeSleek", "HairBun"]], ["Down the back", ["ManeLong"]], ["Matted locks", ["HairMat"]], ["Short, parted", ["ManeShort"]], ["Brushed back", ["ManeSide"]], ["Swept aside", ["ManeSwept"]], ["To the jaw", ["ManeInvert"]], ["Straight fringe", ["ManeFringe"]], ["Brushed back, side locks", ["ManeSlick", "NapeZulf"]], ["Knot at the nape", ["ManeKnot"]], ["One plait", ["ManeDrawn", "ManePlait"]]],
	f = [["In a knot", ["ManeKnot"]], ["In a plait", ["ManeDrawn", "ManePlait"]], ["Loose", ["ManeLong"]], ["Knot and jasmine", ["ManeKnot", "Gajra"]], ["Two plaits", ["ManeDrawn", "ManePlaits"]], ["Cut to the jaw", ["ManeBlunt"]], ["Coiled plait", ["ManeCoil"]], ["Plaited from the crown", ["ManeFrench"]], ["High tail", ["ManePony"]], ["Long and thick", ["ManeSleek"]], ["Half tied up", ["ManeLong", "HairBun"]], ["Plait and jasmine", ["ManeDrawn", "ManePlait", "GajraLow"]], ["Turned under", ["ManeCurl"]], ["Tight curls", ["HairCurl"]], ["Plait and gold", ["ManeDrawn", "ManePlait", "GajraGold"]], ["Loose, with flowers", ["ManeLong", "GajraBand"]], ["Half tied, with flowers", ["ManeLong", "HairBun", "GajraBand"]], ["Plait and fringe", ["ManeBraid"]], ["Two plaits and fringe", ["ManeTwin"]], ["Short behind", ["ManeInvert"]], ["Straight fringe", ["ManeFringe"]], ["Parted waves, a knot", ["ManeKnot", "HairPart", "HairWisp"]], ["Parted waves, a plait", ["ManeDrawn", "ManePlait", "HairPart", "HairWisp"]], ["Loose curls by the face", ["ManeKnot", "HairWisp"]], ["Parted waves and jasmine", ["ManeKnot", "HairPart", "HairWisp", "Gajra"]], ["Loose waves", ["ManeLong"]], ["Parted waves, plait and gold", ["ManeDrawn", "ManePlait", "HairPart", "GajraGold"]]] }
const MARKS := [["scar", "Scar"], ["tilak", "Tilak"], ["bindi", "Bindi"], ["kajal", "Kajal"], ["mole", "Mole"], ["tikka", "Brow jewel"]]
const SHAPES := [
	["Face", [["long", "Round to long"], ["full", "Thin to full"], ["jaw", "Jaw"], ["bones", "Cheekbones"], ["hollow", "Hollow cheeks"], ["chin", "Chin"], ["chinlong", "Chin length"], ["ears", "Ears"]]],
	["Eyes", [["eyes", "Size"], ["slant", "Slant"], ["apart", "Set apart"], ["lids", "Heavy lids"], ["brow", "Brow"]]],
	["Nose and mouth", [["nosewide", "Nose width"], ["noselong", "Nose size"], ["hump", "Bridge"], ["tip", "Tip, up to down"], ["mouth", "Mouth width"], ["lips", "Lips"], ["smile", "Frown to smile"]]],
	["Where from", [["north", "Khyber"], ["east", "Himalaya"], ["south", "Deccan"], ["age", "Weather"]]],
]
## Where people mostly start: khyber, himalaya, deccan, lightest tone, darkest tone
const FROM := {turks = [.7, .3, 0, 0, 2], afghans = [.9, 0, 0, 0, 2], sayyids = [.6, 0, 0, 1, 3], firangis = [1, 0, 0, 0, 0], rajputs = [.4, 0, 0, 2, 4], jats = [.4, 0, .1, 2, 4], khatris = [.4, 0, 0, 1, 3], brahmins = [.3, 0, .1, 1, 5], marathas = [0, 0, .35, 3, 5], forest = [0, .2, .5, 4, 6], hills = [.1, .75, 0, 1, 4], nayaks = [0, 0, .7, 4, 6]}

const HELMETS := ["helmet", "padcap", "coif", "plumed"]

static var mats := {}
static var shaders := {}


## What makes somebody easy to know again: four features that stand out, and the rest close to everybody's.
static func features(sex: String, rng: RandomNumberGenerator) -> Dictionary:
	var shape := {}
	var names := []
	for g in SHAPES:
		for s in g[1]:
			shape[s[0]] = snappedf(clampf(rng.randfn() * 0.22, -0.5, 0.5), 0.05)
			if g[0] != "Where from":
				names.append(s[0])
	for i in 5:
		var k: String = names.pop_at(rng.randi() % names.size())
		var v := rng.randf_range(0.55, 1.0) * (1 if rng.randf() < 0.5 else -1)
		if sex == "f":
			v *= 0.75
		if sex == "f" and v > 0 and k in ["jaw", "brow", "chin", "hump", "noselong"] or k in ["ears", "eyes", "apart"] or k == "full" and v > 0:
			v *= 0.5
		shape[k] = snappedf(v, 0.05)
	return shape


static func roll(sex: String, samaj: String, rng: RandomNumberGenerator) -> Dictionary:
	var f: Array = FROM.get(samaj, [.1, .05, .2, 2, 5])
	var shape := features(sex, rng)
	shape.north = snappedf(clampf(f[0] + rng.randfn() * 0.12, 0, 1), 0.05)
	shape.east = snappedf(clampf(f[1] + rng.randfn() * 0.08, 0, 1), 0.05)
	shape.south = snappedf(clampf(f[2] + rng.randfn() * 0.12, 0, 1), 0.05)
	shape.age = snappedf(pow(rng.randf(), 3.0) * 0.5, 0.05)
	return {sex = sex, tone = rng.randi_range(f[3], f[4]), hair = 0 if samaj != "firangis" else rng.randi_range(1, 3), eye = rng.randi_range(0, 1) if rng.randf() < 0.85 else 2, beard = 0 if sex == "f" else rng.randi_range(1, 7), locks = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12][rng.randi() % 13] if sex == "f" and rng.randf() < 0.6 else rng.randi_range(13, 26) if sex == "f" else [0, 1, 2, 3, 4, 7, 8, 9, 10, 11, 13, 14, 16, 17, 18, 19, 20][rng.randi() % 17], mark = ["kajal"] if sex == "f" else [], shape = shape}


static func hands(own: Dictionary) -> Color:
	return own.skin if own.has("skin") else TONES[int(own.tone)]


## Makes the parts of a face match the numbers. The parts are the meshes People.make hung on the skeleton.
static func dress(parts: Dictionary, own: Dictionary, hat := "") -> void:
	var b: Array = BEARDS[int(own.get("beard", 0))]
	var lady: bool = own.sex == "f"
	var shape: Dictionary = own.get("shape", {})
	for id: String in parts:
		var mi: MeshInstance3D = parts[id]
		if mi.get_blend_shape_count() > 0:
			for i in mi.get_blend_shape_count():
				mi.set_blend_shape_value(i, 0.0)
			for k: String in shape:
				var i := mi.find_blend_shape_by_name(k)
				if i >= 0:
					mi.set_blend_shape_value(i, float(shape[k]) * (0.75 if k in ["north", "east", "south"] else 1.0))
		mi.material_override = material(id, own, b, lady, hat)
	if parts.has("Jewel") and "plain" in own.get("mark", []):
		parts.Jewel.visible = false
	for id: String in parts:
		if id.begins_with("Beard"):
			parts[id].visible = id in PIECES[int(own.get("beard", 0))]
	var how := clampi(int(own.get("locks", 0)), 0, LOCKS[own.sex].size() - 1)
	var worn: Array = LOCKS[own.sex][how][1]
	if hat != "" and not lady:
		worn = [[], [], ["NapeLong"], [], [], [], [], [], ["NapeZulf"], ["NapeLong"], ["NapeLong"], ["NapeLong"], ["NapeLong"], [], [], [], ["NapeZulf"], [], ["NapeZulf"], [], ["ManePlait"]][how]
		if not hat in HELMETS and how not in [5, 6] and not "NapeLong" in worn:
			worn = worn + ["Nape"]
	elif hat in HELMETS:      # pinned flat: a knot would stand out through the mail
		worn = []
	elif hat != "" and (hat == "veil" or not how in [0, 1, 3, 4, 11, 14, 21, 22, 23, 24, 26]):
		worn = ["ManeKnot"] + (["HairPart", "HairWisp"] if how >= 21 else [])
	for id: String in parts:
		if id.begins_with("Hair") or id.begins_with("Nape") or id.begins_with("Gajra") or id.begins_with("Mane"):
			parts[id].visible = id in worn
	if parts.has("Tikka"):
		parts.Tikka.visible = "tikka" in own.get("mark", [])


static func material(id: String, own: Dictionary, b: Array, lady: bool, hat: String) -> ShaderMaterial:
	var tone: Color = own.skin if own.has("skin") else TONES[int(own.tone)]
	var age := float(own.get("shape", {}).get("age", own.get("age", 0.0)))
	# most ready-made hair covers the head by itself; drawn-back hair and curls need some painted under them
	var how := clampi(int(own.get("locks", 0)), 0, LOCKS[own.sex].size() - 1)
	var first: String = (LOCKS[own.sex][how][1] + [""])[0]
	if hat != "" and lady and (hat in HELMETS or hat == "veil" or not first in ["ManeKnot", "ManeDrawn"]):
		first = "ManeKnot"
	var back := first in ["ManeKnot", "ManeDrawn", "ManePony", "ManeTop"]
	var scalp := 0.30 if not lady and how in [5, 6] else 1.0 if back or first in ["HairCurl", "HairMat"] or (hat != "" and not lady) else 0.0
	var wavy := lady and how == 25 and id == "ManeLong"
	var tucked := lady and hat != "" and id in ["HairPart", "HairWisp"]      # pressed flat under a veil
	var key := "%s%s%s%s%s%s%s%s%.2f%.1f%s" % ["~" if wavy or tucked else "", id, own.sex, tone.to_html(false), own.hair, own.eye, own.get("beard", 0), own.get("mark", []), age, scalp, back]
	if mats.has(key):
		return mats[key]
	if mats.size() > 400:
		mats.clear()
	if shaders.is_empty():
		for k in CODE:
			var s := Shader.new()
			s.code = "shader_type spatial;\n" + CODE[k].replace("%s", Look.COLOUR).replace("%k", KEEP)
			shaders[k] = s
	var strands := id.begins_with("Hair") or id.begins_with("Beard") or id.begins_with("Nape")
	var m := ShaderMaterial.new()
	m.shader = shaders["Mane" if id.begins_with("Mane") else "Hair" if strands else ("Jewel" if id == "Tikka" or id.begins_with("Gajra") else id)]
	mats[key] = m
	var tex := func(k: String, file: String):
		if ResourceLoader.exists("res://assets/people/" + file):
			m.set_shader_parameter(k, load("res://assets/people/" + file))
	var col := func(k: String, c: Color): m.set_shader_parameter(k, Vector3(c.r, c.g, c.b))
	col.call("tone", tone)
	col.call("hair_c", HAIRS[int(own.hair)])
	col.call("eye_c", EYES[int(own.eye)])
	m.set_shader_parameter("beard", Vector4(b[1], b[2], b[3], b[4]) if not lady else Vector4.ZERO)
	m.set_shader_parameter("stubble", b[5] if not lady else 0.0)
	m.set_shader_parameter("reach", b[6])
	m.set_shader_parameter("old", clampf(age, 0.0, 1.0))
	m.set_shader_parameter("scalp", scalp)
	m.set_shader_parameter("haired", 0.0 if scalp > 0.0 and scalp < 0.5 else 1.0)
	m.set_shader_parameter("drawn", 1.0 if back else 0.0)
	m.set_shader_parameter("lady", 1.0 if lady else 0.0)
	for k in MARKS:
		m.set_shader_parameter(k[0], 1.0 if k[0] in own.get("mark", []) else 0.0)
	match id:
		"Face":
			for k in ["skin.jpg", "old.jpg", "skin_n.jpg", "old_n.jpg", "hair.png", "more.png", "mark.png", "last.png", "curl.png"]:
				tex.call("t_" + k.get_basename(), "own_%s_%s" % [own.sex, k])
		"Eyes":
			tex.call("t_eye", "eye.png")
		"Lash":
			tex.call("t_lash", "lash.png")
	if id.begins_with("Mane"):
		tex.call("t_mane", "mane_%s.webp" % MANES[own.sex][id])
		tex.call("t_fine", "mane_toigo_blunt_bob.webp")
		m.set_shader_parameter("puff", 0.0)
		m.set_shader_parameter("wave", 1.0 if wavy else 0.0)
		m.set_shader_parameter("deep", 0.75)
		m.set_shader_parameter("fine", {ManeLong = Vector3(3, 0.95, 1.0), ManeTousled = Vector3(3, 1, 0.9), ManeSwept = Vector3(3, 1, 0.3), ManePony = Vector3(4, 1, 0.25)}.get(id, Vector3(1, 1, 0)))
	if strands:
		m.set_shader_parameter("tuck", (2.0 if id == "HairWisp" else 1.0) if tucked else 0.0)
		m.set_shader_parameter("bright", 0.74 if id in ["HairPart", "HairWisp"] else 1.0)
		tex.call("t_strand", "strand_short.png" if id.begins_with("Beard") else "strand_long.png")
	return m


## Which hair grows where, for the skin and for the beard that stands on it.
const KEEP := "
uniform sampler2D t_hair : filter_linear_mipmap_anisotropic, hint_default_black;
uniform sampler2D t_mark : filter_linear_mipmap_anisotropic, hint_default_black;
uniform sampler2D t_curl : filter_linear_mipmap_anisotropic, hint_default_black;
uniform vec3 tone;
uniform vec3 hair_c;
uniform vec4 beard;
uniform float stubble;
uniform float scar;
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.99, 78.23))) * 43758.5); }
float strand(vec2 u) { vec2 p = u * vec2(420.0, 900.0); p.y += hash(vec2(floor(p.x * 0.05), 3.0)) * 0.7; vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }
float grows(vec3 h, vec3 a, float c) { return max(h.g * max(beard.z, a.r * beard.w), max(h.b * beard.x, c * beard.y)); }
"

const CODE := {
	Face = "
render_mode diffuse_burley, specular_schlick_ggx, cull_back;
uniform sampler2D t_skin : filter_linear_mipmap_anisotropic;
uniform sampler2D t_old : filter_linear_mipmap_anisotropic;
uniform sampler2D t_skin_n : filter_linear_mipmap_anisotropic, hint_normal;
uniform sampler2D t_old_n : filter_linear_mipmap_anisotropic, hint_normal;
uniform sampler2D t_more : filter_linear_mipmap_anisotropic, hint_default_black;
uniform sampler2D t_last : filter_linear_mipmap_anisotropic, hint_default_black;
uniform float old;
uniform float lady;
uniform float scalp;
uniform float drawn;
uniform float haired;
uniform float tilak;
uniform float bindi;
uniform float kajal;
uniform float mole;
%k
%s
void fragment() {
	vec3 h = texture(t_hair, UV).rgb;
	vec3 m = texture(t_more, UV).rgb;
	vec3 a = texture(t_mark, UV).rgb;
	vec3 l = texture(t_last, UV).rgb;
	float s = strand(UV);
	float aged = smoothstep(0.05, 0.85, old);
	vec3 rel = mix(pow(texture(t_skin, UV).rgb, vec3(2.2)), pow(texture(t_old, UV).rgb, vec3(2.2)), aged) * 2.0;
	rel = min(rel, mix(vec3(2.0), vec3(0.95), smoothstep(0.02, 0.25, textureLod(t_more, UV, 3.0).b)));      // the photo's teeth
	// darker skin shows less red in the light places and keeps deeper creases
	float deep = 1.0 - smoothstep(0.10, 0.45, tone.g);
	rel = mix(rel, pow(rel, vec3(1.25)), deep);
	rel = mix(rel, rel * mix(vec3(1.0), vec3(1.12, 0.86, 0.84), l.b), mix(0.45, 0.60, lady));      // colour in the cheeks, the nose and the ears
	vec3 c = rel * tone * 0.72 * mix(vec3(1.0), vec3(0.78, 0.72, 0.68), smoothstep(0.24, 0.42, tone.g));      // fair skin in full sun isn't chalk
	vec3 lip = mix(vec3(0.95, 0.72, 0.70), vec3(0.86, 0.50, 0.50), lady) * mix(tone, vec3(0.45, 0.24, 0.16), mix(0.30, mix(0.18, 0.55, smoothstep(0.05, 0.22, tone.g)), lady)) * clamp(dot(rel, vec3(0.45)), 0.35, mix(1.3, 0.95, lady));
	c = mix(c, lip, m.b * mix(0.55, 0.80, lady));
	float ao = COLOR.r;
	// a soft shadow where hair lies on the skin
	c *= 1.0 - 0.40 * haired * smoothstep(0.02, 0.75, textureLod(t_more, UV, 5.0).r);
	c *= mix(vec3(0.62, 0.38, 0.32), vec3(1.0), ao);
	float spots = l.r > 0.75 ? 1.0 : 0.0;
	c = mix(c, vec3(0.55, 0.02, 0.02), spots * bindi);
	c = mix(c, tone * 0.18, smoothstep(0.3, 0.5, l.r) * (1.0 - spots) * mole);
	c = mix(c, vec3(0.62, 0.07, 0.03), smoothstep(0.3, 0.7, a.b) * tilak);
	c = mix(c, min(tone * vec3(1.45, 1.05, 0.95), vec3(0.8)), a.g * scar * 0.8);
	c *= 1.0 - m.g * mix(0.22, 0.90, kajal) * mix(0.6, 1.0, lady);
	float rough = max(smoothstep(0.15, 1.0, textureLod(t_hair, UV, 5.8).g), h.b) * stubble;      // stubble thins out towards the cheek
	// a woman's brows are drawn a little fuller than the photo gives them, and always darker than fair hair
	float brow = max(h.r * 0.92, smoothstep(0.10, 0.42, texture(t_hair, UV, 2.2).r) * (0.55 + 0.35 * s) * lady);
	// down at the edge of the hair, so that it doesn't start at a line
	float down = smoothstep(0.03, 0.50, textureLod(t_more, UV, 5.8).r) * (0.30 + 0.70 * s) * scalp * lady;
	float k = max(max(brow, down), max(rough * (0.16 + 0.30 * s), grows(h, a, texture(t_curl, UV).r * smoothstep(14.0, 30.0, -VERTEX.z)) * mix(0.50 + 0.30 * s, 0.85, smoothstep(14.0, 30.0, -VERTEX.z))));
	float shorn = scalp > 0.0 && scalp < 0.5 ? smoothstep(0.1, 0.9, textureLod(t_hair, UV, 5.5).r) * 0.8 : m.r;      // a shaved head has no edge
	k = max(k, shorn * mix(0.74 + 0.22 * s, 0.90 + 0.10 * s, lady) * scalp);
	k = clamp(k * (1.0 - a.g * scar * 0.8), 0.0, 1.0);
	float under = smoothstep(0.55, 0.95, m.r) * step(0.5, scalp);      // the skin beneath thick hair is as dark as the hair
	k = max(k, under);
	c = mix(c, hair_c * (0.65 + 0.7 * s) * (1.0 - mix(0.50, -0.80, drawn) * under) * (1.0 - 0.45 * lady * step(0.02, brow) * (1.0 - under)), k);
	float mouth = step(0.995, UV.x);
	c = mix(c, tone * vec3(0.30, 0.16, 0.14), mouth);
	ALBEDO = lit(pow(c, vec3(0.4545)));
	NORMAL_MAP = mix(texture(t_skin_n, UV).rgb, texture(t_old_n, UV).rgb, aged);
	NORMAL_MAP_DEPTH = (0.40 + 0.7 * aged) * (1.0 - mouth);
	ROUGHNESS = mix(mix(0.50, 0.36, m.b), 0.75, k);
	SPECULAR = mix(0.38, 0.15, k) * mix(0.3, 1.0, ao) * (1.0 - mix(0.9, 0.45, drawn) * under) * (1.0 - mouth);
	BACKLIGHT = ALBEDO * vec3(0.30, 0.09, 0.05) * (1.0 - k);
}
",
	Eyes = "
render_mode diffuse_burley, specular_schlick_ggx, cull_back;
uniform sampler2D t_eye : filter_linear_mipmap_anisotropic;
uniform vec3 eye_c;
%s
void fragment() {
	vec3 t = texture(t_eye, UV).rgb;
	vec3 white = vec3(0.60, 0.60 * mix(0.80, 1.0, t.g), 0.60 * mix(0.72, 0.96, t.g)) * t.r;
	float r = length(UV - 0.5) * 2.0;
	// threads of colour, lighter low down where the light gathers, a dark rim and a black pupil
	vec3 iris = eye_c * (0.9 + 4.2 * t.r * t.r) * mix(0.75, 1.7, smoothstep(-0.12, 0.16, UV.y - 0.5)) * (1.0 - 0.75 * smoothstep(0.31, 0.41, r));
	iris *= smoothstep(0.13, 0.175, r) * 0.97 + 0.03;
	vec3 c = mix(white, iris, t.b);
	// the lids throw a shadow on the ball
	vec2 d = UV - 0.5;
	c *= 1.0 - 0.55 * smoothstep(0.10, 0.34, abs(d.y) + 0.35 * max(abs(d.x) - 0.2, 0.0)) - 0.25 * smoothstep(0.0, 0.2, d.y);
	ALBEDO = lit(pow(c, vec3(0.4545)));
	ROUGHNESS = 0.12;
	SPECULAR = 0.16;      // more than this and dark eyes turn grey with sky
	// the glint that makes an eye look alive
	vec3 off = reflect(-VIEW, NORMAL);
	EMISSION = vec3(0.55, 0.53, 0.50) * smoothstep(0.965, 0.985, dot(off, normalize(vec3(-0.38, 0.52, 0.76)))) + vec3(0.06) * smoothstep(0.93, 0.99, dot(off, normalize(vec3(0.42, -0.30, 0.85))));
}
",
	Jewel = "
render_mode specular_schlick_ggx;
%s
void fragment() {
	float gold = step(0.5, COLOR.g / COLOR.r) * step(COLOR.b / COLOR.r, 0.4);
	ALBEDO = lit(pow(COLOR.rgb, vec3(0.45)) * mix(vec3(1.0), vec3(0.92, 0.84, 0.66), gold));
	METALLIC = 0.85 * gold; ROUGHNESS = mix(0.18, 0.36, gold); SPECULAR = 0.6;
}
",
	Lash = "
render_mode cull_disabled, specular_disabled, alpha_to_coverage;
uniform sampler2D t_lash : filter_linear_mipmap_anisotropic;
void fragment() { ALBEDO = vec3(0.012, 0.009, 0.008); ALPHA = texture(t_lash, UV).a; ALPHA_SCISSOR_THRESHOLD = 0.35; ALPHA_ANTIALIASING_EDGE = 0.25; ALPHA_TEXTURE_COORDINATE = UV * vec2(textureSize(t_lash, 0)); }
",
	Hair = "
render_mode cull_disabled, alpha_to_coverage;
uniform sampler2D t_strand : filter_linear_mipmap_anisotropic;
uniform float bright = 1.0;
uniform float tuck;
uniform vec3 hair_c;
%s
varying vec3 way;
varying float root;
void vertex() {
	VERTEX.x *= 1.0 - 0.12 * step(1.5, tuck);      // the curls by the face, pulled in
	VERTEX -= NORMAL * step(0.5, tuck) * step(tuck, 1.5) * mix(0.003, 0.016, smoothstep(0.08, 0.45, COLOR.b));      // COLOR.b runs along the lock
}
void fragment() {
	vec4 t = texture(t_strand, UV);
	// strands thinner than a pixel mustn't vanish, so far away they count for more
	vec2 px = fwidth(UV) * vec2(textureSize(t_strand, 0));
	float far = max(0.0, 0.5 * log2(max(dot(px, px), 0.0001)));
	float s = t.r * 0.75 + COLOR.g * 0.25;
	vec3 c = hair_c * (0.25 + 1.7 * s * s) * bright * mix(0.35, 1.0, COLOR.r) + vec3(0.019, 0.016, 0.014) * s * s * (0.4 + 0.6 * COLOR.b);
	ALBEDO = lit(pow(c, vec3(0.4545)));
	ALPHA = clamp(max(t.a * (1.0 + far * 0.45), 1.0 - COLOR.a), 0.0, 1.0);
	ALPHA_SCISSOR_THRESHOLD = 0.42;
	ALPHA_ANTIALIASING_EDGE = 0.30;
	ALPHA_TEXTURE_COORDINATE = UV * vec2(textureSize(t_strand, 0));
	ROUGHNESS = 0.6;
	SPECULAR = 0.12 * COLOR.r;
	way = normalize(BINORMAL + NORMAL * (t.r - 0.5) * 0.5);
	root = COLOR.r;
	AO = mix(0.45, 1.0, COLOR.r);
}
void light() {
	// light wraps round a lock, and shines in a band across the strands
	float n = clamp((dot(NORMAL, LIGHT) + 0.30) / 1.30, 0.0, 1.0);
	vec3 h = normalize(LIGHT + VIEW);
	float a = dot(way, h);
	float shine = sqrt(max(0.0, 1.0 - a * a));
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * n / PI;
	SPECULAR_LIGHT += LIGHT_COLOR * ATTENUATION * n * (vec3(pow(shine, 110.0) * 0.010) + (hair_c + 0.012) * pow(shine, 22.0) * 0.16) * root;
}
",
	Mane = "
render_mode cull_disabled, alpha_to_coverage;
uniform sampler2D t_mane : filter_linear_mipmap_anisotropic;
uniform sampler2D t_fine : filter_linear_mipmap_anisotropic, hint_default_white;
uniform vec3 fine;
uniform float deep = 0.75;
uniform float puff;
uniform float wave;
uniform vec3 hair_c;
%s
varying float ripple;
void vertex() {
	// loose hair in waves, hardly any at the parting and more towards the ends
	float down = smoothstep(1.76, 1.52, VERTEX.y) * wave;
	float turn = VERTEX.y * 88.0 + VERTEX.x * 16.0 + VERTEX.z * 22.0;
	ripple = sin(turn) * down;
	VERTEX += (NORMAL * 0.0065 * sin(turn) + vec3(0.0055 * cos(turn), 0.0, 0.0055 * sin(turn * 0.9))) * down;
	NORMAL = normalize(NORMAL + vec3(0.0, -0.55 * cos(turn) * down, 0.0));
}
void fragment() {
	vec4 t = texture(t_mane, UV);
	vec2 px = fwidth(UV) * vec2(textureSize(t_mane, 0));
	float far = max(0.0, 0.5 * log2(max(dot(px, px), 0.0001)));
	float s = mix(t.r, texture(t_fine, vec2(UV.x * fine.x, 0.30 + 0.45 * fract(UV.y * fine.y))).r, fine.z);
	s = mix(0.45, s, deep) * (1.0 + 0.30 * ripple);
	vec3 c = hair_c * (0.25 + 1.45 * s * s + 0.30 * s) + vec3(0.022, 0.018, 0.015) * s * s;
	// the sky shines on the crown of the head, in the shade too
	vec3 above = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz + VIEW * 0.9);
	c += (hair_c * 0.9 + vec3(0.020, 0.021, 0.024)) * pow(max(dot(FRONT_FACING ? NORMAL : -NORMAL, above), 0.0), 9.0) * s * s * 1.6;
	ALBEDO = lit(pow(c, vec3(0.4545)));
	ALPHA = clamp(t.a * (1.0 + far * 0.35), 0.0, 1.0);
	ALPHA_SCISSOR_THRESHOLD = 0.40;
	ALPHA_ANTIALIASING_EDGE = 0.30;
	ALPHA_TEXTURE_COORDINATE = UV * vec2(textureSize(t_mane, 0));
	// the strands stand out a little
	vec3 dx = dFdx(VERTEX); vec3 dy = dFdy(VERTEX); vec3 n = normalize(FRONT_FACING || puff > 0.5 ? NORMAL : -NORMAL);
	vec3 r1 = cross(dy, n); vec3 r2 = cross(n, dx); float det = dot(dx, r1);
	vec3 g = sign(det) * (dFdx(s) * r1 + dFdy(s) * r2) * 0.0009 * (1.0 - puff) * (1.0 - fine.z);
	NORMAL = normalize(abs(det) * n - g);
	ROUGHNESS = 0.62; SPECULAR = 0.05 + 0.13 * s;
	AO = mix(0.55, 1.0, s);
}
"}
