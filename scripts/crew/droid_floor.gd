class_name DroidFloor
extends RefCounted
## Where the cleaning droid can go: every free spot of the command room's deck,
## the doorways between them and what's worth cleaning in each room. Read off
## the rooms as they stand (FloorMap) and the crew's floor plan, and read again
## when something in them has changed; the long sums are on another thread.

const ROOM := 0.345            # metres round its middle that are clear of everything (it is 0.47 from corner to corner)
const TIGHT := 0.255           # and as it rolls: a way may cut the corner of a cell
const EVEN := 0.06             # metres from one point of a way to the next
const ROUND := 7               # ... and this many of them to either side round a corner off
const HUG := 0.35              # how far to a wall's side of the middle it keeps
const DOOR_IN := 0.64          # metres before a doorway that it stops
const DOOR_OUT := 0.74         # and behind it that it's through
## Never: below decks.
const NEVER := ["hangar", "reactor", "range", "brig", "memorial", "cockpit"]

var room: Node3D               # the command room
var plan: CrewPaths            # where it can stand
var map: FloorMap
var doorways: Array = []       # {at, out, half, door}
var spots := {}                # room's name -> where it could clean
var _next: FloorMap            # the one being read
var _new := {}                 # what the other thread has made of it
var _known := []               # what the rooms were like when it was read
var _check := 0.0


## Once a frame. True when it has just been read anew.
func tick(delta: float) -> bool:
	_check -= delta
	if _next == null and _check <= 0.0:
		_check = 1.0
		var now := _state_of_rooms()
		if now != _known:
			_known = now
			_begin()
	if _next == null or not _next.read():
		return false
	map = _next
	plan = _new.plan
	spots = _new.spots
	_next = null
	return true


func drop() -> void:
	if _next != null:
		_next.drop()
		_next = null


func _state_of_rooms() -> Array:
	var out := [room._dressing.boxes.size(), room._roam._sites.get("hub", []).size()]
	for n: Node3D in room._annexes():
		# (not what comes and goes on the tables)
		out.append(n.get_children().filter(func(c: Node) -> bool: return c is VisualInstance3D or c.get_class() == "Node3D" and (c as Node3D).visible and (c as Node3D).position.y < 0.5).size())
	for id in Works.JOBS:
		out.append(room._roam.closed(id))
	return out


func _begin() -> void:
	var moves := [room._droid]
	for k in room._dressing:
		var e = room._dressing[k]
		if e is Dictionary and e.has("leaves"):
			moves.append_array((e.leaves as Array).map(func(l): return l[0] if l is Array else l))
	var all: Array = room._annexes()
	var skip := func(n: Node) -> bool:
		return n in moves or n is TrooperRig or n is Node3D and not (n as Node3D).visible and not n in all
	_find_doorways()
	var boxes: Array = room._dressing.boxes.duplicate()
	_next = FloorMap.new([room.get_node("WarRoom")], _reach_of(boxes), skip)
	_next.after = _draw_plan.bind(_next, boxes, room._dressing.walls.duplicate(), doorways.map(func(d): return d.at))


static func _reach_of(boxes: Array) -> Rect2:
	var out := CrewPaths._reach(boxes[0], 0.0)
	for b in boxes:
		out = out.merge(CrewPaths._reach(b, 0.0))
	return out


## Every doorway there is has a casing; some have a door that slides.
func _find_doorways() -> void:
	doorways = []
	for f: MeshInstance3D in room.get_node("WarRoom").find_children("Frame*", "MeshInstance3D", true, false):
		var p := flat(f.global_position)
		if f.mesh == null or doorways.any(func(d): return (d.at as Vector2).distance_to(p) < 0.3):
			continue
		var out := flat(f.global_basis.z).normalized()
		var way := {"at": p, "out": out, "half": f.get_aabb().size.x / 2.0, "door": {}}
		for k in room._dressing:
			var e = room._dressing[k]
			if e is Dictionary and e.has("leaves") and e.has("at") and flat(e.at).distance_to(p) < 0.6:
				way.door = e
		doorways.append(way)


