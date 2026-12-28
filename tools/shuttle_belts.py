#!/usr/bin/env python3
"""The harnesses on the seats of the attack shuttle's bay (assets/models/attack_shuttle.glb).
They were straight yellow bars that stood free of the seats, joined by a third:
ladders. This takes those out of the 'Bay' mesh and hangs webbing on every
seat instead: two shoulder straps out of a slot over the seat back, down over
the cushions and loose onto the seat, and the two halves of the lap belt. No two
seats alike.

    python3 tools/shuttle_belts.py OLD.glb NEW.glb
"""
import io
import json
import struct
import sys
import numpy as np
from PIL import Image

src, dst = sys.argv[1:3]
b = open(src, "rb").read()
n = struct.unpack("<I", b[12:16])[0]
j = json.loads(b[20:20 + n])
body = bytearray(b[20 + n + 8:])
if any(x["name"] == "Belts" for x in j["nodes"]):
    sys.exit("it has them already")


def where(i):
    a = j["accessors"][i]
    v = j["bufferViews"][a["bufferView"]]
    return v.get("byteOffset", 0) + a.get("byteOffset", 0), a


bay = next(m for m in j["meshes"] if m["name"] == "Bay")["primitives"][0]
o, a = where(bay["attributes"]["POSITION"])
P = np.frombuffer(body, np.float32, a["count"] * 3, o).reshape(-1, 3).copy()
io_, ia = where(bay["indices"])
kind = {5125: np.uint32, 5123: np.uint16}[ia["componentType"]]
I = np.frombuffer(body, kind, ia["count"], io_).reshape(-1, 3).copy()

# ---- the old ones: loose boxes of just those sizes, right before a seat back
_, w = np.unique(np.round(P, 4), axis=0, return_inverse=True)
w = w.ravel()
up = np.arange(w.max() + 1)


def top(x):
    while up[x] != x:
        up[x] = up[up[x]]
        x = up[x]
    return x


for t in I:
    q = top(w[t[0]])
    up[top(w[t[1]])] = q
    up[top(w[t[2]])] = q
part = np.array([top(x) for x in w])
of = part[I[:, 0]]
seats = {}
gone = 0
for r in np.unique(of):
    ts = np.where(of == r)[0]
    vs = np.unique(I[ts])
    lo, hi = P[vs].min(0), P[vs].max(0)
    d = hi - lo
    if abs((lo + hi)[0]) * 0.5 < 0.9:
        continue
    bar = abs(d[1] - 0.98) < 0.02 and d[0] < 0.02 and d[2] < 0.06
    clip = len(ts) == 40 and abs(d[1] - 0.05) < 0.01 and abs(d[2] - 0.06) < 0.01 and 1.25 < lo[1] < 1.4
    cross = len(ts) == 12 and abs(d[1] - 0.044) < 0.01 and d[0] < 0.03 and d[2] > 0.2 and 1.1 < lo[1] < 1.25
    if bar or clip or cross:
        I[ts] = I[ts][:, [0, 0, 0]]          # (nothing left of it to draw)
        gone += 1
    if bar:
        seats.setdefault((float(np.sign(lo[0])), round(float(lo[2] + d[2] / 2), 2)), 1)
body[io_:io_ + I.nbytes] = I.astype(kind).tobytes()
# (two bars a seat, 0.26 to 0.33 m apart)
places = []
for side in (-1.0, 1.0):
    zs = sorted(z for s, z in seats if s == side)
    assert len(zs) % 2 == 0, zs
    places += [(side, (zs[i] + zs[i + 1]) / 2, (zs[i + 1] - zs[i]) / 2) for i in range(0, len(zs), 2)]
print(gone, "old parts out,", len(places), "seats", [(s, round(z, 2), round(h, 2)) for s, z, h in places])

# ---- the new ones
rng = np.random.default_rng(4)
V, N, U, T = [], [], [], []


