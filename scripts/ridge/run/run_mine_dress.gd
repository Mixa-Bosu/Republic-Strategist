class_name RunMineDress
extends Node3D
## Where everything lies in the old mine, place by place: what the engineers
## left when they closed it, and what the droids did since. RunMine puts it up.
## What the part needs to get at afterwards (the lamp on the bench, the spade,
## the stones that come down) has a name here.

const WATER := -4.90             ## how high the low water stands
const LIFT := Vector2(23.6, 16.6)            ## the middle of the shaft
const HOLE := Vector2(3.0, -38.9)            ## the ladder hole
const POOL := Vector2(-22.8, -34.2)
const NUMBERS := 60              ## on the posts along the right way

## Where other ways turn off the right one, metres along it: the engineers'
## chalk points on. (From the dark on the droids have wiped it off.)
const TURNS := [24.0, 39.0, 48.0, 57.0, 66.0, 75.0, 83.0, 115.0, 123.0, 131.0, 150.0, 163.0, 173.0, 181.0, 190.0, 206.0, 221.0, 267.0, 303.0, 310.0]
const WIPED := 145.0

var mine: RunMine
var timber: RunTimber
var rng := RandomNumberGenerator.new()
var bench := Transform3D.IDENTITY            ## how the lamp lies there
var bench_lamp: Node3D
var spade: Node3D
var spade_at := Vector3.ZERO
var post := Vector3.ZERO                     ## where the charge hangs over the water
var post_out := Vector3.ZERO
var exit_post := Vector3.ZERO
var exit_out := Vector3.ZERO
var stones: Node3D                           ## all that came down, not there yet
var before: Node3D                           ## what stood there until then
var floor_lamp := {}                         ## the lantern he wakes up next to
var far_lamps := {}                          ## way -> the lantern that burns down there
var crates := Vector3.ZERO                   ## the middle of the six
var behind_it: Node3D                        ## a place on the other side of the fall
var drips: Array = []                        ## where water comes off the roof (no pool under it)
var _helmet: Node3D


func setup(m: RunMine) -> void:
	mine = m
	timber = m.timber
	rng.seed = 77
	_way_in()
	_gallery()
	_water()
	_fall()
	_dark()
	_pipes()
	_lift()
	_way_up()
	_shut()
	_painted()
	_strewn()
	timber.stands()
	if _helmet != null:
		_helmet.free()


# ================================================================ helpers

## So many metres along a way, and so many to the right of its middle.
func by(called: String, s: float, aside := 0.0) -> Vector2:
	var p := mine.along(called, s)
	var x := (p.way as Vector3).cross(Vector3.UP)
	return Vector2(p.at.x + x.x * aside, p.at.z + x.z * aside)


## The way it runs there, and degrees for something whose long side (x) lies along it.
func way(called: String, s: float) -> Vector3:
	return mine.along(called, s).way


func deg(called: String, s: float) -> float:
	var w := way(called, s)
	return rad_to_deg(atan2(-w.z, w.x))


## The wall to the right (1) or to the left (-1) of a way: [where, the way out of it].
func beside(called: String, s: float, side: float, high: float) -> Array:
	return wall(by(called, s), way(called, s).cross(Vector3.UP) * side, high)


## On the floor by that wall, so far from it.
func foot(called: String, s: float, side: float, off: float) -> Vector2:
	var w := beside(called, s, side, 0.35)
	var q: Vector3 = (w[0] as Vector3) - way(called, s).cross(Vector3.UP) * side * off
	return Vector2(q.x, q.z)


## On the rock as one sees it.
func on(q: Vector2, up := 0.0) -> Vector3:
	var y := mine.deck(q.x, q.y)
	var h := mine.rock_at(Vector3(q.x, y + 0.9, q.y), Vector3.DOWN, 2.2)
	return Vector3(q.x, (h.at.y if not h.is_empty() else y) + up, q.y)


## Standing there on its feet, or lying with the slope.
func stood(q: Vector2, deg := 0.0, up := 0.0, sloped := false) -> Transform3D:
	var b := Basis(Vector3.UP, deg_to_rad(deg))
	if sloped:
		var e := 0.35
		var n := Vector3(mine.deck(q.x - e, q.y) - mine.deck(q.x + e, q.y), 2.0 * e, mine.deck(q.x, q.y - e) - mine.deck(q.x, q.y + e)).normalized()
		b = Basis(Quaternion(Vector3.UP, n)) * b
	return Transform3D(b, on(q, up))


## The wall that way: [where, the way out of it].
func wall(q: Vector2, way: Vector3, high: float) -> Array:
	var from := Vector3(q.x, mine.deck(q.x, q.y) + high, q.y)
	var h := mine.rock_at(from, way.normalized(), 4.0)
	return [h.at, h.out] if not h.is_empty() else [from + way, -way]


func roof(q: Vector2) -> Vector3:
	var from := Vector3(q.x, mine.deck(q.x, q.y) + 1.0, q.y)
	var h := mine.rock_at(from, Vector3.UP, 8.0)
	return h.at if not h.is_empty() else from + Vector3.UP


func room(called: String) -> Node3D:
	var n := Node3D.new()
	n.name = called
	add_child(n)
	return n


## A room of its own for what comes and goes: it is shown or not by itself.
func apart(called: String) -> Node3D:
	var up := room(called)
	up.set_meta("whole", true)
	var n := Node3D.new()
	up.add_child(n)
	return n


func thing(up: Node3D, called: String, x: Transform3D, solid := true) -> Node3D:
	var n := VetProps.put(up, called, Vector3.ZERO)
	n.transform = x
	if solid:
		var s := VetProps.size_of(called)
		mine.solids.add(x.origin + Vector3.UP * s.y * 0.5, s, x.basis.get_euler().y, "wood")
	return n


## A timber lying about, its middle there.
func lies_log(up: Node3D, q: Vector2, deg: float, long: float, r: float, seed_v: int, high := 0.0) -> void:
	var n := MeshInstance3D.new()
	n.mesh = RunTimber.log_(long, r, seed_v)
	up.add_child(n)
	var x := stood(q, deg, r * 0.9 + high, true)
	n.transform = x * Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(long * 0.5, 0, 0))


## A lantern off the cap nearest to there, `off` metres along it from its middle.
func hung(q: Vector2, off: float, energy: float, reach: float, lit := true) -> Dictionary:
	var best := roof(q) + Vector3.DOWN * 0.03
	var least := 1.6
	for e: Array in timber.caps:
		var far := Vector2(e[0].x - q.x, e[0].z - q.y).length()
		if far < least:
			least = far
			best = (e[0] as Vector3) + (e[1] as Vector3) * off + Vector3.DOWN * (RunTimber.POSTS + 0.022)
	RunMineKit.join(self, [RunMineKit.round_bar(best + Vector3(0, 0.10, 0), best + Vector3(0, 0.004, 0), 0.003, 6)], RunMineKit.iron())
	return _lantern(best, energy, reach, lit)


## One on a nail in the wall or on a post: at that point, the way out.
func nailed(at: Vector3, out: Vector3, energy: float, reach: float, lit := true) -> Dictionary:
	var h := at + out * 0.085
	RunMineKit.join(self, [RunMineKit.round_bar(at - out * 0.03, h + Vector3.UP * 0.004, 0.0045, 8), RunMineKit.round_bar(h + Vector3.UP * 0.004, h + Vector3(0, 0.018, 0) + out * 0.004, 0.0045, 8)], RunMineKit.iron())
	return _lantern(h, energy, reach, lit)


func standing(at: Vector3, energy: float, reach: float, lit := true) -> Dictionary:
	return _lantern(at + Vector3.UP * 0.27, energy, reach, lit)


func _lantern(at: Vector3, energy: float, reach: float, lit: bool) -> Dictionary:
	if lit:
		return mine.lantern_at(at, energy, reach, true)
	var l := RidgeKit.lantern(mine, self, 0.0, 0.1, false)
	(l.node as Node3D).position = at
	(l.light as Light3D).visible = false
	(l.hot as ShaderMaterial).set_shader_parameter("power", 0.0)
	return l


## A clone's helmet, as it came off his head.
func helmet(up: Node3D, x: Transform3D) -> void:
	if _helmet == null:
		var b := Bodygroups.DEFAULT.duplicate()
		b.merge({"kit": "engineer", "helmet": true, "gun": ""}, true)
		var r := TrooperRig.create(1.8, Color.WHITE, "clone_unassigned:" + Bodygroups.encode(b), false)
		add_child(r)
		_helmet = r.take_off("helmet")
		r.queue_free()
		if _helmet == null:
			return
	var n := _helmet.duplicate() as Node3D
	n.transform = x
	up.add_child(n)


## Marks on the bare rock, or on whatever is there: from the middle of that
## wall, `lines` in metres. They go where it is flattest within `about` metres,
## and not behind a post.
func chalked(q: Vector2, way: Vector3, high: float, lines: Array, wide := 0.011, about := 0.0) -> void:
	var side := way.cross(Vector3.UP).normalized()
	if about > 0.0:
		var best := INF
		var to := q
		for off: float in [0.0, 0.5, -0.5, 1.0, -1.0]:
			var there := q + Vector2(side.x, side.z) * about * off
			var rough := _uneven(there, way, high, lines) + absf(off) * 0.02 + maxf(0.0, 0.7 - _to_frame(Vector3(there.x, 0.0, there.y)))
			if rough < best:
				best = rough
				to = there
		q = to
	if is_inf(_uneven(q, way, high, lines)):
		return
	var from := Vector3(q.x, mine.deck(q.x, q.y) + high, q.y)
	RunMineKit.marks(self, lines, wide, RunMineKit.brush(RunMineKit.CHALK, 0.30), func(p: Vector2) -> Array:
		var h := mine.rock_at(from + side * p.x + Vector3.DOWN * p.y, way, 4.0)
		if h.is_empty():
			return [from + side * p.x + Vector3.DOWN * p.y, -way]
		return [h.at + h.out * 0.004 - way * 0.004, h.out])


