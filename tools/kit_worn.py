#!/usr/bin/env python3
"""The hallway kit as a warship wears it (LiveSet.hall). Out of the kit's own
two files it makes:
  assets/models/hallway_worn.glb   the same pieces, the same places on their
      paint sheet, but the soft rolls get the edges of pressed plate (their
      corner turns in a finger's width, not over their whole side), and every
      plate is riveted down along its edges;
  assets/ship/hallway_worn.png     their paint sheet, eight times as sharp:
      neutral grey, real gratings, tread plates in the deck.
      A = 1 where it is painted, less where it is bare steel.
Usage: kit_worn.py GAME_FOLDER"""
import sys, os, json, struct, numpy as np
from collections import defaultdict
from PIL import Image, ImageDraw, ImageFilter

GAME = sys.argv[1]
KITS = ["hallway_kit.glb", "hallway_kit_extras.glb"]
USED = """Door_Big_L Door_Big_R Door_Small_Top Door_Small_Bottom Hall_Door_End Hall_Door_Large Hall_Door_SmallOne
Hall_Door_SmallTwo Hall_End Hall_Junction_X Hall_Light Hall_NoLight Hall_NoLight_Window Hall_NoLight__90Turn
Room_Big_Square Room_Long_R Room_Medium_R Room_Small""".split()
STEEL = (2.5 / 8, 2.5 / 8)            # where on the sheet the rivets get their paint
KINDS = {5121: 'u1', 5123: 'u2', 5125: 'u4', 5126: 'f4'}
WIDE = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}


# ---------------------------------------------------------------- the pieces

def read(path):
    raw = open(path, 'rb').read(); n = struct.unpack('<I', raw[12:16])[0]
    j = json.loads(raw[20:20 + n]); blob = raw[28 + n:]
    def acc(i):
        a = j['accessors'][i]; v = j['bufferViews'][a['bufferView']]
        return np.frombuffer(blob, KINDS[a['componentType']], a['count'] * WIDE[a['type']], v.get('byteOffset', 0) + a.get('byteOffset', 0)).reshape(-1, WIDE[a['type']])
    out = {}
    for nd in j['nodes']:
        if 'mesh' in nd:
            out[nd['name']] = [(j['materials'][p['material']]['name'].split('.')[0], acc(p['attributes']['POSITION']).astype(float), acc(p['attributes']['NORMAL']).astype(float),
                                acc(p['attributes']['TEXCOORD_0']).astype(float), acc(p['indices']).reshape(-1, 3).astype(int)) for p in j['meshes'][nd['mesh']]['primitives']]
    return out


class Sets:
    def __init__(self, n): self.up = list(range(n))
    def top(self, x):
        while self.up[x] != x: self.up[x] = self.up[self.up[x]]; x = self.up[x]
        return x
    def join(self, a, b): self.up[self.top(a)] = self.top(b)


def bends(a, b):
    return abs(a[0] * b[1] - a[1] * b[0]) > 0.01 * np.linalg.norm(a) * np.linalg.norm(b)


def rivets_on(loops, u_, v_, narrow):
    """Where they go on one flat plate: a finger from its edge, a hand apart."""
    far = 0.075; out = []
    ends = []
    for L in loops:
        for k in range(len(L)):
            ends.append((L[k], L[(k + 1) % len(L)]))
    def clear(p, d):
        for a, b in ends:
            t = np.clip(np.dot(p - a, b - a) / max(np.dot(b - a, b - a), 1e-9), 0, 1)
            if np.linalg.norm(p - a - t * (b - a)) < d: return False
        # (inside: an odd number of edges to the right of it)
        n = 0
        for a, b in ends:
            if (a[1] > p[1]) != (b[1] > p[1]) and p[0] < a[0] + (p[1] - a[1]) / (b[1] - a[1]) * (b[0] - a[0]): n += 1
        return n % 2 == 1
    apart = 1.3 if narrow else 0.6
    for a, b in ends:
        long = np.linalg.norm(b - a)
        if long < 0.24 or (narrow and long < 0.5): continue
        d = (b - a) / long; side = np.array([-d[1], d[0]])
        n = max(2, int(round((long - 2 * far) / apart)) + 1)
        for t in np.linspace(far, long - far, n):
            for s in (side, -side):
                p = a + d * t + s * far
                if clear(p, far * 0.93) and all(np.linalg.norm(p - q) > 0.13 for q in out): out.append(p)
    return out


