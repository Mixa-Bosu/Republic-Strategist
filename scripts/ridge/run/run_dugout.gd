class_name RunDugout
extends RefCounted
## Dugouts along a trench of Rook's run, and what is left of one that fell in:
## a roof of logs and planks with earth thrown over it, a floor of boards,
## doorways, heaps of earth with timber sticking out of them.
##
##   RunDugout.roof(land, tiles, [[door tile, which way is out], ..])
##   RunDugout.heap(land, [tile, ..], 1.7)

const UNDER := 0.07              ## how high the logs lie over the ground outside
const LOG := 0.085
const COVER := 0.46              ## the earth on top, over the ground
const PAST := 1.15               ## how far it runs out round about
const FINE := 0.24
const LIT := 0.15                ## so much of the sky's light gets in


# ================================================================ a roof

## Rooms are rectangles of tiles. doors: tiles that belong to it, one wide.
static func roof(land: RunLand, tiles: Array, doors: Array, seed_v := 1, cloths := true) -> Node3D:
	var r := RandomNumberGenerator.new()
	r.seed = seed_v
	var n := Node3D.new()
	n.name = "Roof"
	land.add_child(n)
	var wood := RunTimber.new()
	wood.rng.seed = seed_v
	n.add_child(wood)
	var all := {}
	for c: Vector2i in tiles:
		all[c] = true
	_logs(land, wood, _rect(land, tiles), r)
	_boards(land, wood, _rect(land, tiles), r)
	for d: Array in doors:
		all[d[0]] = true
		var one := _rect(land, [d[0]])
		_logs(land, wood, one, r, Vector2(d[1]).orthogonal())
		_boards(land, wood, one, r)
		doorway(land, wood, d[0], d[1], r, n, cloths)
	wood.stands()
	var box := _rect(land, all.keys())
	var g := land.bare(box.get_center().x, box.get_center().y)
	var bump := FastNoiseLite.new()
	bump.seed = seed_v
	bump.frequency = 0.55
	var high := func(x: float, z: float) -> float:
		var c := land.dug.tile(x, z)
		var here := INF
		for q: Vector2i in all:
			var m := land.dug.mid(q)
			here = minf(here, Vector2(maxf(absf(x - m.x) - Trenches.CELL * 0.5, 0.0), maxf(absf(z - m.y) - Trenches.CELL * 0.5, 0.0)).length())
		if land.dug.has(c) and not all.has(c):
			return NAN
		var k := 1.0 - smoothstep(0.0, PAST, here)
		return lerpf(land.top(x, z) - 0.10, g + COVER + 0.16 * bump.get_noise_2d(x, z), k)
	land.mounds.append([box.grow(PAST), high])
	var mound := earth(land, _steps(box.position.x - PAST, box.end.x + PAST), _steps(box.position.y - PAST, box.end.y + PAST), high, 0.5)
	n.add_child(mound)
	n.add_child(_below(land, mound.mesh))
	for c: Vector2i in all:
		var m := land.dug.mid(c)
		land.roofs[c] = [land.bare(m.x, m.y) + UNDER, land.bare(m.x, m.y) + COVER]
	return n


## The same earth from underneath: what one sees between the logs.
static func _below(land: RunLand, of: ArrayMesh) -> MeshInstance3D:
	var a := of.surface_get_arrays(0)
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	for i in range(0, ix.size(), 3):
		var t := ix[i]
		ix[i] = ix[i + 1]
		ix[i + 1] = t
	var ns: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	for i in ns.size():
		ns[i] = -ns[i]
	a[Mesh.ARRAY_INDEX] = ix
	a[Mesh.ARRAY_NORMAL] = ns
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var n := MeshInstance3D.new()
	n.mesh = m
	n.material_override = RunDress.dimmed(land.ground_mat, LIT * 0.6)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n


static func _rect(land: RunLand, tiles: Array) -> Rect2:
	var out := Rect2(land.dug.mid(tiles[0]) - Vector2.ONE * Trenches.CELL * 0.5, Vector2.ONE * Trenches.CELL)
	for c: Vector2i in tiles:
		out = out.merge(Rect2(land.dug.mid(c) - Vector2.ONE * Trenches.CELL * 0.5, Vector2.ONE * Trenches.CELL))
	return out


