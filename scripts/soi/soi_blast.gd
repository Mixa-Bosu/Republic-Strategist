class_name SoiBlast
extends Node3D
## The array goes up, seen from the gunship and then from a way off (Soi's
## story, the end of Team A). It used to topple off the side of its deck.
## (Casper, Dec 28: "instead of having it fall off sideways make something else
## happen, that looks too janky".) Now:
##   0.75    the four charges, one after another
##   GLOWS   what they cut runs away: arcs all over the dish, brighter and brighter
##   BURSTS  the dish goes to pieces, the masts with it, a ring runs out over the clouds
##   DOWN    fire down the shaft from floor to floor, until the clouds are lit from inside
##   DROPS   and the whole tower goes straight down into them, burning, and is gone
##
##   var b := SoiBlast.new(); place.add_child(b); b.begin(place, fx); b.tick(dt)

const CHARGE := 0.75
const APART := 0.34
const GLOWS := 2.25
const BURSTS := 3.15
const DOWN := 3.75
const DROPS := 4.75
const LANDS := 2.45              ## seconds later its deck goes under
const OVER := 9.7
const FALLS := 6.3               ## metres a second, every second: it is big, and a way off
const HOT := Color(1.0, 0.66, 0.30)

var t := 0.0
var place: LivePlace
var fx: BattleFx
var cut := false                 ## time to look at it from outside (SoiClimb)
var _done := {}
var _bits: Array = []            # [node, how it goes, how it turns]
var _sun: OmniLight3D
var _core: MeshInstance3D
var _core_mat: StandardMaterial3D
var _arcs := 0.0
var _v := 0.0
var _boils := 0.0
var _under: OmniLight3D
var _rng := RandomNumberGenerator.new()


func begin(p: LivePlace, f: BattleFx) -> void:
	place = p
	fx = f
	_rng.seed = 21
	_sun = _lamp(place.DISH + Vector3(0, 6.0, 0), 46.0)
	_under = _lamp(Vector3(place.MID.x, place.SEA + 1.5, place.MID.z), 60.0)


## What it's painted with, for ShaderWarm.
static func looks() -> Array:
	return [_core_stuff(), _ring_stuff(1.0), [_flame_stuff(), true, false]]


static func _core_stuff() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	return m


static func _ring_stuff(a: float) -> StandardMaterial3D:
	var m := BattleFx.paint("ring", Color(1.0, 0.86, 0.7, a), true, false)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


static func _flame_stuff() -> StandardMaterial3D:
	var m := BattleFx.paint("fire", Color(1.0, 0.6, 0.25, 1.0), true)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	return m


