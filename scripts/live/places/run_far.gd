class_name RunFar
extends RunPlace
## Command's own trenches, from the wall that fell in over the old mine to the
## barricade the clones hold, at first light. Nobody has lit a lamp in them and
## the droids have most of them.
##
## Letters: t trench, x where the wall fell in, k and K a dugout they left in a
## hurry, f knee-deep in water, a and A the aid post with its two ways in, y
## fallen in behind the last bend.

const PLAN := [
	"                                                                        ",
	"                                                                        ",
	"                                                                        ",
	"                                                                        ",
	"                                                                        ",
	"                                                                        ",
	"                                                                        ",
	"                                                                        ",
	"                                                                        ",
	"                                                                        ",
	"                                                                        ",
	"                      ffffffff                                          ",
	"                      t      f                                          ",
	"                      t      fffftttttttt                               ",
	"                      t                 tttt                            ",
	"                ttttttt                 t  t                            ",
	"                t     t                 t  t                            ",
	"                t     A                 t  t                            ",
	"                t   aaaa                t  t                            ",
	"ttttttttttt     tttAaaaa                t  t                            ",
	"          t     t   aaaa                t  ttt                          ",
	"          t     t                       t    t                          ",
	"          t     t                       t    t                          ",
	"          t     t                       t    t                          ",
	"          t     t                       t    t                          ",
	"       yytttttttt                       t    t                          ",
	"                                        t    t                          ",
	"                                        t  ttt                          ",
	"                                        t  t                            ",
	"                                        t  t                            ",
	"                                        t  t      ttttttttttt           ",
	"                                        tttt      t         t kkk       ",
	"                                        t   tttt  t         tKkkk       ",
	"                                        t   t  t  t         t kkk       ",
	"                                        ttttt  tttt         t           ",
	"                                                            t           ",
	"                                                            tttttttttxx ",
	"                                                                        ",
	"                                                                        ",
	"                                                                        ",
	"                                                                        ",
	"                                                                        ",
]

const AIR := {"look": "dark", "fog_look": "grey", "yaw": 24.0, "pitch": -34.0, "sun_e": 1.1, "ambient": 5.6, "exposure": 1.38, "sun": "c4ccd2", "fill": "6c767e", "haze": "7c8488",
	"tint": "a2a9ae", "gain": 0.62, "fog": [8.0, 70.0, 1.0], "thick": 0.075, "tall": 2.4, "shade": "5c666c", "bright": "9ea6aa", "glow_yaw": 200.0, "near_clear": 1.8}
const SEEN := 34.0
const DEPTH := 0.42              ## metres of water in the flooded stretch
const GUN := Vector2i(40, 17)                       ## the heavy blaster, and it looks down the trench (+z)
const GATE := Vector2i(3, 19)                       ## the barricade
const NEST := Vector2i(5, 25)                       ## where the clones fire along the last bend from
const MAST := Vector2(-58.0, -14.0)
const BAGS_ACROSS := [[Vector2i(14, 25), 0.35], [Vector2i(11, 25), -0.1], [Vector2i(8, 19), 0.3], [Vector2i(6, 19), -0.3]]     ## low walls of bags one can get down behind
const BRIDGES := [Vector2i(31, 13), Vector2i(29, 12), Vector2i(26, 11), Vector2i(23, 11)]

var beds: Array[Transform3D] = []
var hats: Array[Node3D] = []
var gate: Node3D                 ## the piece of the barricade that comes away
var gate_wire: Node3D
var gun: RunRepeater
var flood: SpotLight3D           ## what they put on him
var flood_lens: MeshInstance3D
var mast: Node3D


func _init() -> void:
	super()
	# (Trenches wants that much empty ground past both ends)
	var past := []
	past.resize(Trenches.PAST)
	past.fill(" ".repeat((PLAN[0] as String).length()))
	plan = past + PLAN + past


