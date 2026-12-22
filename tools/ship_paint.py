"""The scuffed paint every fitting aboard wears -> paint_albedo, _normal, _rough.jpg

    python3 -I tools/ship_paint.py IN OUT

IN holds three CC0 sets from ambientCG, unpacked, a folder each: Metal038,
PaintedMetal004 and Metal027 (1K JPG). OUT is assets/ship.
"""
import sys
import numpy as np
from PIL import Image, ImageFilter
L=lambda p: np.asarray(Image.open(p).convert("L").resize((1024,1024),Image.LANCZOS),dtype=np.float32)/255
A=sys.argv[1].rstrip('/')+'/'; OUT=sys.argv[2].rstrip('/')+'/'
blot=L(A+'Metal038/Metal038_1K-JPG_Color.jpg'); blot=(blot-blot.mean())/blot.std()
scr_rgb=np.asarray(Image.open(A+'PaintedMetal004/PaintedMetal004_1K-JPG_Color.jpg').convert("RGB").resize((1024,1024)),dtype=np.float32)/255
bare=np.clip((scr_rgb[...,1]-0.12)/0.6,0,1)          # where the red paint is off
fine=np.clip(bare,0,1)
# keep the thin scratches, drop most of the big bare patches
big=np.asarray(Image.fromarray((fine*255).astype('uint8')).filter(ImageFilter.GaussianBlur(9)),dtype=np.float32)/255
thin=np.clip(fine-big*1.35,0,1)
d=0.80+0.045*np.clip(blot,-2.5,2.5)+0.16*thin+0.05*fine
d=np.clip(d,0,1)
Image.fromarray((d*255).astype('uint8')).convert("RGB").save(OUT+'paint_albedo.jpg',quality=90)
r=0.62+0.05*np.clip(blot,-2.5,2.5)-0.20*thin-0.08*fine
Image.fromarray((np.clip(r,0,1)*255).astype('uint8')).convert("RGB").save(OUT+'paint_rough.jpg',quality=88)
n1=np.asarray(Image.open(A+'PaintedMetal004/PaintedMetal004_1K-JPG_NormalGL.jpg').convert("RGB").resize((1024,1024)),dtype=np.float32)/127.5-1
n2=np.asarray(Image.open(A+'Metal027/Metal027_1K-JPG_NormalGL.jpg').convert("RGB").resize((1024,1024)),dtype=np.float32)/127.5-1
n=np.dstack([n1[...,0]*0.8+n2[...,0]*1.2,n1[...,1]*0.8+n2[...,1]*1.2,np.ones((1024,1024))]); n/=np.linalg.norm(n,axis=2,keepdims=True)
Image.fromarray(((n*0.5+0.5)*255).round().astype('uint8')).save(OUT+'paint_normal.jpg',quality=92)
