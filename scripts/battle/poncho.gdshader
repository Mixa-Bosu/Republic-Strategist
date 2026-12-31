shader_type spatial;
render_mode cull_disabled;
// The poncho's fine sheet, laid through the knots PonchoCloth moves (`net`,
// with a rim of one knot all round). UV2 = its place on the net. CUSTOM0 = where
// the point lies under the pack and its straps as it was draped (w: how much it
// is held there), CUSTOM1 and 2 = how both run across and along.

uniform sampler2D net : filter_nearest, repeat_disable;
uniform mat4 yoke = mat4(1.0);         // how his pack has turned, and his size
uniform vec4 bells[2];               // the plates on his shoulders: middle, how round
uniform vec4 rods[20];               // his arms (six) and legs (four): two each, an end and how thick
uniform vec3 rod_top[10];            // which way is over an arm, before a leg
uniform vec3 rod_in[10];             // inside an arm, behind a leg
uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D bumps : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D weave : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float bump = 1.0;
uniform float thread = 0.62;         // how much of the weave shows
uniform bool lining = true;          // darker inside (the sheet, not the collar)
uniform bool hangs = true;           // laid through the net (the sheet), or an ordinary mesh (the collar)
uniform vec2 metres = vec2(2.24, 2.127);   // of cloth to the whole picture
uniform bool holes = true;           // the burns in it go right through; or they're only black
uniform float slack = 0.0;           // how much further off his arms and legs it lies
uniform float lifts = 0.0;           // the plates on his shoulders lift it right up to his neck too (1)

void vertex() {
	if (hangs) {
		ivec2 size = textureSize(net, 0);
		vec2 g = clamp(UV2, vec2(0.0), vec2(size) - vec2(3.001));
		ivec2 b = ivec2(floor(g));
		vec2 f = g - vec2(b);
		vec2 e = 1.0 - f;
		vec4 wx = vec4(e.x * e.x * e.x, 3.0 * f.x * f.x * f.x - 6.0 * f.x * f.x + 4.0, 3.0 * e.x * e.x * e.x - 6.0 * e.x * e.x + 4.0, f.x * f.x * f.x) / 6.0;
		vec4 wy = vec4(e.y * e.y * e.y, 3.0 * f.y * f.y * f.y - 6.0 * f.y * f.y + 4.0, 3.0 * e.y * e.y * e.y - 6.0 * e.y * e.y + 4.0, f.y * f.y * f.y) / 6.0;
		vec4 dx = vec4(-e.x * e.x, 3.0 * f.x * f.x - 4.0 * f.x, -3.0 * e.x * e.x + 4.0 * e.x, f.x * f.x) * 0.5;
		vec4 dy = vec4(-e.y * e.y, 3.0 * f.y * f.y - 4.0 * f.y, -3.0 * e.y * e.y + 4.0 * e.y, f.y * f.y) * 0.5;
		vec3 at = vec3(0.0);
		vec3 u = vec3(0.0);
		vec3 v = vec3(0.0);
		for (int j = 0; j < 4; j++) {
			for (int i = 0; i < 4; i++) {
				vec3 p = texelFetch(net, min(b + ivec2(i, j), size - ivec2(1)), 0).xyz;
				at += p * wx[i] * wy[j];
				u += p * dx[i] * wy[j];
				v += p * wx[i] * dy[j];
			}
		}
		vec3 gap = (yoke * vec4(CUSTOM0.xyz, 1.0)).xyz - at;
		float m = CUSTOM0.w;
		u = mix(u, mat3(yoke) * CUSTOM1.xyz, m) + gap * CUSTOM1.w;
		v = mix(v, mat3(yoke) * CUSTOM2.xyz, m) + gap * CUSTOM2.w;
		at += gap * m;
		vec3 n = normalize(cross(u, v));
		// Whichever way he moves, his arms and legs stay on their own side of it
		// (the net does that for its knots, this for all that lies between them).
		vec2 flat_at = vec2((UV.y * 2048.0 / 1040.0 * 2.0 - 1.0) * 0.54, UV.x * metres.x - 1.02);
		float loose = smoothstep(0.96, 0.60, m);
		float phi = clamp(-flat_at.y / 0.26, -1.0, 1.0) * 1.35;
		for (int j = 0; j < 10; j++) {
			if (j < 6 ? (flat_at.y > 0.80 || (abs(flat_at.x) < 0.12 && flat_at.y > -0.20)) : abs(flat_at.y) < 0.40) {
				continue;
			}
			vec4 a = rods[j * 2];
			vec4 to = rods[j * 2 + 1];
			vec3 ab = to.xyz - a.xyz;
			float t = clamp(dot(at - a.xyz, ab) / dot(ab, ab), 0.0, 1.0);
			vec3 off = at - a.xyz - ab * t;
			float wide = mix(a.w, to.w, (j == 0 || j == 3) ? min(t * 1.6, 1.0) : t) + 0.004 + slack;
			float in_by = wide - length(off);
			if (in_by > -0.012) {            // (it comes away from him in a soft bend)
				vec3 home = j < 6 ? rod_top[j] * cos(phi) + rod_in[j] * sin(phi) : (flat_at.y < 0.0 ? rod_top[j] : rod_in[j]);
				vec3 way = normalize(off + home * max(in_by, 0.0) * 1.5);
				float high = dot(off, way);
				float need = sqrt(max(high * high - dot(off, off) + wide * wide, 0.0)) - high;
				float on = min((in_by + 0.012) / 0.024, 1.0);
				at += way * (on < 1.0 ? 0.012 * on * on : need) * loose;
				float same = dot(n, way);
				n = normalize(mix(n, way * sign(same), on * loose * abs(same) * 0.8));
			}
		}
		vec4 bell = bells[flat_at.x > 0.0 ? 0 : 1];
		vec3 off = at - bell.xyz;
		float in_by = bell.w - length(off);
		if (in_by > -0.02) {
			float so = smoothstep(0.42, 0.34, abs(flat_at.x)) * smoothstep(0.40, 0.30, abs(flat_at.y)) * max(loose, lifts * smoothstep(0.06, 0.12, abs(flat_at.x)));
			float on = min((in_by + 0.02) / 0.04, 1.0);
			off = normalize(off);
			at += off * (on < 1.0 ? 0.02 * on * on : in_by) * so;
			n = normalize(mix(n, off, on * so * 0.85));
		}
		VERTEX = at;
		NORMAL = n;
		TANGENT = normalize(u);
		BINORMAL = normalize(v);
	}
}

