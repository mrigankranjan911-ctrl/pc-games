class_name Smoke
extends MultiMeshInstance3D
## Powder smoke and the flash before it. Each puff is set off once, and the graphics card does the rest, so a volley costs next to nothing.

const MANY := 110
var at := 0
var now := 0.0
var paint := ShaderMaterial.new()
var dies := {}
var tidy := 0.0
var wind := Vector3(0.5, 0.0, 0.25)


func _init() -> void:
	paint.shader = Shader.new()
	paint.shader.code = "shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, unshaded;
uniform float now = 0.0;
uniform vec3 wind = vec3(0.5, 0.0, 0.25);
uniform vec3 tint : source_color = vec3(0.86, 0.84, 0.80);
varying float age;
varying float seed;
varying float flash;
void vertex() {
	float born = INSTANCE_CUSTOM.x;
	float life = INSTANCE_CUSTOM.y;
	seed = INSTANCE_CUSTOM.w;
	flash = step(life, 0.2);
	float t = mod(now - born + 64.0, 64.0);      // counted round and round, so the numbers stay small
	if (t > 50.0) { t = 0.0; life = -1.0; }
	age = life < 0.0 ? 1.0 : clamp(t / life, 0.0, 1.0);
	float big = INSTANCE_CUSTOM.z * (flash > 0.5 ? 1.0 - age * 0.4 : 0.25 + 1.6 * sqrt(age));
	vec3 push = COLOR.xyz * 24.0 - 12.0;
	vec3 mid = MODEL_MATRIX[3].xyz + push * (1.0 - exp(-t * 3.0)) / 3.0 + wind * t + vec3(0.0, 0.10 * t, 0.0);
	if (age >= 1.0) { big = 0.0; }
	float a = seed * 6.28 + t * (seed - 0.5) * 0.5;
	vec2 p = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * VERTEX.xy * big;
	vec3 w = mid + INV_VIEW_MATRIX[0].xyz * p.x + INV_VIEW_MATRIX[1].xyz * p.y;
	VERTEX = w - MODEL_MATRIX[3].xyz;
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float lump = 0.5 + 0.5 * sin(p.x * 5.0 + seed * 37.0) * sin(p.y * 6.0 + seed * 71.0 + p.x * 2.5);
	float body = smoothstep(1.0, 0.15, r + 0.34 * lump);
	if (flash > 0.5) {
		float star = pow(max(0.0, 1.0 - r), 1.5) * (0.6 + 0.6 * abs(sin(atan(p.y, p.x) * 3.0 + seed * 9.0)));
		ALBEDO = mix(vec3(1.0, 0.55, 0.15), vec3(1.0, 0.95, 0.75), star) * 2.2;
		ALPHA = clamp(star * 2.0, 0.0, 1.0) * (1.0 - age);
	} else {
		ALBEDO = tint * (0.80 + 0.22 * lump - 0.12 * p.y);
		ALPHA = body * 0.62 * pow(1.0 - age, 1.4) * smoothstep(0.35, 2.2, -VERTEX.z);
	}
}"
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	q.material = paint
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.use_colors = true
	multimesh.mesh = q
	multimesh.instance_count = MANY
	for i in MANY:
		multimesh.set_instance_custom_data(i, Color(0.0, -1.0, 0.0, 0.0))
	custom_aabb = AABB(Vector3(-200, -20, -200), Vector3(400, 80, 400))
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	paint.set_shader_parameter("wind", wind)


func _one(where: Vector3, push: Vector3, size: float, life: float, wait := 0.0) -> void:
	multimesh.set_instance_transform(at, Transform3D(Basis(), where))
	multimesh.set_instance_color(at, Color((push.x + 12.0) / 24.0, (push.y + 12.0) / 24.0, (push.z + 12.0) / 24.0))
	multimesh.set_instance_custom_data(at, Color(fmod(now + wait, 64.0), life, size, randf()))
	dies[at] = now + wait + life
	at = (at + 1) % MANY


func shot(muzzle: Vector3, way: Vector3, breech: Vector3, small := false) -> void:
	_one(muzzle + way * 0.15, way, 0.55 if small else 0.8, 0.09)
	_one(muzzle + way * 0.3, way * 5.5 + Vector3(0, 0.4, 0), 1.1 if small else 1.5, 3.6)
	if not Look.thin:
		_one(muzzle + way * 0.9, way * 8.0 + Vector3(0, 0.3, 0), 1.0 if small else 1.4, 2.8)
	_one(breech + Vector3(0, 0.08, 0), Vector3(0, 1.6, 0), 0.45, 1.3)      # the pan


func cannon(muzzle: Vector3, way: Vector3) -> void:
	_one(muzzle + way * 0.5, way, 2.8, 0.13)
	for i in (4 if Look.thin else 8):
		_one(muzzle + way * (0.4 + i * 0.35), way * (3.0 + i * 1.1) + Vector3(randf_range(-1, 1), randf_range(0.2, 1.1), randf_range(-1, 1)), 2.6 + randf() * 1.2, 5.0 + randf() * 2.5)


## Where a ball meets the ground.
func dust(where: Vector3, big := false) -> void:
	_one(where, Vector3(0, 2.6 if big else 1.2, 0), 2.4 if big else 0.6, 1.6 if big else 0.9)


func fizz(pan: Vector3) -> void:
	_one(pan, Vector3(0, 1.2, 0), 0.4, 1.0)


func _process(dt: float) -> void:
	now += dt
	paint.set_shader_parameter("now", fmod(now, 64.0))
	tidy += dt
	if tidy > 2.0:
		tidy = 0.0
		for i in dies.keys():
			if dies[i] < now:
				multimesh.set_instance_custom_data(i, Color(0, -1.0, 0, 0))
				dies.erase(i)
