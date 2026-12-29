extends Node
## The two ends of bake_ridge_blanket.py that need the game (it starts them):
##   STEP=poses   Rook at the set, as triangles in the blanket's own space, for
##                the cloth to be put round
##   STEP=pack    the cloth as a mesh, into the file TO; and prints HIPS for
##                RidgeRadioMan
## DIR is the folder both work in.

const LOOKS := [Vector3(1.2, 1.2, 1.0), Vector3(-1.4, 1.2, 1.0), Vector3(1.2, 1.4, 1.0), Vector3(-1.4, 1.3, 0.6), Vector3(0.0, 0.7, 0.9)]    ## where he may look (in his own space)
const AT_REACH := 1.0          ## metres round his seat: what the blanket could lie on

var dir := OS.get_environment("DIR")
var s: RidgeSet
var bones: Array[Transform3D] = []


func _ready() -> void:
	RenderingServer.render_loop_enabled = false
	seed(3)
	s = (load("res://scripts/ridge/ridge_set.gd") as GDScript).new()
	add_child(s)
	s.set_up()
	s.begin()
	s.set_process(false)
	s.rook._shifts = INF
	s.rook.rig._sk.skeleton_updated.connect(_grab)
	if OS.get_environment("STEP") == "pack":
		_pack()
		await _sits(0.0)
		var hips := _hips()
		await _sits(1.0)
		print("const HIPS := [%s,\n\t%s]" % [_as_code(hips), _as_code(_hips())])
	else:
		await _poses()
	print("DONE")
	get_tree().quit()


func _grab() -> void:
	var sk: Skeleton3D = s.rook.rig._sk
	bones.clear()
	for i in sk.get_bone_count():
		bones.append(sk.global_transform * sk.get_bone_global_pose(i))


## He sits till nothing of him moves any more.
func _sits(pulled: float, looks := Vector3.INF) -> void:
	s.rook.up_to_here = pulled
	s.rook.looks_at = s.rook.rig.global_transform * looks if looks != Vector3.INF else Vector3.INF
	for i in 120:
		s.rook.tick(1.0 / 30.0)
		await get_tree().process_frame


func _hips() -> Transform3D:
	return s.rook.blanket.global_transform.affine_inverse() * s.rook.rig.bone_moved("pelvis")


func _as_code(t: Transform3D) -> String:
	return "Transform3D(%s)" % ", ".join([t.basis.x, t.basis.y, t.basis.z, t.origin].map(func(v: Vector3) -> String: return "Vector3(%.4f, %.4f, %.4f)" % [v.x, v.y, v.z]))


func _poses() -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	await _sits(0.0)
	var up := s.rook.blanket.global_basis.inverse() * Vector3.UP
	FileAccess.open(dir.path_join("up.txt"), FileAccess.WRITE).store_string("%f %f %f\n" % [up.x, up.y, up.z])
	_save("listen", _him(false))
	_save("table", _table())
	var heads := PackedVector3Array()
	for to: Vector3 in LOOKS:
		await _sits(0.0, to)
		heads.append_array(_him(true))
	_save("heads", heads)
	await _sits(1.0)
	_save("pull", _him(false))


func _save(what: String, soup: PackedVector3Array) -> void:
	FileAccess.open(dir.path_join(what + ".bin"), FileAccess.WRITE).store_buffer(soup.to_byte_array())
	print(what, " ", soup.size() / 3, " triangles")


## His model as it's posed, or only his head and his neck.
func _him(only_head: bool) -> PackedVector3Array:
	var rig := s.rook.rig
	var sk := rig._sk
	var to := s.rook.blanket.global_transform.affine_inverse()
	var out := PackedVector3Array()
	for mi: MeshInstance3D in rig.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		for k in mi.mesh.get_surface_count():
			var a := mi.mesh.surface_get_arrays(k)
			var at: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var takes := PackedByteArray()
			takes.resize(at.size())
			if mi.skin != null and a[Mesh.ARRAY_BONES] != null:
				_skinned(mi, a, at, to, takes)
			elif only_head:
				continue
			else:
				at = to * mi.global_transform * at
			var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(at.size()))
			for i in range(0, ix.size(), 3):
				if not only_head or takes[ix[i]] + takes[ix[i + 1]] + takes[ix[i + 2]] == 3:
					for v in 3:
						out.append(at[ix[i + v]])
	return out


## `at` to where his bones have it; `head`: 1 for what goes with his head or his neck.
func _skinned(mi: MeshInstance3D, a: Array, at: PackedVector3Array, to: Transform3D, head: PackedByteArray) -> void:
	var sk := s.rook.rig._sk
	var by: Array[Transform3D] = []
	var is_head := []
	for b in mi.skin.get_bind_count():
		var bone := String(mi.skin.get_bind_name(b))
		var i := sk.find_bone(bone) if bone != "" else mi.skin.get_bind_bone(b)
		by.append(to * bones[i] * mi.skin.get_bind_pose(b) if i >= 0 else Transform3D.IDENTITY)
		is_head.append(i >= 0 and (sk.get_bone_name(i).ends_with("Head1") or sk.get_bone_name(i).ends_with("Neck1")))
	var which: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var much: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var per := which.size() / at.size()
	for v in at.size():
		var p := Vector3.ZERO
		var h := 0.0
		for q in range(v * per, v * per + per):
			p += by[which[q]] * at[v] * much[q]
			h += much[q] if is_head[which[q]] else 0.0
		at[v] = p
		head[v] = 1 if h > 0.5 else 0


## The boxes round him: his seat and the table.
func _table() -> PackedVector3Array:
	var to := s.rook.blanket.global_transform.affine_inverse()
	var seat: Vector3 = s.rook.rig.global_position
	var out := PackedVector3Array()
	for mi: Node in s.place.get_children():
		if not (mi is MeshInstance3D and mi.mesh != null and mi.get_aabb().size.length() < 1.5):
			continue
		if (mi.global_transform * mi.get_aabb().get_center()).distance_to(seat + Vector3(0, 0.4, 0)) < AT_REACH:
			out.append_array(to * mi.global_transform * mi.mesh.get_faces())
	return out


func _pack() -> void:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _points("out_a")
	a[Mesh.ARRAY_NORMAL] = _points("out_na")
	var f := _floats("out_uv")
	var uv := PackedVector2Array()
	for i in f.size() / 2:
		uv.append(Vector2(f[i * 2], f[i * 2 + 1]))
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_INDEX] = FileAccess.get_file_as_bytes(dir.path_join("out_ix.bin")).to_int32_array()
	a[Mesh.ARRAY_CUSTOM0] = _floats("out_m")
	a[Mesh.ARRAY_CUSTOM1] = _floats("out_b")
	a[Mesh.ARRAY_CUSTOM2] = _floats("out_nb")
	var rgb := Mesh.ARRAY_CUSTOM_RGB_FLOAT
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, (rgb << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (rgb << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT) | (rgb << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT))
	var to := OS.get_environment("TO")
	print("saved ", error_string(ResourceSaver.save(m, to, ResourceSaver.FLAG_COMPRESS)), " ", to, " ", uv.size(), " points")


func _floats(what: String) -> PackedFloat32Array:
	return FileAccess.get_file_as_bytes(dir.path_join(what + ".bin")).to_float32_array()


func _points(what: String) -> PackedVector3Array:
	var f := _floats(what)
	var out := PackedVector3Array()
	for i in f.size() / 3:
		out.append(Vector3(f[i * 3], f[i * 3 + 1], f[i * 3 + 2]))
	return out
