class_name RangeKit
extends RefCounted
## What the firing range is made with: small makers, the painted marks (all on
## one sheet, assets/range/marks.png) and the heap everything that stands still
## goes into. A room of three thousand boxes and bolts, and the graphics card
## gets a dozen things to draw per bay: what differs only in colour is one paint
## with its colour in the corners.

const AT := "res://assets/range/"
const SHEET := Vector2(2048, 1536)
## Where each mark is on the sheet.
const MARKS := {
	"line": Rect2(0, 2, 2048, 44), "burn_a": Rect2(0, 56, 256, 256), "burn_b": Rect2(264, 56, 256, 256), "burn_c": Rect2(528, 56, 256, 256),
	"black_a": Rect2(792, 56, 256, 256), "black_b": Rect2(1056, 56, 256, 256), "black_c": Rect2(1320, 56, 256, 256), "blob": Rect2(1592, 56, 128, 128),
	"cell": Rect2(1736, 56, 256, 320), "mark_5": Rect2(0, 388, 453, 325), "mark_10": Rect2(461, 388, 617, 328), "mark_15": Rect2(1086, 388, 607, 325),
	"head_10": Rect2(1701, 388, 261, 244), "mark_20": Rect2(0, 726, 668, 329), "lane_1": Rect2(676, 726, 197, 475), "lane_2": Rect2(881, 726, 283, 480),
	"lane_3": Rect2(1172, 726, 282, 485), "head_5": Rect2(1462, 726, 145, 242), "head_15": Rect2(1615, 726, 256, 242), "head_20": Rect2(0, 1220, 297, 244),
	"tag_DC-15S": Rect2(305, 1220, 250, 92), "tag_DC-15A": Rect2(563, 1220, 250, 92), "tag_DC-17": Rect2(821, 1220, 220, 92), "tag_Z-6": Rect2(1049, 1220, 160, 92),
	"tag_E-5": Rect2(1217, 1220, 160, 92), "note": Rect2(320, 1330, 280, 190)
}
## The paints things are put together in: how bright each is at the most (a
## colour is a share of that, kept in eight bits).
const DARK := 0.42
const LIGHT := 1.1
const LIT := 2.0

static var _made := {}


# ================================================================ the heap

