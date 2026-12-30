class_name RunPlain
extends RunPlace
## Between the ridge and the trench behind it: a quarter of a kilometre of mud
## in the fog. From the back trench of the ridge in the east the wire runs west
## past a gunship that came down, and ends in the mud; then two searchlights
## over flat ground, water along the south of it, and a hole a tank stands at.
##
## x runs from the ridge (+) to the west (-), WAY is about how one goes.

const LONG_ := 147               # tiles
const WIDE_ := 33
const HOUR := {"thick": 0.115, "tall": 2.6, "ambient": 3.4, "sun": 1.7}
const SEEN := 30.0
const WAY := [Vector2(111, 1.6), Vector2(100, -3), Vector2(88, -10), Vector2(74, -12), Vector2(62, -7), Vector2(52, 1), Vector2(44, 5), Vector2(33, 3), Vector2(22, -3), Vector2(10, -9), Vector2(3, -12),
	Vector2(-10, -6), Vector2(-26, 0), Vector2(-44, 2), Vector2(-60, 0), Vector2(-74, -3), Vector2(-88, 2), Vector2(-104, 4)]
const START := Vector2i(139, 17)
const SHIP := Vector2(38.0, 14.6)
const CUT := Vector2(3.0, -12.0)                    ## where the wire ends
const LAMPS := [Vector2(-60.0, -13.0), Vector2(-61.0, 13.5)]      ## the searchlights
const DITCH := [Vector2(-3, 31.5), Vector2(-14, 33.5), Vector2(-28, 32.5), Vector2(-42, 34.0), Vector2(-56, 32.0), Vector2(-66, 27.5)]
const ENDS := -106.5                                ## metres: from there on he is at the next trench
const HOLE := Vector2(-88.0, 3.0)                   ## the one he lies in when the tank turns

var glow: MeshInstance3D         ## the fire in the fog, from far off
var crash: RunCrash
var ship: Node3D
var poles: Array[Vector3] = []   ## what the wire hangs on
var lamps_: Array[RunSearchlight] = []
var _burn: Array = []


func _init() -> void:
	super()
	in_open = true
	var g := []
	for j in WIDE_ + Trenches.PAST * 2:
		g.append(" ".repeat(LONG_))
	# the ridge's back trench, as far as one can see of it
	for j in range(9, 26):
		var x := 140 if j < 15 else 139 if j < 21 else 141
		_cut(g, x, j)
		if j in [14, 15]:
			_cut(g, 140, j)
		if j in [20, 21]:
			_cut(g, 140, j)
			_cut(g, 141, j)
	for i in range(140, 144):
		_cut(g, i, 17)
	# the front of the one behind it
	for j in range(7, 30):
		var x := 6 if j < 13 else 5 if j < 18 else 6 if j < 23 else 7
		_cut(g, x, j)
		if j in [12, 13, 17, 18]:
			_cut(g, 5, j)
			_cut(g, 6, j)
		if j in [22, 23]:
			_cut(g, 6, j)
			_cut(g, 7, j)
	plan = g


static func _cut(g: Array, i: int, j: int) -> void:
	var l: String = g[j + Trenches.PAST]
	l[i] = "t"
	g[j + Trenches.PAST] = l


func build(_words := []) -> void:
	flat = Vector2(170, 64)
	dig(31)
	dug.gentle = true
	dug.sparse = true
	dug.span = Vector2(LONG_ * Trenches.CELL + 2.0, 90.0)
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
	_ridge()
	_line()
	_wreck()
	_searchlights()
	_edges()
	_trees()
	timber.stands()
	RunDress.melt(self, 9.0, still)
	RunDress.out_of_sight(self, SEEN)
	settled()


# ================================================================ earth

