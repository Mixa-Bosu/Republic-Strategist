class_name RoomScreens
extends RefCounted
## The war room's screens, glass panes, holograms and light panels, styled
## off Casper's reference pictures (Dec 20, round 3: holograms, glass,
## schematics, visors, screens, panels and targeting, from the Clone Wars and
## the films). RoomDressing places them.

const BLUE := Color(0.35, 0.75, 1.0)
const HOLO := Color(0.42, 0.74, 1.0)

## Console screens (one shader, picked by mode):
## 0 readout: Aurebesh text that rolls on, a scope trace and a bar graph.
## 1 radar: the Clone Wars green sweep with range rings and blips.
## 2 bars: the pink bar graphs from the Clone Wars' red consoles.
## 3 targeting: an orange wireframe trench running at you, a red aim line
##   and a range counter (the films' targeting computers).
## 4 visor: recon feeds seen through a visor frame (rounded corners, side
##   notches, a tick ladder, readouts); a wide screen shows two feeds.
## 5 CRT: a red tube with a yellow wireframe droid tri-fighter turning on it.
const SCREEN_SHADER := """
shader_type spatial;
render_mode unshaded;
uniform vec4 tint : source_color = vec4(0.35, 0.75, 1.0, 1.0);
uniform vec4 accent : source_color = vec4(1.0, 0.25, 0.2, 1.0);
uniform float seed = 0.0;
uniform int mode = 0;
uniform float aspect = 2.0;
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
// One of the ship's own letters (v0.81: drawn strokes, they were 3x5 blocks)
// out of assets/ship/letters.png; c runs one unit a letter.
uniform sampler2D letters : filter_linear_mipmap;
float glyph(vec2 c, float id) {
	id = mod(floor(id), 40.0);
	vec2 f = fract(c);
	f.y = 1.0 - f.y;
	return textureGrad(letters, (vec2(mod(id, 8.0), floor(id / 8.0)) + f) / vec2(8.0, 5.0), dFdx(c) / vec2(8.0, 5.0), dFdy(c) / vec2(8.0, 5.0)).r * 1.25;
}
float box(vec2 uv, vec4 r) { return step(r.x, uv.x) * step(uv.x, r.z) * step(r.y, uv.y) * step(uv.y, r.w); }
float frame(vec2 uv, vec4 r, float w) { return box(uv, r) * (1.0 - box(uv, r + vec4(w, w * 1.8, -w, -w * 1.8))); }
float seg(vec2 p, vec2 a, vec2 b, float w) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
	return smoothstep(w, w * 0.3, length(pa - ba * h));
}
// A seven-segment digit in a cell (f 0..1, y up).
float digit(vec2 f, int n) {
	int segs[10] = int[10](63, 6, 91, 79, 102, 109, 125, 7, 127, 111);
	int s = segs[clamp(n, 0, 9)];
	float v = 0.0;
	if ((s & 1) != 0) v += box(f, vec4(0.24, 0.84, 0.76, 0.92));
	if ((s & 2) != 0) v += box(f, vec4(0.72, 0.52, 0.8, 0.9));
	if ((s & 4) != 0) v += box(f, vec4(0.72, 0.1, 0.8, 0.48));
	if ((s & 8) != 0) v += box(f, vec4(0.24, 0.08, 0.76, 0.16));
	if ((s & 16) != 0) v += box(f, vec4(0.2, 0.1, 0.28, 0.48));
	if ((s & 32) != 0) v += box(f, vec4(0.2, 0.52, 0.28, 0.9));
	if ((s & 64) != 0) v += box(f, vec4(0.24, 0.46, 0.76, 0.54));
	return min(v, 1.0);
}
// A number in the box r (x0, y0, x1, y1), n digits wide.
float number(vec2 uv, vec4 r, float value, float n) {
	if (box(uv, r) == 0.0) return 0.0;
	vec2 c = vec2((uv.x - r.x) / (r.z - r.x) * n, (uv.y - r.y) / (r.w - r.y));
	float i = floor(c.x);
	int d = int(mod(floor(value / pow(10.0, n - 1.0 - i)), 10.0));
	return digit(vec2(fract(c.x), c.y), d);
}
float text(vec2 uv, vec4 r, float n, float id) {
	if (box(uv, r) == 0.0) return 0.0;
	vec2 c = vec2((uv.x - r.x) / (r.z - r.x) * n, (uv.y - r.y) / (r.w - r.y));
	return glyph(c, floor(c.x) + id);
}

float readout(vec2 uv, float t) {
	float v = 0.05;
	v += box(uv, vec4(0.02, 0.86, 0.98, 0.95)) * 0.16;
	v += text(uv, vec4(0.04, 0.875, 0.55, 0.935), 15.0, seed * 13.0) * 0.85;
	v += box(uv, vec4(0.9, 0.885, 0.95, 0.925)) * step(0.5, fract(t * 0.8)) * 0.9;
	vec4 L = vec4(0.03, 0.06, 0.42, 0.82);
	v += frame(uv, L, 0.004) * 0.7;
	if (box(uv, L + vec4(0.015, 0.02, -0.015, -0.02)) > 0.0) {
		vec2 c = vec2((uv.x - L.x - 0.015) / (L.z - L.x - 0.03) * 10.0, (uv.y - L.y - 0.02) / (L.w - L.y - 0.04) * 9.0);
		vec2 cell = floor(c);
		float roll = floor(t * 0.9);
		float len = 2.0 + floor(hash(vec2(cell.y + roll, seed)) * 8.0);
		v += glyph(c, hash(cell + vec2(0.0, roll)) * 50.0) * step(cell.x, len) * 0.75;
	}
	vec4 R1 = vec4(0.46, 0.46, 0.97, 0.82);
	v += frame(uv, R1, 0.004) * 0.7;
	if (box(uv, R1) > 0.0) {
		vec2 q = (uv - R1.xy) / (R1.zw - R1.xy);
		v += (step(0.97, fract(q.x * 8.0)) + step(0.94, fract(q.y * 4.0))) * 0.12;
		float y = 0.5 + 0.3 * sin(q.x * 17.0 + t * 3.0) * sin(q.x * 3.1 - t * 0.7);
		v += smoothstep(0.035, 0.0, abs(q.y - y)) * 0.9;
	}
	vec4 R2 = vec4(0.46, 0.06, 0.97, 0.42);
	v += frame(uv, R2, 0.004) * 0.7;
	if (box(uv, R2) > 0.0) {
		vec2 q = (uv - R2.xy) / (R2.zw - R2.xy);
		float b = floor(q.x * 12.0);
		float h = 0.15 + 0.75 * (0.5 + 0.5 * sin(t * (0.6 + hash(vec2(b, seed)) * 1.5) + b));
		float col = step(0.18, fract(q.x * 12.0)) * step(fract(q.x * 12.0), 0.82);
		v += col * step(q.y, h) * step(0.28, fract(q.y * 10.0)) * 0.65;
	}
	return v;
}

float radar(vec2 uv, float t) {
	vec2 p = (uv - vec2(0.5, 0.56)) * vec2(aspect, 1.0);
	float r = length(p);
	float R = 0.4;
	float v = 0.1 + (step(0.975, fract(uv.x * 18.0)) + step(0.965, fract(uv.y * 11.0))) * 0.07;
	if (r < R) {
		v += 0.1;
		for (int k = 1; k < 4; k++) {
			v += smoothstep(0.006, 0.0, abs(r - R * float(k) / 4.0)) * 0.45;
		}
		v += (smoothstep(0.004, 0.0, abs(p.x)) + smoothstep(0.004, 0.0, abs(p.y))) * 0.35;
		float ang = atan(p.y, p.x);
		float sw = mod(t * 1.5 - ang, 6.2831);
		v += smoothstep(1.6, 0.0, sw) * 0.45 + smoothstep(0.06, 0.0, sw) * 0.7;
		for (int i = 0; i < 5; i++) {
			vec2 b = (vec2(hash(vec2(float(i), seed)), hash(vec2(seed, float(i) + 3.0))) - 0.5) * R * 1.3;
			float ba = mod(t * 1.5 - atan(b.y, b.x), 6.2831);
			v += smoothstep(0.022, 0.0, length(p - b)) * smoothstep(3.5, 0.0, ba) * 1.4;
		}
	}
	v += smoothstep(0.008, 0.0, abs(r - R)) * 0.9;
	float ang2 = atan(p.y, p.x);
	v += step(0.85, fract(ang2 / 6.2831 * 36.0)) * step(abs(r - R - 0.025), 0.014) * 0.6;
	v += text(uv, vec4(0.06, 0.05, 0.5, 0.11), 10.0, seed * 3.0) * 0.6;
	v += number(uv, vec4(0.66, 0.04, 0.94, 0.12), floor(t * 7.0 + seed * 999.0), 5.0) * 0.8;
	return v;
}

float bars(vec2 uv, float t) {
	float v = 0.07;
	vec4 F = vec4(0.04, 0.1, 0.96, 0.9);
	v += frame(uv, F, 0.006) * 0.7;
	// Tall bars on the left, a crowd of thin ones on the right.
	if (box(uv, vec4(0.08, 0.16, 0.3, 0.84)) > 0.0) {
		float q = (uv.x - 0.08) / 0.22 * 5.0;
		float b = floor(q);
		float h = 0.16 + 0.68 * (0.65 + 0.35 * sin(t * 0.7 + b * 1.7 + seed));
		v += step(0.25, fract(q)) * step(fract(q), 0.75) * step(uv.y, h) * 0.75;
	}
	if (box(uv, vec4(0.36, 0.16, 0.92, 0.84)) > 0.0) {
		float q = (uv.x - 0.36) / 0.56 * 40.0;
		float b = floor(q);
		float h = 0.5 + 0.3 * sin(b * 0.45 + t * 2.0) * sin(b * 0.13 - t * 0.6 + seed) + 0.06 * hash(vec2(b, floor(t * 6.0)));
		float col = step(0.3, fract(q)) * step(fract(q), 0.7);
		v += col * step(abs(uv.y - 0.5), abs(h - 0.5) + 0.02) * 0.8;
		v += smoothstep(0.004, 0.0, abs(uv.y - 0.5)) * 0.5;
	}
	v += text(uv, vec4(0.08, 0.86, 0.4, 0.89), 12.0, seed) * 0.5;
	return v;
}

vec3 targeting(vec2 uv, float t) {
	vec2 p = (uv - vec2(0.5, 0.58)) * vec2(aspect, 1.0);
	float W = 0.42 * aspect * 0.5;
	float H = 0.36;
	float o = 0.0;
	float red = 0.0;
	// Frames of the trench running at you: walls and floor, open on top.
	for (int k = 0; k < 7; k++) {
		float z = 7.0 - fract((float(k) + t * 1.1) / 7.0) * 6.2;
		vec2 hs = vec2(W, H) / z;
		vec2 q = abs(p) - hs;
		float fade = smoothstep(7.0, 3.0, z);
		o += smoothstep(0.005, 0.0, abs(max(q.x, q.y))) * step(p.y, hs.y * 0.98) * fade;
	}
	// The trench edges and floor lines to the vanishing point.
	for (int s = -1; s <= 1; s += 2) {
		o += seg(p, vec2(float(s) * W, -H), vec2(0.0), 0.006) + seg(p, vec2(float(s) * W, H), vec2(0.0), 0.006) * 0.8;
		o += seg(p, vec2(float(s) * W * 0.4, -H), vec2(0.0), 0.004) * 0.7;
	}
	// The aim: two red lines closing in, a ring when it's locked.
	float lock = fract(t * 0.12 + seed);
	float gap = 0.18 * (1.0 - smoothstep(0.0, 0.8, lock));
	red += (smoothstep(0.006, 0.0, abs(abs(p.x) - gap)) * step(abs(p.y), 0.32)) * 0.9;
	red += smoothstep(0.007, 0.0, abs(length(p) - 0.07)) * step(0.8, lock) * step(0.5, fract(t * 4.0));
	// The range counter under it.
	vec4 C = vec4(0.38, 0.05, 0.62, 0.15);
	float box_line = frame(uv, C, 0.006);
	float rng = 46350.0 - mod(t * 1400.0 + seed * 777.0, 46000.0);
	red += number(uv, C + vec4(0.02, 0.015, -0.02, -0.015), rng, 5.0) * 1.1 + box_line * 0.8;
	o += text(uv, vec4(0.04, 0.88, 0.3, 0.94), 9.0, seed * 5.0) * 0.6 + text(uv, vec4(0.78, 0.88, 0.96, 0.94), 6.0, seed * 2.0) * 0.6;
	return tint.rgb * (o + 0.04) + accent.rgb * red;
}

// One recon feed seen through a visor frame, in the box r.
vec3 feed(vec2 uv, vec4 r, float t, float id) {
	vec2 lu = (uv - r.xy) / (r.zw - r.xy);
	float asp = aspect * (r.z - r.x) / (r.w - r.y);
	vec2 p = (lu - 0.5) * vec2(asp, 1.0);
	vec2 hs = vec2(0.5 * asp - 0.05, 0.4);
	float rad = 0.12;
	vec2 q = abs(p) - hs + rad;
	float sd = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - rad;
	vec3 col = vec3(0.0);
	if (sd < 0.0) {
		// Night-vision ground under a pale sky, grain, a couple of lights.
		vec2 g = vec2(p.x * 2.5 + t * 0.03 + id * 7.0, p.y * 5.0);
		float n = noise(g * 3.0) * 0.6 + noise(g * 7.0) * 0.3 + noise(g * 15.0) * 0.1;
		float hz = -0.02 + 0.06 * sin(p.x * 3.0 + id * 4.0) + 0.03 * noise(vec2(p.x * 9.0, id));
		float ground = smoothstep(0.01, -0.03, p.y - hz);
		float img = mix(0.38 + 0.2 * p.y, 0.16 + 0.32 * n, ground);
		img += (hash(floor(uv * vec2(420.0, 260.0)) + floor(t * 18.0)) - 0.5) * 0.12;
		for (int i = 0; i < 3; i++) {
			vec2 lp = vec2(sin(t * 0.13 + float(i) * 2.1 + id) * 0.5 * hs.x, hz - 0.05 - 0.08 * hash(vec2(float(i), id)));
			img += smoothstep(0.05, 0.0, length(p - lp)) * 0.9;
		}
		img *= 0.92 + 0.08 * sin(uv.y * 700.0);
		col = tint.rgb * img * 1.1;
		// A target box drifting over the ground, and the crosshair.
		vec2 tb = vec2(0.25 * sin(t * 0.21 + id), hz - 0.08);
		vec2 tq = abs(p - tb) - vec2(0.12, 0.06);
		col += vec3(1.0, 0.55, 0.5) * smoothstep(0.005, 0.0, abs(max(tq.x, tq.y))) * 0.8;
		col += vec3(0.9) * (step(abs(p.x), 0.003) * step(abs(p.y), 0.035) + step(abs(p.y), 0.003) * step(abs(p.x), 0.035)) * 0.7;
		// The tick ladder down the left.
		if (abs(p.x + hs.x - 0.07) < 0.02) {
			col += vec3(0.7, 0.9, 1.0) * step(0.8, fract(p.y * 12.0)) * step(abs(p.y), 0.3) * 0.6;
		}
	}
	col += vec3(0.7, 0.85, 1.0) * smoothstep(0.006, 0.0, abs(sd)) * 0.5;
	// Side notches cutting in at mid height.
	float xin = hs.x - abs(p.x);
	if (xin < 0.16 && abs(p.y) < 0.035 * (1.0 - max(xin, 0.0) / 0.16)) col = vec3(0.0);
	// Readouts: a pill under the frame, red figures over its right corner.
	vec2 pl = p - vec2(0.0, -hs.y - 0.045);
	vec2 pq = abs(pl) - vec2(0.2, 0.02);
	float pill = length(max(pq, 0.0)) - 0.02;
	if (pill < 0.0) col = vec3(0.02, 0.06, 0.08);
	col += vec3(0.6, 0.95, 1.0) * number(lu, vec4(0.5 - 0.17 / asp, 0.01, 0.5 + 0.17 / asp, 0.08), floor(425450.0 + t * 3.0 + id * 1000.0), 6.0) * 0.9;
	col += accent.rgb * number(lu, vec4(0.86, 0.93, 0.95, 0.985), floor(t * 2.0 + id * 300.0), 3.0) * 0.9;
	return col;
}

vec3 crt(vec2 uv, float t) {
	vec2 p = (uv - 0.5) * vec2(aspect, 1.0);
	float vig = 1.0 - smoothstep(0.25, 0.75, length(p * vec2(0.75, 1.0)));
	vec3 col = vec3(0.8, 0.07, 0.04) * (0.35 + 0.65 * vig);
	// A droid tri-fighter turning: the centre ring, three arms and claws.
	float c = cos(t * 0.6 + seed);
	float w = 0.0;
	for (int i = 0; i < 12; i++) {
		float a0 = float(i) / 12.0 * 6.2831;
		float a1 = float(i + 1) / 12.0 * 6.2831;
		w += seg(p, vec2(cos(a0) * c, sin(a0)) * 0.065, vec2(cos(a1) * c, sin(a1)) * 0.065, 0.006);
	}
	for (int k = 0; k < 3; k++) {
		float a = 1.5708 + float(k) * 2.0944;
		vec2 d = vec2(cos(a) * c, sin(a));
		vec2 s = vec2(-sin(a) * c, cos(a));
		vec2 tip = d * 0.3;
		w += seg(p, d * 0.065, tip, 0.006);
		w += seg(p, d * 0.065 + s * 0.02, tip + s * 0.012, 0.004) * 0.7;
		w += seg(p, tip, tip + d * 0.05 + s * 0.04, 0.005) + seg(p, tip, tip + d * 0.05 - s * 0.04, 0.005);
	}
	// Corner brackets and a pinging bar under it.
	vec2 e = abs(p) - vec2(0.36, 0.36);
	w += step(abs(e.x), 0.006) * step(-0.07, e.y) * step(e.y, 0.006) + step(abs(e.y), 0.006) * step(-0.07, e.x) * step(e.x, 0.006);
	col += vec3(1.0, 0.8, 0.2) * min(w, 1.0) * 1.3;
	col *= 0.85 + 0.15 * sin(uv.y * 320.0 - t * 6.0);
	return col;
}

void fragment() {
	vec2 uv = vec2(UV.x, 1.0 - UV.y);
	float t = TIME + seed * 10.0;
	vec3 col;
	if (mode == 1) col = tint.rgb * radar(uv, t);
	else if (mode == 2) col = tint.rgb * bars(uv, t);
	else if (mode == 3) col = targeting(uv, t);
	else if (mode == 4) {
		if (aspect > 3.0) {
			col = feed(uv, vec4(0.0, 0.0, 0.5, 1.0), t, seed) + feed(uv, vec4(0.5, 0.0, 1.0, 1.0), t, seed + 1.0);
		} else {
			col = feed(uv, vec4(0.0, 0.0, 1.0, 1.0), t, seed);
		}
	} else if (mode == 5) col = crt(uv, t);
	else col = tint.rgb * readout(uv, t);
	col += tint.rgb * smoothstep(0.02, 0.0, abs(fract(uv.y + t * 0.15) - 0.5)) * 0.08;
	ALBEDO = col * (0.92 + 0.08 * sin(UV.y * 400.0));
}
"""

