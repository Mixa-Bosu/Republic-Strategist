class_name MessHall
extends RefCounted
## The mess hall (v0.57, Casper: "we can get to work on the eating area"),
## behind the door in the war room's wall 6 that used to be sealed: four long
## tables, a serving hatch with the galley glowing behind it, a drinks machine,
## and a window along the whole back wall. Built in wall 6's own frame (x along
## the wall, z out of the room), lit only by its own lamps like the annex.

const X := Vector2(-4.6, 4.4)       # inside walls
const Z := Vector2(8.8, 17.6)
const H := 3.2
const HATCH := Vector2(10.7, 14.7)  # the galley's opening in the right wall
const HATCH_Y := Vector2(0.92, 2.4)
const TABLES := [Vector3(-2.85, 0, 10.85), Vector3(0.45, 0, 10.85), Vector3(-2.85, 0, 15.15), Vector3(0.45, 0, 15.15)]
const SEAT := 0.44
const TABLE_Y := 0.755
const RAILS := Vector2(3.53, 0.888)  # x and height of a tray slid along the counter


static func build(pivot: Node3D, dist: float, info: Dictionary) -> void:
	var root := Node3D.new()
	root.name = "MessHall"
	pivot.add_child(root)
	info.mess = root
	var wall := Models.mat(Color("23211f"), 0.4, 0.7)
	var trim := Models.mat(RoomDressing.TRIM, 0.6, 0.45)
	var dark := Models.mat(RoomDressing.DARK, 0.6, 0.5)
	var steel := Models.mat(Color("8f979f"), 0.55, 0.35)
	var mid := Vector3((X.x + X.y) / 2.0, 0, (Z.x + Z.y) / 2.0)
	var w := X.y - X.x
	var l := Z.y - Z.x
	_door(pivot, root, dist, info)

	# --- the shell: slabs you can't walk through, the kit's panels over them
	var g0 := RoomDressing.MESS_AT - RoomDressing.MESS_W / 2.0
	var g1 := RoomDressing.MESS_AT + RoomDressing.MESS_W / 2.0
	RoomDressing._box(root, Vector3(w + 0.4, 0.1, l + 0.4), mid + Vector3(0, -0.06, 0), dark)
	RoomDressing._box(root, Vector3(w + 0.4, 0.1, l + 0.4), mid + Vector3(0, H + 0.06, 0), dark)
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
			[Vector3(X.x, 0, Z.x), Vector3(X.x, 0, Z.y), Vector3.RIGHT, "WallAstra_Straight_Divided"],
			[Vector3(X.y, 0, Z.x), Vector3(X.y, 0, HATCH.x), Vector3.LEFT, "WallAstra_Straight_Flat"],
			[Vector3(X.y, 0, HATCH.y), Vector3(X.y, 0, Z.y), Vector3.LEFT, "WallAstra_Straight_Flat"],
			[Vector3(X.x, 0, Z.y), Vector3(X.y, 0, Z.y), Vector3.FORWARD, "WallWindow_Straight"]]:
		ShipKit.wall(root, e[3], e[0], e[1], e[2], "mess", H, 3.6)
	ShipKit.deck(root, "Platform_Metal2", Vector2(X.x, Z.x - 0.42), Vector2(X.y, Z.y), 0.012, "mess_deck", 2.2)
	ShipKit.deck(root, "Platform_DarkPlates", Vector2(X.x, Z.x), Vector2(X.y, Z.y), H - 0.01, "ceil", 2.2, true)
	# Two roof beams and a pipe run along the left wall.
	for z in [Z.x + 2.05, Z.x + 4.2, Z.x + 6.35]:
		RoomDressing._box(root, Vector3(w, 0.16, 0.2), Vector3(mid.x, H - 0.08, z), trim)
	for k in 2:
		var pipe := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.06 - k * 0.02
		cm.bottom_radius = cm.top_radius
		cm.height = l
		pipe.mesh = cm
		pipe.rotation.x = PI / 2.0
		pipe.position = Vector3(X.x + 0.34 + k * 0.16, H - 0.3, mid.z)
		pipe.material_override = Models.mat(Color("8a5a3c") if k == 0 else Color("6b7078"), 0.5, 0.45)
		root.add_child(pipe)

	_galley(root, info, pivot, steel, dark)

	# --- the tables, long side toward the window
	info.mess_seats = []
	var laid := []            # seats with somebody's tray still on the table
	for t in TABLES.size():
		var at: Vector3 = TABLES[t]
		ShipKit.prop(root, "mess_table", "Table", at, PI / 2.0, Color(1.35, 1.3, 1.22))
		RoomDressing._solid(info, RoomDressing._xf(pivot, Transform3D(Basis.IDENTITY, at)), Vector3(2.0, 0, 3.0))
		for side in [-1.0, 1.0]:
			for k in 3:
				var z := at.z + (k - 1) * 0.92
				info.mess_seats.append([Vector3(at.x + side * 0.86, SEAT - 0.42, z), Vector3(at.x, 0, z)])
				# Someone's left a tray here and there.
				if (t * 7 + k * 3 + int(side)) % 4 == 0:
					laid.append(info.mess_seats.size() - 1)
					_meal(root, Vector3(at.x + side * 0.42, TABLE_Y, z), -side * PI / 2.0, 0.15 + 0.1 * (k + t % 2))
	# --- the drinks machine at the back, stores by the door
	var vend := Vector3(X.y - 0.75, 0, Z.y - 1.15)
	ShipKit.prop(root, "vending", "Vending", vend, -PI / 2.0, Color(1.25, 1.25, 1.25))
	RoomDressing._solid(info, RoomDressing._xf(pivot, Transform3D(Basis.IDENTITY, vend)), Vector3(1.2, 0, 1.2))
	for e in [["crate", "Crate", Vector3(X.x + 0.75, 0, Z.y - 0.95), 0.12, 0.85], ["case", "Case", Vector3(X.x + 0.72, 0.85, Z.y - 0.95), 0.5, 0.62]]:
		ShipKit.prop(root, e[0], e[1], e[2], e[3], Color.WHITE, e[4])
	RoomDressing._solid(info, RoomDressing._xf(pivot, Transform3D(Basis.IDENTITY, Vector3(X.x + 0.75, 0, Z.y - 0.95))), Vector3(1.05, 0, 1.05))

	# --- light: a warm panel over each table, the window's cool, the machine's
	for t in TABLES.size():
		var at: Vector3 = TABLES[t]
		ShipKit.ceiling_panel(root, Vector3(at.x, H - 0.02, at.z), 0.5, 1.7, Color("ffe0b8"), 1.25)
		ShipKit.lamp(root, Vector3(at.x, H - 0.5, at.z), Color("ffd9ac"), 1.35, 5.2, t == 1 or t == 2)
	ShipKit.lamp(root, Vector3(2.4, H - 0.6, Z.x + 0.9), Color("ffe2c0"), 0.8, 3.6, false)
	ShipKit.lamp(root, Vector3(mid.x, 1.9, Z.y - 0.5), Color("8fb0ea"), 1.5, 5.0, false)
	ShipKit.lamp(root, vend + Vector3(-0.9, 1.3, 0), Color("7fd0ff"), 0.6, 2.4, false)
	ShipKit.probe(root, mid + Vector3(0, H / 2.0, 0), Vector3(w + 0.2, H + 0.2, l + 0.2), Color("a8977f"), 0.42)

	# --- who's in: Starrs telling a story over his stew, and Dumpling, once
	# he's arrived, across the table from him.
	# (their trays are theirs to carry once the clones roam: CrewMeal)
	info.mess_crew = []
	info.mess_trays = []
	for e in [["starrs", 8, "sitting_talking"], ["dumpling", 11, "sitting_idle"]]:
		var s: Array = info.mess_seats[e[1]]
		info.mess_crew.append({"who": e[0], "at": RoomDressing._xf(pivot, Transform3D(Basis.IDENTITY, s[0])).origin,
			"face": RoomDressing._xf(pivot, Transform3D(Basis.IDENTITY, s[1])).origin, "anim": e[2]})
		var side := signf(s[0].x - s[1].x)
		info.mess_trays.append(_meal(root, Vector3(s[1].x + side * 0.42, TABLE_Y, s[0].z), -side * PI / 2.0, 0.6))

	# --- where clones can stand, sit and eat (the walking clones use these)
	var stops := []
	for i in info.mess_seats.size():
		if not i in laid:
			stops.append([info.mess_seats[i][0], info.mess_seats[i][1], "eat", SEAT])
	stops.append([vend + Vector3(-1.15, 0, 0), vend, "stand", 0.0])
	stops.append([Vector3(-1.5, 0, Z.y - 0.75), Vector3(-1.5, 0, Z.y + 3.0), "stand", 0.0])
	RoomDressing.add_stops(info, pivot, stops)

	RoomDressing._set_layer(root, RoomDressing.ANNEX_LAYER)
	for lt in root.find_children("*", "Light3D", true, false):
		(lt as Light3D).light_cull_mask = 1 << (RoomDressing.ANNEX_LAYER - 1)


