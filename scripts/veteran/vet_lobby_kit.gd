class_name VetLobbyKit
extends RefCounted
## What the lobby of 1140 Prism Court and the street in front of it are built
## from: the room with its walkway, pillars that can lose a bite or fall,
## benches, planters, the desk, the lifts and the stairs, the cleaner's
## trolley; speeders, the wall and the shut food cart outside.
##
## Everything is in the front's own space (VetFront): the door at the origin,
## the lobby behind it along -z, the street before it along +z and 0.9 lower.

const W := 13.0
const H := 6.4
const L := 18.0
const LIFT_X := -1.95            # the lift that works
const LIFT2_X := 1.15            # the one that doesn't
const LIFT_W := 1.6
const LIFT_H := 2.3
const STAIR_X := 4.6
const STAIR_W := 2.2
const WALK_Y := 3.35             # the walkway on the second storey
const WALK_W := 1.9
const RED := Color("ff3420")
const WARM := Color("ffbf78")
const STREET_Y := -0.9
const PILLARS := [Vector3(-3.0, 0, -3.4), Vector3(3.0, 0, -3.4), Vector3(-3.0, 0, -8.2), Vector3(3.0, 0, -8.2)]
const PILLAR := 0.78             # how thick one is
const NEST := Vector3(0.5, 4.9, 17.25)      # the window across the street where he lies

const S := preload("res://scripts/veteran/vet_flat_shapes.gd")

static var _paints := {}
static var _glows := {}


static func paint(what: String) -> ShaderMaterial:
	if _paints.is_empty():
		_paints = {
			"stone": VetKit.worn(Color("5d6672"), 4.5, 0.55, 0.42, 0.1, 0.25),
			"pale": VetKit.worn(Color("77808c"), 4.0, 0.5, 0.45, 0.1, 0.2),
			"dark": VetKit.worn(Color("1d222a"), 3.0, 0.6, 0.5, 0.3, 0.2),
			"trim": VetKit.worn(Color("7f683f"), 2.0, 0.5, 0.32, 0.7, 0.1),
			"floor": VetKit.worn(Color("39414c"), 3.2, 0.5, 0.22, 0.25, 0.0),
			"inlay": VetKit.worn(Color("2b323c"), 2.4, 0.5, 0.2, 0.3, 0.0),
			"door": VetKit.worn(Color("6e747c"), 4.0, 0.4, 0.38, 0.55, 0.3),
			"paper": VetKit.worn(Color("d9d2be"), 0.5, 0.4, 0.9, 0.0, 0.0),
			"soil": VetKit.worn(Color("2b231c"), 0.6, 1.0, 0.9, 0.0, 0.0),
			"wood": VetKit.worn(Color("5b4130"), 0.9, 0.7, 0.5, 0.05, 0.1),
			"steel": VetKit.worn(Color("8a8f96"), 1.0, 0.5, 0.3, 0.7, 0.0),
			"rubber": VetKit.worn(Color("202327"), 0.8, 0.7, 0.7, 0.1, 0.0),
			"paving": VetKit.worn(Color("3a4f6c"), 2.6, 0.55, 0.30, 0.25, 0.0),
			"kerb": VetKit.worn(Color("4d6687"), 2.0, 0.5, 0.35, 0.2, 0.0),
			"house": VetKit.worn(Color("40546f"), 4.2, 0.55, 0.42, 0.2, 0.3, STREET_Y),
			"house2": VetKit.worn(Color("33455f"), 3.4, 0.6, 0.45, 0.2, 0.3, STREET_Y),
			"broken": VetKit.worn(Color("6c7178"), 1.1, 0.95, 0.9, 0.0, 0.0),
			"panel": VetKit.worn(Color("4c5857"), 2.6, 0.6, 0.45, 0.35, 0.35),
			"field": VetKit.worn(Color("5a5a54"), 3.4, 0.6, 0.55, 0.15, 0.0),
			"band": VetKit.worn(Color("6d5438"), 2.2, 0.65, 0.5, 0.3, 0.2),
			"pipe": VetKit.worn(Color("6b5140"), 1.4, 0.8, 0.4, 0.6, 0.0),
			"can_blue": VetKit.worn(Color("3f6d84"), 0.4, 0.4, 0.4, 0.3, 0.0),
			"can_red": VetKit.worn(Color("8f4433"), 0.4, 0.4, 0.4, 0.3, 0.0),
			"can_pale": VetKit.worn(Color("b9b29c"), 0.4, 0.4, 0.5, 0.2, 0.0),
			"gem": VetKit.worn(Color("2f6f96"), 1.6, 0.25, 0.18, 0.5, 0.0),
			"gem2": VetKit.worn(Color("4f9cc4"), 1.6, 0.25, 0.18, 0.5, 0.0),
			"gem3": VetKit.worn(Color("1d4d70"), 1.6, 0.25, 0.18, 0.5, 0.0),
			"void": VetKit.worn(Color("05070a"), 1.0, 0.2, 0.9, 0.0, 0.0),
		}
	return _paints[what]


## One light material for each colour and strength (so that weld can put them together).
## A lamp that's as good as out is grey glass, whatever its colour: one paint for all.
static func glow(col: Color, power: float) -> StandardMaterial3D:
	if power <= 0.12:
		col = Color("c9c2b4")
		power = 0.06
	var key := "%s %.2f" % [col.to_html(), power]
	if not _glows.has(key):
		_glows[key] = VetKit.lit(col, power)
	return _glows[key]


static func lightbox(up: Node3D, size: Vector3, at: Vector3, col: Color, power := 1.2) -> MeshInstance3D:
	var m := VetKit.box(up, size, at, glow(col, power))
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


## A real lamp of that size, looking along `out`: lengths of tube, or panes of
## `each` metres where it is wide.
static func lamp_row(up: Node3D, size: Vector3, at: Vector3, out: Vector3, col: Color, power: float, each := 1.3) -> void:
	var ax := size.max_axis_index()
	var by := [size.x, size.y, size.z]
	by.sort()
	if by[1] <= 0.15:
		LampKit.on(up, size, at, col, power, {"out": out, "each": each})
		return
	var n := maxi(1, roundi(size[ax] / each))
	var one := size
	one[ax] = size[ax] / n - 0.05
	var step := Vector3.ZERO
	step[ax] = size[ax] / n
	for i in n:
		LampKit.on(up, one, at + step * (i - (n - 1) / 2.0), col, power, {"out": out, "throw": 0.0, "lens_round": 0.02})


static func _node(up: Node3D, called: String, at := Vector3.ZERO, yaw := 0.0) -> Node3D:
	var n := Node3D.new()
	n.name = called
	up.add_child(n)
	n.position = at
	n.rotation_degrees.y = yaw
	return n


# ================================================================ the room

