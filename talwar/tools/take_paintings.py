"""Puts Nyx's paintings into the game. python -I tools/take_paintings.py <her folder>
Her lords came shuffled and two peoples were swapped, so WHO says which picture goes with which lord."""
import sys, os
from PIL import Image
P = sys.argv[1] + '/'; A = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets')
face = lambda g, n: f'face_m_{g}_{n}'
WHO = {k: k for k in 'rohtaszam sylhet mayurbhanj katehr nagaur sirohi ghorpade jadhav rajauri mewat'.split()}
WHO.update(kolathiri='more', bundi='virji', kahlur='bundi', kishangarh='sial', hazara='idar', langah='sinsini', bishnupur='hazara', bundela='kolathiri', virji='kishangarh',
    darbhanga='bhushana', idar='bishnupur', koch='kartarpur', bhushana=face('bengal', 4), kharagpur=face('afghan', 6), kaul=face('north', 4), sinsini=face('north', 2), bhadawar=face('north', 1), patan=face('north', 6),
    kartarpur=face('forest', 2), sial=face('forest', 3), chandrapur=face('punjab', 5), baglan=face('deccan', 1), more=face('deccan', 3), keladi=face('south', 2), gingee=face('south', 4), manipur=face('turk', 1), mewat=face('afghan', 2))
SWAP = {'forest': 'punjab', 'punjab': 'forest'}
def put(src, dst, size=(480, 560), at=.5):
    p = next(P + src + e for e in ('.jpg', '.png') if os.path.exists(P + src + e)); i = Image.open(p).convert('RGB'); w, h = i.size
    m = 14; i = i.crop((m, m, w - m, h - m)); w, h = i.size; want = size[0] / size[1]
    if w / h > want: x = int((w - h * want) * at); i = i.crop((x, 0, x + int(h * want), h))
    else: i = i.crop((0, 0, w, int(w / want)))
    i.resize(size, Image.LANCZOS).save(f'{A}/{dst}.jpg', quality=84, optimize=True, progressive=True)
for k, v in WHO.items(): put(v, 'men/z_' + k)
left = {}
for s in 'mf':
    for g in 'north punjab afghan turk bengal forest deccan south habshi firangi'.split():
        for n in range(1, 7):
            f = f'face_{s}_{SWAP.get(g, g)}_{n}'
            if f not in WHO.values(): put(f, f'women/p_{g}_{n}_t' if s == 'f' else f'men/p_{g}_{n}'); left.setdefault(s, {}).setdefault(g, []).append(n)
for n, (src, at) in dict(village_plains=('village_plains', .5), village_desert=('village_desert', .5), village_hills=('village_hills', .5), camp_night=('street_kabul', .8), camp_snow=('wedding_hindu', .4),
        wedding_hindu=('camp_snow', .5), wedding_muslim=('coronation', .4), wedding_church=('street_lahore', .5), siege_wall=('siege_wall', .5)).items(): put(src, 'scenes/' + n, (720, 836), at)
print(left)
