shader_type canvas_item;
render_mode unshaded, blend_disabled;
// A sheet of paper that has been in a trench (RunPage draws what is written on
// it, `ink`): fibres and stains, folds with the paper worn through on them, a
// corner that lay in the water, thumbs and mud. All lengths are the sheet's
// own units. bare: no paper, only the chalk.

uniform sampler2D ink : filter_linear_mipmap;
uniform sampler2D grime : repeat_enable, filter_linear_mipmap;
uniform vec2 size = vec2(900.0, 620.0);
uniform vec3 paper = vec3(0.8);
uniform int tool = 0;              // 0 pencil, 1 pen, 2 typewriter, 3 chalk
uniform bool bare = false;
uniform vec2 folds[4];             // x: a fold from top to bottom there (0 to 1), y: one across
uniform vec3 wet = vec3(-9.0);     // the corner it goes out from (0 to 1), and how far
uniform float muddy = 0.4;
uniform float crumpled = 0.2;
uniform vec4 torn = vec4(0.0);     // left, top, right, bottom
uniform vec4 thumbs[4];            // where, which way, how strong
uniform float fold_in = 0.0;       // -1, 1: that side goes down into the fold of a book
uniform vec4 words[12];             // where something stands: the middle, and half as big
uniform bool holes = false;        // the head of a pad, for its wire
uniform float washed = 0.0;        // rain has had what stood there
uniform float cloth = 0.0;         // linen behind it
uniform vec2 nail = vec2(-1.0);    // a nail went through it there (0 to 1)
uniform float seed = 0.0;

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1030));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
float cloud(vec2 p) {
	float s = 0.0;
	float a = 0.5;
	for (int i = 0; i < 5; i++) {
		s += a * noise(p);
		p = mat2(vec2(1.6, 1.2), vec2(-1.2, 1.6)) * p + 7.3;
		a *= 0.5;
	}
	return s / 0.97;
}
// Creases: the edges between the patches a crushed sheet falls into, and which way each lies.
vec2 crease(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float a = 9.0;
	float b = 9.0;
	float lies = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			vec2 o = vec2(hash(i + g), hash(i + g + 41.7));
			float d = length(g + o - f);
			if (d < a) {
				b = a;
				a = d;
				lies = hash(i + g + 17.1);
			} else if (d < b) {
				b = d;
			}
		}
	}
	return vec2(b - a, lies);
}
// A drop of mud here and there: bigger ones are rarer.
float drops(vec2 p, float odds) {
	vec2 i = floor(p);
	float s = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = i + vec2(float(x), float(y));
			float r = hash(g + 3.7);
			if (r > odds) {
				continue;
			}
			vec2 at = g + vec2(hash(g), hash(g + 9.1));
			vec2 d = p - at;
			float turn = hash(g + 5.0) * 6.283;
			d = mat2(vec2(cos(turn), -sin(turn)), vec2(sin(turn), cos(turn))) * d;
			d.y *= d.y > 0.0 ? 0.62 + 0.38 * hash(g + 6.0) : 1.0;
			float big = 0.04 + 0.23 * pow(hash(g + 1.3), 5.0);
			s = max(s, smoothstep(big, big * 0.55, length(d) + (noise(p * 7.0 + 3.0) - 0.5) * big * 0.9 + (noise(p * 21.0) - 0.5) * big * 0.35));
		}
	}
	return s;
}
// How thick the mud lies: wiped across from the edges, and what has dripped on it.
float clay(vec2 q, float out_, float free) {
	vec2 a = q + (vec2(noise(q / 70.0), noise(q / 70.0 + 31.0)) - 0.5) * 70.0;
	float m = cloud(vec2(a.x / 120.0, a.y / 74.0)) * 0.70 + cloud(a / 26.0) * 0.30;
	float wiped = m + out_ * 0.30 + muddy * 0.24 - 0.10;
	float thick = smoothstep(0.80, 0.94, wiped) * (0.55 + 0.45 * noise(vec2(a.x / 9.0, a.y / 60.0)));
	float s = max(drops(q / 150.0 + 3.0, muddy * 0.34), 0.8 * drops(q / 58.0 + 11.0, muddy * 0.13));
	return max(thick, s) * free;
}
vec4 read(vec2 uv, float blur) {
	vec4 c = textureLod(ink, uv, blur);
	return vec4(c.rgb / max(c.a, 0.001), c.a);
}

