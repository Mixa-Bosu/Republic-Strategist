class_name VetPortShops
extends RefCounted
## What's in the shops of Chaleydonia, and what stands before them: shelves
## with goods on three walls, a counter somebody can stand behind, things on
## show in the window, tables in the canteen. All of it goes into the heap of
## the house it belongs to (VetPortKit.Plot.inside), which throws no shadow and
## isn't drawn from far off.
##
##   VetPortShops.fill(plot, room, a, b, deep, high, light, rng)    a room behind a front, a..b wide (VetPortKit.front calls it)
##   VetPortShops.window(plot, room, x0, x1, rng)                   what stands in one of its windows
##   VetPortShops.stall(town, at, yaw, goods, cloth)                a stall in the open, its front to +z
##   VetPortShops.stand(town, xf, w, goods)                         a low stand before a window
##
## goods: part, droid, crystal, lamp, cloth, tea, green, pawn, food, book

## Which room sells what. (The others are halls of houses, and the water office.)
const SELLS := {"parts": "part", "droids": "droid", "crystals": "crystal", "lamps": "lamp", "cloth": "cloth", "tea": "tea", "greens": "green", "pawn": "pawn", "canteen": "food"}
## A cup from its bottom up the inside and down again (VetPortPile.lathe).
const CUP := [[0.0, 0.012], [0.026, 0.012], [0.035, 0.07], [0.04, 0.07], [0.03, 0.0]]


static func p(c: Variant, rough := 0.6, metal := 0.1, lit := 0.0, crystal := 0.0) -> Array:
	return VetPortKit.paint(c, rough, metal, lit, crystal)


# ================================================================ one thing for sale

