class_name FieldMap
extends RefCounted
## The open fields ground missions are fought on: bigger than a small field (14x9
## tiles), with two or three droid buildings, hills you can shoot from, and cover
## laid out in groups you can move between.
##
## make(spec, rng) returns
##   cols, rows, grid   the battle grid (battle.gd's FLOOR / CRATE / WALL)
##   sites              the buildings (Compound.place), the main one first
##   mounds             the hills in metres, for Terrain: [{c, half, up, ease}]
##   lift               tile -> 0..1, how far up a hill it lies (flat tiles left out)
##   decks              raised platforms: [{top: Rect2i, ramps: [{rect, way}]}]: way points up the ramp
##   ramps              ramp tile -> way
##   start              where your men go, nearest the middle first
##   zone               the landing zone (hold, rescue, escort), or an empty Rect2i
##   guns               the two gun positions of "cannon": [Rect2i]
##   gens               the generators of a power station, or where the charges go on the siege gun: [Rect2i]
##   core               the shield projector (3x3, it stands on the middle tile), or empty
##   dome               where a shield can stand: {mid, r} in tiles, or {}
##   relay              the relay's tile, or (-1, -1)
##   canal, bridge, catwalk   a canal across the whole field and the two ways over it, or empty
##   roads              the streets of a city: [Rect2i]
##   tanks              droid tanks: [{rect, mid (the tile the unit stands on), way (where it points)}]
##   armour             where a tank of ours stands: the same, or {}
##   landmark           a wreck on the field, right by the landing zone, or the shuttle on the docks (Rect2i), or empty
##   wall               the base's own wall (Compound.place), or {}: see spec.wall
##   gate               the locked gate in it, or (-1, -1)
##   plates             plated ground: their base's yard, the pad on the docks ([Rect2i])
##   posts              where droids stand, in groups: [[tiles]], the goal's own first
##   edges              where more droids walk in, by side: {"right": [tiles], ...}
##   must               tiles a man has to be able to reach
##   trench             trenches, shell holes and mud (Trenches, Mimban), or null
##   line               the tiles of the trench that has to be taken or held: tile -> true, or {}
##
## A hill can be walked up from any side; a platform only by its ramps
## (battle.gd's can_step). Paved worlds get platforms, the others mostly hills.
##
## spec: {cols, rows, sites: [[plan names], ...], hills, paved, start ("left" or
## "zone"), zone ("start", "right", "" for none), guns, gens, relay, posts,
## core (a shield projector), big (the siege gun: guns[0], with gens on it),
## landmark (Vector2i, its size in tiles; needs a zone out on the field),
## wall ("gate": their base's outer wall down the far side, with one locked
## gate in it; "north": along the top, you are inside it already),
## city ("canal": a canal with a bridge, the charges on it are gens; "streets":
## two streets that cross, with a building on every corner; "square": a command
## post in the middle, zone, with a street up to it from either side), tanks (how
## many of theirs), armour (one of ours comes with you), trench ("assault": yours
## and theirs, with no man's land between them; "line": only yours, and a way
## into it from the side), mire (the ground of Mimban: shell holes, deep mud and,
## where there is room, a short old trench)}. zone can be "docks" too: the pad
## beside their commander's shuttle.

const FLOOR := 0
const CRATE := 1
const WALL := 2
const GAP := 3                # nothing to stand on: the canal. No cover, and nothing to look round
const CELL := 1.7             # BattleView.CELL
const HILL_UP := 1.8          # metres: a man up there sees over a man down here
const HILL_EASE := 3.4        # metres of slope all round (two tiles)
const DECK_ODDS := 0.3        # a platform instead of a hill, where the ground isn't paved
const RAMP := 2               # tiles from the ground to a platform's top
const COVER := 0.19           # how much of the open ground is cover
const CLOSE := 9.0            # tiles between where you start and the nearest guard
const START_W := 3            # columns kept clear on your side
const YARD := 4               # columns the base's wall takes up, with what you see of the yard behind it
const SHUTTLE := Vector2i(3, 5)     # tiles the commander's shuttle stands on
const SIEGE_GUN := Vector2i(4, 5)   # ... and their siege gun
const CANAL := 5                     # tiles across the canal
const TANK := Vector2i(4, 3)         # a tank, with its nose along the first of the two
const PAVED := 1                     # tiles of pavement either side of a street
const LOT_PLANS := ["command_post", "holding_block", "depot", "guard_post"]     # low enough for a block, and the back wall is shut
const DOME_CORE := 4.72              # how far a shield reaches from its projector's tile
const DOME_GUN := 5.72               # ... and from the middle of the siege gun
const DIRS4 := [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]

# Trenches (Mimban). What a fight there is like hangs on these.
const OURS_AT := {"assault": 4, "line": 5}      # the column of your trench: its bays lie there and two tiles further on
const THEIRS_AT := 7                 # ... and of theirs, from the far edge: ten to fourteen tiles of open ground between the two
const HOP := 4                       # tiles between two places to go to ground, from middle to middle (a clone's move is 5, mud costs 2)
const NEAR_LIP := 3                  # nothing to hide behind closer than this to the trench that is being attacked
const SPARE_HOLES := {"assault": 3, "line": 3, "": 6}       # shell holes on top of the ones the covered ways are made of
const DEEP_MUD := {"assault": 4, "line": 5, "": 3}          # stretches of deep mud
const SLOUGH := [4, 9]               # tiles in one of those
const THIN := 0.5                    # how much of the usual cover there is out there
const FAR_OFF := 6                   # columns on the far side where the first droids are, when only you have a trench
const OLD_LONG := [6, 9]             # tiles in the old trench on the other fields

## Groups of cover, as [x, y, what]. Turned and mirrored at random; the
## number is how often each comes up.
const GROUPS := [
	[3, [[0, 0, CRATE]]],
	[4, [[0, 0, CRATE], [1, 0, CRATE]]],
	[2, [[0, 0, CRATE], [1, 0, CRATE], [2, 0, CRATE]]],
	[3, [[0, 0, CRATE], [1, 0, CRATE], [1, 1, CRATE]]],
	[3, [[0, 0, WALL]]],
	[3, [[0, 0, WALL], [1, 0, WALL]]],
	[2, [[0, 0, WALL], [1, 0, WALL], [2, 0, CRATE]]],
	[2, [[0, 0, WALL], [1, 0, WALL], [1, 1, WALL]]],
	[2, [[0, 0, CRATE], [1, 0, WALL], [2, 0, CRATE]]],
]

var cols := 18
var rows := 12
var grid: Array = []
var sites: Array = []
var mounds: Array = []
var lift := {}
var decks: Array = []
var ramps := {}
var zone := Rect2i()
var guns: Array = []
var gens: Array = []
var core := Rect2i()
var dome := {}
var _under := Rect2i()        # the tiles a shield reaches: no buildings or hills there
var relay := Vector2i(-1, -1)
var canal := Rect2i()
var bridge := Rect2i()
var catwalk := Rect2i()
var roads: Array = []
var tanks: Array = []
var armour := {}
var landmark := Rect2i()
var wall := {}
var gate := Vector2i(-1, -1)
var plates: Array = []
var start: Array = []
var must: Array = []
var trench: Trenches          # (spec.trench, spec.mire), or null
var line := {}                # the trench the fight is about: tile -> true
var _saps: Array = []         # where droids come up into it, or behind it: [tiles], the last one at the edge of the field
var _flank := []              # ... and at yours, from the side
var _dry := {}                # tiles that stay clear of mud
var _keep := {}               # tiles nothing may be put on
var _taken := {}              # tiles with cover on them, so groups keep apart
var _rng: RandomNumberGenerator


