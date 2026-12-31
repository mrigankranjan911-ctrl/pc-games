class_name People
## Puts together a person: body, face, headgear and dyes. Everyone shares one shader, so a crowd stays cheap.

## The ready-made faces, in the same numbers as a face you sculpt
const FACES := {
	m1 = {tone = 3, hair = 0, eye = 1, beard = 2}, m2 = {tone = 4, hair = 0, eye = 0, beard = 6}, m3 = {tone = 1, hair = 1, eye = 2, beard = 6}, m4 = {tone = 3, hair = 4, eye = 1, beard = 7, age = 0.9}, m5 = {tone = 7, hair = 0, eye = 0, beard = 1, locks = 3}, m6 = {tone = 0, hair = 2, eye = 4, beard = 2},
	m7 = {tone = 5, hair = 0, eye = 0, beard = 3}, m8 = {tone = 2, hair = 0, eye = 1, beard = 1}, m9 = {tone = 1, hair = 1, eye = 1, beard = 4, age = 0.1}, m10 = {tone = 4, hair = 0, eye = 1, beard = 3, age = 0.35}, m11 = {tone = 2, hair = 0, eye = 1, beard = 5, age = 0.5}, m12 = {tone = 5, hair = 0, eye = 0, beard = 0, locks = 5},
	f1 = {tone = 2, hair = 0, eye = 1, locks = 1, mark = ["kajal", "tikka"]}, f2 = {tone = 4, hair = 0, eye = 0, locks = 3, mark = ["kajal", "bindi"]}, f3 = {tone = 1, hair = 1, eye = 2, locks = 1, mark = ["kajal", "tikka"]}, f4 = {tone = 3, hair = 0, eye = 0, mark = ["kajal", "bindi"]}, f5 = {tone = 2, hair = 4, eye = 1, age = 0.7}}
const RANKS := ["m1", "m2", "m3", "m7", "m8", "m9", "m10", "m11", "m12"]
const WOMEN := ["f1", "f2", "f3", "f4"]
## Cloth that plain people wear, faded by the sun
const CLOTH := ["d8cdb4", "c9b78f", "b8a888", "a5794a", "8c5a3c", "7d8a86", "5e6f86", "9a4a38", "b98a3e", "cfc4b2"]
## Where the top of the skull is when standing straight
const TOP_M := Vector3(0, 1.813, 0.008)
const TOP_F := Vector3(0, 1.793, -0.016)
static var shader: Shader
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
		skin = skin.linear_to_srgb()
		m.set_shader_parameter("skin", Vector3(skin.r, skin.g, skin.b))
		for p in [["dye", dye], ["dye2", dye2]]:
			var c: Color = p[1]
			c = c.lerp(Color(1, 1, 1) * c.get_luminance(), 0.16) * 0.94      # vegetable dyes, and sun
			m.set_shader_parameter(p[0], Vector3(c.r, c.g, c.b))
		m.set_shader_parameter("print_", print_)
		mats[key] = m
	return mats[key]


static func paint(n: Node, m: Material) -> void:
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		mi.material_override = m


## look: {body, head, hat, dye, dye2, print}. Returns {node, skeleton, material, face}.
static func make(look: Dictionary) -> Dictionary:
	var node := scene(look.body)
	var sk: Skeleton3D = node.find_children("*", "Skeleton3D", true, false)[0]
	var head_id: String = look.get("head", "m1")
	var own: Dictionary = look.get("own", {})
	var ready := own.is_empty()
	if ready:
		own = FACES[head_id].duplicate()
		own.sex = head_id[0]
		if look.has("beard") and own.sex == "m":
			own.beard = look.beard
	var hat: String = look.get("hat", "")
	var m := cloth(Own.hands(own), Color(look.get("dye", "d8cdb4")), Color(look.get("dye2", "a3301f")), -1.0 if str(look.body).ends_with("padded") else look.get("print", 0.0))
	paint(node, m)
	# the head, neck and all, moves onto this body's skeleton
	var parts := {}
	var h := scene("head_" + head_id if ready else "own_" + str(own.sex))
	for mi: MeshInstance3D in h.find_children("*", "MeshInstance3D", true, false):
		mi.owner = null
		mi.get_parent().remove_child(mi)
		sk.add_child(mi)
		mi.skeleton = NodePath("..")
		parts[str(mi.name)] = mi
		if ready:
			mi.visibility_range_end = {Lash = 9.0, Eyes = 60.0, Nape = 24.0, Jewel = 16.0, Tikka = 16.0, Gajra = 30.0, NapeLong = 40.0}.get(str(mi.name), 28.0 if str(mi.name).begins_with("Beard") else 0.0)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if str(mi.name) in ["Face", "Hair", "HairLong", "HairLoose", "HairTop"] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	h.free()
	Own.dress(parts, own, hat)
	if hat != "":
		var at := BoneAttachment3D.new()
		at.bone_name = "Head"
		sk.add_child(at)
		var rest := sk.get_bone_global_rest(sk.find_bone("Head"))
		var hold := Node3D.new()
		hold.transform = rest.affine_inverse() * Transform3D(Basis.IDENTITY, TOP_M if own.sex == "m" else TOP_F)
		at.add_child(hold)
		var top := scene("hat_" + hat)
		paint(top, m)
		hold.add_child(top)
	return {node = node, skeleton = sk, material = m, face = parts}