## One of them, standing on `at`, no wider than 0.3.
static func item(s: VetPortPile, what: String, at: Vector3, rng: RandomNumberGenerator) -> void:
	var K := VetPortKit
	var was := s.push(Transform3D(Basis(Vector3.UP, rng.randf_range(-0.5, 0.5)), at))
	var i := rng.randi() % 5
	match what:
		"part":
			if i == 0:
				var size := Vector3(rng.randf_range(0.16, 0.28), rng.randf_range(0.12, 0.24), 0.2)
				s.box(size, Vector3(0, size.y / 2.0, 0), [K.WOOD, K.IRON, p("7d858f"), p("6e6332")][rng.randi() % 4])
			elif i == 1:
				s.lathe([[0.0, 0.2], [0.08, 0.2], [0.09, 0.0]], Vector3.ZERO, [K.STEEL, K.BRASS, K.IRON][rng.randi() % 3], 16)
			elif i == 2:
				s.rod(Vector3(-0.12, 0.072, 0), Vector3(0.12, 0.072, 0), 0.07, K.IRON, 9)
				s.rod(Vector3(-0.15, 0.072, 0), Vector3(0.15, 0.072, 0), 0.03, K.STEEL, 6)
			elif i == 3:
				s.lathe([[0.05, 0.06], [0.11, 0.06], [0.11, 0.0], [0.05, 0.0], [0.05, 0.06]], Vector3(0, 0.11, 0), K.RUBBER, 20, Basis(Vector3.RIGHT, 1.35))
			else:
				s.box(Vector3(0.2, 0.09, 0.16), Vector3(0, 0.05, 0), p("8a4a30", 0.5, 0.3))
				for k in 3:
					s.lathe([[0.0, 0.1], [0.026, 0.1], [0.026, 0.0]], Vector3(-0.06 + k * 0.06, 0.09, 0), K.STEEL, 12)
		"droid":
			if i < 2:            # a dome, with its eye
				var c: Array = p([Color("aeb4b8"), Color("8a4a30"), Color("4d6f8a")][rng.randi() % 3], 0.45, 0.4)
				s.lathe([[0.0, 0.17], [0.07, 0.15], [0.12, 0.09], [0.135, 0.03], [0.14, 0.0]], Vector3.ZERO, c, 20)
				s.box(Vector3(0.05, 0.04, 0.03), Vector3(0, 0.085, 0.115), K.BLACK)
				s.ball(Vector3(0, 0.085, 0.13), Vector3.ONE * 0.014, p("ff5a38", 0.3, 0, 1.6), 10)
			elif i == 2:         # an arm with its claw
				s.rod(Vector3(-0.13, 0.03, 0), Vector3(0.02, 0.14, 0), 0.022, K.STEEL, 7)
				s.rod(Vector3(0.02, 0.14, 0), Vector3(0.14, 0.05, 0.02), 0.018, K.BRASS, 7)
				s.ball(Vector3(0.02, 0.14, 0), Vector3.ONE * 0.034, K.IRON, 12)
				for e in [-1.0, 1.0]:
					s.rod(Vector3(0.14, 0.05, 0.02), Vector3(0.17, 0.012, 0.02 + e * 0.03), 0.007, K.STEEL, 5)
			elif i == 3:         # a head on a stick
				s.lathe([[0.0, 0.02], [0.07, 0.02], [0.07, 0.0]], Vector3.ZERO, K.IRON, 14)
				s.rod(Vector3.ZERO, Vector3(0, 0.12, 0), 0.012, K.IRON, 5)
				s.box(Vector3(0.12, 0.13, 0.1), Vector3(0, 0.18, 0), p("9a8a68", 0.55, 0.3))
				for e in [-1.0, 1.0]:
					s.ball(Vector3(e * 0.032, 0.2, 0.052), Vector3.ONE * 0.017, p("ffd070", 0.3, 0, 1.5), 10)
			else:                # a coil of cable
				for k in 3:
					s.lathe([[0.085, 0.018], [0.105, 0.0], [0.085, -0.018], [0.07, 0.0], [0.085, 0.018]], Vector3(0.008 * k, 0.02 + k * 0.034, 0), [K.RUBBER, p("8a3a28", 0.8)][k % 2], 18)
		"crystal":
			var c: Array = [K.CRYSTAL_HOT, K.CRYSTAL, p("ffb0d8", 0.12, 0.2, 0.9, 1.0), p("b6ffd8", 0.12, 0.2, 0.8, 1.0)][rng.randi() % 4]
			s.box(Vector3(0.14, 0.05, 0.14), Vector3(0, 0.025, 0), K.DARK)
			s.shards(Vector3(0, 0.05, 0), rng.randf_range(0.14, 0.3), 3, c, rng)
		"lamp":
			var col: Color = [Color("ffc27a"), Color("ff9a6a"), Color("bfeaff"), Color("ffe6b0"), Color("9be0c0")][rng.randi() % 5]
			# (brightest where the lamp in it is)
			var lit := func(k: float) -> Array: return p(col.darkened(0.12), 0.5, 0.0, k)
			if i < 3:
				s.lathe([[0.0, 0.302], [0.025, 0.3], [0.028, 0.288]], Vector3.ZERO, K.BRASS, 20)
				s.lathe([[0.024, 0.29], [0.078, 0.272], [0.082, 0.262]], Vector3.ZERO, lit.call(0.16), 20)
				s.lathe([[0.082, 0.262], [0.09, 0.225]], Vector3.ZERO, lit.call(0.38), 20)
				s.lathe([[0.09, 0.225], [0.1, 0.178]], Vector3.ZERO, lit.call(0.62), 20)
				s.lathe([[0.1, 0.178], [0.105, 0.155]], Vector3.ZERO, lit.call(0.42), 20)
				s.lathe([[0.107, 0.156], [0.107, 0.15], [0.03, 0.148]], Vector3.ZERO, K.BRASS, 20)
				s.lathe([[0.02, 0.15], [0.014, 0.09], [0.022, 0.03], [0.08, 0.012], [0.082, 0.0]], Vector3.ZERO, K.BRASS, 16)
			else:
				s.box(Vector3(0.13, 0.03, 0.13), Vector3(0, 0.015, 0), K.IRON)
				for q: Array in [[0.05, 0.4], [0.105, 0.68], [0.16, 0.34]]:
					s.box(Vector3(0.092, 0.055 if q[0] > 0.1 else 0.05, 0.092), Vector3(0, q[0], 0), lit.call(q[1]), Vector3.ZERO, 0.0)
				s.lathe([[0.0, 0.066], [0.02, 0.062], [0.045, 0.036], [0.108, 0.0], [0.0, -0.004]], Vector3(0, 0.189, 0), K.IRON, 4, Basis(Vector3.UP, PI / 4.0))
				for q in 4:
					s.box(Vector3(0.012, 0.16, 0.012), Vector3(0.055 * (1 if q % 2 else -1), 0.105, 0.055 * (1 if q < 2 else -1)), K.IRON, Vector3.ZERO, 0.0)
				for q: float in [0.078, 0.132]:
					s.box(Vector3(0.106, 0.005, 0.106), Vector3(0, q, 0), K.IRON, Vector3.ZERO, 0.0)
		"cloth":
			var c := p([Color("a33d2e"), Color("c79f4a"), Color("4a7a8a"), Color("7b5a86"), Color("d9cdb4"), Color("47705a")][rng.randi() % 6], 0.95, 0.0, 0.1)
			if i < 3:
				_bolt(s, Vector3(0, 0.077, 0), 0.075, c)
				if rng.randf() < 0.7:
					_bolt(s, Vector3(0.06, 0.2, 0), 0.065, p((c[0] as Color).lightened(0.2), 0.95, 0.0, 0.1))
			else:
				# folded, the round of the fold to the front
				for k in 4:
					var f := p((c[0] as Color).darkened(0.12 * k), 0.95, 0.0, 0.08)
					var turned := s.push(Transform3D(Basis(Vector3.UP, deg_to_rad((k % 3 - 1) * 4.0)), Vector3(0, 0.024 + k * 0.05, 0)))
					s.box(Vector3(0.24, 0.044, 0.236), Vector3(0, 0, -0.012), f)
					s.rod(Vector3(-0.119, 0, 0.106), Vector3(0.119, 0, 0.106), 0.0225, f, 14)
					s.pop(turned)
		"tea":
			s.lathe([[0.0, 0.2], [0.05, 0.2], [0.055, 0.17], [0.075, 0.16], [0.08, 0.0]], Vector3.ZERO, p([Color("a07a36"), Color("5a7a6a"), Color("9a4a34"), Color("c8b894")][rng.randi() % 4], 0.5, 0.2, 0.06), 16)
		"green":
			# a flat crate, and what grows under lamps
			s.box(Vector3(0.29, 0.015, 0.29), Vector3(0, 0.012, 0), K.OLD_WOOD, Vector3.ZERO, 0.0)
			for e in [-1.0, 1.0]:
				s.box(Vector3(0.3, 0.09, 0.014), Vector3(0, 0.05, e * 0.145), K.WOOD, Vector3.ZERO, 0.0)
				s.box(Vector3(0.014, 0.088, 0.276), Vector3(e * 0.143, 0.05, 0), K.WOOD, Vector3.ZERO, 0.0)
			var c: Color = [Color("b8492c"), Color("c99a34"), Color("6d8f3a"), Color("7a4f86"), Color("d2b78a")][i]
			if i == 2:
				for k in 5:
					var q := Vector3((k % 3 - 1) * 0.085, 0.09, (k / 3) * 0.13 - 0.06)
					for f in 7:
						s.lathe([[0.0, 0.16], [0.018, 0.125], [0.026, 0.08], [0.014, 0.02], [0.006, 0.0]], q, p(c.lightened(f * 0.03), 0.8, 0.0, 0.05), 8, Basis(Vector3.UP, TAU * f / 7.0 + k) * Basis(Vector3.RIGHT, 0.32 + 0.3 * (f % 2)) * Basis.from_scale(Vector3(1.0, 1.0, 0.3)))
			else:
				for k in 9:
					s.ball(Vector3((k % 3 - 1) * 0.088, 0.075 + (0.02 if k == 4 else 0.0), (k / 3 - 1) * 0.088), Vector3(0.045, 0.045 if i != 4 else 0.036, 0.045 if i != 4 else 0.055), p(c.lightened(rng.randf_range(-0.1, 0.1)), 0.55, 0.0, 0.05), 12)
		"pawn":
			if i == 0:           # a clock without hands, a picture, a horn, a helmet nobody fetched
				s.box(Vector3(0.18, 0.26, 0.1), Vector3(0, 0.13, 0), K.WOOD)
				s.lathe([[0.0, 0.01], [0.065, 0.01], [0.065, 0.0]], Vector3(0, 0.17, 0.05), K.PAPER, 20, Basis(Vector3.RIGHT, PI / 2.0))
			elif i == 1:
				s.box(Vector3(0.26, 0.2, 0.02), Vector3(0, 0.11, 0), K.BRASS, Vector3(-12, 0, 0))
				s.box(Vector3(0.21, 0.15, 0.006), Vector3(0, 0.112, 0.012), p([Color("4f6f7f"), Color("7f5a4a")][rng.randi() % 2], 0.9, 0, 0.05), Vector3(-12, 0, 0), 0.0)
			elif i == 2:
				s.lathe([[0.0, 0.05], [0.015, 0.06], [0.04, 0.165], [0.094, 0.262], [0.1, 0.262], [0.102, 0.257], [0.046, 0.16], [0.02, 0.05], [0.05, 0.0]], Vector3.ZERO, K.BRASS, 18)
			elif i == 3:
				s.lathe([[0.0, 0.2], [0.07, 0.185], [0.105, 0.12], [0.11, 0.03], [0.12, 0.0]], Vector3.ZERO, p("8a8f86", 0.5, 0.4), 20)
				s.box(Vector3(0.14, 0.03, 0.02), Vector3(0, 0.1, 0.1), K.BLACK)
			else:
				s.box(Vector3(0.24, 0.13, 0.15), Vector3(0, 0.065, 0), p("5a4a3a", 0.8))
				s.box(Vector3(0.05, 0.03, 0.02), Vector3(0, 0.1, 0.08), K.BRASS)
		"food":
			if i < 2:
				s.lathe([[0.0, 0.02], [0.1, 0.02], [0.12, 0.05], [0.11, 0.05], [0.07, 0.0], [0.0, 0.0]], Vector3.ZERO, K.PAPER, 16)
				s.ball(Vector3(0, 0.05, 0), Vector3(0.07, 0.04, 0.07), p("8a5a30", 0.8), 12)
			elif i < 4:
				s.lathe([[0.0, 0.24], [0.02, 0.24], [0.022, 0.17], [0.045, 0.14], [0.05, 0.0]], Vector3.ZERO, p([Color("7a3326"), Color("3f6a56"), Color("9a7a34")][rng.randi() % 3], 0.3, 0.1, 0.1), 14)
			else:
				for k in 3:
					s.lathe(CUP, Vector3(-0.09 + k * 0.09, 0, 0), p("cfc6ae", 0.6), 12)
	s.pop(was)


