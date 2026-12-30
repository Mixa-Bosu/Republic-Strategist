extends "res://scripts/live/places/memory_street.gd"
## The second memory (story/chip/memory_shields.txt): the top of a wide stair
## late in the day, low sun in your face, the Guard's shields locked edge to
## edge, and more people below than you have ever seen in one place. The hall
## behind you and the square are this place's own. Pieces: memory_street.gd.
##
##   [do uneasy 0.6]      how angry they are, 0 to 1
##   [do push]            they come up against the shields once
##   [do throw]           something burning comes out of the crowd     [wait_cue throw]
##   [do cover]           your shield goes up over you and the next man
##   [do lower]           and comes down again
##   [do white 1 1.5]     the edges burn white, that much, in so many seconds
##
## You stand in the line ([view seat line only]), looking down -z. Whoever is
## put on r1..r4 or l1..l4 takes hold of the shield in front of him by himself.

const TREAD := 0.46                    # a step: how deep, how high
const RISE := 0.17
const STEPS := 14
const LOW := -RISE * STEPS             # the square
const EDGE := -1.35                    # where the first one goes down
const PITCH := 0.98                    # from one shield to the next
const FLIES := 1.45                    # seconds the bottle is in the air

## A riot shield's pane: clear, scuffed, the light catching on it.
const PANEL := "
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
uniform float hot = 0.0;             // fire running down it
uniform float seed = 0.0;
uniform float now = 0.0;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233)) + seed) * 43758.5453); }
float n2(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	vec2 p = UV;
	float scr = 0.0;
	for (int i = 0; i < 7; i++) {
		float k = float(i);
		vec2 a = vec2(h(vec2(k, 1.0)), h(vec2(k, 2.0)));
		float an = h(vec2(k, 3.0)) * 3.14;
		vec2 q = p - a;
		float along = dot(q, vec2(cos(an), sin(an)));
		float off = abs(dot(q, vec2(-sin(an), cos(an))) + 0.02 * sin(along * 9.0 + k));
		scr += smoothstep(0.0035, 0.0, off) * step(abs(along), 0.04 + 0.16 * h(vec2(k, 4.0)));
	}
	float dirt = smoothstep(0.45, 0.95, n2(p * vec2(5.0, 7.0)) * 0.6 + n2(p * 23.0) * 0.4 + (p.y - 0.5) * 0.35);
	float sheen = smoothstep(0.10, 0.0, abs(fract(p.x * 0.55 + p.y * 0.35 + 0.12 * seed) - 0.5) - 0.02);
	vec2 e = min(p, 1.0 - p);
	float edge = smoothstep(0.05, 0.0, min(e.x * 0.6, e.y));
	float f = pow(1.0 - abs(dot(normalize(NORMAL), VIEW)), 3.0);
	ALBEDO = mix(vec3(0.72, 0.80, 0.86), vec3(0.50, 0.44, 0.38), dirt);
	ALPHA = clamp(0.055 + 0.17 * dirt + 0.30 * scr + 0.09 * sheen + 0.28 * edge + 0.3 * f, 0.0, 0.8);
	float run = n2(vec2(p.x * 9.0, p.y * 3.5 + now * 2.4)) * n2(vec2(p.x * 21.0, p.y * 8.0 + now * 4.1)) * 2.4;
	float burn = hot * smoothstep(0.25, 0.9, run + hot * 0.35 - abs(p.x - 0.5) * 0.6);
	EMISSION = vec3(1.0, 0.34, 0.06) * burn * 1.7 + vec3(1.0, 0.72, 0.30) * pow(burn, 4.0) * 1.0;
	ALPHA = max(ALPHA, burn * 0.9);
	ROUGHNESS = mix(0.12, 0.6, dirt);
	SPECULAR = 0.7;
}
"

## A sky with a low sun in it, brown with smoke.
const HAZE := "
shader_type sky;
uniform vec3 up = vec3(0.32, 0.36, 0.45);
uniform vec3 low = vec3(0.98, 0.70, 0.42);
uniform vec3 sun = vec3(0.0, 0.2, -1.0);
void sky() {
	vec3 d = EYEDIR;
	float k = pow(1.0 - clamp(d.y, 0.0, 1.0), 3.2);
	float s = max(dot(d, normalize(sun)), 0.0);
	COLOR = mix(up, low, k) + vec3(1.0, 0.72, 0.4) * (pow(s, 6.0) * 0.28 + pow(s, 90.0) * 0.38) + vec3(1.0, 0.74, 0.40) * smoothstep(0.9984, 0.9990, s) * 0.55;
}
"

