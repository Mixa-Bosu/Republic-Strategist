#!/usr/bin/env python3
"""The canyon on Anaxes, all the way round from the Mixoo-1's windows:
six square pictures (front, right, back, left, up, down: 90 degrees each) of
the game's own canyon (scripts/live/places/canyon.gd) into one long one.

    canyon_view.py FOLDER_WITH_pano_f.png... assets/ship/canyon_view.jpg

The middle of it is the way she points; it runs from 85 degrees up to 50 down
(RoomDressing.CANYON_SHADER reads it that way). open_*.png are the same six
with everything green that is neither rock nor sand.
"""
import sys
import numpy as np
from PIL import Image

W, H, TOP, LOW = 6144, 2304, 85.0, -50.0


def round_about(src, pre):
    face = {k: np.asarray(Image.open(f"{src}/{pre}_{k}.png").convert("RGB"), np.float32) for k in "frblud"}
    n = face["f"].shape[0]
    a = ((np.arange(W) + 0.5) / W - 0.5) * 2 * np.pi          # to the right of ahead
    e = np.radians(TOP + (LOW - TOP) * (np.arange(H) + 0.5) / H)
    a, e = np.meshgrid(a, e)
    x, y, z = np.sin(a) * np.cos(e), np.sin(e), -np.cos(a) * np.cos(e)
    pic = np.zeros((H, W, 3), np.float32)
    # (each face: where it looks, what's right in it, what's up in it)
    look = {"f": (-z, x, y), "b": (z, -x, y), "r": (x, z, y), "l": (-x, -z, y), "u": (y, x, z), "d": (-y, x, -z)}
    for k, (deep, right, up) in look.items():
        on = (deep >= np.abs(right) - 1e-6) & (deep >= np.abs(up) - 1e-6)
        u = (right[on] / deep[on] * 0.5 + 0.5) * n - 0.5
        v = (0.5 - up[on] / deep[on] * 0.5) * n - 0.5
        u, v = np.clip(u, 0, n - 1.001), np.clip(v, 0, n - 1.001)
        i, j = u.astype(int), v.astype(int)
        fu, fv = (u - i)[:, None], (v - j)[:, None]
        f = face[k]
        pic[on] = (f[j, i] * (1 - fu) + f[j, i + 1] * fu) * (1 - fv) + (f[j + 1, i] * (1 - fu) + f[j + 1, i + 1] * fu) * fv
    return pic


def mesas(rng, tall, wide):
    """Flat tops and steps along a far skyline, in degrees up from its foot."""
    line, x = np.zeros(W), 0
    while x < W:
        n = int(rng.uniform(0.5, 1.6) * wide * W / 360)
        line[x:x + n] = rng.uniform(0.1, 1.0) ** 1.3 * tall
        x += n
    line = np.convolve(np.pad(line, 24, "wrap"), np.ones(17) / 17, "same")[24:-24]
    rough = np.convolve(np.pad(rng.standard_normal(W), 5, "wrap"), np.ones(11) / 11, "valid")
    return line + rough * tall * 0.05


def main(src, out):
    pic, green = round_about(src, "pano"), round_about(src, "open")
    gap = np.clip((green[..., 1] - np.maximum(green[..., 0], green[..., 2])) / 200.0, 0, 1)[..., None]
    up = (TOP + (LOW - TOP) * (np.arange(H) + 0.5) / H)[:, None, None]
    # Where the canyon opens there was a ruled line, with a pale band under it:
    # the sky comes down into haze there now, and far mesas stand in it, each
    # row of them deeper in colour than the one behind.
    band = int((TOP + 0.6) / (TOP - LOW) * H)
    seen = gap[band, :, 0] > 0.9
    haze = np.zeros((1, W, 3), np.float32)
    for c in range(3):
        haze[0, :, c] = np.interp(np.arange(W), np.flatnonzero(seen), pic[band, seen, c], period=W)
    down = np.clip((10.0 - up) / 10.0, 0, 1)
    fog = gap * down * down * (3 - 2 * down)
    pic = pic * (1 - fog) + haze * fog
    rng = np.random.default_rng(7)
    for tall, wide, deep in ((3.4, 3.2, 0.16), (2.3, 2.2, 0.30), (1.2, 1.6, 0.46)):
        foot = -4.6
        top = (foot + 3.4 + mesas(rng, tall, wide))[None, :, None]
        on = np.clip((top - up) / 0.05 + 0.5, 0, 1) * gap
        low = np.clip((top - up) / (top - foot), 0, 1)       # (dust at their feet)
        col = haze * (1 - deep * (1 - 0.75 * low)) + haze * np.array([0.60, 0.50, 0.46]) * deep * (1 - 0.75 * low)
        pic = pic * (1 - on) + col * on
    Image.fromarray(np.clip(pic + 0.5, 0, 255).astype(np.uint8)).save(out, quality=88, subsampling=0)


main(*sys.argv[1:3])
