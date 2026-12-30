#!/usr/bin/env python3
"""One of the engineers' charges with its lid off (assets/env/mine/tin.glb):
the tin, the clock in it with its rings and pins, the explosive, the detonator,
and the cutters that go at its wires. RunTin puts the pieces together.

    python3 tools/tin_mesh.py

Everything is in metres and lies where it belongs in the tin: x to the right,
y up, z out of it. What moves lies on the origin. The colours of the corners:
red how much light gets there (rays are cast for it), green 1 where nothing has
rubbed the edge bare, blue 0 where there is other paint on it.
Needs numpy, scipy and numba.
"""
import json
import math
import os
import struct

import numba as nb
import numpy as np
from scipy.spatial import Delaunay

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TO = os.path.join(HERE, "assets", "env", "mine", "tin.glb")

CLOCK = (-0.047, -0.016)            # the middle of the rings
RINGS = {2: (0.0375, 0.0265), 3: (0.0375, 0.0295, 0.0215)}
DEEP = ((0.0140, 0.0210), (0.0215, 0.0285), (0.0290, 0.0360))     # from where to where each ring is thick
NOTCH = 0.0098
NOTCH_DEEP = 0.0060
TAU = math.tau


class Piece:
    """Triangles with a normal and a colour at every corner."""

    def __init__(self):
        self.p, self.n, self.c = [], [], []

    def tri(self, p, n, c=(1.0, 1.0, 1.0)):
        p = np.asarray(p, float)
        n = np.asarray(n, float)
        if n.ndim == 1:
            n = np.tile(n, (3, 1))
        c = np.asarray(c, float)
        if c.ndim == 1:
            c = np.tile(c, (3, 1))
        if np.dot(np.cross(p[1] - p[0], p[2] - p[0]), n.sum(0)) < 0:
            p, n, c = p[[0, 2, 1]], n[[0, 2, 1]], c[[0, 2, 1]]
        self.p.append(p)
        self.n.append(n)
        self.c.append(c)

    def quad(self, p, n, c=(1.0, 1.0, 1.0)):
        n = np.asarray(n, float)
        if n.ndim == 1:
            n = np.tile(n, (4, 1))
        c = np.asarray(c, float)
        if c.ndim == 1:
            c = np.tile(c, (4, 1))
        for k in ([0, 1, 2], [0, 2, 3]):
            q = [p[i] for i in k]
            if np.linalg.norm(np.cross(np.subtract(q[1], q[0]), np.subtract(q[2], q[0]))) > 1e-14:
                self.tri(q, n[k], c[k])

    def add(self, other, m=None, at=(0, 0, 0)):
        for p, n, c in zip(other.p, other.n, other.c):
            if m is not None:
                p, n = p @ m.T, n @ m.T
            self.p.append(p + np.asarray(at, float))
            self.n.append(n)
            self.c.append(c)
        return self

    # ------------------------------------------------------------ shapes

    def lathe(self, line, seg=48, at=(0, 0, 0), m=None, colour=None, soft=False):
        """[[how far out, how high], ...] turned round y, outside on the right as it goes up."""
        out = Piece()
        line = np.asarray(line, float)
        d = np.diff(line, axis=0)
        nn = np.stack([d[:, 1], -d[:, 0]], 1)
        nn /= np.maximum(np.linalg.norm(nn, axis=1, keepdims=True), 1e-12)
        a = np.arange(seg + 1) * TAU / seg
        s, c = np.sin(a), np.cos(a)
        for i in range(len(line) - 1):
            n0 = n1 = nn[i]
            if soft:
                n0 = nn[i] + nn[max(i - 1, 0)]
                n1 = nn[i] + nn[min(i + 1, len(nn) - 1)]
                n0, n1 = n0 / np.linalg.norm(n0), n1 / np.linalg.norm(n1)
            r0, h0 = line[i]
            r1, h1 = line[i + 1]
            for k in range(seg):
                p = [(s[k] * r0, h0, c[k] * r0), (s[k + 1] * r0, h0, c[k + 1] * r0), (s[k + 1] * r1, h1, c[k + 1] * r1), (s[k] * r1, h1, c[k] * r1)]
                n = [(s[k] * n0[0], n0[1], c[k] * n0[0]), (s[k + 1] * n0[0], n0[1], c[k + 1] * n0[0]), (s[k + 1] * n1[0], n1[1], c[k + 1] * n1[0]), (s[k] * n1[0], n1[1], c[k] * n1[0])]
                col = (1, 1, 1) if colour is None else [colour(q) for q in p]
                out.quad(p, n, col)
        return self.add(out, m, at)

    def plate(self, line, z0, z1, bevel=0.0005, worn=0.35, mid=None, back=False, gap=0.0):
        """A flat piece with that outline (seen from its middle every corner is in sight).
        gap: how far apart the points on its face are, where the shade has to show on it."""
        line = np.asarray(line, float)
        o = np.roll(line, -1, 0)
        if (line[:, 0] * o[:, 1] - line[:, 1] * o[:, 0]).sum() < 0:
            line = line[::-1]
        d = np.roll(line, -1, 0) - line
        e = np.stack([d[:, 1], -d[:, 0]], 1)
        e /= np.maximum(np.linalg.norm(e, axis=1, keepdims=True), 1e-12)
        both = e + np.roll(e, 1, 0)
        both /= np.maximum(np.linalg.norm(both, axis=1, keepdims=True), 1e-9)
        k = np.maximum((both * e).sum(1, keepdims=True), 0.5)
        inner = line - both * bevel / k
        mid = line.mean(0) if mid is None else np.asarray(mid, float)
        up = np.array([0, 0, 1.0])
        n = len(line)
        rub = (1.0, 1.0 - worn, 1.0)
        for i in range(n):
            j = (i + 1) % n
            A, B = (np.append(v if v.dot(e[i]) > 0.8 else e[i], 0.0) for v in (both[i], both[j]))
            self.quad([(*line[i], z0), (*line[j], z0), (*line[j], z1 - bevel), (*line[i], z1 - bevel)], [A, B, B, A], [(1, 1, 1), (1, 1, 1), rub, rub])
            if bevel > 0.0:
                self.quad([(*line[i], z1 - bevel), (*line[j], z1 - bevel), (*inner[j], z1), (*inner[i], z1)], [A * 0.7 + up * 0.7, B * 0.7 + up * 0.7, B * 0.5 + up * 0.85, A * 0.5 + up * 0.85], [(1, 1 - worn * 2, 1)] * 4)
            if gap <= 0.0:
                self.tri([(*mid, z1), (*inner[i], z1), (*inner[j], z1)], up, [(1, 1, 1), rub, rub])
            if back:
                self.tri([(*mid, z0), (*line[i], z0), (*line[j], z0)], -up)
        if gap > 0.0:
            lo, hi = inner.min(0), inner.max(0)
            grid = np.stack(np.meshgrid(np.arange(lo[0] + gap / 2, hi[0], gap), np.arange(lo[1] + gap / 2, hi[1], gap)), -1).reshape(-1, 2)
            grid = grid[_inside(grid, inner)]
            grid = grid[np.linalg.norm(grid[:, None] - inner[None], axis=2).min(1) > gap * 0.45]
            pts = np.vstack([inner, grid])
            of = Delaunay(pts).simplices
            of = of[_inside(pts[of].mean(1), inner)]
            for t in of:
                self.tri([(*pts[i], z1) for i in t], up, [rub if i < n else (1, 1, 1) for i in t])
        return self

    def band(self, left, right, z0, z1, bevel=0.0004, worn=0.3, ends=True):
        """A flat strip between two lines of the same length."""
        left, right = np.asarray(left, float), np.asarray(right, float)
        up = np.array([0, 0, 1.0])

        def side(line, other):
            t = np.gradient(line, axis=0)
            nrm = np.stack([t[:, 1], -t[:, 0]], 1)
            nrm /= np.maximum(np.linalg.norm(nrm, axis=1, keepdims=True), 1e-12)
            return np.where(((line - other) * nrm).sum(1, keepdims=True) < 0, -nrm, nrm)

        nl, nr = side(left, right), side(right, left)
        il, ir = left - nl * bevel, right - nr * bevel
        rub = (1.0, 1.0 - worn, 1.0)
        for i in range(len(left) - 1):
            j = i + 1
            for line, inn, nn in ((left, il, nl), (right, ir, nr)):
                A, B = np.append(nn[i], 0.0), np.append(nn[j], 0.0)
                self.quad([(*line[i], z0), (*line[j], z0), (*line[j], z1 - bevel), (*line[i], z1 - bevel)], [A, B, B, A], [(1, 1, 1), (1, 1, 1), rub, rub])
                self.quad([(*line[i], z1 - bevel), (*line[j], z1 - bevel), (*inn[j], z1), (*inn[i], z1)], [A * 0.7 + up * 0.7, B * 0.7 + up * 0.7, up, up], [(1, 1 - worn * 2, 1)] * 4)
            self.quad([(*il[i], z1), (*ir[i], z1), (*ir[j], z1), (*il[j], z1)], up, [rub] * 4)
        if ends:
            for i, w in ((0, -1.0), (len(left) - 1, 1.0)):
                t = (left[-1] - left[-2]) if w > 0 else (left[1] - left[0])
                t = np.append(t / np.linalg.norm(t), 0.0) * w
                self.quad([(*left[i], z0), (*right[i], z0), (*right[i], z1), (*left[i], z1)], t, [(1, 1, 1), (1, 1, 1), rub, rub])
        return self

    def block(self, lo, hi, bevel=0.0005, worn=0.35):
        lo, hi = np.asarray(lo, float), np.asarray(hi, float)
        self.plate([(lo[0], lo[1]), (hi[0], lo[1]), (hi[0], hi[1]), (lo[0], hi[1])], lo[2], hi[2], bevel, worn=worn)
        return self

    def tube(self, pts, r, sides=8, caps=True, flat=1.0, side=None, colour=(1, 1, 1)):
        """A round bar through those points; r may go from point to point, flat squeezes it."""
        pts = np.asarray(pts, float)
        r = np.broadcast_to(np.asarray(r, float), (len(pts),))
        t = np.gradient(pts, axis=0)
        t /= np.linalg.norm(t, axis=1, keepdims=True)
        u = np.zeros_like(pts)
        first = np.asarray(side if side is not None else ((0, 1, 0) if abs(t[0][1]) < 0.9 else (1, 0, 0)), float)
        for i in range(len(pts)):
            first = first - t[i] * first.dot(t[i])
            first /= np.linalg.norm(first)
            u[i] = first
        v = np.cross(t, u)
        a = np.arange(sides + 1) * TAU / sides
        ring = [pts[i] + (np.outer(np.cos(a) * flat, u[i]) + np.outer(np.sin(a), v[i])) * r[i] for i in range(len(pts))]
        nrm = [np.outer(np.cos(a), u[i]) + np.outer(np.sin(a) * flat, v[i]) for i in range(len(pts))]
        for i in range(len(pts) - 1):
            for k in range(sides):
                self.quad([ring[i][k], ring[i][k + 1], ring[i + 1][k + 1], ring[i + 1][k]], [nrm[i][k], nrm[i][k + 1], nrm[i + 1][k + 1], nrm[i + 1][k]], colour)
        if caps:
            for i, w in ((0, -1.0), (len(pts) - 1, 1.0)):
                for k in range(sides):
                    self.tri([pts[i], ring[i][k], ring[i][k + 1]], t[i] * w, colour)
        return self


