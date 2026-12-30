"""Draws the frames and icons in code (ours, CC0). Usage: python3 tools/make_ui.py"""
import math, os
from PIL import Image, ImageDraw, ImageFilter
out = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets/ui"); os.makedirs(out, exist_ok=True)
S = 4
GOLD, GOLD2, INK, LAPIS, RED, LEAF, CREAM = (214, 172, 92), (140, 98, 44), (24, 14, 18), (22, 38, 74), (158, 44, 36), (72, 120, 84), (240, 224, 190)
def flower(d, x, y, r, a=0, petal=RED):
    for k in range(4):
        t = a + math.pi/4 + k*math.pi/2; d.ellipse([x+math.cos(t)*r*1.15-r*.34, y+math.sin(t)*r*1.15-r*.34, x+math.cos(t)*r*1.15+r*.34, y+math.sin(t)*r*1.15+r*.34], fill=LEAF)
    for k in range(6):
        t = a + k*math.pi/3; d.ellipse([x+math.cos(t)*r*.62-r*.42, y+math.sin(t)*r*.62-r*.42, x+math.cos(t)*r*.62+r*.42, y+math.sin(t)*r*.62+r*.42], fill=petal, outline=CREAM, width=S//3)
    d.ellipse([x-r*.32, y-r*.32, x+r*.32, y+r*.32], fill=GOLD)
def frame(name, n, m, band, fill, petal, step):
    im = Image.new("RGBA", (n*S, n*S)); d = ImageDraw.Draw(im); N = n*S; M = m*S
    d.rectangle([0, 0, N-1, N-1], fill=GOLD2); d.rectangle([S, S, N-1-S, N-1-S], fill=GOLD); d.rectangle([2*S, 2*S, N-1-2*S, N-1-2*S], fill=INK); d.rectangle([3*S, 3*S, N-1-3*S, N-1-3*S], fill=band)
    mid = (3*S + M-4*S)/2; r = (M-7*S)*.27
    c = int((n-2*m)/step)
    for k in range(c):
        p = M + (k+.5)*step*S
        for x, y in ((p, mid), (p, N-mid), (mid, p), (N-mid, p)):
            flower(d, x, y, r, 0, petal)
        for q in (M + k*step*S,):
            for x, y in ((q, mid), (q, N-mid), (mid, q), (N-mid, q)): d.ellipse([x-S*1.1, y-S*1.1, x+S*1.1, y+S*1.1], fill=GOLD)
    for x, y in ((mid, mid), (N-mid, mid), (mid, N-mid), (N-mid, N-mid)):
        d.rectangle([x-mid+3*S, y-mid+3*S, x+mid-3*S, y+mid-3*S], fill=band); flower(d, x, y, r*1.25, math.pi/6, CREAM if petal != CREAM else RED)
    d.rectangle([M-4*S, M-4*S, N-M+4*S, N-M+4*S], fill=INK); d.rectangle([M-3*S, M-3*S, N-M+3*S, N-M+3*S], fill=GOLD); d.rectangle([M-2*S, M-2*S, N-M+2*S, N-M+2*S], fill=fill)
    im.resize((n, n), Image.LANCZOS).save(f"{out}/{name}.png")
frame("panel", 144, 24, LAPIS, (30, 20, 26, 246), RED, 24)
frame("card", 168, 36, (92, 24, 28), (243, 228, 194, 255), (232, 170, 96), 24)
# the arch that every portrait sits in: a cusped niche with painted spandrels
def arch(name, w, h, band):
    W, H = w*S, h*S; im = Image.new("RGBA", (W, H), band+(255,)); d = ImageDraw.Draw(im); b = 7*S
    def path(g):
        pts = []; L, R, T, B = b+g, W-b-g, H*.055+b*.4+g*1.2, H-b-g; sp = H*.27; cx = W/2
        pts += [(L, B), (L, sp)]
        n = 4
        for side in (0, 1):
            seg = []
            for k in range(n):
                x0 = L + (cx-L)*(1-math.cos(k/n*math.pi/2)); y0 = sp-(sp-T)*math.sin(k/n*math.pi/2)
                x1 = L + (cx-L)*(1-math.cos((k+1)/n*math.pi/2)); y1 = sp-(sp-T)*math.sin((k+1)/n*math.pi/2)
                for q in range(9):
                    t = q/8; bul = math.sin(t*math.pi)*W*.022; dx, dy = x1-x0, y1-y0; l = math.hypot(dx, dy)
                    seg.append((x0+dx*t + dy/l*bul, y0+dy*t - dx/l*bul))
            pts += seg if side == 0 else [(W-x, y) for x, y in reversed(seg)]
        return pts + [(R, sp), (R, B)]
    d.rectangle([0, 0, W-1, H-1], outline=GOLD2, width=S); d.rectangle([S, S, W-1-S, H-1-S], outline=GOLD, width=S)
    for x in (W*.115, W*.885): flower(d, x, H*.075, W*.05, .2)
    for x in (W*.26, W*.74): d.ellipse([x-W*.014, H*.05-W*.014, x+W*.014, H*.05+W*.014], fill=CREAM)
    d.polygon(path(0), fill=GOLD); d.polygon(path(1.6*S), fill=INK); mask = Image.new("L", (W, H), 255); ImageDraw.Draw(mask).polygon(path(2.6*S), fill=0)
    im.putalpha(mask); im.resize((w, h), Image.LANCZOS).save(f"{out}/{name}.png")
arch("arch", 240, 288, (26, 44, 84)); arch("arch_f", 240, 288, (110, 28, 44))
def plate(name, fill, edge, w=48, h=40):
    im = Image.new("RGBA", (w*S, h*S)); d = ImageDraw.Draw(im); c = 7*S; W, H = w*S-1, h*S-1
    def oct(g): return [(c, g), (W-c, g), (W-g, c), (W-g, H-c), (W-c, H-g), (c, H-g), (g, H-c), (g, c)]
    d.polygon(oct(0), fill=edge); d.polygon(oct(int(1.6*S)), fill=fill); im.resize((w, h), Image.LANCZOS).save(f"{out}/{name}.png")
plate("btn", (74, 26, 34, 255), GOLD2+(255,)); plate("btn_h", (118, 36, 40, 255), GOLD+(255,)); plate("btn_p", (48, 18, 26, 255), GOLD+(255,)); plate("btn_d", (46, 38, 42, 255), (84, 72, 66, 255))
plate("opt", (250, 240, 214, 255), (170, 122, 62, 255)); plate("opt_h", (255, 250, 232, 255), (158, 44, 36, 255)); plate("opt_d", (222, 208, 178, 255), (178, 158, 122, 255))
plate("chip", (44, 32, 40, 235), (98, 74, 58, 255)); plate("tab", (30, 48, 88, 255), GOLD+(255,))
# icons, one line weight
def icon(name, f):
    im = Image.new("RGBA", (48*S, 48*S)); d = ImageDraw.Draw(im); f(d, S); im.resize((48, 48), Image.LANCZOS).save(f"{out}/ic_{name}.png")
W = (255, 255, 255, 255)
def L(d, pts, w=3): d.line([(x*S, y*S) for x, y in pts], fill=W, width=w*S, joint="curve"); [d.ellipse([x*S-w*S/2, y*S-w*S/2, x*S+w*S/2, y*S+w*S/2], fill=W) for x, y in pts]
def O(d, x, y, r, w=3, fill=None): d.ellipse([(x-r)*S, (y-r)*S, (x+r)*S, (y+r)*S], outline=W, width=w*S, fill=fill)
def P(d, pts): d.polygon([(x*S, y*S) for x, y in pts], fill=W)
def turban(d, s): O(d, 24, 28, 9); d.pieslice([11*S, 7*S, 37*S, 33*S], 180, 360, fill=W); P(d, [(24, 2), (28, 10), (20, 10)]); L(d, [(9, 45), (15, 39), (33, 39), (39, 45)])
icon("you", turban)
icon("realm", lambda d, s: (L(d, [(8, 42), (8, 18), (14, 12), (20, 18), (20, 42)]), L(d, [(28, 42), (28, 18), (34, 12), (40, 18), (40, 42)]), L(d, [(20, 26), (28, 26)]), L(d, [(5, 42), (43, 42)])))
icon("court", lambda d, s: (O(d, 16, 16, 7), O(d, 33, 18, 6), L(d, [(5, 40), (8, 30), (24, 30), (27, 40)]), L(d, [(31, 30), (40, 31), (44, 40)])))
icon("laws", lambda d, s: (L(d, [(24, 6), (24, 40)]), L(d, [(9, 13), (39, 13)]), L(d, [(3, 28), (9, 13), (15, 28), (3, 28)]), L(d, [(33, 28), (39, 13), (45, 28), (33, 28)]), L(d, [(14, 41), (34, 41)])))
icon("learn", lambda d, s: (L(d, [(24, 13), (15, 9), (5, 11), (5, 38), (15, 36), (24, 40), (33, 36), (43, 38), (43, 11), (33, 9), (24, 13), (24, 40)])))
icon("war", lambda d, s: (L(d, [(8, 8), (36, 36)], 4), L(d, [(40, 8), (12, 36)], 4), L(d, [(30, 41), (41, 30)]), L(d, [(18, 41), (7, 30)])))
icon("secrets", lambda d, s: (L(d, [(4, 24), (12, 15), (24, 11), (36, 15), (44, 24), (36, 33), (24, 37), (12, 33), (4, 24)]), O(d, 24, 24, 6, 3, W)))
icon("log", lambda d, s: (L(d, [(11, 7), (37, 7), (37, 41), (11, 41), (11, 7)]), L(d, [(17, 17), (31, 17)]), L(d, [(17, 25), (31, 25)]), L(d, [(17, 33), (25, 33)])))
icon("throne", lambda d, s: (L(d, [(12, 42), (12, 14), (24, 5), (36, 14), (36, 42)]), L(d, [(12, 29), (36, 29)]), L(d, [(7, 29), (7, 42)]), L(d, [(41, 29), (41, 42)]), O(d, 24, 18, 4, 3, W)))
icon("people", lambda d, s: (O(d, 24, 12, 6), O(d, 10, 18, 5), O(d, 38, 18, 5), L(d, [(13, 41), (16, 26), (32, 26), (35, 41)]), L(d, [(3, 38), (5, 28), (12, 28)]), L(d, [(45, 38), (43, 28), (36, 28)])))
icon("gold", lambda d, s: (O(d, 24, 24, 17), O(d, 24, 24, 9, 2)))
icon("iqbal", lambda d, s: (O(d, 24, 24, 8, 3, W), [L(d, [(24+13*math.cos(k*math.pi/4), 24+13*math.sin(k*math.pi/4)), (24+20*math.cos(k*math.pi/4), 24+20*math.sin(k*math.pi/4))]) for k in range(8)]))
icon("health", lambda d, s: (P(d, [(24, 42), (6, 22), (24, 16), (42, 22)]), d.pieslice([5*S, 8*S, 25*S, 30*S], 140, 360, fill=W), d.pieslice([23*S, 8*S, 43*S, 30*S], 180, 400, fill=W)))
icon("men", lambda d, s: (L(d, [(24, 4), (24, 44)]), P(d, [(24, 2), (30, 13), (18, 13)]), L(d, [(24, 16), (42, 20), (24, 27)])))
icon("pause", lambda d, s: (d.rectangle([13*S, 9*S, 20*S, 39*S], fill=W), d.rectangle([28*S, 9*S, 35*S, 39*S], fill=W)))
icon("play", lambda d, s: P(d, [(14, 8), (40, 24), (14, 40)]))
icon("menu", lambda d, s: (L(d, [(8, 13), (40, 13)]), L(d, [(8, 24), (40, 24)]), L(d, [(8, 35), (40, 35)])))
