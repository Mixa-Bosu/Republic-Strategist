class_name BrigRoom
extends RefCounted
## The brig, behind the hangar's back wall to the left of the lift: a passage
## with the scanner in it, then a round room (eight sides) with seven cells, and
## in the middle the platform the detachment commander works the doors from, one
## console to a cell. In the hangar's own space, on its own light layer.
##
## This is what stands still. What the cells do is BrigCells': it gets a row for
## each of them (`cells`).

const DOOR_X := 12.6
const DOOR_W := 1.8
const DOOR_H := 2.6
const Z0 := ShipDecks.HG_BACK + 0.4             # where the passage begins
const LAYER := 7

const R := 5.2                                  # from the middle to each side
const MID := Vector3(DOOR_X, 0, ShipDecks.HG_BACK + 9.7)
const HALF := 1.6                               # half the passage
const TALL := 3.2                               # the walls
const TOP := 4.5                                # the ceiling's flat middle...
const INNER := 3.9                              # ...as far out as this
const SIDE := 3.5
## Each cell's side of the room: 0 is straight ahead as you come in, 90 on your
## left. Cell 1 is by the door on your left, 4 opposite it.
const ANGLES := [135.0, 90.0, 45.0, 0.0, -45.0, -90.0, -135.0]

const DECK_R := 2.3                             # the platform
const HIGH := 0.42
const STEP := 0.30
const STEPS_W := 0.75
const INSIDE := 1.18                            # from its middle to a desk's edge
const DESK_HALF := 22.4                         # degrees to either side of a console
const RING_Y := 3.0                             # the lamps over it
const SILL := 0.058                             # how high a cell's floor is
const STAND := 1.55                             # how far behind his shield a prisoner stands
const FRONT_W := 3.55                           # half of the armoured front in the hangar

static var tall := false                        # the one you walk in has its second floor (BrigUpper)


## The frame that looks out from the middle of a room at `mid`: +z is outward.
static func out(a: float, r := 0.0, y := 0.0, mid := MID) -> Transform3D:
	var t := deg_to_rad(a)
	return Transform3D(Basis(Vector3.UP, t), mid + Vector3(sin(t) * r, y, cos(t) * r))


## Which side a cell's bunk is on (-1: at its -x).
static func bunk(i: int) -> float:
	return -1.0 if i % 2 else 1.0


## How high the brig's floor is off the hangar's deck at (x, z): the platform and
## its two steps, the cells, and with a second floor the stairs and the gallery. `y`: how high
## whoever asks stands, for you and those who go up and down with you; the crew
## always know which floor they're on by where they are (BrigUpper.floor_at).
static func floor_at(p: Vector2, y := INF, two := tall) -> float:
	var q := p - Vector2(MID.x, MID.z)
	var r := q.length()
	if two and r > DECK_R + 1.0 and q.y > BrigUpper.BACK_Z - 0.2:
		var h := BrigUpper.floor_at(q, y)
		if not is_nan(h):
			return h
	if r > DECK_R + 0.7:
		return SILL if y != INF and in_cell(q, R, ANGLES) else 0.0
	if r <= DECK_R + 0.04:
		return HIGH
	if absf(q.x) > STEPS_W or q.y > 0.0:
		return 0.0
	for k in [1, 2]:
		if -q.y <= DECK_R + 0.04 + k * STEP:
			return HIGH * (1.0 - k / 3.0)
	return 0.0


## Is it inside one of the cells that stand `r` metres out? (from the middle)
static func in_cell(q: Vector2, r: float, angles: Array) -> bool:
	var far := q.length() - r
	return far > 0.16 and far < 3.3 and angles.any(func(a: float) -> bool:
		var c := q.rotated(deg_to_rad(a))
		return absf(c.x) < 1.4 and c.y - r > 0.16 and c.y - r < 3.0)


## Your own console: at the platform's foot, left of its steps. Its frame, +z away
## from you as you stand at it.
static func command(mid := MID) -> Transform3D:
	return Transform3D(Basis.IDENTITY, mid + Vector3(1.30, 0, -2.36))


## Is this place on the hangar's deck in there? (The lift's car is behind the same
## wall, beside the passage.)
static func has(p: Vector3) -> bool:
	return p.z > ShipDecks.HG_BACK + 0.2 and p.x > (DOOR_X - HALF - 0.6 if p.z < ShipDecks.HG_BACK + 2.6 else ReactorRoom.X.y + 1.5)


# ================================================================ the front, in the hangar

