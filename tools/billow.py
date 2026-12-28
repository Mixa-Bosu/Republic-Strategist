#!/usr/bin/env python3
"""Makes assets/fx/billow.png, the sheet the cutscenes' fire and smoke are cut
from (scripts/cine/cine_fire.gd): red = big round billows on top of each other,
like the top of a cauliflower, green and blue = two soft noises that stir it.
It tiles.

    python3 tools/billow.py
"""
import os
import numpy as np
from PIL import Image

S = 512
rng = np.random.default_rng(5)
yy, xx = np.mgrid[0:S, 0:S] / S


def cells(n):
    """How far every pixel is from the nearest of n x n scattered points."""
    best = np.full((S, S), 9.0)
    px = (np.arange(n)[None, :] + rng.random((n, n))) / n
    py = (np.arange(n)[:, None] + rng.random((n, n))) / n
    for x, y in zip(px.ravel(), py.ravel()):
        dx = np.abs(xx - x)
        dy = np.abs(yy - y)
        d = np.hypot(np.minimum(dx, 1 - dx), np.minimum(dy, 1 - dy)) * n
        best = np.minimum(best, d)
    return np.clip(best, 0, 1)


def soft(power, seed):
    r = np.random.default_rng(seed)
    f = np.hypot(np.fft.fftfreq(S)[:, None], np.fft.fftfreq(S)[None, :]) * S
    spec = np.fft.fft2(r.normal(size=(S, S))) / np.maximum(f, 1.0) ** power
    spec[f < 1.5] = 0
    n = np.real(np.fft.ifft2(spec))
    n = (n - n.mean()) / n.std()
    return np.clip(0.5 + n * 0.19, 0, 1)


b = np.zeros((S, S))
for n, k in [(5, 0.46), (11, 0.27), (23, 0.16), (47, 0.11)]:
    b += k * (1.0 - cells(n) ** 1.5)
b = (b - b.min()) / (b.max() - b.min())
out = np.dstack([b, soft(1.7, 1), soft(1.7, 2)])
Image.fromarray((out * 255).astype(np.uint8)).save(os.path.join(os.path.dirname(__file__), "..", "assets", "fx", "billow.png"))
print("mean", out.mean((0, 1)), "sd", out.std((0, 1)))
