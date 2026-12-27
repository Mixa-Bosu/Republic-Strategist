shader_type spatial;
render_mode cull_disabled;
// The giant plants of Felucia and Umbara (v0.59, MapLand). COLOR: the
// part's own colour, a = how much light comes through it.

uniform float glow = 0.35;
uniform vec3 spots = vec3(1.0, 0.9, 0.8);
uniform float spot_n = 0.5;
uniform float moss = 0.85;                // how far its foot has gone green

varying vec3 v_obj;

void vertex() { v_obj = VERTEX; }

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec2 q = i.xy + i.z * vec2(37.0, 17.0);
	vec2 r = q + vec2(37.0, 17.0);
	return mix(mix(mix(hash(q), hash(q + vec2(1.0, 0.0)), f.x), mix(hash(q + vec2(0.0, 1.0)), hash(q + vec2(1.0, 1.0)), f.x), f.y),
		mix(mix(hash(r), hash(r + vec2(1.0, 0.0)), f.x), mix(hash(r + vec2(0.0, 1.0)), hash(r + vec2(1.0, 1.0)), f.x), f.y), f.z);
}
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
	// Skin, not paint: blotches, ribs that come and go, and its foot gone to moss.
	float blotch = noise(v_obj * 7.0) * 0.6 + noise(v_obj * 19.0) * 0.4;
	float fine = noise(v_obj * 60.0);
	float veins = 0.5 + 0.5 * sin(a * 21.0 + sin(r * 5.0 + v_obj.y * 6.0) * 1.1 + blotch * 3.0);
	veins = mix(0.5, veins, smoothstep(0.25, 0.7, blotch));
	float s = smoothstep(0.36, 0.28, cells(vec2(a * 2.6 * max(r, 0.4), r * 2.2))) * spot_n * thin * step(0.0, NORMAL.y);
	col = mix(col, col * col * 1.15, 0.55);
	col = mix(col, spots, s * 0.8);
	col *= mix(0.62, 1.12, smoothstep(0.2, 0.75, blotch)) * mix(0.88, 1.06, veins) * mix(0.9, 1.08, fine);
	float foot = smoothstep(0.34, 0.02, v_obj.y + (blotch - 0.5) * 0.3) * moss;
	col = mix(col, vec3(0.16, 0.17, 0.09) * (0.6 + fine * 0.8), foot);
	thin *= 1.0 - foot;
	ALBEDO = col;
	float edge = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.0);
	EMISSION = col * thin * glow * (0.3 + 0.9 * edge + 0.3 * veins);
	ROUGHNESS = mix(0.38, 0.75, blotch);
	SPECULAR = 0.4;
}
