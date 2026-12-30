class_name RunMineWays
extends RunWays
## How one gets about in the mine: squares a fifth as wide as a tile, for its
## ways are narrow and bend. In the middle of a way it's better going than
## along its wall. A droid doesn't fit through where one has to crawl.

const STEP := Trenches.CELL * 0.2
const CRAWL := 1.35              ## metres: lower than this it doesn't fit

var crawls := true               ## does whoever asks get down and crawl?


func setup(l: RunLand, _up_top := false) -> RunWays:
	land = l
	var mine := l as RunMine
	_n = Vector2i.ONE * int(mine.half * 2.0 / STEP)
	_off = Vector2.ONE * -mine.half
	_grid.region = Rect2i(Vector2i.ZERO, _n)
	_grid.cell_size = Vector2.ONE * STEP
	_grid.offset = _off + Vector2.ONE * STEP * 0.5
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.update()
	_grid.fill_solid_region(_grid.region, true)
	for i in _n.x:
		for j in _n.y:
			var p := at(Vector2i(i, j))
			var room := mine.space(p)
			if room < 0.22 or not crawls and mine.over(p) < CRAWL or _stands_in(p):
				continue
			_grid.set_point_solid(Vector2i(i, j), false)
			_grid.set_point_weight_scale(Vector2i(i, j), 1.0 + 2.2 * clampf(0.62 - room, 0.0, 0.4))
	return self


func at(c: Vector2i) -> Vector2:
	return _off + (Vector2(c) + Vector2.ONE * 0.5) * STEP


func square(p: Vector2) -> Vector2i:
	return Vector2i(((p - _off) / STEP).floor())


## Shut a place, or open it again: all squares so near to it.
func shut(p: Vector2, r: float, yes := true) -> void:
	var c := square(p)
	var n := ceili(r / STEP)
	for i in range(-n, n + 1):
		for j in range(-n, n + 1):
			var q := c + Vector2i(i, j)
			if _grid.is_in_boundsv(q) and at(q).distance_to(p) < r:
				_grid.set_point_solid(q, yes or (land as RunMine).space(at(q)) < 0.22)
