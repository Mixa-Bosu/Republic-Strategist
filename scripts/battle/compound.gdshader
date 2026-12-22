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

uniform sampler2D wall_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wall_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wall_rh : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D grime_runs : source_color, filter_linear_mipmap, repeat_enable;
uniform float size = 3.0;              // metres per tile of the photo
uniform vec3 tint = vec3(1.0);
uniform float desat = 0.0;
uniform float bump = 1.0;
uniform float metal = 0.0;
uniform float shine = 1.0;             // times the photo's roughness
uniform vec3 worn = vec3(0.75);        // what shows where the edge is bare
uniform float wear = 0.5;
uniform vec3 paint = vec3(0.23, 0.32, 0.45);
uniform vec3 earth = vec3(0.4, 0.3, 0.2);
uniform float foot = 0.8;              // how much earth lies at the foot
uniform float grime = 0.35;
uniform vec3 top_col = vec3(0.9);      // snow, moss, sand on the upper faces
uniform float top_much = 0.0;
uniform float plain = 0.0;             // 1 = a thing with no colours or UV2 of its own (a door's frame)

varying vec3 v_at;
varying vec3 v_n;

float hash2(vec2 p) {
	p = fract(p * vec2(123.34, 345.45));
	p += dot(p, p + 34.345);
	return fract(p.x * p.y);
}
float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i), hash2(i + vec2(1.0, 0.0)), f.x), mix(hash2(i + vec2(0.0, 1.0)), hash2(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	v_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_n = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 n = normalize(v_n) * (FRONT_FACING ? 1.0 : -1.0);
	vec3 a = abs(n);
	vec3 t;                            // which way the photo's u and v run
	vec3 b;
	vec2 p;
	if (a.y > 0.72) {
		t = vec3(1.0, 0.0, 0.0);
		b = vec3(0.0, 0.0, 1.0);
		p = v_at.xz;
	} else if (a.x > a.z) {
		float s = sign(n.x);
		t = vec3(0.0, 0.0, -s);
		b = vec3(0.0, -1.0, 0.0);
		p = vec2(-s * v_at.z, -v_at.y);
	} else {
		float s = sign(n.z);
		t = vec3(s, 0.0, 0.0);
		b = vec3(0.0, -1.0, 0.0);
		p = vec2(s * v_at.x, -v_at.y);
	}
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

	if (a.y < 0.72) {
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
