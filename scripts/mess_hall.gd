class_name MessHall
extends RefCounted
## The mess hall, behind the door in the war room's wall 6: four long tables, a
## serving hatch with the galley glowing behind it, a drinks machine, and a
## window along the whole back wall. Built in wall 6's own frame (x along the
## wall, z out of the room), lit only by its own lamps like the annex.

const X := Vector2(-4.6, 4.4)       # inside walls
const Z := Vector2(8.8, 17.6)
const H := 3.2
const HATCH := Vector2(10.7, 14.7)  # the galley's opening in the right wall
const HATCH_Y := Vector2(0.92, 2.4)
const CEILING := H - 0.01           # the underside of its plates
const BEAMS := [9.35, 13.0, 16.65]
const PIPES := Vector3(X.x + 0.34, H - 0.3, 0)     # along the left wall: the thick one, the other beside it
const PIPE_COL := Color("8a5a3c")
const PIPE_END := 17.0              # where they turn up, `BEND` round
const BEND := 0.12
const CRATE := Vector3(X.x + 0.65, 0.012, Z.y - 0.655)  # in the corner, its case on top
# (far enough from the wall and from each other that a man can stand by a bench with his tray)
const TABLES := [Vector3(-2.6, 0, 10.85), Vector3(0.63, 0, 10.85), Vector3(-2.6, 0, 15.15), Vector3(0.63, 0, 15.15)]
const SEAT := 0.44
const TABLE_Y := 0.755
const TOP := 0.75                      # and exactly, for what lies flat on it
const CARDS := 1                       # the table they play cards at (PlayerCards)
const CLOTH := 0.0016                  # how thick the cloth on it is
# What mugs left behind: which table, where on it, turned how far.
const RINGS := [[1, 0.425, -0.43, 0.6], [1, 0.40, 0.425, 2.3], [1, 0.02, 1.0, 4.0], [1, 0.075, 1.035, 1.2], [0, -0.12, 0.42, 5.1], [2, 0.10, -0.40, 0.2], [3, -0.06, 0.55, 3.3], [3, 0.01, 0.51, 1.9]]
# The bench stood 7 cm from the table: no leg got in between. It's further out
# now and the top a little narrower (metres either way), the seats closer in.
const WIDER := 0.05
const SIT := 0.91                   # from the middle of the table to a man on its bench
const PLACE := 0.39                 # and to his tray
const STEEL := Color(0.68, 0.71, 0.76)
const WORN := Vector2(2.93, 1.02)   # metres mess_wear is for (tools/mess_table.py)
const APART := 0.86                 # from one man to the next
const RAILS := Vector2(3.53, 0.888)  # x and height of a tray slid along the counter
const SLOT := 14.66                 # z of the cabinet they go into at its end