## The empty room: floor, walls, ceiling, the walkway, the far wall with its
## two lifts and the stairs. Gives back the lift's doors and what blinks.
static func room(up: Node3D, night: bool) -> Dictionary:
	var near := _node(up, "Near")
	var far := _node(up, "Far")
	var part := func(z: float) -> Node3D: return near if z > -9.0 else far
	var stone := paint("stone")
	var pale := paint("pale")
	var dark := paint("dark")
	var trim := paint("trim")
	for k in 2:
		var c: Node3D = [near, far][k]
		var mid := -4.5 - 9.0 * k
		if k == 0:
			# (the front's own slab comes in 0.3: ours stops there, but for the corners)
			VetKit.box(c, Vector3(W, 0.1, 8.7), Vector3(0, -0.05, mid - 0.15), paint("floor"))
			for s in [-1.0, 1.0]:
				VetKit.box(c, Vector3(0.44, 0.1, 0.3), Vector3(s * (W / 2.0 - 0.22), -0.05, -0.15), paint("floor"))
		else:
			VetKit.box(c, Vector3(W, 0.1, 9.0), Vector3(0, -0.05, mid), paint("floor"))
		VetKit.box(c, Vector3(W, 0.2, 9.0), Vector3(0, H + 0.1, mid), dark)
		for i in 5:
			if i != 1 and i != 3:            # (there the brass runs, with its lamps)
				VetKit.box(c, Vector3(0.02, 0.004, 9.0 - (0.3 if k == 0 else 0.0)), Vector3(-4.4 + i * 2.2, 0.003, mid - (0.15 if k == 0 else 0.0)), dark)
		for s in [-1.0, 1.0]:
			var l := 9.0 - (0.25 if k == 0 else 0.0)            # (from the front's wall on)
			var at := mid - (0.125 if k == 0 else 0.0)
			VetKit.box(c, Vector3(0.2, H, l), Vector3(s * (W / 2.0 + 0.1), H / 2.0, at), stone)
			VetKit.box(c, Vector3(0.05, 0.22, l), Vector3(s * (W / 2.0 - 0.02), 0.11, at), dark)
			VetKit.box(c, Vector3(0.05, 0.05, l), Vector3(s * (W / 2.0 - 0.02), 1.15, at), trim)
			# The walkway, its rail, the strip of light under its edge.
			VetKit.box(c, Vector3(WALK_W, 0.24, 9.0 - (1.6 if k == 0 else 0.0)), Vector3(s * (W / 2.0 - WALK_W / 2.0), WALK_Y, mid - (0.8 if k == 0 else 0.0)), dark)
			VetKit.box(c, Vector3(0.05, 0.06, 9.0 - (1.6 if k == 0 else 0.0)), Vector3(s * (W / 2.0 - WALK_W - 0.02), WALK_Y + 1.07, mid - (0.8 if k == 0 else 0.0)), trim)
			VetKit.box(c, Vector3(0.025, 0.03, 9.0 - (1.6 if k == 0 else 0.0)), Vector3(s * (W / 2.0 - WALK_W - 0.02), WALK_Y + 0.62, mid - (0.8 if k == 0 else 0.0)), trim)
			lamp_row(c, Vector3(0.03, 0.05, 9.0 - (1.6 if k == 0 else 0.0)), Vector3(s * (W / 2.0 - WALK_W - 0.01), WALK_Y - 0.09, mid - (0.8 if k == 0 else 0.0)), Vector3(-s, 0, 0), Color("ffdcac"), 0.7 if night else 1.4)
		for x in [-1.9, 1.9]:
			# Long lamps in the ceiling: out at night.
			VetKit.box(c, Vector3(0.62, 0.10, 6.6), Vector3(x, H - 0.05, mid), trim)
			if night:
				VetKit.box(c, Vector3(0.5, 0.04, 6.4), Vector3(x, H - 0.11, mid), paint("steel"))
			else:
				lamp_row(c, Vector3(0.5, 0.04, 6.4), Vector3(x, H - 0.11, mid), Vector3.DOWN, Color("ffeccc"), 1.35)
	for i in 8:
		VetKit.box(part.call(-1.1 - i * 2.2), Vector3(W, 0.004, 0.02), Vector3(0, 0.003, -1.1 - i * 2.2), dark)
	for s in [-1.0, 1.0]:
		for i in 9:
			VetKit.rod(part.call(-1.9 - i * 1.95), Vector3(s * (W / 2.0 - WALK_W - 0.02), WALK_Y + 0.1, -1.9 - i * 1.95), Vector3(s * (W / 2.0 - WALK_W - 0.02), WALK_Y + 1.07, -1.9 - i * 1.95), 0.016, trim)
	var things := load("res://scripts/veteran/vet_lobby_things.gd") as GDScript
	var cast: Array = [things.paints_that_cast(near), things.paints_that_cast(far)]
	things.walls(near, far, night)
	# Inside the door: the rail the leaves run over, and a mat let into its frame.
	VetKit.box(near, Vector3(8.4, 0.014, 0.12), Vector3(0, 0.005, -0.27), paint("steel"))
	# (it lies as low as the lines in the floor: boots go over it, not through it)
	var mat := VetKit.worn(Color("20242a"), 0.6, 1.0, 0.95, 0.0, 0.0)
	VetKit.box(near, Vector3(2.9, 0.009, 1.24), Vector3(0, 0.0045, -1.05), paint("steel"))
	VetKit.box(near, Vector3(2.8, 0.012, 1.14), Vector3(0, 0.0065, -1.05), mat)
	for i in 9:
		VetKit.box(near, Vector3(2.7, 0.012, 0.035), Vector3(0, 0.0115, -1.53 + i * 0.12), paint("rubber"))
	for s in [-1.0, 1.0]:
		VetKit.box(near, Vector3(0.05, 0.011, 8.6), Vector3(s * 2.2, 0.0055, -4.7), trim)
		VetKit.box(far, Vector3(0.05, 0.011, 8.4), Vector3(s * 2.2, 0.0055, -13.2), trim)
	VetKit.box(far, Vector3(4.35, 0.011, 0.05), Vector3(0, 0.0055, -17.375), trim)
	var out := _far_wall(far, up, night)
	things.join(near, near, cast[0])
	things.join(far, far, cast[1])
	return out


static func _far_wall(c: Node3D, up: Node3D, night: bool) -> Dictionary:
	var pale := paint("pale")
	var dark := paint("dark")
	var trim := paint("trim")
	var out := {}
	# Stone with four holes in it.
	VetKit.box(c, Vector3(W, H - LIFT_H - 0.3, 0.4), Vector3(0, LIFT_H + 0.3 + (H - LIFT_H - 0.3) / 2.0, -L - 0.2), pale)
	var holes := [[LIFT_X, LIFT_W], [LIFT2_X, LIFT_W], [STAIR_X, STAIR_W]]
	var x := -W / 2.0
	for h in holes:
		var to: float = float(h[0]) - float(h[1]) / 2.0
		VetKit.box(c, Vector3(to - x, LIFT_H + 0.3, 0.4), Vector3((x + to) / 2.0, (LIFT_H + 0.3) / 2.0, -L - 0.2), pale)
		x = float(h[0]) + float(h[1]) / 2.0
	VetKit.box(c, Vector3(W / 2.0 - x, LIFT_H + 0.3, 0.4), Vector3((x + W / 2.0) / 2.0, (LIFT_H + 0.3) / 2.0, -L - 0.2), pale)
	for y in [3.35, 4.7]:
		VetKit.box(c, Vector3(W, 0.02, 0.02), Vector3(0, y, -L + 0.005), dark)
	for i in 6:
		VetKit.box(c, Vector3(0.02, 3.7, 0.02), Vector3(-5.2 + i * 2.1, 4.5, -L + 0.005), dark)
	# The two lifts.
	var leaves: Array = []
	for k in 2:
		var lx: float = [LIFT_X, LIFT2_X][k]
		VetKit.box(c, Vector3(LIFT_W, 0.284, 0.4), Vector3(lx, LIFT_H + 0.158, -L - 0.2), pale)
		VetProps.put(c, "lift_frame", Vector3(lx, 0, -L))
		if k == 0 or night:
			lightbox(c, Vector3(0.036, 0.036, 0.012), Vector3(lx + 0.96, 1.32, -L + 0.132), RED if night else Color("ffc36a"), 1.4 if k == 0 else 0.05)
		for s in [-1.0, 1.0]:
			var d := _node(up, "Leaf", Vector3(lx + s * LIFT_W / 4.0, 0, -L - 0.26))
			VetProps.put(d, "lift_door_l" if s < 0.0 else "lift_door_r", Vector3.ZERO)
			if k == 0:
				leaves.append(d)
	out.leaves = leaves
	var num := VetKit.words(up, "1", Vector3(LIFT_X, 2.47, -L + 0.125), 0, 0.0021, RED if night else Color("ffb347"), 64, 1.6)
	out.number = num
	VetKit.box(c, Vector3(0.62, 0.3, 0.012), Vector3(LIFT2_X, 1.62, -L - 0.215), paint("paper"), Vector3(0, 0, 2.5))
	var sorry := VetKit.words(up, "OUT OF ORDER", Vector3(LIFT2_X, 1.62, -L - 0.205), 0, 0.0018, Color("3a342a"), 44)
	sorry.rotation_degrees.z = 2.5
	if night:
		lightbox(c, Vector3(0.024, LIFT_H - 0.06, 0.02), Vector3(LIFT_X, LIFT_H / 2.0, -L - 0.225), RED, 2.4)
	# The name of the house, in brass.
	VetKit.words(up, "PRISM COURT", Vector3(-0.4, 3.02, -L + 0.012), 0, 0.0052, Color("d9ab62"), 64, 1.35 if not night else 0.85)
	# The stairs: up into the dark.
	for i in 10:
		VetKit.box(c, Vector3(STAIR_W, 0.18, 0.34), Vector3(STAIR_X, 0.09 + i * 0.18, -L - 0.2 - i * 0.3), pale)
		VetKit.box(c, Vector3(STAIR_W, 0.014, 0.03), Vector3(STAIR_X, 0.184 + i * 0.18, -L - 0.05 - i * 0.3), trim)
	for s in [-1.0, 1.0]:
		VetKit.box(c, Vector3(0.1, 4.4, 3.6), Vector3(STAIR_X + s * (STAIR_W / 2.0 + 0.05), 2.2, -L - 2.2), paint("stone"))
		VetKit.box(c, Vector3(0.14, LIFT_H + 0.36, 0.5), Vector3(STAIR_X + s * (STAIR_W / 2.0 + 0.04), (LIFT_H + 0.3) / 2.0, -L - 0.14), dark)
		VetKit.rod(c, Vector3(STAIR_X + s * (STAIR_W / 2.0 - 0.06), 0.95, -L - 0.3), Vector3(STAIR_X + s * (STAIR_W / 2.0 - 0.06), 2.75, -L - 3.3), 0.022, trim)
	VetKit.box(c, Vector3(STAIR_W + 0.3, 0.14, 0.5), Vector3(STAIR_X, LIFT_H + 0.35, -L - 0.14), dark)
	VetKit.box(c, Vector3(STAIR_W, 3.0, 0.1), Vector3(STAIR_X, 3.2, -L - 3.6), paint("void"))
	VetKit.box(c, Vector3(STAIR_W, 0.1, 3.6), Vector3(STAIR_X, 4.4, -L - 2.0), paint("void"))
	return out


