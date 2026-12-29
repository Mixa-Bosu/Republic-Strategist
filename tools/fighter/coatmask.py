"""Which of her panels are painted: v19_<part>_coat.png from v19_<part>.jpg.
Red paint, clean or gone maroon with dust, grown out from where it is surely red."""
import sys
from PIL import Image, ImageFilter; import numpy as np
from scipy import ndimage as nd
from pathlib import Path
D=OUT=str(Path(__file__).resolve().parents[2]/"assets/models/fighter")+"/"
def lin(c): return np.where(c<0.04045,c/12.92,((c+0.055)/1.055)**2.4)
for k in ["hull","fin","ear"]:
    im=Image.open(D+f"v19_{k}.jpg").convert("RGB"); W=2048
    im=im.resize((W,int(W*im.size[1]/im.size[0])),Image.LANCZOS)
    a=np.asarray(im)/255.0; l=lin(a)
    sg=float(sys.argv[1]) if len(sys.argv)>1 else 5.0
    r,g,b=[nd.gaussian_filter(l[...,i],sg) for i in range(3)]
    m=r/(np.maximum(g,b)+.002)-2.2*np.maximum(0,(g-b)/(r+.004)-.03)
    sure=(m>1.95)&(r>.008); may=(m>1.22)&(r>.008)
    lab,n=nd.label(may); keep=np.unique(lab[sure]); keep=keep[keep>0]
    on=np.isin(lab,keep)
    # not the thin brown lines and smears that hang on to it
    on=nd.binary_closing(nd.binary_opening(on,iterations=4),iterations=8)
    # and the thin stripes, which are surely red by themselves
    q=[nd.gaussian_filter(l[...,i],1.2) for i in range(3)]
    on|=(q[0]/(np.maximum(q[1],q[2])+.002)-5*np.maximum(0,(q[1]-q[2])/(q[0]+.004)-.03)>2.2)&(q[0]>.02)
    # (the four stripes on each fin have more dust on them than that)
    if k=="hull":
        for x0,y0,x1,y1 in [(.62,.355,.72,.435),(.395,.505,.46,.585)]:
            w=np.s_[int(y0*W):int(y1*W),int(x0*W):int(x1*W)]
            on[w]|=((q[0]/(np.maximum(q[1],q[2])+.002)>1.45)&(q[1]<.12))[w]
    # its edge, sharp again: only what isn't plainly white
    white=(np.minimum(l[...,1],l[...,2])>0.30)
    f=on.astype(float)*(~white)
    f=nd.gaussian_filter(f,1.2)
    Image.fromarray((f*255).astype('uint8')).resize((1024,1024*im.size[1]//im.size[0]),Image.LANCZOS).save(f"{OUT}v19_{k}_coat.png")
