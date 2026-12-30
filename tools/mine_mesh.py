#!/usr/bin/env python3
"""The old mine Rook goes through (scripts/live/places/run_mine.gd).

Digs the plan of tools/mine_plan.py out of the rock. Writes data/run_mine.json
(what the game reads: how much room there is, how deep the floor lies and how
high the roof is, the ways as lines, and which pieces one can see from where)
and assets/env/mine/mine.glb (what one sees, in pieces of five tiles).

Needs numpy, scipy, scikit-image, fast-simplification, trimesh, pillow.
    python3 tools/mine_mesh.py [--rough]
"""
import base64
import json
import math
import os
import sys
import zlib

import numpy as np
from scipy import ndimage as nd
from skimage import measure

import mine_plan as plan
from mine_plan import CELL, FINE, HALF, PAST, SIDE, VIEW

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ROUGH = "--rough" in sys.argv
VOX = 0.20 if ROUGH else 0.13
EDGE = 1.3                       # metres of rock round the plan
BLOCK = 88                       # voxels: dug piece by piece
PAD = 9                          # ... with so many more round each
LOW, TOP = -15.0, 3.4            # the lowest and the highest there is

plan.lay()
AX = np.arange(-HALF - EDGE, HALF + EDGE, VOX, dtype=np.float32)
AY = np.arange(LOW, TOP, VOX, dtype=np.float32)
NOISE = {}


def noise_grid(step, seed):
    """Random numbers on a wide grid; lumps() reads it smoothly in between."""
    r = np.random.default_rng(seed)
    n = [int((2 * (HALF + EDGE)) / step) + 6, int((TOP - LOW) / step) + 6, int((2 * (HALF + EDGE)) / step) + 6]
    NOISE[step] = r.uniform(-1, 1, n).astype(np.float32)


def lumps(step, i0, i1, j0, j1, k0, k1):
    """Smooth noise over a piece of the voxels, a lump every `step` metres, -1 to 1."""
    g = NOISE[step]
    for ax, (a, b) in enumerate(((i0, i1), (j0, j1), (k0, k1))):
        c = np.arange(a, b, dtype=np.float32) * VOX / step + 1.0
        k = c.astype(int)
        t = c - k
        t = t * t * (3 - 2 * t)
        g = np.moveaxis(g, ax, 0)
        s = t.reshape(-1, 1, 1)
        g = g[k] * (1 - s) + g[k + 1] * s
        g = np.moveaxis(g, 0, ax)
    return g


# ------------------------------------------------------------------ the plan, seen from above

def survey():
    """For every column of voxels: how far the nearest wall is (less than
    nothing inside a way), half as wide as the way is there, the floor, the
    roof, and how much of it is cut round."""
    n = len(AX)
    d = np.full((n, n), 6.0, np.float32)
    s = [np.zeros((n, n), np.float32) for _ in range(6)]
    X, Z = np.meshgrid(AX, AX, indexing="ij")

    def add(i0, i1, j0, j1, q, half, floor, high, bore, pipe):
        part = d[i0:i1, j0:j1]
        np.minimum(part, q, out=part)
        w = 1.0 / (0.06 + np.maximum(q + 0.45, 0.0)) ** 4
        for a, v in zip(s, (1.0, half, floor, high, bore, pipe)):
            a[i0:i1, j0:j1] += w * v

    for w in plan.WAYS:
        L = w["line"]
        for a, b in zip(L[:-1], L[1:]):
            lo, hi = np.minimum(a[:2], b[:2]) - 3.2, np.maximum(a[:2], b[:2]) + 3.2
            i0, i1 = np.searchsorted(AX, [lo[0], hi[0]])
            j0, j1 = np.searchsorted(AX, [lo[1], hi[1]])
            x, z = X[i0:i1, j0:j1], Z[i0:i1, j0:j1]
            v = b[:2] - a[:2]
            t = np.clip(((x - a[0]) * v[0] + (z - a[1]) * v[1]) / max(v @ v, 1e-9), 0, 1)
            half = a[3] + (b[3] - a[3]) * t
            q = np.hypot(x - a[0] - t * v[0], z - a[1] - t * v[1]) - half
            add(i0, i1, j0, j1, q, half, a[2] + (b[2] - a[2]) * t, a[4] + (b[4] - a[4]) * t, w["letter"] == "n", w["letter"] == "p" and w["name"] == "pipes")
    for r in plan.ROOMS:
        far = max(r[2], r[3]) * 1.5 + 2.6
        i0, i1 = np.searchsorted(AX, [r[0] - far, r[0] + far])
        j0, j1 = np.searchsorted(AX, [r[1] - far, r[1] + far])
        q = plan.room_d(r, X[i0:i1, j0:j1], Z[i0:i1, j0:j1])
        add(i0, i1, j0, j1, q, min(r[2], r[3]), r[4], r[5], 0.0, 0.0)
    for x, z, a, b in plan.OPEN:
        np.minimum(d, np.maximum(np.abs(X - x) - a, np.abs(Z - z) - b), out=d)
    w = np.maximum(s[0], 1e-9)
    half, floor, high, bore, pipe = (a / w for a in s[1:])
    # (where nothing is near, the last floor there was)
    pipe = pipe * np.clip((high - 1.35) / 0.4, 0, 1)
    idx = nd.distance_transform_edt(s[0] <= 0, return_distances=False, return_indices=True)
    half, floor, high, bore, pipe = (a[idx[0], idx[1]] for a in (half, floor, high, bore, pipe))
    d = nd.gaussian_filter(d, 0.16 / VOX)
    floor = nd.gaussian_filter(floor, 0.35 / VOX)
    high = nd.gaussian_filter(high, 0.20 / VOX)
    return d, half, floor, high, bore, pipe


