"""The bunks' bedding on the Mixoo-1 -> bedding.glb and bed_*.jpg

    python3 -I tools/bedding.py assets/env/props/ship/bedding.glb assets/ship

(numpy and PIL only.) The pillows are two sheets sewn together, blown up and
slept on; the blankets lie loose on the mattress, pushed up in folds, their
front over the edge. Everything is in a pod's own frame (metres, x
towards the pillow, z out to the room, y 0 the pod's foot): RoomDressing._bunk
puts it down as it is. Creases are dark in the vertex colours.
"""
import sys, json, struct
import numpy as np
from PIL import Image
OUT, TEX = sys.argv[1], sys.argv[2].rstrip('/') + '/'
TOP = 0.276                      # of the mattress
X0, X1 = -0.585, 1.02            # its ends
ZB = -0.35                       # its back edge
EDGE = {"Up": 0.39, "Low": 0.56} # its front one: the lower bunk's comes out over its pod
HANG = {"Up": 0.095, "Low": 0.125}  # how far it goes over the edge
R = 0.045                        # how round its edges are


# ---------------------------------------------------------------- noise and grids

def smooth_noise(shape, cell, rng):
    h, w = shape
    g = rng.standard_normal((int(h / cell) + 3, int(w / cell) + 3))
    y, x = np.meshgrid(np.arange(h) / cell, np.arange(w) / cell, indexing='ij')
    iy, ix = y.astype(int), x.astype(int); fy, fx = y - iy, x - ix
    fy, fx = fy * fy * (3 - 2 * fy), fx * fx * (3 - 2 * fx)
    return (g[iy, ix] * (1 - fy) + g[iy + 1, ix] * fy) * (1 - fx) + (g[iy, ix + 1] * (1 - fy) + g[iy + 1, ix + 1] * fy) * fx


def grid_normals(P):
    du = np.gradient(P, axis=0); dv = np.gradient(P, axis=1)
    n = np.cross(dv, du); return n / np.maximum(np.linalg.norm(n, axis=2, keepdims=True), 1e-9)


def blur(a, k):
    for _ in range(k):
        b = np.pad(a, 1, mode='edge'); a = (b[:-2, 1:-1] + b[2:, 1:-1] + b[1:-1, :-2] + b[1:-1, 2:] + 4 * a) / 8
    return a


def dark_creases(P, N, k=6, much=26.0):
    """How far each point lies below the cloth round it: that's in shadow."""
    d = np.zeros(P.shape[:2])
    for r in (3, 8, 16):
        Q = np.stack([blur(P[..., i], r) for i in range(3)], -1)
        d += np.einsum('ijk,ijk->ij', Q - P, N)
    return np.clip(1.0 - much * np.maximum(blur(d, 1), 0), 0.42, 1.0)


# ---------------------------------------------------------------- cloth