class Heap:
	extends RefCounted
	var ends: Array                # where each bay ends, along z
	var tools := {}                # [bay, casts, paint] -> SurfaceTool, or the arrays of a plain paint
	var paints := {}               # paint -> Material

	func _init(bays: Array) -> void:
		ends = bays

	## One mesh, in one paint (null: its own).
	func add(mesh: Mesh, at: Transform3D, mat: Material = null, casts := true) -> void:
		if mesh == null:
			return
		var z := (at * mesh.get_aabb().get_center()).z
		var bay := 0
		while bay < ends.size() and z > float(ends[bay]):
			bay += 1
		for s in mesh.get_surface_count():
			var m := mat if mat != null else mesh.surface_get_material(s)
			var std := m as StandardMaterial3D
			var plain := RangeKit.plain(std)
			if plain != "":
				_plain(mesh, s, at, std, plain, [bay, casts and plain != "lit"])
				continue
			var id := str(m.get_instance_id())
			paints[id] = m
			var key := [bay, casts and (std == null or std.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED), id]
			if not tools.has(key):
				tools[key] = SurfaceTool.new()
			(tools[key] as SurfaceTool).append_from(mesh, s, at)

	func _plain(mesh: Mesh, s: int, at: Transform3D, mat: StandardMaterial3D, plain: String, where: Array) -> void:
		var key := where + [plain]
		if not tools.has(key):
			paints[plain] = RangeKit.paint(plain)
			tools[key] = [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedInt32Array()]
		var o: Array = tools[key]
		var a := mesh.surface_get_arrays(s)
		var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var from: int = o[0].size()
		o[0].append_array(at * vs)
		o[1].append_array(Transform3D(at.basis.inverse().transposed(), Vector3.ZERO) * (a[Mesh.ARRAY_NORMAL] as PackedVector3Array))
		o[2].append_array(RangeKit.shade(mat.albedo_color, plain, a[Mesh.ARRAY_COLOR] if a[Mesh.ARRAY_COLOR] != null and mat.vertex_color_use_as_albedo else PackedColorArray(), vs.size()))
		var idx := PackedInt32Array()
		if a[Mesh.ARRAY_INDEX] == null:
			for i in vs.size():
				idx.append(i)
		else:
			idx = a[Mesh.ARRAY_INDEX]
		var turned := at.basis.determinant() < 0.0
		var next: PackedInt32Array = o[3]
		var n := next.size()
		next.resize(n + idx.size())
		for i in idx.size():
			# (mirrored, its corners go round the other way)
			next[n + i] = from + idx[i if not turned else i - i % 3 + 2 - i % 3]
		o[3] = next

	## Everything under a node that isn't seen through, and away with the node.
	func take(n: Node3D) -> void:
		_take(n, n.transform)
		if n.get_parent() != null:
			n.get_parent().remove_child(n)
		n.free()

	func _take(n: Node3D, at: Transform3D) -> void:
		var mi := n as MeshInstance3D
		if mi != null and mi.mesh != null and mi.visible:
			for s in mi.mesh.get_surface_count():
				var one := mi.mesh
				if one.get_surface_count() > 1:
					one = RangeKit.part(mi.mesh, s)
				add(one, at, mi.get_active_material(s), mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		for c in n.get_children():
			if c is Node3D:
				_take(c, at * (c as Node3D).transform)

	## All of it as one mesh, for something that moves.
	func one() -> ArrayMesh:
		var tmp := Node3D.new()
		var flat := tools
		tools = {}
		for key in flat:
			tools[[0, true, key[2]]] = flat[key] if not tools.has([0, true, key[2]]) else _both(tools[[0, true, key[2]]], flat[key])
		done(tmp)
		var m := (tmp.get_child(0) as MeshInstance3D).mesh as ArrayMesh
		tmp.free()
		return m

	static func _both(a: Variant, b: Variant) -> Variant:
		if a is Array:
			var from: int = a[0].size()
			for k in 3:
				a[k].append_array(b[k])
			var idx: PackedInt32Array = a[3]
			for v in (b[3] as PackedInt32Array):
				idx.append(from + v)
			a[3] = idx
		else:
			(a as SurfaceTool).append_from((b as SurfaceTool).commit(), 0, Transform3D.IDENTITY)
		return a

	## All of it, one mesh to a bay (two: what throws a shadow and what doesn't).
	func done(into: Node3D) -> void:
		var by := {}
		for key in tools:
			var called := "Bay%d%s" % [key[0], "" if key[1] else "Flat"]
			if not by.has(called):
				by[called] = ArrayMesh.new()
			var m: ArrayMesh = by[called]
			if tools[key] is Array:
				var o: Array = tools[key]
				var a := []
				a.resize(Mesh.ARRAY_MAX)
				a[Mesh.ARRAY_VERTEX] = o[0]
				a[Mesh.ARRAY_NORMAL] = o[1]
				a[Mesh.ARRAY_COLOR] = o[2]
				a[Mesh.ARRAY_INDEX] = o[3]
				m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
			else:
				(tools[key] as SurfaceTool).commit(m)
			m.surface_set_material(m.get_surface_count() - 1, paints[key[2]])
		for called in by:
			var mi := MeshInstance3D.new()
			mi.name = called
			mi.mesh = by[called]
			if String(called).ends_with("Flat"):
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			into.add_child(mi)


# ================================================================ its paints

## Which of the plain paints a material can be put in, "" = it stays itself.
static func plain(m: StandardMaterial3D) -> String:
	if m == null or m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
		return ""
	if m.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED:
		return "lit" if m.albedo_texture == null else ""
	if not m.uv1_triplanar or m.uv1_world_triplanar or m.albedo_texture == null or not m.albedo_texture.resource_path.begins_with(ShipKit.SKIN):
		return ""
	var most := maxf(m.albedo_color.r, maxf(m.albedo_color.g, m.albedo_color.b))
	return "dark" if most <= DARK else "light"


static func paint(which: String) -> StandardMaterial3D:
	if _made.has(which):
		return _made[which]
	var m: StandardMaterial3D
	if which == "lit":
		m = StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(LIT, LIT, LIT)
	else:
		m = ShipKit.metal(Color.WHITE, 0.3, 0.58).duplicate()
		m.albedo_color = Color(DARK, DARK, DARK) if which == "dark" else Color(LIGHT, LIGHT, LIGHT)
	m.vertex_color_use_as_albedo = true
	_made[which] = m
	return m


static var _shades := {}
## A colour as a share of its paint's, in every corner. (The corners' own
## shades are kept: an edge is a little brighter.)
static func shade(col: Color, which: String, own: PackedColorArray, n: int) -> PackedColorArray:
	# (plain numbers over plain numbers: the corners' colours go through the same
	# curve as the paint's own)
	var top := LIT if which == "lit" else (DARK if which == "dark" else LIGHT)
	var k := Color(col.r / top, col.g / top, col.b / top)
	var out := PackedColorArray()
	if own.is_empty():
		out.resize(n)
		out.fill(k)
		return out
	out.resize(n)
	for i in n:
		out[i] = Color(k.r * own[i].r, k.g * own[i].g, k.b * own[i].b)
	return out


static var _parts := {}
## One surface of a mesh as a mesh.
static func part(m: Mesh, s: int) -> Mesh:
	var key := "%d/%d" % [m.get_instance_id(), s]
	if not _parts.has(key):
		var o := ArrayMesh.new()
		o.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, m.surface_get_arrays(s))
		o.surface_set_material(0, m.surface_get_material(s))
		_parts[key] = o
	return _parts[key]