const CODE := "
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back;
uniform vec3 skin;
uniform vec3 dye;
uniform vec3 dye2;
uniform float print_;
instance uniform float blood = 0.0;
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
	if (kind == 1) { c *= pow(pow(skin, vec3(2.2)) * 0.70, vec3(0.4545)); ROUGHNESS = 0.55; SPECULAR = 0.4; BACKLIGHT = lit(skin) * vec3(0.3, 0.1, 0.06); }
	else if (kind == 2 || kind == 3) {
		float ply = folds(UV);
		c = mix(vec3(1.0), c, 0.8);
		c *= kind == 2 ? dye : dye2;
		c *= 0.80 + 0.30 * ply;
		vec2 w = UV * vec2(1500.0, 1500.0);
		float near = smoothstep(1.6, 0.8, length(VERTEX));
		c *= 1.0 - near * 0.12 * (0.5 + 0.5 * sin(w.x)) * (0.5 + 0.5 * sin(w.y));
		c *= 0.95 + 0.10 * noise(UV * vec2(9.0, 7.0));
		if (print_ < 0.0) {      // quilting, stitched in diamonds
			vec2 q = abs(fract(vec2(UV.x + UV.y, UV.x - UV.y) * 17.0) - 0.5) * 2.0;
			float puff = sqrt(max(0.0, 1.0 - max(q.x, q.y)));
			ply = ply * 0.45 + puff * 0.42 * step(0.05, far);
			c *= 0.62 + 0.42 * smoothstep(0.0, 0.45, puff);
		}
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
		vec2 r = UV * vec2(115.0, 115.0);
		far = smoothstep(6.0, 2.0, length(VERTEX));
		r.x += 0.5 * mod(floor(r.y), 2.0);
		float ring = abs(length(fract(r) - 0.5) - 0.32);
		float k = mix(0.62, smoothstep(0.22, 0.04, ring), far);
		c *= vec3(0.46, 0.46, 0.49) * (0.30 + 0.95 * k) * (0.86 + 0.28 * noise(UV * vec2(18.0, 9.0)));
		ROUGHNESS = 0.48; METALLIC = 0.55; SPECULAR = 0.6;
	} else if (kind == 5) {
		c *= vec3(0.62, 0.63, 0.66);
		ROUGHNESS = 0.26 + 0.18 * noise(UV * vec2(30.0, 90.0)); METALLIC = 0.8; SPECULAR = 0.7;
	}
	else if (abs(c.g / c.r - 0.80) < 0.03 && abs(c.b / c.r - 0.436) < 0.04) { c = pow(c, vec3(1.1)) * vec3(0.94, 0.90, 0.80); ROUGHNESS = 0.42; METALLIC = 0.85; }
	else { c *= 0.90 + 0.16 * noise(UV * vec2(24.0, 60.0)); }
	if (blood > 0.01 && kind >= 1 && kind <= 4) {
		float soak = noise(UV * vec2(8.0, 7.0)) * 0.55 + noise(UV * vec2(31.0, 13.0)) * 0.30 + noise(UV * vec2(90.0, 70.0)) * 0.15;
		float wet = smoothstep(0.80 - blood * 0.24, 0.92 - blood * 0.24, soak);
		c = mix(c, vec3(0.42, 0.055, 0.045), wet * (kind == 4 ? 0.6 : 0.88));
		ROUGHNESS = mix(ROUGHNESS, 0.45, wet);
	}
	ALBEDO = lit(c * 0.86);
	RIM = kind == 1 || kind > 3 ? 0.0 : 0.10; RIM_TINT = 0.8;
}
"
