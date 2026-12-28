#!/usr/bin/env python3
"""A sheet of cockpit controls made from scratch: panels with square buttons,
toggles, dials, sliders, gauges, small readouts and stencilled lines.
2.0 x 1.0 m at 1 px a millimetre. Writes albedo, normal, glow (glow alpha-free;
the lights' own numbers for blinking are in the glow sheet's brightness).
Usage: switchboard.py OUTDIR [seed]"""
import sys, numpy as np
from PIL import Image, ImageDraw, ImageFilter
W, Hh = 2048, 1024
rng = np.random.default_rng(int(sys.argv[2]) if len(sys.argv) > 2 else 5)
A = Image.new('RGB', (W, Hh), (30, 33, 39)); a = ImageDraw.Draw(A)
E = Image.new('RGB', (W, Hh), (0, 0, 0)); e = ImageDraw.Draw(E)
Z = Image.new('F', (W, Hh), 0.0); z = ImageDraw.Draw(Z)
LIT = [(255, 74, 40), (255, 176, 60), (120, 200, 255), (236, 240, 248), (110, 235, 150)]
P = [0.24, 0.30, 0.20, 0.18, 0.08]
def pick(): return LIT[rng.choice(5, p=P)]
def panel(x, y, w, h):
    t = int(rng.integers(-7, 9)); c = (44 + t, 48 + t, 56 + t)
    a.rounded_rectangle([x + 2, y + 2, x + w - 3, y + h - 3], 7, fill=c, outline=(16, 17, 20), width=2)
    a.line([x + 8, y + 4, x + w - 10, y + 4], fill=(74 + t, 79 + t, 88 + t), width=1)
    z.rounded_rectangle([x + 2, y + 2, x + w - 3, y + h - 3], 7, fill=3.0)
    for px, py in ((x + 11, y + 11), (x + w - 12, y + 11), (x + 11, y + h - 12), (x + w - 12, y + h - 12)):
        a.ellipse([px - 4, py - 4, px + 4, py + 4], fill=(92, 96, 104), outline=(20, 21, 24)); a.line([px - 2, py - 2, px + 2, py + 2], fill=(26, 27, 30), width=1)
        z.ellipse([px - 4, py - 4, px + 4, py + 4], fill=2.0)
    return c
def label(x, y, w):
    p = x
    while p < x + w - 4:
        q = min(x + w, p + int(rng.integers(3, 9))); a.rectangle([p, y, q, y + 3], fill=(150, 156, 164)); p = q + 3
def button(x, y, w, h, on=None):
    on = rng.random() < 0.42 if on is None else on
    a.rounded_rectangle([x - 3, y - 3, x + w + 3, y + h + 3], 4, fill=(14, 15, 18)); z.rounded_rectangle([x - 3, y - 3, x + w + 3, y + h + 3], 4, fill=0.0)
    z.rounded_rectangle([x, y, x + w, y + h], 3, fill=8.0)
    if on:
        c = pick(); k = rng.uniform(0.55, 1.0)
        a.rounded_rectangle([x, y, x + w, y + h], 3, fill=tuple(int(v * 0.55) for v in c)); e.rounded_rectangle([x + 1, y + 1, x + w - 1, y + h - 1], 3, fill=tuple(int(v * k) for v in c))
        e.rounded_rectangle([x + 3, y + 3, x + w - 3, y + h - 3], 2, fill=tuple(int(min(255, v * k + 45)) for v in c))
    else:
        g = int(rng.integers(70, 120)); a.rounded_rectangle([x, y, x + w, y + h], 3, fill=(g, g + 2, g + 6)); a.line([x + 2, y + 1, x + w - 2, y + 1], fill=(g + 40, g + 42, g + 46))
