class_name RangeLane
extends Node3D
## One lane of the firing range: its two trolleys, the droids on them, and
## whatever is left of those. A droid comes through the rubber, slides up to a
## mark, stands there a while and goes home again, unless somebody hits it: then
## it falls to pieces where it stood, and the trolley hauls the pieces home with
## it.
##
## Nothing in here is on a clock of its own: RangeHall ticks it.

signal fell(by: String)          ## one of them is in pieces
signal got_home                  ## one is back behind the rubber in one piece
signal over                      ## the round is done

enum {HOME, OUT, STAND, DOWN, BACK}

const AWAY := RangeRoom.DARK_END - 0.8       # where a trolley waits
const TOP := 0.22                            # its deck, off the floor
const FAST := 9.0                            # metres a second, at the most
const GAIN := 12.0                           # and how quickly it gets there...
const BRAKE := 8.5                           # ... and stops
const LIFE := {"b1": 1.0, "b2": 3.0}
const ROUND := 20
const PLATE := AABB(Vector3(-0.35, 0.20, -0.475), Vector3(0.70, 1.06, 0.045))

## One of the two.
class Cart:
	var node: Node3D
	var tips: Node3D             # what leans on it: the droid
	var sheet: Node3D            # the steel some of them hide behind
	var roll: AudioStreamPlayer3D
	var side := 0
	var hole := 0
	var phase := HOME
	var z := AWAY
	var v := 0.0
	var a := 0.0                 # (what it does to whoever stands on it)
	var to := AWAY
	var most := FAST
	var wait := 0.0
	var creep := 0.0
	var kind := ""
	var life := 0.0
	var counts := false          # is he one of a round?
	var rigs := {}
	var rig: DroidRig
	var wreck: DroidWreck
	var lean := 0.0
	var lean_v := 0.0

	func live() -> bool:
		return rig != null and phase in [OUT, STAND, BACK]

var i := 0
var hall: Node3D                 # RangeHall
var carts: Array[Cart] = []
var shooter := Vector3.INF       ## what they point at, in the hall's space
var name_ := ""                  ## who shoots here, for the lane's screen
var hits := 0
var gone := 0                    ## how many of the round have come and gone
var of := 0                      ## 20 while a round is on, 0 when it isn't
var free := false                ## droids for as long as anybody likes
var _course: Array = []
var _gap := 0.0
var _rng := RandomNumberGenerator.new()


static func make(n: int, of_hall: Node3D) -> RangeLane:
	var l := RangeLane.new()
	l.i = n
	l.hall = of_hall
	l.name = "Lane%d" % (n + 1)
	l.position.x = RangeRoom.LANES[n]
	l._rng.randomize()
	for side in 2:
		var c := Cart.new()
		c.side = side
		c.hole = n * 2 + side
		c.node = Node3D.new()
		c.node.position = Vector3(RangeRoom.TRACK * (1.0 if side == 0 else -1.0), 0, AWAY)
		var mi := MeshInstance3D.new()
		mi.mesh = cart_mesh()
		c.node.add_child(mi)
		c.sheet = MeshInstance3D.new()
		(c.sheet as MeshInstance3D).mesh = sheet_mesh()
		c.sheet.visible = false
		c.node.add_child(c.sheet)
		c.tips = Node3D.new()
		c.tips.position = Vector3(0, TOP, 0.02)
		c.node.add_child(c.tips)
		c.node.visible = false
		l.add_child(c.node)
		l.carts.append(c)
	return l


# ================================================================ what they're made of

