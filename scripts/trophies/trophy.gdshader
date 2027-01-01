shader_type spatial;
render_mode cull_disabled;
// Taken off a battlefield: its own paint, dulled, scuffed, shot at. All of it
// goes by where a point lies on the piece, in metres, so nothing needs a new
// picture and it's as fine as you come close.
uniform sampler2D tex : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D skin : source_color, filter_linear_mipmap, repeat_enable;     // the ship's scuffed paint
uniform sampler2D skin_r : filter_linear_mipmap, repeat_enable;
uniform vec3 tint = vec3(1.0);
uniform float grey = 0.0;
uniform float curve = 1.0;
uniform float metal = 0.3;
uniform float rough = 0.55;
uniform float scuff = 0.5;
uniform vec3 bare = vec3(0.30, 0.30, 0.29);
uniform vec3 dirt = vec3(0.035, 0.028, 0.022);
uniform float grime = 0.5;
uniform vec3 mark = vec3(-1.0);         // what its yellow paint has faded to
uniform bool hollow = true;             // seen from inside it's dark (off for a piece cut from a thin shell)
uniform float dead_eyes = 0.0;          // eyes painted white or amber, out
uniform bool red_eye = false;           // a red lamp, out
uniform vec4 hits[6];                   // where a bolt went in, and how wide
uniform int hit_n = 0;
uniform vec4 cut = vec4(0.0, 1.0, 0.0, -99.0);     // torn off along here
uniform float jag = 0.0;
uniform vec3 part_lo = vec3(9.0);       // one part in another colour (a grip)
uniform vec3 part_hi = vec3(9.0);
uniform vec3 part_tint = vec3(1.0);
varying vec3 at;
varying vec3 on;

