shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// The fort's slabs, barricades and buildings (v0.95, see CompoundKit.fort).
// The pack has only a drawing of its panels. They keep that as seams, with
// a wall photo of the world's own behind it: rust and chips along the seams,
// water run down from the top, earth at the foot, a faded band of paint on
// the tall ones, and snow, moss or sand where the sky can reach.

#include "res://scripts/battle/wall_paint.gdshaderinc"
uniform sampler2D seams : filter_linear_mipmap_anisotropic, repeat_enable;       // the pack's own picture: light panels, dark seams
uniform sampler2D seams_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D broken : source_color, filter_linear_mipmap, repeat_enable;    // where the skin has come off
uniform sampler2D cracks : source_color, filter_linear_mipmap, repeat_enable;
uniform float cracked = 1.0;           // concrete cracks, steel does not
uniform float high = 3.0;              // how tall the model is, unscaled
uniform float band = 0.0;              // 1 = a painted band near the top

varying vec3 v_at;
varying vec3 v_n;
varying vec2 v_up;                     // metres above its foot, metres below its top

void vertex() {
	v_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_n = normalize(mat3(MODEL_MATRIX) * NORMAL);
	float s = length(MODEL_MATRIX[1].xyz);
	v_up = vec2(VERTEX.y, high - VERTEX.y) * s;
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

	float spots = noise2(p * 5.0) * 0.6 + noise2(p * 17.0) * 0.4;
	float slow = noise2(p * 0.7 + 3.0);
	float fine = noise2(p * 9.0) * 0.5 + noise2(p * 31.0) * 0.5;
	alb *= 0.76 + 0.40 * slow;

	// The skin has come off in places, and it has cracked.
	vec4 off = texture(broken, p / 3.3 + vec2(0.13, 0.41));
	float bare = smoothstep(0.25, 0.8, off.a) * smoothstep(0.34, 0.50, noise2(p * 0.31 + 11.0));
	alb = mix(alb, off.rgb * tint * 0.95, bare * 0.8);
	rough = mix(rough, 0.95, bare);
	float crack = texture(cracks, p / 2.3 + vec2(0.57, 0.2)).a * cracked * smoothstep(0.55, 0.68, noise2(p * 0.43 + 29.0));
	alb *= 1.0 - crack * 0.72;

	// The painted band, flaking.
	float at_band = band * smoothstep(0.62, 0.66, v_up.x / (v_up.x + v_up.y)) * (1.0 - smoothstep(0.74, 0.78, v_up.x / (v_up.x + v_up.y)));
	at_band *= smoothstep(0.36, 0.56, spots * 0.8 + slow * 0.25 + rh.g * 0.1) * step(up_face, 0.72);
	alb = mix(alb, paint * (0.7 + 0.5 * l / max(l + 0.2, 0.2)), at_band * 0.7);

	// The seams: dark in the gap, stained and chipped along it.
	float line = 1.0 - smoothstep(0.26, 0.46, texture(seams, UV).r);
	float near = 1.0 - smoothstep(0.40, 0.60, textureLod(seams, UV, 4.5).r);
	alb *= 1.0 - near * 0.38 * smoothstep(0.3, 0.7, spots + slow * 0.3);
	float chip = near * smoothstep(0.56, 0.70, fine) * wear;
	alb = mix(alb, mix(alb * 1.6, worn, 0.45), chip);
	alb = mix(alb, alb * vec3(1.0, 0.62, 0.38), near * smoothstep(0.42, 0.68, slow) * 0.85);
	alb *= 1.0 - 0.72 * line;
	rough = mix(rough, 0.95, line);

	if (up_face < 0.72) {
		float run = texture(grime_runs, vec2(p.x / 4.0, v_up.y / 2.6)).a * (1.0 - smoothstep(0.9, 2.5, v_up.y));
		// (and from ledges and seams further down)
		run = max(run, texture(grime_runs, vec2(p.x / 5.3 + 0.37, p.y / 2.2)).a * 0.6 * smoothstep(0.35, 0.7, slow));
		alb *= 1.0 - run * grime * 1.7;
		float up = 1.0 - smoothstep(0.02, 0.95, v_up.x + (noise2(p * 1.7) - 0.5) * 0.7 + (spots - 0.5) * 0.3);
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
	vec2 kn = (texture(seams_normal, UV).xy * 2.0 - 1.0) * (1.0 - sky);
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz + TANGENT * kn.x + BINORMAL * kn.y);
	ALBEDO = alb;
	ROUGHNESS = rough;
	METALLIC = mtl;
	SPECULAR = 0.4;
}
