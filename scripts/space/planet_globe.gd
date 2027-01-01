class_name PlanetGlobe
extends Node3D

## The world under a space battle. Every planet has a face of its own: seas,
## land, mountains, ice, storms, city lights and lava, worked out from a few
## numbers in WORLDS (below) and painted once, when the battle opens, onto the
## side that faces it. After that it costs three texture reads a pixel.
##
## make(pid, radius, to_us, sun): to_us = the way from the planet to the
## battle, sun = the way to its sun.

signal painted   # the fine picture is on

const SURFACE_PX := 4096
const TILE := 512              # painted one tile a frame, so nothing stalls
## How far round the globe each picture reaches from the point below us.
const SURFACE_ARC := 1.48      # 85 degrees
const CLOUD_ARC := 1.92        # 110 degrees, so the clouds have room to drift
const DRIFT := 0.0005          # radians a second
const DRIFT_MAX := 0.38

## The kinds of world. Colours are what you see at noon.
##   size    bigger = smaller, busier lands     sea     0 none, 1 no land
##   rough   mountains                          pits    craters
##   mesas   layered rock                       ice     how far down the poles
##   cities  lights at night                    lava, glow   shine by themselves
##   cracks  crevasses in the ice
##   cover, swirl, bands: its clouds            haze    how thick the air looks
##   great   1 = one great storm that always faces us
##   found   a flat map in assets/space/orbit in place of its colours (fade: how
##           much of its own colour to take out, tint and lift: what to multiply
##           it by, relief: how rough it stands, found_turn: degrees round)
##   roll    any word: rolls the dice again for its lands and clouds
##   glint   how much its seas throw the sun back (1 unless told)
const KINDS := {
	"moon": {"size": 1.6, "sea": 0.0, "rough": 0.35, "ice": 0.0, "patchy": 0.5, "pits": 1.0,
		"deep": "303234", "shoal": "505254", "low": "8e8c88", "low2": "6a6866", "high": "9c9a96", "peak": "c4c2be",
		"light": "ffffff", "cover": 0.0, "swirl": 0.0, "bands": 0.0, "cloud": "ffffff", "air": "303438", "haze": 0.05},
	"green": {"size": 1.5, "sea": 0.56, "rough": 0.55, "ice": 0.10, "patchy": 0.45, "cities": 0.18,
		"deep": "0a2340", "shoal": "1f5f78", "low": "3d5a2a", "low2": "6f7a3c", "high": "7a6a4c", "peak": "d9dde0",
		"light": "ffcf8a", "cover": 0.50, "swirl": 0.45, "bands": 0.3, "cloud": "ffffff", "air": "73b2ff", "haze": 0.55},
	"jungle": {"size": 1.7, "sea": 0.40, "rough": 0.45, "ice": 0.02, "patchy": 0.35, "cities": 0.06,
		"deep": "0c2a35", "shoal": "2c6a62", "low": "234820", "low2": "48682a", "high": "5d5a36", "peak": "8c8a6a",
		"light": "ffd79a", "cover": 0.58, "swirl": 0.35, "bands": 0.2, "cloud": "f6fbf4", "air": "8fd0d8", "haze": 0.7},
	"ocean": {"size": 1.6, "sea": 0.97, "rough": 0.2, "ice": 0.14, "patchy": 0.5, "cities": 0.0,
		"deep": "081c33", "shoal": "17486a", "low": "44554a", "low2": "5a6652", "high": "6b6a5c", "peak": "c9ced0",
		"light": "ffe2b0", "cover": 0.80, "swirl": 1.0, "bands": 0.35, "cloud": "dfe9f2", "air": "7ab4ea", "haze": 0.65},
	"desert": {"size": 1.4, "sea": 0.0, "rough": 0.5, "ice": 0.0, "patchy": 0.55, "cities": 0.03, "mesas": 0.22, "pits": 0.15,
		"deep": "4a3a28", "shoal": "8a6a44", "low": "c49a62", "low2": "a8743f", "high": "8a5a35", "peak": "e0c090",
		"light": "ffca80", "cover": 0.22, "swirl": 0.25, "bands": 0.8, "cloud": "ffeed2", "air": "ffd09a", "haze": 0.55},
	"rock": {"size": 1.6, "sea": 0.12, "rough": 0.7, "ice": 0.05, "patchy": 0.5, "cities": 0.08, "mesas": 0.16, "pits": 0.3,
		"deep": "1e3038", "shoal": "48605e", "low": "8a7a5e", "low2": "6e6a50", "high": "5e4e40", "peak": "a89a88",
		"light": "ffcf90", "cover": 0.38, "swirl": 0.35, "bands": 0.4, "cloud": "f4f0ea", "air": "a8c4e0", "haze": 0.5},
	"ice": {"size": 1.5, "sea": 0.22, "rough": 0.75, "ice": 0.42, "patchy": 0.5, "cities": 0.05, "pits": 0.1, "cracks": 0.8,
		"deep": "10304a", "shoal": "5a9ab8", "low": "b8cdd8", "low2": "8fb0c4", "high": "7c8fa0", "peak": "eef4f8",
		"light": "bfe4ff", "cover": 0.42, "swirl": 0.4, "bands": 0.4, "cloud": "f4faff", "air": "a8dcff", "haze": 0.6},
	"city": {"size": 2.2, "sea": 0.10, "rough": 0.2, "ice": 0.07, "patchy": 0.5, "cities": 1.0,
		"deep": "141c2a", "shoal": "2a3a48", "low": "7a6244", "low2": "4a5260", "high": "8a7458", "peak": "b8a88c",
		"light": "ffb866", "cover": 0.52, "swirl": 0.3, "bands": 0.4, "cloud": "f4f0ea", "air": "9ec4f0", "haze": 0.5},
	"lava": {"size": 1.9, "sea": 0.36, "rough": 0.8, "ice": 0.0, "patchy": 0.5, "lava": 1.0, "pits": 0.2,
		"deep": "2a0c06", "shoal": "3a140a", "low": "2c2422", "low2": "1c1818", "high": "3c302c", "peak": "5a4a42",
		"light": "ff8a30", "cover": 0.42, "swirl": 0.4, "bands": 0.5, "cloud": "6a5048", "air": "ff7a3c", "haze": 0.5, "glint": 0.0},
	"dark": {"size": 1.6, "sea": 0.42, "rough": 0.6, "ice": 0.04, "patchy": 0.5, "glow": 0.9, "cities": 0.05,
		"deep": "060a14", "shoal": "142436", "low": "1c2430", "low2": "2a2a40", "high": "343448", "peak": "565a74",
		"light": "58d8ff", "cover": 0.55, "swirl": 0.5, "bands": 0.3, "cloud": "8a92b4", "air": "6a8ae0", "haze": 0.6, "glint": 0.25},
}
## What each world changes. Those not in here go by their battle map's land.
const WORLDS := {
	"coruscant": {"kind": "city", "sea": 0.0},
	"nar_shaddaa": {"kind": "city", "sea": 0.0, "low": "4a4638", "low2": "3a3c34", "high": "5c5444", "peak": "8a7c60", "light": "7fe0c0", "cloud": "c8c0a0", "air": "b8c080", "haze": 0.8, "cover": 0.45},
	"corellia": {"kind": "green", "cities": 0.5, "sea": 0.52},
	"kuat": {"kind": "green", "cities": 0.55, "low": "4c5a30", "sea": 0.44},
	"alderaan": {"kind": "green", "rough": 0.95, "ice": 0.2, "sea": 0.5, "peak": "f2f6f8"},
	"chandrila": {"kind": "green", "sea": 0.6, "shoal": "2a7a8c", "low": "5a7a38", "low2": "7a8c48"},
	"naboo": {"kind": "green", "sea": 0.5, "low": "46682f", "low2": "6c7f42", "shoal": "2c7480", "cover": 0.55},
	"dantooine": {"kind": "green", "sea": 0.42, "low": "77803c", "low2": "a09a54", "cities": 0.02, "cover": 0.42},
	"serenno": {"kind": "green", "sea": 0.46, "low": "33502c", "low2": "56663a", "rough": 0.8},
	"lothal": {"kind": "green", "sea": 0.4, "low": "8a8450", "low2": "a89a62", "high": "7a6248", "cities": 0.12},
	"anaxes": {"kind": "rock", "sea": 0.30, "low": "8c7a50", "low2": "6a7040", "cities": 0.35, "cover": 0.44},
	"carida": {"kind": "green", "sea": 0.48, "low": "5a5a3c", "low2": "6e6a4a", "rough": 0.9, "cities": 0.3},
	"kashyyyk": {"kind": "jungle", "sea": 0.46, "low": "2c5226", "low2": "4c6a30"},
	"onderon": {"kind": "jungle", "sea": 0.34, "low": "35522a", "low2": "5a6a34"},
	"felucia": {"kind": "jungle", "low": "3a6a48", "low2": "8a4a6a", "high": "a07a4c", "shoal": "3a8a84", "air": "b0e0c0", "cloud": "f8f0e4"},
	"rodia": {"kind": "jungle", "sea": 0.72, "shoal": "3a7a5c", "cover": 0.62},
	"nal_hutta": {"kind": "jungle", "sea": 0.42, "deep": "24301a", "shoal": "4c5a2a", "low": "5a5a2c", "low2": "46502a", "high": "6a5a38", "cloud": "d8d4a0", "air": "c0c878", "haze": 0.95, "cover": 0.6},
	"mimban": {"kind": "jungle", "sea": 0.3, "deep": "1c1a14", "shoal": "3c3626", "low": "50462f", "low2": "3f4228", "high": "5a4c3a", "peak": "6e6250", "cities": 0.0, "cloud": "bcb6a8", "air": "b4ac98", "haze": 1.0, "cover": 0.86, "swirl": 0.45},
	"ylesia": {"kind": "ocean", "sea": 0.72, "low": "3c6a34", "low2": "5c7a3c", "cover": 0.5, "swirl": 0.5},
	"toydaria": {"kind": "jungle", "sea": 0.38, "deep": "1c2c28", "low": "50583a", "low2": "3c4a34", "air": "b4cca0"},
	"kamino": {"kind": "ocean", "sea": 1.0, "cover": 0.92, "great": 1.0},
	"tatooine": {"kind": "desert", "found": "venus", "fade": 0.62, "tint": "ffd9a8", "lift": 1.5, "relief": 0.008, "cover": 0.12},
	"geonosis": {"kind": "desert", "found": "mars", "tint": "ffe2c4", "lift": 1.12, "low": "a85a34", "low2": "8a4426", "high": "6c3420", "peak": "c88a5c", "mesas": 0.38, "cloud": "f0c8a4", "air": "ff9a68", "cover": 0.24},
	"florrum": {"kind": "desert", "low": "9a8a5a", "low2": "7a6a44", "high": "5e5038", "peak": "b0a47c", "pits": 0.4, "air": "e0d0a0"},
	"ryloth": {"kind": "desert", "found": "beta_hydri", "fade": 0.3, "tint": "ffc49c", "lift": 1.75, "relief": 0.006, "low": "9a6a48", "low2": "6e5a3c", "high": "5e4434", "peak": "b89a7c", "sea": 0.1, "shoal": "4c6a68", "rough": 0.9, "cover": 0.3, "air": "e8c0a0"},
	"saleucami": {"kind": "rock", "found": "afroditi", "fade": 0.62, "tint": "ffc8d4", "lift": 1.35, "relief": 0.007, "low": "8c6e78", "low2": "a08a78", "high": "6a5460", "pits": 0.9, "sea": 0.15, "air": "d8b8d0"},
	"utapau": {"kind": "rock", "low": "8c8470", "low2": "a49a80", "high": "6c6252", "pits": 0.8, "mesas": 0.3, "sea": 0.05},
	"ord_mantell": {"kind": "rock", "sea": 0.34, "low": "7c6c4c", "low2": "5c6442", "cities": 0.2},
	"mandalore": {"kind": "rock", "low": "8c8472", "low2": "726e60", "high": "686054", "peak": "b0a898", "cover": 0.3, "sea": 0.04, "pits": 0.5, "cities": 0.12, "air": "c4d0d8"},
	"bothawui": {"kind": "green", "sea": 0.4, "low": "5c7034", "low2": "8a7a44", "cities": 0.35},
	"brentaal": {"kind": "rock", "sea": 0.3, "cities": 0.5, "low": "7a7456"},
	"ilum": {"kind": "ice"},
	"mygeeto": {"kind": "ice", "found": "tundra", "found_turn": 280.0, "tint": "e4f2ff", "lift": 1.35, "relief": 0.007, "glow": 0.5, "light": "a8d8ff", "low": "9ab0c0", "low2": "7a90a8", "cities": 0.2, "cover": 0.5},
	"muunilinst": {"kind": "green", "sea": 0.62, "low": "4c5c44", "low2": "6c7460", "cities": 0.4, "air": "90b8d8"},
	"christophsis": {"kind": "ice", "ice": 0.05, "deep": "0c2c4c", "shoal": "3a84a8", "low": "4c7c94", "low2": "6a98a8", "high": "84b4c0", "peak": "c8f0f4", "glow": 0.8, "light": "7ff0ff", "sea": 0.3, "cover": 0.36, "air": "80e0f0"},
	"umbara": {"kind": "dark", "roll": "b"},
	"dathomir": {"kind": "dark", "low": "4a201c", "low2": "2e1a1a", "high": "5c3028", "peak": "8a5a48", "shoal": "2c2024", "light": "ff6a40", "glow": 0.25, "cloud": "b08a80", "air": "e07050"},
	"raxus": {"kind": "green", "sea": 0.46, "low": "4a5c34", "low2": "7a7444", "cities": 0.3, "air": "a0b8f0"},
	"cato_neimoidia": {"kind": "jungle", "rough": 0.9, "sea": 0.3, "cities": 0.2, "cover": 0.78, "swirl": 0.25, "low": "4a5a3a", "low2": "6a6a4c", "air": "c8d4c0", "haze": 0.9},
	"corporate_hub": {"kind": "city", "sea": 0.3, "cities": 0.7, "low": "50604a", "light": "c0dcff"},
	"mustafar": {"kind": "lava"},
}
const BY_LAND := {"coruscant": "city", "kashyyyk": "green", "felucia": "jungle", "utapau": "rock", "kamino": "ocean",
	"geonosis": "desert", "mygeeto": "ice", "ryloth": "desert", "umbara": "dark", "christophsis": "ice"}

