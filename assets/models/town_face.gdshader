// Their faces, eyes and hair: skin that takes the light softly, wet eyes, hair
// in cards with ragged ends.
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D face : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D face_n : hint_normal, filter_linear_mipmap_anisotropic;
uniform vec3 skin = vec3(1.0);
uniform vec3 hair = vec3(1.0);
uniform float lift = 0.0;          // (as much as the scarf round his neck: see town_cloth)
void vertex() {
	float nearer = lift;
	if (IN_SHADOW_PASS) { VERTEX -= NORMAL * 0.015 / length(MODEL_MATRIX[1].xyz); nearer -= 0.05; }
	vec4 seen = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	if (PROJECTION_MATRIX[3][3] > 0.5) { seen.z += nearer; } else { seen.xyz *= 1.0 - nearer / max(length(seen.xyz), 0.3); }
	POSITION = PROJECTION_MATRIX * seen;
}
void fragment() {
	vec4 t = texture(face, UV);
	float eye = step(0.5, COLOR.g);
	float strands = step(0.5, COLOR.b);
	// (0.75: it has the normals of the round shape it lies on, whichever side of it one sees)
	if (strands > 0.5 && COLOR.b < 0.87 && !FRONT_FACING) { NORMAL = -NORMAL; }
	vec3 c = t.rgb * mix(skin, hair, strands);
	float ao = mix(COLOR.r, 1.0, eye);
	c *= mix(vec3(0.42, 0.34, 0.33), vec3(1.0), ao);
	ALBEDO = c * mix(1.0, 0.82, eye);
	ALPHA = mix(1.0, t.a, strands);
	ALPHA_SCISSOR_THRESHOLD = 0.42;
	NORMAL_MAP = mix(texture(face_n, UV).xyz, vec3(0.5, 0.5, 1.0), max(eye, strands));
	NORMAL_MAP_DEPTH = 0.9;
	float l = dot(t.rgb, vec3(0.3, 0.5, 0.2));
	ROUGHNESS = mix(mix(0.66 - 0.12 * smoothstep(0.1, 0.5, l), 0.72, strands), 0.12, eye);
	SPECULAR = mix(mix(0.34, 0.18, strands), 0.5, eye);
	AO = ao;
	AO_LIGHT_AFFECT = 0.2;
}
