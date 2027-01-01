#!/usr/bin/env python3
"""The paint of the tool board in the hangar (scripts/trophies): its three plates,
the outline of every piece in pale paint, the soft shadow each throws on the
steel, and the small pictures (badges, name plate, photo, form, shelf, rag).

  OUT=dir godot --headless --path . res://tools/bake_trophies.tscn
  python3 tools/trophy_paint.py dir [plates|marks|small]

dir has every piece's corners as it hangs (<piece>.tri) and layout.json. Writes
assets/trophies. What the game puts together itself (trophy_wall.gd) goes by
layers.json: [x, y, w, h in the sheet, x, y on the plate].
Needs numpy, scipy, opencv and Pillow."""
import glob, json, os, sys
import cv2
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy import ndimage as ndi
from scipy.interpolate import PchipInterpolator

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets")
TO = os.path.join(ROOT, "trophies", "")
SHIP = os.path.join(ROOT, "ship", "")
MODELS = os.path.join(ROOT, "models", "")
FONT = os.path.join(ROOT, "fonts", "DawnCondensed-700.ttf")
P = 1024                # dots a metre on the plates
M = 512                 # and where a piece is, for its outline
Q = 256                 # and in the shadows
U0, U1, V0, V1 = -2.45, 2.45, 1.0, 3.2
PALE = "858a84"


