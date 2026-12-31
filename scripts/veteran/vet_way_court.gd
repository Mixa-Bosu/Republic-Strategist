class_name VetWayCourt
extends RefCounted
## Prism Court: a street of homes, two rows of houses with a floor of windows
## over the doors, a road between two pavements, and the droids' barricade at
## its far end. 1140 is the fifth house of the left-hand row, between 1138 and
## 1142, and looks like them. VetPortTown builds it in the evening; the lobby
## builds the same houses at night (rows only) as what you see outside.
##
##   VetWayCourt.build(town)        road, houses, lamps, 1140, in the port's own space
##   VetWayCourt.rows(town)         only the houses and the crystal between them
##   VetWayCourt.bars(town)         the barricade: at the far end in the evening, half way down it at night
##   VetWayCourt.GUARDS             where its droids stand in the evening: [place, yaw]

const ROAD := 4.4                 # half the road
const LAST := 130.0               # where the road goes out of sight
const WIN := 5.75                 # how high the middle of the upper windows is

## The droids at the barricade: [place, which way (degrees)]. All but one look
## down the court; that one keeps an eye on the other side, where nothing is.
const GUARDS := [[Vector3(106.6, 0, -117.4), -96.0], [Vector3(109.7, 0, -115.2), -80.0], [Vector3(107.0, 0, -111.2), -84.0], [Vector3(111.0, 0, -112.0), 100.0], [Vector3(110.3, 0, -118.9), -140.0]]


## Every house but 1140: [x, yaw (0: the left-hand row), bays, tower, opts].
static func _homes() -> Array:
	var warm := Color("ffca94")
	var teal := VetPortKit.paint("2d5570", 0.95)
	return [
		[21.6, 0.0, [["wall", 1.8], ["window", 2.2], ["door", 1.4], ["window", 2.2], ["wall", 1.6]], 56.0, {"room": "hall", "sign": "1132", "sign_lit": 0.7, "light": warm, "storey": 7.3}],
		[31.2, 0.0, [["window", 2.2], ["gate", 1.6], ["window", 2.2], ["wall", 3.0]], 78.0, {"room": "hall", "sign": "1134", "sign_lit": 0.7, "light": warm, "storey": 7.7}],
		[40.8, 0.0, [["shutter", 2.8], ["wall", 1.8], ["door", 1.4], ["wall", 1.4], ["window", 2.0]], 48.0, {"room": "cloth", "sign": "1136", "sign_lit": 0.7, "light": warm, "storey": 7.4}],
		[50.6, 0.0, [["wall", 1.6], ["window", 2.2], ["door", 1.4], ["window", 2.2], ["vent", 1.6]], 66.0, {"room": "hall", "sign": "1138", "sign_lit": 0.7, "light": warm, "storey": 7.6}],
		[73.6, 0.0, [["window", 2.2], ["door", 1.4], ["window", 2.2], ["wall", 1.6], ["shutter", 1.8]], 58.0, {"room": "hall", "sign": "1142", "sign_lit": 0.7, "light": warm, "storey": 7.4}],
		[84.0, 0.0, [["wall", 2.4], ["shutter", 2.6], ["door", 1.4], ["window", 2.6]], 72.0, {"room": "hall", "sign": "1144", "sign_lit": 0.6, "light": warm, "storey": 7.6}],
		[93.7, 0.0, [["window", 2.4], ["door", 1.4], ["window", 2.4], ["wall", 1.4], ["vent", 1.6]], 60.0, {"room": "hall", "sign": "1146", "sign_lit": 0.7, "light": warm, "storey": 7.4}],
		[103.3, 0.0, [["wall", 1.6], ["shutter", 2.8], ["wall", 1.8], ["shutter", 2.8]], 80.0, {"sign": "1148", "sign_lit": 0.4, "storey": 7.7, "dark": true}],
		[113.0, 0.0, [["shutter", 2.6], ["wall", 2.2], ["shutter", 2.6], ["wall", 2.2]], 56.0, {"sign": "1150", "sign_lit": 0.3, "storey": 7.3, "dark": true}],
		[21.8, 180.0, [["window", 2.4], ["window", 2.4], ["door", 1.4], ["wall", 2.6]], 64.0, {"room": "crystals", "sign": "ENGRAVER", "wall": Color("3a4866"), "light": Color("bfe0ff"), "awning": [teal, VetPortKit.CLOTH_CREAM], "awning_x": -1.4, "awning_w": 4.8, "storey": 7.6}],
		[31.4, 180.0, [["wall", 1.6], ["gate", 1.8], ["wall", 2.0], ["shutter", 3.2]], 44.0, {"sign": "1133", "sign_lit": 0.6, "storey": 7.3}],
		[41.0, 180.0, [["window", 2.2], ["door", 1.4], ["window", 2.2], ["wall", 3.0]], 70.0, {"room": "hall", "sign": "1135", "sign_lit": 0.7, "light": warm, "storey": 7.7}],
		[50.4, 180.0, [["wall", 2.0], ["window", 2.4], ["door", 1.4], ["window", 2.0], ["wall", 1.0]], 52.0, {"room": "tea", "sign": "1137", "sign_lit": 0.7, "light": warm, "storey": 7.4}],
		[74.6, 180.0, [["shutter", 2.4], ["wall", 1.6], ["door", 1.4], ["window", 2.2], ["wall", 1.4]], 62.0, {"room": "hall", "sign": "1141", "sign_lit": 0.7, "light": warm, "storey": 7.5}],
		[84.6, 180.0, [["wall", 2.0], ["window", 2.6], ["door", 1.4], ["shutter", 3.0]], 54.0, {"room": "cloth", "sign": "1143", "sign_lit": 0.6, "light": warm, "storey": 7.3}],
		[94.2, 180.0, [["shutter", 2.6], ["wall", 1.6], ["gate", 1.8], ["window", 2.2], ["wall", 1.0]], 68.0, {"room": "hall", "sign": "1145", "sign_lit": 0.7, "light": warm, "storey": 7.6}],
		[103.9, 180.0, [["wall", 2.2], ["shutter", 2.6], ["wall", 1.6], ["shutter", 2.8]], 50.0, {"sign": "1147", "sign_lit": 0.4, "storey": 7.4, "dark": true}],
		[113.5, 180.0, [["shutter", 2.8], ["wall", 1.8], ["shutter", 2.8], ["wall", 1.8]], 74.0, {"sign": "1149", "sign_lit": 0.3, "storey": 7.6, "dark": true}],
	]


