shader_type spatial;
render_mode depth_draw_opaque, cull_back;
// The works of an engineers' charge from close by (RunTin): brass, steel, paper,
// bakelite, the insulation on the wires. The model brings three colours: red =
// how much light gets there, green = 1 where nothing has rubbed it bare, blue =
// 0 where there is other paint on it (col2).

uniform sampler2D grime : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D scuffed : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 col : source_color = vec3(0.5);
uniform vec3 col2 : source_color = vec3(0.5, 0.05, 0.03);
uniform vec3 bare : source_color = vec3(0.6);      // what is under it, at its edges
uniform float metal = 0.0;                         // 1: it shines in its own colour
uniform float tight = 0.4;                         // how small the light on it is
uniform float dirt = 0.5;
uniform float turned = 0.0;                        // 1: off a lathe, it shines in two fans
uniform vec3 cuts = vec3(0.0);                     // engraved round the rim: how many, how far out, how long
uniform float woven = 0.0;
uniform float vivid = 1.0;                         // more of its colour, by the lamp
uniform float alike = 0.0;                         // 1: in the visor's light all colours of it look about the same
uniform float seed = 0.0;
uniform float seen = 0.0;                          // how much of the visor's own light falls on it
varying vec3 p;
varying vec3 n0;
varying vec3 across;

void vertex() {
	p = VERTEX;
	n0 = NORMAL;
}

vec3 around(sampler2D s, vec3 q, vec3 w) {
	return texture(s, q.zy).rgb * w.x + texture(s, q.xz).rgb * w.y + texture(s, q.xy).rgb * w.z;
}

void fragment() {
	vec3 w = pow(abs(n0), vec3(5.0));
	w /= w.x + w.y + w.z;
	vec3 q = p + seed * vec3(0.37, 0.11, 0.23);
	float big = dot(around(grime, q * 5.0, w), vec3(0.333));
	float fine = dot(around(grime, q * 23.0 + 0.4, w), vec3(0.333));
	vec3 s = around(scuffed, q * 9.0, w);
	float open = COLOR.r;
	vec3 c = mix(col2, col, COLOR.b);
	float shiny = metal * COLOR.b;
	c *= mix(0.78, 1.20, clamp(big * 2.2, 0.0, 1.0)) * mix(0.88, 1.08, s.b);
	float rubbed = smoothstep(0.30, 0.75, (1.0 - COLOR.g) * 0.8 + fine * 0.9 - 0.22);
	c = mix(c, bare, rubbed * 0.7);
	shiny = mix(shiny, max(shiny, 0.8), rubbed * step(0.01, metal));
	float r = length(p.xy);
	if (cuts.x > 0.5 && n0.z > 0.7) {
		float a = atan(p.x, p.y) / TAU * cuts.x;
		float line = abs(fract(a + 0.5) - 0.5) / cuts.x * TAU * r;
		float long = mod(floor(a + 0.5), 5.0) < 0.5 ? 1.7 : 1.0;
		float on = smoothstep(0.00030, 0.00016, line) * step(cuts.y - cuts.z * long, r) * step(r, cuts.y);
		on = max(on, smoothstep(0.00022, 0.00010, abs(r - cuts.y)));
		c *= mix(1.0, 0.22, on);
		shiny *= 1.0 - 0.9 * on;
	}
	if (woven > 0.0) {
		vec2 u = UV * vec2(18.0, 5200.0);
		float over = 0.5 + 0.5 * sin((u.x + u.y) * 3.14159);
		c *= mix(1.0, 0.86 + 0.20 * over, woven);
	}
	// dust where nothing wipes it off, and dirt in the corners
	float deep = 1.0 - smoothstep(0.25, 0.80, open);
	float dust = dirt * clamp(smoothstep(0.32, 0.75, fine * 0.8 + big * 0.5 + deep * 0.35) * 0.55 + deep * 0.30, 0.0, 1.0);
	c = mix(c, vec3(0.105, 0.080, 0.055) * (0.6 + 0.9 * fine), dust);
	shiny *= 1.0 - dust;
	c *= mix(0.10, 1.0, open * sqrt(open));
	// (by the visor one wire is as grey as the next: what's left is to follow it)
	float wire = (0.19 + 0.05 * dot(c, vec3(0.30, 0.50, 0.20))) * (0.75 + 0.5 * fine) * open;
	ALBEDO = mix(c * vivid, vec3(wire), alike * clamp(seen * 3.0, 0.0, 1.0));
	ROUGHNESS = 1.0 - tight * 0.6;
	METALLIC = shiny;
	SPECULAR = mix(0.35, 0.05, max(dust, deep));
	AO = open;
	AO_LIGHT_AFFECT = 0.35;
	across = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(p.y, -p.x, 0.0, 0.0)).xyz + vec3(0.00001));
	float grey = dot(c, vec3(0.30, 0.50, 0.20));
	grey = mix(grey, wire, alike);
	float face = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	EMISSION = vec3(0.55, 0.62, 0.72) * (0.02 + grey) * seen * (0.10 + 0.90 * face * face);
}

void light() {
	float nl = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	vec3 in_ = LIGHT_COLOR * ATTENUATION / PI;
	vec3 h = normalize(LIGHT + VIEW);
	float nh = clamp(dot(NORMAL, h), 0.0, 1.0);
	float e = exp2(3.0 + 6.0 * (1.0 - ROUGHNESS));
	float spot = pow(nh, e) * (e + 8.0) * 0.040;
	if (turned > 0.5 && NORMAL.z > 0.2) {
		float t = dot(across, h);
		spot = mix(spot, pow(max(0.0, 1.0 - t * t), 26.0) * 1.1, 0.8);
	}
	// (there is nothing round it to mirror: a wide soft light stands for the room)
	float wide = pow(nh, 3.0) * 0.55 + 0.12;
	DIFFUSE_LIGHT += in_ * nl * mix(1.0, 0.42, METALLIC);
	SPECULAR_LIGHT += in_ * smoothstep(0.0, 0.25, nl) * mix(vec3(SPECULAR_AMOUNT * spot * 0.30), ALBEDO * (spot + wide) * 1.25, METALLIC);
}
