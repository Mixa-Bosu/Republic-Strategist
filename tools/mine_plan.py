#!/usr/bin/env python3
"""The plan of the old mine (tools/mine_mesh.py digs it, RunMine reads it).

Every way is a line of points; x runs east and z south, metres. How wide and
how high it is, how deep it lies, and what closes it are written here and
nowhere else.

    python3 tools/mine_plan.py map.png        draws it and checks it
"""
import heapq
import math
import sys

import numpy as np
from scipy import ndimage as nd

CELL = 1.7            # one tile of the game's plan
SIDE = 78             # tiles across and down
PAST = 9              # Trenches.PAST: lines above and below the field
HALF = SIDE * CELL / 2.0
FINE = 0.20           # metres between two points of what the game reads
VIEW = 5              # tiles: the piece of the mine that is shown or not

# Places where ways meet: x, z, how deep the floor lies.
N = {
    # the way down
    "a0": (59.0, -45.0, 0.0), "a1": (52.0, -44.4, -0.75), "a2": (43.5, -45.2, -2.4), "a3": (35.5, -43.6, -3.9), "a4": (29.0, -44.3, -4.6),
    "a5": (46.0, -50.5, -2.3), "a6": (39.5, -53.5, -2.6), "a7": (37.2, -37.0, -4.3),
    # the long gallery and what hangs on it
    "g1": (20.5, -42.6, -4.7), "g2": (12.0, -44.2, -4.7), "g3": (2.5, -42.8, -4.8), "g4": (-5.5, -44.2, -4.7),
    "g5": (13.6, -50.5, -4.5), "g6": (8.0, -55.0, -4.5), "g7": (0.5, -53.5, -4.6), "g8": (0.8, -47.8, -4.7),
    "g9": (21.5, -51.2, -4.4), "h0": (34.5, -30.2, -4.8), "h1": (26.5, -31.2, -4.8), "h2": (18.2, -29.6, -4.9), "h3": (10.2, -31.2, -4.8), "h4": (2.0, -30.0, -4.9),
    "h5": (-6.2, -31.6, -4.9), "h6": (17.0, -21.8, -5.0), "h7": (8.6, -20.6, -5.0), "h8": (0.8, -21.6, -5.0),
    "e1": (45.2, -36.0, -4.4), "e2": (52.4, -31.0, -4.6), "e3": (50.2, -22.4, -4.8), "e4": (41.4, -20.4, -4.8), "e5": (35.0, -23.6, -4.8), "e6": (43.6, -28.4, -4.6),
    # the low water
    "w1": (-14.5, -46.0, -5.35), "w2": (-22.0, -43.2, -5.45), "w3": (-22.6, -34.6, -5.5), "w4": (-30.6, -32.0, -5.4), "w5": (-36.8, -35.6, -5.4), "w6": (-37.6, -42.2, -5.0),
    "w7": (-29.0, -48.2, -5.35), "w8": (-36.0, -49.0, -5.35), "w9": (-21.0, -53.0, -5.3), "wa": (-12.6, -53.6, -5.2),
    # the fall
    "f1": (-45.4, -44.6, -4.8), "f2": (-51.6, -40.6, -4.8), "f3": (-52.4, -34.0, -4.9), "f4": (-50.6, -28.2, -5.0),
    # the dark, up to the crawl
    "d1": (-49.0, -22.0, -5.1), "d2": (-56.6, -17.6, -5.0), "d3": (-57.6, -9.0, -5.2), "d4": (-51.8, -2.4, -5.3), "d5": (-44.6, -9.4, -5.2), "d6": (-40.4, -20.4, -5.0),
    "d7": (-32.6, -18.6, -5.0), "d8": (-33.6, -10.4, -5.2), "d9": (-24.6, -13.2, -5.1), "da": (-17.4, -8.0, -5.2), "db": (-20.6, -0.6, -5.3), "dc": (-29.6, -2.0, -5.3), "dd": (-39.6, -1.0, -5.3),
    "de": (-26.0, -22.4, -4.9), "df": (-18.4, -18.8, -5.0),
    # ... and past it
    "s0": (-39.4, 7.0, -5.35), "s1": (-31.6, 10.6, -5.3), "s2": (-24.4, 7.6, -5.2), "s3": (-20.8, 14.6, -5.3), "s4": (-47.4, 10.8, -5.3), "s5": (-50.4, 19.0, -5.2), "s6": (-43.0, 24.4, -5.2),
    "s7": (-33.8, 21.6, -5.3), "s8": (-26.6, 24.8, -5.2),
    # the pump line
    "p0": (-15.0, 14.2, -5.3), "p1": (-6.0, 14.6, -5.3), "p2": (3.0, 14.9, -5.3), "p3": (11.0, 15.0, -5.3), "p4": (-5.0, 7.4, -5.2), "p5": (2.6, 3.6, -5.1), "p6": (10.4, 7.0, -5.2),
    # the old lift, and what the droids cut
    "l0": (17.4, 15.4, -5.3), "l1": (22.4, 21.4, -5.3), "l2": (28.4, 14.2, -5.3),
    "n1": (35.0, 14.8, -5.2), "n2": (34.0, 7.4, -5.0), "n3": (40.2, 4.4, -4.9), "n4": (43.0, 11.4, -5.0), "n5": (37.8, 21.6, -5.2), "n6": (31.0, 26.4, -5.2), "n7": (49.4, 17.6, -5.0),
    "n8": (46.0, 25.4, -5.1),
    # the way up
    "u0": (22.6, 27.6, -5.3), "u1": (16.4, 33.0, -4.9), "u2": (7.6, 31.4, -4.4), "u3": (-0.6, 34.2, -3.9), "u4": (-9.0, 32.8, -3.4), "u5": (-17.0, 37.0, -2.9), "u6": (-25.0, 35.4, -2.4), "u7": (-33.4, 39.8, -1.8),
    "u8": (-42.6, 40.6, -1.2), "u9": (-51.0, 44.6, -0.6), "ua": (-59.0, 45.6, -0.1),
    "v1": (24.6, 39.6, -4.8), "v2": (33.4, 37.0, -4.8), "v3": (40.6, 43.4, -4.7), "v4": (34.0, 51.4, -4.6), "v5": (24.0, 52.6, -4.6), "v6": (15.0, 48.4, -4.6), "v7": (14.4, 40.4, -4.7),
    "v8": (5.4, 40.2, -4.2), "v9": (-2.6, 45.4, -3.8), "va": (-11.6, 44.4, -3.3), "vb": (4.0, 53.0, -4.3),
}