static func build(pivot: Node3D, dist: float, info: Dictionary) -> void:
	var root := Node3D.new()
	root.name = "MessHall"
	pivot.add_child(root)
	info.mess = root
	var wall := Models.mat(Color("23211f"), 0.4, 0.7)
	var trim := Models.mat(RoomDressing.TRIM, 0.6, 0.45)
	var dark := Models.mat(RoomDressing.DARK, 0.6, 0.5)
	var steel := ShipKit.metal(Color("8b929a"), 0.6, 0.42, "steel")
	var mid := Vector3((X.x + X.y) / 2.0, 0, (Z.x + Z.y) / 2.0)
	var w := X.y - X.x
	var l := Z.y - Z.x
	_door(pivot, root, dist, info)

	# --- the shell: slabs you can't walk through, the kit's panels over them
	var g0 := RoomDressing.MESS_AT - RoomDressing.MESS_W / 2.0
	var g1 := RoomDressing.MESS_AT + RoomDressing.MESS_W / 2.0
	RoomDressing._box(root, Vector3(w + 0.4, 0.1, l + 0.4), mid + Vector3(0, -0.06, 0), dark)
	_slab(root, info, pivot, Vector3(X.x - 0.2, 0, Z.x - 0.08), Vector3(g0, 0, Z.x - 0.08), 0.16, wall)
	_slab(root, info, pivot, Vector3(g1, 0, Z.x - 0.08), Vector3(X.y + 0.2, 0, Z.x - 0.08), 0.16, wall)
	RoomDressing._box(root, Vector3(RoomDressing.MESS_W, H - RoomDressing.MESS_H, 0.16), Vector3(RoomDressing.MESS_AT, (H + RoomDressing.MESS_H) / 2.0, Z.x - 0.08), wall)
	_slab(root, info, pivot, Vector3(X.x - 0.1, 0, Z.x), Vector3(X.x - 0.1, 0, Z.y + 0.2), 0.2, wall)
	_slab(root, info, pivot, Vector3(X.y + 0.1, 0, Z.x), Vector3(X.y + 0.1, 0, HATCH.x), 0.2, wall)
	_slab(root, info, pivot, Vector3(X.y + 0.1, 0, HATCH.y), Vector3(X.y + 0.1, 0, Z.y + 0.2), 0.2, wall)
	_slab(root, info, pivot, Vector3(X.y + 0.1, 0, HATCH.x), Vector3(X.y + 0.1, 0, HATCH.y), 0.2, wall, 0.0, HATCH_Y.x)
	_slab(root, info, pivot, Vector3(X.y + 0.1, 0, HATCH.x), Vector3(X.y + 0.1, 0, HATCH.y), 0.2, wall, HATCH_Y.y, H, false)
	# The back wall is a sill with the window over it.
	_slab(root, info, pivot, Vector3(X.x - 0.2, 0, Z.y + 0.14), Vector3(X.y + 0.2, 0, Z.y + 0.14), 0.24, wall, 0.0, 1.0)
	for e in [[Vector3(X.x, 0, Z.x), Vector3(g0 - 0.12, 0, Z.x), Vector3.BACK, "WallAstra_Straight_Flat"],
			[Vector3(g1 + 0.12, 0, Z.x), Vector3(X.y, 0, Z.x), Vector3.BACK, "WallAstra_Straight_Flat"],
			# (no pillars here: they stood half a metre out, where the men get in to their benches)
			[Vector3(X.x, 0, Z.x), Vector3(X.x, 0, Z.y), Vector3.RIGHT, "WallAstra_Straight_Flat"],
			[Vector3(X.y, 0, Z.x), Vector3(X.y, 0, HATCH.x), Vector3.LEFT, "WallAstra_Straight_Flat"],
			[Vector3(X.y, 0, HATCH.y), Vector3(X.y, 0, Z.y), Vector3.LEFT, "WallAstra_Straight_Flat"],
			[Vector3(X.x, 0, Z.y), Vector3(X.y, 0, Z.y), Vector3.FORWARD, "WallWindow_Straight"]]:
		ShipKit.wall(root, e[3], e[0], e[1], e[2], "mess", H, 3.6)
	# (over the door: plates, from its casing up)
	var over := RoomDressing.MESS_H + 0.13
	ShipKit.strip(root, "ShortWall_MetalPlates_Straight", Vector3(g0 - 0.14, over, Z.x + 0.1), Vector3(g1 + 0.14, over, Z.x + 0.1), Vector3.BACK, "mess", H - over, 1.0, 1.7)
	ShipKit.deck(root, "Platform_Metal2", Vector2(X.x, Z.x - 0.42), Vector2(X.y, Z.y), 0.012, "mess_deck", 2.2)
	# (the ceiling by itself: the wreck's has holes)
	info.mess_ceiling = Node3D.new()
	info.mess_ceiling.name = "Ceiling"
	root.add_child(info.mess_ceiling)
	RoomDressing._box(info.mess_ceiling, Vector3(w + 0.4, 0.1, l + 0.4), mid + Vector3(0, H + 0.06, 0), dark)
	ShipKit.deck(info.mess_ceiling, "Platform_DarkPlates", Vector2(X.x, Z.x), Vector2(X.y, Z.y), CEILING, "ceil", 2.2, true)
	# Roof beams between the lights, and two pipes along the left wall.
	for z: float in BEAMS:
		RoomDressing._box(root, Vector3(w, 0.13, 0.2), Vector3(mid.x, H - 0.065, z), trim)
	for k in 2:
		var r := 0.06 - k * 0.02
		var paint := Models.mat(PIPE_COL if k == 0 else Color("6b7078"), 0.5, 0.45)
		var at := PIPES + Vector3(k * 0.16, 0, 0)
		var pipe := _part(root, RangeKit.round_bar(r, PIPE_END - Z.x, 32), Transform3D(Basis(Vector3.RIGHT, PI / 2.0), at + Vector3(0, 0, (PIPE_END + Z.x) / 2.0)), paint)
		if k == 0:
			info.mess_pipe = pipe
		# (short of the window it turns up into the ceiling; a collar at either end)
		_part(root, RangeKit.elbow(r, BEND), Transform3D(Basis.IDENTITY, at + Vector3(0, 0, PIPE_END)), paint)
		var up := CEILING - at.y - BEND
		_part(root, RangeKit.round_bar(r, up, 32), Transform3D(Basis.IDENTITY, at + Vector3(0, BEND + up / 2.0, PIPE_END + BEND)), paint)
		_part(root, RangeKit.round_bar(r + 0.028, 0.026, 32), Transform3D(Basis.IDENTITY, Vector3(at.x, CEILING - 0.014, PIPE_END + BEND)), trim)
		_part(root, RangeKit.round_bar(r + 0.028, 0.026, 32), Transform3D(Basis(Vector3.RIGHT, PI / 2.0), at + Vector3(0, 0, Z.x + 0.04)), trim)
		# (and one over each joint of the bend)
		_part(root, RangeKit.round_bar(r + 0.009, 0.044, 32), Transform3D(Basis(Vector3.RIGHT, PI / 2.0), at + Vector3(0, 0, PIPE_END - 0.012)), trim)
		_part(root, RangeKit.round_bar(r + 0.009, 0.044, 32), Transform3D(Basis.IDENTITY, at + Vector3(0, BEND + 0.012, PIPE_END + BEND)), trim)
	# Posts where the walls meet the window's frame.
	for px in [X.x + 0.05, X.y - 0.05]:
		RoomDressing._box(root, Vector3(0.10, H, 0.30), Vector3(px, H / 2.0, Z.y - 0.14), trim)

	# What the wreck hasn't got (MessWreck) goes under a node of its own.
	var shell := root
	root = Node3D.new()
	root.name = "Whole"
	shell.add_child(root)
	info.mess_whole = root
	_galley(shell, info, pivot, steel, dark)
	RoomDressing._lay_shade(shell, info, pivot.transform)

	# --- the tables, long side toward the window
	info.mess_seats = []
	var laid := []            # seats with somebody's tray still on the table
	for t in TABLES.size():
		var at: Vector3 = TABLES[t]
		_with_room(ShipKit.prop(root, "mess_table", "Table", at, PI / 2.0, Color(1.2, 1.17, 1.12)))
		RoomDressing._solid(info, RoomDressing._xf(pivot, Transform3D(Basis.IDENTITY, at)), Vector3(2.0, 0, 3.0))
		for x in [-1.0, 0.0, 1.0]:
			RoomDressing._stands(info, RoomDressing._xf(pivot, Transform3D(Basis.IDENTITY, at + Vector3(x * 0.88, 0, 0))), Vector2(0.30 if x != 0.0 else 0.9, 2.7), 0.42)
		for side in [-1.0, 1.0]:
			for k in 3:
				var z := at.z + (k - 1) * APART
				info.mess_seats.append([Vector3(at.x + side * SIT, SEAT - 0.42, z), Vector3(at.x, 0, z)])
				# Someone's left a tray here and there.
				# (not where Starrs and Dumpling sit: theirs are laid below)
				if (t * 7 + k * 3 + int(side)) % 4 == 0 and t != CARDS and not info.mess_seats.size() - 1 in [2, 5]:
					laid.append(info.mess_seats.size() - 1)
					_meal(root, Vector3(at.x + side * PLACE, TABLE_Y, z), -side * PI / 2.0, 0.15 + 0.1 * (k + t % 2))
	# --- the drinks machine at the back, stores by the door
	var vend := Vector3(X.y - 0.75, 0.012, Z.y - 1.15)
	info.mess_vend = ShipKit.prop(root, "vending", "Vending", vend, -PI / 2.0, Color(1.25, 1.25, 1.25))
	flap(info.mess_vend)
	RoomDressing._solid(info, RoomDressing._xf(pivot, Transform3D(Basis.IDENTITY, vend)), Vector3(1.2, 0, 1.2), 0.85)
	for e in [["crate", "Crate", CRATE, 0.05, 0.7], ["case", "Case", CRATE + Vector3(-0.01, 0.70, 0.0), 0.24, 0.52]]:
		ShipKit.prop(shell, e[0], e[1], e[2], e[3], Color.WHITE, e[4])
	RoomDressing._solid(info, RoomDressing._xf(pivot, Transform3D(Basis.IDENTITY, CRATE)), Vector3(0.88, 0, 0.88), 0.7)

	# --- the long wall: the notice board and the company's mark, the broom between
	# them
	NoticeBoard.place(root, Vector3(X.x, 1.74, 11.35), PI / 2.0)
	NoticeBoard.mark(root, Vector3(X.x, 1.85, 14.75), PI / 2.0)

	# --- light: a warm panel over each table, the window's cool, the machine's
	for t in TABLES.size():
		var at: Vector3 = TABLES[t]
		ShipKit.ceiling_panel(root, Vector3(at.x, H - 0.02, at.z), 0.5, 1.7, Color("ffe0b8"), 1.25)
		ShipKit.lamp(root, Vector3(at.x, H - 0.5, at.z), Color("ffd9ac"), 1.35, 5.2, t == 1 or t == 2)
	ShipKit.lamp(root, Vector3(2.4, H - 0.6, Z.x + 0.9), Color("ffe2c0"), 0.8, 3.6, false)
	ShipKit.lamp(shell, Vector3(mid.x, 1.9, Z.y - 0.5), Color("8fb0ea"), 1.5, 5.0, false)
	ShipKit.lamp(root, vend + Vector3(-0.9, 1.3, 0), Color("7fd0ff"), 0.6, 2.4, false)
	ShipKit.probe(root, mid + Vector3(0, H / 2.0, 0), Vector3(w + 0.2, H + 0.2, l + 0.2), Color("a8977f"), 0.42)

	# --- who's in: Starrs telling a story over his stew, and Dumpling, once
	# he's arrived, across the table from him.
	# (their trays are theirs to carry once the clones roam: CrewMeal)
	info.mess_crew = []
	info.mess_trays = []
	for e in [["starrs", 2, "sitting_talking"], ["dumpling", 5, "sitting_idle"]]:
		var s: Array = info.mess_seats[e[1]]
		info.mess_crew.append({"who": e[0], "at": RoomDressing._xf(pivot, Transform3D(Basis.IDENTITY, s[0])).origin,
			"face": RoomDressing._xf(pivot, Transform3D(Basis.IDENTITY, s[1])).origin, "anim": e[2]})
		var side := signf(s[0].x - s[1].x)
		info.mess_trays.append(_meal(root, Vector3(s[1].x + side * PLACE, TABLE_Y, s[0].z), -side * PI / 2.0, 0.6))

	# --- where clones can stand, sit and eat (the walking clones use these)
	# (not the seat by the crate: there's no way in behind it)
	var stops := []
	for i in info.mess_seats.size():
		@warning_ignore("integer_division")
		if i / 6 != CARDS and not i in laid and (info.mess_seats[i][0] as Vector3).distance_to(CRATE) > 1.1:
			stops.append([info.mess_seats[i][0], info.mess_seats[i][1], "eat", SEAT])
	stops.append([vend + Vector3(-1.15, 0, 0), vend, "stand", 0.0])
	stops.append([Vector3(-1.5, 0, Z.y - 0.75), Vector3(-1.5, 0, Z.y + 3.0), "stand", 0.0])
	RoomDressing.add_stops(info, pivot, stops)
	# Nobody eats at the card table. Your seat there, and across from you the
	# three others', from your left to your right.
	info.card_seats = []
	for k in [CARDS * 6 + 1, CARDS * 6 + 3, CARDS * 6 + 4, CARDS * 6 + 5]:
		info.card_seats.append([RoomDressing._xf(pivot, Transform3D(Basis.IDENTITY, info.mess_seats[k][0])).origin,
			RoomDressing._xf(pivot, Transform3D(Basis.IDENTITY, info.mess_seats[k][1])).origin])
	_wool(root, Vector2(0.625, 1.66), TABLES[CARDS] + Vector3(0.045, TOP, 0))
	for e in RINGS:
		_ring(root, TABLES[e[0]] + Vector3(e[1], TOP + 0.0004, e[2]), e[3])
	info.card_table = TABLES[CARDS] + Vector3(0, TOP + CLOTH, 0)

	RoomDressing._lay_shade(root, info, pivot.transform)
	RoomDressing._set_layer(shell, RoomDressing.ANNEX_LAYER)
	for lt in shell.find_children("*", "Light3D", true, false):
		(lt as Light3D).light_cull_mask = 1 << (RoomDressing.ANNEX_LAYER - 1)


