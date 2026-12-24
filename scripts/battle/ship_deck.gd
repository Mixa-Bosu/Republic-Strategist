class_name ShipDeck
extends RefCounted
## Part 6 (boarding): the inside of a crippled Separatist ship, laid out on
## the battle grid and built from ThisisBranden's spaceship modules pack
## (https://thisisbranden.itch.io/spaceship-modules).
##
## The kit is made of 8 m modules. At scale 0.85 one module is exactly four
## battle tiles: three tiles of floor, then one tile that is wall or a door
## before the next module. Which module is what comes from the ship's own map
## (DeckPlans, v0.137; until then every ship was one straight corridor).
##
## plan() only works out the layout (tiles, doors, rooms, where things are);
## build() makes the 3D deck from it, with the roof and the top of every wall
## cut away so the battle camera sees inside; DeckLook dresses it.

const KITS := ["res://assets/models/hallway_kit.glb", "res://assets/models/hallway_kit_extras.glb"]
const S := 0.85          # kit scale: 8 m module -> 6.8 m = 4 tiles
const TILE := 1.7        # BattleView.CELL
const SHUTTLE_LONG := 8.3    ## the attack shuttle parked in the hangar, ramp tip to engines (the deck's craft are well under real size)
const SHUTTLE_Z := Vector2(-12.46, 9.0)   ## and the same in her own space, real size
const MOD := 4           # tiles per module
const CUT := 1.35        # walls are sliced off at this height (metres)
const FLOOR := 0
const CRATE := 1
const WALL := 2

const NORTH := DeckPlans.N
const SOUTH := DeckPlans.S
const EAST := DeckPlans.E
const WEST := DeckPlans.W
const WAYS := [NORTH, EAST, SOUTH, WEST]

const ROOM_NAMES := {
	"hangar": "Hangar", "bridge": "Bridge", "security": "Security station", "pods": "Escape pods",
	"barracks": "Droid racks", "stores": "Stores", "signals": "Signals room", "quarters": "Crew quarters",
	"ops": "Operations room", "hold": "Cargo hold",
}


# ================================================================ layout

## The inside of this drifting ship (Game's "prizes"): her class's own map, the
## way her commander runs her, and the same again on every visit (DeckPlans).
static func of(d: Dictionary) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = DeckPlans.seed_of(d)
	var p := plan(String(d.get("kind", d.get("deck", "frigate"))), rng, DeckPlans.habit(d))
	p.seed = DeckPlans.seed_of(d)      # (her crates look the same next time too)
	return p