## The door in wall 6, one leaf sliding left into the wall (command_room moves
## it, like the side door's).
static func _door(pivot: Node3D, root: Node3D, dist: float, info: Dictionary) -> void:
	var at := RoomDressing.MESS_AT
	var w := RoomDressing.MESS_W
	var h := RoomDressing.MESS_H
	var trim := Models.mat(RoomDressing.TRIM, 0.7, 0.4)
	for x in [at - w / 2.0 - 0.07, at + w / 2.0 + 0.07]:
		RoomDressing._box(pivot, Vector3(0.14, h + 0.14, 0.4), Vector3(x, (h + 0.14) / 2.0, dist + 0.0), trim)
		RoomDressing._box(root, Vector3(0.14, h + 0.14, 0.3), Vector3(x, (h + 0.14) / 2.0, Z.x), trim)
	RoomDressing._box(pivot, Vector3(w + 0.28, 0.16, 0.4), Vector3(at, h + 0.08, dist + 0.0), trim)
	RoomDressing._box(root, Vector3(w + 0.28, 0.16, 0.3), Vector3(at, h + 0.08, Z.x), trim)
	RoomDressing._box(pivot, Vector3(w - 0.2, 0.035, 0.03), Vector3(at, h + 0.08, dist - 0.21), RoomDressing._emit(Color("ffcf8a"), 1.1))
	var leaf := Node3D.new()
	leaf.position = Vector3(at, 0, dist + 0.12)
	pivot.add_child(leaf)
	RoomDressing._box(leaf, Vector3(w, h, 0.08), Vector3(0, h / 2.0, 0), Models.mat(Color("2a3340"), 0.55, 0.45))
	RoomDressing._box(leaf, Vector3(w - 0.3, 0.08, 0.1), Vector3(0, h * 0.55, 0), trim)
	RoomDressing._box(leaf, Vector3(0.5, 0.12, 0.1), Vector3(0, 1.62, 0), RoomDressing._emit(Color("ffc27a"), 0.8))
	RoomDressing._box(leaf, Vector3(w - 0.4, 0.03, 0.1), Vector3(0, 0.25, 0), RoomDressing._emit(RoomDressing.ORANGE, 0.6))
	var sign := Label3D.new()
	sign.text = "MESS HALL"
	sign.font_size = 56
	sign.pixel_size = 0.0036
	sign.modulate = Color(1.0, 0.86, 0.62)
	sign.position = Vector3(at, h + 0.29, dist - 0.215)
	sign.rotation.y = PI
	pivot.add_child(sign)
	info.mess_door = {"leaf": leaf, "closed": at, "open": at - w + 0.08,
		"at": RoomDressing._xf(pivot, Transform3D(Basis.IDENTITY, Vector3(at, 0, dist))).origin}