## Shelves against a wall: their middle at the origin of xf, looking to +z.
static func rack(s: VetPortPile, xf: Transform3D, w: float, rows: Array, what: String, rng: RandomNumberGenerator, step := 0.33, full := 0.85) -> void:
	var was := s.push(xf)
	for y: float in rows:
		s.box(Vector3(w - 0.04, 0.03, 0.34), Vector3(0, y - 0.015, 0), VetPortKit.OLD_WOOD, Vector3.ZERO, 0.0)
		var x := -w / 2.0 + 0.2
		while x < w / 2.0 - 0.14:
			if rng.randf() < full:
				item(s, what, Vector3(x, y, 0), rng)
			x += step
	for e in [-1.0, 1.0]:
		for q in [-0.15, 0.15]:              # (posts, not boards: one looks past them at what's on the shelves)
			s.box(Vector3(0.035, float(rows[-1]) + 0.35, 0.035), Vector3(e * (w / 2.0), (float(rows[-1]) + 0.35) / 2.0, q), VetPortKit.OLD_WOOD, Vector3.ZERO, 0.0)
	s.pop(was)


## A counter along x: boards before it, a top, a till, and a lamp's worth of
## what is being sold on it.
static func counter(s: VetPortPile, x0: float, x1: float, z: float, what: String, rng: RandomNumberGenerator, wood: Array = []) -> void:
	var K := VetPortKit
	var c: Array = wood if not wood.is_empty() else K.WOOD
	var w := x1 - x0
	var mid := (x0 + x1) / 2.0
	s.box(Vector3(w, 0.88, 0.5), Vector3(mid, 0.5, z), c)
	for k in maxi(2, int(w / 0.5)):
		s.box(Vector3(0.05, 0.74, 0.02), Vector3(x0 + 0.12 + k * (w - 0.24) / maxi(1, maxi(2, int(w / 0.5)) - 1), 0.5, z + 0.256), K.OLD_WOOD, Vector3.ZERO, 0.0)
	s.box(Vector3(w + 0.08, 0.05, 0.6), Vector3(mid, 0.965, z), K.OLD_WOOD)
	# the till, a pair of scales
	s.box(Vector3(0.3, 0.16, 0.26), Vector3(x1 - 0.3, 1.07, z - 0.04), K.IRON)
	s.box(Vector3(0.26, 0.12, 0.02), Vector3(x1 - 0.3, 1.2, z - 0.02), K.BLACK, Vector3(-25, 0, 0))
	s.box(Vector3(0.2, 0.06, 0.006), Vector3(x1 - 0.3, 1.205, z - 0.004), p("ffb060", 0.4, 0, 0.9), Vector3(-25, 0, 0), 0.0)
	var x := x0 + 0.25
	while x < x1 - 0.62:
		if rng.randf() < 0.55:
			item(s, what, Vector3(x, 0.99, z + rng.randf_range(-0.06, 0.08)), rng)
		x += 0.38


# ================================================================ rooms