func _holes() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 23
	var hole := func(p: Vector2, wide: float, deep: float, dry := 0.62) -> void:
		dug.holes.append({"at": p, "r": wide, "deep": deep, "tile": dug.tile(p.x, p.y), "dry": dry})
	hole.call(HOLE, 3.1, 1.35)
	# (those one gets down in: beside the way, a run apart)
	for e: Array in [[Vector2(83, -6.0), 2.5], [Vector2(76, -16.5), 2.4], [Vector2(67, -12.5), 2.3], [Vector2(58, 5.5), 2.5], [Vector2(46, -1.0), 2.4], [Vector2(-4, -4.0), 2.6], [Vector2(-15, 3.5), 2.5],
			[Vector2(-25, -7.0), 2.5], [Vector2(-34, 5.5), 2.6], [Vector2(-43, -4.5), 2.5], [Vector2(-52, 3.0), 2.4], [Vector2(-70, -8.0), 2.5], [Vector2(-77, 4.0), 2.3]]:
		hole.call(e[0], e[1], e[1] * 0.46, 0.9)
	RunCrash.furrow(SHIP, hole)
	# the ditch: one hole running into the next
	for i in DITCH.size() - 1:
		var a: Vector2 = DITCH[i]
		var b: Vector2 = DITCH[i + 1]
		var n := int(a.distance_to(b) / 2.4)
		for k in n:
			hole.call(a.lerp(b, float(k) / n) + Vector2(0, r.randf_range(-0.35, 0.35)), r.randf_range(2.5, 3.0), r.randf_range(0.78, 0.95), 0.0)
	var half := dug.span * 0.5
	var left := 270
	for tries in 6000:
		if left == 0:
			break
		var p := Vector2(r.randf_range(-half.x + 3.0, half.x - 6.0), r.randf_range(-42.0, 42.0))
		var wide := lerpf(0.9, 2.7, pow(r.randf(), 1.4))
		# (flat between the searchlights and you)
		if p.x < -2.0 and p.x > -64.0 and absf(p.y) < 27.0 and r.randf() < 0.8:
			continue
		if p.distance_to(HOLE) < 9.0 or p.distance_to(SHIP) < 8.6 or off_way(p) < wide * 0.55 + 0.7:
			continue
		if p.distance_to(LAMPS[0]) < 5.0 or p.distance_to(LAMPS[1]) < 5.0:
			continue
		if dug.holes.any(func(h: Dictionary) -> bool: return p.distance_to(h.at) < (wide + float(h.r)) * 0.9):
			continue
		var free := true
		for a in 10:
			var q := p + Vector2.from_angle(a * TAU / 10.0) * (wide * 1.2 + 1.0)
			if dug.has(dug.tile(q.x, q.y)):
				free = false
		if free:
			hole.call(p, wide, wide * r.randf_range(0.27, 0.36))
			left -= 1


## Metres from the way one goes.
static func off_way(p: Vector2) -> float:
	var best := INF
	for i in WAY.size() - 1:
		best = minf(best, Geometry2D.get_closest_point_to_segment(p, WAY[i], WAY[i + 1]).distance_to(p))
	return best


func _before(v: RunView) -> void:
	# (he goes over the wall here)
	for j in [16, 17, 18]:
		v.no_bags[Vector2i(START.x, j)] = true


## On the ground there.
func lies(p: Vector2, up := 0.0) -> Vector3:
	return Vector3(p.x, top(p.x, p.y) + up, p.y)


# ================================================================ what stands there

func _ridge() -> void:
	way_up(START, 0)
	# the sergeant's lantern, on the lip of it
	var at := lies(Vector2(111.0, 4.4), 0.06)
	lamp(at + Vector3.UP * 0.34, 2.2, 10.0, false)
	# somebody left two burning over there
	for p: Vector2 in [Vector2(-111.6, 5.4), Vector2(-113.2, -4.6)]:
		lamp(lies(p, 0.40), 2.0, 9.0, false)


