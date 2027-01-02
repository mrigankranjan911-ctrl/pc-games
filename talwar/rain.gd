class_name Rain
extends MultiMeshInstance3D
## Monsoon: streaks around the eye, and a sky to go with them.

const MANY := 420
var paint := ShaderMaterial.new()
var now := 0.0


func _init() -> void:
	paint.shader = Shader.new()
	paint.shader.code = "shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, unshaded;
uniform float now = 0.0;
void vertex() {
	vec3 box = vec3(18.0, 11.0, 18.0);
	vec3 p = MODEL_MATRIX[3].xyz + vec3(1.6, -13.0 - 4.0 * INSTANCE_CUSTOM.x, 0.8) * now;
	p = CAMERA_POSITION_WORLD + mod(p - CAMERA_POSITION_WORLD, box) - box * 0.5;
	vec3 down = normalize(vec3(0.11, -1.0, 0.055));
	vec3 side = normalize(cross(down, p - CAMERA_POSITION_WORLD));
	vec3 w = p + side * VERTEX.x + down * VERTEX.y;
	VERTEX = w - MODEL_MATRIX[3].xyz;
}
void fragment() {
	ALBEDO = vec3(0.80, 0.84, 0.88);
	ALPHA = 0.26 * (1.0 - abs(UV.x * 2.0 - 1.0)) * smoothstep(2.0, 5.0, -VERTEX.z);
}"
	var q := QuadMesh.new()
	q.size = Vector2(0.014, 0.75)
	q.material = paint
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = q
	multimesh.instance_count = MANY
	var rng := RandomNumberGenerator.new()
	for i in MANY:
		multimesh.set_instance_transform(i, Transform3D(Basis(), Vector3(rng.randf() * 18.0, rng.randf() * 11.0, rng.randf() * 18.0)))
		multimesh.set_instance_custom_data(i, Color(rng.randf(), 0, 0))
	custom_aabb = AABB(Vector3(-400, -50, -400), Vector3(800, 200, 800))
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _process(dt: float) -> void:
	now = fmod(now + dt, 600.0)
	paint.set_shader_parameter("now", now)
