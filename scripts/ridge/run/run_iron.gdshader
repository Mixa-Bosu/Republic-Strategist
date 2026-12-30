shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Iron that has stood in a wet mine for years: rust from three sides, dark
// scale between it, and bare metal where wheels, hands or ropes rub on it.

uniform sampler2D skin : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D skin_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tint = vec3(0.62, 0.56, 0.52);
uniform float desat = 0.42;
uniform float size = 0.55;       // metres one picture is wide
uniform float rusty = 0.6;       // how much of it is rust, not scale
uniform float bare = 0.0;        // how much of it is rubbed bright
uniform float dark = 0.30;
uniform vec3 eyes : source_color = vec3(0.30, 0.38, 0.50);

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

void fragment() {
	vec3 n = normalize(wn);
	vec3 w = pow(abs(n), vec3(5.0));
	w /= w.x + w.y + w.z;
	vec3 p = wp / size;
	vec3 r = texture(skin, p.zy).rgb * w.x + texture(skin, p.xz).rgb * w.y + texture(skin, p.xy).rgb * w.z;
	vec2 a = texture(skin_normal, p.zy).rg - 0.5;
	vec2 b = texture(skin_normal, p.xz).rg - 0.5;
	vec2 d = texture(skin_normal, p.xy).rg - 0.5;
	vec3 off = vec3(0.0, a.y, a.x) * w.x + vec3(b.x, 0.0, b.y) * w.y + vec3(d.x, d.y, 0.0) * w.z;
	float big = noise(wp * 4.1);
	float fine = noise(wp * 23.0);
	float grey = dot(r, vec3(0.3, 0.5, 0.2));
	r = mix(r, vec3(grey), desat);
	float rust = smoothstep(0.62, 0.30, big * 0.6 + fine * 0.25 + grey * 0.4 + 0.45 - rusty);
	vec3 c = mix(vec3(0.115, 0.108, 0.104) * (0.7 + 1.2 * grey), r * tint, rust);
	float shine = bare * smoothstep(0.25, 0.6, fine * 0.5 + big * 0.6);
	c = mix(c, vec3(0.42, 0.41, 0.40), shine);
	ALBEDO = c;
	METALLIC = mix(mix(0.45, 0.10, rust), 0.85, shine);
	ROUGHNESS = mix(mix(0.55, 0.92, rust), 0.34, shine);
	SPECULAR = 0.4;
	vec3 lies = normalize(n + off * 1.5 * (1.0 - 0.7 * shine));
	NORMAL = normalize((VIEW_MATRIX * vec4(lies, 0.0)).xyz);
	EMISSION = eyes * (0.35 + c * 2.0) * dark * (0.62 + 0.38 * lies.y);
}
