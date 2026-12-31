class_name VetPortPile
extends RefCounted
## A heap of shapes that ends up as one mesh. A street has a few thousand
## little boxes, rods and shards; as nodes that would be slow to build and
## slow to draw. Here every shape goes straight into the lists of one mesh, in
## the paint it was asked for, and commit() makes a single thing of them.
##
## A paint is [colour, Vector2(roughness, metal), Vector2(light it gives off,
## kind)], see VetPortKit.paint(). kind 1 is crystal. Everything is placed
## through `at`, so a shop is built round its own doorstep and then put
## somewhere.

var at := Transform3D.IDENTITY
var v := PackedVector3Array()
var n := PackedVector3Array()
var ix := PackedInt32Array()
var runs: Array = []                 # [how many corners, colour, uv, uv2]
var whole: Array = []                # [mesh, where]: meshes that were made before

static var _s := PackedVector3Array()     # the corners of a box: which way each lies ...
static var _in := PackedVector3Array()    # ... and which of its sides are drawn in by the bevel
static var _nn := PackedVector3Array()
static var _plain := PackedInt32Array()
static var _bevel := PackedInt32Array()


func _init() -> void:
	if _s.is_empty():
		_learn_box()


## A box has 24 corners, four to a side. Drawn in a little from the edges, with
## the gaps closed, the same 24 make a bevelled one.
static func _learn_box() -> void:
	var axes := [Vector3.RIGHT, Vector3.UP, Vector3.BACK]
	for a in 3:
		for s: float in [-1.0, 1.0]:
			for sb: float in [-1.0, 1.0]:
				for sc: float in [-1.0, 1.0]:
					_s.append(axes[a] * s + axes[(a + 1) % 3] * sb + axes[(a + 2) % 3] * sc)
					_in.append(axes[(a + 1) % 3] + axes[(a + 2) % 3])
					_nn.append(axes[a] * s)
	var face := func(to: PackedInt32Array, q: Array, out: Vector3) -> void:
		var p := q.map(func(i): return _s[i] * (Vector3.ONE - _in[i] * 0.3))
		if ((p[1] - p[0]) as Vector3).cross(p[2] - p[0]).dot(out) > 0.0:
			q.reverse()
		for i in range(1, q.size() - 1):
			to.append_array([q[0], q[i], q[i + 1]])
	for f in 6:
		face.call(_plain, [f * 4, f * 4 + 1, f * 4 + 3, f * 4 + 2], _nn[f * 4])
	_bevel = _plain.duplicate()
	var find := func(nor: Vector3, s: Vector3) -> int:
		for i in 24:
			if _nn[i] == nor and _s[i] == s:
				return i
		return -1
	for a in 3:
		for s: float in [-1.0, 1.0]:
			for t: float in [-1.0, 1.0]:
				var na: Vector3 = axes[a] * s
				var nb: Vector3 = axes[(a + 1) % 3] * t
				var c: Vector3 = axes[(a + 2) % 3]
				face.call(_bevel, [find.call(na, na + nb - c), find.call(na, na + nb + c), find.call(nb, na + nb + c), find.call(nb, na + nb - c)], na + nb)
	for x: float in [-1.0, 1.0]:
		for y: float in [-1.0, 1.0]:
			for z: float in [-1.0, 1.0]:
				var s := Vector3(x, y, z)
				face.call(_bevel, [find.call(Vector3(x, 0, 0), s), find.call(Vector3(0, y, 0), s), find.call(Vector3(0, 0, z), s)], s)


## Build round another spot until pop(): push(where), shapes, pop(before).
func push(to: Transform3D) -> Transform3D:
	var was := at
	at = at * to
	return was


func pop(was: Transform3D) -> void:
	at = was


func run(count: int, p: Array) -> void:
	if not runs.is_empty():
		var l: Array = runs[-1]
		if l[1] == p[0] and l[2] == p[1] and l[3] == p[2]:
			l[0] += count
			return
	runs.append([count, p[0], p[1], p[2]])


## size: all of it. mid: its middle. rot: degrees. bevel: metres, less than 0 = as it fits.
func box(size: Vector3, mid: Vector3, p: Array, rot := Vector3.ZERO, bevel := -1.0) -> void:
	var h := size * 0.5
	var least := minf(h.x, minf(h.y, h.z))
	var b := minf(0.012, least * 0.35) if bevel < 0.0 else minf(bevel, least * 0.9)
	var bas := at.basis
	if rot != Vector3.ZERO:
		bas = bas * Basis.from_euler(rot * (PI / 180.0))
	var o := at * mid
	var first := v.size()
	for i in 24:
		v.append(o + bas * (_s[i] * (h - _in[i] * b)))
		n.append(bas * _nn[i])
	for i in (_plain if least < 0.014 or bevel == 0.0 else _bevel):
		ix.append(first + i)
	run(24, p)