## Armour round the door, its lamps and its status board. info gets brig_front:
## the paint of its lamps and the board's lines (BrigCells).
static func front(root: Node3D, info: Dictionary) -> void:
	var z := ShipDecks.HG_BACK - 0.16
	var h := RangeKit.Heap.new([])
	var x := Transform3D(Basis.IDENTITY, Vector3(DOOR_X, 0, z))
	var state := BrigKit.glow(BrigKit.HOT, 1.3)
	var steel := Color("3b444f")
	var w := FRONT_W
	var tall := 5.9
	var hole := 1.27                     # (the door's own casing shows inside it)
	var over := 2.98
	for s in [-1.0, 1.0]:
		BrigKit.plate(h, x, [Vector2(s * hole, 0), Vector2(s * hole, over - 0.34), Vector2(s * (hole - 0.34), over), Vector2(s * (hole - 0.34), tall), Vector2(s * (w - 0.8), tall), Vector2(s * w, tall - 0.8), Vector2(s * w, 0)], -0.14, 0.28, steel)
		# a pier down each side, set forward, its foot striped
		var px: float = s * 2.72
		BrigKit.box(h, x, Vector3(0.98, 4.9, 0.30), Vector3(px, 2.45, -0.40), BrigKit.PLATE)
		BrigKit.box(h, x, Vector3(1.10, 0.34, 0.42), Vector3(px, 0.17, -0.38), BrigKit.DARK)
		BrigKit.box(h, x, Vector3(1.10, 0.26, 0.42), Vector3(px, 4.98, -0.38), BrigKit.DARK)
		BrigKit.box(h, x, Vector3(1.02, 0.52, 0.31), Vector3(px, 4.30, -0.41), BrigKit.RED)
		BrigKit.box(h, x, Vector3(1.02, 0.10, 0.31), Vector3(px, 3.92, -0.41), BrigKit.RED)
		BrigKit.box(h, x, Vector3(0.20, 2.5, 0.05), Vector3(px, 2.45, -0.56), BrigKit.BLACK)
		BrigKit.lit(h, x, Vector3(0.07, 2.36, 0.03), Vector3(px, 2.45, -0.58), state)
		for y in [1.18, 2.45, 3.72]:
			BrigKit.box(h, x, Vector3(0.34, 0.10, 0.09), Vector3(px, y, -0.57), BrigKit.TRIM)
		RoomDressing._box(root, Vector3(1.0, 0.62, 0.05), x * Vector3(px, 0.68, -0.545), HangarBay.hazard())
		# a lamp in its cage on the pier's head
		BrigKit.box(h, x, Vector3(0.30, 0.05, 0.30), Vector3(px, 5.13, -0.38), BrigKit.BLACK)
		h.add(RangeKit.round_bar(0.085, 0.20, 16), x * Transform3D(Basis.IDENTITY, Vector3(px, 5.25, -0.38)), state, false)
		for k in 4:
			var o := Vector3(0.12, 0, 0).rotated(Vector3.UP, PI / 4.0 + k * PI / 2.0)
			BrigKit.rod(h, x, Vector3(px, 5.14, -0.38) + o, Vector3(px, 5.40, -0.38) + o * 0.7, 0.012, BrigKit.TRIM, 6)
		h.add(RangeKit.round_bar(0.10, 0.03, 16), x * Transform3D(Basis.IDENTITY, Vector3(px, 5.40, -0.38)), BrigKit.m(BrigKit.TRIM), false)
		# the cut in the doorway's own edge
		BrigKit.box(h, x, Vector3(0.09, over - 0.36, 0.36), Vector3(s * (hole + 0.02), (over - 0.36) / 2.0, -0.16), BrigKit.TRIM)
		BrigKit.box(h, x, Vector3(0.09, 0.49, 0.36), Vector3(s * (hole - 0.155), over - 0.165, -0.16), BrigKit.TRIM, Basis(Vector3.BACK, s * PI / 4.0))
		for k in 4:
			h.add(RangeKit.round_bar(0.045, 0.05, 6), x * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(s * 1.78, 0.5 + k * 0.95, -0.29)), BrigKit.m(BrigKit.TRIM), false)
	# the lintel, with the name on it, and the louvres over that
	BrigKit.plate(h, x, [Vector2(-(hole - 0.34), over), Vector2(hole - 0.34, over), Vector2(hole - 0.34, tall), Vector2(-(hole - 0.34), tall)], -0.14, 0.28, steel)
	BrigKit.box(h, x, Vector3(1.90, 0.09, 0.36), Vector3(0, over + 0.02, -0.16), BrigKit.TRIM)
	BrigKit.plate(h, x, [Vector2(-1.95, 3.30), Vector2(1.95, 3.30), Vector2(2.18, 3.52), Vector2(2.18, 4.32), Vector2(1.95, 4.54), Vector2(-1.95, 4.54), Vector2(-2.18, 4.32), Vector2(-2.18, 3.52)], -0.38, 0.22, BrigKit.DARK)
	BrigKit.lit(h, x, Vector3(3.5, 0.035, 0.03), Vector3(0, 3.40, -0.495), state)
	for k in 4:
		var y := 4.80 + k * 0.22
		BrigKit.box(h, x, Vector3(3.5 - k * 0.12, 0.12, 0.12), Vector3(0, y, -0.32), BrigKit.PLATE, Basis(Vector3.RIGHT, 0.45))
		BrigKit.box(h, x, Vector3(3.5 - k * 0.12, 0.05, 0.02), Vector3(0, y - 0.10, -0.285), BrigKit.BLACK, Basis.IDENTITY, false)
	BrigKit.box(h, x, Vector3(w * 2.0 - 1.4, 0.16, 0.40), Vector3(0, tall - 0.02, -0.18), BrigKit.TRIM)
	var letters := ShipKit.board(root, "Board12", "BRIG", x * Vector3(0, 3.97, -0.50), 0.0, Color("ffb08a"), 2.35)
	letters.name = "BrigName"
	# the board beside the door
	BrigKit.box(h, x, Vector3(0.74, 1.10, 0.09), Vector3(-1.76, 1.72, -0.32), BrigKit.BLACK)
	BrigKit.box(h, x, Vector3(0.82, 0.07, 0.12), Vector3(-1.76, 2.30, -0.32), BrigKit.TRIM)
	BrigKit.box(h, x, Vector3(0.82, 0.07, 0.12), Vector3(-1.76, 1.14, -0.32), BrigKit.TRIM)
	var node := Node3D.new()
	node.name = "BrigFront"
	root.add_child(node)
	h.done(node)
	var pane := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.66, 0.98)
	pane.mesh = q
	pane.material_override = RoomDressing._emit(Color("0c1a26"), 1.0)
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(pane)
	pane.transform = x * Transform3D(Basis(Vector3.UP, PI), Vector3(-1.76, 1.72, -0.368))
	var lines := []
	for e in [["GUARDS", 2.12, 0.09, 0.7], ["0 / 2", 1.96, 0.19, 1.0], ["CELLS", 1.66, 0.09, 0.7], ["0 / 7", 1.50, 0.19, 1.0]]:
		var l := Label3D.new()
		l.text = e[0]
		l.font_size = 64
		l.pixel_size = float(e[2]) / 64.0
		l.outline_size = 0
		l.modulate = Color(0.62, 0.84, 1.0) * float(e[3])
		l.modulate.a = 1.0
		node.add_child(l)
		l.transform = x * Transform3D(Basis(Vector3.UP, PI), Vector3(-1.76, e[1], -0.374))
		lines.append(l)
	ShipKit.control(node, x * Vector3(1.72, 1.35, -0.30), 0.0, Color("7d8997"), BrigKit.HOT, 0, 11.0)
	info.brig_front = {"tint": state, "police": lines[1], "cells": lines[3]}
	# the deck before it
	var yellow := Models.mat(Color("c9a227"), 0.2, 0.7)
	for e in [[Vector3(4.2, 0.012, 0.10), Vector3(0, 0.008, -2.9)], [Vector3(0.10, 0.012, 2.4), Vector3(-2.1, 0.008, -1.7)], [Vector3(0.10, 0.012, 2.4), Vector3(2.1, 0.008, -1.7)]]:
		RoomDressing._box(root, e[0], x * (e[1] as Vector3), yellow)
	for s in [-1.0, 1.0]:
		RoomDressing._solid(info, Transform3D(Basis.IDENTITY, x * Vector3(s * (DOOR_W / 2.0 + w) / 2.0, 0, -0.18)), Vector3(w - DOOR_W / 2.0, 0, 0.78))


# ================================================================ the brig