var _shields: Array = []          # {node, home, x, push, v, pane}
var _mine := 4                    # which of them is yours
var _cover := 0.0
var _want_cover := 0.0
var _push := 0.0
var _bottle: Node3D
var _fly := -1.0
var _trail: CPUParticles3D
var _burst: CPUParticles3D
var _blaze: OmniLight3D
var _hot := 0.0
var _next_bit := 2.0
var _bits: Array = []             # what else they throw: [node, from, to, t, seconds]
var _to := Vector3.ZERO
var _held := {}                   # who has which shield: a man of the stage -> one of _shields


func build(_args: Array) -> void:
	rng.seed = 12
	var sky := Sky.new()
	sky.sky_material = CineKit.shader_mat(HAZE, {"sun": Vector3(-0.34, 0.30, -1.0)})
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.ambient_light_color = Color("b79f98")
	env.ambient_light_energy = 0.75
	env.tonemap_exposure = 1.1
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_light_color = Color("d8a678")
	env.fog_density = 0.0085
	env.fog_sky_affect = 0.25
	env.glow_enabled = true
	env.glow_intensity = 0.4       # (more, and the sun ate the towers round it)
	env.glow_bloom = 0.06
	rim = 0.6
	rim_col = Color("ffd2a0")
	sound = "crowd_riot"
	sound_db = -3.0
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("ffc58a")
	sun.light_energy = 2.3
	sun.shadow_enabled = true
	sun.shadow_blur = 1.4
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 34.0
	sun.basis = Basis.looking_at(Vector3(0.34, -0.42, 1.0).normalized())
	add_child(sun)
	_stair()
	_hall()
	_city()
	_them()
	_line()
	_yourself()
	_veil(Color(1.07, 1.0, 0.92), 1.0, 0.55)
	_where()


# ---------------------------------------------------------------- stone

