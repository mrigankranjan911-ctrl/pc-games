"""Builds the game map from public-domain data (Natural Earth; AWS terrain tiles, GMTED/ETOPO1/SRTM).
Usage: python3 tools/make_map.py <folder with ne_50m_*.json and tiles/x-y.png>"""
import sys, json, math, os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage as nd
src = sys.argv[1]; here = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
L0, L1, B0, B1, W = 57.0, 99.5, 5.0, 41.6, 2400
my = lambda la: math.degrees(math.log(math.tan(math.pi/4 + math.radians(la)/2)))
SC = W/(L1-L0); H = int((my(B1)-my(B0))*SC)
px = lambda lo, la: ((lo-L0)*SC, (my(B1)-my(la))*SC)
rng = np.random.default_rng(1526)
# relief
Z = 6; TX, TY = range(41, 53), range(22, 33)
big = np.zeros((256*len(TY), 256*len(TX)), np.float32)
for i, x in enumerate(TX):
    for j, y in enumerate(TY):
        a = np.asarray(Image.open(f"{src}/tiles/{x}-{y}.png").convert("RGB"), np.float32)
        big[j*256:j*256+256, i*256:i*256+256] = a[..., 0]*256 + a[..., 1] + a[..., 2]/256 - 32768
n = 256*2**Z
gx = (np.arange(W)/SC + L0 + 180)/360*n - TX[0]*256
gy = (180 - (my(B1) - np.arange(H)/SC))/360*n - TY[0]*256
YY, XX = np.meshgrid(gy, gx, indexing="ij")
elev = nd.map_coordinates(big, [YY, XX], order=1, mode="nearest")
# land mask
def polys(f):
    for ft in json.load(open(f"{src}/{f}.json"))["features"]:
        g = ft["geometry"]; c = g["coordinates"]
        for p in ([c] if g["type"] in ("Polygon", "LineString") else c): yield ft["properties"], p
clampla = lambda la: max(-80, min(84, la))
m = Image.new("L", (W, H)); d = ImageDraw.Draw(m)
for _, p in polys("ne_50m_land"):
    for k, ring in enumerate(p): d.polygon([px(a[0], clampla(a[1])) for a in ring], fill=0 if k else 255)
land = np.asarray(m) > 127
# provinces: warped nearest seed
P = [l.strip().split("|") for l in open(f"{here}/data/provinces.txt") if l[0] != "#" and l.strip()]
def noise(s, amp):
    o = np.zeros((H, W), np.float32)
    for k in range(4):
        g = rng.normal(size=(int(H/(s/2**k))+3, int(W/(s/2**k))+3)).astype(np.float32)
        o += nd.zoom(g, (H/(g.shape[0]-2), W/(g.shape[1]-2)), order=1)[:H, :W]*amp/2**k
    return o
wx, wy = noise(90, 17), noise(90, 17)
yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
best = np.full((H, W), 1e9, np.float32); ids = np.zeros((H, W), np.uint8)
seeds = [px(float(p[2]), float(p[3])) for p in P]
for i, (sx, sy) in enumerate(seeds):
    r = np.hypot(xx+wx-sx, yy+wy-sy); r = np.minimum(r, np.hypot(xx-sx, yy-sy)*3)
    k = r < best; best[k] = r[k]; ids[k] = i+1
ids[~land] = 0; ids[(best > 200)] = 0
# drop stray islands of a province cut off from its seat, unless they are real islands
for i, (sx, sy) in enumerate(seeds):
    lab, c = nd.label(ids == i+1); 
    if c < 2: continue
    sizes = nd.sum(ids == i+1, lab, range(1, c+1)); keep = lab[int(sy), int(sx)] or int(np.argmax(sizes))+1
    for q in range(1, c+1):
        if q == keep: continue
        reg = lab == q; ring = nd.binary_dilation(reg, iterations=2) & ~reg
        nb = ids[ring]; nb = nb[(nb > 0) & (nb != i+1)]
        if len(nb): ids[reg] = np.bincount(nb).argmax()
