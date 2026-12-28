// General Renn's face: skin like chalk that light goes a little way into, cold
// at the edge of a shadow where another man's is red. The lens in his left eye
// throws a little of its own light on what is next to it.
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D face : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D face_n : hint_normal, filter_linear_mipmap_anisotropic;
uniform vec3 skin = vec3(1.0);
uniform vec2 lens = vec2(0.571, 0.278);      // where it is in the picture
uniform vec3 glow : source_color = vec3(0.55, 0.78, 1.0);
uniform float power = 1.0;
varying float eye;
void vertex() {
	eye = COLOR.g;
	if (IN_SHADOW_PASS) { VERTEX -= NORMAL * 0.015 / length(MODEL_MATRIX[1].xyz); }
}
void fragment() {
	vec3 t = texture(face, UV).rgb;
	float e = step(0.5, eye);
	float ao = mix(COLOR.r, mix(0.6, 1.0, COLOR.r), e);
	vec3 c = t * mix(skin, vec3(0.95), e);
	c *= mix(vec3(0.36, 0.37, 0.42), vec3(1.0), ao);
	ALBEDO = c;
	NORMAL_MAP = mix(texture(face_n, UV).xyz, vec3(0.5, 0.5, 1.0), e);
	NORMAL_MAP_DEPTH = 0.95;
	ROUGHNESS = mix(0.58, 0.08, e);
	SPECULAR = mix(0.34, 0.5, e);
	AO = ao;
	AO_LIGHT_AFFECT = 0.2;
	float far = length((UV - lens) * vec2(1.0, 1.05));
	float here = exp(-pow(far / 0.050, 2.0)) * 0.30 + exp(-pow(far / 0.11, 2.0)) * 0.05;
	EMISSION = c * glow * here * power * step(0.45, 1.0 - UV.y) * (1.0 - e);
}
void light() {
	float nl = dot(NORMAL, LIGHT);
	float e = step(0.5, eye);
	vec3 w = mix(vec3(0.15, 0.16, 0.21), vec3(0.15), e);
	vec3 d = clamp((vec3(nl) + w) / ((1.0 + w) * (1.0 + w)), 0.0, 1.0);
	DIFFUSE_LIGHT += d * ATTENUATION * LIGHT_COLOR / PI;
	vec3 h = normalize(LIGHT + VIEW);
	float nh = max(dot(NORMAL, h), 0.0);
	float a = ROUGHNESS * ROUGHNESS;
	float a2 = a * a;
	float k = nh * nh * (a2 - 1.0) + 1.0;
	float f = 0.04 + 0.96 * pow(1.0 - max(dot(LIGHT, h), 0.0), 5.0);
	float g = 0.25 / mix(1.0, max(max(nl, 0.0) * 0.8 + 0.2, 0.2), 0.8);
	SPECULAR_LIGHT += max(nl, 0.0) * min(a2 / (PI * k * k), 40.0) * f * g * ATTENUATION * LIGHT_COLOR / PI * SPECULAR_AMOUNT * 2.2;
}
