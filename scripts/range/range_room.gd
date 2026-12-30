class_name RangeRoom
extends RefCounted
## The firing range: a service tunnel behind the reactor room's back wall. Three
## lanes, two tracks to a lane for the droids, a trap at the far end that eats
## the bolts. In the hangar's own space, on its own light layer. You look down it
## along +z: your left is +x.
##
## This is what stands still, in one heap (RangeKit). What moves is RangeLane's
## (the droids), PlayerRange's (you) and CrewShoot's (the men).

const X := Vector2(-9.5, -2.5)
const DOOR_X := -6.0
const DOOR_W := 1.8
const DOOR_H := 2.6
const BACK := ReactorRoom.Z.y                # the reactor room's back wall
const Z0 := BACK + 0.4
const LINE := BACK + 5.1                     # the middle of the counters
const END := LINE + 22.7                     # the front of the trap's back plate
const DARK_END := END + 2.7                  # where the droids wait
const H := 3.6
const BAY := 5.0
const LAYER := 8
const ROOM_LAYER := 12           # the room itself besides, but not who is in it
const LANES := [-3.67, -6.0, -8.33]          # lane 1 is on your left
const SPLIT := [-4.835, -7.165]
const TRACK := 0.56                          # a track is this far off the middle of its lane
const GATE := Vector2(0.98, 2.36)            # the hole each track goes through
const GATE_Z := END - 0.36                   # and where its curtain hangs
const STAND := LINE - 0.80                   # where you stand
const BENCH := Vector3(X.x + 0.46, 0.0, LINE - 1.58)
const BOARD := Vector3(X.x + 0.135, 1.70, LINE - 1.14)
const RACK := Vector3(X.y - 0.10, 0, LINE - 1.44)
const COOL := Color("dce8ff")
const PLATE := Color("42464a")
const TRIM := Color("262729")
const STEEL := Color("4c4d4f")
const BLACK := Color("1c1e21")
const YELLOW := Color("b8891f")

## Where each gun hangs on the rack: [its middle across, up, how far up its
## barrel the fork is, where its name is, and across].
const PEGS := {
	"dc15a": [0.80, 1.58, 0.84, 0.86, 0.0], "dc15s": [0.40, 1.88, 0.80, 1.525, 0.0], "e5": [0.02, 1.90, 0.74, 1.525, 0.0],
	"dc17": [0.21, 1.17, 0.78, 0.945, 0.0], "z6": [-0.55, 1.58, 0.90, 0.80, 0.0]}


# ================================================================ the doorway in the reactor room

## The reactor room's side of it, in place of a wall: called while that room is
## made.
static func doorway(rr: Node3D, info: Dictionary, wall: Material) -> void:
	var rx := ReactorRoom.X
	var d0 := DOOR_X - DOOR_W / 2.0
	var d1 := DOOR_X + DOOR_W / 2.0
	for e in [[rx.x - 0.2, d0, 0.0], [d1, rx.y + 0.2, 0.0], [d0, d1, DOOR_H]]:
		var size := Vector3(e[1] - e[0], ReactorRoom.H - e[2], 0.2)
		var at := Vector3((e[0] + e[1]) / 2.0, (ReactorRoom.H + e[2]) / 2.0, BACK + 0.1)
		RoomDressing._box(rr, size, at, wall)
		if e[2] == 0.0:
			RoomDressing._solid(info, Transform3D(Basis.IDENTITY, Vector3(at.x, 0, BACK + 0.2)), Vector3(size.x, 0, 0.5))
	for e in [[rx.x, d0 - 0.14], [d1 + 0.14, rx.y]]:
		ShipKit.wall(rr, "WallAstra_Straight_Flat", Vector3(e[0], 0, BACK), Vector3(e[1], 0, BACK), Vector3.FORWARD, "engine_wall", 3.4, 4.0)
	var over := DOOR_H + 0.17
	ShipKit.strip(rr, "ShortWall_MetalPlates_Straight", Vector3(d0 - 0.16, over, BACK - 0.1), Vector3(d1 + 0.16, over, BACK - 0.1), Vector3.FORWARD, "engine_wall", 3.4 - over, 1.0, 1.9)
	# The pipes on that wall end on either side of it, in the wall.
	ShipKit.prop(rr, "pipes", "RunA", Vector3(-9.42, 2.5, BACK - 0.35), PI / 2.0, Color(1.5, 1.5, 1.5), 0.72)
	ShipKit.prop(rr, "pipes", "RunC", Vector3(-2.55, 0.4, BACK - 0.4), PI / 2.0, Color(1.5, 1.5, 1.5), 0.825)
	var old := ShipKit.metal(Color("b3aa9e"), 0.1, 0.5)
	_into_wall(rr, Vector3(-8.05, 2.5 + 0.12 * 0.72, BACK - 0.35), -1.0, 0.080, old, BACK - 0.03)
	# (the upright end goes on down, into the deck)
	var foot := Vector3(-1.34, 0, BACK - 0.4)
	for e in [[0.083, 0.43, 0.215], [0.112, 0.05, 0.40], [0.135, 0.03, 0.027]]:
		var bar := MeshInstance3D.new()
		bar.mesh = RangeKit.round_bar(e[0], e[1], 24)
		bar.material_override = old
		bar.position = foot + Vector3(0, e[2], 0)
		rr.add_child(bar)
	_into_wall(rr, Vector3(-2.55 - 1.6 * 0.825 + 0.02, 0.4 + 1.48 * 0.825, BACK - 0.4), -1.0, 0.092, old, BACK - 0.03)
	info.range_whole = [ShipKit.board(rr, "Board12", "RANGE", Vector3(DOOR_X, 3.09, BACK - 0.17), 0.0, Color("ffc85a"), 1.55),
		ShipKit.control(rr, Vector3(d1 + 0.62, 1.35, BACK - 0.24), 0.0, Color("7d8288"), ReactorRoom.GLOW, 0, 9.0)]      # (dark until it's built: WorksSite)


