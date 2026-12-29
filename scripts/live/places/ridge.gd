extends SoiLand
## The ridge on Mimban, in Lt Rook's war story and again when he goes back to
## it: our trench on the left (x low), thick fog, and three listening holes out
## in front of it, two men in each, on one wire: Three, Four and Five, the last
## one furthest out. The droids are somewhere past that (x high).
##
## [place ridge dusk]    last light: the walk with the soup
## [place ridge night]   the same night; [place ridge now] years later
##
## The dug-in part is Mimban's own (Trenches, TrenchView, MireFog). A tile of it
## is 1.7 m; a trench lies 1.1 m deep. Everything else reads `dug`, `holes`,
## `ways` (the wire from one to the next) and the marks from here.

const COLS := 44
const ROWS := 26
const HOLE := {"three": [Vector2i(17, 8), Vector2i(17, 9)], "four": [Vector2i(24, 16), Vector2i(24, 17)], "five": [Vector2i(32, 8), Vector2i(32, 9)]}
const DOWN := -Trenches.DEEP

## Our line, bay by bay: [column, from row, to row].
const LINE := [[5, -9, -2], [4, -2, 3], [3, 3, 8], [4, 8, 17], [5, 17, 22], [4, 22, 27], [3, 27, 34]]
const NOOK := [Vector2i(5, 12), Vector2i(5, 13)]      # where the set stands, let into the front wall
const OUT := Vector2i(4, 10)                          # the ladder

var dug: Trenches
var hour := "night"
var mist: MireFog
var ladder := Vector3.ZERO    ## the foot of the one you go out by
var rifles := {}              ## "three" -> [the left man's, the right man's], on the bags
var phones := {}              ## "three" -> RidgeKit.field_phone
var holes := {}               ## "three" -> its middle on the ground (Vector3, at the bottom)
var ways := {}                ## "three" -> the stakes on the way there from the one before
var tops := {}                ## the same, the tops of them
var radio := {}               ## the set (RidgeKit.radio_set), and where it stands
var lantern := {}
var at_set := Transform3D.IDENTITY      ## where the man at the set sits, his face to the droids
var view: TrenchView
var _t := 0.0
var _gutter := 0.0


func build(args: Array) -> void:
	if not args.is_empty():
		hour = String(args[0])
	noise.seed = 1977
	noise.set_meta("mire", true)
	noise.set_meta("hills", 0.55)
	flat = Vector2(44.0, 32.0)
	wind = Vector3(-0.5, 0.0, 0.2)
	_dig()
	noise.set_meta("trenches", dug)
	_air()
	var ground := Terrain.build_ground(noise, flat, Terrain.biome("mimban"), "mimban")
	ground.set_meta("ground", true)
	ground_mat = (ground.material_override as ShaderMaterial).duplicate()
	ground.material_override = ground_mat
	add_child(ground)
	scarred(ground_mat)
	var r := RandomNumberGenerator.new()
	r.seed = 5
	view = TrenchView.new()
	add_child(view)
	view.build(dug, bare, r, _kept_free)
	_wires()
	_nook()
	_posts()
	_way_out()
	_country(r)
	_edges()
	_marks()
	scars._tex.update(scars._img)
	settled()


## The ground without anything dug into it.
func bare(x: float, z: float) -> float:
	return Terrain.land(noise, x, z, flat)


func at(c: Vector2i) -> Vector3:
	var m := dug.mid(c)
	return Vector3(m.x, lie(m.x, m.y), m.y)


# ================================================================ what's dug

