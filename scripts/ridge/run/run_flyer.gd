class_name RunFlyer
extends Node3D
## The droids' gunship that looks for you from above. It comes over now and
## then, one hears it before one sees it, and its red lamp goes from side to
## side ahead of it. Whoever it gets hold of it stops over, keeps the lamp on
## him and fires until it has lost him, looks about a little there, and goes on.
##
##   var f := RunFlyer.new(part)
##   f.found.connect(..)               it has seen you there
##   f.lost.connect(..)                it doesn't know where you are any more: there it saw you last
##   f.comes([Vector2(..), ..])        over these places, one after the other
##   f.tick(dt)

signal found(at: Vector3)
signal lost(at: Vector3)
signal gone

enum { AWAY, COMES, FOUND, LOOKS }

const MODEL := "res://assets/env/field/droid_gunship.glb"
const HIGH := 15.0               ## metres over the ground
const PACE := 7.0
const HALF := 8.6                ## degrees from the middle of the beam to its edge
const RED := Color(1.0, 0.13, 0.07)
const HOLDS := 4.0               ## seconds without a sight of you, and it has lost you
const FIRES := 3.0               ## it warms up for so long before it fires
const HURTS := 0.17
const KEEPS_UP := 5.4            ## how fast the lamp follows somebody, metres a second
const AVOID := "Avoid the light" ## what he's told the first time
const OWN := 1 << 11             ## the layer its own light falls on

var part: RunPart
var land: RunLand
var mode := AWAY
var pos := Vector3.ZERO
var vel := Vector3.ZERO
var at := Vector3.ZERO           ## where the light falls
var saw := Vector3.ZERO          ## you, when it last saw you
var body: Node3D
var lamp: Node3D
var beam: MeshInstance3D
var spot: SpotLight3D
var halo: MeshInstance3D
var turrets: Array[Node3D] = []
var chin: Node3D
var _route: Array = []
var _leg := 0
var _t := 0.0
var _seen := 0.0                 # 1: that's him
var _stays := 0.0                # seconds it still looks at where something moved
var _blind := 0.0                # seconds since it saw you
var _burst := 0
var _wait := 0.0
var _side := 0
var _yaw := 0.0
var _acc := Vector3.ZERO
var _loud: Array[AudioStreamPlayer3D] = []
var _skin: ShaderMaterial
var _rng := RandomNumberGenerator.new()
var _task := []                  # what he was to do before it came


func _init(p: RunPart) -> void:
	part = p
	land = p.place
	_rng.seed = 91
	land.add_child(self)
	_made()
	_shows(false)


func _made() -> void:
	body = Node3D.new()
	add_child(body)
	var ship: Node3D = (load(MODEL) as PackedScene).instantiate() if ResourceLoader.exists(MODEL) else _stand_in()
	body.add_child(ship)
	for n in ["Turret_L", "Turret_R"]:
		var t := ship.find_child(n, true, false) as Node3D
		if t != null:
			turrets.append(t)
	chin = ship.find_child("Chin", true, false) as Node3D
	lamp = Node3D.new()
	body.add_child(lamp)
	var under := ship.find_child("Lamp", true, false) as Node3D
	lamp.position = (body.global_transform.affine_inverse() * under.global_transform).origin if under != null else Vector3(0, -1.6, -3.4)
	if under != null:
		under.reparent(lamp, false)
		under.transform = Transform3D.IDENTITY
	for g: GeometryInstance3D in body.find_children("*", "GeometryInstance3D", true, false):
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.layers |= OWN
		g.set_meta("far", true)
		if g is MeshInstance3D:
			_in_fog(g)
	# (what comes back off the mist, on its belly and nowhere else)
	for e: Array in [[Vector3(0, -3.6, -4.6), 0.6, 7.0], [Vector3(0, -4.2, 1.2), 0.45, 9.0]]:
		var o := OmniLight3D.new()
		o.light_color = RED.lerp(Color.WHITE, 0.22)
		o.light_energy = e[1]
		o.omni_range = e[2]
		o.light_specular = 0.3
		o.light_cull_mask = OWN
		body.add_child(o)
		o.position = e[0]
	spot = SpotLight3D.new()
	lamp.add_child(spot)
	spot.position.z = -0.2
	spot.light_color = RED
	spot.light_energy = 60.0
	spot.spot_range = 46.0
	spot.spot_angle = HALF + 1.4
	spot.spot_attenuation = 0.5
	spot.spot_angle_attenuation = 0.8
	spot.light_specular = 0.6
	spot.shadow_enabled = false
	beam = MeshInstance3D.new()
	var c := CylinderMesh.new()
	const LONG := 40.0
	var wide := tan(deg_to_rad(HALF))
	c.top_radius = 0.36
	c.bottom_radius = 0.36 + wide * LONG * 1.12
	c.height = LONG
	c.radial_segments = 48
	c.rings = 1
	beam.mesh = c
	# (its -z is where it shines)
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/ridge/run/red_beam.gdshader")
	m.set_shader_parameter("half_wide", wide)
	m.set_shader_parameter("reach", LONG)
	m.set_shader_parameter("billows", MireFog._noise_tex)
	m.set_shader_parameter("col", Vector3(RED.r, RED.g, RED.b))
	m.render_priority = 20
	beam.mesh = _turned(c, LONG)
	beam.material_override = m
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam.extra_cull_margin = 4.0
	beam.set_meta("far", true)
	lamp.add_child(beam)
	halo = CineKit.glow(4.4, Color(1.0, 0.20, 0.10), 0.9)
	halo.set_meta("far", true)
	lamp.add_child(halo)
	halo.position.z = -0.35
	for e: Array in [["engine_deep", 3.0, 16.0, 130.0, 0.72], ["tank_hover", 1.0, 13.0, 110.0, 0.55]]:
		var a := Sfx.loop_at(e[0], self, e[1], e[2], e[3])
		if a != null:
			a.pitch_scale = e[4]
			_loud.append(a)