static var _cart: ArrayMesh
## A trolley: a deck on four wheels, a clamp at each foot, its motor behind.
static func cart_mesh() -> ArrayMesh:
	if _cart != null:
		return _cart
	var h := RangeKit.Heap.new([])
	var trim := Color("262729")
	RangeRoom.box(h, Vector3(0.70, 0.05, 0.80), Vector3(0, 0.195, 0), Color("2b2d30"))
	RangeRoom.box(h, Vector3(0.56, 0.08, 1.06), Vector3(0, 0.13, 0.08), trim)
	h.add(ShipKit.box(Vector3(0.72, 0.10, 0.025)), Transform3D(Basis.IDENTITY, Vector3(0, 0.175, -0.41)), HangarBay.hazard())
	for sx in [-1.0, 1.0]:
		for sz in [-0.27, 0.27]:
			h.add(RangeKit.round_bar(0.06, 0.045, 16), Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(sx * 0.27, 0.118, sz)), RangeRoom.m(Color("3b3d42")))
		RangeRoom.box(h, Vector3(0.05, 0.05, 0.24), Vector3(sx * 0.27, 0.24, 0.02), trim)
	RangeRoom.box(h, Vector3(0.34, 0.15, 0.20), Vector3(0.0, 0.235, 0.52), RangeRoom.PLATE)
	RangeRoom.rod(h, Vector3(0.12, 0.31, 0.52), Vector3(0.12, 0.40, 0.52), 0.012, RangeRoom.m(trim))
	_cart = h.one()
	return _cart


static var _sheet: ArrayMesh
## The steel sheet: a welded frame, and what others did to it before you.
static func sheet_mesh() -> ArrayMesh:
	if _sheet != null:
		return _sheet
	var h := RangeKit.Heap.new([])
	var w := PLATE.size.x
	var y := PLATE.position.y
	var z := PLATE.get_center().z
	var steel := Color("565b61")
	var shape := RangeKit.cut(PackedVector2Array([Vector2(-w / 2.0, y), Vector2(w / 2.0, y), Vector2(w / 2.0, PLATE.end.y - 0.12), Vector2(w / 2.0 - 0.12, PLATE.end.y),
		Vector2(-w / 2.0 + 0.12, PLATE.end.y), Vector2(-w / 2.0, PLATE.end.y - 0.12)]), 0.02)
	h.add(shape, Transform3D(Basis.IDENTITY, Vector3(0, 0, z)), RangeRoom.m(steel))
	for sx in [-1.0, 1.0]:
		RangeRoom.box(h, Vector3(0.05, 0.92, 0.05), Vector3(sx * (w / 2.0 - 0.025), y + 0.46, z), Color("3b3d42"))
		RangeRoom.rod(h, Vector3(sx * 0.28, 0.24, -0.10), Vector3(sx * 0.28, 0.86, z + 0.02), 0.016, RangeRoom.m(Color("262729")), 8)
		for k in 3:
			RangeRoom.stud(h, Vector3(sx * (w / 2.0 - 0.025), y + 0.12 + k * 0.33, z - 0.027), 0.012, Vector3.FORWARD)
	for yy in [y + 0.03, y + 0.58]:
		RangeRoom.box(h, Vector3(w - 0.08, 0.05, 0.035), Vector3(0, yy, z), Color("3b3d42"))
	RangeRoom.box(h, Vector3(w - 0.12, 0.09, 0.006), Vector3(0, y + 0.30, z - 0.012), RangeRoom.YELLOW)
	for e in [[-0.17, 0.78, 0.34, 0.4], [0.12, 0.90, 0.26, 2.0], [0.20, 0.42, 0.40, 3.3], [-0.08, 0.55, 0.22, 5.0]]:
		RangeRoom.burn(h, "burn_", int(e[3]), Vector3(e[0], y + e[1] - 0.05, z - 0.012), Vector3.FORWARD, e[2], e[3], 0.85)
	_sheet = h.one()
	return _sheet


static var _paints := {}
static var _bare: Array = []         # the paint they come in: let go of, the next one would have to read it from the disk again
## The training paint, as worn as they are here and in bands you can tell from
## the line.
static func paint(d: DroidRig) -> void:
	_layers(d)
	for m: MeshInstance3D in d.find_children("*", "MeshInstance3D", true, false):
		for s in m.mesh.get_surface_count():
			var old := m.get_surface_override_material(s) as StandardMaterial3D
			if old == null or old.albedo_texture == null:
				continue
			var from := old.albedo_texture.resource_path.get_file()
			for k in {"b1_body": "body", "b1_head": "head", "b2_battledroid": "b2", "b1_backpack": "pack"}:
				if not from.contains("training_" + k):
					continue
				if not _paints.has(k):
					var n := old.duplicate() as StandardMaterial3D
					n.albedo_texture = load(RangeKit.AT + "droid_%s.jpg" % {"b1_body": "body", "b1_head": "head", "b2_battledroid": "b2", "b1_backpack": "pack"}[k])
					n.roughness = 0.6
					n.metallic_specular = 0.35
					n.albedo_color = Color(1.3, 1.3, 1.3)     # (twenty metres off he'd be a shadow)
					_paints[k] = n
					_bare.append(old.albedo_texture)
				m.set_surface_override_material(s, _paints[k])


