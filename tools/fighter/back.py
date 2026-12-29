# the wall behind the pilot, the ledge beside him and the housing between her
# ears (game axes, metres). Out: v19_back.glb, painted by StarFighter._paint
import bpy,bmesh,math,mathutils,sys
V=mathutils.Vector; Mx=mathutils.Matrix
bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene
def G(x,y,z): return V((x,-z,y))
M={n:bpy.data.materials.new(n) for n in('trim','tub','steel','leather','lit_amber','bulkhead')}
bm=bmesh.new(); mats=list(M)
SL=.30; S=math.hypot(1,SL)
def P(x,y,d=0.): return G(x,y+d*SL/S,.275+(y-.6)*SL-d/S)   # on the wall's slope, d = this far out of it
ROT=Mx.Rotation(math.atan(SL),3,'X')
def face(vs,m,smooth=False):
    try: f=bm.faces.new(vs)
    except ValueError: return
    f.material_index=mats.index(m); f.smooth=smooth
def loft(loops,m,cap=True,smooth=False,cap0=False):
    L=[[bm.verts.new(p) for p in l] for l in loops]; n=len(L[0])
    for a,b in zip(L,L[1:]):
        for i in range(n): face([a[i],a[(i+1)%n],b[(i+1)%n],b[i]],m,smooth)
    if cap: face(L[-1],m)
    if cap0: face(L[0][::-1],m)
def add(b,mat,m,smooth):
    mp={v:bm.verts.new(mat@v.co) for v in b.verts}
    for f in b.faces: face([mp[v] for v in f.verts],m,smooth)
    b.free()
def box(p,size,m,bev=.004,rot=None,seg=2):    # size = x,y,z of the game
    b=bmesh.new(); bmesh.ops.create_cube(b,size=1)
    for v in b.verts: v.co=V((v.co.x*size[0],v.co.y*size[2],v.co.z*size[1]))
    if bev: bmesh.ops.bevel(b,geom=b.edges[:],offset=min(bev,min(size)*.45),segments=seg,affect='EDGES',profile=.6)
    add(b,Mx.Translation(p)@(rot.to_4x4() if rot else Mx()),m,bev>0)
def bolt(p,r=.0075,h=.007):
    b=bmesh.new(); bmesh.ops.create_cone(b,cap_ends=True,segments=8,radius1=r,radius2=r*.7,depth=h)
    add(b,Mx.Translation(p)@(ROT@Mx.Rotation(math.pi/2,3,'X')).to_4x4(),'steel',False)
def tube(pts,r,m,closed=False,n=8):
    N=len(pts); R=[]
    for i,p in enumerate(pts):
        t=(pts[(i+1)%N if closed else min(i+1,N-1)]-pts[(i-1) if closed else max(i-1,0)]).normalized()
        a=t.cross(V((0,1,0))).normalized(); c=t.cross(a)
        R.append([bm.verts.new(p+(a*math.cos(2*math.pi*j/n)+c*math.sin(2*math.pi*j/n))*r) for j in range(n)])
    for i in range(N if closed else N-1):
        A,B=R[i],R[(i+1)%N]
        for j in range(n): face([A[j],A[(j+1)%n],B[(j+1)%n],B[j]],m,True)
    if not closed:
        face(R[0][::-1],m); face(R[-1],m)
def smooth_(pts,k):
    for _ in range(k): pts=[pts[0]]+[tuple((pts[i-1][c]+2*pts[i][c]+pts[i+1][c])/4 for c in(0,1)) for i in range(1,len(pts)-1)]+[pts[-1]]
    return pts
# half the glass's own arc, a finger inside it
arc=[(.555,.60),(.545,.66),(.525,.72),(.497,.78),(.462,.84),(.420,.90),(.370,.96),(.312,1.02),(.245,1.065),(.165,1.092),(.08,1.099),(0,1.10)]
fine=[]
for a,b in zip(arc,arc[1:]): fine+=[tuple(a[c]+(b[c]-a[c])*t/3 for c in(0,1)) for t in range(3)]
fine=smooth_(fine+[arc[-1]],6)
low=[(.455,.425),(.47,.47),(.50,.53),(.54,.57)]
right=low+fine
out=right+[(-x,y) for x,y in right[::-1][1:]]
def inset(o,d):     # towards the middle
    n=len(o); r=[]
    for i in range(n):
        a,b=V((*o[i-1],)),V((*o[(i+1)%n],)); t=(b-a).normalized(); r.append((o[i][0]-t.y*d,o[i][1]+t.x*d))
    return r
