class_name BriefHall
extends Node3D
## The hangar the briefing is held in (CineBrief): a hall 130 m long and 29 m
## high, nearly dark, with light coming down in shafts from openings in its
## roof.
##
## Two spaces. The scene's: metres, the ring of men at the origin. The hall's
## own (`shell`), turned by TURN and moved by AT: the wall with the strips is
## z = 0 there, x runs along it, and the room is in front of it.
##
## The walls and the roof take no light from the scene's lamps: what falls on
## them is worked out in their shader, and so is the haze before them. The deck
## and what stands on it take both.

const TURN := 45.5
const AT := Vector3(-32.9, 0.0, -23.5)
const TALL := 29.0

## The walls' plan, corner to corner, the room on the right hand.
const PLAN := [Vector2(-62.0, 0.0), Vector2(72.1, 0.0), Vector2(72.1, 47.0), Vector2(92.0, 47.0), Vector2(92.0, 80.0),
	Vector2(40.0, 81.7), Vector2(1.2, 118.0), Vector2(-38.0, 62.7), Vector2(-62.0, 34.0)]
## The upright strips: from here to here (y), and where along the wall.
const STRIP := Vector2(6.4, 13.5)
const LEDGE := 13.05
const STRIPS := [-60.0, -45.0, -30.0, -15.0, 0.0, 14.4, 30.5, 44.6, 58.6]
## ... and on the two walls at the other end, two rows of them.
const HIGH_STRIP := 11.2
const FAR_STRIPS := [[5, 9.0], [5, 22.0], [5, 35.0], [5, 47.0], [6, 14.0], [6, 23.0], [6, 32.4], [6, 41.6], [6, 53.0], [6, 64.0]]
## The windows with a truss in them: their sill, and how high they are.
const SLOT_Y := 6.7
const SLOT_H := 0.84
const ROWS := [6.7, 13.2, 19.6]

## Where light comes down: [x, z, how wide the pool is, the shaft at the roof,
## how bright the pool, how bright the shaft, and what is left of that at the
## deck, in which cuts (all: [])].
const RINGS := [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]
const SHAFTS := [
	[0.9, -1.5, 2.7, 4.2, 0.85, 1.90, 0.06, [0]],
	[-6.7, -17.0, 3.0, 3.6, 0.9, 1.15, 0.30, [0]],
	[15.4, -5.6, 2.7, 2.9, 0.9, 0.95, 0.30, [0]],
	[-18.5, -19.0, 3.0, 3.6, 1.0, 1.1, 0.30, RINGS],
	[26.2, -18.0, 3.0, 3.4, 0.9, 0.7, 0.30, RINGS],
	[0.0, -49.5, 3.2, 3.6, 0.9, 0.35, 0.30, []],
	[14.2, -35.6, 1.9, 2.3, 0.8, 0.15, 0.30, []],
	[33.0, -47.0, 3.6, 4.2, 0.5, 0.5, 0.30, RINGS],
	[-52.0, 6.0, 4.0, 4.4, 0.8, 0.4, 0.30, []],
	[-46.0, -20.0, 3.4, 3.8, 0.8, 0.3, 0.30, []],
	[52.0, -30.0, 2.6, 3.4, 0.5, 0.4, 0.30, []],
]
## The last cut sees the hall from the other side, a little further off
## (MOVED): where they are then.
const SHAFTS_LAST := [
	[1.6, -1.4, 2.4, 3.0, 1.5, 0.15, 0.30, []],
	[-10.5, -9.0, 2.9, 4.9, 1.0, 1.35, 0.55, []],
	[31.2, -12.6, 2.7, 3.3, 0.9, 0.55, 0.35, []],
	[4.5, -43.0, 3.2, 3.8, 0.9, 0.55, 0.35, []],
	[20.0, -29.4, 1.7, 2.6, 0.8, 0.40, 0.35, []],
	[38.0, -44.0, 3.6, 4.2, 0.5, 0.6, 0.30, []],
	[-48.0, 10.0, 4.0, 4.4, 0.8, 0.4, 0.30, []],
	[-40.0, -18.0, 3.4, 3.8, 0.8, 0.3, 0.30, []],
	[56.0, -26.0, 2.6, 3.4, 0.5, 0.35, 0.30, []],
	[62.0, -52.0, 3.0, 3.8, 0.5, 0.4, 0.30, []],
]
const LAST := 11
## How light the air of the hall is, cut by cut (1: as in the last), and with it
## all that is no lamp.
const DIM := [0.42, 0.45, 0.45, 0.45, 0.55, 0.29, 0.34, 0.50, 0.42, 0.58, 0.45, 1.0]
const MOVED := Vector3(1.7, 0.0, 4.7)
const MOVED_TURN := -1.28

## All the brightnesses in here are for an exposure of BRIGHT; `level` makes up
## for a cut that has another one.
const BRIGHT := 1.3

const COMMON := "
uniform mat4 to_hall;
uniform float level = 1.0;
uniform float dim = 1.0;                    // the air, and the light on what is no lamp
uniform float thick = 0.0125;               // the haze, a metre
uniform vec3 haze = vec3(0.342, 0.338, 0.340);
uniform float foot_air = 0.36;             // how much of it there is down at the deck
uniform sampler2D cloud : filter_linear_mipmap, repeat_enable;

float drift(vec3 h) {
	vec2 a = vec2(h.x + h.z * 0.7, h.y * 1.5);
	return textureLod(cloud, a * 0.011 + vec2(TIME * 0.0016, TIME * 0.0005), 4.8).r * 0.65
		+ textureLod(cloud, a * 0.027 - vec2(TIME * 0.0026, 0.0), 4.4).r * 0.35;
}
// What hangs in the air before a thing at `h`, `d` metres off: thin down at the
// deck, thickest at the height of a ship, dark again under the roof.
vec3 air(vec3 h, float d, out float f) {
	f = 1.0 - exp(-d * thick);
	float up = mix(foot_air, 1.0, smoothstep(0.0, 9.0, h.y)) * mix(1.0, 0.5, smoothstep(13.0, 30.0, h.y));
	return haze * level * dim * up * (0.70 + 0.60 * drift(h));
}
"

