"""Draws the leaf, bark and ground pictures. Run: python make_field_art.py <output folder>. Needs numpy and Pillow."""
import sys, math, random, numpy as np
from PIL import Image, ImageDraw, ImageFilter
OUT = sys.argv[1]; random.seed(1526); np.random.seed(1526)

def bleed(im, cut=8):
    """Spread the leaf colour under the clear parts, so edges have no dark fringe."""
    a = np.array(im).astype(np.float32); rgb, al = a[..., :3], a[..., 3:] / 255
    base = Image.fromarray((rgb * (al > .1)).astype(np.uint8)); w = Image.fromarray(((al[..., 0] > .1) * 255).astype(np.uint8))
    b = np.array(base.filter(ImageFilter.GaussianBlur(cut))).astype(np.float32); k = np.array(w.filter(ImageFilter.GaussianBlur(cut))).astype(np.float32)[..., None] / 255
    f = np.where(k > .004, b / np.maximum(k, .004), rgb[al[..., 0] > .5].mean(0)); o = np.where(al > .1, rgb, np.clip(f, 0, 255))
    return Image.fromarray(np.concatenate([o, al * 255], 2).astype(np.uint8), 'RGBA')

def leaf(d, x, y, ang, L, W, col):
    c, s = math.cos(ang), math.sin(ang); pts = []
    for i in range(9):
        t = i / 8; w = W * math.sin(math.pi * t ** .8); pts.append((t * L, w))
    pts += [(p[0], -p[1]) for p in reversed(pts)]
    pts = [(x + c * a - s * b, y + s * a + c * b) for a, b in pts]
    d.polygon(pts, fill=col); d.line([(x, y), (x + c * L * .9, y + s * L * .9)], fill=tuple(int(v * 1.25) if v * 1.25 < 255 else 255 for v in col[:3]) + (255,), width=2)

