"""Mughal clothes, armour, headgear, weapons and shields, all shaped in code. The body under them is the MakeHuman base person (CC0, see mh.py); the skeleton is the one the
Quaternius outfits use (CC0).
python build_people.py <outfits folder> <out folder> [preview.png heads_folder]
Vertex colour alpha says what a face is: 0 as painted, .2 skin, .4 first dye, .6 second dye, .8 mail, 1 steel."""
import bpy, sys, os, math
import numpy as np
from mathutils import Vector
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mh, drape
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
                s.f.append(q); cs = [colour(b, a % n) for a, b in t]; own_ = colour(i + 1, j); code = own_[3]; s.c.append([(*(c if c[3] == code else own_)[:3], code) for c in cs]); s.uv.append([(a * uvs[0] / n, b * uvs[1] / len(rows)) for a, b in t])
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
    """coat: 'kurta', 'jama', 'padded', 'ghagra', 'sari', 'dhoti' (a wrapped cloth and a bare chest). The clothes are the person's own surface, smoothed, let out and cut."""
    from mathutils.bvhtree import BVHTree
    arm, B = mh.skeleton(sex, SRC); fem = sex == 'f'; fr = mh.FRAME[sex]; P = mh.shape(fr['sex'], mh.MIX, muscle=fr['muscle'], extra=fr['extra']); fit = mh.Fit(P, B, mh.HEAD[sex]); Q = fit(P); M = Mesh(); S = np.interp
    TF = mh.F['helper-tights']; ti = np.unique(np.concatenate([np.array(f) for f in TF])); at = {int(v): i for i, v in enumerate(ti)}; TF = [[at[v] for v in f] for f in TF]; T0 = Q[ti]; n_ = len(ti)
    nb = [set() for _ in range(n_)]
    for f in TF:
        for a, b in zip(f, f[1:] + f[:1]): nb[a].add(b); nb[b].add(a)
    ed = {}
    for f in TF:
        for a, b in zip(f, f[1:] + f[:1]): k = (min(a, b), max(a, b)); ed[k] = ed.get(k, 0) + 1
    rim = np.zeros(n_, bool)
    for (a, b), c in ed.items():
        if c == 1: rim[[a, b]] = True
    A = np.zeros((n_, n_), np.float32)
    for i, q in enumerate(nb): A[i, list(q)] = 1 / max(1, len(q))
    A[rim] = 0; A[rim, rim] = 1
    def normals(X):
        N = np.zeros_like(X)
        for f in TF:
            c = np.cross(X[f[2]] - X[f[0]], X[f[-1]] - X[f[1]]) if len(f) > 3 else np.cross(X[f[1]] - X[f[0]], X[f[2]] - X[f[0]]); N[f] += c
        return N / np.maximum(np.linalg.norm(N, axis=1), 1e-12)[:, None]
    H = B['Head'][2] / 1.6; ua, la, hd = B['upperarm_l'], B['lowerarm_l'], B['hand_l']; hip, knee = B['pelvis'][2], B['calf_l'][2]; ax = np.abs(T0[:, 0]); z0 = T0[:, 2]; armw = mh.sm(ax, ua[0] - .02, ua[0] + .06) * (z0 > ua[2] - .16)
    N0 = normals(T0); N0 = np.where(np.sum(N0 * (T0 - np.stack([T0[:, 0] * .5, 0 * z0 + .03, z0], 1)), 1).mean() > 0, 1, -1) * N0
    # cloth lies on the chest and back rather than in every hollow
    X = T0.copy(); soft = np.where(armw > .5, 2, 14 if not fem else 16)
    for k in range(18): X = np.where((soft > k)[:, None], X * .45 + (A @ X) * .55, X)
    N1 = normals(X); N1 *= np.sign(np.sum(N1 * N0, 1))[:, None]; gap = np.sum((X - T0) * N0, 1); X = X + N0 * np.maximum(0, .003 - gap)[:, None]
    loose = {'kurta': .013, 'jama': .006, 'padded': .020, 'ghagra': .003, 'sari': .003, 'dhoti': .004}[coat]; sl = {'kurta': .012, 'jama': .008, 'padded': .017, 'ghagra': .004, 'sari': .004, 'dhoti': .004}[coat]; bare = coat == 'dhoti'
    u = (ax - ua[0]) / (hd[0] - ua[0]); th = np.arctan2(T0[:, 2] - ua[2], T0[:, 1] - ua[1])
    ruck = armw * ((.0045 * np.sin(ax * 150 + 1.6 * np.sin(th)) * mh.sm(u, .62, .95) + .004 * np.sin(ax * 95 + 2 * np.sin(th + 1)) * np.exp(-((u - .5) / .12) ** 2)) + .0035 * np.sin(ax * 70 + th * 2) * np.exp(-((u - .08) / .10) ** 2)) * (1 if coat != 'padded' else .3)
    hang = armw * np.maximum(0, -np.sin(th)) * {'kurta': .016, 'jama': .006, 'padded': .006}.get(coat, 0)       # spare cloth under the arm
    cuff = armw * (mh.sm(u, .80, .97) * (-.004 if coat != 'kurta' else .004)); C = X + N0 * (loose * (1 - armw) + sl * armw + ruck + cuff)[:, None]; C[:, 2] -= hang
    waist = (1.055 if fem else 1.035) * H; C = np.where(((z0 < waist + .25 * H) & (armw < .1))[:, None], C, C)
    def straight(Y, much):      # cloth hangs from the chest and the shoulder blades to the sash; it doesn't follow the ribs and belly
        top, low = 1.26 * H, waist + .015; t_ = BVHTree.FromPolygons([tuple(p) for p in C0_], TF); K = 48; c_ = lambda z: .03
        R_ = np.array([[(lambda h: h[3] if h[0] else .13)(t_.ray_cast(Vector((0, c_(z), z)), Vector((math.cos(TAU * k / K), math.sin(TAU * k / K), 0)))) for k in range(K)] for z in (low, 1.20 * H, top)])
        R_ = np.minimum(R_, .19); hi_ = np.maximum(R_[1], R_[2]); hi_ = (np.roll(hi_, 1) + 2 * hi_ + np.roll(hi_, -1)) / 4; lo_ = (np.roll(R_[0], 1) + 2 * R_[0] + np.roll(R_[0], -1)) / 4
        a_ = np.mod(np.arctan2(Y[:, 1] - c_(0), Y[:, 0]), TAU) * K / TAU; i_ = np.floor(a_).astype(int) % K; f__ = a_ - np.floor(a_); g = lambda r: r[i_] * (1 - f__) + r[(i_ + 1) % K] * f__
        t = np.clip((Y[:, 2] - low) / (1.20 * H - low), 0, 1); want = g(lo_) + (g(hi_) - g(lo_)) * t ** .75; r = np.hypot(Y[:, 0], Y[:, 1] - c_(0)); k = mh.sm(-Y[:, 2], -1.25 * H, -1.17 * H) * mh.sm(Y[:, 2], waist - .02, waist + .03) * much * (r < .22)
        r2 = r + np.maximum(0, want - r) * k; Y = Y.copy(); Y[:, 0] *= r2 / np.maximum(r, 1e-6); Y[:, 1] = c_(0) + (Y[:, 1] - c_(0)) * r2 / np.maximum(r, 1e-6); return Y
    C0_ = C
    if coat in ('kurta', 'jama', 'padded') and not fem: C = straight(C, np.clip(1 - armw * 3, 0, 1))
    # --- the coat is cut larger than the man and left to fall on him, arms down
    F2, C2, W2 = TF, C, None
    if coat in ('kurta', 'jama', 'padded'):
        ids = [f for f in TF if max(z0[f]) > waist - .06]; us = sorted({v for f in ids for v in f}); im_ = {v: i for i, v in enumerate(us)}; us = np.array(us); w_ = fit.weights(ti[us], C[us]); f_ = [[im_[v] for v in f] for f in ids]; big = {'kurta': .020, 'jama': .016, 'padded': .008}[coat]
        loose_ = C[us] + N0[us] * (big * (1 - armw[us]) + (.010 if coat == 'kurta' else .006) * armw[us])[:, None]; loose_[:, 2] -= .055 * np.maximum(0, ua[2] - .10 - loose_[:, 2]) * (1 - armw[us]) * (coat != 'padded'); loose_[:, 0] += np.sign(loose_[:, 0]) * np.maximum(0, np.abs(loose_[:, 0]) - ua[0] - .03) * (.14 if coat != 'padded' else .05)
        worn_ = C[us]; old = len(us)
        if not armour: loose_, _, _ = drape.split(loose_, f_, w_); worn_, f_, w_ = drape.split(worn_, f_, w_)
        down = drape.arms_down(B, w_); bw = fit.weights(np.arange(13380), Q[:13380]); bp = drape.move(drape.arms_down(B, bw), Q[:13380]); bf_ = [f for f in mh.F['body'] if max(f) < 13380]
        ax_, zz = np.abs(worn_[:, 0]), worn_[:, 2]; on_arm = zz > ua[2] - .16
        pin = np.maximum.reduce([mh.sm(-np.abs(zz - waist - .015), -.055, -.03), (zz < waist - .02) * 1., mh.sm(-np.hypot(worn_[:, 0], worn_[:, 1] - .022) - .6 * np.maximum(0, 1.40 * H - zz), -.15, -.125), mh.sm(ax_, hd[0] - .035, hd[0] - .015) * on_arm])
        st_ = drape.move(down, worn_); got = drape.fall(bp, bf_, st_, f_, loose_, pin, 50, .012 if coat != 'padded' else 4., 60 if coat != 'padded' else 20, .22, jit={'kurta': .0035, 'jama': .0022}.get(coat, 0.))
        got = drape.back(down, drape.smooth(got, f_, 1, .2)); far_ = np.linalg.norm(got - worn_, axis=1); print(name, 'cloth moved: mean %.3f most %.3f m' % (far_.mean(), far_.max())); got = worn_ + (got - worn_) * np.minimum(1, .07 / np.maximum(far_, 1e-9))[:, None]
        if not fem: got = straight(got, .9 * mh.sm(-np.abs(got[:, 0]), -.19, -.16))
        C2, F2, W2 = got, f_, w_; C = C.copy(); C[us] = got[:old]; N2 = drape.normals(C2, F2); N2 *= np.sign(np.sum(N2[:old] * N0[us], 1).mean())
    bv = BVHTree.FromPolygons([tuple(p) for p in C2], F2); cy = lambda z: float(S(z / H, [.4, .97, 1.1, 1.3, 1.5], [.045, .045, .025, .02, .03]))
    def out(t, z, up=0.):
        """The coat's surface in direction t at height z."""
        o_ = Vector((0, cy(z), z)); d = Vector((math.cos(t), math.sin(t), 0)); h = bv.ray_cast(o_, d); r = (h[3] if h[0] else .15); r = min(r, .25); return np.array(o_ + d * (r + up))
    def on(x, z, up=.004, back=False):
        h = bv.ray_cast(Vector((x, 1 if back else -1, z)), Vector((0, -1 if back else 1, 0))); y = h[0][1] if h[0] else cy(z); return (x, y + (up if back else -up), z)
    tw = lambda idx, X_: fit.weights(ti[idx], X_)
    def cloth(idx_faces, X_, col, code_uv='body', keep=(), W_=None):
        """keep: functions of a point; the cloth is cut cleanly where one falls below nought. Returns the points along the cuts."""
        use = sorted({v for f in idx_faces for v in f}); im = {v: i for i, v in enumerate(use)}; X_ = [np.array(p) for p in X_[use]]; ww = tw(np.array(use), X_) if W_ is None else [dict(W_[i]) for i in use]; idx_faces = [[im[v] for v in f] for f in idx_faces]; cuts = []
        for fn in keep:
            val = [fn(p) for p in X_]; new, out_, cut = {}, [], []
            for f in idx_faces:
                g_ = []
                for a, b in zip(f, f[1:] + f[:1]):
                    if val[a] >= 0: g_.append(a)
                    if (val[a] >= 0) != (val[b] >= 0):
                        k = (min(a, b), max(a, b))
                        if k not in new:
                            t = val[k[0]] / (val[k[0]] - val[k[1]]); new[k] = len(X_); X_.append(X_[k[0]] * (1 - t) + X_[k[1]] * t); q = {n: w * (1 - t) for n, w in ww[k[0]].items()}
                            for n, w in ww[k[1]].items(): q[n] = q.get(n, 0) + w * t
                            ww.append(q); val.append(0.)
                        g_.append(new[k]); cut.append(new[k])
                if len(g_) > 2: out_.append(g_)
            idx_faces = out_; cuts.append([X_[i] for i in sorted(set(cut))])
        use = sorted({v for f in idx_faces for v in f}); im = {v: i for i, v in enumerate(use)}; o = len(M.v); M.v += [tuple(X_[i]) for i in use]; M.w += [ww[i] for i in use]
        for f in idx_faces:
            c = np.mean([X_[v] for v in f], 0); sleeve = abs(c[0]) > ua[0] - .015 and c[2] > ua[2] - .16; uv = []
            for v in f:
                p = X_[v]
                if sleeve: t = math.atan2(p[2] - ua[2], p[1] - ua[1]); t0 = math.atan2(c[2] - ua[2], c[1] - ua[1]); t += TAU * round((t0 - t) / TAU); uv.append((t * .055, abs(p[0]) + .3))
                elif c[2] < .95 * H and code_uv == 'leg': t = math.atan2(p[1] - .04, abs(p[0]) - .09); t0 = math.atan2(c[1] - .04, abs(c[0]) - .09); t += TAU * round((t0 - t) / TAU); uv.append((t * .07, p[2]))
                else: t = math.atan2(p[1] - .02, p[0]); t0 = math.atan2(c[1] - .02, c[0]); t += TAU * round((t0 - t) / TAU); uv.append((t * .16, p[2]))
            M.f.append([o + im[v] for v in f]); M.uv.append(uv); k = col(c, sleeve); M.c.append([k] * len(f))
        return cuts
    ny, nz = (.022, 1.512) if fem else (.022, 1.532)
    def neckline(p):      # a slanting cut round the neck, lower in front
        return max((nz * H + (.42 if not (fem and coat in ('ghagra', 'sari')) else .75) * (p[1] - ny)) - p[2], math.hypot(p[0] * (1.15 if fem else 1), p[1] - ny) - .115)
    short = fem and coat in ('ghagra', 'sari')
    def coatc(c, sleeve):
        if short: return dye(1., DYE2)
        if sleeve and abs(c[0]) > hd[0] - .055 and coat != 'kurta': return dye(1., DYE2)
        return dye(1.)
    cf = [f for f in TF if max(z0[f]) > waist - .03]; end_x = .30 if short else hd[0] - .012
    edge = None if bare else cloth(cf if W2 is None else [f for f in F2 if max(C2[v][2] for v in f) > waist - .03], C2, coatc, W_=W2, keep=[neckline, lambda p: p[2] - (waist - .02), lambda p: end_x - abs(p[0])])[0]
    # --- a collar band, following the cut
    def around(pts, c0):
        ang = np.array([math.atan2(p[1] - c0[1], p[0] - c0[0]) for p in pts]); o_ = np.argsort(ang); ang = ang[o_]; pts = np.array(pts)[o_]; a3 = np.concatenate([ang - TAU, ang, ang + TAU]); p3 = np.concatenate([pts] * 3); return lambda t: np.array([S(t, a3, p3[:, i]) for i in range(3)])
    def nw(p):      # it moves with the cloth it's sewn to
        if not hasattr(M, 'kd'):
            from mathutils.kdtree import KDTree
            M.kd = KDTree(len(M.w)); [M.kd.insert(M.v[i], i) for i in range(len(M.w))]; M.kd.balance(); M.kw = list(M.w)
        out_ = {}
        for _, i, d in M.kd.find_n(p, 4):
            for b, k in (M.kw[i] or {}).items(): out_[b] = out_.get(b, 0) + k / (d + .004)
        return out_
    if edge:
        g_ = around(edge, (0, ny)); cr = []
        for dz, dr in ((-.016, .0075), (.000, .006), (.014, -.001), (.015, -.006), (-.004, -.007)):
            cr.append([tuple(g_(TAU * j / 44 - math.pi) + np.array([math.cos(TAU * j / 44 - math.pi) * dr, math.sin(TAU * j / 44 - math.pi) * dr, dz * (1.6 if coat == 'padded' else .55 if fem else 1)])) for j in range(44)])
        M.grid(cr, lambda i, j: dye(.95, DYE2), nw, uvs=(.4, .05))
    # --- the skirt: from the waist, over the hips, then hanging in folds
    end = {'kurta': .60, 'jama': .40, 'padded': .60, 'ghagra': .045, 'sari': .045, 'dhoti': .20}[coat] * H; wide = {'kurta': .215, 'jama': .285, 'padded': .235, 'ghagra': .37, 'sari': .235, 'dhoti': .212}[coat] * flare; n = 84 if not short else 96
    rng = np.random.default_rng(len(name) * 7 + ord(name[-1])); A_ = [TAU * j / n for j in range(n)]; m_ = {'kurta': 12, 'padded': 12}.get(coat, 20); ph = rng.random(6) * TAU; nf = {'jama': 15, 'ghagra': 19, 'kurta': 6, 'padded': 4, 'sari': 17, 'dhoti': 13}[coat]
    def wave(t):
        q = nf * t + 1.3 * math.sin(2 * t + ph[0]) + .9 * math.sin(3 * t + ph[1]); return (1 - abs(math.sin(q / 2)) ** .8 * 2) * .62 + .38 * math.sin(nf * .5 * t + ph[2] + 1.2 * math.sin(t + ph[3]))
    top = [out(t, waist + .02) for t in A_]; hz = .93 * H; hipr = [max(np.linalg.norm(out(t, z)[:2] - [0, cy(z)]) for z in (hz, hz + .05, hz + .09)) + .008 for t in A_]; hipr = [np.mean([hipr[(j + k) % n] for k in range(-3, 4)]) for j in range(n)]; sk, fo = [], np.zeros((m_ + 1, n))
    deep = {'jama': .105, 'ghagra': .10, 'kurta': .06, 'padded': .02, 'sari': .09, 'dhoti': .10}[coat]; front = lambda a: .22 + .78 * math.exp(-(wrap(a + math.pi / 2) / .55) ** 2) if coat in ('sari', 'dhoti') else 1.; wrap = lambda a: (a + math.pi) % TAU - math.pi
    for i in range(m_ + 1):
        t = i / m_; z = waist + .02 + (end - waist - .02) * t; R = []
        for j, a in enumerate(A_):
            r0 = np.linalg.norm(top[j][:2] - [0, cy(waist + .02)]); h_ = sm(waist + .02 - z, 0, waist - hz); r = r0 + (hipr[j] - r0) * h_; dn = sm(hz + .04 - z, 0, hz + .04 - end) ** .75 if z < hz + .04 else 0; el = wide * (1 - .10 * math.sin(a) ** 2); r += (max(el, r) - r) * dn; w = wave(a) * front(a); s_ = sm(waist - z, 0, .35); fo[i, j] = w * s_
            r *= 1 + deep * w * s_; R.append((r * math.cos(a), cy(z) + r * math.sin(a), z + .010 * w * dn))
        sk.append(R)
    if coat != 'padded':      # then it's let go, and hangs
        from mathutils.bvhtree import BVHTree as BT_; bfa = [f for f in mh.F['body'] if max(f) < 13380]; body_ = Q[:13380] + drape.normals(Q[:13380], bfa) * (.016 * mh.sm(hz + .06 - Q[:13380, 2], 0, .08))[:, None]; bf2 = [f for f in mh.F['body'] if max(f) < 13380 and max(body_[v][2] for v in f) < 1.25 * H]; flat = np.array(sk).reshape(-1, 3); qf = [[i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j] for i in range(m_) for j in range(n)]
        mid_ = np.array([0, cy(hz), 0]); big_ = flat.copy(); t_ = np.repeat(np.arange(m_ + 1) / m_, n); big_[:, :2] = mid_[:2] + (flat[:, :2] - mid_[:2]) * (1 + .10 * t_)[:, None]
        pin = np.repeat(np.clip(1.6 - np.arange(m_ + 1) * .8, 0, 1), n); got = drape.fall(body_, bf2, flat, qf, big_, pin, 45, .12 if coat != 'kurta' else .2, 10, .2, own=coat != 'kurta')
        got = drape.clear(drape.smooth(got, qf, 1, .3, pin), BT_.FromPolygons([tuple(p) for p in body_], bf2), .005).reshape(m_ + 1, n, 3); print(name, 'skirt moved: mean %.3f, hem from %.2f to %.2f m out' % (np.linalg.norm(got.reshape(-1, 3) - flat, axis=1).mean(), np.linalg.norm(np.array(sk[-1])[:, :2], axis=1).mean(), np.linalg.norm(got[-1][:, :2], axis=1).mean()))
        rr = np.linalg.norm(got[..., :2] - mid_[:2], axis=2); av = sum(np.roll(rr, k, 1) for k in range(-5, 6)) / 11; fo = np.clip((rr - av) / np.maximum(av * deep * .6, .004), -1, 1); sk = [[tuple(p) for p in r] for r in got]
    pz = [B[b][2] for b in ('pelvis', 'spine_01', 'spine_02', 'spine_03')]
    def wt(p):
        x, y, z = p
        if z < hip:
            d = sm(hip - z, -.02, .42); k = .18 + .72 * d; q_ = sm(x, -.10, .10); c = .45 * sm(knee + .06 - z, 0, .35); w = {'pelvis': 1 - k}
            for side, q in (('l', q_), ('r', 1 - q_)): w['thigh_' + side] = k * q * (1 - c); w['calf_' + side] = k * q * c
            return w
        k = .45 * sm(abs(x), .08, .17) * sm(z, B['spine_03'][2] + .04, ua[2]); w = mh.spine(pz, z, 1 - k); w['clavicle_l' if x > 0 else 'clavicle_r'] = k; return w
    quilt = coat == 'padded'; hem = {'jama': 1, 'ghagra': 2, 'sari': 1, 'dhoti': 1}.get(coat, 0)
    def skc(i, j):
        i = min(i, m_); k = .84 + .16 * fo[i, j % n]
        return dye(k, DYE2) if i > m_ - hem else dye(k)
    M.grid(sk, skc, wt, flip=True, uvs=(1.3, 1.0 * (waist - end)))
    def inside(i, d):      # the back of the cloth, just behind it
        A3_ = np.array(sk[i]); t_ = np.roll(A3_, -1, 0) - np.roll(A3_, 1, 0); up_ = np.array(sk[max(i - 1, 0)]) - np.array(sk[min(i + 1, m_)]); q = np.cross(t_, up_); q /= np.maximum(np.linalg.norm(q, axis=1), 1e-9)[:, None]; c_ = np.array([0, cy(hz), 0]); q *= np.sign(np.sum(q * (A3_ - c_) * [1, 1, 0], 1).mean()); return [tuple(p) for p in A3_ - q * d]
    M.grid([sk[-1], inside(m_, .004)] + [inside(m_ - i, .006) for i in range(1, 4 if coat != 'padded' else 2)], lambda i, j: dye(.32), wt, flip=True)
    # --- the crossed front with its ties
    if not armour and not short and not bare:
        L, m2 = [], 16
        for i in range(m2 + 1):
            t = i / m2
            if coat == 'kurta': z = (1.475 - .20 * t) * H; x = -.004; hw = .012
            else: z = (1.485 - .42 * t) * H; x = (.035 - .165 * t ** .85) * (.86 if fem else 1); hw = .009
            L.append([on(x - hw, z, .004), on(x - hw * .5, z, .011), on(x + hw * .5, z, .011), on(x + hw, z, .004)])
        M.grid(L, lambda i, j: dye(1., DYE2), wt, closed=False, flip=True, uvs=(.03, .4))
        if coat != 'kurta':
            for z, x in ((1.37, -.055), (1.13, -.125)):
                p = on(x * (.86 if fem else 1), z * H, .008)
                for q in (-1, 1): M.tube([p, (p[0] + q * .010, p[1] - .010, p[2] - .04), (p[0] + q * .016, p[1] - .006, p[2] - .09)], [.005, .004, .006], dye(1., DYE2), wt, 5)
        else:
            for i in range(4): p = on(-.004, (1.455 - .05 * i) * H, .008); M.ball(p, (.005, .004, .005), (*GOLD, PAINT), wt, 6, 4)
    # --- sash: three turns of cloth, a knot, hanging ends
    if sash:
        ex = .014 if armour else .003; skp = np.array(sk[:5]).reshape(-1, 3); ska = np.arctan2(skp[:, 1] - cy(waist), skp[:, 0]); skr_ = np.hypot(skp[:, 0], skp[:, 1] - cy(waist)); at_ = lambda a, z: max([r for r, b, h in zip(skr_, ska, skp[:, 2]) if abs(wrap(b - a)) < .12 and abs(h - z) < .055] + [0]); Rn = []; zc = waist + .015; m3 = 14
        for i in range(m3 + 1):
            t = i / m3; z = zc - .038 + .076 * t; fat = .012 * math.sin(math.pi * t) ** .5; row = []
            for j in range(40):
                a = TAU * j / 40; p = out(a, zc, 0); r = max(np.linalg.norm(p[:2] - [0, cy(zc)]), at_(wrap(a), zc) - .002) + ex + fat + .0045 * abs(math.sin(t * math.pi * 4.5 + .8 * math.sin(a * 2 + 1) + .5 * a)); row.append((r * math.cos(a), cy(zc) + r * math.sin(a), z + .010 * math.sin(a * 1. + 2)))
            Rn.append(row)
        M.grid(Rn, lambda i, j: dye(.70 + .30 * abs(math.sin(min(i, m3) / m3 * math.pi * 4.5 + .8 * math.sin(TAU * j / 40 * 2 + 1) + .5 * TAU * j / 40)), DYE2), wt, uvs=(1., .1))
        kx = -.055 if not fem else -.045; k0 = np.array(on(kx, zc, .016 + ex)); M.ball(k0, (.024, .013, .026), dye(.9, DYE2), wt, 10, 7)
        def skr(x, z):
            i = min(range(m_), key=lambda i: abs(sk[i][0][2] - z)); ys = [p[1] for p in sk[i] if abs(p[0] - x) < .03 and p[1] < cy(z)] + [p[1] for p in sk[min(m_, i + 1)] if abs(p[0] - x) < .03 and p[1] < cy(z)]; return min(ys) if ys else -.15
        for q, ln in ((-.022, .40), (.020, .31)):
            R = []
            for i in range(11):
                t = i / 10; z = zc - .01 - ln * t; x = kx + q * (1 + .9 * t); y = skr(x, z) - .014 - ex * .5; hw = .016 + .020 * t; R.append([(x + hw * k, y - .006 * math.cos(k * 7 + t * 2), z) for k in (-1, -.6, -.2, .2, .6, 1)])
            fl = lambda i, j: (*GOLD, PAINT) if i in (8, 9) else dye(1 - .25 * (j % 2), DYE2)
            M.grid(R, fl, wt, closed=False, flip=True, uvs=(.07, ln)); M.grid([[(x, y + .003, z) for x, y, z in r] for r in R], lambda i, j: dye(.5, DYE2), wt, closed=False)
    # --- the small things: gold thread, straps and buckles, a dagger in the sash, a purse, beads
    def hit(p, d, tree=bv):
        h = tree.ray_cast(Vector(p), Vector(d)); return (np.array(h[0]), np.array(h[1]) * (-1 if np.dot(h[1], d) > 0 else 1)) if h[0] else None
    def strap(P_, w, up, col, th=.003):
        P_ = [q for q in P_ if q]; p = np.array([q[0] for q in P_]); nn = np.array([q[1] for q in P_]); K = np.array([.25, .5, .25])
        for _ in range(2): nn = np.stack([np.convolve(np.pad(nn[:, c], 1, 'edge'), K, 'valid') for c in range(3)], 1); p = np.stack([np.convolve(np.pad(p[:, c], 1, 'edge'), K, 'valid') for c in range(3)], 1)
        nn /= np.linalg.norm(nn, axis=1)[:, None]; t = np.gradient(p, axis=0); s_ = np.cross(t, nn); s_ /= np.linalg.norm(s_, axis=1)[:, None]
        if np.dot(np.cross(s_[1], t[1]), nn[1]) < 0: s_ = -s_
        M.grid([[tuple(q + n_ * (up + h) + d * w * k) for k, h in ((-1, -.004), (-.92, th), (0, th * 1.2), (.92, th), (1, -.004))] for q, n_, d in zip(p, nn, s_)], col, wt, closed=False, uvs=(w * 2, 1)); return p, nn
    gold = (*GOLD, PAINT); lea_ = (*LEATHER, PAINT); lay = .013 if armour else 0
    if coat in ('jama', 'ghagra', 'sari', 'dhoti') and not armour:
        for lo, hi in (((.55, .66), (.80, .84)) if coat != 'ghagra' else ((.10, .16), (.55, .75), (.88, .94))):
            r2 = [[tuple(np.array([(x0 + (x1 - x0) * q) * 1.006, cy(z0_) + ((y0 + (y1 - y0) * q) - cy(z0_)) * 1.006, z0_ + (z1 - z0_) * q])) for (x0, y0, z0_), (x1, y1, z1) in zip(sk[-2], sk[-1])] for q in (lo, hi)]; M.grid(r2, lambda i, j: gold, wt, flip=True)
    if (armour or coat == 'padded') and not fem or armour:
        rad = lambda a: np.linalg.norm(out(a, waist + .015, 0)[:2] - [0, cy(waist + .015)]) + (.014 if armour else .001) + .016; zb = waist + .012
        M.grid([[((rad(TAU * j / 40) + dr) * math.cos(TAU * j / 40), cy(waist) + (rad(TAU * j / 40) + dr) * math.sin(TAU * j / 40), zb + dz + .010 * math.sin(TAU * j / 40 + 2)) for j in range(40)] for dz, dr in ((-.013, -.006), (-.012, .001), (.012, .001), (.013, -.006))], lambda i, j: lea_, wt)
        by = cy(waist) - rad(-math.pi / 2) - .003; bz = zb - .009
        M.tube([(-.020, by, bz - .017), (.020, by, bz - .017), (.020, by, bz + .017), (-.020, by, bz + .017), (-.020, by, bz - .017)], .0035, gold, wt, 5); M.tube([(-.018, by - .002, bz), (.022, by - .003, bz)], .0025, gold, wt, 5)
        for j in range(3, 40, 3):
            a = TAU * j / 40
            if abs(a - 1.5 * math.pi) > .3: r = rad(a) + .001; M.ball((r * math.cos(a), cy(waist) + r * math.sin(a), zb + .010 * math.sin(a + 2)), (.005, .005, .005), gold, wt, 5, 3)
    if armour != 'plate' and (armour or coat == 'padded') and not fem:      # the sword belt, over one shoulder
        ys = np.linspace(-.07, .13, 9); F_ = [hit((-.092 + .225 * (1 - t), -1, (waist + .05) * (1 - t) + 1.42 * H * t), (0, 1, 0)) for t in np.linspace(0, 1, 13)]; T_ = [hit((-.095, y, 3), (0, 0, -1)) for y in ys]; B_ = [hit((-.092 + .225 * t, 1, 1.43 * H * (1 - t) + (waist + .05) * t), (0, -1, 0)) for t in np.linspace(0, 1, 13)]
        p, nn = strap(F_ + T_ + B_, .019, .004 + lay, lambda i, j: (*[c * (1.5 if j in (0, 3) else 1) for c in LEATHER], PAINT))
        for i in range(1, len(p) - 1, 2): M.ball(p[i] + nn[i] * (.008 + lay), (.0045, .0045, .0045), gold, wt, 5, 3)
        q, n8 = p[8], nn[8]; M.ball(q + n8 * (.006 + lay), (.021, .007, .021), gold, wt, 10, 5); M.ball(q + n8 * (.012 + lay), (.008, .006, .008), (.45, .02, .03, PAINT), wt, 8, 5)
    if armour == 'plate':      # straps and buckles hold the four plates together
        for z in (1.345, 1.185):
            for a0 in (-math.pi / 4 + .02, math.pi / 4, 3 * math.pi / 4, -3 * math.pi / 4 - .02):
                A2 = [a0 + d_ for d_ in np.linspace(-.42, .42, 7)]; p, nn = strap([(out(a, z * H), np.array([math.cos(a), math.sin(a), 0])) for a in A2], .011, .017, lambda i, j: lea_); M.ball(p[3] + nn[3] * .020, (.010, .010, .014), gold, wt, 6, 4)
        for x in (-.085, .085):
            strap([hit((x, -1, z * H), (0, 1, 0)) for z in (1.37, 1.41, 1.45)] + [hit((x * 1.05, y, 3), (0, 0, -1)) for y in np.linspace(-.06, .12, 8)] + [hit((x, 1, z * H), (0, -1, 0)) for z in (1.45, 1.41, 1.38)], .016, .016, lambda i, j: lea_)
        for a0, half in ((-math.pi / 2, .60), (math.pi / 2, .60), (0, .36), (math.pi, .36)):
            for k in (-.86, 0, .86):
                for z in (1.385, 1.145) if half > .4 else (1.285, 1.145): a = a0 + half * k; p = out(a, z * H, .031 if k == 0 else .027); M.ball(p, (.0045, .0045, .0045), gold, wt, 5, 3)
    if sash and not fem and not bare:
        kz = waist + .02; kx_ = .062; f0 = np.array(on(kx_, kz, .020 + lay)); g0 = f0 + [.004, -.004, .055]; dn_ = np.array(on(kx_ + .05, kz - .10, .030 + lay)); st = (.80, .80, .86, STEEL)
        M.tube([g0 - [0, 0, .020], f0, (f0 + dn_) / 2, dn_, dn_ + [.012, 0, -.03]], [.017, .019, .015, .009, .003], (*[c * 1.6 for c in LEATHER], PAINT), wt, 8); M.ball(dn_ + [.012, 0, -.03], (.006, .006, .008), gold, wt, 6, 4)
        for q in (-1, 1): M.tube([g0 + [q * .019, 0, -.022], g0 + [q * .021, -.002, .03], g0 + [q * .020, -.004, .075]], [.0045, .004, .003], st, wt, 5)
        for z in (.012, .026): M.tube([g0 + [-.020, -.001, z], g0 + [.020, -.001, z]], .0045, gold, wt, 6)
    if coat in ('kurta', 'padded') and not fem:
        c0 = np.array(on(-.125, waist - .075, .034)); M.ball(c0, (.036, .020, .042), (*[c * 2.0 for c in LEATHER], PAINT), wt, 10, 7); M.ball(c0 + [0, -.004, .016], (.037, .020, .028), (*[c * 1.3 for c in LEATHER], PAINT), wt, 10, 5); M.ball(c0 + [0, -.024, .000], (.006, .005, .006), gold, wt, 6, 4)
    if fem and not armour:      # a string of gold beads, and a longer one with a stone
        skin_ = BVHTree.FromPolygons([tuple(p) for p in Q], mh.F['body']); nn_ = lambda p: {'spine_03': .75, 'neck_01': .25}
        for dip, nb_, r in (((.045, 34, .0048), (.115, 46, .0036)) if short else ((.085, 40, .0046),)):
            for j in range(nb_):
                a = TAU * j / nb_ - math.pi / 2; z = (nz + .002) * H + .022 * math.sin(a) - dip * max(0, -math.sin(a)) ** 3; d = (math.cos(a), math.sin(a), 0); hs = [h for h in (hit((0, ny, z), d, t_) for t_ in (skin_, bv)) if h]
                if not hs: continue
                R_ = max(np.linalg.norm(h[0][:2] - [0, ny]) for h in hs); R_ = min(R_, .16) + r * .7; p = np.array([d[0] * R_, ny + d[1] * R_, z]); M.ball(p, (r,) * 3, gold, nn_, 5, 3)
                if j == 0: M.ball(p + [0, -.002, -.014], (.010, .005, .012), gold, nn_, 8, 5); M.ball(p + [0, -.005, -.014], (.006, .004, .008), (.45, .02, .03, PAINT), nn_, 7, 4); [M.ball(p + [k * .008, -.001, -.030 + .003 * abs(k)], (.003,) * 3, (.75, .70, .62, PAINT), nn_, 5, 3) for k in (-1, 0, 1)]
        if not short:
            for s, d in ((1, 'l'), (-1, 'r')):
                m = (np.abs(ax - hd[0] + .02) < .02) & (T0[:, 0] * s > 0) & (z0 > ua[2] - .16); c0 = C[m].mean(0); r = np.linalg.norm(C[m][:, 1:] - c0[1:], axis=1).mean() + .003
                for k in range(3): M.grid([[(s * (hd[0] - .016 - .012 * k + .004 * math.cos(b)), c0[1] + (r + .003 * math.sin(b)) * math.cos(TAU * j / 14), c0[2] + (r + .003 * math.sin(b)) * math.sin(TAU * j / 14)) for j in range(14)] for b in (0, 1.6, 3.1, 4.7, 6.28)], lambda i, j, k=k: gold if k != 1 else (.5, .03, .05, PAINT), lambda p, d=d: {'lowerarm_' + d: .6, 'hand_' + d: .4}, flip=s < 0)
        for s, d in ((1, 'l'), (-1, 'r')):      # anklets
            m = (np.abs(z0 - .115) < .02) & (T0[:, 0] * s > 0); c0 = T0[m].mean(0); r = np.abs(T0[m][:, :2] - c0[:2]).max(0) + .016; M.grid([[(c0[0] + (r[0] + .004 * math.sin(b)) * math.cos(TAU * j / 16), c0[1] + (r[1] + .004 * math.sin(b)) * math.sin(TAU * j / 16), .125 + .005 * math.cos(b)) for j in range(16)] for b in (0, 1.6, 3.1, 4.7, 6.28)], lambda i, j: gold, lambda p, d=d: {'calf_' + d: 1})
    # --- trousers and slippers, from the same surface
    if legs:
        shin = mh.sm(.50 * H - z0, 0, .25); lw = (.007 + .0014 * np.sin(z0 * 170 + 1.5 * np.sin(np.arctan2(T0[:, 1] - .04, ax - .09))) * shin) if coat != 'kurta' else .012 + .0018 * np.sin(z0 * 75 + 2 * np.sin(np.arctan2(T0[:, 1] - .04, ax - .09))) * shin; Y = T0.copy()
        for k in range(4): Y = Y * .6 + (A @ Y) * .4
        Y = np.where((np.sum((Y - T0) * N0, 1) < 0)[:, None], T0, Y) + N0 * np.broadcast_to(lw, n_)[:, None]; dark = coat == 'padded'
        if coat in ('kurta', 'jama', 'padded'):
            lf = [f for f in TF if min(z0[f]) > .05 and max(z0[f]) < {'kurta': .80, 'jama': .62, 'padded': .80}[coat] * H and max(ax[f]) < .3]; us = sorted({v for f in lf for v in f}); im_ = {v: i for i, v in enumerate(us)}; us = np.array(us); f_ = [[im_[v] for v in f] for f in lf]; zl = z0[us]; hi_ = zl.max()
            wl = fit.weights(ti[us], Y[us]); rest_ = Y[us] + N0[us] * (.030 if coat != 'jama' else .020) * (.35 + .65 * mh.sm(zl, .10, .30))[:, None]; rest_[:, 2] = .11 + (rest_[:, 2] - .11) * 1.13
            w0, fl2, wl2 = drape.split(Y[us] + N0[us] * .004, f_, wl); rest_, _, _ = drape.split(rest_, f_, wl); f_ = fl2; zl = w0[:, 2]
            pin = np.maximum(mh.sm(zl, hi_ - .06, hi_ - .02), mh.sm(.125 - zl, 0, .02)); got = drape.fall(Q[:13380], [f for f in mh.F['body'] if max(f) < 13380 and max(Q[v][2] for v in f) < .9 * H], w0, f_, rest_, pin, 45, .012, 60, .2, jit=.003); leg_ = (drape.smooth(got, f_, 1, .2), f_, wl2)
        else: leg_ = None
        cloth([f for f in TF if min(z0[f]) > .04 and max(z0[f]) < {'kurta': .69, 'jama': .54, 'padded': .69, 'ghagra': .34}[coat] * H and max(ax[f]) < .3] if leg_ is None else [f for f in leg_[1] if max(leg_[0][v][2] for v in f) < {'kurta': .69, 'jama': .54, 'padded': .69}[coat] * H], Y if leg_ is None else leg_[0], W_=leg_ and leg_[2], col=lambda c, s: ((.27, .21, .14, PAINT) if dark else (.47, .42, .34, PAINT)), code_uv='leg', keep=[lambda p: p[2] - .088])
        G_ = T0.copy()
        for k in range(8): G_ = np.where((z0 < .13)[:, None], G_ * .5 + (A @ G_) * .5, G_)
        G_ = np.where((np.sum((G_ - T0) * N0, 1) < 0)[:, None], T0, G_) + N0 * (.008 + .006 * mh.sm(z0, .06, .12))[:, None]; G_[:, 2] = np.maximum(G_[:, 2], .001); lea = (.085, .030, .016) if not fem else (.26, .035, .05)
        shoe = lambda c, s: ((*[k * .4 for k in lea], PAINT) if c[2] < .010 else (*lea, PAINT)); high = .10 if not dark else .15; topz = lambda p: high - .30 * max(0, -(p[1] - .06)) * (0 if dark else 1) - p[2]
        cloth([f for f in TF if max(z0[f]) < .24], G_, shoe, 'leg', keep=[topz])
        for s, d in ((1, 'l'), (-1, 'r')):
            fv = G_[(z0 < .10) & (T0[:, 0] * s > 0)]; tip = fv[np.argmin(fv[:, 1])]; M.tube([(tip[0], tip[1] + .045, .024), (tip[0], tip[1] + .010, .022), (tip[0], tip[1] - .012, .034), (tip[0], tip[1] - .014, .050)], [.026, .018, .009, .003], (*lea, PAINT), lambda p, d=d: {'ball_' + d: 1}, 10)
    # --- armour goes over the coat
    if armour:
        up = (C + N0 * .010) if W2 is None else C2 + N2 * .010; el = ua[0] + .20
        cloth(cf if W2 is None else [f for f in F2 if max(C2[v][2] for v in f) > waist - .03], up, lambda c, s: (.80, .80, .84, MAIL), W_=W2, keep=[neckline, lambda p: p[2] - waist + .02, lambda p: el - abs(p[0])]); wa = lambda p: {('upperarm_' if abs(p[0]) < la[0] - .02 else 'lowerarm_') + ('l' if p[0] > 0 else 'r'): 1}
        def tube_round(x0, x1, rows, colf):
            for s in (-1, 1):
                R = []
                for i in range(rows + 1):
                    x = x0 + (x1 - x0) * i / rows; m = (np.abs(ax - x) < .03) & (T0[:, 0] * s > 0) & (z0 > ua[2] - .16); c0 = C[m].mean(0); r = np.linalg.norm(C[m][:, 1:] - c0[1:], axis=1).mean(); fl_ = .010 + (.004 if i in (0, rows) else 0); R.append([(s * x, c0[1] + (r + fl_) * math.cos(TAU * j / 16), c0[2] + (r + fl_) * 1.02 * math.sin(TAU * j / 16)) for j in range(16)])
                M.grid(R, colf, wa, flip=s < 0, uvs=(.35, abs(x1 - x0)))
        tube_round(el - .035, el - .012, 1, lambda i, j: (*GOLD, PAINT)); tube_round(la[0] + .035, hd[0] - .025, 6, lambda i, j: (*GOLD, PAINT) if i in (0, 5, 6) else (.88, .88, .92, STEEL))
        q = [r for r in sk if r[0][2] > .70 * H]; R = [[(x * (1 + .011 / .16), cy(z) + (y - cy(z)) * (1 + .011 / .13), z) for x, y, z in r] for r in q]; k = len(R) - 1; M.grid(R, lambda i, j: (*[.80 * (.8 + .2 * fo[min(i, k), j % n])] * 3, MAIL) if i < k - 0 else (*GOLD, PAINT), wt, flip=True, uvs=(1.3, .34))
        M.grid([R[-1], [(x * 1.012, cy(z) + (y - cy(z)) * 1.012, z - .014) for x, y, z in R[-1]], [(x * .98, cy(z) + (y - cy(z)) * .98, z - .014) for x, y, z in R[-1]]], lambda i, j: (*GOLD, PAINT), wt, flip=True)
    if armour == 'plate':
        def plate(a0, half, z1, z2):
            R, N = [], 8
            for i in range(N + 1):
                z = (z1 + (z2 - z1) * i / N) * H; row = []
                for k in range(11):
                    a = a0 + half * (k / 5 - 1); r = np.mean([np.linalg.norm(out(a + d_, zq)[:2] - [0, cy(zq)]) for d_ in (-.25, 0, .25) for zq in (z - .04, z, z + .04)]); edge_ = i in (0, N) or k in (0, 10); r = max(r, np.linalg.norm(out(a, z)[:2] - [0, cy(z)])) + (.016 if edge_ else .030); row.append((r * math.cos(a), cy(z) + r * math.sin(a), z))
                R.append(row)
            M.grid(R, lambda i, j: (*GOLD, PAINT) if i in (0, 8) or j in (0, 9, 10) else (.9, .9, .94, STEEL), wt, closed=False, flip=True, uvs=(.3, .3))
            c = R[4][5]; d_ = np.array([math.cos(a0), math.sin(a0), 0]); M.ball(np.array(c) + d_ * .002, (.020, .020, .020), (*GOLD, PAINT), wt, 10, 6)
        plate(-math.pi / 2, .60, 1.40, 1.13); plate(math.pi / 2, .60, 1.42, 1.13); plate(0, .36, 1.30, 1.13); plate(math.pi, .36, 1.30, 1.13)
    # --- a long scarf over one shoulder, bangles
    if bare:      # a cloth round the neck, a thread, a string of gold beads
        skin_ = BVHTree.FromPolygons([tuple(p) for p in Q], mh.F['body']); hs = lambda p, d: hit(p, d, skin_)
        for s in (-1, 1):
            F_ = [hs((s * (.105 - .012 * t), -1, (1.02 + .43 * t) * H), (0, 1, 0)) for t in np.linspace(0, 1, 10)]; T_ = [hs((s * .090, y, 3), (0, 0, -1)) for y in np.linspace(-.05, .10, 6)]; B_ = [hs((s * (.088 - .075 * t), 1, (1.475 - .015 * t) * H), (0, -1, 0)) for t in np.linspace(0, 1, 5)]
            p, nn = strap(F_ + T_ + B_, .038, .007, lambda i, j: (*GOLD, PAINT) if i == 0 else dye(1 - .22 * (j % 2), DYE2), .006)
        strap([hs((-.10 + .20 * t, -1, (1.06 + .37 * t) * H), (0, 1, 0)) for t in np.linspace(0, 1, 12)], .003, .001, lambda i, j: (.80, .74, .60, PAINT), .002)
        for dip, nb_, r in ((.035, 34, .0052), (.105, 44, .0044)):
            for j in range(nb_):
                a = TAU * j / nb_ - math.pi / 2; z = (nz - .030) * H + .030 * math.sin(a) - dip * max(0, -math.sin(a)) ** 3; d = (math.cos(a), math.sin(a), 0); h_ = hs((0, ny, z), d)
                if h_: M.ball(h_[0] + np.array(d) * r * .6, (r,) * 3, gold, lambda p: {'spine_03': .8, 'neck_01': .2}, 5, 3)
    if short and coat == 'sari':      # wrapped round, over the breast and the left shoulder, and down the back
        F_ = [hit((-.155 + .265 * t, -1, (waist - .015) * (1 - t) + 1.425 * H * t), (0, 1, 0)) for t in np.linspace(0, 1, 15)]; T_ = [hit((.112, y, 3), (0, 0, -1)) for y in np.linspace(-.05, .11, 7)]; B_ = [hit((.110 - .03 * t, 1, (1.43 - .43 * t) * H), (0, -1, 0)) for t in np.linspace(0, 1, 10)]
        P_ = [q for q in F_ + T_ + B_ if q]; p = np.array([q[0] for q in P_]); nn = np.array([q[1] for q in P_]); K = np.array([.25, .5, .25])
        for _ in range(3): nn = np.stack([np.convolve(np.pad(nn[:, c], 1, 'edge'), K, 'valid') for c in range(3)], 1); p = np.stack([np.convolve(np.pad(p[:, c], 1, 'edge'), K, 'valid') for c in range(3)], 1)
        t_ = np.gradient(p, axis=0); s_ = np.cross(t_, nn); s_ /= np.linalg.norm(s_, axis=1)[:, None]
        if np.dot(np.cross(s_[1], t_[1]), nn[1]) < 0: s_ = -s_
        R = []
        for i, (q, n_, d) in enumerate(zip(p, nn, s_)):
            w = .100 - .038 * math.exp(-((i - 17) / 5) ** 2) + .02 * (i > 24); row = []
            for k in np.linspace(-1, 1, 11):
                b = q + d * w * k; h_ = hit(tuple(b + n_ * .25), tuple(-n_)); c_ = h_[0] if h_ and np.linalg.norm(h_[0] - b) < .11 else b; row.append(tuple(c_ + n_ * (.012 + .010 * (i > 11) + .004 * math.cos(k * 14))))
            R.append(row)
        q = np.array(R[-1]); 
        for i in range(1, 8): R.append([tuple(x_ + np.array([.004 * math.sin(i + j), .012 + .013 * i - .0009 * i * i, -.055 * i])) for j, x_ in enumerate(q)])
        gb = lambda i, j: gold if j in (0, 9) or i >= len(R) - 3 else dye(1 - .15 * (j % 2)); M.grid(R, gb, wt, closed=False, uvs=(.2, .9)); M.grid([[tuple(np.array(x_) - [0, 0, .001]) for x_ in r] for r in R[-9:]], lambda i, j: dye(.45), wt, closed=False, flip=True)
    if short:
        R = []
        for i in range(5):
            t = i / 4; z = waist - .012 + .045 * t; R.append([tuple(out(TAU * j / 48, waist + .012, .006 + .005 * math.sin(math.pi * t))[:2]) + (z,) for j in range(48)])
        M.grid(R, lambda i, j: (*GOLD, PAINT) if i in (1, 2) else dye(.9, DYE2), wt, uvs=(1., .05)); R = []
        for i in range(15 if coat != 'sari' else 0):
            t = i / 14; z = (1.455 - .40 * t) * H; x = .115 - .235 * t; hw = .050 + .012 * t; R.append([on(x + hw * k * .86, z - hw * k * .51, .008 + .004 * math.cos(k * 9)) for k in (-1, -.66, -.33, 0, .33, .66, 1)])
        if R: M.grid(R, lambda i, j: (*GOLD, PAINT) if j in (0, 5) else dye(1 - .18 * (j % 2)), wt, closed=False, uvs=(.12, .5))
        R = []
        for i in range(12 if coat != 'sari' else 0): t = i / 11; z = (1.455 - .52 * t) * H; x = .118 - .05 * t; R.append([on(x + .055 * k, z, .010 + .004 * math.cos(k * 9), True) for k in (-1, -.66, -.33, 0, .33, .66, 1)])
        if R: M.grid(R, lambda i, j: (*GOLD, PAINT) if j in (0, 5) else dye(1 - .18 * (j % 2)), wt, closed=False, flip=True, uvs=(.12, .5))
        for s, d in ((1, 'l'), (-1, 'r')):
            for k in range(4): x = hd[0] - .022 - .011 * k; M.grid([[(s * (x + .004 * math.cos(b)), hd[1] + (.0325 + .003 * math.sin(b)) * math.cos(TAU * j / 14), hd[2] + (.0265 + .003 * math.sin(b)) * math.sin(TAU * j / 14)) for j in range(14)] for b in (0, 1.6, 3.1, 4.7, 6.28)], lambda i, j, k=k: (*GOLD, PAINT) if k % 2 else (.5, .03, .05, PAINT), lambda p, d=d: {'lowerarm_' + d: .6, 'hand_' + d: .4}, flip=s < 0)
    o = M.finish('Coat', arm)
    # --- hands (and bare forearms) are the person's own skin
    x1 = .285 if short else hd[0] - .035; bf = [f for f in mh.F['body'] if (min(abs(Q[v][0]) for v in f) > x1 and Q[f[0]][2] > 1.2) or (bare and (waist - .06 < Q[f[0]][2] < (nz - .005) * H + .5 * (Q[f[0]][1] - ny) or Q[f[0]][2] < .235 * H)) or (coat == 'sari' and Q[f[0]][2] < .14 * H)]; use = np.unique(np.concatenate([np.array(f) for f in bf])); im = {int(v): i for i, v in enumerate(use)}
    H_ = Mesh(); H_.v = [tuple(p) for p in Q[use]]; H_.w = fit.weights(use, Q[use]); H_.f = [[im[v] for v in f] for f in bf]; H_.uv = [[(0, 0)] * len(f) for f in bf]; ph_ = photo('young_asian_' + fr['sex']); uvm = dict(zip(map(tuple, mh.F['body']), mh.FT['body']))
    H_.c = [[(*ph_(mh.VT[k]), SKIN) for k in uvm[tuple(f)]] for f in bf]; h = H_.finish('Hands', arm); bpy.context.view_layer.objects.active = h; d = h.modifiers.new('d', 'DECIMATE'); d.ratio = min(1, (4600 if bare else 2900 if coat == 'sari' else 2000 if short else 1500) / sum(len(f) - 2 for f in bf)); bpy.ops.object.modifier_move_to_index(modifier='d', index=0); bpy.ops.object.modifier_apply(modifier='d')
    bpy.ops.object.select_all(action='DESELECT'); h.select_set(True); o.select_set(True); bpy.context.view_layer.objects.active = o; bpy.ops.object.join(); o.name = 'Body'
    for p in o.data.polygons: p.material_index = 0
    while len(o.data.materials) > 1: o.data.materials.pop(index=1)
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.normals_make_consistent(inside=False) if False else None; bpy.ops.object.mode_set(mode='OBJECT')
    shadow(o); print(name, 'tris', sum(len(p.vertices) - 2 for p in o.data.polygons), 'verts', len(o.data.vertices))
    save(name)

