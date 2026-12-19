shader_type spatial;
// Battlefield ground from Casper's Poly Haven textures (v0.43, assets/ground).
// Three layers, each an albedo, an OpenGL normal map and an "rh" map
// (red = roughness, green = height):
//   base  - the battlefield,
//   patch - blended in where the vertex colour's green says, so the base
//           doesn't read as one tiled sheet,
//   slope - takes over on steep ground and out on the hills (vertex blue).
// Layers meet by height: stones in the rock layer poke through the sand
// before the sand gives way, instead of a soft cross-fade.
// Vertex colour red is a slow light/dark wash over the whole field.

uniform sampler2D base_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D base_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D base_rh : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D patch_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D patch_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D patch_rh : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D slope_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D slope_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D slope_rh : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;

// Metres one tile of each texture covers on the ground.
uniform float base_size = 3.0;
uniform float patch_size = 4.0;
uniform float slope_size = 6.0;
// Colour multiplier per layer (1 = the photo as it is) and how much of the
// photo's own colour to take out first (0 = none, 1 = grey).
uniform vec3 base_tint = vec3(1.0);
uniform vec3 patch_tint = vec3(1.0);
uniform vec3 slope_tint = vec3(1.0);
uniform float base_desat = 0.0;
uniform float patch_desat = 0.0;
uniform float slope_desat = 0.0;
// The patch layer can lie at an angle (snow ruts that don't follow the grid).
uniform float patch_angle = 0.0;
// Where the ground counts as a slope: world normal's up component.
uniform float slope_start = 0.93;
uniform float slope_full = 0.75;
uniform float normal_strength = 1.4;
// The battle lighting is bright (it was set for flat painted ground), so the
// photos are darkened to look like themselves under it.
uniform float albedo_scale = 0.62;
// Rain-soaked ground (Kamino): darker and glossier.
uniform float wet = 0.0;
// How far the large-scale light/dark wash (the base photo seen from far
// away) moves the colour, to hide the tiling.
uniform float macro = 0.45;

varying vec3 v_world;
varying vec3 v_wnormal;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_wnormal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

vec3 grade(vec3 c, vec3 tint, float desat) {
	float l = dot(c, vec3(0.2126, 0.7152, 0.0722));
	return mix(c, vec3(l), desat) * tint;
}

// Weight of layer b over layer a, given their heights and the blend w.
float height_blend(float ha, float hb, float w) {
	float a = ha + (1.0 - w);
	float b = hb + w;
	float m = max(a, b) - 0.22;
	float wa = max(a - m, 0.0);
	float wb = max(b - m, 0.0);
	return wb / max(wa + wb, 1e-4);
}

void fragment() {
	vec2 p = v_world.xz;

	vec2 uv_b = p / base_size;
	vec3 a_b = texture(base_albedo, uv_b).rgb;
	vec3 n_b = texture(base_normal, uv_b).rgb;
	vec2 rh_b = texture(base_rh, uv_b).rg;

	float ca = cos(patch_angle);
	float sa = sin(patch_angle);
	mat2 rot = mat2(vec2(ca, sa), vec2(-sa, ca));
	vec2 uv_p = (rot * p) / patch_size;
	vec3 a_p = texture(patch_albedo, uv_p).rgb;
	vec3 n_p = texture(patch_normal, uv_p).rgb;
	// Turn the patch's normal back the other way so its light matches.
	n_p.xy = (transpose(rot) * (n_p.xy * 2.0 - 1.0)) * 0.5 + 0.5;
	vec2 rh_p = texture(patch_rh, uv_p).rg;

	vec2 uv_s = p / slope_size;
	vec3 a_s = texture(slope_albedo, uv_s).rgb;
	vec3 n_s = texture(slope_normal, uv_s).rgb;
	vec2 rh_s = texture(slope_rh, uv_s).rg;

	a_b = grade(a_b, base_tint, base_desat);
	a_p = grade(a_p, patch_tint, patch_desat);
	a_s = grade(a_s, slope_tint, slope_desat);

	// Base and patch.
	float wp = height_blend(rh_b.g, rh_p.g, COLOR.g);
	vec3 alb = mix(a_b, a_p, wp);
	vec3 nrm = mix(n_b, n_p, wp);
	vec2 rh = mix(rh_b, rh_p, wp);

	// Rock on the slopes and the hills.
	float steep = smoothstep(slope_start, slope_full, v_wnormal.y);
	float ws = clamp(max(steep, COLOR.b), 0.0, 1.0);
	ws = height_blend(rh.g, rh_s.g, ws);
	alb = mix(alb, a_s, ws);
	nrm = mix(nrm, n_s, ws);
	rh = mix(rh, rh_s, ws);

	// The base photo seen from far away: a slow wash that breaks up repeats.
	vec3 far = textureLod(base_albedo, p / (base_size * 11.0), 3.0).rgb;
	vec3 avg = textureLod(base_albedo, vec2(0.5), 10.0).rgb;
	float wash = dot(far, vec3(0.333)) / max(dot(avg, vec3(0.333)), 1e-3);
	alb *= mix(1.0, wash, macro) * COLOR.r * albedo_scale;

	ALBEDO = alb * (1.0 - 0.3 * wet);
	ROUGHNESS = mix(rh.r, rh.r * 0.3, wet);
	SPECULAR = 0.35;
	NORMAL_MAP = nrm;
	NORMAL_MAP_DEPTH = normal_strength;
}
