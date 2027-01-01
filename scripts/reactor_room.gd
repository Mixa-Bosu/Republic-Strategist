class_name ReactorRoom
extends RefCounted
## The Mixoo-1's reactor room, behind the hangar's ENGINE ROOM door: the core in
## the middle over a glowing pit, a rail and a walkway all round it, the
## engineer's desk, generators, coolant pipes and a gallery up the walls. Built
## in the hangar's own space (its deck is y 0), on its own light layer so the
## hangar's lamps stay out of it.

const X := Vector2(-11.5, 0.5)      # inside walls
const Z := Vector2(ShipDecks.HG_BACK + 0.4, ShipDecks.HG_BACK + 12.2)
const H := 8.0
const DOOR_X := -6.0
const DOOR_W := 1.8
const DOOR_H := 2.6
const CORE := Vector3(-5.5, 0, Z.x + 6.2)
const RAIL_R := 3.25
const DUCT_Y := 6.75                # how high the ducts lie
const DESK := Vector3(-2.7, 0, Z.x + 1.8)
const LAYER := 6
const GLOW := Color("6fdcff")


static func build(deck: Node3D, back: float, info: Dictionary) -> void:
	var root := Node3D.new()
	root.name = "ReactorRoom"
	deck.add_child(root)
	info.reactor = root
	info.pulses = []
	var wall := Models.mat(Color("1a1c20"), 0.5, 0.6)
	var trim := Models.mat(RoomDressing.TRIM, 0.65, 0.4)
	var dark := Models.mat(RoomDressing.DARK, 0.6, 0.45)
	var mid := Vector3((X.x + X.y) / 2.0, 0, (Z.x + Z.y) / 2.0)
	var w := X.y - X.x
	var l := Z.y - Z.x
	_door(deck, root, back, info)

	# --- the shell
	RoomDressing._box(root, Vector3(w + 0.4, 0.1, l + 0.4), mid + Vector3(0, -0.06, 0), dark)
	RoomDressing._box(root, Vector3(w + 0.4, 0.1, l + 0.4), mid + Vector3(0, H + 0.06, 0), dark)
	var d0 := DOOR_X - DOOR_W / 2.0
	var d1 := DOOR_X + DOOR_W / 2.0
	for e in [[Vector3((X.x - 0.2 + d0) / 2.0, H / 2.0, Z.x - 0.1), Vector3(d0 - X.x + 0.2, H, 0.2), true],
			[Vector3((d1 + X.y + 0.2) / 2.0, H / 2.0, Z.x - 0.1), Vector3(X.y + 0.2 - d1, H, 0.2), true],
			[Vector3(DOOR_X, (H + DOOR_H) / 2.0, Z.x - 0.1), Vector3(DOOR_W, H - DOOR_H, 0.2), false],
			[Vector3(X.x - 0.1, H / 2.0, mid.z), Vector3(0.2, H, l + 0.4), true],
			[Vector3(X.y + 0.1, H / 2.0, mid.z), Vector3(0.2, H, l + 0.4), true]]:
		RoomDressing._box(root, e[1], e[0], wall)
		if e[2]:
			RoomDressing._solid(info, Transform3D(Basis.IDENTITY, Vector3(e[0].x, 0, e[0].z)), Vector3(e[1].x + 0.1, 0, e[1].z + 0.1))
	for e in [[Vector3(X.x, 0, Z.x), Vector3(d0 - 0.14, 0, Z.x), Vector3.BACK], [Vector3(d1 + 0.14, 0, Z.x), Vector3(X.y, 0, Z.x), Vector3.BACK],
			[Vector3(X.x, 0, Z.x), Vector3(X.x, 0, Z.y), Vector3.RIGHT], [Vector3(X.y, 0, Z.x), Vector3(X.y, 0, Z.y), Vector3.LEFT]]:
		ShipKit.wall(root, "WallAstra_Straight_Flat", e[0], e[1], e[2], "engine_wall", 3.4, 4.0)
	RangeRoom.doorway(root, info, wall)                  # (the back wall has the firing range's door in it)
	# (over the door: plates, from its casing up to where the tops begin)
	var over := DOOR_H + 0.17
	ShipKit.strip(root, "ShortWall_MetalPlates_Straight", Vector3(d0 - 0.16, over, Z.x + 0.1), Vector3(d1 + 0.16, over, Z.x + 0.1), Vector3.BACK, "engine_wall", 3.4 - over, 1.0, 1.9)
	for e in [[Vector3(X.x, 0, Z.x), Vector3(X.y, 0, Z.x), Vector3.BACK], [Vector3(X.x, 0, Z.y), Vector3(X.y, 0, Z.y), Vector3.FORWARD],
			[Vector3(X.x, 0, Z.x), Vector3(X.x, 0, Z.y), Vector3.RIGHT], [Vector3(X.y, 0, Z.x), Vector3(X.y, 0, Z.y), Vector3.LEFT]]:
		ShipKit.tops(root, "TopCables_Straight", e[0], e[1], e[2], "engine", 3.4, 5.6, 4.0)
		ShipKit.strip(root, "ShortWall_Metal2_Straight", e[0] + Vector3(0, 5.6, 0) + e[2] * 0.05, e[1] + Vector3(0, 5.6, 0) + e[2] * 0.05, e[2], "engine", H - 5.6, 2.0, 4.0)
	ShipKit.deck(root, "Platform_Metal2", Vector2(X.x, Z.x - 0.4), Vector2(X.y, Z.y), 0.012, "engine_deck", 2.9)
	ShipKit.deck(root, "Platform_X", Vector2(X.x, Z.x), Vector2(X.y, Z.y), H - 0.01, "ceil_dark", 3.0, true)
	# Lattice posts in the corners, girders across the roof.
	for x in [X.x + 0.62, X.y - 0.62]:
		for z in [Z.x + 0.62, Z.y - 0.62]:
			ShipKit.put(root, "Column_Pipes", Vector3(x, 0, z), 0.0, Vector3(0.9, H / 5.0, 0.9), "engine")
			RoomDressing._solid(info, Transform3D(Basis.IDENTITY, Vector3(x, 0, z)), Vector3(0.85, 0, 0.85))
	for z in [CORE.z - 3.4, CORE.z + 3.4]:
		RoomDressing._box(root, Vector3(w, 0.34, 0.3), Vector3(mid.x, H - 0.2, z), trim)
	for x in [CORE.x - 3.4, CORE.x + 3.4]:
		RoomDressing._box(root, Vector3(0.3, 0.34, l), Vector3(x, H - 0.2, mid.z), trim)

	_core(root, info, trim, dark)
	_gallery(root, trim, dark)
	_plant(root, info, dark)
	_desk(root, deck, info, trim, dark)

	# --- light: the core's own, amber work lamps, a cool one at the door
	var heart := ShipKit.lamp(root, CORE + Vector3(0, 0.9, 0), GLOW, 3.0, 11.0, false)
	info.pulses.append({"light": heart, "base": 3.0, "amp": 0.55, "speed": 1.7})
	ShipKit.lamp(root, CORE + Vector3(0, 7.0, 0), Color("bfe6ff"), 1.8, 8.0, false)
	for e in [[Vector3(X.x + 1.6, 4.0, Z.x + 2.2), Color("ffb877"), 2.4, 8.5, true], [Vector3(X.y - 1.6, 4.0, Z.y - 2.2), Color("ffb877"), 2.4, 8.5, true],
			[Vector3(X.x + 1.6, 3.2, Z.y - 2.4), Color("9fc4e8"), 1.3, 6.5, false], [Vector3(X.y - 1.7, 3.0, Z.x + 2.0), Color("dfe9ff"), 1.5, 6.0, false]]:
		ShipKit.lamp(root, e[0], e[1], e[2], e[3], e[4])
	for e in [Vector3(X.x + 1.6, H - 0.05, Z.x + 2.2), Vector3(X.y - 1.6, H - 0.05, Z.y - 2.2)]:
		ShipKit.ceiling_panel(root, e, 1.6, 0.5, Color("ffd2a0"), 1.4)
	ShipKit.probe(root, mid + Vector3(0, H / 2.0, 0), Vector3(w + 0.2, H + 0.2, l + 0.2), Color("8497b0"), 0.6)

	# Who's on duty: Plasma, once you're aboard the Mixoo-1. He watches the core
	# from beside the desk.
	info.duty = {"who": "plasma", "at": RoomDressing._xf(deck, Transform3D(Basis.IDENTITY, DESK + Vector3(-1.75, 0, 0.1))).origin,
		"face": RoomDressing._xf(deck, Transform3D(Basis.IDENTITY, CORE)).origin, "anim": "gest/idle_neutral", "layer": LAYER, "room": "reactor"}
	RoomDressing.add_stops(info, deck, [
		[DESK + Vector3(0, 0, -1.05), DESK, "console", 0.0],
		[Vector3(X.x + 1.9, 0, Z.x + 3.6), Vector3(X.x, 0, Z.x + 3.6), "console", 0.0],
		[CORE + Vector3(-RAIL_R - 0.55, 0, 0), CORE, "stand", 0.0],
		[CORE + Vector3(-1, 0, -1).normalized() * (RAIL_R + 0.895), CORE, "work", 0.0],      # (a post of the rail is as far ahead of him as his torch reaches)
		[CORE + Vector3(0.6, 0, RAIL_R + 0.55), CORE, "lean", 0.0],
		[CORE + Vector3(-1.4, 0, -RAIL_R - 0.5), CORE, "stand", 0.0]])

	RoomDressing._lay_shade(root, info)
	RoomDressing._set_layer(root, LAYER)
	for lt in deck.find_children("*", "Light3D", true, false):
		var ours := root.is_ancestor_of(lt)
		if ours:
			(lt as Light3D).light_cull_mask = 1 << (LAYER - 1)
		else:
			(lt as Light3D).light_cull_mask &= ~(1 << (LAYER - 1))


