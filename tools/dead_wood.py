#!/usr/bin/env python3
"""Shot-up trees for a muddy field (assets/env/trench/wood.glb, scripts/battle/trench_view.gd).

    python3 tools/dead_wood.py [out.glb]

(numpy and fast-simplification.) Every tree is one solid: trunk, roots and what
is left of its branches are fat lines that run into each other, bent, fluted and
torn off at the ends. That is turned into a surface, thinned out to a thousand
triangles or so, and gets its bark laid round each limb. Vertex colours as the
shader wants them: red = how much light gets there, green = mud.
"""
import json
import struct
import sys

import fast_simplification
import numpy as np

OUT = sys.argv[1] if len(sys.argv) > 1 else "assets/env/trench/wood.glb"
BARK = 0.95        # metres one bark picture is wide and high
UP = np.array([0.0, 1.0, 0.0])


# ------------------------------------------------------------------ noise

class Noise:
    def __init__(self, seed):
        self.t = np.random.default_rng(seed).random((32, 32, 32)).astype(np.float32)

    def __call__(self, p, f):
        q = p * f + 100.0
        i = np.floor(q).astype(np.int32)
        u = (q - i).astype(np.float32)
        u = u * u * (3 - 2 * u)
        i &= 31
        j = (i + 1) & 31
        x0, y0, z0 = i[..., 0], i[..., 1], i[..., 2]
        x1, y1, z1 = j[..., 0], j[..., 1], j[..., 2]
        a, b, c = u[..., 0], u[..., 1], u[..., 2]
        t = self.t
        lo = (t[x0, y0, z0] * (1 - a) + t[x1, y0, z0] * a) * (1 - b) + (t[x0, y1, z0] * (1 - a) + t[x1, y1, z0] * a) * b
        hi = (t[x0, y0, z1] * (1 - a) + t[x1, y0, z1] * a) * (1 - b) + (t[x0, y1, z1] * (1 - a) + t[x1, y1, z1] * a) * b
        return (lo * (1 - c) + hi * c) * 2 - 1


# ------------------------------------------------------------------ the solid

def unit(v):
    v = np.asarray(v, float)
    return v / max(1e-9, np.linalg.norm(v))


class Limb:
    """A fat line. pts: [x, y, z, radius]. flute: how deep it is grooved. torn: it
    ends in splinters that long (0 = it runs out to its last radius)."""

    def __init__(self, pts, flute=0.0, torn=0.0, join=0.14, lobes=5, slant=(0, 0)):
        self.p = np.array(pts, float)
        d = np.linalg.norm(np.diff(self.p[:, :3], axis=0), axis=1)
        self.s = np.concatenate([[0], np.cumsum(d)])
        self.flute, self.torn, self.join, self.lobes, self.slant = flute, torn, join, lobes, slant

    def frame(self, k):
        way = unit(self.p[k + 1, :3] - self.p[k, :3])
        side = unit(np.cross(way, [0.0, 0.0, 1.0]) if abs(way[2]) < 0.9 else np.cross(way, [1.0, 0.0, 0.0]))
        return way, side, np.cross(way, side)

    def near(self, p):
        """distance to its skin, how far along it, the radius there, the angle round it"""
        best = np.full(p.shape[:-1], 1e9)
        along = np.zeros_like(best)
        rad = np.ones_like(best)
        turn = np.zeros_like(best)
        for k in range(len(self.p) - 1):
            a, b = self.p[k], self.p[k + 1]
            ab = b[:3] - a[:3]
            w = p - a[:3]
            t = np.clip(w @ ab / (ab @ ab), 0, 1)
            off = w - t[..., None] * ab
            r = a[3] + (b[3] - a[3]) * t
            d = np.linalg.norm(off, axis=-1) - r
            m = d < best
            _, side, over = self.frame(k)
            best = np.where(m, d, best)
            along = np.where(m, self.s[k] + t * (self.s[k + 1] - self.s[k]), along)
            rad = np.where(m, r, rad)
            turn = np.where(m, np.arctan2(off @ over, off @ side), turn)
        return best, along, rad, turn


