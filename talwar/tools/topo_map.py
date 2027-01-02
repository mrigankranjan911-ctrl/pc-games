"""The campaign map, from real heights and real rivers. Writes assets/map/relief.jpg (4800 wide), assets/map/terrain.png (what it's like to travel there) and data/roads.txt.
python tools/topo_map.py <folder with M.npy, fit.json, rivers.geojson, lakes.geojson, land.geojson>
M.npy is AWS Terrain Tiles, zoom 7, from x 83 to 99 and y 47 to 62, as metres. The rest is Natural Earth, 1:10m. fit.json places longitude and latitude on the map.
terrain.png, one dot for 8 map pixels: red = the kind of land, green = speed in hundredths (0: no way through), blue = 1 road, 2 river, 4 pass, 8 ford or ferry, 16 the sea."""
import sys, json, math, heapq, random, re
import numpy as np, scipy.ndimage as nd
from PIL import Image, ImageDraw, ImageFilter
SRC = sys.argv[1]; HERE = __file__.rsplit('/', 2)[0]
M = np.load(SRC + '/M.npy'); P = json.load(open(SRC + '/fit.json')); W, H = 2400, 2305; K = 2
SEA, PLAINS, DESERT, HILLS, FOREST, DELTA, COAST, MOUNT = range(8)
SPEED = {SEA: 0, PLAINS: 108, DESERT: 72, HILLS: 72, FOREST: 52, DELTA: 80, COAST: 100, MOUNT: 42}
mer = lambda la: math.degrees(math.log(math.tan(math.pi / 4 + math.radians(la) / 2)))
xy = lambda lon, la: (P[0] * lon + P[1], P[2] * mer(la) + P[3])

def sample(px, py):
    lon = (px - P[1]) / P[0]; m = (py - P[3]) / P[2]
    a = ((lon + 180) / 360 * 128 - 83) * 256; b = ((1 - m / 180) / 2 * 128 - 47) * 256
    return nd.map_coordinates(M, [b - .5, a - .5], order=1, mode='nearest')

def rings(name):
    for f in json.load(open(f'{SRC}/{name}.geojson'))['features']:
        g = f['geometry']
        if g is None: continue
        c = g['coordinates']; t = g['type']
        for part in ([c] if t in ('LineString', 'Polygon') else c): yield f['properties'], part

def inside(pts): return any(54 < a < 102 and 3 < b < 43 for a, b in pts[::4] or pts)

# --- Land and water -----------------------------------------------------------
def poly_mask(k):
    im = Image.new('L', (W * k, H * k), 0); d = ImageDraw.Draw(im)
    for _, p in rings('land'):
        if inside(p[0]):
            d.polygon([tuple(v * k for v in xy(max(40, min(120, a)), max(-20, min(60, b)))) for a, b in p[0]], fill=255)
            for hole in p[1:]: d.polygon([tuple(v * k for v in xy(a, b)) for a, b in hole], fill=0)
    return im
big = poly_mask(K); dry = np.asarray(big) > 127
old = np.array(Image.open(HERE + '/tools/land_kinds.png'))      # the kinds of land as they were painted by hand
GW, GH = 300, 289
old = np.vstack([old, old[-1:]])[:GH]
frac = np.asarray(big.resize((GW, GH), Image.BOX), float) / 255
known = nd.binary_closing(old > 0, iterations=1) | nd.binary_dilation(old > 0, iterations=2)
yy, xx = np.mgrid[0:GH, 0:GW] * 8.0 + 4
for lon0, lon1, la0, la1 in [(0, 71.6, 35.15, 99), (0, 60.9, 0, 99), (94.75, 199, 0, 25.0), (96.6, 199, 0, 99)]:      # Turan, Persia and Ava: on the picture, not in the game
    (x0, y1), (x1, y0) = xy(lon0, la0), xy(lon1, min(la1, 60)); known &= ~((xx > x0) & (xx < x1) & (yy > y0) & (yy < y1))
