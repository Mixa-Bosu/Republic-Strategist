class_name RunTube
extends Node3D
## A thermal detonator as a clone carries it: the canister on the back of his
## belt. It lies along x, the switch in its cap at +x, its ribs to +z.

const R := 0.0212
const HALF := 0.066
const GRIPS := 0.0475            ## the two clamps it sits in, from its middle
const FOOT := 0.0290             ## how far its middle stands off the belt
const PRESSED := 0.0016          ## metres the switch goes in

static var _made := {}
static var _paints := {}

var _lamps: Array[MeshInstance3D] = []
var _switch: Node3D


static func make(up: Node3D) -> RunTube:
	var t := RunTube.new()
	t.name = "Tube"
	t._build()
	up.add_child(t)
	return t


## The two clamps it's held by, and what they are fixed to a belt with: in the
## same place as the canister in them.
static func clamps(up: Node3D) -> Node3D:
	var n := Node3D.new()
	n.name = "Clamps"
	for s: float in [-1.0, 1.0]:
		_shows(n, "clamp", _clamp, _paint("steel")).position.x = s * GRIPS
	up.add_child(n)
	return n


## Its lamps: out, or lit.
func lit(on: bool) -> void:
	for l in _lamps:
		l.material_override = _paint("lit" if on else "out")


## The switch: 0 out, 1 all the way in.
func pressed(k: float) -> void:
	_switch.position.x = -PRESSED * k


func _build() -> void:
	_shows(self, "shell", _shell, _paint("white"))
	_shows(self, "dark", _dark, _paint("steel"))
	_switch = Node3D.new()
	add_child(_switch)
	_shows(_switch, "switch", _turns, _paint("white"))
	_lamps = [_shows(_switch, "knob", _knob, _paint("out")), _shows(self, "window", _window, _paint("out"))]


static func _paint(called: String) -> Material:
	if not _paints.has(called):
		match called:
			"white":
				_paints.white = RunHands._paint(3.1, 0.30)
			"steel":
				_paints.steel = LiveSet.worn(Color("33363a"), 0.4, 0.55, 0.45, 0.7, 0.0, true)
			"out":
				_paints.out = Models.mat(Color("4a1512"), 0.1, 0.3)
			"lit":
				_paints.lit = Models.glow(Color("ff3a2a"), 1.0)
	return _paints[called]


static func _shows(up: Node3D, called: String, how: Callable, paint: Material) -> MeshInstance3D:
	if not _made.has(called):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		how.call(st)
		st.index()
		_made[called] = st.commit()
	var m := MeshInstance3D.new()
	m.mesh = _made[called]
	m.material_override = paint
	up.add_child(m)
	return m


# ================================================================ its parts

## Points of an outline: along it, how far out, how deep in a groove, how much
## of an edge.
static func _shell(st: SurfaceTool) -> void:
	var line := []
	for s: float in [-1.0, 1.0]:
		var half := [[HALF - 0.0040, 0.0164, 0.9, 0.0], [HALF - 0.0004, 0.0168, 0.2, 0.3], [HALF, 0.0172, 0.0, 0.5], [HALF, 0.0184, 0.0, 0.0], [HALF, 0.0192, 0.0, 0.5],
			[HALF - 0.0006, 0.0204, 0.0, 0.75], [HALF - 0.0020, 0.0214, 0.0, 0.4], [HALF - 0.0040, R + 0.0004, 0.0, 0.0], [0.0434, R + 0.0004, 0.0, 0.2],
			[0.0430, R + 0.0001, 0.1, 0.8], [0.0427, R - 0.0014, 1.0, 0.0], [0.0407, R - 0.0014, 1.0, 0.0], [0.0404, R - 0.0002, 0.1, 0.8], [0.0400, R, 0.0, 0.3]]
		if s < 0.0:
			for p: Array in half:
				line.append([-float(p[0]), p[1], p[2], p[3]])
		else:
			half.reverse()
			line.append_array(half)
	_round(st, line, 0.0, TAU, 56)
	for i in 7:
		var a := -0.0375 + 0.0044 * i
		var b := a + (0.0028 if i < 6 else 0.0056)
		_round(st, [[a - 0.0003, R - 0.0004, 0.7, 0.0], [a, R + 0.0009, 0.0, 0.6], [a + 0.0004, R + 0.0014, 0.0, 0.5], [(a + b) * 0.5, R + 0.0014, 0.0, 0.0], [b - 0.0004, R + 0.0014, 0.0, 0.5], [b, R + 0.0009, 0.0, 0.6], [b + 0.0003, R - 0.0004, 0.7, 0.0]], -0.60, 0.60, 14)


