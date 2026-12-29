class_name ColdHigh
extends RefCounted
## What the high walls of Cold Store Nine are built of (ColdWalls says when
## which of them is up): steel in two courses with a rail between them, posts
## every second tile, a line of light along the upper edge, doors with a lintel
## and wall over them, pillars, the stairwell, the shelves' second tier. Heights
## are given as they are when it is up; what is folded away when it is down is
## `gone` (ColdWalls.Maker.box).

const CELL := BattleView.CELL
const CUT := ColdWalls.CUT
const TALL := ColdWalls.TALL
const DOOR := ColdWalls.DOOR
const DROP := ColdWalls.DROP
const SKIN := ColdWalls.SKIN
const POST := Vector2(0.16, 0.05)      # how wide, and how far out of the wall
const GAP := 0.03                      # between two parts: their ends stand this far back
const FOLD := ColdWalls.FOLD           # metres: the stairwell's walls when it is down (its steps: a little lower)
const STAIRS_LAYER := 1 << 14          # what the stairs are drawn on besides the first: their lamp is for them alone

var view: ColdPrisonView
var walls: ColdWalls
var slit: ShaderMaterial               # a thin lamp in a post


func _init(of: ColdPrisonView, w: ColdWalls) -> void:
	view = of
	walls = w
	slit = walls.paint(ColdRooms.PANE, {"glow": Vector3(ColdRooms.COLD.r, ColdRooms.COLD.g, ColdRooms.COLD.b), "power": 0.8})


static func _up(y: float) -> Vector3:
	return Vector3(0, y, 0)


# ================================================================ walls

## One side of a stretch of wall (ColdView._wall_side).
func side(r: Dictionary) -> void:
	var i := walls.at(r.a)
	var m := walls.maker(r.a)
	var n: Vector3 = r.out
	var way: Vector3 = (r.q - r.p).normalized()
	m.box(i, "wall", r.p, r.q - n * SKIN + _up(TALL - 0.014))
	# (at a corner two of these lie on one another: one is a hair lower)
	m.box(i, "trim", r.p + _up(TALL - 0.014), r.q - n * SKIN + _up(TALL if n.x == 0.0 else TALL - 0.004))
	if r.kind == "j":
		return
	m.box(i, "dark", r.p, r.q + n * 0.028 + _up(0.10))
	# (where the wall goes on straight, so do its lines)
	var al: Vector2i = r.along
	var a: Vector3 = r.p + way * (0.012 if _goes_on(r.a, r.a - al, r.n) else 0.10)
	var b: Vector3 = r.q - way * (0.012 if _goes_on(r.b, r.b + al, r.n) else 0.10)
	m.box(i, "trim", a + _up(CUT + 0.02), b + n * 0.022 + _up(CUT + 0.10), NAN, NAN, true)
	var c: Vector2i = r.a
	while c != r.b:
		c += al
		if (c.x + c.y) % 2 == 0:
			_post(i, m, view.corner(c.x + maxi(r.n.x, 0), c.y + maxi(r.n.y, 0)), way, n)
	if not String(r.kind).begins_with("l"):
		return
	var z := String(r.kind).substr(1)
	m.box(i, view.pane(z), a - n * 0.008 + _up(TALL - 0.045), b + n * 0.016 + _up(TALL + 0.004))
	var st := view._wash_of(z)
	var o := n * 0.008
	_pour(st, i, [a + o + _up(TALL - 0.05), b + o + _up(TALL - 0.05), b + o + _up(0.1), a + o + _up(0.1)], [CUT - 0.05, CUT - 0.05, 0.1, 0.1], 0.36, 0.12)
	_pour(st, i, [a + o * 1.5 + _up(TALL - 0.05), b + o * 1.5 + _up(TALL - 0.05), b + o * 1.5 + _up(CUT + 0.1), a + o * 1.5 + _up(CUT + 0.1)], [CUT - 0.05, CUT - 0.05, CUT - 0.05, CUT - 0.05], 0.34, 0.0, true)
	_pour(st, i, [a + o + _up(0.012), b + o + _up(0.012), b + n * 1.5 + _up(0.012), a + n * 1.5 + _up(0.012)], [0.012, 0.012, 0.012, 0.012], 0.30, 0.0)