## (on the other thread) Everywhere it can stand. Of that, whatever it can get
## to along the walls and the furniture, clear of the doorways, is worth cleaning.
func _draw_plan(from: FloorMap, boxes: Array, walls: Array, doors: Array) -> void:
	var p := CrewPaths.new(boxes, walls, [[Vector2.ZERO, RoomDressing.DAIS_R + 0.06]])
	from.shut(p, ROOM)
	var found := {}
	var hall := CrewLife.annex((RoomDressing.HALL_X.x + RoomDressing.HALL_X.y) / 2.0, 11.0)
	var open: Array[Vector2i] = [CrewPaths.cell(p.nearest(flat(hall)))]
	var got := {open[0]: true}
	while not open.is_empty():
		var c: Vector2i = open.pop_back()
		var edge := false
		for d: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]:
			var e := c + d
			if not p._grid.is_in_boundsv(e) or p._grid.is_point_solid(e):
				edge = true
			elif not got.has(e):
				got[e] = true
				open.append(e)
		var q := Vector2(c) * CrewPaths.CELL
		if not edge or doors.any(func(d: Vector2) -> bool: return d.distance_squared_to(q) < 1.0):
			continue
		var where := CrewLife.room_at(Vector3(q.x, 0.0, q.y))
		if not where in NEVER:
			(found.get_or_add(where, []) as Array).append(q)
	_new = {"plan": p, "spots": found}


# ---------------------------------------------------------------- what it asks

static func flat(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)


func is_free(p: Vector2) -> bool:
	return map.gap(p, TIGHT) >= TIGHT - 0.0001 and (plan.is_free(p) or plan.nearest(p).distance_to(p) < CrewPaths.CELL * 1.12)


## May it roll from a to b, a small step? Out of a tight spot always.
func lets_it(a: Vector2, b: Vector2) -> bool:
	return is_free(b) or not is_free(a) and map.gap(b, ROOM) > map.gap(a, ROOM)


## The middle of the free bit of floor at `p`, or of the nearest to it.
func middle(p: Vector2) -> Vector2:
	return Vector2(CrewPaths.cell(p)) * CrewPaths.CELL if plan.is_free(p) else plan.nearest(p)


## Room for one only, where a man would have to wait for it.
func narrow(p: Vector2) -> bool:
	return room._roam.polite.narrow(room._roam._plans["hub"], p)


func doorway_by(p: Vector2, near: float) -> Dictionary:
	for d in doorways:
		if (d.at as Vector2).distance_squared_to(p) < near * near:
			return d
	return {}


## Metres it could go that way, 1.2 at most.
func room_to(p: Vector2, way: Vector2) -> float:
	var on := 0.0
	while on < 1.2 and plan.is_free(p + way * (on + 0.1)):
		on += 0.1
	return on


func open_line(a: Vector2, b: Vector2) -> bool:
	var n := ceili(a.distance_to(b) / 0.09)
	for k in range(1, n):
		if not plan.is_free(a.lerp(b, float(k) / n)):
			return false
	return true


## The way it faces along the nearest wall, or `like` where there's none.
func along_wall(p: Vector2, like: float) -> float:
	var best := INF
	var wall := Vector2.ZERO
	for i in 16:
		var d := Vector2.RIGHT.rotated(i * TAU / 16.0)
		var far := room_to(p, d)
		if far < best:
			best = far
			wall = d
	if best > 1.0:
		return like
	var a := atan2(-wall.y, wall.x)
	return a if absf(angle_difference(a, like)) < PI / 2.0 else a + PI


# ---------------------------------------------------------------- ways

