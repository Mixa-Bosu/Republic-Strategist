#!/usr/bin/env python3
"""Breaks the shot-down gunship into the wreck in no man's land.

    python3 tools/crash_laat.py

In: assets/env/field/wreck_laat.glb. Out: assets/env/field/crash_laat.glb with
no pictures in it (the game puts the first file's materials on it by name), in
these pieces, each about its own middle:
  Hull      the body, nose crushed, back broken over the cabin, left wing torn off
  Wing      the outer half of that wing
  Barrel    the right engine, off its mounts
  Ball      the gun ball that hung beside the door
  Scrap0-5  plates off her skin
The colour of a vertex is soot and mud, to be laid over the paint.

Needs numpy, scipy and trimesh."""
import json
import struct
import numpy as np
import scipy.sparse as sp
import trimesh
from scipy.sparse.csgraph import connected_components

IN = "assets/env/field/wreck_laat.glb"
OUT = "assets/env/field/crash_laat.glb"
rng = np.random.default_rng(5)


# ---------------------------------------------------------------- noise

GRID = rng.random((3, 24, 24, 24))


def noise(p, size, k=0):
    """Smooth noise from -1 to 1, bumps about `size` metres across."""
    q = np.asarray(p) / size + 11.3 * (k + 1)
    i = np.floor(q).astype(int)
    f = q - i
    f = f * f * (3 - 2 * f)
    out = 0.0
    for a in (0, 1):
        for b in (0, 1):
            for c in (0, 1):
                w = (f[:, 0] if a else 1 - f[:, 0]) * (f[:, 1] if b else 1 - f[:, 1]) * (f[:, 2] if c else 1 - f[:, 2])
                out = out + w * GRID[k % 3][(i[:, 0] + a) % 24, (i[:, 1] + b) % 24, (i[:, 2] + c) % 24]
    return out * 2 - 1


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


# ---------------------------------------------------------------- triangles

# A piece is {material: [n, 3, 8]}: triangles, corners, (place, normal, picture).

def read():
    s = trimesh.load(IN, process=False)
    out = {}
    for g in s.geometry.values():
        a = np.hstack([g.vertices, g.vertex_normals, np.array(g.visual.uv)])[g.faces]
        # (trimesh turns the picture over, the file wants it back)
        a[:, :, 7] = 1.0 - a[:, :, 7]
        out[g.visual.material.name] = a
    return out


def parts_of(a):
    """The number of the loose part each triangle belongs to."""
    p = np.round(a[:, :, :3].reshape(-1, 3), 3)
    _, inv = np.unique(p, axis=0, return_inverse=True)
    f = inv.reshape(-1, 3)
    n = f.max() + 1
    m = sp.coo_matrix((np.ones(len(f) * 2), (np.r_[f[:, 0], f[:, 1]], np.r_[f[:, 1], f[:, 2]])), shape=(n, n))
    return connected_components(m, directed=False)[1][f[:, 0]]


def finer(a, long_, rounds=6):
    """Halves every edge longer than long_(its middle). Both triangles at an
    edge come to the same answer, so nothing opens between them."""
    for _ in range(rounds):
        mids = (a + np.roll(a, -1, axis=1)) * 0.5               # of 0-1, 1-2, 2-0
        size = np.linalg.norm(a[:, :, :3] - np.roll(a, -1, axis=1)[:, :, :3], axis=2)
        cut = size > long_(mids[:, :, :3].reshape(-1, 3)).reshape(-1, 3)
        n = cut.sum(1)
        if not n.any():
            break
        out = [a[n == 0]]
        t, m = a[n == 3], mids[n == 3]
        out += [np.stack(x, 1) for x in ((t[:, 0], m[:, 0], m[:, 2]), (m[:, 0], t[:, 1], m[:, 1]), (m[:, 2], m[:, 1], t[:, 2]), (m[:, 0], m[:, 1], m[:, 2]))]
        for k in range(3):
            i, j, l = k, (k + 1) % 3, (k + 2) % 3
            one = (n == 1) & cut[:, k]
            t, m = a[one], mids[one]
            out += [np.stack(x, 1) for x in ((t[:, i], m[:, k], t[:, l]), (m[:, k], t[:, j], t[:, l]))]
            two = (n == 2) & ~cut[:, k]                          # the edge i-j stays whole
            t, m = a[two], mids[two]
            out += [np.stack(x, 1) for x in ((t[:, i], t[:, j], m[:, j]), (t[:, i], m[:, j], m[:, l]), (m[:, l], m[:, j], t[:, l]))]
        a = np.concatenate(out)
    return a


