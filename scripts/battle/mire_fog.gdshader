shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Fog that lies on the ground and rolls (Mimban, MireFog). One quad over the
// whole picture: from the depth it knows how far each pixel is, and walks
// there in a few steps through a bank of fog that is thick at the ground and
// gone above a man's head. Shells that go off light it from inside.

uniform int steps = 14;                           // how many looks it takes along the way (MireFog.finely)
uniform sampler2D depth_texture : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D billows : filter_linear_mipmap, repeat_enable;
uniform vec3 shade = vec3(0.40, 0.41, 0.40);      // the fog itself
uniform vec3 bright = vec3(0.74, 0.73, 0.68);     // ... with the light behind it
uniform vec3 sun_way = vec3(0.7, 0.35, -0.6);     // towards that light
uniform float thick = 0.19;                       // how dense at the ground (per metre)
uniform float tall = 1.5;                         // metres over which it thins out to a third
uniform float smooth_part = 0.22;                 // how much of it is there between the banks
uniform float air = 0.0035;                        // haze over all of it, however high
uniform float near_clear = 3.0;                   // metres in front of the lens without any
uniform vec2 wind = vec2(-0.55, 0.22);
uniform int flashes = 0;                          // how many of these are burning
uniform vec4 flash[6];                            // xyz = where, w = how bright just now
uniform vec3 flash_col[6];

float bank(vec3 p) {
	vec2 q = p.xz - wind * TIME;
	float a = textureLod(billows, q * 0.021 + vec2(0.0, p.y * 0.02), 0.0).r;
	float b = textureLod(billows, q * 0.058 - wind * TIME * 0.03 + vec2(0.31 + p.y * 0.05, 0.77), 0.0).r;
	float n = smoothstep(0.34, 0.74, a * 0.62 + b * 0.38);
	return mix(n * 2.0, 1.0, smooth_part);
}

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
	float depth = textureLod(depth_texture, SCREEN_UV, 0.0).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec3 ndc = vec3(SCREEN_UV, depth) * 2.0 - 1.0;
#else
	vec3 ndc = vec3(SCREEN_UV * 2.0 - 1.0, depth);
#endif
	vec4 at = INV_VIEW_MATRIX * INV_PROJECTION_MATRIX * vec4(ndc, 1.0);
	at.xyz /= at.w;
	vec3 eye = CAMERA_POSITION_WORLD;
	vec3 way = at.xyz - eye;
	float far = min(length(way), 160.0);
	way = normalize(way);
	// Only the part of the way that is low enough to matter.
	float top = tall * 4.0;
	float from = 0.0;
	float to = far;
	if (eye.y > top) {
		from = way.y < -0.001 ? min((top - eye.y) / way.y, far) : far;
	}
	if (way.y > 0.001) {
		to = min(to, (top - eye.y) / way.y);
	}
	to = max(to, from);
	float len = (to - from) / float(steps);
	float jitter = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	float through = 1.0;
	vec3 glow = vec3(0.0);
	float toward = max(dot(way, normalize(sun_way)), 0.0);
	vec3 col = mix(shade, bright, 0.25 + 0.75 * pow(toward, 2.5));
	vec3 sum = vec3(0.0);
	for (int i = 0; i < steps; i++) {
		float t = from + (float(i) + jitter) * len;
		vec3 p = eye + way * t;
		float d = thick * exp(-max(p.y, 0.0) / tall) * bank(p) * smoothstep(near_clear, near_clear + 5.0, t) + air * 0.35;
		float keep = exp(-d * len);
		vec3 lit = col * (0.86 + 0.14 * clamp(p.y / 2.0, 0.0, 1.0));
		for (int k = 0; k < flashes; k++) {
			vec3 o = p - flash[k].xyz;
			lit += flash_col[k] * flash[k].w * exp(-dot(o, o) * 0.012);
		}
		sum += through * (1.0 - keep) * lit;
		through *= keep;
		if (through < 0.02) {
			break;
		}
	}
	// The haze behind and above all that.
	float rest = exp(-air * max(far - near_clear, 0.0));
	vec3 back = col;
	for (int k = 0; k < flashes; k++) {
		vec3 to_it = flash[k].xyz - eye;
		float side = length(to_it - way * max(dot(to_it, way), 0.0));
		back += flash_col[k] * flash[k].w * exp(-side * side * 0.006) * 0.8;
	}
	sum += through * (1.0 - rest) * back;
	through *= rest;
	ALBEDO = sum;
	ALPHA = 1.0 - through;
}