## Its skin as one sees it through the fog; its lamp's glass stays as it is.
func _in_fog(m: MeshInstance3D) -> void:
	for i in m.mesh.get_surface_count():
		var was := m.get_active_material(i) as BaseMaterial3D
		if was == null:
			continue
		if was.albedo_texture == null:
			was = was.duplicate()
			was.disable_fog = true
			was.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			was.render_priority = 4
			m.set_surface_override_material(i, was)
			continue
		if _skin == null:
			var it := ShaderMaterial.new()
			it.shader = load("res://scripts/ridge/run/flyer.gdshader")
			it.set_shader_parameter("colour", was.albedo_texture)
			it.set_shader_parameter("bumps", was.normal_texture)
			it.set_shader_parameter("orm", was.metallic_texture)
			it.set_shader_parameter("glow", was.emission_texture)
			it.render_priority = 3
			_skin = ShaderMaterial.new()
			_skin.shader = load("res://scripts/ridge/run/flyer_shape.gdshader")
			_skin.render_priority = 2
			_skin.next_pass = it
		m.set_surface_override_material(i, _skin)


## An engine's cylinder stands on its end: laid down along -z.
static func _turned(c: CylinderMesh, long: float) -> ArrayMesh:
	var a := c.get_mesh_arrays()
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	for i in v.size():
		v[i] = Vector3(v[i].x, v[i].z, v[i].y - long * 0.5)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = null
	a[Mesh.ARRAY_TANGENT] = null
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return out


func _stand_in() -> Node3D:
	var n := Node3D.new()
	var steel := LiveSet.worn(Color("2c3038"), 0.5, 0.8, 0.7, 0.2, 0.0)
	land.lathe([[0.0, 0.9], [2.2, 0.75], [4.6, 0.2], [5.4, 0.0], [4.6, -0.25], [2.0, -0.4], [0.0, -0.4]], steel, Vector3.ZERO, 0.0, 360.0, 40, n)
	return n


func _shows(yes: bool) -> void:
	visible = yes
	for a in _loud:
		if yes and a.is_inside_tree():
			a.play()
		elif not yes:
			a.stop()


# ================================================================ where it goes

func comes(route: Array) -> void:
	_route = route
	_leg = 1
	mode = COMES
	_t = 0.0
	_seen = 0.0
	_stays = 0.0
	var a: Vector2 = route[0]
	var b: Vector2 = route[1]
	pos = Vector3(a.x, _over(a) + HIGH, a.y)
	var d := (b - a).normalized()
	vel = Vector3(d.x, 0, d.y) * PACE
	_yaw = atan2(-d.x, -d.y)
	at = _down(a + d * 8.0)
	_shows(true)
	_places(0.0)


func leaves() -> void:
	mode = AWAY
	if not _task.is_empty() and part._task[0] == AVOID:
		part.goal(_task[0], _task[1])
	_task = []
	_shows(false)
	gone.emit()


func _over(p: Vector2) -> float:
	return land.bare(p.x, p.y)


func _down(p: Vector2) -> Vector3:
	return Vector3(p.x, land.lie(p.x, p.y), p.y)


func tick(dt: float) -> void:
	if mode == AWAY:
		return
	_t += dt
	var you := part.you
	var has := on_him()
	# (crouched in the mud he isn't seen at once)
	_seen = clampf(_seen + dt * ((1.0 if you.walk.low else 2.1) if has else -0.8), 0.0, 1.0)
	match mode:
		COMES:
			_goes(dt)
			if not RunStory.get_of("light", false) and pos.distance_to(you.pos) < 46.0:
				RunStory.put("light", true)
				_task = part._task.duplicate()
				part.goal(AVOID)
			if _seen >= 1.0 and not part.busy():
				_finds()
		FOUND:
			_hovers(dt, has)
		LOOKS:
			_looks_about(dt, has)
	_places(dt)