## How far the rock goes in and out under those lines (INF: there is a hole).
func _uneven(q: Vector2, way: Vector3, high: float, lines: Array) -> float:
	var side := way.cross(Vector3.UP).normalized()
	var from := Vector3(q.x, mine.deck(q.x, q.y) + high, q.y)
	var near := INF
	var far := -INF
	for l: PackedVector2Array in lines:
		for i in l.size():
			for k: float in ([0.0, 0.33, 0.67] if i < l.size() - 1 else [0.0]):
				var p := l[i] if k == 0.0 else l[i].lerp(l[i + 1], k)
				var h := mine.rock_at(from + side * p.x + Vector3.DOWN * p.y, way, 4.0)
				if h.is_empty():
					return INF
				var d := from.distance_to((h.at as Vector3) - side * p.x - Vector3.DOWN * p.y)
				near = minf(near, d)
				far = maxf(far, d)
	return far - near


## A stone or a bit of wood that is drawn with many others.
func strew(c: Vector2, size: float, rough := true) -> void:
	var s := RunMineKit.stone(20 + rng.randi() % 6 if rough else rng.randi() % 6, mine.rock)
	var b := Basis.from_euler(Vector3(rng.randf_range(-0.5, 0.5), rng.randf() * TAU, rng.randf_range(-0.5, 0.5)))
	timber.put(s, Transform3D(b * Basis.from_scale(Vector3(size * rng.randf_range(0.8, 1.3), size * rng.randf_range(0.6, 1.0), size)), on(c, size * 0.16)))


# ================================================================ 1. the way in

func _way_in() -> void:
	var up := room("In")
	# what closed it: planks across, burst outwards
	_mouth(up, "in", 0.75, -1.0, 20)
	var y := on(by("in", 0.4)).y
	for e: Array in [[1.1, -0.35, 30.0, 1.2], [1.6, 0.4, -50.0, 0.9], [0.75, 0.55, 80.0, 0.7], [2.1, -0.1, 10.0, 1.1]]:
		var q := by("in", 0.6) + Vector2(e[0], e[1])
		RunMineKit.broken(up, Vector3(e[3], 0.036, 0.225), RunMineKit.at(Vector3(q.x, y + 0.03 + 0.06 * float(e[0]), q.y), Vector3(rng.randf_range(-6, 6), e[2], rng.randf_range(-3, 5))), 40 + int(float(e[2])))
	_outside(Vector3(63.8, y, by("in", 0.0).y), -90.0, 0.55)
	# a bench in the niche, and what lay on it when they went
	var q := Vector2(50.7, -46.75)
	for s: float in [-0.55, 0.55]:
		var n := MeshInstance3D.new()
		n.mesh = RunTimber.log_(0.52, 0.15, 3)
		n.position = on(q + Vector2(s, 0.0), -0.04)
		up.add_child(n)
	var top := on(q).y + 0.50
	for i in 2:
		RunMineKit.board(up, Vector3(1.75, 0.045, 0.23), RunMineKit.at(Vector3(q.x, top, q.y - 0.12 + i * 0.245), Vector3(0, rng.randf_range(-1.5, 1.5), 0)), 51 + i, 0.55)
	mine.solids.add(Vector3(q.x, top - 0.24, q.y), Vector3(1.75, 0.55, 0.5), 0.0, "wood")
	top += 0.024
	bench = Transform3D(Basis(Vector3.UP, 0.75), Vector3(q.x + 0.28, top + 0.024, q.y + 0.06))
	bench_lamp = apart("BenchLamp")
	bench_lamp.transform = bench
	RunLamp.case_(bench_lamp)
	helmet(up, Transform3D(Basis(Vector3.UP, 0.5), Vector3(q.x - 0.52, top, q.y - 0.05)))
	thing(up, "tin_oil", Transform3D(Basis(Vector3.UP, 0.4), Vector3(q.x + 0.62, top, q.y - 0.10)), false)
	thing(up, "cup", Transform3D(Basis(Vector3.UP, 2.0), Vector3(q.x - 0.16, top, q.y - 0.12)), false)
	RunMineKit.tool_(up, "hammer", Transform3D(Basis.from_euler(Vector3(0.05, 0.3, -1.34)), on(q + Vector2(1.02, 0.12), 0.40)))
	var w := wall(q + Vector2(0.62, 0.3), Vector3.FORWARD, 1.5)
	nailed(w[0], w[1], 1.5, 5.0)
	RunMineKit.tool_(up, "pick", Transform3D(Basis.from_euler(Vector3(0.16, 0.0, 2.85)), on(q + Vector2(-1.15, 0.0), 0.76)))
	chalked(q + Vector2(-0.72, 0.3), Vector3.FORWARD, 1.42, RunMineKit.tallies(38, 0.085, 4, 20), 0.009, 0.4)
	# the cart, off its rails and shoved out of the way beside the bench
	var at := Vector2(49.70, -45.52)
	var cart := Node3D.new()
	up.add_child(cart)
	cart.transform = stood(at, deg("in", 9.4) + 9.0, 0.03, true) * Transform3D(Basis(Vector3.RIGHT, 0.075), Vector3.ZERO)
	RunMineKit.cart(mine, cart)
	for i in 14:
		var s := MeshInstance3D.new()
		s.mesh = RunMineKit.stone(rng.randi() % 6, mine.rock)
		s.transform = RunMineKit.at(Vector3(rng.randf_range(-0.42, 0.42), 0.42 + 0.10 * (i / 6), rng.randf_range(-0.22, 0.22)), Vector3(rng.randf() * 60, rng.randf() * 360, 0)).scaled_local(Vector3.ONE * rng.randf_range(0.16, 0.34))
		cart.add_child(s)
	VetKit.weld(cart)
	mine.solids.add(on(at, 0.55), Vector3(1.45, 1.05, 0.80), deg_to_rad(deg("in", 9.4) + 9.0), "wood")
	_droid_in_pieces(up, by("in", 17.4), deg("in", 17.4))
	hung(by("in", 19.2), 0.34, 1.7, 5.5)
	_roots("in", 0.5, 11.0, 30)
	# where they were still cutting when the order came
	var f := by("face", 12.4)
	RunMineKit.tool_(up, "pick", Transform3D(Basis(Vector3.UP, deg_to_rad(deg("face", 12.4))) * Basis(Vector3.BACK, 1.75), on(f, 1.12)) * Transform3D(Basis.IDENTITY, Vector3(0, -0.30, 0)))
	_heap(up, by("face", 12.9, 0.1), Vector2(1.3, 1.4), 0.55, 3, true)
	RunMineKit.tool_(up, "bucket", stood(foot("face", 11.2, 1.0, 0.24), 0.0))
	for i in 9:
		strew(by("face", rng.randf_range(10.4, 13.0), rng.randf_range(-0.4, 0.4)), rng.randf_range(0.10, 0.26), false)


## Boards nailed across a way out, broken towards the open air (side: which way that is along it).
func _mouth(up: Node3D, called: String, s: float, out: float, seed_v: int) -> void:
	var w := way(called, s) * out
	var x := w.cross(Vector3.UP)
	var m := on(by(called, s))
	for e: float in [-1.0, 1.0]:
		var n := MeshInstance3D.new()
		n.mesh = RunTimber.log_(2.4, 0.12, 2)
		n.position = m + x * e * 0.80 + Vector3.DOWN * 0.15
		up.add_child(n)
	var lintel := MeshInstance3D.new()
	lintel.mesh = RunTimber.log_(2.2, 0.12, 12)
	lintel.transform = Transform3D(Basis(Vector3.UP, atan2(-x.z, x.x)) * Basis(Vector3.BACK, PI * 0.5), m + Vector3.UP * 2.06 + x * 1.1)
	up.add_child(lintel)
	for i in 7:
		var h := 0.16 + i * 0.262
		for e: float in [-1.0, 1.0]:
			var long := rng.randf_range(0.30, 0.62) if i < 5 else rng.randf_range(0.55, 0.8)
			var bend := rng.randf_range(0.45, 1.15) if i < 5 else rng.randf_range(0.1, 0.4)
			# (each stub is nailed to its post, and points out into the grey)
			var go := (w * sin(bend) - x * e * cos(bend) + Vector3.UP * rng.randf_range(-0.10, 0.10)).normalized()
			var z := go.cross(Vector3.UP).normalized()
			RunMineKit.broken(up, Vector3(long, 0.036, 0.225), Transform3D(Basis(go, z, go.cross(z)), m + w * 0.12 + x * e * 0.88 + Vector3.UP * h), seed_v + i * 2 + int(e))


