class_name VetPortDress
extends RefCounted
## What makes the street of Chaleydonia a street: what is between two houses
## (pipes and meters, not crystal), signs in the town's own letters, stalls on
## the square, a trader on his blanket, crates, drums and vaporators, steam out
## of a grating, beds for the few crystals that are left. For VetPortTown.
##
## Everybody's way stays open: nothing stands nearer to the middle of a
## pavement than 5.2 (the walkers go along 4.3), nor before the places where
## the three of you stand against a wall (vet_port.gd: WALLS).

const PAVE := VetPortTown.PAVE
const FAR := 46.0                # from here on nobody sees a drum


## One of the found things, not drawn from far off, without a shadow of its own
## (the lamps would draw it again).
static func thing(t: VetPortTown, called: String, at: Vector3, yaw := 0.0, k := 1.0, hard := true, sees := FAR) -> Node3D:
	var n := t.thing(called, at, yaw, k, hard)
	for g: GeometryInstance3D in n.find_children("*", "GeometryInstance3D", true, false) + ([n] if n is GeometryInstance3D else []):
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.visibility_range_end = sees
	return n


# ================================================================ between the houses

## The slot between two houses: a wall a step back, pipes down it, a meter. xf:
## the middle of the slot on the line of the fronts, looking to the street.
static func gap(t: VetPortTown, pl: VetPortKit.Plot, xf: Transform3D, w: float, high: float) -> void:
	var K := VetPortKit
	var s := pl.solid
	var was := s.push(xf)
	s.box(Vector3(w + 0.24, high, 0.1), Vector3(0, high / 2.0, -0.62), K.DEEP, Vector3.ZERO, 0.0)
	s.box(Vector3(w + 0.24, 0.12, 0.7), Vector3(0, 0.0, -0.3), K.DEEP, Vector3.ZERO, 0.0)
	var n := clampi(int(w / 0.22), 1, 4)
	for k in n:
		var x := (k - (n - 1) / 2.0) * minf(0.24, w / n)
		var r: float = [0.055, 0.035, 0.07, 0.03][k % 4]
		s.rod(Vector3(x, 0.04, -0.47), Vector3(x, high - 0.05, -0.47), r, [K.IRON, K.BRASS, K.STEEL, K.RUBBER][k % 4], 7)
		for y in [0.9, 2.5]:
			s.lathe([[r - 0.004, 0.04], [r + 0.018, 0.04], [r + 0.018, -0.04], [r - 0.004, -0.04]], Vector3(x, y + k * 0.21, -0.47), K.DARK, 7)
	for y in [1.7, 3.4]:
		s.box(Vector3(minf(w, 1.0), 0.05, 0.05), Vector3(0, y, -0.54), K.IRON, Vector3.ZERO, 0.0)
	if w > 0.7:
		s.box(Vector3(0.36, 0.5, 0.18), Vector3(w / 2.0 - 0.24, 1.35, -0.36), K.IRON)
		s.box(Vector3(0.2, 0.12, 0.01), Vector3(w / 2.0 - 0.24, 1.46, -0.262), K.paint("9be0a0", 0.4, 0, 0.8 if not t.night else 0.1), Vector3.ZERO, 0.0)
		K.bin(s, K.put(Vector3(-w / 2.0 + 0.3, 0.05, -0.12), 20.0))
	s.pop(was)
	t.solids.append([xf * Vector3(0, 0.5, -0.3), Vector3(w, 2, 0.75), rad_to_deg(xf.basis.get_euler().y)])


# ================================================================ crystal that has room

## A round bed let into the ground, and one crystal in it, `high` metres. Free
## on all sides: r is a little more than it is wide.
static func bed(t: VetPortTown, pl: VetPortKit.Plot, at: Vector3, high: float, yaw: float) -> void:
	var K := VetPortKit
	var called := "crystal_c" if high > 1.5 else "crystal_b"
	var size := VetProps.size_of(called)
	var k := high / size.y
	var r := maxf(size.x, size.z) * k * 0.5 + 0.12
	pl.solid.lathe([[r - 0.02, 0.05], [r - 0.02, 0.2], [r + 0.14, 0.2], [r + 0.17, 0.16], [r + 0.17, 0.0]], at, K.PALE, 14)
	pl.solid.lathe([[0.0, 0.085], [r, 0.085]], at, K.DEEP, 14)
	t.no_shadow(t.thing(called, at + Vector3(0, 0.06, 0), yaw, k, false))
	t.posts.append([at, r + 0.17])


