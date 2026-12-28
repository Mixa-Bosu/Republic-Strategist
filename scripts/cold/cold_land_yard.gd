class_name ColdLandYard
extends RefCounted
## The yard inside the black walls, a minute after the fight. You and your men
## have come out by the loading door, and up on the roof, over his office, his
## ship has her engines on. She lifts, slowly, turns her nose to the sky and is
## gone: a light among the stars, and then not even that.
##
##   var y := ColdLandYard.new(place, acts) ; y.build() ; y.leaves() ; y.tick(dt)

const FACE := -30.0                    ## the store's wall
const LOWER := 12.0                    ## how high that goes
const UPPER := -37.0                   ## his floors stand back from it
const ROOF := 22.6
const PAD := Vector3(5.0, ROOF, -44.5)
const LIFTS := 0.9                     ## seconds after the cue
const CLIMBS := 2.3                    ## ... and how long she only floats
const GONE := 15.5
## Your men: where, which way he stands.
const MEN := [[-1.75, 0.10, 192.0], [2.15, -0.85, 158.0], [-3.55, -2.30, 176.0], [4.15, 1.15, 205.0], [0.75, -4.20, 186.0], [-1.75, -5.70, 168.0], [5.30, -3.70, 190.0], [-4.95, 1.35, 150.0]]

var place: ColdLand
var acts: ColdLandActs
var ship: Node3D
var clock := -1.0
var _fire: Array = []
var _light: OmniLight3D
var _star: MeshInstance3D
var _cloud: ShaderMaterial
var _beacons: Array = []
var _pitch := 0.0
var _pv := 0.0
var _led := 0.0
var _done := {}
var _next_boom := 2.0
var _flash := 0.0
var _all := 0.0


func _init(p: ColdLand, a: ColdLandActs) -> void:
	place = p
	acts = a