func _goes_on(a: Vector2i, b: Vector2i, n: Vector2i) -> bool:
	return walls.at(b) >= 0 and view.is_wall(b) and not view.is_wall(b + n) and not view.is_door(b + n) and not view.is_door(a + n)


## A post on the wall, with a thin lamp in its upper half.
func _post(i: int, m: ColdWalls.Maker, foot: Vector3, way: Vector3, n: Vector3) -> void:
	var w := way.abs() * POST.x * 0.5
	m.box(i, "trim", foot - w + _up(0.0), foot + w + n * POST.y + _up(TALL - 0.05))
	w = way.abs() * 0.014
	m.box(i, slit, foot - w + _up(CUT + 0.32), foot + w + n * (POST.y + 0.006) + _up(TALL - 0.34), NAN, NAN, true)


## Light on a wall or a floor: four corners, how high each is when the part is
## down, and how much there is at the first two and the last two.
static func _pour(st: SurfaceTool, i: int, p: Array, low: Array, ka: float, kb: float, gone := false) -> void:
	for j in [0, 1, 2, 0, 2, 3]:
		st.set_color(Color(1, 1, 1, ka if j < 2 else kb))
		st.set_uv(Vector2(low[j], 1.0 if gone else 0.0))
		st.set_uv2(Vector2(i + 0.25, 7.0))
		st.add_vertex(p[j])


## What is between the two sides of `n` tiles of wall: black, with the ribs in
## it. Where another part begins it has an end, in case that one is down.
func core(c: Vector2i, n: int) -> void:
	var i := walls.at(c)
	var m := walls.maker(c)
	var a := view.corner(c.x, c.y)
	var b := view.corner(c.x + n, c.y + 1)
	var ends := {}
	for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		var o := walls.at((c if d.x <= 0 else c + Vector2i(n - 1, 0)) + d)
		ends[d] = GAP if o != i and o >= 0 and view.is_wall((c if d.x <= 0 else c + Vector2i(n - 1, 0)) + d) else 0.01
	m.box(i, "dark", a + Vector3(ends[Vector2i.LEFT], 0, ends[Vector2i.UP]), b + Vector3(-ends[Vector2i.RIGHT], TALL - 0.10, -ends[Vector2i.DOWN]))
	for j in n * 2:
		var x := a.x + (j + 0.5) * CELL * 0.5
		m.size(i, "rib", Vector3(0.05, 0.03, CELL - 0.06), Vector3(x, TALL - 0.09, a.z + CELL * 0.5))
	for j in n:
		var t := c + Vector2i(j, 0)
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var o := t + d
			if walls.at(o) == i or not view.is_wall(o):
				continue
			if walls.at(o) >= 0:
				_end(i, m, t, d)
			else:
				_back(i, m, t, d)


## The end of a part: a plate of steel in a frame between its two sides.
func _end(i: int, m: ColdWalls.Maker, c: Vector2i, d: Vector2i) -> void:
	var n := Vector3(d.x, 0, d.y)
	var u := Vector3(absi(d.y), 0, absi(d.x))
	var at := view.corner(c.x + 0.5, c.y + 0.5) + n * (CELL * 0.5 - GAP)
	var half := CELL * 0.5 - SKIN
	m.box(i, "wall", at - u * half - n * 0.02, at + u * half + n * 0.010 + _up(TALL - 0.11))
	for s: float in [-1.0, 1.0]:
		m.box(i, "trim", at + u * s * (half - 0.07), at + u * s * half + n * (GAP - 0.004) + _up(TALL - 0.014))
	m.box(i, "trim", at - u * half + _up(TALL - 0.12), at + u * half + n * (GAP - 0.004) + _up(TALL - 0.014))
	m.box(i, "trim", at - u * half + _up(CUT + 0.02), at + u * half + n * (GAP - 0.012) + _up(CUT + 0.08), NAN, NAN, true)