## The galley behind the hatch: cookers and a prep bench in a warm light, a
## steel counter with food wells in front.
static func _galley(root: Node3D, info: Dictionary, pivot: Node3D, steel: Material, dark: Material) -> void:
	var z0 := HATCH.x
	var z1 := HATCH.y
	var zm := (z0 + z1) / 2.0
	var back := X.y + 2.3
	var tile := Models.mat(Color("8d8a82"), 0.1, 0.5)
	RoomDressing._box(root, Vector3(2.1, 0.06, z1 - z0 + 0.6), Vector3(X.y + 1.25, -0.03, zm), dark)
	RoomDressing._box(root, Vector3(2.1, 0.06, z1 - z0 + 0.6), Vector3(X.y + 1.25, 2.7, zm), dark)
	RoomDressing._box(root, Vector3(0.1, 2.7, z1 - z0 + 0.6), Vector3(back, 1.35, zm), tile)
	for z in [z0 - 0.25, z1 + 0.25]:
		RoomDressing._box(root, Vector3(2.1, 2.7, 0.1), Vector3(X.y + 1.25, 1.35, z), tile)
	ShipKit.strip(root, "ShortWall_MetalPlates_Straight", Vector3(back - 0.06, 0, z0 - 0.2), Vector3(back - 0.06, 0, z1 + 0.2), Vector3.LEFT, "mess", 2.7, 1.0, 2.2)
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
	RoomDressing._box(root, Vector3(0.5, 0.02, 2.4), Vector3(back - 0.42, 2.29, zm), RoomDressing._emit(Color("ffd08a"), 1.6))
	# The counter: a front of plates, a steel top with four wells of food under
	# a warming bar.
	var cx := X.y - 0.3
	RoomDressing._box(root, Vector3(0.78, HATCH_Y.x - 0.02, z1 - z0 + 0.3), Vector3(cx, (HATCH_Y.x - 0.02) / 2.0, zm), dark)
	ShipKit.strip(root, "ShortWall_AccentStrip_Straight", Vector3(cx - 0.4, 0, z0 - 0.15), Vector3(cx - 0.4, 0, z1 + 0.15), Vector3.LEFT, "mess", 0.9, 1.0, 2.2)
	RoomDressing._box(root, Vector3(1.0, 0.05, z1 - z0 + 0.36), Vector3(cx + 0.06, HATCH_Y.x + 0.005, zm), steel)
	for x in [cx - 0.62, cx - 0.55, cx - 0.48]:
		RoomDressing._box(root, Vector3(0.025, 0.025, z1 - z0 + 0.3), Vector3(x, 0.86, zm), steel)
	RoomDressing._solid(info, RoomDressing._xf(pivot, Transform3D(Basis.IDENTITY, Vector3(cx - 0.08, 0, zm))), Vector3(1.0, 0, z1 - z0 + 0.4))
	var food := [_food(Color("9a5a30")), _food(Color("9a5a30")), _food(Color("6f7a3c")), _food(Color("b08a4c"))]
	for k in 4:
		var z := 11.85 + k * 0.62
		if k == 1:
			_pot(root, info, pivot, Vector3(cx + 0.18, HATCH_Y.x + 0.03, z), steel, food[0])
			continue
		RoomDressing._box(root, Vector3(0.46, 0.03, 0.54), Vector3(cx + 0.14, HATCH_Y.x + 0.04, z), Models.mat(Color("5c636a"), 0.6, 0.35))
		var stew := RoomDressing._box(root, Vector3(0.4, 0.02, 0.48), Vector3(cx + 0.14, HATCH_Y.x + 0.052, z), food[k])
		stew.rotation.y = 0.0
	RoomDressing._box(root, Vector3(0.34, 0.06, 2.6), Vector3(cx + 0.14, 2.14, 12.78), steel)
	RoomDressing._box(root, Vector3(0.24, 0.02, 2.5), Vector3(cx + 0.14, 2.10, 12.78), RoomDressing._emit(Color("ffb060"), 1.8))
	for z in [11.52, 14.04]:
		RoomDressing._box(root, Vector3(0.04, 1.2, 0.04), Vector3(cx + 0.14, 1.53, z), steel)
	_line(root, info, pivot, steel, dark)
	# The frame round the hatch and the board over it.
	for z in [z0 - 0.04, z1 + 0.04]:
		RoomDressing._box(root, Vector3(0.34, HATCH_Y.y - HATCH_Y.x + 0.1, 0.12), Vector3(X.y, (HATCH_Y.x + HATCH_Y.y) / 2.0, z), Models.mat(RoomDressing.TRIM, 0.6, 0.45))
	RoomDressing._box(root, Vector3(0.34, 0.12, z1 - z0 + 0.2), Vector3(X.y, HATCH_Y.y + 0.02, zm), Models.mat(RoomDressing.TRIM, 0.6, 0.45))
	ShipKit.strip(root, "ShortWall_MetalPlates_Straight", Vector3(X.y - 0.03, HATCH_Y.y + 0.08, z0), Vector3(X.y - 0.03, HATCH_Y.y + 0.08, z1), Vector3.LEFT, "mess", H - HATCH_Y.y - 0.08, 1.0, 2.0)
	RoomDressing._box(root, Vector3(0.05, 0.5, 2.3), Vector3(X.y - 0.09, H - 0.38, zm), dark)
	var board := Label3D.new()
	board.text = "TODAY   ration stew\nTOMORROW   ration stew"
	board.font_size = 52
	board.pixel_size = 0.0034
	board.modulate = Color(1.0, 0.8, 0.5)
	board.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	board.position = Vector3(X.y - 0.13, H - 0.38, zm)
	board.rotation.y = -PI / 2.0
	root.add_child(board)
	ShipKit.lamp(root, Vector3(X.y + 0.35, 2.0, zm), Color("ffcf98"), 2.0, 4.4, false)
	ShipKit.lamp(root, Vector3(cx - 0.2, 1.5, 12.8), Color("ffb060"), 0.7, 2.2, false)


