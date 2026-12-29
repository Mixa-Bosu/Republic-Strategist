class_name CineKit
extends RefCounted
## The building blocks of the 3D cutscenes (scripts/cine): ships with engine
## glow, the star sky, planets with an atmosphere, turbolaser fire, flashes
## and fireballs. The shots themselves are in cine_shots.gd.
##
## Space shots work at 1 unit = 10 m, so a Venator is about 114 units long.
## Every ship comes back with its bow along -Z, whichever way its file faces.

const UNIT := 10.0

## What the shots need to know about each ship: its length in metres, which
## way its bow points in the file (+1 = +Z), a roll to level it, the engine
## nozzles (x, y, z, radius in ship lengths from the middle of the hull,
## +z = aft) and the colour they burn. plates = the material of flat lit discs
## in the file's own nozzles: they go dark, the fire here is drawn over them.
const SHIPS := {
	"venator": {"metres": 1137.0, "bow": 1, "glow": Color(0.55, 0.78, 1.0),
		"engines": [[-0.055, -0.078, 0.474, 0.021], [0.055, -0.078, 0.474, 0.021], [-0.1, -0.058, 0.419, 0.021], [0.1, -0.058, 0.419, 0.021],
			[-0.047, -0.033, 0.44, 0.008], [0.047, -0.033, 0.44, 0.008]]},
	"mixoo": {"metres": 139.0, "bow": 1, "glow": Color(0.62, 0.82, 1.0),
		"engines": [[-0.22, -0.015, 0.5, 0.075], [0.0, -0.015, 0.5, 0.075], [0.22, -0.015, 0.5, 0.075]]},
	"frigate": {"metres": 139.0, "bow": 1, "lamps": "mixoo", "glow": Color(0.62, 0.82, 1.0),
		"engines": [[-0.22, -0.015, 0.5, 0.075], [0.0, -0.015, 0.5, 0.075], [0.22, -0.015, 0.5, 0.075]]},
	"command": {"metres": 900.0, "bow": 1, "glow": Color(0.55, 0.78, 1.0), "engines": [[-0.194, 0.117, 0.45, 0.028], [0.194, 0.117, 0.45, 0.028], [-0.238, 0.234, 0.342, 0.022], [0.238, 0.234, 0.342, 0.022], [0.0, 0.254, 0.36, 0.022]]},
	"munificent": {"metres": 825.0, "bow": 1, "roll": 14.0, "plates": "Thrusters", "glow": Color(0.86, 0.7, 1.0), "wash": [0.0013, -0.012, 0.45, 0.028],
		"engines": [[-0.0203, -0.0173, 0.385, 0.0098], [0.0229, -0.0173, 0.385, 0.0098], [0.0013, 0.0156, 0.385, 0.0098],
			[-0.0334, -0.0452, 0.357, 0.0066], [0.0359, -0.0453, 0.357, 0.0066], [-0.0163, -0.0568, 0.313, 0.006], [0.0189, -0.0568, 0.313, 0.006]]},
	"providence": {"metres": 1088.0, "bow": 1, "glow": Color(0.86, 0.7, 1.0), "engines": [[0.0, 0.0, 0.49, 0.04]]},
	"recusant": {"metres": 1187.0, "bow": 1, "glow": Color(0.5, 0.86, 1.0), "engines": [[0.0, 0.065, 0.318, 0.022], [0.055, -0.03, 0.375, 0.022], [-0.055, -0.03, 0.375, 0.022]]},
	"subjugator": {"metres": 4845.0, "bow": 1, "glow": Color(0.86, 0.7, 1.0),
		"engines": [[0.0, -0.041, 0.482, 0.022], [-0.0355, -0.041, 0.482, 0.011], [0.0355, -0.041, 0.482, 0.011], [-0.066, -0.047, 0.49, 0.013], [0.066, -0.047, 0.49, 0.013],
			[-0.0195, -0.018, 0.482, 0.007], [0.0195, -0.018, 0.482, 0.007], [-0.0195, -0.065, 0.482, 0.007], [0.0195, -0.065, 0.482, 0.007]]},
	"lucrehulk": {"metres": 3170.0, "bow": 1, "glow": Color(0.5, 0.86, 1.0), "engines": [[-0.11, -0.006, 0.466, 0.026], [0.0, -0.006, 0.466, 0.026], [0.11, -0.006, 0.466, 0.026], [-0.157, -0.018, 0.433, 0.014], [0.157, -0.018, 0.433, 0.014]]},
	"pirate_frigate": {"metres": 150.0, "bow": 1, "glow": Color(1.0, 0.75, 0.5), "engines": [[-0.125, 0.088, 0.492, 0.03], [0.125, 0.088, 0.492, 0.03], [-0.125, -0.087, 0.492, 0.03], [0.125, -0.087, 0.492, 0.03]]},
	"corsair": {"metres": 150.0, "bow": 1, "glow": Color(1.0, 0.75, 0.5), "engines": [[-0.125, 0.088, 0.492, 0.03], [0.125, 0.088, 0.492, 0.03], [-0.125, -0.087, 0.492, 0.03], [0.125, -0.087, 0.492, 0.03]]},
	# The same hull in Republic service (the corvette of the opening).
	"corvette": {"metres": 150.0, "model": "corsair", "bow": 1, "glow": Color(0.62, 0.82, 1.0), "engines": [[-0.125, 0.088, 0.492, 0.03], [0.125, 0.088, 0.492, 0.03], [-0.125, -0.087, 0.492, 0.03], [0.125, -0.087, 0.492, 0.03]]},
	"hutt_cruiser": {"metres": 900.0, "bow": 1, "glow": Color(1.0, 0.75, 0.5),
		"engines": [[-0.0413, -0.055, 0.482, 0.021], [0.0413, -0.055, 0.482, 0.021], [0.0, -0.028, 0.482, 0.0098], [0.0, -0.079, 0.482, 0.0098], [-0.0866, -0.065, 0.457, 0.0128], [0.0866, -0.065, 0.457, 0.0128]]},
	"platform": {"metres": 420.0, "bow": 1, "engines": []},
	"battery": {"metres": 380.0, "bow": 1, "engines": []},
	"ioncannon": {"metres": 160.0, "bow": 1, "engines": []},
	"shieldgen": {"metres": 700.0, "bow": 1, "engines": []},
	# Fighters are drawn three times their size, or they would be specks.
	"arc170": {"metres": 44.0, "bow": 1, "glow": Color(0.62, 0.82, 1.0), "engines": [[-0.14, -0.007, 0.395, 0.045], [0.14, -0.007, 0.395, 0.045]]},
	"v19": {"metres": 28.0, "bow": 1, "glow": Color(0.62, 0.82, 1.0), "engines": [[-0.32, 0.35, 0.5, 0.05], [0.32, 0.35, 0.5, 0.05]]},
	"ywing": {"metres": 60.0, "bow": 1, "glow": Color(0.62, 0.82, 1.0), "engines": [[-0.2, 0.0, 0.25, 0.04], [0.2, 0.0, 0.25, 0.04]]},
	"vwing": {"metres": 26.0, "bow": 1, "glow": Color(0.62, 0.82, 1.0), "engines": [[-0.165, 0.0, 0.44, 0.045], [0.165, 0.0, 0.44, 0.045]]},
	"vulture": {"metres": 26.0, "bow": -1, "yaw": -90.0, "glow": Color(1.0, 0.45, 0.35), "engines": [[0.0, 0.0, 0.14, 0.05]]},
	"trifighter": {"metres": 22.0, "bow": 1, "glow": Color(1.0, 0.45, 0.35), "engines": [[0.0, 0.0, 0.44, 0.07]]},
	"hyena": {"metres": 40.0, "bow": -1, "glow": Color(1.0, 0.45, 0.35), "engines": [[0.0, 0.0, 0.4, 0.08]]},
	"gunboat": {"metres": 60.0, "bow": -1, "glow": Color(1.0, 0.75, 0.5), "engines": [[-0.073, 0.0, 0.48, 0.02], [0.0, 0.0, 0.48, 0.02], [0.073, 0.0, 0.48, 0.02]]},
	"gunship": {"metres": 110.0, "bow": 1, "glow": Color(1.0, 0.75, 0.5), "engines": [[0.0, 0.023, 0.428, 0.028]]},
	"dropship": {"metres": 70.0, "bow": 1, "glow": Color(0.62, 0.82, 1.0), "engines": [[-0.047, 0.071, 0.3, 0.035], [0.047, 0.071, 0.3, 0.035]]},
	"shuttle": {"metres": 40.0, "bow": 1, "glow": Color(0.62, 0.82, 1.0), "engines": [[-0.042, -0.022, 0.495, 0.03], [0.042, -0.022, 0.495, 0.03]]},
}