## The outside of the building.
func _back(i: int, m: ColdWalls.Maker, c: Vector2i, d: Vector2i) -> void:
	var n := Vector3(d.x, 0, d.y)
	var u := Vector3(absi(d.y), 0, absi(d.x))
	var at := view.corner(c.x + 0.5, c.y + 0.5) + n * CELL * 0.5
	var half := u * CELL * 0.5
	m.box(i, "wall", at - half, at + half - n * SKIN + _up(TALL - 0.014))
	m.box(i, "trim", at - half + _up(TALL - 0.014), at + half - n * SKIN + _up(TALL - 0.002 if n.x == 0.0 else TALL - 0.006))
	m.box(i, "trim", at - half + _up(CUT + 0.02), at + half + n * 0.022 + _up(CUT + 0.10), NAN, NAN, true)


# ================================================================ doors

## ColdView._door as high as a door is, with a lintel over it and the wall over
## that. The leaves go into the walls left and right.
func door(i: int, e: Dictionary) -> Dictionary:
	var c: Vector2i = e.cell
	var k := walls.at(c)
	var steel: ColdRooms.Steel = view.lot(c).steel
	var n := Node3D.new()
	view.v._scenery.add_child(n)
	n.position = view.v.cell_pos(c)
	# (Its own x is along the wall it is in.)
	var across: bool = Vector2i(e.out).x != 0
	n.rotation_degrees.y = 90.0 if across else 0.0
	var half := CELL * 0.5
	var frame := ColdWalls.Maker.new(steel)
	for s: float in [-1.0, 1.0]:
		frame.size(k, "trim", Vector3(0.10, DOOR + 0.03, CELL + 0.10), Vector3(s * (half - 0.05), (DOOR + 0.03) * 0.5, 0), 0.0, CUT + 0.03)
		for z: float in [-1.0, 1.0]:
			frame.size(k, "trim", Vector3(0.16, DOOR + 0.20, 0.12), Vector3(s * (half - 0.04), (DOOR + 0.20) * 0.5, z * (half + 0.02)), 0.0, CUT + 0.05)
	# the sill
	frame.size(k, "dark", Vector3(CELL - 0.2, 0.012, 0.42), Vector3(0, 0.006, 0))
	for s: float in [-1.0, 1.0]:
		frame.size(k, "trim", Vector3(CELL - 0.2, 0.014, 0.05), Vector3(0, 0.008, s * 0.23))
	frame.done(n)
	_over(c, k, n.position, across)
	var got := {"i": i, "cell": c, "kind": String(e.kind), "node": n, "at": n.position, "across": across, "open": 0.0, "want": 0.0, "speed": 3.4, "due": -1.0, "slam": -1.0, "locked": false}
	for s: float in [-1.0, 1.0]:
		var leaf := Node3D.new()
		n.add_child(leaf)
		var w := half - 0.10
		var m := ColdWalls.Maker.new(steel)
		m.size(k, "door", Vector3(w, DOOR, 0.17), Vector3(s * w * 0.5, DOOR * 0.5, 0), 0.0, CUT - 0.05)
		m.size(k, "trim", Vector3(w, 0.02, 0.17), Vector3(s * w * 0.5, DOOR + 0.01, 0), CUT - 0.05, CUT - 0.03)
		for z: float in [-1.0, 1.0]:
			m.size(k, "trim", Vector3(0.07, DOOR - 0.03, 0.02), Vector3(s * 0.045, (DOOR - 0.03) * 0.5, z * 0.094), 0.0, CUT - 0.08)
			for y: float in [0.34, 0.98]:
				m.size(k, "trim", Vector3(w - 0.18, 0.08, 0.02), Vector3(s * (w * 0.5 + 0.03), y, z * 0.094))
			m.size(k, "trim", Vector3(w - 0.18, 0.08, 0.02), Vector3(s * (w * 0.5 + 0.03), 1.72, z * 0.094), 1.0, 1.02, true)
		m.done(leaf)
		got["left" if s < 0.0 else "right"] = leaf
	got.lamp = walls.paint(ColdRooms.PANE, {"glow": Vector3(ColdRooms.COLD.r, ColdRooms.COLD.g, ColdRooms.COLD.b), "power": 1.5})
	var lamps := ColdWalls.Maker.new(steel)
	for s: float in [-1.0, 1.0]:
		# (on top of the wall beside the doorway, on its posts, and over it)
		lamps.size(k, got.lamp, Vector3(0.055, 0.03, CELL - 0.26), Vector3(s * (half + 0.10), TALL + 0.006, 0))
		for z: float in [-1.0, 1.0]:
			lamps.size(k, got.lamp, Vector3(0.05, 1.45, 0.02), Vector3(s * (half - 0.04), 1.275, z * (half + 0.085)), 0.55, 1.17)
		lamps.size(k, got.lamp, Vector3(0.90, 0.06, 0.03), Vector3(0, DOOR + 0.30, s * (half + 0.03)), CUT - 0.04, CUT - 0.02, true)
	lamps.done(n)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z: float in [-1.0, 1.0]:
		var o := Vector3(0, 0.016, z * (half + 0.04))
		var w := half - 0.02
		ColdView._pour(st, o + Vector3(-w, 0, 0), o + Vector3(w, 0, 0), o + Vector3(w + 0.5, 0, z * 1.5), o + Vector3(-w - 0.5, 0, z * 1.5), 0.42, 0.0)
	ColdView._pour(st, Vector3(-half, 0.016, -half), Vector3(half, 0.016, -half), Vector3(half, 0.016, half), Vector3(-half, 0.016, half), 0.30, 0.30)
	var wash := MeshInstance3D.new()
	wash.mesh = st.commit()
	got.wash = CineKit.shader_mat(ColdView.WASH, {"power": 0.6})
	wash.material_override = got.wash
	wash.sorting_offset = -5.0
	ColdRooms.quiet(wash)
	n.add_child(wash)
	return got


