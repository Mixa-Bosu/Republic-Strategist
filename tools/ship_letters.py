#!/usr/bin/env python3
"""Draws assets/ship/letters.png: the made-up letters on the ship's screens.

    python3 tools/ship_letters.py assets/ship/letters.png

40 letters of our own on an 8 x 5 sheet, white on black, drawn as strokes on a
small grid (x 0..4, y 0..6, y down). The screens' shaders pick one by number.
"""
import sys
from PIL import Image, ImageDraw

CELL, BIG = 64, 8
LETTERS = """
0,0 4,0 4,6 | 0,3 2,3
0,0 0,6 4,6 4,3
0,0 4,0 | 2,0 2,6 | 0,6 2,6
0,6 0,0 4,6 4,0
0,0 4,0 2,3 4,6 0,6
0,0 0,4 2,6 4,4 4,0
4,0 0,0 0,3 4,3 | 0,6 4,6
0,2 2,0 4,2 4,6 | 0,2 0,6
0,0 4,6 | 4,0 2,3
0,0 0,6 | 1.4,0 4,3 1.4,6
4,0 0,0 0,6 4,6 | 2,3 4,3
0,0 4,0 4,3 0,3 0,6
2,0 2,6 | 0,3 4,3
0,6 0,2 2,0 4,0
0,0 4,0 4,6 0,6
0,0 2,3 4,0 | 2,3 2,6
0,3 4,3 | 4,0 4,6 | 0,0 0,3
0,6 4,6 4,2 2,0 0,2
0,0 0,3 4,3 4,6
4,0 1,0 0,1 0,5 1,6 4,6
0,0 4,0 0,6 4,6
0,6 2,0 4,6
0,0 0,6 4,3 0,0
0,0 4,0 | 0,3 4,3 | 0,6 4,6
0,0 0,6 | 4,0 4,6 | 0,3 4,3
2,0 0,3 2,6 4,3 2,0
4,0 4,6 0,6 | 0,0 2.4,0
0,0 0,6 4,6 | 0,3 3,3
0,1 4,1 | 1,6 1,1 | 3,1 3,6
0,0 4,0 4,2 2,3 2,6
4,6 4,0 0,3 4,3
0,6 0,0 4,0 4,6 2,4
0,0 2,2 4,0 4,6
1,0 0,2 0,6 4,6 4,2 3,0
0,0 4,0 | 4,3 0,3 0,6 4,6
0,3 2,0 4,3 | 2,0 2,6
0,0 0,4 4,4 | 3,2 3,6
4,0 0,0 2,3 0,6 4,6
0,0 4,0 4,6 0,6 0,3
0,6 0,0 2,3 4,0 4,6
""".strip().splitlines()


def main(out: str) -> None:
    n = CELL * BIG
    sheet = Image.new("L", (CELL * 8, CELL * 5))
    for i, line in enumerate(LETTERS):
        im = Image.new("L", (n, n))
        d = ImageDraw.Draw(im)
        w = n * 0.085
        for stroke in line.split("|"):
            pts = [tuple(float(v) for v in p.split(",")) for p in stroke.split()]
            pts = [(n * (0.24 + 0.52 * x / 4.0), n * (0.17 + 0.66 * y / 6.0)) for x, y in pts]
            d.line(pts, fill=255, width=int(w))
            for x, y in pts:   # squared ends, like stencilled type
                d.rectangle((x - w / 2, y - w / 2, x + w / 2, y + w / 2), fill=255)
        sheet.paste(im.resize((CELL, CELL), Image.LANCZOS), (i % 8 * CELL, i // 8 * CELL))
    sheet.save(out)


if __name__ == "__main__":
    main(sys.argv[1])
