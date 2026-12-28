#!/usr/bin/env python3
"""The Venator's sheets have a mustard brown painted into every gap between her
plates; with the light on her side trench it looked like rust or cardboard.
This turns that brown, and nothing else (her red and the bright yellow of the
emblem on her deck stay), into the dark blue-grey of the
machinery that lies in there.

    python3 tools/venator_trench.py assets/models
"""
import os
import sys
import numpy as np
from PIL import Image

there = sys.argv[1]
for k in (0, 4, 8, 12, 16, 20, 24, 28, 32, 36, 40):
    f = os.path.join(there, "venator_%d.jpg" % k)
    if not os.path.exists(f):
        continue
    a = np.asarray(Image.open(f).convert("RGB")).astype(np.float32) / 255
    hi, lo = a.max(2), a.min(2)
    c = np.maximum(hi - lo, 1e-4)
    # hue: red is 0, orange 30, yellow 60 degrees
    hue = np.where(hi == a[..., 0], 60 * ((a[..., 1] - a[..., 2]) / c), 180)
    k_ = np.clip((hue - 20) / 6, 0, 1) * np.clip((66 - hue) / 8, 0, 1) * np.clip((c / np.maximum(hi, 0.02) - 0.14) / 0.18, 0, 1) * np.clip((0.66 - hi) / 0.1, 0, 1)
    if k_.mean() < 0.002:
        print(f, "has none")
        continue
    grey = (a @ np.array([0.30, 0.59, 0.11], np.float32))[..., None] * np.array([0.72, 0.84, 1.02], np.float32)
    out = a * (1 - k_[..., None]) + grey * k_[..., None]
    Image.fromarray((np.clip(out, 0, 1) * 255 + 0.5).astype(np.uint8)).save(f + ".new", "JPEG", quality=95, subsampling=0)
    os.replace(f + ".new", f)          # (a new file, not a write into the old one)
    print(f, "%.0f%% was brown" % (k_.mean() * 100))
