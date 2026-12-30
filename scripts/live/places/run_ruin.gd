class_name RunRuin
extends RunPlace
## The trench behind the ridge, the night after everybody in it was killed: its
## front line in six bays with the ladders for the attack still up, the dugouts
## they lived in, the way round behind it, and the plain to the west of it with
## a hollow where the old mine begins.
##
## Letters: t trench, b and B where the ridge party sleeps (and its way in), w
## the watch, k and K the cookhouse, e and E a dugout that fell in, a and A the
## aid post, s and S the sentry post at the back, c and C the command dugout, p
## the pit behind it, r the way to it that is blocked, m and M the mine.

const PLAN := [
	"                              M              t      ",
	"                              M              t      ",
	"                              M              t      ",
	"                              m              t      ",
	"                                             t      ",
	"                                          tttt      ",
	"                                     bbbb t         ",
	"                                     bbbbBt         ",
	"                                     bbbb tttt      ",
	"                                             t      ",
	"                                             t      ",
	"                                             t      ",
	"                                 cccc        t      ",
	"                               pCcccc    ttttt      ",
	"                                 ccccrrrrttt        ",
	"                                 cccc    ttt        ",
	"                                         ttt        ",
	"                                         ttt        ",
	"                                         ttt        ",
	"                                       tttttttt     ",
	"                                       t      t     ",
	"                                       t      t     ",
	"                                   ttttt      tw    ",
	"                                   t  t       t     ",
	"                                   t  t    tttt     ",
	"                                   t  t    t        ",
	"                                   t  t    t        ",
	"                              ttttttttt    ttttt    ",
	"                              t                t    ",
	"                              t                t    ",
	"                              t                t    ",
	"                              tttt             t    ",
	"                                 t             t    ",
	"                                 t          tttt    ",
	"                                 t          t       ",
	"                                 t          t       ",
	"                                 t          tttt    ",
	"                              ttttt            t    ",
	"                              t   t            t    ",
	"                              t   ttttt        t    ",
	"                            sSt       t        t    ",
	"                              t       t    ttttt    ",
	"                              t       t    t        ",
	"                              tt      ttt  t        ",
	"                               t      ttt  t        ",
	"                               t kkkkKtttttt        ",
	"                               tKkkkk               ",
	"                               t kkkk               ",
	"                               t                    ",
	"                           eeeEt aaa                ",
	"                               tAaaa                ",
	"                                                    ",
]

const HOUR := {"thick": 0.12, "tall": 2.6, "ambient": 3.6, "sun": 1.8}
const SEEN := 24.0                                  ## metres: what is further off is all fog
const ROOMS := [["b", "B", Vector2i(1, 0)], ["k", "K", Vector2i.ZERO], ["a", "A", Vector2i(-1, 0)], ["s", "S", Vector2i(1, 0)], ["c", "C", Vector2i(-1, 0)]]
## number -> where it stands, always at the front wall
const LADDERS := {12: Vector2i(45, -7), 11: Vector2i(45, -5), 10: Vector2i(45, 0), 9: Vector2i(45, 1), 8: Vector2i(45, 3), 7: Vector2i(43, 5), 6: Vector2i(43, 6), 5: Vector2i(43, 8), 4: Vector2i(43, 9),
	3: Vector2i(46, 12), 2: Vector2i(47, 21), 1: Vector2i(47, 30)}
## Where he comes in: no sandbags there.
const GAP := Vector2i(45, -6)
## The dead, all at the front wall: tile, how far along the wall from its middle,
## which of the poses (data/run_fallen.json), and what he has on him, if anything.
const DEAD := [
	[Vector2i(45, -5), 0.2, 0], [Vector2i(45, -4), 0.5, 1], [Vector2i(45, -1), 0.0, 2], [Vector2i(45, 0), 0.7, 3], [Vector2i(45, 2), 0.0, 4], [Vector2i(45, 3), 0.8, 5],
	[Vector2i(43, 5), 0.8, 6], [Vector2i(43, 7), -0.1, 7], [Vector2i(43, 7), 0.9, 8, "packed"], [Vector2i(43, 8), 0.7, 9],
	[Vector2i(46, 10), 0.2, 10], [Vector2i(46, 11), 0.4, 11], [Vector2i(47, 13), 0.1, 12], [Vector2i(46, 14), 0.3, 13],
	[Vector2i(47, 18), 0.4, 14, "packed"], [Vector2i(47, 19), 0.8, 15], [Vector2i(47, 21), 0.75, 16, "glasses"], [Vector2i(47, 23), 0.0, 17],
	[Vector2i(44, 25), 0.3, 18], [Vector2i(47, 27), 0.4, 19], [Vector2i(47, 28), 0.7, 20], [Vector2i(47, 31), 0.0, 21], [Vector2i(47, 31), 0.9, 22],
	[Vector2i(43, 33), 0.4, 23], [Vector2i(43, 35), 0.1, 24]]
