class_name Hits
extends Node3D
## What a blow looks like: blood from soft places, sparks off steel, dust, and stains on the ground.
## The bursts are made once and used again, so a crowded fight doesn't stutter.

const KINDS := {
	blood = {colour = Color(0.40, 0.02, 0.015), n = 40, speed = 3.8, size = 0.014, life = 0.60, spread = 32.0, glow = false},
	drops = {colour = Color(0.40, 0.02, 0.015), n = 14, speed = 2.4, size = 0.011, life = 0.45, spread = 45.0, glow = false},
	sparks = {colour = Color(1.0, 0.78, 0.34), n = 20, speed = 5.2, size = 0.009, life = 0.32, spread = 55.0, glow = true},
	flash = {colour = Color(1.0, 0.86, 0.50), n = 34, speed = 7.0, size = 0.011, life = 0.36, spread = 80.0, glow = true},
	dust = {colour = Color(0.72, 0.62, 0.47), n = 14, speed = 1.9, size = 0.035, life = 0.50, spread = 60.0, glow = false},
	chips = {colour = Color(0.45, 0.30, 0.18), n = 24, speed = 4.0, size = 0.05, life = 0.7, spread = 80.0, glow = false},
}
const EACH := 6
const STAINS := 70

var pool := {}
var turn := {}
var stains := MultiMesh.new()
var stain_at := 0


func _ready() -> void:
	for k: String in KINDS:
		pool[k] = []
		turn[k] = 0
		var K: Dictionary = KINDS[k]
		var m := SphereMesh.new()
		m.radius = K.size
		m.height = K.size * (7.0 if k in ["blood", "drops", "sparks", "flash"] else 2.0)      # streaks along the way they fly
		m.radial_segments = 5
		m.rings = 2
		var mat := StandardMaterial3D.new()
		mat.albedo_color = K.colour
		mat.roughness = 0.35 if k in ["blood", "drops"] else 1.0
		if K.glow or k in ["blood", "drops"]:
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.material = mat
		var shrink := Curve.new()
		shrink.add_point(Vector2(0, 1))
		shrink.add_point(Vector2(0.6, 0.8))
		shrink.add_point(Vector2(1, 0.1))
		for i in EACH:
			var p := CPUParticles3D.new()
			p.emitting = false
			p.one_shot = true
			p.explosiveness = 0.95
			p.amount = K.n
			p.lifetime = K.life
			p.spread = K.spread
			p.initial_velocity_min = K.speed * 0.3
			p.initial_velocity_max = K.speed
			p.gravity = Vector3(0, -9.0 if k != "dust" else -1.5, 0)
			p.scale_amount_min = 0.5
			p.scale_amount_max = 1.5
			p.scale_amount_curve = shrink
			p.particle_flag_align_y = m.height > m.radius * 3.0
			p.mesh = m
			p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(p)
			pool[k].append(p)
	var q := PlaneMesh.new()
	q.size = Vector2.ONE
	var paint := ShaderMaterial.new()
	paint.shader = Shader.new()
	paint.shader.code = "shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
varying float s;
void vertex() { s = INSTANCE_CUSTOM.x; }
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float a = atan(p.y, p.x);
	float edge = 0.50 + 0.17 * sin(a * 3.0 + s * 40.0) + 0.12 * sin(a * 7.0 + s * 90.0) + 0.08 * sin(a * 13.0 + s * 17.0);
	ALBEDO = vec3(0.115, 0.010, 0.008);
	ROUGHNESS = 0.55;
	ALPHA = smoothstep(edge, edge - 0.14, length(p)) * 0.82;
}"
	q.material = paint
	stains.transform_format = MultiMesh.TRANSFORM_3D
	stains.use_custom_data = true
	stains.mesh = q
	stains.instance_count = STAINS
	for i in STAINS:
		stains.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(0, -50, 0)))
	var n := MultiMeshInstance3D.new()
	n.multimesh = stains
	n.custom_aabb = AABB(Vector3(-300, -60, -300), Vector3(600, 160, 600))
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)


func burst(kind: String, at: Vector3, way: Vector3) -> void:
	var i: int = turn[kind]
	turn[kind] = (i + 1) % EACH
	var p: CPUParticles3D = pool[kind][i]
	p.position = at
	p.direction = way.normalized() if way.length() > 0.01 else Vector3.UP
	p.restart()


## A stain on the ground, laid along the slope.
func stain(at: Vector3, wide: float, field: Field) -> void:
	var h := func(x: float, z: float) -> Vector3: return Vector3(x, field.height(x, z), z)
	var here: Vector3 = h.call(at.x, at.z)
	var a: Vector3 = (h.call(at.x + 0.3, at.z) - here).normalized()
	var b: Vector3 = (h.call(at.x, at.z + 0.3) - here).normalized()
	var up := b.cross(a).normalized()
	a = a.rotated(up, randf() * TAU)
	stains.set_instance_transform(stain_at, Transform3D(Basis(a * wide, up, a.cross(up) * wide), here + up * (0.025 + 0.0004 * stain_at)))
	stains.set_instance_custom_data(stain_at, Color(randf(), 0, 0))
	stain_at = (stain_at + 1) % STAINS
