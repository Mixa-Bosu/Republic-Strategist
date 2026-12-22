shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
// The speeder lanes over a city world (v0.59, MapLand): each streak runs
// along its own lane, wrapped round.

uniform float lane = 320.0;
uniform float haze_at = 260.0;

varying float v_end;
varying vec4 v_col;

void vertex() {
	float s = INSTANCE_CUSTOM.x;
	float speed = INSTANCE_CUSTOM.y;
	float x = mod(s * lane + TIME * speed, lane) - lane * 0.5;
	VERTEX.x += x;
	v_end = smoothstep(0.5, 0.3, abs(x) / lane);
	v_col = COLOR;
}

void fragment() {
	float far = clamp(1.0 - length(VERTEX) / haze_at, 0.15, 1.0);
	ALBEDO = v_col.rgb * 2.2 * far;
	ALPHA = v_end * far;
}