const HOLE := Vector2(4.4, -15.6)                   ## where Rook gets down when he tries to cross
const MINE := Vector2i(30, -7)
## Lanterns: where, which wall (a side of the tile), how bright, how far
const LANTERNS := [[Vector2i(45, -6), 0, 1.4, 7.5], [Vector2i(42, -3), 0, 1.5, 7.5], [Vector2i(45, 2), 0, 1.2, 7.0], [Vector2i(41, 6), 0, 2.0, 9.5], [Vector2i(46, 14), 0, 1.1, 6.5], [Vector2i(47, 20), 0, 1.2, 7.0],
	[Vector2i(44, 26), 0, 1.1, 6.5], [Vector2i(47, 29), 0, 1.6, 8.0], [Vector2i(43, 34), 0, 1.2, 7.0], [Vector2i(39, 34), 2, 1.8, 8.5], [Vector2i(31, 39), 1, 1.4, 7.0], [Vector2i(30, 33), 0, 1.4, 7.5], [Vector2i(33, 25), 1, 1.4, 7.5],
	[Vector2i(30, 20), 0, 1.4, 7.5], [Vector2i(38, 32), 1, 1.1, 6.5], [Vector2i(35, 16), 0, 1.2, 7.0], [Vector2i(38, 15), 1, 1.2, 7.0]]

var beds: Array[Transform3D] = []
var hats: Array[Node3D] = []
var barrier: Node3D                      ## wire across the way west out of the third bay
var rifles: Node3D                       ## the heap the droids have made


func _init() -> void:
	super()
	plan = PLAN


func build(_words := []) -> void:
	flat = Vector2(64, 64)
	dig(23)
	dug.gentle = true
	_holes()
	var s: Dictionary = (load("res://scripts/live/places/ridge.gd") as GDScript).get_script_constant_map().SKIES.late.duplicate()
	s.thick = HOUR.thick
	s.tall = HOUR.tall
	s.ambient *= HOUR.ambient
	s.sun_e *= HOUR.sun
	night_air(s)
	RunTimber.darkness(0.07)
	raise_up()
	beyond()
	timber = RunTimber.new()
	add_child(timber)
	_roofs()
	_ladders()
	_lanterns()
	_ridge_party()
	_cookhouse()
	_aid_post()
	_sentry_post()
	_command()
	_mine_mouth()
	_fallen_in()
	_about()
	_outside()
	timber.stands()
	_barrier()
	RunDress.melt(self, 9.0, still)
	_dead()
	RunDress.out_of_sight(self, SEEN)
	settled()


# ================================================================ earth

func _holes() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 17
	var hole := func(p: Vector2, wide: float, deep: float, dry := 0.62) -> void:
		dug.holes.append({"at": p, "r": wide, "deep": deep, "tile": dug.tile(p.x, p.y), "dry": dry})
	hole.call(HOLE, 2.7, 1.2)
	hole.call(dug.mid(Vector2i(30, -5)) + Vector2(0.0, 0.3), 5.4, 1.95, 1.2)
	for c: Vector2i in dug.cells:
		if letter(c) in ["b", "B", "k", "K", "a", "A", "s", "S", "c", "C"]:
			dug.sunk[c] = 0.12
	var keep := [[HOLE, 5.2], [dug.mid(Vector2i(30, -6)), 6.4], [dug.mid(Vector2i(31, 4)), 2.6]]
	var left := 74
	for tries in 1600:
		if left == 0:
			break
		var p := Vector2(r.randf_range(-43, 43), r.randf_range(-43, 43))
		var wide := lerpf(0.9, 2.5, pow(r.randf(), 1.5))
		if p.x > 12.0 and r.randf() < 0.5:
			continue
		# (they have trodden it flat where they march)
		if p.x < HOLE.x - 3.4 and p.x > HOLE.x - 16.0 and absf(p.y - HOLE.y) < 30.0:
			continue
		if keep.any(func(k: Array) -> bool: return p.distance_to(k[0]) < float(k[1]) + wide * 0.5):
			continue
		if dug.holes.any(func(h: Dictionary) -> bool: return p.distance_to(h.at) < (wide + float(h.r)) * 0.9):
			continue
		# (none into a trench or a roof)
		var free := true
		for a in 12:
			var q := p + Vector2.from_angle(a * TAU / 12.0) * (wide * 1.15 + 1.0)
			if dug.has(dug.tile(q.x, q.y)) or dug.has(dug.tile(p.x, p.y)):
				free = false
		if free:
			hole.call(p, wide, wide * r.randf_range(0.26, 0.34))
			left -= 1


