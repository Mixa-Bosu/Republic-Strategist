shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never, shadows_disabled, fog_disabled;
// A droid as your men remember it (v0.97, SightView): a red hologram, bright
// at its outline, with lines running up it. Also the flash over a droid that
// has just been spotted.

uniform vec4 tint : source_color = vec4(1.0, 0.32, 0.24, 1.0);
uniform float power = 1.0;
uniform float body = 0.10;

varying vec3 where_at;

void vertex() {
	where_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float rim = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 1.8);
	float lines = 0.72 + 0.28 * sin(where_at.y * 95.0 - TIME * 3.0);
	float flick = 0.93 + 0.07 * sin(TIME * 23.0 + where_at.y * 4.0);
	ALBEDO = tint.rgb * (body + rim * 0.95) * lines * flick * power;
	ALPHA = 1.0;
}