# What opens out: x, z, half its size, how deep, how high, whose it is, turned by so many degrees.
ROOMS = [
    (50.6, -46.4, 1.7, 1.15, -0.85, 2.05, "a", 3),       # the bench
    (12.2, -44.0, 1.95, 1.75, -4.75, 2.15, "g", 20),     # where four ways meet: the table
    (3.0, -39.4, 1.0, 1.1, -4.85, 2.1, "g", 0),          # the ladder hole
    (52.2, -26.8, 1.6, 2.1, -4.75, 2.1, "g", -8),       # a store
    (-22.8, -34.2, 2.5, 2.0, -5.6, 2.35, "w", 15),       # the pool
    (-49.2, -22.4, 1.35, 1.2, -5.1, 2.1, "d", 0),
    (-39.2, 7.6, 1.6, 1.35, -5.35, 2.15, "d", 10),       # the spade
    (-24.4, 7.8, 1.5, 1.4, -5.2, 2.1, "d", 0),
    (-55.8, -8.0, 1.2, 1.5, -5.2, 2.0, "d", 0),
    (23.0, 15.6, 5.3, 5.0, -5.3, 5.2, "l", 0),           # the old lift
    (15.2, 47.2, 1.7, 1.4, -4.6, 2.1, "u", 0),
]
LIFT = (23.6, 16.6, 1.75)       # the middle of the shaft over it, half as wide
WINZE = (3.0, -38.9, 0.62)      # the ladder hole: middle, half as wide


def W(name, letter, pts, wide=1.30, high=1.98, **k):
    e = {"name": name, "letter": letter, "pts": pts, "wide": wide, "high": high, "jit": 0.24, "main": False, "side": False}
    e.update(k)
    return e