# ================================================================ the town's letters

## Letters nobody at home can read: strokes on a grid of three by four, always
## the same for the same number. Written along x from the middle, `high` tall,
## on the plane z = 0.
static func letters(s: VetPortPile, xf: Transform3D, many: int, high: float, c: Array, seed_: int, down := false) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var was := s.push(xf)
	var w := high * 0.62
	var step := high * 0.92 if not down else high * 1.32
	for i in many:
		var o := Vector3((i - (many - 1) / 2.0) * step, 0, 0) if not down else Vector3(0, ((many - 1) / 2.0 - i) * step, 0)
		var th := high * 0.13
		var bars: Array = []             # [middle, how wide and high, turn]
		match rng.randi() % 6:
			0: bars = [[Vector3(-w / 2.0, 0, 0), Vector2(th, high), 0.0], [Vector3(0, high / 2.0 - th / 2.0, 0), Vector2(w * 0.8, th), 0.0], [Vector3(w * 0.1, -high * 0.1, 0), Vector2(w * 0.5, th), 0.0]]
			1: bars = [[Vector3(0, high / 2.0 - th / 2.0, 0), Vector2(w, th), 0.0], [Vector3(0, -high * 0.08, 0), Vector2(th, high * 0.85), -24.0]]
			2: bars = [[Vector3(-w * 0.3, 0, 0), Vector2(th, high * 0.95), 14.0], [Vector3(w * 0.3, 0, 0), Vector2(th, high * 0.95), -14.0], [Vector3(0, -high / 2.0 + th / 2.0, 0), Vector2(w * 0.5, th), 0.0]]
			3: bars = [[Vector3(w / 2.0, 0, 0), Vector2(th, high), 0.0], [Vector3(-w * 0.05, high * 0.2, 0), Vector2(w * 0.7, th), 0.0], [Vector3(-w * 0.05, -high * 0.24, 0), Vector2(w * 0.7, th), 0.0]]
			4: bars = [[Vector3(0, high / 2.0 - th / 2.0, 0), Vector2(w, th), 0.0], [Vector3(0, -high / 2.0 + th / 2.0, 0), Vector2(w, th), 0.0], [Vector3(-w * 0.12, 0, 0), Vector2(th, high * 0.62), 0.0]]
			_: bars = [[Vector3(-w * 0.36, high * 0.14, 0), Vector2(th, high * 0.7), 0.0], [Vector3(w * 0.3, -high * 0.12, 0), Vector2(th, high * 0.75), 0.0], [Vector3(0, -high * 0.05, 0), Vector2(w * 0.55, th), 0.0]]
		for b: Array in bars:
			# (flat strokes: a face to the front is all one sees of them)
			var h: Vector2 = (b[1] as Vector2) / 2.0
			var turn := Basis(Vector3.BACK, deg_to_rad(b[2]))
			var m := o + (b[0] as Vector3)
			s.quad(m + turn * Vector3(-h.x, -h.y, 0), m + turn * Vector3(h.x, -h.y, 0), m + turn * Vector3(h.x, h.y, 0), m + turn * Vector3(-h.x, h.y, 0), c)
	s.pop(was)


## A sign that stands out from a house over the pavement, its letters one under
## the other, lit from within. xf: on the wall, at its middle, looking out.
static func blade(t: VetPortTown, pl: VetPortKit.Plot, xf: Transform3D, many: int, col: Color, seed_: int) -> void:
	var K := VetPortKit
	var s := pl.solid
	var high := many * 0.42 + 0.2
	var was := s.push(xf)
	s.box(Vector3(0.11, high, 0.5), Vector3(0, 0, 0.62), K.DARK)
	s.box(Vector3(0.07, high - 0.26, 0.05), Vector3.ZERO, K.IRON, Vector3.ZERO, 0.0)
	for e in [-1.0, 1.0]:
		s.rod(Vector3(0, e * (high / 2.0 - 0.18), 0), Vector3(0, e * (high / 2.0 - 0.18), 0.38), 0.022, K.IRON, 6)
		s.box(Vector3(0.02, high - 0.08, 0.42), Vector3(e * 0.056, 0, 0.62), K.paint(col.darkened(0.72), 0.5, 0.0, 0.5 if not t.night else 0.03), Vector3.ZERO, 0.0)
		letters(s, Transform3D(Basis(Vector3.UP, e * PI / 2.0), Vector3(e * 0.074, 0, 0.62)), many, 0.3, K.paint(col, 0.4, 0.0, 1.9 if not t.night else 0.05), seed_, true)
	s.pop(was)
	if not t.night:
		t.glows.append([xf * Vector3(0, 0, 0.62), 0.9, col * 0.55])


