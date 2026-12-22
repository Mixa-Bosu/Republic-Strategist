shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Something moved out there (v0.97, SightView): rings that spread over the
// ground and fade, from the middle of a flat square.

uniform vec4 tint : source_color = vec4(1.0, 0.35, 0.28, 1.0);
uniform float power = 1.0;
uniform float rings = 2.0;
uniform float once = -1.0;      // 0 to 1: a single ring at that point of its way; -1: they keep coming

void fragment() {
	float r = length(UV - vec2(0.5)) * 2.0;
	float a = 0.0;
	if (once >= 0.0) {
		a = smoothstep(0.09, 0.0, abs(r - once)) * (1.0 - once);
	} else {
		float run = fract(r * rings - TIME * 0.55);
		a = smoothstep(0.72, 0.97, run) * smoothstep(1.0, 0.985, run) * smoothstep(1.0, 0.25, r) * 0.85;
		a += smoothstep(0.075, 0.05, r) * 0.9;
	}
	ALBEDO = tint.rgb * a * power;
	ALPHA = 1.0;
}
