"""Hair and beards as small cards of strands that grow out of the skin. Every card is traced step by step over the head: it leaves
the skin, follows the way hair falls there, and is pushed out again wherever it would sink in. Lengths are in decimetres."""
import math
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from PIL import Image, ImageDraw, ImageFilter
TILES = 8
unit = lambda v: v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)
def sm(x, a, b): t = np.clip((np.asarray(x, float) - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)

class Skin:
    """The head's surface, for finding the nearest skin and tying a card to it."""
    def __init__(s, P, faces):
        s.P = P; s.t = np.array([[f[a], f[b], f[c]] for f in faces for a, b, c in ((0, 1, 2), (0, 2, 3))[:len(f) - 2] if len({f[a], f[b], f[c]}) == 3]); s.bv = BVHTree.FromPolygons([tuple(map(float, p)) for p in P], [tuple(map(int, q)) for q in s.t])
        N = np.zeros_like(P); a, b, c = (P[s.t[:, i]] for i in range(3)); n = np.cross(b - a, c - a); s.area = np.linalg.norm(n, axis=1) / 2
        for i in range(3): np.add.at(N, s.t[:, i], n)
        s.N = unit(N)
    def near(s, p):
        """For each point: the nearest skin, its normal, how far out the point is, and the triangle with its three shares."""
        idx = np.empty(len(p), int); q = np.empty_like(p)
        for i, x in enumerate(p): h = s.bv.find_nearest(Vector(x)); idx[i] = h[2]; q[i] = h[0]
        t = s.t[idx]; a, b, c = (s.P[t[:, i]] for i in range(3)); v0, v1, v2 = b - a, c - a, q - a; d00, d01, d11, d20, d21 = [(x * y).sum(1) for x, y in ((v0, v0), (v0, v1), (v1, v1), (v2, v0), (v2, v1))]; den = np.maximum(d00 * d11 - d01 * d01, 1e-12); v = (d11 * d20 - d01 * d21) / den; w = (d00 * d21 - d01 * d20) / den; bw = np.stack([1 - v - w, v, w], 1)
        n = unit((s.N[t] * bw[..., None]).sum(1)); return q, n, ((p - q) * n).sum(1), t, bw
    def scatter(s, density, n, rng):
        """n roots spread over the skin, thick where density says so."""
        out = []
        m = s.area * np.maximum(density(s.P[s.t].mean(1)), 0); have = 0; pr = s.area * (sum(density(s.P[s.t[:, i]]) for i in range(3)) + density(s.P[s.t].mean(1)) > .01); pr = pr / pr.sum()
        while have < n:
            k = rng.choice(len(s.t), n * 6, p=pr); u = np.sqrt(rng.random(len(k))); v = rng.random(len(k)); q = (s.P[s.t[k]] * np.stack([1 - u, u * (1 - v), u * v], 1)[..., None]).sum(1); q = q[rng.random(len(q)) < density(q)]; out.append(q); have += len(q)
        q = np.concatenate(out); keep = [0]      # spread them evenly: always take the one furthest from its neighbours among a few
        q = q[:max(n * 3, 10)]; d = np.linalg.norm(q - q[0], axis=1)
        for _ in range(n - 1): i = int(np.argmax(d * (.75 + .5 * rng.random(len(d))))); keep.append(i); d = np.minimum(d, np.linalg.norm(q - q[i], axis=1))
        return q[keep]

def grow(skin, roots, way, length, wide, seg, rng, lift=.35, pull=.0, out=.02, body=None, wave=0., taper=.75, flat=.8, root=.55):
    """way(points, t): where hair wants to go. Returns a dict of cards: points, uv, colours, normals, faces."""
    n = len(roots); length = np.broadcast_to(length, n); wide = np.broadcast_to(wide, n); lift = np.broadcast_to(lift, n)[:, None]; out = np.broadcast_to(out, n); q, nn, _, _, _ = skin.near(roots); p = q - nn * .015; path = [p]; norm = [nn]; yaw = rng.normal(size=n) * .20; ph = rng.random(n) * 6.3
    d = unit(way(p, 0.) + nn * lift)
    for i in range(1, seg + 1):
        t = i / seg; w = way(p, t); w = w + np.cross(nn, w) * (yaw + wave * np.sin(ph + t * 7))[:, None]; d = unit(d * .45 + unit(w + nn * lift * (1 - t) ** 2) * .55 + np.array([0, -pull * t, 0])); p = p + d * (length / seg)[:, None]
        for sk, o in ((skin, out),) + (((body[0], out + body[1]),) if body else ()):
            q, m, h, _, _ = sk.near(p); need = o * min(1, t * 3); low = (h < need) & (np.linalg.norm(p - q, axis=1) < 1.2); p = np.where(low[:, None], q + m * need[:, None], p); m_ = m if sk is skin else m_
            if sk is not skin: nn2 = m
        nn = unit(m_ if not body else m_ * (1 - np.clip(t * 1.2 - .5, 0, 1)) + nn2 * np.clip(t * 1.2 - .5, 0, 1)); d = unit(p - path[-1]); path.append(p); norm.append(nn)
    path = np.array(path); norm = np.array(norm); T = np.gradient(path, axis=0); T = unit(T); N = unit(norm - T * (norm * T).sum(-1, keepdims=True)); roll = rng.normal(size=n) * (1 - flat); S = unit(np.cross(T, N)); S = S * np.cos(roll)[None, :, None] + N * np.sin(roll)[None, :, None]; N = np.where((np.cross(S, T) * N).sum(-1, keepdims=True) > 0, N, N)
    tile = rng.integers(0, TILES, n); flip = rng.random(n) < .5; shade = rng.random(n); V, UV, C, NN, Fs = [], [], [], [], []
    for i in range(seg + 1):
        t = i / seg; w = (wide * (1 - (1 - taper) * t) * (root + (1 - root) * min(1, t * 3.5)))[:, None] / 2
        for sd in (0, 1): V.append(path[i] + S[i] * w * (sd * 2 - 1)); u = np.where(flip, 1 - sd, sd); UV.append(np.stack([(tile + .02 + .96 * u) / TILES, np.full(n, 1 - t * .985 - .008)], 1)); C.append(np.stack([np.full(n, .35 + .65 * sm(t, 0, .6)), shade, np.full(n, t), np.ones(n)], 1)); NN.append(unit(N[i] + S[i] * (sd * 2 - 1) * .35))
    m = lambda i, sd: (i * 2 + sd) * n
    for i in range(seg): a = np.arange(n); Fs.append(np.stack([a + m(i, 0), a + m(i, 1), a + m(i + 1, 1), a + m(i + 1, 0)], 1))
    return dict(p=np.concatenate(V), uv=np.concatenate(UV), c=np.concatenate(C), n=np.concatenate(NN), f=np.concatenate(Fs))
def join(*G):
    o = 0; F = []
    for g in G: F.append(g['f'] + o); o += len(g['p'])
    return {**{k: np.concatenate([g[k] for g in G]) for k in ('p', 'uv', 'c', 'n')}, 'f': np.concatenate(F)}

def soft(f, p, r=.13): return np.mean([f(p + np.array(o) * r) for o in ((0, 1, 0), (.7, .7, 0), (-.7, .7, 0), (0, .6, .6), (0, .6, -.6), (0, -.8, .4), (0, -.5, -.6))], 0)
def beards(skin, paint, eye, mouth, chin, rng):
    """The pieces that styles are put together from. mouth, chin: heights."""
    lip = np.zeros
    def mask(i): return lambda p: paint(p, lip(len(p)), np.full(len(p), .5))[:, i]
    B, M, C = mask(4), mask(5), mask(14); nolip = lambda f: lambda p: f(p) * ((np.abs(p[:, 0]) > .20) | (np.abs(p[:, 1] - mouth) > .10))
    def fall(p, t): ax = np.abs(p[:, 0]); under = sm(chin + .22 - p[:, 1], 0, .25); return np.stack([-np.sign(p[:, 0]) * .10 * sm(ax, .1, .5), -1 + .35 * under, .30 + .45 * under], 1)
    def tache(p, t): s = np.where(p[:, 0] >= 0, 1., -1.); ax = np.abs(p[:, 0]); return np.stack([s * (.75 + .3 * sm(ax, 0, .15)), -.55 - .9 * sm(ax, .22, .36), .25 - .4 * sm(ax, .1, .3)], 1)
    r = skin.scatter(nolip(M), 150, rng); ax = np.abs(r[:, 0]); out = dict(BeardLip=grow(skin, r, tache, (.13 + .05 * sm(ax, .1, .3)) * (.8 + .4 * rng.random(len(r))), .075, 4, rng, lift=.40, out=.035 + .03 * rng.random(len(r)), pull=.1))
    # ends waxed and turned up
    k = 34; sd = np.where(np.arange(k) % 2, 1., -1.); a = rng.random(k); r = np.stack([sd * (.24 + .12 * a), mouth + .07 - .05 * a + rng.normal(size=k) * .018, np.full(k, 1.5)], 1)
    def curl(p, t): s = np.where(p[:, 0] >= 0, 1., -1.); return np.stack([s * (1. - .7 * t), np.full(len(p), -.35 + 1.9 * t), np.full(len(p), -.35 + .3 * t)], 1)
    out['BeardCurl'] = grow(skin, r, curl, .30 * (.7 + .4 * rng.random(k)), .05, 7, rng, lift=.35, out=.05, taper=.35)
    def full(n, cheek, low, wide, seg, only=None, pull=.25, lift=.34):
        f = nolip(B if only is None else mask(only)); r = skin.scatter(lambda p: f(p) * (.25 + .75 * sm(soft(B, p), .35, .9)), n, rng); e = soft(B, r); ax = np.abs(r[:, 0]); down = sm(chin + .42 - r[:, 1], 0, .40) * sm(r[:, 2], .55, 1.15) * (1 - .55 * sm(ax, .25, .7)); L = (cheek * (1 - down) + low * down) * (.50 + .50 * sm(e, .3, .95)) * (.72 + .5 * rng.random(n)); w = wide * (.7 + .3 * sm(e, .2, .9))
        return grow(skin, r, fall, L, w, seg, rng, lift=lift, pull=pull, out=.02 + .06 * rng.random(n) * sm(e, .3, 1), wave=.15, taper=.6, flat=.7)
    out['BeardChin'] = full(170, .18, .34, .11, 5, only=9); out['BeardShort'] = full(900, .13, .17, .13, 3, pull=.1); out['BeardFull'] = full(900, .20, .42, .14, 5); out['BeardLong'] = full(860, .24, .90, .15, 7)
    return out

def nape(skin, scalp, eye, rng, n=260):
    """What shows below a turban or helmet: the hair at the back of the neck and a lock before each ear."""
    f = lambda p: scalp(p) * (p[:, 1] < eye[1] + .42) * (p[:, 1] > eye[1] - .75)
    r = skin.scatter(f, n, rng); back = 1 - sm(r[:, 2], .0, .45); L = (.24 + .22 * back) * (.8 + .3 * rng.random(n))
    def way(p, t): b = 1 - sm(p[:, 2], .0, .45); return np.stack([np.sign(p[:, 0]) * .06, np.full(len(p), -1.), .05 - .35 * b * t], 1)
    return grow(skin, r, way, L, .12, 4, rng, lift=.25, pull=.2, out=.02 + .03 * rng.random(n), wave=.2, taper=.35)

def crop(skin, scalp, eye, rng, n=560, at=-.20, over=.42):
    """A bare-headed man: thick hair combed back off the brow, longer at the neck."""
    r = skin.scatter(scalp, n, rng); top = sm(r[:, 1], eye[1] + .45, eye[1] + .95); back = 1 - sm(r[:, 2], -.1, .5); front = sm(r[:, 2], .7, 1.2) * top; L = (.42 + .55 * top + .18 * back) * (.75 + .4 * rng.random(n))
    def way(p, t):
        fr = sm(p[:, 2], .45, 1.05); up_ = sm(p[:, 1], eye[1] + .45, eye[1] + .95); rear = 1 - sm(p[:, 2], -.35, .25); side = 1 - up_; part = np.where(p[:, 0] > at, 1., -1.) * sm(np.abs(p[:, 0] - at), 0, .1)
        return np.stack([part * over * up_ * (1 - rear), .55 * fr * side + .1 * fr - 1.15 * rear - .75 * side * (1 - fr), -1. * (1 - 1.2 * rear) * (.45 + .55 * np.maximum(up_, fr))], 1)
    return grow(skin, r, way, L, .20 + .05 * top, 7, rng, lift=.14 + .30 * front, pull=.35, out=.035 + .09 * rng.random(n) * (.4 + .6 * top), wave=.28, taper=.6, root=.3)

def drawn(skin, scalp, eye, rng, knot, n=460):
    """Parted in the middle and drawn back over the ears to one place behind."""
    r = skin.scatter(lambda p: scalp(p) * (.30 + .70 * np.exp(-(p[:, 0] / .16) ** 2) * (p[:, 1] > eye[1] + .5)), n, rng); r[:, 0] += np.where(r[:, 0] >= 0, .012, -.012); knot = knot(r) if callable(knot) else knot; d = np.linalg.norm(r - knot, axis=1)
    def way(p, t): to = unit(knot - p); s = np.where(p[:, 0] >= 0, 1., -1.); f = sm(p[:, 2], .2, 1.0) * sm(p[:, 1], eye[1] + .4, eye[1] + .8); return to + np.stack([s * f * 1.0 * sm(.72 - np.abs(p[:, 0]), 0, .3), -.10 * f, 0 * f], 1)
    return grow(skin, r, way, np.minimum(d * 1.05, 1.5) * (.8 + .25 * rng.random(n)), .19 * (.30 + .70 * sm(soft(scalp, r, .16), .55, 1.)), 8, rng, lift=.10, out=.03 + .05 * rng.random(n), wave=.05, taper=.8, flat=.95, root=.03 + .65 * sm(r[:, 1], eye[1] + .70, eye[1] + .92) * (1 - sm(r[:, 2], .60, .90)))
def tied(skin, scalp, eye, rng, knot=None, R=(.40, .37, .27), way=(0, 0, -.10), n=460):
    """Wound into a knot: low at the back, unless knot says where."""
    knot = np.array([0, eye[1] + .12, -.46]) if knot is None else knot; g = [drawn(skin, scalp, eye, rng, knot, n)]
    g += [ball(knot, R, way, rng), wisps(skin, scalp, eye, rng)]; return join(*g)
def ball(knot, R, way, rng, m=110):
    """A knot: cards wound round a flattened ball."""
    a = rng.random(m) * 6.283; z = rng.uniform(-.9, .9, m); R = np.array(R); c = knot + np.array(way); seg = 6; V, UV, C, NN, Fs = [], [], [], [], []; tile = rng.integers(0, TILES, m); sh = rng.random(m); tilt = rng.normal(size=m) * .5
    for i in range(seg + 1):
        t = i / seg; th = a + t * 1.9; e = np.clip(z + tilt * (t - .5) * .5, -.96, .96); r_ = np.sqrt(1 - e * e); x = np.stack([np.cos(th) * r_, np.sin(th) * r_, -e], 1); nn = unit(x / R); w = np.stack([-np.cos(th) * e, -np.sin(th) * e, -r_], 1)
        for sd in (0, 1): V.append(c + (x + unit(w) * (sd * 2 - 1) * .17) * R * (1 + .07 * sh[:, None])); UV.append(np.stack([(tile + .02 + .96 * sd) / TILES, np.full(m, 1 - .1 - t * .5)], 1)); C.append(np.stack([.45 + .55 * sm(np.abs(e), 1., .4) * 1. + 0 * e, sh, np.full(m, .5), np.ones(m)], 1)); NN.append(nn)
    for i in range(seg): q = np.arange(m); Fs.append(np.stack([q + 2 * i * m, q + (2 * i + 1) * m, q + (2 * i + 3) * m, q + (2 * i + 2) * m], 1))
    return dict(p=np.concatenate(V), uv=np.concatenate(UV), c=np.clip(np.concatenate(C), 0, 1), n=np.concatenate(NN), f=np.concatenate(Fs))
def wisps(skin, scalp, eye, rng, n=9):
    """A few loose hairs at the temples."""
    r = skin.scatter(lambda p: scalp(p) * (np.abs(p[:, 0]) > .5) * (p[:, 2] > .45) * (p[:, 1] < eye[1] + .75), n, rng); way = lambda p, t: np.stack([np.sign(p[:, 0]) * (.25 - .3 * t), np.full(len(p), -1.), np.full(len(p), .25 - .5 * t)], 1); G = grow(skin, r, way, .35 + .5 * rng.random(n), .035, 7, rng, lift=.35, out=.05, wave=.5, taper=.4)
    # fine short hair along the brow, so the hair doesn't start at a hard edge
    m = 330; e = skin.scatter(lambda p: (lambda k: sm(k, .12, .35) * (1 - sm(k, .60, .85)))(soft(scalp, p, .10)) * (p[:, 2] > .25) * (p[:, 1] > eye[1] + .15), m, rng)
    back = lambda p, t: np.stack([np.sign(p[:, 0]) * (.75 - .5 * sm(np.abs(p[:, 0]), .3, .7)), .25 - .5 * sm(np.abs(p[:, 0]), .4, .75), np.full(len(p), -.8)], 1)
    return join(G, grow(skin, e, back, .30 + .25 * rng.random(m), .042, 4, rng, lift=.06, out=.018, wave=.12, taper=.5, flat=.95, root=.0))
def tube(path, R, rng, sides=7, turns=1., dark=1., inner=False):
    """A lock of hair as a soft tube, its strands running along it."""
    n = len(path); T = unit(np.gradient(path, axis=0)); A = unit(np.cross(T, np.array([0, 0, 1.]))); B = np.cross(T, A); s_ = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))]); V, UV, C, N = [], [], [], []; tl = rng.integers(0, TILES)
    for i in range(n):
        for j in range(sides + 1): f = 2 * math.pi * j / sides; nn = A[i] * math.cos(f) + B[i] * math.sin(f); V.append(path[i] + nn * R[i]); u = abs((j * 2 / sides) % 2 - 1); UV.append((((tl + .14 + .72 * u) / TILES), .12 + .60 * abs((s_[i] / 1.6) % 2 - 1))); C.append((dark, .3 + .5 * u, .5, 1)); N.append(nn)
    F = [[i * (sides + 1) + j, i * (sides + 1) + j + 1, (i + 1) * (sides + 1) + j + 1, (i + 1) * (sides + 1) + j] for i in range(n - 1) for j in range(sides)]
    return dict(p=np.array(V), uv=np.array(UV), c=np.array(C, float), n=np.array(N), f=np.array(F))
