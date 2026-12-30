class_name RunTimber
extends Node3D
## What the mine is held up with, and what was left in it: frames of round
## timber with planks over them, rows of posts, rails on sleepers. All of it
## is shapes made here, in a few versions each, drawn many at a time and cut
## into the pieces the mine is shown in (RunMine.sorts).

const POST := 0.105              # metres, half as thick as a post
const RAIL := 0.60               # between the two rails
const PIECE := 6                 # tiles

static var _mats := {}
static var _made := {}

var land: RunMine
var rng := RandomNumberGenerator.new()
var caps: Array = []             ## the beams across: [middle, the way it lies, half as long]
var _lots := {}                  # piece -> [Transform3D]


static func skin(what: String) -> Material:
	if _mats.has(what):
		return _mats[what]
	var m := ShaderMaterial.new()
	if what in ["iron", "rail"]:
		m.shader = load("res://scripts/ridge/run/run_iron.gdshader")
		m.set_shader_parameter("skin", load("res://assets/ground/rust_coarse_01_albedo.jpg"))
		m.set_shader_parameter("skin_normal", load("res://assets/ground/rust_coarse_01_normal.jpg"))
		m.set_shader_parameter("bare", 0.25 if what == "rail" else 0.0)
		_mats[what] = m
		return m
	m.shader = load("res://scripts/ridge/run/run_timber.gdshader")
	var at := "res://assets/ground/bark_brown_02_%s.jpg" if what == "log" else "res://assets/env/trench/old_planks_02_%s.jpg"
	m.set_shader_parameter("skin", load(at % "albedo"))
	m.set_shader_parameter("skin_normal", load(at % "normal"))
	m.set_shader_parameter("grime", load("res://assets/ground/dirt_floor_albedo.jpg"))
	m.set_shader_parameter("tint", Vector3(0.86, 0.80, 0.72) if what == "log" else Vector3(0.74, 0.69, 0.62))
	m.set_shader_parameter("desat", 0.5 if what == "log" else 0.35)
	_mats[what] = m
	return m


## How dark the wood is where nothing lights it: every place has its own hour.
static func darkness(k: float) -> void:
	for w: String in ["log", "plank"]:
		(skin(w) as ShaderMaterial).set_shader_parameter("dark", k)


# ================================================================ shapes

## The nearest cap to there: [where on it, the way out from it towards `side`], or nothing.
func cap_near(at: Vector3, side: Vector3, most := 1.6) -> Array:
	var best := []
	for c: Array in caps:
		var along: Vector3 = c[1]
		var p: Vector3 = (c[0] as Vector3) + along * clampf((at - (c[0] as Vector3)).dot(along), -float(c[2]), float(c[2]))
		var d := Vector2(p.x - at.x, p.z - at.z).length()
		if d < most:
			most = d
			var out := along.cross(Vector3.UP).normalized()
			best = [p, out * (1.0 if out.dot(side) >= 0.0 else -1.0)]
	return best


