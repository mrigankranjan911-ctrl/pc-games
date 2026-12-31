"""The MakeHuman base person (CC0) put into this game's skeleton: shapes, joints, weights and skin photos.
Needs the MakeHuman data folder (github.com/makehumancommunity/makehuman) and the ara3d-data npm package, whose skins,
eyes, lashes and hair were released as CC0 by the MakeHuman team in September 2020."""
import json, gzip, struct, os, math
import numpy as np
D = os.environ.get('MH', '/home/user/makehumancommunity/makehuman/makehuman/data'); A3 = os.environ.get('ARA', '/tmp/npk/ara3d-data/package/assets')
V, VT, F, FT = [], [], {}, {}; g = ''
for l in open(D + '/3dobjs/base.obj'):
    if l[:2] == 'v ': V.append([float(x) for x in l.split()[1:4]])
    elif l[:3] == 'vt ': VT.append([float(x) for x in l.split()[1:3]])
    elif l[:2] == 'g ': g = l.split()[1]
    elif l[:2] == 'f ':
        p = [q.split('/') for q in l.split()[1:]]; F.setdefault(g, []).append([int(a[0]) - 1 for a in p]); FT.setdefault(g, []).append([int(a[1]) - 1 for a in p])
V = np.array(V); VT = np.array(VT); _t = {}
def target(n):
    if n not in _t:
        d = np.zeros_like(V)
        for l in open(f'{D}/targets/{n}.target'):
            if l[0] not in '#\n': p = l.split(); d[int(p[0])] = [float(x) for x in p[1:4]]
        _t[n] = d
    return _t[n]
def T(n): return target(n % 'l') + target(n % 'r') if '%s' in n else target(n)
sm = lambda x, a, b: (lambda t: t * t * (3 - 2 * t))(np.clip((np.asarray(x, float) - a) / (b - a), 0, 1))
def shape(sex, mix, old=0., muscle=.25, extra={}):
    """The base person of this sex, mix of peoples and age. muscle: 0 average, 1 very strong, below 0 thin."""
    P = V.copy(); a = {'young': 1 - old, 'old': old}
    for age, w in a.items():
        if not w: continue
        for r, k in mix.items(): P += T(f'macrodetails/{r}-{sex}-{age}') * k * w
        m = 'maxmuscle' if muscle > 0 else 'minmuscle'; k = abs(muscle)
        P += (T(f'macrodetails/universal-{sex}-{age}-averagemuscle-averageweight') * (1 - k) + T(f'macrodetails/universal-{sex}-{age}-{m}-averageweight') * k) * w
    for n, k in extra.items(): P = P + T(n) * k
    return P
J_ = {k[6:]: np.unique(np.concatenate([np.array(f) for f in v])) for k, v in F.items() if k.startswith('joint-')}
def joint(P, n): return P[J_[n]].mean(0)

GAME = {'neck_01': 'neck01 neck02 neck03', 'thigh_{}': 'upperleg01.{} upperleg02.{}', 'calf_{}': 'lowerleg01.{} lowerleg02.{}', 'foot_{}': 'foot.{}', 'clavicle_{}': 'clavicle.{} shoulder01.{}',
        'upperarm_{}': 'upperarm01.{} upperarm02.{}', 'lowerarm_{}': 'lowerarm01.{} lowerarm02.{}', 'hand_{}': 'wrist.{} metacarpal1.{} metacarpal2.{} metacarpal3.{} metacarpal4.{}'}
for i, n in enumerate(('thumb', 'index', 'middle', 'ring', 'pinky')):
    for k in (1, 2, 3): GAME[f'{n}_0{k}_{{}}'] = f'finger{i + 1}-{k}.{{}}'
_w = json.load(open(D + '/rigs/default_weights.mhw'))['weights']; _of = {}
for k, v in GAME.items():
    for s in ('l', 'r'):
        for q in v.split(): _of[q.format(s.upper())] = k.format(s)
BONES = sorted(set(_of.values())) + ['ball_l', 'ball_r', 'TORSO', 'Head']; W = np.zeros((len(V), len(BONES)))
for k, v in _w.items():
    b = _of.get(k) or ('ball_' + k[-1].lower() if k[:3] == 'toe' else 'TORSO' if k.split('.')[0] in ('root', 'pelvis', 'breast') or k[:5] == 'spine' else 'Head'); i = BONES.index(b)
    for q in v: W[q[0], i] += q[1]
W /= np.maximum(W.sum(1), 1e-9)[:, None]

def rot(a, b):
    a = a / np.linalg.norm(a); b = b / np.linalg.norm(b); v = np.cross(a, b); c = a @ b; K = np.array([[0, -v[2], v[1]], [v[2], 0, -v[0]], [-v[1], v[0], 0]]); return np.eye(3) + K + K @ K / (1 + c)
