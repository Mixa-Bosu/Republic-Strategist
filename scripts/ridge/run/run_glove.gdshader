shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;
// His gloves from close by: dark hide with a grain in it, and mud that has
// dried on it. All of it lies where it lies on him at rest, so it moves with him.
#include "res://scripts/battle/mud.gdshaderinc"
uniform sampler2D skin : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 hide : source_color = vec3(0.205, 0.196, 0.194);
uniform float muddy = 0.38;
varying vec3 p;                 // (TrooperMud.at_rest)
void vertex() { p = CUSTOM0.xyz; }
void fragment() {
	float seams = dot(texture(skin, UV).rgb, vec3(0.333));
	vec3 q = p + 3.7;
	float big = mud_noise(q * 21.0);
	float mid = mud_noise(q * 64.0);
	float fine = mud_noise(q * 240.0);
	float near = 1.0 - smoothstep(0.35, 0.9, length(VERTEX));
	float grain = near * abs(mud_noise(q * 560.0) + 0.5 * mud_noise(q * 1150.0) - 0.75);
	vec3 c = hide * (0.62 + 1.5 * seams) * (0.78 + 0.34 * mid + 0.16 * fine - 0.35 * grain);
	float m = smoothstep(0.50, 0.70, big * 0.44 + mid * 0.34 + fine * 0.16 + (muddy - 0.5) * 0.6);
	float film = muddy * 0.50 * smoothstep(0.25, 0.80, big * 0.6 + mid * 0.4);
	vec3 dirt = mix(MUD_DRY, MUD_WET, smoothstep(0.30, 0.70, mid)) * (0.50 + 0.50 * fine);
	ALBEDO = mix(c, dirt, max(m * 0.90, film));
	float h = grain * -0.00022 * (1.0 - 0.7 * m) + m * (0.3 + 0.7 * fine) * 0.0006 + mid * 0.0003;
	vec3 r1 = cross(dFdy(VERTEX), NORMAL);
	vec3 r2 = cross(NORMAL, dFdx(VERTEX));
	float det = dot(dFdx(VERTEX), r1);
	NORMAL = normalize(abs(det) * NORMAL - sign(det) * (dFdx(h) * r1 + dFdy(h) * r2));
	ROUGHNESS = mix(0.62, 0.90, max(m, film));
	SPECULAR = mix(0.30, 0.10, max(m, film));
}
