shader_type spatial;
// The gunship in the fog of the plain. The fog lies over whatever is solid and
// would swallow it at twenty metres, so it is drawn after it, and as thin as
// "thick" makes it at that distance.
render_mode blend_mix, depth_draw_never, cull_back, fog_disabled, shadows_disabled;

uniform sampler2D colour : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D bumps : hint_normal, filter_linear_mipmap;
uniform sampler2D orm : filter_linear_mipmap;
uniform sampler2D glow : source_color, filter_linear_mipmap;
uniform float thick = 0.026;
uniform float clear = 8.0;
uniform float shines = 2.4;

void fragment() {
	vec3 o = texture(orm, UV).rgb;
	ALBEDO = texture(colour, UV).rgb * 0.82;
	NORMAL_MAP = texture(bumps, UV).rgb;
	AO = o.r;
	ROUGHNESS = o.g;
	METALLIC = o.b * 0.5;
	EMISSION = texture(glow, UV).rgb * shines;
	ALPHA = exp(-thick * max(length(VERTEX) - clear, 0.0));
}