static func _part(root: Node3D, mesh: Mesh, at: Transform3D, paint: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = paint
	root.add_child(mi)
	mi.transform = at
	return mi


## The table with its benches further out and its top narrower, for legs to get
## in between, and all three of brushed steel (the model's own is stretched
## eight times along them).
static var _roomy: ArrayMesh

static func _with_room(table: Node3D) -> void:
	for n in [table] + table.find_children("*", "MeshInstance3D", true, false) if table != null else []:
		if not n is MeshInstance3D or n.mesh == null:
			continue
		if _roomy == null:
			_roomy = ArrayMesh.new()
			# (its benches run along x in the mesh)
			var half: float = n.mesh.get_aabb().end.z
			# The benches (-1, 1) and the top (0): how high, and the corners of its rim: where, normal
			var tops := {}
			for k in [-1, 0, 1]:
				tops[k] = [TOP if k == 0 else SEAT, PackedVector3Array(), PackedVector3Array()]
			for i in n.mesh.get_surface_count():
				var a: Array = n.mesh.surface_get_arrays(i)
				var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
				var whose := PackedInt32Array()
				whose.resize(v.size())
				for j in v.size():
					var out := absf(v[j].z)
					if out > half * 0.632:
						whose[j] = int(signf(v[j].z))
						v[j].z += WIDER * signf(v[j].z)
					elif v[j].y > 0.6885:
						v[j].z *= 1.0 - WIDER / 0.584
				a[Mesh.ARRAY_VERTEX] = v
				var rest := PackedInt32Array()
				var up: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
				var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
				for j in range(0, ix.size(), 3):
					var top: Array = tops[whose[ix[j]]]
					var least := minf(v[ix[j]].y, minf(v[ix[j + 1]].y, v[ix[j + 2]].y))
					if least > float(top[0]) - (0.052 if top[0] == TOP else 0.068):
						for k in 3:
							top[1].append(v[ix[j + k]])
							top[2].append(up[ix[j + k]])
					else:
						rest.append_array(ix.slice(j, j + 3))
				a[Mesh.ARRAY_INDEX] = rest
				_roomy.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
				_roomy.surface_set_material(i, n.mesh.surface_get_material(i))
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			for k: int in tops:
				_top(st, tops[k], 0.5 + 0.26 * k)
			_roomy = st.commit(_roomy)
			_roomy.surface_set_material(_roomy.get_surface_count() - 1, _worn("mess_top", "mess_wear", STEEL, Vector2(1.0, 2.0)))
		n.mesh = _roomy


## A table in pieces, for one that has come apart or gone over: "table" and its
## benches "bench" (on +z) and "bench2", "table3" that has lost the legs at its
## -x end, and those "frame". Each where it stands in the whole one.
static func pieces(tint: Color) -> Dictionary:
	var holder := Node3D.new()
	var t := ShipKit.prop(holder, "mess_table", "Table", Vector3.ZERO, 0.0, tint)
	_with_room(t)
	var out := {}
	for n in ([t] + t.find_children("*", "MeshInstance3D", true, false)) if t != null else []:
		var mi := n as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		for s in mi.mesh.get_surface_count():
			var a := mi.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
			var to := {"table": PackedInt32Array(), "table3": PackedInt32Array(), "frame": PackedInt32Array(), "bench": PackedInt32Array(), "bench2": PackedInt32Array()}
			for j in range(0, ix.size(), 3):
				var box := AABB(v[ix[j]], Vector3.ZERO).expand(v[ix[j + 1]]).expand(v[ix[j + 2]])
				var three := ix.slice(j, j + 3)
				if box.position.z > 0.62 or box.end.z < -0.62:
					to["bench" if box.position.z > 0.0 else "bench2"].append_array(three)
					continue
				to.table.append_array(three)
				to["frame" if box.end.y < 0.6925 and box.end.x < -1.07 and box.position.x > -1.27 and absf(box.get_center().z) < 0.38 else "table3"].append_array(three)
			for k: String in to:
				if (to[k] as PackedInt32Array).is_empty():
					continue
				if not out.has(k):
					out[k] = ArrayMesh.new()
				a[Mesh.ARRAY_INDEX] = to[k]
				var st := SurfaceTool.new()
				st.create_from_arrays(a)
				st.deindex()               # (or it keeps the corners of the whole table)
				st.index()
				st.set_material(mi.get_active_material(s))
				st.commit(out[k])
	holder.free()
	return out


## A top with its rounded rim. The first UV is metres, running on down the rim;
## the second says where on `mess_wear` it lies: its middle is at `along` across that.
static func _top(st: SurfaceTool, top: Array, along: float) -> void:
	var at: PackedVector3Array = top[1]
	var up: PackedVector3Array = top[2]
	var all := Rect2(at[0].x, at[0].z, 0.0, 0.0)
	for p in at:
		all = all.expand(Vector2(p.x, p.z))
	var mid := all.get_center()
	for j in at.size():
		var p := at[j]
		var n := up[j] if p.y < float(top[0]) - 0.001 else Vector3.UP
		var q := Vector2(p.x, p.z) - mid + Vector2(n.x, n.z).normalized() * (float(top[0]) - p.y)
		st.set_uv(q + mid)
		st.set_uv2(q / WORN + Vector2(0.5, along))
		st.set_normal(n)
		st.set_tangent(Plane(1, 0, 0, 1))
		st.add_vertex(p)


## A picture that repeats (`tile` times over the whole), its bumps, and over it
## what happened to this one thing: that lies on the second UV, once.
static func _worn(what: String, wear: String, col: Color, tile: Vector2) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.albedo_texture = load(ShipKit.SKIN + what + ".jpg")
	m.normal_enabled = true
	m.normal_texture = load(ShipKit.SKIN + what + "_n.jpg")
	m.uv1_scale = Vector3(tile.x, tile.y, 1.0)
	m.detail_enabled = true
	m.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MUL
	m.detail_uv_layer = BaseMaterial3D.DETAIL_UV_2
	m.detail_albedo = load(ShipKit.SKIN + wear + ".png")
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if what == "mess_top":
		m.metallic = 0.6
		m.roughness = 0.62
		m.roughness_texture = load(ShipKit.SKIN + what + "_r.jpg")
		m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	else:
		m.roughness = 1.0
		m.metallic_specular = 0.15
	return m


## The cloth they play on: a thin slab of wool, its edge not quite straight.
## `size` along x and z, its middle at `at` on the table.
static func _wool(root: Node3D, size: Vector2, at: Vector3) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := Vector2i(50, 20)
	# (one row more on every side: its thickness, down to the table)
	for i in n.x + 3:
		for j in n.y + 3:
			var u := Vector2(clampf((i - 1.0) / n.x, 0, 1), clampf((j - 1.0) / n.y, 0, 1))
			var p := (u - Vector2(0.5, 0.5)) * size
			var rim := Vector2(absf(u.x - 0.5), absf(u.y - 0.5)) * 2.0
			p.x += signf(p.x) * pow(rim.x, 12.0) * (0.0022 * sin(u.y * 9.0 + signf(p.x)) + 0.0010 * sin(u.y * 31.0) - 0.004 * pow(rim.y, 16.0))
			p.y += signf(p.y) * pow(rim.y, 12.0) * (0.0022 * sin(u.x * 17.0 + signf(p.y)) + 0.0010 * sin(u.x * 53.0) - 0.004 * pow(rim.x, 40.0))
			var low := i == 0 or j == 0 or i == n.x + 2 or j == n.y + 2
			var out := Vector2(signf(i - 1.0 - n.x / 2.0) if i == 0 or i == n.x + 2 else 0.0, signf(j - 1.0 - n.y / 2.0) if j == 0 or j == n.y + 2 else 0.0)
			p += out * 0.0008
			st.set_uv(u)
			st.set_uv2(Vector2(u.y, u.x))
			st.set_normal(Vector3(out.x, 0.35, out.y).normalized() if low else Vector3.UP)
			st.set_tangent(Plane(1, 0, 0, 1))
			st.add_vertex(Vector3(p.x, 0.0 if low else CLOTH, p.y))
	for i in n.x + 2:
		for j in n.y + 2:
			var q := i * (n.y + 3) + j
			for v in [q, q + n.y + 3, q + 1, q + 1, q + n.y + 3, q + n.y + 4]:
				st.add_index(v)
	var mi := MeshInstance3D.new()
	mi.name = "Cloth"
	mi.mesh = st.commit()
	mi.material_override = _worn("card_cloth", "card_wear", Color(0.36, 0.43, 0.54), size / 0.16)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	mi.position = at


static func _ring(root: Node3D, at: Vector3, yaw: float) -> void:
	var mi := MeshInstance3D.new()
	mi.name = "Ring"
	var g := PlaneMesh.new()
	g.size = Vector2(0.092, 0.092)
	mi.mesh = g
	if _stain == null:
		_stain = StandardMaterial3D.new()
		_stain.albedo_texture = load(ShipKit.SKIN + "mug_ring.png")
		_stain.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_stain.roughness = 0.45
	mi.material_override = _stain
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	mi.position = at
	mi.rotation.y = yaw


static var _stain: StandardMaterial3D


## The door in wall 6, one leaf sliding left into the wall (command_room moves
## it, like the side door's).
static func _door(pivot: Node3D, root: Node3D, dist: float, info: Dictionary) -> void:
	# Modelled leaves and casing, and its name on a lit board.
	var x := RoomDressing.MESS_AT
	var h := RoomDressing.MESS_H
	var warm := Color("ffc27a")
	var at := Vector3(x, 0, dist + 0.17)
	var leaves := ShipKit.door(pivot, root, "Mess", at, RoomDressing.MESS_W, Color("6a6f76"), Color("9b9488"), warm, 1 | 1 << (RoomDressing.ANNEX_LAYER - 1))
	var board := ShipKit.board(pivot, "Board12", "MESS HALL", Vector3(x, h + 0.33, dist - 0.14), 0.0, warm)
	(board.get_child(-1) as Node3D).scale *= 1.35       # (to be read from the holotable)
	info.mess_door = {"leaves": leaves, "at": RoomDressing._xf(pivot, Transform3D(Basis.IDENTITY, Vector3(x, 0, dist))).origin}


## The galley behind the hatch: cookers and a prep bench in a warm light, a
## steel counter with food wells in front.
static func _galley(root: Node3D, info: Dictionary, pivot: Node3D, steel: Material, dark: Material) -> void:
	var z0 := HATCH.x
	var z1 := HATCH.y
	var zm := (z0 + z1) / 2.0
	var back := X.y + 2.3
	var tile := ShipKit.metal(Color("8d8a82"), 0.1, 0.6, "satin")
	RoomDressing._box(root, Vector3(2.1, 0.06, z1 - z0 + 0.6), Vector3(X.y + 1.25, -0.03, zm), dark)
	RoomDressing._box(root, Vector3(2.1, 0.06, z1 - z0 + 0.6), Vector3(X.y + 1.25, 2.7, zm), dark)
	RoomDressing._box(root, Vector3(0.1, 2.7, z1 - z0 + 0.6), Vector3(back, 1.35, zm), tile)
	for z in [z0 - 0.25, z1 + 0.25]:
		RoomDressing._box(root, Vector3(2.1, 2.7, 0.1), Vector3(X.y + 1.25, 1.35, z), tile)
	# The room's own panels on all three walls, in enamel, and a sheet of steel
	# behind the cookers.
	var z2 := z0 - 0.2
	var z3 := z1 + 0.2
	for e in [[Vector3(back - 0.05, 0, z2), Vector3(back - 0.05, 0, z3), Vector3.LEFT], [Vector3(X.y + 0.2, 0, z2), Vector3(back - 0.05, 0, z2), Vector3.BACK], [Vector3(X.y + 0.2, 0, z3), Vector3(back - 0.05, 0, z3), Vector3.FORWARD]]:
		ShipKit.wall(root, "WallAstra_Straight_Flat", e[0], e[1], e[2], "galley", 2.7, 2.4)
	RoomDressing._box(root, Vector3(0.03, 0.72, 3.3), Vector3(back - 0.19, 1.24, zm), steel)
	for z in [-1.0, 1.0]:
		RoomDressing._box(root, Vector3(0.05, 0.76, 0.035), Vector3(back - 0.19, 1.24, zm + z * 1.65), steel)
	for e in [["cooker_large", 11.5], ["cooking_station", 13.4]]:
		var c := EnvProps.prop("kitchen", e[0], Color(0.75, 0.74, 0.72))
		if c == null:
			continue
		root.add_child(c)
		var s := EnvProps.size_of(c)
		var k := minf(1.0, 1.7 / maxf(s.x, 0.01))
		c.scale *= k
		c.position = Vector3(back - 0.12 - s.z * k / 2.0, 0, e[1])
		c.rotation.y = -PI / 2.0
	# A shelf of tins and a hood over the cookers.
	RoomDressing._box(root, Vector3(0.7, 0.3, 2.8), Vector3(back - 0.42, 2.45, zm), steel)
	LampKit.on(info.mess_whole, Vector3(0.34, 0.02, 2.2), Vector3(back - 0.42, 2.27, zm), Color("ffd08a"), 1.5, {"throw": 0.0})
	ShipKit.probe(info.mess_whole, Vector3(X.y + 0.85, 1.4, zm), Vector3(3.0, 2.9, z1 - z0 + 0.5), Color("a8977f"), 0.42)
	_shelf(root, back - 0.17, Vector2(12.35, 14.5), 1.66, steel)
	# The counter: a front of plates, a steel top with four wells of food under
	# a warming bar.
	var cx := X.y - 0.3
	RoomDressing._box(root, Vector3(0.78, HATCH_Y.x - 0.02, z1 - z0 + 0.3), Vector3(cx, (HATCH_Y.x - 0.02) / 2.0, zm), dark)
	ShipKit.strip(root, "ShortWall_AccentStrip_Straight", Vector3(cx - 0.4, 0, z0 - 0.15), Vector3(cx - 0.4, 0, z1 + 0.15), Vector3.LEFT, "mess", 0.9, 1.0, 2.2)
	# (the top is laid round the pans, and they hang in it)
	var top := HATCH_Y.x + 0.005
	var hole := Vector2(0.40, 0.48)
	var long := z1 - z0 + 0.36
	var wells := [11.85, 13.09, 13.71]
	var in0 := cx + 0.14 - hole.x / 2.0
	var in1 := cx + 0.14 + hole.x / 2.0
	RoomDressing._box(root, Vector3(in0 - (cx - 0.44), 0.05, long), Vector3((in0 + cx - 0.44) / 2.0, top, zm), steel)
	RoomDressing._box(root, Vector3(cx + 0.56 - in1, 0.05, long), Vector3((cx + 0.56 + in1) / 2.0, top, zm), steel)
	var from := zm - long / 2.0
	for z: float in wells + [zm + long / 2.0 + hole.y / 2.0]:
		var to := z - hole.y / 2.0
		RoomDressing._box(root, Vector3(hole.x, 0.05, to - from), Vector3(cx + 0.14, top, (from + to) / 2.0), steel)
		from = z + hole.y / 2.0
	_seamless(root, Rect2(cx - 0.436, zm - long / 2.0 + 0.004, 0.992, long - 0.008), wells.map(func(z: float) -> Rect2: return Rect2(in0, z - hole.y / 2.0, hole.x, hole.y)), top + 0.0256, steel)
	for s in [-1.0, 1.0]:
		RoomDressing._box(root, Vector3(0.988, 0.038, 0.004), Vector3(cx + 0.06, top, zm + s * (long / 2.0 + 0.0015)), steel)
	# The rails you push your tray along: on brackets, a plate at either end, up
	# to the cabinet the used ones go into.
	var r0 := z0 - 0.15
	var r1 := SLOT - 0.232
	for x in [cx - 0.62, cx - 0.55, cx - 0.48]:
		RoomDressing._box(root, Vector3(0.025, 0.025, r1 - r0), Vector3(x, 0.86, (r0 + r1) / 2.0), steel)
	for z in [r0 - 0.004, r1 + 0.004]:
		RoomDressing._box(root, Vector3(0.185, 0.045, 0.010), Vector3(cx - 0.55, 0.858, z), steel)
	for z in [r0 + 0.20, lerpf(r0, r1, 0.36), lerpf(r0, r1, 0.69)]:
		RoomDressing._box(root, Vector3(0.24, 0.012, 0.032), Vector3(cx - 0.52, 0.841, z), dark)
		var stay := RoomDressing._box(root, Vector3(0.012, 0.245, 0.024), Vector3(cx - 0.50, 0.748, z), dark)
		stay.rotation.z = 0.86
	RoomDressing._box(root, Vector3(0.32, 0.06, 0.40), Vector3(RAILS.x + 0.02, 0.040, SLOT), dark)
	RoomDressing._box(root, Vector3(0.36, 0.80, 0.44), Vector3(RAILS.x, 0.468, SLOT), ShipKit.metal(Color("5b626a"), 0.4, 0.5, "satin"))
	RoomDressing._box(root, Vector3(0.012, 0.60, 0.38), Vector3(RAILS.x - 0.184, 0.53, SLOT), ShipKit.metal(Color("6c747d"), 0.4, 0.5, "satin"))
	RoomDressing._box(root, Vector3(0.022, 0.16, 0.018), Vector3(RAILS.x - 0.200, 0.62, SLOT - 0.15), steel)
	for k in 5:
		RoomDressing._box(root, Vector3(0.006, 0.012, 0.26), Vector3(RAILS.x - 0.181, 0.105 + 0.026 * k, SLOT), dark)
	RoomDressing._solid(info, RoomDressing._xf(pivot, Transform3D(Basis.IDENTITY, Vector3(RAILS.x, 0, SLOT))), Vector3(0.40, 0, 0.46))
	RoomDressing._solid(info, RoomDressing._xf(pivot, Transform3D(Basis.IDENTITY, Vector3(cx - 0.08, 0, zm))), Vector3(1.0, 0, z1 - z0 + 0.4))
	RoomDressing._stands(info, RoomDressing._xf(pivot, Transform3D(Basis.IDENTITY, Vector3(cx, 0, zm))), Vector2(0.8, z1 - z0 + 0.3), 0.85)
	_pot(info.mess_whole, info, pivot, Vector3(cx + 0.18, HATCH_Y.x + 0.03, 12.47), steel, _food("stew", 2.1))
	var what := ["stew", "beans", "rice"]
	for k in 3:
		var pan := MeshInstance3D.new()
		pan.mesh = _pan(hole)
		pan.material_override = steel
		pan.position = Vector3(cx + 0.14, top + 0.025, wells[k])
		root.add_child(pan)
		var dish := MeshInstance3D.new()
		dish.mesh = _helping(hole - Vector2.ONE * 0.022, k)
		dish.material_override = _food(what[k], 2.4)
		dish.position = pan.position + Vector3(0, -0.036, 0)
		(info.mess_whole as Node3D).add_child(dish)
	RoomDressing._box(root, Vector3(0.34, 0.06, 2.6), Vector3(cx + 0.14, 2.14, 12.78), steel)
	LampKit.on(info.mess_whole, Vector3(0.09, 0.02, 2.4), Vector3(cx + 0.14, 2.085, 12.78), Color("ffb060"), 2.0, {"each": 0.8, "throw": 0.0, "high": 0.04})
	for z in [11.52, 14.04]:
		RoomDressing._box(root, Vector3(0.04, 1.2, 0.04), Vector3(cx + 0.14, 1.53, z), steel)
	_line(info.mess_whole, info, pivot, steel, dark)
	# The frame round the hatch and the board over it.
	var frame := ShipKit.metal(RoomDressing.TRIM.lightened(0.12), 0.45, 0.5, "satin")
	for z in [z0 - 0.04, z1 + 0.04]:
		RoomDressing._box(root, Vector3(0.34, HATCH_Y.y - HATCH_Y.x + 0.1, 0.12), Vector3(X.y, (HATCH_Y.x + HATCH_Y.y) / 2.0, z), frame)
	RoomDressing._box(root, Vector3(0.34, 0.12, z1 - z0 + 0.2), Vector3(X.y, HATCH_Y.y + 0.02, zm), frame)
	ShipKit.strip(root, "ShortWall_MetalPlates_Straight", Vector3(X.y - 0.03, HATCH_Y.y + 0.08, z0), Vector3(X.y - 0.03, HATCH_Y.y + 0.08, z1), Vector3.LEFT, "mess", H - HATCH_Y.y - 0.08, 1.0, 2.0)
	# The menu: a letter board in a steel frame, a lamp over it.
	var menu := Node3D.new()
	menu.name = "Menu"
	menu.transform = Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(X.y - 0.075, H - 0.455, zm))
	root.add_child(menu)
	RoomDressing._box(menu, Vector3(2.44, 0.45, 0.03), Vector3(0, 0, 0.005), dark)
	for e in [[Vector3(2.54, 0.036, 0.05), Vector3(0, 0.235, 0.02)], [Vector3(2.54, 0.036, 0.05), Vector3(0, -0.235, 0.02)], [Vector3(0.036, 0.50, 0.05), Vector3(1.255, 0, 0.02)], [Vector3(0.036, 0.50, 0.05), Vector3(-1.255, 0, 0.02)]]:
		RoomDressing._box(menu, e[0], e[1], steel)
	var face := MeshInstance3D.new()
	face.mesh = RangeKit.quad(Vector2(2.48, 0.465), Rect2(0, 0, 1, 1))
	var board := StandardMaterial3D.new()
	board.albedo_texture = load(ShipKit.SKIN + "menu_board.jpg")
	board.normal_enabled = true
	board.normal_texture = load(ShipKit.SKIN + "menu_board_n.jpg")
	board.roughness = 0.62
	face.material_override = board
	face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	face.position.z = 0.022
	menu.add_child(face)
	for x in [-0.62, 0.62]:
		RoomDressing._box(menu, Vector3(0.02, 0.02, 0.20), Vector3(x, 0.264, 0.10), steel).name = "LampArm%d" % signf(x)
	LampKit.put(menu, Transform3D(Basis(Vector3.RIGHT, PI * 0.72), Vector3(0, 0.274, 0.21)), LampKit.tube(Vector2(1.7, 0.035), Color("ffdca8"), 1.7, {"throw": 0.0, "bars": 0.0}))
	var on_it := ShipKit.spot(menu, Vector3(0, 0.24, 0.62), Vector3(0, -0.05, 0), Color("ffdca8"), 2.2, 76.0, 2.0)
	on_it.spot_angle_attenuation = 2.4        # (no hard edge on the beam beside it)
	ShipKit.lamp(root, Vector3(X.y + 0.35, 2.0, zm), Color("ffcf98"), 2.0, 4.4, false)
	ShipKit.lamp(root, Vector3(cx - 0.2, 1.5, 12.8), Color("ffb060"), 0.7, 2.2, false)


