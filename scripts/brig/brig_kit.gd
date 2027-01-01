class_name BrigKit
extends RefCounted
## The brig's pieces: a cell with its ray shield, one of the controller's
## consoles, the round platform they stand on, the ring of lamps over it. All
## of it goes into a heap (RangeKit). Local axes: a cell's front is at z 0 and
## it goes back along +z; a console's operator stands at -z.
##
## What says how a cell is (shut, open, empty) is lit by a paint of that cell's
## own (`glow`): BrigCells changes its colour and all of it follows.

const WALL := Color("5d6670")
const PALE := Color("88929c")
const DARK := Color("272d35")
const BLACK := Color("171b20")
const TRIM := Color("414a55")
const PLATE := Color("4b5561")
const RED := Color("7c2a26")
const AMBER := Color("b8801f")
const HOT := Color("ff5327")      # somebody in it, shut
const OPEN := Color("5fd0ff")     # open
const IDLE := Color("ffb050")     # nobody in it, shut
const COOL := Color("dbe7ff")

const CELL_W := 2.7
const CELL_D := 2.6
const CELL_H := 2.75
const BUNK := 0.445               # how high you sit on its bunk
const FRONT := 0.30               # how thick its front wall is
const OW := 1.9                   # the opening
const OH := 2.36
const CUT := 0.44                 # its corners, at the top...
const CUT_LOW := 0.16             # ...and at the bottom

const LYING := Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN)      # what stands (x, y) laid flat, its face down

const GLOW := "
shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform vec4 tint : source_color = vec4(1.0);
uniform float power = 1.0;
varying float own;
void vertex() { own = COLOR.a; }
void fragment() { ALBEDO = tint.rgb * power; }
"

const SHIELD := "
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 tint : source_color = vec4(1.0, 0.33, 0.15, 1.0);
uniform vec2 size = vec2(1.9, 2.36);
uniform vec2 cuts = vec2(0.44, 0.16);
uniform float power = 1.0;
uniform float up = 1.0;            // how far it has closed: in from the frame
uniform float hit = 0.0;           // somebody has touched it
uniform vec2 where = vec2(0.0);
float hexd(vec2 p) {
	p = abs(p);
	return max(dot(p, vec2(0.8660254, 0.5)), p.y);
}
void fragment() {
	vec2 p = (vec2(UV.x, 1.0 - UV.y) - 0.5) * size;
	vec2 a = size * 0.5 - abs(p);
	float c = p.y > 0.0 ? cuts.x : cuts.y;
	float d = min(min(a.x, a.y), (a.x + a.y - c) * 0.7071);
	if (d < 0.0 || up <= 0.001) discard;
	float s = 0.105;
	vec2 g = vec2(1.7320508, 1.0) * s;
	vec2 u = mod(p, g) - g * 0.5;
	vec2 v = mod(p + g * 0.5, g) - g * 0.5;
	vec2 h = dot(u, u) < dot(v, v) ? u : v;
	vec2 id = p - h;
	float rim = 0.5 * s - hexd(h);
	float w = fwidth(p.x) + 0.0012;
	float lines = 1.0 - smoothstep(0.0, w * 1.6, rim);
	float n = fract(sin(dot(floor(id * 40.0), vec2(12.98, 78.23))) * 43758.5);
	float blink = smoothstep(0.93, 1.0, sin(TIME * (0.4 + n) + n * 40.0));
	float roll = exp(-abs(fract(p.y * 0.32 - TIME * 0.13) - 0.5) * 26.0);
	float edge = exp(-d * 16.0) + exp(-d * 4.2) * 0.26;
	float beat = 0.95 + 0.05 * sin(TIME * 31.0) * sin(TIME * 4.3);
	float k = 0.034 + edge + lines * (0.085 + roll * 0.22 + edge * 0.5) + blink * 0.05 + roll * 0.05;
	// (it comes in from the frame cell by cell, the front of it bright)
	float far = d + (n - 0.5) * 0.16;
	float reach = up * 1.25;
	k *= smoothstep(reach + 0.02, reach - 0.10, far);
	k += exp(-abs(far - reach) * 18.0) * 0.8 * (1.0 - smoothstep(0.85, 1.0, up));
	k += hit * exp(-length(p - where) * 5.0) * (0.35 + lines);
	ALBEDO = mix(tint.rgb, vec3(1.0, 0.86, 0.7), clamp(edge - 0.55, 0.0, 0.7)) * k * beat * power;
}
"

## Light standing in the air over a projector: a block's edges, rows of light
## through its sides, a slow roll. UV = where on a side from its middle, UV2 =
## half the side, both in metres.
const AIR := "
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec4 tint : source_color = vec4(1.0);
uniform float power = 1.0;
varying float up;
void vertex() { up = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y; }
void fragment() {
	vec2 rim = UV2 - abs(UV);
	float d = min(rim.x, rim.y);
	float w = fwidth(d) + 0.0004;
	float line = 1.0 - smoothstep(0.0008, 0.0012 + w * 1.4, d);
	float inner = exp(-max(d, 0.0) / 0.006);
	float px = fwidth(up) / 0.0034;
	float rows = mix(0.5 + 0.5 * sin(up * 6.2831 / 0.0034), 0.5, smoothstep(0.25, 0.7, px));
	float roll = exp(-abs(fract(up * 1.9 - TIME * 0.17) - 0.5) * 22.0);
	float beat = 0.94 + 0.06 * sin(TIME * 27.0) * sin(TIME * 3.7);
	float k = line * 0.95 + inner * 0.30 + (0.10 + 0.16 * rows) + roll * 0.18;
	ALBEDO = mix(tint.rgb, vec3(1.0), line * 0.35) * k * beat * power;
}
"

const CAP := Color("6d7a86")      # a key that shows nothing

static var _satin: StandardMaterial3D


# ================================================================ small makers

static func m(col: Color) -> StandardMaterial3D:
	return ShipKit.metal(col, 0.3, 0.55)


