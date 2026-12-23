#!/usr/bin/env python3
"""The TX-130 in the colours of the 38th Armoured Division (Casper, Dec 23:
"all armoured type things to be linked to jobs with the 38th"). White hull, tan
hood with a white stripe each side like their helmets, black plates with a tan
edge like their kama, and the spanner of their badge on the hatch and the sides.

The model is LarsH.'s (CC BY 4.0) and so are the two textures this starts from:
its own wear, scratches and panel shades are kept and only the paint changes.

  python3 tools/paint_tank.py OLD_TANK.jpg OLD_WRECK.jpg

OLD_*: assets/env/field/tx130_Image_0.jpg and wreck_tx130_Image_0.jpg as they
came (git show c167d2a:assets/env/field/...). Writes both back into the folder.
Left and right share one half of the texture, so nothing here can be a number:
it would be back to front on one side. Needs numpy, scipy and Pillow."""
import json, os, struct, sys
import numpy as np
from PIL import Image
from scipy import ndimage as nd

HERE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "env", "field")
S = 1024
WHITE = np.array([182, 180, 175.0])
TAN = np.array([122, 90, 66.0])
BLACK = np.array([40, 39, 41.0])
STEEL = np.array([104, 104, 108.0])


def load(path):
    d = open(path, "rb").read()
    n = struct.unpack("<I", d[12:16])[0]
    j, b = json.loads(d[20:20 + n]), d[20 + n + 8:]
    prim = j["meshes"][0]["primitives"][0]

    def acc(i):
        a = j["accessors"][i]
        v = j["bufferViews"][a["bufferView"]]
        at = v.get("byteOffset", 0) + a.get("byteOffset", 0)
        c = {"SCALAR": 1, "VEC2": 2, "VEC3": 3}[a["type"]]
        t = np.dtype({5126: np.float32, 5123: np.uint16, 5125: np.uint32, 5122: np.int16, 5121: np.uint8, 5120: np.int8}[a["componentType"]])
        step = v.get("byteStride") or c * t.itemsize
        out = np.stack([np.frombuffer(b, t, c, at + k * step) for k in range(a["count"])]).astype(float)
        return out / np.iinfo(t).max if a.get("normalized") else out
    at = prim["attributes"]
    return acc(at["POSITION"]), acc(at["NORMAL"]), acc(at["TEXCOORD_0"]), acc(prim["indices"]).astype(int).reshape(-1, 3)


def bake(path):
    """Where on the tank every pixel of the texture is, and which way it faces."""
    P, N, U, F = load(path)
    pos, nrm, on = np.zeros((S, S, 3)), np.zeros((S, S, 3)), np.zeros((S, S), bool)
    for f in F:
        a, b, c = U[f] * S - 0.5
        lo, hi = np.floor(np.min([a, b, c], 0)).astype(int), np.ceil(np.max([a, b, c], 0)).astype(int)
        X, Y = np.meshgrid(np.arange(max(lo[0], 0), min(hi[0], S - 1) + 1), np.arange(max(lo[1], 0), min(hi[1], S - 1) + 1))
        D = (b[1] - c[1]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[1] - c[1])
        if X.size == 0 or abs(D) < 1e-9:
            continue
        u = ((b[1] - c[1]) * (X - c[0]) + (c[0] - b[0]) * (Y - c[1])) / D
        v = ((c[1] - a[1]) * (X - c[0]) + (a[0] - c[0]) * (Y - c[1])) / D
        m = (u >= -1e-3) & (v >= -1e-3) & (u + v <= 1 + 1e-3)
        W = np.stack([u[m], v[m], 1 - u[m] - v[m]], 1)
        pos[Y[m], X[m]], nrm[Y[m], X[m]], on[Y[m], X[m]] = W @ P[f], W @ N[f], True
    # (Out to the seams: the pixels beside a piece take after it.)
    near = nd.distance_transform_edt(~on, return_distances=False, return_indices=True)
    pos, nrm = pos[near[0], near[1]], nrm[near[0], near[1]]
    nrm /= np.maximum(1e-6, np.linalg.norm(nrm, axis=2, keepdims=True))
    pos[..., 0] = np.abs(pos[..., 0])
    return pos, nrm


def soft(d, w=0.012):
    """1 inside (d < 0), 0 outside, with an edge w metres wide."""
    return np.clip(0.5 - d / w, 0, 1)


def band(v, lo, hi, w=0.012):
    return soft(lo - v, w) * soft(v - hi, w)


def spanner(x, y):
    """How far from the spanner of their badge (upright, 2 high): < 0 inside."""
    shaft = np.maximum(np.abs(x) - 0.13, np.abs(y) - 0.62)
    ring = np.maximum(np.hypot(x, y + 0.68) - 0.3, 0.13 - np.hypot(x, y + 0.68))
    jaw = np.maximum(np.hypot(x, y - 0.62) - 0.38, -np.maximum(np.abs(x) - 0.15, 0.58 - y))
    hole = 0.13 - np.hypot(x, y + 0.68)
    return np.maximum(np.minimum(np.minimum(shaft, ring), jaw), hole)


