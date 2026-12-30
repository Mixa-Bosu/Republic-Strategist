class_name RunSolids
extends VetDashSolids
## The same boxes, kept by where they stand: a bolt or a man only asks about
## those near him, so that a place can have hundreds of them.

const WIDE := 3.0                # metres of one square
const PAST := 0.3                # a box counts for the squares this far round it too

var _by := {}                    # Vector2i -> [Box]


func add(at: Vector3, size: Vector3, yaw := 0.0, tag := "", walk := true, shot := true) -> Box:
	var b := super(at, size, yaw, tag, walk, shot)
	_book(b)
	return b


func drop(tag: String) -> void:
	super(tag)
	_again()


func shift(tag: String, at: Vector3, yaw: float) -> void:
	super(tag, at, yaw)
	_again()


func _again() -> void:
	_by.clear()
	for b in list:
		_book(b)


func _book(b: Box) -> void:
	var x := absf(b.xf.basis.x.x) * b.half.x + absf(b.xf.basis.z.x) * b.half.z + PAST
	var z := absf(b.xf.basis.x.z) * b.half.x + absf(b.xf.basis.z.z) * b.half.z + PAST
	for i in range(floori((b.xf.origin.x - x) / WIDE), floori((b.xf.origin.x + x) / WIDE) + 1):
		for j in range(floori((b.xf.origin.z - z) / WIDE), floori((b.xf.origin.z + z) / WIDE) + 1):
			var k := Vector2i(i, j)
			if not _by.has(k):
				_by[k] = []
			_by[k].append(b)


## All that could be in the way of somebody there.
func near(p: Vector2) -> Array:
	return _by.get(Vector2i(floori(p.x / WIDE), floori(p.y / WIDE)), [])


func ray(a: Vector3, b: Vector3, grow := 0.0, not_tag := "") -> Dictionary:
	var d := b - a
	var c := Vector2i(floori(a.x / WIDE), floori(a.z / WIDE))
	var sx := 1 if d.x > 0.0 else -1
	var sz := 1 if d.z > 0.0 else -1
	var tx := ((c.x + (1 if sx > 0 else 0)) * WIDE - a.x) / d.x if absf(d.x) > 0.00001 else INF
	var tz := ((c.y + (1 if sz > 0 else 0)) * WIDE - a.z) / d.z if absf(d.z) > 0.00001 else INF
	var dx := WIDE / absf(d.x) if absf(d.x) > 0.00001 else INF
	var dz := WIDE / absf(d.z) if absf(d.z) > 0.00001 else INF
	var best := 1.0
	var hit: Box = null
	var side := 0
	var way := 1.0
	while true:
		for e: Box in _by.get(c, []):
			if not e.shot or (not_tag != "" and e.tag == not_tag):
				continue
			var m := _meets(e, a, d, grow, best)
			if m.x >= 0.0:
				best = m.x
				hit = e
				side = int(m.y)
				way = m.z
		if best <= minf(tx, tz) or minf(tx, tz) > 1.0:
			break
		if tx < tz:
			c.x += sx
			tx += dx
		else:
			c.y += sz
			tz += dz
	if hit == null:
		return {}
	var out := Vector3.ZERO
	out[side] = way
	return {"t": best, "at": a + d * best, "out": (hit.xf.basis * out).normalized(), "tag": hit.tag}


## (how far along, which side of it, from below or above), or -1 for a miss.
static func _meets(e: Box, a: Vector3, d: Vector3, grow: float, best: float) -> Vector3:
	var p := e.inv * a
	var q := e.inv.basis * d
	var h := e.half + Vector3.ONE * grow
	var lo := 0.0
	var hi := best
	var axis := -1
	var way := 1.0
	for i in 3:
		if absf(q[i]) < 0.000001:
			if absf(p[i]) > h[i]:
				return Vector3(-1, 0, 0)
			continue
		var t0 := (-h[i] - p[i]) / q[i]
		var t1 := (h[i] - p[i]) / q[i]
		var s := -1.0
		if t0 > t1:
			var x := t0
			t0 = t1
			t1 = x
			s = 1.0
		if t0 > lo:
			lo = t0
			axis = i
			way = s
		hi = minf(hi, t1)
		if lo > hi:
			return Vector3(-1, 0, 0)
	return Vector3(lo, axis, way) if axis >= 0 and lo < best else Vector3(-1, 0, 0)


func inside(p: Vector3, grow := 0.0) -> bool:
	for e: Box in near(Vector2(p.x, p.z)):
		if e.shot:
			var q := e.inv * p
			if absf(q.x) < e.half.x + grow and absf(q.y) < e.half.y + grow and absf(q.z) < e.half.z + grow:
				return true
	return false
