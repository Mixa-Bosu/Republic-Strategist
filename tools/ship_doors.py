"""The Mixoo-1's own doors, frames, signs and wall fittings -> ship_doors.glb
Run with Blender's Python module (bpy): python tools/ship_doors.py -- assets/env/ship_doors.glb
Everything is modelled in the door's plane: x along the wall, z up, +y toward
the room (Godot's -z). Bevelled edges carry a brighter vertex colour (worn paint)."""
import bpy, bmesh, math, sys
from mathutils import Vector
OUT = sys.argv[-1]
bpy.ops.wm.read_factory_settings(use_empty=True)
MATS = {}
def mat(n):
    if n not in MATS:
        m = bpy.data.materials.new(n); m.use_nodes = True; MATS[n] = m
    return MATS[n]
EDGE = mat("edge")
class Part:
    def __init__(s, name): s.name = name; s.obs = []
    def add(s, ob): s.obs.append(ob); return ob
    def done(s):
        dg = bpy.context.evaluated_depsgraph_get(); out = []
        for ob in s.obs:
            ev = ob.evaluated_get(dg)
            me = bpy.data.meshes.new_from_object(ev, preserve_all_data_layers=True, depsgraph=dg)
            col = me.color_attributes.new("Col", "BYTE_COLOR", "CORNER")
            for p in me.polygons:
                v = 1.0 if p.material_index == 1 else 0.8
                for li in p.loop_indices: col.data[li].color_srgb = (v, v, v, 1)
                p.material_index = 0
            m0 = me.materials[0]; me.materials.clear(); me.materials.append(m0)
            o = bpy.data.objects.new(ob.name, me); o.matrix_world = ob.matrix_world.copy()
            bpy.context.collection.objects.link(o); out.append(o)
        for ob in s.obs: bpy.data.objects.remove(ob)
        bpy.ops.object.select_all(action="DESELECT")
        for o in out: o.select_set(True)
        bpy.context.view_layer.objects.active = out[0]
        bpy.ops.object.join()
        o = bpy.context.view_layer.objects.active; o.name = s.name; o.data.name = s.name
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
        return o
def prism(part, poly, y0, y1, m, b=0.006, seg=1):
    """poly: [(x, z)...], pushed out from y0 to y1."""
    me = bpy.data.meshes.new("p"); bm = bmesh.new()
    vs = [bm.verts.new((x, y0, z)) for x, z in poly]
    f = bm.faces.new(vs)
    r = bmesh.ops.extrude_face_region(bm, geom=[f])
    for v in [e for e in r["geom"] if isinstance(e, bmesh.types.BMVert)]: v.co.y = y1
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    for fc in bm.faces: fc.smooth = True
    bm.to_mesh(me); bm.free()
    me.materials.append(mat(m)); me.materials.append(EDGE)
    ob = bpy.data.objects.new("p", me); bpy.context.collection.objects.link(ob)
    if b > 0:
        md = ob.modifiers.new("b", "BEVEL"); md.width = b; md.segments = seg; md.limit_method = "ANGLE"; md.angle_limit = math.radians(25)
        md.harden_normals = True; md.material = 1
        md.use_clamp_overlap = True
    return part.add(ob)
def rect(x0, z0, x1, z1): return [(x0, z0), (x1, z0), (x1, z1), (x0, z1)]
def cham(x0, z0, x1, z1, c):
    """rectangle with cut corners: c = one size or (bl, br, tr, tl)"""
    if not isinstance(c, tuple): c = (c,) * 4
    p = []
    bl, br, tr, tl = c
    p += [(x0, z0 + bl), (x0 + bl, z0)] if bl else [(x0, z0)]
    p += [(x1 - br, z0), (x1, z0 + br)] if br else [(x1, z0)]
    p += [(x1, z1 - tr), (x1 - tr, z1)] if tr else [(x1, z1)]
    p += [(x0 + tl, z1), (x0, z1 - tl)] if tl else [(x0, z1)]
    return p
def disc(part, x, z, r, y0, y1, m, n=16, b=0.003, a0=0.0, a1=math.tau):
    full = abs(a1 - a0 - math.tau) < 1e-6
    k = n if full else n + 1
    pts = [(x + r * math.cos(a0 + (a1 - a0) * i / n), z + r * math.sin(a0 + (a1 - a0) * i / n)) for i in range(k)]
    return prism(part, pts, y0, y1, m, b, 1)
