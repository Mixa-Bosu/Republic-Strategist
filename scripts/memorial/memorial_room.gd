class_name MemorialRoom
extends RefCounted
## The memorial hall, behind the hangar's back wall in its port corner: five
## bays between steel frames, niches up both sides, and at the far end a window
## with a rifle and a helmet before it. In the hangar's own space, on its own
## light layer.
##
## This is what stands still. Who has which niche is MemorialWall's.

const DOOR_X := -15.0
const DOOR_W := 1.8
const DOOR_H := 2.6
const Z0 := ShipDecks.HG_BACK + 0.4             # the inside of the wall with the door
const LAYER := 13

const HALF := 2.05                              # from the middle to the fronts of the niches
const DEEP := 0.46                              # how far back they go
const FIRST := Z0 + 0.55                        # where the first bay begins
const BAY := 2.3
const BAYS := 5
const END := FIRST + BAY * BAYS
const BACK := END + 2.5                         # the wall with the window
const RIB := 0.40
const LOW := 2.86                               # where the roof begins to lean in
const TOP := 4.35
const CROWN := 0.85                             # half of its flat middle

const SIZE := 0.50                              # a niche's opening
const STEP := 0.60                              # from one to the next along the wall
const SILLS := [1.42, 2.06, 0.78]               # the rows, the first to be filled first
const COLS := 3
const EACH := COLS * BAYS * 2                   # niches in a row, both sides
const CROSS := Vector3(DOOR_X, 0, END + 1.05)

const WALL := Color("454d57")
const FRAME := Color("2b3139")
const DARK := Color("20252b")
const PALE := Color("6c757f")
const WARM := Color("ffd9a6")
const COOL := Color("cfe0ff")


## A bay's wall: x along it to the right as you face it, y up, +z out into the
## hall. `s`: 1 is on your left as you come in, -1 on your right.
static func side(k: int, s: float) -> Transform3D:
	return Transform3D(Basis(Vector3(0, 0, s), Vector3.UP, Vector3(-s, 0, 0)), Vector3(DOOR_X + s * HALF, 0, FIRST + (k + 0.5) * BAY))


static func places() -> int:
	return EACH * SILLS.size()


## Where the nth man's niche is: the middle of its sill, in the frame of its
## wall. They go from the window to the door, left and right in turn, the row at
## your eyes first.
static func niche(n: int) -> Transform3D:
	var along := (n % EACH) / 2
	var s := 1.0 if n % 2 == 0 else -1.0
	var k := BAYS - 1 - along / COLS
	var col := (along % COLS - 1) * -s
	return side(k, s) * Transform3D(Basis.IDENTITY, Vector3(col * STEP, SILLS[n / EACH], 0))


static func bay_of(n: int) -> int:
	return BAYS - 1 - (n % EACH) / 2 / COLS


static func _box(h: RangeKit.Heap, x: Transform3D, size: Vector3, at: Vector3, col: Color, turn := Basis.IDENTITY, casts := true) -> void:
	BrigKit.fine(h, ShipKit.box(size), x * Transform3D(turn, at), col, casts, true)


## A plate screwed to what's behind it.
static func _panel(h: RangeKit.Heap, x: Transform3D, size: Vector2, col: Color, o := {}) -> void:
	var d := {"high": 0.030, "round": 0.03, "screw_in": 0.04}
	d.merge(o, true)
	BrigKit.fine(h, LampKit.plate(size, d), x, col, true, true)


static func _plate(h: RangeKit.Heap, x: Transform3D, pts: Array, z: float, thick: float, col: Color, casts := true) -> void:
	BrigKit.fine(h, RangeKit.cut(PackedVector2Array(pts), thick), x * Transform3D(Basis.IDENTITY, Vector3(0, 0, z)), col, casts)


# ================================================================ the build

## Is this spot in there? (The hangar's x and z; whatever height.)
static func has(p: Vector3) -> bool:
	return p.z > ShipDecks.HG_BACK + 0.2 and p.x < DOOR_X + HALF + 0.6