## What lies deep in both its ends.
static func _dark(st: SurfaceTool) -> void:
	var deep := HALF - 0.0036
	_round(st, [[-deep, 0.0, 0.0, 0.0], [-deep, 0.0167, 0.0, 0.0]], 0.0, TAU, 40)
	_round(st, [[deep, 0.0167, 0.0, 0.0], [deep, 0.0, 0.0, 0.0]], 0.0, TAU, 40)
	# (a bolt with six sides at the far end)
	_round(st, [[-deep - 0.0026, 0.0, 0.0, 0.0], [-deep - 0.0026, 0.0062, 0.0, 0.0], [-deep - 0.0020, 0.0072, 0.0, 0.0], [-deep, 0.0072, 0.0, 0.0]], 0.0, TAU, 6, true)


## The switch: a round plate, a bar across it to turn it by.
static func _turns(st: SurfaceTool) -> void:
	var low := HALF - 0.0040
	_round(st, [[low, 0.0142, 0.6, 0.0], [low + 0.0016, 0.0142, 0.1, 0.2], [low + 0.0022, 0.0136, 0.0, 0.9], [low + 0.0022, 0.0, 0.0, 0.0]], 0.0, TAU, 40)
	var x := Transform3D(Basis(Vector3.RIGHT, 0.95), Vector3(low + 0.0020, 0, 0))
	_block(st, x, [Vector2(-0.0132, -0.0016), Vector2(0.0132, -0.0016), Vector2(0.0132, 0.0016), Vector2(-0.0132, 0.0016)], 0.0026, 0.0005)
	# (two notches in its edge)
	for a: float in [2.3, -0.75]:
		var y := Transform3D(Basis(Vector3.RIGHT, a), Vector3(low + 0.0021, 0, 0))
		_block(st, y, [Vector2(-0.0030, 0.0104), Vector2(0.0030, 0.0104), Vector2(0.0024, 0.0126), Vector2(-0.0024, 0.0126)], 0.0004, 0.0001, 1.0)


static func _knob(st: SurfaceTool) -> void:
	var low := HALF - 0.0020
	_round(st, [[low, 0.0030, 0, 0], [low + 0.0024, 0.0030, 0, 0], [low + 0.0032, 0.0024, 0, 0], [low + 0.0035, 0.0012, 0, 0], [low + 0.0036, 0.0, 0, 0]], 0.0, TAU, 20, false, Vector3(0, -0.0052, 0.0052))


static func _window(st: SurfaceTool) -> void:
	for a: float in [0.0, PI]:
		_round(st, [[0.0268, R - 0.0002, 0, 0], [0.0271, R + 0.0005, 0, 0], [0.0337, R + 0.0005, 0, 0], [0.0340, R - 0.0002, 0, 0]], a - 0.075, a + 0.075, 4)


## One clamp: a ring that is open at the top, where the canister goes in, and
## the foot it stands on.
static func _clamp(st: SurfaceTool) -> void:
	var w := 0.0036
	var i := R + 0.0008
	var o := i + 0.0036
	_round(st, [[-w, i, 0, 0], [-w, o - 0.0006, 0, 0], [-w + 0.0006, o, 0, 0], [w - 0.0006, o, 0, 0], [w, o - 0.0006, 0, 0], [w, i, 0, 0], [-w, i, 0, 0]], 1.75, TAU + 0.62, 48)
	# (a lip at each end of it)
	for a: float in [1.75, 0.62]:
		var x := Transform3D(Basis(Vector3.RIGHT, -a), Vector3(-w, 0, 0))
		var s := 1.0 if a > 1.0 else -1.0
		_block(st, x, [Vector2(0.0, i), Vector2(0.0034 * s, i + 0.0014), Vector2(0.0040 * s, o + 0.0018), Vector2(0.0, o)] if s < 0.0 else [Vector2(0.0, o), Vector2(0.0040, o + 0.0018), Vector2(0.0034, i + 0.0014), Vector2(0.0, i)], w * 2.0, 0.0004)
	_block(st, Transform3D(Basis.IDENTITY, Vector3(-w - 0.0008, 0, 0)), [Vector2(-0.0150, -0.0150), Vector2(-0.0190, -FOOT + 0.0010), Vector2(-0.0190, -FOOT - 0.0150), Vector2(0.0190, -FOOT - 0.0150), Vector2(0.0190, -FOOT + 0.0010), Vector2(0.0150, -0.0150)], w * 2.0 + 0.0016, 0.0005)


