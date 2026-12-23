shader_type spatial;
// Where the light of a sharpshooter droid's scope falls (SharpRig).
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec3 tint : source_color = vec3(1.0, 0.1, 0.05);
instance uniform float on = 1.0;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float core = smoothstep(0.32, 0.12, r);
	ALBEDO = (tint * 0.55 * pow(max(0.0, 1.0 - r), 2.0) + mix(tint, vec3(1.0), 0.5) * core) * on;
	ALPHA = 1.0;
}