def plaits(skin, body, scalp, eye, rng):
    """Two thinner plaits, one behind each ear."""
    at = lambda r: np.stack([np.where(r[:, 0] >= 0, .52, -.52), np.full(len(r), eye[1] - .30), np.full(len(r), -.22)], 1)
    return join(drawn(skin, scalp, eye, rng, at, 520), wisps(skin, scalp, eye, rng), *[rope(body, None, rng, 4.0, .72, front(body, np.array([x, eye[1] - .30, -.20]), 4.0, np.array([x * .5, -.8, .35]))) for x in (.52, -.52)])
front = lambda body, knot, L, d: hang(body, knot, L, d, np.array([0, -1., .42]), .20)
def plait(skin, body, scalp, eye, rng):
    """One long plait down the back, as thick as two fingers and thinner to the end."""
    knot = np.array([0, eye[1] - .28, -.40]); return join(drawn(skin, scalp, eye, rng, knot, 500), wisps(skin, scalp, eye, rng), rope(body, knot, rng))
def hang(body, knot, L=5.0, d=np.array([0, -.7, -.7]), down=np.array([0, -1., .10]), gap=.46, n=90):
    """The line a plait falls along: it slides over the neck and shoulders and hangs clear of the body."""
    P = [knot + np.array([0, .18, .06])]
    for i in range(n):
        d = unit(d * .8 + unit(down) * .2); p = P[-1] + d * L / n; g = .13 + (gap - .13) * sm(i / n, 0, .22); q, m, h, _, _ = body.near(p[None])
        if h[0] < g and np.linalg.norm(p - q[0]) < 1.: d = unit(d - m[0] * min(0, d @ m[0]) + m[0] * .05); s_ = P[-1] + d * L / n; q, m, h, _, _ = body.near(s_[None]); p = s_ + m[0] * min(max(g - h[0], 0), .04)
        P.append(p)
    P = np.array(P); K = np.ones(9) / 9; return np.stack([np.convolve(np.pad(P[:, c], 4, 'edge'), K, 'valid') for c in range(3)], 1)
