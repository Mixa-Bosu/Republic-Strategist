"""The reactor's skin: sixty shell plates and the shading of everything round them.

    python3 -I tools/reactor_core.py assets/env/props/ship/reactor.glb assets/env/props/ship assets/ship
    python3 -I tools/reactor_core.py assets/env/props/ship/generator.glb assets/env/props/ship assets/ship tower

The model comes in plain colours. Its shell is sixty plates of one outline, so
six drawings do for all (core_shell_*.jpg, two across and three down); the strip
below them is the plates' cut sides, which the light inside falls on. The glb is
written again with places on that sheet for the shell, rounder plates, and how
much of the room each corner of the rest sees in its vertex colour (flats 0.8,
as ShipKit.metal wants it). It can be run on its own result.

With `tower` it takes the generator apart by the colours of its own picture:
body, base, pipes, coil and the tube that glows inside, each a material of its
own (coil_tower.glb), and draws the coil's windings (core_coil*.jpg).
"""
import json
import struct
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont

GLB, OUT, PICS = sys.argv[1], sys.argv[2].rstrip('/') + '/', sys.argv[3].rstrip('/') + '/'
FONT = 'assets/fonts/DawnCondensed-700.ttf'
N = 2048                                  # pixels of the sheet
PX = 900.0                                # and of a metre on it
ROW = 560                                 # one drawing's height
RIM = 3 * ROW + 24                        # where the cut sides begin
RIM_H = 96
C = np.array([0.0, 3.92, 0.0])            # the ball's middle, metres
R = 1.688
TILT = 0.27                               # radians from the middle of three plates to one's own
TOP = 0.150                               # metres from a plate's origin to the top of its drawing
# Half the outline, from its lower tip round to the top (metres on the ball).
HALF = [(0.0, -0.446), (0.272, -0.287), (0.553, -0.108), (0.500, 0.064), (0.477, 0.100), (0.454, 0.114), (0.0, 0.138)]
SHAPE = np.array(HALF + [(-x, y) for x, y in HALF[-2:0:-1]])
rng = np.random.default_rng(7)


# ---------------------------------------------------------------- drawing

SS = 2
W, H = 1024 * SS, ROW * SS
MM = PX * SS / 1000.0                     # pixels of a millimetre while drawing
X, Y = np.meshgrid((np.arange(W) + 0.5 - W / 2) / (PX * SS), TOP - (np.arange(H) + 0.5) / (PX * SS))


def inside(shape, X=X, Y=Y):
    """metres to the outline, positive inside"""
    d = np.full(X.shape, 1e9, np.float32); w = np.zeros(X.shape, bool)
    for (ax, ay), (bx, by) in zip(shape, np.roll(shape, -1, 0)):
        ex, ey = bx - ax, by - ay
        t = np.clip(((X - ax) * ex + (Y - ay) * ey) / (ex * ex + ey * ey), 0, 1)
        d = np.minimum(d, np.hypot(X - ax - t * ex, Y - ay - t * ey))
        hit = (ay > Y) != (by > Y)
        w ^= hit & (X < ax + (Y - ay) * ex / (ey if abs(ey) > 1e-9 else 1e-9))
    return np.where(w, d, -d).astype(np.float32)


def shrunk(shape, by):
    """the outline, every side moved in by `by` metres"""
    e = np.roll(shape, -1, 0) - shape; e /= np.linalg.norm(e, axis=1, keepdims=True); n = np.stack([-e[:, 1], e[:, 0]], 1); out = []
    for i in range(len(shape)):
        m = np.stack([n[i - 1], n[i]]); out.append(np.linalg.solve(m, [m[0] @ shape[i] + by, m[1] @ shape[i] + by]))
    return np.array(out)


def rect(cx, cy, hx, hy, r=0.0, turn=0.0):
    """metres to a box with round corners, positive inside"""
    c, s = np.cos(turn), np.sin(turn)
    u = np.abs((X - cx) * c + (Y - cy) * s) - hx + r; v = np.abs(-(X - cx) * s + (Y - cy) * c) - hy + r
    return r - np.hypot(np.maximum(u, 0), np.maximum(v, 0)) - np.minimum(np.maximum(u, v), 0)


def step(d, soft): return np.clip(d / soft + 0.5, 0, 1)


def noise(cell, seed_rng=None):
    """smooth noise, `cell` metres from hill to hill, about -1..1"""
    r = seed_rng or rng; w = max(2, int(W / (cell * PX * SS)) + 2); h = max(2, int(H / (cell * PX * SS)) + 2)
    im = Image.fromarray(r.standard_normal((h, w)).astype(np.float32)).resize((W + 64, H + 64), Image.BICUBIC)
    return np.asarray(im)[32:32 + H, 32:32 + W]


