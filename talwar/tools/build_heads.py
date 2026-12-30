"""Heads from the MakeHuman base mesh (CC0), coloured per vertex. python build_heads.py <makehuman data folder> <out folder> [preview.png]
Alpha of the vertex colour says what it is: 0 as painted, .2 skin, .4 first dye, .6 second dye, .8 mail, 1 steel."""
import bpy, sys, os, math
import numpy as np
D, OUT = sys.argv[1], sys.argv[2]
TONE = {'m1': (.40, .21, .12), 'm2': (.33, .165, .092), 'm3': (.54, .315, .195), 'm4': (.40, .22, .13), 'm5': (.115, .06, .038), 'm6': (.66, .41, .30), 'm7': (.27, .13, .072), 'm8': (.45, .245, .14),
        'f1': (.45, .245, .145), 'f2': (.30, .15, .085), 'f3': (.58, .35, .225)}      # linear; people.gd has the same numbers for the hands
V, VT, FT, G, g = [], [], {}, {}, ''
for l in open(D + '/3dobjs/base.obj'):
    if l[:2] == 'v ': V.append([float(x) for x in l.split()[1:]])
    elif l[:2] == 'g ': g = l.split()[1]
    elif l[:3] == 'vt ': VT.append([float(x) for x in l.split()[1:3]])
    elif l[:2] == 'f ':
        G.setdefault(g, []).append([int(p.split('/')[0]) - 1 for p in l.split()[1:]]); FT.setdefault(g, []).append([int(p.split('/')[1]) - 1 for p in l.split()[1:]])
VT = np.array(VT)
V = np.array(V)
def target(n):
    d = np.zeros_like(V)
    for l in open(f'{D}/targets/{n}.target'):
        if l[0] in '#\n': continue
        p = l.split(); d[int(p[0])] = [float(x) for x in p[1:4]]
    return d
def both(n): return target(n % 'l') + target(n % 'r')
def size(*ns): return sum(np.linalg.norm(target(n), axis=1) for n in ns)
HEAD = 5.72       # cut at the base of the neck
SK, PLAIN, A, B = .2, 0., .4, .6

def smooth(x, a, b): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)

def tuck(P):
    """The neck narrows and runs down inside the collar."""
    t = smooth(6.12 - V[:, 1], 0, .36) * (V[:, 1] < 6.2) * (np.abs(V[:, 0]) < .8); ring = (V[:, 1] > HEAD) & (V[:, 1] < HEAD + .25) & (np.abs(V[:, 0]) < .66); cz = P[ring][:, 2].mean()
    P[:, 0] *= 1 - .20 * t; P[:, 2] = cz + (P[:, 2] - cz) * (1 - .24 * t); P[:, 1] -= .75 * t; return P

