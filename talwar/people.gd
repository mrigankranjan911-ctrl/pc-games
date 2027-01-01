class_name People
## Puts together a person: body, face, headgear and dyes. Everyone shares one shader, so a crowd stays cheap.

## The ready-made faces, in the same numbers as a face you sculpt
const FACES := {
	m1 = {tone = 3, hair = 0, eye = 1, beard = 2}, m2 = {tone = 4, hair = 0, eye = 0, beard = 6}, m3 = {tone = 1, hair = 1, eye = 2, beard = 6}, m4 = {tone = 3, hair = 4, eye = 1, beard = 7, age = 0.9}, m5 = {tone = 7, hair = 0, eye = 0, beard = 1, locks = 3}, m6 = {tone = 0, hair = 2, eye = 4, beard = 2},
	m7 = {tone = 5, hair = 0, eye = 0, beard = 3}, m8 = {tone = 2, hair = 0, eye = 1, beard = 1}, m9 = {tone = 1, hair = 1, eye = 1, beard = 4, age = 0.1}, m10 = {tone = 4, hair = 0, eye = 1, beard = 3, age = 0.35}, m11 = {tone = 2, hair = 0, eye = 1, beard = 5, age = 0.5}, m12 = {tone = 5, hair = 0, eye = 0, beard = 0, locks = 5},
	f1 = {tone = 2, hair = 0, eye = 1, locks = 22, mark = ["kajal", "tikka"]}, f2 = {tone = 4, hair = 0, eye = 0, locks = 24, mark = ["kajal", "bindi"]}, f3 = {tone = 1, hair = 1, eye = 2, locks = 21, mark = ["kajal", "tikka"]}, f4 = {tone = 3, hair = 0, eye = 0, locks = 21, mark = ["kajal", "bindi"]}, f5 = {tone = 2, hair = 4, eye = 1, age = 0.7},
	m13 = {tone = 4, hair = 0, eye = 0, beard = 3, age = 0.15}, m14 = {tone = 5, hair = 0, eye = 0, beard = 5, locks = 1}, m15 = {tone = 2, hair = 1, eye = 1, beard = 6, age = 0.3}, m16 = {tone = 6, hair = 0, eye = 0, beard = 2, locks = 4}, m17 = {tone = 3, hair = 0, eye = 1, beard = 1, locks = 2},
	m18 = {tone = 2, hair = 0, eye = 0, beard = 4, age = 0.15}, m19 = {tone = 3, hair = 0, eye = 1, beard = 3, age = 0.3}, m20 = {tone = 3, hair = 4, eye = 2, beard = 5, age = 0.55}, m21 = {tone = 6, hair = 0, eye = 0, beard = 1, locks = 1}, m22 = {tone = 5, hair = 7, eye = 0, beard = 2, age = 0.95},
	f6 = {tone = 3, hair = 0, eye = 0, locks = 21, mark = ["kajal", "bindi"]}, f7 = {tone = 1, hair = 1, eye = 1, locks = 0, mark = ["kajal"], age = 0.25}, f8 = {tone = 5, hair = 0, eye = 0, locks = 22, mark = ["kajal", "bindi"]}, f9 = {tone = 4, hair = 0, eye = 1, locks = 24, mark = ["kajal", "tikka"]},
	f10 = {tone = 1, hair = 1, eye = 2, locks = 22, mark = ["kajal"], age = 0.1}, f11 = {tone = 2, hair = 0, eye = 0, locks = 25, mark = []}, f12 = {tone = 4, hair = 0, eye = 0, mark = ["bindi"], age = 0.35}, f13 = {tone = 3, hair = 1, eye = 1, locks = 25, mark = ["kajal", "bindi"]}}
## Who can stand in for whom: the same people, another face
const KIN := {m1 = ["m1", "m13", "m17"], m2 = ["m2", "m14", "m19"], m3 = ["m3", "m15"], m4 = ["m4", "m22"], m7 = ["m7", "m16", "m21"], m8 = ["m8", "m17", "m13"], m9 = ["m9", "m18"], m10 = ["m10", "m19", "m14"], m11 = ["m11", "m20"], m12 = ["m12", "m21", "m16"],
	f1 = ["f1", "f6", "f7"], f2 = ["f2", "f8", "f13"], f3 = ["f3", "f10", "f11"], f4 = ["f4", "f9", "f12"]}


