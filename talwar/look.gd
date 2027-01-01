class_name Look
## Light, sky and picture quality, in one place. Two renderers: the good one (Vulkan), and an old one for weak computers.
## 0 fast (old renderer), 1 automatic, 2 best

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
	m.shader = shader(SKY)
	m.set_shader_parameter("top", top)
	m.set_shader_parameter("haze", haze)
	m.set_shader_parameter("sun_colour", sun)
	m.set_shader_parameter("clouds", ImageTexture.create_from_image(im))
	m.set_shader_parameter("cover", cover)
	return m


static var made: Dictionary = {}

## One shader for each piece of code, however many times it's asked for. Otherwise the graphics card starts over in every town.
static func shader(code: String) -> Shader:
	var full := code.replace("%s", COLOUR)
	if not made.has(full):
		var s := Shader.new()
		s.code = full
		made[full] = s
	return made[full]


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
	sun.set_meta("reach", sun.directional_shadow_max_distance)
	lamp = sun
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
		env.adjustment_saturation = 0.94
	var we := WorldEnvironment.new()
	we.environment = env
	air = env
	into.add_child(we)


## What each step down gives up, the least missed first. On "Automatic" the game picks the step by watching its own speed.
## scale = size it's drawn at, ssao = soft shading in corners, msaa = smooth edges, splits/reach/map = how fine the shadows are and how far they go, detail = how soon far things get simpler
const STEPS := [
	{scale = 1.0, ssao = true, msaa = true, glow = true, splits = 4, reach = 96.0, map = 4096, soft = true, grass = 1.0, detail = 1.0},
	{scale = 1.0, ssao = false, msaa = true, glow = true, splits = 4, reach = 80.0, map = 4096, soft = false, grass = 1.0, detail = 1.5},
	{scale = 1.0, ssao = false, msaa = false, glow = true, splits = 2, reach = 48.0, map = 2048, soft = false, grass = 0.8, detail = 2.5},
	{scale = 0.82, ssao = false, msaa = false, glow = false, splits = 2, reach = 42.0, map = 2048, soft = false, grass = 0.6, detail = 3.0},
	{scale = 0.67, ssao = false, msaa = false, glow = false, splits = 2, reach = 32.0, map = 2048, soft = false, grass = 0.4, detail = 4.0},
	{scale = 0.55, ssao = false, msaa = false, glow = false, splits = 1, reach = 22.0, map = 1024, soft = false, grass = 0.25, detail = 5.0},
]
static var step := 0
static var best_step := 0           ## it has already failed to keep up with anything finer than this
static var thin := false            ## the processor is what's slow, so far men move in fewer frames
static var hold := false            ## tests: stay on this step
static var gpu_ms := 0.0
static var frame_ms := 0.0
static var lamp: DirectionalLight3D
static var air: Environment
static var blades: MultiMesh


## Laptops without a graphics card of their own start lower down.
static func first_step() -> int:
	return 3 if RenderingServer.get_video_adapter_type() in [RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU, RenderingDevice.DEVICE_TYPE_CPU] else 0


## Called when a scene opens, when the setting changes, and when the game changes step.
static func apply(view: Viewport) -> void:
	var S: Dictionary = STEPS[0 if level == 2 else step]
	var tall := maxf(view.get_visible_rect().size.y, 1.0)
	if view is Window:
		tall = maxf(view.size.y, 1.0)
	view.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	view.scaling_3d_scale = 1.0 if level == 2 else S.scale * minf(1.0, 1080.0 / tall)      # a 4K screen needn't mean 4K work
	view.mesh_lod_threshold = S.detail
	if rich():
		view.msaa_3d = Viewport.MSAA_4X if level == 2 else (Viewport.MSAA_2X if S.msaa else Viewport.MSAA_DISABLED)
		view.screen_space_aa = Viewport.SCREEN_SPACE_AA_SMAA if S.msaa else Viewport.SCREEN_SPACE_AA_FXAA
		RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_MEDIUM if level == 2 else RenderingServer.ENV_SSAO_QUALITY_LOW, true, 0.5, 2, 50, 300)
	else:
		view.msaa_3d = Viewport.MSAA_2X if step == 0 else Viewport.MSAA_DISABLED
	RenderingServer.directional_shadow_atlas_set_size(8192 if level == 2 else S.map, true)
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH if level == 2 else (RenderingServer.SHADOW_QUALITY_SOFT_LOW if S.soft else RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW))
	if is_instance_valid(lamp):
		var splits: int = S.splits if rich() else mini(S.splits, 2)
		lamp.directional_shadow_mode = {4: DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS, 2: DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS, 1: DirectionalLight3D.SHADOW_ORTHOGONAL}[splits]
		lamp.directional_shadow_max_distance = minf(lamp.get_meta("reach"), S.reach) if level < 2 else lamp.get_meta("reach")
	if is_instance_valid(air) and rich():
		air.ssao_enabled = S.ssao
		air.glow_enabled = S.glow
	if is_instance_valid(blades):
		blades.visible_instance_count = int(blades.instance_count * S.grass)
	RenderingServer.viewport_set_measure_render_time(view.get_viewport_rid(), true)


static var _then := 0
static var _wait := 0.0
static var _sum := 0.0
static var _n := 0
static var _easy := 0.0
static var _gpu := 0.0


static func opened() -> void:      # loading isn't slowness
	_wait = 1.2
	_sum = 0.0
	_gpu = 0.0
	_n = 0
	_easy = 0.0


## Watches the time each picture takes. Too slow: a step down, or two. Easy for a while: a step up, but never back to one that failed.
static func keep_pace(view: Viewport) -> void:
	var now := Time.get_ticks_usec()
	var dt := (now - _then) / 1000000.0
	_then = now
	if dt > 0.5 or level == 2 or hold:
		return
	judge(view, dt, RenderingServer.viewport_get_measured_render_time_gpu(view.get_viewport_rid()))


static func judge(view: Viewport, dt: float, gpu: float) -> void:
	_wait -= dt
	if _wait > 0.0:
		return
	_sum += dt
	_n += 1
	_gpu += gpu
	if _sum < 0.6:
		return
	var took := _sum / _n
	gpu_ms = _gpu / _n
	_gpu = 0.0
	frame_ms = took * 1000.0
	_easy = _easy + _sum if took < 1.0 / 56.0 and (gpu_ms <= 0.0 or gpu_ms < 8.0) else 0.0
	_sum = 0.0
	_n = 0
	if took > 1.0 / 48.0:
		if not thin and gpu_ms > 0.5 and gpu_ms < took * 1000.0 * 0.45:      # the picture was ready in good time, so it's the processor
			thin = true
			_wait = 0.6
			return
		if step >= STEPS.size() - 1:
			return
		best_step = maxi(best_step, step + 1)
		step = mini(step + (2 if took > 1.0 / 30.0 else 1), STEPS.size() - 1)
		_wait = 0.5
		apply(view)
	elif _easy > 8.0 and step > best_step:
		step -= 1
		_easy = 0.0
		_wait = 0.5
		apply(view)
