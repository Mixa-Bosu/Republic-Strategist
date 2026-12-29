class_name GunLamp
extends Node3D
## A lamp clamped to the right side of a man's blaster, short of the muzzle: it
## lights what the barrel points at, and goes out while the blaster is on his
## back, in its holster or put away.
##
##   GunLamp.on(rig)                            his, made the first time
##   GunLamp.on(rig, {"power": 0.5, "reach": 8.0, "angle": 22.0, "col": Color(..), "shadow": true})
##   lamp.set_on(false)

const WHITE := Color("f1f4ff")
const FROM_MUZZLE := 0.13        ## metres back from the muzzle
const CONE := 3.4                ## how long the beam in the air is, metres
const BEAM := "
shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec3 col = vec3(0.94, 0.96, 1.0);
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

var rig: TrooperRig
var light: SpotLight3D
var beam := 1.0                  ## how much of the beam shows in the air
var _star: MeshInstance3D
var _air: ShaderMaterial
var _glass: ShaderMaterial
var _power := 5.2
var _k := 0.0
var _want := 1.0


static func on(who: TrooperRig, o := {}) -> GunLamp:
	if who == null or who.gun_node() == null:
		return null
	for c in who.gun_node().get_children():
		if c is GunLamp:
			return c
	var l := GunLamp.new()
	l.rig = who
	who.gun_node().add_child(l)
	l._build(o)
	return l


func _build(o: Dictionary) -> void:
	var gun := rig.gun_node()
	var ahead := gun.to_local(rig.muzzle()) if gun.is_inside_tree() and gun.visible else Vector3(0, 0.022, -0.5)
	var side := 0.022 if rig.sidearm else 0.030
	position = Vector3(ahead.x + side, ahead.y - 0.012, minf(ahead.z + (0.05 if rig.sidearm else FROM_MUZZLE), -0.05))
	var col: Color = o.get("col", WHITE)
	var shell := VetKit.worn(Color("23262c"), 1.0, 0.3, 0.5, 0.4, 0.0)
	VetKit.box(self, Vector3(0.020, 0.016, 0.030), Vector3(-0.014, 0.0, 0.0), shell)
	var tube := VetKit.lathe(self, [[0.0, 0.0], [0.0115, 0.0], [0.0115, 0.062], [0.0150, 0.070], [0.0150, 0.092], [0.0120, 0.092], [0.0120, 0.080]], shell, Vector3(0, 0, 0.046), 14)
	tube.rotation_degrees.x = -90
	_glass = ColdRooms.pane(col, 0.0)
	var g := VetKit.lathe(self, [[0.0122, 0.0], [0.0, 0.003]], _glass, Vector3(0, 0, -0.042), 14)
	g.rotation_degrees.x = -90
	ColdRooms.quiet(g)
	_power = 5.2 * float(o.get("power", 1.0))
	beam = float(o.get("beam", 2.0))
	light = SpotLight3D.new()
	light.light_color = col
	light.spot_range = float(o.get("reach", 11.0))
	light.spot_angle = float(o.get("angle", 18.0))
	light.spot_attenuation = 0.7
	light.spot_angle_attenuation = 0.8
	light.light_specular = 0.45
	light.light_energy = 0.0
	light.shadow_enabled = bool(o.get("shadow", false))
	light.position = Vector3(0, 0, -0.05)
	add_child(light)
	if _cone == null:
		var c := CylinderMesh.new()
		c.top_radius = 0.018
		c.bottom_radius = 0.80
		c.height = CONE
		c.cap_top = false
		c.cap_bottom = false
		c.radial_segments = 20
		c.rings = 3
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.append_from(c, 0, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0, -CONE * 0.5)))
		_cone = st.commit()
	_air = CineKit.shader_mat(BEAM, {"power": 0.0, "col": Vector3(col.r, col.g, col.b)})
	var m := MeshInstance3D.new()
	m.mesh = _cone
	m.material_override = _air
	m.set_meta("aim_skip", true)
	light.add_child(ColdRooms.quiet(m))
	_star = MeshInstance3D.new()
	_star.mesh = CineKit.quad()
	_star.material_override = BattleFx.paint("flare", col, true)
	_star.scale = Vector3.ONE * float(o.get("star", 0.30))
	_star.position = Vector3(0, 0, -0.055)
	add_child(ColdRooms.quiet(_star))
	_show()


func set_on(yes: bool) -> void:
	_want = 1.0 if yes else 0.0


## The blaster is in his hands (or lies where he dropped it).
func _held() -> bool:
	return is_instance_valid(rig) and rig.gun_node() != null and rig.gun_node().visible and rig.slung < 0.4 and not rig.gun_away


func _process(dt: float) -> void:
	var to := _want if _held() else 0.0
	if is_equal_approx(_k, to):
		return
	_k = move_toward(_k, to, dt * 6.0)
	_show()


func _show() -> void:
	light.light_energy = _power * _k
	light.visible = _k > 0.01
	_star.visible = _k > 0.01
	_glass.set_shader_parameter("power", 2.4 * _k)
	_air.set_shader_parameter("power", _k * beam)
