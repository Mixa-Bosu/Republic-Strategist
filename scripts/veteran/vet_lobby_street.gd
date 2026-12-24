class_name VetLobbyStreet
extends RefCounted
## The street before 1140 at night, the way the pilot runs it: thirty metres
## from the corner to the steps, parked speeders, a low wall, the food cart
## with its shutters down, and across it the houses, one of them with a window
## open. In the front's own space (VetFront): it runs along x, the front is on
## its -z side.

const Y := VetLobbyKit.STREET_Y
const FAR_Z := 17.4              # the houses across
const NEAR_Z := 3.0              # the houses on this side
const FROM_X := -35.0
const TO_X := 15.0


static func build(up: Node3D, rng: RandomNumberGenerator, night: bool) -> Dictionary:
	var out := {}
	var kit := VetLobbyKit
	# The ground, in strips, so that no strip has more than its share of lamps.
	for i in 5:
		var c := VetLobbyKit._node(up, "Street%d" % i)
		var x := FROM_X + 5.0 + i * 10.0
		VetKit.box(c, Vector3(10.0, 0.2, 8.6), Vector3(x, Y - 0.1, 10.3), kit.paint("paving"))
		VetKit.box(c, Vector3(10.0, 0.2, 3.2), Vector3(x, Y - 0.1 + 0.0, 4.4), kit.paint("kerb"))
		VetKit.box(c, Vector3(10.0, 0.36, 3.0), Vector3(x, Y - 0.05, 16.1), kit.paint("kerb"))
		VetKit.box(c, Vector3(10.0, 0.012, 0.16), Vector3(x, Y + 0.004, 6.05), kit.paint("dark"))
		kit.lightbox(c, Vector3(10.0, 0.012, 0.05), Vector3(x, Y + 0.006, 6.05), Color("6fd0ff"), 0.85 if night else 1.3)
		kit.lightbox(c, Vector3(10.0, 0.03, 0.05), Vector3(x, Y + 0.12, 14.58), Color("6fd0ff"), 0.85 if night else 1.3)
		for k in 5:
			VetKit.box(c, Vector3(0.03, 0.004, 8.4), Vector3(x - 4.0 + k * 2.0, Y + 0.003, 10.3), kit.paint("dark"))
		for z in [8.2, 12.3]:
			VetKit.box(c, Vector3(10.0, 0.004, 0.03), Vector3(x, Y + 0.003, z), kit.paint("dark"))
		# A drain with its grating, and what the wind left against the kerb.
		VetKit.box(c, Vector3(0.7, 0.012, 0.4), Vector3(x + rng.randf_range(-3, 3), Y + 0.006, 6.4), kit.paint("void"))
		for k in 7:
			VetKit.box(c, Vector3(rng.randf_range(0.1, 0.24), 0.003, rng.randf_range(0.1, 0.3)), Vector3(x + rng.randf_range(-5, 5), Y + 0.006, rng.randf_range(6.3, 14.0)), kit.paint("paper"), Vector3(0, rng.randf() * 180.0, 0))
		VetKit.weld(c)
	_houses(up, rng, night)
	_nest(up, night)
	# Lamps of crystal along the kerb, some of them out.
	var lamps := []
	for e in [[-26.5, 6.7, true], [-15.5, 14.2, true], [-8.4, 6.7, true], [7.4, 6.7, true], [2.5, 14.2, false], [-31.5, 14.2, false], [11.5, 14.2, true]]:
		lamp_post(up, Vector3(e[0], Y + (0.13 if float(e[1]) > 14.0 else 0.0), e[1]), rng, e[2])
		if e[2]:
			lamps.append(Vector3(e[0], Y + 2.7, e[1]))
	out.lamps = lamps
	# The barriers that shut the far end, and the notice about it.
	for i in 3:
		barrier(up, Vector3(10.2 + (i % 2) * 0.35, Y, 7.6 + i * 2.5), 90.0 + i * 5.0)
	out.speeders = [speeder(up, SPEEDERS[0][0], SPEEDERS[0][1], "speeder_b"), speeder(up, SPEEDERS[1][0], SPEEDERS[1][1], "speeder_c")]
	speeder(up, Vector3(6.0, Y, 12.6), 178.0, "speeder_f")
	speeder(up, Vector3(-31.8, Y, 12.7), 3.0, "speeder_e")
	# A post with a loudhailer on it.
	var post := VetLobbyKit._node(up, "Hailer", Vector3(-12.6, Y, 15.1))
	VetKit.rod(post, Vector3.ZERO, Vector3(0, 4.6, 0), 0.05, kit.paint("dark"))
	for s in [-1.0, 1.0]:
		var h := VetKit.lathe(post, [[0.2, 0.0], [0.09, 0.22], [0.05, 0.36], [0.0, 0.36]], kit.paint("steel"), Vector3(s * 0.12, 4.4, 0), 14, true)
		h.rotation_degrees = Vector3(0, 0, s * 100.0)
	VetKit.weld(post)
	out.hailer = post
	return out