def photo(skin):
    """How light the skin photo is at a point of the map, against its own average."""
    from PIL import Image; im = np.asarray(Image.open(f'{mh.A3}/textures/skin_{skin}.jpg').convert('RGB'), float) / 255; im = im ** 2.2; n = im.shape[0]
    m = im[int(n * .05):int(n * .4), int(n * .05):int(n * .6)].reshape(-1, 3); m = np.median(m, 0); return lambda uv: tuple(np.clip(im[int((1 - uv[1]) * (n - 1)) % n, int(uv[0] * (n - 1)) % n] / m, .3, 1.15))

def shadow(o, far=.16, rays=40, floor=.42):
    """Darkens creases and covered places: how much of the sky each point sees up close."""
    from mathutils.bvhtree import BVHTree
    me = o.data; bv = BVHTree.FromPolygons([v.co[:] for v in me.vertices], [p.vertices[:] for p in me.polygons]); rng = np.random.default_rng(3); D_ = rng.normal(size=(rays, 3)); D_ /= np.linalg.norm(D_, axis=1)[:, None]; ao = np.ones(len(me.vertices)); me.calc_loop_triangles()
    for v in me.vertices:
        n = np.array(v.normal); d = D_ * np.sign(D_ @ n)[:, None] + n * .3; p = v.co + v.normal * .004; k = 0.
        for q in d:
            h = bv.ray_cast(p, Vector(q), far)
            if h[0]: k += 1 - h[3] / far
        ao[v.index] = 1 - k / rays
    a = np.empty(len(me.loops) * 4, np.float32); ca = me.color_attributes['Col']; ca.data.foreach_get('color', a); a = a.reshape(-1, 4); li = np.empty(len(me.loops), int); me.loops.foreach_get('vertex_index', li); a[:, :3] *= np.clip(floor + (1 - floor) * (ao[li] / .92) ** 1.3, floor, 1)[:, None]; ca.data.foreach_set('color', a.ravel())

