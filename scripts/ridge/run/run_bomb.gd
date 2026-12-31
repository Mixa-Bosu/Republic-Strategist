class_name RunBomb
extends Node3D
## A thermal detonator on its way (RunTube): it turns over in the air, comes off
## the walls, falls on its side, rolls out and goes off.

const FUSE := 2.3
const R := RunTube.R
const WEIGHT := 11.0
const FALLS_OVER := 13.0         ## how quickly it lies down on its side
const ROLLS := 1.5               ## how soon it stops, over the ground
const SLIDES := 6.5              ## ... and along itself, where it can't roll

signal off(at: Vector3)

var land: RunLand
var vel := Vector3.ZERO
var t := 0.0
var _spin := Vector3.ZERO
var _tube: RunTube
var _heard := 0.0
var _lies := false


## from: where it leaves his hand, and how it lies in it.
static func thrown(l: RunLand, from: Transform3D, v: Vector3) -> RunBomb:
	var b := RunBomb.new()
	b.land = l
	b.vel = v
	# (over its own middle, end over end, a little askew)
	var side := v.cross(Vector3.UP).normalized()
	b._spin = -side * randf_range(7.0, 11.0) + Vector3(randf_range(-2, 2), randf_range(-2, 2), randf_range(-2, 2))
	b._tube = RunTube.make(b)
	b._tube.lit(true)
	b._tube.pressed(1.0)
	l.add_child(b)
	b.transform = Transform3D(from.basis.orthonormalized(), from.origin)
	return b


func tick(dt: float) -> void:
	t += dt
	_heard -= dt
	_tube.lit(fmod(t, lerpf(0.36, 0.09, clampf(t / FUSE, 0.0, 1.0))) < 0.06 + 0.1 * (1.0 - t / FUSE))
	var left := dt
	while left > 0.0001:
		var d := minf(left, 0.02)
		left -= d
		_goes(d)
		_turns(d)
	if t >= FUSE:
		off.emit(global_position)
		queue_free()


## How much the ground rises along it, for its length of one.
func _rises(way: Vector3) -> float:
	var end := Vector3(way.x, 0.0, way.z) * RunTube.HALF
	var up := (land.under(position + end) - land.under(position - end)) / (2.0 * RunTube.HALF)
	return up if absf(up) < 0.8 else 0.0      # (more is the edge of something)


## How far its lowest corner is under its middle, the way it lies now.
func _low() -> float:
	var up := absf(basis.x.y - _rises(basis.x))
	return RunTube.HALF * up + R * sqrt(maxf(0.0, 1.0 - up * up))


func _turns(d: float) -> void:
	if _lies:
		# (down on its side, and round with the way it goes)
		var flat := Vector3(basis.x.x, 0.0, basis.x.z)
		if flat.length() > 0.02:
			flat = flat.normalized()
			var tips := basis.x.cross(Vector3(flat.x, _rises(flat), flat.z).normalized())
			if tips.length() > 0.0001:
				basis = Basis(tips.normalized(), asin(clampf(tips.length(), 0.0, 1.0)) * (1.0 - exp(-FALLS_OVER * d))) * basis
		_spin = Vector3.UP.cross(vel) / R
		_spin = basis.x * _spin.dot(basis.x)
	if _spin.length() > 0.05:
		basis = Basis(_spin.normalized(), _spin.length() * d) * basis
	basis = basis.orthonormalized()


func _goes(d: float) -> void:
	vel.y -= WEIGHT * d
	var to := position + vel * d
	var far := position.distance_to(to)
	if far > 0.0001:
		var h := land.solids.ray(position, to + (to - position).normalized() * R)
		if not h.is_empty():
			var n: Vector3 = h.get("n", -vel.normalized())
			vel = vel.bounce(n) * 0.42
			_knocks("hit_metal")
			return
	# The walls and the floor of the trench, and the ground beside it.
	var low := _low()
	var g := land.under(Vector3(to.x, position.y, to.z))
	if to.y - low < g:
		if g - (position.y - low) > 0.35:
			# (the wall: back off it)
			var a := land.in_trench(position.x + vel.x * d, position.z)
			var b := land.in_trench(position.x, position.z + vel.z * d)
			if not a or b:
				vel.x *= -0.35
			if not b or a:
				vel.z *= -0.35
			_knocks("hit_ground")
			return
		to.y = g + low
		if vel.y < -0.9:
			_knocks("grenade_bounce")
			vel = Vector3(vel.x * 0.62, -vel.y * 0.34, vel.z * 0.62)
			_lies = false
		else:
			_lies = true
			vel.y = 0.0
			var along := basis.x * vel.dot(basis.x)
			along.y = 0.0
			vel = (vel - along) * exp(-ROLLS * d) + along * exp(-SLIDES * d)
	else:
		_lies = _lies and to.y - low - g < 0.01
	position = to


func _knocks(what: String) -> void:
	_spin = _spin * -0.35 + Vector3(randf_range(-5, 5), randf_range(-5, 5), randf_range(-5, 5))
	if _heard <= 0.0:
		_heard = 0.12
		Sfx.play_from(what, land, position, -4.0 + minf(vel.length(), 6.0), 0.1)
