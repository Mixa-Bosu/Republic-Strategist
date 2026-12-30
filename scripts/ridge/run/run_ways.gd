class_name RunWays
extends RefCounted
## How the droids get about in a place of Rook's run: squares half as wide as a
## tile of trench, open where one can stand.

const WIDE := Trenches.CELL * 0.5

var land: RunLand
var _grid := AStarGrid2D.new()
var _off := Vector2.ZERO
var _n := Vector2i.ZERO
var _up := false


func setup(l: RunLand, up_top := false) -> RunWays:
	land = l
	var past := 0 if up_top else Trenches.PAST
	_n = Vector2i(l.dug.cols * 2, (l.dug.rows + past * 2) * 2)
	_off = Vector2(-l.dug.cols * 0.5 * Trenches.CELL, -(l.dug.rows * 0.5 + past) * Trenches.CELL)
	_grid.region = Rect2i(Vector2i.ZERO, _n)
	_grid.cell_size = Vector2.ONE * WIDE
	_grid.offset = _off + Vector2.ONE * WIDE * 0.5
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.update()
	_up = up_top
	for i in _n.x:
		for j in _n.y:
			_sets(Vector2i(i, j))
	return self


func _sets(c: Vector2i) -> void:
	var p := at(c)
	var dug := land.dug.has(land.dug.tile(p.x, p.y))
	_grid.set_point_solid(c, dug == _up or _stands_in(p))


## Something was put there, or taken away.
func again(where: Vector3, far := 2.0) -> void:
	var c := square(Vector2(where.x, where.z))
	var n := ceili(far / WIDE)
	for i in range(-n, n + 1):
		for j in range(-n, n + 1):
			if _grid.is_in_boundsv(c + Vector2i(i, j)):
				_sets(c + Vector2i(i, j))


## Something stands there that nobody walks through.
func _stands_in(p: Vector2) -> bool:
	var y := land.lie(p.x, p.y)
	for b: VetDashSolids.Box in land.solid_near(p):
		if not b.walk or b.xf.origin.y + b.half.y < y + 0.35 or b.xf.origin.y - b.half.y > y + 1.6:
			continue
		var q := b.inv * Vector3(p.x, b.xf.origin.y, p.y)
		if absf(q.x) < b.half.x + 0.16 and absf(q.z) < b.half.z + 0.16:
			return true
	return false


func at(c: Vector2i) -> Vector2:
	return _off + (Vector2(c) + Vector2.ONE * 0.5) * WIDE


func square(p: Vector2) -> Vector2i:
	return Vector2i(((p - _off) / WIDE).floor())


func open(c: Vector2i) -> bool:
	return _grid.is_in_boundsv(c) and not _grid.is_point_solid(c)


## The nearest square to there that one can stand on.
func close_to(p: Vector2) -> Vector2i:
	var c := square(p)
	if open(c):
		return c
	var best := c
	var least := INF
	for r in range(1, 4):
		for i in range(-r, r + 1):
			for j in range(-r, r + 1):
				var q := c + Vector2i(i, j)
				if maxi(absi(i), absi(j)) == r and open(q):
					var d := at(q).distance_to(p)
					if d < least:
						least = d
						best = q
		if least < INF:
			return best
	return c


## The way from a to b, or nothing if there is none.
func path(a: Vector2, b: Vector2) -> PackedVector2Array:
	var i := close_to(a)
	var j := close_to(b)
	if not open(i) or not open(j):
		return PackedVector2Array()
	return _grid.get_point_path(i, j)


static func long(p: PackedVector2Array) -> float:
	var out := 0.0
	for i in p.size() - 1:
		out += p[i].distance_to(p[i + 1])
	return out


func block(p: Vector2, yes := true) -> void:
	var c := square(p)
	if _grid.is_in_boundsv(c):
		_grid.set_point_solid(c, yes)