static func kin(head: String, n: int) -> String:
	var all: Array = KIN.get(head, [head])
	return all[posmod(n, all.size())]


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
			c = c.lerp(Color(1, 1, 1) * c.get_luminance(), 0.16 + 0.20 * c.s * c.s) * 0.94      # vegetable dyes, and sun
			m.set_shader_parameter(p[0], Vector3(c.r, c.g, c.b))
		m.set_shader_parameter("print_", print_)
		m.set_shader_parameter("weave", load("res://assets/people/cloth.webp"))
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
	var m := cloth(Own.hands(own), Color(look.get("dye", "d8cdb4")), Color(look.get("dye2", "a3301f")), -1.0 if str(look.body).ends_with("padded") and look.get("print", 0.0) >= 0.0 and look.get("print", 0.0) < 2.5 else look.get("print", 0.0))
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
			mi.visibility_range_end = {Lash = 7.0, Eyes = 32.0, Nape = 14.0, Jewel = 12.0, Tikka = 10.0, Gajra = 20.0, NapeLong = 30.0, HairWisp = 9.0, HairPart = 18.0}.get(str(mi.name), 20.0 if str(mi.name).begins_with("Beard") else 0.0)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if str(mi.name) == "Face" or str(mi.name).begins_with("Mane") else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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
		paint(top, m if look.get("hat_dye", "") == "" else cloth(Color.WHITE, Color(look.get("dye", "d8cdb4")), Color(look.hat_dye)))
		hold.add_child(top)
	for w: String in look.get("wear", []):
		put_on(sk, w, str(look.body)[0], m)
	return {node = node, skeleton = sk, material = m, face = parts}


## Hangs boots, bracers and jewels on a body. Each piece is named after the bone it belongs to.
static func put_on(sk: Skeleton3D, what: String, sex: String, m: Material) -> void:
	var all := scene("worn_%s_%s" % [what, sex])
	for mi: MeshInstance3D in all.find_children("*", "MeshInstance3D", true, false):
		var bone := sk.find_bone(str(mi.name))
		if bone < 0:
			continue
		var at := BoneAttachment3D.new()
		at.bone_name = str(mi.name)
		sk.add_child(at)
		mi.owner = null
		mi.get_parent().remove_child(mi)
		at.add_child(mi)
		mi.transform = sk.get_bone_global_rest(bone).affine_inverse()
		mi.material_override = m
		mi.visibility_range_end = 45.0 if what in ["dastana", "giltarm", "boots", "mailboots", "greaves", "fur", "mailglove", "bracer"] else 16.0
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	all.free()


