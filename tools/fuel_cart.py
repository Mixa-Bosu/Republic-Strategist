#!/usr/bin/env python3
"""Paints the hangar's fuel cart (scripts/fuel_cart.gd): assets/ship/fuel_cart.jpg
and the bumps that go with it, fuel_cart_n.jpg. One sheet, 800 pixels a metre;
PLACES says where on it each part is, and FuelCart.PLACES has the same list.

    python3 tools/fuel_cart.py assets/ship assets/fonts
"""
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
from worn import noise, blur, scratches, runs, chipped

W, H = 2048, 1024
PLACES = {"tank": (4, 4, 688, 780), "front": (700, 4, 656, 448), "side": (1364, 4, 352, 448), "dome": (1724, 4, 300, 300),
          "top": (700, 460, 688, 384), "hatch": (1396, 460, 336, 240), "steel": (1740, 312, 296, 140), "bare": (1396, 708, 336, 200),
          "yellow": (1740, 460, 296, 180), "rubber": (1740, 648, 296, 180), "stripes": (4, 792, 688, 100), "frame": (4, 900, 688, 100),
          "wheel": (700, 852, 168, 168), "tyre": (876, 852, 330, 168), "plate": (1214, 852, 174, 168), "reel": (1740, 836, 184, 184)}
RED, GREY, DARK, STEEL, YELLOW = (92, 19, 15), (66, 73, 80), (30, 33, 38), (92, 98, 104), (168, 122, 26)
CREAM = (196, 188, 168)
RNG = np.random.default_rng(7)
FONTS = sys.argv[2]


