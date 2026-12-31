class_name VetLobbyStreet
extends RefCounted
## The street before 1140 at night, the way the pilot runs it: thirty metres
## from the corner to the steps, parked speeders, a low wall, the food cart
## with its shutters down, and across it the houses, one of them with a window
## open. In the front's own space (VetFront): it runs along x, the front is on
## its -z side. The houses are the ones of the evening (VetWayCourt builds
## both), only shut and dark; so is the barricade at the end.

const Y := VetLobbyKit.STREET_Y
const S := preload("res://scripts/veteran/vet_flat_shapes.gd")
const FAR_Z := 17.4              # the houses across
const NEAR_Z := 3.0              # the houses on this side
const FROM_X := -35.0
const TO_X := 15.0


static func build(up: Node3D, rng: RandomNumberGenerator, night: bool) -> Dictionary:
	var out := {}
	var kit := VetLobbyKit
	# The ground, in strips, so that no strip has more than its share of lamps.
	for i in 5:
		_strip(up, i, rng, night)
	if night:
		_corner(up)
	_houses(up, night)
	# Lamps of crystal along the kerb, some of them out.
	var lamps := []
	for e in [[-26.5, 6.7, true], [-15.5, 14.2, true], [-8.4, 6.7, true], [7.4, 6.7, true], [2.5, 14.2, false], [-31.5, 14.2, false], [11.5, 14.2, true]]:
		lamp_post(up, Vector3(e[0], Y + (0.13 if float(e[1]) > 14.0 else 0.0), e[1]), rng, e[2])
		if e[2]:
			lamps.append(Vector3(e[0], Y + 2.7, e[1]))
	out.lamps = lamps
	out.speeders = [speeder(up, SPEEDERS[0][0], SPEEDERS[0][1], "speeder_b"), speeder(up, SPEEDERS[1][0], SPEEDERS[1][1], "speeder_c")]
	speeder(up, Vector3(6.0, Y, 12.6), 178.0, "speeder_f")
	speeder(up, Vector3(-31.8, Y, 12.7), 3.0, "speeder_e")
	# A post with a loudhailer on it.
	var post := VetLobbyKit._node(up, "Hailer", Vector3(-12.6, Y, 15.1))
	VetKit.rod(post, Vector3.ZERO, Vector3(0, 4.6, 0), 0.05, kit.paint("dark"))
	for s in [-1.0, 1.0]:
		var h := S.lathe(post, [[0.2, 0.0], [0.09, 0.22], [0.05, 0.36], [0.0, 0.36]], kit.paint("steel"), Vector3(s * 0.12, 4.4, 0), 14, true)
		h.rotation_degrees = Vector3(0, 0, s * 100.0)
	VetKit.weld(post)
	out.hailer = post
	return out


