extends Node
## What hangs on the tool board in the hangar, and the board (TrophyWall), each as one mesh:
##   assets/trophies/<piece>.res     a piece, round its own place on the board
##   assets/trophies/plate_a.res ... a third of the board: its face, hooks and brackets, its bit of the shelf
##   assets/trophies/lamp_a.res ...  the lamps over it
##   assets/trophies/backs.res       what stops their light behind the plates
## The droids' parts and their guns come out of the models the battles use, the
## rest is made here.
##
##   OUT=dir godot --headless --path . res://tools/bake_trophies.tscn      (OUT: every piece's corners, for the painter)
##   python3 tools/trophy_paint.py dir
##   godot --headless --path . --import

const K := preload("res://tools/trophy_shapes.gd")
const TO := "res://assets/trophies/"
const B1_NECK := [Vector3(0, -0.020, -0.036), Vector3(0, -0.108, 0.000)]      # from the middle of its head
const B1 := {"tint": Vector3(0.62, 0.61, 0.58), "curve": 1.12, "metal": 0.12, "rough": 0.62, "scuff": 0.75, "grime": 0.75, "bare": Vector3(0.26, 0.25, 0.23)}

var parts := {}          # piece -> what it's made of, standing where it hangs


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(TO))
	for id: String in TrophyWall.AT:
		var n := Node3D.new()
		add_child(n)
		parts[id] = n
	_hang()
	for id: String in TrophyWall.AT:
		_save(id, parts[id])
		_corners(id, parts[id], Vector3(TrophyWall.AT[id].x, TrophyWall.AT[id].y, 0))
	for id: String in TrophyWall.ON_SHELF:
		var n := Node3D.new()
		add_child(n)
		if has_method("_" + id):
			call("_" + id, n)
			_save(id, n)
		elif VetProps.PROPS.has(id):
			TrophyWall.prop(n, id)
		else:
			continue
		_corners("s_" + id, n, TrophyWall.shelf_at(id))
	_board()
	_lamps()
	if OS.get_environment("OUT") != "":
		var f := FileAccess.open(OS.get_environment("OUT").path_join("layout.json"), FileAccess.WRITE)
		var flat := func(p: Vector2) -> Array: return [p.x, p.y]
		var d := {"at": {}, "panels": {}, "nameplate": TrophyWall.NAMEPLATE.map(flat), "shelf": TrophyWall.SHELF, "lamps": {}}
		for id: String in TrophyWall.AT:
			d.at[id] = flat.call(TrophyWall.AT[id])
		for id: String in TrophyWall.PANELS:
			d.panels[id] = TrophyWall.PANELS[id].map(flat)
			var l: Dictionary = TrophyWall.LAMPS[id]
			d.lamps[id] = [l.foot.x, l.foot.y + l.rise, TrophyWall.LAMP_OUT]
		f.store_string(JSON.stringify(d))
		f.close()
	get_tree().quit()


func _save(id: String, n: Node3D) -> void:
	var b := K.Bag.new()
	b.take(n)
	var m := b.done()
	var tris := 0
	for s in m.get_surface_count():
		tris += m.surface_get_array_index_len(s) / 3
	ResourceSaver.save(m, TO + id + ".res", ResourceSaver.FLAG_COMPRESS)
	print("%s: %d paints, %d triangles, %s" % [id, m.get_surface_count(), tris, m.get_aabb().size.snappedf(0.001)])


## Every corner of it as it hangs, three to a triangle, for the painter.
func _corners(id: String, n: Node3D, at: Vector3) -> void:
	var dir := OS.get_environment("OUT")
	if dir == "":
		return
	var out := PackedVector3Array()
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		if mi.get_active_material(0) != null and mi.get_active_material(0).resource_name == K.WORN:
			continue
		var x := Transform3D.IDENTITY
		var q: Node = mi
		while q != n:
			x = (q as Node3D).transform * x
			q = q.get_parent()
		var mat := mi.get_active_material(0)
		var cut: Variant = (mat.get_meta("set") as Dictionary).get("cut") if mat != null and mat.has_meta("set") else null
		for s in mi.mesh.get_surface_count():
			var a := mi.mesh.surface_get_arrays(s)
			var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var idx = a[Mesh.ARRAY_INDEX]
			var listed: bool = idx != null and idx.size() > 0
			for t in range(0, idx.size() if listed else vs.size(), 3):
				var p := [0, 1, 2].map(func(c: int) -> Vector3: return vs[idx[t + c] if listed else t + c])
				if cut != null and p.all(func(v: Vector3) -> bool: return v.dot(Vector3(cut.x, cut.y, cut.z)) < cut.w):
					continue
				for v: Vector3 in p:
					out.append(at + x * v)
	var f := FileAccess.open(dir.path_join(id + ".tri"), FileAccess.WRITE)
	f.store_buffer(out.to_byte_array())
	f.close()


# ================================================================ what hangs there

