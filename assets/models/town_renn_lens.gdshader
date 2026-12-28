// The lens General Renn has where his left eye was, wired to the feed of the
// chip: a ring of dark steel, a glass lit cold from inside. COLOR.g says what
// a thing on it is made of: dark steel, bright steel, the glass (there UV.x is
// how far out from the middle).
shader_type spatial;
render_mode cull_disabled;
uniform vec3 light_col : source_color = vec3(0.62, 0.84, 1.0);
uniform float power = 1.0;
varying float made;
void vertex() {
	made = COLOR.g;
	if (IN_SHADOW_PASS) { VERTEX -= NORMAL * 0.004 / length(MODEL_MATRIX[1].xyz); }
}
void fragment() {
	if (made > 0.7) {
		float r = UV.x;
		// rings of glass one behind the other: the inner ones shift against the outer ones when he turns
		vec2 q = vec2(cos(UV.y * TAU), sin(UV.y * TAU)) * r;
		vec3 v = normalize(VIEW);
		vec3 n = normalize(NORMAL);
		vec2 off = vec2(dot(v, normalize(TANGENT)), dot(v, normalize(BINORMAL)));
		float deep = length(q) ;
		float ring = smoothstep(0.80, 0.86, deep) - smoothstep(0.93, 0.97, deep);
		float ring2 = smoothstep(0.50, 0.54, deep) - smoothstep(0.56, 0.62, deep);
		float core = 1.0 - smoothstep(0.16, 0.30, deep);
		float body_ = 1.0 - smoothstep(0.2, 1.0, deep);
		float up = clamp(dot(n, v), 0.0, 1.0);
		vec3 e = light_col * (0.10 + 0.55 * body_ * up + 0.55 * ring + 0.35 * ring2) + mix(light_col, vec3(1.0), 0.6) * core * 1.9;
		ALBEDO = vec3(0.02, 0.03, 0.045);
		EMISSION = e * power;
		ROUGHNESS = 0.05;
		SPECULAR = 0.7;
		METALLIC = 0.0;
	} else {
		float bright = step(0.3, made);
		ALBEDO = mix(vec3(0.075, 0.08, 0.092), vec3(0.42, 0.44, 0.47), bright);
		METALLIC = mix(0.75, 0.9, bright);
		ROUGHNESS = mix(0.34, 0.28, bright);
		SPECULAR = 0.5;
	}
}