## Earth and stones on the floor, round q.
func _heap(up: Node3D, q: Vector2, wide: Vector2, high: float, seed_v: int, solid := false, turn := 0.0) -> void:
	var n := MeshInstance3D.new()
	n.mesh = RunMineKit.heap(wide, high, seed_v, mine.soil)
	n.position = Vector3(q.x, mine.deck(q.x, q.y) - 0.05, q.y)
	n.rotation.y = deg_to_rad(turn)
	up.add_child(n)
	if solid:
		mine.solids.add(Vector3(q.x, mine.deck(q.x, q.y) + high * 0.35, q.y), Vector3(wide.x * 0.6, high * 0.8, wide.y * 0.6), deg_to_rad(turn), "earth")


func _outside(at: Vector3, deg: float, power: float, grey := Color("6f7f97")) -> void:
	mine.open_air.append([at + Vector3.UP * 1.4, 4.2 * power])
	var n := room("Outside")
	n.transform = RunMineKit.at(at, Vector3(0, deg, 0))
	var card := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(22, 12)
	card.mesh = q
	card.position = Vector3(0, 3.0, -7.0)
	card.material_override = CineKit.shader_mat("shader_type spatial; render_mode unshaded, fog_disabled, cull_disabled; uniform vec3 col : source_color; uniform float power; void fragment() { float up = 1.0 - UV.y; float side = abs(UV.x - 0.5) * 2.0; ALBEDO = col * power * mix(0.55, 0.16, smoothstep(0.25, 1.0, up)) * (1.0 - 0.5 * side * side); }", {"col": grey, "power": power})
	card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(card)
	var ground := MeshInstance3D.new()
	ground.mesh = RunMineKit.heap(Vector2(15, 13), 0.7, 8, mine.soil)
	ground.position = Vector3(0, -0.42, -3.0)
	n.add_child(ground)
	var r := RandomNumberGenerator.new()
	r.seed = int(at.x)
	for e: Array in [["trunk_high", -2.7, -3.4], ["trunk_split", 2.7, -4.4], ["trunk_thin", 0.55, -6.3], ["trunk_lean", -3.9, -5.0], ["trunk_snapped", 3.7, -3.0]]:
		var t := TrenchView.trunk(e[0], r)
		t.position = Vector3(e[1], -0.1, e[2])
		n.add_child(t)
	var l := SpotLight3D.new()
	l.light_color = grey.lerp(Color("a9bfe0"), 0.4)
	l.light_energy = 13.0 * power / (1.0 + 0.35 * power)
	l.light_specular = 0.12
	l.spot_range = 17.0
	l.spot_angle = 30.0
	l.spot_attenuation = 0.6
	l.shadow_enabled = true
	l.shadow_bias = 0.05
	l.transform = Transform3D(Basis.from_euler(Vector3(deg_to_rad(-13.0), PI, 0)), Vector3(0.7, 3.0, -3.4))
	n.add_child(l)


## One of them walked into the first charge: it lies round a black hole in the
## floor, under what is left of the rag.
func _droid_in_pieces(up: Node3D, q: Vector2, turn: float) -> void:
	var n := Node3D.new()
	n.name = "Droid"
	up.add_child(n)
	var burn := MeshInstance3D.new()
	burn.mesh = RunMineKit.disc(1.05, 7, func(p: Vector2) -> Vector3: return on(q + p, 0.012))
	burn.material_override = RunMineKit.soot()
	n.add_child(burn)
	var r := RidgeTrenchDroid.made("blade")
	add_child(r)
	var cuts := DroidWreck.cut(r)
	var paints := {}
	for m: MeshInstance3D in r._model.find_children("*", "MeshInstance3D", true, false):
		paints[String(m.name)] = m
	var k := r._sk.global_basis.get_scale().x
	# (where each piece came to lie: metres from the hole, and how it is turned)
	var lie := {"body": [-0.95, 0.10, Vector3(82, 30, 10)], "head": [0.62, 0.36, Vector3(12, 215, 80)], "r_arm": [-0.35, -0.42, Vector3(90, 70, 0)], "r_fore": [-1.55, 0.36, Vector3(88, 150, 0)],
		"l_arm": [0.95, -0.22, Vector3(90, 10, 0)], "l_fore": [0.18, 0.46, Vector3(85, 320, 0)], "r_leg": [-0.50, 0.42, Vector3(90, 110, 0)], "l_leg": [1.30, 0.20, Vector3(90, 200, 0)], "r_shin": [-1.35, -0.38, Vector3(90, 60, 0)], "l_shin": [0.42, -0.45, Vector3(90, 160, 0)]}
	for p: String in cuts:
		if not lie.has(p):
			continue
		var m := MeshInstance3D.new()
		m.mesh = cuts[p].mesh
		for s in cuts[p].from.size():
			var src: MeshInstance3D = paints.get(cuts[p].from[s][0])
			if src != null:
				m.set_surface_override_material(s, src.get_active_material(int(cuts[p].from[s][1])))
		m.material_overlay = RunMineKit.soot_over()
		var e: Array = lie[p]
		var b := Basis.from_euler((e[2] as Vector3) * PI / 180.0).scaled(Vector3.ONE * k)
		var box: AABB = Transform3D(b, Vector3.ZERO) * (cuts[p].box as AABB)
		var at := q + Vector2(e[0], e[1]).rotated(-deg_to_rad(turn))
		m.transform = Transform3D(b, on(at, 0.0) - Vector3(box.get_center().x, box.position.y + 0.02, box.get_center().z))
		n.add_child(m)
	var sword := MeshInstance3D.new()
	sword.mesh = BladeRig.sword()
	sword.transform = RunMineKit.at(on(q + Vector2(0.10, -0.30), 0.02), Vector3(90, 64, 90))
	n.add_child(sword)
	r.queue_free()
	for i in 9:
		strew(q + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.25, 0.9) * Vector2(1.6, 0.6), rng.randf_range(0.06, 0.16))
	for i in 3:
		RunMineKit.broken(n, Vector3(rng.randf_range(0.3, 0.6), 0.034, 0.2), stood(q + Vector2(rng.randf_range(-0.9, 0.9), rng.randf_range(-0.4, 0.4)), rng.randf() * 360, 0.03, true), 60 + i)


## Roots that have grown through the roof of a way, between s0 and s1.
func _roots(called: String, s0: float, s1: float, many: int, longest := 0.75) -> void:
	for i in many:
		var aside := rng.randf_range(-0.6, 0.6)
		var q := by(called, rng.randf_range(s0, s1), aside)
		if mine.space(q) < 0.05:
			continue
		var h := roof(q)
		var long := rng.randf_range(0.25, longest)
		if absf(aside) < 0.35 and h.y - mine.deck(q.x, q.y) - long < 1.45:
			long = 0.25
		timber.put(RunMineKit.root(rng.randi() % 7, snappedf(long, 0.25)), Transform3D(Basis(Vector3.UP, rng.randf() * TAU), h))


# ================================================================ 2. the long gallery

func _gallery() -> void:
	var up := room("Gallery")
	# where four ways meet they ate: a table, a crate and a stool, and all of it left there
	var t := Vector2(12.75, -45.15)
	thing(up, "table_low", stood(t, 26.0))
	thing(up, "crate_old", stood(Vector2(11.55, -45.45), 70.0))
	thing(up, "stool_wood", stood(Vector2(13.45, -44.75), 10.0), false)
	var top := on(t).y + 0.496
	for e: Array in [["cup", -0.2, 0.1, 40.0], ["cup", 0.18, -0.16, 200.0], ["plate", 0.1, 0.16, 0.0], ["thermos", -0.24, -0.18, 70.0], ["tin", 0.28, 0.2, 0.0]]:
		thing(up, e[0], Transform3D(Basis(Vector3.UP, deg_to_rad(e[3])), Vector3(t.x + float(e[1]), top, t.y + float(e[2]))), false)
	helmet(up, stood(Vector2(11.55, -45.45), 126.0, 0.332))
	var r := roof(Vector2(12.35, -44.75))
	RunMineKit.join(self, [RunMineKit.round_bar(r + Vector3.UP * 0.1, r + Vector3.DOWN * 0.22, 0.003, 6)], RunMineKit.iron())
	_lantern(r + Vector3.DOWN * 0.22, 1.9, 6.0, true)
	# tools and timber by the wall, never more than one gets past
	RunMineKit.tool_(up, "crowbar", stood(foot("gallery", 13.0, 1.0, 0.18), 100.0, 0.03) * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO))
	RunMineKit.tool_(up, "bucket", stood(foot("gallery", 26.5, -1.0, 0.22), 0.0))
	thing(up, "toolbox", stood(foot("gallery", 5.6, -1.0, 0.18), deg("gallery", 5.6)), false)
	var w := beside("gallery", 30.0, -1.0, 1.4)
	chalked(by("gallery", 30.0), -(w[1] as Vector3), 1.5, RunMineKit.tallies(64, 0.09, 6, 25), 0.011, 1.0)
	lies_log(up, foot("south", 16.0, 1.0, 0.16), deg("south", 16.0) + 2.0, 2.3, 0.10, 3)
	lies_log(up, foot("north", 15.0, -1.0, 0.16), deg("north", 15.0), 1.9, 0.10, 5)
	thing(up, "barrel_rust", stood(by("cut2", 6.6, 0.0) + Vector2(0.55, 0.0), 0.0), false)
	# the ladder hole: a frame of beams round it, the ladder's head, and light from far below
	_hole(up)
	# a store: what was never carried on
	var c := Vector2(52.5, -26.6)
	thing(up, "crate_long", stood(c + Vector2(0.62, 0.75), 82.0))
	thing(up, "crate_wood", stood(c + Vector2(0.60, 0.80), 70.0, 0.465), false)
	thing(up, "crate_old", stood(c + Vector2(0.72, -1.15), 84.0))
	thing(up, "barrel_rust", stood(c + Vector2(-0.60, -1.55), 0.0))
	helmet(up, stood(c + Vector2(0.70, -1.10), 200.0, 0.32))
	for i in 5:
		lies_log(up, c + Vector2(-0.95 + 0.24 * (i % 3) + 0.12 * (i / 3), 0.95), 86.0, 2.2, 0.11, 1 + i, 0.20 * (i / 3))
	mine.solids.add(on(c + Vector2(-0.72, 0.95), 0.25), Vector3(0.7, 0.5, 2.2), 0.0, "wood")
	thing(up, "boots", stood(foot("east", 21.0, -1.0, 0.20), 30.0), false)
	_roots("east", 12.0, 30.0, 12, 0.5)
	_duckboards(up)
	drips.append_array([on(by("gallery", 9.0, 0.2)), on(by("south", 24.0)), on(by("north", 20.0, 0.1)), on(by("east", 34.0))])