def rope(body, knot, rng, L=5.0, fat=1., path=None):
    G = []; P = hang(body, knot, L) if path is None else path; n = len(P) - 1; t = np.linspace(0, 1, n + 1); R = fat * (.155 - .085 * t) * (.75 + .25 * sm(t, 0, .06)); ph = np.cumsum(np.concatenate([[0], np.full(n, L / n)]) / (R * 5.2)) * 2 * math.pi * .5
    end = t < .93
    for k in range(3): a = ph + k * 2 * math.pi / 3; G.append(tube((P + np.stack([np.sin(a) * R * .95, 0 * a, np.sin(2 * a) * R * .50], 1))[end], (R * .80)[end], rng, dark=.95))
    m = 26; r = P[int(n * .92)] + rng.normal(size=(m, 3)) * .02; seg = 3; w = .10; V, UV, C, N, F = [], [], [], [], []      # the loose tuft at the end
    dirs = unit(np.stack([rng.normal(size=m) * .16, -np.ones(m), rng.normal(size=m) * .12], 1)); side = unit(np.cross(dirs, rng.normal(size=(m, 3)))); tl = rng.integers(0, TILES, m)
    for i in range(seg + 1):
        for sd in (0, 1): V.append(r + dirs * (.55 * i / seg) + side * w * (sd - .5)); UV.append(np.stack([(tl + .02 + .96 * sd) / TILES, np.full(m, .75 - .75 * i / seg + .005)], 1)); C.append(np.tile([.9, .5, .6, 1], (m, 1))); N.append(np.tile([0, 0, -1.], (m, 1)))
    for i in range(seg): q = np.arange(m); F.append(np.stack([q + 2 * i * m, q + (2 * i + 1) * m, q + (2 * i + 3) * m, q + (2 * i + 2) * m], 1))
    G.append(dict(p=np.concatenate(V), uv=np.concatenate(UV), c=np.concatenate(C), n=np.concatenate(N), f=np.concatenate(F))); return join(*G)