## Where a ship carries her running lights, in ship lengths from the middle of
## the hull (bow -Z, starboard +X): [x, y, z, kind]. A light with x > 0 gets a
## twin on the port side. The kinds:
##   strobe  white, a soft pulse every few seconds: bow, wing tips, stern
##   beacon  red, a slower pulse: the bridge towers, the deck and the keel
##   nav     steady: green to starboard, red to port
##   run     small and warm: a row down each edge of the hull that ripples
##           from the bow aft
const LAMPS := {
	"venator": [
		[0.158, -0.079, -0.02, "strobe"], [0.253, -0.05, 0.303, "strobe"], [0.128, -0.057, 0.405, "strobe"],
		[0.028, 0.124, 0.25, "beacon"], [0.0, -0.123, 0.2, "beacon"], [0.0, -0.098, -0.33, "beacon"],
		[0.0, -0.041, -0.37, "beacon"], [0.0, -0.027, -0.17, "beacon"],
		[0.247, -0.068, 0.28, "nav"],
		[0.063, -0.078, -0.43, "run"], [0.082, -0.079, -0.345, "run"], [0.103, -0.079, -0.255, "run"],
		[0.124, -0.08, -0.165, "run"], [0.145, -0.08, -0.075, "run"], [0.178, -0.05, 0.19, "run"], [0.212, -0.08, 0.25, "run"],
	],
	"mixoo": [
		[0.0, 0.106, -0.47, "strobe"], [0.326, -0.022, 0.47, "strobe"],
		[0.0, 0.124, 0.054, "beacon"], [0.0, -0.102, 0.16, "beacon"],
		[0.326, -0.022, 0.27, "nav"],
		[0.07, -0.03, -0.34, "run"], [0.102, -0.02, -0.2, "run"], [0.131, 0.026, -0.04, "run"],
	],
	"recusant": [
		[0.0, 0.082, 0.36, "strobe"], [0.067, -0.042, 0.415, "strobe"],
		[0.0, 0.1, -0.033, "beacon"], [0.0, -0.101, -0.2, "beacon"],
		[0.071, -0.05, -0.2, "nav"],
	],
}
## How each kind of light looks: [colour, size in ship lengths, brightness,
## how white its heart is, the smallest it gets on screen (size / distance)].
const LAMP_LOOKS := {
	"strobe": [Color(0.86, 0.93, 1.0), 0.04, 1.5, 0.7, 0.018],
	"beacon": [Color(1.0, 0.13, 0.08), 0.032, 1.5, 0.35, 0.016],
	"nav": [Color(0.2, 1.0, 0.42), 0.024, 1.0, 0.35, 0.012],
	"nav_port": [Color(1.0, 0.13, 0.08), 0.024, 1.0, 0.35, 0.012],
	"run": [Color(1.0, 0.8, 0.5), 0.022, 1.25, 0.6, 0.011],
}

