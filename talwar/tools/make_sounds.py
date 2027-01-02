"""Makes every sound effect from scratch. Run: python make_sounds.py <output folder>  (needs numpy)"""
import numpy as np, wave, sys, os
R = 44100; rng = np.random.default_rng(7); out = sys.argv[1]; os.makedirs(out, exist_ok=True)
def save(n, x, g=.85):
    x = x / max(1e-9, np.abs(x).max()) * g; f = min(200, len(x)); x[-f:] *= np.linspace(1, 0, f)
    w = wave.open(f'{out}/{n}.wav', 'wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes((x * 32767).astype('<i2').tobytes()); w.close()
def T(s): return np.arange(int(R * s)) / R
def band(x, lo, hi):
    F = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1 / R); F *= (1 / (1 + (lo / np.maximum(f, 1)) ** 4)) * (1 / (1 + (f / hi) ** 4)); return np.fft.irfft(F, len(x))
for i, b in enumerate((1450, 1720, 1240)):      # steel on steel
    t = T(.9); x = sum(a * np.sin(2 * np.pi * b * r * t + rng.random() * 6) * np.exp(-t * d) for r, a, d in ((1, 1, 7), (1.51, .8, 9), (2.27, .7, 12), (3.13, .6, 16), (4.4, .5, 24), (5.9, .35, 34)))
    save(f'clang{i}', x + 2.2 * band(rng.normal(size=len(t)), 2500, 9000) * np.exp(-t * 90), .8)
for i in range(3):                               # blade into a body
    t = T(.35); x = np.sin(2 * np.pi * (95 - 20 * i / 3) * t * (1 - t * .8)) * np.exp(-t * 20) * 1.2
    save(f'hit{i}', x + 1.6 * band(rng.normal(size=len(t)), 300, 2200) * np.exp(-t * 38) + .8 * band(rng.normal(size=len(t)), 1500, 6000) * np.exp(-((t - .03) / .02) ** 2))
for i in range(3):                               # swing
    t = T(.32); e = np.exp(-((t - .13) / .06) ** 2); save(f'whoosh{i}', band(rng.normal(size=len(t)), 350 + 120 * i, 1500 + 350 * i) * e, .5)
for i in range(3):                               # footstep on dry ground
    t = T(.14); save(f'step{i}', band(rng.normal(size=len(t)), 120, 900 + 200 * i) * np.exp(-t * 45), .35)
t = T(.7); save('fall', np.sin(2 * np.pi * 60 * t) * np.exp(-t * 12) + 1.2 * band(rng.normal(size=len(t)), 80, 700) * np.exp(-t * 10), .7)
t = T(2.2)                                       # war horn
f = 146 + 10 * np.clip(t * 5, 0, 1); ph = 2 * np.pi * np.cumsum(f) / R; x = sum(np.sin(ph * k + .3 * np.sin(2 * np.pi * 5 * t)) / k ** 1.1 for k in range(1, 9))
save('horn', x * np.clip(t * 8, 0, 1) * np.clip((2.2 - t) * 2.5, 0, 1), .55)
bpm = 96; beat = 60 / bpm; L = int(R * beat * 16); x = np.zeros(L + R)  # nagara drum loop
def drum(at, f0, g, d=9):
    t = T(.9); s = (np.sin(2 * np.pi * (f0 * t + 6 * (1 - np.exp(-t * 30)))) * np.exp(-t * d) + .25 * band(rng.normal(size=len(t)), 300, 3000) * np.exp(-t * 60)) * g; k = int(at * beat * R); x[k:k + len(s)] += s
for bar in range(4):
    b = bar * 4
    for o, f, g in ((0, 62, 1), (1.5, 62, .6), (2, 84, .7), (2.5, 84, .4), (3, 62, .8), (3.5, 110, .45), (3.75, 110, .4)): drum(b + o, f, g)
    if bar == 3:
        for k in range(8): drum(b + 2 + k * .25, 118, .25 + k * .04, 14)
x[:R] += x[L:]; save('drums', x[:L], .6)
# --- what a blow meets: flesh, armour, a helmet; and the knock that says it was your blow
for i in range(3):                               # a cut into something soft: a slap, then a wet tear
    t = T(.42); f = 130 - 14 * i; n = rng.normal(size=len(t))
    tear = band(n, 700, 3200 + 400 * i) * np.exp(-((t - .055) / .045) ** 2) * (1 + .7 * np.sin(2 * np.pi * (46 + 9 * i) * t))
    save(f'flesh{i}', 1.5 * np.sin(2 * np.pi * f * t * (1 - t * .9)) * np.exp(-t * 26) + 1.5 * band(n, 200, 1500) * np.exp(-t * 60) + 1.1 * tear, .85)
