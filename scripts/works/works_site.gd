class_name WorksSite
extends RefCounted
## What stands in a room's place until it's built (Works): plates bolted over the
## firing range's door, bare studs and stacked plates where the brig's front
## goes, the first of the memorial hall's steel round its door, and the wreck of
## the mess hall (MessWreck). Made the first time they're
## wanted, shown and hidden after that.

const PLATE := Color("4a5058")
const WORN := Color("5c5a55")
const DARK := Color("23272c")
const TRIM := Color("33393f")
const YELLOW := Color("a88428")


## Every room of `info` (RoomDressing.build) as the campaign has it.
static func show(info: Dictionary) -> void:
	for id: String in Works.JOBS:
		fit(info, id, Works.closed(id))


static func fit(info: Dictionary, id: String, shut: bool) -> void:
	match id:
		"mess":
			MessWreck.fit(info, shut)
		"range":
			_swap(info, "range", shut)
			if shut and info.get("range_site") != null:
				_heap_up(info, int(Works.state().get("wrecks", 0)))
		"brig", "memorial":
			_swap(info, id, shut)


## Is it shown closed?
static func shut(info: Dictionary, id: String) -> bool:
	var n: Node3D = info.get("mess_wreck" if id == "mess" else id + "_site")
	return n != null and n.visible


## The work lamps beside it, while there are men at it.
static func lamps(info: Dictionary, id: String, on: bool) -> void:
	if id == "mess":
		if info.get("mess_wreck") != null:
			(info.mess_wreck as MessWreck).lamps(info, on)
		return
	var site: Node3D = info.get(id + "_site")
	if site == null:
		return
	var l := site.get_node_or_null("Lamps") as Node3D
	if l == null and on:
		l = Node3D.new()
		l.name = "Lamps"
		site.add_child(l)
		var layer := ReactorRoom.LAYER if id == "range" else 1
		for e in {"range": [[Vector3(-8.2, 0, RangeRoom.BACK - 2.1), Vector3(-6.4, 1.2, RangeRoom.BACK)], [Vector3(-3.0, 0, RangeRoom.BACK - 0.82), Vector3(-5.4, 1.2, RangeRoom.BACK)]],
				"brig": [[Vector3(BrigRoom.DOOR_X - 3.25, 0, ShipDecks.HG_BACK - 2.7), Vector3(BrigRoom.DOOR_X - 1.2, 1.4, ShipDecks.HG_BACK)], [Vector3(BrigRoom.DOOR_X + 3.75, 0, ShipDecks.HG_BACK - 2.9), Vector3(BrigRoom.DOOR_X + 1.0, 1.6, ShipDecks.HG_BACK)]],
				"memorial": [[Vector3(MemorialRoom.DOOR_X - 1.55, 0, ShipDecks.HG_BACK - 2.5), Vector3(MemorialRoom.DOOR_X - 0.5, 1.5, ShipDecks.HG_BACK)], [Vector3(MemorialRoom.DOOR_X + 3.9, 0, ShipDecks.HG_BACK - 2.1), Vector3(MemorialRoom.DOOR_X + 1.2, 1.3, ShipDecks.HG_BACK)]]}[id]:
			work_lamp(l, e[0], e[1], 1 << (layer - 1), 4.0)
		RoomDressing._set_layer(l, layer)
	if l != null:
		l.visible = on
		stands(info, l, Transform3D.IDENTITY, on)


## The work lamps' feet, and any trestles, are in your way while they stand there.
static func stands(info: Dictionary, lights: Node3D, x: Transform3D, on: bool) -> void:
	if not lights.has_meta("boxes"):
		var made := []
		for at: Vector3 in lights.get_meta("at", []):
			_block(made, x * at, Vector3(0.5, 0, 0.5))
		for at: Vector3 in lights.get_meta("trestles", []):
			_block(made, x * at, Vector3(1.06, 0, 0.62), x.basis.get_euler().y)
		lights.set_meta("boxes", made)
	for b: Array in lights.get_meta("boxes"):
		_drop(info.boxes, b)
		if on:
			info.boxes.append(b)


## All of it that stands there just now, as boxes for the crew to walk round.
static func in_the_way(info: Dictionary) -> Array:
	var out := []
	for id in ["range", "brig", "memorial"]:
		var site: Node3D = info.get(id + "_site")
		if site != null and site.visible:
			out.append_array(info[id + "_boxes"])
			var l := site.get_node_or_null("Lamps") as Node3D
			if l != null and l.visible:
				out.append_array(l.get_meta("boxes"))
	var wreck: MessWreck = info.get("mess_wreck")
	if wreck != null and wreck.visible:
		out.append_array(wreck.in_the_way(((info.mess as Node3D).get_parent() as Node3D).transform * (info.mess as Node3D).transform))
	return out


static func _swap(info: Dictionary, id: String, closed: bool) -> void:
	if not info.has(id + "_whole") or id == "range" and not info.get("reactor") is Node3D:
		return
	var site: Node3D = info.get(id + "_site")
	if closed and site == null:
		site = Node3D.new()
		site.name = id.capitalize() + "Site"
		info[id + "_site"] = site
		info[id + "_boxes"] = []
		if id == "range":
			(info.reactor as Node3D).add_child(site)
			_range(site, info.range_boxes)
			RoomDressing._set_layer(site, ReactorRoom.LAYER)
		else:
			(info[id + "_whole"] as Node3D).get_parent().add_child(site)
			if id == "brig":
				_brig(site, info.brig_boxes)
			else:
				_memorial(site, info.memorial_boxes)
		site.visible = false
	if site == null or site.visible == closed:
		return
	site.visible = closed
	for n: Node3D in (info[id + "_whole"] if info[id + "_whole"] is Array else [info[id + "_whole"]]):
		n.visible = not closed
	for b: Array in info[id + "_boxes"]:
		if closed:
			info.boxes.append(b)
		else:
			_drop(info.boxes, b)


## (by which one it is: two alike are not the same box)
static func _drop(boxes: Array, b: Array) -> void:
	for k in range(boxes.size() - 1, -1, -1):
		if is_same(boxes[k], b):
			boxes.remove_at(k)
			return


## Only you walk into it: nobody of the crew has a way through there.
static func _block(boxes: Array, at: Vector3, size: Vector3, yaw := 0.0) -> void:
	var b := HubWalk.box_from(Transform3D(Basis(Vector3.UP, yaw), at), size)
	b.append_array([-INF, INF, false])
	boxes.append(b)


