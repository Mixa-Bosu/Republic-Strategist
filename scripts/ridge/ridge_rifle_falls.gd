class_name RidgeRifleFalls
extends Node3D
## A DC-15A that has slipped out of the hands of a man who goes down in the trench.
## It is a bar with two ends: it comes down on the boards, on the lip or over his
## legs, slides off, turns along the trench (across it there is no room for it) and
## stays as it lies, on its side.
##
##   RidgeRifleFalls.new().setup(man, push)      (after man.dies; gone with what else he dropped)

const BUTT := 0.36               # its ends (its own space)
const MUZZLE := -0.88
const HEAVY_AT := 0.36           # where it balances, from its butt to its muzzle
const THICK := 0.045             # half of that, on its side
const STEP := 1.0 / 120.0
const PULL := 9.8
const STEPS_UP := 0.16           # what is so much higher than it is a wall
const EVERY: Array[float] = [0.0, 0.2, 0.4, 0.6, 0.8, 1.0]
const HIM := {"hl": 0.115, "hr": 0.115, "wa": 0.12, "ch": 0.135, "sl": 0.095, "sr": 0.095, "hd": 0.135, "kl": 0.08, "kr": 0.08, "al": 0.08, "ar": 0.08}

var still := false               ## it lies there
var _tops: RidgeLongRifle.Tops
var _rag: Ragdoll
var _man: RidgeTrenchMan
var _model: Node3D
var _push := Vector3.ZERO
var _size := 1.0
var _a := Vector3.ZERO           # its butt and its muzzle, now and a step ago
var _b := Vector3.ZERO
var _a0 := Vector3.ZERO
var _b0 := Vector3.ZERO
var _long := 1.0
var _side := Vector3.RIGHT       # its left side
var _rolls := 0.0                # how fast it turns about itself
var _touches := 0.0
var _left := 0.0
var _quiet := 0.0
var _secs := 0.0
var _rang := 0.0


func setup(man: RidgeTrenchMan, push: Vector3) -> RidgeRifleFalls:
	_man = man
	_rag = man.rag
	_tops = (man.rig.hold as RidgeLongRifle).tops
	_push = push
	man.place.add_child(self)
	return self


## The doll has let go of it by now: this one instead of the one it made.
func _takes() -> bool:
	if _rag.dropped.is_empty():
		return false
	var it := _rag.dropped[0]
	var x := it.global_transform
	_model = it.duplicate(0) as Node3D
	add_child(_model)
	_rag.dropped[0] = self
	it.queue_free()
	_size = x.basis.get_scale().x
	var way := -x.basis.z.normalized()
	_a = x.origin - way * BUTT * _size
	_b = x.origin - way * MUZZLE * _size
	_long = _a.distance_to(_b)
	_side = x.basis.x.normalized()
	# (as fast as he went, and what hit him has some of it too: his right hand keeps it a moment longer)
	var v: Vector3 = (_man.rig.hold as RidgeLongRifle).goes() * 0.8 + _push * Vector3(0.22, 0.15, 0.22)
	_a0 = _a - v * STEP
	_b0 = _b - (v * 0.7 + Vector3(0, 0.25, 0)) * STEP
	_rolls = randf_range(-1.6, 1.6)
	_shows()
	return true


func _process(dt: float) -> void:
	if not is_instance_valid(_rag):
		queue_free()
		return
	if still or _model == null and not _takes():
		return
	_secs += dt
	_left += minf(dt, 0.05)
	while _left >= STEP:
		_left -= STEP
		_step()
	_shows()
	var slow := maxf((_a - _a0).length(), (_b - _b0).length()) / STEP < 0.05
	_quiet = _quiet + dt if slow and _touches > 0.0 else 0.0
	still = _quiet > 0.35 and _rag.still or _secs > 6.0