def about(ax, t): ax = ax / np.linalg.norm(ax); K = np.array([[0, -ax[2], ax[1]], [ax[2], 0, -ax[0]], [-ax[1], ax[0], 0]]); return np.eye(3) + math.sin(t) * K + (1 - math.cos(t)) * K @ K
def stretch(ax, k): ax = ax / np.linalg.norm(ax); return np.eye(3) + (k - 1) * np.outer(ax, ax)
Z = lambda P: np.stack([P[..., 0], -P[..., 2], P[..., 1]], -1)
class Fit:
    """Moves points of the base person into the game's skeleton (arms out, metres, face towards -Y). B: bone name -> head position."""
    def __init__(s, P, B, head=1.0):
        B = {k: np.array(v) for k, v in B.items()}; Q = Z(P); j = lambda n: Z(joint(P, n)); low = Q[J_['ground']].mean(0)[2]
        s.k = k = B['upperarm_l'][2] / (j('l-shoulder')[2] - low); s.M, s.J, s.H = {}, {}, {}; neck = j('neck')
        s.y = (B['upperarm_l'][1] - j('l-shoulder')[1] * k) * .5 + (B['thigh_l'][1] - j('l-upper-leg')[1] * k) * .5
        s.head = head; o = np.array([0, s.y, -low * k])
        for n in ('TORSO', 'neck_01'): s.M[n], s.J[n], s.H[n] = np.eye(3) * k, neck, neck * k + o
        hj = j('neck'); s.M['Head'], s.J['Head'], s.H['Head'] = np.eye(3) * k * head, hj, hj * k + o; s.M['neck_01'] = np.diag([k, k, k])
        for d, q in (('l', 1), ('r', -1)):
            def seg(b, a0, a1, b1, up=None):
                x, y = j(f'{d}-{a0}'), j(f'{d}-{a1}'); x2, y2 = B[f'{b}_{d}'], B[f'{b1}_{d}'] if isinstance(b1, str) else b1; ln = np.linalg.norm(y2 - x2) / (np.linalg.norm(y - x) * k); R = rot(y - x, y2 - x2) @ stretch(y - x, ln) * k
                s.M[f'{b}_{d}'], s.J[f'{b}_{d}'], s.H[f'{b}_{d}'] = R, x, x2; return y2 - x2
            s.M['clavicle_' + d], s.J['clavicle_' + d], s.H['clavicle_' + d] = np.eye(3) * k, j(d + '-shoulder'), B['upperarm_' + d] * np.array([1, .5, 1]) + np.array([0, .5, 0]) * (j(d + '-shoulder') * k + o)
            seg('upperarm', 'shoulder', 'elbow', 'lowerarm'); ax = seg('lowerarm', 'elbow', 'hand', 'hand')
            # the hand is turned so that the knuckles lie as they do in the game's rest pose
            a = j(d + '-finger-3-1') - j(d + '-hand'); c = j(d + '-finger-2-1') - j(d + '-finger-5-1'); a2 = B['middle_01_' + d] - B['hand_' + d]; c2 = B['index_01_' + d] - B['pinky_01_' + d]
            def frame(a, c): a = a / np.linalg.norm(a); c = c - a * (a @ c); c /= np.linalg.norm(c); return np.stack([a, c, np.cross(a, c)], 1)
            R = frame(a2, c2) @ frame(a, c).T; s.M['hand_' + d], s.J['hand_' + d], s.H['hand_' + d] = R * k, j(d + '-hand'), B['hand_' + d]; R0 = rot(j(d + '-hand') - j(d + '-elbow'), ax); L = R @ R0.T; u = ax / np.linalg.norm(ax)
            s.H['tw_' + d] = (math.atan2(np.array([L[2, 1] - L[1, 2], L[0, 2] - L[2, 0], L[1, 0] - L[0, 1]]) @ u, np.trace(L) - 1 + 1e-9), u, j(d + '-elbow'), j(d + '-hand'))
            for i, n in enumerate(('thumb', 'index', 'middle', 'ring', 'pinky')):
                for m in (1, 2, 3): seg(f'{n}_0{m}', f'finger-{i + 1}-{m}', f'finger-{i + 1}-{m + 1}', f'{n}_0{m + 1}' if m < 3 else f'{n}_04_leaf')
            seg('thigh', 'upper-leg', 'knee', 'calf'); an = j(d + '-ankle'); fz = np.array([B['foot_' + d][0], B['foot_' + d][1], (an[2] - Q[F_['foot']][:, 2].min()) * k]); seg('calf', 'knee', 'ankle', fz)
            t = j(d + '-foot-2') - an; yaw = math.atan2(t[0], -t[1]); R = about(np.array([0, 0, 1.]), -yaw) * k
            for b in ('foot_', 'ball_'): s.M[b + d], s.J[b + d], s.H[b + d] = R, an, fz
        s.B = B; s.top = None
    def __call__(s, P, idx=None):
        Q = Z(P); w = W if idx is None else W[idx]; out = np.zeros_like(Q)
        for i, b in enumerate(BONES):
            m = w[:, i] > 0
            if not m.any(): continue
            q = (Q[m] - s.J[b]) @ s.M[b].T
            if b.startswith('lowerarm'):
                an, u, e, h = s.H['tw_' + b[-1]]; t = np.clip((Q[m] - e) @ (h - e) / ((h - e) @ (h - e)), 0, 1) * an; c = np.cos(t)[:, None]; q = q * c + np.cross(u, q) * np.sin(t)[:, None] + u * (q @ u)[:, None] * (1 - c)
            out[m] += w[m, i][:, None] * (q + s.H[b])
        return out
    def of_head(s, P): return (Z(P) - s.J['Head']) @ s.M['Head'].T + s.H['Head']
    def weights(s, idx, pts):
        """Names and shares of the game's bones; the back is split by height."""
        B = s.B; z = [B[b][2] for b in ('pelvis', 'spine_01', 'spine_02', 'spine_03')]; out = []
        for i, p in zip(idx, pts):
            d = {b: W[i, n] for n, b in enumerate(BONES) if W[i, n] > .004}; t = d.pop('TORSO', 0)
            if t: d.update(spine(z, p[2], t, d))
            out.append(d)
        return out
