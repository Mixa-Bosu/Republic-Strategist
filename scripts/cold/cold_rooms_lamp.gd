class_name ColdLamp
extends BoneAttachment3D
## A lamp at the side of a man's helmet: it looks where he looks. Warm, as all
## of yours are: in Renn's house every light is cold.
##
##   ColdLamp.on(rig)            his, made the first time ({..}.set_on(false): out)

const WARM := Color("ffd2a0")
const AT := Vector3(0.118, 0.085, 0.045)      # from the root of his head: to his left, up, ahead
const REACH := 11.0
const BEAM := "
shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec3 col = vec3(1.0, 0.82, 0.63);
uniform float power = 1.0;
varying float u;
varying vec3 vp;
varying vec3 vn;
void vertex() { u = clamp(-VERTEX.z / 3.4, 0.0, 1.0); vp = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz; vn = normalize(MODELVIEW_NORMAL_MATRIX * NORMAL); }
void fragment() {
	float f = pow(abs(dot(normalize(vn), normalize(vp))), 1.6);
	float near = smoothstep(0.25, 1.3, -vp.z);
	ALBEDO = col * f * (1.0 - u) * (1.0 - u) * 0.085 * power * near;
}
"

static var _cone: Mesh

var light: SpotLight3D
var _beam: ShaderMaterial
var _glass: ShaderMaterial
var _k := 0.0
var _want := 1.0


static func on(rig: TrooperRig, power := 1.0) -> ColdLamp:
	if rig == null or rig.skeleton() == null:
		return null
	var sk := rig.skeleton()
	var bone := sk.find_bone("ValveBiped.Bip01_Head1")
	if bone < 0:
		return null
	for c in sk.get_children():
		if c is ColdLamp:
			return c
	var l := ColdLamp.new()
	sk.add_child(l)
	l.bone_idx = bone
	# (built the way his head stands when he looks straight ahead)
	var to_rig := rig.global_transform.affine_inverse() * sk.global_transform
	var rest := to_rig * sk.get_bone_global_rest(bone)
	var n := Node3D.new()
	l.add_child(n)
	n.transform = rest.affine_inverse() * Transform3D(Basis.IDENTITY, rest.origin + AT)
	l._build(n, power)
	return l


func _build(n: Node3D, power: float) -> void:
	var shell := VetKit.worn(Color("2b2f36"), 1.0, 0.3, 0.5, 0.4, 0.0)
	VetKit.box(n, Vector3(0.036, 0.042, 0.070), Vector3.ZERO, shell)
	VetKit.box(n, Vector3(0.026, 0.020, 0.030), Vector3(-0.016, -0.004, -0.030), shell)
	var rim_ := VetKit.lathe(n, [[0.0205, 0.0], [0.0205, 0.012], [0.0165, 0.014], [0.0165, 0.004]], shell, Vector3(0, 0, 0.034), 16)
	rim_.rotation_degrees.x = 90
	_glass = ColdRooms.pane(WARM, 0.0)
	var g := VetKit.lathe(n, [[0.0165, 0.007], [0.0, 0.010]], _glass, Vector3(0, 0, 0.034), 14)
	g.rotation_degrees.x = 90
	ColdRooms.quiet(g)
	light = SpotLight3D.new()
	light.light_color = WARM
	light.spot_range = REACH
	light.spot_angle = 17.0
	light.spot_attenuation = 0.7
	light.spot_angle_attenuation = 0.8
	light.light_specular = 0.45
	light.light_energy = 0.0
	light.set_meta("power", 5.2 * power)
	light.position = Vector3(0, 0, 0.06)
	light.rotation = Vector3(deg_to_rad(-3.0), PI, 0)
	n.add_child(light)
	if _cone == null:
		var c := CylinderMesh.new()
		c.top_radius = 0.018
		c.bottom_radius = 0.80
		c.height = 3.4
		c.cap_top = false
		c.cap_bottom = false
		c.radial_segments = 20
		c.rings = 3
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.append_from(c, 0, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0, -1.7)))
		_cone = st.commit()
	_beam = CineKit.shader_mat(BEAM, {"power": 0.0})
	var m := MeshInstance3D.new()
	m.mesh = _cone
	m.material_override = _beam
	light.add_child(ColdRooms.quiet(m))


func set_on(yes: bool) -> void:
	_want = 1.0 if yes else 0.0


func _process(dt: float) -> void:
	if light == null or is_equal_approx(_k, _want):
		return
	_k = move_toward(_k, _want, dt * 6.0)
	light.light_energy = float(light.get_meta("power")) * _k
	light.visible = _k > 0.01
	_glass.set_shader_parameter("power", 2.4 * _k)
	_beam.set_shader_parameter("power", _k)