## The chain across the stairs, or lying where the droids dropped it.
static func chain(up: Node3D, down: bool) -> Node3D:
	var n := _node(up, "Chain", Vector3(STAIR_X, 0, -L + 0.16))
	var m := paint("steel")
	var link := func(a: Vector3, b: Vector3, turn: float) -> void:
		var k := S.lathe(n, [[0.022, 0.006], [0.03, 0.0], [0.022, -0.006], [0.015, 0.0], [0.022, 0.006]], m, (a + b) / 2.0, 8)
		var way := (b - a).normalized()
		k.basis = Basis(way, turn) * Basis.looking_at(way, Vector3.UP if absf(way.y) < 0.95 else Vector3.RIGHT) * Basis.from_scale(Vector3(1.0, 1.0, 1.35))
	var pts := []
	if down:
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		var p := Vector3(-0.95, 0.012, 0.2)
		var a := 0.3
		for i in 46:
			pts.append(p)
			a += rng.randf_range(-0.55, 0.55)
			p += Vector3(cos(a), 0, sin(a) * 0.7) * 0.05
			p.z = clampf(p.z, 0.05, 0.8)
	else:
		for row in 2:
			for i in 43:
				var u := i / 42.0
				var q := Vector3(lerpf(-1.05, 1.05, u), (1.02 if row == 0 else 0.86) - sin(u * PI) * (0.2 + 0.05 * row), 0.02 * row)
				pts.append(q)
			pts.append(null)
	for i in pts.size() - 1:
		if pts[i] != null and pts[i + 1] != null:
			link.call(pts[i], pts[i + 1], PI / 2.0 if i % 2 else 0.0)
	if not down:
		VetKit.box(n, Vector3(0.09, 0.1, 0.035), Vector3(0.06, 0.66, 0.035), paint("trim"))
		VetKit.box(n, Vector3(0.5, 0.2, 0.012), Vector3(-0.4, 0.62, 0.05), paint("paper"))
		VetKit.words(n, "STAIRS CLOSED", Vector3(-0.4, 0.62, 0.058), 0, 0.0013, Color("7a2a20"), 44)
	else:
		VetKit.box(n, Vector3(0.09, 0.035, 0.1), Vector3(0.5, 0.02, 0.5), paint("trim"), Vector3(0, 30, 0))
		VetKit.box(n, Vector3(0.5, 0.012, 0.2), Vector3(-0.2, 0.008, 0.95), paint("paper"), Vector3(0, -24, 0))
	VetKit.weld(n)
	return n


