shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Pit props, planks and sleepers in the mine (RunTimber). The model brings two
// colours: red = how much light gets there, green = how much dirt is on it.

uniform sampler2D skin : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D skin_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grime : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tint = vec3(0.8);
uniform float desat = 0.35;
uniform float dark = 0.30;
uniform float lit = 1.0;                // how much of the light off the sky gets here: less under a roof
uniform vec3 eyes : source_color = vec3(0.30, 0.38, 0.50);

varying vec3 wp;
varying float shade;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 k = floor(MODEL_MATRIX[3].xz * 5.3);
	shade = 0.78 + 0.34 * fract(sin(dot(k, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec3 c = texture(skin, UV).rgb;
	c *= mix(vec3(1.0), texture(skin, UV * 0.37 + 0.3).rgb * 1.7, 0.7);
	c = mix(c, vec3(dot(c, vec3(0.2126, 0.7152, 0.0722))), desat) * tint * shade;
	float g = texture(grime, wp.xz * 0.6 + wp.yy * 0.43).g * 0.6 + texture(grime, wp.zy * 1.9 + wp.xx).g * 0.4;
	float m = smoothstep(0.30, 0.90, COLOR.g * 0.75 + (g - 0.22) * 1.7);
	c = mix(c, vec3(0.17, 0.148, 0.125) * (0.55 + 1.2 * g), m * 0.72);
	ALBEDO = c * mix(0.4, 1.0, COLOR.r);
	ROUGHNESS = 0.88 - 0.3 * smoothstep(0.45, 0.7, g) * (1.0 - m);
	SPECULAR = 0.3;
	NORMAL_MAP = texture(skin_normal, UV).rgb;
	NORMAL_MAP_DEPTH = 1.0 - 0.6 * m;
	EMISSION = eyes * (0.4 + c * 2.0) * dark * lit * COLOR.r;
	AO = lit;
}
