"""Two calmer metals for the ship's rooms, beside the scuffed paint of ship_paint.py

    python3 -I tools/ship_metals.py assets/ship

steel_*: brushed steel for the galley, the brush going up and down the sheet
(ShipKit lays it on from three sides: that's along a counter and up a wall).
satin_*: a smooth painted plate with a few hair scratches, for big pieces close
to your face (doorways): the scuffed paint's patches look like marble there.
"""
import sys
import numpy as np
from PIL import Image
OUT = sys.argv[1].rstrip('/') + '/'
N = 1024
rng = np.random.default_rng(12)


def wrap(a, h, w):
    """noise a (small) blown up to N x N so that its edges meet"""
    t = np.tile(a, (3, 3)).astype(np.float32)
    im = np.asarray(Image.fromarray(t).resize((3 * w, 3 * h), Image.BICUBIC)); return im[h:2 * h, w:2 * w]


def noise(ny, nx): return wrap(rng.standard_normal((ny, nx)), N, N)


def lines(count, long, lean, sharp):
    """hair scratches: a stroke each, their ends fading"""
    a = np.zeros((N, N), np.float32)
    for _ in range(count):
        l = rng.uniform(*long); x, y = rng.uniform(0, N, 2); t = rng.normal(np.pi / 2, lean); bow = rng.normal(0, 0.0006)
        s = np.arange(0, l, 0.7); k = t + bow * s; px = (x + np.cumsum(np.cos(k)) * 0.7) % N; py = (y + np.cumsum(np.sin(k)) * 0.7) % N
        v = np.sin(np.pi * s / l) ** 0.7 * rng.uniform(0.25, 1.0) * sharp
        a[py.astype(int), px.astype(int)] = np.maximum(a[py.astype(int), px.astype(int)], v)
    return a


def normals(h, much):
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * much; gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * much
    n = np.dstack([-gx, gy, np.ones_like(h)]); return n / np.linalg.norm(n, axis=2, keepdims=True) * 0.5 + 0.5


def save(a, name):
    a = np.repeat(a[..., None], 3, 2) if a.ndim == 2 else a
    Image.fromarray((np.clip(a, 0, 1) * 255).round().astype('uint8')).save(OUT + name, quality=91)


# --- brushed steel: streaks of every length, wiped with a cloth
brush = 0.5 * noise(6, 1024) + 0.35 * noise(20, 512) + 0.3 * noise(3, 256) + 0.18 * noise(64, 1024)
wipe = 0.6 * noise(7, 6) + 0.4 * noise(17, 13)
hair = lines(130, (30, 260), 0.10, 1.0) + lines(26, (40, 160), 0.9, 0.7)
save(0.86 + 0.028 * brush + 0.012 * wipe + 0.05 * hair, 'steel_albedo.jpg')
save(0.60 + 0.045 * brush + 0.075 * wipe - 0.10 * hair, 'steel_rough.jpg')
save(normals(brush * 0.7 + 1.2 * hair, 0.085), 'steel_normal.jpg')
# --- satin paint: the grain of a sprayed coat, a few hairs, hands and boots have been here
grain = 0.6 * noise(512, 512) + 0.4 * noise(256, 256)
cloud = 0.6 * noise(5, 5) + 0.4 * noise(12, 11)
hair = lines(46, (20, 180), 1.1, 1.0)
save(0.82 + 0.012 * grain + 0.016 * cloud + 0.10 * hair, 'satin_albedo.jpg')
save(0.62 + 0.02 * grain + 0.04 * cloud - 0.14 * hair, 'satin_rough.jpg')
save(normals(grain * 0.6 - 1.6 * hair, 0.10), 'satin_normal.jpg')
