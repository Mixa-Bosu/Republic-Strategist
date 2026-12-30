class_name RunLamp
extends Node3D
## The engineer's lamp Rook clips on his rifle in the mine: it lights what the
## barrel points at. It hangs before your eyes like the rifle does (RunHands),
## and the light it throws falls on the place.
##
##   lamp = RunLamp.on(hands)        lamp.on = true        lamp.tick(dt, eye)

const COL := Color("ffe2b4")
const REACH := 19.0
const ANGLE := 35.0
const POWER := 9.0
const CLOSE := 0.10                              ## so much of that is enough for what is an arm's length off
const AT := Vector3(0.040, 0.034, -0.245)        ## on the rifle, in its own space
const BEAM := "
shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec3 col = vec3(1.0, 0.88, 0.7);
uniform float power = 0.0;
uniform sampler2D dust : filter_linear_mipmap, repeat_enable;
varying float u;
varying vec3 vp;
varying vec3 vn;
varying vec3 wp;
void vertex() {
	u = clamp(-VERTEX.z / 7.0, 0.0, 1.0);
	vp = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vn = normalize(MODELVIEW_NORMAL_MATRIX * NORMAL);
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float f = pow(abs(dot(normalize(vn), normalize(vp))), 1.8);
	float near = smoothstep(0.35, 1.8, -vp.z);
	float d = texture(dust, wp.xy * 0.35 + vec2(TIME * 0.010, wp.z * 0.3)).r;
	ALBEDO = col * f * pow(1.0 - u, 1.7) * 0.050 * power * near * (0.5 + d);
}"

static var _cone: ArrayMesh

var on := false                  ## switched on
var there := false               ## he has one
var k := 0.0                     ## how far on it is just now
var at_work := 0.0               ## 1: the rifle lies on the floor and it lights what is right before it (RunDefuse)
var look_to := Vector3.INF       ## ... that, in the world
var hands: RunHands
var light: SpotLight3D
var _case: Node3D                # what one sees of it, on the rifle
var _glass: StandardMaterial3D
var _star: MeshInstance3D
var _air: ShaderMaterial
var _motes: CPUParticles3D
var _t := 0.0


static func fitted(h: RunHands) -> RunLamp:
	var l := RunLamp.new()
	l.name = "Lamp"
	l.hands = h
	h.add_child(l)
	l._made()
	return l


func _made() -> void:
	light = SpotLight3D.new()
	light.light_color = COL
	light.spot_range = REACH
	light.spot_angle = ANGLE
	light.spot_attenuation = 0.75
	light.spot_angle_attenuation = 0.5
	light.light_specular = 0.6
	light.light_energy = 0.0
	light.shadow_enabled = true
	light.shadow_bias = 0.04
	light.shadow_normal_bias = 1.2
	add_child(light)
	if _cone == null:
		var c := CylinderMesh.new()
		c.top_radius = 0.03
		c.bottom_radius = 2.7
		c.height = 7.0
		c.cap_top = false
		c.cap_bottom = false
		c.radial_segments = 28
		c.rings = 8
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.append_from(c, 0, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0, -3.5)))
		_cone = st.commit()
	_air = CineKit.shader_mat(BEAM, {"power": 0.0, "col": Vector3(COL.r, COL.g, COL.b), "dust": load("res://assets/ground/dirty_concrete_albedo.jpg")})
	var m := MeshInstance3D.new()
	m.mesh = _cone
	m.material_override = _air
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	light.add_child(m)
	# dust that drifts through it
	_motes = CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 0.012
	_motes.mesh = q
	var g := BattleFx.paint("dot", Color(COL, 0.55), true)
	g.disable_fog = true
	_motes.material_override = g
	_motes.amount = 46
	_motes.lifetime = 5.0
	_motes.preprocess = 5.0
	_motes.local_coords = false
	_motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_motes.emission_box_extents = Vector3(0.7, 0.6, 1.6)
	_motes.gravity = Vector3(0, -0.012, 0)
	_motes.direction = Vector3(1, 0.3, 0)
	_motes.spread = 180.0
	_motes.initial_velocity_min = 0.01
	_motes.initial_velocity_max = 0.06
	_motes.scale_amount_min = 0.35
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0))
	fade.set_color(1, Color(1, 1, 1, 0))
	fade.add_point(0.3, Color.WHITE)
	fade.add_point(0.7, Color.WHITE)
	_motes.color_ramp = fade
	_motes.position = Vector3(0, 0, -2.9)
	_motes.emitting = false
	light.add_child(_motes)