# ================================================================ the firing range's door

const BIN := Vector3(-4.12, 0, RangeRoom.BACK - 0.68)
const TRESTLES := Vector3(-5.42, 0, RangeRoom.BACK - 0.71)
const BENCH := 0.940           # how high their top is: as high as a hammer comes down

static func _range(root: Node3D, boxes: Array) -> void:
	var h := RangeKit.Heap.new([])
	var x := Transform3D(Basis.IDENTITY, Vector3(RangeRoom.DOOR_X, 0, RangeRoom.BACK - 0.20))
	# Three old plates over the opening, one lapped over the next. (The last two
	# numbers: how far in from its foot and its top the bolts are, clear of the lap.)
	for e in [[[[-1.12, 0.03], [1.14, 0.05], [1.14, 0.88], [1.02, 1.00], [-1.12, 0.97]], -0.055, PLATE, 0.07, 0.17], [[[-1.16, 0.90], [1.10, 0.93], [1.10, 1.80], [-1.05, 1.83], [-1.16, 1.72]], -0.075, WORN, 0.07, 0.07],
			[[[-1.10, 1.74], [1.15, 1.71], [1.15, 2.72], [-1.10, 2.72]], -0.055, PLATE.darkened(0.12), 0.18, 0.07]]:
		var pts := (e[0] as Array).map(func(p: Array) -> Vector2: return Vector2(p[0], p[1]))
		BrigKit.plate(h, x, pts, e[1], 0.022, e[2])
		for p: Vector2 in pts:
			var q := p + Vector2(-signf(p.x) * 0.07, float(e[3]) if p.y < pts[2].y - 0.3 else -float(e[4]))
			_bolt(h, x * Vector3(q.x, q.y, float(e[1]) - 0.014))
	# Two struts across, welded where they meet.
	for s in [-1.0, 1.0]:
		var a := Vector3(-1.05 * s, 0.38, -0.112 - 0.028 * (s + 1.0))
		var b := Vector3(1.05 * s, 2.38, a.z)
		var d := (b - a).normalized()
		var turn := Basis(d, Vector3(-d.y, d.x, 0), Vector3.BACK)
		BrigKit.box(h, x, Vector3(a.distance_to(b), 0.13, 0.045), (a + b) / 2.0, TRIM, turn)
		BrigKit.box(h, x, Vector3(a.distance_to(b), 0.022, 0.03), (a + b) / 2.0 + turn.y * 0.054 + Vector3(0, 0, -0.030), TRIM.lightened(0.12), turn)
		# (on packing at either end, down to the plates)
		var gap := -0.066 - (a.z + 0.0225)
		for k in [a, b]:
			var at: Vector3 = k + d * (0.09 if k == a else -0.09)
			BrigKit.box(h, x, Vector3(0.12, 0.115, gap), Vector3(at.x, at.y, a.z + 0.0225 + gap / 2.0), Color("4a3a28"), turn)
			_bolt(h, x * (at + Vector3(0, 0, -0.026)), 0.022)
	RoomDressing._box(root, Vector3(1.30, 0.20, 0.018), x * Vector3(0.0, 1.38, -0.243), HangarBay.hazard())
	BrigKit.box(h, x, Vector3(1.38, 0.28, 0.02), Vector3(0, 1.38, -0.225), DARK)
	# Plates for the walls in there, against the wall; a drum of cable.
	_leaning(h, Vector3(-8.32, 0.012, RangeRoom.BACK - 0.038), 0.14, [[1.12, 1.62, 0.0, PLATE], [1.03, 1.45, 0.07, WORN], [0.94, 1.28, 0.14, PLATE.lightened(0.08)]])
	_drum(h, Transform3D(Basis(Vector3.UP, 0.35), Vector3(-7.50, 0, RangeRoom.BACK - 0.84)), 0.30, Color("6a3f22"))
	_bin(h, Transform3D(Basis(Vector3.UP, 0.06), BIN))
	trestles(h, Transform3D(Basis.IDENTITY, TRESTLES))
	h.done(root)
	var spots: Array = []
	for e in [[Vector3(-8.32, 0, RangeRoom.BACK - 0.20), Vector2(1.15, 0.36)], [Vector3(-7.50, 0, RangeRoom.BACK - 0.84), Vector2(0.5, 0.5)], [BIN, Vector2(1.28, 0.9)], [TRESTLES, Vector2(0.9, 0.5), 0.35], [Vector3(RangeRoom.DOOR_X, 0, RangeRoom.BACK - 0.24), Vector2(2.3, 0.2)]]:
		spots.append_array(ShipShade.under(Transform3D(Basis.IDENTITY, e[0]), e[1], e[2] if e.size() > 2 else 1.0))
	ShipShade.lay(root, spots)
	_block(boxes, Vector3(-8.32, 0, RangeRoom.BACK - 0.22), Vector3(1.2, 0, 0.5))
	_block(boxes, Vector3(-7.50, 0, RangeRoom.BACK - 0.84), Vector3(0.5, 0, 0.6), 0.35)
	_block(boxes, BIN, Vector3(1.3, 0, 0.95), 0.06)
	_block(boxes, TRESTLES, Vector3(1.06, 0, 0.62))
	_block(boxes, Vector3(RangeRoom.DOOR_X, 0, RangeRoom.BACK - 0.1), Vector3(2.4, 0, 0.4))


