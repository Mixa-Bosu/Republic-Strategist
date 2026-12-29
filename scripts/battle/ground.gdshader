shader_type spatial;
// Battlefield ground from Poly Haven textures (assets/ground).
// Three layers, each an albedo, an OpenGL normal map and an "rh" map
// (red = roughness, green = height):
//   base  - the battlefield,
//   patch - blended in where the vertex colour's green says, so the base
//           doesn't read as one tiled sheet,
//   slope - takes over on steep ground and out on the hills (vertex blue).
// Layers meet by height: stones in the rock layer poke through the sand
// before the sand gives way, instead of a soft cross-fade.
// Vertex colour red is a slow light/dark wash over the whole field.

uniform sampler2D base_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D base_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D base_rh : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D patch_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D patch_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D patch_rh : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D slope_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D slope_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D slope_rh : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
// The worn track across the field: how wide it is to each side (0 = none).
// UV2.x is how far off its middle a point lies, UV2.y how far along.
uniform sampler2D path_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D path_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float path_size = 4.0;
uniform vec3 path_tint = vec3(1.0);
uniform float path_desat = 0.0;
uniform float path_wide = 0.0;

// Metres one tile of each texture covers on the ground.
uniform float base_size = 3.0;
uniform float patch_size = 4.0;
uniform float slope_size = 6.0;
// Colour multiplier per layer (1 = the photo as it is) and how much of the
// photo's own colour to take out first (0 = none, 1 = grey).
uniform vec3 base_tint = vec3(1.0);
uniform vec3 patch_tint = vec3(1.0);
uniform vec3 slope_tint = vec3(1.0);
uniform float base_desat = 0.0;
uniform float patch_desat = 0.0;
uniform float slope_desat = 0.0;
// The patch layer can lie at an angle (snow ruts that don't follow the grid).
uniform float patch_angle = 0.0;
// Where the ground counts as a slope: world normal's up component.
uniform float slope_start = 0.93;
uniform float slope_full = 0.75;
uniform float normal_strength = 1.4;
// The battle lighting is bright (it was set for flat painted ground), so the
// photos are darkened to look like themselves under it.
uniform float albedo_scale = 0.62;
// Rain-soaked ground (Kamino): darker and glossier.
uniform float wet = 0.0;
// How far the large-scale light/dark wash (the base photo seen from far
// away) moves the colour, to hide the tiling.
uniform float macro = 0.45;

// Craters, burns and tread marks (GroundScars).
uniform sampler2D scars : filter_linear, repeat_disable, hint_default_black;
uniform float scars_wide = 0.0;          // metres it covers; 0 = none
uniform vec3 earth = vec3(0.42, 0.34, 0.27);   // what a shell throws up
// Where things meet the ground (GroundFeet): red = at the foot of something,
// green = the metre round it. Shade lies there, and what the wind carries.
uniform sampler2D feet : filter_linear, repeat_disable, hint_default_black;
uniform float feet_wide = 0.0;           // metres it covers; 0 = none
uniform vec3 drift = vec3(1.0);          // the colour of what gathers there, over the ground's own
uniform float drift_most = 0.0;          // how thick it lies
// Two shades of the same ground, in patches as wide as the field's own hills
// (multipliers): one colour from end to end reads as painted.
uniform vec3 tone_a = vec3(1.0);
uniform vec3 tone_b = vec3(1.0);
// Paving: 1 = Coruscant's square, 2 = Kamino's landing platform, 3 = a town's:
// slabs without paint, and only where they show.
uniform int paving = 0;
// Glowing cracks in black rock (Mustafar): how much, and where the field ends
// (they only open outside it).
uniform float lava = 0.0;
uniform vec2 lava_from = vec2(24.0, 18.0);
// Mud that never dries (Mimban): it shines where it is trodden smooth, and
// the earth walls of a trench take their picture from the side.
uniform float mire = 0.0;
// Deep mud (Trenches.mud), from TrenchView.slough: red where it lies, green how
// high water stands there (1 = level 0, 0 = 2 m under it or none), blue that some does.
uniform sampler2D slough : filter_linear, repeat_disable, hint_default_black;
uniform vec4 slough_at = vec4(0.0);      // its corner and its size (metres); w = 0: there is none

varying vec3 v_world;
varying vec3 v_wnormal;

