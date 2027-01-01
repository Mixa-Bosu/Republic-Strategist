#!/usr/bin/env python3
"""Paints the cleaning droid (scripts/crew/clean_droid.gd) out of the mouse
droid's own pictures: mid-grey, rubbed bare where it knocks against things,
grimy near the deck. Writes its colour and its roughness and metal.

    python3 tools/droid_paint.py
"""
import json
import os
import struct

import numpy as np
from PIL import Image, ImageFilter

from worn import blur, noise

ROOT = os.path.join(os.path.dirname(__file__), "..")
FROM = os.path.join(ROOT, "assets", "env", "veteran", "mouse_droid")
TO = os.path.join(ROOT, "assets", "ship", "clean_droid")
N = 1024
RNG = np.random.default_rng(31)
SHELL = np.array([166, 169, 170]) / 255.0
UNDER = np.array([78, 81, 85]) / 255.0
STEEL = np.array([188, 190, 190]) / 255.0
RUBBER = np.array([30, 31, 33]) / 255.0
GRIME = np.array([58, 52, 45]) / 255.0


def mesh():
    """Its corners and where they are on the picture, a row for each triangle."""
    f = open(FROM + ".glb", "rb").read()
    n = struct.unpack("<I", f[12:16])[0]
    j = json.loads(f[20:20 + n])
    data = f[28 + n:]

    def read(i):
        a = j["accessors"][i]
        v = j["bufferViews"][a["bufferView"]]
        kind = {5126: "<f4", 5123: "<u2", 5125: "<u4"}[a["componentType"]]
        wide = {"SCALAR": 1, "VEC2": 2, "VEC3": 3}[a["type"]]
        at = v.get("byteOffset", 0) + a.get("byteOffset", 0)
        size = np.dtype(kind).itemsize * wide
        step = v.get("byteStride", size)
        rows = np.frombuffer(data, np.uint8, count=step * (a["count"] - 1) + size, offset=at)
        rows = np.lib.stride_tricks.as_strided(rows, (a["count"], size), (step, 1)).copy()
        out = rows.view(kind).reshape(a["count"], wide).astype(float)
        return out / 65535.0 if a.get("normalized") else out

    p = j["meshes"][0]["primitives"][0]
    k = read(p["indices"])[:, 0].astype(int).reshape(-1, 3)
    return [read(p["attributes"][e])[k] for e in ["POSITION", "TEXCOORD_0"]]


def laid_out(pos, uv):
    """Where on the droid each dot of the picture is."""
    at = np.full((N, N, 3), np.nan)
    for p, t in zip(pos, uv):
        q = t * N
        lo = np.maximum(np.floor(q.min(0) - 1).astype(int), 0)
        hi = np.minimum(np.ceil(q.max(0) + 1).astype(int), N - 1)
        x, y = np.meshgrid(np.arange(lo[0], hi[0] + 1) + 0.5, np.arange(lo[1], hi[1] + 1) + 0.5)
        a, b, c = q
        d = (b[1] - c[1]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[1] - c[1])
        if abs(d) < 1e-9:
            continue
        u = ((b[1] - c[1]) * (x - c[0]) + (c[0] - b[0]) * (y - c[1])) / d
        v = ((c[1] - a[1]) * (x - c[0]) + (a[0] - c[0]) * (y - c[1])) / d
        w = 1 - u - v
        on = (u > -0.02) & (v > -0.02) & (w > -0.02)
        iy, ix = y[on].astype(int), x[on].astype(int)
        at[iy, ix] = np.stack([u[on], v[on], w[on]], 1) @ p
    return at


def picture(which, size=N):
    im = Image.open("%s_%s.webp" % (FROM, which)).convert("RGB")
    im = im.filter(ImageFilter.MedianFilter(3))      # (specks where two parts of it meet)
    return np.asarray(im.resize((size, size), Image.LANCZOS), float) / 255