def hx(s): return np.array([int(s[i:i + 2], 16) for i in (0, 2, 4)], np.float32) / 255
def smooth(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def blur(a, s): return cv2.GaussianBlur(a.astype(np.float32), (0, 0), s)
def on(col, paint, much): return col * (1 - much[:, :, None]) + paint * much[:, :, None]


def noise(rng, shape, s):
    """Soft noise, s dots wide, spread 1."""
    k = max(1, int((s if np.isscalar(s) else min(s)) / 3))
    h, w = shape[0] // k + 8, shape[1] // k + 8
    n = rng.standard_normal((h, w)).astype(np.float32)
    ss = (s / k, s / k) if np.isscalar(s) else (s[0] / k, s[1] / k)
    n = cv2.GaussianBlur(n, (0, 0), max(ss[0], .6), sigmaY=max(ss[1], .6))
    n /= n.std() + 1e-6
    if k > 1:
        n = cv2.resize(n, (w * k, h * k), interpolation=cv2.INTER_CUBIC)
    return n[4 * k:4 * k + shape[0], 4 * k:4 * k + shape[1]]


def tile(name, shape, off):
    """The ship's own paint, 1.25 m across."""
    im = cv2.imread(SHIP + name)[:, :, ::-1].astype(np.float32) / 255
    im = cv2.resize(im, (1280, 1280), interpolation=cv2.INTER_CUBIC)
    return im[np.ix_((np.arange(shape[0]) + off[1]) % 1280, (np.arange(shape[1]) + off[0]) % 1280)]


def save(a, name, q=88, aq=100):
    im = Image.fromarray((np.clip(a, 0, 1) * 255 + .5).astype(np.uint8))
    im.save(TO + name + ".webp", quality=q, alpha_quality=aq, method=6)


def normal(h, k=1.2):
    gx = cv2.Sobel(h.astype(np.float32), cv2.CV_32F, 1, 0, ksize=3) / 8 * k
    gy = cv2.Sobel(h.astype(np.float32), cv2.CV_32F, 0, 1, ksize=3) / 8 * k
    l = np.sqrt(gx * gx + gy * gy + 1)
    return np.stack([-gx / l, gy / l, 1 / l], 2) * .5 + .5


def scratch(lay, r, x, y, a, l, w, much, bend=.025):
    t = np.linspace(0, 1, 14)
    b = r.normal(0, bend) * l
    p = np.stack([x + np.cos(a) * l * t - np.sin(a) * b * 4 * t * (1 - t), y + np.sin(a) * l * t + np.cos(a) * b * 4 * t * (1 - t)], 1)
    cv2.polylines(lay, [np.round(p * 16).astype(np.int32)], False, int(much * 255), w, cv2.LINE_AA, 4)


# ---------------------------------------------------------------- where a piece is

def depths(path, res):
    """How far off the board its front and its back are, -1 where it isn't."""
    t = np.fromfile(path, np.float32).reshape(-1, 3, 3)
    w, h = round((U1 - U0) * res), round((V1 - V0) * res)
    front, back = np.full((h, w), -1, np.float32), np.full((h, w), 9, np.float32)
    x, y, z = (t[:, :, 0] - U0) * res - .5, (V1 - t[:, :, 1]) * res - .5, np.maximum(t[:, :, 2], 0)
    for i in range(len(t)):
        x0, x1 = max(int(np.ceil(x[i].min())), 0), min(int(x[i].max()), w - 1)
        y0, y1 = max(int(np.ceil(y[i].min())), 0), min(int(y[i].max()), h - 1)
        if x1 < x0 or y1 < y0:
            continue
        d = (y[i, 1] - y[i, 2]) * (x[i, 0] - x[i, 2]) + (x[i, 2] - x[i, 1]) * (y[i, 0] - y[i, 2])
        if abs(d) < 1e-6:
            continue
        gx, gy = np.meshgrid(np.arange(x0, x1 + 1), np.arange(y0, y1 + 1))
        a = ((y[i, 1] - y[i, 2]) * (gx - x[i, 2]) + (x[i, 2] - x[i, 1]) * (gy - y[i, 2])) / d
        b = ((y[i, 2] - y[i, 0]) * (gx - x[i, 2]) + (x[i, 0] - x[i, 2]) * (gy - y[i, 2])) / d
        c = 1 - a - b
        inside = (a >= -1e-4) & (b >= -1e-4) & (c >= -1e-4)
        zz = a * z[i, 0] + b * z[i, 1] + c * z[i, 2]
        s = np.s_[y0:y1 + 1, x0:x1 + 1]
        front[s] = np.where(inside & (zz > front[s]), zz, front[s])
        back[s] = np.where(inside & (zz < back[s]), zz, back[s])
    back[front < 0] = -1
    return front, back


# ---------------------------------------------------------------- the outlines

def ring(u, v, r): return [(u + r * np.cos(t), v + r * np.sin(t)) for t in np.linspace(.3, .3 + 2 * np.pi * .97, 22)]


# The lines scratched into each while it was wet, in metres on the board.
LINES = {
    'b2': [[(-.665, 2.02), (-.57, 2.075), (-.49, 2.097), (-.41, 2.08), (-.325, 1.99)], [(-.625, 1.955), (-.55, 2.015), (-.49, 2.03), (-.42, 2.01), (-.345, 1.925)],
           [(-.535, 2.36), (-.515, 2.19), (-.452, 2.188), (-.438, 2.35)], ring(-.265, 2.24, .034), [(-.535, 1.885), (-.44, 1.885)]],
    'b1': [ring(.268, 1.976, .0165), [(.152, 1.862), (.175, 1.850), (.196, 1.866)], [(.392, 2.005), (.352, 1.975), (.338, 1.946)], ring(.326, 1.916, .020)],
    'commander': [ring(.578, 2.425, .0165), [(.660, 2.292), (.684, 2.297), (.706, 2.284)], [(.462, 2.452), (.497, 2.418), (.512, 2.392)], ring(.531, 2.356, .020)],
    'droideka': [[(1.385, 2.405), (1.55, 2.40), (1.725, 2.405)], [(1.527, 2.39), (1.522, 2.195), (1.603, 2.19), (1.607, 2.385)], [(1.362, 2.36), (1.352, 2.25)],
                 [(1.742, 2.36), (1.756, 2.24)], ring(1.165, 2.54, .012), ring(1.232, 2.538, .012), ring(1.80, 2.565, .012), ring(1.866, 2.56, .012)],
    'commando': [ring(1.162, 1.824, .018), ring(1.246, 1.817, .020), [(1.166, 1.70), (1.190, 1.718), (1.232, 1.688)], [(1.135, 1.888), (1.21, 1.915), (1.31, 1.885)]],
    'tactical': [ring(1.664, 1.813, .0175), ring(1.777, 1.813, .0175), ring(1.721, 1.852, .018),
                 [(1.634, 1.80), (1.638, 1.845), (1.676, 1.884), (1.721, 1.893), (1.766, 1.884), (1.803, 1.845), (1.808, 1.80)],
                 [(1.697, 1.778), (1.693, 1.718), (1.750, 1.717), (1.745, 1.778), (1.697, 1.778)]],
    'e5': [[(-.690, 1.522), (-.688, 1.455)], [(-.615, 1.437), (-.468, 1.443)], [(-.425, 1.522), (-.423, 1.462)]],
    'e5s': [[(-.055, 2.788), (-.053, 2.738)], [(.115, 2.79), (.117, 2.722)], [(.168, 2.708), (.372, 2.712)], [(.392, 2.79), (.394, 2.738)]],
    'b1_arm': [[(.298, 1.462), (.300, 1.424)], [(.360, 1.466), (.362, 1.430)], [(.658, 1.472), (.660, 1.445)]],
    'droideka_leg': [ring(1.503, 1.487, .019), ring(1.888, 1.352, .033), [(1.555, 1.500), (1.645, 1.527), (1.735, 1.505), (1.800, 1.462), (1.838, 1.420)]],
    'key': [ring(.790, 1.800, .032)],
    'blade': [[(2.148, 2.132), (2.184, 2.130)], [(2.150, 2.335), (2.182, 2.336)]],
}
# Which way each was brushed (degrees), how hard, how much paint there was on the brush.
HAND = {'b2': (-24, .62, 1.0), 'b1': (38, .70, .9), 'commander': (-52, .66, 1.0), 'droideka': (7, .60, .8), 'commando': (74, .72, 1.1), 'tactical': (-8, .68, .9),
        'e5': (3, .74, 1.0), 'e5s': (-3, .70, .85), 'b1_arm': (5, .78, 1.0), 'droideka_leg': (28, .64, .9), 'key': (-40, .75, 1.1), 'blade': (86, .74, 1.0),
        'photo': (-14, .52, .8), 'form': (82, .55, .8), 'nameplate': (1, .56, .9), 'badge_77': (20, .7, 1), 'badge_496': (-35, .7, .9), 'badge_38': (65, .66, 1),
        'badge_91': (5, .72, .8), 'badge_100': (-70, .66, 1), 'badge_50': (40, .7, .9), 'badge_83': (-15, .68, 1)}
# How far past the piece it reaches, in dots.
GROW = {'badge': 8, 'key': 8, 'e5': 9, 'e5s': 9, 'blade': 8, 'b1_arm': 8, 'photo': 12, 'form': 12, 'nameplate': 11, 'b1': 10, 'commander': 10, 'commando': 10, 'tactical': 10}


def outline(i, name, src):
    """[x, y, the paint while it's missing, what's left once it hangs there]: 0 to 1, on all three plates."""
    w, h = round((U1 - U0) * P), round((V1 - V0) * P)
    a = cv2.resize((depths(src, M)[0] >= 0).astype(np.float32), (w, h), interpolation=cv2.INTER_LINEAR)
    ys, xs = np.where(a > .5)
    pad = 90
    y0, y1, x0, x1 = max(ys.min() - pad, 0), min(ys.max() + pad, h), max(xs.min() - pad, 0), min(xs.max() + pad, w)
    m = a[y0:y1, x0:x1] > .5
    sh = m.shape
    r = np.random.default_rng(300 + i)
    ang, press, wet = HAND[name]
    if name not in ('e5', 'e5s'):
        m = ndi.binary_fill_holes(ndi.binary_closing(np.pad(m, 20), iterations=4)[20:-20, 20:-20])
    f = blur(ndi.distance_transform_edt(~m) - ndi.distance_transform_edt(m), 3.4) - GROW.get('badge' if name.startswith('badge') else name, 13)
    # a hand that wanders a little
    k = r.uniform(24, 60)
    wx, wy = [(noise(r, sh, k) * r.uniform(1.4, 3.0) + noise(r, sh, 9) * .5).astype(np.float32) for _ in range(2)]
    yy, xx = np.mgrid[0:sh[0], 0:sh[1]].astype(np.float32)
    f = cv2.remap(f.astype(np.float32), xx + wx, yy + wy, cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE) + noise(r, sh, 2.2) * .6
    inside = smooth(1., -1., f)
    wide = (16 if min(sh) > 420 else 11) * r.uniform(.85, 1.2)
    n = int(np.hypot(*sh)) + 40

    def strokes(along, across):
        q = r.standard_normal((n // 2, n // 2)).astype(np.float32)
        q = cv2.GaussianBlur(q, (0, 0), along, sigmaY=across)
        q /= q.std()
        t = cv2.getRotationMatrix2D((n / 4, n / 4), ang, 2.0)
        t[0, 2] += sh[1] / 2 - n / 4
        t[1, 2] += sh[0] / 2 - n / 4
        return cv2.warpAffine(q, t, (sh[1], sh[0]), borderMode=cv2.BORDER_REFLECT)
    hair, bands = strokes(34, .55), strokes(60, 5.5)
    # its edge was drawn first: here and there the brush came off it
    band = inside * smooth(-wide - 4, -wide + 2, f + noise(r, sh, 16) * 3.0) * smooth(-2.1, -.9, noise(r, sh, 70) + .35 * hair)
    fill = inside * np.clip(press - .13 + .105 * hair + .13 * bands, 0, .92)
    fill *= 1 - smooth(1.05, 1.75, bands + .35 * hair + .5 * noise(r, sh, 40)) * .85
    pen = np.zeros(sh, np.uint8)
    for ln in LINES.get(name, []):
        p = np.array([[(u - U0) * P - x0, (V1 - v) * P - y0] for u, v in ln], np.float32)
        t, tt = np.linspace(0, 1, len(p)), np.linspace(0, 1, 60)
        q = np.stack([PchipInterpolator(t, p[:, 0])(tt), PchipInterpolator(t, p[:, 1])(tt)], 1) + np.cumsum(r.normal(0, .16, (60, 2)), 0)
        wd = r.uniform(5.0, 7.0)
        for j in range(59):
            cv2.line(pen, tuple(int(z * 16) for z in q[j]), tuple(int(z * 16) for z in q[j + 1]), 255, max(3, int(round(wd + 1.6 * np.sin(j / 8. + wd)))), cv2.LINE_AA, 4)
    line = smooth(.25, .75, blur(pen / 255., .9) + .10 * noise(r, sh, 2.0) * (pen > 0))
    if name in ('photo', 'form'):
        e = ndi.distance_transform_edt(m)
        line = cv2.remap((smooth(16, 19, e) * smooth(27, 24, e)).astype(np.float32), xx + wx, yy + wy, cv2.INTER_LINEAR)
    c = np.maximum(fill, band * np.clip(.80 + .07 * hair, .5, 1))
    c *= 1 - .90 * line * inside
    c *= 1 - .75 * smooth(1.7, 2.3, noise(r, sh, 5) * .75 + noise(r, sh, 34) * .75)
    if wet >= 1. and not name.startswith('badge') and name != 'blade':      # too much on the brush: it ran
        for _ in range(int(r.integers(1, 4))):
            cx = int(r.uniform(xs.min(), xs.max())) - x0
            col = np.where(inside[:, min(max(cx, 0), sh[1] - 1)] > .6)[0]
            if len(col) == 0:
                continue
            y = int(col.max()) - 4
            l = min(int(r.uniform(14, 58)), sh[0] - y - 8)
            if l < 8:
                continue
            t = np.zeros(sh, np.uint8)
            cv2.line(t, (cx * 16, y * 16), (int((cx + r.uniform(-1.4, 1.4)) * 16), (y + l) * 16), 255, 3, cv2.LINE_AA, 4)
            cv2.circle(t, (cx, y + l), 3, 255, -1, cv2.LINE_AA)
            c = np.maximum(c, blur(t / 255., .8) * .8)
    gun = name in ('e5', 'e5s')
    left = band * smooth(-.05, .55, noise(r, sh, 46) * .8 + noise(r, sh, 7) * .45 + .25 * hair + (.35 if gun else 0)) * (.85 if gun else .62) \
        + inside * smooth(1.2, 1.9, bands + .3 * hair) * .16
    return x0, y0, np.clip(c, 0, 1).astype(np.float32), np.clip(left * (1 - .9 * line), 0, 1).astype(np.float32)


# ---------------------------------------------------------------- the shadows

def shadow(name, src, lamps, panels):
    """The dark it throws on the board, from the lamp over its own plate, on the sheet of all three."""
    f, b = depths(src, Q)
    h, w = f.shape
    ys, xs = np.where(f >= 0)
    of = lambda u: 'a' if u < panels['b'][0][0] else 'b' if u < panels['c'][0][0] else 'c'
    who = ['a', 'b', 'c'] if name == 'iron' else [of(U0 + xs.mean() / Q)]
    top = float(f.max())
    tot = np.zeros((h, w), np.float32)
    for k in who:
        lx, ly, lz = (lamps[k][0] - U0) * Q, (V1 - lamps[k][1] + .08) * Q, lamps[k][2]
        zs = np.concatenate([[.002, .006, .012, .018], np.linspace(.026, max(top, .03), 22)])
        occ = np.zeros((h, w), np.float32)
        n = 14
        for i in range(n):
            rr, a = .120 * np.sqrt((i + .5) / n) * Q, i * 2.39996
            x, y = lx + rr * np.cos(a), ly + rr * np.sin(a) * .8
            o = np.zeros((h, w), bool)
            for z, step in zip(zs, np.diff(zs, append=zs[-1] + .004)):       # (a shell as thin as tin stops light too)
                t = z / lz
                o |= cv2.warpAffine(((f >= z) & (b <= z + step)).astype(np.float32), np.array([[1 - t, 0, t * x], [0, 1 - t, t * y]], np.float32), (w, h),
                                    flags=cv2.INTER_LINEAR | cv2.WARP_INVERSE_MAP) > .5
            occ += o
        occ /= n
        if name == 'iron':
            u = U0 + np.arange(w) / Q
            occ = occ * np.array([of(x) == k for x in u], np.float32)[None]
        tot = np.maximum(tot, occ)
    near = np.zeros((h, w), np.float32)
    for el, wt in ((28, 1.), (52, 1.), (70, .6)):
        for a in np.arange(8) / 8 * 2 * np.pi + el:
            o = np.zeros((h, w), bool)
            for z in np.linspace(.003, max(top, .02), 13):
                d = z * np.tan(np.deg2rad(el)) * Q
                o |= cv2.warpAffine(((f >= z) & (b <= z + max(top, .02) / 12)).astype(np.float32), np.array([[1, 0, d * np.cos(a)], [0, 1, d * np.sin(a)]], np.float32), (w, h),
                                    flags=cv2.INTER_LINEAR | cv2.WARP_INVERSE_MAP) > .5
            near += o * wt
    return np.clip(blur(.46 * tot + .32 * near / (8 * 2.6), 1.1), 0, .88)


# ---------------------------------------------------------------- sheets

def pack(cuts, wide):
    """Rows of patches on one sheet: [(x, y), ...], its height."""
    at, x, y, row = [None] * len(cuts), 2, 2, 0
    for i in sorted(range(len(cuts)), key=lambda i: -cuts[i].shape[0]):
        h, w = cuts[i].shape[:2]
        if x + w + 2 > wide:
            x, y, row = 2, y + row + 4, 0
        at[i] = (x, y)
        x, row = x + w + 4, max(row, h)
    return at, y + row + 2


def trimmed(a):
    """What there is of it: [x, y, cut]."""
    ys, xs = np.where(a > .012)
    if not len(ys):
        return None
    y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    return x0, y0, a[y0:y1, x0:x1]


# ---------------------------------------------------------------- the three plates

TINT = {'a': '323c46', 'b': '2c3238', 'c': '313b3a'}
YELLOW, STEEL, PRIMER = hx('b98a22'), np.array([.375, .385, .395], np.float32), hx('57382c')


def plate(i, name, lay, marks, shades):
    r = np.random.default_rng(5 + i * 11)
    poly = np.array(lay['panels'][name], np.float32)
    (u0, v0), (u1, v1) = poly.min(0), poly.max(0)
    x0, y0, x1, y1 = [int(round(q)) for q in ((u0 - U0) * P, (V1 - v1) * P, (u1 - U0) * P, (V1 - v0) * P)]
    sh = (y1 - y0, x1 - x0)
    ins = np.zeros(sh, np.uint8)
    cv2.fillPoly(ins, [np.round([[(p[0] - u0) * P, (v1 - p[1]) * P] for p in poly]).astype(np.int32)], 1)
    ins[[0, -1]] = 0
    ins[:, [0, -1]] = 0
    edge = ndi.distance_transform_edt(ins).astype(np.float32)
    alb = tile('paint_albedo.jpg', sh, r.integers(1280, size=2))
    ro = tile('paint_rough.jpg', sh, r.integers(1280, size=2))[:, :, 1]
    nt = tile('paint_normal.jpg', sh, r.integers(1280, size=2))
    col = hx(TINT[name])[None, None] * 1.2 * alb
    col = col * (1 + .06 * noise(r, sh, 210) + .035 * noise(r, sh, 40))[:, :, None]
    h = np.zeros(sh, np.float32)
    Y, X = np.mgrid[0:sh[0], 0:sh[1]].astype(np.float32)
    U, V = u0 + X / P, v1 - Y / P
    # what each was before it was a board: a stripe, a number, a yellow edge
    n1 = noise(r, sh, 3.2) * .55 + noise(r, sh, 11) * .5 + noise(r, sh, 60) * .5
    old, oc = np.zeros(sh, np.float32), hx('6e352c')
    if name == 'c':
        old = smooth(.002, .0, np.abs((U - 1.98) * .94 + (V - 1.6) * .34) - .085) * .46
    if name == 'a':
        old, oc = smooth(.002, .0, np.abs(V - 1.335) - .034) * .5, hx('8d9698')
    col = on(col, oc * 1.1 * alb, old * smooth(.75, -.35, n1))
    if name == 'c':
        im = Image.new('L', (sh[1] * 2, sh[0] * 2), 0)
        d = ImageDraw.Draw(im)
        ft = ImageFont.truetype(FONT, int(.098 * P * 2))
        x, y = (2.045 - u0) * P * 2, (v1 - 2.640) * P * 2
        for ch in '14-C':
            d.text((x, y), ch, font=ft, fill=255, anchor='lm')
            bb = d.textbbox((x, y), ch, font=ft, anchor='lm')
            if ch == '4':
                d.rectangle([(bb[0] + bb[2]) // 2 - 5, bb[1] - 4, (bb[0] + bb[2]) // 2 + 5, bb[3] + 4], fill=0)
            x += d.textlength(ch, font=ft) + 12
        g = np.array(im.resize((sh[1], sh[0]), Image.LANCZOS)).astype(np.float32) / 255
        col = on(col, hx('a3a8a4') * alb * 1.1, g * smooth(1.35, .25, n1) * .66)
    yel = {'a': ((U < -2.35 + .036) | (U + 2.35 - (V - 2.73) < .05)) & (V > 1.60), 'b': (V > 3.10 - .034) & (U > .22), 'c': (U > 2.35 - .05) & (V < 2.12)}[name].astype(np.float32)
    yel = blur(yel, .8) * smooth(.62, .42, n1 + noise(r, sh, 1.6) * .12 - .55 * np.exp(-edge / 9))
    yc = np.broadcast_to(YELLOW * 1.12, sh + (3,)) * alb
    if name == 'c':
        yc = np.where((((U * .72 + V * .72) % .075) < .0375)[:, :, None], yc, hx('1d2023') * 1.2 * alb)
    col = on(col, yc, yel)
    h += yel * .5
    rough = .92 * ro
    # its holes, ten centimetres apart
    hd = np.full(sh, 99., np.float32)
    for gu in np.arange(-2.3, 2.36, .1):
        for gv in np.arange(1.2, 3.1, .1):
            x, y = (gu - u0) * P, (v1 - gv) * P
            if 26 < x < sh[1] - 26 and 26 < y < sh[0] - 26 and edge[int(y), int(x)] > 28:
                a = np.s_[int(y) - 24:int(y) + 25, int(x) - 24:int(x) + 25]
                hd[a] = np.minimum(hd[a], np.hypot(X[a] - x, Y[a] - y))
    # chips along the edges and round the holes, scratches
    n2 = noise(r, sh, 1.5) * .35 + noise(r, sh, 4.5) * .55 + noise(r, sh, 15) * .5 + noise(r, sh, 75) * .45
    wear = n2 + 2.9 * np.exp(-edge / 4.5) + .9 * np.exp(-edge / 22) + 1.3 * np.exp(-np.maximum(hd - 5, 0) / 2.2)
    chip = smooth(2.45, 2.75, wear)
    rim = smooth(2.12, 2.40, wear) * (1 - chip)
    lay2 = np.zeros(sh, np.uint8)
    for _ in range(300):
        scratch(lay2, r, r.uniform(0, sh[1]), r.uniform(0, sh[0]), r.normal(-.6, .7), max(r.lognormal(4.2, .8), 26), 1, r.uniform(.15, .8))
    for _ in range(26):
        scratch(lay2, r, r.uniform(0, sh[1]), r.uniform(0, sh[0]), r.normal(-.6, .5), max(r.lognormal(5.1, .5), 26), 1 if r.random() < .7 else 2, r.uniform(.4, .85))
    for iu, iv in lay['at'].values():           # where things are hung up and taken down
        if u0 < iu < u1:
            for _ in range(9):
                scratch(lay2, r, (iu - u0) * P + r.normal(0, 60), (v1 - iv) * P + r.normal(0, 45), np.pi / 2 + r.normal(0, .28), max(r.lognormal(3.5, .5), 26), 1, r.uniform(.3, .75))
    if name == 'a':                             # somebody kept count of something with a nail
        x, top = (-1.375 - u0) * P, (v1 - 1.462) * P
        for n in (5, 5, 3):
            for k in range(min(n, 4)):
                xx, yt = x + k * 13 + r.normal(0, 1.1), top + r.normal(0, 2.5)
                cv2.line(lay2, (int(xx * 16), int(yt * 16)), (int((xx + r.normal(0, 2.2)) * 16), int((yt + 47 + r.normal(0, 3)) * 16)), int(r.uniform(215, 255)), 2, cv2.LINE_AA, 4)
            if n == 5:
                cv2.line(lay2, (int((x - 10) * 16), int((top + 37 + r.normal(0, 3)) * 16)), (int((x + 50) * 16), int((top + 9 + r.normal(0, 3)) * 16)), 250, 2, cv2.LINE_AA, 4)
            x += 86 + r.normal(0, 5)
    scr = lay2.astype(np.float32) / 255 * smooth(-1.6, .2, noise(r, sh, 6))
    steel = STEEL[None, None] * (.72 + .35 * alb) * (1 + .05 * noise(r, sh, (30, 1.2)))[:, :, None]
    col = on(col, PRIMER * 1.1 * alb, .75 * rim)
    bare = np.maximum(chip, scr * .70)
    col = on(col, steel, bare)
    rough = rough * (1 - bare * .45)
    h -= chip + scr * .8
    # what ran down from holes and chips
    drip = np.zeros(sh, np.float32)
    drip[(hd < 6) & (noise(r, sh, 60) > 1.45)] = 1
    for _ in range(26):
        drip[r.integers(4, sh[0]), r.integers(4, sh[1])] = 6
    k = np.zeros((321, 9), np.float32)
    k[160:, :] = np.exp(-np.linspace(0, 4.2, 161))[:, None] * np.exp(-((np.arange(9) - 4) / 2.0) ** 2)[None]
    k /= k[160].sum()
    drip = np.clip(cv2.filter2D(drip, -1, k[::-1, ::-1]) * .55, 0, 1) * smooth(-1, 1.2, noise(r, sh, (3, 40)))
    stain = 1 - .34 * drip[:, :, None] * np.array([.75, 1, 1.2], np.float32)
    dirt = .20 * np.exp(-edge / 60) * smooth(-.8, 1.2, noise(r, sh, 45)) + .12 * smooth(200, 0, sh[0] - Y)
    stain = stain * (1 - dirt[:, :, None])
    col = col * stain
    # the paint beside the welds is burnt
    burnt = np.zeros(sh, np.float32)
    for su in (-.93, .97):
        burnt = np.maximum(burnt, np.exp(-np.abs(U - su) * P / 15) * smooth(-.6, .6, noise(r, sh, (14, 40)) + .35))
    col = on(col, np.array([.085, .072, .066], np.float32), .72 * burnt)
    hole = smooth(6.0, 4.6, hd)
    lip = smooth(8.2, 6.4, hd) * (1 - hole)
    col = on(col, np.array([.012, .013, .015], np.float32), hole) * (1 - .18 * lip[:, :, None])
    h -= smooth(7.6, 4.8, hd) * 3.2
    rough = rough * (1 - hole) + hole
    hh = blur(h, .7) + noise(r, sh, 150) * 8.0 + noise(r, sh, 45) * .9
    nx = -cv2.Sobel(hh, cv2.CV_32F, 1, 0, ksize=3) / 8 * 1.7 + (nt[:, :, 0] * 2 - 1) * .7
    ny = cv2.Sobel(hh, cv2.CV_32F, 0, 1, ksize=3) / 8 * 1.7 + (nt[:, :, 1] * 2 - 1) * .7
    l = np.sqrt(nx * nx + ny * ny + 1)
    save(col, 'face_' + name, 93)
    save(np.stack([nx / l, ny / l, 1 / l], 2) * .5 + .5, 'face_%s_n' % name, 90)
    save(np.stack([cv2.resize(rough, None, fx=.5, fy=.5, interpolation=cv2.INTER_AREA)] * 3, 2), 'face_%s_r' % name, 86)
    # the outlines: where the board itself is chipped or has a hole, so are they
    keep = (1 - .75 * rim) * (1 - bare) * (1 - hole) * (1 - .6 * burnt) * smooth(-.2, 2.2, edge)
    pale = hx(PALE) * (.93 + .10 * alb) * (1 + .03 * noise(r, sh, 90))[:, :, None] * stain
    cuts, who = [], []
    for id, (mx, my, full, worn) in marks.items():
        for what, c in (('full', full), ('worn', worn)):
            X0, Y0, X1, Y1 = max(mx, x0), max(my, y0), min(mx + c.shape[1], x1), min(my + c.shape[0], y1)
            if X1 - X0 < 4 or Y1 - Y0 < 4:
                continue
            a, b = np.s_[Y0 - my:Y1 - my, X0 - mx:X1 - mx], np.s_[Y0 - y0:Y1 - y0, X0 - x0:X1 - x0]
            t = trimmed(c[a] * keep[b])
            if t is None or t[2].max() < .05:
                continue
            tx, ty, al = t
            e = np.s_[Y0 - y0 + ty:Y0 - y0 + ty + al.shape[0], X0 - x0 + tx:X0 - x0 + tx + al.shape[1]]
            tone = .80 + .20 * np.clip(c[a][ty:ty + al.shape[0], tx:tx + al.shape[1]], 0, 1)[:, :, None]
            cuts.append(np.dstack([pale[e] * tone, al]))
            who.append((id, what, X0 - x0 + tx, Y0 - y0 + ty))
    at, tall = pack(cuts, 2048)
    sheet = np.zeros((tall, 2048, 4), np.float32)
    sheet[:, :, :3] = hx(PALE)
    out = {'coarse': P // Q, 'marks': {}, 'shade': {}}
    for (sx, sy), c, (id, what, tx, ty) in zip(at, cuts, who):
        sheet[sy:sy + c.shape[0], sx:sx + c.shape[1]] = c
        out['marks'].setdefault(id, {'full': [], 'worn': []})[what] = [int(q) for q in (sx, sy, c.shape[1], c.shape[0], tx, ty)]
    save(sheet, 'marks_' + name, 86, 80)
    # the shadows
    k = P // Q
    cuts, who = [], []
    for id, s in shades.items():
        qx, qy = x0 // k, y0 // k
        c = s[qy:y1 // k, qx:x1 // k]
        t = trimmed(c)
        if t is None or t[2].max() < .02:
            continue
        cuts.append(t[2])
        who.append((id, (qx + t[0]) * k - x0, (qy + t[1]) * k - y0))
    at, tall = pack(cuts, 512)
    sheet = np.zeros((tall, 512, 4), np.float32)
    sheet[:, :, :3] = (.012, .012, .016)
    for (sx, sy), c, (id, tx, ty) in zip(at, cuts, who):
        sheet[sy:sy + c.shape[0], sx:sx + c.shape[1], 3] = c
        out['shade'][id] = [int(q) for q in (sx, sy, c.shape[1], c.shape[0], tx, ty)]
    save(sheet, 'shade_' + name, 80, 90)
    print('plate', name, sh, round(float(col.mean()), 3), len(out['marks']), 'outlines', len(out['shade']), 'shadows')
    return out


# ---------------------------------------------------------------- the small pictures

def aged(im, r, k=.05, warm=(1.0, .985, .945)):
    n = noise(r, im.shape[:2], 90) * .5 + noise(r, im.shape[:2], 14) * .25
    return np.clip(im * (1 + k * n)[:, :, None] * np.array(warm), 0, 1)


def nameplate(poly):
    """Her name off her hull, 1.12 m by 0.23: stencilled, and burnt where it tore."""
    r = np.random.default_rng(3)
    q = 1400
    sh = (int(.23 * q), int(1.12 * q))
    Y, X = np.mgrid[0:sh[0], 0:sh[1]].astype(np.float32)
    U, V = X / q - .56, .115 - Y / q
    ins = np.zeros(sh, np.uint8)
    cv2.fillPoly(ins, [np.array([[(p[0] + .56) * q, (.115 - p[1]) * q] for p in poly]).round().astype(np.int32)], 1)
    ins[[0, -1]] = 0
    ins[:, [0, -1]] = 0
    k = q / 1400.
    edge = ndi.distance_transform_edt(ins).astype(np.float32) / k
    alb = cv2.resize(tile('paint_albedo.jpg', (400, 1200), (300, 120)), (sh[1], sh[0]), interpolation=cv2.INTER_AREA)
    col = hx('a3a49f') * 1.2 * alb * (1 + .05 * noise(r, sh, 120))[:, :, None]
    col = on(col, hx('74302a') * 1.2 * alb, smooth(.0012, 0, np.abs(V + .086) - .013))
    im = Image.new('L', (sh[1] * 2, sh[0] * 2), 0)
    d = ImageDraw.Draw(im)
    f = ImageFont.truetype(FONT, int(.158 * q * 2))
    x, y, g = (-.450 + .56) * q * 2, (.115 - .012) * q * 2, int(.0062 * q * 2)
    for c in 'EMBERWAKE':
        d.text((x, y), c, font=f, fill=255, anchor='lm')
        b = d.textbbox((x, y), c, font=f, anchor='lm')
        # the bridges of a stencil: beside the post of a letter that has one, else down its middle
        rows = np.array(im.crop((int(b[0]), int(b[1]) + 8, int(b[2]), int(b[3]) - 8)))
        post = np.where(rows.min(0) > 200)[0]
        end = next((int(k) for k in post if k + 1 not in post), 0)
        mid = int(b[0]) + end + 2 if c in 'EBRK' else (b[0] + b[2]) // 2 - g // 2
        d.rectangle([mid, b[1] - 4, mid + g, b[3] + 4], fill=0)
        x += d.textlength(c, font=f) + .0125 * q * 2
    ink = np.array(im.resize((sh[1], sh[0]), Image.LANCZOS)).astype(np.float32) / 255
    n1 = noise(r, sh, 2.6) * .5 + noise(r, sh, 9) * .5 + noise(r, sh, 50) * .45
    ink = np.clip(np.maximum(ink * smooth(1.75, .7, n1), .16 * blur(ink, 7 * k)), 0, 1)
    col = on(col, hx('1b1e22') * 1.2 * alb, .93 * ink)
    # the fire came from the torn end, and a bolt hit it once
    soot = np.clip(1.15 * np.exp(-np.maximum(.50 - U + .030 * noise(r, sh, 60) + .012 * noise(r, sh, 20), 0) / .085), 0, 1)
    hit = np.hypot(U + .262, V - .052)
    soot = np.maximum(soot, .95 * np.exp(-((hit + .006 * noise(r, sh, 14)) / .034) ** 2))
    soot = np.maximum(soot, .5 * smooth(.15, -.3, V * 8 + .75 + noise(r, sh, 70) * .4) * smooth(-.1, .4, U))
    soot *= .88 + .12 * noise(r, sh, 5)
    heat = np.exp(-((edge - 26) / 16) ** 2) * smooth(.38, .50, U)
    wear = noise(r, sh, 1.6) * .35 + noise(r, sh, 5) * .55 + noise(r, sh, 16) * .5 + 2.6 * np.exp(-edge / 6) + 1.1 * soot + 1.6 * np.exp(-(hit / .020) ** 2)
    chip = smooth(2.25, 2.5, wear)
    rim = smooth(1.95, 2.2, wear) * (1 - chip)
    l = np.zeros(sh, np.uint8)
    for _ in range(80):
        scratch(l, r, r.uniform(0, sh[1]), r.uniform(0, sh[0]), r.normal(-.3, .5), r.lognormal(3.7, .6), 1, r.uniform(.15, .75))
    scr = l / 255. * .7
    steel = on(np.array([.42, .42, .42], np.float32) * (.7 + .35 * alb), np.array([.25, .22, .34], np.float32), heat * .5)
    bare = np.maximum(chip, scr)
    col = on(on(col, hx('5a3a2c') * alb, .6 * rim), steel, bare)
    col = col * (1 - np.clip(soot, 0, 1)[:, :, None] * np.array([.86, .90, .93], np.float32))
    hh = blur(-chip * 1.2 - scr + ink * .3, .6) - smooth(.018, .0, hit) * 7 + noise(r, sh, 120) * 7 + noise(r, sh, 30) * soot * 2.5
    save(col * .86, 'nameplate', 93)
    save(normal(hh), 'nameplate_n', 92)
    save(np.stack([np.clip(.80 - .25 * bare + .2 * soot, 0, 1)] * 3, 2), 'nameplate_r', 85)


def papers():
    r = np.random.default_rng(9)
    form = np.array(Image.open(MODELS + 'cold_renn_form.jpg').convert('RGB')).astype(np.float32) / 255
    a = np.array(Image.open(MODELS + 'cold_renn_name.png').convert('RGB').resize((433, 178), Image.LANCZOS)).astype(np.float32)[:, :, 1:2] / 255
    form[1078:1256, 565:998] = form[1078:1256, 565:998] * (1 - a) + np.array([.09, .11, .33]) * a
    form = aged(form, r)
    fold = np.zeros(form.shape[:2], np.float32)
    fold[int(form.shape[0] * .5)] = 1
    fold = blur(fold, 1.6) / blur(fold, 1.6).max() * (1 + .4 * noise(r, form.shape[:2], 20))
    form *= 1 - .13 * np.clip(fold, 0, 1)[:, :, None]
    save(cv2.resize(form.astype(np.float32) * .70, (768, 1024), interpolation=cv2.INTER_AREA), 'form', 92)
    # a print with a white edge, one corner creased
    ph = np.array(Image.open(os.path.join(ROOT, 'vn/backgrounds/cold_camp.jpg')).convert('RGB')).astype(np.float32) / 255
    h, w = ph.shape[:2]
    cw, x0 = int(w * .80), int(w * .105)
    ch = int(cw / 1.72)
    y0 = max(int(h * .965) - ch, 0)
    ph = np.clip(ph[y0:y0 + ch, x0:x0 + cw] ** .88 + .02, 0, 1)
    grey = ph.mean(2, keepdims=True)
    ph = cv2.resize((grey + (ph - grey) * .88).astype(np.float32), (1024, int(1024 * ph.shape[0] / ph.shape[1])), interpolation=cv2.INTER_AREA)
    b = 26
    card = np.full((ph.shape[0] + 2 * b, 1024 + 2 * b, 3), .62, np.float32)
    card[b:-b, b:-b] = ph * .84
    card = aged(card, r, .04)
    crease = np.zeros(card.shape[:2], np.uint8)
    cv2.line(crease, (0, 150), (170, 0), 255, 2, cv2.LINE_AA)
    save(on(card, .62, .5 * blur(crease / 255., .8)), 'photo', 92)
    # three lines in pencil and half a fourth, nothing to read
    r = np.random.default_rng(5)
    c = np.full((256, 384, 3), .66, np.float32) * np.array([1, .97, .88]) * (1 + .03 * noise(r, (256, 384), 30) + .02 * noise(r, (256, 384), 2))[:, :, None]
    im = Image.new('L', (768, 512), 0)
    d = ImageDraw.Draw(im)
    for j in range(4):
        x, y = 70, 130 + j * 78 + r.uniform(-4, 4)
        while x < (660 if j < 3 else 380):
            w = r.uniform(40, 110)
            d.line([(x + t * w, y + np.sin(t * w / 7 + r.uniform(0, 6)) * 11 * r.uniform(.4, 1.2)) for t in np.linspace(0, 1, 14)], fill=235, width=4)
            x += w + 22
    save(c * (1 - .75 * np.array(im.resize((384, 256), Image.LANCZOS))[:, :, None] / 255.), 'note', 90)


def crest(n):
    """The 83rd's: three horns round a drop, and a broken ring."""
    Y, X = np.mgrid[0:n, 0:n].astype(np.float32)
    X, Y = (X - n / 2) / n * 450, (Y - n / 2) / n * 450
    s = 450 / n
    inside = lambda d: np.clip(.5 - d / s, 0, 1)
    horns, holes, arcs, slits = [np.zeros((n, n), np.float32) for _ in range(4)]
    for k in range(3):
        a = 2 * np.pi * k / 3
        x, y = X * np.cos(a) + Y * np.sin(a), -X * np.sin(a) + Y * np.cos(a)
        horns = np.maximum(horns, inside(np.hypot(x, y + 99) - 105))
        holes = np.maximum(holes, inside(np.hypot(x, y + 129) - 81))
        t = np.abs(np.arctan2(x, -y))
        arcs = np.maximum(arcs, inside(np.abs(np.hypot(x, y) - 115) - 14) * inside((t - .55) * 115))
        slits = np.maximum(slits, inside(np.abs(x) - 4.5) * (y < 0) * (y > -60))
    out = np.maximum(horns * (1 - holes), arcs)
    out *= (1 - inside(np.hypot(X, Y) - 40)) * (1 - slits)
    drop = np.maximum(inside(np.hypot(X, Y - 5) - 22), inside(np.abs(X) - 20 * np.clip((Y + 38) / 36., 0, 1) ** 1.25) * (Y < 0) * (Y > -38))
    return np.maximum(out, drop)


def badges():
    """Seven in flat enamel, out of what each regiment wears."""
    N = 512
    Y, X = np.mgrid[0:N * 2, 0:N * 2].astype(np.float32)
    X, Y = (X - N) / N, (N - Y) / N
    R = np.hypot(X, Y)
    flat = lambda c: np.broadcast_to(hx(c), (2 * N, 2 * N, 3)).astype(np.float32).copy()
    lay = lambda c, m, p: on(c, hx(p), m.astype(np.float32))
    s = lambda d: smooth(.005, -.005, d)

    def cut(file, box, size, soft, lo, hi, key):
        g = key(np.array(Image.open(MODELS + file).convert('RGB').crop(box)).astype(np.float32) / 255)
        g = cv2.resize(g, None, fx=size * N / g.shape[1], fy=size * N / g.shape[1], interpolation=cv2.INTER_CUBIC)
        return smooth(lo, hi, blur(g, soft))

    def stamp(c, g, cx, cy, p):
        h, w = g.shape
        x, y = int((cx + 1) * N - w / 2), int((1 - cy) * N - h / 2)
        c[y:y + h, x:x + w] = on(c[y:y + h, x:x + w], hx(p), g)
    b = {}
    t = X * .80 - Y * .60 + .02                                    # 77th: a yellow sash and its chevrons
    c = lay(flat('45628a'), s(np.abs(t) - .36), 'c39a3f')
    for k in (-.25, .05):
        c = lay(c, s(np.abs(X * .60 + Y * .80 - k - .20 + np.abs(t)) - .075) * s(np.abs(t) - .235), 'e6e4da')
    b['77'] = c
    c = flat('cfd0cb')                                             # 496th: the grey bars on their chests
    for x in (-.40, .40):
        c = lay(c, s(np.abs(X - x - np.sign(x) * .10 * Y) - .115) * s(np.abs(Y) - .66), '6d7681')
    b['496'] = lay(c, s(np.abs(X) - .05) * s(np.abs(Y - .05) - .26), '3a4047')
    c = lay(flat('7c4f38'), s(np.abs(np.hypot(X, Y + .42) - .72) - .115) * s(-.42 - Y), 'dcd8cc')        # 38th: the arch off their helmets
    b['38'] = lay(c, s(np.abs(X) - .085) * s(np.abs(Y + .40) - .24), 'dcd8cc')
    c = lay(flat('4a5160'), s(Y + .56), '86201f')                   # 91st: their skull
    g = cut('91_armor.jpg', (1455, 185, 1565, 300), 1.21, 6.9, .59, .65, lambda a: a.mean(2))
    ys, xs = np.where(g > .5)
    stamp(c, np.roll(g, (int(g.shape[0] / 2 - ys.mean()), int(g.shape[1] / 2 - xs.mean())), (0, 1)), 0, .18, 'dfdfda')
    b['91'] = c
    t, d = X * .84 - Y * .55, X * .55 + Y * .84                     # 100th: half and half, teeth between
    c = lay(flat('dcdcd8'), s(d), '1c1d20')
    for k in range(-3, 4):
        c = lay(c, s(np.abs(t - k * .27) - .055) * s(np.abs(d + .13) - .13), 'dcdcd8')
    b['100'] = c
    c = flat('5d6b35')                                              # 50th: the creature on their plates
    g = cut('50_armor.jpg', (662, 1306, 806, 1426), 1.69, 4.5, .095, .125, lambda a: a[:, :, 0] - a[:, :, 2])
    g[:, :6] = 0
    stamp(c, g, 0, -.03, 'e0dcca')
    b['50'] = c
    c = flat('303336')
    stamp(c, crest(int(2 * N * .84)), 0, -.01, '9cb82e')
    b['83'] = c
    for i, (k, c) in enumerate(b.items()):
        r = np.random.default_rng(40 + i)
        c = cv2.resize(c, (N, N), interpolation=cv2.INTER_AREA)
        sh, rr = (N, N), cv2.resize(R, (N, N))
        alb = cv2.resize(tile('paint_albedo.jpg', (300, 300), (i * 170, 90 + i * 50)), (N, N))
        w = noise(r, sh, 3) * .4 + noise(r, sh, 9) * .55 + noise(r, sh, 34) * .5 + 1.7 * np.exp(-(1 - rr) / .035)
        l = np.zeros(sh, np.uint8)
        for _ in range(14):
            scratch(l, r, r.uniform(0, N), r.uniform(0, N), r.uniform(0, 7), r.uniform(20, 130), 1, r.uniform(.24, .75))
        bare = np.maximum(smooth(2.1, 2.3, w), l / 255. * .7)
        c = c * (.80 + .25 * alb) * (1 + .03 * noise(r, sh, 60))[:, :, None]
        c = on(c, np.array([.45, .46, .47]) * (.7 + .35 * alb), bare) * (1 - .22 * np.exp(-(1 - rr) / .05))[:, :, None]
        save(c * .84, 'badge_' + k, 93)


def shelf(s):
    """Its top, and the lip you see: two lengths of steel, one was yellow once."""
    long = s['u1'] - s['u0']
    r = np.random.default_rng(21)
    sh = (int(s['deep'] * P), int(long * P))
    alb = tile('paint_albedo.jpg', sh, (50, 400))
    ro = tile('paint_rough.jpg', sh, (50, 400))[:, :, 1]
    Y, X = np.mgrid[0:sh[0], 0:sh[1]].astype(np.float32)
    edge = np.minimum(sh[0] - Y, 99)
    c = hx('46515b') * 1.2 * alb * (1 + .05 * noise(r, sh, 120))[:, :, None]
    w = noise(r, sh, 1.6) * .35 + noise(r, sh, 5) * .55 + noise(r, sh, 16) * .5 + noise(r, sh, 80) * .4 + 2.6 * np.exp(-edge / 7) + .7 * np.exp(-edge / 40)
    chip = smooth(2.1, 2.4, w)
    l = np.zeros(sh, np.uint8)
    for _ in range(420):
        scratch(l, r, r.uniform(0, sh[1]), r.uniform(0, sh[0]), r.normal(0, .5), r.lognormal(3.8, .7), 1, r.uniform(.16, .66))
    bare = np.maximum(chip, l / 255. * .6)
    c = on(c, np.array([.5, .515, .53]) * (.72 + .35 * alb), bare)
    gap = lambda u: smooth(1.6, .6, np.abs(u - .42) * P)
    U = s['u0'] + X / P
    c *= 1 - .85 * gap(U)[:, :, None]
    save(c, 'shelf', 92)
    save(np.stack([cv2.resize(.92 * ro * (1 - .45 * bare), None, fx=.5, fy=.5, interpolation=cv2.INTER_AREA)] * 3, 2), 'shelf_r', 85)
    save(normal(blur(-chip - l / 255. * .8, .7)), 'shelf_n', 90)
    sh = (int(.040 * P), sh[1])
    alb = tile('paint_albedo.jpg', sh, (700, 900))
    Y, X = np.mgrid[0:sh[0], 0:sh[1]].astype(np.float32)
    U = s['u0'] + X / P
    edge = np.minimum(Y, sh[0] - Y) + .5
    c = hx('b98a22') * 1.02 * alb * (1 + .05 * noise(r, sh, 120))[:, :, None]
    c = np.where((U > .42)[:, :, None], hx('46515b') * 1.2 * alb, c)
    w = noise(r, sh, 1.6) * .35 + noise(r, sh, 6) * .6 + noise(r, sh, 20) * .5 + noise(r, sh, 90) * .55 + 2.0 * np.exp(-edge / 4) + .5
    chip = smooth(1.9, 2.15, w)
    c = on(c, hx('57382c') * 1.1 * alb, .7 * smooth(1.6, 1.85, w) * (1 - chip))
    c = on(c, np.array([.5, .515, .53]) * (.72 + .35 * alb), chip) * (1 - .85 * gap(U))[:, :, None]
    save(c, 'lip', 92)


def rag():
    r = np.random.default_rng(8)
    sh = (512, 384)
    Y, X = np.mgrid[0:sh[0], 0:sh[1]].astype(np.float32)
    weave = .5 + .25 * np.sin(X * np.pi * 2 / 4) + .25 * np.sin(Y * np.pi * 2 / 4)
    c = hx('4d302a') * (.80 + .22 * weave + .07 * noise(r, sh, 60) + .05 * noise(r, sh, 3))[:, :, None]
    c = on(c, hx('6f5c52'), .30 * smooth(.2, 1.6, noise(r, sh, 44)))
    c *= 1 - .62 * smooth(.5, 1.1, noise(r, sh, 38) * .8 + noise(r, sh, 12) * .4)[:, :, None]
    hem = np.minimum.reduce([X, Y, sh[1] - X, sh[0] - Y])
    save(c * .80 * (1 - .28 * np.exp(-((hem - 13) / 2.2) ** 2))[:, :, None], 'rag', 90)


def main():
    src, what = sys.argv[1], (sys.argv[2:] or ['plates', 'small'])
    lay = json.load(open(os.path.join(src, 'layout.json')))
    if 'plates' in what:
        marks = {id: outline(i, id, os.path.join(src, id + '.tri')) for i, id in enumerate(lay['at'])}
        ids = list(lay['at']) + sorted(os.path.basename(f)[:-4] for f in glob.glob(os.path.join(src, 's_*.tri'))) + ['iron']
        shades = {id.removeprefix('s_'): shadow(id, os.path.join(src, id + '.tri'), lay['lamps'], lay['panels']) for id in ids}
        json.dump({n: plate(i, n, lay, marks, shades) for i, n in enumerate(lay['panels'])}, open(TO + 'layers.json', 'w'), separators=(',', ':'))
    if 'small' in what:
        nameplate(lay['nameplate'])
        papers()
        badges()
        shelf(lay['shelf'])
        rag()


main()
