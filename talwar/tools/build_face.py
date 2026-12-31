"""The faces you can sculpt: one man's head and one woman's, from the MakeHuman base mesh (CC0), with a shape for every slider,
and pictures that say where hair, lips, scars and paint go. python build_face.py <makehuman data folder> <out folder>"""
import os, sys
src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'build_heads.py')).read()
exec(src[:src.index('def build(')])
from PIL import Image
half = lambda a, b: (a - b) * .5
def pair(up, down): return half(up, down)
def T(n): return both(n) if '%s' in n else target(n)
def macro(race, sex, age): return target(f'macrodetails/{race}-{sex}-{age}')
def shapes(sex):
    young = {r: macro(r, sex, 'young') for r in ('caucasian', 'asian', 'african')}
    base = young['caucasian'] * .62 + young['asian'] * .16 + young['african'] * .22
    mid = target(f'macrodetails/universal-{sex}-young-averagemuscle-averageweight')
    old = macro('caucasian', sex, 'old') * .62 + macro('asian', sex, 'old') * .16 + macro('african', sex, 'old') * .22 + target(f'macrodetails/universal-{sex}-old-averagemuscle-averageweight')
    p = lambda a, b, k=1.: (T(a) - T(b)) * .5 * k
    S = dict(
        north=young['caucasian'] - base, east=young['asian'] - base, south=young['african'] - base, age=(old - base - mid),
        long=p('head/head-oval', 'head/head-round', 1.6) + p('head/head-scale-vert-incr', 'head/head-scale-vert-decr', .5), full=p('head/head-fat-incr', 'head/head-fat-decr', 1.2),
        jaw=p('head/head-square', 'head/head-invertedtriangular', 1.3) + p('chin/chin-width-incr', 'chin/chin-width-decr', .8), chin=p('chin/chin-prominent-incr', 'chin/chin-prominent-decr', 1.3), chinlong=p('chin/chin-height-incr', 'chin/chin-height-decr', .9),
        bones=p('cheek/%s-cheek-bones-incr', 'cheek/%s-cheek-bones-decr', 1.5), hollow=p('cheek/%s-cheek-volume-decr', 'cheek/%s-cheek-volume-incr', 1.4),
        nosewide=p('nose/nose-scale-horiz-incr', 'nose/nose-scale-horiz-decr', 1.) + p('nose/nose-flaring-incr', 'nose/nose-flaring-decr', .6), noselong=p('nose/nose-scale-vert-incr', 'nose/nose-scale-vert-decr', .9) + p('nose/nose-scale-depth-incr', 'nose/nose-scale-depth-decr', .7),
        hump=p('nose/nose-hump-incr', 'nose/nose-hump-decr', 1.5), tip=p('nose/nose-point-down', 'nose/nose-point-up', 1.2),
        mouth=p('mouth/mouth-scale-horiz-incr', 'mouth/mouth-scale-horiz-decr', 1.), lips=p('mouth/mouth-upperlip-volume-incr', 'mouth/mouth-upperlip-volume-decr', 1.2) + p('mouth/mouth-lowerlip-volume-incr', 'mouth/mouth-lowerlip-volume-decr', 1.2), smile=p('mouth/mouth-angles-up', 'mouth/mouth-angles-down', 1.),
        eyes=p('eyes/%s-eye-scale-incr', 'eyes/%s-eye-scale-decr', .8), slant=p('eyes/%s-eye-corner2-up', 'eyes/%s-eye-corner2-down', 1.2), apart=p('eyes/%s-eye-trans-out', 'eyes/%s-eye-trans-in', .8), lids=p('eyes/%s-eye-height2-decr', 'eyes/%s-eye-height2-incr', .8),
        brow=p('forehead/forehead-nubian-decr', 'forehead/forehead-nubian-incr', .9) + p('eyebrows/eyebrows-trans-down', 'eyebrows/eyebrows-trans-up', .9), ears=p('ears/%s-ear-scale-incr', 'ears/%s-ear-scale-decr', .9) + p('ears/%s-ear-wing-incr', 'ears/%s-ear-wing-decr', .7))
    return base + mid, S