float hash2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i), hash2(i + vec2(1.0, 0.0)), f.x), mix(hash2(i + vec2(0.0, 1.0)), hash2(i + vec2(1.0, 1.0)), f.x), f.y);
}
// A line w metres wide where d = 0, smoothed to a pixel.
float line(float d, float w, float px) { return 1.0 - smoothstep(w * 0.5 - px * 0.5, w * 0.5 + px, abs(d)); }

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_wnormal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

vec3 grade(vec3 c, vec3 tint, float desat) {
	float l = dot(c, vec3(0.2126, 0.7152, 0.0722));
	return mix(c, vec3(l), desat) * tint;
}

// Weight of layer b over layer a, given their heights and the blend w.
float height_blend(float ha, float hb, float w) {
	float a = ha + (1.0 - w);
	float b = hb + w;
	float m = max(a, b) - 0.22;
	float wa = max(a - m, 0.0);
	float wb = max(b - m, 0.0);
	return wb / max(wa + wb, 1e-4);
}

void fragment() {
	vec2 p = v_world.xz;

	vec2 uv_b = p / base_size;
	vec3 a_b = texture(base_albedo, uv_b).rgb;
	vec3 n_b = texture(base_normal, uv_b).rgb;
	vec2 rh_b = texture(base_rh, uv_b).rg;

	float ca = cos(patch_angle);
	float sa = sin(patch_angle);
	mat2 rot = mat2(vec2(ca, sa), vec2(-sa, ca));
	vec2 uv_p = (rot * p) / patch_size;
	vec3 a_p = texture(patch_albedo, uv_p).rgb;
	vec3 n_p = texture(patch_normal, uv_p).rgb;
	// Turn the patch's normal back the other way so its light matches.
	n_p.xy = (transpose(rot) * (n_p.xy * 2.0 - 1.0)) * 0.5 + 0.5;
	vec2 rh_p = texture(patch_rh, uv_p).rg;

	vec2 uv_s = p / slope_size;
	float wall = 0.0;
	if (mire > 0.0) {
		// (the face's own slope: the corners' is rounded over the lip)
		vec3 face = normalize(cross(dFdx(v_world), dFdy(v_world)));
		wall = 1.0 - smoothstep(0.45, 0.75, abs(face.y));
		// (upright earth only; along whichever way it runs, or the photo smears into stripes)
		if (abs(face.y) < 0.42) {
			uv_s = vec2(abs(face.x) > abs(face.z) ? p.y : p.x, v_world.y) / (slope_size * 0.6);
		}
	}
	vec3 a_s = texture(slope_albedo, uv_s).rgb;
	vec3 n_s = texture(slope_normal, uv_s).rgb;
	vec2 rh_s = texture(slope_rh, uv_s).rg;

	a_b = grade(a_b, base_tint, base_desat);
	a_p = grade(a_p, patch_tint, patch_desat);
	a_s = grade(a_s, slope_tint, slope_desat);

	// Base and patch.
	// (its edge frays: a clean line reads as a stain from above)
	float fray = (noise2(p * 0.55) - 0.5) * 0.55 + (noise2(p * 2.3) - 0.5) * 0.35;
	float wp = height_blend(rh_b.g, rh_p.g, clamp(COLOR.g + fray * smoothstep(0.02, 0.3, COLOR.g) * (1.0 - smoothstep(0.7, 0.98, COLOR.g)), 0.0, 1.0));
	vec3 alb = mix(a_b, a_p, wp);
	vec3 nrm = mix(n_b, n_p, wp);
	vec2 rh = mix(rh_b, rh_p, wp);

	// The track: trodden flat, its edge ragged, a stone of the ground here and there.
	if (path_wide > 0.0) {
		float ragged = (noise2(p * 0.7) - 0.5) * 1.5 + (noise2(p * 3.1) - 0.5) * 0.5;
		float wt = 1.0 - smoothstep(path_wide - 1.0, path_wide + 1.5, abs(UV2.x) + ragged);
		wt *= 0.62 + 0.38 * noise2(p * 0.13 + 5.0);
		wt = height_blend(rh.g, 0.55, wt * 0.95);
		vec2 uv_t = UV2 / path_size;
		vec3 a_t = grade(texture(path_albedo, uv_t).rgb, path_tint, path_desat);
		vec2 n_t = texture(path_normal, uv_t).xy;
		alb = mix(alb, a_t, wt);
		nrm = mix(nrm, vec3(1.0 - n_t.y, 1.0 - n_t.x, 1.0), wt);
		rh = mix(rh, vec2(0.93, 0.35), wt);
	}

	// Rock on the slopes and the hills.
	float steep = smoothstep(slope_start, slope_full, v_wnormal.y);
	float ws = clamp(max(steep, COLOR.b), 0.0, 1.0);
	ws = height_blend(rh.g, rh_s.g, ws);
	alb = mix(alb, a_s, ws);
	nrm = mix(nrm, n_s, ws);
	rh = mix(rh, rh_s, ws);

	// The base photo seen from far away: a slow wash that breaks up repeats.
	vec3 far = textureLod(base_albedo, p / (base_size * 11.0), 3.0).rgb;
	vec3 avg = textureLod(base_albedo, vec2(0.5), 10.0).rgb;
	float wash = dot(far, vec3(0.333)) / max(dot(avg, vec3(0.333)), 1e-3);
	alb *= mix(1.0, wash, macro) * COLOR.r * albedo_scale;
	float tone = noise2(p * 0.052 + 31.0) * 0.6 + noise2(p * 0.17 + 7.0) * 0.27 + noise2(p * 0.61) * 0.13;
	alb *= mix(tone_a, tone_b, smoothstep(0.34, 0.66, tone + (rh.g - 0.5) * 0.16));

	float rough = rh.r;
	float metal = 0.0;
	vec3 glow = vec3(0.0);

	if (paving > 0) {
		float px = max(fwidth(p.x), fwidth(p.y));
		float cell = paving == 1 ? 3.4 : 5.1;
		vec2 g = p / cell;
		vec2 id = floor(g);
		// Slabs laid in a bond, each a shade of its own.
		g.x += mod(id.y, 2.0) * 0.5;
		id = floor(g);
		vec2 e = (0.5 - abs(fract(g) - 0.5)) * cell;
		float seam = line(min(e.x, e.y), 0.07, px);
		float shade = 0.86 + 0.24 * hash2(id) + 0.1 * step(0.82, hash2(id + 3.7));
		alb = mix(alb, vec3(dot(alb, vec3(0.333))), 0.35) * shade;
		alb *= 1.0 - 0.6 * seam;
		rough = mix(rough * mix(0.8, 1.0, hash2(id + 1.3)), 0.95, seam);
		nrm = mix(nrm, vec3(0.5, 0.5, 1.0), 0.55);
		// Painted lines, worn through in places.
		float worn = smoothstep(0.25, 0.55, noise2(p * 1.9) * 0.6 + noise2(p * 7.0) * 0.4);
		vec3 paint = paving == 1 ? vec3(0.62, 0.44, 0.13) : vec3(0.5, 0.6, 0.66);
		float r = length(p - vec2(0.0, 0.0));
		float mark = 0.0;
		if (paving == 1) {
			vec2 q = abs(p);
			mark = max(line(q.y - 21.5, 0.26, px), line(q.y - 22.4, 0.12, px));
			mark = max(mark, line(q.x - 27.5, 0.26, px));
			mark *= step(q.x, 27.63) * step(q.y, 22.46);
			float inlay = max(line(r - 12.0, 0.5, px), line(r - 7.4, 0.2, px));
			alb *= 1.0 + 0.32 * inlay;
		} else if (paving == 2) {
			mark = max(line(r - 14.0, 0.32, px), line(r - 13.3, 0.12, px));
			float a = atan(p.y, p.x);
			mark = max(mark, line(r - 17.0, 1.2, px) * step(0.5, fract(a * 24.0 / 6.2831853)));
			mark = max(mark, line(abs(p.x) - 30.0, 0.3, px));
		}
		alb = mix(alb, paint, mark * worn * 0.75);
	}

	float ember = 0.0;
	if (lava > 0.0) {
		vec2 q = p * 0.16;
		q += 0.7 * vec2(noise2(p * 0.23 + 4.0), noise2(p * 0.23 + 19.0));
		float n1 = abs(noise2(q) - 0.5);
		float n2 = abs(noise2(q * 2.7 + 7.0) - 0.5);
		float out_there = smoothstep(1.0, 1.55, length(p / lava_from));
		float open = 0.001 + 0.058 * out_there;
		float river = smoothstep(open, open * 0.35, n1) * out_there;
		float vein = smoothstep(0.03, 0.004, n2) * smoothstep(0.22, 0.06, n1) * (0.12 + 0.88 * out_there);
		float flow = 0.65 + 0.35 * noise2(p * 0.9 + vec2(TIME * 0.35, -TIME * 0.22));
		ember = clamp(river + vein * 0.75, 0.0, 1.0);
		vec3 hot = mix(vec3(1.0, 0.16, 0.02), vec3(1.0, 0.55, 0.14), river * flow);
		glow = hot * ember * flow * 2.2 * lava;
		glow += vec3(1.0, 0.2, 0.03) * smoothstep(0.2, 0.0, n1) * 0.10 * out_there * lava;
		alb *= 1.0 - 0.7 * ember;
	}

	if (feet_wide > 0.0) {
		vec2 fuv = p / feet_wide + 0.5;
		if (all(greaterThan(fuv, vec2(0.0))) && all(lessThan(fuv, vec2(1.0)))) {
			vec2 ft = texture(feet, fuv).rg;
			// What has gathered: thick at the foot, ragged where it runs out.
			float gather = ft.g * 1.5 + (noise2(p * 1.7) - 0.5) * 0.34 + (noise2(p * 6.3) - 0.5) * 0.22;
			gather = smoothstep(0.22, 0.72, gather) * drift_most;
			float grain = 0.86 + 0.28 * noise2(p * 23.0);
			alb = mix(alb, dot(alb, vec3(0.3333)) * drift * grain, gather);
			rough = mix(rough, 0.96, gather);
			// (a bank has a slope, and lies over the cracks)
			vec2 one = vec2(1.0 / 256.0, 0.0);
			float bx = texture(feet, fuv + one.xy).g - texture(feet, fuv - one.xy).g;
			float bz = texture(feet, fuv + one.yx).g - texture(feet, fuv - one.yx).g;
			nrm = mix(nrm, vec3(0.5, 0.5, 1.0), gather * 0.6);
			nrm.xy += vec2(-bx, bz) * 0.9 * gather;
			// The shade under it: deep at the edge, gone a step away.
			float shade = ft.r * 0.62 + ft.g * 0.38;
			alb *= 1.0 - 0.62 * smoothstep(0.02, 0.62, shade);
		}
	}

	float bog = 0.0;
	float pool = 0.0;
	float shore = 0.0;
	float shine = 0.0;
	if (slough_at.w > 0.0) {
		vec2 off = vec2(noise2(p * 0.8 + 3.0) + 0.6 * noise2(p * 2.1) + 0.3 * noise2(p * 5.3), noise2(p * 0.8 + 21.0) + 0.6 * noise2(p * 2.1 + 11.0) + 0.3 * noise2(p * 5.3 + 7.0)) - 0.95;
		float m = texture(slough, (p + off * 0.8 - slough_at.xy) / slough_at.zw).r;
		vec2 water = texture(slough, (p - slough_at.xy) / slough_at.zw).gb;
		if (water.y > 0.0) {
			float over = v_world.y - (water.x * 2.0 - 2.0) - 0.09 * noise2(p * 2.3) - 0.04 * noise2(p * 8.0);
			shore = (1.0 - smoothstep(-0.02, 0.13, over)) * smoothstep(0.1, 0.75, water.y) * (1.0 - wall);
		}
		// (it thins out into clods: what stands up of the ground is clear of it first)
		float clods = (noise2(p * 7.0) - 0.5) * 0.22 + (noise2(p * 17.0) - 0.5) * 0.14 + (0.5 - rh.g) * 0.25;
		bog = smoothstep(0.30, 0.58, m + clods * (1.0 - smoothstep(0.6, 0.95, m))) * (1.0 - wall);
		if (bog > 0.0) {
			// Trodden to a pulp: ruts, clods, and water in whatever lies low.
			mat2 about = mat2(vec2(0.83, 0.56), vec2(-0.56, 0.83));
			vec2 uv = about * p / 3.2;
			vec3 a = texture(path_albedo, uv).rgb;
			vec2 n = transpose(about) * (texture(path_normal, uv).xy * 2.0 - 1.0);
			vec3 e = vec3(0.07, 0.0, 0.0);
			float h = noise2(p * 2.7) * 0.6 + noise2(p * 6.7) * 0.4;
			float hx = noise2((p + e.xy) * 2.7) * 0.6 + noise2((p + e.xy) * 6.7) * 0.4 - h;
			float hz = noise2((p + e.yx) * 2.7) * 0.6 + noise2((p + e.yx) * 6.7) * 0.4 - h;
			h += (dot(a, vec3(0.333)) - 0.25) * 0.5;
			// (none on the side of a hole or where the mud thins out: it draws back there, with an edge)
			float lies = h + 0.5 - 0.5 * smoothstep(0.50, 0.75, m) * smoothstep(0.93, 0.99, v_wnormal.y);
			pool = smoothstep(0.48, 0.39, lies);
			// (thin along its edge, and not the same sky in all of them)
			shine = smoothstep(0.47, 0.33, lies) * (0.3 + 0.7 * smoothstep(0.2, 0.7, noise2(p * 0.9 + 5.0)));
			vec3 pulp = grade(a, vec3(0.86, 0.66, 0.44), 0.92) * (0.34 + 0.62 * h) * albedo_scale;
			pulp *= 1.0 - 0.45 * smoothstep(0.52, 0.45, h) * (1.0 - pool);          // (wet through round the water)
			alb = mix(alb, mix(pulp, vec3(0.066, 0.054, 0.040), pool), bog);
			vec2 lumps = vec2(-hx, hz) * 1.35 + n * 0.75;
			// (the clods lie flat before the water begins, or their edges glitter)
			nrm = mix(nrm, vec3(0.5 + lumps * (1.0 - smoothstep(0.53, 0.45, lies)), 1.0), bog);
			rough = mix(rough, mix(0.72, 0.25, pool), bog);
		}
	}

	if (scars_wide > 0.0) {
		vec2 suv = p / scars_wide + 0.5;
		if (all(greaterThan(suv, vec2(0.0))) && all(lessThan(suv, vec2(1.0)))) {
			vec4 sc = texture(scars, suv);
			float one = 1.0 / 1024.0;
			float hx = texture(scars, suv + vec2(one, 0.0)).g - texture(scars, suv - vec2(one, 0.0)).g;
			float hz = texture(scars, suv + vec2(0.0, one)).g - texture(scars, suv - vec2(0.0, one)).g;
			float grit = 0.65 + 0.7 * noise2(p * 9.0);
			float hard = paving > 0 ? 0.25 : 1.0;      // stone takes the burn, not the hole
			alb = mix(alb, earth * (0.5 + 0.6 * dot(alb, vec3(0.333)) / 0.3) * grit, sc.b * 0.55 * hard);
			alb *= 1.0 - 0.3 * clamp((0.5 - sc.g) * 2.0, 0.0, 1.0) * hard;
			// Soot lies on the ground's own colour: its grain and its stones show
			// through, and only the middle of a fresh burn is black.
			float burn = clamp(sc.r * (0.55 + 0.75 * noise2(p * 4.3)) * (0.7 + 0.5 * grit), 0.0, 1.0);
			alb = mix(alb, alb * vec3(0.30, 0.28, 0.27) + vec3(0.004), burn);
			alb = mix(alb, vec3(0.018, 0.016, 0.015), smoothstep(0.55, 1.0, burn) * 0.7);
			rough = mix(rough, 1.0, burn);
			nrm.xy += vec2(-hx, hz) * 2.0 * hard;
			glow *= 1.0 - burn * 0.5;
		}
	}

	float soaked = wet;
	if (mire > 0.0) {
		// Low spots hold the water; what stands up a little has a skin on it.
		float low = 1.0 - smoothstep(0.25, 0.75, rh.g);
		float sheen = smoothstep(0.35, 0.7, noise2(p * 0.42 + 13.0) * 0.6 + noise2(p * 1.6 + 3.0) * 0.4);
		soaked = (1.0 - bog) * mire * clamp(0.15 + 0.35 * low * sheen + 0.35 * sheen, 0.0, 1.0) * (1.0 - 0.6 * wall);
		nrm = mix(nrm, vec3(0.5, 0.5, 1.0), 0.45 * low * sheen * (1.0 - bog));
	}
	ALBEDO = alb * (1.0 - 0.3 * soaked) * (1.0 - 0.45 * shore);
	ROUGHNESS = mire > 0.0 ? mix(mix(max(mix(rough, rough * 0.4, soaked), 0.5), rough, bog), 0.58, shore) : mix(rough, rough * 0.3, soaked);
	SPECULAR = mire > 0.0 ? mix(mix(0.15, mix(0.2, 0.17 + 0.09 * shine, pool), bog), 0.2, shore) : 0.35;
	EMISSION = glow;
	if (pool > 0.0) {
		NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz, pool * bog));      // (water is level, whatever it lies on)
	}
	NORMAL_MAP = clamp(nrm, 0.0, 1.0);
	NORMAL_MAP_DEPTH = normal_strength * (mire > 0.0 ? 0.7 : 1.0);
}
