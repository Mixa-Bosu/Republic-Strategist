class_name LockerKit
extends RefCounted
## What stands in the armoury's open lockers: two shelves, a helmet on the top
## one, a pair of boots under the lower one, the carbine between them and a small
## lamp under the lid. Nobody's own gear, just spares in the company's paint.

const TOP := 1.50                    # the shelves
const LOW := 0.47
const FLOOR := 0.114
const BACK := -0.173
const DEEP := Vector3(0.49, 0.02, 0.26)
const HINGE := Vector3(0.243, 0, 0.243)
const SHELF := Vector3(0, 0, -0.035)

## Whose paint and which class, one locker after the other.
const SPARES := [["77", ""], ["", ""], ["77", "medic"]]


static var _halves := []             # the case and the door of the shut one, each a mesh


## A locker with its door open that far (radians). The model that comes open
## stands deeper in the wall and only ajar, so this is the shut one cut in two.
static func opened(lk: Node3D, far: float) -> Node3D:
	var whole := ShipKit.prop(lk, "locker", "LockerShut", Vector3.ZERO)
	if whole == null:
		return null
	var mi: MeshInstance3D = whole if whole is MeshInstance3D else whole.find_children("*", "MeshInstance3D", true, false)[0]
	if _halves.is_empty():
		_halves = _cut(mi.mesh, mi.transform if mi != whole else Transform3D.IDENTITY)
	var paint := mi.get_active_material(0)
	whole.queue_free()
	var door := Node3D.new()
	door.name = "Door"
	lk.add_child(door)
	door.position = HINGE
	door.rotation.y = far
	for i in 2:
		var half := MeshInstance3D.new()
		half.mesh = _halves[i]
		half.material_override = paint
		(door if i == 1 else lk).add_child(half)
		if i == 1:
			half.position = -HINGE
	return door


## The mesh's triangles in two heaps: the door is what lies in front.
static func _cut(mesh: Mesh, x: Transform3D) -> Array:
	var a := mesh.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	# (which corners hang together: each one's root)
	var up := PackedInt32Array()
	var same := {}
	var id := PackedInt32Array()
	for p in v:
		var k := p.snapped(Vector3.ONE * 0.0005)
		if not same.has(k):
			same[k] = up.size()
			up.append(up.size())
		id.append(same[k])
	var root := func(i: int) -> int:
		while up[i] != i:
			up[i] = up[up[i]]
			i = up[i]
		return i
	var back := {}               # root -> how far back it goes
	for t in range(0, ix.size(), 3):
		for k in [1, 2]:
			up[root.call(id[ix[t + k]])] = root.call(id[ix[t]])
	for i in ix:
		var r: int = root.call(id[i])
		back[r] = minf(float(back.get(r, INF)), (x * v[i]).z)
	var heaps := [PackedInt32Array(), PackedInt32Array()]
	for t in range(0, ix.size(), 3):
		heaps[1 if back[root.call(id[ix[t]])] > 0.2 else 0].append_array([ix[t], ix[t + 1], ix[t + 2]])
	return heaps.map(func(h: PackedInt32Array) -> ArrayMesh:
		var out := ArrayMesh.new()
		var b := a.duplicate()
		b[Mesh.ARRAY_INDEX] = h
		var st := SurfaceTool.new()
		st.create_from_arrays(b)
		var moved := SurfaceTool.new()
		moved.append_from(st.commit(), 0, x)
		return moved.commit(out))


## lk: an open locker, its door to z+. n: which one of them it is.
static func fill(lk: Node3D, n: int) -> void:
	var steel := ShipKit.metal(Color("5a636d"), 0.3, 0.55, "satin")
	for y in [TOP, LOW]:
		RoomDressing._box(lk, DEEP, SHELF + Vector3(0, y, 0), steel)
		# (a lip along the front, so nothing slides out when she turns)
		RoomDressing._box(lk, Vector3(DEEP.x, 0.034, 0.006), SHELF + Vector3(0, y + 0.007, DEEP.z / 2.0), steel)
	LampKit.on(lk, Vector3(0.40, 0.016, 0.03), Vector3(0, 1.985, 0.17), Color("e8f2ff"), 1.5, {"out": Vector3.DOWN})
	var spare: Array = SPARES[n % SPARES.size()]
	var look := TrooperRig.look_for(CineBrief.plain(spare[0]).merged({"role": spare[1]}, true))
	var hat := TrooperRig.off_him(1.8, look, "helmet")
	if hat != null:
		lk.add_child(hat)
		hat.position = Vector3(0, TOP + 0.01, -0.03)
		hat.rotation.y = [0.14, -0.22, 0.05][n % 3]
	var pair := EmptyBeds.boots(look)
	for i in pair.size():
		var b := MeshInstance3D.new()
		b.mesh = pair[i].mesh
		for s in pair[i].mats.size():
			b.set_surface_override_material(s, pair[i].mats[s])
		lk.add_child(b)
		b.position = Vector3(-0.035 + i * 0.07, FLOOR, -0.07)
	# The carbine stands on the lower shelf, its barrel in a clip on the back.
	var gun := RoomDressing.weapon("dc15s")
	if gun != null:
		gun.basis = Basis(Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0))
		var box := Models.bounds(gun, Transform3D.IDENTITY)
		gun.position = Vector3(0.10, LOW + 0.012, BACK + 0.022) - Vector3(box.get_center().x, box.position.y, box.position.z)
		lk.add_child(gun)
	var l := OmniLight3D.new()
	l.omni_range = 1.7
	l.light_energy = 1.15
	l.light_specular = 0.06
	l.light_color = Color("e4efff")
	lk.add_child(l)
	l.position = Vector3(0, 1.40, 0.30)
