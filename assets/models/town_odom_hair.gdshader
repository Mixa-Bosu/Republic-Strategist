// Odom's hair, brows and moustache: tufts on narrow strips, soft at their ends
// (what is thick is drawn first and hides, the thin ends are laid over it).
shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha, blend_mix;
uniform sampler2D strands : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 hair = vec3(0.63, 0.645, 0.67);
uniform vec3 lip = vec3(0.60, 0.595, 0.585);
varying float where;
varying vec3 along;
void vertex() {
	where = COLOR.b;
	if (IN_SHADOW_PASS) { VERTEX -= NORMAL * 0.012 / length(MODEL_MATRIX[1].xyz); }
}
void fragment() {
	vec4 t = texture(strands, UV);
	along = normalize(BINORMAL);
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
	float sharp = 1.35;
	ALPHA = clamp(t.a * sharp, 0.0, 1.0);
	ALBEDO = t.rgb * mix(hair, lip, smoothstep(0.25, 0.75, where)) * mix(0.55, 1.0, COLOR.r);
	ROUGHNESS = 0.62;
	SPECULAR = 0.3;
	AO = COLOR.r;
	AO_LIGHT_AFFECT = 0.15;
}
void light() {
	// round strands: they catch light across them, and let some through
	vec3 h = normalize(LIGHT + VIEW);
	float nl = clamp((dot(NORMAL, LIGHT) + 0.45) / 1.75, 0.0, 1.0);
	float s = sqrt(max(0.0, 1.0 - pow(dot(along, LIGHT), 2.0)));
	DIFFUSE_LIGHT += nl * mix(0.75, 1.0, s) * ATTENUATION * LIGHT_COLOR / PI;
	float th = dot(along + NORMAL * 0.12, h);
	float sp = pow(sqrt(max(0.0, 1.0 - th * th)), 46.0);
	SPECULAR_LIGHT += sp * nl * 0.085 * ATTENUATION * LIGHT_COLOR / PI;
}
