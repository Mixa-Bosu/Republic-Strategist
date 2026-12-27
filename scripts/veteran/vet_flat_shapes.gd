class_name VetFlatShapes
extends RefCounted
## The shapes Ferris Odom's flat is made of: soft-edged slabs and cushions,
## ribs and pipes that follow a line, plates with round corners, six-sided
## crystals. Up here nothing has a sharp corner: these are houses for people
## who bump into things in a hurry.
##
## Each takes the node it goes into first, like VetKit's, and gives back the
## mesh, so VetKit.weld() can put them together afterwards.

var _v := PackedVector3Array()
var _n := PackedVector3Array()


## A corner of a surface seen from the side its normals point to.
func tri(a: Vector3, b: Vector3, c: Vector3, na: Vector3, nb: Vector3, nc: Vector3) -> void:
	var g := (b - a).cross(c - a)
	if g.length_squared() < 1e-14:
		return
	if g.dot(na + nb + nc) > 0.0:
		_v.append_array([a, c, b])
		_n.append_array([na, nc, nb])
	else:
		_v.append_array([a, b, c])
		_n.append_array([na, nb, nc])


func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, na: Vector3, nb: Vector3, nc: Vector3, nd: Vector3) -> void:
	tri(a, b, c, na, nb, nc)
	tri(a, c, d, na, nc, nd)


func done(up: Node3D, mat: Material, at := Vector3.ZERO, rot := Vector3.ZERO) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var mesh := ArrayMesh.new()
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _v
	a[Mesh.ARRAY_NORMAL] = _n
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	m.mesh = indexed(mesh)
	m.material_override = mat
	up.add_child(m)
	m.position = at
	m.rotation_degrees = rot
	return m


## The same mesh with its corners listed once. (Put together with a box by
## VetKit.weld(), a mesh without such a list isn't drawn at all.)
static func indexed(mesh: Mesh) -> ArrayMesh:
	var st := SurfaceTool.new()
	for i in mesh.get_surface_count():
		if i == 0:
			st.create_from(mesh, 0)
			st.index()
		else:
			var more := SurfaceTool.new()
			more.create_from(mesh, i)
			more.index()
			st.append_from(more.commit(), 0, Transform3D.IDENTITY)
	return st.commit()


## A shape turned on a lathe. line: [[radius, height], ...]; going down its
## outside, or out over its top, is what you see. both: it has an inside too.
## Where it bends only a little it's round, not edged.
static func lathe(up: Node3D, line: Array, mat: Material, at := Vector3.ZERO, seg := 48, both := false, a0 := 0.0, a1 := 360.0) -> MeshInstance3D:
	var s := VetFlatShapes.new()
	var flat: Array[Vector2] = []
	for i in line.size() - 1:
		var d := Vector2(line[i + 1][0] - line[i][0], line[i + 1][1] - line[i][1]).normalized()
		flat.append(Vector2(-d.y, d.x))
	var soft := func(i: int, j: int) -> Vector2:
		if j < 0 or j >= flat.size() or flat[i].dot(flat[j]) < 0.72:
			return flat[i]
		return (flat[i] + flat[j]).normalized()
	for side in ([1.0, -1.0] if both else [1.0]):
		for i in line.size() - 1:
			var n0: Vector2 = soft.call(i, i - 1)
			var n1: Vector2 = soft.call(i, i + 1)
			for j in seg:
				var c: Array = []
				for e in [[j, 0], [j + 1, 0], [j + 1, 1], [j, 1]]:
					var a := deg_to_rad(lerpf(a0, a1, float(e[0]) / seg))
					var q: Array = line[i + e[1]]
					var n: Vector2 = n0 if e[1] == 0 else n1
					c.append([Vector3(sin(a) * float(q[0]), q[1], cos(a) * float(q[0])), Vector3(sin(a) * n.x, n.y, cos(a) * n.x) * side])
				s.quad(c[0][0], c[1][0], c[2][0], c[3][0], c[0][1], c[1][1], c[2][1], c[3][1])
	return s.done(up, mat, at)