def _inside(p, line):
    a, b = line, np.roll(line, -1, 0)
    x, y = p[:, 0:1], p[:, 1:2]
    cross = (a[:, 1] > y) != (b[:, 1] > y)
    d = np.where(b[:, 1] == a[:, 1], 1e-12, b[:, 1] - a[:, 1])
    return ((cross & (x < (b[:, 0] - a[:, 0]) * (y - a[:, 1]) / d + a[:, 0])).sum(1) % 2) == 1


def _finer(ring, gap):
    out = []
    for a, b in zip(ring, np.roll(ring, -1, 0)):
        n = max(1, int(np.ceil(np.linalg.norm(b - a) / gap)))
        out += [a + (b - a) * i / n for i in range(n)]
    return np.array(out)


def turn(axis, a):
    c, s = math.cos(a), math.sin(a)
    return {"x": np.array([[1, 0, 0], [0, c, -s], [0, s, c]]), "y": np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]]), "z": np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]])}[axis]


OUT = turn("x", math.pi / 2)        # what stood up along y looks out of the tin


def rounded(hx, hy, r, n=9, mid=(0, 0)):
    out = []
    for q, (sx, sy) in enumerate(((1, 1), (-1, 1), (-1, -1), (1, -1))):
        for i in range(n):
            a = (q + i / (n - 1)) * math.pi / 2
            out.append((mid[0] + sx * (hx - r) + math.cos(a) * r, mid[1] + sy * (hy - r) + math.sin(a) * r))
    return np.array(out)