func _hang() -> void:
	_hang_on(_b1_head(false), "b1", Vector3(3, -47, 0), Vector3.ONE * 1.12, 0.035)
	_hang_on(_b1_head(true), "commander", Vector3(3, 44, 0), Vector3.ONE * 1.12, 0.035)
	_hang_on(_commando(), "commando", Vector3(-6, -22, 0), Vector3(1.05, 1.05, 0.80), 0.022)
	_hang_on(_tactical(), "tactical", Vector3(-2, 0, 0), Vector3(1.10, 1.10, 0.9), 0.030)
	_hang_on(_chest(), "b2", Vector3(0, 0, -1.5), Vector3.ONE * 0.94, 0.012, -0.12)
	_hang_on(_droideka(), "droideka", Vector3(3, 0, 2), Vector3.ONE, 0.018)
	_hang_on(_gun("e5"), "e5", Vector3(0, -90, 0), Vector3.ONE, 0.028)
	_hang_on(_gun("e5s"), "e5s", Vector3(0, 90, 0), Vector3.ONE, 0.028)
	_hang_on(_arm(), "b1_arm", Vector3(0, 0, 133), Vector3.ONE, 0.020)
	_hang_on(_leg(), "droideka_leg", Vector3(0, 0, -52), Vector3.ONE * 0.86, 0.014)
	# A commando's sword, point down, switched off.
	var h := Node3D.new()
	var mi := MeshInstance3D.new()
	mi.mesh = BladeRig.sword()
	mi.set_surface_override_material(1, K.stuff(Color("6b7278"), 0.34, 0.6))
	mi.set_surface_override_material(2, K.stuff(Color("a7b0b7"), 0.26, 0.6))
	h.add_child(mi)
	_hang_on(h, "blade", Vector3(180, 90, 0), Vector3.ONE, 0.024)
	# The shutdown key, its plate to you, its light out.
	h = Node3D.new()
	var key := SoiKey.new()
	for m: MeshInstance3D in key.find_children("*", "MeshInstance3D", true, false):
		if m.material_override in [key._ring, key._lamp]:
			m.material_override = K.stuff(Color("2a2015"), 0.35, 0.0)
			continue
		var was := m.get_active_material(0) as StandardMaterial3D
		if was != null and was.albedo_color.get_luminance() > 0.7:
			m.material_override = K.bare()
		elif was != null and was.metallic > 0.8:
			m.material_override = K.stuff(was.albedo_color.darkened(0.5), 0.5)
	h.add_child(key)
	_hang_on(h, "key", Vector3.ZERO, Vector3.ONE, 0.006)
	_framed("photo", 0.56, 0.345, -0.7)
	_framed("form", 0.325, 0.425, 0.8)
	# Her name, cut out of her side.
	h = _tilted("nameplate", 1.1, 0.020)
	K.plate(h, K.poly(TrophyWall.NAMEPLATE), 0.006, K.named("pic:nameplate"), K.stuff(Color("5a564f"), 0.5), Rect2(-0.56, -0.115, 1.12, 0.23), 0.0, 0.0022)
	K.bolts(h, [[Vector3(-0.485, 0.0, 0.0), 1.2], [Vector3(0.47, 0.004, 0.0), 1.2]], K.bare())
	for x in [-0.485, 0.47]:
		K.pipe(h, [Vector3(x, 0, -0.005), Vector3(x, 0, -0.020)], 0.011, K.iron(), 0.0, 14)
	# The badges, each in a dark rim.
	for id: String in TrophyWall.AT:
		if id.begins_with("badge_"):
			h = _tilted(id, hash(id) % 5 - 2.0, 0.006)
			var lie := Node3D.new()
			lie.rotation_degrees.x = 90.0
			h.add_child(lie)
			VetKit.lathe(lie, [[0.0585, 0.0052], [0.0598, 0.0082], [0.0640, 0.0084], [0.0668, 0.0062], [0.0668, 0.0]], K.stuff(Color("2b2f34"), 0.42), Vector3.ZERO, 48)
			K.disc(h, 0.0595, 0.0054, K.named("pic:" + id))


func _tilted(id: String, deg: float, out: float) -> Node3D:
	var h := Node3D.new()
	h.rotation_degrees.z = deg
	h.position.z = out
	parts[id].add_child(h)
	return h


## Its middle at its place, its back so far off the board.
func _hang_on(n: Node3D, id: String, deg: Vector3, scale: Vector3, off: float, up := 0.0) -> void:
	n.rotation_degrees = deg
	n.scale = scale
	parts[id].add_child(n)
	var b := _box_of(n)
	n.position = Vector3(-b.get_center().x, -b.get_center().y + up, off - b.position.z)


func _box_of(n: Node3D) -> AABB:
	var b := AABB()
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		var x := Transform3D.IDENTITY
		var q: Node = m
		while q != n:
			x = (q as Node3D).transform * x
			q = q.get_parent()
		for s in m.mesh.get_surface_count():
			for v in m.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
				var p: Vector3 = n.transform * (x * v)
				b = AABB(p, Vector3.ZERO) if b == AABB() else b.expand(p)
	return b


## Its own paint, dulled and knocked about.
func _skin(mi: MeshInstance3D, set: Dictionary) -> void:
	var own := set.duplicate(true)
	own.tex = mi.get_meta("tex", "")
	mi.material_override = K.named("skin", own)


## A round lens set into it: a dark ring, a black dome a little below its rim.
func _lens(up: Node3D, at: Vector3, out: Vector3, r: float, ring: Material, slit := false) -> void:
	var h := Node3D.new()
	up.add_child(h)
	h.position = at + out.normalized() * r * 0.14
	h.basis = Basis(Quaternion(Vector3.UP, out.normalized()))
	VetKit.lathe(h, [[r * 1.02, -0.007], [r * 1.30, -0.007], [r * 1.26, r * 0.20], [r * 1.12, r * 0.28], [r * 1.0, r * 0.22], [r * 0.94, -0.002]], ring, Vector3.ZERO, 28)
	var g := K.stuff(Color("1b1f24"), 0.10, 0.0)
	VetKit.ball(h, Vector3(0, r * 0.02, 0), r * 0.98, g, 24).scale.y = 0.20
	if slit:
		K.box(h, Vector3(r * 1.7, r * 0.12, r * 0.24), Vector3(0, r * 0.17, 0), ring)