## Done making: nothing of this is needed again.
static func clear() -> void:
	_parts.clear()


## The marks' paint: whatever is on the sheet, see-through round it.
static func marks() -> StandardMaterial3D:
	if not _made.has("marks"):
		var s := StandardMaterial3D.new()
		s.albedo_texture = load(AT + "marks.png")
		s.vertex_color_use_as_albedo = true
		s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		s.roughness = 0.85
		s.metallic_specular = 0.25
		s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		_made["marks"] = s
	return _made["marks"]


## Drilled plate.
static func drilled() -> StandardMaterial3D:
	if not _made.has("drilled"):
		var m := StandardMaterial3D.new()
		m.albedo_texture = load(AT + "drilled.jpg")
		m.vertex_color_use_as_albedo = true
		m.metallic = 0.3
		m.roughness = 0.62
		m.metallic_specular = 0.4
		m.normal_enabled = true
		m.normal_texture = load(AT + "drilled_n.jpg")
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		_made["drilled"] = m
	return _made["drilled"]


## Burnt: soot over whatever it's laid on.
static func soot(k := 1.0) -> StandardMaterial3D:
	var key := "soot%.2f" % k
	if not _made.has(key):
		var s := StandardMaterial3D.new()
		s.albedo_texture = load(AT + "soot.png")
		s.albedo_color = Color(1, 1, 1, k)
		s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		s.uv1_triplanar = true
		s.uv1_scale = Vector3.ONE * 2.6
		s.roughness = 0.95
		s.metallic_specular = 0.1
		_made[key] = s
	return _made[key]


# ================================================================ small makers

