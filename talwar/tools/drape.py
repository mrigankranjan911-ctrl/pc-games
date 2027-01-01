"""Lets cloth fall on a body: Blender's own cloth, run without a window. Used by build_people.py."""
import bpy, math
import numpy as np

def split(V, F, W):
    """Every face in four. W: list of bone -> share."""
    V = [np.array(p) for p in V]; W = [dict(w) for w in W]; mid, out = {}, []
    def m(ids):
        k = tuple(sorted(ids))
        if k not in mid:
            mid[k] = len(V); V.append(np.mean([V[i] for i in k], 0)); w = {}
            for i in k:
                for b, q in W[i].items(): w[b] = w.get(b, 0) + q / len(k)
            W.append(w)
        return mid[k]
    for f in F:
        c = m(f) if len(f) > 3 else None; e = [m((f[i], f[(i + 1) % len(f)])) for i in range(len(f))]
        if c is None: out += [[f[0], e[0], e[2]], [e[0], f[1], e[1]], [e[2], e[1], f[2]], [e[0], e[1], e[2]]]
        else: out += [[f[i], e[i], c, e[i - 1]] for i in range(len(f))]
    return np.array(V), out, W

def arms_down(B, W, deg=62):
    """One 4x4 for each point: where it goes when the arms hang. Only the arms move."""
    M = {}
    for d, q in (('l', 1), ('r', -1)):
        o = np.array(B['upperarm_' + d]); a = q * math.radians(deg); R = np.array([[math.cos(a), 0, math.sin(a)], [0, 1, 0], [-math.sin(a), 0, math.cos(a)]]); m = np.eye(4); m[:3, :3] = R; m[:3, 3] = o - R @ o
        for b in B:
            if b.endswith('_' + d) and b.split('_')[0] in ('upperarm', 'lowerarm', 'hand', 'thumb', 'index', 'middle', 'ring', 'pinky'): M[b] = m
    out = np.zeros((len(W), 4, 4))
    for i, w in enumerate(W):
        t = sum(w.values()) or 1
        for b, k in w.items(): out[i] += M.get(b, np.eye(4)) * (k / t)
    return out
move = lambda M, P: np.einsum('nij,nj->ni', M[:, :3, :3], P) + M[:, :3, 3]
def back(M, P): return np.linalg.solve(M[:, :3, :3], (P - M[:, :3, 3])[..., None])[..., 0]

def mesh(name, V, F):
    me = bpy.data.meshes.new(name); me.from_pydata([tuple(map(float, p)) for p in V], [], [list(map(int, f)) for f in F]); o = bpy.data.objects.new(name, me); bpy.context.collection.objects.link(o); return o

def fall(body, bodyF, V, F, rest, pin, frames=45, bend=.4, stiff=12., mass=.25, gap=.004, own=False, jit=0., gravity=1.0, fold=True):
    """V: where the cloth starts. rest: its shape before it's put on, which is larger, so it folds. pin: 0 to 1 for each point."""
    sc = bpy.context.scene; sc.gravity = (0, 0, -9.81 * gravity); sc.frame_start = 1; sc.frame_end = frames
    rg = np.random.default_rng(7); V = np.array(V, float); c_ = V.mean(0); dr = (V - c_) * [1, 1, 0]; dr /= np.maximum(np.linalg.norm(dr, axis=1), 1e-9)[:, None]; fr = rg.normal(size=(5, 3)) * [45, 45, 70]; ph = rg.random(5) * 6.28; V += dr * (jit * np.abs(np.sin(V @ fr.T + ph).sum(1)) * (1 - np.minimum(1, pin)))[:, None]      # uneven to begin with, or it would only shrink
    b = mesh('collider', body, bodyF); b.modifiers.new('c', 'COLLISION'); b.collision.thickness_outer = gap; b.collision.thickness_inner = .03; b.collision.cloth_friction = 6; b.collision.damping = .6
    o = mesh('cloth', rest, F); o.shape_key_add(name='Basis'); k = o.shape_key_add(name='worn'); k.data.foreach_set('co', np.asarray(V, np.float32).ravel()); k.value = 1
    g = o.vertex_groups.new(name='pin')
    for i, p in enumerate(pin):
        if p > 0: g.add([i], float(p), 'REPLACE')
    m = o.modifiers.new('cloth', 'CLOTH'); s = m.settings; s.quality = 7; s.mass = mass; s.tension_stiffness = s.compression_stiffness = stiff; s.shear_stiffness = stiff * .4; s.bending_stiffness = bend; s.air_damping = 1.5; s.tension_damping = s.compression_damping = 6; s.bending_damping = .6
    s.vertex_group_mass = 'pin'; s.pin_stiffness = 1.; s.rest_shape_key = o.data.shape_keys.key_blocks['Basis']
    c = m.collision_settings; c.distance_min = gap; c.collision_quality = 3; c.use_self_collision = own; c.self_distance_min = .004; c.self_friction = 4
    m.point_cache.frame_start = 1; m.point_cache.frame_end = frames
    for f in range(1, frames + 1): sc.frame_set(f)
    e = o.evaluated_get(bpy.context.evaluated_depsgraph_get()); q = e.to_mesh(); out = np.empty(len(q.vertices) * 3, np.float32); q.vertices.foreach_get('co', out); out = out.reshape(-1, 3).astype(float); e.to_mesh_clear()
    bpy.data.objects.remove(o); bpy.data.objects.remove(b); sc.frame_set(1); return out

def smooth(V, F, n, k=.5, keep=None):
    import collections; nb = collections.defaultdict(set)
    for f in F:
        for a, b in zip(f, f[1:] + f[:1]): nb[a].add(b); nb[b].add(a)
    V = V.copy()
    for _ in range(n):
        N = np.array([V[list(nb[i])].mean(0) if nb[i] else V[i] for i in range(len(V))]); d = (N - V) * k
        if keep is not None: d *= (1 - np.asarray(keep))[:, None]
        V = V + d
    return V
def clear(V, tree, gap):
    """Pushes points that went into the body back out again."""
    V = V.copy()
    for i, p in enumerate(V):
        h = tree.find_nearest(tuple(p))
        if h[0]:
            n = np.array(h[1]); d = (p - np.array(h[0])) @ n
            if d < gap and np.linalg.norm(p - np.array(h[0])) < .12: V[i] = p + n * (gap - d)
    return V
def normals(V, F):
    N = np.zeros_like(V)
    for f in F:
        c = np.cross(V[f[2]] - V[f[0]], V[f[-1]] - V[f[1]]) if len(f) > 3 else np.cross(V[f[1]] - V[f[0]], V[f[2]] - V[f[0]]); N[f] += c
    return N / np.maximum(np.linalg.norm(N, axis=1), 1e-12)[:, None]
