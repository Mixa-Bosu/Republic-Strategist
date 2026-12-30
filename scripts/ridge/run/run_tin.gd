class_name RunTin
extends Node3D
## What one sees of an engineers' charge: the tin with its lid and straps, and
## when that is off, what is in it. The clock with a ring for every pin, the
## pins on their springs, a dial with one hand, and beside it the explosive
## with the wires over it; one of them goes into the detonator, and that is the
## only copper in there. All of it is one model (tools/tin_mesh.py); the
## wires are laid here. It shows what RunWorks says.
##
## In its own space: x to the right, y up, z out of it.

const FILE := "res://assets/env/mine/tin.glb"
const CLOCK := Vector2(-0.047, -0.016)
const RINGS := {0: [0.0375, 0.0250], 2: [0.0375, 0.0265], 3: [0.0375, 0.0295, 0.0215]}
const DEEP := [0.0175, 0.0250, 0.0325]       ## the middle of each ring
const DIAL := {0: ["l", 0.0292, 1.42], 2: ["m", 0.0292, 1.26], 3: ["s", 0.0367, 1.02]}
const LUG := 0.0512                          ## how far out a pin's spring sits
const LOOSE := 0.0028                        ## a pin's tip over its ring: ready
const WAITS := 0.0072                        ## ... not yet its turn
const IN := -0.0046
const HEAD := 0.0629                         ## the top of its head, from the middle, with the tip on the ring
const BULB := Vector3(0.0068, 0.0462, 0.0205)
const LOW := -0.0448                         ## where the wires start, and where they end
const HIGH := 0.0452
const CUT := -0.0315                         ## where they are cut
const THICK := 0.0021
const TIED := Vector3(-0.1152, 0.0260, 0.0450)  ## there a thread is tied to it, and goes off along z
const FUSE := Vector3(0.0, -0.004, 0.0743)   ## on the lid
const LAMP := Vector3(0.034, -0.038, 0.0743) ## ... if it has one
const BIT := 0.0035                          ## a strap is made of bits as long as that
const BEND := 0.0045                         ## and goes round a corner as wide as that
## The straps: [how far, which way], 0 out of the tin, 90 away from its middle, -90 over the lid.
const STRAPS := Vector2(0.0693, 0.0390)      ## where they come round to the front of the tin
const BACK := [[0.0385, 180], [0.1386, 90], [0.0385, 0]]
const UP_SHUT := [[0.0350, 0], [0.0420, -90]]
const LOW_SHUT := [[0.0350, 0], [0.0875, -90], [0.0070, -68], [0.0210, -90]]
const UP_OPEN := [[0.0035, 0], [0.0105, 90], [0.0385, 178], [0.0140, 120]]
const LOW_OPEN := [[0.0070, 0], [0.0140, 68], [0.0700, 97], [0.0490, 82]]
const FLAT_OPEN := [[0.0070, 0], [0.0105, 90], [0.0420, 172], [0.0805, 92]]
const WEB := [Vector2(-0.0094, 0.0011), Vector2(0.0094, 0.0011), Vector2(0.0100, 0.0005), Vector2(0.0100, -0.0005), Vector2(0.0094, -0.0011), Vector2(-0.0094, -0.0011), Vector2(-0.0100, -0.0005), Vector2(-0.0100, 0.0005)]
const COLS := ["c23122", "3a78d0", "f4a615", "3d9648", "e2dac6"]
const PAINT := {
	"liner": {"col": "77715f", "bare": "8f8a7c", "metal": 0.55, "tight": 0.25, "dirt": 0.85, "seed": 1.0},
	"brass": {"col": "8d6b2e", "bare": "c79a45", "metal": 0.95, "tight": 0.45, "dirt": 0.60, "seed": 2.0},
	"ring": {"col": "5e4a2a", "bare": "a98243", "metal": 0.90, "tight": 0.35, "dirt": 0.45, "seed": 3.0, "turned": 1.0},
	"bright": {"col": "f2c04c", "bare": "ffd777", "metal": 0.95, "tight": 0.60, "dirt": 0.0, "seed": 4.0},
	"steel": {"col": "7b7e82", "bare": "a9adb0", "metal": 0.90, "tight": 0.50, "dirt": 0.45, "seed": 5.0},
	"pin": {"col": "c3c8cc", "bare": "e6e9eb", "metal": 0.95, "tight": 0.70, "dirt": 0.05, "seed": 6.0},
	"paper": {"col": "a07c46", "bare": "c2a16c", "metal": 0.0, "tight": 0.30, "dirt": 0.55, "seed": 7.0},
	"bake": {"col": "1f1512", "bare": "4a3a30", "metal": 0.0, "tight": 0.75, "dirt": 0.45, "seed": 8.0},
	"enamel": {"col": "ddd4bd", "col2": "a3160d", "bare": "ddd4bd", "metal": 0.0, "tight": 0.80, "dirt": 0.22, "seed": 9.0},
	"ink": {"col": "15130f", "bare": "15130f", "metal": 0.0, "tight": 0.30, "dirt": 0.0, "seed": 10.0},
	"copper": {"col": "d2662c", "col2": "a5140b", "bare": "f08a4e", "metal": 0.95, "tight": 0.62, "dirt": 0.10, "seed": 11.0},
	"solder": {"col": "b4b8bb", "bare": "d5d8da", "metal": 0.85, "tight": 0.70, "dirt": 0.10, "seed": 12.0},
	"strap": {"col": "41382a", "bare": "6a5b43", "metal": 0.0, "tight": 0.20, "dirt": 0.55, "seed": 13.0, "woven": 0.7},
	"jaw": {"col": "54575b", "bare": "c9cdd0", "metal": 0.90, "tight": 0.60, "dirt": 0.25, "seed": 14.0},
	"glass": {"col": "3c0a08", "bare": "5a1410", "metal": 0.0, "tight": 1.0, "dirt": 0.12, "seed": 16.0},
	"grip": {"col": "3b1712", "bare": "3f1a14", "metal": 0.0, "tight": 0.45, "dirt": 0.45, "seed": 15.0},
}
const EMBER := "
shader_type spatial;
render_mode unshaded, shadows_disabled;
// Red glass with a light in it: pale in the middle, deep at the rim.
void fragment() {
	float k = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ALBEDO = mix(vec3(0.62, 0.02, 0.01), vec3(2.6, 0.95, 0.55), pow(k, 5.0)) + vec3(0.9, 0.10, 0.04) * k * k;
}"
const SHADE := "
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled;
void fragment() {
	float k = 1.0 - abs(UV.y * 2.0 - 1.0);
	ALBEDO = vec3(0.0);
	ALPHA = 0.62 * k * k * (3.0 - 2.0 * k) * smoothstep(0.0, 0.08, UV.x) * smoothstep(1.0, 0.92, UV.x);
}"

