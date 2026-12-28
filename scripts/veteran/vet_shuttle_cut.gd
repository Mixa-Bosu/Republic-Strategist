class_name VetShuttleCut
extends RefCounted
## Cuts a box out of a mesh, and lays a piece of one somewhere else. The attack
## shuttle's bay is one mesh, her flight deck another, and there's no way from
## one to the other in them: VetShuttleWay cuts the doorways with this and
## builds the passage from her own walls.
##
##   var two := VetShuttleCut.split(mesh, box)       [what is inside the box, what is outside], as arrays of one surface
##   VetShuttleCut.lay(two[0], xf)                   the same, moved, stretched or slanted
##   VetShuttleCut.mesh([arrays, ...], material)     one mesh of them

const N := 12        # numbers a corner has: place, normal, tangent, uv


## Her corners, three for each triangle, each a run of N numbers.
static func soup(m: Mesh, s := 0) -> PackedFloat32Array:
	var a := m.surface_get_arrays(s)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var tg: PackedFloat32Array = a[Mesh.ARRAY_TANGENT] if a[Mesh.ARRAY_TANGENT] != null else PackedFloat32Array()
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
	var out := PackedFloat32Array()
	out.resize(ix.size() * N)
	var o := 0
	for i in ix:
		var p := v[i]
		var q := n[i]
		out[o] = p.x; out[o + 1] = p.y; out[o + 2] = p.z
		out[o + 3] = q.x; out[o + 4] = q.y; out[o + 5] = q.z
		if not tg.is_empty():
			for j in 4:
				out[o + 6 + j] = tg[i * 4 + j]
		else:
			out[o + 6] = 1.0; out[o + 9] = 1.0
		out[o + 10] = uv[i].x; out[o + 11] = uv[i].y
		o += N
	return out


## [inside, outside] of the box.
static func split(from: PackedFloat32Array, box: AABB) -> Array:
	var ins := PackedFloat32Array()
	var outs := PackedFloat32Array()
	var lo := box.position
	var hi := box.end
	for t in range(0, from.size(), N * 3):
		var a := Vector3(from[t], from[t + 1], from[t + 2])
		var b := Vector3(from[t + N], from[t + N + 1], from[t + N + 2])
		var c := Vector3(from[t + N * 2], from[t + N * 2 + 1], from[t + N * 2 + 2])
		var least := a.min(b).min(c)
		var most := a.max(b).max(c)
		if least.x >= hi.x or least.y >= hi.y or least.z >= hi.z or most.x <= lo.x or most.y <= lo.y or most.z <= lo.z:
			outs.append_array(from.slice(t, t + N * 3))
			continue
		if least.x >= lo.x and least.y >= lo.y and least.z >= lo.z and most.x <= hi.x and most.y <= hi.y and most.z <= hi.z:
			ins.append_array(from.slice(t, t + N * 3))
			continue
		# Side by side of the box: what lies past it is outside, the rest goes on to the next.
		var poly: Array = [from.slice(t, t + N), from.slice(t + N, t + N * 2), from.slice(t + N * 2, t + N * 3)]
		for ax in 3:
			for side in 2:
				if poly.is_empty():
					break
				var at := lo[ax] if side == 0 else hi[ax]
				var sgn := 1.0 if side == 0 else -1.0
				var keep: Array = []
				var off: Array = []
				for i in poly.size():
					var p: PackedFloat32Array = poly[i]
					var q: PackedFloat32Array = poly[(i + 1) % poly.size()]
					var dp := (p[ax] - at) * sgn
					var dq := (q[ax] - at) * sgn
					if dp >= 0.0:
						keep.append(p)
					if dp <= 0.0:
						off.append(p)
					if dp * dq < 0.0:
						var m := _between(p, q, dp / (dp - dq))
						keep.append(m)
						off.append(m)
				_fan(off, outs)
				poly = keep if keep.size() > 2 else []
		_fan(poly, ins)
	return [ins, outs]


static func _between(p: PackedFloat32Array, q: PackedFloat32Array, k: float) -> PackedFloat32Array:
	var m := PackedFloat32Array()
	m.resize(N)
	for i in N:
		m[i] = lerpf(p[i], q[i], k)
	m[9] = p[9]
	return m


static func _fan(poly: Array, to: PackedFloat32Array) -> void:
	for i in range(1, poly.size() - 1):
		to.append_array(poly[0])
		to.append_array(poly[i])
		to.append_array(poly[i + 1])


## Moved (and stretched, turned or slanted, as xf has it).
static func lay(from: PackedFloat32Array, xf: Transform3D) -> PackedFloat32Array:
	var out := from.duplicate()
	var nb := xf.basis.inverse().transposed()
	for o in range(0, from.size(), N):
		var p := xf * Vector3(from[o], from[o + 1], from[o + 2])
		var q := (nb * Vector3(from[o + 3], from[o + 4], from[o + 5])).normalized()
		var g := (xf.basis * Vector3(from[o + 6], from[o + 7], from[o + 8])).normalized()
		out[o] = p.x; out[o + 1] = p.y; out[o + 2] = p.z
		out[o + 3] = q.x; out[o + 4] = q.y; out[o + 5] = q.z
		out[o + 6] = g.x; out[o + 7] = g.y; out[o + 8] = g.z
	return out


static func mesh(parts: Array, mat: Material) -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var tg := PackedFloat32Array()
	var uv := PackedVector2Array()
	for s: PackedFloat32Array in parts:
		for o in range(0, s.size(), N):
			v.append(Vector3(s[o], s[o + 1], s[o + 2]))
			n.append(Vector3(s[o + 3], s[o + 4], s[o + 5]))
			tg.append(s[o + 6]); tg.append(s[o + 7]); tg.append(s[o + 8]); tg.append(s[o + 9])
			uv.append(Vector2(s[o + 10], s[o + 11]))
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_TANGENT] = tg
	a[Mesh.ARRAY_TEX_UV] = uv
	var m := ArrayMesh.new()
	if v.is_empty():
		return m
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	m.surface_set_material(0, mat)
	return m
