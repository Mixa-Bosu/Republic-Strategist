shader_type spatial;
// Only how far off the gunship is, so that nothing behind its skin shows through.
render_mode blend_mix, depth_draw_always, cull_back, fog_disabled, shadows_disabled, unshaded;

void vertex() {
	// (a little further off than the skin itself, or the two would flicker)
	vec3 eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	VERTEX += normalize(VERTEX - eye) * 0.03;
}

void fragment() {
	ALPHA = 0.0;
}
