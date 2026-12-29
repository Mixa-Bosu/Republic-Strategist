class_name RangeDown
extends RefCounted
## What's down the firing range, between the counters and the trap: low walls
## between the lanes, a lamp to every lane in every bay, what hangs on the walls
## of each bay, and the end of it. In RangeRoom's space and its heap. A lane's
## lamps and the lines along its edges are bright while somebody shoots there
## (`glow`, called by RangeHall).

const LINE := RangeRoom.LINE
const END := RangeRoom.END
const BAY := RangeRoom.BAY
const H := RangeRoom.H
const X := RangeRoom.X
const FROM := LINE + 0.62                    # the walls between the lanes: from here
const TO := END - 0.62                       # ... to here
const HIGH := 0.46
const THICK := 0.09
const SIDES := [RangeRoom.X.x + 0.115, RangeRoom.X.y - 0.115]      # ... and one along either side wall
const HATCH := Vector2(11.28, 12.82)         # which leaves the hatch free, metres down the lane
const LAMPS := [5.35, 10.35, 15.35]          # metres down the lane, just behind a frame
const LAST_AT := 19.4                        # ... and one before the trap
const FREE := 0.50                           # how bright a lane is that nobody is in
const SPOT := 57.0
const LAST := 17.0                           # and the three on the trap (a droid has to stand out against the rubber)
const DROID_LAYER := 11                      # the droids: a lamp of their own, the fills and the flashes shine on it
const ON_DROIDS := 3.3
const EDGE := Color(0.50, 0.78, 1.0)


# ================================================================ what stands still

static func build(h: RangeKit.Heap) -> void:
	_walls(h)
	_marks(h)
	_bays(h)
	_end(h)


## Low steel walls between the lanes and along the sides: a kerb, a plate, a cap,
## a post every bay and a half.
static func _walls(h: RangeKit.Heap) -> void:
	for x: float in RangeRoom.SPLIT + SIDES:
		var a := FROM
		while a < TO - 0.1:
			var b := minf(a + BAY - fposmod(a - LINE, BAY), TO)
			if x == SIDES[0]:
				if a < LINE + HATCH.x and b > LINE + HATCH.x:
					b = LINE + HATCH.x
				elif is_equal_approx(a, LINE + HATCH.x):
					a = LINE + HATCH.y
					continue
			var z := (a + b) / 2.0
			RangeRoom.box(h, Vector3(0.20, 0.07, b - a), Vector3(x, 0.035, z), RangeRoom.TRIM)
			RangeRoom.box(h, Vector3(0.035, HIGH - 0.10, b - a), Vector3(x, 0.05 + (HIGH - 0.10) / 2.0, z), Color("3a3e43"))
			RangeRoom.box(h, Vector3(THICK, 0.045, b - a), Vector3(x, HIGH - 0.022, z), RangeRoom.PLATE)
			var n := maxi(1, roundi((b - a) / 1.25))
			for k in n:
				var at := a + (b - a) * (k + 0.5) / n
				RangeRoom.box(h, Vector3(0.075, HIGH - 0.05, 0.09), Vector3(x, (HIGH - 0.05) / 2.0, at), RangeRoom.TRIM)
				for sx in [-1.0, 1.0]:
					RangeRoom.stud(h, Vector3(x + sx * 0.040, 0.32, at), 0.012, Vector3(sx, 0, 0))
			a = b
		# (its near end, in the paint of everything you could walk into)
		RangeRoom.box(h, Vector3(0.13, HIGH + 0.03, 0.06), Vector3(x, (HIGH + 0.03) / 2.0, FROM - 0.02), RangeRoom.YELLOW)


## How far it is, on the deck between a lane's two tracks.
static func _marks(h: RangeKit.Heap) -> void:
	for x: float in RangeRoom.LANES:
		for k in [1, 2, 3, 4]:
			RangeKit.mark(h, "mark_%d" % (k * 5), Vector3(x, 0.014, LINE + BAY * k - 0.42), 0.30 if k == 1 else 0.26, Vector3.UP, Vector3.BACK, 0.0, 0.75)


