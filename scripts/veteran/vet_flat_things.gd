class_name VetFlatThings
extends RefCounted
## Ferris Odom's furniture, piece by piece: three chairs, no two the same, the
## good one his wife's; the tea machine with its lever; the cabinet of cards he
## carried home from the customs office the day they closed it; his wife herself,
## as big as a hand, turning in blue light. Each stands with its front to +z.
##
## Built from VetFlatShapes and VetKit's paint. VetFlatKit says where it all goes.

const S := preload("res://scripts/veteran/vet_flat_shapes.gd")
const Room := preload("res://scripts/veteran/vet_flat_room.gd")

const SEAT := 0.415                   ## the good chair
const CUP_R := 0.038                  ## a cup, and how high it is
const CUP_H := 0.082
const CUP_MID := 0.044                ## where fingers go round it


static func _at(up: Node3D, at: Vector3, yaw: float, called := "") -> Node3D:
	var n := Node3D.new()
	if called != "":
		n.name = called
	up.add_child(n)
	n.position = at
	n.rotation_degrees.y = yaw
	return n


# ================================================================ to sit on

## The good chair: a shell on one leg, its leather sewn in long soft rolls.
static func chair_good(up: Node3D, at: Vector3, yaw: float) -> Node3D:
	var n := _at(up, at, yaw, "Good")
	var shell := Room.paint("5e5546", 2.0, 0.42, 0.35, 0.12, 0.15)
	var hide := VetKit.worn(Color(Room.LEATHER), 1.4, 0.55, 0.52, 0.0, 0.0)
	var line: Array = []
	for q in [[-0.485, 1.115], [-0.462, 1.125], [-0.440, 1.08], [-0.415, 0.96], [-0.375, 0.76], [-0.335, 0.585], [-0.290, 0.468], [-0.215, 0.405], [-0.10, 0.385], [0.08, 0.393], [0.24, 0.418], [0.335, 0.420], [0.385, 0.395], [0.400, 0.345]]:
		line.append(Vector3(0, q[1], q[0]))
	line = _soft(line, 3)
	S.sweep(n, line, Vector3.RIGHT, [[-0.355, 0.0], [-0.372, -0.018], [-0.350, -0.050], [0.350, -0.050], [0.372, -0.018], [0.355, 0.0], [-0.355, 0.0]], shell, false, true)
	for i in 7:
		var x := -0.282 + i * 0.094
		var on: Array = line.slice(1, line.size() - 1).map(func(p: Vector3): return p + Vector3(x, 0, 0))
		S.sweep(n, on, Vector3.RIGHT, S.half(0.048, 0.030, 6), hide, true, true)
	# (from behind: two bars the shell is bolted to, and a seam across)
	for x in [-0.20, 0.20]:
		S.sweep(n, line.slice(3, 27).map(func(p: Vector3): return p + Vector3(x, 0, 0)), Vector3.RIGHT, [[-0.030, -0.045], [-0.026, -0.072], [0.026, -0.072], [0.030, -0.045]], Room.steel("6d6a62"))
	S.pillow(n, Vector3(0.44, 0.17, 0.085), 0.04, hide, Vector3(0, 1.015, -0.375), Vector3(-10, 0, 0))
	# (a roll of the same leather over the top edge, where the ribs end)
	S.pillow(n, Vector3(0.748, 0.058, 0.082), 0.026, hide, Vector3(0, 1.112, -0.478), Vector3(-14, 0, 0))
	for s in [-1.0, 1.0]:
		S.pillow(n, Vector3(0.075, 0.27, 0.60), 0.036, shell, Vector3(s * 0.392, 0.475, -0.02), Vector3(3, 0, 0))
		S.pillow(n, Vector3(0.115, 0.065, 0.55), 0.030, hide, Vector3(s * 0.392, 0.622, -0.01), Vector3(3, 0, 0))
	# (where her elbow was)
	S.plate(n, 0.10, 0.13, 0.008, 0.02, 0.003, Room.paint("3b2f24", 0.8, 0.6, 0.9), Vector3(0.392, 0.647, 0.12), Vector3(-87, 0, 0))
	# a small tray that swings out from its left arm: somewhere to put a cup
	var tray := VetFlatKit.TRAY
	S.tube(n, [Vector3(0.425, 0.50, 0.0), Vector3(tray.x, 0.50, 0.03), Vector3(tray.x, 0.50, tray.z), Vector3(tray.x, tray.y - 0.02, tray.z)], Vector3.RIGHT, 0.012, Room.bronze(), 0.05, 8)
	S.lathe(n, [[0.0, 0.0], [0.090, 0.0], [0.094, 0.005], [0.100, 0.005], [0.102, -0.004], [0.090, -0.014], [0.0, -0.018]], Room.paint("3a352b", 0.9, 0.5, 0.45, 0.2, 0.0), tray, 32)
	S.lathe(n, [[0.13, 0.36], [0.075, 0.325], [0.060, 0.12], [0.10, 0.07], [0.27, 0.045], [0.30, 0.025], [0.30, 0.0]], Room.steel("6d6a62"), Vector3(0, 0, -0.02), 32)
	return n


## A line through the same points without its corners.
static func _soft(pts: Array, times := 2) -> Array:
	for t in times:
		if t == 2:
			break
		var out: Array = [pts[0]]
		for i in pts.size() - 1:
			if i > 0:
				out.append((pts[i] as Vector3).lerp(pts[i + 1], 0.25))
			if i < pts.size() - 2:
				out.append((pts[i] as Vector3).lerp(pts[i + 1], 0.75))
		out.append(pts[-1])
		pts = out
	return pts


## His own: pressed tin on a post, out of some canteen.
static func chair_his(up: Node3D, at: Vector3, yaw: float) -> Node3D:
	var n := _at(up, at, yaw)
	var tin := Room.steel("71786f", 0.9)
	S.lathe(n, [[0.0, 0.447], [0.15, 0.450], [0.205, 0.458], [0.222, 0.445], [0.205, 0.425], [0.0, 0.415]].map(func(q): return q), tin, Vector3.ZERO, 32).scale = Vector3(1, 1, 1)
	S.pillow(n, Vector3(0.36, 0.034, 0.35), 0.016, Room.paint("5a4433", 0.4, 0.8, 0.95), Vector3(0, 0.460, 0.0))
	S.lathe(n, [[0.236, 0.93], [0.228, 0.80], [0.222, 0.69]], tin, Vector3(0, 0, 0.015), 26, true, 180.0 - 62.0, 180.0 + 62.0)
	for s in [-1.0, 1.0]:
		S.tube(n, [Vector3(s * 0.10, 0.435, -0.10), Vector3(s * 0.10, 0.46, -0.232), Vector3(s * 0.10, 0.86, -0.218)], Vector3.RIGHT, 0.011, tin, 0.05, 6)
	S.lathe(n, [[0.10, 0.425], [0.032, 0.39], [0.028, 0.06]], Room.steel("55524a"), Vector3.ZERO, 16)
	for i in 4:
		var a := deg_to_rad(45.0 + i * 90.0)
		var w := Vector3(sin(a), 0, cos(a))
		S.tube(n, [Vector3(0, 0.10, 0), w * 0.10 + Vector3(0, 0.085, 0), w * 0.235 + Vector3(0, 0.014, 0)], w.cross(Vector3.UP), 0.014, Room.steel("55524a"), 0.05, 6)
	return n


