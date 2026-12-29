"""The lit keys round the holotable's rim -> holotable_keys.jpg

    python3 -I tools/holotable_keys.py assets/models/holotable_11.jpg assets/ship/holotable_keys.jpg

In the model's own glow picture every key is a plain white shape. Here each is a
key: long ones cut into lit segments, a paler middle and a dark rim, most of them
a dull ice blue, a few amber, one or two red, some hardly lit.
"""
import sys
import numpy as np
from PIL import Image, ImageFilter
im = Image.open(sys.argv[1]).convert('RGB'); a = np.asarray(im, np.float32) / 255
S = 1024
white = np.asarray(im.convert('L').resize((S, S), Image.BOX)) > 128
rng = np.random.default_rng(12)
seen = np.zeros_like(white); paint = np.zeros((S, S, 3), np.float32)
ICE, PALE, AMBER, RED = (0.30, 0.50, 0.62), (0.42, 0.55, 0.60), (0.70, 0.45, 0.14), (0.62, 0.16, 0.10)
keys = 0
for y0, x0 in np.argwhere(white):
    if seen[y0, x0]:
        continue
    todo = [(y0, x0)]; seen[y0, x0] = True; body = []
    while todo:
        y, x = todo.pop(); body.append((y, x))
        for v, u in ((y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)):
            if 0 <= v < S and 0 <= u < S and white[v, u] and not seen[v, u]:
                seen[v, u] = True; todo.append((v, u))
    p = np.array(body, np.float32)
    if len(p) < 40:
        continue
    keys += 1
    c = p.mean(0); w, e = np.linalg.eigh(np.cov((p - c).T)); far = (p - c) @ e          # (along its short way, along its long way)
    lo, hi = far.min(0), far.max(0); size = hi - lo
    n = max(1, round(size[1] / (size[0] * 1.15))) if size[1] > size[0] * 2.3 else 1
    u = (far - lo) / size; seg = np.minimum((u[:, 1] * n).astype(int), n - 1)
    in_seg = np.abs(u[:, 1] * n - seg - 0.5) * 2; across = np.abs(u[:, 0] - 0.5) * 2
    lit = rng.integers(1, n + 1) if n > 1 else 1                                        # (a row of segments is a gauge)
    roll = rng.random(); col = np.array(AMBER if roll < 0.16 else RED if roll < 0.22 else PALE if roll < 0.45 else ICE)
    k = np.where(seg < lit, 1.0, 0.26) * (rng.uniform(0.75, 1.0) if n > 1 or rng.random() < 0.7 else 0.3)
    gap = np.where((in_seg > 1 - 0.13 * n / max(size[1] / size[0], 1)) & (n > 1), 0.08, 1.0)
    dome = 1.0 - 0.42 * np.maximum(across, in_seg) ** 3
    paint[p[:, 0].astype(int), p[:, 1].astype(int)] = col * (k * gap * dome)[:, None]
out = np.asarray(Image.fromarray((np.clip(paint, 0, 1) * 255).astype('uint8')).resize(im.size, Image.BICUBIC), np.float32) / 255
mask = np.asarray(Image.fromarray((white * 255).astype('uint8')).filter(ImageFilter.MaxFilter(5)).resize(im.size, Image.BILINEAR), np.float32)[..., None] / 255
grid = np.clip(a * 1.9, 0, 0.75)                                                       # (the charts between them keep their light)
Image.fromarray((np.clip(grid * (1 - mask) + out * mask, 0, 1) * 255).round().astype('uint8')).save(sys.argv[2], quality=92)
print(keys, 'keys')
