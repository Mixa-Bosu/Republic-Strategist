"""Draws the ground-battle ability icons in the style of the hub's top bar icons
(flat, thick strokes, chamfered shapes, orange / blue / gold).

    python3 tools/battle_icons.py [out_dir]     (default assets/ui/icons/battle)

Each icon is drawn at 512 px and scaled down to 128 px. The bar greys them out
itself when an ability can't be used, so only the full-colour version is saved.
"""
import math, os, sys
from PIL import Image, ImageDraw

S = 512
OUT = 128
OR = (240, 138, 36, 255)
BL = (79, 154, 232, 255)
GO = (233, 184, 36, 255)
TX = (226, 232, 240, 255)
DK = (10, 20, 36, 255)
CLEAR = (0, 0, 0, 0)


def W(v):
    """256-unit design space -> drawing pixels."""
    return v * S / 256.0


def P(pts):
    return [(W(x), W(y)) for x, y in pts]


def canvas():
    im = Image.new("RGBA", (S, S), CLEAR)
    return im, ImageDraw.Draw(im)


def ngon(r, cx, cy, n, rot=0.0):
    return [(cx + r * math.cos(rot + k * 2 * math.pi / n), cy + r * math.sin(rot + k * 2 * math.pi / n)) for k in range(n)]


def cham(x0, y0, x1, y1, c):
    return [(x0 + c, y0), (x1 - c, y0), (x1, y0 + c), (x1, y1 - c), (x1 - c, y1), (x0 + c, y1), (x0, y1 - c), (x0, y0 + c)]


def outline(d, pts, col, w):
    """A closed outline with mitred corners: the polygon is drawn as a fat
    band (outer polygon minus the inner one), so corners stay sharp."""
    d.polygon(P(pts), outline=col, width=int(W(w)))


def bar(d, a, b, col, w):
    """A straight bar with square ends."""
    (x0, y0), (x1, y1) = a, b
    dx, dy = x1 - x0, y1 - y0
    n = math.hypot(dx, dy) or 1.0
    nx, ny = -dy / n * w / 2, dx / n * w / 2
    d.polygon(P([(x0 + nx, y0 + ny), (x1 + nx, y1 + ny), (x1 - nx, y1 - ny), (x0 - nx, y0 - ny)]), fill=col)


def chevron(d, cx, cy, half, h, col, w, up=True):
    """An inverted-V chevron (like the perk nodes) with a flat, even width."""
    s = -1 if up else 1
    tip = (cx, cy + s * h / 2)
    l = (cx - half, cy - s * h / 2)
    r = (cx + half, cy - s * h / 2)
    # Outer and inner edges, offset straight down/up by w.
    d.polygon(P([l, tip, r, (r[0], r[1] - s * w), tip[:1] + (tip[1] - s * w,), (l[0], l[1] - s * w)]), fill=col)


def chevron_r(d, cx, cy, h, depth, col, w):
    """A chevron pointing right (>)."""
    top = (cx - depth / 2, cy - h / 2)
    tip = (cx + depth / 2, cy)
    bot = (cx - depth / 2, cy + h / 2)
    d.polygon(P([top, tip, bot, (bot[0] - w, bot[1]), (tip[0] - w, tip[1]), (top[0] - w, top[1])]), fill=col)


def diamond(r, cx, cy):
    return [(cx, cy - r), (cx + r, cy), (cx, cy + r), (cx - r, cy)]


# ---------------------------------------------------------------- the icons

def shoot():
    im, d = canvas()
    outline(d, ngon(92, 128, 128, 8, math.pi / 8), BL, 20)
    for a in range(4):
        ang = a * math.pi / 2
        c, s = math.cos(ang), math.sin(ang)
        bar(d, (128 + c * 52, 128 + s * 52), (128 + c * 124, 128 + s * 124), OR, 22)
    d.polygon(P(diamond(20, 128, 128)), fill=OR)
    return im