# neighbours and centres
adj = {i+1: set() for i in range(len(P))}
for s in ((0, 3), (3, 0)):
    a = ids[:H-s[0], :W-s[1]]; b = ids[s[0]:, s[1]:]; k = (a != b) & (a > 0) & (b > 0)
    pr, ct = np.unique(np.stack([a[k], b[k]]), axis=1, return_counts=True)
    for (u, v), c in zip(pr.T, ct):
        if c > 12: adj[int(u)].add(int(v)); adj[int(v)].add(int(u))
name = [p[0] for p in P]; ix = {n_: i+1 for i, n_ in enumerate(name)}
for a, b in (("madurai", "jaffna"), ("jaffna", "kotte"), ("jaffna", "kandy"), ("ahmedabad", "junagadh"), ("chittagong", "mrauk"), ("mrauk", "ava"), ("mrauk", "pegu"), ("manipur", "ava"), ("ava", "pegu")):
    adj[ix[a]].add(ix[b]); adj[ix[b]].add(ix[a])
geo = {name[i]: {"x": round(seeds[i][0]), "y": round(seeds[i][1]), "adj": sorted(name[j-1] for j in adj[i+1])} for i in range(len(P))}
json.dump({"w": W, "h": H, "order": name, "geo": geo}, open(f"{here}/data/map.json", "w"), indent=0)
Image.fromarray(ids).save(f"{here}/assets/map/ids.png")
# painted relief: parchment land by height, hillshade, ink rivers, deep sea
e = nd.gaussian_filter(elev, 1.0); dy, dx = np.gradient(e)
k = 0.0011*W/40; shade = np.clip(1 - k*(dx+dy)*0.22, .45, 1.4)
stops = [(0, (206, 190, 138)), (120, (216, 200, 148)), (400, (214, 188, 132)), (1000, (190, 156, 106)), (2500, (164, 134, 100)), (4500, (206, 194, 174)), (6000, (240, 236, 228))]
col = np.stack([np.interp(e, [s[0] for s in stops], [s[1][c] for s in stops]) for c in range(3)], -1)
rainy = np.clip(1-np.abs(yy/H-.55)*1.2, 0, 1)*np.clip((xx/W-.45)*2.2, 0, 1)*np.clip(1-e/900, 0, 1)
col = col*(1-.28*rainy[..., None]) + np.array([128, 158, 96])*(.28*rainy[..., None])
col *= shade[..., None]
dist = nd.distance_transform_edt(~land)
sea = np.array([22, 58, 78])*(.75+.6*np.exp(-dist/38))[..., None] + np.array([70, 92, 84])*np.exp(-dist/9)[..., None]*.6
rings = (np.abs((dist % 11)-5.5) < .7) & (dist < 45); sea[rings] *= 1.16
img = np.where(land[..., None], col, sea)
img *= (1 + noise(6, .012) + noise(160, .02))[..., None]
out = ids == 0; out &= land; img[out] = img[out]*.62 + np.array([86, 72, 54])*.2
img = Image.fromarray(np.clip(img, 0, 255).astype(np.uint8))
ov = Image.new("RGBA", (W*2, H*2)); d = ImageDraw.Draw(ov)
for pr, line in polys("ne_50m_rivers_lake_centerlines"):
    if len(line) > 1: d.line([tuple(2*v for v in px(a[0], a[1])) for a in line], fill=(38, 84, 104, 215), width=max(2, 9-int(pr.get("scalerank") or 6)), joint="curve")
for _, p in polys("ne_50m_lakes"): d.polygon([tuple(2*v for v in px(a[0], clampla(a[1]))) for a in p[0]], fill=(34, 76, 96, 255))
img.paste(ov.resize((W, H), Image.LANCZOS), (0, 0), ov.resize((W, H), Image.LANCZOS))
edge = land ^ nd.binary_erosion(land, iterations=2); a = np.asarray(img).copy(); a[edge] = (a[edge]*.4).astype(np.uint8)
Image.fromarray(a).save(f"{here}/assets/map/relief.jpg", quality=88)
print(W, H, [n_ for n_ in name if len(geo[n_]["adj"]) < 2], [name[i] for i in range(len(P)) if (ids == i+1).sum() < 1500])