# ================================================================ soft things

## A box with all its edges round. fine: how round they are drawn.
static func pillow(up: Node3D, size: Vector3, r: float, mat: Material, at := Vector3.ZERO, rot := Vector3.ZERO, fine := 3) -> MeshInstance3D:
	var s := VetFlatShapes.new()
	r = minf(r, minf(size.x, minf(size.y, size.z)) * 0.499)
	var h := size * 0.5 - Vector3.ONE * r
	var round: Array = []            # [angle, which side: x, z]
	for q in 4:
		for i in fine + 1:
			round.append([(q + float(i) / fine) * PI * 0.5, 1.0 if q in [0, 1] else -1.0, 1.0 if q in [0, 3] else -1.0])
	round.append([TAU, 1.0, 1.0])
	var high: Array = []
	for q in 2:
		for i in fine + 1:
			high.append([(-1.0 + q + float(i) / fine) * PI * 0.5, -1.0 if q == 0 else 1.0])
	var rows: Array = []
	for e in high:
		var row: Array = []
		for a in round:
			var n := Vector3(sin(a[0]) * cos(e[0]), sin(e[0]), cos(a[0]) * cos(e[0]))
			row.append([n * r + Vector3(h.x * a[1], h.y * e[1], h.z * a[2]), n])
		rows.append(row)
	for y in rows.size() - 1:
		for x in round.size() - 1:
			var a: Array = rows[y][x]
			var b: Array = rows[y][x + 1]
			var c: Array = rows[y + 1][x + 1]
			var d: Array = rows[y + 1][x]
			s.quad(a[0], b[0], c[0], d[0], a[1], b[1], c[1], d[1])
	# (and its lid and its floor)
	for q in [[0, Vector3.DOWN], [rows.size() - 1, Vector3.UP]]:
		var mid := Vector3(0, float(q[1].y) * size.y * 0.5, 0)
		for x in round.size() - 1:
			s.tri(mid, rows[q[0]][x][0], rows[q[0]][x + 1][0], q[1], q[1], q[1])
	return s.done(up, mat, at, rot)


## The line round a plate: w wide, h high, its corners round by c. Each point
## with the way it looks out.
static func _outline(w: float, h: float, c: float, fine := 4) -> Array:
	var out: Array = []
	c = minf(c, minf(w, h) * 0.5)
	for q in 4:
		var mid := Vector2((w * 0.5 - c) * (1.0 if q in [0, 3] else -1.0), (h * 0.5 - c) * (1.0 if q in [0, 1] else -1.0))
		for i in fine + 1:
			var a := (q + float(i) / fine) * PI * 0.5
			var n := Vector2(cos(a), sin(a))
			out.append([mid + n * c, n])
	return out


## A plate that lies on something and looks to +z: w x h, t thick, corners
## round by c, its edge taken off by b.
static func plate(up: Node3D, w: float, h: float, t: float, c: float, b: float, mat: Material, at := Vector3.ZERO, rot := Vector3.ZERO, fine := 4) -> MeshInstance3D:
	var s := VetFlatShapes.new()
	var o := _outline(w, h, c, fine)
	var i_ := _outline(w - b * 2.0, h - b * 2.0, maxf(c - b, 0.002), fine)
	for i in o.size():
		var j := (i + 1) % o.size()
		var a: Vector2 = o[i][0]
		var d: Vector2 = o[j][0]
		var na := Vector3(o[i][1].x, o[i][1].y, 0)
		var nd := Vector3(o[j][1].x, o[j][1].y, 0)
		s.quad(Vector3(a.x, a.y, 0), Vector3(d.x, d.y, 0), Vector3(d.x, d.y, t - b), Vector3(a.x, a.y, t - b), na, nd, nd, na)
		var e: Vector2 = i_[i][0]
		var f: Vector2 = i_[j][0]
		var ka := (na + Vector3.BACK).normalized()
		var kd := (nd + Vector3.BACK).normalized()
		s.quad(Vector3(a.x, a.y, t - b), Vector3(d.x, d.y, t - b), Vector3(f.x, f.y, t), Vector3(e.x, e.y, t), ka, kd, kd, ka)
		s.tri(Vector3(0, 0, t), Vector3(e.x, e.y, t), Vector3(f.x, f.y, t), Vector3.BACK, Vector3.BACK, Vector3.BACK)
	return s.done(up, mat, at, rot)


