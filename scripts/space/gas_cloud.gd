class_name GasCloud
extends MeshInstance3D
## A nebula on the battle map: a real cloud you can turn round, fly into and
## see the stars through (v0.68). One pass through a box of noise for every
## pixel it covers, stopping at whatever ship is in the way, so she sinks into
## the gas as she flies in. It used to be thirty soft blobs.

const FLAT := 0.42       ## how thick it is next to how wide

const SHADER := "
shader_type spatial;
render_mode unshaded, blend_mix, cull_front, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;
uniform sampler3D gas : hint_default_black, repeat_enable, filter_linear;
uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec3 half_size = vec3(1.0);
uniform vec3 seed = vec3(0.0);
uniform vec3 sun = vec3(0.0, 1.0, 0.0);
uniform vec3 dark : source_color;
uniform vec3 mid : source_color;
uniform vec3 lit : source_color;
uniform vec3 cool : source_color;
varying vec3 eye;
varying vec3 far;
varying vec3 sun_in;

void vertex() {
	// Everything in the cloud's own measure: a ball of radius 1.
	mat4 into = inverse(MODEL_MATRIX);
	eye = (into * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz / half_size;
	far = VERTEX / half_size;
	sun_in = normalize(mat3(into) * sun / half_size);
}

float thick(vec3 p, out float big) {
	big = texture(gas, p * 0.31 + seed).r;
	float fine = texture(gas, p * 0.95 + seed.yzx + big * 0.22).r;
	// Torn at the rim, open in places, never a clean ball.
	float rim = 1.0 - smoothstep(0.42, 1.0, length(p) + (0.5 - big) * 0.85);
	rim *= 1.0 - smoothstep(0.82, 1.0, length(p));
	float g = big * 0.62 + fine * 0.58 - 0.47;
	if (g * rim <= 0.0) { return 0.0; }
	// Wisps: the finest grain only eats into the thin parts.
	float wisp = texture(gas, p * 2.7 + seed.zxy + fine * 0.3).r;
	return clamp(g * 2.6 - (1.0 - g) * wisp * 0.55 + 0.06, 0.0, 1.0) * rim;
}

void fragment() {
	vec3 way = far - eye;
	float a = dot(way, way);
	float h = dot(eye, way);
	float c = dot(eye, eye) - 1.0;
	float d = h * h - a * c;
	if (d <= 0.0) { discard; }
	d = sqrt(d);
	float t0 = max((-h - d) / a, 0.0);
	float t1 = (-h + d) / a;
	// How far the nearest solid thing is along this line, in the same measure.
	float z = texture(depth_tex, SCREEN_UV).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(vec3(SCREEN_UV, z) * 2.0 - 1.0, 1.0);
	t1 = min(t1, length(v.xyz / v.w) / length(VERTEX));
	if (t1 <= t0) { discard; }
	const int STEPS = 26;
	float step_t = (t1 - t0) / float(STEPS);
	// Interleaved gradient noise (Jorge Jimenez, SIGGRAPH 2014) hides the steps.
	float t = t0 + step_t * fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	float len = step_t * length(way);
	float through = 1.0;
	vec3 sum = vec3(0.0);
	for (int i = 0; i < STEPS; i++) {
		vec3 p = eye + way * t;
		float big;
		float g = thick(p, big);
		if (g > 0.004) {
			// Lit where it thins out towards the sun.
			float to_sun = texture(gas, (p + sun_in * 0.22) * 0.31 + seed).r;
			float l = clamp(0.42 + (big - to_sun) * 3.2, 0.0, 1.0);
			vec3 col = mix(dark, mid, smoothstep(0.0, 0.55, l));
			col = mix(col, lit, smoothstep(0.5, 1.0, l) * (1.0 - g * 0.4));
			// Another gas mixed in here and there.
			col = mix(col, cool * (0.25 + 0.9 * l), smoothstep(0.5, 0.72, texture(gas, p.zxy * 0.23 + seed.zxy).r));
			float o = 1.0 - exp(-g * len * 2.7);
			sum += through * o * col;
			through *= 1.0 - o;
			if (through < 0.04) { break; }
		}
		t += step_t;
	}
	float alpha = 1.0 - through;
	ALBEDO = sum / max(alpha, 0.0001);
	ALPHA = alpha * 0.86;
}
"

static var _code: Shader
static var _noise: NoiseTexture3D


## `r` = how far it reaches on the battle plane, `sun` = where the light comes
## from, `no` = which cloud (the same number always gives the same one).
static func make(r: float, sun: Vector3, no: int) -> GasCloud:
	var g := GasCloud.new()
	var box := BoxMesh.new()
	var half := Vector3(r * 1.12, r * FLAT, r * 1.12)
	box.size = half * 2.0
	g.mesh = box
	if _code == null:
		_code = Shader.new()
		_code.code = SHADER
	if _noise == null:
		var f := FastNoiseLite.new()
		f.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		f.frequency = 0.045
		f.fractal_octaves = 4
		f.domain_warp_enabled = true
		f.domain_warp_amplitude = 14.0
		f.domain_warp_frequency = 0.03
		_noise = NoiseTexture3D.new()
		_noise.width = 64
		_noise.height = 64
		_noise.depth = 64
		_noise.seamless = true
		_noise.noise = f
	var rng := RandomNumberGenerator.new()
	rng.seed = no
	var turn := rng.randf_range(-0.05, 0.05)
	var m := ShaderMaterial.new()
	m.shader = _code
	m.render_priority = -1   # (bolts and engines glow through it)
	m.set_shader_parameter("gas", _noise)
	m.set_shader_parameter("half_size", half)
	m.set_shader_parameter("seed", Vector3(rng.randf(), rng.randf(), rng.randf()))
	m.set_shader_parameter("sun", sun.normalized())
	m.set_shader_parameter("dark", Color.from_hsv(0.70 + turn, 0.72, 0.16))
	m.set_shader_parameter("mid", Color.from_hsv(0.74 + turn, 0.58, 0.46))
	m.set_shader_parameter("lit", Color.from_hsv(0.88 + turn, 0.42, 0.92))
	m.set_shader_parameter("cool", Color.from_hsv(0.58 + turn, 0.62, 0.62))
	g.material_override = m
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return g