## A neck: a ribbed post from a to b, torn off at b, some wires out of it.
func _neck(up: Node3D, a: Vector3, b: Vector3, r: float, seed_: int) -> void:
	var h := Node3D.new()
	up.add_child(h)
	var way := (b - a).normalized()
	h.position = a
	h.basis = Basis(Quaternion(Vector3.UP, way))
	var long := a.distance_to(b)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var n := int(long / 0.0085)
	var rows := []                      # [radius, height, shade]
	for i in n:
		var y := long * i / n
		var s := long / n
		rows.append_array([[r * 0.80, y, 0.35], [r * 0.80, y + s * 0.28, 0.35], [r, y + s * 0.42, 1.0], [r, y + s * 0.88, 0.85], [r * 0.80, y + s, 0.35]])
	const SIDES := 22
	var torn := []
	for k in SIDES:
		torn.append(rng.randf_range(-0.0045, 0.0035))
	torn.append(torn[0])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in rows.size() - 1:
		for k in SIDES:
			var q := []
			for e in [[i, k], [i + 1, k], [i + 1, k + 1], [i, k + 1]]:
				var t: float = TAU * e[1] / SIDES
				var y: float = rows[e[0]][1] + (torn[e[1]] if e[0] == rows.size() - 1 else 0.0)
				q.append([Vector3(sin(t) * rows[e[0]][0], y, cos(t) * rows[e[0]][0]), Vector3(sin(t), 0, cos(t)), rows[e[0]][2]])
			var lean := Vector3(0, (float(rows[i][0]) - float(rows[i + 1][0])) * 0.8 / maxf(0.0008, float(rows[i + 1][1]) - float(rows[i][1])), 0)
			for c in [0, 1, 2, 0, 2, 3]:
				st.set_color(Color.WHITE * float(q[c][2]))
				st.set_normal((q[c][1] as Vector3 + lean).normalized())
				st.add_vertex(q[c][0])
	K._mesh(h, st.commit(), K.stuff(Color("5d574a"), 0.6, 0.3))
	VetKit.lathe(h, [[r * 0.80, long - 0.007], [0.0, long - 0.007]], K.stuff(Color("0e0f11"), 0.85, 0.1), Vector3.ZERO, 18)
	for i in 4:
		var c: Color = [Color("6b1f1a"), Color("1a1c1f"), Color("8a6a24"), Color("23303c")][i]
		var t := TAU * (i + rng.randf_range(-0.2, 0.2)) / 4.0
		var o := Vector3(cos(t), 0, sin(t)) * r * 0.42
		var end := o + Vector3(0, long + rng.randf_range(0.012, 0.030), 0) + Vector3(cos(t), 0, sin(t)) * rng.randf_range(0.004, 0.014)
		# (they hang: down is not along the neck)
		var fall := h.basis.inverse() * Vector3.DOWN * rng.randf_range(0.004, 0.012)
		K.pipe(h, [o + Vector3(0, long - 0.016, 0), o + Vector3(0, long + 0.006, 0), end + fall], 0.0019, K.stuff(c, 0.55, 0.0), 0.008, 7)
		K.pipe(h, [end + fall, end + fall * 1.5 + Vector3(0, 0.004, 0)], 0.0010, K.stuff(Color("b06a3a"), 0.35, 0.6), 0.0, 5)


func _b1_head(commander: bool) -> Node3D:
	var g := K.pieces(self, "b1", ["head"], func(b: AABB) -> bool: return b.position.y >= -0.11, -INF, commander)
	var mi: MeshInstance3D = g.get_child(0)
	var set := B1.duplicate()
	set.grey = 0.0 if commander else 0.16
	if commander:
		set.mark = Vector3(0.42, 0.265, 0.030)
	var side := -1.0 if commander else 1.0
	var hit := K.touch(mi, Vector3(side * 0.3, 0.018, 0.092) if not commander else Vector3(side * 0.3, 0.092, -0.004), Vector3(-side, 0, 0))
	set.hits = [Vector4(hit.at.x, hit.at.y, hit.at.z, 0.0068)]
	_skin(mi, set)
	K.edges(mi, 0.0022, 0.42, Color("8f8a7c"), 40.0)
	for s in [-1.0, 1.0]:
		var e := K.touch(mi, Vector3(s * 0.3, 0.0655, 0.0405), Vector3(-s, 0, 0))
		_lens(g, e.at, e.soft, 0.0122, K.stuff(Color("2c2a26"), 0.5), true)
	var d: Vector3 = B1_NECK[1] - B1_NECK[0]
	_neck(g, B1_NECK[0], B1_NECK[1] + d.normalized() * 0.012, 0.0155, 5 if commander else 2)
	return g


func _commando() -> Node3D:
	var g := K.pieces(self, "commando", ["head"])
	var mi: MeshInstance3D = g.get_child(0)
	var h := K.touch(mi, Vector3(0.062, 0.095, 0.5), Vector3(0, 0, -1))
	_skin(mi, {"tint": Vector3(0.95, 0.84, 0.72), "curve": 1.12, "metal": 0.30, "rough": 0.50, "scuff": 0.65, "grime": 0.55, "dead_eyes": 1.0,
		"bare": Vector3(0.30, 0.30, 0.29), "hits": [Vector4(h.at.x, h.at.y, h.at.z, 0.0085)]})
	K.edges(mi, 0.0022, 0.42, Color("8a8378"), 28.0)
	for s in [-1.0, 1.0]:
		var e := K.touch(mi, Vector3(s * 0.0512, 0.007, 0.5), Vector3(0, 0, -1))
		_lens(g, e.at, (e.soft + Vector3(0, 0, 0.8)).normalized(), 0.0150, K.stuff(Color("2b2825"), 0.45))
	return g


func _tactical() -> Node3D:
	var g := K.pieces(self, "tactical", ["head"])
	for mi: MeshInstance3D in g.get_children():
		_skin(mi, {"tint": Vector3(0.66, 0.66, 0.66), "metal": 0.4, "rough": 0.45, "scuff": 0.7, "grime": 0.5, "dead_eyes": 1.0, "red_eye": true, "bare": Vector3(0.30, 0.30, 0.29)})
		K.edges(mi, 0.0022, 0.40, Color("8f8f8b"), 36.0)
	return g


func _chest() -> Node3D:
	var g := K.pieces(self, "b2", ["body"], func(b: AABB) -> bool: return b.size.y > 0.7 or b.position.z > 0.2 or (b.size.y > 0.29 and b.position.y < -0.5), 0.05)
	var mi: MeshInstance3D = g.get_child(0)
	var hits := []
	for e in [[-0.150, 0.175, 0.0200], [-0.055, 0.035, 0.0155], [0.115, -0.015, 0.0115]]:
		var h := K.touch(mi, Vector3(e[0], e[1], 1.0), Vector3(0, 0, -1))
		hits.append(Vector4(h.at.x, h.at.y, h.at.z, e[2]))
	_skin(mi, {"tint": Vector3(0.52, 0.54, 0.57), "curve": 0.78, "metal": 0.34, "rough": 0.46, "scuff": 0.9, "grime": 0.18, "red_eye": true, "bare": Vector3(0.33, 0.34, 0.35),
		"hits": hits, "cut": Vector4(0, 1, 0, -0.246), "jag": 0.014})
	K.edges(mi, 0.0042, 0.46, Color("8f9397"), 24.0, -0.228)
	# What ran down its waist.
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for i in 6:
		var x := -0.052 + i * 0.021
		var c: Color = [Color("1b1d20"), Color("611e19"), Color("1b1d20"), Color("7d6124"), Color("24303a"), Color("1b1d20")][i]
		var z := 0.075 + rng.randf_range(0.0, 0.035)
		var l := rng.randf_range(0.035, 0.095)
		var end := Vector3(x + rng.randf_range(-0.03, 0.03), -0.272 - l, z + rng.randf_range(-0.01, 0.02))
		K.pipe(g, [Vector3(x, -0.22, z), Vector3(x, -0.272 - l * 0.5, z + 0.006), end], rng.randf_range(0.0032, 0.0052), K.stuff(c, 0.55, 0.05), 0.03, 8)
		K.pipe(g, [end, end + Vector3(rng.randf_range(-0.004, 0.004), -0.011, 0)], 0.0017, K.stuff(Color("a8683c"), 0.35, 0.6), 0.0, 6)
	VetKit.lathe(g, [[0.070, -0.250], [0.0, -0.250]], K.stuff(Color("0b0c0e"), 0.9, 0.1), Vector3(0, 0, 0.06), 24, true)
	return g


