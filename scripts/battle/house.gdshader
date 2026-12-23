shader_type spatial;
// The houses along a town's streets (v0.118, CityView.House): plaster or stone
// from the world's own photos, windows floor by floor with a light on here and
// there, shutters down at street level, and what the fighting has done to them.
// UV is metres along the wall and up it, UV2 the wall's length and height;
// COLOR.r says what it is (0 wall, 0.25 roof, 0.5 trim, 0.75 plain wall),
// COLOR.g is the house's own number.

uniform sampler2D stone : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stone_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D roof : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float size = 3.0;
uniform vec3 tint = vec3(1.0);
uniform vec3 roof_tint = vec3(1.0);
uniform vec3 trim = vec3(0.3);
uniform vec3 lit = vec3(1.0, 0.7, 0.36);
uniform vec3 lit2 = vec3(0.55, 0.8, 1.0);
uniform float lights = 0.3;
uniform float light_n = 2.0;
uniform float wet = 0.0;
uniform float gone = 0.0;            // 0..1: out of the way of the camera

varying vec3 v_world;
varying vec3 v_n;
varying flat vec2 v_what;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7)) + v_what.y * 57.0) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
// 1 inside [a, b], softened to a pixel.
float span(float x, float a, float b, float w) { return clamp((x - a) / w + 0.5, 0.0, 1.0) * clamp((b - x) / w + 0.5, 0.0, 1.0); }

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_what = COLOR.rg;
}