D, HALF_W, FLOOR, HIGH, BORE, PIPE = survey()


def slow_noise(step, seed):
    n = int(2 * (HALF + EDGE) / step) + 5
    g = np.random.default_rng(seed).uniform(-1, 1, (n, n))
    c = np.arange(len(AX)) * VOX / step + 1.0
    return nd.map_coordinates(g, np.meshgrid(c, c, indexing="ij"), order=3, mode="nearest").astype(np.float32)


LEAN = slow_noise(3.6, 5) * 0.13, slow_noise(3.6, 6) * 0.13


def dig(i0, i1, k0, k1, j0, j1):
    """The rock of one piece: less than nothing where one can be. x, z, y in voxels."""
    d, half, fl, hh, bore, pipe = (a[i0:i1, k0:k1] for a in (D, HALF_W, FLOOR, HIGH, BORE, PIPE))
    lx, lz = LEAN[0][i0:i1, k0:k1], LEAN[1][i0:i1, k0:k1]
    n1, n2, n3 = (lumps(s, i0, i1, j0, j1, k0, k1) for s in (0.95, 0.42, 0.21))
    out = np.empty((i1 - i0, j1 - j0, k1 - k0), np.float32)
    gi, gk = np.meshgrid(np.arange(i1 - i0, dtype=np.float32), np.arange(k1 - k0, dtype=np.float32), indexing="ij")
    x, z = AX[i0:i1][:, None], AX[k0:k1][None, :]
    calm = np.clip(bore + 0.6 * pipe, 0, 1)
    for j in range(j1 - j0):
        up = AY[j0 + j] - fl
        # the walls lean, both the same way
        s = np.clip(up - 0.9, -0.9, 1.4) / VOX * (1 - calm)
        w = nd.map_coordinates(d, [gi + lx * s, gk + lz * s], order=1, mode="nearest")
        rough = 0.105 * n1[:, j] + 0.070 * (1.0 - 2.2 * np.abs(n2[:, j])) + 0.040 * n3[:, j]
        rough = np.maximum(rough, -0.09) * (1.0 - 0.85 * calm)
        a = w + 0.16 * np.clip(up / np.maximum(hh, 0.1), 0, 1.3) ** 3 - rough
        roof = hh * (1.0 - 0.09 * np.clip((w + 0.55) / 0.55, 0, 1) ** 2)
        b = up - roof - rough * 1.2
        c = -up - 0.030 - (0.030 * n2[:, j] + 0.028 * n1[:, j]) * np.clip(-d / 0.35, 0, 1)
        h = np.clip(0.5 + 0.5 * (b - a) / 0.30, 0, 1)
        ab = a * (1 - h) + b * h + 0.30 * h * (1 - h)
        # what a machine cut is round, and so is the tunnel of the pump line
        side = np.maximum(d + half, 0)
        ring = np.sqrt(side ** 2 + (up - 0.94) ** 2) - np.maximum(half, 0.6) - 0.02 - 0.022 * np.sin((x + z) * 11.0)
        hood = np.sqrt(side ** 2 + (up - 1.02) ** 2) - half - 0.06 - rough * 0.8
        ab = np.where(bore > 0.01, ab * (1 - bore) + ring * bore, ab)
        ab = np.where(pipe > 0.01, ab * (1 - pipe) + np.maximum(hood, b) * pipe, ab)
        h = np.clip(0.5 + 0.5 * (c - ab) / 0.14, 0, 1)
        f = ab * (1 - h) + c * h + 0.14 * h * (1 - h)
        # the shaft the lift hung in: square, and on up out of sight
        sx, sz = np.abs(x - plan.LIFT[0]), np.abs(z - plan.LIFT[1])
        f = np.minimum(f, np.maximum(np.maximum(sx, sz) - plan.LIFT[2] - 0.6 * rough, 3.6 - up))
        # the ladder hole, and what it leads to
        y = AY[j0 + j]
        sx, sz = np.abs(x - plan.WINZE[0]), np.abs(z - plan.WINZE[1])
        if y < -4.0:
            f = np.minimum(f, np.maximum(np.maximum(sx, sz) - plan.WINZE[2] - 0.35 * rough, np.maximum(up - 0.4, -12.6 - y)))
            f = np.minimum(f, np.maximum(np.maximum(sz - 0.9, sx - 5.0), np.abs(y + 13.3) - 1.0) - rough)
        out[:, j] = f
    return out