const WALL := "
shader_type spatial;
render_mode unshaded, fog_disabled;
" + COMMON + "
uniform sampler2D plates : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grime : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 strips[40];
uniform int strip_n = 0;
uniform vec4 pools[12];                     // x, z, how wide, how bright
uniform int pool_n = 0;
uniform vec3 lamp = vec3(0.985, 0.975, 0.970);
varying vec3 hp;
varying vec3 hn;
varying vec3 ht;
void vertex() {
	mat3 m = mat3(to_hall) * mat3(MODEL_MATRIX);
	hp = (to_hall * MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	hn = m * NORMAL;
	ht = m * (abs(NORMAL.y) > 0.9 ? vec3(1.0, 0.0, 0.0) : normalize(cross(vec3(0.0, 1.0, 0.0), NORMAL)));
}
void fragment() {
	vec3 t = normalize(ht), n0 = normalize(hn);
	vec3 b = normalize(cross(n0, t));
	vec2 p = texture(plates, UV * vec2(0.21, -0.21)).xy * 2.0 - 1.0;
	vec3 n = normalize(n0 + (t * p.x + b * p.y) * 0.8);
	float g = texture(grime, UV * vec2(0.06, 0.045)).g;
	float g2 = texture(grime, UV * vec2(0.23, 0.19) + 0.37).g;
	vec3 paint = COLOR.rgb * (0.62 + 0.55 * g) * (0.82 + 0.32 * g2);
	// The air's own light, more of it from above and from the room.
	vec3 lit = vec3(0.275, 0.271, 0.279) * (0.62 + 0.38 * n.y) * mix(0.62, 1.0, smoothstep(0.0, 9.0, hp.y)) * mix(1.0, 0.62, smoothstep(17.0, 29.0, hp.y));
	for (int i = 0; i < strip_n; i++) {
		vec4 s = strips[i];
		vec3 d = vec3(s.x, clamp(hp.y, s.y - s.w, s.y + s.w), s.z) - hp;
		float q = dot(d, d);
		if (q < 190.0) {
			lit += lamp * 0.95 * max(dot(n, d) / sqrt(q + 0.02) + 0.22, 0.0) / (0.8 + q) * (1.0 - q / 190.0);
		}
	}
	for (int i = 0; i < pool_n; i++) {
		vec3 d = vec3(pools[i].x, 0.0, pools[i].y) - hp;
		float q = dot(d, d);
		lit += lamp * pools[i].w * 1.6 * max(dot(n, d) / sqrt(q) + 0.1, 0.0) * pools[i].z * pools[i].z / (30.0 + q);
	}
	// Alpha: it shines by itself, 1 = the strips.
	vec3 c = mix(paint * lit * dim, lamp * COLOR.rgb * COLOR.a * 1.28 * mix(0.85, 1.05, g2), smoothstep(0.0, 0.2, COLOR.a)) * level;
	float f;
	vec3 a = air(hp, length(VERTEX), f);
	ALBEDO = mix(c, a, f * mix(1.0, 0.42, smoothstep(0.1, 0.7, COLOR.a)));
}
"

const DECK := "
shader_type spatial;
render_mode fog_disabled, specular_schlick_ggx;
" + COMMON + "
uniform sampler2D grime : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D plates : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D marks : filter_linear_mipmap_anisotropic, repeat_disable, hint_default_black;
uniform vec4 marks_at;                      // from x, z; how far x, z
uniform vec4 pools[12];
uniform int pool_n = 0;
uniform vec3 shade = vec3(1.0, 0.0, 0.0);   // which of the painted shadows count (g, b, a)
uniform vec3 lamp = vec3(0.985, 0.975, 0.970);
uniform vec3 wall_strips[10];
uniform float base = 0.052;                 // what falls on it everywhere
uniform float ring = 0.0;                   // 1: the ring of men is seen from afar
uniform float faded = 0.0;                  // 1: what is painted on it is worn to soft stains
varying vec3 hp;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; hp = (to_hall * vec4(wp, 1.0)).xyz; }
// How far inside a painted band from `a` to `b` a place is, its edge `soft`.
float band(vec2 p, vec2 a, vec2 b, float wide, float soft) {
	vec2 w = b - a;
	float k = dot(p - a, w) / dot(w, w);
	float l = length(w);
	float along = max(-k, k - 1.0) * l;
	float d = max(length(p - a - w * k) - wide, along);
	return smoothstep(soft, -soft, d);
}
// What is painted on the deck before the ring, on the camera's side of it.
float bands(vec2 p, float soft) {
	float r = band(p, vec2(-2.4, 8.3), vec2(2.9, 7.3), 0.62, soft);
	r = max(r, 0.8 * band(p, vec2(-4.0, 7.0), vec2(-2.4, 4.9), 0.34, soft));
	r = max(r, 0.9 * band(p, vec2(-9.5, 9.4), vec2(-3.2, 6.6), 0.46, soft));
	r = max(r, 0.8 * band(p, vec2(-3.6, 13.2), vec2(-0.6, 10.4), 0.40, soft));
	r = max(r, 0.45 * band(p, vec2(1.2, 13.6), vec2(8.5, 8.9), 0.42, soft));
	return r;
}
// (thinner than a pixel it is fainter instead)
float line(float v, float w, float px) { float d = abs(fract(v - 0.5) - 0.5); return (1.0 - smoothstep(w, w + px * 1.5, d)) * min(1.0, w * 2.5 / px); }
void fragment() {
	vec2 q = hp.xz;
	float d = length(VERTEX);
	// Big plates in rows that are staggered.
	vec2 pl = q / vec2(4.8, 3.2);
	pl.x += 0.5 * mod(floor(pl.y), 2.0);
	vec2 w = fwidth(pl) + 0.0001;
	float far = smoothstep(0.35, 0.05, max(w.x, w.y));
	float seam = max(line(pl.x, 0.0035, w.x), line(pl.y, 0.005, w.y)) * far;
	float cell = fract(sin(dot(floor(pl), vec2(12.99, 78.23))) * 43758.5);
	float g = texture(grime, q * 0.043).g;
	float g2 = texture(grime, q * 0.17 + 0.31).g;
	float g3 = texture(grime, q.yx * 0.011).g;
	vec4 m = textureLod(marks, (q - marks_at.xy) / marks_at.zw, 0.0) * 0.5 + texture(marks, (q - marks_at.xy) / marks_at.zw) * 0.5;
	if (faded > 0.0) { m.r = mix(m.r, textureLod(marks, (q - marks_at.xy) / marks_at.zw, 2.7).r, 0.85 * faded); }
	vec3 col = vec3(0.98, 0.965, 1.08) * (0.72 + 0.40 * g) * (0.84 + 0.28 * g2) * (0.92 + 0.16 * cell) * (0.64 + 0.70 * g3);
	float worn = smoothstep(0.26, 0.62, g * 0.5 + g2 * 0.5 + 0.2 * (g3 - 0.5));
	if (ring > 0.0) { m.r = max(m.r * 0.3, bands(wp.xz + (vec2(g, g2) - 0.5) * 0.35, 0.14 + 0.5 * length(fwidth(wp.xz)))) * mix(0.35, 0.75, smoothstep(0.30, 0.62, g3)); }
	float red = m.r * mix(0.22, 0.92, worn);
	col = mix(col, vec3(1.95, 0.52, 0.80) * (0.62 + 0.65 * g2), red);
	col *= 1.0 - 0.20 * seam;
	float dark = 1.0 - clamp(dot(m.gba, shade), 0.0, 0.88);
	float shine = clamp((0.42 + 0.36 * g2) * (0.85 + 0.3 * g) + 0.2 * red, 0.25, 0.95);
	vec3 nh = normalize(vec3((texture(plates, q * 0.21).xy * 2.0 - 1.0) * 0.05, 1.0).xzy + vec3((g2 - 0.5) * 0.04, 0.0, (g - 0.5) * 0.04));
	// What falls on it: a little everywhere, and the pools.
	vec3 lit = vec3(base);
	if (ring > 0.0) {
		// (the light over the ring reaches out over the deck, and is gone by the camera)
		float off = length((wp.xz - vec2(0.5, 1.5)) * vec2(0.72, 1.0));
		lit *= mix(0.40, 2.9, 1.0 - smoothstep(0.5, 16.5, off));
	}
	for (int i = 0; i < pool_n; i++) {
		vec4 o = pools[i];
		float r = length(q - o.xy) / o.z;
		lit += lamp * o.w * (0.40 * smoothstep(1.12, 0.62, r) * (0.8 + 0.2 * smoothstep(1.0, 0.0, r)) + 0.020 / (0.5 + r * r));
	}
	vec3 e = col * lit * dark;
	// The hall again in its shine: the lit air at the foot of the walls, the
	// strips and the band.
	vec3 eye = mat3(to_hall) * mat3(INV_VIEW_MATRIX) * (-VIEW);
	vec3 r = reflect(eye, nh);
	float fres = 0.03 + 0.60 * pow(1.0 - clamp(-eye.y, 0.0, 1.0), 7.0);
	float sum = 0.16;
	if (r.z < -0.02) {
		float s = hp.z / -r.z;
		vec2 at = (hp + r * s).xy;
		float soft = 0.5 + s * 0.035;
		for (int i = 0; i < 9; i++) {
			vec3 o = wall_strips[i];
			float dx = (at.x - o.x) / soft;
			sum += 1.1 * exp(-dx * dx) / (1.0 + soft) * exp(-s * thick) * (smoothstep(o.y - soft, o.y + soft, at.y) - smoothstep(o.z - soft, o.z + soft, at.y));
		}
		float dy = (at.y - 19.0) / (0.9 + soft);
		sum += 1.6 * exp(-dy * dy) / (1.0 + soft) * exp(-s * thick) * smoothstep(37.0, 40.0, at.x) * smoothstep(65.5, 63.0, at.x);
	}
	e += lamp * sum * fres * (1.0 - shine * 0.7) * dark * mix(1.0, 0.45, ring);
	float f;
	vec3 a = air(hp, d, f);
	EMISSION = mix(e * level, a, f);
	ALBEDO = col * 0.052 * dark * (1.0 - f);
	ROUGHNESS = shine;
	METALLIC = 0.0;
	SPECULAR = 0.42 * (1.0 - f);
	NORMAL = normalize((VIEW_MATRIX * vec4(transpose(mat3(to_hall)) * nh, 0.0)).xyz);
}
"

## A shaft of light seen from outside or in: how much of it the eye looks
## through, up to whatever stands in the way. Drawn on the far side of a
## cylinder, so that it is there from within as well.
const SHAFT := "
shader_type spatial;
render_mode unshaded, blend_add, cull_front, depth_test_disabled, depth_draw_never, fog_disabled, shadows_disabled;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D cloud : filter_linear_mipmap, repeat_enable;
uniform vec3 foot;
uniform float high = 29.0;
uniform float r0 = 3.0;
uniform float r1 = 3.4;
uniform vec3 col = vec3(0.314, 0.306, 0.301);
uniform float power = 1.0;
uniform float level = 1.0;
uniform float low = 0.30;
uniform float thick = 0.0125;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 eye = CAMERA_POSITION_WORLD;
	vec3 d = normalize(wp - eye);
	float z = textureLod(depth_tex, SCREEN_UV, 0.0).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(vec3(SCREEN_UV, z) * 2.0 - 1.0, 1.0);
	float stop = z >= 1.0 || z <= 0.0 ? 1000.0 : length(v.xyz / v.w);
	vec2 o = eye.xz - foot.xz;
	float a = max(dot(d.xz, d.xz), 0.0004);
	float tc = -dot(o, d.xz) / a;
	vec3 q = eye + d * tc;
	float up = (q.y - foot.y) / high;
	float k = clamp(up, 0.0, 1.0);
	float r = mix(r0, r1, k) * 1.12;
	float b = length(q.xz - foot.xz) / r;
	float hw = r * sqrt(max(1.0 - b * b, 0.0)) / sqrt(a);
	float part = clamp((min(stop, tc + hw) - max(0.0, tc - hw)) / max(2.0 * hw, 0.01), 0.0, 1.0);
	float edge = smoothstep(1.0, 0.06, b);
	float streak = textureLod(cloud, vec2((q.x - foot.x) * 0.05 + (q.z - foot.z) * 0.04, q.y * 0.006 - TIME * 0.0012), 3.4).r;
	float puff = textureLod(cloud, vec2(q.x + q.z, q.y * 1.3) * 0.016 + vec2(TIME * 0.0030, TIME * 0.0017), 4.2).r;
	float body = mix(low, 1.0, smoothstep(0.0, 0.26, k)) * mix(1.0, 0.8, smoothstep(0.5, 1.0, k)) * (0.55 + 0.25 * streak + 0.60 * puff) * smoothstep(-0.05, 0.02, up);
	float grain = fract(sin(dot(FRAGCOORD.xy, vec2(12.9898, 78.233))) * 43758.5453) - 0.5;
	vec3 c = col * power * level * edge * part * body * exp(-max(tc, 0.0) * thick * 0.7);
	ALBEDO = max(c * (1.0 + grain * 0.05), vec3(0.0));
}
"