class Part:
    """One part of it: paint in layers, and how high every bit of it stands."""

    def __init__(self, name, col, chips=0.10, rust=0.5):
        self.x, self.y, self.w, self.h = PLACES[name]
        self.col = np.ones((self.h, self.w, 3)) * np.array(col, float)
        self.up = np.zeros((self.h, self.w))
        self.under = np.array((96, 98, 100), float)
        self.chips, self.rust = chips, rust
        self.lines = np.zeros((self.h, self.w))      # what dirt gathers in

    def mask(self, draw, soft=0.0):
        im = Image.new("L", (self.w * 3, self.h * 3))
        draw(ImageDraw.Draw(im), 3)
        im = im.resize((self.w, self.h), Image.LANCZOS)
        if soft > 0:
            im = im.filter(ImageFilter.GaussianBlur(soft))
        return np.asarray(im, float) / 255

    def paint(self, m, col, high=0.0):
        self.col = self.col * (1 - m[..., None]) + np.array(col, float) * m[..., None]
        self.up += m * high

    def box(self, x, y, w, h, col=None, high=0.0, r=6, line=0.9):
        m = self.mask(lambda d, k: d.rounded_rectangle([x * k, y * k, (x + w) * k, (y + h) * k], r * k, fill=255))
        if col is not None:
            self.paint(m, col, high)
        else:
            self.up += m * high
        if line:
            rim = np.clip(blur(m, 1.6) * (1 - blur(m, 1.6)) * 4, 0, 1)
            self.lines = np.maximum(self.lines, rim * line)
        return m

    def disc(self, x, y, r, col=None, high=0.0, line=0.8):
        return self.box(x - r, y - r, 2 * r, 2 * r, col, high, r, line)

    def groove(self, pts, wide=2.0):
        m = self.mask(lambda d, k: d.line([(x * k, y * k) for x, y in pts], fill=255, width=int(wide * k), joint="curve"))
        self.up -= m * 1.2
        self.lines = np.maximum(self.lines, m)

    def bolts(self, pts, r=4.5):
        for x, y in pts:
            self.disc(x, y, r, None, 1.4, 0.7)

    def words(self, x, y, text, size, col, font="Oswald.ttf", cut=True):
        """Stencilled on, its middle at (x, y)."""
        f = ImageFont.truetype(f"{FONTS}/{font}", int(size * 3))
        def draw(d, k):
            b = d.textbbox((0, 0), text, font=f)
            d.text((x * k - (b[0] + b[2]) / 2, y * k - (b[1] + b[3]) / 2), text, font=f, fill=255)
            if cut:      # (a stencil's bridges)
                top = y * k - (b[3] - b[1]) / 2
                d.rectangle([x * k - (b[2] - b[0]) / 2, top + (b[3] - b[1]) * 0.47, x * k + (b[2] - b[0]) / 2, top + (b[3] - b[1]) * 0.52], fill=0)
        self.paint(self.mask(draw) * 0.92, col)

    def done(self, sheet, ups, edges=True):
        h, w = self.h, self.w
        edge = np.zeros((h, w))
        if edges:
            yy, xx = np.mgrid[0:h, 0:w]
            near = np.minimum(np.minimum(xx, w - 1 - xx), np.minimum(yy, h - 1 - yy))
            edge = np.exp(-near / 7.0)
        # faded unevenly, grime in every corner and under what sticks out
        self.col *= (0.86 + 0.28 * noise(RNG, h, w, 170, 2.6))[..., None]
        self.col *= (0.96 + 0.08 * noise(RNG, h, w, 3, 0.5))[..., None]
        grime = np.clip(blur(self.lines, 5) * 0.9 + self.lines * 0.65 + 0.42 * runs(RNG, self.lines, 90, 120), 0, 1)
        self.col *= (1 - 0.62 * grime)[..., None]
        gone = chipped(RNG, np.maximum(edge, blur(self.lines, 2) * 0.5), self.chips) if self.chips > 0 else np.zeros((h, w))
        scr = scratches(RNG, h, w, int(w * h / 5200), 60) * (noise(RNG, h, w, 90) > 0.45)
        off = np.clip(np.maximum(gone, scr * 0.55), 0, 1)
        bare = self.under * (0.75 + 0.5 * noise(RNG, h, w, 24))[..., None]
        old = np.array((78, 46, 28), float)
        r = (np.clip(blur(gone, 2.5) * 1.6 - gone, 0, 1) * self.rust)[..., None]
        self.col = self.col * (1 - off[..., None]) + bare * off[..., None]
        self.col = self.col * (1 - r) + old * r
        self.up -= gone * 0.5
        sheet[self.y:self.y + h, self.x:self.x + w] = self.col
        ups[self.y:self.y + h, self.x:self.x + w] = self.up
        # (a few pixels more all round, or its neighbour shows from afar)
        for a, k in ((sheet, self.col), (ups, self.up)):
            for p in range(1, 4):
                if self.y - p >= 0: a[self.y - p, self.x:self.x + w] = k[0]
                if self.y + h - 1 + p < H: a[self.y + h - 1 + p, self.x:self.x + w] = k[-1]
                if self.x - p >= 0: a[self.y:self.y + h, self.x - p] = k[:, 0]
                if self.x + w - 1 + p < W: a[self.y:self.y + h, self.x + w - 1 + p] = k[:, -1]