class Cloth:
    """A sheet of points a fixed way apart, pulled into place a pair at a time."""
    def __init__(s, P, du, dv, bend):
        s.p = P.copy(); s.v = np.zeros_like(P); s.w = np.ones(P.shape[:2]); s.sets = []
        n, m = P.shape[:2]; dd = float(np.hypot(du, dv))
        def pairs(di, dj, rest, k):
            si = max(di, 1); sj = max(abs(dj), 1)
            i, j = np.meshgrid(np.arange(n - di), np.arange(m), indexing='ij')
            ok = (j + dj >= 0) & (j + dj < m); i, j = i[ok], j[ok]
            c = (i // si) % 2 if di else (j // sj) % 2
            for col in (0, 1):
                t = c == col; s.sets.append((i[t], j[t], i[t] + di, j[t] + dj, rest, k))
        pairs(1, 0, du, 1.0); pairs(0, 1, dv, 1.0)
        pairs(1, 1, dd, 0.55); pairs(1, -1, dd, 0.55)
        pairs(3, 0, du * 3, bend); pairs(0, 3, dv * 3, bend)
    def hold(s, its):
        for _ in range(its):
            for a, b, c, d, rest, k in s.sets:
                e = s.p[c, d] - s.p[a, b]; l = np.linalg.norm(e, axis=1)
                wa, wb = s.w[a, b], s.w[c, d]; ws = np.maximum(wa + wb, 1e-9)
                f = (k * (l - rest) / np.maximum(l, 1e-9) / ws)[:, None] * e
                s.p[a, b] += f * wa[:, None]; s.p[c, d] -= f * wb[:, None]


def drape(kind, seed, turn, folds):
    """A blanket laid on the mattress, its front over the edge. folds: rows of
    [where across the bed it starts (x, z), which way it runs, how long, how
    wide, how high], pushed up by whoever got out of it."""
    rng = np.random.default_rng(seed); edge = EDGE[kind]
    h = 0.0105; x0, x1 = -0.535, 0.30
    flat = edge - ZB - 0.03; wide = flat + HANG[kind]
    n, m = int((x1 - x0) / h), int(wide / h)
    u, v = np.meshgrid(np.linspace(0, 1, n), np.linspace(0, 1, m), indexing='ij')
    P = np.zeros((n, m, 3)); x = x0 + (x1 - x0) * u; z = ZB + 0.03 + wide * v
    # it lies loose: here and there a finger's breadth off the sheet, flat again at its hems
    rim = np.minimum(np.minimum(x - x0, x1 - x), z - ZB - 0.03); loose = np.clip(rim / 0.10, 0, 1)
    y = (0.007 + 0.0045 * smooth_noise((n, m), 20, rng) + 0.0022 * smooth_noise((n, m), 9, rng)) * loose
    y = y + 0.006 * np.maximum(smooth_noise((n, m), 15, rng) - 0.55, 0) ** 1.5 * loose
    y = y + 0.005 * np.clip((u - 0.838) / 0.014, 0, 1)                       # (the sheet turned down over it)
    # the creases it had in its locker, folded in four
    y = y + 0.004 * np.exp(-np.abs(x - x0 - 0.5 * (x1 - x0)) / 0.012)
    y = y + 0.004 * np.exp(-np.abs(z - (ZB + 0.03 + 0.5 * wide)) / 0.012)
    wind = 0.030 * smooth_noise((n, m), 24, rng) + 0.008 * smooth_noise((n, m), 10, rng)
    ridge = np.zeros((n, m))
    for (fx, fz), way, long, broad, high in folds:
        a = np.radians(way); q = (x - fx) * np.cos(a) + (z - fz) * np.sin(a); w = -(x - fx) * np.sin(a) + (z - fz) * np.cos(a) + wind * np.clip(q / 0.15, 0, 1.5)
        along = np.clip((q + 0.03) / 0.09, 0, 1) * np.clip((long - q) / (0.6 * long), 0, 1); along = along * along * (3 - 2 * along)
        b = broad * (0.6 + 0.8 * np.clip(q / long, 0, 1))
        # (steep on the side it was pushed from, a long slope on the other, a hollow beside it)
        lee = np.where(w > 0, b * 0.7, b * 1.35); r = high * along * np.exp(-np.abs(w / lee) ** 1.7) - 0.18 * high * along * np.exp(-((w - 1.9 * b) / b) ** 2)
        ridge = np.where(np.abs(r) > np.abs(ridge), r, ridge) + 0.35 * np.where(np.abs(r) > np.abs(ridge), ridge, r)
    y = np.maximum(y + ridge, 0.0)
    # over the edge and down, the hem in waves
    over = np.maximum(z - (edge - R), 0); a = np.minimum(over / R, np.pi / 2); down = np.maximum(over - R * np.pi / 2, 0)
    ny, nz = np.cos(a), np.sin(a); zz = np.where(over > 0, edge - R + R * np.sin(a), z)
    wave = (np.sin(x * 38 + 1.3 * smooth_noise((n, m), 18, rng) + seed) + 0.5 * np.sin(x * 71 + seed * 2.0)) * 0.10 * down
    out = y * (0.55 + 0.45 * ny) + 0.006 + np.maximum(wave + 0.03 * down, -0.002)
    P[..., 1] = TOP - R + R * np.cos(a) - down + out * ny; P[..., 2] = zz + out * nz; P[..., 0] = x
    # turned a little on the bed (the part that hangs goes along)
    P[..., 0] += turn * (P[..., 2] - 0.05); side = np.clip((over - 0.001) * 1e4, 0, 1)
    P[..., 2] += (-turn * (x + 0.12)) * (1 - side); P[..., 1] += turn * (x + 0.12) * np.clip(down / 0.02, 0, 1)
    P[..., 0] = np.maximum(P[..., 0], -0.600); P[..., 2] = np.maximum(P[..., 2], ZB - 0.005)
    return np.stack([blur(P[..., i], 2) for i in range(3)], -1)


def pillow(seed, dent):
    """Two sheets sewn round the edge, blown up, and a head's weight on them."""
    rng = np.random.default_rng(seed); L, W = 0.50, 0.335
    n, m = 40, 58; du, dv = W / (n - 1), L / (m - 1)
    u, v = np.meshgrid(np.linspace(-0.5, 0.5, n), np.linspace(-0.5, 0.5, m), indexing='ij')
    fat = (1 - (2 * u) ** 4) * (1 - (2 * v) ** 4)
    A = np.stack([u * W * 0.97, 0.05 + 0.03 * fat + 0.002 * smooth_noise((n, m), 5, rng) * fat, v * L * 0.97], -1)
    B = A.copy(); B[..., 1] = 0.05 - 0.03 * fat
    top, low = Cloth(A, du, dv, 0.05), Cloth(B, du, dv, 0.05)
    rim = np.zeros((n, m), bool); rim[0], rim[-1], rim[:, 0], rim[:, -1] = True, True, True, True
    head = np.array([dent[0], 0.0, dent[1]]); r = 0.30
    full = W * L * 0.070
    for f in range(260):
        dt = 1 / 60.0
        nt, nb = grid_normals(top.p), -grid_normals(low.p)
        th = (top.p[..., 1] - low.p[..., 1]); vol = float(np.maximum(th, 0).sum() * du * dv)
        press = np.clip((full / max(vol, 1e-5)) - 1.0, -0.3, 1.2) * 30.0
        for c, nn in ((top, nt), (low, nb)):
            c.v += (nn * press - np.array([0, 5.0, 0])) * dt; c.v *= 0.93
        ot, ol = top.p.copy(), low.p.copy(); top.p = top.p + top.v * dt; low.p = low.p + low.v * dt
        for _ in range(6):
            top.hold(2); low.hold(2)
            mid = (top.p[rim] + low.p[rim]) / 2; top.p[rim] = mid; low.p[rim] = mid
            for c in (top, low): c.p[..., 1] = np.maximum(c.p[..., 1], 0.0)
        k = np.clip(f / 120.0, 0, 1); hc = head + np.array([0, 0.125 + r - dent[2] * k, 0])
        # (longer across the pillow than along it)
        d = (top.p - hc) * np.array([1.35, 1, 0.9]); l = np.linalg.norm(d, axis=2); in_ = l < r
        top.p[in_, 1] = hc[1] - np.sqrt(np.maximum(r * r - d[in_, 0] ** 2 - d[in_, 2] ** 2, 0))
        top.p[..., 1] = np.maximum(top.p[..., 1], low.p[..., 1] + 0.004 * (~rim))
        mv = low.p - ol; g = low.p[..., 1] < 0.002; low.p[g] -= np.array([0.6, 0, 0.6]) * mv[g]
        top.v = (top.p - ot) / dt; low.v = (low.p - ol) / dt
        for c in (top, low):
            sp = np.linalg.norm(c.v, axis=2, keepdims=True); c.v *= np.minimum(1, 1.0 / np.maximum(sp, 1e-6))
    # the slip puckers along its seam, and a few creases run out from the hollow
    T = np.stack([blur(top.p[..., i], 2) for i in range(3)], -1); N = grid_normals(T); T[rim] = top.p[rim]
    gap = np.minimum(0.5 - np.abs(u), (0.5 - np.abs(v)) * L / W) * W
    along = np.where((0.5 - np.abs(u)) * W < (0.5 - np.abs(v)) * L, v * L, u * W + 7.0)
    puck = np.sin(along * 165 + 2.2 * smooth_noise((n, m), 9, rng)) * (0.6 + 0.4 * smooth_noise((n, m), 7, rng)) * np.exp(-((gap - 0.014) / 0.016) ** 2) * 0.0024
    a = np.arctan2(T[..., 2] - dent[1], T[..., 0] - dent[0]); q = np.hypot(T[..., 2] - dent[1], T[..., 0] - dent[0])
    rays = np.maximum(np.sin(a * 5 + seed + 1.6 * smooth_noise((n, m), 14, rng)), 0) ** 3 * np.exp(-((q - 0.13) / 0.05) ** 2) * 0.0055
    soft = 0.0012 * smooth_noise((n, m), 6, rng) + 0.0022 * smooth_noise((n, m), 13, rng)
    T += N * ((puck - rays + soft * np.clip(gap / 0.03, 0, 1)) * (~rim))[..., None]
    return T, low.p


# ---------------------------------------------------------------- meshes

class Glb:
    def __init__(s): s.bin = bytearray(); s.views = []; s.accs = []; s.meshes = []; s.nodes = []
    def put(s, a, kind, target):
        while len(s.bin) % 4: s.bin.append(0)
        o = len(s.bin); s.bin += a.tobytes()
        s.views.append({"buffer": 0, "byteOffset": o, "byteLength": a.nbytes, "target": target})
        t = {'f': 5126, 'I': 5125, 'H': 5123}[a.dtype.char if a.dtype.char != 'L' else 'I']
        acc = {"bufferView": len(s.views) - 1, "componentType": t, "count": len(a), "type": kind}
        if kind == "VEC3": acc["min"], acc["max"] = a.min(0).tolist(), a.max(0).tolist()
        s.accs.append(acc); return len(s.accs) - 1
    def mesh(s, name, V, N, UV, C, I):
        f = lambda x: np.asarray(x, np.float32)
        C4 = np.concatenate([np.repeat(f(C)[:, None], 3, 1), np.ones((len(C), 1), np.float32)], 1)
        at = {"POSITION": s.put(f(V), "VEC3", 34962), "NORMAL": s.put(f(N), "VEC3", 34962), "TEXCOORD_0": s.put(f(UV), "VEC2", 34962), "COLOR_0": s.put(C4, "VEC4", 34962)}
        s.meshes.append({"name": name, "primitives": [{"attributes": at, "indices": s.put(np.asarray(I, np.uint32).ravel(), "SCALAR", 34963)}]})
        s.nodes.append({"name": name, "mesh": len(s.meshes) - 1})
        print(name, len(V), "points", len(np.asarray(I).reshape(-1, 3)), "triangles", np.round(np.min(V, 0), 3), np.round(np.max(V, 0), 3))
    def save(s, path):
        j = {"asset": {"version": "2.0", "generator": "tools/bedding.py"}, "scene": 0, "scenes": [{"nodes": list(range(len(s.nodes)))}],
             "nodes": s.nodes, "meshes": s.meshes, "accessors": s.accs, "bufferViews": s.views, "buffers": [{"byteLength": len(s.bin)}]}
        t = json.dumps(j).encode(); t += b' ' * (-len(t) % 4); b = bytes(s.bin) + b'\0' * (-len(s.bin) % 4)
        open(path, 'wb').write(struct.pack('<4sII', b'glTF', 2, 28 + len(t) + len(b)) + struct.pack('<I4s', len(t), b'JSON') + t + struct.pack('<I4s', len(b), b'BIN\0') + b)


def grid_index(n, m, flip=False, base=0, P=None):
    """The triangles of a sheet. P: its points, to cut every square along the
    two corners that face the same way (a fold comes out as a line, not as a saw)."""
    a = (np.arange(n - 1)[:, None] * m + np.arange(m - 1)[None]).ravel() + base
    one = np.stack([a, a + 1, a + m, a + m, a + 1, a + m + 1], 1)
    if P is not None:
        other = np.stack([a, a + 1, a + m + 1, a, a + m + 1, a + m], 1)
        N = grid_normals(P); k = lambda i, j: np.einsum('ijk,ijk->ij', N[i], N[j])
        A = k((slice(None, -1), slice(None, -1)), (slice(1, None), slice(1, None))); B = k((slice(1, None), slice(None, -1)), (slice(None, -1), slice(1, None)))
        one = np.where((A > B).ravel()[:, None], other, one)
    q = one.reshape(-1, 3)
    return q[:, ::-1] if flip else q


def thin(P, N, C, UV, step):
    i = np.unique(np.r_[np.arange(0, P.shape[0], step), P.shape[0] - 1]); j = np.unique(np.r_[np.arange(0, P.shape[1], step), P.shape[1] - 1])
    k = np.ix_(i, j); return P[k], N[k], C[k], UV[k]


def add_blanket(g, name, P):
    N = grid_normals(P); C = dark_creases(P, N)
    n, m = P.shape[:2]; u, v = np.meshgrid(np.linspace(0, 1, n), np.linspace(0, 1, m), indexing='ij')
    P, N, C, UV = thin(P, N, C, np.stack([v, u], -1), 2)
    n, m = P.shape[:2]
    # its hem turned under all round, so it has a thickness where it ends
    rim = np.r_[np.arange(m), np.arange(1, n) * m + m - 1, (n - 1) * m + np.arange(m - 2, -1, -1), np.arange(n - 2, 0, -1) * m]
    V, NN, UU, CC = P.reshape(-1, 3), N.reshape(-1, 3), UV.reshape(-1, 2), C.ravel()
    k = len(rim); under = V[rim] - NN[rim] * 0.011
    # (each side of the hem looks outwards)
    mid = V.mean(0); out = V[rim] - np.roll(V[rim], 1, 0); out = np.cross(NN[rim], out); out /= np.maximum(np.linalg.norm(out, axis=1, keepdims=True), 1e-9)
    if np.einsum('ij,ij->i', out, V[rim] - mid).mean() < 0: out = -out
    A = np.r_[V, V[rim], under]; B = np.r_[NN, (NN[rim] + 2 * out) / np.linalg.norm(NN[rim] + 2 * out, axis=1, keepdims=True), out]
    base = len(V); I = [grid_index(n, m, P=P)]
    a = base + np.arange(k); b = base + (np.arange(k) + 1) % k
    I += [np.stack([a, a + k, b], 1), np.stack([b, a + k, b + k], 1)]
    g.mesh(name, A, B, np.r_[UU, UU[rim], UU[rim]], np.r_[CC, CC[rim] * 0.9, CC[rim] * 0.55], np.concatenate(I))


def add_pillow(g, name, T, L):
    for_top = grid_normals(T); low = -grid_normals(L); n, m = T.shape[:2]
    u, v = np.meshgrid(np.linspace(0, 1, n), np.linspace(0, 1, m), indexing='ij'); UV = np.stack([v, u], -1)
    ct = dark_creases(T, for_top, much=20.0); foot = np.clip(L[..., 1] / 0.02, 0, 1) * 0.4 + 0.45
    # (the seam's normals look outwards)
    rim = np.zeros((n, m), bool); rim[0], rim[-1], rim[:, 0], rim[:, -1] = True, True, True, True
    s = for_top + low; s /= np.maximum(np.linalg.norm(s, axis=2, keepdims=True), 1e-9)
    for_top[rim] = 0.5 * for_top[rim] + 0.5 * s[rim]
    T, for_top, ct, _ = thin(T, for_top, ct, UV, 2); L, low, foot, UV = thin(L, low, foot, UV, 2); n, m = T.shape[:2]
    V = np.r_[T.reshape(-1, 3), L.reshape(-1, 3)]
    g.mesh(name, V, np.r_[for_top.reshape(-1, 3), low.reshape(-1, 3)], np.r_[UV.reshape(-1, 2), UV.reshape(-1, 2)], np.r_[ct.ravel(), foot.ravel()],
           np.r_[grid_index(n, m, P=T), grid_index(n, m, True, n * m)])


def add_mattress(g, name, edge):
    """A mattress with a sheet drawn tight over it: a flat top with a hollow where
    a man lies, a cord sewn along its upper and lower edge, and its sides, which
    pucker a little along the cords and swell between them. The cloth's threads
    are as wide on the sides as on top (you look straight at the upper one's side
    from the door)."""
    lo, hi = np.array([X0, 0.156, ZB]), np.array([X1, TOP, edge]); c, h = (lo + hi) / 2, (hi - lo) / 2; rc = 0.075
    # once round it: [where on the outline, which way is out, how far along], from the middle of its back
    lx, lz = h[0] - rc, h[2] - rc; turns = []
    def line(p, q, n): turns.extend(("l", p + (q - p) * t, None) for t in np.linspace(0, 1, n + 1)[1:-1])
    def bend(m, a0): turns.extend(("b", m, a0 + t * np.pi / 2) for t in np.linspace(0, 1, 6))
    v = lambda x, z: np.array([x, z], float); nl, ns = 34, 16
    turns.append(("l", v(0, -h[2]), None)); line(v(0, -h[2]), v(lx, -h[2]), nl // 2); bend(v(lx, -lz), -np.pi / 2)
    line(v(h[0], -lz), v(h[0], lz), ns); bend(v(lx, lz), 0.0); line(v(lx, h[2]), v(-lx, h[2]), nl); bend(v(-lx, lz), np.pi / 2)
    line(v(-h[0], lz), v(-h[0], -lz), ns); bend(v(-lx, -lz), np.pi); line(v(-lx, -h[2]), v(0, -h[2]), nl // 2); turns.append(turns[0])
    def ring(d):
        """The outline, d further in (or out)."""
        out = np.zeros((len(turns), 2)); end = h[[0, 2]]
        for i, (kind, p, a) in enumerate(turns):
            if kind == "b": out[i] = p + max(rc - d, 0.0) * np.array([np.cos(a), np.sin(a)]) - np.sign(p) * max(d - rc, 0.0)
            else: out[i] = p - np.sign(p) * d * (np.abs(np.abs(p) - end) < 1e-9)
        return np.clip(out, d - end, end - d)
    base = ring(0.0); along = np.r_[0, np.cumsum(np.linalg.norm(np.diff(base, axis=0), axis=1))]; along *= round(along[-1] * 4) / 4 / along[-1]
    rng = np.random.default_rng(7); slow = np.interp(along, np.linspace(0, along[-1], 60), rng.standard_normal(60)); slow[-1] = slow[0]
    puck = 0.5 * np.sin(along / along[-1] * 2 * np.pi * 47 + 1.4 * slow) + 0.5 * np.sin(along / along[-1] * 2 * np.pi * 29 + 1.1 * slow)
    r, cord = 0.026, 0.0055; T, B = hi[1], lo[1]
    # each strip: rows of [how far in, how high, how dark, how much it puckers]
    top = [[h[2] * (1 - t), T, 0.90, 0.0] for t in (0.0, 0.3, 0.55, 0.72, 0.83)] + [[0.055, T - 0.001, 0.90, 0.4], [r + 0.011, T - 0.003, 0.88, 0.8]]
    top += [[r * (1 - np.sin(a)) + 0.009, T - 0.003 - r * (1 - np.cos(a)), 0.88 - 0.42 * (k == 4), 1.0 - 0.2 * k] for k, a in enumerate(np.radians([18, 40, 60, 78, 90]))]
    def welt(y): return [[0.009 - 0.0095 * np.sin(a), y + cord * np.cos(a), 0.55 + 0.45 * np.sin(a), 0.0] for a in np.radians([0, 35, 70, 110, 145, 180])]
    yt, yb = T - 0.003 - r - cord, B + 0.017
    side = [[0.009 - 0.007 * np.sin(np.pi * t), (yt - cord) * (1 - t) + (yb + cord) * t, 0.46 + 0.36 * min(np.sin(np.pi * t) * 2.0, 1.0) - 0.10 * t, max(0.0, np.cos(2 * np.pi * t))] for t in (0.0, 0.1, 0.25, 0.5, 0.75, 0.9, 1.0)]
    foot = [[0.009, yb - cord, 0.45, 0.0], [0.014, B + 0.004, 0.36, 0.0], [0.03, B, 0.30, 0.0]]
    V, N, UV, C, I = [], [], [], [], []
    for what, rows in (("top", top), ("cord", welt(yt)), ("side", side), ("cord", welt(yb)), ("foot", foot)):
        P = np.zeros((len(rows), len(turns), 3)); q = np.zeros(P.shape[:2] + (2,)); dark = np.zeros(P.shape[:2]); down = 0.0
        for i, (d, y, shade, much) in enumerate(rows):
            if i: down += np.hypot(d - rows[i - 1][0], y - rows[i - 1][1])
            pull = 0.0022 * much * puck if what == "side" else 0.0
            o = ring(d)
            P[i, :, 0], P[i, :, 2] = o[:, 0] * (1 - pull / h[0]), o[:, 1] * (1 - pull / h[2]); P[i, :, 1] = y
            if what == "top":
                P[i, :, 1] += -0.007 * np.exp(-(o[:, 1] / 0.2) ** 2) * np.exp(-((o[:, 0] + 0.1) / 0.6) ** 4) * (d > 0.05) + 0.0016 * much * puck
            # (over the edge of the top the cloth goes on as if it lay flat)
            q[i] = ring(rows[0][0] - down)[:, ::-1] + 1 if what == "top" else np.c_[along, np.full(len(along), y)]
            dark[i] = shade + (0.03 * much * puck)
        n, m = P.shape[:2]; J = grid_index(n, m); F = P.reshape(-1, 3); fn = np.cross(F[J[:, 1]] - F[J[:, 0]], F[J[:, 2]] - F[J[:, 0]])
        ok = np.linalg.norm(fn, axis=1) > 1e-8; J, fn = J[ok], fn[ok]
        nn = np.zeros_like(F)
        for k in range(3): np.add.at(nn, J[:, k], fn)
        nn = nn.reshape(n, m, 3); nn[:, 0] += nn[:, -1]; nn[:, -1] = nn[:, 0]
        nn = nn.reshape(-1, 3); nn /= np.maximum(np.linalg.norm(nn, axis=1, keepdims=True), 1e-12)
        out = np.c_[F[:, 0], np.where(F[:, 1] > T - 0.02, 0.4, 0.0), F[:, 2]]
        if np.einsum('ij,ij->i', nn, out).mean() < 0: nn = -nn; J = J[:, ::-1]
        if what == "top": nn[:len(turns)] = [0, 1, 0]           # (its middle is a line: no way of its own)
        I.append(J + sum(len(a) for a in V)); V.append(F + np.array([c[0], 0, c[2]])); N.append(nn); UV.append(q.reshape(-1, 2)); C.append(np.clip(dark.ravel(), 0.2, 1.0))
    g.mesh(name, np.concatenate(V), np.concatenate(N), np.concatenate(UV), np.concatenate(C), np.concatenate(I))


# ---------------------------------------------------------------- the cloths

def normal_map(h, much):
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * much; gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * much
    n = np.dstack([-gx, gy, np.ones_like(h)]); n /= np.linalg.norm(n, axis=2, keepdims=True); return n


def save(a, name): Image.fromarray((np.clip(a, 0, 1) * 255).round().astype('uint8')).save(TEX + name, quality=91)


def wrap_noise(n, cell, rng):
    k = n // cell; g = rng.standard_normal((k, k)); im = np.tile(g, (3, 3)); i = Image.fromarray(im.astype(np.float32)).resize((3 * n, 3 * n), Image.BICUBIC); return np.asarray(i)[n:2 * n, n:2 * n]


def textures():
    rng = np.random.default_rng(3); n = 1024
    y, x = np.mgrid[0:n, 0:n]
    # wool: a twill with fluff on it, dark blue, two pale bands across the foot, the sheet turned down over the head end
    tw = 0.5 + 0.5 * np.sin((x + y) * 2 * np.pi / 8.0); tw2 = 0.5 + 0.5 * np.sin((x - y) * 2 * np.pi / 8.0)
    fluff = 0.5 * wrap_noise(n, 4, rng) + 0.5 * wrap_noise(n, 8, rng); cloud = wrap_noise(n, 128, rng) + 0.6 * wrap_noise(n, 64, rng)
    h = 0.55 * tw + 0.15 * tw2 + 0.22 * fluff
    shade = 0.86 + 0.10 * (tw - 0.5) + 0.05 * fluff + 0.035 * cloud
    navy, pale, sheet = np.array([0.33, 0.42, 0.545]), np.array([0.62, 0.62, 0.60]), np.array([0.80, 0.82, 0.845])
    col = navy[None, None] * shade[..., None]
    # (v runs from the foot, 0, to the head, 1: 0.95 m)
    v = (y + 0.5) / n
    wob = 0.0012 * wrap_noise(n, 32, rng)
    for a, b in ((0.105, 0.150), (0.170, 0.182)):
        k = np.clip((v + wob - a) * 400, 0, 1) * np.clip((b - v - wob) * 400, 0, 1); col = col * (1 - k[..., None]) + pale * shade[..., None] * k[..., None]
    t = np.clip((v + wob - 0.845) * 500, 0, 1)
    lin = 0.93 + 0.03 * np.sin(x * 2 * np.pi / 4) * np.sin(y * 2 * np.pi / 4) + 0.02 * wrap_noise(n, 4, rng) + 0.02 * cloud
    col = col * (1 - t[..., None]) + sheet * lin[..., None] * t[..., None]
    h = h * (1 - t) + t * (0.12 * np.sin(x * np.pi / 2) * np.sin(y * np.pi / 2) + 0.9)
    # hems: a seam 2 cm in, its stitches
    e = np.minimum(np.minimum(x, n - 1 - x), np.minimum(y, n - 1 - y)).astype(float)
    seam = np.exp(-((e - 24) / 2.2) ** 2); st = seam * (0.5 + 0.5 * np.sign(np.sin((x + y) * 2 * np.pi / 14)))
    turn = np.exp(-(((v - 0.845) * n) / 5.0) ** 2) * (v < 0.85)
    col *= (1 - 0.35 * seam - 0.45 * turn)[..., None]; col += (0.10 * st)[..., None]
    h = h - 0.9 * seam + 0.5 * (e < 22)
    save(col, "bed_wool.jpg"); save(normal_map(h, 0.55) * 0.5 + 0.5, "bed_wool_n.jpg")
    # linen: plain weave with slubs in it, 25 cm of it, for the pillow and the sheet
    n = 512; y, x = np.mgrid[0:n, 0:n]
    wv = np.sin(x * 2 * np.pi / 8) * np.sign(np.sin(y * 2 * np.pi / 16 + 0.01)) * 0.5
    ph = (np.floor(x / 8) + np.floor(y / 8)) % 2; fx, fy = (x % 8) / 8 - 0.5, (y % 8) / 8 - 0.5
    hh = np.where(ph > 0, 1 - 3 * fy * fy, 1 - 3 * fx * fx)
    slub_h = np.asarray(Image.fromarray(np.tile(rng.standard_normal((n // 8, 4)), (3, 3)).astype(np.float32)).resize((3 * n, 3 * n), Image.BICUBIC))[n:2 * n, n:2 * n]
    slub_v = np.asarray(Image.fromarray(np.tile(rng.standard_normal((4, n // 8)), (3, 3)).astype(np.float32)).resize((3 * n, 3 * n), Image.BICUBIC))[n:2 * n, n:2 * n]
    a = 0.90 + 0.07 * (hh - 0.7) + 0.022 * slub_h + 0.022 * slub_v + 0.012 * wrap_noise(n, 4, rng)
    save(np.repeat(a[..., None], 3, 2), "bed_linen.jpg"); save(normal_map(hh + 0.25 * slub_h + 0.25 * slub_v, 0.35) * 0.5 + 0.5, "bed_linen_n.jpg")


if __name__ == "__main__":
    textures()
    g = Glb()
    for kind in ("Up", "Low"): add_mattress(g, "Mattress" + kind, EDGE[kind])
    for i, (seed, dent) in enumerate(((1, (0.0, 0.01, 0.062)), (2, (0.02, -0.06, 0.048)), (5, (-0.02, 0.06, 0.070)))):
        add_pillow(g, "Pillow%d" % i, *pillow(seed, dent))
    # one made in the morning, one kicked back, one somebody has just rolled out of
    for kind in ("Up", "Low"):
        e = EDGE[kind]
        for i, (seed, turn, folds) in enumerate((
                (11, 0.015, [((0.28, e - 0.02), 200, 0.55, 0.026, 0.017), ((0.26, e - 0.18), 188, 0.40, 0.022, 0.012), ((-0.5, e + 0.03), -28, 0.30, 0.024, 0.015), ((0.27, -0.25), 165, 0.35, 0.024, 0.011)]),
                (12, -0.045, [((0.24, e - 0.05), 222, 0.62, 0.030, 0.030), ((0.12, e + 0.02), 236, 0.52, 0.026, 0.026), ((0.27, e - 0.22), 205, 0.55, 0.028, 0.024), ((-0.02, e + 0.05), 250, 0.42, 0.024, 0.020), ((-0.5, -0.05), 20, 0.35, 0.025, 0.014)]),
                (13, 0.055, [((0.22, -0.28), 128, 0.60, 0.032, 0.032), ((0.27, -0.12), 142, 0.62, 0.028, 0.028), ((0.05, -0.30), 118, 0.50, 0.026, 0.024), ((0.28, 0.08), 160, 0.50, 0.030, 0.022), ((-0.30, e + 0.02), 285, 0.28, 0.024, 0.018)]))):
            add_blanket(g, "Blanket%s%d" % (kind, i), drape(kind, seed, turn, folds))
    g.save(OUT)