## A pipe that ends beside the door goes into the wall there: a bend, a collar
## and a plate, in the pipe's own metal. `way`: along the wall, the way it runs.
static func _into_wall(rr: Node3D, at: Vector3, way: float, r: float, mat: Material, wall_z: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bend := r * 1.75
	var n := 20
	var steps := 10
	for i in steps + 1:
		var a := PI / 2.0 * i / steps
		var c := Vector3(way * sin(a) * bend, 0, (1.0 - cos(a)) * bend)
		var d := Vector3(way * cos(a), 0, sin(a))
		var v := d.cross(Vector3.UP)
		for k in n + 1:
			var t := TAU * k / n
			var o := Vector3.UP * cos(t) + v * sin(t)
			st.set_color(Color(0.8, 0.8, 0.8))
			st.set_normal(o)
			st.add_vertex(c + o * r)
	for i in steps:
		for k in n:
			var a := i * (n + 1) + k
			var b := a + n + 1
			for j in ([a, a + 1, b, a + 1, b + 1, b] if way > 0.0 else [a, b, a + 1, a + 1, b, b + 1]):
				st.add_index(j)
	var h := RangeKit.Heap.new([])
	h.add(st.commit(), Transform3D(Basis.IDENTITY, at), mat)
	var x := at.x + way * bend
	var z := at.z + bend
	rod(h, Vector3(x, at.y, z - 0.004), Vector3(x, at.y, wall_z + 0.02), r, mat, 20)
	rod(h, Vector3(x, at.y, z - 0.012), Vector3(x, at.y, z + 0.020), r * 1.16, mat, 20)
	rod(h, Vector3(at.x - way * 0.012, at.y, at.z), Vector3(at.x + way * 0.02, at.y, at.z), r * 1.20, mat, 20)
	rod(h, Vector3(x, at.y, wall_z - 0.045), Vector3(x, at.y, wall_z + 0.03), r * 1.62, m(TRIM), 24)
	for k in 6:
		var t := TAU * k / 6.0 + 0.26
		stud(h, Vector3(x + cos(t) * r * 1.38, at.y + sin(t) * r * 1.38, wall_z - 0.050), 0.013, Vector3.FORWARD)
	h.done(rr)


# ================================================================ small makers

static func m(col: Color) -> StandardMaterial3D:
	return ShipKit.metal(col, 0.3, 0.55)


static func box(h: RangeKit.Heap, size: Vector3, at: Vector3, col: Color, turn := Basis.IDENTITY, casts := true) -> void:
	h.add(ShipKit.box(size), Transform3D(turn, at), m(col), casts)


static func lit(h: RangeKit.Heap, size: Vector3, at: Vector3, col: Color, energy: float) -> void:
	LampKit.strip(h, Transform3D.IDENTITY, size, at, col, energy)


static func rod(h: RangeKit.Heap, a: Vector3, b: Vector3, r: float, mat: Material, sides := 12) -> void:
	var d := (b - a).normalized()
	h.add(RangeKit.round_bar(r, a.distance_to(b), sides), Transform3D(Basis(Quaternion(Vector3.UP, d)) if absf(d.y) < 0.999 else Basis.IDENTITY, (a + b) / 2.0), mat)


## A bolt's head, facing `way`.
static func stud(h: RangeKit.Heap, at: Vector3, r: float, way: Vector3, col := STEEL) -> void:
	h.add(RangeKit.round_bar(r, r * 0.7, 6, r * 0.88), Transform3D(Basis(Quaternion(Vector3.UP, way)) if way != Vector3.DOWN else Basis(Vector3.RIGHT, PI), at), m(col), false)


## One drilled plate in its frame, facing +z of `at`.
static func drilled(h: RangeKit.Heap, size: Vector2, at: Transform3D, holes := 0.034, col := Color(0.62, 0.64, 0.67)) -> void:
	h.add(RangeKit.quad(size, Rect2(Vector2.ZERO, size / (holes * 8.0)), col), at * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.012)), RangeKit.drilled(), false)
	for s in [-1.0, 1.0]:
		h.add(ShipKit.box(Vector3(0.045, size.y + 0.045, 0.045)), at * Transform3D(Basis.IDENTITY, Vector3(s * size.x / 2.0, 0, 0.012)), m(TRIM))
		h.add(ShipKit.box(Vector3(size.x, 0.045, 0.045)), at * Transform3D(Basis.IDENTITY, Vector3(0, s * size.y / 2.0, 0.012)), m(TRIM))
		for k in [-1.0, 1.0]:
			stud(h, at * Vector3(s * size.x / 2.0, k * size.y / 2.0, 0.036), 0.011, at.basis.z)


# ================================================================ the room

## The range itself, hidden until its door opens. info gets: range (its root),
## range_door, range_seats, rack and screens.
static func build(deck: Node3D, info: Dictionary) -> void:
	var root := Node3D.new()
	root.name = "Range"
	deck.add_child(root)
	info.range = root
	var h := RangeKit.Heap.new([LINE + 0.45, LINE + BAY, LINE + BAY * 2.0, LINE + BAY * 3.0, LINE + BAY * 4.0])
	_shell(h, info)
	_ribs(h)
	_runs(h)
	_bench(h, root, info)
	_rack(h, root, info)
	_line(h, root, info)
	_trap(h, root)
	_rails(h)
	RangeDown.build(h)
	h.done(root)
	RangeKit.clear()
	_light(root, info)
	# The door: a half of its casing to each room, its leaves in the hangar's own
	# space, so that neither room takes them along when it is hidden.
	var at := Vector3(DOOR_X, 0, BACK + 0.19)
	ShipKit.casing(info.reactor, root, "Reactor", at, 0.0, Color("7d8288"), Color("7d8288"), ReactorRoom.GLOW)
	info.range_door = {"leaves": ShipKit.leaves(deck, "Reactor", at, DOOR_W, Color("7d8288"), ReactorRoom.GLOW, 1 << (ReactorRoom.LAYER - 1) | 1 << (LAYER - 1)),
		"at": RoomDressing._xf(deck, Transform3D(Basis.IDENTITY, Vector3(DOOR_X, 0, BACK + 0.2))).origin}
	RoomDressing._set_layer(root, LAYER)
	# (as far as the lamp for that reaches: the bays further on have eight without it)
	for g: GeometryInstance3D in root.find_children("*", "GeometryInstance3D", true, false):
		if (_down(root, g) * g.get_aabb()).position.z < LINE + BAY - 0.5:
			g.layers |= 1 << (ROOM_LAYER - 1)


## Its lamps light nothing else, and no other room's lamps light it.
static func own_light(deck: Node3D, info: Dictionary) -> void:
	for lt: Light3D in deck.find_children("*", "Light3D", true, false):
		if (info.range as Node3D).is_ancestor_of(lt):
			lt.light_cull_mask = 1 << (LAYER - 1)
			# (the fills down the range)
			if lt is OmniLight3D and lt.position.z > LINE:
				lt.light_cull_mask |= 1 << (RangeDown.DROID_LAYER - 1)
		else:
			lt.light_cull_mask &= ~(1 << (LAYER - 1) | 1 << (ROOM_LAYER - 1) | 1 << (RangeDown.DROID_LAYER - 1))
	(info.range_on_droids as Light3D).light_cull_mask = 1 << (RangeDown.DROID_LAYER - 1)
	(info.range_on_room as Light3D).light_cull_mask = 1 << (ROOM_LAYER - 1)
	info.range.visible = false


static func _solid(info: Dictionary, x0: float, x1: float, z0: float, z1: float) -> void:
	RoomDressing._solid(info, Transform3D(Basis.IDENTITY, Vector3((x0 + x1) / 2.0, 0, (z0 + z1) / 2.0)), Vector3(x1 - x0, 0, z1 - z0))