func _lamp(at: Vector3, reach: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = at
	l.light_color = HOT
	l.light_energy = 0.0
	l.omni_range = reach
	l.shadow_enabled = false
	add_child(l)
	return l


func _once(what: String, at: float) -> bool:
	if t < at or _done.has(what):
		return false
	_done[what] = true
	return true


func tick(dt: float) -> void:
	t += dt
	for i in place.points.size():
		if _once("charge%d" % i, CHARGE + i * APART):
			_charge(place.points[i], i)
	if t > GLOWS - 0.25 and not cut:
		cut = true
	if t > GLOWS and t < BURSTS:
		_runs_away(dt, (t - GLOWS) / (BURSTS - GLOWS))
	if _once("bursts", BURSTS):
		_bursts()
	for i in 3:
		if _once("floor%d" % i, DOWN + i * 0.27):
			_floor(i)
	if _once("clouds", DOWN + 0.95):
		place.blast = 0.0
		Sfx.play("boom_big", -1.0)
	if _once("drops", DROPS):
		_v = 0.0
		Sfx.play("bridge_fall", -3.0)
	if t > DROPS and place.top != null and place.top.visible:
		_v += FALLS * dt
		place.top.position.y -= _v * dt
		var lean := smoothstep(0.0, 3.0, t - DROPS)
		place.top.rotation = Vector3(0.045 * lean, 0.02 * lean, -0.065 * lean)
		place.low.transform = place.top.transform
		if place.top.position.y < place.SEA - place.DECK - 9.0:
			place.top.visible = false
			place.low.visible = false
		# (where it goes in, the clouds boil)
		_boils -= dt
		if _boils < 0.0 and t < DROPS + LANDS:
			_boils = 0.13
			var a := _rng.randf() * TAU
			var q := Vector3(place.MID.x + cos(a) * 3.4, place.SEA + 0.6, place.MID.z + sin(a) * 3.4)
			fx._pop("smoke_a", q, Color(1.0, 0.86, 0.74, 0.7), 2.4, 7.5, 1.5, false)
			if _rng.randf() < 0.55:
				var y: float = _rng.randf_range(2.0, place.DECK + place.top.position.y - 1.0) if place.DECK + place.top.position.y > 3.5 else 1.0
				fx.explosion(Vector3(q.x * 0.6, y, place.MID.z + 1.8), 2.0, Color(1.0, 0.62, 0.28), false)
		if _once("in", DROPS + LANDS):
			# (it goes in: the clouds jump, and light up once more)
			var at := Vector3(place.MID.x, place.SEA + 1.0, place.MID.z)
			for q in 10:
				var a := TAU * q / 10.0
				fx._pop("smoke_a", at + Vector3(cos(a) * 7.0, 0.5, sin(a) * 6.0), Color(1.0, 0.88, 0.78, 0.75), 5.0, 15.0, 2.6, false)
			_big(at, 7.0)
			Sfx.play("boom_big", -5.0)
	_fly(dt)
	_light(dt)


## One of yours.
func _charge(p: Dictionary, i: int) -> void:
	fx.explosion(p.at + p.out * 0.4, 2.4, Color(1.0, 0.72, 0.38), false)
	Sfx.play("boom_big" if i == 0 else "boom_grenade", -4.0)
	if is_instance_valid(p.get("charge")):
		(p.charge as Node3D).visible = false
	var f: Dictionary = place.fire(p.at + p.out * 0.3, 1.2, 8.0, 3.0)
	for n in f.values():
		if n is Node3D and (n as Node3D).get_parent() == place:
			(n as Node3D).reparent(place.top)


## All that power, and nowhere to go.
func _runs_away(dt: float, k: float) -> void:
	if _core == null:
		_core = MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 1.0
		s.height = 2.0
		s.radial_segments = 24
		s.rings = 12
		_core.mesh = s
		_core_mat = _core_stuff()
		_core.material_override = _core_mat
		_core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		place.head.add_child(_core)
		_core.position = Vector3(0, 1.6, 0)
		Sfx.play("hull_whine", -4.0)
	_core.scale = Vector3.ONE * lerpf(0.25, 1.35, k * k)
	_core_mat.albedo_color = Color(0.75, 0.88, 1.0).lerp(Color(1.0, 0.9, 0.75), k) * (0.5 + 1.2 * k)
	_sun.light_energy = 5.0 * k * k
	fx.shake = maxf(fx.shake, 0.25 * k)
	_arcs -= dt
	if _arcs < 0.0:
		_arcs = lerpf(0.12, 0.035, k)
		var a := _rng.randf() * TAU
		var r := _rng.randf_range(1.0, 4.6)
		var at: Vector3 = place.head.to_global(Vector3(cos(a) * r, 0.6 + r * r * 0.058, sin(a) * r))
		fx._pop("arc", at, Color(0.7, 0.88, 1.0, 1.0), 1.1 + 1.6 * k, 1.7 + 2.2 * k, 0.11)
		if _rng.randf() < 0.35:
			fx.sparks(at, (at - place.head.global_position).normalized(), 10, Color(0.8, 0.9, 1.0), 1.6)


func _big(at: Vector3, size: float) -> void:
	fx._pop("flare", at, Color(1.0, 0.96, 0.88, 1.0), 3.0 * size, 6.5 * size, 0.24)
	for i in 14:
		var a := _rng.randf() * TAU
		var off := Vector3(cos(a) * _rng.randf_range(0.1, 1.0), _rng.randf_range(-0.35, 0.9), sin(a) * _rng.randf_range(0.1, 1.0)) * size * 0.8
		fx._pop("fire", at + off, HOT.lerp(Color(1.0, 0.36, 0.10), _rng.randf()), 0.9 * size, _rng.randf_range(1.9, 3.1) * size, _rng.randf_range(0.5, 1.15))
	for i in 10:
		var a := _rng.randf() * TAU
		var off := Vector3(cos(a), _rng.randf_range(0.0, 1.2), sin(a)) * size * _rng.randf_range(0.4, 1.0)
		var m := fx._pop(["smoke_a", "smoke_b"][i % 2], at + off, Color(0.16, 0.14, 0.15, 0.85), 1.1 * size, _rng.randf_range(2.4, 3.6) * size, _rng.randf_range(2.4, 4.2), false)
		m.create_tween().tween_property(m, "position", m.position + off * 0.5 + Vector3.UP * size * _rng.randf_range(0.5, 1.6), 3.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)


## The dish itself: twelve pieces of its bowl, its horn, what held it; the masts snap.
func _bursts() -> void:
	var at: Vector3 = place.head.to_global(Vector3(0, 1.4, 0))
	_big(at, 7.4)
	fx.sparks(at, Vector3.UP, 60, Color(1.0, 0.8, 0.5), 5.0)
	fx.shake = 1.6
	_sun.light_energy = 26.0
	Sfx.play("boom_big", 0.0)
	# (the ring in the air, across the dish's height)
	for e in [[1.0, 0.0], [0.6, 0.12]]:
		var ring := MeshInstance3D.new()
		ring.mesh = CineKit.quad()
		var rm := _ring_stuff(0.75 * float(e[0]))
		ring.material_override = rm
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(ring)
		ring.position = at
		ring.rotation = Vector3(-PI / 2 + 0.10, 0.0, 0.06)
		ring.scale = Vector3.ONE * 4.0
		var tw := ring.create_tween().set_parallel(true)
		tw.tween_property(ring, "scale", Vector3.ONE * 95.0 * float(e[0]), 1.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT).set_delay(float(e[1]))
		tw.tween_property(rm, "albedo_color:a", 0.0, 1.15).set_delay(float(e[1]))
		tw.chain().tween_callback(ring.queue_free)
	var x: Transform3D = place.head.global_transform
	var iron := Models.mat(Color("2b2d31"), 0.6, 0.6)
	var glows := Models.glow(Color("ff8a3c"), 1.6)
	for i in 12:
		var one := Node3D.new()
		add_child(one)
		var mid := deg_to_rad(i * 30.0 + 15.0)
		var way := Vector3(sin(mid), 0.0, cos(mid))
		var hub := way * 2.7 + Vector3(0, 0.85, 0)
		one.global_transform = Transform3D(x.basis, x * hub)
		var set_: LiveSet = place
		var piece: MeshInstance3D = set_.lathe(place.bowl_line(), place.bowl_paint, -hub, i * 30.0 + 0.8, i * 30.0 + 29.2, 4, one)
		piece.name = "Petal"
		# (its torn edge still glows)
		set_.rod(way * 0.75 - hub + Vector3(0, 0.55, 0), way * 4.45 - hub + Vector3(0, 1.62, 0), 0.05, iron if i % 3 != 0 else glows, one)
		var out := (x.basis * (way * 0.9 + Vector3(0, _rng.randf_range(0.3, 1.1), 0))).normalized()
		_goes(one, out * _rng.randf_range(9.0, 17.0) + Vector3.UP * _rng.randf_range(2.0, 7.0), 3.4)
		if i % 2 == 0:
			fx.smoulder(one, 6.0)
			_burns(one, 1.1)
	for i in 22:
		var m := MeshInstance3D.new()
		m.mesh = ShipKit.box(Vector3(_rng.randf_range(0.12, 0.5), _rng.randf_range(0.05, 0.16), _rng.randf_range(0.3, 1.7)))
		m.material_override = iron if i % 5 != 0 else glows
		add_child(m)
		m.position = at + Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1), _rng.randf_range(-1, 1)) * 1.4
		var a := _rng.randf() * TAU
		_goes(m, Vector3(cos(a), _rng.randf_range(0.0, 1.4), sin(a)) * _rng.randf_range(8.0, 23.0), 8.0)
	place.head.get_parent().visible = false
	for b in place.beacons:
		(b as Node3D).visible = false
	place.beacons.clear()
	# The masts: each over and off, its own way.
	for i in place.masts.size():
		var n: Node3D = place.masts[i]
		n.reparent(self)
		var away: Vector3 = (n.global_position - place.DISH) * Vector3(1, 0, 1)
		_goes(n, away.normalized() * _rng.randf_range(3.0, 5.0) + Vector3.UP * _rng.randf_range(2.0, 4.5), 0.0)
		_bits[-1][2] = Vector3.UP.cross(away.normalized()) * _rng.randf_range(0.5, 0.95)
	var f: Dictionary = place.fire(place.DISH + Vector3(0, 2.2, 0), 3.4, 20.0, 9.0)
	for n in f.values():
		if n is Node3D and (n as Node3D).get_parent() == place:
			(n as Node3D).reparent(place.top)


