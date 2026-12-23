shader_type spatial;
render_mode cull_disabled;
// The deck plates of a boarded ship's big rooms (DeckLook): plates two tiles
// wide with seams and scuffs, and what is painted on them.
uniform sampler2D paint : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform vec4 mark : source_color = vec4(1.0, 0.75, 0.2, 1.0);
uniform vec2 size = vec2(18.7);      // metres
uniform int kind = 0;                // 0 hangar, 1 round room, 2 hold
uniform vec2 pad = vec2(-5.1, 0.0);  // hangar: the middle of her landing square, from the middle of the room
uniform float seed = 0.0;
varying vec2 at;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7)) + seed) * 43758.5453);
}

float band(float d, float w) {
	float e = fwidth(d) * 0.75 + 0.004;
	return 1.0 - smoothstep(w - e, w + e, abs(d));
}

float box(vec2 p, vec2 b) {
	vec2 q = abs(p) - b;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0);
}

void vertex() {
	at = VERTEX.xz;
}

void fragment() {
	vec2 p = at;
	float wide = 3.4;
	vec2 cell = floor(p / wide + 0.5);
	vec2 in_ = abs(fract(p / wide + 0.5) - 0.5) * wide;
	float seam = min(wide * 0.5 - in_.x, wide * 0.5 - in_.y);
	float r = length(p);
	if (kind == 1) {
		if (r > 8.75) {
			discard;
		}
		// Rings of plates round the middle.
		float ring = floor(r / 2.35);
		float n = ring < 0.5 ? 1.0 : 6.0 * ring;
		float a = atan(p.y, p.x) / TAU + 0.5;
		cell = vec2(ring, floor(a * n));
		float across = (0.5 - abs(fract(a * n) - 0.5)) / n * TAU * r;
		float along = 0.5 * 2.35 - abs(mod(r, 2.35) - 0.5 * 2.35);
		seam = ring < 0.5 ? along : min(across, along);
	}
	vec3 grain = texture(paint, p * 0.21 + cell * 0.37).rgb;
	float shade = 0.82 + 0.26 * hash(cell);
	vec3 c = tint.rgb * grain * shade * 0.62;
	c *= mix(0.35, 1.0, smoothstep(0.012, 0.05, seam));
	c += tint.rgb * 0.05 * band(seam - 0.075, 0.012);
	// Paint, worn where people walk.
	float worn = smoothstep(0.12, 0.5, grain.g + 0.25 * hash(floor(p * 9.0)));
	float lines = 0.0;
	float dash = 0.0;
	if (kind == 0) {
		float b = box(p - pad, vec2(4.6, 4.55));
		float run = p.x + p.y;
		dash = band(b, 0.17) * step(0.5, fract(run * 0.72));
		lines = band(b - 0.32, 0.035) + band(b + 0.32, 0.035);
		lines += (band(p.y - pad.y - 1.25, 0.04) + band(p.y - pad.y + 1.25, 0.04)) * step(pad.x + 5.0, p.x);
	} else if (kind == 1) {
		lines = band(r - 7.05, 0.05) + band(r - 8.6, 0.07);
	} else {
		lines = (band(p.y - 0.0, 0.04)) * 0.0 + band(box(p, size * 0.5 - 0.35), 0.05);
		dash = (band(abs(p.y) - 1.55, 0.06) + band(abs(p.y) - 4.1, 0.05)) * step(0.35, fract(p.x * 0.45));
	}
	c = mix(c, mark.rgb * 0.55, clamp(lines + dash, 0.0, 1.0) * worn * 0.8);
	ALBEDO = c;
	ROUGHNESS = 0.62;
	METALLIC = 0.15;
	SPECULAR = 0.35;
}
