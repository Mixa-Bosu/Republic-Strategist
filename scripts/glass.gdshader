shader_type canvas_item;
// Blue hologram glass (Casper's pick, Dec 22): faint scanlines over every
// pane, and a pane can lean like a projected sheet: one edge a little
// shorter than the other. Everything inside a leaning pane shares this
// material (use_parent_material), so text and buttons lean with it.

uniform vec4 pane = vec4(0.0);   // x, y, w, h on the screen; w 0 = flat
uniform float lean = 0.0;        // how much shorter the far edge is (- = the left edge)
uniform float lines = 0.075;     // scanline strength

varying float down;

void vertex() {
	vec2 p = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	if (pane.z > 0.0) {
		float u = clamp((p.x - pane.x) / pane.z, -0.2, 1.2);
		float shrink = lean >= 0.0 ? lean * u : -lean * (1.0 - u);
		float mid = pane.y + pane.w * 0.5;
		p.y = mid + (p.y - mid) * (1.0 - shrink);
		VERTEX = (inverse(MODEL_MATRIX) * vec4(p, 0.0, 1.0)).xy;
	}
	down = p.y;
}

void fragment() {
	// Only on the glass itself: flat, see-through colour (a text glyph or a
	// picture has a real texture, a solid border is not see-through).
	if (TEXTURE_PIXEL_SIZE.x > 0.2 && COLOR.a > 0.3 && COLOR.a < 0.97) {
		float l = step(fract(down / 4.0), 0.3);
		COLOR.rgb += vec3(0.67, 0.9, 1.0) * l * lines;
	}
}
