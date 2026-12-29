class_name ColdOffice
extends RefCounted
## General Renn's office ([place cold_store office]): one room under the roof,
## at the top of the stairs. A window as wide as the wall, over the front; a
## black desk with nothing on it that isn't square to its edge; drawers, all
## shut; a clock. His cup steams, his chair still turns, and the door to the
## roof is just closing. In is +z, towards the window.
##
##   [do chair]        it begins to slow down now (it turns from the start)
##   [do shuts]        the roof door runs shut ([wait_cue shuts])
##   [do push ID]      he puts his hand and shoulder to it ([do hands ID]: enough)
##   [do feels ID]     he holds his hand over the cup
##   [do speaker on|off]
##   [do engines]      somebody starts a ship right over your heads: first you hear it, then
##                     the light on the desk swings, the cup rattles, his papers go
##                     ([wait_cue engines]: it's at its loudest)

const HALF := 4.2                 # half as wide as the room is
const LONG := 7.2                 # from the stairs to the window
const HIGH := 3.2
const RISE := 0.17                # the stairs
const TREAD := 0.30
const STEPS := 9
const WELL := 1.2                 # half as wide as those are
const WIN := Vector4(-3.95, 1.55, 0.62, 2.86)       # the window: x from and to, y from and to
const ROOF := Vector3(2.85, 0, LONG)                # the door to the roof
const ROOF_W := 1.30
const ROOF_H := 2.20
const DESK := Vector3(-1.15, 0, 4.25)
const TOP := 0.76                 # its top
const DESK_SIZE := Vector2(2.1, 0.86)
const CHAIR := Vector3(-1.05, 0, 5.45)
const YARD := -17.0               # the ground out there
const FIRE := Color(1.0, 0.56, 0.22)               # his engines (SeparatistShuttle.FIRE, a little paler)

var p                             # the place (cold_store.gd)
var steel := ColdRooms.Steel.new()
var _glow: ShaderMaterial
var _lamps: Array = []
var _dust: Array = []
var _dip := 0.0
var _bits: CPUParticles3D
# the chair
var _chair: Node3D
var _turns := 3.6                 # rad/s
var _brakes := false
var _since := 0.0                 # rad since it last creaked
# the door to the roof
var _leaf: Node3D
var _leaf_box: Array
var _shut := -1.0
var _slit: ShaderMaterial         # what comes in under it
var _behind: SpotLight3D
var _lock: ShaderMaterial
# the desk
var _hang: Node3D                 # the lamp over it
var _swing := Vector2.ZERO
var _swing_v := Vector2.ZERO
var _over: SpotLight3D
var _cup: Node3D
var _cup_at := Vector3.ZERO
var _steam: VetHaze
var _pen: Node3D
var _pen_at := Vector3.ZERO
var _sheets: Array = []           # his papers, each a small thing of its own
var _clock: Node3D
var _second: Node3D
var _speaker := {}
var _voice: Node3D
# out there
var _sky: ShaderMaterial
var _mist: VetHaze
var _bursts: Array = []           # [node, its paint, seconds or -1, how big]
var _muzzles: Array = []
var _shot := 0
var _glare: SpotLight3D           # what comes in at the window
var _flash := 0.0
var _pane: ShaderMaterial
# the ship over your heads
var _roars := -1.0
var _told := false
var _rattle := 0.0


func _init(place: LiveSet) -> void:
	p = place


func build() -> void:
	for s: float in [-1.0, 1.0]:
		steel.line(Vector3(s * (HALF - 0.12), HIGH - 0.10, 0.2), Vector3(s * (HALF - 0.12), HIGH - 0.10, LONG - 0.2), 0.9, 0.03)
	steel.line(Vector3(DESK.x - 0.62, 2.10, DESK.z), Vector3(DESK.x + 0.62, 2.10, DESK.z), 1.5, 0.035)
	steel.line(Vector3(ROOF.x - 0.5, ROOF_H + 0.14, LONG - 0.12), Vector3(ROOF.x + 0.5, ROOF_H + 0.14, LONG - 0.12), 0.8, 0.02)
	_glow = ColdRooms.pane(ColdRooms.COLD, 1.25)
	p.env.fog_density = 0.010
	_room()
	_stairs()
	_window()
	_front()
	_roof_door()
	_desk()
	_make_chair()
	_drawers()
	_wall_things()
	_lights()
	_where()


# ================================================================ the room

func _room() -> void:
	var here := Node3D.new()
	p.add_child(here)
	var wall := steel.mat("wall")
	var trim := steel.mat("trim")
	var dark := steel.mat("dark")
	# (under the walls all round, and as far as the first step)
	for i in 2:
		ColdRooms.quiet(VetKit.box(here, Vector3(HALF + 0.1, 0.1, LONG + TREAD + 0.1), Vector3((i - 0.5) * (HALF + 0.1), -0.05, (LONG - TREAD + 0.1) * 0.5), steel.mat("floor")))
	VetKit.box(here, Vector3(HALF * 2.0, 0.12, LONG), Vector3(0, HIGH + 0.06, LONG * 0.5), dark)
	for s: float in [-1.0, 1.0]:
		VetKit.box(here, Vector3(0.2, HIGH, LONG), Vector3(s * (HALF + 0.1), HIGH * 0.5, LONG * 0.5), wall)
		VetKit.box(here, Vector3(HALF - WELL + 0.2, HIGH, 0.24), Vector3(s * (HALF + WELL + 0.2) * 0.5, HIGH * 0.5, -0.118), wall)
		VetKit.box(here, Vector3(0.14, 2.5, 0.34), Vector3(s * (WELL + 0.03), 1.25, -0.12), trim)
		VetKit.box(here, Vector3(0.05, 0.12, LONG), Vector3(s * (HALF - 0.02), 0.06, LONG * 0.5), trim)
		VetKit.box(here, Vector3(0.16, 0.06, LONG), Vector3(s * (HALF - 0.12), HIGH - 0.03, LONG * 0.5), trim)
		ColdRooms.quiet(VetKit.box(here, Vector3(0.035, 0.02, LONG - 0.4), Vector3(s * (HALF - 0.12), HIGH - 0.07, LONG * 0.5), _glow))
		p.wall_between(Vector2(s * (HALF + 0.1), 0), Vector2(s * (HALF + 0.1), LONG), 0.2)
		p.wall_between(Vector2(s * WELL, -0.12), Vector2(s * HALF, -0.12), 0.24)
	VetKit.box(here, Vector3(WELL * 2.0, HIGH - 2.5, 0.24), Vector3(0, (HIGH + 2.5) * 0.5, -0.12), wall)
	VetKit.box(here, Vector3(WELL * 2.0 + 0.2, 0.12, 0.34), Vector3(0, 2.5, -0.12), trim)
	# the beams the roof rests on
	for z: float in [1.35, 3.25, 5.15]:
		VetKit.box(here, Vector3(HALF * 2.0 - 0.4, 0.16, 0.22), Vector3(0, HIGH - 0.08, z), trim)
	# a mat under his desk, square to it, with a pale edge
	VetKit.box(here, Vector3(3.5, 0.010, 2.9), Vector3(DESK.x, 0.005, DESK.z + 0.68), VetKit.worn(Color("8fa0b4"), 0.8, 0.1, 0.9, 0.0, 0.0))
	VetKit.box(here, Vector3(3.44, 0.012, 2.84), Vector3(DESK.x, 0.0065, DESK.z + 0.68), VetKit.worn(Color("121824"), 0.8, 0.15, 0.95, 0.0, 0.0))
	VetKit.weld(here)


