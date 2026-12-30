"""The Quaternius horse (CC0, from mesh2motion) with a saddle cloth, saddle, bridle and reins shaped in code.
python build_horse.py <horse.glb, decompressed> <out.glb> [preview.png]. Same vertex colour codes as build_people.py; the coat uses the skin code."""
import bpy, sys, os, math, numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
SRC, OUT, PREV = sys.argv[1], sys.argv[2], sys.argv[3] if len(sys.argv) > 3 else ''
sys.argv = ['x', 'x', '/tmp']
from build_people import Mesh, PAINT, SKIN, DYE, DYE2, STEEL, GOLD, LEATHER, shade, dye, sm, TAU
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=SRC)
for o in list(bpy.data.objects):
    if 'cosph' in o.name: bpy.data.objects.remove(o)
h = bpy.data.objects['Horse']; arm = bpy.data.objects['Armature']; me = h.data
im = bpy.data.images[0]; W, H = im.size; px = np.array(im.pixels[:]).reshape(H, W, 4); uv = me.uv_layers[0].data
cols = np.empty((len(me.loops), 4), np.float32)
for p in me.polygons:
    u = uv[p.loop_indices[0]].uv; c = px[int((u[1] % 1) * H) % H, int((u[0] % 1) * W) % W, :3]; g = p.center
    for li in p.loop_indices:
        v = me.vertices[me.loops[li].vertex_index].co
        if c.max() < .12: k = (.018, .013, .011, PAINT)                        # mane, tail, eyes
        elif c[0] > .65 and c[2] < .3 and c[1] < .2: k = (.20, .06, .05, PAINT)     # mouth
        elif g.z < .1: k = (.05, .035, .025, PAINT)                                   # hooves
        else:
            a = .78 + .3 * sm(v.z, .75, 1.45)
            if v.z < .62: a *= .28 + .72 * sm(v.z, .30, .62)                             # dark stockings
            if v.y < -1.18: a *= 1 - .72 * sm(-v.y, 1.18, 1.42)                               # dark muzzle
            k = (a, a, a, SKIN)
        cols[li] = k
for a in list(me.color_attributes): me.color_attributes.remove(a)
ca = me.color_attributes.new('Col', 'FLOAT_COLOR', 'CORNER'); ca.data.foreach_set('color', cols.ravel()); me.color_attributes.active_color = ca
me.uv_layers[0].name = 'UV'; me.materials.clear(); mat = bpy.data.materials.new('People'); me.materials.append(mat); me.polygons.foreach_set('use_smooth', [True] * len(me.polygons))
tree = BVHTree.FromPolygons([v.co for v in me.vertices], [p.vertices for p in me.polygons])
kd = __import__('mathutils').kdtree.KDTree(len(me.vertices)); [kd.insert(v.co, i) for i, v in enumerate(me.vertices)]; kd.balance(); gn = {g.index: g.name for g in h.vertex_groups}
def weight(p):
    _, i, _ = kd.find(Vector(p)); return {gn[g.group]: g.weight for g in me.vertices[i].groups if g.weight > .02} or {'spine_2': 1}
def rigid(b): return lambda p: {b: 1.}
M = Mesh()
def drape(y0, y1, low, out, colour, ny, nx):
    """A cloth over the back: rays from outside towards the spine line, down to height low(y)."""
    R = []
    for i in range(ny + 1):
        y = y0 + (y1 - y0) * i / ny; row = []; lo = low(y)
        for j in range(nx + 1):
            t = j / nx * 2 - 1; a = t * math.pi * .60; d = Vector((math.sin(a), 0, math.cos(a))); c = Vector((0, y, 1.12)); hit = tree.ray_cast(c + d * 1.2, -d, 1.3)[0]
            p = (hit if hit else c + d * .3) + d * out
            if p.z < 1.06: p.x = math.copysign(max(abs(p.x), .30 + out), p.x)
            row.append(p)
        # respace each side by height so the hem is level
        for j in range(nx + 1):
            t = abs(j / nx * 2 - 1)
            if row[j].z < lo: row[j] = Vector((row[j].x, y, lo))
        R.append(row)
    M.grid(R, colour, weight, closed=False, uvs=(1.4, 1.1))
    M.grid([[p - (p - Vector((0, p.y, 1.12))).normalized() * .012 for p in q] for q in R], lambda i, j: (.10, .05, .03, PAINT), weight, closed=False, flip=True)
NY, NX = 14, 26
def zeen(i, j):
    e = i in (0, 1, NY, NY - 1) or j in (0, 1, 2, NX, NX - 1, NX - 2)
    return (*GOLD, PAINT) if (i in (1, NY - 1) or j in (2, NX - 2)) else dye(.95 if e else .8, DYE if e else DYE2)
drape(-.42, .46, lambda y: .80 + .10 * abs(y) , .022, zeen, NY, NX)
# saddle: a padded seat with a pommel and a cantle
S = []
for i in range(13):
    t = i / 12; y = -.30 + .56 * t; hgt = 1.52 + .10 * sm(-t, -.22, 0) + .13 * sm(t, .72, 1); w = .17 + .05 * math.sin(math.pi * t); S.append([Vector((w * math.sin(a), y, hgt - .16 * abs(math.sin(a)) ** 1.6 * (1.5 if abs(a) > 1.2 else 1))) for a in [(-1 + 2 * j / 10) * 1.75 for j in range(11)]])