## For what you stand with your nose to: a smooth plate, no scuffs. All of it one
## paint, laid out by where it is, with the colours in the corners. `edges`: with
## the mesh's own worn edges.
static func fine(h: RangeKit.Heap, mesh: Mesh, at: Transform3D, col: Color, casts := true, edges := false) -> void:
	if _satin == null:
		_satin = ShipKit.metal(Color.WHITE, 0.3, 0.5, "satin").duplicate()
		_satin.uv1_world_triplanar = true
		_satin.albedo_color = Color(RangeKit.LIGHT, RangeKit.LIGHT, RangeKit.LIGHT)
	var a := mesh.surface_get_arrays(0)
	a[Mesh.ARRAY_COLOR] = RangeKit.shade(Color(col.r * 1.2, col.g * 1.2, col.b * 1.2), "light", a[Mesh.ARRAY_COLOR] if edges and a[Mesh.ARRAY_COLOR] != null else PackedColorArray(), (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
	for i in [Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
		a[i] = null
	if a[Mesh.ARRAY_INDEX] == null:      # (a heap wants all of a paint with an index, or none)
		a[Mesh.ARRAY_INDEX] = PackedInt32Array(range((a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()))
	var own := ArrayMesh.new()
	own.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	h.add(own, at, _satin, casts)


## A light whose colour can change (turn_to). It has paints for a lamp's glass and
## for the light it throws with it.
static func glow(col: Color, power := 1.0) -> ShaderMaterial:
	var g := CineKit.shader_mat(GLOW, {"tint": col, "power": power})
	g.set_meta("lamp", LampKit.own(col, power) + [air(col, power)])
	return g


static func air(col: Color, power := 1.0) -> ShaderMaterial:
	return CineKit.shader_mat(AIR, {"tint": col, "power": power})


## A block of light in a hologram, its middle at the origin.
static func ghost(size: Vector3) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ax in 3:
		var u := (ax + 1) % 3
		var v := (ax + 2) % 3
		for s in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[ax] = s
			st.set_normal(n)
			st.set_uv2(Vector2(size[u], size[v]) / 2.0)
			for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var p := Vector3.ZERO
				p[ax] = size[ax] / 2.0 * s
				p[u] = size[u] / 2.0 * c.x
				p[v] = size[v] / 2.0 * c.y
				st.set_uv(Vector2(p[u], p[v]))
				st.add_vertex(p)
	st.index()
	return st.commit()


## A flat ring of light in `seg` lengths.
static func ghost_ring(r: float, wide: float, seg: int, turn := 0.0) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in seg:
		var a := turn + TAU * i / seg
		var b := turn + TAU * (i + 1) / seg
		var long := r * TAU / seg
		st.set_normal(Vector3.UP)
		st.set_uv2(Vector2(long, wide) / 2.0 + Vector2(1.0, 0.0))      # (no line between two lengths)
		for e in [[a, 0.0], [a, 1.0], [b, 1.0], [a, 0.0], [b, 1.0], [b, 0.0]]:
			st.set_uv(Vector2(0.0, (float(e[1]) - 0.5) * wide))
			st.add_vertex(Vector3(sin(e[0]), 0, cos(e[0])) * (r + (float(e[1]) - 0.5) * wide))
	st.index()
	return st.commit()

static func turn_to(light: ShaderMaterial, col: Color, power := 1.0) -> void:
	for g: ShaderMaterial in [light] + (light.get_meta("lamp", []) as Array):
		g.set_shader_parameter("tint", col)
		g.set_shader_parameter("power", power)


static func box(h: RangeKit.Heap, x: Transform3D, size: Vector3, at: Vector3, col: Color, turn := Basis.IDENTITY, casts := true) -> void:
	h.add(ShipKit.box(size), x * Transform3D(turn, at), m(col), casts)


## A lamp whose glass is this big (LampKit.strip). `col`: a colour, or one of the
## paints whose colour changes. `out`: which way it looks, in the turned frame.
static func lit(h: RangeKit.Heap, x: Transform3D, size: Vector3, at: Vector3, col: Variant, k := 1.2, turn := Basis.IDENTITY, o := {}) -> void:
	var d := o.duplicate()
	if turn != Basis.IDENTITY and not d.has("out"):
		d.out = Vector3.FORWARD
	if turn == Basis.IDENTITY:
		LampKit.strip(h, x, size, at, (col as Material).get_meta("lamp") if col is Material else col, k, d)
	else:
		LampKit.strip(h, x * Transform3D(turn, at), size, Vector3.ZERO, (col as Material).get_meta("lamp") if col is Material else col, k, d)


## One big key in a tray of its own, `x` as LampKit.keys has it. `paint`: whose colour
## and strength can change (LampKit.own_keys).
static func key(h: RangeKit.Heap, x: Transform3D, size: float, paint: Material, sign_ := -1) -> void:
	LampKit.add_keys(h, x, LampKit.keys(Vector2.ONE * (size + 0.036), [[Vector2.ZERO, Vector2.ONE * size, Color.WHITE, sign_]]), paint)


static func plate(h: RangeKit.Heap, x: Transform3D, pts: Array, z: float, thick: float, col: Color, casts := true) -> void:
	h.add(RangeKit.cut(PackedVector2Array(pts), thick), x * Transform3D(Basis.IDENTITY, Vector3(0, 0, z)), m(col), casts)


static func rod(h: RangeKit.Heap, x: Transform3D, a: Vector3, b: Vector3, r: float, col: Color, sides := 12) -> void:
	var d := (b - a).normalized()
	var t := Basis(Quaternion(Vector3.UP, d)) if absf(d.y) < 0.999 else Basis.IDENTITY
	h.add(RangeKit.round_bar(r, a.distance_to(b), sides), x * Transform3D(t, (a + b) / 2.0), m(col))


## A profile (r out, y up) taken round from one angle to another: 0 is +z, 90 is
## +x. Going up its outside is what you see. Its ends are closed.
static func arc(line: Array, a0 := 0.0, a1 := 360.0, seg := 48, flat := false) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var at := func(p: Vector2, a: float) -> Vector3:
		return Vector3(sin(a) * p.x, p.y, cos(a) * p.x)
	for i in line.size() - 1:
		var p: Vector2 = line[i]
		var q: Vector2 = line[i + 1]
		var d := (q - p).normalized()
		var n2 := Vector2(d.y, -d.x)
		var small := p.distance_to(q) < 0.06
		for j in seg:
			var a := deg_to_rad(lerpf(a0, a1, float(j) / seg))
			var b := deg_to_rad(lerpf(a0, a1, float(j + 1) / seg))
			var vs := [at.call(p, a), at.call(q, a), at.call(p, b), at.call(p, b), at.call(q, a), at.call(q, b)]
			var mid := (a + b) / 2.0
			var an := [mid, mid, mid, mid, mid, mid] if flat else [a, a, b, b, a, b]
			for k in 6:
				st.set_color(Color.WHITE if small else Color(0.8, 0.8, 0.8))
				st.set_normal(Vector3(sin(an[k]) * n2.x, n2.y, cos(an[k]) * n2.x))
				st.add_vertex(vs[k])
	if absf(a1 - a0) < 359.0:
		var poly := PackedVector2Array(line)
		var tri := Geometry2D.triangulate_polygon(poly)
		for e in [[a0, -1.0], [a1, 1.0]]:
			var a := deg_to_rad(e[0])
			var n := Vector3(cos(a), 0, -sin(a)) * float(e[1])
			for i in range(0, tri.size(), 3):
				_face(st, [at.call(poly[tri[i]], a), at.call(poly[tri[i + 1]], a), at.call(poly[tri[i + 2]], a)], n)
	st.index()
	return st.commit()


## One flat triangle that looks along `n`, whichever way round it was given.
static func _face(st: SurfaceTool, ps: Array, n: Vector3, col := Color(0.8, 0.8, 0.8)) -> void:
	for k in ([0, 2, 1] if ((ps[1] - ps[0]) as Vector3).cross(ps[2] - ps[0]).dot(n) > 0.0 else [0, 1, 2]):
		st.set_color(col)
		st.set_normal(n)
		st.add_vertex(ps[k])


# ================================================================ a cell

## The opening's corners, `out` metres further out, from bottom left round by the
## top.
static func opening(out := 0.0) -> Array:
	var w := OW / 2.0 + out
	var t := OH + out
	var c := CUT + out * 0.586
	var l := CUT_LOW + out * 0.586
	return [Vector2(-w + l, -out), Vector2(-w, l - out), Vector2(-w, t - c), Vector2(-w + c, t), Vector2(w - c, t), Vector2(w, t - c), Vector2(w, l - out), Vector2(w - l, -out)]


## The front wall: `wide` metres of it and `high`, with the opening. `light`:
## what the shield comes out of. `ends`: how far it goes to its -x and its +x where
## that isn't half of `wide` (0 = it is).
static func front(h: RangeKit.Heap, x: Transform3D, wide: float, high: float, light: Variant, ends := Vector2.ZERO) -> void:
	var o := opening(0.13)
	var mid := FRONT / 2.0
	for s in [-1.0, 1.0]:
		var w := ends.x if s < 0.0 else ends.y
		if w == 0.0:
			w = wide / 2.0
		plate(h, x, [Vector2(s * w, 0), Vector2(s * o[6].x, 0), Vector2(s * o[5].x, o[5].y), Vector2(s * o[4].x, o[4].y), Vector2(s * o[4].x, high), Vector2(s * w, high)], mid, FRONT, WALL)
		# a plate proud of it beside the door, with a red band
		var jx: float = s * (w + o[6].x) / 2.0
		var jw := w - float(o[6].x) - 0.12
		if jw > 0.12:
			box(h, x, Vector3(jw, 1.5, 0.05), Vector3(jx, 0.95, -0.02), TRIM)
			box(h, x, Vector3(jw, 0.16, 0.055), Vector3(jx, 1.80, -0.022), RED)
			box(h, x, Vector3(jw, 0.34, 0.05), Vector3(jx, 2.10, -0.02), TRIM)
	plate(h, x, [Vector2(-o[4].x, o[4].y), Vector2(o[4].x, o[4].y), Vector2(o[4].x, high), Vector2(-o[4].x, high)], mid, FRONT, WALL)
	# the frame: three steps in, each further back
	ring(h, x, 0.0, 0.17, -0.16, FRONT + 0.06, TRIM)
	ring(h, x, 0.045, 0.125, -0.20, 0.06, BLACK)
	# a tube let into its inner edge all the way round, clamped down
	var p := opening(0.0)
	for i in p.size() - 1:
		var a: Vector2 = p[i]
		var b: Vector2 = p[i + 1]
		if a.distance_to(b) < 0.3:
			continue
		var n := maxi(1, int(a.distance_to(b) / 0.42))
		var turn := Basis(Vector3.BACK, (b - a).angle())
		for k in n:
			var q := a.lerp(b, (k + 0.5) / n)
			box(h, x, Vector3(0.09, 0.075, 0.20), Vector3(q.x, q.y, -0.02), DARK, turn)
		var c := a.lerp(b, 0.5)
		lit(h, x, Vector3(a.distance_to(b) - 0.01, 0.020, 0.040), Vector3(c.x, c.y, -0.02), light, 1.6, turn, {"out": Vector3.DOWN, "each": 9.0, "throw": 0.0})
	# its sill
	box(h, x, Vector3(OW + 0.5, 0.07, FRONT + 0.30), Vector3(0, 0.02, FRONT / 2.0 - 0.02), TRIM)
	lit(h, x, Vector3(OW - 0.5, 0.012, 0.03), Vector3(0, 0.058, -0.02), light, 1.5)


## A band round the opening, from `a` metres outside it to `b`, between two depths.
static func ring(h: RangeKit.Heap, x: Transform3D, a: float, b: float, z0: float, z1: float, col: Color) -> void:
	var p := opening(a)
	var q := opening(b)
	for i in p.size() - 1:          # (the last is the sill)
		var j := i + 1
		h.add(RangeKit.cut(PackedVector2Array([p[i], p[j], q[j], q[i]]), z1 - z0), x * Transform3D(Basis.IDENTITY, Vector3(0, 0, (z0 + z1) / 2.0)), m(col))


static func shield(up: Node3D, x: Transform3D, tint := HOT) -> MeshInstance3D:
	var q := MeshInstance3D.new()
	q.name = "Shield"
	var qm := QuadMesh.new()
	qm.size = Vector2(OW, OH)
	q.mesh = qm
	q.material_override = CineKit.shader_mat(SHIELD, {"tint": tint, "power": 1.0})
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	up.add_child(q)
	q.transform = x * Transform3D(Basis.IDENTITY, Vector3(0, OH / 2.0, -0.03))
	return q


## What's inside: padded steel on three sides, a bunk that folds off the wall
## (`bunk`: which side, -1 is at -x), a basin, one strip of light nobody can reach.
static func inside(h: RangeKit.Heap, x: Transform3D, bunk := -1.0) -> void:
	var w := CELL_W / 2.0
	var z0 := FRONT
	var z1 := FRONT + CELL_D
	var zm := (z0 + z1) / 2.0
	box(h, x, Vector3(CELL_W + 0.3, 0.12, CELL_D + 0.2), Vector3(0, -0.02, zm), Color("30363d"))
	box(h, x, Vector3(CELL_W + 0.3, 0.12, CELL_D + 0.2), Vector3(0, CELL_H + 0.06, zm), DARK)
	box(h, x, Vector3(CELL_W + 0.3, CELL_H + 0.1, 0.12), Vector3(0, CELL_H / 2.0, z1 + 0.06), DARK)
	for s in [-1.0, 1.0]:
		box(h, x, Vector3(0.12, CELL_H + 0.1, CELL_D), Vector3(s * (w + 0.06), CELL_H / 2.0, zm), DARK)
	# the floor in four plates, a drain in the middle
	for i in 2:
		for j in 2:
			box(h, x, Vector3(CELL_W / 2.0 - 0.03, 0.02, CELL_D / 2.0 - 0.03), Vector3((i - 0.5) * CELL_W / 2.0, 0.048, z0 + (j + 0.5) * CELL_D / 2.0), Color("4a5159"))
	h.add(RangeKit.round_bar(0.10, 0.02, 20), x * Transform3D(Basis.IDENTITY, Vector3(0, 0.052, zm)), m(BLACK), false)
	# the padding: tall panels, a seam between, a kick plate under them
	var pads := func(a: Vector3, b: Vector3, inward: Vector3, n: int) -> void:
		var dir := (b - a).normalized()
		var long := a.distance_to(b) / n
		var t := Basis(dir, Vector3.UP, dir.cross(Vector3.UP))
		for i in n:
			var c := a + dir * long * (i + 0.5) + inward * 0.025
			box(h, x, Vector3(long - 0.035, 0.30, 0.05), c + Vector3(0, 0.21, 0), TRIM, t)
			for y in [0.72, 1.38]:
				box(h, x, Vector3(long - 0.035, 0.62, 0.07), c + Vector3(0, y, 0), PALE, t)
			box(h, x, Vector3(long - 0.035, 0.50, 0.05), c + Vector3(0, 1.99, 0), WALL, t)
	pads.call(Vector3(-w, 0, z1), Vector3(w, 0, z1), Vector3.FORWARD, 3)
	pads.call(Vector3(-w, 0, z0 + 0.02), Vector3(-w, 0, z1), Vector3.RIGHT, 3)
	pads.call(Vector3(w, 0, z0 + 0.02), Vector3(w, 0, z1), Vector3.LEFT, 3)
	# the light, in a slot along the top of the back wall and across the ceiling
	box(h, x, Vector3(CELL_W, 0.10, 0.16), Vector3(0, 2.32, z1 - 0.08), DARK)
	lit(h, x, Vector3(CELL_W - 0.3, 0.05, 0.02), Vector3(0, 2.32, z1 - 0.165), COOL, 1.5)
	box(h, x, Vector3(0.62, 0.05, 1.3), Vector3(0, CELL_H - 0.02, zm), BLACK)
	lit(h, x, Vector3(0.40, 0.02, 1.06), Vector3(0, CELL_H - 0.05, zm), COOL, 1.45)
	# the bunk on its two arms, a thin mattress and a rolled blanket
	var bx := bunk * (w - 0.38)
	var bz := z1 - 1.05
	box(h, x, Vector3(0.70, 0.07, 1.92), Vector3(bx, BUNK - 0.125, bz), TRIM)
	box(h, x, Vector3(0.04, 0.10, 1.92), Vector3(bx - bunk * 0.35, BUNK - 0.12, bz), Color("6d7782"))
	fine(h, ShipKit.box(Vector3(0.62, 0.09, 1.80)), x * Transform3D(Basis.IDENTITY, Vector3(bx, BUNK - 0.045, bz)), Color("39434f"))
	fine(h, ShipKit.box(Vector3(0.50, 0.09, 0.30)), x * Transform3D(Basis.IDENTITY, Vector3(bx, BUNK + 0.03, bz + 0.72)), Color("7f8a93"))
	for k in [-0.7, 0.7]:
		box(h, x, Vector3(0.62, 0.05, 0.06), Vector3(bx, BUNK - 0.19, bz + k), DARK, Basis(Vector3.BACK, bunk * -0.35))
	lit(h, x, Vector3(0.02, 0.02, 1.7), Vector3(bx + bunk * 0.30, BUNK - 0.17, bz), COOL, 0.8, Basis.IDENTITY, {"out": Vector3.DOWN})
	# the basin and the seat, one piece of steel
	var sx := -bunk * (w - 0.27)
	var sz := z1 - 0.40
	fine(h, ShipKit.box(Vector3(0.46, 0.95, 0.42)), x * Transform3D(Basis.IDENTITY, Vector3(sx, 0.52, sz)), Color("76808a"))
	fine(h, ShipKit.box(Vector3(0.50, 0.05, 0.46)), x * Transform3D(Basis.IDENTITY, Vector3(sx, 1.01, sz)), Color("8c969f"))
	h.add(RangeKit.round_bar(0.13, 0.02, 24), x * Transform3D(Basis.IDENTITY, Vector3(sx, 1.035, sz)), m(BLACK), false)
	fine(h, arc([Vector2(0.10, 0.0), Vector2(0.16, 0.12), Vector2(0.20, 0.36), Vector2(0.20, 0.40), Vector2(0.13, 0.40), Vector2(0.10, 0.34)], 0, 360, 24), x * Transform3D(Basis.IDENTITY, Vector3(sx, 0.05, sz - 0.42)), Color("7c8690"))
	lit(h, x, Vector3(0.05, 0.05, 0.015), Vector3(sx + bunk * 0.05, 1.22, z1 - 0.075), OPEN, 1.0)
	# an eye in the corner
	box(h, x, Vector3(0.16, 0.12, 0.16), Vector3(-bunk * (w - 0.13), 2.62, z0 + 0.16), BLACK)
	lit(h, x, Vector3(0.03, 0.03, 0.02), Vector3(-bunk * (w - 0.2), 2.60, z0 + 0.245), HOT, 1.6, Basis.IDENTITY, {"out": Vector3.BACK})


## Where somebody sits on that bunk, his back to the wall.
static func seat(x: Transform3D, bunk := -1.0) -> Transform3D:
	return Transform3D(x.basis * Basis(Vector3.UP, bunk * -PI / 2.0), x * Vector3(bunk * (CELL_W / 2.0 - 0.55), 0.058, FRONT + CELL_D - 1.25))


# ================================================================ the middle

## The profile of a console: (r, y) from the operator's knees up over the desk
## and down its outside. r counts from the middle of the platform.
const DESK := [Vector2(1.50, 0.0), Vector2(1.44, 0.70), Vector2(1.20, 0.80), Vector2(1.18, 0.86), Vector2(1.74, 1.07), Vector2(1.84, 1.05), Vector2(1.84, 0.96), Vector2(1.70, 0.86), Vector2(1.76, 0.10), Vector2(1.80, 0.0)]
const DESK_R := 1.46              # the middle of its desk
const DESK_Y := 0.965

## Where its desk lies: x to the operator's right, z towards him, y off it.
static func desk_at(x: Transform3D) -> Transform3D:
	var tilt := atan2(0.21, 0.56)
	return x * Transform3D(Basis(Vector3(-1, 0, 0), Vector3(0, cos(tilt), -sin(tilt)), Vector3(0, -sin(tilt), -cos(tilt))), Vector3(0, DESK_Y, DESK_R))


## One console, a wedge of the ring `half` (a tangent) to either side. `light`:
## how its cell is; `keys`: the paints of its two big keys, open and shut.
## Returns its screen.
static func console(h: RangeKit.Heap, up: Node3D, x: Transform3D, half: float, light: Material, keys: Array, number: int) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in DESK.size():
		var p: Vector2 = DESK[i]
		var q: Vector2 = DESK[(i + 1) % DESK.size()]
		var d := (q - p).normalized()
		var n := Vector3(0, d.x, -d.y)
		var a := Vector3(-p.x * half, p.y, p.x)
		var b := Vector3(p.x * half, p.y, p.x)
		var c := Vector3(q.x * half, q.y, q.x)
		var e := Vector3(-q.x * half, q.y, q.x)
		var col := Color.WHITE if p.distance_to(q) < 0.12 else Color(0.8, 0.8, 0.8)
		_face(st, [a, b, c], n, col)
		_face(st, [a, c, e], n, col)
	var poly := PackedVector2Array(DESK)
	var tri := Geometry2D.triangulate_polygon(poly)
	for s in [-1.0, 1.0]:
		for i in range(0, tri.size(), 3):
			_face(st, [0, 1, 2].map(func(k): return Vector3(s * poly[tri[i + k]].x * half, poly[tri[i + k]].y, poly[tri[i + k]].x)), Vector3(s, 0, 0))
	fine(h, st.commit(), x, PLATE)
	var desk := desk_at(x)
	var w := DESK_R * half
	var on := func(col: Color, size: Vector3, at: Vector3) -> void:
		fine(h, ShipKit.box(size), desk * Transform3D(Basis.IDENTITY, at), col, false)
	on.call(DARK, Vector3(w * 2 - 0.10, 0.014, 0.50), Vector3(0, 0.002, 0))
	on.call(BLACK, Vector3(0.50, 0.03, 0.31), Vector3(-w + 0.34, 0.006, -0.07))
	var scr := MeshInstance3D.new()
	scr.name = "Screen%d" % number
	var q := QuadMesh.new()
	q.size = Vector2(0.46, 0.27)
	scr.mesh = q
	up.add_child(scr)
	scr.transform = desk * Transform3D(Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP), Vector3(-w + 0.34, 0.0225, -0.07))
	# two rows of keys, and the two that matter: open, shut
	var caps := []
	for i in 7:
		for j in 2:
			var lights: bool = (i * 5 + j * 3 + number) % 4 == 0
			caps.append([Vector2((i - 3) * 0.060, (0.5 - j) * 0.050), Vector2(0.044, 0.034), [IDLE, COOL, HOT, OPEN][(i + j + number) % 4] if lights else CAP, (i * 3 + j * 11 + number) % 40 if lights else -1])
	LampKit.add_keys(h, desk * Transform3D(LampKit.FLAT, Vector3(-w + 0.34, 0.006, 0.163)), LampKit.keys(Vector2(0.45, 0.118), caps))
	var kx := w - 0.20
	for i in 2:
		key(h, desk * Transform3D(LampKit.FLAT, Vector3(kx, 0.006, KEYS_Z[i])), 0.095, keys[i], [17, 14][i])
	on.call(RED, Vector3(0.13, 0.02, 0.07), Vector3(kx, 0.010, 0.165))
	# its outside: a plate, a red band, the light under its lip that says how the cell is
	var ow := 1.76 * half
	box(h, x, Vector3(ow * 2 - 0.16, 0.46, 0.03), Vector3(0, 0.36, 1.755), Color("56616c"), Basis(Vector3.RIGHT, 0.08))
	box(h, x, Vector3(ow * 2 - 0.16, 0.06, 0.035), Vector3(0, 0.68, 1.732), RED, Basis(Vector3.RIGHT, 0.08))
	lit(h, x, Vector3(ow * 2 - 0.10, 0.03, 0.02), Vector3(0, 0.90, 1.775), light, 1.5, Basis(Vector3.RIGHT, 0.95), {"out": Vector3.BACK})
	return scr

const KEYS_Z := [-0.13, 0.03]


## The commander's own console, on its foot: a slanted desk with a screen, and the
## brig over it as a small hologram, every cell in its own light (`tints`, at
## `angles`), a second floor over the first (`tints2`, `angles2`). You stand at -z.
## Returns its screen.
static func command(h: RangeKit.Heap, up: Node3D, x: Transform3D, tints: Array, angles: Array, tints2 := [], angles2 := []) -> MeshInstance3D:
	var at := x * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)       # (+z towards you, +x to your right)
	var side := Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT)            # (a profile, z and y, cut across it)
	var prof := func(pts: Array, wide: float, mid: float, col: Color) -> void:
		fine(h, RangeKit.cut(PackedVector2Array(pts), wide), at * Transform3D(side, Vector3(mid, 0, 0)), col)
	prof.call([Vector2(-0.20, 0.0), Vector2(0.10, 0.0), Vector2(0.03, 0.12), Vector2(0.09, 0.70), Vector2(0.27, 0.86), Vector2(0.29, 0.92), Vector2(-0.19, 1.14), Vector2(-0.27, 1.10), Vector2(-0.27, 0.96), Vector2(-0.19, 0.80)], 0.80, 0.0, PLATE)
	for s in [-0.43, 0.43]:
		prof.call([Vector2(-0.26, 0.0), Vector2(0.18, 0.0), Vector2(0.18, 0.06), Vector2(0.08, 0.14), Vector2(0.14, 0.68), Vector2(0.31, 0.84), Vector2(0.33, 0.945), Vector2(-0.18, 1.18), Vector2(-0.31, 1.12), Vector2(-0.31, 0.92), Vector2(-0.23, 0.78)], 0.06, s, DARK)
		lit(h, at, Vector3(0.012, 0.46, 0.02), Vector3(s * 1.075, 0.42, 0.075), COOL, 1.3, Basis(Vector3.RIGHT, 0.10), {"out": Vector3(signf(s), 0, 0)})
	box(h, at, Vector3(0.94, 0.05, 0.50), Vector3(0, 0.025, -0.04), BLACK)
	box(h, at, Vector3(0.74, 0.06, 0.03), Vector3(0, 0.60, 0.085), RED, Basis(Vector3.RIGHT, 0.10))
	# the desk
	var tilt := atan2(0.22, 0.48)
	var desk := at * Transform3D(Basis(Vector3.RIGHT, Vector3(0, cos(tilt), sin(tilt)), Vector3(0, -sin(tilt), cos(tilt))), Vector3(0, 1.03, 0.05))
	var on := func(paint: Color, size: Vector3, where: Vector3) -> void:
		fine(h, ShipKit.box(size), desk * Transform3D(Basis.IDENTITY, where), paint, false)
	on.call(DARK, Vector3(0.76, 0.014, 0.44), Vector3(0, 0.002, 0.02))
	on.call(BLACK, Vector3(0.50, 0.03, 0.27), Vector3(-0.09, 0.006, -0.03))
	var scr := MeshInstance3D.new()
	scr.name = "CommandScreen"
	var q := QuadMesh.new()
	q.size = Vector2(0.46, 0.23)
	scr.mesh = q
	up.add_child(scr)
	scr.transform = desk * Transform3D(Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP), Vector3(-0.09, 0.0225, -0.03))
	scr.material_override = RoomScreens.screen_material(2, COOL, 4.0, 2.0)
	var caps := []
	for i in 8:
		caps.append([Vector2((i - 3.5) * 0.060, 0), Vector2(0.044, 0.034), OPEN if i % 3 == 0 else CAP, i * 5 if i % 3 == 0 else -1])
	LampKit.add_keys(h, desk * Transform3D(LampKit.FLAT, Vector3(-0.09, 0.006, 0.17)), LampKit.keys(Vector2(0.51, 0.066), caps))
	var three := []
	for i in 3:
		three.append([Vector2(0, (1 - i) * 0.076), Vector2(0.092, 0.060), [OPEN, IDLE, HOT][i], [35, 29, 23][i]])
	LampKit.add_keys(h, desk * Transform3D(LampKit.FLAT, Vector3(0.28, 0.006, -0.03)), LampKit.keys(Vector2(0.13, 0.26), three))
	# the brig over it
	var foot := at * Transform3D(Basis.IDENTITY, Vector3(0, 1.15, -0.21))
	h.add(RangeKit.round_bar(0.095, 0.035, 24), foot, m(BLACK))
	h.add(arc([Vector2(0.076, 0.016), Vector2(0.076, 0.026), Vector2(0.066, 0.028), Vector2(0.060, 0.020)], 0, 360, 32), foot, m(TRIM), false)
	LampKit.strip(h, foot * Transform3D(Basis.IDENTITY, Vector3(0, 0.024, 0)), Vector3(0.060, 0.010, 0.060), Vector3.ZERO, OPEN, 1.7, {"out": Vector3.UP, "throw": 0.05})
	var plan := foot * Transform3D(Basis(Vector3.RIGHT, 0.62), Vector3(0, 0.27, 0.0))
	var line := air(OPEN, 0.8)
	var floor_of := func(at: Transform3D, r: float, lights: Array, turns: Array) -> void:
		h.add(ghost_ring(r, 0.007, 8, deg_to_rad(22.5)), at, line, false)
		h.add(ghost_ring(r + 0.062, 0.004, 8, deg_to_rad(22.5)), at, line, false)
		for i in turns.size():
			var cell := at * Transform3D(Basis(Vector3.UP, deg_to_rad(float(turns[i])) + PI), Vector3.ZERO)
			h.add(ghost(Vector3(0.064, 0.030, 0.046)), cell * Transform3D(Basis.IDENTITY, Vector3(0, 0.015, r + 0.034)), (lights[i].get_meta("lamp") as Array)[2], false)
	floor_of.call(plan, 0.104, tints, angles)
	h.add(ghost_ring(0.050, 0.005, 32), plan, line, false)
	h.add(ghost_ring(0.030, 0.003, 32), plan, line, false)
	for s in [-1.0, 1.0]:
		h.add(ghost(Vector3(0.004, 0.004, 0.066)), plan * Transform3D(Basis.IDENTITY, Vector3(s * 0.034, 0.002, 0.135)), line, false)
	if not tints2.is_empty():
		floor_of.call(plan * Transform3D(Basis.IDENTITY, Vector3(0, 0.095, 0)), 0.136, tints2, angles2)
	return scr