def dome(at, f, r=0.0245, h=0.0125):
    """Six sides and a top: its normals make it round, it's four dots on a screen."""
    x = np.cross(f, [0.31, 0.94, 0.12]); x /= np.linalg.norm(x); y = np.cross(f, x); V = [at + f * h]; N = [f]
    for k in range(6):
        o = x * np.cos(k * np.pi / 3) + y * np.sin(k * np.pi / 3); n = o * 1.5 + f
        V.append(at + o * r - f * 0.001); N.append(n / np.linalg.norm(n))
    return V, N, [(0, 1 + k, 1 + (k + 1) % 6) for k in range(6)]


def wear(name, v, n, uv, tri):
    """New normals for the rolls and plates, and their rivets behind them."""
    _, w = np.unique(np.round(v * 500).astype(int), axis=0, return_inverse=True); w = w.ravel()
    t = v[tri]; fn = np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]); ar = np.linalg.norm(fn, axis=1); fn /= np.maximum(ar, 1e-9)[:, None]; ar /= 2
    # (which way round this file has its triangles)
    way = np.sign(np.sum(np.sum(fn * n[tri].mean(1), 1) * ar))
    fn *= way
    bits = Sets(w.max() + 1); flats = Sets(len(tri)); edges = defaultdict(list)
    for k, (a, b, c) in enumerate(w[tri]):
        bits.join(a, b); bits.join(b, c)
        for e in ((a, b), (b, c), (c, a)): edges[(min(e), max(e))].append(k)
    for ks in edges.values():
        for a in ks:
            for b in ks:
                if a < b and ar[a] > 1e-6 and ar[b] > 1e-6 and fn[a] @ fn[b] > 0.9995: flats.join(a, b)
    bit = np.array([bits.top(x) for x in w[tri][:, 0]]); flat = np.array([flats.top(k) for k in range(len(tri))])
    new = n.copy(); new_uv = uv.copy(); V, N, U, I = [], [], [], []; many = 0
    for b in np.unique(bit):
        ks = np.where(bit == b)[0]; much = defaultdict(float)
        for k in ks: much[flat[k]] += ar[k]
        first = max(much, key=much.get); f = fn[first]
        lie = np.array([0, 0, 1.0]) if abs(f[1]) > 0.98 or abs(f[2]) < 0.5 else np.array([1.0, 0, 0])
        e = lie - f * (lie @ f); e /= np.linalg.norm(e); g = np.cross(f, e)
        ways = np.array([f, -f, e, -e, g, -g])
        square = ar[ks][(fn[ks] @ ways.T).max(1) > 0.998].sum() / ar[ks].sum()
        cell = np.floor(uv[tri[ks]].mean((0, 1)) * 8).astype(int)
        if (square > 0.40 and len(ks) >= 20 or square > 0.22 and len(ks) >= 100) and cell[1] >= 3:
            vs = np.unique(tri[ks]); d = np.maximum(n[vs] @ ways.T, 0.0) ** 7.0
            q = d @ ways; new[vs] = q / np.linalg.norm(q, axis=1)[:, None]
        # Not every plate came out of the same tin: the course of plates at the height
        # of a man's head, and the odd one low on the wall, are a shade darker.
        low, high_ = v[tri[ks]].min((0, 1)), v[tri[ks]].max((0, 1))
        if cell[0] >= 6 and cell[1] >= 6 and square > 0.40 and (low[1] > 3.05 and high_[1] < 4.0 or abs(f[1]) > 0.3 and high_[1] < 2.6 and (high_ - low).max() < 1.75):
            new_uv[np.unique(tri[ks])] -= [0.5, 0.0]
        if cell[1] < 3 or cell[0] == 5 and cell[1] == 7 or cell[0] == 4 and cell[1] == 7: continue
        # rivets: only on what faces the room, and on all plates of a wall that lie alike
        for i, a in much.items():
            if a < 0.10: continue
            fk = ks[flat[ks] == i]; f = fn[fk[0]]
            if f @ fn[first] < 0.98 and a < 0.35 * much[first]: continue
            pu = lie - f * (lie @ f) if abs(f @ lie) < 0.9 else np.array([1.0, 0, 0]); pu /= np.linalg.norm(pu); pv = np.cross(f, pu)
            rim = {}
            for k in fk:
                for x, y in ((0, 1), (1, 2), (2, 0)):
                    ex, ey = w[tri[k, x]], w[tri[k, y]]
                    if sum(1 for o in edges[(min(ex, ey), max(ex, ey))] if flat[o] == i) == 1: rim.setdefault(ex, []).append((ey, tri[k, x]))
            loops = []
            while rim:
                at = next(iter(rim)); L = []
                while at in rim:
                    to, vi = rim[at].pop()
                    if not rim[at]: del rim[at]
                    L.append(np.array([v[vi] @ pu, v[vi] @ pv])); at = to
                # straight on isn't a corner
                L = [L[k] for k in range(len(L)) if bends(L[k] - L[k - 1], L[(k + 1) % len(L)] - L[k])]
                if len(L) > 2: loops.append(L)
            if not loops: continue
            pts = np.concatenate(loops); span = pts.max(0) - pts.min(0)
            if span.min() < 0.17: continue
            high = v[tri[fk[0], 0]] @ f
            for p in rivets_on(loops, pu, pv, span.min() < 0.45):
                dv, dn, di = dome(pu * p[0] + pv * p[1] + f * high, f); o = len(v) + len(V)
                V += dv; N += dn; U += [STEEL] * len(dv); many += 1
                I += [(o + a_, o + b_, o + c_) if way > 0 else (o + a_, o + c_, o + b_) for a_, b_, c_ in di]
    print("%-22s %5d triangles, %4d rivets" % (name, len(tri), many))
    if not V: return v, new, new_uv, tri
    return np.concatenate([v, V]), np.concatenate([new, N]), np.concatenate([new_uv, U]), np.concatenate([tri, np.array(I)])