def spline(pts, step=0.032):
    """A smooth way through these points, a point every `step` metres."""
    p = np.array(pts, float)
    p = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
    out = []
    for i in range(1, len(p) - 2):
        k = max(2, int(np.linalg.norm(p[i + 1] - p[i]) / step))
        for u in np.arange(k) / k:
            out.append(0.5 * ((2 * p[i]) + (p[i + 1] - p[i - 1]) * u + (2 * p[i - 1] - 5 * p[i] + 4 * p[i + 1] - p[i + 2]) * u * u + (3 * p[i] - p[i - 1] - 3 * p[i + 1] + p[i + 2]) * u ** 3))
    out.append(p[-2])
    return np.array(out)


def strap(p, face, wide=0.044, thick=0.0030, tilt=0.0):
    """Webbing along these points, its flat side to `face` (one a point), a little cupped."""
    t = np.gradient(p, axis=0)
    t /= np.linalg.norm(t, axis=1, keepdims=True)
    long = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))])
    out = face - (t * face).sum(1)[:, None] * t
    out /= np.linalg.norm(out, axis=1, keepdims=True)
    a = np.broadcast_to(tilt, long.shape)
    side = np.cross(t, out)
    out, side = out * np.cos(a)[:, None] + side * np.sin(a)[:, None], side * np.cos(a)[:, None] - out * np.sin(a)[:, None]
    ring = [(-0.5, 0.0, 0, 0.0), (-0.46, 1.0, 1, 0.05), (0.0, 1.35, 1, 0.5), (0.46, 1.0, 1, 0.95), (0.5, 0.0, 0, 1.0), (0.46, -0.4, -1, 0.95), (-0.46, -0.4, -1, 0.05)]
    at = len(V)
    for k in range(len(p)):
        for (x, y, m, u) in ring:
            V.append(p[k] + side[k] * x * wide + out[k] * y * thick)
            nn = out[k] * m + side[k] * (np.sign(x) * (1.0 if m == 0 else 0.25))
            N.append(nn / np.linalg.norm(nn))
            U.append((u * 0.5, long[k] / 0.18))
    r = len(ring)
    for k in range(len(p) - 1):
        for q in range(r):
            a0, a1 = at + k * r + q, at + k * r + (q + 1) % r
            T.extend([(a0, a1, a1 + r), (a0, a1 + r, a0 + r)])
    return p, t, out


def block(mid, x, y, z, size):
    """A bit of metal: a box with its corners taken off."""
    x, y, z = (np.array(v, float) / np.linalg.norm(v) for v in (x, y, z))
    s = np.array(size) / 2
    c = min(size) * 0.3
    for ax, bx, cx, i, m, q in ((x, y, z, 0, 1, 2), (y, z, x, 1, 2, 0), (z, x, y, 2, 0, 1)):
        for sg in (1, -1):
            at = len(V)
            for u, v in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                V.append(mid + ax * sg * s[i] + bx * u * (s[m] - c) + cx * v * (s[q] - c))
                N.append(ax * sg)
                U.append((0.55 + 0.4 * (u + 1) / 2, 0.1 + 0.3 * (v + 1) / 2))
            T.extend([(at, at + 1, at + 2), (at, at + 2, at + 3)] if sg > 0 else [(at, at + 2, at + 1), (at, at + 3, at + 2)])
    # (its corners: from each face's rim to the next one's)
    for sy in (1, -1):
        for sz in (1, -1):
            for ax, bx, cx, i, m, q in ((x, y, z, 0, 1, 2), (y, z, x, 1, 2, 0), (z, x, y, 2, 0, 1)):
                at = len(V)
                nn = (bx * sy + cx * sz) / np.sqrt(2)
                for e, (kb, kc) in ((-1, (0, 1)), (1, (0, 1)), (1, (1, 0)), (-1, (1, 0))):
                    V.append(mid + ax * e * (s[i] - c) + bx * sy * (s[m] - c * kb) + cx * sz * (s[q] - c * kc))
                    N.append(nn)
                    U.append((0.6, 0.2))
                tri = [(at, at + 1, at + 2), (at, at + 2, at + 3)]
                g = np.cross(V[at + 1] - V[at], V[at + 2] - V[at])
                T.extend(tri if g @ nn > 0 else [(p_, r_, q_) for p_, q_, r_ in tri])


