class_name CannonView
extends Node3D
## A light field gun on its carriage, with its rammer, shot and sponge bucket.

var c: Dictionary
var gun := Node3D.new()
var kick := 0.0


func setup(cannon: Dictionary) -> void:
	c = cannon
	var m := Masonry.new()
	var wood := Color("5f3d22")
	var iron := Color(0.20, 0.19, 0.19)
	for x: float in [-0.52, 0.52]:
		m.wheel(Vector3(x, 0.58, 0.0), Vector3(1, 0, 0), 0.58, wood)
	m.beam(Vector3(-0.62, 0.58, 0), Vector3(0.62, 0.58, 0), 0.055, iron)
	for x: float in [-0.19, 0.19]:      # the trail, two cheeks meeting behind
		m.beam(Vector3(x, 0.80, 0.34), Vector3(x * 0.5, 0.14, -1.75), 0.075, wood)
		m.beam(Vector3(x, 0.83, 0.42), Vector3(x, 0.62, -0.5), 0.085, wood)
	m.box(Vector3(0, 0.10, -1.72), Vector3(0.34, 0.12, 0.22), iron)
	m.box(Vector3(1.15, 0, -1.2), Vector3(0.46, 0.34, 0.36), Color("6b4426"), Masonry.WOOD)      # powder
	for i in 6:
		m.lathe(Vector3(-1.05 + (i % 3) * 0.17, 0.08, -1.1 - (i / 3) * 0.16), [Vector2(0.0, -0.075), Vector2(0.055, -0.05), Vector2(0.075, 0.0), Vector2(0.055, 0.05), Vector2(0.0, 0.075)], 8, iron)
	m.beam(Vector3(0.75, 0.03, -0.9), Vector3(0.85, 0.03, 1.0), 0.02, Color("8a6a40"))
	var base := Node3D.new()
	add_child(base)
	m.meshes(base)
	add_child(gun)
	gun.position = Vector3(0, 0.90, 0.16)
	var bronze := StandardMaterial3D.new()
	bronze.albedo_color = Color(0.46, 0.33, 0.15)
	bronze.metallic = 0.55
	bronze.roughness = 0.42
	# The barrel in rings: breech, hoops, a dragon's neck, a flared mouth
	for r in [[-0.62, -0.50, 0.03, 0.10], [-0.50, -0.42, 0.155, 0.155], [-0.42, 0.10, 0.145, 0.130], [0.10, 0.16, 0.150, 0.150], [0.16, 0.72, 0.122, 0.104], [0.72, 0.77, 0.125, 0.125], [0.77, 1.06, 0.100, 0.094], [1.06, 1.16, 0.100, 0.135], [-0.70, -0.62, 0.05, 0.05]]:
		_ring(r[0], r[1], r[2], r[3], bronze)
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.02, 0.02, 0.02)
	_ring(1.155, 1.165, 0.075, 0.075, dark)


func _ring(z0: float, z1: float, r0: float, r1: float, mat: Material) -> void:
	var n := MeshInstance3D.new()
	var k := CylinderMesh.new()
	k.bottom_radius = r0
	k.top_radius = r1
	k.height = z1 - z0
	k.radial_segments = 14
	k.rings = 0
	k.material = mat
	n.mesh = k
	n.rotation.x = PI / 2.0
	n.position.z = (z0 + z1) / 2.0
	gun.add_child(n)


func fired() -> void:
	kick = 1.0


func sync(dt: float, ground: float) -> void:
	kick = move_toward(kick, 0.0, dt * 1.1)
	rotation.y = c.yaw
	position = c.pos + Vector3(0, ground, 0) - Vector3(sin(c.yaw), 0, cos(c.yaw)) * kick * kick * 0.55
	gun.rotation.x = -c.tilt - 0.03 + (0.35 if c.out >= 3.0 else 0.0)