class Tree:
    def __init__(self, seed, limbs, holes=(), gnarl=0.05, tris=1000, box=None):
        self.limbs, self.holes, self.gnarl, self.tris = limbs, holes, gnarl, tris
        self.n = Noise(seed)
        self.box = box

    def bark(self, p, whole=False):
        """The solid; whole: before anything was torn off it."""
        out = None
        for l in self.limbs:
            d, s, r, th = l.near(p)
            if l.flute:
                low = 1 + 1.6 * np.exp(-s / 0.8)
                d = d - r * l.flute * low * (np.cos(l.lobes * th + 1.3 * np.sin(s * 0.9)) * 0.6 + np.cos((l.lobes + 4) * th - s * 0.7) * 0.4)
            if l.torn and not whole:
                d = np.maximum(d, self.tear(l, p))
            if out is None:
                out = d
            else:
                h = np.clip(0.5 + 0.5 * (out - d) / l.join, 0, 1)
                out = out * (1 - h) + d * h - l.join * h * (1 - h)
        return out + self.gnarl * self.n(p, 1.7) + self.gnarl * 0.5 * self.n(p * [1, 0.45, 1], 5.0)

    def tear(self, l, p):
        """> 0 where the end of that limb has been torn off: splinters, long along
        the grain and thin across it."""
        way, side, over = l.frame(len(l.p) - 2)
        r = l.p[-1, 3]
        w = p - l.p[-1, :3]
        u, v, y = w @ side, w @ over, w @ way
        q = np.stack([u, v, np.zeros_like(u) + l.s[-1]], -1)
        f = 0.62 / max(0.05, r)
        jag = 1 - 2.2 * np.abs(self.n(q, 1.9 * f)) + 0.45 * self.n(q, 4.6 * f)
        d = (y - l.torn * (jag - 0.9) - l.slant[0] * u - l.slant[1] * v) * 0.3
        return np.where(y < -l.torn * 2.4 - r * 2, -1e9, d)

    def hollow(self, p):
        """> 0 in what has been burnt out of it"""
        out = np.full(p.shape[:-1], -1e9)
        for c, r, s in self.holes:
            w = (p - np.array(c)) / np.array(s)
            out = np.maximum(out, (r + 0.06 * self.n(p, 3.1) - np.linalg.norm(w, axis=-1)) * min(s))
        return out

    def __call__(self, p):
        return np.maximum(self.bark(p), self.hollow(p))


# ------------------------------------------------------------------ its surface

