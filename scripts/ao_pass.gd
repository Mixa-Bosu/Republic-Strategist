class_name AoPass
extends MeshInstance3D
## Soft shadow where things meet: under furniture, in corners, between a boot
## and the deck. This renderer has none of its own, so this draws one over the
## finished picture from its depth, before the holograms and glass go on.

const SHADER := "
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform float near_r = 0.22;     // metres: the dark line where two things touch
uniform float far_r = 0.95;      // metres: the soft dark of a corner
uniform float strength = 1.0;
uniform float reach = 45.0;      // metres from your eye where it has faded out
uniform vec4 haze;               // the fog: how thick, where it begins and ends (0: it has no end), its curve
const float WIDEST = 0.2;        // of the picture's height: wider than that, and the few points show as stripes

void vertex() { POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0); }

vec3 view_at(vec2 uv, mat4 inv) {
	float d = textureLod(depth_tex, uv, 0.0).r;
	vec4 p = inv * vec4(vec3(uv, d) * 2.0 - 1.0, 1.0);
	return p.xyz / p.w;
}

void fragment() {
	vec2 px = 1.0 / VIEWPORT_SIZE;
	vec3 c = view_at(SCREEN_UV, INV_PROJECTION_MATRIX);
	float ao = 0.0;
	if (-c.z < reach) {
		vec3 l = view_at(SCREEN_UV - vec2(px.x, 0.0), INV_PROJECTION_MATRIX), r = view_at(SCREEN_UV + vec2(px.x, 0.0), INV_PROJECTION_MATRIX);
		vec3 u = view_at(SCREEN_UV - vec2(0.0, px.y), INV_PROJECTION_MATRIX), d = view_at(SCREEN_UV + vec2(0.0, px.y), INV_PROJECTION_MATRIX);
		vec3 dx = abs(r.z - c.z) < abs(c.z - l.z) ? r - c : c - l;
		vec3 dy = abs(d.z - c.z) < abs(c.z - u.z) ? d - c : c - u;
		vec3 n = normalize(cross(dy, dx));
		if (dot(n, c) > 0.0) { n = -n; }
		// Four pixels share the work: each looks at a quarter of the points,
		// and they take the average below. So there is no grain.
		vec2 cell = mod(floor(FRAGCOORD.xy), 2.0);
		float k = cell.x + 2.0 * cell.y;
		float focal = abs(PROJECTION_MATRIX[1][1]) * 0.5;
		float asp = VIEWPORT_SIZE.y / VIEWPORT_SIZE.x;
		const int N = 12;
		for (int ring = 0; ring < 2; ring++) {
			float rad = ring == 0 ? near_r : far_r;
			float sr = min(rad * focal / -c.z, WIDEST);
			rad = sr * -c.z / focal;
			float sum = 0.0;
			if (sr > px.y * 1.5) {
				for (int i = 0; i < N; i++) {
					float j = float(i * 4) + k;
					float a = j * 2.39996;
					float q = sqrt((j + 0.5) / float(N * 4));
					vec2 at = SCREEN_UV + vec2(cos(a) * asp, sin(a)) * q * sr;
					vec3 v = view_at(at, INV_PROJECTION_MATRIX) - c;
					float vv = dot(v, v);
					float vn = dot(v, n) - 0.012 - 0.0012 * -c.z;
					float f = max(0.0, 1.0 - vv / (rad * rad));
					sum += f * max(0.0, vn) / sqrt(vv + 0.0001);
				}
			}
			ao += sum / float(N) * (ring == 0 ? 1.7 : 2.3);
		}
		ao *= 1.0 - smoothstep(reach * 0.5, reach, -c.z);
		// What the fog hides has no shadow to show.
		if (haze.x > 0.0) {
			float far = length(c);
			ao *= haze.z > 0.0 ? 1.0 - pow(smoothstep(haze.y, haze.z, far), haze.w) * haze.x : exp(-far * haze.x);
		}
	}
	vec2 side = mod(floor(FRAGCOORD.xy), 2.0) - 0.5;
	if (fwidth(c.z) < 0.12 + 0.03 * -c.z) {
		ao -= dFdx(ao) * side.x;
		ao -= dFdy(ao) * side.y;
	}
	ALBEDO = vec3(0.0);
	ALPHA = clamp(ao * strength, 0.0, 0.8);
}
"

static var _shader: Shader

var _mat := ShaderMaterial.new()
var _haze := Vector4.ZERO


func _init() -> void:
	name = "ao"
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	mesh = q
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER
	_mat.shader = _shader
	_mat.render_priority = -128
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3.ONE * -5000.0, Vector3.ONE * 10000.0)
	layers = 0xFFFFF
	process_mode = Node.PROCESS_MODE_ALWAYS


## The pass has to know of the fog itself: it draws over a picture that already has it.
func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var env := cam.environment if cam.environment != null else cam.get_world_3d().environment
	var now := Vector4.ZERO
	if env != null and env.fog_enabled:
		now.x = env.fog_density
		if env.fog_mode == Environment.FOG_MODE_DEPTH:
			now = Vector4(now.x, env.fog_depth_begin, env.fog_depth_end if env.fog_depth_end > 0.0 else cam.far, env.fog_depth_curve)
	if now != _haze:
		_haze = now
		_mat.set_shader_parameter("haze", now)
