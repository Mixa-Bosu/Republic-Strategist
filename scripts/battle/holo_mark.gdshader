shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
// An emblem of light over a command post (v0.118, CityView).

uniform vec4 col : source_color = vec4(1.0, 0.3, 0.2, 1.0);
uniform float power = 1.0;
varying float v_y;

void vertex() { v_y = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y; }

void fragment() {
	float scan = 0.72 + 0.28 * sin(v_y * 70.0 - TIME * 9.0);
	float roll = 0.8 + 0.35 * smoothstep(0.86, 1.0, sin(v_y * 2.4 - TIME * 1.7));
	float flick = 0.94 + 0.06 * sin(TIME * 37.0) * sin(TIME * 11.3);
	ALBEDO = col.rgb * scan * roll * flick * power;
	ALPHA = col.a * COLOR.a;
}