static func build(t: VetPortTown) -> void:
	var mid := VetPortTown.COURT_Z
	var x0 := float(VetPortTown.COURT_X[0])
	var i := 0
	while x0 < LAST - 0.1:
		var x1 := minf(x0 + 9.0, LAST)
		var g := t._plot("Court", Vector3((x0 + x1) / 2.0, 0, mid))
		VetPortKit.slab(g.ground, x0, x1, mid - ROAD, mid + ROAD, 0.0, VetPortKit.floor_paint(Color("51617c").lightened(t.rng.randf_range(-0.03, 0.03)), 0.46))
		for s in [-1.0, 1.0]:
			var a: float = mid + s * (ROAD + 0.24)
			var b: float = mid + s * (VetPortTown.COURT + 0.3)
			VetPortKit.slab(g.ground, x0, x1, minf(a, b), maxf(a, b), VetPortTown.PAVE, VetPortKit.floor_paint(Color("66789a").lightened(t.rng.randf_range(-0.04, 0.02)), 0.36, true))
			t._kerb(g.solid, Vector3(x0, 0, mid + s * ROAD), Vector3(x1, 0, mid + s * ROAD), s)
		for k in 5:
			g.solid.box(Vector3(0.035, 0.006, ROAD * 2.0), Vector3(x0 + 0.9 + k * 1.8, 0.001, mid), VetPortKit.BLACK, Vector3.ZERO, 0.0)
		if i % 2 == 1:
			g.solid.lathe([[0.0, 0.012], [0.36, 0.012], [0.4, 0.0]], Vector3(x0 + 4.0, 0, mid + 0.8), VetPortKit.IRON, 20)
		x0 = x1
		i += 1
	for s in [-1.0, 1.0]:              # where the pavements begin
		var g := t._plot("Kerb end", Vector3(16, 0, mid + s * 6))
		g.solid.box(Vector3(0.26, VetPortTown.PAVE + 0.1, VetPortTown.COURT - ROAD + 0.1), Vector3(16.1, VetPortTown.PAVE / 2.0 - 0.042, mid + s * (ROAD + VetPortTown.COURT) / 2.0), VetPortKit.PALE, Vector3.ZERO, 0.03)
	t.paved = true
	rows(t)
	_things(t)
	VetPortDress.court(t)
	# and 1140
	t.front = VetFront.build(t.root, "evening" if not t.night else "night")
	(t.front.node as Node3D).position = VetPortTown.HOUSE
	for e in t.front.get("solids", []):
		t.solids.append([VetPortTown.HOUSE + (e[0] as Vector3), e[1], e[2]])
	t.solids.append([VetPortTown.HOUSE + Vector3(0, 1, -3.4), Vector3(13.0, 2, 0.5), 0.0])       # (the lobby is a place of its own: you're three steps in when the picture goes)
	if not t.night:
		t.shines.append([VetPortTown.HOUSE + Vector3(0, 1.4, 0.1), Vector3.BACK, 3.6, 1.3, Color("ffca94"), 0.5])


