class_name RunBomb
extends Node3D
## A thermal detonator on its way: it flies, comes off the walls, rolls out and
## goes off.

const FUSE := 2.3
const R := 0.062
const WEIGHT := 11.0

signal off(at: Vector3)

var land: RunLand
var vel := Vector3.ZERO
var t := 0.0
var _spin := Vector3.ZERO
var _lamp: MeshInstance3D
var _heard := 0.0


static func thrown(l: RunLand, from: Vector3, v: Vector3) -> RunBomb:
	var b := RunBomb.new()
	b.land = l
	b.vel = v
	b._spin = Vector3(randf_range(-9, 9), randf_range(-9, 9), randf_range(-9, 9))
	b._build()
	l.add_child(b)
	b.position = from
	return b


func _build() -> void:
	var m := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = R
	s.height = R * 2.0
	s.radial_segments = 20
	s.rings = 10
	m.mesh = s
	m.material_override = Models.mat(Color("9aa2ac"), 0.8, 0.32)
	add_child(m)
	for e: Array in [[0.0645, 0.020, Models.glow(Color("ff3a2a"), 1.0)], [0.066, 0.006, Models.mat(Color("2b2f35"), 0.6, 0.5)]]:
		var c := CylinderMesh.new()
		c.top_radius = e[0]
		c.bottom_radius = e[0]
		c.height = e[1]
		c.radial_segments = 20
		var n := MeshInstance3D.new()
		n.mesh = c
		n.material_override = e[2]
		add_child(n)
		if _lamp == null:
			_lamp = n
		else:
			n.position.y = 0.022
	var k := CylinderMesh.new()
	k.top_radius = 0.016
	k.bottom_radius = 0.018
	k.height = 0.022
	k.radial_segments = 12
	var knob := MeshInstance3D.new()
	knob.mesh = k
	knob.position.y = R + 0.006
	knob.material_override = Models.mat(Color("2b2f35"), 0.6, 0.45)
	add_child(knob)


func tick(dt: float) -> void:
	t += dt
	_heard -= dt
	_lamp.visible = fmod(t, lerpf(0.36, 0.09, clampf(t / FUSE, 0.0, 1.0))) < 0.06 + 0.1 * (1.0 - t / FUSE)
	var left := dt
	while left > 0.0001:
		var d := minf(left, 0.02)
		left -= d
		_goes(d)
	basis = (Basis(_spin.normalized(), _spin.length() * dt) * basis).orthonormalized() if _spin.length() > 0.05 else basis
	if t >= FUSE:
		off.emit(global_position)
		queue_free()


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
	var g := land.top(to.x, to.z) if not land.in_trench(to.x, to.z) else land.deck(to.x, to.z)
	if to.y - R < g:
		if g - (position.y - R) > 0.35:
			# (the wall: back off it)
			var a := land.in_trench(position.x + vel.x * d, position.z)
			var b := land.in_trench(position.x, position.z + vel.z * d)
			if not a or b:
				vel.x *= -0.35
			if not b or a:
				vel.z *= -0.35
			_knocks("hit_ground")
			return
		to.y = g + R
		if vel.y < -0.9:
			_knocks("grenade_bounce")
			vel = Vector3(vel.x * 0.62, -vel.y * 0.34, vel.z * 0.62)
		else:
			vel.y = 0.0
			vel *= exp(-2.6 * d)
			_spin *= exp(-3.0 * d)
	position = to


func _knocks(what: String) -> void:
	if _heard <= 0.0:
		_heard = 0.12
		Sfx.play_from(what, land, position, -4.0 + minf(vel.length(), 6.0), 0.1)
