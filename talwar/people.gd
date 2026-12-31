class_name People
## Puts together a person: body, face, headgear and dyes. Everyone shares one shader, so a crowd stays cheap.

const SKIN := {m1 = Color(.40, .21, .12), m2 = Color(.33, .165, .092), m3 = Color(.54, .315, .195), m4 = Color(.40, .22, .13), m5 = Color(.115, .06, .038), m6 = Color(.66, .41, .30), m7 = Color(.27, .13, .072), m8 = Color(.45, .245, .14),
	f1 = Color(.45, .245, .145), f2 = Color(.30, .15, .085), f3 = Color(.58, .35, .225)}
## Cloth that plain people wear, faded by the sun
const CLOTH := ["d8cdb4", "c9b78f", "b8a888", "a5794a", "8c5a3c", "7d8a86", "5e6f86", "9a4a38", "b98a3e", "cfc4b2"]
static var shader: Shader
static var face_shader: Shader
static var mats := {}
static var scenes := {}


static func scene(path: String) -> Node3D:
	if not scenes.has(path):
		scenes[path] = load("res://assets/people/%s.glb" % path)
	return scenes[path].instantiate()


static func cloth(skin: Color, dye: Color, dye2: Color, print_ := 0.0) -> ShaderMaterial:
	var key := "%s%s%s%.1f" % [skin.to_html(false), dye.to_html(false), dye2.to_html(false), print_]
	if not mats.has(key):
		if shader == null:
			shader = Shader.new()
			shader.code = CODE.replace("%s", Look.COLOUR)
		var m := ShaderMaterial.new()
		m.shader = shader
		# The renderer works in screen colours, so everything goes in as screen colours.
		skin = skin.linear_to_srgb()
		m.set_shader_parameter("skin", Vector3(skin.r, skin.g, skin.b))
		for p in [["dye", dye], ["dye2", dye2]]:
			var c: Color = p[1]
			m.set_shader_parameter(p[0], Vector3(c.r, c.g, c.b))
		m.set_shader_parameter("print_", print_)
		mats[key] = m
	return mats[key]


static func face(id: String) -> ShaderMaterial:
	if not mats.has(id):
		if face_shader == null:
			face_shader = Shader.new()
			face_shader.code = FACE.replace("%s", Look.COLOUR)
		var m := ShaderMaterial.new()
		m.shader = face_shader
		m.set_shader_parameter("skin", load("res://assets/people/face_%s.jpg" % id))
		mats[id] = m
	return mats[id]


static func paint(n: Node, m: Material) -> void:
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		mi.material_override = m


## look: {body, head, hat, dye, dye2, print}. Returns {node, skeleton, mesh, head}.
static func make(look: Dictionary) -> Dictionary:
	var node := scene(look.body)
	var sk: Skeleton3D = node.find_children("*", "Skeleton3D", true, false)[0]
	var head_id: String = look.get("head", "m1")
	var own: Dictionary = look.get("own", {})
	var m := cloth(SKIN[head_id] if own.is_empty() else Own.hands(own), Color(look.get("dye", "d8cdb4")), Color(look.get("dye2", "a3301f")), look.get("print", 0.0))
	paint(node, m)
	var at := BoneAttachment3D.new()
	at.bone_name = "Head"
	sk.add_child(at)
	var rest := sk.get_bone_global_rest(sk.find_bone("Head"))
	var place := Transform3D(Basis.IDENTITY, rest.origin + Vector3(0, 0.245 if look.body[0] == "m" else 0.225, -0.018))
	var hold := Node3D.new()
	hold.transform = rest.affine_inverse() * place
	at.add_child(hold)
	if own.is_empty():
		var h := scene("head_" + head_id)
		paint(h, face(head_id))
		hold.add_child(h)
	else:
		var h := Own.head(own)
		h.name = "own_head"
		hold.add_child(h)
	if look.get("hat", "") != "":
		var hat := scene("hat_" + look.hat)
		paint(hat, m)
		hold.add_child(hat)
	return {node = node, skeleton = sk, material = m, head = hold}


