class_name RunSearchlight
extends Node3D
## One of the droids' searchlights over the flat ground: a drum on a yoke that
## goes from one side to the other and back, the beam in the fog, and the patch
## of light it puts on the mud. Shot in the glass it goes dark.
##
##   var l := RunSearchlight.new(place, at, [Vector2(..), Vector2(..), ..], 4.4)
##   l.tick(dt)            l.on_him(you)  is he in it?

const TALL := 1.74               ## metres from its feet to the middle of the drum
const HALF := 5.6                ## degrees from the middle of the beam to its edge
const COL := Color("e6efff")
const QUICK := 7.0               ## how fast it turns to somebody, metres a second on the ground

const BEAM := "
shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// The beam in the fog: thick in its middle, nothing at its edges, thinner the
// further it goes, and it isn't the same twice where the fog drifts through.
uniform vec3 col = vec3(0.9, 0.95, 1.0);
uniform float k = 0.16;
uniform float dies = 1.5;
uniform sampler2D billows : repeat_enable, filter_linear_mipmap;
varying vec3 at;
void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float rim = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 2.6);
	// (the side of an engine's cylinder has only half of UV.y)
	float u = clamp(UV.y * 2.0, 0.0, 1.0);
	float fade = pow(1.0 - u, dies) * smoothstep(0.0, 0.02, u);
	fade *= smoothstep(0.5, 6.0, -VERTEX.z);
	float n = texture(billows, at.xz * 0.045 + vec2(TIME * 0.012, at.y * 0.11)).r;
	ALBEDO = col * k * rim * fade * (0.45 + 1.1 * n);
}
"

signal out(l: RunSearchlight)

var land: RunLand
var stops: Array = []            ## what it goes to, one after the other: places on the ground
var pace := 4.4                  ## metres a second along the ground
var at := Vector3.ZERO           ## where its light lies now
var after := Vector3.INF         ## it keeps to this one (somebody it has seen)
var dead := false
var drum: Node3D
var yoke: Node3D
var spot: SpotLight3D
var beam: MeshInstance3D
var lens: MeshInstance3D
var tag := ""
var _to := 0
var _rest := 0.0
var _t := 0.0
var _hum: AudioStreamPlayer3D


func _init(l: RunLand, where: Vector3, going: Array, speed := 4.4, called := "lamp") -> void:
	land = l
	stops = going
	pace = speed
	tag = called
	l.add_child(self)
	position = where
	_made()
	at = _on(stops[0])
	_turns()
	l.solids.add(where + Vector3.UP * 0.9, Vector3(0.8, 1.8, 0.8), 0.0, tag + "_stand", true, false)


func _on(p: Vector2) -> Vector3:
	return Vector3(p.x, land.top(p.x, p.y), p.y)


