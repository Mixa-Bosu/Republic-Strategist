class_name SoiWays
extends RefCounted
## The way on foot from one place to another among what is solid there (a grid
## of half metres over VetDashSolids), pulled straight round the corners. For
## droids that go to look at something, and for the second of the two men.

const CELL := 0.5

var grid := AStarGrid2D.new()
var from := Vector2.ZERO         ## the corner the grid begins at
var _solids: VetDashSolids
var _keep := 0.4


## area: x, z and how far. keep: how far off a wall the middle of anybody stays.
func setup(solids: VetDashSolids, area: Rect2, keep := 0.4) -> SoiWays:
	_solids = solids
	_keep = keep
	from = area.position
	grid.region = Rect2i(0, 0, int(area.size.x / CELL) + 1, int(area.size.y / CELL) + 1)
	grid.cell_size = Vector2(CELL, CELL)
	grid.offset = area.position
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.update()
	for b in solids.list:
		_mark(b, true)
	return self


## Something is gone (a grate): what it stood on is free, unless something else is there.
func opened(b: VetDashSolids.Box) -> void:
	_mark(b, false)
	var reach := Vector2(b.half.x, b.half.z).length() + (_keep + CELL) * 2.0
	for o in _solids.list:
		# (only what stands near enough to share a square with it: all of them
		# took a thirtieth of a second)
		if o != b and Vector2(o.xf.origin.x - b.xf.origin.x, o.xf.origin.z - b.xf.origin.z).length() < reach + Vector2(o.half.x, o.half.z).length():
			_mark(o, true)


func _mark(b: VetDashSolids.Box, on: bool) -> void:
	if not b.walk:
		return
	var c := Vector2(b.xf.origin.x, b.xf.origin.z)
	var x := b.xf.basis.x.normalized()
	var z := b.xf.basis.z.normalized()
	var h := Vector2(absf(x.x) * b.half.x + absf(z.x) * b.half.z, absf(x.z) * b.half.x + absf(z.z) * b.half.z) + Vector2.ONE * _keep
	var a := cell(c - h) - Vector2i.ONE
	var e := cell(c + h) + Vector2i.ONE
	for i in range(maxi(a.x, 0), mini(e.x, grid.region.size.x - 1) + 1):
		for j in range(maxi(a.y, 0), mini(e.y, grid.region.size.y - 1) + 1):
			var p := from + Vector2(i, j) * CELL
			var q := b.inv * Vector3(p.x, b.xf.origin.y, p.y)
			# (rounded at the corners)
			var d := Vector2(maxf(absf(q.x) - b.half.x, 0.0), maxf(absf(q.z) - b.half.z, 0.0))
			if d.length() < _keep:
				grid.set_point_solid(Vector2i(i, j), on)


func cell(p: Vector2) -> Vector2i:
	return Vector2i(((p - from) / CELL).round())


func open_at(p: Vector3) -> bool:
	var c := cell(Vector2(p.x, p.z))
	return grid.is_in_boundsv(c) and not grid.is_point_solid(c)


## The nearest place somebody can stand.
func near(p: Vector3, reach := 6) -> Vector2i:
	var c := cell(Vector2(p.x, p.z))
	if grid.is_in_boundsv(c) and not grid.is_point_solid(c):
		return c
	var best := Vector2i(-1, -1)
	var least := INF
	for i in range(-reach, reach + 1):
		for j in range(-reach, reach + 1):
			var q := c + Vector2i(i, j)
			if grid.is_in_boundsv(q) and not grid.is_point_solid(q):
				var d := (from + Vector2(q) * CELL).distance_to(Vector2(p.x, p.z))
				if d < least:
					least = d
					best = q
	return best


## Nothing in the way on a straight line?
func clear(a: Vector3, b: Vector3) -> bool:
	var n := ceili(Vector2(b.x - a.x, b.z - a.z).length() / (CELL * 0.4))
	for i in n + 1:
		if not open_at(a.lerp(b, float(i) / maxi(n, 1))):
			return false
	return true


## The points to walk by, the last of them `b` (or as near as one gets). [] = no way.
func way(a: Vector3, b: Vector3) -> Array:
	var i := near(a)
	var j := near(b)
	if i.x < 0 or j.x < 0:
		return []
	var ids := grid.get_id_path(i, j)
	if ids.is_empty():
		return []
	var pts := []
	for c in ids:
		var p := from + Vector2(c) * CELL
		pts.append(Vector3(p.x, a.y, p.y))
	if open_at(b):
		pts[-1] = Vector3(b.x, a.y, b.z)
	# (pulled tight: from each point straight on to the furthest one it can see)
	var out := []
	var at := a
	var k := 0
	while k < pts.size():
		var far := k
		for q in range(pts.size() - 1, k, -1):
			if clear(at, pts[q]):
				far = q
				break
		out.append(pts[far])
		at = pts[far]
		k = far + 1
	return out
