class_name Trenches
extends RefCounted
## Dug-in lines on a battlefield (Mimban). A trench is a row of ordinary floor
## tiles that lie DEEP metres down: whoever stands in one is covered up to his
## chest from everybody outside it, and from nobody who is in it with him.
##
## Terrain.height() asks this for every point of the ground, so men, wrecks,
## smoke and the tile picker go down into a trench by themselves. TrenchView
## stands the planks, sandbags and duckboards along the walls.

const CELL := FieldMap.CELL
const DEEP := 1.1             # metres from the duckboards to the lip: a standing man shoots over it
const CUT_IN := 0.05          # the earth wall stands this far behind the edge of the tile (the planks hide it)
const CUT_OUT := 0.15         # ... and is up at the lip here
const BANK := 0.2             # the earth thrown up in front of it
const BANK_FAR := 1.55        # how far out that runs
const PAST := 9               # tiles a line runs on past the edge of the field
const COVER := 30             # what a trench takes off a shot from outside it
const DENT_COVER := 20        # ... and a shell hole, from whichever side it comes
const MUD := 2                # movement a muddy tile costs
const CLIMB := 1              # ... and climbing out of a trench on top of that
const DIRS4 := [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
const DIRS8 := [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)]

var cols := 0
var rows := 0
var cells := {}               # tile -> whose: "ours", "theirs". The tiles past the field are only there to be seen
var mud := {}                 # tile -> true: deep mud, slow going. The bottom of every shell hole is
var dents := {}               # tile -> which of the holes it lies in (its number): half cover from every side
var holes: Array = []         # shell craters: [{"at" (metres), "r", "deep", "tile"}]
var flooded := {}             # tile -> how high water stands on its floor, metres
var sunk := {}                # tile -> metres its earth lies deeper still: under a floor of planks
var gentle := false           # a shell hole that reaches a trench opens into it
var deep := DEEP              # how deep they are here (a place one walks about in has them deeper than a man)
var span := Vector2(Terrain.SIZE, Terrain.SIZE)      # metres of ground there are, along x and along z
var sparse := false           # its corners lie close together only where there are trenches
var high := PackedFloat32Array()   # the ground at each of its corners, row by row (Terrain.build_ground), for the water
var _rough := FastNoiseLite.new()
var _bowl := FastNoiseLite.new()   # what keeps a shell hole from being a circle: no finer than the ground's corners can show


func _init(w: int, h: int, seed_v := 0) -> void:
	cols = w
	rows = h
	_rough.seed = seed_v
	_rough.frequency = 0.55
	_rough.fractal_octaves = 3
	_bowl.seed = seed_v + 50
	_bowl.frequency = 0.3
	_bowl.fractal_octaves = 2


func has(c: Vector2i) -> bool:
	return cells.has(c)


func tile(x: float, z: float) -> Vector2i:
	return Vector2i(floori(x / CELL + cols * 0.5), floori(z / CELL + rows * 0.5))


## The middle of a tile, in metres.
func mid(c: Vector2i) -> Vector2:
	return Vector2((c.x - (cols - 1) / 2.0) * CELL, (c.y - (rows - 1) / 2.0) * CELL)


const NEAR := 6.0             # metres of a square that knows which of the shell holes reach into it

var _near := {}
var _near_n := -1

## The shell holes that could be there: only a place one walks about in, with
## hundreds of them, keeps them by where they are.
func _around(x: float, z: float) -> Array:
	if not gentle:
		return holes
	if _near_n != holes.size():
		_near.clear()
		_near_n = holes.size()
		for h in holes:
			var far := float(h.r) * 1.5
			for i in range(floori((h.at.x - far) / NEAR), floori((h.at.x + far) / NEAR) + 1):
				for j in range(floori((h.at.y - far) / NEAR), floori((h.at.y + far) / NEAR) + 1):
					var k := Vector2i(i, j)
					if not _near.has(k):
						_near[k] = []
					_near[k].append(h)
	return _near.get(Vector2i(floori(x / NEAR), floori(z / NEAR)), [])


