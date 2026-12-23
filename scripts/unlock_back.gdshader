shader_type canvas_item;
// Behind something you've just unlocked (UnlockReveal): the ship goes dark,
// beams of light turn slowly behind the model, and a ring runs out from it
// the moment it opens.

uniform vec4 tint : source_color = vec4(0.94, 0.38, 0.48, 1.0);
uniform vec2 mid = vec2(0.5, 0.43);      // where the model stands
uniform float aspect = 1.7778;
uniform float dark = 0.0;                // how far the ship is away
uniform float beams = 0.0;
uniform float ring = 0.0;                // 0 to 1, out to the corners
uniform float flash = 0.0;
uniform float turn = 0.0;                // seconds

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 p = UV - mid;
	p.x *= aspect;
	float r = length(p);
	float a = atan(p.y, p.x);
	vec3 blue = vec3(0.36, 0.76, 1.0);
	vec3 col = mix(vec3(0.02, 0.085, 0.145), vec3(0.002, 0.016, 0.032), smoothstep(0.05, 0.9, r));
	float wide = pow(0.5 + 0.5 * sin(a * 7.0 + turn * 0.22 + 0.7 * sin(a * 2.0 - turn * 0.1)), 5.0);
	float thin = pow(0.5 + 0.5 * sin(a * 11.0 - turn * 0.3), 14.0);
	float fall = smoothstep(0.03, 0.3, r) * exp(-r * 2.3);
	col += (blue * wide * 0.34 + tint.rgb * thin * 0.6) * fall * beams;
	col += blue * exp(-r * r * 9.0) * 0.16 * beams;
	float out_at = ring * 1.35;
	float w = 0.006 + 0.05 * ring;
	col += mix(tint.rgb, vec3(1.0), 0.35) * smoothstep(w, 0.0, abs(r - out_at)) * pow(1.0 - ring, 1.5) * step(0.0005, ring);
	col += vec3(0.85, 0.95, 1.0) * flash * exp(-r * 1.6);
	col += (hash(FRAGCOORD.xy) - 0.5) / 160.0;      // (so the dark doesn't band)
	COLOR = vec4(col, dark * mix(0.95, 1.0, flash));
}
