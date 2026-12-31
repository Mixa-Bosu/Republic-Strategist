class_name VetLiftKit
extends RefCounted
## What the lift of 1140 Prism Court is made of, and what goes on in it: the
## car itself with its doors, its lamps and the floor somebody cuts open, the
## respirator with its two loose tubes, your own arm in white plate, the letter
## and the dumpling, and the sounds nobody has a file for (the lift's tune, your
## own breath).
##
## The car is 2.5 x 2.4 m and 2.55 m high, its doors at -z, its floor at y = 0.
## The car's floor is SHAFT above the bottom of the shaft (vet_shaft).

const LW := 2.5
const LD := 2.4
const LH := 2.55
const HOLE := Vector3(0.0, 0.0, -0.18)     ## where the pilot cuts through
const SMALL := 0.235                         ## a bit wider than a helmet
const LARGE := 0.43                          ## a man in armour
const THICK := 0.09
const HATCH := Vector3(0.0, 2.55, 0.62)
const GRILLES := [Vector3(-1.08, 2.55, 0.0), Vector3(1.08, 2.55, 0.0)]
const WARM := Color("ffd9a6")
const RED := Color("ff3420")

## The floor: worn plates with seams. What is cut out of it is not there, the
## cut goes round behind the torch and cools from white to black.
const FLOOR := "shader_type spatial; render_mode cull_disabled;
uniform sampler2D grime : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 col = vec3(0.29, 0.27, 0.243);
uniform vec2 hole; uniform float gone = 0.0;
uniform float ring = 0.235; uniform float start = 0.0; uniform float sweep = 0.0; uniform float heat = 1.0;
uniform float inside = 0.0; uniform float scorch = 0.0;
varying vec3 wp; varying vec3 lp; varying float side;
void vertex() { lp = VERTEX; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; side = NORMAL.y; }
void fragment() {
	vec2 p = lp.xz;
	float wob = texture(grime, p * 0.9).r;
	vec2 d = p - hole;
	float r = length(d);
	float edge = r + (wob - 0.5) * 0.008;
	if (inside < 0.5 && edge < gone) { discard; }
	vec3 mean = textureLod(grime, vec2(0.5), 10.0).rgb;
	float g = texture(grime, p / 1.1).r / max(mean.r, 0.01);
	float g2 = texture(grime, p / 4.1 + 0.31).r / max(mean.r, 0.01);
	float k = mix(1.0, g * mix(1.0, g2, 0.8), 0.9);
	float s = abs(fract(p.x / 0.5) - 0.5) * 0.5;
	float seam = smoothstep(0.010, 0.004, s) * step(0.5, side);
	vec3 base = col * clamp(k, 0.15, 1.7) * (1.0 - 0.75 * seam);
	float away = min(1.25 - abs(p.x), 1.2 - abs(p.y));
	base *= mix(0.55, 1.0, smoothstep(0.0, 0.35, away));
	vec3 hot = vec3(0.0);
	float ang = atan(d.y, d.x) - start;
	ang = mod(ang, TAU);
	float line = abs(r - ring + (wob - 0.5) * 0.008);
	float cut = step(ang, sweep) * step(0.001, sweep);
	float behind = max(sweep - ang, 0.0);
	float t = exp(-behind * 1.15) * heat;
	float slit = smoothstep(0.006, 0.002, line) * cut;
	float halo = smoothstep(0.075, 0.0, line) * cut;
	base *= 1.0 - 0.9 * slit;
	base *= 1.0 - 0.55 * halo * (1.0 - t);
	float burnt = smoothstep(gone + 0.12, gone + 0.01, r) * scorch * step(0.01, gone);
	base *= 1.0 - 0.7 * burnt;
	hot += mix(vec3(1.0, 0.16, 0.02), vec3(1.0, 0.86, 0.66), t) * slit * (0.25 + 6.0 * t) * heat;
	hot += vec3(1.0, 0.30, 0.06) * halo * halo * t * 0.9;
	hot += vec3(1.0, 0.28, 0.05) * smoothstep(gone + 0.05, gone, r) * step(0.01, gone) * heat * 1.2 * step(sweep, 0.001);
	ALBEDO = base; ROUGHNESS = clamp(0.62 + (1.0 - k) * 0.5 - 0.15 * seam, 0.2, 1.0); METALLIC = 0.12; SPECULAR = 0.4; EMISSION = hot;
}"

## The crack between the doors: the floors' lamps go by behind it.
const CRACK := "shader_type spatial; render_mode unshaded, shadows_disabled, cull_disabled;
uniform float by = 0.0; uniform float power = 1.0; uniform vec3 c : source_color = vec3(1.0, 0.86, 0.62);
varying float h;
void vertex() { h = UV.y; }
void fragment() { float y = fract(h * 0.55 + by); float k = smoothstep(0.0, 0.10, y) * smoothstep(0.42, 0.26, y); ALBEDO = mix(vec3(0.012), c * 2.2, k * power); }"

const TUBE_N := 9

## A ribbed tube through nine places that can move every frame.
const TUBE := "shader_type spatial; render_mode cull_disabled;
uniform vec3 p[9]; uniform float r = 0.0185; uniform vec3 col = vec3(0.045, 0.047, 0.05); uniform float hot = 0.0;
varying float along;
vec3 at(float t) {
	float x = clamp(t, 0.0, 1.0) * 8.0; int i = int(min(floor(x), 7.0)); float f = x - float(i);
	vec3 b = p[i]; vec3 c = p[i + 1];
	vec3 a = i > 0 ? p[i - 1] : b * 2.0 - c; vec3 d = i < 7 ? p[i + 2] : c * 2.0 - b;
	return 0.5 * ((2.0 * b) + (c - a) * f + (2.0 * a - 5.0 * b + 4.0 * c - d) * f * f + (3.0 * b - a - 3.0 * c + d) * f * f * f);
}
void vertex() {
	float t = VERTEX.y; along = t;
	vec3 m = at(t); vec3 w = normalize(at(min(t + 0.01, 1.0)) - at(max(t - 0.01, 0.0)));
	vec3 u = normalize(cross(w, abs(w.x) < 0.8 ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 0.0, 1.0))); vec3 v = cross(w, u);
	float rib = 0.5 + 0.5 * cos(t * 26.0 * TAU);
	float end = smoothstep(0.955, 0.965, t) + smoothstep(0.035, 0.025, t);
	float rr = r * mix(0.86 + 0.16 * rib, 1.22, clamp(end, 0.0, 1.0));
	vec3 o = u * VERTEX.x + v * VERTEX.z;
	VERTEX = m + o * rr;
	NORMAL = normalize(o + w * sin(t * 26.0 * TAU) * 0.55 * (1.0 - clamp(end, 0.0, 1.0)));
}
void fragment() {
	float end = step(0.96, along) + step(along, 0.03);
	float rib = 0.5 + 0.5 * cos(along * 26.0 * TAU);
	ALBEDO = mix(col * mix(0.45, 1.5, rib), vec3(0.20, 0.21, 0.22), clamp(end, 0.0, 1.0)); ROUGHNESS = mix(0.6, 0.32, clamp(end, 0.0, 1.0)); METALLIC = 0.6 * clamp(end, 0.0, 1.0); SPECULAR = 0.45;
	EMISSION = vec3(0.35, 0.75, 1.0) * hot * step(0.955, along);
}"