func build(_words := []) -> void:
	flat = Vector2(90, 60)
	dig(29)
	dug.gentle = true
	dug.span = Vector2(72 * Trenches.CELL + 2.0, 42 * Trenches.CELL + 8.0)
	_holes()
	night_air(AIR)
	RunTimber.darkness(0.30)
	raise_up()
	beyond()
	timber = RunTimber.new()
	add_child(timber)
	_roofs()
	_fallen_wall()
	_left_behind()
	_gun_nest()
	_flooded()
	_aid_post()
	_last_bend()
	_barricade()
	_mast()
	_trees()
	timber.stands()
	RunDress.melt(self, 9.0, still)
	RunDress.out_of_sight(self, SEEN)
	settled()


# ================================================================ earth

func _holes() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 41
	var hole := func(p: Vector2, wide: float, deep: float, dry := 0.62) -> void:
		dug.holes.append({"at": p, "r": wide, "deep": deep, "tile": dug.tile(p.x, p.y), "dry": dry})
	for c: Vector2i in dug.cells:
		match letter(c):
			"k", "K", "a", "A":
				dug.sunk[c] = 0.12
			"f":
				dug.flooded[c] = DEPTH
	var half := dug.span * 0.5
	var left := 100
	for tries in 2600:
		if left == 0:
			break
		var p := Vector2(r.randf_range(-half.x + 3.0, half.x - 3.0), r.randf_range(-half.y + 3.0, half.y - 3.0))
		var wide := lerpf(0.9, 2.5, pow(r.randf(), 1.5))
		if dug.holes.any(func(h: Dictionary) -> bool: return p.distance_to(h.at) < (wide + float(h.r)) * 0.9):
			continue
		var free := p.distance_to(MAST) > 5.0
		for a in 12:
			var q := p + Vector2.from_angle(a * TAU / 12.0) * (wide * 1.15 + 1.2)
			if dug.has(dug.tile(q.x, q.y)) or dug.has(dug.tile(p.x, p.y)):
				free = false
		if free:
			hole.call(p, wide, wide * r.randf_range(0.26, 0.34))
			left -= 1


func _before(v: RunView) -> void:
	for c: Vector2i in dug.cells:
		match letter(c):
			"k", "K", "a", "A":
				v.under[c] = RunDugout.LIT
				v.no_bags[c] = true
				v.no_ducks[c] = true
			"f":
				v.no_bags[c] = true
				v.no_ducks[c] = true
			"x", "y":
				v.no_bags[c] = true
				v.no_ducks[c] = true
				v.bare_walls[c] = true
		if c.x <= GATE.x + 1 and c.y == GATE.y:
			v.no_bags[c] = true


func _roofs() -> void:
	RunDugout.roof(self, tiles("k"), [[Vector2i(61, 32), Vector2i(-1, 0)]], 5)
	RunDugout.roof(self, tiles("a"), [[Vector2i(22, 17), Vector2i(0, -1)], [Vector2i(19, 19), Vector2i(-1, 0)]], 9)


# ================================================================ where he comes out

## Earth and broken planks he has dug his way out of.
func _fallen_wall() -> void:
	RunDugout.heap(self, [Vector2i(69, 36), Vector2i(70, 36)], 2.2, Vector2(-1, 0), 11)
	var d := on_floor(Vector2i(68, 36))
	timber.put(RunTimber.plank(Vector3(1.8, 0.035, 0.22), 81, 0.6), d * Transform3D(Basis(Vector3.UP, 0.5) * Basis(Vector3.BACK, 0.42), Vector3(0.55, 0.42, 0.42)))
	timber.put(RunTimber.plank(Vector3(1.5, 0.035, 0.22), 82, 0.6), d * Transform3D(Basis(Vector3.UP, -0.7) * Basis(Vector3.RIGHT, 0.2), Vector3(-0.1, 0.07, -0.30)))
	timber.put(RunTimber.plank(Vector3(1.2, 0.035, 0.2), 83, 0.7), d * Transform3D(Basis(Vector3.UP, 1.3), Vector3(-0.75, 0.05, 0.25)))
	timber.put(RunTimber.log_(2.1, 0.075, 84), d * Transform3D(Basis(Vector3.BACK, -1.15) * Basis(Vector3.RIGHT, 0.2), Vector3(-0.1, 0.05, -0.48)))


