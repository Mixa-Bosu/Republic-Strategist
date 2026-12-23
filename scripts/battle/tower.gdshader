shader_type spatial;
// City towers (v0.59, MapLand): dressed by where the point is on the
// building: floors, ribs, dark bands between the storeys, small windows with
// some of the lights on, a glowing line round some of the setbacks.

uniform vec3 wall = vec3(0.13, 0.145, 0.19);
uniform vec3 lit = vec3(1.0, 0.70, 0.36);
uniform vec3 lit2 = vec3(0.55, 0.8, 1.0);
uniform float lights = 0.34;             // the share of windows with a light on
uniform float light_n = 2.4;
uniform float gone = 0.0;               // 0..1: out of the way of the camera (CityView)

varying vec3 v_pos;                      // metres, from the tower's foot
varying float v_side;
varying float v_seed;
varying float v_roof;

void vertex() {
	vec3 s = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	v_pos = VERTEX * s;
	v_seed = fract(sin(dot(MODEL_MATRIX[3].xz, vec2(12.9898, 78.233))) * 43758.5453);
	v_side = UV.x * UV2.x * s.x;
	v_roof = UV.y;
}

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7)) + v_seed * 31.0) * 43758.5453); }

// 1 inside [a, b], softened by how much one pixel covers.
float span(float x, float a, float b, float w) { return clamp((x - a) / w + 0.5, 0.0, 1.0) * clamp((b - x) / w + 0.5, 0.0, 1.0); }

void fragment() {
	if (gone > 0.0) {
		ivec2 q = ivec2(FRAGCOORD.xy) % 4;
		int m[16] = int[](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
		if ((float(m[q.y * 4 + q.x]) + 0.5) / 16.0 < gone) discard;
	}
	float floor_h = 0.95 + 0.4 * v_seed;
	float bay = 0.5 + 0.55 * fract(v_seed * 7.0);
	vec2 g = vec2(v_side / bay + 200.0, v_pos.y / floor_h);
	vec2 w = max(fwidth(g), vec2(0.02));
	vec2 f = fract(g);
	vec2 id = floor(g);
	float win = span(f.x, 0.2, 0.8, w.x) * span(f.y, 0.34, 0.74, w.y);
	// Too far off to tell windows apart: their average.
	win = mix(win, 0.24, clamp(max(w.x, w.y) * 0.9 - 0.35, 0.0, 1.0));
	float storey = v_pos.y / (floor_h * 11.0) + v_seed;
	float band = step(0.9, fract(storey));
	float rib = step(0.86, fract(v_side / (bay * 6.0) + v_seed));
	win *= (1.0 - band) * (1.0 - rib) * (1.0 - v_roof);
	float run = 1.0 + floor(v_seed * 6.0);          // neighbours light up together
	float on = step(1.0 - lights, hash(vec2(floor(id.x / run), id.y))) * step(0.3, hash(vec2(floor(id.y / 4.0), 3.0)));
	on = mix(on, lights * 0.7, clamp(max(w.x, w.y) - 0.6, 0.0, 1.0));
	float grime = 0.85 + 0.3 * hash(floor(vec2(v_side * 0.5, v_pos.y * 0.17)));
	vec3 c = wall * mix(vec3(0.7, 0.72, 0.8), vec3(2.0, 1.8, 1.65), pow(fract(v_seed * 13.0), 2.0)) * grime;
	c *= 1.0 + rib * 0.45 - band * 0.45;
	ALBEDO = mix(c, vec3(0.03, 0.035, 0.045), win);
	ROUGHNESS = mix(0.75, 0.15, win);
	METALLIC = 0.25;
	vec3 lc = mix(lit, lit2, step(0.86, hash(id + 5.0)));
	EMISSION = lc * win * on * light_n * (0.35 + 0.9 * hash(id + 9.0));
	float line = span(fract(storey), 0.9, 0.905 + 0.02 * fwidth(storey), max(fwidth(storey), 0.002));
	EMISSION += mix(lit, lit2, step(0.5, v_seed)) * line * step(0.62, fract(v_seed * 5.0)) * (1.0 - v_roof) * light_n;
}
