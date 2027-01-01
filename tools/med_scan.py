#!/usr/bin/env python3
"""Draws assets/ship/med_scan.png, the X-ray on the medbay's wall screen.

A man lying on his back, his head to the left, as an X-ray sees him: every part
is a round solid, and the picture is how much of it the rays went through. All
lengths are metres, x across the body (his left is +), y up from his soles.

    python3 tools/med_scan.py [out.png]
"""
import sys

import numpy as np
from PIL import Image

PER_M = 1040            # dots to the metre
HALF = 0.37             # of the picture's height
TALL = 1.93             # of its length

W, H = int(HALF * 2 * PER_M), int(TALL * PER_M)
X, Y = np.meshgrid((np.arange(W) + 0.5) / PER_M - HALF, TALL - 0.03 - (np.arange(H) + 0.5) / PER_M)


class Part:
    """One solid: the thickest of its pieces counts, where they overlap."""

    def __init__(self):
        self.t = np.zeros((H, W), np.float32)

    def rod(self, a, b, ra, rb=None, lean=1.0):
        """A rod from a to b, its ends round. lean: how much longer it is than it looks."""
        rb = ra if rb is None else rb
        r = max(ra, rb) + 0.004
        x0, x1 = min(a[0], b[0]) - r, max(a[0], b[0]) + r
        y0, y1 = min(a[1], b[1]) - r, max(a[1], b[1]) + r
        i0, i1 = np.clip([int((x0 + HALF) * PER_M), int((x1 + HALF) * PER_M) + 2], 0, W)
        j0, j1 = np.clip([int((TALL - 0.03 - y1) * PER_M), int((TALL - 0.03 - y0) * PER_M) + 2], 0, H)
        if i1 <= i0 or j1 <= j0:
            return self
        px, py = X[j0:j1, i0:i1], Y[j0:j1, i0:i1]
        dx, dy = b[0] - a[0], b[1] - a[1]
        n = max(dx * dx + dy * dy, 1e-9)
        u = np.clip(((px - a[0]) * dx + (py - a[1]) * dy) / n, 0, 1)
        d2 = (px - a[0] - u * dx) ** 2 + (py - a[1] - u * dy) ** 2
        rr = ra + (rb - ra) * u
        t = 2 * np.sqrt(np.maximum(rr * rr - d2, 0)) * lean
        s = self.t[j0:j1, i0:i1]
        np.maximum(s, t, out=s)
        return self

    def line(self, pts, radii, leans=None):
        for k in range(len(pts) - 1):
            ra = radii[k] if hasattr(radii, '__len__') else radii
            rb = radii[k + 1] if hasattr(radii, '__len__') else radii
            self.rod(pts[k], pts[k + 1], ra, rb, 1.0 if leans is None else leans[k])
        return self

    def egg(self, c, rx, ry, rz, turn=0.0):
        """An ellipsoid, rz deep, turned in the picture."""
        cs, sn = np.cos(turn), np.sin(turn)
        px, py = X - c[0], Y - c[1]
        q = ((px * cs + py * sn) / rx) ** 2 + ((-px * sn + py * cs) / ry) ** 2
        np.maximum(self.t, 2 * rz * np.sqrt(np.maximum(1 - q, 0)), out=self.t)
        return self


def tube(pts, outer, inner):
    """A long bone: dense walls, marrow inside."""
    return Part().line(pts, outer).t - 0.62 * Part().line(pts[1:-1], inner).t


def both(draw):
    """The same on his left and his right."""
    return draw(1.0) + draw(-1.0)


def smooth(pts, n=10):
    """A curve through the points."""
    p = [np.array(q, float) for q in pts]
    p = [2 * p[0] - p[1]] + p + [2 * p[-1] - p[-2]]
    out = []
    for i in range(1, len(p) - 2):
        for k in range(n):
            t = k / n
            out.append(0.5 * (2 * p[i] + (p[i + 1] - p[i - 1]) * t + (2 * p[i - 1] - 5 * p[i] + 4 * p[i + 1] - p[i + 2]) * t ** 2
                              + (3 * p[i] - p[i - 1] - 3 * p[i + 1] + p[i + 2]) * t ** 3))
    return out + [p[-2]]


