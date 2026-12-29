shader_type spatial;
render_mode blend_mix, depth_draw_never, shadows_disabled;
// Brown water in the low places of a muddy field (TrenchView): puddles, shell
// holes, the bottom of a trench. Red of the vertex colour = how deep it is
// there (metres), so its edge is the mud's own. Green = how steep the ground
// goes down under it: that edge wanders in and out by a hand's breadth,
// whatever the slope.

uniform vec3 deep : source_color = vec3(0.100, 0.084, 0.062);
uniform vec3 thin : source_color = vec3(0.225, 0.188, 0.142);
uniform float rain = 1.0;               // rings of the drizzle on it
varying vec3 v_world;

float hash2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i), hash2(i + vec2(1.0, 0.0)), f.x), mix(hash2(i + vec2(0.0, 1.0)), hash2(i + vec2(1.0, 1.0)), f.x), f.y);
}
// One ring in every square of the grid, over and over at its own time.
vec2 rings(vec2 p, float t) {
	vec2 id = floor(p);
	vec2 mid = id + 0.3 + 0.4 * vec2(hash2(id + 1.7), hash2(id + 8.3));
	float beat = t * 0.9 + hash2(id) * 7.0;
	float age = fract(beat);
	mid += 0.25 * (vec2(hash2(id + floor(beat)), hash2(id - floor(beat))) - 0.5);
	vec2 to = p - mid;
	float r = length(to);
	float off = r - age * 0.42;
	float wave = sin(off * 46.0) * exp(-off * off * 169.0) * (1.0 - age);
	return to / max(r, 0.001) * wave;
}

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = v_world.xz;
	float ragged = noise2(p * 1.5) * 0.5 + noise2(p * 4.3) * 0.32 + noise2(p * 13.0) * 0.18;
	float d = COLOR.r - 0.012 + (0.5 - ragged) * 0.07 - ragged * 0.42 * COLOR.g;
	float a = smoothstep(0.0, 0.045 + 0.05 * COLOR.g, d);
	float murk = smoothstep(0.015, 0.26, d);
	vec2 slow = vec2(noise2(p * 2.1 + TIME * 0.12) - 0.5, noise2(p * 2.1 + 9.0 - TIME * 0.1) - 0.5) * 0.035;
	vec2 n = slow + (rings(p * 2.3, TIME) + rings(p * 3.7 + 4.0, TIME * 1.2)) * 0.22 * rain;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(n.x, 1.0, n.y)), 0.0)).xyz);
	// Straight from above you look into it, brown and dull; from low down it is
	// all sky, and never the same grey all over.
	float low = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
	float cloud = noise2(p * 0.33 + TIME * 0.015) * 0.6 + noise2(p * 0.95 - TIME * 0.02) * 0.4;
	// What floats on it gathers along the shore, in threads.
	float grain = noise2(p * 4.0) * 0.6 + noise2(p * 13.0) * 0.4;
	float shore = 1.0 - smoothstep(0.02, 0.16, d);
	float scum = smoothstep(0.35, 0.85, noise2(p * 1.3 + 3.0) * 0.6 + grain * 0.4 + shore * 0.22);
	float open = 1.0 - 0.75 * scum;
	// The sky in it, brighter where the clouds are thin.
	float sky = smoothstep(0.38, 0.68, noise2(vec2(p.x * 0.42 + p.y * 0.2, p.y * 0.95 - p.x * 0.3) + TIME * 0.02) * 0.7 + cloud * 0.3);
	ALBEDO = mix(mix(thin, deep, murk) * mix(0.66, 0.5, low), thin * 0.62, scum * 0.5 * (1.0 - low));
	ROUGHNESS = mix(0.19, 0.36, scum * 0.7);
	METALLIC = 0.0;
	SPECULAR = mix(mix(0.30, 0.46, sky) * open, 0.5 * mix(0.55, 1.35, cloud), low);
	ALPHA = a * mix(0.4, 0.96, murk);
}

// The usual shine (GGX), but it levels off: sun and moon are a pale sheen on
// it and no white blob.
void light() {
	float to = max(dot(NORMAL, LIGHT), 0.0);
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * to / PI;
	float h = max(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0);
	float r = ROUGHNESS * ROUGHNESS * ROUGHNESS * ROUGHNESS;
	float peak = h * h * (r - 1.0) + 1.0;
	float shine = r / (PI * peak * peak) * 0.25 * to * SPECULAR_AMOUNT * SPECULAR_AMOUNT * 0.16;
	SPECULAR_LIGHT += LIGHT_COLOR * ATTENUATION * shine / (1.0 + shine / 0.06);
}