static func _shell(h: RangeKit.Heap, info: Dictionary) -> void:
	var w := X.y - X.x
	var mx := (X.x + X.y) / 2.0
	var d0 := DOOR_X - DOOR_W / 2.0
	var d1 := DOOR_X + DOOR_W / 2.0
	var slab := Color("1a1c20")
	# Slabs that stop the light, cut at the ribs.
	var cuts := [Z0 - 0.2, LINE]
	for k in 4:
		cuts.append(LINE + BAY * (k + 1))
	cuts.append(END + 0.1)
	var tmp := Node3D.new()
	for i in cuts.size() - 1:
		var a: float = cuts[i]
		var b: float = cuts[i + 1]
		var z := (a + b) / 2.0
		box(h, Vector3(w + 0.9, 0.1, b - a), Vector3(mx, -0.06, z), slab)
		box(h, Vector3(w + 0.9, 0.1, b - a), Vector3(mx, H + 0.06, z), slab)
		var za := maxf(a, Z0)
		var zb := minf(b, END)
		for sx in [-1.0, 1.0]:
			var x := X.x if sx < 0.0 else X.y
			box(h, Vector3(0.24, H, b - a), Vector3(x + sx * 0.35, H / 2.0, z), slab)
			ShipKit.wall(tmp, "WallAstra_Straight_Flat", Vector3(x + sx * 0.115, 0, za), Vector3(x + sx * 0.115, 0, zb), Vector3(-sx, 0, 0), "engine", H, 2.5)
			ShipKit.strip(tmp, "ShortWall_Triangles_Straight", Vector3(x - sx * 0.055, 0.0, za), Vector3(x - sx * 0.055, 0.0, zb), Vector3(-sx, 0, 0), "engine", 0.98, 1.0, 2.5)
			box(h, Vector3(0.17, 0.05, zb - za), Vector3(x - sx * 0.055, 1.0, (za + zb) / 2.0), TRIM)
		ShipKit.deck(tmp, "Platform_Metal2", Vector2(X.x - 0.2, BACK if i == 0 else za), Vector2(X.y + 0.2, zb), 0.012, "engine_deck", 2.45)
		ShipKit.deck(tmp, "Platform_DarkPlates", Vector2(X.x - 0.2, za), Vector2(X.y + 0.2, zb), H - 0.01, "ceil", 2.45, true)
	# The wall you come in by, and the dark behind the trap.
	for e in [[X.x - 0.4, d0, 0.0], [d1, X.y + 0.4, 0.0], [d0, d1, DOOR_H]]:
		box(h, Vector3(e[1] - e[0], H - e[2], 0.08), Vector3((e[0] + e[1]) / 2.0, (H + e[2]) / 2.0, Z0 - 0.15), slab)
	for e in [[X.x, d0 - 0.14], [d1 + 0.14, X.y]]:
		ShipKit.wall(tmp, "WallAstra_Straight_Flat", Vector3(e[0], 0, Z0 - 0.1), Vector3(e[1], 0, Z0 - 0.1), Vector3.BACK, "engine", H, 2.45)
	var deep := DARK_END - END
	for e in [[Vector3(w + 0.6, H, 0.1), Vector3(mx, H / 2.0, DARK_END + 0.05)], [Vector3(w + 0.6, 0.1, deep), Vector3(mx, -0.05, END + deep / 2.0)], [Vector3(w + 0.6, 0.1, deep), Vector3(mx, H + 0.05, END + deep / 2.0)],
			[Vector3(0.1, H, deep), Vector3(X.x - 0.2, H / 2.0, END + deep / 2.0)], [Vector3(0.1, H, deep), Vector3(X.y + 0.2, H / 2.0, END + deep / 2.0)]]:
		h.add(ShipKit.box(e[0]), Transform3D(Basis.IDENTITY, e[1]), RoomDressing._emit(Color("0e1217"), 1.0), false)
	lit(h, Vector3(w - 0.5, 0.05, 0.04), Vector3(mx, 1.95, DARK_END - 0.03), Color("9fc4ff"), 0.8)
	box(h, Vector3(DOOR_W, 0.03, 0.42), Vector3(DOOR_X, 0.006, (BACK + Z0) / 2.0), TRIM)
	h.take(tmp)
	# --- where you can't walk
	_solid(info, X.x - 0.6, X.x + 0.06, Z0 - 0.4, LINE + 1.0)
	_solid(info, X.y - 0.06, X.y + 0.6, Z0 - 0.4, LINE + 1.0)
	_solid(info, X.x - 0.6, d0, BACK + 0.1, Z0)
	_solid(info, d1, X.y + 0.6, BACK + 0.1, Z0)
	_solid(info, X.x, X.y, LINE - 0.26, LINE + 1.0)
	for x: float in SPLIT:
		_solid(info, x - 0.06, x + 0.06, LINE - 0.58, LINE)


## The frames that hold it up, one at the line and one every 5 m: the number
## on each is how far it is.
static func _ribs(h: RangeKit.Heap) -> void:
	var mx := (X.x + X.y) / 2.0
	var corner := RangeKit.cut(PackedVector2Array([Vector2(0, 0), Vector2(0.62, 0), Vector2(0.62, -0.07), Vector2(0.07, -0.62), Vector2(0, -0.62)]), 0.16)
	for k in 5:
		var z := LINE + BAY * k
		for sx in [-1.0, 1.0]:
			var x := X.x if sx < 0.0 else X.y
			box(h, Vector3(0.30, H, 0.30), Vector3(x - sx * 0.02, H / 2.0, z), PLATE)
			box(h, Vector3(0.05, H - 1.0, 0.16), Vector3(x - sx * 0.19, H / 2.0 + 0.2, z), TRIM)
			box(h, Vector3(0.42, 0.42, 0.44), Vector3(x - sx * 0.02, 0.21, z), TRIM)
			box(h, Vector3(0.36, 0.09, 0.37), Vector3(x - sx * 0.02, 0.60, z), YELLOW)
			h.add(corner, Transform3D(Basis.from_scale(Vector3(-sx, 1, 1)), Vector3(x - sx * 0.16, H - 0.30, z)), m(PLATE))
			for y in [0.95, 2.7]:
				box(h, Vector3(0.34, 0.07, 0.34), Vector3(x - sx * 0.02, y, z), TRIM)
		box(h, Vector3(X.y - X.x, 0.32, 0.30), Vector3(mx, H - 0.16, z), PLATE)
		box(h, Vector3(X.y - X.x - 1.5, 0.05, 0.36), Vector3(mx, H - 0.33, z), TRIM)
		if k > 0:
			var n := str(k * 5)
			RangeKit.mark(h, "head_" + n, Vector3(mx, H - 0.165, z - 0.15), 0.235, Vector3.FORWARD)
			for sx in [-1.0, 1.0]:
				RangeKit.mark(h, "mark_" + n, Vector3(X.x if sx < 0.0 else X.y, 1.95, z - 0.95), 0.56, Vector3(-sx, 0, 0))


## Cables in a tray down the left, two pipes down the right, clamped to every
## frame.
static func _runs(h: RangeKit.Heap) -> void:
	var skins := [Color("17191c"), Color("5a2a1c"), Color("22262b"), Color("6a5524")]
	var copper := Color("7d4f33")
	var grey := Color("565b61")
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var cuts := [Z0, LINE]
	for k in 4:
		cuts.append(LINE + BAY * (k + 1))
	cuts.append(END - 0.66)
	var x := X.y - 0.38
	var y := 2.54
	for i in cuts.size() - 1:
		var a: float = cuts[i]
		var b: float = cuts[i + 1]
		for dx in [-0.16, 0.16]:
			box(h, Vector3(0.025, 0.07, b - a), Vector3(x + dx, y + 0.02, (a + b) / 2.0), TRIM)
		var z := a + 0.3
		while z < b:
			box(h, Vector3(0.32, 0.02, 0.035), Vector3(x, y, z), TRIM)
			z += 0.5
		for c in 6:
			var pts := PackedVector3Array()
			var r: float = [0.022, 0.03, 0.018, 0.026, 0.02, 0.03][c]
			for s in 9:
				var u := s / 8.0
				pts.append(Vector3(x - 0.12 + c * 0.047 + 0.012 * sin(u * 9.0 + c * 2.0), y + 0.015 + r + (0.03 if c % 2 else 0.0) + 0.008 * sin(u * 14.0 + c), lerpf(a, b, u)))
			h.add(RangeKit.cable(pts, r), Transform3D.IDENTITY, m(skins[c % 4]), false)
		# Two that have come off their clips and hang between the ribs.
		if i > 0 and i < cuts.size() - 2:
			for c in 2:
				var pts := PackedVector3Array()
				var sag := rng.randf_range(0.10, 0.24)
				for s in 15:
					var u := s / 14.0
					pts.append(Vector3(x - 0.19 - c * 0.03, y - 0.01 - sag * 4.0 * u * (1.0 - u), lerpf(a + 0.10, b - 0.10, u)))
				h.add(RangeKit.cable(pts, 0.016), Transform3D.IDENTITY, m(skins[c]), false)
		# The pipes, in lengths, a flange at each joint.
		for e in [[X.x + 0.30, 2.50, 0.075, copper], [X.x + 0.28, 2.31, 0.042, grey]]:
			rod(h, Vector3(e[0], e[1], a), Vector3(e[0], e[1], b), e[2], m(e[3]), 20)
			var mid := (a + b) / 2.0
			for dz in [-0.018, 0.018]:
				rod(h, Vector3(e[0], e[1], mid + dz - 0.014), Vector3(e[0], e[1], mid + dz + 0.014), float(e[2]) * 1.32, m(e[3]), 20)
			for k in 6:
				var t := TAU * k / 6.0 + 0.26
				stud(h, Vector3(float(e[0]) + cos(t) * float(e[2]) * 1.17, float(e[1]) + sin(t) * float(e[2]) * 1.17, mid - 0.036), 0.007, Vector3.FORWARD)
	# What holds them: a plate on every frame's post, and an arm.
	var posts := [Z0 + 0.35, Z0 + 1.95]
	for k in 5:
		posts.append(LINE + BAY * k)
	for z: float in posts:
		var off := 0.17 if z > LINE - 0.1 else 0.0
		box(h, Vector3(0.03, 0.42, 0.16), Vector3(X.x + off + 0.012, 2.40, z), TRIM)
		for e in [[2.50, 0.075, 0.30], [2.31, 0.042, 0.28]]:
			rod(h, Vector3(X.x + float(e[2]), e[0], z - 0.035), Vector3(X.x + float(e[2]), e[0], z + 0.035), float(e[1]) + 0.012, m(TRIM), 16)
			box(h, Vector3(float(e[2]) - off, 0.05, 0.07), Vector3(X.x + (off + float(e[2])) / 2.0, float(e[0]), z), TRIM)
		box(h, Vector3(0.03, 0.34, 0.14), Vector3(X.y - off - 0.012, 2.40, z), TRIM)
		box(h, Vector3(0.58 - off, 0.045, 0.09), Vector3(X.y - (off + 0.58) / 2.0, y - 0.035, z), TRIM)
		rod(h, Vector3(X.y - off - 0.03, 2.27, z), Vector3(X.y - 0.50, y - 0.05, z), 0.014, m(TRIM), 8)