## Everything behind that door, hidden until it opens. info gets: brig (its
## root), brig_door, brig_cells and brig_stops.
static func build(deck: Node3D, info: Dictionary) -> void:
	var root := Node3D.new()
	root.name = "Brig"
	deck.add_child(root)
	info.brig = root
	passage(root, info)
	fit(info)
	var at := Vector3(DOOR_X, 0, ShipDecks.HG_BACK + 0.11)
	var leaves := ShipKit.door(deck, root, "Reactor", at, DOOR_W, Color("59626d"), Color("7d8288"), BrigKit.HOT, 1 | 1 << (LAYER - 1))
	info.brig_door = {"leaves": leaves, "at": RoomDressing._xf(deck, Transform3D(Basis.IDENTITY, Vector3(DOOR_X, 0, ShipDecks.HG_BACK))).origin,
		"box": HubWalk.box_from(Transform3D(Basis.IDENTITY, Vector3(DOOR_X, 0, ShipDecks.HG_BACK)), Vector3(DOOR_W, 0, 0.5))}
	info.boxes.append(info.brig_door.box)
	RoomDressing._set_layer(root, LAYER)
	BrigDesk.board(info)
	# (nobody in there moves while you can't see them)
	root.visibility_changed.connect(func(): root.process_mode = Node.PROCESS_MODE_INHERIT if root.visible else Node.PROCESS_MODE_DISABLED)


## The round room itself, with its second floor if you have it. Again once you get
## one, or when the campaign you load has none (BrigDesk.fit).
static func fit(info: Dictionary) -> void:
	var two := Brig.has("floor")
	info.brig_two = two
	if info.has("brig_room"):
		(info.brig_room as Node3D).hide()
		(info.brig_room as Node3D).queue_free()
	for b in info.get("brig_boxes", []):
		(info.boxes as Array).erase(b)
	var root := Node3D.new()
	root.name = "Room"
	(info.brig as Node3D).add_child(root)
	info.brig_room = root
	var on := Transform3D(Basis.IDENTITY, Vector3(0, float(info.y), 0))
	info.brig_cells = room(root, MID, on, two)
	info.brig_bars = []
	var had: int = info.boxes.size()
	solids(info, on, two)
	info.brig_boxes = info.boxes.slice(had)
	info.brig_stops = _stops(info.root, two)
	RangeKit.clear()
	RoomDressing._set_layer(root, LAYER)
	ShipShade.brig(root, 1 << (LAYER - 1), two)
	for lt: Light3D in root.find_children("*", "Light3D", true, false):
		lt.light_cull_mask = 1 << (LAYER - 1)


## Its lamps light nothing else, and no other room's lamps light it.
static func own_light(deck: Node3D, info: Dictionary) -> void:
	for lt: Light3D in deck.find_children("*", "Light3D", true, false):
		if (info.brig as Node3D).is_ancestor_of(lt):
			lt.light_cull_mask = 1 << (LAYER - 1)
		else:
			lt.light_cull_mask &= ~(1 << (LAYER - 1))
	info.brig.visible = false


## The round room, its middle at `mid`: {cells, gate}. `two`: with its second floor. A cell's row: {n, node, x
## (the frame at its front, +z going in), tint (the paint of all that says how it
## is), keys (its console's two), shield, lamp, screen, over, box}. `up`: where the
## hangar's deck is for whoever keeps the boxes.
static func room(root: Node3D, mid: Vector3, up := Transform3D.IDENTITY, two := false) -> Dictionary:
	ShipKit.deck(root, "Platform_Metal2", Vector2(mid.x - R - 0.4, mid.z - R - 0.3), Vector2(mid.x + R + 0.4, mid.z + R + 0.4), 0.0, "lock_deck", 1.9)
	var cells := []
	var tints := []
	for i in ANGLES.size():
		var x := out(ANGLES[i], R, 0.0, mid)
		var node := Node3D.new()
		node.name = "Cell%d" % (i + 1)
		root.add_child(node)
		var tint := BrigKit.glow(BrigKit.IDLE)
		tints.append(tint)
		var h := RangeKit.Heap.new([])
		BrigKit.front(h, x, SIDE, TALL, tint, Vector2(0, BrigKit.CELL_W / 2.0 + 0.12) if two and i == 0 else Vector2.ZERO)
		BrigKit.inside(h, x, bunk(i))
		BrigKit.lead(h, out(ANGLES[i], 0.0, 0.0, mid), DECK_R + 0.12, R - 0.15, tint)
		h.done(node)
		ShipKit.board(node, "Board12", "CELL %d" % (i + 1), x * Vector3(0, 2.86, -0.03), deg_to_rad(ANGLES[i]), Color("ffd9a0"), 1.15)
		# (from over the door, so that whoever stands in there has a face)
		var lit := ShipKit.spot(node, x * Vector3(0, BrigKit.CELL_H - 0.14, BrigKit.FRONT + 0.12), x * Vector3(0, 0.55, BrigKit.FRONT + BrigKit.CELL_D * 0.62), BrigKit.COOL, 4.2, 66.0, 4.8)
		lit.spot_attenuation = 0.7
		var lamp := ShipKit.lamp(node, x * Vector3(0, 1.2, -0.5), BrigKit.HOT, 0.75, 2.6, false)
		cells.append({"n": i + 1, "node": node, "x": x, "tint": tint, "shield": BrigKit.shield(node, x, BrigKit.IDLE), "lamp": lamp,
			"box": HubWalk.box_from(up * x * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.05)), Vector3(BrigKit.OW, 0, 0.30))})
		if two:
			cells[-1].box = BrigUpper.only(cells[-1].box, up.origin.y, false)
	# the way in
	var gate_tint := BrigKit.glow(BrigKit.OPEN)
	var gate := Node3D.new()
	gate.name = "Gate"
	root.add_child(gate)
	var g := RangeKit.Heap.new([])
	var gx := out(180.0, R, 0.0, mid)
	BrigKit.front(g, gx, SIDE, TALL, gate_tint)
	BrigKit.lead(g, out(180.0, 0.0, 0.0, mid), DECK_R + 0.75, R - 0.15, gate_tint)
	g.done(gate)
	var gate_shield := BrigKit.shield(gate, gx, BrigKit.OPEN)
	gate_shield.position += gx.basis.z * 0.18
	# posts between them, and the line you keep behind
	var s := RangeKit.Heap.new([])
	var k := 1.0 / cos(PI / 8.0)
	for i in 8:
		if not (two and 22.5 + i * 45.0 == BrigUpper.CORNER):
			BrigKit.post(s, out(22.5 + i * 45.0, R * k - 0.18, 0.0, mid), 1.0, TALL)
	s.add(BrigKit.arc([Vector2((R - 0.95) * k, 0.006), Vector2((R - 1.05) * k, 0.006)], 22.5, 382.5, 8, true), Transform3D(Basis.IDENTITY, mid), BrigKit.m(BrigKit.AMBER), false)
	if not two:
		_ceiling(s, mid)
	_put(s, root, "Shell")
	# the middle
	var mx := Transform3D(Basis.IDENTITY, mid)
	var d := RangeKit.Heap.new([])
	var desks := Node3D.new()
	desks.name = "Platform"
	root.add_child(desks)
	BrigKit.platform(d, mx, DECK_R, HIGH)
	for i in ANGLES.size():
		var keys := [BrigKit.glow(BrigKit.OPEN, 0.3), BrigKit.glow(BrigKit.HOT, 1.2)]
		var at := out(ANGLES[i], 0.0, HIGH, mid)
		cells[i].keys = keys
		cells[i].screen = BrigKit.console(d, desks, at, tan(deg_to_rad(DESK_HALF)), tints[i], keys, i + 1)
		cells[i].desk = at * Vector3(0, BrigKit.DESK_Y, BrigKit.DESK_R)
		cells[i].number = _number(desks, BrigKit.desk_at(at) * Transform3D(Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP), Vector3(0.13, 0.012, -0.10)), str(i + 1), 0.17)
	if two:
		BrigUpper.build(root, mid)
		cells.append_array(BrigUpper.cells(root, mid, tints, up))
		_drum(d, desks, mid, cells, tints)
	else:
		_light(root, mid)
	var over := BrigKit.crown(d, desks, mx, BrigUpper.RING_Y if two else RING_Y, BrigUpper.TOP if two else TOP, BrigUpper.ANGLES if two else ANGLES, two)
	for i in over.size():
		if two:
			cells[ANGLES.size() + i].over = over[i][0]
			cells[ANGLES.size() + i].back = over[i][1]
		else:
			cells[i].over = over[i]
	BrigKit.command(d, desks, command(mid), tints.slice(0, ANGLES.size()), ANGLES, tints.slice(ANGLES.size()), BrigUpper.ANGLES)
	d.done(desks)
	return {"cells": cells, "gate": {"shield": gate_shield, "tint": gate_tint, "at": gx.origin}}