def bolt(part, x, z, y, r=0.011): disc(part, x, z, r, y - 0.004, y + 0.006, "dark", 6, 0.0025)
def both(part, fn):
    """fn(side): the same on the front and the back"""
    for s in (1.0, -1.0): fn(s)

def leaf(name, w, h, s, big=False):
    """Half of a sliding door, w wide each; s -1 = the half at -x. Origin at the
    middle of the doorway on the floor."""
    P = Part(name)
    X = lambda t: s * t                     # t: distance from the seam
    def box(t0, z0, t1, z1, c=0.0):
        a, b_ = sorted((X(t0), X(t1)))
        if isinstance(c, tuple) and s < 0: c = (c[1], c[0], c[3], c[2])
        return cham(a, z0, b_, z1, c) if c else rect(a, z0, b_, z1)
    prism(P, box(0.002, 0.005, w, h), -0.030, 0.030, "dark", 0.004, 1)
    m = 0.035
    zA, zB = 0.40 * h, 0.60 * h            # the middle band
    r = min(0.17, w * 0.24) * (1.25 if big else 1.0)
    zc = (zA + zB) / 2
    def side(d):
        f = lambda poly, y0, y1, mm, b=0.006, seg=1: prism(P, poly, d * y0, d * y1, mm, b, seg)
        # three plates with cut corners over the dark core
        f(box(0.022, 0.055, w - m, zA - 0.018, (0.0, 0.07, 0.0, 0.0)), 0.02, 0.046, "paint", 0.008)
        f(box(0.022, zB + 0.018, w - m, h - 0.04, (0.0, 0.0, 0.07, 0.0)), 0.02, 0.046, "paint", 0.008)
        f(box(0.022, zA + 0.006, w - 0.012, zB - 0.006), 0.02, 0.040, "trim", 0.006)
        # lower plate: a sunk-looking cassette with louvres
        lx0, lx1 = 0.11, w - m - 0.09
        z0, z1 = 0.17, zA - 0.12
        ring = 0.022
        a, b_ = sorted((X(lx0), X(lx1)))
        f([(a, z0), (b_, z0), (b_, z0 + ring), (a, z0 + ring)], 0.04, 0.056, "paint", 0.005)
        f([(a, z1 - ring), (b_, z1 - ring), (b_, z1), (a, z1)], 0.04, 0.056, "paint", 0.005)
        f([(a, z0 + ring), (a + ring, z0 + ring), (a + ring, z1 - ring), (a, z1 - ring)], 0.04, 0.056, "paint", 0.005)
        f([(b_ - ring, z0 + ring), (b_, z0 + ring), (b_, z1 - ring), (b_ - ring, z1 - ring)], 0.04, 0.056, "paint", 0.005)
        n = max(4, int((z1 - z0 - 0.08) / 0.062))
        for k in range(n):
            zz = z0 + 0.05 + (z1 - z0 - 0.10) * (k + 0.5) / n
            f([(a + 0.045, zz - 0.012), (b_ - 0.045, zz - 0.012), (b_ - 0.045, zz + 0.012), (a + 0.045, zz + 0.012)], 0.040, 0.053, "trim", 0.005, 1)
        # upper plate: a slit window in a heavy bezel, a rib over it
        zw = min(1.66, h - 0.42) if not big else h * 0.72
        ww = min(0.30, w - 0.26) if not big else 0.62
        cx = X(0.10 + ww / 2) if not big else X(w / 2)
        f(cham(cx - ww / 2 - 0.035, zw - 0.075, cx + ww / 2 + 0.035, zw + 0.075, 0.03), 0.04, 0.060, "trim", 0.006)
        f(cham(cx - ww / 2, zw - 0.036, cx + ww / 2, zw + 0.036, 0.015), 0.05, 0.0615, "glow", 0.0)
        f(box(0.10, h - 0.20, w - m - 0.09, h - 0.155), 0.04, 0.058, "trim", 0.006)
        # the lock: half a disc on each leaf
        a0, a1 = ((math.pi / 2, math.pi * 1.5) if s < 0 else (-math.pi / 2, math.pi / 2))
        gx = X(0.004)
        disc(P, gx, zc, r + 0.045, d * 0.03, d * 0.052, "paint", 14, 0.006, a0, a1)
        disc(P, gx, zc, r, d * 0.045, d * 0.066, "trim", 14, 0.006, a0, a1)
        disc(P, gx, zc, r * 0.60, d * 0.05, d * 0.0665, "glow", 14, 0.0, a0, a1)
        disc(P, gx, zc, r * 0.52, d * 0.05, d * 0.072, "dark", 14, 0.004, a0, a1)
        # a bar out from the lock into the frame
        f(box(r * 0.96, zc - 0.05, w - 0.03, zc + 0.05), 0.03, 0.054, "paint", 0.008)
        f(box(r + 0.09, zc - 0.018, w - 0.09, zc + 0.018), 0.045, 0.060, "trim", 0.005)
        # warning strokes under the lock's bar, close to the seam
        for k in range(3 if not big else 6):
            t = r + 0.10 + k * 0.058
            if t + 0.06 > w - 0.05: break
            for zz in (zA + 0.022,):
                q = [(X(t), zz), (X(t + 0.026), zz), (X(t + 0.056), zz + 0.048), (X(t + 0.03), zz + 0.048)]
                f(q, 0.03, 0.0425, "accent", 0.0)
        for t, zz in ((0.055, 0.09), (w - m - 0.035, 0.155), (0.055, zA - 0.055), (w - m - 0.035, zA - 0.055), (0.055, zB + 0.055), (w - m - 0.035, zB + 0.055), (0.055, h - 0.075), (w - m - 0.035, h - 0.15)):
            bolt(P, X(t), zz, d * 0.046, 0.011 if d > 0 else 0.011)
    both(P, side)
    # the rubber along the seam
    prism(P, box(0.0, 0.01, 0.014, h - 0.01), -0.036, 0.036, "dark", 0.003, 1)
    return P.done()

