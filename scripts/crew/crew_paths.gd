class_name CrewPaths
extends RefCounted
## Ways round one deck for the clones who walk it: a grid laid over the floor
## plan the first-person walker already uses (boxes, half-plane walls, the
## holotable), A* across it, the corners pulled tight and then rounded off so
## nobody walks in zigzags. Doors count as open: they open as somebody nears.

const CELL := 0.125
const BODY := 0.28          # a clone's radius on the plan: no shoulder in a wall
const ROOMY := 0.24         # this much more than that from a wall is nicer still
const NEAR_WALL := 2.6      # what a cell close to a wall costs
const CROWD := 7.0          # what a cell with somebody stood in it costs

var _grid := AStarGrid2D.new()
var _stood := {}            # cells that `stand` changed -> what they cost before
var _for_now := false


func _init(boxes: Array, walls: Array, circles: Array) -> void:
	var lo := Vector2(INF, INF)
	var hi := -lo
	for bx in boxes:
		var r := _reach(bx, 0.0)
		lo = lo.min(r.position)
		hi = hi.max(r.end)
	# (what lies behind a straight wall needs no cells: a street's houses are deep)
	for w in walls:
		var n: Vector2 = w[0]
		var d := float(w[1]) + CELL
		if n.x > 0.9999: hi.x = minf(hi.x, d)
		elif n.x < -0.9999: lo.x = maxf(lo.x, -d)
		elif n.y > 0.9999: hi.y = minf(hi.y, d)
		elif n.y < -0.9999: lo.y = maxf(lo.y, -d)
	hi = hi.max(lo)
	_grid.cell_size = Vector2(CELL, CELL)
	_grid.region = Rect2i(Vector2i((lo / CELL).floor()), Vector2i(((hi - lo) / CELL).ceil()) + Vector2i.ONE)
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_EUCLIDEAN
	_grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_EUCLIDEAN
	_grid.update()
	for bx in boxes:
		_box(bx)
	for c in circles:
		var at: Vector2 = c[0]
		var r := float(c[1])
		_mark(Rect2(at, Vector2.ZERO).grow(r + BODY + ROOMY), func(p: Vector2) -> float: return p.distance_to(at) - r)
	for w in walls:
		var n: Vector2 = w[0]
		var d := float(w[1])
		var all := Rect2(Vector2(_grid.region.position) * CELL, Vector2(_grid.region.size) * CELL)
		# (along a straight wall only the strip in front of it)
		var strip := BODY + ROOMY + CELL
		if n.x > 0.9999: all = all.intersection(Rect2(d - strip, all.position.y, 1e4, all.size.y))
		elif n.x < -0.9999: all = all.intersection(Rect2(-1e4, all.position.y, 1e4 - d + strip, all.size.y))
		elif n.y > 0.9999: all = all.intersection(Rect2(all.position.x, d - strip, all.size.x, 1e4))
		elif n.y < -0.9999: all = all.intersection(Rect2(all.position.x, -1e4, all.size.x, 1e4 - d + strip))
		_mark(all,
			func(p: Vector2) -> float: return d - n.dot(p))


## What stands there only for now, a building site: `boxes` in the place of
## whatever the last call put there. ([]: nothing any more.)
func stand(boxes: Array) -> void:
	for c: Vector2i in _stood:
		_grid.set_point_solid(c, false)
		_grid.set_point_weight_scale(c, _stood[c])
	_stood.clear()
	_for_now = true
	for bx in boxes:
		_box(bx)
	_for_now = false


func _box(bx: Array) -> void:
	var back: Transform2D = (bx[0] as Transform2D).affine_inverse()
	var half: Vector2 = bx[1]
	_mark(_reach(bx, BODY + ROOMY), func(p: Vector2) -> float:
		var l := (back * p).abs() - half
		return l.max(Vector2.ZERO).length())


static func _reach(bx: Array, more: float) -> Rect2:
	var xf: Transform2D = bx[0]
	var half: Vector2 = bx[1]
	var e := (xf.x * half.x).abs() + (xf.y * half.y).abs()
	return Rect2(xf.origin - e, e * 2.0).grow(more)


## Shut the cells a clone can't stand in and make the ones by a wall dear.
## `gap` says how far a point is from the thing being marked.
func _mark(over: Rect2, gap: Callable) -> void:
	var r := _grid.region
	var a := cell(over.position).max(r.position)
	var b := cell(over.end).min(r.end - Vector2i.ONE)
	for y in range(a.y, b.y + 1):
		for x in range(a.x, b.x + 1):
			var c := Vector2i(x, y)
			if _grid.is_point_solid(c):
				continue
			var g: float = gap.call(Vector2(c) * CELL)
			if _for_now and g < BODY + ROOMY and not _stood.has(c):
				_stood[c] = _grid.get_point_weight_scale(c)
			if g < BODY:
				_grid.set_point_solid(c)
			elif g < BODY + ROOMY:
				_grid.set_point_weight_scale(c, NEAR_WALL)