# ---------------------------------------------------------------- where she broke

WING_AT = -2.35
FOLD_AT = -0.55
# [middle, how wide, how far in (out if below nought)]
DENTS = [((0.35, 1.5, -4.6), 0.55, 0.22), ((3.0, 1.0, -4.9), 0.7, 0.28), ((2.1, 3.5, -2.2), 0.6, 0.20), ((1.2, 3.9, 1.0), 0.6, 0.16),
         ((3.45, 1.4, 2.2), 0.9, 0.30), ((0.1, 1.3, 1.6), 0.8, 0.26), ((2.6, 3.0, 5.2), 0.8, 0.22), ((-0.6, 3.6, 0.8), 0.6, 0.18), ((2.9, 2.4, -3.2), 0.55, 0.16)]
HOLES = [((3.55, 1.9, 3.4), 0.52), ((2.3, 3.45, -2.6), 0.34), ((1.15, 2.4, -3.3), 0.26), ((0.9, 3.9, 2.2), 0.42), ((3.1, 1.3, -5.3), 0.3), ((-0.1, 1.9, 2.8), 0.36)]


def wing_off(p):
    """Below nought: on the wing that came off. The tear runs in teeth."""
    z = p[:, 2]
    line = WING_AT + 0.22 * np.sin(z * 2.1) + 0.16 * noise(np.c_[z, z * 0, p[:, 1] * 0.3], 0.35) + 0.10 * noise(p, 0.16, 1)
    return p[:, 0] - line


def bent(p):
    """Where a point of her ends up."""
    p = p.copy()
    mid = np.array([1.9, 1.9, 0.0])
    for at, r, deep in DENTS:
        v = p - np.array(at)
        d = np.linalg.norm(v, axis=1) / r
        k = np.exp(-d * d * 1.6) * deep * (1.0 + 0.5 * noise(p, 0.22))
        way = mid + np.array([0, 0, at[2]]) - np.array(at)
        p += k[:, None] * way / np.linalg.norm(way)
    # the skin all over is no longer flat
    p += 0.018 * np.c_[noise(p, 0.5), noise(p, 0.5, 1), noise(p, 0.6, 2)]
    # her nose: pushed back into itself, up and to one side, in folds
    s = np.clip((-4.95 - p[:, 2]) / 1.8, 0, 1.2)
    fold = np.sin(p[:, 2] * 15.0 + 2.5 * noise(p, 0.5))
    low = 1.0 - smooth(0.9, 1.9, p[:, 1])
    out = np.c_[p[:, 0] - 2.0, (p[:, 1] - 1.0) * 0.8, p[:, 2] * 0]
    out /= np.linalg.norm(out, axis=1)[:, None] + 0.15
    p += out * (0.075 * fold * smooth(0.05, 0.5, s) * (0.35 + 0.65 * low))[:, None]
    p[:, 2] += 0.62 * s ** 1.6 * (0.55 + 0.45 * low)
    p[:, 1] += 0.34 * s ** 2 * low
    p[:, 0] += 0.20 * s ** 1.5 + 0.09 * s * noise(p, 0.7, 1)
    # her back: broken over the cabin, the tail down and rolled
    k = smooth(-0.45, 0.45, p[:, 2] - FOLD_AT)
    near = np.exp(-((p[:, 2] - FOLD_AT) / 0.33) ** 2)
    p[:, 1] -= near * (0.10 + 0.07 * np.sin(p[:, 0] * 5.0 + 3.0 * noise(p, 0.6)))
    p[:, 0] += near * 0.05 * np.sin(p[:, 1] * 9.0)
    a = np.radians(9.0) * k
    y, z = p[:, 1] - 3.0, p[:, 2] - FOLD_AT
    p[:, 1], p[:, 2] = 3.0 + y * np.cos(a) - z * np.sin(a), FOLD_AT + y * np.sin(a) + z * np.cos(a)
    b = np.radians(-4.0) * k
    x, y = p[:, 0] - 1.9, p[:, 1] - 2.6
    p[:, 0], p[:, 1] = 1.9 + x * np.cos(b) - y * np.sin(b), 2.6 + x * np.sin(b) + y * np.cos(b)
    return p