## Something thick and lumpy, wet on top (a photo of soil, if you must know).
static func _food(col: Color) -> StandardMaterial3D:
	var m := Models.mat(col, 0.0, 0.42)
	m.albedo_texture = load("res://assets/ground/farm_soil_albedo.jpg")
	m.normal_enabled = true
	m.normal_texture = load("res://assets/ground/farm_soil_normal.jpg")
	m.uv1_scale = Vector3(0.6, 0.6, 1)
	return m


## The stew pot, and where the cook stands behind it (info.cook, room space:
## the command room puts Stew there, MessCook).
static func _pot(root: Node3D, info: Dictionary, pivot: Node3D, at: Vector3, steel: Material, stew: Material) -> void:
	for e in [[0.23, 0.21, 0.25, 0.125, steel], [0.245, 0.245, 0.02, 0.25, steel], [0.215, 0.215, 0.012, 0.256, stew]]:
		var m := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = e[0]
		c.bottom_radius = e[1]
		c.height = e[2]
		c.radial_segments = 28
		m.mesh = c
		m.material_override = e[4]
		m.position = at + Vector3(0, e[3], 0)
		root.add_child(m)
	for s in [-1.0, 1.0]:
		RoomDressing._box(root, Vector3(0.12, 0.02, 0.05), at + Vector3(0, 0.2, s * 0.25), steel)
	var here := func(p: Vector3) -> Vector3: return RoomDressing._xf(pivot, Transform3D(Basis.IDENTITY, p)).origin
	# (beside it rather than behind it: he leans over the counter to serve)
	info.cook = {"at": here.call(Vector3(at.x + 0.52, 0, at.z - 0.42)), "face": here.call(Vector3(at.x - 3.0, 0, at.z - 0.42)),
		"pot": here.call(at + Vector3(0, 0.25, 0))}


