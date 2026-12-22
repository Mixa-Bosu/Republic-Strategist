shader_type spatial;
render_mode cull_disabled;
// Grass, ferns and leaves on a battlefield (v0.59, MapLand): cut out, lit
// through from behind, and moving in the wind.

uniform sampler2D leaf : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 tint = vec3(1.0);
uniform float cut = 0.42;
uniform float wind = 1.0;
uniform float tall = 0.3;                // metres: how high the plant is before scaling
// A crown opens where it would hide a man from the camera (MapLand.open_for).
uniform vec3 eye = vec3(0.0);
uniform vec3 men[32];
uniform int men_n = 0;
varying float open;

void vertex() {
	vec3 at = MODEL_MATRIX[3].xyz;
	float k = clamp(VERTEX.y / tall, 0.0, 1.5);
	float t = TIME * 1.7 + at.x * 0.45 + at.z * 0.3;
	float gust = 0.5 + 0.5 * sin(TIME * 0.35 + at.x * 0.06 + at.z * 0.04);
	VERTEX.xz += vec2(sin(t) + 0.4 * sin(t * 2.7 + at.z), cos(t * 0.8 + at.x)) * k * k * tall * 0.13 * wind * (0.35 + gust);
	open = 0.0;
	if (men_n > 0) {
		vec3 ray = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - eye;
		float far = max(length(ray), 0.001);
		ray /= far;
		open = smoothstep(4.5, 2.5, far);     // right at the lens
		for (int i = 0; i < men_n; i++) {
			vec3 m = men[i] - eye;
			float along = dot(m, ray);
			if (along > far + 1.2) {
				open = max(open, smoothstep(1.9, 1.0, length(m - ray * along)));
			}
		}
	}
}

void fragment() {
	vec4 c = texture(leaf, UV);
	// Thin blades fade out in the smaller mipmaps: make up for it.
	vec2 px = fwidth(UV) * vec2(textureSize(leaf, 0));
	c.a *= 1.0 + max(log2(max(px.x, px.y)), 0.0) * 0.6;
	if (c.a < cut) {
		discard;
	}
	if (open > 0.0 && !IN_SHADOW_PASS && fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))) < open) {
		discard;
	}
	float shade = 0.8 + 0.4 * fract(sin(dot(floor(MODEL_MATRIX[3].xz * 3.0), vec2(12.9898, 78.233))) * 43758.5453);
	ALBEDO = c.rgb * tint * shade;
	BACKLIGHT = c.rgb * tint * 0.55;
	ROUGHNESS = 0.8;
	SPECULAR = 0.2;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	// Leaves look up a little: they catch the sky, not the black underneath.
	NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz, 0.45));
}