## _pcg is pcg3d by Mark Jarzynski and Marc Olano ("Hash Functions for GPU
## Rendering", JCGT 2020; github.com/markjarzynski/PCG3D), Copyright 2020 Mark
## Jarzynski & Marc Olano, MIT licence: the text is in licence_texts.gd.
const NOISE := "
uvec3 _pcg(uvec3 v) {
	v = v * 1664525u + 1013904223u;
	v.x += v.y * v.z; v.y += v.z * v.x; v.z += v.x * v.y;
	v ^= v >> 16u;
	v.x += v.y * v.z; v.y += v.z * v.x; v.z += v.x * v.y;
	return v;
}
vec3 _grad(ivec3 c) { return vec3(_pcg(uvec3(c + 32768)) & uvec3(0xffffu)) / 32767.5 - 1.0; }
// Smooth noise, about -1 to 1.
float noise3(vec3 p) {
	ivec3 i = ivec3(floor(p));
	vec3 f = fract(p);
	vec3 w = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	float a = mix(dot(_grad(i), f), dot(_grad(i + ivec3(1, 0, 0)), f - vec3(1.0, 0.0, 0.0)), w.x);
	float b = mix(dot(_grad(i + ivec3(0, 1, 0)), f - vec3(0.0, 1.0, 0.0)), dot(_grad(i + ivec3(1, 1, 0)), f - vec3(1.0, 1.0, 0.0)), w.x);
	float c = mix(dot(_grad(i + ivec3(0, 0, 1)), f - vec3(0.0, 0.0, 1.0)), dot(_grad(i + ivec3(1, 0, 1)), f - vec3(1.0, 0.0, 1.0)), w.x);
	float d = mix(dot(_grad(i + ivec3(0, 1, 1)), f - vec3(0.0, 1.0, 1.0)), dot(_grad(i + ivec3(1, 1, 1)), f - vec3(1.0, 1.0, 1.0)), w.x);
	return mix(mix(a, b, w.y), mix(c, d, w.y), w.z);
}
float fbm(vec3 p, int n) {
	float s = 0.0, a = 0.5;
	for (int i = 0; i < n; i++) { s += a * noise3(p); p = p * 2.03 + vec3(17.1, 9.2, 5.7); a *= 0.5; }
	return s;
}
// Sharp crests: mountain chains, cracks.
float ridged(vec3 p, int n) {
	float s = 0.0, a = 0.5, carry = 1.0;
	for (int i = 0; i < n; i++) {
		float r = 1.0 - abs(noise3(p) * 1.5);
		r *= r;
		s += a * r * carry;
		carry = clamp(r * 1.4, 0.0, 1.0);
		p = p * 2.07 + vec3(3.7, 11.9, 7.3); a *= 0.5;
	}
	return s;
}
vec3 warp3(vec3 p, float f, float k) {
	return p + k * vec3(fbm(p * f, 3), fbm(p * f + 31.7, 3), fbm(p * f + 71.3, 3));
}
// The nearest of a scatter of points: distance and which one.
vec2 cells(vec3 p) {
	ivec3 i = ivec3(floor(p));
	vec2 best = vec2(9.0, 0.0);
	for (int x = -1; x <= 1; x++) for (int y = -1; y <= 1; y++) for (int z = -1; z <= 1; z++) {
		ivec3 c = i + ivec3(x, y, z);
		vec3 r = _grad(c) * 0.5 + 0.5;
		float d = distance(p, vec3(c) + r);
		if (d < best.x) { best = vec2(d, r.x * 0.6 + r.y * 0.4); }
	}
	return best;
}
// City blocks: every district has its own grid, square or in rings.
// x tone of the block, y how much of a street this is.
vec2 blocks(vec3 p, vec3 n, float k) {
	ivec3 i = ivec3(floor(p));
	vec4 best = vec4(9.0);
	for (int x = -1; x <= 1; x++) for (int y = -1; y <= 1; y++) for (int z = -1; z <= 1; z++) {
		ivec3 c = i + ivec3(x, y, z);
		vec3 at = vec3(c) + _grad(c) * 0.5 + 0.5;
		float d = distance(p, at);
		if (d < best.w) { best = vec4(at, d); }
	}
	vec3 who = _grad(ivec3(floor(best.xyz * 64.0)));
	vec3 off = p - best.xyz;
	vec3 e1 = normalize(cross(n, who + 0.01));
	vec2 q = vec2(dot(off, e1), dot(off, cross(n, e1)));
	if (who.x > 0.1) {
		float d = length(q);
		float ringed = floor(d * k) + 1.0;
		q = vec2(d, (atan(q.y, q.x) / 6.2831853 + 0.5) * floor(ringed * 4.0) / k);
	}
	q *= k;
	vec2 f = abs(fract(q) - 0.5);
	return vec2(_grad(ivec3(ivec2(floor(q)), int(who.y * 500.0))).x * 0.5 + 0.5, smoothstep(0.34, 0.48, max(f.x, f.y)));
}
uniform vec3 mid_way;   // the middle of the picture, from the planet's centre
uniform vec3 side_way;
uniform vec3 top_way;
uniform float arc;
uniform vec4 tile = vec4(0.0, 0.0, 1.0, 1.0);   // which part of the picture this is
// Which way from the planet's centre a spot of the picture is.
vec3 way_at(vec2 uv) {
	vec2 q = ((tile.xy + uv * tile.zw) * 2.0 - 1.0) * vec2(1.0, -1.0);
	float r = length(q);
	float a = r * arc;
	vec2 d = r > 0.00001 ? q / r : vec2(0.0);
	return normalize(mid_way * cos(a) + (side_way * d.x + top_way * d.y) * sin(a));
}
uniform vec3 seed;
uniform vec3 axis;       // its poles
uniform vec3 sun;
"