## The houses, all but 1140 itself.
static func rows(t: VetPortTown) -> void:
	for e in _homes():
		var z: float = VetPortTown.COURT_Z + (-VetPortTown.COURT if e[1] == 0.0 else VetPortTown.COURT)
		t._house(t._plot("Shop %d" % int(e[0]), Vector3(e[0], 1, z)), VetPortKit.put(Vector3(e[0], VetPortTown.PAVE, z), e[1]), e[2], e[3], e[4])
	_across(t)
	# between two houses: pipes and meters. (Crystal grew there, half in the walls.)
	for side: float in [0.0, 180.0]:
		var ends: Array = []
		for e in _homes() + [[62.1, 0.0, [["", 13.0]]], [62.6, 180.0, [["", 13.8]]]]:
			if float(e[1]) == side:
				var w := 0.0
				for b in e[2]:
					w += float(b[1])
				ends.append([float(e[0]) - w / 2.0, float(e[0]) + w / 2.0])
		ends.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		for i in ends.size() - 1:
			var x0: float = ends[i][1]
			var x1: float = ends[i + 1][0]
			if x1 - x0 > 0.12:
				var z := VetPortTown.COURT_Z + (-VetPortTown.COURT if side == 0.0 else VetPortTown.COURT)
				VetPortDress.gap(t, t._plot("Gap", Vector3((x0 + x1) / 2.0, 1, z)), VetPortKit.put(Vector3((x0 + x1) / 2.0, VetPortTown.PAVE, z), side), x1 - x0, 7.2)
	if not t.paved:                  # (the lobby has its own ground as far as x 77; the houses go on, so does the road)
		var g := t._plot("Far court", Vector3(100, 0, VetPortTown.COURT_Z))
		VetPortKit.slab(g.ground, 77.1, LAST, VetPortTown.COURT_Z - ROAD, VetPortTown.COURT_Z + ROAD, -0.004, VetPortKit.floor_paint("51617c", 0.46))
		for s: float in [-1.0, 1.0]:
			VetPortKit.slab(g.ground, 77.1, LAST, minf(VetPortTown.COURT_Z + s * ROAD, VetPortTown.COURT_Z + s * 7.8), maxf(VetPortTown.COURT_Z + s * ROAD, VetPortTown.COURT_Z + s * 7.8), VetPortTown.PAVE, VetPortKit.floor_paint("66789a", 0.36, true))
	# (what stands at the end of the street, so that you don't look out of town)
	var far := VetPortPile.new()
	for e in [[152.0, -116.0, 13.0, 190.0], [161.0, -98.0, 11.0, 150.0], [158.0, -134.0, 11.0, 165.0], [138.0, -128.0, 8.0, 96.0], [137.0, -100.0, 8.0, 120.0]]:
		far.tower(t.rng, Vector3(e[0], 0, e[1]), e[2], e[3], 6, 0.0, 0.9 if not t.night else 0.5)
	far.commit(t.root, VetPortKit.city_mat(1.0), false, "Far towers")