def short(skin, scalp, eye, rng, n=760):
    """Cut close: it lies forward and down from the crown."""
    r = skin.scatter(scalp, n, rng); top = sm(r[:, 1], eye[1] + .5, eye[1] + 1.); crown = np.array([0, eye[1] + 1.1, -.25])
    def way(p, t): a = p - crown; a[:, 1] -= .45 * (1 - sm(p[:, 1], eye[1] + .6, eye[1] + 1.)); return unit(a) + np.array([.25, 0, .10])
    return grow(skin, r, way, (.17 + .13 * top) * (.7 + .5 * rng.random(n)), .15, 3, rng, lift=.42, out=.02 + .03 * rng.random(n), wave=.2, taper=.6, root=.35, flat=.75)

def curls(skin, scalp, eye, rng, n=820):
    """A thick head of curls."""
    r = skin.scatter(scalp, n, rng); top = sm(r[:, 1], eye[1] + .4, eye[1] + .95); crown = np.array([0, eye[1] + .9, -.1]); spin = rng.choice([-1., 1.], n) * rng.uniform(4, 9, n); ph = rng.random(n) * 6.3
    def way(p, t): a = unit(p - crown); u = unit(np.cross(a, np.array([.3, 1., .2]))); v = np.cross(a, u); w = (ph + spin * t)[:, None]; return a * (.55 - .8 * t) + (u * np.cos(w) + v * np.sin(w)) * 1.1 + np.array([0, -.35, -.05])
    return grow(skin, r, way, (.38 + .22 * top) * (.7 + .5 * rng.random(n)), .13, 6, rng, lift=.7, out=.05 + .13 * rng.random(n), taper=.7, flat=.45, root=.5)