## Lintel and wall over a doorway.
func _over(c: Vector2i, k: int, at: Vector3, across: bool) -> void:
	var m := walls.maker(c)
	var u := Vector3(0, 0, 1) if across else Vector3(1, 0, 0)
	var o := Vector3(1, 0, 0) if across else Vector3(0, 0, 1)
	var half := CELL * 0.5
	var foot := CUT - 0.02
	m.box(k, "trim", at - u * (half - 0.02) - o * (half + 0.05) + _up(DOOR + 0.03), at + u * (half - 0.02) + o * (half + 0.05) + _up(DOOR + 0.18), foot, foot, true)
	m.box(k, "dark", at - u * half - o * (half - 0.05) + _up(DOOR + 0.18), at + u * half + o * (half - 0.05) + _up(TALL - 0.10), foot, foot, true)
	for j in 2:
		m.box(k, "rib", at + u * (j - 0.5) * half * 1.0 - u * 0.025 - o * (half - 0.03) + _up(TALL - 0.105), at + u * (j - 0.5) * half + u * 0.025 + o * (half - 0.03) + _up(TALL - 0.075), foot, foot, true)
	for s: float in [-1.0, 1.0]:
		var d := Vector2i(roundi(o.x * s), roundi(o.z * s))
		var face := at + o * s * half
		m.box(k, "wall", face - u * half + _up(DOOR + 0.18), face + u * half - o * s * SKIN + _up(TALL - 0.014), foot, foot, true)
		m.box(k, "trim", face - u * half + _up(TALL - 0.014), face + u * half - o * s * SKIN + _up(TALL), foot, foot, true)
		var z := view.zone(c + d)
		m.box(k, view.pane(z), face - u * (half - 0.012) - o * s * 0.008 + _up(TALL - 0.045), face + u * (half - 0.012) + o * s * 0.016 + _up(TALL + 0.004), foot, foot, true)
		var a := face - u * half + o * s * 0.008
		var b := face + u * half + o * s * 0.008
		_pour(view._wash_of(z), k, [a + _up(TALL - 0.05), b + _up(TALL - 0.05), b + _up(DOOR + 0.2), a + _up(DOOR + 0.2)], [foot, foot, foot, foot], 0.42, 0.16, true)


# ================================================================ pillars, shelves, the loading door