static func make(spec: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	# Not everything fits every time: the fullest of a few tries is taken.
	var best := {}
	var most := -1
	var want: int = spec.get("sites", []).size() + int(spec.get("hills", 0))
	for i in 10:
		var m := FieldMap.new()
		m._rng = rng
		var out := m._make(spec)
		var got: int = out.sites.size() + out.mounds.size() + out.decks.size()
		if out.line.is_empty() and out.trench != null and not out.trench.cells.is_empty():
			got += 1                 # (an old trench takes the place of a hill)
		if got > most:
			most = got
			best = out
		if got >= want:
			break
	return best


func _make(spec: Dictionary) -> Dictionary:
	cols = int(spec.get("cols", 18))
	rows = int(spec.get("rows", 12))
	for x in cols:
		var col := []
		col.resize(rows)
		col.fill(FLOOR)
		grid.append(col)
	var mid := rows / 2
	# Your side: the gunship puts you down on the left, everyone together.
	var at_y := clampi(mid + _rng.randi_range(-2, 2), 4, rows - 5)
	var city := String(spec.get("city", ""))
	if city in ["streets", "square", "hold"]:
		at_y = mid               # (you land on the street)
	var mark: Vector2i = spec.get("landmark", Vector2i.ZERO)
	_place_zone(String(spec.get("zone", "")), maxi(at_y, mark.y + 3))
	if mark != Vector2i.ZERO:
		_place_landmark(mark)
	if String(spec.get("start", "left")) == "zone":
		start = _cells(zone)
	else:
		start = _cells(Rect2i(0, at_y - 3, 2, 7))
	if spec.get("armour", false):
		_place_armour(at_y)
	start.sort_custom(func(a, b): return absi(a.y - at_y) * 2 + a.x < absi(b.y - at_y) * 2 + b.x)
	if String(spec.get("trench", "")) != "":
		_dig_in(String(spec.trench), at_y)
	for x in START_W:
		for y in rows:
			_keep[Vector2i(x, y)] = true
	for x in [cols - 2, cols - 1]:
		for y in rows:
			_keep[Vector2i(x, y)] = true
	match String(spec.get("wall", "")):
		"gate":
			_place_gate()
		"north":
			_place_wall()
	if bool(spec.get("relay", false)):
		_place_relay(at_y)
	if int(spec.get("guns", 0)) > 0:
		_place_guns()
	if int(spec.get("gens", 0)) > 0:
		_place_gens()
	if int(spec.get("discs", 0)) > 0:
		_place_discs()
	if int(spec.get("places", 0)) > 0:
		_place_places()
	if bool(spec.get("core", false)):
		_place_core()
	if bool(spec.get("big", false)):
		_place_big()
	match city:
		"canal":
			_place_canal(at_y)
		"streets":
			_place_streets(mid, int(spec.get("tanks", 2)))
		"square":
			_place_square(mid, int(spec.get("tanks", 0)))
		"hold":
			_place_hold(mid, int(spec.get("tanks", 3)))
	for s in spec.get("sites", []):
		_place_site(s)
	# What the fight is about gets a ring of cover, once the hills are there.
	var rings: Array[Rect2i] = []
	if zone.size != Vector2i.ZERO and (String(spec.get("start", "left")) == "zone" or String(spec.get("zone", "")) == "docks" or city in ["square", "hold"]):
		rings.append(zone)
	if core.size != Vector2i.ZERO:
		rings.append(core.grow(1))
	if bool(spec.get("big", false)):
		rings.append(guns[0].grow(1))
	if relay.x >= 0:
		rings.append(Rect2i(relay - Vector2i.ONE, Vector2i(3, 3)))
	var hills := int(spec.get("hills", 0))
	var shelled := bool(spec.get("mire", false)) and trench == null and city == ""
	for i in mini(hills, 1) if shelled else hills:
		_place_rise(bool(spec.get("paved", false)))
	if shelled:
		# One hill, then what the war has dug, and the other hills where there is room left.
		trench = Trenches.new(cols, rows, _rng.randi())
		for r in rings:
			for c in _cells(r.grow(1)):
				_keep[c] = true
		if _dig_old():
			hills -= 1
		_more_holes(2, START_W + 2, cols - 4)
		for h in trench.holes:
			for c in _about(h.at, h.r + CELL):
				_keep[c] = true
		for i in hills - 1:
			_place_rise(false)
	for r in rings:
		_ring_of_cover(r)
	if city == "hold":
		_defences()
	elif String(spec.get("start", "left")) == "left" and line.is_empty():
		_first_cover(at_y)
	if shelled:
		_shell_the_place()
	_scatter(THIN if not line.is_empty() else 1.0)
	return {"cols": cols, "rows": rows, "grid": grid, "sites": sites, "mounds": mounds, "lift": lift, "decks": decks, "ramps": ramps, "start": start,
		"zone": zone, "guns": guns, "gens": gens, "core": core, "dome": dome, "relay": relay, "landmark": landmark, "wall": wall, "gate": gate, "plates": plates,
		"canal": canal, "bridge": bridge, "catwalk": catwalk, "roads": roads, "tanks": tanks, "armour": armour, "posts": _posts(int(spec.get("posts", 4)), String(spec.get("guard", ""))),
		"edges": _edges(), "must": must, "trench": trench, "line": line}


# ================================================================ places

static func _cells(r: Rect2i) -> Array:
	var out := []
	for x in range(r.position.x, r.end.x):
		for y in range(r.position.y, r.end.y):
			out.append(Vector2i(x, y))
	return out


func _in(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < cols and c.y < rows


func _place_zone(how: String, at_y: int) -> void:
	match how:
		"start":
			# Out on the field: droids can come at it from three sides.
			zone = Rect2i(4, clampi(at_y - 2, 2, rows - 7), 5, 5)
		"left":
			zone = Rect2i(0, clampi(at_y - 2, 0, rows - 5), 3, 5)
		"right":
			zone = Rect2i(cols - 3, _rng.randi_range(1, rows - 6), 3, 5)
		"docks":
			# The shuttle stands at the far edge, the pad in front of its ramp.
			var y := _rng.randi_range(3, rows - 8)
			landmark = Rect2i(cols - SHUTTLE.x, y, SHUTTLE.x, SHUTTLE.y)
			zone = Rect2i(cols - SHUTTLE.x - 3, y, 3, SHUTTLE.y)
			plates.append(zone.merge(landmark))
			for c in _cells(landmark):
				grid[c.x][c.y] = WALL
			for c in _cells(landmark.grow(1)):
				_keep[c] = true
	for c in _cells(zone):
		_keep[c] = true
	if zone.size != Vector2i.ZERO:
		must.append(zone.get_center())


## Along the far side of the zone: a wall to fight from, and in the picture.
func _place_landmark(size: Vector2i) -> void:
	landmark = Rect2i(zone.position + Vector2i(_rng.randi_range(0, maxi(0, zone.size.x - size.x)), -size.y), size)
	for c in _cells(landmark):
		grid[c.x][c.y] = WALL
	for c in _cells(landmark.grow(1)):
		_keep[c] = true


## Their base's outer wall, down the far side from edge to edge, with one
## locked gate in it and a strip of the yard to be seen behind it.
func _place_gate() -> void:
	var x := cols - YARD
	var y := _rng.randi_range(3, rows - 4)
	var plan := []
	for j in rows:
		if j == 0 or j == rows - 1:
			plan.append("#".repeat(YARD))
			continue
		var line := "X" if j == y else "#"
		for i in YARD - 1:
			line += "c" if absi(j - y) > 1 and _rng.randf() < 0.14 else "."
		plan.append(line)
	wall = Compound.place(plan, x, 0, false, false, "yard")
	wall.doors[0].gate = true
	gate = Vector2i(x, y)
	for c in _cells(Rect2i(x - 1, 0, YARD + 1, rows)):
		_keep[c] = true
	for c in _cells(Rect2i(x - 3, y - 1, 3, 3)):
		_keep[c] = true
	must.append(gate + Vector2i.LEFT)


## Inside the base: its wall runs along the top of the field.
func _place_wall() -> void:
	wall = Compound.place(["#".repeat(cols)], 0, 0, false, false, "yard")
	plates.append(Rect2i(START_W + 1, 0, cols - START_W - 1, rows - 1))
	for c in _cells(Rect2i(0, 0, cols, 2)):
		_keep[c] = true


# ================================================================ trenches, shell holes and mud (Mimban)

## The two fights that are about a trench. "assault": your trench, no man's
## land, and theirs with two ways back out of it. "line": yours alone, and an
## old trench that runs into it from the side. Across the open ground there is
## always a way to go from hole to hole (_covered_way), and one that is dry,
## quick and out in the open.
func _dig_in(how: String, at_y: int) -> void:
	trench = Trenches.new(cols, rows, _rng.randi())
	var attack := how == "assault"
	var at: int = OURS_AT[how]
	var high := _rng.randf() < 0.5
	if attack:
		trench.dig_line(cols - THEIRS_AT, 1, "theirs", _rng)
		_note_line("theirs")
		for y in [_rng.randi_range(2, 4), rows - _rng.randi_range(3, 5)]:
			_saps.append(_dig_out(y))
	trench.dig_line(at, 1, "ours", _rng)
	if not attack:
		_note_line("ours")
	var front := {}            # row -> your trench's tile nearest to them
	for c in trench.of("ours"):
		front[c.y] = maxi(int(front.get(c.y, 0)), c.x)
	_dig_back(high)
	var far := {}              # row -> where the open ground ends
	for y in rows:
		far[y] = cols - 1
	for c in line if attack else {}:
		far[c.y] = mini(int(far[c.y]), c.x)
	if not attack:
		_flank = _dig_flank(front, not high)
	start = _fire_steps(at, at_y)
	for c in trench.of():
		_keep[c] = true
		for d in DIRS4:
			_keep[c + d] = true
	# (Out in front of the trench that is attacked nobody has anything to hide
	# behind, and behind yours nothing is in the way of who comes running.)
	for y in rows:
		for x in front[y]:
			_keep[Vector2i(x, y)] = true
		for k in range(1, NEAR_LIP):
			_keep[Vector2i(far[y] - k if attack else front[y] + k, y)] = true
	# Two covered ways over, and the dry one between them.
	var lanes := [_rng.randi_range(2, 3), _rng.randi_range(rows - 4, rows - 3)]
	if not attack:
		lanes[0 if high else 1] = rows / 2 + _rng.randi_range(-1, 1)     # (the flank trench has the other end)
	var open := (int(lanes[0]) + int(lanes[1])) / 2
	for x in range(at, cols):
		for y in [open, open + 1]:
			_dry[Vector2i(x, y)] = true
			_keep[Vector2i(x, y)] = true
	for y in lanes:
		_covered_way(y, front, far, attack)
	_more_holes(int(SPARE_HOLES[how]), at + 5, (cols - THEIRS_AT if attack else cols) - 3)
	trench.settle()
	_wallow(int(DEEP_MUD[how]))
	var box := Rect2i(line.keys()[0], Vector2i.ONE)
	for c in line:
		box = box.expand(c).expand(c + Vector2i.ONE)
	zone = box
	must.append(line.keys()[0])


## The tiles the fight is about: the trench itself, without the ways in and out.
func _note_line(whose: String) -> void:
	for c in trench.of(whose):
		line[c] = true


## Where your men stand in their trench: with the earth in front of them, and
## behind them open ground all the way from where the gunship lands, for that is
## how they come. The middle first, with a tile between every two for as long
## as that goes.
func _fire_steps(x: int, at_y: int) -> Array:
	var behind := {Vector2i(0, at_y): true}
	var queue := behind.keys()
	while not queue.is_empty():
		var q: Vector2i = queue.pop_front()
		for d in DIRS4:
			if _in(q + d) and q.x + d.x < x + 3 and not trench.has(q + d) and not behind.has(q + d):
				behind[q + d] = true
				queue.append(q + d)
	var ours: Array = trench.of("ours").filter(func(c): return c.x >= x)
	ours.sort_custom(func(a, b): return absi(a.y - at_y) < absi(b.y - at_y))
	var run_in := ours.filter(func(c): return behind.has(c + Vector2i.LEFT))
	var steps := run_in.filter(func(c): return not trench.has(c + Vector2i.RIGHT))
	var out := []
	for c in steps:
		if not out.any(func(o): return (o - c).length() < 2.0):
			out.append(c)
	for c in steps + run_in + ours:
		if not out.has(c):
			out.append(c)
	return out


## Out of the back of their trench and off the field, with a corner in it. Its
## last tiles on the field, the outermost first.
func _dig_out(y: int) -> Array:
	var x := cols
	for c in line:
		if c.y == y:
			x = mini(x, c.x)
	var in_ := y if y < rows / 2 else rows - 1 - y          # (the two never run side by side)
	var to := y + (1 if y < rows / 2 else -1) * (2 if in_ < 4 else -2)
	var turn := cols - 4 - _rng.randi() % 2
	while x < cols + Trenches.PAST:
		trench.cells[Vector2i(x, y)] = "theirs"
		if x == turn:
			trench.cells[Vector2i(x, (y + to) / 2)] = "theirs"
			trench.cells[Vector2i(x, to)] = "theirs"
			y = to
		x += 1
	return range(cols - 1, turn, -1).map(func(k): return Vector2i(k, y))


## The way back out of yours: to the rear, and off the field at one end of it
## (the gunship comes down behind the middle).
func _dig_back(high: bool) -> void:
	var y := 1 if high else rows - 2
	var x: int = trench.of("ours").filter(func(c): return c.y == y).map(func(c): return c.x).min()
	while x > 1:
		x -= 1
		trench.cells[Vector2i(x, y)] = "ours"
	while y > -Trenches.PAST and y < rows + Trenches.PAST - 1:
		y += -1 if high else 1
		trench.cells[Vector2i(x, y)] = "ours"


## An old trench from the edge of the field into yours. Its tiles by the edge,
## the outermost first.
func _dig_flank(front: Dictionary, high: bool) -> Array:
	var y := _rng.randi_range(2, 3) if high else rows - _rng.randi_range(3, 4)
	var out := -1 if high else 1
	var x: int = front[y]
	var end := x + _rng.randi_range(5, 6)
	var turn := x + 3
	while x < end:
		x += 1
		trench.cells[Vector2i(x, y)] = "old"
		if x == turn and _rng.randf() < 0.6:
			y -= out
			trench.cells[Vector2i(x, y)] = "old"
	while y > -Trenches.PAST and y < rows + Trenches.PAST - 1:
		y += out
		trench.cells[Vector2i(x, y)] = "old"
	return range(3).map(func(k): return Vector2i(x, k if high else rows - 1 - k))


## Shell holes over the open ground about row y, none of them further from the
## next than a man can run without a rest. Now and then it is something to
## kneel behind instead.
func _covered_way(y: int, front: Dictionary, far: Dictionary, attack: bool) -> void:
	var from := int(front[y]) + (NEAR_LIP if attack else HOP)
	var to := int(far[y]) - (NEAR_LIP if attack else 1)
	var n := maxi(1, ceili((to - from) / float(HOP)))
	for i in n + 1:
		var c := Vector2i(roundi(lerpf(from, to, float(i) / n)), clampi(y + _rng.randi_range(-1, 1) * mini(i, 1), 1, rows - 2))
		if i > 0 and i < n and _rng.randf() < 0.3 \
				or not [0, 1, -1, 2, -2].any(func(k): return _shell(c + Vector2i(0, k), _rng.randf_range(1.95, 2.4), true)):
			for k in 2:
				var o := c + Vector2i(0, k)
				if _in(o) and not _keep.has(o):
					grid[o.x][o.y] = CRATE
					_taken[o] = true
	for x in range(from, to + 1):
		_dry[Vector2i(x, y)] = true


## A shell hole. forced: it has to be here, even if it runs into another one.
func _shell(c: Vector2i, r: float, forced := false) -> bool:
	var at := trench.mid(c)
	var wide := _about(at, r + 0.3)
	var hard := func(q: Vector2i) -> bool: return trench.has(q) or grid[q.x][q.y] != FLOOR or lift.has(q)
	if not _in(c) or wide.any(hard):
		return false
	if not forced and (wide.any(func(q): return _keep.has(q) or _taken.has(q)) or trench.holes.any(func(h): return at.distance_to(h.at) < (r + h.r) * 1.05)):
		return false
	trench.crater(c, r, r * _rng.randf_range(0.3, 0.38), Vector2(_rng.randf_range(-0.2, 0.2), _rng.randf_range(-0.2, 0.2)))
	# (Often two shells on nearly the same spot.)
	var by := Vector2.from_angle(_rng.randf() * TAU) * r * _rng.randf_range(0.5, 0.7)
	var small := r * _rng.randf_range(0.5, 0.75)
	var more := _about(at + by, small + 0.3)
	if _rng.randf() < 0.55 and not more.any(hard):
		trench.crater(c, small, r * 0.24, by)
		wide += more
	for q in wide:
		_keep[q] = true
	return true


## The tiles of the field with their middle within r metres of a point.
func _about(at: Vector2, r: float) -> Array:
	var c := trench.tile(at.x, at.y)
	return _cells(Rect2i(c, Vector2i.ONE).grow(ceili(r / CELL))).filter(func(q): return _in(q) and trench.mid(q).distance_to(at) < r)


## Up to `want` more, wherever there is room between two columns.
func _more_holes(want: int, from: int, to: int) -> void:
	var spots := _cells(Rect2i(from, 1, maxi(0, to - from + 1), rows - 2)).filter(func(c): return not _built(c))
	_shuffle(spots)
	for c in spots:
		if want <= 0:
			return
		if _shell(c, _rng.randf_range(1.35, 2.2)):
			want -= 1


## n stretches of deep mud, between the holes and off the dry ways.
func _wallow(n: int) -> void:
	for i in 60:
		if n <= 0:
			return
		var c := Vector2i(_rng.randi_range(START_W + 1, cols - 3), _rng.randi_range(0, rows - 1))
		var got := []
		var rim := [c]
		var most := _rng.randi_range(SLOUGH[0], SLOUGH[1])
		while not rim.is_empty() and got.size() < most:
			var q: Vector2i = rim.pop_at(_rng.randi() % rim.size())
			if got.has(q) or not _soft(q):
				continue
			got.append(q)
			for d in DIRS4:
				rim.append(q + d)
		if got.size() < SLOUGH[0]:
			continue
		for q in got:
			trench.mud[q] = true
			_keep[q] = true
		n -= 1


## Can the ground be deep mud here? Not on a slope, by a trench or a building,
## or where your men come down.
func _soft(c: Vector2i) -> bool:
	return _in(c) and c.x >= START_W and grid[c.x][c.y] == FLOOR and not lift.has(c) and not trench.mud.has(c) and not _dry.has(c) \
		and not DIRS4.any(func(d): return trench.has(c + d)) and not trench.has(c) and not _built(c)


## Is there a floor somebody made on this tile, or right beside it?
func _built(c: Vector2i) -> bool:
	var near := func(r: Rect2i) -> bool: return r.size != Vector2i.ZERO and r.grow(1).has_point(c)
	return sites.any(func(s): return near.call(s.rect)) or decks.any(func(d): return near.call(d.top) or d.ramps.any(func(r): return near.call(r.rect))) \
		or plates.any(func(r): return near.call(r)) or guns.any(func(r): return near.call(r)) or gens.any(func(r): return near.call(r)) \
		or near.call(core) or near.call(landmark) or (wall.get("cells", {}) as Dictionary).has(c) \
		or tanks.any(func(t): return near.call(t.rect)) or not armour.is_empty() and near.call(armour.rect)


## Any other fight on Mimban: the war has been here before. A few shell holes
## and some mud, and an old trench where there was room for one (_dig_old).
func _shell_the_place() -> void:
	_more_holes(int(SPARE_HOLES[""]), START_W + 1, cols - 4)
	trench.settle()
	for c in must + start + _cells(zone.grow(1)):
		_dry[c] = true
	_wallow(int(DEEP_MUD[""]))


## A short trench out in the field that either side can use, with a corner in it
## if there is room for that. False: no room at all.
func _dig_old() -> bool:
	var open := {}
	for c in _cells(Rect2i(START_W, 0, cols - START_W - 2, rows)):
		if not _keep.has(c) and not _taken.has(c) and grid[c.x][c.y] == FLOOR and not lift.has(c) and not _under.has_point(c) and not _built(c):
			open[c] = true
	var spots := open.keys()
	_shuffle(spots)
	var most := _rng.randi_range(OLD_LONG[0], OLD_LONG[1])
	var aside := 1 if _rng.randf() < 0.5 else -1
	for plan in [[most, aside * 2], [most, -aside * 2], [OLD_LONG[0], aside], [OLD_LONG[0], -aside], [OLD_LONG[0] - 1, 0]]:
		for c in spots:
			for along: Vector2i in [Vector2i.DOWN, Vector2i.RIGHT]:
				var tiles := _bent(c, along, plan[0], plan[1])
				if not tiles.all(func(q): return open.has(q) and Trenches.DIRS8.all(func(d): return open.has(q + d) or not _in(q + d))):
					continue
				for q in tiles:
					trench.cells[q] = "old"
					for p in _cells(Rect2i(q - Vector2i.ONE, Vector2i(3, 3))):
						_keep[p] = true
				return true
	return false


## n tiles in a row from c, that jump `aside` tiles sideways half way along.
func _bent(c: Vector2i, along: Vector2i, n: int, aside: int) -> Array:
	var out := [c]
	for i in range(1, n):
		if i == n / 2:
			for k in absi(aside):
				c += Vector2i(along.y, along.x) * signi(aside)
				out.append(c)
		c += along
		out.append(c)
	return out


func _place_relay(at_y: int) -> void:
	relay = Vector2i(_rng.randi_range(5, 6), clampi(at_y, 3, rows - 4))
	for c in _cells(Rect2i(relay - Vector2i(2, 2), Vector2i(5, 5))):
		_keep[c] = true
	must.append(relay + Vector2i.RIGHT)


## Two guns deep on their side, one in the upper half and one in the lower.
func _place_guns() -> void:
	var x_lo := cols - 8
	var x_hi := cols - 5
	guns.append(Rect2i(_rng.randi_range(x_lo, x_hi), _rng.randi_range(1, 2), 2, 2))
	guns.append(Rect2i(_rng.randi_range(x_lo, x_hi), _rng.randi_range(rows - 4, rows - 3), 2, 2))
	for g in guns:
		_stand_on(g)


## Something of theirs, 2x2 tiles, with room to walk all the way round it.
func _stand_on(g: Rect2i) -> void:
	for c in _cells(g):
		grid[c.x][c.y] = WALL
	for c in _cells(g.grow(1)):
		_keep[c] = true
	must.append(g.position + Vector2i(-1, 0))


## Three generators, too far apart for one man: the middle one nearest to you.
func _place_gens() -> void:
	gens.append(Rect2i(_rng.randi_range(cols - 9, cols - 6), _rng.randi_range(1, 2), 2, 2))
	gens.append(Rect2i(_rng.randi_range(cols - 12, cols - 10), _rng.randi_range(rows / 2 - 2, rows / 2), 2, 2))
	gens.append(Rect2i(_rng.randi_range(cols - 9, cols - 6), _rng.randi_range(rows - 4, rows - 3), 2, 2))
	for g in gens:
		_stand_on(g)


## The four places on the ridge where 2 Platoon lies (SoiDiscs): mounds you can
## kneel behind, one of them not far from where you come in.
func _place_discs() -> void:
	gens.append(Rect2i(_rng.randi_range(7, 8), _rng.randi_range(1, 3), 2, 2))
	gens.append(Rect2i(_rng.randi_range(cols - 6, cols - 5), _rng.randi_range(1, 3), 2, 2))
	gens.append(Rect2i(_rng.randi_range(9, 11), _rng.randi_range(rows - 4, rows - 3), 2, 2))
	gens.append(Rect2i(_rng.randi_range(cols - 7, cols - 5), _rng.randi_range(rows - 5, rows - 4), 2, 2))
	for g in gens:
		_stand_on(g)
		for c in _cells(g):
			grid[c.x][c.y] = CRATE


## Three places to search (SearchRescue), one after the other down a long field
## and never two on the same side in a row: each a wreck or a ruin with room all
## the way round it.
func _place_places() -> void:
	var top := _rng.randi() % 2 == 0
	for x in [_rng.randi_range(10, 11), _rng.randi_range(17, 19), _rng.randi_range(cols - 7, cols - 6)]:
		var g := Rect2i(x, _rng.randi_range(1, 2) if top else _rng.randi_range(rows - 5, rows - 4), 4, 3)
		gens.append(g)
		_stand_on(g)
		top = not top


## A shield projector: its foot is three tiles wide and low enough to shoot
## over, the machine itself stands on the middle one.
func _place_core() -> void:
	core = Rect2i(_rng.randi_range(cols - 9, cols - 8), rows / 2 - 1 + _rng.randi_range(-1, 1), 3, 3)
	var mid := core.get_center()
	for c in _cells(core):
		if c != mid:
			grid[c.x][c.y] = CRATE
	for c in _cells(core.grow(1)):
		_keep[c] = true
	must.append(core.position + Vector2i(-1, 1))
	_cover_with(Vector2(mid), DOME_CORE)


## Their siege gun, and the three places on it where a charge does the job:
## one on your side, the others round the back.
func _place_big() -> void:
	var g := Rect2i(Vector2i(_rng.randi_range(cols - 10, cols - 9), (rows - SIEGE_GUN.y) / 2 + _rng.randi_range(-1, 1)), SIEGE_GUN)
	guns.append(g)
	for c in _cells(g):
		grid[c.x][c.y] = WALL
	for c in _cells(g.grow(1)):
		_keep[c] = true
	for p in [Vector2i(0, 2), Vector2i(3, 0), Vector2i(3, 4)]:
		gens.append(Rect2i(g.position + p, Vector2i.ONE))
	for d in [Vector2i(-1, 2), Vector2i(3, -1), Vector2i(3, 5)]:
		must.append(g.position + d)
	_cover_with(Vector2(g.position) + Vector2(g.size - Vector2i.ONE) / 2.0, DOME_GUN)


func _cover_with(mid: Vector2, r: float) -> void:
	dome = {"mid": mid, "r": r}
	_under = Rect2i(Vector2i((mid - Vector2(r, r)).floor()), Vector2i.ONE * (ceili(r * 2.0) + 1))


## A canal across the whole field, a bridge over it wide enough for a tank, and
## a gangway along one edge for whoever would rather not be seen. The charges
## hang on the bridge's sides: this end, the middle and the far end.
func _place_canal(at_y: int) -> void:
	var x := _rng.randi_range(8, 9)
	canal = Rect2i(x, 0, CANAL, rows)
	bridge = Rect2i(x, clampi(at_y - 1 + _rng.randi_range(-1, 1), 4, rows - 7), CANAL, 3)
	catwalk = Rect2i(x, 1 if bridge.position.y > rows - 1 - bridge.end.y else rows - 2, CANAL, 1)
	for c in _cells(canal):
		_keep[c] = true
		if not bridge.has_point(c) and not catwalk.has_point(c):
			grid[c.x][c.y] = GAP
	for r in [bridge, catwalk]:
		for c in _cells(r.grow_individual(1, 0, 1, 0)):
			_keep[c] = true
		must.append(Vector2i(r.position.x - 1, r.get_center().y))
		must.append(Vector2i(r.end.x, r.get_center().y))
	# Barricades on it, always with a way past.
	var up := _rng.randf() < 0.5
	for c in [Vector2i(1, 0 if up else 2), Vector2i(2, 2 if up else 0), Vector2i(4, 1), Vector2i(3, 0 if up else 2)].slice(0, 3 + _rng.randi() % 2):
		grid[x + c.x][bridge.position.y + c.y] = CRATE
	var side := [bridge.position.y - 1, bridge.end.y]
	_shuffle(side)
	for c in [Vector2i(x, side[0]), Vector2i(x + 2, side[1]), Vector2i(x + 4, side[0])]:
		gens.append(Rect2i(c, Vector2i.ONE))


## Two streets that cross, a building in every corner, and their tanks: one down
## the street you land on, one up the other.
func _place_streets(mid: int, n: int) -> void:
	var x := _rng.randi_range(11, 12)
	roads.append(Rect2i(0, mid - 1, cols, 3))
	roads.append(Rect2i(x, 0, 3, rows))
	var high := _rng.randf() < 0.5
	_place_tank(Rect2i(cols - TANK.x - 2, mid - 1, TANK.x, TANK.y), Vector2i.LEFT)
	if n > 1:
		_place_tank(Rect2i(x, 1 if high else rows - TANK.x - 1, TANK.y, TANK.x), Vector2i.DOWN if high else Vector2i.UP)
	var names := LOT_PLANS.duplicate()
	_shuffle(names)
	var west := [START_W, x - PAVED - 1]
	var east := [x + 3 + PAVED, cols - 2]
	for k in [[west, false], [east, false], [west, true], [east, true]]:
		_place_in(k[0][0], k[0][1], k[1], names)
	_barricades(roads[0], [6, x - 1, x + 5])
	_barricades(roads[1], [2 if high else 4, rows - 5 if high else rows - 3])


## Barricades across a street, `at` so many tiles along it: two of its three
## lanes, never the same one open twice running.
func _barricades(r: Rect2i, at: Array) -> void:
	var open := _rng.randi() % 3
	for k in at:
		var along: bool = r.size.x > r.size.y
		for lane in 3:
			var c := r.position + (Vector2i(k, lane) if along else Vector2i(lane, k))
			if lane != open and _in(c) and not _keep.has(c) and grid[c.x][c.y] == FLOOR:
				grid[c.x][c.y] = CRATE
				_taken[c] = true
		open = (open + 1 + _rng.randi() % 2) % 3


## A building with its back to the edge of the field and its doors to the
## street, between two columns.
func _place_in(from: int, to: int, low: bool, names: Array) -> void:
	for plan_name in names.duplicate():
		var p: Array = Compound.plan(plan_name)
		var w := String(p[0]).length()
		if w > to - from + 1:
			continue
		var x := _rng.randi_range(from, to - w + 1)
		var c := Compound.place(p, x, rows - p.size() if low else 0, _rng.randf() < 0.5, low, plan_name)
		if _cells(c.rect).any(func(q): return tanks.any(func(t): return (t.rect as Rect2i).grow(1).has_point(q))):
			continue
		sites.append(c)
		for q in _cells((c.rect as Rect2i).grow(1)):
			_keep[q] = true
		names.erase(plan_name)
		return


## The square: a command post out in the open, and the street that runs up to it
## and out again on the far side.
func _place_square(mid: int, n: int) -> void:
	var at := Vector2i(_rng.randi_range(cols - 11, cols - 10), mid)
	zone = Rect2i(at - Vector2i(2, 2), Vector2i(5, 5))
	landmark = Rect2i(at, Vector2i.ONE)
	roads.append(Rect2i(0, mid - 1, zone.position.x - 1, 3))
	roads.append(Rect2i(zone.end.x + 1, mid - 1, cols - zone.end.x - 1, 3))
	grid[at.x][at.y] = CRATE
	for c in _cells(zone.grow(1)):
		_keep[c] = true
	must.append(at + Vector2i(-2, 0))
	must.append(at + Vector2i(2, 0))
	if n > 0:
		_place_tank(Rect2i(cols - TANK.x, mid - 1, TANK.x, TANK.y), Vector2i.LEFT)
	# Two buildings, one on either side of the street: one on the way there, one
	# that looks out over the square.
	var names := LOT_PLANS.duplicate()
	_shuffle(names)
	var low := _rng.randf() < 0.5
	_place_in(START_W + 1, zone.position.x, low, names)
	_place_in(zone.position.x + 1, cols - 2, not low, names)


## The square is yours and they want it (SoiFight "hold"): the command post in
## the middle of the crossing, a street in from every side with a tank at the end
## of it (the far one first), a building in each corner. You start round the post.
func _place_hold(mid: int, n: int) -> void:
	var at := Vector2i(9, mid)
	zone = Rect2i(at - Vector2i(2, 2), Vector2i(5, 5))
	landmark = Rect2i(at, Vector2i.ONE)
	var x := cols - 9
	roads.append(Rect2i(0, mid - 1, zone.position.x - 1, 3))
	roads.append(Rect2i(zone.end.x + 1, mid - 1, cols - zone.end.x - 1, 3))
	roads.append(Rect2i(x, 0, 3, rows))
	grid[at.x][at.y] = CRATE
	for c in _cells(zone.grow(1)):
		_keep[c] = true
	for c in _cells(Rect2i(x, 0, 3, rows)):
		_keep[c] = true
	must.append(at + Vector2i(-2, 0))
	must.append(at + Vector2i(2, 0))
	var spots := [[Rect2i(cols - TANK.x, mid - 1, TANK.x, TANK.y), Vector2i.LEFT], [Rect2i(x, 0, TANK.y, TANK.x), Vector2i.DOWN], [Rect2i(x, rows - TANK.x, TANK.y, TANK.x), Vector2i.UP]]
	for e in spots.slice(0, n):
		_place_tank(e[0], e[1])
	var names := LOT_PLANS.duplicate()
	_shuffle(names)
	for low in [false, true]:
		_place_in(1, x - PAVED - 1, low, names)
		_place_in(x + 3 + PAVED, cols - 1, low, names)
	start = _cells(zone.grow(1)).filter(func(c): return c != at)
	# Behind something, towards where they come from, and not in a heap.
	start.sort_custom(func(p, q): return absi(p.y - mid) + absi(p.x - zone.end.x) < absi(q.y - mid) + absi(q.x - zone.end.x))


## Barricades across the streets into the square, and behind them the men who
## hold it (the tiles they start on).
func _defences() -> void:
	var mid := zone.get_center().y
	_barricades(Rect2i(zone.end.x + 1, mid - 1, 6, 3), [1, 4])
	for y in [zone.position.y - 1, zone.end.y]:
		for k in [0, 1, 3, 4]:
			var c := Vector2i(zone.position.x + k, y)
			if grid[c.x][c.y] == FLOOR and _rng.randf() < 0.55:
				grid[c.x][c.y] = CRATE
				_taken[c] = true
	var spots := _cells(zone.grow(1)).filter(func(c): return _free(c))
	var worth := func(c: Vector2i) -> float:
		var w := _rng.randf() * 0.4 - 0.12 * c.x
		for d in DIRS4:
			var o: Vector2i = c + d
			if d != Vector2i.LEFT and _in(o) and grid[o.x][o.y] in [CRATE, WALL]:
				w -= 1.6 if d == Vector2i.RIGHT else 0.8
		return w
	var by := {}
	for c in spots:
		by[c] = worth.call(c)
	spots.sort_custom(func(p, q): return by[p] < by[q])
	start = []
	for near in [2, 1]:
		for c in spots:
			if not start.has(c) and not start.any(func(g): return maxi(absi(g.x - c.x), absi(g.y - c.y)) < near):
				start.append(c)


## A tank fills 4x3 tiles, low enough to shoot over. The unit stands on the
## tile under its turret.
func _place_tank(r: Rect2i, way: Vector2i) -> void:
	var t := _tank_on(r, way)
	tanks.append(t)
	for c in _cells(r.grow(1)):
		_keep[c] = true
	must.append(Vector2i(r.get_center()) + way * 3 if way != Vector2i.LEFT else Vector2i(r.position.x - 1, r.get_center().y))


func _tank_on(r: Rect2i, way: Vector2i) -> Dictionary:
	var mid := Vector2i(r.position.x + (2 if way == Vector2i.LEFT else 1), r.position.y + (2 if way == Vector2i.UP else 1))
	for c in _cells(r):
		if c != mid and _in(c):
			grid[c.x][c.y] = CRATE
	return {"rect": r, "mid": mid, "way": way}


## One of ours, on the street where you land: your men stand either side of it.
func _place_armour(at_y: int) -> void:
	var r := Rect2i(0, at_y - 1, TANK.x, TANK.y)
	armour = _tank_on(r, Vector2i.RIGHT)
	for c in _cells(r.grow(1)):
		_keep[c] = true
	start = _cells(Rect2i(0, at_y - 4, 3, 9)).filter(func(c): return _in(c) and not r.has_point(c))


## A building from one of `names`. {"plan", "x": [from, to] as parts of the
## field's length}. The first site is the main one (the prisoner's, the general's).
func _place_site(s: Dictionary) -> void:
	var names: Array = s.get("plans", Compound.PLANS.keys())
	var span: Array = s.get("x", [0.3, 1.0])
	for attempt in 60:
		var plan_name: String = names[_rng.randi() % names.size()]
		var p: Array = Compound.plan(plan_name)
		var w := String(p[0]).length()
		var h := p.size()
		var hi := mini(cols - 2 - w, int(cols * float(span[1])) - w)
		var lo := maxi(START_W + 2, mini(int(cols * float(span[0])), hi - 2))
		var y_hi := rows - h - 1
		if hi < lo or y_hi < 1:
			continue
		var r := Rect2i(_rng.randi_range(lo, hi), _rng.randi_range(1, y_hi), w, h)
		if _cells(r).any(func(c): return _keep.has(c)) or _under.intersects(r) or roads.any(func(o): return (o as Rect2i).grow(PAVED).intersects(r)):
			continue
		if sites.any(func(o): return (o.rect as Rect2i).grow(2).intersects(r)) or canal.size.x > 0 and canal.grow(1).intersects(r):
			continue
		var c := Compound.place(p, r.position.x, r.position.y, _rng.randf() < 0.5, _rng.randf() < 0.5 and not Compound.ONLY.has(plan_name), plan_name)
		sites.append(c)
		for q in _cells(r.grow(1)):
			_keep[q] = true
		return


## High ground: a platform or a hill.
func _place_rise(paved: bool) -> void:
	if paved or _rng.randf() < DECK_ODDS:
		_place_deck()
	else:
		_place_hill()


## A hill: a flat top of 2x2 to 4x3 tiles, two tiles of slope all round.
func _place_hill() -> void:
	for attempt in 40:
		var size := Vector2i(_rng.randi_range(2, 4), _rng.randi_range(2, 3))
		if _rng.randf() < 0.5:
			size = Vector2i(size.y, size.x)
		var lo := START_W + 2
		var hi := cols - 3 - size.x
		if hi < lo or rows - size.y - 1 < 1:
			return
		var top := Rect2i(_rng.randi_range(lo, hi), _rng.randi_range(1, rows - size.y - 1), size.x, size.y)
		var foot := top.grow(1)
		if _cells(foot).any(func(c): return _in(c) and (_keep.has(c) and c.x >= START_W and c.x < cols - 2)):
			continue
		if sites.any(func(o): return (o.rect as Rect2i).grow(1).intersects(foot)) or plates.any(func(o): return (o as Rect2i).grow(2).intersects(foot)):
			continue
		if _cells(foot).any(func(c): return float(lift.get(c, 0.0)) > 0.2) or _under.intersects(foot):
			continue
		var c := (Vector2(top.position) + Vector2(top.size - Vector2i.ONE) / 2.0 - Vector2(cols - 1, rows - 1) / 2.0) * CELL
		var hill := {"c": c, "half": Vector2(top.size - Vector2i.ONE) / 2.0 * CELL + Vector2(0.75, 0.75), "up": HILL_UP, "ease": HILL_EASE}
		mounds.append(hill)
		for q in _cells(top.grow(3)):
			if not _in(q):
				continue
			var w := rise(hill, (Vector2(q) - Vector2(cols - 1, rows - 1) / 2.0) * CELL)
			if w > 0.04:
				lift[q] = maxf(w, float(lift.get(q, 0.0)))
			if w > 0.2:
				_keep[q] = true
		# Something to kneel behind up there, along two sides of the top.
		var rim := []
		for q in _cells(top):
			for d in DIRS4:
				if not top.has_point(q + d) and not rim.has(q):
					rim.append(q)
		_shuffle(rim)
		for k in mini(rim.size() / 2, 1 + size.x * size.y / 4):
			grid[rim[k].x][rim[k].y] = CRATE
		for q in _cells(top):
			if grid[q.x][q.y] == FLOOR:
				must.append(q)
				break
		return


## A platform: a flat top of 2x2 to 4x3 tiles with straight sides, and one
## or two ramps up to it.
func _place_deck() -> void:
	for attempt in 60:
		var size := Vector2i(_rng.randi_range(2, 4), _rng.randi_range(2, 3))
		var lo := START_W + 2
		var hi := cols - 3 - size.x
		if hi < lo or rows - size.y - 1 < 1:
			return
		var top := Rect2i(_rng.randi_range(lo, hi), _rng.randi_range(1, rows - size.y - 1), size.x, size.y)
		var need := _cells(top.grow(1))
		var ways := DIRS4.duplicate()
		_shuffle(ways)
		var got := []
		for d in ways:
			if got.size() >= (2 if size.x * size.y > 4 else 1):
				break
			var r := _ramp(top, d)
			# (And a tile to step off onto at its foot.)
			var foot := r.merge(Rect2i(r.position - d, r.size))
			if _cells(foot).all(func(c): return _in(c) and (not _keep.has(c) or c.x < START_W) and not lift.has(c)):
				got.append({"rect": r, "way": -d})
				need.append_array(_cells(foot))
		if got.is_empty():
			continue
		if need.any(func(c): return _in(c) and ((_keep.has(c) and c.x >= START_W and c.x < cols - 2) or lift.has(c))):
			continue
		if sites.any(func(o): return (o.rect as Rect2i).grow(1).intersects(top.grow(1))) or _under.intersects(top):
			continue
		decks.append({"top": top, "ramps": got})
		for c in _cells(top):
			lift[c] = 1.0
		for g in got:
			for c in _cells(g.rect):
				ramps[c] = g.way
				var far: Vector2i = c + g.way * (RAMP - 1)
				lift[c] = 1.0 - 0.5 / RAMP if not top.has_point(far) or top.has_point(c + g.way) else 0.5 / RAMP
		for c in need:
			_keep[c] = true
		# Crates along the edge, never in the way of a ramp.
		var rim := []
		for q in _cells(top):
			if not DIRS4.any(func(d): return ramps.has(q + d)) and DIRS4.any(func(d): return not top.has_point(q + d)):
				rim.append(q)
		_shuffle(rim)
		for k in mini(maxi(1, rim.size() / 2), 1 + size.x * size.y / 4):
			if k < rim.size():
				grid[rim[k].x][rim[k].y] = CRATE
		for q in _cells(top):
			if grid[q.x][q.y] == FLOOR:
				must.append(q)
				break
		return


## The tiles of a ramp that runs down from `top` towards d, up to two wide.
func _ramp(top: Rect2i, d: Vector2i) -> Rect2i:
	var side := top.size.y if d.x != 0 else top.size.x
	var wide := mini(2, side)
	var off := _rng.randi_range(0, side - wide)
	match d:
		Vector2i.LEFT:
			return Rect2i(top.position.x - RAMP, top.position.y + off, RAMP, wide)
		Vector2i.RIGHT:
			return Rect2i(top.end.x, top.position.y + off, RAMP, wide)
		Vector2i.UP:
			return Rect2i(top.position.x + off, top.position.y - RAMP, wide, RAMP)
	return Rect2i(top.position.x + off, top.end.y, wide, RAMP)


## How far up a hill the point p (metres) lies, 0 to 1. Terrain uses it too.
static func rise(hill: Dictionary, p: Vector2) -> float:
	var q := (p - Vector2(hill.c)).abs() - Vector2(hill.half)
	return 1.0 - smoothstep(0.0, float(hill.ease), q.max(Vector2.ZERO).length())


## Crates along the outside of a rect, with gaps to get in and out by.
func _ring_of_cover(r: Rect2i) -> void:
	var out := r.grow(1)
	for x in range(out.position.x, out.end.x):
		for y in range(out.position.y, out.end.y):
			var c := Vector2i(x, y)
			if r.has_point(c) or not _in(c) or lift.has(c) or c.x < 2:
				continue
			var corner: bool = (x == out.position.x or x == out.end.x - 1) and (y == out.position.y or y == out.end.y - 1)
			var along := (x - out.position.x) if (y == out.position.y or y == out.end.y - 1) else (y - out.position.y)
			if corner or along % 3 == 0 or _rng.randf() < 0.2:
				continue
			if grid[x][y] == FLOOR:
				grid[x][y] = CRATE
	for c in _cells(out.grow(1)):
		_keep[c] = true


## Something to run to on the first move: short lines of crates a few steps
## out from where the gunship puts you down.
func _first_cover(at_y: int) -> void:
	var y := at_y - 4 + _rng.randi() % 2
	while y <= at_y + 4:
		var x := START_W + _rng.randi() % 2
		for k in 1 + _rng.randi() % 2:
			var c := Vector2i(x, y + k)
			if _in(c) and grid[c.x][c.y] == FLOOR and not lift.has(c) and not (c.x >= START_W and _keep.has(c)):
				grid[c.x][c.y] = CRATE
				_taken[c] = true
		y += 3


## Cover over the rest of the field, in groups with room between them. most: how
## much of the usual number.
func _scatter(most := 1.0) -> void:
	var open := 0
	for x in range(START_W, cols - 2):
		for y in rows:
			if not _keep.has(Vector2i(x, y)):
				open += 1
	var want := int(open * COVER * most)
	var weights := 0
	for g in GROUPS:
		weights += int(g[0])
	var tries := 0
	while want > 0 and tries < 600:
		tries += 1
		var roll := _rng.randi() % weights
		var shape: Array = []
		for g in GROUPS:
			roll -= int(g[0])
			if roll < 0:
				shape = g[1]
				break
		var turn := _rng.randi() % 4
		var at := Vector2i(_rng.randi_range(START_W, cols - 3), _rng.randi() % rows)
		var cells := []
		var fits := true
		for s in shape:
			var o := Vector2i(int(s[0]), int(s[1]))
			for k in turn:
				o = Vector2i(-o.y, o.x)
			var c := at + o
			# Early on groups keep two tiles apart, later one will do.
			var gap := 2 if tries < 300 else 1
			if not _in(c) or c.x < START_W or c.x > cols - 3 or _keep.has(c) or grid[c.x][c.y] != FLOOR:
				fits = false
				break
			for dx in range(-gap, gap + 1):
				for dy in range(-gap, gap + 1):
					if _taken.has(c + Vector2i(dx, dy)):
						fits = false
			if not fits:
				break
			cells.append([c, int(s[2])])
		if not fits:
			continue
		for k in cells:
			grid[k[0].x][k[0].y] = k[1]
			_taken[k[0]] = true
		want -= cells.size()


func _shuffle(a: Array) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := _rng.randi() % (i + 1)
		var t = a[i]
		a[i] = a[j]
		a[j] = t


# ================================================================ who stands where

func _free(c: Vector2i) -> bool:
	if not _in(c) or grid[c.x][c.y] != FLOOR or c == relay or core.has_point(c) or wall.get("cells", {}).has(c):
		return false
	# (The tile under a tank's turret counts as floor: the tank stands on it.)
	if tanks.any(func(t): return (t.rect as Rect2i).has_point(c)) or not armour.is_empty() and (armour.rect as Rect2i).has_point(c):
		return false
	for s in sites:
		if s.cells.has(c) and not (s.inside as Array).has(c):
			return false
	return true


func _near(c: Vector2i, reach: int) -> Array:
	var out := _cells(Rect2i(c - Vector2i(reach, reach), Vector2i(reach * 2 + 1, reach * 2 + 1))).filter(func(q): return _free(q))
	_shuffle(out)
	return out


## n groups of tiles for the droids. guard: what the first ones look after
## ("guns", "gens", "core", "site", "sites" for every building, "gate", "zone", "" = nothing).
## None close to where you start.
func _posts(n: int, guard: String) -> Array:
	var out := []
	var from := Vector2.ZERO
	for c in start:
		from += Vector2(c)
	from /= maxf(1.0, start.size())
	if not line.is_empty():
		return _bays() if not _saps.is_empty() else _far_holes()
	match guard:
		"guns":
			for g in guns:
				out.append(_near(g.position, 2))
		"gens":
			for g in gens:
				out.append(_near(g.position, 2))
		"places":
			for g in gens:
				out.append(_near(g.get_center(), 6).filter(func(c): return not (g as Rect2i).grow(2).has_point(c)))
		"core":
			for i in 2:
				out.append(_near(core.get_center(), 3))
		"site":
			if not sites.is_empty():
				out.append(sites[0].inside.filter(func(c): return _free(c)))
				out.append(_near((sites[0].rect as Rect2i).get_center(), 5).filter(func(c): return not sites[0].cells.has(c)))
		"sites":
			for s in sites:
				var room: Array = s.inside.filter(func(c): return _free(c))
				_shuffle(room)
				out.append(room + _near((s.rect as Rect2i).get_center(), 4).filter(func(c): return not s.cells.has(c)))
		"gate":
			out.append(_near(gate + Vector2i(-2, 0), 2))
		"zone":
			out.append(_near(zone.get_center(), 3))
		"tanks":
			for t in tanks:
				out.append(_near(t.mid + t.way * 3, 2))
	# Then buildings, hilltops and open ground, the far ones first.
	var spots := []
	for i in sites.size():
		if i == 0 and guard == "site" or guard == "sites":
			continue
		var inside: Array = sites[i].inside.filter(func(c): return _free(c))
		_shuffle(inside)
		if not inside.is_empty():
			spots.append(inside + _near((sites[i].rect as Rect2i).get_center(), 4))
	for h in mounds:
		var top := Vector2i((Vector2(h.c) / CELL + Vector2(cols - 1, rows - 1) / 2.0).round())
		spots.append(_near(top, 1) + _near(top, 3))
	for d in decks:
		var up := _cells(d.top).filter(func(c): return _free(c))
		_shuffle(up)
		spots.append(up + _near((d.top as Rect2i).get_center(), 4))
	_shuffle(spots)
	for tries in 30:
		if spots.size() >= n:
			break
		var c := Vector2i(_rng.randi_range(cols / 2, cols - 2), _rng.randi_range(1, rows - 2))
		spots.append(_near(c, 2))
	for s in spots:
		if out.size() >= n:
			break
		out.append(s)
	# Nobody stands where he would see you jump out.
	return out.map(func(s): return s.filter(func(c): return Vector2(c).distance_to(from) >= CLOSE)).filter(func(s): return not s.is_empty())


## Who starts where in their trench: the bays from the middle outwards, nobody
## right beside another, and the corners where the ways back come in last.
func _bays() -> Array:
	var out := []
	var tiles := line.keys()
	tiles.sort_custom(func(a, b): return a.y < b.y)
	for c in tiles:
		if trench.has(c + Vector2i.LEFT) or trench.has(c + Vector2i.RIGHT):
			continue
		if out.is_empty() or out[-1][-1] != c + Vector2i.UP:
			out.append([])
		out[-1].append(c)
	for i in out.size():
		var bay: Array = out[i]
		var mid: Vector2i = bay[bay.size() / 2]
		bay.sort_custom(func(a, b): return absi(a.y - mid.y) % 2 * 9 + absi(a.y - mid.y) < absi(b.y - mid.y) % 2 * 9 + absi(b.y - mid.y))
	out.sort_custom(func(a, b): return absi(a[0].y - rows / 2) < absi(b[0].y - rows / 2))
	out.append(tiles.filter(func(c): return not out.any(func(bay): return bay.has(c))))
	return out


## ... and with only your trench on the field: in the holes on the far side.
func _far_holes() -> Array:
	var out := []
	var by := {}
	for c in trench.dents:
		if c.x >= cols - FAR_OFF and _free(c):
			by.get_or_add(trench.dents[c], []).append(c)
	for k in by:
		_shuffle(by[k])
		out.append(by[k])
	_shuffle(out)
	var edge := _cells(Rect2i(cols - 2, 0, 2, rows)).filter(func(c): return _free(c) and not trench.dents.has(c))
	_shuffle(edge)
	out.append(edge)
	return out


## Where more droids can walk in, by side of the field.
func _edges() -> Dictionary:
	var out := {"right": [], "top": [], "bottom": [], "left": []}
	if not line.is_empty():
		# (Not up through the middle of no man's land.)
		out.saps = _saps.reduce(func(all, s): return all + s, [])
		out.flank = _flank
		for x in range(cols - 5, cols):
			for y in [0, rows - 1]:
				if _free(Vector2i(x, y)):
					out["top" if y == 0 else "bottom"].append(Vector2i(x, y))
		for y in rows:
			if _free(Vector2i(cols - 1, y)):
				out.right.append(Vector2i(cols - 1, y))
		return out
	for y in rows:
		for c in [Vector2i(cols - 1, y), Vector2i(0, y)]:
			if _free(c):
				out["right" if c.x > 0 else "left"].append(c)
	for x in range(cols / 2, cols):
		for c in [Vector2i(x, 0), Vector2i(x, rows - 1)]:
			if _free(c) and not lift.has(c):
				out["top" if c.y == 0 else "bottom"].append(c)
	return out