func _dig() -> void:
	dug = Trenches.new(COLS, ROWS, 19)
	dug._bowl.offset = Vector3(-345.6, -173.8, 0.0)     # (what shape the holes have: the one by Hole Five runs out flat on the side where the two of them lie, and its rim is low where the camera looks over it)
	for i in LINE.size():
		var b: Array = LINE[i]
		for y in range(b[1], b[2] + 1):
			dug.cells[Vector2i(b[0], y)] = "ours"
		if i > 0:
			for x in range(mini(LINE[i - 1][0], b[0]), maxi(LINE[i - 1][0], b[0]) + 1):
				dug.cells[Vector2i(x, b[1])] = "ours"
	for c: Vector2i in NOOK:
		dug.cells[c] = "ours"
	for k: String in HOLE:
		for c: Vector2i in HOLE[k]:
			dug.cells[c] = "ours"
		var m := (dug.mid(HOLE[k][0]) + dug.mid(HOLE[k][1])) * 0.5
		holes[k] = Vector3(m.x, DOWN, m.y)
	# The way from one to the next, round what the guns have left. (Its last
	# point is at the lip of the hole.)
	ways["three"] = PackedVector2Array([Vector2(-26.0, -2.6), Vector2(-24.0, -4.4), Vector2(-21.2, -4.0), Vector2(-18.4, -5.2), Vector2(-15.8, -7.6), Vector2(-12.8, -8.0), Vector2(-9.6, -7.2)])
	ways["four"] = PackedVector2Array([Vector2(-5.9, -5.6), Vector2(-4.2, -3.2), Vector2(-3.8, -0.4), Vector2(-1.6, 1.8), Vector2(-1.2, 4.6), Vector2(1.6, 6.6)])
	ways["five"] = PackedVector2Array([Vector2(6.3, 5.4), Vector2(8.9, 4.4), Vector2(10.2, 1.8), Vector2(9.6, -1.2), Vector2(11.4, -3.6), Vector2(14.0, -4.8), Vector2(15.9, -6.0)])
	for h in [[Vector2i(10, 13), 2.3, 0.8], [Vector2i(13, 5), 1.9, 0.7], [Vector2i(12, 17), 1.6, 0.6], [Vector2i(20, 6), 1.7, 0.7], [Vector2i(20, 14), 2.0, 0.75], [Vector2i(17, 18), 1.5, 0.6],
			[Vector2i(24, 11), 2.4, 0.9], [Vector2i(28, 17), 1.9, 0.7], [Vector2i(29, 6), 1.6, 0.65], [Vector2i(25, 5), 2.1, 0.8], [Vector2i(37, 12), 2.5, 0.9], [Vector2i(38, 4), 1.9, 0.75], [Vector2i(8, 21), 2.0, 0.8], [Vector2i(32, 21), 2.2, 0.8]]:
		dug.crater(h[0], h[1], h[2])
	# The one beside Hole Five, full of water.
	dug.crater(Vector2i(34, 11), 2.4, 1.05, Vector2(-0.5, -0.3))
	dug.settle()


## The water beside Hole Five.
func pool() -> Vector3:
	var h: Dictionary = dug.holes[-1]
	return Vector3(h.at.x, bare(h.at.x, h.at.y) - float(h.deep) * 0.62, h.at.y)


## Nothing in the way of whoever follows the wire, nor right round the holes.
func _kept_free(p: Vector2) -> bool:
	for k: String in ways:
		var w: PackedVector2Array = ways[k]
		for i in w.size() - 1:
			if Geometry2D.get_closest_point_to_segment(p, w[i], w[i + 1]).distance_to(p) < 2.6:
				return true
		if Vector2(holes[k].x, holes[k].z).distance_to(p) < 3.4:
			return true
	return p.distance_to(Vector2(-27.0, -3.6)) < 3.2


# ================================================================ light and air