func pillar(c: Vector2i) -> void:
	var i := walls.at(c)
	var m := walls.maker(c)
	var at := view.v.cell_pos(c)
	var tall := TALL + 0.10
	var low := CUT + 0.20
	m.size(i, "wall", Vector3(0.98, tall, 0.98), at + _up(tall * 0.5), 0.0, low)
	m.size(i, "trim", Vector3(1.16, 0.16, 1.16), at + _up(0.08))
	m.size(i, "trim", Vector3(1.10, 0.10, 1.10), at + _up(CUT + 0.08), 1.0, 1.1, true)
	m.size(i, "dark", Vector3(0.80, 0.02, 0.80), at + _up(tall + 0.004), low - 0.006, low + 0.014)
	for a: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			m.size(i, "trim", Vector3(0.14, tall + 0.02, 0.14), at + Vector3(a * 0.46, (tall + 0.02) * 0.5, z * 0.46), 0.0, low + 0.02)
		m.size(i, view._tube_glow, Vector3(0.03, tall - 0.36, 0.02), at + Vector3(a * 0.30, tall * 0.5 + 0.08, 0.494), 0.26, low - 0.10)
		m.size(i, view._tube_glow, Vector3(0.02, tall - 0.36, 0.03), at + Vector3(a * 0.494, tall * 0.5 + 0.08, 0.30), 0.26, low - 0.10)
	proxy(at, Vector3(1.16, tall, 1.16))


## The tier over the tubes of one shelf: a case in every bay. It is folded away
## when the shelf is in the way.
func tier(c: Vector2i, n: int) -> void:
	var i := walls.at(c)
	var m := walls.maker(c)
	var at := view.corner(c.x, c.y)
	var long := n * CELL
	var back := 0.13
	var front := CELL - 0.13
	var foot := 2.06
	var top := TALL - 0.06
	for z: float in [back, front]:
		for j in n + 1:
			m.size(i, "trim", Vector3(0.10, top - foot, 0.10), at + Vector3(clampf(j * CELL, 0.07, long - 0.07), (top + foot) * 0.5, z), foot - 0.02, foot - 0.02, true)
		m.size(i, "trim", Vector3(long - 0.06, 0.08, 0.07), at + Vector3(long * 0.5, top, z), foot - 0.02, foot - 0.02, true)
	for j in n + 1:
		m.size(i, "trim", Vector3(0.07, 0.07, front - back), at + Vector3(clampf(j * CELL, 0.07, long - 0.07), top, CELL * 0.5), foot - 0.02, foot - 0.02, true)
	m.box(i, "wall", at + Vector3(0.03, foot, back - 0.05), at + Vector3(long - 0.03, top, back + 0.02), foot - 0.02, foot - 0.02, true)
	m.box(i, view._tube_glow, at + Vector3(0.15, top - 0.075, front + 0.02), at + Vector3(long - 0.15, top - 0.045, front + 0.045), foot - 0.02, foot - 0.02, true)
	for j in n:
		var mid := at + Vector3((j + 0.5) * CELL, 0, CELL * 0.5 + 0.06)
		var s := Vector3(1.22, 0.62, 1.0) if (c.x + c.y + j) % 3 else Vector3(1.22, 0.44, 1.0)
		m.size(i, "dark", Vector3(CELL - 0.12, 0.04, front - back), mid + _up(foot + 0.02) - Vector3(0, 0, 0.06), foot - 0.02, foot - 0.02, true)
		m.size(i, "door", s, mid + _up(foot + 0.04 + s.y * 0.5), foot - 0.02, foot - 0.02, true)
		for x: float in [-1.0, 1.0]:
			m.size(i, "trim", Vector3(0.09, s.y + 0.02, s.z + 0.03), mid + Vector3(x * s.x * 0.36, foot + 0.05 + s.y * 0.5, 0), foot - 0.02, foot - 0.02, true)
		m.size(i, view._tube_glow, Vector3(0.12, 0.018, 0.012), mid + Vector3(0.24, foot + 0.18, s.z * 0.5 + 0.004), foot - 0.02, foot - 0.02, true)


