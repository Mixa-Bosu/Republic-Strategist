shader_type spatial;
// Living crystal (v0.59, MapLand): clear at the edges, light deep inside,
// growth lines and cracks, brighter toward the tip.

uniform vec3 deep = vec3(0.05, 0.25, 0.45);
uniform vec3 bright = vec3(0.45, 0.85, 1.0);
uniform float glow = 0.6;
uniform float rough = 0.12;
uniform float high = 0.0;                // metres: shards without colours of their own say how tall they are

varying vec3 v_obj;
varying float v_seed;
varying flat vec3 v_face;

void vertex() {
	v_obj = VERTEX;
	v_face = NORMAL;
	v_seed = fract(sin(dot(MODEL_MATRIX[3].xz, vec2(12.9898, 78.233))) * 43758.5453);
}

float hash(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void fragment() {
	// COLOR.r = height up its own shard (0-1), COLOR.g = the shard's own shade.
	float up = COLOR.r;
	float own = COLOR.g;
	if (high > 0.0) {
		up = clamp(v_obj.y / high, 0.0, 1.0);
		own = fract(sin(dot(floor(v_face * 3.0), vec3(12.9, 78.2, 37.7))) * 4375.85);
	}
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	vec3 q = v_obj * vec3(3.0, 0.9, 3.0) + v_seed * 17.0;
	float veins = smoothstep(0.42, 0.75, noise(q) * 0.65 + noise(q * 3.1) * 0.35);
	float crack = smoothstep(0.03, 0.0, abs(noise(q * vec3(0.8, 2.2, 0.8) + 9.0) - 0.5));
	vec3 inside = mix(deep, bright, clamp(up * 0.55 + veins * 0.35 + own * 0.2, 0.0, 1.0));
	ALBEDO = mix(inside * 0.5, vec3(0.8, 0.9, 1.0), crack * 0.35);
	EMISSION = (inside * (0.25 + 0.75 * veins) * (0.35 + up * 0.9) + bright * edge * 0.7 + bright * crack * 0.5) * glow;
	ROUGHNESS = rough + 0.25 * veins;
	SPECULAR = 0.7;
	METALLIC = 0.05;
}
