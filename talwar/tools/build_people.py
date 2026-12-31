"""Mughal clothes, armour, headgear, weapons and shields, all shaped in code. Only the hands come from the Quaternius outfits (CC0).
python build_people.py <outfits folder> <out folder> [preview.png heads_folder]
Vertex colour alpha says what a face is: 0 as painted, .2 skin, .4 first dye, .6 second dye, .8 mail, 1 steel."""
import bpy, sys, os, math
import numpy as np
from mathutils import Vector
SRC, OUT = sys.argv[1], sys.argv[2]; os.makedirs(OUT, exist_ok=True)
PAINT, SKIN, DYE, DYE2, MAIL, STEEL = 0., .2, .4, .6, .8, 1.
GOLD = (.62, .38, .10); LEATHER = (.13, .055, .025); WOOD = (.16, .08, .035); DARK = (.03, .02, .018)
sm = lambda x, a, b: (lambda t: t * t * (3 - 2 * t))(min(1, max(0, (x - a) / (b - a))))
TAU = 2 * math.pi

class Mesh:
    def __init__(s): s.v, s.f, s.c, s.uv, s.w = [], [], [], [], []
    def grid(s, rows, colour, weight=None, closed=True, flip=False, uvs=(1, 1)):
        """rows: list of rings of points. colour(i, j) -> (r, g, b, code)."""
        o = len(s.v); n = len(rows[0])
        for r in rows:
            for p in r: s.v.append(tuple(p)); s.w.append(weight(p) if weight else None)
        for i in range(len(rows) - 1):
            for j in range(n if closed else n - 1):
                k = (j + 1) % n; q = [o + i * n + j, o + i * n + k, o + (i + 1) * n + k, o + (i + 1) * n + j]; t = [(j, i), (j + 1, i), (j + 1, i + 1), (j, i + 1)]
                if flip: q.reverse(); t.reverse()
                s.f.append(q); cs = [colour(b, a % n) for a, b in t]; code = colour(i + 1, j)[3]; s.c.append([(*c[:3], code) for c in cs]); s.uv.append([(a * uvs[0] / n, b * uvs[1] / len(rows)) for a, b in t])
    def ball(s, c, r, col, weight=None, sg=12, rg=8, cut=(0, 1), turn=None):
        rows = []
        for i in range(rg + 1):
            t = math.pi * (cut[0] + (cut[1] - cut[0]) * i / rg); R = []
            for j in range(sg):
                f = TAU * j / sg; p = Vector((r[0] * math.sin(t) * math.cos(f), r[1] * math.sin(t) * math.sin(f), r[2] * math.cos(t)))
                if turn: p = turn @ p
                R.append(Vector(c) + p)
            rows.append(R)
        s.grid(rows, col if callable(col) else lambda i, j: col, weight, flip=True)
    def tube(s, pts, rad, col, weight=None, sg=8, side=(1, 0, 0)):
        rows = []; pts = [Vector(p) for p in pts]
        for i, p in enumerate(pts):
            d = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized(); a = Vector(side); a = (a - d * a.dot(d)).normalized(); b = d.cross(a); r = rad[i] if isinstance(rad, (list, tuple)) else rad
            rows.append([p + (a * math.cos(TAU * j / sg) + b * math.sin(TAU * j / sg)) * r for j in range(sg)])
        e = [[pts[0]] * sg] + rows + [[pts[-1]] * sg]
        s.grid(e, col if callable(col) else lambda i, j: col, weight)
    def box(s, c, h, col, weight=None):
        x, y, z = h; P = [Vector(c) + Vector((a * x, b * y, d * z)) for a, b, d in [(-1, -1, -1), (1, -1, -1), (1, 1, -1), (-1, 1, -1), (-1, -1, 1), (1, -1, 1), (1, 1, 1), (-1, 1, 1)]]
        for q in [(0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]:
            o = len(s.v); s.v += [tuple(P[i]) for i in q]; s.w += [weight(P[i]) if weight else None for i in q]; s.f.append([o, o + 1, o + 2, o + 3]); s.c.append([col] * 4); s.uv.append([(0, 0)] * 4)
    def finish(s, name, arm=None, smooth=True):
        me = bpy.data.meshes.new(name); me.from_pydata(s.v, [], s.f); o = bpy.data.objects.new(name, me); bpy.context.collection.objects.link(o)
        ca = me.color_attributes.new('Col', 'FLOAT_COLOR', 'CORNER'); ca.data.foreach_set('color', np.array([x for f in s.c for c in f for x in c], np.float32)); me.color_attributes.active_color = ca
        ul = me.uv_layers.new(name='UV'); ul.data.foreach_set('uv', np.array([x for f in s.uv for c in f for x in c], np.float32))
        me.polygons.foreach_set('use_smooth', [smooth] * len(me.polygons)); me.materials.append(bpy.data.materials.get('People') or bpy.data.materials.new('People'))
        if arm:
            for i, w in enumerate(s.w):
                tot = sum(w.values())
                for b, k in w.items():
                    if k > .001: (o.vertex_groups.get(b) or o.vertex_groups.new(name=b)).add([i], k / tot, 'REPLACE')
            o.parent = arm; o.modifiers.new('a', 'ARMATURE').object = arm
        return o

def shade(c, k): return (c[0] * k, c[1] * k, c[2] * k, c[3])
WHITE = (1., 1., 1.)
dye = lambda k=1., code=DYE: (k, k, k, code)

def body(name, sex, coat, legs=True, sash=True, armour='', flare=1.):
    """coat: 'kurta', 'jama', 'padded', 'ghagra'."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    fem = sex == 'f'
    if fem:      # the women's outfit has gloves, so borrow the men's hands and make them smaller
        bpy.ops.import_scene.gltf(filepath=os.path.join(SRC, 'Male_Peasant.gltf')); mh = next(o for o in bpy.data.objects if o.type == 'MESH' and o.name.endswith('_Arms')); ma = mh.find_armature(); HB = ma.matrix_world @ ma.data.bones['hand_l'].head_local
        mh.parent = None; mh.name = 'Borrowed'; [mh.modifiers.remove(m) for m in list(mh.modifiers)]; [bpy.data.objects.remove(o) for o in list(bpy.data.objects) if o != mh]
    bpy.ops.import_scene.gltf(filepath=os.path.join(SRC, ('Female_Ranger' if fem else 'Male_Peasant') + '.gltf'))
    arm = next(o for o in bpy.data.objects if o.type == 'ARMATURE'); B = {b.name: arm.matrix_world @ b.head_local for b in arm.data.bones}
    if fem:
        hands = mh; hl = B['hand_l']; mh.matrix_world.identity()
        for v in mh.data.vertices: q = 1 if v.co.x > 0 else -1; v.co = Vector((q * (hl.x + (abs(v.co.x) - HB.x) * .88), hl.y + (v.co.y - HB.y) * .84, hl.z + (v.co.z - HB.z) * .84))
        mh.parent = arm; mh.modifiers.new('a', 'ARMATURE').object = arm
    else: hands = next(o for o in bpy.data.objects if o.type == 'MESH' and o.name.endswith('_Arms'))
    for o in list(bpy.data.objects):
        if o.type == 'MESH' and o != hands: bpy.data.objects.remove(o)
    import bmesh
    skin_i = [i for i, m in enumerate(hands.data.materials) if 'Regular' in m.name][0]; wx = B['hand_l'].x - .05
    bm = bmesh.new(); bm.from_mesh(hands.data); mw = hands.matrix_world
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.material_index != skin_i or min(abs((mw @ v.co).x) for v in f.verts) < wx], context='FACES'); bm.to_mesh(hands.data); bm.free()
    bpy.context.view_layer.objects.active = hands; d = hands.modifiers.new('d', 'DECIMATE'); d.ratio = min(1, 1500 / max(1, sum(len(p.vertices) - 2 for p in hands.data.polygons)))
    while hands.modifiers[0] != d: bpy.ops.object.modifier_move_up(modifier='d')
    bpy.ops.object.modifier_apply(modifier='d')
    for c in list(hands.data.color_attributes): hands.data.color_attributes.remove(c)
    ca = hands.data.color_attributes.new('Col', 'FLOAT_COLOR', 'CORNER'); ca.data.foreach_set('color', np.tile(np.array([1, 1, 1, SKIN], np.float32), len(hands.data.loops)))
    while len(hands.data.uv_layers) > 1: hands.data.uv_layers.remove(hands.data.uv_layers[-1])
    hands.data.uv_layers[0].name = 'UV'; hands.data.materials.clear(); hands.data.materials.append(bpy.data.materials.new('People'))
    M = Mesh(); H = B['Head'].z / 1.6; pz = [(B[b].z, b) for b in ('pelvis', 'spine_01', 'spine_02', 'spine_03')]; hip = B['pelvis'].z; knee = B['calf_l'].z; tx = B['thigh_l'].x
    def wt(p):
        x, y, z = p; w = {}
        if z < hip:
            d = sm(hip - z, -.02, .42); k = .18 + .72 * d; s = sm(x, -.10, .10); c = .45 * sm(knee + .06 - z, 0, .35); w['pelvis'] = 1 - k
            for side, q in (('l', s), ('r', 1 - s)): w['thigh_' + side] = k * q * (1 - c); w['calf_' + side] = k * q * c
            return w
        for (z0, a), (z1, b) in zip(pz, pz[1:]):
            if z <= z1: t = (z - z0) / (z1 - z0); return {a: 1 - t, b: t}
        k = .45 * sm(abs(x), .08, .17) * sm(z, B['spine_03'].z + .04, B['upperarm_l'].z); return {'spine_03': 1 - k, 'clavicle_l' if x > 0 else 'clavicle_r': k}
    ua, la, hd = B['upperarm_l'], B['lowerarm_l'], B['hand_l']
    def wa(p):
        x = abs(p[0]); s = 'l' if p[0] > 0 else 'r'; a = sm(x, ua.x - .07, ua.x + .085); e = sm(x, la.x - .05, la.x + .05); return {'spine_03': (1 - a) * .55, 'clavicle_' + s: (1 - a) * .45, 'upperarm_' + s: a * (1 - e), 'lowerarm_' + s: a * e}
    def wl(p):
        s = 'l' if p[0] > 0 else 'r'; k = sm(knee - p[2], -.05, .05); t = sm(p[2], hip - .04, hip + .06); return {'pelvis': t, 'thigh_' + s: (1 - t) * (1 - k), 'calf_' + s: (1 - t) * k}
    # --- body of the coat
    if fem: prof = [(1.53, .062, .058), (1.505, .085, .072), (1.475, .135, .088), (1.44, .158, .10), (1.37, .162, .128), (1.30, .152, .132), (1.22, .132, .104), (1.12, .118, .092), (1.05, .128, .10), (.97, .165, .125)]
    else: prof = [(1.535, .072, .07), (1.51, .098, .083), (1.485, .150, .096), (1.45, .178, .112), (1.36, .192, .135), (1.25, .178, .130), (1.14, .162, .118), (1.06, .160, .12), (.97, .180, .135)]
    fat = {'padded': .02}.get(coat, 0.)
    end = {'kurta': .62, 'jama': .40, 'padded': .56, 'ghagra': .05}[coat]; wide = {'kurta': .245, 'jama': .37, 'padded': .27, 'ghagra': .46}[coat] * flare
    n = 44; rows, zs = [], []
    base = [(z * H, a + fat, b + fat) for z, a, b in prof]
    steps = 11 if coat != 'kurta' else 7
    for i in range(1, steps + 1):
        t = i / steps; z = prof[-1][0] + (end - prof[-1][0]) * t; g = t ** .85; a0, b0 = base[-1][1:] if i == 1 else (A0, B0)
        if i == 1: A0, B0 = base[-1][1:]
        base.append((z * H, A0 + (wide - A0) * g, B0 + (wide * .88 - B0) * g))
    fold = np.zeros((len(base), n)); waves = {'jama': 13, 'ghagra': 17, 'kurta': 7, 'padded': 5}[coat]
    cy = lambda z: float(np.interp(z / H, [.4, .97, 1.1, 1.3, 1.5], [.035, .038, .012, .004, .03]))
    for i, (z, a, b) in enumerate(base):
        s = sm(prof[-1][0] * H - z, 0, .3); R = []
        for j in range(n):
            f = TAU * j / n; w = math.sin(waves * f + 1.7 * math.sin(f * 2)) * .6 + math.sin((waves // 2) * f + 2) * .4; fold[i, j] = w * s; c, q = math.cos(f), math.sin(f)
            sup = (abs(c) ** 2.3 + abs(q) ** 2.3) ** (-1 / 2.3) if z > .95 * H else 1; k = 1 + (.115 if coat != 'padded' else .02) * w * s
            bust = .022 * (math.exp(-((c * a - .062) / .045) ** 2) + math.exp(-((c * a + .062) / .045) ** 2)) * math.exp(-((z / H - 1.345) / .05) ** 2) * (q < 0) if fem else 0
            crease = .004 * math.sin(z * 95 + 3 * math.sin(f * 3)) * (1 - s) * (z < 1.44 * H)
            R.append((c * a * sup * k + crease * c, cy(z) + (b * sup * k + crease) * q - bust, z))
        rows.append(R); zs.append(z)
    top = len(prof); last = len(base) - 1; quilt = coat == 'padded'
    def cc(i, j):
        i = min(i, last); ao = .80 + .20 * fold[i, j]; z = zs[i] / H; ao *= 1 - .22 * math.exp(-((z - 1.04) / .05) ** 2); ao *= .86 + .14 * sm(abs(math.cos(TAU * j / n)), 1.0, .75) if z > 1.1 else 1
        if quilt: ao *= .72 + .28 * abs(math.sin(j * math.pi / 2 + i * math.pi / 2) if (i + j) % 2 else 1)
        if coat in ('jama', 'ghagra') and i >= last - (1 if coat == 'jama' else 2): return dye(ao, DYE2)
        if fem and coat == 'ghagra' and z > 1.0: return dye(ao, DYE2)
        return dye(ao)
    M.grid(rows, cc, wt, flip=True)
    M.grid([rows[-1], [((x * .93), y * .93, z + .012) for x, y, z in rows[-1]], [(x * .55, y * .55 + .01, z + .22) for x, y, z in rows[-1]]], lambda i, j: dye(.35), wt, flip=True)      # inside of the hem
    nk = B['neck_01']; M.tube([(0, nk.y - .012, nk.z - .06), (0, nk.y - .012, nk.z + .0), (0, nk.y - .010, nk.z + .045)], [.066, .055, .050] if not fem else [.056, .047, .043], (1, 1, 1, SKIN), lambda p: {'neck_01': 1}, 12)
    # --- the crossed front with its ties
    def on(x, z, up=.007):
        i = int(np.argmin([abs(q - z) for q in zs])); a, b = np.interp(z, zs[::-1], [q[1] for q in base][::-1]), np.interp(z, zs[::-1], [q[2] for q in base][::-1]); u = min(.98, abs(x) / a); y = -b * (1 - u ** 2.3) ** (1 / 2.3)
        if fem: y -= .022 * (math.exp(-((x - .062) / .045) ** 2) + math.exp(-((x + .062) / .045) ** 2)) * math.exp(-((z / H - 1.345) / .05) ** 2)
        return (x, cy(z) + y - up, z)
    if coat in ('jama', 'kurta', 'padded') and not armour:
        L = []; m_ = 14
        for i in range(m_ + 1):
            t = i / m_; z = (1.515 - .43 * t) * H; x = (.045 - .175 * t ** .8) * (.85 if fem else 1); L.append([on(x - .013, z), on(x, z, .011), on(x + .013, z)])
        M.grid(L, lambda i, j: dye(.9, DYE2), wt, closed=False)
        for z, x in ((1.36, -.05), (1.12, -.13)):
            p = on(x * (.85 if fem else 1), z * H, .012)
            for q in (-1, 1): M.tube([p, (p[0] + q * .012, p[1] - .012, p[2] - .05), (p[0] + q * .018, p[1] - .010, p[2] - .11)], [.006, .005, .007], dye(1., DYE2), wt, 5)
    # --- sash with hanging ends
    if sash:
        i0 = 1.06 * H; a, b = np.interp(i0, zs[::-1], [q[1] for q in base][::-1]) + (.012 if armour else 0), np.interp(i0, zs[::-1], [q[2] for q in base][::-1]) + (.012 if armour else 0); S = []
        for i in range(9):
            t = i / 8; u = math.sin(t * math.pi) * .022; z = i0 - .055 + .105 * t; S.append([((a + u + .004 * math.sin(3 * f_ + t * 14)) * math.cos(f_), cy(i0) + (b + u + .004 * math.sin(3 * f_ + t * 14)) * math.sin(f_), z) for f_ in [TAU * j / 28 for j in range(28)]])
        M.grid(S, lambda i, j: dye(.72 + .28 * abs(math.sin(i * 1.25 + j * .22)), DYE2), wt)
        for q, ln in ((-.028, .43), (.022, .36)):
            R = []
            for i in range(9):
                t = i / 8; z = i0 - .02 - ln * t; rr = np.interp(z, zs[::-1], [k[2] for k in base][::-1]); y = cy(z) - rr - .018 - .03 * t; w_ = .022 + .02 * t; R.append([(q * (1 + t) - w_, y + .006, z), (q * (1 + t) - w_ * .3, y - .008, z), (q * (1 + t) + w_ * .4, y + .004, z), (q * (1 + t) + w_, y - .004, z)])
            M.grid(R, lambda i, j: (*GOLD, PAINT) if i in (7, 8) else dye(.95 - .2 * (j % 2), DYE2), wt, closed=False); M.grid([[(x, y + .004, z) for x, y, z in r] for r in R], lambda i, j: dye(.5, DYE2), wt, closed=False, flip=True)
    # --- sleeves, trousers, slippers
    loose = coat == 'kurta'; short = armour != '' and False
    for s in (-1, 1):
        R = []; m_ = 20; x0, x1 = ua.x - .055, hd.x - .012
        for i in range(m_ + 1):
            t = i / m_; x = x0 + (x1 - x0) * t; r = np.interp(t, [0, .08, .15, .3, .55, .8, 1], [.026, .054, .063, .060, .054, .047, .037] if not loose else [.026, .056, .066, .065, .062, .060, .056]) * (.80 if fem else 1) + fat * .7
            r += (.0045 * math.sin(i * 2.6) * sm(t, .45, .8) if not loose else .002 * math.sin(i * 1.9)); y = np.interp(x, [ua.x, la.x, hd.x], [ua.y, la.y, hd.y]); z = ua.z - .034 * max(0, 1 - t / .18) - .004
            if fem and coat == 'ghagra' and t > .45: r = .034 - .012 * (t - .45)
            R.append([(s * x, y + r * math.cos(TAU * j / 14), z + r * (1.12 if t < .15 else 1) * math.sin(TAU * j / 14)) for j in range(14)])
        def cs(i, j, s=s):
            t = i / 20; k = (.86 + .14 * math.sin(TAU * j / 14)) * (.90 + .10 * math.sin(i * 2.6))
            if fem and coat == 'ghagra': return (k, k, k, SKIN) if t > .46 else dye(k, DYE2)
            return dye(k, DYE2) if t > .93 and not loose else dye(k)
        M.grid(R, cs, wa, flip=s < 0)
        if legs:
            R = []; m_ = 20
            for i in range(m_ + 1):
                t = i / m_; z = hip - .03 + (.085 - hip + .03) * t; r = np.interp(z / H, [.08, .2, .35, .54, .75, .97], [.036, .043, .055, .064, .078, .082]) * (.95 if fem else 1); r += .0025 * math.sin(i * 2.4) * sm(t, .6, .8); fy = np.interp(z, [B['foot_l'].z, knee, hip], [B['foot_l'].y - .012, B['calf_l'].y, B['thigh_l'].y])
                R.append([(s * tx + r * math.cos(TAU * j / 12), fy + r * 1.05 * math.sin(TAU * j / 12), z) for j in range(12)])
            M.grid(R, lambda i, j: (.50 * (.92 + .08 * math.sin(i * 2.4)), .47 * (.92 + .08 * math.sin(i * 2.4)), .40 * (.92 + .08 * math.sin(i * 2.4)), PAINT) if coat != 'padded' else (.20, .09, .05, PAINT), wl, flip=True)
        wf = lambda p, s=s: {'foot_' + ('l' if s > 0 else 'r'): 1 - sm(-p[1], .0, .06), 'ball_' + ('l' if s > 0 else 'r'): sm(-p[1], .0, .06)}
        fx = s * B['foot_l'].x; M.ball((fx, B['foot_l'].y - .075, .042), (.043, .135, .046), (.22, .07, .03, PAINT), wf, 12, 8); M.tube([(fx, B['foot_l'].y - .19, .035), (fx, B['foot_l'].y - .225, .05), (fx, B['foot_l'].y - .222, .078)], [.018, .011, .004], (*GOLD, PAINT), wf, 6)
        if armour == 'plate' or armour == 'mail':          # arm guards
            R = [[(s * x, np.interp(x, [la.x, hd.x], [la.y, hd.y]) + r * math.cos(TAU * j / 14), ua.z + r * math.sin(TAU * j / 14)) for j in range(14)] for x, r in ((la.x + .02, .045 if fem else .056), (la.x + .03, .052 if fem else .062), (la.x + .12, .047 if fem else .056), (hd.x - .03, .040 if fem else .047), (hd.x - .02, .044 if fem else .05))]
            M.grid(R, lambda i, j: (*GOLD, PAINT) if i in (0, 4) else (.85, .85, .88, STEEL), wa, flip=s < 0)
    if armour in ('mail', 'plate'):
        zz = [z for z in zs if z > .74 * H]; R = []
        for i, z in enumerate(zz): R.append([(x * (1 + .016 / max(.05, math.hypot(x, y - cy(z)))), (y - cy(z)) * (1 + .016 / max(.05, math.hypot(x, y - cy(z)))) + cy(z), z) for x, y, _ in rows[i]])
        R = R[1:]; M.grid(R, lambda i, j: (*GOLD, PAINT) if i == len(R) - 1 else (*[.62 * (.8 + .2 * math.cos(j * .6))] * 3, MAIL), wt, flip=True, uvs=(1.25, .75))
        for s in (-1, 1):
            Q = []
            for i in range(9): t = i / 8; x = ua.x - .05 + .25 * t; r = np.interp(t, [0, .25, .45, 1], [.040, .074, .080, .073]) * (.82 if fem else 1); Q.append([(s * x, ua.y + r * math.cos(TAU * j / 14), ua.z - .008 - .045 * max(0, 1 - t / .3) + r * 1.06 * math.sin(TAU * j / 14)) for j in range(14)])
            M.grid(Q, lambda i, j: (*GOLD, PAINT) if i == 8 else (.6, .6, .62, MAIL), wa, flip=s < 0, uvs=(.5, .25))
    if armour == 'plate':
        def plate(ang, half, z0, z1, up):
            R = []; N = 8
            for i in range(N + 1):
                z = (z0 + (z1 - z0) * i / N) * H; a, b = np.interp(z, zs[::-1], [q[1] for q in base][::-1]) + .03, np.interp(z, zs[::-1], [q[2] for q in base][::-1]) + .03; ed = 1 if i in (0, N) else 0
                R.append([(a * math.cos(ang + half * (k / 4 - 1)) * (1 + (.03 if 0 < i < N and 0 < k < 8 else -.03)), cy(z) + b * math.sin(ang + half * (k / 4 - 1)) * (1 + (.05 if 0 < i < N and 0 < k < 8 else -.05)), z) for k in range(9)])
            M.grid(R, lambda i, j: (*GOLD, PAINT) if i in (0, 8) or j in (0, 8) else (.9, .9, .94, STEEL), wt, closed=False, flip=True)
        plate(-math.pi / 2, .62, 1.40, 1.12, 0); plate(math.pi / 2, .62, 1.42, 1.12, 0); plate(0, .38, 1.31, 1.12, 0); plate(math.pi, .38, 1.31, 1.12, 0)
    o = M.finish('Coat', arm)
    bpy.ops.object.select_all(action='DESELECT'); hands.select_set(True); o.select_set(True); bpy.context.view_layer.objects.active = o; bpy.ops.object.join()
    o.name = 'Body'; pm = o.data.materials[0]
    for p in o.data.polygons: p.material_index = 0
    while len(o.data.materials) > 1: o.data.materials.pop(index=1)
    print(name, 'tris', sum(len(p.vertices) - 2 for p in o.data.polygons))
    save(name)

def save(name):
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, name + '.glb'), export_format='GLB', export_animations=False, export_yup=True, export_vertex_color='ACTIVE', export_all_vertex_colors=False)

def thing(name, fn):
    bpy.ops.wm.read_factory_settings(use_empty=True); M = Mesh(); fn(M); o = M.finish(name); print(name, 'tris', sum(len(p.vertices) - 2 for p in o.data.polygons)); save(name)

# --- Headgear: origin at the top of the skull, face towards -Y -------------------
def wound(M, h0, h1, rx, ry, turns, tilt, code=DYE2, crown=True, cx=0., cyy=-.012):
    """Cloth wound round the head."""
    n, m_ = 32, 18; R = []; V = np.zeros((m_ + 1, n))
    for i in range(m_ + 1):
        t = i / m_; r = []
        for j in range(n):
            f = TAU * j / n; ph = (t * turns + .42 * math.sin(f + 1.1)) * TAU; rid = abs(math.sin(ph / 2)) ** .6; V[i, j] = rid; pr = math.sin(math.pi * (.12 + .76 * t)) ** .55 if crown else 1
            k = pr * (1 + .085 * rid) ; z = h0 + (h1 - h0) * t + tilt * math.cos(f + math.pi / 2) * (1 - .3 * t); r.append((cx + rx * k * math.cos(f), cyy + ry * k * math.sin(f), z))
        R.append(r)
    M.grid(R, lambda i, j: dye(.55 + .45 * V[i, j], code)); top = R[-1]; c = np.mean(top, 0); M.grid([top, [tuple(c + np.array([0, 0, .012]))] * n], lambda i, j: dye(.7, code))
def tail(M, x, y, z, ln, w_, code=DYE2):
    R = [[(x + s * w_ * (1 + .5 * t), y + .05 * t + .008 * math.sin(t * 6 + s), z - ln * t) for s in (-1, -.33, .33, 1)] for t in [i / 7 for i in range(8)]]
    M.grid(R, lambda i, j: dye(.8 + .2 * (j % 2), code), closed=False); M.grid([[(a, b - .006, c) for a, b, c in r] for r in R], lambda i, j: dye(.6, code), closed=False, flip=True)
def jewel(M, y, z): M.ball((0, y, z), (.012, .008, .016), (.45, .02, .03, PAINT), None, 8, 6); M.tube([(0, y, z + .012), (0, y - .012, z + .05), (0, y - .002, z + .10)], [.004, .006, .001], (*GOLD, PAINT), None, 5)
def h_mughal(M): wound(M, -.098, .038, .108, .130, 3.2, .016); M.ball((0, -.01, .03), (.055, .062, .04), (*GOLD, PAINT), None, 14, 6, (0, .5)); jewel(M, -.135, -.03)
def h_plain(M): wound(M, -.095, .030, .103, .124, 3, .014)
def h_rajput(M): wound(M, -.100, .062, .126, .144, 4.2, .026); tail(M, .02, .10, -.03, .34, .03)
def h_afghan(M): wound(M, -.092, .012, .122, .142, 2.6, .012); M.tube([(0, -.01, -.02), (0, -.01, .05), (0, -.01, .085)], [.075, .055, .012], (.50, .32, .10, PAINT), None, 12); tail(M, -.05, .11, -.03, .30, .035)
def h_deccan(M): wound(M, -.095, .020, .118, .138, 3.4, .03); M.ball((.01, .005, .03), (.05, .06, .035), dye(.9, DYE2), None, 12, 6, (0, .5))
def h_cap(M): M.ball((0, -.012, -.058), (.088, .110, .082), lambda i, j: (*GOLD, PAINT) if i > 6 else dye(.9, DYE2), None, 18, 8, (0, .5))
def h_helmet(M):
    M.ball((0, -.012, -.062), (.094, .116, .105), lambda i, j: (*GOLD, PAINT) if i >= 9 or j % 6 == 0 and i > 2 else (.88, .88, .92, STEEL), None, 24, 9, (0, .5)); M.tube([(0, -.012, .035), (0, -.012, .06), (0, -.012, .115)], [.014, .008, .001], (*GOLD, PAINT), None, 8); M.tube([(0, -.128, -.03), (0, -.136, -.08), (0, -.138, -.135)], [.006, .005, .009], (.9, .9, .9, STEEL), None, 6)
    for x in (-.045, .045): M.tube([(x, -.115, -.03), (x, -.125, .01), (x * 1.2, -.12, .085)], [.006, .007, .002], (*GOLD, PAINT), None, 5)
    A = [math.radians(-52 + 284 * j / 22) for j in range(23)]; R = [[((.095 + .05 * t) * math.cos(a), -.008 + (.114 + .045 * t) * math.sin(a), -.065 - .20 * t) for a in A] for t in [i / 6 for i in range(7)]]
    M.grid(R, lambda i, j: (.55, .55, .58, MAIL), closed=False, flip=True, uvs=(.55, .22)); M.grid([[(x * .985, y * .985, z) for x, y, z in r] for r in R], lambda i, j: (.2, .2, .22, MAIL), closed=False, uvs=(.55, .22))
def h_hat(M):
    M.tube([(0, -.012, -.05), (0, -.012, .02), (0, -.012, .05)], [.098, .088, .07], (.07, .05, .04, PAINT), None, 18); M.grid([[((.09 + .11 * t) * math.cos(TAU * j / 24), -.012 + (.11 + .11 * t) * math.sin(TAU * j / 24), -.05 + .02 * t * math.cos(2 * TAU * j / 24)) for j in range(24)] for t in (0, .5, 1, 1.0, .5, 0)], lambda i, j: (.07, .05, .04, PAINT))
    M.tube([(.09, .0, -.02), (.12, .06, .04), (.10, .14, .05), (.06, .2, .0)], [.004, .02, .022, .003], (.7, .66, .6, PAINT), None, 6)
def h_veil(M):
    A = [math.radians(-38 + 256 * j / 26) for j in range(27)]; R = []
    for i in range(15):
        t = i / 14; ph = min(1, t / .45) * math.pi / 2; dn = max(0, t - .45) / .55; r = math.sin(ph); R.append([((.094 * r + .075 * dn ** .8 + .012 * dn * math.sin(j * 1.3)) * math.cos(a), .004 + (.115 * r + .055 * dn + .012 * dn * math.cos(j * 1.7)) * math.sin(a) + .03 * dn, -.055 + .076 * math.cos(ph) - .44 * dn + (.05 * dn * math.sin(a))) for j, a in enumerate(A)])
    for r in R[:7]:
        for j in range(len(r)): pass
    M.grid(R, lambda i, j: (*GOLD, PAINT) if j in (0, 26) or i == 14 else dye(.8 + .2 * math.sin(j * 1.3), DYE2), closed=False, flip=True); M.grid([[(x * .975, y * .975, z - .003) for x, y, z in r] for r in R], lambda i, j: dye(.5, DYE2), closed=False)

# --- Weapons: grip at the origin, blade along +Z, edge towards -Y ------------------
ST = (.95, .95, 1., STEEL); BR = (*GOLD, PAINT)
def hilt(M):
    M.tube([(0, 0, -.065), (0, 0, -.02), (0, 0, .03), (0, 0, .075)], [.012, .016, .015, .012], (.10, .03, .02, PAINT), None, 8); M.ball((0, 0, .083), (.016, .058, .012), BR, None, 12, 6); M.ball((0, 0, -.077), (.036, .036, .008), BR, None, 14, 6); M.ball((0, 0, -.092), (.010, .010, .014), BR, None, 8, 6)
    M.tube([(0, -.05, .08), (0, -.066, .04), (0, -.062, -.03), (0, -.03, -.072)], .005, BR, None, 5)
def blade(M, L, w0, bend, tip=.18, thick=.004, two=False):
    R = []; n = 18
    for i in range(n + 1):
        t = i / n; z = .09 + L * t; y = bend * t * t - bend * .12 * t; w = w0 * (1 - .12 * t) if t < 1 - tip else w0 * .88 * (1 - ((t - 1 + tip) / tip) ** 2) + .0006
        R.append([(0, y - w, z), (thick, y - w * .1, z), (thick * .8, y + w * .75, z), (0, y + w, z), (-thick * .8, y + w * .75, z), (-thick, y - w * .1, z)])
    M.grid(R, lambda i, j: ST if j in (0, 1, 5) else shade(ST, .72))
def w_talwar(M): hilt(M); blade(M, .78, .021, .16)
def w_khanda(M): hilt(M); blade(M, .84, .026, 0, .10); M.tube([(0, .02, .10), (0, .026, .3), (0, .024, .5)], .004, BR, None, 5)
def w_shamshir(M): hilt(M); blade(M, .84, .017, .24, .25)
def pole(M, a, b, r=.013): M.tube([(0, 0, a), (0, 0, 0), (0, 0, b)], r, (*WOOD, PAINT), None, 8)
def w_spear(M): pole(M, -.75, 1.10); M.tube([(0, 0, 1.06), (0, 0, 1.12)], .02, BR, None, 8); R = [[(0, -w, z), (.006, 0, z), (0, w, z), (-.006, 0, z)] for z, w in ((1.11, .010), (1.18, .026), (1.26, .022), (1.42, .001))]; M.grid(R, lambda i, j: ST); M.ball((0, 0, 1.05), (.028, .028, .04), (.45, .03, .03, PAINT), None, 8, 6)
def w_axe(M):
    pole(M, -.14, .66, .014); M.tube([(0, 0, .48), (0, 0, .64)], .022, BR, None, 8); R = [[(-.010 + .0095 * t, -.015 - .13 * t, .56 - (.03 + .075 * t * t)), (.010 - .0095 * t, -.015 - .13 * t, .56 - (.03 + .075 * t * t)), (.010 - .0095 * t, -.015 - .13 * t, .56 + (.03 + .075 * t * t)), (-.010 + .0095 * t, -.015 - .13 * t, .56 + (.03 + .075 * t * t))] for t in (0, .25, .5, .75, 1)]
    M.grid(R, lambda i, j: ST if i > 2 else shade(ST, .6)); M.tube([(0, .01, .56), (0, .05, .56), (0, .09, .55)], [.012, .010, .001], ST, None, 6)
def w_mace(M):
    M.tube([(0, 0, -.12), (0, 0, .30), (0, 0, .56)], .013, shade(ST, .7), None, 8); M.ball((0, 0, .60), (.036, .036, .055), ST, None, 12, 8); M.ball((0, 0, .67), (.012, .012, .02), BR, None, 8, 6)
    for k in range(8): a = TAU * k / 8; c, s_ = math.cos(a), math.sin(a); M.grid([[(c * r - s_ * .003, s_ * r + c * .003, z), (c * r + s_ * .003, s_ * r - c * .003, z)] for r, z in ((.03, .54), (.062, .575), (.066, .61), (.03, .66))] , lambda i, j: ST, closed=True)
def w_bow(M):
    P = [(0, .03, -.55), (0, -.06, -.50), (0, -.13, -.36), (0, -.10, -.18), (0, 0, 0), (0, -.10, .18), (0, -.13, .36), (0, -.06, .50), (0, .03, .55)]; P = [(0, -y - .0, z) for _, y, z in P]; M.tube(P, [.006, .010, .014, .015, .013, .015, .014, .010, .006], lambda i, j: BR if i in (1, 9) else ((.10, .03, .02, PAINT) if i in (5, 4, 6) else (.30, .10, .04, PAINT)), None, 8)
def w_arrow(M):
    M.tube([(0, 0, 0), (0, 0, .74)], .004, (.45, .32, .18, PAINT), None, 5); M.tube([(0, 0, .74), (0, 0, .76), (0, 0, .80)], [.004, .009, .001], ST, None, 5)
    for k in range(3): a = TAU * k / 3; M.grid([[(0, 0, z), (math.cos(a) * r, math.sin(a) * r, z - .01)] for z, r in ((.02, .016), (.06, .018), (.13, .003))], lambda i, j: (.7, .66, .6, PAINT))
def w_quiver(M): M.tube([(0, 0, -.28), (0, 0, 0), (0, 0, .22)], [.035, .045, .055], (.20, .06, .03, PAINT), None, 10); [M.tube([(math.cos(k) * .025, math.sin(k) * .025, .1), (math.cos(k) * .035, math.sin(k) * .035, .34)], .008, (.7, .66, .6, PAINT), None, 4) for k in range(6)]

# --- Shields: middle at the origin, front towards -Y ---------------------------------
def dish(M, r, depth, col, rim, boss, star=False):
    R = []; n = 32
    for i in range(9): t = i / 8; R.append([(r * t * math.cos(TAU * j / n), -depth * (1 - t * t) + (.012 if i == 8 else 0), r * t * math.sin(TAU * j / n)) for j in range(n)])
    M.grid(R, lambda i, j: rim if i >= 7 else (BR if star and i in (3, 4) and j % 4 == 0 else shade(col, .8 + .2 * i / 8))); M.grid([[(x, y + .010, z) for x, y, z in q] for q in R], lambda i, j: (*LEATHER, PAINT), flip=True)
    for k in range(4): a = math.pi / 4 + k * math.pi / 2; M.ball((r * .42 * math.cos(a), -depth * .85, r * .42 * math.sin(a)), (.03, .018, .03), boss, None, 10, 6)
def s_hide(M): dish(M, .25, .07, (.055, .03, .02, PAINT), (.14, .06, .03, PAINT), BR)
def s_steel(M): dish(M, .27, .08, (.85, .85, .9, STEEL), BR, BR, True)
def s_dyed(M): dish(M, .29, .075, dye(.95, DYE2), BR, (.85, .85, .9, STEEL), True)
def s_small(M): dish(M, .17, .05, (.8, .8, .85, STEEL), BR, BR)

if __name__ == '__main__':
    only = os.environ.get('ONLY', '')
    J = dict(m_kurta=('m', 'kurta'), m_jama=('m', 'jama'), m_padded=('m', 'padded'), m_mail=('m', 'jama', True, True, 'mail', .82), m_plate=('m', 'jama', True, True, 'plate', .85), f_jama=('f', 'jama'), f_mail=('f', 'jama', True, True, 'mail', .85), f_ghagra=('f', 'ghagra', True, False))
    if only != 'things':
        for k, a in J.items(): body(k, *a)
    if only != 'bodies':
        for k, fn in list(globals().items()):
            if k[:2] in ('h_', 'w_', 's_') and callable(fn): thing({'h': 'hat_', 'w': 'arm_', 's': 'shield_'}[k[0]] + k[2:], fn)
    if len(sys.argv) > 3:
        bpy.ops.wm.read_factory_settings(use_empty=True); HP = sys.argv[4]; ims = {}
        C = {'dye': [(.72, .62, .46), (.30, .07, .05), (.62, .30, .06), (.14, .20, .32), (.55, .50, .42), (.35, .05, .10), (.10, .22, .16), (.62, .12, .16)], 'dye2': [(.55, .06, .05), (.75, .45, .08), (.45, .04, .03), (.70, .55, .3), (.05, .25, .15), (.75, .5, .1), (.6, .1, .05), (.75, .42, .06)]}
        def fix(o, i, tone):
            ca = o.data.color_attributes.get('Color') or o.data.color_attributes[0]; a = np.empty(len(ca.data) * 4, np.float32); ca.data.foreach_get('color', a); a = a.reshape(-1, 4); c = np.round(a[:, 3] * 5)
            for code, m_ in ((1, tone), (2, C['dye'][i % 8]), (3, C['dye2'][i % 8]), (4, (.55, .55, .6)), (5, (.6, .62, .68))): a[c == code, :3] *= m_
            a[:, 3] = 1; ca.data.foreach_set('color', a.ravel()); mt = bpy.data.materials.new('p'); mt.use_nodes = True; nt = mt.node_tree; vc = nt.nodes.new('ShaderNodeVertexColor'); vc.layer_name = ca.name; nt.links.new(vc.outputs[0], nt.nodes['Principled BSDF'].inputs[0]); nt.nodes['Principled BSDF'].inputs['Roughness'].default_value = .7; o.data.materials.clear(); o.data.materials.append(mt)
        def load(f): b = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=f); return [o for o in bpy.data.objects if o not in b]
        hats = ['mughal', 'plain', 'rajput', 'helmet', 'helmet', 'veil', 'afghan', 'veil']; heads = ['m1', 'm2', 'm3', 'm5', 'm4', 'f1', 'f3', 'f2']
        for i, k in enumerate(J):
            x = i * .95 - 3.3; N = load(f'{OUT}/{k}.glb'); ar = next(o for o in N if o.type == 'ARMATURE'); ar.location.x = x; hz = ar.data.bones['Head'].head_local.z
            for o in N:
                if o.type == 'MESH' and 'cosph' not in o.name: fix(o, i, (.4, .21, .12))
                elif o.type == 'MESH': o.hide_render = True
            for sd, q in (('l', 1), ('r', -1)):
                pb = ar.pose.bones['upperarm_' + sd]; pb.rotation_mode = 'XYZ'; pb.rotation_euler = (0, 0, 0); from mathutils import Matrix; mw = pb.matrix.copy(); pb.matrix = Matrix.Translation(mw.translation) @ Matrix.Rotation(q * 1.12, 4, 'Y') @ Matrix.Translation(-mw.translation) @ mw; bpy.context.view_layer.update()
            top = Vector((x, .035, hz + (.245 if k[0] == 'm' else .225)))
            for o in load(f'{HP}/head_{heads[i]}.glb'):
                o.location = top; mt = bpy.data.materials.new('f'); mt.use_nodes = True; t = mt.node_tree.nodes.new('ShaderNodeTexImage'); t.image = bpy.data.images.load(f'{HP}/face_{heads[i]}.jpg'); mt.node_tree.links.new(t.outputs[0], mt.node_tree.nodes['Principled BSDF'].inputs[0]); o.data.materials[0] = mt
            for o in load(f'{OUT}/hat_{hats[i]}.glb'): o.location = top; fix(o, i, (1, 1, 1))
        for i, k in enumerate(['talwar', 'khanda', 'shamshir', 'spear', 'axe', 'mace', 'bow', 'arrow', 'quiver']):
            for o in load(f'{OUT}/arm_{k}.glb'): o.location = (-3.3 + i * .35, 0, 2.6); o.rotation_euler = (0, 0, math.pi / 2); fix(o, i, (1, 1, 1))
        for i, k in enumerate(['hide', 'steel', 'dyed', 'small']):
            for o in load(f'{OUT}/shield_{k}.glb'): o.location = (.3 + i * .65, 0, 2.7); fix(o, i, (1, 1, 1))
        for i, k in enumerate(['deccan', 'cap', 'hat']):
            for o in load(f'{OUT}/hat_{k}.glb'): o.location = (2.75 + i * .42, 0, 2.7); fix(o, i, (1, 1, 1))
        sc = bpy.context.scene; sc.render.engine = 'CYCLES'; sc.cycles.samples = 10; sc.render.resolution_x = 1900; sc.render.resolution_y = 1000; w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (.5, .55, .65, 1)
        bpy.ops.object.light_add(type='SUN', rotation=(.8, .2, .6)); bpy.context.object.data.energy = 3.4
        bpy.ops.object.camera_add(location=(0, -9, 1.75), rotation=(math.pi / 2, 0, 0)); c = bpy.context.object; c.data.type = 'ORTHO'; c.data.ortho_scale = 7.6; sc.camera = c; sc.render.filepath = sys.argv[3]; bpy.ops.render.render(write_still=True)