## Planks laid where the floor is soft. Most of them are only that.
func _duckboards(up: Node3D) -> void:
	for e: Array in [["gallery", 22.0], ["gallery", 4.0], ["south", 12.0], ["south", 33.0], ["north", 11.0], ["north", 27.0], ["cut2", 6.0], ["mid", 9.0], ["mid", 20.0], ["east", 7.0], ["east", 40.0], ["link", 8.0]]:
		var p := mine.along(e[0], e[1])
		var x := (p.way as Vector3).cross(Vector3.UP)
		for i in 3:
			RunMineKit.board(up, RunTrap.BOARD, Transform3D(Basis(Vector3.UP, atan2(-p.way.z, p.way.x) + rng.randf_range(-0.03, 0.03)), p.at + x * (i - 1) * (RunTrap.BOARD.z + 0.015) + Vector3.UP * (0.034 + rng.randf_range(0.0, 0.008))), 400 + i, 0.55)


func _hole(up: Node3D) -> void:
	var y := on(HOLE + Vector2(0.0, -0.95)).y
	for s: float in [-1.0, 1.0]:
		RunMineKit.board(up, Vector3(1.75, 0.16, 0.16), RunMineKit.at(Vector3(HOLE.x, y + 0.05, HOLE.y + s * 0.70)), 181 + int(s), 0.5)
		RunMineKit.board(up, Vector3(1.55, 0.16, 0.16), RunMineKit.at(Vector3(HOLE.x + s * 0.70, y + 0.045, HOLE.y), Vector3(0, 90, 0)), 184 + int(s), 0.5)
	RidgeKit.ladder(mine, up, Vector3(HOLE.x, y - 8.2, HOLE.y + 0.47), Vector3.FORWARD, 9.1)
	mine.solids.add(Vector3(HOLE.x, y + 0.3, HOLE.y), Vector3(1.55, 0.9, 1.55), 0.0, "hole", true, false)
	# another level, far down: somebody left a light burning there
	var l := RidgeKit.lantern(mine, self, 2.2, 7.0, true)
	(l.node as Node3D).position = Vector3(HOLE.x - 0.9, -12.95, HOLE.y - 0.3)


# ================================================================ 3. the low water

func _water() -> void:
	var up := room("Water")
	mine.pool = RunPool.in_(mine, "w", WATER)
	mine.pool.drops = []
	for e: Array in [["wet", 6.0, 0.1], ["wet", 14.0, -0.2], ["wet", 23.0, 0.3], ["wet", 27.0, -0.8], ["wet", 34.0, 0.1], ["wet", 41.0, 0.0], ["wet2", 9.0, 0.1], ["wet3", 12.0, 0.0], ["wet3", 21.0, 0.2]]:
		mine.pool.drops.append([_wet(by(e[0], e[1], e[2])), rng.randf_range(0.3, 4.0)])
	# two posts in the pool; the charge hangs on the one you come to
	for e: Array in [[POOL + Vector2(-0.55, 0.35), 2], [POOL + Vector2(1.05, 1.05), 4]]:
		var q: Vector2 = e[0]
		var high := roof(q).y - on(q).y
		timber.put(RunTimber.log_(2.4, 0.13, e[1]), Transform3D(Basis.from_scale(Vector3(1, (high + 0.2) / 2.4, 1)), on(q, -0.08)))
		mine.solids.add(on(q, 0.9), Vector3(0.24, 1.8, 0.24), 0.0, "wood")
		mine.pool.legs.append(Vector3(q.x, WATER, q.y))
	var m := POOL + Vector2(-0.55, 0.35)
	post_out = Vector3(0.45, 0, -1.0).normalized()
	post = Vector3(m.x, on(m).y + 1.02, m.y) + post_out * 0.125
	# what floats and what sticks out
	for e: Array in [["wet", 12.0, 0.2, 20.0, 0.8], ["wet", 26.0, 0.9, 100.0, 1.0], ["wet", 37.5, -0.2, 5.0, 0.7]]:
		var q := by(e[0], e[1], e[2])
		RunMineKit.broken(up, Vector3(e[4], 0.036, 0.21), RunMineKit.at(Vector3(q.x, WATER + 0.004, q.y), Vector3(2, e[3], 1)), 80 + int(float(e[3])))
	var b := POOL + Vector2(-1.75, -0.4)
	RunMineKit.tool_(up, "bucket", RunMineKit.at(Vector3(b.x, WATER - 0.13, b.y), Vector3(24, 40, 9)))
	# a prop that fell across the other way round: one has to squeeze past it
	for e: Array in [["wet2", 13.2, 1.0], ["wet3", 15.4, -1.0]]:
		var q := by(e[0], e[1])
		var x := way(e[0], e[1]).cross(Vector3.UP) * float(e[2])
		var a := on(q + Vector2(x.x, x.z) * 0.78, -0.1)
		var z := on(q - Vector2(x.x, x.z) * 0.10) + Vector3.UP * 1.95
		timber.post(a, z, 0.10)
		var s := on(q + Vector2(x.x, x.z) * 0.62, 0.8)
		mine.solids.add(s, Vector3(0.24, 1.7, 0.46), deg_to_rad(deg(e[0], e[1])), "wood")
	# the board on the wall, and the light by it
	var w := beside("wet", 41.6, 1.0, 1.38)
	var sign_ := RunMineKit.word_board(up, "Halfway", 0.135)
	sign_.transform = Transform3D(Basis(Vector3.UP, atan2((w[1] as Vector3).x, (w[1] as Vector3).z)) * Basis(Vector3.BACK, 0.035), (w[0] as Vector3) + (w[1] as Vector3) * 0.06)
	w = beside("wet", 43.4, -1.0, 1.5)
	nailed(w[0], w[1], 1.7, 5.5)
	drips.append(on(by("fall", 3.0, 0.2)))


func _wet(q: Vector2) -> Vector3:
	return Vector3(q.x, WATER, q.y)


# ================================================================ 4. the fall

const FALLS := 16.4              ## metres along that way: where the roof comes down
const WAKES := 20.6              ## ... and where he wakes up behind it

func _fall() -> void:
	before = apart("Before")
	stones = apart("Stones")
	thing(before, "bucket", stood(foot("fall", 15.0, 1.0, 0.24), 0.0), false)
	lies_log(before, foot("fall", 11.0, -1.0, 0.15), deg("fall", 11.0), 1.6, 0.10, 2)
	# --- and after it
	var turn := deg("fall", FALLS)
	var y := func(q: Vector2) -> float: return mine.deck(q.x, q.y)
	for e: Array in [[0.0, 2.6, 1.9, 2.1, 1], [1.2, 2.2, 1.7, 1.30, 2], [2.1, 1.5, 1.3, 0.45, 3]]:
		var n := MeshInstance3D.new()
		n.mesh = RunMineKit.heap(Vector2(e[1], e[2]), e[3], e[4], mine.soil)
		var q := by("fall", FALLS + float(e[0]))
		n.position = Vector3(q.x, float(y.call(q)) - 0.06, q.y)
		n.rotation.y = deg_to_rad(turn) + float(e[4]) * 0.4
		stones.add_child(n)
	var r := RandomNumberGenerator.new()
	r.seed = 12
	for i in 50:
		var k := pow(r.randf(), 0.8)
		var s := lerpf(0.70, 0.14, pow(k, 0.6)) * r.randf_range(0.8, 1.2)
		var q := by("fall", FALLS + 0.3 + k * 2.4, r.randf_range(-0.6, 0.6))
		var high := maxf(0.0, lerpf(1.7, 0.0, k * 1.15) + r.randf_range(-0.35, 0.15))
		var n := MeshInstance3D.new()
		n.mesh = RunMineKit.stone(r.randi() % 6, mine.rock)
		n.transform = Transform3D(Basis.from_euler(Vector3(r.randf() * TAU, r.randf() * TAU, 0)).scaled(Vector3(s, s * 0.8, s)), Vector3(q.x, float(y.call(q)) + high + s * 0.12, q.y))
		stones.add_child(n)
	# the timber that was in it sticks out
	for e: Array in [[1.1, -0.42, 0.4, Vector3(24, 12, 48), 1.7], [0.9, 0.40, 0.1, Vector3(-30, -20, 52), 1.5], [1.7, 0.05, -0.15, Vector3(12, 40, 70), 1.4]]:
		var n := MeshInstance3D.new()
		n.mesh = RunTimber.log_(e[4], 0.09, 2)
		var q := by("fall", FALLS + float(e[0]), e[1])
		n.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(turn + 180.0)) * Basis.from_euler((e[3] as Vector3) * PI / 180.0), Vector3(q.x, float(y.call(q)) + float(e[2]), q.y))
		stones.add_child(n)
	for i in 8:
		var q := by("fall", FALLS + r.randf_range(1.4, 4.0), r.randf_range(-0.45, 0.45))
		RunMineKit.broken(stones, Vector3(r.randf_range(0.5, 1.1), 0.036, 0.19), RunMineKit.at(on(q, 0.05 + r.randf() * 0.15), Vector3(r.randf_range(-20, 20), r.randf() * 360, r.randf_range(-14, 14))), 90 + i)
	VetKit.weld(stones)
	floor_lamp = standing(on(foot("fall", WAKES + 0.12, -1.0, 0.20)), 2.3, 6.5)
	fallen(false)
	behind_it = Node3D.new()
	add_child(behind_it)
	behind_it.position = on(by("fall", FALLS - 2.0), 1.4)


