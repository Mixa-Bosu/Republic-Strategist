class_name BrigSet
extends Node3D
## The brig for a story scene aboard the Mixoo-1 ([place ship brig]): the room
## the hub has (BrigRoom), turned so that cell 4 stands before you at AT. The
## others who are locked up are in their cells, and three of the guard are at
## their posts.
##
## Marks: cell cell_front cell_left cell_right (before cell 4) guard brig_in
##        brig_gate brig_desk (its console, on the platform)

const AT := Vector3(2.0, 0, 18.29)              # cell 4's shield, in the middle, in the ship's space
const CELL := 3
const FAR := 9.7                                # all of it lies this near to its middle
const POSTS := [1, 3, 4]                        # of BrigRoom's stops: where the three stand

var p: LivePlace
var cells: BrigCells
var _two := false                               # it has its second floor


static func middle() -> Vector3:
	return AT + Vector3(0, 0, BrigRoom.R)


## From the hangar's deck, where BrigRoom has it, to the ship's space.
static func turned() -> Transform3D:
	var b := Basis(Vector3.UP, PI)
	return Transform3D(b, middle() - b * BrigRoom.MID)


static func has(at: Vector3) -> bool:
	return Vector2(at.x, at.z).distance_to(Vector2(middle().x, middle().z)) < FAR


static func make(place: LivePlace) -> BrigSet:
	var s := BrigSet.new()
	s.name = "Brig"
	s.p = place
	place.add_child(s)
	s.transform = turned()
	var info := {"boxes": place.boxes}
	BrigRoom.passage(s, info)
	s._two = Brig.has("floor")
	var had := place.boxes.size()
	var rows := BrigRoom.room(s, BrigRoom.MID, s.transform, s._two)
	BrigRoom.solids(info, s.transform, s._two)
	if s._two:
		# (a scene keeps to the ground floor: only what stands on that is in anybody's way)
		for b in place.boxes.slice(had):
			if b.size() > 2 and b[2] != -INF:
				place.boxes.erase(b)
			b.resize(2)
		for r in rows.cells:
			if int(r.n) > Brig.CELLS:
				r.erase("box")
			else:
				r.box.resize(2)
		RoomDressing._solid(info, s.transform * BrigRoom.out(BrigUpper.CORNER, BrigRoom.R + 0.4), Vector3(1.4, 0, 0.5))
	RoomDressing._solid(info, s.transform * Transform3D(Basis.IDENTITY, Vector3(BrigRoom.DOOR_X, 0, ShipDecks.HG_BACK)), Vector3(BrigRoom.DOOR_W, 0, 0.5))
	var door := Vector3(BrigRoom.DOOR_X, 0, ShipDecks.HG_BACK + 0.11)
	ShipKit.door(s, s, "Reactor", door, BrigRoom.DOOR_W, Color("59626d"), Color("7d8288"), BrigKit.HOT, 1)
	RangeKit.clear()
	RoomDressing._set_layer(s, RoomDressing.ANNEX_LAYER)
	for l: Light3D in s.find_children("*", "Light3D", true, false):
		l.light_cull_mask = 1 << (RoomDressing.ANNEX_LAYER - 1)
	s.cells = BrigCells.new(rows, place.boxes)
	s.cells.fill(Brig.held().filter(func(h): return int(h.cell) != CELL))
	s._guard()
	s._marks()
	return s


## In the ship's space: `z` metres out from cell 4's shield, `x` to your right as you look at it.
static func before(x: float, z: float, y := 0.0) -> Vector3:
	return AT + Vector3(x, y, z)


func _marks() -> void:
	var spot := func(called: String, at: Vector3, to: Vector3) -> void:
		p.mark(called, at, rad_to_deg(atan2(to.x - at.x, to.z - at.z)))
	spot.call("cell", before(0.0, -1.1, BrigRoom.SILL), before(0, 3))
	spot.call("cell_front", before(0.1, 0.95), AT)
	spot.call("cell_left", before(-1.15, 0.6), before(0, -0.8))
	spot.call("cell_right", before(1.2, 0.6), before(0, -0.8))
	spot.call("guard", before(2.1, 1.6), before(0, 0.6))
	spot.call("brig_in", before(0.3, 2.35), AT)
	spot.call("brig_gate", middle() + Vector3(0, 0, 4.2), AT)
	spot.call("brig_desk", middle() + Vector3(0, BrigRoom.HIGH, -(BrigRoom.INSIDE - 0.42)), AT)


## The men on duty, or the two of the Coruscant Guard who stand in for them.
func _guard() -> void:
	var stops := BrigRoom._stops(self, _two)
	var men := Brig.roster().filter(func(t): return not t.get("wounded", false) and not Cast.stays(t))
	for i in POSTS.size():
		var r: TrooperRig
		if i < men.size():
			r = TrooperRig.create(1.8, Color.WHITE, TrooperRig.look_for(men[i]), true)
			r.both_hands = true
			r.anim_set = "hub"
			r.anim = CrewRifle.WATCH
			p.add_child(r)
		elif i < Brig.LEAST:
			r = BrigFolk.coruscant(p, i)
		else:
			break
		var s: Dictionary = stops[POSTS[i]]
		var at: Vector3 = transform * ((s.at as Vector3) - position)
		var to: Vector3 = transform * ((s.face as Vector3) - position)
		r.position = at
		r.rotation.y = atan2(to.x - at.x, to.z - at.z)
		p.solid(at, Vector3(0.6, 1, 0.6))


func floor_at(q: Vector2) -> float:
	var l := transform.affine_inverse() * Vector3(q.x, 0, q.y)
	return BrigRoom.floor_at(Vector2(l.x, l.z), 0.0, _two)


## `walkers`: where everybody stands who can open the gate.
func tick(delta: float, walkers: Array) -> void:
	cells.tick(delta, func(at: Vector3, reach: float) -> bool:
		var q := transform * at
		return walkers.any(func(w): return (w[0] as Vector2).distance_to(Vector2(q.x, q.z)) < reach))
