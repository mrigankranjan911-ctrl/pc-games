class_name Field
extends Node3D
## The battleground: dry plain, scrub, trees, low hills and evening light.

func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1526
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-32, -128, 0)
	sun.light_color = Color(1.0, 0.86, 0.66)
	sun.light_energy = 1.0
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 42.0
	add_child(sun)
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.28, 0.46, 0.68)
	sky_mat.sky_horizon_color = Color(0.93, 0.78, 0.60)
	sky_mat.ground_horizon_color = Color(0.80, 0.66, 0.50)
	sky_mat.ground_bottom_color = Color(0.45, 0.36, 0.27)
	sky_mat.sky_curve = 0.12
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = sky_mat
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.42
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color(0.87, 0.74, 0.58)
	env.fog_density = 0.0022
	env.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(500, 500)
	ground.mesh = plane
	var gm := StandardMaterial3D.new()
	gm.albedo_texture = _dirt()
	gm.uv1_scale = Vector3(60, 60, 60)
	gm.roughness = 1.0
	gm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	ground.material_override = gm
	add_child(ground)

	_scatter(_tuft(), 1500, 4.0, 75.0, 0.6, 1.5, rng)
	_scatter(_rock(), 90, 30.0, 95.0, 0.4, 1.8, rng)
	for i in 34:
		_tree(rng)
	var hill := StandardMaterial3D.new()
	hill.albedo_color = Color(0.36, 0.28, 0.20)
	hill.roughness = 1.0
	for i in 22:
		var a := TAU * i / 22.0 + rng.randf_range(-0.1, 0.1)
		var h := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radial_segments = 14
		s.rings = 7
		h.mesh = s
		h.material_override = hill
		h.scale = Vector3(rng.randf_range(50, 90), rng.randf_range(14, 40), rng.randf_range(40, 70))
		h.position = Vector3(cos(a) * 205, -3, sin(a) * 205)
		add_child(h)
	for team in 2:
		for i in 5:
			_banner(Vector3((i - 2) * 9.0, 0, (-27.0 if team == 0 else 27.0)), FighterView.COLOURS[team])


func _dirt() -> ImageTexture:
	var n := FastNoiseLite.new()
	n.seed = 4
	n.frequency = 0.012
	n.fractal_octaves = 5
	var fine := FastNoiseLite.new()
	fine.seed = 9
	fine.frequency = 0.25
	var im := Image.create(256, 256, true, Image.FORMAT_RGB8)
	for y in 256:
		for x in 256:
			# Fold the noise so the tile has no seams.
			var u := absf(x - 128.0)
			var v := absf(y - 128.0)
			var k := clampf(0.5 + n.get_noise_2d(u, v) * 0.9 + fine.get_noise_2d(x, y) * 0.13, 0.0, 1.0)
			im.set_pixel(x, y, Color(0.25, 0.18, 0.11).lerp(Color(0.46, 0.35, 0.22), k).lerp(Color(0.24, 0.25, 0.10), clampf(0.42 - k, 0.0, 1.0) * 1.4))
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)


func _tuft() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 7:
		var a := TAU * i / 7.0
		var out := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-out.z, 0, out.x) * 0.014
		var base := out * 0.04
		st.set_normal(Vector3.UP)
		st.set_color(Color(0.38, 0.34, 0.15))
		st.add_vertex(base - side)
		st.add_vertex(base + side)
		st.set_color(Color(0.74, 0.64, 0.34))
		st.add_vertex(base + out * 0.12 + Vector3(0, 0.24 + 0.08 * (i % 3), 0))
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 1.0
	st.set_material(m)
	return st.commit()


func _rock() -> Mesh:
	var s := SphereMesh.new()
	s.radial_segments = 7
	s.rings = 4
	s.radius = 0.5
	s.height = 0.7
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.50, 0.42, 0.34)
	m.roughness = 1.0
	s.material = m
	return s


func _scatter(mesh: Mesh, n: int, from: float, to: float, small: float, big: float, rng: RandomNumberGenerator) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = n
	for i in n:
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf_range(from * from, to * to))
		var s := rng.randf_range(small, big)
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s, s)), Vector3(cos(a) * r, 0, sin(a) * r)))
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


func _tree(rng: RandomNumberGenerator) -> void:
	var a := rng.randf() * TAU
	var r := rng.randf_range(66, 110)
	var root := Node3D.new()
	root.position = Vector3(cos(a) * r, 0, sin(a) * r)
	root.scale = Vector3.ONE * rng.randf_range(0.8, 1.5)
	add_child(root)
	var bark := StandardMaterial3D.new()
	bark.albedo_color = Color(0.30, 0.21, 0.14)
	var leaf := StandardMaterial3D.new()
	leaf.albedo_color = Color(0.12, 0.19, 0.06).lerp(Color(0.22, 0.24, 0.09), rng.randf())
	leaf.roughness = 1.0
	var trunk := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.16
	c.bottom_radius = 0.32
	c.height = 3.4
	c.radial_segments = 7
	trunk.mesh = c
	trunk.position.y = 1.7
	trunk.material_override = bark
	root.add_child(trunk)
	for i in 6:
		var b := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radial_segments = 9
		s.rings = 5
		b.mesh = s
		b.material_override = leaf
		b.scale = Vector3(rng.randf_range(2.2, 3.6), rng.randf_range(1.3, 2.0), rng.randf_range(2.2, 3.6))
		b.position = Vector3(rng.randf_range(-1.6, 1.6), rng.randf_range(3.4, 4.8), rng.randf_range(-1.6, 1.6))
		root.add_child(b)


func _banner(at: Vector3, colour: Color) -> void:
	var pole := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.03
	c.bottom_radius = 0.04
	c.height = 5.0
	pole.mesh = c
	pole.position = at + Vector3(0, 2.5, 0)
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.32, 0.22, 0.13)
	pole.material_override = wood
	add_child(pole)
	var flag := MeshInstance3D.new()
	var p := PrismMesh.new()
	p.size = Vector3(1.3, 1.8, 0.03)
	p.left_to_right = 0.5
	flag.mesh = p
	var cloth := StandardMaterial3D.new()
	cloth.albedo_color = colour
	flag.material_override = cloth
	flag.position = at + Vector3(0.92, 4.2, 0)
	flag.rotation.z = -PI / 2.0
	add_child(flag)