## Helmets nobody has put on, and the room they came out of.
func _left_behind() -> void:
	# 62 to 64 by 31 to 33, the way in at 61, 32
	var a := on_floor(Vector2i(62, 31), Vector2(-0.85, -0.85))
	var size := Vector2(3, 3) * Trenches.CELL
	var n := 0
	for e: Array in [[3.6, 0.60, 0.0], [3.6, size.y - 0.60, 180.0]]:
		var at := a * Transform3D(Basis(Vector3.UP, deg_to_rad(e[2])), Vector3(e[0], 0, e[1]))
		for b in RunDress.bunk(timber, at, [0.36, 1.16], 13 + n):
			beds.append(b)
			RunDress.bedding(self, b, 51 + beds.size(), beds.size() % 3 != 0)
		solids.add(at * Vector3(0, 0.8, 0), Vector3(2.04, 1.6, 0.84), e[2], "wood")
		n += 1
	var st := a * Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(size.x - 0.62, 0.0, size.y * 0.5))
	var stove := RunDress.stove(self, self, st, dug.deep + 0.1)
	RunDress.dim(stove.node)
	(stove.light as Light3D).visible = false
	(stove.hot as ShaderMaterial).set_shader_parameter("power", 0.0)
	spots["stove"] = st
	solids.add(st * Vector3(0, 0.4, 0), Vector3(0.5, 0.8, 0.5), 0.0, "metal")
	var t := a * Transform3D(Basis(Vector3.UP, 0.05), Vector3(1.55, 0, 0.62))
	RunDress.table(timber, t, Vector3(1.1, 0.72, 0.62), 12)
	solids.add(t * Vector3(0, 0.36, 0), Vector3(1.1, 0.72, 0.62), 0.0, "wood")
	mug_at(t * Transform3D(Basis(Vector3.UP, 0.4), Vector3(-0.30, 0.72, 0.08)))
	mug_at(t * Transform3D(Basis(Vector3.UP, 2.2), Vector3(0.18, 0.72, -0.10)))
	RunDress.dim(RunDress.tin(self, self, t * Transform3D(Basis.IDENTITY, Vector3(0.36, 0.72, 0.10))))
	# (one got up quickly)
	RunDress.bench(timber, a * Transform3D(Basis(Vector3.UP, 0.35) * Basis(Vector3.RIGHT, PI * 0.5), Vector3(1.6, 0.16, 1.55)), 1.1)
	var r := RandomNumberGenerator.new()
	r.seed = 33
	# on the lip, on a crate, on the planks
	for e: Array in [[on_wall(Vector2i(64, 36), 2, 2.10, 0.2, -0.26), 0.05], [on_wall(Vector2i(63, 36), 2, 2.12, -0.3, -0.30), -0.06], [on_wall(Vector2i(60, 34), 0, 2.10, 0.1, -0.28), 0.1],
			[on_floor(Vector2i(61, 36), Vector2(0.38, -0.40), 40.0, 0.06), 1.3], [on_floor(Vector2i(57, 30), Vector2(-0.2, 0.42), 120.0, 0.06), 1.45]]:
		var h := helmet((e[0] as Transform3D) * Transform3D(Basis(Vector3.UP, r.randf_range(-0.7, 0.7)) * Basis(Vector3.RIGHT, float(e[1])), Vector3.ZERO))
		if h != null:
			hats.append(h)
	crates(Vector2i(65, 36), Vector2(0.0, 0.47), 2.0)
	crates(Vector2i(60, 33), Vector2(-0.46, 0.1), 91.0, 0.8)
	crates(Vector2i(55, 30), Vector2(0.2, -0.47), 1.0, 0.8)


# ================================================================ what the droids hold

func _gun_nest() -> void:
	var at := on_floor(GUN, Vector2(0.0, 0.2))
	gun = RunRepeater.new(self, at.origin, PI)
	still[gun] = true
	for n: Node in gun.find_children("*", "Node3D", true, false):
		still[n] = true
	# what one gets down behind on the way there
	crates(Vector2i(40, 33), Vector2(-0.60, -0.2), 3.0, 0.95)
	crates(Vector2i(40, 29), Vector2(0.60, 0.0), -4.0, 0.95)
	crates(Vector2i(40, 25), Vector2(-0.60, 0.1), 2.0, 0.95)
	crates(Vector2i(40, 21), Vector2(0.60, 0.0), 5.0, 0.95)
	crates(Vector2i(45, 23), Vector2(-0.44, 0.0), 90.0, 0.8)
	crates(Vector2i(43, 17), Vector2(0.44, 0.2), 88.0, 0.8)
	crates(Vector2i(37, 13), Vector2(0.0, 0.46), 1.0, 0.92)
	crates(Vector2i(34, 13), Vector2(0.0, -0.46), -2.0, 0.92)


