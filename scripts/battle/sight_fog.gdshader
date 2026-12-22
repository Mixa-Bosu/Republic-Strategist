shader_type spatial;
render_mode unshaded, blend_mix, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Ground none of your men can see lies in shade (v0.97, SightView). One quad
// over the whole picture: it works out from the depth where on the field each
// pixel stands and looks its tile up in a small map, one texel a tile.

uniform sampler2D depth_texture : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D seen : filter_linear, repeat_disable, hint_default_white;
uniform vec2 tiles = vec2(14.0, 9.0);
uniform float cell = 1.7;
uniform float strength = 0.0;
uniform vec3 shade = vec3(0.035, 0.075, 0.125);
uniform vec3 line = vec3(0.31, 0.76, 1.0);

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
	float depth = textureLod(depth_texture, SCREEN_UV, 0.0).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec3 ndc = vec3(SCREEN_UV, depth) * 2.0 - 1.0;
#else
	vec3 ndc = vec3(SCREEN_UV * 2.0 - 1.0, depth);
#endif
	vec4 at = INV_VIEW_MATRIX * INV_PROJECTION_MATRIX * vec4(ndc, 1.0);
	at.xyz /= at.w;
	// In tiles from the field's corner.
	vec2 t = at.xz / cell + tiles * 0.5;
	float k = texture(seen, t / tiles).r;
	// Beyond the field the shade of its edge runs out over a few metres.
	vec2 off = max(vec2(0.0), max(-t, t - tiles)) * cell;
	float out_there = 1.0 - smoothstep(4.0, 22.0, length(off));
	float dark = (1.0 - smoothstep(0.28, 0.72, k)) * out_there;
	// Where sight ends runs a thin line of light, as on the panes.
	float w = max(fwidth(k), 0.0001);
	float edge = (1.0 - smoothstep(0.0, 1.6, abs(k - 0.5) / w)) * out_there * step(length(off), 0.01);
	// Fine slanting lines in it, so it reads as "nobody is looking" and not as
	// the shadow of something.
	float p = (at.x + at.z) * 1.15;
	float hatch = smoothstep(0.36, 0.5, abs(fract(p) - 0.5)) * (1.0 - smoothstep(0.15, 0.5, fwidth(p)));
	ALBEDO = mix(shade + line * 0.05 * hatch, line, edge * 0.85);
	ALPHA = strength * max(dark * (0.60 + 0.05 * hatch), edge * 0.45);
}