func _step() -> void:
	var keeps := 0.982 if _touches > 0.0 else 0.999
	var va := (_a - _a0) * keeps
	var vb := (_b - _b0) * keeps
	_a0 = _a
	_b0 = _b
	var from_a := _a
	var from_b := _b
	var g := Vector3(0, -PULL * STEP * STEP, 0)
	_a += va + g
	_b += vb + g
	# (down between the walls it can't lie across: it slips round)
	var way := (_b - _a).normalized()
	var low := (_a.y + _b.y) * 0.5 < _tops.at((_a.x + _b.x) * 0.5, (_a.z + _b.z) * 0.5) + 0.75
	if low and absf(way.x) > 0.35 and (absf(way.y) > 0.12 or _touches <= 0.0):
		var turn := Vector3(0, 0, signf(way.z) if absf(way.z) > 0.02 else 1.0) * 3.4 * absf(way.x) * STEP * STEP
		_b += turn
		_a -= turn
	if absf(way.y) > 0.8:            # (nor does it stay standing)
		_b.z += (signf(way.z) if absf(way.z) > 0.01 else 1.0) * 3.0 * STEP * STEP
	_touches = maxf(0.0, _touches - STEP * 4.0)
	for i in 3:
		_keeps_long()
		_off_him()
		for s in EVERY:
			_meets(s)
	# (caught between him and the table it works its way out; it isn't shot out)
	_calmly(from_a, from_b)
	_keeps_long()
	# On something it comes to lie on its side.
	var w := (_b - _a).normalized()
	_side = (_side - w * _side.dot(w)).normalized().rotated(w, _rolls * STEP)
	if _touches > 0.0:
		_rolls *= 1.0 - 6.0 * STEP
		var flat := Vector3.UP - w * w.y
		if flat.length() > 0.3:
			flat = flat.normalized() * (1.0 if _side.y >= 0.0 else -1.0)
			_side = _side.rotated(w, _side.signed_angle_to(flat, w) * minf(1.0, 11.0 * STEP * _touches))


## No end of it goes further in a step than a thing that falls does.
func _calmly(from_a: Vector3, from_b: Vector3) -> void:
	for i in 2:
		var from := from_a if i == 0 else from_b
		var go := (_a if i == 0 else _b) - from
		var to := go.limit_length(7.0 * STEP)
		to.y = minf(to.y, 1.4 * STEP)
		if i == 0:
			_a = from + to
			_a0 += to - go
		else:
			_b = from + to
			_b0 += to - go


func _keeps_long() -> void:
	var d := _b - _a
	var off := d.length() - _long
	var by := d.normalized() * off
	_a += by * (1.0 - HEAVY_AT) * 0.8        # (its muzzle is the light end)
	_b -= by * (1.0 - (1.0 - HEAVY_AT) * 0.8)


## Moved so that the point `s` of the way along it goes there. `gently`: as much of
## that as doesn't throw it.
func _shift(s: float, by: Vector3, gently := 0.0) -> void:
	var u := 1.0 - s
	var k := 1.0 / (u * u + s * s)
	_a += by * u * k
	_b += by * s * k
	_a0 += by * u * k * gently
	_b0 += by * s * k * gently


func _meets(s: float) -> void:
	var p := _a.lerp(_b, s)
	var deep := _tops.at(p.x, p.z) + THICK * _size - p.y
	if deep <= 0.0:
		return
	var by := Vector3(0, deep, 0)
	if deep > STEPS_UP:              # (into a wall: out of it, whichever way is nearest)
		by = _out_of(p)
	var was := _a0.lerp(_b0, s)
	var hard := (was - p).dot(by.normalized()) / STEP
	if hard > 0.9 and _secs - _rang > 0.12:
		Sfx.play_from("hit_metal", get_parent(), p, clampf(-17.0 + hard * 3.2, -16.0, -6.0), 0.1, 1.25 if s < 0.5 else 1.4)
		_rang = _secs
	_shift(s, by, 0.0 if deep <= 0.03 else 0.6 if deep <= STEPS_UP else 1.0)
	_touches = 1.0
	# (wood and mud: it doesn't slide far)
	var slid := p - was
	slid -= by.normalized() * slid.dot(by.normalized())
	var rubs := 0.10 if deep <= STEPS_UP else 0.04
	var u := 1.0 - s
	_a0 += slid * u * rubs
	_b0 += slid * s * rubs


func _out_of(p: Vector3) -> Vector3:
	for i in range(1, 9):
		for k in 8:
			var o := Vector3.RIGHT.rotated(Vector3.UP, TAU * k / 8.0) * 0.05 * i
			if _tops.at(p.x + o.x, p.z + o.z) + THICK <= p.y + STEPS_UP:
				return o
	var to := _rag.middle() - p      # (deep in it: back to where he is)
	to.y = 0.0
	return to.limit_length(0.02)


## Not through him: over him, or beside him.
func _off_him() -> void:
	for k: String in HIM:
		var c := _rag.point(k)
		var d := _b - _a
		var s := clampf((c - _a).dot(d) / d.length_squared(), 0.0, 1.0)
		var o := _a + d * s - c
		var near: float = (float(HIM[k]) + THICK) * _size
		var far := o.length()
		if far < near and far > 0.001:
			o.y = maxf(o.y, 0.02)
			_shift(s, o.normalized() * (near - far) * 0.4, 0.8)


func _shows() -> void:
	var z := (_a - _b).normalized()
	var x := (_side - z * _side.dot(z)).normalized()
	var b := Basis(x, z.cross(x), z)
	_model.global_transform = Transform3D(b.scaled_local(Vector3.ONE * _size), _a - z * BUTT * _size)