static var _shapes := {}
static var _paints := {}

var works: RunWorks
var lid: Node3D                   ## with whatever is screwed to it
var open := false                 ## the lid is off
var ground := Callable()          ## (x, z) -> how high the floor is there, for the lid
var _in: Node3D
var _rings: Array[Node3D] = []
var _pins: Array[Dictionary] = [] # {node, spring, way, r, x (where its tip is), v, turn}
var _wires: Array[Dictionary] = [] # {pts, mi: [below, above], cut (seconds since), at}
var _hand: Node3D
var _glass: Array[MeshInstance3D] = []  # the bulb, dead and burning
var _shows := 0.0                 # seconds on the dial
var _shows_v := 0.0
var _balance: Node3D
var _cogs: Array = []
var _swing := 0.0
var _straps: Array[Dictionary] = []
var _lid_v := Vector3.INF         # how fast the lid falls, once it's let go of
var _hang := 0.0                  # how far the straps are off it
var _hang_v := 0.0


# ================================================================ pieces

static func shape(called: String) -> Mesh:
	if _shapes.is_empty():
		var all: Node = (load(FILE) as PackedScene).instantiate()
		for m: MeshInstance3D in all.find_children("*", "MeshInstance3D", true, false):
			_shapes[String(m.name)] = m.mesh
		all.free()
	return _shapes[called]


static func paint(called: String) -> ShaderMaterial:
	if not _paints.has(called):
		var o: Dictionary = PAINT[called]
		_paints[called] = _mixed(o)
	return _paints[called]