def round_(r, n, mid=(0, 0)):
    a = np.arange(n) * TAU / n
    return np.stack([mid[0] + np.cos(a) * r, mid[1] + np.sin(a) * r], 1)


def pol(r, a, mid=(0, 0)):
    """Clockwise from the top."""
    return np.stack([mid[0] + np.sin(a) * r, mid[1] + np.cos(a) * r], -1)


# ================================================================ the tin

def _wall(piece, line, ring, colour=(1, 1, 1)):
    """An outline carried along [[z, how far in], ...], outside or inside by the order."""
    c = ring
    n = len(ring)
    d = np.roll(ring, -1, 0) - np.roll(ring, 1, 0)
    out = np.stack([d[:, 1], -d[:, 0]], 1)
    out /= np.linalg.norm(out, axis=1, keepdims=True)
    for i in range(len(line) - 1):
        (z0, in0), (z1, in1) = line[i], line[i + 1]
        along = np.array([z1 - z0, in1 - in0])
        along /= np.linalg.norm(along)
        a, b = c - out * in0, c - out * in1
        for k in range(n):
            j = (k + 1) % n
            nk = np.array([*(out[k] * along[0]), along[1]])
            nj = np.array([*(out[j] * along[0]), along[1]])
            piece.quad([(*a[k], z0), (*a[j], z0), (*b[j], z1), (*b[k], z1)], [nk, nj, nj, nk], colour)


def shell():
    """Its walls are low, so that a hand gets at what is in it; the lid is the deeper half."""
    ring = rounded(0.110, 0.068, 0.022, 9)
    a, b, c = Piece(), Piece(), Piece()
    _wall(a, [(0.0, 0.0), (0.0350, 0.0), (0.0365, 0.0030), (0.0415, 0.0030), (0.0422, 0.0034), (0.0422, 0.0040)], ring)
    # inside: down the wall, a round edge, the floor
    ring = _finer(ring, 0.0055)
    lip = [(0.0422, 0.0040), (0.0418, 0.0046), (0.0370, 0.0046), (0.0320, 0.0046), (0.0260, 0.0046), (0.0200, 0.0046), (0.0140, 0.0046), (0.0105, 0.0056), (0.0080, 0.0085), (0.0072, 0.0125)]
    _wall(b, lip, ring)
    d = np.roll(ring, -1, 0) - np.roll(ring, 1, 0)
    o = np.stack([d[:, 1], -d[:, 0]], 1)
    o /= np.linalg.norm(o, axis=1, keepdims=True)
    inner = ring - o * 0.0125
    b.plate(inner, 0.0070, 0.0072, 0.0, gap=0.0055)
    # the lid, by itself: what is in front of the groove
    _wall(c, [(0.0385, 0.0010), (0.0390, 0.0), (0.0700, 0.0), (0.0722, 0.0008), (0.0738, 0.0024), (0.0745, 0.0045)], ring)
    c.plate(ring - o * 0.0045, 0.0735, 0.0745, 0.0)
    d2 = Piece()
    _wall(d2, [(0.0385, 0.0010), (0.0388, 0.0020), (0.0720, 0.0020), (0.0732, 0.0045)], ring)
    face = Piece()
    face.plate(ring - o * 0.0045, 0.0725, 0.0732, 0.0, gap=0.008)
    d2.add(face)
    for i in range(len(d2.n)):      # (seen from behind)
        z = d2.p[i][:, 2].min()
        d2.n[i] = -d2.n[i]
        d2.p[i] = d2.p[i][[0, 2, 1]]
        d2.n[i] = d2.n[i][[0, 2, 1]]
        d2.c[i] = d2.c[i][[0, 2, 1]]
    return a, b, c, d2


def fuse():
    """Screwed into the lid: a flange with two holes for the spanner, a milled ring, a cap with a slot. Out of the lid along z."""
    steel, brass = Piece(), Piece()
    steel.lathe([(0.0190, 0.0), (0.0190, 0.0030), (0.0184, 0.0038), (0.0150, 0.0040)], 64, m=OUT)
    for a in (0.6, 0.6 + math.pi):
        x, y = pol(0.0168, a)
        steel.lathe([(0.0011, 0.00405), (0.0, 0.00405)], 16, m=OUT, at=(x, y, 0.0), colour=lambda q: (0.05, 1.0, 1.0))
    n = 56 * 4
    a = np.arange(n) * TAU / n
    mill = pol(np.where(np.arange(n) % 4 < 2, 0.0148, 0.0139), a)
    brass.plate(mill, 0.0040, 0.0128, 0.0007, worn=0.5, mid=(0, 0))
    steel.lathe([(0.0128, 0.0128), (0.0128, 0.0148), (0.0125, 0.0156), (0.0116, 0.0161), (0.0, 0.0164)], 64, m=OUT)
    slot = Piece().block((-0.0085, -0.0009, 0.0150), (0.0085, 0.0009, 0.01655), 0.0)
    slot.c = [np.tile((0.06, 1.0, 1.0), (3, 1)) for _ in slot.c]
    steel.add(slot, turn("z", 0.5))
    return steel, brass


def socket():
    """The little lamp's: a ring, and two wires crossed over the glass. Out of the lid along z."""
    p = Piece()
    p.lathe([(0.0102, 0.0), (0.0102, 0.0016), (0.0094, 0.0028), (0.0084, 0.0030), (0.0079, 0.0024), (0.0077, 0.0)], 48, m=OUT)
    b = np.linspace(-math.pi / 2, math.pi / 2, 21)
    for a in (0.4, 0.4 + math.pi / 2):
        x, y = math.cos(a), math.sin(a)
        p.tube(np.column_stack([np.sin(b) * 0.0089 * x, np.sin(b) * 0.0089 * y, 0.0022 + np.cos(b) * 0.0086]), 0.00055, 8, caps=False)
    return p


# ================================================================ the clock

def screw(r, at, a=0.3):
    s = Piece()
    s.lathe([(r, 0.0), (r, r * 0.45), (r * 0.86, r * 0.62), (0.0, r * 0.66)], 20)
    m = OUT
    out = Piece().add(s, m)
    slot = Piece().block((-r * 0.82, -r * 0.12, r * 0.60), (r * 0.82, r * 0.12, r * 0.672), 0.0)
    out2 = Piece().add(slot, turn("z", a))
    out2.c = [np.tile((0.16, 1.0, 1.0), (3, 1)) for _ in out2.c]
    return Piece().add(out, None, at).add(out2, None, at)


