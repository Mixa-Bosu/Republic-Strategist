class_name ColdLandYardKit
extends RefCounted
## Many plain shapes in a few meshes, for the walls and things of the yard
## behind Cold Store Nine: say each box, bar and pipe, then commit(). All that
## wear one paint become one draw. Keep one kit for each part of the yard, and no
## part larger than some 20 m: a mesh takes at most eight lamps.
##
##   var k := ColdLandYardKit.new()
##   k.box(ColdLandYardKit.paint("wall"), size, middle)
##   k.shade = false               what comes now throws no shadow (small, or flat on a wall)
##   k.commit(place)

class Bag extends RefCounted:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var i := PackedInt32Array()

const PAINTS := {
	"wall": {"col": Vector3(0.072, 0.086, 0.122), "plate": Vector2(3.5, 1.75), "rough": 0.36, "metal": 0.45},
	"trim": {"col": Vector3(0.125, 0.145, 0.185), "plate": Vector2(2.4, 0.9), "rough": 0.30, "metal": 0.55},
	"deep": {"col": Vector3(0.030, 0.036, 0.052), "plate": Vector2(1.2, 0.6), "rough": 0.55, "metal": 0.2},
	"gate": {"col": Vector3(0.140, 0.158, 0.195), "plate": Vector2(40.0, 0.44), "rough": 0.32, "metal": 0.5},
	"pipe": {"col": Vector3(0.185, 0.205, 0.250), "plate": Vector2(4.0, 40.0), "rough": 0.38, "metal": 0.45},
	"frost": {"col": Vector3(0.300, 0.345, 0.420), "plate": Vector2(2.9, 2.2), "rough": 0.50, "metal": 0.15, "grime": 0.7},
	"iron": {"col": Vector3(0.055, 0.060, 0.074), "plate": Vector2(9.0, 9.0), "rough": 0.55, "metal": 0.4},
}

static var _paints := {}

var shade := true                  ## does it throw a shadow
var tone := Color.WHITE            ## COLOR of the corners (only the buildings further off read it)
var _bags := [{}, {}]


static func paint(which: String) -> ShaderMaterial:
	if not _paints.has(which):
		var p := {"g": load(LiveSet.GRIME)}
		p.merge(PAINTS[which])
		_paints[which] = CineKit.shader_mat(ColdLand.STEEL, p)
	return _paints[which]


## What burns by itself: lamp lines, lenses.
static func lit(col := Color("dbe9ff"), power := 1.0) -> Material:
	var key := "lit %s %.2f" % [col.to_html(), power]
	if not _paints.has(key):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(col.r * power, col.g * power, col.b * power)
		_paints[key] = m
	return _paints[key]


func _bag(mat: Material) -> Bag:
	var d: Dictionary = _bags[0 if shade else 1]
	if not d.has(mat):
		d[mat] = Bag.new()
	return d[mat]