func _before(v: RunView) -> void:
	v.no_bags[GAP] = true
	for c: Vector2i in dug.cells:
		if letter(c) in ["b", "B", "k", "K", "a", "A", "s", "S", "c", "C", "M", "e", "E"]:
			v.under[c] = RunDugout.LIT if letter(c) != "M" else 0.07
			v.no_bags[c] = true
			v.no_ducks[c] = true
		elif letter(c) in ["r", "m", "p"]:
			v.no_bags[c] = true
			if letter(c) == "m":
				v.bare_walls[c] = true
				v.no_ducks[c] = true


func _roofs() -> void:
	for e: Array in ROOMS:
		var doors := []
		for c in tiles(e[1]):
			doors.append([c, e[2] if e[2] != Vector2i.ZERO else (Vector2i(1, 0) if c.x > 35 else Vector2i(-1, 0))])
		# (a room with a door has no cloth in its doorway)
		RunDugout.roof(self, tiles(e[0]), doors, 3 + doors.size() + String(e[0]).unicode_at(0), e[0] != "b")


# ================================================================ the wall

func _ladders() -> void:
	for n: int in LADDERS:
		var c: Vector2i = LADDERS[n]
		var side := 1
		var aside := 0.16 * ((n * 5) % 3 - 1)
		var at := on_wall(c, side, -0.05, aside, 0.05 + sin(LEANS) * LONG * 0.86)
		var m := MeshInstance3D.new()
		m.mesh = RunDress.ladder(LONG, 3 + n % 3)
		add_child(m)
		m.transform = at * Transform3D(Basis(Vector3.RIGHT, -LEANS), Vector3.ZERO)
		ladder[n] = {"node": m, "foot": at.origin, "tile": c, "at": m.transform}
		if n == 4:
			still[m] = true
		var b := on_wall(c, side, 1.42, aside + 0.52, -0.02)
		timber.put(RunTimber.plank(Vector3(0.30, 0.024, 0.22), 141 + n % 3, 0.2), b * Transform3D(Basis(Vector3.BACK, 0.04 * ((n * 3) % 5 - 2)) * Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO))
		var fig := RunDress.chalk(str(n), 0.135, n)
		add_child(fig)
		fig.transform = b * Transform3D(Basis(Vector3.BACK, 0.04 * ((n * 3) % 5 - 2)), Vector3(0, 0, 0.0145))


func _lanterns() -> void:
	hang(LANTERNS)


# ================================================================ rooms

func _ridge_party() -> void:
	# the room: 37 to 40 by -3 to -1, the way in at 41, -2
	var a := on_floor(Vector2i(37, -3), Vector2(-0.85, -0.85))
	var size := Vector2(4, 3) * Trenches.CELL
	var n := 0
	for e: Array in [[1.24, 0.60, 0.0], [3.42, 0.60, 0.0], [1.24, size.y - 0.60, 180.0], [3.42, size.y - 0.60, 180.0]]:
		var at := a * Transform3D(Basis(Vector3.UP, deg_to_rad(e[2])), Vector3(e[0], 0, e[1]))
		for b in RunDress.bunk(timber, at, [0.36, 1.16], 3 + n):
			beds.append(b)
			RunDress.bedding(self, b, 11 + beds.size())
		solids.add(at * Vector3(0, 0.8, 0), Vector3(2.04, 1.6, 0.84), e[2], "wood")
		n += 1
	var st := a * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0.62, 0.0, size.y * 0.5))
	var stove := RunDress.stove(self, self, st, dug.deep + 0.1)
	RunDress.dim(stove.node)
	spots["stove"] = st
	solids.add(st * Vector3(0, 0.4, 0), Vector3(0.5, 0.8, 0.5), 0.0, "metal")
	var t := a * Transform3D(Basis(Vector3.UP, 0.06), Vector3(5.72, 0, 0.62))
	RunDress.table(timber, t, Vector3(1.0, 0.72, 0.62), 2)
	solids.add(t * Vector3(0, 0.36, 0), Vector3(1.0, 0.72, 0.62), 0.0, "wood")
	mug_at(t * Transform3D(Basis(Vector3.UP, 0.6), Vector3(-0.36, 0.72, 0.13)))
	mug_at(t * Transform3D(Basis(Vector3.UP, 2.6), Vector3(0.24, 0.72, -0.14)))
	RunDress.dim(RunDress.tin(self, self, t * Transform3D(Basis.IDENTITY, Vector3(0.37, 0.72, 0.08))))
	helmet(t * Transform3D(Basis(Vector3.UP, 0.5), Vector3(-0.06, 0.72, 0.02)), RunDugout.LIT * 1.4)
	RunDress.bench(timber, a * Transform3D(Basis(Vector3.UP, 0.03), Vector3(5.70, 0, size.y - 0.42)), 1.3)
	lamp(a * Vector3(3.6, 1.86, size.y * 0.5), 1.5, 7.0, true)
	# hung on the post to the left of the way in, and open into it
	spots["door"] = on_floor(Vector2i(41, -2), Vector2(0.60, 0.055), 90.0)