const FACE := "
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back;
uniform sampler2D skin : filter_linear_mipmap_anisotropic;
%s
void fragment() {
	vec3 c = texture(skin, UV).rgb;
	bool eye = UV.y < 0.09 && UV.x < 0.36;
	float pore = fract(sin(dot(floor(UV * 420.0), vec2(12.99, 78.23))) * 43758.5);
	ALBEDO = lit(c * 0.86);
	ROUGHNESS = eye ? 0.12 : 0.50 + 0.16 * pore;
	SPECULAR = eye ? 0.6 : 0.42;
	if (!eye) BACKLIGHT = lit(c) * vec3(0.30, 0.10, 0.06);
}
"

const CODE := "
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back;
uniform vec3 skin;
uniform vec3 dye;
uniform vec3 dye2;
uniform float print_;
varying float code;
%s
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.99, 78.23))) * 43758.5); }
float noise(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }
float folds(vec2 u) {
	float bend = noise(u * vec2(5.0, 4.0)) * 2.4;
	return noise(vec2(u.x * 26.0 + bend, u.y * 5.0)) * 0.62 + noise(vec2(u.x * 11.0 - bend, u.y * 17.0 + bend * 2.0)) * 0.55;
}
vec3 bump(vec3 at, vec3 n, float h) {
	vec3 dx = dFdx(at); vec3 dy = dFdy(at);
	vec3 r1 = cross(dy, n); vec3 r2 = cross(n, dx);
	float det = dot(dx, r1);
	vec3 g = sign(det) * (dFdx(h) * r1 + dFdy(h) * r2);
	return normalize(abs(det) * n - g);
}
void vertex() { code = COLOR.a * 5.0; }
void fragment() {
	int kind = int(round(code));
	vec3 c = pow(COLOR.rgb, vec3(0.4545));
	ROUGHNESS = 0.92;
	METALLIC = 0.0;
	SPECULAR = 0.25;
	float far = clamp(1.4 - length(VERTEX) * 0.12, 0.0, 1.0);
	if (kind == 1) { c *= skin; ROUGHNESS = 0.55; SPECULAR = 0.4; BACKLIGHT = lit(skin) * vec3(0.3, 0.1, 0.06); }
	else if (kind == 2 || kind == 3) {
		float ply = folds(UV);
		c = mix(vec3(1.0), c, 0.8);
		c *= kind == 2 ? dye : dye2;
		c *= 0.80 + 0.30 * ply;
		vec2 w = UV * vec2(420.0, 420.0);
		c *= 1.0 - far * 0.07 * (0.5 + 0.5 * sin(w.x)) * (0.5 + 0.5 * sin(w.y));
		c *= 0.95 + 0.10 * noise(UV * vec2(9.0, 7.0));
		if (kind == 2 && print_ > 0.0) {
			vec2 q = UV * vec2(26.0, 20.0);
			q.x += 0.5 * mod(floor(q.y), 2.0);
			vec2 f = fract(q) - 0.5;
			f.x += f.y * f.y * 0.5;
			float leaf = smoothstep(0.17, 0.13, length(f * vec2(1.35, 0.85)) + f.y * 0.12);
			float dot_ = smoothstep(0.05, 0.03, length(f - vec2(0.0, -0.33)));
			c = mix(c, mix(dye2, vec3(0.80, 0.66, 0.36), 0.45), max(leaf, dot_) * print_ * 0.85);
		}
		if (far > 0.05) NORMAL = bump(VERTEX, NORMAL, ply * 0.011 * far);
	} else if (kind == 4) {
		vec2 r = UV * vec2(150.0, 150.0);
		r.x += 0.5 * mod(floor(r.y), 2.0);
		float ring = abs(length(fract(r) - 0.5) - 0.32);
		float k = mix(0.62, smoothstep(0.22, 0.04, ring), far);
		c *= vec3(0.50, 0.50, 0.53) * (0.30 + 0.95 * k);
		ROUGHNESS = 0.48; METALLIC = 0.55; SPECULAR = 0.6;
	} else if (kind == 5) {
		c *= vec3(0.62, 0.63, 0.66);
		ROUGHNESS = 0.26 + 0.18 * noise(UV * vec2(30.0, 90.0)); METALLIC = 0.8; SPECULAR = 0.7;
	}
	else if (c.r > 0.72 && c.b < 0.48 && c.g > 0.58) { ROUGHNESS = 0.36; METALLIC = 0.75; }
	else { c *= 0.90 + 0.16 * noise(UV * vec2(24.0, 60.0)); }
	ALBEDO = lit(c * 0.86);
	RIM = kind == 1 || kind > 3 ? 0.0 : 0.10; RIM_TINT = 0.8;
}
"