## The core on its plinth: a pit of light under it, a hazard ring, the rail.
static func _core(root: Node3D, info: Dictionary, trim: Material, dark: Material) -> void:
	ShipKit.put(root, "Platform_Round1", CORE + Vector3(0, 0.03, 0), 0.0, Vector3(1.02, 1.6, 1.02), "engine_deck")
	var core := ShipKit.prop(root, "reactor", "Core", CORE + Vector3(0, 0.2, 0), 0.35)
	if core:
		ReactorPaint.core(core, info, GLOW)
	RoomDressing._solid(info, Transform3D(Basis.IDENTITY, CORE), Vector3(RAIL_R * 1.9, 0, RAIL_R * 1.1))
	RoomDressing._solid(info, Transform3D(Basis.IDENTITY, CORE), Vector3(RAIL_R * 1.1, 0, RAIL_R * 1.9))
	RoomDressing._solid(info, Transform3D(Basis(Vector3.UP, PI / 4.0), CORE), Vector3(RAIL_R * 1.9, 0, RAIL_R * 1.1))
	RoomDressing._solid(info, Transform3D(Basis(Vector3.UP, PI / 4.0), CORE), Vector3(RAIL_R * 1.1, 0, RAIL_R * 1.9))
	# Rings: light round the plinth, a hazard line on the deck, two rails.
	var own := LampKit.own(GLOW, 1.7)
	info.pulses.append({"own": own, "base": 1.7, "amp": 0.6, "speed": 1.7})
	root.set_meta("alarm", own)      # (ShipAlert)
	var lights := RangeKit.Heap.new([])
	LampKit.hoop(lights, Transform3D(Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP), CORE + Vector3(0, 0.2, 0)), 2.46, own, 1.2, {"out": true, "each": 0.52, "wide": 0.050, "throw": 0.30, "high": 0.040})
	lights.done(root)
	for e in [[3.02, 3.1, 0.03, SignKit.deck_paint(Color("c9a227"))],
			[RAIL_R - 0.03, RAIL_R + 0.03, 1.05, trim], [RAIL_R - 0.018, RAIL_R + 0.018, 0.58, trim]]:
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = e[0]
		tm.outer_radius = e[1]
		tm.rings = 72
		tm.ring_segments = 10
		ring.mesh = tm
		ring.position = CORE + Vector3(0, float(e[2]), 0)
		if float(e[2]) < 0.1:
			ring.scale.y = 0.15
		ring.material_override = e[3]
		root.add_child(ring)
	for k in 16:
		var a := k * TAU / 16.0
		var at := CORE + Vector3(sin(a), 0, cos(a)) * RAIL_R
		RoomDressing._box(root, Vector3(0.05, 1.05, 0.05), at + Vector3(0, 0.52, 0), trim).rotation.y = a
		if k % 2 == 0:
			RoomDressing._box(root, Vector3(0.16, 0.06, 0.16), at + Vector3(0, 0.03, 0), dark).rotation.y = a