func _stairs() -> void:
	var here := Node3D.new()
	p.add_child(here)
	var wall := steel.mat("wall")
	var trim := steel.mat("trim")
	var low := -RISE * STEPS
	for i in STEPS:
		var y := -RISE * i
		var z := -TREAD * i
		if i > 0:
			VetKit.box(here, Vector3(WELL * 2.0, 0.05, TREAD + 0.02), Vector3(0, y - 0.025, z - TREAD * 0.5), steel.mat("floor"))
			ColdRooms.quiet(VetKit.box(here, Vector3(WELL * 2.0 - 0.3, 0.012, 0.012), Vector3(0, y - 0.030, z - TREAD - 0.006), _glow))
		VetKit.box(here, Vector3(WELL * 2.0, RISE, 0.03), Vector3(0, y - RISE * 0.5, z - TREAD + 0.015), steel.mat("dark"))
	VetKit.box(here, Vector3(WELL * 2.0, 0.1, 3.0), Vector3(0, low - 0.05, -TREAD * (STEPS - 1) - 1.8), steel.mat("floor"))
	for s: float in [-1.0, 1.0]:
		VetKit.box(here, Vector3(0.2, 5.2, 5.6), Vector3(s * (WELL + 0.1), 0.6, -2.95), wall)
		VetKit.rod(here, Vector3(s * (WELL - 0.09), 0.92, -0.35), Vector3(s * (WELL - 0.09), low + 0.95, -TREAD * STEPS - 0.1), 0.022, trim)
		p.wall_between(Vector2(s * (WELL + 0.1), -0.2), Vector2(s * (WELL + 0.1), -5.6), 0.2)
	VetKit.box(here, Vector3(WELL * 2.0, 0.1, 5.8), Vector3(0, 1.85, -2.9), steel.mat("dark"), Vector3(-14, 0, 0))
	VetKit.box(here, Vector3(WELL * 2.0, 5.0, 0.2), Vector3(0, 0.5, -5.6), wall)
	VetKit.weld(here)
	VetKit.words(p, "OFFICE", Vector3(-WELL + 0.012, 1.05, -1.55), 90, 0.0022, Color("6d86a6"), 72, 1.0)
	p.solid(Vector3(0, 0, -5.5), Vector3(3, 1, 0.3))
	p.floor_at = func(q: Vector2) -> float:
		if q.y > 0.0:
			return 0.0
		return -RISE * minf(floorf(-q.y / TREAD), STEPS)


func _window() -> void:
	var here := Node3D.new()
	p.add_child(here)
	var wall := steel.mat("wall")
	var trim := steel.mat("trim")
	var a := WIN.x
	var b := WIN.y
	var z := LONG + 0.12
	# the wall round it
	VetKit.box(here, Vector3(HALF * 2.0 - (HALF - ROOF.x + ROOF_W * 0.5), WIN.z, 0.24), Vector3((-HALF + ROOF.x - ROOF_W * 0.5) * 0.5, WIN.z * 0.5, z), wall)
	VetKit.box(here, Vector3(HALF * 2.0, HIGH - WIN.w, 0.24), Vector3(0, (HIGH + WIN.w) * 0.5, z), wall)
	VetKit.box(here, Vector3(HALF + a, WIN.w - WIN.z, 0.24), Vector3((a - HALF) * 0.5, (WIN.z + WIN.w) * 0.5, z), wall)
	VetKit.box(here, Vector3(ROOF.x - ROOF_W * 0.5 - b, WIN.w - WIN.z, 0.24), Vector3((b + ROOF.x - ROOF_W * 0.5) * 0.5, (WIN.z + WIN.w) * 0.5, z), wall)
	VetKit.box(here, Vector3(HALF - ROOF.x - ROOF_W * 0.5, HIGH, 0.24), Vector3((HALF + ROOF.x + ROOF_W * 0.5) * 0.5, HIGH * 0.5, z), wall)
	VetKit.box(here, Vector3(ROOF_W, WIN.w - ROOF_H, 0.24), Vector3(ROOF.x, (WIN.w + ROOF_H) * 0.5, z), wall)
	# its frame, four panes, a sill
	for y: float in [WIN.z, WIN.w]:
		VetKit.box(here, Vector3(b - a + 0.16, 0.08, 0.30), Vector3((a + b) * 0.5, y, z - 0.02), trim)
	for i in 5:
		VetKit.box(here, Vector3(0.07, WIN.w - WIN.z, 0.26 if i in [0, 4] else 0.16), Vector3(lerpf(a, b, i / 4.0), (WIN.z + WIN.w) * 0.5, z - 0.01), trim)
	VetKit.box(here, Vector3(b - a + 0.2, 0.035, 0.36), Vector3((a + b) * 0.5, WIN.z + 0.05, z - 0.17), steel.mat("desk"))
	VetKit.weld(here)
	_pane = CineKit.shader_mat(GLASS, {})
	var q := QuadMesh.new()
	q.size = Vector2(b - a, WIN.w - WIN.z)
	var m := MeshInstance3D.new()
	m.mesh = q
	m.material_override = _pane
	m.position = Vector3((a + b) * 0.5, (WIN.z + WIN.w) * 0.5, z)
	m.rotation_degrees.y = 180
	p.add_child(ColdRooms.quiet(m))
	p.wall_between(Vector2(-HALF, LONG + 0.05), Vector2(HALF, LONG + 0.05), 0.24)

const GLASS := "
shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, shadows_disabled;
// The pane: the lamp over the desk, the two lines of the ceiling, very faint.
uniform float lamp = 1.0;
uniform vec3 fire = vec3(0.0);
varying vec3 wp;
float l(vec3 a, vec3 b, vec3 o, vec3 r, float w) {
	vec3 u = b - a; vec3 q = o - a;
	float k = dot(r, u); float c = dot(u, u);
	float s = clamp((dot(u, q) - k * dot(r, q)) / max(c - k * k, 0.0001), 0.0, 1.0);
	vec3 on = a + u * s; float t = max(dot(on - o, r), 0.0);
	float d = length(o + r * t - on);
	return exp(-d * d / (w * w));
}
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 v = normalize(wp - CAMERA_POSITION_WORLD);
	vec3 r = vec3(v.x, v.y, -v.z);
	float s = l(vec3(-1.77, 2.10, 4.25), vec3(-0.53, 2.10, 4.25), wp, r, 0.05) + 0.6 * l(vec3(-4.08, 3.1, 0.2), vec3(-4.08, 3.1, 7.0), wp, r, 0.05) + 0.6 * l(vec3(4.08, 3.1, 0.2), vec3(4.08, 3.1, 7.0), wp, r, 0.05);
	float streak = 0.5 + 0.5 * sin(wp.x * 7.0 + wp.y * 3.0) * sin(wp.x * 17.0);
	ALBEDO = vec3(0.81, 0.89, 1.0) * (s * 0.20 * lamp + 0.004) + fire * (0.03 + 0.05 * streak) * smoothstep(0.6, 2.9, wp.y);
}
"


# ================================================================ the front, from up here

