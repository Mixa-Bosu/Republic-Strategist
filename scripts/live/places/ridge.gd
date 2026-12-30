extends SoiLand
## The ridge on Mimban, in Lt Rook's war story and again when he goes back to
## it: our trench on the left (x low), thick fog, and three listening holes out
## in front of it, two men in each, on one wire: Three, Four and Five, the last
## one furthest out. The droids are somewhere past that (x high).
##
## [place ridge dusk]    last light: the walk with the soup
## [place ridge night]   the same night; [place ridge now] years later
##
## It is some fifty metres on foot from one to the next, and out of sight of
## it: first through the old wire and round a tank that has sunk in, then
## through what is left of a wood, then over drowned ground.
##
## The dug-in part is Mimban's own (Trenches, TrenchView, MireFog). A tile of it
## is 1.7 m; a trench lies 1.1 m deep. Everything else reads `dug`, `holes`,
## `ways` (the wire from one to the next) and the marks from here.

const COLS := 44
const ROWS := 26
const HOLE := {"three": [Vector2i(29, 6), Vector2i(29, 7)], "four": [Vector2i(50, 19), Vector2i(50, 20)], "five": [Vector2i(71, 6), Vector2i(71, 7)]}
const EAST := 118.0                                   # metres to where the hills begin on the droids' side (to the west it's 44)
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
var _seen_from := Vector3(-29.0, 0.0, 0.0)     # where the camera is
var _out := -1.0                 # how far out on the wire that is: 0 at the trench, 1 past Hole Four
var _ambient := 1.0


func build(args: Array) -> void:
	if not args.is_empty():
		hour = String(args[0])
	noise.seed = 1977
	noise.set_meta("mire", true)
	noise.set_meta("hills", 0.55)
	noise.set_meta("east", EAST)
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
	_country()
	_old_line()
	_wood()
	_drowned()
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

## The trenches of a field that is three times as long as it's wide. The ground
## has a corner every FINE metres where one walks, and the close ones along a
## trench's walls only where there is one; and a point asks after the shell
## holes round it, not after all of them.
class Dug extends Trenches:
	const FROM := -45.0           # metres, west to east: where it begins, is walked on, and ends
	const WALKED := Vector2(-38.0, 100.0)
	const TO := 142.0
	const FINE := 0.42
	const SQUARE := 6.0
	var _round := {}              # square of the ground -> the holes that reach into it

	func lines(along_x: bool, size: float, step: float) -> PackedFloat32Array:
		if not along_x:
			return super(false, size, step)
		var near := {}
		for c: Vector2i in cells:
			for k in 3:
				near[c.x + k - 1] = true
		var out: Array[float] = []
		var x := FROM
		while x < TO:
			if not near.has(floori((x - CUT_OUT - 0.1) / CELL + cols * 0.5)) and not near.has(floori((x + CUT_OUT + 0.1) / CELL + cols * 0.5)):
				out.append(x)
			x += FINE if x > WALKED.x and x < WALKED.y else step
		for c: int in near:
			var e := (c - cols * 0.5) * CELL
			for k: float in [-CUT_OUT, -CUT_IN, CUT_IN, CUT_OUT, CELL * 0.3, CELL * 0.5, CELL * 0.7]:
				out.append(e + k)
			if not near.has(c + 1):
				for k: float in [-CUT_OUT, -CUT_IN, CUT_IN, CUT_OUT]:
					out.append(e + CELL + k)
		out.append(TO)
		out.sort()
		return PackedFloat32Array(out)

	func crater(c: Vector2i, r: float, deep: float, off := Vector2.ZERO) -> void:
		super(c, r, deep, off)
		var h: Dictionary = holes[-1]
		var a := Vector2i(((h.at as Vector2) / SQUARE - Vector2.ONE * r * 1.5 / SQUARE).floor())
		var b := Vector2i(((h.at as Vector2) / SQUARE + Vector2.ONE * r * 1.5 / SQUARE).floor())
		for i in range(a.x, b.x + 1):
			for j in range(a.y, b.y + 1):
				if not _round.has(Vector2i(i, j)):
					_round[Vector2i(i, j)] = []
				_round[Vector2i(i, j)].append(h)

	func delta(x: float, z: float) -> float:
		var all := holes
		holes = _round.get(Vector2i(floori(x / SQUARE), floori(z / SQUARE)), [])
		var d := super(x, z)
		holes = all
		return d