const CLOUDS := "
uniform float cover = 0.5;       // how much of it is under cloud
uniform float swirl = 0.5;       // calm streaks to great storms
uniform float great = 0.0;       // 1: one great storm always faces us
uniform vec2 great_at = vec2(0.06, 0.08);
uniform float bands = 0.3;       // drawn out along the wind
float cloud_at(vec3 n, int fine) {
	vec3 p = n + seed * 1.7;
	float lat = dot(n, axis);
	// Weather systems wind up round a few eyes; the great storms grow arms.
	vec3 q = n;
	float arms = 0.0;
	for (int i = 0; i < 7; i++) {
		float k = float(i);
		vec3 eye = normalize(vec3(sin(seed.x * 13.0 + k * 2.4), sin(seed.y * 11.0 + k * 1.7) * 0.8, cos(seed.z * 17.0 + k * 2.9)));
		if (i == 0 && great > 0.0) { eye = normalize(mid_way + side_way * great_at.x + top_way * great_at.y); }
		float tight = 34.0 + 12.0 * float((i * 5) % 7);
		float d = distance(q, eye);
		float a = swirl * 4.0 * exp(-d * d * tight) * (dot(eye, axis) > 0.0 ? 1.0 : -1.0);
		q = q * cos(a) + cross(eye, q) * sin(a) + eye * dot(eye, q) * (1.0 - cos(a));
		if (swirl > 0.6) {
			vec3 e1 = normalize(cross(eye, axis + 0.001));
			vec3 off = n - eye;
			float turn = atan(dot(off, cross(eye, e1)), dot(off, e1)) * (dot(eye, axis) > 0.0 ? 1.0 : -1.0);
			float wide = exp(-d * d * tight * 0.8);
			arms += (sin(turn * 2.0 + log(d + 0.01) * 5.0) * 0.45 + 0.12 - 1.5 * exp(-d * d * tight * 90.0)) * wide * (swirl - 0.4);
		}
	}
	q += seed * 1.7;
	q += axis * dot(q, axis) * bands * 1.6;
	q = warp3(q, 2.2, 0.35);
	float big = fbm(q * 2.1, 4) * 1.5;
	float mid = fbm(q * 6.3 + 5.0, fine) * 0.9;
	float wisp = ridged(q * 9.0 + 9.0, fine) * 0.35;
	float belt = 0.10 * cos(lat * 9.0 + 1.0);
	return big + mid * 0.75 + wisp * 0.55 + belt + arms + (cover - 0.62) * (cover > 0.62 ? 1.1 : 0.65);
}
"