## The boards over it, as wide as two men, and what floats about below.
func _flooded() -> void:
	for i in BRIDGES.size():
		var c: Vector2i = BRIDGES[i]
		var along := dug.has(c + Vector2i.LEFT) and dug.has(c + Vector2i.RIGHT)
		var m := dug.mid(c)
		var y := maxf(top(m.x, m.y), dug.deep * 0.0 + bare(m.x, m.y)) + 0.05
		var turned := Basis(Vector3.UP, 0.0 if not along else PI * 0.5)
		for k in 6:
			timber.put(RunTimber.plank(Vector3(2.7, 0.05, 0.22), 91 + (i * 3 + k) % 5, 0.6), Transform3D(turned * Basis(Vector3.UP, 0.02 * ((k * 7 + i) % 3 - 1)), Vector3(m.x, y + 0.004 * (k % 2), m.y) + turned * Vector3(0, 0, (k - 2.5) * 0.235)))
		for s: float in [-0.45, 0.45]:
			timber.put(RunTimber.log_(2.6, 0.06, 95 + k_of(i, s)), Transform3D(turned * Basis(Vector3.BACK, PI * 0.5), Vector3(m.x, y - 0.075, m.y) + turned * Vector3(1.3, 0, s)))
		solids.add(Vector3(m.x, y, m.y), Vector3(2.7, 0.16, 1.45), 0.0 if not along else 90.0, "bridge", false, true)
	var r := RandomNumberGenerator.new()
	r.seed = 77
	for c: Vector2i in [Vector2i(32, 13), Vector2i(28, 11), Vector2i(24, 11)]:
		var m := dug.mid(c)
		var top_ := Vector3(m.x + r.randf_range(-0.3, 0.3), deck(m.x, m.y) + DEPTH - 0.02, m.y + r.randf_range(-0.3, 0.3))
		timber.put(RunTimber.plank(Vector3(1.3, 0.035, 0.2), 98, 0.8), Transform3D(Basis(Vector3.UP, r.randf() * TAU) * Basis(Vector3.RIGHT, 0.05), top_))


static func k_of(i: int, s: float) -> int:
	return i + (3 if s > 0.0 else 0)


func _aid_post() -> void:
	# 20 to 23 by 18 to 20, the ways in at 22, 17 and 19, 19
	var a := on_floor(Vector2i(20, 18), Vector2(-0.85, -0.85))
	var size := Vector2(4, 3) * Trenches.CELL
	for e: Array in [[5.6, 1.15, 90.0], [5.6, 3.55, 90.0]]:
		var cot := a * Transform3D(Basis(Vector3.UP, deg_to_rad(e[2])), Vector3(e[0], 0, e[1]))
		for b in RunDress.bunk(timber, cot, [0.42], 15):
			beds.append(b)
			RunDress.bedding(self, b, 71 + int(e[1]), false)
		solids.add(cot * Vector3(0, 0.3, 0), Vector3(2.04, 0.6, 0.84), e[2], "wood")
	var t := a * Transform3D(Basis.IDENTITY, Vector3(2.6, 0, size.y - 0.46))
	RunDress.table(timber, t, Vector3(1.6, 0.80, 0.60), 8)
	solids.add(t * Vector3(0, 0.40, 0), Vector3(1.6, 0.80, 0.60), 0.0, "table")
	var sh := a * Transform3D(Basis.IDENTITY, Vector3(1.35, 0, 0.30))
	RunDress.shelf(timber, sh, 1.3, [0.5, 0.95, 1.40])
	solids.add(sh * Vector3(0, 0.8, 0), Vector3(1.3, 1.6, 0.26), 0.0, "wood")
	spots["bandages"] = sh * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.963, 0.02))
	for i in 7:
		if i != 2:
			roll(sh * Transform3D(Basis(Vector3.UP, 0.5 * i), Vector3(-0.48 + 0.155 * i, 0.963 if i < 5 else 0.513, 0.02)), true)
	for i in 6:
		RunDress.dim(RunDress.tin(self, self, sh * Transform3D(Basis(Vector3.UP, i), Vector3(-0.45 + 0.17 * i, 1.413, 0.0)), 0.038, 0.10 + 0.02 * (i % 2)))
	thing_at("field/camp.glb", "AidCart", a * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0.62, 0, size.y - 0.75)), 0.85)
	solids.add(a * Vector3(0.62, 0.4, size.y - 0.75), Vector3(0.62, 0.9, 1.1), 0.0, "metal")
	var over := lamp(a * Vector3(3.2, 1.86, 2.4), 2.2, 7.5, true)
	(over.light as Light3D).light_color = Color("ffe0ba")
	(over.back as Light3D).light_color = Color("e8c39c")