## Dust that comes off the hatch, and the haze a lamp shows.
const BEAM := "shader_type spatial; render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled; uniform float tall = 1.5; uniform vec3 c = vec3(0.6, 0.75, 1.0); uniform float power = 0.0; varying float h; void vertex() { h = VERTEX.y / tall; } void fragment() { float f = pow(abs(dot(NORMAL, VIEW)), 1.4); ALBEDO = c * power * f * (1.0 - h) * (1.0 - h); }"

static var _tube_mesh: ArrayMesh


# ================================================================ the car

## The whole car. Gives back what moves or changes in it.
static func car(up: Node3D) -> Dictionary:
	var out := {}
	var still := Node3D.new()
	still.name = "Still"
	up.add_child(still)
	var wall := VetKit.worn(Color("7d705c"), 5.2, 0.30, 0.5, 0.2, 0.2)
	var trim := VetKit.worn(Color("8a6a38"), 2.0, 0.5, 0.32, 0.7, 0.1)
	var dark := VetKit.worn(Color("23252a"), 3.0, 0.5, 0.55, 0.3, 0.2)
	var black := VetKit.worn(Color("08090a"))
	# The roof, with a hatch in it and two grilles by the side walls.
	VetKit.box(still, Vector3(LW, 0.06, 1.44), Vector3(0, LH + 0.03, -0.48), dark)
	VetKit.box(still, Vector3(LW, 0.06, 0.24), Vector3(0, LH + 0.03, 1.08), dark)
	for s in [-1.0, 1.0]:
		VetKit.box(still, Vector3(0.93, 0.06, 0.72), Vector3(s * 0.785, LH + 0.03, 0.60), dark)
		VetKit.box(still, Vector3(0.05, 0.05, 0.72), Vector3(s * 0.335, LH - 0.012, 0.60), trim)
		VetKit.box(still, Vector3(0.72, 0.05, 0.05), Vector3(0, LH - 0.012, 0.60 + s * 0.375), trim)
	VetKit.box(still, Vector3(1.3, 0.04, 1.2), Vector3(0, LH + 0.42, 0.6), black)
	# (what's round the hatch up there is shut in: nothing shows past its edges when it jumps)
	for s in [-1.0, 1.0]:
		VetKit.box(still, Vector3(0.04, 0.38, 1.2), Vector3(s * 0.63, LH + 0.23, 0.6), black)
		VetKit.box(still, Vector3(1.22, 0.38, 0.04), Vector3(0, LH + 0.23, 0.6 + s * 0.58), black)
	# (the walls go past the roof and the floor and round each other's corners: where they only met, the city showed through)
	var tall := LH + 0.16
	for s in [-1.0, 1.0]:
		VetKit.box(still, Vector3(0.06, tall, LD + 0.24), Vector3(s * (LW / 2 + 0.03), LH / 2, 0), dark)
		for i in 3:
			var z := -LD / 2 + (i + 0.5) * LD / 3
			VetKit.box(still, Vector3(0.02, 1.32, LD / 3 - 0.05), Vector3(s * (LW / 2 - 0.01), 1.74, z), wall)
			VetKit.box(still, Vector3(0.02, 0.86, LD / 3 - 0.05), Vector3(s * (LW / 2 - 0.01), 0.57, z), wall)
		VetKit.rod(still, Vector3(s * RAIL, 1.08, -LD / 2 + 0.12), Vector3(s * RAIL, 1.08, LD / 2 - 0.12), 0.021, trim)
		for z in [-0.95, 0.0, 0.95]:
			VetKit.rod(still, Vector3(s * RAIL, 1.08, z), Vector3(s * LW / 2, 1.04, z), 0.012, trim)
		for z in [-LD / 2 + 0.12, LD / 2 - 0.12]:
			VetKit.ball(still, Vector3(s * RAIL, 1.08, z), 0.024, trim, 12)
		VetKit.box(still, Vector3(0.03, 0.1, LD), Vector3(s * (LW / 2 - 0.015), 0.06, 0), trim)
	# The back wall, where you stand: the same plates, a rail, and somebody's scratches.
	VetKit.box(still, Vector3(LW + 0.10, tall, 0.06), Vector3(0, LH / 2, LD / 2 + 0.03), dark)
	for i in 3:
		var x := -LW / 2 + (i + 0.5) * LW / 3
		VetKit.box(still, Vector3(LW / 3 - 0.05, 1.32, 0.02), Vector3(x, 1.74, LD / 2 - 0.01), wall)
		VetKit.box(still, Vector3(LW / 3 - 0.05, 0.86, 0.02), Vector3(x, 0.57, LD / 2 - 0.01), wall)
	VetKit.rod(still, Vector3(-LW / 2 + 0.12, 1.08, LD / 2 - 0.075), Vector3(LW / 2 - 0.12, 1.08, LD / 2 - 0.075), 0.021, trim)
	for x in [-1.0, 0.0, 1.0]:
		VetKit.rod(still, Vector3(x, 1.08, LD / 2 - 0.075), Vector3(x, 1.04, LD / 2), 0.012, trim)
	VetKit.box(still, Vector3(LW, 0.1, 0.03), Vector3(0, 0.06, LD / 2 - 0.015), trim)
	# The front: frame, number, buttons, notice.
	var z := -LD / 2
	for s in [-1.0, 1.0]:
		VetKit.box(still, Vector3(0.52, tall, 0.1), Vector3(s * (0.75 + 0.26), LH / 2, z), wall)
		VetKit.box(still, Vector3(0.018, 2.14, 0.125), Vector3(s * 0.752, 1.07, z), dark)
	VetKit.box(still, Vector3(1.5, LH - 2.06, 0.1), Vector3(0, 2.14 + (LH - 2.06) / 2, z), wall)
	VetKit.box(still, Vector3(1.5, 0.018, 0.125), Vector3(0, 2.142, z), dark)
	VetKit.box(still, Vector3(1.5, 0.012, 0.22), Vector3(0, 0.004, z - 0.02), trim)
	VetKit.box(still, Vector3(0.52, 0.2, 0.03), Vector3(0, 2.345, z + 0.062), VetKit.worn(Color("101113"), 0.5, 0.3, 0.3))
	out.number = DotBoard.make(Vector2(0.48, 0.16), Vector2i(33, 11))
	up.add_child(out.number)
	out.number.position = Vector3(0, 2.345, z + 0.0785)
	var pn := Vector3(0.99, 1.32, z + 0.056)
	VetKit.box(still, Vector3(0.3, 0.84, 0.02), pn, trim)
	out.buttons = []
	# (worn ivory caps, hardly lit; the one that was pressed burns)
	var caps := []
	for i in 40:
		caps.append([Vector2(-0.108 + (i % 5) * 0.054, -0.252 + (i / 5) * 0.072), Vector2(0.036, 0.036), Color("fff2dc"), (i * 7 + i / 5) % 30])
	var tray := RangeKit.Heap.new([])
	var panel_at := Transform3D(Basis.IDENTITY, pn + Vector3(0, -0.078, 0.006))
	LampKit.add_keys(tray, panel_at, LampKit.keys(Vector2(0.27, 0.56), caps), LampKit.own_keys(Color.WHITE, 0.10))
	tray.done(still)
	out.pressed = Node3D.new()
	up.add_child(out.pressed)
	var one := RangeKit.Heap.new([])
	LampKit.add_keys(one, panel_at * Transform3D(Basis.IDENTITY, Vector3(-0.108 + 4 * 0.054, -0.252 + 7 * 0.072, 0.0006)), LampKit.keys(Vector2(0.040, 0.040), [[Vector2.ZERO, Vector2(0.0365, 0.0365), Color("ffc36a"), (39 * 7 + 7) % 30]], {"paint": Color("2b2620")}), LampKit.own_keys(Color.WHITE, 2.0))
	one.done(out.pressed)
	VetKit.box(still, Vector3(0.2, 0.1, 0.012), pn + Vector3(0, 0.345, 0.014), dark)
	VetKit.box(still, Vector3(0.3, 0.42, 0.006), Vector3(-1.0, 1.55, z + 0.055), VetKit.worn(Color("d9d2be"), 0.5, 0.5, 0.9, 0, 0))
	VetKit.words(up, "MAX. LOAD\n8 PERSONS", Vector3(-1.0, 1.62, z + 0.062), 0, 0.0011, Color("3a342a"), 44)
	VetKit.words(up, "PRISM COURT\nHOUSING OFFICE", Vector3(-1.0, 1.44, z + 0.062), 0, 0.0007, Color("5a5244"), 40)
	# The lamp in the roof and the grilles.
	out.panel = LampKit.own(Color("ffeccc"), 1.0, true)        # (the paint of both panes: it flickers and dies)
	for s in [-1.0, 1.0]:
		LampKit.on(up, Vector3(0.58, 0.03, 0.8), Vector3(s * 0.30, LH - 0.012, -0.32), out.panel, 1.35, {"out": Vector3.DOWN, "throw": 0.0, "lens_round": 0.02})
	for g: Vector3 in GRILLES:
		VetKit.box(still, Vector3(0.24, 0.03, 0.62), Vector3(g.x, LH - 0.01, g.z), black)
		VetKit.box(still, Vector3(0.27, 0.025, 0.025), Vector3(g.x, LH - 0.03, g.z - 0.31), trim)
		VetKit.box(still, Vector3(0.27, 0.025, 0.025), Vector3(g.x, LH - 0.03, g.z + 0.31), trim)
		for i in 8:
			VetKit.box(still, Vector3(0.24, 0.02, 0.018), Vector3(g.x, LH - 0.03, g.z - 0.26 + i * 0.075), trim, Vector3(28, 0, 0))
	# The emergency lamp: a dome in a cage by the door.
	var bulb := Vector3(-0.78, 2.33, z + 0.158)
	VetKit.box(still, Vector3(0.23, 0.04, 0.215), Vector3(bulb.x, 2.437, z + 0.155), dark)
	VetKit.box(still, Vector3(0.16, 0.13, 0.02), Vector3(bulb.x, 2.36, z + 0.058), dark)
	VetKit.lathe(still, [[0.0, 2.386], [0.074, 2.386], [0.094, 2.394], [0.094, 2.418]], dark, Vector3(bulb.x, 0, bulb.z), 32)
	out.dome = VetKit.ball(up, bulb, 0.072, VetKit.worn(Color("5a1a12"), 0.4, 0.4, 0.25, 0.0, 0.0), 18)
	(out.dome as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# (its wires go round the glass and meet in a ring under it)
	var wire := func(turn: float, down: float) -> Vector3:
		return bulb + Vector3(cos(turn) * sin(down), cos(down), sin(turn) * sin(down)) * 0.088
	for a in 6:
		for k in 7:
			VetKit.rod(still, wire.call(a * PI / 3, deg_to_rad(48.0 + k * 17.0)), wire.call(a * PI / 3, deg_to_rad(65.0 + k * 17.0)), 0.0034, dark)
	for down in [97.0, 167.0]:
		for a in 24:
			VetKit.rod(still, wire.call(a * TAU / 24, deg_to_rad(down)), wire.call((a + 1) * TAU / 24, deg_to_rad(down)), 0.0034, dark)
	# Behind the doors: a bare wall, near enough to touch.
	var stone := VetKit.worn(Color("6a6660"), 2.4, 1.0, 0.95, 0.0, 0.0)
	VetKit.box(still, Vector3(1.9, 3.2, 0.1), Vector3(0, 1.2, z - 0.33), stone)
	VetKit.box(still, Vector3(1.9, 0.16, 0.06), Vector3(0, 1.62, z - 0.27), VetKit.worn(Color("4a4238"), 0.9, 1.1, 0.7, 0.4, 0.0))
	for x in [-0.62, -0.2, 0.22, 0.64]:
		VetKit.ball(still, Vector3(x, 1.62, z - 0.24), 0.018, dark, 8)
	VetKit.box(still, Vector3(1.9, 0.012, 0.02), Vector3(0, 0.86, z - 0.275), dark)
	for s in [-1.0, 1.0]:
		VetKit.box(still, Vector3(0.05, 2.5, 0.3), Vector3(s * 0.90, 1.2, z - 0.18), dark)
	VetKit.box(still, Vector3(1.9, 0.3, 0.3), Vector3(0, 2.36, z - 0.2), dark)
	out.crack = _quad(up, 0.05, 2.12, Vector3(0, 1.07, z - 0.075), CineKit.shader_mat(CRACK, {"power": 0.0}))
	VetKit.weld(still)
	# The doors, and the plate everybody's boots have been against.
	out.doors = []
	var kick := VetKit.worn(Color("7a7f84"), 1.6, 0.8, 0.42, 0.6, 0.2)
	var leaf := VetKit.worn(Color("44566a"), 1.3, 1.0, 0.42, 0.35, 0.25)
	var edge := VetKit.worn(Color("56697c"), 0.9, 0.9, 0.36, 0.45, 0.2)
	var seal := VetKit.worn(Color("1b2021"), 0.8, 0.5, 0.6, 0.2, 0.0)
	for s in [-1.0, 1.0]:
		var d := Node3D.new()
		d.name = "Door"
		up.add_child(d)
		# (the frame that goes with them isn't here: it would lie over the lamp, the notice and the buttons)
		VetKit.box(d, Vector3(0.747, 2.130, 0.044), Vector3(s * 0.3765, 1.070, z - 0.018), leaf)
		VetKit.box(d, Vector3(0.012, 2.130, 0.050), Vector3(s * 0.009, 1.070, z - 0.018), seal)
		_eight(d, Vector3(s * 0.385, 1.20, z + 0.006), Vector2(0.60, 1.62), 0.115, 0.016, 0.008, seal)
		_eight(d, Vector3(s * 0.385, 1.20, z + 0.007), Vector2(0.566, 1.586), 0.108, 0.030, 0.012, edge)
		_eight(d, Vector3(s * 0.385, 1.20, z + 0.006), Vector2(0.500, 1.520), 0.094, 0.010, 0.008, seal)
		for i in 3:
			VetKit.box(d, Vector3(0.478, 0.012, 0.012), Vector3(s * 0.385, 1.20 + (i - 1) * 0.036, z + 0.006), edge)
			VetKit.box(d, Vector3(0.478, 0.006, 0.006), Vector3(s * 0.385, 1.191 + (i - 1) * 0.036, z + 0.005), seal)
		VetKit.box(d, Vector3(0.70, 0.245, 0.008), Vector3(s * 0.372, 0.158, z + 0.010), kick)
		VetKit.weld(d)
		out.doors.append(d)
	# The hatch.
	var h := Node3D.new()
	h.name = "Hatch"
	up.add_child(h)
	h.position = HATCH
	VetKit.box(h, Vector3(0.62, 0.035, 0.70), Vector3(0, 0.02, -0.02), VetKit.worn(Color("54565a"), 1.4, 0.8, 0.5, 0.45, 0.0))
	VetKit.box(h, Vector3(0.44, 0.012, 0.06), Vector3(0, -0.004, -0.02), dark)
	VetKit.box(h, Vector3(0.06, 0.012, 0.52), Vector3(0, -0.004, -0.02), dark)
	VetKit.rod(h, Vector3(-0.09, -0.035, 0.22), Vector3(0.09, -0.035, 0.22), 0.009, trim)
	for x in [-0.09, 0.09]:
		VetKit.rod(h, Vector3(x, -0.035, 0.22), Vector3(x, 0.0, 0.22), 0.009, trim)
	VetKit.weld(h)
	out.hatch = h
	# The floor.
	var fl := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(LW, 0.02, LD)
	fl.mesh = bm
	fl.position.y = -0.01
	out.floor_mat = CineKit.shader_mat(FLOOR, {"grime": load(VetKit.GRIME), "hole": Vector2(HOLE.x, HOLE.z)}) as ShaderMaterial
	fl.material_override = out.floor_mat
	up.add_child(fl)
	out.floor = fl
	return out


const RAIL := 1.175


## A frame with its corners cut off: as big as `size`, `wide` across, its middle at `at`.
static func _eight(up: Node3D, at: Vector3, size: Vector2, cut: float, wide: float, thick: float, mat: Material) -> void:
	var a := size.x / 2 - wide / 2
	var b := size.y / 2 - wide / 2
	var slant := (cut - wide * 0.293) * sqrt(2.0) + wide * 0.42
	for s in [-1.0, 1.0]:
		VetKit.box(up, Vector3(size.x - cut * 2.0 + wide * 0.41, wide, thick), at + Vector3(0, s * b, 0), mat)
		VetKit.box(up, Vector3(wide, size.y - cut * 2.0 + wide * 0.41, thick), at + Vector3(s * a, 0, 0), mat)
		for t in [-1.0, 1.0]:
			VetKit.box(up, Vector3(slant, wide, thick * 0.98), at + Vector3(s * (size.x / 2 - cut / 2 - wide * 0.354), t * (size.y / 2 - cut / 2 - wide * 0.354), 0), mat, Vector3(0, 0, -45.0 * s * t))


static func _quad(up: Node3D, w: float, h: float, at: Vector3, mat: Material) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = Vector2(w, h)
	var n := MeshInstance3D.new()
	n.mesh = q
	n.material_override = mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.position = at
	up.add_child(n)
	return n


## What you see through the hole: the shaft under the lift, its floor SHAFT
## down, and the light from the lobby door falling into it.
const SHAFT := 2.98
const CRATE := 1.03

static func under(up: Node3D) -> Dictionary:
	var out := {}
	var n := Node3D.new()
	n.name = "Under"
	up.add_child(n)
	out.node = n
	var wall := VetKit.worn(Color("4a4c50"), 3.0, 0.9, 0.8, 0.05, 0.0)
	var dark := VetKit.worn(Color("202327"), 1.6, 0.8, 0.6, 0.3, 0.0)
	var steel := VetKit.worn(Color("5b6066"), 1.4, 0.8, 0.45, 0.5, 0.0)
	VetKit.box(n, Vector3(3.0, 0.1, 3.0), Vector3(0, -SHAFT - 0.05, 0), wall)
	for s in [-1.0, 1.0]:
		VetKit.box(n, Vector3(0.1, SHAFT, 3.0), Vector3(s * 1.55, -SHAFT / 2 - 0.12, 0), wall)
		VetKit.box(n, Vector3(3.0, SHAFT, 0.1), Vector3(0, -SHAFT / 2 - 0.12, s * 1.55), wall)
	# (her joists: none of them runs across the hole)
	for z in [-0.95, HOLE.z + LARGE + 0.16, 1.05]:
		VetKit.box(n, Vector3(2.5, 0.1, 0.08), Vector3(0, -0.17, z), steel)
	# What he stands on to reach: a crate somebody left at the bottom.
	VetKit.box(n, Vector3(0.62, CRATE, 0.62), Vector3(HOLE.x, -SHAFT + CRATE * 0.5 - 0.02, HOLE.z + 0.06), dark)
	VetKit.box(n, Vector3(0.66, 0.05, 0.66), Vector3(HOLE.x, -SHAFT + CRATE - 0.025, HOLE.z + 0.06), steel)
	VetKit.weld(n)
	# The plate's own edge, still hot, and the pieces that fall.
	out.rims = []
	for k in [SMALL, LARGE]:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color("2c2826")
		m.roughness = 0.5
		m.metallic = 0.5
		m.emission_enabled = true
		m.emission = Color("ff8a34")
		m.emission_energy_multiplier = 0.0
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		var rim := VetKit.lathe(up, [[k + 0.010, 0.001], [k, 0.001], [k - 0.004, -0.03], [k + 0.002, -THICK]], m, HOLE, 72)
		rim.visible = false
		out.rims.append([rim, m])
	out.plug = _piece(up, 0.0, SMALL - 0.006, 0.0, 360.0)
	out.halves = [_piece(up, SMALL, LARGE - 0.006, -40.0, 138.0), _piece(up, SMALL, LARGE - 0.006, 140.0, 318.0)]
	out.beam = VetKit.lathe(up, [[SMALL * 0.96, 0.0], [SMALL * 2.1, 1.5]], CineKit.shader_mat(BEAM, {"power": 0.0}), HOLE)
	(out.beam as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return out


## A piece of the plate: from r0 out to r1, from a0 round to a1 (degrees).
static func _piece(up: Node3D, r0: float, r1: float, a0: float, a1: float) -> Node3D:
	var n := Node3D.new()
	up.add_child(n)
	n.position = HOLE
	n.visible = false
	var top := VetKit.worn(Color("4a453e"), 1.1, 0.9, 0.7, 0.1, 0.0)
	var hot := StandardMaterial3D.new()
	hot.albedo_color = Color("2c2826")
	hot.emission_enabled = true
	hot.emission = Color("ff7a24")
	hot.emission_energy_multiplier = 2.2
	hot.cull_mode = BaseMaterial3D.CULL_DISABLED
	VetKit.lathe(n, [[r1 - 0.004, 0.0], [r0 + (0.004 if r0 > 0.0 else 0.0), 0.0]], top, Vector3.ZERO, 48, true, a0, a1)
	VetKit.lathe(n, [[r1 - 0.004, -0.05], [r1, -0.048], [r1, -0.002], [r1 - 0.004, 0.0]], hot, Vector3.ZERO, 48, true, a0, a1)
	VetKit.lathe(n, [[r1, -0.05], [maxf(r0, 0.001), -0.05]], VetKit.worn(Color("202327"), 1.6, 0.8, 0.6, 0.3, 0.0), Vector3.ZERO, 48, true, a0, a1)
	n.set_meta("hot", hot)
	return n


# ================================================================ something that's carried

## A thing that goes from where it is to where it's wanted, and stays there as
## that place moves (a hand, a back, the floor). aim: a Callable that gives its
## place in the world (Transform3D).
class Thing extends RefCounted:
	var node: Node3D
	var now := Transform3D.IDENTITY
	var aim := Callable()
	var arc := Vector3.ZERO
	var _off := VetLiftMan.Way.new()
	var _turn := Vector3.ZERO
	var _t := 1.0
	var _secs := 1.0
	var _vel := Vector3.ZERO

	func _init(n: Node3D) -> void:
		node = n
		now = n.global_transform

	func put(at: Transform3D) -> void:
		aim = func(): return at
		_off.jump(Vector3.ZERO)
		_t = 1.0
		_secs = 1.0
		_turn = Vector3.ZERO
		place()

	func go(to: Callable, secs: float, by := Vector3.ZERO) -> void:
		var goal: Transform3D = to.call()
		aim = to
		arc = by
		_off.jump(now.origin - goal.origin)
		_off.vel = _vel
		_off.go(Vector3.ZERO, secs)
		_turn = BodyLayer._turn_of(now.basis.get_rotation_quaternion() * goal.basis.get_rotation_quaternion().inverse())
		_t = 0.0
		_secs = maxf(secs, 0.01)

	func there() -> bool:
		return _t >= _secs

	func step(dt: float) -> void:
		var was := now.origin
		_off.step(dt)
		_t = minf(_t + dt, _secs)
		place()
		if dt > 0.0:
			_vel = ((now.origin - was) / dt).limit_length(4.0)

	## Again, once whoever it goes with is posed.
	func place() -> void:
		if node == null or not is_instance_valid(node) or not aim.is_valid():
			return
		var goal: Transform3D = aim.call()
		var e := TrooperRig.ease(_t / _secs)
		var o := _turn * (1.0 - e)
		var q := goal.basis.get_rotation_quaternion()
		if o.length() > 0.0001:
			q = Quaternion(o.normalized(), o.length()) * q
		now = Transform3D(Basis(q), goal.origin + _off.at + arc * sin(e * PI))
		node.global_transform = Transform3D(now.basis.scaled_local(node.scale), now.origin) if node.scale != Vector3.ONE else now


# ================================================================ the respirator

## One of the two packs, with its two tubes loose. It stands on y = 0 at its own
## middle, as it hangs on a back: its tubes at +z, towards him.
class Pack extends RefCounted:
	var node: Node3D
	var tubes := {}                 ## "l"/"r" -> MeshInstance3D
	var pts := {}                   ## and its nine places now (world)
	var held := {}                  ## the end is somebody's (a Callable that gives [place, the way it points in])
	var held_w := {}                ## how much of it (0 to 1), eased by whoever has it
	var worn: VetLiftMan            ## on whose back, and how much of each tube is where it belongs (0 to 1)
	var fit := {"l": 0.0, "r": 0.0}
	var drape := 0.0                ## how much its loose tubes hang over his shoulders (0 to 1)
	var tuck := 0.0                 ## how much they lie down its front, out of the way (1: as it's carried)
	var off := Vector3.ZERO
	var straps := {}                ## "l"/"r" -> its strap, that an arm goes through
	var fold := {"l": 0.0, "r": 0.0}     ## how flat a strap lies against it (1: as it's carried)
	var loop := {"l": 0.0, "r": 0.0}     ## how far it stands open to its side for an arm (1), or lies where it's worn (0)
	var _laid := {}
	var _swing := {"l": Vector3.ZERO, "r": Vector3.ZERO}
	var _swing_v := {"l": Vector3.ZERO, "r": Vector3.ZERO}
	var _was := Vector3.INF
	var _vel := Vector3.ZERO

	func show(yes: bool) -> void:
		node.visible = yes
		for s in tubes:
			(tubes[s] as Node3D).visible = yes

	## Where on the pack a tube comes out (his left one, for "l"), and where it
	## goes into a helmet, in the space of the man who wears it, at rest.
	const PORT := Vector3(0.062, 1.500, -0.116)
	const IN := Vector3(0.088, 1.478, 0.186)
	## The way a worn tube lies round a helmet.
	const LIES := [Vector3(0.060, 1.497, -0.118), Vector3(0.072, 1.541, -0.106), Vector3(0.103, 1.569, -0.076), Vector3(0.130, 1.582, -0.028),
		Vector3(0.143, 1.572, 0.018), Vector3(0.147, 1.556, 0.058), Vector3(0.140, 1.529, 0.103), Vector3(0.117, 1.499, 0.152), Vector3(0.090, 1.478, 0.186)]

	## And a loose one over his shoulder, before it's plugged in: beside his neck,
	## over the pack's strap and down in front of it.
	const HANGS := [Vector3(0.062, 1.500, -0.116), Vector3(0.078, 1.556, -0.104), Vector3(0.108, 1.580, -0.066), Vector3(0.138, 1.568, -0.012),
		Vector3(0.146, 1.543, 0.046), Vector3(0.138, 1.510, 0.108), Vector3(0.118, 1.462, 0.164), Vector3(0.104, 1.402, 0.196), Vector3(0.098, 1.338, 0.203)]

	## And while it's carried: over its top and down its front, between the straps.
	const TUCKED := [Vector3(0.062, 1.500, -0.116), Vector3(0.060, 1.533, -0.102), Vector3(0.053, 1.546, -0.072), Vector3(0.045, 1.528, -0.042),
		Vector3(0.040, 1.486, -0.034), Vector3(0.037, 1.438, -0.034), Vector3(0.035, 1.390, -0.035), Vector3(0.034, 1.342, -0.036), Vector3(0.034, 1.294, -0.037)]

	func port(s: String) -> Vector3:
		var p := PORT
		p.x *= 1.0 if s == "l" else -1.0
		return node.global_transform * (p - off)

	func tick(dt: float) -> void:
		if not node.visible and worn == null:
			return
		var here := node.global_transform
		if _was == Vector3.INF:
			_was = here.origin
		var v := (here.origin - _was) / maxf(dt, 0.001)
		var acc := (v - _vel).limit_length(3.0)
		_vel = v
		_was = here.origin
		for s in tubes:
			# (loose, they swing a little after the pack)
			_swing_v[s] += (_swing[s] * -90.0 - _swing_v[s] * 7.0) * dt - acc * 0.35
			_swing[s] = (_swing[s] + _swing_v[s] * dt as Vector3).limit_length(0.09)

	## The straps, as folded and as open as they're told to be.
	func _lay_straps() -> void:
		for s in straps:
			var k := Vector2(fold[s], loop[s])
			if _laid.get(s, Vector2(-1, -1)) == k:
				continue
			_laid[s] = k
			var w := _weights(s)
			for i in 3:
				(straps[s] as MeshInstance3D).set_blend_shape_value(i, w[i])

	func _weights(s: String) -> Array:
		var l: float = loop[s]
		var u: float = 1.0 - float(fold[s])
		return [1.0 - u, u * l * l, u * 2.0 * l * (1.0 - l)]

	## Some places along a strap as it is now (the world's).
	func strap_points(s: String) -> Array:
		var w := _weights(s)
		var out := []
		if straps.has(s):
			for q: Array in (straps[s] as MeshInstance3D).get_meta("along"):
				out.append(node.global_transform * ((q[0] as Vector3) * (1.0 - w[0] - w[1] - w[2]) + (q[1] as Vector3) * w[0] + (q[2] as Vector3) * w[1] + (q[3] as Vector3) * w[2] - off))
		return out

	## Where the tubes are, from where the pack, the hand and the helmet are now.
	## Call it last, when everybody is posed.
	func lay() -> void:
		_lay_straps()
		var here := node.global_transform
		for s in tubes:
			var side := 1.0 if s == "l" else -1.0
			var line: Array = []
			var a := port(s)
			var up := here.basis.y.normalized()
			var fwd := here.basis.z.normalized()
			var out := here.basis.x.normalized() * side
			var sw: Vector3 = _swing[s]
			# Loose: up out of the pack, over, and down in front of it.
			var loose := [a, a + up * 0.055 + out * 0.012, a + up * 0.098 + out * 0.036 + fwd * 0.018, a + up * 0.112 + out * 0.066 + fwd * 0.055 + sw * 0.2, a + up * 0.090 + out * 0.094 + fwd * 0.092 + sw * 0.4,
				a + up * 0.042 + out * 0.112 + fwd * 0.118 + sw * 0.6, a - up * 0.022 + out * 0.118 + fwd * 0.130 + sw * 0.8, a - up * 0.088 + out * 0.114 + fwd * 0.130 + sw, a - up * 0.150 + out * 0.104 + fwd * 0.122 + sw]
			if tuck > 0.0:
				for i in TUBE_N:
					var p: Vector3 = TUCKED[i]
					p.x *= side
					loose[i] = (loose[i] as Vector3).lerp(here * (p - off), tuck)
			if worn != null and drape > 0.0:
				var chest := worn.moved("chest")
				# (it comes out of the pack wherever that is just now)
				var from := a - chest * Vector3(HANGS[0].x * side, HANGS[0].y, HANGS[0].z)
				for i in TUBE_N:
					var p: Vector3 = HANGS[i]
					p.x *= side
					loose[i] = (loose[i] as Vector3).lerp(chest * p + from * maxf(0.0, 1.0 - i / 3.0) + sw * (float(i) / TUBE_N) * 0.6, drape)
			var h: float = held_w.get(s, 0.0)
			if h > 0.0 and held.has(s) and (held[s] as Callable).is_valid():
				var e: Array = (held[s] as Callable).call()
				var b: Vector3 = e[0]
				var in_: Vector3 = e[1]
				var far := a.distance_to(b)
				var c1 := a + up * minf(0.16, far * 0.45) + out * 0.05
				var c2 := b - in_ * minf(0.16, far * 0.45) + up * 0.02
				for i in TUBE_N:
					var t := float(i) / (TUBE_N - 1)
					loose[i] = (loose[i] as Vector3).lerp(a.bezier_interpolate(c1, c2, b, t), h)
			var f: float = fit[s]
			if worn != null and f > 0.0:
				var chest := worn.moved("chest")
				var head := worn.moved("head")
				for i in TUBE_N:
					var p: Vector3 = LIES[i]
					p.x *= side
					var t := smoothstep(0.10, 0.62, float(i) / (TUBE_N - 1))
					loose[i] = (loose[i] as Vector3).lerp((chest * p).lerp(head * p, t), f)
			# (the plate on his shoulder comes up with his arm: it goes round that)
			if worn != null and maxf(drape, f) > 0.0:
				var plate: Vector3 = (worn.seen.get(s + "_shoulder", Vector3.INF) as Vector3) + worn.way_on_him("chest", Vector3(side * 0.9, 0.45, 0.0)) * 0.035
				if plate.is_finite():
					for i in range(2, TUBE_N if f <= 0.0 and h <= 0.0 else TUBE_N - 1):
						var away := (loose[i] as Vector3) - plate
						var deep := 0.122 - away.length()
						if deep > 0.0 and away.length() > 0.01:
							loose[i] = (loose[i] as Vector3) + away.normalized() * deep * maxf(drape, f)
			# (and beside his helmet, whichever way he turns it)
			if worn != null and maxf(drape, f) > 0.0 and h < 1.0:
				for i in range(1, TUBE_N - 1):
					var bone := Geometry3D.get_closest_point_to_segment(loose[i], worn.on_him("head", Vector3(0, 1.545, 0.0)), worn.on_him("head", Vector3(0, 1.69, 0.0)))
					var away := (loose[i] as Vector3) - bone
					var deep := (0.149 if i < TUBE_N - 2 else 0.138) - away.length()
					if deep > 0.0 and away.length() > 0.01:
						loose[i] = (loose[i] as Vector3) + away.normalized() * deep * maxf(drape, f) * (1.0 - h)
			for i in TUBE_N:
				line.append(loose[i])
			pts[s] = line
			((tubes[s] as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("p", PackedVector3Array(line))

	func glow(s: String, k: float) -> void:
		((tubes[s] as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("hot", k)


## The pilot, with his DC-17 on his hip.
static func pilot(up: Node3D, flour := 0.45) -> TrooperRig:
	return VetMen.make(up, "pilot", {"flour": flour, "pistol": true})


static func pack(up: Node3D) -> Pack:
	var p := Pack.new()
	p.node = VetMen.pack(up)
	p.off = p.node.get_meta("off")
	_strap_it(p)
	for s in ["l", "r"]:
		p.tubes[s] = tube(up)
	return p


## Its two straps are one piece with it, bent to a chest that isn't there while
## it's carried. Here they come off as meshes of their own that can lie flat
## against it, stand open for an arm, and come round to where they're worn.
const FRONT := -0.0605             ## all of it that's further to his front than this is strap (as it's worn)
const HINGE := 0.10                ## how far from his middle a strap's two ends are
static var _parts := {}            ## the mesh it's in -> [the pack, left strap, right strap, places along left, along right]

static func _strap_it(p: Pack) -> void:
	for mi: MeshInstance3D in p.node.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or mi.mesh.get_surface_count() != 1:
			continue
		if not _parts.has(mi.mesh):
			_parts[mi.mesh] = _cut_straps(mi.mesh, mi.transform)
		var got: Array = _parts[mi.mesh]
		if got.is_empty():
			continue
		var mat := mi.get_active_material(0)
		mi.mesh = got[0]
		mi.set_surface_override_material(0, mat)
		for i in 2:
			var n := MeshInstance3D.new()
			n.name = "Strap" + ["L", "R"][i]
			n.mesh = got[1 + i]
			n.transform = mi.transform
			n.set_surface_override_material(0, mat)
			n.set_meta("along", got[3 + i])
			mi.get_parent().add_child(n)
			p.straps[["l", "r"][i]] = n


static func _cut_straps(mesh: Mesh, x: Transform3D) -> Array:
	var a: Array = mesh.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	if ix.is_empty():
		return []
	a[Mesh.ARRAY_BONES] = null
	a[Mesh.ARRAY_WEIGHTS] = null
	var on := [PackedInt32Array(), PackedInt32Array(), PackedInt32Array()]
	for t in range(0, ix.size(), 3):
		var mid := Vector3.ZERO
		var ahead := -INF
		for k in 3:
			var q := x * v[ix[t + k]]
			mid += q / 3.0
			ahead = maxf(ahead, q.z)
		var which := 0 if ahead <= FRONT + 0.0004 else (1 if mid.x > -0.003 else 2)
		for k in 3:
			on[which].append(ix[t + k])
	if on[1].is_empty() or on[2].is_empty():
		return []
	var out := []
	var body := ArrayMesh.new()
	var b := a.duplicate()
	b[Mesh.ARRAY_INDEX] = on[0]
	body.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b)
	out.append(body)
	var along := []
	var back := x.affine_inverse()
	for i in [1, 2]:
		var side := 1.0 if i == 1 else -1.0
		# (only the vertices it uses)
		var new_of := {}
		var ids := PackedInt32Array()
		var mine := PackedInt32Array()
		for k in on[i]:
			if not new_of.has(k):
				new_of[k] = ids.size()
				ids.append(k)
			mine.append(new_of[k])
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		for w in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV]:
			if a[w] == null:
				continue
			var from = a[w]
			var to = from.duplicate()
			var per: int = from.size() / v.size()
			to.resize(ids.size() * per)
			for k in ids.size():
				for e in per:
					to[k * per + e] = from[ids[k] * per + e]
			arr[w] = to
		arr[Mesh.ARRAY_INDEX] = mine
		var shapes := []
		var places := []
		for kind in 3:
			var sh := []
			sh.resize(Mesh.ARRAY_MAX)
			var vs: PackedVector3Array = (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).duplicate()
			var ns: PackedVector3Array = (arr[Mesh.ARRAY_NORMAL] as PackedVector3Array).duplicate()
			for k in vs.size():
				var q := x * vs[k]
				vs[k] = back * _strap_to(q, side, kind)
				if kind > 0:
					var turn := Basis(Vector3.UP, side * deg_to_rad([0.0, 90.0, 52.0][kind]) * smoothstep(0.0, 0.05, q.z - FRONT))
					ns[k] = (back.basis * (turn * (x.basis * ns[k]))).normalized()
			sh[Mesh.ARRAY_VERTEX] = vs
			sh[Mesh.ARRAY_NORMAL] = ns
			if arr[Mesh.ARRAY_TANGENT] != null:
				sh[Mesh.ARRAY_TANGENT] = arr[Mesh.ARRAY_TANGENT]
			shapes.append(sh)
		for k in range(0, ids.size(), maxi(1, ids.size() / 60)):
			var q: Vector3 = x * v[ids[k]]
			places.append([q, _strap_to(q, side, 0), _strap_to(q, side, 1), _strap_to(q, side, 2)])
		var m := ArrayMesh.new()
		m.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
		for nm in ["fold", "open", "mid"]:
			m.add_blend_shape(nm)
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, shapes)
		out.append(m)
		along.append(places)
	return out + along


## A place on a strap as it's worn, when the strap lies flat (0), stands open to
## the side (1), or is half round between that and where it's worn, wide (2).
static func _strap_to(p: Vector3, side: float, kind: int) -> Vector3:
	var d := p.z - FRONT
	var u := smoothstep(0.0, 0.05, d)
	var w := p.x * side - HINGE
	if kind == 0:
		return Vector3(side * (HINGE + w * 0.92), p.y, FRONT + d * 0.13)
	var turn := deg_to_rad(90.0 if kind == 1 else 52.0)
	var big := 1.12 if kind == 1 else 1.55
	var to := Vector3(side * (HINGE + w * cos(turn) + d * sin(turn) * big), 1.335 + (p.y - 1.335) * 1.10, FRONT + d * cos(turn) * big - w * sin(turn))
	return p.lerp(to, u)


## A tube whose places are in the world (its node stays at the origin).
static func tube(up: Node3D, r := 0.0185) -> MeshInstance3D:
	if _tube_mesh == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var rings := 132
		var seg := 12
		for i in rings + 1:
			for j in seg + 1:
				var a := TAU * j / seg
				st.set_normal(Vector3(cos(a), 0, sin(a)))
				st.set_uv(Vector2(float(j) / seg, float(i) / rings))
				st.add_vertex(Vector3(cos(a), float(i) / rings, sin(a)))
		for i in rings:
			for j in seg:
				var q := i * (seg + 1) + j
				for k in [q, q + seg + 1, q + 1, q + 1, q + seg + 1, q + seg + 2]:
					st.add_index(k)
		_tube_mesh = st.commit()
	var n := MeshInstance3D.new()
	n.mesh = _tube_mesh
	n.material_override = CineKit.shader_mat(TUBE, {"r": r})
	n.custom_aabb = AABB(Vector3.ONE * -4.0, Vector3.ONE * 8.0)
	n.top_level = true
	n.add_to_group("loose")
	up.add_child(n)
	n.global_transform = Transform3D.IDENTITY
	return n


# ================================================================ your own arm

## An arm in plain white plate, and nothing else of him: the General's, in this
## chapter. side "r" or "l". Its rig is a VetLiftMan's like any other.
static func arm(up: Node3D, side := "r") -> TrooperRig:
	var b := Bodygroups.DEFAULT.duplicate()
	b.armour = "trooper"
	b.helmet = true
	b.back = "none"
	var r := TrooperRig.create(VetMen.TALL, Color.WHITE, "clone_unassigned:" + Bodygroups.encode(b), false)
	r.anim_set = "hub"
	up.add_child(r)
	VetMen.flour(r, 0.45)
	var want := []
	for i in r.skeleton().get_bone_count():
		var n := r.skeleton().get_bone_name(i)
		if n.contains("Bip01_%s_" % side.to_upper()) and (n.contains("UpperArm") or n.contains("Forearm") or n.contains("Hand") or n.contains("Finger") or n.contains("Wrist") or n.contains("Ulna") or n.contains("Elbow")):
			want.append(n)
	for mi: MeshInstance3D in r.find_children("*", "MeshInstance3D", true, false):
		if not mi.visible or mi.skin == null or mi.mesh == null:
			mi.visible = false
			continue
		var cut := _only(mi, r.skeleton(), want)
		if cut == null:
			mi.visible = false
			continue
		var mats := []
		for i in mi.mesh.get_surface_count():
			mats.append(mi.get_active_material(i))
		mi.mesh = cut
		for i in cut.get_surface_count():
			mi.set_surface_override_material(i, mats[int(cut.surface_get_name(i))])
	return r


## Of a skinned mesh, what hangs on these bones.
static func _only(mi: MeshInstance3D, sk: Skeleton3D, want: Array) -> ArrayMesh:
	var binds := {}
	for b in mi.skin.get_bind_count():
		var n := String(mi.skin.get_bind_name(b))
		if n == "" and mi.skin.get_bind_bone(b) >= 0:
			n = sk.get_bone_name(mi.skin.get_bind_bone(b))
		if n in want:
			binds[b] = true
	var out := ArrayMesh.new()
	for sf in mi.mesh.get_surface_count():
		var arr := mi.mesh.surface_get_arrays(sf)
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
		var ws: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
		if vs.is_empty() or bones.is_empty():
			continue
		var per := bones.size() / vs.size()
		var is_in := PackedByteArray()
		is_in.resize(vs.size())
		for v in vs.size():
			var w := 0.0
			for k in per:
				if ws[v * per + k] > 0.0 and binds.has(bones[v * per + k]):
					w += ws[v * per + k]
			is_in[v] = 1 if w > 0.5 else 0
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(vs.size()))
		var keep := PackedInt32Array()
		for t in range(0, idx.size() - 2, 3):
			if is_in[idx[t]] + is_in[idx[t + 1]] + is_in[idx[t + 2]] == 3:
				keep.append(idx[t])
				keep.append(idx[t + 1])
				keep.append(idx[t + 2])
		if keep.is_empty():
			continue
		arr[Mesh.ARRAY_INDEX] = keep
		var flags := Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if per == 8 else 0
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, flags)
		out.surface_set_name(out.get_surface_count() - 1, str(sf))
	return out if out.get_surface_count() > 0 else null


# ================================================================ what comes out of his pockets

const PAGE := "shader_type spatial; render_mode cull_disabled; uniform float open = 0.0; uniform float wrote = 0.0; uniform sampler2D grime : source_color, repeat_enable; varying vec2 u;
float h(vec2 q) { return fract(sin(dot(q, vec2(12.9898, 78.233))) * 43758.5453); }
void vertex() { u = UV; float f = abs(UV.y - 0.5) * 2.0; float third = step(0.5, UV.y) * 2.0 - 1.0; float a = (1.0 - open) * 2.75 * step(0.001, f); vec3 v = VERTEX; float z = v.z; v.z = z * cos(a * 0.98); v.y += abs(z) * sin(a) + 0.004 * sin(UV.x * 3.0 + UV.y * 5.0) * open + 0.002 * f; VERTEX = v; NORMAL = normalize(vec3(0.0, cos(a), -third * sin(a))); }
void fragment() {
	float g = texture(grime, u * 0.7).r;
	vec3 paper = vec3(0.86, 0.82, 0.71) * mix(0.82, 1.06, g);
	float fold = smoothstep(0.012, 0.0, abs(u.y - 0.5)) + 0.7 * smoothstep(0.010, 0.0, abs(u.x - 0.5));
	paper *= 1.0 - 0.30 * fold;
	float row = u.y * 17.0; float r = floor(row); float f = fract(row);
	float last = step(12.0, r); float len = mix(0.72, 0.9, h(vec2(r, 3.0))); if (r == 1.0) len = 0.42;
	float ink = step(0.10, u.x) * step(u.x, len) * step(1.0, r) * step(r, 13.0);
	float words = step(0.24, h(vec2(floor(u.x * 26.0), r)));
	float stroke = smoothstep(0.17, 0.05, abs(f - 0.5 - 0.20 * sin(u.x * 210.0 + h(vec2(r)) * 9.0) * h(vec2(floor(u.x * 60.0), r))));
	float now = mix(1.0, step(u.x, 0.10 + (wrote * 2.0 - (r - 12.0)) * 0.8) * step(r - 12.0, wrote * 2.0), last);
	paper = mix(paper, vec3(0.17, 0.17, 0.20), ink * words * stroke * now * 0.8);
	ALBEDO = FRONT_FACING ? paper : paper * 0.92; ROUGHNESS = 0.95; SPECULAR = 0.1;
}"

## A letter gone soft at the folds. open: 0 folded, 1 flat. wrote: how much of
## the last two lines is there.
static func letter(up: Node3D) -> MeshInstance3D:
	var m := PlaneMesh.new()
	m.size = Vector2(0.135, 0.19)
	m.subdivide_width = 6
	m.subdivide_depth = 11
	var n := MeshInstance3D.new()
	n.mesh = m
	n.material_override = CineKit.shader_mat(PAGE, {"grime": load(VetKit.GRIME)})
	n.visible = false
	n.add_to_group("loose")
	up.add_child(n)
	return n


static func pencil(up: Node3D) -> Node3D:
	var n := Node3D.new()
	n.visible = false
	n.add_to_group("loose")
	up.add_child(n)
	VetKit.rod(n, Vector3(0, 0.014, 0), Vector3(0, 0.085, 0), 0.0042, VetKit.worn(Color("b9862c"), 0.3, 0.5, 0.6, 0.0, 0.0))
	VetKit.rod(n, Vector3(0, 0.085, 0), Vector3(0, 0.094, 0), 0.0044, VetKit.worn(Color("9a5a50"), 0.3, 0.5, 0.8, 0.0, 0.0))
	VetKit.lathe(n, [[0.0, 0.0], [0.0042, 0.014]], VetKit.worn(Color("c9a878"), 0.3, 0.4, 0.8, 0.0, 0.0), Vector3.ZERO, 8)
	return n


## Something the size of a fist, wrapped in paper with its ends twisted.
static func dumpling(up: Node3D) -> Node3D:
	var n := Node3D.new()
	n.visible = false
	n.add_to_group("loose")
	up.add_child(n)
	var paper := VetKit.worn(Color("cdbf9c"), 0.16, 1.1, 0.95, 0.0, 0.0)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var rng := RandomNumberGenerator.new()
	rng.seed = 40
	var rows := []
	for i in 9:
		var row := []
		var u := float(i) / 8.0
		var r := 0.036 * sqrt(maxf(0.0, sin(PI * clampf(u * 1.02, 0.0, 1.0)))) if u < 0.86 else 0.013 + (u - 0.86) * 0.13
		for j in 11:
			var a := TAU * j / 11.0
			var k := r * rng.randf_range(0.90, 1.10)
			row.append(Vector3(cos(a) * k, 0.072 * u + (rng.randf_range(-0.003, 0.003) if i > 0 else 0.0), sin(a) * k))
		rows.append(row)
	for i in 8:
		for j in 11:
			var q := (j + 1) % 11
			for v in [rows[i][j], rows[i + 1][j], rows[i][q], rows[i][q], rows[i + 1][j], rows[i + 1][q]]:
				st.add_vertex(v)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("d6c8a4")
	m.roughness = 0.95
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	mi.position.y = -0.034
	n.add_child(mi)
	return n


## His rifle, by itself (its barrel along -Z, its grip at the origin more or less).
static func rifle(up: Node3D) -> Node3D:
	var g := TrooperRig.blaster_model(VetMen.TALL)
	if g == null:
		return null
	up.add_child(g)
	g.add_to_group("loose")
	return g


# ================================================================ sounds nobody has a file for

static var _bell: AudioStreamWAV
static var _breath: AudioStreamWAV

## One note of the lift's tune: soft, hollow, a little out of tune, A4.
static func bell() -> AudioStreamWAV:
	if _bell == null:
		var rate := 16000
		var n := int(rate * 1.1)
		var data := PackedByteArray()
		data.resize(n * 2)
		var w := TAU * 440.0 / rate
		for i in n:
			var t := float(i) / rate
			var e := minf(1.0, t * 90.0) * exp(-t * 3.6)
			var x := sin(w * i) * 0.6 + sin(w * i * 2.004) * 0.22 * exp(-t * 5.0) + sin(w * i * 3.01) * 0.09 * exp(-t * 9.0)
			data.encode_s16(i * 2, int(clampf(x * e, -1.0, 1.0) * 15000.0))
		_bell = _wav(data, rate, false)
	return _bell


## A breath in and a breath out inside a helmet, round and round.
static func breath() -> AudioStreamWAV:
	if _breath == null:
		var rate := 11025
		var secs := 3.7
		var n := int(rate * secs)
		var data := PackedByteArray()
		data.resize(n * 2)
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		var a := 0.0
		var b := 0.0
		var c := 0.0
		for i in n:
			var t := float(i) / rate
			var in_ := smoothstep(0.05, 0.5, t) * (1.0 - smoothstep(0.95, 1.25, t))
			var out := smoothstep(1.55, 1.75, t) * (1.0 - smoothstep(2.0, 3.3, t))
			var x := rng.randf_range(-1.0, 1.0)
			# (in: through the valve, high and thin; out: low and wide)
			a += (x - a) * (0.55 if t < 1.4 else 0.20)
			b += (a - b) * (0.30 if t < 1.4 else 0.10)
			c = a - b
			var click := exp(-absf(t - 1.38) * 220.0) * 0.35 * x
			data.encode_s16(i * 2, int(clampf(c * (in_ * 0.62 + out * 1.25) + click, -1.0, 1.0) * 22000.0))
		_breath = _wav(data, rate, true)
	return _breath


static func _wav(data: PackedByteArray, rate: int, round: bool) -> AudioStreamWAV:
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = rate
	s.data = data
	if round:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_end = data.size() / 2
	return s


## The tune: [half tones from A4, beats]. It goes where the song you're thinking
## of goes, up to the last note but one of every line. That one's wrong.
const TUNE := [[3, 1], [7, 1], [8, 1], [10, 2], [8, 1], [7, 1], [3, 2], [5, 1], [8, 1], [7, 1], [6, 3], [-99, 1],
	[3, 1], [7, 1], [8, 1], [10, 2], [12, 1], [10, 1], [8, 2], [7, 1], [5, 1], [2, 1], [4, 3], [-99, 2]]
const BASS := [-9, -4, -9, -2, -7, -2, -9, -10]