## The third: two loops of tube with cloth hung between them.
static func chair_third(up: Node3D, at: Vector3, yaw: float) -> Node3D:
	var n := _at(up, at, yaw)
	var tube := Room.bronze()
	var cloth := Room.paint("4b4230", 1.2, 0.5, 0.95, 0.0, 0.1)
	for s in [-1.0, 1.0]:
		var x: float = s * 0.345
		S.tube(n, [Vector3(x, 0.40, -0.02), Vector3(x, 0.60, 0.33), Vector3(x, 0.018, 0.33), Vector3(x, 0.018, -0.36), Vector3(x, 0.600, -0.36), Vector3(x, 0.60, 0.325)].slice(1), Vector3.RIGHT, 0.017, tube, 0.09)
		S.tube(n, [Vector3(x, 0.40, 0.30), Vector3(x, 0.355, -0.20), Vector3(x, THIRD_BACK.y, THIRD_BACK.z)], Vector3.RIGHT, 0.015, tube, 0.10)
		S.pillow(n, Vector3(0.062, 0.036, 0.44), 0.016, Room.paint("4d3423", 0.5, 0.7, 0.55), Vector3(x, 0.622, -0.02))
	VetKit.rod(n, Vector3(-0.36, THIRD_BACK.y, THIRD_BACK.z), Vector3(0.36, THIRD_BACK.y, THIRD_BACK.z), 0.017, tube)
	VetKit.rod(n, Vector3(-0.35, 0.40, 0.30), Vector3(0.35, 0.40, 0.30), 0.015, tube)
	var line: Array = []
	for q in [[-0.488, 0.905], [-0.470, 0.928], [-0.450, 0.905], [-0.395, 0.74], [-0.320, 0.54], [-0.235, 0.405], [-0.10, 0.345], [0.08, 0.342], [0.22, 0.372], [0.300, 0.420], [0.322, 0.402]]:
		line.append(Vector3(0, q[1], q[0]))
	S.sweep(n, _soft(line), Vector3.RIGHT, [[-0.325, 0.0], [-0.325, -0.012], [0.325, -0.012], [0.325, 0.0], [-0.325, 0.0]], cloth)
	S.pillow(n, Vector3(0.40, 0.33, 0.13), 0.06, Room.paint("33201a", 0.9, 0.6, 0.95, 0.0, 0.0), Vector3(0.02, 0.53, -0.255), Vector3(-19, 0, 5))
	return n

const THIRD_BACK := Vector3(0, 0.915, -0.470)      ## the bar over its back


# ================================================================ tables

static func tea_table(up: Node3D, at: Vector3, yaw: float) -> Node3D:
	var n := _at(up, at, yaw, "Table")
	var top := VetFlatKit.TABLE_TOP
	var skin := Room.paint("484438", 1.8, 0.45, 0.34, 0.15, 0.0)
	S.lathe(n, [[0.0, top], [0.395, top], [0.415, top - 0.006], [0.424, top - 0.018], [0.415, top - 0.034], [0.36, top - 0.046], [0.0, top - 0.046]], skin, Vector3.ZERO, 56)
	S.lathe(n, [[0.300, top + 0.0008], [0.322, top + 0.0008]], Room.bronze(), Vector3.ZERO, 56, true)
	S.lathe(n, [[0.13, top - 0.046], [0.09, 0.40], [0.075, 0.20], [0.12, 0.10], [0.0, 0.10]], Room.steel("6b6558"), Vector3.ZERO, 28)
	for i in 3:
		var a := deg_to_rad(120.0 * i)
		var w := Vector3(sin(a), 0, cos(a))
		S.tube(n, [w * 0.07 + Vector3(0, 0.17, 0), w * 0.22 + Vector3(0, 0.13, 0), w * 0.31 + Vector3(0, 0.016, 0)], w.cross(Vector3.UP), 0.019, Room.steel("6b6558"), 0.08)
	return n


## A small round one on a foot: his by his chair, yours by the good one.
static func side_table(up: Node3D, at: Vector3, high: float, r := 0.175) -> Node3D:
	var n := _at(up, at, 0)
	S.lathe(n, [[0.0, high], [r - 0.012, high], [r, high - 0.008], [r - 0.006, high - 0.026], [r * 0.5, high - 0.034], [0.0, high - 0.034]], Room.paint("3f463f", 0.9, 0.5, 0.45, 0.2, 0.0), Vector3.ZERO, 36)
	S.lathe(n, [[0.030, high - 0.034], [0.022, high - 0.07], [0.022, 0.07], [0.05, 0.045], [0.145, 0.022], [0.150, 0.0]], Room.steel("6d6a62"), Vector3.ZERO, 24)
	S.hoop(n, r * 0.62, 0.007, Room.bronze(), Vector3(0, high * 0.42, 0))
	return n


