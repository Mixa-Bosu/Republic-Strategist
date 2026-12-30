shader_type spatial;
render_mode cull_disabled;
// Planks, logs, sandbags and rusty sheet along a trench (TrenchView). The
// model brings the shape and two colours: red = how much light gets there,
// green = how much mud is on it. The pictures come from here.

uniform sampler2D skin : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D skin_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mud : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tint = vec3(1.0);
uniform float desat = 0.0;
uniform float size = 1.0;
uniform float plain = 0.0;              // 1 = no picture, only the tint
uniform float rough = 0.85;
uniform float metal = 0.0;
uniform float depth = 1.0;
uniform vec3 mud_tint = vec3(0.8, 0.74, 0.66);
uniform float clean = 0.0;              // how much less mud it takes than the model says
uniform float soak = 0.5;               // how wet it is: dark, with a shine
uniform float light = 0.62;             // (as the ground: the battle's sun is bright)
uniform float lit = 1.0;                // how much of the light off the sky and the fog gets here: less under a roof

varying vec3 v_world;
varying vec3 v_way;                     // the way it faces, in the world
varying float v_shade;

float hash2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i), hash2(i + vec2(1.0, 0.0)), f.x), mix(hash2(i + vec2(0.0, 1.0)), hash2(i + vec2(1.0, 1.0)), f.x), f.y);
}

float noise3(vec3 p) {
	float i = floor(p.z);
	float f = fract(p.z);
	f = f * f * (3.0 - 2.0 * f);
	return mix(noise2(p.xy + i * vec2(37.0, 17.0)), noise2(p.xy + (i + 1.0) * vec2(37.0, 17.0)), f);
}

void vertex() {
	v_way = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// No two pieces of the same model in quite the same shade.
	v_shade = 0.82 + 0.3 * hash2(floor(MODEL_MATRIX[3].xz * 3.1));
}

void fragment() {
	vec2 uv = UV * size;
	vec3 c = mix(texture(skin, uv).rgb, vec3(1.0), plain);
	c = mix(c, vec3(dot(c, vec3(0.2126, 0.7152, 0.0722))), desat) * tint;
	vec3 n = mix(texture(skin_normal, uv).rgb, vec3(0.5, 0.5, 1.0), plain);
	// (dirt goes by where it is in the world, so it has no edge where a bag bends)
	float spots = (noise3(v_world * 7.0) * 0.6 + noise3(v_world * 23.0) * 0.4 - 0.5) * 1.2 + 0.5;
	float m = smoothstep(0.42, 0.72, (COLOR.g - clean) * 0.85 + (spots - 0.5) * 0.75 + 0.08);
	vec3 from = pow(abs(normalize(v_way)), vec3(4.0));
	from /= from.x + from.y + from.z;
	vec3 at = v_world * 0.35;
	vec3 dirt = (texture(mud, at.zy).rgb * from.x + texture(mud, at.xz).rgb * from.y + texture(mud, at.xy).rgb * from.z) * mud_tint;
	c = mix(c, dirt, m);
	n = mix(n, vec3(0.5, 0.5, 1.0), m * 0.7);
	// Rain has run down it.
	float runs = noise3(v_world.xzy * vec3(9.0, 9.0, 0.7)) * 0.5 + 0.5;
	float wet = soak * mix(0.7, 1.0, m) * runs;
	ALBEDO = c * mix(0.6, 1.0, COLOR.r) * v_shade * light * (1.0 - 0.35 * wet);
	ROUGHNESS = mix(rough, 0.3, wet * 0.8);
	METALLIC = metal * (1.0 - m);
	SPECULAR = 0.35;
	NORMAL_MAP = n;
	NORMAL_MAP_DEPTH = depth;
	// (light off the fog finds its way down between the walls)
	EMISSION = ALBEDO * 0.4 * lit;
	AO = lit;
}