## A round timber along +y, its foot at the origin: a little bent, thinner at
## the top, sawn off at both ends.
static func log_(long: float, r: float, seed_v: int) -> ArrayMesh:
	var key := "log%.2f_%.3f_%d" % [long, r, seed_v]
	if _made.has(key):
		return _made[key]
	var n := FastNoiseLite.new()
	n.seed = seed_v
	n.frequency = 1.0
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var round_ := 14
	var up := maxi(4, int(long / 0.22))
	var at := func(a: float, y: float) -> Vector3:
		var k := y / long
		var rr := r * lerpf(1.06, 0.92, k) * (1.0 + 0.10 * n.get_noise_3d(cos(a) * 1.3, y * 1.6, sin(a) * 1.3) + 0.05 * n.get_noise_3d(cos(a) * 4.0, y * 5.0, sin(a) * 4.0))
		return Vector3(sin(a) * rr + n.get_noise_2d(y * 0.5, 7.0) * 0.05, y, cos(a) * rr + n.get_noise_2d(y * 0.5, 31.0) * 0.05)
	for i in up + 1:
		for k in round_ + 1:
			var a := TAU * k / round_
			var y := long * i / up
			st.set_color(Color(lerpf(0.65, 1.0, smoothstep(0.0, 0.3, minf(y, long - y))), 0.75 * smoothstep(0.55, 0.0, y) + 0.12, 0.0))
			st.set_uv(Vector2(float(k) / round_ * 0.7, y * 0.9 + seed_v * 0.31))
			st.add_vertex(at.call(a, y))
	for i in up:
		for k in round_:
			var a := i * (round_ + 1) + k
			for j: int in [a, a + round_ + 1, a + 1, a + 1, a + round_ + 1, a + round_ + 2]:
				st.add_index(j)
	st.generate_normals()
	st.generate_tangents()
	var out := st.commit()
	# the sawn ends
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for e: float in [0.0, long]:
		var way := 1.0 if e > 0.0 else -1.0
		for k in round_:
			var p := at.call(TAU * k / round_, e) as Vector3
			var q := at.call(TAU * (k + 1) / round_, e) as Vector3
			var m := Vector3((at.call(0.0, e) as Vector3).x, e, (at.call(PI * 0.5, e) as Vector3).z)
			for v: Vector3 in ([m, q, p] if way > 0.0 else [m, p, q]):
				st.set_color(Color(0.9, 0.25, 0.0))
				st.set_normal(Vector3(0, way, 0))
				st.set_uv(Vector2(v.x, v.z) * 1.6 + Vector2(0.3, seed_v * 0.17))
				st.add_vertex(v)
	st.generate_tangents()
	out = st.commit(out)
	out.surface_set_material(0, skin("log"))
	out.surface_set_material(1, skin("plank"))
	_made[key] = out
	return out


## A sawn plank or beam, its middle at the origin, along x. Its edges are
## rounded a little, and no two of its ends are square.
static func plank(size: Vector3, seed_v: int, dirt := 0.2) -> ArrayMesh:
	var key := "plank%s_%d_%.1f" % [size, seed_v, dirt]
	if _made.has(key):
		return _made[key]
	var r := RandomNumberGenerator.new()
	r.seed = seed_v
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var h := size * 0.5
	var c := minf(h.y, h.z) * 0.16
	var ring := [Vector2(-h.z, -h.y + c), Vector2(-h.z, h.y - c), Vector2(-h.z + c, h.y), Vector2(h.z - c, h.y), Vector2(h.z, h.y - c), Vector2(h.z, -h.y + c), Vector2(h.z - c, -h.y), Vector2(-h.z + c, -h.y)]
	var steps := maxi(2, int(size.x / 0.35))
	var bow := r.randf_range(-0.012, 0.012) * size.x
	var twist := r.randf_range(-0.03, 0.03)
	var skew := [r.randf_range(-0.03, 0.03), r.randf_range(-0.03, 0.03)]
	var off := r.randf()
	var nicks := []
	for i in (steps + 1) * 8:
		nicks.append(r.randf_range(-1.0, 1.0) * minf(0.004, c * 0.8))
	var at := func(i: int, k: int) -> Vector3:
		var u := float(i) / steps
		var x := lerpf(-h.x, h.x, u)
		var p: Vector2 = (ring[k % 8] as Vector2).rotated(twist * (u - 0.5))
		x += (skew[0] if i == 0 else skew[1] if i == steps else 0.0) * p.x / maxf(h.z, 0.01) * 0.5
		return Vector3(x, p.y + bow * (1.0 - pow(2.0 * u - 1.0, 2.0)) + float(nicks[i * 8 + k % 8]), p.x)
	for i in steps:
		var along := 0.0
		for k in 8:
			var a: Vector3 = at.call(i, k)
			var b: Vector3 = at.call(i, k + 1)
			var e: Vector3 = at.call(i + 1, k)
			var f: Vector3 = at.call(i + 1, k + 1)
			var n := (b - a).cross(e - a).normalized()
			var wide := a.distance_to(b)
			for v: Array in [[a, along], [e, along], [b, along + wide], [b, along + wide], [e, along], [f, along + wide]]:
				var p: Vector3 = v[0]
				st.set_normal(n)
				st.set_color(Color(0.92 if n.y > -0.5 else 0.7, dirt + 0.25 * maxf(n.y, 0.0), 0.0))
				st.set_uv(Vector2(float(v[1]) * 0.9 + off, p.x * 0.55 + off * 3.0))
				st.add_vertex(p)
			along += wide
	for e: int in [0, steps]:
		var m := Vector3(-h.x if e == 0 else h.x, bow * 0.0, 0.0)
		for k in 8:
			var a: Vector3 = at.call(e, k)
			var b: Vector3 = at.call(e, k + 1)
			for v: Vector3 in ([m, a, b] if e == 0 else [m, b, a]):
				st.set_normal(Vector3(-1.0 if e == 0 else 1.0, 0, 0))
				st.set_color(Color(0.8, dirt, 0.0))
				st.set_uv(Vector2(v.z, v.y) * 1.2 + Vector2(off, 0.2))
				st.add_vertex(v)
	st.generate_tangents()
	var out := st.commit()
	out.surface_set_material(0, skin("plank"))
	_made[key] = out
	return out