# main: the right way, in that order. beyond: from this many metres on nobody
# gets any further (what shuts it stands there), and one only looks into it.
WAYS = [
    W("in", "a", ["a0", "a1", "a2", "a3", "a4"], 1.42, 2.04, main=True, jit=0.12),
    W("face", "a", ["a2", "a5", "a6"], 1.2, 1.9),
    W("link", "a", ["a3", "a7", "h0"], 1.25, 1.95),
    W("gallery", "g", ["a4", "g1", "g2", "g3", "g4"], 1.45, 2.06, main=True, jit=0.18),
    W("south", "g", ["h0", "h1", "h2", "h3", "h4", "h5"], 1.32, 2.0),
    W("cut1", "g", ["g1", (21.4, -36.4), "h2"], 1.2, 1.95),
    W("cut2", "g", ["g2", (11.0, -37.4), "h3"], 1.2, 1.95),
    W("cut3", "g", ["g4", (-6.8, -38.0), "h5"], 1.2, 1.95),
    W("north", "g", ["g2", "g5", "g6", "g7", "g8", "g3"], 1.2, 1.92),
    W("crawl0", "g", ["g1", "g9", "g5"], 1.15, 1.9, crawl=(8.2, 11.6)),
    W("mid", "g", ["h2", "h6", "h7", "h3"], 1.25, 1.95),
    W("mid2", "g", ["h7", "h8", "h4"], 1.2, 1.92),
    W("hole", "g", ["g3", (3.0, -39.6)], 1.2, 2.0),
    W("east", "g", ["a7", "e1", "e2", "e3", "e4", "e5", "h0"], 1.22, 1.95),
    W("east2", "g", ["e1", "e6", "e4"], 1.18, 1.9),
    W("far1", "g", ["h1", (26.9, -20.0), (27.2, -1.0)], 1.3, 2.0, jit=0.05, beyond=3.6, shut="boards"),
    W("dip1", "w", ["h5", (-12.6, -30.4, -5.6), (-16.4, -31.6, -6.9)], 1.25, 1.95, beyond=8.4, shut="water"),
    W("wet", "w", ["g4", "w1", "w2", "w3", "w4", "w5", "w6"], 1.35, 1.98, main=True),
    W("wet2", "w", ["w2", "w7", "w8", "w6"], 1.2, 1.95),
    W("wet3", "w", ["w1", "wa", "w9", "w7"], 1.2, 1.92),
    W("far2", "w", ["w8", (-46.0, -50.6, -5.4), (-61.0, -52.4, -5.4)], 1.25, 1.95, jit=0.05, beyond=2.6, shut="fall"),
    W("fall", "f", ["w6", "f1", "f2", "f3", "f4"], 1.40, 2.02, main=True),
    W("stub1", "f", ["f1", (-49.8, -47.4, -4.8)], 1.2, 1.9),
    W("stub2", "f", ["f2", (-58.4, -42.0, -4.8)], 1.2, 1.9),
    W("dark", "d", ["f4", "d1", "d5", "dd"], 1.32, 1.96, main=True),
    W("dwest", "d", ["d1", "d2", "d3", "d4", "d5"], 1.2, 1.92),
    W("deast", "d", ["d1", "d6", "d7", "d8", "dd"], 1.22, 1.93),
    W("dcross", "d", ["d6", "d5"], 1.18, 1.9),
    W("deast2", "d", ["d8", "d9", "da", "db", "dc", "dd"], 1.2, 1.92),
    W("deast3", "d", ["d7", "de", "df", "d9"], 1.18, 1.9),
    W("dcut", "d", ["d8", "dc"], 1.18, 1.9),
    W("dlow", "d", ["d4", "dd"], 1.18, 1.9),
    W("stub3", "d", ["de", (-22.4, -28.0, -4.9)], 1.2, 1.9),
    W("stub4", "d", ["d3", (-61.8, -4.0, -5.2)], 1.15, 1.85),
    W("far3", "d", ["d9", (-8.0, -12.6, -5.1), (12.0, -11.6, -5.1)], 1.3, 1.98, jit=0.05, beyond=3.0, shut="fall"),
    W("crawl1", "d", ["dd", "s0"], 1.2, 1.9, main=True, crawl=(2.4, 6.0), jit=0.1),
    W("dark2", "d", ["s0", "s1", "s2", "s3"], 1.28, 1.94, main=True),
    W("dloop", "d", ["s0", "s4", "s5", "s6", "s7", "s1"], 1.2, 1.92),
    W("dloop2", "d", ["s7", "s8", "s3"], 1.18, 1.9),
    W("dcut2", "d", ["s4", (-41.4, 16.4, -5.2), "s7"], 1.15, 1.88),
    W("stub5", "d", ["s5", (-58.6, 21.0, -5.2)], 1.2, 1.9),
    W("stub6", "d", ["s6", (-46.0, 31.0, -5.1)], 1.2, 1.9),
    W("pipes", "p", ["s3", "p0", "p1", "p2", "p3", "l0"], 2.05, 2.10, main=True, jit=0.07, crawl=(23.0, 26.2)),
    W("round", "p", ["p1", "p4", "p5", "p6", "p3"], 1.2, 1.92),
    W("stub7", "p", ["p4", (-12.0, 3.4, -5.2)], 1.2, 1.9),
    W("out", "l", ["l1", "u0"], 1.35, 2.05, main=True, jit=0.1),
    W("bore1", "n", ["l2", "n1", "n4"], 1.9, 1.96, jit=0.06),
    W("bore2", "n", ["n1", "n2", "n3", "n4"], 1.9, 1.96, jit=0.10),
    W("bore3", "n", ["n1", "n5", "n6", "u0"], 1.9, 1.96, jit=0.10),
    W("bore4", "n", ["n4", "n7", "n8", "n5"], 1.9, 1.96, jit=0.10),
    W("far4", "n", ["n3", (48.0, -4.0, -4.8), (59.0, -15.6, -4.7)], 1.9, 1.96, jit=0.03, beyond=3.4, shut="earth"),
    W("up", "u", ["u0", "u1", "u2", "u3", "u4", "u5", "u6", "u7", "u8", "u9", "ua"], 1.38, 2.02, main=True),
    W("low1", "u", ["u1", "v1", "v2", "v3", "v4", "v5", "v6", "v7", "u1"], 1.2, 1.92),
    W("low2", "u", ["v7", "v8", "v9", "va", "u5"], 1.2, 1.92),
    W("low3", "u", ["v2", (30.6, 44.6, -4.7), "v5"], 1.18, 1.9),
    W("low4", "u", ["v6", "vb", "v9"], 1.18, 1.9),
    W("stub8", "u", ["u6", (-26.2, 28.8, -2.6)], 1.2, 1.9),
    W("stub9", "u", ["u8", (-46.0, 48.6, -1.3)], 1.2, 1.9),
    W("far5", "u", ["v3", (50.0, 45.4, -4.8), (62.0, 47.4, -4.9)], 1.25, 1.95, jit=0.04, beyond=2.6, shut="boards"),
]