## The second floor's own console, in the middle of the ring of them.
static func _drum(h: RangeKit.Heap, desks: Node3D, mid: Vector3, cells: Array, tints: Array) -> void:
	var at := Transform3D(Basis.IDENTITY, mid + Vector3(0, HIGH, 0))
	BrigKit.drum(h, at)
	for i in BrigUpper.ANGLES.size():
		var keys := [BrigKit.glow(BrigKit.OPEN, 0.3), BrigKit.glow(BrigKit.HOT, 1.2)]
		var x := out(BrigUpper.ANGLES[i], 0.0, HIGH, mid)
		var r: Dictionary = cells[ANGLES.size() + i]
		r.keys = keys
		r.desk = BrigKit.drum_keys(h, x, tints[ANGLES.size() + i], keys)
		r.number = _number(desks, x * Transform3D(Basis(Vector3.LEFT, BrigKit.DRUM_TILT) * Basis(Vector3.LEFT, Vector3.BACK, Vector3.UP), Vector3(0, 1.013, 0.308)), str(BrigUpper.FIRST + i), 0.068)


static func _put(h: RangeKit.Heap, root: Node3D, called: String) -> void:
	var n := Node3D.new()
	n.name = called
	root.add_child(n)
	h.done(n)


static func _number(up: Node3D, at: Transform3D, text: String, high: float) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = 48
	l.pixel_size = high / 48.0
	l.outline_size = 0
	l.modulate = Color("ffe3bd")
	up.add_child(l)
	l.transform = at
	return l


static func _light(root: Node3D, mid: Vector3) -> void:
	ShipKit.lamp(root, mid + Vector3(0, 3.95, 0), Color("cfe0ff"), 2.2, R + 3.0, true)
	for i in 4:
		var o := out(45.0 + i * 90.0, 0.0, 0.0, Vector3.ZERO).basis.z
		ShipKit.spot(root, mid + o * 1.4 + Vector3(0, 3.1, 0), mid + o * (R - 0.6), Color("dfe9ff"), 3.2, 46.0, 7.5, false)
	ShipKit.spot(root, mid + Vector3(0, 2.95, 0), mid, Color("e8f0ff"), 2.4, 52.0, 4.0, true)
	ShipKit.probe(root, mid + Vector3(0, 2.2, 0), Vector3(R * 2.0 + 6.0, 5.0, R * 2.0 + 6.0), Color("8a98a4"), 0.32)


## Leaning in from the walls' heads to a flat middle, a girder over each post, a
## lamp in every field.
static func _ceiling(h: RangeKit.Heap, mid: Vector3, r := R, high := TALL, inner := INNER, top := TOP) -> void:
	var at := Transform3D(Basis.IDENTITY, mid)
	var k := 1.0 / cos(PI / 8.0)
	var foot := high + 0.16
	h.add(BrigKit.arc([Vector2(inner * k, top), Vector2(r * k, foot)], 22.5, 382.5, 8, true), at, BrigKit.m(Color("4a535e")))
	h.add(BrigKit.arc([Vector2(r * k, foot), Vector2((r - 0.10) * k, high + 0.12), Vector2((r - 0.10) * k, high - 0.04), Vector2(r * k, high - 0.08)], 22.5, 382.5, 8, true), at, BrigKit.m(BrigKit.TRIM))
	h.add(BrigKit.arc([Vector2(0.0, top), Vector2(inner * k, top)], 22.5, 382.5, 8, true), at, BrigKit.m(Color("3a424c")))
	var tip := atan2(top - foot, r - inner)
	for i in 8:
		var a := 22.5 + i * 45.0
		var low := out(a, r * k - 0.28, high - 0.1, mid).origin
		var head := out(a, inner * k - 0.05, top - 0.06, mid).origin
		h.add(ShipKit.box(Vector3(0.34, 0.24, low.distance_to(head) + 0.1)), Transform3D(Basis.looking_at((head - low).normalized(), Vector3.UP), (low + head) / 2.0), BrigKit.m(BrigKit.TRIM))
		h.add(ShipKit.box(Vector3(0.30, 0.20, inner * k - 1.0)), out(a, (inner * k + 1.0) / 2.0, top - 0.10, mid), BrigKit.m(BrigKit.TRIM))
		var u := out(i * 45.0, (r + inner) / 2.0 - 0.02, (foot + top) / 2.0 - 0.03, mid) * Transform3D(Basis(Vector3.RIGHT, tip), Vector3.ZERO)
		h.add(ShipKit.box(Vector3(1.9, 0.05, 0.42)), u, BrigKit.m(BrigKit.BLACK), false)
		h.add(ShipKit.box(Vector3(1.7, 0.05, 0.24)), u * Transform3D(Basis.IDENTITY, Vector3(0, -0.012, 0)), RoomDressing._emit(BrigKit.COOL, 1.35), false)
		for s in [-0.45, 0.0, 0.45]:
			h.add(ShipKit.box(Vector3(0.05, 0.07, 0.36)), u * Transform3D(Basis.IDENTITY, Vector3(s, -0.015, 0)), BrigKit.m(BrigKit.BLACK), false)