Y = np.array([0.0, 1.0, 0.0])
# The seat from the side, for a starboard man's (inboard is -x): how far a strap
# has come (its height while it lies on the back, its x once it lies on the
# cushion, and on from there over the front edge), and the x and y of the cloth there.
SEAT = np.array([(2.100, 1.050, 2.089), (2.085, 1.014, 2.081), (2.050, 0.9955, 2.047), (2.000, 0.9950, 2.000), (1.780, 0.9950, 1.780), (1.700, 0.9990, 1.700), (1.620, 0.9950, 1.620), (1.250, 0.9950, 1.250), (1.150, 0.988, 1.175), (1.050, 0.970, 1.108),
                 (0.950, 0.936, 1.0715), (0.900, 0.900, 1.0675), (0.720, 0.720, 1.0665), (0.700, 0.7025, 1.054), (0.680, 0.6975, 1.032), (0.600, 0.6970, 0.950)])
# (and for the lap belt, that comes up out of the crease behind the cushion)
CREASE = np.array([(1.045, 1.045, 1.050), (1.020, 1.020, 1.064)] + [tuple(r) for r in SEAT[11:]])


def lie(way, side, z0, form=SEAT, layer=0.0, loose=0.0, seed=0.0, **k):
    """A strap that lies on the seat: `way` is (how far, z) from one end to the
    other. `layer`: what it lies over; `loose`: how far it stands off, in soft waves."""
    w = spline([(a_, z, 0.0) for a_, z in way], 0.012)
    far, z = w[:, 0], w[:, 1]
    x, y = np.interp(far, form[::-1, 0], form[::-1, 1]), np.interp(far, form[::-1, 0], form[::-1, 2])
    for _ in range(3):                        # (cloth takes no sharp corner)
        for q in (x, y):
            q[1:-1] = (q[:-2] + 2 * q[1:-1] + q[2:]) / 4
    tx, ty = np.gradient(x), np.gradient(y)
    ln = np.hypot(tx, ty) + 1e-9
    nx, ny = ty / ln, -tx / ln                # (inboard on the back, up on the cushion)
    long = np.concatenate([[0], np.cumsum(np.hypot(np.diff(x), np.hypot(np.diff(y), np.diff(z))))])
    wave = 0.5 + 0.5 * np.sin(long * 17 + seed) * np.sin(long * 7.3 + 2 * seed)
    held = np.clip(1 - sum(np.exp(-((far - bar) / 0.05) ** 2) for bar in (1.88, 1.40)), 0, 1)   # (the two bars across the back go over it)
    off = 0.0022 + (layer + loose * wave * np.clip(long / 0.1, 0, 1) * np.clip((long[-1] - long) / 0.1, 0, 1)) * held
    pts = np.column_stack([(x + nx * off) * side, y + ny * off, z0 + z])
    out = np.column_stack([nx * side, ny, 0 * z])
    # (and its shadow on the cushion, under it)
    shade(np.column_stack([(x + nx * 0.0012) * side, y + ny * 0.0012, z0 + z]), out, 0.092)
    tilt = 0.10 * np.sin(long * 11 + 3 * seed)
    return strap(pts, face=out, tilt=tilt, **k)


SV, SA, ST = [], [], []


def shade(p, out, wide):
    """The dark a strap makes on the cloth under it, gone at its edges."""
    t = np.gradient(p, axis=0)
    side = np.cross(t, out)
    side /= np.linalg.norm(side, axis=1, keepdims=True)
    at, m = len(SV), len(p)
    for k in range(m):
        thin = min(1.0, 0.25 + 6.0 * min(k, m - 1 - k) / m)
        for e in (-1, -0.45, 0.45, 1):
            SV.append(p[k] + side[k] * e * wide / 2 * thin)
            SA.append((1.0, 1.0, 1.0, 1.0 if abs(e) < 1 else 0.0))
        if k:
            a_ = at + 4 * k
            for e in range(3):
                ST.extend([(a_ + e - 4, a_ + e - 3, a_ + e + 1), (a_ + e - 4, a_ + e + 1, a_ + e)])