## Straight at the clones: whoever puts his head up here gets it from them.
func _last_bend() -> void:
	RunDugout.heap(self, [Vector2i(8, 25), Vector2i(7, 25)], 1.15, Vector2(1, 0), 14)
	for e: Array in BAGS_ACROSS:
		_bags_across(e[0], e[1])
	crates(Vector2i(12, 25), Vector2(0.0, -0.45), 1.0, 0.92)
	crates(Vector2i(10, 21), Vector2(-0.44, 0.0), 90.0, 0.92)
	# their nest: bags in a ring on the ground
	var m := dug.mid(NEST)
	for k in 7:
		var a := -0.9 + k * 0.3
		var p := m + Vector2(cos(a), sin(a)) * 1.35
		for row in 3:
			_bag(Vector3(p.x, top(p.x, p.y) + 0.10 + row * 0.19, p.y), a + PI * 0.5 + 0.04 * ((k + row) % 3 - 1), 0.12 * (row % 2))
	solids.add(Vector3(m.x + 1.2, top(m.x + 1.2, m.y) + 0.33, m.y), Vector3(0.5, 0.75, 2.4), 0.0, "bags", true, true)


## Where the rifles are in it.
func nest() -> Vector3:
	var m := dug.mid(NEST)
	return Vector3(m.x + 1.55, top(m.x + 1.2, m.y) + 0.82, m.y)


func _bags_across(c: Vector2i, off: float) -> void:
	var at := on_floor(c, Vector2(off, 0.0))
	for row in 5:
		for k in 2:
			_bag(at.origin + Vector3(0.02 * ((row * 5 + k) % 3 - 1), 0.09 + row * 0.185, -0.70 + k * 0.47 + 0.07 * (row % 2)), PI * 0.5 + 0.05 * ((row + k * 2) % 3 - 1), 0.0)
	# (one gets by on the side)
	cover("bags", at.origin + Vector3(0, 0, -0.42), Vector3(0.42, 0.95, 1.02), 0.0)


func _bag(p: Vector3, yaw: float, aside: float) -> void:
	if _one_bag == null:
		_one_bag = _bag_mesh()
	var m := MeshInstance3D.new()
	m.mesh = _one_bag
	add_child(m)
	m.transform = Transform3D(Basis(Vector3.UP, yaw), p + Vector3(cos(yaw), 0, -sin(yaw)) * aside)


var _one_bag: Mesh

## A filled bag: a cushion that sags at its ends.
func _bag_mesh() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const U := 18
	const V := 12
	for j in V + 1:
		for i in U + 1:
			var a := i * TAU / U
			var b := (j / float(V) - 0.5) * PI
			var s := func(v: float, e: float) -> float: return signf(v) * pow(absf(v), e)
			var p := Vector3(s.call(sin(b), 0.55) * 0.27, s.call(cos(b), 0.45) * s.call(sin(a), 0.7) * 0.105, s.call(cos(b), 0.45) * s.call(cos(a), 0.6) * 0.155)
			p.y -= 0.018 * absf(p.x) / 0.27
			st.set_uv(Vector2(p.x * 2.2 + 0.5, a / TAU))
			st.set_smooth_group(0)
			st.add_vertex(p)
	for j in V:
		for i in U:
			var k := j * (U + 1) + i
			for x: int in [k, k + U + 1, k + 1, k + 1, k + U + 1, k + U + 2]:
				st.add_index(x)
	st.generate_normals()
	st.generate_tangents()
	var mesh := st.commit()
	mesh.surface_set_material(0, _sacking())
	return mesh