## The house opposite, two windows wider than the others and half a metre
## further out. The middle one of its upper windows is the one that opens at
## night (VetLobbyKit.NEST).
static func _across(t: VetPortTown) -> void:
	var xf := VetPortKit.put(Vector3(VetPortTown.HOUSE.x + 0.5, VetPortTown.PAVE, VetPortTown.ACROSS), 180.0)
	t._house(t._plot("Across", xf.origin + Vector3.UP), xf, [["shutter", 3.8], ["wall", 2.3], ["door", 1.6], ["wall", 2.3], ["shutter", 3.8]], 68.0, {"sign": "1139", "sign_lit": 0.7, "storey": 7.6, "hole": true, "windows": 7})


## The floor over the shops: a wall with windows from the ledge at y0 up to
## y1, the cornice, its two sides. xf and the heights as VetPortKit.front has
## them. opts: windows (as many as fit), dark (nobody is in), hole (the middle
## window is a hole with a room behind it).
static func upper(p: VetPortKit.Plot, xf: Transform3D, wide: float, y0: float, y1: float, opts: Dictionary, rng: RandomNumberGenerator, night := false) -> void:
	var s := p.solid
	var was := p.push(xf)
	var skin: Array = opts.get("skin", VetPortKit.STONE)
	var trim: Array = opts.get("trim", VetPortKit.DARK)
	var many: int = opts.get("windows", maxi(3, roundi(wide / 1.95)))
	var step := (wide - 0.7) / many
	var ww := 1.06
	var wh := 1.24
	var wy := WIN - VetPortTown.PAVE                       # the middle of the windows, seen from the pavement
	if opts.has("win_y"):
		wy = opts.win_y
	var hole: bool = opts.get("hole", false)
	if hole:
		var hx := 0.62
		for e in [-1.0, 1.0]:
			s.box(Vector3(wide / 2.0 - hx, y1 - y0, 0.3), Vector3(e * (wide / 4.0 + hx / 2.0), (y0 + y1) / 2.0, -0.2), skin, Vector3.ZERO, 0.0)
			s.box(Vector3(0.1, 1.9, 1.7), Vector3(e * 1.2, wy, -1.1), VetPortKit.BLACK, Vector3.ZERO, 0.0)
		s.box(Vector3(hx * 2.0, wy - wh / 2.0 - y0, 0.3), Vector3(0, (y0 + wy - wh / 2.0) / 2.0, -0.2), skin, Vector3.ZERO, 0.0)
		s.box(Vector3(hx * 2.0, y1 - wy - wh / 2.0, 0.3), Vector3(0, (y1 + wy + wh / 2.0) / 2.0, -0.2), skin, Vector3.ZERO, 0.0)
		s.box(Vector3(2.4, 1.9, 0.1), Vector3(0, wy, -1.95), VetPortKit.BLACK, Vector3.ZERO, 0.0)
		for e in [-1.0, 1.0]:
			s.box(Vector3(2.4, 0.1, 1.7), Vector3(0, wy + e * 0.95, -1.1), VetPortKit.BLACK, Vector3.ZERO, 0.0)
	else:
		s.box(Vector3(wide, y1 - y0, 0.3), Vector3(0, (y0 + y1) / 2.0, -0.2), skin, Vector3.ZERO, 0.0)
	for e in [-1.0, 1.0]:                        # its corners, its sides
		s.box(Vector3(0.36, y1 - y0 - 0.012, 0.4), Vector3(e * (wide / 2.0 - 0.16), (y0 + y1) / 2.0, -0.12), VetPortKit.DEEP)
		s.box(Vector3(0.25, y1 - y0, 6.6), Vector3(e * (wide / 2.0 - 0.13), (y0 + y1) / 2.0, -3.6), skin, Vector3.ZERO, 0.0)
	s.box(Vector3(wide, 0.2, 7.0), Vector3(0, y1 - 0.106, -3.6), VetPortKit.DEEP, Vector3.ZERO, 0.0)
	s.box(Vector3(wide + 0.12, 0.14, 0.6), Vector3(0, y1, 0.06), VetPortKit.PALE)
	for k in int(wide / 0.9):
		s.box(Vector3(0.2, 0.16, 0.16), Vector3(-wide / 2.0 + 0.45 + k * 0.9, y1 - 0.15, 0.12), skin, Vector3.ZERO, 0.0)
	var light: Color = opts.get("light", Color("ffca94"))
	for k in many:
		var x := (k - (many - 1) / 2.0) * step
		var open := hole and k == many / 2
		s.box(Vector3(ww + 0.24, 0.08, 0.28), Vector3(x, wy - wh / 2.0 - 0.05, 0.05), VetPortKit.PALE)
		s.box(Vector3(ww + 0.2, 0.12, 0.16), Vector3(x, wy + wh / 2.0 + 0.05, 0.0), trim)
		for e in [-1.0, 1.0]:
			s.box(Vector3(0.08, wh, 0.14), Vector3(x + e * (ww / 2.0 + 0.03), wy, -0.01), trim, Vector3.ZERO, 0.0)
		if open and night:
			continue
		s.box(Vector3(0.05, wh, 0.05), Vector3(x, wy, -0.03), trim, Vector3.ZERO, 0.0)
		s.box(Vector3(ww, 0.05, 0.05), Vector3(x, wy + 0.22, -0.03), trim, Vector3.ZERO, 0.0)
		var on: bool = rng.randf() < (0.22 if night else 0.42) and not opts.get("dark", false) and not open
		var g := VetPortKit.paint(light.lerp(Color("ff9a58"), rng.randf() * 0.4), 0.4, 0.0, rng.randf_range(0.45, 0.95)) if on else VetPortKit.paint(Color("1a2536").lightened(rng.randf() * 0.05), 0.15, 0.4, 0.03)
		s.box(Vector3(ww, wh, 0.02), Vector3(x, wy, -0.045), g, Vector3.ZERO, 0.0)
		if on or rng.randf() < 0.4:              # a curtain drawn half across, or a blind
			var c := VetPortKit.paint([Color("8a6a50"), Color("6a5a6e"), Color("9a8a6a"), Color("50697a")][rng.randi() % 4], 0.9, 0.0, 0.22 if on else 0.0)
			if rng.randf() < 0.5:
				s.box(Vector3(ww * 0.36, wh, 0.006), Vector3(x + (ww * 0.31 if rng.randf() < 0.5 else -ww * 0.31), wy, -0.031), c, Vector3.ZERO, 0.0)
			else:
				var h := wh * rng.randf_range(0.25, 0.6)
				s.box(Vector3(ww, h, 0.006), Vector3(x, wy + wh / 2.0 - h / 2.0, -0.031), c, Vector3.ZERO, 0.0)
	p.pop(was)