def buttons(x, y, w, h):
    s = int(rng.choice([20, 24, 30])); t = int(s * rng.choice([1.0, 1.0, 1.5])); gx, gy = t + 13, s + 15
    nx, ny = max(1, (w - 34) // gx), max(1, (h - 46) // gy); ox = x + (w - nx * gx + 13) // 2; oy = y + 30
    label(x + 24, y + 14, min(80, w - 60))
    for j in range(ny):
        for i in range(nx):
            if rng.random() < 0.93: button(ox + i * gx, oy + j * gy, t, s)
def toggles(x, y, w, h):
    n = max(2, (w - 30) // 34); ox = x + (w - n * 34) // 2 + 8
    for r in range(max(1, (h - 24) // 78)):
        oy = y + 24 + r * 78
        for i in range(n):
            cx = ox + i * 34 + 8; up = rng.random() < 0.6
            a.rounded_rectangle([cx - 9, oy, cx + 9, oy + 34], 5, fill=(15, 16, 19)); z.rounded_rectangle([cx - 9, oy, cx + 9, oy + 34], 5, fill=0.0)
            ty = oy + 3 if up else oy + 17
            a.rounded_rectangle([cx - 5, ty, cx + 5, ty + 14], 4, fill=(188, 192, 198)); a.line([cx - 2, ty + 3, cx - 2, ty + 11], fill=(235, 238, 242)); z.rounded_rectangle([cx - 5, ty, cx + 5, ty + 14], 4, fill=13.0)
            c = LIT[0] if up else LIT[4]; q = [cx - 3, oy + 41, cx + 3, oy + 47]; a.ellipse(q, fill=tuple(int(v * 0.5) for v in c)); e.ellipse(q, fill=c); label(cx - 9, oy + 53, 18)
def dials(x, y, w, h):
    s = 58; nx, ny = max(1, (w - 16) // s), max(1, (h - 16) // s); ox = x + (w - nx * s) // 2 + s // 2; oy = y + (h - ny * s) // 2 + s // 2
    for j in range(ny):
        for i in range(nx):
            cx, cy = ox + i * s, oy + j * s; th = rng.uniform(-2.4, 2.4)
            for k in range(11):
                q = -2.4 + 4.8 * k / 10; a.line([cx + 20 * np.sin(q), cy - 20 * np.cos(q), cx + 24 * np.sin(q), cy - 24 * np.cos(q)], fill=(150, 156, 164), width=2)
            a.ellipse([cx - 16, cy - 16, cx + 16, cy + 16], fill=(18, 19, 22)); a.ellipse([cx - 13, cy - 13, cx + 13, cy + 13], fill=(62, 66, 74), outline=(96, 100, 108))
            a.line([cx, cy, cx + 12 * np.sin(th), cy - 12 * np.cos(th)], fill=(240, 240, 236), width=3); z.ellipse([cx - 15, cy - 15, cx + 15, cy + 15], fill=11.0); z.ellipse([cx - 11, cy - 11, cx + 11, cy + 11], fill=13.0)
def sliders(x, y, w, h):
    n = max(2, (w - 24) // 36); ox = x + (w - n * 36) // 2 + 18
    for i in range(n):
        cx = ox + i * 36; a.rectangle([cx - 3, y + 22, cx + 3, y + h - 24], fill=(10, 11, 13)); z.rectangle([cx - 3, y + 22, cx + 3, y + h - 24], fill=0.0)
        for k in np.arange(y + 24, y + h - 26, 9): a.line([cx + 8, k, cx + 13, k], fill=(120, 126, 134))
        sy = int(rng.integers(y + 26, max(y + 27, y + h - 44))); c = pick()
        a.rounded_rectangle([cx - 11, sy, cx + 7, sy + 16], 3, fill=(150, 154, 160)); a.line([cx - 9, sy + 8, cx + 5, sy + 8], fill=c, width=2); e.line([cx - 9, sy + 8, cx + 5, sy + 8], fill=c, width=2); z.rounded_rectangle([cx - 11, sy, cx + 7, sy + 16], 3, fill=10.0)
def readout(x, y, w, h):
    q = [x + 14, y + 14, x + w - 15, y + h - 15]; a.rounded_rectangle([q[0] - 4, q[1] - 4, q[2] + 4, q[3] + 4], 6, fill=(12, 13, 15)); a.rounded_rectangle(q, 4, fill=(4, 8, 12)); z.rounded_rectangle(q, 4, fill=-3.0)
    c = [(90, 190, 255), (255, 150, 60), (110, 235, 150)][rng.integers(0, 3)]; d = tuple(int(v * 0.28) for v in c); e.rounded_rectangle(q, 4, fill=tuple(int(v * 0.05) for v in c))
    w2, h2 = q[2] - q[0], q[3] - q[1]; k = rng.random()
    if k < 0.4:
        for i in range(1, 6): e.line([q[0] + w2 * i // 6, q[1] + 3, q[0] + w2 * i // 6, q[3] - 3], fill=d); 
        for i in range(1, 4): e.line([q[0] + 3, q[1] + h2 * i // 4, q[2] - 3, q[1] + h2 * i // 4], fill=d)
        t = np.linspace(0, 1, 60); f = rng.uniform(2, 6); y2 = q[1] + h2 * (0.5 + 0.33 * np.sin(t * 6.283 * f) * np.exp(-((t - 0.5) * 2.2) ** 2)); e.line([(float(q[0] + 5 + (w2 - 10) * u), float(v)) for u, v in zip(t, y2)], fill=c, width=2)
    elif k < 0.7:
        n = max(4, w2 // 16)
        for i in range(n):
            bh = int((h2 - 14) * rng.uniform(0.15, 1.0)); bx = q[0] + 7 + i * (w2 - 14) // n
            for s in range(q[3] - 7 - bh, q[3] - 7, 7): e.rectangle([bx, s, bx + (w2 - 14) // n - 5, s + 4], fill=c if s > q[1] + h2 * 0.35 else (255, 74, 40))
    else:
        for r in range(q[1] + 8, q[3] - 8, 11):
            p = q[0] + 8
            while p < q[2] - 14:
                m = min(q[2] - 8, p + int(rng.integers(5, 26))); 
                if rng.random() < 0.8: e.rectangle([p, r, m, r + 4], fill=c if rng.random() < 0.75 else d)
                p = m + 6
def gauge(x, y, w, h):
    r = min(w, h) // 2 - 16; n = max(1, w // (2 * r + 26))
    for i in range(n):
        cx = x + w * (2 * i + 1) // (2 * n); cy = y + h // 2; a.ellipse([cx - r - 5, cy - r - 5, cx + r + 5, cy + r + 5], fill=(98, 102, 110)); a.ellipse([cx - r, cy - r, cx + r, cy + r], fill=(8, 10, 13)); z.ellipse([cx - r - 5, cy - r - 5, cx + r + 5, cy + r + 5], fill=8.0); z.ellipse([cx - r, cy - r, cx + r, cy + r], fill=-1.0)
        for k in range(25):
            q = -2.3 + 4.6 * k / 24; l = 0.80 if k % 4 else 0.70; c = (255, 74, 40) if k > 19 else (200, 214, 226)
            e.line([cx + r * 0.92 * np.sin(q), cy - r * 0.92 * np.cos(q), cx + r * l * np.sin(q), cy - r * l * np.cos(q)], fill=tuple(int(v * 0.6) for v in c), width=2)
        q = rng.uniform(-1.8, 1.4); e.line([cx, cy, cx + r * 0.72 * np.sin(q), cy - r * 0.72 * np.cos(q)], fill=(255, 150, 60), width=3); a.ellipse([cx - 5, cy - 5, cx + 5, cy + 5], fill=(120, 124, 130))
KIND = [buttons, buttons, buttons, toggles, toggles, dials, sliders, readout, readout, gauge]
def split(x, y, w, h):
    if w > 420 or (w > 230 and rng.random() < 0.55):
        c = int(w * rng.uniform(0.35, 0.65)) // 8 * 8; split(x, y, c, h); split(x + c, y, w - c, h); return
    if h > 260 or (h > 170 and rng.random() < 0.5):
        c = int(h * rng.uniform(0.38, 0.62)) // 8 * 8; split(x, y, w, c); split(x, y + c, w, h - c); return
    panel(x, y, w, h)
    k = KIND[rng.integers(0, len(KIND))]
    if k is gauge and (h < 100 or w < 100): k = buttons
    if k is readout and (h < 70 or w < 80): k = toggles
    if k is sliders and h < 110: k = buttons
    k(x + 4, y + 2, w - 8, h - 4)
split(0, 0, W, Hh // 2); split(0, Hh // 2, W, Hh // 2)
al = np.asarray(A).astype(np.float32); r = np.random.default_rng(9)
n = r.random((Hh // 4, W // 4)).astype(np.float32); n = np.asarray(Image.fromarray(n).resize((W, Hh), Image.BICUBIC)); f = r.random((Hh, W)).astype(np.float32)
al = al * (0.90 + 0.12 * n + 0.08 * f)[..., None]
Image.fromarray(np.clip(al, 0, 255).astype(np.uint8)).save(sys.argv[1] + '/switchboard.png')
E2 = E.filter(ImageFilter.GaussianBlur(5)); ee = np.clip(np.asarray(E).astype(np.float32) + 0.5 * np.asarray(E2).astype(np.float32), 0, 255); Image.fromarray(ee.astype(np.uint8)).save(sys.argv[1] + '/switchboard_glow.png')
zz = np.asarray(Z.filter(ImageFilter.BoxBlur(1)) if False else Image.fromarray(np.asarray(Z, dtype=np.float32))); zz = (zz + np.roll(zz, 1, 0) + np.roll(zz, 1, 1) + np.roll(zz, (1, 1), (0, 1))) / 4
gx = np.roll(zz, -1, 1) - np.roll(zz, 1, 1); gy = np.roll(zz, -1, 0) - np.roll(zz, 1, 0)
nn = np.dstack([-gx * 0.16, gy * 0.16, np.ones_like(gx)]); nn /= np.linalg.norm(nn, axis=2, keepdims=True); Image.fromarray(((nn * 0.5 + 0.5) * 255).astype(np.uint8)).save(sys.argv[1] + '/switchboard_n.png')