## Inside the lift that works, all of it that you see before its doors shut: the
## same car as VetLiftKit's, plate for plate (that one has its doors at -z).
static func car(up: Node3D, night := false) -> Node3D:
	var n := _node(up, "Car", Vector3(LIFT_X, 0, -L - 0.36 - 1.2))
	var c := _node(n, "Inside", Vector3.ZERO, 180.0)
	var wall := VetKit.worn(Color("7d705c"), 5.2, 0.30, 0.5, 0.2, 0.2)
	var trim := VetKit.worn(Color("8a6a38"), 2.0, 0.5, 0.32, 0.7, 0.1)
	var dark := VetKit.worn(Color("23252a"), 3.0, 0.5, 0.55, 0.3, 0.2)
	var w := VetLiftKit.LW / 2.0
	var d := VetLiftKit.LD / 2.0
	var h := VetLiftKit.LH
	var rail := VetLiftKit.RAIL
	# (floor and roof reach past the walls: no crack of light along the edges)
	VetKit.box(c, Vector3(2.66, 0.06, 2.48), Vector3(0, -0.03, 0.03), VetKit.worn(Color("4a453e"), 1.1, 0.9, 0.7, 0.1, 0.0))
	VetKit.box(c, Vector3(2.66, 0.06, 2.48), Vector3(0, h + 0.03, 0.03), dark)
	for s in [-1.0, 1.0]:
		VetKit.box(c, Vector3(0.06, h, 2.46), Vector3(s * (w + 0.03), h / 2.0, 0.03), dark)
		for i in 3:
			for r in [[1.32, 1.74], [0.86, 0.57]]:
				var z := -d + (i + 0.5) * d * 2.0 / 3.0
				VetKit.box(c, Vector3(0.02, r[0], d * 2.0 / 3.0 - 0.05), Vector3(s * (w - 0.01), r[1], z), wall)
				VetKit.box(c, Vector3(w * 2.0 / 3.0 - 0.05, r[0], 0.02), Vector3(-w + (i + 0.5) * w * 2.0 / 3.0, r[1], d - 0.01), wall)
		VetKit.box(c, Vector3(0.03, 0.1, d * 2.0 - 0.055), Vector3(s * (w - 0.015), 0.06, 0.0275), trim)
		# the rails: each on its three arms, a knob on either end
		VetKit.rod(c, Vector3(s * rail, 1.08, -d + 0.12), Vector3(s * rail, 1.08, d - 0.12), 0.021, trim)
		for z in [-0.95, 0.0, 0.95]:
			VetKit.rod(c, Vector3(s * rail, 1.08, z), Vector3(s * w, 1.04, z), 0.012, trim)
		for z in [-d + 0.12, d - 0.12]:
			VetKit.ball(c, Vector3(s * rail, 1.08, z), 0.024, trim, 12)
		VetKit.box(c, Vector3(0.44, h, 0.06), Vector3(s * (LIFT_W / 2.0 + 0.232), h / 2.0, -1.17), wall)
	VetKit.box(c, Vector3(w * 2.0 + 0.1, h, 0.06), Vector3(0, h / 2.0, d + 0.03), dark)
	VetKit.box(c, Vector3(w * 2.0, 0.1, 0.03), Vector3(0, 0.06, d - 0.015), trim)
	VetKit.rod(c, Vector3(-w + 0.12, 1.08, d - 0.075), Vector3(w - 0.12, 1.08, d - 0.075), 0.021, trim)
	for x in [-1.0, 0.0, 1.0]:
		VetKit.rod(c, Vector3(x, 1.08, d - 0.075), Vector3(x, 1.04, d), 0.012, trim)
	# Over the doors and beside them: the floor it's at, its buttons, what it carries.
	VetKit.box(c, Vector3(1.6, 0.27, 0.05), Vector3(0, 2.42, -1.16), wall)
	VetKit.box(c, Vector3(0.52, 0.2, 0.03), Vector3(0, 2.42, -1.126), VetKit.worn(Color("101113"), 0.5, 0.3, 0.3))
	var pn := Vector3(1.0, 1.32, -1.130)
	VetKit.box(c, Vector3(0.3, 0.84, 0.02), pn, trim)
	VetKit.box(c, Vector3(0.2, 0.1, 0.012), pn + Vector3(0, 0.345, 0.014), dark)
	var caps := []
	for i in 40:
		caps.append([Vector2(-0.108 + (i % 5) * 0.054, -0.252 + (i / 5) * 0.072), Vector2(0.036, 0.036), Color("fff2dc"), (i * 7 + i / 5) % 30])
	var tray := RangeKit.Heap.new([])
	LampKit.add_keys(tray, Transform3D(Basis.IDENTITY, pn + Vector3(0, -0.078, 0.006)), LampKit.keys(Vector2(0.27, 0.56), caps), LampKit.own_keys(Color.WHITE, 0.02 if night else 0.10))
	tray.done(c)
	VetKit.box(c, Vector3(0.3, 0.42, 0.006), Vector3(-1.0, 1.55, -1.137), VetKit.worn(Color("d9d2be"), 0.5, 0.5, 0.9, 0, 0))
	VetKit.words(c, "MAX. LOAD\n8 PERSONS", Vector3(-1.0, 1.62, -1.130), 0, 0.0011, Color("3a342a"), 44)
	VetKit.words(c, "PRISM COURT\nHOUSING OFFICE", Vector3(-1.0, 1.44, -1.130), 0, 0.0007, Color("5a5244"), 40)
	# The lamp for when the others are out: a dome in a cage.
	var bulb := Vector3(-0.90, 2.33, -1.042)
	VetKit.box(c, Vector3(0.23, 0.04, 0.215), Vector3(bulb.x, 2.437, -1.040), dark)
	VetKit.box(c, Vector3(0.16, 0.13, 0.02), Vector3(bulb.x, 2.36, -1.135), dark)
	VetKit.lathe(c, [[0.0, 2.386], [0.074, 2.386], [0.094, 2.394], [0.094, 2.418]], dark, Vector3(bulb.x, 0, bulb.z), 32)
	VetKit.ball(c, bulb, 0.072, VetKit.worn(Color("5a1a12"), 0.4, 0.4, 0.25, 0.0, 0.0), 18)
	var wire := func(turn: float, down: float) -> Vector3:
		return bulb + Vector3(cos(turn) * sin(down), cos(down), sin(turn) * sin(down)) * 0.088
	for a in 6:
		for k in 7:
			VetKit.rod(c, wire.call(a * PI / 3, deg_to_rad(48.0 + k * 17.0)), wire.call(a * PI / 3, deg_to_rad(65.0 + k * 17.0)), 0.0034, dark)
	for down in [97.0, 167.0]:
		for a in 24:
			VetKit.rod(c, wire.call(a * TAU / 24, deg_to_rad(down)), wire.call((a + 1) * TAU / 24, deg_to_rad(down)), 0.0034, dark)
	# The hatch in its roof, the grilles, the lamp.
	for s in [-1.0, 1.0]:
		VetKit.box(c, Vector3(0.05, 0.05, 0.80), Vector3(s * 0.335, h - 0.012, 0.60), trim)
		VetKit.box(c, Vector3(0.72, 0.05, 0.05), Vector3(0, h - 0.012, 0.60 + s * 0.375), trim)
	VetKit.box(c, Vector3(0.62, 0.02, 0.70), Vector3(0, h - 0.004, 0.60), VetKit.worn(Color("54565a"), 1.4, 0.8, 0.5, 0.45, 0.0))
	VetKit.box(c, Vector3(0.44, 0.012, 0.06), Vector3(0, h - 0.016, 0.60), dark)
	VetKit.box(c, Vector3(0.06, 0.012, 0.52), Vector3(0, h - 0.0165, 0.60), dark)
	VetKit.rod(c, Vector3(-0.09, h - 0.045, 0.84), Vector3(0.09, h - 0.045, 0.84), 0.009, trim)
	for x in [-0.09, 0.09]:
		VetKit.rod(c, Vector3(x, h - 0.045, 0.84), Vector3(x, h, 0.84), 0.009, trim)
	for g: Vector3 in VetLiftKit.GRILLES:
		VetKit.box(c, Vector3(0.24, 0.03, 0.62), Vector3(g.x, h - 0.01, g.z), paint("void"))
		for s in [-1.0, 1.0]:
			VetKit.box(c, Vector3(0.27, 0.025, 0.025), Vector3(g.x, h - 0.03, g.z + s * 0.31), trim)
		for i in 8:
			VetKit.box(c, Vector3(0.236, 0.02, 0.018), Vector3(g.x, h - 0.03, g.z - 0.26 + i * 0.075), trim, Vector3(28, 0, 0))
	for s in [-1.0, 1.0]:
		LampKit.on(c, Vector3(0.58, 0.03, 0.8), Vector3(s * 0.30, h - 0.012, -0.32), Color("ffeccc"), 1.35, {"out": Vector3.DOWN, "throw": 0.0, "lens_round": 0.02})
	VetKit.weld(n)
	var number := DotBoard.make(Vector2(0.48, 0.16), Vector2i(33, 11))
	n.add_child(number)
	number.position = Vector3(0, 2.42, 1.1095)
	number.rotation.y = PI
	number.write([] if night else [["1", 2, 1, Color("ffb347")]])
	return n


# ================================================================ pillars

## A broken lump of stone, six kinds, about one across.
static var _lumps: Array = []

static func lump(k: int) -> ArrayMesh:
	if _lumps.is_empty():
		var rng := RandomNumberGenerator.new()
		rng.seed = 77
		for j in 6:
			var cuts := []
			for i in 11:
				var n := Vector3(rng.randfn(), rng.randfn() * 1.2, rng.randfn()).normalized()
				cuts.append([n, rng.randf_range(0.34, 0.46)])
			_lumps.append(cut(cuts))
	return _lumps[k % 6]


## One of a pillar's courses with its edges knocked off, four kinds, one across.
static var _courses: Array = []

static func course(k: int) -> ArrayMesh:
	if _courses.is_empty():
		var rng := RandomNumberGenerator.new()
		rng.seed = 31
		for j in 4:
			var cuts := []
			for i in 10:
				var n := Vector3([-1.0, 0.0, 1.0][rng.randi() % 3], [-1.0, 1.0][i % 2], [-1.0, 0.0, 1.0][rng.randi() % 3]) + Vector3(rng.randf_range(-0.3, 0.3), rng.randf_range(-0.3, 0.3), rng.randf_range(-0.3, 0.3))
				var reach := (absf(n.x) + absf(n.y) + absf(n.z)) * 0.5
				n /= reach
				cuts.append([n, 1.0 - rng.randf_range(0.03, 0.13)])
			# (one side of it has broken off slanting)
			var n1 := Vector3(1.0, rng.randf_range(-0.5, 0.5), rng.randf_range(-0.5, 0.5))
			cuts.append([n1, rng.randf_range(0.30, 0.42)])
			_courses.append(cut(cuts))
	return _courses[k % 4]


## A broken board, four kinds, one across: it is as long as x, and its ends have
## splintered.
static var _planks: Array = []

