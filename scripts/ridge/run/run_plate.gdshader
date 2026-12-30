shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;
// Clone armour from close by: chipped paint, dirt in every groove, mud on what
// gets put down in it. COLOR.r: how deep in a groove, COLOR.g: how much of an edge.
#include "res://scripts/battle/mud.gdshaderinc"
uniform sampler2D scuffed : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grime : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 paint : source_color = vec3(0.64, 0.655, 0.67);
uniform float muddy = 0.5;
uniform float seed = 0.0;
varying vec3 p;
varying vec3 n0;
void vertex() { p = VERTEX; n0 = NORMAL; }
void fragment() {
	vec3 w = pow(abs(n0), vec3(4.0));
	w /= w.x + w.y + w.z;
	vec3 q = p + seed;
	vec3 s = texture(scuffed, q.zy * 5.0).rgb * w.x + texture(scuffed, q.xz * 5.0).rgb * w.y + texture(scuffed, q.xy * 5.0).rgb * w.z;
	// (a softer picture of it, or the mud would have an edge of single specks)
	vec3 g = texture(grime, q.zy * 3.0, 2.0).rgb * w.x + texture(grime, q.xz * 3.0, 2.0).rgb * w.y + texture(grime, q.xy * 3.0, 2.0).rgb * w.z;
	float grain = clamp(dot(g, vec3(0.333)) * 2.0, 0.0, 1.0);
	float mid = mud_noise(q * 38.0);
	float fine = mud_noise(q * 150.0);
	float worn = dot(s, vec3(0.333));
	vec3 c = paint * mix(0.80, 1.06, worn) * mix(0.90, 1.04, grain);
	float gap = COLOR.r;
	c *= mix(1.0, 0.16, smoothstep(0.15, 0.85, gap));
	c *= mix(1.0, 0.80, smoothstep(0.35, 0.8, mud_noise(q * 14.0) * 0.6 + grain * 0.4));
	// where it has been knocked: down to the dark under the paint
	float chip = smoothstep(0.55, 0.62, COLOR.g * 0.62 + fine * 0.22 + mid * 0.24);
	chip = max(chip, smoothstep(0.80, 0.83, fine * 0.5 + mid * 0.55));
	c = mix(c, vec3(0.13, 0.13, 0.14), chip * 0.85);
	float m = smoothstep(0.52, 0.66, mid * 0.38 + fine * 0.16 + grain * 0.16 + mud_noise(q * 11.0) * 0.36 + (muddy - 0.5) * 0.55 + gap * 0.20);
	float film = muddy * 0.55 * smoothstep(0.3, 0.8, mud_noise(q * 8.0) * 0.6 + grain * 0.4);
	vec3 dirt = mix(MUD_DRY, MUD_WET, smoothstep(0.35, 0.75, mid)) * (0.6 + 0.6 * fine);
	c = mix(c, dirt, max(m * 0.96, film));
	float h = m * (0.4 + 0.6 * mid) * 0.0011 - chip * 0.0003 + (fine - 0.5) * 0.00006;
	vec3 r1 = cross(dFdy(VERTEX), NORMAL);
	vec3 r2 = cross(NORMAL, dFdx(VERTEX));
	float det = dot(dFdx(VERTEX), r1);
	NORMAL = normalize(abs(det) * NORMAL - sign(det) * (dFdx(h) * r1 + dFdy(h) * r2));
	ALBEDO = c;
	ROUGHNESS = mix(mix(0.42, 0.62, worn), 0.86, max(m, gap));
	SPECULAR = mix(0.45, 0.16, max(m, gap));
}