## Works out a deck. ship: her class (or a deck size: its first class). habit:
## DeckPlans.HABITS. The same rng seed gives the same ship. Everything is in
## tiles: grid[x][y], x along the ship (hangar first, bridge last), y across.
static func plan(ship: String, rng: RandomNumberGenerator, habit := "book") -> Dictionary:
	ship = DeckPlans.kind_of(ship)
	var spec: Dictionary = DeckPlans.SHIPS[ship]
	var over := rng.randf() < 0.5
	var map := DeckPlans.rows(ship, over)
	var cols := MOD * String(map[0]).length() - 1
	var tall := MOD * map.size() - 1
	var grid := []
	for x in cols:
		var col := []
		col.resize(tall)
		col.fill(WALL)
		grid.append(col)
	var d := {
		"ship": ship, "size": String(spec.deck), "habit": habit, "cols": cols, "rows": tall, "grid": grid, "wait": int(spec.wait),
		"pieces": [],      # {name, mi, mj, rot, holes?, ways?, gate?}: kit pieces by module
		"doors": [],       # {cell, out: Vector2i, open, bulkhead?, bridge?}
		"rooms": [],       # {kind, cells, door, name}
		"posts": [],       # {cells, n, room, guard?}: where the garrison stands
		"props": [],       # {kind, cell, ...}: things the view puts down
		"poi": {},         # "console" / "helm" / "loot<n>" / "data" -> tile, "pods" -> tiles
		"deploy": [],      # where the boarding party starts
		"exits": [],       # the hangar's doors
		"cover": {},       # tile -> what a CRATE tile looks like (cargo if not listed)
		"lamps": [],       # {at, kind}
	}
	var at := func(m: Vector2i) -> String:
		return String(map[m.y])[m.x] if m.y >= 0 and m.y < map.size() and m.x >= 0 and m.x < String(map[0]).length() else "."
	var first := func(c: String) -> Vector2i:
		for x in String(map[0]).length():
			for y in map.size():
				if at.call(Vector2i(x, y)) == c:
					return Vector2i(x, y)
		return Vector2i(-1, -1)
	var hall := func(m: Vector2i) -> bool: return String(at.call(m)) in "#<>^v"
	# ---- what every room is on this one
	var rooms := {}
	for k in spec.rooms:
		var r: Array = spec.rooms[k]
		rooms[k] = {"kind": String(r[0]), "door": DeckPlans.way(r[1], over), "long": DeckPlans.way(r[2], over) if r.size() > 2 else Vector2i.ZERO, "at": first.call(k)}
	for pair in spec.get("swap", []):
		if rng.randf() < 0.5:
			_trade(rooms, pair[0], pair[1])
	if habit == "runner":
		_pods_near(rooms, first.call("B") + Vector2i(-1, 1), hall)
		d.wait = maxi(2, int(d.wait) - 2)
	# ---- the three big rooms and what opens into them
	var open := {}             # hall module -> [ways it opens into a big room]
	for big in ["H", "O", "C", "B"]:
		var c: Vector2i = first.call(big)
		if c.x < 0:
			continue
		var ways := [EAST] if big == "H" else ([WEST] if big in ["B", "C"] else [WEST, EAST])
		if big == "H" and spec.get("sealed", false):
			ways = []
		for w in ways:
			var m: Vector2i = c + Vector2i(1, 1) + w * 2
			open[m] = open.get(m, []) + [-w]
		for e in (spec.get("open", {}) as Dictionary).get(big, []):
			var m2 := Vector2i(int(e[0]), map.size() - 1 - int(e[1]) if over else int(e[1]))
			open[m2] = open.get(m2, []) + [WEST]
	_hangar(d, first.call("H"), open, spec.get("sealed", false), rng, habit)
	if first.call("O").x >= 0:
		_operations(d, first.call("O"))
	if first.call("C").x >= 0:
		_hold(d, first.call("C"), open, rng)
	var x: Vector2i = first.call("X")
	if x.x >= 0:
		var far := x
		while at.call(far + EAST) == "X":
			far += EAST
		d.props.append({"kind": "cannon", "from": x, "to": far})
	# ---- the corridors
	for mi in String(map[0]).length():
		for mj in map.size():
			var m := Vector2i(mi, mj)
			if not hall.call(m):
				continue
			_carve(grid, mi * MOD, mj * MOD, mi * MOD + 2, mj * MOD + 2)
			var gate := _gate_of(at.call(m), over)
			var ways: Array = open.get(m, []).duplicate()
			var into := ways.duplicate()
			for w in WAYS:
				if hall.call(m + w):
					ways.append(w)
					if w in [EAST, SOUTH] and w != gate and _gate_of(at.call(m + w), over) != -w:
						for i in 3:
							var c := m * MOD + (Vector2i(3, i) if w == EAST else Vector2i(i, 3))
							grid[c.x][c.y] = FLOOR
			for k in rooms:
				if rooms[k].at + rooms[k].door == m:
					ways.append(-(rooms[k].door as Vector2i))
			# (Into the hold or the hangar by a hole in its wall: the corridor
			# brings the door along.)
			if gate == Vector2i.ZERO and into.size() == 1 and ways.size() == 2 and ways[0] == -(ways[1] as Vector2i) and _needs_door(spec, map, m, over):
				gate = into[0]
				_door(d, m, gate)
			elif gate != Vector2i.ZERO:
				_door(d, m, gate, {"bulkhead": true})
			_hall(d, m, ways, gate, rng)
	# ---- the side rooms
	for k in rooms:
		_room(d, rooms[k], rng)
	_bridge(d, first.call("B"))
	_posts(d, map, hall, open, rooms, habit)
	_litter(d, rng, habit)
	if not d.poi.has("loot0"):
		_boxes(d, rng, 1, 0)      # (no stores on this one: it's in one of the other rooms)
	if habit == "hoard":
		_boxes(d, rng, 2, 1)
	# Nobody is posted right at a door (it would stand open from the start).
	for post in d.posts:
		post.cells = post.cells.filter(func(c):
			if grid[c.x][c.y] != FLOOR:
				return false
			for door in d.doors:
				if maxi(absi(c.x - door.cell.x), absi(c.y - door.cell.y)) <= 1:
					return false
			return true)
	d.posts = d.posts.filter(func(p): return not p.cells.is_empty())
	return d


static func _gate_of(c: String, over: bool) -> Vector2i:
	return {"<": WEST, ">": EAST, "^": SOUTH if over else NORTH, "v": NORTH if over else SOUTH}.get(c, Vector2i.ZERO)


## Does this corridor go into a big room where that room has no door of its own?
static func _needs_door(spec: Dictionary, map: Array, m: Vector2i, over: bool) -> bool:
	for big in spec.get("open", {}):
		for e in spec.open[big]:
			if m == Vector2i(int(e[0]), map.size() - 1 - int(e[1]) if over else int(e[1])):
				return true
	return false


static func _trade(rooms: Dictionary, a: String, b: String) -> void:
	var t: String = rooms[a].kind
	rooms[a].kind = rooms[b].kind
	rooms[b].kind = t


## The pods change places with whichever small room is fewest corridors from
## the bridge.
static func _pods_near(rooms: Dictionary, from: Vector2i, hall: Callable) -> void:
	var far := {from: 0}
	var queue := [from]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		for w in WAYS:
			if hall.call(c + w) and not far.has(c + w):
				far[c + w] = int(far[c]) + 1
				queue.append(c + w)
	var pods := ""
	var best := ""
	for k in rooms:
		var r: Dictionary = rooms[k]
		if r.long != Vector2i.ZERO:
			continue
		if r.kind == "pods":
			pods = k
		if best == "" or int(far.get(r.at + r.door, 99)) < int(far.get(rooms[best].at + rooms[best].door, 99)):
			best = k
	if pods != "" and int(far.get(rooms[pods].at + rooms[pods].door, 99)) > int(far.get(rooms[best].at + rooms[best].door, 99)):
		_trade(rooms, pods, best)


