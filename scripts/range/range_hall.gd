class_name RangeHall
extends Node3D
## What goes on in the firing range: the droids in the three lanes, every bolt
## down them and where it ends, the rubber the droids come through, the scores on
## the wall. It stands in RangeRoom's room and has the same space: you look down
## it along +z, your left is +x. The command room ticks it while there's anybody
## to see it.

const SPEED := 108.0             # a bolt, metres a second
const BLUE := Color(0.32, 0.66, 1.0)
const RED := Color(1.0, 0.24, 0.16)
const STREAK := 1.5              # how long it's drawn, metres
const YOURS := 3.8               # ... and one of yours: you look along it from behind, and see a dot of a short one

class Bolt:
	var node: Node3D
	var at: Vector3
	var way: Vector3
	var far := 0.0               # how far it has come
	var left := 0.0              # and has to go, to the wall behind it all
	var end := {}
	var lane := 0
	var by := ""
	var power := 1.0
	var size := 1.0
	var long := STREAK
	var col := BLUE

var info := {}                   # the hangar's (RangeRoom.build)
var lanes: Array[RangeLane] = []
var fx: Fx
var _sleeve: MeshInstance3D      # there only while the place warms up (CrewShoot)
var _bolts: Array[Bolt] = []
var _spare: Array[Node3D] = []
var _push := PackedFloat32Array([0, 0, 0, 0, 0, 0])
var _push_v := PackedFloat32Array([0, 0, 0, 0, 0, 0])
var _calm := true
var _glow := PackedFloat32Array([0, 0, 0])      # how bright each lane is (RangeDown.glow)
var still := false               ## you're in a menu: nothing moves here


## The battle's sparks, flashes and burns, lit by this room's lamps alone.
class Fx:
	extends BattleFx

	func _init() -> void:
		dust = Color("4a4d52")
		child_entered_tree.connect(_mine)

	func _mine(n: Node) -> void:
		if n is Light3D:
			(n as Light3D).light_cull_mask = 1 << (RangeRoom.LAYER - 1) | 1 << (RangeHands.LAYER - 1) | 1 << (RangeDown.DROID_LAYER - 1)
		if n is VisualInstance3D:
			(n as VisualInstance3D).layers = 1 << (RangeRoom.LAYER - 1)
		else:
			_all.call_deferred(n)

	## A droid is hit, `far` metres down the lane: the further off, the bigger it's
	## drawn, or you'd see nothing of it from the line.
	func strike(at: Vector3, way: Vector3, col: Color, size: float, far: float) -> void:
		var k := size * clampf(0.6 + far / 12.0, 1.0, 2.0)
		var out := at - way * 0.12
		Sfx.play_from(HEARD.armour[0], self, at, heard + float(HEARD.armour[1]), 0.08, 1.0, heard_most)
		_pop("dot", out - way * 0.1, Color(col.lerp(Color.WHITE, 0.7), 1.0), 0.55 * k, 0.16 * k, 0.10)
		_pop("flare", out - way * 0.1, Color(col.lerp(Color.WHITE, 0.5), 1.0), 1.1 * k, 1.9 * k, 0.13)
		sparks(out, (Vector3(0, 0.35, 0) - way).normalized(), 18, Color(1.0, 0.62, 0.24))
		((get_child(-1) as CPUParticles3D).mesh as QuadMesh).size *= 1.5 * k
		puff(out, 3, Color(0.42, 0.42, 0.43, 0.42), 0.34 * k, 0.8, 0.7)
		flash(at - way * 0.4, Color(1.0, 0.72, 0.42).lerp(col, 0.35), 2.4 * size, 3.2, 0.14)

	func _all(n: Node) -> void:
		if is_instance_valid(n):
			RoomDressing._set_layer(n, RangeRoom.LAYER)


static func make(of_info: Dictionary) -> RangeHall:
	var h := RangeHall.new()
	h.name = "Hall"
	h.info = of_info
	(of_info.range as Node3D).add_child(h)
	h.fx = Fx.new()
	h.add_child(h.fx)
	h._sides()
	for i in 3:
		var l := RangeLane.make(i, h)
		h.add_child(l)
		h.lanes.append(l)
		RoomDressing._set_layer(l, RangeRoom.LAYER)
		for c in l.carts:
			for n in 2:
				(c.node.get_child(n) as VisualInstance3D).layers |= 1 << (RangeDown.DROID_LAYER - 1)      # (or he'd stand on a shadow)
	h.show_lanes()
	h._kerbs()
	return h