func _cookhouse() -> void:
	# 33 to 36 by 36 to 38, the ways in at 37, 36 and 32, 37
	var a := on_floor(Vector2i(33, 36), Vector2(-0.85, -0.85))
	var size := Vector2(4, 3) * Trenches.CELL
	var st := a * Transform3D(Basis(Vector3.UP, PI), Vector3(2.0, 0, size.y - 0.55))
	var stove := RunDress.stove(self, self, st, dug.deep + 0.1)
	RunDress.dim(stove.node)
	(stove.light as Light3D).visible = false
	(stove.hot as ShaderMaterial).set_shader_parameter("power", 0.05)
	solids.add(st * Vector3(0, 0.4, 0), Vector3(0.5, 0.8, 0.5), 0.0, "metal")
	# the counter with what they cooked for the whole line, and a table down the middle
	var c := a * Transform3D(Basis.IDENTITY, Vector3(4.6, 0, size.y - 0.50))
	RunDress.table(timber, c, Vector3(2.2, 0.84, 0.62), 4)
	solids.add(c * Vector3(0, 0.42, 0), Vector3(2.2, 0.84, 0.62), 0.0, "wood")
	var r := RandomNumberGenerator.new()
	r.seed = 6
	for i in 9:
		RunDress.dim(RunDress.tin(self, self, c * Transform3D(Basis(Vector3.UP, r.randf() * TAU), Vector3(-0.85 + (i % 5) * 0.17 + r.randf_range(-0.02, 0.02), 0.84, -0.10 + 0.17 * (i / 5) + r.randf_range(-0.02, 0.02)))))
	for i in 5:
		mug_at(c * Transform3D(Basis(Vector3.UP, r.randf() * TAU), Vector3(0.25 + i * 0.13, 0.84, 0.12 + r.randf_range(-0.05, 0.05))))
	var t := a * Transform3D(Basis.IDENTITY, Vector3(3.5, 0, 1.62))
	RunDress.table(timber, t, Vector3(2.4, 0.74, 0.72), 7)
	solids.add(t * Vector3(0, 0.37, 0), Vector3(2.4, 0.74, 0.72), 0.0, "table")
	spots["table"] = t
	for s: float in [-1.0, 1.0]:
		RunDress.bench(timber, t * Transform3D(Basis(Vector3.UP, 0.02 * s), Vector3(0.1 * s, 0, s * 0.66)), 2.1)
	for i in 4:
		var h := helmet(t * Transform3D(Basis(Vector3.UP, 0.7 + i * 1.3), Vector3(-0.85 + i * 0.52, 0.74, 0.05 * (i % 2))), RunDugout.LIT)
		if h != null:
			hats.append(h)
	var sh := a * Transform3D(Basis.IDENTITY, Vector3(5.6, 0, 0.36))
	RunDress.shelf(timber, sh, 1.3, [0.45, 0.85, 1.25])
	solids.add(sh * Vector3(0, 0.8, 0), Vector3(1.3, 1.6, 0.26), 0.0, "wood")
	for i in 13:
		RunDress.dim(RunDress.tin(self, self, sh * Transform3D(Basis(Vector3.UP, r.randf() * TAU), Vector3(r.randf_range(-0.05, 0.05) + (i % 5 - 2) * 0.22, [0.463, 0.863, 1.263][i / 5], r.randf_range(-0.04, 0.04))), r.randf_range(0.034, 0.045), r.randf_range(0.08, 0.13)))
	thing_at("field/half_wood_crates.glb", "", a * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0.42, -0.03, 0.9)), 0.8)
	solids.add(a * Vector3(0.42, 0.45, 0.9), Vector3(0.52, 0.9, 1.25), 0.0, "crate")
	lamp(a * Vector3(3.5, 1.84, 1.6), 1.6, 7.5, true)
	lamp(a * Vector3(5.6, 1.84, size.y - 0.8), 0.7, 4.0, false)


