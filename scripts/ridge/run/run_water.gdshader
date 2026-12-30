shader_type spatial;
render_mode blend_mix, depth_draw_never, shadows_disabled;
// Black water standing in the old mine (RunPool). Red of the vertex colour =
// how deep it is there (metres). Rings run over it from whatever moves in it,
// each from its own place: they bend what little it mirrors, so one sees them
// without a lamp too.

const int MOST = 24;

uniform vec4 rings[MOST];               // where from (x, z), how far out it is, how strong it still is
uniform vec4 stands[6];                 // legs that stand in it (x, z), how strong the water works round them
uniform vec3 deep : source_color = vec3(0.030, 0.032, 0.030);
uniform vec3 thin : source_color = vec3(0.115, 0.098, 0.076);
uniform vec3 eyes : source_color = vec3(0.30, 0.38, 0.50);
uniform float dark = 1.0;

varying vec3 wp;

float hash2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i), hash2(i + vec2(1.0, 0.0)), f.x), mix(hash2(i + vec2(0.0, 1.0)), hash2(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wp.xz;
	float d = COLOR.r;
	vec2 n = vec2(noise2(p * 1.6 + TIME * 0.10) - 0.5, noise2(p * 1.6 + 9.0 - TIME * 0.09) - 0.5) * 0.030;
	n += vec2(noise2(p * 7.0 - TIME * 0.21) - 0.5, noise2(p * 7.0 + 5.0 + TIME * 0.19) - 0.5) * 0.012;
	float lift = 0.0;
	for (int i = 0; i < MOST; i++) {
		if (rings[i].w <= 0.001) {
			continue;
		}
		vec2 to = p - rings[i].xy;
		float r = max(length(to), 0.02);
		float off = r - rings[i].z;
		// three crests, the first one the highest
		float wave = sin(off * 34.0) * exp(-off * off * 30.0) * smoothstep(0.0, 0.10, r);
		n += to / r * wave * rings[i].w;
		lift += abs(wave) * rings[i].w;
	}
	float foam = 0.0;
	for (int i = 0; i < 6; i++) {
		if (stands[i].z <= 0.0) {
			continue;
		}
		vec2 to = p - stands[i].xy;
		float r = max(length(to), 0.02);
		n += to / r * sin(r * 60.0 - TIME * 7.0) * exp(-r * 9.0) * 0.20 * stands[i].z;
		foam = max(foam, smoothstep(0.17, 0.09, r) * stands[i].z);
	}
	vec3 up = normalize(vec3(n.x, 1.0, n.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(up, 0.0)).xyz);
	float low = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.6);
	float murk = smoothstep(0.02, 0.34, d);
	// scum and dust off the roof, in threads that the rings pull about
	vec2 q = p + n * 1.6;
	float scum = smoothstep(0.52, 0.86, noise2(q * 1.1 + 3.0) * 0.55 + noise2(q * 4.2) * 0.3 + noise2(q * 15.0) * 0.15 + (1.0 - murk) * 0.10);
	ALBEDO = mix(mix(thin, deep, murk), thin * 0.9, max(scum * 0.55, foam * 0.5));
	ROUGHNESS = mix(0.10, 0.42, scum);
	METALLIC = 0.0;
	SPECULAR = mix(0.62, 0.3, scum);
	// The rock in it: a little of what one makes out of the walls, broken by the rings.
	float wall = noise2(vec2(p.x * 0.7 + n.x * 9.0, p.y * 0.7 + n.y * 9.0) + VIEW.xz * 1.5);
	EMISSION = eyes * dark * (0.018 + low * 0.10 * (0.45 + 0.9 * wall) + lift * 0.55 * (0.25 + low));
	ALPHA = smoothstep(0.0, 0.05, d) * mix(0.55, mix(0.90, 0.985, low), murk);
}

// The usual shine, but it levels off: a lantern is a long streak on it and no
// white blob.
void light() {
	float to = max(dot(NORMAL, LIGHT), 0.0);
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * to / PI;
	float h = max(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0);
	float r = max(ROUGHNESS * ROUGHNESS, 0.012);
	r *= r;
	float peak = h * h * (r - 1.0) + 1.0;
	float shine = r / (PI * peak * peak) * 0.25 * SPECULAR_AMOUNT * SPECULAR_AMOUNT * 0.16;
	SPECULAR_LIGHT += LIGHT_COLOR * ATTENUATION * shine / (1.0 + shine / 1.6);
}