static func _carve(grid: Array, x0: int, y0: int, x1: int, y1: int) -> void:
	for x in range(x0, x1 + 1):
		for y in range(y0, y1 + 1):
			if x >= 0 and x < grid.size() and y >= 0 and y < grid[0].size():
				grid[x][y] = FLOOR


static func _cells(x0: int, y0: int, x1: int, y1: int) -> Array:
	var out := []
	for x in range(x0, x1 + 1):
		for y in range(y0, y1 + 1):
			out.append(Vector2i(x, y))
	return out


## The tile between module m and the next one that way: a door goes there.
static func _between(m: Vector2i, w: Vector2i) -> Vector2i:
	return m * MOD + Vector2i(1, 1) + w * 2


static func _door(d: Dictionary, m: Vector2i, w: Vector2i, more := {}) -> Vector2i:
	var c := _between(m, w)
	d.grid[c.x][c.y] = FLOOR
	var door := {"cell": c, "out": w, "open": false}
	door.merge(more)
	d.doors.append(door)
	return c


## How far a kit piece is turned so that what it has towards +z looks this way.
static func _turn(w: Vector2i) -> int:
	return {SOUTH: 0, EAST: 90, NORTH: 180, WEST: -90}[w]


## The hangar: the attack shuttle has set you down in it (CineShuttle.land).
static func _hangar(d: Dictionary, at: Vector2i, open: Dictionary, sealed: bool, rng: RandomNumberGenerator, habit: String) -> void:
	var o := at * MOD
	_carve(d.grid, o.x, o.y, o.x + 10, o.y + 10)
	var exits := []
	for m in open:
		if m.x == at.x + 3 and (open[m] as Array).has(WEST):
			exits.append(_between(m, WEST))
	exits.sort()
	if sealed:
		# Her own door is on the stern side, behind the shuttle, and stays shut.
		d.pieces.append({"name": "Room_Big_Square", "mi": at.x, "mj": at.y + 1, "rot": -90, "holes": exits.map(func(c): return [c, EAST])})
		d.props.append({"kind": "sealed", "cell": Vector2i(o.x - 1, o.y + 5), "out": WEST})
	else:
		d.pieces.append({"name": "Room_Big_Square", "mi": at.x + 2, "mj": at.y + 1, "rot": 90})
		_door(d, at + Vector2i(2, 1), EAST)
	d.exits = exits
	d.rooms.append({"kind": "hangar", "cells": _cells(o.x, o.y, o.x + 10, o.y + 10), "door": exits[0], "name": ROOM_NAMES.hangar})
	# The attack shuttle stands at the stern, where she set you down, and
	# nobody can stand under her. (Until v0.130 it was the gunship that was
	# parked on these squares, which is why the prop is still called "laat".)
	for x in range(0, 5):
		for y in range(3, 8):
			d.grid[o.x + x][o.y + y] = WALL
	d.props.append({"kind": "laat", "cell": o + Vector2i(2, 5)})
	# Two of her own fighters in the corners behind.
	for y in [0, 8]:
		for x in 3:
			for k in 3:
				d.grid[o.x + x][o.y + y + k] = WALL
		d.props.append({"kind": "craft", "cell": o + Vector2i(1, y + 1), "face": EAST})
	for x in range(3, 7):
		for y in 11:
			if x >= 5 or y <= 2 or y >= 8:
				d.deploy.append(o + Vector2i(x, y))
	for c in [Vector2i(7, 2), Vector2i(7, 8), Vector2i(8, 4), Vector2i(8, 6), Vector2i(9, 1), Vector2i(9, 9), Vector2i(10, 3), Vector2i(10, 7)]:
		var t: Vector2i = o + c
		if rng.randf() < 0.8 and not exits.any(func(e): return e.y == t.y and t.x >= e.x - 2):
			d.grid[t.x][t.y] = CRATE
	for l in [Vector2(1, 2), Vector2(1, 8), Vector2(8, 5)]:
		d.lamps.append({"at": Vector2(o) + l, "kind": "big"})
	if habit == "greeters":
		d.posts.append({"cells": _cells(o.x + 8, o.y, o.x + 10, o.y + 10), "n": 2, "room": "hangar"})


## The operations room: a table in the middle with the whole war on it, and
## stations round the wall.
static func _operations(d: Dictionary, at: Vector2i) -> void:
	var o := at * MOD
	var mid := o + Vector2i(5, 5)
	var cells := _round(d, mid)
	d.pieces.append({"name": "Room_Big_Round_TwoDoor", "mi": at.x + 2, "mj": at.y + 1, "rot": 90})
	_door(d, at + Vector2i(2, 1), EAST)
	_door(d, at + Vector2i(0, 1), WEST)
	d.rooms.append({"kind": "ops", "cells": cells, "door": Vector2i(o.x - 1, mid.y), "name": ROOM_NAMES.ops})
	for c in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
		var t: Vector2i = mid + c
		d.grid[t.x][t.y] = CRATE
		d.cover[t] = "none"
	d.props.append({"kind": "optable", "cell": mid})
	for c in [Vector2i(-3, -2), Vector2i(-3, 2), Vector2i(3, -2), Vector2i(3, 2), Vector2i(-1, -4), Vector2i(1, -4), Vector2i(-1, 4), Vector2i(1, 4)]:
		var t2: Vector2i = mid + c
		d.grid[t2.x][t2.y] = CRATE
		d.cover[t2] = "console"
	var free := cells.filter(func(c): return d.grid[c.x][c.y] == FLOOR)
	d.posts.append({"cells": free.filter(func(c): return c.x > mid.x), "n": 2, "room": "ops"})
	d.posts.append({"cells": free.filter(func(c): return c.x <= mid.x and absi(c.y - mid.y) >= 3), "n": 1, "room": "ops"})
	for l in [Vector2(-4, 0), Vector2(4, 0)]:
		d.lamps.append({"at": Vector2(mid) + l, "kind": "big"})