fine = np.stack([sample(xx + dx, yy + dy) for dx in (-3, -1, 1, 3) for dy in (-3, -1, 1, 3)])
mid = np.median(fine, 0); low = np.percentile(fine, 12, 0); rough = fine.max(0) - fine.min(0)
near = nd.distance_transform_edt(old == 0, return_distances=False, return_indices=True)
kind = np.where(old > 0, old, old[near[0], near[1]])
kind = np.where((kind == PLAINS) & (rough > 260), HILLS, kind)
kind = np.where((kind == HILLS) & (rough < 70) & (mid < 700), PLAINS, kind)
kind = np.where((mid > 2300) | (rough > 1500), MOUNT, kind)
kind = np.where((kind == MOUNT) & (mid < 1500) & (rough < 900), HILLS, kind)
kind = np.where((kind == MOUNT) & (mid < 700) & (rough < 260), PLAINS, kind)
# The Western Ghats, the Terai and the Chittagong hills are jungle
for lon, la, rx, ry in [(73.75, 17.5, .32, 2.6), (74.9, 14.1, .36, 1.9), (76.1, 11.6, .5, .6), (77.1, 9.9, .32, .9), (81.8, 19.4, 1.5, 1.2), (84.6, 27.35, 2.2, .22), (80.9, 28.55, 1.3, .22), (92.7, 22.2, .5, 1.6), (94.2, 20.2, .35, 1.7), (80.75, 7.1, .5, .7), (88.6, 26.75, 1.2, .2), (93.2, 26.2, 1.0, .35)]:
    x, y = xy(lon, la); x2, y2 = xy(lon + rx, la + ry)
    r = np.random.default_rng(int(lon * 100)).random(kind.shape) * .3
    kind[(((xx - x) / (x2 - x)) ** 2 + ((yy - y) / (y - y2)) ** 2 < 1.1 - r) & (kind != MOUNT) | (((xx - x) / (x2 - x)) ** 2 + ((yy - y) / (y - y2)) ** 2 < .8) & (mid < 2300) & (kind == MOUNT)] = FOREST
# no forest has an edge like a plate
wob = nd.gaussian_filter(np.random.default_rng(11).normal(size=kind.shape), 3.2); wob /= wob.std()
wood = kind == FOREST; edge = nd.distance_transform_edt(wood) - nd.distance_transform_edt(~wood) + wob * 4.2
kind = np.where(wood & (edge < 0), np.where(rough > 260, HILLS, PLAINS), np.where(~wood & (edge > 0) & np.isin(kind, [PLAINS, HILLS, DELTA]) & (mid < 2000), FOREST, kind))
kind[(frac < .5) | ~known] = SEA
speed = np.vectorize(SPEED.get)(kind).astype(int)
wall = (kind == MOUNT) & ((low > 3150) | (mid > 3900) | ((rough > 2300) & (mid > 2700)))
wall = nd.binary_opening(wall, iterations=1) | (wall & (mid > 4100))
speed[wall] = 0
# --- Rivers ---------------------------------------------------------------------
GREAT = 'Indus Ganges Ganga Brahmaputra Yamuna Jamuna Narmada Godavari Krishna Cauvery Kaveri Mahanadi Chenab Jhelum Ravi Sutlej Beas Tapti Tapi Son Gandak Ghaghara Ghaghra Padma Meghna Chambal Hugli Hooghly Helmand Kabul Irrawaddy Chindwin Kosi Tungabhadra Bhima Yarlung Dihang'.split()
rivers = []
for p, c in rings('rivers'):
    if not inside(c): continue
    n = str(p.get('name') or '') + ' ' + str(p.get('name_en') or ''); rank = p.get('scalerank') or 9
    great = any(g in n for g in GREAT)
    if great or rank <= 7: rivers.append(([xy(a, b) for a, b in c], rank, great))
