shader_type spatial;
// A scanned boulder in the colour of the world it lies on (MapLand.dress_rock).
// The scan gives the cracks, the edges and the light and dark of it; the hue is
// the world's own cliffs', so rocks from ten different places look like one
// country's. Its foot wears the dust it stands in, its top what has settled.

uniform sampler2D scan_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D scan_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;     // the cliffs' photo
uniform sampler2D top_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;      // the ground's
uniform float rock_size = 7.0;
uniform float top_size = 5.0;
uniform vec3 rock_tint = vec3(1.0);
uniform vec3 top_tint = vec3(1.0);
uniform float rock_desat = 0.0;
uniform float top_desat = 0.0;
uniform float level = 0.3;               // how light the rock is on the whole
uniform float own = 0.35;                // how much of the scan's own hue stays
uniform float settle = 0.6;              // how much lies on its flat tops
uniform float dust = 0.8;                // and round its foot
uniform float dust_high = 0.5;           // metres
uniform vec3 dust_tint = vec3(1.0);
uniform float shade_scale = 0.62;

varying vec3 v_world;
varying vec3 v_n;
varying float v_foot;

float hash2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i), hash2(i + vec2(1.0, 0.0)), f.x), mix(hash2(i + vec2(0.0, 1.0)), hash2(i + vec2(1.0, 1.0)), f.x), f.y);
}
float lum(vec3 c) { return dot(c, vec3(0.2126, 0.7152, 0.0722)); }
vec3 grey(vec3 c, float k) { return mix(c, vec3(lum(c)), k); }

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_n = normalize(mat3(MODEL_MATRIX) * NORMAL);
	v_foot = MODEL_MATRIX[3].y;
}

void fragment() {
	vec3 a = texture(scan_albedo, UV).rgb;
	vec3 mean = max(textureLod(scan_albedo, vec2(0.5), 10.0).rgb, vec3(0.02));
	vec3 land = grey(textureLod(rock_albedo, vec2(0.5), 10.0).rgb, rock_desat) * rock_tint;
	land *= level / max(lum(land), 0.01);
	// Light and dark from the scan, a little of its colour, a breath of the cliffs' grain.
	float l = lum(a) / lum(mean);
	vec3 hue = a / mean / max(l, 0.05);
	vec3 alb = land * mix(l, l * l, 0.25) * mix(vec3(1.0), clamp(hue, 0.6, 1.6), own);
	vec3 n = normalize(v_n);
	vec2 side = abs(n.x) > abs(n.z) ? v_world.zy : v_world.xy;
	float grain = lum(texture(rock_albedo, side / rock_size).rgb) / max(lum(textureLod(rock_albedo, vec2(0.5), 10.0).rgb), 0.01);
	alb *= mix(1.0, grain, 0.18);
	alb *= 0.88 + 0.24 * hash2(floor(MODEL_MATRIX[3].xz * 3.0));      // no two the same

	vec3 t = grey(texture(top_albedo, v_world.xz / top_size).rgb, top_desat) * top_tint * shade_scale;
	float up = smoothstep(0.62, 0.95, n.y + (l - 1.0) * -0.25 + (noise2(v_world.xz * 2.6) - 0.5) * 0.3) * settle;
	float h = v_world.y - v_foot;
	float low = 1.0 - smoothstep(-0.1, dust_high * 1.3, h - 0.05 + (noise2(vec2(v_world.x + v_world.z, v_world.y) * 3.4) - 0.5) * dust_high * 0.9 + (l - 1.0) * 0.12);
	low = low * low * (3.0 - 2.0 * low);
	// (Dust on a steep face: seen from that side, or the photo runs down it in
	// streaks like wood. The rock's own light and dark comes through.)
	vec3 td = mix(grey(texture(top_albedo, side / top_size).rgb, top_desat) * top_tint * shade_scale, t, smoothstep(0.55, 0.85, n.y));
	alb = mix(alb, t, up);
	alb = mix(alb, td * dust_tint * mix(1.0, l, 0.7), low * dust);
	// (and the shade between a rock and the ground)
	alb *= mix(0.62, 1.0, smoothstep(-0.02, 0.22, h));

	ALBEDO = alb;
	ROUGHNESS = 0.94;
	SPECULAR = 0.25;
	NORMAL_MAP = texture(scan_normal, UV).rgb;
	NORMAL_MAP_DEPTH = 1.0 - 0.5 * max(up, low * dust);
}