## How far the ground lies under (or over) what it would be, by the shell holes alone.
func shelled(x: float, z: float) -> float:
	var out := 0.0
	var rim := 0.0
	var clear := 1.0            # (what one shell threw up, the next one's hole swallows)
	for h in _around(x, z):
		var t := Vector2(x, z).distance_to(h.at) / float(h.r)
		if t < 1.5:
			# (never a clean circle, but it has run out by here)
			var some := 1.0 - smoothstep(1.2, 1.5, t)
			t *= 1.0 + 0.8 * _bowl.get_noise_2d(x, z)
			if t < 1.0:
				var bowl := pow(1.0 - t * t, 1.5) * some
				out -= float(h.deep) * bowl
				clear *= 1.0 - smoothstep(0.02, 0.3, bowl)
			rim = maxf(rim, 0.13 * exp(-pow((t - 1.08) / 0.2, 2.0)) * float(h.r) / 1.6 * some)
	return out + rim * clear


## ... and by the trenches too.
func delta(x: float, z: float) -> float:
	var out := shelled(x, z)
	var c := tile(x, z)
	if cells.has(c):
		return -deep - float(sunk.get(c, 0.0)) + 0.035 * _rough.get_noise_2d(x * 2.0, z * 2.0)
	var d := out_of(x, z, c)
	if d < CUT_OUT:
		return lerpf(-deep, minf(out, 0.0) if gentle else 0.0, smoothstep(CUT_IN, CUT_OUT, d))
	if d < BANK_FAR:
		var up := smoothstep(CUT_OUT, 0.75, d) * (1.0 - smoothstep(0.85, BANK_FAR, d))
		out += BANK * up * (1.0 + 0.7 * _rough.get_noise_2d(x, z))
	return out


## Metres to the nearest trench from a point beside one (INF = none close by).
func out_of(x: float, z: float, c := tile(x, z)) -> float:
	var at := Vector2(x, z) - mid(c)
	var best := INF
	for n: Vector2i in DIRS8:
		if cells.has(c + n):
			var gap := Vector2(CELL * 0.5 - at.x * n.x if n.x != 0 else 0.0, CELL * 0.5 - at.y * n.y if n.y != 0 else 0.0)
			best = minf(best, gap.length())
	return best


## Where the ground has to have a line of its corners, along x or along z:
## close on both sides of every tile's edge, and a few in between.
func lines(along_x: bool, size: float, step: float) -> PackedFloat32Array:
	var n := cols if along_x else rows
	var past := 0 if along_x else PAST - 1
	var out: Array[float] = []
	var lo := -(n * 0.5 + past) * CELL
	var hi := (n * 0.5 + past) * CELL
	var x := -size / 2.0
	while x < lo - 0.3:
		out.append(x)
		x += step
	var used := {}
	if sparse:
		for c: Vector2i in cells:
			for k in [-2, -1, 0, 1, 2]:
				used[(c.x if along_x else c.y) + k] = true
	for i in range(-past, n + past + 1):
		var e := (i - n * 0.5) * CELL
		if sparse and not used.has(i) and not used.has(i - 1):
			for k: float in [0.0, 0.5]:
				if i < n + past or k == 0.0:
					out.append(e + CELL * k)
			continue
		for k: float in [-CUT_OUT, -CUT_IN, CUT_IN, CUT_OUT]:
			out.append(e + k)
		if i < n + past:
			for k: float in [0.3, 0.5, 0.7]:
				out.append(e + CELL * k)
	x = hi + 0.3
	while x < size / 2.0:
		if x > hi + 0.3:
			out.append(x)
		x += step
	out.append(size / 2.0)
	return PackedFloat32Array(out)


# ================================================================ the rules
# (Asked by Battle, FieldSight's worker thread, the droids and the view alike,
# so they can never disagree. Nothing in here looks at anything but the tiles.)

## Movement it costs to go from a tile to the one beside it.
func cost(a: Vector2i, c: Vector2i) -> int:
	return (MUD if mud.has(c) else 1) + (CLIMB if climbs(a, c) > 0 else 0)


## 1 = he climbs out on the way from a to c, -1 = he drops in, 0 = neither.
func climbs(a: Vector2i, c: Vector2i) -> int:
	return int(cells.has(a)) - int(cells.has(c))