## Its door and where you can't walk. What's behind the door takes a moment to
## make, so that waits until somebody will see it (`fill`).
static func build(deck: Node3D, info: Dictionary) -> void:
	var root := Node3D.new()
	root.name = "Memorial"
	deck.add_child(root)
	info.memorial = root
	front(deck, info)
	var at := Vector3(DOOR_X, 0, ShipDecks.HG_BACK + 0.11)
	var leaves := ShipKit.door(deck, root, "Reactor", at, DOOR_W, Color("59626d"), Color("59626d"), WARM, 1 | 1 << (LAYER - 1))
	info.memorial_door = {"leaves": leaves, "at": RoomDressing._xf(deck, Transform3D(Basis.IDENTITY, Vector3(DOOR_X, 0, ShipDecks.HG_BACK))).origin}
	info.memorial_stops = _stops(deck.position.y)
	_solids(info)
	RoomDressing._set_layer(root, LAYER)


static func fill(info: Dictionary) -> void:
	var root: Node3D = info.memorial
	if root.has_node("Deck"):
		return
	hall(root)
	RoomDressing._set_layer(root, LAYER)
	for l: Light3D in root.find_children("*", "Light3D", true, false):
		l.light_cull_mask = 1 << (LAYER - 1)


## Where the crew stand in there: two before the rifle, one at the window, the
## rest at a niche.
static func _stops(y: float) -> Array:
	var out := []
	var at := func(x: float, z: float) -> Vector3: return Vector3(DOOR_X + x, y, z)
	for e in [["before the rifle", at.call(-0.34, CROSS.z - 1.62), at.call(0, CROSS.z)], ["by the rifle", at.call(0.72, CROSS.z - 1.86), at.call(0, CROSS.z)], ["the hall's window", at.call(-1.22, BACK - 0.95), at.call(-0.9, BACK + 6.0)],
			["the first niches", at.call(0.80, FIRST + 4.62 * BAY), at.call(HALF, FIRST + 4.62 * BAY)], ["the niches on the right", at.call(-0.80, FIRST + 3.55 * BAY), at.call(-HALF, FIRST + 3.55 * BAY)],
			["the niches on the left", at.call(0.80, FIRST + 2.40 * BAY), at.call(HALF, FIRST + 2.40 * BAY)]]:
		out.append({"name": e[0], "room": "memorial", "deck": "hangar", "at": e[1], "face": e[2], "kind": "stand"})
	return out


const FRONT_W := 2.05              # half of the steel round the door in the hangar
const FRONT_H := 3.95

## Its door in the hangar: dark steel round it, a row of short lamps down each side, the name over it.
static func front(bay: Node3D, info: Dictionary) -> void:
	var root := Node3D.new()
	root.name = "MemorialWhole"
	bay.add_child(root)
	info.memorial_whole = root           # (not there until it's built: WorksSite)
	var h := RangeKit.Heap.new([])
	var T := Transform3D(Basis.IDENTITY, Vector3(DOOR_X, 0, ShipDecks.HG_BACK - 0.16))
	var hole := 1.27
	var over := 2.98
	_plate(h, T, [Vector2(-FRONT_W, 0), Vector2(-FRONT_W, FRONT_H - 0.55), Vector2(-FRONT_W + 0.75, FRONT_H), Vector2(FRONT_W - 0.75, FRONT_H), Vector2(FRONT_W, FRONT_H - 0.55), Vector2(FRONT_W, 0),
		Vector2(hole, 0), Vector2(hole, over - 0.34), Vector2(hole - 0.34, over), Vector2(-hole + 0.34, over), Vector2(-hole, over - 0.34), Vector2(-hole, 0)], -0.12, 0.24, FRAME)
	for s in [-1.0, 1.0]:
		var px: float = s * (FRONT_W + hole) / 2.0
		_box(h, T, Vector3(0.56, 0.22, 0.34), Vector3(px, 0.11, -0.16), DARK)
		_panel(h, T * Transform3D(Basis(Vector3.UP, PI), Vector3(px, 1.72, -0.235)), Vector2(0.50, 2.66), WALL)
		h.add(LampKit.upright(1.30, WARM, 1.1, {"bar": 0.20, "throw": 0.20, "edge": Vector2(0.24, 1.3)}), T * Transform3D(Basis(Vector3.UP, PI), Vector3(px, 1.72, -0.262)), null, false)
	_box(h, T, Vector3(FRONT_W * 2.0 - 1.2, 0.09, 0.34), Vector3(0, FRONT_H - 0.02, -0.14), PALE)
	h.done(root)
	ShipKit.board(root, "Board12", "MEMORIAL", T * Vector3(0, 3.42, -0.27), 0.0, WARM, 2.0)
	for s in [-1.0, 1.0]:
		RoomDressing._solid(info, Transform3D(Basis.IDENTITY, T * Vector3(s * (DOOR_W / 2.0 + FRONT_W) / 2.0, 0, -0.10)), Vector3(FRONT_W - DOOR_W / 2.0, 0, 0.44))