## The wire to command: on poles while there are any, then on the ground.
func _line() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 5
	var rubber := worn(Color("14130f"), 0.4, 0.6, 0.65, 0.0, 0.0)
	var pts := PackedVector2Array()
	for i in 11:
		pts.append(WAY[i])
	var gone := 0.0
	var was := Vector3.INF
	for i in pts.size() - 1:
		var a := pts[i]
		var b := pts[i + 1]
		var n := maxi(1, roundi(a.distance_to(b) / 6.2))
		for k in n:
			var p := a.lerp(b, float(k) / n) + (b - a).normalized().orthogonal() * (1.25 + r.randf_range(-0.2, 0.2))
			gone += 1.0
			# (every third of them lies on its side, the wire in the mud beside it)
			var down := r.randf() < 0.3
			var foot := lies(p, -0.12)
			var lean := Basis(Vector3.UP, r.randf() * TAU) * Basis(Vector3.RIGHT, r.randf_range(0.03, 0.14) if not down else r.randf_range(1.2, 1.5))
			timber.put(RunTimber.log_(1.65, 0.036, 11 + int(gone) % 5), Transform3D(lean, foot))
			var tip := foot + lean * Vector3(0, 1.6, 0)
			if down:
				tip.y = top(tip.x, tip.z) + 0.05
			poles.append(tip)
			if was != Vector3.INF:
				_hangs(was, tip, rubber, r)
			was = tip
	# ... and there it ends, by the one who was at it
	var end := lies(CUT, 0.02)
	_hangs(was, end, rubber, r)
	_hangs(lies(CUT + Vector2(-1.3, 0.9), 0.02), lies(CUT + Vector2(-9.0, 4.0), 0.02), rubber, r)
	_signaller(rubber)


## The one who went out to mend it, and what he brought along.
func _signaller(rubber: Material) -> void:
	var p := CUT + Vector2(-0.75, 0.25)
	dead.append(RunDead.put(self, 25, "second", Transform3D(Basis(Vector3.UP, 0.6), lies(p, -0.02)), 0.9))
	# the drum of new wire, on its side
	var steel := worn(Color("3b3d33"), 0.5, 0.8, 0.6, 0.2, 0.0)
	var reel := Node3D.new()
	add_child(reel)
	reel.transform = Transform3D(Basis(Vector3.UP, 0.8) * Basis(Vector3.RIGHT, 0.10), lies(CUT + Vector2(0.5, 1.15), 0.03))
	lathe([[0.0, 0.0], [0.19, 0.0], [0.195, 0.012], [0.19, 0.022], [0.06, 0.022], [0.06, 0.20], [0.19, 0.20], [0.195, 0.21], [0.19, 0.222], [0.03, 0.222], [0.03, 0.20]], steel, Vector3.ZERO, 0.0, 360.0, 28, reel)
	for i in 7:
		var y := 0.034 + i * 0.024
		lathe([[0.06, y - 0.012], [0.128, y - 0.011], [0.140, y], [0.128, y + 0.011], [0.06, y + 0.012]], rubber, Vector3.ZERO, 0.0, 360.0, 26, reel)
	_hangs(lies(CUT + Vector2(0.38, 1.0), 0.03), lies(CUT + Vector2(-0.35, 0.55), 0.02), rubber, _rng_of(8))
	var by := CUT + Vector2(0.05, 1.45)
	spots["pad"] = Transform3D(Basis(Vector3.UP, 0.5), lies(by, 0.012))


