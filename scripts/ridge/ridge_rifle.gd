class_name RidgeRifle
extends RefCounted
## The rifle Lieutenant Rook gives you to clean, which he has cleaned already.
## It is in somebody's two hands all the way: across him as he stands, held out
## between the two of them, over the knees of whoever sits.
##
##   [do rifle ID]           he has it in both hands before him
##   [do rifle ID looks]     up before his eyes; [do rifle ID] has it down again
##   [do rifle ID port]      close to him, its muzzle up: that's how he walks with it
##   [do rifle ID ID]        he gives it to the other one, and a cloth with it   [wait_cue rifle]
##                           (one of them stands, the other sits; either way)
##   [do rifle ID cleans]    whoever sits with it rubs it down
##   [do rifle ID rests]     and stops: his hands lie on it
##   [do rifle ID off]       it's gone
##
## The rifle's own frame (RoomDressing.weapon): its barrel is +z, its top +y, and
## its zero is at the bolt; the end of the stock is 0.39 behind that, the
## muzzle 0.88 before it. A man's frame: x to his left, y up, z ahead.

const AXIS := 0.042                       # its middle is so far above its zero
const STOCK := -0.265                     # where his one hand has it: the neck of the stock ...
const FORE := 0.455                       # ... and the other: under the barrel's shroud
const NEAR := [-0.045, 0.205]             # whoever takes it has it between those two
const LAP := 0.722                        # over the knees of somebody on the bench
const OUT := Vector3(0.0, 0.955, 0.485)   # and between them, as seen by him
const SHIFT := 0.17                       # its zero is so far to his left there: its middle is over his knees
## How somebody has it who stands (_across): where its zero is before his chest,
## which way its barrel goes, which way its top.
const HOLDS := {
	"": [Vector3(-0.115, -0.185, 0.325), Vector3(0.965, 0.22, 0.10), Vector3(-0.10, 0.90, 0.42)],
	"looks": [Vector3(-0.085, 0.045, 0.365), Vector3(0.93, 0.36, 0.10), Vector3(0.0, 0.62, 0.78)],
	"port": [Vector3(-0.075, -0.115, 0.300), Vector3(0.52, 0.85, 0.05), Vector3(-0.55, 0.30, 0.76)],
}
const UNDER := Vector3(0.62, -1.0, -0.25) # elbows
const WIPES := Vector2(0.17, 0.70)        # the cloth goes from here to there along it

var acts: ShipActs
var gun: Node3D
var rag: Node3D
var has := ""                             # who has it
var _x := Transform3D.IDENTITY            # where it is (world)
var _from := Transform3D.IDENTITY
var _to := Callable()
var _u := 1.0
var _takes := 1.0
var _arc := 0.0
var _wipes := false
var _rub := 0.36                          # where the cloth is along it
var _t := 0.0


func _init(a: ShipActs) -> void:
	acts = a
	acts.ticked.connect(_tick)


func cue(who: String, how: String) -> void:
	match how:
		"", "looks", "port":
			_carries(who, how)
		"off":
			_gone()
		"cleans":
			_cleans(who)
		"rests":
			_rests(who)
		_:
			if acts.man(how) != null:
				_give(who, how)


func _make() -> void:
	gun = RoomDressing.weapon("dc15a")
	rag = Node3D.new()
	var c := LiveSet.worn(Color("a59b83"), 0.5, 0.7, 0.95, 0.0, 0.0)
	VetKit.box(rag, Vector3(0.080, 0.010, 0.098), Vector3.ZERO, c, Vector3(3, 8, 2))
	VetKit.box(rag, Vector3(0.050, 0.009, 0.060), Vector3(0.012, 0.007, -0.014), c, Vector3(-4, -24, 5))
	for n: Node3D in [gun, rag]:
		n.top_level = true
		acts.place.add_child(n)
		LiveStage.show_up(n)
	rag.visible = false


func _gone() -> void:
	for id in acts.stage.men if acts.stage != null else {}:
		if id == has:
			_free(id)
	has = ""
	for n in [gun, rag]:
		if is_instance_valid(n):
			n.queue_free()
	gun = null
	rag = null