def loose(skin, body, scalp, eye, rng, L, n=430, seg=12, gap=.10, wave=.16, flat=.85):
    """Parted, over the ears and down behind the shoulders."""
    r = skin.scatter(lambda p: scalp(p) * (.35 + .65 * np.exp(-(p[:, 0] / .18) ** 2) * (p[:, 1] > eye[1] + .5)), n, rng); r[:, 0] += np.where(r[:, 0] >= 0, .012, -.012); top = sm(r[:, 1], eye[1] + .2, eye[1] + .95)
    def way(p, t):
        s_ = np.where(p[:, 0] >= 0, 1., -1.); up = sm(p[:, 1], eye[1] + .45, eye[1] + .95); fr = sm(p[:, 2], .15, .9); face = sm(p[:, 2], .05, .35) * (1 - sm(np.abs(p[:, 0]), .60, .80)) * sm(p[:, 1], eye[1] - 1.2, eye[1] - .9); low = 1 - sm(p[:, 1], eye[1] - 1.1, eye[1] - .3)
        way_ = np.stack([s_ * (.95 * up * sm(.75 - np.abs(p[:, 0]), 0, .3) - .10 * low), -.35 - .9 * (1 - up), -.75 * fr - .28 * (1 - fr) - .25 * low], 1)
        return way_ * (1 - face)[:, None] + np.stack([s_ * 1.0, np.full(len(p), -.12), np.full(len(p), -.75)], 1) * face[:, None]
    g = grow(skin, r, way, (L * (.62 + .38 * top)) * (.82 + .22 * rng.random(n)), .25 * (.35 + .65 * sm(soft(scalp, r, .16), .55, 1.)), seg, rng, lift=.12 * (1 - .8 * top), pull=.25, out=(.04 + .09 * rng.random(n)) * (1 - .65 * top), body=(body, gap), wave=wave, taper=.62, flat=flat, root=.03 + .65 * sm(r[:, 1], eye[1] + .70, eye[1] + .92) * (1 - sm(r[:, 2], .60, .90)))
    # what still crosses the face is cut out, whole locks at a time
    k = len(g['p']) // ((seg + 1) * 2); P = g['p'].reshape((seg + 1) * 2, k, 3); bad = ((np.abs(P[..., 0]) < .60) & (P[..., 2] > .30) & (P[..., 1] < eye[1] + .62)).any(0)
    g['f'] = g['f'][~bad[g['f'][:, 0] % k]]; return join(clean(g), wisps(skin, scalp, eye, rng))
