// What the compound's walls and the fort's pieces have in common: one photo
// laid on in metres from whichever side a face looks, and the dirt's noise.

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

// Which way the photo's u and v run on a face that looks along n, and where on
// it this place is (metres).
void face_of(vec3 n, vec3 at, out vec3 t, out vec3 b, out vec2 p) {
	vec3 a = abs(n);
	if (a.y > 0.72) {
		t = vec3(1.0, 0.0, 0.0);
		b = vec3(0.0, 0.0, 1.0);
		p = at.xz;
	} else if (a.x > a.z) {
		float s = sign(n.x);
		t = vec3(0.0, 0.0, -s);
		b = vec3(0.0, -1.0, 0.0);
		p = vec2(-s * at.z, -at.y);
	} else {
		float s = sign(n.z);
		t = vec3(s, 0.0, 0.0);
		b = vec3(0.0, -1.0, 0.0);
		p = vec2(s * at.x, -at.y);
	}
}
