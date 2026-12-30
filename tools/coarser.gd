extends RefCounted
## Makes a mesh coarser: again and again the edge whose loss is seen the least is
## pulled together into one of its two ends. No loose piece ever disappears, so
## thin struts, knees and necks stay where they are.
##
##   var idx := Coarser.new(mesh.surface_get_arrays(0)).to(900)     triangles, of the same points

const FLIPS := 0.40              ## how far a triangle may turn (its normal, before and after)
const RIM := 10.0                ## how much more an open rim counts

var points: PackedVector3Array
var uvs: PackedVector2Array
var normals: PackedVector3Array
var tris: Array = []             # three points each, or nothing once it is gone
var spot := PackedInt32Array()   # point -> the first of those that lie in the same place
var at := {}                     # place -> the triangles there: {triangle: true}
var err := {}                    # place -> ten numbers and a weight: how far from its planes a point is
var left := 0
var usual := 0.0                 # the weight a place has in the mesh as it was


func _init(a: Array) -> void:
	points = a[Mesh.ARRAY_VERTEX]
	uvs = a[Mesh.ARRAY_TEX_UV]
	normals = a[Mesh.ARRAY_NORMAL]
	_spots()
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(points.size()))
	for t in range(0, idx.size(), 3):
		var c := idx.slice(t, t + 3)
		if spot[c[0]] == spot[c[1]] or spot[c[1]] == spot[c[2]] or spot[c[2]] == spot[c[0]]:
			continue
		for i in c:
			if not at.has(spot[i]):
				at[spot[i]] = {}
				err[spot[i]] = _none()
			at[spot[i]][tris.size()] = true
		tris.append(c)
	left = tris.size()
	for c: PackedInt32Array in tris:
		_planes(c)
	for q: PackedFloat64Array in err.values():
		usual += q[10] * 2.0 / err.size()


## Down to that many triangles, or as far as it goes.
func to(many: int) -> PackedInt32Array:
	while left > many:
		if _round(many) == 0:
			break
	var out := PackedInt32Array()
	for c in tris:
		if c != null:
			out.append_array(c)
	return out


func _spots() -> void:
	var box := AABB(points[0], Vector3.ZERO)
	for p in points:
		box = box.expand(p)
	var grid := Vector3.ONE * box.get_longest_axis_size() * 0.0003
	var same := {}
	for i in points.size():
		var k := points[i].snapped(grid)
		if not same.has(k):
			same[k] = i
		spot.append(same[k])


func _none() -> PackedFloat64Array:
	var q := PackedFloat64Array()
	q.resize(11)
	return q


func _planes(c: PackedInt32Array) -> void:
	var p := points[c[0]]
	var n := (points[c[1]] - p).cross(points[c[2]] - p)
	var size := n.length()
	n = n.normalized()
	for i in c:
		_plane(err[spot[i]], n, -n.dot(p), size)
	for j in 3:
		var u := spot[c[j]]
		var v := spot[c[(j + 1) % 3]]
		if _both(u, v).size() == 1:
			var e := points[v] - points[u]
			var m := e.cross(n).normalized()
			for i in [u, v]:
				_plane(err[i], m, -m.dot(points[u]), e.length_squared() * RIM)


func _plane(q: PackedFloat64Array, n: Vector3, d: float, w: float) -> void:
	var k := [n.x * n.x, n.x * n.y, n.x * n.z, n.x * d, n.y * n.y, n.y * n.z, n.y * d, n.z * n.z, n.z * d, d * d, 1.0]
	for i in 11:
		q[i] += k[i] * w


## The triangles on both sides of an edge.
func _both(u: int, v: int) -> Array:
	return (at[u] as Dictionary).keys().filter(func(t: int) -> bool: return at[v].has(t))