## The drinks machine's slot: lined with dark plate, a flap in it.
static func flap(machine: Node3D) -> void:
	if machine == null:
		return
	var plate := ShipKit.metal(Color("33383e"), 0.3, 0.5, "satin")
	for s in [-1.0, 1.0]:
		RoomDressing._box(machine, Vector3(0.006, 0.174, 0.062), Vector3(0.418 + s * 0.1155, 0.491, 0.569), plate)
		RoomDressing._box(machine, Vector3(0.236, 0.006, 0.062), Vector3(0.418, 0.491 + s * 0.0845, 0.569), plate)
	RoomDressing._box(machine, Vector3(0.225, 0.163, 0.002), Vector3(0.418, 0.491, 0.5405), Models.mat(Color("07090c"), 0.0, 1.0))
	var leaf := Node3D.new()
	leaf.name = "Flap"
	leaf.position = Vector3(0.418, 0.5725, 0.572)        # (it hangs from its upper edge)
	machine.add_child(leaf)
	RoomDressing._box(leaf, Vector3(0.225, 0.163, 0.006), Vector3(0, -0.0815, 0), plate)
	RoomDressing._box(leaf, Vector3(0.12, 0.014, 0.012), Vector3(0, -0.1425, 0.008), ShipKit.metal(Color("8b939b"), 0.4, 0.4, "satin"))