func _stair() -> void:
	var stone := worn(Color("a89c90"), 3.2, 0.75, 0.75, 0.0, 0.0)
	var nose := worn(Color("c2b6a8"), 1.6, 0.6, 0.7, 0.0, 0.0)
	var h := Heap.new()
	for i in 6:
		h.box(Vector3(8.0, 0.5, 7.0), Vector3(-20.0 + i * 8.0, -0.25, EDGE + 3.5), stone)
	for i in STEPS:
		var y := -RISE * (i + 1)
		h.box(Vector3(48, RISE, TREAD + 0.04), Vector3(0, y - RISE * 0.5, EDGE - TREAD * (i + 0.5)), stone)
		h.box(Vector3(48, 0.035, 0.05), Vector3(0, y + 0.004, EDGE - TREAD * (i + 1) + 0.02), nose)
	h.box(Vector3(48, 0.035, 0.07), Vector3(0, 0.004, EDGE), nose)
	# two long cheeks that go down with it, a bowl of fire on each
	for s: float in [-1.0, 1.0]:
		h.box(Vector3(1.9, 1.0, 9.4), Vector3(s * 11.2, -0.35, EDGE - 3.3), stone)
		h.box(Vector3(2.1, 0.16, 9.6), Vector3(s * 11.2, 0.2, EDGE - 3.3), nose)
		h.box(Vector3(1.9, 2.4, 1.9), Vector3(s * 11.2, -1.3, EDGE - 7.4), stone)
	h.lay(self, true)
	# the square: big flags, laid in a fan
	var sq := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(260, 260)
	sq.mesh = pm
	sq.position = Vector3(0, LOW, -130)
	sq.material_override = CineKit.shader_mat("
shader_type spatial;
uniform sampler2D tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 wp;
void vertex() { wp = VERTEX; }
void fragment() {
	vec2 p = wp.xz * 0.42;
	vec2 g = fract(p + vec2(0.5 * mod(floor(p.y), 2.0), 0.0));
	vec2 e = min(g, 1.0 - g);
	float w = fwidth(p.x) + 0.012;
	float gap = smoothstep(w * 1.6, w * 0.4, min(e.x, e.y));
	float a = dot(texture(tex, wp.xz * 0.13).rgb, vec3(0.333));
	ALBEDO = vec3(0.42, 0.37, 0.33) * (0.55 + a) * (1.0 - 0.45 * gap);
	ROUGHNESS = 0.8;
}", {"tex": load(GRIME)})
	add_child(sq)
	for s: float in [-1.0, 1.0]:
		var at := Vector3(s * 11.2, 0.28, EDGE - 7.2)
		lathe([[0.0, 0.0], [0.34, 0.0], [0.24, 0.16], [0.3, 0.3], [0.72, 0.62], [0.78, 0.66], [0.7, 0.66], [0.3, 0.5]], worn(Color("4a3f38"), 0.9, 0.7, 0.5, 0.5, 0.0), at, 0, 360, 28)
		fire(at + Vector3(0, 0.66, 0), 1.5, 9.0, 3.0)


## The hall behind you: tall blades of stone, set on edge like the pages of an
## open book, with bronze doors between them. You see it when you look round.
func _hall() -> void:
	var stone := worn(Color("b8a998"), 4.0, 0.7, 0.75, 0.0, 0.25)
	var deep := worn(Color("5b4a42"), 3.0, 0.7, 0.7, 0.1, 0.2)
	var bronze := worn(Color("7a5230"), 1.6, 0.8, 0.42, 0.6, 0.2)
	var h := Heap.new()
	h.box(Vector3(48, 22, 1.0), Vector3(0, 11, 7.4), deep)
	for i in range(-6, 7):
		if i == 0:
			continue
		var x := i * 3.3
		h.box(Vector3(0.55, 22, 3.0), Vector3(x, 11, 5.9), stone, Vector3(0, -i * 5.0, 0))
	h.box(Vector3(5.4, 7.0, 0.3), Vector3(0, 3.5, 6.8), bronze)
	for i in 5:
		h.box(Vector3(0.09, 6.8, 0.12), Vector3(-2.2 + i * 1.1, 3.5, 6.6), deep)
	h.lay(self, true)
	# two of the blades stand out on the stair, long plain cloths hung from them
	var b := Heap.new()
	var cloth := worn(Color("7c1f22"), 1.4, 0.5, 0.95, 0.0, 0.0)
	for s: float in [-1.0, 1.0]:
		b.box(Vector3(1.0, 17, 4.6), Vector3(s * 8.3, 6.0, -3.2), stone, Vector3(0, s * 9.0, 0))
		b.box(Vector3(1.3, 0.5, 5.0), Vector3(s * 8.3, 0.1, -3.2), deep, Vector3(0, s * 9.0, 0))
		b.box(Vector3(0.05, 8.5, 1.9), Vector3(s * 7.7, 8.2, -3.3), cloth, Vector3(0, s * 9.0, 0))
	b.lay(self, true)


func _city() -> void:
	var rows := []
	for i in 46:
		var a := lerpf(-1.35, 1.35, (i + rng.randf()) / 46.0)
		var d := rng.randf_range(72, 175)
		if absf(a + 0.32) < 0.13 and d < 140.0:
			continue                       # (a gap for the sun)
		rows.append([sin(a) * d, -cos(a) * d - 6.0, rng.randf_range(12, 24), rng.randf_range(26, 60) + maxf(0.0, d - 80.0) * rng.randf_range(0.1, 0.75), [0, 3, 1, 2][rng.randi() % 4]])
	_towers(rows, Color("8f7a6a"), 0.10, 1.2)
	_lanes([[0.0, 46.0, -96.0, 0.06, 1.0], [0.0, 58.0, -120.0, -0.05, -1.0], [-30.0, 70.0, -110.0, 0.5, 1.0]], 22, 300.0, Vector3(1.6, 0.35, 0.6))
	# The square's own side of it: the same towers close by, shoulder to shoulder
	# on a podium with an arcade, so the square has an end and it's still that city.
	_towers([[-46.0, -20.0, 15.0, 33.0, 0], [-45.0, -35.5, 17.0, 52.0, 3], [-43.0, -52.0, 15.0, 38.0, 0], [-33.0, -70.0, 17.0, 47.0, 2],
			[36.0, -71.0, 18.0, 40.0, 3], [15.5, -76.0, 15.0, 27.0, 0], [-15.0, -78.0, 13.0, 21.0, 3]], Color("56463b"), 0.2, 1.2)
	# (the side the low sun falls on: a darker stone, or it burns out)
	_towers([[46.0, -19.0, 15.0, 46.0, 3], [47.0, -35.0, 17.0, 36.0, 0], [45.0, -51.5, 16.0, 56.0, 0]], Color("352a23"), 0.2, 1.2)
	var h := Heap.new()
	for e in [[-37.0, -12.0, -37.0, -62.0, 8.6], [-31.0, -62.0, -7.5, -66.0, 7.4], [7.5, -66.0, 31.0, -62.0, 7.8], [37.0, -62.0, 37.0, -12.0, 9.0]]:
		_podium(h, Vector2(e[0], e[1]), Vector2(e[2], e[3]), e[4])
	h.lay(self)


## A window with somebody's light on behind it: small panes, brighter at the
## ceiling, a blind half down in some.
const BAYS := "
shader_type spatial;
render_mode unshaded, shadows_disabled;
varying vec3 at;
float dice(float p) { return fract(sin(p * 91.3458) * 47453.5453); }
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float u = (at.x + at.z) / 0.62;
	float v = at.y / 0.55;
	float soft = clamp(max(fwidth(u), fwidth(v)) * 1.5, 0.02, 0.5);
	float bars = smoothstep(0.0, soft, min(min(fract(u), 1.0 - fract(u)), min(fract(v), 1.0 - fract(v))) - 0.045);
	float own = dice(floor(u) + 3.0);
	float blind = own > 0.62 ? smoothstep(0.35, 0.40, fract(at.y * 0.43 + own)) : 0.0;
	vec3 room = mix(vec3(0.62, 0.30, 0.10), vec3(1.05, 0.62, 0.27), 0.45 + 0.55 * sin(at.y * 1.7 + own * 5.0) * 0.5 + 0.2 * own);
	ALBEDO = room * mix(1.0, 0.42, blind) * mix(0.10, 0.85, bars);
}
"