## A gallery round three walls at 4.4 m, with its rail: nobody goes up there
## yet, it's what makes the room look as tall as it is.
static func _gallery(root: Node3D, trim: Material, dark: Material) -> void:
	var y := 4.4
	var mid := Vector3((X.x + X.y) / 2.0, 0, (Z.x + Z.y) / 2.0)
	var deep := 1.3
	for e in [[Vector3(X.x + deep / 2.0, y, mid.z), Vector3(deep, 0.1, Z.y - Z.x), 0], [Vector3(X.y - deep / 2.0, y, mid.z), Vector3(deep, 0.1, Z.y - Z.x), 0],
			[Vector3(mid.x, y, Z.y - deep / 2.0), Vector3(X.y - X.x - deep * 2.0, 0.1, deep), 1]]:
		RoomDressing._box(root, e[1], e[0], dark)
	for sx in [0, 1]:
		var x := X.x + deep if sx == 0 else X.y - deep
		for k in 2:
			ShipKit.put(root, "Prop_Rail_4", Vector3(x, y + 0.05, Z.x + 0.3 + 2.6 + k * 5.2), 0.0, Vector3(1, 1.15, 1.28), "engine")
		LampKit.on(root, Vector3(0.04, 0.036, Z.y - Z.x - deep), Vector3(x, y - 0.02, mid.z - deep / 2.0), RoomDressing.ORANGE, 1.2, {"out": Vector3.RIGHT if sx == 0 else Vector3.LEFT, "each": 1.6})
	for k in 2:
		ShipKit.put(root, "Prop_Rail_4", Vector3(X.x + deep + 2.35 + k * 4.7, y + 0.05, Z.y - deep), PI / 2.0, Vector3(1, 1.15, 1.17), "engine")
	LampKit.on(root, Vector3(X.y - X.x - deep * 2.0, 0.036, 0.04), Vector3(mid.x, y - 0.02, Z.y - deep), RoomDressing.ORANGE, 1.2, {"out": Vector3.FORWARD, "each": 1.6})
	# Brackets under it.
	for z in [Z.x + 2.2, mid.z, Z.y - 2.2]:
		for x in [X.x + deep / 2.0, X.y - deep / 2.0]:
			RoomDressing._box(root, Vector3(deep, 0.16, 0.12), Vector3(x, y - 0.12, z), trim)