## One sheet over the pieces the counter's top is laid with, but for its `holes`.
static func _seamless(root: Node3D, all: Rect2, holes: Array, y: float, steel: Material) -> void:
	var xs := [all.position.x, all.end.x]
	var zs := [all.position.y, all.end.y]
	for h: Rect2 in holes:
		xs.append_array([h.position.x, h.end.x])
		zs.append_array([h.position.y, h.end.y])
	xs.sort()
	zs.sort()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in xs.size() - 1:
		for j in zs.size() - 1:
			var mid := Vector2(xs[i] + xs[i + 1], zs[j] + zs[j + 1]) / 2.0
			if xs[i + 1] - xs[i] < 0.0001 or zs[j + 1] - zs[j] < 0.0001 or holes.any(func(h: Rect2) -> bool: return h.has_point(mid)):
				continue
			for p in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
				st.set_color(Color.WHITE)
				st.set_normal(Vector3.UP)
				st.add_vertex(Vector3(xs[i + int(p[0])], y, zs[j + int(p[1])]))
	var mi := _part(root, st.commit(), Transform3D.IDENTITY, ShipKit.dressed(steel))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## What's to eat (tools/galley_food.py): "stew", "beans" or "rice", `scale` of
## its picture (40 cm of it) to the thing's own measure. The mugs' and bowls'
## round tops take a quarter of a picture each.
static func _food(kind := "stew", scale := 0.6) -> StandardMaterial3D:
	var key := "%s/%.2f" % [kind, scale]
	if not _foods.has(key):
		var m := StandardMaterial3D.new()
		m.roughness = 0.34 if kind == "stew" else 0.55
		m.albedo_texture = load(ShipKit.SKIN + "food_%s.jpg" % kind)
		m.normal_enabled = true
		m.normal_texture = load(ShipKit.SKIN + "food_%s_n.jpg" % kind)
		m.uv1_scale = Vector3(scale, scale, 1)
		_foods[key] = m
	return _foods[key]