## Lit by the lamp that is only for droids, not by those of the lanes: white
## armour burns out right under one.
static func _layers(n: Node) -> void:
	for v: VisualInstance3D in n.find_children("*", "VisualInstance3D", true, false):
		v.layers = 1 << (RangeDown.DROID_LAYER - 1)


## A droid of that kind for this trolley: the one it had before, mended.
func _droid(c: Cart, kind: String) -> DroidRig:
	if not c.rigs.has(kind):
		var d := DroidRig.create(false, false, false, kind, "training")
		c.tips.add_child(d)
		paint(d)
		DroidWreck.cut(d)
		c.rigs[kind] = d
	for k in c.rigs:
		var on: bool = k == kind
		(c.rigs[k] as Node3D).visible = on
		(c.rigs[k] as Node).process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
	return c.rigs[kind]


# ================================================================ sending them out

## One comes out: {kind, far (metres from the counter), stay (seconds), aims,
## turn, sheet, creep (metres a second, + is away from you)}.
func send(c: Cart, what: Dictionary) -> void:
	_sweep(c)
	c.kind = what.get("kind", "b1")
	c.rig = _droid(c, c.kind)
	c.rig.rotation.y = PI + float(what.get("turn", 0.0))
	c.rig.state = DroidRig.AIM if what.get("aims", true) else DroidRig.IDLE
	c.life = LIFE[c.kind]
	c.sheet.visible = what.get("sheet", false)
	c.creep = what.get("creep", 0.0)
	c.wait = what.get("stay", 3.0)
	c.most = what.get("pace", FAST)
	c.to = RangeRoom.LINE + float(what.far)
	c.phase = OUT
	c.node.visible = true
	c.counts = of > 0
	Sfx.play_near("servo_turn", c.node, -4.0, 9.0, 40.0)


## Twenty of them, one after the other, and sometimes two at once: easy ones
## first, then further off, quicker, tougher and behind steel.
func begin(who: String) -> void:
	stop()
	name_ = who
	hits = 0
	gone = 0
	of = ROUND
	_course = course(_rng)
	_gap = 0.4


static func course(rng: RandomNumberGenerator) -> Array:
	var out := []
	var big := [rng.randi_range(5, 7), rng.randi_range(10, 12), rng.randi_range(15, 17)]
	var last := 0.0
	for n in ROUND:
		var k := n / float(ROUND - 1)
		var far := rng.randf_range(lerpf(6.5, 11.5, k), lerpf(12.0, 20.0, minf(1.0, k * 1.6)))
		if absf(far - last) < 2.0:
			far = clampf(far + 4.0, 6.5, 20.0) if far < 12.0 else far - 4.0
		if n >= ROUND - 8:
			far = rng.randf_range(15.5, 20.6)      # (the last of them only look round the rubber)
		last = far
		var one := {"kind": "b1", "far": far, "stay": lerpf(2.6, 0.15, k), "aims": true, "turn": rng.randf_range(-0.12, 0.12), "pace": lerpf(5.6, FAST, k), "gap": lerpf(1.4, 0.2, k)}
		if n in big:
			one.kind = "b2"
			one.stay += 1.6
			one.far = clampf(far, 7.0, 15.0)
			one.pace = 5.2
		elif n > 3 and rng.randf() < 0.28:
			one.sheet = true
			one.stay += 0.5
		elif n > 6 and rng.randf() < 0.30:
			one.creep = rng.randf_range(1.0, 1.9) * (1.0 if far < 11.0 else -1.0)
			one.stay += 0.5
		out.append(one)
	return out


## Everybody home, nothing more comes.
func stop() -> void:
	_course = []
	of = 0
	free = false
	for c in carts:
		if c.phase in [OUT, STAND]:
			_home(c)
		c.counts = false