## All that is in a room of a house, a to b on x, from the glass (z = 0) back
## to -deep. The walls, the floor and the hanging lamps are there already.
static func fill(pl: VetPortKit.Plot, room: String, a: float, b: float, deep: float, high: float, light: Color, rng: RandomNumberGenerator, opts := {}) -> void:
	var s: VetPortPile = pl.inside
	var K := VetPortKit
	var w := b - a
	var mid := (a + b) / 2.0
	var what: String = SELLS.get(room, "")
	if what != "":
		_shop(s, room, what, a, b, deep, high, light, rng, opts)
		return
	match room:
		"water":
			for k in int(w / 0.5):
				s.box(Vector3(0.015, high - 0.2, 0.01), Vector3(a + 0.25 + k * 0.5, high / 2.0, -deep + 0.012), p("5a7a8a", 0.4, 0, 0.1), Vector3.ZERO, 0.0)
			var x1 := b - 1.5
			s.box(Vector3(x1 - a - 0.7, 1.02, 0.45), Vector3((x1 + a + 0.7) / 2.0, 0.57, -1.6), K.DEEP)
			s.box(Vector3(x1 - a - 0.6, 0.05, 0.6), Vector3((x1 + a + 0.7) / 2.0, 1.1, -1.58), K.PALE)
			for k in 2:              # two windows of glass over the counter, a slot under each; one is shut
				var x := lerpf(a + 0.7, x1, 0.28 + k * 0.45)
				s.box(Vector3(0.06, 0.95, 0.05), Vector3(x - 0.55, 1.6, -1.62), K.STEEL)
				s.box(Vector3(0.06, 0.95, 0.05), Vector3(x + 0.55, 1.6, -1.62), K.STEEL)
				s.box(Vector3(1.16, 0.06, 0.06), Vector3(x, 2.1, -1.62), K.STEEL)
				if k == 1:
					s.box(Vector3(1.04, 0.6, 0.02), Vector3(x, 1.77, -1.62), p("8d949d", 0.6, 0.2))
				s.box(Vector3(0.34, 0.24, 0.03), Vector3(x + 0.2, 1.25, -1.72), K.BLACK, Vector3(-14, 0, 0))
				s.box(Vector3(0.7, 0.14, 0.02), Vector3(x, 2.19, -1.6), p("bfe6ff" if k == 0 else "39465a", 0.4, 0, 0.8 if k == 0 else 0.0), Vector3.ZERO, 0.0)
			for x in [b - 0.62, b - 1.5]:
				s.lathe([[0.0, 2.5], [0.2, 2.48], [0.42, 2.3], [0.42, 0.4], [0.3, 0.2], [0.3, 0.06]], Vector3(x, 0, -deep + 0.6), K.STEEL, 14)
				for y in [0.7, 1.5, 2.2]:
					s.lathe([[0.43, 0.05], [0.44, 0.0], [0.43, -0.05]], Vector3(x, y, -deep + 0.6), K.IRON, 14)
				s.lathe([[0.0, 0.03], [0.1, 0.03], [0.1, 0.0]], Vector3(x, 1.8, -deep + 1.03), K.PAPER, 12, Basis(Vector3.RIGHT, PI / 2))
				s.box(Vector3(0.008, 0.08, 0.01), Vector3(x - 0.03, 1.785, -deep + 1.07), p("c03020", 0.5, 0, 0.6), Vector3(0, 0, 50))
			# a row of seats for those who wait, and the jugs that stand in line for them
			s.box(Vector3(1.7, 0.05, 0.4), Vector3(a + 1.2, 0.47, -0.62), K.STEEL)
			for e in [-0.7, 0.7]:
				s.box(Vector3(0.05, 0.42, 0.34), Vector3(a + 1.2 + e, 0.25, -0.62), K.IRON)
			for k in 4:
				K.jug(s, K.put(Vector3(mid + 0.1 + k * 0.36, 0.07, -0.55 - (k % 2) * 0.12), k * 77.0), p(["4f7fa0", "8a7a4a", "7a8a90", "5d7a88"][k], 0.4))
			s.box(Vector3(0.5, 0.7, 0.02), Vector3(mid - w * 0.2, 1.95, -deep + 0.025), K.PAPER, Vector3.ZERO, 0.0)
		"hall":
			var sw := minf(1.3, w * 0.5)
			for k in 8:
				s.box(Vector3(sw, 0.18, 0.28), Vector3(b - 0.08 - sw / 2.0, 0.15 + k * 0.18, -1.0 - k * 0.24), K.PALE)
			for k in 4:
				s.rod(Vector3(b - 0.12 - sw, 0.24 + k * 0.36, -1.0 - k * 0.48), Vector3(b - 0.12 - sw, 1.12 + k * 0.36, -1.0 - k * 0.48), 0.014, K.IRON, 5)
			s.rod(Vector3(b - 0.12 - sw, 1.12, -1.0), Vector3(b - 0.12 - sw, 2.2, -2.44), 0.022, K.BRASS, 6)
			for k in 12:             # letterboxes
				s.box(Vector3(0.24, 0.17, 0.1), Vector3(a + 0.3 + (k % 3) * 0.27, 1.05 + (k / 3) * 0.2, -deep + 0.06), K.BRASS if k != 7 else K.IRON)
			s.box(Vector3(0.9, 0.03, 0.55), Vector3(mid - w * 0.12, 0.085, -0.785), p("5a3a30", 0.95))
			s.box(Vector3(0.62, 0.05, 0.3), Vector3(a + 0.5, 0.5, -deep + 0.4), K.WOOD)
			for e in [-0.26, 0.26]:
				s.box(Vector3(0.05, 0.42, 0.26), Vector3(a + 0.5 + e, 0.27, -deep + 0.4), K.OLD_WOOD)
			s.lathe([[0.0, 0.3], [0.13, 0.3], [0.17, 0.26], [0.12, 0.0]], Vector3(a + 0.32, 0.06, -0.6), K.DEEP, 18)
			s.shards(Vector3(a + 0.32, 0.34, -0.6), 0.4, 4, K.CRYSTAL, rng)
			# along the back wall what people have in a hallway: pictures, coats, a chest with something on it
			var x := a + 1.75
			var n := rng.randi() % 3
			while x < b - sw - 0.75:
				var back := -deep + 0.014
				match n % 3:
					0:
						for e: Array in [[-0.2, 1.55, 0.34, 0.46], [0.24, 1.62, 0.28, 0.24], [0.24, 1.3, 0.24, 0.3]]:
							s.box(Vector3(e[2], e[3], 0.03), Vector3(x + e[0], e[1], back), K.OLD_WOOD, Vector3.ZERO, 0.0)
							s.box(Vector3(e[2] - 0.06, e[3] - 0.06, 0.01), Vector3(x + e[0], e[1], back + 0.022), p(["6f7f86", "8a7a58", "5b6a52", "7d5244"][rng.randi() % 4], 0.8), Vector3.ZERO, 0.0)
					1:
						s.box(Vector3(0.86, 0.08, 0.03), Vector3(x, 1.72, back), K.OLD_WOOD, Vector3.ZERO, 0.0)
						for k in 3:
							var c: Array = p(["4a4f45", "5c4334", "39465a", "6d6248"][rng.randi() % 4], 0.95)
							s.loft([[1.68, 0.05, 0.04], [1.58, 0.15, 0.07], [1.0 - 0.1 * k, 0.17, 0.09]].map(func(e: Array) -> PackedVector3Array:
								var o := PackedVector3Array()
								for q in 7:
									o.append(Vector3(x - 0.28 + k * 0.28 + cos(TAU * q / 7.0) * float(e[1]), e[0], back + 0.012 + (1.0 + sin(TAU * q / 7.0)) * float(e[2])))
								return o), c, true, true, 0)
					2:
						s.box(Vector3(0.84, 0.78, 0.36), Vector3(x, 0.45, back + 0.18), K.WOOD)
						for k in 3:
							s.box(Vector3(0.76, 0.2, 0.015), Vector3(x, 0.22 + k * 0.23, back + 0.365), K.OLD_WOOD, Vector3.ZERO, 0.0)
							s.box(Vector3(0.12, 0.02, 0.02), Vector3(x, 0.22 + k * 0.23, back + 0.38), K.BRASS, Vector3.ZERO, 0.0)
						s.lathe([[0.0, 0.2], [0.02, 0.2], [0.13, 0.18], [0.16, 0.02], [0.0, 0.0]], Vector3(x + 0.22, 1.08, back + 0.18), K.paint(Color("ffd6a0"), 0.7, 0.0, 1.5), 10)
						s.rod(Vector3(x + 0.22, 0.84, back + 0.18), Vector3(x + 0.22, 1.12, back + 0.18), 0.02, K.BRASS, 6)
						item(s, "tea", Vector3(x - 0.2, 0.84, back + 0.18), rng)
				n += 1
				x += 1.25