def spine(z, h, t, d={}):
    n = ('pelvis', 'spine_01', 'spine_02', 'spine_03'); h = min(max(h, z[0]), z[3]); i = max(k for k in range(3) if h >= z[k]) if h > z[0] else 0; u = (h - z[i]) / (z[i + 1] - z[i]); return {n[i]: t * (1 - u), n[i + 1]: t * u} if u > 0 else {n[i]: t}
F_ = {'foot': np.array([i for i in range(13380) if V[i, 1] < -7.9])}

def skeleton(sex, SRC):
    """The game's skeleton, empty, and where its bones sit."""
    import bpy; bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=os.path.join(SRC, ('Female_Ranger' if sex == 'f' else 'Male_Peasant') + '.gltf'))
    arm = next(o for o in bpy.data.objects if o.type == 'ARMATURE'); [bpy.data.objects.remove(o) for o in list(bpy.data.objects) if o != arm]
    return arm, {b.name: list(arm.matrix_world @ b.head_local) for b in arm.data.bones}
MIX = {'caucasian': .62, 'asian': .16, 'african': .22}
FRAME = {'m': dict(sex='male', muscle=.12, extra={'neck/neck-scale-vert-decr': .55, 'neck/neck-scale-horiz-incr': .35, 'neck/neck-scale-depth-incr': .3}), 'f': dict(sex='female', muscle=-.1, extra={'neck/neck-scale-vert-decr': .45})}
HEAD = {'m': 1.03, 'f': 1.06}


def pack(f):
    b = open(f'{A3}/{f}', 'rb').read(); b = gzip.decompress(b) if b[:2] == b'\x1f\x8b' else b; n = struct.unpack('<I', b[4:8])[0]; h = json.loads(b[8:8 + n]); o = 8 + n; o += -o % 4; r = {'meta': h['meta']}
    for a in h['arrays']: t = {'Uint32Array': '<u4', 'Float32Array': '<f4', 'Uint8Array': 'u1', 'Uint16Array': '<u2', 'Int32Array': '<i4'}[a['type']]; r[a['name']] = np.frombuffer(b, t, a['length'], o + a['offset'])
    return r
class Worn:
    """Something that hangs on the base person (eyes, lashes, hair): follows any shape."""
    def __init__(s, f):
        k = pack(f'proxies/{f}.pack'); s.meta = k['meta']; s.ref = k['refs'].reshape(-1, 3).astype(int); s.w = k['weights'].reshape(-1, 3); s.off = k['offsets'].reshape(-1, 3); s.uv = k['uvs'].reshape(-1, 2); n = k['faceSizes'].astype(int); c = np.concatenate([[0], np.cumsum(n)]); s.f = [k['faceVerts'][a:b].tolist() for a, b in zip(c, c[1:])]; s.ft = [k['faceUVs'][a:b].tolist() for a, b in zip(c, c[1:])]
    def on(s, P): sc = np.array([abs(P[a][i] - P[b][i]) / d for i, (a, b, d) in enumerate(s.meta['scale'])]); return (P[s.ref] * s.w[..., None]).sum(1) + s.off * sc