def frame(name, w, h, d, ow=0.17, c=0.12):
    """One side of a doorway's casing: from the middle of the wall (y 0) out to y d."""
    P = Part(name); a = w / 2
    # the leaves' top corners go behind the cut corners of the opening
    P_out = [(-a - ow, 0), (-a - ow, h + ow - 0.09), (-a - ow + 0.09, h + ow), (a + ow - 0.09, h + ow), (a + ow, h + ow - 0.09), (a + ow, 0)]
    P_in = [(a, 0), (a, h - c), (a - c, h), (-a + c, h), (-a, h - c), (-a, 0)]
    prism(P, P_out + P_in, 0.0, d, "trim", 0.010)
    # a stepped, bolted lining in blocks
    i0, i1 = a + 0.022, a + 0.092
    n = 3; zt = h - c - 0.05
    for s in (-1, 1):
        for k in range(n):
            z0 = 0.03 + (zt - 0.03) * k / n; z1 = 0.03 + (zt - 0.03) * (k + 1) / n - 0.022
            x0, x1 = sorted((s * i0, s * i1))
            prism(P, cham(x0, z0, x1, z1, 0.014), d - 0.004, d + 0.022, "paint", 0.006)
            for zz in (z0 + 0.05, z1 - 0.05): bolt(P, s * (i0 + i1) / 2, zz, d + 0.022, 0.010)
        # corner block along the cut
        q = [(s * i0, zt + 0.0), (s * i1, zt), (s * i1, h - c + 0.075), (s * (a - c + 0.075), h + 0.092), (s * (a - c), h + 0.092), (s * (a - c), h + 0.022)]
        q = [(s * i0, zt), (s * i1, zt), (s * i1, h - c + 0.035), (s * (a - c + 0.035), h + 0.092), (s * (a - c - 0.02), h + 0.092), (s * (a - c - 0.02), h + 0.022), (s * (a - c + 0.009), h + 0.022), (s * i0, h - c + 0.009)]
        prism(P, q, d - 0.004, d + 0.026, "paint", 0.006)
        # a light let into the casing outside the lining
        xg = s * (a + 0.128)
        prism(P, rect(xg - 0.017, 0.55, xg + 0.017, h - 0.35), d - 0.004, d + 0.008, "dark", 0.004, 1)
        prism(P, rect(xg - 0.007, 0.57, xg + 0.007, h - 0.37), d, d + 0.0095, "glow", 0.0)
    hx = a - c - 0.045
    if hx > 0.15:
        m = max(1, round(hx * 2 / 0.55))
        for k in range(m):
            x0 = -hx + 2 * hx * k / m + 0.011; x1 = -hx + 2 * hx * (k + 1) / m - 0.011
            prism(P, cham(x0, h + 0.022, x1, h + 0.092, 0.014), d - 0.004, d + 0.022, "paint", 0.006)
            for xx in (x0 + 0.05, x1 - 0.05): bolt(P, xx, h + 0.057, d + 0.022, 0.010)
    # the sill underfoot: a low ramped plate with ribs
    prism(P, [(-a, 0.0), (a, 0.0), (a, 0.022), (-a, 0.022)], 0.0, d, "trim", 0.006)
    for k in range(int(w / 0.12)):
        x = -a + 0.06 + k * 0.12
        prism(P, rect(x - 0.02, 0.018, x + 0.02, 0.027), 0.05, d - 0.03, "dark", 0.003, 1)
    return P.done()