func _droideka() -> Node3D:
	var h := Node3D.new()
	var g := K.pieces(self, "droideka", ["body"], func(x: AABB) -> bool: return x.end.y < -0.07 and x.position.z > -0.3, -0.16)
	g.scale.z = 0.66            # (it would stand half a metre off the board)
	h.add_child(g)
	var mi: MeshInstance3D = g.get_child(0)
	var hits := []
	for e in [[0.085, -0.345, 0.0170], [-0.120, -0.480, 0.0120]]:
		var t := K.touch(mi, Vector3(e[0], e[1], 1.0), Vector3(0, 0, -1))
		hits.append(Vector4(t.at.x, t.at.y, t.at.z, e[2]))
	_skin(mi, {"tint": Vector3(0.60, 0.56, 0.54), "curve": 1.05, "metal": 0.26, "rough": 0.68, "scuff": 1.0, "grime": 0.55, "bare": Vector3(0.34, 0.31, 0.28), "hits": hits, "hollow": false})
	K.edges(mi, 0.0032, 0.46, Color("8f8a82"), 26.0)
	return h


func _leg() -> Node3D:
	var g := K.pieces(self, "droideka", ["r_leg", "r_shin"])
	for c: MeshInstance3D in g.get_children():
		_skin(c, {"tint": Vector3(0.80, 0.80, 0.82), "curve": 1.05, "metal": 0.42, "rough": 0.42, "scuff": 0.9, "grime": 0.4, "bare": Vector3(0.33, 0.32, 0.30)})
		K.edges(c, 0.0030, 0.46, Color("8f8d88"), 28.0)
	return g


func _arm() -> Node3D:
	var g := K.pieces(self, "b1", ["r_arm", "r_fore"])
	for c: MeshInstance3D in g.get_children():
		_skin(c, B1.merged({"tint": Vector3(0.62, 0.62, 0.60), "grey": 0.38, "scuff": 0.8, "grime": 0.8, "hits": [Vector4(0.150, 0.225, 0.02, 0.012)]}, true))
		K.edges(c, 0.0020, 0.42, Color("8f8a7c"), 40.0)
	return g


const GUN := {"tint": Vector3(0.34, 0.35, 0.38), "curve": 1.2, "metal": 0.40, "rough": 0.58, "scuff": 0.7, "grime": 0.15, "bare": Vector3(0.24, 0.24, 0.235),
	"part": AABB(Vector3(-0.2, -0.20, -0.075), Vector3(0.4, 0.138, 0.13)), "part_tint": Vector3(0.80, 0.52, 0.36)}       # (the grip: brown)

## The blaster every droid carries, or the sharpshooters' long one made from it.
func _gun(file: String) -> Node3D:
	var g := Node3D.new()
	var src := Models.load_model(["res://assets/models/%s.glb" % file])
	var was: MeshInstance3D = src.find_children("*", "MeshInstance3D", true, false)[0]
	for s in was.mesh.get_surface_count():
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, was.mesh.surface_get_arrays(s))
		var mat := was.get_active_material(s) as BaseMaterial3D
		var mi := K._mesh(g, am, K.stuff(mat.albedo_color, 0.14 if mat.resource_name == "lens" else 0.6, 0.1))
		if mat.albedo_texture != null:
			mi.set_meta("tex", mat.albedo_texture.resource_path)
			_skin(mi, GUN)
			K.edges(mi, 0.0018, 0.56, Color("9a9b9a"), 38.0)
	src.free()
	return g


## A picture in a thin steel frame, w by h outside.
func _framed(id: String, w: float, h: float, deg: float) -> void:
	var n := _tilted(id, deg, 0.013)
	var steel := K.stuff(Color("3a4148"), 0.45)
	const T := 0.016
	const DEEP := 0.018
	for e in [[Vector3(w, T, DEEP), Vector3(0, h / 2.0 - T / 2.0, DEEP / 2.0)], [Vector3(w, T, DEEP), Vector3(0, -h / 2.0 + T / 2.0, DEEP / 2.0)],
			[Vector3(T, h - 2.0 * T, DEEP), Vector3(w / 2.0 - T / 2.0, 0, DEEP / 2.0)], [Vector3(T, h - 2.0 * T, DEEP), Vector3(-w / 2.0 + T / 2.0, 0, DEEP / 2.0)]]:
		K.box(n, e[0], e[1], steel)
	K.box(n, Vector3(w - 0.006, h - 0.006, 0.010), Vector3(0, 0, 0.002), K.stuff(Color("15181b"), 0.8, 0.1))
	K.quad(n, Vector2(w - 2.0 * T, h - 2.0 * T), Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.0130)), K.named("pic:" + id))
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			VetKit.ball(n, Vector3(sx * (w / 2.0 - T / 2.0), sy * (h / 2.0 - T / 2.0), DEEP), 0.003, K.bare(), 8).scale.z = 0.5


# ================================================================ on the shelf

## An enamel mug, its rim chipped.
func _mug(h: Node3D) -> void:
	var blue := K.stuff(Color("50677f"), 0.30, 0.0)
	var n := Node3D.new()
	n.rotation.y = 0.5
	h.add_child(n)
	VetKit.lathe(n, [[0.0, 0.001], [0.036, 0.001], [0.040, 0.005], [0.0415, 0.012], [0.0415, 0.080]], blue, Vector3.ZERO, 36)
	VetKit.lathe(n, [[0.0415, 0.080], [0.0425, 0.082], [0.0422, 0.0845], [0.0405, 0.085], [0.0395, 0.083]], K.stuff(Color("20262e"), 0.45, 0.2), Vector3.ZERO, 36)
	VetKit.lathe(n, [[0.0395, 0.083], [0.0393, 0.014], [0.035, 0.006], [0.0, 0.005]], K.stuff(Color("b9b8ae"), 0.35, 0.0), Vector3.ZERO, 36)
	K.pipe(n, [Vector3(0.040, 0.066, 0), Vector3(0.068, 0.068, 0), Vector3(0.066, 0.026, 0), Vector3(0.040, 0.022, 0)], 0.0045, blue, 0.018, 10)