## What stands on the deck: crates (`boxes`: the paint is in the mesh's
## colours), ships (`skin`: their own).
const THING := "
shader_type spatial;
render_mode fog_disabled, specular_schlick_ggx;
" + COMMON + "
uniform sampler2D grime : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D skin : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform vec3 tint = vec3(1.0);
uniform float bake = 1.0;                   // of its own light
uniform float gloss = 0.8;
uniform float grey = 0.0;                   // how much of its colour it loses
uniform float even = 0.0;                   // ... and of what is light and dark in it
uniform float soil = 0.0;                   // how dirty it is
uniform bool boxes = false;
uniform vec4 pools[12];
uniform int pool_n = 0;
uniform vec3 lamp = vec3(0.985, 0.975, 0.970);
varying vec3 hp;
varying vec3 hn;
varying vec3 lp;
varying vec3 ln;
varying flat vec4 own;
void vertex() {
	own = INSTANCE_CUSTOM;
	hp = (to_hall * MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	hn = mat3(to_hall) * mat3(MODEL_MATRIX) * NORMAL;
	lp = VERTEX;
	ln = NORMAL;
}
void fragment() {
	vec3 n = normalize(hn);
	vec3 col;
	float shut = 1.0;
	if (boxes) {
		// COLOR.r: how open it lies, g: a bar of its frame, else board; custom.z: a
		// plain one, painted plate all over.
		vec3 a = abs(ln);
		vec2 uv = (a.y > 0.5 ? lp.xz : (a.x > 0.5 ? lp.zy : lp.xy)) + own.xy * 7.0;
		float g = texture(grime, uv * 0.42).g;
		float g2 = texture(grime, uv * 0.11).g;
		vec3 board = vec3(0.185, 0.180, 0.174) * (0.55 + 0.75 * g);
		vec3 frame = vec3(0.44, 0.44, 0.425) * (0.45 + 0.75 * g) * (0.70 + 0.6 * g2);
		vec3 plate = vec3(0.215, 0.215, 0.225) * (0.65 + 0.55 * g) * mix(1.0, 1.25, COLOR.g);
		col = mix(mix(board, frame, COLOR.g), plate, step(0.5, own.z)) * (0.85 + 0.3 * own.w);
		shut = COLOR.r;
	} else {
		if (!FRONT_FACING) { n = -n; }
		col = texture(skin, UV).rgb * tint;
		col = mix(col, vec3(dot(col, vec3(0.30, 0.55, 0.15))), grey);
		col = mix(col, tint * 0.22, even);
		col *= mix(1.0, 0.25 + 1.1 * texture(grime, lp.xz * 0.11 + lp.y * 0.07).g, soil);
	}
	vec3 lit = vec3(0.52, 0.512, 0.525) * (0.72 + 0.28 * n.y + 0.10 * n.z) * mix(0.55, 1.0, smoothstep(0.0, 1.6, hp.y + n.y * 0.5));
	lit += lamp * 0.55 * pow(max(n.y, 0.0), 1.5);
	for (int i = 0; i < pool_n; i++) {
		vec3 d = vec3(pools[i].x, 0.6, pools[i].y) - hp;
		float q = dot(d, d);
		lit += lamp * pools[i].w * 2.2 * max(dot(n, d) / sqrt(q) + 0.05, 0.0) * pools[i].z * pools[i].z / (14.0 + q);
	}
	float f;
	vec3 fogged = air(hp, length(VERTEX), f);
	EMISSION = mix(col * lit * shut * bake * level * mix(1.0, dim, 0.85), fogged, f);
	ALBEDO = col * 0.4 * (1.0 - f) * shut;
	ROUGHNESS = gloss;
	SPECULAR = 0.3;
}
"

## The deck is on this layer as well, for lamps that are meant for it alone.
const DECK_LAYER := 1 << 15
const GRIME := "res://assets/ground/dirty_concrete_albedo.jpg"
const PLATES := "res://assets/ground/metal_plates_013_normal.jpg"
const CLOUD := "res://assets/ground/dirty_concrete_albedo.jpg"

## The part of the deck that has something painted on it (hall space), and how
## fine.
const MARKS := Rect2(-30.0, 0.0, 100.0, 80.0)
const MARK_PX := 8.0
## The sheet lies here in the last cut, and this much further in all others.
const SLIP := Vector2(-4.5, -4.0)

## The roads and letters are painted over all of MARKS; which channel holds the
## shadows of what stands there: from the first cut on, in the first only, in
## the last only.
const ALWAYS := 1
const FIRST := 2
const FINAL := 3

var shell: Node3D
var _home: Transform3D              ## where the hall stands in all cuts but the last
var _away: Transform3D              ## ... and in the last
var _skins: Array[ShaderMaterial] = []
var _shafts: Array = []             ## [its mesh, its row, whether it is one of the last cut's]
var _only := {}                     ## a thing -> the cuts it is there in (its own row's list)
var _was := {}                      ## the environment as it was before a cut that has its own
var _cut := -1
var _level := -1.0
var _guest: Node3D
var _deck: ShaderMaterial
var _sheet: Image                   ## what is painted on the deck (_marks)


static func make() -> BriefHall:
	var h := BriefHall.new()
	h.name = "BriefHall"
	h._build()
	return h


## ---------------------------------------------------------------- pieces

## Boxes and bars gathered into one mesh. Colour: how dark its paint is; alpha:
## how much it shines by itself. UV: metres on the face.
class Heap extends RefCounted:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var c := PackedColorArray()
	var ix := PackedInt32Array()

	func quad(a: Vector3, b: Vector3, c2: Vector3, d: Vector3, nn: Vector3, col: Color, ua: Vector2, ub: Vector2, uc: Vector2, ud: Vector2) -> void:
		var i := v.size()
		v.append_array([a, b, c2, d])
		n.append_array([nn, nn, nn, nn])
		uv.append_array([ua, ub, uc, ud])
		c.append_array([col, col, col, col])
		ix.append_array([i, i + 2, i + 1, i, i + 3, i + 2])

	## `turn`: about its own middle. `faces`: which to draw (+x -x +y -y +z -z).
	func box(size: Vector3, at: Vector3, col: Color, turn := Basis.IDENTITY, faces := 0x3F) -> void:
		var h := size * 0.5
		for f in 6:
			if faces & (1 << f) == 0:
				continue
			var ax := f >> 1
			var s := 1.0 if f & 1 == 0 else -1.0
			var nn := Vector3.ZERO
			nn[ax] = s
			var uu := Vector3.UP.cross(nn) if ax != 1 else Vector3.RIGHT
			var vv := nn.cross(uu)
			var hu := absf(uu.dot(h))
			var hv := absf(vv.dot(h))
			var m := nn * h[ax]
			var p := [m - uu * hu - vv * hv, m + uu * hu - vv * hv, m + uu * hu + vv * hv, m - uu * hu + vv * hv]
			var w := []
			for q: Vector3 in p:
				var g := q + at
				w.append(Vector2(uu.dot(g), vv.dot(g)))
			quad(at + turn * p[0], at + turn * p[1], at + turn * p[2], at + turn * p[3], turn * nn, col, w[0], w[1], w[2], w[3])

	## A round bar from a to b.
	func rod(a: Vector3, b: Vector3, r: float, col: Color, sides := 8) -> void:
		var y := (b - a).normalized()
		var x := y.cross(Vector3.RIGHT if absf(y.x) < 0.8 else Vector3.UP).normalized()
		var z := x.cross(y)
		var l := a.distance_to(b)
		var i0 := v.size()
		for k in sides + 1:
			var t := TAU * k / sides
			var o := x * cos(t) + z * sin(t)
			v.append_array([a + o * r, b + o * r])
			n.append_array([o, o])
			uv.append_array([Vector2(t * r, 0.0), Vector2(t * r, l)])
			c.append_array([col, col])
			if k < sides:
				var i := i0 + k * 2
				ix.append_array([i, i + 1, i + 2, i + 2, i + 1, i + 3])

	## A flat bar in the plane z = `z` from a to b, `w` wide and `d` deep.
	func bar(a: Vector2, b: Vector2, z: float, w: float, d: float, col: Color) -> void:
		var way := b - a
		box(Vector3(way.length(), w, d), Vector3((a.x + b.x) * 0.5, (a.y + b.y) * 0.5, z), col, Basis(Vector3.BACK, way.angle()))

	func mesh() -> ArrayMesh:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_TEX_UV] = uv
		a[Mesh.ARRAY_COLOR] = c
		a[Mesh.ARRAY_INDEX] = ix
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		return m


static func _g(v: float, lit := 0.0) -> Color:
	return Color(v, v, v * 1.04, lit)


func _put(m: Mesh, mat: Material, at: Array, on: Node3D, custom: Array = []) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = not custom.is_empty()
	mm.use_colors = not custom.is_empty()        # (or the mesh loses its own)
	mm.mesh = m
	mm.instance_count = at.size()
	for i in at.size():
		mm.set_instance_transform(i, at[i])
		if not custom.is_empty():
			mm.set_instance_custom_data(i, custom[i])
			mm.set_instance_color(i, Color.WHITE)
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	on.add_child(n)
	return n


## A place on the wall between PLAN's corner `i` and the next: `x` along it.
static func _on_wall(i: int, x: float, y := 0.0) -> Transform3D:
	var a: Vector2 = PLAN[i]
	var b: Vector2 = PLAN[(i + 1) % PLAN.size()]
	var way := (b - a).normalized()
	var ex := Vector3(way.x, 0.0, way.y)
	return Transform3D(Basis(ex, Vector3.UP, ex.cross(Vector3.UP)), Vector3(a.x, y, a.y) + ex * x)


static func _wall_long(i: int) -> float:
	return (PLAN[i] as Vector2).distance_to(PLAN[(i + 1) % PLAN.size()])


func _build() -> void:
	_home = Transform3D(Basis(Vector3.UP, deg_to_rad(TURN)), AT)
	_away = Transform3D(Basis(Vector3.UP, deg_to_rad(MOVED_TURN)), MOVED) * _home
	shell = Node3D.new()
	shell.name = "shell"
	shell.transform = _home
	add_child(shell)
	var wall := _skin(WALL, {"plates": load(PLATES), "grime": load(GRIME)})
	_walls(wall)
	_corners(wall)
	_gantries(wall)
	_roof(wall)
	_sheet = _marks()
	_crates()
	_ships()
	_floor()
	_light_shafts()