## The tactical walls are glass now (Casper's glass pictures: the Clone
## Wars' see-through panes with a bright edge, cyan grid lines and arcs). The
## pane adds light over whatever is behind it. Mode 0: a turning wireframe
## globe with range rings, sweep and blips; mode 1: a Venator's schematic.
const GLASS_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 tint : source_color = vec4(0.35, 0.75, 1.0, 1.0);
uniform vec4 accent : source_color = vec4(1.0, 0.3, 0.25, 1.0);
uniform float seed = 0.0;
uniform int mode = 0;
uniform float aspect = 2.6;
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
uniform sampler2D letters : filter_linear_mipmap;
float glyph(vec2 c, float id) {
	id = mod(floor(id), 40.0);
	vec2 f = fract(c);
	return textureGrad(letters, (vec2(mod(id, 8.0), floor(id / 8.0)) + f) / vec2(8.0, 5.0), dFdx(c) / vec2(8.0, 5.0), dFdy(c) / vec2(8.0, 5.0)).r * 1.25;
}
float seg(vec2 p, vec2 a, vec2 b, float w) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
	return smoothstep(w, w * 0.3, length(pa - ba * h));
}
void fragment() {
	vec2 uv = UV;
	float t = TIME * 0.6 + seed * 7.0;
	vec2 p = (uv - vec2(0.5)) * vec2(aspect, 1.0);
	// The glass itself: a faint fill that brightens towards a glowing edge.
	vec2 e = min(uv, 1.0 - uv) * vec2(aspect, 1.0);
	float ed = min(e.x, e.y);
	float glass = 0.03 + 0.07 * smoothstep(0.18, 0.0, ed) + smoothstep(0.012, 0.0, ed) * 1.2;
	float grid = (step(0.985, fract(uv.x * 32.0)) + step(0.975, fract(uv.y * 14.0))) * 0.07;
	// Sweeping arcs from the lower left, with ticks, and a few long rules.
	vec2 c0 = vec2(-0.55 * aspect, -0.75);
	float rr = length(p - c0);
	float arcs = smoothstep(0.005, 0.0, abs(rr - 1.12)) * 0.5 + smoothstep(0.003, 0.0, abs(rr - 1.2)) * 0.3;
	float aa = atan(p.y - c0.y, p.x - c0.x);
	arcs += step(0.85, fract(aa * 40.0)) * step(abs(rr - 1.16), 0.018) * 0.22;
	arcs += seg(p, vec2(-0.5 * aspect, 0.36), vec2(-0.12 * aspect, 0.36), 0.004) * 0.4;
	arcs += seg(p, vec2(0.12 * aspect, -0.4), vec2(0.46 * aspect, -0.4), 0.004) * 0.4;
	float art = 0.0;
	float r = length(p);
	if (mode == 0) {
		if (r < 0.34) {
			float z = sqrt(0.34 * 0.34 - r * r);
			float lon = atan(p.x, z) + t * 0.4;
			float lat = asin(clamp(p.y / 0.34, -1.0, 1.0));
			art += (step(0.93, fract(lon * 1.9)) + step(0.92, fract(lat * 2.6))) * 0.55 + 0.05;
		}
		art += smoothstep(0.008, 0.0, abs(r - 0.34));
		art += smoothstep(0.005, 0.0, abs(r - 0.42)) * 0.6;
		float ang = atan(p.y, p.x);
		art += step(0.9, fract(ang / 6.2831 * 48.0)) * step(abs(r - 0.445), 0.018) * 0.7;
		art += smoothstep(0.6, 0.0, mod(t * 1.3 - ang, 6.2831)) * step(r, 0.44) * 0.3;
		for (int i = 0; i < 5; i++) {
			vec2 b = vec2(hash(vec2(float(i), seed)) - 0.5, hash(vec2(seed, float(i))) - 0.5) * vec2(aspect * 0.7, 0.75);
			art += smoothstep(0.018, 0.0, length(p - b)) * (0.5 + 0.5 * sin(TIME * 3.0 + float(i)));
		}
	} else {
		// A Venator from above: the dagger hull, spine and trench, ribs,
		// twin bridge towers and three engines; a scan runs nose to tail.
		vec2 q = p * vec2(0.62, 0.95);
		vec2 nose = vec2(-0.5, 0.0);
		vec2 ra = vec2(0.42, -0.24);
		vec2 rb = vec2(0.42, 0.24);
		art += seg(q, nose, ra, 0.007) + seg(q, nose, rb, 0.007) + seg(q, ra, rb, 0.007);
		art += seg(q, nose + vec2(0.06, 0.0), vec2(0.42, 0.0), 0.004) * 0.8;
		art += seg(q, vec2(-0.3, 0.025), vec2(0.42, 0.08), 0.003) * 0.5 + seg(q, vec2(-0.3, -0.025), vec2(0.42, -0.08), 0.003) * 0.5;
		for (int i = 1; i < 8; i++) {
			float x = -0.5 + float(i) * 0.115;
			float w = (x + 0.5) / 0.92 * 0.24;
			art += seg(q, vec2(x, -w), vec2(x, w), 0.003) * 0.35;
		}
		for (int k = 0; k < 2; k++) {
			float y = k == 0 ? -0.07 : 0.07;
			art += seg(q, vec2(0.22, y - 0.03), vec2(0.32, y - 0.03), 0.004) + seg(q, vec2(0.22, y + 0.03), vec2(0.32, y + 0.03), 0.004);
			art += seg(q, vec2(0.22, y - 0.03), vec2(0.22, y + 0.03), 0.004) + seg(q, vec2(0.32, y - 0.03), vec2(0.32, y + 0.03), 0.004);
		}
		for (int k = 0; k < 3; k++) {
			art += smoothstep(0.006, 0.0, abs(length(q - vec2(0.46, -0.12 + float(k) * 0.12)) - 0.035));
		}
		float scan = fract(t * 0.25) * 1.1 - 0.55;
		art += smoothstep(0.03, 0.0, abs(q.x - scan)) * step(abs(q.y), 0.3) * 0.5;
	}
	// Aurebesh down the right, red status blocks top left (they blink).
	float side = 0.0;
	if (uv.x > 0.85 && uv.x < 0.96 && uv.y > 0.14 && uv.y < 0.86) {
		vec2 c = vec2((uv.x - 0.85) / 0.11 * 5.0, (uv.y - 0.14) / 0.72 * 14.0);
		float roll = floor(TIME * 0.7 + seed);
		side = glyph(c, hash(floor(c) + vec2(roll, 0.0)) * 40.0) * step(floor(c.x), 1.0 + floor(hash(vec2(floor(c.y), roll)) * 4.0)) * 0.6;
	}
	float red = 0.0;
	for (int i = 0; i < 4; i++) {
		vec2 o = vec2(0.05, 0.12 + float(i) * 0.06);
		float on = step(0.35, hash(vec2(float(i), floor(TIME * 0.8 + seed))));
		red += step(o.x, uv.x) * step(uv.x, o.x + 0.05 + 0.04 * hash(vec2(float(i), seed))) * step(o.y, 1.0 - uv.y) * step(1.0 - uv.y, o.y + 0.035) * on;
	}
	float flick = 0.94 + 0.06 * sin(TIME * 31.0) * sin(TIME * 5.3);
	ALBEDO = (tint.rgb * (glass + grid + arcs + art + side) + accent.rgb * red * 0.8) * flick;
}
"""

## Holograms (Casper's hologram pictures): Clone Wars blue, see-through, a
## bright rim, scanlines that crawl up, a band rolling through and a flicker.
const HOLO_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 tint : source_color = vec4(0.3, 0.62, 1.0, 1.0);
uniform float strength = 0.7;
varying vec3 wp;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float fres = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 1.6);
	float scan = 0.55 + 0.45 * smoothstep(0.25, 0.75, abs(fract(wp.y * 70.0 - TIME * 0.8) - 0.5) * 2.0);
	float roll = smoothstep(0.05, 0.0, abs(fract(wp.y * 1.2 - TIME * 0.3) - 0.5)) * 0.6;
	float flick = 0.88 + 0.12 * sin(TIME * 41.0) * sin(TIME * 7.3);
	float drop = 1.0 - 0.45 * step(0.965, fract(sin(floor(TIME * 9.0) * 12.9898) * 43758.5453));
	ALBEDO = tint.rgb * ((0.05 + fres * 0.7) * scan + roll * 0.25) * flick * drop * strength;
}
"""

