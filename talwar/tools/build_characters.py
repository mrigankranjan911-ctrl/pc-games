"""Builds the fighter models. Run: python build_characters.py <outfits folder> <output folder>
Needs the bpy package. Sources are in CREDITS.md."""
import bpy, math, sys, os
from mathutils import Vector, Matrix
SRC, OUT = sys.argv[1], sys.argv[2]

def mat(name, col, rough=.8, metal=0.0):
    m = bpy.data.materials.new(name); m.use_nodes = True
    b = m.node_tree.nodes['Principled BSDF']
    b.inputs['Base Color'].default_value = (*col, 1); b.inputs['Roughness'].default_value = rough; b.inputs['Metallic'].default_value = metal
    return m

def finish(o, m, smooth=True):
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active = o
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    o.data.materials.clear(); o.data.materials.append(m)
    for p in o.data.polygons: p.use_smooth = smooth
    return o

def ball(loc, scale, m, seg=16, rings=10, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=seg, ring_count=rings, location=loc, rotation=rot); o = bpy.context.object; o.scale = scale
    return finish(o, m)

def torus(loc, R, r, m, rot=(0, 0, 0), sy=1.0):
    bpy.ops.mesh.primitive_torus_add(major_segments=20, minor_segments=7, major_radius=R, minor_radius=r, location=loc, rotation=rot); o = bpy.context.object; o.scale = (1, sy, 1)
    return finish(o, m)

def cone(loc, r1, r2, h, m, seg=12, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cone_add(vertices=seg, radius1=r1, radius2=r2, depth=h, location=loc, rotation=rot)
    return finish(bpy.context.object, m)

def cut_below(o, z):
    import bmesh
    bm = bmesh.new(); bm.from_mesh(o.data)
    bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(0, 0, z), plane_no=(0, 0, -1), clear_outer=True)
    bm.to_mesh(o.data); bm.free(); return o

def head(c, kind, M):
    """c = centre of the skull. Faces -Y in Blender."""
    x, y, z = c; P = []
    a = P.append
    a(ball((x, y, z), (.078, .098, .108), M['skin'], 20, 14))
    a(ball((x, y + .03, z - .025), (.081, .085, .088), M['hair']))           # hair at the back
    a(ball((x, y - .028, z - .062), (.056, .066, .052), M['skin']))         # jaw
    a(cone((x, y + .015, z - .125), .052, .05, .13, M['skin']))              # neck
    a(ball((x, y - .103, z - .018), (.013, .022, .027), M['skin'], 10, 8))   # nose
    a(ball((x, y - .083, z + .022), (.055, .018, .012), M['skin'], 12, 8))   # brow
    for s in (-1, 1):
        a(ball((x + s * .078, y + .008, z - .012), (.012, .022, .03), M['skin'], 8, 6))
        a(ball((x + s * .03, y - .088, z + .004), (.013, .009, .008), M['eye'], 8, 6))
        a(ball((x + s * .031, y - .096, z + .024), (.02, .007, .005), M['hair'], 8, 6, (0, s * -.15, 0)))
        if kind != 'woman': a(ball((x + s * .022, y - .103, z - .046), (.024, .011, .009), M['hair'], 8, 6, (0, s * .35, 0)))  # moustache
    if kind == 'woman':
        a(ball((x, y - .098, z - .054), (.021, .009, .008), M['lips'], 10, 6))
        for s in (-1, 1):
            a(ball((x + s * .064, y - .03, z - .01), (.022, .05, .085), M['hair'], 10, 8))   # hair framing the face
            a(ball((x + s * .082, y + .002, z - .052), (.007, .007, .012), M['brass'], 6, 5))  # earrings
        for i in range(7): a(ball((x + .012 * (-1) ** i, y + .105 + .008 * i, z - .06 - .05 * i), (.026 - .0018 * i, .024 - .0015 * i, .033), M['hair'], 8, 6))  # plait
    elif kind != 'moustache':
        a(ball((x, y - .044, z - .09), (.052, .056, .04), M['hair'], 14, 8))   # beard
    if kind == 'helmet':
        a(cut_below(ball((x, y + .004, z + .03), (.098, .117, .125), M['steel'], 20, 14), z + .03))
        a(torus((x, y + .004, z + .034), .1, .008, M['brass'], sy=1.18))
        a(cone((x, y + .004, z + .185), .011, .002, .08, M['brass'], 8))
        a(cone((x, y - .121, z + .005), .009, .006, .1, M['steel'], 6))       # nasal bar
        bpy.ops.mesh.primitive_cylinder_add(vertices=20, radius=1, depth=.17, end_fill_type='NOTHING', location=(x, y + .02, z - .05))
        o = bpy.context.object; o.scale = (.104, .112, 1); finish(o, M['mail'])
        import bmesh
        bm = bmesh.new(); bm.from_mesh(o.data)
        bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.calc_center_median().y < y - .045], context='FACES'); bm.to_mesh(o.data); bm.free()
        md = o.modifiers.new('s', 'SOLIDIFY'); md.thickness = .008; bpy.context.view_layer.objects.active = o; bpy.ops.object.modifier_apply(modifier='s'); a(o)
    else:
        for i in range(4):
            a(torus((x, y + .008, z + .045 + i * .024), .086 - i * .007, .026, M['team'], (.22 - i * .16, .16 * (-1) ** i, 0), 1.17))
        a(ball((x, y + .008, z + .095), (.075, .088, .055), M['team']))
        a(ball((x + .02, y + .12, z - .05), (.03, .016, .1), M['team'], 10, 8))   # loose tail
    return P