## A note folded once, standing like a little tent.
func _note(h: Node3D) -> void:
	for side in [1.0, -1.0]:
		var x := Transform3D(Basis(Vector3.UP, -0.22)) * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-21.0 * side)), Vector3(0, 0.0364, 0.014 * side))
		for back in [0.0, PI]:
			K.quad(h, Vector2(0.115, 0.078), x * Transform3D(Basis(Vector3.UP, back), Vector3.ZERO), K.named("pic:note"))


func _dice(h: Node3D) -> void:
	for e in [[Vector3(-0.021, 0.0, 0.012), 0.5, Color("c9c4b4"), Color("1d2024"), [5, 3, 1]], [Vector3(0.020, 0.0, 0.030), -0.35, Color("6e2a25"), Color("d8d2c0"), [2, 6, 4]]]:
		var d := Node3D.new()
		d.position = e[0]
		d.rotation.y = e[1]
		h.add_child(d)
		const R := 0.013
		var m := K.stuff(e[2], 0.4, 0.0)
		var body := ShipKit.box(Vector3.ONE * 0.06)           # (one with its edges cut, made small)
		var mi := K._mesh(d, body, m)
		mi.scale = Vector3.ONE * (R * 2.0 / 0.06)
		mi.position.y = R
		var pip := K.stuff(e[3], 0.5, 0.0)
		var spots := {1: [Vector2.ZERO], 2: [Vector2(-1, -1), Vector2(1, 1)], 3: [Vector2(-1, -1), Vector2.ZERO, Vector2(1, 1)], 4: [Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1)],
			5: [Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2.ZERO], 6: [Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, 0), Vector2(1, 0)]}
		for f in 3:
			var n: Vector3 = [Vector3.BACK, Vector3.UP, Vector3.RIGHT if e[1] < 0.0 else Vector3.LEFT][f]
			var u: Vector3 = Vector3.UP if f != 1 else Vector3.BACK
			for s: Vector2 in spots[e[4][f]]:
				VetKit.ball(d, Vector3(0, R, 0) + n * R + (u * s.y + n.cross(u) * s.x) * R * 0.48, R * 0.17, pip, 8).scale = Vector3.ONE - n.abs() * 0.85


## An open-ended spanner, put down.
func _spanner(h: Node3D) -> void:
	var ring := func(c: Vector2, r: float) -> PackedVector2Array:
		return K.poly(range(28).map(func(i: int) -> Vector2: return c + Vector2.from_angle(TAU * i / 28.0) * r))
	var slot := func(c: Vector2, d: float, w: float, l: float) -> PackedVector2Array:
		var x := Vector2.from_angle(d)
		var y := x.orthogonal()
		return PackedVector2Array([c - y * w, c + x * l - y * w, c + x * l + y * w, c + y * w])
	var p := PackedVector2Array([Vector2(-0.0075, 0.02), Vector2(0.0075, 0.02), Vector2(0.0075, 0.18), Vector2(-0.0075, 0.18)])
	p = Geometry2D.merge_polygons(p, ring.call(Vector2(0, 0.020), 0.0195))[0]
	p = Geometry2D.merge_polygons(p, ring.call(Vector2(0, 0.186), 0.0165))[0]
	p = Geometry2D.clip_polygons(p, slot.call(Vector2(0, 0.022), -PI / 2.0 - 0.26, 0.0088, 0.05))[0]
	p = Geometry2D.clip_polygons(p, slot.call(Vector2(0, 0.184), PI / 2.0 - 0.26, 0.0072, 0.05))[0]
	if Geometry2D.is_polygon_clockwise(p):
		p.reverse()
	var t := Node3D.new()
	h.add_child(t)
	K.plate(t, p, 0.006, K.stuff(Color("666d73"), 0.36, 0.45), K.stuff(Color("666d73"), 0.36, 0.45), Rect2(0, 0, 1, 1), 0.0, 0.0012)
	t.position = Vector3(0.085, 0.0065, 0.045)
	t.rotation_degrees = Vector3(-90, 0, 74)


## A rag, half on the shelf and half over its lip.
func _rag(h: Node3D) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const NX := 26
	const NY := 34
	var noise := FastNoiseLite.new()
	noise.frequency = 9.0
	noise.seed = 4
	var edge := 0.1085
	for j in NY + 1:
		for i in NX + 1:
			var u := (i / float(NX) - 0.5)
			var v := j / float(NY)
			var s := lerpf(-0.055, 0.215, v) + 0.012 * sin(u * 5.0) + 0.010 * noise.get_noise_2d(u * 2.0, 3.0)      # along it: from the back to where it hangs
			var bump := noise.get_noise_2d(u * 0.9, v * 1.2) * 0.5 + 0.5
			var fold := sin(u * 21.0 + v * 3.0) * 0.5 + 0.5
			var p := Vector3(u * 0.135 * (1.0 - 0.22 * smoothstep(0.55, 1.0, v)) + 0.012 * (v - 0.5), 0, 0)
			if s < edge:
				p.z = s
				p.y = 0.002 + 0.014 * bump * smoothstep(edge, edge - 0.05, s) + 0.004 * fold * smoothstep(edge, edge - 0.03, s)
			else:
				var d := s - edge
				const R := 0.007
				var a := minf(d / R, PI / 2.0)
				p.z = edge + sin(a) * R + (0.010 * fold + 0.004) * smoothstep(0.0, 0.05, d)
				p.y = 0.002 - (1.0 - cos(a)) * R - maxf(d - R * PI / 2.0, 0.0)
			st.set_uv(Vector2(u + 0.5, v))
			st.add_vertex(p)
	for j in NY:
		for i in NX:
			var a := j * (NX + 1) + i
			for k in [a, a + 1, a + NX + 1, a + 1, a + NX + 2, a + NX + 1]:
				st.add_index(k)
	st.generate_normals()
	K._mesh(h, st.commit(), K.named("pic:rag")).rotation_degrees.y = -4.0


# ================================================================ the board

