class_name WorksSite
extends RefCounted
## What stands in a room's place until it's built (Works): plates bolted over the
## firing range's door, bare studs and stacked plates where the brig's front
## goes, and the wreck of the mess hall (MessWreck). Made the first time they're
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
		"brig":
			_swap(info, "brig", shut)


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
		for e in ([[Vector3(-8.25, 0, RangeRoom.BACK - 1.55), Vector3(-6.4, 1.2, RangeRoom.BACK)], [Vector3(-3.28, 0, RangeRoom.BACK - 0.55), Vector3(-5.4, 1.2, RangeRoom.BACK)]] if id == "range"
				else [[Vector3(BrigRoom.DOOR_X - 3.25, 0, ShipDecks.HG_BACK - 2.7), Vector3(BrigRoom.DOOR_X - 1.2, 1.4, ShipDecks.HG_BACK)], [Vector3(BrigRoom.DOOR_X + 3.75, 0, ShipDecks.HG_BACK - 2.9), Vector3(BrigRoom.DOOR_X + 1.0, 1.6, ShipDecks.HG_BACK)]]):
			work_lamp(l, e[0], e[1], 1 << (layer - 1), 4.0)
		RoomDressing._set_layer(l, layer)
	if l != null:
		l.visible = on
		stands(info, l, Transform3D.IDENTITY, on)


## The work lamps' feet are in your way while they stand there.
static func stands(info: Dictionary, lights: Node3D, x: Transform3D, on: bool) -> void:
	if not lights.has_meta("boxes"):
		var made := []
		for at: Vector3 in lights.get_meta("at", []):
			_block(made, x * at, Vector3(0.5, 0, 0.5))
		lights.set_meta("boxes", made)
	for b: Array in lights.get_meta("boxes"):
		_drop(info.boxes, b)
		if on:
			info.boxes.append(b)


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
			(info.brig_whole as Node3D).get_parent().add_child(site)
			_brig(site, info.brig_boxes)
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