## Two trestles with a plate across them, and at its left end an angle bar being
## beaten straight. You work at them from -z.
static func trestles(h: RangeKit.Heap, x: Transform3D) -> void:
	const BAR := 0.055
	var top := BENCH - 0.018
	for s in [-1.0, 1.0]:
		BrigKit.box(h, x, Vector3(BAR, BAR, 0.56), Vector3(s * 0.33, top - BAR / 2.0, 0), YELLOW)
		for t in [-1.0, 1.0]:
			for u in [-1.0, 1.0]:
				var a := Vector3(s * 0.33 + u * 0.034, top - 0.020, t * 0.235)
				var b := Vector3(s * 0.33 + u * 0.150, 0.012, t * 0.265)
				var d := (b - a).normalized()
				BrigKit.box(h, x, Vector3(0.026, a.distance_to(b), 0.034), (a + b) / 2.0, TRIM, Basis(-d.cross(Vector3.BACK).normalized(), -d, Vector3.BACK).orthonormalized())
				BrigKit.box(h, x, Vector3(0.060, 0.012, 0.055), Vector3(b.x, 0.006, b.z), DARK, Basis.IDENTITY, false)
			BrigKit.rod(h, x, Vector3(s * 0.33 - 0.110, 0.30, t * 0.256), Vector3(s * 0.33 + 0.110, 0.30, t * 0.256), 0.009, TRIM.lightened(0.15), 8)
		BrigKit.rod(h, x, Vector3(s * 0.33, 0.30, -0.256), Vector3(s * 0.33, 0.30, 0.256), 0.009, TRIM.lightened(0.15), 8)
	BrigKit.box(h, x, Vector3(0.92, 0.018, 0.50), Vector3(0, top + 0.009, 0), PLATE.lightened(0.06))
	_angle(h, x * Transform3D(Basis.IDENTITY, Vector3(-0.16, BENCH, -0.09)), 0.30)
	# Two flat bars that are done, and the clamp that keeps the plate where it is.
	for k in 2:
		BrigKit.box(h, x, Vector3(0.40, 0.008, 0.035), Vector3(0.18 + 0.03 * k, BENCH + 0.004 + 0.008 * k, 0.15 + 0.012 * k), WORN.lightened(0.05 * k), Basis(Vector3.UP, 0.06 - 0.17 * k))
	var at := Vector3(-0.33, 0, 0.205)
	for y in [BENCH + 0.007, top - BAR - 0.060]:
		BrigKit.box(h, x, Vector3(0.022, 0.014, 0.090), Vector3(at.x, y, at.z + 0.033), DARK)
	BrigKit.box(h, x, Vector3(0.022, 0.018 + BAR + 0.081, 0.014), Vector3(at.x, (BENCH + 0.014 + top - BAR - 0.067) / 2.0, at.z + 0.085), DARK)
	BrigKit.rod(h, x, Vector3(at.x, top - BAR - 0.125, at.z), Vector3(at.x, top - BAR, at.z), 0.007, TRIM.lightened(0.3), 10)
	BrigKit.rod(h, x, Vector3(at.x - 0.04, top - BAR - 0.118, at.z), Vector3(at.x + 0.04, top - BAR - 0.118, at.z), 0.004, TRIM.lightened(0.3), 8)


## An angle bar lying along z on whatever `x` stands on, bolted down through its foot:
## its upright leg is what a hammer meets.
static func _angle(h: RangeKit.Heap, x: Transform3D, long: float) -> void:
	BrigKit.box(h, x, Vector3(0.006, 0.056, long), Vector3(0.003, 0.028, 0), WORN.lightened(0.10))
	BrigKit.box(h, x, Vector3(0.050, 0.006, long), Vector3(0.031, 0.003, 0), WORN.lightened(0.10))
	for s in [-1.0, 1.0]:
		h.add(RangeKit.round_bar(0.010, 0.009, 6), x * Transform3D(Basis.IDENTITY, Vector3(0.034, 0.0105, s * long * 0.34)), RangeRoom.m(Color("7b8188")), false)


## The open bin the wrecks come aboard in.
static func _bin(h: RangeKit.Heap, x: Transform3D) -> void:
	const W := 1.22
	const D := 0.84
	const H := 0.44
	const FLOOR := 0.11
	BrigKit.box(h, x, Vector3(W, 0.03, D), Vector3(0, FLOOR, 0), DARK)
	for s in [-1.0, 1.0]:
		BrigKit.box(h, x, Vector3(0.10, FLOOR, D - 0.06), Vector3(s * W * 0.34, FLOOR / 2.0, 0), DARK)
		BrigKit.box(h, x, Vector3(W, H, 0.025), Vector3(0, FLOOR + H / 2.0, s * D / 2.0), WORN)
		BrigKit.box(h, x, Vector3(0.025, H, D), Vector3(s * W / 2.0, FLOOR + H / 2.0, 0), WORN)
		BrigKit.box(h, x, Vector3(W + 0.06, 0.05, 0.06), Vector3(0, FLOOR + H, s * D / 2.0), TRIM)
		BrigKit.box(h, x, Vector3(0.06, 0.05, D + 0.06), Vector3(s * W / 2.0, FLOOR + H, 0), TRIM)
		for k in 5:
			BrigKit.box(h, x, Vector3(0.055, H - 0.05, 0.03), Vector3(lerpf(-0.46, 0.46, k / 4.0), FLOOR + H / 2.0, s * (D / 2.0 + 0.022)), WORN.darkened(0.12))
		for k in 3:
			BrigKit.box(h, x, Vector3(0.03, H - 0.05, 0.055), Vector3(s * (W / 2.0 + 0.022), FLOOR + H / 2.0, lerpf(-0.26, 0.26, k / 2.0)), WORN.darkened(0.12))
		for t in [-1.0, 1.0]:
			BrigKit.box(h, x, Vector3(0.09, H + 0.06, 0.09), Vector3(s * W / 2.0, FLOOR + H / 2.0, t * D / 2.0), YELLOW)


