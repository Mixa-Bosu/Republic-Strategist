class_name BrigUpper
extends RefCounted
## The brig's second floor (Brig.UPGRADES, "floor"): the round room's ceiling gone,
## a railed gallery on the heads of its walls and cells 8 to 15 along that, further
## out than the seven below. 8 to 14 stand over 1 to 7, 15 over the way in. Stairs
## go up beside the gate, through the corner between it and cell 1.
##
## All of it is laid out from the middle of the room (`mid`), y off the hangar's
## deck. BrigRoom builds the rest.

const UP := 3.40                    # the gallery's floor
const R := 6.6                      # from the middle to each side up there
const SIDE := 4.4
const ANGLES := [135.0, 90.0, 45.0, 0.0, -45.0, -90.0, -135.0, 180.0]
const FIRST := 8                    # the first cell's number
const RAIL := 5.10                  # as far out as the rail stands
const FOOT := UP + BrigRoom.TALL    # where its ceiling begins
const INNER := 4.7
const TOP := 7.9
const RING_Y := 5.55
const HALFWAY := 1.7                # higher than this you're up there

## The stairs: how far to the side of the way in, where they begin and end, and as
## far as the gallery goes over them.
const STAIRS := Vector2(1.86, 2.70)
const LOW := -4.55
const HIGH := -8.55
const TREAD := 0.25
const RISE := 0.20
const OVER := -6.05
const SIDE_X := 4.4                 # the walls of the room at their head
const BACK_Z := -9.40
const CORNER := 157.5               # the corner they go through


## Inside which side of the octagon is this? (from the middle straight to it)
static func out_to(q: Vector2) -> float:
	var a := q.abs()
	return maxf(maxf(a.x, a.y), (a.x + a.y) * 0.70710678)


static func on_stairs(q: Vector2) -> bool:
	return q.x > STAIRS.x - 0.06 and q.x < STAIRS.y + 0.06 and q.y < LOW and q.y > HIGH


## How high the floor is there, or NAN where there's only the ground floor. `y`: how
## high whoever asks stands. The crew ask without it: they never walk the gallery
## where it goes over the way in or the stairs (brig_bars, BrigRoom.solids).
static func floor_at(q: Vector2, y := INF) -> float:
	var there := out_to(q)
	if there < RAIL - 0.12 and not on_stairs(q) or q.y < BACK_Z - 0.1 or there > R + 3.3:
		return NAN
	if y == INF:
		if on_stairs(q):
			return minf(UP, ceilf((LOW - q.y) / TREAD) * RISE)
		var by := q.x > STAIRS.y and q.x < SIDE_X and q.y < -RAIL or q.y < HIGH and q.x > STAIRS.x and q.x < SIDE_X
		return UP if by or there > BrigRoom.R + 0.2 and there < R + 0.1 and not (absf(q.x) < STAIRS.x and q.y < -RAIL) else NAN
	if on_stairs(q) and not (q.y > OVER and y > HALFWAY + 0.4):
		return clampf((LOW - q.y) / TREAD * RISE + 0.1, 0.0, UP)
	return NAN if y <= HALFWAY else UP + (BrigRoom.SILL if BrigRoom.in_cell(q, R, ANGLES) else 0.0)


## The same, but on the stairs the step itself: you go up them as if they were a slope.
static func step_at(q: Vector2, y: float) -> float:
	var h := floor_at(q, y)
	return h if is_nan(h) or not on_stairs(q) or h >= UP else minf(UP, ceilf((LOW - q.y) / TREAD) * RISE)


## A box that's only there for whoever is on that floor (HubWalk.resolve). `crew`:
## theirs as well.
static func only(box: Array, base: float, above: bool, crew := true) -> Array:
	return box.slice(0, 2) + ([base + HALFWAY, INF, crew] if above else [-INF, base + HALFWAY, crew])


# ================================================================ building it

