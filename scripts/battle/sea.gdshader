shader_type spatial;
// The seas of Kamino round the platform (v0.59, MapLand).

uniform vec3 deep = vec3(0.02, 0.05, 0.075);
uniform vec3 foam = vec3(0.6, 0.68, 0.72);

varying vec3 v_world;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float swell(vec2 p) {
	float t = TIME;
	float h = 0.0;
	h += (1.0 - abs(noise(p * 0.05 + vec2(t * 0.09, t * 0.03)) * 2.0 - 1.0)) * 1.9;
	h += (1.0 - abs(noise(p * 0.13 + vec2(-t * 0.13, t * 0.16)) * 2.0 - 1.0)) * 0.7;
	h += noise(p * 0.55 + vec2(t * 0.5, -t * 0.3)) * 0.2;
	h += noise(p * 1.7 + vec2(-t * 0.8, t * 0.6)) * 0.06;
	return h;
}

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += swell(v_world.xz) - 1.2;
}

void fragment() {
	vec2 p = v_world.xz;
	float e = 0.35;
	float h = swell(p);
	vec3 n = normalize(vec3(h - swell(p + vec2(e, 0.0)), e, h - swell(p + vec2(0.0, e))));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float cap = smoothstep(2.15, 2.6, h + noise(p * 2.3 + TIME * 0.4) * 0.35);
	ALBEDO = mix(deep, foam, cap * 0.7);
	ROUGHNESS = mix(0.12, 0.8, cap);
	SPECULAR = 0.6;
}