func _finds() -> void:
	mode = FOUND
	_t = 0.0
	_blind = 0.0
	_wait = 0.9
	_burst = 0
	saw = part.you.pos
	Sfx.play_from("alarm_low", land, pos, 6.0, 0.0, 0.8, 90.0)
	found.emit(saw)


func _goes(dt: float) -> void:
	var to: Vector2 = _route[_leg]
	var d := to - Vector2(pos.x, pos.z)
	if d.length() < 5.0:
		_leg += 1
		if _leg >= _route.size():
			leaves()
			return
		d = (_route[_leg] as Vector2) - Vector2(pos.x, pos.z)
	var w := d.normalized()
	# something moved in its light: it slows down and has a second look at the spot
	if _seen > 0.18 and on_him() and _stays <= 0.0:
		_stays = 1.5
		saw = part.you.pos
	_stays -= dt
	if _stays > 0.0:
		_steers(Vector3(w.x, 0, w.y) * PACE * 0.35, 5.0, dt)
		_turns(atan2(pos.x - saw.x, pos.z - saw.z), 0.7, dt)
		_lights(saw, KEEPS_UP, dt)
		return
	_steers(Vector3(w.x, 0, w.y) * PACE, 3.2, dt)
	_turns(atan2(-vel.x, -vel.z), 1.1, dt)
	# the lamp goes from one side to the other, well ahead
	var on := Vector2(vel.x, vel.z).normalized()
	var aside := Vector2(-on.y, on.x)
	var s := sin(_t * 0.62) * 7.0 + sin(_t * 0.23 + 1.0) * 2.5
	_lights(_down(Vector2(pos.x, pos.z) + on * (9.0 + 2.0 * sin(_t * 0.31)) + aside * s), 14.0, dt)


func _hovers(dt: float, has: bool) -> void:
	var you := part.you
	if has or _visible():
		_blind = 0.0
		saw = you.pos
	else:
		_blind += dt
	# round about eleven metres off, on the side it came from
	var d := Vector2(pos.x - saw.x, pos.z - saw.z)
	var want := Vector2(saw.x, saw.z) + (d.normalized() if d.length() > 0.5 else Vector2.RIGHT) * 11.0
	want += Vector2(cos(_t * 0.4), sin(_t * 0.4)) * 1.6
	var go := want - Vector2(pos.x, pos.z)
	_steers(Vector3(go.x, 0, go.y).limit_length(PACE * 0.8), 5.5, dt)
	_turns(atan2(pos.x - saw.x, pos.z - saw.z), 1.5, dt)
	_lights(saw, KEEPS_UP, dt)
	if part.busy():
		_burst = 0
		_wait = 1.5
		if _blind > 1.0:
			_loses()
		return
	_wait -= dt
	if _wait <= 0.0:
		if _burst <= 0:
			_burst = 8
			_side = 1 - _side
		_fires()
		_burst -= 1
		_wait = 0.105 if _burst > 0 else _rng.randf_range(1.5, 2.3)
	if _blind > HOLDS:
		_loses()


func _loses() -> void:
	mode = LOOKS
	_t = 0.0
	_seen = 0.0
	lost.emit(saw)


func _looks_about(dt: float, has: bool) -> void:
	_steers(Vector3.ZERO, 3.0, dt)
	var a := _t * 1.25
	_lights(_down(Vector2(saw.x, saw.z) + Vector2(cos(a), sin(a * 1.3)) * minf(1.5 + _t * 1.1, 7.0)), 9.0, dt)
	_turns(atan2(pos.x - at.x, pos.z - at.z), 0.8, dt)
	if has and _seen >= 1.0 and not part.busy():
		_finds()
	elif _t > 7.0:
		mode = COMES
		_t = 0.0


# ================================================================ what moves of it

func _steers(want: Vector3, quick: float, dt: float) -> void:
	var was := vel
	vel = vel.move_toward(want, quick * dt)
	_acc = _acc.lerp((vel - was) / maxf(dt, 0.001), 1.0 - exp(-3.0 * dt))
	pos += vel * dt
	var y := _over(Vector2(pos.x, pos.z)) + HIGH - (2.5 if mode == FOUND else 0.0)
	pos.y = lerpf(pos.y, y, 1.0 - exp(-0.7 * dt))


func _turns(to: float, quick: float, dt: float) -> void:
	_yaw = rotate_toward(_yaw, to, quick * dt * clampf(absf(angle_difference(_yaw, to)) * 1.6, 0.05, 1.0))


func _lights(to: Vector3, quick: float, dt: float) -> void:
	var far := at.distance_to(to)
	at = at.move_toward(to, minf(quick, far * 3.5) * dt)