func _home(c: Cart) -> void:
	c.phase = BACK
	c.to = AWAY
	c.most = FAST


## At once, as if nobody had ever been here.
func reset() -> void:
	stop()
	hits = 0
	gone = 0
	name_ = ""
	for c in carts:
		_sweep(c)
		c.phase = HOME
		c.z = AWAY
		c.v = 0.0
		c.a = 0.0
		c.lean = 0.0
		c.lean_v = 0.0
		c.node.visible = false
		c.node.position.z = AWAY
		if c.rig != null:
			c.rig.process_mode = Node.PROCESS_MODE_DISABLED
		c.rig = null
		_rolls(c)


func _next(delta: float) -> void:
	_gap -= delta
	if _gap > 0.0 or (of == 0 and not free):
		return
	var home := carts.filter(func(c: Cart) -> bool: return c.phase == HOME)
	if home.is_empty():
		return
	var up := carts.filter(func(c: Cart) -> bool: return c.live() and c.phase != BACK).size()
	if of > 0:
		if _course.is_empty():
			return
		# (two at a time only once you're into it)
		if up > 0 and _course.size() > ROUND - 5:
			return
		var one: Dictionary = _course.pop_front()
		send(home[_rng.randi() % home.size()], one)
		_gap = one.gap
	elif up == 0 or _rng.randf() < 0.3 * delta:
		var one: Dictionary = course(_rng)[_rng.randi_range(0, 12)]
		one.stay += 3.0
		send(home[_rng.randi() % home.size()], one)
		_gap = _rng.randf_range(1.2, 2.4)


# ================================================================ a frame of it

func tick(delta: float) -> void:
	_next(delta)
	for c in carts:
		if c.phase == HOME:
			continue
		_runs(c, delta)
		match c.phase:
			OUT:
				if c.z == c.to:
					c.phase = STAND
			STAND:
				c.wait -= delta
				if c.creep != 0.0:
					c.to = clampf(c.to + c.creep * delta, RangeRoom.LINE + 5.0, RangeRoom.LINE + 20.5)
				if c.wait <= 0.0:
					_home(c)
			DOWN:
				c.wait -= delta
				if c.wait <= 0.0:
					_home(c)
			BACK:
				if c.wreck != null:
					_hauls(c, delta)
				if c.z > RangeRoom.GATE_Z + 0.9 and c.z >= c.to - 0.05:
					_is_home(c)
		_rolls(c)


func _is_home(c: Cart) -> void:
	var whole := c.rig != null
	c.phase = HOME
	c.z = AWAY
	c.v = 0.0
	c.node.visible = false
	_sweep(c)
	if c.rig != null:
		c.rig.process_mode = Node.PROCESS_MODE_DISABLED
		c.rig = null
	if whole and c.counts:
		_counted()
		got_home.emit()


## One of the round has had its turn.
func _counted() -> void:
	gone += 1
	if gone >= of and of > 0:
		of = 0
		over.emit()


## The trolley: up to speed, along, and stopped on the mark. What stands on it
## rocks with that.
func _runs(c: Cart, delta: float) -> void:
	var left := delta
	while left > 0.0001:
		var dt := minf(left, 1.0 / 90.0)
		left -= dt
		var off := c.to - c.z
		var want := signf(off) * minf(c.most, sqrt(2.0 * BRAKE * absf(off)))
		if c.phase == STAND and c.creep != 0.0:
			want = clampf(off / maxf(dt, 0.001), -2.2, 2.2)
		var was := c.v
		c.v += clampf(want - c.v, -(BRAKE * 1.6 if want * c.v < was * was else GAIN) * dt, (BRAKE * 1.6 if want * c.v < was * was else GAIN) * dt)
		c.z += c.v * dt
		if absf(c.to - c.z) < 0.012 and absf(c.v) < 0.35 or (signf(c.to - c.z) != signf(off) and absf(c.v) < 1.2):
			c.z = c.to
			c.v = 0.0
		c.a = lerpf(c.a, (c.v - was) / dt, 1.0 - exp(-24.0 * dt))
		var tip := clampf(-c.a * 0.011, -0.13, 0.13)
		c.lean_v += ((tip - c.lean) * 95.0 - c.lean_v * 6.5) * dt
		c.lean += c.lean_v * dt
	c.node.position.z = c.z
	c.tips.rotation.x = c.lean
	if c.rig != null and shooter != Vector3.INF and c.rig.body != null and c.rig.state == DroidRig.AIM:
		c.rig.body.aim_at = hall.to_global(shooter)
	elif c.rig != null and c.rig.body != null:
		c.rig.body.aim_at = null