## How far, squared, everything around u and v would lie from where it was, with both of them at v.
func _cost(u: int, v: int) -> float:
	var a: PackedFloat64Array = err[u]
	var b: PackedFloat64Array = err[v]
	var p := points[v]
	var x := p.x
	var y := p.y
	var z := p.z
	var e := (a[0] + b[0]) * x * x + 2.0 * (a[1] + b[1]) * x * y + 2.0 * (a[2] + b[2]) * x * z + 2.0 * (a[3] + b[3]) * x \
		+ (a[4] + b[4]) * y * y + 2.0 * (a[5] + b[5]) * y * z + 2.0 * (a[6] + b[6]) * y + (a[7] + b[7]) * z * z + 2.0 * (a[8] + b[8]) * z + a[9] + b[9]
	return absf(e) / clampf(a[10] + b[10], 1e-30, usual) + p.distance_squared_to(points[u]) * 0.002


## The cheapest edges, each of them away from the others. Returns how many went.
func _round(many: int) -> int:
	var edges := []
	for t in tris.size():
		if tris[t] == null:
			continue
		for j in 3:
			var u := spot[tris[t][j]]
			var v := spot[tris[t][(j + 1) % 3]]
			if u < v or _both(u, v).size() == 1:
				var there := _cost(u, v)
				var back := _cost(v, u)
				edges.append([there, u, v] if there < back else [back, v, u])
	edges.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0])
	var busy := {}
	var went := 0
	# (a few at a time, for what each of them costs changes as they go)
	var enough := maxi(1, mini((left - many) / 2 + 1, left / 24))
	for e: Array in edges:
		if went >= enough:
			break
		if busy.has(e[1]) or busy.has(e[2]) or not _may(e[1], e[2]):
			continue
		_pull(e[1], e[2])
		busy[e[1]] = true
		busy[e[2]] = true
		went += 1
	return went


## Whether u can go to v without a triangle that folds over or a piece that goes flat.
func _may(u: int, v: int) -> bool:
	var gone := _both(u, v)
	var around := {}
	for t: int in at[u]:
		for i in tris[t]:
			around[spot[i]] = true
	var shared := 0
	for i: int in around:
		if i != u and i != v and (at[v] as Dictionary).keys().any(func(t: int) -> bool: return i in [spot[tris[t][0]], spot[tris[t][1]], spot[tris[t][2]]]):
			shared += 1
	if gone.size() > 2 or shared != gone.size() or at[u].size() + at[v].size() - gone.size() < 6:
		return false
	for t: int in at[u]:
		if t in gone:
			continue
		var p := []
		var q := []
		for i in tris[t]:
			p.append(points[i])
			q.append(points[v] if spot[i] == u else points[i])
		var was: Vector3 = (p[1] - p[0]).cross(p[2] - p[0])
		var is_: Vector3 = (q[1] - q[0]).cross(q[2] - q[0])
		if is_.length() < 1e-14 or was.normalized().dot(is_.normalized()) < FLIPS:
			return false
	return true


func _pull(u: int, v: int) -> void:
	# (which of the points at v follows on from which at u)
	var next := {}
	for t: int in _both(u, v):
		var a := -1
		var b := -1
		for i in tris[t]:
			if spot[i] == u:
				a = i
			elif spot[i] == v:
				b = i
		next[a] = b
		for i in tris[t]:
			at[spot[i]].erase(t)
		tris[t] = null
		left -= 1
	var there := {}
	for t: int in at[v]:
		for i in tris[t]:
			if spot[i] == v:
				there[i] = true
	for i: int in next.values():
		there[i] = true
	for t: int in at[u]:
		var c: PackedInt32Array = tris[t]
		for j in 3:
			if spot[c[j]] == u:
				if not next.has(c[j]):
					next[c[j]] = _like(c[j], there.keys())
				c[j] = next[c[j]]
		tris[t] = c
		at[v][t] = true
	at.erase(u)
	for i in 11:
		err[v][i] += err[u][i]


## The one of them with the most similar paint and normal.
func _like(i: int, among: Array) -> int:
	var best: int = among[0]
	var least := INF
	for k: int in among:
		var d := uvs[i].distance_to(uvs[k]) * 4.0 + 1.0 - normals[i].dot(normals[k])
		if d < least:
			least = d
			best = k
	return best