## Its cells, as BrigRoom.room has them.
static func cells(root: Node3D, mid: Vector3, tints: Array, up: Transform3D) -> Array:
	var rows := []
	for i in ANGLES.size():
		var a: float = ANGLES[i]
		var x := BrigRoom.out(a, R, UP, mid)
		var node := Node3D.new()
		node.name = "Cell%d" % (FIRST + i)
		root.add_child(node)
		var tint := BrigKit.glow(BrigKit.IDLE)
		tints.append(tint)
		var h := RangeKit.Heap.new([])
		BrigKit.front(h, x, SIDE, BrigRoom.TALL, tint, Vector2(0, BrigKit.CELL_W / 2.0 + 0.12) if a == 135.0 else Vector2(STAIRS.x, 0) if a == 180.0 else Vector2.ZERO)
		BrigKit.inside(h, x, BrigRoom.bunk(Brig.CELLS + i))
		_plates(h, x, a)
		h.done(node)
		ShipKit.board(node, "Board12", "CELL %d" % (FIRST + i), x * Vector3(0, 2.86, -0.03), deg_to_rad(a), Color("ffd9a0"), 1.15)
		var lit := ShipKit.spot(node, x * Vector3(0, BrigKit.CELL_H - 0.14, BrigKit.FRONT + 0.12), x * Vector3(0, 0.55, BrigKit.FRONT + BrigKit.CELL_D * 0.62), BrigKit.COOL, 4.2, 66.0, 4.8)
		lit.spot_attenuation = 0.7
		var lamp := ShipKit.lamp(node, x * Vector3(0, 1.2, -0.5), BrigKit.HOT, 0.75, 2.6, false)
		rows.append({"n": FIRST + i, "node": node, "x": x, "tint": tint, "shield": BrigKit.shield(node, x, BrigKit.IDLE), "lamp": lamp,
			"box": only(HubWalk.box_from(up * x * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.05)), Vector3(BrigKit.OW, 0, 0.30)), up.origin.y, true, a != 180.0)})
	return rows


## The gallery's floor before one cell: three plates, a lighter one at the door, a
## line in amber along the rail.
static func _plates(h: RangeKit.Heap, x: Transform3D, a: float) -> void:
	var flat := Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN)
	var k := tan(PI / 8.0)
	var z0 := BrigRoom.R - 0.12 - R
	var lay := func(pts: Array, thick: float, y: float, col: Color) -> void:
		h.add(RangeKit.cut(PackedVector2Array(pts), thick), x * Transform3D(flat, Vector3(0, y, 0)), BrigKit.m(col), false)
	var gap := 0.012
	for s in [-1.0, 1.0]:
		var stairs: bool = a == CORNER + 22.5 and s < 0.0 or a == CORNER - 22.5 and s > 0.0
		if stairs:
			continue
		lay.call([Vector2(s * (1.0 + gap), z0), Vector2(s * ((R + z0) * k - gap), z0), Vector2(s * (R * k - gap), 0.0), Vector2(s * (1.0 + gap), 0.0)], 0.02, -0.004, Color("454e58"))
	lay.call([Vector2(-1.0, z0), Vector2(1.0, z0), Vector2(1.0, 0.0), Vector2(-1.0, 0.0)], 0.02, -0.004, Color("525c67"))
	for z in [-1.05, -0.55]:
		lay.call([Vector2(-0.86, z), Vector2(0.86, z), Vector2(0.86, z + 0.34), Vector2(-0.86, z + 0.34)], 0.012, 0.004, Color("3d4550"))


