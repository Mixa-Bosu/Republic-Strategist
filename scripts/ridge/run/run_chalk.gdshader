shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// The planks of the dugout door (RunSheet), as run_timber.gdshader has them,
// with the chalk on their outer side: it takes on the grain and misses the
// gaps. The model brings red = how much light gets there, green = the dirt.

uniform sampler2D skin : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D skin_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grime : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D chalk : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec4 where = vec4(0.0);    // the chalk: its left and top edge on the door, how wide and how tall
uniform float side = 1.0;
uniform vec3 tint = vec3(0.70, 0.66, 0.60);
uniform float lift = 0.0;

varying vec3 p;
varying float front;

void vertex() {
	p = VERTEX;
	front = NORMAL.z * side;
}

void fragment() {
	vec3 c = texture(skin, UV).rgb;
	vec3 grain = c;
	c *= mix(vec3(1.0), texture(skin, UV * 0.37 + 0.3).rgb * 1.7, 0.7);
	c = mix(c, vec3(dot(c, vec3(0.2126, 0.7152, 0.0722))), 0.35) * tint;
	float g = texture(grime, p.xy * 0.7 + p.zz).g * 0.6 + texture(grime, p.yx * 1.9 + 0.3).g * 0.4;
	// (mud from boots and hands: at the foot of it, and round the latch)
	float low = smoothstep(0.62, 0.0, p.y + 0.35 * (g - 0.3));
	float m = smoothstep(0.34, 0.95, COLOR.g * 0.55 + low * 0.75 + (g - 0.24) * 1.5);
	c = mix(c, vec3(0.17, 0.148, 0.125) * (0.55 + 1.2 * g), m * 0.78);
	ALBEDO = c * mix(0.35, 1.0, COLOR.r);
	ROUGHNESS = 0.88 - 0.25 * smoothstep(0.45, 0.7, g) * (1.0 - m);
	SPECULAR = 0.3;
	NORMAL_MAP = texture(skin_normal, UV).rgb;
	NORMAL_MAP_DEPTH = 1.0 - 0.6 * m;
	vec2 u = vec2((p.x * side - where.x) / where.z, (where.y - p.y) / where.w);
	if (front > 0.1 && u.x > 0.0 && u.y > 0.0 && u.x < 1.0 && u.y < 1.0) {
		vec4 k = texture(chalk, u);
		float bites = smoothstep(0.02, 0.10, dot(grain, vec3(0.333)));
		float a = k.a * mix(0.45, 1.0, bites) * (1.0 - 0.7 * m);
		ALBEDO = mix(ALBEDO, k.rgb * 0.82, a);
		ROUGHNESS = mix(ROUGHNESS, 1.0, a);
		EMISSION = k.rgb * a * lift;
	}
	EMISSION += ALBEDO * lift * 0.22;
}