func _dig() -> void:
	dug = Dug.new(COLS, ROWS, 19)
	dug._bowl.offset = Vector3(-411.9, -170.4, 0.0)     # (what shape the holes have: the one by Hole Five runs out flat on the side where the two of them lie, and its rim is low where the camera looks over it)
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
	ways["three"] = PackedVector2Array([Vector2(-26.0, -2.6), Vector2(-24.0, -4.4), Vector2(-21.2, -4.0), Vector2(-18.4, -5.2), Vector2(-15.6, -7.4), Vector2(-12.3, -7.8), Vector2(-9.4, -6.0), Vector2(-7.4, -3.2),
		Vector2(-4.6, -1.4), Vector2(-1.4, -2.2), Vector2(0.4, -5.0), Vector2(1.6, -8.2), Vector2(4.6, -11.0), Vector2(7.6, -11.4), Vector2(10.8, -10.6)])
	ways["four"] = PackedVector2Array([Vector2(14.5, -9.0), Vector2(16.2, -6.6), Vector2(17.0, -3.4), Vector2(19.8, -1.6), Vector2(23.0, -2.4), Vector2(25.6, -4.4), Vector2(28.8, -4.6), Vector2(31.2, -2.4),
		Vector2(31.6, 0.8), Vector2(34.2, 2.8), Vector2(37.4, 2.6), Vector2(40.4, 4.7), Vector2(42.6, 6.9), Vector2(43.0, 9.7), Vector2(45.8, 11.7)])
	ways["five"] = PackedVector2Array([Vector2(50.5, 10.5), Vector2(53.1, 9.5), Vector2(56.2, 10.4), Vector2(59.2, 9.0), Vector2(60.6, 6.0), Vector2(59.8, 2.8), Vector2(61.6, 0.0), Vector2(64.8, -0.6),
		Vector2(67.6, 1.2), Vector2(70.6, 2.4), Vector2(73.8, 1.4), Vector2(76.5, -1.6), Vector2(75.9, -4.6), Vector2(77.7, -7.0), Vector2(80.3, -8.2), Vector2(82.2, -9.4)])
	for h in [[Vector2i(10, 13), 2.3, 0.8], [Vector2i(13, 5), 1.9, 0.7], [Vector2i(12, 17), 1.6, 0.6], [Vector2i(8, 21), 2.0, 0.8],      # before our trench,
			[Vector2i(32, 4), 1.7, 0.7], [Vector2i(32, 12), 2.0, 0.75], [Vector2i(29, 16), 1.5, 0.6],                       # round Three,
			[Vector2i(50, 14), 2.4, 0.9], [Vector2i(54, 20), 1.9, 0.7], [Vector2i(51, 8), 2.1, 0.8],                         # Four,
			[Vector2i(68, 4), 1.6, 0.65], [Vector2i(76, 10), 2.5, 0.9], [Vector2i(77, 2), 1.9, 0.75], [Vector2i(71, 19), 2.2, 0.8]]:     # and Five
		dug.crater(h[0], h[1], h[2])
	_shelled()
	# The one beside Hole Five, full of water.
	dug.crater(Vector2i(73, 9), 2.4, 1.05, Vector2(-0.5, -0.3))
	dug.settle()


## More of them, wherever there's room: [how many, from x to x, the least and
## the most of them (metres)]. Past Hole Four one lies next to the other.
const SHELLED := [[15, -11.0, 11.0, 1.3, 2.3], [12, 15.0, 46.0, 1.2, 2.1], [26, 50.0, 96.0, 2.2, 4.4]]
## What stands out there: where, and how far round it the ground is whole.
const TANK := Vector2(-4.4, -6.4)
const GUNSHIP := Vector2(68.6, -8.2)
const HELMET := Vector2(18.5, -4.6)
## The way two men took out of Hole Four, back towards the trench: from its bags
## to the first of them, and on to the other.
const TRACKS := [Vector2(46.6, 12.9), Vector2(43.8, 13.9), Vector2(40.6, 13.6), Vector2(37.2, 12.4), Vector2(34.0, 12.7)]