## Ten metres of it, from pavement to pavement.
static func _strip(up: Node3D, i: int, rng: RandomNumberGenerator, night: bool) -> void:
	var kit := VetLobbyKit
	var c := VetLobbyKit._node(up, "Street%d" % i)
	var x := FROM_X + 5.0 + i * 10.0
	VetKit.box(c, Vector3(10.0, 0.2, 8.6), Vector3(x, Y - 0.1, 10.3), kit.paint("paving"))
	VetKit.box(c, Vector3(10.0, 0.2, 3.2), Vector3(x, Y - 0.115, 4.4), kit.paint("kerb"))      # (a finger lower than the front's last step, which lies on it)
	VetKit.box(c, Vector3(10.0, 0.36, 3.0), Vector3(x, Y - 0.05, 16.1), kit.paint("kerb"))
	VetKit.box(c, Vector3(10.0, 0.012, 0.16), Vector3(x, Y + 0.004, 6.0), kit.paint("dark"))
	kit.lamp_row(c, Vector3(10.0, 0.026, 0.05), Vector3(x, Y + 0.013, 6.0), Vector3.UP, Color("a8e2ff"), 0.95 if night else 1.4, 1.25)
	kit.lamp_row(c, Vector3(10.0, 0.03, 0.05), Vector3(x, Y + 0.12, 14.58), Vector3.UP, Color("a8e2ff"), 0.95 if night else 1.4, 1.25)
	for k in 5:
		VetKit.box(c, Vector3(0.03, 0.004, 8.4), Vector3(x - 4.0 + k * 2.0, Y + 0.003, 10.3), kit.paint("dark"))
	for z in [8.2, 12.3]:
		VetKit.box(c, Vector3(10.0, 0.004, 0.03), Vector3(x, Y + 0.003, z), kit.paint("dark"))
	# A drain with its grating, and what the wind left against the kerb.
	VetKit.box(c, Vector3(0.7, 0.012, 0.4), Vector3(x + rng.randf_range(-3, 3), Y + 0.006, 6.4), kit.paint("void"))
	for k in 7:
		VetKit.box(c, Vector3(rng.randf_range(0.1, 0.24), 0.003, rng.randf_range(0.1, 0.3)), Vector3(x + rng.randf_range(-5, 5), Y + 0.017, rng.randf_range(6.7, 14.0)), kit.paint("paper"), Vector3(0, rng.randf() * 180.0, 0))
	VetKit.weld(c)


