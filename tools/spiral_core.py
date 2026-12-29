#!/usr/bin/env python3
"""Gives the galaxies in assets/sky/spiral.jpg a heart: in the painting their
middles are clipped to one flat grey. The arms run on inwards and get brighter
and warmer towards the centre.

    python3 tools/spiral_core.py old.jpg new.jpg
"""
import sys
import numpy as np
from PIL import Image
from scipy import ndimage as nd

a = np.asarray(Image.open(sys.argv[1]).convert("RGB")).astype(float) / 255.0
out = a.copy()
flat = nd.binary_opening(a.min(2) > 0.63, iterations=2)
spots, n = nd.label(flat)
sizes = nd.sum(flat, spots, range(1, n + 1))
for i in np.argsort(-sizes):
    if sizes[i] < 700:
        break
    body = nd.binary_fill_holes(nd.binary_closing(spots == i + 1, iterations=6))
    cy, cx = nd.center_of_mass(body)
    ys, xs = np.nonzero(body)
    reach = int(max(np.ptp(ys), np.ptp(xs)) * 1.3)
    y0, y1 = max(0, int(cy) - reach), min(a.shape[0], int(cy) + reach)
    x0, x1 = max(0, int(cx) - reach), min(a.shape[1], int(cx) + reach)
    # Its own ellipse: how far out each point lies, 1 = the edge of the flat part.
    c = np.cov(np.stack([xs - cx, ys - cy]))
    inv = np.linalg.inv(c)
    gy, gx = np.mgrid[y0:y1, x0:x1].astype(float)
    dx, dy = gx - cx, gy - cy
    r = np.sqrt(inv[0, 0] * dx * dx + 2 * inv[0, 1] * dx * dy + inv[1, 1] * dy * dy) / 2.0
    # The arms again, smaller each time, to run on into the middle.
    arms = np.zeros_like(r)
    left = np.ones_like(r)
    for k, twist in [(0.52, 0.5), (0.27, 1.0)]:
        w, v = np.linalg.eigh(c)
        root = v @ np.diag(np.sqrt(w)) @ v.T
        spin = np.array([[np.cos(twist), -np.sin(twist)], [np.sin(twist), np.cos(twist)]])
        m = root @ spin @ np.linalg.inv(root) / k          # (turned within its own tilt)
        sx = cx + m[0, 0] * dx + m[0, 1] * dy
        sy = cy + m[1, 0] * dx + m[1, 1] * dy
        lum = nd.map_coordinates(a.mean(2), [sy, sx], order=1, mode="nearest") / 0.667
        fade = np.clip((r - k * 1.02) / (k * 0.25), 0, 1)
        arms += left * fade * lum
        left *= 1 - fade
    arms += left
    arms = nd.gaussian_filter(arms, 0.7)
    arms -= nd.gaussian_filter(arms, reach * 0.06)           # only their threads: the light itself just climbs
    t = np.clip(1 - r, 0, 1)[..., None]
    edge, mid, heart = np.array([0.55, 0.60, 0.80]), np.array([0.78, 0.79, 0.88]), np.array([1.0, 0.98, 0.93])
    s = t * t * (3 - 2 * t)
    tone = edge + (mid - edge) * np.clip(t / 0.55, 0, 1) + (heart - mid) * np.clip((s - 0.4) / 0.6, 0, 1)
    core = tone * (1.0 + 0.55 * arms[..., None] * (1 - s))
    glow = np.exp(-(r / 0.40) ** 2)[..., None]
    core = 1 - (1 - np.clip(core, 0, 1)) * (1 - 0.8 * glow * heart)
    w = np.clip((1.12 - r) / 0.34, 0, 1)
    w = (w * w * (3 - 2 * w))[..., None]
    old = out[y0:y1, x0:x1]
    out[y0:y1, x0:x1] = old + (core - old) * w
Image.fromarray((np.clip(out, 0, 1) * 255 + 0.5).astype(np.uint8)).save(sys.argv[2], quality=90)