func build() -> void:
	var p := place
	p.sound = "wind_light"
	p.sound_db = -13.0
	p.night(0.40)
	p.env.fog_density = 0.0045
	p.sun.light_energy = 0.50
	var r := RandomNumberGenerator.new()
	r.seed = 26
	var here := Node3D.new()
	p.add_child(here)
	var wall := ColdLand.steel("wall")
	var trim := ColdLand.steel("trim")
	var line := ColdLand.line_mat(2.0)
	# The ground: big plates, wet, swept.
	for i in 3:
		for j in 3:
			var f := VetKit.box(here, Vector3(24.0, 0.2, 20.0), Vector3(-24.0 + 24.0 * j, -0.1, -20.0 + 20.0 * i), ColdLand.steel("floor"))
			f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The store: its wall with the loading door, his floors on top, and the roof.
	var door := Vector2(6.0, 4.6)
	for s: float in [-1.0, 1.0]:
		VetKit.box(here, Vector3(36.0 - door.x * 0.5, LOWER, 2.0), Vector3(s * (36.0 + door.x * 0.5) * 0.5, LOWER * 0.5, FACE - 1.0), wall)
		VetKit.box(here, Vector3(0.5, door.y + 0.4, 0.5), Vector3(s * (door.x * 0.5 + 0.2), (door.y + 0.4) * 0.5, FACE + 0.1), trim)
	VetKit.box(here, Vector3(door.x, LOWER - door.y, 2.0), Vector3(0, (LOWER + door.y) * 0.5, FACE - 1.0), wall)
	VetKit.box(here, Vector3(door.x + 0.9, 0.5, 0.5), Vector3(0, door.y + 0.25, FACE + 0.1), trim)
	VetKit.box(here, Vector3(72.0, 0.6, 9.0), Vector3(0, LOWER + 0.3, FACE - 3.2), trim)
	VetKit.box(here, Vector3(46.0, ROOF - LOWER, 20.0), Vector3(2.0, (ROOF + LOWER) * 0.5, UPPER - 10.0), wall)
	VetKit.box(here, Vector3(48.0, 0.7, 22.0), Vector3(2.0, ROOF - 0.35, UPPER - 10.0), trim)
	for x in 9:
		VetKit.box(here, Vector3(0.7, LOWER, 0.5), Vector3(-32.0 + 8.0 * x + (0.0 if x != 4 else 100.0), LOWER * 0.5, FACE + 0.1), trim)
	# The hall you came out of: light, and nothing else to be seen.
	VetKit.box(here, Vector3(door.x, door.y, 0.1), Vector3(0, door.y * 0.5, FACE - 6.0), ColdLand.steel("wall"))
	for s: float in [-1.0, 1.0]:
		VetKit.box(here, Vector3(0.1, door.y, 6.0), Vector3(s * door.x * 0.5, door.y * 0.5, FACE - 3.0), trim)
		VetKit.box(here, Vector3(0.05, 0.05, 5.6), Vector3(s * (door.x * 0.5 - 0.1), door.y - 0.3, FACE - 3.0), line)
	VetKit.box(here, Vector3(door.x, 0.1, 6.0), Vector3(0, door.y, FACE - 3.0), wall)
	VetKit.box(here, Vector3(door.x, 0.2, 6.0), Vector3(0, -0.1, FACE - 3.0), ColdLand.steel("floor"))
	# The walls round the yard, and his thin lamps.
	for s: float in [-1.0, 1.0]:
		VetKit.box(here, Vector3(3.0, 14.0, 72.0), Vector3(s * 37.0, 7.0, -4.0), wall)
		VetKit.box(here, Vector3(0.06, 0.10, 66.0), Vector3(s * 35.46, 12.4, -4.0), line)
		VetKit.box(here, Vector3(0.05, 0.05, 66.0), Vector3(s * 35.46, 0.4, -4.0), line)
	VetKit.box(here, Vector3(80.0, 14.0, 3.0), Vector3(0, 7.0, 32.0), wall)
	for s: float in [-1.0, 1.0]:
		VetKit.box(here, Vector3(31.0, 0.05, 0.05), Vector3(s * 19.0, 0.4, FACE + 0.06), line)
	VetKit.box(here, Vector3(70.0, 0.10, 0.06), Vector3(0, LOWER - 0.7, FACE + 0.06), line)
	VetKit.box(here, Vector3(44.0, 0.08, 0.06), Vector3(2.0, ROOF - 0.95, UPPER + 0.06), line)
	# His window, and what's parked in the yard: everything square to everything else.
	VetKit.box(here, Vector3(13.0, 1.5, 0.1), Vector3(-6.0, ROOF - 3.4, UPPER + 0.06), Models.glow(Color("d4e4ff"), 1.3))
	for i in 5:
		for s: float in [-1.0, 1.0]:
			var high: int = ([1, 2, 2, 0, 1] if s < 0.0 else [2, 0, 1, 2, 2])[i]
			for k in high:
				_box_of_his(here, Vector3(s * 16.5, 1.3 + 2.6 * k, -23.0 + 7.0 * i), -s, trim, line)
			if high > 0:
				p.solid(Vector3(s * 16.5, 0, -23.0 + 7.0 * i), Vector3(6.0, 2.6, 2.5))
	# Behind you: the way out to the road, shut, and what waits to go out by it.
	for s: float in [-1.0, 1.0]:
		VetKit.box(here, Vector3(1.4, 9.6, 1.2), Vector3(s * 6.4, 4.8, 30.2), ColdLand.steel("gate"))
		VetKit.box(here, Vector3(5.55, 8.4, 0.3), Vector3(s * 2.84, 4.2, 30.35), ColdLand.steel("gate"))
		VetKit.box(here, Vector3(0.05, 7.2, 0.05), Vector3(s * 0.32, 4.2, 30.17), line)
		VetKit.box(here, Vector3(24.0, 0.05, 0.05), Vector3(s * 20.0, 0.4, 30.45), line)
		for k in 3:
			VetKit.box(here, Vector3(5.0, 0.18, 0.12), Vector3(s * 3.1, 2.1 + 2.1 * k, 30.15), wall)
	VetKit.box(here, Vector3(14.2, 1.2, 1.2), Vector3(0, 9.0, 30.2), ColdLand.steel("gate"))
	VetKit.box(here, Vector3(70.0, 0.10, 0.06), Vector3(0, 12.4, 30.45), line)
	for e in [[-13.0, 24.5, 2], [-20.5, 24.5, 1], [14.0, 24.5, 1], [21.5, 24.5, 2]]:
		for k in int(e[2]):
			_box_of_his(here, Vector3(e[0], 1.3 + 2.6 * k, e[1]), signf(-float(e[0])), trim, line)
		p.solid(Vector3(e[0], 0, e[1]), Vector3(6.0, 2.6, 2.5))
	VetKit.weld(here)
	for s: float in [-1.0, 1.0]:
		p.sign_("COLD STORE 9", Vector3(s * 13.45, 1.9, -23.0), -90.0 * s, Color("c8d6ee"), 0.30)
		p.wall_between(Vector2(s * 35.0, -40.0), Vector2(s * 35.0, 32.0), 1.0)
	p.sign_("LOADING", Vector3(0, 5.45, FACE + 0.38), 0.0, Color("dce8ff"), 0.52)
	p.wall_between(Vector2(-36, FACE), Vector2(36, FACE), 1.0)
	p.wall_between(Vector2(-36, 30), Vector2(36, 30), 1.0)
	# Light: out of the door, under the cornice, and one of theirs over you.
	p.beam(Vector3(0, 4.0, FACE - 4.0), Vector3(0, 0.0, FACE + 14.0), 7.0, 42.0, 30.0, false, Color("d6e4ff"))
	ShipKit.lamp(p, Vector3(0, 3.6, FACE - 2.5), Color("dbe8ff"), 3.0, 9.0, false)
	p.beam(Vector3(-13.0, 9.5, 6.0), Vector3(-0.5, 0.0, -2.0), 5.5, 38.0, 26.0, true, Color("c4d6ff"))
	ShipKit.lamp(p, Vector3(12.8, 4.5, -2.0), Color("b9ccff"), 2.2, 13.0, false)
	ColdLandLamps.cone(p, Vector3(-13.0, 9.5, 6.0), Vector3(-0.5, 0.0, -2.0), 10.0, Color("c4d6ff"), 0.05, 1.2)
	ColdLandLamps.cone(p, Vector3(0, 3.4, FACE - 4.0), Vector3(0, 0.4, FACE + 16.0), 11.0, Color("d6e4ff"), 0.09, 1.3)
	p.beam(Vector3(0.0, 12.0, 21.0), Vector3(0.0, 2.6, 30.2), 15.0, 42.0, 24.0, false, Color("c4d6ff"))
	ColdLandLamps.cone(p, Vector3(0.0, 11.6, 24.0), Vector3(0.0, 0.2, 28.6), 7.0, Color("c4d6ff"), 0.045, 1.2)
	p.mist(AABB(Vector3(-34, 0.0, -30), Vector3(68, 1.6, 58)), 150, 6.0, Color("6a6f96"), 0.07)
	_ship(r)
	p.start = "start"
	p.mark("start", Vector3(0.3, 0, 4.2), 180.0)
	for i in 8:
		p.mark("m%d" % (i + 1), Vector3(MEN[i][0], 0, MEN[i][1]), MEN[i][2])
	p.camera("wide", Vector3(-7.5, 1.1, 9.5), Vector3(3.5, 13.0, -30.0), 68.0)