# Both ways out to the open air: [middle x, z, half as wide, half as long]
OPEN = [(63.7, -45.05, 7.6, 0.95), (-63.7, 45.7, 7.6, 1.0)]


def smooth(pts, step=0.7):
    """A line that bends through the points, one of its own every `step`."""
    p = np.array(pts, float)
    p = np.vstack([p[0] * 2 - p[1], p, p[-1] * 2 - p[-2]])
    q = []
    for i in range(1, len(p) - 2):
        # (centripetal: it never runs over in a sharp bend)
        k = [0.0]
        for j in range(i - 1, i + 2):
            k.append(k[-1] + max(np.hypot(*(p[j + 1] - p[j])[:2]), 0.01) ** 0.5)
        for u in np.linspace(k[1], k[2], 24, endpoint=i == len(p) - 3):
            a = [(p[i - 1 + j] * (k[j + 1] - u) + p[i + j] * (u - k[j])) / (k[j + 1] - k[j]) for j in range(3)]
            c = [(a[j] * (k[j + 2] - u) + a[j + 1] * (u - k[j])) / (k[j + 2] - k[j]) for j in range(2)]
            q.append((c[0] * (k[2] - u) + c[1] * (u - k[1])) / (k[2] - k[1]))
    p = np.array(q)
    d = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(p[:, :2], axis=0).T))])
    n = max(2, int(round(d[-1] / step)) + 1)
    s = np.linspace(0, d[-1], n)
    return np.stack([np.interp(s, d, p[:, i]) for i in range(p.shape[1])], 1), s