# ================================================================ the passage

static func passage(root: Node3D, info: Dictionary) -> void:
	var z1 := MID.z - R - BrigKit.FRONT
	var zm := (Z0 + z1) / 2.0
	var long := z1 - Z0
	var h := RangeKit.Heap.new([])
	var T := Transform3D(Basis.IDENTITY, Vector3(DOOR_X, 0, 0))
	var slab := Color("1a1c20")
	var d := DOOR_W / 2.0
	var tmp := Node3D.new()
	ShipKit.deck(tmp, "Platform_Metal2", Vector2(DOOR_X - HALF, ShipDecks.HG_BACK), Vector2(DOOR_X + HALF, z1 + 0.32), 0.012, "lock_deck", 1.6)
	BrigKit.box(h, T, Vector3(HALF * 2.0 + 0.44, 0.12, long + 0.6), Vector3(0, TALL + 0.07, zm), slab)
	for s in [-1.0, 1.0]:
		BrigKit.box(h, T, Vector3(0.2, TALL + 0.1, long + 0.5), Vector3(s * (HALF + 0.12), TALL / 2.0, zm), slab)
		ShipKit.wall(tmp, "WallAstra_Straight_Flat", Vector3(DOOR_X + s * HALF, 0, Z0), Vector3(DOOR_X + s * HALF, 0, z1), Vector3(-s, 0, 0), "lock", TALL, 1.9)
		BrigKit.box(h, T, Vector3(HALF + 0.1 - d, TALL, 0.2), Vector3(s * (HALF + 0.1 + d) / 2.0, TALL / 2.0, Z0 - 0.1), slab)
		ShipKit.wall(tmp, "WallAstra_Straight_Flat", Vector3(DOOR_X + s * (d + 0.14), 0, Z0), Vector3(DOOR_X + s * HALF, 0, Z0), Vector3.BACK, "lock", TALL, 0.6)
	BrigKit.box(h, T, Vector3(DOOR_W, TALL - DOOR_H, 0.2), Vector3(0, (TALL + DOOR_H) / 2.0, Z0 - 0.1), slab)
	ShipKit.strip(tmp, "ShortWall_MetalPlates_Straight", Vector3(DOOR_X - d - 0.16, DOOR_H + 0.17, Z0 + 0.1), Vector3(DOOR_X + d + 0.16, DOOR_H + 0.17, Z0 + 0.1), Vector3.BACK, "lock", TALL - DOOR_H - 0.17, 1.0, 1.9)
	ShipKit.deck(tmp, "Platform_DarkPlates", Vector2(DOOR_X - HALF, Z0), Vector2(DOOR_X + HALF, z1), TALL - 0.005, "ceil", 1.6, true)
	h.take(tmp)
	for s in [-1.0, 1.0]:
		BrigKit.box(h, T, Vector3(0.34, 0.34, long), Vector3(s * (HALF - 0.12), TALL - 0.15, zm), BrigKit.PLATE)
		BrigKit.lit(h, T, Vector3(0.02, 0.03, long - 0.2), Vector3(s * (HALF - 0.30), TALL - 0.26, zm), BrigKit.HOT, 0.9)
	# a strip of light down the middle of the ceiling
	for z in [Z0 + 0.95, z1 - 0.95]:
		BrigKit.box(h, T, Vector3(0.62, 0.06, 1.5), Vector3(0, TALL - 0.01, z), BrigKit.BLACK, Basis.IDENTITY, false)
		BrigKit.lit(h, T, Vector3(0.42, 0.03, 1.3), Vector3(0, TALL - 0.045, z), BrigKit.COOL, 1.35)
		for k in [-0.35, 0.0, 0.35]:
			BrigKit.box(h, T, Vector3(0.5, 0.03, 0.04), Vector3(0, TALL - 0.06, z + k), BrigKit.BLACK, Basis.IDENTITY, false)
	# the scanner: a frame you walk through, lit from inside
	var sz := zm - 0.1
	for s in [-1.0, 1.0]:
		BrigKit.box(h, T, Vector3(0.34, TALL, 0.56), Vector3(s * (HALF - 0.12), TALL / 2.0, sz), BrigKit.PLATE)
		BrigKit.box(h, T, Vector3(0.46, 0.30, 0.68), Vector3(s * (HALF - 0.12), 0.15, sz), BrigKit.DARK)
		BrigKit.box(h, T, Vector3(0.06, 2.1, 0.34), Vector3(s * (HALF - 0.30), 1.42, sz), BrigKit.BLACK)
		for z in [-0.11, 0.0, 0.11]:
			BrigKit.lit(h, T, Vector3(0.02, 1.95, 0.025), Vector3(s * (HALF - 0.335), 1.42, sz + z), BrigKit.OPEN, 1.15)
		BrigKit.box(h, T, Vector3(0.40, 0.12, 0.60), Vector3(s * (HALF - 0.12), 2.62, sz), BrigKit.RED)
	BrigKit.box(h, T, Vector3(HALF * 2.0, 0.42, 0.56), Vector3(0, TALL - 0.19, sz), BrigKit.PLATE)
	BrigKit.box(h, T, Vector3(HALF * 2.0 - 0.7, 0.06, 0.34), Vector3(0, TALL - 0.42, sz), BrigKit.BLACK)
	for z in [-0.11, 0.0, 0.11]:
		BrigKit.lit(h, T, Vector3(HALF * 2.0 - 0.9, 0.02, 0.025), Vector3(0, TALL - 0.455, sz + z), BrigKit.OPEN, 1.15)
	for z in [-0.42, 0.42]:
		BrigKit.box(h, T, Vector3(HALF * 2.0 - 0.5, 0.012, 0.07), Vector3(0, 0.022, sz + z), BrigKit.AMBER, Basis.IDENTITY, false)
	_evidence(h, root, info, Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(DOOR_X + HALF - 0.05, 0, (sz + z1) / 2.0 + 0.17)))
	_kit_rack(h, Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(DOOR_X - HALF + 0.05, 0, (sz + z1) / 2.0 + 0.17)))
	_put(h, root, "Passage")
	info.brig_fits = {}
	var free := (Z0 + sz - 0.34) / 2.0
	for f in [["interview", _interview, -1.0], ["tag", _trackers, 1.0]]:
		var n := Node3D.new()
		n.name = "Fit_%s" % f[0]
		n.visible = false
		root.add_child(n)
		n.transform = Transform3D(Basis(Vector3.UP, float(f[2]) * PI / 2.0), Vector3(DOOR_X + float(f[2]) * (HALF - 0.05), 0, free))
		(f[1] as Callable).call(n)
		info.brig_fits[f[0]] = n
	ShipKit.spot(root, Vector3(DOOR_X, TALL - 0.1, Z0 + 0.95), Vector3(DOOR_X, 0, Z0 + 0.95), Color("ffe2c0"), 2.6, 66.0, 4.6, false)
	ShipKit.lamp(root, Vector3(DOOR_X, 2.2, zm + 0.3), Color("dbe6ff"), 0.9, 3.6, false)
	ShipKit.spot(root, Vector3(DOOR_X, TALL - 0.1, z1 - 0.95), Vector3(DOOR_X, 0, z1 - 0.95), Color("dfe9ff"), 2.6, 66.0, 4.6, false)