## Four corners, anticlockwise as you look at it.
func quad(mat: Material, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	_quad(_bag(mat), a, b, c, d)


func _quad(g: Bag, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	var n := (b - a).cross(c - a).normalized()
	var o := g.v.size()
	for p: Vector3 in [a, b, c, d]:
		g.v.append(p)
		g.n.append(n)
		g.c.append(tone)
	for q in [0, 2, 1, 0, 3, 2]:
		g.i.append(o + q)


## A box by its middle. rot in degrees. top: how wide and deep its upper end is
## (1, 1: as its foot), push: how far that end is moved in x and z (m).
func box(mat: Material, size: Vector3, at: Vector3, rot := Vector3.ZERO, top := Vector2.ONE, push := Vector2.ZERO) -> void:
	var h := size * 0.5
	var p: Array[Vector3] = [Vector3(-h.x, -h.y, -h.z), Vector3(h.x, -h.y, -h.z), Vector3(h.x, -h.y, h.z), Vector3(-h.x, -h.y, h.z)]
	for i in 4:
		p.append(Vector3(p[i].x * top.x + push.x, h.y, p[i].z * top.y + push.y))
	var b := Basis.IDENTITY if rot == Vector3.ZERO else Basis.from_euler(rot * (PI / 180.0))
	for i in 8:
		p[i] = at + b * p[i]
	var g := _bag(mat)
	_quad(g, p[3], p[2], p[6], p[7])
	_quad(g, p[1], p[0], p[4], p[5])
	_quad(g, p[2], p[1], p[5], p[6])
	_quad(g, p[0], p[3], p[7], p[4])
	_quad(g, p[7], p[6], p[5], p[4])
	_quad(g, p[0], p[1], p[2], p[3])


## A square bar from a to b.
func bar(mat: Material, a: Vector3, b: Vector3, wide: float, high := 0.0) -> void:
	var z := (b - a).normalized()
	var x := (Vector3.UP if absf(z.y) < 0.95 else Vector3.RIGHT).cross(z).normalized() * wide * 0.5
	var y := z.cross(x).normalized() * (high if high > 0.0 else wide) * 0.5
	var g := _bag(mat)
	var p := [a - x - y, a + x - y, a + x + y, a - x + y, b - x - y, b + x - y, b + x + y, b - x + y]
	for f in [[4, 5, 6, 7], [1, 0, 3, 2], [5, 1, 2, 6], [0, 4, 7, 3], [7, 6, 2, 3], [0, 1, 5, 4]]:
		_quad(g, p[f[0]], p[f[1]], p[f[2]], p[f[3]])


## A round pipe from a to b, r wide at a and r2 at b, its ends shut.
func pipe(mat: Material, a: Vector3, b: Vector3, r: float, r2 := -1.0, seg := 12) -> void:
	if r2 < 0.0:
		r2 = r
	var way := (b - a).normalized()
	var x := way.cross(Vector3.RIGHT if absf(way.x) < 0.9 else Vector3.UP).normalized()
	var y := way.cross(x)
	var g := _bag(mat)
	var o := g.v.size()
	for i in seg + 1:
		var t := TAU * i / seg
		var n := x * cos(t) + y * sin(t)
		for q in [a + n * r, b + n * r2]:
			g.v.append(q)
			g.n.append(n)
			g.c.append(tone)
	for i in seg:
		var j := o + i * 2
		for q in [0, 1, 2, 1, 3, 2]:
			g.i.append(j + q)
	for e in [[a, r, -way, 1], [b, r2, way, -1]]:
		if float(e[1]) < 0.01:
			continue
		var m := g.v.size()
		for i in seg:
			var t := TAU * i / seg * float(e[3])
			g.v.append(e[0] + (x * cos(t) + y * sin(t)) * float(e[1]))
			g.n.append(e[2])
			g.c.append(tone)
		for i in range(1, seg - 1):
			for q in [m, m + i, m + i + 1]:
				g.i.append(q)


## A pipe through several points, with a ball of its own width at every corner.
func line(mat: Material, pts: Array, r: float, seg := 12) -> void:
	for i in pts.size() - 1:
		pipe(mat, pts[i], pts[i + 1], r, r, seg)
		if i > 0:
			box(mat, Vector3.ONE * r * 2.5, pts[i])


## A shape turned round an upright line at `at`: [[radius, height], ...] going up its outside.
func turned(mat: Material, at: Vector3, line_: Array, seg := 24) -> void:
	var g := _bag(mat)
	for j in line_.size() - 1:
		var r0 := float(line_[j][0])
		var r1 := float(line_[j + 1][0])
		var y0 := float(line_[j][1])
		var y1 := float(line_[j + 1][1])
		var out := Vector2(y1 - y0, r0 - r1).normalized()
		var o := g.v.size()
		for i in seg + 1:
			var t := TAU * i / seg
			var n := Vector3(sin(t) * out.x, out.y, cos(t) * out.x)
			g.v.append(at + Vector3(sin(t) * r0, y0, cos(t) * r0))
			g.v.append(at + Vector3(sin(t) * r1, y1, cos(t) * r1))
			for q in 2:
				g.n.append(n)
				g.c.append(tone)
		for i in seg:
			var m := o + i * 2
			for q in [0, 1, 2, 1, 3, 2]:
				g.i.append(m + q)


## A rail: posts every `every` metres and two bars.
func rail(mat: Material, a: Vector3, b: Vector3, high := 1.05, every := 1.9) -> void:
	var n := maxi(1, roundi(a.distance_to(b) / every))
	for i in n + 1:
		var q := a.lerp(b, float(i) / n)
		bar(mat, q, q + Vector3(0, high, 0), 0.055)
	for u: float in [0.52, 1.0]:
		bar(mat, a + Vector3(0, high * u, 0), b + Vector3(0, high * u, 0), 0.06)


## A cable that hangs from a to b.
func hang(mat: Material, a: Vector3, b: Vector3, sag: float, r := 0.035, parts := 12) -> void:
	var was := a
	for i in range(1, parts + 1):
		var u := float(i) / parts
		var q := a.lerp(b, u) - Vector3(0, sag * 4.0 * u * (1.0 - u), 0)
		bar(mat, was, q, r * 2.0)
		was = q


func commit(up: Node3D) -> void:
	for s in 2:
		for mat: Material in _bags[s]:
			var g: Bag = _bags[s][mat]
			var m := _mesh(g, mat, up)
			if s == 1 or mat is StandardMaterial3D:
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			m.add_to_group("kit")
	_bags = [{}, {}]


static func _mesh(g: Bag, mat: Material, up: Node3D) -> MeshInstance3D:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = g.v
	arr[Mesh.ARRAY_NORMAL] = g.n
	arr[Mesh.ARRAY_COLOR] = g.c
	arr[Mesh.ARRAY_INDEX] = g.i
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	up.add_child(m)
	return m


## All that kits have put directly under `root`, of one paint and in one quarter
## round `mid`: one mesh. Every lamp with a shadow draws what it shines on once
## more, so a mesh less is three draws less. After one_shadow().
static func melt(root: Node3D, mid: Vector2) -> void:
	var bags := {}
	for m in root.get_children():
		if not m is MeshInstance3D or not m.is_in_group("kit"):
			continue
		var c: Vector3 = (m as MeshInstance3D).mesh.get_aabb().get_center()
		var key := [(m as MeshInstance3D).material_override, 0 if c.z < mid.y else (1 if c.x < mid.x else 2)]
		if not bags.has(key):
			bags[key] = Bag.new()
		var g: Bag = bags[key]
		var a := (m as MeshInstance3D).mesh.surface_get_arrays(0)
		var from := g.v.size()
		g.v.append_array(a[Mesh.ARRAY_VERTEX])
		g.n.append_array(a[Mesh.ARRAY_NORMAL])
		g.c.append_array(a[Mesh.ARRAY_COLOR])
		var ii: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for j in ii.size():
			ii[j] += from
		g.i.append_array(ii)
		root.remove_child(m)
		m.free()
	for key in bags:
		var g: Bag = bags[key]
		_mesh(g, key[0], root).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## All that throws a shadow under `root`, in four meshes that throw it and are
## not seen themselves, one for each quarter round `mid`. A shadow asks for no
## paint, so what was a draw for every paint and every side of every lamp is now
## four. (What moves must not be there yet.)
static func one_shadow(root: Node3D, mid: Vector2) -> void:
	var vs: Array[PackedVector3Array] = []
	var idx: Array[PackedInt32Array] = []
	for i in 4:
		vs.append(PackedVector3Array())
		idx.append(PackedInt32Array())
	var up := root.global_transform.affine_inverse()
	for m: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if m.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_ON or m.mesh == null or m.skin != null:
			continue
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var at := up * m.global_transform
		var c := at * m.mesh.get_aabb().get_center()
		var q := (1 if c.x > mid.x else 0) + (2 if c.z > mid.y else 0)
		for i in m.mesh.get_surface_count():
			var a := m.mesh.surface_get_arrays(i)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var from := vs[q].size()
			vs[q].append_array(at * v)
			var ii := PackedInt32Array()
			if a[Mesh.ARRAY_INDEX] != null:
				ii = a[Mesh.ARRAY_INDEX]
			else:
				ii.resize(v.size())
				for j in v.size():
					ii[j] = j
			for j in ii.size():
				ii[j] += from
			idx[q].append_array(ii)
	for q in 4:
		if idx[q].is_empty():
			continue
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = vs[q]
		arr[Mesh.ARRAY_INDEX] = idx[q]
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		var m := MeshInstance3D.new()
		m.name = "Shadow"
		m.mesh = mesh
		m.material_override = lit()
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		root.add_child(m)
