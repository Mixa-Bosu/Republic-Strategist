#!/usr/bin/env python3
"""The fine lines of the supply shuttle (assets/models/ministry_shuttle.glb).
Her plates are modelled with gaps and ridges a few centimetres wide. From
across a canyon those are thinner than a dot of the picture, and their sides
catch other light than the plate round them: every line broke up into dashes.
This gives those slivers the light of the plate they are in; the lines you
see are then the painted ones (scripts/hull_paint.gd). No shape changes.

    python3 tools/ministry_seams.py OLD.glb NEW.glb
"""
import json
import struct
import sys
import numpy as np

METRES = 1.3            # one unit of the file
THIN, LONG = 0.085, 0.12
REACH = 0.45            # a sliver this far from any plate keeps its own light
src, dst = sys.argv[1:3]
b = open(src, "rb").read()
n = struct.unpack("<I", b[12:16])[0]
j = json.loads(b[20:20 + n])
body = b[28 + n:]
TYPES = {5126: np.float32, 5125: np.uint32, 5123: np.uint16}


def read(i, wide):
    a = j["accessors"][i]
    v = j["bufferViews"][a["bufferView"]]
    return np.frombuffer(body, TYPES[a["componentType"]], a["count"] * wide, v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, wide).copy()


def matrix(x):
    return np.array(x["matrix"], float).reshape(4, 4).T if "matrix" in x else np.eye(4)


prims = []


def walk(i, m):
    x = j["nodes"][i]
    m = m @ matrix(x)
    if "mesh" in x:
        for p in j["meshes"][x["mesh"]]["primitives"]:
            at = p["attributes"]
            v, nn, t = read(at["POSITION"], 3), read(at["NORMAL"], 3), read(p["indices"], 1).reshape(-1, 3).astype(np.int64)
            w = (m[:3, :3] @ v.T).T + m[:3, 3]
            prims.append({"p": p, "v": v, "n": nn, "t": t, "w": w * METRES, "m": m[:3, :3], "name": x.get("name", ""), "mat": j["materials"][p["material"]]["name"]})
    for c in x.get("children", []):
        walk(c, m)


for r in j["scenes"][0]["nodes"]:
    walk(r, np.eye(4))


def shape(w, t):
    q = w[t]
    c = np.cross(q[:, 1] - q[:, 0], q[:, 2] - q[:, 0])
    area = np.linalg.norm(c, axis=1) / 2
    longest = np.max([np.linalg.norm(q[:, (i + 1) % 3] - q[:, i], axis=1) for i in range(3)], axis=0)
    return q, c / np.maximum(area * 2, 1e-12)[:, None], area, longest, 2 * area / np.maximum(longest, 1e-9)


# ---- the plates: every big triangle of her, her wings each by themselves
plates = {}
for p in prims:
    q, c, area, longest, high = shape(p["w"], p["t"])
    part = p["name"].split("_")[0].replace("Greebles", "Hull")
    big = (area > 0.12) & (high > 0.18)
    plates.setdefault(part, []).append((q[big], c[big]))
plates = {k: tuple(np.concatenate([e[i] for e in v]) for i in (0, 1)) for k, v in plates.items()}


def nearest(at, part):
    """The way the plate nearest to this point faces, and how far off that is."""
    q, c = plates[part]
    off = ((at - q[:, 0]) * c).sum(1)
    foot = at - c * off[:, None]
    out = np.zeros(len(q))
    for i in range(3):                       # (how far outside its edges)
        a, e = q[:, i], q[:, (i + 1) % 3] - q[:, i]
        side = np.cross(c, e)
        side /= np.maximum(np.linalg.norm(side, axis=1), 1e-9)[:, None]
        out = np.maximum(out, -((foot - a) * side).sum(1))
    far = np.hypot(off, out)
    k = int(np.argmin(far))
    return c[k], far[k]


done = 0
for p in prims:
    if p["mat"] not in ("Hullplates", "Metal", "MetalDark") or p["name"].startswith("Interior"):
        continue
    part = p["name"].split("_")[0].replace("Greebles", "Hull")
    q, c, area, longest, high = shape(p["w"], p["t"])
    v, nn = [p["v"]], [p["n"]]
    for k in np.where((high < THIN) & (longest > LONG))[0]:
        way, far = nearest(q[k].mean(0), part)
        if far > REACH or way @ c[k] > 0.95:
            continue
        own = p["m"].T @ way                 # (normals go the other way about: by the inverse transpose)
        own /= np.linalg.norm(own)
        at = sum(len(x) for x in v)
        v.append(p["v"][p["t"][k]])
        nn.append(np.repeat(own[None].astype(np.float32), 3, 0))
        p["t"][k] = (at, at + 1, at + 2)
        done += 1
    p["v"], p["n"] = np.concatenate(v), np.concatenate(nn)

# ---- and out again
out = bytearray()
j["bufferViews"], j["accessors"] = [], []


def put(arr, kind, target, ends=False):
    while len(out) % 4:
        out.append(0)
    j["bufferViews"].append({"buffer": 0, "byteOffset": len(out), "byteLength": arr.nbytes, "target": target})
    out.extend(arr.tobytes())
    a = {"bufferView": len(j["bufferViews"]) - 1, "componentType": 5126 if arr.dtype == np.float32 else 5125, "count": arr.size if kind == "SCALAR" else len(arr), "type": kind}
    if ends:
        a["min"], a["max"] = arr.min(0).tolist(), arr.max(0).tolist()
    j["accessors"].append(a)
    return len(j["accessors"]) - 1


for p in prims:
    p["p"]["attributes"] = {"NORMAL": put(p["n"].astype(np.float32), "VEC3", 34962), "POSITION": put(p["v"].astype(np.float32), "VEC3", 34962, True)}
    p["p"]["indices"] = put(p["t"].astype(np.uint32).reshape(-1), "SCALAR", 34963)
while len(out) % 4:
    out.append(0)
j["buffers"] = [{"byteLength": len(out)}]
head = json.dumps(j, separators=(",", ":")).encode()
head += b" " * (-len(head) % 4)
with open(dst, "wb") as f:
    f.write(struct.pack("<4sII", b"glTF", 2, 12 + 8 + len(head) + 8 + len(out)))
    f.write(struct.pack("<I4s", len(head), b"JSON") + head)
    f.write(struct.pack("<I4s", len(out), b"BIN\0") + bytes(out))
print(done, "slivers of", sum(len(p["t"]) for p in prims), "triangles")