## Six steel boxes for what's taken off a prisoner. A droid admiral's memory core
## stands in one behind its glass. `x`: the wall's frame, +z going into it.
static func _evidence(h: RangeKit.Heap, root: Node3D, info: Dictionary, x: Transform3D) -> void:
	BrigKit.box(h, x, Vector3(1.30, 1.66, 0.10), Vector3(0, 1.36, -0.06), BrigKit.DARK)
	BrigKit.box(h, x, Vector3(1.36, 0.07, 0.24), Vector3(0, 2.22, -0.09), BrigKit.TRIM)
	BrigKit.box(h, x, Vector3(1.36, 0.07, 0.24), Vector3(0, 0.50, -0.09), BrigKit.TRIM)
	var cores := []
	for i in 6:
		var at := Vector3((i % 2 - 0.5) * 0.62, 1.88 - (i / 2) * 0.52, -0.12)
		var glass := i < 3
		if glass:
			for e in [[Vector3(0.58, 0.05, 0.20), Vector3(0, 0.215, 0)], [Vector3(0.58, 0.05, 0.20), Vector3(0, -0.215, 0)], [Vector3(0.05, 0.40, 0.20), Vector3(0.265, 0, 0)], [Vector3(0.05, 0.40, 0.20), Vector3(-0.265, 0, 0)]]:
				BrigKit.box(h, x, e[0], at + e[1], BrigKit.PALE)
			BrigKit.box(h, x, Vector3(0.50, 0.40, 0.02), at + Vector3(0, 0, 0.05), BrigKit.BLACK)
			var core := Node3D.new()
			core.name = "Core%d" % i
			core.visible = false
			root.add_child(core)
			core.transform = x * Transform3D(Basis.IDENTITY, at)
			var c := RangeKit.Heap.new([])
			var T := Transform3D.IDENTITY
			c.add(RangeKit.round_bar(0.085, 0.05, 20), Transform3D(Basis.IDENTITY, Vector3(0, -0.165, 0)), BrigKit.m(BrigKit.TRIM))
			c.add(RangeKit.round_bar(0.062, 0.20, 20), Transform3D(Basis.IDENTITY, Vector3(0, -0.04, 0)), BrigKit.m(Color("6d5a3a")))
			c.add(RangeKit.round_bar(0.066, 0.025, 20), Transform3D(Basis.IDENTITY, Vector3(0, -0.07, 0)), RoomDressing._emit(BrigKit.HOT, 1.4), false)
			c.add(RangeKit.round_bar(0.066, 0.025, 20), Transform3D(Basis.IDENTITY, Vector3(0, 0.0, 0)), RoomDressing._emit(BrigKit.HOT, 1.4), false)
			c.add(RangeKit.round_bar(0.045, 0.05, 20), Transform3D(Basis.IDENTITY, Vector3(0, 0.085, 0)), BrigKit.m(BrigKit.PALE))
			BrigKit.lit(c, T, Vector3(0.42, 0.015, 0.02), Vector3(0, 0.178, -0.05), BrigKit.COOL, 1.4)
			c.done(core)
			cores.append(core)
		else:
			BrigKit.box(h, x, Vector3(0.58, 0.48, 0.14), at, BrigKit.PALE)
			BrigKit.box(h, x, Vector3(0.44, 0.34, 0.02), at + Vector3(0, 0, -0.075), BrigKit.WALL)
			BrigKit.box(h, x, Vector3(0.14, 0.03, 0.04), at + Vector3(0, -0.10, -0.09), BrigKit.DARK)
		BrigKit.lit(h, x, Vector3(0.035, 0.035, 0.012), at + Vector3(0.235, 0.215, -0.104 if glass else -0.072), BrigKit.HOT if glass else BrigKit.OPEN, 1.1)
	info.brig_cores = cores


## What the guards take in with them: shock batons in their clips, binders on
## hooks.
static func _kit_rack(h: RangeKit.Heap, x: Transform3D) -> void:
	BrigKit.box(h, x, Vector3(1.30, 1.50, 0.06), Vector3(0, 1.42, -0.04), BrigKit.DARK)
	BrigKit.box(h, x, Vector3(1.36, 0.07, 0.16), Vector3(0, 2.18, -0.07), BrigKit.TRIM)
	BrigKit.box(h, x, Vector3(1.36, 0.07, 0.16), Vector3(0, 0.66, -0.07), BrigKit.TRIM)
	for y in [1.86, 1.12]:
		BrigKit.box(h, x, Vector3(0.74, 0.06, 0.05), Vector3(-0.20, y, -0.09), BrigKit.TRIM)
	for i in 4:
		var bx := -0.47 + i * 0.18
		BrigKit.rod(h, x, Vector3(bx, 0.88, -0.125), Vector3(bx, 1.14, -0.125), 0.024, BrigKit.BLACK, 10)
		BrigKit.rod(h, x, Vector3(bx, 1.14, -0.125), Vector3(bx, 1.18, -0.125), 0.032, BrigKit.TRIM, 10)
		BrigKit.rod(h, x, Vector3(bx, 1.18, -0.125), Vector3(bx, 1.80, -0.125), 0.017, Color("8b929a"), 10)
		h.add(RangeKit.round_bar(0.022, 0.13, 10), x * Transform3D(Basis.IDENTITY, Vector3(bx, 1.86, -0.125)), RoomDressing._emit(Color("b9a2ff"), 1.0), false)
	for i in 3:
		var hy := 1.86 - i * 0.40
		BrigKit.box(h, x, Vector3(0.05, 0.05, 0.10), Vector3(0.42, hy, -0.10), BrigKit.TRIM)
		for s in [-1.0, 1.0]:
			var ring := RangeKit.cable(_loop(0.055), 0.012)
			h.add(ring, x * Transform3D(Basis.IDENTITY, Vector3(0.42 + s * 0.065, hy - 0.075, -0.115)), BrigKit.m(Color("8b929a")), false)
		BrigKit.box(h, x, Vector3(0.07, 0.035, 0.03), Vector3(0.42, hy - 0.05, -0.115), BrigKit.TRIM)