func _board() -> void:
	var thirds := {}
	for id: String in TrophyWall.PANELS:
		thirds[id] = Node3D.new()
		add_child(thirds[id])
	var of := func(u: float) -> Node3D: return thirds["a" if u < -0.93 else ("b" if u < 0.97 else "c")]
	var rail := K.stuff(Color("20252b"), 0.5)
	var backs := Node3D.new()
	add_child(backs)
	for id: String in thirds:
		var n: Node3D = thirds[id]
		var pts := K.poly(TrophyWall.PANELS[id])
		var r := TrophyWall.rect_of(id)
		var lo := r.position
		var hi := r.end
		K.plate(n, pts, 0.012, K.named("pic:face_" + id), K.stuff(Color("5c6268"), 0.45), r, 0.0, 0.0028)
		K.plate(backs, pts, 0.002, rail, rail, Rect2(0, 0, 1, 1), -0.030, 0.0005)
		for x in [lo.x + 0.10, hi.x - 0.10]:                # (what holds it off the wall)
			K.box(n, Vector3(0.06, hi.y - lo.y - 0.12, 0.078), Vector3(x, (lo.y + hi.y) / 2.0, -0.051), rail)
		var at := []
		var nx := 3 if hi.x - lo.x > 1.6 else 2
		for i in nx + 1:
			var x := lerpf(lo.x + 0.045, hi.x - 0.045, float(i) / nx)
			at.append([Vector3(x, lo.y + 0.035, 0), 1.0])
			if i > 0:
				at.append([Vector3(x, hi.y - (0.058 if id == "b" and x > 0.2 else 0.035), 0), 1.0])
		at.append_array({"a": [[Vector3(-2.285, 2.70, 0), 1.0], [Vector3(-2.29, 1.92, 0), 1.0]], "b": [[Vector3(-0.885, 3.01, 0), 1.0]],
			"c": [[Vector3(1.02, 2.655, 0), 1.0], [Vector3(2.275, 2.20, 0), 1.0]]}[id])
		K.bolts(n, at, K.bare())
	var bead := K.stuff(Color("4c4a49"), 0.42, 0.45)
	K.welds(thirds.a, -0.93, 1.16, 2.86, 8, bead)
	K.welds(thirds.b, 0.97, 1.16, 2.68, 7, bead)
	_hooks(of)
	_shelf(of)
	_cable(of)
	for id: String in thirds:
		_save("plate_" + id, thirds[id])
	_save("backs", backs)
	# (the painter wants the hooks by themselves)
	for id: String in thirds:
		for c in thirds[id].get_children():
			c.free()
	_hooks(of)
	for id: String in ["b", "c"]:
		for c in thirds[id].get_children():
			c.reparent(thirds.a, false)
	_corners("iron", thirds.a, Vector3.ZERO)


## The hooks and brackets: they're there when a place is empty too.
func _hooks(of: Callable) -> void:
	var at := func(id: String) -> Vector3: return Vector3(TrophyWall.AT[id].x, TrophyWall.AT[id].y, 0)
	for id in ["b1", "commander"]:
		var g: Node3D = parts[id].get_child(0)
		var x: Transform3D = g.transform
		x.origin += at.call(id)
		_bracket(of.call(at.call(id).x), x * B1_NECK[0].lerp(B1_NECK[1], 0.62), x * B1_NECK[0].lerp(B1_NECK[1], 0.98), 0.0155 * g.scale.x)
	for id in ["commando", "tactical"]:
		K.hook(of.call(at.call(id).x), at.call(id) + Vector3(0, 0.045, 0), 0.075, 0.016, 0.007)
	# The chest: two irons over its top edge, and two pegs it rests on.
	var iron := K.iron()
	var chest: Node3D = parts.b2.get_child(0)
	var from: Vector3 = at.call("b2")
	for sx in [-0.150, 0.150]:
		var line := []
		for i in 26:
			var h := K.touch(chest.get_child(0), Vector3(sx, 0.60 - i * 0.009, 1.0), Vector3(0, 0, -1))
			if not h.is_empty():
				line.append(chest.transform * (h.at + Vector3(0, 0, 0.002)) + from)
		var top: Vector3 = line[0]
		var pts := [Vector3(top.x, top.y + 0.085, 0.003), Vector3(top.x, top.y + 0.016, 0.003), Vector3(top.x, top.y + 0.006, 0.012), Vector3(top.x, top.y + 0.004, top.z * 0.6), Vector3(top.x, top.y + 0.001, top.z)]
		pts.append_array(line.slice(1, 12))
		K.strap(of.call(top.x), pts, Vector3.RIGHT, 0.034, iron, 0.004)
		K.bolts(of.call(top.x), [[Vector3(top.x, top.y + 0.068, 0.006), 0.75], [Vector3(top.x, top.y + 0.040, 0.006), 0.75]], K.bare())
	for sx in [-1.0, 1.0]:
		K.hook(of.call(1.5), at.call("droideka") + Vector3(sx * 0.055, 0.02, 0), 0.07, 0.022, 0.007)
	# Guns, the arm, the leg and the blade lie on hooks: [where, how far out].
	for e in [["e5", -0.165, 0.0], ["e5", 0.125, 0.0], ["e5s", -0.22, 0.0], ["e5s", 0.215, 0.0], ["b1_arm", -0.26, 0.0], ["b1_arm", 0.20, 0.0], ["droideka_leg", -0.17, 0.0], ["droideka_leg", 0.16, 0.0]]:
		var u: float = at.call(e[0]).x + float(e[1])
		var low := _under(parts[e[0]], float(e[1]))
		if low.is_empty():
			continue
		K.hook(of.call(u), Vector3(u, at.call(e[0]).y + low[0] - 0.0052, 0), float(low[1]) + 0.012, 0.016, 0.0044)
	var b: Vector3 = at.call("blade")
	for s in [-1.0, 1.0]:                # (by its guard)
		K.hook(of.call(b.x), b + Vector3(s * 0.017, 0.205, 0), 0.058, 0.012, 0.0036)
	K.hook(of.call(at.call("key").x), at.call("key"), 0.026, 0.012, 0.0045)
	for e in [["photo", 0.18, 0.1725], ["form", 0.09, 0.2125]]:
		for sx in [-1.0, 1.0]:
			K.hook(of.call(-1.5), at.call(e[0]) + Vector3(sx * e[1], e[2] - 0.022, 0), 0.008, 0.012, 0.003)
	for x in [-0.485, 0.47]:
		K.hook(of.call(-1.5), at.call("nameplate") + Vector3(x, 0.0, 0), 0.010, 0.004, 0.005)
	for id: String in TrophyWall.AT:
		if id.begins_with("badge_"):
			K.hook(of.call(-1.5), at.call(id), 0.0035, 0.004, 0.003)