## No two bays alike: drilled plates in the first, a cabinet and a patch in the
## second, a hatch in the third, vents in the fourth.
static func _bays(h: RangeKit.Heap) -> void:
	for sx in [-1.0, 1.0]:
		var x := X.x if sx < 0.0 else X.y
		var on := func(z: float, y := 1.62) -> Transform3D:
			return Transform3D(Basis(Vector3.UP, -sx * PI / 2.0), Vector3(x - sx * 0.035, y, LINE + z))
		for z in ([1.24, 2.70, 6.24] if sx < 0.0 else [1.24, 2.70, 7.70, 11.24]):
			RangeRoom.drilled(h, Vector2(1.36, 0.98), on.call(z))
		if sx < 0.0:
			_cabinet(h, on.call(7.62, 1.66))
			_hatch(h, on.call(12.05))
			_vent(h, on.call(16.95, 1.66))
		else:
			_patch(h, on.call(6.24))
			_vent(h, on.call(12.70, 1.66), 1.30)
			_patch(h, on.call(16.24), 3)
			RangeRoom.drilled(h, Vector2(1.36, 0.98), on.call(17.70))


static func _put(h: RangeKit.Heap, at: Transform3D, size: Vector3, where: Vector3, col: Color, turn := Basis.IDENTITY) -> void:
	h.add(ShipKit.box(size), at * Transform3D(turn, where), RangeRoom.m(col))


## A sheet riveted over what was shot to bits behind it.
static func _patch(h: RangeKit.Heap, at: Transform3D, n := 0) -> void:
	var w := 1.42
	var t := 1.02
	_put(h, at, Vector3(w, t, 0.02), Vector3(0, 0, 0.012), Color("53585e"))
	_put(h, at, Vector3(w * 0.52, t * 0.62, 0.016), Vector3(-0.26, -0.14, 0.030), Color("6a6e72"), Basis(Vector3.BACK, 0.05))
	for i in 7:
		for s in [-1.0, 1.0]:
			RangeRoom.stud(h, at * Vector3(-w / 2.0 + 0.05 + i * (w - 0.1) / 6.0, s * (t / 2.0 - 0.045), 0.024), 0.012, at.basis.z)
	for i in 4:
		for s in [-1.0, 1.0]:
			RangeRoom.stud(h, at * Vector3(-0.26 + s * 0.33, -0.36 + i * 0.145, 0.040), 0.011, at.basis.z)
	for e in [[-0.35, 0.22, 0.42, 0.3], [0.38, -0.12, 0.55, 2.2], [0.08, 0.30, 0.30, 4.0], [0.48, 0.28, 0.26, 5.1]]:
		RangeRoom.burn(h, "burn_" if e[2] < 0.5 else "black_", n + int(e[3]), at * Vector3(e[0], e[1], 0.030), at.basis.z, e[2], e[3], 0.8)


## A switch cabinet: two doors, their hinges, a conduit up to the pipes.
static func _cabinet(h: RangeKit.Heap, at: Transform3D) -> void:
	_put(h, at, Vector3(1.30, 1.10, 0.16), Vector3(0, 0, 0.07), Color("33373c"))
	for s in [-1.0, 1.0]:
		_put(h, at, Vector3(0.60, 1.00, 0.022), Vector3(s * 0.315, 0, 0.158), RangeRoom.STEEL)
		_put(h, at, Vector3(0.022, 0.16, 0.030), Vector3(s * 0.055, 0.02, 0.180), RangeRoom.TRIM)
		for y in [-0.36, 0.36]:
			_put(h, at, Vector3(0.022, 0.09, 0.022), Vector3(s * 0.620, y, 0.168), RangeRoom.TRIM)
		for k in 5:
			_put(h, at, Vector3(0.36, 0.014, 0.012), Vector3(s * 0.315, -0.30 - k * 0.032, 0.172), RangeRoom.BLACK, Basis(Vector3.RIGHT, 0.5))
	h.add(ShipKit.box(Vector3(0.20, 0.11, 0.004)), at * Transform3D(Basis.IDENTITY, Vector3(-0.315, 0.26, 0.171)), HangarBay.hazard(), false)
	for k in 3:
		h.add(ShipKit.box(Vector3(0.026, 0.026, 0.010)), at * Transform3D(Basis.IDENTITY, Vector3(0.22 + k * 0.07, 0.36, 0.171)), RoomDressing._emit([Color("66ff9a"), Color("66ff9a"), Color("ffb04a")][k], 1.3), false)
	for dx in [-0.42, -0.34, 0.40]:
		RangeRoom.rod(h, at * Vector3(dx, 0.55, 0.07), at * Vector3(dx, 0.80, 0.07), 0.020, RangeRoom.m(RangeRoom.TRIM))


