"""Small map of land kinds from the province map of Takht ya Tabut. Run: python make_land_map.py <ids.png> <provinces.txt> <out.png>"""
import sys, numpy as np
from PIL import Image
KINDS = ['sea', 'plains', 'desert', 'hills', 'forest', 'delta', 'coast', 'mountain']
a = np.array(Image.open(sys.argv[1])); a = a if a.ndim == 2 else a[..., 0]
rows = [l.split('|') for l in open(sys.argv[2]) if l.strip() and l[0] != '#']
print({r[5] for r in rows}); lut = np.zeros(256, np.uint8)
for i, r in enumerate(rows): lut[i + 1] = KINDS.index({'jungle': 'forest', 'marsh': 'delta', 'river': 'plains', 'steppe': 'desert'}.get(r[5], r[5]))
b = lut[a][4::8, 4::8]; near = np.zeros_like(b, bool)          # flat land by the sea counts as coast
s = b == 0
for d in range(1, 3):
    for ax in (0, 1):
        for q in (-d, d): near |= np.roll(s, q, ax)
b = np.where(near & np.isin(b, [1, 3, 4]), 6, b); print(b.shape, np.bincount(b.ravel()))
Image.fromarray(b.astype(np.uint8)).save(sys.argv[3])
# (old maps call central India hills; Gondwana, Orissa, the ghats and Assam were forest)
E = [(1290, 1290, 150, 85), (1480, 1370, 110, 90), (1420, 1180, 120, 45), (950, 1640, 26, 190), (1040, 1890, 40, 70), (2010, 1010, 170, 60), (1500, 980, 200, 26), (1000, 1290, 60, 34)]
yy, xx = np.mgrid[0:b.shape[0], 0:b.shape[1]] * 8 + 4; r = np.random.default_rng(2).random(b.shape) * .35
for x, y, w, h in E: b[(((xx - x) / w) ** 2 + ((yy - y) / h) ** 2 < 1 - r) & np.isin(b, [1, 3, 5, 6, 7])] = 4
Image.fromarray(b.astype(np.uint8)).save(sys.argv[3])