func _aid_post() -> void:
	# 33 to 35 by 40 to 41, the way in at 32, 41
	var a := on_floor(Vector2i(33, 40), Vector2(-0.85, -0.85))
	var size := Vector2(3, 2) * Trenches.CELL
	var cot := a * Transform3D(Basis.IDENTITY, Vector3(3.6, 0, 0.55))
	for b in RunDress.bunk(timber, cot, [0.42], 5):
		RunDress.bedding(self, b, 31, false)
	solids.add(cot * Vector3(0, 0.3, 0), Vector3(2.04, 0.6, 0.84), 0.0, "wood")
	var t := a * Transform3D(Basis.IDENTITY, Vector3(1.05, 0, 0.42))
	RunDress.table(timber, t, Vector3(1.3, 0.78, 0.58), 3)
	solids.add(t * Vector3(0, 0.39, 0), Vector3(1.3, 0.78, 0.58), 0.0, "wood")
	spots["aid"] = t * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.78, 0.05))
	for i in 3:
		roll(t * Transform3D(Basis(Vector3.UP, 0.7 * i), Vector3(-0.35 + 0.13 * i, 0.78, 0.10 - 0.05 * (i % 2))), true)
	RunDress.dim(RunDress.tin(self, self, t * Transform3D(Basis.IDENTITY, Vector3(0.38, 0.78, -0.08)), 0.045, 0.12))
	thing_at("field/camp.glb", "AidCart", a * Transform3D(Basis(Vector3.UP, PI), Vector3(4.2, 0, size.y - 0.5)), 0.85)
	solids.add(a * Vector3(4.2, 0.4, size.y - 0.5), Vector3(1.1, 0.9, 0.62), 0.0, "metal")
	lamp(a * Vector3(2.4, 1.84, 1.3), 1.3, 6.0, true)


func _sentry_post() -> void:
	var a := on_floor(Vector2i(28, 31))
	RunDress.bench(timber, a * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-0.42, 0, 0.05)), 1.2)
	RunDress.table(timber, a * Transform3D(Basis.IDENTITY, Vector3(0.18, 0, -0.44)), Vector3(0.8, 0.70, 0.40), 5)
	solids.add(a * Vector3(0.18, 0.35, -0.44), Vector3(0.8, 0.7, 0.4), 0.0, "wood")
	mug_at(a * Transform3D(Basis(Vector3.UP, 1.0), Vector3(0.42, 0.70, -0.42)))
	spots["log"] = a * Transform3D(Basis(Vector3.UP, 0.1), Vector3(0.10, 0.70, -0.42))
	lamp(a * Vector3(0.0, 1.80, 0.35), 0.9, 4.5, true)


