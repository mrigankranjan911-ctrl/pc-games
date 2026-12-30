"""Turns the relief into a painted campaign map: softer mountains, land colours, small trees and dunes.
python tools/paint_map.py relief_source.jpg assets/map/land.png assets/map/relief.jpg"""
import sys, random
import numpy as np
from PIL import Image, ImageFilter, ImageDraw
src, land, out = sys.argv[1:4]
im = Image.open(src).convert('RGB'); W, H = im.size
code = np.array(Image.open(land).convert('L'))
n = code.max(); k = code if n < 9 else (code / 30).round().astype(int)
a = np.asarray(im, float); soft = np.asarray(im.filter(ImageFilter.GaussianBlur(3.2)), float)
hi = (Image.fromarray((k == 7).astype('uint8') * 255).resize((W, H), Image.BICUBIC).filter(ImageFilter.GaussianBlur(14)))
m = np.asarray(hi, float)[..., None] / 255
a = a * (1 - .5 * m) + soft * .5 * m
tint = {1: (184, 198, 118), 2: (226, 194, 130), 3: (190, 176, 122), 4: (128, 160, 96), 5: (148, 186, 112), 6: (176, 194, 124), 7: (196, 190, 176)}
t = np.zeros((*k.shape, 3)); amt = np.zeros(k.shape)
for c, col in tint.items(): t[k == c] = col; amt[k == c] = {1: .52, 2: .34, 4: .56, 5: .58, 7: .22}.get(c, .32)
def up(x): return np.asarray(Image.fromarray(x.astype('uint8')).resize((W, H), Image.BICUBIC).filter(ImageFilter.GaussianBlur(12)), float)
T = up(t); A = (up(amt * 255) / 255)[..., None]; land_m = up((k > 0) * 255.)[..., None] / 255
L = a.mean(2, keepdims=True) / 200
sea = (a[..., 2] > a[..., 0] + 12)[..., None]
a = np.where(sea, a, a * (1 - A) + np.clip(T * L, 0, 255) * A)
rng = np.random.default_rng(3); g = np.asarray(Image.fromarray((rng.random((H, W)) * 255).astype('uint8')).filter(ImageFilter.GaussianBlur(1.2)), float)[..., None]
a += (g - 127) * .16
im = Image.fromarray(np.clip(a, 0, 255).astype('uint8')); S = 3
big = Image.new('RGBA', (W, H), (0, 0, 0, 0)); d = ImageDraw.Draw(big); random.seed(5)
cw, ch = W / k.shape[1], H / k.shape[0]; seab = sea[..., 0]
spots = []
for y in range(k.shape[0]):
    for x in range(k.shape[1]):
        c = k[y, x]; p = {4: .6, 5: .24, 3: .08, 1: .06, 6: .14, 2: .05}.get(int(c), 0)
        if random.random() < p: spots.append(((y + random.random()) * ch, (x + random.random()) * cw, c))
for y, x, c in sorted(spots):
    if seab[max(0, int(y) - 3):int(y) + 4, max(0, int(x) - 3):int(x) + 4].any(): continue
    r = random.uniform(2.6, 3.9)
    if c == 2: d.arc([x - 7, y - 2, x + 7, y + 6], 200, 340, fill=(150, 112, 60, 150), width=1); continue
    d.ellipse([x - r, y - .8, x + r * 1.5, y + 1.8], fill=(40, 44, 24, 80))
    if c in (5, 6) and random.random() < .5:
        d.line([x, y, x + 1, y - 7], fill=(86, 62, 38, 255), width=1)
        for q in (-4, -2, 2, 4): d.line([x + 1, y - 7, x + 1 + q, y - 6 + abs(q) * .35], fill=(58, 104, 48, 255), width=1)
    else:
        s = random.randint(-10, 12); base = (62 + s, 96 + s, 46)
        d.line([x, y, x, y - 3], fill=(80, 58, 38, 255), width=1)
        d.ellipse([x - r, y - 2 - r * 1.7, x + r, y - 1], fill=tuple(v - 22 for v in base) + (255,))
        d.ellipse([x - r * .9, y - 2.4 - r * 1.6, x + r * .4, y - 2.8], fill=tuple(v + 16 for v in base) + (255,))
im.paste(big, (0, 0), big); im.save(out, quality=90)