func _shelled() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 12
	for e: Array in SHELLED:
		var left: int = e[0]
		for tries in 900:
			if left == 0:
				break
			var p := Vector2(r.randf_range(e[1], e[2]), r.randf_range(-19.0, 19.0))
			var wide := lerpf(e[3], e[4], pow(r.randf(), 1.4))
			if from_the_wire(p) < wide * 1.12 + 0.75 or _in_the_way(p, wide) or p.distance_to(TANK) < wide + 3.0 or p.distance_to(GUNSHIP) < wide + 3.5:
				continue
			if holes.values().any(func(h: Vector3) -> bool: return Vector2(h.x, h.z).distance_to(p) < wide * 1.2 + 3.2) or dug.holes.any(func(h: Dictionary) -> bool: return p.distance_to(h.at) < (wide + float(h.r)) * 0.86):
				continue
			var c := dug.tile(p.x, p.y)
			dug.crater(c, wide, wide * r.randf_range(0.26, 0.34) + 0.14, p - dug.mid(c))
			left -= 1


## How far a point is from the wire.
func from_the_wire(p: Vector2) -> float:
	var least := INF
	for k: String in ways:
		var w: PackedVector2Array = ways[k]
		for i in w.size() - 1:
			least = minf(least, Geometry2D.get_closest_point_to_segment(p, w[i], w[i + 1]).distance_to(p))
	return least


## The water beside Hole Five.
func pool() -> Vector3:
	var h: Dictionary = dug.holes[-1]
	return Vector3(h.at.x, bare(h.at.x, h.at.y) - float(h.deep) * 0.62, h.at.y)


## Nothing in the way of whoever follows the wire, nor right round the holes.
func _kept_free(p: Vector2) -> bool:
	return from_the_wire(p) < 2.6 or holes.values().any(func(h: Vector3) -> bool: return Vector2(h.x, h.z).distance_to(p) < 3.4) or p.distance_to(Vector2(-27.0, -3.6)) < 3.2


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
	_ambient = env.ambient_light_energy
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

const CORRIDOR := 17.5           ## metres to either side: the woods round about begin past that

func _country() -> void:
	mist.quiet = true        # (its own far guns are for a battle's camera; here they're _guns())
	var r := RandomNumberGenerator.new()
	r.state = 4814254208889306691      # (the wood behind our trench: the fight in it goes by where its trees stand)
	var had := get_child_count()
	TrenchView.wood(self, 46, r, Vector2(34, 19), func(p: Vector3) -> float:
		return NAN if absf(p.x) < 36.0 and absf(p.z) < 20.0 else land(p.x, p.z))
	for n: Node in get_children().slice(had):
		var mm := (n as MultiMeshInstance3D).multimesh
		for i in mm.instance_count:
			var x := mm.get_instance_transform(i)
			if x.origin.x > -20.0 and absf(x.origin.z) < CORRIDOR:
				mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), x.origin + Vector3.DOWN * 9.0))
	# ... and on along both sides of the way out, and at the far end of it.
	r.seed = 77
	for s: float in [1.0, -1.0]:
		var side := Node3D.new()
		side.position.x = 84.0
		side.rotation.y = 0.0 if s > 0.0 else PI
		add_child(side)
		# (its tall ones are those with z under -4)
		TrenchView.wood(side, 34, r, Vector2(0, 0), func(p: Vector3) -> float:
			var q := Vector2(84.0 + p.x * s, p.z * s)
			return NAN if p.z > -4.0 or absf(q.y) < CORRIDOR and q.x < 104.0 else land(q.x, q.y))
	# Dead trees along the way: what he goes by in the dark.
	for t in [["trunk_mid", -13.4, -3.6, 20.0, 1.0], ["trunk_thin", -9.8, -12.4, 200.0, 1.1], ["trunk_low", 6.0, 4.4, 80.0, 1.15], ["trunk_high", -8.2, 6.8, 140.0, 0.95], ["trunk_tall", -19.6, 6.4, 45.0, 0.9], ["trunk_low", -20.6, -10.4, 0.0, 1.1],
			["trunk_high", -36.2, -4.4, 60.0, 1.0], ["trunk_mid", -34.4, 5.2, 190.0, 1.1], ["trunk_thin", -38.6, 1.6, 20.0, 1.2], ["trunk_tall", -40.5, -9.0, 100.0, 0.9], ["trunk_thin", -36.8, -11.8, 250.0, 1.0],
			["trunk_low", 87.9, -6.0, 120.0, 1.0], ["trunk_thin", 79.1, -2.8, 10.0, 1.1], ["trunk_mid", 80.7, -14.4, 260.0, 1.05], ["trunk_high", 63.2, 14.6, 300.0, 1.0], ["trunk_low", 57.4, -4.8, 30.0, 1.1]]:
		_trunk(t[0], Vector2(t[1], t[2]), deg_to_rad(t[3]), t[4])