## The roof has come down (or not yet).
func fallen(yes: bool) -> void:
	stones.visible = yes
	before.visible = not yes
	mine.solids.drop("rubble")
	if yes:
		for k: float in [0.0, 1.0]:
			var q := by("fall", FALLS + k)
			mine.solids.add(Vector3(q.x, mine.deck(q.x, q.y) + 1.2, q.y), Vector3(1.4, 2.6, 2.2), deg_to_rad(deg("fall", FALLS + k)), "rubble")


## The dust it drives before it, along that way.
func dust_wall(at: Vector3, along: Vector3) -> void:
	for e: Array in [[30, 1.5, 3.4, 5.5], [22, 0.7, 1.4, 7.0]]:
		var p := CPUParticles3D.new()
		var q := QuadMesh.new()
		q.size = Vector2.ONE * float(e[1])
		p.mesh = q
		p.material_override = BattleFx.paint("smoke_a", Color(0.23, 0.21, 0.185, 0.55), false)
		p.amount = e[0]
		p.lifetime = float(e[3])
		p.one_shot = true
		p.explosiveness = 0.9
		p.direction = along + Vector3.UP * 0.05
		p.spread = 11.0
		p.initial_velocity_min = float(e[2]) * 0.6
		p.initial_velocity_max = float(e[2]) * 2.0
		p.damping_min = 1.6
		p.damping_max = 2.6
		p.gravity = Vector3(0, -0.12, 0)
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		p.emission_sphere_radius = 0.45
		p.angle_max = 360.0
		p.scale_amount_min = 0.7
		p.scale_amount_max = 1.5
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 0))
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.06, Color.WHITE)
		g.add_point(0.4, Color(1, 1, 1, 0.7))
		p.color_ramp = g
		p.position = at + Vector3.UP * 0.9
		mine.add_child(p)
		p.emitting = true
		p.finished.connect(p.queue_free)


# ================================================================ 5. the dark

func _dark() -> void:
	var up := room("Dark")
	# where they slept
	var c := Vector2(-55.75, -8.2)
	for i in 3:
		RunMineKit.board(up, Vector3(1.85, 0.030, 0.20), stood(c + Vector2(0.35 + (i - 1) * 0.215, 0.05), 90.0 + i, 0.36), 151 + i, 0.6)
	for s: float in [-0.62, 0.62]:
		var n := MeshInstance3D.new()
		n.mesh = RunTimber.log_(0.66, 0.085, 3)
		n.transform = Transform3D(Basis(Vector3.BACK, -PI * 0.5), on(c + Vector2(0.02, 0.05 + s), 0.26))
		up.add_child(n)
	mine.solids.add(on(c + Vector2(0.35, 0.05), 0.2), Vector3(0.66, 0.42, 1.85), 0.0, "wood")
	thing(up, "crate_wood", stood(c + Vector2(0.45, 1.25), 2.0))
	thing(up, "boots", stood(c + Vector2(-0.15, 1.2), 170.0), false)
	chalked(c + Vector2(0.2, -0.2), Vector3.RIGHT, 1.45, RunMineKit.tallies(112, 0.085, 9, 25), 0.009, 0.6)
	helmet(up, stood(foot("dwest", 26.5, -1.0, 0.2), 130.0))
	# broken props and stones on the loops
	for e: Array in [["dwest", 9.0, 1.0, 1.8, 2], ["deast", 20.0, -1.0, 1.6, 5], ["deast2", 23.0, 1.0, 1.9, 1], ["dloop", 13.0, -1.0, 1.7, 3], ["dloop", 33.0, 1.0, 1.8, 4]]:
		lies_log(up, foot(e[0], e[1], e[2], 0.14), deg(e[0], e[1]) + rng.randf_range(-6, 6), e[3], 0.09, e[4])
	for e: Array in [["dcross", 6.0, 1.0], ["deast3", 14.0, -1.0], ["dcut2", 9.0, 1.0], ["dloop2", 11.0, -1.0], ["dark2", 7.0, 1.0]]:
		# a prop that gives way: it leans across one's path
		var q := by(e[0], e[1])
		var x := way(e[0], e[1]).cross(Vector3.UP) * float(e[2])
		timber.post(on(q + Vector2(x.x, x.z) * 0.62, -0.1), on(q - Vector2(x.x, x.z) * 0.30) + Vector3.UP * 1.9, 0.085)
	thing(up, "barrel_rust", stood(by("stub4", 5.6), 0.0))
	thing(up, "crate_long", stood(by("stub5", 7.4), deg("stub5", 7.4)))
	RunMineKit.tool_(up, "bucket", stood(foot("deast2", 12.0, 1.0, 0.22), 0.0))
	RunMineKit.tool_(up, "hammer", Transform3D(Basis(Vector3.UP, deg_to_rad(deg("dcut", 5.0) + 90.0)) * Basis(Vector3.RIGHT, -0.20), on(foot("dcut", 5.0, 1.0, 0.22), 0.73)))
	# two dead ends: a face with its pick still in it, and one that came down
	RunMineKit.tool_(up, "pick", Transform3D(Basis(Vector3.UP, deg_to_rad(deg("stub6", 6.6))) * Basis(Vector3.BACK, 1.8), on(by("stub6", 6.5), 1.05)) * Transform3D(Basis.IDENTITY, Vector3(0, -0.30, 0)))
	_heap(up, by("stub6", 6.9), Vector2(1.2, 1.3), 0.4, 4)
	_heap(up, by("stub3", 6.0), Vector2(1.7, 1.6), 1.5, 5, true)
	for i in 16:
		strew(by("stub3", rng.randf_range(4.2, 6.6), rng.randf_range(-0.5, 0.5)), rng.randf_range(0.14, 0.42), false)
	# the crawl: planks and stones hang down into it
	for i in 6:
		var q := by("crawl1", 2.4 + i * 0.7, rng.randf_range(-0.25, 0.25))
		RunMineKit.broken(up, Vector3(rng.randf_range(0.5, 0.9), 0.034, 0.18), Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.BACK, rng.randf_range(-0.1, 0.1)), roof(q) + Vector3.UP * 0.01), 200 + i)
	for i in 8:
		strew(by("crawl1", rng.randf_range(1.8, 6.2), rng.randf_range(0.35, 0.55) * (1.0 if i % 2 else -1.0)), rng.randf_range(0.10, 0.28), false)
	# the place where the spade leans, with a light by it
	c = Vector2(-39.2, 7.7)
	var w := wall(c + Vector2(0, 0.25), Vector3.RIGHT, 0.62)
	spade_at = (w[0] as Vector3) + Vector3(-0.12, 0.0, 0)
	spade = RunMineKit.tool_(apart("Spade"), "spade", Transform3D(Basis(Vector3.BACK, -0.15) * Basis(Vector3.UP, -PI * 0.5), Vector3((w[0] as Vector3).x - 0.20, on(Vector2((w[0] as Vector3).x - 0.28, c.y + 0.25)).y + 0.50, c.y + 0.25)))
	standing(on(c + Vector2(0.95, 0.95)), 2.6, 6.0)
	thing(up, "crate_old", stood(c + Vector2(-1.05, 0.85), 12.0))
	RunMineKit.tool_(up, "crowbar", stood(c + Vector2(-1.05, 0.80), 30.0, 0.352) * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO))
	thing(up, "tin", stood(c + Vector2(-0.90, 1.0), 0.0, 0.332), false)
	# a wider place further on: what is left of a stove and its pipe
	c = Vector2(-24.4, 7.8)
	thing(up, "crate_old", stood(c + Vector2(0.55, -0.85), 80.0))
	thing(up, "jerrycan", stood(c + Vector2(0.95, -0.2), 20.0), false)
	helmet(up, stood(c + Vector2(0.55, -0.80), 250.0, 0.332))
	# (what is left burning where the ways cross: whoever goes by there shows against it)
	var mouth := mine.on_main(148.2).at as Vector3
	hung(Vector2(mouth.x, mouth.z), 0.34, 3.6, 7.5)
	drips.append_array([on(by("dark", 9.0, 0.2)), on(by("deast", 12.0)), on(by("dwest", 20.0)), on(by("deast2", 30.0, 0.1)), on(by("dark2", 14.0)), on(by("dloop", 24.0, 0.1))])


