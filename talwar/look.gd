class_name Look
## Light, sky and picture quality, in one place. Two renderers: the good one (Vulkan), and an old one for weak computers.
## 0 fast (old renderer), 1 good, 2 best

static var level := 1


## Is the good renderer running?
static func rich() -> bool:
	return RenderingServer.get_current_rendering_method() != "gl_compatibility"


## Shaders here think in screen colours. The good renderer wants light, so they pass through this.
const COLOUR := "
vec3 lit(vec3 c) {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	return c;
#else
	return pow(max(c, vec3(0.0)), vec3(2.2));
#endif
}
"

const SKY := "
shader_type sky;
uniform vec3 top : source_color;
uniform vec3 haze : source_color;
uniform vec3 sun_colour : source_color;
uniform sampler2D clouds : filter_linear_mipmap, repeat_enable;
uniform float cover = 0.5;
float puff(vec2 p) {
	return texture(clouds, p).r * 0.55 + texture(clouds, p * 2.3 + 0.31).r * 0.28 + texture(clouds, p * 5.7 + 0.77).r * 0.17;
}
void sky() {
	vec3 d = EYEDIR;
	float up = max(d.y, 0.0);
	vec3 c = mix(haze, top, 1.0 - pow(1.0 - up, 3.4));
	float near = max(dot(d, LIGHT0_DIRECTION), 0.0);
	c += sun_colour * (pow(near, 6.0) * 0.16 + pow(near, 60.0) * 0.35);
	if (d.y > 0.015) {
		vec2 p = d.xz / (d.y + 0.16) * 0.085;
		float n = puff(p);
		float edge = 1.0 - cover;
		float k = smoothstep(edge, edge + 0.16, n);
		float toward = puff(p + LIGHT0_DIRECTION.xz * 0.012);
		float shade = clamp(0.75 + (n - toward) * 4.0 - (n - edge) * 0.9, 0.35, 1.25);
		vec3 white = mix(haze * 0.72 + top * 0.10, sun_colour * 1.15, clamp(shade, 0.0, 1.0));
		white += sun_colour * pow(near, 12.0) * 0.5 * (1.0 - k * 0.6);
		c = mix(c, white, k * smoothstep(0.015, 0.16, d.y) * 0.92);
	} else {
		c = mix(haze, haze * 0.5, clamp(-d.y * 3.0, 0.0, 1.0));
	}
	c += sun_colour * smoothstep(0.99965, 0.99985, near) * 12.0;
	COLOR = c;
}"


static func sky_material(top: Color, haze: Color, sun: Color, seed_: int, cover := 0.5) -> ShaderMaterial:
	var n := FastNoiseLite.new()
	n.seed = seed_ + 91
	n.frequency = 0.011
	n.fractal_octaves = 5
	var im := n.get_seamless_image(512, 512)
	im.generate_mipmaps()
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = SKY
	m.set_shader_parameter("top", top)
	m.set_shader_parameter("haze", haze)
	m.set_shader_parameter("sun_colour", sun)
	m.set_shader_parameter("clouds", ImageTexture.create_from_image(im))
	m.set_shader_parameter("cover", cover)
	return m


static func light(into: Node3D, L: Dictionary, seed_: int, turn := Vector3(-36, -128, 0), reach := 60.0) -> void:
	var good := rich()
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = turn
	sun.light_color = L.sun
	sun.light_energy = 2.3 if good else 1.0
	sun.light_angular_distance = 0.6 if good and level == 2 else 0.0
	sun.shadow_enabled = true
	sun.shadow_opacity = 1.0 if good else 0.88
	sun.shadow_blur = 1.2
	sun.shadow_bias = 0.04
	sun.shadow_normal_bias = 1.4
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if good else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_blend_splits = good and level == 2
	sun.directional_shadow_max_distance = reach * (1.6 if good else 1.0)
	into.add_child(sun)
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = sky_material(L.sky, L.haze, L.sun, seed_, L.get("cloud", 0.5))
	env.sky.radiance_size = Sky.RADIANCE_SIZE_128
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 1.35 if good else 0.5
	env.tonemap_mode = Environment.TONE_MAPPER_ACES if good else Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.86 if good else 1.0
	env.tonemap_white = 6.0
	env.fog_enabled = true
	env.fog_light_color = (L.haze as Color).darkened(0.06)
	env.fog_density = L.fog * (0.75 if good else 1.0)
	env.fog_sun_scatter = 0.12 if good else 0.0
	env.fog_aerial_perspective = 0.35 if good else 0.0
	env.fog_sky_affect = 0.0
	if good:
		env.ssao_enabled = true
		env.ssao_radius = 0.9
		env.ssao_intensity = 2.4
		env.ssao_light_affect = 0.12
		env.ssil_enabled = level == 2
		env.ssil_intensity = 0.7
		env.glow_enabled = true
		env.glow_intensity = 0.35
		env.glow_bloom = 0.03
		env.glow_hdr_threshold = 1.1
		env.adjustment_enabled = true
		env.adjustment_contrast = 1.04
		env.adjustment_saturation = 1.08
	var we := WorldEnvironment.new()
	we.environment = env
	into.add_child(we)


## Called once, and again when the setting changes.
static func apply(view: Viewport) -> void:
	if not rich():
		return
	view.msaa_3d = Viewport.MSAA_4X if level == 2 else Viewport.MSAA_2X
	view.screen_space_aa = Viewport.SCREEN_SPACE_AA_SMAA
	RenderingServer.directional_shadow_atlas_set_size(8192 if level == 2 else 4096, true)
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH if level == 2 else RenderingServer.SHADOW_QUALITY_SOFT_LOW)
	RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_MEDIUM if level == 2 else RenderingServer.ENV_SSAO_QUALITY_LOW, true, 0.5, 2, 50, 300)


static var _slow := 0.0
static var _fast := 0.0


## Draws at a lower size when the computer can't keep up, and goes back up when it can.
static func keep_pace(view: Viewport, dt: float) -> void:
	if level == 2 or dt <= 0.0:
		return
	_slow = _slow + dt if dt > 1.0 / 42.0 else maxf(_slow - dt * 2.0, 0.0)
	_fast = _fast + dt if dt < 1.0 / 58.0 else 0.0
	if _slow > 1.2 and view.scaling_3d_scale > 0.56:
		view.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if rich() else Viewport.SCALING_3D_MODE_BILINEAR
		view.scaling_3d_scale -= 0.1
		_slow = 0.0
	elif _fast > 12.0 and view.scaling_3d_scale < 0.99:
		view.scaling_3d_scale = minf(view.scaling_3d_scale + 0.1, 1.0)
		_fast = 0.0