## The foot of those towers, from a to b along the square: fins that lean out
## under a heavy cornice, tall doorways between them with a lit pane over each,
## awnings, and the Republic's long red cloths. All of it is over the heads of
## the crowd: that hides the lowest three metres.
func _podium(h: Heap, a: Vector2, b: Vector2, high: float) -> void:
	var wall := worn(Color("5f4f43"), 5.0, 0.7, 0.8, 0.0, 0.2)
	var trim := worn(Color("7d6a59"), 3.0, 0.6, 0.75, 0.0, 0.0)
	var glass := Models.mat(Color("1d1717"), 0.2, 0.25)
	var lit := CineKit.shader_mat(BAYS, {})
	var cloth := worn(Color("6f171b"), 1.4, 0.5, 0.95, 0.0, 0.0)
	var long := a.distance_to(b)
	var way := Vector3((b - a).x, 0, (b - a).y).normalized()
	var out := way.cross(Vector3.UP) * -1.0
	if out.dot(Vector3(0, 0, -30) - Vector3(a.x + b.x, 0, a.y + b.y) * 0.5) < 0.0:
		out = -out
	var from := Vector3(a.x, LOW, a.y)
	var turn := rad_to_deg(atan2(out.x, out.z))
	# (x along it, y up, z out into the square)
	var put := func(size: Vector3, x: float, y: float, z: float, mat: Material, lean := 0.0):
		var side := Vector3.UP.cross(out)
		h.box(size, from + way * long * 0.5 + side * (x - long * 0.5) + Vector3(0, y, 0) + out * z, mat, Vector3(lean, turn, 0))
	put.call(Vector3(long, high, 12.0), long * 0.5, high * 0.5, -6.0, wall)
	# the cornice: three courses, each further out than the one under it
	for k in 3:
		put.call(Vector3(long + 0.6, 0.45 - k * 0.07, 1.0 + k * 0.55), long * 0.5, high - 0.75 + k * 0.42, 0.1 + k * 0.1, trim if k != 1 else wall)
	put.call(Vector3(long, 0.10, 0.12), long * 0.5, high - 1.12, 0.42, RoomDressing._emit(Color("ffbe6c"), 0.75))
	var n := int(long / 4.4)
	var bay := long / n
	for i in n + 1:
		put.call(Vector3(0.75, high - 0.6, 1.1), i * bay, (high - 0.6) * 0.5, 0.45, trim, -4.0)
		put.call(Vector3(0.22, high + 1.7, 0.5), i * bay, (high + 1.7) * 0.5, 1.05, wall, -4.0)
	for i in n:
		var x := (i + 0.5) * bay
		put.call(Vector3(bay - 1.0, high - 2.6, 0.12), x, (high - 2.6) * 0.5, 0.03, glass)
		put.call(Vector3(bay - 1.0, 0.30, 0.5), x, high - 2.45, 0.2, trim)
		put.call(Vector3(bay - 1.0, 0.22, 0.4), x, high - 4.15, 0.18, trim)
		if rng.randf() < 0.6:
			put.call(Vector3(bay - 1.3, 1.1, 0.06), x, high - 3.3, 0.12, lit)
		for k in 2:
			put.call(Vector3(0.12, high - 2.6, 0.2), x + (k - 0.5) * (bay - 1.0) / 3.0, (high - 2.6) * 0.5, 0.1, trim)
		if i % 3 == 1:
			put.call(Vector3(1.7, high - 3.2, 0.06), x + bay * 0.5, high * 0.5 + 0.9, 1.55, cloth)
			put.call(Vector3(2.0, 0.12, 0.12), x + bay * 0.5, high - 0.7, 1.55, trim)
		elif rng.randf() < 0.5:
			put.call(Vector3(bay - 0.9, 0.1, 1.9), x, high - 4.6, 1.0, cloth, 16.0)


# ---------------------------------------------------------------- them

