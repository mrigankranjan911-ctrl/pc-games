"""Every face in the game, from the MakeHuman base person (CC0): the two you can sculpt, with a shape for every slider, and the
ready-made ones. Real skin photos, eyes, lashes and hair (CC0, see mh.py); hair and beards are grown strand by strand (strands.py). All faces of one
sex share the same pictures, which say where brows, beard, lips, scars and paint go.
python build_heads.py <outfits folder> <out folder>       (ONLY=own_m,m1 builds just those)"""
import bpy, os, sys, math
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mh, strands, re
from mh import V, F, FT, VT, target, joint, shape
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from PIL import Image
SRC, OUT = sys.argv[1], sys.argv[2]; os.makedirs(OUT, exist_ok=True); ONLY = [x for x in os.environ.get('ONLY', '').split(',') if x]
def smooth(x, a, b): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def T(n): return mh.T(n)
def size(*ns): return sum(np.linalg.norm(target(n), axis=1) for n in ns)
def macro(race, sex, age): return target(f'macrodetails/{race}-{sex}-{age}')
STRONG = 1.35      # how far a feature goes at the end of its slider
def shapes(sex):
    young = {r: macro(r, sex, 'young') for r in ('caucasian', 'asian', 'african')}
    base = young['caucasian'] * .62 + young['asian'] * .16 + young['african'] * .22
    mid = target(f'macrodetails/universal-{sex}-young-averagemuscle-averageweight')
    old = macro('caucasian', sex, 'old') * .62 + macro('asian', sex, 'old') * .16 + macro('african', sex, 'old') * .22 + target(f'macrodetails/universal-{sex}-old-averagemuscle-averageweight')
    p = lambda a, b, k=1.: (T(a) - T(b)) * .5 * k * STRONG
    S = dict(
        north=young['caucasian'] - base, east=young['asian'] - base, south=young['african'] - base, age=(old - base - mid),
        long=p('head/head-oval', 'head/head-round', 1.6) + p('head/head-scale-vert-incr', 'head/head-scale-vert-decr', .5), full=p('head/head-fat-incr', 'head/head-fat-decr', 1.2),
        jaw=p('head/head-square', 'head/head-invertedtriangular', 1.3) + p('chin/chin-width-incr', 'chin/chin-width-decr', .8), chin=p('chin/chin-prominent-incr', 'chin/chin-prominent-decr', 1.3), chinlong=p('chin/chin-height-incr', 'chin/chin-height-decr', .9),
        bones=p('cheek/%s-cheek-bones-incr', 'cheek/%s-cheek-bones-decr', 1.5), hollow=p('cheek/%s-cheek-volume-decr', 'cheek/%s-cheek-volume-incr', 1.4),
        nosewide=p('nose/nose-scale-horiz-incr', 'nose/nose-scale-horiz-decr', 1.) + p('nose/nose-flaring-incr', 'nose/nose-flaring-decr', .6), noselong=p('nose/nose-scale-vert-incr', 'nose/nose-scale-vert-decr', .9) + p('nose/nose-scale-depth-incr', 'nose/nose-scale-depth-decr', .7),
        hump=p('nose/nose-hump-incr', 'nose/nose-hump-decr', 1.5), tip=p('nose/nose-point-down', 'nose/nose-point-up', 1.2),
        mouth=p('mouth/mouth-scale-horiz-incr', 'mouth/mouth-scale-horiz-decr', 1.), lips=p('mouth/mouth-upperlip-volume-incr', 'mouth/mouth-upperlip-volume-decr', 1.2) + p('mouth/mouth-lowerlip-volume-incr', 'mouth/mouth-lowerlip-volume-decr', 1.2), smile=p('mouth/mouth-angles-up', 'mouth/mouth-angles-down', 1.),
        eyes=p('eyes/%s-eye-scale-incr', 'eyes/%s-eye-scale-decr', .8), slant=p('eyes/%s-eye-corner2-up', 'eyes/%s-eye-corner2-down', 1.2), apart=p('eyes/%s-eye-trans-out', 'eyes/%s-eye-trans-in', .8), lids=p('eyes/%s-eye-height2-decr', 'eyes/%s-eye-height2-incr', .8),
        brow=p('forehead/forehead-nubian-decr', 'forehead/forehead-nubian-incr', .9) + p('eyebrows/eyebrows-trans-down', 'eyebrows/eyebrows-trans-up', .9), ears=p('ears/%s-ear-scale-incr', 'ears/%s-ear-scale-decr', .9) + p('ears/%s-ear-wing-incr', 'ears/%s-ear-wing-decr', .7))
    return base + mid, S
IRIS = math.radians(29)
SKULL = target('head/head-back-scale-depth-decr') * .62      # the base person's skull runs far back; hats and turbans need a rounder one
def blur(a, r):
    n = int(3 * r) + 1; k = np.exp(-.5 * (np.arange(-n, n + 1) / r) ** 2); k /= k.sum()
    for ax in (0, 1): a = sum(np.roll(a, i - n, ax) * w for i, w in enumerate(k))
    return a