def write(path, pieces):
    blob = bytearray(); views = []; accs = []; meshes = []; nodes = []
    mats = ['M_Enviroment', 'M_Computer', 'M_Glass']
    def put(a, kind, comp, lim=False):
        while len(blob) % 4: blob.append(0)
        views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": a.nbytes}); blob.extend(a.tobytes())
        accs.append({"bufferView": len(views) - 1, "componentType": comp, "count": len(a) if kind != 'SCALAR' else a.size, "type": kind})
        if lim: accs[-1].update(min=a.min(0).tolist(), max=a.max(0).tolist())
        return len(accs) - 1
    for name, prims in pieces.items():
        ps = []
        for m, v, n, uv, tri in prims:
            ps.append({"attributes": {"POSITION": put(v.astype('<f4'), 'VEC3', 5126, True), "NORMAL": put(n.astype('<f4'), 'VEC3', 5126), "TEXCOORD_0": put(uv.astype('<f4'), 'VEC2', 5126)},
                       "indices": put(tri.astype('<u2' if len(v) < 65536 else '<u4').ravel(), 'SCALAR', 5123 if len(v) < 65536 else 5125), "material": mats.index(m)})
        meshes.append({"name": name, "primitives": ps}); nodes.append({"name": name, "mesh": len(meshes) - 1})
    j = {"asset": {"version": "2.0", "generator": "kit_worn.py"}, "scene": 0, "scenes": [{"nodes": list(range(len(nodes)))}], "nodes": nodes, "meshes": meshes, "accessors": accs, "bufferViews": views,
         "buffers": [{"byteLength": len(blob)}], "materials": [{"name": m, **({"emissiveFactor": [1, 1, 1]} if m == 'M_Computer' else {})} for m in mats]}
    s = json.dumps(j, separators=(',', ':')).encode(); s += b' ' * (-len(s) % 4)
    while len(blob) % 4: blob.append(0)
    tmp = path + '.new'
    with open(tmp, 'wb') as f:
        f.write(struct.pack('<4sII', b'glTF', 2, 28 + len(s) + len(blob)) + struct.pack('<I4s', len(s), b'JSON') + s + struct.pack('<I4s', len(blob), b'BIN\0') + blob)
    os.replace(tmp, path)