func _free(id: String) -> void:
	var h := acts.hands(id)
	if h == null:
		return
	if is_instance_valid(rag):
		h.drop(rag)
	h.free_up()
	h.lean = 0.0
	h.closed.clear()
	acts.man(id).full = false


func _tick(delta: float) -> void:
	_t += delta
	if gun == null or not is_instance_valid(gun) or not _to.is_valid():
		return
	var want: Transform3D = _to.call()
	if _u < 1.0:
		_u = minf(1.0, _u + delta / _takes)
		var e := TrooperRig.ease(_u)
		_x = _from.interpolate_with(want, e)
		_x.origin.y += _arc * sin(PI * e)
	else:
		_x = want
	gun.global_transform = _x
	if _wipes:
		# (long strokes, now and then a short one, and he moves on along it)
		var way := lerpf(WIPES.x, WIPES.y, 0.5 + 0.5 * sin(_t * 0.31 + 0.6)) + sin(_t * 2.7) * (0.085 + 0.03 * sin(_t * 0.8))
		_rub = move_toward(_rub, clampf(way, WIPES.x - 0.02, WIPES.y + 0.04), delta * 0.55)


func _goes(to: Callable, secs: float, arc := 0.0) -> void:
	_from = _x
	_to = to
	_u = 0.0
	_takes = maxf(secs, 0.01)
	_arc = arc


# ---------------------------------------------------------------- where it is

## Lying so that its barrel points `way` and its top `up`.
static func _lies(at: Vector3, way: Vector3, up: Vector3) -> Transform3D:
	var z := way.normalized()
	var y := (up - z * up.dot(z)).normalized()
	return Transform3D(Basis(y.cross(z), y, z), at - y * AXIS)


## Across somebody who stands, its barrel to his left (HOLDS).
func _across(m: LiveMan, how: String) -> Transform3D:
	var h: Array = HOLDS[how]
	return m.rig.global_transform.orthonormalized() * ShipActs.front(m) * _lies(h[0], h[1], h[2])


## Over his knees, or held out over them: flat, its top away from him.
func _over(m: LiveMan, at: Vector3) -> Transform3D:
	return m.rig.global_transform.orthonormalized() * _lies(at + Vector3(SHIFT, 0, 0), Vector3(-1.0, 0.0, 0.0), Vector3(0.0, 0.10, 0.99))


## A hand under it at `z` along its barrel, as that man sees it. (its zero is its
## bolt; the barrel's shroud is thicker than the neck of its stock)
func _under(m: LiveMan, z: float, side: float) -> Array:
	var inv := m.rig.global_transform.orthonormalized().affine_inverse()
	var x := inv * _x
	var thick := 0.021 if z < 0.0 else 0.043
	var p := x * Vector3(0, AXIS, z) + Vector3.DOWN * thick
	return [p, Vector3(-side * 0.30, 0.10, 0.95).normalized(), Vector3(side * 0.10, 0.99, -0.10).normalized(), 0.62]


# ---------------------------------------------------------------- who has it

func _carries(who: String, how: String) -> void:
	var m := acts.man(who)
	if m == null:
		return
	if gun == null:
		_make()
		_x = _across(m, how)
		_to = _across.bind(m, how)
		_u = 1.0
		gun.global_transform = _x
	else:
		_goes(_across.bind(m, how), 0.9)
	has = who
	m.full = true
	acts._loose(m, true)
	_two(m, 0.01 if _u >= 1.0 else 0.4)


## It lies over the knees of whoever sits there, before anybody saw it get there.
func _laid(who: String) -> void:
	var m := acts.man(who)
	if gun != null or m == null:
		return
	_make()
	_to = _over.bind(m, Vector3(0, LAP, 0.27))
	_x = _to.call()
	_u = 1.0
	gun.global_transform = _x
	rag.visible = true
	has = who
	m.full = true


## Both hands of whoever stands with it: at the neck of the stock, and under the
## barrel.
func _two(m: LiveMan, takes: float) -> void:
	var h := ShipHands.of(m)
	h.arms.wrist = Vector2(52.0, 32.0)
	# (its barrel is to his left)
	h.to("r", "stock", func(): return _under(m, STOCK, -1.0), takes, UNDER)
	h.to("l", "fore", func(): return _under(m, FORE, 1.0), takes, UNDER)


