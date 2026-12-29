"""The tables in the mess hall: their tops, and the cloth on the one they play cards at.

    python3 -I tools/mess_table.py assets/ship

mess_top*: worn steel, 1 x 0.5 m to a tile. mess_wear: what's on it of years
of trays and wiping, once over the whole top.
card_cloth*: grey wool, 16 cm to a tile. card_wear: its hem, its folds and where
it has faded, once over the whole cloth. mug_ring: what a mug leaves behind.
(The two wears are black that gets denser where it's darker: a material's detail
layer flattens the bumps under it by as much as its picture is opaque.)
"""
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
OUT = sys.argv[1].rstrip('/') + '/'
rng = np.random.default_rng(31)


def noise(ny, nx, h, w):
    """noise of ny x nx lumps, h x w pixels big, its edges meeting"""
    t = np.tile(rng.standard_normal((ny, nx)), (3, 3)).astype(np.float32)
    im = np.asarray(Image.fromarray(t).resize((3 * w, 3 * h), Image.BICUBIC))
    return im[h:2 * h, w:2 * w]


def strokes(n, count, long, lean, wide=1.0, bow=0.002, round_=None):
    """scratches on an n x n tile, drawn four times as fine; their ends fade"""
    a = np.zeros((n, n), np.float32)
    for _ in range(count):
        l = rng.uniform(*long); x, y = rng.uniform(0, n, 2); k = rng.uniform(0, np.pi) if lean is None else rng.normal(lean[0], lean[1])
        b = rng.normal(0, bow); s = np.arange(0, l, 0.35); d = k + b * s
        px = x + np.cumsum(np.cos(d)) * 0.35; py = y + np.cumsum(np.sin(d)) * 0.35
        v = np.sin(np.pi * s / l) ** 0.5 * rng.uniform(0.2, 1.0) ** 1.6
        for off in np.arange(-(wide - 1) / 2, wide / 2 + 0.01, 0.5):
            qx = px - np.sin(d) * off; qy = py + np.cos(d) * off
            fx = np.floor(qx).astype(int); fy = np.floor(qy).astype(int); ux = qx - fx; uy = qy - fy
            for ix, iy, w in ((0, 0, (1 - ux) * (1 - uy)), (1, 0, ux * (1 - uy)), (0, 1, (1 - ux) * uy), (1, 1, ux * uy)):
                np.maximum.at(a, ((fy + iy) % n, (fx + ix) % n), v * w)
    return a


def normals(h, much):
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * much; gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * much
    n = np.dstack([-gx, gy, np.ones_like(h)])
    return n / np.linalg.norm(n, axis=2, keepdims=True) * 0.5 + 0.5


def save(a, name, q=90):
    a = np.repeat(a[..., None], 3, 2) if a.ndim == 2 else a
    Image.fromarray((np.clip(a, 0, 1) * 255).round().astype('uint8')).save(OUT + name, quality=q)


def darker(a, name):
    """a: 1 leaves what's under it as it is, 0 is black"""
    k = ((1 - np.clip(a, 0, 1)) * 255).round().astype('uint8')
    Image.fromarray(np.dstack([np.zeros_like(k), k]), 'LA').save(OUT + name, optimize=True)


# --- brushed steel, its grain along the table (x), scratched every way since. 1 x 0.5 m.
N = 1024


def grain(*runs):
    """streaks: (how many across, how many along, how strong), their edges meeting"""
    return sum(k * noise(ny, nx, N, N) for ny, nx, k in runs)


def rough(a, many):
    """a stroke's strength, broken up"""
    return a * np.clip(0.75 + 0.5 * noise(many, many, N, N), 0.2, 1.3)


fine = grain((1024, 12, 0.6), (512, 16, 0.7), (256, 9, 0.45), (120, 6, 0.16), (30, 3, 0.10))
fine /= fine.std()
brush = strokes(N, 900, (60, 520), (0.0, 0.004), 1.0, 0.0) - strokes(N, 700, (60, 520), (0.0, 0.004), 1.0, 0.0)
hair = rough(strokes(N, 130, (50, 330), None, 1.0, 0.0007), 40)
cuts = rough(strokes(N, 26, (40, 340), None, 2.4, 0.0005), 60)
dents = strokes(N, 60, (4, 14), None, 3.0, 0.02)
cloud = 0.6 * noise(3, 3, N, N) + 0.4 * noise(8, 7, N, N)
save(0.70 + 0.013 * fine + 0.018 * brush + 0.09 * hair + 0.20 * cuts - 0.14 * dents, 'mess_top.jpg', 92)
save(0.62 + 0.035 * fine + 0.02 * cloud - 0.05 * brush + 0.10 * hair + 0.14 * cuts, 'mess_top_r.jpg')
save(normals(0.55 * fine + 0.6 * brush - 0.9 * hair - 2.4 * cuts - 2.0 * dents, 0.10), 'mess_top_n.jpg', 92)

# --- the whole top, 2.93 x 1.02 m: what trays have done to it where they sit, and a dull rim
W, H = 2048, 712
y, x = np.mgrid[0:H, 0:W].astype(np.float32); u = x / W; v = y / H
wear = 0.87 + 0.004 * noise(4, 11, H, W) + 0.003 * noise(9, 26, H, W)
worn = np.zeros((H, W), np.float32)
for side in (0.13, 0.87):
    for seat in (0.5 - 0.86 / 2.93, 0.5, 0.5 + 0.86 / 2.93):
        worn += np.exp(-((u - seat) / 0.085) ** 2 - ((v - side) / 0.15) ** 2)