# ================================================================ what stands in it

static func _things(t: VetPortTown) -> void:
	var y := VetPortTown.PAVE
	var mid := VetPortTown.COURT_Z
	for e in [[Vector3(24.2, y, mid - 4.95), 180.0, true], [Vector3(33.4, y, mid + 4.95), 0.0, true], [Vector3(42.6, y, mid - 4.95), 180.0, true], [Vector3(53.6, y, mid + 4.95), 0.0, true], [Vector3(70.4, y, mid - 4.95), 180.0, true],
			[Vector3(80.2, y, mid + 4.95), 0.0, false], [Vector3(90.4, y, mid - 4.95), 180.0, true], [Vector3(100.6, y, mid + 4.95), 0.0, false]]:
		t._lamp(t._plot("Lamp", e[0]), e[0], e[1], e[2])
	for e in [[Vector3(28.6, y, mid + 6.7), 0.62, 2.0], [Vector3(38.2, y, mid - 6.7), 0.62, 2.3], [Vector3(47.6, y, mid + 6.7), 0.62, 1.9]]:
		var p := t._plot("Tub", e[0])
		t.tub(p.solid, e[0], e[1], float(e[2]) * 90.0)
	var b := t._plot("Benches", Vector3(44, 0, mid))
	for e in [[Vector3(43.0, y, mid + 6.7), 180.0], [Vector3(34.4, y, mid - 6.7), 0.0]]:
		VetPortKit.bench(b.solid, VetPortKit.put(e[0], e[1]), 1.9)
		t.solids.append([(e[0] as Vector3) + Vector3(0, 1, 0), Vector3(2.0, 2, 0.62), e[1]])
	# (what the people who live here put out: a bin each, some jugs for the water)
	var c := t._plot("Bins", Vector3(56, 0, mid - 6))
	for e in [[54.85, -6.95], [69.35, -6.9], [55.35, 6.8]]:
		VetPortKit.bin(c.solid, VetPortKit.put(Vector3(e[0], y, mid + float(e[1]))))
		t.posts.append([Vector3(e[0], 0, mid + float(e[1])), 0.26])
	for k in 3:
		VetPortKit.jug(c.solid, VetPortKit.put(Vector3(71.1 + (k % 2) * 0.36, y, mid - 7.05 + (k / 2) * 0.34), k * 70), VetPortKit.paint(["4f7fa0", "8a7a4a", "7a8a90"][k], 0.4))
	t.solids.append([Vector3(71.3, 1, mid - 6.9), Vector3(0.8, 2, 0.8), 0.0])
	t.thing("speeder_d", Vector3(29.6, 0, mid - 3.05), 91.0)
	t.thing("speeder_f", Vector3(38.4, 0, mid + 3.05), 268.0)
	t.thing("speeder_c", Vector3(47.0, 0, mid - 3.1), 90.0)
	t.thing("speeder_b", Vector3(65.4, 0, mid + 3.0), 271.0)
	# the street's name, on the corner house
	var n := t._plot("Name", Vector3(17, 3, mid - 7))
	n.solid.box(Vector3(0.05, 0.34, 1.9), Vector3(16.98, 3.05, mid - 6.35), VetPortKit.DARK)
	for k in [-0.85, 0.85]:
		n.solid.rod(Vector3(16.98, 3.22, mid - 6.35 + k), Vector3(16.98, 3.5, mid - 6.35 + k), 0.015, VetPortKit.IRON, 5)
	n.solid.rod(Vector3(16.98, 3.5, mid - 7.5), Vector3(16.98, 3.5, mid - 5.35), 0.022, VetPortKit.IRON, 6)
	for e in [-1.0, 1.0]:
		VetKit.words(n.node, "PRISM COURT", Vector3(16.98 + e * 0.028, 3.05, mid - 6.35), 90.0 * e, 0.0042, Color("ffe2b0"), 48, 0.9)