static func plank(k: int) -> ArrayMesh:
	if _planks.is_empty():
		var rng := RandomNumberGenerator.new()
		rng.seed = 12
		for j in 4:
			var faces := []
			for i in 4:
				for f: Array in _cut([[Vector3(1, 0, rng.randf_range(-0.12, 0.12)), rng.randf_range(0.32, 0.5)], [Vector3(-1, 0, rng.randf_range(-0.12, 0.12)), rng.randf_range(0.36, 0.5)]]):
					var n: Vector3 = f[0]
					faces.append([Vector3(n.x, n.y, n.z * 4.0).normalized(), (f[1] as Array).map(func(p: Vector3) -> Vector3: return Vector3(p.x, p.y, (p.z + i - 1.5) / 4.0))])
			_planks.append(_faced(faces))
	return _planks[k % 4]


## A block one across with that much cut off it. cuts: [which way a cut faces,
## how far out it is], in turn.
static func cut(cuts: Array) -> ArrayMesh:
	return _faced(_cut(cuts))


## Its faces: [which way it looks, its corners in turn].
static func _cut(cuts: Array) -> Array:
	var faces := []
	for a in 3:
		for s: float in [-0.5, 0.5]:
			var n := Vector3.ZERO
			n[a] = signf(s)
			var x := Vector3.ZERO
			x[(a + 1) % 3] = 0.5
			var y := n.cross(x)
			faces.append([n, [n * 0.5 + x + y, n * 0.5 - x + y, n * 0.5 - x - y, n * 0.5 + x - y]])
	for c: Array in cuts:
		var n: Vector3 = c[0]
		var d: float = c[1]
		var rim := []
		var left := []
		for f: Array in faces:
			var on: Array = f[1]
			var kept := []
			for i in on.size():
				var p: Vector3 = on[i]
				var q: Vector3 = on[(i + 1) % on.size()]
				var a := n.dot(p) - d
				var b := n.dot(q) - d
				if a <= 0.0:
					kept.append(p)
				if a * b < 0.0:
					var m := p.lerp(q, a / (a - b))
					kept.append(m)
					rim.append(m)
			if kept.size() > 2:
				left.append([f[0], kept])
		if rim.size() > 2:
			var mid := Vector3.ZERO
			for p: Vector3 in rim:
				mid += p / rim.size()
			var x := ((rim[0] as Vector3) - mid).normalized()
			var y := n.normalized().cross(x)
			rim.sort_custom(func(p: Vector3, q: Vector3) -> bool: return atan2((p - mid).dot(y), (p - mid).dot(x)) < atan2((q - mid).dot(y), (q - mid).dot(x)))
			left.append([n.normalized(), rim])
			faces = left
	return faces