## The droids brought home so far, in pieces in the bin.
static func _heap_up(info: Dictionary, many: int) -> void:
	var site: Node3D = info.range_site
	var old := site.get_node_or_null("Wrecks")
	if old != null and int(old.get_meta("many")) == many:
		return
	if old != null:
		old.name = "Gone"
		old.queue_free()
	var n := Node3D.new()
	n.name = "Wrecks"
	n.set_meta("many", many)
	site.add_child(n)
	n.transform = Transform3D(Basis(Vector3.UP, 0.06), BIN)
	if many <= 0:
		return
	var rig := DroidRig.create(false)
	site.add_child(rig)
	var parts := DroidWreck.cut(rig)
	# piece, its middle in the bin, the way it's turned
	var lie := [["body", Vector3(-0.0340, 0.3937, 0.0744), Vector3(-0.8721, 2.7768, -0.8820)], ["head", Vector3(-0.4061, 0.1672, -0.2301), Vector3(1.4566, 2.6237, 1.5547)],
		["r_leg", Vector3(0.2161, 0.1470, 0.0202), Vector3(-1.5324, 1.3720, -1.6192)], ["l_shin", Vector3(0.3191, 0.1768, -0.0144), Vector3(1.4537, -1.2885, -0.8839)],
		["r_arm", Vector3(-0.0969, 0.1490, -0.0259), Vector3(1.5381, 3.0155, 1.8348)], ["l_fore", Vector3(0.5148, 0.2079, -0.0478), Vector3(1.2884, 0.5912, -0.9667)]]
	if many > 1:
		lie.append_array([["body", Vector3(-0.1878, 0.5713, 0.0285), Vector3(-0.3578, 2.9905, -2.8186)], ["head", Vector3(0.3189, 0.2012, 0.1534), Vector3(-1.2083, -0.4902, 0.4031)],
			["l_leg", Vector3(0.2348, 0.1443, -0.2867), Vector3(-1.5389, -1.7501, -1.8401)], ["r_shin", Vector3(0.2290, 0.2522, -0.2175), Vector3(-1.1496, 2.9078, -2.5808)],
			["l_arm", Vector3(0.4477, 0.2763, 0.2917), Vector3(0.5760, -0.0265, -1.5971)]])
	var sk := rig._sk
	if parts.is_empty() or sk == null:
		rig.queue_free()
		return
	var k := (sk.global_transform.basis * sk.get_bone_global_rest(sk.find_bone(DroidWreck.VB + "Spine2")).basis).get_scale().x
	var paints := {}
	for m in rig._model.find_children("*", "MeshInstance3D", true, false):
		paints[String(m.name)] = m
	for e in lie:
		if not parts.has(e[0]):
			continue
		var p: Dictionary = parts[e[0]]
		var mi := MeshInstance3D.new()
		mi.mesh = p.mesh
		for s in (p.from as Array).size():
			var src: MeshInstance3D = paints.get(p.from[s][0])
			if src != null:
				mi.set_surface_override_material(s, src.get_active_material(int(p.from[s][1])))
		var b := Basis.from_euler(e[2]).scaled(Vector3.ONE * k)
		mi.transform = Transform3D(b, (e[1] as Vector3) - b * (p.box as AABB).get_center())
		n.add_child(mi)
	rig.queue_free()
	RoomDressing._set_layer(n, ReactorRoom.LAYER)


# ================================================================ the brig's front

