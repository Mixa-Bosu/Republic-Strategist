// General Renn's coat: black wool without a speck on it. It only shows in the
// dark by its edges, where fine cloth catches what light there is. His own
// clothes are flat grey in the picture (its alpha says where his hands are),
// what hangs on him is woven from the picture everybody shares.
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D body : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D body_n : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D weave : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D weave_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 pal[12] : source_color;
uniform vec3 skin = vec3(1.0);
uniform float sheen = 0.55;
uniform vec3 edge : source_color = vec3(0.42, 0.47, 0.58);
// (what he wears on top stays on top, as with the town's people: town_cloth)
uniform float lift[12];
varying flat float zone;
varying flat float kind;
varying float rough;
void vertex() {
	float c = floor(COLOR.g * 64.0 + 0.5);
	kind = floor(c / 16.0);
	zone = c - kind * 16.0;
	rough = COLOR.a;
	float nearer = lift[int(zone + 0.5)];
	if (IN_SHADOW_PASS) { VERTEX -= NORMAL * 0.020 / length(MODEL_MATRIX[1].xyz); nearer -= 0.05; }
	vec4 seen = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	if (PROJECTION_MATRIX[3][3] > 0.5) { seen.z += nearer; } else { seen.xyz *= 1.0 - nearer / max(length(seen.xyz), 0.3); }
	POSITION = PROJECTION_MATRIX * seen;
}
void fragment() {
	vec3 base = pal[int(zone + 0.5)];
	float metal = step(9.5, zone);
	vec3 c = base; vec3 n; float r = rough; float depth = 0.9; float hand = 0.0;
	if (kind < 0.5) {
		vec4 t = texture(body, UV);
		hand = clamp((t.a - 0.06) / 0.94, 0.0, 1.0);
		c = mix(base * t.rgb * 2.0, t.rgb * skin, hand);
		if (zone > 1.5 && zone < 2.5) { r = 0.30; }        // polished shoes
		r = mix(r, 0.62, hand);
		n = texture(body_n, UV).xyz;
	} else {
		float l = texture(weave, UV).r;
		c = base * mix(1.0, l * 2.0, 0.45 * (1.0 - metal));
		n = texture(weave_n, UV).xyz;
		depth = 0.12 * (1.0 - metal);
	}
	float ao = COLOR.r;
	c *= mix(0.45, 1.0, ao);
	float v = clamp(abs(dot(normalize(NORMAL), normalize(VIEW))) + 0.06, 0.0, 1.0);
	float cloth = (1.0 - hand) * (1.0 - metal) * (1.0 - step(1.5, zone) * step(zone, 2.5));
	c += edge * (sheen * pow(1.0 - v, 3.0) * cloth * ao);
	if (!FRONT_FACING) { c *= 0.35; }
	ALBEDO = c;
	NORMAL_MAP = n;
	NORMAL_MAP_DEPTH = depth;
	ROUGHNESS = r;
	SPECULAR = mix(mix(0.22, 0.45, 1.0 - cloth), 0.5, metal);
	METALLIC = 0.85 * metal;
	AO = ao;
	AO_LIGHT_AFFECT = 0.25;
}
