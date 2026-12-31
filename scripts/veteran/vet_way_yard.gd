class_name VetWayYard
extends RefCounted
## The way into town that isn't the gate: cargo at the foot of the ramp to
## stand behind, two fuel tanks along the fence, the panel that is gone, the
## port's own yard behind it, a lane between the backs of the houses and a
## wall, and the alley from there into the street. For VetPortTown.
##
##   VetWayYard.cargo(town)      what stands on the pad in the evening
##   VetWayYard.yard(town)       everything behind the fence (day and night)
##   VetWayYard.HIDES            where a man stands and nobody sees him, in the order you come to them

const PAD_MID := Vector3(-14, 0, -27)

## [name, place, the way he faces (degrees)]
const HIDES := [["peek", Vector3(0.35, 0, -18.9), 180.0], ["corner", Vector3(-7.0, 0, -18.35), -120.0], ["tank1", Vector3(-17.35, 0, -23.2), 178.0], ["tank2", Vector3(-17.3, 0, -29.3), 178.0],
	["drums", Vector3(-17.75, 0, -40.35), 120.0], ["hut", Vector3(-15.0, 0, -42.4), 172.0], ["lane", Vector3(-14.55, 0, -49.0), 176.0]]


static func cargo(t: VetPortTown) -> void:
	# two containers and a third on top, right across what you see from the ramp
	var a := t._plot("Cargo 2", Vector3(-4.9, 0, -20.3))
	var b := t._plot("Cargo 3", Vector3(5.0, 0, -20.2))
	for e in [[a, Vector3(-4.9, 0, -20.3), "7a4a3a", 88.0], [b, Vector3(5.05, 0, -20.2), "5d7a88", 91.5], [b, Vector3(5.5, 2.52, -20.3), "6e6a4a", 86.0]]:
		VetPortTown._container((e[0] as VetPortKit.Plot).solid, VetPortKit.put(e[1], e[3]), Color(e[2]))
		if (e[1] as Vector3).y < 1.0:
			t._stands((e[1] as Vector3) + Vector3(0, 1.26, 0), Vector3(2.5, 2.52, 6.2), e[3])
	t.blinds.add(Vector3(5.5, 3.8, -20.3), Vector3(2.5, 2.5, 6.2), 86.0)
	# what they're called, and a work lamp left burning on an arm: you see where you are
	VetPortKit.poster(a, VetPortKit.put(Vector3(-6.1, 1.62, -19.03), -2.0), 0.001, 0.001, "CPA 4417", Color("7a4a3a"), Color("b8b0a0"), 0.0062)
	VetPortKit.poster(b, VetPortKit.put(Vector3(6.35, 1.62, -18.92), 1.5), 0.001, 0.001, "PORT 09", Color("5d7a88"), Color("c4c8c4"), 0.0062)
	for e in [[a, Vector3(-3.3, 2.52, -19.3), "ffc48a"], [b, Vector3(4.0, 5.04, -19.25), "a8c8ff"]]:
		var g: VetPortPile = (e[0] as VetPortKit.Plot).solid
		var q: Vector3 = e[1]
		g.box(Vector3(0.24, 0.08, 0.3), q + Vector3(0, 0.04, 0), VetPortKit.IRON)
		g.rod(q + Vector3(0, 0.06, 0), q + Vector3(0, 0.62, 0.34), 0.022, VetPortKit.STEEL, 6)
		g.box(Vector3(0.44, 0.16, 0.2), q + Vector3(0, 0.62, 0.44), VetPortKit.DARK)
		g.box(Vector3(0.38, 0.02, 0.15), q + Vector3(0, 0.535, 0.45), VetPortKit.paint(e[2], 0.4, 0, 3.2))
	VetPortKit.light(t.root, Vector3(-3.3, 2.75, -18.0), Color("ffb878"), 1.7, 6.5, false, 34)
	VetPortKit.light(t.root, Vector3(4.0, 4.9, -17.4), Color("9cc0ff"), 1.1, 7.5, false, 34)
	# and boxes between them, breast high: you look over them at the gate
	for e in [[Vector3(-1.05, 0, -20.75), Vector3(1.3, 1.02, 0.95), 4.0], [Vector3(0.25, 0, -20.7), Vector3(1.15, 1.1, 0.9), -5.0], [Vector3(1.4, 0, -20.8), Vector3(1.05, 0.95, 1.0), 9.0], [Vector3(1.45, 0.95, -20.8), Vector3(0.8, 0.5, 0.6), -14.0], [Vector3(-1.2, 1.02, -20.8), Vector3(0.7, 0.62, 0.6), 21.0]]:
		VetPortKit.crate(a.solid, VetPortKit.put(e[0], e[2]), e[1])
	t._stands(Vector3(0.1, 0.52, -20.75), Vector3(3.9, 1.04, 1.1))
	t.blinds.add(Vector3(-1.2, 1.3, -20.8), Vector3(0.72, 0.62, 0.62), 21.0)
	t.blinds.add(Vector3(1.45, 1.2, -20.8), Vector3(0.82, 0.5, 0.62), -14.0)
	# a lifter somebody left standing, its forks under nothing
	var l := t._plot("Lifter", Vector3(9.6, 0, -17.2))
	_lifter(l.solid, VetPortKit.put(Vector3(10.0, 0, -17.4), 24.0))
	t._stands(Vector3(10.0, 0.7, -17.4), Vector3(1.1, 1.4, 2.0), 24.0)
	# the tanks by the fence, a pump and its hoses between them
	var k := t._plot("Tanks", Vector3(-15.2, 0, -26.5))
	t._tank(k, VetPortKit.put(Vector3(-15.6, 0, -23.5), 180.0), "FUEL 2")
	t._tank(k, VetPortKit.put(Vector3(-15.0, 0, -29.6), 176.0), "FUEL 3")
	var s := k.solid
	s.box(Vector3(0.8, 0.7, 0.6), Vector3(-14.9, 0.35, -26.55), VetPortKit.paint("5d6a50", 0.5, 0.3))
	s.lathe([[0.0, 0.5], [0.16, 0.5], [0.2, 0.42], [0.2, 0.06], [0.16, 0.0]], Vector3(-14.9, 0.66, -26.55), VetPortKit.IRON, 12)
	s.cable([Vector3(-14.95, 0.94, -26.42), Vector3(-15.2, 1.04, -26.1), Vector3(-15.48, 1.0, -25.8), Vector3(-15.6, 1.06, -25.5)], 0.05, VetPortKit.RUBBER, 0.0, 7)
	s.cable([Vector3(-14.6, 0.5, -26.7), Vector3(-14.0, 0.06, -27.2), Vector3(-13.1, 0.05, -28.6), Vector3(-13.2, 0.05, -30.2), Vector3(-13.42, 0.2, -30.8), Vector3(-13.85, 0.4, -30.95)], 0.05, VetPortKit.RUBBER, 0.0, 7)
	t._stands(Vector3(-14.9, 0.6, -26.55), Vector3(0.9, 1.2, 0.7))
	# boxes at the end of the row: the last thing before the fence
	var c := t._plot("Row end", Vector3(-14, 0, -35))
	for e in [[Vector3(-14.0, 0, -35.2), Vector3(1.4, 1.15, 1.1), 6.0], [Vector3(-14.1, 1.15, -35.2), Vector3(1.2, 0.9, 0.95), -9.0], [Vector3(-12.75, 0, -35.35), Vector3(1.0, 0.8, 0.9), 18.0], [Vector3(-14.3, 0, -34.0), Vector3(1.0, 1.0, 0.95), -4.0], [Vector3(-14.25, 1.0, -34.0), Vector3(0.9, 0.85, 0.8), 13.0]]:
		VetPortKit.crate(c.solid, VetPortKit.put(e[0], e[2]), e[1])
	t._stands(Vector3(-14.1, 1.0, -34.75), Vector3(1.45, 2.0, 2.1), 2.0)
	t._stands(Vector3(-12.75, 0.4, -35.35), Vector3(1.0, 0.8, 0.9), 18.0)
	# what the old boxes and the gate's islands hide, which stand there day and night
	for e in [[Vector3(-16.1, 2.4, -8.6), Vector3(2.7, 4.8, 6.4), 0.0], [Vector3(-15.9, 1.26, -16.2), Vector3(2.5, 2.52, 6.2), 4.0], [Vector3(-13.5, 0.7, -24.4), Vector3(1.2, 1.4, 0.9), 8.0], [Vector3(-13.2, 0.55, -26.0), Vector3(1.4, 1.1, 0.9), 3.0],
			[Vector3(5.5, 0.6, -38.0), Vector3(2.0, 1.2, 2.0), 0.0], [Vector3(-7.9, 1.6, -42.0), Vector3(2.4, 3.2, 8.6), 0.0], [Vector3(7.9, 1.6, -42.0), Vector3(2.4, 3.2, 8.6), 0.0]]:
		t.blinds.add(e[0], e[1], e[2])