## The plant round the walls: two generators, server cabinets, pipes.
static func _plant(root: Node3D, info: Dictionary, dark: Material) -> void:
	for at in [Vector3(X.x + 1.75, 0, Z.y - 1.6), Vector3(X.y - 1.75, 0, Z.y - 1.6)]:
		var gen := ShipKit.prop(root, "coil_tower", "Tower", at, 0.4)
		RoomDressing._solid(info, Transform3D(Basis.IDENTITY, at), Vector3(2.0, 0, 2.0))
		if gen != null:
			ReactorPaint.tower(gen, info, GLOW)
			RoomDressing._stands(info, gen.transform, Vector2(EnvProps.size_of(gen).x, EnvProps.size_of(gen).z) * 0.94)
		ShipKit.lamp(root, at + Vector3(0, 1.8, -1.3), GLOW, 0.7, 2.6, false)
	for e in [["ServerA", Z.x + 2.6], ["ServerB", Z.x + 4.7]]:
		var at := Vector3(X.x + 0.62, 0, float(e[1]))
		ShipKit.prop(root, "servers", String(e[0]), at, PI / 2.0, Color(1.6, 1.6, 1.65))
		RoomDressing._solid(info, Transform3D(Basis.IDENTITY, at), Vector3(0.75, 0, 2.0), 1.0)
	# Coolant: big runs along the walls, from the core's crown to the walls,
	# and the red feed lines.
	var pipes := [["RunB", Vector3(X.y - 0.35, 1.1, Z.x + 6.0), 0.0, 1.0], ["RunA", Vector3(X.x + 0.35, 2.6, Z.x + 7.8), PI, 0.9],
		["RedRun", Vector3(X.y - 0.32, 0.5, Z.x + 3.85), 0.0, 1.0], ["RedStraight", Vector3(X.y - 0.3, 2.95, Z.x + 8.2), 0.0, 1.2],
		["RedRun", Vector3(-9.3, 0.6, Z.x + 0.35), PI / 2.0, 1.0]]
	# Behind the engineer's desk three of them come up through the deck and go on
	# to the roof, one with a valve on it.
	for e in [[-1.62, 0.085, Color("454d53")], [-1.32, 0.085, Color("454d53")], [-1.07, 0.05, Color("633a2b")]]:
		RoomDressing._pipe(root, Vector3(e[0], 0.03, Z.x + 0.42), Vector3(e[0], H, Z.x + 0.42), e[1], e[2], 1.6, 0.30)
	RoomDressing._solid(info, Transform3D(Basis.IDENTITY, Vector3(-1.35, 0, Z.x + 0.35)), Vector3(0.85, 0, 0.5))
	for e in pipes:
		var at: Vector3 = e[1]
		var wall := Vector3(X.y - at.x, 0, 0) if at.x > X.y - 1.0 else (Vector3(X.x - at.x, 0, 0) if at.x < X.x + 1.0 else Vector3(0, 0, Z.x - at.z))
		ShipKit.pipe_run(root, String(e[0]), at, float(e[2]), Color.WHITE, float(e[3]), wall, true)
	# ("Why's there a bandage on my coolant pipe?" Plasma put it on. It's holding.)
	EmptyBeds.bandage(root, Vector3(X.y - 0.35, 1.86, Z.x + 4.85), Vector3(X.y - 0.35, 1.86, Z.x + 5.3), 0.122)
	# Four thick ducts from the core's crown: out at a slant, round a bend and
	# square into the walls.
	for e in [[Vector3(1, 0, 1), Vector3.RIGHT, X.y - CORE.x], [Vector3(1, 0, -1), Vector3.FORWARD, CORE.z - Z.x],
			[Vector3(-1, 0, -1), Vector3.LEFT, CORE.x - X.x], [Vector3(-1, 0, 1), Vector3.BACK, Z.y - CORE.z]]:
		_duct(root, CORE + Vector3(0, DUCT_Y, 0), (e[0] as Vector3).normalized(), e[1], e[2], dark)
	# The crown the ducts meet in, up to the roof.
	var crown := MeshInstance3D.new()
	var km := CylinderMesh.new()
	km.top_radius = 1.0
	km.bottom_radius = 0.62
	km.height = 1.75
	crown.mesh = km
	crown.material_override = ShipKit.metal(Color("4c545d"), 0.35, 0.5)
	crown.position = CORE + Vector3(0, 7.1, 0)
	root.add_child(crown)
	# Tool chest and spares by the door.
	for e in [["ammo", "Ammo", Vector3(X.x + 2.2, 0, Z.x + 0.75), PI / 2.0, 1.0], ["crate", "Crate", Vector3(X.y - 1.75, 0, Z.x + 4.8), 0.1, 0.9]]:
		var p := ShipKit.prop(root, e[0], e[1], e[2], e[3], Color(1.1, 1.1, 1.1), e[4])
		RoomDressing._solid(info, Transform3D(Basis.IDENTITY, e[2]), Vector3(1.05, 0, 1.0))
		if p != null:
			RoomDressing._stands(info, p.transform, Vector2(EnvProps.size_of(p).x, EnvProps.size_of(p).z) * float(e[4]))