## Grid lines whose cells never lie half over the edge of a tile.
static func _steps(a: float, b: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var x := a
	while x < b + 0.001:
		out.append(x)
		x += FINE
	if out[-1] < b - 0.02:
		out.append(b)
	return out


## Logs side by side across the short way, planks over them. across: the way they lie.
static func _logs(land: RunLand, w: RunTimber, box: Rect2, r: RandomNumberGenerator, across := Vector2.ZERO) -> void:
	if across == Vector2.ZERO:
		across = Vector2(1, 0) if box.size.x <= box.size.y else Vector2(0, 1)
	across = across.abs()
	var along := Vector2(across.y, across.x)
	var long := box.size.dot(across) + 0.5
	var from := 0.16
	while from < box.size.dot(along):
		var m := box.position + along * from + across * box.size.dot(across) * 0.5
		var y := land.bare(m.x, m.y) + UNDER + LOG
		var turn := Basis(Vector3.UP, atan2(across.x, across.y) + r.randf_range(-0.02, 0.02)) * Basis(Vector3.RIGHT, PI * 0.5 + r.randf_range(-0.008, 0.008))
		var l := RunTimber.log_(snappedf(long, 0.1), LOG * [0.92, 1.0, 1.08][r.randi() % 3], 31 + r.randi() % 4)
		w.put(RunTimber.inside(l, LIT), Transform3D(turn, Vector3(m.x, y, m.y) - turn.y * long * 0.5))
		from += r.randf_range(0.40, 0.50)
	# (seen between the logs)
	var o := 0.12
	while o < box.size.dot(across) + 0.1:
		var run := box.size.dot(along)
		var n := maxi(1, ceili(run / 2.6))
		for i in n:
			var long_ := run / n + 0.12
			var m := box.position + across * o + along * (i + 0.5) * run / n
			var p := RunTimber.plank(Vector3(snappedf(long_, 0.1), 0.035, 0.23), 41 + r.randi() % 5, 0.3)
			w.put(RunTimber.inside(p, LIT), Transform3D(Basis(Vector3.UP, atan2(-along.y, along.x) + r.randf_range(-0.01, 0.01)), Vector3(m.x, land.bare(m.x, m.y) + UNDER + LOG * 2.05 + r.randf_range(0.0, 0.02), m.y)))
		o += 0.24


## A floor of planks.
static func _boards(land: RunLand, w: RunTimber, box: Rect2, r: RandomNumberGenerator) -> void:
	var along := Vector2(1, 0) if box.size.x >= box.size.y else Vector2(0, 1)
	var across := Vector2(along.y, along.x)
	var run := box.size.dot(along)
	var n := maxi(1, ceili(run / 2.6))
	var o := 0.12
	while o < box.size.dot(across):
		for i in n:
			var m := box.position + across * o + along * ((i + 0.5) * run / n + r.randf_range(-0.02, 0.02))
			var p := RunTimber.plank(Vector3(snappedf(run / n - 0.02, 0.05), 0.045, 0.225), 51 + r.randi() % 6, 0.55)
			w.put(RunTimber.inside(p, LIT), Transform3D(Basis(Vector3.UP, atan2(-along.y, along.x)) * Basis(Vector3.RIGHT, r.randf_range(-0.015, 0.015)), Vector3(m.x, land.deck(m.x, m.y) - 0.012 + r.randf_range(-0.006, 0.006), m.y)))
		o += 0.245


## The way in: two posts, boards beside them, a lintel, sandbags on top.
static func doorway(land: RunLand, w: RunTimber, c: Vector2i, out: Vector2i, r: RandomNumberGenerator, up: Node3D, cloth := true) -> void:
	var o := Vector2(out)
	var x := o.orthogonal()
	var m := land.dug.mid(c) + o * (Trenches.CELL * 0.5 - 0.10)
	var y := land.deck(m.x, m.y)
	var g := land.bare(m.x, m.y)
	var yaw := atan2(o.x, o.y)
	for s: float in [-1.0, 1.0]:
		var p := m + x * s * 0.64
		w.put(RunTimber.log_(2.1, 0.075, 61 + r.randi() % 3), Transform3D(Basis(Vector3.UP, r.randf() * TAU) * Basis.from_euler(Vector3(r.randf_range(-0.015, 0.015), 0, r.randf_range(-0.015, 0.015))), Vector3(p.x, y - 0.06, p.y)))
		for i in 2:
			var q := m + x * s * (0.72 + 0.10 * i) - o * 0.02
			w.put(RunTimber.plank(Vector3(2.0, 0.03, 0.12), 65 + r.randi() % 3, 0.4), Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, PI * 0.5) * Basis(Vector3.RIGHT, PI * 0.5), Vector3(q.x, y + 0.98, q.y)))
		var b := m + x * s * 0.76
		land.solids.add(Vector3(b.x, y + 1.0, b.y), Vector3(0.24, 2.1, 0.14), yaw, "wood")
	var turn := Basis(Vector3.UP, atan2(x.x, x.y)) * Basis(Vector3.RIGHT, PI * 0.5)
	w.put(RunTimber.log_(2.0, 0.095, 68), Transform3D(turn, Vector3(m.x, g + UNDER - 0.10, m.y) + Vector3(o.x, 0, o.y) * 0.05 - turn.y * 1.0))
	for i in 3:
		var p := m + o * 0.07
		w.put(RunTimber.plank(Vector3(1.9, 0.035, 0.17), 71 + i, 0.45), Transform3D(Basis(Vector3.UP, atan2(-x.y, x.x)) * Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.UP, r.randf_range(-0.02, 0.02)), Vector3(p.x, g + UNDER + 0.05 + i * 0.165, p.y)))
	for i in 2:
		var bag := MeshInstance3D.new()
		var kind: String = TrenchView.BAGS[r.randi() % 2]
		bag.mesh = TrenchView.mesh(kind)
		up.add_child(bag)
		var p := m - o * (0.02 + 0.16 * i)
		bag.transform = Transform3D(Basis(Vector3.UP, yaw + r.randf_range(-0.03, 0.03)), Vector3(p.x, g + COVER + 0.02 + 0.13 * i, p.y))
	if cloth:
		var s := 1.0 if r.randf() < 0.5 else -1.0
		var at := m - o * 0.10 + x * s * 0.46
		curtain(up, Vector3(at.x, g + UNDER - 0.18, at.y), yaw, 0.32, land.dug.deep - 0.24, r.randi())