func rod(a: Vector3, b: Vector3, r: float, p: Array, seg := 8, r2 := -1.0, caps := true) -> void:
	var y := (b - a).normalized()
	var x := y.cross(Vector3.RIGHT if absf(y.x) < 0.9 else Vector3.UP).normalized()
	var z := x.cross(y)
	var top := r if r2 < 0.0 else r2
	var first := v.size()
	for i in seg:
		var g := TAU * i / seg
		var d := x * cos(g) + z * sin(g)
		v.append(at * (a + d * r))
		v.append(at * (b + d * top))
		var nn := at.basis * d
		n.append(nn)
		n.append(nn)
	for i in seg:
		var i0 := first + i * 2
		var i1 := first + ((i + 1) % seg) * 2
		ix.append_array([i0, i1, i0 + 1, i1, i1 + 1, i0 + 1])
	var many := seg * 2
	if caps:
		for e in 2:
			if (r if e == 0 else top) < 0.004:
				continue
			var f := v.size()
			var nn := at.basis * (y if e == 1 else -y)
			for i in seg:
				v.append(v[first + i * 2 + e])
				n.append(nn)
			for i in range(1, seg - 1):
				if e == 1:
					ix.append_array([f, f + i, f + i + 1])
				else:
					ix.append_array([f, f + i + 1, f + i])
			many += seg
	run(many, p)


## Turned on a lathe: [[radius, height], ...]; down the outside is a wall seen
## from outside.
func lathe(line: Array, mid: Vector3, p: Array, seg := 16, bas := Basis.IDENTITY) -> void:
	var xf := at * Transform3D(bas, mid)
	for i in line.size() - 1:
		var d := Vector2(line[i + 1][0] - line[i][0], line[i + 1][1] - line[i][1])
		if d.length() < 0.0001:
			continue
		var out := Vector2(-d.y, d.x).normalized()
		var first := v.size()
		for j in seg + 1:
			var g := TAU * j / seg
			var c := Vector3(sin(g), 0, cos(g))
			var nn := xf.basis * (c * out.x + Vector3(0, out.y, 0))
			v.append(xf * (c * float(line[i][0]) + Vector3(0, line[i][1], 0)))
			v.append(xf * (c * float(line[i + 1][0]) + Vector3(0, line[i + 1][1], 0)))
			n.append(nn)
			n.append(nn)
		for j in seg:
			var a := first + j * 2
			ix.append_array([a, a + 2, a + 1, a + 2, a + 3, a + 1])
		run(seg * 2 + 2, p)


## Four corners, anticlockwise as you look at it. both: it has a back too.
func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, p: Array, both := false) -> void:
	var nn := (at.basis * (b - a).cross(d - a)).normalized()
	for side in (2 if both else 1):
		var f := v.size()
		for q in [a, b, c, d]:
			v.append(at * q)
			n.append(nn if side == 0 else -nn)
		if side == 0:
			ix.append_array([f, f + 2, f + 1, f, f + 3, f + 2])
		else:
			ix.append_array([f, f + 1, f + 2, f, f + 2, f + 3])
	run(8 if both else 4, p)


## A skin over rings of the same number of points, smooth all over; it finds
## out by itself which side is outside. caps: 1 the first ring closed, 2 the
## last, 3 both.
func loft(rings: Array, p: Array, closed := true, both := false, caps := 0) -> void:
	var m: int = rings[0].size()
	var k := rings.size()
	var nor := PackedVector3Array()
	var sum := 0.0
	for i in k:
		var mid := Vector3.ZERO
		for q: Vector3 in rings[i]:
			mid += q / m
		for j in m:
			var l: Vector3 = rings[i][posmod(j - 1, m) if closed else maxi(j - 1, 0)]
			var r: Vector3 = rings[i][(j + 1) % m if closed else mini(j + 1, m - 1)]
			var u: Vector3 = rings[maxi(i - 1, 0)][j]
			var d: Vector3 = rings[mini(i + 1, k - 1)][j]
			var c := (r - l).cross(d - u)
			c = c.normalized() if c.length_squared() > 1e-14 else Vector3.ZERO
			nor.append(c)
			sum += c.dot((rings[i][j] as Vector3) - mid)
	var flip := sum < 0.0
	for side in (2 if both else 1):
		var f := v.size()
		var s := -1.0 if flip != (side == 1) else 1.0
		for i in k:
			for j in m:
				v.append(at * (rings[i][j] as Vector3))
				n.append((at.basis * nor[i * m + j] * s).normalized())
		for i in k - 1:
			for j in (m if closed else m - 1):
				var a := f + i * m + j
				var b := f + i * m + (j + 1) % m
				if s > 0.0:
					ix.append_array([a, b + m, b, a, a + m, b + m])
				else:
					ix.append_array([a, b, b + m, a, b + m, a + m])
	run(k * m * (2 if both else 1), p)
	for e in 2:
		if not (caps & (1 << e)):
			continue
		var ring: Array = Array(rings[0 if e == 0 else k - 1])
		var next: Array = Array(rings[1 if e == 0 else k - 2])
		var mid := Vector3.ZERO
		var mid2 := Vector3.ZERO
		for j in m:
			mid += ring[j] / m
			mid2 += next[j] / m
		fan(ring, mid - mid2, p)