def rough_noise(): return 0.45 * noise(0.16) + 0.3 * noise(0.06) + 0.22 * noise(0.022) + 0.16 * noise(0.008) + 0.10 * noise(0.003)


def letters(text, cx, cy, tall, turn=0.0):
    """a word's ink, 0..1; `tall` metres"""
    f = ImageFont.truetype(FONT, int(tall * PX * SS * 1.36)); l, t, r, b = f.getbbox(text)
    im = Image.new('L', (r - l + 8, b - t + 8)); ImageDraw.Draw(im).text((4 - l, 4 - t), text, 255, font=f)
    if turn: im = im.rotate(np.degrees(turn), expand=True, resample=Image.BICUBIC)
    sheet = Image.new('L', (W, H)); sheet.paste(im, (int(W / 2 + cx * PX * SS - im.width / 2), int((TOP - cy) * PX * SS - im.height / 2)))
    return np.asarray(sheet, np.float32) / 255.0


def hair(count, long, seed):
    r = np.random.default_rng(seed); im = Image.new('L', (W, H)); d = ImageDraw.Draw(im)
    for _ in range(count):
        a = r.uniform(0, np.pi); l = r.uniform(*long) * PX * SS; x, y = r.uniform(0, W), r.uniform(0, H); bow = r.normal(0, 0.12)
        p = [(x + np.cos(a + bow * k) * l * k, y + np.sin(a + bow * k) * l * k) for k in np.linspace(0, 1, 7)]
        d.line(p, fill=int(r.uniform(60, 220)), width=int(r.choice([1, 1, 2, 3])))
    return np.asarray(im, np.float32) / 255.0


