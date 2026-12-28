class_name SoiHandOver
extends RefCounted
## The shutdown key from one man's hands into another's: he comes with it in his
## fist, lays it on his other palm to show it, holds it out with the handle
## first; the other one takes it by the handle, has a look at it, and hangs it
## on his belt. (Casper, Dec 28: "they are given a device by the 496th".)
##
##   var g := SoiHandOver.new(place, giver)     it is in his fist from here on
##   g.shows()                 `shown` once it lies on his palm
##   g.gives(taker)            `given` once the other one has it
##   g.belts()                 `hung` once it is on his belt
##   g.tick(dt)

signal shown
signal given
signal hung

const WRIST := Vector2(48.0, 26.0)              # degrees a wrist gives
const CARRIED := Vector3(-0.10, -0.115, 0.29)   # in front of him, from his chest: right of his middle, belt high
const BESIDE := Vector3(-0.045, 1.13, 0.0)     # where he holds it out: between the two of them, this high

var place: LivePlace
var a: LiveMan                 # who brings it
var b: LiveMan                 # and who gets it
var key: SoiKey
var t := 0.0
var _brings := true            # it is still his to hold
var _then: Array = []          # [when, what]


func _init(p: LivePlace, giver: LiveMan) -> void:
	place = p
	a = giver
	key = SoiKey.new()
	place.add_child(key)
	var h := ShipHands.on_rig(a.man)
	h.arms.wrist = WRIST
	h.keep(key, "r", SoiKey.fist("r", true))
	h.fist("r")
	h.closed["r"] = 0.85
	a.full = true
	# (up before him, not down beside his leg: a plate this size goes through it at
	# every step. Casper, Dec 28: "it clips through his leg")
	h.to("r", "carries", func(): return _hand(_carried(), SoiKey.fist("r", true), 0.85), 0.01, Vector3(0.75, -1.0, -0.35))


## How he carries it until he shows it: his forearm out before him at the
## height of his belt, the plate ahead of his knuckles.
func _carried() -> Transform3D:
	var c := ShipActs.front(a)
	return _held(c * CARRIED, c.basis * Vector3(0.45, -0.28, 0.85), c.basis * Vector3(0.62, 0.78, 0.0))


func tick(dt: float) -> void:
	t += dt
	# (nobody folds his arms with that in his fist)
	if _brings and _there() and a.doing == LiveMan.STAND and a.pose == "":
		a.pose = LiveMan.LOOSE[0]
		a._stand(0.5)
	for e: Array in _then.duplicate():
		if t >= float(e[0]):
			_then.erase(e)
			if _there():
				(e[1] as Callable).call()


func _there() -> bool:
	return is_instance_valid(key) and a != null and is_instance_valid(a.man) and (b == null or is_instance_valid(b.man))


func _in(secs: float, what: Callable) -> void:
	_then.append([t + secs, what])


## Where the key is in front of him: the middle of its handle, the way its
## plate looks, the way its handle runs. In his own frame.
static func _held(at: Vector3, plate: Vector3, bar: Vector3) -> Transform3D:
	var z := plate.normalized()
	var x := (bar - z * bar.dot(z)).normalized()
	return Transform3D(Basis(x, z.cross(x), z), at)


## A hand that holds it there: `lies` is how it lies in that palm.
static func _hand(k: Transform3D, lies: Transform3D, shut: float) -> Array:
	var p := k * lies.affine_inverse()
	return [p.origin, p.basis.z, p.basis.y, shut]


func shows() -> void:
	var h := ShipHands.on_rig(a.man)
	a.full = true
	if a.doing == LiveMan.STAND:
		a.pose = LiveMan.LOOSE[0]
		a._stand(0.6)
	# (up before him in his right fist, the plate down; his left hand comes under it)
	var near := func() -> Transform3D: return _held(ShipActs.front(a) * Vector3(0.05, -0.12, 0.33), Vector3(0.0, -0.80, 0.55), Vector3.RIGHT)
	h.to("r", "key", func(): return _hand(near.call(), SoiKey.fist("r", true), 0.0), 0.75, Vector3(0.95, -0.35, -0.1))
	h.lean = 3.0
	_in(0.35, func():
		h.grips("l", "under", 0.032)
		h.to("l", "under", func(): return _hand(near.call(), SoiKey.palm("l"), 0.0), 0.65, Vector3(0.6, -1.0, -0.2)))
	_in(1.12, func():
		h.keep(key, "l", SoiKey.palm("l"), 0.1)
		h.closed.erase("r"))
	_in(1.42, func():
		h.free_up("r")
		h.lean = 0.0
		shown.emit())


## Between them (world): the handle to whoever takes it, and up.
func _out() -> Transform3D:
	var p := a.rig.global_position
	var q := b.rig.global_position
	var way := Vector3(q.x - p.x, 0, q.z - p.z).normalized()
	var left := Vector3.UP.cross(way)
	return _held(p.lerp(q, 0.5) - way * 0.02 + left * BESIDE.x + Vector3.UP * BESIDE.y, Vector3.DOWN * 0.86 - way * 0.5, left)