## The floor of a round room, three modules across.
static func _round(d: Dictionary, mid: Vector2i) -> Array:
	var cells := []
	for x in range(mid.x - 5, mid.x + 6):
		for y in range(mid.y - 5, mid.y + 6):
			if Vector2(x - mid.x, y - mid.y).length() <= 5.3:
				d.grid[x][y] = FLOOR
				cells.append(Vector2i(x, y))
	return cells


## The cargo hold: containers in rows, taller than a man, with ways between
## them. Every ship is loaded a little differently.
static func _hold(d: Dictionary, at: Vector2i, open: Dictionary, rng: RandomNumberGenerator) -> void:
	var o := at * MOD
	_carve(d.grid, o.x, o.y, o.x + 10, o.y + 10)
	var holes := []
	for m in open:
		if m.x == at.x + 3 and (open[m] as Array).has(WEST):
			holes.append([_between(m, WEST), EAST])
	d.pieces.append({"name": "Room_Big_Square", "mi": at.x, "mj": at.y + 1, "rot": -90, "holes": holes})
	_door(d, at + Vector2i(0, 1), WEST)
	var cells := _cells(o.x, o.y, o.x + 10, o.y + 10)
	d.rooms.append({"kind": "hold", "cells": cells, "door": Vector2i(o.x - 1, o.y + 5), "name": ROOM_NAMES.hold})
	# Four stacks of rows; each row is a long container, or two short ones with
	# a gap to slip through.
	for row in [1, 4, 6, 9]:
		var x := 1 + rng.randi() % 2
		while x <= 8:
			var long := 3 if rng.randf() < 0.45 and x <= 7 else 2
			if rng.randf() < 0.82:
				var box := []
				for i in long:
					var t := o + Vector2i(x + i, row)
					d.grid[t.x][t.y] = WALL
					box.append(t)
				d.props.append({"kind": "container", "cells": box})
			x += long + 1 + (1 if rng.randf() < 0.35 else 0)
	for c in [Vector2i(3, 2), Vector2i(7, 3), Vector2i(4, 7), Vector2i(8, 8), Vector2i(10, 5), Vector2i(2, 5)]:
		var t3: Vector2i = o + c + Vector2i(0, rng.randi() % 2)
		if rng.randf() < 0.75 and d.grid[t3.x][t3.y] == FLOOR:
			d.grid[t3.x][t3.y] = CRATE
	var free := cells.filter(func(c): return d.grid[c.x][c.y] == FLOOR)
	d.posts.append({"cells": free.filter(func(c): return c.x >= o.x + 5 and c.y < o.y + 5), "n": 2, "room": "hold"})
	d.posts.append({"cells": free.filter(func(c): return c.x >= o.x + 5 and c.y > o.y + 5), "n": 2, "room": "hold"})
	for l in [Vector2(2, 3), Vector2(8, 3), Vector2(2, 8), Vector2(8, 8)]:
		d.lamps.append({"at": Vector2(o) + l, "kind": "big"})


## The bridge: a ring of stations round the holo-table, the helm at the far end.
static func _bridge(d: Dictionary, at: Vector2i) -> void:
	var o := at * MOD
	var mid := o + Vector2i(5, 5)
	var cells := _round(d, mid)
	d.pieces.append({"name": "Room_Big_Round", "mi": at.x, "mj": at.y + 1, "rot": -90})
	var door := _door(d, at + Vector2i(0, 1), WEST, {"bridge": true})
	d.rooms.append({"kind": "bridge", "cells": cells, "door": door, "name": ROOM_NAMES.bridge})
	d.poi["helm"] = o + Vector2i(9, 5)
	d.leader = o + Vector2i(8, 5)
	for c in [Vector2i(0, 0), Vector2i(-2, -3), Vector2i(-2, 3), Vector2i(2, -3), Vector2i(2, 3), Vector2i(4, -2), Vector2i(4, 2), Vector2i(-3, -1), Vector2i(-3, 1)]:
		var t: Vector2i = mid + c
		d.grid[t.x][t.y] = CRATE
		d.cover[t] = "holotable" if c == Vector2i(0, 0) else "console"
	# (The helm's own desk stands behind the man at it.)
	d.grid[mid.x + 5][mid.y] = CRATE
	d.cover[mid + Vector2i(5, 0)] = "none"
	d.props.append({"kind": "helm", "cell": d.poi.helm, "face": WEST})
	for l in [Vector2(-3, -3), Vector2(-3, 3)]:
		d.lamps.append({"at": Vector2(mid) + l, "kind": "big"})
	d.lamps.append({"at": Vector2(mid) + Vector2(4, 0), "kind": "bridge"})