## What you can have it fitted with (Brig.UPGRADES), either side before the
## scanner: the door to the interview room...
static func _interview(up: Node3D) -> void:
	var h := RangeKit.Heap.new([])
	var x := Transform3D.IDENTITY
	for s in [-1.0, 1.0]:
		BrigKit.plate(h, x, [Vector2(s * 0.50, 0), Vector2(s * 0.50, 1.94), Vector2(s * 0.34, 2.10), Vector2(s * 0.34, 2.24), Vector2(s * 0.56, 2.24), Vector2(s * 0.66, 2.14), Vector2(s * 0.66, 0)], -0.09, 0.14, BrigKit.TRIM)
		BrigKit.box(h, x, Vector3(0.20, 0.16, 0.20), Vector3(s * 0.58, 0.08, -0.09), BrigKit.DARK)
		BrigKit.lit(h, x, Vector3(0.022, 1.5, 0.02), Vector3(s * 0.585, 1.05, -0.165), BrigKit.OPEN, 1.0)
	BrigKit.plate(h, x, [Vector2(-0.34, 2.10), Vector2(0.34, 2.10), Vector2(0.34, 2.24), Vector2(-0.34, 2.24)], -0.09, 0.14, BrigKit.TRIM)
	BrigKit.box(h, x, Vector3(1.02, 2.12, 0.05), Vector3(0, 1.06, -0.03), BrigKit.PLATE)
	BrigKit.box(h, x, Vector3(0.012, 2.10, 0.012), Vector3(0, 1.05, -0.056), BrigKit.BLACK, Basis.IDENTITY, false)
	for y in [0.42, 0.98]:
		BrigKit.box(h, x, Vector3(0.90, 0.05, 0.03), Vector3(0, y, -0.06), BrigKit.TRIM)
	BrigKit.box(h, x, Vector3(0.90, 0.09, 0.025), Vector3(0, 0.70, -0.06), BrigKit.RED)
	# a pane you can't see in through, the light on behind it
	BrigKit.box(h, x, Vector3(0.78, 0.44, 0.04), Vector3(0, 1.52, -0.065), BrigKit.BLACK)
	BrigKit.lit(h, x, Vector3(0.68, 0.34, 0.01), Vector3(0, 1.52, -0.087), Color("8fb4c8"), 0.42)
	for k in 6:
		BrigKit.box(h, x, Vector3(0.70, 0.020, 0.012), Vector3(0, 1.375 + k * 0.058, -0.095), BrigKit.BLACK, Basis.IDENTITY, false)
	BrigKit.box(h, x, Vector3(0.05, 0.22, 0.05), Vector3(0.38, 1.10, -0.075), BrigKit.DARK)
	h.done(up)
	ShipKit.board(up, "Board12", "INTERVIEW", Vector3(0, 2.48, -0.05), 0.0, Color("9fd8ff"), 0.86)


## ...and the case with the tracking tags.
static func _trackers(up: Node3D) -> void:
	var h := RangeKit.Heap.new([])
	var x := Transform3D.IDENTITY
	BrigKit.box(h, x, Vector3(0.96, 1.24, 0.07), Vector3(0, 1.50, -0.035), BrigKit.DARK)
	for y in [0.86, 2.14]:
		BrigKit.box(h, x, Vector3(1.04, 0.07, 0.16), Vector3(0, y, -0.07), BrigKit.TRIM)
	BrigKit.box(h, x, Vector3(0.78, 0.50, 0.05), Vector3(0, 1.80, -0.08), BrigKit.BLACK)
	BrigKit.box(h, x, Vector3(0.86, 0.05, 0.12), Vector3(0, 1.46, -0.09), BrigKit.TRIM)
	for i in 3:
		var at := Vector3(-0.28 + i * 0.28, 1.20, -0.10)
		BrigKit.box(h, x, Vector3(0.22, 0.34, 0.03), at + Vector3(0, 0, 0.02), BrigKit.PLATE)
		h.add(RangeKit.round_bar(0.070, 0.035, 24), x * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), at + Vector3(0, 0.03, -0.015)), BrigKit.m(BrigKit.BLACK))
		h.add(RangeKit.round_bar(0.050, 0.010, 24), x * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), at + Vector3(0, 0.03, -0.036)), BrigKit.m(BrigKit.PALE), false)
		h.add(RangeKit.round_bar(0.018, 0.010, 16), x * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), at + Vector3(0, 0.03, -0.042)), RoomDressing._emit(BrigKit.HOT if i < 2 else BrigKit.OPEN, 1.5), false)
		BrigKit.lit(h, x, Vector3(0.10, 0.014, 0.01), at + Vector3(0, -0.11, 0.002), BrigKit.OPEN, 0.9)
	h.done(up)
	var q := QuadMesh.new()
	q.size = Vector2(0.70, 0.42)
	var scr := MeshInstance3D.new()
	scr.mesh = q
	up.add_child(scr)
	scr.transform = Transform3D(Basis(Vector3.UP, PI), Vector3(0, 1.80, -0.107))
	scr.material_override = RoomScreens.screen_material(1, Color("9fd8ff"), 2.0, 0.70 / 0.42)