const SKY_SHADER := "
shader_type sky;
// A painted panorama with sharp stars drawn over it.
uniform sampler2D pano : source_color, filter_linear, repeat_enable;
uniform float energy = 1.0;
uniform float stars = 1.0;
uniform float turn = 0.0;
uniform vec3 tint : source_color = vec3(1.0);
// Tips the painting over, so its best part (or its dullest) can sit anywhere.
uniform mat3 tilt = mat3(1.0);

// After 'Noise - value - 3D' (shadertoy.com/view/4sfGzS), Copyright (c) 2013
// Inigo Quilez, MIT licence: the text is in licence_texts.gd.
float hash(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.1, 0.2, 0.3));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

void sky() {
	vec3 d = normalize(EYEDIR);
	float c = cos(turn);
	float s = sin(turn);
	d = vec3(c * d.x + s * d.z, d.y, -s * d.x + c * d.z);
	vec3 e = tilt * d;
	vec2 uv = vec2(atan(e.x, -e.z) / TAU + 0.5, acos(clamp(e.y, -1.0, 1.0)) / PI);
	vec3 col = texture(pano, uv).rgb * energy * tint;
	for (int layer = 0; layer < 2; layer++) {
		float grid = layer == 0 ? 170.0 : 380.0;
		vec3 p = d * grid;
		vec3 cell = floor(p);
		float h = hash(cell + float(layer) * 31.0);
		if (h > 0.984) {
			vec3 mid = cell + 0.5 + (vec3(hash(cell + 1.3), hash(cell + 2.7), hash(cell + 4.1)) - 0.5) * 0.5;
			// A few bright ones, most of them faint.
			float mag = pow(hash(cell + 7.7), 5.0);
			float b = smoothstep(0.26, 0.0, length(p - mid)) * (0.12 + 0.88 * mag);
			vec3 hue = mix(vec3(1.0, 0.86, 0.72), vec3(0.72, 0.86, 1.0), hash(cell + 9.1));
			col += hue * b * stars * (layer == 0 ? 2.2 : 1.1);
		}
	}
	COLOR = col;
}
"