## A projector's beam: light rising off the emitter and fading as it goes.
const BEAM_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 tint : source_color = vec4(0.42, 0.74, 1.0, 1.0);
uniform float strength = 0.35;
uniform float rings = 0.0;
void fragment() {
	float up = UV.y;   // 0 at the top of the cylinder, 1 at its foot
	float face = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float streak = 0.75 + 0.25 * sin(UV.x * 80.0 + TIME * 1.5);
	float lines = 1.0 + rings * smoothstep(0.3, 0.0, abs(fract(UV.y * 14.0 + TIME * 0.6) - 0.5)) ;
	ALBEDO = tint.rgb * strength * pow(up, 1.6) * face * streak * lines;
}
"""

## The holotable's top glowing pale blue under the map, ripples running out.
const EMITTER_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 tint : source_color = vec4(0.5, 0.8, 1.0, 1.0);
uniform float strength = 0.22;
void fragment() {
	float r = length(UV - vec2(0.5)) * 2.5;
	float body = smoothstep(1.2, 1.0, r);
	float ripple = 0.75 + 0.25 * smoothstep(0.35, 0.0, abs(fract(r * 6.0 - TIME * 0.5) - 0.5));
	float rim = smoothstep(0.03, 0.0, abs(r - 1.18)) * 1.5;
	ALBEDO = tint.rgb * strength * (body * ripple + rim);
}
"""