static var _foods := {}
static var _pans := {}         # size -> Mesh, and what lies in it


## A steel pan hanging in the counter by its rim: `hole` is the opening. A
## loop with round corners, drawn from the edge of the rim over it and down.
static func _pan(hole: Vector2) -> Mesh:
	var key := "pan %s" % hole
	if _pans.has(key):
		return _pans[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# [how far out from the opening, how high, how worn]
	var line := [[0.026, 0.0, 0.8], [0.025, 0.007, 1.0], [0.020, 0.0095, 0.95], [0.004, 0.0095, 0.9], [-0.003, 0.006, 1.0], [-0.006, -0.002, 0.75], [-0.012, -0.05, 0.4]]
	const N := 6
	var loop := 4 * (N + 1)
	for e in line:
		var h := hole / 2.0 + Vector2.ONE * float(e[0])
		var r := 0.032 + float(e[0])
		for c in 4:
			var mid: Vector2 = Vector2(h.x - r, h.y - r) * ([Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)][c] as Vector2)
			for i in N + 1:
				var a := PI / 2.0 * (c + float(i) / N)
				st.set_color(Color.WHITE * float(e[2]))
				st.add_vertex(Vector3(mid.x + cos(a) * r, e[1], mid.y + sin(a) * r))
	for i in line.size() - 1:
		for j in loop:
			var p := i * loop + j
			var q := i * loop + (j + 1) % loop
			for v in [p, q, p + loop, p + loop, q, q + loop]:
				st.add_index(v)
	st.generate_normals()
	_pans[key] = st.commit()
	return _pans[key]


## A panful: heaped a little, and lower where it has been served from.
static func _helping(size: Vector2, seed: int) -> Mesh:
	var key := "food %s %d" % [size, seed]
	if _pans.has(key):
		return _pans[key]
	var n := FastNoiseLite.new()
	n.seed = seed + 3
	n.frequency = 7.0
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const C := 22
	const HEAP := [[0.004, 0.0], [0.016, 0.022], [0.020, 0.028]]       # how lumpy, how deep the spoon has been (stew runs level)
	var served := Vector2(-0.07, 0.10 - 0.06 * seed)
	for i in C + 1:
		for j in C + 1:
			var u := Vector2(float(i) / C, float(j) / C)
			var p := (u - Vector2.ONE * 0.5) * size
			var rim := clampf(minf(minf(u.x, 1.0 - u.x), minf(u.y, 1.0 - u.y)) * 5.0, 0.0, 1.0)
			var y := (0.5 + n.get_noise_2d(p.x, p.y)) * float(HEAP[seed][0]) * rim - float(HEAP[seed][1]) * exp(-pow(p.distance_to(served) / 0.085, 2.0))
			st.set_uv(p + Vector2(0.5, 0.5))
			st.add_vertex(Vector3(p.x, maxf(y, -0.012), p.y))
	for i in C:
		for j in C:
			var a := i * (C + 1) + j
			for v in [a, a + C + 1, a + 1, a + 1, a + C + 1, a + C + 2]:
				st.add_index(v)
	st.generate_normals()
	st.generate_tangents()
	_pans[key] = st.commit()
	return _pans[key]


