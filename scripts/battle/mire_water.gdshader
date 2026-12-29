shader_type spatial;
render_mode blend_mix, depth_draw_never, shadows_disabled;
// Brown water in the low places of a muddy field (TrenchView): puddles, shell
// holes, the bottom of a trench. Red of the vertex colour = how deep it is
// there (metres), so its edge is the mud's own.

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
	float wave = sin((r - age * 0.42) * 46.0) * exp(-pow((r - age * 0.42) * 13.0, 2.0)) * (1.0 - age);
	return to / max(r, 0.001) * wave;
}

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = v_world.xz;
	float d = COLOR.r + (noise2(p * 1.4) - 0.5) * 0.05 + (noise2(p * 5.0) - 0.5) * 0.03 + (noise2(p * 17.0) - 0.5) * 0.012 - 0.012;
	float a = smoothstep(0.0, 0.035, d);
	float murk = smoothstep(0.01, 0.12, d);
	vec2 slow = vec2(noise2(p * 2.1 + TIME * 0.12) - 0.5, noise2(p * 2.1 + 9.0 - TIME * 0.1) - 0.5) * 0.035;
	vec2 n = slow + (rings(p * 2.3, TIME) + rings(p * 3.7 + 4.0, TIME * 1.2)) * 0.22 * rain;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(n.x, 1.0, n.y)), 0.0)).xyz);
	// Straight from above you look into it, brown and dull; from low down it is
	// all sky, and never the same grey all over.
	float low = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
	float cloud = noise2(p * 0.33 + TIME * 0.015) * 0.6 + noise2(p * 0.95 - TIME * 0.02) * 0.4;
	float scum = smoothstep(0.35, 0.85, noise2(p * 1.3 + 3.0) * 0.6 + noise2(p * 4.0) * 0.25 + noise2(p * 13.0) * 0.15);
	ALBEDO = mix(mix(thin, deep, murk) * mix(0.75, 0.5, low), thin * 0.62, scum * 0.4 * (1.0 - low));
	ROUGHNESS = mix(0.09, 0.3, scum * 0.6);
	METALLIC = 0.0;
	SPECULAR = mix(0.24, 0.5, low) * mix(0.55, 1.35, cloud);
	ALPHA = a * mix(0.55, 0.96, murk);
}