static func _loop(r: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in 19:
		var t := TAU * i / 18.0
		out.append(Vector3(cos(t) * r, sin(t) * r, 0))
	return out


# ================================================================ where the guard stands

## Places for the men on duty and nobody else (`guard`), as CrewLife.places has
## them. The first HOMES are also where they have their posts, in this order: the
## commander's on the platform, either side of the way in, between the cells, and
## outside by the hangar door. `watch`: with his rifle in his hands. `boss`: for
## their commander.
const HOMES := 8

static func _stops(deck: Node3D, two := false) -> Array:
	var out_ := []
	var add := func(called: String, at: Vector3, face: Vector3, kind := "stand", rifle := true, where := "brig") -> void:
		var e := {"name": called, "room": where, "deck": "hangar", "at": deck.position + at, "face": deck.position + face, "kind": kind, "guard": true}
		if rifle:
			e.watch = true
		if at.y > 0.0 and at.y < 1.0:
			e.boss = true
		out_.append(e)
	var up := Vector3(0, HIGH, 0)
	add.call("the brig's platform", MID + up + Vector3(0, 0, INSIDE - 0.42 if two else 0.42), MID + up + Vector3(0, 0, -6.0), "stand", false)
	for a in [-157.5, 112.5 if two else 157.5, 67.5, -67.5]:
		var x := out(a, R / cos(PI / 8.0) - 1.0)
		add.call("brig post %d" % a, x.origin, x * Vector3(0, 0, -3.0))
	for s in [1.0, -1.0]:
		var at := Vector3(DOOR_X + s * 2.72, 0, ShipDecks.HG_BACK - 1.25)
		add.call("the brig's door %d" % s, at, at + Vector3(0, 0, -4.0), "stand", true, "hangar")
	add.call("brig post 22", out(22.5, R / cos(PI / 8.0) - 1.0).origin, MID)
	add.call("brig post -22", out(-22.5, R / cos(PI / 8.0) - 1.0).origin, MID)
	for a in [0.0, 90.0, -90.0]:
		var x := out(a, INSIDE - 0.42, HIGH)
		add.call("the brig's desk %d" % a, x.origin, x * Vector3(0, 0, 2.0), "console", false)
	if two:
		# (beside a cell with his back to the wall: you get by between him and the rail)
		for e in [[0.0, 1.0], [-45.0, -1.0], [90.0, 1.0], [-90.0, -1.0]]:
			var x := out(e[0], BrigUpper.R - 0.39, BrigUpper.UP) * Transform3D(Basis.IDENTITY, Vector3(e[1] * 1.50, 0, 0))
			add.call("the brig's gallery %d" % e[0], x.origin, x * Vector3(0, 0, -3.0))
	return out_


# ================================================================ where you can't walk

## `up`: where the hangar's deck is for whoever keeps the boxes (BrigSet). With a
## second floor a box is there on one floor only (BrigUpper.only), and some of them
## not for the crew: under the gallery that's what the cells have inside.
static func solids(info: Dictionary, up := Transform3D.IDENTITY, two := false) -> void:
	var place := func(x: Transform3D, x0: float, x1: float, z0: float, z1: float) -> Array:
		return HubWalk.box_from(up * x * Transform3D(Basis.IDENTITY, Vector3((x0 + x1) / 2.0, 0, (z0 + z1) / 2.0)), Vector3(x1 - x0, 0, z1 - z0))
	var add := func(x: Transform3D, x0: float, x1: float, z0: float, z1: float, crew := true) -> void:
		var box: Array = place.call(x, x0, x1, z0, z1)
		info.boxes.append(BrigUpper.only(box, up.origin.y, false, crew) if two else box)
	var edge := BrigKit.OW / 2.0 + 0.02
	var deep := BrigKit.FRONT + BrigKit.CELL_D
	var cw := BrigKit.CELL_W / 2.0
	for i in ANGLES.size():
		var x := out(ANGLES[i], R)
		var on := cw + 0.12 if two and i == 0 else 1.75
		add.call(x, edge, on, -0.03, 0.34, not two)
		add.call(x, -1.75, -edge, -0.03, 0.34, not two)
		if two and info.has("brig_bars"):
			# (thinner for the crew, who have the gallery right behind it)
			info.brig_bars.append(place.call(x, edge, on, -0.03, 0.10))
			info.brig_bars.append(place.call(x, -1.75, -edge, -0.03, 0.10))
		add.call(x, cw - 0.06, cw + (0.12 if two else 0.3), 0.2, deep + 0.2, not two)
		add.call(x, -cw - 0.3, -cw + 0.06, 0.2, deep + 0.2, not two)
		add.call(x, -cw, cw, deep - 0.06, deep + 0.3, not two)
		var side := bunk(i)
		add.call(x, minf(side * (cw - 0.74), side * cw), maxf(side * (cw - 0.74), side * cw), deep - 2.03, deep, not two)
		add.call(x, minf(-side * (cw - 0.5), -side * cw), maxf(-side * (cw - 0.5), -side * cw), deep - 1.05, deep, not two)
	var gate := out(180.0, R)
	add.call(gate, edge, 1.75, -0.03, 0.34)
	add.call(gate, -1.75, -edge, -0.03, 0.34)
	for i in 8:
		if not (two and 22.5 + i * 45.0 == BrigUpper.CORNER):
			add.call(out(22.5 + i * 45.0, R / cos(PI / 8.0) - 0.18), -0.5, 0.5, -0.36, 0.1 if two else 0.4)
	# the passage
	var T := Transform3D(Basis.IDENTITY, Vector3(DOOR_X, 0, 0))
	var z1 := MID.z - R - BrigKit.FRONT
	var sz := (Z0 + z1) / 2.0 - 0.1
	for s in [-1.0, 1.0]:
		var side := func(a: float, b: float, za: float, zb: float) -> void:
			add.call(T, minf(s * a, s * b), maxf(s * a, s * b), za, zb)
		side.call(HALF, HALF + (0.2 if two else 0.4), ShipDecks.HG_BACK, z1 + 0.4)
		side.call(DOOR_W / 2.0, HALF + 0.2, ShipDecks.HG_BACK, Z0 + 0.06)
		side.call(HALF - 0.32, HALF, sz - 0.34, sz + 0.34)
		side.call(HALF - 0.20, HALF, sz + 0.3, z1)
	# the desks and the platform's edge, open at the steps
	for a: float in ANGLES:
		var x := out(a)
		add.call(x, -0.48, 0.48, INSIDE, 1.62)
		add.call(x, -0.70, 0.70, 1.55, DECK_R + 0.10)
	for a in [-112.5, -67.5, -22.5, 22.5, 67.5, 112.5]:
		add.call(out(a), -0.5, 0.5, 1.6, DECK_R + 0.10)
	add.call(command(), -0.48, 0.48, -0.34, 0.30)
	for s in [-1.0, 1.0]:
		add.call(out(180.0), minf(s * (STEPS_W + 0.02), s * 1.45), maxf(s * (STEPS_W + 0.02), s * 1.45), 1.75, DECK_R + 0.06)
	if two:
		for turn in [0.0, 45.0]:
			add.call(out(turn), -0.29, 0.29, -0.29, 0.29)
		BrigUpper.solids(func(x: Transform3D, x0: float, x1: float, z0: float, z1: float, on: int, crew: bool) -> void:
			var box: Array = place.call(x, x0, x1, z0, z1)
			if on == 2:
				if info.has("brig_bars"):
					info.brig_bars.append(box)
			else:
				info.boxes.append(box if on < 0 else BrigUpper.only(box, up.origin.y, on == 1, crew)), MID)