## The scores on the right wall, a bench under them, and what's painted on the
## deck.
static func _bench(h: RangeKit.Heap, root: Node3D, info: Dictionary) -> void:
	var at := Transform3D(Basis(Vector3.UP, PI / 2.0), BOARD)
	var put := func(size: Vector3, where: Vector3, col: Color) -> void:
		h.add(ShipKit.box(size), at * Transform3D(Basis.IDENTITY, where), m(col))
	put.call(Vector3(1.54, 1.08, 0.07), Vector3(0, 0, -0.030), Color("1b1c1f"))
	for s in [-1.0, 1.0]:
		put.call(Vector3(1.60, 0.055, 0.085), Vector3(0, s * 0.525, -0.012), Color("1b1c1f"))
		put.call(Vector3(0.055, 1.0, 0.085), Vector3(s * 0.772, 0, -0.012), Color("1b1c1f"))
		put.call(Vector3(0.09, 1.34, 0.05), Vector3(s * 0.46, 0, -0.092), TRIM)
		for k in [-1.0, 1.0]:
			stud(h, at * Vector3(s * 0.772, k * 0.525, 0.033), 0.012, at.basis.z)
			stud(h, at * Vector3(s * 0.46, k * 0.625, -0.064), 0.014, at.basis.z)
	h.add(RangeKit.cable(PackedVector3Array([Vector3(X.x + 0.08, 2.20, BOARD.z + 0.6), Vector3(X.x + 0.10, 2.27, BOARD.z + 0.6), Vector3(X.x + 0.16, 2.31, BOARD.z + 0.62), Vector3(X.x + 0.24, 2.32, BOARD.z + 0.66)]), 0.012), Transform3D.IDENTITY, m(BLACK), false)
	info.range_board = RangeScreen.hang(root, "board", Vector2i(1200, 820), 1.44, 260.0)
	(info.range_board as Node3D).transform = at * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.012))
	# (its bench: somebody's caf on it, ammunition under it)
	var tmp := Node3D.new()
	var bench := ShipKit.prop(tmp, "mess_table", "Bench", BENCH, PI / 2.0, Color(0.55, 0.57, 0.60))
	if bench != null:
		bench.basis = bench.basis * Basis.from_scale(Vector3(0.74, 1.0, 0.95))
	var cup := MessHall.mug()
	cup.position = BENCH + Vector3(-0.04, 0.445, 0.62)
	cup.rotation.y = 0.8
	tmp.add_child(cup)
	ShipKit.prop(tmp, "ammo", "Ammo", Vector3(X.x + 0.40, 0.012, BENCH.z + 0.06), 0.05, Color(0.55, 0.57, 0.60), 0.62)
	ShipKit.prop(tmp, "case", "Case", Vector3(X.x + 0.62, 0.012, Z0 + 0.95), PI / 2.0 + 0.06, Color(1.0, 1.0, 1.0), 0.8)
	var crates := FieldProps.model("half_supply_cases", "", Color(0.78, 0.84, 0.92))
	if crates != null:
		tmp.add_child(crates)
		crates.transform = Transform3D(Basis(Vector3.UP, -PI / 2.0) * Basis.from_scale(Vector3.ONE * 0.62), Vector3(X.y - 0.46, 0.012, Z0 + 0.5))
	h.take(tmp)
	_solid(info, X.x, BENCH.x + 0.30, BENCH.z - 0.95, BENCH.z + 0.95)
	_solid(info, X.x, X.x + 1.05, Z0 + 0.5, Z0 + 1.4)
	_solid(info, X.y - 0.9, X.y, Z0, Z0 + 1.05)
	var deck: Node3D = root.get_parent()
	# Where the men go here (CrewLife.places): two lanes, the bench, and to look on.
	info.range_stops = []
	var stop := func(called: String, kind: String, at_: Vector3, face: Vector3) -> Dictionary:
		var row := {"name": called, "kind": kind, "at": RoomDressing._xf(deck, Transform3D(Basis.IDENTITY, at_)).origin, "face": RoomDressing._xf(deck, Transform3D(Basis.IDENTITY, face)).origin}
		info.range_stops.append(row)
		return row
	for i in [0, 2]:
		stop.call("lane %d" % (i + 1), "stand", Vector3(LANES[i], 0, STAND + 0.08), Vector3(LANES[i], 0, END)).merge({"jobs": ["shoot"], "work": RoomDressing._xf(deck, Transform3D(Basis.IDENTITY, Vector3(LANES[i], 0, END))).origin, "lane": i})
	for k in 2:
		stop.call(["the range bench", "the range bench's end"][k], "sit", BENCH + Vector3(0.05, 0, [-0.55, 0.12][k]), BENCH + Vector3(3.0, 0, [-0.2, 1.2][k]))
	stop.call("behind lane 1", "stand", Vector3(LANES[0] - 0.55, 0, LINE - 2.35), Vector3(LANES[0] - 0.3, 0, LINE + 8.0))
	stop.call("behind lane 3", "stand", Vector3(LANES[2] + 1.05, 0, LINE - 2.45), Vector3(LANES[2] + 0.4, 0, LINE + 8.0))
	RangeKit.mark(h, "line", Vector3((X.x + X.y) / 2.0, 0.016, LINE - 1.02), 0.13, Vector3.UP, Vector3.BACK, X.y - X.x - 0.1)
	for i in 3:
		RangeKit.mark(h, "lane_%d" % (i + 1), Vector3(LANES[i], 0.016, LINE - 1.85), 0.8, Vector3.UP, Vector3.BACK, 0.0, 0.8)


