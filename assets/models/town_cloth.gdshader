// What the people of the town wear. Their own clothes are grey cloth in a
// picture (the alpha of it says where skin or a thing keeps its colour); what
// hangs over them is woven from a picture they all share. Both get their
// colours from `pal`, so one figure can be dressed in as many ways as we like.
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D body : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D body_n : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D weave : filter_linear_mipmap_anisotropic, repeat_enable;     // red linen, green coarse cloth, blue leather
uniform sampler2D weave_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grime : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 pal[12] : source_color;
uniform vec3 skin = vec3(1.0);
uniform float dust = 0.45;
uniform vec3 dust_col : source_color = vec3(0.56, 0.58, 0.60);
// How much nearer than it is each of his clothes counts as being, in metres:
// whatever he wears on top stays on top, also when a pose pushes a knee or an
// elbow through it (VetFolk.LIFT). On the screen nothing moves.
uniform float lift[12];
varying flat float zone;
varying flat float kind;
varying float rough;
void vertex() {
	float c = floor(COLOR.g * 64.0 + 0.5);
	kind = floor(c / 16.0);
	zone = c - kind * 16.0;
	rough = COLOR.a;
	// (his shadow is a little thinner than he is, or it would fall on himself in ragged patches)
	// (and lies a little behind him, seen from the lamp)
	float nearer = lift[int(zone + 0.5)];
	if (IN_SHADOW_PASS) { VERTEX -= NORMAL * 0.022 / length(MODEL_MATRIX[1].xyz); nearer -= 0.05; }
	vec4 seen = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	if (PROJECTION_MATRIX[3][3] > 0.5) { seen.z += nearer; } else { seen.xyz *= 1.0 - nearer / max(length(seen.xyz), 0.3); }
	POSITION = PROJECTION_MATRIX * seen;
}
void fragment() {
	vec3 base = pal[int(zone + 0.5)];
	vec3 c; vec3 n; vec2 gu; float r = rough; float depth = 1.0;
	if (kind < 0.5) {
		vec4 t = texture(body, UV);
		t.a = clamp((t.a - 0.06) / 0.94, 0.0, 1.0);
		c = mix(base * t.rgb * 2.0, t.rgb * skin, t.a);
		r = mix(r, 0.58, t.a);
		n = texture(body_n, UV).xyz;
		gu = UV * 2.6;
	} else {
		vec3 w = texture(weave, UV).rgb;
		float l = kind < 1.5 ? w.r : (kind < 2.5 ? w.g : w.b);
		c = base * pow(l * 2.0, 1.5);
		n = texture(weave_n, UV).xyz;
		depth = kind < 1.5 ? 0.35 : (kind < 2.5 ? 0.9 : 0.12);
		gu = UV * 0.21;
	}
	float g = texture(grime, gu).r / 0.549;
	float g2 = texture(grime, gu * 0.31 + 0.37).r / 0.549;
	c *= mix(1.0, clamp(g, 0.45, 1.35), 0.38) * mix(1.0, clamp(g2, 0.5, 1.4), 0.35);
	float d = dust * clamp(COLOR.b * 1.1 - 0.25 + (g2 - 1.0) * 0.9, 0.0, 1.0);
	c = mix(c, dust_col * mix(0.7, 1.0, clamp(g, 0.0, 1.0)), d * 0.6);
	c *= mix(0.38, 1.0, COLOR.r);
	if (!FRONT_FACING) {
		// (a small fold turned over, not the inside of his coat: his cloth there still faces you)
		if (dot(NORMAL, VIEW) < -0.1) { NORMAL = -NORMAL; } else { c *= 0.45; }
	}
	ALBEDO = c;
	NORMAL_MAP = n;
	NORMAL_MAP_DEPTH = depth;
	ROUGHNESS = mix(clamp(r * mix(0.92, 1.08, clamp(g, 0.0, 1.0)), 0.0, 1.0), 1.0, d);
	SPECULAR = 0.28;
	METALLIC = 0.0;
	AO = COLOR.r;
	AO_LIGHT_AFFECT = 0.25;
}