def lay():
    """Every way as a line of points: x, z, floor, half as wide, high."""
    rng = np.random.default_rng(12)
    for w in WAYS:
        raw = []
        for e in w["pts"]:
            raw.append(list(N[e]) if isinstance(e, str) else list(e) + ([None] if len(e) == 2 else []))
        for i, e in enumerate(raw):
            if e[2] is None:
                a = next(j for j in range(i, -1, -1) if raw[j][2] is not None)
                b = next((j for j in range(i, len(raw)) if raw[j][2] is not None), a)
                e[2] = raw[a][2] if a == b else raw[a][2] + (raw[b][2] - raw[a][2]) * (i - a) / (b - a)
        p, s = smooth(raw)
        long = s[-1]
        # never quite straight: it wanders to and fro, but not where ways meet
        t = np.gradient(p[:, :2], axis=0)
        t /= np.maximum(np.hypot(t[:, 0], t[:, 1])[:, None], 1e-6)
        k = np.interp(s, np.arange(0, long + 3.0, 2.3), rng.uniform(-1, 1, len(np.arange(0, long + 3.0, 2.3))))
        k = nd.gaussian_filter1d(k, 1.0, mode="nearest")
        near = np.min([np.hypot(p[:, 0] - e[0], p[:, 1] - e[1]) for e in raw], axis=0)
        ends = np.clip(near / 2.2, 0, 1)
        p[:, 0] += -t[:, 1] * k * w["jit"] * 1.7 * ends
        p[:, 1] += t[:, 0] * k * w["jit"] * 1.7 * ends
        # a little wider here, a little lower there
        u = np.arange(0, long + 4.0, 2.7)
        wide = (w["wide"] + 0.13) * (1.0 + 0.09 * np.interp(s, u, rng.uniform(-1, 1, len(u))))
        high = w["high"] + 0.07 * np.interp(s, u, rng.uniform(-1, 1, len(u)))
        p[:, 2] += 0.05 * np.interp(s, u, rng.uniform(-1, 1, len(u))) * ends
        if "crawl" in w:
            a, b = w["crawl"]
            c = np.clip(np.minimum(s - a, b - s) / 0.7 + 1.0, 0, 1)
            c = c * c * (3 - 2 * c)
            high = high * (1 - c) + 1.08 * c
            wide = wide * (1 - c) + np.minimum(wide, 1.25) * c
        w["line"] = np.column_stack([p, wide * 0.5, high])
        w["s"] = s
        w["long"] = long
    return WAYS


def closed():
    """What shuts the ways nobody gets down: x, z, kind, the way one looks into it."""
    out = []
    for w in WAYS:
        if "beyond" in w:
            i = int(np.argmin(np.abs(w["s"] - w["beyond"])))
            p, q = w["line"][i], w["line"][min(i + 2, len(w["line"]) - 1)]
            d = q[:2] - p[:2]
            d /= np.hypot(*d)
            out.append({"way": w["name"], "kind": w["shut"], "x": round(float(p[0]), 3), "z": round(float(p[1]), 3), "dx": round(float(d[0]), 3), "dz": round(float(d[1]), 3), "wide": round(float(p[3] * 2), 2)})
    return out


def right_way():
    """The way through, from the first point to the last."""
    out = []
    for w in WAYS:
        if w["main"]:
            for p in w["line"]:
                if not out or np.hypot(p[0] - out[-1][0], p[1] - out[-1][1]) > 0.35:
                    out.append(p[:3])
            if w["name"] == "pipes":        # (through the room with the lift, round its south side)
                out += [np.array([19.0, 18.2, -5.3]), np.array([20.6, 20.2, -5.3])]
    return np.array(out)


# ------------------------------------------------------------------ drawing and checking it

