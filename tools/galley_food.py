"""What's in the mess hall's pans: stew, beans and rice -> food_*.jpg

    python3 -I tools/galley_food.py assets/ship

Each picture is heaped up out of single pieces (a bean, a lump of meat, a slice
of carrot): the highest one shows, and the relief for its shine comes along
(food_*_n.jpg). The edges meet, so a pan of any size can be filled.
"""
import sys
import numpy as np
from PIL import Image
OUT = sys.argv[1].rstrip('/') + '/'
N = 512
Y, X = np.mgrid[0:N, 0:N].astype(np.float32)


def noise(cell, rng):
    k = N // cell; t = np.tile(rng.standard_normal((k, k)), (3, 3)).astype(np.float32)
    return np.asarray(Image.fromarray(t).resize((3 * N, 3 * N), Image.BICUBIC))[N:2 * N, N:2 * N]


def heap(h, col, count, size, lean, flat, colours, rng, base, spread=0.12, rough=0.0):
    """count pieces laid on: size (pixels), lean = how much longer than wide, flat 0..1 (a slice has an edge)"""
    for _ in range(count):
        r = rng.uniform(*size); a = rng.uniform(0, np.pi); k = rng.uniform(*lean); x, y = rng.uniform(0, N, 2); lift = rng.uniform(*base)
        R = int(r * k * 1.3) + 2; ix = (np.arange(int(x) - R, int(x) + R)) % N; iy = (np.arange(int(y) - R, int(y) + R)) % N
        gy, gx = np.mgrid[int(y) - R:int(y) + R, int(x) - R:int(x) + R].astype(np.float32); gx -= x; gy -= y
        u = (gx * np.cos(a) + gy * np.sin(a)) / (r * k); v = (-gx * np.sin(a) + gy * np.cos(a)) / r
        if rough: t = np.arctan2(v, u); w = 1 + rough * (np.sin(t * 3 + a * 5) * 0.6 + np.sin(t * 5 + a * 9) * 0.4); u, v = u / w, v / w
        d = u * u + v * v; dome = np.sqrt(np.clip(1 - d, 0, 1)); z = lift + r * (np.minimum(dome * (1 + flat), 1.0) if flat else dome) * 0.8
        at = np.ix_(iy, ix); m = (d < 1) & (z > h[at])
        c = np.array(colours[rng.integers(len(colours))]) * (1 + rng.normal(0, spread)); tilt = 1 + 0.10 * v
        h[at] = np.where(m, z, h[at]); s = np.clip(0.62 + 0.42 * dome, 0, 1) * tilt
        for i in range(3): p = col[..., i]; p[at] = np.where(m, c[i] * s, p[at])


def finish(name, h, col, relief):
    # the hollows between them are dark
    im = Image.fromarray(np.tile(h, (3, 3)).astype(np.float32)); near = np.asarray(im.resize((3 * N // 16, 3 * N // 16), Image.BOX).resize((3 * N, 3 * N), Image.BICUBIC))[N:2 * N, N:2 * N]
    col = col * np.clip(1 - 0.045 * np.maximum(near - h, 0), 0.35, 1)[..., None]
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * relief; gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * relief
    n = np.dstack([-gx, gy, np.ones_like(h)]); n /= np.linalg.norm(n, axis=2, keepdims=True)
    Image.fromarray((np.clip(col, 0, 1) * 255).round().astype('uint8')).save(OUT + 'food_%s.jpg' % name, quality=91)
    Image.fromarray(((n * 0.5 + 0.5) * 255).round().astype('uint8')).save(OUT + 'food_%s_n.jpg' % name, quality=91)


# --- the stew: a thick brown gravy with things in it, most of them half under (40 cm of it)
rng = np.random.default_rng(4)
h = 7.0 + 1.6 * noise(64, rng) + 0.9 * noise(32, rng); sheen = noise(64, rng) + 0.5 * noise(16, rng)
col = np.stack([(0.40, 0.19, 0.085)[i] * (1 + 0.10 * sheen) for i in range(3)], -1); gravy = h.copy()
meat, carrot, tuber, green = [(0.33, 0.17, 0.10), (0.40, 0.22, 0.13), (0.28, 0.14, 0.085)], [(0.80, 0.36, 0.09), (0.74, 0.31, 0.07)], [(0.78, 0.60, 0.33), (0.72, 0.53, 0.27)], [(0.33, 0.42, 0.13)]
heap(h, col, 150, (13, 24), (1.0, 1.5), 0.25, meat, rng, (-14, -3), rough=0.13)
heap(h, col, 60, (11, 17), (1.0, 1.15), 0.7, carrot, rng, (-9, -2), rough=0.03)
heap(h, col, 70, (13, 21), (1.0, 1.35), 0.35, tuber, rng, (-13, -3), rough=0.10)
heap(h, col, 70, (5, 7), (1.0, 1.1), 0.0, green, rng, (2, 6))
# (gravy over all of it, thinner on what stands out)
k = np.clip(1.0 - (h - gravy) / 7.0, 0.22, 1)[..., None]; g = np.stack([(0.40, 0.19, 0.085)[i] * (1 + 0.10 * sheen) for i in range(3)], -1); col = col * (1 - 0.55 * k) + g * 0.55 * k
finish('stew', h, col, 0.20)
# --- beans in their sauce
rng = np.random.default_rng(8); h = 3.0 + noise(32, rng); col = np.stack([np.full((N, N), c) for c in (0.16, 0.20, 0.06)], -1)
heap(h, col, 900, (9, 12), (1.3, 1.7), 0.0, [(0.40, 0.47, 0.15), (0.45, 0.50, 0.18), (0.36, 0.42, 0.13), (0.50, 0.50, 0.21)], rng, (0, 13), 0.09)
finish('beans', h, col, 0.22)
# --- rice, yellow
rng = np.random.default_rng(9); h = 2.0 + noise(32, rng); col = np.stack([np.full((N, N), c) for c in (0.42, 0.27, 0.08)], -1)
heap(h, col, 4200, (3.4, 4.4), (2.3, 3.0), 0.0, [(0.86, 0.66, 0.26), (0.90, 0.72, 0.33), (0.80, 0.58, 0.20), (0.92, 0.78, 0.44)], rng, (0, 11), 0.06)
heap(h, col, 40, (6, 8), (1.0, 1.1), 0.0, [(0.42, 0.50, 0.16), (0.76, 0.34, 0.10)], rng, (9, 12))
finish('rice', h, col, 0.30)