static func _rng_of(n: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = n
	return r


func _hangs(a: Vector3, b: Vector3, mat: Material, r: RandomNumberGenerator) -> void:
	var pts := []
	var sag := r.randf_range(0.25, 0.7)
	for i in 9:
		var u := i / 8.0
		var p := a.lerp(b, u)
		p.y = maxf(p.y - sag * 4.0 * u * (1.0 - u), top(p.x, p.z) + 0.015)
		p += Vector3(1, 0, 1) * r.randf_range(-0.05, 0.05) * float(i > 0 and i < 8)
		pts.append(p)
	cable(pts, 0.006, mat)


## One of ours, shot down.
func _wreck() -> void:
	crash = RunCrash.new(self, SHIP)
	ship = crash
	still[crash] = true
	for n: Node in crash.find_children("*", "Node3D", true, false):
		still[n] = true
	for f: Dictionary in crash.burn:
		_burn.append(f)
	dead.append(crash.pilot)
	dead.append(crash.trooper)
	glow = CineKit.glow(15.0, Color("ff8436"), 0.55)
	add_child(glow)
	glow.position = lies(SHIP, 4.0)
	still[glow] = true


# ================================================================ the searchlights

func _searchlights() -> void:
	# what each of them goes along, there and back
	for e: Array in [[LAMPS[0], [Vector2(-11, -17), Vector2(-25, -4), Vector2(-14, 9), Vector2(-33, 14), Vector2(-40, -3)], 4.6],
			[LAMPS[1], [Vector2(-30, 20), Vector2(-17, 7), Vector2(-36, -8), Vector2(-24, -20), Vector2(-46, 4)], 4.0]]:
		var l := RunSearchlight.new(self, lies(e[0]), e[1], e[2], "lamp%d" % lamps_.size())
		still[l] = true
		for n: Node in l.find_children("*", "Node3D", true, false):
			still[n] = true
		lamps_.append(l)
		var g := thing_at("field/half_generator.glb" if ResourceLoader.exists("res://assets/env/field/half_generator.glb") else "field/generator.glb", "", Transform3D(Basis(Vector3.UP, 0.7), lies((e[0] as Vector2) + Vector2(1.7, 1.2), -0.05)), 0.42)
		solids.add(g.position + Vector3.UP * 0.4, Vector3(1.0, 0.9, 1.0), 40.0, "crate")


# ================================================================ round about

## Wire where there's nothing more to find.
func _edges() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 12
	var put := [[], []]
	var run := func(a: Vector2, b: Vector2) -> void:
		var n := maxi(1, roundi(a.distance_to(b) / 3.1))
		var yaw := atan2(b.x - a.x, b.y - a.y) + PI / 2.0
		for i in n:
			var p := a.lerp(b, (i + 0.5) / n)
			for row: float in [0.0, 1.5]:
				var q := p + (b - a).normalized().orthogonal() * (row + r.randf_range(-0.2, 0.2))
				(put[r.randi() % 2] as Array).append(Transform3D(Basis(Vector3.UP, yaw + r.randf_range(-0.12, 0.12)) * Basis.from_scale(Vector3.ONE * r.randf_range(0.95, 1.12)), lies(q, -0.03)))
		var m := (a + b) * 0.5
		solids.add(lies(m, 0.6), Vector3(a.distance_to(b), 2.4, 2.4), rad_to_deg(yaw), "wire", true, false)
	var x := -116.0
	while x < 116.0:
		for z: float in [-39.5, 39.5]:
			run.call(Vector2(x, z), Vector2(minf(x + 9.3, 116.0), z))
		x += 9.3
	var z2 := -39.5
	while z2 < 39.0:
		if absf(z2 + 4.6) > 14.0:
			run.call(Vector2(-109.0, z2), Vector2(-109.0, minf(z2 + 9.3, 39.5)))
		z2 += 9.3
	for k in 2:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = TrenchView.mesh(["wire_a", "wire_b"][k])
		mm.instance_count = (put[k] as Array).size()
		for i in mm.instance_count:
			mm.set_instance_transform(i, put[k][i])
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.set_meta("far", true)
		add_child(n)


func _trees() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 47
	var kinds := ["trunk_mid", "trunk_thin", "trunk_low", "trunk_high", "trunk_snapped", "trunk_lean", "trunk_stub"]
	var put := []
	for tries in 900:
		if put.size() >= 46:
			break
		var p := Vector2(r.randf_range(-118, 104), r.randf_range(-40, 40))
		if off_way(p) < 4.0 or p.distance_to(SHIP) < 11.0 or p.distance_to(HOLE) < 9.0 or put.any(func(q: Vector2) -> bool: return q.distance_to(p) < 9.0):
			continue
		if p.x < -4.0 and p.x > -64.0 and absf(p.y) < 24.0:
			continue
		if dug.holes.any(func(h: Dictionary) -> bool: return p.distance_to(h.at) < float(h.r) * 0.8):
			continue
		put.append(p)
		trunk(kinds[r.randi() % kinds.size()], p, r.randf() * TAU, r.randf_range(0.9, 1.15))


func tick(dt: float) -> void:
	super(dt)
	crash.tick(dt)
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam != null:
		# (from far off it is all one light in the fog, from near by it is the fire)
		var d := cam.global_position.distance_to(glow.position)
		var k := 0.7 * smoothstep(19.0, 40.0, d) * (1.0 - smoothstep(62.0, 88.0, d))
		glow.visible = k > 0.01
		glow.transparency = 1.0 - k
