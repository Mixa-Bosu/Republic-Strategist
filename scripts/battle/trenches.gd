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
const DIRS4 := [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
const DIRS8 := [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)]

var cols := 0
var rows := 0
var cells := {}               # tile -> whose: "ours", "theirs". The tiles past the field are only there to be seen
var holes: Array = []         # shell craters: [{"at" (metres), "r", "deep", "tile"}]
var _rough := FastNoiseLite.new()


func _init(w: int, h: int, seed_v := 0) -> void:
	cols = w
	rows = h
	_rough.seed = seed_v
	_rough.frequency = 0.55
	_rough.fractal_octaves = 3


func has(c: Vector2i) -> bool:
	return cells.has(c)


func tile(x: float, z: float) -> Vector2i:
	return Vector2i(floori(x / CELL + cols * 0.5), floori(z / CELL + rows * 0.5))


## The middle of a tile, in metres.
func mid(c: Vector2i) -> Vector2:
	return Vector2((c.x - (cols - 1) / 2.0) * CELL, (c.y - (rows - 1) / 2.0) * CELL)


## How far the ground lies under (or over) what it would be without them.
func delta(x: float, z: float) -> float:
	var out := 0.0
	for h in holes:
		var t := Vector2(x, z).distance_to(h.at) / float(h.r)
		if t < 1.5:
			# (never a clean circle)
			t *= 1.0 + 0.95 * _rough.get_noise_2d(x * 0.55 + 50.0, z * 0.55)
			if t < 1.0:
				out -= float(h.deep) * pow(1.0 - t * t, 1.5)
			out += 0.13 * exp(-pow((t - 1.08) / 0.17, 2.0)) * float(h.r) / 1.6
	var c := tile(x, z)
	if cells.has(c):
		return -DEEP + 0.035 * _rough.get_noise_2d(x * 2.0, z * 2.0)
	var d := out_of(x, z, c)
	if d < CUT_OUT:
		return lerpf(-DEEP, 0.0, smoothstep(CUT_IN, CUT_OUT, d))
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
	for i in range(-past, n + past + 1):
		var e := (i - n * 0.5) * CELL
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


## A way in or out: from (x, y) along the field to column `to`, with a kink in it.
func dig_way(x: int, y: int, to: int, whose: String, rng: RandomNumberGenerator) -> void:
	var step := signi(to - x)
	var c := Vector2i(x, y)
	var turn := rng.randi_range(3, 4)
	while c.x != to:
		c.x += step
		cells[c] = whose
		turn -= 1
		if turn <= 0 and absi(to - c.x) > 1:
			var up := 1 if rng.randf() < 0.5 else -1
			for i in 2:
				c.y += up
				cells[c] = whose
			turn = rng.randi_range(3, 5)


func crater(c: Vector2i, r: float, deep: float, off := Vector2.ZERO) -> void:
	holes.append({"at": mid(c) + off, "r": r, "deep": deep, "tile": c})


## The tiles on the field, of one side or of both.
func of(whose := "") -> Array:
	return cells.keys().filter(func(c): return c.x >= 0 and c.y >= 0 and c.x < cols and c.y < rows and (whose == "" or cells[c] == whose))
