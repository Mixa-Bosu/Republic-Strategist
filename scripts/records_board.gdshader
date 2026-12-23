shader_type spatial;
render_mode unshaded, shadows_disabled;
// The crew records' board on the wall (Casper, Dec 23: "a little fuzzed ...
// until you interact or get closer"): from afar an old hologram screen, soft
// and lined, that comes into focus when you stand in front of it (RecordsBoard).

uniform sampler2D picture : source_color, filter_linear_mipmap, repeat_disable, hint_default_black;
uniform vec3 back : source_color = vec3(0.024, 0.149, 0.235);
uniform float focus : hint_range(0.0, 1.0) = 0.0;
uniform float rows = 62.0;

float noise(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	float blur = 1.0 - focus;
	float beat = floor(TIME * 12.0);
	// A band rolls down it now and then and pulls the rows aside a little.
	float roll = fract(TIME * 0.11);
	float band = smoothstep(0.07, 0.0, abs(UV.y - roll * 1.3 + 0.15));
	vec2 uv = UV;
	uv.x += (band * 0.012 + (noise(vec2(floor(UV.y * rows), beat)) - 0.5) * 0.004) * blur;
	// Soft: the small copies of the picture, five looks at them so no blocks show.
	float lod = mix(0.0, 3.1, blur);
	vec2 s = vec2(0.0062, 0.0092) * blur;
	vec3 c;
	if (blur < 0.02) {
		c = texture(picture, uv).rgb;
	} else {
		vec2 dots = vec2(textureSize(picture, 0));
		vec2 dx = dFdx(UV * dots);
		vec2 dy = dFdy(UV * dots);
		float far = max(lod, 0.5 * log2(max(dot(dx, dx), dot(dy, dy)) + 0.0001));
		c = textureLod(picture, uv, far).rgb * 0.28;
		c += textureLod(picture, uv + s, far).rgb * 0.18;
		c += textureLod(picture, uv - s, far).rgb * 0.18;
		c += textureLod(picture, uv + vec2(s.x, -s.y), far).rgb * 0.18;
		c += textureLod(picture, uv + vec2(-s.x, s.y), far).rgb * 0.18;
	}
	// One colour of light from afar, his own colours up close.
	float light = dot(c, vec3(0.3, 0.55, 0.15));
	c = mix(c, back * 0.75 + vec3(0.42, 0.78, 1.0) * light * 0.85, blur * 0.55);
	// Lines, as long as they are wider than a dot of the window.
	float wide = fwidth(UV.y * rows);
	float line = 0.5 + 0.5 * cos(UV.y * rows * TAU);
	c *= 1.0 - line * mix(0.07, 0.34, blur) * smoothstep(0.55, 0.2, wide);
	c *= 1.0 + blur * (band * 0.35 + (noise(vec2(beat, 3.0)) - 0.5) * 0.06);
	c += (noise(floor(UV * vec2(rows * 1.5, rows)) + beat) - 0.5) * 0.03 * blur;
	ALBEDO = max(c, vec3(0.0));
}