func _command() -> void:
	# 33 to 36 by 3 to 6, the way in at 32, 4 from the pit; at 37, 5 it's blocked
	var a := on_floor(Vector2i(33, 3), Vector2(-0.85, -0.85))
	var size := Vector2(4, 4) * Trenches.CELL
	var t := a * Transform3D(Basis(Vector3.UP, 0.03), Vector3(3.3, 0, 3.1))
	RunDress.table(timber, t, Vector3(2.1, 0.80, 1.15), 9)
	solids.add(t * Vector3(0, 0.4, 0), Vector3(2.1, 0.80, 1.15), 0.0, "table")
	spots["map"] = t * Transform3D(Basis.IDENTITY, Vector3(-0.1, 0.80, 0.02))
	mug_at(t * Transform3D(Basis(Vector3.UP, 0.9), Vector3(0.80, 0.80, 0.38)))
	mug_at(t * Transform3D(Basis(Vector3.UP, 2.9), Vector3(0.88, 0.80, -0.30)))
	var d := a * Transform3D(Basis(Vector3.UP, 0.0), Vector3(5.2, 0, 0.45))
	RunDress.table(timber, d, Vector3(1.7, 0.76, 0.62), 6)
	solids.add(d * Vector3(0, 0.38, 0), Vector3(1.7, 0.76, 0.62), 0.0, "wood")
	spots["set"] = d * Transform3D(Basis.IDENTITY, Vector3(-0.35, 0.76, 0.0))
	spots["list"] = d * Transform3D(Basis(Vector3.UP, -0.12), Vector3(0.45, 0.76, 0.05))
	var n := Node3D.new()
	add_child(n)
	n.transform = spots.set
	var radio := RidgeKit.radio_set(self, n)
	for l: Variant in radio.get("lamps", []):
		(l as RidgeKit.Lamp).power = 0.0
	RunDress.dim(n)
	for e: Array in [[1.4, 0.62, 0.0], [1.4, size.y - 0.62, 180.0]]:
		var at := a * Transform3D(Basis(Vector3.UP, deg_to_rad(e[2])), Vector3(e[0], 0, e[1]))
		for b in RunDress.bunk(timber, at, [0.40], 8):
			RunDress.bedding(self, b, 41 + int(e[2]), false)
		solids.add(at * Vector3(0, 0.3, 0), Vector3(2.04, 0.6, 0.84), e[2], "wood")
	var sh := a * Transform3D(Basis(Vector3.UP, PI), Vector3(4.2, 0, size.y - 0.32))
	RunDress.shelf(timber, sh, 1.5, [0.5, 0.95, 1.40])
	solids.add(sh * Vector3(0, 0.8, 0), Vector3(1.5, 1.6, 0.26), 0.0, "wood")
	lamp(a * Vector3(3.3, 1.86, 3.0), 1.7, 8.0, true)
	way_up(Vector2i(31, 4), 0)


## The ladder up out of the pit.
func _mine_mouth() -> void:
	RunDugout.roof(self, [Vector2i(30, -8), Vector2i(30, -9)], [[MINE, Vector2i(0, 1)]], 29, false)
	# black where it goes down, but for a lamp that somebody has left on in there
	var black := StandardMaterial3D.new()
	black.albedo_color = Color.BLACK
	black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	black.disable_fog = true
	box(Vector3(1.9, 2.3, 0.05), on_floor(Vector2i(30, -8), Vector2(0, -0.78)) * Vector3(0, 1.05, 0), black)
	var glow := OmniLight3D.new()
	add_child(glow)
	glow.position = on_floor(Vector2i(30, -8), Vector2(0.35, -0.5), 0.0, 0.55).origin
	glow.light_color = Color("ffe2b8")
	glow.light_energy = 2.2
	glow.omni_range = 5.5
	glow.omni_attenuation = 0.8
	glow.light_specular = 0.0
	# two rails out of it, and what they run on
	var r := RandomNumberGenerator.new()
	r.seed = 8
	var m := dug.mid(Vector2i(30, -6))
	var z := m.y - 3.4
	while z < m.y + 3.4:
		timber.put(RunTimber.plank(Vector3(1.05, 0.09, 0.17), 21 + r.randi() % 4, 0.8), Transform3D(Basis(Vector3.UP, r.randf_range(-0.05, 0.05)), Vector3(m.x + r.randf_range(-0.04, 0.04), lie(m.x, z) + 0.0, z)))
		z += 0.62
	for s: float in [-0.5, 0.5]:
		var pts := []
		for i in 12:
			var q := m.y - 3.5 + i * (0.64 if s > 0.0 else 0.57)
			pts.append(Vector3(m.x + s * RunTimber.RAIL, lie(m.x, q) + 0.045, q))
		var n := MeshInstance3D.new()
		n.mesh = RunTimber._rail(pts)
		n.material_override = RunTimber.skin("rail")
		add_child(n)
	# boards that were nailed across it, torn off again
	var d := on_floor(MINE, Vector2(0, 0.86))
	timber.put(RunTimber.plank(Vector3(1.9, 0.035, 0.2), 71, 0.5), d * Transform3D(Basis(Vector3.BACK, 0.62), Vector3(-0.62, 0.92, 0.08)))
	timber.put(RunTimber.plank(Vector3(1.7, 0.035, 0.2), 72, 0.6), d * Transform3D(Basis(Vector3.UP, 0.5) * Basis(Vector3.RIGHT, 1.45), Vector3(0.95, 0.10, 0.95)))
	timber.put(RunTimber.plank(Vector3(1.6, 0.035, 0.2), 73, 0.6), d * Transform3D(Basis(Vector3.UP, -0.9), Vector3(-0.9, 0.08, 1.25)))
	# the bank on both sides of the way in is held by planks
	for s: float in [-1.0, 1.0]:
		for i in 7:
			var y := 0.12 + i * 0.27
			var long := 2.7 - 0.22 * i
			timber.put(RunTimber.plank(Vector3(snappedf(long, 0.1), 0.04, 0.24), 74 + i % 4, 0.5), on_floor(Vector2i(30, -6), Vector2(s * 0.80, 0.0), 90.0) * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3((2.7 - long) * 0.5 + 0.35 - 0.3, y, 0)))
		for k in 3:
			var hold := on_floor(Vector2i(30, -6), Vector2(s * 0.72, -0.7 + k * 0.85))
			timber.put(RunTimber.log_(2.0 - k * 0.42, 0.055, 61 + k), hold * Transform3D(Basis(Vector3.BACK, s * 0.03), Vector3(0, -0.1, 0)))