static func _faced(faces: Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for f: Array in faces:
		var on: Array = f[1]
		for i in range(1, on.size() - 1):
			var t := [on[0], on[i], on[i + 1]]
			if ((t[1] as Vector3) - (t[0] as Vector3)).cross((t[2] as Vector3) - (t[0] as Vector3)).dot(f[0]) > 0.0:
				t = [on[0], on[i + 1], on[i]]        # (clockwise seen from outside)
			for p: Vector3 in t:
				st.set_normal(f[0])
				st.add_vertex(p)
	return st.commit()


## A pillar's stone where it has broken: that much of it (metres, from its
## middle), in small blocks. shape(u, v, w) gives the cuts of the block at that
## share of the size. What was its outside is still smooth.
static func _broken_off(n: Node3D, at: Vector3, size: Vector3, many: Vector3i, shape: Callable) -> void:
	var each := size / Vector3(many)
	for i in many.x:
		for j in many.y:
			for k in many.z:
				var c := Vector3i(i, j, k)
				var u := (Vector3(c) + Vector3.ONE * 0.5) / Vector3(many)
				var old := []
				var raw := []
				for f: Array in _cut(shape.call(u.x, u.y, u.z)):
					var out := false
					for a: int in [0, 2]:
						out = out or (f[0][a] < -0.999 and c[a] == 0) or (f[0][a] > 0.999 and c[a] == many[a] - 1)
					(old if out else raw).append(f)
				for e: Array in [[old, "pale"], [raw, "broken"]]:
					if (e[0] as Array).is_empty():
						continue
					var m := MeshInstance3D.new()
					m.mesh = _faced(e[0])
					m.material_override = paint(e[1])
					n.add_child(m)
					m.transform = Transform3D(Basis.from_scale(each), at + (u - Vector3.ONE * 0.5) * size)


static func rock(up: Node3D, at: Vector3, size: Vector3, rng: RandomNumberGenerator, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = lump(rng.randi())
	m.material_override = mat
	up.add_child(m)
	m.transform = Transform3D(Basis.from_euler(Vector3(rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU)) * Basis.from_scale(size), at)
	return m


## One pillar, floor to ceiling, in courses of stone. state 0 whole, 1 with a
## bite out of the side the street is on, 2 gone: a stump, and what still hangs
## from the ceiling.
static func pillar(up: Node3D, at: Vector3, state: int, seed := 1, lit := false) -> Node3D:
	var n := _node(up, "Pillar%d" % state, at)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed * 31 + state
	var pale := paint("pale")
	var dark := paint("dark")
	var broken := paint("broken")
	var p := PILLAR
	VetKit.box(n, Vector3(p + 0.14, 0.3, p + 0.14), Vector3(0, 0.15, 0), dark)
	VetKit.box(n, Vector3(p + 0.14, 0.22, p + 0.14), Vector3(0, H - 0.11, 0), dark)
	var course := 0.405
	for i in 15:
		var y := 0.3 + course * (i + 0.5)
		if y + course / 2.0 > H - 0.15:
			break
		var gone := false
		if state == 1:
			gone = y > 1.0 and y < 2.15
		elif state == 2:
			gone = y > 0.95 and y < 4.3
		if gone:
			continue
		if state == 2 and (y > 0.75 and y < 0.96 or y > 4.29 and y < 4.75):
			# (the last of it that stands, and the first of it that hangs)
			var s := 1.0 if y < 1.5 else -1.0
			_broken_off(n, Vector3(0, y + s * 0.06, 0), Vector3(p, course + 0.12, p), Vector3i(3, 1, 3), func(_u: float, _v: float, _w: float) -> Array:
				return [[Vector3(rng.randf_range(-0.35, 0.35), s, rng.randf_range(-0.35, 0.35)), rng.randf_range(-0.05, 0.38)], [Vector3(rng.randf_range(-0.8, 0.8), s, rng.randf_range(-0.8, 0.8)), rng.randf_range(0.1, 0.5)]])
			if s > 0.0:
				for j in 4:
					rock(n, Vector3(rng.randf_range(-0.26, 0.26), y + 0.17, rng.randf_range(-0.26, 0.26)), Vector3(rng.randf_range(0.1, 0.22), rng.randf_range(0.08, 0.16), rng.randf_range(0.1, 0.22)), rng, broken)
			continue
		VetKit.box(n, Vector3(p, course - 0.012, p), Vector3(0, y, 0), pale)
	if state < 2:
		VetKit.box(n, Vector3(p + 0.03, 0.05, p + 0.03), Vector3(0, 2.73, 0), paint("trim"))
		VetKit.box(n, Vector3(p - 0.03, H - 0.4 if state == 0 else 0.7, p - 0.03), Vector3(0, H / 2.0 if state == 0 else 0.64, 0), dark)
		lightbox(n, Vector3(p + 0.012, 0.03, p + 0.012), Vector3(0, 2.675, 0), WARM, 1.5 if lit else 0.06)
	if state == 0:
		# Steel round its foot where the trolleys go by, and which pillar it is.
		for sx in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				VetKit.box(n, Vector3(0.09, 1.16, 0.09), Vector3(sx * (p / 2.0 - 0.027), 0.88, sz * (p / 2.0 - 0.027)), paint("panel"))
		for turn in 2:
			var side := _node(n, "Side", Vector3.ZERO, turn * 180.0)
			S.plate(side, 0.44, 0.56, 0.03, 0.08, 0.01, dark, Vector3(0, 2.02, p / 2.0 - 0.004))
			load("res://scripts/veteran/vet_lobby_things.gd").glyphs(side, 700 + seed, 1, 0.26, Vector3(0, 2.06, p / 2.0 + 0.0275), paint("trim"))
			lightbox(side, Vector3(0.24, 0.022, 0.008), Vector3(0, 1.82, p / 2.0 + 0.027), Color("6fc8ff"), 0.9 if lit else 0.05)
	if state == 1:
		VetKit.box(n, Vector3(p - 0.03, H - 2.5, p - 0.03), Vector3(0, 2.36 + (H - 2.5) / 2.0, 0), dark)
		# What is left at the back of the bite, and the iron in it.
		for i in 3:
			_broken_off(n, Vector3(0, 0.3 + course * (i + 2.5), 0), Vector3(p, course - 0.012, p), Vector3i(4, 2, 1), func(_u: float, v: float, _w: float) -> Array:
				var t := (i + v) / 3.0 * 2.0 - 1.0
				var to := 0.5 - 0.62 * (1.0 - pow(absf(t), 1.7)) + rng.randf_range(-0.07, 0.07)
				var lean := -signf(t) * absf(t) * 0.45 + rng.randf_range(-0.2, 0.2)
				return [[Vector3(rng.randf_range(-0.3, 0.3), lean, 1.0), to], [Vector3(rng.randf_range(-0.7, 0.7), rng.randf_range(-0.5, 0.5), 1.0), to + rng.randf_range(0.0, 0.16)]])
		for j in 5:
			rock(n, Vector3(rng.randf_range(-0.28, 0.28), 1.13, rng.randf_range(0.0, 0.3)), Vector3(rng.randf_range(0.08, 0.2), rng.randf_range(0.06, 0.13), rng.randf_range(0.08, 0.18)), rng, broken)
		for x in [-0.27, 0.27]:
			VetKit.cable(n, [Vector3(x, 0.9, 0.27), Vector3(x * 1.25, 1.55, 0.36), Vector3(x, 2.3, 0.27)], 0.011, paint("rubber"))
	if state == 2:
		for i in 7:
			var x := rng.randf_range(-0.28, 0.28)
			var z := rng.randf_range(-0.28, 0.28)
			VetKit.cable(n, [Vector3(x, 0.85, z), Vector3(x * 1.2, 1.15, z * 1.2), Vector3(x * 1.6 + rng.randf_range(-0.2, 0.2), rng.randf_range(1.25, 1.65), z * 1.6 + rng.randf_range(-0.2, 0.2))], 0.011, paint("rubber"))
			VetKit.cable(n, [Vector3(x, 4.6, z), Vector3(x * 1.1, 4.1, z * 1.1), Vector3(x * 1.5, rng.randf_range(3.5, 3.9), z * 1.7)], 0.011, paint("rubber"))
	VetKit.weld(n)
	return n


## What came down with it, lying round its foot.
static func rubble(up: Node3D, at: Vector3, far := 1.5, many := 34, seed := 3) -> Node3D:
	var n := _node(up, "Rubble", at)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	for i in many:
		var a := rng.randf() * TAU
		var d := far * sqrt(rng.randf_range(0.12, 1.0))
		var k := rng.randf_range(0.06, 0.42) * (1.0 - 0.45 * d / far)
		rock(n, Vector3(sin(a) * d, k * 0.3, cos(a) * d), Vector3(k, k * 0.8, k * 0.95), rng, paint("pale") if i % 3 else paint("broken"))
	VetKit.weld(n)
	return n


# ================================================================ what stands in it

## A stone bench with a high back down its middle, to sit on from both sides.
## Its length is x.
static func bench(up: Node3D, at: Vector3, yaw := 0.0) -> Node3D:
	var n := _node(up, "Bench", at, yaw)
	for s in [-1.0, 1.0]:
		VetKit.box(n, Vector3(2.1, 0.07, 0.42), Vector3(0, 0.46, s * 0.27), paint("trim"))
		VetKit.box(n, Vector3(1.9, 0.42, 0.1), Vector3(0, 0.21, s * 0.2), paint("dark"))
		VetKit.box(n, Vector3(0.12, 1.1, 0.72), Vector3(s * 1.02, 0.55, 0), paint("dark"))
		VetKit.box(n, Vector3(0.16, 0.05, 0.76), Vector3(s * 1.02, 1.12, 0), paint("trim"))
	VetKit.box(n, Vector3(1.95, 1.0, 0.13), Vector3(0, 0.58, 0), paint("stone"))
	VetKit.box(n, Vector3(2.0, 0.06, 0.19), Vector3(0, 1.1, 0), paint("trim"))
	VetKit.weld(n)
	return n


## ... and after a bolt has been through it. What is left of it lies where it
## stood: there is a man right behind it.
static func bench_broken(up: Node3D, at: Vector3, yaw := 0.0) -> Node3D:
	var n := _node(up, "BenchBroken", at, yaw)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	VetKit.box(n, Vector3(0.12, 1.1, 0.66), Vector3(1.02, 0.55, 0), paint("dark"), Vector3(0, 0, 4))
	VetKit.box(n, Vector3(0.12, 1.1, 0.66), Vector3(-0.52, 0.27, 0), paint("dark"), Vector3(0, 3, -68))
	for s in [-1.0, 1.0]:
		VetKit.box(n, Vector3(0.9, 0.07, 0.42), Vector3(s * 0.6, 0.2 if s > 0 else 0.12, s * 0.06), paint("trim"), Vector3(s * 14, s * 9, s * -22))
	VetKit.box(n, Vector3(0.8, 0.07, 0.42), Vector3(0.12, 0.33, 0.05), paint("trim"), Vector3(8, 24, 9))
	for i in 20:
		var k := rng.randf_range(0.08, 0.34)
		var off := 0.4 - k * 0.6
		rock(n, Vector3(rng.randf_range(-0.9, 0.9), k * 0.35, rng.randf_range(-off, off)), Vector3(k * 1.3, k * 0.7, k), rng, paint("stone") if i % 2 else paint("broken"))
	VetKit.weld(n)
	return n


static func planter(up: Node3D, at: Vector3, size := Vector3(1.5, 0.62, 0.9), yaw := 0.0, tall := 0.95, seed := 1) -> Node3D:
	var n := _node(up, "Planter", at, yaw)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed * 7
	VetKit.box(n, Vector3(size.x, size.y, size.z), Vector3(0, size.y / 2.0, 0), paint("stone"))
	VetKit.box(n, Vector3(size.x + 0.06, 0.06, size.z + 0.06), Vector3(0, size.y - 0.02, 0), paint("pale"))
	VetKit.box(n, Vector3(size.x - 0.14, 0.03, size.z - 0.14), Vector3(0, size.y + 0.006, 0), paint("soil"))
	VetKit.weld(n)
	# (one that stands up and two that lie about its foot)
	var turn := rng.randi() % 6 * 60.0
	var k := minf(tall / 1.85, size.z / 1.9)
	VetProps.put(n, "crystal_b", Vector3(rng.randf_range(-0.1, 0.1), size.y - 0.05, 0), 90.0 + rng.randf_range(-20.0, 20.0), k)
	VetProps.put(n, "crystal_a", Vector3(size.x * 0.28, size.y - 0.03, 0.05), turn, 0.72)
	VetProps.put(n, "crystal_a", Vector3(-size.x * 0.29, size.y - 0.03, -0.04), turn + 130.0, 0.66)
	return n


## Christophsis crystal, growing in a row.
static func crystals(up: Node3D, at: Vector3, half: float, tall: float, many: int, rng: RandomNumberGenerator) -> Node3D:
	var n := _node(up, "Crystals", at)
	for i in many:
		var c := MapLand.crystal("christophsis", rng.randf_range(tall * 0.5, tall), rng)
		n.add_child(c)
		c.position = Vector3(lerpf(-half, half, float(i) / maxi(many - 1, 1)), 0, rng.randf_range(-0.14, 0.14))
	VetKit.weld(n)
	return n


## Nobody has sat at it for a while. Its long side is z, its front to -x.
static func desk(up: Node3D, at: Vector3, night: bool) -> Node3D:
	var n := _node(up, "Desk", at)
	VetKit.box(n, Vector3(0.7, 1.04, 3.0), Vector3(0, 0.52, 0), paint("dark"))
	for i in 6:
		VetKit.box(n, Vector3(0.03, 0.86, 0.42), Vector3(-0.36, 0.52, -1.25 + i * 0.5), paint("wood"))
	VetKit.box(n, Vector3(0.95, 0.06, 3.1), Vector3(-0.04, 1.08, 0), paint("trim"))
	VetKit.box(n, Vector3(0.9, 1.04, 0.5), Vector3(0.55, 0.52, -1.25), paint("dark"))
	# A lamp, a terminal, a bell nobody answers, the book you sign in.
	S.lathe(n, [[0.0, 0.03], [0.09, 0.03], [0.1, 0.0]], paint("trim"), Vector3(0.05, 1.11, 1.1), 16)
	VetKit.cable(n, [Vector3(0.05, 1.12, 1.1), Vector3(0.12, 1.42, 1.1), Vector3(-0.08, 1.56, 1.1)], 0.011, paint("trim"))
	S.lathe(n, [[0.03, 0.09], [0.11, 0.0]], paint("trim"), Vector3(-0.09, 1.49, 1.1), 16, true)
	if not night:
		lightbox(n, Vector3(0.12, 0.012, 0.12), Vector3(-0.09, 1.492, 1.1), Color("ffdca0"), 2.4)
	VetKit.box(n, Vector3(0.05, 0.34, 0.46), Vector3(0.1, 1.33, 0.2), paint("rubber"), Vector3(0, 0, -8))
	VetKit.box(n, Vector3(0.12, 0.1, 0.12), Vector3(0.14, 1.14, 0.2), paint("rubber"))
	if not night:
		lightbox(n, Vector3(0.012, 0.28, 0.4), Vector3(0.13, 1.33, 0.2), Color("5fc4e8"), 0.7)
	S.lathe(n, [[0.0, 0.05], [0.03, 0.045], [0.045, 0.0]], paint("trim"), Vector3(-0.2, 1.11, -0.35), 14)
	VetKit.box(n, Vector3(0.24, 0.02, 0.34), Vector3(-0.2, 1.12, -0.8), paint("paper"), Vector3(0, 6, 0))
	# His chair, pushed back.
	VetKit.box(n, Vector3(0.44, 0.07, 0.44), Vector3(0.95, 0.5, 0.45), paint("wood"), Vector3(0, 24, 0))
	VetKit.box(n, Vector3(0.05, 0.6, 0.42), Vector3(1.15, 0.86, 0.36), paint("wood"), Vector3(0, 24, 6))
	for a in 4:
		VetKit.rod(n, Vector3(0.95, 0.47, 0.45) + Vector3(0.17 * (1 if a < 2 else -1), 0, 0.17 * (1 if a % 2 else -1)), Vector3(0.95, 0.0, 0.45) + Vector3(0.21 * (1 if a < 2 else -1), 0, 0.21 * (1 if a % 2 else -1)), 0.016, paint("trim"))
	VetKit.weld(n)
	return n


## Forty floors of letterboxes on the wall, and the board with the house rules.
static func letterboxes(up: Node3D, at: Vector3, yaw: float) -> Node3D:
	var n := _node(up, "Letterboxes", at, yaw)
	VetKit.box(n, Vector3(2.5, 1.36, 0.1), Vector3(0, 1.28, 0.05), paint("dark"))
	for r in 6:
		for i in 10:
			VetKit.box(n, Vector3(0.22, 0.19, 0.03), Vector3(-1.08 + i * 0.24, 0.74 + r * 0.215, 0.11), paint("trim") if (i * 7 + r * 3) % 11 else paint("door"))
			VetKit.box(n, Vector3(0.12, 0.012, 0.01), Vector3(-1.08 + i * 0.24, 0.79 + r * 0.215, 0.128), paint("void"))
	# (what is too big for a slot lies on the ledge under them)
	VetKit.box(n, Vector3(2.5, 0.03, 0.22), Vector3(0, 0.57, 0.11), paint("trim"))
	for x in [-1.05, 0.0, 1.05]:
		VetKit.box(n, Vector3(0.03, 0.12, 0.16), Vector3(x, 0.495, 0.08), paint("dark"))
	for e in [[-0.62, 0.15, 12.0, 0.16, 0.0], [-0.56, 0.14, -9.0, 0.15, 0.005], [0.34, 0.15, 24.0, 0.17, 0.0]]:
		VetKit.box(n, Vector3(e[3], 0.004, 0.11), Vector3(e[0], 0.5875 + e[4], e[1]), paint("paper"), Vector3(0, e[2], 0))
	VetKit.box(n, Vector3(0.2, 0.11, 0.13), Vector3(0.78, 0.641, 0.12), paint("wood"), Vector3(0, -8, 0))
	for e in [[2, 4], [7, 2], [5, 5]]:
		# a letter half in its slot
		VetKit.box(n, Vector3(0.1, 0.004, 0.09), Vector3(-1.08 + e[0] * 0.24, 0.79 + e[1] * 0.215, 0.165), paint("paper"), Vector3(10, 0, 0))
	VetKit.weld(n)
	return n


static func board(up: Node3D, at: Vector3, yaw: float, rows: Array) -> Node3D:
	var n := _node(up, "Board", at, yaw)
	S.plate(n, 0.84, 1.14, 0.05, 0.05, 0.008, paint("dark"))
	S.frame(n, 0.74, 1.04, 0.03, 0.03, 0.012, paint("trim"), Vector3(0, 0, 0.05))
	VetKit.box(n, Vector3(0.7, 1.0, 0.004), Vector3(0, 0, 0.055), paint("paper"))
	load("res://scripts/veteran/vet_lobby_things.gd").glyphs(n, rows[0].length(), 7, 0.035, Vector3(0, -0.455, 0.0605), paint("dark"))
	VetKit.weld(n)
	VetKit.words(n, rows[0], Vector3(0, 0.40, 0.063), 0, 0.0017, Color("7a2a20"), 44)
	# (the rest in one piece: it draws once)
	var rest := VetKit.words(n, "\n".join(rows.slice(1)), Vector3(0, 0.41 - rows.size() * 0.0735, 0.063), 0, 0.0012, Color("3a342a"), 44)
	rest.line_spacing = 0.147 / 0.0012 - rest.font.get_height(44)
	return n


## The cleaner's trolley: steel sides, a sack, bottles, a mop. Its bar is at
## -z, so he holds it with the thing between himself and the street.
## Gives back {node, tins: [the loose things on top], sack}.
static func trolley(up: Node3D, at: Vector3, yaw := 0.0) -> Dictionary:
	var n := _node(up, "Trolley", at, yaw)
	var c := _node(n, "Frame")
	var steel := paint("steel")
	var skin := VetKit.worn(Color("7f8f8a"), 0.9, 0.7, 0.45, 0.4, 0.1)
	VetKit.box(c, Vector3(0.71, 0.05, 1.05), Vector3(0, 0.2, 0), steel)
	VetKit.box(c, Vector3(0.71, 0.04, 0.594), Vector3(0, 0.86, 0.2), steel)
	VetKit.box(c, Vector3(0.74, 0.92, 0.035), Vector3(0, 0.66, 0.5), skin)
	for s in [-1.0, 1.0]:
		VetKit.box(c, Vector3(0.03, 0.64, 0.6), Vector3(s * 0.36, 0.54, 0.2), skin)
		for z in [-0.48, 0.48]:
			VetKit.rod(c, Vector3(s * 0.35, 0.18, z), Vector3(s * 0.35, 1.12 if z > 0 else 0.98, z), 0.016, steel)
			var w := S.lathe(c, [[0, 0.02], [0.06, 0.02], [0.075, 0.0], [0.06, -0.02], [0, -0.02]], paint("rubber"), Vector3(s * 0.33, 0.076, z), 14)
			w.rotation_degrees.z = 90
			VetKit.box(c, Vector3(0.05, 0.1, 0.05), Vector3(s * 0.33, 0.14, z), steel)
		VetKit.rod(c, Vector3(s * 0.35, 0.96, -0.48), Vector3(s * 0.3, 1.02, -0.74), 0.014, steel)
	VetKit.rod(c, Vector3(-0.33, 1.02, -0.74), Vector3(0.33, 1.02, -0.74), 0.018, paint("rubber"))
	VetKit.rod(c, Vector3(-0.35, 1.12, 0.48), Vector3(0.35, 1.12, 0.48), 0.014, steel)
	VetKit.box(c, Vector3(0.6, 0.18, 0.4), Vector3(0, 0.34, 0.2), VetKit.worn(Color("5a6a86"), 0.6, 0.8, 0.8, 0.0, 0.0))
	# A bucket on the bottom, on the side he stands.
	S.lathe(c, [[0.15, 0.27], [0.12, 0.0], [0, 0]], VetKit.worn(Color("a8443a"), 0.5, 0.6, 0.6, 0.0, 0.0), Vector3(0.17, 0.23, -0.3), 18, true)
	VetKit.weld(c)
	var sack := _node(n, "Sack", Vector3(-0.17, 0.24, -0.28))
	S.lathe(sack, [[0.13, 0.66], [0.17, 0.6], [0.19, 0.34], [0.16, 0.06], [0.0, 0.0]], VetKit.worn(Color("8d8672"), 0.5, 0.9, 0.95, 0.0, 0.0), Vector3.ZERO, 14, true)
	var tins: Array = []
	for e in [[-0.24, 0.32, "b8862f", 0.045, 0.24], [-0.1, 0.36, "3f7a8a", 0.04, 0.2], [0.05, 0.3, "8a8f96", 0.055, 0.16], [0.22, 0.34, "a33d2e", 0.045, 0.22], [0.16, 0.12, "d9d2be", 0.075, 0.12], [-0.05, 0.1, "d9d2be", 0.075, 0.12]]:
		var t := _node(n, "Tin", Vector3(e[0], 0.8835, e[1]))
		S.lathe(t, [[0.0, e[4]], [e[3] * 0.45, e[4]], [e[3] * 0.5, e[4] * 0.8], [e[3], e[4] * 0.66], [e[3], 0.0], [0, 0]], VetKit.worn(Color(String(e[2])), 0.4, 0.5, 0.5, 0.1, 0.0), Vector3.ZERO, 12)
		tins.append(t)
	var mop := _node(n, "Mop", Vector3(0.3, 0.2, 0.44))
	VetKit.rod(mop, Vector3.ZERO, Vector3(0.06, 1.5, -0.1), 0.012, paint("wood"))
	VetKit.box(mop, Vector3(0.24, 0.1, 0.07), Vector3(0.063, 1.5, -0.1), paint("paper"), Vector3(0, 20, 8))
	VetKit.weld(mop)
	tins.append(mop)
	VetKit.ride(n)
	return {"node": n, "tins": tins, "sack": sack}


## A mark a bolt leaves: a black star with a hot middle that goes out.
const SCORCH := "shader_type spatial; render_mode blend_mix, unshaded, depth_draw_never, cull_disabled, shadows_disabled; uniform float heat = 0.0; uniform float k = 1.0; uniform float turn = 0.0; float h(float x) { return fract(sin(x * 91.7) * 4375.5); } void fragment() { vec2 p = UV * 2.0 - 1.0; float r = length(p); float a = atan(p.y, p.x) + turn; float i = floor(a * 3.2); float f = fract(a * 3.2); float edge = mix(h(i), h(i + 1.0), smoothstep(0.0, 1.0, f)); float reach = 0.45 + 0.5 * edge; float s = 1.0 - smoothstep(reach * 0.25, reach, r); float core = 1.0 - smoothstep(0.0, 0.22, r); vec3 hot = vec3(1.0, 0.42, 0.12) * heat * (core * 6.0 + (1.0 - smoothstep(0.1, 0.4, r)) * 1.2); ALBEDO = vec3(0.012, 0.012, 0.015) + hot; ALPHA = clamp(s * 0.85 * k + core * heat, 0.0, 1.0); }"

static func scorch(up: Node3D, at: Vector3, out: Vector3, size := 0.7, heat := 0.0) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = CineKit.quad()
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.material_override = CineKit.shader_mat(SCORCH, {"heat": heat, "turn": hash(at) % 628 / 100.0})
	up.add_child(m)
	out = out.normalized()
	m.transform = Transform3D(Basis.looking_at(-out, Vector3.UP if absf(out.y) < 0.95 else Vector3.RIGHT) * Basis.from_scale(Vector3(size, size, 1.0)), at + out * 0.012)
	return m


## Broken glass over a floor: one mesh of flat bits.
static func glass_on(up: Node3D, lo: Vector2, hi: Vector2, y: float, many: int, seed := 9, towards := 1.7) -> MeshInstance3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in many:
		var at := Vector3(rng.randf_range(lo.x, hi.x), y + 0.015, lerpf(hi.y, lo.y, pow(rng.randf(), towards)))
		var b := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.12, 0.12))
		var w := rng.randf_range(0.02, 0.10)
		var d := rng.randf_range(0.02, 0.08)
		VetFront.shard(st, [Vector3(-w, 0, -d), Vector3(w * 0.7, 0, -d * 0.6), Vector3(w * 0.2, 0, d), Vector3(-w * 0.9, 0, d * 0.5)].map(func(v: Vector3) -> Vector3: return at + b * v), b * Vector3.UP)
	var m := MeshInstance3D.new()
	m.name = "GlassOnFloor"
	m.mesh = st.commit()
	m.material_override = VetFront.shard_mat()
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	up.add_child(m)
	return m