## What the brig's front hides once it's up: studs and rails on the hangar's
## bare wall, a few of the plates on them, the door shored shut.
static func _brig(root: Node3D, boxes: Array) -> void:
	var h := RangeKit.Heap.new([])
	var x := Transform3D(Basis.IDENTITY, Vector3(BrigRoom.DOOR_X, 0, ShipDecks.HG_BACK - 0.16))
	const W := 3.12                      # (half its width: between the hangar's own wall panels, which stand further out)
	const TALL := 3.92                   # (up to the cable trays)
	const HOLE := 1.24
	const BEND := 0.10
	var bare := Color("565d64")
	# The wall behind, in primer, with the seams of its plates.
	# (open where the door is: its casing covers the edges)
	const OPEN := Vector2(1.0, 2.70)
	for s in [-1.0, 1.0]:
		BrigKit.box(h, x, Vector3(W - OPEN.x, TALL, 0.024), Vector3(s * (W + OPEN.x) / 2.0, TALL / 2.0, -0.036), Color("5a4a40"))
		BrigKit.box(h, x, Vector3(W - OPEN.x, 0.03, 0.004), Vector3(s * (W + OPEN.x) / 2.0, 1.95, -0.049), DARK, Basis.IDENTITY, false)
	BrigKit.box(h, x, Vector3(OPEN.x * 2.0, TALL - OPEN.y, 0.024), Vector3(0, (TALL + OPEN.y) / 2.0, -0.036), Color("5a4a40"))
	# Rails and studs. (A stud: two flanges and the web between them.)
	for y in [0.05, 3.02, TALL - 0.05]:
		if y > 1.0:
			BrigKit.box(h, x, Vector3(W * 2.0, 0.10, 0.137), Vector3(0, y, -0.1165), bare)
		else:
			for s in [-1.0, 1.0]:
				BrigKit.box(h, x, Vector3(W - HOLE, 0.10, 0.137), Vector3(s * (W + HOLE) / 2.0, y, -0.1165), bare)
	for k in 10:
		var sx := lerpf(-W + 0.05, W - 0.05, k / 9.0)
		var y0 := 0.1 if absf(sx) > HOLE else 3.07
		var y1 := TALL - 0.1
		for f in [-0.054, -0.175]:
			BrigKit.box(h, x, Vector3(0.09, y1 - y0, 0.012), Vector3(sx, (y1 + y0) / 2.0, f), bare)
		BrigKit.box(h, x, Vector3(0.012, y1 - y0, 0.109), Vector3(sx, (y1 + y0) / 2.0, -0.1145), bare.darkened(0.2))
	# Pipe and cable through them.
	for e in [[2.10, 0.030, Color("7b4a2c"), 0.22], [2.24, 0.022, Color("454d53"), 0.13], [3.46, 0.045, Color("454d53")]]:
		var y: float = e[0]
		if y < 3.0:
			# (short of the door they go down through the foot rail)
			for s in [-1.0, 1.0]:
				var tx: float = HOLE + e[3]
				BrigKit.rod(h, x, Vector3(s * W, y, -0.10), Vector3(s * (tx + BEND), y, -0.10), e[1], e[2])
				h.add(RangeKit.elbow(e[1], BEND), x * Transform3D(Basis(Vector3(0, 0, -s), Vector3.DOWN, Vector3(-s, 0, 0)), Vector3(s * (tx + BEND), y, -0.10)), RangeRoom.m(e[2]))
				BrigKit.rod(h, x, Vector3(s * tx, y - BEND, -0.10), Vector3(s * tx, 0.05, -0.10), e[1], e[2])
		else:
			BrigKit.rod(h, x, Vector3(-W, y, -0.10), Vector3(W, y, -0.10), e[1], e[2])
	# Cables to be, out of a box on the top rail and down behind the shoring.
	for e in [[-1.52, 3.86, 1.9, 0], [1.50, 3.86, 1.34, 1], [1.58, 3.86, 1.62, 2]]:
		var pts := PackedVector3Array()
		for i in 15:
			var t := i / 14.0
			pts.append(x * Vector3(float(e[0]) + 0.10 * sin(t * 4.0) + 0.05 * t, lerpf(e[1], e[2], t), -0.226 - 0.018 * sin(t * PI)))
		h.add(RangeKit.cable(pts, 0.012), Transform3D.IDENTITY, RangeRoom.m([Color("17191c"), Color("6a5524"), Color("5a2a1c")][e[3]]))
		bare_end(h, pts[-1], (pts[-1] - pts[-2]).normalized())
	for e in [[-1.52, 0.13], [1.54, 0.21]]:
		BrigKit.box(h, x, Vector3(e[1], 0.10, 0.066), Vector3(e[0], TALL - 0.06, -0.217), DARK.lightened(0.10))
		BrigKit.box(h, x, Vector3(float(e[1]) - 0.03, 0.07, 0.008), Vector3(e[0], TALL - 0.06, -0.253), TRIM)
	# The plates that are up already, with their bolts.
	for e in [[-W, -2.05, 0.02, 2.96, PLATE], [-2.03, -HOLE, 0.02, 2.96, PLATE.darkened(0.08)], [-W, -1.75, 3.05, 3.84, PLATE.lightened(0.05)]]:
		var a := Vector2(e[0], e[2])
		var b := Vector2(e[1], e[3])
		BrigKit.plate(h, x, [a, Vector2(b.x, a.y), Vector2(b.x, b.y - 0.12), Vector2(b.x - 0.12, b.y), Vector2(a.x, b.y)], -0.195, 0.024, e[4])
		var up := maxi(2, roundi((b.y - a.y) / 0.7))
		for i in up:
			for sx in [a.x + 0.08, b.x - 0.08]:
				_bolt(h, x * Vector3(sx, lerpf(a.y + 0.14, b.y - 0.22, i / float(up - 1)), -0.212))
	# The door: shored, a board across it.
	# (its ends on packing, one on a stud, one on the plates)
	const STUD := 1.706
	for y in [0.82, 2.02]:
		BrigKit.box(h, x, Vector3(STUD * 2.0 + 0.18, 0.17, 0.05), Vector3(0, y, -0.30), TRIM)
		BrigKit.box(h, x, Vector3(STUD * 2.0 + 0.18, 0.03, 0.09), Vector3(0, y + 0.085, -0.31), TRIM.lightened(0.1))
		for s in [-1.0, 1.0]:
			var on := -0.181 if s > 0.0 else -0.207
			BrigKit.box(h, x, Vector3(0.10, 0.13, on + 0.275), Vector3(s * STUD, y - 0.005, (on - 0.275) / 2.0), Color("4a3a28"))
			_bolt(h, x * Vector3(s * STUD, y - 0.005, -0.333), 0.024)
	BrigKit.box(h, x, Vector3(1.70, 0.10, 0.06), Vector3(0, 0.055, -0.115), bare)
	BrigKit.box(h, x, Vector3(1.62, 0.32, 0.022), Vector3(0, 1.64, -0.335), DARK)
	RoomDressing._box(root, Vector3(1.52, 0.22, 0.016), x * Vector3(0, 1.64, -0.352), HangarBay.hazard())
	for s in [-1.0, 1.0]:
		BrigKit.box(h, x, Vector3(0.05, 1.015, 0.03), Vector3(s * 0.70, 1.4275, -0.309), TRIM)
		# (a wedge on the lower rail, through a staple: somebody drives it home)
		var on := x * Transform3D(Basis.IDENTITY, Vector3(s * 0.442, 0.92, -0.31))
		h.add(RangeKit.cut(PackedVector2Array([Vector2(0, 0), Vector2(s * 0.21, 0), Vector2(s * 0.21, 0.018), Vector2(0, 0.068)]), 0.046), on, RangeRoom.m(Color("8a6a42")))
		for z in [-0.034, 0.034]:
			BrigKit.box(h, on, Vector3(0.030, 0.062, 0.012), Vector3(s * 0.125, 0.031, z), TRIM.lightened(0.2), Basis.IDENTITY, false)
		BrigKit.box(h, on, Vector3(0.030, 0.012, 0.080), Vector3(s * 0.125, 0.056, 0), TRIM.lightened(0.2), Basis.IDENTITY, false)
	# A stack of plates on two bearers, one leaning, a drum, a crate.
	var stack := Transform3D(Basis(Vector3.UP, -0.05), Vector3(BrigRoom.DOOR_X + 2.72, 0, ShipDecks.HG_BACK - 1.18))
	for s in [-1.0, 1.0]:
		BrigKit.box(h, stack, Vector3(0.10, 0.10, 0.84), Vector3(s * 0.62, 0.05, 0), Color("4a3a28"))
	for k in 6:
		BrigKit.box(h, stack, Vector3(1.86, 0.035, 0.80), Vector3(0.03 * sin(k * 2.3), 0.118 + 0.040 * k, 0.03 * cos(k * 1.7)), [PLATE, WORN, PLATE.lightened(0.06)][k % 3], Basis(Vector3.UP, 0.02 * sin(k * 3.1)))
	_leaning(h, Vector3(BrigRoom.DOOR_X + 2.36, 0.004, x.origin.z - 0.182), 0.13, [[1.05, 1.95, 0.0, PLATE], [1.05, 1.75, 0.16, WORN]])
	var drum := Transform3D(Basis(Vector3.UP, -0.5), Vector3(BrigRoom.DOOR_X - 3.12, 0, ShipDecks.HG_BACK - 1.64))
	_drum(h, drum, 0.38, Color("17191c"))
	h.done(root)
	var crate := FieldProps.model("half_cargo_crate", "", Color(0.9, 0.9, 0.92))
	if crate != null:
		root.add_child(crate)
		var size := EnvProps.size_of(crate)
		crate.scale *= 0.62 / maxf(0.1, size.y)
		crate.position = Vector3(BrigRoom.DOOR_X - 2.98, 0, ShipDecks.HG_BACK - 0.83)
		crate.rotation.y = 0.14
	ShipShade.lay(root, ShipShade.under(stack, Vector2(1.86, 0.80)) + ShipShade.under(drum, Vector2(0.5, 0.6)) + ShipShade.under(Transform3D(Basis(Vector3.UP, 0.14), Vector3(BrigRoom.DOOR_X - 2.98, 0, ShipDecks.HG_BACK - 0.83)), Vector2(1.84, 0.58)))
	_block(boxes, stack.origin, Vector3(1.95, 0, 0.95))
	_block(boxes, Vector3(BrigRoom.DOOR_X - 2.98, 0, ShipDecks.HG_BACK - 0.83), Vector3(1.84, 0, 0.58), 0.14)
	_block(boxes, drum.origin, Vector3(0.5, 0, 0.76), -0.5)