func _skin(code: String, params: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = CineKit.shader(code)
	m.set_shader_parameter("to_hall", _home.affine_inverse())
	m.set_shader_parameter("cloud", load(CLOUD))
	for k: String in params:
		m.set_shader_parameter(k, params[k])
	_skins.append(m)
	return m


## ---------------------------------------------------------------- the walls

## Five metres of plain wall: ribs, plates one behind another, pipes.
static func _plain(kind: int) -> Mesh:
	var h := Heap.new()
	h.box(Vector3(5.0, TALL, 0.3), Vector3(0, TALL * 0.5, -0.75), _g(0.42), Basis.IDENTITY, 0x10)
	# the foot of it, a rail and a band of plates over that
	h.box(Vector3(5.0, 1.1, 0.7), Vector3(0, 0.55, -0.25), _g(0.30), Basis.IDENTITY, 0x14)
	h.box(Vector3(5.0, 0.22, 0.95), Vector3(0, 4.35, -0.25), _g(0.52), Basis.IDENTITY, 0x1C)
	h.box(Vector3(5.0, 0.5, 0.75), Vector3(0, 9.4, -0.35), _g(0.45), Basis.IDENTITY, 0x1C)
	h.box(Vector3(5.0, 0.9, 1.1), Vector3(0, 14.3, -0.25), _g(0.5), Basis.IDENTITY, 0x1C)
	h.box(Vector3(5.0, 0.25, 1.35), Vector3(0, 14.85, -0.2), _g(0.62), Basis.IDENTITY, 0x1C)
	h.box(Vector3(5.0, 0.7, 0.9), Vector3(0, 22.2, -0.3), _g(0.45), Basis.IDENTITY, 0x1C)
	# the rib between this bay and the next
	h.box(Vector3(0.55, TALL, 0.9), Vector3(-2.5, TALL * 0.5, -0.25), _g(0.5), Basis.IDENTITY, 0x13)
	h.box(Vector3(0.22, TALL, 0.2), Vector3(-2.5, TALL * 0.5, 0.28), _g(0.36), Basis.IDENTITY, 0x13)
	match kind:
		0:
			h.box(Vector3(3.6, 2.6, 0.22), Vector3(0.15, 2.75, -0.5), _g(0.5))
			h.box(Vector3(3.2, 3.8, 0.2), Vector3(0.1, 7.0, -0.5), _g(0.4))
			h.box(Vector3(3.6, 3.6, 0.3), Vector3(0.1, 11.8, -0.5), _g(0.5))
			h.box(Vector3(0.5, 6.4, 0.3), Vector3(-1.1, 18.4, -0.45), _g(0.42))
			h.box(Vector3(0.5, 6.4, 0.3), Vector3(1.1, 18.4, -0.45), _g(0.42))
			h.box(Vector3(3.8, 4.6, 0.22), Vector3(0.1, 25.6, -0.5), _g(0.46))
		1:
			for x in [-1.35, -0.45, 0.45, 1.35]:
				h.box(Vector3(0.3, 3.1, 0.34), Vector3(x, 2.7, -0.45), _g(0.42))
			h.box(Vector3(3.9, 4.4, 0.16), Vector3(0.0, 6.9, -0.52), _g(0.52))
			h.box(Vector3(1.2, 1.5, 0.45), Vector3(1.05, 6.2, -0.35), _g(0.36))
			h.rod(Vector3(-1.7, 0.4, 0.05), Vector3(-1.7, 14.0, 0.05), 0.16, _g(0.55))
			h.rod(Vector3(-1.25, 4.4, 0.0), Vector3(-1.25, 14.0, 0.0), 0.09, _g(0.4))
			h.box(Vector3(2.4, 3.4, 0.3), Vector3(0.7, 11.8, -0.5), _g(0.44))
			h.box(Vector3(4.2, 2.6, 0.2), Vector3(0.0, 17.0, -0.5), _g(0.5))
			h.box(Vector3(4.2, 2.8, 0.2), Vector3(0.0, 20.0, -0.5), _g(0.4))
			for x in [-1.3, 0.0, 1.3]:
				h.box(Vector3(0.7, 5.6, 0.3), Vector3(x, 25.6, -0.5), _g(0.42))
		2:
			h.box(Vector3(1.9, 3.0, 0.3), Vector3(-1.05, 2.7, -0.5), _g(0.46))
			h.box(Vector3(1.9, 3.0, 0.5), Vector3(1.15, 2.7, -0.42), _g(0.36))
			h.box(Vector3(1.7, 4.2, 0.3), Vector3(-1.1, 6.9, -0.5), _g(0.44))
			h.box(Vector3(1.7, 4.2, 0.18), Vector3(1.1, 6.9, -0.52), _g(0.54))
			h.box(Vector3(3.9, 0.7, 0.4), Vector3(0.0, 10.6, -0.45), _g(0.36))
			h.box(Vector3(3.9, 1.9, 0.22), Vector3(0.0, 12.4, -0.5), _g(0.5))
			h.rod(Vector3(1.9, 1.0, 0.05), Vector3(1.9, 28.0, 0.05), 0.2, _g(0.48))
			h.box(Vector3(3.0, 5.8, 0.24), Vector3(-0.4, 18.5, -0.5), _g(0.44))
			h.box(Vector3(3.0, 5.0, 0.36), Vector3(-0.4, 25.6, -0.46), _g(0.4))
	return h.mesh()


## What an upright strip hangs on, its foot at the strip's own middle.
static func _strip_pier(ledge: bool) -> Mesh:
	var h := Heap.new()
	h.box(Vector3(1.7, TALL, 1.0), Vector3(0, TALL * 0.5, -0.05), _g(0.40), Basis.IDENTITY, 0x13)
	h.box(Vector3(0.95, TALL, 0.35), Vector3(0, TALL * 0.5, 0.55), _g(0.30), Basis.IDENTITY, 0x13)
	h.box(Vector3(2.3, 1.5, 1.7), Vector3(0, 0.75, 0.1), _g(0.32), Basis.IDENTITY, 0x17)
	for y in [4.35, 9.4]:
		h.box(Vector3(2.0, 0.4, 1.3), Vector3(0, y, 0.05), _g(0.45))
	var top := LEDGE if ledge else STRIP.y
	var l := top - STRIP.x
	h.box(Vector3(0.62, l + 0.5, 0.14), Vector3(0, STRIP.x + l * 0.5, 0.78), _g(0.22))
	h.box(Vector3(0.36, l, 0.12), Vector3(0, STRIP.x + l * 0.5, 0.9), _g(1.0, 1.0))
	if ledge:
		h.box(Vector3(6.6, 0.3, 1.5), Vector3(0, LEDGE + 0.17, 0.5), _g(0.6))
		# (its edge catches the strip's light)
		h.box(Vector3(5.2, 0.07, 0.05), Vector3(0, LEDGE + 0.05, 1.27), _g(1.0, 0.22))
		h.box(Vector3(2.4, 0.08, 0.05), Vector3(0, LEDGE + 0.05, 1.28), _g(1.0, 0.36))
	return h.mesh()


## A window `w` wide with a truss across it, light behind: the middle of its
## sill is the origin.
static func _slot(w: float, shine: float) -> Mesh:
	var h := Heap.new()
	h.box(Vector3(w, SLOT_H, 0.05), Vector3(0, SLOT_H * 0.5, 0.08), _g(1.0, shine), Basis.IDENTITY, 0x10)
	for e in [-0.09, SLOT_H + 0.09]:
		h.box(Vector3(w + 0.7, 0.2, 0.5), Vector3(0, e, 0.18), _g(0.42), Basis.IDENTITY, 0x1F)
	for s in [-1.0, 1.0]:
		h.box(Vector3(0.35, SLOT_H + 0.38, 0.5), Vector3(s * (w * 0.5 + 0.17), SLOT_H * 0.5, 0.18), _g(0.42), Basis.IDENTITY, 0x13)
	# the zigzag, and the plate that hides every other gap of it at the ends
	var n := int(w / 1.28)
	var step := w / n
	for i in n:
		var x := -w * 0.5 + i * step
		h.bar(Vector2(x, 0.0), Vector2(x + step * 0.5, SLOT_H), 0.2, 0.11, 0.1, _g(0.2))
		h.bar(Vector2(x + step * 0.5, SLOT_H), Vector2(x + step, 0.0), 0.2, 0.11, 0.1, _g(0.2))
	return h.mesh()


## A bay of the wall with three windows one over another (its own middle at the
## origin): lapped plates between them, a dark upright at either side.
static func _slot_bay() -> Mesh:
	var h := Heap.new()
	var w := 9.6
	h.box(Vector3(w, TALL, 0.5), Vector3(0, TALL * 0.5, -0.1), _g(0.46), Basis.IDENTITY, 0x13)
	for r in ROWS.size():
		var y0: float = float(ROWS[r]) + SLOT_H + 0.35
		var y1: float = (float(ROWS[r + 1]) if r + 1 < ROWS.size() else TALL) - 0.35
		var n := 4
		for i in n:
			var hh := (y1 - y0) / n
			h.box(Vector3(w - 0.5, hh * 0.86, 0.22 + 0.10 * (i % 2)), Vector3(0, y0 + hh * (i + 0.5), 0.2), _g(0.46 + 0.05 * ((i * 7 + r * 3) % 3)))
		h.box(Vector3(1.4, 1.0, 0.3), Vector3(-2.6 + 2.1 * r, y0 + (y1 - y0) * 0.6, 0.35), _g(0.36))
	h.box(Vector3(w - 0.5, 4.2, 0.3), Vector3(0, 3.6, 0.2), _g(0.42))
	h.box(Vector3(w, 1.2, 0.9), Vector3(0, 0.6, 0.2), _g(0.3))
	return h.mesh()


## Two tall uprights with a lit recess between them, by the corner.
static func _corner_column() -> Mesh:
	var h := Heap.new()
	h.box(Vector3(5.6, TALL, 0.6), Vector3(0, TALL * 0.5, -0.4), _g(0.34), Basis.IDENTITY, 0x13)
	for x in [-2.1, 2.1]:
		h.box(Vector3(1.3, TALL, 1.7), Vector3(x, TALL * 0.5, 0.2), _g(0.4), Basis.IDENTITY, 0x13)
		h.box(Vector3(0.35, TALL, 0.4), Vector3(x + 0.35, TALL * 0.5, 1.2), _g(0.28), Basis.IDENTITY, 0x13)
		for y in [3.4, 9.2, 15.0, 20.8]:
			h.box(Vector3(1.6, 0.5, 2.0), Vector3(x, y, 0.25), _g(0.48))
	h.box(Vector3(2.3, 11.5, 0.1), Vector3(0, 15.6, 0.0), Color(0.78, 0.86, 1.0, 0.20), Basis.IDENTITY, 0x10)
	for y in [9.8, 21.5]:
		h.box(Vector3(2.9, 0.5, 0.8), Vector3(0, y, 0.2), _g(0.42))
	return h.mesh()


func _walls(mat: Material) -> void:
	var plain := [[], [], []]
	var k := 0
	for i in PLAN.size():
		var long := _wall_long(i)
		var n := maxi(1, roundi(long / 5.0))
		for j in n:
			var x := _on_wall(i, long * (j + 0.5) / n)
			x.basis = x.basis * Basis.from_scale(Vector3(long / n / 5.0, 1, 1))
			(plain[(k * 7 + k / 3 + i) % 3] as Array).append(x)
			k += 1
	for i in 3:
		_put(_plain(i), mat, plain[i], shell)
	# The strips.
	var lines := []
	var bare := []
	var ledged := []
	for x: float in STRIPS:
		var on := _on_wall(0, x - (PLAN[0] as Vector2).x)
		(ledged if x > 40.0 or x < 1.0 else bare).append(on)
		lines.append(_line(on, STRIP.x, LEDGE if x > 40.0 or x < 1.0 else STRIP.y))
	for e: Array in FAR_STRIPS:
		var on := _on_wall(int(e[0]), float(e[1]))
		ledged.append(on)
		lines.append(_line(on, STRIP.x, LEDGE))
	_put(_strip_pier(false), mat, bare, shell)
	_put(_strip_pier(true), mat, ledged, shell)
	# (the upper row, on the same piers)
	var h := Heap.new()
	var l := STRIP.y - STRIP.x
	h.box(Vector3(0.62, l + 0.5, 0.14), Vector3(0, STRIP.x + l * 0.5, 0.78), _g(0.22))
	h.box(Vector3(0.36, l, 0.12), Vector3(0, STRIP.x + l * 0.5, 0.9), _g(1.0, 1.0))
	var upper := []
	for e: Array in FAR_STRIPS:
		var on := _on_wall(int(e[0]), float(e[1]), HIGH_STRIP)
		upper.append(on)
		lines.append(_line(on, STRIP.x, STRIP.y))
	_put(h.mesh(), mat, upper, shell)
	mat.set_shader_parameter("strips", lines)
	mat.set_shader_parameter("strip_n", lines.size())
	# The windows between them, and the bays with three.
	var low := []
	for x in [-52.5, -37.5, -22.5, -7.5, 7.2, 22.5, 36.4, 50.2, 63.6]:
		low.append(_on_wall(0, x - (PLAN[0] as Vector2).x, SLOT_Y) * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.15)))
	for e in [[1, 39.5], [3, 9.0], [3, 23.0], [4, 14.0], [4, 34.0]]:
		low.append(_on_wall(e[0], e[1], SLOT_Y))
	_put(_slot(8.2, 0.24), mat, low, shell)
	var bays := []
	var rows := []
	for e in [[1, 11.5], [1, 25.3], [6, 58.0]]:
		bays.append(_on_wall(e[0], e[1]))
		for y: float in ROWS:
			rows.append(_on_wall(e[0], e[1], y) * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.3)))
	_put(_slot_bay(), mat, bays, shell)
	_put(_slot(8.6, 0.38), mat, rows, shell)
	_put(_corner_column(), mat, [_on_wall(1, 3.6), _on_wall(1, 18.4), _on_wall(1, 32.0), _on_wall(3, 2.6), _on_wall(3, 16.0), _on_wall(3, 30.0)], shell)
	# Long soft panels on the wall at the far right.
	var p := Heap.new()
	for y in [10.4, 16.2]:
		p.box(Vector3(10.0, 2.1, 0.2), Vector3(0, y + 1.0, 0.3), _g(0.95, 0.20))
		for e in [-0.25, 2.25]:
			p.box(Vector3(10.6, 0.35, 0.8), Vector3(0, y + e, 0.35), _g(0.42))
	_put(p.mesh(), mat, [_on_wall(3, 9.0), _on_wall(3, 23.0)], shell)