# ================================================================ the street

static func street(t: VetPortTown, lots: Array, until: float) -> void:
	var K := VetPortKit
	# between the houses
	for side: float in [-1.0, 1.0]:
		var ends: Array = []
		for l: Array in lots:
			if float(l[0]) == side and float(l[1]) > until:
				var w := 0.0
				for b in l[2]:
					w += float(b[1])
				ends.append([float(l[1]) + w / 2.0, float(l[1]) - w / 2.0])
		ends.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
		for i in ends.size() - 1:
			var z0: float = ends[i][1]
			var z1: float = ends[i + 1][0]
			if z0 - z1 > 0.12 and z0 - z1 < 1.6:
				gap(t, t._plot("Gap", Vector3(side * 6.0, 1, (z0 + z1) / 2.0)), K.put(Vector3(side * VetPortTown.FRONT, PAVE, (z0 + z1) / 2.0), -side * 90.0), z0 - z1, 4.1)
	if t.night or until > -100.0:
		return
	var on := func(side: float, z: float, out := 0.0) -> Transform3D: return K.put(Vector3(side * (VetPortTown.FRONT - out), PAVE, z), -side * 90.0)
	# the town's own letters, beside ours and on signs over the pavement
	var warm := K.paint("ffb468", 0.4, 0.0, 1.2)
	var cold := K.paint("9fdcff", 0.4, 0.0, 1.1)
	var a := t._plot("Signs 1", Vector3(0, 3, -58))
	var b := t._plot("Signs 2", Vector3(0, 3, -86))
	for e in [[a, -1.0, -47.5, 4, warm], [a, 1.0, -47.2, 4, warm], [a, 1.0, -64.4, 4, cold], [a, -1.0, -76.4, 4, cold], [a, 1.0, -74.6, 4, warm], [b, 1.0, -79.9, 5, warm], [b, -1.0, -97.0, 6, warm], [b, -1.0, -90.4, 6, warm], [b, 1.0, -98.3, 3, cold]]:
		letters((e[0] as VetPortKit.Plot).inside, (on.call(e[1], e[2]) as Transform3D) * Transform3D(Basis.IDENTITY, Vector3(0, 3.21, 0.142)), e[3], 0.2, e[4], int(float(e[2]) * -7.0))
	for e in [[a, -1.0, -53.5, 3, "ff8a4a"], [a, 1.0, -65.2, 3, "58c8ff"], [a, -1.0, -77.2, 3, "7ae0ff"], [b, 1.0, -87.6, 3, "9be06a"], [b, -1.0, -98.5, 4, "ff6a50"], [b, 1.0, -90.4, 3, "d890ff"]]:
		blade(t, e[0], (on.call(e[1], e[2]) as Transform3D) * Transform3D(Basis.IDENTITY, Vector3(0, 3.75, 0.1)), e[3], Color(e[4]), int(float(e[2]) * -3.0))
	# pictures nobody has taken down
	for e in [[b, 1.0, -95.6, "6a3a34", "e0d0a8"], [a, 1.0, -57.4, "4a5a48", "d8c890"], [a, -1.0, -57.8, "5a4a62", "c8b8d8"]]:
		var x := (on.call(e[1], e[2]) as Transform3D) * Transform3D(Basis.IDENTITY, Vector3(0, 1.72, 0.0))
		K.poster(e[0], x, 0.62, 0.9, "", Color(e[3]), Color(e[4]))
		letters((e[0] as VetPortKit.Plot).inside, x * Transform3D(Basis.IDENTITY, Vector3(0, -0.3, 0.014)), 4, 0.11, K.paint(e[4], 0.9), int(float(e[2]) * -11.0))
		var was_ := (e[0] as VetPortKit.Plot).inside.push(x)
		(e[0] as VetPortKit.Plot).inside.box(Vector3(0.34, 0.34, 0.008), Vector3(0, 0.12, 0.012), K.paint(Color(e[4]).darkened(0.25), 0.9), Vector3(0, 0, 45.0), 0.0)
		(e[0] as VetPortKit.Plot).inside.pop(was_)
	# goods before the shops
	VetPortShops.stand(t, b.inside, on.call(1.0, -84.4, 0.2), 1.6, "green", t.rng)
	VetPortShops.stand(t, a.inside, on.call(-1.0, -74.5, 0.2), 1.0, "crystal", t.rng)
	VetPortShops.stand(t, a.inside, on.call(1.0, -50.9, 0.2), 1.2, "lamp", t.rng)
	VetPortShops.stand(t, b.inside, on.call(1.0, -100.45, 0.2), 1.0, "cloth", t.rng)
	# a trader on the pavement before the house that's to let: a blanket, a box to sit on
	var was := b.inside.push(K.put(Vector3(-5.2, PAVE, -84.95), 90.0))
	b.inside.box(Vector3(1.5, 0.012, 0.64), Vector3(0.0, 0.008, 0.0), K.paint("7a3a30", 0.95), Vector3.ZERO, 0.0)
	b.inside.box(Vector3(1.3, 0.006, 0.46), Vector3(0.0, 0.02, 0.0), K.paint("9a8a5a", 0.95), Vector3.ZERO, 0.0)
	for k in 8:
		VetPortShops.item(b.inside, ["pawn", "part", "droid", "tea"][k % 4], Vector3(-0.6 + (k % 4) * 0.34, 0.024, 0.15 if k < 4 else -0.15), t.rng)
	b.inside.pop(was)
	K.crate(b.inside, K.put(Vector3(-5.42, PAVE, -86.1), 62.0), Vector3(0.42, 0.38, 0.4), K.WOOD)
	t.solids.append([Vector3(-5.2, 1, -84.95), Vector3(0.66, 2, 1.5), 0.0])
	# drums, crates, what is waiting to be fetched
	for e in [["barrel_rust", -5.42, -47.15, 20.0, 1.0], ["barrel_grey", -5.4, -47.9, 75.0, 1.0], ["crate_orange", -5.4, -48.95, 88.0, 1.0], ["cooler", 5.4, -91.35, -90.0, 1.0], ["barrel_grey", -5.42, -98.5, 10.0, 1.0], ["crate_orange", 5.4, -56.75, 84.0, 0.8],
			["gas_bottle", 5.5, -78.75, 0.0, 1.0], ["crate_plastic", 5.52, -92.4, 80.0, 1.0], ["boxes_card", 5.42, -95.9, -90.0, 0.9]]:
		thing(t, e[0], Vector3(e[1], PAVE, e[2]), e[3], e[4])
	# vaporators on the roofs that have no house over them
	thing(t, "vaporator", Vector3(-8.6, 4.14, -62.6), 30.0, 1.0, false, 110.0)
	thing(t, "vaporator", Vector3(9.4, 4.14, -59.4), 200.0, 1.0, false, 110.0)
	# steam from the drains
	for at: Vector3 in [Vector3(-3.0, 0.03, -56.0), Vector3(3.0, 0.03, -73.6), Vector3(-3.0, 0.03, -95.6)]:
		steam(t.root, at)
	# more lines over the street, and what they are tied to
	for e in [[-50.8, 5.0, 5.7], [-70.8, 5.5, 5.1], [-86.6, 5.3, 6.0], [-94.8, 5.9, 5.2]]:
		var pl: VetPortKit.Plot = a if float(e[0]) > -72.0 else b
		var x0 := Vector3(-VetPortTown.FRONT + 0.1, e[1], float(e[0]) - 0.5)
		var x1 := Vector3(VetPortTown.FRONT - 0.1, e[2], float(e[0]) + 0.8)
		for k in 3:
			pl.solid.cable([x0 + Vector3(0, k * 0.1, k * 0.12), x1 + Vector3(0, k * 0.13, -k * 0.1)], 0.014 + 0.004 * k, K.BLACK, 0.3 + 0.16 * k, 4)
		for q: Vector3 in [x0, x1]:
			pl.solid.box(Vector3(0.5, 0.5, 0.4), q + Vector3(signf(q.x) * 0.26, 0.12, 0), K.IRON)
			for z in [-0.12, 0.12]:
				pl.solid.rod(Vector3(q.x + signf(q.x) * 0.1, 4.2, q.z + z), Vector3(q.x + signf(q.x) * 0.1, q.y, q.z + z), 0.03, K.IRON, 6)