const SKIES := {
	# last light: what is left of it is brown, low on our side
	"dusk": {"look": "mire_amber", "fog_look": "amber", "yaw": -78.0, "pitch": -19.0, "sun_e": 1.15, "ambient": 1.7, "exposure": 1.35, "sun": "f0b070", "fill": "8a8f94", "haze": "74675a",
		"tint": "a8886a", "gain": 0.55, "fog": [4.0, 46.0, 1.0], "thick": 0.16, "tall": 2.2, "shade": "4a443c", "bright": "a07a52"},
	"night": {"look": "dark", "fog_look": "night", "yaw": 118.0, "pitch": -38.0, "sun_e": 0.34, "ambient": 0.62, "exposure": 1.35, "sun": "8fa6cc", "fill": "3c4f70", "haze": "25303c",
		"tint": "5a6a80", "gain": 0.30, "fog": [1.8, 17.0, 1.0], "thick": 0.30, "tall": 3.2, "shade": "1b232d", "bright": "46566a", "glow_yaw": -90.0},
	# some hours on: a moon somewhere behind it, or one couldn't find a stake
	"late": {"look": "dark", "fog_look": "night", "yaw": 142.0, "pitch": -34.0, "sun_e": 0.62, "ambient": 1.05, "exposure": 1.4, "sun": "a4bce0", "fill": "465c80", "haze": "2a3745",
		"tint": "62748c", "gain": 0.34, "fog": [1.8, 19.0, 1.0], "thick": 0.26, "tall": 2.8, "shade": "202a36", "bright": "50637a", "glow_yaw": -90.0},
	# first light, years later: it comes up on the droids' side, in his face
	"dawn": {"look": "dark", "fog_look": "night", "yaw": -96.0, "pitch": -13.0, "sun_e": 0.95, "ambient": 1.30, "exposure": 1.4, "sun": "f0c49c", "fill": "6c7890", "haze": "7d7f84",
		"tint": "a8a4a4", "gain": 0.62, "fog": [2.6, 30.0, 1.0], "thick": 0.17, "tall": 2.0, "shade": "565b64", "bright": "aba49c", "glow_yaw": 90.0},
}

func _air() -> void:
	var s: Dictionary = SKIES.get(hour, SKIES.night)
	sky("mimban", s.look, {"sky": "mire", "tint": s.tint, "gain": s.gain, "haze": s.haze, "haze_high": 0.5, "haze_most": 1.0, "sun": s.sun, "sun_e": s.sun_e, "pitch": s.pitch, "yaw": s.yaw,
		"ambient": s.ambient, "fill": s.fill, "fog": s.fog, "exposure": s.exposure}, 40.0)
	env.ssao_enabled = false      # (MapLook.apply: it would show through the fog)
	rim = 0.25
	rim_col = Color("ffd0a0") if hour in ["dusk", "dawn"] else Color("a8c4ff")
	sound = "wind"
	sound_db = -16.0
	mist = MireFog.new(s.fog_look, float(s.get("glow_yaw", s.yaw)), Vector2(20, 22))
	mist.mat.set_shader_parameter("thick", s.thick)
	mist.mat.set_shader_parameter("tall", s.tall)
	mist.mat.set_shader_parameter("near_clear", 1.6)
	for k in ["shade", "bright"]:
		var c := Color(String(s[k]))
		mist.mat.set_shader_parameter(k, Vector3(c.r, c.g, c.b))
	add_child(mist)


# ================================================================ the wire

func _wires() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 31
	var ground := func(p: Vector2) -> float: return lie(p.x, p.y)
	var lip := func(k: String, side: float) -> Vector3:
		var h: Vector3 = holes[k]
		return Vector3(h.x + side * 0.82, bare(h.x, h.z) + 0.22, h.z + side * 0.5)
	tops["three"] = RidgeKit.wire(self, self, ways["three"], ground, r, Vector3(-27.15, bare(-27.15, -1.35) + 0.30, -1.35), lip.call("three", -1.0))
	tops["four"] = RidgeKit.wire(self, self, ways["four"], ground, r, lip.call("three", 1.0), lip.call("four", -1.0))
	# (at the last one it goes in behind him who kneels there, not through his leg)
	var last: Vector3 = lip.call("five", -1.0)
	last.z += 1.5
	tops["five"] = RidgeKit.wire(self, self, ways["five"], ground, r, lip.call("four", 1.0), last)


## The ladder one goes out by: no bags in the way over it, and none on the side
## of a hole where one kneels.
func _way_out() -> void:
	var c := dug.mid(OUT)
	ladder = Vector3(c.x + Trenches.CELL * 0.5 - 0.13, DOWN + bare(c.x, c.y), c.y)
	RidgeKit.ladder(self, self, ladder, Vector3(-1, 0, 0), SoiKit.RUNG * 3.0)
	clear(ladder + Vector3(0.1, 0, 0), 1.0)


