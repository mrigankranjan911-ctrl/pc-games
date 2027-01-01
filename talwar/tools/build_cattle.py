"""Village cattle from the CC0 cow in mesh2motion-assets: a humped zebu and a water buffalo.
python build_cattle.py model-cow.blend out.glb
Vertex colour: rgb fixed colour, alpha 1 = takes the animal's own coat. UV = (how far it follows the head, how far it follows the tail)."""
import bpy, sys, math
import numpy as np
SRC, OUT = sys.argv[-2:]
bpy.ops.wm.open_mainfile(filepath=SRC, use_scripts=False)
cow = [o for o in bpy.data.objects if o.type == 'MESH'][0]
for o in list(bpy.data.objects):
    if o is not cow: bpy.data.objects.remove(o)
bpy.context.view_layer.objects.active = cow; cow.select_set(True); cow.hide_set(False)
for m in list(cow.modifiers):      # the model is one half and a mirror
    print(m.type)
    if m.type == 'MIRROR': bpy.ops.object.modifier_apply(modifier=m.name)
    else: cow.modifiers.remove(m)
if cow.data.shape_keys: cow.shape_key_clear()
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
s = cow.modifiers.new('s', 'SUBSURF'); s.levels = 1; bpy.ops.object.modifier_apply(modifier='s')
me = cow.data; n = len(me.vertices)
P = np.zeros(n * 3); me.vertices.foreach_get('co', P); P = P.reshape(-1, 3)
lo, hi = P.min(0), P.max(0)
names = [m.name for m in me.materials]
zone = np.zeros(n, int)
for f in me.polygons:
    for v in f.vertices: zone[v] = max(zone[v], f.material_index)
horn = names.index('Horns')
body = np.array([z != horn for z in zone])
k = 2.35 / (hi[1] - lo[1])
P = (P - [(lo[0] + hi[0]) / 2, (lo[1] + hi[1]) / 2, lo[2]]) * k        # metres, feet on the ground, head towards -y
print('size', P.max(0) - P.min(0), names)
ss = lambda a, b, x: np.clip((x - a) / (b - a), 0, 1) ** 2 * (3 - 2 * np.clip((x - a) / (b - a), 0, 1))
back = P[(np.abs(P[:, 0]) < 0.08) & body][:, 2].max()
def make(name, hump):
    Q = P.copy(); y = Q[:, 1]; z = Q[:, 2]; x = Q[:, 0]
    top = ss(0.62 * back, back, z); mid = np.exp(-(x / 0.16) ** 2)
    belly = ss(0.30 * back, 0.45 * back, z)
    if hump:
        x *= 1 - 0.14 * belly * np.exp(-((y - 0.15) / 0.6) ** 2)                    # leaner
        z += 0.20 * np.exp(-((y + 0.42) / 0.17) ** 2) * top * mid * body            # the hump
        low = (1 - ss(0.50 * back, 0.80 * back, z)) * ss(0.34 * back, 0.42 * back, z)
        z -= 0.13 * np.exp(-((y + 0.66) / 0.17) ** 2) * low * np.exp(-(x / 0.10) ** 2) * body   # the dewlap
    else:
        x *= 1 + 0.10 * belly
        h = zone == horn
        y[h] += 0.10 * ss(0.10, 0.34, np.abs(x[h])); z[h] -= 0.10 * ss(0.10, 0.34, np.abs(x[h]))
    o = cow.copy(); o.data = cow.data.copy(); o.name = o.data.name = name; bpy.context.scene.collection.objects.link(o)
    o.data.vertices.foreach_set('co', np.c_[x, y, z].ravel())
    V = [tuple(p) for p in np.c_[x, y, z]]
    col = {'Main': (1, 1, 1, 1), 'Main_Light': (.80, .76, .70, 0) if hump else (1, 1, 1, 1), 'Hooves': (.13, .11, .10, 0), 'Muzzle': (.20, .17, .16, 0), 'Eye_Black': (.03, .025, .02, 0), 'Eye_White': (.10, .08, .07, 0), 'Horns': (.30, .27, .23, 0) if hump else (.10, .10, .11, 0)}
    d = o.data
    c = d.color_attributes.new('Color', 'FLOAT_COLOR', 'CORNER')
    while d.uv_layers: d.uv_layers.remove(d.uv_layers[0])
    u = d.uv_layers.new(name='UVMap')
    head = ss(-0.48, -0.86, y) * ss(0.30 * back, 0.50 * back, z)
    for f in d.polygons:
        f.use_smooth = True
        for li in f.loop_indices:
            v = d.loops[li].vertex_index
            k_ = names[f.material_index]; c.data[li].color = (1, 1, 1, 1) if k_ == 'Main_Light' and head[v] > .2 else col[k_]; u.data[li].uv = (head[v], 1)        # the file turns v over
    # A tail with a dark tuft
    rump = np.array([0, y[(np.abs(x) < 0.1)].max() - 0.05, 0.90 * back])
    T = []; F = []; R = [(0, .030), (.12, .026), (.35, .020), (.58, .016), (.68, .034), (.80, .038), (.94, .008)]
    for t, r in R:
        for j in range(6):
            a = j * math.tau / 6
            T.append((rump[0] + math.cos(a) * r, rump[1] + 0.05 * math.sin(min(t * 4, 1.57)) + math.sin(a) * r, rump[2] - t))
    for i in range(len(R) - 1):
        for j in range(6): F.append((i * 6 + j, i * 6 + (j + 1) % 6, i * 6 + 6 + (j + 1) % 6, i * 6 + 6 + j))
    tm = bpy.data.meshes.new('t'); tm.from_pydata(T, [], F); tm.update()
    tc = tm.color_attributes.new('Color', 'FLOAT_COLOR', 'CORNER'); tu = tm.uv_layers.new(name='UVMap')
    for f in tm.polygons:
        f.use_smooth = True; f.flip()
    for f in tm.polygons:
        for li in f.loop_indices:
            i = tm.loops[li].vertex_index // 6
            tc.data[li].color = (.10, .08, .07, 0) if i >= 4 else (1, 1, 1, 1); tu.data[li].uv = (0, 1 - R[i][0])
    to = bpy.data.objects.new('t', tm); bpy.context.scene.collection.objects.link(to)
    bpy.ops.object.select_all(action='DESELECT'); to.select_set(True); o.select_set(True); bpy.context.view_layer.objects.active = o; bpy.ops.object.join()
    import bmesh
    b = bmesh.new(); b.from_mesh(d); bmesh.ops.recalc_face_normals(b, faces=b.faces); b.to_mesh(d); b.free()
    d.materials.clear(); d.materials.append(bpy.data.materials.new('hide'))
    for f in d.polygons: f.material_index = 0
    print(name, len(d.polygons)); return o
os_ = [make('zebu', True), make('buffalo', False)]
bpy.ops.object.select_all(action='DESELECT')
for o in os_: o.select_set(True)
bpy.ops.export_scene.gltf(filepath=OUT, export_format='GLB', use_selection=True, export_vertex_color='ACTIVE', export_all_vertex_colors=False, export_animations=False, export_materials='EXPORT')