# ---------------------------------------------------------------- their paint

def paint(path):
    """The sheet is eight by eight fields. S = how much larger it's drawn first."""
    S = 2; F = 256 * S
    # (what isn't drawn anew stays the kit's own, without its yellow)
    old = Image.open(GAME + '/assets/models/hallway_kit_Enviroment Texture.png').convert('L').resize((8 * F, 8 * F), Image.BICUBIC)
    c = old.copy(); a = Image.new('L', c.size, 255); d = ImageDraw.Draw(c); m = ImageDraw.Draw(a)
    def r(x0, y0, x1, y1, k, bare=None):
        """in fields, from a corner"""
        q = (round(x0 * F), round(y0 * F), round(x1 * F) - 1, round(y1 * F) - 1)
        if q[2] >= q[0] and q[3] >= q[1]:
            d.rectangle(q, fill=k)
            if bare is not None: m.rectangle(q, fill=bare)
    px = 1.0 / 256                                    # one dot of the finished sheet
    def bolt(x, y, rr=3.6):
        q = lambda e, ox=0, oy=0: [(x * F - e * S + ox * S), (y * F - e * S + oy * S), (x * F + e * S + ox * S), (y * F + e * S + oy * S)]
        d.ellipse(q(rr + 1.6), fill=50); d.ellipse(q(rr), fill=122); d.ellipse(q(rr * 0.62, -0.7, -0.7), fill=176); m.ellipse(q(rr), fill=110)
    # the walls and rolls: light, and dark only where a roll goes back into the wall
    for y in range(2 * F):
        t = y / (2 * F)
        k = np.interp(t, [0, 0.60, 0.74, 0.88, 1.0], [184, 184, 160, 84, 34])
        d.line([(6 * F, 6 * F + y), (8 * F, 6 * F + y)], fill=int(k))
        d.line([(2 * F, 6 * F + y), (4 * F, 6 * F + y)], fill=int(k * 0.70))        # (a shade darker: see wear)
    r(5, 7, 6, 8, 44); r(5, 2, 6, 3, 70); r(4, 7, 5, 8, 84, 170); r(2, 2, 3, 3, 150, 60)
    # the leaves of the doors: dark plate
    for y in range(2 * F):
        d.line([(4 * F, 3 * F + y), (6 * F, 3 * F + y)], fill=int(np.interp(y / (2 * F), [0, 0.3, 1.0], [112, 104, 58])))
    # the deck: half of a module's half, its middle to the right (it's mirrored)
    r(6, 2, 8, 5, 146)
    r(6.0, 2, 6.42, 5, 128)                              # the strip along the gutters
    r(6.42 - 1.6 * px, 2, 6.42 + 1.6 * px, 5, 40)
    for y in (3.03, 3.86, 4.80): r(6.42, y - 1.3 * px, 8, y + 1.3 * px, 52)
    for y in np.arange(2.14, 5, 0.41): bolt(6.35, y, 3.0)
    def tread(x0, y0, x1, y1, frame=6):
        """a plate with a pattern to stand on, let into the deck"""
        r(x0 - 4 * px, y0 - 4 * px, x1, y1 + 4 * px, 34)
        r(x0, y0, x1, y1, 100, 150)
        g = 14 * px; i = 0; y = y0 + (frame + 7) * px
        while y < y1 - (frame + 4) * px:
            x = x0 + (frame + 8 + (7 if i % 2 else 0)) * px; j = i
            while x < x1 - 4 * px:
                s = 1 if i % 2 else -1; dx, dy = 4.3 * px * F, 2.6 * px * F * s
                for o, k, wd in ((1.4 * S, 54, 3.2 * S), (0, 156, 2.6 * S)):
                    d.line([(x * F - dx + o * 0.5, y * F - dy + o), (x * F + dx + o * 0.5, y * F + dy + o)], fill=k, width=round(wd))
                m.line([(x * F - dx, y * F - dy), (x * F + dx, y * F + dy)], fill=60, width=round(2.6 * S))
                x += g; j += 1
            y += g * 0.5; i += 1
        r(x0, y0, x1, y0 + 1.6 * px, 138); r(x0, y0, x0 + 1.6 * px, y1, 138)
        for by in (y0 + 6 * px, y1 - 6 * px): bolt(x0 + 6 * px, by, 2.6)
    tread(6.54, 3.20, 8, 3.66); tread(6.54, 3.95, 8, 4.60)
    # gratings: bars across, two rails along, the dark under them
    def grate(x0, y0, x1, y1, step, bar, rails=()):
        r(x0, y0, x1, y1, 12, 255); y = y0 + (step - bar) * 0.5
        while y + bar < y1:
            r(x0, y, x1, y + bar, 92, 120); r(x0, y, x1, y + bar * 0.34, 150, 70); y += step
        for x in rails: r(x - 2.2 * px, y0, x + 2.2 * px, y1, 78, 120); r(x - 2.2 * px, y0, x - 1.0 * px, y1, 132, 80)
    r(5, 0, 6, 2, 96, 200)
    for k in range(4):
        y0 = 0.10 + k * 0.45; y1 = y0 + 0.39
        r(5.20, y0 - 3 * px, 5.80, y1 + 3 * px, 42)
        grate(5.22, y0, 5.78, y1, 9 * px, 4.4 * px, (5.36, 5.50, 5.64))
        for x in (5.11, 5.89):
            bolt(x, y0 + 8 * px, 2.6); bolt(x, y1 - 8 * px, 2.6)
    r(6, 0, 8, 2, 90, 190)
    for i in range(4):
        for k in range(4):
            x0 = 6.05 + i * 0.5; y0 = 0.05 + k * 0.5
            grate(x0, y0, x0 + 0.40, y0 + 0.40, 17 * px, 8 * px, (x0 + 0.2,))
    # the lift arrow on the doors
    r(7, 5, 8, 6, 92); cy = 5.46
    d.polygon([(7.25 * F, cy * F), (7.52 * F, (cy - 0.19) * F), (7.52 * F, (cy + 0.19) * F)], fill=205)
    for x, w_ in ((7.55, 0.03), (7.60, 0.05), (7.67, 0.08)): r(x, cy - 0.19, x + w_, cy + 0.19, 205)
    c = c.resize((8 * 256, 8 * 256), Image.LANCZOS); a = a.resize(c.size, Image.LANCZOS)
    g = np.asarray(c, np.float32); rgb = np.stack([g * 0.985, g, g * 0.945], -1)      # (the ship's lamps are blue enough)
    out = Image.fromarray(np.dstack([np.clip(rgb, 0, 255), np.asarray(a, np.float32)]).astype(np.uint8), 'RGBA')
    out.save(path + '.new', 'PNG', optimize=True); os.replace(path + '.new', path)


kit = {}
for k in KITS: kit.update(read(GAME + '/assets/models/' + k))
write(GAME + '/assets/models/hallway_worn.glb', {u: [(p[0], *wear(u, *p[1:])) if p[0] == 'M_Enviroment' else p for p in kit[u]] for u in USED})
paint(GAME + '/assets/ship/hallway_worn.png')
