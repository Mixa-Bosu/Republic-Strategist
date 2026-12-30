extends Node
## The two ends of bake_medic_blanket.py that need the game (it starts them):
##   STEP=pose   Fives-Two on the boards as triangles, and the ground round him,
##               in the space he lies in (his hips at 0, his head at +z)
##   STEP=pack   all the shapes of the blanket as one mesh and two pictures
##               (RidgeCover), into the file TO
## DIR is the folder both work in.

const ACROSS := 1024             ## points in a row of those pictures
const GROUND := Rect2(-1.0, -1.5, 2.0, 2.4)
const STEP := 0.04

var dir := OS.get_environment("DIR")
var s: RidgeMedic
var bones: Array[Transform3D] = []


func _ready() -> void:
	RenderingServer.render_loop_enabled = false
	seed(3)
	if OS.get_environment("STEP") == "pack":
		_pack()
	else:
		await _pose()
	print("DONE")
	get_tree().quit()


func _pose() -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	s = RidgeMedic.new()
	add_child(s)
	s.set_up()
	s.begin({"at": 1, "sgt": "fine"})
	s.set_process(false)
	s.fives.skeleton().skeleton_updated.connect(_grab)
	for i in 60:
		await _goes_on()
	# As he is with his breath out, and with it in: it has to lie over both.
	var to := s._where_he_lies().affine_inverse()
	var him := PackedVector3Array()
	for u: float in [0.95, 0.21]:
		while absf(angle_difference(TAU * u, TAU * s.lying._t * RidgeLying.BREATHS / 60.0)) > 0.10:
			await _goes_on()
		him.append_array(_him(to))
	_save("him", him)
	var ground := PackedFloat32Array([GROUND.position.x, GROUND.position.y, STEP, roundi(GROUND.size.x / STEP) + 1, roundi(GROUND.size.y / STEP) + 1])
	for j in int(ground[4]):
		for i in int(ground[3]):
			var p := s._where_he_lies() * Vector3(GROUND.position.x + i * STEP, 0, GROUND.position.y + j * STEP)
			ground.append(s.floor_y(Vector2(p.x, p.z)) - p.y)
	FileAccess.open(dir.path_join("ground.bin"), FileAccess.WRITE).store_buffer(ground.to_byte_array())


func _goes_on() -> void:
	s.step(1.0 / 60.0)
	await get_tree().process_frame


func _grab() -> void:
	var sk := s.fives.skeleton()
	bones.clear()
	for i in sk.get_bone_count():
		bones.append(sk.global_transform * sk.get_bone_global_pose(i))


func _save(what: String, soup: PackedVector3Array) -> void:
	FileAccess.open(dir.path_join(what + ".bin"), FileAccess.WRITE).store_buffer(soup.to_byte_array())
	print(what, " ", soup.size() / 3, " triangles")


func _him(to: Transform3D) -> PackedVector3Array:
	var sk := s.fives.skeleton()
	var out := PackedVector3Array()
	for mi: MeshInstance3D in s.fives.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		for k in mi.mesh.get_surface_count():
			var a := mi.mesh.surface_get_arrays(k)
			var at: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			if mi.skin != null and a[Mesh.ARRAY_BONES] != null:
				var by: Array[Transform3D] = []
				for b in mi.skin.get_bind_count():
					var bone := String(mi.skin.get_bind_name(b))
					var i := sk.find_bone(bone) if bone != "" else mi.skin.get_bind_bone(b)
					by.append(to * bones[i] * mi.skin.get_bind_pose(b) if i >= 0 else Transform3D.IDENTITY)
				var which: PackedInt32Array = a[Mesh.ARRAY_BONES]
				var much: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
				var per := which.size() / at.size()
				for v in at.size():
					var p := Vector3.ZERO
					for q in range(v * per, v * per + per):
						p += by[which[q]] * at[v] * much[q]
					at[v] = p
			else:
				at = to * mi.global_transform * at
			var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(at.size()))
			for i in ix:
				out.append(at[i])
	return out


func _pack() -> void:
	var at := _floats("out_v")
	var ways := _floats("out_n")
	var f := _floats("out_uv")
	var n := f.size() / 2
	var many := at.size() / 3 / n
	var high := ceili(float(n * many) / ACROSS)
	var places := Image.create_empty(ACROSS, high, false, Image.FORMAT_RGBAH)
	var normals := Image.create_empty(ACROSS, high, false, Image.FORMAT_RGBA8)
	for i in n * many:
		var p := Vector2i(i % ACROSS, i / ACROSS)
		places.set_pixelv(p, Color(at[i * 3], at[i * 3 + 1], at[i * 3 + 2]))
		normals.set_pixelv(p, Color(ways[i * 3] * 0.5 + 0.5, ways[i * 3 + 1] * 0.5 + 0.5, ways[i * 3 + 2] * 0.5 + 0.5))
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	for i in n:
		v.append(Vector3(at[i * 3], at[i * 3 + 1], at[i * 3 + 2]))
		uv.append(Vector2(f[i * 2], f[i * 2 + 1]))
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_INDEX] = FileAccess.get_file_as_bytes(dir.path_join("out_ix.bin")).to_int32_array()
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	m.set_meta("places", ImageTexture.create_from_image(places))
	m.set_meta("ways", ImageTexture.create_from_image(normals))
	m.set_meta("points", n)
	m.set_meta("shapes", many)
	m.set_meta("grips", _points("grips"))
	var to := OS.get_environment("TO")
	print("saved ", error_string(ResourceSaver.save(m, to, ResourceSaver.FLAG_COMPRESS)), " ", to, " ", n, " points, ", many, " shapes")


func _floats(what: String) -> PackedFloat32Array:
	return FileAccess.get_file_as_bytes(dir.path_join(what + ".bin")).to_float32_array()


func _points(what: String) -> PackedVector3Array:
	var f := _floats(what)
	var out := PackedVector3Array()
	for i in f.size() / 3:
		out.append(Vector3(f[i * 3], f[i * 3 + 1], f[i * 3 + 2]))
	return out