void fragment() {
	vec2 u = UV * size;
	vec2 q = u + seed * 131.0;
	vec4 g1 = texture(grime, q / 640.0);
	vec4 g2 = texture(grime, q.yx / 210.0 + 0.37);
	float mean = dot(textureLod(grime, vec2(0.5), 10.0).rgb, vec3(0.333));
	float dirt = dot(g1.rgb, vec3(0.333)) / mean;
	float fine = dot(g2.rgb, vec3(0.333)) / mean;
	float tooth = noise(q * 0.95) * 0.55 + noise(q * 2.3) * 0.45;

	// How deep in the water it lay: 1 in it, and the line that left.
	float w = 0.0;
	float tide = 0.0;
	if (wet.z > 0.0 && !bare) {
		vec2 d = (UV - wet.xy) * size / max(size.x, size.y);
		float far = length(d) / wet.z + (cloud(q / 150.0) - 0.5) * 0.95 + (cloud(q / 34.0) - 0.5) * 0.16;
		w = smoothstep(1.02, 0.94, far);
		tide = smoothstep(0.86, 0.985, far) * smoothstep(1.03, 1.0, far);
		tide += 0.5 * smoothstep(0.56, 0.625, far) * smoothstep(0.65, 0.632, far);
	}

	// What is written: a ragged edge for whatever it is written with, and it runs where it was wet.
	vec2 wob = vec2(noise(q * 0.6), noise(q * 0.6 + 71.0)) - 0.5;
	float rough = tool == 3 ? 2.6 : (tool == 0 ? 0.9 : 0.7);
	vec2 at = UV + wob * rough / size;
	vec4 i = read(at, 0.0);
	float line = i.a;
	if (tool == 0) {
		line *= mix(0.42, 1.0, smoothstep(0.30, 0.62, tooth + 0.10));
		line *= 0.86 + 0.14 * noise(q * 0.03);
	} else if (tool == 1) {
		vec4 soft = read(at, 2.2);
		line = max(line * (0.84 + 0.16 * noise(q * 0.045)), soft.a * 0.30);
		i.rgb = mix(soft.rgb, i.rgb, step(0.02, i.a));
	} else if (tool == 2) {
		float bald = smoothstep(0.22, 0.50, noise(q * 0.55) * 0.5 + noise(q * 0.16) * 0.5 + 0.12);
		line *= mix(0.35, 1.0, bald) * (0.8 + 0.2 * tooth);
		line = max(line, read(at, 2.0).a * 0.12);
	} else {
		float grain = noise(vec2(u.x * 0.55, u.y * 0.09) + seed) * 0.45 + tooth * 0.55;
		line *= smoothstep(0.24, 0.52, grain + 0.10 * noise(q * 0.02));
		line = max(line, read(at, 3.4).a * 0.16 * smoothstep(0.3, 0.7, grain));
	}
	if (w > 0.0) {
		vec4 run = read(UV + (wob * 9.0 - vec2(0.0, 3.0)) / size, 3.6);
		vec4 far = read(UV - vec2(0.0, 11.0) / size, 4.6);
		float k = tool == 2 ? 0.35 : (tool == 0 ? 0.55 : 1.0);
		line = mix(line, max(line * 0.80, max(run.a * 0.75, far.a * 0.42) * k), w);
	}
	if (washed > 0.0) {
		float ran = 0.0;
		for (int n = 0; n < 16; n++) {
			float k = float(n) / 15.0;
			vec2 o = vec2((noise(q * 0.05 + float(n) * 3.1) - 0.5) * 24.0, (k * k) * -58.0 * (0.4 + noise(vec2(q.x * 0.045, 2.0))) + (hash(vec2(float(n), 4.0)) - 0.5) * 11.0);
			ran += read(UV + o / size, 3.4).a * (1.0 - 0.7 * k);
		}
		line = clamp(ran / 16.0 * 1.9, 0.0, 0.62) * (0.55 + 0.7 * cloud(q / 70.0));
		i.rgb = mix(vec3(0.17, 0.21, 0.36), vec3(0.24, 0.21, 0.30), noise(q / 120.0));
	}
	if (bare) {
		COLOR = vec4(mix(vec3(1.0), i.rgb, step(0.004, i.a)), clamp(line, 0.0, 1.0) * 0.96);
		if (i.a <= 0.004) {
			vec4 s = read(at, 4.0);
			COLOR.rgb = s.a > 0.0005 ? s.rgb : vec3(0.93);
		}
	} else {
		// The paper.
		float fibre = noise(vec2(q.x * 0.10 + noise(q * 0.02) * 8.0, q.y * 1.4)) * 0.5 + noise(vec2(q.x * 1.3, q.y * 0.12 + noise(q * 0.03 + 5.0) * 7.0)) * 0.5;
		vec3 c = paper * (0.968 + 0.064 * fibre) * (0.97 + 0.06 * tooth);
		c *= mix(vec3(1.0), vec3(0.94, 0.89, 0.78), smoothstep(0.35, 0.80, cloud(q / 260.0)));
		c *= mix(1.0, clamp(dirt, 0.72, 1.12), 0.46);
		c *= mix(1.0, clamp(fine, 0.80, 1.06), 0.34);
		// (spots, brown at the edges)
		c = mix(c, c * vec3(0.80, 0.66, 0.46), 0.55 * drops(q / 46.0, 0.10));
		// crushed, and pulled flat again
		vec2 k1 = crease(q / 170.0 + wob * 0.03);
		vec2 k2 = crease(q / 74.0 + 5.0 + wob * 0.05);
		float shade = (k1.y - 0.5) * 0.10 + (k2.y - 0.5) * 0.06;
		float ridge = smoothstep(0.050, 0.0, k1.x) + 0.6 * smoothstep(0.055, 0.0, k2.x);
		c *= 1.0 + crumpled * shade * 1.6;
		c = mix(c, c * 0.74, crumpled * ridge * 0.60 * smoothstep(0.25, 0.7, noise(q * 0.05)));
		line *= 1.0 - crumpled * 0.45 * smoothstep(0.030, 0.0, k1.x) * smoothstep(0.4, 0.8, noise(q * 0.11));
		// folded
		float worn = 0.0;
		float crossed = 0.0;
		for (int n = 0; n < 4; n++) {
			for (int a = 0; a < 2; a++) {
				float f = a == 0 ? folds[n].x : folds[n].y;
				if (f <= 0.0) {
					continue;
				}
				float s = (a == 0 ? u.x : u.y) - f * (a == 0 ? size.x : size.y) + (cloud(q / 90.0) - 0.5) * 5.0;
				float along = a == 0 ? q.y : q.x;
				c *= 1.0 + 0.10 * sign(s) * exp(-abs(s) / 30.0);
				c = mix(c, c * vec3(0.62, 0.57, 0.50), 0.55 * exp(-abs(s) / 5.0) * (0.5 + 0.6 * noise(vec2(along * 0.04, 3.0))));
				float rub = smoothstep(2.4, 0.4, abs(s)) * smoothstep(0.42, 0.62, noise(vec2(along * 0.06, 9.0 + float(n))) * 0.6 + tooth * 0.4);
				worn = max(worn, rub);
				crossed += exp(-abs(s) / 9.0);
			}
		}
		// in the water
		vec3 soaked = c * vec3(0.70, 0.63, 0.51);
		c = mix(c, soaked * (0.92 + 0.16 * cloud(q / 60.0)), w * 0.62);
		c = mix(c, c * vec3(0.56, 0.44, 0.29), clamp(tide, 0.0, 1.0) * 0.62);
		// what is written
		vec3 tint = i.rgb;
		if (tool == 1) {
			tint = mix(tint, vec3(0.16, 0.20, 0.36), w * 0.55);
		} else if (tool == 0) {
			tint = mix(tint, i.r > i.g + 0.03 ? vec3(0.34, 0.12, 0.46) : tint, w * 0.8);
		}
		c = mix(c, mix(tint, c * tint * 1.6, tool == 0 ? 0.25 : 0.12), clamp(line, 0.0, 1.0) * (tool == 0 ? 0.92 : 0.96));
		c = mix(c, paper * 1.10, worn * 0.72);
		if (cloth > 0.0) {
			// (the paper is gone along the folds, and the weave of the linen lies open)
			float weave = 0.5 + 0.25 * sin(u.x * 2.1 + 1.6 * noise(q * 0.09)) + 0.25 * sin(u.y * 2.1 + 1.6 * noise(q.yx * 0.09));
			c *= 0.955 + 0.075 * weave;
			vec3 linen = vec3(0.60, 0.54, 0.42) * (0.62 + 0.62 * weave);
			float gap = smoothstep(0.60, 0.80, crossed * (0.62 + 0.55 * noise(q * 0.11)) + 0.12 * tooth);
			c = mix(c, linen, gap * cloth);
			c *= 1.0 - 0.30 * smoothstep(0.42, 0.60, crossed) * (1.0 - gap);
		}
		// thumbs
		for (int n = 0; n < 4; n++) {
			vec4 t = thumbs[n];
			if (t.w <= 0.0) {
				continue;
			}
			vec2 d = u - t.xy;
			d = mat2(vec2(cos(t.z), -sin(t.z)), vec2(sin(t.z), cos(t.z))) * d;
			vec2 e = d / vec2(33.0, 47.0);
			float r = length(e) + (noise(q * 0.07) - 0.5) * 0.35;
			vec2 z = d + (vec2(noise(d * 0.05 + seed), noise(d * 0.05 + 40.0)) - 0.5) * 16.0 + vec2(0.0, 9.0);
			float skin = 0.5 + 0.5 * sin(length(z * vec2(1.0, 0.72)) * 2.1);
			float hold = smoothstep(1.0, 0.72, r) * mix(0.42, 1.0, smoothstep(0.25, 0.75, skin)) * smoothstep(0.30, 0.62, noise(q * 0.10) * 0.6 + tooth * 0.4);
			float slid = smoothstep(1.0, 0.3, length((d - vec2(0.0, 40.0)) / vec2(26.0, 58.0))) * noise(vec2(d.x * 0.35, d.y * 0.03)) * 0.55;
			c = mix(c, vec3(0.23, 0.185, 0.135), clamp(max(hold * 0.85, slid), 0.0, 1.0) * t.w);
		}
		// the fold of a book, and the side that gets thumbed
		if (fold_in != 0.0) {
			float d = fold_in < 0.0 ? u.x : size.x - u.x;
			c *= mix(0.42, 1.0, smoothstep(-20.0, 120.0, d));
			c *= mix(1.0, 0.86, smoothstep(90.0, 0.0, size.x - d) * (0.4 + dirt * 0.5));
		}
		// mud: more of it towards the edges, and none all over the words
		float in_ = min(min(u.x, size.x - u.x), min(u.y, size.y - u.y));
		float out_ = smoothstep(120.0, 0.0, in_) * smoothstep(0.30, 0.62, cloud(q / 330.0));
		float free = 1.0;
		for (int n = 0; n < 12; n++) {
			vec2 d = abs(u - words[n].xy) - words[n].zw;
			free = min(free, smoothstep(10.0, 34.0, length(max(d, vec2(0.0))) + noise(q / 24.0) * 10.0 - 5.0));
		}
		float m = clay(q, out_, free);
		float up = clay(q + vec2(-1.6, -1.8), out_, free);
		float film = smoothstep(0.50, 0.80, cloud(q / 96.0) + out_ * 0.30 + muddy * 0.08) * muddy * mix(0.45, 1.0, free);
		vec3 mud = mix(vec3(0.36, 0.285, 0.195), vec3(0.225, 0.175, 0.12), smoothstep(0.35, 0.7, cloud(q / 17.0)));
		c = mix(c, c * vec3(0.74, 0.62, 0.46), film * 0.8);
		mud *= 0.80 + 0.36 * tooth + clamp((m - up) * 1.6, -0.35, 0.5);
		c = mix(c, mud, smoothstep(0.06, 0.42, m) * 0.95);
		c *= mix(1.0, 0.80, smoothstep(26.0, 0.0, in_));
		// torn: the edge is ragged, and pale where it came apart
		float edge = 1e4;
		float pale = 0.0;
		for (int n = 0; n < 4; n++) {
			float d = n == 0 ? u.x : (n == 1 ? u.y : (n == 2 ? size.x - u.x : size.y - u.y));
			float along = n == 0 || n == 2 ? q.y : q.x;
			float how = torn[n];
			float z = how * (noise(vec2(along / 95.0, float(n) * 7.0 + seed)) * 2.4 + noise(vec2(along / 31.0, float(n) * 5.0 + seed)) * 0.9 + noise(vec2(along / 8.0, float(n) * 3.0)) * 0.24 - 0.9) + min(how, 3.0) * 0.5 * tooth;
			d -= max(z, 0.0);
			if (how > 2.0) {
				pale = max(pale, smoothstep(7.0 + how * 0.5 * noise(vec2(along / 14.0, 2.0)), 1.0, d));
			}
			edge = min(edge, d);
		}
		c = mix(c, min(paper * 1.30, vec3(0.88)) * (0.86 + 0.2 * tooth), pale * 0.75);
		float alpha = smoothstep(0.0, 1.3, edge);
		if (holes) {
			vec2 h = vec2(mod(u.x - 37.0 + 18.75, 37.5) - 18.75, u.y - 25.0);
			alpha *= smoothstep(6.6, 7.8, length(h));
		}
		if (nail.x >= 0.0) {
			vec2 d = u - nail * size;
			float r = length(d) + (noise(q * 0.25) - 0.5) * 3.0;
			float slit = abs(d.x + (noise(vec2(u.y * 0.12, 1.0)) - 0.5) * 7.0) + smoothstep(0.0, -34.0, d.y) * 5.0 + step(0.0, d.y) * 9.0;
			c = mix(c, vec3(0.30, 0.16, 0.08), 0.65 * smoothstep(17.0, 5.0, r) * (0.5 + 0.6 * tooth));
			alpha *= smoothstep(4.0, 5.4, r) * (d.y > -34.0 && d.y < 0.0 ? smoothstep(0.8, 2.0, slit) : 1.0);
		}
		COLOR = vec4(c, alpha);
	}
}