func _trunk(piece: String, p: Vector2, yaw: float, k: float, tilt := Vector3.ZERO) -> void:
	var n := TrenchView.one(piece)
	n.position = Vector3(p.x, land(p.x, p.y) - 0.05, p.y)
	n.basis = Basis.from_euler(tilt) * Basis(Vector3.UP, yaw).scaled(Vector3.ONE * k)
	add_child(n)
	solids.add(n.position + Vector3(0, 1.0, 0), Vector3(0.7, 2.0, 0.7), rad_to_deg(yaw), "trunk")


# ================================================================ on the way out

## From our trench to Three: the wire of the year before, trodden down and hung
## with what never got through it, and a tank that has gone in up to its guns.
func _old_line() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 9
	var lots := {"wire_a": [], "wire_b": []}
	for e: Array in [[-16.6, -17.0, 12.0], [2.9, -19.0, 14.0], [4.6, -4.0, 16.0]]:
		var z: float = e[1]
		while z < float(e[2]):
			var p := Vector2(float(e[0]) + r.randf_range(-0.7, 0.7) + 1.1 * sin(z * 0.31), z)
			z += r.randf_range(3.3, 4.6)
			var yaw := PI * 0.5 + r.randf_range(-0.28, 0.28)
			var half := Vector2(cos(yaw), -sin(yaw)) * 1.76
			if from_the_wire(p) < 1.5 or from_the_wire(p + half) < 1.3 or from_the_wire(p - half) < 1.3 or p.distance_to(TANK) < 5.5:
				continue
			var down := r.randf() < 0.3         # (somebody has got over it there)
			lots["wire_a" if r.randf() < 0.5 else "wire_b"].append(Transform3D((Basis(Vector3.UP, yaw) * Basis.from_euler(Vector3(r.randf_range(-0.22, 0.22), 0, r.randf_range(-0.07, 0.07)))).scaled_local(Vector3(1.0, 0.36 if down else r.randf_range(0.95, 1.15), 1.1)), Vector3(p.x, land(p.x, p.y) - 0.04, p.y)))
			solids.add(Vector3(p.x, land(p.x, p.y) + 0.25, p.y), Vector3(3.4, 0.5, 0.7), rad_to_deg(yaw), "wire", true, false)
	_many_of(lots)
	_fell_there([[4, -15.6, -11.6, 40.0], [1, -17.4, -0.4, 200.0], [0, 3.6, 1.6, 90.0], [3, 1.7, -14.2, 310.0], [6, -8.4, -10.4, 20.0], [2, -1.6, -9.9, 120.0]])
	_sunk("wreck_aat", TANK, 108.0, Vector3(-1.5, 0.0, -7.0), 0.62, Vector3(4.6, 2.4, 5.6))


## From Three to Four: what is left of a wood.
func _wood() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 23
	var kinds := ["trunk_thin", "trunk_high", "trunk_tall", "trunk_split", "trunk_lean", "trunk_mid", "trunk_snapped", "trunk_stub", "trunk_low", "trunk_thin", "trunk_high"]
	var stood: Array[Vector2] = []
	for tries in 1200:
		if stood.size() >= 58:
			break
		var p := Vector2(r.randf_range(15.0, 47.0), r.randf_range(-CORRIDOR, CORRIDOR))
		var off := from_the_wire(p)
		# (thickest in the middle of it, and close beside the wire)
		if off < 1.25 or r.randf() > (1.0 - smoothstep(10.0, 17.0, absf(p.x - 28.0))) * lerpf(1.0, 0.45, smoothstep(5.0, 12.0, off)):
			continue
		if stood.any(func(q: Vector2) -> bool: return q.distance_to(p) < 1.9) or holes.values().any(func(h: Vector3) -> bool: return Vector2(h.x, h.z).distance_to(p) < 4.2) or _in_the_way(p, 0.8):
			continue
		stood.append(p)
		_trunk(kinds[r.randi() % kinds.size()], p, r.randf() * TAU, r.randf_range(0.8, 1.2), Vector3(r.randf_range(-0.09, 0.09), 0, r.randf_range(-0.09, 0.09)))
	_sentry()


## Something `wide` would lie on the tracks or by the helmet there.
func _in_the_way(p: Vector2, wide: float) -> bool:
	for i in TRACKS.size() - 1:
		if Geometry2D.get_closest_point_to_segment(p, TRACKS[i], TRACKS[i + 1]).distance_to(p) < wide + 1.0:
			return true
	return p.distance_to(HELMET) < wide + 0.8