## A flame that goes along with a piece of it.
func _burns(on: Node3D, size: float) -> void:
	var p := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * size
	p.mesh = q
	p.material_override = _flame_stuff()
	p.amount = 16
	p.lifetime = 0.7
	p.local_coords = false
	p.spread = 25.0
	p.gravity = Vector3(0, 1.0, 0)
	p.initial_velocity_max = 0.8
	p.angle_max = 360.0
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 0.4, 0.2, 0))
	p.color_ramp = g
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	on.add_child(p)


func _goes(n: Node3D, v: Vector3, turns: float) -> void:
	_bits.append([n, v, Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1), _rng.randf_range(-1, 1)).normalized() * _rng.randf_range(0.4, 1.0) * turns])


## From floor to floor.
func _floor(i: int) -> void:
	var y: float = place.DECK - 1.6 - i * 4.0
	for s in [Vector3(1.6, 0, 1.6), Vector3(-1.6, 0, 1.2), Vector3(0.4, 0, -1.8)]:
		var at: Vector3 = Vector3(place.MID.x, y + _rng.randf_range(-0.8, 0.8), place.MID.z) + s
		fx.explosion(at, 2.5, Color(1.0, 0.68, 0.32), false)
	fx.shake = maxf(fx.shake, 0.9)
	_sun.light_energy = maxf(_sun.light_energy, 11.0)
	_sun.position = Vector3(place.MID.x, y, place.MID.z + 3.0)
	Sfx.play("boom_grenade", -2.0 - i)