def save(name):
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, name + '.glb'), export_format='GLB', export_animations=False, export_yup=True, export_vertex_color='ACTIVE', export_all_vertex_colors=False)

def thing(name, fn):
    bpy.ops.wm.read_factory_settings(use_empty=True); M = Mesh(); fn(M); o = M.finish(name); print(name, 'tris', sum(len(p.vertices) - 2 for p in o.data.polygons)); save(name)

# --- Headgear: origin at the top of the skull, face towards -Y -------------------
def wound(M, rad, mid, bands, code=DYE2, seed=1, tones=(.78, 1.), base=.8):
    """A turban: strips of cloth wound one over the other on a soft bundle. bands: (lean, towards, height -1 to 1, half width, how far out, code or None)."""
    c = np.array([0, -.012, mid]); R = np.array(rad); rng = np.random.default_rng(seed); n = 26; soft = lambda p: p / (np.abs(p[0]) ** 2.5 + np.abs(p[1]) ** 2.5 + np.abs(p[2]) ** 2.5) ** .4
    M.grid([[tuple(c + soft(np.array([math.sin(t) * math.cos(TAU * j / 20), math.sin(t) * math.sin(TAU * j / 20), math.cos(t)])) * R) for j in range(20)] for t in [.001 + (math.pi - .002) * i / 9 for i in range(10)]], lambda i, j: dye(base, code), flip=True)
    for lean, to, d, hw, lift, cd in bands:
        N = np.array([math.sin(lean) * math.cos(to), math.sin(lean) * math.sin(to), math.cos(lean)]); u = np.cross(N, [0, 1, .01]); u /= np.linalg.norm(u); v = np.cross(N, u); tone = tones[0] + (tones[1] - tones[0]) * rng.random(); ph = rng.random(2) * TAU; rows = []
        for q, h in ((-1, -.035), (-.72, .012), (0, .028), (.72, .012), (1, -.035)):
            r = []
            for j in range(n):
                a = TAU * j / n; e = float(np.clip(d + q * hw * (1 + .22 * math.sin(2 * a + ph[0])) + .05 * math.sin(a + ph[1]), -.98, .98)); p = soft(N * e + (u * math.cos(a) + v * math.sin(a)) * math.sqrt(1 - e * e)); r.append(tuple(c + p * R * (1 + lift + h)))
            rows.append(r)
        k_ = (.62, .92, 1., .92, .62); cd = cd or code; M.grid(rows, (lambda i, j, t=tone: dye(t * k_[min(i, 4)], cd)) if not isinstance(cd, tuple) else (lambda i, j: cd))