static func build(root: Node3D, mid: Vector3) -> void:
	var T := Transform3D(Basis.IDENTITY, mid)
	var k := 1.0 / cos(PI / 8.0)
	var g := RangeKit.Heap.new([])
	# the slab: its underside and its lip over the walls below, with a red band and a line of light
	var r := BrigRoom.R - 0.18
	g.add(_ring(r + 0.02, R + 0.25, UP - 0.012, 1.0), T, BrigKit.m(Color("2c323a")))
	g.add(_ring(r + 0.06, R + 0.1, UP - 0.20, -1.0), T, BrigKit.m(BrigKit.TRIM))
	g.add(BrigKit.arc([Vector2((r + 0.06) * k, UP - 0.20), Vector2(r * k, UP - 0.14), Vector2(r * k, UP + 0.05), Vector2((r + 0.06) * k, UP + 0.05), Vector2((r + 0.06) * k, UP - 0.012)], 22.5, 382.5, 8, true), T, BrigKit.m(BrigKit.TRIM))
	g.add(BrigKit.arc([Vector2((r - 0.003) * k, UP - 0.07), Vector2((r - 0.003) * k, UP + 0.0)], 22.5, 382.5, 8, true), T, BrigKit.m(BrigKit.RED), false)
	g.add(BrigKit.arc([Vector2((RAIL + 0.20) * k, UP + 0.008), Vector2((RAIL + 0.13) * k, UP + 0.008)], 22.5, 382.5, 8, true), T, BrigKit.m(BrigKit.AMBER), false)
	for i in 8:
		var a := BrigRoom.out(22.5 + i * 45.0, RAIL * k, UP).origin - BrigRoom.MID
		var b := BrigRoom.out(67.5 + i * 45.0, RAIL * k, UP).origin - BrigRoom.MID
		rail(g, T, a, b, i == 0)
	for i in 8:
		var e0 := BrigRoom.out(22.5 + i * 45.0, r * k, UP - 0.105).origin - BrigRoom.MID
		var e1 := BrigRoom.out(67.5 + i * 45.0, r * k, UP - 0.105).origin - BrigRoom.MID
		var in_ := -((e0 + e1) * Vector3(1, 0, 1)).normalized()
		LampKit.edge(g, T, e0.lerp(e1, 0.02), e0.lerp(e1, 0.98), in_, BrigKit.COOL, 1.2, {"wide": 0.022, "throw": 0.0})
	_put(g, root, "Gallery")
	var s := RangeKit.Heap.new([])
	for i in 8:
		var a := 22.5 + i * 45.0
		if a != CORNER:
			BrigKit.post(s, BrigRoom.out(a, R * k - 0.18, UP, mid), 1.15, BrigRoom.TALL)
	BrigRoom._ceiling(s, mid, R, FOOT, INNER, TOP)
	_put(s, root, "Dome")
	_stairs(root, T)
	_light(root, mid)


