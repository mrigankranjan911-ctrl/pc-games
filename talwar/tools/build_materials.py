"""Packs photographed materials (CC0, Poly Haven and ambientCG, by way of github.com/zuujis-cc0) into two texture sheets for walls, floors and roofs.
usage: python build_materials.py <folder with the zuujis-cc0 clones> <out folder>
sheet a: colour as a multiple of its own average (128 = average), roughness in alpha.  sheet n: normal y in the greys, normal x in alpha"""
import sys, glob, os
import numpy as np
from PIL import Image
SRC, OUT = sys.argv[1:3]
N = 1024
P, A = 'polyhaven-textures-', 'ambientcg-materials-'
LAYERS = [  # in the order of Masonry's enum
 (P+'concrete-3', 'plastered_wall_03'), (P+'brick-and-block-4', 'sandstone_blocks_05'), (P+'wood', 'brown_planks_03'), (P+'textiles-and-leather-2', 'rough_linen'),
 (P+'concrete-3', 'white_plaster_02'), (P+'stone-2', 'monastery_stone_floor'), (P+'concrete', 'clay_plaster'), (A+'more-8', 'ThatchedRoof001A'),
 (P+'ceramic', 'clay_roof_tiles_02'), (P+'brick-and-block-2', 'large_red_bricks'), ('own', 'carved'), (P+'brick-and-block-4', 'sandstone_blocks_08'),
 (P+'stone-2', 'marble_01'), ('own', 'figures'), (P+'brick-and-block-4', 'short_bricks_floor'), (P+'textiles-and-leather', 'floral_jacquard'),
 (P+'stone-2', 'medieval_blocks_05'), (P+'ground-and-terrain', 'dirt_floor'), ('own', 'jali'), (P+'wood-2', 'medieval_wood')]

def load(repo, name):
    if repo.startswith('own'):
        return own(name)
    d = f'{SRC}/{repo}/{name}/'
    f = lambda pat: (glob.glob(d + '**/' + pat, recursive=True) or [None])[0]
    im = lambda p, m='RGB': np.asarray(Image.open(p).convert(m).resize((N, N), Image.LANCZOS), dtype=np.float32) / 255
    if repo.startswith(P):
        c, n, arm = im(f('*_diff_1k.jpg')), im(f('*_nor_gl_1k.jpg')), im(f('*_arm_1k.jpg'))
        return c, n, arm[..., 1], arm[..., 0]
    c, n, r = im(f('*Color.jpg')), im(f('*NormalGL.jpg')), im(f('*Roughness.jpg'), 'L')
    ao = f('*AmbientOcclusion.jpg')
    return c, n, r, im(ao, 'L') if ao else np.ones((N, N), np.float32)

def relief(h, deep):
    """normals and shade from a height map that repeats"""
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * deep * N / 2; dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * deep * N / 2
    n = np.dstack([-dx, dy, np.ones_like(h)]); n /= np.linalg.norm(n, axis=2, keepdims=True)
    blur = h.copy()
    for s in (1, 2, 4, 8, 16):
        blur = (blur + np.roll(blur, s, 0) + np.roll(blur, -s, 0) + np.roll(blur, s, 1) + np.roll(blur, -s, 1)) / 5
    ao = np.clip(1 - np.maximum(blur - h, 0) * 1.7, 0.25, 1)
    return n * 0.5 + 0.5, ao

def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)

