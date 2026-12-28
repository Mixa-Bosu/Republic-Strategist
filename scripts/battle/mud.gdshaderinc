// Mud on a man's armour (TrooperMud): where it is, by where each point sits on
// him at rest, so it stays on the plate when he moves.
// p: at rest, metres: x his left, y up, z ahead. Returns x cover, y wet, z thick.
float mud_dice(vec3 c) { c = fract(c * vec3(0.1031, 0.1030, 0.0973)); c += dot(c, c.yxz + 33.33); return fract((c.x + c.y) * c.z); }
float mud_noise(vec3 x) {
	vec3 i = floor(x); vec3 f = fract(x); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(mud_dice(i), mud_dice(i + vec3(1,0,0)), f.x), mix(mud_dice(i + vec3(0,1,0)), mud_dice(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(mud_dice(i + vec3(0,0,1)), mud_dice(i + vec3(1,0,1)), f.x), mix(mud_dice(i + vec3(0,1,1)), mud_dice(i + vec3(1,1,1)), f.x), f.y), f.z);
}
float mud_drops(vec3 q, float size, float many) {      // one drop a cell, never over its edge
	vec3 c = q / size; vec3 i = floor(c);
	vec3 o = 0.3 + 0.4 * vec3(mud_dice(i), mud_dice(i + 17.0), mud_dice(i + 31.0));
	float r = 0.04 + 0.26 * pow(mud_dice(i + 53.0), 1.7);
	return step(mud_dice(i + 71.0), many) * (1.0 - smoothstep(r * 0.7, r, length(c - i - o) * (0.55 + 0.9 * mud_noise(c * 3.7))));
}
vec3 mud_on(vec3 p, vec4 mud, vec4 joint, vec2 own, float grain) {
	// mud: legs, knees, splash, arms (0..1). joint: knee x, knee y, arms from |x|. own: seed, wet
	vec3 q = p + vec3(own.x * 7.3, own.x * 1.7, own.x * 3.1);
	float mid = mud_noise(q * 27.0);
	float fine = mud_noise(q * 71.0);
	float runs = mud_noise(vec3(q.x * 34.0, q.y * 4.0, q.z * 34.0));     // it has run down him
	float rag = (mud_noise(q * 9.0) - 0.5) * 0.24 + (mid - 0.5) * 0.12 + (fine - 0.5) * 0.06 + (runs - 0.5) * 0.12 + (grain - 0.5) * 0.10;
	float top = mix(-0.30, joint.y * 1.15, mud.x);
	float legs = 1.0 - smoothstep(-0.02, 0.03, p.y + rag - top);
	float kn = length(vec2(abs(p.x) - joint.x, p.y - joint.y) / (vec2(0.085, 0.12) * mix(0.6, 1.25, mud.y)));
	float knees = (1.0 - smoothstep(0.5, 1.0, kn + rag * 2.0)) * smoothstep(-0.02, 0.05, p.z) * smoothstep(0.0, 0.3, mud.y);
	float arms = smoothstep(joint.z, joint.z + 0.12, abs(p.x) + rag * 0.4) * smoothstep(0.66, 0.74, mid * 0.30 + fine * 0.25 + runs * 0.15 + grain * 0.25 + mud.w * 0.42) * step(0.001, mud.w);
	float up = clamp(p.y / (joint.y * 3.6), 0.0, 1.0);
	float many = mud.z * mix(1.6, 0.35, sqrt(up)) * (p.z < 0.0 ? 1.0 : 0.85);
	float drops = max(mud_drops(q + (fine - 0.5) * 0.012, 0.075, many * 0.5), max(mud_drops(q + 5.0 + (fine - 0.5) * 0.006, 0.034, many * 0.8), mud_drops(q + 9.0, 0.016, many)));
	// A thin film of dirt over all of him, thicker further down and in the wet.
	float film = mud.z * mix(1.0, 0.45, up) * smoothstep(0.25, 0.75, mud_noise(q * 5.0) * 0.5 + runs * 0.25 + grain * 0.35) * mix(0.85, 0.7, up) * (p.z < 0.0 ? 1.15 : 1.0);
	float solid = max(max(legs, knees), max(arms * 0.9, drops * 0.95));
	float cover = max(solid, film);
	float thick = solid * (0.55 + 0.45 * mid);
	float wet = own.y * smoothstep(0.45, 0.85, thick + 0.25 * (1.0 - up));
	return vec3(cover, wet, thick);
}
const vec3 MUD_WET = vec3(0.215, 0.168, 0.118);      // (as seen on the screen: Compatibility shades in display values)
const vec3 MUD_DRY = vec3(0.41, 0.34, 0.25);