# ================================================================ the memorial hall's front

const SET_OUT := Vector3(MemorialRoom.DOOR_X + 2.62, 0, ShipDecks.HG_BACK - 0.72)      # the trestles there
const NICHES := Vector3(MemorialRoom.DOOR_X - 1.63, 0, ShipDecks.HG_BACK - 0.78)       # and the stack beside the door

## Where its front goes: primer, two posts and a beam, one of its dark plates up
## and the next leant beside it, the door shored shut; the first of the niches in
## a stack, and name plates to be cut on the trestles.
static func _memorial(root: Node3D, boxes: Array) -> void:
	var h := RangeKit.Heap.new([])
	var x := Transform3D(Basis.IDENTITY, Vector3(MemorialRoom.DOOR_X, 0, ShipDecks.HG_BACK - 0.16))
	const W := MemorialRoom.FRONT_W
	const TALL := MemorialRoom.FRONT_H
	const OPEN := Vector2(1.0, 2.70)
	const POST := 1.42
	var bare := Color("565d64")
	var primer := Color("5a4a40")
	for s in [-1.0, 1.0]:
		BrigKit.box(h, x, Vector3(W - OPEN.x, TALL, 0.024), Vector3(s * (W + OPEN.x) / 2.0, TALL / 2.0, -0.036), primer)
		BrigKit.box(h, x, Vector3(W - OPEN.x, 0.03, 0.004), Vector3(s * (W + OPEN.x) / 2.0, 1.95, -0.049), DARK, Basis.IDENTITY, false)
	BrigKit.box(h, x, Vector3(OPEN.x * 2.0, TALL - OPEN.y, 0.024), Vector3(0, (TALL + OPEN.y) / 2.0, -0.036), primer)
	# The posts, the beam on them: two flanges and the web between.
	const HIGH := 3.06
	for s in [-1.0, 1.0]:
		for f in [-0.056, -0.196]:
			BrigKit.box(h, x, Vector3(0.14, HIGH, 0.014), Vector3(s * POST, HIGH / 2.0, f), bare)
		BrigKit.box(h, x, Vector3(0.014, HIGH, 0.126), Vector3(s * POST, HIGH / 2.0, -0.126), bare.darkened(0.2))
		BrigKit.box(h, x, Vector3(0.26, 0.016, 0.24), Vector3(s * POST, 0.008, -0.170), bare)
		for u in [-1.0, 1.0]:
			h.add(RangeKit.round_bar(0.017, 0.022, 6), x * Transform3D(Basis.IDENTITY, Vector3(s * POST + u * 0.095, 0.026, -0.255)), RangeRoom.m(Color("4d5359")), false)
	for y in [HIGH + 0.007, HIGH + 0.153]:
		BrigKit.box(h, x, Vector3(W * 2.0 - 0.30, 0.014, 0.154), Vector3(0, y, -0.126), bare)
	BrigKit.box(h, x, Vector3(W * 2.0 - 0.30, 0.132, 0.014), Vector3(0, HIGH + 0.080, -0.126), bare.darkened(0.2))
	for s in [-1.0, 1.0]:
		for u in [-1.0, 1.0]:
			_bolt(h, x * Vector3(s * POST + u * 0.045, HIGH - 0.09, -0.211))
	# One of its plates is up, a strip of packing behind it.
	var skin := MemorialRoom.FRAME
	BrigKit.box(h, x, Vector3(0.08, 2.5, 0.155), Vector3(-W + 0.10, 1.5, -0.1255), Color("4a3a28"))
	BrigKit.plate(h, x, [Vector2(-W, 0.30), Vector2(-POST + 0.07, 0.30), Vector2(-POST + 0.07, 2.96), Vector2(-W + 0.14, 2.96), Vector2(-W, 2.82)], -0.217, 0.026, skin)
	for y in [0.44, 1.34, 2.24, 2.82]:
		_bolt(h, x * Vector3(-POST, y, -0.236))
		_bolt(h, x * Vector3(-W + 0.14, y if y < 2.8 else 2.72, -0.236))
	# The next one leans beyond the other post, and a smaller one on it.
	_leaning(h, Vector3(MemorialRoom.DOOR_X + 1.78, 0.004, x.origin.z - 0.054), 0.12, [[0.46, 2.30, 0.0, skin], [0.40, 1.50, 0.02, MemorialRoom.PALE.darkened(0.15)]])
	# The door, shored: two rails across the posts, a board on them.
	# (one end on that plate, the other on packing as thick)
	for y in [0.86, 1.98]:
		BrigKit.box(h, x, Vector3(POST * 2.0 + 0.20, 0.15, 0.045), Vector3(0, y, -0.2535), TRIM)
		BrigKit.box(h, x, Vector3(POST * 2.0 + 0.20, 0.025, 0.070), Vector3(0, y + 0.0875, -0.266), TRIM.lightened(0.1))
		BrigKit.box(h, x, Vector3(0.12, 0.13, 0.028), Vector3(POST, y, -0.217), Color("4a3a28"))
		for s in [-1.0, 1.0]:
			_bolt(h, x * Vector3(s * POST, y, -0.284), 0.022)
	BrigKit.box(h, x, Vector3(1.46, 0.30, 0.020), Vector3(0, 1.52, -0.298), DARK)
	RoomDressing._box(root, Vector3(1.38, 0.21, 0.014), x * Vector3(0, 1.52, -0.315), HangarBay.hazard())
	for s in [-1.0, 1.0]:
		BrigKit.box(h, x, Vector3(0.045, 0.945, 0.024), Vector3(s * 0.60, 1.432, -0.276), TRIM)
	# The first of the niches: two on two bearers, a third on them.
	var stack := Transform3D(Basis(Vector3.UP, 0.10), NICHES)
	for s in [-1.0, 1.0]:
		BrigKit.box(h, stack, Vector3(0.62, 0.08, 0.08), Vector3(0, 0.04, s * 0.16), Color("4a3a28"))
	_niche(h, stack * Transform3D(Basis.IDENTITY, Vector3(0, 0.08, 0)))
	_niche(h, stack * Transform3D(Basis(Vector3.UP, -0.07), Vector3(0.01, 0.604, 0.01)))
	# What's cut so far of the plates with their names.
	var bench := Transform3D(Basis.IDENTITY, SET_OUT)
	trestles(h, bench)
	var brass := MemorialWall.BRASS
	for k in 5:
		BrigKit.box(h, bench, Vector3(MemorialWall.PLATE.x * 0.62, 0.005, MemorialWall.PLATE.y), Vector3(0.22 + 0.006 * sin(k * 2.1), BENCH + 0.0025 + 0.005 * k, -0.06 + 0.005 * cos(k * 3.3)), brass, Basis(Vector3.UP, 0.05 * sin(k * 1.9)))
	h.done(root)
	ShipShade.lay(root, ShipShade.under(stack, Vector2(0.62, 0.50)) + ShipShade.under(bench, Vector2(0.9, 0.5), 0.35) + ShipShade.under(Transform3D(Basis.IDENTITY, Vector3(MemorialRoom.DOOR_X, 0, x.origin.z - 0.14)), Vector2(3.2, 0.2)))
	_block(boxes, NICHES, Vector3(0.62, 0, 0.56), 0.10)
	_block(boxes, SET_OUT, Vector3(1.06, 0, 0.62))
	_block(boxes, Vector3(MemorialRoom.DOOR_X, 0, x.origin.z - 0.14), Vector3(W * 2.0, 0, 0.36))
	_block(boxes, Vector3(MemorialRoom.DOOR_X + 1.78, 0, x.origin.z - 0.20), Vector3(0.50, 0, 0.40))