def build(src, name, kind, skip, target_tris):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=os.path.join(SRC, src + '.gltf'))
    arm = next(o for o in bpy.data.objects if o.type == 'ARMATURE')
    for o in list(bpy.data.objects):
        if o.type == 'MESH' and (any(s in o.name for s in skip) or 'cosphere' in o.name): bpy.data.objects.remove(o)
    body = [o for o in bpy.data.objects if o.type == 'MESH']
    tris = sum(len(p.vertices) - 2 for o in body for p in o.data.polygons)
    for o in body:
        bpy.context.view_layer.objects.active = o
        d = o.modifiers.new('d', 'DECIMATE'); d.ratio = min(1, target_tris / tris)
        while o.modifiers[0] != d: bpy.ops.object.modifier_move_up(modifier='d')
        bpy.ops.object.modifier_apply(modifier='d')
    M = dict(skin=mat('Skin', (.24, .12, .065)), hair=mat('Hair', (.018, .012, .01)), eye=mat('Eye', (.03, .02, .015), .2), steel=mat('Steel', (.5, .5, .52), .35, .9),
             lips=mat('Lips', (.22, .045, .035), .5), brass=mat('Brass', (.7, .45, .14), .4, .9), mail=mat('Mail', (.2, .2, .22), .55, .7), team=mat('Team', (.8, .8, .8)))
    hb = arm.data.bones['Head']; hp = arm.matrix_world @ hb.head_local
    parts = head((hp.x, hp.y - .02, hp.z + .1), kind, M)
    # sash and robe skirt in team colour
    pl = arm.matrix_world @ arm.data.bones['spine_01'].head_local
    sash = torus((pl.x, pl.y - .005, pl.z + .02), .145, .03, M['team'], sy=.78)
    for o, bone in [(p, 'Head') for p in parts] + [(sash, 'spine_01')]:
        g = o.vertex_groups.new(name=bone); g.add(range(len(o.data.vertices)), 1.0, 'REPLACE')
        o.parent = arm; m = o.modifiers.new('a', 'ARMATURE'); m.object = arm
    bpy.ops.object.select_all(action='DESELECT')
    allm = body + parts + [sash]
    for o in allm: o.select_set(True)
    bpy.context.view_layer.objects.active = body[0]
    bpy.ops.object.join(); body[0].name = 'Body'
    fewer_materials(body[0], M)
    for im in bpy.data.images:
        if im.size[0] > 1024: im.scale(1024, 1024)
    import numpy as np                       # green cloth becomes pale, so each side can be dyed its own colour
    for im in bpy.data.images:
        if 'BaseColor' in im.name and 'Regular' not in im.name:
            p = np.array(im.pixels[:], dtype=np.float32).reshape(-1, 4); r, g, b = p[:, 0], p[:, 1], p[:, 2]
            k = np.clip((g - np.maximum(r, b) + .02) * 14, 0, 1)[:, None]; v = np.clip(p[:, :3].max(1) * 1.9 + .06, 0, .85)[:, None]
            p[:, :3] = p[:, :3] * (1 - k) + v * k; im.pixels[:] = p.ravel(); im.update(); im.pack()
    # rough art: colour maps only
    for m in bpy.data.materials:
        if not m.use_nodes: continue
        for l in list(m.node_tree.links):
            if l.to_socket.name in ('Normal', 'Roughness', 'Metallic', 'Color') and l.to_node.type in ('BSDF_PRINCIPLED', 'NORMAL_MAP'): m.node_tree.links.remove(l)
        b = m.node_tree.nodes.get('Principled BSDF')
        if b and m.name[0] in 'MT' and any(n.type == 'TEX_IMAGE' for n in m.node_tree.nodes): b.inputs['Roughness'].default_value = .85; b.inputs['Metallic'].default_value = 0
    print(name, 'tris', sum(len(p.vertices) - 2 for p in body[0].data.polygons), [m.name for m in body[0].data.materials])
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, name + '.glb'), export_format='GLB', export_animations=False, export_image_format='JPEG', export_yup=True)