def main():
    pos, uv = mesh()
    at = laid_out(pos, uv)
    there = ~np.isnan(at[..., 0])
    x, y, z = [np.nan_to_num(at[..., k], nan=0.2) for k in range(3)]
    was = picture("a").mean(2)
    n = picture("n")[..., :2] * 2 - 1
    hollow = picture("o")[..., 0]
    shell = np.clip((was - 0.085) / 0.07, 0, 1)
    shell = blur(shell, 1)
    # its own shading, without how bright each part is as a whole
    fine = np.clip(was / np.maximum(blur(was, 26), 0.02), 0.55, 1.35)
    col = UNDER * (1 - shell[..., None]) + SHELL * shell[..., None]
    col = col * (0.76 + 0.24 * fine)[..., None] * (0.66 + 0.34 * hollow)[..., None]
    broad = noise(RNG, N, N, 300, 2.2)
    mid = noise(RNG, N, N, 60, 1.8)
    grit = noise(RNG, N, N, 7, 1.0)
    col *= (0.90 + 0.14 * broad + 0.06 * (mid - 0.5))[..., None]
    # bare along its edges, most where it meets a wall: nose, tail and low down
    bend = np.abs(np.gradient(n[..., 0], axis=1)) + np.abs(np.gradient(n[..., 1], axis=0))
    edge = np.clip(blur(np.clip(bend * 9, 0, 1), 1) * 1.6, 0, 1)
    knocked = np.clip((np.abs(z) - 0.10) / 0.10, 0, 1) * np.clip((0.19 - y) / 0.08, 0, 1)
    bare = np.clip((edge * (0.45 + 0.9 * knocked) + 0.22 * (mid - 0.5) + 0.16 * (blur(grit, 1) - 0.5) - 0.34) / 0.16, 0, 1) * shell
    chips = np.clip((noise(RNG, N, N, 16, 1.2) + 0.18 * knocked - 1.02) / 0.05, 0, 1) * shell
    bare = np.clip(bare + chips, 0, 1) * there
    col = col * (1 - 0.72 * bare[..., None]) + STEEL * (0.62 + 0.3 * grit)[..., None] * 0.72 * bare[..., None]
    # black rubber off the skirtings, in long thin strokes round nose and tail
    lines = np.clip((noise(RNG, N, N, 30, 1.4) * 0.6 + 0.5 * np.sin(y * 2400 + 9 * mid) * 0.5 + 0.35 - 0.62) / 0.12, 0, 1)
    rub = lines * np.clip((np.abs(z) - 0.17) / 0.03, 0, 1) * np.clip((0.115 - y) / 0.02, 0, 1) * 0.55
    col = col * (1 - rub[..., None]) + RUBBER * rub[..., None]
    # dirt where its cloths can't reach: low down and in the corners
    low = np.clip((0.10 - y) / 0.09, 0, 1) * (0.35 + 0.9 * mid)
    dirt = np.clip(0.55 * low + 0.35 * (1 - hollow) + 0.25 * np.clip((broad - 0.62) * 4, 0, 1), 0, 0.72)
    col = col * (1 - dirt[..., None]) + GRIME * dirt[..., None]
    # its wheels stay black
    wheel = (y < 0.066) & (np.abs(np.abs(z) - 0.14) < 0.036) & (np.abs(x) > 0.038) & there
    col[wheel] = RUBBER * (0.8 + 0.4 * grit[wheel])[:, None]
    rough = np.clip(0.50 + 0.12 * (mid - 0.5) + 0.10 * grit - 0.16 * bare + 0.25 * dirt + 0.15 * rub + 0.08 * (1 - shell), 0.3, 0.95)
    metal = np.clip(0.06 + 0.50 * bare - 0.1 * dirt, 0, 1)
    metal[wheel], rough[wheel] = 0, 0.9
    save(col, "")
    save(np.dstack([hollow, rough, metal]), "_orm")


def save(x, tail):
    Image.fromarray((np.clip(x, 0, 1) * 255 + 0.5).astype(np.uint8)).save(TO + tail + ".jpg", quality=92)


if __name__ == "__main__":
    main()