## A steel shelf on the wall (x: its back, z from..to), tins and jars on it,
## ladles on the rail under it.
static func _shelf(root: Node3D, x: float, z: Vector2, y: float, steel: Material) -> void:
	var mid := (z.x + z.y) / 2.0
	RoomDressing._box(root, Vector3(0.27, 0.025, z.y - z.x), Vector3(x - 0.135, y, mid), steel)
	RoomDressing._box(root, Vector3(0.012, 0.05, z.y - z.x), Vector3(x - 0.27, y + 0.012, mid), steel)
	for e in [z.x + 0.12, mid, z.y - 0.12]:
		RoomDressing._box(root, Vector3(0.22, 0.09, 0.02), Vector3(x - 0.11, y - 0.055, e), steel)
	RoomDressing._box(root, Vector3(0.014, 0.014, z.y - z.x - 0.16), Vector3(x - 0.225, y - 0.085, mid), steel)
	var tin := [[0.0, 0.0], [0.062, 0.0], [0.065, 0.004], [0.062, 0.010], [0.062, 0.185], [0.065, 0.191], [0.062, 0.195], [0.058, 0.191], [0.0, 0.190]]
	var jar := [[0.0, 0.0], [0.040, 0.0], [0.046, 0.008], [0.046, 0.105], [0.036, 0.122], [0.036, 0.126], [0.041, 0.127], [0.041, 0.148], [0.0, 0.150]]
	var kinds := [ShipKit.metal(Color("9c6f3a"), 0.3, 0.5, "satin"), ShipKit.metal(Color("5f6f52"), 0.3, 0.5, "satin"), steel, ShipKit.metal(Color("8a4632"), 0.3, 0.5, "satin")]
	for k in 11:
		if k in [4, 8]:
			continue            # (somebody took one)
		var big := k % 4 != 2
		var t := _turned("tin" if big else "jar", tin if big else jar, kinds[(k * 3 + k / 4) % 4])
		t.position = Vector3(x - 0.14 + 0.03 * sin(k * 2.1), y + 0.0125, z.x + 0.17 + k * 0.178 + 0.02 * sin(k * 4.0))
		root.add_child(t)
	var ladle := [[0.0, -0.040], [0.022, -0.034], [0.036, -0.018], [0.040, 0.0], [0.038, 0.001], [0.033, -0.016], [0.020, -0.030], [0.0, -0.035]]
	var grip := Models.mat(Color("202327"), 0.2, 0.6)
	for k in 4:
		var at := Vector3(x - 0.241, y - 0.079, z.x + 0.42 + k * 0.16)
		var long := 0.30 + 0.03 * (k % 2)
		RoomDressing._box(root, Vector3(0.010, long, 0.024), at + Vector3(0, -long / 2.0, 0), grip)
		# (hooked over the rail)
		RoomDressing._box(root, Vector3(0.034, 0.005, 0.014), at + Vector3(0.012, 0.0025, 0), steel)
		RoomDressing._box(root, Vector3(0.005, 0.018, 0.014), at + Vector3(0.0265, -0.009, 0), steel)
		var cup := _turned("ladle", ladle, steel)
		cup.position = at + Vector3(-0.036, -long, 0)
		root.add_child(cup)


## The stew pot, and where the cook stands behind it (info.cook, room space:
## the command room puts Stew there, MessCook).
static func _pot(root: Node3D, info: Dictionary, pivot: Node3D, at: Vector3, steel: Material, stew: Material) -> void:
	var pot := _turned("pot", [[0.0, 0.0], [0.200, 0.0], [0.208, 0.003], [0.2105, 0.012], [0.211, 0.020], [0.2285, 0.230], [0.229, 0.236], [0.231, 0.239], [0.243, 0.240], [0.247, 0.248], [0.243, 0.256], [0.230, 0.257], [0.224, 0.250], [0.2235, 0.242], [0.217, 0.190], [0.0, 0.189]], steel, 48)
	pot.position = at
	root.add_child(pot)
	var m := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.2215
	c.bottom_radius = 0.2215
	c.height = 0.012
	c.radial_segments = 48
	m.mesh = c
	m.material_override = stew
	m.position = at + Vector3(0, 0.222, 0)
	root.add_child(m)
	for s in [-1.0, 1.0]:
		var pts := PackedVector3Array()
		for p in [[-0.062, 0.0], [-0.062, 0.026], [-0.056, 0.040], [-0.042, 0.048], [0.042, 0.048], [0.056, 0.040], [0.062, 0.026], [0.062, 0.0]]:
			pts.append(at + Vector3(p[0], 0.2, s * (0.212 + float(p[1]))))
		_part(root, RangeKit.cable(pts, 0.0085), Transform3D.IDENTITY, steel)
	var here := func(p: Vector3) -> Vector3: return RoomDressing._xf(pivot, Transform3D(Basis.IDENTITY, p)).origin
	# (beside it rather than behind it: he leans over the counter to serve)
	info.cook = {"at": here.call(Vector3(at.x + 0.52, 0, at.z - 0.42)), "face": here.call(Vector3(at.x - 3.0, 0, at.z - 0.42)),
		"pot": here.call(at + Vector3(0, 0.25, 0))}


## The line at the counter, left to right: clean trays, mugs and bowls, the pot
## where Stew fills them, and at the far end a slot the used trays go into.
## info.mess_line has it all in room space for the clones who come to eat
## (CrewMeal): where they stand, and where things are.
static func _line(root: Node3D, info: Dictionary, pivot: Node3D, steel: Material, dark: Material) -> void:
	var face := Basis(Vector3.UP, PI / 2.0)          # as a man at the counter has it: x to his left, z ahead
	var top := HATCH_Y.x + 0.031
	var pile := Transform3D.IDENTITY
	for k in 9:
		pile = Transform3D(face * Basis(Vector3.UP, 0.03 * sin(k * 2.0)), Vector3(RAILS.x, RAILS.y + k * 0.014, 10.82))
		var t := tray()
		root.add_child(t)
		t.transform = pile
	var mugs: Array[Node3D] = []
	for k in 6:
		var m := mug()
		root.add_child(m)
		m.transform = Transform3D(face * Basis(Vector3.UP, 0.8 + 0.3 * sin(k * 3.0)), Vector3(3.735 + 0.1 * (k % 2), top, 11.03 + 0.1 * floorf(k / 2.0)))
		mugs.append(m)
	var bowls: Array[Node3D] = []
	for k in 6:
		var b := bowl()
		b.get_node("Stew").visible = false
		b.get_node("Spoon").visible = k == 5
		root.add_child(b)
		b.transform = Transform3D(face, Vector3(3.775, top + k * 0.016, 11.52))
		bowls.append(b)
	# The slot for used trays, with a flap of dark rubber.
	var end := Vector3(RAILS.x, RAILS.y, SLOT)
	RoomDressing._box(root, Vector3(0.36, 0.02, 0.44), end + Vector3(0, 0.235, 0), steel)
	RoomDressing._box(root, Vector3(0.02, 0.245, 0.44), end + Vector3(-0.17, 0.1025, 0), steel)
	RoomDressing._box(root, Vector3(0.02, 0.172, 0.44), end + Vector3(0.17, 0.151, 0), steel)      # (it stands on the counter's edge)
	RoomDressing._box(root, Vector3(0.285, 0.245, 0.02), end + Vector3(-0.0175, 0.1025, 0.2), dark)
	RoomDressing._box(root, Vector3(0.315, 0.09, 0.012), end + Vector3(0, 0.18, -0.2), Models.mat(Color("15171b"), 0.0, 0.9))
	RoomDressing._box(root, Vector3(0.36, 0.062, 0.014), end + Vector3(0, 0.274, -0.213), steel)
	LampKit.on(root, Vector3(0.28, 0.014, 0.012), end + Vector3(0, 0.276, -0.2205), Color("ffb060"), 1.4, {"out": Vector3.FORWARD, "throw": 0.0})
	var here := func(p: Vector3) -> Vector3: return RoomDressing._xf(pivot, Transform3D(Basis.IDENTITY, p)).origin
	var put := func(x: Transform3D) -> Transform3D: return RoomDressing._xf(pivot, x)
	var stand := func(z: float, what: String) -> Dictionary:
		return {"name": "the line: " + what, "room": "mess", "deck": "hub", "kind": "line", "what": what, "at": here.call(Vector3(3.12, 0, z)), "face": here.call(Vector3(4.4, 0, z))}
	info.mess_line = {
		"stops": [stand.call(11.2, "take"), stand.call(12.05, "serve"), stand.call(13.98, "drop")],
		"tray": put.call(pile.translated(Vector3(0, 0.014, 0))), "mug": mugs[0], "bowl": bowls[5],
		"take": put.call(Transform3D(face, Vector3(RAILS.x, RAILS.y, 11.27))),
		"serve": put.call(Transform3D(face, Vector3(3.745, HATCH_Y.x + 0.034, 12.05))),
		"drop": put.call(Transform3D(face, Vector3(RAILS.x, RAILS.y, 14.0))),
		"gone": put.call(Transform3D(face, Vector3(RAILS.x, RAILS.y, 14.67)))}