## Where the droids have shut the street: blocks across the road, a lamp on
## legs that looks down it, a red light that turns, crates, and somebody's
## transport behind it.
static func bars(t: VetPortTown) -> void:
	var x := VetPortTown.BARS if not t.night else VetPortTown.BARS_NIGHT
	var on := x - 77.6                     # (all that stands round it was set out for there)
	var mid := VetPortTown.COURT_Z
	var p := t._plot("Street bars", Vector3(x, 1, mid - 3))
	var q := t._plot("Street bars 2", Vector3(x + 1, 1, mid + 3))
	# the first line: three light barriers, a sign on the middle one
	for i in 3:
		_barrier(p if i < 2 else q, VetPortKit.put(Vector3(on + 72.3 + (i % 2) * 0.35, 0, -116.9 + i * 2.5), 90.0 + i * 5.0))
	# the second: blocks, two rows with a way round between them
	for e in [[x, -120.3, 90.0], [x, -117.0, 92.0], [x + 1.9, -114.2, 88.0], [x + 0.1, -111.4, 91.0], [x, -108.2, 90.0]]:
		var pl := p if float(e[1]) < mid else q
		_block(pl.solid, VetPortKit.put(Vector3(e[0], 0.0 if absf(float(e[1]) - mid) < 4.5 else VetPortTown.PAVE, e[1]), e[2]))
		t._stands(Vector3(e[0], 0.55, e[1]), Vector3(2.5, 1.1, 0.7), e[2])
	for e in [[Vector3(on + 81.4, 0, -117.2), Vector3(1.3, 0.95, 0.95), 12.0], [Vector3(on + 82.3, 0, -116.1), Vector3(1.0, 0.8, 0.9), -20.0], [Vector3(on + 81.5, 0.95, -117.2), Vector3(0.9, 0.6, 0.7), 30.0], [Vector3(on + 81.0, 0, -110.0), Vector3(1.2, 0.9, 0.9), 4.0]]:
		VetPortKit.crate((p if (e[0] as Vector3).z < mid else q).solid, VetPortKit.put(e[0], e[2]), e[1])
	t.thing("speeder_d", Vector3(on + 85.6, 0, mid - 0.6), 192.0, 1.15)
	# the lamp on its legs
	var foot := Vector3(on + 78.9, 0, -109.4)
	for k in 3:
		var a := TAU * k / 3.0
		q.solid.rod(foot + Vector3(sin(a) * 0.62, 0.02, cos(a) * 0.62), foot + Vector3(0, 1.5, 0), 0.022, VetPortKit.IRON, 6)
	q.solid.rod(foot + Vector3(0, 1.2, 0), foot + Vector3(0, 2.6, 0), 0.03, VetPortKit.DARK, 8)
	q.solid.box(Vector3(0.2, 0.44, 0.9), foot + Vector3(0, 2.75, 0), VetPortKit.DARK, Vector3(0, 0, -8))
	t.lamp_glass(Vector3(0.05, 0.32, 0.76), foot + Vector3(-0.11, 2.74, 0), Color("fff0d0"), Vector3.LEFT, 2.4).rotation.z = deg_to_rad(-8.0)
	t.posts.append([foot, 0.6])
	t.glows.append([foot + Vector3(-0.2, 2.74, 0), 2.2, Color("ffe9c4")])
	VetPortKit.beam(t.root, foot + Vector3(-0.3, 2.74, 0), Vector3(on + 70.0, 0.0, mid + 0.5), Color("ffe6c0"), 7.0, 58, 15.0, false, 46)
	# the red one
	var post := Vector3(on + 77.5, 0, -119.0)
	p.solid.rod(post, post + Vector3(0, 1.9, 0), 0.03, VetPortKit.DARK, 8)
	p.solid.lathe([[0.0, 0.2], [0.06, 0.18], [0.075, 0.1], [0.075, 0.0], [0.1, 0.0], [0.1, -0.04]], post + Vector3(0, 1.94, 0), VetPortKit.paint("ff3a20", 0.3, 0, 2.6), 12)
	t.glows.append([post + Vector3(0, 2.02, 0), 1.3, Color("ff4a28")])
	VetPortKit.light(t.root, post + Vector3(-0.3, 2.0, 0), Color("ff4a28"), 2.2, 6.0, false, 46)
	VetKit.words(p.node, "STREET CLOSED", VetPortKit.put(Vector3(on + 72.65, 0, -114.4), 95.0) * Vector3(0, 0.95, -0.027), -85.0, 0.0030, Color("2a2420"), 48, 0.9)
	if not t.night:                  # (and what has come up through the road since they shut it)
		VetPortDress.bed(t, q, Vector3(on + 86.9, 0, mid + 3.35), 3.2, 40.0)