## Warm air out of a drain: thin, slow, gone at head height.
static func steam(up: Node3D, at: Vector3, k := 1.0) -> void:
	var p := GPUParticles3D.new()
	p.name = "Steam"
	p.amount = 12
	p.lifetime = 4.2
	p.preprocess = 4.0
	p.visibility_aabb = AABB(Vector3(-1.5, -0.2, -1.5), Vector3(3, 4, 3))
	p.visibility_range_end = 30.0
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(0.12, 0.01, 0.24)
	m.direction = Vector3.UP
	m.spread = 9.0
	m.initial_velocity_min = 0.32
	m.initial_velocity_max = 0.55
	m.gravity = Vector3(0.05, 0.03, 0.08)
	m.scale_min = 0.6 * k
	m.scale_max = 1.0 * k
	var c := Curve.new()
	c.max_value = 2.0
	c.add_point(Vector2(0, 0.35))
	c.add_point(Vector2(1, 1.7))
	var ct := CurveTexture.new()
	ct.curve = c
	m.scale_curve = ct
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	var g := GradientTexture1D.new()
	g.gradient = fade
	m.color_ramp = g
	p.process_material = m
	var q := QuadMesh.new()
	q.size = Vector2(0.7, 0.7)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = VetKit.puff_tex()
	mat.albedo_color = Color(0.56, 0.68, 0.84, 0.15)
	q.material = mat
	p.draw_pass_1 = q
	up.add_child(p)
	p.position = at