const CODE := "
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back;
uniform vec3 skin;
uniform vec3 dye;
uniform vec3 dye2;
uniform float print_;
instance uniform float blood = 0.0;
instance uniform float wear = 0.0;      // steel: above 0 rust, below 0 the water in a wootz blade
varying float code;
%s
// cloth sheet: red shade, green and alpha normal, blue roughness. 0 cotton, 1 folds, 2 brocade, 3 quilting, 4 mail, 5 velvet, 6 leather, 7 satin
uniform sampler2DArray weave : filter_linear_mipmap_anisotropic, repeat_enable;
vec2 slope(vec4 t) { return t.ag * 2.0 - 1.0; }
void vertex() { code = COLOR.a * 5.0; }
void fragment() {
	int kind = int(round(code));
	vec3 c = pow(COLOR.rgb, vec3(0.4545));
	ROUGHNESS = 0.92;
	METALLIC = 0.0;
	SPECULAR = 0.25;
	vec2 tilt = vec2(0.0);
	if (kind == 1) { c *= pow(pow(skin, vec3(2.2)) * 0.70 * mix(vec3(1.0), vec3(0.78, 0.72, 0.68), smoothstep(0.24, 0.42, pow(skin.g, 2.2))), vec3(0.4545)); ROUGHNESS = 0.55; SPECULAR = 0.4; BACKLIGHT = lit(skin) * vec3(0.3, 0.1, 0.06); }
	else if (kind == 2 || kind == 3) {
		c = mix(vec3(1.0), c, 0.8) * (kind == 2 ? dye : dye2);
		vec4 f = texture(weave, vec3(UV.x * 0.995, UV.y * 0.8, 1.0));
		float layer = 0.0; float size = 4.0; float bite = 0.8;
		if (print_ < -4.5) { layer = 6.0; size = 1.99; bite = 1.6; }
		else if (print_ < -3.5) { layer = 5.0; size = 4.0; bite = 0.8; }
		else if (print_ < -2.5) { layer = 1.0; size = 1.0; bite = 0.0; }
		else if (print_ < -1.5 || print_ > 2.5) { layer = 5.0; size = 2.985; bite = 1.0; }
		else if (print_ < 0.0) { layer = 3.0; size = 2.985; bite = 3.6; }
		else if (print_ > 1.5) { layer = kind == 2 ? 2.0 : 7.0; size = 2.985; bite = 1.0; }
		vec4 t = texture(weave, vec3(UV * size, layer));
		float zari = 0.0;
		if (layer == 2.0) {      // gold flowers in a net of gold stems, drawn small enough to read as cloth
			vec2 q = UV * vec2(18.905, 12.0);
			q.x += 0.5 * mod(floor(q.y), 2.0);
			vec2 e = fract(q) - 0.5;
			float a = atan(e.y, e.x);
			float r = length(e);
			float flower = smoothstep(0.025, -0.025, r - 0.165 - 0.065 * cos(a * 6.0)) * smoothstep(0.03, 0.06, abs(r - 0.10));
			float net = smoothstep(0.055, 0.020, abs(abs(e.x) + 0.055 * sin(e.y * 6.2832) - 0.44 + 0.30 * abs(e.y)));
			float bud = smoothstep(0.06, 0.035, length(vec2(abs(e.x) - 0.24, abs(e.y) - 0.32)));
			zari = max(max(flower, bud), net * 0.75);
			c = mix(c, mix(dye2, vec3(0.86, 0.66, 0.30), 0.55), zari * 0.88);
			t = texture(weave, vec3(UV * 4.0, 7.0));
		}
		c *= (0.45 + 1.1 * f.r) * (0.25 + 1.5 * t.r);
		float glint = 0.0;
		if (kind == 2 && print_ > 0.0 && print_ < 1.5) {
			vec2 q = UV * vec2(25.87, 20.0);
			q.x += 0.5 * mod(floor(q.y), 2.0);
			vec2 e = fract(q) - 0.5;
			e.x += e.y * e.y * 0.5;
			float leaf = smoothstep(0.17, 0.13, length(e * vec2(1.35, 0.85)) + e.y * 0.12);
			float dot_ = smoothstep(0.05, 0.03, length(e - vec2(0.0, -0.33)));
			c = mix(c, mix(dye2, vec3(0.80, 0.66, 0.36), 0.45), max(leaf, dot_) * print_ * 0.85);
		}
		tilt = slope(f) * (print_ < 0.0 ? 0.35 : 0.62) + slope(t) * bite;
		ROUGHNESS = print_ > 1.5 ? 0.62 - 0.18 * zari : 0.90;
		METALLIC = 0.35 * zari;
		SPECULAR = print_ > 1.5 ? 0.45 : 0.22;
		if (kind == 2 && print_ < -1.5 && print_ > -2.5) {      // gilt nails through velvet
			vec2 q = UV * vec2(37.81, 30.0); q.x += 0.5 * mod(floor(q.y), 2.0);
			float r = length((fract(q) - 0.5) * vec2(1.0, 1.25));
			float nail = smoothstep(0.20, 0.15, r);
			c = mix(c, vec3(0.78, 0.60, 0.26) * (1.25 - 2.2 * r), nail);
			METALLIC = nail * 0.7; ROUGHNESS = mix(0.8, 0.35, nail);
		} else if (kind == 2 && print_ < -2.5 && print_ > -3.5) {      // small plates, laced in rows
			vec2 q = UV * vec2(37.81, 25.0); float row = floor(q.y); q.x += 0.5 * mod(row, 2.0);
			vec2 e = fract(q); float gap = smoothstep(0.0, 0.10, e.x) * smoothstep(1.0, 0.90, e.x) * smoothstep(0.0, 0.14, e.y);
			float lace = smoothstep(0.10, 0.06, abs(e.x - 0.5)) * step(0.72, e.y);
			c = mix(vec3(0.10, 0.08, 0.07), vec3(0.60, 0.60, 0.62) * (0.62 + 0.45 * e.y) * (0.6 + 0.8 * f.r), gap);
			c = mix(c, dye2, lace);
			tilt += vec2((e.x - 0.5) * 0.7, (e.y - 0.5) * 0.4) * gap;
			METALLIC = 0.62 * gap * (1.0 - lace); ROUGHNESS = 0.40; SPECULAR = 0.6;
		} else if (kind == 2 && print_ < -3.5 && print_ > -4.5) {      // a tiger's
			float w1 = texture(weave, vec3(UV * vec2(0.995, 0.6), 1.0)).r * 3.0;
			float s = sin(UV.y * 62.0 + w1 * 2.2 + sin(UV.x * 19.0) * 1.8);
			float belly = smoothstep(0.25, 0.75, 0.5 + 0.5 * cos((UV.x + 0.25) * 6.2832));
			c = mix(c, vec3(0.86, 0.80, 0.68), belly * 0.55);
			c = mix(c, vec3(0.07, 0.05, 0.04), smoothstep(0.52, 0.72, s + 0.12 * w1));
		}
	} else if (kind == 4) {
		vec4 t = texture(weave, vec3(UV * 6.0, 4.0));
		vec4 f = texture(weave, vec3(UV.x * 0.995, UV.y * 0.8, 1.0));
		c *= vec3(0.50, 0.50, 0.53) * (0.15 + 1.5 * t.r) * (0.7 + 0.6 * f.r);
		tilt = slope(t) * 1.1 + slope(f) * 0.4;
		ROUGHNESS = 0.44; METALLIC = 0.6; SPECULAR = 0.6;
	} else if (kind == 5) {
		vec4 t = texture(weave, vec3(UV * 1.6 + 0.3, 6.0));
		c *= vec3(0.62, 0.63, 0.66) * (0.55 + 0.9 * t.r);
		ROUGHNESS = 0.18 + 0.45 * t.r * t.r + 0.06; METALLIC = 0.85; SPECULAR = 0.7;
		if (wear > 0.01) {
			float r = smoothstep(0.95 - wear * 0.75, 1.15 - wear * 0.6, texture(weave, vec3(UV * 2.3, 1.0)).r * 0.8 + t.r * 0.6);
			c = mix(c * (1.0 - wear * 0.25), vec3(0.34, 0.17, 0.08) * (0.6 + t.r), r); METALLIC = mix(0.85, 0.1, r); ROUGHNESS = mix(ROUGHNESS, 0.9, max(r, wear * 0.4));
		} else if (wear < -0.01) {
			float w1 = texture(weave, vec3(UV * 1.3, 1.0)).r + texture(weave, vec3(UV * 3.1, 6.0)).r * 0.6;
			float water = 0.5 + 0.5 * sin(w1 * 44.0 + UV.y * 150.0);
			c *= mix(1.0, 0.66 + 0.55 * water, -wear); ROUGHNESS = 0.20;
		}
	}
	else if (abs(c.g / c.r - 0.80) < 0.03 && abs(c.b / c.r - 0.436) < 0.04) { c = pow(c, vec3(1.1)) * vec3(0.94, 0.90, 0.80); ROUGHNESS = 0.42; METALLIC = 0.85; }
	else { vec4 t = texture(weave, vec3(UV * 3.0, 6.0)); c *= 0.4 + 1.2 * t.r; tilt = slope(t) * 0.8; ROUGHNESS = 0.62; SPECULAR = 0.35; }
	if (blood > 0.01 && kind >= 1 && kind <= 4) {
		float soak = (texture(weave, vec3(UV * vec2(1.3, 1.1) + 0.37, 4.0), 4.0).r - 0.5) * 1.3 + texture(weave, vec3(UV * 1.7, 1.0)).r * 0.5 + 0.25;
		float wet = smoothstep(0.80 - blood * 0.24, 0.92 - blood * 0.24, soak);
		c = mix(c, vec3(0.42, 0.055, 0.045), wet * (kind == 4 ? 0.6 : 0.88));
		ROUGHNESS = mix(ROUGHNESS, 0.45, wet);
	}
	if (dot(tilt, tilt) > 0.0004) {      // the meshes carry no tangents, so the slope is worked out on the spot
		vec3 dx = dFdx(VERTEX); vec3 dy = dFdy(VERTEX); vec2 ux = dFdx(UV); vec2 uy = dFdy(UV);
		vec3 px = cross(dy, NORMAL); vec3 py = cross(NORMAL, dx);
		vec3 T = px * ux.x + py * uy.x; vec3 B = px * ux.y + py * uy.y;
		float k = inversesqrt(max(max(dot(T, T), dot(B, B)), 1e-20));
		NORMAL = normalize(NORMAL + (T * tilt.x - B * tilt.y) * k * (FRONT_FACING ? 1.0 : -1.0));
	}
	ALBEDO = lit(c * 0.86);
	RIM = kind == 1 || kind > 3 ? 0.0 : 0.10; RIM_TINT = 0.8;
}
"