## Wall readouts (v0.81; they were grids of lit squares, and Casper wants the
## blocky bits gone): the ship from above in fine lines, her decks lighting up
## in turn, a gauge and four slim level bars, on dark glass.
const PANEL_SHADER := """
shader_type spatial;
render_mode unshaded;
uniform float seed = 0.0;
uniform vec4 tint : source_color = vec4(0.45, 0.8, 1.0, 1.0);
uniform float aspect = 0.75;
float line(float d, float w) { float a = fwidth(d); return 1.0 - smoothstep(w, w + a * 1.5, abs(d)); }
float seg(vec2 p, vec2 a, vec2 b) { vec2 q = p - a; vec2 e = b - a; return length(q - e * clamp(dot(q, e) / dot(e, e), 0.0, 1.0)); }
float bar(vec2 p, vec2 a, float len, float r) { return length(vec2(max(abs(p.x - a.x - len * 0.5) - len * 0.5, 0.0), p.y - a.y)) - r; }
float hull(vec2 p) {
	// her outline: a long wedge with a block at the tail
	p.x = abs(p.x);
	float d = seg(p, vec2(0.0, 0.33), vec2(0.045, 0.25));
	d = min(d, seg(p, vec2(0.045, 0.25), vec2(0.075, 0.02)));
	d = min(d, seg(p, vec2(0.075, 0.02), vec2(0.17, -0.05)));
	d = min(d, seg(p, vec2(0.17, -0.05), vec2(0.17, -0.15)));
	d = min(d, seg(p, vec2(0.17, -0.15), vec2(0.09, -0.17)));
	d = min(d, seg(p, vec2(0.09, -0.17), vec2(0.0, -0.17)));
	return d;
}
void fragment() {
	vec2 p = vec2((UV.x - 0.5) * aspect, 0.5 - UV.y);
	float t = TIME;
	float lit = 0.0;
	float faint = 0.0;
	vec2 s = p - vec2(0.0, 0.08);
	lit += line(hull(s), 0.0022);
	faint += exp(-hull(s) * 60.0) * 0.35;
	// decks across her, one after another
	float inside = step(abs(s.x), mix(0.055, 0.02, clamp(s.y / 0.28, 0.0, 1.0)));
	for (int i = 0; i < 5; i++) {
		float y = -0.12 + float(i) * 0.085;
		float on = smoothstep(0.3, 0.0, abs(fract(t * 0.11 + seed * 0.37) * 5.0 - float(i) - 0.5));
		lit += line(s.y - y, 0.0014) * inside * 0.6;
		faint += inside * step(y, s.y) * step(s.y, y + 0.085) * on * 0.5;
	}
	// a sweep round a small gauge
	vec2 g = p - vec2(0.235 * aspect / 0.75, 0.33);
	float r = length(g);
	float a = atan(g.x, g.y) / 6.28318 + 0.5;
	lit += line(r - 0.062, 0.0016) * 0.8;
	lit += line(r - 0.050, 0.005) * step(a, 0.55 + 0.2 * sin(t * 0.4 + seed)) * 0.9;
	// four slim level bars along the bottom
	float warn = 0.0;
	for (int i = 0; i < 4; i++) {
		float y = -0.24 - float(i) * 0.055;
		float x0 = -0.30 * aspect / 0.75;
		float len = 0.60 * aspect / 0.75;
		float k = 0.35 + 0.3 * fract(sin(seed * 12.7 + float(i) * 4.1) * 91.7) + 0.12 * sin(t * (0.35 + 0.1 * float(i)) + float(i) * 2.0 + seed);
		float b0 = bar(p, vec2(x0, y), len, 0.006);
		float b1 = bar(p, vec2(x0, y), len * k, 0.006);
		faint += (1.0 - smoothstep(0.0, fwidth(b0) * 1.5, b0)) * 0.22;
		float on = 1.0 - smoothstep(0.0, fwidth(b1) * 1.5, b1);
		if (i == 2) warn = on; else lit += on * 0.85;
	}
	// a hairline rule and corner marks
	lit += line(p.y + 0.19, 0.0012) * step(abs(p.x), 0.3 * aspect / 0.75) * 0.5;
	vec2 c = vec2(0.45 * aspect, 0.455) - abs(p);
	lit += (line(c.x, 0.0014) * step(0.0, c.y) * step(c.y, 0.05) + line(c.y, 0.0014) * step(0.0, c.x) * step(c.x, 0.05)) * 0.8;
	float grid = max(line(fract(p.x * 16.0) - 0.5, 0.015), line(fract(p.y * 16.0) - 0.5, 0.015)) * 0.05;
	vec3 glass = mix(vec3(0.008, 0.016, 0.026), vec3(0.02, 0.045, 0.07), UV.y);
	ALBEDO = glass + tint.rgb * (min(lit, 1.0) * 0.95 + faint * 0.5 + grid) + vec3(1.0, 0.55, 0.2) * warn * 0.95;
}
"""


