shader_type spatial;
// Every plain paint on the tool board in one: COLOR is the square root of its
// colour, UV how rough and how metallic it is. The ship's scuffs are laid over it
// from three sides.
uniform sampler2D skin : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D skin_r : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 at;
varying vec3 on;
void vertex() { at = VERTEX * 0.8; on = NORMAL; }
void fragment() {
	vec3 w = pow(abs(normalize(on)), vec3(6.0)); w /= w.x + w.y + w.z;
	float s = dot(texture(skin, at.zy).rgb * w.x + texture(skin, at.xz).rgb * w.y + texture(skin, at.xy).rgb * w.z, vec3(0.333));
	float mean = dot(textureLod(skin, vec2(0.5), 10.0).rgb, vec3(0.333));
	float r = texture(skin_r, at.zy).g * w.x + texture(skin_r, at.xz).g * w.y + texture(skin_r, at.xy).g * w.z;
	ALBEDO = COLOR.rgb * COLOR.rgb * 2.2 * mix(1.0, clamp(s / mean, 0.3, 1.8), 0.75);
	ROUGHNESS = clamp(UV.x * (0.7 + 0.5 * r), 0.06, 1.0);
	METALLIC = UV.y;
	SPECULAR = 0.5;
}
