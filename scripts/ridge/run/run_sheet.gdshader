shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// A page as it lies about in the trench, or before Rook's eyes (RunSheet): its
// picture (RunPage), what he has drawn on it since, and light of its own as
// far as he holds it up, so that it can be read in the dark.

uniform sampler2D page : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D over : source_color, filter_linear, repeat_disable, hint_default_transparent;
uniform vec3 back = vec3(0.36, 0.33, 0.26);
uniform vec3 lift = vec3(0.0);
uniform float damp = 0.0;
uniform float shut = 0.0;          // folded up along three folds, as the map is
uniform float wide = 0.64;

void vertex() {
	if (shut > 0.0) {
		float a = shut * 1.42;
		float strip = wide * 0.25;
		float u = VERTEX.x + wide * 0.5;
		float n = floor(clamp(u / strip, 0.0, 3.999));
		float rise = u - n * strip;
		rise = mod(n, 2.0) < 0.5 ? rise : strip - rise;
		VERTEX = vec3(VERTEX.x * cos(a), VERTEX.y, VERTEX.z + rise * sin(a));
		float s = mod(n, 2.0) < 0.5 ? 1.0 : -1.0;
		NORMAL = normalize(vec3(NORMAL.x - s * sin(a), NORMAL.y, NORMAL.z * cos(a)));
	}
}

void fragment() {
	vec4 c = texture(page, UV);
	if (c.a < 0.5) {
		discard;
	}
	vec4 o = texture(over, UV);
	// (the strokes come out of a picture with nothing behind them)
	c.rgb = mix(c.rgb, o.rgb / max(o.a, 0.001), o.a);
	if (!FRONT_FACING) {
		float d = dot(textureLod(page, UV, 4.0).rgb, vec3(0.333));
		c.rgb = back * (0.55 + 0.9 * d);
	}
	// (by a lantern it would glare at him)
	ALBEDO = c.rgb * (0.72 - 0.35 * lift.r);
	EMISSION = c.rgb * lift;
	ROUGHNESS = 0.92 - 0.35 * damp;
	SPECULAR = 0.25;
	// (light comes through one leaf of paper)
	BACKLIGHT = c.rgb * 0.12;
}