## One of his boxes: a thin lamp line at the end that looks at the yard.
static func _box_of_his(up: Node3D, at: Vector3, side: float, steel_: Material, line: Material) -> void:
	VetKit.box(up, Vector3(6.0, 2.5, 2.5), at, steel_)
	VetKit.box(up, Vector3(0.05, 0.06, 1.7), at + Vector3(side * 3.01, 0.85, 0), line)


func _ship(r: RandomNumberGenerator) -> void:
	var p := place
	ship = SeparatistShuttle.create()
	p.add_child(ship)
	SeparatistShuttle.set_ramp(ship, 0.0)
	SeparatistShuttle.set_legs(ship, 1.0)
	ship.position = PAD
	ship.rotation.y = deg_to_rad(-28.0)
	for i in 2:
		var at := SeparatistShuttle.spot(ship, "Engine%d" % (i + 1)).origin + Vector3(0, 0, 0.25)
		var e := CineKit.engine(at, 0.42, SeparatistShuttle.FIRE, i * 2.0)
		ship.add_child(e)
		var g := CineKit.glow(7.0, SeparatistShuttle.FIRE, 0.0)
		g.position = at + Vector3(0, 0, 0.8)
		ship.add_child(g)
		_fire.append(g)
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.62, 0.30)
	_light.omni_range = 95.0
	_light.omni_attenuation = 0.85
	_light.shadow_enabled = true
	_light.light_energy = 0.0
	p.add_child(_light)
	_star = CineKit.glow(1.0, Color("ffc48a"), 0.0)
	p.add_child(_star)
	for x in [[-0.5, 1.0], [18.0, 1.0]]:
		var b := CineKit.glow(1.6, Color("ff3626"), 0.9)
		b.position = Vector3(PAD.x - 9.0 + float(x[0]), ROOF + 0.5, UPPER + 0.6)
		p.add_child(b)
		_beacons.append(b)
	# What her engines blow off the roof: cold steam, down over the edges.
	var puffs := []
	for i in 74:
		var x := PAD.x + r.randf_range(-17.0, 17.0)
		var t := r.randf_range(0.2, 4.2)
		puffs.append([Vector3(x, ROOF + r.randf_range(0.2, 1.6), UPPER + r.randf_range(-5.0, 0.5)), 1.6, r.randf_range(5.0, 9.5), r.randf_range(3.0, 11.0), r.randf_range(3.5, 6.0), -r.randf_range(3.0, 15.0), 0.35, 0.34, t, r.randf_range(1.3, 2.4), 0.0])
	for i in 34:
		var t := r.randf_range(1.8, 4.6)
		puffs.append([Vector3(r.randf_range(-20.0, 24.0), 0.4, FACE + r.randf_range(0.5, 5.0)), 1.4, r.randf_range(3.5, 6.5), r.randf_range(8.0, 26.0), r.randf_range(3.5, 6.0), 0.4, 0.0, 0.17, t, r.randf_range(1.2, 2.0), 0.0])
	# (and the trail she draws up into the sky)
	for i in 46:
		clock = LIFTS + 1.6 + i * 0.105
		var at: Vector3 = _where()[0]
		puffs.append([at + Vector3(r.randf_range(-0.6, 0.6), -3.0, r.randf_range(-0.6, 0.6)), 1.6 + i * 0.05, 4.5 + i * 0.32, 0.0, 5.5 + 0.05 * i, -1.5, 0.75, 0.30, clock, 2.2, 0.0])
	clock = -1.0
	_cloud = ColdLandFall.cloud(p, puffs, r)
	_cloud.set_shader_parameter("wall", UPPER)


