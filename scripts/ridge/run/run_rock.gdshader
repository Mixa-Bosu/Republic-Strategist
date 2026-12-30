shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// The rock of the old mine (tools/mine_mesh.py). The model brings three
// colours: red = how much light gets there, green = how high up the wall it
// is, blue = how much of it a drilling machine cut.

uniform sampler2D rock : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dirt : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dirt_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tint = vec3(0.95, 0.92, 0.90);
uniform vec3 dirt_tint = vec3(0.95, 0.88, 0.80);
uniform vec3 eyes : source_color = vec3(0.30, 0.38, 0.50);   // what one makes out of it with no lamp near
uniform float dark = 0.72;
uniform float earthy = 0.0;        // 1: loose earth all over it

varying vec3 wp;
varying vec3 wn;

float hash3(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }
float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash3(i), hash3(i + vec3(1, 0, 0)), f.x), mix(hash3(i + vec3(0, 1, 0)), hash3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash3(i + vec3(0, 0, 1)), hash3(i + vec3(1, 0, 1)), f.x), mix(hash3(i + vec3(0, 1, 1)), hash3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

vec3 lean(vec3 t, float k) { return vec3((t.xy * 2.0 - 1.0) * k, 0.0); }

void fragment() {
	vec3 n = normalize(wn);
	vec3 w = pow(abs(n), vec3(5.0));
	w /= w.x + w.y + w.z;
	vec3 p = wp * 0.42;
	vec3 c = texture(rock, p.zy).rgb * w.x + texture(rock, p.xz).rgb * w.y + texture(rock, p.xy).rgb * w.z;
	vec3 far_ = texture(rock, p.zy * 0.23 + 0.4).rgb * w.x + texture(rock, p.xz * 0.23 + 0.4).rgb * w.y + texture(rock, p.xy * 0.23 + 0.4).rgb * w.z;
	c *= mix(vec3(1.0), far_ * 2.6, 0.55);
	vec3 a = lean(texture(rock_normal, p.zy).rgb, 1.0);
	vec3 b = lean(texture(rock_normal, p.xz).rgb, 1.0);
	vec3 d = lean(texture(rock_normal, p.xy).rgb, 1.0);
	vec3 off = vec3(0.0, a.y, a.x) * w.x + vec3(b.x, 0.0, b.y) * w.y + vec3(d.x, d.y, 0.0) * w.z;
	c *= tint;
	float lumps = noise(wp * 1.7);
	float grit = noise(wp * 11.0);
	// a pale seam that runs through it
	float seam = abs(wp.y * 0.55 + wp.x * 0.16 - wp.z * 0.09 + (noise(wp * 0.8) - 0.5) * 1.3 + 1.15);
	seam = smoothstep(0.050, 0.012, seam + (grit - 0.5) * 0.05) * smoothstep(0.35, 0.6, lumps);
	c = mix(c, vec3(0.46, 0.47, 0.45) * (0.6 + 0.6 * grit), seam * 0.75);
	// where the machine went: grey, and a ring for every turn of it
	float ring = 0.5 + 0.5 * sin((wp.x + wp.z) * 34.0 + noise(wp * 3.0) * 1.2);
	c = mix(c, vec3(0.17, 0.175, 0.18) * (0.75 + 0.5 * ring) * (0.8 + 0.4 * grit), COLOR.b * 0.85);
	off *= 1.0 - 0.75 * COLOR.b;
	// earth and stones on what lies flat
	vec2 q = wp.xz * 0.5;
	vec3 e = texture(dirt, q).rgb * mix(0.75, 1.2, texture(dirt, q * 0.21).g * 1.6) * dirt_tint;
	vec3 en = lean(texture(dirt_normal, q).rgb, 1.1);
	float flat_ = smoothstep(0.62, 0.86, n.y + (lumps - 0.5) * 0.28);
	flat_ = max(flat_, earthy * smoothstep(0.15, 0.5, n.y + 0.35 + (grit - 0.5) * 0.5));
	c = mix(c, e, flat_);
	off = mix(off, vec3(en.x, 0.0, en.y), flat_);
	// water: it runs down the walls and stands in the hollows of the floor
	float runs = smoothstep(0.52, 0.74, noise(vec3(wp.x * 1.5, wp.y * 0.18, wp.z * 1.5)) * 0.75 + grit * 0.25);
	float pool = smoothstep(0.50, 0.68, noise(vec3(wp.x * 0.7, 4.0, wp.z * 0.7)) + (lumps - 0.5) * 0.25);
	float wet = mix(runs * 0.85, pool, flat_) * (1.0 - 0.5 * COLOR.b);
	c *= 1.0 - 0.42 * wet;
	float open = COLOR.r;
	ALBEDO = c * mix(0.28, 1.0, open);
	ROUGHNESS = mix(0.92, mix(0.38, 0.16, flat_), wet);
	SPECULAR = mix(0.25, 0.5, wet);
	METALLIC = 0.0;
	vec3 lies = normalize(n + off * mix(1.15, 0.35, wet * flat_));
	NORMAL = normalize((VIEW_MATRIX * vec4(lies, 0.0)).xyz);
	AO = open;
	AO_LIGHT_AFFECT = 0.35;
	// Never quite black: edges and what faces up can always be made out.
	float up = mix(0.62 + 0.38 * lies.y, 0.55, flat_);
	float face = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	EMISSION = eyes * (0.35 + c * 2.2) * dark * open * up * mix(1.25, 0.8, face);
}
