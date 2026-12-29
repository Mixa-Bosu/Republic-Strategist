class_name FlightEject
extends Node3D
## Shot down: she rolls over burning, the canopy goes, you leave her on the
## seat's own rockets, and she blows up under you. Then it is quiet, and you
## hang there turning till somebody comes for you.

const GO := 0.95                     ## the canopy
const OUT := 1.12                    ## the seat
const BLOWS := 2.35                  ## the ship
const LONG := 6.6                    ## the whole of it

var part: FlightPart
var rig: TrooperRig
var seat: PilotSeat
var _spin := Vector3.ZERO
var _vel := Vector3.ZERO
var _lid: Node3D
var _lid_v := Vector3.ZERO
var _roll := 0.0
var _fire := 0.0
var _side := Vector3.RIGHT
var _eye := Vector3.ZERO
var _look := Vector3.ZERO
var _lamp: OmniLight3D
var _up := Vector3.UP
var _top := Vector3.UP


## The seat with you on it, ready before it is wanted.
func set_up(p: FlightPart, look: String) -> void:
	part = p
	scale = Vector3.ONE * FlightShip.SCALE
	_chair()
	rig = TrooperRig.create(1.83, Color.WHITE, look, false)
	add_child(rig)
	rig.transform = Transform3D(Basis(Vector3.UP, PI), Vector3(0, -PilotSeat.SEAT_TOP, 0.0))
	seat = PilotSeat.on_rig(rig, self)
	# Both fists on the loop between his knees, his boots drawn in.
	for s in ["l", "r"]:
		var k := -1.0 if s == "l" else 1.0
		seat.hold(s, Transform3D(Basis(Vector3.BACK, k * PI * 0.5), Vector3(k * 0.045, 0.16, -0.36)))
		seat.press(s, Transform3D(Basis(Vector3.RIGHT, deg_to_rad(14.0)), Vector3(k * 0.10, -0.40, -0.58)))
	seat.elbows = {"l": 0.4, "r": 0.4}
	rig.head_nod = 8.0
	_lamp = OmniLight3D.new()
	_lamp.omni_range = 3.0
	_lamp.light_color = Color(1.0, 0.62, 0.32)
	_lamp.light_energy = 0.0
	add_child(_lamp)
	_lamp.position = Vector3(0, -1.6, 1.2)
	hide()


func _chair() -> void:
	var steel := LiveSet.worn(Color("33363b"), 0.6, 0.6, 0.45, 0.6, 0.0, true)
	var cloth := LiveSet.worn(Color("3a1712"), 0.6, 0.7, 0.8, 0.0, 0.0, true)
	for b in [
			[Vector3(0.44, 0.07, 0.46), Vector3(0, -0.045, -0.05), 0.0, cloth], [Vector3(0.48, 0.10, 0.52), Vector3(0, -0.13, -0.04), 0.0, steel],
			[Vector3(0.42, 0.62, 0.07), Vector3(0, 0.30, 0.20), 7.0, cloth], [Vector3(0.48, 0.70, 0.08), Vector3(0, 0.30, 0.265), 7.0, steel],
			[Vector3(0.24, 0.16, 0.08), Vector3(0, 0.74, 0.27), 7.0, cloth], [Vector3(0.30, 0.20, 0.07), Vector3(0, 0.74, 0.325), 7.0, steel],
			[Vector3(0.40, 0.03, 0.22), Vector3(0, -0.42, -0.60), 14.0, steel],
			[Vector3(0.03, 0.40, 0.03), Vector3(-0.21, -0.28, -0.38), -32.0, steel], [Vector3(0.03, 0.40, 0.03), Vector3(0.21, -0.28, -0.38), -32.0, steel]]:
		var m := BoxMesh.new()
		m.size = b[0]
		_bit(m, b[1], Vector3(deg_to_rad(b[2]), 0, 0), b[3])
	for x in [-0.19, 0.19]:
		var c := CylinderMesh.new()
		c.top_radius = 0.055
		c.bottom_radius = 0.075
		c.height = 0.74
		c.radial_segments = 20
		_bit(c, Vector3(x, 0.16, 0.36), Vector3(deg_to_rad(7.0), 0, 0), steel)
	var loop := TorusMesh.new()
	loop.inner_radius = 0.035
	loop.outer_radius = 0.052
	_bit(loop, Vector3(0, 0.14, -0.36), Vector3(PI * 0.5, 0, 0), Models.glow(Color(1.0, 0.75, 0.1), 0.5))