print(len(rivers), 'rivers')
ri = Image.new('L', (GW, GH), 0); d = ImageDraw.Draw(ri)
for pts, rank, great in rivers:
    if great and rank <= 7: d.line([(x / 8, y / 8) for x, y in pts], fill=255)
river = (np.asarray(ri) > 0) & (kind != SEA) & (speed > 0)
# diagonal leaks: a river must be a real line for somebody walking in four directions
g = river.copy()
for y in range(GH - 1):
    for x in range(GW - 1):
        if g[y, x] and g[y + 1, x + 1] and not g[y, x + 1] and not g[y + 1, x]: river[y, x + 1] = kind[y, x + 1] != SEA
        if g[y, x + 1] and g[y + 1, x] and not g[y, x] and not g[y + 1, x + 1]: river[y, x] = kind[y, x] != SEA
flags = np.zeros_like(kind); flags[river] |= 2
wet, _ = nd.label(frac < .5); flags[wet == np.bincount(wet[wet > 0]).argmax()] |= 16      # salt water, and not a lake
# --- Passes: where the mountains let you through -------------------------------------
PASSES = {'Khyber': [(69.17, 34.53), (70.45, 34.42), (71.1, 34.1), (71.58, 34.0), (72.25, 33.9)], 'Bolan': [(68.1, 28.6), (67.75, 29.35), (67.3, 29.85), (67.0, 30.2), (66.4, 30.95), (65.7, 31.6)],
    'Ghazni road': [(65.7, 31.6), (66.9, 32.1), (68.4, 33.55), (69.0, 34.2), (69.17, 34.53)], 'Pir Panjal': [(74.1, 32.9), (74.35, 33.35), (74.6, 33.65), (74.8, 34.08)], 'Baramula': [(74.8, 34.08), (74.3, 34.2), (73.5, 34.3), (73.1, 33.8), (72.9, 33.6)],
    'Zoji La': [(74.8, 34.08), (75.47, 34.28), (75.75, 34.43), (76.12, 34.55), (76.9, 34.35), (77.58, 34.16)], 'Hetauda': [(85.0, 27.2), (85.05, 27.45), (85.31, 27.71)], 'Kuti': [(85.31, 27.71), (85.95, 27.95), (85.98, 28.16), (86.1, 28.45)],
    'Bhor Ghat': [(73.2, 18.85), (73.4, 18.76), (73.7, 18.6)], 'Palghat': [(75.9, 10.8), (76.65, 10.78), (77.1, 10.85)], 'Thal Ghat': [(73.3, 19.5), (73.55, 19.72), (73.85, 19.95)], 'Changla': [(77.58, 34.16), (78.2, 33.95), (78.9, 33.8)],
    'Karakoram': [(77.58, 34.16), (77.75, 34.75), (77.85, 35.52), (77.6, 36.1), (77.45, 36.9), (77.25, 37.6)], 'Herat road': [(65.7, 31.6), (64.3, 31.75), (62.2, 32.4), (61.0, 32.9)], 'An': [(93.2, 20.6), (94.0, 19.95), (94.6, 20.1)]}
def solid(g):      # no corners to cut: a real line for somebody walking in four directions
    g = g.copy()
    for y in range(GH - 1):
        for x in range(GW - 1):
            if g[y, x] and g[y + 1, x + 1] and not g[y, x + 1] and not g[y + 1, x]: g[y, x + 1] = True
            if g[y, x + 1] and g[y + 1, x] and not g[y, x] and not g[y + 1, x + 1]: g[y, x] = True
    return g
def cells(pts):
    im = Image.new('L', (GW, GH), 0); ImageDraw.Draw(im).line([tuple(v / 8 for v in xy(*p)) for p in pts], fill=255); return solid(np.asarray(im) > 0)
for n, pts in PASSES.items():
    c = cells(pts); c &= frac > .3; kind[c & (kind == SEA)] = HILLS
    rock = nd.binary_dilation(c) & (kind == MOUNT) if n in ('Khyber', 'Bolan', 'Ghazni road') else c
    hard = c & ((speed < 58) | (kind == MOUNT)); speed[rock & (speed < 40) & (frac > .5)] = 40; speed[hard] = 58; flags[hard] |= 4