# ================================================================ the pump line

const PIPES := [[1.0, 0.235, 0.44], [1.0, 0.13, 0.98], [-1.0, 0.26, 0.47], [-1.0, 0.075, 1.26]]      # [side, half as thick, how high]
const BREAKS := [21.6, 27.6]     # metres along it: what came down between them buried the pipes
const MOUTHS := [14.6, 32.0]     # ... and where the way round the crawl leaves it: on that side they were taken out

## Fat round pipes along both walls: they pumped the low water out through here.
func _pipes() -> void:
	var up := room("Pipes")
	var long := RunTimber._long(mine.lines_.pipes.pts)
	for e: Array in PIPES:
		var there := [[2.6, BREAKS[0]], [BREAKS[1], long + 0.2]]
		if float(e[0]) < 0.0:
			there = [[2.6, MOUTHS[0] - 0.75], [MOUTHS[0] + 0.75, BREAKS[0]], [BREAKS[1], MOUTHS[1] - 0.75], [MOUTHS[1] + 0.75, long + 0.2]]
		for part: Array in there:
			_pipe(up, float(e[0]), float(e[1]), float(e[2]), float(part[0]), float(part[1]))
	# valves on the way: the water stood behind each
	for e: Array in [[9.2, 1.0, 0.235, 0.44], [33.4, -1.0, 0.26, 0.47]]:
		var x := way("pipes", e[0]).cross(Vector3.UP) * float(e[1])
		var q := by("pipes", e[0], float(e[1]) * _pipe_off(float(e[2])))
		RunMineKit.valve(up, Vector3(q.x, mine.deck(q.x, q.y) + float(e[3]), q.y), way("pipes", e[0]), -x, float(e[2]))
	for i in 22:
		strew(by("pipes", rng.randf_range(BREAKS[0] - 0.6, BREAKS[1] + 0.5), rng.randf_range(0.4, 0.75) * (1.0 if i % 2 else -1.0)), rng.randf_range(0.16, 0.45), false)
	for i in 5:
		var q := by("pipes", 23.0 + i * 0.75, rng.randf_range(-0.25, 0.25))
		RunMineKit.broken(up, Vector3(rng.randf_range(0.5, 0.9), 0.034, 0.18), Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.BACK, rng.randf_range(-0.1, 0.1)), roof(q) + Vector3.UP * 0.01), 210 + i)
	# the ends that broke off drip
	drips.append_array([on(by("pipes", BREAKS[0] - 0.4, 0.55)), on(by("pipes", 12.0, -0.3)), on(by("round", 16.0))])


## So far from the middle of the tunnel a pipe that thick lies.
static func _pipe_off(r: float) -> float:
	return 1.045 - r


func _pipe(up: Node3D, side: float, r: float, high: float, s0: float, s1: float) -> void:
	var s := s0
	while s < s1 - 0.3:
		# (in lengths, so that each stays in its piece of the mine)
		var to := minf(s + 5.0, s1)
		var pts := []
		var n := maxi(3, int((to - s) / 0.5))
		for i in n + 1:
			var at := lerpf(s, to, float(i) / n)
			var q := by("pipes", at, side * _pipe_off(r))
			pts.append(Vector3(q.x, mine.deck(q.x, q.y) + high + 0.012 * sin(at * 0.9 + r * 20.0), q.y))
		var parts := [[RunMineKit.tube(pts, r, 26 if r > 0.2 else 16), Transform3D.IDENTITY]]
		if r > 0.1:
			for i: int in [0, n / 2] if to < s1 else [0, n / 2, n]:
				parts.append_array(RunMineKit.flange(pts[i], ((pts[mini(i + 1, n)] as Vector3) - (pts[mini(i, n - 1)] as Vector3)).normalized(), r))
		for way_in: float in MOUTHS:
			for i: int in [0, n]:
				if side < 0.0 and absf((s if i == 0 else to) - way_in) < 0.8:
					parts.append_array(RunMineKit.lid(pts[i], ((pts[i] as Vector3) - (pts[1 if i == 0 else n - 1] as Vector3)).normalized(), r))
		# what it hangs on
		var m := n / 4 + 1
		var into := way("pipes", lerpf(s, to, float(m) / n)).cross(Vector3.UP) * side
		parts.append(RunMineKit.strut((pts[m] as Vector3) + Vector3.DOWN * (r + 0.02) - into * (r + 0.03), (pts[m] as Vector3) + Vector3.DOWN * (r + 0.02) + into * 0.5, 0.05, 0.02, Vector3.UP))
		parts.append(RunMineKit.strut((pts[m] as Vector3) + Vector3.DOWN * (r + 0.02) - into * (r + 0.02), (pts[m] as Vector3) + Vector3.UP * r * 0.6 - into * (r + 0.02), 0.05, 0.014, into))
		RunMineKit.join(up, parts, RunMineKit.iron())
		if r > 0.2:
			var a: Vector3 = pts[0]
			var b: Vector3 = pts[n]
			mine.solids.add((a + b) * 0.5 + Vector3.DOWN * 0.1, Vector3(a.distance_to(b), 1.0, r * 2.0), atan2(-(b - a).z, (b - a).x), "iron")
		s = to


# ================================================================ 6. the old lift

func _lift() -> void:
	var up := room("Lift")
	var y := on(LIFT).y
	var frame := Node3D.new()
	up.add_child(frame)
	frame.position = Vector3(LIFT.x, y, LIFT.y)
	RunMineKit.headframe(mine, frame, Vector2(1.42, 1.52), 6.3)
	var cage := RunMineKit.cage(mine, frame)
	cage.transform = RunMineKit.at(Vector3(0.02, 0.10, 0.0), Vector3(2.0, -90.0, 3.4))
	# the wheel up there, and the rope: from the drum over it to the cage
	var hub := Vector3(0.0, 4.62, 0.0)
	var way := Vector3(-2.6, 0, -3.9).normalized()
	var parts := []
	for e: Array in RunMineKit.wheel(0.46, 6):
		parts.append([e[0], Transform3D(Basis(Vector3.UP, atan2(-way.z, way.x)), hub) * (e[1] as Transform3D)])
	var side := way.cross(Vector3.UP)
	parts.append(RunMineKit.round_bar(hub - side * 0.40, hub + side * 0.40, 0.035, 14))
	for s: float in [-1.0, 1.0]:
		parts.append(RunMineKit.strut(hub + side * s * 0.22 + Vector3.DOWN * 0.10, hub + side * s * 0.22 + Vector3.UP * 0.95, 0.09, 0.02, side))
	RunMineKit.join(frame, parts, RunMineKit.iron())
	for s: float in [-1.0, 1.0]:
		var a := hub + side * s * 0.22 + Vector3.UP * 0.92
		RunMineKit.board(frame, Vector3(3.9, 0.20, 0.15), Transform3D(Basis(way, Vector3.UP, way.cross(Vector3.UP)), a), 161, 0.35)
	VetKit.weld(frame)
	for x: float in [-1.42, 1.42]:
		for z: float in [-1.52, 1.52]:
			mine.solids.add(Vector3(LIFT.x + x, y + 1.6, LIFT.y + z), Vector3(0.22, 3.2, 0.22), 0.0, "wood")
	for z: float in [-0.98, 0.98]:
		mine.solids.add(Vector3(LIFT.x, y + 0.75, LIFT.y + z), Vector3(1.6, 1.5, 0.10), 0.0, "iron")
	mine.solids.add(Vector3(LIFT.x + 0.80, y + 0.75, LIFT.y), Vector3(0.08, 1.5, 1.9), 0.0, "iron")
	# the winding engine in the corner
	var w := Vector2(LIFT.x - 2.6, LIFT.y - 3.9)
	var deg := rad_to_deg(atan2(way.z, -way.x))
	var winch := Node3D.new()
	up.add_child(winch)
	winch.transform = stood(w, deg)
	RunMineKit.winch(mine, winch)
	VetKit.weld(winch)
	mine.solids.add(on(w, 0.8), Vector3(1.5, 1.7, 2.1), deg_to_rad(deg), "iron")
	var at := Vector3(LIFT.x, y, LIFT.y)
	var drum := winch.transform * Vector3(0.10, 1.12 + 0.27, 0.12)
	var ring := frame.transform * cage.transform * Vector3(0, RunMineKit.CAGE.y + 0.47, 0)
	var rim := []
	for i in 9:
		var a := lerpf(0.10, PI - 0.55, i / 8.0)
		rim.append(at + hub + (-way) * cos(a) * 0.455 + Vector3.UP * sin(a) * 0.455)
	mine.cable([ring, (ring + (rim[0] as Vector3)) * 0.5 + Vector3(0.02, 0, 0.03)] + rim + [((rim[8] as Vector3) + drum) * 0.5 + Vector3.DOWN * 0.10, drum], 0.014, RunMineKit.rope(), up, 0.10)
	# rope that ran off when it came down
	var loops := []
	for i in 40:
		var a := i * 0.52
		var r := 0.34 + 0.12 * sin(i * 0.31)
		loops.append(on(w + Vector2(1.25, 1.35) + Vector2(cos(a), sin(a) * 0.8) * r, 0.018 + 0.0035 * i * 0.5))
	mine.cable(loops, 0.014, RunMineKit.rope(), up, 0.05)
	# light: a little grey down the shaft, two lanterns
	var l := SpotLight3D.new()
	l.light_color = Color("8fa6c8")
	l.light_energy = 3.2
	l.spot_range = 13.0
	l.spot_angle = 24.0
	l.spot_attenuation = 0.5
	l.shadow_enabled = true
	l.shadow_bias = 0.05
	l.transform = Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(LIFT.x + 0.3, y + 9.5, LIFT.y - 0.4))
	add_child(l)
	var a := Vector3(LIFT.x - 1.42 - 0.095, y + 1.85, LIFT.y + 1.52)
	nailed(a, Vector3.LEFT, 2.9, 8.0)
	# timber stacked by the wall
	for i in 11:
		var row := 0 if i < 5 else 1 if i < 9 else 2
		var in_row := i if i < 5 else i - 5 if i < 9 else i - 9
		lies_log(up, Vector2(19.5, 19.2 - 0.55 + 0.25 * in_row + 0.12 * row), rng.randf_range(-1.5, 1.5) - 12.0, 2.3, 0.12, 1 + i % 5, 0.215 * row)
	mine.solids.add(on(Vector2(19.5, 19.2), 0.35), Vector3(2.4, 0.72, 1.35), deg_to_rad(-12.0), "wood")
	_new_way(up)
	_crates(up)
	drips.append_array([on(LIFT + Vector2(-0.6, 1.9)), on(Vector2(26.5, 12.2)), on(Vector2(19.2, 13.0))])


