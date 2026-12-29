"""The bunks' paint -> bunk_paint.jpg (rust boards) and bunk_paint_grey.jpg (grey boards)

    python3 -I tools/bunk_panels.py assets/env/props/ship assets/ship

The pod's own picture is nearly black, with white edges, screws and letters on it
and bright orange boards. Lit so that the frame can be seen, all the white burns
out. Here the frame is as light as it should look under a white lamp, and nothing
on it is lighter than worn metal.
"""
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageOps
at, beside = [a.rstrip('/') for a in sys.argv[1:3]]
im = Image.open(at + '/bunk_Image_0.jpg').convert('RGB'); a = np.asarray(im, np.float32) / 255
h, w = a.shape[:2]
rng = np.random.default_rng(4)

def cloud(n, stretch=1):        # soft noise, 0 to 1: n lumps across, longer up and down by stretch
    g = Image.fromarray((rng.random((max(2, n // stretch), n)) * 255).astype('uint8')).resize((w, h), Image.BICUBIC)
    return np.asarray(g, np.float32) / 255

def mask(m, r):
    return np.asarray(m.filter(ImageFilter.GaussianBlur(r)), np.float32)[..., None] / 255

orange = ((a[..., 0] > 0.30) & (a[..., 0] > a[..., 2] * 1.7) & (a[..., 0] > a[..., 1] * 1.2)).astype(np.uint8) * 255
s = Image.fromarray(orange).filter(ImageFilter.MedianFilter(5)).resize((1024, 1024), Image.BOX).point(lambda v: 255 if v > 60 else 0)
s = ImageOps.expand(s.filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.MinFilter(5)), 1, 0)
ImageDraw.floodfill(s, (0, 0), 128)
s = ImageOps.crop(s.point(lambda v: 0 if v == 128 else 255), 1)        # (the white drawings lie within)
k = mask(s.resize(im.size, Image.BILINEAR), 1.0)

grey = a.mean(2, keepdims=True)
worn = 0.55 * cloud(9) + 0.3 * cloud(40) + 0.15 * cloud(220, 4)       # hands, dust and runs
worn = (worn - worn.mean())[..., None]
# the frame: 0.11 of the picture is 0.21, its whitest edge 0.42
t = np.clip((grey - 0.11) / 0.72, 0, 1)
frame = np.clip(0.21 * np.clip(grey / 0.11, 0.35, 1) + 0.21 * t ** 0.8, 0, 1) * np.array([0.97, 1.0, 1.04]) * (1 + 0.42 * worn)
# the boards: how white it is where the drawings are, over one colour
white = np.clip((a[..., 2:3] - 0.17) / 0.55, 0, 1)
shade = np.clip(a[..., 0:1] / 0.52, 0.25, 1.05)                         # (seams and screws in the board)
gone = np.clip(1.15 - 1.5 * np.clip(cloud(60)[..., None] - 0.45, 0, 1), 0.25, 1)      # its letters rubbed away here and there
for name, ground, ink in ((at + '/bunk_paint.jpg', (0.345, 0.24, 0.18), (0.44, 0.42, 0.38)), (beside + '/bunk_paint_grey.jpg', (0.255, 0.285, 0.30), (0.43, 0.44, 0.43))):
    board = (np.array(ground) * shade * (1 - white * gone) + np.array(ink) * white * gone) * (1 + 0.75 * worn)
    out = np.clip(frame * (1 - k) + board * k, 0, 1)
    Image.fromarray((out * 255).round().astype('uint8')).save(name, quality=93)
print('boards: %.1f%% of the picture' % (k.mean() * 100))
