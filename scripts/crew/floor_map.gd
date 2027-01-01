class_name FloorMap
extends RefCounted
## The floor of some rooms as it really is, read off everything that stands in
## them: how high it is at any spot (door sills, painted lines), and what sticks
## up out of it low down. The floor plan the crew walk by has only boxes, and a
## small droid would clip what those leave out. Reading the meshes is done a few
## a frame, the sums on another thread.
##
##   var f := FloorMap.new(nodes, over, skip)
##   if f.read(): ...                     every frame until it's true
##   f.height(p)

const FINE := 0.025            # metres a cell of the heights
const ROUGH := 0.05            # and of what stands there
const STEP := 0.034            # what's higher than this isn't driven over
const TALL := 0.29             # and what's higher up goes over its back
const LOW := 0.03              # metres below the deck that still count
const EACH := 2500             # microseconds a frame for the meshes
const UNIT := 0.0005           # metres a step in `_high`

var done := false
var after := Callable()        # what else there is to work out on that thread
var _todo: Array = []          # nodes to look at yet
var _skip := Callable()
var _got: Array = []           # [its faces, where it is]
var _high := PackedByteArray()      # the floor, in UNITs over -LOW (0: no floor)
var _solid := PackedByteArray()     # 1: something stands there
var _lo := Vector2.ZERO
var _wide := 0                 # fine cells across, rough ones, and how many rows of each
var _rows := 0
var _wide2 := 0
var _rows2 := 0
var _task := -1


## `nodes`: the rooms. `over`: the floor plan they are on, x and z. `skip`: whatever moves.
func _init(nodes: Array, over: Rect2, skip: Callable) -> void:
	_lo = over.position
	_wide = ceili(over.size.x / FINE) + 1
	_rows = ceili(over.size.y / FINE) + 1
	_wide2 = ceili(over.size.x / ROUGH) + 1
	_rows2 = ceili(over.size.y / ROUGH) + 1
	_todo.assign(nodes)
	_skip = skip


## Reads on for a moment. True once it's all known.
func read() -> bool:
	if done:
		return true
	var t := Time.get_ticks_usec()
	while not _todo.is_empty() and Time.get_ticks_usec() - t < EACH:
		var n = _todo.pop_back()
		if not is_instance_valid(n) or not (n as Node).is_inside_tree() or _skip.call(n):
			continue
		_todo.append_array((n as Node).get_children())
		var m := n as MeshInstance3D
		if m == null or m.mesh == null:
			continue
		var x: Transform3D = m.global_transform
		var b: AABB = x * m.get_aabb()
		if b.position.y < TALL and b.end.y > -LOW and b.position.y > -4.0:
			_got.append([m.mesh.get_faces(), x])
	if not _todo.is_empty():
		return false
	if _task < 0:
		_task = WorkerThreadPool.add_task(_lay)
	elif WorkerThreadPool.is_task_completed(_task):
		WorkerThreadPool.wait_for_task_completion(_task)
		_got.clear()
		done = true
	return done


## Nobody wants it any more.
func drop() -> void:
	_todo.clear()
	if _task >= 0 and not done:
		WorkerThreadPool.wait_for_task_completion(_task)
		done = true


func _lay() -> void:
	_high.resize(_wide * _rows)
	_solid.resize(_wide2 * _rows2)
	for e in _got:
		var f: PackedVector3Array = (e[1] as Transform3D) * (e[0] as PackedVector3Array)
		for i in range(0, f.size() - 2, 3):
			var a := f[i]
			var b := f[i + 1]
			var c := f[i + 2]
			var top := maxf(a.y, maxf(b.y, c.y))
			var foot := minf(a.y, minf(b.y, c.y))
			if foot > TALL or top < -LOW:
				continue
			if top > STEP:
				_stands(a, b, c, top, foot)
			elif absf((b - a).cross(c - a).normalized().y) > 0.4:
				_floor(a, b, c)
	if after.is_valid():
		after.call()


## A plate of the floor.
func _floor(a: Vector3, b: Vector3, c: Vector3) -> void:
	var n := (b - a).cross(c - a)
	var sx := -n.x / n.y
	var sz := -n.z / n.y
	var r0 := maxi(ceili((minf(a.z, minf(b.z, c.z)) - _lo.y) / FINE - 0.02), 0)
	var r1 := mini(floori((maxf(a.z, maxf(b.z, c.z)) - _lo.y) / FINE + 0.02), _rows - 1)
	for r in range(r0, r1 + 1):
		var z := _lo.y + r * FINE
		var s := _across(a, b, c, z)
		var i0 := maxi(ceili((s.x - _lo.x) / FINE - 0.02), 0)
		var i1 := mini(floori((s.y - _lo.x) / FINE + 0.02), _wide - 1)
		var y := a.y + (_lo.x + i0 * FINE - a.x) * sx + (z - a.z) * sz
		for i in range(r * _wide + i0, r * _wide + i1 + 1):
			var v := clampi(roundi((y + LOW) / UNIT), 1, 255)
			if _high[i] < v:
				_high[i] = v
			y += sx * FINE