## The way from a to b as points EVEN apart, its corners rounded off, kept to
## the nearer wall where there's one and room. Empty if there's none.
func way(a: Vector2, b: Vector2, crowd := []) -> PackedVector2Array:
	var mid := _evenly(plan.way(a, b, crowd))
	if mid.size() < 3:
		return mid
	var soft := _rounded(mid)
	var n := soft.size()
	var offs := PackedFloat32Array()
	offs.resize(n)
	for i in range(8, n - 8, 4):
		var p := soft[i]
		if not doorway_by(p, 1.15).is_empty() or narrow(p):
			continue
		var r := (soft[i + 2] - soft[i - 2]).normalized().orthogonal()
		var here := room_to(p, r)
		var there := room_to(p, -r)
		if minf(here, there) < 1.1 and absf(here - there) > 0.02:
			var off := HUG * plan.room_beside(p, r * HUG) if here < there else -HUG * plan.room_beside(p, -r * HUG)
			for k in 4:
				offs[i + k] = off
	# (from one side to the other over a metre or so)
	var sum := PackedFloat32Array([0.0])
	for i in n:
		sum.append(sum[i] + offs[i])
	var out := PackedVector2Array([soft[0]])
	for i in range(1, n - 1):
		var k := mini(10, mini(i, n - 1 - i))
		var off := (sum[i + k + 1] - sum[i - k]) / (2 * k + 1)
		var p := soft[i] + (soft[i + 1] - soft[i - 1]).normalized().orthogonal() * off
		out.append(p if is_free(p) else soft[i] if is_free(soft[i]) else mid[i])
	out.append(soft[-1])
	return _evenly(_rounded(out, 3))


static func _rounded(pts: PackedVector2Array, far := ROUND) -> PackedVector2Array:
	var n := pts.size()
	var sum := PackedVector2Array([Vector2.ZERO])
	for p in pts:
		sum.append(sum[-1] + p)
	var out := PackedVector2Array()
	for i in n:
		var k := mini(far, mini(i, n - 1 - i))
		out.append((sum[i + k + 1] - sum[i - k]) / (2 * k + 1))
	return out


static func _evenly(pts: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	if pts.is_empty():
		return out
	var total := CrewPaths.length(pts)
	var n := maxi(roundi(total / EVEN), 1)
	var i := 0
	var before := 0.0
	for k in n:
		var s := total * k / n
		while i < pts.size() - 2 and before + pts[i].distance_to(pts[i + 1]) < s:
			before += pts[i].distance_to(pts[i + 1])
			i += 1
		out.append(pts[i].lerp(pts[i + 1], (s - before) / maxf(pts[i].distance_to(pts[i + 1]), 0.0001)) if pts.size() > 1 else pts[0])
	out.append(pts[-1])
	return out


static func length(way: PackedVector2Array) -> float:
	return (way.size() - 1) * EVEN


static func on(way: PackedVector2Array, s: float) -> Vector2:
	var k := clampf(s / EVEN, 0.0, way.size() - 1.0)
	var i := mini(floori(k), way.size() - 2)
	return way[i].lerp(way[i + 1], k - i) if i >= 0 else way[0]


## The doorways on a way, in turn: {from, mid, to: metres along it, way, dir}.
## [null] if one of them doesn't open.
func gates(way: PackedVector2Array) -> Array:
	var out := []
	for d in doorways:
		var n: Vector2 = d.out
		var at: Vector2 = d.at
		var was := 0.0
		for i in range(0, way.size(), 2):
			var p := way[i] - at
			var side := p.dot(n)
			if i > 0 and was * side <= 0.0 and absf(side - was) > 0.0001 and absf(p.dot(n.orthogonal())) < float(d.half):
				if bool(d.door.get("sealed", false)):
					return [null]
				var s := i * EVEN
				out.append({"from": maxf(s - DOOR_IN, 0.0), "mid": s, "to": s + DOOR_OUT, "way": d, "dir": n * (1.0 if side > was else -1.0), "looked": false, "open": false, "waits": 0.0, "done": false})
				break
			was = side
	out.sort_custom(func(a, b): return a.mid < b.mid)
	return out