def overwatch():
    im, d = canvas()
    eye = [(10, 128), (70, 70), (186, 70), (246, 128), (186, 186), (70, 186)]
    d.polygon(P(eye), fill=DK)
    outline(d, eye, BL, 20)
    d.polygon(P(ngon(46, 128, 128, 6, math.pi / 6)), fill=OR)
    d.polygon(P(diamond(17, 128, 128)), fill=DK)
    return im


def interact():
    im, d = canvas()
    # A gauntlet pressing a key: index finger up, the rest folded into the fist.
    d.polygon(P(cham(98, 24, 136, 140, 10)), fill=OR)                  # index finger
    d.polygon(P(cham(132, 96, 210, 150, 10)), fill=OR)                 # folded fingers
    d.polygon(P([(98, 124), (60, 96), (46, 116), (90, 166)]), fill=OR)  # thumb
    d.polygon(P(cham(88, 124, 210, 206, 16)), fill=OR)                 # back of the hand
    for x in (150, 176):                                                # knuckle gaps
        bar(d, (x, 100), (x, 140), DK, 6)
    d.polygon(P(cham(84, 206, 214, 242, 6)), fill=BL)                  # cuff
    return im


def grenade():
    im, d = canvas()
    body = ngon(90, 128, 142, 8, math.pi / 8)
    d.polygon(P(body), fill=DK)
    d.polygon(P(cham(104, 28, 152, 60, 6)), fill=GO)                   # the arming cap
    # The band round the middle, clipped to the body.
    band = Image.new("L", (S, S), 0)
    ImageDraw.Draw(band).polygon(P(body), fill=255)
    strip = Image.new("RGBA", (S, S), CLEAR)
    ImageDraw.Draw(strip).rectangle([0, W(124), S, W(160)], fill=BL)
    im.paste(strip, (0, 0), Image.composite(band, Image.new("L", (S, S), 0), strip.split()[3]))
    d = ImageDraw.Draw(im)
    for x in (92, 128, 164):                                            # lights on the band
        d.polygon(P(diamond(9, x, 142)), fill=GO)
    outline(d, body, OR, 20)
    return im


def medkit():
    im, d = canvas()
    outline(d, [(96, 36), (160, 36), (160, 64), (96, 64)], BL, 14)     # handle
    case = cham(24, 60, 232, 222, 20)
    d.polygon(P(case), fill=DK)
    outline(d, case, BL, 20)
    d.polygon(P([(110, 90), (146, 90), (146, 124), (180, 124), (180, 158), (146, 158), (146, 192), (110, 192),
                 (110, 158), (76, 158), (76, 124), (110, 124)]), fill=OR)
    return im


def mark():
    im, d = canvas()
    a, b, L, w = 28, 228, 64, 20
    for (x, y, sx, sy) in [(a, a, 1, 1), (b, a, -1, 1), (a, b, 1, -1), (b, b, -1, -1)]:
        d.polygon(P([(x, y), (x + sx * L, y), (x + sx * L, y + sy * w), (x + sx * w, y + sy * w),
                     (x + sx * w, y + sy * L), (x, y + sy * L)]), fill=BL)
    outline(d, diamond(58, 128, 128), OR, 18)
    d.polygon(P(diamond(20, 128, 128)), fill=OR)
    return im


def pistol():
    im, d = canvas()
    d.polygon(P([(26, 74), (196, 74), (196, 122), (132, 122), (120, 210), (70, 210), (80, 122), (26, 122)]), fill=OR)
    d.polygon(P(cham(196, 86, 240, 110, 4)), fill=BL)                  # barrel
    bar(d, (44, 98), (178, 98), DK, 8)                                  # a line down the body
    d.polygon(P([(132, 122), (160, 122), (160, 150), (126, 150)]), fill=BL)  # trigger guard
    return im