## Behind the corner he comes from: the last of the houses, and the open place
## the street runs out on, as far as the towers.
static func _corner(up: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 35
	_strip(up, -1, rng, true)
	var kit := VetLobbyKit
	var n := kit._node(up, "Place")
	var x := FROM_X - 10.0
	VetKit.box(n, Vector3(60.0, 0.2, 110.0), Vector3(x - 30.0, Y - 0.1, 10.0), kit.paint("paving"))
	for i in 9:
		VetKit.box(n, Vector3(0.05, 0.004, 110.0), Vector3(x - 2.0 - i * 4.0, Y + 0.003, 10.0), kit.paint("dark"))
	for i in 15:
		VetKit.box(n, Vector3(36.0, 0.004, 0.05), Vector3(x - 18.0, Y + 0.003, -18.0 + i * 4.0), kit.paint("dark"))
	for z in [4.4, 16.1]:
		VetKit.box(n, Vector3(0.2, 0.2, 3.0), Vector3(x - 0.1, Y - 0.04, z), kit.paint("pale"))
	VetKit.weld(n)
	for e in [[8.0, 86.0], [10.7, 93.0], [13.3, 88.0]]:
		barrier(up, Vector3(x - 2.6, Y, e[0]), e[1])
	for z in [3.0, 17.6]:
		lamp_post(up, Vector3(x - 5.0, Y, z), rng, false)
		VetKit.star(up, Vector3(x - 5.0, Y + 2.86, z), 1.1, Color("9fe0ff"), false)


## The two rows of houses, with their crystal and towers, and what shuts the
## far end. The town's own space has its zero at the shuttle's ramp; here it is
## the door.
static func _houses(up: Node3D, night: bool) -> void:
	var n := Node3D.new()
	n.name = "StreetHouses"
	up.add_child(n)
	n.position = -VetPortTown.HOUSE
	var t := VetPortTown.new(n, night)
	VetWayCourt.rows(t)
	VetWayCourt.bars(t)
	t.finish()
	VetPortKit.city(n, 1140, Vector2(48, -114), 170.0, [Rect2(-10, -146, 128, 62)], 0.0, 0.6 if night else 1.0, 26.0)
	for m in n.find_children("*", "GeometryInstance3D", true, false):
		(m as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func lamp_post(up: Node3D, at: Vector3, rng: RandomNumberGenerator, on: bool) -> void:
	var n := VetLobbyKit._node(up, "Lamp", at)
	S.lathe(n, [[0.045, 2.6], [0.05, 0.5], [0.09, 0.3], [0.12, 0.0]], VetLobbyKit.paint("dark"), Vector3.ZERO, 12)
	S.lathe(n, [[0.16, 2.66], [0.05, 2.5]], VetLobbyKit.paint("trim"), Vector3.ZERO, 12, true)
	VetKit.weld(n)
	VetLobbyKit.crystals(n, Vector3(0, 2.6, 0), 0.06, 0.5, 2, rng)
	if on:
		VetKit.star(n, Vector3(0, 2.86, 0), 1.3, Color("9fe0ff"), false)
		ShipKit.lamp(n, Vector3(0, 2.8, 0.0), Color("a8dcff"), 3.0, 8.5, false)


static func barrier(up: Node3D, at: Vector3, yaw: float) -> Node3D:
	var n := VetLobbyKit._node(up, "Barrier", at, yaw)
	var red := VetKit.worn(Color("8a3a30"), 0.8, 0.8, 0.6, 0.2, 0.2, Y)
	for y in [0.5, 0.95]:
		VetKit.box(n, Vector3(2.3, 0.2, 0.05), Vector3(0, y, 0), red if y > 0.9 else VetLobbyKit.paint("paper"))
	for s in [-1.0, 1.0]:
		VetKit.box(n, Vector3(0.06, 1.1, 0.06), Vector3(s * 0.95, 0.55, 0), VetLobbyKit.paint("dark"))
		VetKit.box(n, Vector3(0.08, 0.06, 0.7), Vector3(s * 0.95, 0.03, 0), VetLobbyKit.paint("dark"))
	VetKit.weld(n)
	return n


# ================================================================ a speeder

## The two you can get behind: where, and how they are turned (degrees).
const SPEEDERS := [[Vector3(-22.3, Y, 7.72), 4.0], [Vector3(-16.73, Y, 11.74), -24.0]]

## A parked speeder, 3.7 long along x (its nose to +x), 1.26 wide, 1.1 to 1.3 high.
static func speeder(up: Node3D, at: Vector3, yaw: float, kind: String) -> Node3D:
	var n := VetLobbyKit._node(up, "Speeder", at, yaw)
	VetProps.put(n, kind, Vector3.ZERO, 90.0)
	return n


# ================================================================ the wall and the cart

## A piece of the low wall, 1.4 long along z.
static func wall_bit(up: Node3D, at: Vector3, seed: int) -> Node3D:
	var n := VetLobbyKit._node(up, "WallBit", at)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var stone := VetKit.worn(Color("56698a"), 2.2, 0.7, 0.5, 0.1, 0.3, Y)
	for r in 3:
		var z := -0.7
		while z < 0.69:
			var l := minf(rng.randf_range(0.34, 0.62), 0.7 - z)
			if 0.7 - z - l < 0.16:
				l = 0.7 - z
			VetKit.box(n, Vector3(0.44 + rng.randf_range(-0.02, 0.02), 0.31, l - 0.014), Vector3(rng.randf_range(-0.012, 0.012), 0.16 + r * 0.325, z + l / 2.0), stone)
			z += l
	VetKit.box(n, Vector3(0.56, 0.09, 1.4), Vector3(0, 1.02, 0), VetLobbyKit.paint("kerb"))
	VetKit.weld(n)
	return n


static func wall_bit_broken(up: Node3D, at: Vector3, seed: int) -> Node3D:
	var n := VetLobbyKit._node(up, "WallBroken", at)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var stone := VetKit.worn(Color("56698a"), 2.2, 0.7, 0.5, 0.1, 0.3, Y)
	VetKit.box(n, Vector3(0.44, 0.24, 1.38), Vector3(0, 0.12, 0), stone)
	for i in 22:
		var k := rng.randf_range(0.1, 0.38)
		var x := rng.randf_range(-0.95, 0.5)
		var top := absf(i % 5 - 2) < 1 and absf(x) < 0.3
		# (what lies about is small, and so is what lies on top: he runs over it)
		k = minf(k, 0.22) if top else k * (1.0 if absf(x) < 0.32 else 0.4)
		VetLobbyKit.rock(n, Vector3(x, k * 0.32 + (0.17 if top else 0.0), rng.randf_range(-0.75, 0.75)), Vector3(k * 1.2, k * 0.8, k), rng, stone if i % 3 else VetLobbyKit.paint("broken"))
	VetKit.weld(n)
	return n


## A skip for the street's rubbish, 2.2 long along x, its lid half open.
static func skip(up: Node3D, at: Vector3, yaw := 0.0) -> Node3D:
	var n := VetLobbyKit._node(up, "Skip", at, yaw)
	var kit := VetLobbyKit
	var skin := VetKit.worn(Color("4c6a72"), 1.6, 0.9, 0.5, 0.5, 0.5, Y)
	var dark := kit.paint("dark")
	VetKit.box(n, Vector3(2.2, 0.98, 0.94), Vector3(0, 0.62, 0), skin)
	for i in 6:
		for s in [-1.0, 1.0]:
			VetKit.box(n, Vector3(0.07, 0.86, 0.05), Vector3(-0.95 + i * 0.38, 0.61, s * 0.485), skin)
	for y in [0.2, 1.1]:
		VetKit.box(n, Vector3(2.28, 0.09, 1.04), Vector3(0, y, 0), dark)
	# Its lid in two halves, one of them up on what sticks out of it.
	VetKit.box(n, Vector3(1.1, 0.045, 1.02), Vector3(-0.56, 1.17, 0), skin)
	VetKit.box(n, Vector3(1.1, 0.045, 1.02), Vector3(0.56, 1.28, 0.02), skin, Vector3(11, 0, 0))
	for e in [[0.3, 0.44, 24.0], [0.62, 0.4, -14.0], [0.9, 0.46, 50.0]]:
		VetKit.box(n, Vector3(0.3, 0.16, 0.22), Vector3(e[0], 1.19, e[1]), kit.paint("paper"), Vector3(8, e[2], 5))
	for x in [-0.86, 0.86]:
		for z in [-0.34, 0.34]:
			var w := S.lathe(n, [[0, 0.03], [0.07, 0.03], [0.085, 0.0], [0.07, -0.03], [0, -0.03]], kit.paint("rubber"), Vector3(x, 0.085, z), 14)
			w.rotation_degrees.x = 90
		VetKit.rod(n, Vector3(signf(x) * 1.14, 0.86, -0.3), Vector3(signf(x) * 1.14, 0.86, 0.3), 0.022, dark)
	# Bags beside it, and a crate somebody took apart.
	for e in [[-1.42, 0.12, 0.2, 0.3], [-1.5, 0.1, -0.24, 0.24]]:
		S.lathe(n, [[0.03, 0.62], [0.05, 0.54], [0.17, 0.42], [0.24, 0.2], [0.2, 0.03], [0.0, 0.0]], VetKit.worn(Color("2b3038"), 0.4, 0.7, 0.5, 0.1, 0.0), Vector3(e[0], 0, e[2]), 12)
	VetKit.weld(n)
	return n


## A wheel of the cart: the tyre, a steel rim and the cap of its hub.
static func _wheel(n: Node3D, at: Vector3, tilt: float) -> void:
	for ring in [[[[0, 0.03], [0.26, 0.03], [0.30, 0.0], [0.26, -0.03], [0, -0.03]], "rubber", 22], [[[0.15, 0.036], [0.20, 0.036], [0.20, -0.036], [0.15, -0.036], [0.15, 0.036]], "steel", 22], [[[0, 0.045], [0.05, 0.045], [0.06, 0.03], [0.06, -0.03], [0.05, -0.045], [0, -0.045]], "steel", 12]]:
		S.lathe(n, ring[0], VetLobbyKit.paint(ring[1]), at, ring[2]).rotation_degrees.x = tilt


## The lower half of the cart, `high` metres of it round the origin: a wooden box
## in an iron frame, painted panels let into its sides.
static func _chest(up: Node3D, xf: Transform3D, high: float) -> void:
	var n := Node3D.new()
	up.add_child(n)
	n.transform = xf
	var steel := VetLobbyKit.paint("steel")
	var red := VetKit.worn(Color("7c3527"), 0.7, 0.75, 0.7, 0.0, 0.0)
	VetKit.box(n, Vector3(1.7, high, 0.8), Vector3.ZERO, VetLobbyKit.paint("wood"))
	for s in [-1.0, 1.0]:
		for y in [-1.0, 1.0]:
			VetKit.box(n, Vector3(1.72, 0.045, 0.02), Vector3(0, y * (high / 2.0 - 0.03), s * 0.408), steel)
			VetKit.box(n, Vector3(0.02, 0.045, 0.82), Vector3(s * 0.858, y * (high / 2.0 - 0.03), 0), steel)
		for i in 4:
			VetKit.box(n, Vector3(0.045, high - 0.02, 0.018), Vector3(-0.8325 + i * 0.555, 0, s * 0.407), steel)
		for i in 3:
			VetKit.box(n, Vector3(0.44, high - 0.16, 0.012), Vector3(-0.555 + i * 0.555, 0, s * 0.402), red)
		for z in [-0.385, 0.385]:
			VetKit.box(n, Vector3(0.018, high - 0.02, 0.045), Vector3(s * 0.857, 0, z), steel)
		VetKit.box(n, Vector3(0.012, high - 0.16, 0.62), Vector3(s * 0.852, 0, 0), red)


## The food cart, shut for the night: boards up, the awning rolled, a lock on it.
static func cart(up: Node3D, at: Vector3, yaw: float) -> Node3D:
	var n := VetLobbyKit._node(up, "Cart", at, yaw)
	var kit := VetLobbyKit
	var wood := kit.paint("wood")
	var steel := kit.paint("steel")
	_chest(n, Transform3D(Basis.IDENTITY, Vector3(0, 0.70, 0)), 0.56)
	VetKit.box(n, Vector3(1.8, 0.05, 0.9), Vector3(0, 1.0, 0), steel)
	VetKit.box(n, Vector3(1.62, 0.72, 0.70), Vector3(0, 1.38, 0), kit.paint("void"))         # (no light comes through between the boards)
	for i in 6:
		VetKit.box(n, Vector3(0.275, 0.72, 0.05), Vector3(-0.70 + i * 0.28, 1.38, 0.38), VetKit.worn(Color("7a4a2c"), 0.7, 0.8, 0.6, 0.0, 0.0))
		VetKit.box(n, Vector3(0.275, 0.72, 0.05), Vector3(-0.70 + i * 0.28, 1.38, -0.38), VetKit.worn(Color("7a4a2c"), 0.7, 0.8, 0.6, 0.0, 0.0))
	for s in [-1.0, 1.0]:
		VetKit.box(n, Vector3(0.05, 0.72, 0.76), Vector3(s * 0.84, 1.38, 0), wood)
		for y in [1.10, 1.64]:            # (the battens that keep the boards together, and the bar's two staples)
			VetKit.box(n, Vector3(1.64, 0.06, 0.02), Vector3(0, y, s * 0.412), wood)
			VetKit.box(n, Vector3(0.02, 0.06, 0.72), Vector3(s * 0.872, y, 0), wood)
		VetKit.box(n, Vector3(0.04, 0.06, 0.035), Vector3(s * 0.66, 1.3, 0.418), steel)
		for z in [-0.38, 0.38]:
			VetKit.rod(n, Vector3(s * 0.82, 0.95, z), Vector3(s * 0.82, 2.05, z), 0.018, steel)
		for z in [-0.47, 0.47]:
			_wheel(n, Vector3(s * 0.55, 0.30, z), 90.0)
		VetKit.rod(n, Vector3(s * 0.7, 0.88, -0.38), Vector3(s * 0.7, 0.90, -0.55), 0.02, wood)
		VetKit.rod(n, Vector3(s * 0.55, 0.30, -0.44), Vector3(s * 0.55, 0.30, 0.44), 0.022, steel)
		VetKit.box(n, Vector3(0.06, 0.14, 0.5), Vector3(s * 0.55, 0.36, 0), steel)
	VetKit.rod(n, Vector3(-0.72, 0.90, -0.55), Vector3(0.72, 0.90, -0.55), 0.02, wood)
	VetKit.box(n, Vector3(1.8, 0.04, 0.9), Vector3(0, 1.78, 0), steel)
	VetKit.box(n, Vector3(1.9, 0.03, 1.0), Vector3(0, 2.06, 0), VetKit.worn(Color("a33d2e"), 0.7, 0.4, 0.9, 0.0, 0.0))
	VetKit.rod(n, Vector3(-0.95, 2.0, 0.55), Vector3(0.95, 2.0, 0.55), 0.06, VetKit.worn(Color("d9cdb4"), 0.7, 0.4, 0.9, 0.0, 0.0))
	VetKit.rod(n, Vector3(-0.9, 1.3, 0.42), Vector3(0.9, 1.3, 0.42), 0.014, steel)
	VetKit.box(n, Vector3(0.09, 0.1, 0.04), Vector3(0.1, 1.27, 0.44), kit.paint("trim"))
	VetKit.weld(n)
	return n


static func cart_broken(up: Node3D, at: Vector3, yaw: float) -> Node3D:
	var n := VetLobbyKit._node(up, "CartBroken", at, yaw)
	var kit := VetLobbyKit
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	_chest(n, Transform3D(Basis.from_euler(Vector3(deg_to_rad(4.0), deg_to_rad(5.0), deg_to_rad(9.0))), Vector3(0, 0.36, 0)), 0.5)
	VetKit.box(n, Vector3(1.8, 0.05, 0.9), Vector3(0.1, 0.665, 0.12), kit.paint("steel"), Vector3(6, 8, 11))
	VetKit.box(n, Vector3(1.9, 0.03, 1.0), Vector3(-0.2, 0.47, -0.52), VetKit.worn(Color("a33d2e"), 0.7, 0.4, 0.9, 0.0, 0.0), Vector3(-60, 6, 6))
	for i in 16:
		var long := rng.randf_range(0.25, 0.75)
		var x := rng.randf_range(-1.5, 1.5)
		var z := rng.randf_range(-1.2, 1.2)
		var lies := Vector3(rng.randf_range(-8, 8), rng.randf() * 180, rng.randf_range(-8, 8))
		# (away from it they lie flat: he runs over them)
		var far := absf(x) > 0.8 or absf(z) > 0.5
		VetKit.box(n, Vector3(0.24, 0.018 if far else 0.03, long), Vector3(x, 0.009 + 0.004 * (i % 4) if far else 0.03 + 0.02 * (i % 4), z), VetKit.worn(Color("7a4a2c"), 0.7, 0.8, 0.6, 0.0, 0.0), Vector3(0.0, lies.y, 0.0) if far else lies)
	for e in [[0.66, 0.3, 0.56, 80.0], [-0.84, 0.04, 0.64, 0.0], [0.5, 0.05, -0.56, 4.0]]:
		_wheel(n, Vector3(e[0], e[1], e[2]), e[3])
	for e in [[-0.36, 0.02, 0.64], [0.06, 0.02, 0.68], [-0.14, 0.162, 0.66]]:
		S.lathe(n, [[0, 0.14], [0.17, 0.14], [0.17, 0.0], [0, 0]], VetKit.worn(Color("b08a54"), 0.3, 0.6, 0.8, 0.0, 0.0), Vector3(e[0], e[1], e[2]), 18)
	VetKit.weld(n)
	return n