## For the front seen only from the street: enough of the lobby to look into.
static func hint(c: Node3D) -> void:
	VetKit.box(c, Vector3(W, 0.1, 17.8), Vector3(0, -0.06, -9.1), glow(Color("6b5a44"), 0.55))
	VetKit.box(c, Vector3(W, 0.1, 17.6), Vector3(0, H, -9.2), glow(Color("7a664a"), 0.6))
	VetKit.box(c, Vector3(W - 0.6, H, 0.1), Vector3(0, H / 2.0, -17.9), glow(Color("a98c62"), 0.75))
	for s in [-1.0, 1.0]:
		VetKit.box(c, Vector3(0.1, H, 17.6), Vector3(s * (W / 2.0 - 0.35), H / 2.0, -9.2), glow(Color("8c7350"), 0.62))
		VetKit.box(c, Vector3(WALK_W, 0.24, 16.0), Vector3(s * (W / 2.0 - WALK_W / 2.0 - 0.3), WALK_Y, -10), glow(Color("4a3d2c"), 0.5))
		lightbox(c, Vector3(0.04, 0.06, 16.0), Vector3(s * (W / 2.0 - WALK_W - 0.32), WALK_Y - 0.08, -10), Color("ffcf92"), 1.2)
		lightbox(c, Vector3(0.5, 0.04, 14.0), Vector3(s * 1.9, H - 0.08, -9.2), Color("ffe2b4"), 1.35)
	for p in PILLARS:
		VetKit.box(c, Vector3(PILLAR, H, PILLAR), p + Vector3(0, H / 2.0, 0), glow(Color("b39a72"), 0.62))
		VetKit.box(c, Vector3(PILLAR + 0.14, 0.3, PILLAR + 0.14), p + Vector3(0, 0.15, 0), glow(Color("3a3226"), 0.5))
	for x in [LIFT_X, LIFT2_X]:
		VetKit.box(c, Vector3(LIFT_W + 0.2, LIFT_H + 0.1, 0.1), Vector3(x, LIFT_H / 2.0, -17.84), glow(Color("7a5a2c"), 0.7))
		VetKit.box(c, Vector3(LIFT_W, LIFT_H, 0.1), Vector3(x, LIFT_H / 2.0, -17.8), glow(Color("8b8578"), 0.6))
	VetKit.box(c, Vector3(2.1, 1.1, 0.7), Vector3(0, 0.55, -5.7), glow(Color("5a4a34"), 0.5))