const PAINT_CLOUDS := "
shader_type canvas_item;
render_mode unshaded, blend_disabled;
" + NOISE + CLOUDS + "
void fragment() {
	vec3 n = way_at(UV);
	float d = cloud_at(n, 7);
	// Tops catch the light, the far side of a bank falls into shade.
	vec3 to = normalize(sun - n * dot(sun, n) + 0.0001);
	float near = cloud_at(normalize(n + to * 0.006), 7);
	float far = cloud_at(normalize(n + to * 0.03), 5);
	float l = clamp(0.50 + (d - near) * 1.3 + (d - far) * 0.55 + clamp(d - 0.45, -0.3, 0.6) * 0.45, 0.0, 1.0);
	COLOR = vec4(smoothstep(0.0, 0.62, d), l, 0.0, 1.0);
}
"

const PAINT_SURFACE := "
shader_type canvas_item;
render_mode unshaded, blend_disabled;
" + NOISE + "
uniform float size = 1.0;        // bigger = smaller, busier lands
uniform float sea = 0.5;         // 0 none, 1 no land
uniform float rough = 0.5;       // mountains
uniform float pits = 0.0;        // craters
uniform float mesas = 0.0;       // layered, stepped rock
uniform float ice = 0.12;        // how far down the poles are frozen
uniform float patchy = 0.5;      // how much the low colours mix
uniform float cities = 0.0;      // lights at night, roads and blocks by day
uniform float lava = 0.0;
uniform float cracks = 0.0;      // blue crevasses in the ice
uniform float glow = 0.0;        // things that shine by themselves (fungus, crystal)
uniform vec4 deep : source_color;
uniform vec4 shoal : source_color;
uniform vec4 low : source_color;
uniform vec4 low2 : source_color;
uniform vec4 high : source_color;
uniform vec4 peak : source_color;
uniform vec4 light : source_color;    // of the cities, the lava or the glow
uniform sampler2D found : filter_linear_mipmap, repeat_enable;   // a flat map of a real world, in place of the colours
uniform float has_found = 0.0;
uniform mat3 found_turn = mat3(1.0);
uniform vec4 tint : source_color = vec4(1.0);
uniform float fade = 0.0;     // how much of the map's own colour to take out
uniform float lift = 1.0;
uniform float relief = 0.012;  // how high the map's light ground stands

