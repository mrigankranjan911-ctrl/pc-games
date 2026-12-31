class_name Crowd
## People in the street. The graphics card moves them, from a picture of every movement (tools/bake_crowd.gd),
## so sixty people cost the processor almost nothing.

const WIDE := 195.0
const HEAD := 54
const HIP := 1
static var clips := {}          ## sex -> clip -> [first row, rows, rows a second]
static var tall := {}
static var pics := {}
static var shaders := {}
static var twins := {}          ## an ordinary material -> the same one for a crowd
static var stiff := {}          ## hats and swords, tied to one bone
static var now := 0.0


static func ready() -> void:
	if not clips.is_empty():
		return
	for sex in ["m", "f"]:
		pics[sex] = load("res://assets/people/crowd_%s.res" % sex)
		tall[sex] = float(pics[sex].get_height())
		clips[sex] = {}
		for l in FileAccess.get_file_as_string("res://data/crowd_%s.txt" % sex).split("\n", false):
			if not l.begins_with("#"):
				var f := l.split("|")
				clips[sex][f[0]] = [float(f[1]), float(f[2]), float(f[2]) / float(f[3])]


static func tick(dt: float) -> void:
	now += dt
	RenderingServer.global_shader_parameter_set("crowd_now", now)


static func knows(clip: String) -> bool:
	ready()
	return clips.m.has(clip)


## Forget the last town's people.
static func clear() -> void:
	twins.clear()
	now = 0.0


## The meshes of a person, without bones of their own. look: what People.make takes.
static func make(look: Dictionary, sword: bool) -> Node3D:
	ready()
	var made := People.make(look)
	var sk: Skeleton3D = made.skeleton
	var sex: String = "f" if str(look.body).begins_with("f_") else "m"
	var out := Node3D.new()
	for mi: MeshInstance3D in made.node.find_children("*", "MeshInstance3D", true, false):
		if not mi.visible:
			continue
		if mi.skin == null:
			var top := Transform3D(Basis.IDENTITY, People.TOP_M if sex == "m" else People.TOP_F)
			var n: Node = mi
			var t := Transform3D.IDENTITY
			while n != null and not n.get_parent() is BoneAttachment3D:      # up to the hat's own holder
				t = (n as Node3D).transform * t
				n = n.get_parent()
			_add(out, _tied("hat %s %s %s" % [look.get("hat", ""), sex, mi.name], mi.mesh, top * t, HEAD), mi, sex)
		else:
			_add(out, mi.mesh, mi, sex)
	if sword:
		var s := People.scene("arm_talwar")
		var rest := sk.get_bone_global_rest(sk.find_bone("pelvis")).origin
		for mi: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false):
			mi.material_override = made.material
			_add(out, _tied("sword %s %s" % [sex, mi.name], mi.mesh, Transform3D(Basis.from_euler(Vector3(-2.2, 0, 0.12)), rest + Vector3(0.20, 0.06, 0.06)) * mi.transform, HIP), mi, sex)
		s.free()
	made.node.free()
	return out


static func _add(to: Node3D, mesh: Mesh, like: MeshInstance3D, sex: String) -> void:
	var n := MeshInstance3D.new()
	n.name = like.name
	n.mesh = mesh
	n.material_override = twin(like.material_override, sex)
	n.visibility_range_end = like.visibility_range_end if str(like.name) != "Eyes" else 26.0
	n.cast_shadow = like.cast_shadow
	n.extra_cull_margin = 0.8
	to.add_child(n)


static func _tied(key: String, mesh: Mesh, t: Transform3D, bone: int) -> ArrayMesh:
	if stiff.has(key):
		return stiff[key]
	var am := ArrayMesh.new()
	for i in mesh.get_surface_count():
		var a := mesh.surface_get_arrays(i)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var b := PackedInt32Array()
		var w := PackedFloat32Array()
		b.resize(v.size() * 4)
		w.resize(v.size() * 4)
		for k in v.size():
			v[k] = t * v[k]
			n[k] = (t.basis * n[k]).normalized()
			b[k * 4] = bone
			w[k * 4] = 1.0
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_TANGENT] = null
		a[Mesh.ARRAY_BONES] = b
		a[Mesh.ARRAY_WEIGHTS] = w
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	stiff[key] = am
	return am


static func twin(m: ShaderMaterial, sex: String) -> ShaderMaterial:
	var key := [m, sex]
	if not twins.has(key):
		if not shaders.has(m.shader):
			var s := Shader.new()
			var code := m.shader.code
			var at := code.find("void vertex() {")
			if at < 0:
				at = code.find("void fragment()")
				s.code = code.substr(0, at) + HEAD_CODE + "void vertex() {" + MOVE + "}\n" + code.substr(at)
			else:
				s.code = code.substr(0, at) + HEAD_CODE + "void vertex() {" + MOVE + code.substr(at + 15)
			shaders[m.shader] = s
		var t: ShaderMaterial = m.duplicate()
		t.shader = shaders[m.shader]
		t.set_shader_parameter("moves", pics[sex])
		t.set_shader_parameter("moves_tall", tall[sex])
		twins[key] = t
	return twins[key]


const HEAD_CODE := "
global uniform float crowd_now;
uniform sampler2D moves : filter_linear, repeat_disable;
uniform float moves_tall;
instance uniform vec4 clip_a;      // first row, rows, rows a second, where it began
instance uniform vec4 clip_b;      // what they were doing before
instance uniform float since;
void crowd_rows(uvec4 at, vec4 by, float row, inout vec4 a, inout vec4 b, inout vec4 c, float much) {
	float v = (row + 0.5) / moves_tall;
	for (int i = 0; i < 4; i++) {
		if (by[i] > 0.004) {
			float x = float(at[i]) * 3.0;
			a += textureLod(moves, vec2((x + 0.5) / 195.0, v), 0.0) * by[i] * much;
			b += textureLod(moves, vec2((x + 1.5) / 195.0, v), 0.0) * by[i] * much;
			c += textureLod(moves, vec2((x + 2.5) / 195.0, v), 0.0) * by[i] * much;
		}
	}
}
"
const MOVE := "
	{
		vec4 a = vec4(0.0); vec4 b = vec4(0.0); vec4 c = vec4(0.0);
		vec4 by = BONE_WEIGHTS / max(BONE_WEIGHTS.x + BONE_WEIGHTS.y + BONE_WEIGHTS.z + BONE_WEIGHTS.w, 0.001);
		float k = smoothstep(0.0, 0.28, crowd_now - since);
		crowd_rows(BONE_INDICES, by, clip_a.x + mod(crowd_now * clip_a.z + clip_a.w, max(clip_a.y, 1.0)), a, b, c, k);
		if (k < 1.0) crowd_rows(BONE_INDICES, by, clip_b.x + mod(crowd_now * clip_b.z + clip_b.w, max(clip_b.y, 1.0)), a, b, c, 1.0 - k);
		vec4 v = vec4(VERTEX, 1.0);
		VERTEX = vec3(dot(a, v), dot(b, v), dot(c, v));
		NORMAL = normalize(vec3(dot(a.xyz, NORMAL), dot(b.xyz, NORMAL), dot(c.xyz, NORMAL)));
		TANGENT = vec3(dot(a.xyz, TANGENT), dot(b.xyz, TANGENT), dot(c.xyz, TANGENT));
	}
"
