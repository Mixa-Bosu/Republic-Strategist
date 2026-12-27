class_name SoiFlier
extends RefCounted
## A gunship that stands in a place of Soi's story, comes down there, or lifts
## off from there: her flight, her engines, and the snow she blows up.
##   SoiFlier.put(place, at, yaw)      she stands there already
##   lands(from) / away(to)            she comes in from there, she goes off to there
##   tick(dt)                          "lands" or "away" in the frame she is done

const UP := 2.04                     ## her middle over her skids
const SECS := 7.2

var ship: Node3D
var _place: SoiLand
var _home := Vector3.ZERO
var _yaw := 0.0
var _far := Vector3.ZERO
var _t := -1.0
var _up := false
var _wash: CPUParticles3D
var _clock := 0.0


static func put(p: SoiLand, at: Vector3, yaw: float) -> SoiFlier:
	var f := SoiFlier.new()
	f._place = p
	f._yaw = yaw
	f._home = Vector3(at.x, p.land(at.x, at.z) + UP, at.z)
	f.ship = CineLaat.gunship([], false)
	f.ship.position = f._home
	f.ship.rotation_degrees.y = yaw
	p.add_child(f.ship)
	CineLaat.set_lamp(f.ship, 1.0)
	f._engines(0.25)
	return f


func _engines(k: float) -> void:
	for c in ship.get_children():
		if String(c.name).contains("engine"):
			c.scale = Vector3.ONE * maxf(0.05, k)


## Round her, so that nobody walks through her.
func solid() -> void:
	_place.solids.add(Vector3(_home.x, 1.5, _home.z) + Basis(Vector3.UP, deg_to_rad(_yaw)) * Vector3(0, 0, 0.2), Vector3(3.6, 3.0, 13.0), _yaw, "ship")


## The five marks NAME_1 to NAME_5 at her door on the side of `toward`, and
## NAME_in, on her deck.
func marks(called: String, toward: Vector3) -> void:
	var b := Basis(Vector3.UP, deg_to_rad(_yaw))
	var at := Vector3(_home.x, 0, _home.z)
	var s: float = signf((b.inverse() * (toward - at)).x)
	for i in 5:
		var p: Vector3 = at + b * Vector3(s * 2.5, 0, [0.4, 1.3, -0.5, 2.1, 0.9][i])
		var into: Vector3 = b * Vector3(-s, 0, 0)
		_place.mark("%s_%d" % [called, i + 1], _place.on(p.x, p.z), rad_to_deg(atan2(into.x, into.z)))
	var d: Vector3 = at + b * Vector3(s * 0.7, 0, 0.55)
	var out: Vector3 = b * Vector3(s, 0, 0)
	_place.mark(called + "_in", Vector3(d.x, _place.land(d.x, d.z), d.z), rad_to_deg(atan2(out.x, out.z)))


func lands(from := Vector3(55, 31, -64)) -> void:
	_go(from, false)
	Sfx.play("laat_pass", -4.0)


func away(to := Vector3(55, 31, -64)) -> void:
	_go(to, true)
	Sfx.play("laat_out", -5.0)


func _go(far: Vector3, up: bool) -> void:
	_far = far
	_up = up
	_t = 0.0
	_engines(1.0)
	_fly()


func tick(dt: float) -> String:
	_clock += dt
	if _t < 0.0:
		return ""
	_t += dt
	_fly()
	if _t < SECS:
		return ""
	_t = -1.0
	_blow(_home, 0.0)
	if _up:
		ship.visible = false
		return "away"
	_engines(0.25)
	Sfx.play_at("boots_land_1", ship, -4.0)
	return "lands"


func _fly() -> void:
	var u := clampf(_t / SECS, 0.0, 1.0)
	if _up:
		u = 1.0 - smoothstep(0.0, 1.0, u) * 0.9999
	# In over the hills, round and nose up, then straight down.
	var far := 1.0 - smoothstep(0.0, 0.78, u)
	var high := 1.0 - smoothstep(0.35, 1.0, u)
	var side := signf(_far.x) if absf(_far.x) > 1.0 else 1.0
	var out := Vector3((_far.x - 9.0 * side) * far * far + 9.0 * side * far, 5.0 * high + (_far.y - 5.0) * far, _far.z * far * far)
	ship.position = _home + out + Vector3(0, 0.05 * sin(_clock * 2.2) * minf(1.0, high * 6.0), 0)
	var flare := sin(clampf((u - 0.3) / 0.5, 0.0, 1.0) * PI)
	ship.rotation_degrees = Vector3(9.0 * flare, _yaw + 62.0 * far * side * signf(_far.z), -13.0 * side * sin(far * PI) + 1.2 * sin(_clock * 1.7) * high)
	var low := clampf(1.0 - (ship.position.y - _home.y) / 9.0, 0.0, 1.0)
	_blow(_home + Vector3(out.x, -UP, out.z), low if u < 1.0 or _up else 0.0)


func _blow(at: Vector3, k: float) -> void:
	if _wash == null:
		_wash = CPUParticles3D.new()
		_wash.amount = 90
		_wash.lifetime = 1.5
		_wash.randomness = 0.4
		_wash.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
		_wash.emission_ring_axis = Vector3.UP
		_wash.emission_ring_radius = 4.2
		_wash.emission_ring_inner_radius = 1.6
		_wash.emission_ring_height = 0.2
		_wash.direction = Vector3.UP
		_wash.spread = 30.0
		_wash.gravity = Vector3(0, -0.8, 0)
		_wash.initial_velocity_min = 0.6
		_wash.initial_velocity_max = 1.6
		_wash.radial_accel_min = 7.0
		_wash.radial_accel_max = 13.0
		_wash.damping_min = 1.0
		_wash.damping_max = 2.0
		_wash.scale_amount_min = 1.4
		_wash.scale_amount_max = 3.4
		_wash.angle_min = 0.0
		_wash.angle_max = 360.0
		var c := Gradient.new()
		c.set_color(0, Color(1, 1, 1, 0))
		c.set_color(1, Color(1, 1, 1, 0))
		c.add_point(0.18, Color(1, 1, 1, 0.42))
		_wash.color_ramp = c
		var q := QuadMesh.new()
		q.size = Vector2.ONE
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.vertex_color_use_as_albedo = true
		mat.albedo_color = Color("dfe6f2")
		mat.albedo_texture = soft()
		q.material = mat
		_wash.mesh = q
		_wash.emitting = false
		_wash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_place.add_child(_wash)
	_wash.position = at + Vector3(0, 0.1, 0)
	_wash.emitting = k > 0.08
	_wash.speed_scale = 0.7 + 0.6 * k


static var _soft: Texture2D
static var _shine: Texture2D

## Light with no edge to it.
static func shine() -> Texture2D:
	if _shine == null:
		var t := soft().duplicate() as GradientTexture2D
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.12, Color(1, 1, 1, 0.72))
		g.add_point(0.3, Color(1, 1, 1, 0.32))
		g.add_point(0.6, Color(1, 1, 1, 0.07))
		t.gradient = g
		_shine = t
	return _shine

## A soft round patch, white in the middle.
static func soft() -> Texture2D:
	if _soft == null:
		var t := GradientTexture2D.new()
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 0.8))
		g.set_color(1, Color(1, 1, 1, 0))
		t.gradient = g
		t.width = 64
		t.height = 64
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		_soft = t
	return _soft