vec3 found_at(vec3 n, float soft) {
	vec3 q = found_turn * n;
	return textureLod(found, vec2(atan(q.x, q.z) / 6.2831853 + 0.5, acos(clamp(q.y, -1.0, 1.0)) / 3.1415927), soft).rgb;
}

float craters(vec3 p, float f) {
	float h = 0.0;
	for (int i = 0; i < 4; i++) {
		vec2 c = cells(p * f);
		float r = 0.16 + 0.26 * c.y;
		float d = c.x / r;
		if (c.y > 0.35) { h += (d < 1.0 ? (d * d - 1.0) * 0.9 + 0.35 * smoothstep(0.7, 1.0, d) : 0.35 * exp(-(d - 1.0) * 5.0)) / (1.0 + float(i) * 0.8); }
		f *= 2.3; p += 7.7;
	}
	return h;
}

// How high the ground is: under 0 is sea.
float ground(vec3 n, int fine) {
	vec3 p = n * size + seed;
	vec3 q = warp3(p, 1.3, 0.55);
	float land = fbm(q * 1.15, 5) * 1.6 + fbm(q * 5.0 + 3.0, fine) * 0.42;
	float level = (sea - 0.5) * 1.7;
	float h = land - level;
	float where = smoothstep(-0.1, 0.45, fbm(p * 1.7 + 11.0, 3) + 0.12);
	h += rough * where * ridged(q * 3.1, fine) * 0.62 * smoothstep(-0.12, 0.3, h);
	h += rough * 0.10 * ridged(p * 13.0, max(fine - 3, 2)) * smoothstep(-0.02, 0.2, h);
	h = mix(h, 0.3 + land * 0.05, smoothstep(0.6, 1.0, cities) * step(0.0, h));
	if (pits > 0.0) { h += pits * craters(n + seed, 3.2) * 0.20; }
	if (mesas > 0.0) {
		float s = h * 8.0 + 0.4 * noise3(p * 2.7);
		float step_at = (floor(s) + smoothstep(0.25, 0.75, fract(s)) - 0.4 * noise3(p * 2.7)) / 8.0;
		h = mix(h, step_at, mesas * smoothstep(-0.15, 0.3, noise3(p * 1.9 + 5.0)));
	}
	return h;
}

