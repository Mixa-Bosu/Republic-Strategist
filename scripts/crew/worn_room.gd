class_name WornRoom
extends RefCounted
## How far something he holds against himself has to be off him to clear what he
## wears there: pouches, straps, hoses, a holster. Read off the meshes, all of
## them in his own space as he was modelled (metres, x to his left, z ahead).

const CELL := 0.014


## Everything on him that goes with these bones.
static func of_him(rig: TrooperRig, bones: Array) -> PackedVector3Array:
	var sk := rig.skeleton()
	var to_rig := rig.global_transform.affine_inverse() * sk.global_transform
	var out := PackedVector3Array()
	for mi: MeshInstance3D in sk.find_children("*", "MeshInstance3D", true, false):
		if mi.skin == null or mi.mesh == null or not mi.visible:
			continue
		var on := {}
		for i in mi.skin.get_bind_count():
			var nm := mi.skin.get_bind_name(i)
			var b := sk.find_bone(nm) if nm != &"" else mi.skin.get_bind_bone(i)
			if b >= 0 and sk.get_bone_name(b).get_slice("Bip01_", 1) in bones:
				on[i] = to_rig * sk.get_bone_global_rest(b) * mi.skin.get_bind_pose(i)
		if on.is_empty():
			continue
		for s in mi.mesh.get_surface_count():
			var a := mi.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			if a[Mesh.ARRAY_BONES] == null or v.is_empty():
				continue
			var bone: PackedInt32Array = a[Mesh.ARRAY_BONES]
			var weight: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
			var per := bone.size() / v.size()
			for i in v.size():
				var most := i * per
				for k in range(most + 1, most + per):
					if weight[k] > weight[most]:
						most = k
				if on.has(bone[most]):
					out.append(on[bone[most]] * v[i])
	return out


## All of a thing that lies `at` there.
static func of_thing(thing: Node3D, at: Transform3D) -> PackedVector3Array:
	var out := PackedVector3Array()
	var inv := thing.global_transform.affine_inverse()
	for mi: MeshInstance3D in thing.find_children("*", "MeshInstance3D", true, false) + ([thing] if thing is MeshInstance3D else []):
		if mi.mesh != null and mi.visible:
			var x := at * inv * mi.global_transform
			for s in mi.mesh.get_surface_count():
				out.append_array(x * (mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX] as PackedVector3Array))
	return out


## Metres the thing has to go that way until none of him is in it.
static func off(him: PackedVector3Array, thing: PackedVector3Array, way: Vector3) -> float:
	var x := way.cross(Vector3.UP if absf(way.y) < 0.9 else Vector3.RIGHT).normalized()
	var y := x.cross(way)
	var near := {}      # square -> the side of the thing that's turned to him
	for p in thing:
		var at := Vector2i(floori(p.dot(x) / CELL), floori(p.dot(y) / CELL))
		near[at] = minf(near.get(at, INF), p.dot(way))
	var most := 0.0
	for p in him:
		var at := Vector2i(floori(p.dot(x) / CELL), floori(p.dot(y) / CELL))
		if near.has(at):
			most = maxf(most, p.dot(way) - float(near[at]))
	return most