func _fallen_in() -> void:
	RunDugout.heap(self, [Vector2i(45, -9), Vector2i(45, -8)], 2.05, Vector2(0, 1), 4)
	RunDugout.roof(self, [Vector2i(37, 5)], [], 13, false)
	RunDugout.heap(self, [Vector2i(37, 5)], 2.0, Vector2(-1, 0), 7)
	RunDugout.heap(self, [Vector2i(38, 5), Vector2i(39, 5)], 2.1, Vector2.ZERO, 5)
	RunDugout.heap(self, [Vector2i(40, 5)], 2.05, Vector2(1, 0), 6)
	# all but a hollow by the door of that one
	RunDugout.roof(self, [Vector2i(29, 40), Vector2i(28, 40)], [[Vector2i(30, 40), Vector2i(1, 0)]], 21)
	RunDugout.heap(self, [Vector2i(28, 40), Vector2i(27, 40)], 2.2, Vector2(1, 0), 8)


# ================================================================ odds and ends

func _about() -> void:
	crates(Vector2i(38, 34), Vector2(0.1, 0.42), 4.0)
	crates(Vector2i(40, 36), Vector2(0.0, 0.46), -3.0, 0.8)
	crates(Vector2i(42, 5), Vector2(-0.2, -0.38), 2.0)
	crates(Vector2i(41, 9), Vector2(-0.30, 0.0), 86.0)
	crates(Vector2i(30, 28), Vector2(-0.44, -0.2), 91.0, 0.8)
	crates(Vector2i(33, 18), Vector2(0.0, -0.44), 1.0, 0.8)
	# what the watch sat on, with their book
	var seat := on_floor(Vector2i(47, 13), Vector2(0.24, -0.52), 3.0, -0.03)
	thing_at("field/half_wood_crates.glb", "", seat, 0.62, 1.0)
	solids.add(seat.origin + Vector3.UP * 0.3, Vector3(0.80, 0.6, 0.34), 3.0, "crate")
	spots["watch"] = seat * Transform3D(Basis(Vector3.UP, -0.35), Vector3(-0.08, 0.60, 0.0))
	_heap()
	# what is left of them besides
	var r := RandomNumberGenerator.new()
	r.seed = 91
	for e: Array in [[Vector2i(44, 4), 0.2], [Vector2i(43, 10), 0.1], [Vector2i(47, 20), 0.35], [Vector2i(47, 29), -0.3], [Vector2i(31, 35), 0.3], [Vector2i(33, 25), -0.2]]:
		var h := helmet(on_floor(e[0], Vector2(e[1], r.randf_range(-0.5, 0.5)), r.randf() * 360.0, 0.08) * Transform3D(Basis(Vector3.RIGHT, r.randf_range(1.1, 1.5)), Vector3.ZERO))
		if h != null:
			h.name = "Lost"


## The rifles of the dead, thrown on a heap.
func _heap() -> void:
	rifles = Node3D.new()
	add_child(rifles)
	rifles.transform = on_floor(Vector2i(39, 34), Vector2(0.0, 0.25))
	var r := RandomNumberGenerator.new()
	r.seed = 23
	for i in 11:
		var a := r.randf() * TAU
		var at := Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.BACK, PI * 0.5 * (1.0 if r.randf() < 0.5 else -1.0) + r.randf_range(-0.12, 0.12)) * Basis(Vector3.RIGHT, r.randf_range(-0.10, 0.10)),
			Vector3(r.randf_range(-0.22, 0.22), 0.045 + i * 0.026, r.randf_range(-0.2, 0.2)))
		rifle_at(rifles.transform * at, "dc15a" if i % 3 else "dc15s")
	solids.add(rifles.position + Vector3.UP * 0.15, Vector3(0.9, 0.3, 0.8), 0.0, "rifles")


