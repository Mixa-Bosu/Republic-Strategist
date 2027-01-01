shader_type spatial;
render_mode cull_disabled;
// Paint knocked off along an edge: a thin ribbon on each side of it, most of it
// left out again. COLOR: the square root of the bare steel's colour, how much of
// it in alpha. UV.y: across the ribbon, 0 on the edge.
varying vec3 at;
float h3(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }
float ns(vec3 p) {
	vec3 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1,0,0)), f.x), mix(h3(i + vec3(0,1,0)), h3(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(h3(i + vec3(0,0,1)), h3(i + vec3(1,0,1)), f.x), mix(h3(i + vec3(0,1,1)), h3(i + vec3(1,1,1)), f.x), f.y), f.z);
}
void vertex() { at = VERTEX; }
void fragment() {
	float n = ns(at * 38.0 + 2.0) * 0.55 + ns(at * 150.0) * 0.28 + ns(at * 520.0) * 0.17;
	if (UV.y > (n - 0.98 + COLOR.a) * 4.5) discard;
	ALBEDO = COLOR.rgb * COLOR.rgb * (0.75 + 0.5 * ns(at * 300.0));
	METALLIC = 0.5;
	ROUGHNESS = 0.40;
}