## The door you came in by, shut again.
func loading_door() -> void:
	var c := Vector2i(0, 11)
	var i := walls.at(c)
	var m := walls.maker(c)
	var at := view.corner(1, 11.5)
	var wide := 4.4
	var tall := TALL - 0.34
	for j in 5:
		m.size(i, "door", Vector3(0.06, tall, wide / 5.0 - 0.03), at + Vector3(0.03, tall * 0.5, (j - 2) * wide / 5.0), 0.0, CUT - 0.10)
	for y: float in [0.30, 0.95]:
		m.size(i, "trim", Vector3(0.03, 0.10, wide - 0.2), at + Vector3(0.07, y, 0))
	for y: float in [1.62, 2.28]:
		m.size(i, "trim", Vector3(0.03, 0.10, wide - 0.2), at + Vector3(0.07, y, 0), 1.0, 1.05, true)
	m.size(i, "trim", Vector3(0.20, 0.16, wide + 0.44), at + Vector3(0.06, tall + 0.05, 0), CUT - 0.10, CUT - 0.06, true)
	for s: float in [-1.0, 1.0]:
		m.size(i, "trim", Vector3(0.24, tall + 0.10, 0.24), at + Vector3(0.06, (tall + 0.10) * 0.5, s * (wide * 0.5 + 0.10)), 0.0, CUT + 0.10)
		m.size(i, view._tube_glow, Vector3(0.03, 1.9, 0.05), at + Vector3(0.19, 1.45, s * (wide * 0.5 + 0.10)), 0.30, 1.20)


## The beam the bars of a cell go up into, from p to q. Which part it is.
func bars(p: Vector3, q: Vector3, c: Vector2i, beside: Array, z: String) -> int:
	var i := walls.bars(beside)
	var m := walls.maker(c)
	var u := (q - p).normalized()
	var o := Vector3(u.z, 0, u.x).abs()
	var foot := CUT - 0.02
	m.box(i, "trim", p - o * 0.14 + _up(TALL - 0.40), q + o * 0.14 + _up(TALL - 0.02), foot, foot, true)
	for s: float in [-1.0, 1.0]:
		m.box(i, view.pane(z), p + u * 0.1 + o * s * 0.14 + _up(TALL - 0.045), q - u * 0.1 + o * s * 0.156 + _up(TALL - 0.004), foot, foot, true)
	return i


# ================================================================ the stairs

