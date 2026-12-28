#!/usr/bin/env python3
"""Plates for a ship's hull, made from scratch: strips of plating, sub-plates,
hatches, vents, cable runs and rivets as a height map, then a tone sheet and a
normal sheet that tile. Usage: hull_plates.py OUTDIR [seed]"""
import sys, numpy as np
from PIL import Image, ImageFilter
N = 2048; M = 32.0; PX = N / M          # 32 metres across, 64 px a metre
rng = np.random.default_rng(int(sys.argv[2]) if len(sys.argv) > 2 else 7)
H = np.zeros((N, N), np.float32)        # height, in cm-ish units
T = np.zeros((N, N), np.float32)        # plate tone, -1..1
G = np.zeros((N, N), np.float32)        # gloss difference
def rect(a, x, y, w, h, v, add=True):
    xs = np.arange(int(x), int(x + w)) % N; ys = np.arange(int(y), int(y + h)) % N
    if len(xs) == 0 or len(ys) == 0: return
    ix = np.ix_(ys, xs)
    if add: a[ix] += v
    else: a[ix] = v
def frame(x, y, w, h, t, v):
    rect(H, x, y, w, t, v); rect(H, x, y + h - t, w, t, v); rect(H, x, y + t, t, h - 2 * t, v); rect(H, x + w - t, y + t, t, h - 2 * t, v)
def rivets(x, y, w, h, step=26, m=9, r=2.2):
    for px in np.arange(x + m, x + w - m + 1, step):
        for py in (y + m, y + h - m): dot(px, py, r)
    for py in np.arange(y + m + step, y + h - m - step / 2, step):
        for px in (x + m, x + w - m): dot(px, py, r)
def dot(cx, cy, r, v=0.35):
    R = int(r + 2); xs = np.arange(int(cx) - R, int(cx) + R + 1); ys = np.arange(int(cy) - R, int(cy) + R + 1)
    d = np.sqrt((xs[None, :] - cx) ** 2 + (ys[:, None] - cy) ** 2)
    H[np.ix_(ys % N, xs % N)] += v * np.clip(r - d + 0.5, 0, 1)
def plate(x, y, w, h, deep=0):
    tone = rng.normal(0, 0.42); rect(T, x, y, w, h, tone); rect(G, x, y, w, h, rng.normal(0, 0.5))
    rect(H, x, y, w, h, rng.choice([0, 0, 0.35, 0.6, -0.3]))
    frame(x, y, w, h, 2, -1.6 if deep == 0 else -1.0)
    k = rng.random(); mw, mh = w / PX, h / PX
    if deep < 2 and max(mw, mh) > 2.2 and k < 0.62:
        if mw >= mh:
            c = w * rng.uniform(0.3, 0.7); plate(x, y, c, h, deep + 1); plate(x + c, y, w - c, h, deep + 1)
        else:
            c = h * rng.uniform(0.3, 0.7); plate(x, y, w, c, deep + 1); plate(x, y + c, w, h - c, deep + 1)
        return
    if rng.random() < 0.3 and min(w, h) > 40: rivets(x, y, w, h)
    k = rng.random()
    if min(mw, mh) < 0.7: return
    if k < 0.16:                          # a vent: slats in a sunk frame
        a = min(w * 0.6, 1.8 * PX); b = min(h * 0.55, 0.9 * PX); ox = x + (w - a) * rng.uniform(0.2, 0.8); oy = y + (h - b) * rng.uniform(0.2, 0.8)
        rect(H, ox, oy, a, b, -1.8); rect(T, ox, oy, a, b, -0.9)
        for i in np.arange(oy + 4, oy + b - 5, 9): rect(H, ox + 3, i, a - 6, 4, 1.7); rect(T, ox + 3, i, a - 6, 4, 0.7)
    elif k < 0.34:                        # a hatch
        a = min(w * 0.5, 1.1 * PX); b = min(h * 0.6, 0.9 * PX); ox = x + (w - a) * rng.uniform(0.15, 0.85); oy = y + (h - b) * rng.uniform(0.15, 0.85)
        frame(ox, oy, a, b, 2, -1.7); rect(H, ox + 3, oy + 3, a - 6, b - 6, 0.5); rect(T, ox + 3, oy + 3, a - 6, b - 6, rng.normal(0, 0.5))
        rect(H, ox + a * 0.4, oy + b - 12, a * 0.2, 4, 0.9)
    elif k < 0.5:                         # small boxes standing proud
        for _ in range(rng.integers(2, 6)):
            a = rng.uniform(0.15, 0.7) * PX; b = rng.uniform(0.12, 0.4) * PX
            if a < w - 14 and b < h - 14:
                ox = x + 7 + (w - 14 - a) * rng.random(); oy = y + 7 + (h - 14 - b) * rng.random()
                rect(H, ox, oy, a, b, 1.5); rect(T, ox, oy, a, b, rng.normal(-0.15, 0.4))
    elif k < 0.6 and mw > 1.5:            # a cable run
        for i in range(rng.integers(2, 4)):
            oy = y + h * (0.35 + 0.12 * i); rect(H, x + 4, oy, w - 8, 3.5, 1.2); rect(T, x + 4, oy, w - 8, 3.5, -0.4)