func _sacking() -> Material:
	var from := TrenchView.mesh("bags_a") if TrenchView.BAGS.has("bags_a") else TrenchView.mesh(TrenchView.BAGS[0])
	return from.surface_get_material(0)


# ================================================================ where the clones are

## Across the trench: bags on one side, on the other a piece of sheet iron
## nailed to planks that two men can drag back. Their own side of it is -x.
func _barricade() -> void:
	var at := on_floor(GATE)
	var iron := TrenchView.skin("trench_iron")
	# the bags, two deep, a little lower where they shoot over them
	for row in 7:
		for k in 5:
			var z := -0.70 + 0.155 * k + 0.04 * (row % 2)
			if row == 6 and k in [1, 2]:
				continue
			_bag(at * Vector3(-0.17 if k % 2 == 0 else 0.17, 0.09 + row * 0.185, z), 0.06 * ((row + k * 2) % 3 - 1), 0.0)
	for e: Array in [[-0.32, 0.0, 1.72, 85], [0.76, 0.05, 1.60, 86]]:
		timber.put(RunTimber.log_(float(e[2]), 0.07, int(e[3])), at * Transform3D(Basis(Vector3.BACK, 0.03), Vector3(0.36, -0.05, e[0])))
	timber.put(RunTimber.plank(Vector3(1.9, 0.045, 0.19), 87, 0.6), at * Transform3D(Basis(Vector3.UP, PI * 0.5) * Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.45, 0.24, 0.0)))
	# the piece that comes away
	gate = Node3D.new()
	add_child(gate)
	gate.transform = at * Transform3D(Basis.IDENTITY, Vector3(0.30, 0.0, 0.24))
	still[gate] = true
	var wave := func(u: float, v: float) -> Vector3:
		var x := 0.014 * sin(u * TAU * 11.0) + 0.05 * pow(v, 6.0) * (0.4 + u) - 0.03 * sin(v * 3.0 + u * 2.0)
		return Vector3(x, 0.04 + v * (1.42 + 0.05 * sin(u * 9.0)), (u - 0.5) * 0.98)
	gate.add_child(RunDress.sheet(66, 10, wave, iron, Vector2(1.0, 1.4)))
	for e: Array in [[0.30, 0.0, 1.04], [0.98, 0.05, 1.10]]:
		_board(gate, Vector3(-0.05, float(e[0]), 0.0), Basis(Vector3.UP, PI * 0.5) * Basis(Vector3.BACK, float(e[1])) * Basis(Vector3.RIGHT, PI * 0.5), Vector3(float(e[2]), 0.035, 0.17), 88)
	_board(gate, Vector3(-0.09, 0.64, 0.0), Basis(Vector3.UP, PI * 0.5) * Basis(Vector3.BACK, 0.66) * Basis(Vector3.RIGHT, PI * 0.5), Vector3(1.16, 0.035, 0.14), 89)
	# where bolts went into it
	var black := StandardMaterial3D.new()
	black.albedo_color = Color(0.012, 0.010, 0.009)
	black.roughness = 1.0
	var r := RandomNumberGenerator.new()
	r.seed = 6
	for i in 9:
		var d := MeshInstance3D.new()
		d.mesh = _burn_mesh(r.randf_range(0.035, 0.075), r)
		d.material_override = black
		gate.add_child(d)
		d.transform = Transform3D(Basis(Vector3.UP, PI * 0.5) * Basis(Vector3.BACK, r.randf() * TAU), Vector3(0.034, r.randf_range(0.25, 1.32), r.randf_range(-0.42, 0.42)))
	for n: Node in gate.find_children("*", "Node3D", true, false):
		still[n] = true
	# wire over the bags, and what they stand on behind them
	var w := TrenchView.one("wire_a")
	add_child(w)
	w.transform = at * Transform3D(Basis(Vector3.UP, PI * 0.5) * Basis.from_scale(Vector3(0.30, 0.34, 0.34)), Vector3(0.16, 1.26, -0.62))
	gate_wire = TrenchView.one("wire_a")
	gate.add_child(gate_wire)
	wire_down(0.0)
	thing_at("field/half_wood_crates.glb", "", at * Transform3D(Basis(Vector3.UP, PI * 0.5 - 0.02), Vector3(-0.95, -0.04, -0.42)), 0.30, 1.0)
	solids.add(at.origin + Vector3(0.0, 0.65, -0.55), Vector3(0.9, 1.3, 0.62), 0.0, "bags", true, true)
	gate_stands(true)
	spots["over"] = at * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-0.95, 0.27, -0.42))
	var by := Vector2(at.origin.x - 0.7, at.origin.z - 1.75)
	spots["by"] = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(by.x, top(by.x, by.y), by.y))
	spots["asks"] = at * Transform3D(Basis.IDENTITY, Vector3(2.6, 0.0, 0.05))
	_floodlight(at)