# ================================================================ how they're put together

## An outline taken round x, from one angle to another: 0 is +z, a quarter turn
## +y. It's shut at both ends if it doesn't go all the way round. (Each of its
## points: along x, out, and what goes into the paint.)
static func _round(st: SurfaceTool, line: Array, from: float, to: float, n: int, flat := false, off := Vector3.ZERO) -> void:
	var put := func(p: Array, a: float, normal: Vector3) -> void:
		st.set_color(Color(float(p[2]), float(p[3]), 0.0))
		st.set_normal(normal)
		st.add_vertex(Vector3(float(p[0]), sin(a) * float(p[1]), cos(a) * float(p[1])) + off)
	for i in line.size() - 1:
		var p: Array = line[i]
		var q: Array = line[i + 1]
		var d := Vector2(float(q[0]) - float(p[0]), float(q[1]) - float(p[1])).normalized()
		var out := Vector2(-d.y, d.x)          # (to the left of the way it goes: outside)
		for k in n:
			var a := lerpf(from, to, float(k) / n)
			var b := lerpf(from, to, float(k + 1) / n)
			var mid := (a + b) * 0.5
			var na := Vector3(out.x, sin(mid if flat else a) * out.y, cos(mid if flat else a) * out.y)
			var nb := Vector3(out.x, sin(mid if flat else b) * out.y, cos(mid if flat else b) * out.y)
			for e: Array in [[p, a, na], [q, b, nb], [q, a, na], [p, a, na], [p, b, nb], [q, b, nb]]:
				put.call(e[0], e[1], e[2])
	if to - from < TAU - 0.01:
		for a: float in [from, to]:
			var way := Vector3(0, cos(a), -sin(a)) * (1.0 if a == to else -1.0)
			for i in range(1, line.size() - 1):
				for p: Array in ([line[0], line[i + 1], line[i]] if a == from else [line[0], line[i], line[i + 1]]):
					put.call(p, a, way)


## A block: an outline (y, z; it goes round against the clock as seen from +x)
## and how thick it is along x, its edges on that side broken.
static func _block(st: SurfaceTool, x: Transform3D, shape: Array, high: float, edge: float, gap := 0.0) -> void:
	var mid := Vector2.ZERO
	for p: Vector2 in shape:
		mid += p / shape.size()
	var area := 0.0
	for i in shape.size():
		area += (shape[i] as Vector2).cross(shape[(i + 1) % shape.size()])
	var pts := shape.duplicate()
	if area < 0.0:
		pts.reverse()
	var n := pts.size()
	var ring := func(k: float, inn: float) -> Array:
		return pts.map(func(p: Vector2) -> Vector3:
			var q := p + (mid - p).limit_length(inn)
			return x * Vector3(k, q.x, q.y))
	var rings := [ring.call(0.0, edge), ring.call(edge, 0.0), ring.call(high - edge, 0.0), ring.call(high, edge)]
	var face := func(a: Vector3, b: Vector3, c: Vector3, e: float) -> void:
		var way := (c - a).cross(b - a).normalized()
		for p: Vector3 in [a, b, c]:
			st.set_color(Color(gap, e, 0.0))
			st.set_normal(way)
			st.add_vertex(p)
	for r in 3:
		for i in n:
			var j := (i + 1) % n
			var e := 0.8 if r != 1 else 0.2
			face.call(rings[r][i], rings[r + 1][j], rings[r][j], e)
			face.call(rings[r][i], rings[r + 1][i], rings[r + 1][j], e)
	for i in range(1, n - 1):
		face.call(rings[3][0], rings[3][i + 1], rings[3][i], 0.1)
		face.call(rings[0][0], rings[0][i], rings[0][i + 1], 0.1)