## A post in every corner of the plan, so that no two walls just meet.
func _corners(mat: Material) -> void:
	var h := Heap.new()
	h.box(Vector3(2.4, TALL, 2.4), Vector3(0, TALL * 0.5, 0), _g(0.42), Basis.IDENTITY, 0x33)
	for a in 4:
		var turn := Basis(Vector3.UP, a * PI * 0.5)
		h.box(Vector3(0.5, TALL, 0.3), turn * Vector3(0, TALL * 0.5, 1.3), _g(0.34), turn, 0x13)
	for y in [0.7, 4.4, 9.4, 14.5, 22.2]:
		h.box(Vector3(2.9, 0.7, 2.9), Vector3(0, y, 0), _g(0.46))
	var at := []
	for i in PLAN.size():
		var on := _on_wall(i, 0.0)
		var back := _on_wall((i + PLAN.size() - 1) % PLAN.size(), 0.0)
		var mid := (on.basis.z + back.basis.z).normalized()
		at.append(Transform3D(Basis(Vector3.UP.cross(mid), Vector3.UP, mid), on.origin))
	_put(h.mesh(), mat, at, shell)


## An upright light as the walls' shader wants it: its middle, half as long.
static func _line(on: Transform3D, y0: float, y1: float) -> Vector4:
	var p := on * Vector3(0, 0, 0.95)
	return Vector4(p.x, on.origin.y + (y0 + y1) * 0.5, p.z, (y1 - y0) * 0.5)


## ---------------------------------------------------------------- the galleries

## A gallery that hangs along a wall: a band of lit panels round its top, small
## windows under it. `line`: its front, corner by corner (x along the wall, z
## out from it), `y`: the band's lower edge, `band`: how high that is.
static func _gallery(line: Array, y: float, band: float, foot: float) -> Mesh:
	var h := Heap.new()
	for i in line.size() - 1:
		var a: Vector2 = line[i]
		var b: Vector2 = line[i + 1]
		var way := b - a
		var l := way.length()
		if l < 0.05:
			continue
		var turn := Basis(Vector3.UP, -way.angle())
		var nn := turn * Vector3.BACK
		var mid := Vector3((a.x + b.x) * 0.5, 0.0, (a.y + b.y) * 0.5)
		# the front, its bulkhead and the lips over and under the band
		h.box(Vector3(l, y - foot, 0.5), mid + Vector3(0, (y + foot) * 0.5, 0) - nn * 0.45, _g(0.5), turn, 0x13)
		h.box(Vector3(l + 0.1, 0.22, 0.9), mid + Vector3(0, y - 0.13, 0) - nn * 0.2, _g(0.55), turn)
		h.box(Vector3(l + 0.1, 0.3, 1.0), mid + Vector3(0, y + band + 0.15, 0) - nn * 0.2, _g(0.4), turn)
		h.box(Vector3(l, 2.6, 0.5), mid + Vector3(0, y + band + 1.6, 0) - nn * 0.6, _g(0.38), turn, 0x13)
		h.box(Vector3(l + 0.1, 0.35, 1.1), mid + Vector3(0, foot + 0.15, 0) - nn * 0.25, _g(0.58), turn)
		h.box(Vector3(l, 0.16, 0.7), mid + Vector3(0, foot + (y - foot) * 0.42, 0) - nn * 0.3, _g(0.5), turn)
		# the band's panels, no two quite as bright
		var n := maxi(1, roundi(l / 1.12))
		for j in n:
			var x := (j + 0.5) / n * l - l * 0.5
			var lit := 0.66 + 0.20 * fposmod(sin(i * 5.1 + j * 12.9898) * 43758.5, 1.0)
			h.box(Vector3(l / n * 0.90, band * 0.94, 0.1), mid + Vector3(0, y + band * 0.5, 0) + turn * Vector3(x, 0, 0.0), _g(1.0, lit), turn, 0x10)
			h.box(Vector3(l / n * 0.1, band, 0.16), mid + Vector3(0, y + band * 0.5, 0) + turn * Vector3(x + l / n * 0.5, 0, 0.0), _g(1.0, 0.40), turn, 0x13)
		# small windows in pairs of three, dark openings below them
		var g := maxi(1, floori(l / 6.0))
		for j in g:
			var x0 := (j + 0.5) / g * l - l * 0.5
			h.box(Vector3(3.4, 2.5, 0.12), mid + Vector3(0, y - 2.0, 0) + turn * Vector3(x0, 0, -0.18), _g(0.16), turn)
			for q in 3:
				h.box(Vector3(0.62, 0.42, 0.1), mid + Vector3(0, y - 0.72, 0) + turn * Vector3(x0 - 1.0 + q * 1.0, 0, -0.08), _g(1.0, 0.45), turn, 0x10)
				h.box(Vector3(0.18, 2.3, 0.3), mid + Vector3(0, y - 2.1, 0) + turn * Vector3(x0 - 0.5 + q * 1.0, 0, -0.05), _g(0.42), turn)
	return h.mesh()