func _of(m: LiveMan, lies: Transform3D, shut: float) -> Array:
	var x := _hand(_out(), lies, shut)
	var me := m.rig.global_transform
	var i := me.basis.orthonormalized().inverse()
	return [me.affine_inverse() * (x[0] as Vector3), i * (x[1] as Vector3), i * (x[2] as Vector3), x[3]]


func gives(taker: LiveMan) -> void:
	b = taker
	if b == null or b.man == null:
		given.emit()
		return
	var h := ShipHands.on_rig(a.man)
	var g := ShipHands.on_rig(b.man)
	g.arms.wrist = WRIST
	a.look = b
	h.to("l", "out", _of.bind(a, SoiKey.palm("l"), 0.0), 0.75, Vector3(0.6, -1.0, -0.2))
	h.lean = 4.0
	_in(0.45, func():
		b.look = key.global_position
		g.to("l", "takes", _of.bind(b, SoiKey.fist("l"), 0.12), 0.75, Vector3(0.9, -0.5, -0.1))
		g.lean = 4.0)
	_in(1.05, func(): g.closed["l"] = 0.85)
	_in(1.38, func():
		h.drop(key)
		g.keep(key, "l", SoiKey.fist("l"), 0.12)
		Sfx.play_at("job_cloth", key, -13.0)
		h.grips("l"))
	# (his own hand stays a moment, then goes down; the other one has a look at the plate)
	_in(1.55, func():
		h.free_up("l")
		h.lean = 0.0
		h.arms.wrist = Vector2.ZERO
		a.full = false
		_brings = false
		a.pose = ""
		g.lean = 0.0
		g.to("l", "sees", func() -> Array:
			var c := ShipActs.front(b)
			return [c * Vector3(0.10, -0.03, 0.31), c.basis * Vector3(-0.42, 0.74, 0.40), c.basis * Vector3(-0.72, -0.62, 0.30), 0.0], 0.85, Vector3(0.7, -1.0, -0.15)))
	_in(2.2, func():
		b.look = null
		given.emit())


func belts() -> void:
	if b == null or b.man == null:
		hung.emit()
		return
	var g := ShipHands.on_rig(b.man)
	b.look = null
	var from := t
	g.to("l", "belt", func() -> Array:
		var k := key.grip_at_belt(b.man)
		# (out round his hip, not through it, and home from outside)
		var me_ := b.rig.global_basis.orthonormalized()
		k.origin += (me_ * Vector3(0.17, 0.02, 0.17) - key.at_belt(b.man).basis.z * 0.09) * (1.0 - TrooperRig.ease(t - from, 0.36, 0.98))
		var x := _hand(k, SoiKey.fist("l"), 0.0)
		var me := b.rig.global_transform
		var i := me.basis.orthonormalized().inverse()
		return [me.affine_inverse() * (x[0] as Vector3), i * (x[1] as Vector3), i * (x[2] as Vector3), 0.0], 0.52, Vector3(1.0, -0.4, 0.0))
	_in(1.0, func():
		g.drop(key)
		key.on_belt(b.man, 0.2)      # (round the handle in his fist, till the plate lies in its holder)
		Sfx.play_at("charge_set", key, -20.0)
		g.closed.erase("l"))
	# (his fingers come off the handle first, then his arm goes round it, outside)
	_in(1.16, func():
		g.to("l", "off", func() -> Array:
			var x := _hand(key.grip_at_belt(b.man), SoiKey.fist("l"), 0.0)
			var me := b.rig.global_transform
			var i := me.basis.orthonormalized().inverse()
			var round_ := TrooperRig.ease(t - from, 1.28, 1.66)
			g._jobs["l"][3] = Vector3(1.0, -0.4, 0.0).lerp(Vector3(0.6, -0.8, -0.6), round_)
			var at := me.affine_inverse() * ((x[0] as Vector3) - (x[2] as Vector3) * 0.07 - (x[1] as Vector3) * 0.03)
			var points := (i * (x[1] as Vector3)).slerp(Vector3(-0.25, -0.35, 0.9).normalized(), round_)
			return [at + Vector3(0.10, 0.0, 0.20) * round_, points, (i * (x[2] as Vector3)).slerp(Vector3(-0.8, 0.6, 0.0).normalized(), round_), 0.0], 0.24, Vector3(1.0, -0.4, 0.0)))
	_in(1.2, func(): hung.emit())
	_in(1.6, func():
		g.free_up("l")
		g.arms.takes_longer("l", 0.8)     # (it turns right over on its way to his rifle)
		g.arms.wrist = Vector2.ZERO)


## They have been sent off, or the scene goes on without waiting: whoever should
## have it has it on his belt.
func hurry() -> void:
	_then.clear()
	_brings = false
	if a != null:
		a.full = false
	if not _there():
		return
	for m: LiveMan in [a, b]:
		if m != null:
			var h := ShipHands.on_rig(m.man)
			h.free_up()
			h.closed.clear()
			h.grips("l")
			h.drop(key)
			h.arms.wrist = Vector2.ZERO
			h.lean = 0.0
			m.look = null
	key.on_belt((b if b != null else a).man)
	hung.emit()