# ================================================================ the square

static func square(t: VetPortTown) -> void:
	if t.night:
		return
	var K := VetPortKit
	VetPortShops.stall(t, t._plot("Stall 1", Vector3(-8.3, 1, -117.3)), Vector3(-8.3, 0, -117.3), 90.0, "lamp", K.paint("9a7a34", 0.95))
	VetPortShops.stall(t, t._plot("Stall 2", Vector3(10.6, 1, -118.9)), Vector3(10.6, 0, -118.9), 4.0, "green", K.paint("2d5570", 0.95))
	# two of the canteen's tables, out of doors
	var c := t._plot("Tables", Vector3(8.7, 1, -125.7))
	for x: float in [6.0, 11.4]:
		VetPortShops.table(c.inside, Vector3(x, 0, -125.55), t.rng)
		t.posts.append([Vector3(x, 0, -125.55), 0.4])
	letters(c.inside, Transform3D(Basis.IDENTITY, Vector3(12.0, 3.09, -126.857)), 5, 0.2, K.paint("ffb468", 0.4, 0, 1.2), 41)
	blade(t, c, Transform3D(Basis.IDENTITY, Vector3(4.1, 3.75, -126.9)), 3, Color("ffb050"), 77)
	thing(t, "vaporator", Vector3(-8.3, 0, -105.9), 15.0, 0.92, true, 90.0)
	thing(t, "vaporator", Vector3(-13.0, 4.02, -108.6), 70.0, 1.0, false, 110.0)
	for e in [["barrel_rust", 14.9, -104.75, 0.0, 1.0], ["crate_orange", -9.2, -124.9, 90.0, 1.0], ["barrel_grey", -9.25, -125.9, 30.0, 1.0]]:
		thing(t, e[0], Vector3(e[1], 0, e[2]), e[3], e[4])
	steam(t.root, Vector3(-1.9, 0.03, -109.4))


# ================================================================ Prism Court

static func court(t: VetPortTown) -> void:
	if t.night:
		return
	var K := VetPortKit
	var mid := VetPortTown.COURT_Z
	var p := t._plot("Court signs", Vector3(24, 3, mid + 6))
	letters(p.inside, K.put(Vector3(24.6, PAVE + 3.21, mid + 7.358), 180.0), 4, 0.2, K.paint("9fdcff", 0.4, 0, 1.1), 19)
	blade(t, p, K.put(Vector3(18.0, PAVE + 3.75, mid + 7.4), 180.0), 3, Color("7ad0ff"), 23)
	for e in [["barrel_grey", 34.6, 6.95, 15.0, 1.0], ["crate_orange", 33.5, 6.95, 4.0, 1.0], ["boxes_card", 44.9, -6.95, 0.0, 1.0], ["barrel_rust", 80.9, -6.9, 40.0, 1.0], ["cooler", 87.4, 6.82, 180.0, 1.0]]:
		thing(t, e[0], Vector3(e[1], PAVE, mid + float(e[2])), e[3], e[4])
	steam(t.root, Vector3(41.5, 0.03, mid + 3.9))