void fragment() {
	vec3 n = way_at(UV);
	vec3 a = normalize(cross(n, abs(n.y) > 0.9 ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 1.0, 0.0)));
	vec3 b = cross(n, a);
	float e = 0.0011;
	float h = ground(n, 9);
	float ha = ground(normalize(n + a * e), 9);
	float hb = ground(normalize(n + b * e), 9);
	bool wet = h < 0.0 && sea > 0.02;
	vec3 slope = wet ? vec3(0.0) : (a * (ha - h) + b * (hb - h)) / e * 0.03;
	if (has_found > 0.5) {
		// Light ground stands higher than dark: enough to give a photo relief.
		float f = 0.003;
		vec3 grey = vec3(0.35, 0.45, 0.2);
		float at = dot(found_at(n, 1.0), grey);
		vec3 lean = a * (dot(found_at(normalize(n + a * f), 1.0), grey) - at) + b * (dot(found_at(normalize(n + b * f), 1.0), grey) - at);
		slope = slope * 0.45 + lean / f * relief;
	}
	vec3 bump = normalize(n - slope);
	float steep = clamp(length(slope) * 1.1, 0.0, 1.0);
	float lat = abs(dot(n, axis));
	vec3 p = n * size + seed;

	// What it is made of.
	float mix1 = smoothstep(-0.28, 0.28, fbm(p * 2.6 + 41.0, 6) * 1.4 + (patchy - 0.5));
	vec3 c = mix(low.rgb, low2.rgb, mix1);
	// Woods and scrub: darker stands with ragged edges, and rivers between.
	float woods = smoothstep(-0.02, 0.10, fbm(p * 8.0 + 63.0, 7)) * (1.0 - smoothstep(0.25, 0.5, h));
	c *= 1.0 - 0.36 * woods * smoothstep(0.15, 0.4, sea);
	c = mix(c, vec3(dot(c, vec3(0.3, 0.55, 0.15))) * vec3(1.12, 1.0, 0.78), 0.45 * smoothstep(0.0, 0.22, fbm(p * 5.0 + 17.0, 6)));
	c *= 0.80 + 0.46 * (fbm(p * 23.0, 6) + 0.5);
	if (sea > 0.25 && !wet) {
		float run = smoothstep(0.010, 0.003, abs(noise3(warp3(p, 6.0, 0.16) * 3.4 + 91.0))) * (1.0 - smoothstep(0.2, 0.4, h));
		c = mix(c, mix(deep.rgb, shoal.rgb, 0.4), run * 0.7);
	}
	float up = h + 0.10 * fbm(p * 15.0, 4);
	c = mix(c, high.rgb, smoothstep(0.24, 0.55, up + steep * 0.18));
	c = mix(c, peak.rgb, smoothstep(0.60, 1.0, up + 0.35 * fbm(p * 6.0 + 9.0, 6)));
	if (mesas > 0.0) { c *= 1.0 + mesas * 0.12 * sin(h * 60.0 + fbm(p * 5.0, 3) * 4.0); }
	if (has_found > 0.5) {
		vec3 own = found_at(n, 0.0);
		c = mix(own, vec3(dot(own, vec3(0.35, 0.5, 0.15))), fade) * tint.rgb * lift * (0.84 + 0.32 * (fbm(p * 30.0, 6) + 0.5));
	}
	float water = 0.0;
	if (wet) {
		float dep = clamp(-h * 3.2, 0.0, 1.0);
		c = mix(shoal.rgb, deep.rgb, smoothstep(0.0, 0.30, dep + 0.06 * fbm(p * 24.0, 5)));
		water = 1.0;
	}
	// Ice at the poles, ragged at the edge.
	float cold = step(0.001, ice) * smoothstep(1.0 - ice, 1.0 - ice + 0.05, lat + 0.10 * fbm(p * 5.0, 6) + clamp(h, 0.0, 0.5) * 0.12);
	c = mix(c, vec3(0.80, 0.87, 0.93) * (0.88 + 0.2 * fbm(p * 26.0, 4)), cold);
	water *= 1.0 - cold;
	if (cracks > 0.0) {
		float split = 1.0 - smoothstep(0.0, 0.05, abs(fbm(warp3(p, 3.0, 0.3) * 2.6 + 51.0, 5)));
		split = max(split, (1.0 - smoothstep(0.0, 0.035, abs(fbm(warp3(p, 5.0, 0.2) * 6.5 + 13.0, 4)))) * 0.7);
		c = mix(c, mix(deep.rgb, shoal.rgb, 0.55), split * cracks * 0.75);
	}

	float shine = 0.0;
	vec3 own = vec3(0.0);
	float day0 = dot(n, sun);
	float sheen = 0.0;
	if (cities > 0.0 && !wet && cold < 0.5) {
		// Great rings round the centres, towns between them, roads and lamps.
		float all = smoothstep(0.6, 1.0, cities);       // one city from pole to pole
		vec3 w = warp3(n, 5.0, 0.03);
		vec2 metro = cells(w * 6.0 + seed);
		vec2 town = cells(w * 19.0 + seed * 2.0);
		vec2 lamp = cells(n * 240.0);
		vec2 big_b = blocks(w * 6.0 + seed, n, 9.0);
		vec2 mid_b = blocks(w * 19.0 + seed * 2.0, n, 8.0);
		vec2 small_b = blocks(w * 47.0 + seed * 3.0, n, 8.0);
		float block = mid_b.x * 0.6 + small_b.x * 0.4;
		float ring = pow(0.5 + 0.5 * cos(metro.x * 62.0), 6.0) * smoothstep(0.62, 0.1, metro.x) * step(0.42, metro.y);
		ring = max(ring, pow(0.5 + 0.5 * cos(town.x * 44.0), 5.0) * smoothstep(0.55, 0.1, town.x) * step(0.5, town.y) * 0.7);
		// Roads run dead straight, right round the world.
		float road = 0.0;
		for (int i = 0; i < 22; i++) {
			float k = float(i) + seed.x;
			vec3 across = normalize(vec3(sin(k * 12.9), sin(k * 78.2), sin(k * 37.7)));
			float big = i < 6 ? 1.0 : 0.5;
			road = max(road, smoothstep(0.0045 * big + 0.0012, 0.0012, abs(dot(w - (w - n) * 0.9, across) - 0.35 * sin(k * 5.1))) * big);
		}
		float core = exp(-metro.x * metro.x * 26.0) * step(1.0 - cities, metro.y) + exp(-town.x * town.x * 22.0) * step(1.0 - cities * 0.8, town.y) * 0.7;
		core *= 1.0 - steep * 0.6;
		float dots = smoothstep(0.45, 0.95, lamp.y) * smoothstep(0.6, 0.15, lamp.x);
		float settled = clamp(core + smoothstep(0.1, 0.5, fbm(p * 4.0 + 77.0, 5) + cities * 0.35) * cities * 0.5, 0.0, 1.0);
		float few = core * (0.40 + 1.5 * dots) + settled * dots * 1.5 + road * settled * 0.35;
		float busy = smoothstep(-0.35, 0.45, fbm(p * 1.9 + 31.0, 5) * 1.4);
		float windows = pow(small_b.x, 2.5) * 0.75 + pow(mid_b.x, 3.0) * 0.45 + dots * 0.35 + max(mid_b.y, small_b.y * 0.5) * 0.30;
		float many = (0.05 + windows + ring * 0.6 + exp(-metro.x * metro.x * 40.0) * 0.5) * (0.20 + 0.95 * busy) * (0.35 + 1.1 * big_b.x) + road * 0.9;
		vec3 roof = mix(low.rgb, mix(high.rgb, peak.rgb, block), 0.35 + 0.65 * town.y);
		roof = mix(roof, mix(low2.rgb, deep.rgb, 0.35), all * (1.0 - busy) * 0.75);
		vec2 tiny = blocks(w * 90.0 + seed * 5.0, n, 7.0);
		roof *= (0.62 + 0.26 * metro.y + 0.20 * big_b.x + 0.18 * mid_b.x + 0.30 * small_b.x + 0.26 * tiny.x * tiny.x);
		roof *= (1.0 - 0.20 * mid_b.y) * (1.0 - 0.14 * small_b.y) * (1.0 - 0.16 * big_b.y) * (1.0 - 0.45 * road) * (1.0 + 0.50 * ring);
		c = mix(c, roof, mix(settled * 0.55, 0.94, all));
		own += light.rgb * mix(few, many, all) * smoothstep(0.16, -0.12, day0);
		sheen = all * (0.12 + 0.2 * block);
	}
	if (lava > 0.0) {
		// Molten rivers in the low ground and cracks through the crust.
		float seam = ridged(warp3(p, 2.0, 0.4) * 6.0 + 4.0, 7);
		float fine = ridged(warp3(p, 7.0, 0.1) * 17.0 + 9.0, 6);
		float where = smoothstep(-0.25, 0.30, fbm(p * 1.8 + 23.0, 4) + 0.10 - h * 0.35);
		float hot = smoothstep(0.64, 0.92, seam + where * 0.08) * (0.35 + 0.65 * where) + smoothstep(0.72, 1.0, fine) * smoothstep(0.45, 0.8, seam) * where * 0.8;
		float lake = smoothstep(0.03, -0.10, h);
		float skin = ridged(warp3(p, 4.0, 0.25) * 9.0 + 2.0, 6);
		hot = max(hot * (1.0 - lake * 0.5), lake * (0.14 + 0.72 * smoothstep(0.50, 0.92, skin)));
		hot = clamp(hot * lava, 0.0, 1.0);
		c *= 1.0 - 0.6 * hot;
		own += mix(light.rgb * vec3(0.75, 0.32, 0.18), light.rgb * vec3(1.15, 1.0, 0.85), hot * hot) * hot;
	}
	if (glow > 0.0) {
		float vein = smoothstep(0.62, 0.92, ridged(warp3(p, 3.0, 0.3) * 6.0 + 21.0, 6)) * smoothstep(0.35, 0.7, mix1 + 0.1);
		float dots = smoothstep(0.22, 0.05, cells(p * 46.0).x) * mix1;
		own += light.rgb * (vein * 0.75 + dots * 0.5) * glow * (0.35 + 0.65 * smoothstep(0.35, -0.1, day0));
	}
	// Lit from the side: relief shows most towards evening.
	float l = dot(bump, sun);
	float day = smoothstep(-0.10, 0.80, l) * smoothstep(-0.14, 0.10, day0);
	vec3 dusk = mix(vec3(1.14, 0.80, 0.62), vec3(1.0), smoothstep(0.0, 0.42, day0));
	vec3 lit = c * (vec3(0.026, 0.036, 0.062) + dusk * day * 0.80) + own;
	COLOR = vec4(clamp(lit, 0.0, 1.0), max(water, sheen) * smoothstep(-0.05, 0.3, day0));
}
"

