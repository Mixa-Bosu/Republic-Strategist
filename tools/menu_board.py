#!/usr/bin/env python3
"""Draws assets/ship/menu_board.jpg and its normal map: the mess hall's letter
board, black grooved rubber with letters pushed into it by hand.

    python3 tools/menu_board.py assets/ship assets/fonts
"""
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from worn import noise, blur, scratches

W, H, UP = 2048, 384, 3
PITCH = 12.0                    # pixels from groove to groove
ROWS = [("TODAY", "RATION STEW", 116), ("TOMORROW", "RATION STEW", 268)]
CAP = 74
AMBER, CREAM = (236, 160, 62), (232, 224, 204)
RNG = np.random.default_rng(12)


def letter(font, c: str, turn: float) -> Image.Image:
    box = font.getbbox(c)
    im = Image.new("L", (box[2] + 40, box[3] + 40))
    ImageDraw.Draw(im).text((20, 20), c, font=font, fill=255)
    return im.rotate(turn, Image.BICUBIC, center=(20 + box[2] / 2, 20 + box[3]))


def main(out: str, fonts: str) -> None:
    path = f"{fonts}/DawnCondensed-600.ttf"
    f = ImageFont.truetype(path, 400)
    f = ImageFont.truetype(path, int(400 * CAP * UP / (f.getbbox("H")[3] - f.getbbox("H")[1])))
    top = f.getbbox("H")[1]
    a = Image.new("L", (W * UP, H * UP))
    tint = np.zeros((H, W, 3))
    for left, right, y in ROWS:
        for text, x, col in ((left, 96, AMBER), (right, 1010, CREAM)):
            x = x * UP
            x0 = x
            for i, c in enumerate(text):
                if c == " ":
                    x += 0.30 * CAP * UP
                    continue
                turn = RNG.normal(0, 0.55)
                drop = RNG.normal(0, 0.8) * UP
                if (text, y, i) == ("RATION STEW", 268, 8):      # one has slipped out of its groove on one side
                    turn, drop = -6.5, 5.0 * UP
                im = letter(f, c, turn)
                a.paste(255, (int(x) - 20, int(y * UP - CAP * UP / 2 - top + drop) - 20), im)
                x += f.getlength(c) + (0.085 * CAP + RNG.normal(0, 0.9)) * UP
            tint[max(0, y - CAP):y + CAP, x0 // UP - 20:int(x) // UP + 20] = np.array(col) / 255
    m = np.asarray(a.resize((W, H), Image.LANCZOS), float) / 255
    yy = np.arange(H)[:, None] * np.ones(W)
    phase = (yy % PITCH) / PITCH
    groove = np.clip(np.abs(phase - 0.5) * 2 * 3.2 - 0.2, 0, 1)            # 0 in a groove, 1 on a rib
    dust = noise(RNG, H, W, 420, 2.2)
    fine = noise(RNG, H, W, 7, 1.0)
    rubber = 0.050 + 0.050 * groove + 0.022 * dust * (0.6 + 0.4 * (1 - groove)) + 0.010 * fine
    # holes and rubbed places where other letters have been
    rubber += 0.030 * blur(scratches(RNG, H, W, 50, 60, 0.0, 0.15), 1.5)
    shade = np.roll(np.roll(blur(m, 4.0), 5, axis=0), 2, axis=1)
    rubber *= 1 - 0.75 * np.clip(shade * 1.3, 0, 1)
    edge = np.clip(blur(1 - m, 2.4) * 2.0, 0, 1)
    held = (1 - 0.22 * edge) * (0.86 + 0.14 * noise(RNG, H, W, 90, 2.0)) * (1 - 0.35 * scratches(RNG, H, W, 60, 40, 0.3, 0.6))
    rgb = rubber[..., None] * np.array([1.0, 0.98, 0.94]) * (1 - m[..., None]) + (tint * held[..., None]) * m[..., None]
    Image.fromarray((np.clip(rgb, 0, 1) * 255 + 0.5).astype(np.uint8)).save(f"{out}/menu_board.jpg", quality=92)
    soft = blur(m, 1.6)
    high = groove * 2.2 * (1 - m) + soft * 7.0 + fine * 0.25
    gx = (np.roll(high, -1, axis=1) - np.roll(high, 1, axis=1)) / 2
    gy = (np.roll(high, -1, axis=0) - np.roll(high, 1, axis=0)) / 2
    n = np.dstack([-gx, gy, np.full_like(high, 2.2)])
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    Image.fromarray(((n * 0.5 + 0.5) * 255 + 0.5).astype(np.uint8)).save(f"{out}/menu_board_n.jpg", quality=92)


main(*sys.argv[1:])