## Its wheels: heard while they turn.
func _rolls(c: Cart) -> void:
	var fast := absf(c.v)
	if c.roll == null:
		if fast < 0.2:
			return
		c.roll = Sfx.loop_at("droideka_roll", c.node, -80.0, 7.0, 45.0)
		if c.roll == null:
			return
	c.roll.stream_paused = fast < 0.05 or not is_visible_in_tree()
	c.roll.volume_db = lerpf(-34.0, -13.0, clampf(fast / FAST, 0.0, 1.0))
	c.roll.pitch_scale = 0.75 + 0.5 * fast / FAST


# ================================================================ shot at

## Does a bolt from a to b (the hall's space) meet one of them, or his steel?
## {} or {k: how far along, cart, part, at}.
func struck(a: Vector3, b: Vector3) -> Dictionary:
	var out := {}
	for c in carts:
		if not c.node.visible or maxf(a.z, b.z) < c.z - 1.4 or minf(a.z, b.z) > c.z + 1.4:
			continue
		if c.sheet.visible:
			var inv := c.node.transform.affine_inverse() * transform.affine_inverse()
			var hit = PLATE.intersects_segment(inv * a, inv * b)
			if hit != null:
				var k := ((c.node.transform * (hit as Vector3)) + position).distance_to(a) / maxf(a.distance_to(b), 0.001)
				if k < float(out.get("k", 2.0)):
					out = {"k": k, "cart": c, "part": "sheet", "at": a.lerp(b, minf(k, 1.0))}
		if not c.live() or c.rig.kind == "":
			continue
		var from := hall.global_transform * a
		var to := hall.global_transform * b
		var sk := c.rig._sk
		var parts := DroidWreck.cut(c.rig)
		for p in parts:
			var g: Transform3D = sk.global_transform * c.rig.body.last_pose(sk.find_bone(DroidWreck.VB + String(DroidWreck.PIECES[p][0])))
			var back := g.affine_inverse()
			var hit = (parts[p].box as AABB).intersects_segment(back * from, back * to)
			if hit == null:
				continue
			var k := (g * (hit as Vector3)).distance_to(from) / maxf(from.distance_to(to), 0.001)
			if k < float(out.get("k", 2.0)):
				out = {"k": k, "cart": c, "part": p, "at": a.lerp(b, minf(k, 1.0))}
	return out


## He's hit there (`hit`: what struck() said), that hard, going that way. True
## if that was the end of him.
func hurt(c: Cart, way: Vector3, power: float, by: String, hit := {}) -> bool:
	c.life -= power
	if c.life > 0.0:
		c.rig.body.rock(way * 3.0, 1.2)
		c.lean_v += way.z * 1.4
		return false
	_breaks(c, way, power, hit)
	if c.counts:
		if of > 0:
			hits += 1
		_counted()
	fell.emit(by)
	return true


func _breaks(c: Cart, way: Vector3, power: float, hit: Dictionary) -> void:
	var bursts := power >= 2.0 or _rng.randf() < 0.6
	# (sideways and up as well: from the line you hardly see how far back he flies.
	# Towards the middle of his lane, or he'd be in the wall)
	var aside := _rng.randf_range(0.5, 1.0) * -signf(c.node.position.x)
	var push := hall.global_basis * (way * (1.5 + 0.9 * power) + Vector3(aside, 0.4 if bursts else 1.7, 0.0)) + Vector3(0, 0, c.v * 0.8)
	var w := DroidWreck.from_rig(c.rig, hall, push, bursts, _ground)
	if w == null:
		return
	_knocks(w, hall.global_basis * way, hit)
	_layers(w)
	c.wreck = w
	c.rig.visible = false
	c.rig.process_mode = Node.PROCESS_MODE_DISABLED
	c.rig = null
	c.phase = DOWN
	c.wait = 1.15
	c.v += way.z * 0.9
	c.to = maxf(c.z, c.to) + 0.05
	_keeps(w)
	Sfx.play_near("droid_break_deck", c.node, 1.0, 10.0, 60.0)


