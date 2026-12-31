class_name Own
## The face you sculpt yourself. It's kept as plain numbers: {sex, tone, hair, eye, beard, mark, shape = {name: -1 to 1}}.

const TONES := [Color(.66, .41, .30), Color(.58, .35, .225), Color(.50, .285, .175), Color(.42, .225, .13), Color(.34, .172, .098), Color(.27, .13, .072), Color(.19, .092, .054), Color(.115, .06, .038)]
const TONE_NAMES := ["Fair", "Wheat", "Honey", "Brown", "Tan", "Deep", "Dark", "Ebony"]
const HAIRS := [Color(.012, .010, .009), Color(.035, .018, .010), Color(.085, .036, .016), Color(.20, .055, .018), Color(.26, .25, .235)]
const HAIR_NAMES := ["Black", "Dark brown", "Brown", "Henna", "Grey"]
const EYES := [Color(.030, .014, .007), Color(.075, .034, .013), Color(.12, .075, .030), Color(.075, .095, .050), Color(.10, .13, .15)]
const EYE_NAMES := ["Black", "Brown", "Hazel", "Green", "Grey"]
## moustache, turned-up ends, beard, chin beard, stubble, then how far each stands off the face
const BEARDS := [["Clean", 0, 0, 0, 0, 0], ["Stubble", .35, 0, 0, 0, 1], ["Moustache", 1, 0, 0, 0, .35], ["Curled moustache", 1, 1, 0, 0, .25], ["Chin beard", 1, 0, 0, 1, .3], ["Short beard", 1, 0, 1, 0, 0], ["Full beard", 1, 0, 1, 0, 0], ["Long beard", 1, 1, 1, 0, 0]]
const MARKS := [["scar", "Scar"], ["tilak", "Tilak"], ["bindi", "Bindi"], ["kajal", "Kajal"], ["mole", "Mole"]]
const SHAPES := [
	["Face", [["long", "Round to long"], ["full", "Thin to full"], ["jaw", "Jaw"], ["bones", "Cheekbones"], ["hollow", "Hollow cheeks"], ["chin", "Chin"], ["chinlong", "Chin length"], ["ears", "Ears"]]],
	["Eyes", [["eyes", "Size"], ["slant", "Slant"], ["apart", "Set apart"], ["lids", "Heavy lids"], ["brow", "Brow"]]],
	["Nose and mouth", [["nosewide", "Nose width"], ["noselong", "Nose size"], ["hump", "Bridge"], ["tip", "Tip, up to down"], ["mouth", "Mouth width"], ["lips", "Lips"], ["smile", "Frown to smile"]]],
	["Where from", [["north", "Khyber"], ["east", "Himalaya"], ["south", "Deccan"], ["age", "Weather"]]],
]
## Where people mostly start: khyber, himalaya, deccan, lightest tone, darkest tone
const FROM := {turks = [.7, .3, 0, 0, 2], afghans = [.9, 0, 0, 0, 2], sayyids = [.6, 0, 0, 1, 3], firangis = [1, 0, 0, 0, 0], rajputs = [.4, 0, 0, 2, 4], jats = [.4, 0, .1, 2, 4], khatris = [.4, 0, 0, 1, 3], brahmins = [.3, 0, .1, 1, 5], marathas = [0, 0, .35, 3, 5], forest = [0, .2, .5, 4, 6]}

static var mats := {}
static var shader: Shader


static func roll(sex: String, samaj: String, rng: RandomNumberGenerator) -> Dictionary:
	var f: Array = FROM.get(samaj, [.1, .05, .2, 2, 5])
	var shape := {}
	for g in SHAPES:
		for s in g[1]:
			shape[s[0]] = snappedf(clampf(rng.randfn() * 0.27, -0.9, 0.9), 0.05)
	shape.north = snappedf(clampf(f[0] + rng.randfn() * 0.12, 0, 1), 0.05)
	shape.east = snappedf(clampf(f[1] + rng.randfn() * 0.08, 0, 1), 0.05)
	shape.south = snappedf(clampf(f[2] + rng.randfn() * 0.12, 0, 1), 0.05)
	shape.age = snappedf(rng.randf() * 0.15, 0.05)
	return {sex = sex, tone = rng.randi_range(f[3], f[4]), hair = 0 if samaj != "firangis" else rng.randi_range(1, 3), eye = rng.randi_range(0, 1) if rng.randf() < 0.85 else 2, beard = 0 if sex == "f" else rng.randi_range(1, 7), mark = ["kajal"] if sex == "f" else [], shape = shape}


static func hands(own: Dictionary) -> Color:
	return TONES[int(own.tone)]


## The head, with its own skin. Put it where any other head goes.
static func head(own: Dictionary) -> Node3D:
	var n := People.scene("own_" + own.sex)
	dress(n, own)
	return n


