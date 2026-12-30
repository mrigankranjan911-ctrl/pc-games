"""Finds copied writing. python talwar/nyx/check_writing.py file.txt [more files]
Takes out names, then counts every line that's used more than once. A file passes when at least 95 in 100 phrases are used only once."""
import collections, os, re, sys
D = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'data')
names = set()
for f in ('companions', 'kin', 'lords', 'villages', 'cities', 'goods'):
    for l in open(os.path.join(D, f + '.txt'), encoding='utf-8'):
        if l[0] != '#':
            p = l.split('|')
            for x in p[:2] + ([p[6]] if f == 'villages' else []): names.update(w.lower() for w in re.split(r'[\s_]+', x) if len(w) > 2)
names -= {'the', 'and', 'old', 'salt', 'cloth', 'horses'}
plain = lambda s: ' '.join(w for w in re.findall(r"[a-z']+", re.sub(r'\[\w+\]', '', s.lower())) if w not in names)
bad = 0
for path in sys.argv[1:]:
    where = collections.defaultdict(list); at = ''
    for n, l in enumerate(open(path, encoding='utf-8'), 1):
        l = l.strip()
        if not l or l[0] == '#': continue
        if l[0] == '@': at = l[1:].strip(); continue
        parts = l[1:].split('|')[:2] if l[0] in ':>' else [p for p in l.split('|')[1:] if len(p.split()) > 3]
        for p in parts:
            k = plain(p)
            if len(k.split()) > 3: where[k].append(f'line {n} {at}')
    total = sum(map(len, where.values())); once = sum(len(v) == 1 for v in where.values()); share = 100 * once / max(1, total); ok = share >= 95; bad += not ok
    print(f"{'PASS' if ok else 'FAIL'} {path}: {share:.0f} in 100 phrases are used only once ({len(where)} different, {total} in all)")
    if not ok:
        for k, v in sorted(where.items(), key=lambda x: -len(x[1]))[:12]:
            if len(v) > 1: print(f'   {len(v)} times: "{k[:90]}"  first at {v[0]}, {v[1]}')
sys.exit(bad > 0)
