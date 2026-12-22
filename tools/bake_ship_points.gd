extends SceneTree
## Bakes data/ship_points.json: for every ship model, points spread over the
## outside of her hull, so a battle can put gun flashes, hits, fires and burns
## on the plating itself (ShipSkin). Run it again when a ship's model changes:
##   godot --headless --path . --script tools/bake_ship_points.gd
##
## Points are in ship lengths from the middle of the hull, bow = +Z, up = +Y:
## [x, y, z, nx, ny, nz].

const COUNT := 140


func _init() -> void:
	var out := {}
	var kinds: Array = CineKit.SHIPS.keys()
	kinds.append_array(["sat", "comsat", "mines", "ionmines"])
	for kind in kinds:
		var found := _bake(String(kind))
		if not found.is_empty():
			out[kind] = found
			print(kind, ": ", found.size(), " points")
	var f := FileAccess.open("res://data/ship_points.json", FileAccess.WRITE)
	f.store_string("{\n")
	var n := 0
	for k in out:
		n += 1
		f.store_string("\"%s\": %s%s\n" % [k, JSON.stringify(out[k]), "," if n < out.size() else ""])
	f.store_string("}\n")
	f.close()
	quit()


func _bake(kind: String) -> Array:
	var ship := CineKit.ship(kind, 1.0, false, false)
	var parts := []      # [TriangleMesh, to ship space]
	var tris := []       # [a, b, c]
	var areas := PackedFloat32Array()
	var total := 0.0
	var turn := Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)   # bow -Z -> bow +Z
	for mi in ship.find_children("*", "MeshInstance3D", true, false):
		var xf := Transform3D.IDENTITY
		var n: Node = mi
		while n != null and n != ship:
			xf = (n as Node3D).transform * xf
			n = n.get_parent()
		xf = turn * xf
		var mesh: Mesh = mi.mesh
		var tm := mesh.generate_triangle_mesh()
		if tm == null:
			continue
		parts.append([tm, xf])
		var faces := mesh.get_faces()
		for i in range(0, faces.size(), 3):
			var a := xf * faces[i]
			var b := xf * faces[i + 1]
			var c := xf * faces[i + 2]
			total += (b - a).cross(c - a).length() * 0.5
			tris.append([a, b, c])
			areas.append(total)
	ship.free()
	if tris.is_empty():
		return []
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var out := []
	var tries := 0
	while out.size() < COUNT and tries < COUNT * 40:
		tries += 1
		var t: Array = tris[mini(areas.bsearch(rng.randf() * total), tris.size() - 1)]
		var u := rng.randf()
		var v := rng.randf()
		if u + v > 1.0:
			u = 1.0 - u
			v = 1.0 - v
		var p: Vector3 = t[0] + (t[1] - t[0]) * u + (t[2] - t[0]) * v
		var nrm: Vector3 = ((t[2] - t[0]) as Vector3).cross(t[1] - t[0]).normalized()
		if nrm == Vector3.ZERO:
			continue
		# Outside means nothing of the ship is in the way; either face will do.
		var ok := false
		for s in [1.0, -1.0]:
			if not _blocked(parts, p + nrm * s * 0.004, nrm * s):
				nrm *= s
				ok = true
				break
		if not ok:
			continue
		# Spread out: not on top of a point we already have.
		var near := false
		for q in out:
			if p.distance_squared_to(Vector3(q[0], q[1], q[2])) < 0.0009:
				near = true
				break
		if near and tries < COUNT * 25:
			continue
		out.append([snappedf(p.x, 0.001), snappedf(p.y, 0.001), snappedf(p.z, 0.001),
			snappedf(nrm.x, 0.01), snappedf(nrm.y, 0.01), snappedf(nrm.z, 0.01)])
	return out


func _blocked(parts: Array, from: Vector3, dir: Vector3) -> bool:
	for part in parts:
		var inv: Transform3D = (part[1] as Transform3D).affine_inverse()
		var hit: Dictionary = (part[0] as TriangleMesh).intersect_ray(inv * from, (inv.basis * dir).normalized())
		if not hit.is_empty():
			return true
	return false