def plate(k):
    """one drawing: colour, height (metres), roughness, metal, own light"""
    edge = inside(SHAPE); frame = 0.050
    enamel = np.array([[0.50, 0.52, 0.53], [0.47, 0.50, 0.52], [0.52, 0.52, 0.50], [0.49, 0.51, 0.53], [0.45, 0.48, 0.51], [0.51, 0.52, 0.52]][k])
    dark = np.array([0.215, 0.235, 0.262])
    col = np.empty((H, W, 3), np.float32); col[:] = dark
    h = np.zeros((H, W), np.float32); glow = np.zeros((H, W), np.float32); lines = [np.abs(edge)]
    inner = edge - frame                                   # the painted plate inside its dark frame
    # Its seams: every drawing is cut up another way.
    cuts = [[], [('v', 0.0, -1, 1)], [('h', -0.120, -1, 1)], [('v', -0.215, -1, 1), ('v', 0.215, -1, 1)], [('d', 0.0, 0, 0)], [('h', -0.045, -1, 1), ('v', 0.13, -0.045, 1)]][k]
    seam = np.full((H, W), 1.0, np.float32); tone = np.zeros((H, W), np.float32)
    for kind, at, lo, hi in cuts:
        if kind == 'v': d = np.abs(X - at); on = (Y > lo) & (Y < hi); tone += np.where((X > at) & on, 0.5, -0.5)
        elif kind == 'h': d = np.abs(Y - at); on = (X > lo) & (X < hi); tone += np.where(Y < at, 0.7, -0.3)
        else: d = np.abs(X * 0.55 + (Y + 0.1) * 0.835); on = X < 9; tone += np.where(X * 0.55 + (Y + 0.1) * 0.835 > 0, 0.6, -0.5)
        seam = np.minimum(seam, np.where(on, d, 1.0))
    body = np.minimum(inner, seam - 0.0022)
    paint = step(inner, 0.0012)[..., None]
    col = col * (1 - paint) + paint * (enamel * (1 + 0.075 * tone)[..., None])
    h += 0.0022 * step(body, 0.004) - 0.010 * (1 - step(edge - 0.004, 0.010)) - 0.0022 * (1 - step(np.abs(inner) - 0.002, 0.002))
    lines += [np.abs(inner), np.where(inner > 0, np.abs(seam - 0.0022), 1.0)]
    # What sits on it.
    holes = np.zeros((H, W), np.float32)
    def hatch(cx, cy, hx, hy, tint=None):
        nonlocal h, col
        d = rect(cx, cy, hx, hy, 0.012); h = h - 0.0020 * (1 - step(np.abs(d) - 0.0018, 0.0018)) + 0.0012 * step(d - 0.004, 0.003); lines.append(np.abs(d))
        if tint is not None: a = step(d - 0.002, 0.0015)[..., None]; col[:] = col * (1 - a) + a * np.array(tint)
        for sx in (-1, 1):
            for sy in (-1, 1): bolt(cx + sx * (hx - 0.013), cy + sy * (hy - 0.013), 0.0042)
    def bolt(cx, cy, r=0.0075):
        nonlocal h, col
        x0, x1 = [int(np.clip(W / 2 + (cx + s * r * 3) * PX * SS, 0, W)) for s in (-1, 1)]; y0, y1 = [int(np.clip((TOP - cy + s * r * 3) * PX * SS, 0, H)) for s in (-1, 1)]
        if x1 <= x0 or y1 <= y0: return
        q = (slice(y0, y1), slice(x0, x1)); d = r - np.hypot(X[q] - cx, Y[q] - cy); a = rng.uniform(0, np.pi)
        slot = np.abs((X[q] - cx) * np.sin(a) - (Y[q] - cy) * np.cos(a)); top = step(d, 0.0016)
        h[q] += 0.0030 * top - 0.0018 * step(d - 0.0015, 0.001) * (1 - step(slot - 0.0009, 0.0008)) - 0.0012 * (1 - step(np.abs(d + 0.002) - 0.001, 0.0015))
        col[q] = col[q] * (1 - top[..., None]) + top[..., None] * np.array([0.36, 0.37, 0.385])
        col[q] *= (1 - 0.45 * np.exp(-np.maximum(-d, 0) / 0.0035) * (d < 0))[..., None]
    def slots(cx, cy, count, wide, tall, gap, turn=0.0):
        nonlocal h, col, glow
        for i in range(count):
            o = (i - (count - 1) / 2) * gap; d = rect(cx - np.sin(turn) * o, cy + np.cos(turn) * o, wide / 2, tall / 2, tall / 2, turn); a = step(d, 0.0015)
            h -= 0.006 * step(d, 0.006); col *= (1 - 0.88 * a)[..., None]; glow[:] = np.maximum(glow, 0.55 * step(d - 0.0012, 0.006)); lines.append(np.abs(d)); np.maximum(holes, a, out=holes)
    turn = TURN[k]; ink = np.zeros((H, W), np.float32); ink_col = np.array([0.13, 0.14, 0.15]); orange = np.zeros((H, W), np.float32)
    if k == 0:
        hatch(0.20, -0.055, 0.085, 0.060); ink = np.maximum(ink, letters('CORE SHELL', -0.21, 0.020, 0.030, turn)); ink = np.maximum(ink, letters('SEGMENT 07', -0.21, -0.020, 0.020, turn))
        slots(0.0, -0.255, 4, 0.11, 0.011, 0.024)
    if k == 1:
        slots(-0.27, -0.02, 6, 0.10, 0.010, 0.0205); orange = np.maximum(orange, step(rect(0.24, -0.02, 0.10, 0.011), 0.001)); ink = np.maximum(ink, letters('R-14', 0.24, -0.095, 0.034, turn))
    if k == 2:
        stripes = step(0.0125 - np.abs((X + Y + 9.0) % 0.05 - 0.025), 0.001); band = step(rect(0.0, 0.062, 0.36, 0.0125), 0.001); orange = np.maximum(orange, band * stripes); ink = np.maximum(ink, band * (1 - stripes))
        hatch(-0.05, -0.215, 0.075, 0.050, [0.30, 0.32, 0.345]); ink = np.maximum(ink, letters('HOT SURFACE', 0.17, 0.010, 0.024, turn))
    if k == 3:
        hatch(0.0, -0.03, 0.150, 0.075); slots(0.0, -0.195, 3, 0.14, 0.012, 0.026); ink = np.maximum(ink, letters('RX-1', -0.33, -0.020, 0.040, turn)); orange = np.maximum(orange, step(rect(0.335, -0.02, 0.012, 0.055), 0.001))
    if k == 4:
        ink = np.maximum(ink, letters('SEGMENT 22', -0.40, -0.020, 0.022, turn)); hatch(0.25, 0.015, 0.070, 0.055, [0.33, 0.35, 0.37]); slots(-0.14, -0.215, 5, 0.09, 0.010, 0.021, 0.587)
    if k == 5:
        hatch(-0.20, -0.135, 0.090, 0.045); orange = np.maximum(orange, step(rect(0.30, 0.03, 0.115, 0.009), 0.001)); ink = np.maximum(ink, letters('COOLANT  B', 0.30, -0.008, 0.024, turn)); slots(0.03, -0.30, 3, 0.09, 0.011, 0.024)
    # Bolts down the middle of the frame, evenly along each side.
    mid = shrunk(SHAPE, 0.026); ring = list(zip(mid, np.roll(mid, -1, 0)))
    for a, b in ring:
        long = np.hypot(*(b - a)); n = int(round(long / 0.092))
        for i in range(n): bolt(*(a + (b - a) * (i + 0.5) / n))
    # Years of heat and hands. Lettering and stripes are worn away with the paint.
    worn = rough_noise(); fine = 0.6 * noise(0.012) + 0.4 * noise(0.004); near = np.minimum.reduce(lines)
    keep = np.clip(1.15 - 0.9 * np.clip(worn + 0.35 * fine - 0.25, 0, 1.2) * 1.4, 0, 1)
    col = col * (1 - (ink * keep * 0.85)[..., None]) + ink_col * (ink * keep * 0.85)[..., None]
    col = col * (1 - (orange * keep * 0.9)[..., None]) + np.array([0.63, 0.33, 0.10]) * (orange * keep * 0.9)[..., None]
    cloud = 0.6 * noise(0.22) + 0.4 * noise(0.07); col *= (1 + 0.07 * cloud + 0.025 * fine)[..., None]
    grime = np.clip(np.exp(-np.maximum(np.minimum(inner, seam), 0) / 0.030) * np.clip(0.55 + 0.8 * noise(0.05), 0, 1.3) + 0.40 * step(0.7 * noise(0.16) + 0.25 * noise(0.05) - 0.65, 1.3), 0, 1) * paint[..., 0]
    col = col * (1 - 0.42 * grime[..., None]) + np.array([0.150, 0.138, 0.122]) * 0.42 * grime[..., None]
    scr = hair(150, (0.02, 0.22), 40 + k) * step(edge - 0.003, 0.002)
    chip = step(0.0055 * np.clip(worn * 1.5 + 0.35 * fine + 0.12, 0, 2.2) - near, 0.0014) * step(edge, 0.002) * (1 - holes)
    patch = step(worn + 0.5 * fine - 1.05, 0.10) * paint[..., 0] * (1 - holes)
    bare = np.clip(np.maximum(chip, 0.85 * patch) + 0.45 * scr, 0, 1)
    steel = np.array([0.47, 0.475, 0.48]) * (1 + 0.08 * fine)[..., None]
    col = col * (1 - 0.8 * bare[..., None]) + steel * 0.8 * bare[..., None]
    # Soot from the gaps, and the colours steel takes on beside them.
    soot = np.exp(-np.maximum(edge, 0) / 0.045) * np.clip(0.75 + 0.55 * cloud + 0.25 * worn, 0, 1.4)
    corner = np.minimum(np.hypot(np.abs(X) - 0.545, Y + 0.02), 9.0); soot = np.clip(soot + 0.65 * np.exp(-corner / 0.075) * np.clip(0.8 + 0.6 * worn, 0, 1.4), 0, 1)
    col = col * (1 - 0.55 * soot[..., None]) + np.array([0.075, 0.066, 0.058]) * 0.55 * soot[..., None]
    temper = np.exp(-((edge - 0.016) / 0.010) ** 2) * np.clip(0.4 + worn, 0, 1); col += temper[..., None] * np.array([-0.010, 0.002, 0.050]); col += (np.exp(-((edge - 0.036) / 0.012) ** 2) * np.clip(0.3 + worn, 0, 1))[..., None] * np.array([0.050, 0.022, -0.012])
    pit = np.clip(np.exp(-near / 0.0035), 0, 1) * (1 - chip); col *= (1 - 0.30 * pit)[..., None]
    h += 0.00035 * bare * -1 - 0.0003 * scr + 0.00010 * fine
    metal = np.clip(0.92 * bare + 0.45 * (1 - paint[..., 0]), 0, 1) * (1 - 0.6 * soot) * (1 - holes)
    rough = np.clip(0.52 + 0.06 * cloud + 0.05 * fine - 0.13 * bare + 0.25 * soot, 0.25, 0.95)
    glow = np.maximum(glow, 0.55 * np.exp(-np.maximum(edge, 0) / 0.0032)); glow = np.maximum(glow, 0.055 * np.exp(-np.maximum(edge, 0) / 0.022))
    return col, h, rough, metal, glow


