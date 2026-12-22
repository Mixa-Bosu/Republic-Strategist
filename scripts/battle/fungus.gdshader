shader_type spatial;
render_mode cull_disabled;
// The giant plants of Felucia and Umbara (v0.59, MapLand). COLOR: the
// part's own colour, a = how much light comes through it.

uniform float glow = 0.35;
uniform vec3 spots = vec3(1.0, 0.9, 0.8);
uniform float spot_n = 0.5;

varying vec3 v_obj;

void vertex() { v_obj = VERTEX; }

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float cells(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float d = 1.0;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 g = vec2(float(x), float(y));
		vec2 o = vec2(hash(i + g), hash(i + g + 31.7));
		d = min(d, length(g + o - f) / (0.5 + 0.7 * hash(i + g + 7.1)));
	}
	return d;
}

void fragment() {
	vec3 col = COLOR.rgb;
	float thin = COLOR.a;
	float a = atan(v_obj.x, v_obj.z);
	float r = length(v_obj.xz);
	float veins = 0.5 + 0.5 * sin(a * 42.0 + sin(r * 5.0 + v_obj.y * 2.0) * 0.8);
	float grime = 0.75 + 0.5 * hash(floor(vec2(a * 30.0, v_obj.y * 6.0 + r * 5.0)));
	float s = smoothstep(0.36, 0.28, cells(vec2(a * 2.6 * max(r, 0.4), r * 2.2))) * spot_n * thin * step(0.0, NORMAL.y);
	col = mix(col, spots, s);
	ALBEDO = col * mix(0.82, 1.08, veins) * mix(1.0, grime, 0.18);
	float edge = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.0);
	EMISSION = col * thin * glow * (0.35 + 0.9 * edge + 0.4 * veins);
	ROUGHNESS = 0.55;
	SPECULAR = 0.4;
}