func _places(_dt: float) -> void:
	position = pos + Vector3.UP * (0.22 * sin(_t * 0.9) + 0.08 * sin(_t * 2.3))
	rotation.y = _yaw
	var local := Basis(Vector3.UP, -_yaw) * _acc
	body.rotation.z = lerpf(body.rotation.z, clampf(-local.x * 0.045, -0.24, 0.24) + 0.012 * sin(_t * 1.1), 0.08)
	body.rotation.x = lerpf(body.rotation.x, clampf(local.z * 0.05, -0.20, 0.20) - 0.05 * clampf(Vector2(vel.x, vel.z).length() / PACE, 0.0, 1.0), 0.08)
	var h := lamp.global_position
	var d := at + Vector3.UP * 0.3 - h
	if d.length() > 0.5:
		lamp.global_basis = Basis.looking_at(d.normalized(), Vector3.UP if absf(d.normalized().y) < 0.98 else Vector3.FORWARD)
	var m := beam.material_override as ShaderMaterial
	m.set_shader_parameter("ground", at.y)
	m.set_shader_parameter("close", 1.0 if mode == FOUND else 0.0)
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam != null:
		# (it dazzles whoever it looks at)
		var c := (cam.global_position - h).normalized().dot(d.normalized())
		CineKit.set_power(halo, 0.35 + 1.5 * pow(clampf(c, 0.0, 1.0), 10.0))
	for t in turrets:
		_points(t, 40.0 if t.position.x > 0.0 else 50.0, 50.0 if t.position.x > 0.0 else 40.0)
	if chin != null:
		_points(chin, 48.0, 48.0)


## A gun follows him as far as it goes round: so many degrees to its left and to its right.
func _points(gun: Node3D, left: float, right: float) -> void:
	var to := Vector3.ZERO
	if mode == FOUND:
		var d := ((gun.get_parent() as Node3D).global_transform.affine_inverse() * part.you.chest() - gun.position).normalized()
		to = Vector3(clampf(asin(d.y), deg_to_rad(-60.0), deg_to_rad(10.0)), clampf(atan2(-d.x, -d.z), -deg_to_rad(right), deg_to_rad(left)), 0)
	gun.rotation = gun.rotation.lerp(to, 0.10)


# ================================================================ what it sees

func head() -> Vector3:
	return lamp.global_position


## How far out of the middle of the beam that is: 0 in the middle, 1 at its edge.
func off(p: Vector3) -> float:
	var h := head()
	return rad_to_deg((p - h).angle_to(at + Vector3.UP * 0.3 - h)) / HALF


## Does its light fall on him?
func on_him() -> bool:
	if mode == AWAY:
		return false
	var you := part.you
	if off(you.head()) > 1.0 and off(you.chest()) > 1.0:
		return false
	return _visible()


func _visible() -> bool:
	var you := part.you
	return not land.roofed(you.pos) and (land.sees(head(), you.head()) or land.sees(head(), you.chest()))


# ================================================================ its guns

func _fires() -> void:
	var you := part.you
	var from := head() + Basis(Vector3.UP, _yaw) * Vector3(1.5 if _side == 1 else -1.5, 0.9, -0.6)
	if turrets.size() > _side:
		var z := turrets[_side].find_child("Muzzle*", true, false) as Node3D
		from = z.global_position if z != null else turrets[_side].global_position
	# (they walk up to him: the first ones fall short)
	var way := Vector3(saw.x - pos.x, 0, saw.z - pos.z).normalized()
	var short := lerpf(0.0, 3.4, (_burst - 1) / 7.0) if _burst > 1 else 0.0
	var side := way.cross(Vector3.UP)
	var to := saw - way * short + side * _rng.randf_range(-0.55, 0.55) * (1.0 + short * 0.3)
	to.y = land.lie(to.x, to.z) + (0.0 if short > 0.6 else 0.7)
	var d := (to - from).normalized()
	part._muzzle(from, d, RunPart.RED, 1.5)
	Sfx.play_from("blaster_b2", land, from, 4.0, 0.06, 0.82, 60.0)
	var m: Dictionary = land.meets(from, d, from.distance_to(to) + 3.0)
	var end: Vector3 = m.at
	if short < 1.4 and _visible() and you.chest().distance_to(to) < 0.75 and not part.busy():
		var secs := part._bolt(from, you.chest(), RunPart.RED, "air")
		var aim := you.pos
		part.after(secs, func() -> void:
			if you.pos.distance_to(aim) < 0.55 and not part.busy():
				part._hit(d, HURTS))
		return
	var s := part._bolt(from, end, RunPart.RED, RunPart._ends(m.what))
	part.after(s, func() -> void:
		part.mud(end, 16, 1.0)
		part._past(from, end))
