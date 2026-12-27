class_name LaatSkids
extends RefCounted
## What a gunship stands on out of doors: two runners under her belly on short
## legs. In the hangar the deck has blocks for her (ShipDecks); on sand there
## was nothing between it and her, and she hung a foot off the ground.
## put(ship): any gunship whose floor is where CineLaat has it.

const X := 0.98                 ## how far out from her middle
const FROM := -3.35             ## the runners' ends along her (her nose is -z)
const TO := 2.75
const WIDE := 0.26
const THICK := 0.045
const LEGS := [-2.7, -0.35, 1.95]
const BELLY := -1.70            ## her underside there
const SINKS := 0.012            ## into the sand


static func put(ship: Node3D, ground := CineHangar.DECK) -> Node3D:
	var root := Node3D.new()
	root.name = "Skids"
	var steel := Models.mat(Color("565b60"), 0.55, 0.52)
	var dark := Models.mat(Color("2c2f33"), 0.4, 0.6)
	for side in [-1.0, 1.0]:
		root.add_child(_runner(side * X, ground - SINKS, steel))
		for z in LEGS:
			_box(root, Vector3(0.13, BELLY - ground + 0.06, 0.30), Vector3(side * X, (BELLY + ground) * 0.5, z), dark, 0.0)
			# (a foot either side of the leg, and a brace in towards her keel)
			_box(root, Vector3(0.20, 0.035, 0.62), Vector3(side * X, ground - SINKS + THICK + 0.0175, z), dark, 0.0)
			_box(root, Vector3(0.05, 0.42, 0.09), Vector3(side * (X - 0.17), (BELLY + ground) * 0.5 + 0.03, z), steel, side * 0.92)
	ship.add_child(root)
	return root


## A long flat runner, its ends turned up out of the sand.
static func _runner(x: float, y: float, mat: Material) -> MeshInstance3D:
	var line := [[FROM - 0.30, 0.19], [FROM - 0.20, 0.10], [FROM - 0.08, 0.03], [FROM + 0.08, 0.0], [TO - 0.08, 0.0], [TO + 0.08, 0.03], [TO + 0.18, 0.09]]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ring := func(e: Array) -> Array:
		var h := WIDE * 0.5
		return [Vector3(x - h, y + e[1], e[0]), Vector3(x + h, y + e[1], e[0]), Vector3(x + h, y + e[1] + THICK, e[0]), Vector3(x - h, y + e[1] + THICK, e[0])]
	var quad := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
		for v in [a, b, c, a, c, d]:
			st.add_vertex(v)
	for i in line.size() - 1:
		var p: Array = ring.call(line[i])
		var q: Array = ring.call(line[i + 1])
		for k in 4:
			var n := (k + 1) % 4
			quad.call(p[k], p[n], q[n], q[k])
	var a: Array = ring.call(line[0])
	var z: Array = ring.call(line[-1])
	quad.call(a[3], a[2], a[1], a[0])
	quad.call(z[0], z[1], z[2], z[3])
	st.generate_normals()
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = mat
	return m


static func _box(root: Node3D, size: Vector3, at: Vector3, mat: Material, lean: float) -> void:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	m.material_override = mat
	m.position = at
	m.rotation.z = lean
	root.add_child(m)