def panel(name):
    """The door control beside a doorway: housing, a small screen, keys, its conduit up the wall."""
    P = Part(name)
    prism(P, cham(-0.15, -0.23, 0.15, 0.23, (0.03, 0.03, 0.05, 0.05)), 0.0, 0.05, "trim", 0.008)
    prism(P, cham(-0.125, -0.205, 0.125, 0.205, 0.025), 0.045, 0.062, "paint", 0.006)
    prism(P, cham(-0.10, 0.0, 0.10, 0.165, 0.02), 0.055, 0.070, "dark", 0.006)
    prism(P, cham(-0.082, 0.018, 0.082, 0.147, 0.012), 0.06, 0.0712, "screen", 0.0)
    for r in range(2):
        for k in range(3):
            x = -0.062 + k * 0.062; z = -0.055 - r * 0.052
            prism(P, cham(x - 0.021, z - 0.016, x + 0.021, z + 0.016, 0.006), 0.055, 0.072, "dark", 0.004)
    prism(P, rect(-0.085, -0.178, 0.085, -0.158), 0.055, 0.0655, "glow", 0.0)
    for x in (-0.105, 0.105): bolt(P, x, -0.185, 0.062, 0.008); bolt(P, x, 0.185, 0.062, 0.008)
    disc(P, 0.0, 0.0, 0.001, 0, 0.001, "trim", 6, 0.0)
    for z in (0.23,): prism(P, cham(-0.022, z, 0.022, z + 0.62, 0.004), 0.004, 0.038, "trim", 0.012)
    for z in (0.40, 0.72): prism(P, rect(-0.036, z, 0.036, z + 0.03), 0.0, 0.044, "dark", 0.004)
    return P.done()

def board(name, w, h=0.25, two=False):
    """A lit name board: the letters go on its face (y 0.052)."""
    P = Part(name); a = w / 2; b = h / 2
    ys = ((1, 0.0),) if not two else ((1, 0.0), (-1, 0.0))
    for d, _ in ys:
        prism(P, cham(-a, -b, a, b, 0.045), 0.0, d * 0.040, "trim", 0.008)
        prism(P, cham(-a + 0.022, -b + 0.022, a - 0.022, b - 0.022, 0.034), d * 0.03, d * 0.046, "dark", 0.004)
        prism(P, rect(-a + 0.05, -b + 0.030, a - 0.05, -b + 0.038), d * 0.03, d * 0.0475, "glow", 0.0)
        for x in (-a + 0.042, a - 0.042): bolt(P, x, b - 0.055, d * 0.046, 0.008)
    if two:   # hung on an arm from the wall at -x
        prism(P, cham(-a - 0.10, -0.07, -a + 0.02, 0.07, 0.02), -0.022, 0.022, "trim", 0.006)
        prism(P, cham(-a - 0.125, -0.11, -a - 0.09, 0.11, 0.012), -0.05, 0.05, "paint", 0.006)
    return P.done()