## Where you can't walk in there.
static func _solids(info: Dictionary) -> void:
	var put := func(x0: float, x1: float, z0: float, z1: float) -> void:
		RoomDressing._solid(info, Transform3D(Basis.IDENTITY, Vector3((x0 + x1) / 2.0, 0, (z0 + z1) / 2.0)), Vector3(x1 - x0, 0, z1 - z0))
	for s in [-1.0, 1.0]:
		var a: float = DOOR_X + s * (HALF - 0.16)
		var b: float = DOOR_X + s * (HALF + 0.6)
		put.call(minf(a, b), maxf(a, b), Z0 - 0.3, BACK + 0.4)
		a = DOOR_X + s * DOOR_W / 2.0
		put.call(minf(a, b), maxf(a, b), Z0 - 0.4, Z0 + 0.02)
	put.call(DOOR_X - HALF, DOOR_X + HALF, BACK - 0.20, BACK + 0.4)
	put.call(CROSS.x - 0.56, CROSS.x + 0.56, CROSS.z - 0.56, CROSS.z + 0.56)


static func hall(root: Node3D) -> void:
	var cuts := range(BAYS).map(func(k: int) -> float: return FIRST + (k + 1) * BAY)
	# (each in pieces of its own: a mesh is lit by eight lamps at the most)
	var deck := RangeKit.Heap.new(cuts)
	var over := RangeKit.Heap.new(cuts)
	_floor(deck)
	_front(over)
	_end(over, root)
	_cross(deck, root)
	for k in BAYS:
		_roof(over, FIRST + (k + 0.5) * BAY, BAY - RIB, 1.0)
	for k in BAYS + 1:
		_rib(over, FIRST + k * BAY)
	_put(deck, root, "Deck")
	_put(over, root, "Frames")
	for s in [-1.0, 1.0]:
		var h := RangeKit.Heap.new(cuts)
		for k in BAYS:
			_wall(h, side(k, s))
			_word(h, side(k, s), WORDS[k if s > 0.0 else BAYS - 1 - k])
		_put(h, root, "Left" if s > 0.0 else "Right")
	_light(root)


static func _put(h: RangeKit.Heap, root: Node3D, called: String) -> void:
	var n := Node3D.new()
	n.name = called
	root.add_child(n)
	h.done(n)


## One word of it over each bay: down the left wall as you walk in, and down the
## other as you walk out.
const WORDS := ["NOT GONE", "MERELY", "MARCHING", "FAR", "AWAY"]

static func _word(h: RangeKit.Heap, x: Transform3D, text: String) -> void:
	var t := TextMesh.new()
	var f := FontVariation.new()
	f.base_font = Engraving.font(600)
	f.spacing_glyph = 7
	t.font = f
	t.font_size = 72
	t.text = text
	t.pixel_size = 0.125 / (72.0 * 0.70)
	t.depth = 0.014
	t.curve_step = 1.0
	BrigKit.fine(h, t, x * Transform3D(Basis.IDENTITY, Vector3(0, (LOW + 2.56) / 2.0 - 0.005, 0.006)), Color("b9b4a6"), false)


