#!/usr/bin/env python3
"""Draws assets/ship/deck_paint.jpg: how a painted line on a deck has worn, to
be laid over and over. Red: where the paint has held. Green: boots and wheels
have greyed it. Blue: dirt in broad patches.

    python3 tools/deck_paint.py assets/ship/deck_paint.jpg
"""
import sys
import numpy as np
from PIL import Image
from worn import noise, blur

N = 1024
RNG = np.random.default_rng(77)


def streaks(n: int, long: float, lean: float) -> np.ndarray:
    """Scuffs that go off one side and come in on the other."""
    from PIL import ImageDraw
    im = Image.new("L", (N * 3, N * 3))
    d = ImageDraw.Draw(im)
    for _ in range(n):
        x, y = RNG.random(2) * N
        a, l = RNG.normal(lean, 0.5), RNG.random() ** 2 * long + 12
        v, w = int(RNG.integers(60, 230)), int(RNG.integers(1, 4))
        for i in range(3):
            for j in range(3):
                d.line([x + i * N, y + j * N, x + i * N + np.cos(a) * l, y + j * N + np.sin(a) * l], fill=v, width=w)
    return np.asarray(im.crop((N, N, N * 2, N * 2)), float) / 255


knocks = noise(RNG, N, N, 260, 2.4)
flakes = noise(RNG, N, N, 22, 1.4)
grit = noise(RNG, N, N, 5, 0.8)
gone = np.clip((flakes + 0.55 * (knocks - 0.5) + 0.10 * (grit - 0.5) - 0.86) / 0.05, 0, 1)
thin = 0.35 * np.clip((knocks - 0.55) * 2, 0, 1) * grit
held = (1 - gone) * (1 - thin) * (1 - 0.7 * streaks(260, 90, 0.4))
grey = np.clip(0.55 * noise(RNG, N, N, 120, 2.0) * noise(RNG, N, N, 30, 1.6) * 2 + 0.5 * blur(streaks(120, 260, 0.1), 2), 0, 1)
dirt = noise(RNG, N, N, 420, 2.6)
Image.fromarray((np.clip(np.dstack([held, grey, dirt]), 0, 1) * 255 + 0.5).astype(np.uint8)).save(sys.argv[1], quality=90)
