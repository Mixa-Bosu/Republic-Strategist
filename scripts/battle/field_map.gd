class_name FieldMap
extends RefCounted
## The open fields ground missions are fought on (Casper, Dec 22: "Bigger
## maps and missions"): up to 22x14 tiles instead of 14x9, with two or three
## droid buildings, hills you can shoot from, and cover laid out in groups
## you can move between instead of single crates dropped anywhere.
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
## many of theirs), armour (one of ours comes with you)}. zone can be
## "docks" too: the pad beside their commander's shuttle.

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
var trench: Trenches          # dug-in lines on both sides (spec.trench), or null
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
	if bool(spec.get("trench", false)):
		_dig(at_y)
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
	for i in int(spec.get("hills", 0)):
		if bool(spec.get("paved", false)) or _rng.randf() < DECK_ODDS:
			_place_deck()
		else:
			_place_hill()
	if zone.size != Vector2i.ZERO and String(spec.get("start", "left")) == "zone":
		_ring_of_cover(zone)
	if core.size != Vector2i.ZERO:
		_ring_of_cover(core.grow(1))
	if bool(spec.get("big", false)):
		_ring_of_cover(guns[0].grow(1))
	if relay.x >= 0:
		_ring_of_cover(Rect2i(relay - Vector2i.ONE, Vector2i(3, 3)))
	if String(spec.get("zone", "")) == "docks":
		_ring_of_cover(zone)
	if city in ["square", "hold"]:
		_ring_of_cover(zone)
	if city == "hold":
		_defences()
	elif String(spec.get("start", "left")) == "left" and trench == null:
		_first_cover(at_y)
	_scatter()
	return {"cols": cols, "rows": rows, "grid": grid, "sites": sites, "mounds": mounds, "lift": lift, "decks": decks, "ramps": ramps, "start": start,
		"zone": zone, "guns": guns, "gens": gens, "core": core, "dome": dome, "relay": relay, "landmark": landmark, "wall": wall, "gate": gate, "plates": plates,
		"canal": canal, "bridge": bridge, "catwalk": catwalk, "roads": roads, "tanks": tanks, "armour": armour, "posts": _posts(int(spec.get("posts", 4)), String(spec.get("guard", ""))),
		"edges": _edges(), "must": must, "trench": trench}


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


## Two lines of trenches with no man's land between them: yours four tiles in,
## theirs two thirds of the way over, a way back out of each, and shell holes.
func _dig(at_y: int) -> void:
	trench = Trenches.new(cols, rows, _rng.randi())
	var ours := 4
	var theirs := cols - 8
	trench.dig_line(ours, 1, "ours", _rng)
	trench.dig_line(theirs, 1, "theirs", _rng)
	trench.dig_way(ours, at_y, -Trenches.PAST, "ours", _rng)
	for y in [_rng.randi_range(2, 4), rows - _rng.randi_range(3, 5)]:
		trench.dig_way(theirs, y, cols + Trenches.PAST, "theirs", _rng)
	start = trench.of("ours").filter(func(c): return c.x >= ours)
	for c in trench.of():
		_keep[c] = true
		for d in DIRS4:
			_keep[c + d] = true
	# Shell holes: a man in one is hard to hit from any side.
	var want := roundi((theirs - ours) * rows / 24.0)
	for i in 60:
		if want <= 0:
			break
		var c := Vector2i(_rng.randi_range(ours + 4, theirs - 2), _rng.randi_range(1, rows - 2))
		var r := _rng.randf_range(1.35, 2.3)
		if trench.holes.any(func(h): return Vector2(h.tile - c).length() * CELL < (r + h.r) * 1.05) or trench.out_of(trench.mid(c).x, trench.mid(c).y) < INF:
			continue
		trench.crater(c, r, r * _rng.randf_range(0.3, 0.38), Vector2(_rng.randf_range(-0.2, 0.2), _rng.randf_range(-0.2, 0.2)))
		if _rng.randf() < 0.55:
			# (two shells on nearly the same spot)
			var way := Vector2.from_angle(_rng.randf() * TAU) * r * _rng.randf_range(0.75, 1.0)
			trench.crater(c, r * _rng.randf_range(0.5, 0.75), r * 0.24, way)
		for q in _cells(Rect2i(c - Vector2i.ONE, Vector2i(3, 3))):
			if Vector2(q - c).length() * CELL < r + 0.3:
				_keep[q] = true
		want -= 1
	trench.settle()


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


## Cover over the rest of the field, in groups with room between them.
func _scatter() -> void:
	var open := 0
	for x in range(START_W, cols - 2):
		for y in rows:
			if not _keep.has(Vector2i(x, y)):
				open += 1
	var want := int(open * (COVER if trench == null else COVER * 0.6))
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
	if trench != null:
		var line: Array = trench.of("theirs").filter(func(c): return c.x < cols - 4)
		for i in 3:
			var y := (i * 2 + 1) * rows / 6
			var near := line.duplicate()
			near.sort_custom(func(a, b): return absi(a.y - y) < absi(b.y - y))
			out.append(near.slice(0, 5))
	match guard:
		"guns":
			for g in guns:
				out.append(_near(g.position, 2))
		"gens":
			for g in gens:
				out.append(_near(g.position, 2))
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


## Where more droids can walk in, by side of the field.
func _edges() -> Dictionary:
	var out := {"right": [], "top": [], "bottom": [], "left": []}
	for y in rows:
		for c in [Vector2i(cols - 1, y), Vector2i(0, y)]:
			if _free(c):
				out["right" if c.x > 0 else "left"].append(c)
	for x in range(cols / 2, cols):
		for c in [Vector2i(x, 0), Vector2i(x, rows - 1)]:
			if _free(c) and not lift.has(c):
				out["top" if c.y == 0 else "bottom"].append(c)
	return out