const GLOBE := "
shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
uniform sampler2D surface : filter_linear_mipmap_anisotropic, repeat_disable, hint_default_black;
uniform sampler2D clouds : filter_linear_mipmap_anisotropic, repeat_disable, hint_default_black;
uniform vec3 mid_way;
uniform vec3 side_way;
uniform vec3 top_way;
uniform vec3 axis;
uniform vec3 sun;
uniform float surface_arc;
uniform float cloud_arc;
uniform float drift = 0.0;
uniform vec4 air : source_color;
uniform vec4 cloud_col : source_color = vec4(1.0);
uniform float haze = 0.5;
uniform float glint = 1.0;
varying vec3 out_way;

vec2 spot(vec3 n, float arc) {
	float c = clamp(dot(n, mid_way), -1.0, 1.0);
	vec2 d = vec2(dot(n, side_way), dot(n, top_way));
	float l = max(length(d), 0.00001);
	return d / l * acos(c) / arc * vec2(0.5, -0.5) + 0.5;
}
vec3 turn(vec3 v, float a) { return v * cos(a) + cross(axis, v) * sin(a) + axis * dot(axis, v) * (1.0 - cos(a)); }

void vertex() { out_way = VERTEX; }
void fragment() {
	vec3 n = normalize(out_way);
	vec4 s = texture(surface, spot(n, surface_arc));
	// (the way to your eyes as the world itself has it: a flight turns the sky)
	vec3 view = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz * mat3(MODEL_MATRIX));
	float day0 = dot(n, sun);
	float day = smoothstep(-0.12, 0.7, day0);
	vec3 col = s.rgb;
	// The sun on the sea.
	float g = max(dot(normalize(view + sun), n), 0.0);
	col += vec3(1.0, 0.92, 0.78) * (pow(g, 60.0) * 0.20 + pow(g, 12.0) * 0.08) * s.a * glint;
	// Clouds float a little above it and throw their shade on it.
	vec3 m = turn(n, drift);
	vec3 to_sun = normalize(sun - n * day0 + 0.0001);
	float shade = texture(clouds, spot(normalize(m + to_sun * 0.009), cloud_arc)).r;
	vec2 cl = texture(clouds, spot(normalize(m + (view - n * dot(view, n)) * 0.004), cloud_arc)).rg;
	col *= 1.0 - shade * 0.55 * (1.0 - cl.r);
	vec3 dusk = mix(vec3(1.3, 0.70, 0.46), vec3(1.0), smoothstep(0.0, 0.42, day0));
	vec3 top = cloud_col.rgb * (vec3(0.026, 0.036, 0.062) + dusk * day * (0.30 + 0.62 * cl.g));
	col = mix(col, top, cl.r * 0.94);
	// Air: thin in the middle, thick at the edge, blue on the day side.
	float edge = 1.0 - clamp(dot(n, view), 0.0, 1.0);
	float thick = clamp(haze * (0.10 + 0.95 * pow(edge, 3.0)), 0.0, 1.0);
	ALBEDO = mix(col, air.rgb * (0.045 + 0.70 * day), thick);
}
"

const HALO := "
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_front, shadows_disabled, fog_disabled;
// The thin skin of air past the edge of the world, worked out from how near
// each line of sight passes, so it stays round and soft however close you are.
uniform vec4 col : source_color = vec4(0.45, 0.7, 1.0, 1.0);
uniform vec3 sun = vec3(0.0, 0.3, 1.0);
uniform float rad = 150.0;
varying vec3 at;
varying flat vec3 mid;
varying flat vec3 light;
void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	mid = MODEL_MATRIX[3].xyz;
	light = normalize(mat3(MODEL_MATRIX) * sun);
}
void fragment() {
	vec3 ray = normalize(at - CAMERA_POSITION_WORLD);
	vec3 to = mid - CAMERA_POSITION_WORLD;
	vec3 near = CAMERA_POSITION_WORLD + ray * dot(to, ray) - mid;
	float h = (length(near) / rad - 0.995) / 0.05;
	float lit = smoothstep(-0.25, 0.6, dot(normalize(near), light));
	ALBEDO = col.rgb * exp(-max(h, 0.0) * 4.5) * smoothstep(1.0, 0.5, h) * (0.05 + 0.95 * lit) * 0.6;
}
"

var look := {}
var _mat: ShaderMaterial
var _t := 0.0
var _keep := ""
static var _kept := {}         # keep's word: the finished pictures of it


## Everything about how a world looks: its kind, with its own changes on top.
## (A plain kind, "ocean", will do for a world with no name.)
static func look_of(pid: String) -> Dictionary:
	var own: Dictionary = WORLDS.get(pid, {})
	var land := ""
	for w in Galaxy.PLANETS:
		if w.id == pid:
			land = String(w.get("biome", ""))
	var kind: String = pid if KINDS.has(pid) else own.get("kind", BY_LAND.get(land, "green"))
	var out: Dictionary = KINDS[kind].duplicate()
	out.merge(own, true)
	if WorldSights.texture(String(out.get("found", ""))):
		out.merge({"sea": 0.0, "ice": 0.0, "mesas": 0.0, "cracks": 0.0}, true)   # the map has its own
	return out