func _them() -> void:
	var kinds := VetFolk.WHO.map(func(w): return w.id).filter(func(w): return w not in ["per", "old", "neighbour", "worker3", "hooded", "youth"])
	var paint := {"rim_col": Color("ffbf80"), "rim": 0.45, "dark": 1.25, "dust": 0.2, "dust_col": Color(0.42, 0.36, 0.30)}
	var what := ["", "", "", "board", "", "", ""]
	var a := []
	var spots := []
	var tries := 0
	while a.size() < 74 and tries < 3000:
		tries += 1
		var z := EDGE - TREAD * 4.2 - pow(rng.randf(), 1.2) * 7.5
		var x := rng.randf_range(-7.4, 7.4)
		if spots.any(func(p): return (p as Vector2).distance_to(Vector2(x, z)) < 0.64) or absf(x) < 1.0 and z > EDGE - TREAD * 6.0:
			continue
		spots.append(Vector2(x, z))
		a.append([Vector3(x, _floor(Vector2(x, z)), z), rng.randf_range(-22.0, 22.0), what[rng.randi() % what.size()], rng.randf_range(0.1, 0.6)])
	crowd(a, kinds, paint)
	var b := []
	for i in 330:
		var z := EDGE - TREAD * STEPS - 3.0 - pow(rng.randf(), 0.85) * 34.0
		var x := rng.randf_range(-1.0, 1.0) * (10.0 + absf(z) * 0.42)
		b.append([Vector3(x, LOW, z), rng.randf_range(-24.0, 24.0), what[rng.randi() % what.size()], rng.randf_range(0.0, 0.7)])
	crowd(b, kinds.slice(0, 8), paint, 0.12)
	# three with minds of their own, in front
	someone("shouts", Vector3(-0.42, _floor(Vector2(0, -3.7)), -3.7), 6.0, "worker3", 1, 0.25)
	someone("hood", Vector3(1.5, _floor(Vector2(0, -3.9)), -3.9), -14.0, "hooded", 1, 0.25)
	someone("thrower", Vector3(2.6, _floor(Vector2(0, -7.2)), -7.2), -20.0, "youth", 0, 0.25)
	# their fires, and the smoke that goes with them
	for e in [[-6.5, -17.0, 1.7], [7.5, -21.0, 1.9], [1.5, -33.0, 2.4], [-17.0, -29.0, 2.2]]:
		var at := Vector3(e[0], LOW, e[1])
		fire(at + Vector3(0, 0.3, 0), e[2], 12.0, 5.0)
		smoke(at + Vector3(0.6, 3.4, 0), 4.6 * float(e[2]) * 0.6, Color(0.20, 0.15, 0.13, 0.42), 9, Vector3(0.55, 1.05, 0.1), Vector3(0.8, 0.8, 0.8), 6.0)
	smoke(Vector3(0, 1.2, -13.0), 7.0, Color(0.95, 0.72, 0.5, 0.10), 9, Vector3(0.3, 0.05, 0), Vector3(9, 1.6, 4), 12.0)


# ---------------------------------------------------------------- the line

func _line() -> void:
	for i in 9:
		var x := (i - 4) * PITCH
		_shields.append(_shield(Vector3(x, 0, -0.62 + 0.012 * (i - 4) * (i - 4)), -(i - 4) * 1.6, i == 4))
	# what burns: a bottle with a rag in it, its trail, and what it does
	_bottle = Node3D.new()
	add_child(_bottle)
	lathe([[0.0, 0.0], [0.045, 0.0], [0.048, 0.15], [0.018, 0.2], [0.018, 0.27], [0.0, 0.27]], worn(Color("3d2a18"), 0.4, 0.3, 0.2, 0.2, 0.0), Vector3(0, -0.1, 0), 0, 360, 12, _bottle)
	var lamp := ShipKit.lamp(_bottle, Vector3(0, 0.2, 0), Color("ff9040"), 3.0, 6.0, false)
	lamp.light_specular = 0.2
	_trail = _flames(26, 0.55, 0.26, 0.5)
	_trail.local_coords = false
	_trail.reparent(_bottle, false)
	_trail.position = Vector3(0, 0.2, 0)
	_bottle.visible = false
	_burst = _flames(70, 0.9, 0.62, 3.4)
	_burst.one_shot = true
	_burst.explosiveness = 0.92
	_burst.spread = 85.0
	_burst.gravity = Vector3(0, -4.0, 0)
	_blaze = ShipKit.lamp(self, Vector3(0.3, 2.0, -0.9), Color("ff8a3a"), 0.0, 7.0, false)