def main():
    sheet, ups = np.ones((H, W, 3)) * 40.0, np.zeros((H, W))

    # Half of the tank, from the top (its upper edge) round to the bottom.
    p = Part("tank", RED, 0.12)
    for x in (38, 344, 650):
        p.groove([(x, 0), (x, p.h)], 2.5)
        p.up += p.mask(lambda d, k: d.line([(x * k, 0), (x * k, p.h * k)], fill=255, width=7 * k), 1.5) * 1.0
    # (its two straps go over it at 104 and 584)
    p.words(256, 356, "FUEL", 118, CREAM)
    p.words(474, 340, "06", 118, CREAM)
    p.words(474, 432, "MAX 400 L", 26, CREAM, cut=False)
    p.box(141, 458, 230, 44, (150, 116, 34), 0.3, 3, 0.4)
    p.words(256, 480, "NO OPEN FLAME", 27, (24, 22, 20), cut=False)
    p.bolts([(x, y) for x in (22, 54, 634, 666) for y in range(24, p.h, 62)], 4)
    p.done(sheet, ups)

    p = Part("dome", RED, 0.13)
    p.disc(150, 150, 118, None, 0.4, 0.6)
    p.disc(150, 150, 46, STEEL, 1.5)
    p.bolts([(150 + 34 * np.cos(a), 150 + 34 * np.sin(a)) for a in np.arange(6) * np.pi / 3], 4.5)
    p.done(sheet, ups, False)

    # The pump's end: its dials, valves and a grille.
    p = Part("front", GREY, 0.11)
    p.box(14, 14, p.w - 28, p.h - 28, None, 0.5, 10, 0.7)
    p.box(58, 44, 540, 176, DARK, -1.0, 10)
    for i, (x, turn, col) in enumerate(((152, -0.9, (150, 40, 30)), (328, 0.2, (60, 110, 60)), (504, 0.8, (150, 40, 30)))):
        p.disc(x, 132, 72, STEEL, 2.0)
        p.disc(x, 132, 60, (186, 184, 172), -2.0)
        for k in range(21):
            a = np.pi * (0.75 + 1.5 * k / 20)
            l = 12 if k % 5 == 0 else 6
            m = p.mask(lambda d, q: d.line([((x + np.cos(a) * 53) * q, (132 + np.sin(a) * 53) * q), ((x + np.cos(a) * (53 - l)) * q, (132 + np.sin(a) * (53 - l)) * q)], fill=255, width=2 * q))
            p.paint(m, col if k > 15 else (24, 24, 26))
        a = -np.pi / 2 + turn
        m = p.mask(lambda d, q: d.line([((x - np.cos(a) * 12) * q, (132 - np.sin(a) * 12) * q), ((x + np.cos(a) * 44) * q, (132 + np.sin(a) * 44) * q)], fill=255, width=4 * q))
        p.paint(m, (28, 26, 26), 0.6)
        p.disc(x, 132, 7, DARK, 0.8, 0)
        p.words(x, 164, ("BAR", "LITRES", "TEMP")[i], 13, (40, 40, 42), cut=False)
    for k in range(7):
        p.box(64, 262 + k * 20, 236, 9, (20, 22, 26), -2.2, 4, 0.9)
    p.box(338, 254, 262, 150, None, 0.8, 8, 0.9)
    p.words(469, 284, "PUMP 2", 34, CREAM)
    for i, col in enumerate(((60, 120, 66), (170, 124, 28), (150, 34, 26))):
        p.disc(388 + i * 80, 336, 20, DARK, 0.8)
        p.disc(388 + i * 80, 336, 14, col, 1.8)
    p.words(469, 382, "SHUT VALVE BEFORE MOVING", 17, CREAM, cut=False)
    p.bolts([(x, y) for x in (28, p.w - 28) for y in (28, p.h // 2, p.h - 28)] + [(x, y) for x in (348, 590) for y in (264, 394)], 5)
    p.done(sheet, ups)

    p = Part("side", GREY, 0.12)
    p.box(22, 22, p.w - 44, p.h - 44, None, 1.0, 12, 1.0)
    for k in range(9):
        p.box(58, 60 + k * 21, p.w - 116, 10, (18, 20, 24), -2.4, 5, 0.9)
    p.box(p.w - 96, 276, 44, 74, DARK, 0.6, 6)
    p.box(p.w - 86, 296, 24, 34, STEEL, 1.6, 5)
    p.box(56, 280, 150, 66, (170, 130, 34), 0.2, 3, 0.4)
    p.words(131, 300, "HOT", 30, (24, 22, 20), cut=False)
    p.words(131, 328, "KEEP HANDS CLEAR", 15, (24, 22, 20), cut=False)
    p.words(130, 382, "77-F / 06", 25, CREAM, cut=False)
    p.bolts([(x, y) for x in (34, p.w - 34) for y in (34, p.h - 34)], 5)
    p.done(sheet, ups)

    # Its lid: a tread plate with a rim.
    p = Part("top", (52, 58, 65), 0.10)
    p.box(16, 16, p.w - 32, p.h - 32, None, -0.8, 10, 0.8)
    tread = p.mask(lambda d, k: [d.line([((x - 6) * k, (y - 4 * (1 if (i + j) % 2 else -1)) * k), ((x + 6) * k, (y + 4 * (1 if (i + j) % 2 else -1)) * k)], fill=255, width=4 * k)
                                 for i, y in enumerate(range(36, p.h - 30, 17)) for j, x in enumerate(range(36 + (i % 2) * 17, p.w - 30, 34))])
    p.up += tread * 1.3
    p.col *= (1 + 0.35 * tread)[..., None]
    p.bolts([(x, y) for x in (10, p.w // 2, p.w - 10) for y in (10, p.h - 10)], 4)
    p.done(sheet, ups)

    # The hatch somebody's always beating flat: dents, and the paint gone round them.
    p = Part("hatch", (70, 76, 82), 0.20)
    p.box(12, 12, p.w - 24, p.h - 24, None, 0.7, 8, 0.8)
    for _ in range(26):
        x, y = RNG.uniform(50, p.w - 50), RNG.uniform(40, p.h - 40)
        d = np.hypot(np.arange(p.w)[None] - x, np.arange(p.h)[:, None] - y)
        r = RNG.uniform(7, 15)
        p.up -= 1.8 * np.exp(-(d / r) ** 2)
        p.col *= (1 + 0.45 * np.exp(-(d / (r * 0.55)) ** 2) - 0.22 * np.exp(-((d - r) / 4) ** 2))[..., None]
    p.box(118, 176, 100, 26, DARK, 0.6, 6)
    p.box(126, 182, 84, 13, STEEL, 2.0, 5)
    p.words(168, 40, "FILTER", 24, CREAM, cut=False)
    p.bolts([(x, y) for x in (26, p.w - 26) for y in (26, p.h - 26)], 6)
    p.done(sheet, ups)

    p = Part("stripes", YELLOW, 0.13)
    m = p.mask(lambda d, k: [d.polygon([((x + a) * k, y * k) for a, y in ((0, p.h), (43, p.h), (143, 0), (100, 0))], fill=255) for x in range(-172, p.w, 86)])
    p.paint(m, (22, 22, 24))
    p.done(sheet, ups)
    for name, col, chips in (("frame", DARK, 0.13), ("steel", DARK, 0.12), ("bare", STEEL, 0.05), ("yellow", YELLOW, 0.10)):
        p = Part(name, col, chips)
        if name == "yellow":
            for y in (30, 60, 90, 120, 150):
                p.groove([(0, y), (p.w, y)], 6)
        p.done(sheet, ups, name == "frame")
    p = Part("rubber", (24, 24, 25), 0.0)
    for y in range(6, p.h, 18):
        p.groove([(0, y), (p.w, y)], 5)
    p.done(sheet, ups, False)
    p = Part("plate", STEEL, 0.06)
    p.disc(87, 84, 80, None, 0.8, 0.8)
    p.bolts([(87 + 62 * np.cos(a), 84 + 62 * np.sin(a)) for a in np.arange(8) * np.pi / 4], 8)
    p.done(sheet, ups, False)
    p = Part("reel", RED, 0.12)
    p.disc(92, 92, 88, None, 0.6, 0.9)
    for a in np.arange(5) * np.pi * 2 / 5 + 0.3:
        p.disc(92 + 54 * np.cos(a), 92 + 54 * np.sin(a), 17, (14, 14, 15), -2.5, 1.0)
    p.disc(92, 92, 22, STEEL, 1.6)
    p.done(sheet, ups, False)
    p = Part("wheel", (30, 30, 31), 0.0)
    p.disc(84, 84, 82, (30, 30, 31), 0, 0)
    p.disc(84, 84, 54, (104, 30, 24), -1.4, 1.0)
    p.disc(84, 84, 30, STEEL, 1.4, 0.9)
    p.bolts([(84 + 42 * np.cos(a), 84 + 42 * np.sin(a)) for a in np.arange(6) * np.pi / 3], 5)
    p.done(sheet, ups, False)
    p = Part("tyre", (27, 27, 28), 0.0)
    for x in range(0, p.w, 22):
        p.groove([(x, 14), (x + 11, p.h / 2), (x, p.h - 14)], 5)
    p.done(sheet, ups, False)

    Image.fromarray(np.clip(sheet, 0, 255).astype(np.uint8)).save(f"{sys.argv[1]}/fuel_cart.jpg.new", "JPEG", quality=90)
    gx = (np.roll(ups, -1, 1) - np.roll(ups, 1, 1)) * 0.55
    gy = (np.roll(ups, -1, 0) - np.roll(ups, 1, 0)) * 0.55
    n = np.dstack([-gx, gy, np.ones_like(gx)])
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    Image.fromarray(((n * 0.5 + 0.5) * 255).astype(np.uint8)).save(f"{sys.argv[1]}/fuel_cart_n.jpg.new", "JPEG", quality=90)


main()
