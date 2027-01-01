#!/usr/bin/env python3
"""Draws assets/ship/signs.png: every word that stands on a sign aboard, once,
and the figures one by one.

    python3 tools/ship_signs.py assets/ship/signs.png assets/fonts

Red: the letters. Green: how the light behind them spreads round them. Blue:
where paint in that shape has held. Prints SignKit.WORDS, the part of the sheet
each one has (its room for the light round it with it).
"""
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from worn import noise, blur, scratches, chipped

CAP, BIG, WIDE = 72, 5, 2048          # how high a capital is, in pixels
ROOM = 33                             # ...and how much is left round a word
WORDS = ["FLIGHT CONTROL", "SQUAD MANAGEMENT", "REGIMENT CHANNELS", "ARMOURY", "BUNKS", "MEDBAY", "MESS HALL", "FIGHTERS", "LIFT",
         "REACTOR", "RANGE", "BRIG", "INTERVIEW"] + [f"CELL {n}" for n in range(1, 16)] + ["CELLS 8-15"] + list("0123456789") + \
        ["HANGAR", "HANGAR 2", "DECK 6  AFT", "DECK 9", "ESCAPE PODS", "BULKHEAD 7", "POD", "POD 1", "POD 2", "POD 3",
         "COLD STORE 9", "COLD STORE NINE", "COLD STORE", "LOADING", "OFFICE", "ROOF", "9-C", "BLOCK", "MEMORIAL"]
RNG = np.random.default_rng(31)


def word(text: str, fonts: str) -> np.ndarray:
    f = ImageFont.truetype(f"{fonts}/DawnCondensed-600.ttf", 400)
    k = CAP * BIG / (f.getbbox("H")[3] - f.getbbox("H")[1])
    f = ImageFont.truetype(f"{fonts}/DawnCondensed-600.ttf", int(400 * k))
    gap = CAP * BIG * 0.07
    long = sum(f.getlength(c) + gap for c in text) - gap
    w, h = int(long / BIG) + ROOM * 2, CAP + ROOM * 2
    im = Image.new("L", (w * BIG, h * BIG))
    d = ImageDraw.Draw(im)
    x, y = ROOM * BIG, ROOM * BIG - f.getbbox("H")[1]
    for i, c in enumerate(text):
        d.text((x, y), c, font=f, fill=255)
        x += f.getlength(c) + gap
    return np.asarray(im.resize((w, h), Image.LANCZOS), float) / 255


def main(out: str, fonts: str) -> None:
    x = y = high = 0
    put = []
    for text in WORDS:
        a = word(text, fonts)
        if x + a.shape[1] > WIDE:
            x, y = 0, y + a.shape[0]
        put.append((text, a, x, y))
        x += a.shape[1]
        high = max(high, y + a.shape[0])
    high = -(-high // 128) * 128
    sheet = np.zeros((high, WIDE, 3))
    for text, a, x, y in put:
        h, w = a.shape
        edge = np.clip(blur(1 - a, 2.3) * 2.2, 0, 1) * a
        held = 1 - chipped(RNG, edge, 0.30)
        held *= 1 - 0.8 * scratches(RNG, h, w, 26, 90, 0.1, 0.4)
        held *= 0.80 + 0.20 * noise(RNG, h, w, 60, 2.0)
        spread = 0.62 * blur(a, 3.8) + 0.55 * blur(a, 11.0)
        sheet[y:y + h, x:x + w] = np.dstack([a, np.clip(spread, 0, 1), held])
        print(f'\t"{text}": Rect2({x}, {y}, {w}, {h}),')
    sheet[..., 2] = np.round(sheet[..., 2] * 20) / 20          # (its grain is most of the file)
    Image.fromarray((np.clip(sheet, 0, 1) * 255 + 0.5).astype(np.uint8)).save(out, optimize=True)
    print(f"# {WIDE} x {high}")


main(*sys.argv[1:])
