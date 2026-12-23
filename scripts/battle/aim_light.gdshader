shader_type spatial;
// The light of a sharpshooter droid's scope (SharpRig): a strip from its lens
// (z = 0) to what it falls on (z = -1), turned to the camera. Never thinner
// than a pixel or so, so it doesn't break up from far off.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec3 tint : source_color = vec3(1.0, 0.1, 0.05);
uniform float wide = 0.018;
instance uniform float on = 1.0;
instance uniform float far = 10.0;
varying float along;
varying float thin;

void vertex() {
	along = UV.y;
	vec3 a = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 b = (MODEL_MATRIX * vec4(0.0, 0.0, -1.0, 1.0)).xyz;
	vec3 p = mix(a, b, along);
	vec3 side = normalize(cross(b - a, CAMERA_POSITION_WORLD - p));
	float px = 1.3 * distance(CAMERA_POSITION_WORLD, p) / (PROJECTION_MATRIX[1][1] * 0.5 * VIEWPORT_SIZE.y);
	float w = max(wide, px);
	thin = wide / w;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p + side * (UV.x - 0.5) * w, 1.0);
}

void fragment() {
	float across = 1.0 - abs(UV.x - 0.5) * 2.0;
	float m = along * far;
	// Strongest at the lens, and a touch again where it ends.
	float k = mix(0.75, 0.22, smoothstep(0.0, 6.0, m)) + 0.2 * smoothstep(1.5, 0.0, far - m);
	ALBEDO = tint * on * k * smoothstep(0.0, 0.7, across) * sqrt(thin);
	ALPHA = 1.0;
}