## A flat face with any outline, seen from `out`.
func fan(ring: Array, out: Vector3, p: Array) -> void:
	var c := Vector3.ZERO
	for j in ring.size():
		c += (ring[j] as Vector3).cross(ring[(j + 1) % ring.size()])
	var fwd := c.dot(out) < 0.0
	var f := v.size()
	var nn := (at.basis * (c if not fwd else -c)).normalized()
	for q in ring:
		v.append(at * (q as Vector3))
		n.append(nn)
	for j in range(1, ring.size() - 1):
		if fwd:
			ix.append_array([f, f + j, f + j + 1])
		else:
			ix.append_array([f, f + j + 1, f + j])
	run(ring.size(), p)


func ball(mid: Vector3, r: Vector3, p: Array, seg := 12, y0 := -1.0, y1 := 1.0) -> void:
	var rings := []
	var rows := maxi(3, seg / 2)
	for i in rows + 1:
		var g := lerpf(asin(y0), asin(y1), float(i) / rows)
		var ring := PackedVector3Array()
		for j in seg:
			var a := TAU * j / seg
			ring.append(mid + Vector3(sin(a) * cos(g), sin(g), cos(a) * cos(g)) * r)
		rings.append(ring)
	loft(rings, p)


## A cable: through its points, or hanging between two of them.
func cable(pts: Array, r: float, p: Array, sag := 0.0, seg := 5) -> void:
	var line: Array = pts
	if sag > 0.0 and pts.size() == 2:
		line = []
		for i in 13:
			var u := i / 12.0
			line.append((pts[0] as Vector3).lerp(pts[1], u) - Vector3(0, sag * 4.0 * u * (1.0 - u), 0))
	elif pts.size() > 2:
		var c := Curve3D.new()
		for i in pts.size():
			var d: Vector3 = ((pts[mini(i + 1, pts.size() - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)) * 0.2
			c.add_point(pts[i], -d, d)
		line = []
		var many := maxi(4, int(c.get_baked_length() / 0.18))
		for i in many + 1:
			line.append(c.sample_baked(c.get_baked_length() * i / many))
	var rings := []
	for i in line.size():
		var y := ((line[mini(i + 1, line.size() - 1)] as Vector3) - (line[maxi(i - 1, 0)] as Vector3)).normalized()
		var x := y.cross(Vector3(0.31, 0.05, 0.95) if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
		var z := x.cross(y)
		var ring := PackedVector3Array()
		for j in seg:
			var a := TAU * j / seg
			ring.append((line[i] as Vector3) + (x * cos(a) + z * sin(a)) * r)
		rings.append(ring)
	loft(rings, p)


## One shard of crystal: six sides, a slanting point. way: where its tip is
## from its foot.
func shard(foot: Vector3, way: Vector3, r: float, p: Array, rng: RandomNumberGenerator) -> void:
	var y := way.normalized()
	var x := y.cross(Vector3.RIGHT if absf(y.x) < 0.9 else Vector3.UP).normalized()
	var z := x.cross(y)
	var a0 := rng.randf() * TAU
	var tip := foot + way + (x * rng.randf_range(-0.5, 0.5) + z * rng.randf_range(-0.5, 0.5)) * r
	var rows := [[], []]
	for i in 6:
		var a := a0 + TAU * i / 6.0 + rng.randf_range(-0.16, 0.16)
		var d := x * cos(a) + z * sin(a)
		var k := rng.randf_range(0.8, 1.15)
		rows[0].append(foot + d * r * k * 0.78)
		rows[1].append(foot + way * rng.randf_range(0.62, 0.8) + d * r * k)
	for i in 6:
		var q := (i + 1) % 6
		_flat([rows[0][i], rows[0][q], rows[1][q], rows[1][i]], foot + way * 0.4, p)
		_flat([rows[1][i], rows[1][q], tip], foot + way * 0.4, p)


## A flat face, turned away from `from`.
func _flat(q: Array, from: Vector3, p: Array) -> void:
	var c := ((q[1] - q[0]) as Vector3).cross(q[2] - q[0])
	if c.dot((q[0] as Vector3) - from) < 0.0:
		q.reverse()
		c = -c
	var nn := (at.basis * c).normalized()
	var f := v.size()
	for e in q:
		v.append(at * (e as Vector3))
		n.append(nn)
	for i in range(1, q.size() - 1):
		ix.append_array([f, f + i + 1, f + i])
	run(q.size(), p)


## A bunch of them, leaning away from each other.
func shards(foot: Vector3, h: float, many: int, p: Array, rng: RandomNumberGenerator, lean := Vector3.ZERO, thick := 0.13) -> void:
	for i in many:
		var a := TAU * i / maxf(1.0, many) + rng.randf_range(-0.5, 0.5)
		var k := 1.0 if i == 0 else rng.randf_range(0.3, 0.78)
		var out := Vector3(sin(a), 0, cos(a)) * (0.0 if i == 0 else 1.0)
		shard(foot + out * h * rng.randf_range(0.04, 0.14), (Vector3.UP + out * rng.randf_range(0.15, 0.55) + lean).normalized() * h * k, h * k * thick * rng.randf_range(0.75, 1.2), p, rng)


## A tower of the crystal city (for the city's own paint): sides, a slanting
## roof. lit: how many of its windows. big: how much bigger than usual they are.
## Gives back how it leans.
func tower(rng: RandomNumberGenerator, foot: Vector3, r: float, h: float, sides := 6, lean := 0.0, lit := 1.0, big := 1.0, turn := -1.0) -> Basis:
	var a0 := rng.randf() * TAU if turn < 0.0 else turn
	var tip := rng.randf() * TAU
	var tilt := Basis.from_euler(Vector3(rng.randf_range(-lean, lean), 0, rng.randf_range(-lean, lean)))
	var rows := [[], [], []]
	for i in sides:
		var a := a0 + TAU * i / sides
		var out := r * (1.0 + (0.13 if i % 2 else -0.05))
		var d := Vector3(sin(a), 0, cos(a))
		rows[0].append(foot + tilt * (d * out + Vector3(0, -1, 0)))
		rows[1].append(foot + tilt * (d * out * 0.94 + Vector3(0, h - r * 2.1 - cos(a - tip) * r * 0.9, 0)))
		rows[2].append(foot + tilt * (d * out * 0.3 + Vector3(0, h + cos(a - tip) * r * 0.22, 0)))
	var p := [Color(lit, rng.randf(), 0), Vector2.ZERO, Vector2(float(rng.randi() % 997), big)]
	var mid := foot + tilt * Vector3(0, h * 0.4, 0)
	for j in 2:
		for i in sides:
			var q := (i + 1) % sides
			_flat([rows[j][i], rows[j][q], rows[j + 1][q], rows[j + 1][i]], mid, p)
	_flat(rows[2], mid, p)
	return tilt


func is_empty() -> bool:
	return v.is_empty() and whole.is_empty()


## The lists of the mesh, as ArrayMesh wants them.
func arrays() -> Array:
	var c := PackedColorArray()
	var u := PackedVector2Array()
	var u2 := PackedVector2Array()
	for r: Array in runs:
		var a := PackedColorArray()
		a.resize(r[0])
		a.fill(r[1])
		c.append_array(a)
		var b := PackedVector2Array()
		b.resize(r[0])
		b.fill(r[2])
		u.append_array(b)
		b = PackedVector2Array()
		b.resize(r[0])
		b.fill(r[3])
		u2.append_array(b)
	var o := []
	o.resize(Mesh.ARRAY_MAX)
	o[Mesh.ARRAY_VERTEX] = v
	o[Mesh.ARRAY_NORMAL] = n
	o[Mesh.ARRAY_COLOR] = c
	o[Mesh.ARRAY_TEX_UV] = u
	o[Mesh.ARRAY_TEX_UV2] = u2
	o[Mesh.ARRAY_INDEX] = ix
	return o


func mesh() -> ArrayMesh:
	var m := ArrayMesh.new()
	if not v.is_empty():
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays())
	if not whole.is_empty():
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		if m.get_surface_count() > 0:
			st.append_from(m, 0, Transform3D.IDENTITY)
		for e in whole:
			st.append_from(e[0], 0, e[1])
		m = st.commit()
	return m


## All that another heap holds goes into this one as well.
func take(o: VetPortPile) -> void:
	var from := v.size()
	v.append_array(o.v)
	n.append_array(o.n)
	var at_ := ix.size()
	ix.append_array(o.ix)
	for i in range(at_, ix.size()):
		ix[i] += from
	runs.append_array(o.runs)
	whole.append_array(o.whole)


## Something that was made before, once more over here.
func add(ready: Mesh, where := Transform3D.IDENTITY) -> void:
	whole.append([ready, at * where])


func commit(up: Node3D, mat: Material, shadow := true, called := "Pile") -> MeshInstance3D:
	if is_empty():
		return null
	var mi := MeshInstance3D.new()
	mi.name = called
	mi.mesh = mesh()
	mi.material_override = mat
	if not shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	up.add_child(mi)
	return mi
