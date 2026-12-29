#!/usr/bin/env python3
"""Rook's blanket at the listening set, assets/models/ridge_blanket.res: cloth
that is let down over him as he sits there, taken in his left fist, and pulled
up to his chin. RidgeKit.WOOL goes from the one shape to the other.

    python3 tools/bake_ridge_blanket.py FOLDER [poses] [drape] [hem] [pack]

poses   Rook and what he sits at, out of the game (bake_ridge_blanket.gd)
drape   the cloth (bake_ridge_blanket.cpp, needs g++; some minutes)
hem     its edge folded over, normals, which corners make a triangle
pack    all of that as a mesh, to FOLDER/ridge_blanket.res; prints the numbers
        for RidgeRadioMan.HIPS

Without a step it does them all. FOLDER keeps what they hand on. The mesh has to
be copied to assets/models by hand, once it has been looked at: it's cloth, a
small change in how he sits gives it other folds. GODOT says what to start, else
it's godot.
"""
import os
import subprocess
import sys
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
HEM = 0.0055                     # metres: how thick its edge is, folded over
ROUND = [50]                     # degrees round that fold, a row of points at each (further round it would come out through the sheet where that lies over an arm)


def game(step, there):
    env = dict(os.environ, STEP=step, DIR=there, TO=os.path.join(there, "ridge_blanket.res"))
    subprocess.run([os.environ.get("GODOT", "godot"), "--headless", "--fixed-fps", "30", "--path", os.path.dirname(HERE),
                    "res://tools/bake_ridge_blanket.tscn"], env=env, check=True)


def drape(there):
    exe = os.path.join(there, "drape")
    subprocess.run(["g++", "-O3", "-march=native", "-ffast-math", "-o", exe, os.path.join(HERE, "bake_ridge_blanket.cpp")], check=True)
    subprocess.run([exe, there], check=True)


def normals(v, tri):
    c = np.cross(v[tri[:, 2]] - v[tri[:, 0]], v[tri[:, 1]] - v[tri[:, 0]])
    n = np.zeros_like(v)
    for k in range(3):
        np.add.at(n, tri[:, k], c)
    return n / np.linalg.norm(n, axis=1, keepdims=True)


def hem(there):
    nu, nv = [int(float(x)) for x in open(os.path.join(there, "grid.txt")).read().split()[:2]]
    row = nu + 1
    shapes = [np.fromfile(os.path.join(there, k + ".bin"), "<f4").reshape(-1, 3).astype(float) for k in "amb"]
    q = (np.arange(nv)[:, None] * row + np.arange(nu)).reshape(-1)
    tri = np.stack([q, q + row, q + 1, q + 1, q + row, q + row + 1], 1).reshape(-1, 3)
    # round its edge once, and for each point the one next to it further in
    edge = [(j * row, j * row + 1) for j in range(nv)] + [(nv * row + i, (nv - 1) * row + i) for i in range(nu)]
    edge += [(j * row + nu, j * row + nu - 1) for j in range(nv, 0, -1)] + [(i, row + i) for i in range(nu, 0, -1)]
    b, within = np.array(edge).T
    m = len(b)
    points, ways = [], []
    for v in shapes:
        n = normals(v, tri)
        out = v[b] - v[within]
        out = np.roll(out, 1, 0) + out + np.roll(out, -1, 0)
        out -= n[b] * (out * n[b]).sum(1, keepdims=True)
        out /= np.linalg.norm(out, axis=1, keepdims=True)
        vs, ns = [v], [n]
        for a in np.radians(ROUND):
            vs.append(v[b] + HEM * (out * np.sin(a) - n[b] * (1 - np.cos(a))))
            ns.append(out * np.sin(a) + n[b] * np.cos(a))
        points.append(np.concatenate(vs))
        ways.append(np.concatenate(ns))
    uv = np.array([[i / nu, j / nv] for j in range(nv + 1) for i in range(row)])
    rings = [b] + [len(uv) + k * m + np.arange(m) for k in range(len(ROUND))]
    for a, c in zip(rings, rings[1:]):
        a2, c2 = np.roll(a, -1), np.roll(c, -1)
        tri = np.concatenate([tri, np.stack([a, a2, c, a2, c2, c], 1).reshape(-1, 3)])
    # (each the way round that its normals say)
    v, n = points[0], ways[0]
    c = np.cross(v[tri[:, 2]] - v[tri[:, 0]], v[tri[:, 1]] - v[tri[:, 0]])
    wrong = (c * n[tri].sum(1)).sum(1) < 0
    tri[wrong] = tri[wrong][:, [0, 2, 1]]
    print(len(v), "points,", len(tri), "triangles")
    uv = np.concatenate([uv] + [uv[b]] * len(ROUND))
    for name, x in [("a", points[0]), ("m", points[1]), ("b", points[2]), ("na", ways[0]), ("nb", ways[2]), ("uv", uv)]:
        x.astype("<f4").tofile(os.path.join(there, "out_%s.bin" % name))
    tri.astype("<i4").tofile(os.path.join(there, "out_ix.bin"))


if __name__ == "__main__":
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    folder = os.path.abspath(sys.argv[1])
    os.makedirs(folder, exist_ok=True)
    for step in sys.argv[2:] or ["poses", "drape", "hem", "pack"]:
        {"drape": drape, "hem": hem}.get(step, lambda there, step=step: game(step, there))(folder)