## One of them as it's made: an open steel box with a rim, standing on its side.
static func _niche(h: RangeKit.Heap, x: Transform3D) -> void:
	const S := MemorialRoom.SIZE
	const D := MemorialRoom.DEEP
	var col := MemorialRoom.WALL
	for s in [-1.0, 1.0]:
		BrigKit.box(h, x, Vector3(0.012, S + 0.024, D), Vector3(s * (S / 2.0 + 0.006), S / 2.0 + 0.012, 0), col)
		BrigKit.box(h, x, Vector3(S, 0.012, D), Vector3(0, S / 2.0 + 0.012 + s * (S / 2.0 + 0.006), 0), col.darkened(0.1))
	BrigKit.box(h, x, Vector3(S, S, 0.010), Vector3(0, S / 2.0 + 0.012, D / 2.0 - 0.005), col.darkened(0.25))
	h.add(MemorialRoom._bezel(), x * Transform3D(Basis(Vector3.UP, PI), Vector3(0, S / 2.0 + 0.012, -D / 2.0)), RangeRoom.m(MemorialRoom.FRAME))


# ================================================================ small makers

static func _bolt(h: RangeKit.Heap, at: Vector3, r := 0.017) -> void:
	var lie := Basis(Vector3.RIGHT, PI / 2.0)
	h.add(RangeKit.round_bar(r, 0.016, 6), Transform3D(lie, at), RangeRoom.m(Color("4d5359")), false)
	h.add(RangeKit.round_bar(r * 1.55, 0.004, 16), Transform3D(lie, at + Vector3(0, 0, 0.003)), RangeRoom.m(Color("15181b")), false)


## Where a cable has been cut or torn off at `at`, going `d`: its copper.
static func bare_end(h: RangeKit.Heap, at: Vector3, d: Vector3) -> void:
	var u := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
	for k in 4:
		var o := (u * 0.012).rotated(d, TAU * k / 4.0)
		RangeRoom.rod(h, at + o * 0.3, at + d * 0.05 + o * 1.4, 0.0022, RangeRoom.m(Color("b06a3a")), 5)


## Plates leant on a wall, `a` off upright: each flat on the one behind it, its
## foot on the deck. `at`: the middle of the wall's foot. A plate: width,
## height, how far along, colour.
static func _leaning(h: RangeKit.Heap, at: Vector3, a: float, plates: Array) -> void:
	const T := 0.03
	var up := Vector3(0, cos(a), sin(a))
	var out := Vector3(0, sin(a), -cos(a))
	var foot := at - Vector3(0, 0, float(plates[0][1]) * sin(a))
	for k in plates.size():
		var e: Array = plates[k]
		var off := (T + 0.001) * k
		h.add(ShipKit.box(Vector3(e[0], e[1], T)), Transform3D(Basis(Vector3.RIGHT, a), foot + Vector3(e[2], 0, 0) + out * (off + T / 2.0) + up * (float(e[1]) / 2.0 - off * tan(a))), RangeRoom.m(e[3]))


## A drum of cable, standing on its rim.
static func _drum(h: RangeKit.Heap, x: Transform3D, r: float, skin: Color) -> void:
	x = x.translated_local(Vector3(0, ShipShade.OVER, 0))      # (clear of the dark under it)
	var lie := Basis(Vector3.BACK, PI / 2.0)
	for s in [-1.0, 1.0]:
		h.add(RangeKit.round_bar(r, 0.035, 28), x * Transform3D(lie, Vector3(s * 0.19, r, 0)), RangeRoom.m(Color("5a4c38")))
		h.add(RangeKit.round_bar(r * 0.22, 0.05, 16), x * Transform3D(lie, Vector3(s * 0.20, r, 0)), RangeRoom.m(DARK))
	# (turn beside turn, dark in between)
	const TURNS := 14
	const STEPS := 5
	const SIDES := 28
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wire := 0.345 / TURNS
	for i in TURNS:
		for j in STEPS:
			var b := PI * j / (STEPS - 1)
			for k in SIDES + 1:
				var a := TAU * k / SIDES
				var o := Vector3(0, cos(a), sin(a))
				st.set_color(Color.WHITE * (0.30 + 0.70 * sin(b)))
				st.set_normal((o * sin(b) - Vector3(cos(b), 0, 0)).normalized())
				st.add_vertex(Vector3(-0.1725 + wire * (i + 0.5) - cos(b) * wire * 0.5, r, 0) + o * (r * 0.72 + sin(b) * wire * 0.5))
	for i in TURNS * STEPS - 1:
		for k in SIDES:
			var q := i * (SIDES + 1) + k
			for v in [q, q + SIDES + 1, q + 1, q + 1, q + SIDES + 1, q + SIDES + 2]:
				st.add_index(v)
	h.add(st.commit(), x, RangeRoom.m(skin.lightened(0.04)))


## Short upright bars side by side in one housing.
static func row(n: int, bar: Vector2, step: float, col: Color, energy: float, o := {}) -> ArrayMesh:
	var list := []
	for i in n:
		list.append([Vector2((i - (n - 1) / 2.0) * step, 0), bar])
	return LampKit.lamp(Vector2(n * step + 0.03, bar.y + 0.05), list, col, energy, o)