static func _shop(s: VetPortPile, room: String, what: String, a: float, b: float, deep: float, high: float, light: Color, rng: RandomNumberGenerator, opts: Dictionary) -> void:
	var K := VetPortKit
	var w := b - a
	var mid := (a + b) / 2.0
	var lay := func(yaw: float, at: Vector3) -> Transform3D: return Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), at)
	var rows: Array = {"crystal": [0.62, 1.14, 1.66], "cloth": [0.5, 0.95, 1.4, 1.85], "tea": [1.25, 1.65, 2.05], "food": [1.25, 1.65, 2.05], "green": [0.5, 0.95, 1.4]}.get(what, [0.55, 1.05, 1.55, 2.05])
	rack(s, lay.call(0.0, Vector3(mid, 0.06, -deep + 0.19)), w - 0.24, rows, what, rng)
	# the two sides, from the back shelf as far as somebody who comes in has room
	var side_w := deep - 1.25
	if side_w > 0.8 and room != "canteen":
		rack(s, lay.call(90.0, Vector3(a + 0.19, 0.06, -0.55 - side_w / 2.0)), side_w, rows, what, rng, 0.36)
		rack(s, lay.call(-90.0, Vector3(b - 0.19, 0.06, -0.55 - side_w / 2.0)), side_w, rows, what, rng, 0.36)
	var open: bool = opts.get("open", false)
	if not open and room != "canteen":
		var cw := clampf(w * 0.5, 1.5, 3.2)
		counter(s, mid - cw / 2.0, mid + cw / 2.0, -deep + 1.5, what, rng, opts.get("counter", []))
	if open and what != "tea":           # what they have out on the counter to the street
		var x := a + 0.3
		while x < a + float(opts.get("open_w", 3.0)) - 0.2:
			if absf(x - a - 1.5) > 0.5:
				item(s, what, Vector3(x, 1.06, -0.12 + rng.randf_range(-0.08, 0.08)), rng)
			x += 0.33
	match room:
		"parts":
			for k in 3:
				s.cable([Vector3(a + 0.8 + k * 0.12, high - 0.1, -0.9), Vector3(a + 0.74 + k * 0.12, 2.1, -0.9), Vector3(a + 0.86 + k * 0.12, 2.1, -0.9), Vector3(a + 0.8 + k * 0.12, high - 0.1, -0.9)], 0.016, K.RUBBER)
			# half an engine on a hoist
			s.box(Vector3(w - 0.3, 0.09, 0.09), Vector3(mid, high - 0.1, -1.7), p("b98a2f", 0.6, 0.3))
			var x := b - 1.1
			s.rod(Vector3(x, high - 0.12, -1.7), Vector3(x, 1.7, -1.7), 0.012, K.STEEL, 5)
			s.lathe([[0.0, 0.62], [0.1, 0.6], [0.2, 0.5], [0.22, 0.1], [0.14, 0.0], [0.0, 0.0]], Vector3(x, 1.08, -1.7), K.IRON, 12)
			for k in 5:
				s.lathe([[0.225, 0.02], [0.235, 0.0], [0.225, -0.02]], Vector3(x, 1.2 + k * 0.08, -1.7), K.BRASS, 12)
		"droids":
			# a droid on the bench without its legs, its chest open; two that wait by the wall
			var x := b - 1.2
			s.box(Vector3(1.5, 0.08, 0.7), Vector3(x, 0.86, -1.55), K.IRON)
			for e in [-0.65, 0.65]:
				s.box(Vector3(0.07, 0.8, 0.55), Vector3(x + e, 0.44, -1.55), K.DARK)
			var c := p("8d8a7c", 0.5, 0.4)
			s.box(Vector3(0.4, 0.46, 0.28), Vector3(x, 1.13, -1.55), c)
			s.box(Vector3(0.24, 0.26, 0.02), Vector3(x, 1.15, -1.405), K.BLACK, Vector3.ZERO, 0.0)
			for k in 4:
				s.cable([Vector3(x - 0.09 + k * 0.06, 1.24, -1.4), Vector3(x - 0.1 + k * 0.07, 1.1, -1.34 + (k % 2) * 0.03), Vector3(x - 0.16 + k * 0.11, 0.93, -1.3)], 0.009, p(["c84a30", "4a8ac0", "d8b040", "3a3a3a"][k], 0.7), 0.0, 4)
			s.box(Vector3(0.05, 0.03, 0.02), Vector3(x + 0.08, 1.26, -1.39), p("5affa0", 0.4, 0, 1.6), Vector3.ZERO, 0.0)
			s.rod(Vector3(x, 1.36, -1.55), Vector3(x, 1.44, -1.55), 0.04, K.STEEL, 7)
			s.box(Vector3(0.2, 0.18, 0.18), Vector3(x, 1.53, -1.55), c, Vector3(0, 18, 0))
			for e in [-1.0, 1.0]:
				s.ball(Vector3(x + e * 0.045 + 0.028, 1.55, -1.462), Vector3.ONE * 0.022, p("ffd070", 0.3, 0, 1.2), 6)
				s.rod(Vector3(x + e * 0.24, 1.3, -1.55), Vector3(x + e * 0.34, 1.05, -1.5), 0.035, K.STEEL, 7)
			for k in 2:
				var q := Vector3(a + 0.85 + k * 0.62, 0.06, -1.1 - k * 0.1)
				s.lathe([[0.0, 0.9], [0.1, 0.88], [0.19, 0.78], [0.21, 0.7], [0.215, 0.16], [0.18, 0.1], [0.0, 0.1]], q, [p("aeb4b8", 0.5, 0.35), p("7a5a3a", 0.6, 0.3)][k], 12)
				s.lathe([[0.216, 0.03], [0.222, 0.0], [0.216, -0.03]], q + Vector3(0, 0.66, 0), [p("3f6a8a", 0.5, 0.2), K.BRASS][k], 12)
				s.ball(q + Vector3(0.03, 0.8, 0.17), Vector3.ONE * 0.035, K.BLACK, 7)
				for e in [-1.0, 1.0]:
					s.box(Vector3(0.07, 0.62, 0.14), q + Vector3(e * 0.26, 0.42, 0), K.PALE)
					s.box(Vector3(0.1, 0.09, 0.28), q + Vector3(e * 0.26, 0.05, 0.02), K.IRON)
		"crystals":
			# the wheel he cuts them on, its lamp
			s.rod(Vector3(mid + 0.4, 1.0, -deep + 1.42), Vector3(mid + 0.4, 1.28, -deep + 1.42), 0.03, K.IRON, 7)
			s.lathe([[0.0, 0.02], [0.13, 0.02], [0.14, 0.0], [0.13, -0.02], [0.0, -0.02]], Vector3(mid + 0.4, 1.3, -deep + 1.42), K.STEEL, 14, Basis(Vector3.BACK, PI / 2.0))
		"lamps":
			var hung: Array[Vector3] = []
			for k in int(w / 0.42) * 2:
				var lx := rng.randf_range(a + 0.45, b - 0.45)
				var ly := rng.randf_range(1.75, 2.4)
				var lz := rng.randf_range(-deep + 0.6, -0.5)
				if hung.any(func(h: Vector3): return Vector2(h.x - lx, h.z - lz).length() < 0.25):
					continue             # no two in one another
				hung.append(Vector3(lx, ly, lz))
				var c: Array = p([Color("ffc27a"), Color("ff9a6a"), Color("bfeaff"), Color("ffe6b0"), Color("9be0c0")][rng.randi() % 5], 0.4, 0.0, 0.95)
				s.rod(Vector3(lx, high, lz), Vector3(lx, ly, lz), 0.005, K.BLACK, 4)
				if rng.randf() < 0.5:
					s.ball(Vector3(lx, ly - 0.1, lz), Vector3(0.09, 0.12, 0.09), c, 14)
				else:
					s.lathe([[0.0, 0.2], [0.03, 0.2], [0.11, 0.06], [0.11, 0.0], [0.05, -0.05]], Vector3(lx, ly - 0.2, lz), c, 16)
		"cloth":
			for k in 2:              # two that wear what he has made
				var x := mid + (k * 2 - 1) * minf(w * 0.3, 1.3)
				s.lathe([[0.0, 0.03], [0.2, 0.03], [0.2, 0.0]], Vector3(x, 0.07, -0.75), K.IRON, 20)
				s.rod(Vector3(x, 0.08, -0.75), Vector3(x, 1.0, -0.75), 0.02, K.IRON)
				s.loft(_dress(Vector3(x, 0, -0.75)), p(["7a3b5a", "31617a"][k], 0.95, 0.0, 0.08), true, true)
				s.rod(Vector3(x, 1.62, -0.75), Vector3(x, 1.7, -0.75), 0.03, K.OLD_WOOD, 12)
				s.ball(Vector3(x, 1.76, -0.75), Vector3(0.075, 0.1, 0.085), K.OLD_WOOD, 18)
			# and what hangs on a rail, by the wall
			s.rod(Vector3(a + 0.55, 1.75, -1.0), Vector3(a + 0.55, 1.75, -deep + 0.5), 0.014, K.BRASS, 6)
		"tea":
			for k in 2:              # the urns
				var x := mid - w * 0.22 + k * w * 0.4
				s.lathe([[0.0, 0.62], [0.03, 0.6], [0.12, 0.52], [0.17, 0.42], [0.17, 0.1], [0.12, 0.05], [0.14, 0.0]], Vector3(x, 0.99, -deep + 0.62), [K.BRASS, K.STEEL][k], 14)
				s.rod(Vector3(x, 1.11, -deep + 0.79), Vector3(x, 1.11, -deep + 0.91), 0.014, K.STEEL, 6)
			s.box(Vector3(w - 0.6, 0.88, 0.44), Vector3(mid, 0.5, -deep + 0.62), K.WOOD)
			s.box(Vector3(w - 0.5, 0.05, 0.5), Vector3(mid, 0.965, -deep + 0.62), K.STEEL)
			for k in int(w / 0.55):  # cups on the counter to the street
				var x := a + 0.4 + k * 0.55 + rng.randf_range(-0.1, 0.1)
				if x < b - 1.5:
					s.lathe(CUP, Vector3(x, 1.06, 0.04), K.PAPER if k % 2 else p("6a8a9a", 0.4), 18)
		"greens":
			for k in 5:              # strings of roots and pods over the counter
				var x := lerpf(a + 0.5, b - 0.5, k / 4.0)
				s.rod(Vector3(x, high, -1.5), Vector3(x, 1.95, -1.5), 0.005, K.OLD_WOOD, 4)
				for q in 5:
					s.ball(Vector3(x + 0.028 * (1 if q % 2 else -1), 2.42 - q * 0.1, -1.5), Vector3(0.045, 0.055, 0.045), p([Color("a5532c"), Color("8f9a44"), Color("c9a85a")][k % 3], 0.6, 0, 0.04), 10)
			for k in 3:              # what grows best, in water, under its own lamp
				var x := lerpf(a + 0.7, b - 0.7, k / 2.0)
				s.box(Vector3(0.56, 0.035, 0.11), Vector3(x, 1.885, -deep + 0.3), K.BLACK)
				s.rod(Vector3(x - 0.25, 1.852, -deep + 0.3), Vector3(x + 0.25, 1.852, -deep + 0.3), 0.012, p("d8a8ff", 0.4, 0, 1.4), 8)
		"pawn":
			for k in 4:              # a grille over the counter, and an old suit on the wall
				s.rod(Vector3(mid - 0.9 + k * 0.6, 0.99, -deep + 1.42), Vector3(mid - 0.9 + k * 0.6, high, -deep + 1.42), 0.012, K.IRON, 5)
			s.rod(Vector3(mid - 1.0, 1.62, -deep + 1.42), Vector3(mid + 1.0, 1.62, -deep + 1.42), 0.012, K.IRON, 5)
		"canteen":
			var y := 0.06
			s.box(Vector3(w - 0.6, 0.92, 0.5), Vector3(mid, 0.5, -deep + 1.3), K.WOOD)
			s.box(Vector3(w - 0.5, 0.05, 0.62), Vector3(mid, 0.98, -deep + 1.3), K.STEEL)
			for k in 3:
				s.lathe([[0.0, 0.3], [0.03, 0.3], [0.03, 0.27], [0.2, 0.25], [0.22, 0.22], [0.2, 0.0]], Vector3(mid - 1.5 + k * 0.62, 1.005, -deep + 1.28), K.STEEL, 12)
			for t: Vector3 in tables(a, b):
				table(s, t + Vector3(0, y, 0), rng)