## Red and white boards on two legs, along x.
static func _barrier(p: VetPortKit.Plot, xf: Transform3D) -> void:
	var s := p.solid
	var was := s.push(xf)
	for y in [0.5, 0.95]:
		for k in 6:
			s.box(Vector3(0.385, 0.2, 0.05), Vector3(-0.96 + k * 0.384, y, 0), VetPortKit.paint("a53a2c", 0.6) if (k + int(y > 0.9)) % 2 == 0 else VetPortKit.PAPER, Vector3.ZERO, 0.0)
	for e in [-1.0, 1.0]:
		s.box(Vector3(0.06, 1.1, 0.06), Vector3(e * 0.95, 0.55, -0.03), VetPortKit.DARK)
		s.box(Vector3(0.08, 0.06, 0.7), Vector3(e * 0.95, 0.03, 0), VetPortKit.DARK)
	s.pop(was)
	beacons(p, [xf * Transform3D(Basis.IDENTITY, Vector3(-0.95, 1.1, -0.03)), xf * Transform3D(Basis.IDENTITY, Vector3(0.95, 1.1, -0.03))])


## Road lamps: each a battery box, on it a steel drum with amber glass at either
## end. all: where each one stands.
static func beacons(p: VetPortKit.Plot, all: Array) -> void:
	var glass := RangeKit.Heap.new([])
	for xf: Transform3D in all:
		var was := p.solid.push(xf)
		p.solid.box(Vector3(0.12, 0.045, 0.085), Vector3(0, 0.0225, 0), VetPortKit.paint("8a6a1e", 0.6))
		p.solid.rod(Vector3(0, 0.083, -0.026), Vector3(0, 0.083, 0.026), 0.048, VetPortKit.DARK, 16)
		p.solid.pop(was)
		for turn: float in [0.0, PI]:
			var x := xf * Transform3D(Basis(Vector3.UP, turn), Vector3(0, 0.083, 0))
			glass.add(LampKit.stud(0.031, Color("ffb040"), 1.5, {"throw": 0.0}), x.translated_local(Vector3(0, 0, 0.026)), null, false)
	glass.done(p.node)