def rough_grid(step=0.2, r=0.0):
    """Open or not, before any rock is made: a grid over the whole of it."""
    n = int(round(2 * HALF / step))
    ax = -HALF + (np.arange(n) + 0.5) * step
    X, Z = np.meshgrid(ax, ax, indexing="ij")
    d = np.full(X.shape, 9.0)
    who = np.full(X.shape, -1)
    for i, w in enumerate(WAYS):
        L = w["line"]
        for a, b in zip(L[:-1], L[1:]):
            lo = np.minimum(a[:2], b[:2]) - 2.5
            hi = np.maximum(a[:2], b[:2]) + 2.5
            i0, i1 = np.searchsorted(ax, [lo[0], hi[0]])
            j0, j1 = np.searchsorted(ax, [lo[1], hi[1]])
            x, z = X[i0:i1, j0:j1], Z[i0:i1, j0:j1]
            v = b[:2] - a[:2]
            t = np.clip(((x - a[0]) * v[0] + (z - a[1]) * v[1]) / max(v @ v, 1e-9), 0, 1)
            q = np.hypot(x - a[0] - t * v[0], z - a[1] - t * v[1]) - (a[3] + (b[3] - a[3]) * t)
            m = q < d[i0:i1, j0:j1]
            d[i0:i1, j0:j1][m] = q[m]
            who[i0:i1, j0:j1][m] = i
    for r_ in ROOMS:
        q = room_d(r_, X, Z)
        m = q < d
        d[m] = q[m]
        who[m & (q < 0)] = 1000 + ROOMS.index(r_)
    return ax, d, who


def room_d(r, X, Z):
    """How far a point is from that room's wall, less than nothing inside."""
    a = math.radians(r[7])
    x, z = X - r[0], Z - r[1]
    u, v = np.abs(x * math.cos(a) + z * math.sin(a)), np.abs(-x * math.sin(a) + z * math.cos(a))
    c = min(r[2], r[3]) * 0.55
    ox, oz = np.maximum(u - (r[2] - c), 0), np.maximum(v - (r[3] - c), 0)
    return np.hypot(ox, oz) + np.minimum(np.maximum(u - (r[2] - c), v - (r[3] - c)), 0) - c


def main():
    from PIL import Image, ImageDraw
    from skimage.morphology import skeletonize
    lay()
    ax, d, who = rough_grid()
    step = ax[1] - ax[0]
    open_ = d < 0
    shut = closed()
    X, Z = np.meshgrid(ax, ax, indexing="ij")
    walk = open_.copy()
    for s in shut:
        far = np.hypot(X - s["x"], Z - s["z"])
        past = (X - s["x"]) * s["dx"] + (Z - s["z"]) * s["dz"]
        walk &= ~((far < 1.6) & (past > 0.0) & (past < 0.5))
    lab, _ = nd.label(walk)
    def at(n):
        i, j = np.clip(np.searchsorted(ax, N[n][:2]), 3, len(ax) - 4)
        return lab[i - 2:i + 3, j - 2:j + 3].max()
    home = at("a1")
    here = lab == home
    ok = True
    for n in N:
        if at(n) != home:
            print("NOT REACHED", n)
            ok = False
    sk = skeletonize(here)
    m = 0.0
    for dx, dz, l in ((1, 0, 1), (0, 1, 1), (1, 1, math.sqrt(2)), (1, -1, math.sqrt(2))):
        a = sk[max(0, -dx):sk.shape[0] - max(dx, 0), max(0, -dz):sk.shape[1] - max(dz, 0)]
        b = np.roll(np.roll(sk, -dx, 0), -dz, 1)[max(0, -dx):sk.shape[0] - max(dx, 0), max(0, -dz):sk.shape[1] - max(dz, 0)]
        m += (a & b).sum() * l * step
    way = right_way()
    print("walkable %.0f m, the right way %.0f m, ways %d" % (m, np.hypot(*np.diff(way[:, :2], axis=0).T).sum(), len(WAYS)))
    # loops: what is left of the network's count of ways round
    fill = nd.binary_fill_holes(here)
    holes, h = nd.label(fill & ~here)
    big = [k for k in range(1, h + 1) if (holes == k).sum() * step * step > 4]
    print("loops", len(big))
    # nothing between two ways that is thinner than a metre and a half
    for i, w in enumerate(WAYS):
        for v in WAYS[i + 1:]:
            A, B = w["line"], v["line"]
            D = np.hypot(A[:, None, 0] - B[None, :, 0], A[:, None, 1] - B[None, :, 1]) - A[:, None, 3] - B[None, :, 3]
            joined = min(np.hypot(*(a[:2] - b[:2])) for a in (A[0], A[-1]) for b in B) < 0.8 or min(np.hypot(*(a[:2] - b[:2])) for a in (B[0], B[-1]) for b in A) < 0.8
            if not joined and D.min() < 1.5:
                q = np.unravel_index(D.argmin(), D.shape)
                print("CLOSE %s %s %.1f at %.0f %.0f" % (w["name"], v["name"], D.min(), A[q[0]][0], A[q[0]][1]))
    # the doors between the seven places: closing one has to cut the way out off
    for name, (x, z) in GATES.items():
        w2 = walk & ~(np.hypot(X - x, Z - z) < 1.3)
        l2, _ = nd.label(w2)
        a, b = l2[np.searchsorted(ax, N["a1"][0]), np.searchsorted(ax, N["a1"][1])], l2[np.searchsorted(ax, N["u9"][0]), np.searchsorted(ax, N["u9"][1])]
        if a == b:
            print("A WAY ROUND", name)
            ok = False
    if len(sys.argv) > 1:
        draw(sys.argv[1], ax, d, who, here, open_, way, shut)
    print("ok" if ok else "NOT OK")