## The same piece where little of the sky's light gets: under a roof.
static func inside(m: ArrayMesh, lit := 0.16) -> ArrayMesh:
	var key := "%s in %.2f" % [m.get_instance_id(), lit]
	if not _made.has(key):
		var out := m.duplicate() as ArrayMesh
		for i in out.get_surface_count():
			out.surface_set_material(i, dimmed(out.surface_get_material(i), lit))
		_made[key] = out
	return _made[key]


static func dimmed(m: Material, lit := 0.16) -> Material:
	var key := "%s in %.2f" % [m.get_instance_id(), lit]
	if not _mats.has(key):
		var out := m.duplicate() as ShaderMaterial
		out.set_shader_parameter("lit", lit)
		_mats[key] = out
	return _mats[key]


func put(piece: Mesh, t: Transform3D) -> void:
	var key := [piece, _square(t.origin)]
	if not _lots.has(key):
		_lots[key] = []
	_lots[key].append(t)


## In pieces, because no more than eight lamps shine on one mesh.
func _square(p: Vector3) -> int:
	if land != null:
		return land.piece(p.x, p.z)
	return floori(p.x / (PIECE * Trenches.CELL)) * 1000 + floori(p.z / (PIECE * Trenches.CELL))


## Everything put() so far goes up.
func stands() -> void:
	for key: Array in _lots:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = key[0]
		mm.instance_count = _lots[key].size()
		for i in _lots[key].size():
			mm.set_instance_transform(i, _lots[key][i])
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		add_child(n)
	_lots.clear()


# ================================================================ what stands where

## How far apart the frames stand in each part of the mine: how many of them
## have a cap that sags, one in so many.
const APART := {"a": [2.1, 6], "g": [2.2, 7], "w": [2.7, 6], "f": [1.5, 3], "d": [3.9, 4], "p": [3.4, 5], "l": [2.3, 9], "u": [2.6, 6]}
const POSTS := 0.088             # metres, half as thick as a post of a frame
const BEAM := "beam"             ## what stops a bolt, but is too thin to hide anybody (RunSolids)

var frames: Array = []           ## those on the right way: {posts: [foot, top] twice, way, gone}


## The whole mine: frames along every way, rails from the way in to the end of
## the long gallery.
func setup(l: RunMine) -> void:
	land = l
	rng.seed = 21
	for called: String in land.lines_:
		var w: Dictionary = land.lines_[called]
		if not APART.has(w.letter) or called == "pipes":
			continue
		_along(called, w)
	_rails()
	stands()


func _along(called: String, w: Dictionary) -> void:
	var far_one := called.begins_with("far")
	var step: float = 2.1 if far_one else APART[w.letter][0]
	var long := _long(w.pts)
	var s := 0.9 + rng.randf() * 0.5
	var i := rng.randi() % 5
	while s < long - 0.7:
		var p := land.along(called, s)
		var sags: bool = not far_one and i % int(APART[w.letter][1]) == 2
		var f := frame(p.at, p.way, rng.randf_range(1.56, 1.65) if sags else 0.0)
		if not f.is_empty() and w.main:
			f.gone = land.gone_by(p.at)
			frames.append(f)
		if f.is_empty():
			s += 0.5
		else:
			i += 1
			s += step * rng.randf_range(0.88, 1.14)


