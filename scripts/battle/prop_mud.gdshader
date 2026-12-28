shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, skip_vertex_transform;
// Mud over whatever stands in it (TrooperMud.splash): crates, wrecks, tents.
// Thick at the foot, in runs and spatters further up, and some on every top.
#include "res://scripts/battle/mud.gdshaderinc"
uniform sampler2D grime : source_color, filter_linear_mipmap, repeat_enable;
uniform float high = 0.75;              // metres it reaches up
instance uniform float foot = 0.0;      // where the ground is
varying vec3 v_world;
varying vec3 v_n;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	// (a hair nearer than the thing itself, or the two flicker)
	VERTEX = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz * 0.9992;
	NORMAL = normalize(MODELVIEW_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec3 p = v_world;
	vec3 w = abs(v_n);
	w /= w.x + w.y + w.z;
	float grain = clamp((texture(grime, p.zy * 0.9).g * w.x + texture(grime, p.xz * 0.9).g * w.y + texture(grime, p.xy * 0.9).g * w.z) * 1.6, 0.0, 1.0);
	float up = (p.y - foot) / high;
	float rag = (mud_noise(p * 3.1) - 0.5) * 0.7 + (mud_noise(p * 11.0) - 0.5) * 0.35 + (mud_noise(vec3(p.x * 14.0, p.y * 1.5, p.z * 14.0)) - 0.5) * 0.4;
	float low = 1.0 - smoothstep(0.25, 0.75, up + rag);
	float top = smoothstep(0.55, 0.9, v_n.y) * smoothstep(0.42, 0.62, mud_noise(p * 2.3) * 0.6 + grain * 0.35 + 0.08);
	float film = 0.30 * mud_noise(p * 1.7 + 4.0);
	float drops = max(mud_drops(p, 0.16, 0.5 * (1.0 - clamp(up * 0.5, 0.0, 0.8))), mud_drops(p + 3.0, 0.07, 0.4));
	float cover = clamp(max(max(low, top * 0.85), max(film, drops * 0.8)), 0.0, 1.0);
	float wet = smoothstep(0.35, 0.8, mud_noise(p * 1.3 + 9.0) * 0.6 + low * 0.4);
	ALBEDO = mix(MUD_DRY * 0.6, MUD_WET, wet) * (0.7 + 0.6 * grain);
	ROUGHNESS = mix(0.95, 0.45, wet);
	SPECULAR = 0.25;
	ALPHA = cover * 0.94;
}
