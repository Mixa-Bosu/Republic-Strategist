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
const float SPOT = 0.1095;                        // one over the metres a flash's glow reaches
const float NEAR_STEP = 3.0;                      // the smaller, the shorter the first steps

// How much of it hangs at p between the banks, over a stretch of `reach` metres:
// the longer that is, the softer the picture it is read from.
float bank(vec3 p, float reach) {
	vec2 q = p.xz - wind * TIME;
	float a = textureLod(billows, q * 0.021 + vec2(0.0, p.y * 0.02), clamp(log2(reach * 2.7), 0.0, 4.0)).r;
	float b = textureLod(billows, q * 0.058 - wind * TIME * 0.03 + vec2(0.31 + p.y * 0.05, 0.77), clamp(log2(reach * 7.4), 0.0, 5.0)).r;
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
	// Short steps in front of the lens, long ones far off, where the fog has
	// closed anyway. What changes fast along the way (the height, the glow of a
	// shell) is added up over the whole step, not looked up at one point of it:
	// so there are no bands, and nothing has to be hidden with grain.
	float grow = NEAR_STEP + from * 2.0;
	float ratio = log(1.0 + (to - from) / grow) / float(steps);
	float through = 1.0;
	float toward = max(dot(way, normalize(sun_way)), 0.0);
	vec3 col = mix(shade, bright, 0.25 + 0.75 * pow(toward, 2.5));
	vec3 sum = vec3(0.0);
	float spot_at[6];             // along the way: where it passes each flash,
	float spot_n[6];              // ... how bright that is there,
	float spot_in[6];             // ... and how much of its glow lies before this step
	for (int k = 0; k < flashes; k++) {
		vec3 o = flash[k].xyz - eye;
		spot_at[k] = dot(o, way);
		spot_n[k] = flash[k].w * exp((spot_at[k] * spot_at[k] - dot(o, o)) * SPOT * SPOT);
		spot_in[k] = tanh(1.2 * SPOT * (from - spot_at[k]));
	}
	float t0 = from;
	float y0 = max(eye.y + way.y * from, 0.0);
	float e0 = exp(-y0 / tall);
	for (int i = 0; i < steps; i++) {
		float t1 = from + (exp(ratio * float(i + 1)) - 1.0) * grow;
		float len = max(t1 - t0, 0.0001);
		float t = (t0 + t1) * 0.5;
		vec3 p = eye + way * t;
		float y1 = max(eye.y + way.y * t1, 0.0);
		float e1 = exp(-y1 / tall);
		float low = abs(y1 - y0) > 0.02 ? tall * (e0 - e1) / (y1 - y0) : e0;
		float d = thick * low * bank(p, len) * smoothstep(near_clear, near_clear + 5.0, t) + air * 0.35;
		float keep = exp(-d * len);
		vec3 lit = col * (0.86 + 0.14 * clamp(p.y / 2.0, 0.0, 1.0));
		for (int k = 0; k < flashes; k++) {
			float upto = tanh(1.2 * SPOT * (t1 - spot_at[k]));
			lit += flash_col[k] * spot_n[k] * (upto - spot_in[k]) * 0.8862 / (SPOT * len);
			spot_in[k] = upto;
		}
		sum += through * (1.0 - keep) * lit;
		through *= keep;
		if (through < 0.02) {
			break;
		}
		t0 = t1;
		y0 = y1;
		e0 = e1;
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
