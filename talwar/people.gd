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
			shader.code = CODE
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
			face_shader.code = FACE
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
	var m := cloth(SKIN[head_id], Color(look.get("dye", "d8cdb4")), Color(look.get("dye2", "a3301f")), look.get("print", 0.0))
	paint(node, m)
	var at := BoneAttachment3D.new()
	at.bone_name = "Head"
	sk.add_child(at)
	var rest := sk.get_bone_global_rest(sk.find_bone("Head"))
	var place := Transform3D(Basis.IDENTITY, rest.origin + Vector3(0, 0.245 if look.body[0] == "m" else 0.225, -0.018))
	var hold := Node3D.new()
	hold.transform = rest.affine_inverse() * place
	at.add_child(hold)
	var h := scene("head_" + head_id)
	paint(h, face(head_id))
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
void fragment() {
	ALBEDO = texture(skin, UV).rgb * 0.80;
	ROUGHNESS = 0.62;
	SPECULAR = 0.35;
}
"

const CODE := "
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back;
uniform vec3 skin;
uniform vec3 dye;
uniform vec3 dye2;
uniform float print_;
varying flat int kind;
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.99, 78.23))) * 43758.5); }
void vertex() { kind = int(round(COLOR.a * 5.0)); }
void fragment() {
	vec3 c = pow(COLOR.rgb, vec3(0.4545));
	ROUGHNESS = 0.92;
	METALLIC = 0.0;
	SPECULAR = 0.25;
	float far = clamp(1.4 - length(VERTEX) * 0.12, 0.0, 1.0);
	if (kind == 1) { c *= skin; ROUGHNESS = 0.62; SPECULAR = 0.4; }
	else if (kind == 2 || kind == 3) {
		c *= kind == 2 ? dye : dye2;
		vec2 w = UV * vec2(420.0, 420.0);
		c *= 1.0 - far * 0.13 * (0.5 + 0.5 * sin(w.x)) * (0.5 + 0.5 * sin(w.y));
		c *= 0.94 + 0.12 * hash(floor(UV * vec2(60.0, 40.0)));
		if (kind == 2 && print_ > 0.0) {
			vec2 q = UV * vec2(26.0, 20.0);
			q.x += 0.5 * mod(floor(q.y), 2.0);
			vec2 f = fract(q) - 0.5;
			f.x += f.y * f.y * 0.5;
			float leaf = smoothstep(0.17, 0.13, length(f * vec2(1.35, 0.85)) + f.y * 0.12);
			float dot_ = smoothstep(0.05, 0.03, length(f - vec2(0.0, -0.33)));
			c = mix(c, mix(dye2, vec3(0.80, 0.66, 0.36), 0.45), max(leaf, dot_) * print_ * 0.85);
		}
	} else if (kind == 4) {
		vec2 r = UV * vec2(150.0, 150.0);
		r.x += 0.5 * mod(floor(r.y), 2.0);
		float ring = abs(length(fract(r) - 0.5) - 0.32);
		float k = mix(0.62, smoothstep(0.22, 0.04, ring), far);
		c *= vec3(0.50, 0.50, 0.53) * (0.30 + 0.95 * k);
		ROUGHNESS = 0.48; METALLIC = 0.55; SPECULAR = 0.6;
	} else if (kind == 5) { c *= vec3(0.62, 0.63, 0.66); ROUGHNESS = 0.30; METALLIC = 0.75; SPECULAR = 0.7; }
	else if (c.r > 0.72 && c.b < 0.48 && c.g > 0.58) { ROUGHNESS = 0.38; METALLIC = 0.7; }
	ALBEDO = c * 0.82;
	RIM = kind == 1 ? 0.0 : 0.08; RIM_TINT = 0.8;
}
"