## One module of corridor: the piece that opens the ways it has to.
static func _hall(d: Dictionary, m: Vector2i, ways: Array, gate: Vector2i, rng: RandomNumberGenerator) -> void:
	var name := ""
	var rot := 0
	var lit: bool = (m.x + m.y) % 2 == 0
	if gate != Vector2i.ZERO:
		name = "Hall_Door_End"                         # (its door is on -z)
		rot = _turn(-gate)
	else:
		match ways.size():
			4:
				name = "Hall_Junction_X"
			3:
				name = "Hall_Junction_T"               # shut on -z
				for w in WAYS:
					if not ways.has(w):
						rot = _turn(-w)
			2:
				if ways[0] == -(ways[1] as Vector2i):
					name = "Hall_Light" if lit else "Hall_NoLight"
					rot = 90 if (ways[0] as Vector2i).y == 0 else 0
				else:
					name = "Hall_Light_90Turn" if lit else "Hall_NoLight__90Turn"      # opens -x and +z
					for w in WAYS:
						if ways.has(w) and ways.has(_right(w)):
							rot = _turn(w)
			_:
				name = "Hall_End"                      # opens +z
				rot = _turn(ways[0]) if not ways.is_empty() else 0
	d.pieces.append({"name": name, "mi": m.x, "mj": m.y, "rot": rot, "ways": ways, "gate": gate})
	if lit or ways.size() != 2:
		d.lamps.append({"at": Vector2(m * MOD) + Vector2(1, 1), "kind": "hall", "n": m.x + m.y})


## The way on a man's right as he looks along w.
static func _right(w: Vector2i) -> Vector2i:
	return Vector2i(-w.y, w.x)


## A side room: its door towards the corridor, one module of it, or two with a
## long one.
static func _room(d: Dictionary, r: Dictionary, rng: RandomNumberGenerator) -> void:
	var grid: Array = d.grid
	var m: Vector2i = r.at
	var out: Vector2i = r.door
	var long: Vector2i = r.long
	var o := m * MOD
	var a := o
	var b := o + Vector2i(2, 2)
	var name := "Room_Small"
	if long != Vector2i.ZERO:
		if long.x + long.y > 0:
			b += long * MOD
		else:
			a += long * MOD
		# (Room_Long_R goes on to the right of its door as you look at it from
		# inside the piece: +x with the door on +z.)
		name = "Room_Long_R" if long == -_right(out) else "Room_Long_L"
	_carve(grid, a.x, a.y, b.x, b.y)
	d.pieces.append({"name": name, "mi": m.x, "mj": m.y, "rot": _turn(out)})
	var door := _door(d, m, out)
	var mid := o + Vector2i(1, 1)
	var back := mid - out                              # the middle of the wall across from the door
	var cells := _cells(a.x, a.y, b.x, b.y)
	var kind := String(r.kind)
	d.rooms.append({"kind": kind, "cells": cells, "door": door, "name": ROOM_NAMES.get(kind, kind)})
	var free: Array = cells.duplicate()
	var along := _right(out)
	match kind:
		"security":
			d.poi["console"] = back
			d.props.append({"kind": "console", "cell": back, "face": out})
			free.erase(back)
			d.posts.append({"cells": free, "n": 1, "room": kind})
		"signals":
			# Her transmitters: a terminal between two banks of machines.
			d.poi["data"] = back
			d.props.append({"kind": "data", "cell": back, "face": out})
			free.erase(back)
			for k in [-1, 1]:
				_stand(d, back + along * k, "server", free, out)
			d.posts.append({"cells": free, "n": 1, "room": kind})
		"pods":
			var pods := []
			for k in [-1, 0, 1]:
				pods.append(back + along * k)
				free.erase(back + along * k)
			d.poi["pods"] = pods
			d.pod_door = door
			d.props.append({"kind": "pods", "cells": pods, "face": out})
			d.posts.append({"cells": free, "n": 2 if d.habit == "runner" else 1, "room": kind})
		"barracks", "quarters":
			# Racks (or bunks) down the wall across from the door; whoever is in
			# there stands in front of them.
			for c in cells:
				if (c - back) * out == Vector2i.ZERO and absi((c - back).x + (c - back).y) % 2 == 1:
					_stand(d, c, "rack" if kind == "barracks" else "bunk", free, out)
			d.posts.append({"cells": free, "n": 3 if long != Vector2i.ZERO else 2, "room": "barracks"})
		"stores":
			for k in [-1, 1]:
				_stand(d, back + along * k, "", free, out)
			_box(d, back, out)
			free.erase(back)
			d.posts.append({"cells": free, "n": 1, "room": kind})
	d.lamps.append({"at": Vector2(o) + Vector2(1, 1) + Vector2(long) * 2.0, "kind": "room", "room": kind})


static func _stand(d: Dictionary, c: Vector2i, what: String, free: Array, face := Vector2i.ZERO) -> void:
	d.grid[c.x][c.y] = CRATE
	if what != "":
		d.cover[c] = what
		d.get_or_add("faces", {})[c] = face
	free.erase(c)