## You, in red, as far as you can see yourself: from the neck down.
func _yourself() -> void:
	var r := LiveStage.dressed("guardsman", Cast.look_of("guardsman"))
	r.position = Vector3(0, 0, 0.16)
	r.rotation_degrees.y = 180.0
	add_child(r)
	for n in r.find_children("*helmet*", "MeshInstance3D", true, false):
		(n as MeshInstance3D).visible = false
	men["yourself"] = r


## Whoever stands at a shield has it by the grip, with his other arm behind it.
func _take_hold() -> void:
	var stage := get_viewport().get_parent() as LiveStage if is_inside_tree() else null
	if stage == null:
		return
	for id in stage.men:
		var m: LiveMan = stage.men[id]
		if m.body == null or _held.has(m) or m == stage.me or not m.rig.visible or m.doing != LiveMan.STAND:
			continue
		for s in _shields:
			if absf(float(s.x) - m.rig.position.x) < 0.3 and m.rig.position.z < 0.35 and m.rig.position.z > -0.3:
				_held[m] = s
				m.body.after = _hold.bind(m)


func _hold(_delta: float, m: LiveMan) -> void:
	if not _held.has(m) or not is_instance_valid(m.rig) or m.man == null:
		return
	var n: Transform3D = (_held[m].node as Node3D).global_transform
	var out := -n.basis.z
	# (yours, when it goes up: one hand comes down to its lower edge and pushes)
	var u := smoothstep(0.0, 1.0, _cover) if _held[m].mine else 0.0
	var grip := Vector3(0.16, 1.12, 0.20).lerp(Vector3(0.30, 0.20, 0.06), u)
	m.man.lay_hand("r", n * grip, (out + n.basis.y * lerpf(0.15, 0.9, u)).normalized(), (-n.basis.y).lerp(out, u).normalized(), Vector3(-0.75, -0.6, -0.2), 0.95)
	m.man.lay_hand("l", n * Vector3(-0.22, 1.06, 0.17), (n.basis.y + n.basis.x * 0.45).normalized(), out, Vector3(0.8, -0.55, -0.1), 0.25)


func _flames(n: int, life: float, size: float, speed: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.8, 1.0) * size
	p.mesh = q
	var mat := BattleFx.paint("fire", Color(1.0, 0.62, 0.28), true)
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	p.material_override = mat
	p.amount = n
	p.lifetime = life
	p.lifetime_randomness = 0.4
	p.direction = Vector3.UP
	p.spread = 30.0
	p.gravity = Vector3(0, 1.0, 0)
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed
	p.angle_max = 360.0
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.7))
	grow.add_point(Vector2(1, 0.15))
	p.scale_amount_curve = grow
	var fade := Gradient.new()
	fade.set_color(0, Color(1.0, 0.85, 0.55, 0.95))
	fade.set_color(1, Color(0.6, 0.1, 0.02, 0.0))
	p.color_ramp = fade
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.emitting = false
	add_child(p)
	return p


## One shield: a bowed pane in a dark frame, a grip and a rest for the arm, a
## band of red along the top. Chest to shin, and as wide as a man's reach.
func _shield(at: Vector3, yaw: float, yours: bool) -> Dictionary:
	var up := Node3D.new()
	up.position = at
	up.rotation_degrees.y = yaw
	add_child(up)
	var frame := worn(Color("20242b"), 0.7, 0.6, 0.45, 0.5, 0.0)
	var red := worn(Color("8c1c1a"), 0.6, 0.7, 0.55, 0.2, 0.0)
	var w := 0.95
	var lo := 0.16
	var hi := 1.30
	var bow := 0.10
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var n := 10
	for i in n:
		var a := float(i) / n
		var b := float(i + 1) / n
		var za := bow * (pow(a * 2.0 - 1.0, 2.0))
		var zb := bow * (pow(b * 2.0 - 1.0, 2.0))
		for e in [[a, lo, za], [b, lo, zb], [b, hi, zb], [a, lo, za], [b, hi, zb], [a, hi, za]]:
			st.set_uv(Vector2(e[0], 1.0 - (float(e[1]) - lo) / (hi - lo)))
			st.add_vertex(Vector3((float(e[0]) - 0.5) * w, e[1], e[2]))
	st.generate_normals()
	var pane := MeshInstance3D.new()
	pane.mesh = st.commit()
	var m := CineKit.shader_mat(PANEL, {"seed": rng.randf() * 40.0})
	_clocks.append(m)
	pane.material_override = m
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	up.add_child(pane)
	var h := Heap.new()
	for i in 8:
		var a := (float(i) + 0.5) / 8.0
		var z := bow * pow(a * 2.0 - 1.0, 2.0)
		var turn := rad_to_deg(-atan2(bow * 4.0 * (a * 2.0 - 1.0), w))
		h.box(Vector3(w / 8.0 + 0.012, 0.05, 0.045), Vector3((a - 0.5) * w, hi, z), frame, Vector3(0, turn, 0))
		h.box(Vector3(w / 8.0 + 0.012, 0.05, 0.045), Vector3((a - 0.5) * w, lo, z), frame, Vector3(0, turn, 0))
		h.box(Vector3(w / 8.0 + 0.006, 0.05, 0.012), Vector3((a - 0.5) * w, hi - 0.075, z - 0.008), red, Vector3(0, turn, 0))
	for s: float in [-1.0, 1.0]:
		h.box(Vector3(0.045, hi - lo + 0.05, 0.05), Vector3(s * w * 0.5, (hi + lo) * 0.5, bow), frame)
	h.box(Vector3(w, 0.03, 0.03), Vector3(0, 1.0, bow + 0.02), frame)
	h.box(Vector3(0.11, 0.2, 0.05), Vector3(-0.2, 1.05, bow + 0.03), frame)
	h.box(Vector3(0.13, 0.035, 0.035), Vector3(0.16, 1.12, bow + 0.10), frame)
	for s: float in [-1.0, 1.0]:
		h.box(Vector3(0.03, 0.03, 0.1), Vector3(0.16 + s * 0.06, 1.12, bow + 0.06), frame)
	h.lay(up)
	return {"node": up, "home": up.transform, "x": at.x, "push": 0.0, "v": 0.0, "pane": m, "mine": yours, "phase": rng.randf() * TAU}