# Which drawing a plate wears goes by the way it hangs, so that its words can be
# read: the turn of the words on each (radians).
TURN = [0.0, -np.pi / 2, 0.0, np.pi, np.pi / 2, np.pi]


def drawing(up, right, n):
    if abs(up) > abs(right): return ((0, 2) if up > 0 else (3, 5))[n % 2]
    return 1 if right > 0 else 4


def small(a, box=SS):
    a = a if a.ndim == 3 else a[..., None]
    return a.reshape(a.shape[0] // box, box, a.shape[1] // box, box, a.shape[2]).mean((1, 3))


def sheet():
    col = np.empty((N, N, 3), np.float32); col[:] = (0.20, 0.215, 0.235); hh = np.zeros((N, N, 1), np.float32); ro = np.full((N, N, 1), 0.6, np.float32); me = np.full((N, N, 1), 0.3, np.float32); gl = np.zeros((N, N, 1), np.float32)
    for k in range(6):
        c, h, r, m, g = [small(a) for a in plate(k)]; q = (slice(k // 2 * ROW, (k // 2 + 1) * ROW), slice(k % 2 * 1024, (k % 2 + 1) * 1024))
        col[q], hh[q], ro[q], me[q], gl[q] = c, h, r, m, g
        print('plate', k, 'colour', c.mean((0, 1)).round(3), flush=True)
    # The cut sides: from the outer edge (above) to the glowing inside.
    v = np.linspace(0, 1, RIM_H)[:, None]; u = np.arange(N) / N * 2 * np.pi
    ripple = 1 + 0.10 * np.sin(u * 23) * np.sin(u * 7 + 1) + 0.06 * np.sin(u * 61)
    gl[RIM:RIM + RIM_H, :, 0] = np.clip(0.05 + 0.95 * v ** 2.0, 0, 1) * ripple[None]; gl[RIM + RIM_H:RIM + RIM_H + 24] = 1.0
    d = hh[..., 0]; gx = (np.roll(d, -1, 1) - np.roll(d, 1, 1)) * PX / 2; gy = (np.roll(d, -1, 0) - np.roll(d, 1, 0)) * PX / 2
    n = np.dstack([-gx, gy, np.ones_like(d)]); n /= np.linalg.norm(n, axis=2, keepdims=True)
    # Shadow in the grooves: how far below its surroundings a spot lies.
    im = Image.fromarray(d); low = np.asarray(im.resize((N // 8, N // 8), Image.BOX).resize((N, N), Image.BICUBIC)); ao = np.clip(1 - np.clip(low - d, 0, 0.006) * 130, 0.25, 1)
    put(col, 'core_shell.jpg'); put(n * 0.5 + 0.5, 'core_shell_n.jpg'); put(np.dstack([ao, ro[..., 0], me[..., 0]]), 'core_shell_orm.jpg'); put(np.repeat(gl, 3, 2), 'core_shell_glow.jpg', 1024)


def put(a, name, size=N):
    im = Image.fromarray((np.clip(a, 0, 1) * 255).round().astype(np.uint8)); im = im if size == N else im.resize((size, size), Image.BOX); im.save(PICS + name, quality=93, subsampling=0)


# ---------------------------------------------------------------- the model

CT = {5120: np.int8, 5121: np.uint8, 5122: np.int16, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
NC = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}


def read(path):
    """its parts by the name of their material: places, normals, triangles"""
    b = open(path, 'rb').read(); n = struct.unpack('<I', b[12:16])[0]; j = json.loads(b[20:20 + n]); raw = b[28 + n:]
    def acc(i):
        a = j['accessors'][i]; v = j['bufferViews'][a['bufferView']]; dt = CT[a['componentType']]; k = NC[a['type']]
        return np.frombuffer(raw, dt, a['count'] * k, v.get('byteOffset', 0) + a.get('byteOffset', 0)).reshape(a['count'], k)
    parts = {}
    for p in j['meshes'][0]['primitives']:
        parts[j['materials'][p['material']]['name']] = [acc(p['attributes']['POSITION']).astype(float), acc(p['attributes']['NORMAL']).astype(float), acc(p['indices']).astype(int).reshape(-1, 3)]
    return j, parts


def ball(v):
    d = v - C; r = np.linalg.norm(d, axis=-1, keepdims=True); return d / r, r[..., 0]


def groups(tri):
    """triangles that share a corner get one number"""
    key = {}; w = np.array([[key.setdefault(tuple(p), len(key)) for p in t] for t in np.round(tri, 4)]); up = list(range(len(key)))
    def top(a):
        while up[a] != a: up[a] = up[up[a]]; a = up[a]
        return a
    for a, b, c in w: up[top(b)] = top(a); up[top(c)] = top(a)
    return np.array([top(a) for a in w[:, 0]])


def middle(tri):
    w = np.linalg.norm(np.cross(tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0]), axis=1)[:, None]; m = ((tri.mean(1) - C) * w).sum(0); return m / np.linalg.norm(m)


def shell(pos, nrm, idx):
    """the plates' fronts cut finer and rounded, their sides on the strip; their
    backs are left out"""
    tri = pos[idx]; out = ball(tri.mean(1))[0]; face = (nrm[idx].mean(1) * out).sum(1); front = np.where(face > 0.7)[0]; side = np.where(np.abs(face) <= 0.7)[0]
    P, M, U = [], [], []; one = groups(tri[front]); three = groups(tri)
    for n, k in enumerate(np.unique(one)):
        s = front[one == k]; t = tri[s]; mine = middle(t); of = middle(tri[front[three[front] == three[s[0]]]])
        u = mine - of * (mine @ of); u /= np.linalg.norm(u); m = of * np.cos(TILT) + u * np.sin(TILT); u = u * np.cos(TILT) - of * np.sin(TILT); x = np.cross(u, m)
        for _ in range(2 if len(t) < 40 else 0):
            a, b, c = t[:, 0], t[:, 1], t[:, 2]; ab, bc, ca = (a + b) / 2, (b + c) / 2, (c + a) / 2; t = np.concatenate([np.stack(q, 1) for q in ((a, ab, ca), (ab, b, bc), (ca, bc, c), (ab, bc, ca))])
        d, r = ball(t); ang = np.arccos(np.clip(d @ m, -1, 1)); q = d - m * (d @ m)[..., None]; q /= np.linalg.norm(q, axis=-1, keepdims=True) + 1e-12
        fx, fy = q @ x * ang * R, q @ u * ang * R
        edge = np.clip(inside(SHAPE, fx, fy), 0, 1)
        r = r + (R - r) * np.clip(edge / 0.06, 0, 1) ** 0.6; k6 = drawing(u[1], x[1], int(np.arctan2(m[0], m[2]) * 5 / np.pi + 20.1))
        P.append((C + d * r[..., None]).reshape(-1, 3)); M.append(d.reshape(-1, 3))
        U.append(np.stack([(k6 % 2 * 1024 + 512 + fx * PX) / N, (k6 // 2 * ROW + (TOP - fy) * PX) / N], -1).reshape(-1, 2))
    for i in side:
        t = tri[i]; d, r = ball(t); f = np.cross(t[1] - t[0], t[2] - t[0]); f /= np.linalg.norm(f) + 1e-12; run = np.cross(f, d.mean(0)); run /= np.linalg.norm(run) + 1e-12
        P.append(t); M.append(nrm[idx[i]]); U.append(np.stack([(t - C) @ run * PX / N, (RIM + 2 + np.clip((1.672 - r) / 0.060, 0, 1) * (RIM_H - 4)) / N], -1))
    P, M, U = np.concatenate(P), np.concatenate(M), np.concatenate(U)
    _, first, back = np.unique(np.round(np.c_[P, M, U], 4), axis=0, return_index=True, return_inverse=True)
    return P[first], M[first], U[first], back.reshape(-1, 3)


def seen(parts):
    """how much of a half of the sky each corner sees, 0..1"""
    tri = np.concatenate([p[idx] for p, _, idx in parts.values()]); ar = np.linalg.norm(np.cross(tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0]), axis=1) / 2
    r = np.random.default_rng(3); cell = 0.016; n = r.poisson(ar / (cell * 0.55) ** 2) + 1; t = np.repeat(np.arange(len(tri)), n); a, b = r.random((2, len(t))); s = a + b > 1; a[s], b[s] = 1 - a[s], 1 - b[s]
    dots = tri[t, 0] + (tri[t, 1] - tri[t, 0]) * a[:, None] + (tri[t, 2] - tri[t, 0]) * b[:, None]
    g = np.stack(np.meshgrid(np.arange(-3.4, 3.4, cell), np.arange(-3.4, 3.4, cell)), -1).reshape(-1, 2); dots = np.concatenate([dots, np.stack([g[:, 0], np.zeros(len(g)), g[:, 1]], 1)])
    P = np.concatenate([p for p, _, _ in parts.values()]); M = np.concatenate([m for _, m, _ in parts.values()]); at = P + M * 0.022; got = np.zeros(len(P)); full = np.zeros(len(P))
    for i in range(110):
        y = 1 - 2 * (i + 0.5) / 110; w = i * 2.39996; d = np.array([np.sqrt(1 - y * y) * np.cos(w), y, np.sqrt(1 - y * y) * np.sin(w)]); e = np.cross(d, [0.3, 0.9, 0.2] if abs(d[1]) < 0.8 else [1.0, 0, 0]); e /= np.linalg.norm(e); f = np.cross(d, e)
        side = 520; far = np.full(side * side, -1e9); m = dots - [0, 3, 0]; c = (np.clip((m @ e) / cell / 1.05 + side / 2, 0, side - 1)).astype(int) * side + np.clip((m @ f) / cell / 1.05 + side / 2, 0, side - 1).astype(int); z = m @ d
        o = np.argsort(z); far[c[o]] = z[o]
        m = at - [0, 3, 0]; c = (np.clip((m @ e) / cell / 1.05 + side / 2, 0, side - 1)).astype(int) * side + np.clip((m @ f) / cell / 1.05 + side / 2, 0, side - 1).astype(int); k = np.maximum(M @ d, 0); got += k * (m @ d > far[c] - 0.045); full += k
    v = got / np.maximum(full, 1e-6); out = {}; i = 0
    for name, (p, _, _) in parts.items(): out[name] = v[i:i + len(p)]; i += len(p)
    return out


def write(path, j, parts, places, light):
    blob = b''; views, accs, prims = [], [], []
    def put_in(a, kind, target):
        nonlocal blob
        blob += b'\0' * (-len(blob) % 4); views.append({'buffer': 0, 'byteOffset': len(blob), 'byteLength': a.nbytes, 'target': target}); blob += a.tobytes()
        accs.append({'bufferView': len(views) - 1, 'componentType': {np.dtype(np.float32): 5126, np.dtype(np.uint8): 5121, np.dtype(np.uint16): 5123, np.dtype(np.uint32): 5125}[a.dtype], 'count': len(a), 'type': kind}); return len(accs) - 1
    for m, mat in enumerate(j['materials']):
        p, n, idx = parts[mat['name']]; at = put_in(p.astype(np.float32), 'VEC3', 34962); accs[at].update({'min': p.min(0).astype(np.float32).tolist(), 'max': p.max(0).astype(np.float32).tolist()}); a = {'POSITION': at, 'NORMAL': put_in(n.astype(np.float32), 'VEC3', 34962)}
        if mat['name'] in places: a['TEXCOORD_0'] = put_in(places[mat['name']].astype(np.float32), 'VEC2', 34962)
        c = np.clip(light[mat['name']], 0, 1); c = np.c_[c, c, c, np.ones(len(c))]; a['COLOR_0'] = put_in((c * 255).round().astype(np.uint8), 'VEC4', 34962); accs[a['COLOR_0']]['normalized'] = True
        i = idx.reshape(-1); k = put_in(i.astype(np.uint16 if i.max() < 65535 else np.uint32), 'SCALAR', 34963); prims.append({'attributes': a, 'indices': k, 'material': m})
    j = dict(j); j['meshes'] = [{'name': j['meshes'][0]['name'], 'primitives': prims}]; j['accessors'] = accs; j['bufferViews'] = views; j['buffers'] = [{'byteLength': len(blob)}]
    t = json.dumps(j, separators=(',', ':')).encode(); t += b' ' * (-len(t) % 4); blob += b'\0' * (-len(blob) % 4)
    with open(path, 'wb') as f: f.write(struct.pack('<4sII', b'glTF', 2, 28 + len(t) + len(blob)) + struct.pack('<I4s', len(t), b'JSON') + t + struct.pack('<I4s', len(blob), b'BIN\0') + blob)


def model():
    j, parts = read(GLB)
    # (it was made with every face seen from both sides: turned to their normals)
    for name, (p, n, idx) in parts.items():
        t = p[idx]; f = np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]); off = (f * n[idx].mean(1)).sum(1) < 0; parts[name][2] = np.where(off[:, None], idx[:, ::-1], idx)
    p, n, uv, idx = shell(*parts['WHITE']); parts['WHITE'] = [p, n, idx]
    see = seen(parts); light = {}
    for name in parts: light[name] = (1.0 if name == 'WHITE' else 0.8) * np.clip(0.22 + 0.85 * see[name], 0, 1)
    write(OUT + 'reactor.glb', j, parts, {'WHITE': uv}, light)
    print('shell', len(idx), 'triangles, sees', {k: round(float(v.mean()), 2) for k, v in see.items()})


# ---------------------------------------------------------------- the coil towers

TURNS = 10                                # windings in one height of the coil's picture
COIL_TALL = 0.24                          # metres


def tower():
    import io
    b = open(GLB, 'rb').read(); n = struct.unpack('<I', b[12:16])[0]; j = json.loads(b[20:20 + n]); raw = b[28 + n:]
    def acc(i):
        a = j['accessors'][i]; v = j['bufferViews'][a['bufferView']]; dt = CT[a['componentType']]; k = NC[a['type']]
        return np.frombuffer(raw, dt, a['count'] * k, v.get('byteOffset', 0) + a.get('byteOffset', 0)).reshape(a['count'], k)
    pr = j['meshes'][0]['primitives'][0]; pos, nrm, uv = [acc(pr['attributes'][k]).astype(float) for k in ('POSITION', 'NORMAL', 'TEXCOORD_0')]; idx = acc(pr['indices']).astype(int).reshape(-1, 3)
    m = j['materials'][0]['pbrMetallicRoughness']['baseColorTexture']['index']; v = j['bufferViews'][j['images'][j['textures'][m]['source']]['bufferView']]
    pic = np.asarray(Image.open(io.BytesIO(raw[v.get('byteOffset', 0):v.get('byteOffset', 0) + v['byteLength']])).convert('RGB'), float) / 255; side = len(pic)
    at = uv[idx].mean(1) % 1.0; c = pic[(at[:, 1] * side).astype(int), (at[:, 0] * side).astype(int)]
    kind = np.where(c[:, 2] - c[:, 0] > 0.3, 4, np.where((at[:, 0] > 0.581) & (at[:, 1] > 0.725) & (at[:, 1] < 0.940) & (pos[idx][:, :, 1].max(1) < 2.5), 3, np.where(c.mean(1) > 0.55, 2, np.where(c.mean(1) > 0.28, 1, 0))))
    names = ['BODY', 'BASE', 'PIPE', 'COIL', 'LIGHT']; parts, places = {}, {}
    for k, name in enumerate(names):
        t = idx[kind == k]; use, back = np.unique(t, return_inverse=True); parts[name] = [pos[use], nrm[use], back.reshape(-1, 3)]
    p, q, t = parts['COIL']; p, q = p[t].reshape(-1, 3), q[t].reshape(-1, 3); a = np.arctan2(p[:, 0], p[:, 2]).reshape(-1, 3); a = np.where(a - a[:, :1] > np.pi, a - 2 * np.pi, np.where(a - a[:, :1] < -np.pi, a + 2 * np.pi, a))
    parts['COIL'] = [p, q, np.arange(len(p)).reshape(-1, 3)]; places['COIL'] = np.stack([a.reshape(-1) / (2 * np.pi) * 8, -p[:, 1] / COIL_TALL], 1)
    print({k: (len(v[2]), 'r', np.hypot(v[0][:, 0], v[0][:, 2]).min().round(2), np.hypot(v[0][:, 0], v[0][:, 2]).max().round(2), 'y', v[0][:, 1].min().round(2), v[0][:, 1].max().round(2)) for k, v in parts.items()})
    see = seen(parts); p, _, t = parts['BASE']; post = t[np.ptp(p[t][:, :, 1], axis=1) > 1.5]; see['BASE'][post] = np.maximum(see['BASE'][post], 0.6)      # the posts: both their ends are hidden, nothing between
    light = {k: (1.0 if k == 'COIL' else 0.8) * np.clip(0.25 + 0.85 * see[k], 0, 1) for k in parts}
    j['materials'] = [{'name': k, 'doubleSided': True, 'pbrMetallicRoughness': {'baseColorFactor': f + [1], 'metallicFactor': 0.3, 'roughnessFactor': 0.6}} for k, f in zip(names, [[0.09, 0.11, 0.13], [0.13, 0.14, 0.16], [0.40, 0.38, 0.34], [0.30, 0.13, 0.06], [0.2, 0.7, 0.9]])]
    for k in ('images', 'textures', 'samplers', 'extensionsUsed'): j.pop(k, None)
    j['meshes'][0]['name'] = 'Tower'; j['nodes'][j['scenes'][0]['nodes'][0]]['name'] = 'Tower'
    write(OUT + 'coil_tower.glb', j, parts, places, light)
    coil()


def coil():
    """one tile of windings: lacquered copper wire, a turn here and there a little darker, tarnish in few places"""
    n = 512; r = np.random.default_rng(5); y = (np.arange(n) + 0.5) / n * TURNS; turn = y.astype(int); f = y - turn; up = np.sqrt(np.clip(1 - (2 * f - 1) ** 2, 0, 1))[:, None]
    def soft(w, h):
        im = np.tile(r.standard_normal((h, w)), (3, 3)).astype(np.float32); return np.asarray(Image.fromarray(im).resize((3 * n, 3 * n), Image.BICUBIC))[n:2 * n, n:2 * n]
    tone = (0.93 + 0.10 * r.random(TURNS))[turn][:, None]; blot = 0.6 * soft(4, 6) + 0.4 * soft(11, 13)
    wire = np.array([0.88, 0.52, 0.34]) * (tone * (1 + 0.05 * blot))[..., None]; dull = np.clip(0.5 * blot - 0.45, 0, 0.35)[..., None]; wire = wire * (1 - dull) + np.array([0.50, 0.27, 0.19]) * dull
    col = wire * (0.30 + 0.70 * up ** 0.45)[..., None]; h = up * np.ones((n, n)) * 0.55
    k = np.dstack([np.zeros((n, n)), (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * n / TURNS / 2 * 0.9, np.ones((n, n))]); k /= np.linalg.norm(k, axis=2, keepdims=True)
    for a, name in ((col, 'core_coil.jpg'), (k * 0.5 + 0.5, 'core_coil_n.jpg')): Image.fromarray((np.clip(a, 0, 1) * 255).round().astype(np.uint8)).save(PICS + name, quality=93, subsampling=0)


if __name__ == '__main__':
    if 'tower' in sys.argv:
        tower()
    else:
        if 'model' not in sys.argv: sheet()
        model()