func _fly(dt: float) -> void:
	for e in _bits:
		var n: Node3D = e[0]
		if not n.visible:
			continue
		e[1] = (e[1] as Vector3) * (1.0 - 0.10 * dt) + Vector3.DOWN * 6.6 * dt
		n.global_position += (e[1] as Vector3) * dt
		var w: Vector3 = e[2]
		if w.length() > 0.001:
			n.global_basis = Basis(w.normalized(), w.length() * dt) * n.global_basis
		if n.global_position.y < place.SEA - 9.0:
			n.visible = false


func _light(dt: float) -> void:
	if t > BURSTS:
		_sun.light_energy = lerpf(_sun.light_energy, 1.6 if t < DROPS + 2.0 else 0.0, 1.0 - exp(-2.6 * dt))
	if place.blast >= 0.0:
		place.blast += dt
		var b: float = place.blast
		var flick := 0.85 + 0.15 * sin(b * 23.0) * sin(b * 9.1)
		place.burns = (smoothstep(0.0, 0.18, b) * (0.35 + 1.5 * exp(-b * 1.1)) + 0.9 * exp(-pow((b - 2.0) / 0.5, 2.0))) * flick * smoothstep(9.0, 4.0, b)
		_under.light_energy = place.burns * 9.0


func finished() -> bool:
	return t > OVER
