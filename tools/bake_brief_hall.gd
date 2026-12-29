extends SceneTree
## The ships that stand about in the briefing's hangar (scripts/cine/brief_hall.gd),
## each as one still mesh: what has the same paint is one surface. Written to
## assets/models/brief_<name>.res, and the colour texture of surface n, made
## small, to assets/models/brief_<name>_p<n>.jpg.
##
##   godot --headless --path . -s res://tools/bake_brief_hall.gd

const SIDE := 1024


func _initialize() -> void:
	process_frame.connect(_go, CONNECT_ONE_SHOT)


func _go() -> void:
	# The shuttle as she waits on a deck: hatch down, wings up. Nobody looks into
	# her cockpit.
	# (loaded here: before the first frame the scripts they need aren't there)
	var made := load("res://scripts/cine/attack_shuttle.gd")
	var shuttle: Node3D = made.create()
	made.legs(shuttle, 1.0)
	made.wings(shuttle, 1.0)
	made.hatch(shuttle, 1.0)
	_save("shuttle", shuttle, ["Hull", "Nose", "Glass", "Bay", "Legs", "Ramp", "RampTip", "TurretL", "TurretR", "WingL", "WingTipL", "WingR", "WingTipR"], SIDE)
	# A fighter, 14.5 m long, nose -z, her middle at the origin.
	_save("fighter", load("res://scripts/cine/cine_kit.gd").ship("arc170", 14.5, false, false), [], SIDE / 2)
	quit()


func _save(called: String, ship: Node3D, only: Array, side: int) -> void:
	var by := {}
	var order := []
	for mi: MeshInstance3D in ship.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or not (only.is_empty() or only.has(String(mi.name))):
			continue
		var x := mi.transform
		var up := mi.get_parent()
		while up != null and up != ship:
			if up is Node3D:
				x = (up as Node3D).transform * x
			up = up.get_parent()
		for i in mi.mesh.get_surface_count():
			var m := mi.get_active_material(i)
			if not by.has(m):
				var st := SurfaceTool.new()
				st.begin(Mesh.PRIMITIVE_TRIANGLES)
				by[m] = st
				order.append(m)
			(by[m] as SurfaceTool).append_from(mi.mesh, i, x)
	var out := ArrayMesh.new()
	var tris := 0
	for m: Material in order:
		var a := (by[m] as SurfaceTool).commit_to_arrays()
		for k in [Mesh.ARRAY_TANGENT, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS]:
			a[k] = null
		tris += (a[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
		var b := m as BaseMaterial3D
		var paint := StandardMaterial3D.new()
		if b != null:
			paint.albedo_color = b.albedo_color
			paint.roughness = b.roughness
			if b.albedo_texture != null:
				_small(b.albedo_texture, side, "res://assets/models/brief_%s_p%d.jpg" % [called, out.get_surface_count() - 1])
		out.surface_set_material(out.get_surface_count() - 1, paint)
	var to := "res://assets/models/brief_%s.res" % called
	var err := ResourceSaver.save(out, to, ResourceSaver.FLAG_COMPRESS)
	print(to, " ", error_string(err), ", surfaces ", out.get_surface_count(), ", triangles ", tris, ", box ", out.get_aabb())
	ship.free()


static func _small(tex: Texture2D, side: int, to: String) -> void:
	var img := tex.get_image()
	if img.is_compressed():
		img.decompress()
	img.clear_mipmaps()
	img.convert(Image.FORMAT_RGB8)
	if img.get_width() > side:
		img.resize(side, side * img.get_height() / img.get_width(), Image.INTERPOLATE_LANCZOS)
	img.save_jpg(to, 0.86)