static func _floor(h: RangeKit.Heap) -> void:
	var tmp := Node3D.new()
	var z := Z0 - 0.4
	while z < BACK:
		var to := minf(z + BAY, BACK + 0.2)
		ShipKit.deck(tmp, "Platform_Metal2", Vector2(DOOR_X - HALF - 0.1, z), Vector2(DOOR_X + HALF + 0.1, to), 0.0, "war_deck", 1.45)
		z = to
	h.take(tmp)
	# down the middle: smooth plates between two rows of lamps
	for k in BAYS:
		_box(h, Transform3D.IDENTITY, Vector3(1.36, 0.024, BAY - 0.03), Vector3(DOOR_X, -0.007, FIRST + (k + 0.5) * BAY), FRAME, Basis.IDENTITY, false)
		for s in [-1.0, 1.0]:
			LampKit.path(h, Transform3D.IDENTITY, Vector3(DOOR_X + s * 0.78, 0.012, FIRST + k * BAY), Vector3(DOOR_X + s * 0.78, 0.012, FIRST + (k + 1) * BAY), WARM, 0.55, {"step": 1.15, "bar": Vector2(0.20, 0.020), "throw": 0.20})


## One bay's wall: a plinth, three rows of niches, the band over them.
static func _wall(h: RangeKit.Heap, x: Transform3D) -> void:
	var w := BAY - RIB
	var b := func(size: Vector3, at: Vector3, col: Color) -> void: _box(h, x, size, at, col)
	b.call(Vector3(BAY, LOW + 0.2, 0.08), Vector3(0, LOW / 2.0, -DEEP - 0.04), DARK)
	# the foot, set back, and the plates over it
	b.call(Vector3(w, 0.10, 0.10), Vector3(0, 0.05, -0.03), DARK)
	b.call(Vector3(w, 0.56, DEEP), Vector3(0, 0.36, -DEEP / 2.0 + 0.02), FRAME)
	for c in COLS:
		_panel(h, x * Transform3D(Basis.IDENTITY, Vector3((c - 1) * STEP, 0.355, 0.018)), Vector2(STEP - 0.035, 0.44), WALL, {"round": 0.02, "screw_in": 0.026})
	b.call(Vector3(w, 0.05, DEEP + 0.11), Vector3(0, 0.625, -DEEP / 2.0 + 0.055), PALE)
	# the shelves, and what stands between them
	for y: float in SILLS:
		b.call(Vector3(w, 0.14, DEEP), Vector3(0, y - 0.07, -DEEP / 2.0), WALL)
		for c in COLS:
			BrigKit.fine(h, _bezel(), x * Transform3D(Basis.IDENTITY, Vector3((c - 1) * STEP, y + SIZE / 2.0, 0)), FRAME, true, true)
	b.call(Vector3(w, LOW - 2.56, DEEP), Vector3(0, (LOW + 2.56) / 2.0, -DEEP / 2.0), WALL)
	for c in [-1.5, -0.5, 0.5, 1.5]:
		b.call(Vector3(STEP - SIZE, 2.0, DEEP - 0.014), Vector3(c * STEP, 1.6, -DEEP / 2.0 - 0.007), WALL)
	b.call(Vector3(w, 0.07, DEEP + 0.16), Vector3(0, LOW + 0.005, -DEEP / 2.0 + 0.08), PALE)


static var _edge: ArrayMesh
## The rim of a niche, its corners round.
static func _bezel() -> ArrayMesh:
	if _edge == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		LampKit._loft(st, Vector2.ZERO, Vector2.ONE * (SIZE / 2.0 + 0.014), 0.062, [[0.0, -0.002], [0.0, 0.010], [0.004, 0.014], [0.026, 0.014], [0.031, 0.009], [0.036, -0.10]])
		st.index()
		_edge = st.commit()
	return _edge