static func cell(p: Vector2) -> Vector2i:
	return Vector2i((p / CELL).round())


func is_free(p: Vector2) -> bool:
	var c := cell(p)
	return _grid.is_in_boundsv(c) and not _grid.is_point_solid(c)


## The nearest place a clone can stand to `p` (a bench he sits on is inside
## the furniture); Vector2.INF if there's none within two metres.
func nearest(p: Vector2, towards := Vector2.INF) -> Vector2:
	if is_free(p):
		return p
	var mid := cell(p)
	var best := Vector2.INF
	var least := INF
	var reach := int(2.0 / CELL)
	for y in range(-reach, reach + 1):
		for x in range(-reach, reach + 1):
			var c := mid + Vector2i(x, y)
			if not _grid.is_in_boundsv(c) or _grid.is_point_solid(c):
				continue
			var q := Vector2(c) * CELL
			var d := q.distance_to(p) + (q.distance_to(towards) * 0.05 if towards != Vector2.INF else 0.0)
			if d < least:
				least = d
				best = q
	return best if least <= 2.0 else Vector2.INF


## The way from a to b, or an empty array. `crowd`: people to walk round if
## there's room ([where, radius] each).
func way(a: Vector2, b: Vector2, crowd := []) -> PackedVector2Array:
	var from := nearest(a)
	var to := nearest(b)
	if from == Vector2.INF or to == Vector2.INF:
		return PackedVector2Array()
	var was := {}
	for e in crowd:
		var at: Vector2 = e[0]
		var r := float(e[1])
		var c0 := cell(at - Vector2(r, r))
		var c1 := cell(at + Vector2(r, r))
		for y in range(c0.y, c1.y + 1):
			for x in range(c0.x, c1.x + 1):
				var c := Vector2i(x, y)
				if _grid.is_in_boundsv(c) and not was.has(c) and (Vector2(c) * CELL).distance_to(at) <= r:
					was[c] = _grid.get_point_weight_scale(c)
					_grid.set_point_weight_scale(c, CROWD)
	var ids := _grid.get_id_path(cell(from), cell(to))
	var out := _pulled(ids)
	for c in was:
		_grid.set_point_weight_scale(c, was[c])
	if out.is_empty():
		return out
	out[0] = from
	if out.size() > 1:
		out[out.size() - 1] = to
	return out


## Keep only the corners he has to turn. A straight run may not cost more than
## the cells it replaces, so he still keeps off the walls and out of people.
func _pulled(ids: Array[Vector2i]) -> PackedVector2Array:
	var out := PackedVector2Array()
	if ids.is_empty():
		return out
	var cost := PackedFloat32Array([0.0])
	for i in range(1, ids.size()):
		cost.append(cost[i - 1] + Vector2(ids[i] - ids[i - 1]).length() * _grid.get_point_weight_scale(ids[i]))
	out.append(Vector2(ids[0]) * CELL)
	var i := 0
	while i < ids.size() - 1:
		var j := mini(i + 60, ids.size() - 1)
		while j > i + 1 and not _straight(ids[i], ids[j], cost[j] - cost[i]):
			j -= 1 if j - i < 12 else 4
		j = maxi(j, i + 1)
		out.append(Vector2(ids[j]) * CELL)
		i = j
	return out


func _straight(a: Vector2i, b: Vector2i, most: float) -> bool:
	var run := Vector2(b - a)
	var n := int(ceil(run.length() * 1.5))
	var spent := 0.0
	for k in range(1, n + 1):
		var c := Vector2i((Vector2(a) + run * float(k) / n).round())
		if _grid.is_point_solid(c):
			return false
		spent += run.length() / n * _grid.get_point_weight_scale(c)
	return spent <= most * 1.04 + 0.01


## How far along `side` (up to 1) a clone at `p` can step and still have room.
func room_beside(p: Vector2, side: Vector2) -> float:
	for k in [1.0, 0.75, 0.5, 0.25]:
		if is_free(p + side * k):
			return k
	return 0.0


# ---------------------------------------------------------------- along a way

static func length(pts: PackedVector2Array) -> float:
	var l := 0.0
	for i in pts.size() - 1:
		l += pts[i].distance_to(pts[i + 1])
	return l


static func at(pts: PackedVector2Array, gone: float) -> Vector2:
	var left := maxf(gone, 0.0)
	for i in pts.size() - 1:
		var l := pts[i].distance_to(pts[i + 1])
		if left <= l:
			return pts[i].lerp(pts[i + 1], left / maxf(l, 0.0001))
		left -= l
	return pts[pts.size() - 1]


## The same with the corners cut round: the middle of a short stretch of it,
## shorter towards both ends so he starts and stops where he should.
static func smooth(pts: PackedVector2Array, gone: float, total: float) -> Vector2:
	var half := minf(0.42, minf(gone, total - gone))
	if half <= 0.02:
		return at(pts, gone)
	var s := Vector2.ZERO
	for k in 7:
		s += at(pts, gone + (k - 3) / 3.0 * half)
	return s / 7.0