## Somebody's helmet on a stake at the edge of the wood, for a sentry: it looks
## out at the droids. After dark it's turned round, to whoever comes from Three.
func _sentry() -> void:
	var r := RidgeMen.make(self, "new", {"mud": 0.0})
	var hat := r.take_off("helmet")
	r.visible = false
	r.queue_free()
	if hat == null:
		return
	var y := land(HELMET.x, HELMET.y)
	var top := Vector3(HELMET.x + 0.05, y + 1.36, HELMET.y - 0.03)
	rod(Vector3(HELMET.x, y - 0.2, HELMET.y), top, 0.024, LiveSet.worn(Color("4a3d30"), 0.5, 1.0, 0.95, 0.0, 0.0))
	add_child(hat)
	hat.basis = Basis(Vector3.UP, deg_to_rad(96.0 if hour == "dusk" else -128.0)) * Basis.from_euler(Vector3(0.10, 0.0, 0.13))
	hat.position = top - Vector3.UP * 0.17
	_mired(hat, y, 1.0, 0.42)
	solids.add(Vector3(HELMET.x, y + 0.7, HELMET.y), Vector3(0.16, 1.4, 0.16), 0.0, "post")


## From Four to Five: one shell hole beside the other, full of water, boards
## between them that go under, and a gunship that never got up again.
func _drowned() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 14
	var way: PackedVector2Array = ways["five"]
	var lots := {"duck_a": [], "duck_b": [], "duck_c": []}
	for i in range(1, way.size() - 3):
		var on := (way[i + 1] - way[i]).normalized()
		var n := int(way[i].distance_to(way[i + 1]) / 1.62)
		for k in n:
			if r.randf() < 0.30:
				continue
			var p := way[i] + on * (0.9 + k * 1.66) + Vector2(-on.y, on.x) * r.randf_range(0.66, 0.80)
			lots[["duck_a", "duck_b", "duck_c"][r.randi() % 3]].append(Transform3D(Basis(Vector3.UP, atan2(-on.y, on.x) + r.randf_range(-0.07, 0.07)) * Basis.from_euler(Vector3(r.randf_range(-0.05, 0.05), 0, r.randf_range(-0.04, 0.04))), Vector3(p.x, land(p.x, p.y) - r.randf_range(0.075, 0.10), p.y)))
	_many_of(lots)
	_sunk("wreck_laat", GUNSHIP, 205.0, Vector3(-9.0, 0.0, 13.0), 1.0, Vector3(4.4, 4.6, 11.0), "LaatHull")
	_sunk("wreck_vulture", Vector2(54.6, -5.2), 60.0, Vector3(6.0, 0.0, 4.0), 0.75, Vector3(5.0, 2.6, 3.4), "VultureHull")
	_fell_there([[5, 57.6, 7.2, 40.0], [2, 63.4, 3.6, 200.0], [1, 72.0, -1.4, 90.0], [6, 78.4, -4.4, 310.0]])


## What lies there has gone brown from the ground up, and a skin of dried mud
## over the rest of it.
const MIRED := "
shader_type spatial;
render_mode blend_mix, depth_draw_never;
uniform sampler2D mud : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D g : source_color, repeat_enable, filter_linear_mipmap;
uniform float foot = 0.0;       // how high the ground is, and how far up from it there's nothing else
uniform float deep = 0.2;
uniform float much = 0.6;       // ... and how much of the rest it is on
varying vec3 wp;
varying vec3 wn;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
	VERTEX += NORMAL * 0.0025 / length(MODEL_MATRIX[0].xyz);
}
void fragment() {
	vec2 uv = abs(wn.y) > 0.6 ? wp.xz : (abs(wn.x) > abs(wn.z) ? wp.zy : wp.xy);
	float n = dot(texture(g, uv * 0.9).rgb, vec3(0.333)) * 0.55 + dot(texture(g, uv * 0.23 + 0.3).rgb, vec3(0.333)) * 0.45;
	n = clamp((n - 0.30) * 2.3, 0.0, 1.0);
	float up = (wp.y - foot) / deep;
	ALBEDO = texture(mud, uv * 0.35).rgb * vec3(0.62, 0.56, 0.50) * (0.7 + 0.35 * n);
	ROUGHNESS = 0.86;
	SPECULAR = 0.25;
	ALPHA = clamp(max(1.0 - smoothstep(0.35, 1.0, up + (n - 0.5) * 0.9), smoothstep(1.0 - much - 0.2, 1.0 - much + 0.2, n) * 0.92 * step(0.02, much)), 0.0, 1.0);
}
"