## The underside of a piece at so far along it: [how high, how far out its front is there].
func _under(n: Node3D, x: float) -> Array:
	var low := INF
	var out := 0.0
	var near := []
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		var t := Transform3D.IDENTITY
		var q: Node = m
		while q != n:
			t = (q as Node3D).transform * t
			q = q.get_parent()
		for s in m.mesh.get_surface_count():
			for v in m.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
				var p: Vector3 = t * v
				if absf(p.x - x) < 0.012:
					near.append(p)
					low = minf(low, p.y)
	for p: Vector3 in near:
		if p.y < low + 0.02:
			out = maxf(out, p.z)
	return [] if near.is_empty() else [low, out]


## A bracket for a head: a foot with two bolts, a flat arm with a brace, and a
## clamp of two halves round its neck between a and b (a the upper).
func _bracket(up: Node3D, a: Vector3, b: Vector3, r: float) -> void:
	var way := (b - a).normalized()
	var mid := a.lerp(b, 0.5)
	var n := Node3D.new()
	up.add_child(n)
	n.position = Vector3(mid.x, mid.y, 0)
	var m := K.iron()
	K.plate(n, K.poly([Vector2(-0.024, -0.072), Vector2(0.024, -0.072), Vector2(0.024, 0.032), Vector2(-0.024, 0.032)]), 0.006, m, m, Rect2(0, 0, 1, 1), 0.006, 0.0015)
	K.bolts(n, [[Vector3(0, 0.018, 0.006), 0.7], [Vector3(0, -0.058, 0.006), 0.7]], K.bare())
	var out := mid.z - r - 0.004
	K.box(n, Vector3(0.026, 0.007, out), Vector3(0, 0, out / 2.0), m)
	K.pipe(n, [Vector3(0, -0.038, 0.006), Vector3(0, -0.003, out * 0.8)], 0.0042, m, 0.0, 8)
	var h := Node3D.new()
	n.add_child(h)
	h.position = Vector3(0, 0, mid.z)
	h.basis = Basis(Quaternion(Vector3.DOWN, way))
	var t := a.distance_to(b) / 2.0
	var ro := r + 0.0065
	for half in 2:
		VetKit.lathe(h, [[r + 0.0008, -t], [r + 0.0008, t], [ro - 0.001, t], [ro, t - 0.001], [ro, -t + 0.001], [ro - 0.001, -t], [r + 0.0008, -t]], m, Vector3.ZERO, 22, true, -82.0 + half * 180.0, 82.0 + half * 180.0)
	for sx in [-1.0, 1.0]:               # its ears, and the screws through them
		for dz in [-1.0, 1.0]:
			K.box(h, Vector3(0.017, t * 1.72, 0.0038), Vector3(sx * (ro + 0.0055), 0, dz * 0.0036), m)
		K.pipe(h, [Vector3(sx * (ro + 0.0080), 0, -0.0105), Vector3(sx * (ro + 0.0080), 0, 0.0135)], 0.0026, K.bare(), 0.0, 8)
		K.bolts(h, [[Vector3(sx * (ro + 0.0080), 0, 0.0056), 0.52]], K.bare())


func _shelf(of: Callable) -> void:
	var s := TrophyWall.SHELF
	var long: float = s.u1 - s.u0
	var deep: float = s.deep
	var m := K.stuff(Color("3f4952"), 0.5)
	for e in [["a", s.u0, -0.93], ["b", -0.93, 0.97], ["c", 0.97, s.u1]]:
		var n: Node3D = of.call(lerpf(e[1], e[2], 0.5))
		var w: float = e[2] - e[1]
		var mid: float = (e[1] + e[2]) / 2.0
		K.box(n, Vector3(w, 0.004, deep), Vector3(mid, s.v - 0.0025, deep / 2.0), m)
		K.box(n, Vector3(w, 0.040, 0.004), Vector3(mid, s.v - 0.020, deep - 0.002), m)
		var uv := Rect2((e[1] - s.u0) / long, 0, w / long, 1)
		K.quad(n, Vector2(w, deep), Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(mid, s.v, deep / 2.0)), K.named("pic:shelf"), uv)
		K.quad(n, Vector2(w, 0.040), Transform3D(Basis.IDENTITY, Vector3(mid, s.v - 0.0199, deep + 0.0006)), K.named("pic:lip"), uv)
	for u in [-2.10, -0.93, 0.02, 0.97, 2.10]:
		for turn in [-90.0, 90.0]:
			var k: float = -signf(turn)
			var pts := [Vector2(-0.015, -0.165), Vector2(0.012, -0.165), Vector2(deep - 0.02, -0.030), Vector2(deep - 0.02, -0.005), Vector2(-0.015, -0.005)]
			if k < 0.0:
				pts.reverse()
				pts = pts.map(func(p: Vector2) -> Vector2: return Vector2(-p.x, p.y))
			var h := Node3D.new()
			h.rotation_degrees.y = turn
			h.position = Vector3(u - k * 0.003, s.v, 0)
			of.call(u).add_child(h)
			K.plate(h, K.poly(pts), 0.003, m, m, Rect2(0, 0, 1, 1), 0.0, 0.0012)