static func _long(pts: PackedVector3Array) -> float:
	var out := 0.0
	for i in pts.size() - 1:
		out += pts[i].distance_to(pts[i + 1])
	return out


## Two posts against the walls with a cap across them and planks over that, as
## the rock leaves room for it there. under: its cap has come down to so high
## (0: it holds). Nothing where a wall is missing.
func frame(at: Vector3, way: Vector3, under := 0.0, fallen := false) -> Dictionary:
	var x := way.cross(Vector3.UP).normalized()
	var tops := []
	var feet := []
	var roof := INF
	for d: float in [-0.35, 0.0, 0.35]:
		var h := land.rock_at(at + x * d + Vector3.UP * 0.9, Vector3.UP, 3.0)
		roof = minf(roof, (h.at as Vector3).y - at.y if not h.is_empty() else 9.0)
	if roof > 2.6 or roof < 1.5:
		return {}
	var high := minf(roof, 2.12) - 0.115
	if under > 0.0:
		high = minf(high, under + 0.085)
	for s: float in [-1.0, 1.0]:
		var ends := []
		for up: float in [0.25, high - 0.25]:
			var h := land.rock_at(at + Vector3.UP * up, x * s, 1.5)
			if h.is_empty() or float(h.far) > 1.02 or float(h.far) < 0.38:
				return {}
			ends.append(float(h.far))
		var slope := (float(ends[1]) - float(ends[0])) / maxf(high - 0.5, 0.5)
		# (it stands clear of the bulges, and half in the wall)
		var foot := maxf(float(ends[0]) - slope * 0.25, 0.50) + 0.005
		var head := clampf(foot + slope * high * 0.7, 0.50, 0.95)
		var a := at + x * s * foot + way * rng.randf_range(-0.05, 0.05)
		a.y = land.deck(a.x, a.z) - 0.06
		var b := at + x * s * head + way * rng.randf_range(-0.07, 0.07)
		b.y = at.y + high + 0.02 + (rng.randf_range(-0.07, 0.0) if under > 0.0 else 0.0)
		feet.append(a)
		tops.append(b)
		post(a, b, POSTS * rng.randf_range(0.92, 1.08))
		land.solids.add((a + b) * 0.5, Vector3(POSTS * 1.7, b.y - a.y, POSTS * 1.7), rad_to_deg(atan2(way.x, way.z)), BEAM, false)
	if fallen:
		return {}
	var over: Vector3 = (tops[1] as Vector3) - (tops[0] as Vector3)
	var along := over.normalized()
	var m := ((tops[0] as Vector3) + (tops[1] as Vector3)) * 0.5
	var long := over.length() + 0.34
	var turn := Basis(along, Vector3.UP, along.cross(Vector3.UP)).orthonormalized()
	turn = Basis(along, along.cross(turn.z) * -1.0, turn.z).orthonormalized()
	var cap := m + Vector3.UP * 0.055
	put(log_(1.9, POSTS * 1.02, 11 + rng.randi() % 4), Transform3D(turn * Basis(Vector3.BACK, PI * 0.5) * Basis.from_scale(Vector3(1, long / 1.9, 1)), cap + along * long * 0.5))
	caps.append([cap, along, long * 0.5 - 0.08])
	land.solids.add(cap, Vector3(long, POSTS * 1.8, POSTS * 1.7), rad_to_deg(atan2(-along.z, along.x)), BEAM, false)
	land.beam(Vector2(at.x, at.z), Vector2(x.x, x.z), 0.9, cap.y - POSTS - at.y)
	# planks between the cap and the roof
	if under <= 0.0 or rng.randf() < 0.5:
		for i in 3:
			if rng.randf() < 0.72:
				var p := cap + along * ((i - 1) * 0.36 + rng.randf_range(-0.05, 0.05)) + Vector3.UP * (POSTS + 0.016) + way * rng.randf_range(-0.15, 0.15)
				put(plank(Vector3(1.15, 0.03, 0.17), 1 + rng.randi() % 5), Transform3D(Basis(Vector3.UP, atan2(-way.z, way.x) + rng.randf_range(-0.10, 0.10)) * Basis(Vector3.BACK, rng.randf_range(-0.04, 0.04)), p))
	return {"posts": [[feet[0], tops[0]], [feet[1], tops[1]]], "way": way, "high": high}