def over(img, col, a):
    return img + (np.asarray(col) - img) * np.clip(a, 0, 1)[..., None]


def badge(img, x, y, r, a):
    """White ring, dark disc, tan spanner, r metres across half of it."""
    d = np.hypot(x, y)
    img = over(img, WHITE, soft(d - r) * a)
    img = over(img, BLACK * 0.85, soft(d - r * 0.86) * a)
    k = r * 0.62
    return over(img, TAN * 1.12, soft(spanner(x / k, y / k) * k) * soft(d - r * 0.86) * a)


def paint(old, pos, nrm):
    lum = old.mean(2)
    flat = nd.median_filter(lum, 9)
    dark = np.clip((56 - flat) / 10, 0, 1)
    x, y, z = pos[..., 0], pos[..., 1], pos[..., 2]
    up = np.clip((nrm[..., 1] - 0.3) / 0.2, 0, 1)
    gun = (x > 1.18) & (x < 1.78) & (y > 0.86) & (z > -0.35) | (x < 0.3) & (y > 1.72) & (z > -1.7)

    img = np.broadcast_to(WHITE, old.shape).copy()
    # The hood: tan, a white stripe each side of the middle.
    hood = (1 - dark) * band(z, -0.98, 3) * soft(x - 0.52) * soft(0.56 - y) * soft(-nrm[..., 1], 0.3)
    img = over(img, TAN, hood * (1 - band(x, 0.15, 0.245)))
    # What was dark: black plates and skirts, tan on the noses and the engines.
    img = over(img, BLACK, dark)
    tops = dark * up * (y < 0.95)
    img = over(img, TAN, tops * np.maximum(soft(1.15 - x) * soft(z + 0.9), band(z, 2.72, 4)))
    # The edge of the plates beside the hood, like the hem of a kama.
    hem = (1.44 + (x - 0.31) - z) * 0.707
    img = over(img, TAN, tops * band(hem, 0.05, 0.13) * soft(x - 1.12))
    img = badge(img, x, z + 2.9, 0.36, (soft(z + 2.45) * soft(1.7 - y) * soft(x - 0.45)))
    side = np.clip((np.abs(nrm[..., 0]) - 0.6) / 0.2, 0, 1) * soft(2.0 - x)
    img = badge(img, z + 1.52, y - 0.34, 0.21, side)
    img = np.where(gun[..., None], old * 0.95, img)

    # The old paint's own shades, blotches and scratches on top of the new.
    blur = lambda v, m: nd.gaussian_filter(v * m, 14) / np.maximum(1e-3, nd.gaussian_filter(m.astype(float), 14))
    lit = dark < 0.5
    worn = lum > 100
    mean = np.where(lit, blur(lum, lit & ~worn), blur(lum, ~lit & ~worn))
    shade = np.clip(np.where(worn, 1, lum / np.maximum(8, mean)), 0.72, 1.2)
    shade = 1 + (shade - 1) * np.where(lit, 1.9, 0.9)
    img = np.where(gun[..., None], img, img * shade[..., None])
    img = over(img, STEEL, np.where(gun, 0, np.clip((lum - 88) / 26, 0, 1) * 0.85))
    # Dust off the road, up from the bottom.
    img = over(img, [104, 90, 74], np.clip(0.42 - y, 0, 0.42) * 0.7 * (0.6 + 0.4 * shade))
    return img


def main():
    tank, wreck = [np.asarray(Image.open(f).convert("RGB")).astype(float) for f in sys.argv[1:3]]
    pos, nrm = bake(os.path.join(HERE, "tx130.glb"))
    new = paint(tank, pos, nrm)
    # The wreck is the same tank under soot and rust: as much of both as before.
    lum, was = wreck.mean(2), nd.gaussian_filter(tank.mean(2), 1.5)
    clean = np.where(was > 45, 66, 27.0)
    soot = nd.gaussian_filter(np.clip(1 - lum / clean, 0, 1), 1.5)
    rust = np.clip((nd.gaussian_filter(wreck[..., 0] - wreck[..., 2], 2) - 4) / 14, 0, 1)
    burnt = over(over(new * 0.72, [74, 40, 26], rust * 0.85), [15, 14, 14], soot * 1.15)
    for img, name in [(new, "tx130_Image_0.jpg"), (burnt, "wreck_tx130_Image_0.jpg")]:
        Image.fromarray(np.clip(img, 0, 255).astype(np.uint8)).save(os.path.join(HERE, name), quality=92)


main()
