#!/usr/bin/env python3
"""Draws assets/ship/notices.png: the sheets on the mess hall's notice board,
each written by hand in block capitals, one letter at a time.

    python3 tools/notices.py assets/ship/notices.png assets/fonts

Prints each sheet's place on it for NoticeBoard.SHEETS.
"""
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
from worn import noise, blur

W, H, UP = 2048, 1024, 3
RNG = np.random.default_rng(77)

# Strokes of each letter: points from 0 to 1 (y up); a leading "~": drawn as a
# curve through them.
S = {
    "A": (.72, [(0, 0), (.36, 1), (.72, 0)], [(.13, .36), (.6, .36)]),
    "B": (.62, [(0, 0), (0, 1)], ["~", (0, 1), (.42, .98), (.5, .76), (.36, .54), (0, .53)], ["~", (0, .53), (.46, .5), (.6, .27), (.44, .02), (0, 0)]),
    "C": (.66, ["~", (.62, .84), (.36, 1), (.05, .74), (.03, .3), (.3, 0), (.64, .14)]),
    "D": (.68, [(0, 0), (0, 1)], ["~", (0, 1), (.44, .92), (.66, .5), (.44, .08), (0, 0)]),
    "E": (.56, [(.54, 1), (0, 1), (0, 0), (.56, 0)], [(0, .52), (.44, .52)]),
    "F": (.54, [(.54, 1), (0, 1), (0, 0)], [(0, .52), (.42, .52)]),
    "G": (.7, ["~", (.64, .84), (.36, 1), (.05, .74), (.03, .3), (.32, 0), (.64, .14), (.66, .42)], [(.38, .44), (.68, .44)]),
    "H": (.66, [(0, 1), (0, 0)], [(.66, 1), (.66, 0)], [(0, .52), (.66, .52)]),
    "I": (.1, [(.05, 1), (.05, 0)]),
    "J": (.5, ["~", (.48, 1), (.48, .24), (.28, 0), (.02, .16)]),
    "K": (.62, [(0, 1), (0, 0)], [(.56, 1), (.02, .42)], [(.2, .6), (.62, 0)]),
    "L": (.52, [(0, 1), (0, 0), (.52, 0)]),
    "M": (.82, [(0, 0), (.06, 1), (.41, .32), (.76, 1), (.82, 0)]),
    "N": (.66, [(0, 0), (0, 1), (.66, 0), (.66, 1)]),
    "O": (.72, ["~", (.38, 1), (.05, .76), (.04, .26), (.36, 0), (.68, .26), (.68, .74), (.4, 1), (.3, .98)]),
    "P": (.58, [(0, 0), (0, 1)], ["~", (0, 1), (.46, .96), (.56, .72), (.42, .48), (0, .46)]),
    "Q": (.74, ["~", (.38, 1), (.05, .76), (.04, .26), (.36, 0), (.68, .26), (.68, .74), (.4, 1), (.3, .98)], [(.44, .26), (.76, -.08)]),
    "R": (.62, [(0, 0), (0, 1)], ["~", (0, 1), (.46, .96), (.54, .74), (.4, .5), (0, .48)], [(.24, .48), (.62, 0)]),
    "S": (.58, ["~", (.54, .86), (.3, 1), (.04, .8), (.16, .56), (.44, .44), (.55, .2), (.28, 0), (0, .14)]),
    "T": (.66, [(0, 1), (.66, 1)], [(.33, 1), (.33, 0)]),
    "U": (.66, ["~", (0, 1), (.01, .3), (.32, 0), (.64, .3), (.66, 1)]),
    "V": (.68, [(0, 1), (.34, 0), (.68, 1)]),
    "W": (.94, [(0, 1), (.22, 0), (.47, .74), (.72, 0), (.94, 1)]),
    "X": (.62, [(0, 1), (.62, 0)], [(.62, 1), (0, 0)]),
    "Y": (.64, [(0, 1), (.32, .5), (.64, 1)], [(.32, .5), (.32, 0)]),
    "Z": (.6, [(0, 1), (.6, 1), (0, 0), (.6, 0)]),
    "0": (.6, ["~", (.32, 1), (.12, .88), (.03, .5), (.12, .12), (.3, 0), (.48, .12), (.57, .5), (.48, .88), (.3, 1.0), (.2, .96)]),
    "1": (.3, [(0, .78), (.2, 1), (.2, 0)]),
    "2": (.58, ["~", (.02, .78), (.26, 1), (.54, .78), (.42, .46), (0, 0)], [(0, 0), (.58, 0)]),
    "3": (.56, ["~", (.02, .88), (.3, 1), (.5, .76), (.2, .54)], ["~", (.2, .54), (.54, .4), (.48, .08), (.2, 0), (0, .12)]),
    "4": (.62, [(.46, 0), (.46, 1), (0, .3), (.62, .3)]),
    "5": (.56, [(.52, 1), (.08, 1), (.04, .56)], ["~", (.04, .56), (.36, .64), (.56, .34), (.36, 0), (0, .1)]),
    "6": (.58, ["~", (.5, .96), (.16, .7), (.02, .3), (.28, 0), (.56, .26), (.34, .54), (.06, .36)]),
    "7": (.56, [(0, 1), (.56, 1), (.2, 0)]),
    "8": (.58, ["~", (.3, 1), (.06, .78), (.3, .54), (.56, .26), (.28, 0), (.02, .26), (.3, .54), (.52, .78), (.3, 1)]),
    "9": (.58, ["~", (.54, .68), (.28, .46), (.03, .72), (.28, 1), (.54, .72), (.5, .3), (.3, 0)]),
    ".": (.08, [(.03, .02), (.06, .0)]), ",": (.1, [(.07, .05), (.0, -.14)]), ":": (.1, [(.04, .62), (.06, .6)], [(.04, .1), (.06, .08)]),
    "'": (.1, [(.06, 1), (.04, .8)]), "-": (.4, [(.02, .48), (.38, .48)]), "?": (.5, ["~", (.02, .8), (.26, 1), (.48, .76), (.24, .5), (.24, .28)], [(.24, .03), (.25, .0)]),
    "(": (.2, ["~", (.18, 1.08), (.02, .5), (.18, -.08)]), ")": (.2, ["~", (.02, 1.08), (.18, .5), (.02, -.08)]),
}