## Makes a head already on screen match the numbers.
static func dress(n: Node3D, own: Dictionary) -> void:
	var mi: MeshInstance3D = n.find_children("*", "MeshInstance3D", true, false)[0]
	for i in mi.get_blend_shape_count():
		mi.set_blend_shape_value(i, 0.0)
	var b: Array = BEARDS[int(own.get("beard", 0))]
	var look: Dictionary = own.shape.duplicate()
	if own.sex == "m":
		look.moustache = minf(b[1], 1.0) if b[1] > 0.5 else 0.0
		look.beard = 1.0 if int(own.beard) == 6 else (0.45 if int(own.beard) in [4, 5] else 0.0)
		look.beardlong = 1.0 if int(own.beard) == 7 else 0.0
	for k: String in look:
		var i := mi.find_blend_shape_by_name(k)
		if i >= 0:
			mi.set_blend_shape_value(i, float(look[k]) * (0.75 if k in ["north", "east", "south"] else 1.0))
	var m: ShaderMaterial = mi.material_override
	if m == null:
		if shader == null:
			shader = Shader.new()
			shader.code = CODE.replace("%s", Look.COLOUR)
		m = ShaderMaterial.new()
		m.shader = shader
		for t in ["tint", "hair", "more", "mark", "last", "curl"]:
			var p := "res://assets/people/own_%s_%s.%s" % [own.sex, t, "jpg" if t == "tint" else "png"]
			if ResourceLoader.exists(p):
				m.set_shader_parameter(t, load(p))
		mi.material_override = m
	var set_ := func(k: String, c: Color): m.set_shader_parameter(k, Vector3(c.r, c.g, c.b))
	set_.call("tone", TONES[int(own.tone)])
	set_.call("hair_c", HAIRS[int(own.hair)])
	set_.call("eye_c", EYES[int(own.eye)])
	m.set_shader_parameter("beard", Vector4(b[1], b[2], b[3], b[4]) if own.sex == "m" else Vector4.ZERO)
	m.set_shader_parameter("stubble", b[5] if own.sex == "m" else 0.0)
	m.set_shader_parameter("old", float(own.shape.get("age", 0.0)))
	m.set_shader_parameter("lady", 1.0 if own.sex == "f" else 0.0)
	for k in MARKS:
		m.set_shader_parameter(k[0], 1.0 if k[0] in own.get("mark", []) else 0.0)


const CODE := "
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back;
uniform sampler2D tint : filter_linear_mipmap_anisotropic;
uniform sampler2D hair : filter_linear_mipmap_anisotropic, hint_default_black;
uniform sampler2D more : filter_linear_mipmap_anisotropic, hint_default_black;
uniform sampler2D mark : filter_linear_mipmap_anisotropic, hint_default_black;
uniform sampler2D last : filter_linear_mipmap_anisotropic, hint_default_black;
uniform sampler2D curl : filter_linear_mipmap_anisotropic, hint_default_black;
uniform vec3 tone;
uniform vec3 hair_c;
uniform vec3 eye_c;
uniform vec4 beard;
uniform float stubble;
uniform float old;
uniform float lady;
uniform float scar;
uniform float tilak;
uniform float bindi;
uniform float kajal;
uniform float mole;
%s
void fragment() {
	vec3 c;
	ROUGHNESS = 0.5; SPECULAR = 0.42;
	vec2 at = vec2(UV.x, 1.0 - UV.y) * 1024.0;
	float strand = texture(last, UV).b;
	if (UV.y < 0.086 && UV.x < 0.52) {
		int k = int(floor(UV.x * 1024.0 / 90.0));
		c = k == 0 ? vec3(0.50, 0.46, 0.42) : k == 1 ? eye_c : k == 2 ? eye_c * 0.45 : k == 3 ? vec3(0.004) : k == 4 ? hair_c * (0.6 + 0.9 * strand) : vec3(0.75, 0.45, 0.12);
		ROUGHNESS = k < 4 ? 0.10 : 0.45; SPECULAR = 0.6; METALLIC = k == 5 ? 0.8 : 0.0;
	} else {
		vec3 h = texture(hair, UV).rgb;
		vec3 m = texture(more, UV).rgb;
		vec3 a = texture(mark, UV).rgb;
		vec3 l = texture(last, UV).rgb;
		c = pow(texture(tint, UV).rgb, vec3(1.15)) * tone;
		vec3 lip = mix(vec3(0.80, 0.50, 0.46), vec3(0.86, 0.30, 0.28), lady) * mix(tone, vec3(0.45, 0.24, 0.16), 0.35);
		c = mix(c, lip, m.b * 0.85);
		c *= 1.0 - l.g * (0.10 + 0.50 * old);
		float spots = l.r > 0.75 ? 1.0 : 0.0;
		c = mix(c, vec3(0.55, 0.02, 0.02), spots * bindi);
		c = mix(c, tone * 0.18, smoothstep(0.3, 0.5, l.r) * (1.0 - spots) * mole);
		c = mix(c, vec3(0.62, 0.07, 0.03), smoothstep(0.3, 0.7, a.b) * tilak);
		c = mix(c, min(tone * vec3(1.45, 1.05, 0.95), vec3(0.8)), a.g * scar * 0.8);
		c *= 1.0 - m.g * kajal * 0.85;
		float k = h.r * (1.0 - a.g * scar);
		float full = h.g * max(beard.z, a.r * beard.w);
		float rough = max(h.g, h.b) * stubble * 0.55;
		float mous = max(h.b * beard.x, texture(curl, UV).r * beard.y);
		k = max(k, max(m.r, max(rough * (0.35 + 0.8 * strand), max(full, mous) * (0.85 + 0.35 * strand))));
		k = clamp(k * (1.0 - a.g * scar * 0.8), 0.0, 1.0);
		c = mix(c, hair_c * (0.65 + 0.7 * strand), k);
		ROUGHNESS = mix(0.48 + 0.10 * strand, 0.62, k);
		BACKLIGHT = c * vec3(0.30, 0.10, 0.06) * (1.0 - k);
	}
	ALBEDO = lit(pow(c, vec3(0.4545)) * 0.90);
}
"