func _gantries(mat: Material) -> void:
	# Along the wall with the strips: it steps out, then bows back a little.
	var from := (PLAN[0] as Vector2).x
	var one := _gallery([Vector2(38.1, 0.7), Vector2(38.1, 1.1), Vector2(45.6, 1.4), Vector2(45.9, 2.3), Vector2(52.0, 2.6), Vector2(57.6, 2.4), Vector2(64.2, 2.9), Vector2(64.2, 0.4)].map(
			func(p: Vector2) -> Vector2: return Vector2(p.x - from, p.y)), 18.2, 1.6, LEDGE + 0.3)
	_put(one, mat, [_on_wall(0, 0.0)], shell)
	# On the wall with the windows, and round its end.
	var two := _gallery([Vector2(32.0, 0.0), Vector2(32.0, 1.1), Vector2(46.4, 1.1), Vector2(48.1, 0.0), Vector2(48.1, -17.0)], 19.65, 1.45, 15.6)
	_put(two, mat, [_on_wall(1, 0.0)], shell)


## ---------------------------------------------------------------- the roof

func _roof(mat: Material) -> void:
	# One bay of a girder that spans the hall, 8 m long.
	var h := Heap.new()
	for y in [0.0, 2.6]:
		h.box(Vector3(8.0, 0.36, 0.6), Vector3(0, y, 0), _g(0.42), Basis.IDENTITY, 0x3C)
	for i in 4:
		var x := -4.0 + i * 2.0
		h.bar(Vector2(x, 0.0), Vector2(x + 1.0, 2.6), 0.0, 0.16, 0.2, _g(0.36))
		h.bar(Vector2(x + 1.0, 2.6), Vector2(x + 2.0, 0.0), 0.0, 0.16, 0.2, _g(0.36))
	h.rod(Vector3(-4, 0.9, 0.5), Vector3(4, 0.9, 0.5), 0.17, _g(0.5), 6)
	var bays := []
	for z in range(6, 118, 12):
		for x in range(-60, 92, 8):
			if _inside(Vector2(x + 4.0, z)):
				bays.append(Transform3D(Basis.IDENTITY, Vector3(x + 4.0, TALL - 3.4, z)))
	for x in range(-50, 92, 20):
		for z in range(4, 118, 8):
			if _inside(Vector2(x, z)):
				bays.append(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(x, TALL - 3.0, z)))
	_put(h.mesh(), mat, bays, shell)
	# The roof's plates, one 8 by 12 m, and what hangs under them.
	var r := Heap.new()
	r.box(Vector3(8.0, 0.4, 12.0), Vector3(0, 0.2, 0), _g(0.30), Basis.IDENTITY, 0x08)
	r.box(Vector3(6.4, 0.3, 4.6), Vector3(0, -0.1, -3.0), _g(0.36))
	r.box(Vector3(6.4, 0.3, 4.6), Vector3(0, -0.1, 3.0), _g(0.26))
	r.rod(Vector3(-2.6, -0.8, -6), Vector3(-2.6, -0.8, 6), 0.3, _g(0.44), 8)
	r.rod(Vector3(-1.7, -0.6, -6), Vector3(-1.7, -0.6, 6), 0.14, _g(0.36), 6)
	var plates := []
	for z in range(0, 124, 12):
		for x in range(-60, 100, 8):
			if _inside(Vector2(x, z), 9.0):
				plates.append(Transform3D(Basis.IDENTITY, Vector3(x, TALL, z)))
	_put(r.mesh(), mat, plates, shell)
	# The openings the light comes from.
	var o := Heap.new()
	o.box(Vector3(2.0, 0.06, 2.0), Vector3(0, 0.1, 0), _g(1.0, 0.62), Basis.IDENTITY, 0x08)
	for i in 7:
		o.box(Vector3(0.035, 0.30, 2.0), Vector3(-0.86 + i * 0.287, -0.15, 0), _g(0.5))
	for i in 2:
		o.box(Vector3(2.0, 0.34, 0.07), Vector3(0, -0.2, -0.34 + i * 0.68), _g(0.42))
	for s in [-1.0, 1.0]:
		o.box(Vector3(0.2, 0.7, 2.4), Vector3(s * 1.1, -0.3, 0), _g(0.4))
		o.box(Vector3(2.4, 0.7, 0.2), Vector3(0, -0.3, s * 1.1), _g(0.4))
	for last in [false, true]:
		var to := (_away if last else _home).affine_inverse()
		var tops := []
		for e: Array in (SHAFTS_LAST if last else SHAFTS):
			tops.append(Transform3D(Basis.IDENTITY, to * Vector3(e[0], TALL - 3.6, e[1])) * Transform3D(Basis.from_scale(Vector3(float(e[3]) * 0.9, 1, float(e[3]) * 0.9)), Vector3.ZERO))
		_only[_put(o.mesh(), mat, tops, shell)] = [LAST] if last else []


static func _inside(p: Vector2, margin := 0.0) -> bool:
	var poly := PackedVector2Array()
	for c: Vector2 in PLAN:
		poly.append(c)
	if Geometry2D.is_point_in_polygon(p, poly):
		return true
	if margin <= 0.0:
		return false
	for i in poly.size():
		if Geometry2D.get_closest_point_to_segment(p, poly[i], poly[(i + 1) % poly.size()]).distance_to(p) < margin:
			return true
	return false


## ---------------------------------------------------------------- the deck

func _floor() -> void:
	_sheet.generate_mipmaps()
	_deck = _skin(DECK, {"plates": load(PLATES), "grime": load(GRIME), "marks": ImageTexture.create_from_image(_sheet)})
	var to_hall := _home.affine_inverse()
	var ws := []
	for x: float in STRIPS:
		ws.append(Vector3(x, STRIP.x, LEDGE if x > 40.0 or x < 1.0 else STRIP.y))
	_deck.set_shader_parameter("wall_strips", ws)
	# In tiles: a mesh takes eight lamps of a kind at the most.
	var side := 26.0
	for i in range(-3, 5):
		for j in range(-3, 5):
			var at := Vector3(i * side, 0.0, j * side)
			var c := to_hall * at
			if not _inside(Vector2(c.x, c.z), side * 0.75):
				continue
			var m := MeshInstance3D.new()
			var pm := PlaneMesh.new()
			pm.size = Vector2(side, side)
			m.mesh = pm
			m.position = at
			m.material_override = _deck
			m.layers |= DECK_LAYER
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(m)