## Bags, steps and the ladders that came with the wall, away from round there.
func clear(p: Vector3, r: float) -> void:
	var names: Array = view._lots.keys()
	var i := 0
	for n in view.get_children():
		if not n is MultiMeshInstance3D or i >= names.size():
			continue
		var called := String(names[i])
		i += 1
		if not (called.begins_with("bag") or called == "step" or called == "ladder"):
			continue
		var m := (n as MultiMeshInstance3D).multimesh
		for k in m.instance_count:
			var x := m.get_instance_transform(k)
			if Vector2(x.origin.x - p.x, x.origin.z - p.z).length() < r:
				m.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), x.origin + Vector3.DOWN * 5.0))


## The top of what lies there: the bags, or the ground where there are none.
func bags(x: float, z: float) -> float:
	var y := bare(x, z)
	for piece: String in view._lots:
		if piece.begins_with("bags"):
			var box_ := TrenchView.mesh(piece).get_aabb()
			for t: Transform3D in view._lots[piece]:
				if Vector2(t.origin.x - x, t.origin.z - z).length() < 1.2:
					var b := t * box_
					if x > b.position.x and x < b.end.x and z > b.position.z and z < b.end.z:
						y = maxf(y, b.end.y)
	return y


## How high the bags are under a box round (x, z), its sides `size` metres long:
## 25 places, the lowest first. (bags() is the top of the whole row, higher than
## most of it.)
func under(x: float, z: float, size: Vector2) -> PackedFloat32Array:
	var on := []
	for piece: String in view._lots:
		if piece.begins_with("bags"):
			for t: Transform3D in view._lots[piece]:
				if Vector2(t.origin.x - x, t.origin.z - z).length() < 0.8:
					on.append([TrenchView.mesh(piece).generate_triangle_mesh(), t, t.affine_inverse()])
	var ys := PackedFloat32Array()
	for i in 25:
		var p := Vector3(x + (i % 5 - 2) * 0.25 * size.x, DOWN + 4.0, z + (i / 5 - 2) * 0.25 * size.y)
		var y := bare(p.x, p.z)
		for e: Array in on:
			var into: Transform3D = e[2]
			var hit: Dictionary = (e[0] as TriangleMesh).intersect_ray(into * p, (into.basis * Vector3.DOWN).normalized())
			if not hit.is_empty():
				y = maxf(y, ((e[1] as Transform3D) * (hit.position as Vector3)).y)
		ys.append(y)
	ys.sort()
	return ys


## Where the telephone stands, near (x, z): all of it on one bag and none of it
## over the gap to the next.
func _stands(x: float, z: float) -> Vector3:
	var at := Vector3.ZERO
	var best := -INF
	for dz: float in [0.0, -0.05, 0.05, -0.10, 0.10, -0.15, 0.15, -0.20, 0.20]:
		var ys := under(x, z + dz, Vector2(0.15, 0.24))
		if ys[2] > best + 0.01:
			best = ys[2]
			at = Vector3(x, ys[17], z + dz)
	return at


## What two men have in their hole: their rifles on the bags, pointing out, and
## the telephone between them.
func _posts() -> void:
	for k: String in holes:
		var h: Vector3 = holes[k]
		rifles[k] = []
		for i in 2:
			var g := Guns.model("dc15a")
			if g == null:
				continue
			add_child(g)
			var at := Vector3(h.x + 0.98, 0.0, h.z + (-0.86 if i == 0 else 0.80))
			at.y = bags(at.x - 0.06, at.z) + 0.11
			g.transform = Transform3D(Basis(Vector3.UP, -PI * 0.5 + (0.12 if i == 0 else -0.09)) * Basis(Vector3.RIGHT, 0.05) * Basis(Vector3.BACK, 0.10 if i == 0 else -0.16), at)
			rifles[k].append(g)
		var f := RidgeKit.field_phone(self, self)
		f.node.position = _stands(h.x + 0.98, h.z - 0.06)
		f.node.rotation.y = -PI * 0.5 + 0.2
		phones[k] = f