const GLOW_SHADER := "
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// A soft light that always faces the camera. An engine's is dimmer from the
// front of the ship (aft = 1), and it never quite sits still.
uniform vec4 col : source_color = vec4(0.6, 0.8, 1.0, 1.0);
uniform float power = 1.0;
uniform float seed = 0.0;
uniform float aft = 0.0;
uniform float core = 1.0;
// A light on a hull sits this far towards the camera (in its own sizes), so
// the plating it is mounted on doesn't cut it in half.
uniform float lift = 0.0;
// ... and never gets smaller on screen than this (size / distance), so a
// running light still shows from far off.
uniform float min_size = 0.0;
varying float facing;

void vertex() {
	vec3 centre = MODEL_MATRIX[3].xyz;
	vec3 back = normalize(MODEL_MATRIX[2].xyz);
	facing = dot(normalize(CAMERA_POSITION_WORLD - centre), back);
	float sx = length(MODEL_MATRIX[0].xyz);
	float sy = length(MODEL_MATRIX[1].xyz);
	float least = length(CAMERA_POSITION_WORLD - centre) * min_size;
	sx = max(sx, least);
	sy = max(sy, least);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * sx, INV_VIEW_MATRIX[1] * sy, INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX[3].xyz -= normalize(MODELVIEW_MATRIX[3].xyz) * lift * sx;
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float d = length(p);
	float halo = pow(max(0.0, 1.0 - d), 2.6);
	float hot = smoothstep(0.3, 0.0, d);
	float flick = 0.93 + 0.07 * sin(TIME * 23.0 + seed * 9.0) * sin(TIME * 7.3 + seed);
	float seen = mix(1.0, smoothstep(-0.35, 0.55, facing) * 0.92 + 0.08, aft);
	// A faint cross of light, like a lens.
	float streak = max(0.0, 1.0 - abs(p.y) * 14.0) * max(0.0, 1.0 - abs(p.x)) * 0.35;
	ALBEDO = (col.rgb * (halo * 0.55 + streak * 0.5) + mix(col.rgb, vec3(1.0), 0.7) * hot * core * 0.9) * power * flick * seen;
}
"

const DISC_SHADER := "
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Looking into an engine: a dark bell with vanes round it, the fire at the
// bottom of it, white hot in the middle. The fire lies deeper than the lip,
// so it slides behind the vanes as the camera moves.
uniform vec4 col : source_color = vec4(0.6, 0.8, 1.0, 1.0);
uniform float power = 1.0;
varying vec3 eye;
void vertex() {
	eye = (inverse(MODELVIEW_MATRIX) * vec4(0.0, 0.0, 0.0, 1.0)).xyz - VERTEX;
}
float ring(float r, float at, float w) {
	float px = fwidth(r);
	return smoothstep(at - w - px, at - w, r) * smoothstep(at + w + px, at + w, r);
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	vec3 e = normalize(eye * vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz)));
	vec2 slip = vec2(e.x, -e.y) / max(abs(e.z), 0.3);
	float r0 = length(p);
	vec2 q = p - slip * 0.22;            // the vanes, a little way in
	vec2 f = p - slip * 0.55;            // the fire, at the bottom
	float r = length(q);
	float a = atan(q.y, q.x);
	float fr = length(f);
	float swirl = 0.88 + 0.12 * sin(atan(f.y, f.x) * 7.0 + fr * 9.0 - TIME * 5.0) * sin(TIME * 13.0 + fr * 4.0);
	float fire = smoothstep(1.02, 0.12, fr) * swirl;
	float heart = smoothstep(0.62, 0.05, fr);
	vec3 burn = col.rgb * col.rgb * fire * 1.1 + mix(col.rgb, vec3(1.0), 0.8) * heart * 1.25;
	float va = abs(fract(a / 6.2831853 * 22.0) - 0.5) * 2.0;
	float px = fwidth(a) * 22.0 / 6.2831853 * 2.0;
	px = min(px, 1.0);
	float vane = smoothstep(0.66 - px, 0.66 + px, va) * smoothstep(0.42, 0.50, r) * step(r, 0.99);
	float hoop = max(max(ring(r, 0.46, 0.022), ring(r, 0.72, 0.016)), ring(r, 0.95, 0.05));
	float metal = clamp(max(vane, hoop), 0.0, 1.0);
	vec3 steel = vec3(0.012, 0.016, 0.024) + col.rgb * (0.05 + 0.32 * fire * fire);
	vec3 c = mix(burn, steel, metal * (1.0 - heart * 0.75));
	ALBEDO = mix(vec3(0.01, 0.013, 0.02), c, clamp(power, 0.0, 1.0)) * max(1.0, power * 0.9);
	ALPHA = smoothstep(1.0, 0.985, r0);
}
"