def own(name):
    y, x = np.mgrid[0:N, 0:N].astype(np.float32) / N
    g = np.random.default_rng(3)
    grain = np.asarray(Image.fromarray((g.random((N, N)) * 255).astype('uint8')).resize((N, N)), dtype=np.float32) / 255
    if name == 'jali':      # a pierced screen: eight-pointed stars. Height 0 is a hole
        k = 6
        u, v = (x * k) % 1 - 0.5, (y * k) % 1 - 0.5
        r = np.maximum(np.maximum(abs(u), abs(v)) , 0); d = np.maximum(abs(u + v), abs(u - v)) * 0.7071
        star = np.minimum(r, d)
        u2, v2 = (x * k + .5) % 1 - 0.5, (y * k + .5) % 1 - 0.5
        cross = np.minimum(np.maximum(abs(u2), abs(v2)), np.maximum(abs(u2 + v2), abs(u2 - v2)) * 0.7071)
        hole = np.maximum(smooth(0.285, 0.255, star), smooth(0.135, 0.105, cross))
        h = 1 - hole
        rim = smooth(0.30, 0.34, star) * 0.15
        h = h * (0.85 + rim)
        c = np.repeat((0.52 * (0.16 + 0.84 * smooth(0.2, 0.7, h)) + 0.02 * grain)[..., None], 3, 2)
        n, ao = relief(h, 0.018)
        return c, n, np.full((N, N), 0.8, np.float32), ao
    if name == 'figures':       # four gods and guardians in niches. One tile is 2.6 m wide and 1.3 m high; drawn square
        h = np.zeros((N, N), np.float32); H = 1 - y; X = x * 4
        def blob(cx, cy, rx, ry, tall, tilt=0.0):
            dx = (X - cx + 2) % 4 - 2; dy = (H - cy) * 2.0
            ca, sa = np.cos(tilt), np.sin(tilt); px, py = dx * ca + dy * sa, -dx * sa + dy * ca
            return np.sqrt(np.clip(1 - (px / rx) ** 2 - (py / ry) ** 2, 0, 1)) * tall
        def limb(x0, y0, x1, y1, r, tall):
            dx = (X - x0 + 2) % 4 - 2; dy = (H - y0) * 2.0; vx, vy = x1 - x0, (y1 - y0) * 2.0
            t = np.clip((dx * vx + dy * vy) / (vx * vx + vy * vy), 0, 1); d = np.hypot(dx - t * vx, dy - t * vy)
            return np.sqrt(np.clip(1 - (d / (r * (1.15 - 0.3 * t))) ** 2, 0, 1)) * tall
        for k in range(4):
            c0 = k + 0.5; lean = [0.05, -0.06, 0.03, -0.04][k]
            for q in (-1, 1):                # pillars of the niche, and an arch of flame
                h = np.maximum(h, limb(c0 + q * 0.45, 0.04, c0 + q * 0.45, 0.80, 0.055, 0.75))
            dx = (X - c0 + 2) % 4 - 2; dy = (H - 0.72) * 2.0; rr = np.hypot(dx, dy)
            h = np.maximum(h, np.where(dy > 0, np.sqrt(np.clip(1 - ((rr - 0.46) / (0.075 + 0.02 * np.cos(np.arctan2(dy, dx) * 18))) ** 2, 0, 1)) * 0.8, 0))
            hx = c0 + lean
            h = np.maximum(h, limb(c0 - 0.10, 0.10, hx - 0.07, 0.40, 0.085, 0.7)); h = np.maximum(h, limb(c0 + [0.12, 0.24, 0.10, 0.20][k], [0.10, 0.17, 0.10, 0.14][k], hx + 0.08, 0.40, 0.085, 0.75))
            h = np.maximum(h, blob(hx, 0.42, 0.17, 0.13, 0.8)); h = np.maximum(h, blob(c0, 0.55, 0.14, 0.22, 0.85)); h = np.maximum(h, blob(c0 - lean, 0.62, 0.20, 0.13, 0.85))
            h = np.maximum(h, blob(c0 - lean * 1.5, 0.745, 0.085, 0.115, 1.0)); h = np.maximum(h, limb(c0 - lean * 1.5, 0.79, c0 - lean * 1.5, 0.90, 0.075, 0.9))
            for q, (ex, ey), (wx, wy) in [(-1, (0.27, 0.53), (0.33, 0.68)), (1, (0.29, 0.52), (0.18, 0.42)), (-1, (0.30, 0.60), (0.36, 0.80)), (1, (0.30, 0.60), (0.35, 0.78))][:2 + 2 * (k % 2)]:
                h = np.maximum(h, limb(c0 + q * 0.15, 0.63, c0 + q * ex, ey, 0.052, 0.8)); h = np.maximum(h, limb(c0 + q * ex, ey, c0 + q * wx, wy, 0.045, 0.8))
        for a, b in [(0.0, 0.05), (0.95, 1.0)]:
            h = np.maximum(h, smooth(0, 0.01, H - a) * smooth(0, 0.01, b - H) * 0.8)
        n, ao = relief(h * 0.95 + grain * 0.02, 0.035)
        c = np.repeat((0.18 + 0.55 * smooth(0.0, 0.35, h) + 0.15 * h)[..., None], 3, 2)
        return c, n, np.full((N, N), 0.8, np.float32), ao
    # carved: bands of lotus, scrolling stem, and rosettes in panels. One tile is 1 m by 1 m
    h = np.zeros((N, N), np.float32)
    def band(y0, y1): return (y >= y0) & (y < y1)
    for a, b in [(0.0, 0.02), (0.16, 0.18), (0.40, 0.42), (0.98, 1.0), (0.80, 0.82)]:
        h = np.maximum(h, smooth(0, 0.006, y - a) * smooth(0, 0.006, b - y) * 0.9)
    # lotus petals
    u = (x * 10) % 1 - 0.5; v = np.clip((y - 0.03) / 0.12, 0, 1)
    petal = smooth(0.0, 0.10, 0.46 * np.sqrt(np.clip(1 - (1 - v) ** 2.2, 0, 1)) * (1 - 0.15 * v) - abs(u)) * band(0.025, 0.155)
    h = np.maximum(h, petal * (0.55 + 0.45 * np.cos(u * 3.14)) )
    # scrolling stem with leaves
    t = (y - 0.29) / 0.09; s = np.sin(x * 2 * np.pi * 4)
    stem = smooth(0.16, 0.06, abs(t - s * 0.62)) * band(0.185, 0.395)
    h = np.maximum(h, stem * 0.7)
    for k in range(8):
        cx = (k + 0.5) / 8; cy = 0.29 - 0.035 * (1 if k % 2 == 0 else -1) * -1
        dx = (x - cx + 0.5) % 1 - 0.5; dy = y - cy; r = np.hypot(dx, dy); a = np.arctan2(dy, dx)
        flower = smooth(0.0, 0.010, 0.040 * (0.72 + 0.28 * np.cos(a * 6)) - r)
        h = np.maximum(h, flower * (0.6 + 0.4 * smooth(0.0, 0.03, r)) )
    # panels with rosettes
    for k in range(4):
        cx = (k + 0.5) / 4; dx = (x - cx + 0.5) % 1 - 0.5; dy = y - 0.61; r = np.hypot(dx, dy); a = np.arctan2(dy, dx)
        box = np.maximum(abs(dx) / 0.112, abs(dy) / 0.172)
        frame = smooth(0.0, 0.05, 1.0 - box) * smooth(0.0, 0.05, box - 0.86)
        ros = smooth(0, 0.012, 0.088 * (0.70 + 0.30 * abs(np.cos(a * 4))) - r) * (0.55 + 0.45 * abs(np.cos(a * 4)))
        ros = np.maximum(ros, smooth(0.020, 0.012, r))
        cor = np.hypot(abs(dx) - 0.082, abs(dy) - 0.138); ros = np.maximum(ros, smooth(0.026, 0.016, cor) * 0.8)
        h = np.maximum(h, np.maximum(frame, ros))
    # beads on top
    u = ((x * 32) % 1 - 0.5) / 32; h = np.maximum(h, np.sqrt(np.clip(1 - (u ** 2 + (y - 0.90) ** 2) / 0.011 ** 2, 0, 1)))
    u = ((x * 16) % 1 - 0.5) / 16; h = np.maximum(h, smooth(0.0, 0.01, 0.030 - abs(u) - abs(y - 0.85)) * 0.7)
    h = h * 0.92 + grain * 0.03
    n, ao = relief(h, 0.022)
    c = np.repeat((0.5 * (0.70 + 0.30 * smooth(0, 0.5, h)) * (0.96 + 0.08 * grain))[..., None], 3, 2)
    return c, n, np.full((N, N), 0.85, np.float32), ao