def fewer_materials(o, M):
    """Fewer materials means fewer draw calls: small parts share one palette picture, copies are merged."""
    import numpy as np
    small = ['skin', 'hair', 'eye', 'brass', 'mail', 'lips']; me = o.data
    im = bpy.data.images.new('Palette', 32 * len(small), 32); px = np.ones((32, 32 * len(small), 4), np.float32)
    for i, k in enumerate(small):
        c = np.array(M[k].node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value[:3]); px[:, i * 32:i * 32 + 32, :3] = np.where(c < .0031308, c * 12.92, 1.055 * c ** (1 / 2.4) - .055)
    im.pixels[:] = px.ravel(); im.pack()
    pal = mat('Palette', (1, 1, 1)); t = pal.node_tree.nodes.new('ShaderNodeTexImage'); t.image = im
    pal.node_tree.links.new(t.outputs[0], pal.node_tree.nodes['Principled BSDF'].inputs['Base Color'])
    names = {M[k].name: i for i, k in enumerate(small)}; mats = list(me.materials); keep = []; to = {}
    uv = me.uv_layers.active.data
    for i, m in enumerate(mats):
        key = pal if m.name in names else next((k for k in keep if k.name.split('.')[0] == m.name.split('.')[0]), m)
        if key not in keep: keep.append(key)
        to[i] = keep.index(key)
    idx = [p.material_index for p in me.polygons]
    for p in me.polygons:
        n = names.get(mats[p.material_index].name)
        if n is not None:
            for l in p.loop_indices: uv[l].uv = ((n + .5) / len(small), .5)
    me.materials.clear()
    for m in keep: me.materials.append(m)
    for p, i in zip(me.polygons, idx): p.material_index = to[i]


def talwar():
    """A curved Indian sabre, 0.93 m, grip at the origin, blade along +Z, cutting edge towards -Y."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    st, br, gr = mat('Steel', (.62, .63, .66), .25, .95), mat('Brass', (.72, .47, .15), .35, .95), mat('Grip', (.16, .05, .03))
    import bmesh
    bm = bmesh.new(); rows = []; n = 16
    for i in range(n + 1):
        t = i / n; z = .09 + t * .78; y = .16 * t * t - .02 * t
        w = .021 * (1 - .15 * t) if t < .82 else .018 * (1 - ((t - .82) / .18) ** 2) + .001
        rows.append([bm.verts.new((0, y - w, z)), bm.verts.new((.0035, y + w * .2, z)), bm.verts.new((0, y + w, z)), bm.verts.new((-.0035, y + w * .2, z))])
    for a, b in zip(rows, rows[1:]):
        for k in range(4): bm.faces.new((a[k], a[(k + 1) % 4], b[(k + 1) % 4], b[k]))
    bm.normal_update(); me = bpy.data.meshes.new('blade'); bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new('blade', me); bpy.context.collection.objects.link(o); finish(o, st, False)
    P = [o, cone((0, 0, .0), .014, .016, .15, gr, 10), ball((0, 0, .08), (.017, .06, .013), br, 12, 8), cone((0, 0, -.075), .035, .035, .01, br, 16), ball((0, 0, -.09), (.01, .01, .014), br, 8, 6), torus((0, -.03, .0), .062, .005, br, (0, math.pi / 2, 0))]
    P[-1].scale = (1, .55, 1); finish(P[-1], br)
    for p in P: p.select_set(True)
    bpy.context.view_layer.objects.active = o; bpy.ops.object.join(); o.name = 'Talwar'
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, 'talwar.glb'), export_format='GLB', export_animations=False)

os.makedirs(OUT, exist_ok=True)
build('Male_Peasant', 'footman', 'turban', ['Head'], 5200)
build('Male_Ranger', 'soldier', 'helmet', ['Hood', 'Belt_1.001'], 6500)
build('Male_Ranger', 'swordsman', 'moustache', ['Hood', 'Pauldron', 'Belt_1.001'], 6500)
build('Female_Ranger', 'woman', 'woman', ['Hood', 'Belt_1.001'], 6500)
talwar()