## The sheet of made-up letters every readout aboard is written in
## (tools/ship_letters.py draws it).
static func letters() -> Texture2D:
	return load("res://assets/ship/letters.png") as Texture2D


static func screen_material(mode: int, tint: Color, seed: float, aspect: float) -> ShaderMaterial:
	var sm := ShaderMaterial.new()
	sm.shader = _shader("screen", SCREEN_SHADER)
	sm.set_shader_parameter("letters", letters())
	sm.set_shader_parameter("mode", mode)
	sm.set_shader_parameter("tint", tint)
	sm.set_shader_parameter("seed", seed)
	sm.set_shader_parameter("aspect", aspect)
	return sm


static var _shaders := {}
static func _shader(key: String, code: String) -> Shader:
	if not _shaders.has(key):
		var s := Shader.new()
		s.code = code
		_shaders[key] = s
	return _shaders[key]


## The light on a glass pane, or on one that is all light.
static func pane_material(mode: int, seed: float, aspect: float) -> ShaderMaterial:
	var sm := ShaderMaterial.new()
	sm.shader = _shader("glass", GLASS_SHADER)
	sm.set_shader_parameter("letters", letters())
	sm.set_shader_parameter("mode", mode)
	sm.set_shader_parameter("seed", seed)
	sm.set_shader_parameter("aspect", aspect)
	return sm