## A service hatch, shut for good: a frame, a ribbed leaf, a wheel, a dim lamp.
static func _hatch(h: RangeKit.Heap, at: Transform3D) -> void:
	var up := Transform3D(at.basis, Vector3(at.origin.x, 0.0, at.origin.z))
	_put(h, up, Vector3(1.44, 2.30, 0.10), Vector3(0, 1.16, 0.05), RangeRoom.TRIM)
	_put(h, up, Vector3(1.16, 2.02, 0.06), Vector3(0, 1.05, 0.085), Color("4e5359"))
	for y in [0.28, 0.80, 1.62]:
		_put(h, up, Vector3(1.16, 0.09, 0.035), Vector3(0, y, 0.130), RangeRoom.PLATE)
	h.add(ShipKit.box(Vector3(1.14, 0.12, 0.004)), up * Transform3D(Basis.IDENTITY, Vector3(0, 0.12, 0.118)), HangarBay.hazard(), false)
	var hub := Vector3(0.0, 1.22, 0.0)
	for k in 12:
		var a := TAU * k / 12.0
		var b := TAU * (k + 1) / 12.0
		RangeRoom.rod(h, up * (hub + Vector3(cos(a) * 0.19, sin(a) * 0.19, 0.20)), up * (hub + Vector3(cos(b) * 0.19, sin(b) * 0.19, 0.20)), 0.014, RangeRoom.m(RangeRoom.YELLOW), 8)
	for k in 3:
		var a := TAU * k / 3.0 + 0.4
		RangeRoom.rod(h, up * (hub + Vector3(0, 0, 0.20)), up * (hub + Vector3(cos(a) * 0.19, sin(a) * 0.19, 0.20)), 0.011, RangeRoom.m(RangeRoom.STEEL), 8)
	RangeRoom.rod(h, up * (hub + Vector3(0, 0, 0.10)), up * (hub + Vector3(0, 0, 0.215)), 0.030, RangeRoom.m(RangeRoom.STEEL), 12)
	h.add(ShipKit.box(Vector3(0.30, 0.05, 0.05)), up * Transform3D(Basis.IDENTITY, Vector3(0, 2.24, 0.12)), RoomDressing._emit(Color("ff6a3c"), 0.9), false)


## An air vent: slats in a frame.
static func _vent(h: RangeKit.Heap, at: Transform3D, w := 1.9) -> void:
	_put(h, at, Vector3(w, 1.08, 0.02), Vector3(0, 0, 0.0), Color("0b0c0e"))
	for s in [-1.0, 1.0]:
		_put(h, at, Vector3(0.07, 1.14, 0.09), Vector3(s * w / 2.0, 0, 0.03), RangeRoom.PLATE)
		_put(h, at, Vector3(w + 0.07, 0.07, 0.09), Vector3(0, s * 0.54, 0.03), RangeRoom.PLATE)
		for k in 2:
			RangeRoom.stud(h, at * Vector3(s * w / 2.0, (k * 2 - 1) * 0.54, 0.078), 0.014, at.basis.z)
	for k in 9:
		_put(h, at, Vector3(w - 0.07, 0.010, 0.085), Vector3(0, -0.44 + k * 0.11, 0.030), RangeRoom.STEEL, Basis(Vector3.RIGHT, 0.62))


## The end: pale plates on its side walls, a number over each lane's two holes,
## and a lamp in the dark behind the rubber.
static func _end(h: RangeKit.Heap) -> void:
	for sx in [-1.0, 1.0]:
		var x := X.x if sx < 0.0 else X.y
		var at := Transform3D(Basis(Vector3.UP, -sx * PI / 2.0), Vector3(x - sx * 0.035, 1.86, (LINE + BAY * 4.0 + 0.2 + TO) / 2.0))
		var w := TO - (LINE + BAY * 4.0 + 0.2)
		_put(h, at, Vector3(w, 1.60, 0.03), Vector3(0, 0, 0.015), Color("7a8086"))
		for k in 3:
			_put(h, at, Vector3(0.05, 1.60, 0.035), Vector3((k - 1) * w * 0.36, 0, 0.032), RangeRoom.STEEL)
		h.add(ShipKit.box(Vector3(w, 0.10, 0.004)), at * Transform3D(Basis.IDENTITY, Vector3(0, -0.74, 0.033)), HangarBay.hazard(), false)
	for i in 3:
		var at := Vector3(RangeRoom.LANES[i], RangeRoom.GATE.y + 0.62, END - 0.66)
		RangeRoom.box(h, Vector3(0.50, 0.72, 0.03), at, Color("16181b"))
		RangeRoom.box(h, Vector3(0.44, 0.66, 0.012), at + Vector3(0, 0, -0.018), Color("2c3035"))
		RangeKit.mark(h, "lane_%d" % (i + 1), at + Vector3(0, 0, -0.026), 0.52, Vector3.FORWARD, Vector3.UP, 0.0, 1.15)