static func _mixed(o: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/ridge/run/run_tin.gdshader")
	m.set_shader_parameter("grime", load(LiveSet.GRIME))
	m.set_shader_parameter("scuffed", load(LiveSet.SCUFFED))
	for k: String in o:
		m.set_shader_parameter(k, Color(o[k]) if o[k] is String else o[k])
	return m


## The insulation of a wire: soft, a little dusty.
static func _soft(i: int) -> ShaderMaterial:
	var key := "wire%d" % i
	if not _paints.has(key):
		_paints[key] = _mixed({"col": COLS[i], "bare": COLS[i], "tight": 0.35, "dirt": 0.20, "seed": 20.0 + i, "woven": 0.8, "alike": 1.0, "vivid": 1.5})
	return _paints[key]


## All of its paint, for whoever has it drawn once beforehand (RunPart.later).
static func looks() -> Array:
	var out := []
	for k: String in PAINT:
		out.append(paint(k))
	for i in COLS.size():
		out.append(_soft(i))
	for r in [0, 1, 2, 3, 4, 5]:
		out.append(_ring_paint(RINGS[2 if r < 2 else 3][r if r < 2 else maxi(0, r - 3)]))
	out.append(_shade())
	out.append(ember())
	return out


## How much light the visor throws on it, 0 to 1.
static func seen(k: float) -> void:
	for m: Material in _paints.values():
		if m is ShaderMaterial:
			(m as ShaderMaterial).set_shader_parameter("seen", k)


static func ember() -> ShaderMaterial:
	if not _paints.has("ember"):
		_paints["ember"] = CineKit.shader_mat(EMBER)
	return _paints["ember"]


static func _shade() -> ShaderMaterial:
	if not _paints.has("shade"):
		_paints["shade"] = CineKit.shader_mat(SHADE)
	return _paints["shade"]


## A ring's own: its rim is marked off all the way round.
static func _ring_paint(r: float) -> ShaderMaterial:
	var key := "ring%.4f" % r
	if not _paints.has(key):
		var m := paint("ring").duplicate() as ShaderMaterial
		m.set_shader_parameter("cuts", Vector3(roundf(r * 1600.0 / 5.0) * 5.0, r - 0.0012, 0.0016))
		_paints[key] = m
	return _paints[key]


static func piece(up: Node3D, called: String, mat: Material, at := Vector3.ZERO, turn := Vector3.ZERO) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = shape(called)
	n.material_override = mat
	n.position = at
	n.rotation = turn
	up.add_child(n)
	return n


# ================================================================ shut

## The outside of it. flat: it lies on its back (its straps fall to all sides), or it stands on a wall.
## tied: with a lever on its left side for a thread.
static func shut(up: Node3D, tin: Material, flat := false, tied := false) -> RunTin:
	var t := RunTin.new()
	up.add_child(t)
	piece(t, "body", tin)
	if tied:
		piece(t, "lever", paint("steel"), TIED)
	t.lid = Node3D.new()
	t.add_child(t.lid)
	piece(t.lid, "lid", tin)
	piece(t.lid, "lid_in", paint("liner"))
	piece(t.lid, "fuse", paint("steel"), FUSE)
	piece(t.lid, "mill", paint("brass"), FUSE)
	var round_ := _line(STRAPS * Vector2(-1, 1), _run(BACK))
	for x: float in [-0.062, 0.062]:
		var back := MeshInstance3D.new()
		back.mesh = _ribbon(round_, 1.0)
		back.material_override = paint("strap")
		back.position.x = x
		t.add_child(back)
		for s: float in [1.0, -1.0]:
			var lies := UP_SHUT if s > 0.0 else LOW_SHUT
			var falls := FLAT_OPEN if flat else UP_OPEN if s > 0.0 else LOW_OPEN
			var n := MeshInstance3D.new()
			n.material_override = paint("strap")
			n.position.x = x
			t.add_child(n)
			var e := {"node": n, "side": s, "shut": _run(lies), "open": _run(falls), "buckle": piece(n, "buckle", paint("steel")) if s > 0.0 else null}
			t._straps.append(e)
	t._hangs()
	return t


## Which way every bit of a strap runs. runs: [how far, degrees], a corner wherever that changes.
static func _run(runs: Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var a := deg_to_rad(runs[0][1])
	for e: Array in runs:
		for i in roundi(float(e[0]) / BIT):
			a = move_toward(a, deg_to_rad(e[1]), BIT / BEND)
			out.append(a)
	return out


static func _line(from: Vector2, ways: PackedFloat32Array) -> PackedVector2Array:
	var out := PackedVector2Array([from])
	for a in ways:
		from += Vector2(sin(a), cos(a)) * BIT
		out.append(from)
	return out


## A strap along that line (how far from the middle, how far out of the tin), to the upper side of it or the lower.
static func _ribbon(line: PackedVector2Array, side: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := WEB.size()
	var last := line.size() - 1
	for i in last + 1:
		var t := (line[mini(i + 1, last)] - line[maxi(i - 1, 0)]).normalized()
		var o := Vector2(t.y, -t.x)
		for k in n:
			var w: Vector2 = WEB[k]
			var p := line[i] + o * w.y
			var rim := absf(w.x) > 0.0095
			var face := Vector3(0.0, o.x * side, o.y) * signf(w.y)
			st.set_normal((face * 0.4 + Vector3(signf(w.x), 0, 0)).normalized() if rim else face)
			st.set_color(Color(1.0, 0.35 if rim else 0.85, 1.0))
			st.set_uv(Vector2(w.x * 26.0, i * BIT))
			st.add_vertex(Vector3(w.x, p.x * side, p.y))
	for i in last:
		for k in n:
			var a := i * n + k
			var b := i * n + (k + 1) % n
			for j: int in ([a, b, a + n, b, b + n, a + n] if side > 0.0 else [a, a + n, b, b, a + n, b + n]):
				st.add_index(j)
	for i: int in [0, last]:
		for k in range(1, n - 1):
			for j: int in ([0, k, k + 1] if (i == 0) == (side < 0.0) else [0, k + 1, k]):
				st.add_index(i * n + j)
	return st.commit()


## From over the lid to where they hang: what is near the tin goes first, the end of it swings after.
func _hangs() -> void:
	for e in _straps:
		var shut_: PackedFloat32Array = e.shut
		var open_: PackedFloat32Array = e.open
		var ways := PackedFloat32Array()
		for i in shut_.size():
			var u := float(i) / shut_.size()
			ways.append(lerpf(shut_[i], open_[mini(i, open_.size() - 1)], maxf(0.0, minf(_hang, _hang * 1.5 - u * 0.5))))
		var line := _line(STRAPS, ways)
		(e.node as MeshInstance3D).mesh = _ribbon(line, e.side)
		if e.buckle != null:
			var end := line[line.size() - 1]
			var a := ways[ways.size() - 1]
			(e.buckle as Node3D).transform = Transform3D(Basis(Vector3.RIGHT, -a - PI * 0.5), Vector3(0.0, end.x, end.y) + Vector3(0.0, cos(a), -sin(a)) * 0.0022)


## A little red lamp on the lid, dead. Returns what glows in it when it burns.
func lamp() -> MeshInstance3D:
	piece(lid, "socket", paint("steel"), LAMP)
	var s := SphereMesh.new()
	s.radius = 0.0074
	s.height = 0.0148
	s.radial_segments = 24
	s.rings = 12
	var glass: Array[MeshInstance3D] = []
	for m: Material in [paint("glass"), ember()]:
		var g := MeshInstance3D.new()
		g.mesh = s
		g.material_override = m
		g.position = LAMP + Vector3(0, 0, 0.0010)
		lid.add_child(g)
		glass.append(g)
	glass[0].scale = Vector3.ONE * 0.98
	return glass[1]


# ================================================================ open

## What is in it. Made when somebody gets down to it, before he has the lid off.
func fill(w: RunWorks) -> void:
	works = w
	_shows = w.secs if w.left < 0.0 else w.left
	_in = Node3D.new()
	add_child(_in)
	piece(_in, "liner", paint("liner"))
	piece(_in, "brass", paint("brass"))
	piece(_in, "steel", paint("steel"))
	piece(_in, "paper", paint("paper"))
	piece(_in, "bars", paint("bake"))
	piece(_in, "bar_steel", paint("steel"))
	_stamp()
	_clock()
	_wiring()
	_bulb()


func _clock() -> void:
	var at := Vector3(CLOCK.x, CLOCK.y, 0.0)
	var rr: Array = RINGS[works.pins]
	if works.pins == 0:
		for i in 2:
			var n := piece(_in, ["cog_a", "cog_b"][i], _ring_paint(rr[i]), at)
			_cogs.append(n)
	for i in works.pins:
		var n := Node3D.new()
		n.position = at
		_in.add_child(n)
		piece(n, "ring_%d%d" % [works.pins, i], _ring_paint(rr[i]))
		piece(n, "edge_%d%d" % [works.pins, i], paint("bright"))
		_rings.append(n)
		var a := works.at[i]
		var way := Vector3(sin(a), cos(a), 0.0)
		piece(_in, "lug_%d" % i, paint("brass"), at, Vector3(0, 0, -a))
		var p := Node3D.new()
		p.rotation.z = -a
		_in.add_child(p)
		piece(p, "pin_%d%d" % [works.pins, i], paint("pin"))
		piece(p, "head_%d%d" % [works.pins, i], paint("pin"))
		var s := piece(_in, "spring", paint("pin"), at + way * LUG + Vector3(0, 0, DEEP[i]), Vector3(0, 0, -a))
		var up_ := IN if works.into[i] else LOOSE if works.ring == i else WAITS
		_pins.append({"node": p, "spring": s, "way": way, "r": rr[i], "x": up_, "v": 0.0, "turn": 0.0, "wide": 0.0})
	var d: Array = DIAL[works.pins]
	var face := Node3D.new()
	face.position = at + Vector3(0, 0, d[1])
	_in.add_child(face)
	piece(face, "dial_" + d[0], paint("enamel"))
	piece(face, "bezel_" + d[0], paint("brass"))
	piece(face, "marks_" + d[0], paint("ink"))
	_hand = piece(face, "hand", paint("ink"))
	_hand.scale = Vector3(1.15, d[2], 1.0)
	_balance = piece(_in, "balance", paint("brass"), Vector3(-0.0893, -0.0466, 0.0125))
	piece(_balance, "hair", paint("steel"))
	_turns(0.0)


## A small red one between the clock and the explosive: dead, unless a wrong wire is cut.
func _bulb() -> void:
	var up_ := Node3D.new()
	up_.position = BULB
	up_.rotation.x = PI * 0.5
	_in.add_child(up_)
	VetKit.lathe(up_, [[0.0034, -0.0120], [0.0034, 0.0], [0.0040, 0.0004], [0.0040, 0.0016], [0.0030, 0.0020]], paint("brass"), Vector3.ZERO, 20)
	for on: bool in [false, true]:
		var g := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 0.0029
		s.height = 0.0066
		s.radial_segments = 16
		s.rings = 8
		g.mesh = s
		g.material_override = ember() if on else paint("glass")
		g.position.y = 0.0022
		g.visible = not on
		up_.add_child(g)
		_glass.append(g)


## The bulb burns, or not.
func warns(on: bool) -> void:
	if not _glass.is_empty() and _glass[1].visible != on:
		_glass[0].visible = not on
		_glass[1].visible = on


## The engineers' stamp on the explosive: a ring, a pick and a spade across it.
func _stamp() -> void:
	var lines := []
	for r: float in [0.0165, 0.0148]:
		var c := PackedVector2Array()
		for i in 41:
			c.append(Vector2.from_angle(TAU * i / 40.0) * r)
		lines.append(c)
	lines.append(PackedVector2Array([Vector2(-0.0085, 0.0085), Vector2(0.0, 0.0), Vector2(0.0070, -0.0070)]))
	lines.append(PackedVector2Array([Vector2(0.0030, -0.0105), Vector2(0.0072, -0.0072), Vector2(0.0105, -0.0030)]))
	lines.append(PackedVector2Array([Vector2(0.0085, 0.0085), Vector2(0.0, 0.0), Vector2(-0.0055, -0.0055)]))
	lines.append(PackedVector2Array([Vector2(-0.0040, -0.0070), Vector2(-0.0070, -0.0040), Vector2(-0.0100, -0.0070), Vector2(-0.0105, -0.0105), Vector2(-0.0070, -0.0100), Vector2(-0.0040, -0.0070)]))
	var at := Vector2(0.0785, 0.003)
	RunMineKit.marks(_in, lines, 0.0011, RunMineKit.brush(Color("3a2230"), 0.30), func(p: Vector2) -> Array:
		var q := at + p.rotated(0.14)
		return [Vector3(q.x, q.y, 0.0202), Vector3.BACK])


# ---------------------------------------------------------------- wires

## Where a wire has its place on the two bars.
func slot(i: int) -> float:
	var n := works.wires
	var wide := minf(0.0250, 0.0790 / maxf(1.0, n - 1.0))
	return 0.0545 + (i - (n - 1) * 0.5) * wide


func _wiring() -> void:
	var n := works.wires
	var cols := range(COLS.size())
	var r := RandomNumberGenerator.new()
	r.seed = hash(works.goes_to) + works.live
	for i in range(cols.size() - 1, 0, -1):
		var k := r.randi_range(0, i)
		var v: int = cols[i]
		cols[i] = cols[k]
		cols[k] = v
	if n == 0:
		# (nothing to choose here: one lead, straight to it)
		_copper(0.0640)
		_lay([Vector3(0.0300, LOW, 0.0283), Vector3(0.0302, -0.026, 0.0330), Vector3(0.0380, -0.006, 0.0320), Vector3(0.0600, 0.008, 0.0325), Vector3(0.0640, 0.020, 0.0325), Vector3(0.0640, 0.0305, 0.0298)], cols[0])
		_tag(Vector3(0.0300, LOW, 0.0265), false)
		return
	var high := range(n)
	for i in range(n - 1, 0, -1):
		var k := r.randi_range(0, i)
		var v: int = high[i]
		high[i] = high[k]
		high[k] = v
	for i in n:
		var a := slot(i)
		var m := slot(works.lane[i]) + r.randf_range(-0.003, 0.003)
		var b := slot(works.goes_to[i])
		var z := 0.0270 + 0.0052 * int(high[i])
		var pts := [Vector3(a, LOW, 0.0283), Vector3(a + r.randf_range(-0.0006, 0.0006), -0.0330, 0.0335), Vector3(lerpf(a, m, 0.12), -0.0215, lerpf(0.034, z, 0.6)), Vector3(m, r.randf_range(-0.004, 0.004), z)]
		if i == works.live:
			_copper(b)
			pts.append_array([Vector3(lerpf(b, m, 0.10), 0.0175, lerpf(0.034, z, 0.5)), Vector3(b, 0.0305, 0.0298)])
		else:
			_tag(Vector3(b, HIGH, 0.0245), true)
			pts.append_array([Vector3(lerpf(b, m, 0.12), 0.0215, lerpf(0.033, z, 0.6)), Vector3(b, 0.0340, 0.0315), Vector3(b, HIGH, 0.0263)])
		_tag(Vector3(a, LOW, 0.0265), false)
		_lay(pts, cols[i])


func _copper(x: float) -> void:
	piece(_in, "copper", paint("copper"), Vector3(x, 0.0290, 0.0297))
	piece(_in, "clip", paint("steel"), Vector3(x, 0.0525, 0.0295))


func _tag(at: Vector3, down: bool) -> void:
	var turn := Vector3(0, 0, PI if down else 0.0)
	piece(_in, "tag", paint("steel"), at, turn)
	piece(_in, "solder", paint("solder"), at, turn)


func _lay(through: Array, col: int) -> void:
	var pts := _curve(through)
	var cut := 0
	for i in pts.size():
		if absf(pts[i].y - CUT) < absf(pts[cut].y - CUT):
			cut = i
	var mi := []
	for k in 2:
		var n := MeshInstance3D.new()
		n.material_override = _soft(col)
		_in.add_child(n)
		mi.append(n)
	(mi[0] as MeshInstance3D).mesh = tube(pts, THICK, 12)
	var under := MeshInstance3D.new()
	under.mesh = _under(pts)
	under.material_override = _shade()
	under.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_in.add_child(under)
	_wires.append({"pts": pts, "mi": mi, "under": under, "cut": -1.0, "at": cut, "soft": _soft(col)})


## A soft line through those points, a point every couple of millimetres.
static func _curve(p: Array) -> PackedVector3Array:
	var c := Curve3D.new()
	c.bake_interval = 0.002
	for i in p.size():
		var way: Vector3 = ((p[mini(i + 1, p.size() - 1)] as Vector3) - (p[maxi(i - 1, 0)] as Vector3)).normalized()
		var back := (p[i] as Vector3).distance_to(p[maxi(i - 1, 0)]) * 0.36
		var on := (p[i] as Vector3).distance_to(p[mini(i + 1, p.size() - 1)]) * 0.36
		c.add_point(p[i], -way * back, way * on)
	return c.get_baked_points()


static func tube(pts: PackedVector3Array, r: float, sides: int, onto: ArrayMesh = null) -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var u := PackedVector2Array()
	var ix := PackedInt32Array()
	var x := Vector3.RIGHT
	var far := 0.0
	var last := pts.size() - 1
	for i in last + 1:
		var t := (pts[mini(i + 1, last)] - pts[maxi(i - 1, 0)]).normalized()
		x = (x - t * x.dot(t)).normalized()
		var y := t.cross(x)
		far += pts[i].distance_to(pts[maxi(i - 1, 0)])
		for k in sides + 1:
			var a := TAU * k / sides
			var o := x * cos(a) + y * sin(a)
			v.append(pts[i] + o * r)
			n.append(o)
			u.append(Vector2(float(k) / sides, far))
	for i in last:
		for k in sides:
			var a := i * (sides + 1) + k
			ix.append_array([a, a + 1, a + sides + 1, a + 1, a + sides + 2, a + sides + 1])
	for e: Array in [[0, -1.0], [last, 1.0]]:
		var at: int = e[0]
		var t := (pts[mini(at + 1, last)] - pts[maxi(at - 1, 0)]).normalized() * float(e[1])
		var c := v.size()
		v.append(pts[at])
		n.append(t)
		u.append(Vector2.ZERO)
		for k in sides + 1:
			v.append(v[at * (sides + 1) + k])
			n.append(t)
			u.append(Vector2.ZERO)
		for k in sides:
			ix.append_array([c, c + 1 + k, c + 2 + k] if at == 0 else [c, c + 2 + k, c + 1 + k])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_TEX_UV] = u
	arr[Mesh.ARRAY_INDEX] = ix
	var m := onto if onto != null else ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


## The dark it leaves on the paper under it.
static func _under(pts: PackedVector3Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var last := pts.size() - 1
	for i in last + 1:
		var t := pts[mini(i + 1, last)] - pts[maxi(i - 1, 0)]
		var s := Vector3(-t.y, t.x, 0.0).normalized() * (0.0040 + (pts[i].z - 0.020) * 0.16)
		for k: float in [-1.0, 1.0]:
			st.set_uv(Vector2(float(i) / last, k * 0.5 + 0.5))
			st.set_normal(Vector3.BACK)
			st.add_vertex(Vector3(pts[i].x, pts[i].y, 0.0206) + s * k)
	for i in last:
		for j: int in [0, 1, 2, 2, 1, 3]:
			st.add_index(i * 2 + j)
	return st.commit()


# ================================================================ where things are, for the hands

## The top of that pin's head, as it is now.
func head_at(i: int) -> Vector3:
	var p := _pins[i]
	return Vector3(CLOCK.x, CLOCK.y, DEEP[i]) + (p.way as Vector3) * (HEAD + float(p.x))


func pin_way(i: int) -> Vector3:
	return -(_pins[i].way as Vector3)


func cut_at(i: int) -> Vector3:
	var w := _wires[i]
	return (w.pts as PackedVector3Array)[w.at]


# ================================================================ a frame of it

func tick(dt: float) -> void:
	if _in == null:
		return
	_turns(dt)
	for i in _pins.size():
		_pin(i, dt)
	for w in _wires:
		if float(w.cut) >= 0.0 and float(w.cut) < 0.5:
			w.cut = float(w.cut) + dt
			_springs_apart(w)
	if _lid_v != Vector3.INF:
		_lid_falls(dt)
	if open and _hang_v < 90.0:
		_hang_v += (1.0 - _hang) * 130.0 * dt - _hang_v * 9.0 * dt
		_hang += _hang_v * dt
		if absf(1.0 - _hang) < 0.001 and absf(_hang_v) < 0.01:
			_hang_v = 99.0
		_hangs()


func _turns(dt: float) -> void:
	for i in _rings.size():
		_rings[i].rotation.z = lerp_angle(_rings[i].rotation.z, -works.angle[i], 1.0 - exp(-45.0 * dt)) if works.into[i] and dt > 0.0 else -works.angle[i]
	# the hand goes in small jerks, one a beat, and runs back by itself when time is lost
	var goes := works.left >= 0.0 and not works.done
	var to := works.left if goes else _shows
	_shows_v += ((to - _shows) * 900.0 - _shows_v * 38.0) * dt
	_shows += _shows_v * dt
	if _hand != null:
		_hand.rotation.z = -TAU * (1.0 - clampf(_shows / works.secs, 0.0, 1.0))
	if goes:
		_swing += dt * PI / works.pace()
	_balance.rotation.z = sin(_swing) * 2.3
	for i in _cogs.size():
		(_cogs[i] as Node3D).rotation.z = (-0.11 if i == 0 else 0.17) * _swing


func _pin(i: int, dt: float) -> void:
	var p := _pins[i]
	var to := IN if works.into[i] else WAITS
	if i == works.ring and not works.into[i]:
		to = 0.0 if works.pressed >= 0.0 else LOOSE if works.rest <= 0.0 else WAITS
	var stiff := 5200.0 if to <= 0.0 else 2600.0
	var lefts := dt
	while lefts > 0.00001:
		var d := minf(lefts, 1.0 / 240.0)
		lefts -= d
		p.v = float(p.v) + ((to - float(p.x)) * stiff - float(p.v) * (110.0 if to <= 0.0 else 34.0)) * d
		p.x = float(p.x) + float(p.v) * d
		if float(p.x) < to and to <= 0.0:
			p.x = to
			p.v = 0.0
	# (it stands loose in its hole)
	p.turn = float(p.turn) * exp(-7.0 * dt)
	var n: Node3D = p.node
	var shaky := float(p.turn) * sin(works.left * 71.0)
	n.position = Vector3(CLOCK.x, CLOCK.y, DEEP[i]) + (p.way as Vector3) * (float(p.r) + float(p.x))
	n.rotation = Vector3(shaky * 0.035, 0.0, -works.at[i] + shaky * 0.05)
	(p.spring as Node3D).scale.y = maxf(0.18, (0.0580 + float(p.x) - LUG) / 0.0076)


## He lets go of the lid, that fast. It falls flat on the floor and stays there.
func drops_lid(v: Vector3) -> void:
	if not lid.top_level:
		lid.top_level = true
		_lid_v = v


func _lid_falls(dt: float) -> void:
	_lid_v.y -= 9.0 * dt
	var x := lid.global_transform.orthonormalized()
	var mid := x * Vector3(0, 0, 0.065) + _lid_v * dt
	var low: float = float(ground.call(mid.x, mid.z)) + 0.011
	# (its open side ends up on top)
	var flat := Basis(Quaternion(x.basis.z, Vector3.DOWN)) * x.basis
	x.basis = Basis(x.basis.get_rotation_quaternion().slerp(flat.get_rotation_quaternion(), 1.0 - exp(-11.0 * dt)))
	if mid.y <= low:
		mid.y = low
		x.basis = flat
		_lid_v = Vector3.INF
		Sfx.play_from("tin_lid", self, to_local(mid), -9.0, 0.06, 0.8)
	x.origin = mid - x.basis * Vector3(0, 0, 0.065)
	lid.global_transform = x


## The clock has struck: whatever is loose in there jumps.
func beats() -> void:
	if works.ring < _pins.size():
		var p := _pins[works.ring]
		p.turn = 1.0
		p.v = float(p.v) + 0.035


func snipped(i: int) -> void:
	_wires[i].cut = 0.0
	(_wires[i].under as Node3D).visible = false


## Two ends, each going its own way.
func _springs_apart(w: Dictionary) -> void:
	var k := 1.0 - exp(-float(w.cut) * 16.0) * cos(float(w.cut) * 26.0)
	var pts: PackedVector3Array = w.pts
	var c: int = w.at
	for half in 2:
		var out := PackedVector3Array()
		var from := 0 if half == 0 else c + 1
		var to := c if half == 0 else pts.size()
		for i in range(from, to):
			var near := 1.0 - clampf(absf(i - c) / (7.0 if half == 0 else 15.0), 0.0, 1.0)
			var bend := near * near * k
			var s := -1.0 if half == 0 else 1.0
			out.append(pts[i] + Vector3(-0.0052 * s, 0.0016 * s, 0.0050 if half == 0 else 0.0095) * bend)
		var m := tube(out, THICK, 12)
		# (what is cut shows the metal in it)
		var end := out[out.size() - 1] if half == 0 else out[0]
		var on := (end - (out[out.size() - 3] if half == 0 else out[2])).normalized()
		tube(PackedVector3Array([end - on * 0.001, end + on * 0.0011]), THICK * 0.52, 8, m)
		var n: MeshInstance3D = w.mi[half]
		n.material_override = null
		n.mesh = m
		m.surface_set_material(0, w.soft)
		m.surface_set_material(1, paint("solder"))


# ================================================================ the cutters

## A pair of them: the tip looks along -z, the hinge is y. bites() opens them.
static func cutters() -> Node3D:
	var n := Node3D.new()
	for s: float in [1.0, -1.0]:
		var half := Node3D.new()
		half.name = "right" if s > 0.0 else "left"
		n.add_child(half)
		var m := Node3D.new()
		m.scale = Vector3(s, 1.0, 1.0)
		half.add_child(m)
		piece(m, "jaw", paint("jaw"))
		piece(m, "grip", paint("grip"))
	piece(n, "rivet", paint("steel"))
	return n


## open: radians each half is turned.
static func bites(n: Node3D, wide: float) -> void:
	(n.get_node("right") as Node3D).rotation.y = -wide
	(n.get_node("left") as Node3D).rotation.y = wide