## Up to General Renn: wide steps between two sloping walls with a line of
## light in the rail, into a stairwell as high as the walls. All of it folds to
## a black block with an edge round it when it is in the way.
func stairs(step: Vector2, steps: int) -> void:
	var r := ColdMaps.STAIRS
	var i := walls.at(r.position)
	var m := walls.maker(ColdMaps.FOOT)
	m.also = STAIRS_LAYER
	var o := view.corner(r.position.x, r.position.y + r.size.y * 0.5)
	var wide := 3.6
	var long := r.size.x * CELL
	var deep := r.size.y * CELL
	var x0 := 0.30
	var glow: ShaderMaterial = view._tube_glow
	var top := steps * step.y
	var x1 := x0 + steps * step.x
	var low := func(y: float, to: float) -> float: return minf(y, to)
	var put := func(kind: Variant, a: Vector3, b: Vector3, to: float) -> void:
		m.box(i, kind, o + a, o + b, minf(a.y, to), minf(b.y, to))
	for j in steps:
		var h := (j + 1) * step.y
		var x := x0 + j * step.x
		put.call("dark", Vector3(x, 0, -wide * 0.5), Vector3(x + step.x + 0.02, h, wide * 0.5), FOLD - 0.12)
		put.call("trim", Vector3(x - 0.04, h - 0.028, -wide * 0.5), Vector3(x + step.x, h + 0.002, wide * 0.5), FOLD - 0.14)
		put.call(glow, Vector3(x - 0.042, h - 0.066, -wide * 0.5 + 0.25), Vector3(x - 0.03, h - 0.044, wide * 0.5 - 0.25), FOLD - 0.18)
	put.call("dark", Vector3(x1, 0, -wide * 0.5), Vector3(long, top, wide * 0.5), FOLD - 0.12)
	# (what it is folded to looks like the top of a wall: its ribs are inside the steps while it is up)
	var from := x0 + FOLD / step.y * step.x
	for j in 6:
		var x := lerpf(from, long - 0.16, (j + 0.5) / 6.0)
		m.box(i, "rib", o + Vector3(x - 0.025, FOLD - 0.42, -wide * 0.5 + 0.02), o + Vector3(x + 0.025, FOLD - 0.40, wide * 0.5 - 0.02), FOLD - 0.13, FOLD - 0.105)
	put.call("trim", Vector3(x1, top - 0.013, -wide * 0.5), Vector3(long, top + 0.017, wide * 0.5), FOLD - 0.14)
	# the walls beside them: their upper edge goes up with the steps
	var t := (deep - wide) * 0.5
	var turn := Basis(Vector3.BACK, atan2(step.y, step.x))
	var slope := step.length()
	for s: float in [-1.0, 1.0]:
		var z := s * (wide * 0.5 + t * 0.5)
		for j in steps:
			var a := Vector3(x0 + j * step.x, 0, z)
			var b := a + Vector3(step.x, 0, 0)
			var ya := 0.55 + j * step.y
			var yb := ya + step.y
			for w: float in [-1.0, 1.0]:
				var g := Vector3(0, 0, w * t * 0.5)
				m.face(i, "wall", [o + a + g, o + b + g, o + b + g + _up(yb), o + a + g + _up(ya)], Vector3(0, 0, w), [0.0, 0.0, low.call(yb, FOLD), low.call(ya, FOLD)], false, true)
			var mid := o + (a + b) * 0.5 + _up((ya + yb) * 0.5)
			m.lean(i, "trim", Transform3D(turn, mid + _up(0.01)), Vector3(slope + 0.006, 0.07, t + 0.03), FOLD + 0.03)
			m.lean(i, glow, Transform3D(turn, mid + _up(0.05) - Vector3(0, 0, s * (t * 0.5 - 0.04))), Vector3(slope + 0.004, 0.03, 0.04), FOLD + 0.045)
		put.call("trim", Vector3(0.01, 0, z - t * 0.5 - 0.01), Vector3(0.31, 0.95, z + t * 0.5 + 0.01), FOLD)
		# (the landing: as high as the walls of the building)
		put.call("wall", Vector3(x1, 0, z - t * 0.5), Vector3(long, TALL, z + t * 0.5), FOLD)
		put.call("trim", Vector3(x1 - 0.08, 0, z - t * 0.5 - 0.02), Vector3(x1 + 0.08, TALL + 0.02, z + t * 0.5 + 0.02), FOLD + 0.02)
		put.call("trim", Vector3(x1, TALL, z - t * 0.5 - 0.015), Vector3(long, TALL + 0.035, z + t * 0.5 + 0.015), FOLD + 0.03)
		put.call(glow, Vector3(x1 + 0.08, TALL + 0.03, z - s * (t * 0.5 - 0.04) - 0.02), Vector3(long, TALL + 0.05, z - s * (t * 0.5 - 0.04) + 0.02), FOLD + 0.045)
	# the back of the stairwell
	put.call("wall", Vector3(long - 0.16, 0, -deep * 0.5), Vector3(long, TALL, deep * 0.5), FOLD)
	put.call("trim", Vector3(long - 0.175, TALL, -deep * 0.5), Vector3(long + 0.015, TALL + 0.035, deep * 0.5), FOLD + 0.03)
	m.also = 0
	proxy(o + Vector3(long * 0.5, 0, 0), Vector3(long, TALL, deep))


# ================================================================ for the camera

## A box nobody sees: AimCam keeps out of it, bolts and droids' pieces go by
## what is drawn.
func proxy(foot: Vector3, size: Vector3) -> void:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	m.layers = 0
	ColdRooms.quiet(m)
	m.position = foot + _up(size.y * 0.5)
	m.set_meta("ground", true)
	view.v._scenery.add_child(m)