func _mired(n: Node3D, foot: float, deep: float, much: float) -> void:
	var m := CineKit.shader_mat(MIRED, {"mud": load("res://assets/ground/brown_mud_02_albedo.jpg"), "g": load(GRIME), "foot": foot, "deep": deep, "much": much})
	m.render_priority = -110       # (under the fog)
	for x: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		x.material_overlay = m


## Droids that have lain there since: [which, x, z, yaw].
func _fell_there(list: Array) -> void:
	for e: Array in list:
		var n := wreck(e[0], e[1], e[2], e[3], "")
		n.position.y -= 0.05
		_mired(n, n.position.y + 0.05, 0.16, 0.80)


func _many_of(lots: Dictionary) -> void:
	for piece: String in lots:
		if (lots[piece] as Array).is_empty():
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = TrenchView.mesh(piece)
		mm.instance_count = lots[piece].size()
		for i in lots[piece].size():
			mm.set_instance_transform(i, lots[piece][i])
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(n)


## A wreck that has gone down into the mud, on a slant. hull: what of it stops a
## man and hides him (metres).
func _sunk(file: String, p: Vector2, yaw: float, tilt: Vector3, deep: float, hull: Vector3, node := "") -> void:
	var n := FieldProps.model(file, node, Color("8d8071"))
	if n == null:
		return
	n.basis = Basis(Vector3.UP, deg_to_rad(yaw)) * Basis.from_euler(tilt * PI / 180.0)
	n.position = Vector3(p.x, bare(p.x, p.y) - deep, p.y)
	add_child(n)
	_mired(n, bare(p.x, p.y), 1.1, 0.34)
	solids.add(n.position + Vector3.UP * hull.y * 0.5, hull, yaw, "wreck")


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
	# (theirs are always the same way off, ours are left behind)
	var from := Vector3(randf_range(-62, -48) if behind else maxf(_seen_from.x, -29.0) + randf_range(73, 89), 2.0, randf_range(-24, 24))
	for i in randi_range(1, 3):
		var tw := create_tween()
		tw.tween_interval(i * randf_range(0.18, 0.55))
		tw.tween_callback(func() -> void:
			mist.flash(from + Vector3(randf_range(-6, 6), 0, randf_range(-8, 8)), randf_range(0.7, 1.5), randf_range(0.5, 1.2), MireFog.FAR_FIRE if not behind else Color(0.95, 0.62, 0.34))
			Sfx.play("boom_far", -20.0 + randf_range(-3, 3), 0.1, 0.8, randf_range(0.5, 1.1)))

## The further out, the thicker it gets and the less light there is.
func _closes_in(delta: float) -> void:
	var c := get_viewport().get_camera_3d() if is_inside_tree() else null
	if c == null:
		return
	_seen_from = c.global_position
	var to := smoothstep(-18.0, 62.0, _seen_from.x)
	_out = to if _out < 0.0 else move_toward(_out, to, delta * 0.6)
	var s: Dictionary = SKIES.get(hour, SKIES.night)
	mist.mat.set_shader_parameter("thick", float(s.thick) * lerpf(1.0, 1.4, _out))
	env.fog_depth_end = float(s.fog[1]) * lerpf(1.0, 0.72, _out)
	if hour == "dusk":
		sun.light_energy = float(s.sun_e) * lerpf(1.0, 0.62, _out)
		env.ambient_light_energy = _ambient * lerpf(1.0, 0.80, _out)


func tick(delta: float) -> void:
	super(delta)
	_t += delta
	_closes_in(delta)
	_guns(delta)
	if not lantern.is_empty():
		# (it hangs in the wind a little, and burns unevenly)
		_gutter = lerpf(_gutter, randf_range(-1.0, 1.0), 1.0 - exp(-9.0 * delta))
		(lantern.light as OmniLight3D).light_energy = float(lantern.energy) * (1.0 + 0.10 * _gutter + 0.04 * sin(_t * 1.7))
		(lantern.node as Node3D).rotation = Vector3(0.030 * sin(_t * 0.9), 0.0, 0.045 * sin(_t * 1.13 + 0.6))
	for l: RidgeKit.Lamp in radio.get("lamps", []):
		l.tick(delta)
