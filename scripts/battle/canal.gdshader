shader_type spatial;
// The water of a town's canal (v0.118, CityView): it slides along between its
// walls, a skin of light on it and scum by the stones. `heat` makes it lava.

uniform vec3 deep = vec3(0.012, 0.04, 0.05);
uniform vec3 shallow = vec3(0.05, 0.12, 0.13);
uniform vec3 foam = vec3(0.5, 0.56, 0.56);
uniform float heat = 0.0;
uniform float pace = 0.5;
uniform float mid = 0.0;            // x of its middle
uniform float half_w = 4.2;

varying vec3 v_world;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float swell(vec2 p) {
	float t = TIME * pace;
	float h = noise(p * vec2(0.9, 0.42) + vec2(t * 0.15, t * 0.8)) * 0.5;
	h += noise(p * vec2(2.3, 1.2) + vec2(-t * 0.4, t * 1.3)) * 0.28;
	h += noise(p * vec2(5.5, 3.1) + vec2(t * 0.6, t * 2.1)) * 0.1;
	return h;
}

void vertex() { v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	vec2 p = v_world.xz;
	float e = 0.12;
	float h = swell(p);
	vec3 n = normalize(vec3(h - swell(p + vec2(e, 0.0)), e * 1.6, h - swell(p + vec2(0.0, e))));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float edge = smoothstep(1.1, 0.0, half_w - abs(p.x - mid));
	float scum = smoothstep(0.62, 0.86, noise(p * 1.4 + vec2(0.0, TIME * pace * 0.7)) * 0.7 + noise(p * 5.0 + vec2(0.0, TIME * pace)) * 0.3 + edge * 0.35);
	ALBEDO = mix(mix(deep, shallow, h), foam, scum * 0.42 * (1.0 - heat));
	ROUGHNESS = mix(0.07, 0.7, max(scum, heat));
	SPECULAR = 0.6 * (1.0 - 0.8 * heat);
	if (heat > 0.0) {
		float crust = smoothstep(0.36, 0.62, noise(p * 0.8 + vec2(0.0, TIME * pace * 0.35)) * 0.6 + noise(p * 2.6 + vec2(3.0, TIME * pace * 0.5)) * 0.4);
		// Yellow only where it wells up, orange for the most part.
		float well = smoothstep(0.42, 0.16, noise(p * 1.7 + vec2(7.0, TIME * pace * 0.45)) * 0.7 + noise(p * 6.0) * 0.3);
		vec3 hot = mix(mix(vec3(1.0, 0.3, 0.02), vec3(1.0, 0.52, 0.08), well), vec3(1.0, 0.13, 0.015), crust);
		ALBEDO = mix(ALBEDO, vec3(0.03, 0.02, 0.018), heat);
		EMISSION = hot * mix(mix(0.95, 1.8, well), 0.1, crust) * heat;
	}
}
