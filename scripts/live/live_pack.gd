class_name LivePack
extends Node3D
## The pack on a man's back, open: its lid is hinged along the side of his neck
## and stands up at the back of his head, and what is put in at the top is gone
## in the dark behind the edge. (Casper, Dec 28, about the detonators: "id like
## it to be that they shove them in a backpack", and "it should open and flip up
## toward the back of the head".) The pack he wears (Bodygroups "back") is cut
## along its own top; closed again he has his own one back.
##
##   var p := LivePack.of(rig)      null: he has nothing on his back
##   p.opens(true)                  the lid goes up, or down; tick(dt) moves it
##   p.mouth()                      the middle of the opening (world): x to his left, y up out of it, z ahead of him
##   p.whole()                      and his own pack is on his back again

const OPEN := 87.0             # degrees: a finger's breadth from the back of his helmet
const TAKES := 0.5
const THICK := 0.012           # the lid
const DEEP := 0.014            # the dark lies that far under the edge

var rig: TrooperRig
var lid := Node3D.new()
var wide := 0.21               # the opening, across and along
var long := 0.19
var open := 0.0
var _falls := 0.0              # its top is that much lower behind than by his neck
var _want := 0.0
var _mouth := Transform3D.IDENTITY
var _hidden: Array = []
var _inner: Array = []         # what is only there while it is open


static func of(r: TrooperRig) -> LivePack:
	if r == null or not r.has_pack():
		return null
	var it := r.take_off("back")
	if it == null:
		return null
	var p := LivePack.new()
	p.rig = r
	p.set_meta("off", it.get_meta("off"))
	p._cut(it)
	it.free()
	if p.lid.get_child_count() == 0:
		p.free()
		return null
	var b := Bodygroups.decode(r.outfit.trim_prefix("clone_unassigned:"))
	for n in r._model.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh != null and mi.visible and Bodygroups.comes_off(mi, b, "back"):
			mi.visible = false
			p._hidden.append(mi)
	r.add_child(p)
	LiveStage.show_up(p)
	ShipHands.on_rig(r).keep(p, func() -> Transform3D: return r.worn_at(p, "back"))
	return p