static func _range(root: Node3D, boxes: Array) -> void:
	var h := RangeKit.Heap.new([])
	var x := Transform3D(Basis.IDENTITY, Vector3(RangeRoom.DOOR_X, 0, RangeRoom.BACK - 0.20))
	# Three old plates over the opening, one lapped over the next.
	for e in [[[[-1.12, 0.03], [1.14, 0.05], [1.14, 0.88], [1.02, 1.00], [-1.12, 0.97]], -0.055, PLATE], [[[-1.16, 0.90], [1.10, 0.93], [1.10, 1.80], [-1.05, 1.83], [-1.16, 1.72]], -0.075, WORN],
			[[[-1.10, 1.74], [1.15, 1.71], [1.15, 2.72], [-1.10, 2.72]], -0.055, PLATE.darkened(0.12)]]:
		var pts := (e[0] as Array).map(func(p: Array) -> Vector2: return Vector2(p[0], p[1]))
		BrigKit.plate(h, x, pts, e[1], 0.022, e[2])
		for p: Vector2 in pts:
			var q := p + Vector2(-signf(p.x) * 0.07, 0.07 if p.y < pts[2].y - 0.3 else -0.07)
			_bolt(h, x * Vector3(q.x, q.y, float(e[1]) - 0.014))
	# Two struts across, welded where they meet.
	for s in [-1.0, 1.0]:
		var a := Vector3(-1.18 * s, 0.32, -0.112 - 0.028 * (s + 1.0))
		var b := Vector3(1.18 * s, 2.44, a.z)
		var d := (b - a).normalized()
		var turn := Basis(d, Vector3(-d.y, d.x, 0), Vector3.BACK)
		BrigKit.box(h, x, Vector3(a.distance_to(b), 0.13, 0.045), (a + b) / 2.0, TRIM, turn)
		BrigKit.box(h, x, Vector3(a.distance_to(b), 0.022, 0.03), (a + b) / 2.0 + turn.y * 0.054 + Vector3(0, 0, -0.030), TRIM.lightened(0.12), turn)
		for k in [a, b]:
			_bolt(h, x * (k + d * (0.09 if k == a else -0.09) + Vector3(0, 0, -0.026)), 0.022)
	RoomDressing._box(root, Vector3(1.30, 0.20, 0.018), x * Vector3(0.0, 1.38, -0.215), HangarBay.hazard())
	BrigKit.box(h, x, Vector3(1.38, 0.28, 0.02), Vector3(0, 1.38, -0.198), DARK)
	# Plates for the walls in there, against the wall; a drum of cable.
	for k in 3:
		var lean := Basis(Vector3.RIGHT, 0.14 + 0.012 * k)
		h.add(ShipKit.box(Vector3(1.12 - 0.09 * k, 1.62 - 0.17 * k, 0.03)), Transform3D(Basis(Vector3.UP, 0.02 * k) * lean, Vector3(-8.32 + 0.07 * k, 0.80 - 0.085 * k, RangeRoom.BACK - 0.36 - 0.05 * k)), RangeRoom.m([PLATE, WORN, PLATE.lightened(0.08)][k]))
	_drum(h, Transform3D(Basis(Vector3.UP, 0.35), Vector3(-7.42, 0, RangeRoom.BACK - 0.62)), 0.30, Color("6a3f22"))
	_bin(h, Transform3D(Basis(Vector3.UP, 0.06), Vector3(-4.22, 0, RangeRoom.BACK - 0.68)))
	h.done(root)
	var spots: Array = []
	for e in [[Vector3(-8.32, 0, RangeRoom.BACK - 0.34), Vector2(1.15, 0.42)], [Vector3(-7.42, 0, RangeRoom.BACK - 0.62), Vector2(0.5, 0.5)], [Vector3(-4.22, 0, RangeRoom.BACK - 0.68), Vector2(1.28, 0.9)], [Vector3(RangeRoom.DOOR_X, 0, RangeRoom.BACK - 0.24), Vector2(2.3, 0.2)]]:
		spots.append_array(ShipShade.under(Transform3D(Basis.IDENTITY, e[0]), e[1]))
	ShipShade.lay(root, spots)
	_block(boxes, Vector3(-8.32, 0, RangeRoom.BACK - 0.36), Vector3(1.2, 0, 0.7))
	_block(boxes, Vector3(-7.42, 0, RangeRoom.BACK - 0.62), Vector3(0.6, 0, 0.6))
	_block(boxes, Vector3(-4.22, 0, RangeRoom.BACK - 0.68), Vector3(1.3, 0, 0.95), 0.06)
	_block(boxes, Vector3(RangeRoom.DOOR_X, 0, RangeRoom.BACK - 0.1), Vector3(2.4, 0, 0.4))