## A cast block as the Confederacy brings them, two and a half metres along x.
static func _block(s: VetPortPile, xf: Transform3D) -> void:
	var was := s.push(xf)
	var skin := VetPortKit.paint("6d6a62", 0.75, 0.1)
	var ring := func(x: float) -> PackedVector3Array:
		return PackedVector3Array([Vector3(x, 0, 0.34), Vector3(x, 0.16, 0.34), Vector3(x, 0.4, 0.17), Vector3(x, 1.05, 0.12), Vector3(x, 1.05, -0.12), Vector3(x, 0.4, -0.17), Vector3(x, 0.16, -0.34), Vector3(x, 0, -0.34)])
	s.loft([ring.call(-1.24), ring.call(1.24)], skin, true, false, 3)
	for k in 5:
		s.box(Vector3(0.2, 0.012, 0.25), Vector3(-0.96 + k * 0.48, 1.055, 0), VetPortKit.HAZARD if k % 2 == 0 else VetPortKit.BLACK, Vector3.ZERO, 0.0)
	for e in [-1.0, 1.0]:
		s.box(Vector3(0.05, 0.5, 0.3), Vector3(e * 1.25, 0.72, 0), VetPortKit.IRON)
		s.cable([Vector3(e * 0.5 - 0.1, 1.05, 0), Vector3(e * 0.5 - 0.08, 1.14, 0), Vector3(e * 0.5 + 0.08, 1.14, 0), Vector3(e * 0.5 + 0.1, 1.05, 0)], 0.014, VetPortKit.IRON, 0.0, 6)
	s.pop(was)


## The same for what falls against one: its foot and what stands on it.
static func block_parts() -> Array[PackedVector3Array]:
	var all: Array[PackedVector3Array] = []
	for side: Array in [[[0.0, 0.34], [0.16, 0.34], [0.4, 0.17]], [[0.4, 0.17], [1.05, 0.12]]]:
		var p := PackedVector3Array()
		for e: Array in side:
			for x in [-1.24, 1.24]:
				p.append_array([Vector3(x, e[0], e[1]), Vector3(x, e[0], -e[1])])
		all.append(p)
	return all