def surface(f, lo, hi, h):
    """Surface nets: a point in every cell the skin goes through."""
    n = np.ceil((hi - lo) / h).astype(int) + 1
    ax = [lo[i] + np.arange(n[i]) * h for i in range(3)]
    val = np.empty(n, np.float32)
    for i in range(0, n[0], 8):
        g = np.stack(np.meshgrid(ax[0][i:i + 8], ax[1], ax[2], indexing="ij"), -1)
        val[i:i + 8] = f(g)
    val[0], val[-1], val[:, 0], val[:, -1], val[:, :, 0], val[:, :, -1] = 1, 1, 1, 1, 1, 1
    inside = val < 0
    m = np.array(n) - 1
    hit = np.zeros(m)
    at = np.zeros((*m, 3))
    corner = [(a, b, c) for a in (0, 1) for b in (0, 1) for c in (0, 1)]
    for a in corner:
        for k in range(3):
            if a[k]:
                continue
            b = list(a)
            b[k] = 1
            sa = tuple(slice(a[i], a[i] + m[i]) for i in range(3))
            sb = tuple(slice(b[i], b[i] + m[i]) for i in range(3))
            cross = inside[sa] != inside[sb]
            va, vb = val[sa], val[sb]
            t = np.where(cross, va / np.where(va == vb, 1, va - vb), 0)
            hit += cross
            for i in range(3):
                at[..., i] += np.where(cross, a[i] + (t if i == k else 0), 0)
    cells = hit > 0
    num = np.full(m, -1)
    num[cells] = np.arange(cells.sum())
    idx = np.argwhere(cells)
    pts = lo + (idx + at[cells] / hit[cells][:, None]) * h
    faces = []
    for k in range(3):
        i, j = (k + 1) % 3, (k + 2) % 3
        sa = [slice(1, m[q]) for q in range(3)]
        sa[k] = slice(0, m[k])
        sb = list(sa)
        sb[k] = slice(1, m[k] + 1)
        a, b = inside[tuple(sa)], inside[tuple(sb)]
        for way in (0, 1):
            e = np.argwhere((a & ~b) if way == 0 else (~a & b))
            base = np.zeros_like(e)
            for q in range(3):
                base[:, q] = e[:, q] + (0 if q == k else 1)
            di = np.eye(3, dtype=int)[i]
            dj = np.eye(3, dtype=int)[j]
            q4 = [num[tuple((base - di * u - dj * v).T)] for u, v in ((0, 0), (1, 0), (1, 1), (0, 1))]
            if way:
                q4 = q4[::-1]
            faces.append(np.stack([q4[0], q4[1], q4[2]], 1))
            faces.append(np.stack([q4[0], q4[2], q4[3]], 1))
    return pts, np.concatenate(faces)


def grow(tree, h=0.05):
    lo = np.min([l.p[:, :3].min(0) - l.p[:, 3].max() * 1.7 - 0.2 for l in tree.limbs], 0)
    hi = np.max([l.p[:, :3].max(0) + l.p[:, 3].max() * 1.7 + 0.2 + UP * l.torn * 0.6 for l in tree.limbs], 0)
    lo[1] = max(lo[1], -0.32)
    p, f = surface(tree, lo, hi, h)
    keep = biggest(p, f)
    p, f = keep
    v, t = fast_simplification.simplify(p.astype(np.float32), f.astype(np.int32), target_count=tree.tris, agg=4)
    v, t = biggest(v.astype(float), t)
    # (nothing is ever seen of what is under the ground)
    c = v[t]
    t = t[~((c[..., 1] < -0.22).all(1))]
    return v, t


def biggest(p, f):
    """Without the crumbs that hang in the air."""
    root = np.arange(len(p))
    while True:
        low = np.minimum.reduce([root[f[:, 0]], root[f[:, 1]], root[f[:, 2]]])
        new = root.copy()
        for k in range(3):
            np.minimum.at(new, f[:, k], low)
        new = new[new]
        if (new == root).all():
            break
        root = new
    ids, n = np.unique(root[f[:, 0]], return_counts=True)
    f = f[root[f[:, 0]] == ids[n.argmax()]]
    used, back = np.unique(f, return_inverse=True)
    return p[used], back.reshape(-1, 3)