## The open bin the wrecks come aboard in.
static func _bin(h: RangeKit.Heap, x: Transform3D) -> void:
	const W := 1.22
	const D := 0.84
	const H := 0.62
	const FLOOR := 0.11
	BrigKit.box(h, x, Vector3(W, 0.03, D), Vector3(0, FLOOR, 0), DARK)
	for s in [-1.0, 1.0]:
		BrigKit.box(h, x, Vector3(0.10, FLOOR, D - 0.06), Vector3(s * W * 0.34, FLOOR / 2.0, 0), DARK)
		BrigKit.box(h, x, Vector3(W, H, 0.025), Vector3(0, FLOOR + H / 2.0, s * D / 2.0), WORN)
		BrigKit.box(h, x, Vector3(0.025, H, D), Vector3(s * W / 2.0, FLOOR + H / 2.0, 0), WORN)
		BrigKit.box(h, x, Vector3(W + 0.09, 0.05, 0.06), Vector3(0, FLOOR + H, s * D / 2.0), TRIM)
		BrigKit.box(h, x, Vector3(0.06, 0.05, D + 0.09), Vector3(s * W / 2.0, FLOOR + H, 0), TRIM)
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
	n.transform = Transform3D(Basis(Vector3.UP, 0.06), Vector3(-4.22, 0, RangeRoom.BACK - 0.68))
	if many <= 0:
		return
	var rig := DroidRig.create(false)
	site.add_child(rig)
	var parts := DroidWreck.cut(rig)
	# piece, its middle in the bin, the way it's turned
	var lie := [["body", Vector3(-0.20, 0.36, 0.05), Vector3(1.35, 0.4, 0.1)], ["head", Vector3(0.36, 0.55, -0.14), Vector3(0.5, 2.6, 0.3)], ["r_leg", Vector3(0.18, 0.42, 0.18), Vector3(1.5, 1.3, 0.0)],
		["l_shin", Vector3(0.12, 0.60, -0.02), Vector3(0.7, 1.9, 0.5)], ["r_arm", Vector3(-0.36, 0.62, -0.18), Vector3(1.2, 1.5, 0.4)], ["l_fore", Vector3(0.40, 0.72, 0.16), Vector3(0.35, 0.7, 0.3)]]
	if many > 1:
		lie.append_array([["body", Vector3(0.16, 0.72, 0.04), Vector3(1.75, 1.75, 0.2)], ["head", Vector3(-0.30, 0.80, 0.14), Vector3(0.2, 3.6, 0.35)], ["l_leg", Vector3(-0.12, 0.78, -0.22), Vector3(1.35, 1.45, 0.2)],
			["r_shin", Vector3(0.46, 0.84, -0.10), Vector3(0.45, 2.4, 0.5)], ["l_arm", Vector3(-0.42, 0.78, -0.02), Vector3(0.9, 0.4, 0.8)]])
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
	var w := BrigRoom.FRONT_W
	const TALL := 3.92                   # (up to the cable trays)
	const HOLE := 1.24
	var bare := Color("565d64")
	# The wall behind, in primer, with the seams of its plates.
	BrigKit.box(h, x, Vector3(w * 2.0, TALL, 0.02), Vector3(0, TALL / 2.0, 0.0), Color("5a4a40"))
	BrigKit.box(h, x, Vector3(w * 2.0, 0.03, 0.03), Vector3(0, 1.95, -0.005), DARK, Basis.IDENTITY, false)
	# Rails and studs. (A stud: two flanges and the web between them.)
	for y in [0.05, 3.02, TALL - 0.05]:
		if y > 1.0:
			BrigKit.box(h, x, Vector3(w * 2.0, 0.10, 0.17), Vector3(0, y, -0.10), bare)
		else:
			for s in [-1.0, 1.0]:
				BrigKit.box(h, x, Vector3(w - HOLE, 0.10, 0.17), Vector3(s * (w + HOLE) / 2.0, y, -0.10), bare)
	for k in 10:
		var sx := lerpf(-w + 0.05, w - 0.05, k / 9.0)
		var y0 := 0.1 if absf(sx) > HOLE else 3.02
		for f in [-0.025, -0.175]:
			BrigKit.box(h, x, Vector3(0.09, TALL - 0.05 - y0, 0.012), Vector3(sx, (TALL + y0) / 2.0, f), bare)
		BrigKit.box(h, x, Vector3(0.012, TALL - 0.05 - y0, 0.15), Vector3(sx, (TALL + y0) / 2.0, -0.10), bare.darkened(0.2))
	# Pipe and cable through them.
	for e in [[2.10, 0.030, Color("7b4a2c")], [2.24, 0.022, Color("454d53")], [3.46, 0.045, Color("454d53")]]:
		var y: float = e[0]
		if y < 3.0:
			for s in [-1.0, 1.0]:
				BrigKit.rod(h, x, Vector3(s * w, y, -0.10), Vector3(s * (HOLE + 0.14), y, -0.10), e[1], e[2])
				BrigKit.rod(h, x, Vector3(s * (HOLE + 0.14), y, -0.10), Vector3(s * (HOLE + 0.14), 3.0, -0.10), e[1], e[2])
		else:
			BrigKit.rod(h, x, Vector3(-w, y, -0.10), Vector3(w, y, -0.10), e[1], e[2])
	for e in [[-1.52, 3.9, 1.9, 0], [2.15, 3.9, 0.95, 1], [2.30, 3.9, 1.25, 2]]:
		var pts := PackedVector3Array()
		for i in 15:
			var t := i / 14.0
			pts.append(x * Vector3(float(e[0]) + 0.10 * sin(t * 4.0) + 0.05 * t, lerpf(e[1], e[2], t), -0.21 - 0.07 * sin(t * PI) - 0.02 * t))
		h.add(RangeKit.cable(pts, 0.012), Transform3D.IDENTITY, RangeRoom.m([Color("17191c"), Color("6a5524"), Color("5a2a1c")][e[3]]))
	# The plates that are up already, with their bolts.
	for e in [[-w, -2.05, 0.02, 2.96, PLATE], [-2.03, -HOLE, 0.02, 2.96, PLATE.darkened(0.08)], [-w, -1.75, 3.05, 3.84, PLATE.lightened(0.05)]]:
		var a := Vector2(e[0], e[2])
		var b := Vector2(e[1], e[3])
		BrigKit.plate(h, x, [a, Vector2(b.x, a.y), Vector2(b.x, b.y - 0.12), Vector2(b.x - 0.12, b.y), Vector2(a.x, b.y)], -0.195, 0.024, e[4])
		var up := maxi(2, roundi((b.y - a.y) / 0.7))
		for i in up:
			for sx in [a.x + 0.08, b.x - 0.08]:
				_bolt(h, x * Vector3(sx, lerpf(a.y + 0.14, b.y - 0.22, i / float(up - 1)), -0.212))
	# The door: shored, a board across it.
	for y in [0.62, 2.02]:
		BrigKit.box(h, x, Vector3(HOLE * 2.0 + 0.5, 0.17, 0.05), Vector3(0, y, -0.30), TRIM)
		BrigKit.box(h, x, Vector3(HOLE * 2.0 + 0.5, 0.03, 0.09), Vector3(0, y + 0.085, -0.31), TRIM.lightened(0.1))
		for s in [-1.0, 1.0]:
			_bolt(h, x * Vector3(s * (HOLE + 0.17), y, -0.328), 0.024)
	BrigKit.box(h, x, Vector3(1.62, 0.32, 0.022), Vector3(0, 1.32, -0.335), DARK)
	RoomDressing._box(root, Vector3(1.52, 0.22, 0.016), x * Vector3(0, 1.32, -0.352), HangarBay.hazard())
	for s in [-1.0, 1.0]:
		BrigKit.box(h, x, Vector3(0.05, 1.42, 0.03), Vector3(s * 0.62, 1.32, -0.318), TRIM)
	# A stack of plates on two bearers, one leaning, a drum, a crate.
	var stack := Transform3D(Basis(Vector3.UP, -0.05), Vector3(BrigRoom.DOOR_X + 2.72, 0, ShipDecks.HG_BACK - 1.12))
	for s in [-1.0, 1.0]:
		BrigKit.box(h, stack, Vector3(0.10, 0.10, 1.0), Vector3(s * 0.62, 0.05, 0), Color("4a3a28"))
	for k in 6:
		BrigKit.box(h, stack, Vector3(1.86, 0.035, 0.98), Vector3(0.03 * sin(k * 2.3), 0.118 + 0.040 * k, 0.03 * cos(k * 1.7)), [PLATE, WORN, PLATE.lightened(0.06)][k % 3], Basis(Vector3.UP, 0.02 * sin(k * 3.1)))
	for k in 2:
		h.add(ShipKit.box(Vector3(1.05, 1.95 - 0.2 * k, 0.03)), Transform3D(Basis(Vector3.RIGHT, 0.13 + 0.014 * k), Vector3(BrigRoom.DOOR_X + 2.36 + 0.16 * k, 0.965 - 0.10 * k, ShipDecks.HG_BACK - 0.50 - 0.05 * k)), RangeRoom.m([PLATE, WORN][k]))
	_drum(h, Transform3D(Basis(Vector3.UP, -0.5), Vector3(BrigRoom.DOOR_X - 3.12, 0, ShipDecks.HG_BACK - 1.42)), 0.38, Color("17191c"))
	h.done(root)
	var crate := FieldProps.model("half_cargo_crate", "", Color(0.9, 0.9, 0.92))
	if crate != null:
		root.add_child(crate)
		var size := EnvProps.size_of(crate)
		crate.scale *= 0.62 / maxf(0.1, size.y)
		crate.position = Vector3(BrigRoom.DOOR_X - 2.98, 0, ShipDecks.HG_BACK - 0.70)
		crate.rotation.y = 0.14
	ShipShade.lay(root, ShipShade.under(stack, Vector2(1.86, 0.98)) + ShipShade.under(Transform3D(Basis.IDENTITY, Vector3(BrigRoom.DOOR_X - 3.12, 0, ShipDecks.HG_BACK - 1.42)), Vector2(0.7, 0.7)) + ShipShade.under(Transform3D(Basis(Vector3.UP, 0.14), Vector3(BrigRoom.DOOR_X - 2.98, 0, ShipDecks.HG_BACK - 0.70)), Vector2(0.85, 0.7)))
	_block(boxes, stack.origin, Vector3(1.95, 0, 1.15))
	_block(boxes, Vector3(BrigRoom.DOOR_X - 3.0, 0, ShipDecks.HG_BACK - 0.95), Vector3(1.35, 0, 1.5))