## A work lamp on three legs: its head a row of short bars.
static func work_lamp(root: Node3D, at: Vector3, to: Vector3, mask: int, power: float) -> void:
	root.set_meta("at", root.get_meta("at", []) + [at])
	var h := RangeKit.Heap.new([])
	const UP := 1.62
	var steel := RangeRoom.m(Color("3a3f45"))
	for k in 3:
		var o := Vector3(0, 0, 0.34).rotated(Vector3.UP, TAU * k / 3.0)
		RangeRoom.rod(h, at + o + Vector3(0, 0.012, 0), at + Vector3(0, 0.62, 0), 0.012, steel, 8)
	RangeRoom.rod(h, at + Vector3(0, 0.5, 0), at + Vector3(0, UP - 0.055, 0), 0.017, steel, 10)
	RangeRoom.rod(h, at + Vector3(0, 0.58, 0), at + Vector3(0, 0.67, 0), 0.028, steel, 10)
	var head := at + Vector3(0, UP + 0.12, 0)
	var x := Transform3D(Basis.looking_at(to - head, Vector3.UP), head)
	var dark := RangeRoom.m(DARK)
	# (it hangs in a fork: the fork stands straight, the lamp tilts in it)
	var fork := Transform3D(Basis.looking_at((to - head) * Vector3(1, 0, 1), Vector3.UP), head)
	h.add(ShipKit.box(Vector3(0.452, 0.014, 0.034)), fork * Transform3D(Basis.IDENTITY, Vector3(0, -0.168, 0.02)), steel, false)
	for s in [-1.0, 1.0]:
		h.add(ShipKit.box(Vector3(0.012, 0.196, 0.034)), fork * Transform3D(Basis.IDENTITY, Vector3(s * 0.220, -0.070, 0.02)), steel, false)
		RangeRoom.rod(h, x * Vector3(s * 0.196, 0, 0.02), x * Vector3(s * 0.242, 0, 0.02), 0.019, dark, 12)
	h.add(ShipKit.box(Vector3(0.40, 0.24, 0.07)), x * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.02)), RangeRoom.m(YELLOW))
	h.add(row(5, Vector2(0.040, 0.15), 0.066, Color("fff0d8"), 2.2, {"high": 0.03, "throw": 0.0}), x * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, -0.014)), null, false)
	for s in [-1.0, 1.0]:
		h.add(ShipKit.box(Vector3(0.40, 0.012, 0.05)), x * Transform3D(Basis.IDENTITY, Vector3(0, s * 0.048, -0.065)), dark, false)
		h.add(ShipKit.box(Vector3(0.014, 0.012, 0.04)), x * Transform3D(Basis.IDENTITY, Vector3(-0.193, s * 0.048, -0.030)), dark, false)
		h.add(ShipKit.box(Vector3(0.014, 0.012, 0.04)), x * Transform3D(Basis.IDENTITY, Vector3(0.193, s * 0.048, -0.030)), dark, false)
	# its back: cooling fins, the switch box with its cable, a handle on top
	h.add(ShipKit.box(Vector3(0.350, 0.190, 0.006)), x * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.057)), dark, false)
	for k in 13:
		if absf(k - 6.0) > 1.0:
			h.add(ShipKit.box(Vector3(0.007, 0.176, 0.034)), x * Transform3D(Basis.IDENTITY, Vector3((k - 6.0) * 0.027, 0, 0.076)), dark, false)
	h.add(ShipKit.box(Vector3(0.066, 0.110, 0.046)), x * Transform3D(Basis.IDENTITY, Vector3(0, 0.010, 0.082)), steel, false)
	h.add(ShipKit.box(Vector3(0.020, 0.030, 0.008)), x * Transform3D(Basis.IDENTITY, Vector3(0, 0.030, 0.108)), RangeRoom.m(YELLOW), false)
	for s in [-1.0, 1.0]:
		RangeRoom.rod(h, x * Vector3(s * 0.085, 0.118, 0.02), x * Vector3(s * 0.085, 0.158, 0.02), 0.008, steel, 8)
	RangeRoom.rod(h, x * Vector3(-0.093, 0.158, 0.02), x * Vector3(0.093, 0.158, 0.02), 0.011, dark, 10)
	var from := x * Vector3(0, -0.044, 0.084)
	var down := at + Vector3(0, UP - 0.30, 0) + fork.basis.z * 0.030
	var last := from
	for k in range(1, 9):
		var t := k / 8.0
		var p := from.bezier_interpolate(from - Vector3(0, 0.10, 0) + fork.basis.z * 0.05, down + Vector3(0, 0.12, 0), down, t)
		RangeRoom.rod(h, last, p, 0.006, dark, 6)
		last = p
	RangeRoom.rod(h, down, down - Vector3(0, 0.34, 0), 0.006, dark, 6)
	var tie := at + Vector3(0, UP - 0.34, 0) + fork.basis.z * 0.008
	RangeRoom.rod(h, tie - Vector3(0, 0.008, 0), tie + Vector3(0, 0.008, 0), 0.032, dark, 10)
	# the battery it runs off, strapped to the pole
	var pack := Transform3D(fork.basis, at + Vector3(0, 0.865, 0) + fork.basis.z * 0.052)
	h.add(ShipKit.box(Vector3(0.130, 0.170, 0.070)), pack, RangeRoom.m(YELLOW))
	h.add(ShipKit.box(Vector3(0.134, 0.030, 0.074)), pack * Transform3D(Basis.IDENTITY, Vector3(0, 0.074, 0)), dark, false)
	h.add(ShipKit.box(Vector3(0.080, 0.062, 0.004)), pack * Transform3D(Basis.IDENTITY, Vector3(0, -0.018, 0.036)), steel, false)
	for y in [-0.050, 0.045]:
		RangeRoom.rod(h, pack * Vector3(0, y - 0.009, -0.052), pack * Vector3(0, y + 0.009, -0.052), 0.024, dark, 10)
	RangeRoom.rod(h, down - Vector3(0, 0.34, 0), down - Vector3(0, 0.37, 0), 0.011, dark, 8)
	h.done(root)
	var l := ShipKit.spot(root, x * Vector3(0, 0, -0.08), to, Color("ffe6c0"), power, 46.0, 6.5, false)
	l.light_cull_mask = mask