## One side of the slab, from one side of the octagon to another (metres out from the
## middle): open where the stairs come up through it. `n`: up or down.
static func _ring(from: float, to: float, y: float, n: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var k := 1.0 / cos(PI / 8.0)
	var hole := PackedVector2Array([Vector2(STAIRS.x - 0.01, OVER), Vector2(STAIRS.y + 0.01, OVER), Vector2(STAIRS.y + 0.01, HIGH), Vector2(STAIRS.x - 0.01, HIGH)])
	for i in 8:
		var side := PackedVector2Array()
		for e in [[from, 0], [to, 0], [to, 1], [from, 1]]:
			side.append(Vector2.from_angle(deg_to_rad(22.5 + (i + e[1]) * 45.0)) * float(e[0]) * k)
		for poly in Geometry2D.clip_polygons(side, hole):
			var tri := Geometry2D.triangulate_polygon(poly)
			for j in range(0, tri.size(), 3):
				var ps := []
				for l in 3:
					ps.append(Vector3(poly[tri[j + l]].x, y, poly[tri[j + l]].y))
				BrigKit._face(st, ps, Vector3(0, n, 0))
	st.index()
	return st.commit()


static func _put(h: RangeKit.Heap, root: Node3D, called: String) -> void:
	var n := Node3D.new()
	n.name = called
	root.add_child(n)
	h.done(n)


## Three bars on posts, from one place on the floor to another. `first`: with a
## post where it begins.
static func rail(h: RangeKit.Heap, x: Transform3D, a: Vector3, b: Vector3, first := true) -> void:
	var steel := Color("6b7580")
	for y in [0.40, 0.72, 1.05]:
		BrigKit.rod(h, x, a + Vector3(0, y, 0), b + Vector3(0, y, 0), 0.020 if y < 1.0 else 0.032, steel)
	var n := maxi(1, roundi(a.distance_to(b) / 1.05))
	var turn := Basis(Vector3.UP, atan2(-(b - a).z, (b - a).x))
	for i in range(0 if first else 1, n + 1):
		var p := a.lerp(b, float(i) / n)
		BrigKit.box(h, x, Vector3(0.05, 1.05, 0.06), p + Vector3(0, 0.525, 0), BrigKit.TRIM, turn)
		BrigKit.box(h, x, Vector3(0.14, 0.03, 0.14), p + Vector3(0, 0.03, 0), BrigKit.DARK, turn)


# ---------------------------------------------------------------- the stairs

static func _stairs(root: Node3D, T: Transform3D) -> void:
	var h := RangeKit.Heap.new([])
	var x0 := STAIRS.x
	var x1 := STAIRS.y
	var xm := (x0 + x1) / 2.0
	var n := roundi((LOW - HIGH) / TREAD)
	for i in n:
		var y := (i + 1) * RISE
		var z := LOW - (i + 0.5) * TREAD
		var low := 0.0 if i < 3 else y - 0.44
		BrigKit.box(h, T, Vector3(x1 - x0, y - low, TREAD + 0.02), Vector3(xm, (y + low) / 2.0, z), BrigKit.PLATE)
		BrigKit.box(h, T, Vector3(x1 - x0 - 0.02, 0.014, 0.045), Vector3(xm, y + 0.002, z + TREAD / 2.0 - 0.02), BrigKit.AMBER, Basis.IDENTITY, false)
		BrigKit.lit(h, T, Vector3(x1 - x0 - 0.30, 0.018, 0.012), Vector3(xm, y - 0.05, z + TREAD / 2.0 + 0.012), BrigKit.COOL, 0.8, Basis.IDENTITY, {"out": Vector3.BACK, "throw": 0.0})
	# what closes them in: under the gallery to its floor, further back up to the ceiling
	var wall := func(a: Vector2, b: Vector2, y0: float, y1: float) -> void:
		var d := b - a
		var turn := Basis(Vector3.UP, atan2(-d.y, d.x))
		var mid := Vector3((a.x + b.x) / 2.0, (y0 + y1) / 2.0, (a.y + b.y) / 2.0)
		BrigKit.box(h, T, Vector3(d.length(), y1 - y0, 0.06), mid, BrigKit.WALL, turn)
	wall.call(Vector2(x0 - 0.03, -5.2), Vector2(x0 - 0.03, BACK_Z), 0.0, UP - 0.2)
	wall.call(Vector2(x1 + 0.03, -4.88), Vector2(x1 + 0.03, HIGH), 0.0, UP + 0.05)
	var cw := BrigKit.CELL_W / 2.0 + 0.15
	wall.call(Vector2(x0 - 0.03, -R), Vector2(x0 - 0.03, BACK_Z), UP - 0.2, FOOT)
	wall.call(Vector2(x0 - 0.03, OVER), Vector2(x0 - 0.03, -R), UP - 0.2, UP + 0.05)
	var c8 := Vector2(-cw * 0.70711 + (R + 0.2) * 0.70711, -cw * 0.70711 - (R + 0.2) * 0.70711)      # (cell 8's own wall, from its front back)
	var bend := Vector2(SIDE_X, c8.y - (SIDE_X - c8.x))
	wall.call(c8, bend, UP - 0.2, FOOT)
	wall.call(bend, Vector2(SIDE_X, BACK_Z), UP - 0.2, FOOT)
	wall.call(Vector2(x0 - 0.06, BACK_Z), Vector2(SIDE_X, BACK_Z), UP - 0.2, FOOT)
	wall.call(Vector2(x0 - 0.06, HIGH - 0.02), Vector2(x1 + 0.06, HIGH - 0.02), 0.0, UP - 0.1)
	# their panels: up there as beside the cells' doors, along the stairs ribs, and a
	# small light over every fourth step
	_panels(h, T, Vector2(x0, -R - 0.10), Vector2(x0, BACK_Z), Vector2.RIGHT)
	_panels(h, T, Vector2(x0, BACK_Z + 0.03), Vector2(SIDE_X, BACK_Z + 0.03), Vector2.DOWN)
	_panels(h, T, c8 + Vector2(-0.03, 0.03), bend + Vector2(-0.03, 0.03), Vector2(-0.70711, -0.70711))
	_panels(h, T, Vector2(SIDE_X - 0.03, bend.y - 0.02), Vector2(SIDE_X - 0.03, BACK_Z), Vector2.LEFT)
	for e in [[x0, 1.0], [x1, -1.0]]:
		var wx: float = e[0]
		var s: float = e[1]
		for i in 6:
			var z := -5.42 - i * 0.62
			if z > HIGH:
				BrigKit.box(h, T, Vector3(0.05, UP - 0.25, 0.12), Vector3(wx + s * 0.002, (UP - 0.25) / 2.0, z), BrigKit.TRIM)
		for i in 4:
			var z := LOW - (i * 4 + 3.5) * TREAD
			var y := (i * 4 + 4) * RISE + 0.24
			BrigKit.box(h, T, Vector3(0.03, 0.15, 0.30), Vector3(wx + s * 0.004, y, z), BrigKit.BLACK, Basis.IDENTITY, false)
			BrigKit.lit(h, T, Vector3(0.03, 0.05, 0.22), Vector3(wx + s * 0.014, y - 0.02, z), BrigKit.COOL, 1.4, Basis.IDENTITY, {"out": Vector3(s, 0, 0)})
	var tilt := Basis(Vector3.RIGHT, atan2(RISE, TREAD))
	var run := Vector2(LOW - HIGH, UP).length()
	for s in [-1.0, 1.0]:
		var wx: float = xm + s * ((x1 - x0) / 2.0 - 0.02)
		var at := Vector3(wx, UP / 2.0 + 1.05, (LOW + HIGH) / 2.0 - 0.25)
		BrigKit.box(h, T, Vector3(0.05, 0.05, run - 1.1), at, BrigKit.TRIM, tilt)
		BrigKit.lit(h, T, Vector3(0.03, 0.02, run - 1.2), at - Vector3(0, 0.04, 0), BrigKit.COOL, 1.2, tilt, {"out": Vector3.DOWN, "throw": 0.0})
	# the doorway in the corner
	var gate := Vector2(1.75, -5.2)
	var cell := Vector2(2.64, -4.72)
	var d := cell - gate
	var turn := Basis(Vector3.UP, atan2(-d.y, d.x))
	var head := T * Transform3D(turn, Vector3((gate.x + cell.x) / 2.0, 0, (gate.y + cell.y) / 2.0))
	BrigKit.box(h, head, Vector3(d.length() + 0.34, 0.62, 0.34), Vector3(0, 2.90, -0.06), BrigKit.DARK)
	BrigKit.box(h, head, Vector3(d.length() + 0.10, 0.08, 0.40), Vector3(0, 2.57, -0.06), BrigKit.RED)
	BrigKit.lit(h, head, Vector3(d.length() - 0.20, 0.03, 0.10), Vector3(0, 2.52, -0.02), BrigKit.COOL, 1.5)
	for s in [-1.0, 1.0]:
		BrigKit.box(h, head, Vector3(0.16, 2.62, 0.36), Vector3(s * (d.length() / 2.0 + 0.05), 1.31, -0.06), BrigKit.TRIM)
		h.add(LampKit.upright(2.0, BrigKit.COOL, 1.4, {"bar": 0.09, "throw": 0.0, "screws": false}), head * Transform3D(Basis.IDENTITY, Vector3(s * (d.length() / 2.0 + 0.05), 1.35, 0.122)), null, false)
	# up there: the floor at their head, the ceiling, a rail round the opening
	var flat := Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN)
	var plate := func(pts: Array, y: float, thick: float, col: Color) -> void:
		h.add(RangeKit.cut(PackedVector2Array(pts), thick), T * Transform3D(flat, Vector3(0, y, 0)), BrigKit.m(col))
	plate.call([Vector2(x1, -5.5), Vector2(x1, HIGH), Vector2(x0, HIGH), Vector2(x0, BACK_Z), Vector2(SIDE_X, BACK_Z), Vector2(SIDE_X, bend.y), Vector2(3.75, -5.75)], UP - 0.06, 0.12, Color("454e58"))
	plate.call([Vector2(x0, -5.1), Vector2(x1, -4.95), Vector2(x1, OVER), Vector2(x0, OVER)], UP - 0.09, 0.18, Color("454e58"))
	plate.call([Vector2(1.5, -6.45), Vector2(2.73, -6.50), Vector2(3.70, -5.60), Vector2(4.6, -6.3), Vector2(4.6, -9.55), Vector2(1.5, -9.55)], FOOT + 0.05, 0.10, BrigKit.DARK)
	for z in [-7.0, -7.75, -8.5]:
		BrigKit.box(h, T, Vector3(SIDE_X - x0, 0.18, 0.14), Vector3((SIDE_X + x0) / 2.0, FOOT - 0.06, z), BrigKit.TRIM)
	for e in [Vector2(xm, -7.4), Vector2(3.62, -7.4), Vector2(3.1, -8.95)]:
		BrigKit.lit(h, T, Vector3(0.80, 0.03, 0.28), Vector3(e.x, FOOT - 0.045, e.y), BrigKit.COOL, 1.4)
	var rx := x1 + 0.03
	rail(h, T, Vector3(rx, UP, OVER + 0.05), Vector3(rx, UP, HIGH))
	rail(h, T, Vector3(x0 - 0.03, UP, OVER + 0.05), Vector3(rx, UP, OVER + 0.05))
	rail(h, T, Vector3(x0 - 0.03, UP, OVER + 0.05), Vector3(x0 - 0.03, UP, -R + 0.02))
	_lockers(h, T * Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(SIDE_X - 0.05, UP, -7.95)))
	BrigRoom._kit_rack(h, T * Transform3D(Basis(Vector3.UP, PI), Vector3(2.95, UP, BACK_Z + 0.06)))
	for e in [[2.80, 3.78, -6.9, -8.5], [2.80, 3.78, -8.53, -9.35], [1.92, 2.77, -8.60, -9.35]]:
		plate.call([Vector2(e[0], e[2]), Vector2(e[1], e[2]), Vector2(e[1], e[3]), Vector2(e[0], e[3])], UP + 0.004, 0.012, Color("525c67"))
	var node := Node3D.new()
	node.name = "Stairs"
	root.add_child(node)
	h.done(node)
	ShipKit.board(node, "Board12", "CELLS %d-%d" % [FIRST, FIRST + ANGLES.size() - 1], head * Vector3(0, 2.90, 0.13), head.basis.get_euler().y + PI, Color("9fd8ff"), 1.05)
	ShipKit.spot(node, T * Vector3(xm, 3.0, -5.0), T * Vector3(xm, 0.4, -5.6), Color("dfe9ff"), 2.2, 62.0, 4.2)
	ShipKit.lamp(node, T * Vector3(3.0, FOOT - 0.7, -7.6), Color("dbe6ff"), 1.3, 5.2, false)