## The second floor's console: a drum in the middle of the platform. Every cell up
## there has a wedge of its top, on the side the cell is on.
const DRUM_R := 0.40
const DRUM_TILT := 0.20               # its top falls away to the rim

static func drum(h: RangeKit.Heap, x: Transform3D) -> void:
	h.add(arc([Vector2(0.31, 0.0), Vector2(0.31, 0.05), Vector2(0.24, 0.12), Vector2(0.21, 0.30), Vector2(0.21, 0.58), Vector2(0.26, 0.76), Vector2(0.39, 0.88), Vector2(DRUM_R + 0.015, 0.92), Vector2(DRUM_R + 0.015, 0.965), Vector2(DRUM_R, 0.985)], 0, 360, 48), x, m(PLATE))
	h.add(arc([Vector2(0.213, 0.34), Vector2(0.213, 0.40)], 0, 360, 48), x, m(RED), false)
	LampKit.hoop(h, x * Transform3D(LYING, Vector3(0, 0.515, 0)), 0.205, COOL, 1.3, {"out": true, "each": 0.105, "wide": 0.022, "throw": 0.08})
	fine(h, arc([Vector2(DRUM_R, 0.985), Vector2(0.13, 0.985 + (DRUM_R - 0.13) * tan(DRUM_TILT))], 0, 360, 48), x, DARK, false)
	var top := 0.985 + (DRUM_R - 0.13) * tan(DRUM_TILT)
	h.add(arc([Vector2(0.13, top - 0.02), Vector2(0.13, top + 0.03), Vector2(0.115, top + 0.045), Vector2(0.0, top + 0.045)], 0, 360, 32), x, m(BLACK))
	LampKit.hoop(h, x * Transform3D(LYING.rotated(Vector3.RIGHT, PI), Vector3(0, top + 0.044, 0)), 0.080, OPEN, 1.5, {"each": 0.045, "wide": 0.012, "throw": 0.03})
	for i in 8:
		var s := x * Transform3D(Basis(Vector3.UP, deg_to_rad(22.5 + i * 45.0)), Vector3.ZERO) * Transform3D(Basis(Vector3.RIGHT, DRUM_TILT), Vector3(0, 0.985 + (DRUM_R - 0.26) * tan(DRUM_TILT), 0.26))
		box(h, s, Vector3(0.010, 0.012, 0.26), Vector3(0, 0.002, 0), TRIM, Basis.IDENTITY, false)


