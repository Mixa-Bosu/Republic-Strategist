#!/usr/bin/env python3
"""Paints assets/ship/hangar_mark.png: what stands on the hangar's back wall in
old paint, the Republic's cog and, beside it, the ship's name and the hangar's
number. All of it is worn the same way: flaked along its edges and the bends of
the wall, knocked, scratched, and the dirt off the ledges washed down over paint
and wall alike.

    python3 tools/hangar_mark.py assets/ship/hangar_mark.png assets/fonts

144 pixels a metre. HangarBay.MARK_PARTS says where on it the two pictures are,
BENDS are the heights (over their middle, in metres) where the wall changes
depth: HangarBay.MARK_WALL has the same ones.
"""
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from worn import noise, blur, scratches, runs, chipped

PX, H, BIG = 144, 820, 3
MARK, WORDS = 820, 1224             # how wide each of the two is
BENDS = [-1.6, -1.46, 1.9, 2.2]
RED, WHITE = ((70, 10, 9), (96, 19, 15)), ((158, 163, 166), (200, 203, 200))
DIRT = np.array((20, 20, 21), float)
RNG = np.random.default_rng(12)


def cog(r: float) -> np.ndarray:
    """The same mark as CityView.emblem: a ring with eight spokes and teeth."""
    s = MARK * BIG
    im = Image.new("L", (s, s))
    d = ImageDraw.Draw(im)
    px = PX * BIG * r

    def at(x, y):
        return (s / 2 + x * px, s / 2 - y * px)

    def disc(q, v):
        d.ellipse([*at(-q, q), *at(q, -q)], fill=v)

    disc(0.96, 255)
    disc(0.80, 0)
    for i in range(8):
        a = np.pi * i / 4
        u, v = np.array([np.cos(a), np.sin(a)]), np.array([-np.sin(a), np.cos(a)])
        for r0, r1, w0, w1 in ((0.17, 0.82, 0.035, 0.15), (0.95, 1.06, 0.12, 0.09)):
            d.polygon([at(*(u * r0 - v * w0)), at(*(u * r1 - v * w1)), at(*(u * r1 + v * w1)), at(*(u * r0 + v * w0))], fill=255)
    disc(0.17, 255)
    return np.asarray(im.resize((MARK, H), Image.LANCZOS), float) / 255


def words(fonts: str) -> np.ndarray:
    """Cut out of a stencil, so its letters have their bridges."""
    im = Image.new("L", (WORDS * BIG, H * BIG))
    d = ImageDraw.Draw(im)
    for text, high, up, wide in (("MIXOO-1", 1.75, 0.80, 7.7), ("HANGAR 1", 0.80, -0.86, 4.9)):
        f = ImageFont.truetype(f"{fonts}/Oswald.ttf", 600)
        f.set_variation_by_axes([600])
        k = high * PX * BIG / (f.getbbox("H")[3] - f.getbbox("H")[1])
        f = ImageFont.truetype(f"{fonts}/Oswald.ttf", int(600 * k))
        f.set_variation_by_axes([600])
        long = sum(f.getlength(c) for c in text)
        gap = (wide * PX * BIG - long) / (len(text) - 1)
        x, mid = (WORDS / 2 - wide * PX / 2) * BIG, (H / 2 - up * PX) * BIG
        for c in text:
            b = f.getbbox(c)
            w = f.getlength(c)
            d.text((x, mid - (f.getbbox("H")[1] + f.getbbox("H")[3]) / 2), c, font=f, fill=255)
            if c in "OGAR0":
                q = high * PX * BIG * 0.032
                d.rectangle([x + w / 2 - q, mid - high * PX * BIG, x + w / 2 + q, mid + high * PX * BIG], fill=0) if c in "O0" else \
                    d.rectangle([x, mid + high * PX * BIG * 0.06 - q, x + w * (0.42 if c == "G" else 1.0), mid + high * PX * BIG * 0.06 + q], fill=0)
            x += w + gap
    return np.asarray(im.resize((WORDS, H), Image.LANCZOS), float) / 255


def main(out: str, fonts: str) -> None:
    w = MARK + 4 + WORDS
    shape = np.zeros((H, w))
    shape[:, :MARK] = cog(2.6)
    shape[:, MARK + 4:] = words(fonts)
    red = np.zeros((H, w))
    red[:, :MARK + 2] = 1
    up = (H / 2 - np.arange(H) - 0.5) / PX
    bend = np.max([np.exp(-((up - b) / 0.05) ** 2) for b in BENDS], axis=0)[:, None] * np.ones((1, w))
    edge = np.clip(1.25 - blur(shape, 5) * 1.25, 0, 1)
    # Where the paint has gone: flakes along its edges and the bends, scratches
    # through it, and all over as thin as it was rolled on.
    chips = chipped(RNG, np.maximum(edge, bend * 0.8), 0.17 + 0.05 * (1 - red), 70)
    crumbs = chipped(RNG, edge * 0.6, 0.02, 40)
    scr = scratches(RNG, H, w, 420, 90) * (noise(RNG, H, w, 120) > 0.5)
    thin = np.clip((noise(RNG, H, w, 9, 1.0) - 0.90) / 0.1, 0, 1) * noise(RNG, H, w, 200)
    paint = shape * (1 - np.maximum(chips, crumbs)) * (1 - 0.75 * scr) * (1 - 0.6 * thin) * 0.97
    # Its colour: faded in clouds, dull where hands of dust lie on it.
    fade = noise(RNG, H, w, 260, 2.6)[..., None]
    fine = (0.96 + 0.08 * noise(RNG, H, w, 4, 0.6))[..., None]
    col = np.where(red[..., None] > 0.5, *[np.array(RED[0]) + (np.array(RED[1]) - np.array(RED[0])) * fade,
                                           np.array(WHITE[0]) + (np.array(WHITE[1]) - np.array(WHITE[0])) * fade]) * fine
    # The dirt: washed off the wall's ledges and out from under the paint's own
    # lower edges, down past the end of it.
    ledges = np.zeros((H, w))
    for b, k in ((1.9, 1.0), (-1.5, 0.8)):
        y = int(H / 2 - b * PX)
        ledges[y - 2:y + 1] = k * (noise(RNG, 1, w, 60, 1.6) > 0.35)
    near = blur(np.clip(blur(shape, 14) * 3, 0, 1), 30)     # (none out where there's nothing painted)
    long = runs(RNG, ledges, 230, 330, 2.0) * near
    short = runs(RNG, (paint > 0.5) * 1.0, 420, 120, 1.5)
    film = blur(paint, 10) * noise(RNG, H, w, 150, 2.2) ** 2 * 0.3
    dirt = np.clip(np.maximum(long * 0.7, short * 0.55) * (0.6 + 0.6 * noise(RNG, H, w, 130)) + film, 0, 0.85)
    dirt *= np.clip(np.minimum(np.arange(H), H - 1 - np.arange(H)) / 40, 0, 1)[:, None]
    # One over the other, in one picture.
    alpha = dirt + paint * (1 - dirt)
    rgb = (DIRT * dirt[..., None] + col * (paint * (1 - dirt))[..., None]) / np.maximum(alpha, 0.004)[..., None]
    pic = np.dstack([np.clip(rgb, 0, 255), alpha * 255]).astype(np.uint8)
    Image.fromarray(pic, "RGBA").save(out, "PNG", optimize=True)


main(sys.argv[1], sys.argv[2])