def winds(k, lean, to, lo, hi, hw, lift=.01, step=.012, cross=0.):
    """k strips from low to high, each over the one before; cross: every other one leans the other way."""
    return [(lean * (1 if not cross or i % 2 else -cross), to + .35 * math.sin(i * 2.3), lo + (hi - lo) * i / max(k - 1, 1), hw, lift + step * (k - i) * .5 + .006 * (i % 2), None) for i in range(k)]
def tail(M, x, y, z, ln, w_, code=DYE2):
    R = [[(x + s * w_ * (1 + .5 * t), y + .05 * t + .008 * math.sin(t * 6 + s), z - ln * t) for s in (-1, -.33, .33, 1)] for t in [i / 7 for i in range(8)]]
    M.grid(R, lambda i, j: dye(.8 + .2 * (j % 2), code), closed=False); M.grid([[(a, b - .006, c) for a, b, c in r] for r in R], lambda i, j: dye(.6, code), closed=False, flip=True)
def jewel(M, y, z): M.ball((0, y, z), (.012, .008, .016), (.45, .02, .03, PAINT), None, 8, 6); M.tube([(0, y, z + .012), (0, y - .012, z + .05), (0, y - .002, z + .10)], [.004, .006, .001], (*GOLD, PAINT), None, 5)
def h_mughal(M): wound(M, (.116, .140, .082), -.020, winds(6, .50, 1.9, -.62, .62, .25, .01, .012, .55) + [(.20, -1.2, .02, .17, .085, (*GOLD, PAINT))], seed=2); jewel(M, -.166, -.02)
def h_plain(M): wound(M, (.109, .132, .082), -.022, winds(7, .52, 1.3, -.60, .66, .24, .01, .012, 1.), seed=5)
def h_rajput(M): wound(M, (.124, .144, .102), -.004, winds(10, .62, 2.2, -.72, .80, .18, .01, .010), seed=3, tones=(.70, 1.)); tail(M, .02, .11, -.02, .34, .03)
def h_afghan(M): wound(M, (.128, .150, .078), -.030, winds(7, .34, .9, -.60, .60, .26, .015, .016, .8), seed=8); M.tube([(0, -.01, -.02), (0, -.01, .05), (0, -.01, .085)], [.075, .055, .012], (.50, .32, .10, PAINT), None, 12); tail(M, -.05, .12, -.03, .30, .035)
def h_deccan(M): wound(M, (.124, .146, .074), -.018, winds(8, .46, 2.6, -.60, .66, .20, .01, .012), seed=4); M.ball((.01, .005, .045), (.05, .06, .028), dye(.9, DYE2), None, 12, 6, (0, .5))
def h_cap(M): M.ball((0, -.012, -.058), (.088, .110, .082), lambda i, j: (*GOLD, PAINT) if i > 6 else dye(.9, DYE2), None, 18, 8, (0, .5))
def h_helmet(M):
    M.ball((0, -.012, -.062), (.094, .116, .105), lambda i, j: (*GOLD, PAINT) if i >= 9 or j % 6 == 0 and i > 2 else (.88, .88, .92, STEEL), None, 24, 9, (0, .5)); M.tube([(0, -.012, .035), (0, -.012, .06), (0, -.012, .115)], [.014, .008, .001], (*GOLD, PAINT), None, 8); M.tube([(0, -.128, -.03), (0, -.136, -.08), (0, -.138, -.135)], [.006, .005, .009], (.9, .9, .9, STEEL), None, 6)
    for x in (-.045, .045): M.tube([(x, -.115, -.03), (x, -.125, .01), (x * 1.2, -.12, .085)], [.006, .007, .002], (*GOLD, PAINT), None, 5)
    A = [math.radians(-52 + 284 * j / 22) for j in range(23)]; R = [[((.092 + .053 * t) * math.cos(a), -.010 + (.111 + .026 * max(0, math.sin(a)) * (1 - t * .7) + .046 * t) * math.sin(a), -.066 - .20 * t) for a in A] for t in [i / 6 for i in range(7)]]
    M.grid(R, lambda i, j: (.55, .55, .58, MAIL), closed=False, flip=True, uvs=(.55, .22)); M.grid([[(x * .985, y * .985, z) for x, y, z in r] for r in R], lambda i, j: (.2, .2, .22, MAIL), closed=False, uvs=(.55, .22))