## What is painted on the deck, as a sheet laid over MARKS: red in r, and in g
## the shadows under what always stands there, in b and a those of what is only
## there in the first cut or the last.
static func _marks() -> Image:
	var img := Image.create_empty(int(MARKS.size.x * MARK_PX), int(MARKS.size.y * MARK_PX), false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var red := Color(1, 0, 0, 0)
	var none := Color(0, 0, 0, 0)
	var put := func(x0: float, z0: float, x1: float, z1: float, c: Color) -> void:
		img.fill_rect(Rect2i(roundi((x0 - MARKS.position.x) * MARK_PX), roundi((z0 - MARKS.position.y) * MARK_PX), roundi((x1 - x0) * MARK_PX), roundi((z1 - z0) * MARK_PX)), c)
	# Letters as large as a gunship's bay, beside the ring: a frame with a block in
	# it, a tall one with a foot and a head, what is left of a third.
	put.call(2.2, 38.9, 6.4, 43.1, red)
	put.call(3.1, 39.8, 5.5, 42.2, none)
	put.call(3.8, 40.5, 4.8, 41.5, red)
	put.call(4.9, 34.0, 5.8, 37.9, red)
	put.call(2.9, 35.5, 4.9, 36.4, red)
	put.call(2.0, 34.6, 2.9, 38.1, red)
	put.call(2.2, 28.8, 5.8, 29.7, red)
	put.call(2.2, 31.6, 5.8, 32.5, red)
	put.call(3.6, 29.7, 4.5, 31.6, red)
	put.call(0.7, 33.4, 1.0, 41.0, red)
	put.call(-1.2, 36.4, 0.7, 36.6, red)
	# Lanes.
	for e in [[24.8, 3.0, 25.15, 72.0], [26.7, 3.0, 26.9, 72.0], [-30.0, 45.3, 24.0, 45.6], [-30.0, 47.0, 24.0, 47.15], [50.0, 6.0, 50.35, 72.0],
			[-14.5, 4.0, -14.15, 72.0], [-30.0, 24.2, 24.0, 24.35], [27.8, 23.7, 70.0, 24.5], [27.0, 60.0, 70.0, 60.3]]:
		put.call(e[0], e[1], e[2], e[3], red)
	# The berths where the other pools lie.
	for at in [Vector2(40.4, 48.9), Vector2(33.5, 12.0)]:
		put.call(at.x - 1.9, at.y - 1.9, at.x + 1.9, at.y + 1.9, red)
		put.call(at.x - 1.1, at.y - 1.1, at.x + 1.1, at.y + 1.1, none)
		put.call(at.x - 0.4, at.y - 0.5, at.x + 1.9, at.y + 0.4, red)
	return img


## The soft shadow of a thing `size` large (x, z) that stands at `at`: into the
## sheet's channel `ch`, as dark as `deep`, `soft` metres to nothing.
func _shade(at: Transform3D, size: Vector2, soft: float, deep: float, ch: int) -> void:
	var on := (_away if ch == FINAL else _home).affine_inverse() * at
	if ch != FINAL:
		on.origin -= Vector3(SLIP.x, 0.0, SLIP.y)
	var back := on.affine_inverse()
	var mid := (Vector2(on.origin.x, on.origin.z) - MARKS.position) * MARK_PX
	var r := (size.length() * 0.5 + soft) * MARK_PX
	for y in range(maxi(0, floori(mid.y - r)), mini(_sheet.get_height(), ceili(mid.y + r))):
		for x in range(maxi(0, floori(mid.x - r)), mini(_sheet.get_width(), ceili(mid.x + r))):
			var p := back * Vector3((x + 0.5) / MARK_PX + MARKS.position.x, 0.0, (y + 0.5) / MARK_PX + MARKS.position.y)
			var d := Vector2(maxf(absf(p.x) - size.x * 0.5, 0.0), maxf(absf(p.z) - size.y * 0.5, 0.0)).length() / soft
			if d < 1.0:
				var c := _sheet.get_pixel(x, y)
				c[ch] = maxf(c[ch], deep * (1.0 - d) * (1.0 - d))
				_sheet.set_pixel(x, y, c)


## ---------------------------------------------------------------- the light

func _light_shafts() -> void:
	var cyl := CylinderMesh.new()
	cyl.top_radius = 1.0
	cyl.bottom_radius = 1.0
	cyl.height = 1.0
	cyl.radial_segments = 24
	cyl.rings = 0
	var top := TALL - 3.7
	for last in [false, true]:
		for e: Array in (SHAFTS_LAST if last else SHAFTS):
			var m := MeshInstance3D.new()
			m.mesh = cyl
			var r := maxf(e[2], e[3]) * 1.12 * 1.04
			m.transform = Transform3D(Basis.from_scale(Vector3(r, top, r)), Vector3(e[0], top * 0.5, e[1]))
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var mat := CineKit.shader_mat(SHAFT, {"cloud": load(CLOUD), "foot": Vector3(e[0], 0.0, e[1]), "high": top, "r0": e[2], "r1": e[3], "power": e[5], "low": e[6]})
			mat.render_priority = 4
			m.material_override = mat
			add_child(m)
			_shafts.append([m, e, last])


## Which shafts and pools there are in a cut.
func _pools_for(cut: int) -> void:
	var list := []
	var to := shell.transform.affine_inverse()
	for s: Array in _shafts:
		var e: Array = s[1]
		var there: bool = bool(s[2]) == (cut == LAST) and ((e[7] as Array).is_empty() or (e[7] as Array).has(cut))
		(s[0] as Node3D).visible = there
		if there:
			var h := to * Vector3(e[0], 0.0, e[1])
			list.append(Vector4(h.x, h.z, e[2], e[4]))
	var n := list.size()
	while list.size() < 12:
		list.append(Vector4.ZERO)
	for m in _skins:
		m.set_shader_parameter("to_hall", to)
		m.set_shader_parameter("pools", list)
		m.set_shader_parameter("pool_n", n)


## ---------------------------------------------------------------- cargo

## A crate, a metre and a fifth each way: dark boards in a pale frame, a brace
## across every side. Colour: r how open it lies, g a bar of the frame.
static func _crate(plain: bool) -> Mesh:
	var h := Heap.new()
	var s := 1.2
	var hs := s * 0.5
	var mid := Vector3(0, hs, 0)
	var w := 0.10
	h.box(Vector3.ONE * (s - (0.02 if plain else 0.09)), mid, Color(0.95, 0.0, 0.0))
	if plain:
		for y in [0.05, s - 0.05]:
			h.box(Vector3(s, 0.1, s), Vector3(0, y, 0), Color(1, 0.6, 0))
		return h.mesh()
	var bar := Color(1, 1, 0)
	for a in [-1.0, 1.0]:
		for b in [-1.0, 1.0]:
			h.box(Vector3(w, s, w), mid + Vector3(a, 0, b) * (hs - w * 0.5), bar)
			h.box(Vector3(s - w * 2.0, w, w), mid + Vector3(0, a, b) * (hs - w * 0.5), bar)
			h.box(Vector3(w, w, s - w * 2.0), mid + Vector3(a, b, 0) * (hs - w * 0.5), bar)
	var t := Color(0.9, 0.72, 0)
	var q := s - w * 2.0
	var l := q * 1.4142
	for i in 4:
		var turn := Basis(Vector3.UP, i * PI * 0.5)
		h.box(Vector3(l - 0.06, 0.075, 0.03), mid + turn * Vector3(0, 0, hs - 0.036), t, turn * Basis(Vector3.BACK, PI * 0.25 * (1.0 if i % 2 == 0 else -1.0)))
	for i in 2:
		h.box(Vector3(l - 0.06, 0.03, 0.075), mid + Vector3(0, hs - 0.036, 0), t, Basis(Vector3.UP, PI * 0.25 + i * PI * 0.5))
	return h.mesh()


## Stacks: [x, z, turn, how large a crate, [[along, out, level, plain], ...],
## cuts (all but the last: [])]. Along and out count in crates.
const CARGO := [
	# behind the ring's left
	[-9.9, -1.2, 8.0, 0.95, [[0, 0, 0, 0], [1.08, 0.1, 0, 0], [-1.12, -0.1, 0, 1], [0.1, -1.16, 0, 0], [1.16, -1.12, 0, 1], [0.16, -1.08, 1, 0], [1.12, -1.08, 1, 0], [1.0, -1.1, 2, 0], [-1.0, -1.1, 0, 0], [-1.08, -1.16, 1, 1], [2.3, -0.9, 0, 0], [2.2, 0.2, 0, 1]], []],
	[-13.2, -8.4, 32.0, 0.95, [[0, 0, 0, 0], [1.08, 0, 0, 0], [0.33, 0.05, 1, 0], [2.25, 0.2, 0, 1]], []],
	[-12.4, -4.6, 20.0, 0.95, [[0, 0, 0, 1], [0.1, -1.12, 0, 0]], []],
	[-14.4, -14.4, 45.0, 0.95, [[0, 0, 0, 0], [1.05, 0, 0, 0], [0.42, 0, 1, 0], [-1.08, 0.1, 0, 1]], []],
	[-19.4, 0.4, -12.0, 0.95, [[0, 0, 0, 0], [1.08, 0.1, 0, 0], [0.58, 0, 1, 0], [-1.16, 0, 0, 1]], []],
	[-33.0, -24.5, 45.5, 1.2, [[0, 0, 0, 0], [1.08, 0, 0, 1], [0.5, 0, 1, 0], [2.7, 0.2, 0, 0]], []],
	[12.0, -31.2, 20.0, 1.2, [[0, 0, 0, 1], [1.16, 0, 0, 1], [0.0, 0, 1, 1]], []],
	# beside the shuttle
	[13.6, 5.2, -38.0, 0.85, [[-1.1, 0, 0, 0], [0, 0.05, 0, 0], [1.06, 0, 0, 0], [-0.5, -0.05, 1, 0], [0.6, 0, 1, 0]], [0]],
	[17.6, 0.6, 25.0, 0.85, [[0, 0, 0, 1], [1.16, 0, 0, 0]], [0]],
	# where the last cut looks down on them
	[14.7, 8.9, 28.0, 0.7, [[-1.15, 0.0, 0, 0], [-0.35, 0.72, 0, 0], [0.75, 0.6, 0, 0], [1.85, 0.3, 0, 1], [0.0, -0.4, 1, 0], [0.8, 0.35, 1, 0], [-0.1, -0.5, 0, 0], [0.95, -0.5, 0, 0]], [11]],
	[20.4, 9.4, -24.0, 0.7, [[0, 0, 0, 1], [0.08, 0.05, 1, 1]], [11]],
	[28.7, -0.5, 6.0, 0.62, [[0, 0, 0, 1]], [11]],
	[16.9, -25.6, 14.0, 0.66, [[0, 0, 0, 1], [1.1, 0.1, 0, 1], [0.2, 0.0, 1, 1]], [11]],
	[-8.2, 3.4, 30.0, 0.78, [[0, 0, 0, 0], [1.08, 0.1, 0, 0], [-1.08, 0.0, 0, 1], [0.2, 0.0, 1, 0]], [11]],
	[-5.6, 1.4, 40.0, 0.78, [[0, 0, 0, 0], [1.08, 0, 0, 0], [0.2, 0.05, 1, 0], [1.2, -0.02, 1, 0], [0.5, 0.0, 2, 0], [2.2, 0.2, 0, 1]], [11]],
]


func _crates() -> void:
	var mat := _skin(THING, {"grime": load(GRIME), "boxes": true})
	var made := [_crate(false), _crate(true)]
	var sets := {}
	var k := 0
	for e: Array in CARGO:
		var key := str(e[5])
		if not sets.has(key):
			sets[key] = [[[], []], [[], []], e[5]]
		var stack := Transform3D(Basis(Vector3.UP, deg_to_rad(float(e[2]))), Vector3(e[0], 0.0, e[1]))
		var big: float = e[3]
		var ch := ALWAYS if (e[5] as Array).is_empty() else (FINAL if (e[5] as Array).has(LAST) else FIRST)
		for c: Array in e[4]:
			k += 1
			var kind := int(c[3])
			var x := stack * Transform3D(Basis(Vector3.UP, sin(k * 2.7) * 0.09 + PI * 0.5 * (k % 4)).scaled(Vector3.ONE * big), Vector3(c[0], c[2], c[1]) * big)
			(sets[key][0][kind] as Array).append(x)
			(sets[key][1][kind] as Array).append(Color(fposmod(k * 0.37, 1.0), fposmod(k * 0.61, 1.0), 1.0 if kind == 1 else 0.0, fposmod(k * 0.43, 1.0)))
			if int(c[2]) == 0:
				_shade(x.orthonormalized(), Vector2(big, big) * 1.02, 0.55 * big, 0.85, ch)
	for key: String in sets:
		for kind in 2:
			var list: Array = sets[key][0][kind]
			if list.is_empty():
				continue
			var n := _put(made[kind], mat, list, self, sets[key][1][kind])
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			_only[n] = sets[key][2]


## ---------------------------------------------------------------- the ships

## A ship (tools/bake_brief_hall.gd) with its paint changed for the hall's (THING).
func _ship(called: String, tint: Vector3, bake: float, grey := 0.0, even := 0.0, soil := 0.0) -> Mesh:
	var out: Mesh = (load("res://assets/models/brief_%s.res" % called) as Mesh).duplicate()
	for i in out.get_surface_count():
		var b := out.surface_get_material(i) as StandardMaterial3D
		var p := {"grime": load(GRIME), "bake": bake, "grey": grey, "even": even, "soil": soil, "gloss": clampf(b.roughness, 0.4, 1.0),
			"tint": Vector3(b.albedo_color.r, b.albedo_color.g, b.albedo_color.b) * tint}
		var skin := "res://assets/models/brief_%s_p%d.jpg" % [called, i]
		if ResourceLoader.exists(skin):
			p["skin"] = load(skin)
		out.surface_set_material(i, _skin(THING, p))
	return out


## The same for a model with its own paint on it.
func _dress(ship: Node3D, tint: Vector3, bake: float, grey: float) -> void:
	var made := {}
	for mi: MeshInstance3D in ship.find_children("*", "MeshInstance3D", true, false):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in mi.mesh.get_surface_count():
			var b := mi.get_active_material(i) as BaseMaterial3D
			if not made.has(b):
				var p := {"grime": load(GRIME), "bake": bake, "grey": grey, "gloss": 0.7, "tint": tint}
				if b != null and b.albedo_texture != null:
					p["skin"] = b.albedo_texture
				elif b != null:
					p["tint"] = Vector3(b.albedo_color.r, b.albedo_color.g, b.albedo_color.b) * 0.4
				made[b] = _skin(THING, p)
			mi.set_surface_override_material(i, made[b])


func _stand(mesh: Mesh, at: Transform3D, cuts: Array) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.transform = at
	add_child(m)
	_only[m] = cuts
	return m


## The shuttle whose nose hangs over the camera as it begins, her ramp down:
## [x, z, the way the nose points (0: -z, more of it to the left)]. A second one
## stands across the hall.
const SHUTTLE := [18.5, 8.5, 115.0]
const SHUTTLE_FAR := [27.2, -12.9, 70.0]
## Fighters, and how high over the deck the middle of one is on its legs.
const FIGHTER_UP := 2.6
const FIGHTERS := [[28.0, -31.0, -86.0], [49.0, -36.0, -80.0]]
const FIGHTERS_LAST := [[30.8, -21.8, -86.0], [51.6, -26.5, -82.0]]


## A gunship that only stands behind the men where the camera looks out into the
## hall: her place then, cut by cut.
const GUEST := {3: [11.5, -3.0, 180.0], 5: [15.8, 13.4, -160.0], 6: [9.0, -1.5, 60.0], 8: [11.0, -3.0, 75.0]}


func _ships() -> void:
	_guest = Models.load_model(CineLaat.MODELS)
	for ball: Node in BriefLift.apart(_guest, BriefLift._of_turret, "Turret"):
		ball.free()
	_dress(_guest, Vector3(0.72, 0.71, 0.66), 1.35, 0.35)
	add_child(_guest)
	_only[_guest] = GUEST.keys()
	var at := _stood(SHUTTLE)
	_stand(_ship("shuttle", Vector3(0.44, 0.44, 0.38), 1.6, 0.85, 0.75), at, [0])
	_shade(at, Vector2(6.0, 15.0), 3.0, 0.8, FIRST)
	at = _stood(SHUTTLE_FAR)
	_stand(_ship("shuttle", Vector3(0.60, 0.61, 0.52), 2.0, 0.85, 0.55), at, [0])
	_shade(at, Vector2(6.0, 15.0), 3.0, 0.7, FIRST)
	var fighter := _wings_level(_ship("fighter", Vector3(0.50, 0.49, 0.47), 0.62, 0.65, 0.45, 0.8))
	var legs := _fighter_legs()
	var strip := BoxMesh.new()
	strip.size = Vector3(0.12, 0.10, 0.9)
	strip.material = _skin(THING, {"tint": Vector3(1.0, 0.93, 0.82), "bake": 2.6})
	for last in [false, true]:
		for e: Array in (FIGHTERS_LAST if last else FIGHTERS):
			at = _stood(e)
			_shade(at, Vector2(4.0, 11.0), 2.5, 0.6, FINAL if last else ALWAYS)
			var up := at * Transform3D(Basis.IDENTITY, Vector3(0, FIGHTER_UP, 0))
			for part: Mesh in [fighter, legs]:
				_stand(part, up, [LAST] if last else [])
			_stand(strip, up * Transform3D(Basis.IDENTITY, Vector3(9.92, -0.72, 0.3)), [LAST] if last else [])


## The lower of its wings folded up to the others, as on every ship that has
## landed: what droops of it comes up again, the more the further out it is.
static func _wings_level(was: Mesh) -> ArrayMesh:
	var out := ArrayMesh.new()
	for i in was.get_surface_count():
		var a := was.surface_get_arrays(i)
		var at: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		for k in at.size():
			var far := absf(at[k].x)
			if far > 3.6 and at[k].y < (-0.97 if far > 8.0 else -0.6):
				at[k].y += (far - 3.6) * 0.10
		a[Mesh.ARRAY_VERTEX] = at
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		out.surface_set_material(i, was.surface_get_material(i))
	return out


## The three legs it stands on, with their pads.
func _fighter_legs() -> Mesh:
	var h := Heap.new()
	for foot: Vector3 in [Vector3(0.0, -FIGHTER_UP, -5.2), Vector3(2.1, -FIGHTER_UP, 0.6), Vector3(-2.1, -FIGHTER_UP, 0.6)]:
		h.rod(foot + Vector3(0, 0.05, 0), foot + Vector3(0, 1.75, 0.12), 0.07, _g(0.5), 8)
		h.rod(foot + Vector3(0, 0.55, 0.03), foot + Vector3(0, 1.75, 0.75), 0.045, _g(0.5), 6)
		h.box(Vector3(0.42, 0.09, 0.70), foot + Vector3(0, 0.045, 0), _g(0.5))
	var m := h.mesh()
	m.surface_set_material(0, _skin(THING, {"tint": Vector3(0.10, 0.10, 0.105)}))
	return m


static func _stood(e: Array) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(float(e[2]))), Vector3(e[0], 0.0, e[1]))