## A glass pane standing over a console (w x h, centre at pos), its foot in a
## slot on the desk and its top held by a bracket off the wall.
static func glass(pivot: Node3D, w: float, h: float, pos: Vector3, mode: int, seed: float) -> void:
	var pane := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(w, h)
	pane.mesh = qm
	pane.position = pos
	pane.rotation = Vector3(0, PI, 0)
	pane.material_override = pane_material(mode, seed, w / h)
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pivot.add_child(pane)
	var dark := Models.mat(RoomDressing.DARK, 0.6, 0.4)
	RoomDressing._box(pivot, Vector3(w * 0.9, 0.06, 0.1), pos + Vector3(0, -h / 2.0 - 0.03, 0), dark)
	RoomDressing._box(pivot, Vector3(w * 0.9, 0.012, 0.02), pos + Vector3(0, -h / 2.0 + 0.004, -0.04), RoomDressing._emit(BLUE, 1.1))
	RoomDressing._box(pivot, Vector3(w * 0.5, 0.05, 0.08), pos + Vector3(0, h / 2.0 + 0.025, 0), dark)
	for s in [-1.0, 1.0]:
		RoomDressing._box(pivot, Vector3(0.05, 0.05, 0.3), pos + Vector3(s * w * 0.22, h / 2.0 + 0.025, 0.17), dark)