## One wedge's two keys and the light at the rim that says how its cell is. `x`: its
## frame, +z out to the cell. Returns the middle of it.
static func drum_keys(h: RangeKit.Heap, x: Transform3D, light: Material, keys: Array) -> Vector3:
	var at := func(z: float) -> Transform3D:
		return x * Transform3D(Basis(Vector3.RIGHT, DRUM_TILT), Vector3(0, 0.985 + (DRUM_R - z) * tan(DRUM_TILT), z))
	for i in 2:
		var kx := 0.036 if i == 0 else -0.036
		LampKit.add_keys(h, (at.call(0.218) as Transform3D) * Transform3D(LampKit.FLAT * Basis(Vector3.BACK, PI), Vector3(kx, -0.004, 0)), LampKit.keys(Vector2.ONE * 0.066, [[Vector2.ZERO, Vector2.ONE * 0.046, Color.WHITE, [17, 14][i]]]), keys[i])
	lit(h, at.call(0.380) as Transform3D, Vector3(0.22, 0.014, 0.022), Vector3(0, 0.004, 0), light, 1.3, Basis.IDENTITY, {"out": Vector3.UP, "throw": 0.05})
	return (at.call(0.28) as Transform3D).origin


## The platform: round, `r` wide, `high`, two steps up it at -z.
static func platform(h: RangeKit.Heap, x: Transform3D, r: float, high: float) -> void:
	h.add(arc([Vector2(r + 0.10, 0.0), Vector2(r + 0.10, 0.05), Vector2(r + 0.02, 0.09), Vector2(r + 0.02, high - 0.10), Vector2(r + 0.06, high - 0.06), Vector2(r + 0.06, high - 0.02), Vector2(r + 0.04, high)], 0, 360, 64), x, m(Color("454e59")))
	fine(h, arc([Vector2(r + 0.04, high), Vector2(0.0, high)], 0, 360, 64), x, Color("414a54"))
	# (a line of light under its lip, a band of tread inside it)
	LampKit.hoop(h, x * Transform3D(LYING, Vector3(0, high - 0.115, 0)), r + 0.008, COOL, 1.4, {"out": true, "each": 0.5, "wide": 0.020, "throw": 0.12})
	h.add(arc([Vector2(r - 0.05, high + 0.004), Vector2(r - 0.13, high + 0.004)], 0, 360, 64), x, m(AMBER), false)
	fine(h, arc([Vector2(1.10, high + 0.004), Vector2(0.0, high + 0.004)], 0, 360, 48), x, Color("2a3037"), false)
	for k in [1, 2]:
		var y: float = high * (1.0 - k / 3.0)
		var z: float = -(r + 0.02 + k * 0.30 - 0.15)
		box(h, x, Vector3(1.5, y, 0.34), Vector3(0, y / 2.0, z + 0.02), TRIM)
		box(h, x, Vector3(1.5, 0.02, 0.05), Vector3(0, y + 0.004, z - 0.12), AMBER, Basis.IDENTITY, false)