def cog(r, teeth, z0, z1, deep=0.0016, hub=0.0022, holes=0):
    n = teeth * 6
    a = np.arange(n) * TAU / n
    k = np.arange(n) % 6
    rr = np.where((k == 1) | (k == 2) | (k == 3), r, r - deep)
    rr = np.where((k == 0) | (k == 4), r - deep * 0.15, rr)
    rr = np.where(k == 5, r - deep, rr)
    p = Piece().plate(pol(rr, a), z0, z1, 0.00025, mid=(0, 0))
    h = Piece().lathe([(hub, 0.0), (hub, 0.0012), (hub * 0.8, 0.0015), (hub * 0.45, 0.0016), (hub * 0.4, 0.0011), (0.0, 0.0011)], 20)
    return p.add(h, OUT, (0, 0, z1))


def notched(r, z0, z1):
    """A ring: a disc with one notch at the top."""
    half = NOTCH / 2
    gap = math.asin(half / r)
    a = np.linspace(gap, TAU - gap, 150)
    line = list(pol(r, a))
    foot = r - NOTCH_DEEP
    line += [(-half, foot + 0.001), (-half + 0.001, foot), (half - 0.001, foot), (half, foot + 0.001)]
    return Piece().plate(np.array(line)[::-1], z0, z1, 0.0006, worn=0.45, mid=(0, 0), gap=0.0034)


def notch_edge(r, z0, z1):
    """The bright piece let into the notch."""
    half = NOTCH / 2
    foot = r - NOTCH_DEEP
    t = 0.0013

    def path(h, f, c, top):
        out = [(-h - (0.0006 if h == half else 0.0), top), (-h, top - 0.0012), (-h, f + c)]
        for i in range(1, 6):
            b = math.pi / 2 * i / 6
            out.append((-h + c - c * math.cos(b), f + c - c * math.sin(b)))
        out.append((-h + c, f))
        return out + [(-x, y) for x, y in out[::-1]]

    outer = path(half, foot, 0.0016, r + 0.0004)
    inner = path(half - t, foot + t, 0.0010, r + 0.0004)
    return Piece().band(outer, inner, z0 - 0.0002, z1 + 0.0010, 0.0003, 0.0)


def dial(r):
    enamel, bezel, marks = Piece(), Piece(), Piece()
    n = 96
    a = np.arange(n + 1) * TAU / n
    red0 = 0.76
    rows = [0.0, 0.25, 0.5, 0.7, 0.88, 1.0]
    for i in range(n):
        f = (i + 0.5) / n
        for k in range(len(rows) - 1):
            c = (1, 1, 0.0 if red0 < f < 0.995 and rows[k] >= 0.5 and rows[k + 1] < 1.0 else 1.0)
            p = [(*pol(r * rows[k], a[i]), 0.0), (*pol(r * rows[k + 1], a[i]), 0.0), (*pol(r * rows[k + 1], a[i + 1]), 0.0), (*pol(r * rows[k], a[i + 1]), 0.0)]
            enamel.quad(p, (0, 0, 1), c)
    bezel.lathe([(r + 0.0014, -0.0030), (r + 0.0014, 0.0006), (r + 0.0010, 0.0012), (r + 0.0003, 0.0012), (r - 0.0002, 0.0003)], 72, m=OUT, soft=True)
    for i in range(24):
        big = i % 6 == 0
        w = 0.00042 if big else 0.00022
        s = Piece()
        s.quad([(-w, r * (0.72 if big else 0.85), 0.00012), (w, r * (0.72 if big else 0.85), 0.00012), (w, r * 0.955, 0.00012), (-w, r * 0.955, 0.00012)], (0, 0, 1))
        marks.add(s, turn("z", -i * TAU / 24))
    return enamel, bezel, marks


def hand():
    """One metre stands for the radius of the dial, near enough: RunTin makes it as long as it has to be."""
    p = Piece()
    long = 0.0125
    p.plate([(0.0, long), (-0.00075, long * 0.72), (-0.00042, 0.0), (-0.00075, -0.0034), (0.00075, -0.0034), (0.00042, 0.0), (0.00075, long * 0.72)], 0.0011, 0.0016, 0.00012, mid=(0, 0.003))
    p.lathe([(0.0014, 0.0004), (0.0014, 0.0020), (0.0009, 0.0025), (0.0, 0.0026)], 24, m=OUT, soft=True)
    return p


def balance():
    r = 0.0108
    wheel, spring = Piece(), Piece()
    a = np.linspace(0, TAU, 73)
    wheel.band(pol(r, a), pol(r - 0.0017, a), 0.0, 0.0016, 0.0003, 0.4, ends=False)
    for k in range(3):
        b = turn("z", k * TAU / 3 + 0.2)
        wheel.add(Piece().block((-0.0006, 0.0008, 0.0003), (0.0006, r - 0.0012, 0.0012), 0.0002), b)
    wheel.lathe([(0.0016, 0.0), (0.0016, 0.0022), (0.0008, 0.0030), (0.0, 0.0031)], 20, m=OUT)
    t = np.linspace(0, 5.5 * TAU, 170)
    rr = np.linspace(0.0017, 0.0066, 170)
    spring.tube(np.column_stack([np.sin(t) * rr, np.cos(t) * rr, np.full(170, 0.0027)]), 0.00016, 4, side=(0, 0, 1))
    return wheel, spring


def pin(ring_r, line_r):
    """Its tip on the origin, up along y; line_r: how far out all heads are from the middle."""
    long = 0.0205 + (line_r - ring_r)
    p = Piece()
    r = 0.0021
    p.lathe([(0.0, 0.0), (0.0009, 0.0002), (0.0015, 0.0011), (r, 0.0024), (r, long)], 24, soft=True)
    h = Piece()
    h.lathe([(r, long - 0.0002), (0.0046, long), (0.0050, long + 0.0005), (0.0050, long + 0.0016), (0.0043, long + 0.0020), (0.0043, long + 0.0025), (0.0050, long + 0.0029), (0.0050, long + 0.0040), (0.0045, long + 0.0046), (0.0, long + 0.0049)], 32)
    return p, h


def spring():
    """8 mm of it, up along y."""
    n, turns = 150, 5.0
    t = np.linspace(0, turns * TAU, n)
    y = np.interp(np.linspace(0, 1, n), [0, 0.12, 0.88, 1], [0.0004, 0.0009, 0.0071, 0.0076])
    return Piece().tube(np.column_stack([np.sin(t) * 0.0036, y, np.cos(t) * 0.0036]), 0.00048, 6)