def slide(got, share):
    """The slide a strap is taken in with."""
    p, t, out = got
    q = int(len(p) * share)
    block(p[q] + out[q] * 0.003, np.cross(t[q], out[q]), t[q], out[q], (0.058, 0.032, 0.008))


def tongue(got):
    p, t, out = got
    block(p[-1] + t[-1] * 0.018 + out[-1] * 0.001, t[-1], out[-1], np.cross(t[-1], out[-1]), (0.05, 0.005, 0.034))


def buckle(x, z, turn, side, z0, up=0.0):
    a_, c_ = np.array([np.cos(turn), 0, np.sin(turn)]), np.array([-np.sin(turn), 0, np.cos(turn)])
    mid = np.array([x * side, 1.0775 + up, z0 + z])
    block(mid, a_, Y, c_, (0.062, 0.018, 0.072))
    block(mid + Y * 0.011, a_, Y, c_, (0.026, 0.007, 0.030))


# How each seat was left: "done up" on the seat; "off" - one shoulder strap has
# slid down and hangs over the front edge, the lap belt open; "crossed" - the
# straps thrown across each other; "stowed" - straps straight down, lap belt laid across.
LEFT = ["done up", "off", "stowed", "crossed", "crossed", "done up", "off", "stowed"]
for no, (side, z0, half) in enumerate(places):
    m = rng.uniform(-1, 1, 12)
    h = min(half, 0.13) * 0.94
    f = 1.0 if no % 2 else -1.0               # (which of the two it is)
    on = lambda way, **k: lie(way, side, z0, seed=float(rng.uniform(0, 6)), **k)
    lap = lambda way, **k: lie(way, side, z0, form=CREASE, seed=float(rng.uniform(0, 6)), wide=0.046, **k)
    block(np.array([1.046 * side, 2.090, z0]), (0, 0, 1), Y, (side, 0, 0), (2 * h + 0.07, 0.034, 0.012))
    how = LEFT[no]
    if how == "done up":
        x, z = 0.845 + 0.02 * m[0], 0.03 * m[1]
        for s in (-1.0, 1.0):
            r = m[2 + int(s)]
            got = on([(2.100, s * h), (2.03, s * h), (1.80, s * (h - 0.004) + 0.006 * r), (1.52, s * h * 0.90 + 0.012 * r), (1.30, s * h * 0.74 + 0.016 * r), (1.08, s * h * 0.55 + 0.012 * r + z * 0.5), (0.93, s * 0.036 + z), (x, s * 0.022 + z)], loose=0.004)
            slide(got, 0.52 + 0.05 * m[4 + int(s)])
            lap([(1.045, s * 0.185), (0.985, s * 0.180), (0.93, s * (0.150 + 0.01 * r)), (0.875, s * 0.095 + z * 0.6), (x, s * 0.040 + z)])
        buckle(x, z, 0.15 * m[6], side, z0)
    elif how == "off":
        # the one that slid: down along the edge of the cushion and over the front
        got = on([(2.100, f * h), (2.03, f * h), (1.80, f * (h + 0.012)), (1.50, f * (h + 0.034)), (1.28, f * (h + 0.030)), (1.06, f * (h + 0.012)), (0.90, f * (h - 0.012)), (0.78, f * (h - 0.004)), (0.70, f * (h + 0.006)), (0.632, f * (h + 0.010))], loose=0.003)
        slide(got, 0.36)
        tongue(got)
        x, z = 0.875, -f * 0.045
        got = on([(2.100, -f * h), (2.03, -f * h), (1.80, -f * h * 0.98), (1.50, -f * h * 0.80), (1.26, -f * h * 0.72), (1.05, -f * h * 0.60), (0.94, z * 1.2), (x, z)], loose=0.004)
        slide(got, 0.60)
        lap([(1.045, -f * 0.185), (0.985, -f * 0.180), (0.94, -f * 0.155), (0.90, -f * 0.110), (x, z - f * 0.030)])
        buckle(x, z, 0.35 * f, side, z0)
        tongue(lap([(1.045, f * 0.185), (0.99, f * 0.178), (0.93, f * 0.135), (0.86, f * 0.075), (0.80, f * 0.035), (0.755, f * 0.020)], layer=0.0025))
    elif how == "crossed":
        for s, up_ in ((f, 0.0), (-f, 0.0042)):
            r = m[3 + int(s)]
            got = on([(2.100, s * h), (2.03, s * h), (1.86, s * h * 0.80), (1.62, s * h * 0.28 + 0.008 * r), (1.40, -s * h * 0.30 + 0.010 * r), (1.22, -s * h * 0.66), (1.05, -s * h * 0.86), (0.92, -s * h * 0.90 + 0.01 * r), (0.83 + 0.03 * s, -s * h * 0.62)], layer=up_, loose=0.003)
            slide(got, 0.40 + 0.22 * (s == f))
            tongue(got)
        got = lap([(1.045, f * 0.185), (0.97, f * 0.180), (0.88, f * 0.150), (0.79, f * 0.160), (0.725, f * 0.150)])
        tongue(got)
        lap([(1.045, -f * 0.185), (0.985, -f * 0.175), (0.93, -f * 0.100), (0.885, -f * 0.020), (0.87, f * 0.020)], layer=0.0045)
        buckle(0.868, f * 0.035, 1.35, side, z0, 0.004)
    else:
        for s in (-1.0, 1.0):
            r = m[2 + int(s)]
            got = on([(2.100, s * h), (2.03, s * h), (1.75, s * h + 0.003 * r), (1.45, s * h + 0.007 * r), (1.22, s * h + 0.004 * r), (1.04, s * h + 0.008 * r), (0.90, s * h + 0.014 * r), (0.80 + 0.035 * r, s * (h - 0.012))], loose=0.0025)
            slide(got, 0.46 + 0.10 * r)
            tongue(got)
        lap([(1.045, -f * 0.185), (0.99, -f * 0.180), (0.935, -f * 0.120), (0.905, -f * 0.030), (0.900, f * 0.040)], layer=0.0045)
        buckle(0.900, f * 0.055, 1.52, side, z0, 0.004)
        lap([(1.045, f * 0.185), (0.99, f * 0.182), (0.945, f * 0.150), (0.915, f * 0.105), (0.902, f * 0.080)])

