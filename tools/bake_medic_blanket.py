#!/usr/bin/env python3
"""The army blanket that Rook draws up over Fives-Two, assets/models/
medic_blanket.res: some forty shapes of the same cloth, one after the other, and
one of it on its peg. RidgeCover goes through them.

    python3 tools/bake_medic_blanket.py FOLDER [pose] [cloth] [hem] [pack]

pose    Fives-Two on the boards, out of the game (bake_medic_blanket.gd). It
        needs a display (or xvfb-run): without one the boards have no height
cloth   the blanket (bake_medic_blanket.cpp, needs g++; under a minute)
hem     its edge folded over, normals, which corners make a triangle
pack    all of that as one file, to FOLDER/medic_blanket.res

Without a step it does them all. FOLDER keeps what they hand on. The file has to
be copied to assets/models by hand, once it has been looked at. GODOT says what
to start, else it's godot. Where he lies (RidgeMedic.LIES) or how (VetFieldsCarry)
is in it: if that changes it has to be made again.
"""
import os
import subprocess
import sys
import numpy as np
from bake_ridge_blanket import normals

HERE = os.path.dirname(os.path.abspath(__file__))
HEM = 0.0060                     # metres: how thick its edge is, folded over
ROUND = [55, 115]                # degrees round that fold, a row of points at each


def game(step, there):
    env = dict(os.environ, STEP=step, DIR=there, TO=os.path.join(there, "medic_blanket.res"))
    blind = ["--headless"] if step == "pack" else ["--rendering-driver", "opengl3"]
    subprocess.run([os.environ.get("GODOT", "godot"), *blind, "--fixed-fps", "30", "--path", os.path.dirname(HERE),
                    "res://tools/bake_medic_blanket.tscn"], env=env, check=True)


def cloth(there):
    exe = os.path.join(there, "cloth")
    subprocess.run(["g++", "-O3", "-march=native", "-ffast-math", "-o", exe, os.path.join(HERE, "bake_medic_blanket.cpp")], check=True)
    subprocess.run([exe, there], check=True)


def hem(there):
    nu, nv, many = [int(x) for x in open(os.path.join(there, "grid.txt")).read().split()]
    row = nu + 1
    shapes = np.fromfile(os.path.join(there, "shapes.bin"), "<f4").reshape(many, -1, 3).astype(float)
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
    v, n = points[-2], ways[-2]
    c = np.cross(v[tri[:, 2]] - v[tri[:, 0]], v[tri[:, 1]] - v[tri[:, 0]])
    wrong = (c * n[tri].sum(1)).sum(1) < 0
    tri[wrong] = tri[wrong][:, [0, 2, 1]]
    uv = np.concatenate([uv] + [uv[b]] * len(ROUND))
    print(many, "shapes,", len(uv), "points,", len(tri), "triangles")
    for name, x in [("v", np.array(points)), ("n", np.array(ways)), ("uv", uv)]:
        x.astype("<f4").tofile(os.path.join(there, "out_%s.bin" % name))
    tri.astype("<i4").tofile(os.path.join(there, "out_ix.bin"))


if __name__ == "__main__":
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    folder = os.path.abspath(sys.argv[1])
    os.makedirs(folder, exist_ok=True)
    for step in sys.argv[2:] or ["pose", "cloth", "hem", "pack"]:
        {"cloth": cloth, "hem": hem}.get(step, lambda there, step=step: game(step, there))(folder)
