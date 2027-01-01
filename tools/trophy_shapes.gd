extends RefCounted
## Shapes for the tool board in the hangar (bake_trophies.gd): steel cut, bent and
## bolted, a droid's pieces, and Bag, which makes one mesh out of all of them.
## Metres; x to your right along the board, y up, z out of it.

const WORN := "worn"           ## the name of a paint that is only a mark: a ribbon along an edge

static var _stuff := {}


## A plain paint: its colour, and how rough and how metallic it is.
static func stuff(col: Color, rough := 0.55, metal := 0.35) -> StandardMaterial3D:
	var key := "%s/%.2f/%.2f" % [col.to_html(), rough, metal]
	if not _stuff.has(key):
		var m := Models.mat(col, metal, rough)
		m.resource_name = "stuff"
		_stuff[key] = m
	return _stuff[key]


## Paint with a picture of its own (TrophyWall.picture), or what a droid wears
## (trophy.gdshader, with its settings).
static func named(what: String, set := {}) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.resource_name = what
	m.set_meta("set", set)
	return m


static func bare() -> StandardMaterial3D:
	return stuff(Color("5b6066"), 0.42)


static func iron() -> StandardMaterial3D:
	return stuff(Color("434b53"), 0.5)


# ================================================================ one mesh out of many

## Puts meshes together by what they're painted with:
##   steel    every plain paint. COLOR: the square root of its colour. UV: rough, metallic
##   worn     ribbons where the paint is off an edge. COLOR as above, much of it in alpha
##   skin:0.. a droid's own paint, its settings in the mesh's "skins"
##   thin     the lamps' arms
##   pic:..   a picture of ours
class Bag:
	extends RefCounted
	var tools := {}
	var skins := []
	var flip := false

	func _tool(key: String) -> SurfaceTool:
		if not tools.has(key):
			tools[key] = SurfaceTool.new()
			(tools[key] as SurfaceTool).begin(Mesh.PRIMITIVE_TRIANGLES)
		return tools[key]

	## Every mesh under a node, seen from `from` above it.
	func take(n: Node, from := Transform3D.IDENTITY) -> void:
		var at := from * (n as Node3D).transform if n is Node3D else from
		if n is MeshInstance3D and (n as MeshInstance3D).mesh != null and (n as MeshInstance3D).visible:
			for s in n.mesh.get_surface_count():
				_surface(n, s, at)
		for c in n.get_children():
			take(c, at)

	func _surface(mi: MeshInstance3D, s: int, at: Transform3D) -> void:
		var mat := mi.get_active_material(s)
		var a := mi.mesh.surface_get_arrays(s)
		var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var ns: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var cs = a[Mesh.ARRAY_COLOR]
		var us = a[Mesh.ARRAY_TEX_UV]
		var idx = a[Mesh.ARRAY_INDEX]
		var nb := at.basis.inverse().transposed()
		var key := String(mat.resource_name) if mat != null else ""
		var col := Color.WHITE
		var how := Vector2(0.55, 0.3)
		if key == WORN:
			col = (mat as StandardMaterial3D).albedo_color
		elif key == "skin":
			var set: Dictionary = placed(mat.get_meta("set"), at)
			var i := skins.find(set)
			if i < 0:
				i = skins.size()
				skins.append(set)
			key = "skin:%d" % i
		elif not key.begins_with("pic:") and not key in ["bulb", "thin"]:
			key = "steel"
			if mat is StandardMaterial3D:
				col = (mat as StandardMaterial3D).albedo_color
				how = Vector2((mat as StandardMaterial3D).roughness, (mat as StandardMaterial3D).metallic)
			elif mat is ShaderMaterial:        # (VetKit.worn)
				var c: Vector3 = mat.get_shader_parameter("col")
				col = Color(c.x, c.y, c.z)
				how = Vector2(mat.get_shader_parameter("rough"), mat.get_shader_parameter("metal"))
		var st := _tool(key)
		var lin := col.srgb_to_linear()
		var n: int = idx.size() if idx != null and idx.size() > 0 else vs.size()
		var turned := at.basis.determinant() < 0.0
		for i in n:
			var k := i if not turned else i - i % 3 + 2 - i % 3
			var v: int = idx[k] if idx != null and idx.size() > 0 else k
			st.set_normal((nb * ns[v]).normalized())
			if key == "steel":
				var shade: float = cs[v].r if cs != null and cs.size() > 0 else 0.86
				st.set_color(Color(sqrt(lin.r * shade), sqrt(lin.g * shade), sqrt(lin.b * shade)))
				st.set_uv(how)
			elif key == WORN:
				st.set_color(Color(sqrt(lin.r), sqrt(lin.g), sqrt(lin.b), col.a))
				st.set_uv(us[v])
			elif key == "bulb":
				st.set_color(cs[v] if cs != null and cs.size() > 0 else Color.WHITE)
			elif us != null and us.size() > 0:
				st.set_uv(us[v])
			if key.begins_with("pic:"):
				st.set_tangent(Plane((at.basis.x).normalized(), 1.0))
			st.add_vertex(at * vs[v])

	## A droid's paint knows where on it the holes are: that turns with the piece.
	static func placed(set: Dictionary, at: Transform3D) -> Dictionary:
		var out := set.duplicate(true)
		var k := pow(absf(at.basis.determinant()), 1.0 / 3.0)
		if out.has("hits"):
			out.hits = (out.hits as Array).map(func(h: Vector4) -> Vector4:
				var p := at * Vector3(h.x, h.y, h.z)
				return Vector4(p.x, p.y, p.z, h.w * k))
			out.hit_n = out.hits.size()
		if out.has("cut"):
			var c: Vector4 = out.cut
			var n := Vector3(c.x, c.y, c.z)
			var p := at * (n * c.w)
			n = (at.basis.inverse().transposed() * n).normalized()
			out.cut = Vector4(n.x, n.y, n.z, n.dot(p))
		if out.has("part"):
			var b := at * (out.part as AABB)
			out.part_lo = b.position
			out.part_hi = b.end
			out.erase("part")
		return out

	func done() -> ArrayMesh:
		var mesh := ArrayMesh.new()
		var keys := tools.keys()
		keys.sort()
		for key: String in keys:
			var st: SurfaceTool = tools[key]
			st.index()
			st.optimize_indices_for_cache()
			st.commit(mesh, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
			mesh.surface_set_name(mesh.get_surface_count() - 1, key)
		mesh.set_meta("skins", skins)
		return mesh


# ================================================================ steel

static func _mesh(up: Node3D, mesh: Mesh, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	up.add_child(mi)
	return mi


static func poly(pts: Array) -> PackedVector2Array:
	return PackedVector2Array(pts.map(func(p: Variant) -> Vector2: return p if p is Vector2 else Vector2(p[0], p[1])))


## A plate cut to a polygon (counter-clockwise), its face at z `face`, `thick`
## deep, its edge ground off. uv: the rect its picture covers.
static func plate(up: Node3D, pts: PackedVector2Array, thick: float, front: Material, side: Material, uv := Rect2(0, 0, 1, 1), face := 0.0, cut := 0.003) -> void:
	var n := pts.size()
	var inner := PackedVector2Array()
	for i in n:
		var a := (pts[i] - pts[(i + n - 1) % n]).normalized()
		var b := (pts[(i + 1) % n] - pts[i]).normalized()
		var na := Vector2(-a.y, a.x)
		var nb := Vector2(-b.y, b.x)
		var m := (na + nb).normalized()
		inner.append(pts[i] + m * (cut / maxf(m.dot(na), 0.3)))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var idx := Geometry2D.triangulate_polygon(inner)
	for i in range(0, idx.size(), 3):
		var t := [inner[idx[i]], inner[idx[i + 1]], inner[idx[i + 2]]]
		if (t[1] - t[0]).cross(t[2] - t[0]) > 0.0:
			t = [t[0], t[2], t[1]]
		for p: Vector2 in t:
			st.set_color(Color(0.82, 0.82, 0.82))
			st.set_normal(Vector3.BACK)
			st.set_uv(Vector2((p.x - uv.position.x) / uv.size.x, 1.0 - (p.y - uv.position.y) / uv.size.y))
			st.add_vertex(Vector3(p.x, p.y, face))
	_mesh(up, st.commit(), front)
	var ss := SurfaceTool.new()
	ss.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in n:
		var j := (i + 1) % n
		var d := (pts[j] - pts[i]).normalized()
		var out := Vector3(d.y, -d.x, 0)
		var rows := [[inner[i], inner[j], face], [pts[i], pts[j], face - cut], [pts[i], pts[j], face - thick]]
		for r in 2:
			var nn := (out + Vector3.BACK).normalized() if r == 0 else out
			var q := [Vector3(rows[r][0].x, rows[r][0].y, rows[r][2]), Vector3(rows[r][1].x, rows[r][1].y, rows[r][2]),
				Vector3(rows[r + 1][1].x, rows[r + 1][1].y, rows[r + 1][2]), Vector3(rows[r + 1][0].x, rows[r + 1][0].y, rows[r + 1][2])]
			for k in [0, 1, 2, 0, 2, 3]:
				ss.set_color(Color.WHITE if r == 0 else Color(0.78, 0.78, 0.78))
				ss.set_normal(nn)
				ss.add_vertex(q[k])
	_mesh(up, ss.commit(), side)


static func box(up: Node3D, size: Vector3, at: Vector3, mat: Material) -> MeshInstance3D:
	var mi := _mesh(up, ShipKit.box(size), mat)
	mi.position = at
	return mi


## A pipe through some points, its bends rounded off.
static func pipe(up: Node3D, pts: Array, r: float, mat: Material, bend := 0.05, sides := 14) -> void:
	var line := PackedVector3Array()
	for i in pts.size():
		if i == 0 or i == pts.size() - 1:
			line.append(pts[i])
			continue
		var p: Vector3 = pts[i]
		var a: Vector3 = p + ((pts[i - 1] as Vector3) - p).limit_length(bend)
		var b: Vector3 = p + ((pts[i + 1] as Vector3) - p).limit_length(bend)
		var steps := 8 if bend > 0.02 else (4 if bend > 0.0 else 0)
		for k in steps + 1:
			var t := k / float(maxi(steps, 1))
			line.append(a.lerp(p, t).lerp(p.lerp(b, t), t))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var side := Vector3.UP
	var rings := []
	for i in line.size():
		var d := (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).normalized()
		if i == 0:
			side = d.cross(Vector3.RIGHT if absf(d.x) < 0.9 else Vector3.UP).normalized()
		side = (side - d * side.dot(d)).normalized()
		var o := d.cross(side)
		var ring := []
		for k in sides:
			var a := TAU * k / sides
			ring.append(side * cos(a) + o * sin(a))
		rings.append(ring)
	for i in line.size() - 1:
		for k in sides:
			var l := (k + 1) % sides
			for q in [[i, k], [i, l], [i + 1, k], [i, l], [i + 1, l], [i + 1, k]]:
				st.set_color(Color(0.9, 0.9, 0.9))
				st.set_normal(rings[q[0]][q[1]])
				st.add_vertex(line[q[0]] + rings[q[0]][q[1]] * r)
	_mesh(up, st.commit(), mat)


## Hexagon heads on washers. at: [[where, size], ...]
static func bolts(up: Node3D, at: Array, mat: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for e in at:
		var k: float = e[1]
		_drum(st, e[0], 0.0145 * k, 0.0, 0.0025 * k, 18, 0.0, 0.0008)
		_drum(st, e[0], 0.0088 * k, 0.0025 * k, 0.0085 * k, 6, rng.randf() * TAU, 0.0016)
	_mesh(up, st.commit(), mat)


static func _drum(st: SurfaceTool, c: Vector3, r: float, z0: float, z1: float, n: int, turn: float, cut: float) -> void:
	for i in n:
		var a := turn + TAU * i / n
		var b := turn + TAU * (i + 1) / n
		var da := Vector3(cos(a), sin(a), 0)
		var db := Vector3(cos(b), sin(b), 0)
		var side := (da + db).normalized()
		var na := side if n < 9 else da
		var nb := side if n < 9 else db
		var quad := func(p: Array, m: Array, col: float) -> void:
			for q in [0, 2, 1, 0, 3, 2]:
				st.set_color(Color(col, col, col))
				st.set_normal(m[q])
				st.add_vertex(c + p[q])
		quad.call([da * r + Vector3(0, 0, z0), db * r + Vector3(0, 0, z0), db * r + Vector3(0, 0, z1 - cut), da * r + Vector3(0, 0, z1 - cut)], [na, nb, nb, na], 0.75)
		var ta := (na + Vector3.BACK).normalized()
		var tb := (nb + Vector3.BACK).normalized()
		quad.call([da * r + Vector3(0, 0, z1 - cut), db * r + Vector3(0, 0, z1 - cut), db * (r - cut) + Vector3(0, 0, z1), da * (r - cut) + Vector3(0, 0, z1)], [ta, tb, tb, ta], 1.0)
		for p in [Vector3.ZERO, db * (r - cut), da * (r - cut)]:
			st.set_color(Color(0.82, 0.82, 0.82))
			st.set_normal(Vector3.BACK)
			st.add_vertex(c + p + Vector3(0, 0, z1))


## Short welds down a seam: a row of ripples each.
static func welds(up: Node3D, x: float, from: float, to: float, n: int, mat: Material) -> void:
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 1.0
	ball.is_hemisphere = true
	ball.radial_segments = 8
	ball.rings = 2
	var rng := RandomNumberGenerator.new()
	rng.seed = int(x * 1000.0) + 99
	for i in n:
		var y := lerpf(from, to, (i + 0.5) / n) + rng.randf_range(-0.02, 0.02)
		var k := rng.randi_range(12, 17)
		for j in k:
			var s := Vector3(rng.randf_range(0.0066, 0.0084), 0.0030, 0.0060)
			if j == 0 or j == k - 1:
				s *= 0.8
			var mi := _mesh(up, ball, mat)
			mi.transform = Transform3D(Basis(Vector3.BACK, rng.randf_range(-0.2, 0.2)) * Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(s), Vector3(x + rng.randf_range(-0.0012, 0.0012), y + (j - k / 2.0) * 0.0040, 0.0002))


## A hook out of the board, its end turned up: a round foot, a rod, a tip.
static func hook(up: Node3D, at: Vector3, out: float, tip := 0.022, r := 0.0048) -> void:
	var n := Node3D.new()
	up.add_child(n)
	n.position = at
	var foot := Node3D.new()
	foot.rotation_degrees.x = 90.0
	n.add_child(foot)
	VetKit.lathe(foot, [[0.0, 0.004], [r + 0.0052, 0.004], [r + 0.0077, 0.0025], [r + 0.0077, 0.0]], bare(), Vector3.ZERO, 18)
	pipe(n, [Vector3.ZERO, Vector3(0, 0, out), Vector3(0, tip, out)], r, bare(), minf(0.012, tip * 0.8), 10)
	VetKit.ball(n, Vector3(0, tip, out), r * 1.04, bare(), 10)


## A flat strip laid along some points, its width along `side`.
static func strap(up: Node3D, pts: Array, side: Vector3, wide: float, mat: Material, thick := 0.003) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := []
	for i in pts.size():
		var d: Vector3 = ((pts[mini(i + 1, pts.size() - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
		var n := side.cross(d).normalized()
		if n.z < 0.0 and absf(n.z) > absf(n.y) or n.y < 0.0 and absf(n.y) >= absf(n.z):
			n = -n
		rows.append([pts[i], n])
	for i in pts.size() - 1:
		for f in [[1.0, 0.0], [0.0, -1.0], [0.0, 1.0]]:
			var q := []
			var nm := []
			for r in [rows[i], rows[i + 1]]:
				if f[0] != 0.0:
					q.append_array([r[0] + r[1] * thick - side * wide / 2.0, r[0] + r[1] * thick + side * wide / 2.0])
					nm.append_array([r[1], r[1]])
				else:
					var s: Vector3 = side * f[1]
					q.append_array([r[0] + r[1] * thick + s * wide / 2.0, r[0] - r[1] * 0.001 + s * wide / 2.0])
					nm.append_array([s, s])
			for t in [[0, 1, 3], [0, 3, 2]]:
				var fn: Vector3 = (q[t[1]] - q[t[0]]).cross(q[t[2]] - q[t[0]])
				var order: Array = t if fn.dot(nm[t[0]]) < 0.0 else [t[0], t[2], t[1]]
				for k in order:
					st.set_color(Color(0.85, 0.85, 0.85) if f[0] != 0.0 else Color.WHITE)
					st.set_normal(nm[k])
					st.add_vertex(q[k])
	_mesh(up, st.commit(), mat)


## Flat and round, its picture on it.
static func disc(up: Node3D, r: float, z: float, mat: Material, n := 48) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in n:
		for a in [-1.0, TAU * (i + 1) / n, TAU * i / n]:
			var p := Vector2.ZERO if a < 0.0 else Vector2(cos(a), sin(a))
			st.set_normal(Vector3.BACK)
			st.set_uv(Vector2(0.5 + p.x * 0.5, 0.5 - p.y * 0.5))
			st.add_vertex(Vector3(p.x * r, p.y * r, z))
	_mesh(up, st.commit(), mat)


static func quad(up: Node3D, size: Vector2, at: Transform3D, mat: Material, uv := Rect2(0, 0, 1, 1)) -> void:
	_mesh(up, RangeKit.quad(size, uv), mat).transform = at


# ================================================================ a droid's pieces

static var _rigs := {}

static func _rig(up: Node, kind: String, commander: bool) -> DroidRig:
	var key := "%s/%s" % [kind, commander]
	if not _rigs.has(key):
		var r := DroidRig.create(commander, false, false, kind)
		r.position = Vector3(0, -400, 0)
		up.add_child(r)
		r.process_mode = Node.PROCESS_MODE_DISABLED
		r.visible = false
		_rigs[key] = r
	return _rigs[key]


## Pieces of a droid as it stands (DroidWreck's names), stiff, in metres, the
## middle of them all at the origin. want: which of their loose parts, by the box
## each is in; from: only what's in front of that z. Each has the picture it's
## painted with as its meta "tex".
static func pieces(up: Node, kind: String, names: Array, want := Callable(), from := -INF, commander := false) -> Node3D:
	var rig := _rig(up, kind, commander)
	var cut := DroidWreck.cut(rig)
	var paints := {}
	for m in rig._model.find_children("*", "MeshInstance3D", true, false):
		paints[String(m.name)] = m
	var to_rig := Transform3D.IDENTITY
	var n: Node = rig._sk
	while n != rig:
		to_rig = (n as Node3D).transform * to_rig
		n = n.get_parent()
	var all := []
	var box := AABB()
	for p in names:
		var bone := rig._sk.find_bone(DroidWreck.VB + String(DroidWreck.PIECES[p][0]))
		var x := to_rig * rig._sk.get_bone_global_rest(bone)
		for s in cut[p].from.size():
			var a: Array = (cut[p].mesh as Mesh).surface_get_arrays(s)
			var vs: PackedVector3Array = x * (a[Mesh.ARRAY_VERTEX] as PackedVector3Array)
			var ns := PackedVector3Array()
			for v: Vector3 in a[Mesh.ARRAY_NORMAL]:
				ns.append((x.basis * v).normalized())
			var src: MeshInstance3D = paints[cut[p].from[s][0]]
			all.append([vs, ns, a[Mesh.ARRAY_TEX_UV], src.get_active_material(int(cut[p].from[s][1]))])
			for v in vs:
				box = AABB(v, Vector3.ZERO) if box == AABB() else box.expand(v)
	var mid := box.get_center()
	var keep := _loose(all, mid, want)
	var out := Node3D.new()
	for s in all.size():
		var o := [PackedVector3Array(), PackedVector3Array(), PackedVector2Array()]
		for t in range(0, all[s][0].size(), 3):
			if not keep.has(Vector2i(s, t)):
				continue
			var got := []
			for c in 3:
				var p := [all[s][0][t + c] - mid, all[s][1][t + c], all[s][2][t + c]]
				var d := (c + 1) % 3
				var q := [all[s][0][t + d] - mid, all[s][1][t + d], all[s][2][t + d]]
				if p[0].z >= from:
					got.append(p)
				if (p[0].z >= from) != (q[0].z >= from):
					var k: float = (from - p[0].z) / (q[0].z - p[0].z)
					got.append([p[0].lerp(q[0], k), p[1].lerp(q[1], k).normalized(), p[2].lerp(q[2], k)])
			for c in range(1, got.size() - 1):
				for e in [got[0], got[c], got[c + 1]]:
					for i in 3:
						o[i].append(e[i])
		if o[0].is_empty():
			continue
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = o[0]
		arr[Mesh.ARRAY_NORMAL] = o[1]
		arr[Mesh.ARRAY_TEX_UV] = o[2]
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		var tex := (all[s][3] as BaseMaterial3D).albedo_texture
		_mesh(out, am, null).set_meta("tex", tex.resource_path if tex != null else "")
	return out


## Which triangles belong to a loose part that's wanted: {(surface, corner): true}
static func _loose(all: Array, mid: Vector3, want: Callable) -> Dictionary:
	var root := {}
	var find := func(k: Vector3i) -> Vector3i:
		while root[k] != k:
			root[k] = root[root[k]]
			k = root[k]
		return k
	var tris := []
	for s in all.size():
		var vs: PackedVector3Array = all[s][0]
		for t in range(0, vs.size(), 3):
			var ks := []
			for c in 3:
				var k := Vector3i((vs[t + c] * 2000.0).round())
				if not root.has(k):
					root[k] = k
				ks.append(k)
			for c in [1, 2]:
				root[find.call(ks[c])] = find.call(ks[0])
			tris.append([Vector2i(s, t), ks[0]])
	var boxes := {}
	for t in tris:
		var r: Vector3i = find.call(t[1])
		for c in 3:
			var v: Vector3 = all[t[0].x][0][t[0].y + c] - mid
			boxes[r] = (boxes[r] as AABB).expand(v) if boxes.has(r) else AABB(v, Vector3.ZERO)
	var out := {}
	for t in tris:
		if not want.is_valid() or want.call(boxes[find.call(t[1])]):
			out[t[0]] = true
	return out


## Where a line from `from` along `way` first meets it: {at, soft (which way it faces)}, or {}.
static func touch(mi: MeshInstance3D, from: Vector3, way: Vector3) -> Dictionary:
	var best := INF
	var out := {}
	for s in mi.mesh.get_surface_count():
		var a := mi.mesh.surface_get_arrays(s)
		var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var ns: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		for t in range(0, vs.size(), 3):
			var hit = Geometry3D.ray_intersects_triangle(from, way, vs[t], vs[t + 1], vs[t + 2])
			if hit != null and from.distance_to(hit) < best:
				best = from.distance_to(hit)
				var soft := (ns[t] + ns[t + 1] + ns[t + 2]).normalized()
				out = {"at": hit, "soft": soft if soft.dot(way) < 0.0 else -soft}
	return out


## The paint off its sharp outer edges: a ribbon down both sides of each
## (edge.gdshader leaves most of it out again). above: none lower than that.
static func edges(mi: MeshInstance3D, wide: float, much: float, col: Color, from_deg: float, above := -INF) -> void:
	var ids := {}
	var sides := {}          # edge -> [[a, b, third, normal], ...]
	for s in mi.mesh.get_surface_count():
		var a := mi.mesh.surface_get_arrays(s)
		var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var ns: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var idx = a[Mesh.ARRAY_INDEX]
		var listed: bool = idx != null and idx.size() > 0
		for t in range(0, idx.size() if listed else vs.size(), 3):
			var p := []
			var k := []
			var soft := Vector3.ZERO
			for c in 3:
				var i: int = idx[t + c] if listed else t + c
				p.append(vs[i])
				soft += ns[i]
				var q := Vector3i((vs[i] * 5000.0).round())
				if not ids.has(q):
					ids[q] = ids.size()
				k.append(ids[q])
			if k[0] == k[1] or k[1] == k[2] or k[0] == k[2]:
				continue
			var n: Vector3 = (p[1] - p[0]).cross(p[2] - p[0]).normalized()
			if n.dot(soft) < 0.0:
				n = -n
			for c in 3:
				var j := (c + 1) % 3
				var key := mini(k[c], k[j]) * 1000000 + maxi(k[c], k[j])
				if not sides.has(key):
					sides[key] = []
				sides[key].append([p[c], p[j], p[(c + 2) % 3], n])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lim := cos(deg_to_rad(from_deg))
	for key in sides:
		var e: Array = sides[key]
		if e.size() != 2 or (e[0][3] as Vector3).dot(e[1][3]) > lim or ((e[1][2] as Vector3) - e[0][0]).dot(e[0][3]) > -1e-5:
			continue
		if (e[0][0] as Vector3).distance_to(e[0][1]) < 0.0025 or minf(e[0][0].y, e[0][1].y) < above:
			continue
		var mid: Vector3 = ((e[0][3] as Vector3) + e[1][3]).normalized()
		for f in e:
			var a: Vector3 = f[0]
			var b: Vector3 = f[1]
			var way := (b - a).normalized()
			var inw: Vector3 = f[2] - a
			inw -= way * inw.dot(way)
			var w := minf(wide, inw.length() * 0.45)
			inw = inw.normalized() * w
			var off: Vector3 = f[3] * 0.00022
			var q := [[a, 0.0], [b, 0.0], [b + inw, w / wide], [a + inw, w / wide]]
			var turn := ((b - a).cross(inw)).dot(f[3]) < 0.0
			for i in ([0, 1, 2, 0, 2, 3] if turn else [0, 2, 1, 0, 3, 2]):
				st.set_normal((mid * 1.4 + f[3]).normalized())
				st.set_uv(Vector2(0, q[i][1]))
				st.add_vertex(q[i][0] + off)
	var mat := StandardMaterial3D.new()
	mat.resource_name = WORN
	mat.albedo_color = Color(col, much)
	_mesh(mi, st.commit(), mat)