def h_hat(M):
    M.tube([(0, -.012, -.05), (0, -.012, .02), (0, -.012, .05)], [.098, .088, .07], (.07, .05, .04, PAINT), None, 18); M.grid([[((.09 + .11 * t) * math.cos(TAU * j / 24), -.012 + (.11 + .11 * t) * math.sin(TAU * j / 24), -.05 + .02 * t * math.cos(2 * TAU * j / 24)) for j in range(24)] for t in (0, .5, 1, 1.0, .5, 0)], lambda i, j: (.07, .05, .04, PAINT))
    M.tube([(.09, .0, -.02), (.12, .06, .04), (.10, .14, .05), (.06, .2, .0)], [.004, .02, .022, .003], (.7, .66, .6, PAINT), None, 6)
def h_veil(M):
    """Lies on the hair from just behind the brow, over a bun, and falls on the shoulders."""
    A = [math.radians(-28 + 236 * j / 34) for j in range(35)]; R = []
    for i in range(19):
        t = i / 18; ph = min(1, t / .42) * math.pi / 2; dn = max(0, t - .42) / .58; r = math.sin(ph); row = []
        for j, a in enumerate(A):
            bk = max(0, math.sin(a)); fo = dn * (.010 * math.sin(j * 1.25) + .006 * math.sin(j * 2.1 + 1)); x = (.093 * r + .050 * dn ** .7 + fo) * math.cos(a) * (1 + .10 * bk * dn); y = .012 + (.100 * r + .040 * dn ** .8 + fo) * math.sin(a) * (1 + .62 * bk * r * (1 - .35 * dn)); row.append((x, y, -.066 + .083 * math.cos(ph) + .012 * bk * r - .40 * dn + .02 * dn * math.sin(a)))
        R.append(row)
    M.grid(R, lambda i, j: (*GOLD, PAINT) if j in (0, 33, 34) or i >= 18 else dye(.84 + .16 * math.sin(j * 1.25), DYE2), closed=False, flip=True, uvs=(.5, .5)); M.grid([[(x * .985, (y - .012) * .985 + .012, z - .003) for x, y, z in r] for r in R], lambda i, j: dye(.5, DYE2), closed=False, uvs=(.5, .5))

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
    M.grid(R, lambda i, j: rim if i >= 7 else (BR if star and i in (3, 4) and j % 4 == 0 else shade(col, .8 + .2 * i / 8)), flip=True); M.grid([[(x, y + .010, z) for x, y, z in q] for q in R], lambda i, j: (*LEATHER, PAINT))
    for s_ in (-1, 1): M.tube([(s_ * .055, -depth * .75, -.075), (s_ * .012, .0, -.055), (0, .002, 0), (s_ * .012, .0, .055), (s_ * .055, -depth * .75, .075)], .0085, (.30, .05, .03, PAINT), None, 6)
    M.ball((0, -depth + .022, 0), (.06, .012, .06), (.34, .07, .04, PAINT), None, 12, 6)
    for k in range(4): a = math.pi / 4 + k * math.pi / 2; M.ball((r * .42 * math.cos(a), -depth * .85, r * .42 * math.sin(a)), (.03, .018, .03), boss, None, 10, 6)