## A hologram of a ship from assets/models turning over a projector (Casper's
## hologram pictures). length = its longest side. Returns the turning node.
static func holo_ship(pivot: Node3D, file: String, foot: Vector3, height: float, length: float) -> Node3D:
	var dark := Models.mat(RoomDressing.DARK, 0.6, 0.4)
	var puck := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.09
	cm.bottom_radius = 0.11
	cm.height = 0.05
	puck.mesh = cm
	puck.material_override = dark
	puck.position = foot + Vector3(0, 0.025, 0)
	pivot.add_child(puck)
	var lens := MeshInstance3D.new()
	var lm := CylinderMesh.new()
	lm.top_radius = 0.06
	lm.bottom_radius = 0.06
	lm.height = 0.008
	lens.mesh = lm
	lens.material_override = RoomDressing._emit(HOLO, 1.6)
	lens.position = foot + Vector3(0, 0.052, 0)
	pivot.add_child(lens)
	var beam := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = length * 0.38
	bm.bottom_radius = 0.06
	bm.height = height - 0.06
	bm.cap_top = false
	bm.cap_bottom = false
	beam.mesh = bm
	var bmat := ShaderMaterial.new()
	bmat.shader = _shader("beam", BEAM_SHADER)
	bmat.set_shader_parameter("strength", 0.3)
	beam.material_override = bmat
	beam.position = foot + Vector3(0, 0.06 + bm.height / 2.0, 0)
	pivot.add_child(beam)
	var spin := Node3D.new()
	spin.position = foot + Vector3(0, height, 0)
	pivot.add_child(spin)
	var model := Models.load_model([file])
	if model == null:
		return spin
	var b := Models.bounds(model, Transform3D.IDENTITY)
	var longest: float = maxf(b.size.x, maxf(b.size.y, b.size.z))
	var k := length / maxf(longest, 0.001)
	model.scale = Vector3.ONE * k
	model.position = -b.get_center() * k
	spin.add_child(model)
	var hm := ShaderMaterial.new()
	hm.shader = _shader("holo", HOLO_SHADER)
	for m in model.find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).material_override = hm
		(m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return spin


## A clone as a small hologram on a projector, standing at ease and facing the
## room (the wall behind him is at +z). size = how big, 1 = a man. He takes one
## pose and costs nothing after that.
static func holo_man(look: String, size: float) -> Node3D:
	var rig := TrooperRig.create(1.8, Color.WHITE, look, true)
	rig.anim_set = "hub"
	rig.anim = "unarmed_idle"
	rig.scale = Vector3.ONE * size
	rig.rotation.y = PI
	var mat := ShaderMaterial.new()
	mat.shader = _shader("holo", HOLO_SHADER)
	mat.set_shader_parameter("strength", 1.1)
	rig.ready.connect(func():
		for mi in rig.find_children("*", "MeshInstance3D", true, false):
			var g := mi as MeshInstance3D
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			g.visibility_range_end = 11.0
			if g.mesh != null:
				for k in g.mesh.get_surface_count():
					g.set_surface_override_material(k, mat)
		rig.get_tree().create_timer(0.6).timeout.connect(func():
			if is_instance_valid(rig):
				rig.process_mode = Node.PROCESS_MODE_DISABLED))
	return rig


## A small tube monitor on a desk (Casper's screen and targeting pictures),
## facing the room. at = the middle of its foot.
static func crt(pivot: Node3D, at: Vector3, mode: int, tint: Color, seed: float) -> void:
	var root := Node3D.new()
	root.position = at
	root.rotation.x = 0.12
	pivot.add_child(root)
	var shell := Models.mat(Color("1a212b"), 0.6, 0.45)
	RoomDressing._box(root, Vector3(0.44, 0.34, 0.24), Vector3(0, 0.19, 0.02), shell)
	RoomDressing._box(root, Vector3(0.34, 0.26, 0.14), Vector3(0, 0.2, 0.2), shell)
	RoomDressing._box(root, Vector3(0.2, 0.03, 0.16), Vector3(0, 0.015, 0.04), shell)
	var scr := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(0.36, 0.26)
	scr.mesh = qm
	scr.position = Vector3(-0.0, 0.2, -0.101)
	scr.rotation = Vector3(0, PI, 0)
	scr.material_override = screen_material(mode, tint, seed, qm.size.x / qm.size.y)
	root.add_child(scr)
	for s in [-1.0, 1.0]:
		var knob := MeshInstance3D.new()
		var km := CylinderMesh.new()
		km.top_radius = 0.012
		km.bottom_radius = 0.012
		km.height = 0.02
		knob.mesh = km
		knob.rotation.x = PI / 2.0
		knob.material_override = RoomDressing._emit(Color("ff4040") if s < 0.0 else Color("e8eef5"), 1.2)
		knob.position = Vector3(0.2 * s, 0.05, -0.1)
		root.add_child(knob)


## A wall readout (w x h) in its bolted bezel, on a wall that faces +z before
## `yaw`; `pos` is on the wall.
static func light_panel(parent: Node3D, w: float, h: float, pos: Vector3, yaw: float, seed: float, tint := Color(0.45, 0.8, 1.0)) -> void:
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation.y = yaw + PI
	parent.add_child(holder)
	var bezel := ShipKit.fitting("BezelTall", Color("5b6878"), tint)
	bezel.scale = Vector3(w / 0.54, h / 0.72, 1.0)
	holder.add_child(bezel)
	var m := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(w, h)
	m.mesh = qm
	m.position.z = -0.014
	m.rotation.y = PI
	var sm := ShaderMaterial.new()
	sm.shader = _shader("panel", PANEL_SHADER)
	sm.set_shader_parameter("seed", seed)
	sm.set_shader_parameter("tint", tint)
	sm.set_shader_parameter("aspect", w / h)
	m.material_override = sm
	holder.add_child(m)