## Its top is the lid; all the rest stays on his back.
func _cut(it: Node3D) -> void:
	var parts := []
	for mi: MeshInstance3D in it.find_children("*", "MeshInstance3D", true, false):
		var xf := (mi.get_parent() as Node3D).transform * mi.transform
		for s in mi.mesh.get_surface_count():
			var a := mi.mesh.surface_get_arrays(s)
			var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var ix := PackedInt32Array(range(vs.size()))
			if a[Mesh.ARRAY_INDEX] != null and not (a[Mesh.ARRAY_INDEX] as PackedInt32Array).is_empty():
				ix = a[Mesh.ARRAY_INDEX]
			parts.append([a, vs, ix, xf, mi.get_active_material(s)])
	# What faces up, near the top and over the pack itself (not its straps, on his
	# shoulders and before them, nor a tube at the side of it).
	var tris := []
	for q in parts.size():
		var e: Array = parts[q]
		for i in range(0, (e[2] as PackedInt32Array).size(), 3):
			var p: Array = [e[3] * e[1][e[2][i]], e[3] * e[1][e[2][i + 1]], e[3] * e[1][e[2][i + 2]]]
			var n: Vector3 = (p[2] - p[0]).cross(p[1] - p[0])
			var area := n.length() * 0.5
			var c: Vector3 = (p[0] + p[1] + p[2]) / 3.0
			if area > 0.00002 and n.normalized().y > 0.6 and c.y > 0.24 and maxf(p[0].z, maxf(p[1].z, p[2].z)) < 0.012 and c.z > -0.21:
				tris.append([q, i, c, area])
	# ... and all in one piece: the biggest one (an aerial's foot and the caps of
	# its bottles face up as well, and flew off with the lid).
	var up := {}
	var find := func(k: Vector3) -> Vector3:
		while up.get(k, k) != k:
			k = up[k]
		return k
	var corner := func(t: Array, j: int) -> Vector3:
		var e: Array = parts[t[0]]
		return find.call((e[3] * e[1][e[2][int(t[1]) + j]] as Vector3).snapped(Vector3.ONE * 0.001))
	for t: Array in tris:
		up[corner.call(t, 1)] = corner.call(t, 0)
		up[corner.call(t, 2)] = corner.call(t, 0)
	var big := {}
	for t: Array in tris:
		var r: Vector3 = corner.call(t, 0)
		big[r] = float(big.get(r, 0.0)) + float(t[3])
	var top := Vector3.INF
	for r: Vector3 in big:
		if top == Vector3.INF or big[r] > big[top]:
			top = r
	if top == Vector3.INF or big[top] < 0.004:
		return
	var is_lid := {}
	var box := AABB()
	for t: Array in tris:
		if corner.call(t, 0) != top:
			continue
		if is_lid.is_empty():
			box = AABB(t[2], Vector3.ZERO)
		for j in 3:
			box = box.expand(parts[t[0]][3] * parts[t[0]][1][parts[t[0]][2][int(t[1]) + j]])
		is_lid[Vector2i(t[0], t[1])] = true
	add_child(lid)
	var inside := Models.mat(Color("272a2f"), 0.0, 1.0).duplicate() as StandardMaterial3D
	inside.cull_mode = BaseMaterial3D.CULL_DISABLED
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color("060708")
	dark.roughness = 1.0
	dark.metallic_specular = 0.0
	# (how high its top is at the edge by his neck, and at the one behind)
	var front := -1.0
	var back := -1.0
	for v: Vector2i in is_lid:
		var e: Array = parts[v.x]
		for j in 3:
			var c: Vector3 = e[3] * e[1][e[2][v.y + j]]
			if c.z > box.end.z - 0.03: front = maxf(front, c.y)
			if c.z < box.position.z + 0.03: back = maxf(back, c.y)
	var edges := {}
	var face := PackedVector3Array()
	lid.position = Vector3(box.get_center().x, front - THICK, box.end.z)
	for q in parts.size():
		var e: Array = parts[q]
		var mine := PackedInt32Array()
		var rest := PackedInt32Array()
		for i in range(0, (e[2] as PackedInt32Array).size(), 3):
			var on := is_lid.has(Vector2i(q, i))
			for j in 3:
				(mine if on else rest).append(e[2][i + j])
		for g in [[rest, self, Transform3D.IDENTITY], [mine, lid, Transform3D(Basis.IDENTITY, -lid.position)]]:
			if (g[0] as PackedInt32Array).is_empty():
				continue
			var a: Array = (e[0] as Array).duplicate()
			a[Mesh.ARRAY_INDEX] = g[0]
			a[Mesh.ARRAY_BONES] = null
			a[Mesh.ARRAY_WEIGHTS] = null
			var m := ArrayMesh.new()
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
			var n := MeshInstance3D.new()
			n.mesh = m
			n.material_override = e[4]
			n.transform = (g[2] as Transform3D) * (e[3] as Transform3D)
			(g[1] as Node3D).add_child(n)
			if g[1] == lid:
				for i in range(0, mine.size(), 3):
					for j in 3:
						var u: Vector3 = e[3] * e[1][mine[i + j]]
						var v: Vector3 = e[3] * e[1][mine[i + (j + 1) % 3]]
						face.append(u)
						var k := [u.snapped(Vector3.ONE * 0.001), v.snapped(Vector3.ONE * 0.001)]
						if edges.has([k[1], k[0]]):
							edges.erase([k[1], k[0]])
						else:
							edges[k] = [u, v]
	# The cut: the lid is a finger thick and lined; the pack has an edge all round
	# and goes down into the dark.
	var mid := box.get_center()
	var padding := Models.mat(Color("3a3e44"), 0.0, 0.95).duplicate() as StandardMaterial3D
	var wall := Models.mat(Color("22252a"), 0.0, 0.95).duplicate() as StandardMaterial3D
	padding.cull_mode = BaseMaterial3D.CULL_DISABLED
	wall.cull_mode = BaseMaterial3D.CULL_DISABLED
	lid.add_child(_rim(edges.values(), mid, -lid.position, THICK, padding))
	lid.add_child(_flat(face, mid, -lid.position, THICK, inside))
	add_child(_rim(edges.values(), mid, Vector3.ZERO, DEEP, wall))
	add_child(_flat(face, mid, Vector3.ZERO, DEEP, dark))
	for n: Node3D in lid.get_children().slice(-2) + get_children().slice(-2):
		_inner.append(n)
	wide = box.size.x
	long = box.size.z
	_falls = front - back
	var slope := atan2(_falls, long)
	_mouth = Transform3D(Basis(Vector3.RIGHT, -slope), Vector3(box.get_center().x, (front + back) * 0.5, box.end.z - long * 0.5))
	# What he sees of the lid once it stands: a flat pocket, and two straps across it.
	if long > 0.15:
		var under := Node3D.new()
		under.transform = Transform3D(Basis(Vector3.RIGHT, -slope), Vector3(0, -0.007, 0))
		lid.add_child(under)
		_inner.append(under)
		var web := Models.mat(Color("30343a"), 0.0, 0.95)
		VetKit.box(under, Vector3(wide * 0.72, 0.005, long * 0.40), Vector3(0, 0, -long * 0.36), Models.mat(Color("1d2024"), 0.0, 1.0))
		VetKit.box(under, Vector3(wide * 0.72, 0.007, 0.012), Vector3(0, 0, -long * 0.56), web)
		for x: float in [-0.24, 0.24]:
			VetKit.box(under, Vector3(0.018, 0.009, long * 0.62), Vector3(wide * x, 0, -long * 0.46), web)
			VetKit.box(under, Vector3(0.026, 0.012, 0.018), Vector3(wide * x, 0, -long * 0.60), Models.mat(Color("8d949b"), 0.8, 0.4))