## A frame round a hole of w x h with round corners: `wide` broad, `deep`
## standing off the wall (+z), its edges round.
static func frame(up: Node3D, w: float, h: float, c: float, wide: float, deep: float, mat: Material, at := Vector3.ZERO, rot := Vector3.ZERO, fine := 5) -> MeshInstance3D:
	var s := VetFlatShapes.new()
	var o := _outline(w, h, c, fine)
	var across := [[0.0, 0.0, -1.0, 0.0], [0.0, deep * 0.7, -1.0, 0.3], [wide * 0.25, deep, -0.3, 1.0], [wide * 0.75, deep, 0.3, 1.0], [wide, deep * 0.7, 1.0, 0.3], [wide, 0.0, 1.0, 0.0]]
	for i in o.size():
		var j := (i + 1) % o.size()
		for k in across.size() - 1:
			var p := []
			for e in [[i, k], [j, k], [j, k + 1], [i, k + 1]]:
				var q: Vector2 = o[e[0]][0]
				var n: Vector2 = o[e[0]][1]
				var x: Array = across[e[1]]
				p.append([Vector3(q.x + n.x * float(x[0]), q.y + n.y * float(x[0]), x[1]), Vector3(n.x * float(x[2]), n.y * float(x[2]), x[3]).normalized()])
			s.quad(p[0][0], p[1][0], p[2][0], p[3][0], p[0][1], p[1][1], p[2][1], p[3][1])
	return s.done(up, mat, at, rot)


# ================================================================ things that follow a line