# ================================================================ small makers

static func _bolt(h: RangeKit.Heap, at: Vector3, r := 0.017) -> void:
	h.add(RangeKit.round_bar(r, 0.016, 6), Transform3D(Basis(Vector3.RIGHT, PI / 2.0), at), RangeRoom.m(Color("7b8188")), false)


## A drum of cable, standing on its rim.
static func _drum(h: RangeKit.Heap, x: Transform3D, r: float, skin: Color) -> void:
	var lie := Basis(Vector3.BACK, PI / 2.0)
	for s in [-1.0, 1.0]:
		h.add(RangeKit.round_bar(r, 0.035, 28), x * Transform3D(lie, Vector3(s * 0.19, r, 0)), RangeRoom.m(Color("5a4c38")))
		h.add(RangeKit.round_bar(r * 0.22, 0.05, 16), x * Transform3D(lie, Vector3(s * 0.20, r, 0)), RangeRoom.m(DARK))
	for k in 11:
		h.add(RangeKit.round_bar(r * 0.72 + 0.006 * (k % 2), 0.031, 24), x * Transform3D(lie, Vector3(-0.155 + 0.031 * k, r, 0)), RangeRoom.m(skin.lightened(0.05 * (k % 2))))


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
	RangeRoom.rod(h, at + Vector3(0, 0.5, 0), at + Vector3(0, UP, 0), 0.017, steel, 10)
	var head := at + Vector3(0, UP + 0.12, 0)
	var x := Transform3D(Basis.looking_at(to - head, Vector3.UP), head)
	h.add(ShipKit.box(Vector3(0.40, 0.24, 0.07)), x * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.02)), RangeRoom.m(YELLOW))
	h.add(row(5, Vector2(0.040, 0.15), 0.066, Color("fff0d8"), 2.2, {"high": 0.03, "throw": 0.0}), x * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, -0.014)), null, false)
	for s in [-1.0, 1.0]:
		h.add(ShipKit.box(Vector3(0.40, 0.012, 0.05)), x * Transform3D(Basis.IDENTITY, Vector3(0, s * 0.048, -0.065)), RangeRoom.m(DARK), false)
		h.add(ShipKit.box(Vector3(0.014, 0.012, 0.04)), x * Transform3D(Basis.IDENTITY, Vector3(-0.193, s * 0.048, -0.030)), RangeRoom.m(DARK), false)
		h.add(ShipKit.box(Vector3(0.014, 0.012, 0.04)), x * Transform3D(Basis.IDENTITY, Vector3(0.193, s * 0.048, -0.030)), RangeRoom.m(DARK), false)
		h.add(ShipKit.box(Vector3(0.014, 0.30, 0.03)), x * Transform3D(Basis.IDENTITY, Vector3(s * 0.215, -0.04, 0.02)), steel, false)
	h.done(root)
	var l := ShipKit.spot(root, x * Vector3(0, 0, -0.08), to, Color("ffe6c0"), power, 46.0, 6.5, false)
	l.light_cull_mask = mask
