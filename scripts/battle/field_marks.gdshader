shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, skip_vertex_transform;
// The tiles, lines and signs on the ground (BattleView's overlay, the overwatch
// cones), where nothing stands before them. The rest of them is
// field_marks_behind.gdshader, that goes with this one.

uniform float shown = 1.0;

const float NEARER = 0.1;        // metres they are moved towards the lens: grass and humps don't swallow them

void vertex() {
	vec4 p = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	VERTEX = p.xyz * (1.0 - min(NEARER / max(length(p.xyz), 0.1), 0.05));
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ALPHA = COLOR.a * shown;
}