static func yard(t: VetPortTown) -> void:
	var y1 := -46.4
	var lx0: float = VetPortTown.LANE_X[0]
	var lx1: float = VetPortTown.LANE_X[1]
	var az0: float = VetPortTown.ALLEY_Z[0]
	var az1: float = VetPortTown.ALLEY_Z[1]
	var g := t._plot("Yard", Vector3(-14.2, 0, -42.2))
	var s := g.solid
	VetPortKit.slab(g.ground, -19.4, -9.0, y1, VetPortTown.GATE_Z, 0.0, VetPortKit.floor_paint("4c5a72", 0.5))
	for k in 4:
		s.box(Vector3(10.2, 0.006, 0.04), Vector3(-14.2, 0.001, -39.6 - k * 1.9), VetPortKit.BLACK, Vector3.ZERO, 0.0)
	# the panel that is gone: it leans against what's left of the fence, bent; the wall under it is broken through
	var gx0: float = VetPortTown.GAP_X[0]
	var gx1: float = VetPortTown.GAP_X[1]
	for x in [gx0, gx1]:
		s.box(Vector3(0.14, 2.6, 0.16), Vector3(x, 1.3, VetPortTown.GATE_Z), VetPortKit.DARK, Vector3(0, 0, 4.0 if x == gx0 else -6.0))
	for e in [[-17.12, 0.16, 0.34, 20.0], [-15.86, 0.12, 0.24, -34.0], [-17.0, 0.07, 0.2, 60.0], [-15.72, 0.2, 0.4, 8.0]]:
		s.box(Vector3(float(e[2]), float(e[1]) * 2.0, float(e[2]) * 0.8), Vector3(e[0], e[1], VetPortTown.GATE_Z + (0.3 if float(e[0]) < -16.0 else -0.34)), VetPortKit.STONE, Vector3(6, e[3], 9))
	var was := s.push(Transform3D(Basis.from_euler(Vector3(deg_to_rad(26), 0, deg_to_rad(-3))), Vector3(-14.4, 0.03, VetPortTown.GATE_Z - 0.78)))
	for y in [0.06, 1.7]:
		s.rod(Vector3(-0.85, y, 0), Vector3(0.85, y, 0), 0.022, VetPortKit.DARK, 6)
	for i in 7:
		s.cable([Vector3(-0.8 + i * 0.27, 0.05, 0), Vector3(-0.8 + i * 0.27, 0.9, 0.16 * sin(i * 0.9)), Vector3(-0.8 + i * 0.27, 1.7, 0)], 0.011, VetPortKit.IRON, 0.0, 4)
	s.pop(was)
	# walls: the west side, the piece left of the lane, the houses' backs on the right
	_wall(t, s, Vector3(-19.35, 0, y1), Vector3(-19.35, 0, VetPortTown.GATE_Z), 3.4)
	_wall(t, s, Vector3(-19.35, 0, y1 - 0.15), Vector3(lx0 - 0.1, 0, y1 - 0.15), 3.4)
	t._stands(Vector3(-10.0, 2.0, y1 - 0.2), Vector3(6.4, 4.0, 0.5))
	# drums on a pallet, with a sheet over some of them: the first thing on the other side
	for e in [[-18.35, -39.0, 0.0], [-17.72, -38.95, 0.0], [-18.4, -39.62, 0.0], [-17.75, -39.58, 0.0], [-17.1, -39.2, 0.0], [-18.1, -39.25, 0.88], [-17.5, -39.3, 0.88]]:
		_drum(s, Vector3(e[0], 0.12 + float(e[2]), e[1]), VetPortKit.paint(["7a5a2e", "44606e", "6e3c30"][int(absf(float(e[0])) * 10.0) % 3], 0.5, 0.35))
	s.box(Vector3(2.0, 0.12, 1.4), Vector3(-17.75, 0.06, -39.28), VetPortKit.OLD_WOOD)
	t._stands(Vector3(-17.75, 0.95, -39.28), Vector3(1.95, 1.9, 1.35))
	# the junction hut: everything the mast says goes through it, and it hums
	var h := t._plot("Hut", Vector3(-13.4, 1, -42.2))
	var q := h.solid
	q.box(Vector3(1.4, 2.0, 3.2), Vector3(-13.4, 1.1, -42.2), VetPortKit.paint("5c6b74", 0.5, 0.25))
	q.box(Vector3(1.6, 0.14, 3.4), Vector3(-13.4, 0.07, -42.2), VetPortKit.DEEP)
	q.box(Vector3(1.64, 0.1, 3.44), Vector3(-13.4, 2.16, -42.2), VetPortKit.DARK)
	for e in [-1.0, 1.0]:
		for k in 3:
			q.box(Vector3(0.05, 1.5, 0.86), Vector3(-13.4 + e * 0.71, 1.12, -43.2 + k), VetPortKit.DEEP)
			for i in 5:
				q.box(Vector3(0.04, 0.03, 0.6), Vector3(-13.4 + e * 0.745, 1.5 + i * 0.07, -43.2 + k), VetPortKit.IRON, Vector3(0, 0, e * 30.0), 0.0)
	q.box(Vector3(0.03, 0.2, 0.2), Vector3(-12.66, 1.0, -42.2), VetPortKit.HAZARD)
	q.box(Vector3(0.02, 0.06, 0.06), Vector3(-14.13, 1.3, -41.75), VetPortKit.paint("9bffb0", 0.4, 0, 2.0), Vector3.ZERO, 0.0)
	t._stands(Vector3(-13.4, 1.1, -42.2), Vector3(1.6, 2.2, 3.4))
	for k in 6:                       # its cables, up over the wall to the mast's foot
		q.cable([Vector3(-13.0 + k * 0.06, 2.2, -43.2 + k * 0.34), Vector3(-12.2, 3.3 + k * 0.06, -42.9 + k * 0.2), Vector3(-9.1, 3.42 + k * 0.03, -43.2 + k * 0.12), Vector3(-6.5, 3.36 + k * 0.02, -44.1 + k * 0.09), Vector3(-6.0, 1.9, -44.55 + k * 0.08), Vector3(-5.6, 0.62, -44.7 + k * 0.07)], 0.028, [VetPortKit.RUBBER, VetPortKit.BLACK, VetPortKit.BRASS][k % 3], 0.18, 6)
	# along the port wall: pipes, a stack of spare fence, a crate
	for k in 3:
		q.rod(Vector3(-9.26, 0.5 + k * 0.26, -45.9), Vector3(-9.26, 0.5 + k * 0.26, -38.4), 0.07, [VetPortKit.IRON, VetPortKit.STEEL, VetPortKit.RUBBER][k], 8)
	for z in [-39.4, -42.0, -44.6]:
		q.box(Vector3(0.16, 0.76, 0.18), Vector3(-9.16, 0.76, z), VetPortKit.DARK)
	VetPortKit.crate(q, VetPortKit.put(Vector3(-11.7, 0, -45.6), 5.0), Vector3(1.2, 0.9, 0.9))
	VetPortKit.crate(q, VetPortKit.put(Vector3(-11.6, 0.9, -45.6), -11.0), Vector3(0.9, 0.6, 0.7))
	t._stands(Vector3(-11.7, 0.75, -45.6), Vector3(1.25, 1.5, 0.95), 5.0)
	t.crystals(Vector3(-18.2, -0.05, -45.15), 1.7, 30.0)
	t.posts.append([Vector3(-18.2, 0, -45.15), 0.65])
	# the lane: a step up, the wall on one side, back doors on the other
	var n := t._plot("Lane", Vector3(-14.5, 0, -51.6))
	var w := n.solid
	VetPortKit.slab(n.ground, lx0 - 0.2, lx1 + 0.2, az0 - 0.2, -46.0, VetPortTown.PAVE, VetPortKit.floor_paint("44526a", 0.6))
	VetPortKit.slab(n.ground, lx1 + 0.2, -VetPortTown.FRONT - 0.4, az0 - 0.05, az1 + 0.05, VetPortTown.PAVE - 0.003, VetPortKit.floor_paint("48566e", 0.55))
	w.box(Vector3(lx1 - lx0 + 0.3, VetPortTown.PAVE + 0.1, 0.3), Vector3((lx0 + lx1) / 2.0, VetPortTown.PAVE / 2.0 - 0.042, -46.1), VetPortKit.PALE)
	w.box(Vector3(0.3, 0.014, 10.0), Vector3(-14.5, VetPortTown.PAVE + 0.004, -51.4), VetPortKit.BLACK, Vector3.ZERO, 0.0)       # the gutter
	for k in 18:
		w.box(Vector3(0.29, 0.02, 0.05), Vector3(-14.5, VetPortTown.PAVE + 0.008, -46.6 - k * 0.55), VetPortKit.IRON, Vector3.ZERO, 0.0)
	_wall(t, w, Vector3(lx0 - 0.15, 0, az0 - 0.3), Vector3(lx0 - 0.15, 0, y1 - 0.3), 4.2)
	_wall(t, w, Vector3(lx0 - 0.3, 0, az0 - 0.2), Vector3(lx1 + 0.3, 0, az0 - 0.2), 4.2)
	t._stands(Vector3(-9.7, 2.0, (y1 + az1) / 2.0), Vector3(6.9, 4.0, y1 - az1))
	t._stands(Vector3(-9.7, 2.0, az0 - 0.35), Vector3(6.9, 4.0, 0.7))
	var y := VetPortTown.PAVE
	# a back door with a lamp over it, a grating with somebody's steam, meters, a drainpipe
	w.box(Vector3(0.1, 2.3, 1.2), Vector3(lx1 + 0.02, y + 1.15, -50.6), VetPortKit.DARK)
	w.box(Vector3(0.08, 2.1, 1.0), Vector3(lx1 - 0.02, y + 1.05, -50.6), VetPortKit.OLD_WOOD)
	w.box(Vector3(0.05, 0.05, 0.12), Vector3(lx1 - 0.08, y + 1.05, -50.2), VetPortKit.BRASS)
	w.box(Vector3(0.5, 0.14, 1.3), Vector3(lx1 - 0.2, y + 0.07, -50.6), VetPortKit.STONE)
	t.solids.append([Vector3(lx1 - 0.15, 1, -50.6), Vector3(0.6, 2, 1.3), 0.0])
	# (nobody's arm brushes the corner into the alley)
	t.posts.append([Vector3(lx1 + 0.05, 0, az1 + 0.05), 0.2])
	w.box(Vector3(0.22, 0.1, 0.24), Vector3(lx1 - 0.05, y + 2.55, -50.6), VetPortKit.DARK)
	t.lamp_glass(Vector3(0.09, 0.05, 0.16), Vector3(lx1 - 0.09, y + 2.48, -50.6), Color("ffc27a"))
	for k in 4:
		var m := Vector3(lx1 - 0.04, y + 1.45, -52.3 - k * 0.36)
		w.box(Vector3(0.2, 0.42, 0.3), m, VetPortKit.IRON)
		w.box(Vector3(0.02, 0.37, 0.25), m + Vector3(-0.105, 0, 0), VetPortKit.STEEL)       # (its lid, the dial, the latch)
		w.rod(m + Vector3(-0.11, 0.07, 0), m + Vector3(-0.128, 0.07, 0), 0.078, VetPortKit.DARK, 20)
		w.rod(m + Vector3(-0.12, 0.07, 0), m + Vector3(-0.131, 0.07, 0), 0.064, VetPortKit.PALE, 20)
		w.box(Vector3(0.006, 0.055, 0.008), m + Vector3(-0.133, 0.07, 0) + Vector3(0, 0.02, 0).rotated(Vector3.RIGHT, 1.1 - k * 0.8), VetPortKit.DARK, Vector3(rad_to_deg(1.1 - k * 0.8), 0, 0), 0.0)
		w.box(Vector3(0.024, 0.05, 0.03), m + Vector3(-0.115, -0.12, 0.08), VetPortKit.BRASS)
	w.rod(Vector3(lx1 - 0.05, y + 1.22, -52.1), Vector3(lx1 - 0.05, y + 1.22, -53.88), 0.03, VetPortKit.IRON, 8)
	for z in [-48.0, -53.9]:
		w.rod(Vector3(lx1 - 0.01, y, z), Vector3(lx1 - 0.01, 4.1, z), 0.06, VetPortKit.IRON, 8)
	VetPortKit.bin(w, VetPortKit.put(Vector3(lx1 - 0.35, y, -51.75)))
	VetPortKit.bin(w, VetPortKit.put(Vector3(lx0 + 0.4, y, -56.1), 40.0))
	t.posts.append([Vector3(lx1 - 0.35, 0, -51.75), 0.26])
	t.posts.append([Vector3(lx0 + 0.4, 0, -56.1), 0.26])
	VetPortKit.crate(w, VetPortKit.put(Vector3(lx0 + 0.5, y, -52.9), 4.0), Vector3(0.7, 0.55, 0.9), VetPortKit.WOOD)
	VetPortKit.crate(w, VetPortKit.put(Vector3(lx0 + 0.46, y + 0.55, -52.9), -9.0), Vector3(0.6, 0.45, 0.7), VetPortKit.WOOD)
	t.solids.append([Vector3(lx0 + 0.45, 1, -52.9), Vector3(0.8, 2, 0.95), 0.0])
	VetPortKit.washing(w, Vector3(lx0 + 0.05, 3.7, -48.7), Vector3(lx1 - 0.05, 3.85, -49.1), t.rng)
	VetPortKit.washing(w, Vector3(lx1 - 0.05, 3.95, -53.2), Vector3(lx0 + 0.05, 3.7, -53.7), t.rng)
	VetPortKit.washing(w, Vector3(-9.6, 3.9, az1 - 0.02), Vector3(-9.9, 3.8, az0 + 0.02), t.rng)
	w.cable([Vector3(lx0, 3.2, -46.8), Vector3(lx0 + 0.02, 3.0, -50.0), Vector3(lx0 + 0.02, 3.1, -56.6)], 0.03, VetPortKit.RUBBER, 0.1, 5)
	VetPortKit.crate(w, VetPortKit.put(Vector3(lx0 + 0.42, y, -47.6), 88.0), Vector3(0.8, 0.5, 0.5), VetPortKit.WOOD)
	t.solids.append([Vector3(lx0 + 0.42, 1, -47.6), Vector3(0.6, 2, 0.85), 0.0])
	# (what it's called, for whoever delivers)
	VetPortKit.poster(n, VetPortKit.put(Vector3(-17.4, 2.0, y1), 0.0), 0.9, 0.42, "SERVICE LANE", Color("33506a"), Color("dfe8ee"), 0.0021)
	if t.night:
		return
	# lamps: one at the hole in the fence, one over the back door, and the street at the end of the alley
	w.box(Vector3(0.24, 0.1, 0.14), Vector3(-19.1, 2.7, -40.6), VetPortKit.DARK)
	t.lamp_glass(Vector3(0.18, 0.05, 0.09), Vector3(-19.08, 2.63, -40.6), Color("a4dcff"))
	# (weaker, and hardly less far off: the drums stand right under it)
	VetPortKit.beam(t.root, Vector3(-18.9, 2.6, -40.6), Vector3(-16.2, 0, -37.6), VetPortKit.COLD_LIGHT, 2.4, 62, 8.0, false, 34).spot_attenuation = 0.4
	t.glows.append([Vector3(-19.0, 2.6, -40.6), 1.0, Color("bfe8ff")])
	VetPortKit.beam(t.root, Vector3(-9.6, 3.06, -44.6), Vector3(-11.6, 0, -42.4), Color("ffd9a8"), 4.0, 64, 8.5, false, 30)
	s.box(Vector3(0.12, 0.16, 0.32), Vector3(-9.14, 3.09, -44.6), VetPortKit.DARK)
	t.lamp_glass(Vector3(0.05, 0.09, 0.24), Vector3(-9.21, 3.09, -44.6), Color("ffe0b4"), Vector3.LEFT)
	t.glows.append([Vector3(-9.3, 3.09, -44.6), 0.9, Color("ffd8a0")])
	VetPortKit.light(t.root, Vector3(lx1 - 0.4, y + 2.4, -50.6), VetPortKit.WARM_LIGHT, 2.6, 5.5, false, 26)
	t.glows.append([Vector3(lx1 - 0.14, y + 2.48, -50.6), 0.7, VetPortKit.WARM_LIGHT])
	VetPortKit.light(t.root, Vector3(-9.0, 2.6, -55.6), VetPortKit.COLD_LIGHT, 1.5, 5.5, false, 26)
	# (and one on the wall where the lane turns into the alley: that way)
	s.box(Vector3(0.24, 0.1, 0.24), Vector3(lx0 + 0.1, y + 2.5, -55.3), VetPortKit.DARK)
	t.lamp_glass(Vector3(0.09, 0.04, 0.16), Vector3(lx0 + 0.14, y + 2.44, -55.3), Color("ffe0b4"))
	t.glows.append([Vector3(lx0 + 0.2, y + 2.44, -55.3), 0.6, VetPortKit.WARM_LIGHT])
	VetPortKit.light(t.root, Vector3(lx0 + 0.5, y + 2.3, -55.3), VetPortKit.WARM_LIGHT, 2.0, 5.0, false, 26)