## The low walls between the lanes, for what falls off a droid to stop at.
func _kerbs() -> void:
	var body := StaticBody3D.new()
	body.collision_layer = Solid.LAYER
	body.collision_mask = 0
	add_child(body)
	for x: float in RangeRoom.SPLIT + RangeDown.SIDES:
		var shape := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = Vector3(RangeDown.THICK, RangeDown.HIGH, RangeDown.TO - RangeDown.FROM)
		shape.shape = b
		shape.position = Vector3(x, RangeDown.HIGH / 2.0, (RangeDown.TO + RangeDown.FROM) / 2.0)
		body.add_child(shape)


## Everything it'll need, made and drawn once while the ship loads, or the
## first droid out would stop the picture for a moment.
func warm(on: bool) -> void:
	if on:
		for k in 2:
			var c := lanes[1].carts[k]
			lanes[1].send(c, {"kind": ["b1", "b2"][k], "far": 6.0 + 3.0 * k, "sheet": k == 0})
			c.node.position.z = RangeRoom.LINE + 6.0 + 3.0 * k
		for l in lanes:
			for c in l.carts:
				for k in ["b1", "b2"]:
					l._droid(c, k)
			l._droid(l.carts[0], "b1")
		var at := Vector3(RangeRoom.LANES[1], 1.4, RangeRoom.LINE + 4.0)
		fire(at, at + Vector3(0, 0, 9), 1, "")
		fire(at, at + Vector3(0, 0, 9), 1, "", 1.0, RED)
		var loud := fx.heard
		fx.heard = -80.0
		for what in ["armour", "shield", "ground"]:
			fx.impact(at + Vector3(0.5, 0, 1), Vector3.BACK, what, BLUE, 0.8)
		fx.strike(at + Vector3(-0.5, 0, 1), Vector3.BACK, BLUE, 1.0, 8.0)
		fx.heard = loud
		fx.mark(at + Vector3(0, 0, 2), Vector3.FORWARD, 0.2, BLUE)
		RangeHands._lathe(self, CrewShoot.SLEEVE[0], CrewShoot._cloth())
		_sleeve = get_child(-1) as MeshInstance3D
		_sleeve.layers = 1 << (RangeRoom.LAYER - 1)
		_sleeve.position = at + Vector3(0.3, 0, 1)
	else:
		if _sleeve != null:
			_sleeve.queue_free()
			_sleeve = null
		for b in _bolts:
			_away(b)
		_bolts.clear()
		fx.clear()
		for l in lanes:
			l.reset()
		show_lanes()


## The side walls, for what falls off a droid. (They reach far outside: a thin
## one would let a fast piece through.)
func _sides() -> void:
	var body := StaticBody3D.new()
	body.collision_layer = Solid.LAYER
	body.collision_mask = 0
	add_child(body)
	for x: float in [RangeRoom.X.x - 0.24, RangeRoom.X.y + 0.24]:
		var shape := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = Vector3(0.60, RangeRoom.H + 1.0, RangeRoom.END - RangeRoom.LINE)
		shape.shape = b
		shape.position = Vector3(x, RangeRoom.H / 2.0, (RangeRoom.LINE + RangeRoom.END) / 2.0)
		body.add_child(shape)


## Nobody here: it's all put away.
func clear() -> void:
	for l in lanes:
		l.reset()
	for b in _bolts:
		_away(b)
	_bolts.clear()
	fx.clear()
	for k in 6:
		_push[k] = 0.0
		_push_v[k] = 0.0
	_rubber()
	show_lanes()


# ================================================================ a frame of it

func tick(delta: float) -> void:
	for l in lanes:
		l.tick(delta)
	_flies(delta)
	_swings(delta)
	for i in 3:
		var want := 1.0 if lanes[i].name_ != "" else 0.0
		if _glow[i] != want:
			_glow[i] = move_toward(_glow[i], want, delta / 0.7)
			RangeDown.glow(info, i, smoothstep(0.0, 1.0, _glow[i]))
	show_lanes()


## The rubber: a droid shoves it out of its way, and it slaps back.
func _swings(delta: float) -> void:
	var moves := false
	for l in lanes:
		for c in l.carts:
			var near := 1.0 - clampf(absf(c.z - RangeRoom.GATE_Z) / 0.62, 0.0, 1.0)
			var want := 0.0
			if c.phase != RangeLane.HOME and near > 0.0 and absf(c.v) > 0.05:
				want = 1.25 * smoothstep(0.0, 0.5, near) * -signf(c.v)
			var left := delta
			while left > 0.0001:
				var dt := minf(left, 1.0 / 90.0)
				left -= dt
				_push_v[c.hole] += ((want - _push[c.hole]) * (260.0 if want != 0.0 else 46.0) - _push_v[c.hole] * (26.0 if want != 0.0 else 3.4)) * dt
				_push[c.hole] += _push_v[c.hole] * dt
			if absf(_push[c.hole]) > 0.002 or absf(_push_v[c.hole]) > 0.01:
				moves = true
	if moves or not _calm:
		_rubber()
	_calm = not moves