## The roof over `long` metres of it: two leaning plates a side, the flat middle
## with a lamp in it.
static func _roof(h: RangeKit.Heap, z: float, long: float, glow: float) -> void:
	for s in [-1.0, 1.0]:
		var x := Transform3D(Basis(Vector3(0, 0, s), Vector3.UP, Vector3(-s, 0, 0)), Vector3(DOOR_X + s * HALF, 0, z))
		var a := Vector3(0, LOW + 0.04, 0.02)
		var b := Vector3(0, TOP, HALF - CROWN)
		var up := (b - a).normalized()
		var turn := Basis(Vector3.RIGHT, up, Vector3.RIGHT.cross(up))
		var tall := a.distance_to(b)
		_box(h, x, Vector3(long + RIB, tall + 0.3, 0.10), (a + b) / 2.0, DARK, turn)
		for i in 2:
			var at := a.lerp(b, 0.25 + i * 0.5) + turn.z * 0.065
			_panel(h, x * Transform3D(turn, at), Vector2(long - 0.05, tall / 2.0 - 0.05), WALL.darkened(0.12))
		# (the lamp that looks down on the niches over there)
		if glow > 0.0:
			_can(h, x * Transform3D(Basis.IDENTITY, b + Vector3(0, -0.10, 0.30)), x.basis * Vector3(0, -2.5, -1.85).normalized())
	_box(h, Transform3D.IDENTITY, Vector3(CROWN * 2.0 + 0.2, 0.10, long + RIB), Vector3(DOOR_X, TOP + 0.07, z), DARK)
	_panel(h, Transform3D(Basis(Vector3.BACK, Vector3.LEFT, Vector3.DOWN), Vector3(DOOR_X, TOP + 0.022, z)), Vector2(long - 0.05, CROWN * 2.0 - 0.12), FRAME, {"high": 0.024})
	if glow > 0.0:
		h.add(LampKit.pane(Vector2(1.15, 0.10), COOL, 1.5 * glow, {"high": 0.02, "throw": 0.30, "strong": 0.14}), Transform3D(Basis(Vector3.BACK, Vector3.LEFT, Vector3.DOWN), Vector3(DOOR_X, TOP - 0.004, z)), null, false)


## A small spot lamp on its arm, looking along `way`.
static func _can(h: RangeKit.Heap, x: Transform3D, way: Vector3) -> void:
	var t := Basis(Quaternion(Vector3.UP, -way))
	var at := Transform3D(t, x.origin)
	BrigKit.rod(h, Transform3D.IDENTITY, x.origin, x.origin + Vector3(0, 0.12, 0), 0.012, FRAME, 8)
	h.add(RangeKit.round_bar(0.050, 0.15, 20), at, BrigKit.m(DARK))
	h.add(RangeKit.round_bar(0.058, 0.02, 20), at * Transform3D(Basis.IDENTITY, Vector3(0, -0.075, 0)), BrigKit.m(FRAME))
	h.add(LampKit.stud(0.034, WARM, 2.4, {"throw": 0.0}), Transform3D(Basis(Quaternion(Vector3.BACK, way)), x.origin + way * 0.080), null, false)


## What the hall's section is, from one foot over the top to the other, `out`
## metres outside the walls.
static func _section(out: float, foot := 0.0) -> Array:
	var k := out * 0.42
	return [Vector2(-HALF - out, foot), Vector2(-HALF - out, LOW + k), Vector2(-CROWN - k, TOP + out), Vector2(CROWN + k, TOP + out), Vector2(HALF + out, LOW + k), Vector2(HALF + out, foot)]


static func _arch(h: RangeKit.Heap, z: float, a: float, b: float, thick: float, col: Color) -> void:
	var inner := _section(a)
	inner.reverse()
	_plate(h, Transform3D(Basis.IDENTITY, Vector3(DOOR_X, 0, z)), _section(b) + inner, 0.0, thick, col)