# --- Cities and roads ------------------------------------------------------------------
city = {}
for f in ('data/cities.txt', 'tools/new_cities.txt'):
    for l in open(f'{HERE}/{f}'):
        if l[0] != '#' and '|' in l: q = l.split('|'); city[q[0]] = (float(q[2]), float(q[3]))
for n, (x, y) in city.items():
    i, j = int(y / 8), int(x / 8)
    for a in range(i - 1, i + 2):
        for b in range(j - 1, j + 2):
            if kind[a, b] == SEA and (a, b) == (i, j): kind[a, b] = COAST
            if kind[a, b] != SEA: speed[a, b] = max(speed[a, b], 72)
# Where the roads go off the edge of the game: Isfahan, Yarkand and Lhasa are that way
for n, p in {'isfahan': (61.0, 32.9), 'yarkand': (77.25, 37.6), 'lhasa': (86.1, 28.45)}.items(): city[n] = xy(*p); print(n, city[n])
def way(a, b):      # the cheapest line for a road: flat, dry, and glad of a road that's there
    s = (int(a[1] / 8), int(a[0] / 8)); e = (int(b[1] / 8), int(b[0] / 8)); best = {s: 0}; come = {}; q = [(0, s)]
    while q:
        c, u = heapq.heappop(q)
        if u == e: break
        if c > best[u]: continue
        for dy in (-1, 0, 1):
            for dx in (-1, 0, 1):
                v = (u[0] + dy, u[1] + dx)
                if (dy or dx) and 0 <= v[0] < GH and 0 <= v[1] < GW and speed[v] > 0:
                    if dx and dy and (speed[u[0], v[1]] == 0 or speed[v[0], u[1]] == 0): continue
                    k = math.hypot(dx, dy) * (.7 if flags[v] & 1 else 100 / speed[v] + (2.2 if river[v] else 0) + min(rough[v] / 500, 2))
                    if c + k < best.get(v, 1e9): best[v] = c + k; come[v] = u; heapq.heappush(q, (c + k, v))
    out = [e]
    while out[-1] != s:
        if out[-1] not in come: print('no road', a, b); return []
        out.append(come[out[-1]])
    return out[::-1]
ROADS = {'The Grand Trunk Road': 'kabul lahore delhi agra benares patna rajmahal dhaka', 'The Deccan road': 'agra ujjain burhanpur aurangabad bijapur goa', 'The pilgrim road': 'delhi amber ahmedabad surat', 'The salt road': 'amber jodhpur multan kandahar',
    'The Shah\'s road': 'lahore multan thatta', 'The coast road': 'surat rajgad goa calicut madurai', 'The diamond road': 'bijapur golconda masulipatnam madras', 'The southern road': 'bijapur srirangapatna madurai', 'The Orissa road': 'rajmahal cuttack masulipatnam',
    'The Kashmir road': 'lahore srinagar leh', 'The Nepal road': 'patna kathmandu', 'The Mewar road': 'ahmedabad udaipur ujjain', 'The Golconda road': 'aurangabad golconda', 'The Burhanpur road': 'surat burhanpur', 'The forest track': 'deogarh bastar cuttack', 'The Gond road': 'burhanpur deogarh benares', 'The river road': 'dhaka garhgaon',
    'The Arakan shore': 'dhaka mrauku', 'The Bengalis\' ferry': 'srirangapatna madras', 'The Kandyan path': 'colombo kandy', 'The Calicut pass': 'calicut srirangapatna'}