## Cloth wound on a stick, its last turn not quite lying down.
static func _bolt(s: VetPortPile, at: Vector3, r: float, c: Array) -> void:
	s.rod(at + Vector3(0, 0, 0.15), at - Vector3(0, 0, 0.15), r, c, 22)
	s.rod(at + Vector3(0, 0, 0.156), at - Vector3(0, 0, 0.156), 0.016, VetPortKit.OLD_WOOD, 10)
	s.box(Vector3(0.05, 0.004, 0.296), at + Vector3(0.022, r + 0.0005, 0), c, Vector3(0, 0, -7), 0.0)


## A dress on a stand, from its collar down: rings for a loft.
static func _dress(at: Vector3) -> Array:
	var out := []
	for e in [[1.665, 0.042, 0.042, 0.0], [1.61, 0.05, 0.05, 0.0], [1.565, 0.085, 0.068, 0.0], [1.525, 0.155, 0.088, 0.0], [1.47, 0.198, 0.102, 0.0], [1.4, 0.204, 0.116, 0.0], [1.32, 0.196, 0.126, 0.0], [1.23, 0.172, 0.114, 0.0], [1.14, 0.148, 0.1, 0.0], [1.08, 0.15, 0.106, 0.0], [1.0, 0.18, 0.136, 0.0], [0.9, 0.212, 0.17, 0.004], [0.75, 0.25, 0.21, 0.01], [0.55, 0.29, 0.25, 0.017], [0.36, 0.325, 0.285, 0.024]]:
		var ring := []
		for j in 40:
			var g := TAU * j / 40.0
			var fold: float = 1.0 + e[3] / 0.3 * (cos(g * 8.0) + 0.4 * cos(g * 5.0 + 1.0))
			ring.append(at + Vector3(sin(g) * float(e[1]) * fold, e[0], cos(g) * float(e[2]) * fold))
		out.append(ring)
	return out