## Shops with their shutters down, and the crystal towers they are the foot of.
static func _houses(up: Node3D, rng: RandomNumberGenerator, night: bool) -> void:
	var kit := VetLobbyKit
	var near := [[-32.6, 5.8, 0], [-26.0, 5.6, 1], [-19.4, 7.4, 2], [-10.8, 7.6, 3], [9.4, 5.4, 4], [14.6, 4.6, 5]]
	for e in near:
		_shop(up, Vector3(e[0], Y, NEAR_Z), 0.0, e[1], int(e[2]), night, rng)
	for e in [[-31.0, 7.0, 6], [-23.2, 8.0, 7], [-14.6, 8.4, 8], [11.6, 8.0, 9]]:
		_shop(up, Vector3(e[0], Y + 0.13, FAR_Z), 180.0, e[1], int(e[2]), night, rng)
	var t := VetLobbyKit._node(up, "Towers")
	var lit := 0.85 if night else 1.0
	# [x, z, how thick, how high, where it begins]: those over the lobby begin
	# above its roof.
	for e in [[-34.0, -9.0, 6.6, 64, Y], [-23.8, -8.6, 7.2, 88, Y], [-13.4, -9.4, 5.2, 58, 7.4], [14.6, -8.4, 6.2, 74, 7.4],
			[-30.0, 29.4, 7.2, 72, Y], [-14.4, 30.0, 7.6, 96, Y], [1.0, 30.6, 7.0, 60, Y], [15.0, 29.6, 7.4, 84, Y],
			[-47.0, 2.0, 9.0, 70, Y], [-52.0, 18.0, 9.0, 110, Y], [28.0, 3.0, 8.0, 64, Y], [34.0, 16.0, 9.0, 120, Y], [-70.0, 8.0, 12.0, 150, Y], [60.0, 10.0, 12.0, 160, Y]]:
		VetKit.tower(t, rng, Vector3(e[0], e[4], e[1]), e[2], e[3], 5 + rng.randi() % 3, 0.0, lit, absf(float(e[0]) + 10.0) > 30.0)
	VetKit.weld(t)
	for m in t.get_children():
		if m is GeometryInstance3D:
			(m as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Crystal growing out of the walls, lit from inside.
	for e in [[-29.4, 3.6, 2.6], [-15.4, 3.3, 3.4], [-7.3, 3.4, 2.2], [7.5, 3.6, 2.8], [-26.9, 16.6, 3.0], [-19.0, 16.7, 2.4], [-9.6, 16.6, 3.6], [7.2, 16.6, 2.6]]:
		var here := float(e[1]) < 10.0
		var tall := float(e[2])
		var c := VetProps.put(up, "crystal_c" if tall > 2.5 else "crystal_b", Vector3(e[0], Y - 0.06, float(e[1]) + (-0.3 if here else 0.3)), rng.randi() % 6 * 60.0, tall / (4.0 if tall > 2.5 else 1.85))
		c.basis = Basis(Vector3.RIGHT, 0.09 if here else -0.09) * c.basis      # (out from the wall)
		VetProps.put(up, "crystal_a", Vector3(float(e[0]) + 1.0, Y - 0.03, float(e[1]) + (-0.2 if here else 0.2)), rng.randi() % 6 * 60.0, rng.randf_range(0.8, 1.15))


const SHUT := ["7a3b34", "2d5570", "6d6332", "5a3550", "3d5a46", "6b4a2c"]

## yaw 0 looks to +z.
static func _shop(up: Node3D, at: Vector3, yaw: float, w: float, which: int, night: bool, rng: RandomNumberGenerator) -> void:
	var kit := VetLobbyKit
	var n := VetLobbyKit._node(up, "Shop%d" % which, at, yaw)
	var skin := kit.paint("house" if which % 2 else "house2")
	var h := 4.2 + float(which % 3) * 0.7
	VetKit.box(n, Vector3(w, h, 2.4), Vector3(0, h / 2.0, -1.3), skin)
	VetKit.box(n, Vector3(w + 0.16, 0.24, 2.6), Vector3(0, h + 0.05, -1.3), kit.paint("dark"))
	for s in [-1.0, 1.0]:
		VetKit.box(n, Vector3(0.34, h, 0.4), Vector3(s * (w / 2.0 - 0.17), h / 2.0, 0.02), kit.paint("dark"))
	var sh := VetKit.worn(Color(SHUT[which % SHUT.size()]).lerp(Color("4a5868"), 0.45), 1.2, 0.8, 0.5, 0.4, 0.3, Y)
	# A shutter in slats, a door beside it, the sign over them.
	var sw := w * 0.56
	var sx := -w * 0.13
	VetKit.box(n, Vector3(sw + 0.16, 2.5, 0.14), Vector3(sx, 1.35, -0.06), kit.paint("dark"))
	for i in 15:
		VetKit.box(n, Vector3(sw, 0.13, 0.05), Vector3(sx, 0.2 + i * 0.155, 0.04 + (0.012 if i % 2 else 0.0)), sh)
	var dx := w * 0.31
	VetKit.box(n, Vector3(1.06, 2.3, 0.1), Vector3(dx, 1.15, -0.02), kit.paint("dark"))
	VetKit.box(n, Vector3(0.9, 2.1, 0.08), Vector3(dx, 1.08, 0.02), sh)
	VetKit.box(n, Vector3(0.04, 0.16, 0.05), Vector3(dx - 0.34, 1.05, 0.08), kit.paint("trim"))
	if which % 3 == 0:
		kit.lightbox(n, Vector3(0.5, 0.34, 0.03), Vector3(dx, 1.62, 0.055), Color("ffb868"), 0.8)
	VetKit.box(n, Vector3(w * 0.7, 0.42, 0.08), Vector3(sx, 3.0, 0.06), kit.paint("dark"))
	# The awning, folded back against the wall, and windows over it.
	VetKit.rod(n, Vector3(sx - sw / 2.0 - 0.1, 2.72, 0.2), Vector3(sx + sw / 2.0 + 0.1, 2.72, 0.2), 0.09, VetKit.worn(Color(SHUT[(which + 2) % SHUT.size()]), 0.7, 0.6, 0.9, 0.0, 0.0))
	if h > 4.4:
		for i in int(w / 1.5):
			var x := -w / 2.0 + 0.95 + i * 1.5
			VetKit.box(n, Vector3(0.86, 0.9, 0.06), Vector3(x, h - 0.72, -0.08), kit.paint("trim"))
			if rng.randf() < (0.3 if night else 0.6):
				kit.lightbox(n, Vector3(0.72, 0.76, 0.03), Vector3(x, h - 0.72, -0.045), Color("ffc27c"), 0.75)
			else:
				VetKit.box(n, Vector3(0.72, 0.76, 0.03), Vector3(x, h - 0.72, -0.045), kit.paint("void"))
	VetKit.weld(n)


## The house across from the door. One window of the first floor stands open.
static func _nest(up: Node3D, night: bool) -> void:
	var kit := VetLobbyKit
	var n := VetLobbyKit._node(up, "Across", Vector3(0.5, Y + 0.13, FAR_Z), 180.0)
	var w := 14.0
	var h := 12.0
	var skin := kit.paint("house")
	var wy: float = kit.NEST.y - (Y + 0.13)          # the height of the open window here
	# Stone round the open window, so that there is a hole.
	var hw := 0.62
	var hh := 0.62
	VetKit.box(n, Vector3(w / 2.0 - hw, h, 0.5), Vector3(-(w / 4.0 + hw / 2.0), h / 2.0, -0.25), skin)
	VetKit.box(n, Vector3(w / 2.0 - hw, h, 0.5), Vector3(w / 4.0 + hw / 2.0, h / 2.0, -0.25), skin)
	VetKit.box(n, Vector3(hw * 2.0, wy - hh, 0.5), Vector3(0, (wy - hh) / 2.0, -0.25), skin)
	VetKit.box(n, Vector3(hw * 2.0, h - wy - hh, 0.5), Vector3(0, (h + wy + hh) / 2.0, -0.25), skin)
	VetKit.box(n, Vector3(3.0, 3.0, 0.1), Vector3(0, wy, -2.6), kit.paint("void"))
	for s in [-1.0, 1.0]:
		VetKit.box(n, Vector3(0.1, 3.0, 2.2), Vector3(s * 1.4, wy, -1.5), kit.paint("void"))
		VetKit.box(n, Vector3(3.0, 0.1, 2.2), Vector3(0, wy + s * 1.4, -1.5), kit.paint("void"))
	VetKit.box(n, Vector3(w + 0.3, 0.3, 0.8), Vector3(0, h + 0.1, -0.3), kit.paint("dark"))
	for y in [3.3, 6.7, 10.0]:
		VetKit.box(n, Vector3(w + 0.1, 0.16, 0.62), Vector3(0, y, -0.25), kit.paint("dark"))
	for s in [-1.0, 1.0]:
		VetKit.box(n, Vector3(0.5, h, 0.7), Vector3(s * (w / 2.0 - 0.1), h / 2.0, -0.25), kit.paint("dark"))
	# The door and the shop windows, shut.
	VetKit.box(n, Vector3(1.3, 2.5, 0.1), Vector3(0.0, 1.25, 0.02), kit.paint("dark"))
	VetKit.box(n, Vector3(1.05, 2.3, 0.08), Vector3(0.0, 1.15, 0.06), kit.paint("wood"))
	for x in [-4.4, 4.4]:
		VetKit.box(n, Vector3(4.0, 2.1, 0.08), Vector3(x, 1.55, 0.02), kit.paint("dark"))
		for i in 13:
			VetKit.box(n, Vector3(3.8, 0.13, 0.05), Vector3(x, 0.62 + i * 0.155, 0.07 + (0.012 if i % 2 else 0.0)), VetKit.worn(Color("4a5560"), 1.2, 0.8, 0.5, 0.4, 0.3, Y))
	# The other windows: a few lit, one with somebody's washing.
	for row in 2:
		for i in 7:
			var x := -6.0 + i * 2.0
			var y := wy + row * 3.4
			if row == 0 and i == 3:
				continue
			VetKit.box(n, Vector3(1.24, 1.34, 0.08), Vector3(x, y, 0.01), kit.paint("trim"))
			var on := [[0, 5], [1, 1], [1, 6]].has([row, i])
			if on:
				kit.lightbox(n, Vector3(1.06, 1.16, 0.04), Vector3(x, y, 0.05), Color("ffc27c"), 0.7 if night else 0.9)
			else:
				VetKit.box(n, Vector3(1.06, 1.16, 0.04), Vector3(x, y, 0.05), kit.paint("void"))
			VetKit.box(n, Vector3(0.05, 1.16, 0.05), Vector3(x, y, 0.07), kit.paint("trim"))
			VetKit.box(n, Vector3(1.4, 0.08, 0.24), Vector3(x, y - 0.7, 0.08), kit.paint("dark"))
	# His: frame, sill, a curtain that blows.
	for s in [-1.0, 1.0]:
		VetKit.box(n, Vector3(0.09, hh * 2.0 + 0.1, 0.2), Vector3(s * (hw + 0.03), wy, 0.0), kit.paint("trim"))
	VetKit.box(n, Vector3(hw * 2.0 + 0.2, 0.09, 0.2), Vector3(0, wy + hh + 0.03, 0.0), kit.paint("trim"))
	VetKit.box(n, Vector3(1.5, 0.09, 0.3), Vector3(0, wy - hh - 0.04, 0.05), kit.paint("dark"))
	VetKit.weld(n)
	for m in n.get_children():
		if m is GeometryInstance3D:
			(m as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func lamp_post(up: Node3D, at: Vector3, rng: RandomNumberGenerator, on: bool) -> void:
	var n := VetLobbyKit._node(up, "Lamp", at)
	VetKit.lathe(n, [[0.045, 2.6], [0.05, 0.5], [0.09, 0.3], [0.12, 0.0]], VetLobbyKit.paint("dark"), Vector3.ZERO, 12)
	VetKit.lathe(n, [[0.16, 2.66], [0.05, 2.5]], VetLobbyKit.paint("trim"), Vector3.ZERO, 12, true)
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
		VetLobbyKit.rock(n, Vector3(rng.randf_range(-0.95, 0.5), k * 0.32 + (0.2 if absf(i % 5 - 2) < 1 else 0.0), rng.randf_range(-0.75, 0.75)), Vector3(k * 1.2, k * 0.8, k), rng, stone if i % 3 else VetLobbyKit.paint("broken"))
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
			var w := VetKit.lathe(n, [[0, 0.03], [0.07, 0.03], [0.085, 0.0], [0.07, -0.03], [0, -0.03]], kit.paint("rubber"), Vector3(x, 0.085, z), 14)
			w.rotation_degrees.x = 90
		VetKit.rod(n, Vector3(signf(x) * 1.14, 0.86, -0.3), Vector3(signf(x) * 1.14, 0.86, 0.3), 0.022, dark)
	# Bags beside it, and a crate somebody took apart.
	for e in [[-1.42, 0.12, 0.2, 0.3], [-1.5, 0.1, -0.24, 0.24]]:
		VetKit.lathe(n, [[0.03, 0.62], [0.05, 0.54], [0.17, 0.42], [0.24, 0.2], [0.2, 0.03], [0.0, 0.0]], VetKit.worn(Color("2b3038"), 0.4, 0.7, 0.5, 0.1, 0.0), Vector3(e[0], 0, e[2]), 12)
	VetKit.weld(n)
	return n


## The food cart, shut for the night: boards up, the awning rolled, a lock on it.
static func cart(up: Node3D, at: Vector3, yaw: float) -> Node3D:
	var n := VetLobbyKit._node(up, "Cart", at, yaw)
	var kit := VetLobbyKit
	var wood := kit.paint("wood")
	var steel := kit.paint("steel")
	VetKit.box(n, Vector3(1.7, 0.56, 0.8), Vector3(0, 0.70, 0), wood)
	VetKit.box(n, Vector3(1.8, 0.05, 0.9), Vector3(0, 1.0, 0), steel)
	for i in 6:
		VetKit.box(n, Vector3(0.275, 0.72, 0.05), Vector3(-0.70 + i * 0.28, 1.38, 0.38), VetKit.worn(Color("7a4a2c"), 0.7, 0.8, 0.6, 0.0, 0.0))
		VetKit.box(n, Vector3(0.275, 0.72, 0.05), Vector3(-0.70 + i * 0.28, 1.38, -0.38), VetKit.worn(Color("7a4a2c"), 0.7, 0.8, 0.6, 0.0, 0.0))
	for s in [-1.0, 1.0]:
		VetKit.box(n, Vector3(0.05, 0.72, 0.76), Vector3(s * 0.84, 1.38, 0), wood)
		for z in [-0.38, 0.38]:
			VetKit.rod(n, Vector3(s * 0.82, 0.95, z), Vector3(s * 0.82, 2.05, z), 0.018, steel)
		for z in [-0.47, 0.47]:
			var w := VetKit.lathe(n, [[0, 0.03], [0.26, 0.03], [0.30, 0.0], [0.26, -0.03], [0, -0.03]], kit.paint("rubber"), Vector3(s * 0.55, 0.30, z), 22)
			w.rotation_degrees.x = 90
		VetKit.rod(n, Vector3(s * 0.7, 0.86, -0.42), Vector3(s * 0.7, 0.92, -0.95), 0.02, wood)
	VetKit.rod(n, Vector3(-0.72, 0.92, -0.95), Vector3(0.72, 0.92, -0.95), 0.02, wood)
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
	VetKit.box(n, Vector3(1.7, 0.5, 0.8), Vector3(0, 0.36, 0), kit.paint("wood"), Vector3(4, 5, 9))
	VetKit.box(n, Vector3(1.8, 0.05, 0.9), Vector3(0.1, 0.6, 0.12), kit.paint("steel"), Vector3(14, 8, 11))
	VetKit.box(n, Vector3(1.9, 0.03, 1.0), Vector3(-0.4, 0.42, -0.72), VetKit.worn(Color("a33d2e"), 0.7, 0.4, 0.9, 0.0, 0.0), Vector3(-42, 16, 6))
	for i in 16:
		VetKit.box(n, Vector3(0.24, 0.03, rng.randf_range(0.25, 0.75)), Vector3(rng.randf_range(-1.5, 1.5), 0.03 + 0.02 * (i % 4), rng.randf_range(-1.2, 1.2)), VetKit.worn(Color("7a4a2c"), 0.7, 0.8, 0.6, 0.0, 0.0), Vector3(rng.randf_range(-8, 8), rng.randf() * 180, rng.randf_range(-8, 8)))
	for e in [[0.9, 0.3, 0.7, 84.0], [-1.0, 0.05, 0.6, 0.0], [0.6, 0.05, -1.0, 4.0]]:
		var w := VetKit.lathe(n, [[0, 0.03], [0.26, 0.03], [0.30, 0.0], [0.26, -0.03], [0, -0.03]], kit.paint("rubber"), Vector3(e[0], e[1], e[2]), 22)
		w.rotation_degrees.x = e[3]
	for i in 3:
		VetKit.lathe(n, [[0, 0.14], [0.17, 0.14], [0.17, 0.0], [0, 0]], VetKit.worn(Color("b08a54"), 0.3, 0.6, 0.8, 0.0, 0.0), Vector3(-0.4 + i * 0.6, 0.02, 1.0 - i * 0.3), 18)
	VetKit.weld(n)
	return n