/// One paint for both: the sheet's picture (alpha = its torn edge), its bumps,
/// and the weave (6 cm of it: bumps, and its shade in the alpha).
void fragment() {
	vec4 c = texture(paint, UV);
	if (!holes) {
		float burnt = 1.0 - smoothstep(0.64, 0.72, c.b / max(c.g, 0.0001));     // (scorched yellow round them, and in them)
		c = vec4(mix(c.rgb, vec3(0.004, 0.0035, 0.003), burnt * (1.0 - c.a)), max(c.a, burnt));
	}
	vec4 w = texture(weave, UV * metres / 0.05);
	c.rgb *= mix(1.0, w.a * 1.56, thread);
	vec3 n = texture(bumps, UV).xyz * 2.0 - 1.0;
	n.xy = n.xy * bump + (w.xy * 2.0 - 1.0) * thread * 0.55;
	// Which way the picture lies on the cloth here (OpenGL bumps: green is up the picture).
	vec3 px = dFdx(VERTEX);
	vec3 py = dFdy(VERTEX);
	vec2 ux = dFdx(UV);
	vec2 uy = dFdy(UV);
	float turned = ux.x * uy.y - uy.x * ux.y;
	vec3 along = normalize((px * uy.y - py * ux.y) * sign(turned) + vec3(0.000001));
	vec3 down = normalize((py * ux.x - px * uy.x) * sign(turned) + vec3(0.000001));
	NORMAL = normalize(along * n.x - down * n.y + NORMAL * max(n.z, 0.2));
	ALBEDO = (lining && !FRONT_FACING) ? c.rgb * 0.42 : c.rgb;
	ROUGHNESS = 0.92;
	SPECULAR = 0.22;
	RIM = 0.18;
	RIM_TINT = 0.6;
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