## A frame that holds it up: a web between two flanges, knees, feet.
static func _rib(h: RangeKit.Heap, z: float) -> void:
	_arch(h, z, -0.14, 0.50, RIB - 0.20, FRAME.lightened(0.04))
	_arch(h, z, -0.20, -0.14, RIB, FRAME.lightened(0.10))
	var T := Transform3D(Basis.IDENTITY, Vector3(DOOR_X, 0, z))
	for s in [-1.0, 1.0]:
		_box(h, T, Vector3(0.30, 0.16, RIB + 0.10), Vector3(s * (HALF - 0.09), 0.08, 0), DARK)
		_box(h, T, Vector3(0.27, 0.06, RIB + 0.05), Vector3(s * (HALF - 0.10), 0.19, 0), PALE)
		for d in [-1.0, 1.0]:
			# (a plate over each knee, screwed through)
			for e in [[LOW - 0.04, HALF - 0.055], [TOP - 0.02, CROWN - 0.02]]:
				var at := Vector3(s * float(e[1]), float(e[0]), d * (RIB / 2.0 - 0.095))
				for q in 5:
					var a := q * TAU / 5.0 + 0.3
					h.add(RangeKit.round_bar(0.014, 0.014, 6), T * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), at + Vector3(cos(a) * 0.052, sin(a) * 0.052, d * 0.005)), BrigKit.m(PALE), false)


## The wall you come in by.
static func _front(h: RangeKit.Heap) -> void:
	var T := Transform3D(Basis.IDENTITY, Vector3(DOOR_X, 0, Z0))
	var d := DOOR_W / 2.0
	for s in [-1.0, 1.0]:
		_box(h, T, Vector3(HALF + 0.5 - d, TOP + 0.4, 0.2), Vector3(s * (HALF + 0.5 + d) / 2.0, TOP / 2.0 + 0.2, -0.1), DARK)
		_box(h, T, Vector3(0.2, LOW + 0.3, FIRST - Z0 + 0.1), Vector3(s * (HALF + 0.12), LOW / 2.0, (FIRST - Z0) / 2.0), DARK)
		_panel(h, T * Transform3D(Basis.IDENTITY, Vector3(s * (HALF + d + 0.02) / 2.0, DOOR_H / 2.0 + 0.05, 0.012)), Vector2(HALF - d - 0.42, DOOR_H - 0.2), WALL)
	_box(h, T, Vector3(DOOR_W, TOP + 0.4 - DOOR_H, 0.2), Vector3(0, (TOP + 0.4 + DOOR_H) / 2.0, -0.1), DARK)
	_roof(h, (Z0 + FIRST) / 2.0, FIRST - Z0, 0.0)


const ENDS := BACK - END - RIB / 2.0                  # how long the walls beside the window are
const SLAB := Vector2(ENDS / 4.0 - 0.05, LOW - 0.76)  # a plate on them

## The plates beside the window, four a side: the middle of each, z out of it.
static func by_window() -> Array:
	var out := []
	for s in [1.0, -1.0]:
		var x := Transform3D(Basis(Vector3(0, 0, s), Vector3.UP, Vector3(-s, 0, 0)), Vector3(DOOR_X + s * HALF, (LOW + 0.65) / 2.0 - 0.02, BACK - ENDS / 2.0))
		for c in 4:
			out.append(x * Transform3D(Basis.IDENTITY, Vector3((c - 1.5) * ENDS / 4.0, 0, 0)))
	return out


const WIN := 1.58                 # half of the window
const WIN_LOW := 0.72
const WIN_KNEE := 2.72
const WIN_TOP := 3.98
const WIN_CROWN := 0.70