float h3(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }
float ns(vec3 p) {
	vec3 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1,0,0)), f.x), mix(h3(i + vec3(0,1,0)), h3(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(h3(i + vec3(0,0,1)), h3(i + vec3(1,0,1)), f.x), mix(h3(i + vec3(0,1,1)), h3(i + vec3(1,1,1)), f.x), f.y), f.z);
}
vec3 three(sampler2D t, vec3 p, vec3 n) {
	vec3 w = pow(abs(n), vec3(4.0)); w /= w.x + w.y + w.z;
	return texture(t, p.zy).rgb * w.x + texture(t, p.xz).rgb * w.y + texture(t, p.xy).rgb * w.z;
}
void vertex() { at = VERTEX; on = NORMAL; }
void fragment() {
	float px = length(fwidth(at));       // (what's finer than a dot of the screen is left out, or it would crawl)
	float edge = 1.0;
	if (jag > 0.0) {
		edge = dot(at, cut.xyz) - cut.w + (ns(at * 95.0) - 0.5) * jag + (ns(at * 31.0 + 7.0) - 0.5) * jag * 2.0;
		if (edge < 0.0) discard;
	}
	vec3 c = texture(tex, UV).rgb;
	vec3 n = normalize(on);
	float l = dot(c, vec3(0.30, 0.55, 0.15));
	float yellow = mark.x >= 0.0 ? smoothstep(0.05, 0.22, min(c.r, c.g) - c.b * 1.6 - 0.10) : 0.0;
	float eye = dead_eyes * max(smoothstep(0.16, 0.30, min(c.r, min(c.g, c.b))), smoothstep(0.55, 0.80, c.r));
	float lamp = red_eye ? smoothstep(0.04, 0.10, c.r - max(c.g, c.b) * 1.3) : 0.0;
	c = mix(c, vec3(l), grey);
	c = pow(c, vec3(curve)) * tint;
	if (all(greaterThan(at, part_lo)) && all(lessThan(at, part_hi))) c *= part_tint;
	float a1 = mix(ns(at * 210.0), 0.5, smoothstep(0.35, 0.9, px * 210.0));
	float a2 = mix(ns(at * 62.0 + 3.0), 0.5, smoothstep(0.35, 0.9, px * 62.0));
	float a3 = ns(at * 17.0 + 9.0);
	// marks painted on by hand have half worn off
	float keep = yellow * smoothstep(0.30, 0.40, a2 * 0.55 + a3 * 0.30 + a1 * 0.15);
	c = mix(c, mark * (0.55 + 0.9 * l), keep);
	c = mix(c, c * 0.05 + 0.006, eye);
	c = mix(c, vec3(0.10, 0.006, 0.005) * (0.5 + l), lamp);
	// scratches and stains: the same the ship's own paint has
	float sr = three(skin_r, at * 2.3 + 0.37, n).g;
	float sl = dot(three(skin, at * 2.3 + 0.37, n), vec3(0.333));
	c *= mix(1.0, clamp(sl * 1.55, 0.35, 1.35) * (0.72 + 0.56 * a3), scuff);
	float chip = smoothstep(0.735, 0.775, a1 * 0.30 + a2 * 0.42 + a3 * 0.28 + (scuff - 0.5) * 0.10) * (1.0 - eye) * (1.0 - lamp);
	c = mix(c, bare * (0.7 + 0.5 * a1), chip * 0.85);
	float r = clamp(rough * (0.72 + 0.55 * sr) - chip * 0.12, 0.14, 1.0);
	float m = mix(metal, 0.55, chip);
	// what gathers in the hollows and underneath
	float low = smoothstep(0.55, -0.9, n.y) * 0.75 + smoothstep(0.62, 0.35, a3) * 0.55;
	c = mix(c, dirt, clamp(low * grime * (0.55 + 0.6 * a2), 0.0, 0.8) * (1.0 - chip));
	vec3 lean = vec3(0.0);
	for (int i = 0; i < hit_n; i++) {
		vec3 d3 = at - hits[i].xyz;
		float d = length(d3) / hits[i].w;
		if (d > 9.0) continue;
		vec3 dir = normalize(d3 + 1e-5);
		float ray = ns(dir * 7.0 + float(i) * 3.1) * 0.6 + ns(dir * 19.0) * 0.4;
		float dn = d + (ns(at * 230.0) - 0.5) * 0.35 + (ray - 0.5) * 0.4;
		float soot = exp(-max(dn - 1.0, 0.0) / (0.9 + 2.0 * ray));
		c *= 1.0 - 0.93 * clamp(soot * 1.05, 0.0, 1.0);
		r = mix(r, 0.95, soot * 0.8);
		m = mix(m, 0.05, soot * 0.8);
		float rim = smoothstep(0.92, 1.02, dn) * smoothstep(1.42, 1.18, dn);
		c = mix(c, vec3(0.23, 0.20, 0.18) * (0.6 + 0.7 * a1), rim * 0.75);
		r = mix(r, 0.35, rim * 0.7); m = mix(m, 0.6, rim * 0.7);
		float hole = smoothstep(1.0, 0.86, dn);
		c = mix(c, vec3(0.003), hole); r = mix(r, 1.0, hole); m = mix(m, 0.0, hole);
		vec3 dv = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(dir, 0.0)).xyz);
		lean += dv * (smoothstep(1.55, 1.2, dn) * smoothstep(1.02, 1.2, dn) * 0.8 - smoothstep(0.7, 0.95, dn) * smoothstep(1.15, 1.0, dn) * 0.9);
	}
	if (jag > 0.0) {       // burnt and bare where it tore
		float b = smoothstep(jag * 2.2, 0.0, edge);
		c *= 1.0 - 0.75 * b;
		float lip = smoothstep(0.0035, 0.0012, edge);
		c = mix(c, bare * 0.9, lip); r = mix(r, 0.4, lip);
	}
	if (!FRONT_FACING && hollow) { c *= 0.10; m = 0.0; r = 0.95; }
	ALBEDO = c;
	METALLIC = m;
	ROUGHNESS = r;
	SPECULAR = 0.5;
	NORMAL = normalize(NORMAL + lean);
}