## Plates along one of the walls up there, `inward` the side you see: a dark foot, a
## plate, a red band, a plate.
static func _panels(h: RangeKit.Heap, T: Transform3D, a: Vector2, b: Vector2, inward: Vector2) -> void:
	var d := b - a
	var n := maxi(1, roundi(d.length() / 0.95))
	var wide := d.length() / n
	var turn := Basis(Vector3.UP, atan2(-d.y, d.x))
	for i in n:
		var c := a.lerp(b, (i + 0.5) / n) + inward * 0.012
		for e in [[0.13, 0.26, BrigKit.DARK, 0.06], [0.99, 1.40, BrigKit.TRIM, 0.05], [1.80, 0.16, BrigKit.RED, 0.055], [2.42, 1.02, BrigKit.TRIM, 0.05]]:
			BrigKit.box(h, T, Vector3(wide - 0.04, e[1], e[3]), Vector3(c.x, UP + float(e[0]), c.y), e[2], turn)


## The guards' lockers at the head of the stairs. `x`: the wall's frame, +z going
## into it.
static func _lockers(h: RangeKit.Heap, x: Transform3D) -> void:
	BrigKit.box(h, x, Vector3(1.86, 0.10, 0.42), Vector3(0, 0.05, -0.19), BrigKit.BLACK)
	BrigKit.box(h, x, Vector3(1.86, 0.08, 0.44), Vector3(0, 2.12, -0.19), BrigKit.TRIM)
	for i in 4:
		var cx := -0.69 + i * 0.46
		BrigKit.box(h, x, Vector3(0.44, 1.98, 0.38), Vector3(cx, 1.09, -0.17), BrigKit.PLATE)
		BrigKit.box(h, x, Vector3(0.38, 1.86, 0.02), Vector3(cx, 1.09, -0.37), BrigKit.PALE)
		BrigKit.box(h, x, Vector3(0.38, 0.10, 0.024), Vector3(cx, 1.62, -0.372), BrigKit.RED)
		for k in 3:
			BrigKit.box(h, x, Vector3(0.24, 0.018, 0.026), Vector3(cx, 1.86 - k * 0.05, -0.372), BrigKit.BLACK, Basis.IDENTITY, false)
		BrigKit.box(h, x, Vector3(0.03, 0.16, 0.05), Vector3(cx + 0.14, 1.08, -0.39), BrigKit.DARK)
		BrigKit.lit(h, x, Vector3(0.03, 0.03, 0.012), Vector3(cx + 0.14, 1.24, -0.384), BrigKit.OPEN if i != 2 else BrigKit.IDLE, 1.2)