ROADS['The Carnatic road'] = ROADS.pop("The Bengalis' ferry")
ROADS['The Ghazni road'] = 'kabul kandahar'; ROADS['The Isfahan road'] = 'kandahar isfahan'; ROADS['The Yarkand road'] = 'leh yarkand'; ROADS['The Lhasa road'] = 'kathmandu lhasa'
roads = []
for n, t in ROADS.items():
    t = t.split(); full = []
    for a, b in zip(t, t[1:]):
        c = way(city[a], city[b])
        if not c: continue
        for v in c: flags[v] |= 1
        full += c if not full else c[1:]
    roads.append((n, full))
on = (flags & 1) > 0
flags[on & river] |= 8
speed[on] = np.maximum(speed[on] * 1.25, 62).astype(int)
# Off the road a great river takes half a day to cross, except at a ferry every so often
r = np.random.default_rng(4)
free = river & ~on; flags[free & (r.random(free.shape) < .07)] |= 8
slow = river & ((flags & 8) == 0); speed[slow] = np.maximum(18, speed[slow] * .28).astype(int)
ferry = free & ((flags & 8) > 0); speed[ferry] = np.minimum(speed[ferry], 60)
out = np.stack([kind, np.clip(speed, 0, 255), flags], -1).astype(np.uint8)
Image.fromarray(out).save(HERE + '/assets/map/terrain.png')
with open(HERE + '/data/roads.txt', 'w') as f:
    f.write('# Made by tools/topo_map.py. name|map x,y ...\n')
    for n, c in roads: f.write(n + '|' + ' '.join(f'{x * 8 + 4},{y * 8 + 4}' for y, x in c[::4] + c[-1:]) + '\n')
print('no way through: %.1f%% of the land' % (100 * (speed[kind > 0] == 0).mean()), {k: int((kind == k).sum()) for k in range(8)})
if '--quick' in sys.argv:
    v = np.zeros((GH, GW, 3), np.uint8); v[...] = np.array([(20, 50, 80), (150, 190, 110), (220, 200, 140), (180, 160, 110), (60, 120, 60), (130, 200, 140), (170, 200, 150), (190, 180, 170)])[kind]
    v[(speed == 0) & (kind > 0)] = (250, 250, 255); v[river] = (40, 90, 220); v[(flags & 8) > 0] = (0, 255, 255); v[on] = (200, 60, 30); v[((flags & 4) > 0)] = (255, 0, 255)
    im = Image.fromarray(v).resize((GW * 5, GH * 5), 0); d = ImageDraw.Draw(im)
    for n, (x, y) in city.items(): d.ellipse([x * 5 / 8 - 5, y * 5 / 8 - 5, x * 5 / 8 + 5, y * 5 / 8 + 5], fill=(0, 0, 0)); d.text((x * 5 / 8 + 7, y * 5 / 8 - 5), n, fill=(0, 0, 0))
    im.save(SRC + '/quick.png'); sys.exit()
# --- The picture -------------------------------------------------------------------------
random.seed(5); rng = np.random.default_rng(3); w, h = W * K, H * K
Y, X = np.mgrid[0:h, 0:w].astype(np.float32); E = np.zeros((h, w), np.float32)
for i in range(0, h, 512): E[i:i + 512] = sample((X[i:i + 512] + .5) / K, (Y[i:i + 512] + .5) / K)
E = np.where(dry, np.maximum(E, 1), 0)
def shade(e, amount, az, alt=42):
    gy, gx = np.gradient(e); s = np.arctan(np.hypot(gx, gy) * amount); a = np.arctan2(-gx, gy)
    z = math.radians(alt); return np.clip(math.sin(z) * np.cos(s) + math.cos(z) * np.sin(s) * np.cos(math.radians(az) - math.pi / 2 - a), 0, 1)
soft = nd.gaussian_filter(E, 1.6); wide = nd.gaussian_filter(E, 7)
# flat country gets more height than it has, and the Himalaya less, or one's blank and the other's noise
lift = .020 * 1.0 / (1 + nd.gaussian_filter(np.abs(soft - wide), 14) / 55.0)
def hill(az): 
    gy, gx = np.gradient(soft); s = np.arctan(np.hypot(gx, gy) * lift * 2.1); a = np.arctan2(-gx, gy); z = math.radians(44)
    return np.clip(math.sin(z) * np.cos(s) + math.cos(z) * np.sin(s) * np.cos(math.radians(az) - a), 0, 1)
