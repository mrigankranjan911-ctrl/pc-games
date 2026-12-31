class_name Trails
extends MeshInstance3D
## A thin streak behind every arrow in flight, which hangs in the air for a moment. One mesh for all of them.

const LONG := 0.42          ## seconds a streak lasts
const MINE := Color(1.0, 0.86, 0.50)
const OURS := Color(0.86, 0.94, 1.0)
const THEIRS := Color(1.0, 0.62, 0.50)
var paths := {}              ## id -> {hue, strong, at: [[place, when]]}
var now := 0.0
var im := ImmediateMesh.new()


func _init() -> void:
	mesh = im
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 16000.0
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.disable_fog = true
	material_override = m


## kind: 0 yours, 1 your side's, 2 theirs
func add(id: int, at: Vector3, kind: int) -> void:
	if not paths.has(id):
		paths[id] = {hue = [MINE, OURS, THEIRS][kind], strong = [0.85, 0.34, 0.42][kind], at = []}
	paths[id].at.append([at, now])


func draw(dt: float, eye: Vector3) -> void:
	now += dt
	im.clear_surfaces()
	var open := false
	for id in paths.keys():
		var p: Dictionary = paths[id]
		var at: Array = p.at
		while at.size() and now - at[0][1] > LONG:
			at.pop_front()
		if at.is_empty():
			paths.erase(id)
			continue
		if at.size() < 2:
			continue
		if not open:
			im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
			open = true
		var hue: Color = p.hue
		var was := []
		for i in at.size():
			var here: Vector3 = at[i][0]
			var way: Vector3 = (at[i][0] - at[i - 1][0]) if i > 0 else (at[1][0] - at[0][0])
			var side := way.cross(eye - here).normalized()
			var fresh: float = 1.0 - (now - at[i][1]) / LONG
			var wide := (0.012 + 0.0016 * here.distance_to(eye)) * (0.35 + 0.65 * fresh)      # never thinner than a pixel far away
			var c := Color(hue, p.strong * fresh * fresh)
			var row := [here - side * wide, here + side * wide, c]
			if i > 0:
				for k in [[was, 0], [was, 1], [row, 1], [was, 0], [row, 1], [row, 0]]:
					im.surface_set_color(k[0][2])
					im.surface_add_vertex(k[0][k[1]])
			was = row
	if open:
		im.surface_end()