## A wall from a to b with a coping, that high.
static func _wall(t: VetPortTown, s: VetPortPile, a: Vector3, b: Vector3, high: float) -> void:
	var l := a.distance_to(b)
	var mid := (a + b) / 2.0
	var yaw := rad_to_deg(-atan2(b.z - a.z, b.x - a.x))
	var was := s.push(VetPortKit.put(mid, yaw))
	s.box(Vector3(l, high, 0.3), Vector3(0, high / 2.0, 0), VetPortKit.STONE, Vector3.ZERO, 0.0)
	s.box(Vector3(l + 0.1, 0.1, 0.42), Vector3(0, high + 0.03, 0), VetPortKit.PALE)
	s.box(Vector3(l + 0.02, 0.4, 0.36), Vector3(0, 0.2, 0), VetPortKit.DEEP, Vector3.ZERO, 0.0)
	for k in maxi(1, roundi(l / 2.6)) + 1:
		s.box(Vector3(0.3, high, 0.4), Vector3(-l / 2.0 + l * k / maxi(1, roundi(l / 2.6)), high / 2.0, 0), VetPortKit.STONE)
	s.pop(was)
	t._stands(mid + Vector3(0, high / 2.0, 0), Vector3(l + 0.2, high, 0.42), yaw)


static func _drum(s: VetPortPile, at: Vector3, p: Array) -> void:
	s.lathe([[0.0, 0.86], [0.27, 0.86], [0.29, 0.88], [0.3, 0.84], [0.29, 0.6], [0.305, 0.58], [0.29, 0.56], [0.29, 0.3], [0.305, 0.28], [0.29, 0.26], [0.3, 0.02], [0.28, 0.0]], at, p, 14)