## A flat piece `size` big facing +z, with a part of a picture on it.
static func quad(size: Vector2, uv: Rect2, col := Color.WHITE) -> ArrayMesh:
	var h := size / 2.0
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-h.x, h.y, 0), Vector3(h.x, h.y, 0), Vector3(h.x, -h.y, 0), Vector3(-h.x, -h.y, 0)])
	a[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK, Vector3.BACK])
	a[Mesh.ARRAY_TANGENT] = PackedFloat32Array([1, 0, 0, 1, 1, 0, 0, 1, 1, 0, 0, 1, 1, 0, 0, 1])
	a[Mesh.ARRAY_TEX_UV] = PackedVector2Array([uv.position, Vector2(uv.end.x, uv.position.y), uv.end, Vector2(uv.position.x, uv.end.y)])
	a[Mesh.ARRAY_COLOR] = PackedColorArray([col, col, col, col])
	a[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


## The way something flat lies: `face` where it looks, `up` its top.
static func lying(face: Vector3, up := Vector3.UP) -> Basis:
	return Basis(up.cross(face), up, face)


## A mark off the sheet, `high` metres tall.
static func mark(h: Heap, name: String, at: Vector3, high: float, face: Vector3, up := Vector3.UP, wide := 0.0, dim := 1.0) -> void:
	var r: Rect2 = MARKS[name]
	var w := wide if wide > 0.0 else high * r.size.x / r.size.y
	h.add(quad(Vector2(w, high), Rect2(r.position / SHEET, r.size / SHEET), Color(dim, dim, dim)), Transform3D(lying(face, up), at + face * 0.004), marks(), false)


## A burn where a bolt went home: which one, how it's turned, how dark.
static func burn(name: String, face: Vector3, size: float, turn: float, k: float) -> Array:
	var r: Rect2 = MARKS[name]
	var up := Vector3.UP if absf(face.y) < 0.9 else Vector3.BACK
	var across := up.cross(face).normalized()
	return [quad(Vector2.ONE * size, Rect2(r.position / SHEET, r.size / SHEET), Color(1, 1, 1, k)), Basis(face, turn) * Basis(across, face.cross(across), face)]


## A plate cut to a shape (x, y), `thick` deep about z 0.
static func cut(points: PackedVector2Array, thick: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tri := Geometry2D.triangulate_polygon(points)
	var h := thick / 2.0
	var area := 0.0
	for i in points.size():
		area += points[i].x * points[(i + 1) % points.size()].y - points[(i + 1) % points.size()].x * points[i].y
	var put := func(ps: Array, n: Vector3, col: Color) -> void:
		var up: Vector3 = (ps[1] - ps[0]).cross(ps[2] - ps[0])
		for i in ([0, 2, 1] if up.dot(n) > 0.0 else [0, 1, 2]):
			st.set_color(col)
			st.set_normal(n)
			st.add_vertex(ps[i])
	for s in [-1.0, 1.0]:
		for i in range(0, tri.size(), 3):
			var ps := []
			for k in 3:
				ps.append(Vector3(points[tri[i + k]].x, points[tri[i + k]].y, h * s))
			put.call(ps, Vector3(0, 0, s), Color(0.8, 0.8, 0.8))
	for i in points.size():
		var a := points[i]
		var b := points[(i + 1) % points.size()]
		var d := (b - a).normalized()
		var n := Vector3(d.y, -d.x, 0) * (1.0 if area > 0.0 else -1.0)
		put.call([Vector3(a.x, a.y, -h), Vector3(b.x, b.y, -h), Vector3(b.x, b.y, h)], n, Color.WHITE)
		put.call([Vector3(a.x, a.y, -h), Vector3(b.x, b.y, h), Vector3(a.x, a.y, h)], n, Color.WHITE)
	st.index()
	return st.commit()


static var _rounds := {}
## A round bar along +y, `r` thick at its foot and `r1` at its top.
static func round_bar(r: float, long: float, sides := 12, r1 := -1.0) -> Mesh:
	var key := "%.4f/%.4f/%d/%.4f" % [r, long, sides, r1]
	if not _rounds.has(key):
		var c := CylinderMesh.new()
		c.top_radius = r if r1 < 0.0 else r1
		c.bottom_radius = r
		c.height = long
		c.radial_segments = sides
		c.rings = 1
		_rounds[key] = c
	return _rounds[key]


## A pipe's quarter turn, from along +z to straight up: `r` thick, `bend` round.
static func elbow(r: float, bend: float) -> ArrayMesh:
	const STEPS := 8
	const SIDES := 32
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in STEPS + 1:
		var a := PI / 2.0 * i / STEPS
		for k in SIDES + 1:
			var b := TAU * k / SIDES
			var n := Vector3(cos(b), 0, 0) + Vector3(0, -cos(a), sin(a)) * sin(b)
			st.set_normal(n)
			st.set_uv(Vector2(float(k) / SIDES, a))
			st.add_vertex(Vector3(0, bend, 0) + Vector3(0, -cos(a), sin(a)) * bend + n * r)
	for i in STEPS:
		for k in SIDES:
			var q := i * (SIDES + 1) + k
			for v in [q, q + 1, q + SIDES + 1, q + 1, q + SIDES + 2, q + SIDES + 1]:
				st.add_index(v)
	return st.commit()


## A cable through some points.
static func cable(pts: PackedVector3Array, r: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 6
	for i in pts.size():
		var d := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var u := d.cross(Vector3.UP).normalized() if absf(d.y) < 0.95 else Vector3.RIGHT
		var v := u.cross(d)
		for k in n + 1:
			var a := TAU * k / n
			var o := u * cos(a) + v * sin(a)
			st.set_color(Color(0.8, 0.8, 0.8))
			st.set_normal(o)
			st.add_vertex(pts[i] + o * r)
	for i in pts.size() - 1:
		for k in n:
			var a := i * (n + 1) + k
			var b := a + n + 1
			for j in [a, b, a + 1, a + 1, b, b + 1]:
				st.add_index(j)
	return st.commit()