def blocks():
    n = len(AX)
    for a in range(0, n - 1, BLOCK):
        for b in range(0, n - 1, BLOCK):
            i0, i1, k0, k1 = a, min(a + BLOCK, n - 1), b, min(b + BLOCK, n - 1)
            here = D[i0:i1 + 1, k0:k1 + 1] < 0.45
            if not here.any():
                continue
            fl, hi = FLOOR[i0:i1 + 1, k0:k1 + 1][here], (FLOOR + HIGH)[i0:i1 + 1, k0:k1 + 1][here]
            lo, up = fl.min() - 0.5, hi.max() + 0.7
            x, z = AX[[i0, i1]], AX[[k0, k1]]
            if x[0] - 2 < plan.LIFT[0] < x[1] + 2 and z[0] - 2 < plan.LIFT[1] < z[1] + 2:
                up = TOP
            if x[0] - 5.2 < plan.WINZE[0] < x[1] + 5.2 and z[0] - 1 < plan.WINZE[1] < z[1] + 1:
                lo = LOW + 0.3
            yield i0, i1, k0, k1, max(int((lo - LOW) / VOX), 0), min(int((up - LOW) / VOX) + 1, len(AY) - 1)


# ------------------------------------------------------------------ all of it

def main():
    import fast_simplification
    import trimesh
    for s, seed in ((0.95, 1), (0.42, 2), (0.21, 3)):
        noise_grid(s, seed)
    n = len(AX)
    # how much room there is and how high the roof is, column by column
    room = np.full((n, n), 1.0, np.float32)
    over = np.zeros((n, n), np.float32)
    parts, kept = [], []
    many = 0
    for i0, i1, k0, k1, j0, j1 in blocks():
        a0, a1, b0, b1 = max(i0 - PAD, 0), min(i1 + PAD + 1, n), max(k0 - PAD, 0), min(k1 + PAD + 1, n)
        F = dig(a0, a1, b0, b1, j0, j1)
        kept.append((a0, b0, j0, F))
        core = F[i0 - a0:i1 - a0 + 1, :, k0 - b0:k1 - b0 + 1]
        if core.min() < 0 < core.max():
            v, t, _, _ = measure.marching_cubes(core, 0.0, spacing=(1, 1, 1), gradient_direction="ascent")
            parts.append((v + np.array([i0, j0, k0]), t + many))
            many += len(v)
        # (the columns)
        g = FLOOR[i0:i1 + 1, k0:k1 + 1]
        h = HIGH[i0:i1 + 1, k0:k1 + 1]
        ii, kk = np.meshgrid(np.arange(g.shape[0]), np.arange(g.shape[1]), indexing="ij")
        read = lambda up: nd.map_coordinates(core, [ii, (g + up - LOW) / VOX - j0, kk], order=1, mode="nearest")
        worst = np.full(g.shape, -9.0, np.float32)
        for up in (0.3, 0.55, 0.8, 1.1, 1.35, 1.5):
            w = read(up)
            # (in a crawl only as high as one is in there)
            worst = np.where(up < h - 0.22, np.maximum(worst, w), worst)
        room[i0:i1 + 1, k0:k1 + 1] = worst
        high = np.zeros(g.shape, np.float32)
        free = np.ones(g.shape, bool)
        for up in np.arange(0.4, 6.4, 0.05):
            free &= read(up) < 0
            high[free] = up + 0.05
        over[i0:i1 + 1, k0:k1 + 1] = high
    v = np.concatenate([p[0] for p in parts])
    t = np.concatenate([p[1] for p in parts])
    # the pieces meet in the same points
    _, first, inv = np.unique(np.round(v * 64).astype(np.int64) @ np.array([1, 1 << 20, 1 << 40]), return_index=True, return_inverse=True)
    v, t = v[first], inv.reshape(-1)[t]
    t = t[(t[:, 0] != t[:, 1]) & (t[:, 1] != t[:, 2]) & (t[:, 0] != t[:, 2])]
    v = v * VOX + np.array([AX[0], LOW, AX[0]])
    print("raw", len(t))
    want = 0.42 if ROUGH else 0.205
    v2, t2 = fast_simplification.simplify(v.astype(np.float32), t.astype(np.int32), 1.0 - want, agg=6)
    print("kept", len(t2))
    nn, ao = light(v2, kept)
    q = np.stack([(v2[:, 0] - AX[0]) / VOX, (v2[:, 2] - AX[0]) / VOX])
    flat = lambda a: nd.map_coordinates(a, q, order=1, mode="nearest")
    rise = np.clip((v2[:, 1] - flat(FLOOR)) / np.maximum(flat(HIGH), 0.1), 0, 1)
    col = np.stack([np.clip(ao * 1.15, 0, 1), rise, flat(BORE), np.ones(len(v2))], 1)
    # Wound so that one sees it from the inside.
    fn = np.cross(v2[t2[:, 1]] - v2[t2[:, 0]], v2[t2[:, 2]] - v2[t2[:, 0]])
    turn = (fn * nn[t2].mean(1)).sum(1) < 0
    t2[turn] = t2[turn][:, ::-1]
    mid = v2[t2].mean(1)
    gi = np.floor((mid[:, 0] + HALF) / (CELL * VIEW)).astype(int).clip(0, 99)
    gj = np.floor((mid[:, 2] + HALF) / (CELL * VIEW)).astype(int).clip(0, 99)
    key = gi * 100 + gj
    scene = trimesh.Scene()
    for k in np.unique(key):
        f = t2[key == k]
        used, inv = np.unique(f, return_inverse=True)
        m = trimesh.Trimesh(vertices=v2[used], faces=inv.reshape(-1, 3), vertex_normals=nn[used], process=False)
        m.visual = trimesh.visual.ColorVisuals(m, vertex_colors=(col[used] * 255).astype(np.uint8))
        scene.add_geometry(m, node_name="rock_%d" % k, geom_name="rock_%d" % k)
    to = os.path.join(HERE, "assets", "env", "mine")
    os.makedirs(to, exist_ok=True)
    with open(os.path.join(to, "mine.glb"), "wb") as fh:
        fh.write(scene.export(file_type="glb", include_normals=True))
    print("pieces", len(np.unique(key)), os.path.getsize(os.path.join(to, "mine.glb")) // 1024, "KB")
    write(room, over)


def light(v, kept):
    """Which way each point faces and how much light gets there, out of the rock itself."""
    nn = np.zeros((len(v), 3))
    ao = np.zeros(len(v))
    g = np.stack([(v[:, 0] - AX[0]) / VOX, (v[:, 1] - LOW) / VOX, (v[:, 2] - AX[0]) / VOX], 1)
    done = np.zeros(len(v), bool)
    for a0, b0, j0, F in kept:
        lo = np.array([a0, j0, b0]) + np.array([PAD if a0 else 0, 0, PAD if b0 else 0]) - 0.01
        hi = np.array([a0, j0, b0]) + np.array(F.shape) - np.array([PAD, 0, PAD])
        m = ((g >= lo) & (g <= hi)).all(1) & ~done
        if not m.any():
            continue
        done |= m
        p = g[m] - np.array([a0, j0, b0])
        at = lambda q: nd.map_coordinates(F, q.T, order=1, mode="nearest")
        e = 0.06 / VOX
        d = np.stack([at(p + np.eye(3)[i] * e) - at(p - np.eye(3)[i] * e) for i in range(3)], 1)
        d = -d / np.maximum(np.linalg.norm(d, axis=1, keepdims=True), 1e-6)
        s = np.zeros(m.sum())
        for far, w in ((0.15, 0.30), (0.4, 0.40), (0.75, 0.30)):
            s += w * np.clip(-at(p + d * far / VOX) / (far * 0.85), 0, 1)
        nn[m], ao[m] = d, s
    print("without a face", (~done).sum())
    return nn, ao


# ------------------------------------------------------------------ what the game reads

def pack(a):
    return base64.b64encode(zlib.compress(a.tobytes(), 9)).decode()


def write(room, over):
    # metres to the nearest wall: more than nothing where one can be
    for s in plan.closed():
        print("shut", s["way"], s["kind"])
    free = room < 0
    far = nd.distance_transform_edt(free) - nd.distance_transform_edt(~free)
    far = (far - np.where(free, 0.5, -0.5)) * VOX
    n = int(round(2 * HALF / FINE))
    ax = -HALF + (np.arange(n) + 0.5) * FINE
    c = (ax - AX[0]) / VOX
    grid = np.meshgrid(c, c, indexing="ij")
    at = lambda a, o=1: nd.map_coordinates(a, grid, order=o, mode="nearest")
    wide = at(far)
    tall = at(nd.minimum_filter(over, int(0.3 / VOX) | 1))
    open_ = wide > 0
    # tiles: whose each one is
    rows = []
    who = letters(ax)
    tiles = np.floor((ax + HALF) / CELL).astype(int)
    for r in range(SIDE):
        line = ""
        for q in range(SIDE):
            m = np.ix_(tiles == q, tiles == r)
            some = open_[m]
            if some.mean() < 0.10:
                line += " "
            else:
                w = who[m][some]
                line += max(set(w.tolist()), key=w.tolist().count)
        rows.append(line)
    step = CELL / 2
    m = int(round(2 * HALF / step)) + 1
    f = (np.arange(m) * step - HALF - AX[0]) / VOX
    deep = nd.map_coordinates(FLOOR, np.meshgrid(f, f, indexing="ij"), order=1, mode="nearest")
    out = {
        "cell": CELL, "rows": rows, "fine": FINE, "n": n, "step": step, "m": m, "view": VIEW,
        "room": pack(np.clip(np.round(wide * 100) + 128, 0, 255).astype(np.uint8).T.copy()),
        "over": pack(np.clip(np.round(tall / 0.025), 0, 255).astype(np.uint8).T.copy()),
        "floor": pack(np.round(deep * 1000).astype("<i2").T.copy()),
        "ways": [{"name": w["name"], "letter": w["letter"], "main": w["main"], "pts": [[round(float(p[0]), 2), round(float(p[2]), 2), round(float(p[1]), 2)] for p in w["line"]]} for w in plan.WAYS],
        "main": [[round(float(p[0]), 2), round(float(p[2]), 2), round(float(p[1]), 2)] for p in plan.right_way()],
        "shut": plan.closed(), "sees": sight(ax, open_, tall, rows),
    }
    to = os.path.join(HERE, "data", "run_mine.json")
    with open(to, "w") as f:
        f.write(json.dumps(out, separators=(",", ":")))
    print("plan", os.path.getsize(to) // 1024, "KB")
    check(ax, wide, tall)


def letters(ax):
    X, Z = np.meshgrid(ax, ax, indexing="ij")
    d = np.full(X.shape, 9.0)
    who = np.full(X.shape, " ")
    for w in plan.WAYS:
        for a, b in zip(w["line"][:-1], w["line"][1:]):
            i0, i1 = np.searchsorted(ax, [min(a[0], b[0]) - 2, max(a[0], b[0]) + 2])
            j0, j1 = np.searchsorted(ax, [min(a[1], b[1]) - 2, max(a[1], b[1]) + 2])
            x, z = X[i0:i1, j0:j1], Z[i0:i1, j0:j1]
            v = b[:2] - a[:2]
            t = np.clip(((x - a[0]) * v[0] + (z - a[1]) * v[1]) / max(v @ v, 1e-9), 0, 1)
            q = np.hypot(x - a[0] - t * v[0], z - a[1] - t * v[1])
            m = q < d[i0:i1, j0:j1]
            d[i0:i1, j0:j1][m] = q[m]
            who[i0:i1, j0:j1][m] = w["letter"]
    for r in plan.ROOMS:
        who[plan.room_d(r, X, Z) < 0.1] = r[6]
    return who


def sight(ax, open_, tall, rows):
    """From every tile one can stand on: the pieces one can see from there."""
    free = open_ & (tall > 0.5)
    far = nd.distance_transform_edt(nd.binary_dilation(free, iterations=1)) * FINE
    piece = np.floor((ax + HALF) / (CELL * VIEW)).astype(int)
    ang = np.linspace(0, 2 * np.pi, 540, endpoint=False)
    ways = np.stack([np.cos(ang), np.sin(ang)], 1)
    tiles = np.floor((ax + HALF) / CELL).astype(int)
    out = {}
    n = len(ax)
    for r in range(SIDE):
        for q in range(SIDE):
            if rows[r][q] == " ":
                continue
            i, j = np.nonzero(free[np.ix_(tiles == q, tiles == r)])
            if not len(i):
                continue
            i, j = i + np.argmax(tiles == q), j + np.argmax(tiles == r)
            pick = np.unique(np.linspace(0, len(i) - 1, 14).astype(int))
            p = np.stack([ax[i[pick]], ax[j[pick]]], 1)
            p = np.repeat(p, len(ways), 0)
            d = np.tile(ways, (len(pick), 1))
            seen = set()
            gone = np.zeros(len(p))
            for _ in range(400):
                a = np.clip(((p + HALF) / FINE).astype(int), 0, n - 1)
                room = far[a[:, 0], a[:, 1]]
                live = (room > 0) & (gone < 62)
                for off in ((0, 0), (0.7, 0), (-0.7, 0), (0, 0.7), (0, -0.7)):
                    b = np.clip(((p + off + HALF) / FINE).astype(int), 0, n - 1)
                    seen.update(np.unique(piece[b[:, 0]] * 100 + piece[b[:, 1]]).tolist())
                if not live.any():
                    break
                p, d, gone, room = p[live], d[live], gone[live], room[live]
                go = np.clip(room * 0.9, 0.10, 2.0)
                p = p + d * go[:, None]
                gone += go
            out[str(r * SIDE + q)] = sorted(int(v) for v in seen)
    print("pieces seen from a tile: %.1f, most %d" % (np.mean([len(v) for v in out.values()]), max(len(v) for v in out.values())))
    return out


def check(ax, wide, tall):
    """Can one get everywhere, and is it as narrow and as low as it should be?"""
    X, Z = np.meshgrid(ax, ax, indexing="ij")
    walk = wide > 0.30
    for s in plan.closed():
        past = (X - s["x"]) * s["dx"] + (Z - s["z"]) * s["dz"]
        walk &= ~((np.hypot(X - s["x"], Z - s["z"]) < 1.8) & (past > 0) & (past < 0.6))
    lab, _ = nd.label(walk, np.ones((3, 3)))
    home = lab[np.searchsorted(ax, plan.N["a1"][0]), np.searchsorted(ax, plan.N["a1"][1])]
    read = lambda a, p: a[np.clip(np.searchsorted(ax, p[0]), 0, len(ax) - 1), np.clip(np.searchsorted(ax, p[1]), 0, len(ax) - 1)]
    ws, hs = {}, {}
    for w in plan.WAYS:
        cut = [i for i, s in enumerate(w["s"]) if s < w.get("beyond", 99) - 0.8]
        bad = 0
        for i in cut:
            p = w["line"][i]
            a, b = np.searchsorted(ax, [p[0] - 0.5, p[0] + 0.5]), np.searchsorted(ax, [p[1] - 0.5, p[1] + 0.5])
            bad += not (lab[a[0]:a[1], b[0]:b[1]] == home).any()
            ws.setdefault(w["letter"], []).append(2 * wide[a[0]:a[1], b[0]:b[1]].max())
            hs.setdefault(w["letter"], []).append(read(tall, p))
        if bad:
            print("NO WAY THROUGH", w["name"], bad, "points of", len(cut))
    for k in ws:
        a, h = np.array(ws[k]), np.array(hs[k])
        print("%s wide %.2f %.2f %.2f   high %.2f %.2f %.2f   under 1.2 m high: %d points" % (k, *np.percentile(a, [5, 50, 95]), *np.percentile(h, [5, 50, 95]), (h < 1.2).sum()))
    print("one can walk on %.0f square metres" % ((lab == home).sum() * FINE * FINE))


if __name__ == "__main__":
    main()