func _where() -> void:
	start = "you_stand"
	# your eyes, in the line, looking down at them a little
	marks["line"] = Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, 0.20), Vector3(0, 1.62, 0.02))
	mark("you_stand", Vector3(0, 0, 0.0), 180.0)
	for i in range(1, 5):
		mark("r%d" % i, Vector3(i * PITCH, 0, -0.17 + 0.012 * i * i), 180.0 + i * 1.6)      # to your right, and to your left
		mark("l%d" % i, Vector3(-i * PITCH, 0, -0.17 + 0.012 * i * i), 180.0 - i * 1.6)
	mark("behind", Vector3(-3.4, 0, 1.9), 180.0)              # where a sergeant walks up and down
	mark("behind2", Vector3(3.6, 0, 1.8), 180.0)
	mark("over_there", Vector3(-7.5, LOW, -9.0), 0.0)         # the wrong way
	mark("shield", Vector3(-0.2, LOW * 0.0 - RISE, EDGE - 0.25), 0.0)      # somebody comes up to them
	mark("up2", Vector3(1.35, -RISE, EDGE - 0.3), 0.0)
	mark("back", Vector3(-0.5, _floor(Vector2(0, -4.6)), -4.6), 0.0)
	mark("thrown", Vector3(2.6, 0.6, -7.2), 0.0)
	camera("side", Vector3(4.6, 2.6, 2.9), Vector3(-0.6, 0.8, -2.6), 54.0)
	camera("front", Vector3(1.4, 0.5, -4.2), Vector3(-0.3, 1.1, 0.0), 58.0)
	solid(Vector3(0, 1, -1.0), Vector3(20, 2, 0.5))
	solid(Vector3(0, 1, 5.6), Vector3(48, 2, 3.0))
	floor_at = _floor


func _floor(p: Vector2) -> float:
	return maxf(LOW, -RISE * ceilf(clampf((EDGE - p.y) / TREAD, 0.0, 99.0)))


# ---------------------------------------------------------------- what it does

func cue(what: String, args := []) -> bool:
	match what:
		"push":
			_shove(0, 1.0)
		"throw":
			_fly = 0.0
			_to = Vector3(-0.32, 1.92, -0.52)
			_bottle.visible = true
			_trail.emitting = true
		"cover":
			_want_cover = 1.0
		"lower":
			_want_cover = 0.0
		_:
			return super(what, args)
	return true


## A shove against the line: it runs along it from where they push.
func _shove(from: float, power: float) -> void:
	_push = 1.0
	for s in _shields:
		s.v = float(s.v) + power * rng.randf_range(0.8, 1.3) * exp(-absf(float(s.x) - from) * 0.35)
	var stage := get_viewport().get_parent() as LiveStage
	if stage != null and power > 0.5:
		stage.shake(3.0 * power * exp(-absf(from) * 0.4), 0.3)
	Sfx.play("shield_hit_%d" % (1 + rng.randi() % 3), -15.0, 0.2)