## The far end: no niches, and a window as high as the hall.
static func _end(h: RangeKit.Heap, root: Node3D) -> void:
	var z0 := END + RIB / 2.0
	var mid := (z0 + BACK) / 2.0
	var long := BACK - z0
	for s in [-1.0, 1.0]:
		var x := Transform3D(Basis(Vector3(0, 0, s), Vector3.UP, Vector3(-s, 0, 0)), Vector3(DOOR_X + s * HALF, 0, mid))
		_box(h, x, Vector3(long + 0.5, LOW + 0.3, 0.10), Vector3(0, LOW / 2.0, -0.05), DARK)
		_box(h, x, Vector3(long, 0.05, 0.16), Vector3(0, 0.625, 0.06), PALE)
		_box(h, x, Vector3(long, 0.07, 0.20), Vector3(0, LOW + 0.005, 0.08), PALE)
		_panel(h, x * Transform3D(Basis.IDENTITY, Vector3(0, 0.32, 0.0)), Vector2(long - 0.06, 0.52), WALL, {"round": 0.02, "screw_in": 0.03})
	for x: Transform3D in by_window():
		_panel(h, x, SLAB, WALL.darkened(0.08), {"round": 0.02, "screw_in": 0.03})
	_roof(h, mid, long, 0.0)
	var T := Transform3D(Basis.IDENTITY, Vector3(DOOR_X, 0, BACK))
	var hole := [Vector2(WIN, 0), Vector2(WIN, WIN_KNEE), Vector2(WIN_CROWN, WIN_TOP), Vector2(-WIN_CROWN, WIN_TOP), Vector2(-WIN, WIN_KNEE), Vector2(-WIN, 0)]
	_plate(h, T, _section(0.5) + hole, 0.10, 0.24, FRAME)
	_box(h, T, Vector3(WIN * 2.0 + 0.04, WIN_LOW, 0.24), Vector3(0, WIN_LOW / 2.0, 0.10), FRAME)
	# its frame, the sill, the bars
	var at := func(o: float) -> Array: return [Vector2(-WIN - o, WIN_LOW), Vector2(-WIN - o, WIN_KNEE + o * 0.42), Vector2(-WIN_CROWN - o * 0.42, WIN_TOP + o), Vector2(WIN_CROWN + o * 0.42, WIN_TOP + o), Vector2(WIN + o, WIN_KNEE + o * 0.42), Vector2(WIN + o, WIN_LOW)]
	var inner: Array = at.call(-0.04)
	inner.reverse()
	_plate(h, T, (at.call(0.10) as Array) + inner, -0.02, 0.10, PALE)
	_box(h, T, Vector3(WIN * 2.0 + 0.44, 0.07, 0.34), Vector3(0, WIN_LOW - 0.02, -0.06), PALE)
	for s in [-1.0, 1.0]:
		_box(h, T, Vector3(0.07, WIN_TOP - WIN_LOW, 0.12), Vector3(s * 0.56, (WIN_TOP + WIN_LOW) / 2.0, 0.05), FRAME)
	_box(h, T, Vector3(WIN * 2.0, 0.07, 0.11), Vector3(0, WIN_KNEE, 0.05), FRAME)
	for c in 3:
		_panel(h, T * Transform3D(Basis(Vector3.UP, PI), Vector3((c - 1) * 1.17, WIN_LOW / 2.0 - 0.03, -0.018)), Vector2(1.10, WIN_LOW - 0.16), WALL, {"round": 0.02, "screw_in": 0.03})
	var pane := MeshInstance3D.new()
	pane.name = "Glass"
	pane.mesh = RangeKit.cut(PackedVector2Array([Vector2(-WIN, WIN_LOW)] + hole.slice(1, 5).map(func(p: Vector2) -> Vector2: return Vector2(-p.x, p.y)) + [Vector2(WIN, WIN_LOW)]), 0.01)
	pane.material_override = _glass()
	pane.transform = T * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.08))
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(pane)


static func _glass() -> StandardMaterial3D:
	var g := StandardMaterial3D.new()
	g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	g.albedo_color = Color(0.45, 0.62, 0.85, 0.07)
	g.metallic = 0.4
	g.roughness = 0.06
	return g