func _outside() -> void:
	for t: Array in [["trunk_mid", 12.6, -27.5, 20.0, 1.0], ["trunk_thin", 17.5, -17.6, 200.0, 1.1], ["trunk_low", 8.2, -11.2, 80.0, 1.1], ["trunk_high", -3.4, -21.5, 140.0, 0.95], ["trunk_snapped", 15.4, -8.2, 30.0, 1.0],
			["trunk_lean", 1.2, -9.6, 300.0, 1.0], ["trunk_thin", 40.6, -33.4, 60.0, 1.0], ["trunk_mid", 42.4, -43.0, 250.0, 1.1], ["trunk_stub", 38.6, -43.4, 0.0, 1.0], ["trunk_high", 21.0, -36.6, 110.0, 1.0], ["trunk_thin", 3.2, -34.0, 10.0, 1.1]]:
		trunk(t[0], Vector2(t[1], t[2]), deg_to_rad(t[3]), t[4])


## A knife rest: two crosses of poles on a third, and wire wound round them.
func _barrier() -> void:
	barrier = Node3D.new()
	add_child(barrier)
	still[barrier] = true
	var pole := func(a: Vector3, b: Vector3, r: float, s: int) -> void:
		var m := MeshInstance3D.new()
		m.mesh = RunTimber.log_(snappedf(a.distance_to(b), 0.05), r, s)
		m.material_override = RunTimber.skin("log")
		barrier.add_child(m)
		var up_ := (b - a).normalized()
		var side := up_.cross(Vector3.FORWARD if absf(up_.z) < 0.9 else Vector3.UP).normalized()
		m.transform = Transform3D(Basis(side, up_, side.cross(up_)), a)
		still[m] = true
	pole.call(Vector3(0, 0.62, -0.68), Vector3(0, 0.62, 0.68), 0.040, 5)
	for z: float in [-0.52, 0.52]:
		pole.call(Vector3(-0.40, 0.0, z), Vector3(0.36, 1.16, z + 0.03), 0.034, 7)
		pole.call(Vector3(0.40, 0.0, z + 0.06), Vector3(-0.36, 1.14, z + 0.04), 0.034, 9)
	var steel := worn(Color("2c2a28"), 0.55, 0.7, 0.8, 0.1, 0.0)
	var r := RandomNumberGenerator.new()
	r.seed = 4
	for w in 3:
		var pts := []
		for i in 90:
			var a := i * 0.42 + w * 2.1
			var out := 0.34 + 0.06 * sin(i * 0.7 + w) + w * 0.05
			var q := Vector3(cos(a) * out, 0.62 + sin(a) * out * 0.9, -0.66 + i * 1.32 / 89.0 + r.randf_range(-0.015, 0.015))
			pts.append(q)
			if i % 3 == 0:
				var side := Vector3(r.randf_range(-1, 1), r.randf_range(-1, 1), r.randf_range(-1, 1)).normalized() * 0.022
				rod(q - side, q + side, 0.0014, steel, barrier)
		cable(pts, 0.0022, steel, barrier)
	barrier_stands(true)


## Across the lane, or pulled aside to its wall.
func barrier_stands(across: bool) -> void:
	solids.drop("barrier")
	barrier.transform = barrier_at(0.0 if across else 1.0)
	if across:
		solids.add(barrier.position + Vector3.UP * 0.9, Vector3(0.85, 1.8, 1.7), 0.0, "barrier", true, false)
	else:
		solids.add(barrier.position + Vector3.UP * 0.55, Vector3(1.5, 1.1, 0.5), 0.0, "barrier", true, false)
	if ways != null:
		ways.again(mid(Vector2i(40, 10)))


func barrier_at(k: float) -> Transform3D:
	return on_floor(Vector2i(40, 10), Vector2(0.0, 0.0).lerp(Vector2(0.1, 0.46), k), lerpf(0.0, 90.0, k))


## The men they were.
func _dead() -> void:
	for e: Array in DEAD:
		var at := on_wall(e[0], 1, 0.0, e[1])
		var r := RunDead.put(self, e[2], e[3] if e.size() > 3 else "plain", at)
		dead.append(r)