def soften(a, r):
    """A blur, r dots wide."""
    k = np.exp(-0.5 * (np.arange(-int(3 * r) - 1, int(3 * r) + 2) / r) ** 2)
    k /= k.sum()
    for axis in (0, 1):
        pad = [(0, 0), (0, 0)]
        pad[axis] = (len(k) // 2, len(k) // 2)
        b = np.pad(a, pad, mode="edge")
        a = sum(w * (b[i:i + a.shape[0]] if axis == 0 else b[:, i:i + a.shape[1]]) for i, w in enumerate(k))
    return a.astype(np.float32)


# --- flesh
flesh = Part()
flesh.egg((0, 1.705), 0.083, 0.118, 0.10).egg((0, 1.625), 0.066, 0.075, 0.08)
flesh.rod((0, 1.62), (0, 1.48), 0.060, 0.070)
flesh.egg((0, 1.36), 0.180, 0.20, 0.115).egg((0, 1.19), 0.166, 0.25, 0.105).egg((0, 0.99), 0.170, 0.15, 0.11)
for s in (1, -1):
    flesh.line(smooth([(0.03 * s, 1.52), (0.115 * s, 1.485), (0.185 * s, 1.43)]), 0.052)
    flesh.line(smooth([(0.19 * s, 1.43), (0.222 * s, 1.28), (0.245 * s, 1.13)]), [0.058 - 0.0009 * i for i in range(21)])
    flesh.line(smooth([(0.245 * s, 1.13), (0.268 * s, 1.03), (0.292 * s, 0.87)]), [0.044 - 0.0009 * i for i in range(21)])
    flesh.egg((0.300 * s, 0.822), 0.044, 0.060, 0.030, 0.10 * s)
    for k in range(4):
        flesh.rod(((0.286 + 0.017 * k) * s, 0.800), ((0.290 + 0.024 * k) * s, 0.690 + 0.006 * (k - 1.4) ** 2), 0.0115, 0.0090)
    flesh.rod((0.322 * s, 0.835), (0.362 * s, 0.772), 0.0135, 0.0095)
    flesh.line(smooth([(0.093 * s, 0.93), (0.108 * s, 0.72), (0.100 * s, 0.50)]), [0.086 - 0.0014 * i for i in range(21)])
    flesh.line(smooth([(0.100 * s, 0.50), (0.106 * s, 0.34), (0.096 * s, 0.07)]), [0.058 + 0.0016 * min(i, 7) - 0.0021 * max(0, i - 7) for i in range(21)])
    flesh.line(smooth([(0.096 * s, 0.085), (0.108 * s, 0.035), (0.120 * s, 0.006)]), [0.046 + 0.0006 * i for i in range(21)])

# --- air and blood in the chest
lungs = Part().egg((0.083, 1.335), 0.060, 0.135, 0.075, -0.10).egg((-0.083, 1.335), 0.064, 0.140, 0.075, 0.10).t
heart = Part().egg((0.028, 1.285), 0.056, 0.066, 0.045, 0.55).t
belly = Part().egg((-0.055, 1.165), 0.088, 0.055, 0.06, 0.20).t

bone = np.zeros((H, W), np.float32)

# --- skull
vault = Part().egg((0, 1.720), 0.0745, 0.094, 0.092).t - 0.965 * Part().egg((0, 1.720), 0.0685, 0.088, 0.086).t
face = Part().egg((0, 1.652), 0.052, 0.052, 0.03).t * 0.42
for s in (1, -1):
    face -= 0.55 * Part().egg((0.0315 * s, 1.690), 0.0215, 0.0185, 0.017, -0.15 * s).t
    vault += 0.5 * (Part().egg((0.0315 * s, 1.690), 0.0250, 0.0220, 0.02, -0.15 * s).t - Part().egg((0.0315 * s, 1.690), 0.0212, 0.0182, 0.0195, -0.15 * s).t)
    vault += 0.5 * Part().line(smooth([(0.052 * s, 1.672), (0.067 * s, 1.668), (0.071 * s, 1.684)]), 0.0042).t
face -= 0.5 * Part().egg((0, 1.658), 0.0125, 0.021, 0.014).t
jaw = Part().line(smooth([(-0.059, 1.668), (-0.056, 1.622), (-0.034, 1.586), (0, 1.577), (0.034, 1.586), (0.056, 1.622), (0.059, 1.668)]), 0.0072).t
teeth = np.zeros((H, W), np.float32)
for row, y0 in ((1, 1.6265), (-1, 1.6135)):
    for k in range(-5, 6):
        x0 = k * 0.0062
        teeth = np.maximum(teeth, Part().rod((x0, y0 + 0.0010 * k * k * 0.12), (x0, y0 + row * 0.0065 + 0.0010 * k * k * 0.12), 0.0026).t)
bone += vault * 0.85 + np.maximum(face, 0) * 0.9 + jaw * 1.15 + teeth * 2.3

# --- spine
y = 1.588
for k in range(24):
    neck, low = k < 7, k >= 19
    tall = 0.0135 if neck else (0.0265 if low else 0.0178 + 0.0005 * (k - 7))
    wide = 0.0125 if neck else (0.0225 if low else 0.0145 + 0.0005 * (k - 7))
    gap = 0.0035 if neck else (0.0090 if low else 0.0050)
    body = Part()
    for j in np.linspace(-1, 1, 7):
        body.rod((-wide * (1 - 0.10 * (1 - abs(j))), y - tall / 2 + j * (tall / 2 - 0.003)), (wide * (1 - 0.10 * (1 - abs(j))), y - tall / 2 + j * (tall / 2 - 0.003)), 0.0033)
    rim = Part().rod((-wide, y - 0.002), (wide, y - 0.002), 0.0022).rod((-wide, y - tall + 0.002), (wide, y - tall + 0.002), 0.0022)
    wing = Part()
    out = 0.022 if neck else (0.044 if low else 0.031)
    wing.rod((-out, y - tall * 0.42), (-wide, y - tall * 0.5), 0.0032, 0.0045).rod((out, y - tall * 0.42), (wide, y - tall * 0.5), 0.0032, 0.0045)
    spur = Part().egg((0, y - tall * 0.75), 0.0042, tall * 0.42, 0.007)
    pedicles = Part().egg((wide * 0.62, y - tall * 0.40), 0.0040, 0.0052, 0.007).egg((-wide * 0.62, y - tall * 0.40), 0.0040, 0.0052, 0.007)
    bone += body.t * 1.5 + rim.t * 0.9 + wing.t * 0.6 + spur.t * 0.7 + pedicles.t * 0.8
    if k == 7:
        chest = y
    y -= tall + gap
tail = y

# --- ribs: round from the spine at the back, down and forward
for k in range(12):
    at = chest - 0.008 - k * 0.0236
    wide = [0.066, 0.097, 0.117, 0.131, 0.141, 0.148, 0.153, 0.156, 0.155, 0.146, 0.122, 0.086][k]
    far = [2.55, 2.55, 2.55, 2.5, 2.45, 2.4, 2.3, 2.15, 2.0, 1.85, 1.45, 1.15][k]
    drop = 0.030 + 0.0060 * min(k, 7)
    for s in (1, -1):
        pts, lean, rad = [], [], []
        last = None
        for a in np.linspace(0.12, far, 46):
            p = np.array([s * (0.012 + wide * np.sin(a) ** 0.86), at + 0.010 * np.sin(a * 1.6) - drop * (a / 2.4) ** 1.25 * 1.55, 0.092 * np.cos(a)])
            if last is not None:
                flat = np.hypot(*(p - last)[:2])
                lean.append(min(2.4, np.linalg.norm(p - last) / max(flat, 1e-6)))
            pts.append(p[:2])
            rad.append(0.0056 if a < 1.7 else 0.0056 + 0.0012 * (a - 1.7))
            last = p
        rib = Part().line(pts, rad, lean).t - 0.55 * Part().line(pts[1:-1], [r * 0.58 for r in rad[1:-1]], lean[1:-1]).t
        bone += rib * 0.95
bone += 0.30 * Part().rod((0, 1.455), (0, 1.425), 0.022, 0.017).rod((0, 1.418), (0, 1.325), 0.0135, 0.0165).t

# --- shoulders and arms
def arm(s):
    out = tube(smooth([(0.018 * s, 1.462), (0.062 * s, 1.470), (0.115 * s, 1.492), (0.163 * s, 1.487)]), 0.0068, 0.0036) * 1.1
    blade = [(0.150, 1.462), (0.088, 1.478), (0.072, 1.452), (0.094, 1.318), (0.150, 1.415)]
    poly = Part().line([(s * a, b) for a, b in blade + blade[:1]], 0.0036).t
    fill = Part()
    for u in np.linspace(0, 1, 26):
        fill.rod((s * (0.083 + 0.012 * u), 1.462 - 0.135 * u), (s * (0.150 - 0.050 * u), 1.452 - 0.115 * u), 0.0042)
    out += poly * 0.8 + fill.t * 0.28
    out += Part().line(smooth([(0.112 * s, 1.476), (0.150 * s, 1.497), (0.181 * s, 1.487)]), 0.0060).t * 0.55
    shaft = smooth([(0.184 * s, 1.440), (0.196 * s, 1.370), (0.212 * s, 1.260), (0.226 * s, 1.155)])
    out += tube(shaft, 0.0112, 0.0062) * 1.15
    out += Part().egg((0.179 * s, 1.449), 0.0245, 0.0245, 0.022).t * 0.62 + Part().egg((0.199 * s, 1.440), 0.012, 0.019, 0.013).t * 0.5
    out += Part().line([(0.211 * s, 1.142), (0.246 * s, 1.140)], 0.0115).t * 0.95 + Part().egg((0.206 * s, 1.150), 0.0075, 0.010, 0.009).t * 0.6
    out += tube(smooth([(0.240 * s, 1.120), (0.256 * s, 1.040), (0.282 * s, 0.940), (0.293 * s, 0.868)]), [0.0100] + [0.0070] * 24 + [0.0078, 0.0088, 0.0100, 0.0112, 0.0122, 0.0128], 0.0036) * 1.1
    out += tube(smooth([(0.222 * s, 1.140), (0.234 * s, 1.040), (0.256 * s, 0.950), (0.270 * s, 0.874)]), [0.0112] * 3 + [0.0090] * 3 + [0.0066] * 25, 0.0032) * 1.1
    # the hand, palm up
    o, t = np.array([0.285 * s, 0.852]), 0.13 * s
    cs, sn = np.cos(t), np.sin(t)

    def at(a, b):
        return (o[0] + (a * cs - b * sn) * 1.0, o[1] + (a * s * 0 + b * cs + a * sn))
    for a, b, r in ((-0.014, 0.001, 0.0076), (-0.002, 0.003, 0.0082), (0.010, 0.000, 0.0072), (0.018, -0.003, 0.0055), (-0.015, -0.013, 0.0068), (-0.004, -0.013, 0.0066), (0.007, -0.014, 0.0080), (0.018, -0.014, 0.0066)):
        out += Part().egg(at(a, b), r, r * 0.92, r * 0.8).t * 0.75
    for k in range(5):
        f = k - 2
        root = (0.0100 * f, -0.024 - 0.0010 * abs(f))
        if k == (4 if s > 0 else 0):
            chain, splay = (0.036, 0.027, 0.020), 0.55 * s
            root = (0.021 * s, -0.018)
        else:
            j = abs(k - (0 if s > 0 else 4))
            chain, splay = ((0.046, 0.030, 0.018, 0.014), (0.050, 0.035, 0.022, 0.015), (0.055, 0.038, 0.025, 0.015), (0.058, 0.035, 0.021, 0.014))[min(j, 3)], 0.075 * f
        p = np.array(root)
        for n, long in enumerate(chain):
            q = p + long * np.array([np.sin(splay), -np.cos(splay)])
            r = 0.0066 - 0.0008 * n
            u, v = at(*p), at(*(p + (q - p) * 0.93))
            out += (Part().rod(u, v, r * 0.80).rod(u, u, r * 1.25).rod(v, v, r * 1.15).t - 0.5 * Part().rod(u, v, r * 0.42).t) * 1.5
            p = q
    return out


bone += both(arm)

# --- hips and legs
def leg(s):
    wing = Part().egg((0.083 * s, 1.020), 0.066, 0.078, 0.016, -0.42 * s).t - 0.80 * Part().egg((0.083 * s, 1.020), 0.061, 0.073, 0.0155, -0.42 * s).t
    out = wing * 1.05
    out += Part().line(smooth([(0.128 * s, 1.052), (0.098 * s, 1.094), (0.046 * s, 1.070), (0.024 * s, 1.022)]), 0.0050).t * 0.8
    out += Part().line(smooth([(0.030 * s, 1.000), (0.056 * s, 0.965), (0.050 * s, 0.930), (0.010 * s, 0.908)]), 0.0068).t * 0.85
    ring = Part().egg((0.043 * s, 0.893), 0.040, 0.034, 0.014, 0.40 * s).t - Part().egg((0.046 * s, 0.892), 0.0255, 0.0205, 0.0139, 0.40 * s).t * 1.0
    out += np.maximum(ring, 0) * 1.0 + Part().egg((0.013 * s, 0.908), 0.0105, 0.0190, 0.012).t * 0.7
    out += Part().line(smooth([(0.066 * s, 0.946), (0.088 * s, 0.958), (0.112 * s, 0.940)]), 0.0054).t * 0.9
    out += Part().egg((0.090 * s, 0.928), 0.0240, 0.0240, 0.022).t * 0.72
    out += Part().line([(0.096 * s, 0.926), (0.128 * s, 0.900)], 0.0145).t * 0.62 + Part().egg((0.143 * s, 0.904), 0.0135, 0.021, 0.014).t * 0.7
    out += tube(smooth([(0.136 * s, 0.892), (0.137 * s, 0.800), (0.124 * s, 0.650), (0.107 * s, 0.530)]), 0.0142, 0.0078) * 1.15
    out += Part().line([(0.082 * s, 0.508), (0.122 * s, 0.510)], [0.0200, 0.0190]).t * 0.72
    out += Part().egg((0.103 * s, 0.530), 0.021, 0.022, 0.010).t * 0.45
    out += Part().line([(0.080 * s, 0.470), (0.124 * s, 0.472)], 0.0120).t * 0.95
    out += tube(smooth([(0.102 * s, 0.468), (0.102 * s, 0.360), (0.095 * s, 0.220), (0.091 * s, 0.098)]), [0.0200, 0.0180, 0.0160, 0.0148] + [0.0130] * 24 + [0.0145, 0.0160, 0.0175], 0.0070) * 1.1
    out += tube(smooth([(0.136 * s, 0.452), (0.137 * s, 0.330), (0.124 * s, 0.200), (0.116 * s, 0.078)]), [0.0085, 0.0075] + [0.0052] * 25 + [0.0060, 0.0070, 0.0078, 0.0084], 0.0024) * 1.1
    out += Part().line([(0.090 * s, 0.072), (0.108 * s, 0.070)], 0.0140).t * 0.9
    # the foot, seen from the front: its bones come at you
    for k in range(5):
        u = (0.084 + 0.011 * k) * s
        v = (0.078 + 0.0175 * k) * s
        big = 0.0068 if k == 0 else 0.0044
        out += Part().rod((u, 0.052 - 0.003 * k), (v, 0.018 - 0.002 * k), big * 0.9, big, 1.7).t * 0.75
        out += Part().rod((v, 0.013 - 0.002 * k), (v + 0.002 * s, -0.004 - 0.001 * k), big * 0.95, big * 0.7, 1.6).t * 0.75
    out += Part().egg((0.098 * s, 0.045), 0.026, 0.015, 0.02).t * 0.45
    return out


bone += both(leg)
sacrum = Part()
for u in np.linspace(0, 1, 30):
    sacrum.rod((-(0.042 - 0.032 * u), tail + 0.004 - 0.092 * u), (0.042 - 0.032 * u, tail + 0.004 - 0.092 * u), 0.0055)
bone += sacrum.t * 0.95
for k in range(4):
    for s in (1, -1):
        bone -= Part().egg(((0.021 - 0.0035 * k) * s, tail - 0.014 - 0.018 * k), 0.0042, 0.0034, 0.005).t * 0.7
bone = np.maximum(bone, 0)

# --- what comes through, and the picture of it
flesh_t = flesh.t
thick = flesh_t * 1.55 - lungs * 1.35 + heart * 0.9 + belly * 0.5
soft = soften(np.maximum(thick, 0), 5)
bone = soften(bone, 1.1)
rng = np.random.default_rng(7)
grain = soften(rng.normal(0, 1, (H, W)), 1.6)
trab = soften(rng.normal(0, 1, (H, W)), 2.4)
bone = bone * (1 + 0.55 * trab)
light = 1 - np.exp(-(soft * 1.25 + bone * 21.0))
light = np.clip(light + grain * 0.035 * (flesh_t > 0), 0, 1)
ramp = np.array([[0.00, 4, 16, 30], [0.12, 9, 36, 62], [0.30, 24, 78, 120], [0.55, 84, 152, 196], [0.80, 176, 222, 244], [1.00, 240, 251, 255]])
pic = np.stack([np.interp(light, ramp[:, 0], ramp[:, c]) for c in (1, 2, 3)], -1).astype(np.uint8)
# His head to the left; the alpha is how much of it is him.
alpha = np.clip(np.maximum(soft * 9.0, bone * 60), 0, 1)
img = np.dstack([pic, (alpha * 255).astype(np.uint8)])
img = Image.fromarray(np.ascontiguousarray(np.rot90(img)), "RGBA")
img = img.resize((1024, round(1024 * img.size[1] / img.size[0])), Image.LANCZOS)
img.save(sys.argv[1] if len(sys.argv) > 1 else "assets/ship/med_scan.png", optimize=True)
print(img.size)