const PLUME_SHADER := "
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// The exhaust trailing behind a nozzle.
uniform vec4 col : source_color = vec4(0.6, 0.8, 1.0, 1.0);
uniform float power = 1.0;
uniform float seed = 0.0;
void fragment() {
	float along = UV.y;
	float edge = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.6);
	float ripple = 0.85 + 0.15 * sin(along * 40.0 - TIME * 34.0 + seed);
	ALBEDO = col.rgb * pow(1.0 - along, 2.4) * edge * ripple * power * 0.4;
}
"

const BOLT_SHADER := "
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// A turbolaser bolt: a bright bar that fades towards its tail.
uniform vec4 col : source_color = vec4(0.4, 0.7, 1.0, 1.0);
uniform float power = 1.0;
void fragment() {
	float side = 1.0 - abs(UV.x * 2.0 - 1.0);
	float ends = smoothstep(0.0, 0.08, UV.y) * smoothstep(1.0, 0.3, UV.y);     // (y = 0 is the head)
	ALBEDO = mix(col.rgb, vec3(1.0), pow(side, 4.0) * 0.8) * pow(side, 1.1) * ends * power * 2.4;
}
"

static var _shaders := {}
static var _quad: QuadMesh


static func shader(code: String) -> Shader:
	if not _shaders.has(code):
		var s := Shader.new()
		s.code = code
		_shaders[code] = s
	return _shaders[code]