## A strongbox against the wall on this tile.
static func _box(d: Dictionary, c: Vector2i, face: Vector2i) -> void:
	var n := 0
	while d.poi.has("loot%d" % n):
		n += 1
	d.poi["loot%d" % n] = c
	d.props.append({"kind": "loot", "poi": "loot%d" % n, "cell": c, "face": face})


## Who stands in the corridors and on the bridge. The first corridor is the
## picket line, a bulkhead has its own guard, and so has every crossing.
static func _posts(d: Dictionary, map: Array, hall: Callable, open: Dictionary, rooms: Dictionary, habit: String) -> void:
	for p in d.pieces.duplicate():
		if not p.has("ways"):
			continue
		var m := Vector2i(p.mi, p.mj)
		var into: Array = open.get(m, [])
		var first: bool = m.x == 3 and into.has(WEST)
		var n := 0
		if first:
			n = 0 if habit == "greeters" else (2 if d.exits.size() == 1 else 1)
		elif p.gate != Vector2i.ZERO:
			n = 2
		elif (p.ways as Array).size() >= 3:
			n = 1
		if n > 0:
			var o := m * MOD
			d.posts.append({"cells": _cells(o.x, o.y, o.x + 2, o.y + 2), "n": n, "room": "corridor", "first": first})
	var b := {}
	for r in d.rooms:
		if r.kind == "bridge":
			b = r
	var bx: int = b.door.x + 1
	d.posts.append({"cells": b.cells.filter(func(c): return c.x >= bx + 5 and c != d.poi.helm and c != d.leader), "n": 3 if habit == "bridge" else 2, "room": "bridge", "guard": true})
	d.posts.append({"cells": b.cells.filter(func(c): return c.x < bx + 5), "n": 1, "room": "bridge"})


## Cargo along the corridors: something to get behind every few steps, and
## never a wall across. "walls": they have been piled up on purpose.
static func _litter(d: Dictionary, rng: RandomNumberGenerator, habit: String) -> void:
	var grid: Array = d.grid
	var piled := habit == "walls"
	for p in d.pieces:
		if not p.has("ways"):
			continue
		var o := Vector2i(p.mi, p.mj) * MOD
		var ways: Array = p.ways
		var spots := []
		if ways.size() == 2 and ways[0] == -(ways[1] as Vector2i):
			var along: Vector2i = EAST if (ways[0] as Vector2i).y == 0 else SOUTH
			var side := _right(along)
			var i := rng.randi() % 3
			var k := 1 if rng.randf() < 0.5 else -1
			var mid := o + Vector2i(1, 1)
			spots.append(mid + along * (i - 1) + side * k)
			if rng.randf() < 0.6:
				spots.append(mid + along * ((i + 1 + rng.randi() % 2) % 3 - 1) - side * k)
			if piled:
				# Two out of three tiles across, and a gap to go through.
				spots = [mid + along * (i - 1) + side * k, mid + along * (i - 1), mid + along * ((i + 1 + rng.randi() % 2) % 3 - 1) - side * k]
		elif rng.randf() < (0.9 if piled else 0.4):
			spots.append(o + Vector2i(0 if rng.randf() < 0.5 else 2, 0 if rng.randf() < 0.5 else 2))
		for c in spots:
			if _crate(d, c) and piled and ways.size() == 2:
				d.cover[c] = "barrier"
				d.get_or_add("faces", {})[c] = ways[0]


## A crate there, if nobody's way is shut by it: not in front of a door, and
## every tile that could be walked to still can be.
static func _crate(d: Dictionary, c: Vector2i) -> bool:
	if d.grid[c.x][c.y] != FLOOR:
		return false
	for door in d.doors:
		if absi(c.x - door.cell.x) + absi(c.y - door.cell.y) <= 1:
			return false
	for id in d.poi:
		if d.poi[id] is Vector2i and d.poi[id] == c or d.poi[id] is Array and (d.poi[id] as Array).has(c):
			return false
	var was: int = (depths(d) as Dictionary).size()
	d.grid[c.x][c.y] = CRATE
	if depths(d).size() < was - 1:
		d.grid[c.x][c.y] = FLOOR
		return false
	return true


## Strongboxes in rooms that have a wall free, each with so many more droids to
## watch it ("hoard": two of them, one each).
static func _boxes(d: Dictionary, rng: RandomNumberGenerator, many: int, men: int) -> void:
	var at := []
	for r in d.rooms:
		if not r.kind in ["security", "signals", "barracks", "quarters", "pods"]:
			continue
		# Any free tile along a wall, away from the door.
		for c in r.cells:
			if d.grid[c.x][c.y] != FLOOR or absi(c.x - r.door.x) + absi(c.y - r.door.y) <= 2:
				continue
			if d.poi.values().any(func(v): return v is Vector2i and v == c or v is Array and (v as Array).has(c)):
				continue
			for w in WAYS:
				var n: Vector2i = c + w
				if n.x < 0 or n.y < 0 or n.x >= d.cols or n.y >= d.rows or d.grid[n.x][n.y] == WALL:
					at.append([r, c, -w])
					break
	var done := []
	while done.size() < many and not at.is_empty():
		var pick: Array = at.pop_at(rng.randi() % at.size())
		if done.has(pick[0].door):
			continue
		done.append(pick[0].door)
		_box(d, pick[1], pick[2])
		for p in d.posts:
			if p.cells.has(pick[1]):
				p.cells.erase(pick[1])
				p.n += men