M.grid(S, lambda i, j: (*GOLD, PAINT) if i in (0, 12) else ((.24, .07, .035, PAINT) if 2 < j < 8 else (.13, .05, .025, PAINT)), rigid('spine_2'), closed=False)
M.grid([S[0], [Vector((0, -.30, 1.42))] * 11], lambda i, j: (.13, .05, .025, PAINT), rigid('spine_2'), closed=False, flip=True); M.grid([S[-1], [Vector((0, .26, 1.44))] * 11], lambda i, j: (.13, .05, .025, PAINT), rigid('spine_2'), closed=False)
M.ball((0, -.30, 1.66), (.035, .035, .05), (*GOLD, PAINT), rigid('spine_2'), 10, 6)
LE = (.10, .035, .02, PAINT)
for q in (1, -1):   # stirrups
    M.tube([(q * .27, -.06, 1.36), (q * .33, -.08, 1.10), (q * .345, -.10, .86)], .010, LE, rigid('spine_2'), 5)
    M.tube([(q * .345 + .055 * math.cos(a), -.10 , .79 + .075 * math.sin(a)) for a in [TAU * k / 12 for k in range(13)]], .008, (*GOLD, PAINT), rigid('spine_2'), 5, side=(0, 1, 0))
def band(c, n, r, w, col, bone, k=22):
    """A strap round the horse at c, in the plane with normal n."""
    c, n = Vector(c), Vector(n).normalized(); a = Vector((1, 0, 0)); b = n.cross(a); A, B_ = [], []
    for j in range(k):
        d = a * math.cos(TAU * j / k) + b * math.sin(TAU * j / k); p = tree.ray_cast(c + d * r, -d, r)[0]; p = (p if p else c + d * r * .5) + d * .008; A.append(p - n * w); B_.append(p + n * w)
    M.grid([A, B_], col if callable(col) else lambda i, j: col, (rigid(bone) if bone else weight)); M.grid([A, B_], col if callable(col) else lambda i, j: col, (rigid(bone) if bone else weight), flip=True)
band((0, -.40, 1.12), (0, 1, -.25), .8, .022, lambda i, j: (*GOLD, PAINT) if j % 4 == 0 else dye(.8, DYE2), None, 28) if 0 else None
band((0, -.80, 1.22), (0, .75, 1), .8, .024, lambda i, j: (*GOLD, PAINT) if j % 3 == 0 else dye(.85, DYE2), None, 30)   # breast collar
band((0, -1.27, 1.60), (0, -.80, -.62), .35, .012, (*LEATHER, PAINT), 'head'); band((0, -1.12, 1.72), (0, -.88, -.10), .4, .012, lambda i, j: (*GOLD, PAINT) if j % 4 == 0 else dye(.8, DYE2), 'head')
for q in (1, -1):
    M.tube([(q * .098, -1.13, 1.74), (q * .100, -1.20, 1.65), (q * .078, -1.29, 1.55)], .009, LE, rigid('head'), 5); M.ball((q * .082, -1.31, 1.52), (.016, .022, .022), (*GOLD, PAINT), rigid('head'), 8, 6)
    mix = lambda p: (lambda t: {'head': 1 - t, 'spine_2': t})(sm(p[1], -1.30, -.42)); M.tube([(q * .085, -1.31, 1.52), (q * .15, -1.08, 1.47), (q * .19, -.85, 1.50), (q * .13, -.60, 1.62), (q * .04, -.38, 1.72)], .007, LE, mix, 5)
M.ball((0, -1.10, 1.95), (.018, .018, .05), dye(1, DYE), rigid('head'), 8, 6)
t = M.finish('Tack', arm); t.data.materials.clear(); t.data.materials.append(mat)
bpy.ops.object.select_all(action='DESELECT'); t.select_set(True); h.select_set(True); bpy.context.view_layer.objects.active = h; bpy.ops.object.join()
ca = h.data.color_attributes['Col']; h.data.color_attributes.active_color = ca; h.data.color_attributes.render_color_index = list(h.data.color_attributes).index(ca); print([a.name for a in h.data.color_attributes])
for a in list(bpy.data.actions): bpy.data.actions.remove(a)
print('tris', sum(len(p.vertices) - 2 for p in h.data.polygons))
bpy.ops.export_scene.gltf(filepath=OUT, export_format='GLB', export_animations=False, export_vertex_color='ACTIVE', export_all_vertex_colors=False, export_materials='EXPORT')
if PREV:
    a = np.empty(len(h.data.loops) * 4, np.float32); ca = h.data.color_attributes['Col']; ca.data.foreach_get('color', a); a = a.reshape(-1, 4); c = np.round(a[:, 3] * 5)
    for code, m_ in ((1, (.14, .05, .025)), (2, (.7, .5, .15)), (3, (.45, .04, .03))): a[c == code, :3] *= m_
    a[:, 3] = 1; ca.data.foreach_set('color', a.ravel()); mat.use_nodes = True; nt = mat.node_tree; vc = nt.nodes.new('ShaderNodeVertexColor'); vc.layer_name = 'Col'; nt.links.new(vc.outputs[0], nt.nodes['Principled BSDF'].inputs[0])
    s = bpy.context.scene; s.world = bpy.data.worlds.new('w'); s.world.use_nodes = True; s.world.node_tree.nodes['Background'].inputs[0].default_value = (.5, .55, .65, 1)
    bpy.ops.object.light_add(type='SUN', rotation=(.8, .2, .9)); bpy.context.object.data.energy = 3.2
    bpy.ops.object.camera_add(location=(4.6, -3.4, 2.1), rotation=(math.radians(82), 0, math.radians(54))); s.camera = bpy.context.object
    s.render.engine = 'CYCLES'; s.cycles.samples = 10; s.render.resolution_x = 1000; s.render.resolution_y = 750; s.render.filepath = PREV; bpy.ops.render.render(write_still=True)