W, H, M = 4, 5, 512
a = np.zeros((H * N, W * N, 4), np.uint8); b = np.zeros((H * M, W * M, 4), np.uint8)
for i, (repo, name) in enumerate(LAYERS):
    c, n, r, ao = load(repo, name)
    mean = c.reshape(-1, 3).mean(0); lum = mean.mean()
    own_hue = 0.0 if name in ('rough_linen', 'large_red_bricks') else 0.2
    rel = c / (mean * (1 - own_hue) + lum * own_hue)          # a little of its own hue stays
    rel = 1 + (rel - 1) * {'white_plaster_02': 0.38, 'plastered_wall_03': 0.9, 'medieval_blocks_05': 0.6, 'large_red_bricks': 0.8, 'short_bricks_floor': 0.85, 'clay_roof_tiles_02': 0.75}.get(name, 1.0)
    grey = {'large_red_bricks': 0.75, 'medieval_blocks_05': 0.3, 'clay_roof_tiles_02': 0.62, 'short_bricks_floor': 0.4}.get(name, 0.0)
    rel = rel * (1 - grey) + rel.mean(2, keepdims=True) * grey
    rel *= (0.35 + 0.65 * ao / max(ao.mean(), 0.3))[..., None]
    y0, x0 = i // W * N, i % W * N
    a[y0:y0+N, x0:x0+N, :3] = np.clip(rel * 127.5, 0, 255); a[y0:y0+N, x0:x0+N, 3] = np.clip(r * 255, 8, 255)
    small = lambda t: np.asarray(Image.fromarray(np.clip(t * 255, 0, 255).astype('uint8')).resize((M, M), Image.BOX))
    y0, x0 = i // W * M, i % W * M
    b[y0:y0+M, x0:x0+M, :3] = small(n[..., 1])[..., None]; b[y0:y0+M, x0:x0+M, 3] = np.maximum(small(n[..., 0]), 4)
    print(i, name, 'average', (mean * 255).astype(int), 'roughness %.2f' % r.mean())
Image.fromarray(a).save(f'{OUT}/walls_a.webp', quality=88, method=4, exact=True); Image.fromarray(b).save(f'{OUT}/walls_n.webp', quality=92, method=4, exact=True)