def curve(p: np.ndarray, n: int = 9) -> np.ndarray:
    q = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
    out = []
    for i in range(1, len(q) - 2):
        t = np.linspace(0, 1, n, endpoint=False)[:, None]
        a, b, c, d = q[i - 1:i + 3]
        out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t ** 2 + (3 * b - a - 3 * c + d) * t ** 3))
    return np.vstack(out + [p[-1:]])


class Hand:
    """Somebody's writing: how big, how thick the pen, how far it leans, how
    steady he is."""

    def __init__(self, ink: Image.Image, cap: float, pen: float, lean: float = 0.06, shaky: float = 0.03, wide: float = 1.0):
        self.d, self.cap, self.pen, self.lean, self.shaky, self.wide = ImageDraw.Draw(ink), cap * UP, pen * UP, lean, shaky, wide

    def line(self, pts, to) -> None:
        """One stroke of the pen: thick where he sets it down, thin where he lifts it."""
        q = np.array([to(p) for p in pts])
        long = np.r_[0, np.cumsum(np.hypot(*np.diff(q, axis=0).T))]
        n = max(3, int(long[-1] / 1.4))
        s = np.linspace(0, long[-1], n)
        x, y = np.interp(s, long, q[:, 0]), np.interp(s, long, q[:, 1])
        r = self.pen / 2 * np.interp(np.linspace(0, 1, n), [0, .12, .8, 1], [1.12, 1.0, .94, .7]) * RNG.uniform(.94, 1.06)
        for a, b, c in zip(x, y, r):
            self.d.ellipse([a - c, b - c, a + c, b + c], fill=255)

    def text(self, x: float, y: float, words: str) -> float:
        """y: the line he writes on. Gives back where he got to."""
        x, y = x * UP, y * UP
        c = self.cap
        drift, slope = 0.0, RNG.normal(0, 0.006)
        x0 = x
        for ch in words:
            if ch == " ":
                x += c * 0.42 * self.wide
                continue
            wide, *strokes = S[ch]
            drift = drift * 0.7 + RNG.normal(0, 0.018) * c
            k, turn = RNG.normal(1, 0.035), RNG.normal(0, 0.022)
            for st in strokes:
                soft = st[0] == "~"
                p = np.array(st[1:] if soft else st, float) + RNG.normal(0, self.shaky, (len(st) - soft, 2))
                if soft:
                    p = curve(p)
                elif len(p) > 1:
                    # (nobody draws a dead straight line)
                    p = np.vstack([curve(np.array([a, (a + b) / 2 + RNG.normal(0, 0.012, 2), b]))[:-1] for a, b in zip(p[:-1], p[1:])] + [p[-1:]])
                self.line(p, lambda v: (x + (v[0] * 0.92 * self.wide + v[1] * (self.lean + turn)) * c * k, y + drift + (x - x0) * slope - v[1] * c * k))
            x += (wide * 0.92 * self.wide + 0.24) * c
        return x / UP