# ---------------------------------------------------------------- she goes

func leaves() -> void:
	clock = 0.0
	Sfx.play("shuttle_start", -8.0, 0.0, 0.8, 0.6)
	for i in 8:
		_looks_up("m%d" % (i + 1), i)


## Where she is after so many seconds, and how far her nose is up.
func _where() -> Array:
	var u := maxf(0.0, clock - LIFTS)
	var h := 0.95 * minf(u, CLIMBS) * minf(u, CLIMBS)
	if u > CLIMBS:
		var v := u - CLIMBS
		h += 0.95 * 2.0 * CLIMBS * v + 4.2 * v * v + 0.9 * v * v * v
	return [PAD + Vector3(0.10 * h, h, -0.58 * maxf(0.0, h - 3.0)), smoothstep(1.4, 3.9, u)]


func tick(dt: float) -> void:
	var p := place
	_all += dt
	for i in _beacons.size():
		(_beacons[i] as Node3D).visible = fposmod(_all + 0.3 * i, 1.4) < 0.7
	_front(dt)
	if clock < 0.0:
		return
	clock += dt
	var w := _where()
	var at: Vector3 = w[0]
	var up: float = w[1]
	var u := maxf(0.0, clock - LIFTS)
	var power := smoothstep(0.0, 1.4, clock)
	ship.position = at + Vector3(0.05 * sin(clock * 9.0), 0.04 * sin(clock * 7.0), 0) * (1.0 - up)
	ship.basis = Basis(Vector3.UP, deg_to_rad(-28.0 + 22.0 * up)) * Basis(Vector3.RIGHT, deg_to_rad(84.0 * up) + 0.02 * sin(clock * 3.0) * (1.0 - up))
	SeparatistShuttle.engines(ship, power)
	SeparatistShuttle.set_legs(ship, 1.0 - smoothstep(0.4, 1.9, u))
	var high := at.y - ROOF
	var far := at.distance_to(Vector3(0, 1.6, 4.0))
	for g: MeshInstance3D in _fire:
		CineKit.set_power(g, power * (0.75 + 0.55 * up) * (0.94 + 0.06 * sin(clock * 31.0)))
	_light.position = at + ship.basis * Vector3(0, 0.6, 9.0)
	_light.light_energy = power * 7.5 * exp(-high / 55.0) * (0.96 + 0.04 * sin(clock * 23.0))
	_light.visible = _light.light_energy > 0.02
	ship.visible = far < 900.0
	# (what's left of her: a spark, and then nothing)
	var eye := Vector3(0, 1.6, 4.0)
	var near := minf(far, 300.0)
	_star.position = eye + (at - eye).normalized() * near
	_star.scale = Vector3.ONE * near * lerpf(0.085, 0.036, smoothstep(7.0, 12.0, clock))
	CineKit.set_power(_star, smoothstep(90.0, 260.0, far) * (1.0 - smoothstep(GONE - 2.6, GONE, clock)) * 0.95)
	_cloud.set_shader_parameter("clock", clock)
	_cloud.set_shader_parameter("fires", power * 1.1 * exp(-high / 30.0))
	if _once("roar", LIFTS - 0.35):
		Sfx.play("shuttle_leave", -2.0, 0.0, 0.82)
		if p.stage != null:
			p.stage.shake(4.0, 3.2)
	if _once("goes", LIFTS + CLIMBS - 0.2):
		Sfx.play("fighter_launch_1", -7.0, 0.0, 0.62)
		if p.stage != null:
			p.stage.shake(6.0, 2.0)
	_your_eyes(dt, at)


