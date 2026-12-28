#!/usr/bin/env python3
"""Paint on a warship's plates, years old: soft stains, grime that has run down
it, long thin scratches, scuffs where things were dragged past, small chips down
to the metal. One sheet that tiles, for the PAINTED shader of LiveSet:
  R, G = how the surface leans (a normal map's x and y),
  B    = how light the paint is there (0.5 = as it was sprayed),
  A    = where it is gone (scratches and chips).
Usage: worn_metal.py OUT.png [seed]"""
import sys, numpy as np
from PIL import Image, ImageDraw, ImageFilter
N = 1024
rng = np.random.default_rng(int(sys.argv[2]) if len(sys.argv) > 2 else 5)

def noise(octs, sx=1, sy=1, fall=0.6):
    """Soft noise that tiles; sx, sy: how much finer it is across and down."""
    out = np.zeros((N, N), np.float32); amp = 1.0
    for o in octs:
        a = rng.random((max(2, o * sy), max(2, o * sx))).astype(np.float32)
        a = np.concatenate([a, a[:1]], 0); a = np.concatenate([a, a[:, :1]], 1)
        gy = np.arange(N) * (a.shape[0] - 1) / N; gx = np.arange(N) * (a.shape[1] - 1) / N
        iy = gy.astype(int); ix = gx.astype(int); fy = (gy - iy)[:, None]; fx = (gx - ix)[None, :]
        fy = fy * fy * (3 - 2 * fy); fx = fx * fx * (3 - 2 * fx)
        v = (a[iy][:, ix] * (1 - fx) + a[iy][:, ix + 1] * fx) * (1 - fy) + (a[iy + 1][:, ix] * (1 - fx) + a[iy + 1][:, ix + 1] * fx) * fy
        out += (v - 0.5) * amp; amp *= fall
    return out / out.std()

def blur(a, r):
    fx = np.fft.rfftfreq(N)[None, :]; fy = np.fft.fftfreq(N)[:, None]
    return np.fft.irfft2(np.fft.rfft2(a) * np.exp(-2 * (np.pi * r) ** 2 * (fx * fx + fy * fy)), (N, N)).astype(np.float32)

def sheet(draw_it):
    """What draw_it draws, at twice the size and wrapped round the edges."""
    B = N * 2; im = Image.new('L', (B * 3, B * 3), 0); draw_it(ImageDraw.Draw(im), B)
    a = np.asarray(im, np.float32).reshape(3, B, 3, B).max((0, 2))
    return np.asarray(Image.fromarray(a.astype(np.uint8)).resize((N, N), Image.BOX), np.float32) / 255.0

def bow(x, y, long, ang, bend, n=14):
    t = np.linspace(-0.5, 0.5, n); a = np.radians(ang)
    px, py = t * long, bend * (t * t * 4 - 1) * long
    return [(x + u * np.cos(a) - v * np.sin(a), y + u * np.sin(a) + v * np.cos(a)) for u, v in zip(px, py)]

def scratches(d, B):
    for _ in range(64):                    # single ones, most of them flat along the wall
        ang = rng.normal(0, 16) if rng.random() < 0.72 else rng.uniform(-90, 90)
        d.line(bow(B + rng.random() * B, B + rng.random() * B, 60 * np.exp(rng.normal(0.9, 0.7)), ang, rng.normal(0, 0.03)),
               fill=int(rng.uniform(90, 235)), width=int(rng.choice([2, 3, 3, 4, 6])))
    for _ in range(13):                     # scuffs: a corner of something, a few lines side by side
        x, y, ang, l = B + rng.random() * B, B + rng.random() * B, rng.normal(0, 24), rng.uniform(110, 330)
        for _ in range(rng.integers(4, 10)):
            o = rng.normal(0, 13, 2)
            d.line(bow(x + o[0] * 2.4, y + o[1], l * rng.uniform(0.35, 1.0), ang + rng.normal(0, 1.4), 0.015), fill=int(rng.uniform(70, 200)), width=int(rng.choice([2, 2, 3, 4])))