## The rack: a drilled plate in a cabinet, a fork to each gun, its shape painted
## on the plate behind it so you see what's out, or isn't there yet.
static func _rack(h: RangeKit.Heap, root: Node3D, info: Dictionary) -> void:
	var at := Transform3D(Basis(Vector3.UP, PI / 2.0), RACK)
	var wide := 2.1
	var lo := 0.42
	var hi := 2.40
	var mid := (lo + hi) / 2.0
	var put := func(size: Vector3, where: Vector3, col: Color) -> void:
		h.add(ShipKit.box(size), at * Transform3D(Basis.IDENTITY, where), m(col))
	put.call(Vector3(wide, hi - lo, 0.14), Vector3(0, mid, 0.09), Color("1a1c20"))
	drilled(h, Vector2(wide - 0.12, hi - lo - 0.10), at * Transform3D(Basis(Vector3.UP, PI), Vector3(0, mid, 0.012)), 0.034, Color(0.50, 0.54, 0.58))
	for y in [lo, hi]:
		put.call(Vector3(wide + 0.04, 0.07, 0.30), Vector3(0, y, 0.02), TRIM)
	for sx in [-1.0, 1.0]:
		put.call(Vector3(0.07, hi - lo, 0.28), Vector3(sx * (wide / 2.0 - 0.015), mid, 0.02), TRIM)
	LampKit.strip(h, at, Vector3(wide - 0.16, 0.022, 0.03), Vector3(0, hi - 0.045, -0.085), Color("ffd9a0"), 1.5, {"out": Vector3.DOWN, "each": 1.0})
	info.range_rack = {"at": at, "guns": {}}
	for key: String in PEGS:
		_peg(h, root, info, at, key)
	# --- a shelf of cells, and what whoever's in charge of it thinks
	put.call(Vector3(1.10, 0.025, 0.17), Vector3(0.36, 0.625, -0.075), PLATE)
	put.call(Vector3(1.10, 0.045, 0.012), Vector3(0.36, 0.648, -0.158), TRIM)
	for k in 9:
		if k not in [3, 7]:
			cell(h, at * Transform3D(Basis(Vector3.UP, PI + [0.0, 0.05, -0.04, 0, 0.1, -0.03, 0.02, 0, -0.06][k]), Vector3(0.82 - k * 0.112, 0.638, -0.085)), k != 5)
	h.add(ShipKit.box(Vector3(0.24, 0.17, 0.004)), at * Transform3D(Basis(Vector3.BACK, -0.03), Vector3(-0.16, 1.14, -0.010)), m(Color("9c9684")), false)
	var note: Rect2 = RangeKit.MARKS.note
	h.add(RangeKit.quad(Vector2(0.24, 0.17), Rect2(note.position / RangeKit.SHEET, note.size / RangeKit.SHEET)), at * Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.BACK, 0.03), Vector3(-0.16, 1.14, -0.0135)), RangeKit.marks(), false)
	_solid(info, RACK.x - 0.16, X.y, RACK.z - wide / 2.0 - 0.02, RACK.z + wide / 2.0 + 0.02)


## One gun's place: its painted shape, a padded fork round its barrel, a cradle
## under its butt, its name. The gun itself is a node of its own.
static func _peg(h: RangeKit.Heap, root: Node3D, info: Dictionary, at: Transform3D, key: String) -> void:
	var e: Array = PEGS[key]
	var g := gun(key)
	if g == null:
		return
	# Barrel up, side on.
	var turn := Basis(Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0))
	var pts := _points(g)
	var b := AABB(turn * pts[0], Vector3.ZERO)
	for i in pts.size():
		pts[i] = turn * pts[i]
		b = b.expand(pts[i])
	var move := Vector3(float(e[0]) - b.get_center().x, float(e[1]) - b.get_center().y, -0.026 - b.end.z)
	b.position += move
	var slice := func(y: float, half: float) -> AABB:
		var o := AABB()
		for tries in 3:
			var first := true
			for p in pts:
				var q := p + move
				if absf(q.y - y) <= half:
					o = AABB(q, Vector3.ZERO) if first else o.expand(q)
					first = false
			if not first:
				break
			half *= 2.0
		return o
	var put := func(size: Vector3, where: Vector3, col: Color) -> void:
		h.add(ShipKit.box(size), at * Transform3D(Basis.IDENTITY, where), m(col))
	var y := b.position.y + b.size.y * float(e[2])
	var bar: AABB = slice.call(y, 0.02)
	var x := bar.get_center().x
	var w := maxf(bar.size.x, 0.03)
	var out := -bar.position.z
	put.call(Vector3(w + 0.10, 0.055, 0.012), Vector3(x, y, -0.010), STEEL)
	for sx in [-1.0, 1.0]:
		put.call(Vector3(0.012, 0.030, out + 0.012), Vector3(x + sx * (w / 2.0 + 0.014), y, -(out + 0.012) / 2.0), STEEL)
		put.call(Vector3(0.018, 0.038, 0.034), Vector3(x + sx * (w / 2.0 + 0.011), y, -out + 0.010), BLACK)
		stud(h, at * Vector3(x + sx * (w / 2.0 + 0.035), y, -0.018), 0.008, -at.basis.z)
	var foot: AABB = slice.call(b.position.y + 0.012, 0.014)
	var d := maxf(-foot.position.z + 0.012, 0.06)
	x = foot.get_center().x
	w = maxf(foot.size.x + 0.035, 0.07)
	put.call(Vector3(w, 0.016, d), Vector3(x, b.position.y - 0.009, -d / 2.0), BLACK)
	put.call(Vector3(w + 0.012, 0.014, d + 0.004), Vector3(x, b.position.y - 0.022, -d / 2.0), STEEL)
	put.call(Vector3(w + 0.012, 0.045, 0.012), Vector3(x, b.position.y - 0.004, -d - 0.004), STEEL)
	put.call(Vector3(w + 0.03, 0.07, 0.012), Vector3(x, b.position.y - 0.03, -0.010), STEEL)
	# Its shape on the plate.
	var flat := Transform3D(Basis.from_scale(Vector3(1, 1, 0.0015)), Vector3(move.x, move.y, -0.0045)) * Transform3D(turn, Vector3.ZERO)
	var worn := ShipKit.metal(Color(0.20, 0.21, 0.22), 0.0, 0.8)
	for mi: MeshInstance3D in g.find_children("*", "MeshInstance3D", true, false):
		h.add(_flat(mi.mesh), at * flat * _down(g, mi), worn, false)
	# Its name.
	var called: String = {"dc15a": "DC-15A", "dc15s": "DC-15S", "dc17": "DC-17", "z6": "Z-6", "e5": "E-5"}[key]
	var r: Rect2 = RangeKit.MARKS["tag_" + called]
	var size := Vector2(0.092 * r.size.x / r.size.y, 0.092)
	put.call(Vector3(size.x + 0.016, size.y + 0.016, 0.012), Vector3(float(e[0]), float(e[3]), -0.012), BLACK)
	h.add(RangeKit.quad(size, Rect2(r.position / RangeKit.SHEET, r.size / RangeKit.SHEET)), at * Transform3D(Basis(Vector3.UP, PI), Vector3(float(e[0]), float(e[3]), -0.0190)), RangeKit.marks(), false)
	root.add_child(g)
	g.name = "Rack_" + key
	g.transform = at * Transform3D(turn, move)
	info.range_rack.guns[key] = {"node": g, "at": at * b.get_center(), "high": b.size.y, "wide": b.size.x}


## A blaster for the range: grip near its middle, barrel along -z.
static func gun(key: String) -> Node3D:
	if key != "e5":
		return RoomDressing.weapon(key)
	var g := Models.load_model(["res://assets/models/e5.glb"])
	if g == null:
		return null
	for mi: MeshInstance3D in g.find_children("*", "MeshInstance3D", true, false):
		mi.material_override = ShipKit.metal(Color("2a2b2d"), 0.3, 0.45)
	var holder := Node3D.new()
	holder.add_child(g)
	return holder


static func _down(top: Node3D, n: Node3D) -> Transform3D:
	var x := n.transform
	var p := n.get_parent_node_3d()
	while p != null and p != top:
		x = p.transform * x
		p = p.get_parent_node_3d()
	return x