def spray(name, n, L, W, hue, S=1024, pinnate=False):
    im = Image.new('RGBA', (S, S)); d = ImageDraw.Draw(im); twigs = []
    for i in range(16):
        a = i * 2.399; r = S * .40 * math.sqrt(random.uniform(.1, 1)); x, y = S / 2 + math.cos(a) * r, S / 2 + math.sin(a) * r
        d.line([(S / 2, S / 2), (x, y)], fill=(70, 52, 34, 255), width=6); twigs.append((x, y, a))
    for k in range(n):
        lit = k / n; x, y, a = random.choice(twigs); t = random.uniform(.25, 1); px, py = S / 2 + (x - S / 2) * t, S / 2 + (y - S / 2) * t
        v = .45 + .62 * lit + random.uniform(-.1, .1); col = tuple(int(max(0, min(255, c * v + random.uniform(-9, 9)))) for c in hue) + (255,)
        if pinnate:
            a2 = a + random.uniform(-1.1, 1.1); ln = S * .17
            for j in range(9):
                u = j / 9 * ln
                for s in (-1, 1): leaf(d, px + math.cos(a2) * u, py + math.sin(a2) * u, a2 + s * 1.0, L * (1 - j * .06), W, col)
        else: leaf(d, px, py, a + random.uniform(-1.3, 1.3), L * random.uniform(.75, 1.2), W, col)
    bleed(im.resize((S // 2, S // 2), Image.LANCZOS)).save(f'{OUT}/{name}.png')

spray('leaf_broad', 520, 118, 25, (104, 138, 52))
spray('leaf_fine', 210, 46, 9, (124, 150, 62), pinnate=True)

def frond():
    S = 1024; im = Image.new('RGBA', (S, S // 2)); d = ImageDraw.Draw(im); m = S // 4
    for i in range(64):
        t = i / 63; x = 30 + t * (S - 90)
        for s in (-1, 1):
            L = (m - 14) * math.sin(math.pi * (.14 + .80 * t)) ** .7; a = s * (1.05 - .55 * t) + random.uniform(-.06, .06); v = random.uniform(.7, 1.12)
            leaf(d, x, m, a, L * 1.05, 9, (int(112 * v), int(138 * v), int(56 * v), 255))
    d.line([(0, m), (S - 40, m)], fill=(150, 140, 80, 255), width=9)
    bleed(im.resize((S // 2, S // 4), Image.LANCZOS)).save(f'{OUT}/frond.png')
frond()

def needles():
    S = 1024; im = Image.new('RGBA', (S, S // 2)); d = ImageDraw.Draw(im); m = S // 4
    d.line([(0, m), (S - 30, m)], fill=(66, 48, 34, 255), width=9)
    for i in range(13):
        t = i / 12.5
        for s in (-1, 1):
            x0, L = t * S * .9, (m - 20) * (1.02 - t * .75); a = s * .85; x1, y1 = x0 + math.cos(a) * L, m + math.sin(a) * L
            d.line([(x0, m), (x1, y1)], fill=(66, 48, 34, 255), width=5)
            for j in range(34):
                u = j / 34; v = random.uniform(.6, 1.15)
                for q in (-1, 1):
                    b = a + q * random.uniform(.4, .8); px, py = x0 + (x1 - x0) * u, m + (y1 - m) * u; ln = random.uniform(24, 40)
                    d.line([(px, py), (px + math.cos(b) * ln, py + math.sin(b) * ln)], fill=(int(62 * v), int(92 * v), int(62 * v), 255), width=4)
    bleed(im.resize((S // 2, S // 4), Image.LANCZOS)).save(f'{OUT}/needles.png')
needles()

def noise(S, f, seed):
    """Tiling smooth noise made of random waves with whole-number frequencies."""
    r = np.random.RandomState(seed); x = np.linspace(0, 2 * np.pi, S, endpoint=False); X, Y = np.meshgrid(x, x); o = np.zeros((S, S))
    for i in range(46):
        a, b = r.randint(-f, f + 1, 2); o += np.cos(a * X + b * Y + r.uniform(0, 7)) / (1 + math.hypot(a, b)) ** .55
    return (o - o.min()) / (o.max() - o.min())

def wrapdraw(S, n, fn, base):
    im = Image.fromarray(base.astype(np.uint8)); d = ImageDraw.Draw(im)
    for i in range(n):
        x, y = random.uniform(0, S), random.uniform(0, S); st = random.getstate()
        for ox in (-S, 0, S):
            for oy in (-S, 0, S):
                if -60 < x + ox < S + 60 and -60 < y + oy < S + 60: random.setstate(st); fn(d, x + ox, y + oy, i / n)
    return im

S = 1024
n1, n2, n3 = noise(S, 6, 1), noise(S, 30, 2), noise(S, 90, 3); k = (n1 * .45 + n2 * .35 + n3 * .2)[..., None]
# Everything is near mid grey-brown, because the shader dyes it for each kind of land.
def straw(d, x, y, t):
    a = random.uniform(0, 6.3); L = random.uniform(9, 26); v = .55 + .75 * t + random.uniform(-.15, .15); c = tuple(int(min(255, q * v)) for q in random.choice([(132, 136, 100), (150, 146, 104), (116, 126, 88)]))
    d.line([(x, y), (x + math.cos(a) * L, y + math.sin(a) * L)], fill=c, width=random.choice([2, 2, 3]))
wrapdraw(S, 15000, straw, 60 + k * np.array([50, 54, 34])).filter(ImageFilter.GaussianBlur(.7)).resize((512, 512), Image.LANCZOS).save(f'{OUT}/ground_grass.jpg', quality=88)
def pebble(d, x, y, t):
    r = random.uniform(1.5, 7) ** 1.0; v = random.uniform(.75, 1.2); c = [int(q * v) for q in (140, 128, 112)]
    d.ellipse([x - r + 1.5, y - r * .8 + 2, x + r + 1.5, y + r * .8 + 2], fill=(78, 68, 58)); d.ellipse([x - r, y - r * .8, x + r, y + r * .8], fill=tuple(c))
wrapdraw(S, 900, pebble, 82 + k * np.array([88, 80, 70])).filter(ImageFilter.GaussianBlur(.9)).resize((512, 512), Image.LANCZOS).save(f'{OUT}/ground_dirt.jpg', quality=88)
# Bark: stretched noise with dark cracks.
b = noise(512, 40, 7) * .5 + np.repeat(noise(512, 60, 8)[:64], 8, 0) * .5; b = np.clip((b - .28) * 1.8, 0, 1)[..., None]
Image.fromarray((38 + b * np.array([112, 94, 74])).astype(np.uint8)).resize((256, 256), Image.LANCZOS).save(f'{OUT}/bark.jpg', quality=88)