S_ = hill(-45) * .72 + hill(-100) * .28; S_ = S_ / math.sin(math.radians(44)); del wide
COL = {SEA: (196, 186, 160), PLAINS: (188, 197, 128), DESERT: (228, 200, 142), HILLS: (196, 178, 126), FOREST: (116, 148, 88), DELTA: (152, 188, 116), COAST: (184, 198, 134), MOUNT: (184, 164, 136)}
flat = np.zeros((GH, GW, 3)); fk = np.where(kind == 0, old[near[0], near[1]] * 0, kind)
for c, col in COL.items(): flat[fk == c] = col
idx = nd.distance_transform_edt(kind == 0, return_distances=False, return_indices=True); d0 = nd.distance_transform_edt(kind == 0)
flat = np.where(((kind == 0) & (d0 < 4))[..., None], flat[idx[0], idx[1]], flat)
def up(a, blur): return nd.gaussian_filter(nd.zoom(a, (h / a.shape[0], w / a.shape[1]), order=1), blur)[:h, :w]
A = np.stack([up(flat[..., i], 11) for i in range(3)], -1).astype(np.float32)
t = np.clip((soft - 900) / 2300, 0, 1)[..., None]; A = A * (1 - t * .75) + np.array([178, 150, 118], np.float32) * t * .75
sn = np.clip((soft + rng.normal(0, 1, 1) * 0 + nd.gaussian_filter(rng.random((h, w)).astype(np.float32), 5) * 2600 - 1300 - 4250) / 650, 0, 1)[..., None]; A = A * (1 - sn) + np.array([246, 247, 250], np.float32) * sn
A *= (0.36 + 0.66 * S_)[..., None] + sn * .10
g = nd.gaussian_filter(rng.random((h, w)).astype(np.float32), 1.4); A += ((g - .5) * 46)[..., None]
g = nd.gaussian_filter(rng.random((h // 8 + 1, w // 8 + 1)).astype(np.float32), 5); A += (up((g - .5) * 260, 3))[..., None]
# lands nobody here rules fade like an old drawing
far = up(((kind == 0) & (frac > .5)).astype(float), 26)[..., None]; A = A * (1 - .42 * far) + (A.mean(-1, keepdims=True) * np.array([1.02, .93, .78]) + 6) * .42 * far
# the sea, with rings along the shore
ds = nd.distance_transform_edt(~dry).astype(np.float32); deep = np.clip(ds / 300, 0, 1)[..., None]
sea = np.array([66, 128, 148], np.float32) * (1 - deep) ** 1.5 + np.array([20, 56, 84], np.float32) * (1 - (1 - deep) ** 1.5)
ring = np.exp(-((ds % 17) - 8.5) ** 2 / 3.5) * np.clip(1 - ds / 85, 0, 1); sea += (ring * 26)[..., None]; sea += ((nd.gaussian_filter(rng.random((h, w)).astype(np.float32), 2.2) - .5) * 30)[..., None]
A = np.where(dry[..., None], A, sea)
e = np.exp(-nd.distance_transform_edt(dry) / 2.2) * dry; A *= 1 - .55 * e[..., None]
im = Image.fromarray(np.clip(A, 0, 255).astype(np.uint8)); del A, sea, X, Y, S_, sn
# rivers: dark bank, blue water, growing towards the mouth
ly = Image.new('RGBA', (w, h), (0, 0, 0, 0)); d = ImageDraw.Draw(ly)
for dark in (True, False):
    for pts, rank, great in rivers:
        big_ = great and rank <= 7; wd = (7.5 - min(rank, 7)) * .62 + (2.6 if big_ else .4); q = [(x * K, y * K) for x, y in pts]
        d.line(q, fill=(44, 70, 78, 190) if dark else (74, 138, 168, 255), width=max(1, round(wd + (2.4 if dark else 0))), joint='curve')
for _, p in rings('lakes'):
    if inside(p[0]): q = [tuple(v * K for v in xy(a, b)) for a, b in p[0]]; d.polygon(q, fill=(70, 132, 160, 255), outline=(44, 70, 78, 220))
ly.putalpha(Image.fromarray((np.asarray(ly.getchannel('A')) * dry).astype(np.uint8)))
im.paste(ly, (0, 0), ly)
# roads: two dotted ruts
ly = Image.new('RGBA', (w, h), (0, 0, 0, 0)); d = ImageDraw.Draw(ly); done = set()
for n, c in roads:
    p = np.array([(x * 8 + 4, y * 8 + 4) for y, x in c], float) * K
    for it in range(5): p[1:-1] = p[:-2] * .25 + p[1:-1] * .5 + p[2:] * .25
    gt = n == 'The Grand Trunk Road'
    for i in range(len(p) - 1):
        k2 = tuple(sorted((c[i], c[i + 1])))
        if k2 in done: continue
        done.add(k2); d.line([tuple(p[i]), tuple(p[i + 1])], fill=(92, 58, 34, 150), width=9 if gt else 7); d.line([tuple(p[i]), tuple(p[i + 1])], fill=(222, 190, 134, 235), width=5 if gt else 3)
im.paste(ly, (0, 0), ly)
# trees, dunes, paddies and peaks
ly = Image.new('RGBA', (w, h), (0, 0, 0, 0)); d = ImageDraw.Draw(ly); road2 = nd.binary_dilation(on); spots = []
for y in range(GH):
    for x in range(GW):
        c = int(kind[y, x])
        if c == 0 or speed[y, x] == 0 or sample(np.array([x * 8. + 4]), np.array([y * 8. + 4]))[0] > 3000: continue
        n = {FOREST: 5, DELTA: .8, COAST: .5, HILLS: .35, PLAINS: .28, DESERT: .22, MOUNT: .25}[c] * (.35 if road2[y, x] else 1) * (.3 if x < 118 and c in (HILLS, MOUNT, PLAINS) else 1)
        for _ in range(int(n) + (random.random() < n % 1)): spots.append(((y + random.random()) * 8 * K, (x + random.random()) * 8 * K, c))
for y, x, c in sorted(spots):
    if not dry[max(0, int(y) - 5):int(y) + 6, max(0, int(x) - 6):int(x) + 7].all(): continue
    r_ = random.uniform(4.2, 7.0)
    if c == DESERT: d.arc([x - 15, y - 4, x + 15, y + 12], 200, 340, fill=(150, 108, 56, 170), width=2); continue
    d.ellipse([x - r_, y - 1.5, x + r_ * 1.7, y + 3.4], fill=(34, 40, 20, 90))
    if c in (DELTA, COAST) and random.random() < .6:
        d.line([x, y, x + 2, y - 15], fill=(86, 62, 38, 255), width=2)
        for q in (-8, -5, -2, 2, 5, 8): d.line([x + 2, y - 15, x + 2 + q, y - 13 + abs(q) * .8], fill=(54, 104, 48, 255), width=2)
    else:
        s = random.randint(-12, 14); b = (58 + s, 94 + s, 44)
        d.line([x, y, x, y - 6], fill=(80, 58, 38, 255), width=2); d.ellipse([x - r_, y - 4 - r_ * 1.8, x + r_, y - 2], fill=tuple(max(0, v - 24) for v in b) + (255,)); d.ellipse([x - r_ * .9, y - 4 - r_ * 1.75, x + r_ * .45, y - 5], fill=tuple(v + 18 for v in b) + (255,))
im.paste(ly, (0, 0), ly); im.save(HERE + '/assets/map/relief.jpg', quality=88); im.resize((1600, 1537), Image.LANCZOS).save(SRC + '/small.jpg')