for i, b in enumerate((610, 740, 540)):          # on mail or plate: a dull clank with a body behind it
    t = T(.5); x = sum(a * np.sin(2 * np.pi * b * r * t + rng.random() * 6) * np.exp(-t * d) for r, a, d in ((1, 1, 26), (1.73, .8, 30), (2.62, .6, 36), (3.9, .5, 44), (5.6, .3, 55)))
    rattle = sum(np.roll(band(rng.normal(size=len(t)), 3000, 8000) * np.exp(-t * 120), int(R * d)) * g for d, g in ((0, 1.6), (.028, .7), (.055, .45), (.09, .3)))
    save(f'mail{i}', x + rattle + 1.6 * np.sin(2 * np.pi * 105 * t) * np.exp(-t * 28), .85)
for i, b in enumerate((880, 1010, 790)):         # a helmet rings
    t = T(.8); x = sum(a * np.sin(2 * np.pi * b * r * t + rng.random() * 6) * np.exp(-t * d) for r, a, d in ((1, 1, 6), (2.1, .7, 9), (2.9, .5, 13), (4.6, .4, 22)))
    save(f'helm{i}', x + 2 * band(rng.normal(size=len(t)), 1500, 6000) * np.exp(-t * 80) + 1.3 * np.sin(2 * np.pi * 140 * t) * np.exp(-t * 30), .8)
t = T(.16); save('mark0', np.sin(2 * np.pi * 330 * t) * np.exp(-t * 42) + .6 * np.sin(2 * np.pi * 165 * t) * np.exp(-t * 30) + .4 * band(rng.normal(size=len(t)), 1200, 4000) * np.exp(-t * 130), .7)
t = T(.5); save('mark1', np.sin(2 * np.pi * 98 * t) * np.exp(-t * 11) + .6 * np.sin(2 * np.pi * 196 * t) * np.exp(-t * 14) + .35 * np.sin(2 * np.pi * 392 * t) * np.exp(-t * 9), .7)
# --- powder: a flat crack with a boom under it, rolling away over the plain
def roll(x, t, far): return x + sum(np.roll(x, int(R * d)) * g * (np.arange(len(x)) > R * d) for d, g in ((.11, .22), (.23, .16), (.41, .10), (.66, .06))) * far
for i in range(3):
    t = T(1.5); n = rng.normal(size=len(t)); f = 78 - 8 * i
    save(f'shot{i}', roll(2.6 * band(n, 700, 7000) * np.exp(-t * 55) + 2.2 * band(n, 90, 900) * np.exp(-t * 17) + 1.5 * np.sin(2 * np.pi * f * t * (1 - t * .25)) * np.exp(-t * 15), t, 1.3), .9)
for i in range(2):
    t = T(2.6); n = rng.normal(size=len(t)); f = 46 - 6 * i
    save(f'cannon{i}', roll(2.0 * band(n, 300, 5000) * np.exp(-t * 26) + 2.6 * band(n, 40, 420) * np.exp(-t * 6.5) + 2.2 * np.sin(2 * np.pi * f * t * (1 - t * .15)) * np.exp(-t * 6), t, 1.6), .95)
t = T(.5); n = rng.normal(size=len(t)); save('fizz', band(n, 2500, 9000) * np.exp(-((t - .16) / .13) ** 2) + 1.2 * band(n, 900, 3000) * np.exp(-t * 120), .5)
for i in range(2):                               # the rod going home
    t = T(.35); save(f'ram{i}', band(rng.normal(size=len(t)), 900, 4200) * (np.exp(-((t - .08) / .05) ** 2) * .5 + np.exp(-np.maximum(t - .2, 0) * 90) * (t > .2)) + .8 * np.sin(2 * np.pi * (420 - 60 * i) * t) * np.exp(-np.maximum(t - .2, 0) * 60) * (t > .2), .35)
t = T(2.0); x = band(rng.normal(size=len(t) + R // 4), 900, 6500); k = np.linspace(0, 1, R // 4); y = x[:len(t)].copy(); y[:R // 4] = y[:R // 4] * k + x[len(t):] * (1 - k); save('rain', y, .22)
