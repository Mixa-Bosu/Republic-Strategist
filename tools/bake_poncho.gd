extends SceneTree
## Makes the fine sheets of the 83rd's poncho, assets/models/poncho_sheet.res
## (under his backpack) and poncho_sheet_bare.res (without one), out of the
## .json of the same name (strategist/chem_regiment/poncho_under/json/): every
## point's place on the net (UV2), how it lies under the pack and its straps or round
## his neck, and the net itself (meta "net"). See PonchoCloth, poncho.gdshader.
##   godot --headless --path . -s tools/bake_poncho.gd -- FOLDER

func _init() -> void:
	for piece in ["poncho_sheet", "poncho_sheet_bare"]:
		_bake(String(OS.get_cmdline_user_args()[0]).path_join(piece + ".json"), piece)
	quit()


func _bake(from: String, piece: String) -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(from))
	var n: int = d.g.size() / 2
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var g := PackedVector2Array()
	for i in n:
		v.append(Vector3(d.yoke[i * 4], d.yoke[i * 4 + 1], d.yoke[i * 4 + 2]))
		g.append(Vector2(d.g[i * 2], d.g[i * 2 + 1]))
		uv.append(Vector2(d.uv[i * 2], d.uv[i * 2 + 1]))
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_TEX_UV2] = g
	a[Mesh.ARRAY_INDEX] = PackedInt32Array(d.idx)
	a[Mesh.ARRAY_CUSTOM0] = PackedFloat32Array(d.yoke)
	a[Mesh.ARRAY_CUSTOM1] = PackedFloat32Array(d.across)
	a[Mesh.ARRAY_CUSTOM2] = PackedFloat32Array(d.along)
	var how := (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT)
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, how)
	var lies := PackedVector3Array()
	for i in d.lies.size() / 3:
		lies.append(Vector3(d.lies[i * 3], d.lies[i * 3 + 1], d.lies[i * 3 + 2]))
	m.set_meta("net", {"cols": int(d.cols), "rows": int(d.rows), "x": PackedFloat32Array(d.x), "y": PackedFloat32Array(d.y), "lies": lies, "held": PackedInt32Array(d.held)})
	print(piece, " ", ResourceSaver.save(m, "res://assets/models/%s.res" % piece, ResourceSaver.FLAG_COMPRESS), " points ", n)