## The droids' own tunnel: what they cut out of it lies before its mouth, and
## where it goes on nobody gets through.
func _new_way(up: Node3D) -> void:
	_heap(up, Vector2(27.6, 12.6), Vector2(1.9, 1.5), 0.62, 5, true, 20.0)
	_heap(up, Vector2(27.5, 16.3), Vector2(1.7, 1.5), 0.55, 6, true, 80.0)
	_heap(up, Vector2(26.6, 13.6), Vector2(1.2, 1.0), 0.20, 7)
	for i in 24:
		var e: Vector2 = [Vector2(27.4, 12.8), Vector2(27.3, 16.0), Vector2(26.6, 13.7), Vector2(28.8, 14.4)][i % 4]
		strew(e + Vector2(rng.randf_range(-0.8, 0.8), rng.randf_range(-0.6, 0.6)), rng.randf_range(0.08, 0.28), i % 3 > 0)
	for e: Array in [["bore1", 9.0, 0.32], ["bore2", 12.0, 0.3], ["bore3", 14.0, 0.34], ["bore4", 13.0, 0.3], ["bore4", 22.0, 0.25]]:
		var s := 1.0 if int(e[1]) % 2 else -1.0
		_heap(up, foot(e[0], e[1], s, 0.35), Vector2(0.9, 1.5), e[2], 8 + int(e[1]) % 3, false, deg(e[0], e[1]))
	_roots("bore1", 1.0, 5.0, 10, 0.5)
	_roots("bore3", 8.0, 16.0, 10, 0.5)


func _crates(up: Node3D) -> void:
	var many := [[26.7, 18.0, 6.0, 0], [26.9, 18.85, -4.0, 0], [26.7, 19.6, 3.0, 1], [24.9, 19.55, 80.0, 0], [25.9, 11.6, 10.0, 0], [24.0, 11.4, -5.0, 1]]
	var i := 0
	for e: Array in many:
		i += 1
		var n := Node3D.new()
		up.add_child(n)
		var q := Vector2(e[0], e[1])
		n.transform = stood(q, e[2])
		RunMineKit.crate(mine, n, i, e[3])
		VetKit.weld(n)
		mine.solids.add(on(q, 0.25), RunMineKit.CRATE, deg_to_rad(e[2]), "wood")
	for e: Array in [[25.6, 18.5, 1.3, 0.9], [25.4, 17.6, 1.0, 1.1], [26.2, 12.4, 1.2, 0.8], [24.4, 12.2, 0.9, 0.8]]:
		i += 1
		RunMineKit.straw(up, Vector2(e[2], e[3]), 0.07, 420, 90 + i).position = on(Vector2(e[0], e[1]), 0.0)
	RunMineKit.lid_(up).transform = stood(Vector2(25.5, 20.1), 12.0, 0.03)
	RunMineKit.lid_(up).transform = stood(Vector2(25.2, 12.7), -24.0, 0.03)
	RunMineKit.lid_(up).transform = stood(Vector2(23.0, 12.3), 40.0, 0.03)
	crates = on(Vector2(25.8, 18.3), 0.4)
	standing(on(Vector2(27.4, 20.2)), 1.7, 6.0)


# ================================================================ 7. the way up

func _way_up() -> void:
	var up := room("Up")
	# (without a lamp one sees what lies across the way there by this one)
	var by_wire := mine.on_main(255.9)
	var w := wall(Vector2(by_wire.at.x, by_wire.at.z), (by_wire.way as Vector3).cross(Vector3.DOWN), 1.25)
	nailed(w[0], w[1], 1.4, 6.0)
	w = beside("up", 27.0, 1.0, 1.5)
	nailed(w[0], w[1], 1.5, 5.0).weak = 0.7
	RunMineKit.tool_(up, "bucket", stood(foot("up", 33.0, 1.0, 0.22), 0.0, 0.0, true))
	lies_log(up, foot("up", 41.0, -1.0, 0.15), deg("up", 41.0) + 3.0, 1.9, 0.10, 3)
	lies_log(up, foot("up", 60.0, 1.0, 0.15), deg("up", 60.0) - 2.0, 1.8, 0.10, 4)
	thing(up, "toolbox", stood(foot("up", 53.0, -1.0, 0.18), deg("up", 53.0), 0.0, true), false)
	var c := beside("up", 58.0, 1.0, 1.4)
	chalked(by("up", 58.0), -(c[1] as Vector3), 1.5, RunMineKit.tallies(17, 0.10, 11, 25), 0.011, 1.2)
	helmet(up, stood(foot("up", 72.0, 1.0, 0.2), 160.0, 0.0, true))
	_roots("up", 64.0, 87.0, 46)
	_roots("up", 44.0, 54.0, 8, 0.5)
	# old workings beside it
	var q := Vector2(15.3, 47.2)
	thing(up, "crate_long", stood(q + Vector2(0.95, 0.45), 84.0))
	thing(up, "crate_old", stood(q + Vector2(0.2, 0.75), 4.0))
	thing(up, "barrel_rust", stood(q + Vector2(-0.2, -0.95), 0.0))
	RunMineKit.tool_(up, "pick", Transform3D(Basis.from_euler(Vector3(0.18, 0.4, 2.95)), on(q + Vector2(0.55, -0.92), 0.74)))
	lies_log(up, foot("low1", 34.0, 1.0, 0.14), deg("low1", 34.0), 1.8, 0.09, 2)
	lies_log(up, foot("low2", 22.0, -1.0, 0.14), deg("low2", 22.0), 1.7, 0.09, 5)
	_heap(up, by("stub8", 6.2), Vector2(1.7, 1.6), 1.4, 11, true)
	for i in 12:
		strew(by("stub8", rng.randf_range(4.6, 6.6), rng.randf_range(-0.5, 0.5)), rng.randf_range(0.14, 0.40), false)
	RunMineKit.tool_(up, "pick", Transform3D(Basis(Vector3.UP, deg_to_rad(deg("stub9", 7.9))) * Basis(Vector3.BACK, 1.8), on(by("stub9", 8.0), 1.05)) * Transform3D(Basis.IDENTITY, Vector3(0, -0.30, 0)))
	# the way out: a frame with nothing nailed across it any more
	_mouth(up, "up", 87.2, 1.0, 170)
	_outside(Vector3(-63.8, on(by("up", 87.5)).y, by("up", 88.2).y), 90.0, 2.0, Color("8e99a6"))
	var e := beside("up", 81.5, 1.0, 1.05)
	var x := way("up", 81.5).cross(Vector3.UP)
	var a := on(by("up", 81.5, 0.62), -0.1)
	timber.post(a, on(by("up", 81.5, 0.66)) + Vector3.UP * 2.0, 0.10)
	exit_out = (-x - way("up", 81.5) * 0.35).normalized()
	exit_post = Vector3(a.x, a.y + 1.15, a.z) + exit_out * 0.10
	drips.append_array([on(by("up", 8.0, 0.2)), on(by("up", 36.0)), on(by("low1", 20.0)), on(by("low2", 12.0))])


# ================================================================ what shuts the ways nobody gets down