static func _points(g: Node3D) -> PackedVector3Array:
	var out := PackedVector3Array()
	for mi: MeshInstance3D in g.find_children("*", "MeshInstance3D", true, false):
		var x := _down(g, mi)
		for s in mi.mesh.get_surface_count():
			out.append_array(x * (mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX] as PackedVector3Array))
	return out


## Only where it is, for a painted shape: no colours of its own.
static func _flat(mesh: Mesh) -> ArrayMesh:
	var o := ArrayMesh.new()
	for s in mesh.get_surface_count():
		var a := mesh.surface_get_arrays(s)
		var b := []
		b.resize(Mesh.ARRAY_MAX)
		for k in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_INDEX]:
			b[k] = a[k]
		o.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b)
	return o


## The firing line: three counters and the plates between them.
static func _line(h: RangeKit.Heap, root: Node3D, info: Dictionary) -> void:
	var pad := CapsuleMesh.new()
	pad.radius = 0.052
	pad.height = 0.70
	pad.radial_segments = 12
	pad.rings = 3
	var tmp := Node3D.new()
	info.range_screens = []
	for i in 3:
		var c: float = LANES[i]
		var w := 2.19
		box(h, Vector3(w, 0.06, 0.52), Vector3(c, 1.0, LINE + 0.02), STEEL)
		ShipKit.deck(tmp, "Platform_Metal2", Vector2(c - w / 2.0 + 0.02, LINE - 0.21), Vector2(c + w / 2.0 - 0.02, LINE + 0.26), 1.034, "engine", 0.72)
		box(h, Vector3(w - 0.08, 0.92, 0.30), Vector3(c, 0.5, LINE + 0.06), Color("1a1c20"))
		for e in [[Vector3.FORWARD, -0.10], [Vector3.BACK, 0.22]]:
			ShipKit.strip(tmp, "ShortWall_Triangles_Straight", Vector3(c - w / 2.0 + 0.04, 0.06, LINE + e[1]), Vector3(c + w / 2.0 - 0.04, 0.06, LINE + e[1]), e[0], "engine", 0.9, 1.0, 2.2)
		box(h, Vector3(w, 0.10, 0.36), Vector3(c, 0.06, LINE + 0.06), TRIM)
		for k in 3:
			h.add(pad, Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(c + (k - 1) * 0.715, 1.005, LINE - 0.265)), m(BLACK))
			for sx in [-0.2, 0.2]:
				box(h, Vector3(0.05, 0.018, 0.09), Vector3(c + (k - 1) * 0.715 + sx, 1.037, LINE - 0.225), TRIM)
		# Spare cells in a tray, one of them out.
		_tray(h, Vector3(c - 0.66, 1.036, LINE + 0.15), [2, 2, 1][i])
		cell(h, Transform3D(Basis(Vector3.UP, [0.5, PI + 0.30, -0.4][i]), Vector3(c + [-0.36, 0.19, -0.33][i], 1.036, LINE + [0.02, 0.13, 0.02][i])), i != 1, true)
		_stand(h, root, info, Vector3(c + 0.50, 1.03, LINE + 0.17))
	# The plates between, a frame round each and a yellow edge to the shooter.
	var shape := RangeKit.cut(PackedVector2Array([Vector2(-0.52, 0.0), Vector2(0.44, 0.0), Vector2(0.44, 1.72), Vector2(0.18, 2.06), Vector2(-0.52, 2.06)]), 0.045)
	for x: float in SPLIT:
		h.add(shape, Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(x, 0.02, LINE)), m(Color(0.29, 0.31, 0.33)))
		box(h, Vector3(0.085, 2.12, 0.05), Vector3(x, 1.06, LINE - 0.53), STEEL)
		box(h, Vector3(0.09, 0.5, 0.054), Vector3(x, 1.55, LINE - 0.531), YELLOW)
		box(h, Vector3(0.085, 0.05, 0.72), Vector3(x, 2.095, LINE - 0.17), STEEL)
		box(h, Vector3(0.085, 1.74, 0.05), Vector3(x, 0.87, LINE + 0.45), STEEL)
		box(h, Vector3(0.085, 0.05, 0.45), Vector3(x, 1.915, LINE + 0.31), STEEL, Basis(Vector3.RIGHT, 0.918))
		box(h, Vector3(0.2, 0.06, 1.1), Vector3(x, 0.03, LINE - 0.04), TRIM)
		for y in [0.75, 1.5]:
			for z in [-0.36, 0.28]:
				for s in [-1.0, 1.0]:
					stud(h, Vector3(x + s * 0.028, y, LINE + z), 0.018, Vector3(s, 0, 0))
	for i in 3:
		ShipKit.board(tmp, "Board9", "", Vector3(LANES[i], H - 0.17, LINE - 0.16), 0.0, Color("ffc85a"), 0.95)
		RangeKit.mark(h, "lane_%d" % (i + 1), Vector3(LANES[i], H - 0.155, LINE - 0.208), 0.135, Vector3.FORWARD)
	h.take(tmp)


## A lane's own screen, on an arm at your left hand.
static func _stand(h: RangeKit.Heap, root: Node3D, info: Dictionary, at: Vector3) -> void:
	box(h, Vector3(0.150, 0.014, 0.130), at + Vector3(0, 0.010, 0), STEEL)
	box(h, Vector3(0.105, 0.016, 0.090), at + Vector3(0, 0.022, 0), TRIM)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			stud(h, at + Vector3(sx * 0.060, 0.019, sz * 0.050), 0.0075, Vector3.UP)
	rod(h, at + Vector3(0, 0.02, 0), at + Vector3(0, 0.050, 0.004), 0.024, m(TRIM), 16)
	rod(h, at + Vector3(0, 0.02, 0), at + Vector3(0, 0.12, 0.03), 0.015, m(STEEL), 12)
	rod(h, at + Vector3(-0.115, 0.004, 0.02), at + Vector3(-0.115, 0.016, 0.02), 0.017, m(BLACK), 12)
	h.add(RangeKit.cable(PackedVector3Array([Vector3(-0.115, 0.0, 0.02), Vector3(-0.115, 0.05, 0.022), Vector3(-0.105, 0.10, 0.034), Vector3(-0.08, 0.135, 0.055), Vector3(-0.045, 0.15, 0.062)]), 0.0065), Transform3D(Basis.IDENTITY, at), m(BLACK), false)
	var face := Transform3D(Basis.from_euler(Vector3(0, PI + 0.30, 0)).scaled(Vector3.ONE * 0.76), at + Vector3(0, 0.165, 0.02)) * Transform3D(Basis(Vector3.RIGHT, -0.42), Vector3.ZERO)
	for e in [[Vector3(0.42, 0.27, 0.045), Vector3(0, 0, -0.026)], [Vector3(0.45, 0.02, 0.055), Vector3(0, 0.137, -0.022)], [Vector3(0.45, 0.02, 0.055), Vector3(0, -0.137, -0.022)]]:
		h.add(ShipKit.box(e[0]), face * Transform3D(Basis.IDENTITY, e[1]), m(Color("1b1c1f")))
	var s := RangeScreen.hang(root, "lane", Vector2i(480, 290), 0.385, 70.0)
	s.transform = face
	info.range_screens.append(s)