# ================================================================ where the set stands

func _nook() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 4
	var m := (dug.mid(NOOK[0]) + dug.mid(NOOK[1])) * 0.5       # its middle: 1.7 deep, 3.4 long
	var y := bare(m.x, m.y) - Trenches.DEEP
	var wood := LiveSet.worn(Color("6b5a46"), 0.9, 1.0, 0.95, 0.0, 0.0)
	var grey := LiveSet.worn(Color("5d6156"), 0.8, 1.0, 0.6, 0.2, 0.3)
	at_set = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(m.x - 0.62, y, m.y + 0.12))
	# Two crates with a plank over them, and the set on it, its face to him.
	var table := Vector3(m.x + 0.12, y, m.y + 0.12)
	box(Vector3(0.50, 0.34, 0.58), table + Vector3(0, 0.17, -0.22), grey, null, Vector3(0, 4, 0))
	box(Vector3(0.48, 0.30, 0.52), table + Vector3(0.0, 0.49, -0.20), wood, null, Vector3(0, -5, 0))
	box(Vector3(0.44, 0.62, 0.40), table + Vector3(0.02, 0.31, 0.42), wood, null, Vector3(0, 6, 0))
	box(Vector3(0.46, 0.035, 1.18), table + Vector3(0, 0.655, 0.06), wood)
	var n := Node3D.new()
	n.name = "RadioTable"
	n.position = table + Vector3(0.02, 0.673, 0.0)
	n.rotation.y = -PI * 0.5
	add_child(n)
	radio = RidgeKit.radio_set(self, n)
	radio.table = n
	var mug := MessHall.mug()
	mug.position = Vector3(0.34, 0.0, 0.05)
	mug.rotation.y = 0.8
	n.add_child(mug)
	# The wires come out of its back, over the bags and away.
	var back := func(i: int) -> Vector3: return n.to_global(Vector3(0.05 + i * 0.05, 0.05, -0.155)) if n.is_inside_tree() else n.transform * Vector3(0.05 + i * 0.05, 0.05, -0.155)
	var black := LiveSet.worn(Color("141414"), 0.6, 0.5, 0.7, 0.05, 0.0)
	radio.leads = []
	for i in 3:
		var a: Vector3 = back.call(i)
		var way := [a, a + Vector3(0.08, -0.03, -0.02), Vector3(m.x + 0.66, y + 0.55 + i * 0.03, m.y - 0.35 - i * 0.04), Vector3(m.x + 0.70, y + 1.02, m.y - 0.95 - i * 0.03), Vector3(m.x + 0.86, y + 1.36, m.y - 1.30), Vector3(m.x + 1.08, bare(m.x + 1.08, m.y - 1.35) + 0.30, m.y - 1.35)]
		radio.leads.append([cable(way, 0.0055, black), way])
	# A roof: two posts at the back, a sheet of iron and a tarp over it, low at the front.
	var log_ := LiveSet.worn(Color("5a4c3c"), 0.7, 1.0, 1.0, 0.0, 0.2)
	for s: float in [-1.0, 1.0]:
		rod(Vector3(m.x - 0.86, y - 0.1, m.y + s * 1.62), Vector3(m.x - 0.84, y + 2.12, m.y + s * 1.60), 0.05, log_)
		rod(Vector3(m.x + 0.95, y + 0.9, m.y + s * 1.62), Vector3(m.x + 0.95, y + 1.82, m.y + s * 1.60), 0.045, log_)
		rod(Vector3(m.x - 1.1, y + 2.16, m.y + s * 1.60), Vector3(m.x + 1.25, y + 1.80, m.y + s * 1.60), 0.04, log_)
	rod(Vector3(m.x - 0.86, y + 2.10, m.y - 1.85), Vector3(m.x - 0.86, y + 2.08, m.y + 1.85), 0.042, log_)
	_tarp(Vector3(m.x - 1.16, y + 2.20, m.y), Vector3(m.x + 1.30, y + 1.83, m.y), 3.9, r)
	lantern = RidgeKit.lantern(self, self, 1.9, 7.0, true)
	(lantern.node as Node3D).position = Vector3(m.x - 0.10, y + 1.92, m.y + 1.18)
	(lantern.light as OmniLight3D).shadow_opacity = 0.82
	lamp_pools(m)


