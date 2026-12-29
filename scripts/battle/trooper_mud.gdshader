shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, diffuse_burley, specular_schlick_ggx;
#include "res://scripts/battle/mud.gdshaderinc"
uniform sampler2D grime : source_color, filter_linear_mipmap, repeat_enable;
instance uniform vec4 mud = vec4(0.0);
instance uniform vec4 joint = vec4(0.094, 0.489, 0.30, 0.0);
instance uniform vec2 own = vec2(0.0, 1.0);
varying vec3 p;
void vertex() { p = CUSTOM0.xyz; }
void fragment() {
	vec3 w = abs(cross(dFdx(p), dFdy(p)));             // which way the plate faces, at rest
	w /= max(w.x + w.y + w.z, 1e-12);
	vec3 g3 = texture(grime, p.zy * 2.2).rgb * w.x + texture(grime, p.xz * 2.2).rgb * w.y + texture(grime, p.xy * 2.2).rgb * w.z;
	float grain = clamp(dot(g3, vec3(0.333)) * 2.0, 0.0, 1.0);   // (tune to the picture's mean)
	vec3 m = mud_on(p, mud, joint, own, grain);
	ALBEDO = mix(MUD_DRY, MUD_WET * vec3(0.90, 0.93, 0.97), m.y) * (0.75 + 0.5 * grain);
	// It lies on him in lumps.
	float lump = mud_noise(p * 46.0) * 0.6 + mud_noise(p * 120.0) * 0.4;
	ALBEDO *= 0.72 + 0.5 * lump;
	float h = m.z * 0.005 + m.x * lump * 0.0045;
	vec3 across = dFdx(VERTEX);
	vec3 down = dFdy(VERTEX);
	vec3 r1 = cross(down, NORMAL);
	vec3 r2 = cross(NORMAL, across);
	float det = dot(across, r1);
	NORMAL = normalize(abs(det) * NORMAL - sign(det) * (dFdx(h) * r1 + dFdy(h) * r2));
	// (hardly any shine: at a flat angle, on a sole or a toe, it would mirror the sky)
	ROUGHNESS = mix(0.95, 0.7, m.y);
	SPECULAR = mix(0.04, 0.12, m.y);
	ALPHA = m.x * mix(0.90, 0.97, m.y) * step(1e-8, dot(p, p));   // (no CUSTOM0: nothing)
}