## A cup: no ear, a band round it, thick enough not to burn your hand. As one
## thing to pick up; "On" is what rattles, "Tea" what is in it.
static func cup(up: Node3D, at: Vector3, yaw: float, col: String, full: bool) -> Node3D:
	var n := _at(up, at, yaw, "Cup")
	var on := Node3D.new()
	on.name = "On"
	n.add_child(on)
	var glaze := Room.paint(col, 0.35, 0.45, 0.28, 0.0, 0.0)
	S.lathe(on, [[CUP_R - 0.0045, CUP_H - 0.001], [CUP_R - 0.0005, CUP_H], [CUP_R + 0.001, CUP_H - 0.004], [CUP_R - 0.001, 0.055], [CUP_R - 0.004, 0.018], [CUP_R - 0.010, 0.004], [CUP_R - 0.012, 0.0], [0.0, 0.0]], glaze, Vector3.ZERO, 28)
	S.lathe(on, [[CUP_R - 0.0045, CUP_H - 0.001], [CUP_R - 0.0065, 0.030], [CUP_R - 0.012, 0.012], [0.0, 0.010]], glaze, Vector3.ZERO, 28)
	S.lathe(on, [[CUP_R + 0.0018, 0.064], [CUP_R + 0.0014, 0.055]], Room.bronze(), Vector3.ZERO, 28)
	VetKit.weld(on)
	var tea := MeshInstance3D.new()
	tea.name = "Tea"
	var c := CylinderMesh.new()
	c.top_radius = CUP_R - 0.0055
	c.bottom_radius = CUP_R - 0.0065
	c.height = 0.002
	c.radial_segments = 24
	c.rings = 0
	tea.mesh = c
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.27, 0.15, 0.06)
	m.roughness = 0.06
	m.metallic_specular = 0.7
	tea.material_override = m
	on.add_child(tea)
	tea.position.y = 0.062
	tea.visible = full
	for x in on.get_children():
		(x as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if x == tea else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	return n


## What he puts in it: a squat pot with a lid and a small spoon.
static func sweet(up: Node3D, at: Vector3) -> Node3D:
	var n := _at(up, at, 50, "Sweet")
	S.lathe(n, [[0.0, 0.074], [0.012, 0.072], [0.014, 0.062], [0.040, 0.056], [0.050, 0.046], [0.052, 0.028], [0.040, 0.006], [0.030, 0.0]], Room.paint("7a4a30", 0.35, 0.5, 0.35, 0.05, 0.0), Vector3.ZERO, 26)
	S.hoop(n, 0.050, 0.0022, Room.bronze(), Vector3(0, 0.047, 0), Vector3.ZERO, 26)
	VetKit.rod(n, Vector3(0.030, 0.050, 0.0), Vector3(0.078, 0.092, 0.0), 0.0025, Room.steel("9a968a"))
	VetKit.weld(n)
	return n


# ================================================================ against the walls

## The rack by the window: tapes, flimsies in their boxes, a freighter he made
## himself, and the tin.
static func rack(up: Node3D, at: Vector3, yaw: float, tops: Array, rng: RandomNumberGenerator) -> void:
	var n := _at(up, at, yaw)
	var skin := Room.paint("55645e", 1.0, 0.8, 0.48, 0.25, 0.15)
	var edge := Room.bronze()
	for s in [-1.0, 1.0]:
		S.plate(n, 0.38, 2.06, 0.036, 0.09, 0.010, skin, Vector3(s * 0.618 - 0.018, 1.03, 0.0), Vector3(0, 90, 0))
	S.plate(n, 1.20, 1.98, 0.012, 0.05, 0.003, Room.paint("33302b", 1.2, 0.6, 0.7), Vector3(0, 1.02, -0.182))
	for i in range(1, tops.size()):
		var y: float = tops[i]
		S.pillow(n, Vector3(1.20, 0.026, 0.345), 0.010, skin, Vector3(0, y - 0.013, 0.0), Vector3.ZERO, 2)
		S.pillow(n, Vector3(1.19, 0.030, 0.012), 0.005, edge, Vector3(0, y - 0.012, 0.172), Vector3.ZERO, 1)
	VetKit.glow_box(n, Vector3(0.46, 0.008, 0.02), Vector3(0.30, float(tops[6]) - 0.031, 0.10), Color("ffc98a"), 1.1)
	# ---- what's on it (x along it: +x is towards the window)
	_tapes(n, rng, Vector3(-0.05, tops[1], 0.02), 1.02)
	_tapes(n, rng, Vector3(-0.16, tops[2], 0.02), 0.72)
	_tapes(n, rng, Vector3(0.06, tops[3], 0.02), 0.92)
	_tapes(n, rng, Vector3(-0.22, tops[4], 0.02), 0.60)
	_tapes(n, rng, Vector3(-0.20, tops[5], 0.02), 0.55)
	_can(n, Vector3(0.40, tops[2], 0.03), 0.060, 0.15, "8a5a35")
	_can(n, Vector3(0.52, tops[2], 0.00), 0.045, 0.19, "4d6463")
	for i in 3:
		_pad(n, Vector3(0.34, float(tops[4]) + i * 0.016, 0.02), 12.0 * i - 8.0, i == 2)
	_ship(n, Vector3(0.28, tops[6], 0.03), 70.0)
	S.crystal(n, Vector3(-0.30, float(tops[6]) + 0.015, 0.02), 0.035, 0.21, Room.crystal_mat(0.55), Vector3(4, 0, 8))
	S.crystal(n, Vector3(-0.34, float(tops[6]) + 0.015, 0.05), 0.022, 0.12, Room.crystal_mat(0.9), Vector3(18, 0, -14))
	S.pillow(n, Vector3(0.17, 0.02, 0.13), 0.008, Room.paint(Room.DARK), Vector3(-0.31, float(tops[6]) + 0.010, 0.03))
	# his travelling case, on top of it all
	var c := _at(n, Vector3(0.05, tops[7], 0.0), 5)
	S.pillow(c, Vector3(0.62, 0.20, 0.30), 0.045, Room.paint("5c4a38", 0.7, 0.8, 0.5, 0.1, 0.0), Vector3(0, 0.10, 0))
	for x in [-0.19, 0.19]:
		S.pillow(c, Vector3(0.045, 0.208, 0.308), 0.03, Room.steel("716c5e"), Vector3(x, 0.10, 0))
	S.tube(c, [Vector3(-0.09, 0.10, 0.15), Vector3(-0.09, 0.10, 0.185), Vector3(0.09, 0.10, 0.185), Vector3(0.09, 0.10, 0.15)], Vector3.UP, 0.010, Room.paint(Room.DARK), 0.02, 6)


## Tapes standing in a row along x: sets of the same make, a stripe over the
## backs of each, a light on the ones that still run.
static func _tapes(n: Node3D, rng: RandomNumberGenerator, at: Vector3, wide: float) -> void:
	var makes := [["55605c", 0.034, 0.150, "b3a68a"], ["6b4a35", 0.028, 0.128, "c98a3a"], ["8c8168", 0.044, 0.160, "3f6260"], ["39403f", 0.024, 0.140, "84452c"]]
	var x := at.x - wide / 2
	var last := -1
	while x < at.x + wide / 2 - 0.06:
		var k := rng.randi() % makes.size()
		if k == last:
			k = (k + 1) % makes.size()
		last = k
		var w: float = makes[k][1]
		var h: float = makes[k][2]
		for i in rng.randi_range(3, 8):
			if x + w > at.x + wide / 2:
				break
			if rng.randf() < 0.12:
				x += w                  # (one is out)
				continue
			var out := 0.05 + (0.018 if rng.randf() < 0.10 else 0.0)
			var p := Vector3(x + w / 2, at.y + h / 2, at.z + out)
			S.pillow(n, Vector3(w - 0.003, h, 0.125), 0.006, Room.paint(makes[k][0], 0.8, 0.45, 0.42, 0.15, 0.0), p, Vector3.ZERO, 1).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			VetKit.box(n, Vector3(w - 0.008, 0.012, 0.002), p + Vector3(0, h * 0.30, 0.063), Room.paint(makes[k][3], 0.3, 0.5, 0.5)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if k in [0, 3] and rng.randf() < 0.30:
				VetKit.glow_box(n, Vector3(0.007, 0.007, 0.002), p + Vector3(0, -h * 0.30, 0.063), Color("7fe0c8") if k == 0 else Color("ffb45a"), 1.3)
			x += w
		x += rng.randf_range(0.012, 0.075)


## A tablet for reading.
static func _pad(n: Node3D, at: Vector3, yaw: float, on := false) -> void:
	S.pillow(n, Vector3(0.15, 0.014, 0.21), 0.006, Room.paint("3a3f40", 0.6, 0.6, 0.4, 0.3, 0.0), at + Vector3(0, 0.007, 0), Vector3(0, yaw, 0), 2).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var s := VetKit.box(n, Vector3(0.115, 0.001, 0.145), at + Vector3(0, 0.0146, 0), VetKit.lit(Color("7fb8b0"), 0.35) if on else Room.paint("171c1d", 0.5, 0.4, 0.25), Vector3(0, yaw, 0))
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func _can(n: Node3D, at: Vector3, r: float, h: float, col: String, lid := true) -> void:
	S.lathe(n, [[r * 0.7, h], [r * 0.95, h - 0.006], [r, h - 0.02], [r, 0.012], [r * 0.93, 0.0]], Room.paint(col, 0.5, 0.65, 0.4, 0.15, 0.0), at, 22).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if lid:
		S.lathe(n, [[0.0, h + 0.022], [r * 0.62, h + 0.020], [r * 0.72, h + 0.010], [r * 0.72, h - 0.002]], Room.bronze(), at, 20).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	else:
		S.lathe(n, [[0.0, h - 0.004], [r * 0.8, h - 0.004]], Room.paint(Room.DARK), at, 20).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## A freighter as long as a hand, carved on nights when nothing came in.
static func _ship(n: Node3D, at: Vector3, yaw: float) -> void:
	var c := _at(n, at, yaw)
	var hull := Room.paint("9a8d74", 0.3, 0.6, 0.55)
	VetKit.rod(c, Vector3(0, 0, 0), Vector3(0, 0.07, 0), 0.004, Room.bronze())
	S.lathe(c, [[0.0, 0.006], [0.045, 0.006], [0.05, 0.0]], Room.paint(Room.DARK), Vector3.ZERO, 20)
	S.pillow(c, Vector3(0.055, 0.035, 0.19), 0.016, hull, Vector3(0, 0.088, 0))
	S.pillow(c, Vector3(0.030, 0.022, 0.06), 0.010, hull, Vector3(0, 0.108, 0.045))
	for s in [-1.0, 1.0]:
		S.pillow(c, Vector3(0.026, 0.026, 0.085), 0.012, Room.paint(Room.RUST, 0.3, 0.6, 0.5), Vector3(s * 0.052, 0.086, -0.05))
		S.pillow(c, Vector3(0.05, 0.008, 0.03), 0.003, hull, Vector3(s * 0.032, 0.088, -0.045), Vector3.ZERO, 1)


## Sixteen small drawers of cards, out of the customs office.
static func cards(up: Node3D, at: Vector3, yaw: float) -> void:
	var n := _at(up, at, yaw)
	var skin := Room.paint("5e6660", 0.9, 0.8, 0.45, 0.35, 0.15)
	S.pillow(n, Vector3(1.33, 0.88, 0.54), 0.045, skin, Vector3(0, 0.49, -0.005))
	S.pillow(n, Vector3(1.24, 0.08, 0.46), 0.02, Room.paint(Room.DARK), Vector3(0, 0.04, -0.01))
	S.pillow(n, Vector3(1.35, 0.030, 0.555), 0.012, Room.bronze(), Vector3(0, 0.917, 0))
	for r in 4:
		for c in 4:
			var p := Vector3(-0.468 + c * 0.312, 0.205 + r * 0.188, 0.262)
			# (one doesn't shut any more)
			if r == 2 and c == 1:
				p.z += 0.035
				VetKit.box(n, Vector3(0.27, 0.13, 0.06), p + Vector3(0, 0, -0.03), Room.paint(Room.DARK))
			S.plate(n, 0.290, 0.166, 0.016, 0.022, 0.006, Room.paint("6f776e", 0.8, 0.85, 0.42, 0.35, 0.0), p, Vector3.ZERO, 2)
			S.plate(n, 0.085, 0.032, 0.020, 0.006, 0.002, Room.paint(Room.CREAM, 0.3, 0.6, 0.85), p + Vector3(-0.03, 0.036, 0), Vector3.ZERO, 1)
			S.tube(n, [p + Vector3(-0.05, -0.025, 0.012), p + Vector3(-0.05, -0.025, 0.034), p + Vector3(0.05, -0.025, 0.034), p + Vector3(0.05, -0.025, 0.012)], Vector3.UP, 0.005, Room.bronze(), 0.010, 5)
			if (r * 4 + c) in [1, 6, 11]:
				VetKit.glow_box(n, Vector3(0.012, 0.012, 0.004), p + Vector3(0.115, 0.036, 0.018), Color("ffb45a"), 1.2)


## The set he listens to the port on.
static func radio(up: Node3D, at: Vector3, yaw: float) -> void:
	var n := _at(up, at, yaw)
	S.pillow(n, Vector3(0.36, 0.21, 0.22), 0.05, Room.paint("7a4a30", 0.6, 0.7, 0.4, 0.05, 0.0), Vector3(0, 0.115, 0))
	for x in [-0.12, 0.12]:
		S.pillow(n, Vector3(0.04, 0.02, 0.18), 0.008, Room.paint(Room.DARK), Vector3(x, 0.010, 0), Vector3.ZERO, 1)
	S.lathe(n, [[0.0, 0.010], [0.060, 0.016], [0.072, 0.012], [0.072, 0.0]], Room.paint("2a2a28", 0.3, 0.5, 0.6), Vector3(-0.075, 0.12, 0.106), 26).rotation_degrees.x = 90
	for r in [0.022, 0.040, 0.057]:
		S.hoop(n, r, 0.0028, Room.bronze(), Vector3(-0.075, 0.12, 0.121), Vector3(90, 0, 0), 24)
	S.plate(n, 0.13, 0.055, 0.010, 0.02, 0.003, VetKit.lit(Color("ffb45a"), 0.55), Vector3(0.080, 0.155, 0.107))
	VetKit.box(n, Vector3(0.003, 0.045, 0.004), Vector3(0.062, 0.155, 0.118), Room.paint(Room.RUST))
	for x in [0.045, 0.115]:
		S.lathe(n, [[0.0, 0.021], [0.016, 0.020], [0.017, 0.0]], Room.paint(Room.CREAM, 0.3), Vector3(x, 0.082, 0.107), 14).rotation_degrees.x = 90
	VetKit.rod(n, Vector3(0.15, 0.20, -0.06), Vector3(0.22, 0.62, -0.10), 0.0035, Room.steel("9a968a"))
	VetKit.ball(n, Vector3(0.22, 0.62, -0.10), 0.007, Room.bronze(), 8)


## His clock: three hands on rings, and a bead of light that climbs and falls
## behind glass, once each second: that's what you hear.
static func chrono(up: Node3D, at: Vector3, yaw: float) -> Dictionary:
	var n := _at(up, at, yaw, "Chrono")
	var wood := Room.paint("5a3f2c", 0.9, 0.7, 0.42, 0.05, 0.15)
	S.pillow(n, Vector3(0.56, 0.16, 0.38), 0.05, wood, Vector3(0, 0.08, 0))
	S.pillow(n, Vector3(0.44, 1.36, 0.28), 0.09, wood, Vector3(0, 0.78, -0.02))
	S.lathe(n, [[0.0, 0.085], [0.225, 0.088], [0.235, 0.125], [0.275, 0.12], [0.30, 0.08], [0.30, -0.10], [0.29, -0.13]], wood, Vector3(0, 1.72, 0), 40).rotation_degrees.x = 90
	S.hoop(n, 0.255, 0.013, Room.bronze(), Vector3(0, 1.72, 0.122), Vector3(90, 0, 0), 44)
	S.lathe(n, [[0.225, 0.0], [0.0, 0.0]], Room.paint("191817", 0.8, 0.4, 0.45, 0.1, 0.0), Vector3(0, 1.72, 0.098), 40, true).rotation_degrees.x = 90
	for i in 10:
		var a := TAU * i / 10.0
		VetKit.box(n, Vector3(0.007 if i % 5 else 0.014, 0.030, 0.003), Vector3(sin(a) * 0.192, 1.72 + cos(a) * 0.192, 0.100), VetKit.lit(Color("ffb45a"), 0.8), Vector3(0, 0, -rad_to_deg(a)))
	# the glass in its front, and the bead behind it
	S.frame(n, 0.10, 0.80, 0.05, 0.030, 0.030, Room.bronze(), Vector3(0, 0.82, 0.118))
	S.plate(n, 0.10, 0.80, 0.004, 0.05, 0.001, Room.paint("15120f", 0.5, 0.4, 0.5), Vector3(0, 0.82, 0.119))
	VetKit.rod(n, Vector3(0, 0.45, 0.130), Vector3(0, 1.19, 0.130), 0.003, Room.bronze())
	VetKit.weld(n)
	var out := {"node": n, "hands": []}
	for e in [[0.115, 0.012, "b3a68a"], [0.170, 0.008, "b3a68a"], [0.185, 0.004, "b0562c"]]:
		var h := Node3D.new()
		n.add_child(h)
		h.position = Vector3(0, 1.72, 0.104 + out.hands.size() * 0.003)
		VetKit.box(h, Vector3(e[1], e[0] + 0.03, 0.002), Vector3(0, (e[0] - 0.03) * 0.5, 0), Room.paint(e[2], 0.4)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		out.hands.append(h)
	VetKit.ball(out.hands[2], Vector3(0, 0, 0.003), 0.011, Room.bronze(), 10)
	var bead := VetKit.ball(n, Vector3(0, 0.6, 0.134), 0.016, VetKit.lit(Color("ffc070"), 2.2), 12)
	bead.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	out["bead"] = bead
	return out


## secs: his time of the evening, in seconds.
static func chrono_at(c: Dictionary, secs: float) -> void:
	var tick := floorf(secs) + TrooperRig.ease(minf(1.0, fposmod(secs, 1.0) / 0.16))
	(c.hands[0] as Node3D).rotation.z = -TAU * secs / 36000.0
	(c.hands[1] as Node3D).rotation.z = -TAU * secs / 3600.0
	(c.hands[2] as Node3D).rotation.z = -TAU * tick / 60.0
	(c.bead as Node3D).position.y = 0.82 - 0.33 * cos(PI * secs)


## The tall locker by the door, with a round window in it.
static func locker(up: Node3D, at: Vector3, yaw: float) -> void:
	var n := _at(up, at, yaw)
	var skin := Room.paint("4f6663", 1.2, 0.85, 0.45, 0.25, 0.2)
	S.pillow(n, Vector3(0.84, 2.06, 0.58), 0.10, skin, Vector3(0, 1.07, -0.01))
	S.pillow(n, Vector3(0.76, 0.08, 0.50), 0.02, Room.paint(Room.DARK), Vector3(0, 0.04, 0))
	S.plate(n, 0.66, 1.74, 0.022, 0.12, 0.010, Room.paint("58716d", 1.0, 0.85, 0.42, 0.25, 0.1), Vector3(0, 1.12, 0.278))
	S.lathe(n, [[0.0, 0.010], [0.108, 0.010], [0.115, 0.028], [0.15, 0.022], [0.15, 0.0]], Room.bronze(), Vector3(0, 1.58, 0.296), 32).rotation_degrees.x = 90
	S.lathe(n, [[0.108, 0.0], [0.0, 0.0]], Room.paint("10181a", 0.5, 0.3, 0.12), Vector3(0, 1.58, 0.310), 28, true).rotation_degrees.x = 90
	S.pillow(n, Vector3(0.045, 0.30, 0.05), 0.02, Room.steel("8b8777"), Vector3(0.255, 1.12, 0.318))
	for i in 5:
		VetKit.box(n, Vector3(0.34, 0.012, 0.010), Vector3(-0.04, 0.42 + i * 0.045, 0.302), Room.paint(Room.DARK))
	S.plate(n, 0.15, 0.09, 0.026, 0.01, 0.003, Room.paint(Room.CREAM, 0.3, 0.7, 0.8), Vector3(-0.16, 1.20, 0.278), Vector3(0, 0, 3), 1)
	# what doesn't fit in it
	_can(n, Vector3(-0.20, 2.10, 0.02), 0.09, 0.17, "6b5a3c")
	S.pillow(n, Vector3(0.36, 0.13, 0.30), 0.03, Room.paint("5b4a3a", 0.6, 0.8, 0.7), Vector3(0.16, 2.165, 0.0), Vector3(0, 9, 0))


# ================================================================ the kitchen

static func kitchen(up: Node3D, out: Dictionary) -> void:
	var K := VetFlatKit
	var skin := Room.paint("7d725c", 2.2, 0.45, 0.42, 0.12, 0.25)
	var front := Room.paint("857a63", 2.0, 0.42, 0.38, 0.12, 0.2)
	var mid := (K.KITCHEN.x + K.KITCHEN.y) * 0.5
	var long := K.KITCHEN.y - K.KITCHEN.x
	S.pillow(up, Vector3(0.49, 0.80, long), 0.07, skin, Vector3(3.26, 0.48, mid))
	S.pillow(up, Vector3(0.44, 0.09, long - 0.08), 0.02, Room.paint(Room.DARK), Vector3(3.28, 0.045, mid))
	S.pillow(up, Vector3(0.55, 0.050, long + 0.05), 0.024, Room.steel("716d63", 1.0), Vector3(3.235, K.COUNTER - 0.025, mid))
	for i in 4:
		var z := K.KITCHEN.x + (i + 0.5) * long / 4.0
		S.plate(up, long / 4.0 - 0.045, 0.60, 0.020, 0.075, 0.010, front, Vector3(3.018, 0.47, z), Vector3(0, -90, 0), 3)
		S.pillow(up, Vector3(0.028, 0.022, 0.16), 0.010, Room.bronze(), Vector3(2.985, 0.69, z), Vector3.ZERO, 2)
	# the plate he cooks on, and a pan
	S.plate(up, 0.36, 0.36, 0.012, 0.08, 0.004, Room.paint("22262b", 0.5, 0.6, 0.35, 0.4, 0.0), Vector3(3.24, K.COUNTER, 0.40), Vector3(-90, 0, 0), 3)
	S.lathe(up, [[0.105, 0.0135], [0.118, 0.0135]], VetKit.lit(Color("ff5a20"), 1.1), Vector3(3.24, K.COUNTER, 0.40), 28, true)
	S.lathe(up, [[0.078, 0.085], [0.086, 0.088], [0.088, 0.080], [0.086, 0.020], [0.074, 0.012]], Room.steel("5d5a52", 0.7), Vector3(3.24, K.COUNTER, 0.40), 26)
	S.lathe(up, [[0.0, 0.050], [0.080, 0.052], [0.078, 0.085]], Room.paint("3a2c1c", 0.3, 0.6, 0.7), Vector3(3.24, K.COUNTER, 0.40), 26)
	S.pillow(up, Vector3(0.17, 0.018, 0.026), 0.008, Room.paint(Room.DARK), Vector3(3.08, K.COUNTER + 0.068, 0.36), Vector3(0, 14, 0), 2)
	# the board over it, and what he has left of sweet and salt
	S.pillow(up, Vector3(0.23, 0.028, 1.72), 0.012, Room.paint("5d6a63", 1.0, 0.8, 0.45, 0.25, 0.0), Vector3(3.375, 1.501, 1.09))
	for z in [0.42, 1.76]:
		S.pillow(up, Vector3(0.18, 0.09, 0.022), 0.010, Room.bronze(), Vector3(3.39, 1.455, z), Vector3.ZERO, 2)
	for e in [[0.40, 0.058, 0.16, "7a4a30"], [0.54, 0.044, 0.20, "8d8166"], [0.72, 0.066, 0.13, "4d6463"], [0.90, 0.040, 0.23, "6b5a3c"], [1.02, 0.050, 0.15, "9a8d74"], [1.24, 0.062, 0.18, "5a4433"], [1.40, 0.042, 0.12, "3f6260"], [1.60, 0.058, 0.21, "84452c"], [1.78, 0.048, 0.15, "8d8166"]]:
		_can(up, Vector3(3.375, 1.515, e[0]), e[1], e[2], e[3], e[0] != 0.72)
	# plates, and the leaf he is so proud of
	for i in 4:
		S.lathe(up, [[0.098, 0.016], [0.102, 0.014], [0.070, 0.002], [0.0, 0.0]], Room.paint(Room.CREAM, 0.4, 0.5, 0.35), Vector3(3.30, K.COUNTER + i * 0.011, 1.50), 26, true).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_tea_machine(up, out)
	_water(up, Vector3(3.29, K.COUNTER, 1.83))


## A brass belly with a fire in it, a spout and a lever: it has made his tea
## for thirty years.
static func _tea_machine(up: Node3D, out: Dictionary) -> void:
	var K := VetFlatKit
	var n := _at(up, K.BOILER, -90, "TeaMachine")
	var brass := VetKit.worn(Color("966c34"), 0.6, 0.6, 0.28, 0.7, 0.0)
	var tin := Room.steel("77736a", 0.7)
	S.pillow(n, Vector3(0.31, 0.045, 0.30), 0.018, Room.paint(Room.DARK), Vector3(0, 0.0225, 0))
	var belly := [[0.0, 0.462], [0.010, 0.460], [0.017, 0.453], [0.018, 0.445], [0.013, 0.436], [0.016, 0.430], [0.036, 0.426], [0.050, 0.419], [0.056, 0.408]]
	for i in 11:             # (its shoulder: round)
		var a := PI * 0.5 * (10 - i) / 10.0
		belly.append([0.060 + 0.074 * cos(a), 0.285 + 0.115 * sin(a)])
	S.lathe(n, belly + [[0.134, 0.27], [0.126, 0.262], [0.126, 0.12], [0.134, 0.112], [0.134, 0.065], [0.120, 0.045]], brass, Vector3.ZERO, 56)
	for y in [0.115, 0.266]:
		S.hoop(n, 0.133, 0.006, tin, Vector3(0, y, 0), Vector3.ZERO, 40)
	# (a slot in its front with bars before it: the fire)
	S.plate(n, 0.120, 0.048, 0.018, 0.021, 0.004, tin, Vector3(0, 0.087, 0.118))
	S.plate(n, 0.10, 0.032, 0.012, 0.015, 0.001, VetKit.lit(Color("ff5a18"), 0.75), Vector3(0, 0.087, 0.1265))
	for i in 7:
		VetKit.rod(n, Vector3(-0.036 + i * 0.012, 0.067, 0.1385), Vector3(-0.036 + i * 0.012, 0.107, 0.1385), 0.0022, tin)
	dial(n, Vector3(0.065, 0.20, 0.103), 32, 0.031, 25.0)
	# the spout, and what drips is caught
	S.tube(n, [Vector3(0, 0.236, 0.10), Vector3(0, 0.248, 0.232), Vector3(0, 0.192, 0.236)], Vector3.RIGHT, 0.013, tin, 0.035)
	S.lathe(n, [[0.017, 0.206], [0.015, 0.186]], tin, Vector3(0, 0, 0.236), 14, true)
	S.lathe(n, [[0.070, 0.0125], [0.076, 0.0125], [0.080, 0.004], [0.080, 0.0]], tin, Vector3(0, 0, 0.236), 28)
	S.lathe(n, [[0.0, 0.0118], [0.071, 0.0118]], Room.paint("26221e", 0.3, 0.6, 0.5, 0.3, 0.0), Vector3(0, 0, 0.236), 28, true)
	S.lathe(n, [[0.0, 0.020], [0.030, 0.018], [0.030, 0.0]], tin, Vector3(-0.128, 0.30, 0.0), 16).rotation_degrees.z = 90
	VetKit.weld(n)
	var lever := Node3D.new()
	lever.name = "Lever"
	lever.add_to_group("loose")
	n.add_child(lever)
	lever.position = Vector3(-0.158, 0.30, 0.0)
	VetKit.rod(lever, Vector3(0.012, 0, 0), Vector3(-0.009, 0, 0), 0.016, tin)
	VetKit.rod(lever, Vector3.ZERO, Vector3(0, LEVER.y, LEVER.z), 0.007, tin)
	VetKit.ball(lever, Vector3(0, LEVER.y, LEVER.z), 0.021, Room.paint("5a2418", 0.3, 0.5, 0.35), 16)
	out["lever"] = lever

const LEVER := Vector3(0, 0.110, 0.125)       ## its knob, from the hub it turns on


## Water out of the air: a tall glass with a cold coil in it, a third full.
static func _water(up: Node3D, at: Vector3) -> void:
	var tin := Room.steel("6b6a62", 0.7)
	S.lathe(up, [[0.0, 0.055], [0.080, 0.055], [0.094, 0.045], [0.097, 0.0]], tin, at, 28)
	S.lathe(up, [[0.0, 0.52], [0.035, 0.515], [0.040, 0.47], [0.088, 0.455], [0.094, 0.42]], tin, at, 28)
	var water := StandardMaterial3D.new()
	water.albedo_color = Color(0.10, 0.22, 0.25, 0.62)
	water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water.roughness = 0.05
	var w := S.lathe(up, [[0.0, 0.17], [0.078, 0.17], [0.078, 0.055]], water, at, 24)
	w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var g := S.lathe(up, [[0.084, 0.42], [0.084, 0.055]], VetKit.glass(0.12, Color(0.7, 0.92, 0.95)), at, 28)
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# (what cools it: one long coil, from the lid down into the water)
	var brass := VetKit.worn(Color("96602c"), 0.5, 0.5, 0.3, 0.7, 0.0)
	var coil := []
	for i in 121:
		var a := TAU * i / 20.0
		coil.append(at + Vector3(cos(a) * 0.042, 0.41 - i * 0.0015, sin(a) * 0.042))
	S.sweep(up, coil, Vector3.UP, S.round_(0.005, 8), brass, true, true).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for e in [[0.41, 0.47], [0.23, 0.07]]:
		VetKit.rod(up, at + Vector3(0.042, e[0], 0), at + Vector3(0.042, e[1], 0), 0.005, brass).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		VetKit.ball(up, at + Vector3(0.042, e[0], 0), 0.0056, brass, 10).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	S.lathe(up, [[0.0, 0.052], [0.011, 0.05], [0.013, 0.0]], tin, at + Vector3(-0.09, 0.03, 0), 12).rotation_degrees.z = 90


# ================================================================ lamps, and the rest

## The lamp by the window. on: it burns.
static func lamp(up: Node3D, at: Vector3, on: bool) -> void:
	var trim := Room.bronze()
	S.lathe(up, [[0.0, 0.05], [0.03, 0.05], [0.06, 0.03], [0.14, 0.022], [0.15, 0.0]], trim, at, 28)
	VetKit.rod(up, at + Vector3(0, 0.03, 0), at + Vector3(0, 1.36, 0), 0.014, trim)
	S.lathe(up, [[0.0, 1.735], [0.045, 1.733], [0.070, 1.715], [0.074, 1.40], [0.060, 1.375], [0.0, 1.37]], VetKit.lit(Color("ffc981"), 1.35) if on else Room.paint("8a7450", 0.5, 0.6, 0.9), at, 28)
	for i in 5:
		S.hoop(up, 0.086, 0.007, trim, at + Vector3(0, 1.40 + i * 0.079, 0), Vector3.ZERO, 28)
	for i in 3:
		var a := TAU * i / 3.0 + 0.4
		VetKit.rod(up, at + Vector3(sin(a) * 0.088, 1.39, cos(a) * 0.088), at + Vector3(sin(a) * 0.088, 1.725, cos(a) * 0.088), 0.005, trim)


## The one over the table: a wide dish on a wire, its light on the inside.
static func hanging(up: Node3D) -> MeshInstance3D:
	var dish := Room.paint("6a4632", 0.7, 0.6, 0.45, 0.2, 0.0)
	VetKit.rod(up, Vector3.ZERO, Vector3(0, -0.50, 0), 0.006, Room.paint(Room.DARK))
	S.lathe(up, [[0.0, -0.485], [0.030, -0.487], [0.040, -0.525], [0.105, -0.548], [0.235, -0.590], [0.312, -0.636], [0.318, -0.650], [0.306, -0.654]], dish, Vector3.ZERO, 44)
	S.lathe(up, [[0.306, -0.654], [0.225, -0.606], [0.100, -0.572], [0.0, -0.566]], VetKit.lit(Color("ffd9a0"), 0.75), Vector3.ZERO, 44)
	S.hoop(up, 0.312, 0.008, Room.bronze(), Vector3(0, -0.650, 0), Vector3.ZERO, 44)
	var globe := []
	for i in 13:
		globe.append([0.080 * sin(PI * i / 12.0), -0.625 + 0.035 * cos(PI * i / 12.0)])
	S.lathe(up, globe, VetKit.lit(Color("ffe6b8"), 2.6), Vector3.ZERO, 40)
	return up.get_child(up.get_child_count() - 1)


## What he's reading, on a drum by the good chair.
static func drum(up: Node3D, at: Vector3) -> void:
	S.lathe(up, [[0.0, 0.50], [0.195, 0.50], [0.212, 0.488], [0.212, 0.42], [0.200, 0.41], [0.200, 0.09], [0.212, 0.08], [0.212, 0.012], [0.20, 0.0]], Room.paint("4f2c1e", 1.4, 0.6, 0.5, 0.2, 0.15), at, 32)
	S.hoop(up, 0.205, 0.008, Room.steel("6d6a62"), at + Vector3(0, 0.25, 0), Vector3.ZERO, 32)
	for i in 4:
		_pad(up, at + Vector3(0.02 * (i % 2), 0.50 + i * 0.0155, 0.01 * i), 24 + i * 11, i == 3)


## The water for the whole flat, in the corner behind the door.
static func tank(up: Node3D, at: Vector3) -> void:
	var skin := Room.paint("6b7270", 1.0, 0.85, 0.42, 0.4, 0.2)
	var dome := []
	for i in 11:
		var a := PI * 0.5 * (10 - i) / 10.0
		dome.append([0.205 * cos(a), 1.19 + 0.15 * sin(a)])
	S.lathe(up, dome + [[0.205, 0.24], [0.195, 0.19], [0.17, 0.155], [0.0, 0.13]], skin, at, 48)
	for y in [0.32, 0.72, 1.12]:
		S.hoop(up, 0.207, 0.010, Room.bronze(), at + Vector3(0, y, 0), Vector3.ZERO, 32)
	for i in 3:
		var a := TAU * i / 3.0
		VetKit.rod(up, at + Vector3(sin(a) * 0.15, 0.0, cos(a) * 0.15), at + Vector3(sin(a) * 0.14, 0.20, cos(a) * 0.14), 0.016, Room.steel("55524a"))
	S.tube(up, [at + Vector3(0, 1.30, 0), at + Vector3(0, 1.80, 0), at + Vector3(0.20, 1.80, 0), at + Vector3(0.20, 2.75, 0)], Vector3.BACK, 0.020, Room.steel("6a5d49"), 0.07)
	# (a collar where it goes into the round of the ceiling)
	S.lathe(up, [[0.0, 0.018], [0.034, 0.017], [0.046, 0.010], [0.048, -0.01]], Room.bronze(), at + Vector3(0.20, 2.643, 0), 24).rotation_degrees.z = 138
	dial(up, at + Vector3(-0.14, 0.95, -0.145), 44 + 180, 0.058, -40.0)


## A gauge on something: a rim, a pale face with marks (the last of them red),
## and a needle. yaw: which way it looks. shows: degrees the needle is off
## straight up, -120 (nothing) to 120.
static func dial(up: Node3D, at: Vector3, yaw: float, r: float, shows: float) -> void:
	var n := _at(up, at, yaw)
	var dark := Room.paint(Room.DARK, 0.5, 0.5, 0.6)
	S.lathe(n, [[r * 0.84, 0.021], [r * 0.90, 0.026], [r * 0.97, 0.025], [r, 0.019], [r, 0.0]], Room.bronze(), Vector3.ZERO, 32).rotation_degrees.x = 90
	S.lathe(n, [[0.0, 0.019], [r * 0.86, 0.019]], Room.paint("c4b897", 0.3, 0.35, 0.45, 0.0, 0.0), Vector3.ZERO, 32).rotation_degrees.x = 90
	for i in 13:
		var a := deg_to_rad(-120.0 + i * 20.0)
		var long := r * (0.20 if i % 3 == 0 else 0.11)
		var m := VetKit.box(n, Vector3(r * (0.045 if i % 3 == 0 else 0.030), long, 0.0012), Vector3(sin(a), cos(a), 0) * (r * 0.78 - long * 0.5) + Vector3(0, 0, 0.0192), dark if i < 10 else Room.paint("a03a22", 0.4, 0.3, 0.6), Vector3(0, 0, -rad_to_deg(a)))
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var way := deg_to_rad(shows)
	VetKit.box(n, Vector3(r * 0.055, r * 0.80, 0.0014), Vector3(sin(way), cos(way), 0) * r * 0.24 + Vector3(0, 0, 0.0212), Room.paint("8a2a18", 0.4, 0.3, 0.5), Vector3(0, 0, -shows)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	S.lathe(n, [[0.0, 0.0245], [r * 0.10, 0.0235], [r * 0.11, 0.019]], Room.bronze(), Vector3.ZERO, 14).rotation_degrees.x = 90


## Pegs by the door, and his cap on the first of them. The badge has been
## picked off it.
static func pegs(up: Node3D) -> void:
	var K := VetFlatKit
	S.pillow(up, Vector3(0.80, 0.075, 0.032), 0.014, Room.paint("5d6a63", 0.7, 0.8, 0.45, 0.25, 0.0), Vector3(K.PEGS.x, K.PEGS.y, K.PEGS.z + 0.005))
	for i in 4:
		var x := K.PEGS.x - 0.30 + i * 0.20
		S.tube(up, [Vector3(x, K.PEGS.y - 0.02, K.PEGS.z), Vector3(x, K.PEGS.y - 0.035, K.PEGS.z - 0.075), Vector3(x, K.PEGS.y + 0.02, K.PEGS.z - 0.095)], Vector3.RIGHT, 0.008, Room.bronze(), 0.03, 6)
		VetKit.ball(up, Vector3(x, K.PEGS.y + 0.022, K.PEGS.z - 0.095), 0.012, Room.bronze(), 10)


## His wife, a hand high, in blue light that jumps now and then.
const HOLO := "shader_type spatial; render_mode blend_add, unshaded, depth_draw_never, cull_back, shadows_disabled; uniform float jump = 0.0; varying float y; varying vec3 n; void vertex() { y = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y; }
void fragment() { float f = pow(1.0 - abs(dot(NORMAL, VIEW)), 1.6); float lines = 0.72 + 0.28 * sin((y + TIME * 0.012) * 2100.0); float lit = 0.5 + 0.5 * dot(NORMAL, normalize(vec3(0.4, 0.8, 0.5)));
	ALBEDO = vec3(0.18, 0.52, 0.80) * (0.16 + 0.50 * lit * lit + 0.85 * f) * lines * (1.0 - jump * 0.7); }"

static func holo(up: Node3D, at: Vector3, live: bool) -> Dictionary:
	var n := _at(up, at, 0, "Holo")
	var base := Node3D.new()
	n.add_child(base)
	S.lathe(base, [[0.0, 0.040], [0.040, 0.040], [0.050, 0.030], [0.088, 0.026], [0.098, 0.014], [0.098, 0.0]], Room.steel("5a5850", 0.6), Vector3.ZERO, 32)
	S.hoop(base, 0.070, 0.005, Room.bronze(), Vector3(0, 0.029, 0), Vector3.ZERO, 32)
	VetKit.weld(base)
	var out := {"node": n, "mats": []}
	var lens := S.lathe(n, [[0.0, 0.0415], [0.036, 0.0415]], VetKit.lit(Color("7fc4ff"), 1.6 if live else 0.05), Vector3.ZERO, 24, true)
	lens.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if not live:
		return out
	var turn := Node3D.new()
	n.add_child(turn)
	turn.position.y = 0.075
	turn.scale = Vector3.ONE * 0.155
	var r := VetFolk.make(turn, Vector3.ZERO, 0, VetFolk.find("nurse"))
	r.play_anim("gest/idle_neutral", 0.0, 0.3)
	var m := CineKit.shader_mat(HOLO)
	for x: MeshInstance3D in r.find_children("*", "MeshInstance3D", true, false):
		x.material_override = m
		x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	r.set_meta("still", true)
	out["rig"] = r
	out["turn"] = turn
	out["mat"] = m
	var cone := S.lathe(n, [[0.075, 0.36], [0.030, 0.043]], CineKit.shader_mat("shader_type spatial; render_mode blend_add, unshaded, depth_draw_never, cull_disabled, shadows_disabled; varying float h; void vertex() { h = (VERTEX.y - 0.043) / 0.317; } void fragment() { ALBEDO = vec3(0.10, 0.28, 0.45) * pow(1.0 - h, 2.0) * 0.35; }"), Vector3.ZERO, 24)
	cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return out