func lamp_pools(m: Vector2) -> void:
	pools.append({"at": m, "r": 3.0, "light": lantern.light})


## A sheet of canvas from a to b, sagging between the poles, its ends hanging.
func _tarp(a: Vector3, b: Vector3, wide: float, r: RandomNumberGenerator) -> void:
	var n := FastNoiseLite.new()
	n.seed = r.randi()
	n.frequency = 0.9
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nu := 20
	var nv := 30
	for i in nu + 1:
		for j in nv + 1:
			var u := float(i) / nu
			var v := float(j) / nv * 2.0 - 1.0
			var p := a.lerp(b, u)
			p.z += v * wide * 0.5
			var over := maxf(0.0, absf(v) * wide * 0.5 - 1.62)       # past the pole it hangs
			p.y -= over * 1.5 + 0.10 * (1.0 - v * v) * sin(PI * u) + (0.05 * smoothstep(0.06, 0.0, u))
			p.z -= signf(v) * over * 0.55
			p.y += 0.028 * n.get_noise_2d(p.x * 2.0, p.z * 2.0) + 0.012 * sin(v * 26.0) * smoothstep(0.75, 1.0, absf(v))
			st.set_uv(Vector2(u * 2.4, v * 2.0))
			st.add_vertex(p)
	for i in nu:
		for j in nv:
			var q := i * (nv + 1) + j
			for k in [q, q + nv + 1, q + 1, q + 1, q + nv + 1, q + nv + 2]:
				st.add_index(k)
	st.generate_normals()
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	var mat := LiveSet.worn(Color("57543f"), 0.9, 1.0, 0.98, 0.0, 0.0).duplicate() as ShaderMaterial
	m.material_override = mat
	add_child(m)
	var under := MeshInstance3D.new()
	st = SurfaceTool.new()
	st.create_from(m.mesh, 0)
	var flip := st.commit_to_arrays()
	var ix: PackedInt32Array = flip[Mesh.ARRAY_INDEX]
	for i in range(0, ix.size(), 3):
		var t := ix[i]
		ix[i] = ix[i + 1]
		ix[i + 1] = t
	var ns: PackedVector3Array = flip[Mesh.ARRAY_NORMAL]
	var vs: PackedVector3Array = flip[Mesh.ARRAY_VERTEX]
	for i in ns.size():
		ns[i] = -ns[i]
		vs[i] += Vector3(0, -0.006, 0)
	flip[Mesh.ARRAY_INDEX] = ix
	flip[Mesh.ARRAY_NORMAL] = ns
	flip[Mesh.ARRAY_VERTEX] = vs
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, flip)
	under.mesh = am
	under.material_override = LiveSet.worn(Color("4a4736"), 0.9, 0.8, 0.98, 0.0, 0.0)
	under.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(under)


# ================================================================ round about

func _country(r: RandomNumberGenerator) -> void:
	mist.quiet = true        # (its own far guns are for a battle's camera; here they're _guns())
	var free := func(p: Vector3) -> float:
		return NAN if absf(p.x) < 36.0 and absf(p.z) < 20.0 else land(p.x, p.z)
	TrenchView.wood(self, 46, r, Vector2(34, 19), free)
	# Dead trees along the way: what he goes by in the dark.
	for t in [["trunk_mid", -13.4, -3.6, 20.0, 1.0], ["trunk_thin", -10.4, -11.6, 200.0, 1.1], ["trunk_low", -2.0, 9.4, 80.0, 1.15], ["trunk_high", 7.6, 9.8, 140.0, 0.95], ["trunk_thin", 12.8, 0.6, 10.0, 1.1], ["trunk_mid", 14.4, -11.0, 260.0, 1.05],
			["trunk_high", -36.2, -4.4, 60.0, 1.0], ["trunk_mid", -34.4, 5.2, 190.0, 1.1], ["trunk_thin", -38.6, 1.6, 20.0, 1.2], ["trunk_tall", -40.5, -9.0, 100.0, 0.9], ["trunk_thin", -36.8, -11.8, 250.0, 1.0],
			["trunk_low", 21.6, -2.6, 120.0, 1.0], ["trunk_tall", -19.6, 6.4, 45.0, 0.9], ["trunk_high", -1.2, -12.6, 300.0, 1.0], ["trunk_low", -20.6, -10.4, 0.0, 1.1]]:
		var n := TrenchView.one(t[0])
		n.position = Vector3(t[1], land(t[1], t[2]) - 0.05, t[2])
		n.rotation.y = deg_to_rad(t[3])
		n.scale = Vector3.ONE * float(t[4])
		add_child(n)
		solids.add(n.position + Vector3(0, 1.0, 0), Vector3(0.7, 2.0, 0.7), t[3], "trunk")