def clean(g):
    used = np.unique(g['f']); new = np.full(len(g['p']), -1); new[used] = np.arange(len(used))
    return {**{q: g[q][used] for q in ('p', 'uv', 'c', 'n')}, 'f': new[g['f']]}

def under(skin, body, scalp, eye, rng, n=250):
    """Long hair that shows below a turban or a helmet."""
    f = lambda p: scalp(p) * (p[:, 1] < eye[1] + .42) * (p[:, 1] > eye[1] - .75) * (p[:, 2] < .45); r = skin.scatter(f, n, rng)
    way = lambda p, t: np.stack([np.sign(p[:, 0]) * .10, np.full(len(p), -1.), np.full(len(p), -.18)], 1)
    return grow(skin, r, way, 1.55 * (.75 + .3 * rng.random(n)), .20, 8, rng, lift=.25, pull=.2, out=.03 + .06 * rng.random(n), body=(body, .10), wave=.18, taper=.5)

def lock(skin, scalp, eye, rng, n=46):
    """A shaved head with one lock left at the crown."""
    q, nn, *_ = skin.near(np.array([[0, eye[1] + 1.05, -.75]])); r, *_ = skin.near(q + rng.normal(size=(n, 3)) * .055)
    way = lambda p, t: np.stack([-p[:, 0] * 1.5, np.full(len(p), -1.), np.full(len(p), -.35 + .2 * t)], 1)
    return grow(skin, r, way, .95 * (.8 + .3 * rng.random(n)), .09, 8, rng, lift=.9, pull=.3, out=.05 + .05 * rng.random(n), wave=.15, taper=.3, flat=.5)

def tail(skin, body, scalp, eye, rng, n=130):
    """Drawn back and tied at the neck, the rest hanging loose."""
    knot = np.array([0, eye[1] - .30, -.40]); q, nn, *_ = skin.near(knot[None]); r, *_ = skin.near(q + rng.normal(size=(n, 3)) * .06)
    way = lambda p, t: np.stack([-p[:, 0] * (1.2 - 1.4 * t), np.full(len(p), -1.), np.full(len(p), -.30 + .2 * t)], 1)
    hang = grow(skin, r, way, 1.9 * (.75 + .3 * rng.random(n)), .13, 9, rng, lift=1.1, pull=.25, out=.05 + .10 * rng.random(n), body=(body, .09), wave=.14, taper=.4, flat=.5)
    band = tube(np.array([[.115 * math.cos(a), knot[1] + .02 + .03 * math.sin(a), q[0, 2] - .07 + .115 * math.sin(a)] for a in np.linspace(0, 6.3, 14)]), np.full(14, .028), rng, 5, dark=.35)
    return join(drawn(skin, scalp, eye, rng, knot, 480), hang, band)

def middles(g, n, seg):
    P = g['p'].reshape((seg + 1), 2, n, 3); return P.mean(1).transpose(1, 0, 2)
def matted(skin, body, scalp, eye, rng, n=84, seg=11):
    """The ropes of a jogi, down to the shoulder blades."""
    r = skin.scatter(scalp, n, rng); top = sm(r[:, 1], eye[1] + .2, eye[1] + .95)
    def way(p, t):
        s_ = np.where(p[:, 0] >= 0, 1., -1.); up = sm(p[:, 1], eye[1] + .45, eye[1] + .95); fr = sm(p[:, 2], .1, .8); return np.stack([s_ * (.55 * up + .75 * fr * (1 - up)), -.35 - .75 * (1 - up), -.85 * fr - .25 * (1 - fr)], 1)
    g = grow(skin, r, way, (1.3 + 1.3 * top) * (.75 + .4 * rng.random(n)), .1, seg, rng, lift=.25, pull=.3, out=.07 + .10 * rng.random(n), body=(body, .14), wave=.30, flat=1.)
    out = [grow(skin, *(lambda q: (q, lambda p, t: way(p, t)))(skin.scatter(scalp, 420, rng)), .34, .19, 3, rng, lift=.1, out=.02, wave=.2)]
    for path in middles(g, n, seg):
        if ((np.abs(path[:, 0]) < .60) & (path[:, 2] > .30) & (path[:, 1] < eye[1] + .55)).any(): continue
        k = len(path); out.append(tube(path, .068 * (.8 + .4 * rng.random()) * (1 - .35 * np.linspace(0, 1, k)) * (1 + .18 * rng.normal(size=k)), rng, 5, dark=.8))
    return join(*out)

def zulf(skin, eye, rng):
    """A long lock before each ear, its end turned up. It shows below a turban."""
    G = []
    for s_ in (1, -1):
        for k in range(5):
            y = np.linspace(eye[1] + .10, eye[1] - .78, 12); P = np.stack([np.full(12, s_ * .74), y, .34 + .035 * k + .03 * np.sin(np.arange(12) * .6 + k)], 1); q, n, h, *_ = skin.near(P); P = q + n * (.045 + .012 * k)
            c = P[-1] + [0, .02, .13]; a = np.linspace(-2.9, .6, 9); P = np.concatenate([P[:-1], np.stack([np.full(9, P[-1, 0]) + s_ * .01 * np.arange(9), c[1] + (.13 - .012 * k) * np.sin(a) * .9, c[2] + (.13 - .012 * k) * np.cos(a)], 1)])
            K = np.ones(3) / 3; P = np.stack([np.convolve(np.pad(P[:, i], 1, 'edge'), K, 'valid') for i in range(3)], 1); m = len(P); G.append(tube(P, .034 * (1 - .75 * np.linspace(0, 1, m) ** 2), rng, 5, dark=.85))
    return join(*G)