def rally():
    im, d = canvas()
    chevron(d, 128, 74, 96, 60, GO, 26)
    chevron(d, 128, 136, 96, 60, OR, 26)
    chevron(d, 128, 198, 96, 60, OR, 26)
    return im


def stun():
    im, d = canvas()
    d.polygon(P([(150, 14), (62, 140), (120, 140), (100, 242), (196, 104), (138, 104), (170, 14)]), fill=OR)
    for (a, b) in [((34, 60), (66, 82)), ((26, 104), (56, 108)), ((222, 152), (190, 172)), ((230, 196), (200, 196))]:
        bar(d, a, b, BL, 16)
    return im


def shield():
    im, d = canvas()
    sh = [(40, 24), (216, 24), (216, 148), (128, 236), (40, 148)]
    d.polygon(P(sh), fill=DK)
    outline(d, sh, BL, 20)
    d.polygon(P(cham(78, 56, 178, 84, 6)), fill=OR)                    # the viewport
    d.polygon(P([(78, 110), (178, 110), (178, 150), (128, 200), (78, 150)]), fill=OR)  # the crest
    return im


def sprint():
    im, d = canvas()
    chevron_r(d, 112, 128, 168, 80, OR, 34)
    chevron_r(d, 196, 128, 168, 80, OR, 34)
    for y, x0 in [(86, 14), (128, 4), (170, 14)]:
        bar(d, (x0, y), (x0 + 46, y), BL, 14)
    return im


def strafe():
    im, d = canvas()
    d.polygon(P([(244, 112), (100, 36), (128, 112)]), fill=OR)         # top wing
    d.polygon(P([(244, 112), (128, 112), (100, 188)]), fill=OR)        # bottom wing
    for x0, x1, y in [(10, 86, 86), (24, 98, 112), (10, 86, 138)]:
        bar(d, (x0, y), (x1, y), BL, 14)
    for x in (60, 112, 164, 216):                                       # the run's hits on the ground
        d.polygon(P(cham(x - 16, 214, x + 16, 238, 6)), fill=GO)
    return im


def force():
    im, d = canvas()
    d.polygon(P(cham(20, 96, 72, 160, 12)), fill=OR)                   # the open palm
    for k, r in enumerate((70, 116, 162)):
        pts_o = [(40 + r * math.cos(a), 128 + r * math.sin(a)) for a in [x * 0.07 for x in range(-11, 12)]]
        pts_i = [(40 + (r - 22) * math.cos(a), 128 + (r - 22) * math.sin(a)) for a in [x * 0.07 for x in range(11, -12, -1)]]
        d.polygon(P(pts_o + pts_i), fill=BL if k < 2 else OR)
    return im


def saber():
    im, d = canvas()
    bar(d, (60, 196), (228, 28), (150, 205, 255, 255), 30)              # the blade
    bar(d, (66, 190), (222, 34), (235, 248, 255, 255), 12)              # its white core
    bar(d, (24, 232), (74, 182), TX, 34)                                # the hilt
    bar(d, (70, 186), (82, 174), OR, 44)                                # the emitter guard
    for t in (0.3, 0.6):
        x, y = 24 + (74 - 24) * t, 232 + (182 - 232) * t
        bar(d, (x - 6, y - 6), (x + 6, y + 6), OR, 34)
    return im


ICONS = {
    "shoot": shoot, "overwatch": overwatch, "interact": interact, "grenade": grenade,
    "medkit": medkit, "mark": mark, "pistol": pistol, "rally": rally, "stun": stun,
    "shield": shield, "sprint": sprint, "strafe": strafe, "force": force, "saber": saber,
}

if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), "..", "assets", "ui", "icons", "battle")
    os.makedirs(out, exist_ok=True)
    for name, fn in ICONS.items():
        fn().resize((OUT, OUT), Image.LANCZOS).save(os.path.join(out, name + ".png"))
    print("wrote", len(ICONS), "icons to", out)
