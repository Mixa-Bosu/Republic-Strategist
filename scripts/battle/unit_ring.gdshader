shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, skip_vertex_transform;
// The ring on the ground round a unit's feet (UnitRing): a thin line with soft
// edges, a dark rim to it (or it is lost on snow) and a faint film inside it. It
// lies on the ground, whatever that does.

uniform vec4 tint : source_color = vec4(0.31, 0.76, 1.0, 1.0);
uniform float power = 1.0;
uniform float shown = 1.0;         // 0: away (the camera is down among them)
uniform float pulse = 0.0;         // 1: it breathes
uniform float radius = 0.52;       // metres, as all of these
uniform float wide = 0.028;        // half the line
uniform float reach = 0.7;         // half the mesh
uniform vec4 lie = vec4(0.0);      // how high the ground is `radius` to the east, west, south, north of him...
uniform float mid = 0.0;           // ... and under him, over the node

const float NEARER = 0.14;         // so far it is moved towards the lens: a hump doesn't swallow it

varying vec2 at;

void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	float k = length(MODEL_MATRIX[0].xyz);
	at = VERTEX.xz * reach;
	vec2 d = at / max(radius, 0.01);
	vec2 rise = vec2(lie.x - lie.y, lie.z - lie.w) * 0.5;
	vec2 bow = vec2(lie.x + lie.y, lie.z + lie.w) * 0.5 - vec2(mid);
	float h = mid + dot(rise, d) + dot(bow, d * d);
	vec4 p = VIEW_MATRIX * vec4(o + vec3(at.x * k, h + 0.03, at.y * k), 1.0);
	VERTEX = p.xyz * (1.0 - min(NEARER / max(length(p.xyz), 0.1), 0.05));
}

void fragment() {
	float r = length(at);
	float px = fwidth(r);
	float half_line = max(wide, px * 0.75);
	float off = abs(r - radius);
	float line = 1.0 - smoothstep(half_line - px * 0.5, half_line + max(px, 0.012), off);
	float glow = exp(-off * 16.0) * 0.22;
	float film = (1.0 - smoothstep(radius - px, radius, r)) * mix(0.03, 0.12, r / radius);
	float edge = 1.0 - smoothstep(reach * 0.93, reach, r);
	float breath = mix(1.0, 0.68 + 0.32 * sin(TIME * 2.6), pulse);
	float rim = (1.0 - smoothstep(half_line, half_line + max(px, 0.05), off)) * 0.34;
	float lit = clamp(max(line * 0.92, glow + film), 0.0, 1.0);
	float all = lit + rim * (1.0 - lit);
	ALBEDO = mix(vec3(0.0, 0.04, 0.08), tint.rgb, lit / max(all, 0.001));
	ALPHA = all * edge * power * shown * breath;
}