# strips of plating run fore and aft (along u)
y = 0.0
while y < N - 1:
    h = min(rng.choice([0.9, 1.4, 2.0, 2.6, 3.4]) * PX, N - y)
    if N - y - h < 0.8 * PX: h = N - y
    x0 = rng.uniform(0, N); x = 0.0
    while x < N - 1:
        w = min(rng.uniform(1.6, 6.5) * PX, N - x)
        if N - x - w < 1.2 * PX: w = N - x
        plate(x0 + x, y, w, h); x += w
    if rng.random() < 0.35:               # a sunk channel between two strips
        rect(H, 0, y, N, 7, -2.4, True); rect(T, 0, y, N, 7, -0.8)
    y += h
def noise(octs, sx=1, sy=1, s=1):
    r = np.random.default_rng(s); out = np.zeros((N, N), np.float32); amp = 1.0
    for o in octs:
        a = r.random((max(2, o * sy), max(2, o * sx))).astype(np.float32)
        a = np.concatenate([a, a[:1]], 0); a = np.concatenate([a, a[:, :1]], 1)
        gy = np.linspace(0, a.shape[0] - 1, N, endpoint=False); gx = np.linspace(0, a.shape[1] - 1, N, endpoint=False)
        iy = gy.astype(int); ix = gx.astype(int); fy = (gy - iy)[:, None]; fx = (gx - ix)[None, :]
        fy = fy * fy * (3 - 2 * fy); fx = fx * fx * (3 - 2 * fx)
        v = (a[iy][:, ix] * (1 - fx) + a[iy][:, ix + 1] * fx) * (1 - fy) + (a[iy + 1][:, ix] * (1 - fx) + a[iy + 1][:, ix + 1] * fx) * fy
        out += (v - 0.5) * amp; amp *= 0.62
    return out / out.std()
def blur(a, r):
    p = int(r * 4); b = np.pad(a, p, mode='wrap')
    lo, hi = b.min(), b.max(); k = np.arange(-p, p + 1); g = np.exp(-k * k / (2 * r * r)); g /= g.sum()
    b = np.apply_along_axis(lambda m: np.convolve(m, g, 'same'), 0, b); b = np.apply_along_axis(lambda m: np.convolve(m, g, 'same'), 1, b)
    return b[p:-p, p:-p]
Hs = blur(H, 0.8)
cav = np.clip((Hs - blur(Hs, 7)) * 0.55, -1, 1)          # grooves dark, edges light
soot = noise([6, 13, 27, 60, 130], s=3); fine = noise([90, 200, 420], s=4)
streak = noise([5, 11, 24], sx=1, sy=18, s=5)            # drawn out fore and aft
tone = np.clip(0.5 + 0.13 * T + 0.014 * soot + 0.014 * fine + 0.022 * streak, 0, 1)
edge = np.clip(cav * 0.5 + 0.5, 0, 1)
wear = np.clip(0.5 + 0.09 * soot + 0.07 * fine + 0.16 * streak, 0, 1)
Image.fromarray((np.dstack([tone, edge, wear]) * 255).astype(np.uint8)).save(sys.argv[1] + '/hull_plates.png')
gx = (np.roll(Hs, -1, 1) - np.roll(Hs, 1, 1)); gy = (np.roll(Hs, -1, 0) - np.roll(Hs, 1, 0))
n = np.dstack([-gx * 0.55, gy * 0.55, np.ones_like(gx)]); n /= np.linalg.norm(n, axis=2, keepdims=True)
Image.fromarray(((n * 0.5 + 0.5) * 255).astype(np.uint8)).save(sys.argv[1] + '/hull_plates_n.png')