## The line at the counter (v0.78), left to right: clean trays, mugs and
## bowls, the pot where Stew fills them, and at the far end a slot the used
## trays go into. info.mess_line has it all in room space for the clones who
## come to eat (CrewMeal): where they stand, and where things are.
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
	var end := Vector3(RAILS.x, RAILS.y, 14.66)
	RoomDressing._box(root, Vector3(0.36, 0.02, 0.44), end + Vector3(0, 0.235, 0), steel)
	RoomDressing._box(root, Vector3(0.02, 0.24, 0.44), end + Vector3(-0.17, 0.115, 0), steel)
	RoomDressing._box(root, Vector3(0.02, 0.24, 0.44), end + Vector3(0.17, 0.115, 0), steel)
	RoomDressing._box(root, Vector3(0.32, 0.23, 0.02), end + Vector3(0, 0.115, 0.2), dark)
	RoomDressing._box(root, Vector3(0.32, 0.09, 0.012), end + Vector3(0, 0.18, -0.2), Models.mat(Color("15171b"), 0.0, 0.9))
	RoomDressing._box(root, Vector3(0.3, 0.012, 0.012), end + Vector3(0, 0.25, -0.215), RoomDressing._emit(Color("ffb060"), 1.2))
	var here := func(p: Vector3) -> Vector3: return RoomDressing._xf(pivot, Transform3D(Basis.IDENTITY, p)).origin
	var put := func(x: Transform3D) -> Transform3D: return RoomDressing._xf(pivot, x)
	var stand := func(z: float, what: String) -> Dictionary:
		return {"name": "the line: " + what, "room": "mess", "deck": "hub", "kind": "line", "what": what, "at": here.call(Vector3(3.2, 0, z)), "face": here.call(Vector3(4.4, 0, z))}
	info.mess_line = {
		"stops": [stand.call(11.2, "take"), stand.call(12.05, "serve"), stand.call(13.98, "drop")],
		"tray": put.call(pile.translated(Vector3(0, 0.014, 0))), "mug": mugs[0], "bowl": bowls[5],
		"take": put.call(Transform3D(face, Vector3(RAILS.x, RAILS.y, 11.27))),
		"serve": put.call(Transform3D(face, Vector3(3.745, HATCH_Y.x + 0.034, 12.05))),
		"drop": put.call(Transform3D(face, Vector3(RAILS.x, RAILS.y, 14.0))),
		"gone": put.call(Transform3D(face, Vector3(RAILS.x, RAILS.y, 14.67)))}


# ---------------------------------------------------------------- what they eat off

static func tray() -> Node3D:
	var h := Node3D.new()
	h.name = "Tray"
	ShipKit.prop(h, "tray", "Tray", Vector3.ZERO, 0.0, Color(2.4, 2.45, 2.5))
	return h


const BOWL_AT := Vector3(-0.045, 0.012, 0.0)    # on a tray (x to his left, z ahead of him)
const MUG_AT := Vector3(0.13, 0.012, 0.04)
const SPOON_REST := Vector3(-0.5, 0.62, -0.6)   # from the stew up its handle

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
	stew.material_override = _food(Color("9a5a30"))
	h.add_child(stew)
	fill(h, 1.0)
	var s := spoon()
	s.position = Vector3(0.012, 0.026, 0.012)
	s.basis = Basis.looking_at(-SPOON_REST.normalized(), Vector3.UP)
	h.add_child(s)
	return h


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
	return h


static var _lathe := {}

## Something turned on a wheel: [radius, height] from the middle of its foot
## round its edge to the middle inside.
static func _turned(key: String, line: Array, mat: Material) -> MeshInstance3D:
	if not _lathe.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var n := 24
		for i in line.size():
			for j in n + 1:
				var a := TAU * j / n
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