def dress(tree, v, t):
    """[(material, positions, normals, uvs, colours, indices)]"""
    e = 0.03
    g = np.stack([tree(v + d) - tree(v - d) for d in np.eye(3) * e], -1)
    nrm = g / np.maximum(np.linalg.norm(g, axis=1, keepdims=True), 1e-6)
    # Light: how far it is to the next thing, looking out.
    open_ = np.clip(tree(v + nrm * 0.22) / 0.2, 0, 1) * 0.6 + np.clip(tree(v + nrm * 0.6 + UP * 0.1) / 0.5, 0, 1) * 0.4
    n = tree.n
    mud = np.clip(1.15 - v[:, 1] / 0.75 + 0.5 * n(v, 1.3), 0, 1)
    # (bare wood: well inside of where the bark was)
    raw = tree.bark(v, True) < -0.03
    each = [l.near(v) for l in tree.limbs]
    own = np.argmin(np.stack([d[0] / 1.0 for d in each], 0), 0)
    out = []
    # (torn wood: a strip of the plank picture, along the grain)
    face_raw = raw[t].sum(1) >= 2
    for mat, pick in (("trench_log", ~face_raw), ("trench_wood", face_raw)):
        verts, keys, tri = [], {}, []
        for f in t[pick]:
            limb = np.bincount(own[f]).argmax()
            _, s, _, th = each[limb]
            l = tree.limbs[limb]
            r = float(np.median(l.p[: max(2, len(l.p) // 2 + 1), 3]))
            times = max(1, round(2 * np.pi * r / BARK))
            u = th[f] / (2 * np.pi)
            u = u - np.round(u - u[0])
            row = []
            for i, k in enumerate(f):
                if mat == "trench_log":
                    uv = (round(float(u[i] * times), 4), round(float(s[k] / BARK + limb * 0.37), 4))
                else:
                    w = v[k]
                    uv = (round(0.375 + 0.04 * float(np.sin(w[0] * 9 + 1) * 0.6 + np.sin(w[2] * 11) * 0.4), 4), round(0.91 + 0.08 * float(np.sin(w[1] * 2.1)), 4))
                key = (int(k), uv)
                if key not in keys:
                    keys[key] = len(verts)
                    light = 0.35 + 0.6 * open_[k]
                    verts.append((v[k], nrm[k], uv, (light if mat == "trench_log" else light * 0.72, mud[k], 0, 1)))
                row.append(keys[key])
            if len(set(row)) == 3:
                tri.append(row)
        if tri:
            out.append((mat, *[np.array([q[i] for q in verts], np.float32) for i in range(4)], np.array(tri)))
    return out


# ------------------------------------------------------------------ the trees

def roots(rng, n, r, reach=(1.1, 1.9), high=(0.35, 0.8), at=(0, 0), start=None, skip=()):
    out = []
    a0 = rng.random() * 6.28 if start is None else start
    for k in range(n):
        if k in skip:
            continue
        a = a0 + 6.28 * k / n + rng.uniform(-0.35, 0.35)
        far = rng.uniform(*reach)
        h = rng.uniform(*high)
        w = np.array([np.cos(a), np.sin(a)])
        b = np.array([-w[1], w[0]]) * rng.uniform(-0.45, 0.45)
        pts = []
        # (it goes under at a flat angle, thinner and thinner: no blunt end stands on the ground)
        for t in (0.0, 0.16, 0.33, 0.52, 0.74, 1.0):
            xz = np.array(at) + w * (r * 0.35 + far * 1.15 * t) + b * t * t * 1.4
            thick = r * (0.55 * (1 - t) ** 1.5 + 0.1)
            y = h * (1 - t) ** 2.8 + 0.03 * (1 - t) - thick * (0.15 + 1.0 * t * t)
            pts.append([xz[0], y, xz[1], thick])
        out.append(Limb(pts, join=0.26))
    return out


def stick(rng, frm, way, long, r, bend=0.2, torn=0.16, join=0.1):
    """A branch, broken off."""
    way = unit(way)
    p = np.array(frm, float)
    out = []
    n = 4
    for k in range(n + 1):
        t = k / n
        out.append([*p, r * (1 - 0.55 * t)])
        way = unit(way + rng.normal(0, bend, 3) * [1, 0.6, 1] + UP * 0.05)
        p = p + way * long / n
    return Limb(out, torn=torn, join=join)


def trunk(rng, high, r, sway=0.12, taper=0.5, lean=(0, 0), torn=0.6, slant=(0, 0), flute=0.055, lobes=5):
    pts = []
    n = max(3, int(high / 0.8))
    ph = rng.random(2) * 6.28
    for k in range(n + 1):
        t = k / n
        y = high * t
        pts.append([lean[0] * y + sway * np.sin(ph[0] + y * 0.75) - sway * np.sin(ph[0]), y - 0.3 * (k == 0),
                    lean[1] * y + sway * np.sin(ph[1] + y * 0.6) - sway * np.sin(ph[1]), r * (1 - taper * t)])
    return Limb(pts, flute=flute, torn=torn, slant=slant, lobes=lobes)


def on(l, y):
    """The middle of a trunk that high up, and its radius."""
    k = int(np.clip(np.searchsorted(l.p[:, 1], y) - 1, 0, len(l.p) - 2))
    t = (y - l.p[k, 1]) / (l.p[k + 1, 1] - l.p[k, 1])
    return l.p[k] + (l.p[k + 1] - l.p[k]) * t


def branches(rng, l, ys, long, r, up=0.35, torn=0.16):
    out = []
    a = rng.random() * 6.28
    for y in ys:
        a += 2.4 + rng.uniform(-0.6, 0.6)
        c = on(l, y)
        w = np.array([np.cos(a), up + rng.uniform(-0.25, 0.25), np.sin(a)])
        out.append(stick(rng, c[:3], w, rng.uniform(*long), min(rng.uniform(*r), c[3] * 0.6), bend=0.24, torn=torn))
    return out


def trees():
    R = np.random.default_rng
    out = {}
    g = R(11)
    t = trunk(g, 9.3, 0.43, sway=0.16, taper=0.62, torn=0.75, slant=(1.4, 0.4))
    out["trunk_tall"] = Tree(11, [t] + roots(g, 6, 0.43, reach=(0.8, 1.35)) + branches(g, t, (3.4, 4.6, 5.3, 6.1, 6.9, 7.6, 8.3), (0.7, 2.3), (0.09, 0.15)), tris=1020)
    g = R(23)
    t = trunk(g, 6.4, 0.44, sway=0.13, taper=0.42, torn=0.9, slant=(-1.7, 0.8), lobes=4)
    out["trunk_high"] = Tree(23, [t] + roots(g, 5, 0.46, reach=(0.8, 1.4)) + branches(g, t, (2.9, 3.9, 4.6, 5.1), (0.6, 1.9), (0.1, 0.16)), tris=900)
    g = R(31)
    t = trunk(g, 5.1, 0.31, sway=0.24, taper=0.55, torn=0.4, lobes=3, flute=0.045)
    fork = on(t, 3.7)
    out["trunk_thin"] = Tree(31, [t, stick(g, fork[:3], [0.7, 1.0, 0.25], 2.0, 0.15, bend=0.16, torn=0.3)] + roots(g, 4, 0.32, reach=(0.7, 1.15), high=(0.25, 0.5))
                             + branches(g, t, (2.3, 3.0, 3.4, 4.3), (0.6, 1.6), (0.07, 0.11)), tris=700)
    g = R(43)
    t = trunk(g, 3.5, 0.44, sway=0.09, taper=0.2, torn=1.15, slant=(2.1, -0.7), lobes=5, flute=0.07)
    out["trunk_mid"] = Tree(43, [t] + roots(g, 6, 0.46, reach=(0.8, 1.35)) + branches(g, t, (2.0,), (0.7, 1.1), (0.14, 0.17)), tris=740)
    g = R(53)
    t = trunk(g, 1.25, 0.47, sway=0.02, taper=0.1, torn=0.55, slant=(0.7, 0.9), flute=0.085, lobes=6)
    out["trunk_low"] = Tree(53, [t] + roots(g, 6, 0.52, reach=(0.8, 1.7), high=(0.3, 0.6)), holes=[((0.03, 1.35, 0.0), 1.0, (0.27, 0.75, 0.24))], tris=570)

    # Snapped halfway: its top hangs by a strip of itself, the tip down in the mud.
    g = R(61)
    t = trunk(g, 3.3, 0.42, sway=0.08, taper=0.2, torn=0.8, slant=(-1.5, 0.0), lobes=5)
    c = on(t, 3.0)
    hang = Limb([[c[0] + 0.16, 3.02, c[2], 0.17], [c[0] + 0.52, 3.12, c[2] + 0.05, 0.27], [c[0] + 1.15, 2.4, c[2] + 0.18, 0.31], [c[0] + 1.95, 1.3, c[2] + 0.36, 0.26], [c[0] + 2.85, 0.06, c[2] + 0.5, 0.19], [c[0] + 3.2, -0.3, c[2] + 0.55, 0.16]], flute=0.05, join=0.08)
    out["trunk_snapped"] = Tree(61, [t, hang] + roots(g, 5, 0.45)
                                + [stick(g, hang.p[2, :3], [0.4, 0.9, 0.5], 1.0, 0.09), stick(g, hang.p[3, :3], [0.7, 0.35, -0.8], 1.3, 0.09), stick(g, hang.p[3, :3], [0.2, 0.1, 1.0], 0.8, 0.08)], tris=1020)
    # Split down the middle by a hit: two halves going apart.
    g = R(71)
    t = trunk(g, 1.7, 0.47, sway=0.03, taper=0.12, torn=0.0, lobes=6, flute=0.07)
    a = Limb([[-0.1, 1.2, 0.0, 0.33], [-0.3, 2.3, 0.03, 0.27], [-0.72, 3.7, 0.12, 0.23], [-1.05, 5.0, 0.22, 0.18]], torn=0.7, flute=0.05, join=0.2, slant=(1.0, 0))
    b = Limb([[0.12, 1.2, 0.0, 0.31], [0.42, 2.1, -0.05, 0.25], [0.95, 2.95, -0.12, 0.21]], torn=0.75, flute=0.05, join=0.2, slant=(-1.4, 0.4))
    out["trunk_split"] = Tree(71, [t, a, b] + roots(g, 6, 0.48) + [stick(g, a.p[2, :3], [-0.8, 0.5, 0.6], 1.1, 0.1), stick(g, a.p[2, :3], [0.5, 0.5, -0.8], 0.7, 0.09)],
                              holes=[((0.02, 2.15, 0.0), 1.0, (0.13, 0.85, 0.6))], tris=940)
    # Leaning hard: the ground has let go of it on one side.
    g = R(83)
    t = trunk(g, 5.2, 0.38, sway=0.1, taper=0.5, lean=(0.5, 0.06), torn=0.7, slant=(0.6, 0.6))
    up = [Limb([[-0.1, 0.35, z0 * 0.3, 0.2], [-0.5, 0.52, z0, 0.15], [-0.95, 0.42 + abs(z0) * 0.2, z0 * 1.7, 0.1], [-1.35, 0.1, z0 * 2.1, 0.06]], join=0.24) for z0 in (-0.38, 0.05, 0.42)]
    out["trunk_lean"] = Tree(83, [t] + up + roots(g, 5, 0.42, reach=(0.9, 1.5), high=(0.2, 0.45), start=0.0, skip=(2, 3)) + branches(g, t, (2.8, 3.6, 4.4), (0.5, 1.7), (0.08, 0.13), up=0.6), tris=860)
    # Blown over: it lies there with its roots in the air.
    g = R(97)
    t = Limb([[-0.15, 0.86, 0, 0.44], [0.9, 0.72, 0.04, 0.38], [2.3, 0.5, -0.05, 0.34], [3.8, 0.33, 0.1, 0.29], [5.4, 0.24, 0.02, 0.23]], flute=0.055, torn=0.7, slant=(0.8, 0.5))
    plate = []
    for k in range(9):
        a = 6.28 * k / 9 + g.uniform(-0.25, 0.25)
        far = g.uniform(0.75, 1.35)
        y1, z1 = np.sin(a), np.cos(a)
        back = g.uniform(-0.75, -0.2)
        plate.append(Limb([[-0.05, 0.9, 0, 0.3], [-0.3, 0.9 + y1 * far * 0.42, z1 * far * 0.42, 0.17], [-0.42 + back * 0.4, 0.9 + y1 * far * 0.8, z1 * far * 0.8, 0.1], [-0.42 + back, max(-0.2, 0.9 + y1 * far * 1.12), z1 * far * 1.12, 0.05]], join=0.2))
    clod = Limb([[-0.28, 0.72, -0.3, 0.42], [-0.3, 0.74, 0.3, 0.4]], join=0.25)
    out["trunk_fallen"] = Tree(97, [t, clod] + plate + [stick(g, t.p[2, :3], [0.35, 0.9, 0.5], 1.4, 0.1), stick(g, t.p[3, :3], [0.5, 0.55, -0.8], 1.1, 0.09), stick(g, t.p[3, :3], [0.3, 0.9, 0.2], 0.7, 0.08)], gnarl=0.06, tris=1110)
    # A bare stub on a wide foot, burnt hollow.
    g = R(101)
    t = trunk(g, 2.2, 0.56, sway=0.03, taper=0.34, torn=0.85, slant=(-0.8, 1.2), flute=0.1, lobes=6)
    out["trunk_stub"] = Tree(101, [t] + roots(g, 7, 0.6, reach=(1.0, 1.8), high=(0.5, 0.95)), holes=[((0.12, 1.75, 0.18), 1.0, (0.24, 0.95, 0.26))], tris=780)
    return out


# ------------------------------------------------------------------ the file

def write(path, meshes):
    names = ["trench_log", "trench_wood"]
    j = {"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": list(range(len(meshes)))}], "nodes": [], "meshes": [], "accessors": [], "bufferViews": [],
         "materials": [{"name": n, "doubleSided": True, "pbrMetallicRoughness": {"metallicFactor": 0, "roughnessFactor": 0.8}} for n in names]}
    blob = bytearray()

    def put(a, kind, ctype, target, norm=False):
        while len(blob) % 4:
            blob.append(0)
        j["bufferViews"].append({"buffer": 0, "byteOffset": len(blob), "byteLength": a.nbytes, "target": target})
        acc = {"bufferView": len(j["bufferViews"]) - 1, "componentType": ctype, "count": len(a), "type": kind}
        if kind == "VEC3":
            acc["min"], acc["max"] = a.min(0).tolist(), a.max(0).tolist()
        if norm:
            acc["normalized"] = True
        blob.extend(a.tobytes())
        j["accessors"].append(acc)
        return len(j["accessors"]) - 1

    for name, parts in meshes.items():
        prims = []
        for mat, p, n, uv, col, tri in parts:
            prims.append({"material": names.index(mat), "indices": put(tri.astype(np.uint16).reshape(-1), "SCALAR", 5123, 34963),
                          "attributes": {"POSITION": put(p, "VEC3", 5126, 34962), "NORMAL": put(n, "VEC3", 5126, 34962), "TEXCOORD_0": put(uv, "VEC2", 5126, 34962),
                                         "COLOR_0": put((np.clip(col, 0, 1) * 65535).astype(np.uint16), "VEC4", 5123, 34962, True)}})
        j["nodes"].append({"name": name, "mesh": len(j["meshes"])})
        j["meshes"].append({"name": name, "primitives": prims})
    while len(blob) % 4:
        blob.append(0)
    j["buffers"] = [{"byteLength": len(blob)}]
    head = json.dumps(j, separators=(",", ":")).encode()
    head += b" " * (-len(head) % 4)
    with open(path, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, 28 + len(head) + len(blob)))
        f.write(struct.pack("<II", len(head), 0x4E4F534A) + head)
        f.write(struct.pack("<II", len(blob), 0x004E4942) + bytes(blob))


if __name__ == "__main__":
    done = {}
    for name, tree in trees().items():
        v, t = grow(tree)
        done[name] = dress(tree, v, t)
        print(name, len(t), "triangles", sum(len(d[1]) for d in done[name]), "corners", v.min(0).round(2), v.max(0).round(2))
    write(OUT, done)