def rib(name, w, h, d=0.14, t=0.11):
    """An arch across a corridor w wide, h high (origin on the floor in the middle)."""
    P = Part(name); a = w / 2; c = 0.26
    out = [(-a, 0), (-a, h), (a, h), (a, 0)]
    inn = [(a - t, 0), (a - t, h - t - c), (a - t - c, h - t + 0.0), (-a + t + c, h - t), (-a + t, h - t - c), (-a + t, 0)]
    prism(P, out + inn, -d / 2, d / 2, "trim", 0.012)
    out2 = [(-a + 0.02, 0.06), (-a + 0.02, h - 0.02), (a - 0.02, h - 0.02), (a - 0.02, 0.06)]
    for s in (-1, 1):
        x0, x1 = sorted((s * (a - t - 0.012), s * (a - t + 0.05)))
        for z0, z1 in ((0.0, 0.42), (0.46, 1.10), (1.92, h - t - c - 0.02)):
            prism(P, rect(x0, z0, x1, z1), -d / 2 - 0.012, d / 2 + 0.012, "paint", 0.008)
            for zz in (z0 + 0.06, z1 - 0.06): bolt(P, s * (a - t + 0.025), zz, d / 2 + 0.012, 0.010)
    prism(P, rect(-a + t + c + 0.02, h - t - 0.016, a - t - c - 0.02, h - t + 0.04), -d / 2 - 0.012, d / 2 + 0.012, "paint", 0.008)
    return P.done()

def bezel(name, w, h):
    """The heavy frame round a wall panel or screen, w x h inside."""
    P = Part(name); a = w / 2; b = h / 2; t = 0.055; c = 0.05
    def cut(x, z, k): return cham(-x, -z, x, z, k)
    # four mitred sides
    o = [(-a - t, -b - t), (a + t, -b - t), (a + t, b + t), (-a - t, b + t)]; i = [(-a, -b), (a, -b), (a, b), (-a, b)]
    for k in range(4):
        n = (k + 1) % 4
        prism(P, [o[k], o[n], i[n], i[k]], 0.0, 0.05, "trim", 0.007)
    for sx in (-1, 1):
        for sz in (-1, 1):
            q = [(sx * (a + t + 0.006), sz * (b + t + 0.006)), (sx * (a - 0.045), sz * (b + t + 0.006)), (sx * (a - 0.045), sz * (b - 0.0)), (sx * (a - 0.012), sz * (b - 0.012)), (sx * (a - 0.0), sz * (b - 0.045)), (sx * (a + t + 0.006), sz * (b - 0.045))]
            prism(P, q, 0.03, 0.060, "paint", 0.006)
            bolt(P, sx * (a + t / 2), sz * (b + t / 2), 0.060, 0.010)
    prism(P, rect(-a, -b, a, b), -0.002, 0.010, "dark", 0.0)
    return P.done()

obs = []
for n, w, h, big in (("Side", 1.7, 2.7, False), ("Med", 1.4, 2.3, False), ("Mess", 1.2, 2.4, False), ("Reactor", 1.8, 2.6, False),
        ("Lift", 2.75, 3.15, True), ("Cab", 1.5, 2.3, False)):
    obs.append(leaf("Leaf%sL" % n, w / 2, h, -1, big)); obs.append(leaf("Leaf%sR" % n, w / 2, h, 1, big))
for n, w, h, d in (("Side", 1.7, 2.7, 0.24), ("Med", 1.4, 2.3, 0.32), ("Mess", 1.2, 2.4, 0.29), ("Reactor", 1.8, 2.6, 0.36), ("Cab", 1.5, 2.3, 0.17),
        ("Bunk", 1.6, 2.42, 0.19), ("Armoury", 1.3, 2.3, 0.19)):
    obs.append(frame("Frame%s" % n, w, h, d))
obs.append(panel("Control"))
obs.append(board("Board9", 0.95)); obs.append(board("Board12", 1.25)); obs.append(board("Blade", 0.80, 0.24, True))
obs.append(rib("Rib", 1.7, 3.0))
obs.append(bezel("BezelTall", 0.54, 0.72))
tot = 0
for o in obs:
    o.data.calc_loop_triangles(); t = len(o.data.loop_triangles); tot += t; print(o.name, t, [round(x, 2) for x in o.dimensions])
print("TOTAL", tot)
bpy.ops.object.select_all(action="SELECT")
bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_yup=True, export_apply=False, export_texcoords=False, export_normals=True, export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_animations=False)