## A duct from `from` along `dir`, then along `go` into the wall that stands
## `far` away that way. Flanges at the joints, hangers from the roof.
static func _duct(root: Node3D, from: Vector3, dir: Vector3, go: Vector3, far: float, dark: Material) -> void:
	const R := 0.2
	const BEND := 0.75
	var corner := from + dir * 2.9 * sqrt(2.0)
	var cut := BEND * tan(PI / 8.0)
	var hub := corner - dir * cut + (go - dir * go.dot(dir)).normalized() * BEND
	var pts := [from + dir * 0.5, corner - dir * cut]
	for k in range(1, 12):
		pts.append(hub + (corner - dir * cut - hub).slerp(corner + go * cut - hub, k / 12.0))
	pts.append(corner + go * cut)
	var wall := from + go * far
	wall += (corner - wall) - go * (corner - wall).dot(go)
	pts.append(wall + go * 0.1)
	var pipe := MeshInstance3D.new()
	pipe.mesh = RunMineKit.tube(pts, R, 36)
	pipe.material_override = ShipKit.metal(Color("7c838a") if go.x != 0.0 else Color("7f4a34"), 0.35, 0.5)
	root.add_child(pipe)
	var parts := []
	for e in [[from + dir * 1.5, dir], [corner - dir * (cut + 0.04), dir], [corner + go * (cut + 0.04), go]]:
		parts.append_array(RunMineKit.flange(e[0], e[1], R))
	# The sleeve it goes through the wall in.
	var x := go.cross(Vector3.UP)
	parts.append(RunMineKit.turned([[R - 0.01, -0.34], [R + 0.05, -0.34], [R + 0.07, -0.32], [R + 0.07, -0.25], [R + 0.17, -0.23], [R + 0.19, -0.21], [R + 0.19, 0.05]],
		Transform3D(Basis(x, go, x.cross(go)), wall), 36))
	for i in 8:
		var a := TAU * i / 8.0 + 0.2
		parts.append(RunMineKit.rivet(wall - go * 0.232 + (x * cos(a) + Vector3.UP * sin(a)) * (R + 0.12), -go, 0.014))
	# A band round it and two rods up to the roof.
	for e in [[from + dir * 2.75, dir], [(corner + go * cut).lerp(wall, 0.5), go]]:
		var at: Vector3 = e[0]
		var way: Vector3 = e[1]
		var side := way.cross(Vector3.UP)
		parts.append(RunMineKit.turned([[R - 0.005, -0.035], [R + 0.014, -0.035], [R + 0.014, 0.035], [R - 0.005, 0.035]], Transform3D(Basis(side, way, side.cross(way)), at), 36))
		for s: float in [-1.0, 1.0]:
			var lug := at + side * s * (R + 0.04)
			parts.append(RunMineKit.strut(lug - side * s * 0.045, lug + side * s * 0.03, 0.055, 0.016))
			parts.append(RunMineKit.round_bar(lug + Vector3.DOWN * 0.03, Vector3(lug.x, H, lug.z), 0.011, 8))
			parts.append(RunMineKit.strut(Vector3(lug.x, H - 0.03, lug.z) - side * 0.05, Vector3(lug.x, H - 0.03, lug.z) + side * 0.05, 0.10, 0.03))
	# The neck it leaves the crown by.
	var out := dir.cross(Vector3.UP)
	parts.append(RunMineKit.turned([[R, 0.52], [R + 0.11, 0.52], [R + 0.11, 0.80], [R + 0.09, 0.83], [R + 0.045, 0.85], [R + 0.045, 0.93], [R + 0.03, 0.95], [R, 0.95]],
		Transform3D(Basis(out, dir, out.cross(dir)), from), 36))
	RunMineKit.join(root, parts, dark)


