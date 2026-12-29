shader_type spatial;
render_mode unshaded, blend_mix, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Ground none of your men can see lies in shade (SightView). One quad over the
// whole picture: it works out from the depth where on the field each pixel
// stands and looks its tile up in a small map, one texel a tile.

uniform sampler2D depth_texture : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D seen : filter_linear, repeat_disable, hint_default_white;
uniform vec2 tiles = vec2(14.0, 9.0);
uniform float cell = 1.7;
uniform float strength = 0.0;
uniform vec3 shade = vec3(0.035, 0.075, 0.125);
uniform vec3 line = vec3(0.74, 0.79, 0.82);     // (not the blue of where a man can walk)
uniform sampler2D lit : filter_linear, repeat_disable, hint_default_black;
uniform float glow = 0.0;                        // at night: how much of the shade a lamp takes away
uniform float thick = 0.60;                      // how much of the unseen ground the shade hides
// A storm (FieldAir): the shade is blowing sand, snow or fog, and a little of
// it hangs over what your men can see as well.
uniform float veil = 0.0;
uniform float blow = 0.0;                        // 0 = no storm, 1 = the wind is up
uniform vec2 wind = vec2(-6.0, 1.7);             // metres a second
uniform sampler2D billows : filter_linear_mipmap, repeat_enable;

float dust(vec3 at, vec3 ray) {
	// Three sheets of it over the ground, one above the other.
	float up = min(ray.y, -0.08);
	float sum = 0.0;
	for (int i = 0; i < 3; i++) {
		float h = 0.5 + float(i) * 1.5;
		vec2 p = at.xz + ray.xz * (h / up);
		vec2 q = p - wind * TIME * (0.8 + float(i) * 0.35);
		// (drawn out along the wind)
		vec2 along = normalize(wind);
		q = vec2(dot(q, along) * 0.35, dot(q, vec2(-along.y, along.x)));
		sum += texture(billows, q * (0.050 - float(i) * 0.012) + vec2(0.37, 0.71) * float(i)).r;
	}
	return smoothstep(0.28, 0.72, sum / 3.0);
}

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
	// (Where a lamp burns the ground shows a little, whoever is looking.)
	dark *= 1.0 - glow * texture(lit, t / tiles).r * step(length(off), 0.01);
	// Where sight ends runs a thin, pale line.
	float w = max(fwidth(k), 0.0001);
	float edge = (1.0 - smoothstep(0.0, 1.6, abs(k - 0.5) / w)) * out_there * step(length(off), 0.01);
	// Fine slanting lines in it, so it reads as "nobody is looking" and not as
	// the shadow of something.
	float p = (at.x + at.z) * 1.15;
	float hatch = smoothstep(0.36, 0.5, abs(fract(p) - 0.5)) * (1.0 - smoothstep(0.15, 0.5, fwidth(p)));
	vec3 col = shade + line * 0.05 * hatch * (1.0 - blow);
	float hide = strength * dark * (thick + 0.05 * hatch * (1.0 - blow));
	if (veil > 0.0) {
		vec3 way = at.xyz - CAMERA_POSITION_WORLD;
		float far = length(way);
		float d = mix(0.5, dust(at.xyz, way / far), blow);
		col *= 0.86 + 0.28 * d;
		// Close to the lens there is hardly any of it in between.
		float air = veil * (0.45 + 1.1 * d) * smoothstep(2.0, 18.0, far) * (1.0 - smoothstep(60.0, 140.0, far));
		hide = max(hide * (0.86 + 0.24 * d), air);
	}
	edge *= strength;
	ALBEDO = mix(col, line, edge * 0.6);
	ALPHA = clamp(max(hide, edge * 0.3), 0.0, 1.0);
}