## From where to where a triangle reaches in x on the line z.
static func _across(a: Vector3, b: Vector3, c: Vector3, z: float) -> Vector2:
	var lo := INF
	var hi := -INF
	for e in [[a, b], [b, c], [c, a]]:
		var p: Vector3 = e[0]
		var q: Vector3 = e[1]
		if (p.z < z - 0.0005 and q.z < z - 0.0005) or (p.z > z + 0.0005 and q.z > z + 0.0005):
			continue
		if absf(q.z - p.z) < 0.0005:
			lo = minf(lo, minf(p.x, q.x))
			hi = maxf(hi, maxf(p.x, q.x))
			continue
		var x := lerpf(p.x, q.x, clampf((z - p.z) / (q.z - p.z), 0.0, 1.0))
		lo = minf(lo, x)
		hi = maxf(hi, x)
	return Vector2(lo, hi)


## Something that sticks up: the part of it between STEP and TALL, seen from above.
func _stands(a: Vector3, b: Vector3, c: Vector3, top: float, foot: float) -> void:
	var at := PackedVector3Array([a, b, c])
	if foot < STEP:
		at = Geometry3D.clip_polygon(at, Plane(Vector3.DOWN, -STEP))
	if top > TALL and not at.is_empty():
		at = Geometry3D.clip_polygon(at, Plane(Vector3.UP, TALL))
	var n := at.size()
	if n < 2:
		return
	for i in n:
		var p := at[i]
		var q := at[(i + 1) % n]
		var steps := ceili(Vector2(q.x - p.x, q.z - p.z).length() / (ROUGH * 0.7)) + 1
		for k in steps + 1:
			var s := p.lerp(q, float(k) / steps)
			var x := roundi((s.x - _lo.x) / ROUGH)
			var z := roundi((s.z - _lo.y) / ROUGH)
			if x >= 0 and z >= 0 and x < _wide2 and z < _rows2:
				_solid[z * _wide2 + x] = 1
	for i in range(1, n - 1):
		var t0 := at[0]
		var t1 := at[i]
		var t2 := at[i + 1]
		if absf((t1 - t0).cross(t2 - t0).y) < ROUGH * ROUGH:
			continue
		var r0 := maxi(ceili((minf(t0.z, minf(t1.z, t2.z)) - _lo.y) / ROUGH), 0)
		var r1 := mini(floori((maxf(t0.z, maxf(t1.z, t2.z)) - _lo.y) / ROUGH), _rows2 - 1)
		for r in range(r0, r1 + 1):
			var s := _across(t0, t1, t2, _lo.y + r * ROUGH)
			for x in range(maxi(ceili((s.x - _lo.x) / ROUGH), 0), mini(floori((s.y - _lo.x) / ROUGH), _wide2 - 1) + 1):
				_solid[r * _wide2 + x] = 1


## How high the floor is there (metres), smooth between the cells.
func height(p: Vector2) -> float:
	var q := (p - _lo) / FINE
	var x := floori(q.x)
	var z := floori(q.y)
	if x < 0 or z < 0 or x >= _wide - 1 or z >= _rows - 1:
		return 0.0
	var i := z * _wide + x
	var fx := q.x - x
	var fz := q.y - z
	var h := lerpf(lerpf(_high[i], _high[i + 1], fx), lerpf(_high[i + _wide], _high[i + _wide + 1], fx), fz)
	return h * UNIT - LOW


## Metres from that spot to the nearest thing that stands there, `most` at most.
func gap(p: Vector2, most: float) -> float:
	var q := (p - _lo) / ROUGH
	var k := most / ROUGH
	var least := k * k
	for z in range(maxi(ceili(q.y - k), 0), mini(floori(q.y + k), _rows2 - 1) + 1):
		for x in range(maxi(ceili(q.x - k), 0), mini(floori(q.x + k), _wide2 - 1) + 1):
			if _solid[z * _wide2 + x] != 0:
				least = minf(least, Vector2(x, z).distance_squared_to(q))
	return sqrt(least) * ROUGH


## Shuts the cells of a floor plan that are nearer than `r` to anything.
func shut(plan: CrewPaths, r: float) -> void:
	var k := ceili(r / CrewPaths.CELL)
	for i in _solid.size():
		if _solid[i] == 0:
			continue
		var p := _lo + Vector2(i % _wide2, floori(float(i) / _wide2)) * ROUGH
		var mid := CrewPaths.cell(p)
		for z in range(mid.y - k, mid.y + k + 1):
			for x in range(mid.x - k, mid.x + k + 1):
				var c := Vector2i(x, z)
				if (Vector2(c) * CrewPaths.CELL).distance_squared_to(p) < r * r and plan._grid.is_in_boundsv(c):
					plan._grid.set_point_solid(c)