## The engineer's desk, looking past the rail at the core.
static func _desk(root: Node3D, deck: Node3D, info: Dictionary, trim: Material, dark: Material) -> void:
	var case := ShipKit.metal(Color("3a434d"), 0.35, 0.55, "satin")
	var slot := ShipKit.metal(Color("0f1317"), 0.3, 0.6, "satin")
	# Its shell in the ship's smooth plate: the paint it came in, chalk-white
	# along the edges, looked like cut stone.
	var desk := ShipKit.prop(root, "desk", "Desk", DESK + Vector3(0, 0.42, 0), PI, Color(0.95, 0.97, 1.0))
	for mi: MeshInstance3D in desk.find_children("*", "MeshInstance3D", true, false) + ([desk] if desk is MeshInstance3D else []):
		for i in mi.mesh.get_surface_count():
			if mi.mesh.surface_get_material(i).resource_name == "main_desk":
				mi.set_surface_override_material(i, ShipKit.metal(Color("4d5864"), 0.35, 0.5, "satin"))
	# It bends in the middle. Under each half a foot, set back; on the side that
	# faces the core two hatches with louvres, for what hums inside.
	for e in [[Vector3(-0.64, 0, 0), 0.0, 1.62], [Vector3(0.85, 0, -0.46), 0.616, 1.50]]:
		var half := Node3D.new()
		half.position = DESK + (e[0] as Vector3) + (Vector3(0, 0, 0.74) if e[1] == 0.0 else Vector3(0, 0, 0.75))
		half.rotation.y = e[1]
		root.add_child(half)
		RoomDressing._stands(info, half.transform * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.25)), Vector2(float(e[2]) - 0.1, 0.36))
		RoomDressing._box(half, Vector3(float(e[2]) - 0.1, 0.42, 0.36), Vector3(0, 0.21, -0.25), ShipKit.metal(Color("1d232b"), 0.35, 0.5, "satin"))
		for x in [-0.36, 0.36]:
			RoomDressing._box(half, Vector3(0.60, 0.22, 0.016), Vector3(x, 0.58, 0.004), case)
			_louvres(half, Vector3(x, 0.58, 0.012), Vector2(0.44, 0.13), 4, case, slot)
	RoomDressing._solid(info, Transform3D(Basis.IDENTITY, DESK), Vector3(3.0, 0, 1.3))
	# Two readouts over it, each on a post on the desk's ridge (which turns back
	# at his left hand). You come from the core and see them from behind: their
	# housings, with louvres to let the heat out and a cable down the post.
	for e in [[Vector3(-0.72, 0, 0.44), -0.14, 1, GLOW], [Vector3(0.78, 0, -0.06), 0.48, 4, RoomDressing.ORANGE]]:
		var h := Node3D.new()
		h.position = DESK + (e[0] as Vector3) + Vector3(0, 1.62, 0)
		h.rotation = Vector3(0, PI + float(e[1]), 0)
		root.add_child(h)
		var scr := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(0.95, 0.55)
		scr.mesh = q
		scr.material_override = RoomScreens.screen_material(e[2], e[3], 31.0 + signf(e[1]), 1.7)
		h.add_child(scr)
		RoomDressing._box(h, Vector3(1.03, 0.63, 0.05), Vector3(0, 0, -0.035), case)
		RoomDressing._box(h, Vector3(0.80, 0.44, 0.05), Vector3(0, 0.0, -0.075), case)
		for side in [-1.0, 1.0]:
			_louvres(h, Vector3(side * 0.235, 0.02, -0.10), Vector2(0.24, 0.30), 7, case, slot, -1.0)
			RoomDressing._box(h, Vector3(0.03, 0.40, 0.03), Vector3(side * 0.46, 0, -0.072), trim)      # (to turn it by)
		# The post, its clamp and its foot.
		RoomDressing._box(h, Vector3(0.16, 0.20, 0.05), Vector3(0, -0.02, -0.12), trim)
		RoomDressing._box(h, Vector3(0.06, 0.62, 0.05), Vector3(0, -0.34, -0.115), trim)
		RoomDressing._box(h, Vector3(0.22, 0.03, 0.14), Vector3(0, -0.625, -0.09), trim)
		LampKit.on(h, Vector3(0.05, 0.05, 0.008), Vector3(0, 0.05, -0.147), e[3], 1.4, {"out": Vector3.FORWARD, "throw": 0.04})
		var cable := Models.mat(Color("15181c"), 0.0, 0.8)
		var way := [Vector3(0.30, -0.20, -0.09), Vector3(0.28, -0.31, -0.13), Vector3(0.17, -0.43, -0.14), Vector3(0.09, -0.54, -0.125), Vector3(0.075, -0.63, -0.10)]
		for k in way.size() - 1:
			EmptyBeds._tube(h, way[k], way[k + 1], 0.011, cable)
	info.engine_desk = RoomDressing._xf(deck, Transform3D(Basis.IDENTITY, DESK + Vector3(0, 1.0, 0))).origin