def s_hide(M): dish(M, .25, .07, (.055, .03, .02, PAINT), (.14, .06, .03, PAINT), BR)
def s_steel(M): dish(M, .27, .08, (.85, .85, .9, STEEL), BR, BR, True)
def s_dyed(M): dish(M, .29, .075, dye(.95, DYE2), BR, (.85, .85, .9, STEEL), True)
def s_small(M): dish(M, .17, .05, (.8, .8, .85, STEEL), BR, BR)

if __name__ == '__main__':
    only = os.environ.get('ONLY', '')
    J = dict(m_kurta=('m', 'kurta'), m_jama=('m', 'jama'), m_padded=('m', 'padded'), m_mail=('m', 'jama', True, True, 'mail', .82), m_plate=('m', 'jama', True, True, 'plate', .85), f_jama=('f', 'jama'), f_mail=('f', 'jama', True, True, 'mail', .85), f_padded=('f', 'padded'), f_plate=('f', 'jama', True, True, 'plate', .87), f_ghagra=('f', 'ghagra', True, False), f_sari=('f', 'sari', False, False), m_dhoti=('m', 'dhoti', False, True))
    if only != 'things':
        for k, a in J.items():
            if not os.environ.get('JUST') or k in os.environ['JUST'].split(','): body(k, *a)
    if only != 'bodies':
        for k, fn in list(globals().items()):
            if k[:2] in ('h_', 'w_', 's_') and callable(fn) and (not os.environ.get('JUST') or k in os.environ['JUST'].split(',')): thing({'h': 'hat_', 'w': 'arm_', 's': 'shield_'}[k[0]] + k[2:], fn)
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