def crown(skin, scalp, eye, rng):
    """A plait laid round the head like a wreath."""
    n = 96; a = np.linspace(0, 2 * math.pi, n + 1); P = np.stack([np.sin(a) * .9, eye[1] + .80 + .16 * np.cos(a), .22 + np.cos(a) * .95], 1); q, m, *_ = skin.near(P); P = q + m * .12; K = np.ones(7) / 7
    P = np.stack([np.convolve(np.concatenate([P[-4:-1, i], P[:, i], P[1:4, i]]), K, 'valid') for i in range(3)], 1); T = unit(np.gradient(P, axis=0)); m = unit(m - T * (m * T).sum(1, keepdims=True)); S = np.cross(T, m); ph = np.linspace(0, 2 * math.pi * 9, n + 1); R = .115
    G = [tube(P + S * (np.sin(ph + k * 2.0944) * R * .95)[:, None] + m * (np.sin(2 * (ph + k * 2.0944)) * R * .5)[:, None], np.full(n + 1, R * .78), rng, dark=.95) for k in range(3)]
    return join(drawn(skin, scalp, eye, rng, np.array([0, eye[1] + .20, -.42]), 480), wisps(skin, scalp, eye, rng), ball(np.array([0, eye[1] + .22, -.42]), (.24, .22, .12), (0, 0, -.02), rng, 60), *G)

def side(skin, body, scalp, eye, rng):
    """One plait brought forward over the shoulder."""
    knot = np.array([.20, eye[1] - .34, -.40]); return join(drawn(skin, scalp, eye, rng, knot, 520), wisps(skin, scalp, eye, rng), rope(body, None, rng, 4.6, .92, front(body, knot, 4.6, np.array([.95, -.25, .10]))))
def top(skin, eye, z=-.62):
    """Where a high knot sits: on the back of the crown, close to the skull."""
    q, n, *_ = skin.near(np.array([[0, eye[1] + 1.15, z]])); return q[0] + n[0] * .06

def pictures(out):
    """Eight locks side by side, roots at the top: short wiry ones for beards, long ones for hair."""
    rng = np.random.default_rng(11)
    for name, W, H, hairs, wave, thick in (('strand_short', 128, 256, (34, 46), 1.3, (.9, 1.6)), ('strand_long', 128, 512, (40, 56), .7, (1.0, 2.0))):
        k = 4; im = Image.new('LA', (W * k * TILES, H * k)); a_ = np.zeros((H * k, W * k * TILES), np.float32); l_ = a_.copy()
        for t in range(TILES):
            n = rng.integers(*hairs); x0 = np.linspace(.10, .90, n) + rng.normal(size=n) * .02; order = rng.permutation(n); clump = rng.uniform(.25, .75, 3); lay = Image.new('L', (W * k, H * k), 0); al = Image.new('L', (W * k, H * k), 0); dl, da = ImageDraw.Draw(lay), ImageDraw.Draw(al)
            for i in order:
                end = rng.uniform(.62, 1.0) * (1 - .22 * abs(x0[i] * 2 - 1)); c = clump[np.argmin(np.abs(clump - x0[i]))]; ph = rng.random() * 6.3; am = rng.uniform(.004, .016) * wave; fr = rng.uniform(5, 10); g = int(rng.uniform(70, 255)); th = rng.uniform(*thick) * k; ts = np.linspace(rng.uniform(.0, .10), end, 40); xs = x0[i] + (c - x0[i]) * .45 * sm(ts, .2, 1.) + am * np.sin(ph + ts * fr) * ts * 4; xs = np.clip(xs, .03, .97)
                for j in range(39):
                    w = max(1, th * (1 - .72 * sm(ts[j] / end, .35, 1.)) * (.45 + .55 * min(1, j / 6))); q = [(xs[j] * W * k, ts[j] * H * k), (xs[j + 1] * W * k, ts[j + 1] * H * k + 1)]; dl.line(q, fill=g, width=int(round(w))); da.line(q, fill=255, width=int(round(w)))
            A = np.asarray(al, np.float32) / 255; l_[:, t * W * k:(t + 1) * W * k] = np.asarray(lay, np.float32) / 255; a_[:, t * W * k:(t + 1) * W * k] = A
        red = lambda a: a.reshape(H, k, W * TILES, k).mean((1, 3)); A = red(a_); L = red(l_ * a_) / np.maximum(A, 1e-3); L = np.where(A > .02, L, .5); Image.fromarray((np.stack([L, L, L, A], -1).clip(0, 1) * 255).astype('uint8')).save(f'{out}/{name}.png', optimize=True)

def smooth_path(C, n):
    """A curve through a few points, evenly spaced."""
    C = np.array(C, float); m = len(C); P = np.concatenate([[2 * C[0] - C[1]], C, [2 * C[-1] - C[-2]]]); out = []
    for i in range(m - 1):
        a, b, c, d = P[i:i + 4]
        for t in np.linspace(0, 1, 14, endpoint=i == m - 2): out.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    out = np.array(out); s_ = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(out, axis=0), axis=1))]); return np.stack([np.interp(np.linspace(0, s_[-1], n), s_, out[:, i]) for i in range(3)], 1)