def torn(p, edge, how_far, bow):
    """The skin along a tear: curled and in tatters. edge: metres from it."""
    k = np.clip(1.0 - np.abs(edge) / how_far, 0, 1) ** 2
    p = p.copy()
    p[:, 1] += k * (bow + 0.24 * noise(p, 0.3) + 0.10 * noise(p, 0.12, 1))
    p[:, 0] += k * 0.12 * noise(p, 0.3, 2)
    p[:, 2] += k * 0.10 * noise(p, 0.25, 1)
    return p


def moved(a, how):
    """The corners through `how`, their normals with them."""
    p, n = a[:, :, :3].reshape(-1, 3), a[:, :, 3:6].reshape(-1, 3)
    n = n / (np.linalg.norm(n, axis=1)[:, None] + 1e-9)
    u = np.cross(n, np.where(np.abs(n[:, :1]) < 0.7, [[1.0, 0, 0]], [[0, 1.0, 0]]))
    u /= np.linalg.norm(u, axis=1)[:, None] + 1e-9
    v = np.cross(n, u)
    e = 0.02
    m = np.cross((how(p + u * e) - how(p - u * e)), (how(p + v * e) - how(p - v * e)))
    m /= np.linalg.norm(m, axis=1)[:, None] + 1e-12
    out = a.copy()
    out[:, :, :3] = how(p).reshape(-1, 3, 3)
    out[:, :, 3:6] = m.reshape(-1, 3, 3)
    return out


# ---------------------------------------------------------------- soot and mud

SOOT = np.array([0.13, 0.12, 0.115])
MUD = np.array([0.42, 0.33, 0.24])


def dirt(p, burns, mud_to):
    """burns: [middle, how wide]. mud_to: the height mud stands up to."""
    c = np.ones((len(p), 3))
    m = 1.0 - smooth(mud_to - 0.35, mud_to + 0.45, p[:, 1] + 0.30 * noise(p, 0.45) + 0.12 * noise(p, 0.13, 1))
    c = c * (1 - 0.9 * m[:, None]) + MUD * 0.9 * m[:, None]
    for at, r in burns:
        v = p - np.array(at)
        v[:, 1] *= np.where(v[:, 1] > 0, 0.55, 1.2)              # (it goes up)
        d = np.linalg.norm(v, axis=1) / r + 0.35 * noise(p, 0.5, 2)
        k = (1.0 - smooth(0.45, 1.15, d))[:, None] * 0.92
        c = c * (1 - k) + SOOT * k
    return c * (1.0 + 0.10 * noise(p, 0.35, 1))[:, None]


# ---------------------------------------------------------------- ribs in the tear

def beam(points, w, h, mat_uv):
    """A girder through these points, its end torn to one side."""
    pts = np.array(points, float)
    out = []
    rings = []
    for i, q in enumerate(pts):
        d = pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]
        d /= np.linalg.norm(d)
        s = np.cross(d, [0, 1, 0.01])
        s /= np.linalg.norm(s)
        u = np.cross(s, d)
        k = 1.0 if i < len(pts) - 1 else 0.35
        rings.append([q + s * w * k * a + u * h * k * b for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))])
    for a, b in zip(rings[:-1], rings[1:]):
        for i in range(4):
            j = (i + 1) % 4
            n = np.cross(np.subtract(a[j], a[i]), np.subtract(b[i], a[i]))
            n = -n / (np.linalg.norm(n) + 1e-9)
            q = [np.r_[v, n, np.add(mat_uv, (0.01 * k, 0.01 * l))] for v, k, l in ((a[i], 0, 0), (a[j], 1, 0), (b[j], 1, 1), (b[i], 0, 1))]
            out += [[q[0], q[1], q[2]], [q[0], q[2], q[3]]]
    return np.array(out)