## A dark opening with slanted slats before it (`way`: which way it looks, along z).
static func _louvres(n: Node3D, at: Vector3, size: Vector2, count: int, slats: Material, slot: Material, way := 1.0) -> void:
	RoomDressing._box(n, Vector3(size.x, size.y, 0.008), at, slot)
	var step := size.y / (count + 0.5)
	for k in count:
		var fin := RoomDressing._box(n, Vector3(size.x - 0.01, step * 0.65, 0.010), at + Vector3(0, (count / 2.0 - 0.5 - k) * step, way * 0.008), slats)
		fin.rotation.x = -way * 0.55


## The door between hangar and reactor room; its leaf slides left.
static func _door(deck: Node3D, root: Node3D, back: float, info: Dictionary) -> void:
	# Modelled leaves and casing, its name on a lit board.
	var at := Vector3(DOOR_X, 0, back + 0.11)
	var leaves := ShipKit.door(deck, root, "Reactor", at, DOOR_W, Color("6f7780"), Color("7d8288"), GLOW, 1 | 1 << (LAYER - 1))
	ShipKit.board(deck, "Board12", "REACTOR", Vector3(DOOR_X, DOOR_H + 0.44, back - 0.225), 0.0, Color("ffc85a"), 1.55)
	ShipKit.control(deck, Vector3(DOOR_X + DOOR_W / 2.0 + 0.55, 1.35, back - 0.19), 0.0, Color("8793a1"), GLOW, 0, 5.0)
	info.engine_door = {"leaves": leaves, "at": RoomDressing._xf(deck, Transform3D(Basis.IDENTITY, Vector3(DOOR_X, 0, back))).origin}
