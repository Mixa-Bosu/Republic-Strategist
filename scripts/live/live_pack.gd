class_name LivePack
extends Node3D
## The pack on a man's back, open: its lid stands up at his left shoulder, and
## what is put in at the top is gone in the dark behind the edge. (Casper, Dec
## 28, about the detonators: "id like it to be that they shove them in a
## backpack".) The pack he wears (Bodygroups "back") is cut along its own top;
## closed again he has his own one back.
##
##   var p := LivePack.of(rig)      null: he has nothing on his back
##   p.opens(true)                  the lid goes up, or down; tick(dt) moves it
##   p.mouth()                      the middle of the opening (world): x to his left, y up out of it, z ahead of him
##   p.whole()                      and his own pack is on his back again

const OPEN := 118.0            # degrees
const TAKES := 0.5
const DEEP := 0.014            # the dark lies that far under the edge

var rig: TrooperRig
var lid := Node3D.new()
var wide := 0.21               # the opening, across and along
var long := 0.19
var open := 0.0
var _want := 0.0
var _mouth := Transform3D.IDENTITY
var _hidden: Array = []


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
	var top := -1.0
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
	# shoulders, nor a tube at the side of it).
	var ups := {}
	var tris := []
	for q in parts.size():
		var e: Array = parts[q]
		for i in range(0, (e[2] as PackedInt32Array).size(), 3):
			var p: Array = [e[3] * e[1][e[2][i]], e[3] * e[1][e[2][i + 1]], e[3] * e[1][e[2][i + 2]]]
			var n: Vector3 = (p[2] - p[0]).cross(p[1] - p[0])
			var area := n.length() * 0.5
			var c: Vector3 = (p[0] + p[1] + p[2]) / 3.0
			if area > 0.00002 and n.normalized().y > 0.6 and c.y > 0.24 and c.z < 0.03 and c.z > -0.21:
				tris.append([q, i, c, area])
				var k := roundi(c.y / 0.03)
				ups[k] = float(ups.get(k, 0.0)) + area
	var whole_ := 0.0
	for e in tris:
		whole_ += e[3]
	if whole_ < 0.004:
		return
	# (from its lowest big piece up)
	var low := 1.0e9
	for k: int in ups:
		if ups[k] > whole_ * 0.08:
			low = minf(low, k * 0.03 - 0.018)
	var is_lid := {}
	var box := AABB()
	for e in tris:
		if (e[2] as Vector3).y < low:
			continue
		if e[3] > 0.00025:
			box = AABB(e[2], Vector3.ZERO) if is_lid.is_empty() else box.expand(e[2])
		is_lid[Vector2i(e[0], e[1])] = true
	box = box.grow(0.012)
	lid.position = Vector3(box.end.x, box.end.y - 0.02, box.get_center().z)
	add_child(lid)
	var inside := Models.mat(Color("15171a"), 0.0, 1.0).duplicate() as StandardMaterial3D
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color("060708")
	dark.roughness = 1.0
	dark.metallic_specular = 0.0
	var lean := Vector2.ZERO        # how high its top is at the back edge, and at the front
	var front := -1.0
	var back := -1.0
	for q in parts.size():
		var e: Array = parts[q]
		var mine := PackedInt32Array()
		var rest := PackedInt32Array()
		for i in range(0, (e[2] as PackedInt32Array).size(), 3):
			var on := is_lid.has(Vector2i(q, i))
			for j in 3:
				(mine if on else rest).append(e[2][i + j])
				if on:
					var v: Vector3 = e[3] * e[1][e[2][i + j]]
					top = maxf(top, v.y)
					if v.z > box.end.z - 0.03: front = maxf(front, v.y)
					if v.z < box.position.z + 0.03: back = maxf(back, v.y)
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
				# (and its lining)
				var turned := PackedInt32Array()
				for i in range(0, mine.size(), 3):
					turned.append_array([mine[i], mine[i + 2], mine[i + 1]])
				var b: Array = a.duplicate()
				b[Mesh.ARRAY_INDEX] = turned
				var flip: PackedVector3Array = (a[Mesh.ARRAY_NORMAL] as PackedVector3Array).duplicate()
				for i in flip.size():
					flip[i] = -flip[i]
				b[Mesh.ARRAY_NORMAL] = flip
				var l := ArrayMesh.new()
				l.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b)
				var o := MeshInstance3D.new()
				o.mesh = l
				o.material_override = inside
				o.transform = Transform3D(Basis.IDENTITY, Vector3(0, -0.004, 0)) * n.transform
				lid.add_child(o)
	lean = Vector2(back, front)
	wide = box.size.x
	long = box.size.z
	var slope := atan2(lean.y - lean.x, long)
	_mouth = Transform3D(Basis(Vector3.RIGHT, -slope), Vector3(box.get_center().x, (lean.x + lean.y) * 0.5, box.get_center().z))
	var hole := MeshInstance3D.new()
	hole.mesh = QuadMesh.new()
	(hole.mesh as QuadMesh).size = Vector2(wide, long / cos(slope))
	hole.material_override = dark
	hole.transform = _mouth * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, -DEEP, 0))
	add_child(hole)


func mouth() -> Transform3D:
	return global_transform * _mouth


func opens(yes: bool) -> void:
	_want = 1.0 if yes else 0.0


## Where one takes hold of the lid (world): the middle of its loose edge.
func edge() -> Vector3:
	return lid.global_transform * Vector3(-wide, 0.0, 0.0)


func tick(dt: float) -> void:
	open = move_toward(open, _want, dt / TAKES)
	lid.rotation.z = -deg_to_rad(OPEN) * TrooperRig.ease(open)


## His own again.
func whole() -> void:
	for mi in _hidden:
		if is_instance_valid(mi):
			(mi as MeshInstance3D).visible = true
	_hidden.clear()
	if rig != null and is_instance_valid(rig):
		ShipHands.on_rig(rig).drop(self)
	queue_free()
