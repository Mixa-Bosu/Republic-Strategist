shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Smoke and dust (BattleFx) on a field with fog on the ground. The fog is one
// sheet that goes by what is solid, so a cloud, which isn't, has to be lost in
// it by itself: the further off it is, the more it has the fog's own colour.

uniform sampler2D tex : filter_linear_mipmap, repeat_disable;
uniform vec3 tint = vec3(1.0);
// (as in mire_fog.gdshader)
uniform vec3 shade = vec3(0.40, 0.41, 0.40);
uniform vec3 bright = vec3(0.74, 0.73, 0.68);
uniform vec3 sun_way = vec3(0.7, 0.35, -0.6);
uniform float thick = 0.19;
uniform float tall = 1.5;
uniform float near_clear = 3.0;
varying float lost;
varying vec3 air;

void vertex() {
	// Turned to the camera, each at its own angle (BILLBOARD_PARTICLES).
	float c = cos(INSTANCE_CUSTOM.x);
	float s = sin(INSTANCE_CUSTOM.x);
	vec2 size = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz));
	vec2 q = vec2(c * VERTEX.x + s * VERTEX.y, c * VERTEX.y - s * VERTEX.x) * size;
	vec3 mid = MODEL_MATRIX[3].xyz;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	VERTEX = vec3(q, 0.0);
	vec3 to = mid - CAMERA_POSITION_WORLD;
	float y0 = max(CAMERA_POSITION_WORLD.y, 0.0);
	float y1 = max(mid.y, 0.0);
	float e0 = exp(-y0 / tall);
	float low = abs(y1 - y0) > 0.02 ? tall * (e0 - exp(-y1 / tall)) / (y1 - y0) : e0;
	lost = 1.0 - exp(-thick * low * max(length(to) - near_clear - 2.0, 0.0));
	air = mix(shade, bright, 0.25 + 0.75 * pow(max(dot(normalize(to), normalize(sun_way)), 0.0), 2.5));
}

void fragment() {
	vec4 c = texture(tex, UV) * COLOR;
	ALBEDO = mix(c.rgb * tint, air, lost);
	ALPHA = c.a;
}