func _give(from: String, to: String) -> void:
	var a := acts.man(from)
	var b := acts.man(to)
	if gun == null and not acts.sits(a):
		_carries(from, "")
	var down := acts.sits(b)
	var low := b if down else a             # who sits
	if not down:
		_rests(from)
	else:
		await acts._turned(a, func(): return b.rig.global_position, 0.25)
	var ha := ShipHands.of(a)
	var hb := ShipHands.of(b)
	a.hears(b.eyes(), 0.0)
	# between them
	_goes(_over.bind(low, OUT), 0.95, 0.03)
	(ha if down else hb).lean = 15.0
	(ha if down else hb).sink = 0.03
	b.hears(gun.global_position, 0.15)
	await acts.wait(0.5)
	if gun == null or not is_instance_valid(gun):
		return
	if down:
		# (his two come in between the other's)
		hb.arms.wrist = Vector2(52.0, 32.0)
		hb.to("l", "takes", func(): return _under(b, NEAR[0], 1.0), 0.7, UNDER)
		hb.to("r", "takes", func(): return _under(b, NEAR[1], -1.0), 0.7, UNDER)
	else:
		_two(b, 0.7)
	await acts.wait(0.75)
	if gun == null or not is_instance_valid(gun):
		return
	Sfx.play_from("job_cloth", acts.place, gun.global_position, -13.0, 0.1, 0.9)
	has = to
	a.full = false
	b.full = true
	ha.free_up()
	ha.lean = 0.0
	ha.sink = 0.0
	if down:
		if rag != null:
			rag.visible = true
			hb.keep(rag, _on_it)
		await acts.wait(0.18)
		_goes(_over.bind(b, Vector3(0, LAP, 0.27)), 0.85)
		await acts.wait(0.9)
		_rests(to)
	else:
		if rag != null:                     # (he keeps the cloth)
			ha.keep(rag, "r", Transform3D(Basis.IDENTITY, Vector3(0, 0.008, 0.03)))
			ha.closed["r"] = 0.4
			ha.to("r", "knee", func(): return [Vector3(-0.17, 0.665, 0.33), Vector3(0.25, -0.12, 0.95), Vector3(0.1, -1.0, 0.0), 0.35], 0.8, Vector3(0.9, -0.6, -0.4))
		acts._loose(b, true)
		await acts.wait(0.15)
		hb.lean = 0.0
		hb.sink = 0.0
		_goes(_across.bind(b, ""), 0.95)
		await acts.wait(0.8)
	ha.arms.wrist = Vector2.ZERO if down else ha.arms.wrist
	acts.place.done.emit("rifle")


## The cloth as it lies on the barrel.
func _on_it() -> Transform3D:
	return Transform3D(_x.basis.orthonormalized() * Basis(Vector3.BACK, PI / 2.0), _x * Vector3(0, AXIS, _rub)) * Transform3D(Basis.IDENTITY, Vector3(0, 0.040, 0))


func _rests(who: String) -> void:
	var m := acts.man(who)
	var h := acts.hands(who)
	if m == null or h == null:
		return
	_laid(who)
	_wipes = false
	h.lean = 4.0
	h.to("l", "holds", func(): return _under(m, -0.20, 1.0), 0.7, Vector3(0.9, -0.8, -0.3))
	h.to("r", "rag", _hand_on.bind(m), 0.7, Vector3(0.95, -0.55, -0.3))
	if rag != null and not h.has(rag):
		h.keep(rag, _on_it)


func _cleans(who: String) -> void:
	var m := acts.man(who)
	var h := acts.hands(who)
	_laid(who)
	if m == null or h == null or has != who:
		return
	_rests(who)
	h.lean = 12.0
	_wipes = true
	m.look = m.rig.global_transform * Vector3(-0.05, LAP, 0.28)


## His right hand on the cloth, down on it from above.
func _hand_on(m: LiveMan) -> Array:
	var x := m.rig.global_transform.orthonormalized().affine_inverse() * _on_it()
	return [x.origin + Vector3(0, 0.008, 0), Vector3(0.50, -0.12, 0.86), Vector3(0.0, -1.0, 0.0), 0.35]
