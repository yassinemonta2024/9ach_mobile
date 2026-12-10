"""Split the 9ach! logo bitmap into pixel-exact animation layers.

Usage: python tools/splash/split_logo.py tools/splash/source/nineach_logo.png assets/images/splash

Requires Pillow and numpy. Every pixel of a layer is copied unchanged from
the source; layers never overlap, so stacking them reproduces the logo.
The printed rects go into `_Layers` in lib/features/splash/brand_mark_animation.dart.
Glyph groups are tuned to the current logo (1254x1254); re-check them if the
artwork changes.
"""
import sys
from collections import deque

import numpy as np
from PIL import Image

src = np.array(Image.open(sys.argv[1]).convert('RGBA'))
out = sys.argv[2]
H, W = src.shape[:2]

# Ignore alpha<=1 haze scattered over the transparent canvas.
alpha = np.where(src[..., 3] > 1, src[..., 3], 0)
solid = alpha > 8

# 8-connected components of the solid shapes.
lab = np.zeros((H, W), np.int32)
comps = []
for y0, x0 in zip(*np.nonzero(solid)):
    if lab[y0, x0]:
        continue
    n = len(comps) + 1
    lab[y0, x0] = n
    q, pts = deque([(y0, x0)]), []
    while q:
        y, x = q.popleft()
        pts.append((y, x))
        for dy in (-1, 0, 1):
            for dx in (-1, 0, 1):
                yy, xx = y + dy, x + dx
                if 0 <= yy < H and 0 <= xx < W and solid[yy, xx] and not lab[yy, xx]:
                    lab[yy, xx] = n
                    q.append((yy, xx))
    ys, xs = zip(*pts)
    comps.append(dict(id=n, x0=min(xs), y0=min(ys), x1=max(xs), y1=max(ys), size=len(pts)))

big = sorted((c for c in comps if c['size'] > 5000), key=lambda c: c['x0'])
# Left to right: 9, a, c, h, "!" bar. The "!" dot is the large blob under the bar.
names = ['pin', 'a', 'c', 'h', 'excl']
assert len(big) == 5, [c['size'] for c in big]
owner = {c['id']: n for c, n in zip(big, names)}
bar = big[4]
for c in comps:
    if c['id'] in owner:
        continue
    if c['size'] > 1500 and c['x0'] >= bar['x0'] - 40 and c['y0'] > bar['y1']:
        owner[c['id']] = 'excl'  # the dot
tag_top = min(c['y0'] for c in comps if c['id'] not in owner and c['y0'] > big[1]['y1'])

order = ['pin', 'a', 'c', 'h', 'excl', 'tagline']
gid = {n: i + 1 for i, n in enumerate(order)}
group = np.zeros((H, W), np.int8)
for c in comps:
    name = owner.get(c['id'])
    if name is None:
        if c['y0'] >= tag_top - 2:
            name = 'tagline'
        else:  # specks inside a glyph's box belong to that glyph
            cx, cy = (c['x0'] + c['x1']) / 2, (c['y0'] + c['y1']) / 2
            name = next(owner[b['id']] for b in big
                        if b['x0'] - 4 <= cx <= b['x1'] + 4 and b['y0'] - 4 <= cy <= b['y1'] + 4)
    group[lab == c['id']] = gid[name]

# Faint anti-aliasing pixels join the nearest glyph.
grown = group.copy()
for _ in range(24):
    for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
        sh = np.roll(np.roll(grown, dy, 0), dx, 1)
        fill = (grown == 0) & (sh > 0)
        grown[fill] = sh[fill]
need = (alpha > 0) & (group == 0)
group[need] = grown[need]

ys, xs = np.nonzero(group > 0)
L, T = xs.min(), ys.min()
print(f'canvas: Size({xs.max() + 1 - L}, {ys.max() + 1 - T})')
for n in order:
    mask = group == gid[n]
    ys, xs = np.nonzero(mask)
    l, t, r, b = xs.min(), ys.min(), xs.max() + 1, ys.max() + 1
    layer = np.zeros_like(src)
    layer[mask] = src[mask]
    Image.fromarray(layer[t:b, l:r]).save(f'{out}/logo_{n}.png', optimize=True)
    print(f"  {n}: Rect.fromLTWH({l - L}, {t - T}, {r - l}, {b - t})")