# what makes a woman's face a woman's, on top of the base person; every woman's face gets it
WOMAN = {'eyes/%s-eye-scale-incr': .10, 'mouth/mouth-angles-up': .45, 'head/head-oval': .45, 'head/head-fat-decr': .12, 'chin/chin-width-decr': .55, 'chin/chin-prominent-decr': .15, 'nose/nose-scale-horiz-decr': .40, 'nose/nose-scale-depth-decr': .25, 'nose/nose-scale-vert-decr': .15, 'nose/nose-point-up': .15, 'mouth/mouth-upperlip-volume-incr': .45, 'mouth/mouth-lowerlip-volume-incr': .55, 'mouth/mouth-scale-vert-incr': .15, 'eyebrows/eyebrows-trans-up': .25, 'eyes/%s-eye-corner2-up': .15}
MAN = {'eyes/%s-eye-scale-incr': .12, 'mouth/mouth-angles-up': .3, 'mouth/mouth-lowerlip-volume-incr': .1}
def softer(k): return sum(T(n) * v for n, v in (WOMAN if k == 'f' else MAN).items())
class Sheet:
    """What all faces of one sex share: which part of the body is face and neck, the map, the masks and the strands."""
    def __init__(s, sex):
        s.sex = sex; s.k = 'm' if sex == 'male' else 'f'; fem = s.k == 'f'; arm, s.B = mh.skeleton(s.k, SRC); fr = mh.FRAME[s.k]; s.frame = shape(sex, mh.MIX, muscle=fr['muscle'], extra=fr['extra']); s.fit = mh.Fit(s.frame, s.B, mh.HEAD[s.k]); H = s.B['Head'][2] / 1.6
        s.up = smooth(V[:, 1], 5.55, 6.15)[:, None]; s.b0, s.S = shapes(sex); s.S = {k: (d - joint(d, 'head')) * s.up for k, d in s.S.items()}; s.S = {k: s.still(d) for k, d in s.S.items()}; s.b0 = s.b0 + T('nose/nose-hump-incr') * (.05 if fem else .25) + softer(s.k); s.b0 = s.b0 + sum(T(n) * k for n, k in fr['extra'].items() if n[:4] == 'neck')
        Q = s.fit(s.frame); ny, nz, sl = (.022, 1.500, .75) if fem else (.022, 1.532, .42)
        ok = (np.hypot(Q[:, 0], Q[:, 1] - ny) < .15) & (Q[:, 2] > (nz * H + sl * (Q[:, 1] - ny)) - .045)
        hid = lambda t: (lambda u: u[1] < .14 and u[0] > .756 or u[0] < .152 and .546 < u[1] < .634)(VT[t].mean(0))      # inside the mouth and behind the eyes
        s.F = [i for i, f in enumerate(F['body']) if ok[f].all() and not hid(FT['body'][i])]
        s.inner = [F['body'][i] for i, f in enumerate(F['body']) if ok[f].all() and (lambda u: u[1] < .14 and u[0] > .756)(VT[FT['body'][i]].mean(0))]
        uv = VT[np.array([FT['body'][i] for i in s.F])]; mid = uv.mean(1); s.isl = (mid[:, 0] > .635) & (mid[:, 1] < .82); s.rect = []
        for m, (x0, y0, w, h) in ((s.isl, (.01, .01, .54, .98)), (~s.isl, (.56, .01, .43, .98))):
            q = uv[m].reshape(-1, 2); lo, hi = q.min(0), q.max(0); k = min(w / (hi[0] - lo[0]), h / (hi[1] - lo[1])); s.rect.append((lo, hi, k, np.array([x0, y0])))
        s.uv = np.array([(q - s.rect[0 if a else 1][0]) * s.rect[0 if a else 1][2] + s.rect[0 if a else 1][3] for q, a in zip(uv, s.isl)]); s.faces = [F['body'][i] for i in s.F]
        print(sex, 'faces', len(s.F), 'map', [(r[0].round(3), r[1].round(3), round(r[2], 2)) for r in s.rect]); s.marks()
    def still(s, d):
        """A change to the face that leaves the top of the skull where it was, so that hats and hair still fit. What the crown would have risen, the chin falls a third of."""
        body = V[:13380]; top = body[:, 1] > body[:, 1].max() - .12; rise = d[:13380][top][:, 1].mean(); w = .35 + .65 * smooth(V[:, 1], 6.3, body[:, 1].max() - .25); d = d.copy(); d[:, 1] -= rise * w * s.up[:, 0]; k = smooth(V[:, 1], 7.55, 8.0); d[:, 1] *= 1 - .8 * k; return d
    def points(s, b):
        """The head on the shared neck: every face starts from the same joint and is nearly the same height."""
        P = V + b + SKULL; j, j0 = joint(P, 'head'), joint(s.frame, 'head'); hi = lambda q: q[:13380, 1].max(); k = np.clip((hi(s.frame) - j0[1]) / (hi(P) - j[1]), .85, 1.15); return s.frame + (j0 + (P - j) * k - s.frame) * s.up
    def marks(s):
        fem = s.k == 'f'; P = s.points(s.b0); EH = np.unique(np.concatenate([np.array(f) for f in F['helper-l-eye']])); ec = P[EH].mean(0); s.EH = EH
        lips = size('mouth/mouth-upperlip-volume-incr', 'mouth/mouth-lowerlip-volume-incr'); lips = np.clip(lips / lips.max() * 1.7 - .25, 0, 1); s.lips = lips
        mouth = P[lips > .8].mean(0); nose = P[np.argmax(np.where(np.abs(V[:, 0]) < .1, V[:, 2] * (V[:, 1] > 6.7) * (V[:, 1] < 7.4), 0))]; chin = P[(np.abs(V[:, 0]) < .08) & (V[:, 2] > .9) & (V[:, 1] > 6.0) & (V[:, 1] < 6.5)][:, 1].min(); g = lambda d, w: np.exp(-(d / w) ** 2)
        lw = mh.Worn('eyelashes_eyelashes01').on(P)
        def paint(P, lips, fine):
            x, y, z = P.T; ax = np.abs(x); n = len(P); col = np.ones((n, 3)); front = smooth(z, .55, .95)
            col *= 1 - (g(ax - .42, .2) * g(y - nose[1], .2) * g(z - 1.05, .35))[:, None] * np.array([.0, .12, .14])
            col *= 1 - (g(ax - ec[0], .22) * g(y - ec[1] - .02, .11) * (z > .7))[:, None] * np.array([.20, .26, .26])
            col *= 1 - (smooth(chin + .12 - y, 0, .5) * smooth(z, -.4, .8))[:, None] * .22
            col *= 1 - np.exp(-((P - nose) ** 2).sum(1) / .03)[:, None] * np.array([0, .08, .08])
            fold = g(ax - .16 - (nose[1] - y) * .55, .028) * smooth(nose[1] + .02 - y, 0, .05) * smooth(y - mouth[1], 0, .1) * (z > .9); col *= 1 - fold[:, None] * .14
            gap = g(y - mouth[1], .012) * (ax < .27) * (z > .95); col *= 1 - gap[:, None] * .6
            col *= (.96 + .08 * fine)[:, None]
            by = ec[1] + .19 + .045 * g(ax - .36, .14) - .07 * smooth(ax, .42, .62); th = (.026 if fem else .042) * (1 - .55 * smooth(ax, .36, .58))
            brow = np.exp(-((y - by) / th) ** 4) * smooth(ax, .06, .12) * (1 - smooth(ax, .54, .62)) * (z > .6) * (.8 + .5 * fine)
            side = smooth(ax, .28, .55); ear = np.exp(-(((ax - .78) / .13) ** 2 + ((y - ec[1] + .1) / .32) ** 2 + ((z - .22) / .3) ** 2)) > .5; ed = (fine - .5) * .09; bare = 1 - np.clip(lips * 1.4, 0, 1)
            beard = smooth((mouth[1] - .02 + side * .46 - .10 * g(ax - .48, .13)) - y + ed * 1.6, -.05, .12) * smooth(z + ed, -.05, .12) * smooth(y + ed, chin - .12, chin - .01) * bare * (~ear)
            my = mouth[1] + .125 - .12 * smooth(ax, .1, .38); mous = np.exp(-((y - my) / .058) ** 4) * (1 - smooth(ax + ed, .28, .40)) * (z > 1.) * bare * smooth(ax, -.02, .03)
            curl = np.exp(-((y - (mouth[1] + .10 - .16 * smooth(ax, .1, .34) + .30 * smooth(ax, .34, .56))) / .04) ** 4) * (1 - smooth(ax + ed, .52, .60)) * smooth(ax, .26, .34) * (z > .7) * bare   # ends turned up
            goat = beard * (1 - smooth(ax + ed, .16, .26))
            line = ec[1] + (.61 - .90 * smooth(np.arctan2(ax, z + .05), .22, 1.12) if fem else .64 - 1.3 * smooth(.72 - z, 0, 1.0)); scalp = smooth(y - line + ed * (.8 if fem else 1), *((-.09, .10) if fem else (-.05, .06))) * (~ear);      # a woman's hairline is an arch, and thins out
            scalp = scalp if fem else np.maximum(scalp, smooth(g(z + ed - .50, .15) * (ax > .5), .35, .6) * smooth(y + ed, ec[1] - .30, ec[1] - .18) * (y < ec[1] + .5) * (~ear))
            lid = np.zeros(n); near = np.flatnonzero((np.abs(ax - ec[0]) < .34) & (np.abs(y - ec[1]) < .2) & (z > .5))
            for i in range(0, len(near), 4000): q = near[i:i + 4000]; lid[q] = g(np.sqrt(((P[q][:, None] - lw[None]) ** 2).sum(-1)).min(1), .026)
            flush = np.clip(g(ax - .46, .17) * g(y - nose[1] - .03, .15) * (z > .4) + .6 * np.exp(-((P - nose) ** 2).sum(1) / .035) + .35 * g(x, .2) * g(y - chin - .12, .12) * (z > .8) + .8 * ear, 0, 1)
            # a sabre cut from the brow to the cheek, on one side, with a notch in the brow
            t = np.clip((ec[1] + .30 - y) / .80, 0, 1); scar = g(x - (.30 + .22 * t + .015 * np.sin(t * 9)), .013 + .010 * np.sin(t * np.pi)) * smooth(y, ec[1] - .55, ec[1] - .46) * (1 - smooth(y, ec[1] + .28, ec[1] + .34)) * (z > .5) * (np.abs(y - ec[1]) > .07)
            tilak = (g(ax - .045, .014) * smooth(y, ec[1] + .12, ec[1] + .15) + g(y - ec[1] - .13, .016) * (ax < .05)) * (1 - smooth(y, ec[1] + .46, ec[1] + .52)) * front
            bindi = (np.hypot(x, y - ec[1] - .24) < .034) * front; mole = (np.hypot(x + .24, y - mouth[1] - .12) < .016) * front
            wr = np.maximum(fold, np.maximum(sum(g(y - ec[1] - q - .02 * np.cos(ax * 7), .010) for q in (.34, .43, .52)) * (1 - smooth(ax, .30, .45)) * front, sum(g(np.arctan2(y - ec[1], ax - ec[0] - .12) - q, .07) for q in (-.5, -.1, .3)) * smooth(np.hypot(ax - ec[0], y - ec[1]), .16, .20) * (1 - smooth(np.hypot(ax - ec[0], y - ec[1]), .26, .32)) * (ax > ec[0]) * (z > .4)))
            z0 = np.zeros(n); return np.stack([col[:, 0], col[:, 1], col[:, 2], brow, z0 if fem else beard, z0 if fem else mous, scalp, lid, lips, z0 if fem else goat, scar, tilak, np.maximum(bindi, mole * .5), wr, z0 if fem else curl, flush], 1).clip(0, 1)

        s.eye, s.mouth, s.chin, s.nose = ec, mouth[1], chin, nose; s.paint = paint; s.k0 = paint(P, lips, np.full(len(P), .5)); s.P0 = P; N = np.zeros((len(P), 3))
        for f in s.faces: N[f] += np.cross(P[f[2]] - P[f[0]], P[f[-1]] - P[f[1]])
        s.N = N / np.maximum(np.linalg.norm(N, axis=1), 1e-9)[:, None]
    def hair(s):
        """Every piece of hair a face of this sex can wear."""
        if getattr(s, 'grown', None): return s.grown
        rng = np.random.default_rng(5); skin = strands.Skin(s.P0, s.faces); fem = s.k == 'f'; sc = lambda p: s.paint(p, np.zeros(len(p)), np.full(len(p), .5))[:, 6]
        body = strands.Skin(s.P0, [f for f in F['body'] if abs(s.P0[f][:, 0]).max() < (1.5 if fem else 2.4) and s.P0[f][:, 1].max() < s.eye[1] - .9])
        if fem: G = dict(Hair=strands.tied(skin, sc, s.eye, rng), HairLong=strands.plait(skin, body, sc, s.eye, rng), HairLoose=strands.loose(skin, body, sc, s.eye, rng, 4.3), HairTwo=strands.plaits(skin, body, sc, s.eye, rng), HairShort=strands.crop(skin, sc, s.eye, rng), Gajra=jasmine(s.eye),
            HairHigh=strands.tied(skin, sc, s.eye, rng, strands.top(skin, s.eye), (.33, .33, .30), (0, .13, -.12)), HairCrown=strands.crown(skin, sc, s.eye, rng), HairSide=strands.side(skin, body, sc, s.eye, rng), HairWave=strands.loose(skin, body, sc, s.eye, rng, 3.7, 430, 14, wave=.85, flat=.6),
            HairBun=strands.ball(np.array([0, s.eye[1] + .78, -.24]), (.33, .29, .22), (0, 0, -.05), rng, 70), GajraBand=band(skin, s.eye), HairCurl=strands.curls(skin, sc, s.eye, rng), HairPart=strands.parted(skin, sc, s.eye, np.random.default_rng(8)), HairWisp=strands.tendrils(skin, sc, s.eye, np.random.default_rng(9)))
        else: G = dict(Hair=strands.crop(skin, sc, s.eye, rng), HairShort=strands.short(skin, sc, s.eye, rng), HairLoose=strands.loose(skin, body, sc, s.eye, rng, 2.5, 400, 9), HairCurl=strands.curls(skin, sc, s.eye, rng), HairLock=strands.lock(skin, sc, s.eye, rng),
            HairSwept=strands.crop(skin, sc, s.eye, rng, 600, .42, .95), HairTail=strands.tail(skin, body, sc, s.eye, rng), HairWave=strands.loose(skin, body, sc, s.eye, rng, 2.5, 400, 11, wave=.85, flat=.6), HairMat=strands.matted(skin, body, sc, s.eye, rng), NapeZulf=strands.zulf(skin, s.eye, rng), HairBun=strands.ball(np.array([0, s.eye[1] + .80, -.26]), (.30, .27, .21), (0, 0, -.05), rng, 70),
            HairTop=strands.tied(skin, sc, s.eye, rng, strands.top(skin, s.eye, -.50), (.24, .24, .23), (0, .13, -.08), 480), Nape=strands.nape(skin, sc, s.eye, rng), NapeLong=strands.under(skin, body, sc, s.eye, rng), **strands.beards(skin, s.paint, s.eye, s.mouth, s.chin, rng))
        if fem: G.update(jewels(skin, s.P0, s.eye, s.nose))
        G.update({k: made(k, f, s.P0, s.eye, not fem, skin) for k, f in MADE[s.k].items()})
        if fem:      # flowers and gold follow the hair they're worn in
            q = G['ManePlait']['p']; ys = np.linspace(s.eye[1] - .62, s.eye[1] - 2.9, 40); mid, back = [], []
            for y in ys: t = q[np.abs(q[:, 1] - y) < .09]; mid.append((t.min(0) + t.max(0)) / 2 * [1, 0, 1] + [0, y, 0]); back.append([(t[:, 0].min() + t[:, 0].max()) / 2, y, t[:, 2].min() + .02])
            G.update(GajraLow=strung(np.array(mid)), GajraGold=golden(np.array(back)), Gajra=jasmine(s.eye, KNOT['f'] + [0, 0, .10], .92)); print('plait from', mid[0], 'to', mid[-1])
        G = {k: g for k, g in G.items() if k not in GONE}
        for g in G.values(): q, n, h, t, bw = skin.near(g.pop('at', g['p'])); g['tie'] = (t, bw, g['p'] - (s.P0[t] * bw[..., None]).sum(1))
        s.crown = s.fit.of_head(s.P0)[np.unique(np.concatenate([np.array(f) for f in s.faces]))][:, 2].max(); s.grown = G; return G
    def pictures(s):
        fem = s.k == 'f'; n = 2048; tex = lambda k: np.asarray(Image.open(f'{mh.A3}/textures/skin_{k}.jpg').convert('RGB'), np.float32) / 255; PX, PP, PL = [], [], []
        for f, q in zip(s.faces, s.uv * n):
            for t in ((0, 1, 2), (0, 2, 3)):
                a, b, c = q[list(t)]; x0, y0 = np.floor(np.minimum(np.minimum(a, b), c) - 2.5).astype(int); x1, y1 = np.ceil(np.maximum(np.maximum(a, b), c) + 2.5).astype(int); gx, gy = np.meshgrid(np.arange(max(x0, 0), min(x1, n)), np.arange(max(y0, 0), min(y1, n))); d = (b[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (b[1] - a[1])
                if abs(d) < 1e-9: continue
                w1 = ((gx + .5 - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (gy + .5 - a[1])) / d; w2 = ((b[0] - a[0]) * (gy + .5 - a[1]) - (gx + .5 - a[0]) * (b[1] - a[1])) / d; w0 = 1 - w1 - w2; ok = np.minimum(np.minimum(w0, w1), w2) > -.25; w = np.stack([w0[ok], w1[ok], w2[ok]], 1); ii = [f[k] for k in t]; PX.append(np.stack([gy[ok], gx[ok]], 1)); PP.append(w @ s.P0[ii]); PL.append(np.clip(w @ s.lips[ii], 0, 1))
        PX, PP, PL = map(np.concatenate, (PX, PP, PL)); r = np.random.default_rng(7).random((n, n)); r = sum(np.roll(r, i, 0) for i in range(7)) / 7; r = np.clip((r - .5) * 2.2 + .5, 0, 1); im = np.zeros((n, n, 17), np.float32); im[..., 16] = r; im[PX[:, 0], PX[:, 1], :16] = s.paint(PP, PL, r[PX[:, 0], PX[:, 1]])
        # brows drawn hair by hair, laid on the skin from the front
        w = mh.Worn('eyebrows_eyebrow001' if fem else 'eyebrows_eyebrow012'); e = w.on(s.P0); t_ = np.asarray(Image.open(f"{mh.A3}/textures/{w.meta['material']['diffuse']}").convert('RGBA'), np.float32)[..., 3] / 255; lo = e.min(0)[:2] - .03; hi = e.max(0)[:2] + .03; gw = 1400; gh = int(gw * (hi[1] - lo[1]) / (hi[0] - lo[0])); G = np.zeros((gh, gw), np.float32)
        for f, ft in zip(w.f, w.ft):
            for t in ((0, 1, 2), (0, 2, 3))[:len(f) - 2]:
                q = (e[[f[i] for i in t]][:, :2] - lo) / (hi - lo) * [gw, gh]; u = w.uv[[ft[i] for i in t]]; a, b, c = q; d = (b[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (b[1] - a[1])
                if abs(d) < 1e-9: continue
                x0, y0 = np.floor(q.min(0)).astype(int); x1, y1 = np.ceil(q.max(0)).astype(int); gx, gy = np.meshgrid(np.arange(x0, x1), np.arange(y0, y1)); w1 = ((gx + .5 - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (gy + .5 - a[1])) / d; w2 = ((b[0] - a[0]) * (gy + .5 - a[1]) - (gx + .5 - a[0]) * (b[1] - a[1])) / d; ok = np.minimum(np.minimum(1 - w1 - w2, w1), w2) > -.01; uv = u[0] * (1 - w1 - w2)[ok][:, None] + u[1] * w1[ok][:, None] + u[2] * w2[ok][:, None]; h_ = t_.shape[0]; G[gy[ok], gx[ok]] = np.maximum(G[gy[ok], gx[ok]], t_[np.clip(((1 - uv[:, 1]) * h_).astype(int), 0, h_ - 1), np.clip((uv[:, 0] * h_).astype(int), 0, h_ - 1)])
        ax = np.abs(PP[:, 0]); lift = (np.interp(ax, [.10, .30, .62], [.020, .012, -.006]) if fem else 0 * ax); q = (np.stack([PP[:, 0], PP[:, 1] - lift], 1) - lo) / (hi - lo) * [gw, gh]; ins = (q[:, 0] > 0) & (q[:, 0] < gw - 1) & (q[:, 1] > 0) & (q[:, 1] < gh - 1) & (PP[:, 2] > .7); br = np.zeros(len(PP), np.float32); q = q[ins].astype(int); G = (G + np.roll(G, 1, 0) + np.roll(G, 1, 1) + np.roll(G, -1, 1) + np.roll(G, -1, 0)) / 5; br[ins] = G[q[:, 1], q[:, 0]]; im[PX[:, 0], PX[:, 1], 3] = np.clip(br * (1.1 if not fem else .95 * smooth(ax + (r[PX[:, 0], PX[:, 1]] - .5) * .10, .10, .24)), 0, 1)
        pil = lambda a: Image.fromarray((np.clip(a, 0, 1) * 255).astype('uint8')[::-1])
        for k, c in dict(hair=(3, 4, 5), more=(6, 7, 8), mark=(9, 10, 11), last=(12, 13, 15), curl=(14, 14, 14)).items():
            if k == 'curl' and fem: continue
            q = pil(im[..., list(c)]); q = q if k == 'hair' else q.resize((1024, 1024), Image.LANCZOS); (q.convert('L') if k == 'curl' else q).save(f'{OUT}/own_{s.k}_{k}.png', optimize=True)
        # the skin: photos of a light and a dark person blended, then divided by their own average, so that any tone can be put back
        def lay(k):
            t = tex(k) ** 2.2; h = t.shape[0]; out = np.zeros((n, n, 3), np.float32); im8 = [Image.fromarray(t[..., c]) for c in range(3)]
            for lo, hi, sc, at in s.rect[::-1]:
                w_ = (hi - lo) * sc; x0, y0 = (at * n - 6); x1, y1 = ((at + w_) * n + 6); x0, y0, x1, y1 = [int(round(v)) for v in (x0, y0, x1, y1)]; x0, y0, x1, y1 = max(x0, 0), max(y0, 0), min(x1, n), min(y1, n); a = (np.array([x0, y0]) / n - at) / sc + lo; b = (np.array([x1, y1]) / n - at) / sc + lo
                box = (a[0] * h, (1 - b[1]) * h, b[0] * h, (1 - a[1]) * h); q = np.stack([np.asarray(c.resize((x1 - x0, y1 - y0), Image.LANCZOS, box=box)) for c in im8], -1); out[y0:y1, x0:x1] = q[::-1]
            f = im[..., 6] * 0; f[PX[:, 0], PX[:, 1]] = (PP[:, 2] > .8) & (PP[:, 1] > 6.6) & (PP[:, 1] < 7.9) & (np.abs(PP[:, 0]) < .6) & (PL < .1); return np.maximum(out, 1e-4) / np.median(out[f > 0], 0)
        inside = np.zeros((n, n), np.float32); inside[PX[:, 0], PX[:, 1]] = 1; core = (blur(inside, 6) > .97).astype(np.float32); edge = 1 - blur(core, 4) * core
        def heal(a): m = blur(core, 14); q = np.stack([blur(a[..., c] * core, 14) / np.maximum(m, 1e-3) for c in range(3)], -1); k = (edge * (m > .002))[..., None]; return a * (1 - k) + q * k
        x = 'female' if fem else 'male'; young = np.exp(.62 * np.log(lay(f'young_asian_{x}_bare')) + .38 * np.log(lay(f'young_african_{x}_bare'))); old = np.exp(.75 * np.log(lay(f'old_caucasian_{x}_bare')) + .25 * np.log(lay(f'old_african_{x}_bare')))
        for k, a in (('skin', young), ('old', old)):
            a = np.clip(heal(a), .04, 1.9); pil((a / 2) ** (1 / 2.2)).save(f'{OUT}/own_{s.k}_{k}.jpg', quality=92); lum = np.log(a.mean(-1)); hp = blur(lum, .6) - blur(lum, 7); hp = np.clip(hp, -.25, .25)
            nx = (np.roll(hp, 1, 1) - np.roll(hp, -1, 1)) * 2.6; ny_ = (np.roll(hp, 1, 0) - np.roll(hp, -1, 0)) * 2.6; l = np.sqrt(nx ** 2 + ny_ ** 2 + 1); pil(np.stack([nx / l * .5 + .5, ny_ / l * .5 + .5, 1 / l * .5 + .5], -1)).save(f'{OUT}/own_{s.k}_{k}_n.jpg', quality=92)

# ready-made hair (CC0, MakeHuman and its community, by way of npm ara3d-data), worn by whom and called what in the game
MADE = dict(f=dict(ManeKnot='rehmanpolanski_hair_bun_brown', ManeBraid='braid01', ManeTwin='elvs_double_mh_braid', ManeFrench='elvs_french_braid_variation', ManeCoil='elvs_reverse_french_braid_bun', ManePony='ponytail01', ManeLong='long01', ManeSleek='culturalibre_hair_01', ManeCurl='toigo_curled_under_bob', ManeBlunt='toigo_blunt_bob',
        ManeDrawn='rehmanpolanski_hair_bun_brown', ManePlait='braid01', ManePlaits='elvs_double_mh_braid', ManeInvert='toigo_inverted_bob', ManeFringe='toigo_blunt_bob_with_bangs'),
    m=dict(ManeShort='short01', ManeCrop='short02', ManeSide='short04', ManeSwept='short03', ManeSlick='culturalibre_hair_02', ManeTousled='culturalibre_hair_05', ManeLong='long01', ManeSleek='culturalibre_hair_01', ManePony='ponytail01', ManeTop='rehmanpolanski_hair_bun_brown', ManeInvert='toigo_inverted_bob', ManeFringe='toigo_blunt_bob_with_bangs', ManeKnot='rehmanpolanski_hair_bun_brown', ManeDrawn='rehmanpolanski_hair_bun_brown', ManePlait='braid01'))
GONE = 'Hair HairLong HairLoose HairTwo HairShort HairHigh HairCrown HairSide HairWave HairSwept HairTail HairTop'.split()      # grown strand by strand before 1.7.1
KNOT = {}
def made(nm, f, P, eye, man, skin):
    """A ready-made head of hair on this person, one point for every corner that has its own place on the picture."""
    w = mh.Worn('hair_' + f); co = w.on(P); flat = nm in ('ManeKnot', 'ManeTop', 'ManePony', 'ManeDrawn')
    keep = None
    if nm in ('ManeKnot', 'ManeTop', 'ManeDrawn', 'ManePlait', 'ManePlaits'):      # the knot stands off on a stalk: bring it in, low at the back, or up to the crown
        par = list(range(len(co)))
        def root(a):
            while par[a] != a: par[a] = par[par[a]]; a = par[a]
            return a
        for q in w.f:
            for i in q[1:]: par[root(int(i))] = root(int(q[0]))
        r = np.array([root(i) for i in range(len(co))]); knot = np.zeros(len(co), bool)
        if nm[:9] == 'ManePlait':      # the plait alone, without its fringe, hung a little higher
            keep = np.zeros(len(co), bool)
            for k in np.unique(r): keep |= (r == k) & (co[r == k][:, 1].max() < eye[1] - .35)
            co = co + (np.array([0, .42, -.16]) * smooth(co[:, 1], eye[1] - 1.9, eye[1] - .6)[:, None]); print(nm, 'plait points', keep.sum(), len(co), 'top', co[keep].max(0).round(2), 'eye', eye.round(2))
        else:
            for k in np.unique(r): knot |= (r == k) & (co[r == k][:, 2].max() < co[:, 2].min() + .80)
        if nm == 'ManeDrawn': keep = ~knot
        if knot.any(): c = co[knot].mean(0); d = co[knot] - c
        if keep is not None: pass
        elif nm == 'ManeKnot': co[knot] = np.array([0, eye[1] + .14, -.40]) + d * [.80, .80, 1.05]
        else: a = .45; d = d * [.66, .66, .80]; co[knot] = np.array([0, c[1] + .24, -.26]) + np.stack([d[:, 0], d[:, 1] * math.cos(a) - d[:, 2] * math.sin(a), d[:, 1] * math.sin(a) + d[:, 2] * math.cos(a)], 1)
    if f in ('long01', 'culturalibre_hair_01'): y0 = eye[1] - 1.05; low = np.minimum(co[:, 1] - y0, 0); co[:, 1] -= low * (1 - (.62 if f == 'long01' else (.40 if man else 1.)))
    if man and f == 'culturalibre_hair_01':      # a man's falls in to the neck instead of spreading over the shoulders
        t = np.clip((eye[1] - .35 - co[:, 1]) / 1.0, 0, 1)[:, None]; co[:, [0, 2]] = co[:, [0, 2]] * (1 - .22 * t) + np.array([0, -.02]) * t
    if flat:
        q, n_, out, *_ = skin.near(co); k = smooth(out, .02, .10) * (1 - smooth(out, .42, .60)) * smooth(co[:, 1], eye[1] + .1, eye[1] + .5); k = k * (~knot if nm != 'ManePony' else 1); co = co - (co - q) * (k * .42)[:, None]
        if nm == 'ManeKnot':      # and the knot follows the hair it's tied from
            y = eye[1] + .14; at = (~knot) & (np.abs(co[:, 1] - y) < .2) & (np.abs(co[:, 0]) < .25); dz = co[at][:, 2].min() + .24 - co[knot][:, 2].max(); co[knot] += [0, 0, dz]; KNOT['m' if man else 'f'] = co[knot].mean(0); print('knot moved', round(dz, 3), 'middle', co[knot].mean(0).round(3))
    key, tri = {}, []
    for a, b in zip(w.f, w.ft):
        if keep is not None and not keep[a].all(): continue
        q = [key.setdefault((int(i), int(j)), len(key)) for i, j in zip(a, b)]; tri += [[q[0], q[k], q[k + 1]] for k in range(1, len(q) - 1) if len({a[0], a[k], a[k + 1]}) == 3]
    ij = np.array(list(key)); N = np.zeros_like(co)
    for a in w.f:
        n = np.cross(co[a[2]] - co[a[0]], co[a[-1]] - co[a[1]])
        for i in a: N[i] += n
    N /= np.maximum(np.linalg.norm(N, axis=1), 1e-9)[:, None]; n = len(ij)
    return dict(p=co[ij[:, 0]], uv=np.asarray(w.uv)[ij[:, 1]], n=N[ij[:, 0]], c=np.ones((n, 4)), f=np.array(tri))

GOLD, RUBY, PEARL = (.62, .38, .10), (.45, .02, .03), (.75, .70, .62)
def beads(items):
    """items: middle, size, colour, and the point of skin each hangs from. One mesh of small balls."""
    V, N, C, F, A = [], [], [], [], []
    for c, r, col, at in items:
        sg, rg = (9, 6) if max(r) > .05 else (6, 4); o = len(V)
        for i in range(rg + 1):
            for j in range(sg): t = math.pi * i / rg; f = 2 * math.pi * j / sg; d = np.array([math.sin(t) * math.cos(f), math.cos(t), math.sin(t) * math.sin(f)]); V.append(np.array(c) + d * r); N.append(d / np.array(r) / np.linalg.norm(d / np.array(r))); C.append((*col, 1)); A.append(at)
        F += [[o + i * sg + j, o + i * sg + (j + 1) % sg, o + (i + 1) * sg + (j + 1) % sg, o + (i + 1) * sg + j] for i in range(rg) for j in range(sg)]
    return dict(p=np.array(V), n=np.array(N), c=np.array(C), f=np.array(F), uv=np.zeros((len(V), 2)), at=np.array(A))
def jewels(skin, P, eye, nose):
    """Bell earrings, a stud in the nose, and a jewel on the brow on its chain."""
    I = []
    for s in (1, -1):
        P = P[:13380]; e = P[(P[:, 0] * s > eye[0] + .30) & (np.abs(P[:, 2] - .22) < .28) & (np.abs(P[:, 1] - eye[1] + .1) < .42)]; w = e[:, 0] * s; lobe = e[w > np.percentile(w, 55)]; lobe = lobe[np.argmin(lobe[:, 1])] + np.array([s * .01, .03, .02])
        I += [(lobe + [s * .03, 0, .01], (.040, .040, .040), GOLD, lobe), (lobe + [s * .03, -.075, .01], (.014, .04, .014), GOLD, lobe), (lobe + [s * .03, -.150, .01], (.070, .055, .070), GOLD, lobe), (lobe + [s * .03, -.185, .01], (.076, .014, .076), RUBY, lobe)]
        I += [(lobe + [s * .03 + .062 * math.cos(a), -.215, .01 + .062 * math.sin(a)], (.014, .016, .014), PEARL, lobe) for a in np.linspace(0, 2 * math.pi, 7)[:-1]]
    q, n, *_ = skin.near(np.array([[.185, nose[1] - .03, nose[2] - .16]])); I.append((q[0] + n[0] * .012, (.020, .020, .020), GOLD, q[0]))
    J = []; path = np.array([[0, y, 1.6] for y in np.linspace(eye[1] + .47, eye[1] + .82, 12)] + [[0, eye[1] + .82 + .5 * math.sin(a), .6 + 1. * math.cos(a)] for a in np.linspace(.3, 1.5, 14)]); q, n, *_ = skin.near(path)
    for i, (a, b) in enumerate(zip(q, n)): J.append((a + b * (.03 if i < 3 else .055), (.013, .015, .013), GOLD, a))
    a, b = q[0], n[0]; J += [(a + b * .03, (.062, .062, .022), GOLD, a), (a + b * .05, (.034, .036, .018), RUBY, a), (a + b * .03 + [0, -.085, 0], (.018, .024, .018), PEARL, a)]
    return dict(Jewel=beads(I), Tikka=beads(J))

def jasmine(eye, c=None, k=1.):
    """A string of flowers round the knot."""
    c = np.array([0, eye[1] + .12, -.46]) if c is None else c; rng = np.random.default_rng(4); I = []
    for ring, z, m in ((.40 * k, -.02, int(30 * k ** .7)), (.35 * k, -.12, int(26 * k ** .7))):
        for a in np.linspace(0, 2 * math.pi, m, endpoint=False): p = c + [math.cos(a) * ring * 1.04, math.sin(a) * ring * .97, z + rng.normal() * .015]; I.append((p, (.040, .040, .046), (.95, .93, .84) if rng.random() < .85 else (.62, .70, .40), c))
    return dict(beads(I))

def band(skin, eye):
    """A string of flowers worn across the head, over the hair."""
    rng = np.random.default_rng(6); I = []
    for row in (0, 1):
        t = np.linspace(-1.25, 1.25, 46); path = np.stack([1.25 * np.sin(t), eye[1] + .15 + 1.15 * np.cos(t), np.full(46, .36 - .075 * row)], 1); q, n, *_ = skin.near(path)
        for a, b in zip(q, n): I.append((a + b * (.155 + .01 * rng.normal()), (.042, .042, .042), (.95, .93, .84) if rng.random() < .85 else (.80, .30, .08), a))
    return dict(beads(I))

def golden(P):
    """Gold discs set one above another down the back of a plait."""
    I = []
    for i in range(9):
        p = P[1 + i * 4]; k = 1 - i * .05; I += [(p, (.10 * k, .085 * k, .03), GOLD, p), (p + [0, 0, -.03 * k], (.04, .04, .022), RUBY, p)]
    return dict(beads(I))

def strung(P):
    """Jasmine wound down the first hand's breadth of a plait, in two turns."""
    rng = np.random.default_rng(4); I = []
    for i in range(150):
        t = i / 150; p = P[4 + int(t * 30)]; a = t * 2 * math.pi * 4.5; r = .25 - .05 * t; I.append((p + [math.cos(a) * r, .02 * math.sin(a * 3), math.sin(a) * r], (.034, .034, .034), (.95, .93, .84) if rng.random() < .88 else (.62, .70, .40), p))
    return dict(beads(I))

def pictures():
    strands.pictures(OUT)
    e = Image.open(f'{mh.A3}/textures/eyes_brown.png').convert('RGB'); w = e.size[0]; c = (.7075 * w, .30 * w); r = .293 * w; a = np.asarray(e.crop([int(v) for v in (c[0] - r, c[1] - r, c[0] + r, c[1] + r)]).resize((256, 256), Image.LANCZOS), np.float32) / 255
    yy, xx = np.mgrid[0:256, 0:256]; d = np.hypot(xx - 127.5, yy - 127.5) / 127.5; iris = 1 - smooth(d, .385, .425); g = a.max(-1); m = np.where(iris > .5, np.clip(g * 1.9, 0, 1), g); Image.fromarray((np.stack([a.mean(-1) * (1 - iris) + m * iris, a[..., 2] / np.maximum(a[..., 0], .01) * (1 - iris), iris], -1).clip(0, 1) * 255).astype('uint8')).save(f'{OUT}/eye.png', optimize=True)
    for k, f, n in (('lash', 'eyelashes_eyelashes01', 512),):
        p = np.asarray(Image.open(f'{mh.A3}/textures/{f}.png').convert('RGBA').resize((n, n), Image.LANCZOS), np.float32) / 255; l = p[..., :3].mean(-1); on = p[..., 3] > .5; l = np.clip((l - np.percentile(l[on], 3)) / max(.01, np.percentile(l[on], 98) - np.percentile(l[on], 3)), 0, 1) ** 1; q = np.stack([l, l, l, p[..., 3]], -1); Image.fromarray((q * 255).astype('uint8')).save(f'{OUT}/{k}.png', optimize=True)

HAIR = {}
# which pieces make up each beard in Own.BEARDS, and who among the ready-made faces wears what (from people.gd)
STYLES = [[], [], ['BeardLip'], ['BeardLip', 'BeardCurl'], ['BeardLip', 'BeardChin'], ['BeardLip', 'BeardShort'], ['BeardLip', 'BeardFull'], ['BeardLip', 'BeardCurl', 'BeardLong']]
LOOKS = {m[0]: (int((re.search(r'beard = (\d)', m[1]) or [0, 0])[1]), int((re.search(r'locks = (\d+)', m[1]) or [0, 0])[1])) for m in re.findall(r'(\b[mf]\d+) = \{(.*?)\}', open(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'people.gd')).read())}
LOCKS = dict(m=[['ManeSlick'], ['ManeCrop'], ['ManeSleek', 'NapeLong'], ['ManeTop'], ['HairCurl'], ['HairLock'], []], f={0: ['ManeKnot'], 21: ['ManeKnot', 'HairPart', 'HairWisp'], 22: ['ManeKnot', 'ManeDrawn', 'ManePlait', 'HairPart', 'HairWisp'], 24: ['ManeKnot', 'Gajra', 'HairPart', 'HairWisp'], 25: ['ManeKnot', 'ManeLong']})      # the numbers in Own.LOCKS
def WEARS(name): k = name[5:]; return LOCKS['f'][LOOKS[k][1]] + ['Jewel', 'Tikka'] if k[0] == 'f' else LOCKS['m'][LOOKS[k][1]] + ['Nape'] + STYLES[LOOKS[k][0]]
def tidy(path):
    """Shapes of hair move it without relighting it."""
    import json, struct
    b = open(path, 'rb').read(); n = struct.unpack('<I', b[12:16])[0]; j = json.loads(b[20:20 + n]); rest = b[20 + n:]
    for m in j['meshes']:
        for p in m['primitives']:
            if j['materials'][p['material']]['name'] == 'Hair': [t.pop('NORMAL', None) for t in p.get('targets', [])]
    q = json.dumps(j, separators=(',', ':')).encode(); q += b' ' * (-len(q) % 4); open(path, 'wb').write(b[:8] + struct.pack('<I', 20 + len(q) + len(rest)) + struct.pack('<I', len(q)) + b'JSON' + q + rest)
def person(s, name, b, own=False):
    """b: how this face differs from the base mesh. own: keep every slider as a shape."""
    arm, _ = mh.skeleton(s.k, SRC); fem = s.k == 'f'; P = s.points(b); fit = s.fit; S = s.S if own else {}; made = []
    use = np.unique(np.concatenate([np.array(f) for f in s.faces + s.inner])); im = {int(u): i for i, u in enumerate(use)}
    def put(nm, mat, fn, faces, uvs, weights, cols=None):
        """fn: from the person's points to this part's points in the game."""
        co = fn(P); fs, us, seen = [], [], set()
        for f, u in zip(faces, uvs):
            if len(set(f)) == len(f): fs.append(f); us.append(u)
        me = bpy.data.meshes.new(nm); me.from_pydata([tuple(map(float, p)) for p in co], [], fs); o = bpy.data.objects.new(nm, me); bpy.context.collection.objects.link(o); me.uv_layers.new(name='UV').data.foreach_set('uv', np.array([c for u in us for q in u for c in q], np.float32)); me.polygons.foreach_set('use_smooth', [True] * len(me.polygons)); me.materials.append(bpy.data.materials.get(mat) or bpy.data.materials.new(mat))
        ca = me.color_attributes.new('Col', 'FLOAT_COLOR', 'POINT'); ca.data.foreach_set('color', np.asarray(np.ones((len(co), 4)) if cols is None else cols(co, me), np.float32).ravel()); me.color_attributes.active_color = ca
        for i, w in enumerate(weights):
            tot = sum(w.values())
            for bn, k in w.items(): (o.vertex_groups.get(bn) or o.vertex_groups.new(name=bn)).add([i], k / tot, 'REPLACE')
        o.parent = arm; o.modifiers.new('a', 'ARMATURE').object = arm
        if S:
            o.shape_key_add(name='Basis')
            for k, d in S.items(): o.shape_key_add(name=k).data.foreach_set('co', fn(P + d).astype(np.float32).ravel())
        made.append(o); return o
    def ao(co, me):
        bv = BVHTree.FromPolygons([tuple(p) for p in co], [p.vertices[:] for p in me.polygons]); rng = np.random.default_rng(3); D_ = rng.normal(size=(48, 3)); D_ /= np.linalg.norm(D_, axis=1)[:, None]; r = np.ones(len(co))
        for v in me.vertices:
            nn = np.array(v.normal); d = D_ * np.sign(D_ @ nn)[:, None]; k = 0.
            for q in d:
                h = bv.ray_cast(v.co + v.normal * .0012, Vector(q), .035)
                if h[0]: k += 1 - h[3] / .035
            r[v.index] = 1 - k / 48
        return np.stack([np.clip(r / .93, 0, 1) ** 1.5] * 3 + [np.ones(len(co))], 1)
    head = lambda n: [{'Head': 1.}] * n
    def cards(nm, co, g, weights, moved):
        me = bpy.data.meshes.new(nm); me.from_pydata([tuple(map(float, p)) for p in co], [], g['f'].tolist()); o = bpy.data.objects.new(nm, me); bpy.context.collection.objects.link(o); me.uv_layers.new(name='UV').data.foreach_set('uv', g['uv'][g['f'].ravel()].astype(np.float32).ravel()); me.polygons.foreach_set('use_smooth', [True] * len(me.polygons)); me.materials.append(bpy.data.materials.get('Hair') or bpy.data.materials.new('Hair'))
        ca = me.color_attributes.new('Col', 'FLOAT_COLOR', 'POINT'); ca.data.foreach_set('color', g['c'].astype(np.float32).ravel()); me.color_attributes.active_color = ca; me.normals_split_custom_set_from_vertices([tuple(map(float, x)) for x in mh.Z(g['n'])])
        for i, w in enumerate(weights):
            for bn, k in w.items(): (o.vertex_groups.get(bn) or o.vertex_groups.new(name=bn)).add([i], k, 'REPLACE')
        o.parent = arm; o.modifiers.new('a', 'ARMATURE').object = arm
        if moved:
            o.shape_key_add(name='Basis')
            for k, d in moved.items(): o.shape_key_add(name=k).data.foreach_set('co', d.astype(np.float32).ravel())
        made.append(o)
    P1 = fit(P, None)[use]; Q0 = fit(s.frame)[use]; hh = s.B['Head'][2] / 1.6; under = smooth((1.512 if fem else 1.532) * hh + (.75 if fem else .42) * (Q0[:, 1] - .022) - .012 - Q0[:, 2], 0, .02) + smooth(np.hypot(Q0[:, 0], Q0[:, 1] - .022), .10, .13) * (Q0[:, 2] < 1.5 * hh); N1_ = mh.Z(s.N)[use]
    skin = lambda q: fit(q)[use] - N1_ * (np.clip(under, 0, 1) * .012)[:, None]
    put('Face', 'Skin', skin, [[im[i] for i in f] for f in s.faces + s.inner], [[tuple(p) for p in u] for u in s.uv] + [[(.999, .999)] * len(f) for f in s.inner], fit.weights(use, P1), ao)
    # eyes: a ball each, with the photo of an iris in front
    N1, N2 = 12, 18
    def balls(q):
        r = []
        for sd in (1, -1):
            e = q[s.EH]; c = e.mean(0) * [sd, 1, 1]; R = (e.max(0) - e.min(0)).max() / 2 * .985
            for i in range(N1 + 1):
                t = math.radians(100) * i / N1
                for j in range(N2): f = 2 * math.pi * j / N2; bulge = 1 + .035 * max(0, 1 - (t / IRIS) ** 2); r.append(c + R * bulge * np.array([math.sin(t) * math.cos(f), math.sin(t) * math.sin(f), math.cos(t)]))
        return fit.of_head(np.array(r))
    fs, us = [], []
    for sd in (0, 1):
        o_ = sd * (N1 + 1) * N2; uvp = lambda i, j: (.5 + .5 * min(1, .40 * math.radians(100) * i / N1 / IRIS) * math.cos(2 * math.pi * j / N2), .5 + .5 * min(1, .40 * math.radians(100) * i / N1 / IRIS) * math.sin(2 * math.pi * j / N2))
        for i in range(N1):
            for j in range(N2):
                k = (j + 1) % N2; q = [(i, j), (i + 1, j), (i + 1, k), (i, k)]
                if i == 0: q = [(0, 0), (1, j), (1, k)]
                fs.append([o_ + a * N2 + c for a, c in q]); us.append([uvp(a, c) for a, c in q])
    put('Eyes', 'Eye', balls, fs, us, head(2 * (N1 + 1) * N2))
    w = HAIR.setdefault('lash', mh.Worn('eyelashes_eyelashes01')); up = w.on(P); up = [i for i, t in enumerate(w.f) if up[t][:, 1].mean() > s.eye[1] + .005]; put('Lash', 'Lash', lambda q: fit.of_head(w.on(q)), [w.f[i] for i in up], [[tuple(w.uv[k]) for k in w.ft[i]] for i in up], head(len(w.ref)))
    # hair: grown once on the sheet's own face, tied to the skin it's nearest to, so it follows every other face
    for nm, g in s.hair().items():
        if not own and nm not in WEARS(name): continue
        t, bw, off = g['tie']; near_ = [k for k, d in S.items() if np.abs((d[t] * bw[..., None]).sum(1)).max() > .02]
        pts = lambda q, t=t, bw=bw, off=off: (q[t] * bw[..., None]).sum(1) + off; co = fit.of_head(pts(P))
        cards(nm, co, g, plait(co, s.crown) if nm in ('HairLong', 'HairLoose', 'HairTwo', 'NapeLong', 'HairWave', 'HairTail', 'HairMat', 'HairSide', 'NapeZulf', 'GajraLow', 'GajraGold', 'ManePlait', 'ManePlaits', 'ManeBraid', 'ManeTwin', 'ManeFrench', 'ManePony', 'ManeLong', 'ManeSleek') else head(len(co)), {k: fit.of_head(pts(P + S[k])) for k in near_})
    bpy.ops.object.select_all(action='SELECT'); bpy.ops.export_scene.gltf(filepath=f'{OUT}/{name}.glb', export_format='GLB', export_animations=False, export_yup=True, export_vertex_color='ACTIVE', export_all_vertex_colors=False, export_morph=True, export_morph_normal=True); tidy(f'{OUT}/{name}.glb')
    q = fit.of_head(P)[use]; print(name, {o.name: len(o.data.polygons) for o in made}, 'top', q[np.argmax(q[:, 2])].round(4), 'half width', q[:, 0].max().round(3), 'back', q[:, 1].max().round(3), 'brow', fit.of_head(P[[s.EH[0]]]).round(3))
def plait(co, top):
    """The long end of the plait swings with the back, not the head."""
    r = []
    for p in co: t = float(smooth(np.array(top - p[2]), .17, .30)); r.append({'Head': 1 - t, 'spine_03': t} if t > 0 else {'Head': 1.})
    return r

def manes():
    for f in sorted({f for d in MADE.values() for f in d.values()}):
        p = [q for e in ('png', 'jpg') for q in [f'{mh.A3}/textures/hair_{f}_dye.{e}'] if os.path.exists(q)][0]; a = np.asarray(Image.open(p).convert('RGBA'), np.float32) / 255; l = a[..., :3].mean(-1); on = a[..., 3] > .5; lo, hi = np.percentile(l[on], (2, 98)); l = np.clip((l - lo) / max(hi - lo, .05), 0, 1); Image.fromarray((np.stack([l, l, l, a[..., 3]], -1) * 255).astype('uint8')).save(f'{OUT}/mane_{f}.webp', quality=90, method=6)
if not ONLY or 'manes' in ONLY: manes()

# --- the ready-made people: peoples, features, how old
IN = mh.MIX; EY = {'eyes/%s-eye-scale-incr': .25}
# what sets each ready-made woman apart, in the sculptor's own sliders
APART = dict(f1=dict(long=.4, eyes=.4, noselong=.2), f2=dict(full=.5, nosewide=.5, lips=.3), f3=dict(noselong=.5, hump=.4, jaw=.3), f4=dict(full=.8, long=-.4, lips=.5), f6=dict(long=-.5, eyes=.4, tip=-.5), f7=dict(jaw=.6, long=.5, lips=-.3), f8=dict(bones=.7, lips=.7, hollow=.3),
    f9=dict(long=.7, slant=.5, chinlong=.4), f10=dict(noselong=.6, hump=.5, full=-.5), f11=dict(slant=.7, bones=.5, noselong=-.5), f12=dict(full=.8, jaw=.4, smile=.5), f13=dict(jaw=-.6, lips=.4, eyes=.5, noselong=.3))
READY = dict(
    m1=(IN, {'nose/nose-hump-incr': .35, 'nose/nose-scale-depth-incr': .25, **EY}, 0), m2=({'caucasian': .5, 'asian': .15, 'african': .35}, {'head/head-square': .5, 'chin/chin-width-incr': .4, 'nose/nose-scale-horiz-incr': .3}, .1),
    m3=({'caucasian': .85, 'asian': .1, 'african': .05}, {'nose/nose-hump-incr': .7, 'nose/nose-point-down': .4, 'head/head-oval': .5, 'cheek/%s-cheek-volume-decr': .5}, .1), m4=(IN, {'nose/nose-hump-incr': .4, 'head/head-fat-incr': .2}, .75),
    m5=({'african': 1.}, {}, 0), m6=({'caucasian': 1.}, {'nose/nose-hump-incr': .2, 'head/head-rectangular': .4}, 0), m7=({'caucasian': .4, 'asian': .2, 'african': .4}, {'nose/nose-scale-horiz-incr': .3, 'head/head-round': .3}, 0), m8=(IN, {'chin/chin-prominent-incr': .4, 'head/head-oval': .3, **EY}, 0),
    m9=({'caucasian': .55, 'asian': .35, 'african': .1}, {'cheek/%s-cheek-bones-incr': .6, 'head/head-round': .2}, .05), m10=(IN, {'head/head-fat-incr': .7, 'nose/nose-scale-horiz-incr': .35, 'mouth/mouth-lowerlip-volume-incr': .4}, .25), m11=({'caucasian': .7, 'asian': .05, 'african': .25}, {'head/head-rectangular': .6, 'cheek/%s-cheek-volume-decr': .7, 'nose/nose-hump-incr': .6, 'nose/nose-scale-vert-incr': .3}, .4), m12=({'caucasian': .45, 'asian': .15, 'african': .4}, {'head/head-invertedtriangular': .5, 'nose/nose-point-down': .3, 'chin/chin-height-incr': .3}, 0),
    f1=(IN, {'head/head-oval': .4}, 0), f2=({'caucasian': .5, 'asian': .2, 'african': .3}, {'nose/nose-scale-horiz-incr': .2, 'head/head-round': .3}, 0), f3=({'caucasian': .75, 'asian': .25}, {'nose/nose-hump-incr': .3, 'cheek/%s-cheek-bones-incr': .4}, 0), f4=({'caucasian': .45, 'asian': .15, 'african': .4}, {'head/head-fat-incr': .4, 'mouth/mouth-upperlip-volume-incr': .3}, .1), f5=(IN, {'head/head-rectangular': .3, 'nose/nose-hump-incr': .3}, .65),
    # brothers, sisters and cousins of those above, so that a crowd isn't thirteen people
    m13=(IN, {'head/head-rectangular': .7, 'nose/nose-scale-vert-incr': .5, 'chin/chin-height-incr': .5, 'mouth/mouth-scale-horiz-incr': .4}, .15),
    m14=({'caucasian': .5, 'asian': .1, 'african': .4}, {'head/head-round': .8, 'head/head-fat-incr': .5, 'nose/nose-scale-horiz-incr': .5, 'forehead/forehead-nubian-incr': .4}, .05),
    m15=({'caucasian': .9, 'asian': .1}, {'head/head-square': .7, 'nose/nose-point-down': .7, 'nose/nose-scale-depth-incr': .5, 'chin/chin-width-incr': .5, 'mouth/mouth-angles-down': .4}, .3),
    m16=({'caucasian': .35, 'asian': .15, 'african': .5}, {'head/head-invertedtriangular': .7, 'cheek/%s-cheek-bones-incr': .7, 'mouth/mouth-lowerlip-volume-incr': .6, 'nose/nose-flaring-incr': .5}, 0),
    m17=(IN, {'head/head-oval': .8, 'nose/nose-hump-decr': .4, 'nose/nose-point-up': .4, 'chin/chin-prominent-decr': .5, 'mouth/mouth-scale-horiz-decr': .4, **EY}, 0),
    m18=({'caucasian': .35, 'asian': .6, 'african': .05}, {'cheek/%s-cheek-bones-incr': .6, 'head/head-square': .5, 'nose/nose-scale-horiz-incr': .3}, .15),
    m19=(IN, {'head/head-fat-incr': .9, 'head/head-round': .5, 'chin/chin-width-incr': .4, 'nose/nose-volume-incr': .5, 'mouth/mouth-angles-up': .4}, .35),
    m20=({'caucasian': .75, 'african': .25}, {'cheek/%s-cheek-volume-decr': .9, 'nose/nose-hump-incr': .9, 'head/head-oval': .5, 'eyes/%s-eye-trans-in': .3, 'chin/chin-prominent-incr': .5}, .5),
    m21=({'caucasian': .4, 'asian': .2, 'african': .4}, {'head/head-diamond': .7, 'nose/nose-scale-vert-decr': .4, 'mouth/mouth-scale-horiz-incr': .5, 'eyes/%s-eye-trans-out': .3}, 0),
    m22=({'caucasian': .5, 'asian': .15, 'african': .35}, {'cheek/%s-cheek-volume-decr': .7, 'nose/nose-scale-vert-incr': .5, 'head/head-rectangular': .5, 'chin/chin-height-incr': .4}, .85),
    f6=(IN, {'head/head-round': .6, 'nose/nose-scale-vert-decr': .4, 'mouth/mouth-lowerlip-volume-incr': .5, 'eyes/%s-eye-trans-out': .3}, 0), f7=(IN, {'head/head-rectangular': .5, 'nose/nose-scale-vert-incr': .4, 'nose/nose-hump-incr': .3, 'cheek/%s-cheek-volume-decr': .4}, .25),
    f8=({'caucasian': .4, 'asian': .15, 'african': .45}, {'head/head-invertedtriangular': .5, 'cheek/%s-cheek-bones-incr': .6, 'mouth/mouth-scale-horiz-incr': .4, 'mouth/mouth-upperlip-volume-incr': .4}, 0), f9=({'caucasian': .5, 'asian': .1, 'african': .4}, {'head/head-oval': .7, 'nose/nose-scale-horiz-incr': .4, 'chin/chin-height-incr': .3, 'eyes/%s-eye-corner2-up': .4}, .1),
    f10=({'caucasian': .9, 'asian': .1}, {'head/head-oval': .6, 'nose/nose-scale-vert-incr': .4, 'nose/nose-point-down': .3, 'cheek/%s-cheek-volume-decr': .3}, .15), f11=({'caucasian': .4, 'asian': .6}, {'head/head-round': .5, 'cheek/%s-cheek-bones-incr': .6, 'nose/nose-scale-vert-decr': .2}, 0),
    f12=({'caucasian': .4, 'asian': .2, 'african': .4}, {'head/head-fat-incr': .8, 'head/head-round': .4, 'mouth/mouth-angles-up': .5, 'nose/nose-volume-incr': .3}, .35), f13=({'caucasian': .45, 'asian': .1, 'african': .45}, {'head/head-diamond': .5, 'nose/nose-point-up': .4, 'mouth/mouth-scale-horiz-decr': .3, 'eyes/%s-eye-trans-in': .2, **EY}, 0))
for k, sex in (('m', 'male'), ('f', 'female')):
    todo = [n for n in ['own_' + k] + [n for n in READY if n[0] == k] if not ONLY or n in ONLY]
    if not todo and 'pictures' not in ONLY: continue
    s = Sheet(sex)
    if not ONLY or 'pictures' in ONLY: s.pictures(); pictures()
    for n in todo:
        if n[:3] == 'own': person(s, n, s.b0, own=True); continue
        mix, ex, old = READY[n]; b = shape(sex, mix, old=old, muscle=0, extra={**ex, **{a: c for a, c in mh.FRAME[k]['extra'].items() if a[:4] == 'neck'}}) - V; b = b + softer(k) + sum(s.S[a] * v for a, v in APART.get(n, {}).items()); person(s, 'head_' + n, b)