# ---- the cloth (left half of the sheet) and the metal (right half)
H, W = 512, 256
yy, xx = np.mgrid[0:H, 0:W]
g = np.random.default_rng(2)
rib = 0.5 + 0.5 * np.sin((xx * 2 * np.pi / 6.4) + np.where((yy // 5) % 2 == 0, 0.0, 1.4))
weave = 0.80 + 0.20 * rib * (0.6 + 0.4 * np.sin(yy * 2 * np.pi / 4.0))
cloth = np.dstack([weave * c for c in (74, 69, 60)]) * g.normal(1, 0.045, (H, W, 1))
worn = np.abs(xx / (W / 2) - 0.5) * 2
cloth *= (1.0 + 0.22 * np.clip(worn - 0.82, 0, 1) / 0.18)[..., None]
for sx in (18, W // 2 - 18):                  # its two rows of stitches
    for sy in range(0, H, 16):
        cloth[sy + 2:sy + 11, sx - 1:sx + 2] = np.array([148, 138, 116]) * g.normal(1, 0.05)
for sy in (np.arange(0, H, 256) + 60):        # and, here and there, the box where it is sewn to itself
    for q in range(0, 92, 8):
        cloth[sy + int(q * 0.6):sy + int(q * 0.6) + 3, 20 + q - 1:20 + q + 4] = (142, 132, 110)
metal = np.dstack([np.full((H, W), c, float) for c in (92, 94, 97)]) * (1 + 0.05 * np.repeat(g.normal(size=(H, 1)), W, 1))[..., None] * g.normal(1, 0.03, (H, W, 1))
sheet = np.where((xx < W // 2)[..., None], cloth, metal)
buf = io.BytesIO()
Image.fromarray(np.clip(sheet, 0, 255).astype(np.uint8)).save(buf, "PNG")
mr = np.zeros((8, 8, 3), np.uint8)
mr[..., 1] = 235
mr[:, 4:, 1] = 110
mr[:, 4:, 2] = 150
buf2 = io.BytesIO()
Image.fromarray(mr).resize((64, 64), Image.NEAREST).save(buf2, "PNG")


def view(data, target=None):
    while len(body) % 4:
        body.append(0)
    v = {"buffer": 0, "byteOffset": len(body), "byteLength": len(data)}
    if target:
        v["target"] = target
    body.extend(data)
    j["bufferViews"].append(v)
    return len(j["bufferViews"]) - 1


V, N, U, T = np.array(V, np.float32), np.array(N, np.float32), np.array(U, np.float32), np.array(T, np.uint32)
N /= np.linalg.norm(N, axis=1, keepdims=True)
# (which way round: every triangle the way its corners' normals point)
face = np.cross(V[T[:, 1]] - V[T[:, 0]], V[T[:, 2]] - V[T[:, 0]])
back = (face * N[T].sum(1)).sum(1) < 0
T[back] = T[back][:, [0, 2, 1]]


def accessor(arr, t, target, ends=False):
    x = {"bufferView": view(arr.tobytes(), target), "componentType": 5125 if arr.dtype == np.uint32 else 5126, "count": arr.size if t == "SCALAR" else len(arr), "type": t}
    if ends:
        x["min"], x["max"] = arr.min(0).tolist(), arr.max(0).tolist()
    j["accessors"].append(x)
    return len(j["accessors"]) - 1


attr = {"POSITION": accessor(V, "VEC3", 34962, True), "NORMAL": accessor(N, "VEC3", 34962), "TEXCOORD_0": accessor(U, "VEC2", 34962)}
ind = accessor(T.reshape(-1), "SCALAR", 34963)
tex = []
for data, called in ((buf.getvalue(), "belts"), (buf2.getvalue(), "belts_mr")):
    j["images"].append({"bufferView": view(data), "mimeType": "image/png", "name": called})
    j["textures"].append({"sampler": 0, "source": len(j["images"]) - 1})
    tex.append(len(j["textures"]) - 1)
j["materials"].append({"name": "shuttle_belts", "pbrMetallicRoughness": {"baseColorTexture": {"index": tex[0]}, "metallicRoughnessTexture": {"index": tex[1]}}})
SV, SA, ST = np.array(SV, np.float32), np.array(SA, np.float32), np.array(ST, np.uint32)
dark = {"POSITION": accessor(SV, "VEC3", 34962, True), "NORMAL": accessor(np.tile(np.array([0, 1, 0], np.float32), (len(SV), 1)), "VEC3", 34962), "COLOR_0": accessor(SA, "VEC4", 34962)}
j["materials"].append({"name": "shuttle_belts_shade", "alphaMode": "BLEND", "doubleSided": True, "pbrMetallicRoughness": {"baseColorFactor": [0.0, 0.0, 0.0, 0.6], "metallicFactor": 0.0}})
j["meshes"].append({"name": "Belts", "primitives": [{"attributes": attr, "indices": ind, "material": len(j["materials"]) - 2}, {"attributes": dark, "indices": accessor(ST.reshape(-1), "SCALAR", 34963), "material": len(j["materials"]) - 1}]})
like = next(x for x in j["nodes"] if x["name"] == "Bay")
j["nodes"].append({"mesh": len(j["meshes"]) - 1, "name": "Belts", "translation": like["translation"]})
at = j["nodes"].index(like)
mum = next((x for x in j["nodes"] if at in x.get("children", [])), None)
(mum["children"] if mum else j["scenes"][0]["nodes"]).append(len(j["nodes"]) - 1)
while len(body) % 4:
    body.append(0)
j["buffers"][0]["byteLength"] = len(body)
head = json.dumps(j, separators=(",", ":")).encode()
head += b" " * (-len(head) % 4)
with open(dst, "wb") as f:
    f.write(struct.pack("<4sII", b"glTF", 2, 12 + 8 + len(head) + 8 + len(body)))
    f.write(struct.pack("<I4s", len(head), b"JSON") + head)
    f.write(struct.pack("<I4s", len(body), b"BIN\0") + bytes(body))
print(len(V), "points,", len(T), "triangles")