def lug(z):
    """What a pin runs in: from the arch out to where its ring is."""
    p = Piece()
    line = rounded(0.0050, (z + 0.0050 - 0.0095) / 2, 0.0020, 5)
    q = Piece().plate(line, 0.0440, 0.0502, 0.0005, worn=0.5)
    # (the outline lies across the pin, so it goes up along y)
    m = np.array([[1, 0, 0], [0, 0, 1], [0, -1.0, 0]])
    p.add(q, m, (0, 0, (z + 0.0050 + 0.0095) / 2))
    q2 = Piece().lathe([(0.0034, 0.0502), (0.0034, 0.0512), (0.0024, 0.0514), (0.0021, 0.0510)], 24)
    return p.add(q2, None, (0, 0, z))


def works():
    """The plate everything sits on, its arch, screws, wheels that don't matter."""
    brass, steel = Piece(), Piece()
    cx, cy = CLOCK
    brass.plate(_finer(rounded(0.0515, 0.0590, 0.0080, 7, (-0.0485, 0.0)), 0.004), 0.0072, 0.0095, 0.0005, worn=0.3, gap=0.0032)
    a = np.linspace(-0.98, 0.98, 40)
    arch = Piece().band(pol(0.0535, a), pol(0.0425, a), 0.0095, 0.0125, 0.0004, 0.4)
    brass.add(arch, None, (cx, cy, 0))
    for s in (-1, 1):
        steel.add(screw(0.0024, (*(pol(0.0480, 0.86 * s) + (cx, cy)), 0.0123), 0.5 + s))
    for x, y, b in ((-0.0955, 0.0530, 0.4), (-0.0955, -0.0535, 1.3), (-0.0025, 0.0530, 2.2), (-0.0030, -0.0530, 0.9)):
        steel.add(screw(0.0028, (x, y, 0.0093), b))
    # the bearing the rings turn on
    brass.lathe([(0.0125, 0.0095), (0.0125, 0.0115), (0.0100, 0.0125), (0.0060, 0.0138), (0.0, 0.0138)], 48, m=OUT, at=(cx, cy, 0))
    # the barrel its spring is in, and its ratchet
    bx, by = -0.0072, -0.0478
    brass.lathe([(0.0118, 0.0), (0.0118, 0.0075), (0.0112, 0.0082), (0.0098, 0.0082), (0.0094, 0.0076), (0.0, 0.0076)], 56, m=OUT, at=(bx, by, 0.0095))
    steel.add(cog(0.0072, 20, 0.0, 0.0012, 0.0011), None, (bx, by, 0.0173))
    # the cock over the balance wheel
    q = Piece().band([(-0.1000, -0.0300), (-0.0960, -0.0330), (-0.0930, -0.0390), (-0.0915, -0.0450)], [(-0.0935, -0.0270), (-0.0905, -0.0310), (-0.0885, -0.0380), (-0.0875, -0.0450)], 0.0165, 0.0186, 0.0004, 0.4)
    brass.add(q)
    brass.lathe([(0.0032, 0.0165), (0.0032, 0.0190), (0.0026, 0.0196), (0.0, 0.0196)], 24, m=OUT, at=(-0.0893, -0.0466, 0))
    brass.block((-0.1002, -0.0322, 0.0095), (-0.0950, -0.0272, 0.0166), 0.0003)
    steel.add(screw(0.0017, (-0.0974, -0.0298, 0.0184), 0.2))
    return brass, steel


# ================================================================ the other half

def packs():
    """Two blocks in waxed paper: folded over at the ends."""
    p = Piece()
    for x0, x1 in ((0.0062, 0.0535), (0.0552, 0.1015)):
        nx, ny = 26, 60
        X = np.linspace(0, 1, nx)
        Y = np.linspace(0, 1, ny)
        w, h = x1 - x0, 0.1205

        def at(u, v):
            edge = min(u, 1 - u) * w
            end = min(v, 1 - v) * h
            z = 0.0195 - 0.0022 * max(0.0, 1 - edge / 0.0035) ** 2 - 0.0022 * max(0.0, 1 - end / 0.0035) ** 2
            # the fold: two corners turned in, and the flap over them
            f = 0.0205
            if end < f:
                z += 0.0005 if edge > w * 0.5 - (f - end) * 0.95 else 0.0
                z += 0.0004 * math.exp(-((edge - (w * 0.5 - (f - end) * 0.95)) / 0.0008) ** 2)
            z += 0.00022 * math.sin(u * 23 + v * 9 + x0 * 900) * math.sin(v * 41 - u * 7) + 0.00012 * math.sin(v * 120 + u * 31)
            return np.array([x0 + u * w, -0.0603 + v * h, z])

        P = np.array([[at(u, v) for v in Y] for u in X])
        gu, gv = np.gradient(P, axis=0), np.gradient(P, axis=1)
        N = np.cross(gu, gv)
        N /= np.linalg.norm(N, axis=2, keepdims=True)
        for i in range(nx - 1):
            for j in range(ny - 1):
                ix = ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1))
                c = [(1.0, 1.0 - 0.5 * min(1.0, abs(N[a][0]) * 3 + abs(N[a][1]) * 3), 1.0) for a in ix]
                p.quad([P[a] for a in ix], [N[a] for a in ix], c)
        for e, (a, b) in enumerate((((x0, -0.0603), (x1, -0.0603)), ((x1, -0.0603), (x1, 0.0602)), ((x1, 0.0602), (x0, 0.0602)), ((x0, 0.0602), (x0, -0.0603)))):
            d = np.subtract(b, a)
            n = np.array([d[1], -d[0], 0.0]) / np.linalg.norm(d)
            p.quad([(*a, 0.007), (*b, 0.007), (*b, 0.0168), (*a, 0.0168)], n)
    return p


def strips():
    """The two bars of bakelite the wires are fixed to: below from the clock, above by the explosive."""
    p = Piece()
    p.plate(_finer(rounded(0.0480, 0.0065, 0.0018, 5, (0.0535, -0.0525)), 0.004), 0.0150, 0.0265, 0.0007, worn=0.25, gap=0.004)
    p.plate(_finer(rounded(0.0465, 0.0060, 0.0018, 5, (0.0550, 0.0525)), 0.004), 0.0150, 0.0245, 0.0007, worn=0.25, gap=0.004)
    s = Piece()
    for x, y, z in ((0.0085, -0.0525, 0.0263), (0.0985, -0.0525, 0.0263), (0.0115, 0.0525, 0.0243), (0.0985, 0.0525, 0.0243)):
        s.add(screw(0.0021, (x, y, z), x * 60))
    # the clock's own lead: a flat bar from its plate to the lower one
    s.band([(-0.0060, -0.0310), (0.0010, -0.0330), (0.0050, -0.0420), (0.0068, -0.0500)], [(-0.0060, -0.0265), (0.0035, -0.0290), (0.0085, -0.0400), (0.0105, -0.0490)], 0.0255, 0.0270, 0.0003, 0.3)
    return p, s