def paper(w: int, h: int, col, stain: float = 0.5, torn: str = "", fold: bool = False) -> np.ndarray:
    """An empty sheet: fibres, hands, a fold down the middle; `torn`: which edges
    (t, b) were torn off instead of cut. Colours 0 to 1 and how much of it is there."""
    base = np.ones((h, w, 3)) * np.array(col) / 255
    base *= (0.955 + 0.06 * noise(RNG, h, w, 90, 2.2) + 0.03 * noise(RNG, h, w, 3, 0.5) - 0.02)[..., None]
    yy, xx = np.mgrid[0:h, 0:w]
    rim = np.minimum(np.minimum(xx, w - 1 - xx), np.minimum(yy, h - 1 - yy))
    base *= (1 - 0.13 * np.exp(-rim / 9.0) * (0.3 + noise(RNG, h, w, 60)))[..., None]
    grub = np.clip((noise(RNG, h, w, 130, 2.8) - 0.60) / 0.40, 0, 1) ** 1.6 * stain
    base *= 1 - 0.17 * grub[..., None] * np.array([0.7, 0.9, 1.25])
    if fold:
        f = h / 2 + RNG.normal(0, 2)
        base *= (1 - 0.16 * np.exp(-((yy - f) / 1.1) ** 2) + 0.05 * np.exp(-((yy - f - 3) / 1.6) ** 2))[..., None]
    there = np.ones((h, w))
    for e in torn:
        cut = 5 + 7 * noise(RNG, 1, w, 60, 1.6)[0] + 2.5 * noise(RNG, 1, w, 5, 0.8)[0]
        far = yy if e == "t" else h - 1 - yy
        there *= np.clip(far - cut[None, :] + 0.5, 0, 1)
        lip = np.clip(1 - (far - cut[None, :]) / 3.0, 0, 1)
        base = base * (1 - lip[..., None] * 0.5) + lip[..., None] * 0.5 * np.array([0.95, 0.94, 0.9])
    return np.dstack([np.clip(base, 0, 1), there])


def ink_on(sheet: np.ndarray, ink: Image.Image, col, wet: float = 0.0) -> np.ndarray:
    h, w = sheet.shape[:2]
    k = np.asarray(ink.resize((w, h), Image.LANCZOS), float) / 255
    if wet:
        k = np.maximum(k, blur(k, 1.1) * wet)
    k = k * (0.86 + 0.14 * noise(RNG, h, w, 5, 0.8))
    out = sheet.copy()
    out[..., :3] = sheet[..., :3] * (1 - k[..., None]) + sheet[..., :3] * np.array(col) / 255 * k[..., None]
    return out


def blank(w: int, h: int) -> Image.Image:
    return Image.new("L", (w * UP, h * UP))


CREAM, GREY, YELLOW, BLUE = (226, 218, 196), (205, 207, 204), (226, 196, 104), (176, 196, 206)
BLACK, NAVY, RED, LEAD = (26, 26, 30), (34, 50, 92), (150, 34, 28), (78, 78, 82)


def lines(w, h, col, hand, rows, x0, y0, step, pen_col, **more):
    s = paper(w, h, col, **more)
    im = blank(w, h)
    me = Hand(im, **hand)
    for i, r in enumerate(rows):
        me.text(x0 + RNG.normal(0, 2), y0 + i * step, r)
    return ink_on(s, im, pen_col, 0.25)


def again(s, rows, hand, at, step, col):
    """Somebody else has written under it."""
    im = blank(s.shape[1], s.shape[0])
    me = Hand(im, **hand)
    for i, r in enumerate(rows):
        me.text(at[0], at[1] + i * step, r)
    return ink_on(s, im, col)


def glove():
    s = lines(326, 236, CREAM, dict(cap=25, pen=4.6), ["LOST:", "ONE GLOVE, LEFT.", "THE RIGHT ONE", "MISSES IT."], 22, 52, 46, BLACK, torn="b")
    return s


def machine():
    s = lines(320, 300, YELLOW, dict(cap=30, pen=6.2, shaky=.025), ["DO NOT KICK", "THE MACHINE.", "IT REMEMBERS."], 24, 66, 52, BLACK)
    return again(s, ["KICK IT LOWER"], dict(cap=23, pen=3.4, lean=.2, shaky=.045), (66, 246), 40, NAVY)


def tooth():
    return lines(338, 214, GREY, dict(cap=24, pen=3.6, lean=.16, shaky=.04), ["FOUND: 1 TOOTH.", "NOT SAYING WHERE.", "ASK IN THE", "MEDBAY."], 20, 46, 42, NAVY, torn="t")


def hair():
    return lines(300, 330, BLUE, dict(cap=29, pen=5.0), ["HAIRCUTS", "IN THE BUNKS", "AFTER DINNER.", "", "STYLES: 1"], 20, 66, 52, BLACK, fold=True)


def stool():
    return lines(330, 214, CREAM, dict(cap=28, pen=5.0, lean=.02), ["THE CLEANING", "DROID IS NOT", "A FOOTSTOOL."], 26, 62, 54, RED)