## Where the canteen's tables stand (in the front's space).
static func tables(a: float, b: float) -> Array:
	return [Vector3(lerpf(a, b, 0.2), 0, -0.95), Vector3(lerpf(a, b, 0.8), 0, -0.95)]


## A round table with what they had on it, and two stools (0.45 high, 0.62 from
## its middle, on x).
static func table(s: VetPortPile, at: Vector3, rng: RandomNumberGenerator, stools := true) -> void:
	var K := VetPortKit
	s.lathe([[0.0, 0.74], [0.36, 0.74], [0.38, 0.72], [0.36, 0.7], [0.04, 0.69], [0.04, 0.05], [0.24, 0.02], [0.25, 0.0]], at, K.OLD_WOOD, 26)
	for k in 3:
		var a := TAU * k / 3.0 + 0.4
		s.lathe(CUP, at + Vector3(sin(a) * 0.2, 0.741, cos(a) * 0.2), K.PAPER, 12)
	s.lathe([[0.0, 0.011], [0.066, 0.013], [0.097, 0.03], [0.102, 0.03], [0.072, 0.004], [0.06, 0.0]], at + Vector3(0.06, 0.741, -0.02), p("6a8a9a", 0.4), 22)
	# (and a small lamp: its foot, its glass, brightest in the middle, its lid)
	var l := at + Vector3(-0.085, 0.741, 0.045)
	s.lathe([[0.02, 0.022], [0.034, 0.012], [0.036, 0.0]], l, K.BRASS, 14)
	for q: Array in [[0.024, 0.02, 0.029, 0.042, 0.4], [0.029, 0.042, 0.027, 0.07, 0.85], [0.027, 0.07, 0.016, 0.092, 0.4]]:
		s.lathe([[q[2], q[3]], [q[0], q[1]]], l, p("ffb870", 0.5, 0.0, q[4]), 14)
	s.lathe([[0.0, 0.112], [0.006, 0.11], [0.008, 0.1], [0.02, 0.094], [0.02, 0.09]], l, K.BRASS, 14)
	if stools:
		for e in [-1.0, 1.0]:
			stool(s, at + Vector3(e * 0.62, 0, 0))


static func stool(s: VetPortPile, at: Vector3) -> void:
	s.lathe([[0.0, 0.45], [0.17, 0.45], [0.18, 0.42], [0.16, 0.4], [0.03, 0.39], [0.03, 0.05], [0.16, 0.02], [0.17, 0.0]], at, VetPortKit.IRON, 20)


# ================================================================ in the window, and before the shop

## A step inside the window with the best of it on show.
static func window(pl: VetPortKit.Plot, room: String, x0: float, x1: float, rng: RandomNumberGenerator) -> void:
	var what: String = SELLS.get(room, "")
	if what == "" or room == "canteen":
		return
	var s: VetPortPile = pl.inside
	var w := x1 - x0
	var mid := (x0 + x1) / 2.0
	var cloth := p({"crystal": "26304a", "cloth": "5a4a40", "green": "3c5a3a", "lamp": "4a3a34"}.get(what, "4a4038"), 0.95)
	s.box(Vector3(w - 0.06, 0.4, 0.42), Vector3(mid, 0.3, -0.42), VetPortKit.OLD_WOOD, Vector3.ZERO, 0.0)
	s.box(Vector3(w - 0.02, 0.03, 0.46), Vector3(mid, 0.515, -0.42), cloth, Vector3.ZERO, 0.0)
	s.box(Vector3(w - 0.4, 0.16, 0.2), Vector3(mid, 0.61, -0.52), cloth, Vector3.ZERO, 0.0)
	var x := x0 + 0.24
	var k := 0
	while x < x1 - 0.2:
		if k % 2 == 0:
			if x > x0 + 0.34 and x < x1 - 0.34:
				item(s, what, Vector3(x, 0.69, -0.52), rng)
		else:
			item(s, what, Vector3(x, 0.53, -0.32), rng)
		x += 0.25
		k += 1