func _rubber() -> void:
	RangeRoom.rubber().set_shader_parameter("push", _push)


# ================================================================ bolts

## A shot down lane `lane`, from the muzzle at `from` to where `to` is, and on.
func fire(from: Vector3, to: Vector3, lane: int, by: String, power := 1.0, col := BLUE, size := 1.0) -> void:
	var b := Bolt.new()
	b.at = from
	b.way = (to - from).normalized()
	b.lane = lane
	b.by = by
	b.power = power
	b.col = col
	b.size = size
	b.long = YOURS if by == "you" else STREAK
	b.end = wall(from, b.way)
	b.left = b.end.d
	b.node = _streak(col, size)
	_put(b)
	_bolts.append(b)
	if by == "you":
		fx.flash(from + b.way * 0.3, col, 1.6 * size, 5.0, 0.1)      # (the rest of it rides on your gun: RangeHands)
	else:
		fx.muzzle(from, b.way, col, 0.42 * size)


## Where a shot along there ends if no droid's in the way: {d, n (out of it), what}.
static func wall(from: Vector3, way: Vector3) -> Dictionary:
	var out := {"d": 60.0, "n": Vector3.FORWARD, "what": "air"}
	for e in [[Vector3.LEFT, -(RangeRoom.X.y - 0.06), "cover"], [Vector3.RIGHT, RangeRoom.X.x + 0.06, "cover"], [Vector3.UP, 0.02, "ground"],
			[Vector3.DOWN, -(RangeRoom.H - 0.04), "cover"], [Vector3.FORWARD, -(RangeRoom.END - 0.60), "cover"]]:
		var n: Vector3 = e[0]
		var to := way.dot(n)
		if to >= -0.00001:
			continue
		var d := (float(e[1]) - from.dot(n)) / to
		if d > 0.0 and d < float(out.d):
			out = {"d": d, "n": n, "what": e[2]}
	# (the low walls between the lanes)
	for x: float in RangeRoom.SPLIT:
		if absf(way.x) < 0.001:
			break
		var d := (x - signf(way.x) * RangeDown.THICK / 2.0 - from.x) / way.x
		if d <= 0.0 or d >= float(out.d):
			continue
		var p := from + way * d
		if p.y < RangeDown.HIGH and p.z > RangeDown.FROM and p.z < RangeDown.TO:
			out = {"d": d, "n": Vector3(-signf(way.x), 0, 0), "what": "cover"}
	var at := from + way * float(out.d)
	if out.n == Vector3.FORWARD and at.y < RangeRoom.GATE.y:
		for c: float in RangeRoom.LANES:
			for s in [-1.0, 1.0]:
				if absf(at.x - c - s * RangeRoom.TRACK) < RangeRoom.GATE.x / 2.0 - 0.02:
					return {"d": float(out.d) + 0.25, "n": out.n, "what": "rubber", "hole": RangeRoom.LANES.find(c) * 2 + (0 if s > 0.0 else 1)}
	return out


## What you'd hit from here this very moment: a droid in that lane, or the wall.
func ahead(from: Vector3, way: Vector3, lane: int) -> Vector3:
	var w := wall(from, way)
	var to := from + way * float(w.d)
	var hit := lanes[lane].struck(from, to)
	return hit.at if not hit.is_empty() else to


func _flies(delta: float) -> void:
	for b in _bolts.duplicate():
		var step := minf(SPEED * delta, b.left)
		var next: Vector3 = b.at + b.way * step
		var hit := {}
		for l in lanes:
			if absf(b.at.x - l.position.x) > 2.6 and absf(next.x - l.position.x) > 2.6:
				continue
			var h := l.struck(b.at, next)
			if not h.is_empty() and float(h.k) < float(hit.get("k", 2.0)):
				hit = h
				hit.lane = l
		if not hit.is_empty():
			_hits(b, hit)
			_drop(b)
			continue
		b.at = next
		b.far += step
		b.left -= step
		if b.left <= 0.001:
			_ends(b)
			_drop(b)
		else:
			_put(b)