## ---------------------------------------------------------------- every frame

func frame(_t: float, cut: int, _dt: float, s: CineShot) -> void:
	if cut != _cut:
		_cut = cut
		shell.transform = _away if cut == LAST else _home
		_pools_for(cut)
		for n: Node3D in _only:
			var cuts: Array = _only[n]
			n.visible = cuts.has(cut) or (cuts.is_empty() and cut != LAST)
		var from := MARKS.position + (Vector2.ZERO if cut == LAST else SLIP)
		_deck.set_shader_parameter("marks_at", Vector4(from.x, from.y, MARKS.size.x, MARKS.size.y))
		_deck.set_shader_parameter("shade", Vector3(0, 0, 1) if cut == LAST else Vector3(1, 1 if cut == 0 else 0, 0))
		_environment(cut, s.env)
		for m in _skins:
			m.set_shader_parameter("dim", DIM[cut])
			m.set_shader_parameter("foot_air", 0.95 if cut == 0 else 0.36)
		if GUEST.has(cut):
			_guest.transform = _stood(GUEST[cut]).translated(Vector3(0.0, CineBrief.SHIP_UP, 0.0))
		_deck.set_shader_parameter("ring", 1.0 if cut == 0 else 0.0)
		_deck.set_shader_parameter("faded", 1.0 if cut == LAST or cut == 1 else 0.0)
		if cut == 0:
			_deck.set_shader_parameter("foot_air", 0.85)
		_deck.set_shader_parameter("base", 0.044 if cut == 0 else (0.084 if cut == LAST else 0.062))


## What the walls are worth to a camera that is opened more, or less: once the
## cut's lamps are set.
func expose(env: Environment) -> void:
	var level := BRIGHT / maxf(env.tonemap_exposure, 0.05)
	if absf(level - _level) > 0.001:
		_level = level
		for m in _skins:
			m.set_shader_parameter("level", level)
		for e: Array in _shafts:
			((e[0] as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("level", level)


const KEPT := ["background_color", "ambient_light_color", "ambient_light_energy", "tonemap_mode", "tonemap_exposure", "fog_enabled", "fog_light_color", "fog_light_energy",
	"fog_density", "fog_sky_affect", "glow_enabled", "glow_intensity", "glow_bloom", "glow_hdr_threshold", "glow_strength", "fog_mode", "fog_depth_begin", "fog_depth_end", "fog_depth_curve"]


## The first cut and the last have the hall's own air and exposure; between
## them the environment is left as it was.
func _environment(cut: int, env: Environment) -> void:
	if cut != 0 and cut != 11:
		for k: String in _was:
			env.set(k, _was[k])
		_was = {}
		return
	if _was.is_empty():
		for k: String in KEPT:
			_was[k] = env.get(k)
	env.background_color = Color("0b0b0d")
	env.ambient_light_color = Color("8f949c")
	env.ambient_light_energy = 0.16
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = BRIGHT
	env.fog_enabled = true
	# (the haze of the walls, for what takes the scene's fog; this renderer
	# reads the fog's colour as it is, not as sRGB)
	env.fog_light_color = Color(0.342, 0.338, 0.340)
	env.fog_light_energy = 0.38 if cut == 0 else 0.62
	env.fog_density = 0.0125
	if cut == 11:
		env.fog_mode = Environment.FOG_MODE_DEPTH
		env.fog_depth_begin = 9.0
		env.fog_depth_end = 90.0
		env.fog_depth_curve = 1.0
		env.fog_density = 0.75
	env.fog_sky_affect = 0.0
	env.glow_enabled = true
	env.glow_intensity = 1.1
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 0.6