def chips(d, B):
    for _ in range(34):                    # they come in small crowds
        x, y, much = B + rng.random() * B, B + rng.random() * B, rng.uniform(4, 34)
        for _ in range(rng.integers(1, 9)):
            cx, cy = x + rng.normal(0, much), y + rng.normal(0, much * 0.7); r = 2.3 * np.exp(rng.normal(0.5, 0.55)); k = rng.integers(5, 9)
            a = np.sort(rng.random(k) * 2 * np.pi); q = r * rng.uniform(0.55, 1.3, k)
            d.polygon([(cx + u * np.cos(v) * 1.3, cy + u * np.sin(v)) for u, v in zip(q, a)], fill=int(rng.uniform(170, 255)))

def flakes():
    """Where something hit it: a hand's breadth of paint gone in ragged flakes,
    with crumbs of it round about. Few, and large enough to see across a room."""
    much = np.zeros((N, N), np.float32); yy, xx = np.mgrid[0:N, 0:N]
    for _ in range(11):
        x, y, r = rng.random() * N, rng.random() * N, np.exp(rng.uniform(2.3, 3.8))
        dx = (xx - x + N / 2) % N - N / 2; dy = (yy - y + N / 2) % N - N / 2
        much = np.maximum(much, np.exp(-(dx * dx / 4.5 + dy * dy) / (r * r)) * rng.uniform(0.75, 1.0))
    return np.clip((noise([24, 60, 130, 260], sy=2, fall=0.9) + much * 3.4 - 3.3) * 2.4, 0, 1)

def smears(d, B):
    """Broad faint marks: a boot, a crate, a shoulder that has gone along it for years."""
    for _ in range(30):
        x, y, ang, l, w = B + rng.random() * B, B + rng.random() * B, rng.normal(0, 14), rng.uniform(120, 620), int(np.exp(rng.uniform(2.2, 4.0)))
        for i in range(-w // 2, w // 2, 3):
            if rng.random() < 0.6:
                d.line(bow(x + rng.normal(0, 40), y + i, l * rng.uniform(0.4, 1.0), ang, 0.01), fill=int(rng.uniform(40, 190)), width=int(rng.choice([2, 3, 5])))

def runs():
    """Grime that has run down: it starts sharp and thins out below."""
    a = np.zeros((N, N), np.float32); xs = np.arange(N)
    for _ in range(54):
        x, y, long, wide = rng.random() * N, int(rng.random() * N), int(rng.uniform(60, 420)), rng.uniform(1.4, 7.0)
        t = np.linspace(0, 1, long); way = x + np.cumsum(rng.normal(0, 0.05, long)); much = rng.uniform(0.25, 1.0) * (1 - t) ** 1.4 * np.clip(t * 5, 0, 1) ** 1.5
        dx = (xs[None, :] - way[:, None] + N / 2) % N - N / 2
        a[(y + np.arange(long)) % N] += much[:, None] * np.exp(-(dx / (wide * (0.6 + 0.8 * t[:, None]))) ** 2)
    return np.clip(a, 0, 1.4)

s = np.clip(sheet(scratches) * np.clip(0.75 + 0.4 * noise([6, 14, 40]), 0.1, 1), 0, 1)
c = np.maximum(sheet(chips), flakes())
stain = noise([3, 5, 9, 18, 37]); cloud = noise([9, 19, 40, 83]); run = runs(); rub = blur(s, 14); rub /= rub.max(); dark = blur(sheet(smears), 0.9); pale = blur(sheet(smears), 1.1)
fine = noise([170, 340], fall=0.8)
light = 0.5 + 0.034 * stain + 0.016 * cloud - 0.13 * run + 0.035 * rub - 0.13 * dark + 0.10 * pale + 0.005 * fine - 0.05 * np.clip(blur(c, 5) * 3, 0, 1)
gone = np.clip(np.maximum(s, c), 0, 1)
# Sprayed paint is never quite flat, a plate that is leant on gets dents, and an
# edge of paint stands up round what is gone.
H = 0.5 * noise([60, 130]) * 0.35 + blur(noise([7, 15]), 6) * 1.6 - 1.5 * blur(gone, 0.8)
gx = (np.roll(H, -1, 1) - np.roll(H, 1, 1)) * 0.30; gy = (np.roll(H, -1, 0) - np.roll(H, 1, 0)) * 0.30
z = 1.0 / np.sqrt(1 + gx * gx + gy * gy)
out = np.dstack([-gx * z * 0.5 + 0.5, gy * z * 0.5 + 0.5, light + 0.5 - light.mean(), gone])
Image.fromarray((np.clip(out, 0, 1) * 255 + 0.5).astype(np.uint8), 'RGBA').save(sys.argv[1], optimize=True)