# ================================================================ its light

## For each lane: its lamps, and the one paint of all that is lit in it.
static func light(root: Node3D, info: Dictionary) -> void:
	info.range_lamps = []
	info.range_lines = []
	for i in 3:
		var x: float = RangeRoom.LANES[i]
		var lamps := []
		for z: float in LAMPS:
			# (no further than the end of their bay, all of the box round their light: a
			# mesh takes eight of them at most)
			lamps.append(_spot(root, Vector3(x, H - 0.30, LINE + z), Vector3(x, 0.55, LINE + z + 2.0), RangeRoom.COOL, 29.0, 4.4))
		lamps.append(_spot(root, Vector3(x, H - 0.32, LINE + LAST_AT), Vector3(x, 2.05, END - 0.5), Color("e4eeff"), 38.0, 5.0))
		info.range_lamps.append(lamps)
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.vertex_color_use_as_albedo = true
		info.range_lines.append(mat)
		var mi := MeshInstance3D.new()
		mi.name = "Lines%d" % (i + 1)
		mi.mesh = _lines(i)
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
		glow(info, i, 0.0)
	# (as strong all the way down: under a lane's lamps a droid would burn out, and
	# between two pools he'd be a shadow. It stands far outside of the walls, which
	# it doesn't see: from in here it would come from straight ahead of him, and
	# he'd look flat)
	var mx := (X.x + X.y) / 2.0
	var on := ShipKit.spot(root, Vector3(mx + 12.0, 10.0, LINE - 4.0), Vector3(mx, 1.0, LINE + 12.0), Color("dfe9ff"), ON_DROIDS, 34.0, 46.0)
	on.spot_attenuation = 0.0
	on.spot_angle_attenuation = 4.0
	on.light_specular = 0.2
	info.range_on_droids = on


static func _spot(root: Node3D, from: Vector3, to: Vector3, col: Color, angle: float, reach: float) -> SpotLight3D:
	var l := ShipKit.spot(root, from, to, col, 1.0, angle, reach)
	l.spot_angle_attenuation = 1.1
	l.light_specular = 0.25
	return l


## How bright lane `i` is, from 0 (free) to 1 (somebody shoots there).
static func glow(info: Dictionary, i: int, k: float) -> void:
	var lamps: Array = info.range_lamps[i]
	for n in lamps.size():
		(lamps[n] as Light3D).light_energy = (LAST if n == lamps.size() - 1 else SPOT) * lerpf(0.62 if n == lamps.size() - 1 else FREE, 1.0, k)
	var c := lerpf(0.30, 1.0, k)
	(info.range_lines[i] as StandardMaterial3D).albedo_color = Color(c, c, c)


## What is lit in a lane, in one mesh: the panes of its lamps, and a line down
## each of its edges.
static func _lines(i: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var x: float = RangeRoom.LANES[i]
	for z: float in LAMPS + [LAST_AT]:
		_box(st, Vector3(0.92, 0.014, 0.13), Vector3(x, H - 0.262, LINE + z), Color(1.9, 2.0, 2.2), Basis(Vector3.RIGHT, -0.42))
	for s in [-1.0, 1.0]:
		var side: bool = i == 0 and s > 0.0 or i == 2 and s < 0.0
		var at: float = SIDES[1 if s > 0.0 else 0] if side else RangeRoom.SPLIT[i if s < 0.0 else i - 1]
		for e: Vector2 in ([Vector2(FROM, LINE + HATCH.x), Vector2(LINE + HATCH.y, TO)] if side and s < 0.0 else [Vector2(FROM, TO)]):
			_box(st, Vector3(0.012, 0.018, e.y - e.x - 0.1), Vector3(at - s * (THICK / 2.0 + 0.004), HIGH - 0.012, (e.x + e.y) / 2.0), Color(EDGE.r, EDGE.g, EDGE.b))
	return st.commit()


static func _box(st: SurfaceTool, size: Vector3, at: Vector3, col: Color, turn := Basis.IDENTITY) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var a := mesh.get_mesh_arrays()
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	for k: int in a[Mesh.ARRAY_INDEX]:
		st.set_color(col)
		st.add_vertex(at + turn * v[k])