const BURST := "
shader_type spatial;
render_mode blend_premul_alpha, unshaded, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// A shell that goes off in the mud: a flash, a fan of earth, smoke that stays a while.
uniform float age = 9.0;
uniform float seed = 0.0;
float h(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 45758.5); }
float n(vec2 p) { vec2 i = floor(p); vec2 f = smoothstep(0.0, 1.0, fract(p)); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void vertex() {
	mat4 m = mat4(vec4(normalize(cross(vec3(0, 1, 0), INV_VIEW_MATRIX[2].xyz)), 0), vec4(0, 1, 0, 0), vec4(normalize(vec3(INV_VIEW_MATRIX[2].x, 0, INV_VIEW_MATRIX[2].z)), 0), MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = VIEW_MATRIX * m;
}
void fragment() {
	vec2 q = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y);
	float a = age;
	float up = 1.0 - exp(-a * 5.0);
	float fall = max(0.0, a - 0.5) * 0.10;
	float wide = 0.10 + 0.34 * up + a * 0.05;
	float tall = 0.80 * up;
	float f = n(vec2(q.x * 5.0 / wide * 0.3 + seed, q.y * 3.0 - a * 0.9)) * 0.6 + n(vec2(q.x * 13.0, q.y * 9.0 - a * 1.6) + seed) * 0.4;
	float fan = 1.0 - smoothstep(0.35, 1.0, abs(q.x) / (wide * (0.35 + q.y * 1.1) + 0.02));
	float body = fan * (1.0 - smoothstep(tall * 0.55, tall, q.y + fall + (f - 0.5) * 0.4)) * smoothstep(0.0, 0.03, q.y);
	float smoke = clamp(body * (0.45 + f), 0.0, 1.0) * smoothstep(4.6, 1.2, a) * step(a, 5.0);
	float hot = exp(-a * 6.5);
	float glow = exp(-dot(q * vec2(1.0, 1.25), q * vec2(1.0, 1.25)) * (5.0 + a * 6.0)) * exp(-a * 7.0) * smoothstep(1.0, 0.7, length(q));
	vec3 fire = mix(vec3(1.0, 0.36, 0.10), vec3(1.0, 0.90, 0.66), clamp(hot * 1.5 - q.y, 0.0, 1.0));
	vec3 earth = vec3(0.050, 0.044, 0.074) + fire * (hot * 1.1 + exp(-a * 1.8) * 0.16 * (1.0 - q.y));
	ALBEDO = earth * smoke + fire * glow * 1.7;
	ALPHA = smoke * 0.86;
}
"


func _front() -> void:
	# the ground a long way below, black and wet, mist lying on it
	var ground := VetKit.ground(p, "brown_mud_03", Color("2c2838"), 320.0, 9.0, 0.9, 0.5)
	ground.position = Vector3(0, YARD, 165)
	var dome := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 370.0            # (inside what the camera draws, 400 m: past that it has a hole where you look)
	ball.height = 740.0
	ball.radial_segments = 24
	ball.rings = 12
	dome.mesh = ball
	_sky = CineKit.shader_mat(ColdHall.SKY, {})
	dome.material_override = _sky
	p.add_child(ColdRooms.quiet(dome))
	var out := Node3D.new()
	p.add_child(out)
	var black := VetKit.worn(Color("14131c"), 3.0, 0.8, 0.8, 0.0, 0.0)
	var r := RandomNumberGenerator.new()
	r.seed = 38
	# rock against the sky
	for i in 34:
		var a := deg_to_rad(r.randf_range(-62, 62))
		var d := r.randf_range(190, 300)
		var tall := r.randf_range(14, 52)
		var n := VetKit.lathe(out, [[tall * 0.34, 0.0], [tall * 0.26, tall * 0.2], [tall * 0.13, tall * 0.5], [tall * 0.07, tall * 0.78], [0.0, tall]], black, Vector3(sin(a) * d, YARD - 1.0, cos(a) * d), 6)
		n.rotation_degrees = Vector3(r.randf_range(-7, 7), r.randf_range(0, 360), r.randf_range(-7, 7))
	# the wall at the front with its gate, seen from behind and above
	var wall := steel.mat("dark")
	for s: float in [-1.0, 1.0]:
		VetKit.box(out, Vector3(70, 7.5, 2.2), Vector3(s * 41, YARD + 3.75, 46), wall)
		VetKit.box(out, Vector3(3.6, 11.0, 4.0), Vector3(s * 6.4, YARD + 5.5, 46), wall)
		ColdRooms.quiet(VetKit.box(out, Vector3(66, 0.10, 0.10), Vector3(s * 42, YARD + 7.3, 44.8), _glow))
		ColdRooms.quiet(VetKit.box(out, Vector3(3.0, 0.14, 0.10), Vector3(s * 6.4, YARD + 10.7, 43.9), _glow))
	VetKit.box(out, Vector3(9.4, 7.0, 1.2), Vector3(0, YARD + 3.5, 46), steel.mat("wall"))
	# the 38th on its bank: warm lamps, barrels
	for i in 7:
		var at := Vector3(-54 + i * 17 + r.randf_range(-3, 3), YARD + 2.6, 150 + r.randf_range(-6, 6))
		VetKit.box(out, Vector3(3.6, 1.7, 6.2), at + Vector3(0, 1.0, 0), black)
		VetKit.box(out, Vector3(2.4, 1.0, 2.8), at + Vector3(0, 2.3, 0.3), black)
		VetKit.rod(out, at + Vector3(0, 2.5, -1.0), at + Vector3(0, 3.6, -5.6), 0.16, black)
		ColdRooms.quiet(VetKit.box(out, Vector3(0.5, 0.35, 0.1), at + Vector3(1.4, 1.3, -3.2), _warm()))
		var m := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(15, 15)
		m.mesh = q
		var paint := BattleFx.paint("glow", Color(1.0, 0.72, 0.42, 0.0), true)
		m.material_override = paint
		m.position = at + Vector3(0, 3.7, -6.4)
		p.add_child(ColdRooms.quiet(m))
		_muzzles.append([m, paint, -1.0])
	VetKit.weld(out)
	_mist = VetHaze.make(p, AABB(Vector3(-90, YARD - 1.0, 50), Vector3(180, 9, 120)), 130, 30.0, Color("574f82"), 0.10)
	_mist.flow = Vector3(1.2, 0, 0.2)
	for i in 4:
		var m := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(1, 1)
		q.center_offset = Vector3(0, 0.5, 0)
		m.mesh = q
		var paint := CineKit.shader_mat(BURST, {"seed": i * 3.7})
		paint.render_priority = 2
		m.material_override = paint
		m.custom_aabb = AABB(Vector3(-20, -2, -20), Vector3(40, 40, 40))
		m.visible = false
		p.add_child(ColdRooms.quiet(m))
		_bursts.append([m, paint, -1.0, 1.0])


var _warm_mat: ShaderMaterial

func _warm() -> ShaderMaterial:
	if _warm_mat == null:
		_warm_mat = ColdRooms.pane(Color("ffb877"), 1.4)
	return _warm_mat


# ================================================================ the door to the roof

const SLIT := "
shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, shadows_disabled, cull_disabled;
uniform vec3 col = vec3(1.0, 0.56, 0.22);
uniform float power = 0.0;
void fragment() {
	float x = abs(UV.x - 0.5) * 2.0;
	float f = pow(1.0 - UV.y, 2.6) * (1.0 - smoothstep(0.55 + 0.4 * UV.y, 1.0, x));
	ALBEDO = col * f * power;
}
"

func _roof_door() -> void:
	var here := Node3D.new()
	p.add_child(here)
	var trim := steel.mat("trim")
	var dark := steel.mat("dark")
	var z := LONG + 0.12
	for s: float in [-1.0, 1.0]:
		VetKit.box(here, Vector3(0.12, ROOF_H + 0.06, 0.36), Vector3(ROOF.x + s * (ROOF_W * 0.5 + 0.03), ROOF_H * 0.5, z - 0.03), trim)
	VetKit.box(here, Vector3(ROOF_W + 0.36, 0.16, 0.38), Vector3(ROOF.x, ROOF_H + 0.05, z - 0.03), trim)
	ColdRooms.quiet(VetKit.box(here, Vector3(ROOF_W - 0.3, 0.02, 0.03), Vector3(ROOF.x, ROOF_H + 0.14, z - 0.235), _glow))
	# behind it: a small lobby, and the stairs that go up out of it
	VetKit.box(here, Vector3(2.0, 0.1, 3.0), Vector3(ROOF.x, -0.05, z + 1.6), steel.mat("floor"))
	VetKit.box(here, Vector3(2.0, 0.1, 3.0), Vector3(ROOF.x, 2.6, z + 1.6), dark)
	for s: float in [-1.0, 1.0]:
		VetKit.box(here, Vector3(0.1, 2.6, 3.0), Vector3(ROOF.x + s * 0.95, 1.3, z + 1.6), steel.mat("wall"))
	for i in 7:
		VetKit.box(here, Vector3(1.8, 0.2, 0.32), Vector3(ROOF.x, 0.10 + i * 0.2, z + 0.9 + i * 0.3), steel.mat("wall"))
	VetKit.weld(here)
	_leaf = Node3D.new()
	p.add_child(_leaf)
	VetKit.box(_leaf, Vector3(ROOF_W + 0.06, ROOF_H, 0.09), Vector3(0, ROOF_H * 0.5, 0), steel.mat("door"))
	for y: float in [0.34, 1.06, 1.78]:
		VetKit.box(_leaf, Vector3(ROOF_W - 0.20, 0.05, 0.02), Vector3(0, y, -0.052), trim)
	VetKit.box(_leaf, Vector3(0.05, ROOF_H, 0.11), Vector3(-ROOF_W * 0.5 - 0.005, ROOF_H * 0.5, 0), trim)
	VetKit.weld(_leaf)
	_lock = ColdRooms.pane(ColdRooms.COLD, 1.4)
	ColdRooms.quiet(VetKit.box(_leaf, Vector3(0.16, 0.035, 0.01), Vector3(-0.40, 1.30, -0.052), _lock))
	VetKit.words(_leaf, "ROOF", Vector3(0.12, 1.42, -0.050), 180, 0.0034, Color("9db4d2"), 96, 1.0)
	_leaf.position = Vector3(ROOF.x + 0.92, 0, z + 0.02)
	_slit = CineKit.shader_mat(SLIT, {})
	var q := QuadMesh.new()
	q.size = Vector2(ROOF_W + 0.7, 1.9)
	var m := MeshInstance3D.new()
	m.mesh = q
	m.material_override = _slit
	m.rotation_degrees = Vector3(-90, 180, 0)
	m.position = Vector3(ROOF.x, 0.016, LONG - 0.10 - 0.95)
	p.add_child(ColdRooms.quiet(m))
	_speaker = ColdRooms.speaker(p, Vector3(ROOF.x, 2.72, LONG - 0.005), 180, steel, 0.92)
	_voice = ColdRooms.voice_at(Vector3(ROOF.x + 0.1, 2.72, LONG - 0.25))
	p.add_child(_voice)
	p.men["renn"] = _voice
	p.on_air = ["renn"]


# ================================================================ his desk

func _desk() -> void:
	var top := steel.mat("desk")
	var trim := steel.mat("trim")
	var here := Node3D.new()
	p.add_child(here)
	here.position = DESK
	VetKit.box(here, Vector3(DESK_SIZE.x, 0.035, DESK_SIZE.y), Vector3(0, TOP - 0.0175, 0), top)
	VetKit.box(here, Vector3(DESK_SIZE.x - 0.02, 0.012, DESK_SIZE.y - 0.02), Vector3(0, TOP - 0.041, 0), trim)
	for s: float in [-1.0, 1.0]:
		VetKit.box(here, Vector3(0.05, TOP - 0.045, DESK_SIZE.y - 0.08), Vector3(s * (DESK_SIZE.x * 0.5 - 0.06), (TOP - 0.045) * 0.5, 0), trim)
	VetKit.box(here, Vector3(DESK_SIZE.x - 0.2, 0.46, 0.03), Vector3(0, 0.47, -0.30), steel.mat("wall"))
	VetKit.box(here, Vector3(0.44, 0.52, 0.62), Vector3(-0.72, TOP - 0.32, 0.03), steel.mat("wall"))
	for i in 3:
		VetKit.box(here, Vector3(0.38, 0.14, 0.02), Vector3(-0.72, TOP - 0.145 - i * 0.165, 0.345), trim)
	# what he writes on
	VetKit.box(here, Vector3(0.62, 0.006, 0.46), Vector3(0, TOP + 0.003, 0.12), VetKit.worn(Color("1b2433"), 0.8, 0.1, 0.8, 0.0, 0.0))
	ColdRooms.stamp(here, Vector3(-0.62, TOP, 0.10), steel)
	ColdRooms.stamp(here, Vector3(-0.62, TOP, 0.24), steel)
	VetKit.box(here, Vector3(0.15, 0.014, 0.10), Vector3(-0.62, TOP + 0.007, -0.04), trim)
	# two trays: one with a stack in it, one empty
	for i in 2:
		var x := -0.78 + i * 0.0
		VetKit.box(here, Vector3(0.31, 0.006, 0.40), Vector3(x, TOP + 0.020 + i * 0.085, -0.19 + 0.0), trim)
		for s: float in [-1.0, 1.0]:
			VetKit.box(here, Vector3(0.006, 0.028, 0.40), Vector3(x + s * 0.155, TOP + 0.031 + i * 0.085, -0.19), trim)
			VetKit.box(here, Vector3(0.008, 0.105, 0.008), Vector3(x + s * 0.155, TOP + 0.052, -0.38), trim)
	VetKit.box(here, Vector3(0.262, 0.018, 0.352), Vector3(-0.78, TOP + 0.032, -0.19), VetKit.worn(Color("b9bfc4"), 0.8, 0.1, 0.95, 0.0, 0.0))
	VetKit.weld(here)
	p.solid(DESK, Vector3(DESK_SIZE.x, 1, DESK_SIZE.y))
	# the stack he was working through, and the pen beside it
	var stack := VetKit.worn(Color("c3c9cd"), 0.8, 0.1, 0.95, 0.0, 0.0)
	VetKit.box(p, Vector3(0.258, 0.034, 0.345), DESK + Vector3(0.0, TOP + 0.006 + 0.017, 0.12), stack)
	_papers()
	_pen_at = DESK + Vector3(0.185, TOP + 0.0065, 0.12)
	_pen = ColdRooms.pen(p, _pen_at, 180)
	# his cup
	_cup_at = DESK + Vector3(0.74, TOP, -0.02)
	_cup = Node3D.new()
	p.add_child(_cup)
	_cup.position = _cup_at
	var white := VetKit.worn(Color("d6dde4"), 1.0, 0.03, 0.18, 0.0, 0.0)
	VetKit.lathe(_cup, [[0.0, 0.0], [0.045, 0.0], [0.050, 0.004], [0.082, 0.014], [0.080, 0.017], [0.046, 0.009], [0.0, 0.008]], white, Vector3.ZERO, 40)
	VetKit.lathe(_cup, [[0.026, 0.009], [0.030, 0.010], [0.040, 0.030], [0.046, 0.055], [0.0475, 0.072], [0.0450, 0.072], [0.0435, 0.055], [0.036, 0.026], [0.0, 0.020]], white, Vector3.ZERO, 40)
	var tea := StandardMaterial3D.new()
	tea.albedo_color = Color("3a1c0c")
	tea.roughness = 0.05
	VetKit.lathe(_cup, [[0.0438, 0.060], [0.0, 0.060]], tea, Vector3.ZERO, 32)
	for i in 7:
		var a := lerpf(-1.25, 1.25, i / 6.0)
		var b := lerpf(-1.25, 1.25, minf(i + 1, 6) / 6.0)
		if i < 6:
			VetKit.rod(_cup, Vector3(0.043 + cos(a) * 0.022, 0.044 + sin(a) * 0.019, 0), Vector3(0.043 + cos(b) * 0.022, 0.044 + sin(b) * 0.019, 0), 0.0036, white)
	VetKit.box(_cup, Vector3(0.012, 0.0025, 0.115), Vector3(-0.060, 0.0165, 0.004), VetKit.worn(Color("a9b4c2"), 1.0, 0.1, 0.22, 0.8, 0.0), Vector3(0, 0, 9))
	VetKit.weld(_cup)
	_steam = VetHaze.make(p, AABB(_cup_at + Vector3(-0.055, 0.055, -0.055), Vector3(0.11, 0.42, 0.11)), 26, 0.105, Color("dbe6f5"), 0.115)
	_steam.flow = Vector3(0.0, 0.11, 0.0)
	_steam.edge = Vector3(0.05, 0.12, 0.05)
	_steam.set("swirl", 0.02)
	(_steam.material_override as ShaderMaterial).set_shader_parameter("swirl", 0.022)
	(_steam.material_override as ShaderMaterial).set_shader_parameter("soft", 0.02)
	(_steam.material_override as ShaderMaterial).set_shader_parameter("near", Vector2(0.05, 0.15))
	# the lamp over it, on two thin wires
	_hang = Node3D.new()
	p.add_child(_hang)
	_hang.position = Vector3(DESK.x, HIGH - 0.16, DESK.z)
	var body := Node3D.new()
	_hang.add_child(body)
	for s: float in [-1.0, 1.0]:
		VetKit.rod(body, Vector3(s * 0.45, 0, 0), Vector3(s * 0.45, -0.92, 0), 0.004, steel.mat("trim"))
	VetKit.box(body, Vector3(1.40, 0.045, 0.085), Vector3(0, -0.94, 0), steel.mat("trim"))
	ColdRooms.quiet(VetKit.box(body, Vector3(1.30, 0.012, 0.05), Vector3(0, -0.966, 0), _glow))
	VetKit.weld(body)
	_over = ShipKit.spot(_hang, Vector3(0, -0.98, 0), Vector3(0, -3.0, 0.0), ColdRooms.COLD, 7.5, 70, 5.4, true)
	_over.spot_attenuation = 0.55
	_over.shadow_blur = 1.4
	_over.light_specular = 0.35
	_lamps.append([_over, 7.5])


## His papers: the ones on top of the stack and a few that lay beside it,
## square to it. When the roof shakes they go over the edge.
func _papers() -> void:
	var y := TOP + 0.0405
	#        where it lies, which form, when it goes, how it is pushed
	var rows := [
		[Vector3(0.0, y + 0.0024, 0.12), 7, 1.05, Vector2(0.10, -0.62)],
		[Vector3(0.0, y + 0.0016, 0.12), 4, 1.85, Vector2(-0.16, -0.55)],
		[Vector3(0.0, y + 0.0008, 0.12), 2, 2.75, Vector2(0.26, -0.60)],
		[Vector3(0.0, y, 0.12), 0, INF, Vector2.ZERO],
		[Vector3(0.42, TOP + 0.0012, 0.12), 5, 1.40, Vector2(0.30, -0.48)],
		[Vector3(0.42, TOP + 0.0006, 0.12), 6, 2.30, Vector2(0.44, -0.50)],
	]
	var mat := CineKit.shader_mat(SHEET, {"t": load(ColdRooms.FORMS)})
	for i in rows.size():
		var m := MeshInstance3D.new()
		var q := PlaneMesh.new()
		q.size = Vector2(0.255, 0.34)
		q.subdivide_depth = 7
		q.subdivide_width = 3
		m.mesh = q
		m.material_override = mat
		var k := int(rows[i][1])
		m.set_instance_shader_parameter("cell", Vector2(k % 4, k / 4))
		m.set_instance_shader_parameter("bend", Vector3.ZERO)
		m.custom_aabb = AABB(Vector3(-0.3, -0.3, -0.3), Vector3(0.6, 0.6, 0.6))
		p.add_child(m)
		m.position = DESK + (rows[i][0] as Vector3)
		_sheets.append({"m": m, "at": m.position, "when": rows[i][2], "push": rows[i][3], "v": Vector3.ZERO, "yaw": 0.0, "spin": 0.0, "tilt": Vector2.ZERO, "state": 0, "t": 0.0, "k": i})

const SHEET := "
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform sampler2D t : source_color, filter_linear_mipmap_anisotropic;
instance uniform vec2 cell = vec2(0.0);
instance uniform vec3 bend = vec3(0.0);
void vertex() {
	float z = VERTEX.z / 0.17;
	float x = VERTEX.x / 0.13;
	VERTEX.y += bend.x * z * z * 0.04 + bend.y * x * z * 0.05 + bend.z * sin(z * 2.6 + x) * 0.02;
}
void fragment() {
	// (he sat on the far side of it: it can be read from there)
	ALBEDO = texture(t, (cell + clamp(1.0 - UV, vec2(0.01), vec2(0.99))) * vec2(0.25, 0.5)).rgb * 0.86;
	ROUGHNESS = 0.9;
	SPECULAR = 0.2;
}
"


func _make_chair() -> void:
	_chair = Node3D.new()
	p.add_child(_chair)
	_chair.position = CHAIR
	_chair.rotation.y = 0.4
	var trim := steel.mat("trim")
	var hide := VetKit.worn(Color("14171d"), 1.2, 0.25, 0.34, 0.0, 0.0)
	var foot := Node3D.new()
	p.add_child(foot)
	foot.position = CHAIR
	for i in 5:
		var a := TAU * i / 5.0 + 0.3
		var out := Vector3(sin(a), 0, cos(a))
		VetKit.rod(foot, Vector3(0, 0.095, 0), out * 0.30 + Vector3(0, 0.062, 0), 0.016, trim)
		VetKit.ball(foot, out * 0.30 + Vector3(0, 0.030, 0), 0.028, steel.mat("dark"), 10)
	VetKit.rod(foot, Vector3(0, 0.08, 0), Vector3(0, 0.40, 0), 0.028, trim)
	VetKit.weld(foot)
	# (he looks along +z in it)
	VetKit.box(_chair, Vector3(0.50, 0.035, 0.48), Vector3(0, 0.405, 0), trim)
	for i in 4:
		VetKit.lathe(_chair, [[0.0, -0.245], [0.030, -0.245], [0.046, -0.225], [0.046, 0.225], [0.030, 0.245], [0.0, 0.245]], hide, Vector3(0, 0.455, -0.18 + i * 0.122), 14).rotation_degrees.z = 90
	# its high back: ribs, one over the other, leaning back a little
	var back := Node3D.new()
	_chair.add_child(back)
	back.position = Vector3(0, 0.47, -0.245)
	back.rotation_degrees.x = -7
	VetKit.box(back, Vector3(0.47, 0.90, 0.022), Vector3(0, 0.44, -0.045), trim)
	for i in 9:
		var w: float = 0.235 if i < 6 else [0.225, 0.20, 0.165][i - 6]
		VetKit.lathe(back, [[0.0, -w], [0.026, -w], [0.044, -w + 0.02], [0.044, w - 0.02], [0.026, w], [0.0, w]], hide, Vector3(0, 0.045 + i * 0.098, 0), 14).rotation_degrees.z = 90
	for s: float in [-1.0, 1.0]:
		VetKit.rod(_chair, Vector3(s * 0.27, 0.41, 0.02), Vector3(s * 0.285, 0.645, 0.02), 0.013, trim)
		VetKit.rod(_chair, Vector3(s * 0.25, 0.41, 0.02), Vector3(s * 0.27, 0.41, 0.02), 0.013, trim)
		VetKit.box(_chair, Vector3(0.055, 0.028, 0.30), Vector3(s * 0.285, 0.655, 0.03), hide)
	VetKit.weld(_chair)
	p.post(CHAIR, 0.40)


## A wall of drawers, all shut.
func _drawers() -> void:
	var here := Node3D.new()
	p.add_child(here)
	here.position = Vector3(-HALF, 0, 0)
	var trim := steel.mat("trim")
	var face := steel.mat("door")
	var pale := ColdRooms.pane(Color("b4c0cc"), 0.34)
	VetKit.box(here, Vector3(0.46, 2.12, 5.62), Vector3(0.23, 1.06, 3.60), steel.mat("dark"))
	VetKit.box(here, Vector3(0.50, 0.03, 5.66), Vector3(0.25, 2.135, 3.60), trim)
	for i in 10:
		var z := 1.07 + i * 0.562
		for j in 6:
			var y := 0.24 + j * 0.338
			VetKit.box(here, Vector3(0.02, 0.318, 0.540), Vector3(0.468, y, z), face)
			VetKit.box(here, Vector3(0.022, 0.016, 0.17), Vector3(0.489, y - 0.055, z), trim)
			ColdRooms.quiet(VetKit.box(here, Vector3(0.004, 0.036, 0.105), Vector3(0.480, y + 0.045, z), pale))
	VetKit.weld(here)
	p.solid(Vector3(-HALF + 0.25, 0, 3.6), Vector3(0.5, 1, 5.66))
	# on top of it, in the middle: something that grows, cut to one height
	var pot := Node3D.new()
	p.add_child(pot)
	pot.position = Vector3(-HALF + 0.25, 2.15, 4.44)
	VetKit.box(pot, Vector3(0.20, 0.14, 0.20), Vector3(0, 0.07, 0), steel.mat("desk"))
	var leaf := ColdRooms.pane(Color("39c9b4"), 0.34)
	var tip := ColdRooms.pane(Color("9c6cff"), 0.95)
	for i in 16:
		var at := Vector3((i % 4 - 1.5) * 0.042, 0.14, (i / 4 - 1.5) * 0.042)
		VetKit.rod(pot, at, at + Vector3(0, 0.20, 0), 0.0045, leaf)
		VetKit.box(pot, Vector3(0.012, 0.012, 0.012), at + Vector3(0, 0.205, 0), tip)
	VetKit.weld(pot)


func _wall_things() -> void:
	# the clock, between the window and the door
	_clock = Node3D.new()
	p.add_child(_clock)
	_clock.position = Vector3(1.87, 1.98, LONG - 0.01)
	_clock.rotation_degrees.y = 180
	var disc := VetKit.lathe(_clock, [[0.0, 0.0], [0.148, 0.0], [0.148, 0.03], [0.140, 0.034]], steel.mat("trim"), Vector3.ZERO, 40)
	disc.rotation_degrees.x = 90
	var face := VetKit.lathe(_clock, [[0.140, 0.026], [0.0, 0.026]], ColdRooms.pane(Color("c9d3dd"), 0.55), Vector3.ZERO, 40)
	face.rotation_degrees.x = 90
	var ink := ColdRooms.pane(Color("0b0f15"), 0.4)
	for i in 12:
		var a := TAU * i / 12.0
		var n := VetKit.box(_clock, Vector3(0.006 if i % 3 else 0.010, 0.022, 0.002), Vector3(sin(a) * 0.121, cos(a) * 0.121, 0.0275), ink)
		n.rotation.z = -a
	for h: Array in [[0.070, 0.009, 158.0], [0.106, 0.006, 246.0]]:
		var a := deg_to_rad(h[2])
		var n := VetKit.box(_clock, Vector3(h[1], h[0], 0.002), Vector3(sin(a), cos(a), 0) * float(h[0]) * 0.46 + Vector3(0, 0, 0.030), ink)
		n.rotation.z = -a
	VetKit.weld(_clock)
	_second = Node3D.new()
	_clock.add_child(_second)
	VetKit.box(_second, Vector3(0.0028, 0.125, 0.002), Vector3(0, 0.045, 0.033), ColdRooms.pane(Color("ff4a30"), 0.9))
	# at the other side: a shelf, empty, and three hooks with nothing on them
	var here := Node3D.new()
	p.add_child(here)
	var trim := steel.mat("trim")
	VetKit.box(here, Vector3(0.03, 0.10, 1.10), Vector3(HALF - 0.015, 1.72, 3.6), trim)
	for i in 3:
		VetKit.rod(here, Vector3(HALF - 0.02, 1.71, 3.24 + i * 0.36), Vector3(HALF - 0.11, 1.725, 3.24 + i * 0.36), 0.009, trim)
		VetKit.ball(here, Vector3(HALF - 0.115, 1.728, 3.24 + i * 0.36), 0.014, trim, 10)
	VetKit.box(here, Vector3(0.36, 0.05, 1.5), Vector3(HALF - 0.20, 0.46, 3.6), steel.mat("desk"))
	for z: float in [3.0, 4.2]:
		VetKit.box(here, Vector3(0.30, 0.44, 0.04), Vector3(HALF - 0.20, 0.22, z), trim)
	VetKit.weld(here)
	p.solid(Vector3(HALF - 0.2, 0, 3.6), Vector3(0.4, 1, 1.5))
	VetKit.words(p, "COLD STORE NINE", Vector3(HALF - 0.012, 2.30, 3.6), -90, 0.0026, Color("6d86a6"), 72, 1.0)


# ================================================================ light

func _lights() -> void:
	for e: Array in [[Vector3(-2.7, HIGH - 0.45, 2.0), 1.9, 5.2], [Vector3(2.6, HIGH - 0.45, 2.2), 2.0, 5.2], [Vector3(2.7, HIGH - 0.5, 5.6), 1.7, 4.6], [Vector3(-3.0, HIGH - 0.5, 5.4), 1.4, 4.4]]:
		var l := ShipKit.lamp(p, e[0], Color("a9c4ee"), e[1], e[2], false)
		_lamps.append([l, e[1]])
	_lamps.append([ShipKit.lamp(p, Vector3(0, 0.2, -2.6), Color("9fbbe8"), 1.9, 4.6, false), 1.9])
	# from outside: the shells, and later his engines
	_glare = ShipKit.spot(p, Vector3(-1.2, 1.0, LONG + 6.5), Vector3(-1.0, 1.3, 3.4), Color("ffc48c"), 0.0, 40, 17.0, true)
	_glare.spot_attenuation = 0.35
	_glare.shadow_blur = 1.2
	_glare.light_specular = 0.3
	_glare.visible = false
	# the lobby behind the roof door
	_behind = ShipKit.spot(p, Vector3(ROOF.x, 2.3, LONG + 2.2), Vector3(ROOF.x - 0.35, 0.0, LONG - 2.2), Color("dbe8ff"), 7.0, 38, 8.0, true)
	_behind.spot_attenuation = 0.4
	_behind.shadow_blur = 0.7
	ColdRooms.motes(p, AABB(Vector3(-3.5, 0.3, 0.5), Vector3(7, 2.6, 6.2)), 60)
	for z: float in [1.35, 3.25, 5.15]:
		_dust.append(ColdRooms.dust(p, Vector3(0, HIGH - 0.18, z), Vector3(3.6, 0.03, 0.15), 18, 3.4))
		_dust.append(ColdRooms.grit(p, Vector3(0, HIGH - 0.18, z), Vector3(3.6, 0.03, 0.15), 30, HIGH))


# ================================================================ where everybody is

func _where() -> void:
	p.start = "foot"
	p.mark("foot", Vector3(0.25, 0, -4.35), 0.0)
	p.mark("foot_l", Vector3(0.62, 0, -2.75), 0.0)
	p.mark("foot_r", Vector3(-0.55, 0, -3.35), 0.0)
	p.mark("top", Vector3(0.35, 0, 0.6), 0.0)
	p.mark("mid", Vector3(0.70, 0, 2.05), -8.0)
	p.mark("near", Vector3(0.95, 0, 3.0), -10.0)
	p.mark("top_l", Vector3(1.0, 0, 0.9), 0.0)
	p.mark("roof", Vector3(ROOF.x + 0.02, 0, LONG - 0.58), 0.0)
	p.mark("roof_back", Vector3(ROOF.x - 0.35, 0, LONG - 1.55), 12.0)
	p.mark("cup", Vector3(DESK.x + DESK_SIZE.x * 0.5 + 0.43, 0, DESK.z + 0.10), -98.0)
	p.mark("round", Vector3(0.45, 0, 3.35), 0.0)
	p.mark("corner", Vector3(-2.7, 0, 1.6), 20.0)
	p.mark("chair", CHAIR + Vector3(0, 0.85, 0))
	p.mark("tea", _cup_at + Vector3(0, 0.05, 0))
	p.mark("stack", DESK + Vector3(0.1, TOP + 0.05, 0.1))
	p.mark("window", Vector3(-1.2, 1.45, LONG + 3.0))
	p.mark("roof_door", Vector3(ROOF.x, 1.35, LONG))
	p.mark("speaker", Vector3(ROOF.x, 2.72, LONG))
	p.mark("above", Vector3(-0.5, HIGH + 0.1, 5.0))
	p.mark("above2", Vector3(1.9, HIGH + 0.1, 5.6))
	p.mark("fallen", Vector3(-0.9, 0.05, 3.3))
	p.mark("lamp", Vector3(DESK.x, 2.1, DESK.z))
	var all := AABB(Vector3(-5, -3, -6), Vector3(10, 7, 14))
	p.camera("stairs", Vector3(3.75, 2.75, 0.45), Vector3(-0.6, 0.95, 5.0), 68, all)
	p.camera("desk", Vector3(-2.55, 1.55, 6.75), Vector3(0.9, 1.1, 1.6), 62)
	p.camera("cup", Vector3(-1.15, 1.02, 3.45), Vector3(0.35, 1.15, 5.6), 46)
	p.camera("roof", Vector3(0.65, 1.7, 3.7), Vector3(ROOF.x, 1.35, LONG), 48)


# ================================================================ a frame

func tick(dt: float) -> void:
	_tick_chair(dt)
	_tick_door(dt)
	_tick_front(dt)
	_tick_roof(dt)
	_dip = maxf(0.0, _dip - dt * 1.9)
	var burn := 1.0 - _dip * (0.45 + 0.35 * sin(p.t * 57.0) * sin(p.t * 21.0))
	for e in _lamps:
		(e[0] as Light3D).light_energy = float(e[1]) * burn
	steel.burn(burn)
	_glow.set_shader_parameter("power", 1.25 * burn)
	_pane.set_shader_parameter("lamp", burn)
	# the lamp on its wires
	var pull := -_swing * 9.6 - _swing_v * 0.55
	_swing_v += pull * dt
	_swing += _swing_v * dt
	_hang.rotation = Vector3(_swing.x, 0, _swing.y)
	_steam.tick(dt)
	_mist.tick(dt)
	_second.rotation.z = -floorf(p.t) * TAU / 60.0 - 1.1
	ColdRooms.speaks(_speaker, p, dt)


## It turned fast when he got up out of it.
func _tick_chair(dt: float) -> void:
	if _turns <= 0.0:
		return
	if _brakes:
		_turns = maxf(0.0, _turns - (0.10 + _turns * 0.27) * dt)
	_chair.rotation.y += _turns * dt
	_since += _turns * dt
	if _since > PI:
		_since -= PI
		Sfx.play_from("creak_1" if Sfx.stream("creak_1") != null else "clock_pause", p, CHAIR + Vector3(0, 0.4, 0), -24.0, 0.1, 0.7, -14.0)


func _tick_door(dt: float) -> void:
	if _shut >= 0.0 and _shut < 9.0:
		var was := _shut
		_shut += dt
		var u := clampf(_shut / 1.25, 0.0, 1.0)
		_leaf.position.x = ROOF.x + 0.92 * (1.0 - u * u * (2.2 - 1.2 * u))
		if was < 1.25 and _shut >= 1.25:
			_shut = 9.0
			_leaf.position.x = ROOF.x
			_behind.visible = false
			_lock.set_shader_parameter("glow", Vector3(1.0, 0.29, 0.19))
			Sfx.play_from("door_ram_2", p, ROOF + Vector3(0, 1.2, 0), -9.0, 0.0, 1.05, -4.0)
			if p.stage != null:
				p.stage.shake(0.7, 0.25)
			p.done.emit("shuts")


# ---------------------------------------------------------------- the shells

## A salvo: the barrel over there, and what comes down before the gate.
func flash(k: float) -> void:
	_shot += 1
	var m: Array = _muzzles[(_shot * 3) % _muzzles.size()]
	m[2] = 0.0
	var b: Array = _bursts[_shot % _bursts.size()]
	b[2] = -0.55
	b[3] = lerpf(15.0, 25.0, k)
	(b[0] as Node3D).position = Vector3([-13.0, 9.0, -27.0, 1.0, 21.0, -6.0][_shot % 6], YARD - 0.4, [64.0, 71.0, 80.0, 58.0, 76.0, 90.0][(_shot * 5) % 6])


func _tick_front(dt: float) -> void:
	for m in _muzzles:
		if m[2] >= 0.0:
			m[2] += dt
			(m[1] as StandardMaterial3D).albedo_color.a = 0.9 * exp(-m[2] * 9.0)
			if m[2] > 1.0:
				m[2] = -1.0
	_flash = maxf(0.0, _flash - dt * (1.6 + 5.0 * _flash))
	for b in _bursts:
		if b[2] == -1.0:
			continue
		var was: float = b[2]
		b[2] += dt
		var n := b[0] as MeshInstance3D
		if was < 0.0 and b[2] >= 0.0:
			n.visible = true
			n.scale = Vector3.ONE
			(n.mesh as QuadMesh).size = Vector2(b[3], b[3])
			(n.mesh as QuadMesh).center_offset = Vector3(0, b[3] * 0.5, 0)
			_flash = clampf(b[3] / 25.0, 0.0, 1.0)
		if b[2] >= 0.0:
			(b[1] as ShaderMaterial).set_shader_parameter("age", b[2])
		if b[2] > 5.0:
			b[2] = -1.0
			n.visible = false
	_sky.set_shader_parameter("flash", _flash * 0.8)


# ---------------------------------------------------------------- his ship

func _tick_roof(dt: float) -> void:
	var fire := 0.0
	if _roars >= 0.0:
		var was := _roars
		_roars += dt
		var t := _roars
		# (what you hear is there a breath before anything moves)
		var up := smoothstep(0.45, 3.0, t)
		_rattle = up
		fire = smoothstep(0.9, 3.2, t) * (0.86 + 0.14 * sin(t * 41.0) * sin(t * 17.3))
		if p.stage != null and fmod(t, 0.12) < dt and up > 0.02:
			p.stage.shake(0.35 + 2.3 * up, 0.35)
		_swing_v += Vector2(sin(t * 3.3), cos(t * 2.7)) * up * 1.9 * dt
		for at: float in [0.55, 1.5, 2.7, 3.9]:
			if was < at and t >= at:
				for x: CPUParticles3D in _dust:
					x.restart()
				_dip = maxf(_dip, 0.35)
		for i in 9:
			var at := 0.62 + i * 0.47
			if was < at and t >= at:
				Sfx.play_from("spoon_bowl_%d" % (1 + i % 3), p, _cup_at, -13.0 + 3.0 * up, 0.12, 1.25, -8.0)
		if was < 1.0 and t >= 1.0:
			Sfx.play_from("hull_quake_1", p, Vector3(1.0, HIGH + 1.0, 5.0), -8.0, 0.0, 0.9, -5.0)
		if was < 2.4 and t >= 2.4:
			Sfx.play_from("hull_quake_2", p, Vector3(-1.0, HIGH + 1.0, 4.0), -7.0, 0.0, 0.8, -4.0)
		if not _told and t > 3.4:
			_told = true
			p.done.emit("engines")
	else:
		_rattle = maxf(0.0, _rattle - dt * 2.4)
	_slit.set_shader_parameter("power", fire * 1.5)
	_pane.set_shader_parameter("fire", Vector3(FIRE.r, FIRE.g, FIRE.b) * fire)
	# the light at the window: from his engines above it, or a shell below
	if fire > _flash * 0.6:
		_glare.position = Vector3(0.6, 6.3, LONG + 3.4)
		_glare.look_at_from_position(_glare.position, Vector3(-1.1, 0.4, LONG - 2.2), Vector3.UP) if _glare.is_inside_tree() else null
		_glare.light_color = FIRE
		_glare.light_energy = 13.0 * fire
	else:
		_glare.look_at_from_position(Vector3(-1.2, -0.6, LONG + 6.0), Vector3(-0.8, 2.2, LONG - 3.0), Vector3.UP) if _glare.is_inside_tree() else null
		_glare.light_color = Color("ffc48c")
		_glare.light_energy = 5.0 * _flash
	_glare.visible = _glare.light_energy > 0.02
	# the cup on its saucer
	var j := _rattle
	var w: float = p.t
	_cup.position = _cup_at + Vector3(sin(w * 71.0) * 0.0009 + 0.035 * smoothstep(1.0, 5.0, maxf(_roars, 0.0)), absf(sin(w * 53.0)) * 0.0013, cos(w * 63.0) * 0.0009 - 0.02 * smoothstep(1.5, 5.0, maxf(_roars, 0.0))) * j if j > 0.0 else _cup_at
	_cup.rotation = Vector3(sin(w * 59.0) * 0.010, 0.5 * smoothstep(0.6, 5.0, maxf(_roars, 0.0)), cos(w * 67.0) * 0.010) * j
	_steam.position.x = move_toward(_steam.position.x, _cup.position.x + (0.0 if j < 0.01 else sin(w * 5.0) * 0.012 * j), 1.0) if false else _steam.position.x
	# the pen rolls off to one side: not parallel any more
	if _roars > 1.2:
		var u := smoothstep(1.2, 3.6, _roars)
		_pen.position = _pen_at + Vector3(0.085 * u + sin(w * 47.0) * 0.0006 * j, 0, -0.05 * u)
		_pen.rotation = Vector3(0, PI - 0.62 * u, 0)
	_clock.rotation.z = lerpf(0.0, -0.16, smoothstep(1.3, 1.9, _roars)) + sin(w * 37.0) * 0.008 * j
	for s in _sheets:
		_tick_sheet(s, dt)


## One paper: it creeps over the desk, tips over the edge, swings down and
## lies where it falls.
func _tick_sheet(s: Dictionary, dt: float) -> void:
	if _roars < 0.0 or int(s.state) == 3:
		return
	var m := s.m as MeshInstance3D
	var at: Vector3 = m.position
	var k := int(s.k)
	var edge := DESK.z - DESK_SIZE.y * 0.5
	s.t = float(s.t) + dt
	match int(s.state):
		0:
			if _roars < float(s.when):
				# (they shiver before they go)
				var j := _rattle
				m.position = (s.at as Vector3) + Vector3(sin(s.t * (61.0 + k * 7)) * 0.0012, 0, cos(s.t * (53.0 + k * 5)) * 0.0012) * j
				return
			s.state = 1
			s.t = 0.0
			s.v = Vector3.ZERO
		1:
			var push: Vector2 = s.push
			s.v = (s.v as Vector3).lerp(Vector3(push.x, 0, push.y) * (0.72 + 0.28 * sin(float(s.t) * 19.0)), 1.0 - exp(-2.6 * dt))
			s.spin = lerpf(float(s.spin), push.x * 1.3, 1.0 - exp(-2.0 * dt))
			s.yaw = float(s.yaw) + float(s.spin) * dt
			at += (s.v as Vector3) * dt
			# (off the stack and down onto the desk first)
			at.y = move_toward(at.y, TOP + 0.0014 + 0.0006 * k, 0.12 * dt) if at.z < (s.at as Vector3).z - 0.10 else at.y
			var over := clampf((edge - at.z + 0.10) / 0.15, 0.0, 1.0)
			s.tilt = Vector2(-over * 0.55, 0)
			if at.z < edge:
				at.y = maxf(at.y - 0.5 * over * dt, TOP - 0.06)
			m.set_instance_shader_parameter("bend", Vector3(-over * 0.9, 0, 0.3 * _rattle))
			if at.z < edge - 0.05:
				s.state = 2
				s.t = 0.0
				s.fall = 0.35
		2:
			var t := float(s.t)
			s.fall = move_toward(float(s.fall), 0.78, 1.6 * dt)
			var w := t * (4.4 + 0.5 * k) + 0.6
			var sway := sin(w)
			var left := at.y / 0.7
			var goes: Vector3 = Vector3((s.push as Vector2).x * 0.55, 0, -0.30) * clampf(left + 0.25, 0.3, 1.0)
			at += (goes + Vector3(sin(float(s.yaw)), 0, cos(float(s.yaw))) * sway * -0.62) * dt
			at.y -= (float(s.fall) * (0.55 + 0.45 * absf(cos(w)))) * dt
			s.yaw = float(s.yaw) + 0.9 * dt * (1.0 if k % 2 == 0 else -1.0)
			var flat := smoothstep(0.0, 0.22, at.y)
			s.tilt = (s.tilt as Vector2).lerp(Vector2(sway * -0.62, cos(w * 0.7) * 0.22) * flat, 1.0 - exp(-9.0 * dt))
			m.set_instance_shader_parameter("bend", Vector3(0.7 * sway * flat, 0.5 * cos(w * 0.8) * flat, 0.15 * flat))
			if at.y <= 0.016 + 0.0012 * k:
				at.y = 0.016 + 0.0012 * k
				s.state = 3
				s.tilt = Vector2.ZERO
				m.set_instance_shader_parameter("bend", Vector3.ZERO)
	m.position = at
	var tilt: Vector2 = s.tilt
	m.basis = Basis(Vector3.UP, float(s.yaw)) * Basis(Vector3.RIGHT, tilt.x) * Basis(Vector3.BACK, tilt.y)


func hit(k: float) -> void:
	_dip = maxf(_dip, k * 0.6)
	_swing_v += Vector2(0.10, 0.06) * (0.4 + k) * (1.0 if _shot % 2 == 0 else -1.0)
	for x: CPUParticles3D in _dust:
		x.restart()


func cue(what: String, args: Array) -> bool:
	match what:
		"chair":
			_brakes = true
			return true
		"shuts":
			_shut = 0.0
			Sfx.play_from("ramp_move", p, ROOF + Vector3(0, 1.4, 0), -10.0, 0.0, 1.3, -5.0)
			return true
		"push":
			_push(String(args[0]))
			return true
		"feels":
			_feel(String(args[0]))
			return true
		"hands":
			var h = p.hands_of(String(args[0]))
			if h != null:
				h.free_up()
				h.lean = 0.0
				h.head = Vector2.ZERO
			return true
		"speaker":
			ColdRooms.talks(_speaker, p, args.is_empty() or String(args[0]) != "off")
			return true
		"engines":
			_roars = 0.0
			Sfx.play_from("shuttle_start", p, Vector3(0.8, HIGH + 3.0, LONG - 1.0), -5.0, 0.0, 0.9, -2.0)
			return true
	return false


# ================================================================ hands

## The door to the roof: shut. He tries it anyway.
func _push(id: String) -> void:
	var h: ShipHands = p.hands_of(id)
	if h == null:
		return
	var began: float = p.t
	h.to("l", "leaf", func() -> Array:
		var on := Vector3(ROOF.x + 0.33, 1.44 + 0.01 * sin((p.t - began) * 9.0), LONG + 0.055)
		return p.his_way(h.rig, on, Vector3(0.10, 1.0, 0.05), Vector3(0, 0.0, 1), 0.06), 0.35, Vector3(0.45, -0.88, -0.1))
	h.lean = 7.0


## Still warm.
func _feel(id: String) -> void:
	var h: ShipHands = p.hands_of(id)
	if h == null:
		return
	var began: float = p.t
	h.to("l", "cup", func() -> Array:
		var on := _cup_at + Vector3(0.0, 0.145 + 0.012 * sin((p.t - began) * 1.7), 0.0)
		return p.his_way(h.rig, on, Vector3(-1.0, -0.08, 0.10), Vector3(0, -1, 0), 0.10), 0.7, Vector3(0.70, -0.65, -0.2))
	h.lean = 13.0