func _bit(m: Mesh, at: Vector3, turned: Vector3, mat: Material) -> void:
	var g := MeshInstance3D.new()
	g.mesh = m
	g.material_override = mat
	g.position = at
	g.rotation = turned
	add_child(g)


func frame(was: float, t: float, dt: float) -> void:
	var w := part.w
	var s := w.ship
	if was <= 0.0:
		_roll = -1.0 if randf() < 0.5 else 1.0
		_vel = s.vel * 0.7
		_side = s.fwd().cross(Vector3.UP).normalized() * _roll
		_eye = w.cam.global_position
		_look = s.position
		w.cam.shake = 2.0
		s.craft.set_hurt(1.0)
		w.fx.pop(s.position, 1.8, _vel)
	# She falls away, nose dropping, burning.
	if t < BLOWS:
		_vel = _vel.lerp(s.fwd() * 15.0 + Vector3.DOWN * 3.0, 1.0 - exp(-dt * 0.9))
		s.position += _vel * dt
		s.pitch = clampf(s.pitch - dt * 0.12, -1.4, 1.4)
		s.rotation = Vector3(s.pitch, s.yaw, 0)
		# (level enough while the seat goes, over she goes after it)
		var spin := smoothstep(OUT + 0.15, BLOWS, t)
		s.body.rotation.z += _roll * dt * (0.55 * (1.0 - spin) + 4.2 * spin)
		s.body.rotation.x = sin(t * 7.0) * 0.05
		s.craft.burn(0.5 + randf() * 0.5 if fmod(t, 0.3) < 0.16 else 0.08)
		_fire -= dt
		if _fire < 0.0:
			_fire = 0.035
			var at := s.spot(Vector3(randfn(0, 1.4), 0.4, randf_range(0.0, 3.0)))
			w.fx.fire(at, randf_range(0.4, 1.0), 0.8, _vel * 0.75)
			if randf() < 0.3:
				w.fx.shards(at, 2, 0.05, 4.0, 0.8, _vel * 0.8)
	if was < GO and t >= GO:
		_lid = s.craft.canopy
		_lid.reparent(w)
		_lid_v = _vel + s.body.global_basis.y.normalized() * 13.0 - s.fwd() * 7.0
		w.fx.flash(s.spot(StarFighter.EYES), 1.6, Color(1.0, 0.85, 0.6), 0.12, 0.9)
		w.fx.shards(s.spot(StarFighter.EYES), 8, 0.03, 5.0, 0.8, _vel)
		Sfx.play("pod_launch", -4.0, 0.03, 1.2)
		w.cam.shake = 1.2
	if _lid != null:
		_lid.position += _lid_v * dt
		_lid.rotate(Vector3(0.8, 0.3, 0.5).normalized(), dt * 7.0)
	if was < OUT and t >= OUT:
		if s.pilot:
			s.pilot.rig.hide()
		global_transform = Transform3D(s.body.global_basis.orthonormalized().scaled(Vector3.ONE * FlightShip.SCALE), s.spot(StarFighter.SEAT))
		_vel_you = _vel + global_basis.y.normalized() * 15.0
		show()
		Sfx.play("fighter_launch", -3.0, 0.0, 1.35)
	if t >= OUT:
		_you(t, dt)
	if was < BLOWS and t >= BLOWS:
		s.craft.hide()
		w.big_boom(s.position, 6.0)
		w.boom(s.position, 2.6, _vel)
		w.fx.shards(s.position, 16, 0.16, 11.0, 2.6, _vel * 0.4)
	_camera(t, dt)


var _vel_you := Vector3.ZERO