## Do two tiles lie along one straight stretch of trench, so that men on them
## see each other from head to foot? Round a bend they don't. (It takes its
## samples where Battle._clear_line does.)
func joined(a: Vector2i, b: Vector2i) -> bool:
	if not cells.has(a) or not cells.has(b):
		return false
	var steps: int = maxi(absi(b.x - a.x), absi(b.y - a.y)) * 3
	for i in range(1, steps):
		var p := Vector2(a).lerp(Vector2(b), float(i) / steps)
		if not cells.has(Vector2i(roundi(p.x), roundi(p.y))):
			return false
	return true


## The cover the ground itself gives a man on `at` against a shot from `from`:
## 0, DENT_COVER or COVER.
func cover(at: Vector2i, from: Vector2i) -> int:
	if cells.has(at):
		return 0 if joined(from, at) else COVER
	if dents.has(at) and int(dents.get(from, -1)) != int(dents[at]):
		return DENT_COVER
	return 0


## The sides of a tile where the earth wall stands ([] outside a trench).
func lips(c: Vector2i) -> Array:
	return DIRS4.filter(func(d): return not cells.has(c + d)) if cells.has(c) else []


## Does the earth stand between a blast on one tile and a man on another? A
## grenade in a trench stays in the trench, one outside goes over it.
func apart(burst: Vector2i, at: Vector2i) -> bool:
	if cells.has(burst) != cells.has(at):
		return true
	return cells.has(burst) and not near(burst, 3).has(at)


## Those of these tiles that a blast on `burst` gets to (apart, for a lot of them).
func reached(burst: Vector2i, tiles: Array) -> Array:
	if not cells.has(burst):
		return tiles.filter(func(c): return not cells.has(c))
	var along := near(burst, 3)
	return tiles.filter(func(c): return along.has(c))


## The tiles a man can get to from c in n steps without leaving the trench: tile -> steps.
func near(c: Vector2i, n: int) -> Dictionary:
	var out := {c: 0} if cells.has(c) else {}
	var queue := out.keys()
	while not queue.is_empty():
		var q: Vector2i = queue.pop_front()
		if out[q] >= n:
			continue
		for d: Vector2i in DIRS4:
			if cells.has(q + d) and not out.has(q + d):
				out[q + d] = out[q] + 1
				queue.append(q + d)
	return out


# ================================================================ digging

## A line from the top of the field to the bottom at about column x: straight
## bays of three or four tiles, with a kink between them, so nobody can fire
## down the whole length of it. way: which side the kinks go to.
func dig_line(x: int, way: int, whose: String, rng: RandomNumberGenerator) -> void:
	var y := -PAST
	var at := x
	var bay := rng.randi_range(2, 4)
	while y < rows + PAST:
		cells[Vector2i(at, y)] = whose
		bay -= 1
		if bay <= 0 and y < rows + PAST - 1:
			var to := x + (way * 2 if at == x else 0)
			for k in range(mini(at, to), maxi(at, to) + 1):
				cells[Vector2i(k, y)] = whose
			at = to
			bay = rng.randi_range(4, 5) if at == x else rng.randi_range(3, 4)
		y += 1


func crater(c: Vector2i, r: float, deep: float, off := Vector2.ZERO) -> void:
	holes.append({"at": mid(c) + off, "r": r, "deep": deep, "tile": c})


## Every hole is dug: which tiles lie in one. Two that touch are one hole.
func settle() -> void:
	dents.clear()
	for i in holes.size():
		var h: Dictionary = holes[i]
		var mine := i
		for k in i:
			if (holes[k].at as Vector2).distance_to(h.at) < float(holes[k].r) + float(h.r) * 0.5:
				mine = int(holes[k].get("of", k))
				break
		h.of = mine
		var n := ceili(float(h.r) / CELL) + 1
		for x in range(-n, n + 1):
			for y in range(-n, n + 1):
				var c: Vector2i = h.tile + Vector2i(x, y)
				if c.x >= 0 and c.y >= 0 and c.x < cols and c.y < rows and not cells.has(c) and mid(c).distance_to(h.at) < float(h.r) * 0.8:
					dents[c] = mine
					mud[c] = true


## The tiles on the field, of one side or of both.
func of(whose := "") -> Array:
	return cells.keys().filter(func(c): return c.x >= 0 and c.y >= 0 and c.x < cols and c.y < rows and (whose == "" or cells[c] == whose))