func _shut() -> void:
	var up := room("Shut")
	for s: Dictionary in mine.shut:
		var at: Vector2 = s.at
		var into: Vector2 = s.into
		var w := Vector3(into.x, 0, into.y)
		var x := w.cross(Vector3.UP)
		var turn := atan2(-x.z, x.x)
		var wide: float = s.wide
		match String(s.kind):
			"boards":
				for i in 5:
					var h: float = [0.35, 0.72, 1.06, 1.36, 0.95][i]
					var roll: float = [4.0, -7.0, 5.0, -3.0, 38.0][i]
					RunMineKit.board(up, Vector3(wide + 0.25, 0.03, 0.19), Transform3D(Basis(Vector3.UP, turn) * Basis(Vector3.BACK, deg_to_rad(roll)) * Basis(Vector3.RIGHT, PI * 0.5), on(at) + Vector3.UP * h - w * (0.03 * (i % 3))), 220 + i, 0.5)
				for e: float in [-1.0, 1.0]:
					var q := at + Vector2(x.x, x.z) * e * (wide * 0.5 - 0.08) + into * 0.10
					timber.post(on(q, -0.05), on(q) + Vector3.UP * 1.95, 0.085)
			"fall", "earth":
				_heap(up, at + into * 0.7, Vector2(wide + 0.9, 2.2), 1.15, 13, false, rad_to_deg(turn))
				_heap(up, at + into * 1.5, Vector2(wide + 0.9, 1.9), 1.0, 14, false, rad_to_deg(turn))
				for i in (26 if s.kind == "fall" else 10):
					var q := at + into * rng.randf_range(0.0, 2.4) + Vector2(x.x, x.z) * rng.randf_range(-0.55, 0.55)
					var n := RunMineKit.stone(rng.randi() % 6, mine.rock if s.kind == "fall" else mine.soil)
					var big := rng.randf_range(0.16, 0.46)
					var h := maxf(0.0, 1.0 - absf((q - at).dot(into) - 1.0) * 0.9) * rng.randf_range(0.55, 1.0)
					timber.put(n, Transform3D(Basis.from_euler(Vector3(rng.randf() * TAU, rng.randf() * TAU, 0)).scaled(Vector3(big, big * 0.8, big)), on(q, h)))
				if s.kind == "fall":
					for i in 2:
						var q := at + into * (0.6 + i * 0.8) + Vector2(x.x, x.z) * (0.4 - 0.75 * i)
						timber.post(on(q, 0.1), on(q) + Vector3(x.x * (i - 0.5), 1.45, x.z * (i - 0.5)) + w * 0.4, 0.085)
			"water":
				pass
		var m := at + into * (0.6 if s.kind != "boards" else 0.0)
		mine.solids.add(Vector3(m.x, mine.deck(m.x, m.y) + 0.6, m.y), Vector3(wide + 0.8, 1.2 if s.kind != "boards" else 1.6, 1.0 if s.kind != "boards" else 0.2), turn, "shut", true, false)
	# somebody left a light down some of them
	for e: Array in [["far1", 26.5, 2.0], ["far2", 21.0, 1.7], ["far3", 31.0, 2.0], ["far5", 18.0, 1.6]]:
		far_lamps[e[0]] = hung(by(e[0], e[1]), 0.2, e[2], 6.5)
	far_lamps.far2.weak = 2.0


# ================================================================ painted on the posts, and in chalk

## The engineers' numbers: they go up along the right way. And their arrows,
## for as far as nobody has wiped them off.
func _painted() -> void:
	var up := room("Painted")
	var long := RunTimber._long(mine.main)
	var last := 0
	for f: Dictionary in timber.frames:
		var n := 1 + int(float(f.gone) / long * (NUMBERS - 1))
		if n == last:
			continue
		last = n
		var side := n % 2
		var a: Vector3 = f.posts[side][0]
		var b: Vector3 = f.posts[side][1]
		# (turned a little to the middle of the way)
		var x := (f.way as Vector3).cross(Vector3.UP) * (0.75 if side == 0 else -0.75)
		for back: float in [-1.0, 1.0]:
			var out := ((f.way as Vector3) * back + x).normalized()
			_number(up, n, a.lerp(b, clampf(1.42 / a.distance_to(b), 0.0, 0.86)), out)
	# on the pump line they stand on the pipe
	for s: float in [4.4, 9.9, 16.6, 20.0, 29.2, 34.4]:
		var p := by("pipes", s)
		var n := 1 + int(mine.gone_by(Vector3(p.x, mine.deck(p.x, p.y), p.y)) / long * (NUMBERS - 1))
		var side := 1.0 if n % 2 else -1.0
		var r: float = PIPES[0 if side > 0.0 else 2][1]
		var high: float = PIPES[0 if side > 0.0 else 2][2]
		var q := by("pipes", s, side * _pipe_off(r))
		var m := Vector3(q.x, mine.deck(q.x, q.y) + high, q.y)
		var x := way("pipes", s).cross(Vector3.UP) * -side
		var along := Vector3.UP.cross(x)
		RunMineKit.marks(up, RunMineKit.letters(str(n), 0.19), 0.026, RunMineKit.brush(RunMineKit.PALE, 0.22), func(v: Vector2) -> Array:
			var a := deg_to_rad(38.0) - v.y / r
			var o := x * cos(a) + Vector3.UP * sin(a)
			return [m + along * v.x + o * (r + 0.004), o])
	for s: float in TURNS:
		for off: float in [-1.5, 1.6]:
			_arrow(up, s + off, s + off > WIPED)


## A number on the flat an axe has cut into a post there, looking that way.
func _number(up: Node3D, n: int, at: Vector3, out: Vector3) -> void:
	var m := RunMineKit.board(up, Vector3(0.23, 0.022, 0.150), RunMineKit.flat(at + out * (RunTimber.POSTS - 0.004), out, 90.0), 230 + n % 4, 0.02)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var side := Vector3.UP.cross(out).normalized()
	RunMineKit.marks(up, RunMineKit.letters(str(n), 0.115), 0.017, RunMineKit.brush(RunMineKit.PALE, 0.18), func(v: Vector2) -> Array:
		return [at + side * v.x + Vector3.DOWN * v.y + out * (RunTimber.POSTS + 0.013), out])


## How far it is from there to the nearest frame.
func _to_frame(p: Vector3) -> float:
	var least := INF
	for e: Array in timber.caps:
		least = minf(least, Vector2(e[0].x - p.x, e[0].z - p.z).length())
	return least


## An arrow on the wall, pointing on along the right way. wiped: what the
## droids left of it.
func _arrow(up: Node3D, s: float, wiped: bool) -> void:
	# (on bare, even rock between two frames, on either side)
	var box := [PackedVector2Array([Vector2(-0.33, -0.14), Vector2(0.33, -0.14), Vector2(0.33, 0.12), Vector2(-0.33, 0.12), Vector2(-0.33, -0.14)])]
	var best := 0.30
	var side := 1.0 if rng.randf() < 0.5 else -1.0
	var found := {}
	for off: float in [0.0, 0.4, -0.4, 0.8, -0.8]:
		var p := mine.on_main(s + off)
		if _to_frame(p.at) < 0.42:
			continue
		for to: float in [side, -side]:
			var at := Vector2(p.at.x, p.at.z)
			var over := (p.way as Vector3).cross(Vector3.UP) * to
			if (wall(at, over, 1.35)[0] as Vector3).distance_to(p.at + Vector3.UP * 1.35) > 1.15:
				continue
			var rough := _uneven(at, over, 1.38, box) + absf(off) * 0.03
			if rough < best:
				best = rough
				found = {"q": at, "x": over, "way": p.way}
	if found.is_empty():
		return
	var q: Vector2 = found.q
	var x: Vector3 = found.x
	var k := 1.0 if x.cross(Vector3.UP).dot(found.way) > 0.0 else -1.0
	var lines := []
	if not wiped or rng.randf() < 0.6:
		var bend := rng.randf_range(-0.02, 0.02)
		lines = [PackedVector2Array([Vector2(-0.24 * k, bend), Vector2(-0.05 * k, 0.012), Vector2(0.10 * k, -0.005), Vector2(0.23 * k, 0.0)]),
			PackedVector2Array([Vector2(0.09 * k, -0.115), Vector2(0.17 * k, -0.055), Vector2(0.25 * k, 0.002), Vector2(0.16 * k, 0.065), Vector2(0.085 * k, 0.125)])]
		if wiped:
			lines = lines.slice(0, 1) if rng.randf() < 0.5 else lines.slice(1, 2)
		chalked(q, x, 1.38, lines, 0.022 if not wiped else 0.016)
	if wiped:
		var rub := []
		for i in 7:
			var y := -0.13 + i * 0.045 + rng.randf_range(-0.02, 0.02)
			var a := rng.randf_range(-0.34, -0.20)
			rub.append(PackedVector2Array([Vector2(a, y), Vector2(a * 0.4, y - 0.03), Vector2(-a * 0.4, y - 0.02), Vector2(-a, y + 0.03)]))
		var from := Vector3(q.x, mine.deck(q.x, q.y) + 1.38, q.y)
		var into := x
		var along := into.cross(Vector3.UP).normalized()
		RunMineKit.marks(up, rub, 0.055, RunMineKit.brush(Color(RunMineKit.CHALK, 0.30), 0.85), func(v: Vector2) -> Array:
			var at := from + along * v.x + Vector3.DOWN * v.y
			var h := mine.rock_at(at, into, 3.0)
			return [h.at + h.out * 0.004 - into * 0.004, h.out] if not h.is_empty() else [at, -into])


# ================================================================ all over it

## Stones at the foot of the walls, and small ones in between.
func _strewn() -> void:
	for called: String in mine.lines_:
		var w: Dictionary = mine.lines_[called]
		var long := RunTimber._long(w.pts)
		var bored: bool = w.letter == "n"
		var s := 0.5
		while s < long - 0.3:
			s += rng.randf_range(0.5, 1.1) * (2.2 if bored else 1.0)
			var side := 1.0 if rng.randf() < 0.5 else -1.0
			strew(by(called, s, side * rng.randf_range(0.42, 0.66)), rng.randf_range(0.05, 0.20) * (0.7 if bored else 1.0))
			if rng.randf() < 0.5:
				strew(by(called, s, rng.randf_range(-0.5, 0.5)), rng.randf_range(0.025, 0.055))