i1,i2,i3,i4=inset(out,.006),inset(out,.034),inset(out,.040),inset(out,.046)
# a pressed frame round the edge, the wall itself set a little deeper
loft([[P(x,y,-.07) for x,y in out],[P(x,y,-.004) for x,y in out],[P(x,y,.004) for x,y in i1],[P(x,y,.004) for x,y in i2],[P(x,y,-.002) for x,y in i3],[P(x,y,-.012) for x,y in i4]],'bulkhead')
tube([P(x*1.004,y+.002,-.004) for x,y in out[3:-3]],.011,'tub')
k=0
for i in range(5,len(i2)-4,3):
    x,y=(i1[i][0]+i2[i][0])/2,(i1[i][1]+i2[i][1])/2; bolt(P(x,y,.006))
# raised panels left and right, a deep seam between them
def panel(o,m,d0,d1,b=.008):
    loft([[P(x,y,d0) for x,y in o],[P(x,y,d1-b*.6) for x,y in o],[P(x,y,d1) for x,y in inset(o,b)]],m)
for s in(1,-1):
    top=[p for p in inset(right+[(-.1,1.10)],.060)[4:-1] if p[0]>.13 and p[1]>.63]
    o=[(.13,.63)]+[(top[0][0],.63)]+top+[(.13,top[-1][1])]
    o=[(x*s,y) for x,y in o]; o=o if s>0 else o[::-1]
    panel(o,'bulkhead',-.014,.004)
    lo=[(.13,.455),(.415,.455),(.445,.53),(.482,.595),(.482,.612),(.13,.612)]
    lo=[(x*s,y) for x,y in lo]; lo=lo if s>0 else lo[::-1]
    panel(lo,'bulkhead',-.014,.002)
    # the air vent: a box with slats
    c=(.25*s,.825); w,h=.125,.135
    box(P(c[0],c[1],.028),(w,h,.095),'trim',.008,ROT)
    box(P(c[0],c[1],.0765),(w-.022,h-.022,.004),'tub',0,ROT)
    tilt=Mx.Rotation(math.atan(SL)-.75,3,'X')
    for q in range(6): box(P(c[0],c[1]-.045+q*.018,.080),(w-.024,.004,.016),'steel',.0015,tilt,1)
    for u in(-1,1):
        for t in(-1,1): bolt(P(c[0]+u*(w/2-.006),c[1]+t*(h/2-.006),.076),.0035,.004)
    for yy in(.70,.95): bolt(P(.150*s,yy,.006),.006)
# up the middle: the harness reel's housing, a lamp over it
panel([(-.095,.60),(.095,.60),(.095,.985),(.075,1.012),(-.075,1.012),(-.095,.985)],'trim',-.014,.022,.01)
for q in range(4): box(P(0,.865+q*.026,.023),(.13,.007,.006),'tub',.002,ROT,1)
box(P(0,.985,.025),(.082,.024,.014),'trim',.004,ROT); box(P(0,.985,.0325),(.062,.010,.004),'lit_amber',.001,ROT,1)
for s in(1,-1):
    for yy in(.80,.975): bolt(P(.080*s,yy,.024),.005)
# its lower edge runs back to the tub
box(G(0,.432,.335),(.86,.024,.23),'trim',.006)
# the canopy's latches, over the ragged foot of either ear
def round_(pts,r,n=4):      # the corners of an open line, rounded
    o=[pts[0]]
    for a,b,c in zip(pts,pts[1:],pts[2:]):
        a,b,c=V(a),V(b),V(c); u=(a-b); v=(c-b); d=min(r,u.length*.45,v.length*.45); p,q=b+u.normalized()*d,b+v.normalized()*d
        o+=[tuple(p*(1-t)**2+b*2*t*(1-t)+q*t*t) for t in(k/n for k in range(n+1))]
    return o+[pts[-1]]