## `section` ([across, off it], ...) drawn along `pts`. side: which way "across"
## is, the same all along. soft: its section is round, not edged.
static func sweep(up: Node3D, pts: Array, side: Vector3, section: Array, mat: Material, soft := false, ends := false) -> MeshInstance3D:
	var s := VetFlatShapes.new()
	var rows: Array = []
	var offs: Array = []
	for i in pts.size():
		var t := ((pts[mini(i + 1, pts.size() - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
		var n := t.cross(side).normalized()
		offs.append(n)
		var row: Array = []
		for q in section:
			row.append((pts[i] as Vector3) + side * float(q[0]) + n * float(q[1]))
		rows.append(row)
	var norm: Array = []             # of each side of the section
	for k in section.size() - 1:
		var d := Vector2(section[k + 1][0] - section[k][0], section[k + 1][1] - section[k][1]).normalized()
		norm.append(Vector2(-d.y, d.x))
	# (outwards is away from its middle)
	var mid := Vector2.ZERO
	for q in section:
		mid += Vector2(q[0], q[1]) / section.size()
	for k in norm.size():
		var at := (Vector2(section[k][0], section[k][1]) + Vector2(section[k + 1][0], section[k + 1][1])) * 0.5
		if norm[k].dot(at - mid) < 0.0:
			norm[k] = -norm[k]
	for i in pts.size() - 1:
		for k in section.size() - 1:
			var a: Vector2 = norm[k]
			var b: Vector2 = norm[k]
			if soft:
				a = (norm[k] + norm[maxi(k - 1, 0)]).normalized()
				b = (norm[k] + norm[mini(k + 1, norm.size() - 1)]).normalized()
			var u := func(q: Vector2, j: int) -> Vector3: return (side * q.x + (offs[j] as Vector3) * q.y).normalized()
			s.quad(rows[i][k], rows[i][k + 1], rows[i + 1][k + 1], rows[i + 1][k], u.call(a, i), u.call(b, i), u.call(b, i + 1), u.call(a, i + 1))
	if ends:
		for e in [[0, -1.0], [pts.size() - 1, 1.0]]:
			var i: int = e[0]
			var j := 1 if i == 0 else i - 1
			var way := ((pts[i] as Vector3) - (pts[j] as Vector3)).normalized()
			var m := Vector3.ZERO
			for q in rows[i]:
				m += (q as Vector3) / rows[i].size()
			for k in section.size() - 1:
				s.tri(m, rows[i][k], rows[i][k + 1], way, way, way)
	return s.done(up, mat)


## A round section r thick, for a pipe or a bent tube.
static func round_(r: float, fine := 8) -> Array:
	var out: Array = []
	for i in fine + 1:
		var a := TAU * i / fine
		out.append([cos(a) * r, sin(a) * r])
	return out


## Half of one, lying on what it's on.
static func half(r: float, high := -1.0, fine := 6) -> Array:
	var out: Array = []
	for i in fine + 1:
		var a := PI * i / fine
		out.append([cos(a) * r, sin(a) * (r if high < 0.0 else high)])
	return out


## A tube through some points that all lie in one plane; side: across it.
## Its corners are taken round.
static func tube(up: Node3D, pts: Array, side: Vector3, r: float, mat: Material, bend := 0.06, fine := 8) -> MeshInstance3D:
	return sweep(up, bent(pts, bend), side, round_(r, fine), mat, true, true)


## The same line with its corners taken round by r.
static func bent(pts: Array, r: float, fine := 5) -> Array:
	var out: Array = [pts[0]]
	for i in range(1, pts.size() - 1):
		var p: Vector3 = pts[i]
		var a: Vector3 = pts[i - 1]
		var b: Vector3 = pts[i + 1]
		var k := minf(r, minf(p.distance_to(a), p.distance_to(b)) * 0.49)
		var from := p + (a - p).normalized() * k
		var to := p + (b - p).normalized() * k
		for j in fine + 1:
			var u := float(j) / fine
			out.append(from.lerp(p, u).lerp(p.lerp(to, u), u))
	out.append(pts[-1])
	return out


static func hoop(up: Node3D, big: float, r: float, mat: Material, at := Vector3.ZERO, rot := Vector3.ZERO, segs := 36) -> MeshInstance3D:
	var t := TorusMesh.new()
	t.inner_radius = big - r
	t.outer_radius = big + r
	t.rings = segs
	t.ring_segments = 8
	var m := MeshInstance3D.new()
	m.mesh = t
	m.material_override = mat
	up.add_child(m)
	m.position = at
	m.rotation_degrees = rot
	return m


# ================================================================ crystal

## Christophsis's own: six sides, a leaning point.
static func crystal(up: Node3D, at: Vector3, r: float, h: float, mat: Material, rot := Vector3.ZERO, turn := 0.0) -> MeshInstance3D:
	var s := VetFlatShapes.new()
	var tip := h * 0.80
	for i in 6:
		var a := turn + TAU * i / 6.0
		var b := turn + TAU * (i + 1) / 6.0
		var ra := r * (1.0 if i % 2 else 0.86)
		var rb := r * (1.0 if (i + 1) % 2 else 0.86)
		var p := Vector3(cos(a) * ra, 0, sin(a) * ra)
		var q := Vector3(cos(b) * rb, 0, sin(b) * rb)
		var n := Vector3(cos((a + b) * 0.5), 0.08, sin((a + b) * 0.5)).normalized()
		var top := Vector3(r * 0.22, h, r * 0.1)
		var up_a := p * 0.88 + Vector3(0, tip * (0.94 + 0.10 * sin(i * 2.4)), 0)
		var up_b := q * 0.88 + Vector3(0, tip * (0.94 + 0.10 * sin(((i + 1) % 6) * 2.4)), 0)
		s.quad(p, q, up_b, up_a, n, n, n, n)
		var m := (n + Vector3.UP * 0.6).normalized()
		s.tri(up_a, up_b, top, m, m, m)
	return s.done(up, mat, at, rot)
