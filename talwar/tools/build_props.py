"""Thins out the CC0 Poly Haven models (by way of github.com/zuujis-cc0) and packs them: one props.glb, and two texture sheets of 8 by 8.
usage: python build_props.py <folder with the clones> <list: repo name triangles> <out folder>
props_a: colour, and in alpha roughness: 0-0.5 metal, 0.5-1 not metal.  props_n: normal y in the greys, x in alpha.  UV2.x = layer / 64"""
import sys, glob, bpy, os
import numpy as np
from PIL import Image
SRC, LIST, OUT = sys.argv[1:4]
G, N, M = 8, 512, 256
A = np.zeros((G*N, G*N, 4), np.uint8); B = np.full((G*M, G*M, 4), 128, np.uint8)
bpy.ops.wm.read_factory_settings(use_empty=True)
layers = {}; made = []
def tex(mat):
    """the three pictures behind a material"""
    out = {}
    for n in mat.node_tree.nodes:
        if n.type == 'TEX_IMAGE' and n.image:
            f = bpy.path.abspath(n.image.filepath); b = os.path.basename(f)
            for k in ('diff', 'nor_gl', 'arm', 'rough', 'metal'):
                if '_' + k in b: out[k] = f
    return out
def layer(mat):
    t = tex(mat); key = t.get('diff', mat.name)
    if key in layers: return layers[key]
    i = len(layers); layers[key] = i
    im = lambda p, s: np.asarray(Image.open(p).convert('RGB').resize((s, s), Image.LANCZOS), dtype=np.float32) / 255
    c = im(t['diff'], N) if 'diff' in t else np.full((N, N, 3), 0.5, np.float32)
    arm = im(t['arm'], N) if 'arm' in t else np.dstack([np.ones((N, N)), np.full((N, N), 0.7), np.zeros((N, N))])
    c = c * (0.45 + 0.55 * arm[..., :1])
    r = np.where(arm[..., 2] > 0.5, arm[..., 1] * 0.47, 0.53 + arm[..., 1] * 0.47)
    y, x = i // G * N, i % G * N
    A[y:y+N, x:x+N, :3] = np.clip(c * 255, 0, 255); A[y:y+N, x:x+N, 3] = np.clip(r * 255, 4, 255)
    if 'nor_gl' in t:
        n = im(t['nor_gl'], M); y, x = i // G * M, i % G * M
        B[y:y+M, x:x+M, :3] = (n[..., 1:2] * 255); B[y:y+M, x:x+M, 3] = np.maximum(n[..., 0] * 255, 4)
    return i
for line in open(LIST):
    repo, name, want = line.split(); want = int(want)
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=glob.glob(f'{SRC}/polyhaven-models-{repo}/{name}/1k/*.gltf')[0])
    obs = [o for o in bpy.data.objects if o not in before]
    ms = [o for o in obs if o.type == 'MESH']
    bpy.ops.object.select_all(action='DESELECT')
    for o in ms:
        o.data = o.data.copy(); o.select_set(True)
    bpy.context.view_layer.objects.active = ms[0]
    bpy.ops.object.parent_clear(type='CLEAR_KEEP_TRANSFORM')
    if len(ms) > 1: bpy.ops.object.join()
    ob = bpy.context.view_layer.objects.active
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.remove_doubles(threshold=0.0002); bpy.ops.mesh.quads_convert_to_tris(); bpy.ops.object.mode_set(mode='OBJECT')
    was = len(ob.data.polygons)
    if was > want:
        m = ob.modifiers.new('d', 'DECIMATE'); m.ratio = want / was; m.use_collapse_triangulate = True
        bpy.ops.object.modifier_apply(modifier='d')
    me = ob.data
    v = np.array([p.co for p in me.vertices]); lo, hi = v.min(0), v.max(0); mid = (lo + hi) / 2
    for p in me.vertices: p.co = (p.co[0] - mid[0], p.co[1] - mid[1], p.co[2] - lo[2])
    while len(me.uv_layers) > 1: me.uv_layers.remove(me.uv_layers[-1])
    me.uv_layers[0].name = 'UVMap'
    u2 = me.uv_layers.new(name='layer'); ids = [layer(s.material) for s in ob.material_slots]
    for p in me.polygons:
        for l in p.loop_indices: u2.data[l].uv = ((ids[p.material_index] + 0.5) / 64, 0.5)
        p.use_smooth = True
    try: bpy.ops.object.shade_smooth_by_angle(angle=0.75)
    except Exception as e: print('smooth', e)
    me.materials.clear(); name = name.replace('wheel', 'whorl'); ob.name = name; me.name = name;      # Godot takes a name with wheel in it for a car's
    made.append(ob)
    for o in obs:
        try:
            if o != ob and o.name in bpy.data.objects: bpy.data.objects.remove(o)
        except ReferenceError: pass
    print(f'{name}: {was} -> {len(me.polygons)} faces, {hi - lo}, layers {ids}')
print('layers', len(layers))
bpy.ops.object.select_all(action='DESELECT')
for o in made: o.select_set(True)
bpy.ops.export_scene.gltf(filepath=OUT + '/props.glb', use_selection=True, export_materials='NONE', export_animations=False, export_apply=True)
Image.fromarray(A).save(OUT + '/props_a.webp', quality=88, method=4, exact=True); Image.fromarray(B).save(OUT + '/props_n.webp', quality=90, method=4, exact=True)
