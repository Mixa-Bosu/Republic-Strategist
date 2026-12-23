shader_type spatial;
render_mode cull_disabled;
// Something armoured after its magazine went up (mission_view.gd): its own
// plating under soot, ragged holes blown out from the inside, and the edges
// of those glowing until they cool.
uniform sampler2D plating : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 paint : source_color = vec4(1.0);
uniform vec3 burst = vec3(0.0);       // where it blew out, in the mesh's own space
uniform float reach = 7.0;            // how far the holes go from there
uniform float size = 1.0;             // metres to a unit of the mesh
uniform float heat = 1.0;             // 1 just now .. 0 cold
uniform float black = 1.0;            // how much of it is under soot (less, and you see what it was)
uniform float eaten = 1.0;            // how ragged it is away from the burst
varying vec3 at;

// After 'Noise - value - 3D' (shadertoy.com/view/4sfGzS), Copyright (c) 2013
// Inigo Quilez, MIT licence: the text is in licence_texts.gd.
float hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float noise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	at = VERTEX;
}

void fragment() {
	vec3 m = at * size;                 // metres
	float big = noise(m * 1.7 + 3.0);
	float mid = noise(m * 5.0);
	float fine = noise(m * 19.0);
	float rag = big * 0.62 + mid * 0.28 + fine * 0.10;
	// Holes: thick round the burst, a few further off.
	float near = 1.0 - clamp(distance(at, burst) / reach, 0.0, 1.0);
	float e = rag - mix(0.27 * eaten, 0.70, near);
	if (e < 0.0) {
		discard;
	}
	float edge = exp(-e * 24.0);
	if (FRONT_FACING) {
		vec3 col = texture(plating, UV).rgb * paint.rgb;
		float soot = clamp(0.35 + near * 0.8 + (mid - 0.5) * 0.9 + (big - 0.5) * 0.7, 0.0, 1.0);
		float streak = noise(vec3(m.x * 7.0, m.y * 0.9, m.z * 7.0));
		soot = clamp(soot + (streak - 0.55) * 0.5, 0.0, 1.0) * black;
		col = mix(col * 0.62, vec3(0.035, 0.031, 0.029) + fine * 0.03, smoothstep(0.15, 0.85, soot));
		// Paint burnt off along the holes: bare, blued metal.
		col = mix(col, vec3(0.20, 0.17, 0.16), smoothstep(0.55, 0.2, abs(e - 0.09) * 12.0) * 0.45 * fine);
		ALBEDO = col;
		ROUGHNESS = 0.95;
		EMISSION = vec3(1.0, 0.30, 0.06) * edge * edge * (0.35 + mid) * heat * 1.3;
	} else {
		// Looking in: gutted, with something still burning at the bottom.
		ALBEDO = vec3(0.03, 0.027, 0.025);
		ROUGHNESS = 1.0;
		NORMAL = -NORMAL;
		EMISSION = vec3(1.0, 0.34, 0.07) * (smoothstep(0.55, 0.9, mid * 0.6 + big * 0.5) * 0.5 + edge * 0.5) * heat;
	}
}