## `lanes`: how many bits of the fine picture get painted at a time. `px`: how
## big that picture is (less will do for something far away). `keep`: any word
## for a world you see again and again (out of the ship's window): it's painted
## once and the pictures kept.
static func make(pid: String, radius: float, to_us: Vector3, to_sun: Vector3, lanes := 2, px := SURFACE_PX, keep := "") -> PlanetGlobe:
	var g := PlanetGlobe.new()
	g._keep = keep
	g.name = "planet"
	g.look = look_of(pid)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("world " + pid + String(g.look.get("roll", "")))
	var mid := to_us.normalized()
	var side := Vector3.UP.cross(mid).normalized()
	# Leaning over, so we look at its waist and not down on a pole.
	var axis := Vector3(rng.randf_range(-0.35, 0.35), 1.0, rng.randf_range(-0.35, 0.35)).normalized()
	axis = (axis - mid * axis.dot(mid) * 0.7).normalized()
	var frame := {"mid_way": mid, "side_way": side, "top_way": mid.cross(side), "sun": to_sun.normalized(),
		"axis": axis,
		"seed": Vector3(rng.randf(), rng.randf(), rng.randf()) * 19.0}
	var ball := MeshInstance3D.new()
	ball.mesh = CineKit._sphere(radius, 160)
	ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g._mat = ShaderMaterial.new()
	g._mat.shader = CineKit.shader(GLOBE)
	for k in ["mid_way", "side_way", "top_way", "axis", "sun"]:
		g._mat.set_shader_parameter(k, frame[k])
	g._mat.set_shader_parameter("surface_arc", SURFACE_ARC)
	g._mat.set_shader_parameter("cloud_arc", CLOUD_ARC)
	g._mat.set_shader_parameter("air", Color(String(g.look.air)))
	g._mat.set_shader_parameter("cloud_col", Color(String(g.look.cloud)))
	g._mat.set_shader_parameter("haze", float(g.look.haze))
	g._mat.set_shader_parameter("glint", float(g.look.get("glint", 1.0)))
	ball.material_override = g._mat
	g.add_child(ball)
	var skin := MeshInstance3D.new()
	skin.mesh = CineKit._sphere(radius * 1.108, 96)
	skin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	skin.material_override = CineKit.shader_mat(HALO, {"col": g.air(), "sun": to_sun.normalized(), "rad": radius})
	g.add_child(skin)
	g._paint(frame, lanes, px)
	return g


func air() -> Color:
	return Color(String(look.air))


## The kept pictures of a world that isn't seen any more.
static func forget(keep: String) -> void:
	_kept.erase(keep)


## Lets the clouds go by, there and back again.
func drift(dt: float) -> void:
	_t += dt
	_mat.set_shader_parameter("drift", DRIFT_MAX * sin(_t * DRIFT / DRIFT_MAX))


## Paints the world: a small picture at once, then the fine one bit by bit.
func _paint(frame: Dictionary, lanes: int, px: int) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if (_kept.get(_keep, {}) as Dictionary).size() == 2:
		for k: String in _kept[_keep]:
			_mat.set_shader_parameter(k, _kept[_keep][k])
		painted.emit.call_deferred()
		return
	var a := _canvas(PAINT_SURFACE, mini(px, 1024), SURFACE_ARC, frame)
	var c := _canvas(PAINT_CLOUDS, mini(px, 1024) * 3 / 4, CLOUD_ARC, frame)
	_mat.set_shader_parameter("surface", a.get_texture())
	_mat.set_shader_parameter("clouds", c.get_texture())
	await _paint_fine("surface", PAINT_SURFACE, px, SURFACE_ARC, frame, lanes)
	await _paint_fine("clouds", PAINT_CLOUDS, px * 3 / 4, CLOUD_ARC, frame, lanes)
	a.queue_free()
	c.queue_free()
	painted.emit()


func _paint_fine(what: String, code: String, px: int, arc: float, frame: Dictionary, lanes: int) -> void:
	if px > 1024 and RenderingServer.get_video_adapter_name().contains("llvmpipe") and OS.get_environment("GLOBE_FINE") == "":
		px /= 4   # no graphics card: this would take half a minute
	var t := TILE if px % TILE == 0 else px
	var n := px / t
	var vps: Array[SubViewport] = []
	for i in mini(lanes, n * n):
		vps.append(_canvas(code, t, arc, frame))
		vps[i].render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var whole := Image.create_empty(px, px, false, Image.FORMAT_RGBA8)
	for i in range(0, n * n, vps.size()):
		for k in vps.size():
			vps[k].get_child(0).material.set_shader_parameter("tile", Vector4((i + k) % n, (i + k) / n, 1, 1) / n)
		await RenderingServer.frame_post_draw
		if not is_inside_tree():
			return
		for k in vps.size():
			if i + k < n * n:
				whole.blit_rect(vps[k].get_texture().get_image(), Rect2i(0, 0, t, t), Vector2i((i + k) % n, (i + k) / n) * t)
	for vp in vps:
		vp.queue_free()
	# The smaller sizes, or the far edge of the world would shimmer.
	var job := WorkerThreadPool.add_task(func(): whole.generate_mipmaps())
	while not WorkerThreadPool.is_task_completed(job) and is_inside_tree():
		await get_tree().process_frame
	WorkerThreadPool.wait_for_task_completion(job)
	if is_inside_tree():
		var done := ImageTexture.create_from_image(whole)
		_mat.set_shader_parameter(what, done)
		if _keep != "":
			_kept.get_or_add(_keep, {})[what] = done


func _canvas(code: String, px: int, arc: float, frame: Dictionary) -> SubViewport:
	var vp := SubViewport.new()
	vp.size = Vector2i(px, px)
	vp.transparent_bg = true
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var r := ColorRect.new()
	r.size = Vector2(px, px)
	r.material = CineKit.shader_mat(code, frame)
	r.material.set_shader_parameter("arc", arc)
	var map := WorldSights.texture(String(look.get("found", "")))
	if map and code == PAINT_SURFACE:
		var m: ShaderMaterial = r.material
		m.set_shader_parameter("found", map)
		m.set_shader_parameter("has_found", 1.0)
		m.set_shader_parameter("found_turn", Basis(Vector3.UP, deg_to_rad(float(look.get("found_turn", 0.0)))) * Basis(Quaternion(frame.axis, Vector3.UP)))
	for k in look:
		if not k in ["kind", "air", "cloud", "haze", "glint", "roll", "found", "found_turn"]:
			r.material.set_shader_parameter(k, Color(String(look[k])) if look[k] is String else look[k])
	vp.add_child(r)
	add_child(vp)
	return vp


## Has the graphics card learn the two paint shaders while the game starts, or
## the first battle would stand still for a moment.
static func warm(host: Node) -> void:
	var gpu := RenderingServer.get_video_adapter_name()
	if gpu == "" or gpu.contains("llvmpipe"):
		return
	var g := PlanetGlobe.new()
	host.add_child(g)
	g._canvas(PAINT_SURFACE, 2, 0.1, {})
	g._canvas(PAINT_CLOUDS, 2, 0.1, {})
	await host.get_tree().create_timer(1.0).timeout
	g.queue_free()
