shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, skip_vertex_transform, depth_test_inverted;
// What is left of the marks on the ground (field_marks.gdshader) behind a crate,
// a wall or a man. UV.x: how much, 0 to 1.

uniform float shown = 1.0;

const float NEARER = 0.1;

void vertex() {
	vec4 p = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	VERTEX = p.xyz * (1.0 - min(NEARER / max(length(p.xyz), 0.1), 0.05));
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ALPHA = COLOR.a * UV.x * shown;
}