void fragment() {
	if (gone > 0.0) {
		ivec2 q = ivec2(FRAGCOORD.xy) % 4;
		int m[16] = int[](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
		if ((float(m[q.y * 4 + q.x]) + 0.5) / 16.0 < gone) discard;
	}
	float seed = v_what.y;
	float shade = 0.78 + 0.5 * fract(seed * 7.3);
	vec3 emit = vec3(0.0);
	vec3 n = v_n;
	if (v_what.x > 0.2 && v_what.x < 0.3) {
		// A roof: felt and gravel, seams, stains round what stands on it.
		vec2 p = v_world.xz;
		vec3 c = texture(roof, p / 3.6).rgb * roof_tint * shade;
		float px = max(fwidth(p.x), fwidth(p.y));
		vec2 e = abs(fract(p / vec2(2.4, 6.0)) - 0.5);
		c *= 1.0 - 0.35 * (1.0 - smoothstep(0.0, 0.02 + px * 0.4, 0.5 - e.x));
		c *= 0.72 + 0.5 * noise(p * 0.45 + seed * 9.0);
		ALBEDO = c * 0.8;
		ROUGHNESS = mix(0.95, 0.35, wet);
	} else {
		vec2 uv = UV;
		vec3 along = normalize(cross(vec3(0.0, 1.0, 0.0), v_n) + vec3(1e-4, 0.0, 0.0));
		bool flat_top = abs(v_n.y) > 0.7;
		vec2 tuv = (flat_top ? v_world.xz : vec2(uv.x + seed * 13.0, -uv.y)) / size;
		vec3 c = texture(stone, tuv).rgb;
		vec3 t = texture(stone_n, tuv).rgb * 2.0 - 1.0;
		c = mix(c, vec3(dot(c, vec3(0.333))), 0.35) * tint * shade;
		float rough = 0.88;
		float metal = 0.0;
		if (!flat_top) n = normalize(v_n + along * t.x * 0.7 + vec3(0.0, 1.0, 0.0) * t.y * 0.7);
		if (v_what.x > 0.4 && v_what.x < 0.6) {
			c = mix(c, vec3(dot(c, vec3(0.333))), 0.5) * trim * 2.0;
			rough = 0.6;
			metal = 0.3;
		}
		// Rain and years: runs from the top, a dark foot.
		// (Broad and short: fine long ones made planks of a plaster wall.)
		float runs = noise(vec2(uv.x * 1.1, uv.y * 0.3)) * noise(vec2(uv.x * 2.7, uv.y * 0.8 + 4.0));
		c *= 1.0 - 0.45 * runs * smoothstep(-1.0, 3.5, uv.y);
		c *= 0.86 + 0.26 * noise(uv * 0.55 + 7.0);
		c *= mix(0.62, 1.0, smoothstep(0.0, 1.4, uv.y + noise(uv * 1.3) * 0.7));
		if (v_what.x < 0.1 && !flat_top) {
			float px = max(fwidth(uv.x), 0.004);
			float py = max(fwidth(uv.y), 0.004);
			float floor_h = 2.7 + 0.5 * fract(seed * 3.7);
			float bays = max(1.0, floor(UV2.x / (1.9 + 1.0 * fract(seed * 11.0))));
			float bay = UV2.x / bays;
			vec2 id = vec2(floor(uv.x / bay), floor(uv.y / floor_h));
			vec2 f = vec2(fract(uv.x / bay) * bay, fract(uv.y / floor_h) * floor_h);
			float half_b = bay * 0.5;
			float top_row = step(UV2.y - 0.5, (id.y + 1.0) * floor_h);     // (no room under the roof for one)
			bool street = id.y < 0.5;
			// The opening of this bay, and how it is closed.
			float w = street ? min(half_b - 0.22, 1.15) : 0.42 + 0.26 * fract(seed * 5.1);
			w = min(w, half_b - 0.2);
			float lo = street ? 0.12 : 0.85;
			float hi = street ? 2.25 : 2.1;
			float x = f.x - half_b;
			float h1 = hash(id);
			float h2 = hash(id + 17.0);
			bool there = h1 > (street ? 0.42 : 0.1) && top_row < 0.5;
			float hole = there ? span(x, -w, w, px) * span(f.y, lo, hi, py) : 0.0;
			float frame = there ? span(x, -w - 0.1, w + 0.1, px) * span(f.y, lo - 0.1, hi + 0.12, py) - hole : 0.0;
			// A shadow under the lintel gives it depth.
			float deep = 1.0 - smoothstep(0.0, 0.3, hi - f.y);
			vec3 glass = vec3(0.02, 0.026, 0.034);
			float shut = street ? step(h2, 0.74) : step(0.86, h2);
			vec3 slats = trim * 0.75 * (0.62 + 0.38 * smoothstep(0.15, 0.3, abs(fract(f.y / 0.16) - 0.5)));
			vec3 in_it = mix(glass, slats, shut);
			float bar = max(span(x, -0.03, 0.03, px), street ? 0.0 : span(f.y, 1.5, 1.55, py));
			in_it = mix(in_it, trim * 0.5, bar * (1.0 - shut));
			c = mix(c, trim * 0.9, frame * 0.85);
			c = mix(c, in_it * (1.0 - 0.6 * deep), hole);
			rough = mix(rough, mix(0.12, 0.55, shut), hole);
			n = normalize(mix(n, v_n, hole));
			float on = step(1.0 - lights, hash(vec2(floor(id.x / 2.0), id.y) + 31.0)) * step(0.25, h1) * (1.0 - shut);
			vec3 lc = mix(lit, lit2, step(0.8, h2));
			// (Brighter towards the ceiling, someone's things on the sill.)
			float room = 0.45 + 0.65 * smoothstep(lo, hi, f.y) - 0.3 * step(f.y, lo + 0.35 * hash(vec2(floor(f.x * 4.0), id.y)));
			emit = lc * hole * on * (1.0 - bar) * room * light_n * (0.5 + 0.8 * h2);
			// Burnt out: black, and the soot above it.
			float burnt = there && !street ? step(0.93, hash(id + 71.0)) : 0.0;
			float above = 0.0;
			vec2 under = vec2(id.x, id.y - 1.0);
			if (id.y > 1.5 && hash(under) > 0.1) above = step(0.93, hash(under + 71.0));
			float up_from = burnt > 0.5 ? f.y - hi : f.y + floor_h - hi;
			float soot = max(burnt, above) * smoothstep(0.5 + up_from * 0.22, 0.0, abs(x) - w * 0.7) * smoothstep(3.4, 0.0, up_from) * step(0.0, up_from) * (0.6 + 0.6 * noise(uv * 3.0));
			c = mix(c, vec3(0.012), clamp(max(soot, burnt * hole), 0.0, 0.95));
			emit *= 1.0 - burnt;
			// Bolts have hit it, low down.
			vec2 g = floor(uv * 1.1);
			float pock = step(0.86, hash(g + 5.0)) * smoothstep(0.2, 0.06, length(fract(uv * 1.1) - 0.3 - 0.4 * vec2(hash(g), hash(g + 2.0)))) * step(uv.y, 4.5);
			c *= 1.0 - 0.65 * pock * (1.0 - hole);
		}
		ALBEDO = min(c * 1.15, vec3(0.8));
		ROUGHNESS = mix(rough, rough * 0.45, wet);
		METALLIC = metal;
	}
	SPECULAR = 0.35;
	EMISSION = emit;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
}