def tag():
    """A steel lug with an eye, screwed down, and the solder a wire is stuck in. The wire goes up from the origin."""
    s = Piece()
    s.plate(np.array([(-0.0030, -0.0105), (0.0030, -0.0105), (0.0034, -0.0080), (0.0024, -0.0040), (0.0020, 0.0006), (-0.0020, 0.0006), (-0.0024, -0.0040), (-0.0034, -0.0080)]), 0.0, 0.0010, 0.0002, worn=0.5)
    s.add(screw(0.0024, (0, -0.0075, 0.0009), 1.1))
    b = Piece()
    rows, seg = 9, 18
    P = np.zeros((rows + 1, seg + 1, 3))
    for i in range(rows + 1):
        t = i / rows * math.pi / 2
        for k in range(seg + 1):
            a = k * TAU / seg
            rr = math.cos(t) * (1 + 0.12 * math.sin(2 * a + 0.6) + 0.07 * math.sin(3 * a))
            P[i, k] = (math.sin(a) * rr * 0.0029, math.cos(a) * rr * 0.0040 - 0.0006, 0.0008 + math.sin(t) * 0.0028)
    N = np.cross(np.gradient(P, axis=1), np.gradient(P, axis=0))
    N /= np.maximum(np.linalg.norm(N, axis=2, keepdims=True), 1e-9)
    N[-1] = (0, 0, 1)
    if N[2, 0][1] < 0:
        N[:-1] = -N[:-1]
    for i in range(rows):
        for k in range(seg):
            ix = ((i, k), (i, k + 1), (i + 1, k + 1), (i + 1, k))
            b.quad([P[a] for a in ix], [N[a] for a in ix])
    return s, b


def detonator():
    """Copper, crimped three times, red paint run down it. The wire goes in at the bottom, on the origin."""
    p = Piece()
    r = 0.0050
    line = [(0.0, 0.0), (0.0027, 0.0002), (0.0033, 0.0009), (0.0034, 0.0016)]
    y = 0.0016
    for k in range(3):
        line += [(0.0046, y + 0.0006), (0.0046, y + 0.0018), (0.0038, y + 0.0024), (0.0038, y + 0.0030)]
        y += 0.0030
    for v in np.linspace(y + 0.0008, 0.0290, 26):
        line.append((r, v))
    line += [(0.0046, 0.0297), (0.0036, 0.0301), (0.0, 0.0302)]

    def paint(q):
        a = math.atan2(q[0], q[2])
        low = 0.0215 + 0.0008 * math.sin(a * 5 + 1.0) + 0.0006 * math.sin(a * 11)
        for c, w, d in ((-0.10, 0.20, 0.0098), (0.42, 0.13, 0.0052), (-0.62, 0.15, 0.0036), (0.95, 0.16, 0.0066)):
            x = (a - c) / w
            if abs(x) < 1.6:
                low -= d * math.exp(-x * x * 2.2)
        return (1.0, 1.0, 0.0 if q[1] > low else 1.0)

    p.lathe(line, 72, colour=paint)
    return p


def clip():
    """Holds the copper tube on the upper bar. The middle of the tube goes through the origin, along y."""
    p, s = Piece(), Piece()
    a = np.linspace(-math.pi / 2, math.pi / 2, 15)
    rows = []
    for r, foot in ((0.0058, -0.0044), (0.0051, -0.0051)):
        arc = [(math.sin(v) * r, math.cos(v) * r) for v in a]
        rows.append(np.array([(-0.0098, foot), (-r - 0.0004, foot), *arc, (r + 0.0004, foot), (0.0098, foot)]))
    s.band(rows[0], rows[1], -0.0022, 0.0022, 0.0002, 0.4)
    for a0, n0, c0 in zip(s.p, s.n, s.c):
        p.tri(a0[:, [0, 2, 1]], n0[:, [0, 2, 1]], c0)
    return p


# ================================================================ outside

def strap():
    """The end of a strap, hanging by the origin down along -y; it looks to +z."""
    p, b = Piece(), Piece()
    n = 26
    y = np.linspace(0, -0.100, n)
    z = 0.0010 + 0.0016 * np.sin(np.linspace(0, 5.0, n)) * np.linspace(0, 1, n)
    for i in range(n - 1):
        for s, off in ((1, 0.0011), (-1, -0.0011)):
            p.quad([(-0.010, y[i], z[i] + off), (0.010, y[i], z[i] + off), (0.010, y[i + 1], z[i + 1] + off), (-0.010, y[i + 1], z[i + 1] + off)], (0, 0, s), [(1, 0.7, 1)] * 4)
        for x in (-0.010, 0.010):
            p.quad([(x, y[i], z[i] - 0.0011), (x, y[i], z[i] + 0.0011), (x, y[i + 1], z[i + 1] + 0.0011), (x, y[i + 1], z[i + 1] - 0.0011)], (math.copysign(1, x), 0, 0), [(1, 0.4, 1)] * 4)
    p.quad([(-0.010, y[-1], z[-1] - 0.0011), (0.010, y[-1], z[-1] - 0.0011), (0.010, y[-1], z[-1] + 0.0011), (-0.010, y[-1], z[-1] + 0.0011)], (0, -1, 0))
    w, h, t = 0.0130, 0.0090, 0.0011
    loop = rounded(w - t, h - t, 0.0030, 5)
    b.tube(np.column_stack([np.vstack([loop, loop[:1]]), np.zeros(len(loop) + 1)]), t, 8, caps=False)
    b.tube([(0, -h + t, 0.0010), (0, 0, 0.0018), (0, h, 0.0012)], 0.0007, 6)
    return p, b


def thread_end():
    """On the tin's left side: a lever the trip wire is tied to, in its housing. The wire goes out along z from the origin."""
    s = Piece()
    s.plate(rounded(0.0070, 0.0105, 0.0025, 5), 0.0, 0.0036, 0.0005)
    s.add(screw(0.0018, (0, 0.0070, 0.0034), 0.4))
    s.add(screw(0.0018, (0, -0.0070, 0.0034), 1.4))
    s.block((-0.0060, -0.0012, 0.0030), (0.0010, 0.0012, 0.0078), 0.0003)
    out = Piece().add(s, turn("y", -math.pi / 2), (0.0052, 0, -0.014))
    a = np.linspace(0, TAU, 25)
    out.tube(np.column_stack([np.zeros(25), np.sin(a) * 0.0031, -0.0036 + np.cos(a) * 0.0031]), 0.00055, 6, caps=False, side=(1, 0, 0))
    return out