# Where one place ends and the next begins: a door that everybody has to go through.
GATES = {"gallery": (37.4, -44.0), "water": (-9.4, -45.0), "fall": (-41.4, -43.6), "dark": (-50.6, -28.4), "crawl": (-39.5, 3.0), "pipes": (-17.4, 14.4), "lift": (16.6, 15.3), "up": (19.4, 30.4)}


def draw(to, ax, d, who, here, open_, way, shut):
    from PIL import Image, ImageDraw
    k = 2
    col = {"a": (214, 170, 110), "g": (206, 190, 120), "w": (90, 150, 200), "f": (190, 110, 90), "d": (150, 140, 160), "p": (120, 180, 160), "l": (230, 220, 200), "n": (140, 200, 120), "u": (210, 200, 230)}
    im = np.zeros(d.shape + (3,), np.uint8) + 18
    for i in range(d.shape[0]):
        for j in np.nonzero(open_[i])[0]:
            w = who[i, j]
            c = col[ROOMS[w - 1000][6] if w >= 1000 else WAYS[w]["letter"]]
            im[i, j] = c if here[i, j] else tuple(v // 3 for v in c)
    p = Image.fromarray(np.transpose(im, (1, 0, 2))).resize((d.shape[0] * k, d.shape[1] * k), 0)
    g = ImageDraw.Draw(p)
    at = lambda x, z: ((x + HALF) / (2 * HALF) * p.size[0], (z + HALF) / (2 * HALF) * p.size[1])
    g.line([at(*q[:2]) for q in way], fill=(255, 60, 40), width=1)
    for v in range(-60, 61, 10):
        g.line([at(v, -HALF), at(v, HALF)], fill=(50, 50, 60))
        g.line([at(-HALF, v), at(HALF, v)], fill=(50, 50, 60))
        g.text(at(v, -HALF), str(v), fill=(160, 160, 160))
        g.text(at(-HALF, v), str(v), fill=(160, 160, 160))
    for n, q in N.items():
        g.text(at(q[0] + 0.8, q[1] + 0.6), n, fill=(255, 255, 255))
    for w in WAYS:
        if "crawl" in w:
            for a in w["crawl"]:
                i = int(np.argmin(np.abs(w["s"] - a)))
                x, z = at(*w["line"][i][:2])
                g.ellipse([x - 3, z - 3, x + 3, z + 3], outline=(255, 0, 255))
    for s in shut:
        x, z = at(s["x"], s["z"])
        g.rectangle([x - 4, z - 4, x + 4, z + 4], outline=(255, 0, 0))
    for n, q in GATES.items():
        x, z = at(*q)
        g.ellipse([x - 6, z - 6, x + 6, z + 6], outline=(0, 255, 255))
        g.text((x + 7, z - 12), n, fill=(0, 255, 255))
    p.save(to)


if __name__ == "__main__":
    main()
