class_name FlightRing
extends MeshInstance3D
## A ring of light to fly through, hung in space by a wing pilot's projector.

const R := 3.6
const LOOK := "
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform float on = 1.0;       // 1 = this one next, less = later
uniform float gone = 0.0;     // 0 to 1: flown through
uniform float clock = 0.0;
float band(float r, float at, float w) { return smoothstep(w, 0.0, abs(r - at)); }
void fragment() {
	vec2 p = (UV - 0.5) * 2.0 * 1.25;
	float r = length(p) / (1.0 + gone * 0.35);
	float a = atan(p.y, p.x);
	float k = band(r, 0.92, 0.022) + 0.45 * band(r, 0.92, 0.10);
	float seg = step(0.32, fract(a / 6.2831853 * 6.0 + clock * 0.10));
	k += band(r, 1.03, 0.030) * seg * 0.9;
	float tick = step(0.86, fract(a / 6.2831853 * 48.0 - clock * 0.25));
	k += band(r, 0.82, 0.030) * tick * 0.8;
	k += smoothstep(0.95, 0.2, r) * 0.035;
	k *= 0.86 + 0.14 * sin(clock * 9.0 + r * 60.0);
	vec3 c = mix(vec3(0.25, 0.62, 1.0), vec3(1.0, 0.72, 0.30), smoothstep(0.75, 1.0, on));
	c = mix(c, vec3(0.45, 1.0, 0.68), clamp(gone * 3.0, 0.0, 1.0));
	ALBEDO = c * (0.55 + on * 1.1);
	ALPHA = clamp(k * (0.30 + 0.70 * on) * (1.0 - gone), 0.0, 1.0);
}
"

var mat: ShaderMaterial
var passed := false
var _k := 0.0
var _gone := 0.0
var _t := 0.0


func _init() -> void:
	var q := QuadMesh.new()
	q.size = Vector2.ONE * R * 2.0 * 1.25
	mesh = q
	mat = CineKit.shader_mat(LOOK)
	material_override = mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Up at a place, its hole along a way.
func hang(at: Vector3, way: Vector3) -> void:
	look_at_from_position(at, at + way, Vector3.UP)


## Up again (a second lap).
func again() -> void:
	passed = false
	_gone = 0.0
	_k = 0.0
	visible = true


func frame(dt: float, next: bool) -> void:
	_t += dt
	_k = lerpf(_k, 1.0 if next else 0.45, 1.0 - exp(-dt * 5.0))
	if passed:
		_gone = minf(1.0, _gone + dt * 1.8)
		visible = _gone < 1.0
	mat.set_shader_parameter("on", _k)
	mat.set_shader_parameter("gone", _gone)
	mat.set_shader_parameter("clock", _t)


## Did she fly through between these two places? 1 = through, -1 = past it.
func between(a: Vector3, b: Vector3) -> int:
	var inv := global_transform.affine_inverse()
	var la := inv * a
	var lb := inv * b
	if la.z * lb.z > 0.0 or is_equal_approx(la.z, lb.z):
		return 0
	var at := la.lerp(lb, la.z / (la.z - lb.z))
	return 1 if Vector2(at.x, at.y).length() < R * 1.15 else -1