def build(name, sex, mix, extra, hair=(.03, .02, .017), beard=0., moustache=0., old=0., stubble=.0, scalp=True, kajal=0., long=False, age_grey=0., bindi_=False):
    P = V.copy()
    for race, k in mix.items():
        P += target(f'macrodetails/{race}-{sex}-young') * k * (1 - old) + (target(f'macrodetails/{race}-{sex}-old') * k * old if old else 0)
    P += target(f'macrodetails/universal-{sex}-young-averagemuscle-averageweight') * (1 - old) + (target(f'macrodetails/universal-{sex}-old-averagemuscle-averageweight') * old if old else 0)
    for n, k in extra.items(): P += (both(n) if '%s' in n else target(n)) * k
    P = tuck(P)
    eye = P[np.unique(np.concatenate([np.array(f) for f in G['helper-l-eye']]))]; ec = eye.mean(0); er = (eye.max(0) - eye.min(0)).max() / 2
    F = [f for f in G['body'] if V[f][:, 1].min() > HEAD and (V[f][:, 1].mean() > 6.3 or np.abs(V[f][:, 0]).max() < .66)]
    x, y, z = P[:, 0], P[:, 1], P[:, 2]
    lips = size('mouth/mouth-upperlip-volume-incr', 'mouth/mouth-lowerlip-volume-incr'); lips = np.clip(lips / lips.max() * 1.7 - .25, 0, 1)
    mouth = P[lips > .8].mean(0); nose = P[np.argmax(np.where(np.abs(V[:, 0]) < .1, V[:, 2] * (V[:, 1] > 6.7) * (V[:, 1] < 7.4) , 0))]
    chin = P[(np.abs(V[:, 0]) < .08) & (V[:, 2] > .9) & (V[:, 1] > 6.0) & (V[:, 1] < 6.5)][:, 1].min()
    L = lips; chinv = chin
    def paint(P, lips, fine):
        """Colour and skin share at points on the face. fine: noise 0-1 for each point, for strands."""
        x, y, z = P[:, 0], P[:, 1], P[:, 2]; ax = np.abs(x); n = len(P); col = np.ones((n, 3))
        cheek = np.exp(-(((ax - .42) / .2) ** 2 + ((y - nose[1]) / .2) ** 2 + ((z - 1.05) / .35) ** 2)); col *= 1 - cheek[:, None] * np.array([.0, .12, .14])
        sock = np.exp(-(((ax - ec[0]) / .22) ** 2 + ((y - ec[1] - .02) / .11) ** 2)) * (z > .7); col *= 1 - sock[:, None] * np.array([.26, .32, .32])
        under = smooth(chinv + .12 - y, 0, .5) * smooth(z, -.4, .8); col *= 1 - under[:, None] * .25
        ntip = np.exp(-((P - nose) ** 2).sum(1) / .03); col *= 1 - ntip[:, None] * np.array([0, .08, .08])
        fold = np.exp(-((ax - .16 - (nose[1] - y) * .55) / .028) ** 2) * smooth(nose[1] + .02 - y, 0, .05) * smooth(y - mouth[1], 0, .1) * (z > .9); col *= 1 - fold[:, None] * (.16 + .3 * old)
        lipc = np.array([.74, .42, .40]) if sex == 'male' else np.array([.80, .24, .24]); col = col * (1 - lips[:, None]) + lipc * lips[:, None]
        gap = np.exp(-((y - mouth[1]) / .012) ** 2) * (ax < .27) * (z > .95); col *= 1 - gap[:, None] * .6
        col *= (.96 + .08 * fine)[:, None]
        by = ec[1] + .19 + .045 * np.exp(-((ax - .36) / .14) ** 2) - .07 * smooth(ax, .42, .62)
        th = (.042 if sex == 'male' else .026) * (1 - .55 * smooth(ax, .36, .58))
        H = np.exp(-((y - by) / th) ** 4) * smooth(ax, .06, .12) * (1 - smooth(ax, .54, .62)) * (z > .6) * (.8 + .5 * fine)
        side = smooth(ax, .28, .55); ear = np.exp(-(((ax - .78) / .13) ** 2 + ((y - ec[1] + .1) / .32) ** 2 + ((z - .22) / .3) ** 2)) > .5
        ed = (fine - .5) * .09
        b = smooth((mouth[1] - .02 + side * .46) - y + ed, -.04, .08) * smooth(z + ed, -.05, .12) * smooth(y + ed, chinv - .20, chinv - .07) * (1 - np.clip(lips * 1.5, 0, 1)) * (~ear)
        m = np.exp(-((y - (mouth[1] + .125 - .12 * smooth(ax, .1, .38))) / .058) ** 4) * (1 - smooth(ax + ed, .28, .40)) * (z > 1.) * (1 - np.clip(lips * 1.3, 0, 1)) * smooth(ax, -.02, .03)
        kb, km = (max(beard, stubble * .6), max(moustache, stubble * .7)); H = np.maximum(H, np.maximum(b * kb * (.6 + .8 * fine if beard else .8), m * km * (.7 + .6 * fine)))
        line = ec[1] + .64 - 1.3 * smooth(.72 - z, 0, 1.0)
        if sex == 'female': line = line - .07 - .16 * smooth(ax, .25, .6)
        cap = smooth(y - line + ed, -.05, .06) * (~ear) if scalp else np.zeros(n); H = np.clip(np.maximum(H, cap), 0, 1)
        if sex == 'female': col *= 1 - ((0 * ax))[:, None]
        if kajal:
            lid = np.exp(-(np.abs(np.hypot((ax - ec[0]) / .165, (y - ec[1]) / .075) - 1) / .16) ** 2) * (z > .9); col *= 1 - (lid * kajal)[:, None] * .85
        if bindi_: bindi = np.hypot(x, y - ec[1] - .24) < .03; col[bindi & (z > .8)] = [.75, .05, .05]
        hc = (np.array(hair) * (1 - age_grey) + np.array([.26, .25, .235]) * age_grey) * (.55 + .9 * fine)[:, None]
        k = H[:, None]; return np.concatenate([col * np.array(TONE[name]) * (1 - k) + hc * k, 1 - k], 1), cap, b, m
    fine0 = np.random.default_rng(4).random(len(P)) * .2 + .4; _, cap, bearded, mo = paint(P, lips, fine0); P0 = P.copy()
    # hair stands off the skin
    N = np.zeros((len(P), 3))
    for f in F:
        a = np.cross(P[f[1]] - P[f[0]], P[f[2]] - P[f[0]])
        for i in f: N[i] += a
    N /= np.maximum(np.linalg.norm(N, axis=1), 1e-9)[:, None]
    lift = cap * (.08 if sex == 'male' else (.25 - .15 * np.exp(-(P[:, 0] / .06) ** 2))) + bearded * beard * .085 + mo * moustache * .06; P = P + N * lift[:, None]
    if beard > .8: P[:, 1] -= bearded * smooth(z, .7, 1.2) * .12 * beard
        # paint the picture: every dot of the face map is coloured by where it sits on the head
    N_ = 1024; TB = {tuple(f): t for f, t in zip(G['body'], FT['body'])}; tf = [TB[tuple(f)] for f in F]; uv = VT[np.array(tf)]; lo = uv.reshape(-1, 2).min(0); hi = uv.reshape(-1, 2).max(0)
    wrong = (uv.max(1) - uv.min(1)).max(1) > .3; sc_ = (.80) / (hi - lo); im = np.zeros((N_, N_, 4), np.float32); im[..., :3] = TONE[name]; im[..., 3] = 1; done = np.zeros((N_, N_), bool)
    PX, PP, PL = [], [], []
    for f, q in zip(F, uv):
        q = (q - lo) * sc_ * N_
        for t in ((0, 1, 2), (0, 2, 3)):
            a, b, c = q[list(t)]; x0, y0 = np.floor(np.minimum(np.minimum(a, b), c) - 1.5).astype(int); x1, y1 = np.ceil(np.maximum(np.maximum(a, b), c) + 1.5).astype(int)
            if x1 - x0 > 200: continue
            gx, gy = np.meshgrid(np.arange(max(x0, 0), min(x1, N_)), np.arange(max(y0, 0), min(y1, N_))); d = (b[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (b[1] - a[1])
            if abs(d) < 1e-9: continue
            w1 = ((gx + .5 - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (gy + .5 - a[1])) / d; w2 = ((b[0] - a[0]) * (gy + .5 - a[1]) - (gx + .5 - a[0]) * (b[1] - a[1])) / d; w0 = 1 - w1 - w2
            ok = np.minimum(np.minimum(w0, w1), w2) > -.35; w = np.stack([w0[ok], w1[ok], w2[ok]], 1); ii = [f[k] for k in t]
            PX.append(np.stack([gy[ok], gx[ok]], 1)); PP.append(w @ P0[ii]); PL.append(np.clip(w @ L[ii], 0, 1))
    PX, PP, PL = np.concatenate(PX), np.concatenate(PP), np.concatenate(PL)
    r = np.random.default_rng(7).random((N_, N_)); r = (r + np.roll(r, 1, 0) + np.roll(r, 2, 0) + np.roll(r, 3, 0) + np.roll(r, 4, 0)) / 5; r = np.clip((r - .5) * 2.2 + .5, 0, 1)
    im[PX[:, 0], PX[:, 1]] = paint(PP, PL, r[PX[:, 0], PX[:, 1]])[0]
    # swatches along the top for eyes, hair and gold
    hcol = np.array(hair) * (1 - age_grey) + np.array([.33, .32, .30]) * age_grey; SW = [(.50, .46, .42), (.02, .012, .008), (.042, .020, .010), (.004, .003, .003), tuple(hcol * .9), (.75, .45, .12)]
    for i, k in enumerate(SW): im[N_ - 90:, i * 90:(i + 1) * 90] = (*k, 0)
    for i in range(90): im[N_ - 90 + i, 360:450, :3] = hcol * (.5 + r[i, 100:190, None] * 1.1)
    srgb = np.where(im[..., :3] < .0031308, im[..., :3] * 12.92, 1.055 * np.maximum(im[..., :3], 1e-6) ** (1 / 2.4) - .055)
    from PIL import Image
    os.makedirs(OUT, exist_ok=True); Image.fromarray((np.clip(srgb, 0, 1) * 255).astype('uint8')[::-1]).resize((512, 512), Image.LANCZOS).save(f'{OUT}/face_{name}.jpg', quality=92)
    sw = lambda i: ((i * 90 + 45) / N_, (N_ - 45) / N_)
    verts, faces, uvs = [], [], []
    def add(pv, fs, us):
        o = len(verts); verts.extend(pv); faces.extend([[i + o for i in f] for f in fs]); uvs.extend(us)
    use = np.unique(np.concatenate([np.array(f) for f in F])); idx = {int(u): i for i, u in enumerate(use)}
    add(P[use].tolist(), [[idx[i] for i in f] for f in F], [[tuple((VT[k] - lo) * sc_) for k in t] for t in tf])
    def ball(c, rad, col, sg=10, rg=7):
        pv, fs, us = [], [], []
        for i in range(rg + 1):
            for j in range(sg):
                t = math.pi * i / rg; f = 2 * math.pi * j / sg; pv.append([c[0] + rad[0] * math.sin(t) * math.cos(f), c[1] + rad[1] * math.cos(t), c[2] + rad[2] * math.sin(t) * math.sin(f)])
        for i in range(rg):
            for j in range(sg): fs.append([i * sg + j, i * sg + (j + 1) % sg, (i + 1) * sg + (j + 1) % sg, (i + 1) * sg + j])
        add(pv, fs, [[(sw(col)[0], sw(col)[1] + (.03 * math.sin(k * 2.4)))] * 4 for k in range(len(fs))])
    for s in (-1, 1):
        c = np.array([ec[0] * s, ec[1], ec[2]]); R = 14; pv, fs, us = [], [], []
        for i in range(R + 1):
            t = math.pi * .62 * i / R
            for j in range(14):
                f = 2 * math.pi * j / 14; pv.append((c + er * .985 * np.array([math.sin(t) * math.cos(f), math.sin(t) * math.sin(f), math.cos(t)])).tolist())
        for i in range(R):
            k = 3 if i < 1 else (2 if i < 3 else (1 if i < 4 else 0))
            for j in range(14): fs.append([i * 14 + j, i * 14 + (j + 1) % 14, (i + 1) * 14 + (j + 1) % 14, (i + 1) * 14 + j][::-1]); us.append([sw(k)] * 4)
        add(pv, fs, us)
        if sex == 'female': ball([.80 * s, ec[1] - .42, .2], [.035, .06, .035], 5, 8, 5)
    if long:
        ball([0, ec[1] + .05, -.85], [.34, .32, .22], 4, 12, 8)
        for i in range(11): ball([.05 * (-1) ** i, ec[1] - .28 - i * .23, -.92 - .035 * i], [.15 - .006 * i, .17, .12], 4, 8, 6)
    vs = np.array(verts); top = P[use][:, 1].max(); vs = np.stack([vs[:, 0], -vs[:, 2], vs[:, 1] - top], 1) * .1 * (1.03 if sex == 'male' else 1.0)
    me = bpy.data.meshes.new(name); me.from_pydata(vs.tolist(), [], faces); o = bpy.data.objects.new(name, me); bpy.context.collection.objects.link(o)
    ul = me.uv_layers.new(name='UV'); ul.data.foreach_set('uv', np.array([c for f in uvs for c in f], np.float32).ravel())
    for p in me.polygons: p.use_smooth = True
    m = bpy.data.materials.get('People') or bpy.data.materials.new('People'); me.materials.append(m)
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active = o
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.normals_make_consistent(inside=False); bpy.ops.object.mode_set(mode='OBJECT')
    print(name, len(faces), 'eye', ((ec - [0, top, 0]) * .1).round(3), 'low', vs[:, 2].min().round(3))
    return o

bpy.ops.wm.read_factory_settings(use_empty=True)
IN = {'caucasian': .62, 'asian': .16, 'african': .22}
T = {}
T['m1'] = build('m1', 'male', IN, {'nose/nose-hump-incr': .35, 'nose/nose-scale-depth-incr': .25, 'eyes/%s-eye-scale-incr': .25, 'neck/neck-scale-horiz-incr': .3}, moustache=1, stubble=.25)
T['m2'] = build('m2', 'male', {'caucasian': .5, 'asian': .15, 'african': .35}, {'head/head-square': .5, 'chin/chin-width-incr': .4, 'nose/nose-scale-horiz-incr': .3, 'neck/neck-scale-horiz-incr': .5}, moustache=1, beard=1)
T['m3'] = build('m3', 'male', {'caucasian': .85, 'asian': .1, 'african': .05}, {'nose/nose-hump-incr': .7, 'nose/nose-point-down': .4, 'head/head-oval': .5, 'cheek/%s-cheek-volume-decr': .5}, moustache=1, beard=1)
T['m4'] = build('m4', 'male', IN, {'nose/nose-hump-incr': .4, 'head/head-fat-incr': .2}, moustache=1, beard=1, old=.75, age_grey=.9)
T['m5'] = build('m5', 'male', {'african': 1.}, {'neck/neck-scale-horiz-incr': .5}, moustache=.0, beard=.0, stubble=.5)
T['m6'] = build('m6', 'male', {'caucasian': 1.}, {'nose/nose-hump-incr': .2, 'head/head-rectangular': .4}, hair=(.16, .075, .03), moustache=1, beard=0, stubble=.2)
W = {'eyes/%s-eye-scale-incr': .45, 'mouth/mouth-lowerlip-volume-incr': .3}
T['m7'] = build('m7', 'male', {'caucasian': .4, 'asian': .2, 'african': .4}, {'nose/nose-scale-horiz-incr': .3, 'head/head-round': .3}, moustache=1, stubble=.5)
T['m8'] = build('m8', 'male', IN, {'chin/chin-prominent-incr': .4, 'head/head-oval': .3, 'eyes/%s-eye-scale-incr': .3}, moustache=.0, stubble=.35)
T['f1'] = build('f1', 'female', IN, {**W, 'head/head-oval': .4}, kajal=.9, long=True)
T['f2'] = build('f2', 'female', {'caucasian': .5, 'asian': .2, 'african': .3}, {**W, 'nose/nose-scale-horiz-incr': .2, 'head/head-round': .3}, kajal=.8, long=True, bindi_=True)
T['f3'] = build('f3', 'female', {'caucasian': .75, 'asian': .25}, {**W, 'nose/nose-hump-incr': .3, 'cheek/%s-cheek-bones-incr': .4}, kajal=.6, long=True, hair=(.06, .03, .018))
os.makedirs(OUT, exist_ok=True)
for n, o in T.items():
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=f'{OUT}/head_{n}.glb', export_format='GLB', use_selection=True, export_animations=False, export_yup=True)
if len(sys.argv) > 3:
    for k, o in T.items():
        m = bpy.data.materials.new(k); m.use_nodes = True; nt = m.node_tree; t = nt.nodes.new('ShaderNodeTexImage'); t.image = bpy.data.images.load(f'{OUT}/face_{k}.jpg')
        b = nt.nodes['Principled BSDF']; b.inputs['Roughness'].default_value = .6; nt.links.new(t.outputs['Color'], b.inputs['Base Color']); o.data.materials[0] = m
    for i, o in enumerate(T.values()): o.location = ((i % 6) * .26, 0, -(i // 6) * .42); o.rotation_euler = (0, 0, -.45 if i % 2 else 0)
    sc = bpy.context.scene; sc.render.engine = 'CYCLES'; sc.cycles.samples = 12; sc.render.resolution_x = 1500; sc.render.resolution_y = 900; w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (.5, .55, .65, 1)
    bpy.ops.object.light_add(type='SUN', rotation=(.8, .2, .6)); bpy.context.object.data.energy = 3.2
    bpy.ops.object.camera_add(location=(.6, -5, -.36), rotation=(math.pi / 2, 0, 0)); c = bpy.context.object; c.data.type = 'ORTHO'; c.data.ortho_scale = 1.7; sc.camera = c; sc.render.filepath = sys.argv[3]; bpy.ops.render.render(write_still=True)