## What hangs over it: a ring of lamps on three arms, a screen to each cell.
## Returns the screens. `both`: they show it to the outside as well, for who looks
## down on them, and it's [inside, outside].
static func crown(h: RangeKit.Heap, up: Node3D, x: Transform3D, y: float, top: float, angles: Array, both := false, r := 1.75) -> Array:
	h.add(arc([Vector2(r - 0.13, y), Vector2(r + 0.13, y), Vector2(r + 0.19, y + 0.07), Vector2(r + 0.19, y + 0.20), Vector2(r + 0.13, y + 0.27), Vector2(r - 0.13, y + 0.27), Vector2(r - 0.17, y + 0.20), Vector2(r - 0.17, y + 0.05), Vector2(r - 0.13, y)], 0, 360, 48), x, m(Color("3c4550")))
	LampKit.hoop(h, x * Transform3D(LYING, Vector3(0, y + 0.012, 0)), r, COOL, 1.8, {"each": 0.46, "wide": 0.10, "high": 0.030, "collar": 0.014, "throw": 0.0})
	h.add(arc([Vector2(r + 0.196, y + 0.10), Vector2(r + 0.196, y + 0.16)], 0, 360, 48), x, m(RED), false)
	for i in 4:
		var a := deg_to_rad(45.0 + i * 90.0)
		var o := Vector3(sin(a), 0, cos(a))
		rod(h, x, o * r + Vector3(0, y + 0.2, 0), o * (r - 0.55) + Vector3(0, top, 0), 0.05, TRIM)
		h.add(RangeKit.round_bar(0.10, 0.05, 16), x * Transform3D(Basis.IDENTITY, o * (r - 0.55) + Vector3(0, top - 0.03, 0)), m(BLACK))
	var out := []
	for i in angles.size():
		var a := deg_to_rad(angles[i])
		var o := Vector3(sin(a), 0, cos(a))
		var face := x * Transform3D(Basis(Vector3(-cos(a), 0, sin(a)), Vector3.UP, -o) * Basis(Vector3.RIGHT, 0.30), o * (r + 0.02) + Vector3(0, y - 0.21, 0))
		box(h, face, Vector3(0.62, 0.36, 0.06), Vector3(0, 0, -0.035), BLACK)
		box(h, face, Vector3(0.05, 0.16, 0.05), Vector3(0, 0.22, -0.05), TRIM)
		var q := QuadMesh.new()
		q.size = Vector2(0.56, 0.30)
		var s := MeshInstance3D.new()
		s.name = "Over%d" % (i + 1)
		s.mesh = q
		up.add_child(s)
		s.transform = face
		if not both:
			out.append(s)
			continue
		var t := s.duplicate() as MeshInstance3D
		t.name = "Out%d" % (i + 1)
		up.add_child(t)
		t.transform = face * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, -0.07))
		out.append([s, t])
	return out


