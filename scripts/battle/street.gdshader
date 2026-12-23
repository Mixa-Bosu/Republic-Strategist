shader_type spatial;
render_mode cull_disabled;
// The streets of a town (v0.118, CityView): asphalt with worn paint, paving
// slabs beside it, the square, and the deck of the bridge. By the world's own
// metres, so that no piece needs a layout. The country blows in over it, and
// it takes burns like the ground does (GroundScars).

uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_rh : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dust : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float size = 5.0;
uniform vec3 tint = vec3(1.0);
uniform float desat = 0.3;
uniform float dust_size = 7.0;
uniform vec3 dust_tint = vec3(1.0);
uniform float dust_desat = 0.0;
uniform float drift = 0.35;          // how much of it has blown in
uniform int kind = 0;                // 0 a road, 1 slabs
uniform vec4 rect = vec4(0.0);       // its middle and half its size (x, z)
uniform bool along_x = true;
uniform vec4 cross_at = vec4(1e5, 1e5, 0.0, 0.0);   // where another one crosses it
uniform vec3 paint = vec3(0.55, 0.55, 0.52);
uniform vec4 ring = vec4(1e5, 1e5, 0.0, 0.0);       // the square's middle, and the two rings laid in it
uniform vec3 inlay = vec3(0.25, 0.3, 0.36);
uniform float albedo_scale = 0.62;
uniform float wet = 0.0;
uniform sampler2D scars : filter_linear, repeat_disable, hint_default_black;
uniform float scars_wide = 0.0;

varying vec3 v_world;
varying vec3 v_n;

float hash2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i), hash2(i + vec2(1.0, 0.0)), f.x), mix(hash2(i + vec2(0.0, 1.0)), hash2(i + vec2(1.0, 1.0)), f.x), f.y);
}
float line(float d, float w, float px) { return 1.0 - smoothstep(w * 0.5 - px * 0.5, w * 0.5 + px, abs(d)); }
vec3 grade(vec3 c, vec3 t, float d) { return mix(c, vec3(dot(c, vec3(0.2126, 0.7152, 0.0722))), d) * t; }

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 p = v_world.xz;
	float px = max(fwidth(p.x), fwidth(p.y));
	vec3 alb = grade(texture(tex, p / size).rgb, tint, desat);
	vec3 nm = texture(tex_n, p / size).rgb * 2.0 - 1.0;
	vec2 rh = texture(tex_rh, p / size).rg;
	float rough = rh.r;
	float hollow = 1.0 - rh.g;
	alb *= 0.86 + 0.28 * noise2(p * 0.31);
	float side = 1.0;                 // 0 at a road's edge
	if (kind == 0) {
		float d = along_x ? p.y - rect.y : p.x - rect.x;
		float s = along_x ? p.x - rect.x : p.y - rect.y;
		float half_w = along_x ? rect.w : rect.z;
		side = clamp((half_w - abs(d)) / 0.9, 0.0, 1.0);
		vec2 q = abs(p - cross_at.xy) - cross_at.zw;
		float off = max(q.x, q.y);        // metres out from the crossing
		float worn = smoothstep(0.24, 0.6, noise2(p * 2.1) * 0.6 + noise2(p * 8.0) * 0.4);
		float mark = line(d, 0.13, px) * step(0.45, fract(s / 3.4)) * step(2.3, off);
		mark = max(mark, line(abs(d) - half_w + 0.32, 0.1, px) * step(0.1, off));
		// A crossing for those on foot, each side of where they meet.
		mark = max(mark, step(0.5, fract(d / 0.85)) * step(0.5, off) * step(off, 1.9) * step(abs(d), half_w - 0.4));
		// Where everything has driven for years.
		alb *= 1.0 - 0.16 * exp(-pow((abs(d) - 1.2) / 0.42, 2.0));
		alb = mix(alb, paint, mark * worn * 0.6);
	} else {
		float cell = 1.7;
		vec2 g = p / cell;
		g.x += mod(floor(g.y), 2.0) * 0.5;
		vec2 id = floor(g);
		vec2 e = (0.5 - abs(fract(g) - 0.5)) * cell;
		float seam = line(min(e.x, e.y), 0.05, px);
		alb *= 0.86 + 0.22 * hash2(id);
		alb *= 1.0 - 0.5 * seam;
		rough = mix(rough, 0.95, seam);
		hollow = max(hollow, seam);
		float r = length(p - ring.xy);
		float lay = max(line(r - ring.z, 0.34, px), line(r - ring.w, 0.16, px));
		lay = max(lay, step(ring.z, r) * step(r, ring.w) * line(fract(atan(p.y - ring.y, p.x - ring.x) * 16.0 / 6.2831853) - 0.5, 0.10, 0.02));
		alb = mix(alb, inlay, lay * 0.75);
	}
	// What the wind brings: deep along the edges and in the cracks.
	float n = noise2(p * 0.42 + 3.0) * 0.6 + noise2(p * 1.9) * 0.28 + noise2(p * 6.3) * 0.12;
	float sand = smoothstep(0.62, 0.95, n + drift * 0.75 + (1.0 - side) * 0.32 * step(0.01, drift) + (hollow - 0.5) * 0.35 - 0.12);
	alb = mix(alb, grade(texture(dust, p / dust_size).rgb, dust_tint, dust_desat), sand * 0.9 * step(0.001, drift));
	rough = mix(rough, 0.95, sand);
	alb *= albedo_scale;
	if (scars_wide > 0.0) {
		vec2 suv = p / scars_wide + 0.5;
		if (all(greaterThan(suv, vec2(0.0))) && all(lessThan(suv, vec2(1.0)))) {
			vec4 sc = texture(scars, suv);
			float one = 1.0 / 1024.0;
			float hx = texture(scars, suv + vec2(one, 0.0)).g - texture(scars, suv - vec2(one, 0.0)).g;
			float hz = texture(scars, suv + vec2(0.0, one)).g - texture(scars, suv - vec2(0.0, one)).g;
			float grit = 0.65 + 0.7 * noise2(p * 9.0);
			alb *= 1.0 - 0.36 * clamp((0.5 - sc.g) * 2.0, 0.0, 1.0);
			float burn = clamp(sc.r * (0.75 + 0.5 * grit), 0.0, 1.0);
			alb = mix(alb, vec3(0.018, 0.016, 0.015), burn * 0.8);
			rough = mix(rough, 1.0, burn);
			nm.xy += vec2(-hx, hz) * 2.0;
		}
	}
	// (The side of a kerb.)
	float up = step(0.6, abs(v_n.y));
	alb *= mix(0.62, 1.0, up);
	ALBEDO = alb * (1.0 - 0.3 * wet);
	ROUGHNESS = mix(rough, rough * 0.3, wet);
	SPECULAR = 0.35;
	vec3 w = mix(v_n, normalize(vec3(nm.x * 0.9, 1.0, -nm.y * 0.9)), up);
	NORMAL = normalize((VIEW_MATRIX * vec4(w, 0.0)).xyz);
}