func _you(t: float, dt: float) -> void:
	var w := part.w
	var up := global_basis.y.normalized()
	var burning := t < OUT + 0.75
	if burning:
		_vel_you += up * 11.0 * dt
		for x in [-0.19, 0.19]:
			var at := global_transform * Vector3(x, -0.28, 0.40)
			w.fx.flash(at, 0.55, Color(1.0, 0.8, 0.5), 0.05, 1.0, 0.2, 0.0, _vel_you)
			w.fx.fire(at - up * 0.12, 0.22, 0.4, _vel_you - up * 14.0)
	_lamp.light_energy = 1.4 if burning else 0.0
	_vel_you = _vel_you.lerp(_side * 1.6 + Vector3.UP * 0.8, 1.0 - exp(-dt * (0.25 if burning else 1.1)))
	position += _vel_you * dt
	# The rockets leave him turning, slower and slower.
	var k := smoothstep(OUT + 0.5, OUT + 1.6, t) * (1.0 - 0.75 * smoothstep(3.0, 5.0, t))
	rotate(global_basis.x.normalized(), dt * 0.55 * k)
	rotate(global_basis.z.normalized(), dt * 0.30 * k * _roll)
	# (and in the end round to where he's looked at, the planet behind him)
	var home := smoothstep(BLOWS + 0.2, BLOWS + 1.6, t)
	if home > 0.0:
		var f := _faces().rotated(Vector3.UP, -0.42 + (t - BLOWS) * 0.09)
		var want := Basis.looking_at(f, Vector3.UP.rotated(f, 0.34 - (t - BLOWS) * 0.12))
		var now := global_basis.orthonormalized().slerp(want, 1.0 - exp(-dt * 2.6 * home))
		global_basis = now.scaled(Vector3.ONE * FlightShip.SCALE)
	rig.head_turn = sin(t * 1.4) * 16.0 * k
	rig.head_nod = 8.0 - 14.0 * k


## Where the last look at him is from: the planet lies behind him.
func _faces() -> Vector3:
	var p := part.w.stage.planet
	if p == null:
		return Vector3(0.3, 0.1, 1.0).normalized()
	var d := (global_position - p.global_position).normalized()
	return Vector3(d.x, clampf(d.y, -0.15, 0.30), d.z).normalized().rotated(Vector3.UP, 0.22)


func _camera(t: float, dt: float) -> void:
	var w := part.w
	var s := w.ship
	# First on her, from behind and to one side; then it goes with you.
	var on := s.position
	var from := s.position - s.fwd() * 5.6 + _side * 2.6 + Vector3.UP * 1.7
	if t >= OUT:
		var k := smoothstep(OUT, OUT + 0.7, t)
		var close := smoothstep(BLOWS + 0.5, BLOWS + 2.1, t)
		on = on.lerp(global_position, k) if t < BLOWS else global_position
		# (him in front, the fire of her below and behind him)
		# Past him at her as she goes, then round to his face, the way up he is.
		var away := (global_position - s.position).normalized() if global_position.distance_to(s.position) > 0.5 else Vector3.UP
		var turn := smoothstep(BLOWS + 0.55, BLOWS + 2.2, t)
		var past := (away + _side * 0.30 - s.fwd() * 0.12).normalized()
		var face := _faces()
		var back := (past * (1.0 - turn) + face * turn + face.cross(Vector3.UP) * sin(PI * turn) * 0.5).normalized()
		_up = (s.fwd() * (1.0 - turn) + Vector3.UP * turn).normalized() if absf(away.y) > 0.5 else Vector3.UP
		from = from.lerp(global_position + back * lerpf(3.2, 0.56, close), k)
	# (it goes along with whoever it looks at, and eases only over the rest)
	var along := _vel.lerp(_vel_you, smoothstep(OUT, OUT + 0.7, t) if t >= OUT else 0.0) if t < BLOWS else _vel_you
	_eye += along * dt
	_look += along * dt
	_eye = _eye.lerp(from, 1.0 - exp(-dt * 6.0))
	_look = _look.lerp(on, 1.0 - exp(-dt * 11.0))
	var j := Vector3(sin(t * 61.0), sin(t * 53.0 + 1.0), 0) * w.cam.shake * 0.03
	w.cam.near = 0.03
	w.cam.fov = lerpf(w.cam.fov, 50.0, 1.0 - exp(-dt * 2.0))
	_top = _top.lerp(_up, 1.0 - exp(-dt * 3.5)).normalized()
	w.cam.look_at_from_position(_eye, _look, _top)
	w.cam.transform = w.cam.transform.translated_local(j)