wear += 0.012 * worn
edge = np.minimum(np.minimum(x, W - 1 - x), np.minimum(y, H - 1 - y)) / W * 2.93
wear -= 0.13 * np.exp(-edge / 0.007) + 0.02 * np.exp(-edge / 0.03)
light = Image.new('L', (2 * W, 2 * H), 0); dark = Image.new('L', (2 * W, 2 * H), 0)
to = [ImageDraw.Draw(light), ImageDraw.Draw(dark)]
for k in range(620):
    # (most of them where the trays go, in and out and a little round)
    if k % 4:
        cx = W * 2 * (0.5 + rng.integers(-1, 2) * 0.86 / 2.93 + rng.normal(0, 0.045)); cy = 2 * H * (0.13 + 0.74 * rng.integers(0, 2) + rng.normal(0, 0.09)); a = np.pi / 2 + rng.normal(0, 0.7)
    else:
        cx, cy, a = rng.uniform(0, 2 * W), rng.uniform(0, 2 * H), rng.uniform(0, np.pi)
    l = rng.uniform(30, 300); bend = rng.normal(0, 0.0006); s = np.linspace(-l / 2, l / 2, 24)
    line = [(cx + d * np.cos(a + bend * d), cy + d * np.sin(a + bend * d)) for d in s]
    to[int(rng.random() < 0.3)].line(line, fill=int(rng.uniform(40, 255)), width=int(rng.choice([2, 2, 3, 4])), joint='curve')
light, dark = (np.asarray(i.resize((W, H), Image.BOX), np.float32) / 255 for i in (light, dark))
wear += 0.10 * light - 0.09 * dark
darker(wear, 'mess_wear.png')

# --- wool: a twill, its threads thick and thin, with a nap over it
rng = np.random.default_rng(32)
N = 512
yy, xx = np.mgrid[0:N, 0:N].astype(np.float32)
bend = 1.3 * noise(8, 8, N, N) + 0.8 * noise(25, 25, N, N)
twill = np.sin(2 * np.pi * (xx + yy + bend) * 64 / N)
cross = np.sin(2 * np.pi * (xx - yy) * 128 / N + 1.5 * noise(30, 30, N, N))
nap = 0.55 * noise(256, 256, N, N) + 0.45 * noise(120, 120, N, N)
fluff = strokes(N, 900, (6, 26), None, 1.0, 0.09)
h = 0.55 * twill + 0.20 * cross * (twill > -0.2) + 0.40 * nap
base = 0.60 + 0.085 * twill + 0.035 * cross + 0.055 * nap + 0.10 * fluff + 0.02 * noise(5, 5, N, N)
save(base, 'card_cloth.jpg', 92)
save(normals(h + 0.8 * fluff, 0.42), 'card_cloth_n.jpg', 92)

# --- the whole cloth, 1.66 x 0.62 m
W, H = 1660, 620
y, x = np.mgrid[0:H, 0:W].astype(np.float32)
m = 0.86 + 0.022 * noise(3, 8, H, W) + 0.022 * noise(8, 21, H, W) + 0.014 * noise(40, 107, H, W)
m += 0.07 * np.exp(-((x - W / 2) / 330) ** 2 - ((y - 330) / 170) ** 2)
# (it was folded in four, and once along)
for at in (W * 0.25, W * 0.5, W * 0.75):
    k = x - at + 1.5 * noise(6, 1, H, W); m += 0.050 * np.exp(-(k / 2.2) ** 2) - 0.045 * np.exp(-((k - 6) / 5) ** 2)
k = y - H * 0.5 + 1.5 * noise(1, 14, H, W); m += 0.040 * np.exp(-(k / 2.2) ** 2) - 0.035 * np.exp(-((k - 6) / 5) ** 2)
edge = np.minimum(np.minimum(x, W - 1 - x), np.minimum(y, H - 1 - y))
hem = 14.0
m -= 0.16 * np.exp(-((edge - hem) / 1.6) ** 2) + 0.05 * (edge < hem)
im = Image.fromarray((np.clip(m, 0, 1) * 255).astype('uint8')); d = ImageDraw.Draw(im)
seam = hem - 5
for a, b, n in (((seam, seam), (W - seam, seam), 128), ((seam, H - seam), (W - seam, H - seam), 128), ((seam, seam), (seam, H - seam), 47), ((W - seam, seam), (W - seam, H - seam), 47)):
    for i in range(n):
        p = [(a[0] + (b[0] - a[0]) * (i + f) / n, a[1] + (b[1] - a[1]) * (i + f) / n) for f in (0.12, 0.72)]
        d.line([p[0], p[1]], fill=255, width=2)
darker(np.asarray(im.filter(ImageFilter.GaussianBlur(0.45)), np.float32) / 255, 'card_wear.png')

# --- a mug's ring: thicker where it ran, broken where it was wiped
N = 512
y, x = np.mgrid[0:N, 0:N].astype(np.float32); x = (x - N / 2 + 0.5) / N * 2; y = (y - N / 2 + 0.5) / N * 2
r = np.hypot(x, y); a = np.arctan2(y, x)
lump = 0.5 + 0.5 * np.sin(a * 2 + 0.7) * np.sin(a * 3 + 2.0)
wide = 0.020 + 0.035 * lump
ring = np.exp(-((r - 0.80) / wide) ** 2) * (0.35 + 0.65 * lump) + 0.10 * (r < 0.80) + 0.55 * np.exp(-((r - 0.80 - wide) / 0.006) ** 2) * lump
ring *= np.clip(0.75 + 0.45 * noise(9, 9, N, N), 0.15, 1.0) * (r < 0.97)
out = np.dstack([np.full((N, N), 58.0), np.full((N, N), 44.0), np.full((N, N), 30.0), np.clip(ring, 0, 1) * 205]).astype('uint8')
Image.fromarray(out, 'RGBA').save(OUT + 'mug_ring.png', optimize=True)