## The wire on that piece, and how far something lying on it presses it down.
func wire_down(k: float) -> void:
	gate_wire.transform = Transform3D(Basis(Vector3.UP, PI * 0.5) * Basis.from_scale(Vector3(0.27, lerpf(0.34, 0.07, k), lerpf(0.34, 0.42, k))), Vector3(-0.12, lerpf(1.26, 1.40, k), 0.0))


## Is that piece still in its place?
func gate_stands(yes: bool) -> void:
	solids.drop("gate")
	var at := on_floor(GATE)
	if yes:
		solids.add(at.origin + Vector3(0.12, 0.70, 0.26), Vector3(0.55, 1.4, 1.05), 0.0, "gate", true, true)
	if ways != null:
		ways.again(at.origin)


## How far it is open: it swings back on its outer edge until it stands along the wall.
func gate_at(k: float) -> void:
	var at := on_floor(GATE)
	var edge := Vector3(0.30, 0.0, 0.74)
	var lift := 0.05 * sin(clampf(k, 0.0, 1.0) * PI)
	gate.transform = at * Transform3D(Basis.IDENTITY, edge + Vector3(-0.10 * k, lift, 0.0)) * Transform3D(Basis(Vector3.UP, -1.50 * k), Vector3(0, 0, -0.50))


## The one that comes on: up on the ground beside them, and it looks down the trench.
func _floodlight(at: Transform3D) -> void:
	var p := Vector2(at.origin.x - 2.6, at.origin.z - 1.75)
	var n := thing_at("field/floodlights.glb", "StandSingle", Transform3D(Basis(Vector3.UP, 0.0), Vector3(p.x, top(p.x, p.y) - 0.05, p.y)), 0.95, 1.0)
	n.rotation.y = -0.38
	still[n] = true
	flood = SpotLight3D.new()
	add_child(flood)
	flood.position = Vector3(p.x + 0.45, top(p.x, p.y) + 1.35, p.y + 0.15)
	flood.light_color = Color("e8eefc")
	flood.spot_range = 15.0
	flood.spot_angle = 15.0
	flood.spot_attenuation = 0.7
	flood.spot_angle_attenuation = 0.6
	flood.light_specular = 0.4
	flood.light_energy = 0.0
	flood.visible = false
	flood_lens = CineKit.glow(1.1, Color("dfe8ff"), 1.0)
	add_child(flood_lens)
	flood_lens.position = flood.position
	flood_lens.visible = false


## 0 to 1, and where it looks.
func flooded_with(k: float, to: Vector3) -> void:
	flood.visible = k > 0.01
	flood_lens.visible = flood.visible
	flood.light_energy = 14.0 * k
	CineKit.set_power(flood_lens, k)
	flood.look_at(to, Vector3.UP)


func _board(up: Node3D, at: Vector3, turn: Basis, size: Vector3, seed_v: int) -> void:
	var m := MeshInstance3D.new()
	m.mesh = RunTimber.plank(size, seed_v, 0.6)
	up.add_child(m)
	m.transform = Transform3D(turn, at)