# ================================================================ what stops a man

## The walls of the trench are solid from the bottom to the lip. (Whoever is
## up on the ground goes over them.)
func _edges() -> void:
	for c: Vector2i in dug.cells:
		for d: Vector2i in Trenches.DIRS4:
			if dug.has(c + d):
				continue
			var m := dug.mid(c) + Vector2(d) * Trenches.CELL * 0.5
			var y := bare(m.x, m.y)
			var size := Vector3(0.3, Trenches.DEEP, Trenches.CELL) if d.x != 0 else Vector3(Trenches.CELL, Trenches.DEEP, 0.3)
			solids.add(Vector3(m.x, y - Trenches.DEEP * 0.5, m.y), size, 0.0, "lip")


func _marks() -> void:
	start = "you"
	var f := at_set.origin
	marks["set"] = at_set
	marks["sergeant"] = Transform3D(Basis(Vector3.UP, deg_to_rad(78.0)), Vector3(f.x - 0.92, f.y, f.z - 1.42))
	marks["you"] = Transform3D(Basis(Vector3.UP, deg_to_rad(90.0)), Vector3(f.x - 0.6, f.y, f.z + 1.4))
	camera("set", f + Vector3(1.40, 1.25, 0.06), f + Vector3(0, 0.965, -0.07), 50.0)


# ================================================================ alive

var guns := true              ## far off, on both sides: the fog lights up, and you hear it later
var _next := 2.0

func _guns(delta: float) -> void:
	_next -= delta
	if _next > 0.0 or not guns:
		return
	_next = randf_range(4.0, 11.0)
	var behind := randf() < 0.6          # (ours, behind the trench)
	var from := Vector3(randf_range(-62, -48) if behind else randf_range(44, 60), 2.0, randf_range(-24, 24))
	for i in randi_range(1, 3):
		var tw := create_tween()
		tw.tween_interval(i * randf_range(0.18, 0.55))
		tw.tween_callback(func() -> void:
			mist.flash(from + Vector3(randf_range(-6, 6), 0, randf_range(-8, 8)), randf_range(0.7, 1.5), randf_range(0.5, 1.2), MireFog.FAR_FIRE if not behind else Color(0.95, 0.62, 0.34))
			Sfx.play("boom_far", -20.0 + randf_range(-3, 3), 0.1, 0.8, randf_range(0.5, 1.1)))

func tick(delta: float) -> void:
	super(delta)
	_t += delta
	_guns(delta)
	if not lantern.is_empty():
		# (it hangs in the wind a little, and burns unevenly)
		_gutter = lerpf(_gutter, randf_range(-1.0, 1.0), 1.0 - exp(-9.0 * delta))
		(lantern.light as OmniLight3D).light_energy = float(lantern.energy) * (1.0 + 0.10 * _gutter + 0.04 * sin(_t * 1.7))
		(lantern.node as Node3D).rotation = Vector3(0.030 * sin(_t * 0.9), 0.0, 0.045 * sin(_t * 1.13 + 0.6))
	for l: RidgeKit.Lamp in radio.get("lamps", []):
		l.tick(delta)