## A post from there to there.
func post(a: Vector3, b: Vector3, r := POSTS) -> void:
	var y := (b - a).normalized()
	var z := y.cross(Vector3.RIGHT).normalized()
	put(log_(2.4, 0.1, 1 + rng.randi() % 5), Transform3D(Basis(y.cross(z), y, z) * Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(r / 0.1, a.distance_to(b) / 2.4, r / 0.1)), a))


## From the open air to the end of the long gallery.
func _rails() -> void:
	var end := land.gone_by((land.lines_.gallery.pts as PackedVector3Array)[-1]) - 1.2
	var s := 0.0
	while s < end:
		var p := land.on_main(s)
		var way: Vector3 = p.way
		var q: Vector3 = p.at
		put(plank(Vector3(0.98, 0.08, 0.16), 21 + rng.randi() % 4, 0.7), Transform3D(Basis(Vector3.UP, atan2(-way.z, way.x) + PI * 0.5 + rng.randf_range(-0.05, 0.05)), Vector3(q.x, land.deck(q.x, q.z) - 0.015, q.z)))
		s += 0.62
	var sides := [[], []]
	s = 0.0
	while s < end:
		var p := land.on_main(s)
		var x: Vector3 = (p.way as Vector3).cross(Vector3.UP)
		for i in 2:
			var q: Vector3 = (p.at as Vector3) + x * (i - 0.5) * RAIL
			(sides[i] as Array).append(Vector3(q.x, land.deck(p.at.x, p.at.z) + 0.026, q.z))
		s += 0.55
	for pts: Array in sides:
		var from := 0
		while from < pts.size() - 1:
			var to := mini(from + 10, pts.size() - 1)
			var m := MeshInstance3D.new()
			m.mesh = _rail(pts.slice(from, to + 1))
			m.material_override = skin("rail")
			add_child(m)
			from = to


## A rail through those points: a foot, a web, a head.
static func _rail(pts: Array) -> ArrayMesh:
	const SHAPE := [Vector2(-0.034, 0.0), Vector2(-0.034, 0.008), Vector2(-0.007, 0.014), Vector2(-0.007, 0.046), Vector2(-0.017, 0.052), Vector2(-0.017, 0.066), Vector2(0.017, 0.066), Vector2(0.017, 0.052), Vector2(0.007, 0.046), Vector2(0.007, 0.014), Vector2(0.034, 0.008), Vector2(0.034, 0.0)]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides := []
	for i in pts.size():
		sides.append(((pts[mini(i + 1, pts.size() - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).cross(Vector3.UP).normalized())
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var side: Vector3 = sides[i]
		var next: Vector3 = sides[i + 1]
		for k in SHAPE.size() - 1:
			var p: Vector2 = SHAPE[k]
			var q: Vector2 = SHAPE[k + 1]
			var v := [a + side * p.x + Vector3.UP * p.y, a + side * q.x + Vector3.UP * q.y, b + next * p.x + Vector3.UP * p.y, b + next * q.x + Vector3.UP * q.y]
			var n := ((v[2] as Vector3) - (v[0] as Vector3)).cross((v[1] as Vector3) - (v[0] as Vector3)).normalized()
			if n.dot(side * (p.y - q.y) + Vector3.UP * (q.x - p.x)) < 0.0:
				n = -n
			for j: int in [0, 1, 2, 2, 1, 3]:
				st.set_normal(n)
				st.add_vertex(v[j])
	return st.commit()