## Clipped to that rifle, with a strap round the barrel.
func _clip(gun: Node3D) -> void:
	_case = Node3D.new()
	gun.add_child(_case)
	_case.position = AT
	_glass = case_(_case)
	_star = MeshInstance3D.new()
	_star.mesh = CineKit.quad()
	_star.material_override = BattleFx.paint("flare", COL, true)
	_star.position = Vector3(0, 0, -0.05)
	_star.scale = Vector3.ONE * 0.22
	_case.add_child(_star)
	RunHands._shows(_case)


## What one sees of it: a tin case with a round glass that looks along -z.
## Returns the glass.
static func case_(up: Node3D) -> StandardMaterial3D:
	var tin := VetKit.worn(Color("5a5a50"), 0.5, 1.0, 0.5, 0.45, 0.0)
	var black := VetKit.worn(Color("1c1d1f"), 0.5, 0.6, 0.8, 0.05, 0.0)
	var body := VetKit.lathe(up, [[0.0, -0.040], [0.0195, -0.040], [0.0215, -0.036], [0.0215, 0.014], [0.0245, 0.020], [0.0245, 0.026], [0.0225, 0.027], [0.0225, 0.032], [0.0265, 0.034], [0.0265, 0.046], [0.0235, 0.046], [0.0215, 0.036]], tin, Vector3.ZERO, 28)
	body.rotation_degrees.x = -90
	var glass := StandardMaterial3D.new()
	glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glass.disable_fog = true
	glass.albedo_color = Color(0.10, 0.10, 0.09)
	var g := VetKit.lathe(up, [[0.0220, 0.037], [0.012, 0.0395], [0.0, 0.040]], glass, Vector3.ZERO, 24)
	g.rotation_degrees.x = -90
	VetKit.box(up, Vector3(0.012, 0.007, 0.016), Vector3(0.0, 0.0245, 0.010), black)
	for z: float in [0.014, -0.010]:
		var s := VetKit.lathe(up, [[0.0220, -0.0045], [0.0235, -0.0045], [0.0235, 0.0045], [0.0220, 0.0045]], black, Vector3(0, 0, z), 28)
		s.rotation_degrees.x = -90
	VetKit.box(up, Vector3(0.024, 0.016, 0.034), Vector3(-0.024, -0.004, 0.002), black)
	return glass


## eye: where you look from, and to.
func tick(dt: float, eye: Transform3D) -> void:
	_t += dt
	var up := hands.key == "dc15s" and hands.visible and hands.shown
	if there and _case == null and hands._guns.has("dc15s"):
		_clip(hands._guns["dc15s"].node)
	if _case != null:
		_case.visible = there
	k = move_toward(k, 1.0 if on and there and up else 0.0, dt * 9.0)
	# (it is old: now and then it wavers)
	var shaky := 1.0 - 0.10 * maxf(0.0, sin(_t * 1.7) * sin(_t * 5.3 + 1.0)) - 0.05 * absf(sin(_t * 23.0)) * maxf(0.0, sin(_t * 0.71))
	light.visible = k > 0.01
	light.light_energy = POWER * k * shaky * lerpf(1.0, CLOSE, at_work)
	light.shadow_bias = lerpf(0.04, 0.008, at_work)
	light.shadow_normal_bias = lerpf(1.2, 0.25, at_work)
	_air.set_shader_parameter("power", k * shaky * (1.0 - at_work))
	_motes.emitting = light.visible
	if _case == null:
		return
	_star.visible = k > 0.01
	_glass.albedo_color = Color(0.10, 0.10, 0.09).lerp(COL * 2.2, k)
	if not up:
		return
	# Where the barrel points, and half of that where you look.
	var x := hands._gun_x
	var way := (x.basis * Vector3.FORWARD).normalized().slerp(Vector3.FORWARD, 0.6).normalized()
	var from := x * (AT + Vector3(0, 0, -0.07))
	if look_to != Vector3.INF:
		way = way.slerp((eye.affine_inverse() * look_to - from).normalized(), at_work).normalized()
	light.transform = Transform3D(Basis.looking_at(way, Vector3.UP), from)


## Is that point in its light?
func shows(p: Vector3) -> bool:
	if k < 0.4:
		return false
	var to := p - light.global_position
	return to.length() < REACH * 0.85 and to.normalized().dot(-light.global_basis.z) > cos(deg_to_rad(ANGLE * 0.95))
