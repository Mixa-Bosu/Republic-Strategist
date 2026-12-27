class_name VetDashSolids
extends RefCounted
## What is solid in the lobby and its street, as boxes with a height: what a
## bolt hits, what the camera doesn't go through, what a man walks round. A
## pillar that falls is dropped from it by its tag.

class Box:
	var xf: Transform3D
	var inv: Transform3D
	var half: Vector3
	var tag := ""
	var walk := true             # stops a man
	var shot := true             # stops a bolt and the camera

var list: Array[Box] = []


## `at` is its middle.
func add(at: Vector3, size: Vector3, yaw := 0.0, tag := "", walk := true, shot := true) -> Box:
	var b := Box.new()
	b.xf = Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), at)
	b.inv = b.xf.affine_inverse()
	b.half = size / 2.0
	b.tag = tag
	b.walk = walk
	b.shot = shot
	list.append(b)
	return b


func drop(tag: String) -> void:
	list.assign(list.filter(func(b): return b.tag != tag))


## Somebody pushes it along.
func shift(tag: String, at: Vector3, yaw: float) -> void:
	for b in list:
		if b.tag == tag:
			b.xf = Transform3D(Basis(Vector3.UP, yaw), Vector3(at.x, b.xf.origin.y, at.z))
			b.inv = b.xf.affine_inverse()


## The first thing between two points: {t (0 to 1), at, out, tag}, or {} for
## nothing. grow: as if everything were that much thicker (for the camera).
func ray(a: Vector3, b: Vector3, grow := 0.0, not_tag := "") -> Dictionary:
	var best := 1.0
	var hit: Box = null
	var axis := 0
	var sign_at := 1.0
	for e in list:
		if not e.shot or (not_tag != "" and e.tag == not_tag):
			continue
		var p := e.inv * a
		var d := e.inv.basis * (b - a)
		var h := e.half + Vector3.ONE * grow
		var lo := 0.0
		var hi := best
		var ax := -1
		var sg := 1.0
		var ok := true
		for i in 3:
			if absf(d[i]) < 0.000001:
				if absf(p[i]) > h[i]:
					ok = false
					break
				continue
			var t0 := (-h[i] - p[i]) / d[i]
			var t1 := (h[i] - p[i]) / d[i]
			var s := -1.0
			if t0 > t1:
				var x := t0
				t0 = t1
				t1 = x
				s = 1.0
			if t0 > lo:
				lo = t0
				ax = i
				sg = s
			hi = minf(hi, t1)
			if lo > hi:
				ok = false
				break
		# (one that begins inside a box isn't stopped by it)
		if ok and ax >= 0 and lo < best:
			best = lo
			hit = e
			axis = ax
			sign_at = sg
	if hit == null:
		return {}
	var out := Vector3.ZERO
	out[axis] = sign_at
	return {"t": best, "at": a.lerp(b, best), "out": (hit.xf.basis * out).normalized(), "tag": hit.tag}


## Is a point inside anything (a man or a camera shouldn't be)?
func inside(p: Vector3, grow := 0.0) -> bool:
	for e in list:
		if e.shot:
			var q := e.inv * p
			if absf(q.x) < e.half.x + grow and absf(q.y) < e.half.y + grow and absf(q.z) < e.half.z + grow:
				return true
	return false


## The floor plan for HubWalk, into the same Array every time (whoever walks
## keeps hold of it).
## The way from a to b round the first thing that stands in it: b itself, or
## the corner to go by first. r: how wide he is.
func around(a: Vector3, b: Vector3, r := 0.42) -> Vector3:
	var hit: Box = null
	var first := 1.0
	for x in list:
		if not x.walk or x.half.y < 0.2 or absf(x.xf.origin.y - a.y) > x.half.y + 1.2:
			continue
		var u := _cuts(x, a, b, r - 0.15)
		if u >= 0.0 and u < first:
			first = u
			hit = x
	if hit == null:
		return b
	var best := b
	var least := INF
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var c := hit.xf * Vector3(sx * (hit.half.x + r + 0.05), 0, sz * (hit.half.z + r + 0.05))
			c.y = a.y
			var near := Vector2(c.x - a.x, c.z - a.z).length()
			if near < 0.12 or _cuts(hit, a, c, r - 0.15) >= 0.0:
				continue
			var far := near + Vector2(b.x - c.x, b.z - c.z).length()
			if _cuts(hit, c, b, r - 0.15) >= 0.0:
				far += 1.5
			if far < least:
				least = far
				best = c
	return best


## How far along a to b (0 to 1) that enters the box seen from above, or -1.
static func _cuts(x: Box, a: Vector3, b: Vector3, r: float) -> float:
	var p := x.inv * a
	var q := x.inv * b
	var lo := 0.0
	var hi := 1.0
	for k in [0, 2]:
		var h := x.half[k] + r
		var d := q[k] - p[k]
		if absf(d) < 0.0001:
			if absf(p[k]) > h:
				return -1.0
			continue
		var t0 := (-h - p[k]) / d
		var t1 := (h - p[k]) / d
		lo = maxf(lo, minf(t0, t1))
		hi = minf(hi, maxf(t0, t1))
	return lo if lo < hi else -1.0


func plan(boxes: Array) -> void:
	boxes.clear()
	for b in list:
		if b.walk:
			boxes.append(HubWalk.box_from(b.xf, b.half * 2.0))