## How far every tile is from the hangar's doors, by the corridors.
static func depths(d: Dictionary) -> Dictionary:
	var far := {}
	var queue := []
	for e in d.exits:
		far[e] = 0
		queue.append(e)
	var head := 0
	while head < queue.size():
		var c: Vector2i = queue[head]
		head += 1
		for w in WAYS:
			var n: Vector2i = c + w
			if n.x < 0 or n.y < 0 or n.x >= int(d.cols) or n.y >= int(d.rows) or far.has(n) or d.grid[n.x][n.y] != FLOOR:
				continue
			far[n] = int(far[c]) + 1
			queue.append(n)
	return far


## The last bulkhead before the bridge: everybody has to come through it.
static func last_gate(d: Dictionary) -> Dictionary:
	var far := depths(d)
	var best := {}
	for x in d.doors:
		if x.get("bulkhead", false) and (best.is_empty() or int(far.get(x.cell, 0)) > int(far.get(best.cell, 0))):
			best = x
	return best


## Tile -> index into d.doors.
static func door_map(d: Dictionary) -> Dictionary:
	var out := {}
	for i in d.doors.size():
		out[d.doors[i].cell] = i
	return out


## The room a tile belongs to ("" in the corridor).
static func room_at(d: Dictionary, c: Vector2i) -> Dictionary:
	for r in d.rooms:
		if r.cells.has(c):
			return r
	return {}


# ================================================================ 3D

const CUT_SHADER := """
shader_type spatial;
render_mode cull_disabled;
// A kit piece with its roof and upper walls sliced away. The inside of the
// cut walls is drawn as a flat dark cap so they read as solid.
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform float glow = 0.0;
uniform float cut = 1.35;
uniform vec3 cap : source_color = vec3(0.025, 0.03, 0.04);
uniform float curb = 0.24;
varying float wy;
void vertex() {
	// (The gratings along the walls stand a hand high in the kit: whoever is on
	// one sank into it to his ankles. They lie flush with the deck here.)
	if ((MODEL_MATRIX * vec4(VERTEX, 1.0)).y < curb) {
		VERTEX.y *= 0.05;
	}
	wy = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}
void fragment() {
	if (wy > cut) {
		discard;
	}
	vec3 a = texture(tex, UV).rgb * tint.rgb;
	if (FRONT_FACING) {
		ALBEDO = a;
		EMISSION = a * glow;
		ROUGHNESS = 0.85;
	} else {
		ALBEDO = cap;
		ROUGHNESS = 1.0;
		SPECULAR = 0.0;
	}
}
"""

static var _meshes := {}      # piece name -> Mesh
static var _mats := {}        # source material id -> ShaderMaterial
static var _shader: Shader
static var _white: ImageTexture


static func _load_kit() -> void:
	if not _meshes.is_empty():
		return
	for path in KITS:
		var sc: PackedScene = load(path)
		if sc == null:
			continue
		var root := sc.instantiate()
		for c in root.get_children():
			if c is MeshInstance3D:
				_meshes[String(c.name)] = (c as MeshInstance3D).mesh
		root.free()


static func _cut_mat(m: Material, tint: Color) -> ShaderMaterial:
	var key := str(m.get_instance_id() if m != null else 0) + tint.to_html()
	if _mats.has(key):
		return _mats[key]
	if _shader == null:
		_shader = Shader.new()
		_shader.code = CUT_SHADER
	if _white == null:
		var img := Image.create(2, 2, false, Image.FORMAT_RGB8)
		img.fill(Color.WHITE)
		_white = ImageTexture.create_from_image(img)
	var sm := ShaderMaterial.new()
	sm.shader = _shader
	var bm := m as BaseMaterial3D
	var col := tint
	var glow := 0.0
	var tex: Texture2D = _white
	if bm != null:
		if bm.albedo_texture != null:
			tex = bm.albedo_texture
		col = Color(bm.albedo_color.r * tint.r, bm.albedo_color.g * tint.g, bm.albedo_color.b * tint.b)
		if bm.emission_enabled:
			glow = 1.6
			col = Color.WHITE
	sm.set_shader_parameter("tex", tex)
	sm.set_shader_parameter("tint", col)
	sm.set_shader_parameter("glow", glow)
	sm.set_shader_parameter("cut", CUT)
	_mats[key] = sm
	return sm


## One kit piece, scaled to the battle grid, with the cut-away material.
## holes: boxes (in the piece's own space) that are cut out of it.
static func piece(pname: String, tint: Color, holes: Array = []) -> MeshInstance3D:
	_load_kit()
	var n := MeshInstance3D.new()
	var mesh: Mesh = _meshes.get(pname)
	if mesh == null:
		return n
	if not holes.is_empty():
		var key := pname + str(holes)
		if not _meshes.has(key):
			_meshes[key] = _pierced(mesh, holes)
		mesh = _meshes[key]
	n.mesh = mesh
	for i in mesh.get_surface_count():
		n.set_surface_override_material(i, _cut_mat(mesh.surface_get_material(i), tint))
	n.scale = Vector3.ONE * S
	return n


