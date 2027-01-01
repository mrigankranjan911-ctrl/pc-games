"""Packs photographed cloth (CC0, Poly Haven and ambientCG, by way of github.com/zuujis-cc0) and drawn folds into one sheet for clothes.
usage: python build_cloth.py <folder with the zuujis-cc0 clones> <out folder>
red: shade as a multiple of the average (128 = average).  green, alpha: normal y and x.  blue: roughness"""
import sys, glob
import numpy as np
from PIL import Image
SRC, OUT = sys.argv[1:3]; N = 512
P, A = 'polyhaven-textures-textiles-and-leather', 'ambientcg-materials-'
LAYERS = [(P + '-2', 'rough_linen', 1.0), ('own', 'folds', 1.0), (P, 'floral_jacquard', 1.0), (A + 'fabric', 'Fabric008', 1.0), (A + 'more', 'Chainmail001', 1.0), (P + '-2', 'velour_velvet', 1.0), (P, 'brown_leather', 1.0), (P, 'crepe_satin', 1.0)]
def folds():
    """Creases that hang and pull: long soft valleys with sharper ridges, repeating at the edges."""
    M = 1024; g = np.random.default_rng(12); fy, fx = np.meshgrid(np.fft.fftfreq(M) * M, np.fft.fftfreq(M) * M, indexing='ij')
    def field(ax, ay, tilt=0.):      # noise with about ax waves across and ay down
        u = fx + tilt * fy; w = np.exp(-((np.abs(u) - ax) / (ax * .45)) ** 2 - (fy / ay) ** 2); f = np.real(np.fft.ifft2(np.fft.fft2(g.normal(size=(M, M))) * w)); return f / f.std()
    y, x = np.mgrid[0:M, 0:M]; bend = field(2, 2) * 16; bx = (x + bend).astype(int) % M; by = (y + field(2, 3) * 12).astype(int) % M
    ridge = lambda f, s: np.exp(-np.abs(f) * s)
    h = .60 * ridge(field(3.2, 1.6), 1.1)[by, bx] + .30 * ridge(field(6, 3.4, .6), 1.3)[by, bx] + .30 * ridge(field(6, 3.4, -.6), 1.3)[by, bx] + .20 * field(3, 2)[by, bx] * .5 + .10 * ridge(field(14, 9), 1.2)
    F = np.fft.fft2(h) * np.exp(-(fx ** 2 + fy ** 2) / 75 ** 2); h = np.real(np.fft.ifft2(F)); h = (h - h.mean()) / h.std()
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * 2.2; dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * 2.2      # the big folds are in the clothes themselves
    n = np.dstack([-dx, dy, np.ones_like(h)]); n /= np.linalg.norm(n, axis=2, keepdims=True); low = np.real(np.fft.ifft2(np.fft.fft2(h) * np.exp(-(fx ** 2 + fy ** 2) / 9 ** 2)))
    return 1 + np.clip((h - low) * .05, -.16, .10), n * .5 + .5, np.full((M, M), .85)
W = 4; sheet = np.zeros((2 * N, W * N, 4), np.uint8)
for i, (repo, name, k) in enumerate(LAYERS):
    if repo == 'own': s, n, r = folds()
    else:
        d = f'{SRC}/{repo}/{name}/'; f = lambda pat: (glob.glob(d + '**/' + pat, recursive=True) or [None])[0]; im = lambda p, m='RGB': np.asarray(Image.open(p).convert(m), dtype=np.float32) / 255
        if repo.startswith(P): c, n, arm = im(f('*_diff_1k.jpg') or f('*_albedo_1k.jpg')), im(f('*_nor_gl_1k.jpg')), im(f('*_arm_1k.jpg')); r, ao = arm[..., 1], arm[..., 0]
        else: c, n, r = im(f('*Color.jpg')), im(f('*NormalGL.jpg')), im(f('*Roughness.jpg'), 'L'); q = f('*AmbientOcclusion.jpg'); ao = im(q, 'L') if q else np.ones_like(r)
        s = c.mean(2); s = s / s.mean() * (.3 + .7 * ao / ao.mean())
    small = lambda t: np.asarray(Image.fromarray(np.clip(t * 255, 0, 255).astype('uint8')).resize((N, N), Image.BOX))
    y0, x0 = i // W * N, i % W * N; T = sheet[y0:y0 + N, x0:x0 + N]; T[..., 0] = small(s * .5); T[..., 1] = small(n[..., 1]); T[..., 2] = small(r); T[..., 3] = np.maximum(small(n[..., 0]), 4)
    print(i, name, 'shade spread %.2f roughness %.2f' % (s.std(), r.mean()))
Image.fromarray(sheet).save(f'{OUT}/cloth.webp', quality=92, method=4, exact=True)