def make(name, sex):
    fem = sex == 'female'; b0, S = shapes(sex); P = V + b0 + T('nose/nose-hump-incr') * .25 + T('eyes/%s-eye-scale-incr') * (.40 if fem else .2) + (T('neck/neck-scale-horiz-incr') * .3 if not fem else T('mouth/mouth-lowerlip-volume-incr') * .25)
    P = tuck(P)
    EH = np.unique(np.concatenate([np.array(f) for f in G['helper-l-eye']])); eye = P[EH]; ec = eye.mean(0); er = (eye.max(0) - eye.min(0)).max() / 2
    F = [f for f in G['body'] if V[f][:, 1].min() > HEAD and (V[f][:, 1].mean() > 6.3 or np.abs(V[f][:, 0]).max() < .66)]
    lips = size('mouth/mouth-upperlip-volume-incr', 'mouth/mouth-lowerlip-volume-incr'); lips = np.clip(lips / lips.max() * 1.7 - .25, 0, 1)
    mouth = P[lips > .8].mean(0); nose = P[np.argmax(np.where(np.abs(V[:, 0]) < .1, V[:, 2] * (V[:, 1] > 6.7) * (V[:, 1] < 7.4), 0))]
    chin = P[(np.abs(V[:, 0]) < .08) & (V[:, 2] > .9) & (V[:, 1] > 6.0) & (V[:, 1] < 6.5)][:, 1].min()
    g = lambda d, w: np.exp(-(d / w) ** 2)
    def paint(P, lips, fine):
        x, y, z = P.T; ax = np.abs(x); n = len(P); col = np.ones((n, 3)); front = smooth(z, .55, .95)
        col *= 1 - (g(ax - .42, .2) * g(y - nose[1], .2) * g(z - 1.05, .35))[:, None] * np.array([.0, .12, .14])
        col *= 1 - (g(ax - ec[0], .22) * g(y - ec[1] - .02, .11) * (z > .7))[:, None] * np.array([.20, .26, .26])
        col *= 1 - (smooth(chin + .12 - y, 0, .5) * smooth(z, -.4, .8))[:, None] * .22
        col *= 1 - np.exp(-((P - nose) ** 2).sum(1) / .03)[:, None] * np.array([0, .08, .08])
        fold = g(ax - .16 - (nose[1] - y) * .55, .028) * smooth(nose[1] + .02 - y, 0, .05) * smooth(y - mouth[1], 0, .1) * (z > .9); col *= 1 - fold[:, None] * .14
        gap = g(y - mouth[1], .012) * (ax < .27) * (z > .95); col *= 1 - gap[:, None] * .6
        col *= (.96 + .08 * fine)[:, None]
        by = ec[1] + .19 + .045 * g(ax - .36, .14) - .07 * smooth(ax, .42, .62); th = (.026 if fem else .042) * (1 - .55 * smooth(ax, .36, .58))
        brow = np.exp(-((y - by) / th) ** 4) * smooth(ax, .06, .12) * (1 - smooth(ax, .54, .62)) * (z > .6) * (.8 + .5 * fine)
        side = smooth(ax, .28, .55); ear = np.exp(-(((ax - .78) / .13) ** 2 + ((y - ec[1] + .1) / .32) ** 2 + ((z - .22) / .3) ** 2)) > .5; ed = (fine - .5) * .09; bare = 1 - np.clip(lips * 1.4, 0, 1)
        beard = smooth((mouth[1] - .02 + side * .46) - y + ed, -.04, .08) * smooth(z + ed, -.05, .12) * smooth(y + ed, chin - .20, chin - .07) * bare * (~ear)
        my = mouth[1] + .125 - .12 * smooth(ax, .1, .38); mous = np.exp(-((y - my) / .058) ** 4) * (1 - smooth(ax + ed, .28, .40)) * (z > 1.) * bare * smooth(ax, -.02, .03)
        curl = np.exp(-((y - (mouth[1] + .10 - .16 * smooth(ax, .1, .34) + .30 * smooth(ax, .34, .56))) / .04) ** 4) * (1 - smooth(ax + ed, .52, .60)) * smooth(ax, .26, .34) * (z > .7) * bare   # ends turned up
        goat = beard * (1 - smooth(ax + ed, .16, .26))
        line = ec[1] + .64 - 1.3 * smooth(.72 - z, 0, 1.0) - (.07 + .16 * smooth(ax, .25, .6) if fem else 0); scalp = smooth(y - line + ed, -.05, .06) * (~ear)
        lid = g(np.abs(np.hypot((ax - ec[0]) / .165, (y - ec[1]) / .075) - 1), .16) * (z > .9)
        # a sabre cut from the brow to the cheek, on one side, with a notch in the brow
        t = np.clip((ec[1] + .30 - y) / .80, 0, 1); scar = g(x - (.30 + .22 * t + .015 * np.sin(t * 9)), .013 + .010 * np.sin(t * np.pi)) * smooth(y, ec[1] - .55, ec[1] - .46) * (1 - smooth(y, ec[1] + .28, ec[1] + .34)) * (z > .5) * (np.abs(y - ec[1]) > .07)
        tilak = (g(ax - .045, .014) * smooth(y, ec[1] + .12, ec[1] + .15) + g(y - ec[1] - .13, .016) * (ax < .05)) * (1 - smooth(y, ec[1] + .46, ec[1] + .52)) * front
        bindi = (np.hypot(x, y - ec[1] - .24) < .034) * front; mole = (np.hypot(x + .24, y - mouth[1] - .12) < .016) * front
        wr = np.maximum(fold, np.maximum(sum(g(y - ec[1] - q - .02 * np.cos(ax * 7), .010) for q in (.34, .43, .52)) * (1 - smooth(ax, .30, .45)) * front, sum(g(np.arctan2(y - ec[1], ax - ec[0] - .12) - q, .07) for q in (-.5, -.1, .3)) * smooth(np.hypot(ax - ec[0], y - ec[1]), .16, .20) * (1 - smooth(np.hypot(ax - ec[0], y - ec[1]), .26, .32)) * (ax > ec[0]) * (z > .4)))
        z0 = np.zeros(n); return np.stack([col[:, 0], col[:, 1], col[:, 2], brow, z0 if fem else beard, z0 if fem else mous, scalp, lid, lips, z0 if fem else goat, scar, tilak, np.maximum(bindi, mole * .5), wr, z0 if fem else curl], 1).clip(0, 1)
    k0 = paint(P, lips, np.full(len(P), .5)); P0 = P.copy(); N = np.zeros((len(P), 3))
    for f in F:
        a = np.cross(P[f[1]] - P[f[0]], P[f[2]] - P[f[0]])
        for i in f: N[i] += a
    N /= np.maximum(np.linalg.norm(N, axis=1), 1e-9)[:, None]; P = P + N * (k0[:, 6] * ((.25 - .15 * g(P[:, 0], .06)) if fem else .08))[:, None]
    if not fem:
        L = N * (k0[:, 4] * .085)[:, None]; S['beard'] = L; far = N * (k0[:, 4] * .13)[:, None]; far[:, 1] -= k0[:, 4] * smooth(P[:, 2], .5, 1.1) * smooth(mouth[1] - P[:, 1], 0, .3) * .42; S['beardlong'] = far; S['moustache'] = N * (np.maximum(k0[:, 5], k0[:, 14]) * .075)[:, None]
    N_ = 1024; TB = {tuple(f): t for f, t in zip(G['body'], FT['body'])}; tf = [TB[tuple(f)] for f in F]; uv = VT[np.array(tf)]; lo = uv.reshape(-1, 2).min(0); hi = uv.reshape(-1, 2).max(0); sc = .80 / (hi - lo)
    PX, PP, PL = [], [], []
    for f, q in zip(F, uv):
        q = (q - lo) * sc * N_
        for t in ((0, 1, 2), (0, 2, 3)):
            a, b, c = q[list(t)]; x0, y0 = np.floor(np.minimum(np.minimum(a, b), c) - 1.5).astype(int); x1, y1 = np.ceil(np.maximum(np.maximum(a, b), c) + 1.5).astype(int)
            if x1 - x0 > 200: continue
            gx, gy = np.meshgrid(np.arange(max(x0, 0), min(x1, N_)), np.arange(max(y0, 0), min(y1, N_))); d = (b[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (b[1] - a[1])
            if abs(d) < 1e-9: continue
            w1 = ((gx + .5 - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (gy + .5 - a[1])) / d; w2 = ((b[0] - a[0]) * (gy + .5 - a[1]) - (gx + .5 - a[0]) * (b[1] - a[1])) / d; w0 = 1 - w1 - w2
            ok = np.minimum(np.minimum(w0, w1), w2) > -.35; w = np.stack([w0[ok], w1[ok], w2[ok]], 1); ii = [f[k] for k in t]; PX.append(np.stack([gy[ok], gx[ok]], 1)); PP.append(w @ P0[ii]); PL.append(np.clip(w @ lips[ii], 0, 1))
    PX, PP, PL = map(np.concatenate, (PX, PP, PL)); r = np.random.default_rng(7).random((N_, N_)); r = sum(np.roll(r, i, 0) for i in range(5)) / 5; r = np.clip((r - .5) * 2.2 + .5, 0, 1)
    im = np.zeros((N_, N_, 16), np.float32); im[..., :3] = 1; im[..., 15] = r; im[PX[:, 0], PX[:, 1], :15] = paint(PP, PL, r[PX[:, 0], PX[:, 1]])
    sheets = dict(tint=(0, 1, 2), hair=(3, 4, 5), more=(6, 7, 8), mark=(9, 10, 11), last=(12, 13, 15), curl=(14, 14, 14))
    for k, c in sheets.items():
        if k == 'curl' and fem: continue
        p = Image.fromarray((im[..., list(c)] * 255).astype('uint8')[::-1])
        p.save(f'{OUT}/own_{name}_{k}.jpg', quality=93) if k == 'tint' else p.save(f'{OUT}/own_{name}_{k}.png', optimize=True)
    sw = lambda i: ((i * 90 + 45) / N_, (N_ - 45) / N_); verts, faces, uvs = [], [], []; use = np.unique(np.concatenate([np.array(f) for f in F])); idx = {int(u): i for i, u in enumerate(use)}
    moved = {k: [d[use]] for k, d in S.items()}
    def add(pv, fs, us, move=None):
        Q = np.array(pv, float); mid = Q.mean(0); out = 0.
        for f in fs: a_, b_, c_ = Q[f[0]], Q[f[1]], Q[f[2]]; out += np.dot(np.cross(b_ - a_, c_ - a_), Q[f].mean(0) - mid)
        if out < 0: fs = [f[::-1] for f in fs]; us = [u[::-1] for u in us]
        o = len(verts); verts.extend(pv); faces.extend([[i + o for i in f] for f in fs]); uvs.extend(us)
        if o:
            for k in moved: moved[k].append(np.array(move(k)) if move else np.zeros((len(pv), 3)))
    add(P[use].tolist(), [[idx[i] for i in f] for f in F], [[tuple((VT[k] - lo) * sc) for k in t] for t in tf])
    def ball(c, rad, col, sg=10, rg=7):
        pv = [[c[0] + rad[0] * math.sin(math.pi * i / rg) * math.cos(2 * math.pi * j / sg), c[1] + rad[1] * math.cos(math.pi * i / rg), c[2] + rad[2] * math.sin(math.pi * i / rg) * math.sin(2 * math.pi * j / sg)] for i in range(rg + 1) for j in range(sg)]
        fs = [[i * sg + j, i * sg + (j + 1) % sg, (i + 1) * sg + (j + 1) % sg, (i + 1) * sg + j] for i in range(rg) for j in range(sg)]; add(pv, fs, [[(sw(col)[0], sw(col)[1] + .03 * math.sin(k * 2.4))] * 4 for k in range(len(fs))])
    for s in (-1, 1):
        def eyeball(P1, s=s):
            e = P1[EH]; c = e.mean(0) * [s, 1, 1]; R_ = (e.max(0) - e.min(0)).max() / 2 * .985; return [(c + R_ * np.array([math.sin(t) * math.cos(f), math.sin(t) * math.sin(f), math.cos(t)])).tolist() for t in [math.pi * .62 * i / 14 for i in range(15)] for f in [2 * math.pi * j / 14 for j in range(14)]]
        here = eyeball(P0); fs, us = [], []
        for i in range(14):
            k = 3 if i < 1 else (2 if i < 3 else (1 if i < 4 else 0))
            for j in range(14): fs.append([i * 14 + j, i * 14 + (j + 1) % 14, (i + 1) * 14 + (j + 1) % 14, (i + 1) * 14 + j][::-1]); us.append([sw(k)] * 4)
        add(here, fs, us, lambda k: np.array(eyeball(P0 + S[k])) - np.array(here) if k not in ('beard', 'beardlong', 'moustache') else np.zeros((len(here), 3)))
    if fem:
        ball([0, ec[1] + .05, -.85], [.34, .32, .22], 4, 12, 8)
        for i in range(11): ball([.05 * (-1) ** i, ec[1] - .28 - i * .23, -.92 - .035 * i], [.15 - .006 * i, .17, .12], 4, 8, 6)
    k_ = .1 * (1.0 if fem else 1.03); top = P[use][:, 1].max(); A = np.array(verts); co = np.stack([A[:, 0], -A[:, 2], A[:, 1] - top], 1) * k_
    me = bpy.data.meshes.new(name); me.from_pydata(co.tolist(), [], faces); o = bpy.data.objects.new('Face', me); bpy.context.collection.objects.link(o); me.uv_layers.new(name='UV').data.foreach_set('uv', np.array([c for f in uvs for c in f], np.float32).ravel())
    for p in me.polygons: p.use_smooth = True
    me.materials.append(bpy.data.materials.get('People') or bpy.data.materials.new('People')); bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active = o
    pass
    o.shape_key_add(name='Basis')
    for k, ds in moved.items():
        d = np.concatenate(ds); q = co + np.stack([d[:, 0], -d[:, 2], d[:, 1]], 1) * k_; o.shape_key_add(name=k).data.foreach_set('co', q.astype(np.float32).ravel())
    bpy.ops.export_scene.gltf(filepath=f'{OUT}/own_{name}.glb', export_format='GLB', use_selection=True, export_animations=False, export_yup=True, export_morph=True, export_morph_normal=True)
    print(name, len(faces), list(moved)); bpy.data.objects.remove(o)

bpy.ops.wm.read_factory_settings(use_empty=True); os.makedirs(OUT, exist_ok=True); make('m', 'male'); make('f', 'female')
