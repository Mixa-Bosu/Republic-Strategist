"""The bunks' orange boards, turned down -> bunk_paint.jpg

    python3 -I tools/bunk_panels.py assets/env/props/ship/bunk_Image_0.jpg assets/env/props/ship/bunk_paint.jpg

The pod's own picture is nearly black with bright orange boards on it: light
enough for the frame, and the drawings on the boards wash out to cream. This is
the same picture with the boards (and the white on them) at well under half the light.
"""
import sys
import numpy as np
from PIL import Image, ImageFilter
im = Image.open(sys.argv[1]).convert('RGB'); a = np.asarray(im, np.float32) / 255
orange = ((a[..., 0] > 0.30) & (a[..., 0] > a[..., 2] * 1.7) & (a[..., 0] > a[..., 1] * 1.2)).astype(np.uint8) * 255
m = Image.fromarray(orange).filter(ImageFilter.MedianFilter(5))
s = m.resize((512, 512), Image.BOX).point(lambda v: 255 if v > 60 else 0)
s = s.filter(ImageFilter.MaxFilter(19)).filter(ImageFilter.MinFilter(19))        # (the white drawings lie within)
k = np.asarray(s.resize(im.size, Image.BILINEAR).filter(ImageFilter.GaussianBlur(1.5)), np.float32)[..., None] / 255
grey = a.mean(2, keepdims=True); board = (grey + (a - grey) * 1.12) * np.array([0.66, 0.62, 0.57])
Image.fromarray((np.clip(a * (1 - k) + board * k, 0, 1) * 255).round().astype('uint8')).save(sys.argv[2], quality=93)
print('boards: %.1f%% of the picture' % (k.mean() * 100))