# ---------------------------------------------------------------- the file

def glb(nodes, path):
    """nodes: [name, middle, {material: (triangles, colours)}]"""
    blob, views, acc, meshes, out, mats = b"", [], [], [], [], []

    def add(x, kind, what, target):
        nonlocal blob
        views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": x.nbytes, "target": target})
        a = {"bufferView": len(views) - 1, "componentType": what, "count": len(x) if x.ndim > 1 else x.size, "type": kind}
        if kind == "VEC3" and what == 5126:
            a["min"], a["max"] = x.min(0).tolist(), x.max(0).tolist()
        if what == 5121:
            a["normalized"] = True
        acc.append(a)
        blob += x.tobytes()
        blob += b"\0" * (-len(blob) % 4)
        return len(acc) - 1

    for name, mid, parts in nodes:
        prims = []
        for m, (a, c) in parts.items():
            if len(a) == 0:
                continue
            v = np.hstack([a.reshape(-1, 8), c.reshape(-1, 3)]).astype(np.float32)
            v[:, :3] -= np.array(mid, np.float32)
            u, inv = np.unique(np.round(v, 4), axis=0, return_inverse=True)
            if m not in mats:
                mats.append(m)
            col = np.c_[np.clip(u[:, 8:11], 0, 1) * 255, np.full(len(u), 255)].round().astype(np.uint8)
            prims.append({"material": mats.index(m), "indices": add(inv.reshape(-1).astype(np.uint32), "SCALAR", 5125, 34963), "attributes": {
                "POSITION": add(u[:, :3].copy(), "VEC3", 5126, 34962), "NORMAL": add(u[:, 3:6].copy(), "VEC3", 5126, 34962),
                "TEXCOORD_0": add(u[:, 6:8].copy(), "VEC2", 5126, 34962), "COLOR_0": add(col, "VEC4", 5121, 34962)}})
        meshes.append({"name": name, "primitives": prims})
        out.append({"name": name, "mesh": len(meshes) - 1, "translation": [float(x) for x in mid]})
    j = {"asset": {"version": "2.0", "generator": "crash_laat.py"}, "scene": 0, "scenes": [{"nodes": list(range(len(out)))}], "nodes": out, "meshes": meshes,
         "materials": [{"name": m, "doubleSided": True, "pbrMetallicRoughness": {"baseColorFactor": [0.5, 0.5, 0.5, 1], "metallicFactor": 0.2, "roughnessFactor": 0.7}} for m in mats],
         "accessors": acc, "bufferViews": views, "buffers": [{"byteLength": len(blob)}]}
    t = json.dumps(j, separators=(",", ":")).encode()
    t += b" " * (-len(t) % 4)
    with open(path, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, 28 + len(t) + len(blob)) + struct.pack("<II", len(t), 0x4E4F534A) + t + struct.pack("<II", len(blob), 0x004E4942) + blob)


# ---------------------------------------------------------------- the breaking

BURNS = [((2.0, 1.6, -5.5), 1.7), ((2.4, 4.0, 1.6), 1.9), ((-2.2, 3.6, 0.8), 1.5), ((3.5, 2.0, 3.4), 1.0), ((1.8, 2.4, 0.0), 1.2), ((2.0, 2.4, 5.6), 1.3)]