## A sack cloth hung across a door and pushed aside.
static func curtain(up: Node3D, at: Vector3, yaw: float, wide: float, long: float, seed_v: int) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := FastNoiseLite.new()
	n.seed = seed_v
	n.frequency = 1.0
	var across := 40
	var down := 16
	for j in down + 1:
		for i in across + 1:
			var u := float(i) / across
			var v := float(j) / down
			var tie := 1.0 - 0.45 * exp(-pow((v - 0.52) / 0.16, 2.0))
			var x := (u - 0.5) * wide * tie + 0.05 * v * n.get_noise_2d(v * 1.5, 3.0)
			var z := (0.030 + 0.022 * v) * sin(u * 31.0 + 2.2 * n.get_noise_2d(u * 2.0, v * 1.3)) * tie + 0.03 * n.get_noise_2d(u * 1.2, v * 2.0)
			st.set_color(Color(0.55 + 0.45 * smoothstep(-0.03, 0.03, z), 0.25 + 0.5 * smoothstep(0.7, 1.0, v), 0))
			st.set_uv(Vector2(u * 1.6, v * long))
			st.add_vertex(Vector3(x, -v * long + 0.02 * n.get_noise_2d(u * 4.0, 9.0) * v, z))
	for j in down:
		for i in across:
			var a := j * (across + 1) + i
			for k: int in [a, a + 1, a + across + 1, a + 1, a + across + 2, a + across + 1]:
				st.add_index(k)
	st.generate_normals()
	st.generate_tangents()
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = RunTimber.dimmed(TrenchView.skin("trench_bag"), 0.6)
	up.add_child(m)
	m.transform = Transform3D(Basis(Vector3.UP, yaw), at)
	return m


# ================================================================ earth

## Ground of its own over that grid. high.call(x, z): how high, NAN for none
## there; where it ends it goes straight down by `skirt`.
static func earth(land: RunLand, xs: PackedFloat32Array, zs: PackedFloat32Array, high: Callable, skirt := 0.0) -> MeshInstance3D:
	var wide := xs.size()
	var h := PackedFloat32Array()
	for z in zs:
		for x in xs:
			h.append(high.call(x, z))
	var there := func(i: int, j: int) -> bool:
		if i < 0 or j < 0 or i >= wide - 1 or j >= zs.size() - 1:
			return false
		return not is_nan(float(high.call((xs[i] + xs[i + 1]) * 0.5, (zs[j] + zs[j + 1]) * 0.5)))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var tint := FastNoiseLite.new()
	tint.seed = 7
	tint.frequency = 0.3
	var at := func(i: int, j: int) -> Vector3:
		var y := h[j * wide + i]
		if is_nan(y):
			# (its neighbour's, for a square that ends here)
			for o: Vector2i in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, -1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1)]:
				var a := i + o.x
				var b := j + o.y
				if a >= 0 and b >= 0 and a < wide and b < zs.size() and not is_nan(h[b * wide + a]):
					y = h[b * wide + a]
					break
		return Vector3(xs[i], y if not is_nan(y) else land.top(xs[i], zs[j]), zs[j])
	var add := func(p: Vector3) -> void:
		st.set_color(Color(0.86 + 0.2 * tint.get_noise_2d(p.x, p.z), 0.35 + 0.5 * tint.get_noise_2d(p.z + 40.0, p.x), 0.10))
		st.set_uv(Vector2(p.x + p.y * 0.6, p.z + p.y * 0.6) * 0.1)
		st.set_uv2(Vector2(99.0, 0.0))          # (far from any path)
		st.add_vertex(p)
	for j in zs.size() - 1:
		for i in wide - 1:
			if not there.call(i, j):
				continue
			var a: Vector3 = at.call(i, j)
			var b: Vector3 = at.call(i + 1, j)
			var c: Vector3 = at.call(i, j + 1)
			var d: Vector3 = at.call(i + 1, j + 1)
			for p: Vector3 in [a, b, c, b, d, c]:
				add.call(p)
			if skirt > 0.0:
				for e: Array in [[i - 1, j, c, a], [i + 1, j, b, d], [i, j - 1, a, b], [i, j + 1, d, c]]:
					if not there.call(e[0], e[1]):
						var p: Vector3 = e[2]
						var q: Vector3 = e[3]
						var low := Vector3.DOWN * skirt
						for v: Vector3 in [p, p + low, q, q, p + low, q + low]:
							add.call(v)
	st.index()
	st.generate_normals()
	st.generate_tangents()
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = land.ground_mat
	return m