# ================================================================ the cutters

def cutters():
    """Half of a pair: its jaw on the right, its handle on the left. The tip looks along -z, the hinge is y."""
    steel, grip = Piece(), Piece()
    jaw = np.array([(0.00015, -0.0350), (0.0013, -0.0352), (0.0040, -0.0300), (0.0068, -0.0230), (0.0088, -0.0150), (0.0100, -0.0070), (0.0100, 0.0010), (0.0070, 0.0070), (0.0, 0.0085), (-0.0010, 0.0), (0.0010, -0.0085), (0.00015, -0.0120)])
    q = Piece()
    q.plate(jaw, -0.0050, 0.0050, 0.0011, worn=0.45, mid=(0.0042, -0.0100), back=True)
    m = np.array([[1, 0, 0], [0, 0, 1.0], [0, 1, 0]])
    for p, n, c in zip(q.p, q.n, q.c):
        p = p @ m.T
        n = n @ m.T
        thin = np.interp(p[:, 2], [-0.0352, -0.020, 0.0], [0.42, 0.8, 1.0])
        p[:, 1] *= thin
        # (its ground edge)
        c = c.copy()
        c[:, 1] = np.where((p[:, 0] < 0.0006) & (p[:, 2] < -0.011), 0.0, c[:, 1])
        steel.tri(p, n, c)
    # the shank from the hinge back to its handle, on the other side
    way = np.array([(0.0030, 0, 0.0010), (-0.0025, 0, 0.0080), (-0.0078, 0, 0.0170), (-0.0103, 0, 0.0270), (-0.0113, 0, 0.0360)])
    steel.tube(_smooth(way, 18), np.linspace(0.0052, 0.0036, 18), 12, flat=0.85, side=(0, 1, 0))
    path = np.array([(-0.0108, 0, 0.0310), (-0.0121, 0, 0.0450), (-0.0128, 0, 0.0640), (-0.0126, 0, 0.0850), (-0.0112, 0, 0.1050), (-0.0092, 0, 0.1220)])
    s = _smooth(path, 60)
    u = np.linspace(0, 1, 60)
    r = 0.0056 + 0.0010 * np.sin(u * math.pi) + 0.0009 * np.exp(-((u - 0.02) / 0.03) ** 2) + 0.0005 * np.sin(u * 70) * (np.abs(u - 0.5) < 0.38)
    r[0] *= 0.7
    r[-1] *= 0.45
    r[-2] *= 0.86
    grip.tube(s, r, 18, flat=1.12, side=(0, 1, 0))
    return steel, grip


def rivet():
    p = Piece()
    for s in (-1, 1):
        q = Piece().lathe([(0.0048, 0.0046), (0.0048, 0.0056), (0.0040, 0.0063), (0.0, 0.0065)], 28)
        p.add(q, None if s > 0 else turn("x", math.pi))
    return p


def _smooth(pts, n):
    pts = np.asarray(pts, float)
    full = np.vstack([2 * pts[0] - pts[1], pts, 2 * pts[-1] - pts[-2]])
    out = []
    for t in np.linspace(0, len(pts) - 1 - 1e-9, n):
        i = int(t)
        f = t - i
        a, b, c, d = full[i:i + 4]
        out.append(0.5 * ((2 * b) + (-a + c) * f + (2 * a - 5 * b + 4 * c - d) * f * f + (-a + 3 * b - 3 * c + d) * f ** 3))
    return np.array(out)


# ================================================================ shade

CELL = 0.00075


@nb.njit(parallel=True)
def _fill(grid, lo, tris):
    for t in nb.prange(len(tris)):
        a, b, c = tris[t]
        e = max(np.sqrt(((b - a) ** 2).sum()), np.sqrt(((c - a) ** 2).sum()), np.sqrt(((c - b) ** 2).sum()))
        n = int(e / (CELL * 0.6)) + 1
        for i in range(n + 1):
            for j in range(n + 1 - i):
                p = a + (b - a) * (i / n) + (c - a) * (j / n)
                q = (p - lo) / CELL
                x, y, z = int(q[0]), int(q[1]), int(q[2])
                if 0 <= x < grid.shape[0] and 0 <= y < grid.shape[1] and 0 <= z < grid.shape[2]:
                    grid[x, y, z] = 1


@nb.njit(parallel=True)
def _light(grid, lo, p, n, ways, far):
    out = np.zeros(len(p))
    for i in nb.prange(len(p)):
        a = np.array([1.0, 0.0, 0.0]) if abs(n[i][0]) < 0.8 else np.array([0.0, 1.0, 0.0])
        u = np.cross(n[i], a)
        u /= np.sqrt((u ** 2).sum())
        v = np.cross(n[i], u)
        s = 0.0
        for w in ways:
            d = u * w[0] + v * w[1] + n[i] * w[2]
            q = p[i] + n[i] * CELL * 2.0 + d * CELL * 0.6
            t = 0.0
            lit = 1.0
            while t < far:
                q = q + d * CELL * 0.9
                t += CELL * 0.9
                g = (q - lo) / CELL
                x, y, z = int(np.floor(g[0])), int(np.floor(g[1])), int(np.floor(g[2]))
                if x < 0 or y < 0 or z < 0 or x >= grid.shape[0] or y >= grid.shape[1] or z >= grid.shape[2]:
                    break
                if grid[x, y, z]:
                    lit = (t / far) ** 0.8 * 0.6
                    break
            s += lit
        out[i] = s / len(ways)
    return out