func _once(what: String, when: float) -> bool:
	if clock < when or _done.has(what):
		return false
	_done[what] = true
	return true


## The guns, far off on the other side of the walls.
func _front(dt: float) -> void:
	_next_boom -= dt
	if _next_boom < 0.0:
		_next_boom = randf_range(1.6, 4.2)
		Sfx.play("boom_far", -11.0, 0.1, 0.85)
		_flash = randf_range(0.10, 0.22)
	_flash *= exp(-dt * 2.2)
	place.sky_mat.set_shader_parameter("flash", _flash * (1.0 - exp(-20.0 * _flash)))


## You look up after her, unless you look about yourself.
func _your_eyes(dt: float, at: Vector3) -> void:
	var s := place.stage
	if s == null or s.view != "free" or s.me == null:
		return
	if s._mouse_t > 0.0 or clock > 13.5:
		_led = 0.0
		return
	var eye := s.you.eye().origin
	var d := at - eye
	var el := atan2(d.y, Vector2(d.x, d.z).length())
	# (she climbs out at the top of the picture, your men stay in the bottom of it)
	var want := clampf(el - 0.18, 0.20, 0.62)
	if clock > 9.0:
		want = 0.54
	_led = move_toward(_led, 1.0, dt / 0.8)
	_pv += ((want - s.you.pitch) * 5.0 - _pv * 4.2) * dt
	s.you.pitch += _pv * dt * _led
	var yaw := atan2(-d.x, -d.z)
	s.you.yaw = wrapf(s.you.yaw + angle_difference(s.you.yaw, yaw * 0.8) * (1.0 - exp(-1.6 * dt)) * _led, -PI, PI)


# ---------------------------------------------------------------- and your men

## Each in his own way: one shades his eyes, one follows her with his rifle and
## lets it sink, one has his hands on his hips, one looks round at you.
func _looks_up(id: String, i: int) -> void:
	var m := acts.man(id)
	if m == null:
		return
	var h := acts.hands(id)
	await acts.wait([0.5, 0.15, 0.9, 0.4, 0.05, 0.7, 0.3, 1.1][i])
	var follows := func() -> void:
		m.look = ship.global_position if ship.visible else _star.global_position
		var up := smoothstep(8.0, 60.0, ship.position.y - 14.0)
		h.head = Vector2(0.0, -24.0 * up)
		h.lean = -5.0 * up
	var from := acts.t
	var until := [8.6, 9.6, 11.5, 7.4, 10.4, 12.0, 8.0, 9.0][i] as float
	match i:
		0:
			m.holds("walk/hips")
		2:
			acts.loose(id)
			h.to("r", "brow", func() -> Array: return [Vector3(-0.10, 1.80 + 0.05 * absf(h.lean) * 0.2, 0.20 - 0.012 * absf(h.lean)), Vector3(0.93, 0.05, 0.30).normalized(), Vector3(0.05, -0.92, 0.25).normalized(), 0.05], 0.8, Vector3(1.0, 0.25, 0.05))
		4:
			m.holds("unarmed_idle")
		5:
			m.holds("walk/akimbo")
		7:
			m.holds("gest/idle_neutral")
	while acts.t - from < until:
		follows.call()
		await acts.ticked
	# and down again, one at a time; the first two look at you
	h.free_up()
	h.head = Vector2.ZERO
	h.lean = 0.0
	m.look = null
	if m.pose != "":
		acts.loose(id, false)
	m.hears(acts.you_eye(), 0.2)
	if i in [0, 1, 3]:
		m.face(acts.you_eye())