# ================================================================ round it

## A post in the corner between two cells: `x` at its foot, its face to -z.
static func post(h: RangeKit.Heap, x: Transform3D, wide: float, high: float) -> void:
	var w := wide / 2.0
	var shape := [Vector2(-w, 0.0), Vector2(-w * 0.55, -0.30), Vector2(w * 0.55, -0.30), Vector2(w, 0.0), Vector2(w, 0.35), Vector2(-w, 0.35)]
	var up := Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN)       # (the cut plate stood on end)
	h.add(RangeKit.cut(PackedVector2Array(shape), high), x * Transform3D(up, Vector3(0, high / 2.0, 0)), m(Color("4d5762")))
	var foot := RangeKit.cut(PackedVector2Array(shape.map(func(p): return Vector2(p.x * 1.12, p.y * 1.16))), 0.28)
	h.add(foot, x * Transform3D(up, Vector3(0, 0.14, 0)), m(DARK))
	h.add(foot, x * Transform3D(up, Vector3(0, high - 0.14, 0)), m(DARK))
	# the shields' power goes up it: two conduits, a slot of light between
	box(h, x, Vector3(w * 0.72, high - 0.75, 0.05), Vector3(0, high / 2.0, -0.31), BLACK)
	h.add(LampKit.upright(high - 0.95, HOT, 1.5, {"bar": 0.13, "throw": 0.12, "edge": Vector2(w * 0.36, 9.0), "screws": false}), x * Transform3D(Basis(Vector3.UP, PI), Vector3(0, high / 2.0, -0.325)), null, false)
	for s in [-1.0, 1.0]:
		rod(h, x, Vector3(s * w * 0.27, 0.3, -0.345), Vector3(s * w * 0.27, high - 0.3, -0.345), 0.035, Color("4d4943"))
		for y in [0.62, high * 0.5, high - 0.62]:
			box(h, x, Vector3(0.12, 0.06, 0.09), Vector3(s * w * 0.27, y, -0.345), TRIM)


## Lamps let into the deck from the platform to a cell.
static func lead(h: RangeKit.Heap, x: Transform3D, a: float, b: float, light: ShaderMaterial) -> void:
	LampKit.path(h, x, Vector3(0, 0.012, a), Vector3(0, 0.012, b), light.get_meta("lamp"), 1.1, {"step": 0.36, "bar": Vector2(0.20, 0.034), "throw": 0.2})