## What stops the bolts: six holes with rubber hung in them for the droids to
## come through, slats leaning over a trough above them, all of it burnt black.
static func _trap(h: RangeKit.Heap, root: Node3D) -> void:
	var w := X.y - X.x
	var mx := (X.x + X.y) / 2.0
	var burnt := Color("3a3e44")
	var frame := Color("3a3f45")
	var tops := GATE.y + 0.06
	var holes := []
	for c: float in LANES:
		holes.append_array([c + TRACK, c - TRACK])
	# The posts between the holes.
	var edge := X.y
	for x: float in holes + [X.x - GATE.x / 2.0]:
		var to := x + GATE.x / 2.0
		if edge - to > 0.02:
			box(h, Vector3(edge - to, H - 0.1, 0.56), Vector3((edge + to) / 2.0, H / 2.0, END - 0.30), frame)
			box(h, Vector3(0.05, GATE.y, 0.02), Vector3((edge + to) / 2.0, GATE.y / 2.0, END - 0.59), YELLOW)
		edge = x - GATE.x / 2.0
	box(h, Vector3(w, 0.16, 0.60), Vector3(mx, tops + 0.05, END - 0.32), frame)
	box(h, Vector3(w, 0.24, 0.60), Vector3(mx, H - 0.12, END - 0.33), frame)
	box(h, Vector3(w, H - tops - 0.1, 0.05), Vector3(mx, (H + tops) / 2.0, END - 0.03), Color("22262b"))
	for k in 3:
		box(h, Vector3(w - 0.1, 0.035, 0.40), Vector3(mx, tops + 0.30 + k * 0.29, END - 0.32), burnt, Basis(Vector3.RIGHT, -0.72))
	h.add(ShipKit.box(Vector3(w, 0.10, 0.02)), Transform3D(Basis.IDENTITY, Vector3(mx, tops + 0.06, END - 0.63)), HangarBay.hazard(), false)
	# The rubber.
	var hung := MeshInstance3D.new()
	hung.name = "Rubber"
	hung.mesh = _strips(holes)
	hung.position.z = GATE_Z
	hung.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hung.material_override = rubber()
	root.add_child(hung)
	# Years of it: round the holes, and what went wide on the walls and the deck.
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in 26:
		var far := rng.randf_range(4.0, 21.5)
		var side := i % 3
		var big := rng.randf_range(0.20, 0.36)
		var turn := rng.randf() * TAU
		if side < 2:
			burn(h, "burn_", i, Vector3(X.x if side == 0 else X.y, rng.randf_range(1.35, 2.3), LINE + far), Vector3(1.0 if side == 0 else -1.0, 0, 0), big, turn, 0.75)
		else:
			burn(h, "burn_", i, Vector3(rng.randf_range(X.x + 0.6, X.y - 0.6), 0.02, LINE + far), Vector3.UP, big * 1.5, turn, 0.6)
	for i in 34:
		var x := clampf(rng.randfn(LANES[i % 3], 0.6), X.x + 0.3, X.y - 0.3)
		burn(h, "black_" if i % 5 != 0 else "burn_", i, Vector3(x, rng.randf_range(GATE.y + 0.05, 3.3), END - 0.60), Vector3.FORWARD, rng.randf_range(0.25, 0.7), rng.randf() * TAU, 0.85)


static func burn(h: RangeKit.Heap, kind: String, n: int, at: Vector3, face: Vector3, size: float, turn: float, k: float) -> void:
	var b := RangeKit.burn(kind + ["a", "b", "c"][n % 3], face, size, turn, k)
	h.add(b[0], Transform3D(b[1], at + face * (0.012 + 0.0004 * (n % 9))), RangeKit.marks(), false)


## The strips in the six holes, hung from y GATE.y: each knows its hole and
## that no two hang alike.
static func _strips(holes: Array) -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var u2 := PackedVector2Array()
	var idx := PackedInt32Array()
	var rows := 9
	for g in holes.size():
		for s in 5:
			var x: float = float(holes[g]) + (s - 2) * GATE.x / 5.0
			var hw := GATE.x / 10.0 + 0.012
			var from := v.size()
			for r in rows:
				var y := lerpf(GATE.y + 0.03, 0.05, r / float(rows - 1))
				for e in [-1.0, 1.0]:
					v.append(Vector3(x + e * hw, y, 0.006 * (s % 2) + 0.004 * e))
					n.append(Vector3.FORWARD)
					uv.append(Vector2(0.5 + 0.5 * e, r / float(rows - 1)))
					u2.append(Vector2(g, s))
				if r > 0:
					var a := from + r * 2
					idx.append_array([a - 2, a - 1, a, a - 1, a + 1, a])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_TEX_UV2] = u2
	a[Mesh.ARRAY_INDEX] = idx
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return out


## `push`: how far each hole's rubber is swung out (radians, + towards you).
const RUBBER := """
shader_type spatial;
render_mode cull_disabled;
uniform float push[6];
uniform float top = 2.39;
void vertex() {
	int g = int(UV2.x + 0.5);
	float own = 0.84 + 0.16 * fract(sin(UV2.x * 12.9 + UV2.y * 78.2) * 437.5);
	float middle = 1.0 - 0.10 * abs(UV2.y - 2.0);
	float down = top - VERTEX.y;
	// (stiffest where it's bolted on, and it hangs down again further out)
	float a = push[g] * own * middle * mix(1.0, 0.55, clamp(down / top, 0.0, 1.0));
	VERTEX.z -= sin(a) * down;
	VERTEX.y += (1.0 - cos(a)) * down;
	NORMAL = normalize(vec3((UV.x - 0.5) * 0.5, sin(a), -cos(a)));
}
void fragment() {
	float edge = smoothstep(0.0, 0.10, min(UV.x, 1.0 - UV.x));
	float worn = fract(sin(dot(floor(UV2 * 7.0), vec2(12.9, 78.2))) * 437.5);
	float scuff = smoothstep(0.55, 1.0, sin(UV.y * 31.0 + worn * 20.0) * 0.5 + 0.5) * smoothstep(0.25, 0.7, UV.y) * 0.4;
	ALBEDO = mix(vec3(0.018), vec3(0.052, 0.054, 0.058), edge) * (0.75 + 0.5 * worn) + scuff * 0.02;
	ROUGHNESS = 0.62;
	SPECULAR = 0.35;
	if (!FRONT_FACING) NORMAL = -NORMAL;
}
"""
static var _rubber: ShaderMaterial
static func rubber() -> ShaderMaterial:
	if _rubber == null:
		var sh := Shader.new()
		sh.code = RUBBER
		_rubber = ShaderMaterial.new()
		_rubber.shader = sh
		_rubber.set_shader_parameter("push", PackedFloat32Array([0, 0, 0, 0, 0, 0]))
		_rubber.set_shader_parameter("top", GATE.y + 0.03)
	return _rubber


## Two tracks a lane, from the counters into the dark.
static func _rails(h: RangeKit.Heap) -> void:
	var a := LINE + 1.0
	while a < DARK_END - 0.1:
		var b := minf(a + BAY - fposmod(a - LINE, BAY), DARK_END)
		for c: float in LANES:
			for side in [-1.0, 1.0]:
				var x: float = c + side * TRACK
				box(h, Vector3(0.62, 0.012, b - a), Vector3(x, 0.018, (a + b) / 2.0), Color("131313"), Basis.IDENTITY, false)
				for sx in [-1.0, 1.0]:
					box(h, Vector3(0.045, 0.045, b - a - 0.012), Vector3(x + sx * 0.22, 0.036, (a + b) / 2.0), Color("3b3d42"), Basis.IDENTITY, false)
				var z := a + 0.4
				while z < b and z < END:
					box(h, Vector3(0.58, 0.02, 0.07), Vector3(x, 0.026, z), TRIM, Basis.IDENTITY, false)
					z += 0.8
				if a <= LINE + 1.0:
					# (a buffer at the near end)
					box(h, Vector3(0.62, 0.20, 0.12), Vector3(x, 0.10, a - 0.02), PLATE)
					box(h, Vector3(0.50, 0.07, 0.03), Vector3(x, 0.13, a + 0.05), YELLOW)
		a = b