## A point of the lid's outline, that much deeper and a little further in (or it
## shows through the cloth).
static func _in(v: Vector3, mid: Vector3, down: float) -> Vector3:
	return v.move_toward(Vector3(mid.x, v.y, mid.z), 0.002 + down * 0.7) + Vector3.DOWN * down


## A strip along those edges, `down` metres high: a cut through cloth and padding.
static func _rim(edges: Array, mid: Vector3, off: Vector3, down: float, mat: Material) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for e: Array in edges:
		var a := _in(e[0], mid, 0.0)
		var b := _in(e[1], mid, 0.0)
		var c := _in(e[1], mid, down)
		var d := _in(e[0], mid, down)
		for v: Vector3 in [a, b, c, a, c, d]:
			st.add_vertex(v + off)
	return _made(st, mat)


## ... and what it ends in, the shape of the lid itself.
static func _flat(face: PackedVector3Array, mid: Vector3, off: Vector3, down: float, mat: Material) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v in face:
		st.add_vertex(_in(v, mid, down) + off)
	return _made(st, mat)


static func _made(st: SurfaceTool, mat: Material) -> MeshInstance3D:
	st.generate_normals()
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = mat
	return m


func mouth() -> Transform3D:
	return global_transform * _mouth


func opens(yes: bool) -> void:
	_want = 1.0 if yes else 0.0


## Where one takes hold of the lid (world): the middle of its loose edge.
func edge() -> Vector3:
	return lid.global_transform * Vector3(0.0, THICK - _falls, -long)


func tick(dt: float) -> void:
	open = move_toward(open, _want, dt / TAKES)
	for n: Node3D in _inner:
		n.visible = open > 0.004         # (shut, nothing of its inside peeps out at a seam)
	lid.rotation.x = deg_to_rad(OPEN) * TrooperRig.ease(open)


## His own again.
func whole() -> void:
	for mi in _hidden:
		if is_instance_valid(mi):
			(mi as MeshInstance3D).visible = true
	_hidden.clear()
	if rig != null and is_instance_valid(rig):
		ShipHands.on_rig(rig).drop(self)
	queue_free()