const BLOCK := 0.40                # how high the block under the rifle is
const HAT_Y := 1.33                # and the rim of the helmet on it

## A rifle stood on its muzzle in a block of steel. (The helmet on it comes with
## the others: MemorialWall.)
static func _cross(h: RangeKit.Heap, root: Node3D) -> void:
	var T := Transform3D(Basis.IDENTITY, CROSS)
	BrigKit.fine(h, BrigKit.arc([Vector2(0.62, 0.0), Vector2(0.62, 0.09), Vector2(0.58, 0.12), Vector2(0.0, 0.12)], 22.5, 382.5, 8, true), T, FRAME, true, true)
	BrigKit.fine(h, BrigKit.arc([Vector2(0.40, 0.12), Vector2(0.34, BLOCK - 0.03), Vector2(0.31, BLOCK), Vector2(0.0, BLOCK)], 22.5, 382.5, 8, true), T, WALL, true, true)
	var gun := Guns.model("dc15a")
	if gun != null:
		gun.name = "Rifle"
		root.add_child(gun)
		var box := Models.bounds(gun, Transform3D.IDENTITY)
		gun.transform = T * Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0, BLOCK - 0.12 - box.position.z, box.get_center().y))


# ================================================================ its light

static func _light(root: Node3D) -> void:
	for k in BAYS:
		for s in [-1.0, 1.0]:
			var x := side(k, s)
			var l := ShipKit.spot(root, x * Vector3(0, TOP - 0.16, HALF - CROWN + 0.36), x * Vector3(0, 1.42, -0.12), WARM, 4.2, 34.0, 4.6)
			l.spot_attenuation = 0.8
			l.spot_angle_attenuation = 0.7
	for z in [FIRST + BAY * 0.9, FIRST + BAY * 3.4]:
		var l := ShipKit.lamp(root, Vector3(DOOR_X, 3.3, z), Color("b4c6e6"), 1.0, 7.5, false)
		l.light_specular = 0.0
	var cross := ShipKit.spot(root, CROSS + Vector3(-0.55, TOP - 0.25, -1.9), CROSS + Vector3(0, 0.95, 0), WARM, 5.0, 17.0, 5.5)
	cross.spot_attenuation = 0.8
	cross.spot_angle_attenuation = 1.4
	cross.name = "Cross"
	# the stars', through the window and down the middle
	var star := ShipKit.spot(root, Vector3(DOOR_X + 0.45, 4.55, BACK + 5.0), Vector3(DOOR_X, 2.2, BACK), Color("a9c6ff"), 7.0, 24.0, 24.0, true)
	star.name = "Star"
	star.spot_attenuation = 0.35
	star.shadow_blur = 1.8
	star.shadow_bias = 0.07
	star.shadow_normal_bias = 3.0
	star.distance_fade_enabled = false
	ShipKit.probe(root, Vector3(DOOR_X, TOP / 2.0, (Z0 + BACK) / 2.0), Vector3(HALF * 2.0 + 1.2, TOP + 0.4, BACK - Z0 + 0.4), Color("7d8ba3"), 0.34)


## Its lamps turned down, 1 = as they always burn. The stars and the lamp on the
## rifle stay.
static func dim(info: Dictionary, k: float) -> void:
	for l: Light3D in (info.memorial as Node3D).find_children("*", "Light3D", true, false):
		if l.get_parent() == info.memorial and not String(l.name) in ["Star", "Cross"]:
			if not l.has_meta("full"):
				l.set_meta("full", l.light_energy)
			l.light_energy = float(l.get_meta("full")) * k


## Its lamps light nothing else, and no other room's lamps light it.
static func own_light(deck: Node3D, info: Dictionary) -> void:
	for lt: Light3D in deck.find_children("*", "Light3D", true, false):
		if (info.memorial as Node3D).is_ancestor_of(lt):
			lt.light_cull_mask = 1 << (LAYER - 1)
		else:
			lt.light_cull_mask &= ~(1 << (LAYER - 1))
	info.memorial.visible = false