static func _light(root: Node3D, mid: Vector3) -> void:
	ShipKit.lamp(root, mid + Vector3(0, 6.7, 0), Color("cfe0ff"), 2.8, 11.5, true)
	ShipKit.lamp(root, mid + Vector3(0, 3.6, 0), Color("cfe0ff"), 1.3, 7.5, false)
	for i in 4:
		var o := BrigRoom.out(45.0 + i * 90.0, 0.0, 0.0, Vector3.ZERO).basis.z
		ShipKit.spot(root, mid + o * 1.5 + Vector3(0, RING_Y - 0.1, 0), mid + o * (BrigRoom.R - 0.9), Color("dfe9ff"), 3.8, 46.0, 9.5, false)
	ShipKit.spot(root, mid + Vector3(0, RING_Y - 0.1, 0), mid, Color("e8f0ff"), 2.8, 44.0, 6.4, true)
	ShipKit.probe(root, mid + Vector3(0, 3.9, 0), Vector3(R * 2.0 + 7.0, 8.4, R * 2.0 + 7.0), Color("8a98a4"), 0.34)


# ================================================================ where you can't walk

## `add`: BrigRoom.solids' own (a frame, x and z of it, which floor, the crew's too).
static func solids(add: Callable, mid: Vector3) -> void:
	var edge := BrigKit.OW / 2.0 + 0.02
	var deep := BrigKit.FRONT + BrigKit.CELL_D
	var cw := BrigKit.CELL_W / 2.0
	var T := Transform3D(Basis.IDENTITY, mid)
	for i in ANGLES.size():
		var a: float = ANGLES[i]
		var x := BrigRoom.out(a, R, 0.0, mid)
		var theirs := a != 180.0                 # (that one is over the way in)
		var right := cw + 0.12 if a == 135.0 else SIDE / 2.0
		var left := STAIRS.x if a == 180.0 else SIDE / 2.0
		add.call(x, edge, right, -0.03, 0.34, 1, theirs)
		add.call(x, -left, -edge, -0.03, 0.34, 1, theirs)
		add.call(x, cw - 0.06, cw + 0.15, 0.2, deep + 0.2, 1, theirs)
		add.call(x, -cw - 0.15, -cw + 0.06, 0.2, deep + 0.2, 1, theirs)
		add.call(x, -cw, cw, deep - 0.06, deep + 0.2, 1, theirs)
		var side := BrigRoom.bunk(Brig.CELLS + i)
		add.call(x, minf(side * (cw - 0.74), side * cw), maxf(side * (cw - 0.74), side * cw), deep - 2.03, deep, 1, theirs)
		add.call(x, minf(-side * (cw - 0.5), -side * cw), maxf(-side * (cw - 0.5), -side * cw), deep - 1.05, deep, 1, theirs)
		# the rail
		add.call(BrigRoom.out(a, 0.0, 0.0, mid), -RAIL * tan(PI / 8.0), RAIL * tan(PI / 8.0), RAIL - 0.04, RAIL + 0.04, 1, false)
		var c := a + 22.5
		if c != CORNER:
			add.call(BrigRoom.out(c, R / cos(PI / 8.0) - 0.18, 0.0, mid), -0.58, 0.58, -0.36, 0.4, 1, true)
	# the stairs' walls: all the way up, but not under the gallery for whoever stands on it
	var x0 := STAIRS.x
	var x1 := STAIRS.y
	add.call(T, x0 - 0.10, x0, OVER, -4.85, 0, true)
	add.call(T, x1, x1 + 0.08, OVER, -4.88, 0, true)
	add.call(T, x0 - 0.10, x0, BACK_Z, OVER, -1, true)
	add.call(T, x1, x1 + 0.08, HIGH, OVER, -1, true)
	add.call(T, x0 - 0.1, x1 + 0.1, OVER, OVER + 0.08, 1, false)
	add.call(T, x0 - 0.1, SIDE_X + 0.3, BACK_Z - 0.3, BACK_Z, 1, true)
	add.call(T, SIDE_X, SIDE_X + 0.3, BACK_Z - 0.3, -6.3, 1, true)
	add.call(T, SIDE_X - 0.48, SIDE_X, -8.92, -6.98, 1, true)
	# the crew's own: they don't go on over the way in
	add.call(BrigRoom.out(-CORNER, 0.0, 0.0, mid), -0.12, 0.12, BrigRoom.R + 0.1, R + 0.9, 2, true)