## A loader with a mast and two forks, two metres long along z (its forks to -z).
static func _lifter(s: VetPortPile, xf: Transform3D) -> void:
	var was := s.push(xf)
	var skin := VetPortKit.paint("9a7a34", 0.5, 0.3)
	s.box(Vector3(1.0, 0.5, 1.3), Vector3(0, 0.45, 0.3), skin)
	s.box(Vector3(0.96, 0.4, 0.5), Vector3(0, 0.85, 0.68), skin)
	s.box(Vector3(0.5, 0.1, 0.46), Vector3(0, 0.75, 0.2), VetPortKit.RUBBER)
	s.box(Vector3(0.5, 0.42, 0.1), Vector3(0, 1.0, 0.44), VetPortKit.RUBBER, Vector3(-8, 0, 0))
	for x in [-0.4, 0.4]:
		s.box(Vector3(0.09, 1.95, 0.1), Vector3(x, 1.05, -0.42), VetPortKit.DARK)
		s.box(Vector3(0.13, 0.05, 1.05), Vector3(x * 0.7, 0.08, -0.98), VetPortKit.STEEL)
		s.rod(Vector3(x * 1.12, 0.7, 0.86), Vector3(x * 1.12, 1.85, 0.74), 0.022, VetPortKit.DARK, 6)
		s.rod(Vector3(x * 1.12, 1.85, 0.74), Vector3(x * 1.12, 1.9, -0.36), 0.022, VetPortKit.DARK, 6)
		for z in [-0.12, 0.72]:
			s.lathe([[0.0, 0.07], [0.2, 0.07], [0.24, 0.03], [0.24, -0.03], [0.2, -0.07], [0.0, -0.07]], Vector3(x * 1.3, 0.24, z), VetPortKit.RUBBER, 14, Basis(Vector3.BACK, PI / 2.0))
	s.box(Vector3(0.9, 0.1, 0.08), Vector3(0, 1.98, -0.42), VetPortKit.DARK)
	s.box(Vector3(0.9, 0.12, 0.06), Vector3(0, 0.3, -0.5), VetPortKit.IRON)
	s.lathe([[0.13, 0.012], [0.145, 0.0], [0.13, -0.012], [0.118, 0.0], [0.13, 0.012]], Vector3(0, 1.06, -0.12), VetPortKit.BLACK, 14, Basis(Vector3.RIGHT, 0.9))
	s.rod(Vector3(-0.13, 1.06, -0.12), Vector3(0.13, 1.06, -0.12), 0.009, VetPortKit.DARK, 5)
	s.cable([Vector3(0, 0.66, -0.3), Vector3(0, 0.92, -0.27), Vector3(0, 1.06, -0.12)], 0.022, VetPortKit.DARK, 0.0, 6)
	s.pop(was)
