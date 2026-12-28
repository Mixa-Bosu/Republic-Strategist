#!/usr/bin/env python3
"""Makes the plating for ship models that came in plain colours (Lucrehulk,
the command ship, the CR120, the dropship...): assets/space/hull_panels.jpg
(shade), hull_panels_n.jpg (normals) and hull_windows.jpg (lit windows).
All three tile. ShipSkin lays them over the model from three sides.

A hull reads as metal by its big plates being a shade apart, with thin joints:
a dark line round every plate is a brick wall.

    python3 tools/hull_panels.py
"""
import os
import numpy as np
from PIL import Image, ImageFilter

S = 1024
rng = np.random.default_rng(12)
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "space")


def split(x, y, w, h, depth, out):
    """Cut a rectangle into plates of uneven size."""
    if depth == 0 or (w < 40 and h < 40) or (depth < 4 and rng.random() < 0.18):
        out.append((x, y, w, h))
        return
    if w > h * rng.uniform(0.7, 1.5):
        c = int(w * rng.choice([0.25, 0.33, 0.5, 0.5, 0.66, 0.75]) / 8) * 8
        if c < 12 or w - c < 12:
            out.append((x, y, w, h))
            return
        split(x, y, c, h, depth - 1, out)
        split(x + c, y, w - c, h, depth - 1, out)
    else:
        c = int(h * rng.choice([0.25, 0.33, 0.5, 0.5, 0.66, 0.75]) / 8) * 8
        if c < 12 or h - c < 12:
            out.append((x, y, w, h))
            return
        split(x, y, w, c, depth - 1, out)
        split(x, y + c, w, h - c, depth - 1, out)


plates = []
# (cells of uneven width, each row begun somewhere else, so no line runs right
# across the sheet)
y = 0
for gh in (192, 320, 128, 256, 128):
    x = int(rng.integers(0, 16)) * 16
    left = S
    while left > 0:
        gw = min(left, int(rng.choice([192, 256, 320, 448])))
        if left - gw < 96:
            gw = left
        split(x, y, gw, gh, 6, plates)
        x += gw
        left -= gw
    y += gh

shade = np.full((S, S), 0.86, np.float32)
height = np.zeros((S, S), np.float32)
win = np.zeros((S, S), np.float32)


def at(y0, y1, x0, x1):
    """A piece of the sheet, over its edges and in again on the other side."""
    return np.ix_(np.arange(y0, y1) % S, np.arange(x0, x1) % S)


# Whole sections of the hull are a touch lighter or darker than the next.
for (x, y, w, h) in plates:
    s = 0.87 + rng.normal(0, 0.028)
    if rng.random() < 0.05:
        s -= 0.11                                 # a darker replacement plate
    z = rng.choice([0.0, 0.0, 0.0, 0.25, 0.5])
    a = at(y, y + h, x, x + w)
    shade[a] = s
    height[a] = z
    # The seam round it: a hair, with here and there an open joint.
    deep = 0.72 if rng.random() < 0.10 else rng.uniform(0.86, 0.94)
    for a in (at(y, y + 1, x, x + w), at(y, y + h, x, x + 1)):
        shade[a] *= deep
        height[a] = z - (0.8 if deep < 0.8 else 0.35)
    # Rivets or small hatches on some of them.
    if min(w, h) >= 40 and rng.random() < 0.30:
        for _ in range(rng.integers(2, 6)):
            gw, gh = rng.integers(3, 12, 2)
            px = x + rng.integers(4, max(5, w - gw - 4))
            py = y + rng.integers(4, max(5, h - gh - 4))
            a = at(py, py + gh, px, px + gw)
            shade[a] *= rng.uniform(0.78, 0.96)
            height[a] += rng.uniform(0.3, 0.9)
    # A deck of windows along some of the wide ones.
    if w >= 48 and h >= 24 and rng.random() < 0.26:
        rows = 1 if h < 48 else int(rng.integers(1, 3))
        for r in range(rows):
            py = y + int(h * (0.35 + 0.3 * r))
            for px in range(x + 6, x + w - 6, 6):
                if rng.random() < 0.6:
                    win[at(py, py + 2, px, px + 3)] = rng.uniform(0.35, 1.0)

# Streaks and grime (tiling noise from the frequency domain).
f = np.fft.fftfreq(S)[:, None] ** 2 * 9 + np.fft.fftfreq(S)[None, :] ** 2
spec = np.fft.fft2(rng.normal(size=(S, S))) / (f + 1e-5) ** 0.75
spec[0, 0] = 0
grime = np.real(np.fft.ifft2(spec))
grime = (grime - grime.mean()) / grime.std()
shade *= 1.0 + 0.05 * np.clip(grime, -2.2, 2.2)

os.makedirs(OUT, exist_ok=True)
for name in ("hull_panels.jpg", "hull_panels_n.jpg", "hull_windows.jpg"):
    if os.path.exists(os.path.join(OUT, name)):
        os.remove(os.path.join(OUT, name))        # (a new file, not a write into the old one)
im = Image.fromarray((np.clip(shade, 0, 1) * 255).astype(np.uint8), "L")
im.convert("RGB").save(os.path.join(OUT, "hull_panels.jpg"), quality=88)
gx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * 0.9
gy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * 0.9
n = np.dstack([-gx, gy, np.ones_like(gx)])
n /= np.linalg.norm(n, axis=2, keepdims=True)
Image.fromarray(((n * 0.5 + 0.5) * 255).astype(np.uint8)).save(os.path.join(OUT, "hull_panels_n.jpg"), quality=92)
w = np.dstack([win, win * 0.86, win * 0.62])
Image.fromarray((np.clip(w, 0, 1) * 255).astype(np.uint8)).save(os.path.join(OUT, "hull_windows.jpg"), quality=90)
print(len(plates), "plates")