def cards():
    s = lines(342, 262, GREY, dict(cap=29, pen=4.8, lean=.1), ["CARDS TONIGHT.", "BRING CREDITS."], 22, 62, 54, BLACK, torn="b")
    return again(s, ["NOT YOU, HALVES"], dict(cap=23, pen=4.4, lean=.03, shaky=.04), (30, 190), 40, RED)


def doodle():
    """A trooper standing to attention in front of the cleaning droid."""
    w, h = 300, 290
    s = paper(w, h, CREAM, torn="t")
    im = blank(w, h)
    me = Hand(im, cap=20, pen=3.0, shaky=.02)
    to = lambda v: (v[0] * UP + RNG.normal(0, 1.2), v[1] * UP + RNG.normal(0, 1.2))

    def st(*p, soft=False):
        q = np.array(p, float)
        me.line(curve(q) if soft else np.vstack([curve(np.array([a, (a + b) / 2 + RNG.normal(0, 1.0, 2), b]))[:-1] for a, b in zip(q[:-1], q[1:])] + [q[-1:]]), to)
    # him: the helmet with its fin and visor, arms and legs
    st((74, 62), (70, 84), (78, 104), (100, 108), (118, 100), (122, 78), (112, 56), (92, 50), (74, 62), soft=True)
    st((88, 48), (96, 36), (112, 42), (116, 56))
    st((84, 76), (122, 74)); st((84, 82), (122, 80)); st((104, 80), (105, 104))
    st((96, 108), (96, 118)); st((72, 122), (120, 120), (116, 176), (78, 178), (72, 122))
    st((78, 150), (117, 148))
    st((120, 122), (146, 104), (122, 84)); st((72, 124), (58, 152), (64, 180))
    st((84, 178), (80, 226), (68, 230)); st((110, 177), (114, 226), (128, 229))
    # the droid, as high as his shin
    st((190, 200), (196, 184), (262, 184), (270, 200), (272, 220), (188, 220), (190, 200))
    st((200, 196), (212, 196)); st((224, 188), (224, 218)); st((240, 188), (240, 218))
    for x in (202, 256):
        st((x - 7, 226), (x, 219), (x + 7, 226), (x, 233), (x - 7, 226), soft=True)
    st((20, 236), (284, 233))
    me.text(150, 168, "AT EASE.")
    return ink_on(s, im, LEAD)


def sign(fonts: str):
    """The printed one, in the ship's own lettering."""
    w, h = 506, 250
    s = paper(w, h, (214, 212, 200), stain=0.8)
    im = blank(w, h)
    d = ImageDraw.Draw(im)
    f = lambda px, wt=600: ImageFont.truetype(f"{fonts}/DawnCondensed-{wt}.ttf", px * UP)
    for i, r in enumerate(["DAYS SINCE THE", "LAST COMPLAINT", "ABOUT THE STEW"]):
        d.text((176 * UP, (40 + i * 50) * UP), r, font=f(50), fill=255)
    d.rectangle([22 * UP, 30 * UP, 154 * UP, 196 * UP], outline=255, width=4 * UP)
    s = ink_on(s, im, BLACK)
    red = blank(w, h)
    ImageDraw.Draw(red).rectangle([0, 214 * UP, w * UP, h * UP], fill=255)
    s = ink_on(s, red, (168, 46, 34))
    num = blank(w, h)
    Hand(num, cap=104, pen=14, shaky=.006, wide=1.25).text(50, 166, "0")
    return ink_on(s, num, RED, 0.3)


def roster():
    """Empty: NoticeBoard prints the names on it."""
    return paper(330, 440, (222, 219, 206), stain=0.7)


def main(out: str, fonts: str) -> None:
    sheets = [("glove", glove()), ("machine", machine()), ("tooth", tooth()), ("hair", hair()), ("stool", stool()), ("cards", cards()),
              ("doodle", doodle()), ("sign", sign(fonts)), ("roster", roster())]
    pic = np.zeros((H, W, 4))
    x, y, row = 8, 8, 0
    for name, s in sorted(sheets, key=lambda e: -e[1].shape[0]):
        h, w = s.shape[:2]
        if x + w + 8 > W:
            x, y, row = 8, y + row + 8, 0
        # (its own colour a little past its edge, so no dark rim comes in with the mipmaps)
        pic[y - 4:y + h + 4, x - 4:x + w + 4, :3] = np.pad(s[..., :3], ((4, 4), (4, 4), (0, 0)), "edge")
        pic[y:y + h, x:x + w, 3] = s[..., 3]
        print(f'\t"{name}": Rect2({x}, {y}, {w}, {h}),')
        x += w + 12
        row = max(row, h)
    Image.fromarray((np.clip(pic, 0, 1) * 255).astype(np.uint8), "RGBA").save(out, "PNG", optimize=True)


main(sys.argv[1], sys.argv[2])