## A low stand before a house: two steps of crates with a price on each. xf: the
## middle of its back, on the ground, looking to the street. 0.6 deep.
static func stand(t: VetPortTown, s: VetPortPile, xf: Transform3D, w: float, what: String, rng: RandomNumberGenerator) -> void:
	var K := VetPortKit
	var was := s.push(xf)
	for e in [-1.0, 1.0]:
		s.box(Vector3(0.05, 0.72, 0.05), Vector3(e * (w / 2.0 - 0.05), 0.36, 0.06), K.OLD_WOOD)
		s.box(Vector3(0.05, 0.5, 0.05), Vector3(e * (w / 2.0 - 0.05), 0.25, 0.54), K.OLD_WOOD)
	s.box(Vector3(w, 0.03, 0.3), Vector3(0, 0.73, 0.16), K.WOOD, Vector3.ZERO, 0.0)
	s.box(Vector3(w, 0.03, 0.3), Vector3(0, 0.5, 0.45), K.WOOD, Vector3.ZERO, 0.0)
	s.box(Vector3(w - 0.12, 0.2, 0.02), Vector3(0, 0.38, 0.59), K.OLD_WOOD, Vector3.ZERO, 0.0)
	var n := int((w - 0.06) / 0.32)
	for k in n:
		var x := (k - (n - 1) / 2.0) * 0.32
		item(s, what, Vector3(x, 0.745, 0.16), rng)
		item(s, what, Vector3(x, 0.515, 0.45), rng)
		if k % 2 == 0:
			s.box(Vector3(0.12, 0.08, 0.006), Vector3(x + 0.1, 0.45, 0.606), K.PAPER, Vector3.ZERO, 0.0)
	s.pop(was)
	t.solids.append([xf * Vector3(0, 0.5, 0.3), Vector3(w, 2, 0.62), rad_to_deg(xf.basis.get_euler().y)])


## A stall of the market: a table two metres long with its goods, four poles, a
## striped roof that falls to the front, a lamp under it. Who sells stands
## behind it (z about -0.95), who buys before it (0.95).
static func stall(t: VetPortTown, pl: VetPortKit.Plot, at: Vector3, yaw: float, what: String, one: Array, lamp := Color("ffbd78")) -> void:
	var K := VetPortKit
	var s := pl.solid
	var rng := t.rng
	var xf := VetPortKit.put(at, yaw)
	var was := pl.push(xf)
	var g: VetPortPile = pl.inside
	for ex in [-1.0, 1.0]:
		s.rod(Vector3(ex * 1.12, 0, 0.5), Vector3(ex * 1.12, 2.05, 0.5), 0.024, K.DARK, 6)
		s.rod(Vector3(ex * 1.12, 0, -0.62), Vector3(ex * 1.12, 2.42, -0.62), 0.024, K.DARK, 6)
		s.rod(Vector3(ex * 1.12, 2.42, -0.62), Vector3(ex * 1.12, 2.0, 0.72), 0.018, K.DARK, 5)
		s.box(Vector3(0.06, 0.76, 0.7), Vector3(ex * 0.98, 0.38, 0.0), K.OLD_WOOD)
	s.box(Vector3(2.12, 0.05, 0.9), Vector3(0, 0.785, 0), K.WOOD)
	# the cloth that hangs down before it
	var c2 := K.CLOTH_CREAM
	for k in 7:
		s.box(Vector3(0.3, 0.62, 0.012), Vector3(-0.906 + k * 0.302, 0.47, 0.462), one if k % 2 == 0 else c2, Vector3(1.5 * (k % 3 - 1), 0, 0), 0.0)
	# the roof
	for k in 7:
		var x0 := -1.2 + k * 2.4 / 7.0
		var x1 := x0 + 2.4 / 7.0
		var rows := []
		for q in 5:
			var u := q / 4.0
			rows.append(PackedVector3Array([Vector3(x0, 2.45 - 0.44 * u - 0.05 * sin(PI * u), -0.7 + 1.46 * u), Vector3(x1, 2.45 - 0.44 * u - 0.05 * sin(PI * u), -0.7 + 1.46 * u)]))
		rows.append(PackedVector3Array([Vector3(x0, 1.86, 0.775), Vector3(x1, 1.86, 0.775)]))
		s.loft(rows, one if k % 2 == 0 else c2, false, true)
	# the goods, two rows of them, the back one higher
	g.box(Vector3(2.0, 0.12, 0.34), Vector3(0, 0.87, -0.2), K.OLD_WOOD, Vector3.ZERO, 0.0)
	for k in 6:
		item(g, what, Vector3(-0.8 + k * 0.32, 0.93, -0.2), rng)
		item(g, what, Vector3(-0.8 + k * 0.32, 0.812, 0.18), rng)
	# under it, behind the cloth: boxes; and the lamp
	K.crate(g, K.put(Vector3(-0.5, 0, -0.15), 6.0), Vector3(0.6, 0.42, 0.42), K.WOOD)
	K.crate(g, K.put(Vector3(0.35, 0, -0.1), -8.0), Vector3(0.7, 0.36, 0.44))
	s.rod(Vector3(0, 2.255, -0.2), Vector3(0, 2.02, -0.2), 0.006, K.BLACK, 4)
	s.lathe([[0.02, 0.1], [0.11, 0.0], [0.0, 0.01]], Vector3(0, 1.94, -0.2), K.IRON, 8)
	s.ball(Vector3(0, 1.92, -0.2), Vector3.ONE * 0.045, p(lamp, 0.4, 0, 2.4), 7)
	pl.pop(was)
	t.solids.append([at + Vector3(0, 1, 0), Vector3(2.3, 2, 1.24), yaw])
	if not t.night:
		VetPortKit.light(t.root, xf * Vector3(0, 1.8, 0.1), lamp, 2.0, 4.2, false, 24)
		t.glows.append([xf * Vector3(0, 1.92, -0.2), 0.55, lamp])
		t.shines.append([xf * Vector3(0, 1.3, 0.5), xf.basis.z, 1.0, 0.7, lamp, 0.5])
