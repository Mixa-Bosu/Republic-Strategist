class_name VetWayBars
extends RefCounted
## The barricade that keeps an eye on the court. Its lamp goes slowly from house
## to house; whoever walks on past 1140 is seen from forty metres off: the lamp
## stops on you, one droid after the other turns, one calls out, and if you go
## on they take aim, and one of your men has you by the arm by then.
##
##   var b := VetWayBars.new(place, patrol.guards)
##   b.tick(delta, where you are)
##   b.wary        0 (they look about) to 1 (all of them look at you)
##   b.fetch(at)   -> bool: you've gone far enough
##   b.says        (line, which droid) -> void

const SEES := 40.0               # metres from the first of them
const ENOUGH := 30.0             # and here your men stop you
const CALLS := ["You there. This street is closed.", "Halt. There is nothing up here.", "Turn around, citizen. Curfew is at ten.", "This is a barricade. That is why it is here."]
const SHRUGS := ["It has turned around.", "Good. I did not want to fill in the form.", "It was only lost."]
const LAMP := Vector3(1.08, 2.74, -109.4)       # from VetPortTown.BARS on

var guards: Array[SoiWatch] = []
var wary := 0.0
var says := Callable()
var _lamp: Node3D
var _spot: SpotLight3D
var _beam: MeshInstance3D
var _paint: ShaderMaterial
var _to := Vector3.ZERO          # where it shines
var _t := 0.0
var _quiet := 0.0                # till one of them says something again
var _called := false
var _line := -1
var _front := VetPortTown.BARS

const BEAM := "shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec3 col = vec3(1.0, 0.9, 0.7); uniform float k = 0.05; varying float along;
void vertex() { along = VERTEX.y / 30.0 + 0.5; }
void fragment() {
	float rim = abs(dot(normalize(NORMAL), normalize(VIEW)));
	ALBEDO = col * k * pow(rim, 1.6) * pow(1.0 - along, 1.4) * smoothstep(0.0, 0.03, along);
}"


func _init(place: LivePlace, of: Array[SoiWatch]) -> void:
	guards = of
	for w in guards:
		_front = minf(_front, w.position.x)
	_lamp = Node3D.new()
	_lamp.name = "Search lamp"
	place.add_child(_lamp)
	_lamp.position = Vector3(VetPortTown.BARS, 0, 0) + LAMP
	_spot = SpotLight3D.new()
	_lamp.add_child(_spot)
	_spot.spot_range = 62.0
	_spot.spot_angle = 5.2
	_spot.spot_attenuation = 0.35
	_spot.light_energy = 5.0
	_spot.light_color = Color("ffe9c4")
	_spot.shadow_enabled = false
	_beam = MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 2.6
	c.bottom_radius = 0.12
	c.height = 30.0
	c.radial_segments = 28
	c.rings = 5
	c.cap_top = false
	c.cap_bottom = false
	_beam.mesh = c
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_paint = ShaderMaterial.new()
	_paint.shader = Shader.new()
	_paint.shader.code = BEAM
	_beam.material_override = _paint
	_lamp.add_child(_beam)
	_beam.rotation.x = -PI / 2.0         # (its thin end at the lamp, along -z)
	_beam.position.z = -15.0
	_to = Vector3(80, 0, VetPortTown.COURT_Z)


func off(at: Vector3) -> float:
	return _front - at.x


## They have you: your men take over.
func fetch(at: Vector3) -> bool:
	return at.z < -100.0 and off(at) < ENOUGH


func tick(delta: float, at: Vector3) -> void:
	_t += delta
	_quiet -= delta
	var d := off(at)
	var here := at.z < -100.0 and d < 62.0
	_lamp.visible = at.x > 14.0 and at.z < -98.0
	var seen := here and d < SEES
	wary = move_toward(wary, 1.0 if seen else 0.0, delta * (0.55 if seen else 0.16))
	# The lamp: along the houses and back, or on you.
	var goes := Vector3(lerpf(72.0, 92.0, 0.5 + 0.5 * sin(_t * 0.23)), 0.6, VetPortTown.COURT_Z + 6.4 * sin(_t * 0.41))
	if seen or wary > 0.5:
		goes = at + Vector3(0, 0.2, 0)
	_to = _to.lerp(goes, 1.0 - exp(-(2.6 if seen else 0.9) * delta))
	if _lamp.visible and _lamp.global_position.distance_to(_lamp.get_parent_node_3d().to_global(_to)) > 1.0:
		_lamp.look_at(_lamp.get_parent_node_3d().to_global(_to))
	_paint.set_shader_parameter("k", 0.05 + 0.03 * wary)
	# One after the other they look round, and the first two take aim.
	for i in guards.size():
		var w := guards[i]
		var k := smoothstep(0.12 + i * 0.14, 0.3 + i * 0.14, wary)
		if k > 0.5 and w.state != SoiWatch.OFF:
			w.spot = at + Vector3(0, 1.3, 0)
			var aims := wary > 0.92 and i in [0, 2] and d < SEES - 5.0
			var s := SoiWatch.SEEN if aims else SoiWatch.DOUBT
			if w.state != s:
				w.state = s
				w.t = 0.0
			w.t = minf(w.t, 1.2)          # (it stays where it is: it doesn't come and look)
		elif w.state in [SoiWatch.DOUBT, SoiWatch.SEEN] and k <= 0.5:
			w._to_state(SoiWatch.FIXED)      # (and back it turns, by itself)
	if seen and wary > 0.42 and not _called and _quiet <= 0.0:
		_called = true
		_quiet = 7.0
		_line = (_line + 1) % CALLS.size()
		if says.is_valid():
			says.call(CALLS[_line], 0)
	elif _called and not seen and wary < 0.35:
		_called = false
		_quiet = 3.0
		if says.is_valid() and here:
			says.call(SHRUGS[_line % SHRUGS.size()], 1)
