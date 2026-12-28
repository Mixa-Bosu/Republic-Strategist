shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// The droid compound's walls, posts and floors (v0.91, see CompoundKit).
// One photo laid on from whichever side a face looks, in metres, so a wall
// and the post beside it line up. On top of it, worked out from the place on
// the wall: earth thrown up at the foot, dark runs from under the cap, edges
// worn bare, a painted band, and snow or moss where the sky can reach.
//
// Vertex colour: r = how worn an edge is, g = the painted band.
// UV: metres from the middle of the face, CUSTOM0: from there to its edges.
// UV2: x = metres above the floor, y = metres below the top.

#include "res://scripts/battle/wall_paint.gdshaderinc"
uniform float tread = 0.0;             // 1 = a floor to walk on: a plate to each tile, bolted down, raised lozenges against slipping
uniform vec2 plate_at = vec2(0.0);     // where one tile has its middle (x, z)
uniform float plain = 0.0;             // 1 = a thing with no colours or UV2 of its own (a door's frame)

varying vec3 v_at;
varying vec3 v_n;
varying vec2 v_on;
varying vec2 v_half;

const float TILE = 1.7;                // BattleView.CELL
const float STUD = 0.074;              // from one lozenge to the next

// How high the plate stands at q (metres from its middle): lozenges that lean
// left and right by turns, none on the bare strip along the edge, and a bolt
// at each corner and halfway along each side.
float plate_high(vec2 q) {
	vec2 g = q / STUD;
	vec2 i = floor(g);
	vec2 f = fract(g) - 0.5;
	float lean = mod(i.x + i.y, 2.0) < 0.5 ? 1.0 : -1.0;
	vec2 r = vec2(f.x + lean * f.y, f.y - lean * f.x) * 0.7071;
	float h = 1.0 - smoothstep(0.55, 1.0, length(r / vec2(0.46, 0.15)));
	vec2 e = TILE * 0.5 - abs(q);
	h *= step(0.105, min(e.x, e.y));
	vec2 k = abs(q);
	k = min(k, abs(k - (TILE * 0.5 - 0.065)));
	bool rim = min(e.x, e.y) < 0.12;
	float bolt = rim ? 1.0 - smoothstep(0.013, 0.021, length(k)) : 0.0;
	return max(h, bolt * 1.6);
}

void vertex() {
	v_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_n = normalize(mat3(MODEL_MATRIX) * NORMAL);
	v_on = UV;
	v_half = CUSTOM0.xy;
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
	float dull = 1.0;

	if (tread > 0.5 && up_face > 0.72) {
		vec2 from = p - plate_at + TILE * 0.5;
		vec2 id = floor(from / TILE);
		vec2 q = from - (id + 0.5) * TILE;
		// Each plate was cut from another sheet.
		float own = hash2(id + 7.0);
		vec2 uv2 = (own < 0.5 ? p : p.yx) / size + vec2(own, fract(own * 7.0));
		alb = texture(wall_albedo, uv2).rgb;
		l = dot(alb, vec3(0.2126, 0.7152, 0.0722));
		alb = mix(alb, vec3(l), desat) * tint * (0.88 + 0.24 * fract(own * 13.0));
		rough = clamp(texture(wall_rh, uv2).r * shine, 0.05, 1.0);
		// (From far off the lozenges are finer than a pixel: only their shade is left.)
		float near = 1.0 - smoothstep(0.016, 0.034, length(fwidth(p)));
		float h = plate_high(q);
		vec2 dh = vec2(plate_high(q + vec2(0.004, 0.0)) - h, plate_high(q + vec2(0.0, 0.004)) - h);
		nt = nt * 0.4 + vec2(-dh.x, dh.y) * 0.75 * near;
		vec2 e = TILE * 0.5 - abs(q);
		float in_strip = 1.0 - step(0.105, min(e.x, e.y));
		float h_far = mix(mix(0.3, 0.0, in_strip), h, near);
		// Dirt lies between them, and boots have polished the tops where men walk.
		float walked = smoothstep(0.35, 0.65, noise2(p * 0.9 + 11.0) * 0.7 + noise2(p * 3.1) * 0.3);
		alb *= mix(0.80, 1.0, min(h_far + in_strip * 0.8, 1.0));
		alb = mix(alb, worn * (0.55 + 0.5 * l), min(h_far, 1.0) * (0.10 + 0.34 * walked));
		rough = mix(rough, 0.42, min(h_far, 1.0) * walked * 0.7);
		mtl = mix(mtl, 0.45, min(h_far, 1.0) * walked);
		// Low sun on polished steel turned it white from the far side.
		rough = max(rough, mix(0.72, 0.5, near));
		mtl *= mix(0.5, 1.0, near);
		dull = 0.45;
		// The gap to the next plate.
		alb *= 0.45 + 0.55 * smoothstep(0.006, 0.02, min(e.x, e.y));
	}
	float edge = COLOR.r * (1.0 - plain);
	float spots = noise2(p * 5.0) * 0.6 + noise2(p * 17.0) * 0.4;
	float slow = noise2(p * 0.7 + 3.0);
	alb *= 0.86 + 0.28 * slow;

	// The band of paint, flaking.
	float band = COLOR.g * (1.0 - plain) * smoothstep(0.36, 0.56, spots * 0.8 + slow * 0.25 + rh.g * 0.1);
	alb = mix(alb, paint * (0.7 + 0.5 * l / max(l + 0.2, 0.2)), band * 0.72);
	rough = mix(rough, 0.55, band * 0.7);

	// Edges knocked bare: a thin ragged line along them, wide where something
	// hit, and a few chips further in. (A face as long as a tile goes on in the
	// next one: its ends are no edges.)
	float rag = noise2(mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p * 7.0) * 0.5 + noise2(mat2(vec2(0.28, 0.96), vec2(-0.96, 0.28)) * p * 26.0) * 0.32
		+ noise2(mat2(vec2(0.6, -0.8), vec2(0.8, 0.6)) * p * 83.0) * 0.18;
	vec2 to_edge = v_half - abs(v_on);
	if (v_half.x > TILE * 0.47) to_edge.x = 9.0;
	float off = v_half.x > 0.0 ? max(min(to_edge.x, to_edge.y), 0.0) : 9.0;
	float reach = 0.003 + 0.10 * pow(max(rag - 0.12, 0.0), 2.6);
	float bare = 1.0 - smoothstep(reach * 0.55, reach, off);
	bare = max(bare, smoothstep(0.735, 0.765, rag) * 0.8) * min(edge * 1.4, 1.0) * min(wear * 1.35, 1.0);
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
	SPECULAR = 0.4 * dull;
}