# ---------------------------------------------------------------- what they eat off

static func tray(tint := Color(0.62, 0.645, 0.68)) -> Node3D:
	var h := Node3D.new()
	h.name = "Tray"
	ShipKit.prop(h, "tray", "Tray", Vector3.ZERO, 0.0, tint)
	return h


const BOWL_AT := Vector3(-0.045, 0.012, 0.0)    # on a tray (x to his left, z ahead of him)
const MUG_AT := Vector3(0.13, 0.012, 0.04)
const SPOON_REST := Vector3(-0.5, 0.62, -0.6)   # from the stew up its handle, in a hand

static func bowl() -> Node3D:
	var h := Node3D.new()
	h.name = "Bowl"
	h.add_child(_turned("bowl", [[0.0, 0.004], [0.034, 0.0], [0.04, 0.004], [0.064, 0.03], [0.071, 0.052], [0.068, 0.053], [0.06, 0.031], [0.036, 0.008], [0.0, 0.007]], Models.mat(Color("c9c3b4"), 0.05, 0.4)))
	var stew := MeshInstance3D.new()
	stew.name = "Stew"
	var c := CylinderMesh.new()
	c.top_radius = 1.0
	c.bottom_radius = 0.9
	c.height = 0.006
	c.radial_segments = 24
	stew.mesh = c
	stew.material_override = _food()
	h.add_child(stew)
	fill(h, 1.0)
	RoomDressing._no_shadow(h)           # (so low that a lamp draws only its rim)
	var s := spoon()
	s.transform = spoon_lies()
	h.add_child(s)
	return h


## Left in a bowl: on its bottom, the handle on the rim.
static func spoon_lies() -> Transform3D:
	return Transform3D(Basis.looking_at(Vector3(0.583, -0.415, 0.699), Vector3.UP), Vector3(0.0077, 0.0175, 0.0092))


## How much stew is left in a bowl (0 to 1).
static func fill(b: Node3D, k: float) -> void:
	var stew := b.get_node("Stew") as Node3D
	stew.visible = k > 0.02
	var y := lerpf(0.01, 0.043, k)
	var r := lerpf(0.036, 0.064, sqrt(k))
	stew.position.y = y
	stew.scale = Vector3(r, 1.0, r)


static func mug() -> Node3D:
	var h := Node3D.new()
	h.name = "Mug"
	h.add_child(_turned("mug", [[0.0, 0.0], [0.033, 0.0], [0.036, 0.006], [0.038, 0.09], [0.034, 0.09], [0.032, 0.01], [0.0, 0.01]], Models.mat(Color("6f7a86"), 0.4, 0.4)))
	var caf := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.0335
	c.bottom_radius = 0.0335
	c.height = 0.002
	caf.mesh = c
	caf.material_override = Models.mat(Color("2a1a10"), 0.0, 0.15)
	caf.position.y = 0.076
	h.add_child(caf)
	return h


## A spoon, the middle of its bowl at the origin and its handle along +z.
static func spoon() -> Node3D:
	var h := Node3D.new()
	h.name = "Spoon"
	var steel := Models.mat(Color("a9b0b8"), 0.7, 0.28)
	var b := MeshInstance3D.new()
	var m := SphereMesh.new()
	m.radius = 0.5
	m.height = 1.0
	m.radial_segments = 12
	m.rings = 6
	b.mesh = m
	b.scale = Vector3(0.03, 0.009, 0.042)
	b.material_override = steel
	h.add_child(b)
	RoomDressing._box(h, Vector3(0.007, 0.004, 0.125), Vector3(0, 0.002, 0.08), steel)
	return h


## Somebody's tray: a bowl with some stew left in it, and a mug.
static func _meal(root: Node3D, at: Vector3, yaw: float, left: float) -> Node3D:
	var h := tray()
	h.position = at
	h.rotation.y = yaw
	root.add_child(h)
	var b := bowl()
	b.position = BOWL_AT
	fill(b, left)
	h.add_child(b)
	var m := mug()
	m.position = MUG_AT
	h.add_child(m)
	ShipShade.lay(h, [[Transform3D(Basis.IDENTITY, BOWL_AT - Vector3(0, 0.0162, 0)), Vector2(0.08, 0.0), 0.5, 0.045]])
	return h


static var _lathe := {}

## Something turned on a wheel: [radius, height] from the middle of its foot
## round its edge to the middle inside.
static func _turned(key: String, line: Array, mat: Material, n := 24) -> MeshInstance3D:
	if not _lathe.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in line.size():
			for j in n + 1:
				var a := TAU * (j % n) / n      # (the last corner on the first: one smooth side)
				st.set_smooth_group(0)
				st.set_uv(Vector2(float(j) / n, float(i) / line.size()))
				st.add_vertex(Vector3(cos(a) * line[i][0], line[i][1], sin(a) * line[i][0]))
		for i in line.size() - 1:
			for j in n:
				var p := i * (n + 1) + j
				var q := p + n + 1
				for v in [p, p + 1, q, q, p + 1, q + 1]:
					st.add_index(v)
		st.generate_normals()
		_lathe[key] = st.commit()
	var mi := MeshInstance3D.new()
	mi.mesh = _lathe[key]
	mi.material_override = mat
	return mi


## A slab from a to b (centre line on the floor), `t` thick, from y0 up to y1.
static func _slab(root: Node3D, info: Dictionary, pivot: Node3D, a: Vector3, b: Vector3, t: float, mat: Material, y0 := 0.0, y1 := H, solid := true) -> void:
	var m := (a + b) / 2.0
	var len := a.distance_to(b)
	var size := Vector3(len, y1 - y0, t) if absf(b.x - a.x) > absf(b.z - a.z) else Vector3(t, y1 - y0, len)
	var box := RoomDressing._box(root, size, Vector3(m.x, (y0 + y1) / 2.0, m.z), mat)
	if solid:
		RoomDressing._solid(info, RoomDressing._xf(pivot, box.transform), Vector3(size.x, 0, size.z))