## A trench that has fallen in there: earth up to `high` over the boards, broken
## planks and a log or two in it. open: which way it slopes down (none: both).
static func heap(land: RunLand, tiles: Array, high := 1.6, open := Vector2.ZERO, seed_v := 3, solid := true) -> Node3D:
	var r := RandomNumberGenerator.new()
	r.seed = seed_v
	var n := Node3D.new()
	n.name = "Heap"
	land.add_child(n)
	var box := _rect(land, tiles)
	var mid := box.get_center()
	var bump := FastNoiseLite.new()
	bump.seed = seed_v
	bump.frequency = 0.8
	bump.fractal_octaves = 3
	var up := func(x: float, z: float) -> float:
		var p := Vector2(x, z)
		var k := 1.0
		if open != Vector2.ZERO:
			var far := (p - mid).dot(open) / (absf(box.size.dot(open.abs())) * 0.5)
			k = 1.0 - smoothstep(-0.5, 1.25, far)
		var side := 0.12 * absf((p - mid).dot(open.orthogonal() if open != Vector2.ZERO else Vector2(1, 0)))
		if not land.in_trench(x, z) and not box.has_point(p):
			# (and thins out there)
			var past := Vector2(maxf(absf(x - mid.x) - box.size.x * 0.5, 0.0), maxf(absf(z - mid.y) - box.size.y * 0.5, 0.0)).length()
			k *= 1.0 - 0.10 * smoothstep(0.25, 0.55, past)
		return land.deck(x, z) - 0.12 + (high + 0.12 + side) * k + (0.34 * bump.get_noise_2d(x, z) + 0.10 * bump.get_noise_2d(x * 3.3, z * 3.3)) * (0.35 + 0.65 * k)
	# (one that fills the trench lies over its edges too)
	var grow := 0.12 if high < 2.0 else 0.55
	# (up there one walks on it as far down as it's worth climbing)
	land.mounds.append([box, func(x: float, z: float) -> float:
		var y := float(up.call(x, z))
		return y if y > land.deck(x, z) + 1.0 else NAN])
	n.add_child(earth(land, _steps(box.position.x - grow, box.end.x + grow), _steps(box.position.y - grow, box.end.y + grow), up))
	var w := RunTimber.new()
	n.add_child(w)
	for i in 3 + tiles.size() * 2:
		var p := Vector2(r.randf_range(box.position.x + 0.2, box.end.x - 0.2), r.randf_range(box.position.y + 0.2, box.end.y - 0.2))
		var at := Vector3(p.x, float(up.call(p.x, p.y)) - r.randf_range(0.0, 0.12), p.y)
		var turn := Basis(Vector3.UP, r.randf() * TAU) * Basis(Vector3.BACK, r.randf_range(-0.75, 0.75)) * Basis(Vector3.RIGHT, r.randf_range(-0.5, 0.5))
		if i % 4 == 0:
			w.put(RunTimber.log_(1.6, 0.075, 61 + r.randi() % 3), Transform3D(turn * Basis(Vector3.BACK, PI * 0.5), at))
		else:
			w.put(RunTimber.plank(Vector3([0.9, 1.3, 1.7][r.randi() % 3], 0.032, 0.18), 81 + r.randi() % 5, 0.7), Transform3D(turn, at))
	w.stands()
	if solid:
		land.solids.add(Vector3(mid.x, land.deck(mid.x, mid.y) + 0.9, mid.y) - Vector3(open.x, 0, open.y) * box.size.dot(open.abs()) * 0.2, Vector3(box.size.x, 2.2, box.size.y) - Vector3(absf(open.x), 0, absf(open.y)) * box.size.dot(open.abs()) * 0.35, 0.0, "ground")
	return n