func _made() -> void:
	var steel := LiveSet.worn(Color("3a3630"), 0.5, 0.8, 0.7, 0.25, 0.0)
	var dark := LiveSet.worn(Color("211f1c"), 0.4, 0.7, 0.7, 0.3, 0.0)
	# three legs and a post
	for i in 3:
		var a := i * TAU / 3.0 + 0.4
		var foot := Vector3(cos(a) * 0.62, 0.0, sin(a) * 0.62)
		foot.y = land.top(position.x + foot.x, position.z + foot.z) - position.y - 0.05
		land.rod(foot, Vector3(cos(a) * 0.06, 0.98, sin(a) * 0.06), 0.026, steel, self)
		land.lathe([[0.0, 0.03], [0.075, 0.025], [0.085, 0.0]], dark, foot + Vector3.UP * 0.02, 0.0, 360.0, 14, self)
		land.rod(foot.lerp(Vector3(0, 0.98, 0), 0.45), Vector3(0, 0.44, 0), 0.012, steel, self)
	land.lathe([[0.05, 0.40], [0.05, 1.02], [0.085, 1.03], [0.085, 1.09], [0.0, 1.10]], steel, Vector3.ZERO, 0.0, 360.0, 18, self)
	yoke = Node3D.new()
	add_child(yoke)
	yoke.position.y = 1.10
	var arm := []
	for i in 9:
		var a := lerpf(0.0, PI, i / 8.0)
		arm.append(Vector3(cos(a) * 0.40, TALL - 1.10 - 0.02 - sin(a) * 0.56, 0.0))
	land.cable(arm, 0.024, steel, yoke)
	drum = Node3D.new()
	yoke.add_child(drum)
	drum.position.y = TALL - 1.10
	# (it looks along -z; what is turned is turned about z)
	var tub := Node3D.new()
	drum.add_child(tub)
	tub.rotation.x = -PI / 2.0
	land.lathe([[0.0, -0.30], [0.12, -0.29], [0.235, -0.20], [0.285, -0.06], [0.295, 0.0], [0.295, 0.17], [0.325, 0.175], [0.325, 0.215], [0.285, 0.215], [0.28, 0.13]], steel, Vector3.ZERO, 0.0, 360.0, 36, tub)
	for y: float in [-0.12, -0.05, 0.02]:
		land.lathe([[0.27, y - 0.012], [0.318, y - 0.010], [0.318, y + 0.010], [0.27, y + 0.012]], dark, Vector3.ZERO, 0.0, 360.0, 36, tub)
	for s: float in [-1.0, 1.0]:
		land.rod(Vector3(s * 0.29, 0, 0), Vector3(s * 0.42, 0, 0), 0.034, dark, drum)
	for s: float in [-0.14, 0.0, 0.14]:
		land.rod(Vector3(-sqrt(0.0784 - s * s), s, -0.205), Vector3(sqrt(0.0784 - s * s), s, -0.205), 0.006, dark, drum)
	# the glass
	lens = MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.282
	disc.bottom_radius = 0.282
	disc.height = 0.02
	disc.radial_segments = 36
	lens.mesh = disc
	lens.rotation.x = PI / 2.0
	lens.position.z = -0.15
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color("f4f8ff")
	glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glass.disable_fog = true
	lens.material_override = glass
	lens.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	drum.add_child(lens)
	var halo := CineKit.glow(3.2, COL, 0.8)
	halo.name = "Halo"
	drum.add_child(halo)
	halo.position.z = -0.4
	spot = SpotLight3D.new()
	drum.add_child(spot)
	spot.position.z = -0.25
	spot.light_color = COL
	spot.light_energy = 26.0
	spot.spot_range = 78.0
	spot.spot_angle = HALF + 1.6
	spot.spot_attenuation = 0.35
	spot.spot_angle_attenuation = 0.6
	spot.light_specular = 0.35
	spot.shadow_enabled = false            # (what it shone on would get nothing of the moon)
	beam = ColdLandLamps.cone(drum, Vector3(0, 0, -0.2), Vector3(0, 0, -62.0), 2.0 * 62.0 * tan(deg_to_rad(HALF)), COL)
	(beam.mesh as CylinderMesh).radial_segments = 72
	beam.material_override = CineKit.shader_mat(BEAM, {"k": 0.19, "dies": 0.95, "col": Vector3(COL.r, COL.g, COL.b), "billows": MireFog._noise_tex})
	# its power, a box with a cable to it
	land.cable([Vector3(0.0, 0.5, 0.05), Vector3(0.25, 0.06, 0.3), Vector3(0.8, 0.03, 0.7), Vector3(1.4, 0.2, 0.9)], 0.014, dark, self)
	for g: Node in find_children("*", "GeometryInstance3D", true, false):
		if g == beam or g == halo or g == lens:
			g.set_meta("far", true)
		else:
			(g as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hum = Sfx.loop_at("servo_turn", self, -14.0, 3.0, 26.0)


func head() -> Vector3:
	return drum.global_position


func tick(dt: float) -> void:
	if dead:
		return
	_t += dt
	if after != Vector3.INF:
		at = at.move_toward(after, QUICK * dt)
	elif _rest > 0.0:
		_rest -= dt
	else:
		var to := _on(stops[_to])
		var left := at.distance_to(to)
		# (slower where it turns round)
		at = at.move_toward(to, pace * clampf(left / 3.0, 0.25, 1.0) * dt)
		if left < 0.15:
			_to = (_to + 1) % stops.size()
			_rest = 0.5
	at.y = lerpf(at.y, land.top(at.x, at.z), 1.0 - exp(-4.0 * dt))
	_turns()


func _turns() -> void:
	var h := position + Vector3.UP * TALL
	var d := at + Vector3.UP * 0.4 - h
	yoke.rotation.y = atan2(-d.x, -d.z)
	drum.rotation.x = atan2(d.y, Vector2(d.x, d.z).length())


## How far out of the middle of the beam that is: 0 in the middle, 1 at its edge.
func off(p: Vector3) -> float:
	if dead:
		return INF
	var h := position + Vector3.UP * TALL
	return rad_to_deg((p - h).angle_to(at + Vector3.UP * 0.4 - h)) / HALF


## Does its light fall on him: on his chest or on his head?
func on_him(you: RunYou) -> bool:
	if dead:
		return false
	var h := position + Vector3.UP * TALL
	for p: Vector3 in [you.head(), you.chest()]:
		if off(p) < 1.0 and land.sees(h, p):
			return true
	return false


## A shot that ends there: is it the glass it goes through?
func shot(from: Vector3, to: Vector3) -> bool:
	if dead:
		return false
	var h := head()
	var way := (to - from).normalized()
	return Geometry3D.get_closest_point_to_segment(h, from, to + way * 0.4).distance_to(h) < 0.42


func breaks() -> void:
	if dead:
		return
	dead = true
	for n: Node3D in [spot, beam, drum.get_node("Halo")]:
		n.visible = false
	(lens.material_override as StandardMaterial3D).albedo_color = Color("0b0d10")
	(lens.material_override as StandardMaterial3D).disable_fog = false
	drum.rotation.x = -0.6
	if _hum != null and is_instance_valid(_hum):
		_hum.stop()
	Sfx.play_from("lamp_break", land, head(), 3.0, 0.05)
	out.emit(self)