for s in(1,-1):
    dx=.0 if s<0 else .018
    L=[]; N=16; ease=lambda t:t*t*(3-2*t)
    for k in range(N+1):
        u=k/N; z=.135+.345*u; nose=math.sqrt(max(0.,1-(1-min(1,u/.22))**2)); i=.572; o=.722+dx
        t=.60+.012*nose+.092*ease(min(1,max(0,(u-.06)/.72)))
        base=lambda x:.60-(x-.572)*.36        # her own skin there
        top=[(i,.52),(i,t),(i+.050,t),(o-.022,.555+.045*nose+(t-.60)*.30),(o,.52)]
        if k==0: top=[(x,min(y,base(x)-.012)) for x,y in top]
        elif u<.22: top=[(x,base(x)-.012+(y-base(x)+.012)*nose if y>.53 else y) for x,y in top]
        L.append([G(s*x,y,z) for x,y in round_(top,.012)])
    if s<0: L=[l[::-1] for l in L]
    loft(L,'bulkhead',True,True,True)
    for z,y in((.265,.0),(.40,.0)):
        u=(z-.135)/.345; t=.612+.092*ease(min(1,max(0,(u-.06)/.72))); box(G(s*.598,t,z),(.018,.010,.018),'steel',.004,None,1)
# the housing between her ears, sloping away aft with louvres on it
w=.1465
prof=[(.42,.80),(.43,1.135),(.452,1.160),(.74,1.150),(.80,1.122),(1.16,.60),(1.16,.40),(.42,.40)]   # z,y
def ring(x,d): 
    c=(sum(p[0] for p in prof)/len(prof),sum(p[1] for p in prof)/len(prof)); return [G(x,p[1]+(c[1]-p[1])*d,p[0]+(c[0]-p[0])*d) for p in prof]
loft([ring(-w,.02),ring(-w+.010,0),ring(w-.010,0),ring(w,.02)],'bulkhead',True,False,True)
box(G(0,1.157,.595),(.21,.012,.22),'trim',.004)
for q in range(8): box(G(0,1.165,.51+q*.0245),(.18,.004,.015),'steel',.0015,Mx.Rotation(.6,3,'X'),1)
a=math.atan2(1.122-.60,1.16-.80)
for q in range(9):
    t=.12+q*.085; box(G(0,1.122-(.522)*t+.004,.80+.36*t+.003),(.21,.010,.030),'trim',.003,Mx.Rotation(-a+.35,3,'X'),1)
bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
# the ledge between the tub's rim and the pads
for s in(1,-1):
    rows=[]
    for i in range(15):
        z=-.30+i*.045
        cx=[(-.4,.481),(-.3,.4925),(-.2,.506),(-.1,.5115),(0,.5175),(.1,.5175),(.2,.5085),(.3,.4695),(.4,.42)]
        for (z0,a),(z1,b) in zip(cx,cx[1:]):
            if z0<=z<=z1: ox=a+(b-a)*(z-z0)/(z1-z0)
        t=abs(z+.385)/.819; tx=.51*(1-min(t,.999)**3.2)**(1/3.2)
        ix=min(tx-.012,ox-.004)
        rows.append([G(s*ox,.590,z),G(s*(ix+.006),.574,z),G(s*ix,.568,z),G(s*ix,.545,z),G(s*(ix+.03),.535,z)])
    L=[[bm.verts.new(p) for p in r] for r in rows]
    n0=len(bm.faces)
    for a,b in zip(L,L[1:]):
        for j in range(4): face([a[j],a[j+1],b[j+1],b[j]],'trim',j in(1,2))
    bm.faces.ensure_lookup_table(); new=bm.faces[n0:]
    for f in new: f.normal_update()
    if sum(f.normal.z for f in new)<0: bmesh.ops.reverse_faces(bm,faces=new)
me=bpy.data.meshes.new('Back'); bm.to_mesh(me); ob=bpy.data.objects.new('Back',me); sc.collection.objects.link(ob)
for m in mats: me.materials.append(M[m])
md=ob.modifiers.new('t','TRIANGULATE'); md=ob.modifiers.new('w','WEIGHTED_NORMAL'); md.keep_sharp=False
print('tris',sum(len(p.vertices)-2 for p in me.polygons))
bpy.ops.export_scene.gltf(filepath=sys.argv[-1],export_format='GLB',export_yup=True,export_apply=True,export_materials='EXPORT')
