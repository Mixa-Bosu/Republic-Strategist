shader_type spatial;
render_mode blend_add, unshaded, cull_front, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// The light of the droid gunship's lamp in the mist. It goes through the cone
// a step at a time: shafts that run along the beam, mist that drifts through
// it, and the ground cuts it off. The lamp looks along its -z.
uniform vec3 col = vec3(1.0, 0.10, 0.05);
uniform float k = 1.0;
uniform float half_wide = 0.13;     // the tangent of half its angle
uniform float from_ = 0.30;         // metres: the glass
uniform float reach = 40.0;
uniform float air = 0.020;          // how much of it the mist on the way to you swallows, a metre
uniform float ground = 0.0;         // how high the ground lies where it falls
uniform float close = 0.0;          // 1: it has found somebody
uniform sampler2D billows : repeat_enable, filter_linear_mipmap;
uniform sampler2D deep : hint_depth_texture, repeat_disable, filter_nearest;

varying vec3 there;

void vertex() {
	there = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float wild(vec2 p) {
	return fract(52.9829189 * fract(dot(p, vec2(0.06711056, 0.00583715))));
}

void fragment() {
	vec3 eye = CAMERA_POSITION_WORLD;
	vec3 way = normalize(there - eye);
	// how far one sees there
	float d = textureLod(deep, SCREEN_UV, 0.0).r;
	vec4 p = INV_PROJECTION_MATRIX * vec4(vec3(SCREEN_UV, d) * 2.0 - 1.0, 1.0);
	float far = length(p.xyz / p.w);
	// the lamp's own space, its point a little behind the glass
	mat3 turn = transpose(mat3(MODEL_MATRIX));
	float back = from_ / half_wide * 0.8;
	vec3 o = turn * (eye - MODEL_MATRIX[3].xyz) + vec3(0.0, 0.0, -back);
	vec3 r = turn * way;
	float t2 = half_wide * half_wide;
	float a = dot(r.xy, r.xy) - t2 * r.z * r.z;
	float b = dot(o.xy, r.xy) - t2 * o.z * r.z;
	float c = dot(o.xy, o.xy) - t2 * o.z * o.z;
	float q = b * b - a * c;
	float t0 = 0.0;
	float t1 = far;
	if (abs(a) < 1e-6) {
		a = 1e-6;
	}
	if (a > 0.0) {
		if (q <= 0.0) {
			discard;
		}
		q = sqrt(q);
		t0 = max(t0, (-b - q) / a);
		t1 = min(t1, (-b + q) / a);
	} else {
		// (along the beam: it goes in or out once on this side of the lamp)
		q = sqrt(max(q, 0.0));
		float u0 = (-b + q) / a;
		float u1 = (-b - q) / a;
		if (r.z < 0.0) {
			t0 = max(t0, max(u0, u1));
		} else {
			t1 = min(t1, min(u0, u1));
		}
	}
	// between the glass and as far as it goes
	float s0 = (-back - o.z) / r.z;
	float s1 = (-back - reach - o.z) / r.z;
	t0 = max(t0, min(s0, s1));
	t1 = min(t1, max(s0, s1));
	if (t1 <= t0) {
		discard;
	}
	const int STEPS = 18;
	float dt = (t1 - t0) / float(STEPS);
	float t = t0 + dt * wild(FRAGCOORD.xy);
	float sum = 0.0;
	float hot = 0.0;
	for (int i = 0; i < STEPS; i++) {
		vec3 l = o + r * t;
		float s = -l.z;
		vec2 disc = l.xy / (s * half_wide);
		float rr = dot(disc, disc);
		if (rr < 1.0 && s > 0.0) {
			vec3 w = eye + way * t;
			float soft = (1.0 - rr) * (1.0 - rr);
			// what is on the glass and before it throws its shafts all the way down
			float shaft = textureLod(billows, disc * 0.13 + vec2(TIME * 0.011, 0.37), 0.0).r;
			float fine = textureLod(billows, disc * 0.42 + vec2(0.61, -TIME * 0.017), 0.0).r;
			shaft = smoothstep(0.30, 0.78, shaft * 0.62 + fine * 0.38);
			// the mist that drifts through it, thicker near the ground
			float m = textureLod(billows, w.xz * 0.055 + vec2(TIME * 0.018, w.y * 0.05), 0.0).r;
			m *= textureLod(billows, vec2(w.x + w.z, w.y * 1.6) * 0.085 + vec2(-TIME * 0.025, TIME * 0.012), 0.0).r;
			float mist = 0.22 + 2.9 * m + 0.75 * exp(-max(w.y - ground, 0.0) * 0.55);
			float gone = s - back;
			float dies = 1.0 / (1.0 + 0.045 * gone + 0.0010 * gone * gone) * (1.0 - smoothstep(reach * 0.80, reach, gone));
			float here = soft * (0.35 + 1.5 * shaft) * mist * dies * exp(-air * t);
			sum += here;
			hot += here * exp(-rr * 9.0) * (0.25 + close * 0.5) / (1.0 + gone * 0.10);
		}
		t += dt;
	}
	sum *= dt * 0.21 * k;
	hot *= dt * 0.21 * k;
	// (never more than a screen can take, and never a hard edge to it)
	vec3 light = col * sum + vec3(1.0, 0.45, 0.30) * hot;
	ALBEDO = light / (1.0 + 0.55 * max(light.r, max(light.g, light.b)));
}