static func _burn_mesh(wide: float, r: RandomNumberGenerator) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rim := []
	for i in 11:
		var a := TAU * i / 11.0
		rim.append(Vector3(cos(a), sin(a), 0) * wide * r.randf_range(0.6, 1.15))
	for i in 11:
		for p: Vector3 in [Vector3.ZERO, rim[(i + 1) % 11], rim[i]]:
			st.set_normal(Vector3.BACK)
			st.add_vertex(p)
	return st.commit()


## The lamp that should have been burning: they have tied a rag over it.
func _mast() -> void:
	mast = Node3D.new()
	add_child(mast)
	mast.position = Vector3(MAST.x, top(MAST.x, MAST.y) - 0.2, MAST.y)
	const HIGH := 13.0
	const STEPS := 9
	var steel := LiveSet.worn(Color("2a2d30"), 0.6, 0.9, 0.7, 0.2, 0.0)
	var leg := func(i: int, y: float) -> Vector3:
		var a := TAU * i / 3.0 + 0.3
		return Vector3(cos(a), 0, sin(a)) * lerpf(0.85, 0.20, y / HIGH) + Vector3(0, y, 0)
	for i in 3:
		rod(leg.call(i, 0.0), leg.call(i, HIGH), 0.045, steel, mast)
		for k in STEPS:
			var y0 := HIGH * k / STEPS
			var y1 := HIGH * (k + 1) / STEPS
			rod(leg.call(i, y0), leg.call((i + 1) % 3, y1), 0.018, steel, mast)
			rod(leg.call(i, y1), leg.call((i + 1) % 3, y1), 0.018, steel, mast)
	lathe([[0.0, HIGH + 0.05], [0.42, HIGH + 0.05], [0.42, HIGH + 0.12], [0.0, HIGH + 0.12]], steel, Vector3.ZERO, 0.0, 360.0, 20, mast)
	lathe([[0.0, HIGH + 0.98], [0.20, HIGH + 0.95], [0.33, HIGH + 0.80], [0.36, HIGH + 0.55], [0.31, HIGH + 0.30], [0.22, HIGH + 0.24], [0.33, HIGH + 0.05], [0.36, HIGH - 0.12]], RunDress.cloth(Vector3(0.20, 0.19, 0.16), 0.0, 1.0, 3.0), Vector3.ZERO, 0.0, 360.0, 17, mast)
	var guy := LiveSet.worn(Color("1c1b19"), 0.2, 0.8, 0.8, 0.1, 0.0)
	for i in 3:
		var a := TAU * i / 3.0 + 1.3
		var q := Vector2(MAST.x + cos(a) * 5.5, MAST.y + sin(a) * 5.5)
		cable([leg.call(i, HIGH * 0.72), Vector3(cos(a) * 2.6, HIGH * 0.36, sin(a) * 2.6), Vector3(cos(a) * 5.5, top(q.x, q.y) - mast.position.y, sin(a) * 5.5)], 0.012, guy, mast)
	for n: Node in mast.find_children("*", "GeometryInstance3D", true, false):
		n.set_meta("far", true)
		still[n] = true


func _trees() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 53
	var kinds := ["trunk_mid", "trunk_thin", "trunk_low", "trunk_high", "trunk_snapped", "trunk_lean", "trunk_stub"]
	var put := []
	var half := dug.span * 0.5
	for tries in 700:
		if put.size() >= 26:
			break
		var p := Vector2(r.randf_range(-half.x + 2.0, half.x - 2.0), r.randf_range(-half.y + 2.0, half.y - 2.0))
		if p.distance_to(MAST) < 7.0 or dug.out_of(p.x, p.y) < 2.6 or put.any(func(q: Vector2) -> bool: return q.distance_to(p) < 9.0):
			continue
		if dug.holes.any(func(h: Dictionary) -> bool: return p.distance_to(h.at) < float(h.r) * 0.8):
			continue
		put.append(p)
		trunk(kinds[r.randi() % kinds.size()], p, r.randf() * TAU, r.randf_range(0.9, 1.15))
