shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, shadows_disabled, fog_disabled, skip_vertex_transform, depth_test_inverted;
// The outline of a droid, only where something stands before it (SeeThrough).

uniform vec4 tint : source_color = vec4(1.0, 0.8, 0.35, 1.0);
uniform float shown = 0.0;

const float NEARER = 0.55;       // metres it is moved towards the lens: its own arm before its chest hides nothing

void vertex() {
	vec4 p = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	NORMAL = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	VERTEX = p.xyz * (1.0 - min(NEARER / max(length(p.xyz), 0.1), 0.5));
}

void fragment() {
	float rim = 1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	ALBEDO = tint.rgb;
	ALPHA = (0.1 + 0.8 * smoothstep(0.35, 0.85, rim)) * shown;
}