func tick(delta: float) -> void:
	super(delta)
	_take_hold()
	_cover = move_toward(_cover, _want_cover, delta / (0.34 if _want_cover > _cover else 0.9))
	_hot = move_toward(_hot, 0.0, delta / 2.6)
	_blaze.light_energy = 7.0 * _hot * (0.85 + 0.15 * sin(t * 31.0))
	_blaze.visible = _hot > 0.0
	# they lean on it all the time, and now and then all at once
	_next_bit -= delta
	if _next_bit <= 0.0:
		_next_bit = rng.randf_range(1.3, 3.2) / (0.6 + temper)
		if rng.randf() < 0.45:
			_shove(rng.randf_range(-3.0, 3.0), 0.45 + 0.4 * temper)
		else:
			_toss()
	var u := smoothstep(0.0, 1.0, _cover)
	if men.has("yourself"):
		(men["yourself"] as Node3D).position = Vector3(0, -0.09 * u, lerpf(0.16, 0.06, u))       # (a step into it, and down)
	for s in _shields:
		s.v = float(s.v) + (-float(s.push) * 130.0 - float(s.v) * 13.0) * minf(delta, 0.04)
		s.push = float(s.push) + float(s.v) * minf(delta, 0.04)
		var n: Node3D = s.node
		var home: Transform3D = s.home
		var sway := 0.010 * sin(t * 1.7 + float(s.phase)) + 0.006 * sin(t * 3.1 + float(s.phase) * 2.0)
		var at := home.translated(Vector3(0, 0, float(s.push) * 0.22 + sway))
		at.basis = at.basis * Basis(Vector3.RIGHT, -0.05 + float(s.push) * 0.35)
		if s.mine and u > 0.0:
			# up and over: it lies slanting above the two of you, towards the man on your left
			var over := Transform3D(Basis(Vector3.UP, 0.18) * Basis(Vector3.BACK, 0.08) * Basis(Vector3.RIGHT, 0.80), Vector3(-0.35, 1.27, -0.73))
			at = Transform3D(Basis(at.basis.get_rotation_quaternion().slerp(over.basis.get_rotation_quaternion(), u)), at.origin.lerp(over.origin, u) + Vector3(0, 0.10 * sin(u * PI), 0))
			at.origin += Vector3(0, -0.10 * float(s.push), 0)
		n.transform = at
		(s.pane as ShaderMaterial).set_shader_parameter("hot", _hot if s.mine else _hot * 0.35 * exp(-absf(float(s.x) + 0.35)))
	_throw(delta)


func _throw(delta: float) -> void:
	if _fly >= 0.0:
		_fly += delta
		var k := _fly / FLIES
		var a: Vector3 = Vector3(2.6, _floor(Vector2(2.6, -7.2)) + 2.0, -7.2)
		_bottle.position = a.lerp(_to, k) + Vector3(0, 4.0 * 1.9 * k * (1.0 - k), 0)
		_bottle.rotation = Vector3(_fly * 9.0, 0.4, _fly * 3.0)
		if k >= 1.0:
			_fly = -1.0
			_bottle.visible = false
			_trail.emitting = false
			_burst.position = _to
			_burst.restart()
			_hot = 1.0
			for s in _shields:
				if s.mine:
					s.v = float(s.v) + 1.6
			done.emit("throw")
	for b in _bits.duplicate():
		b[3] = float(b[3]) + delta
		var k := float(b[3]) / float(b[4])
		var n: Node3D = b[0]
		if k < 1.0:
			n.position = (b[1] as Vector3).lerp(b[2], k) + Vector3(0, 4.0 * 1.5 * k * (1.0 - k), 0)
			n.rotation += Vector3(6, 3, 5) * delta
		elif k < 1.0 + 0.7:
			# (off the shield and down the steps)
			var j := (k - 1.0) / 0.7
			n.position = (b[2] as Vector3) + Vector3(0.3 * j, -1.4 * j * j, -0.9 * j)
			if float(b[5]) > 0.0:
				b[5] = 0.0
				_shove((b[2] as Vector3).x, 0.35)
		else:
			_bits.erase(b)
			n.queue_free()


## A stone, a bottle, half a shoe.
func _toss() -> void:
	var from := Vector3(rng.randf_range(-6, 6), 0.4, rng.randf_range(-9.0, -5.5))
	var to := Vector3(float((_shields[rng.randi() % _shields.size()] as Dictionary).x), rng.randf_range(0.7, 1.4), -0.75)
	if absf(to.x) < 0.6 and _cover > 0.0:
		return
	var n := box(Vector3(rng.randf_range(0.05, 0.12), rng.randf_range(0.05, 0.1), rng.randf_range(0.05, 0.16)), from, worn(Color("5a4c40"), 0.4, 0.5, 0.7, 0.0, 0.0))
	_bits.append([n, from, to, 0.0, rng.randf_range(0.8, 1.15), 1.0])
