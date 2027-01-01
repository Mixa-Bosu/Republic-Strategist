#!/usr/bin/env python3
"""Paints assets/ship/company_mark.png: Dawnbreaker Company's mark on the mess
hall's wall, a sun coming up over a horizon, rolled on through a stencil and
worn by everybody who leans on it.

    python3 tools/company_mark.py assets/ship/company_mark.png assets/fonts

560 pixels a metre (NoticeBoard.MARK).
"""
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from worn import noise, blur, scratches, runs, chipped

PX, W, H, BIG = 560, 1064, 896, 3
MID = (W / 2, 372)                  # the middle of the ring
GOLD, SLATE = ((168, 118, 30), (196, 146, 48)), ((44, 62, 84), (62, 82, 106))
DIRT = np.array((34, 29, 22), float)
RNG = np.random.default_rng(41)


def drawn(f) -> np.ndarray:
    im = Image.new("L", (W * BIG, H * BIG))
    f(ImageDraw.Draw(im), lambda x, y: ((MID[0] + x * PX) * BIG, (MID[1] - y * PX) * BIG))
    return np.asarray(im.resize((W, H), Image.LANCZOS), float) / 255


def sun(d, at) -> None:
    low = -0.10                     # the horizon
    r = 0.235
    d.pieslice([*at(-r, low + r), *at(r, low - r)], 180, 360, fill=255)
    # nine rays, each wider the further out
    for i in range(9):
        a = np.pi * (i + 0.5) / 9
        u, v = np.array([np.cos(a), np.sin(a)]), np.array([-np.sin(a), np.cos(a)])
        o = np.array([0, low])
        # out to just short of the ring, every other one shorter
        far = (-(u @ o) + np.sqrt((u @ o) ** 2 + 0.492 ** 2 - o @ o)) * (1.0 if i % 2 == 0 else 0.86)
        d.polygon([at(*(o + u * 0.285 - v * 0.018)), at(*(o + u * far - v * far * 0.105)), at(*(o + u * far + v * far * 0.105)), at(*(o + u * 0.285 + v * 0.018))], fill=255)


def ground(d, at) -> None:
    def disc(q, c):
        d.ellipse([*at(-q, q), *at(q, -q)], fill=c)
    disc(0.620, 255)
    disc(0.545, 0)
    # the horizon: three bars, each shorter than the one over it, cut to the ring
    for y, h, w in ((-0.165, 0.052, 0.485), (-0.262, 0.046, 0.40), (-0.350, 0.040, 0.285)):
        d.rectangle([*at(-w, y + h / 2), *at(w, y - h / 2)], fill=255)
    # where the stencil held together
    for a in (np.pi / 2, -np.pi / 2, 0, np.pi):
        c, s = np.cos(a), np.sin(a)
        q = [(c * 0.5 - s * 0.012, s * 0.5 + c * 0.012), (c * 0.66 - s * 0.012, s * 0.66 + c * 0.012), (c * 0.66 + s * 0.012, s * 0.66 - c * 0.012), (c * 0.5 + s * 0.012, s * 0.5 - c * 0.012)]
        d.polygon([at(*p) for p in q], fill=0)


def word(fonts: str) -> np.ndarray:
    im = Image.new("L", (W * BIG, H * BIG))
    d = ImageDraw.Draw(im)
    text, cap, wide = "DAWNBREAKER", 0.165, 1.36
    f = ImageFont.truetype(f"{fonts}/Oswald.ttf", 600)
    f.set_variation_by_axes([700])
    k = cap * PX * BIG / (f.getbbox("H")[3] - f.getbbox("H")[1])
    f = ImageFont.truetype(f"{fonts}/Oswald.ttf", int(600 * k))
    f.set_variation_by_axes([700])
    gap = (wide * PX * BIG - sum(f.getlength(c) for c in text)) / (len(text) - 1)
    x, mid = (W / 2 - wide * PX / 2) * BIG, 806 * BIG
    half, q = cap * PX * BIG / 2, cap * PX * BIG * 0.035
    for c in text:
        w = f.getlength(c)
        d.text((x, mid - (f.getbbox("H")[1] + f.getbbox("H")[3]) / 2), c, font=f, fill=255)
        # its bridges
        if c in "DO":
            d.rectangle([x + w * 0.52 - q, mid - half * 1.3, x + w * 0.52 + q, mid + half * 1.3], fill=0)
        elif c in "AR":
            d.rectangle([x + w * 0.5 - q, mid - half * 1.3, x + w * 0.5 + q, mid + half * 0.25], fill=0)
        elif c == "B":
            d.rectangle([x + w * 0.52 - q, mid - half * 1.3, x + w * 0.52 + q, mid + half * 1.3], fill=0)
        x += w + gap
    return np.asarray(im.resize((W, H), Image.LANCZOS), float) / 255


def main(out: str, fonts: str) -> None:
    gold = drawn(sun)
    slate = np.maximum(drawn(ground), word(fonts))
    gold *= 1 - slate
    shape = np.maximum(gold, slate)
    edge = np.clip(1.25 - blur(shape, 4) * 1.25, 0, 1)
    yy = np.arange(H)[:, None] * np.ones((1, W))
    # Men lean on it low down, and a bench has been backed into it.
    low = np.clip((yy / H - 0.45) / 0.5, 0, 1)
    chips = chipped(RNG, edge, 0.13 + 0.07 * low, 60)
    crumbs = chipped(RNG, edge * 0.6, 0.02, 34)
    scr = scratches(RNG, H, W, 260, 90) * (noise(RNG, H, W, 120) > 0.5)
    thin = np.clip((noise(RNG, H, W, 8, 1.0) - 0.88) / 0.12, 0, 1) * noise(RNG, H, W, 180)
    rubbed = np.clip((noise(RNG, H, W, 210, 2.4) - 0.62) / 0.38, 0, 1) * low * 0.55
    # A little of it crept under the stencil, a dusting went past its edge.
    over = np.clip(blur(shape, 7) * 1.1 - shape, 0, 1) * (noise(RNG, H, W, 3, 0.4) > 0.72) * noise(RNG, H, W, 70) * 0.5
    paint = np.maximum(shape * (1 - np.maximum(chips, crumbs)) * (1 - 0.7 * scr) * (1 - 0.55 * thin) * (1 - rubbed), over) * 0.96
    fade = noise(RNG, H, W, 230, 2.6)[..., None]
    fine = (0.95 + 0.10 * noise(RNG, H, W, 4, 0.6))[..., None]
    near_gold = (blur(gold, 9) > blur(slate, 9))[..., None]
    col = np.where(near_gold, *[np.array(c[0]) + (np.array(c[1]) - np.array(c[0])) * fade for c in (GOLD, SLATE)]) * fine
    drips = runs(RNG, (paint > 0.5) * 1.0, 130, 80, 1.3)
    dirt = np.clip(drips * 0.42 * (0.5 + 0.6 * noise(RNG, H, W, 130)) + blur(paint, 8) * noise(RNG, H, W, 130, 2.2) ** 2 * 0.25, 0, 0.8)
    dirt *= np.clip(np.minimum(np.arange(H), H - 1 - np.arange(H)) / 30, 0, 1)[:, None]
    alpha = dirt + paint * (1 - dirt)
    rgb = (DIRT * dirt[..., None] + col * (paint * (1 - dirt))[..., None]) / np.maximum(alpha, 0.004)[..., None]
    Image.fromarray(np.dstack([np.clip(rgb, 0, 255), alpha * 255]).astype(np.uint8), "RGBA").save(out, "PNG", optimize=True)


main(sys.argv[1], sys.argv[2])