## One cable feeds all three lamps: out of a switch by the door, from foot to
## foot, clipped to the plates.
func _cable(of: Callable) -> void:
	var rubber := K.stuff(Color("191c20"), 0.7, 0.05)
	for l in [
			[Vector3(-2.50, 1.505, -0.048), Vector3(-2.50, 1.62, -0.050), Vector3(-2.475, 2.10, -0.048), Vector3(-2.43, 2.62, -0.03), Vector3(-2.26, 2.90, 0.004), Vector3(-1.95, 2.852, 0.007), Vector3(-1.652, 2.822, 0.008)],
			[Vector3(-1.588, 2.822, 0.008), Vector3(-1.30, 2.845, 0.007), Vector3(-1.02, 2.80, 0.007), Vector3(-0.965, 2.86, 0.009), Vector3(-0.90, 2.965, 0.008), Vector3(-0.60, 3.062, 0.007), Vector3(-0.252, 3.072, 0.008)],
			[Vector3(-0.188, 3.072, 0.008), Vector3(0.30, 3.045, 0.007), Vector3(0.88, 3.048, 0.007), Vector3(0.955, 2.96, 0.007), Vector3(0.985, 2.72, 0.010), Vector3(1.12, 2.655, 0.007), Vector3(1.40, 2.722, 0.007), Vector3(1.628, 2.722, 0.008)]]:
		var c := Curve3D.new()
		for i in l.size():
			var d: Vector3 = ((l[mini(i + 1, l.size() - 1)] as Vector3) - (l[maxi(i - 1, 0)] as Vector3)) * 0.24
			c.add_point(l[i], -d, d)
		K.pipe(of.call(l[l.size() / 2].x), Array(c.tessellate_even_length(5, 0.025)), 0.0046, rubber, 0.0, 8)
	var clip := K.bare()
	var n: Node3D = of.call(-2.5)
	K.box(n, Vector3(0.082, 0.125, 0.056), Vector3(-2.50, 1.43, -0.062), K.stuff(Color("55606b"), 0.55))
	K.box(n, Vector3(0.034, 0.052, 0.006), Vector3(-2.50, 1.425, -0.033), K.stuff(Color("181c20"), 0.6, 0.2))
	K.box(n, Vector3(0.018, 0.026, 0.009), Vector3(-2.50, 1.432, -0.0285), K.stuff(Color("7d4c17"), 0.6, 0.1)).rotation_degrees.x = 12.0
	K.pipe(n, [Vector3(-2.50, 1.490, -0.050), Vector3(-2.50, 1.512, -0.050)], 0.0085, clip, 0.0, 10)
	K.bolts(n, [[Vector3(-2.532, 1.483, -0.034), 0.42], [Vector3(-2.468, 1.483, -0.034), 0.42], [Vector3(-2.532, 1.377, -0.034), 0.42], [Vector3(-2.468, 1.377, -0.034), 0.42]], clip)
	for e in [[Vector3(-1.95, 2.852, 0), 5.0], [Vector3(-1.30, 2.845, 0), -3.0], [Vector3(-0.60, 3.062, 0), 8.0], [Vector3(0.30, 3.045, 0), -2.0], [Vector3(0.88, 3.048, 0), 0.0], [Vector3(1.40, 2.722, 0), 6.0]]:
		var h := Node3D.new()
		h.position = e[0]
		h.rotation_degrees.z = e[1]
		of.call(e[0].x).add_child(h)
		K.pipe(h, [Vector3(0, -0.008, 0.001), Vector3(0, -0.0075, 0.0125), Vector3(0, 0.0075, 0.0125), Vector3(0, 0.008, 0.001)], 0.0022, clip, 0.004, 6)
		K.box(h, Vector3(0.010, 0.013, 0.0022), Vector3(0, -0.0135, 0.0011), clip)


# ================================================================ the lamps over it

## Works lamps on bent arms, bolted to the top of the board: a shade, white
## inside, a frosted bulb under it in a wire cage.
func _lamps() -> void:
	for id: String in TrophyWall.LAMPS:
		var d: Dictionary = TrophyWall.LAMPS[id]
		var n := Node3D.new()
		add_child(n)
		var at := Node3D.new()
		at.position = d.foot
		n.add_child(at)
		var paint := K.stuff(Color("39434c"), 0.5)
		var steel := K.bare()
		K.plate(at, K.poly([Vector2(-0.030, -0.036), Vector2(0.030, -0.036), Vector2(0.030, 0.036), Vector2(-0.030, 0.036)]), 0.007, paint, paint, Rect2(0, 0, 1, 1), 0.007, 0.0015)
		K.bolts(at, [[Vector3(-0.019, 0.024, 0.007), 0.6], [Vector3(0.019, 0.024, 0.007), 0.6], [Vector3(-0.019, -0.024, 0.007), 0.6], [Vector3(0.019, -0.024, 0.007), 0.6]], steel)
		var head := Vector3(0, d.rise, TrophyWall.LAMP_OUT)
		var aim := TrophyWall.lamp_way(d)
		K.pipe(at, [Vector3(0, 0, 0.004), Vector3(0, 0, 0.075), Vector3(0, float(d.rise) * 0.86, 0.17), head - aim * 0.150 + Vector3(0, 0.012, -0.12), head - aim * 0.034], 0.0100, K.named("thin"), 0.075, 14)
		var shade := Node3D.new()
		at.add_child(shade)
		shade.position = head
		shade.basis = Basis(Quaternion(Vector3.UP, aim))
		VetKit.lathe(shade, [[0.0885, 0.0600], [0.0905, 0.058], [0.088, 0.052], [0.058, 0.026], [0.030, 0.008], [0.024, 0.002], [0.024, -0.030], [0.021, -0.038], [0.014, -0.044], [0.0, -0.044]], paint, Vector3.ZERO, 40, true)
		_glowing(shade, [[0.0890, 0.0595], [0.0860, 0.053], [0.057, 0.030], [0.027, 0.013], [0.0, 0.013]], Color(0.50, 0.50, 0.50), 40)
		_glowing(shade, [[0.0, 0.012], [0.024, 0.014], [0.031, 0.030], [0.033, 0.050], [0.030, 0.070], [0.021, 0.084], [0.0, 0.090]], Color.WHITE, 24)
		for k in 4:                    # the cage
			var w := Vector3(cos(TAU * k / 4.0 + PI / 4.0), 0, sin(TAU * k / 4.0 + PI / 4.0))
			K.pipe(shade, [w * 0.060 + Vector3(0, 0.036, 0), w * 0.052 + Vector3(0, 0.070, 0), w * 0.030 + Vector3(0, 0.095, 0), Vector3(0, 0.101, 0)], 0.0016, steel, 0.02, 6)
		for e in [[0.0545, 0.062], [0.0400, 0.086]]:
			K.pipe(shade, range(25).map(func(k: int) -> Vector3: return Vector3(cos(TAU * k / 24.0) * e[0], e[1], sin(TAU * k / 24.0) * e[0])), 0.0014, steel, 0.0, 6)
		_save("lamp_" + id, n)


## What burns in it: its colour is how bright.
func _glowing(up: Node3D, line: Array, k: Color, seg: int) -> void:
	var mi := VetKit.lathe(up, line, null, Vector3.ZERO, seg, true)
	var a := mi.mesh.surface_get_arrays(0)
	var col := PackedColorArray()
	col.resize((a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
	col.fill(k)
	a[Mesh.ARRAY_COLOR] = col
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	mi.mesh = am
	mi.material_override = K.named("bulb")