static func shader_mat(code: String, params := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader(code)
	for k in params:
		m.set_shader_parameter(k, params[k])
	return m


static func quad() -> QuadMesh:
	if _quad == null:
		_quad = QuadMesh.new()
		_quad.size = Vector2(1, 1)
	return _quad


## Smooth 0 to 1 while t runs from a to b.
static func ramp(t: float, a: float, b: float) -> float:
	if is_equal_approx(a, b):
		return 1.0 if t >= b else 0.0
	return smoothstep(a, b, t)


## 0, up to 1 between a and b, back to 0 between c and d.
static func bump(t: float, a: float, b: float, c: float, d: float) -> float:
	return ramp(t, a, b) * (1.0 - ramp(t, c, d))


# ---------------------------------------------------------------- ships

static func info(kind: String) -> Dictionary:
	return SHIPS.get(kind, {"metres": 300.0, "bow": 1, "engines": [[0.0, 0.0, 0.48, 0.06]], "glow": Color(0.62, 0.82, 1.0)})


## A ship's length in the space shots' units.
static func length_of(kind: String) -> float:
	return float(info(kind).metres) / UNIT


## A ship with its bow along -Z, `length` units long (0 = its real size),
## with its engines lit. Without a model file it is a plain wedge.
static func ship(kind: String, length := 0.0, engines := true, lights := true) -> Node3D:
	var si := info(kind)
	if length <= 0.0:
		length = length_of(kind)
	var holder := Node3D.new()
	holder.name = "ship_" + kind
	holder.set_meta("length", length)
	holder.set_meta("kind", kind)
	var model := Models.load_model(HoloMap.SHIP_MODELS.get(String(si.get("model", kind)), []))
	var turn := Node3D.new()
	holder.add_child(turn)
	if model != null:
		var b := Models.bounds(model, Transform3D.IDENTITY)
		var k: float = length / maxf(b.size.x if absf(float(si.get("yaw", 0.0))) == 90.0 else b.size.z, 0.0001)
		model.scale = model.scale * k
		model.position = -b.get_center() * k
		turn.add_child(model)
		if si.has("plates"):
			ShipSkin.put_out(model, String(si.plates))
		if int(si.get("bow", 1)) > 0:
			turn.rotation.y = PI
		if si.has("yaw"):
			turn.rotation.y = deg_to_rad(float(si.yaw))   # (a file that faces sideways)
		turn.rotation.z = deg_to_rad(float(si.get("roll", 0.0)))
	else:
		var hull := MeshInstance3D.new()
		var pm := PrismMesh.new()
		pm.size = Vector3(length * 0.4, length, length * 0.12)
		hull.mesh = pm
		hull.rotation_degrees.x = -90
		hull.material_override = Models.mat(Color("6a6f78"), 0.2, 0.6)
		turn.add_child(hull)
	if engines:
		var glow: Color = si.get("glow", Color(0.62, 0.82, 1.0))
		var n := 0
		for e in si.get("engines", []):
			n += 1
			holder.add_child(engine(Vector3(float(e[0]), float(e[1]), float(e[2])) * length, float(e[3]) * length, glow, float(n) * 1.7), true)      # (named engine, engine2 ...: throttle() goes by it)
		if si.has("wash"):
			holder.add_child(engine(Vector3(float(si.wash[0]), float(si.wash[1]), float(si.wash[2])) * length, 0.0, glow, 0.9, float(si.wash[3]) * length), true)
	var lamp_kind := String(si.get("lamps", kind))
	if lights and model != null and LAMPS.has(lamp_kind):
		holder.add_child(Lamps.new(LAMPS[lamp_kind], length, float(si.metres)))
	return holder


## One engine: the white-hot mouth of the nozzle, the exhaust behind it and
## a big soft glow round it. `at` is the nozzle, +Z = aft. `fire`: the fire and
## the glow are as big as those of a nozzle with this radius (0 = with its own).
## No `radius`: the fire alone.
static func engine(at: Vector3, radius: float, col: Color, seed := 0.0, fire := 0.0) -> Node3D:
	var e := Node3D.new()
	e.name = "engine"
	e.position = at
	var heart := 0.15                    # (no nozzle for the white heart of the glow to sit in)
	if radius > 0.0:
		heart = 1.0
		var disc := MeshInstance3D.new()
		disc.mesh = quad()
		disc.scale = Vector3(radius * 2.0, radius * 2.0, 1.0)
		disc.material_override = shader_mat(DISC_SHADER, {"col": col})
		e.add_child(disc)
	radius = maxf(radius, fire)
	var plume := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = radius * 0.85
	cone.bottom_radius = radius * 0.25
	cone.height = radius * 6.0
	cone.cap_top = false
	cone.cap_bottom = false
	cone.radial_segments = 20
	cone.rings = 1
	plume.mesh = cone
	plume.rotation_degrees.x = -90
	plume.position.z = radius * 3.0
	plume.material_override = shader_mat(PLUME_SHADER, {"col": col, "seed": seed})
	e.add_child(plume)
	var halo := MeshInstance3D.new()
	halo.mesh = quad()
	halo.scale = Vector3(radius * 7.0, radius * 7.0, 1.0)
	halo.position.z = radius * 0.4
	halo.material_override = shader_mat(GLOW_SHADER, {"col": col, "seed": seed, "aft": 1.0, "power": 1.0, "core": heart})
	halo.extra_cull_margin = radius * 6.0
	e.add_child(halo)
	return e


## Turn a ship's engines up or down (1 = cruising).
static func throttle(ship_node: Node3D, power: float) -> void:
	for e in ship_node.get_children():
		if e.name.begins_with("engine"):
			for part in e.get_children():
				var m := (part as MeshInstance3D).material_override as ShaderMaterial
				if m:
					m.set_shader_parameter("power", power)


# ---------------------------------------------------------------- lights

## How bright a running light of this kind is at time t (0-1).
static func blink(kind: String, t: float) -> float:
	match kind:
		"strobe":
			# One soft pulse: up in a third of a second, down over a whole one.
			var f := fposmod(t, 3.6)
			return 0.05 + 0.95 * (smoothstep(0.0, 0.32, f) if f < 0.32 else 1.0 - smoothstep(0.32, 1.4, f))
		"beacon":
			var f := fposmod(t, 3.2)
			return 0.12 + 0.88 * (pow(sin(PI * f / 1.7), 1.5) if f < 1.7 else 0.0)
		"run":
			return 0.45 + 0.55 * exp(-fposmod(t, 5.0) * 1.5)
	return 0.82 + 0.06 * sin(t * 2.1)


## A ship's running lights (LAMPS): small lights on her hull that blink on
## the shot's clock. A shot drives every ship's lights itself (CineShot.frame);
## set on_at for a ship that has just dropped out of hyperspace and off_at
## for one that is dying.
class Lamps:
	extends Node3D
	var on_at := -100.0   ## they come up from here, bow first
	var off_at := INF     ## ... and flicker out from here
	var level := 1.0
	var items: Array = [] ## [light, kind, phase, how far aft (0-1), brightness]

	func _init(table: Array, length: float, metres: float) -> void:
		name = "lamps"
		# A small ship's lights are bigger for her size, or they'd be lost.
		var grow := pow(1137.0 / maxf(metres, 1.0), 0.25)
		var n := 0
		for row in table:
			var kind := String(row[3])
			for side in ([1.0, -1.0] if float(row[0]) > 0.0 else [1.0]):
				n += 1
				var look_kind := "nav_port" if kind == "nav" and side < 0.0 else kind
				var look: Array = CineKit.LAMP_LOOKS[look_kind]
				var size: float = float(look[1]) * length * grow
				var g := CineKit.glow(size, look[0], 0.0, float(look[3]))
				(g.material_override as ShaderMaterial).set_shader_parameter("lift", 0.3)
				(g.material_override as ShaderMaterial).set_shader_parameter("min_size", float(look[4]))
				g.extra_cull_margin = length
				g.position = Vector3(float(row[0]) * side, float(row[1]), float(row[2])) * length
				add_child(g)
				var aft := clampf(float(row[2]) + 0.5, 0.0, 1.0)
				var phase := 0.0
				match kind:
					"strobe": phase = -aft * 0.9
					"beacon": phase = 1.6 * float(n % 2) + aft * 1.2
					"run": phase = -aft * 2.6
				items.append([g, kind, phase, aft, float(look[2])])

	func frame(t: float) -> void:
		for it in items:
			var g: MeshInstance3D = it[0]
			# Switched on bow first, each one glowing up as it catches.
			var up := t - on_at - float(it[3]) * 1.5
			var p := 0.0
			if up > 0.0:
				p = CineKit.blink(String(it[1]), t + float(it[2])) * minf(1.0, up / 0.5) + 0.3 * exp(-up * 3.5)
				if t > off_at:
					# Power failing: they stutter and go out.
					var gone := (t - off_at) / 1.3 + float(it[3]) * 0.3
					var stutter := 1.0 if fposmod(sin(t * 47.0 + float(it[2]) * 9.0) * 43758.5, 1.0) > 0.45 else 0.15
					p *= clampf(1.0 - gone, 0.0, 1.0) * stutter
			g.visible = p > 0.004
			if g.visible:
				CineKit.set_power(g, p * level * float(it[4]))


## A soft light in space that faces the camera: a flash, a far explosion, a
## running light.
static func glow(size: float, col: Color, power := 1.0, core := 1.0) -> MeshInstance3D:
	var g := MeshInstance3D.new()
	g.mesh = quad()
	g.scale = Vector3(size, size, 1.0)
	g.material_override = shader_mat(GLOW_SHADER, {"col": col, "power": power, "core": core, "seed": randf() * 20.0})
	g.extra_cull_margin = size
	return g


static func set_power(g: MeshInstance3D, power: float) -> void:
	(g.material_override as ShaderMaterial).set_shader_parameter("power", power)


## The sky of a space shot on an environment: one of the game's painted
## panoramas (assets/sky) with sharp stars over it.
static func space_sky(env: Environment, sky_name := "galaxy", energy := 1.0, turn_deg := 0.0, stars := 1.0) -> void:
	var m := shader_mat(SKY_SHADER, {"energy": energy, "turn": deg_to_rad(turn_deg), "stars": stars})
	SpaceSkies.fit(m, sky_name)
	var tex := SpaceSkies.texture(sky_name)
	if tex:
		m.set_shader_parameter("pano", tex)
	else:
		m.set_shader_parameter("energy", 0.0)
	var sky := Sky.new()
	sky.sky_material = m
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	sky.process_mode = Sky.PROCESS_MODE_REALTIME
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED


static func _sphere(radius: float, segs: int) -> SphereMesh:
	var sm := SphereMesh.new()
	sm.radius = radius
	sm.height = radius * 2.0
	sm.radial_segments = segs
	sm.rings = segs / 2
	return sm


# ---------------------------------------------------------------- fire

static var _bolt_mesh: ArrayMesh


## Two crossed strips one unit long (along -Z from the origin) and one wide.
static func bolt_mesh() -> ArrayMesh:
	if _bolt_mesh == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for axis in [Vector3.RIGHT, Vector3.UP]:
			var a: Vector3 = axis * 0.5
			var pts := [[-a, Vector2(0, 0)], [a, Vector2(1, 0)], [a + Vector3(0, 0, -1), Vector2(1, 1)], [-a + Vector3(0, 0, -1), Vector2(0, 1)]]
			for i in [0, 1, 2, 0, 2, 3]:
				st.set_uv(pts[i][1])
				st.add_vertex(pts[i][0])
		_bolt_mesh = st.commit()
	return _bolt_mesh


## Turbolaser fire for a shot: add() the shots, then call frame(t).
class Bolts:
	extends Node3D
	var items: Array = []
	var gone := Vector3.ZERO     ## how far what they are aimed at has moved: every `to` goes along, no `from` does

	## A bolt from one point to another, leaving at `at` seconds, flying at
	## `speed`; `every` > 0 repeats it. It ends in a flash `hit` across
	## (0 = a miss that flies on). It is 14 times as long as it is wide.
	func add(from: Vector3, to: Vector3, at: float, speed: float, col: Color, width: float, every := 0.0, hit := 0.0) -> void:
		var m := MeshInstance3D.new()
		m.mesh = CineKit.bolt_mesh()
		m.material_override = CineKit.shader_mat(CineKit.BOLT_SHADER, {"col": col})
		m.visible = false
		add_child(m)
		var flash: MeshInstance3D = null
		if hit > 0.0:
			flash = CineKit.glow(hit, col.lerp(Color(1.0, 0.8, 0.5), 0.5), 0.0)
			flash.position = to
			add_child(flash)
		items.append({"node": m, "from": from, "to": to, "at": at, "life": from.distance_to(to) / speed, "every": every,
			"width": width, "len": width * 14.0, "flash": flash})

	func frame(t: float) -> void:
		for b in items:
			var local: float = t - float(b.at)
			if float(b.every) > 0.0 and local > 0.0:
				local = fmod(local, float(b.every))
			var node: MeshInstance3D = b.node
			var life: float = b.life
			node.visible = local >= 0.0 and local <= life
			if node.visible:
				var from: Vector3 = b.from
				var to: Vector3 = b.to + gone
				var head := from.lerp(to, local / life)
				var dir := (to - from).normalized()
				var up := Vector3.UP if absf(dir.y) < 0.95 else Vector3.RIGHT
				# -Z of the mesh trails behind the head.
				node.transform = Transform3D(Basis.looking_at(-dir, up).scaled_local(Vector3(float(b.width), float(b.width), float(b.len))), head)
			if b.flash != null:
				(b.flash as MeshInstance3D).position = b.to + gone
				CineKit.set_power(b.flash, CineKit.bump(local, life - 0.03, life, life + 0.05, life + 0.45) * 2.2)


## A fireball for a shot: add() the blasts, then call frame(t).
class Blasts:
	extends Node3D
	var items: Array = []
	var fire: CineFire        ## the fire and smoke of them all

	func add(at_pos: Vector3, at: float, size: float, col := Color(1.0, 0.62, 0.25)) -> void:
		if fire == null:
			fire = CineFire.new()
			add_child(fire)
		fire.burst(at_pos, size * 0.62, at, 2.2)
		# The flash of it: gone before you have seen what it was.
		var g := CineKit.glow(size, col, 0.0, 0.7)
		g.position = at_pos
		add_child(g)
		items.append({"node": g, "at": at, "size": size, "long": 0.45})

	func frame(t: float) -> void:
		if fire != null:
			fire.frame(t)
		for b in items:
			var local: float = t - float(b.at)
			var g: MeshInstance3D = b.node
			g.visible = local >= 0.0 and local < float(b.long)
			if g.visible:
				var s: float = float(b.size) * (0.4 + 0.6 * sqrt(local / float(b.long)))
				g.scale = Vector3(s, s, 1.0)
				CineKit.set_power(g, CineKit.bump(local, 0.0, 0.05, 0.08, float(b.long)) * 1.7)