static func _light(root: Node3D, info: Dictionary) -> void:
	var mx := (X.x + X.y) / 2.0
	# Behind the line: one lamp that throws the shadows, off to the right so
	# everybody has a dark side. White armour burns out under a strong one, so a
	# second in the same place shines on the room alone.
	for alone in [false, true]:
		var key := ShipKit.spot(root, Vector3(mx - 0.9, H - 0.16, LINE - 2.3), Vector3(mx - 0.35, 0, LINE - 1.55), Color("dfe9ff"), 2.6 if alone else 2.0, 74.0, 7.4, not alone)
		key.spot_angle_attenuation = 0.55
		key.shadow_blur = 2.2
		key.distance_fade_shadow = 14.0
		if alone:
			info.range_on_room = key
	ShipKit.lamp(root, Vector3(-3.6, 2.25, LINE - 3.6), Color("f2ead8"), 1.25, 3.1, false).light_specular = 0.1
	ShipKit.lamp(root, Vector3(-8.5, 2.25, LINE - 3.0), Color("e6ecf8"), 1.15, 3.1, false).light_specular = 0.1
	ShipKit.spot(root, Vector3(X.y - 0.85, H - 0.12, LINE - 1.7), Vector3(X.y - 0.1, 1.45, LINE - 1.5), Color("e4ecff"), 4.4, 38.0, 4.2)
	var under := ShipKit.lamp(root, Vector3(mx, 0.75, LINE - 1.35), Color("a9c4ea"), 0.9, 4.4, false)
	under.light_specular = 0.0
	under.omni_attenuation = 0.7
	# Down the range: a strip over the first bay, a lamp to every lane further on
	# (RangeDown), and what the walls give back of them.
	var first := ShipKit.spot(root, Vector3(mx, H - 0.22, LINE + 2.6), Vector3(mx, 0, LINE + 2.601), COOL, 5.6, 66.0, 6.5, false)
	first.spot_angle_attenuation = 0.8
	for k in 5:
		var z := LINE + BAY * (k + 0.5) if k < 4 else END - 1.5
		var fill := ShipKit.lamp(root, Vector3(mx, H - 1.6, z), Color("bcd0f4"), [3.3, 2.6, 2.6, 2.7, 3.6][k], 5.6, false)
		fill.light_specular = 0.05
	RangeDown.light(root, info)
	ShipKit.probe(root, Vector3(mx, H / 2.0, (Z0 + LINE) / 2.0), Vector3(X.y - X.x + 0.6, H + 0.2, LINE - Z0 + 0.2), Color("8497b0"), 0.55)
	ShipKit.probe(root, Vector3(mx, H / 2.0, (LINE + END) / 2.0), Vector3(X.y - X.x + 0.6, H + 0.2, END - LINE + 0.2), Color("7f91aa"), 0.42)
	# (what you see of them)
	var h := RangeKit.Heap.new([LINE + 0.45, LINE + BAY, LINE + BAY * 2.0, LINE + BAY * 3.0, LINE + BAY * 4.0])
	box(h, Vector3(2.5, 0.09, 0.20), Vector3(mx, H - 0.12, LINE + 2.6), TRIM, Basis.IDENTITY, false)
	for sx in [-1.0, 1.0]:
		box(h, Vector3(0.05, 0.13, 0.22), Vector3(mx + sx * 1.25, H - 0.13, LINE + 2.6), PLATE, Basis.IDENTITY, false)
	lit(h, Vector3(2.42, 0.035, 0.12), Vector3(mx, H - 0.178, LINE + 2.6), COOL, 1.2)
	for x: float in LANES:
		for z: float in RangeDown.LAMPS + [RangeDown.LAST_AT]:
			var tilt := Basis(Vector3.RIGHT, -0.42)
			box(h, Vector3(1.02, 0.075, 0.21), Vector3(x, H - 0.215, LINE + z), TRIM, tilt, false)
			for sx in [-1.0, 1.0]:
				box(h, Vector3(0.05, 0.12, 0.23), Vector3(x + sx * 0.50, H - 0.225, LINE + z), PLATE, tilt, false)
				box(h, Vector3(0.03, 0.20, 0.03), Vector3(x + sx * 0.32, H - 0.10, LINE + z), TRIM, Basis.IDENTITY, false)
	for z in [LINE - 3.3, LINE - 1.3]:
		var at := Vector3(mx, H - 0.02, z)
		box(h, Vector3(2.36, 0.05, 0.58), at + Vector3(0, -0.015, 0), Color("1b2026"), Basis.IDENTITY, false)
		lit(h, Vector3(2.2, 0.02, 0.42), at + Vector3(0, -0.045, 0), Color("e6f0ff"), 1.5)
		for k in [-0.25, 0.0, 0.25]:
			box(h, Vector3(2.2, 0.03, 0.02), at + Vector3(0, -0.05, 0.42 * float(k)), Color("2a3038"), Basis.IDENTITY, false)
	h.done(root)


# ================================================================ power cells

## A power cell for the blasters, standing at `at` with its label to +z.
static func cell(h: RangeKit.Heap, at: Transform3D, full := true, lying := false) -> void:
	if lying:
		at = at * Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(0.05, 0.041, 0))
	for e in cell_parts(full):
		h.add(e[0], at * (e[1] as Transform3D), e[2], false)


## What one is made of: [mesh, where, paint].
static func cell_parts(full := true) -> Array:
	var out := []
	var put := func(size: Vector3, where: Vector3, mat: Material) -> void:
		out.append([ShipKit.box(size), Transform3D(Basis.IDENTITY, where), mat])
	put.call(Vector3(0.076, 0.078, 0.046), Vector3(0, 0.071, 0), m(Color("2b2e31")))
	put.call(Vector3(0.070, 0.036, 0.040), Vector3(0, 0.018, 0), m(BLACK))
	for k in 3:
		put.call(Vector3(0.079, 0.0065, 0.049), Vector3(0, 0.0065 + k * 0.0115, 0), m(BLACK))
	put.call(Vector3(0.066, 0.014, 0.038), Vector3(0, 0.114, 0), m(STEEL))
	for sx in [-1.0, 1.0]:
		put.call(Vector3(0.012, 0.010, 0.026), Vector3(sx * 0.017, 0.123, 0), m(Color("8a6a2c")))
		put.call(Vector3(0.004, 0.060, 0.034), Vector3(sx * 0.0385, 0.070, 0), m(STEEL))
	var r: Rect2 = RangeKit.MARKS.cell
	for sz in [-1.0, 1.0]:
		out.append([RangeKit.quad(Vector2(0.044, 0.055), Rect2(r.position / RangeKit.SHEET, r.size / RangeKit.SHEET), Color(0.72, 0.72, 0.72)),
			Transform3D(Basis.IDENTITY if sz > 0.0 else Basis(Vector3.UP, PI), Vector3(-0.010, 0.070, sz * 0.0237)), RangeKit.marks()])
		# (how full it is: three small lights)
		for k in 3:
			put.call(Vector3(0.006, 0.010, 0.002), Vector3(sz * 0.026, 0.054 + k * 0.015, sz * 0.0238), RoomDressing._emit(Color("8fe0a0"), 0.9) if full or k == 0 else m(TRIM))
	return out


## Three cells in their tray, one of them gone.
static func _tray(h: RangeKit.Heap, at: Vector3, gone: int) -> void:
	box(h, Vector3(0.31, 0.012, 0.085), at + Vector3(0, 0.006, 0), TRIM)
	for sz in [-1.0, 1.0]:
		box(h, Vector3(0.31, 0.040, 0.010), at + Vector3(0, 0.020, sz * 0.040), TRIM)
	for k in 4:
		box(h, Vector3(0.010, 0.046, 0.082), at + Vector3(-0.15 + k * 0.10, 0.023, 0), TRIM)
	for k in 3:
		if k != gone:
			cell(h, Transform3D(Basis(Vector3.UP, PI), at + Vector3(-0.10 + k * 0.10, 0.012, 0)))
