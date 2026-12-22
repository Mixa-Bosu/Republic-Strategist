shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// The droid compound's walls, posts and floors (v0.91, see CompoundKit).
// One photo laid on from whichever side a face looks, in metres, so a wall
// and the post beside it line up. On top of it, worked out from the place on
// the wall: earth thrown up at the foot, dark runs from under the cap, edges
// worn bare, a painted band, and snow or moss where the sky can reach.
//
// Vertex colour: r = how worn an edge is, g = the painted band.
// UV2: x = metres above the floor, y = metres below the top.

#include "res://scripts/battle/wall_paint.gdshaderinc"
uniform float plain = 0.0;             // 1 = a thing with no colours or UV2 of its own (a door's frame)

varying vec3 v_at;
varying vec3 v_n;

void vertex() {
	v_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_n = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 n = normalize(v_n) * (FRONT_FACING ? 1.0 : -1.0);
	float up_face = abs(n.y);
	vec3 t;
	vec3 b;
	vec2 p;
	face_of(n, v_at, t, b, p);
	vec2 uv = p / size;
	vec3 alb = texture(wall_albedo, uv).rgb;
	float l = dot(alb, vec3(0.2126, 0.7152, 0.0722));
	alb = mix(alb, vec3(l), desat) * tint;
	vec3 rh = texture(wall_rh, uv).rgb;
	vec2 nt = (texture(wall_normal, uv).xy * 2.0 - 1.0) * bump;
	float rough = clamp(rh.r * shine, 0.05, 1.0);
	float mtl = metal;

	float edge = COLOR.r * (1.0 - plain);
	float spots = noise2(p * 5.0) * 0.6 + noise2(p * 17.0) * 0.4;
	float slow = noise2(p * 0.7 + 3.0);
	alb *= 0.86 + 0.28 * slow;

	// The band of paint, flaking.
	float band = COLOR.g * (1.0 - plain) * smoothstep(0.36, 0.56, spots * 0.8 + slow * 0.25 + rh.g * 0.1);
	alb = mix(alb, paint * (0.7 + 0.5 * l / max(l + 0.2, 0.2)), band * 0.72);
	rough = mix(rough, 0.55, band * 0.7);

	// Edges knocked bare.
	float fine = noise2(p * vec2(9.0, 9.0)) * 0.5 + noise2(p * 31.0) * 0.5;
	float bare = edge * smoothstep(0.44, 0.66, fine + edge * 0.10) * wear;
	alb = mix(alb, mix(alb * 1.7, worn, 0.45), bare);
	rough = mix(rough, 0.5, bare * 0.6);

	if (up_face < 0.72) {
		// Water has run down from under the cap.
		float run = texture(grime_runs, vec2(p.x / 4.0, UV2.y / 2.1)).a;
		alb *= 1.0 - run * grime * (1.0 - plain) * (1.0 - smoothstep(0.7, 1.9, UV2.y));
		// And the ground has been thrown up at the foot.
		float up = 1.0 - smoothstep(0.02, 0.95, UV2.x + (noise2(p * 1.7) - 0.5) * 0.7 + (spots - 0.5) * 0.3);
		up *= 1.0 - plain;
		alb = mix(alb, earth * (0.7 + 0.5 * spots), up * foot);
		rough = mix(rough, 0.95, up * foot);
		mtl *= 1.0 - up * foot;
	}
	float sky = smoothstep(0.55, 0.85, n.y) * top_much * smoothstep(0.30, 0.55, slow * 0.6 + spots * 0.5);
	alb = mix(alb, top_col * (0.85 + 0.3 * spots), sky);
	rough = mix(rough, 0.9, sky);
	mtl *= 1.0 - sky;
	nt *= 1.0 - 0.7 * sky;

	vec3 wn = normalize(n + t * nt.x - b * nt.y);
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
	ALBEDO = alb;
	ROUGHNESS = rough;
	METALLIC = mtl;
	SPECULAR = 0.4;
}