def shaded(pieces, others=(), far=0.035):
    """Works out how much light gets to every corner of those, with the others standing there as well."""
    tris = np.concatenate([np.array(p.p) for p in list(pieces) + list(others)])
    lo = tris.reshape(-1, 3).min(0) - CELL * 3
    size = np.ceil((tris.reshape(-1, 3).max(0) - lo) / CELL).astype(int) + 4
    grid = np.zeros(tuple(size), np.uint8)
    _fill(grid, lo, tris)
    rng = np.random.default_rng(1)
    k = 128
    r = np.sqrt((np.arange(k) + rng.random(k)) / k)
    a = np.arange(k) * 2.399963
    ways = np.column_stack([np.cos(a) * r, np.sin(a) * r, np.sqrt(np.maximum(0.0, 1 - r * r))])
    for p in pieces:
        P = np.array(p.p).reshape(-1, 3)
        N = np.array(p.n).reshape(-1, 3)
        key = np.round(np.hstack([P * 2e4, N * 20])).astype(np.int64)
        _, first, back = np.unique(key, axis=0, return_index=True, return_inverse=True)
        light = _light(grid, lo, P[first], N[first], ways, far)[back.ravel()].reshape(-1, 3)
        for i in range(len(p.c)):
            c = p.c[i].copy()
            c[:, 0] *= light[i]
            p.c[i] = c


# ================================================================ the file

def write(parts):
    g = {"asset": {"version": "2.0", "generator": "tools/tin_mesh.py"}, "scene": 0, "scenes": [{"nodes": list(range(len(parts)))}], "nodes": [], "meshes": [], "accessors": [], "bufferViews": []}
    data = bytearray()

    def put(arr, kind, comp, target):
        nonlocal data
        data += b"\0" * (-len(data) % 4)
        g["bufferViews"].append({"buffer": 0, "byteOffset": len(data), "byteLength": arr.nbytes, "target": target})
        a = {"bufferView": len(g["bufferViews"]) - 1, "componentType": comp, "count": len(arr), "type": kind}
        if kind == "VEC3" and comp == 5126:
            a["min"] = [float(v) for v in arr.min(0)]
            a["max"] = [float(v) for v in arr.max(0)]
        if comp == 5121:
            a["normalized"] = True
        g["accessors"].append(a)
        data += arr.tobytes()
        return len(g["accessors"]) - 1

    all_ = 0
    for name, p in parts.items():
        P = np.array(p.p, np.float32).reshape(-1, 3)
        N = np.array(p.n, np.float32).reshape(-1, 3)
        N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9)
        C = np.column_stack([np.array(p.c).reshape(-1, 3), np.ones(len(P))])
        C = np.round(np.clip(C, 0, 1) * 255).astype(np.uint8)
        key = np.hstack([np.round(P * 1e6), np.round(N * 200), C]).astype(np.int64)
        _, first, back = np.unique(key, axis=0, return_index=True, return_inverse=True)
        ix = back.ravel().astype(np.uint32)
        all_ += len(ix) // 3
        prim = {"attributes": {"POSITION": put(P[first], "VEC3", 5126, 34962), "NORMAL": put(N[first], "VEC3", 5126, 34962), "COLOR_0": put(C[first], "VEC4", 5121, 34962)}, "indices": put(ix, "SCALAR", 5125, 34963)}
        g["meshes"].append({"name": name, "primitives": [prim]})
        g["nodes"].append({"name": name, "mesh": len(g["meshes"]) - 1})
        print("%-12s %6d triangles" % (name, len(ix) // 3))
    data += b"\0" * (-len(data) % 4)
    g["buffers"] = [{"byteLength": len(data)}]
    j = json.dumps(g, separators=(",", ":")).encode()
    j += b" " * (-len(j) % 4)
    with open(TO, "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, 28 + len(j) + len(data)))
        f.write(struct.pack("<I4s", len(j), b"JSON") + j)
        f.write(struct.pack("<I4s", len(data), b"BIN\0") + bytes(data))
    print(all_, "triangles,", os.path.getsize(TO) // 1024, "KB")


def main():
    body, liner, lid, lid_in = shell()
    brass, steel = works()
    paper = packs()
    bars, bar_steel = strips()
    in_it = [body, liner, brass, steel, paper, bars, bar_steel]
    # what turns stands in for itself while the shade is worked out
    disc = Piece().lathe([(0.0365, 0.0140), (0.0365, 0.0210), (0.0280, 0.0215), (0.0280, 0.0285), (0.0205, 0.0290), (0.0205, 0.0360), (0.0, 0.0360)], 48, m=OUT, at=(*CLOCK, 0))
    shaded(in_it, [disc])
    parts = {"body": body, "liner": liner, "lid": lid, "lid_in": lid_in, "brass": brass, "steel": steel, "paper": paper, "bars": bars, "bar_steel": bar_steel}
    shaded([lid, lid_in])
    for n, rr in RINGS.items():
        rings = [notched(r, *DEEP[i]) for i, r in enumerate(rr)]
        edges = [notch_edge(r, *DEEP[i]) for i, r in enumerate(rr)]
        shaded(rings + edges, [], 0.012)
        for i in range(n):
            parts["ring_%d%d" % (n, i)] = rings[i]
            parts["edge_%d%d" % (n, i)] = edges[i]
        pins = [pin(r, RINGS[n][0]) for r in rr]
        for i in range(n):
            shaded(pins[i], [], 0.01)
            parts["pin_%d%d" % (n, i)] = pins[i][0]
            parts["head_%d%d" % (n, i)] = pins[i][1]
    big = cog(0.0375, 48, *DEEP[0], 0.0022, 0.004)
    mid = cog(0.0250, 36, *DEEP[1], 0.0018, 0.004)
    shaded([big, mid], [], 0.012)
    parts["cog_a"], parts["cog_b"] = big, mid
    for i in range(3):
        parts["lug_%d" % i] = lug((DEEP[i][0] + DEEP[i][1]) / 2)
        shaded([parts["lug_%d" % i]], [], 0.01)
    parts["spring"] = spring()
    for name, r in (("s", 0.0135), ("m", 0.0165), ("l", 0.0185)):
        e, b, m = dial(r)
        shaded([e, b], [], 0.006)
        parts["dial_" + name], parts["bezel_" + name], parts["marks_" + name] = e, b, m
    parts["hand"] = hand()
    parts["balance"], parts["hair"] = balance()
    parts["tag"], parts["solder"] = tag()
    shaded([parts["tag"], parts["solder"]], [], 0.006)
    parts["copper"] = detonator()
    shaded([parts["copper"]], [], 0.006)
    parts["clip"] = clip()
    parts["strap"], parts["buckle"] = strap()
    parts["lever"] = thread_end()
    parts["fuse"], parts["mill"] = fuse()
    parts["socket"] = socket()
    shaded([parts["fuse"], parts["mill"]], [], 0.008)
    shaded([parts["socket"]], [], 0.008)
    parts["jaw"], parts["grip"] = cutters()
    parts["rivet"] = rivet()
    shaded([parts["jaw"], parts["grip"], parts["rivet"]], [], 0.012)
    write(parts)


main()