## The same mesh with boxes cut out of it (a doorway where the kit has none).
## Every triangle is cut along the sides of the box and what lies inside goes.
static func _pierced(mesh: Mesh, holes: Array) -> ArrayMesh:
	var out := ArrayMesh.new()
	for s in mesh.get_surface_count():
		var a := mesh.surface_get_arrays(s)
		var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var ns: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV] if a[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(vs.size()))
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in range(0, idx.size(), 3):
			var polys := [[]]
			for k in 3:
				var v := idx[i + k]
				polys[0].append([vs[v], ns[v], uv[v] if v < uv.size() else Vector2.ZERO])
			for box in holes:
				var kept := []
				for poly in polys:
					kept.append_array(_outside(poly, box))
				polys = kept
			for poly in polys:
				for k in range(1, poly.size() - 1):
					for c in [poly[0], poly[k], poly[k + 1]]:
						st.set_normal(c[1])
						st.set_uv(c[2])
						st.add_vertex(c[0])
		st.index()
		out = st.commit(out)
		out.surface_set_material(s, mesh.surface_get_material(s))
	return out


## The parts of a flat shape that are not in the box.
static func _outside(poly: Array, box: AABB) -> Array:
	var room := AABB(poly[0][0], Vector3.ZERO)
	for c in poly:
		room = room.expand(c[0])
	if not room.grow(0.0001).intersects(box):
		return [poly]
	var out := []
	var rest := poly
	for axis in 3:
		for side in 2:
			var edge: float = box.position[axis] if side == 0 else box.end[axis]
			var parts := _split(rest, axis, edge, side == 0)
			if parts[0].size() >= 3:
				out.append(parts[0])
			rest = parts[1]
			if rest.size() < 3:
				return out
	return out


## A flat shape cut in two at one coordinate: [beyond the edge, on the box's side].
static func _split(poly: Array, axis: int, edge: float, low: bool) -> Array:
	var far := []
	var near := []
	for i in poly.size():
		var a: Array = poly[i]
		var b: Array = poly[(i + 1) % poly.size()]
		var da: float = (edge - a[0][axis]) if low else (a[0][axis] - edge)
		var db: float = (edge - b[0][axis]) if low else (b[0][axis] - edge)
		(far if da > 0.0 else near).append(a)
		if (da > 0.0) != (db > 0.0):
			var t := da / (da - db)
			var c := [a[0].lerp(b[0], t), a[1].lerp(b[1], t), a[2].lerp(b[2], t)]
			far.append(c)
			near.append(c)
	return [far, near]


## Where a tile is in the deck's own space (the same as BattleView.cell_pos).
static func tile_pos(d: Dictionary, c: Vector2) -> Vector3:
	return Vector3((c.x - (int(d.cols) - 1) / 2.0) * TILE, 0.0, (c.y - (int(d.rows) - 1) / 2.0) * TILE)


## A doorway through a piece's outer wall at this tile, as a box in the piece's
## own space.
static func _hole(p: Dictionary, cell: Vector2i, w: Vector2i) -> AABB:
	var from := Vector2(cell) - Vector2(MOD * int(p.mi) + 1, MOD * int(p.mj) + 1)
	var side := Vector2(absi(w.y), absi(w.x)) * 0.88
	var deep := Vector2(absi(w.x), absi(w.y)) * 0.62
	var a := (from - side - deep) * TILE / S
	var b := (from + side + deep) * TILE / S
	var turn := Basis(Vector3.UP, -deg_to_rad(float(p.rot)))
	var u := turn * Vector3(a.x, 0.06, a.y)
	var v := turn * Vector3(b.x, 9.0, b.y)
	return AABB(u, Vector3.ZERO).expand(v)


## Builds the deck under 'parent'. Returns what the view needs to animate:
## {"doors": [ {top, bottom} per door ]} (the marks are DeckLook.dress's).
static func build(d: Dictionary, parent: Node3D) -> Dictionary:
	var out := {"doors": []}
	var tint := DeckLook.tint(d)
	for p in d.pieces:
		var n := piece(String(p.name), tint, (p.get("holes", []) as Array).map(func(h): return _hole(p, h[0], h[1])))
		n.position = tile_pos(d, Vector2(MOD * int(p.mi) + 1, MOD * int(p.mj) + 1))
		n.rotation_degrees.y = float(p.rot)
		parent.add_child(n)
	# Doors: two leaves that part, the kit's own.
	for door in d.doors:
		var leaves := _leaves(d, parent, door.cell, door.out, tint)
		out.doors.append({"top": leaves[0], "bottom": leaves[1], "open": false})
	return out


static func _leaves(d: Dictionary, parent: Node3D, cell: Vector2i, way: Vector2i, tint: Color) -> Array:
	var holder := Node3D.new()
	var out_dir := Vector2(way)
	holder.position = tile_pos(d, Vector2(cell) + out_dir * 0.25)
	holder.rotation.y = atan2(out_dir.x, out_dir.y)
	parent.add_child(holder)
	var top := piece("Door_Small_Top", tint)
	var bottom := piece("Door_Small_Bottom", tint)
	holder.add_child(top)
	holder.add_child(bottom)
	return [top, bottom]