func _hits(b: Bolt, hit: Dictionary) -> void:
	var at: Vector3 = hit.at
	if hit.part == "sheet":
		fx.impact(at, b.way, "shield", Color(1.0, 0.75, 0.4), 0.7 * b.size)
		Sfx.play_from("hit_metal", self, at, 1.0, 0.1)
		var c: RangeLane.Cart = hit.cart
		c.lean_v += b.way.z * 0.7 * b.power
		return
	fx.strike(at, b.way, b.col, b.size, at.z - RangeRoom.LINE)
	(hit.lane as RangeLane).hurt(hit.cart, b.way, b.power, b.by, hit)


func _ends(b: Bolt) -> void:
	match String(b.end.what):
		"rubber":
			_push_v[b.end.hole] -= 1.6 * b.power
			_calm = false
			fx._pop("flare", b.at - b.way * 0.3, Color(b.col, 0.6), 0.2, 0.45, 0.1)
		"ground":
			fx.impact(b.at, b.way, "ground", b.col, 0.62 * b.size)
		"cover":
			fx.sparks(b.at, b.end.n, 7, Color(1.0, 0.7, 0.35), 0.8)
			fx._pop("flare", b.at + (b.end.n as Vector3) * 0.08, Color(b.col.lerp(Color.WHITE, 0.4), 1.0), 0.4 * b.size, 0.8 * b.size, 0.12)
			fx.mark(b.at, b.end.n, 0.26 * b.size, b.col)
			fx.flash(b.at + (b.end.n as Vector3) * 0.3, b.col, 1.4 * b.size, 2.6, 0.1)
			Sfx.play_from("hit_ground", self, b.at, -4.0, 0.1)


static var _mats := {}
## The light of a bolt: a hot core, and the glow it drags.
func _streak(col: Color, size: float) -> Node3D:
	var n: Node3D
	if _spare.is_empty():
		n = Node3D.new()
		var core := MeshInstance3D.new()
		var cap := CapsuleMesh.new()
		cap.radius = 0.5
		cap.height = 2.0
		cap.radial_segments = 8
		cap.rings = 2
		core.mesh = cap
		core.rotation.x = PI / 2.0
		core.name = "Core"
		n.add_child(core)
		for i in 2:
			var card := MeshInstance3D.new()
			card.mesh = QuadMesh.new()
			card.rotation = Vector3(-PI / 2.0, 0, 0)
			card.rotate(Vector3.BACK, PI / 2.0 * i)
			card.name = "Glow%d" % i
			n.add_child(card)
		for m: MeshInstance3D in n.get_children():
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			m.layers = 1 << (RangeRoom.LAYER - 1)
		add_child(n)
	else:
		n = _spare.pop_back()
	var key := col.to_html()
	if not _mats.has(key):
		_mats[key] = [Models.glow(col.lerp(Color.WHITE, 0.45), 1.0), BattleFx.paint("streak", Color(col, 0.95), true, false)]
	(n.get_node("Core") as MeshInstance3D).material_override = _mats[key][0]
	for i in 2:
		(n.get_node("Glow%d" % i) as MeshInstance3D).material_override = _mats[key][1]
	n.set_meta("size", size)
	n.visible = true
	return n


## Its tail never reaches back behind the muzzle.
func _put(b: Bolt) -> void:
	var long := clampf(b.far, 0.05, b.long)
	var s: float = b.size
	b.node.transform = Transform3D(Basis.looking_at(b.way, Vector3.UP), b.at)
	var core := b.node.get_node("Core") as Node3D
	core.scale = Vector3(0.034 * s, long * 0.40, 0.034 * s)
	core.position.z = long * 0.42
	for i in 2:
		var card := b.node.get_node("Glow%d" % i) as Node3D
		card.scale = Vector3(0.42 * s, long * 1.6, 1.0)      # (its picture fills two thirds of that)
		card.position.z = long * 0.5
	b.node.visible = b.far > 0.0


func _drop(b: Bolt) -> void:
	_bolts.erase(b)
	_away(b)


func _away(b: Bolt) -> void:
	b.node.visible = false
	_spare.append(b.node)


# ================================================================ the screens

var shown := {}                  ## lane -> what else its screen should say: {name, word, you}

## Every lane's own screen as it stands.
func show_lanes() -> void:
	var screens: Array = info.get("range_screens", [])
	for i in screens.size():
		var l := lanes[i]
		var page := {"name": l.name_ if l.name_ != "" else "Lane %d" % (i + 1)}
		if l.of > 0:
			page.merge({"hits": l.hits, "gone": l.gone, "of": l.of})
		page.merge(shown.get(i, {} if l.name_ != "" or l.of > 0 else {"word": "Free"}), true)
		(screens[i] as RangeScreen).show_page(page)


## The board: who has done how well in a round of twenty, the best first.
func show_board(rows: Array) -> void:
	(info.range_board as RangeScreen).show_page({"rows": rows})
