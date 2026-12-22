#!/usr/bin/env python3
"""Makes the plating for ship models that came in plain colours (Recusant,
Lucrehulk, the Republic frigate, the CR120...): assets/space/hull_panels.jpg
(shade), hull_panels_n.jpg (normals) and hull_windows.jpg (lit windows).
All three tile. ShipSkin lays them over the model from three sides.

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
for gx in range(0, S, 256):
    for gy in range(0, S, 256):
        split(gx, gy, 256, 256, 6, plates)

shade = np.full((S, S), 0.86, np.float32)
height = np.zeros((S, S), np.float32)
win = np.zeros((S, S), np.float32)
for (x, y, w, h) in plates:
    s = 0.86 + rng.normal(0, 0.05)
    if rng.random() < 0.07:
        s -= 0.2                                  # a darker replacement plate
    z = rng.choice([0.0, 0.0, 0.35, 0.7])
    shade[y:y + h, x:x + w] = s
    height[y:y + h, x:x + w] = z
    # The seam round it.
    for a in (slice(y, y + 2), slice(y + h - 1, y + h)):
        shade[a, x:x + w] *= 0.62
        height[a, x:x + w] = -0.8
    for a in (slice(x, x + 2), slice(x + w - 1, x + w)):
        shade[y:y + h, a] *= 0.62
        height[y:y + h, a] = -0.8
    # Small machinery on some of them.
    if min(w, h) >= 32 and rng.random() < 0.3:
        for _ in range(rng.integers(2, 7)):
            gw, gh = rng.integers(4, 14, 2)
            px = x + rng.integers(4, max(5, w - gw - 4))
            py = y + rng.integers(4, max(5, h - gh - 4))
            shade[py:py + gh, px:px + gw] *= rng.uniform(0.7, 0.95)
            height[py:py + gh, px:px + gw] += rng.uniform(0.6, 1.4)
    # A deck of windows along some of the wide ones.
    if w >= 48 and h >= 24 and rng.random() < 0.34:
        rows = 1 if h < 48 else int(rng.integers(1, 3))
        for r in range(rows):
            py = y + int(h * (0.35 + 0.3 * r))
            for px in range(x + 6, x + w - 6, 6):
                if rng.random() < 0.6:
                    win[py:py + 2, px:px + 3] = rng.uniform(0.35, 1.0)

# Streaks and grime (tiling noise from the frequency domain).
f = np.fft.fftfreq(S)[:, None] ** 2 * 9 + np.fft.fftfreq(S)[None, :] ** 2
spec = np.fft.fft2(rng.normal(size=(S, S))) / (f + 1e-5) ** 0.75
spec[0, 0] = 0
grime = np.real(np.fft.ifft2(spec))
grime = (grime - grime.mean()) / grime.std()
shade *= 1.0 + 0.055 * np.clip(grime, -2.2, 2.2)

os.makedirs(OUT, exist_ok=True)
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