const COMES_OFF := ["head", "l_arm", "r_arm"]

## What the bolt does to him besides the push: what it hit goes first and turns
## the rest of him round, and his head or an arm always flies off.
func _knocks(w: DroidWreck, way: Vector3, hit: Dictionary) -> void:
	var part := String(hit.get("part", "body"))
	var off: String = part if part in COMES_OFF else COMES_OFF[_rng.randi() % 3]
	for j in w.get_children():
		if j is Joint3D and w._bodies.has(off) and j.get_node_or_null((j as Joint3D).node_b) == w._bodies[off]:
			j.free()
			break
	if w._bodies.has(off):
		var b: RigidBody3D = w._bodies[off]
		b.linear_velocity += Vector3(_rng.randf_range(0.5, 1.3) * (1.0 if _rng.randf() < 0.5 else -1.0), _rng.randf_range(1.2, 2.0), 0.0) + way * 0.6
		b.angular_velocity = Vector3(_rng.randf_range(-13, 13), _rng.randf_range(-6, 6), _rng.randf_range(-13, 13))
	if not w._bodies.has("body") or not hit.has("at"):
		return
	var body: RigidBody3D = w._bodies["body"]
	var from := hall.to_global(hit.at) - body.global_position
	body.angular_velocity += (from.cross(way) * 16.0).limit_length(7.0) - way * body.linear_velocity.x * 2.5
	if part != "body" and part != off and w._bodies.has(part):
		(w._bodies[part] as RigidBody3D).linear_velocity += way * 2.5


const RISE := 3.0                # metres a second up, at the most: half a metre
const HALF := 0.95               # how far off the middle of the lane a piece may come down
const FALLS := 0.75              # seconds it's in the air for, about

## No piece goes up under the ceiling, or lands outside of the lane.
func _keeps(w: DroidWreck) -> void:
	for p in w._bodies:
		var b: RigidBody3D = w._bodies[p]
		var x := hall.to_local(b.global_position).x - position.x
		b.linear_velocity.x = clampf(b.linear_velocity.x, (-HALF - x) / FALLS, (HALF - x) / FALLS)
		b.linear_velocity.y = minf(b.linear_velocity.y, RISE)


## How high the deck is there, in the world: the trolleys are a step.
func _ground(x: float, z: float) -> float:
	var at := hall.to_local(Vector3(x, 0, z)) - position
	for c in carts:
		if absf(at.x - c.node.position.x) < 0.36 and absf(at.z - c.z) < 0.42 and c.phase != HOME:
			return hall.global_position.y + TOP
	return hall.global_position.y + 0.03


const OVER := 1.08               # from there on a piece lies behind a low wall, or in it

## The pieces go home with their trolley: it drags them along by a magnet, and
## over the low wall if that's in the way.
func _hauls(c: Cart, delta: float) -> void:
	c.wreck._t = minf(c.wreck._t, 1.0)
	var on := c.node.global_position
	for p in c.wreck._bodies:
		var b: RigidBody3D = c.wreck._bodies[p]
		b.sleeping = false
		var off := b.global_position - on
		var want := Vector3(clampf(-off.x * 2.4, -2.5, 2.5), b.linear_velocity.y, c.v + clampf((clampf(off.z, -0.75, 0.45) - off.z) * 5.0, -4.0, 4.0))
		var x := hall.to_local(b.global_position).x - position.x
		if absf(x) > OVER:
			var up := b.global_position.y - hall.global_position.y > RangeDown.HIGH + 0.16
			want = Vector3(-signf(x) * 3.5 if up else 0.0, 1.4 if up else 4.2, want.z)
		var k := 1.0 - exp(-7.0 * delta)
		b.linear_velocity = b.linear_velocity.lerp(want, k)
		b.angular_velocity = b.angular_velocity.lerp(Vector3.ZERO, k * 0.35)


func _sweep(c: Cart) -> void:
	if is_instance_valid(c.wreck):
		c.wreck.queue_free()
	c.wreck = null