def ribbon(P, N, wide, rng, shade, dark=None):
    """One flat lock along a path, facing along N."""
    n = len(P); T = unit(np.gradient(P, axis=0)); S = unit(np.cross(T, N)); M = unit(np.cross(S, T)); M *= np.sign((M * N).sum(1, keepdims=True)); t = np.linspace(0, 1, n); tl = rng.integers(0, TILES); V, UV, C, NN = [], [], [], []; dark = np.ones(n) if dark is None else dark
    for j in range(3): k = j - 1.; V.append(P + S * (wide * k / 2)[:, None] - M * (abs(k) * wide * .16)[:, None]); UV.append(np.stack([np.full(n, (tl + .03 + .47 * j) / TILES), .80 - .58 * t], 1)); C.append(np.stack([dark, np.full(n, shade), t, np.ones(n)], 1)); NN.append(unit(M + S * k * .55))
    F = [[i + j * n, i + 1 + j * n, i + 1 + (j + 1) * n, i + (j + 1) * n] for i in range(n - 1) for j in range(2)]
    return dict(p=np.concatenate(V), uv=np.concatenate(UV), c=np.concatenate(C), n=np.concatenate(NN), f=np.array(F))
def hairline(skin, scalp, eye):
    """Where the hair begins in the middle of the brow."""
    y = np.linspace(eye[1] + .35, eye[1] + 1.1, 40); q, *_ = skin.near(np.stack([np.zeros(40), y, 1.25 - .7 * sm(y, eye[1] + .6, eye[1] + 1.2)], 1)); return q[np.argmax(soft(scalp, q, .05) > .5)]
def parted(skin, scalp, eye, rng, rows=12):
    """Waves from a parting in the middle, over the temples and the tops of the ears, to the back of the head."""
    h = hairline(skin, scalp, eye); G = []; e = eye[1]; print('hairline', h.round(2), 'eye', eye.round(2))
    for s_ in (1, -1):
        for layer in (0, 1):
            for k in range(rows):
                u = (k + .5 * layer + .22 * rng.random()) / rows; a = u * 2.35; u = min(1, a / 1.75); z = h[2] * math.cos(a) - .55 * (1 - math.cos(a)); y = h[1] + (e + 1.02 - h[1]) * math.sin(min(a, 1.57)) - .45 * max(0, a - 1.57); j = lambda m: rng.normal() * m
                C = [[s_ * .012, y, z], [s_ * .40, y - .10 * (1 - u) - .02, z - .06 - .10 * (1 - u)], [s_ * .74, e + .42 + .40 * u + j(.02), .44 - .85 * u], [s_ * .90, e + .06 + .46 * u + j(.03), .02 - .75 * u], [s_ * .55, e - .06 + .25 * u + .2 * max(0, a - 1.75), -.72 - .1 * u], [s_ * .12, e + .08, -.98]]
                P = smooth_path(C, 26); q, m, *_ = skin.near(P); t = np.linspace(0, 1, 26); ph = rng.random() * .9 + k * .35
                up = .065 * float(sm(u, .04, .30)); rise = (.030 + up + max(0, .050 - up * .6) * sm(t, 0, .22) + .03 * layer) * (1 - 1.15 * sm(t, .66, .92)); w = np.sin(t * 17 + ph); P = q + m * (rise + .026 * w * sm(t, .10, .30) * (1 - sm(t, .6, .85)) + .012 * rng.random())[:, None]; P[:, 1] += .030 * np.cos(t * 17 + ph) * sm(t, .10, .3); P[0, 0] = s_ * .010
                G.append(ribbon(P, m, .25 * (.55 + .45 * sm(t, 0, .2)), rng, rng.random(), .50 + .50 * sm(t, 0, .16) * (.75 + .25 * w)))
    return join(*G)
def tendrils(skin, scalp, eye, rng):
    """Loose curls before the ears."""
    G = []; e = eye[1]
    for s_ in (1, -1):
        for z, y, L, r, R in ((.56, .47, 1.30, .050, .026), (.44, .36, 1.62, .062, .032), (.33, .26, 1.35, .055, .030), (.50, .50, .80, .034, .016), (.24, .16, 1.75, .060, .028), (.50, .40, 1.45, .058, .016), (.38, .30, 1.15, .045, .014)):
            n = 34; t = np.linspace(0, 1, n); L *= rng.uniform(.9, 1.1); q, m, *_ = skin.near(np.array([[s_ * .80, e + y, z]])); a = s_ * (t * L * 8.5 + rng.random() * 6); rr = r * sm(t, .04, .35) * (1 - .25 * t)
            mid = np.stack([np.full(n, q[0, 0]) + s_ * (.05 + .05 * np.sin(t * 2.6)), q[0, 1] - .01 - L * t, np.full(n, q[0, 2]) - .05 * t], 1); b, mm, out, *_ = skin.near(mid); mid = mid + mm * np.maximum(.055 + rr - out, 0)[:, None] * (np.linalg.norm(mid - b, axis=1) < .4)[:, None]; mid[0] = q[0]
            G.append(tube(mid + np.stack([np.cos(a), 0 * a, np.sin(a)], 1) * rr[:, None], R * .80 * (.5 + .5 * sm(t, 0, .2)) * (1 - .85 * t ** 2.2), rng, 5, dark=.95))
    g = join(*G); g['c'][:, 3] = 0; return g      # solid: too thin to have gaps