def main():
    she = read()
    pieces = {"Hull": {}, "Wing": {}, "Barrel": {}, "Ball": {}}
    spare = None
    for m, a in she.items():
        part = parts_of(a)
        k = part.max() + 1
        p = a[:, :, :3]
        lo = np.full((k, 3), 1e9)
        hi = np.full((k, 3), -1e9)
        for c in range(3):
            np.minimum.at(lo, part, p[:, c])
            np.maximum.at(hi, part, p[:, c])
        def within(a0, b0, room=0.0):
            return (lo >= np.array(a0) - room).all(1)[part] & (hi <= np.array(b0) + room).all(1)[part]
        ball = within((-1.95, -0.1, -4.1), (0.35, 1.7, -2.2))
        gun = within((3.75, 3.35, -3.8), (5.0, 5.35, 5.0))
        pieces["Ball"][m] = a[ball]
        pieces["Barrel"][m] = a[gun]
        a = a[~ball & ~gun]
        if m.endswith("Glass"):
            a = finer(a, lambda q: np.full(len(q), 0.17), 7)
            q = a[:, :, :3].mean(1)
            keep = noise(q, 0.28) + 0.4 * noise(q, 0.12, 1) > np.where(q[:, 2] < -5.2, 0.62, 0.12)
            on_wing = q[:, 0] < WING_AT
            pieces["Wing"][m] = a[on_wing & (noise(q, 0.2) > -0.1)]
            pieces["Hull"][m] = moved(a[~on_wing & keep], bent)
            continue
        skin = m == "LAAT_HULL"

        def long_(q):
            l = np.full(len(q), 9.0)
            l = np.where(np.abs(q[:, 0] - WING_AT) < 0.75, 0.17 if skin else 0.3, l)
            l = np.where(q[:, 2] < -4.8, np.minimum(l, 0.17 if skin else 0.4), l)
            l = np.where(np.abs(q[:, 2] - FOLD_AT) < 0.75, np.minimum(l, 0.22 if skin else 0.4), l)
            if skin:
                l = np.minimum(l, 1.1)
                for at, r, _ in DENTS:
                    l = np.where(np.linalg.norm(q - np.array(at), axis=1) < r * 1.5, np.minimum(l, 0.24), l)
                for at, r in HOLES:
                    l = np.where(np.linalg.norm(q - np.array(at), axis=1) < r * 1.7, np.minimum(l, 0.12), l)
            return l
        a = finer(a, long_, 7)
        q = a[:, :, :3].mean(1)
        high = q[:, 1] > 2.2
        off = (wing_off(q) < 0) & high
        wing = a[off]
        body = a[~off]
        if skin:
            q = body[:, :, :3].mean(1)
            gone = np.zeros(len(q), bool)
            for at, r in HOLES:
                gone |= np.linalg.norm(q - np.array(at), axis=1) < r * (1.0 + 0.45 * noise(q, 0.2) + 0.2 * noise(q, 0.09, 1))
            spare = body
            body = body[~gone]

        def in_tear(p):
            e = np.where(p[:, 1] > 2.2, wing_off(p), 9.0)
            return bent(torn(p, e, 0.55, -0.12))

        def blown(p):
            for at, r in HOLES:
                v = p - np.array(at)
                d = np.linalg.norm(v, axis=1)
                w = np.array(at) - np.array([1.9, 2.0, at[2]])
                p = p + (np.exp(-((d - r) / 0.12) ** 2) * (0.07 + 0.08 * noise(p, 0.15)))[:, None] * w / (np.linalg.norm(w) + 1e-9)
            return in_tear(p)
        pieces["Hull"][m] = moved(body, blown if skin else in_tear)
        pieces["Wing"][m] = moved(wing, lambda p: torn(p + 0.03 * np.c_[p[:, 0] * 0, noise(p, 0.7), p[:, 0] * 0] - np.c_[p[:, 0] * 0, 0.05 * (p[:, 0] + 2.3) ** 2 * 0.6, p[:, 0] * 0], wing_off(p), 0.6, 0.16))

    # girders that held the wing, on her and on it
    uv = (0.32, 0.955)
    ribs = []
    for z, long_, down in ((-0.75, 0.75, 0.5), (0.05, 1.05, 0.15), (0.75, 0.55, 0.65), (1.45, 0.9, 0.3)):
        x0 = -1.75
        pts = [(x0 - long_ * t, 3.55 - 0.02 * z - down * t ** 2.2 + 0.05 * np.sin(9 * t + z), z + 0.12 * np.sin(5 * t + z * 3)) for t in np.linspace(0, 1, 7)]
        ribs.append(beam(pts, 0.035, 0.075, uv))
    ribs = np.concatenate(ribs)
    pieces["Hull"]["Rib"] = moved(ribs, bent)
    ribs = []
    for z, long_, up in ((-0.6, 0.5, 0.25), (0.3, 0.8, 0.45), (1.1, 0.45, 0.1)):
        pts = [(-2.8 + long_ * t, 3.62 + up * t ** 2, z + 0.10 * np.sin(6 * t + z)) for t in np.linspace(0, 1, 6)]
        ribs.append(beam(pts, 0.035, 0.07, uv))
    pieces["Wing"]["Rib"] = np.concatenate(ribs)

    nodes = []
    for name, parts in pieces.items():
        every = np.concatenate([a[:, :, :3].reshape(-1, 3) for a in parts.values() if len(a)])
        lo, hi = every.min(0), every.max(0)
        mid = np.zeros(3) if name == "Hull" else (lo + hi) / 2
        burns = BURNS if name in ("Hull", "Barrel") else [((-2.4, 3.6, 0.6), 1.5)] if name == "Wing" else [((-1.2, 0.8, -3.0), 0.7)]
        mud = {"Hull": 0.55, "Wing": -9.0, "Barrel": -9.0, "Ball": 0.45}[name]
        done = {}
        for m, a in parts.items():
            if len(a) == 0:
                continue
            c = dirt(a[:, :, :3].reshape(-1, 3), burns, mud)
            if m == "Rib":
                c = c * 0.75
            done[m] = (a, c)
        nodes.append([name, mid, done])
        print(name, {m: len(x[0]) for m, x in done.items()}, lo.round(2), hi.round(2))

    # plates: a ragged piece of her side, laid flat on the ground and bent
    for i, (at, r) in enumerate((((3.3, 2.0, 2.4), 0.62), ((1.6, 3.95, 3.0), 0.5), ((-1.3, 3.75, 0.4), 0.7), ((0.4, 1.6, 2.4), 0.45), ((2.9, 1.7, -4.4), 0.4), ((2.0, 3.6, -1.6), 0.55))):
        q = spare[:, :, :3].mean(1)
        n = spare[:, :, 3:6].mean(1)
        d = np.linalg.norm(q - np.array(at), axis=1)
        j = np.argmin(d)
        a = finer(spare[(np.linalg.norm(q - q[j], axis=1) < r * 1.9) & (n @ n[j] > 0.75)], lambda s: np.full(len(s), 0.12), 5)
        q = a[:, :, :3].mean(1)
        a = a[np.linalg.norm(q - q[np.argmin(np.linalg.norm(q - np.array(at), axis=1))], axis=1) < r * (1.0 + 0.4 * noise(q, 0.3) + 0.25 * noise(q, 0.12, 1))]
        up = a[:, :, 3:6].reshape(-1, 3).mean(0)
        up /= np.linalg.norm(up)
        side = np.cross([0.3, 0.2, 1.0], up)
        side /= np.linalg.norm(side)
        turn = np.stack([side, up, np.cross(side, up)])
        mid = a[:, :, :3].reshape(-1, 3).mean(0)
        a = a.copy()
        a[:, :, :3] = (a[:, :, :3] - mid) @ turn.T
        a[:, :, 3:6] = a[:, :, 3:6] @ turn.T
        a = moved(a, lambda p: p + np.c_[p[:, 0] * 0, 0.45 * p[:, 0] ** 2 * (1 if i % 2 else -0.6) + 0.05 * noise(p, 0.3) + 0.10 * p[:, 0] * p[:, 2], p[:, 0] * 0])
        c = dirt(a[:, :, :3].reshape(-1, 3), [((0.2, 0, 0.1), r * 0.8)] if i % 2 else [], -9.0)
        nodes.append([f"Scrap{i}", np.zeros(3), {"LAAT_HULL": (a, c)}])
        print(f"Scrap{i}", len(a))
    glb(nodes, OUT)


if __name__ == "__main__":
    main()
