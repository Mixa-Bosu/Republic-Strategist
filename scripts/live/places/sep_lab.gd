extends "res://scripts/live/places/stasis.gd"
## The lab where they had you (story/chip/opening.txt), seen from the table
## they had you on: the drawn picture (assets/vn/backgrounds/separatist_lab.jpg)
## with you in it. A lamp swings over you, prisoners sit behind red shields or
## hang in green tanks, the floor is wet, and two arms on the ceiling have work
## to do.
##
##   [place sep_lab]  [view seat eyes only]
##   [do wake]        you open your eyes to the lamp, and to the droid
##   [do days]        you blink, and it's another day; and another
##   [do chip]        one of the arms holds it up before your eyes
##   [do read]        they read you, and their screens fill
##   [do willing]     the table goes back, and the arms come down
##   [do pain]        it's in
##   [do wall]        the empty cell, and what you heard through the wall
##   [do deep]        the arms at your head
##   [do quiet]       they fold away, the lamp goes out, your eyes shut
##
##   [place sep_lab corvette]  before all that: you walk down your own ship to
##                             her bridge ([do walk] an officer's pace, then
##                             [walk you bridge]), and her men salute. V works
##                             here: from the corner you see who you were. [do
##                             door] it opens for you
##   [place sep_lab taken]     the same corridor after they've shot their way in:
##                             you're lying in it, and the droid finds you
##                             ([do taken], [wait_cue taken])

const WET_Y := 0.045                      # the wet floor
const EYE := Vector3(0, 0.80, 0.27)      # where your eyes are on the table: a head's depth over its pad
const TABLE := Vector3(X, 0.85, -0.2)
const ZF := -5.7                          # the cells' front
const GREEN := Color("63ffa6")
const SHIELD := Color("ff3b22")

var _tab: Node3D
var _tab_base: Node3D
var _tilt := 26.0
var _tilt_to := 26.0
var _lamp_a: Node3D               # it hangs, and swings
var _swing := Vector2(0.10, 0.05)
var _swing_v := Vector2(0.0, 0.25)
var _lamp_l: SpotLight3D
var _lamp_glass: ShaderMaterial
var _cone: ShaderMaterial
var _over: SpotLight3D            # the one over the table
var _over_glass: ShaderMaterial
var _over_on := 0.0
var _over_to := 0.0
var _arms: Array = []
var _chip: Node3D
var _chip_led: ShaderMaterial
var _see_chip := false            # it's all you look at
var _chip_l: OmniLight3D
var _screens: Array[ShaderMaterial] = []
var _fill := 0.10
var _hurt := 0.0
var _lit := 1.0                 # the lights dip when they do that next door
var _dip := 0.0
var _zap_l: OmniLight3D
var _zap := 0.0
var _vent: ShaderMaterial
var _vats: Array = []
var _shields: Array = []
var _cell_l: OmniLight3D
var _wet: ShaderMaterial
var _scan: MeshInstance3D
var _scan_t := -1.0
var _whine: Node             # the drill at your temple
var _taken := false
var _calm := false
var _jaws: Array = []             # what holds your head, at the edge of what you see
var _jaw := 0.0
var _jaw_to := 0.0
var _work := 0.0
var _middle: Node3D


func build(args: Array) -> void:
	open_eyes()
	if args.has("taken") or args.has("corvette"):
		_calm = args.has("corvette")
		_taken = not _calm
		_deck()
		return
	sound = "room_reactor"
	sound_db = -12.0
	env.ambient_light_color = Color("3c5247")
	env.ambient_light_energy = 0.8
	env.background_color = Color("020403")
	env.fog_enabled = true
	env.fog_light_color = Color("12241b")
	env.fog_density = 0.022
	rim = 0.42
	rim_col = Color("b6ffd6")
	level(Vector2(-2.5, -7.4), Vector2(7.6, 2.4), WET_Y)
	_lab()
	_cells()
	_tanks()
	_table()
	_machines()
	_floor()
	mark("you", Vector3(X, 0, 0.9), 180.0)
	mark("eyes", _eye(), 180.0)
	start = "you"
	mark("ask", Vector3(X - 0.32, 0, -1.72), 10.0)
	mark("ask2", Vector3(X + 0.36, 0, -1.35), -14.0)       # (beside the doctor, not before him)
	mark("ask3", Vector3(X - 0.08, 0, -1.42), 4.0)
	mark("aside", Vector3(X - 1.35, 0, -2.5), 30.0)
	mark("console", Vector3(X + 1.42, 0, -1.92), 140.0)
	mark("lean", Vector3(X + 0.90, 0, -0.38), -62.0)
	mark("round_foot", Vector3(X + 0.10, 0, -1.72), 90.0)
	mark("round_foot2", Vector3(X + 0.86, 0, -1.14), 30.0)
	mark("watch", Vector3(X - 1.02, 0, -0.98), 46.0)
	mark("out", Vector3(X - 1.9, 0, -4.2), 200.0)
	mark("cells", Vector3(X - 1.5, 1.2, ZF), 0.0)
	mark("screens", Vector3(X + 1.95, 1.75, -2.6), 0.0)
	droid("droid", "tactical", marks["ask"])
	droid("guard", "b1", mark("guard", Vector3(X + 3.4, 0, -4.4), -35.0), "security")
	var g := droid("", "b1", Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(X - 2.4, 0, -4.55)), "security")
	walkers["round"] = {"rig": g, "was": g.position, "yaw": g.rotation.y, "speed": 0.0, "turn": 0.0, "steps": 0.0, "kind": "b1", "way": 1.0}
	head_at = _eye()
	head_see = Vector3(X + 0.1, 3.2, -1.5)
	head_roll = 0.12
	lids = 1.0
	soft = 0.012
	dizzy = 0.9
	breath_every = 3.4
	camera("room", Vector3(X + 3.6, 3.0, 1.5), Vector3(X - 0.6, 1.2, -2.4), 62.0)


## Where your eyes are: on the table, however far it's tipped.
func _eye() -> Vector3:
	return (_tab_base.transform * _tab.transform) * EYE


# ---------------------------------------------------------------- the room

func _lab() -> void:
	hall("Room_Medium_R", Vector3.ZERO, 0.0, Color("47534c"), 0)
	for p in panes:
		p.set_shader_parameter("glow", Vector3(0.6, 1.0, 0.78))
		p.set_shader_parameter("power", 0.10)
	ShipKit.deck(self, "Platform_Metal2", Vector2(-2.5, -7.4), Vector2(7.6, 2.4), 0.03, "engine_deck")
	var dark := worn(Color("1c2122"), 1.4, 0.8, 0.5, 0.35, 0.2)
	# the lamp that hangs over the middle of it
	_lamp_a = Node3D.new()
	_lamp_a.position = Vector3(X + 0.15, 4.75, -1.75)
	add_child(_lamp_a)
	rod(Vector3.ZERO, Vector3(0, -1.0, 0), 0.014, dark, _lamp_a)
	lathe([[0.04, -0.96], [0.09, -1.0], [0.10, -1.08], [0.40, -1.22], [0.42, -1.27], [0.39, -1.27], [0.08, -1.12]], worn(Color("48564f"), 1.0, 0.95, 0.55, 0.35, 0.0), Vector3.ZERO, 0, 360, 28, _lamp_a)
	_lamp_glass = CineKit.shader_mat(PANE, {"glow": Vector3(0.80, 1.0, 0.90), "power": 3.0})
	_quiet(lathe([[0.0, -1.29], [0.12, -1.27], [0.16, -1.20], [0.10, -1.13]], _lamp_glass, Vector3.ZERO, 0, 360, 20, _lamp_a))
	_lamp_l = ShipKit.spot(_lamp_a, Vector3(0, -1.2, 0), Vector3(0, -4.7, 0.02), Color("d6ffe6"), 9.5, 50, 7.0, true)
	_lamp_l.spot_attenuation = 0.55
	_lamp_l.distance_fade_shadow = 20.0
	_cone = CineKit.shader_mat("
shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float power = 1.0;
varying float h;
void vertex() { h = (-VERTEX.y - 1.2) / 3.4; }
void fragment() {
	float f = pow(abs(dot(NORMAL, VIEW)), 1.8);
	ALBEDO = vec3(0.6, 0.95, 0.76) * 0.075 * f * (1.0 - h) * (1.0 - h) * power;
}")
	_quiet(lathe([[0.18, -1.2], [2.3, -4.6]], _cone, Vector3.ZERO, 0, 360, 32, _lamp_a))
	# what the others light
	ShipKit.lamp(self, Vector3(X - 2.75, 1.7, -2.3), GREEN, 2.0, 5.2, false).light_specular = 0.4
	_cell_l = ShipKit.lamp(self, Vector3(X + 1.0, 1.5, -4.95), Color("ff5236"), 1.7, 4.6, false)
	ShipKit.spot(self, Vector3(X + 1.2, 4.6, -3.0), Vector3(X + 2.6, 2.2, -6.6), Color("9fd8bb"), 2.6, 58, 8)
	ShipKit.lamp(self, Vector3(X + 1.35, 1.75, -2.0), Color("8dffc4"), 0.9, 2.6, false)
	# (what comes back off you and the table, on whoever stands before it)
	ShipKit.lamp(self, Vector3(X + 0.55, 2.15, 0.15), Color("d8ffea"), 0.85, 2.9, false).light_specular = 0.3
	# a vent high in the left wall: that's where the sound comes from
	_vent = CineKit.shader_mat(PANE, {"glow": Vector3(0.72, 0.86, 1.0), "power": 0.0})
	var v := Node3D.new()
	v.position = Vector3(X - 4.72, 2.55, -1.55)
	v.rotation_degrees.y = 90
	add_child(v)
	box(Vector3(1.10, 0.56, 0.08), Vector3(0, 0, -0.02), dark, v)
	_quiet(box(Vector3(0.96, 0.42, 0.02), Vector3(0, 0, 0.03), _vent, v))
	for i in 5:
		box(Vector3(1.0, 0.035, 0.07), Vector3(0, -0.17 + i * 0.085, 0.05), dark, v, Vector3(32, 0, 0))
	for x in [-0.30, 0.0, 0.30]:
		box(Vector3(0.035, 0.46, 0.05), Vector3(x, 0, 0.07), dark, v)
	_zap_l = ShipKit.lamp(self, Vector3(X - 4.0, 2.55, -1.55), Color("c4dcff"), 0.0, 6.0, false)
	# pipes and cables along the ceiling, some of them come down
	for e in [[-3.6, 0.09], [-3.35, 0.06], [3.7, 0.08]]:
		rod(Vector3(X + e[0], 4.45, 2.3), Vector3(X + e[0], 4.45, -7.3), e[1], dark)
	for e in [[Vector3(X - 3.4, 4.4, -2.6), Vector3(X - 1.6, 3.7, -2.9), Vector3(X + 0.6, 4.5, -3.2)], [Vector3(X + 3.7, 4.4, -1.6), Vector3(X + 2.6, 3.5, -2.2), Vector3(X + 1.9, 2.75, -2.65)],
			[Vector3(X + 3.7, 4.4, -2.2), Vector3(X + 3.0, 3.2, -2.5), Vector3(X + 2.1, 2.7, -2.7)], [Vector3(X - 0.4, 4.75, -4.4), Vector3(X + 1.0, 3.6, -5.0), Vector3(X + 2.4, 3.2, -5.6)]]:
		cable(e, 0.028)
	smoke(Vector3(X, 0.22, -2.6), 2.2, Color(0.45, 0.68, 0.55, 0.085), 8, Vector3(0.08, 0.01, 0.05), Vector3(3.4, 0.08, 2.4), 9.0)


const FIELD := "
shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 c;
uniform vec2 s;
uniform float power = 1.0;
void fragment() {
	vec2 p = UV * s;
	float l = smoothstep(0.42, 0.5, abs(fract(p.y * 9.0) - 0.5));
	vec2 e = min(p, s - p);
	float r = exp(-min(e.x, e.y) * 9.0);
	float run = exp(-abs(fract(TIME * 0.31 + s.x) * (s.y + 1.0) - p.y) * 7.0);
	ALBEDO = c * (0.045 + 0.09 * l + 0.75 * r + 0.10 * run) * (0.93 + 0.07 * sin(TIME * 47.0 + p.y * 3.0)) * power;
}"

## Three cells on the back wall, a red shield before each.
func _cells() -> void:
	var dark := worn(Color("1d2222"), 1.4, 0.8, 0.55, 0.35, 0.3)
	var steel := worn(Color("56615b"), 1.2, 0.9, 0.5, 0.45, 0.3)
	var red := CineKit.shader_mat(PANE, {"glow": Vector3(1.0, 0.24, 0.14), "power": 1.2})
	for i in 4:
		var x := X - 2.8 + i * 2.6
		box(Vector3(0.34, 3.0, 1.7), Vector3(x, 1.5, ZF - 0.75), dark)
		box(Vector3(0.46, 3.0, 0.22), Vector3(x, 1.5, ZF + 0.05), steel)
		_quiet(box(Vector3(0.04, 2.2, 0.02), Vector3(x, 1.4, ZF + 0.17), red))
	box(Vector3(8.4, 0.5, 1.8), Vector3(X + 1.1, 2.95, ZF - 0.72), dark)
	box(Vector3(8.4, 0.16, 0.3), Vector3(X + 1.1, 2.72, ZF + 0.06), steel)
	box(Vector3(8.4, 0.12, 0.5), Vector3(X + 1.1, 0.06, ZF - 0.02), steel)
	for i in 3:
		var q := QuadMesh.new()
		q.size = Vector2(2.14, 2.5)
		var n := MeshInstance3D.new()
		n.mesh = q
		n.position = Vector3(X - 1.5 + i * 2.6, 1.38, ZF + 0.02)
		n.material_override = CineKit.shader_mat(FIELD, {"c": Vector3(SHIELD.r, SHIELD.g, SHIELD.b), "s": q.size, "power": 0.85})
		add_child(_quiet(n))
		_shields.append(n)
	for x in [X - 0.2, X + 2.5]:
		ShipKit.lamp(self, Vector3(x, 2.3, ZF - 0.7), Color("ff6a4a"), 1.3, 2.8, false)
	_middle = _captive(bare("clone_hair_irok"), Vector3(X - 1.5, 0.02, ZF - 0.75), 12, "life/sad_floor")
	_captive(bare("hair4_reference", "fhair_beard"), Vector3(X + 1.35, 0.02, ZF - 0.62), -14, "gest/idle_sad")
	_captive(bare("hair_slick"), Vector3(X + 3.55, 0.02, ZF - 0.40), -16, "life/kneel")


func _captive(look: String, at: Vector3, yaw: float, clip: String) -> TrooperRig:
	var r := TrooperRig.create(1.83, Color.WHITE, look, false)
	r.anim_set = "hub"
	r.anim = clip
	add_child(r)
	r.position = at
	r.rotation_degrees.y = yaw
	scuff(r)
	LiveStage.show_up(r)
	return r


const LIQUID := "
shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform float power = 1.0;
uniform sampler2D ice : repeat_enable, filter_linear_mipmap;
void fragment() {
	vec2 g = vec2(UV.x, UV.y);
	float up = 1.0 - UV.y;
	float w = texture(ice, vec2(UV.x * 1.2 + TIME * 0.006, UV.y * 0.8 + TIME * 0.02)).r;
	float shaft = 0.6 + 0.8 * texture(ice, vec2(UV.x * 2.2 + TIME * 0.01, 0.3)).r;
	float glow = 0.10 + 0.42 * exp(-UV.y * 4.2) + 0.50 * exp(-up * 3.4);
	ALBEDO = vec3(0.10, 1.0, 0.46) * glow * shaft * (0.55 + 0.9 * w) * power;
}"

const TUBE := "
shader_type spatial;
render_mode blend_add, depth_draw_never, cull_back, unshaded, shadows_disabled;
uniform float power = 1.0;
void fragment() {
	float f = 1.0 - abs(dot(NORMAL, VIEW));
	float up = 1.0 - UV.y;
	ALBEDO = vec3(0.12, 0.95, 0.5) * (0.045 + 0.10 * exp(-UV.y * 3.0) + 0.55 * pow(f, 3.0)) * power + vec3(0.8, 1.0, 0.9) * smoothstep(0.86, 0.9, f) * smoothstep(0.97, 0.93, f) * 0.25;
}"

## A tank with a man in it.
func vat(at: Vector3, yaw: float, who: String, seed_v: int) -> void:
	var n := Node3D.new()
	n.position = at
	n.rotation_degrees.y = yaw
	add_child(n)
	var steel := worn(Color("55605a"), 1.2, 0.9, 0.5, 0.45, 0.25)
	var dark := worn(Color("1c2222"), 1.2, 0.8, 0.55, 0.3, 0.2)
	var glow := CineKit.shader_mat(PANE, {"glow": Vector3(0.45, 1.0, 0.68), "power": 1.3})
	lathe([[0.0, 0.0], [0.92, 0.0], [0.92, 0.12], [0.80, 0.22], [0.80, 0.44], [0.72, 0.52], [0.0, 0.52]], dark, Vector3.ZERO, 0, 360, 24, n)
	lathe([[0.74, 0.50], [0.76, 0.56], [0.70, 0.62]], steel, Vector3.ZERO, 0, 360, 40, n)
	_quiet(lathe([[0.805, 0.30], [0.805, 0.34]], glow, Vector3.ZERO, 0, 360, 24, n))
	lathe([[0.70, 2.92], [0.76, 2.98], [0.78, 3.18], [0.66, 3.30], [0.40, 3.38], [0.34, 3.6], [0.0, 3.6]], steel, Vector3.ZERO, 0, 360, 40, n)
	_quiet(lathe([[0.0, 2.95], [0.64, 2.95]], glow, Vector3.ZERO, 0, 360, 32, n))
	for a in [0.0, 120.0, 240.0]:
		var d := Vector3(sin(deg_to_rad(a + 60.0)), 0, cos(deg_to_rad(a + 60.0)))
		rod(d * 0.74 + Vector3(0, 0.5, 0), d * 0.74 + Vector3(0, 3.0, 0), 0.03, steel, n)
	# the far side of the glass glows, so he's dark against it
	var back := lathe([[0.66, 2.95], [0.66, 0.56]], CineKit.shader_mat(LIQUID, {"ice": _ice(0), "power": 1.0}), Vector3.ZERO, 90, 270, 24, n)
	_uv_up(back, 0.56, 2.95)
	_quiet(back)
	var tube := lathe([[0.70, 0.56], [0.70, 2.95]], CineKit.shader_mat(TUBE, {"power": 1.0}), Vector3.ZERO, 0, 360, 40, n)
	_uv_up(tube, 0.56, 2.95)
	_quiet(tube)
	var hold := Node3D.new()
	n.add_child(hold)
	_hang(who, hold, seed_v)
	(_limp.back()[0] as Node3D).position = Vector3(0, 0.86, 0.02)
	# a mask, and its hose going up
	cable([Vector3(0, 2.38, 0.16), Vector3(0.10, 2.55, 0.26), Vector3(0.02, 2.95, 0.10)], 0.018, dark, hold)
	_bubbles(n)
	for x in [-0.2, 0.16]:
		rod(Vector3(x, 3.5, -0.1), Vector3(x, 5.0, -0.1), 0.07, dark, n)
	_vats.append([hold, float(seed_v)])


## Height goes up the texture, however the shape was made.
static func _uv_up(m: MeshInstance3D, lo: float, hi: float) -> void:
	var a := (m.mesh as ArrayMesh).surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var uv := PackedVector2Array()
	for p in v:
		uv.append(Vector2(atan2(p.x, p.z) / TAU + 0.5, 1.0 - (p.y - lo) / (hi - lo)))
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_TANGENT] = null
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	m.mesh = made


func _bubbles(up: Node3D) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var s := SphereMesh.new()
	s.radius = 0.014
	s.height = 0.028
	s.radial_segments = 8
	s.rings = 4
	p.mesh = s
	p.material_override = CineKit.shader_mat("shader_type spatial; render_mode blend_add, unshaded, depth_draw_never; void fragment() { float f = 1.0 - abs(dot(NORMAL, VIEW)); ALBEDO = vec3(0.5, 1.0, 0.75) * (0.10 + 0.9 * f * f); }")
	p.amount = 26
	p.lifetime = 3.2
	p.preprocess = 3.2
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(0.36, 0.02, 0.36)
	p.position = Vector3(0, 0.62, 0)
	p.direction = Vector3.UP
	p.spread = 4.0
	p.gravity = Vector3(0, 0.12, 0)
	p.initial_velocity_min = 0.35
	p.initial_velocity_max = 0.65
	p.scale_amount_min = 0.35
	p.scale_amount_max = 1.3
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	up.add_child(p)
	return p


func _tanks() -> void:
	vat(Vector3(X - 3.35, 0, -2.75), 52, bare("hair", "fhair1_reference"), 1)
	vat(Vector3(X - 3.75, 0, -5.0), 34, bare("hair_slick", "fhair_goatee"), 3)
	vat(Vector3(X + 4.1, 0, -2.6), -58, bare("hair4_reference"), 5)


# ---------------------------------------------------------------- the table

func _table() -> void:
	var steel := worn(Color("6b7670"), 1.2, 0.95, 0.45, 0.5, 0.2)
	var dark := worn(Color("20262a"), 1.0, 0.8, 0.6, 0.2, 0.0)
	var pad := worn(Color("2c3132"), 0.7, 0.7, 0.75, 0.0, 0.0)
	_tab_base = Node3D.new()
	_tab_base.position = TABLE
	_tab_base.rotation_degrees.y = 180
	add_child(_tab_base)
	lathe([[0, -0.85], [0.66, -0.85], [0.66, -0.76], [0.52, -0.70], [0.17, -0.62], [0.15, -0.1], [0, -0.1]], dark, Vector3(0, 0, -0.16), 0, 360, 28, _tab_base)
	_tab = Node3D.new()
	_tab.rotation_degrees.x = -_tilt
	_tab_base.add_child(_tab)
	box(Vector3(0.94, 2.1, 0.12), Vector3(0, 0.0, 0), steel, _tab)
	box(Vector3(0.40, 0.34, 0.10), Vector3(0, 0.84, 0.07), pad, _tab)
	# the shell they've shut over you, neck to feet: it's all you see of yourself
	lathe([[0.30, -1.0], [0.37, -0.92], [0.39, -0.2], [0.42, 0.25], [0.39, 0.47], [0.28, 0.555], [0.20, 0.57]], steel, Vector3(0, 0, 0.0), -90, 90, 32, _tab)
	for y in [-0.62, -0.14, 0.22]:
		lathe([[0.425, y - 0.045], [0.445, y - 0.03], [0.445, y + 0.03], [0.425, y + 0.045]], dark, Vector3.ZERO, -90, 90, 32, _tab)
	lathe([[0.17, 0.545], [0.21, 0.55], [0.225, 0.585], [0.20, 0.615], [0.165, 0.60]], pad, Vector3(0, 0, 0.09), -120, 120, 24, _tab)
	# (and what closes it round your neck: you looked down into an empty shell, and through it at the floor)
	lathe([[0.215, 0.555], [0.19, 0.588], [0.15, 0.600], [0.105, 0.596], [0.085, 0.575], [0.0, 0.57]], pad, Vector3(0, 0, 0.09), 0, 360, 32, _tab)
	lathe([[0.36, 0.40], [0.20, 0.535], [0.0, 0.54]], dark, Vector3(0, 0, 0.0), -90, 90, 24, _tab)
	var red := CineKit.shader_mat(PANE, {"glow": Vector3(1.0, 0.25, 0.14), "power": 1.1})
	var cushion := worn(Color("23282a"), 0.12, 0.35, 0.8, 0.0, 0.0)       # (a hand's breadth from your eyes: fine enough for that)
	var shiny := worn(Color("7d8884"), 0.16, 0.35, 0.36, 0.6, 0.0)
	for s in [-1.0, 1.0]:
		var a := deg_to_rad(52.0 * s)
		var out := Vector3(sin(a), 0, cos(a))
		var b := box(Vector3(0.14, 0.20, 0.07), out * 0.45 + Vector3(0, 0.23, 0), dark, _tab, Vector3(0, 52.0 * s, 0))
		_quiet(box(Vector3(0.05, 0.02, 0.01), Vector3(0, 0.05, 0.038), red, b))
		box(Vector3(0.05, 0.12, 0.05), Vector3(s * 0.50, 0.23, 0.10), steel, _tab)
		cable([out * 0.45 + Vector3(0, 0.10, 0), Vector3(s * 0.56, -0.25, 0.22), Vector3(s * 0.50, -0.75, -0.10)], 0.016, dark, _tab)
		# what holds your head still
		var j := Node3D.new()
		_tab.add_child(j)
		var face := Node3D.new()           # (its own y is towards your temple)
		face.rotation_degrees.z = 90.0 * s
		j.add_child(face)
		lathe([[0.0, -0.036], [0.056, -0.036], [0.064, -0.026], [0.064, -0.010], [0.056, -0.002], [0.042, 0.002], [0.036, -0.003], [0.0, -0.006]], cushion, Vector3.ZERO, 0, 360, 36, face)
		_quiet(lathe([[0.066, -0.034], [0.0685, -0.032], [0.0685, -0.029], [0.066, -0.027]], red, Vector3.ZERO, 0, 360, 36, face))
		lathe([[0.0, -0.066], [0.030, -0.066], [0.046, -0.058], [0.070, -0.042], [0.072, -0.036], [0.0, -0.034]], shiny, Vector3.ZERO, 0, 360, 36, face)
		var elbow := Vector3(s * 0.105, -0.015, -0.11)
		rod(Vector3(s * 0.060, 0, 0), elbow, 0.013, shiny, j)
		lathe([[0.0, -0.022], [0.020, -0.020], [0.024, 0.0], [0.020, 0.020], [0.0, 0.022]], dark, elbow, 0, 360, 18, j)
		rod(elbow, Vector3(s * 0.115, -0.03, -0.46), 0.016, shiny, j)
		_jaws.append([j, s])
	# the arms: they hang from the ceiling, folded, till they're wanted
	_arms.append(_arm(Vector3(X + 0.95, 3.72, -0.95), Vector3(1.0, 0.35, -0.35), Vector3(X + 1.05, 2.72, -1.75), Vector3(-0.35, -0.9, 0.25), "claw"))
	_arms.append(_arm(Vector3(X - 0.95, 3.72, -1.05), Vector3(-1.0, 0.35, -0.35), Vector3(X - 1.35, 2.85, -1.95), Vector3(0.45, -0.85, 0.3), "needle"))
	# the lamp over the table
	var up := Node3D.new()
	up.position = Vector3(X - 0.12, 3.05, -0.62)
	up.rotation_degrees = Vector3(26, 0, 4)
	add_child(up)
	lathe([[0.0, 0.10], [0.22, 0.09], [0.36, 0.03], [0.37, -0.02], [0.33, -0.03], [0.0, -0.02]], worn(Color("a8b2ac"), 0.9, 0.5, 0.4, 0.2, 0.0), Vector3.ZERO, 0, 360, 40, up)
	_over_glass = CineKit.shader_mat(PANE, {"glow": Vector3(0.86, 1.0, 0.94), "power": 0.12})
	for i in 7:
		var a := TAU * i / 6.0
		var at := Vector3.ZERO if i == 6 else Vector3(cos(a), 0, sin(a)) * 0.215
		_quiet(lathe([[0.0, -0.045], [0.07, -0.045], [0.085, -0.03]], _over_glass, at, 0, 360, 18, up))
	rod(up.position + Vector3(0, 0.1, 0), Vector3(X - 0.5, 3.75, -0.9), 0.03, steel)
	rod(Vector3(X - 0.5, 3.75, -0.9), Vector3(X - 0.5, 4.8, -0.9), 0.045, steel)
	_chip_l = ShipKit.lamp(self, EYE, Color("eafff4"), 0.55, 0.75, false)
	_over = ShipKit.spot(self, up.position + Vector3(0, -0.05, 0.05), Vector3(X, 1.35, 0.30), Color("e2fff0"), 0.0, 52, 4.0, false)


const L1 := 1.38
const L2 := 1.24
const L3 := 0.30

## One of the arms on the ceiling. `way`: where its elbow likes to be.
func _arm(at: Vector3, way: Vector3, tip: Vector3, dir: Vector3, tool: String) -> Dictionary:
	var white := worn(Color("c9d0ca"), 0.8, 0.55, 0.38, 0.12, 0.0)
	var red := worn(Color("9c2417"), 0.8, 0.5, 0.42, 0.1, 0.0)
	var steel := worn(Color("7a837f"), 0.6, 0.8, 0.35, 0.6, 0.0)
	var dark := worn(Color("191d1f"), 0.6, 0.6, 0.5, 0.3, 0.0)
	rod(at, Vector3(at.x, 4.85, at.z), 0.07, white)
	lathe([[0.0, -0.10], [0.10, -0.10], [0.12, -0.05], [0.12, 0.05], [0.09, 0.10]], steel, at, 0, 360, 24)
	var parts := []
	for e in [[L1, 0.115, 0.085], [L2, 0.092, 0.070]]:
		var n := Node3D.new()
		add_child(n)
		var l: float = e[0]
		var w: float = e[1]
		var d: float = e[2]
		box(Vector3(w, l - 0.20, d), Vector3(0, l * 0.5, 0), white, n)
		box(Vector3(w * 0.62, l - 0.14, d * 1.25), Vector3(0, l * 0.5, 0), white, n)
		box(Vector3(w * 0.26, l * 0.62, d * 1.27), Vector3(0, l * 0.5, 0), red, n)
		for y in [0.0, l]:
			var j := lathe([[0.0, -w * 0.72], [w * 0.60, -w * 0.72], [w * 0.68, -w * 0.62], [w * 0.68, w * 0.62], [w * 0.60, w * 0.72], [0.0, w * 0.72]], steel, Vector3(0, y, 0), 0, 360, 24, n)
			j.rotation_degrees.z = 90
			var c := lathe([[0.0, -w * 0.76], [w * 0.30, -w * 0.76], [w * 0.30, w * 0.76], [0.0, w * 0.76]], dark, Vector3(0, y, 0), 0, 360, 16, n)
			c.rotation_degrees.z = 90
		cable([Vector3(w * 0.55, 0.06, -d * 0.4), Vector3(w * 0.85, l * 0.35, -d * 0.7), Vector3(w * 0.8, l * 0.7, -d * 0.6), Vector3(w * 0.5, l - 0.05, -d * 0.3)], 0.011, dark, n)
		parts.append(n)
	var h := Node3D.new()
	add_child(h)
	lathe([[0.0, 0.0], [0.040, 0.0], [0.046, 0.02], [0.046, 0.11], [0.030, 0.15], [0.0, 0.15]], white, Vector3.ZERO, 0, 360, 24, h)
	lathe([[0.0475, 0.05], [0.0475, 0.075]], red, Vector3.ZERO, 0, 360, 24, h)
	lathe([[0.022, 0.14], [0.022, 0.19], [0.014, 0.20], [0.0, 0.20]], steel, Vector3.ZERO, 0, 360, 16, h)
	var turn := Node3D.new()
	h.add_child(turn)
	if tool == "claw":
		for i in 3:
			var a := TAU * i / 3.0
			var d := Vector3(cos(a), 0, sin(a))
			rod(d * 0.012 + Vector3(0, 0.195, 0), d * 0.022 + Vector3(0, 0.245, 0), 0.0032, steel, turn)
			rod(d * 0.022 + Vector3(0, 0.245, 0), d * 0.0045 + Vector3(0, 0.292, 0), 0.0024, steel, turn)
		_chip = _make_chip()
		turn.add_child(_chip)
		_chip.position = Vector3(0, 0.297, 0)
	else:
		rod(Vector3(0, 0.19, 0), Vector3(0, 0.25, 0), 0.007, steel, turn)
		rod(Vector3(0, 0.25, 0), Vector3(0, 0.30, 0), 0.0016, steel, turn)
		for i in 3:
			var a := TAU * i / 3.0
			rod(Vector3(cos(a) * 0.024, 0.17, sin(a) * 0.024), Vector3(cos(a) * 0.017, 0.262, sin(a) * 0.017), 0.0022, dark, turn)
		_quiet(lathe([[0.013, 0.262], [0.019, 0.262], [0.019, 0.268], [0.013, 0.268]], CineKit.shader_mat(PANE, {"glow": Vector3(0.4, 1.0, 0.65), "power": 2.0}), Vector3.ZERO, 0, 360, 16, turn))
	return {"at": at, "way": way, "tip": tip, "v": Vector3.ZERO, "to": tip, "dir": dir.normalized(), "dir_to": dir.normalized(), "rest": tip, "rest_dir": dir.normalized(),
		"up": parts[0], "fore": parts[1], "hand": h, "turn": turn, "quick": 2.6, "shiver": 0.0, "face": Vector3(0, 0.3, 1)}


## The chip: a fingernail of black, gold legs, and wires as thin as hair.
func _make_chip() -> Node3D:
	var n := Node3D.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var gold := Color("d9a441")
	var parts := [[Vector3.ZERO, Vector3(0.0120, 0.0120, 0.0016), Color("15181a")], [Vector3(0, 0, 0.0010), Vector3(0.0074, 0.0074, 0.0006), Color("9aa3a0")],
		[Vector3(0, 0, 0.0014), Vector3(0.0046, 0.0046, 0.0004), Color("2a3330")]]
	for i in 5:
		var k := (i - 2) * 0.0022
		for s in [-1.0, 1.0]:
			parts.append([Vector3(s * 0.0068, k, 0), Vector3(0.0020, 0.0008, 0.0007), gold])
			parts.append([Vector3(s * 0.0079, k, -0.0008), Vector3(0.0006, 0.0008, 0.0020), gold])
		parts.append([Vector3(k, 0, 0.00125), Vector3(0.0005, 0.0100, 0.0002), gold])
		if i != 2:
			parts.append([Vector3(0, k, 0.00125), Vector3(0.0100, 0.0005, 0.0002), gold])
		# the wires: they hang from it and stir
		var at := Vector3(k, 0.0062, 0)
		for j in 14:
			var next := at + Vector3(sin(j * 0.55 + i * 1.9) * 0.0011 + (i - 2) * 0.00045, 0.0021, cos(j * 0.45 + i) * 0.0008)
			parts.append([(at + next) * 0.5, Vector3(0.00032, 0.0026, 0.00032), Color("e8c77a") if i % 2 == 0 else Color("c9d2d0"), next - at])
			at = next
	for p in parts:
		var b := BoxMesh.new()
		b.size = p[1]
		var turn := Basis.IDENTITY
		if (p as Array).size() > 3:
			var y: Vector3 = (p[3] as Vector3).normalized()
			var x := y.cross(Vector3.BACK).normalized()
			turn = Basis(x, y, x.cross(y))
		var arr := b.get_mesh_arrays()
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var nn: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		for i in (arr[Mesh.ARRAY_INDEX] as PackedInt32Array):
			st.set_color((p[2] as Color).srgb_to_linear())
			st.set_normal(turn * nn[i])
			st.add_vertex(turn * v[i] + (p[0] as Vector3))
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.metallic = 0.55
	mat.roughness = 0.34
	m.material_override = mat
	n.add_child(m)
	_chip_led = CineKit.shader_mat(PANE, {"glow": Vector3(1.0, 0.16, 0.08), "power": 2.0})
	_quiet(box(Vector3(0.0011, 0.0011, 0.0006), Vector3(0.0044, 0.0044, 0.0010), _chip_led, n))
	return n


static func _lay(n: Node3D, a: Vector3, b: Vector3, ref: Vector3) -> void:
	var y := (b - a).normalized()
	var z := (ref - y * ref.dot(y)).normalized()
	n.transform = Transform3D(Basis(y.cross(z), y, z), a)


func _arm_moves(a: Dictionary, delta: float) -> void:
	var q: float = a.quick
	var d: Vector3 = (a.to as Vector3) - (a.tip as Vector3)
	a.v = (a.v as Vector3) + (d * q * q - (a.v as Vector3) * 2.0 * q) * delta
	a.tip = (a.tip as Vector3) + (a.v as Vector3) * delta
	a.dir = (a.dir as Vector3).lerp(a.dir_to, 1.0 - exp(-q * 0.9 * delta)).normalized()
	var tip: Vector3 = a.tip
	if float(a.shiver) > 0.0:
		tip += Vector3(sin(t * 61.0), sin(t * 47.0 + 1.0), sin(t * 53.0 + 2.0)) * 0.0022 * float(a.shiver)
	tip += Vector3(sin(t * 0.7 + (a.at as Vector3).x), sin(t * 0.9 + 1.0), sin(t * 0.6 + 2.0)) * 0.0010
	var at: Vector3 = a.at
	var w: Vector3 = tip - (a.dir as Vector3) * L3
	var on := w - at
	var l := clampf(on.length(), 0.25, L1 + L2 - 0.01)
	var u := on.normalized()
	w = at + u * l
	var x := (L1 * L1 - L2 * L2 + l * l) / (2.0 * l)
	var h := sqrt(maxf(0.0, L1 * L1 - x * x))
	var pole: Vector3 = a.way
	var side := (pole - u * pole.dot(u)).normalized()
	var elbow := at + u * x + side * h
	var ref := u.cross(side)
	_lay(a.up, at, elbow, ref)
	_lay(a.fore, elbow, w, ref)
	_lay(a.hand, w, tip, a.face)


func _arm_to(i: int, to: Vector3, dir: Vector3, quick := 2.6, loud := true) -> void:
	var a: Dictionary = _arms[i]
	a.to = to
	a.dir_to = dir.normalized()
	a.quick = quick
	if loud:
		noise("servo_turn", a.at, 0.0, randf_range(0.9, 1.25), 5.0)


func _arm_home(i: int) -> void:
	_arm_to(i, _arms[i].rest, _arms[i].rest_dir, 1.9)
	_arms[i].shiver = 0.0


# ---------------------------------------------------------------- the machines

const MONITOR := "
shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform int kind = 0;
uniform float fill = 0.1;
uniform float hurt = 0.0;
uniform float seed = 0.0;
uniform float power = 1.0;
uniform vec2 s = vec2(0.9, 0.55);
float h1(float n) { return fract(sin(n * 91.345 + seed * 3.7) * 47453.5453); }
float h2(vec2 p) { return fract(sin(dot(p, vec2(12.99, 78.23)) + seed) * 43758.5); }
float line(float d, float w) { return smoothstep(w, w * 0.25, abs(d)); }
float seg(vec2 p, vec2 a, vec2 b) { vec2 q = p - a; vec2 d = b - a; return length(q - d * clamp(dot(q, d) / dot(d, d), 0.0, 1.0)); }
float words(vec2 uv, vec2 n, float upto) {
	vec2 c = floor(uv * n);
	vec2 f = fract(uv * n);
	float wide = 0.35 + 0.6 * h1(c.y + floor(TIME * 2.0 + seed) * step(0.92, h1(c.y * 3.0)));
	return step(0.3, h2(c)) * step(0.28, f.y) * step(f.y, 0.72) * step(0.12, f.x) * step(uv.x, wide) * step(uv.y, upto);
}
void fragment() {
	vec2 uv = UV;
	uv.x += (h1(floor(uv.y * 40.0) + floor(TIME * 24.0)) - 0.5) * 0.10 * hurt * step(0.6, h1(floor(TIME * 9.0)));
	vec2 p = (uv - 0.5) * s;
	float v = 0.0;
	float hot = 0.0;
	if (kind == 0) {
		for (int i = 0; i < 4; i++) {
			float fi = float(i);
			float y0 = 0.24 + fi * 0.19;
			float x = uv.x * 5.0 + TIME * (0.5 + 0.1 * fi) + fi * 3.0;
			float beat = exp(-pow((fract(x * 0.6) - 0.5) * 16.0, 2.0)) - 0.5 * exp(-pow((fract(x * 0.6) - 0.57) * 18.0, 2.0));
			float w = sin(x * 7.0) * 0.18 + sin(x * 13.7 + fi) * 0.14 + (i < 2 ? beat : 0.35 * sin(x * 4.0));
			w += hurt * (h1(floor(x * 14.0)) - 0.5) * 2.6;
			float y = y0 - w * 0.075;
			v += line(uv.y - y, 0.012) * step(uv.x, 0.74) * step(0.03, uv.x);
			v += 0.7 * words((uv - vec2(0.78, y0 - 0.06)) / vec2(0.19, 0.12), vec2(7.0, 3.0), 1.0) * step(0.78, uv.x) * step(uv.x, 0.97) * step(y0 - 0.06, uv.y) * step(uv.y, y0 + 0.06);
		}
	} else if (kind == 1) {
		vec2 q = p - vec2(-0.09, 0.02);
		for (int i = 1; i < 5; i++) { v += 0.45 * line(length(q) - float(i) * 0.055, 0.0045); }
		vec2 last = vec2(0.0);
		for (int i = 0; i < 14; i++) {
			float fi = float(i);
			float a = h1(fi + 2.0) * 6.28;
			vec2 c = vec2(cos(a), sin(a) * 0.8) * (0.03 + 0.20 * h1(fi + 9.0));
			float on = step(fi / 14.0, fill);
			v += on * smoothstep(0.011, 0.006, length(q - c)) * 1.8;
			v += on * line(length(q - c) - 0.013 - 0.05 * fract(TIME * 0.6 + h1(fi)), 0.0025) * (1.0 - fract(TIME * 0.6 + h1(fi)));
			if (i > 0) { v += 0.6 * on * line(seg(q, last, c), 0.004); }
			last = c;
		}
		v += 0.75 * words((uv - vec2(0.70, 0.16)) / vec2(0.27, 0.78), vec2(11.0, 17.0), fill) * step(0.70, uv.x) * step(0.16, uv.y) * step(uv.y, 0.94);
	} else if (kind == 2) {
		// your head, and what's in it
		vec2 q = (p - vec2(-0.05, 0.0)) / 0.23;
		float d = length(q * vec2(1.0, 0.86) - vec2(0.0, -0.18)) - 0.62;
		d = min(d, max(length((q - vec2(0.0, 0.36)) * vec2(1.25, 1.0)) - 0.46, -(q.y + 0.1)));
		d = min(d, max(abs(q.x) - 0.24, max(0.5 - q.y, q.y - 1.05)));
		v += line(d, 0.035);
		float br = length((q - vec2(0.0, -0.28)) * vec2(1.0, 1.25)) - 0.44;
		float folds = sin(q.x * 26.0 + sin(q.y * 17.0) * 2.2) * sin(q.y * 23.0 + sin(q.x * 15.0) * 2.4);
		v += step(br, 0.0) * (0.16 + 0.75 * smoothstep(0.55, 0.9, abs(folds)) * step(fract(q.x * 0.5 + 0.5), 0.15 + fill));
		v += 0.8 * line(br, 0.02);
		vec2 at = vec2(0.27, -0.16);
		hot += smoothstep(0.05, 0.03, max(abs(q.x - at.x), abs(q.y - at.y))) * (0.6 + 0.6 * step(0.5, fract(TIME * 1.4)));
		for (int i = 0; i < 9; i++) {
			float a = float(i) * 0.7 + 1.9;
			float run = 0.42 * clamp(fill * 1.6 - float(i) * 0.07, 0.0, 1.0);
			vec2 e = at + vec2(cos(a), sin(a) * 0.8) * run;
			hot += line(seg(q, at, e), 0.012) * 0.9 * step(0.01, run);
			hot += smoothstep(0.03, 0.015, length(q - e)) * step(0.01, run);
		}
		v += 0.7 * words((uv - vec2(0.72, 0.18)) / vec2(0.25, 0.74), vec2(9.0, 14.0), fill * 1.2) * step(0.72, uv.x) * step(0.18, uv.y) * step(uv.y, 0.92);
	} else {
		vec2 g = vec2(uv.x, uv.y * 0.9 + floor(TIME * (1.0 + 9.0 * fill)) / 22.0);
		v += 0.8 * words(vec2(fract(g.x * 2.0) , g.y), vec2(17.0, 22.0), 1e6) * step(0.13, uv.y) * step(uv.y, 0.95) * step(0.04, uv.x) * step(uv.x, 0.96);
	}
	// a bar along the top, a frame, lines, the glow of the glass
	v += 0.9 * step(uv.y, 0.075) * step(0.03, uv.y) * step(0.03, uv.x) * step(uv.x, 0.03 + 0.94 * max(fill, 0.06));
	v += 0.25 * step(uv.y, 0.085) * step(0.02, uv.y) * step(0.02, uv.x) * step(uv.x, 0.98) * 0.5;
	vec2 e = min(uv, 1.0 - uv) * s;
	v += 0.5 * line(min(e.x, e.y) - 0.008, 0.003);
	float glass = 0.030 + 0.035 * exp(-dot(p, p) * 14.0);
	float scan = 0.86 + 0.14 * sin(UV.y * s.y * 1100.0);
	vec3 c = mix(vec3(0.30, 1.0, 0.60), vec3(1.0, 0.15, 0.07), clamp(hurt * 1.2, 0.0, 1.0));
	vec3 o = c * (v * 1.35 + glass) + vec3(1.0, 0.18, 0.08) * hot * 1.3;
	ALBEDO = o * scan * power * (0.96 + 0.04 * sin(TIME * 61.0 + seed));
}"

func screen(kind: int, size: Vector2, at: Vector3, yaw: float, tip := 0.0, stand := true) -> void:
	var dark := worn(Color("1b2022"), 0.9, 0.7, 0.5, 0.35, 0.0)
	var g := Node3D.new()
	g.position = at
	g.rotation_degrees = Vector3(tip, yaw, 0)
	add_child(g)
	box(Vector3(size.x + 0.08, size.y + 0.08, 0.05), Vector3(0, 0, -0.03), dark, g)
	box(Vector3(size.x * 0.5, size.y * 0.5, 0.09), Vector3(0, 0, -0.08), dark, g)
	var q := QuadMesh.new()
	q.size = size
	var m := MeshInstance3D.new()
	m.mesh = q
	var mat := CineKit.shader_mat(MONITOR, {"kind": kind, "s": size, "seed": float(_screens.size()) * 1.7 + 0.4, "fill": 0.1})
	m.material_override = mat
	g.add_child(_quiet(m))
	_screens.append(mat)
	if stand:
		rod(Vector3(at.x, 0.05, at.z) - g.basis.z * 0.08, at - g.basis.z * 0.08, 0.032, dark)
		lathe([[0, 0], [0.26, 0], [0.24, 0.05], [0, 0.05]], dark, Vector3(at.x, 0.03, at.z) - g.basis.z * 0.08, 0, 360, 20)


func _machines() -> void:
	screen(2, Vector2(0.98, 0.62), Vector3(X + 1.92, 1.72, -2.72), -33)
	screen(1, Vector2(0.98, 0.56), Vector3(X + 1.95, 2.42, -2.72), -33, 12, false)
	screen(3, Vector2(0.56, 0.80), Vector3(X + 2.72, 1.86, -2.02), -52)
	screen(0, Vector2(0.74, 0.48), Vector3(X - 1.72, 1.62, -3.05), 32)
	var body := worn(Color("4a534e"), 1.0, 0.9, 0.5, 0.35, 0.3)
	var dark := worn(Color("1b2022"), 0.9, 0.7, 0.5, 0.35, 0.0)
	# the desk under them: keys that light up
	var d := Node3D.new()
	d.position = Vector3(X + 1.95, 0, -2.45)
	d.rotation_degrees.y = -33
	add_child(d)
	box(Vector3(1.5, 0.84, 0.46), Vector3(0, 0.42, 0), body, d)
	box(Vector3(1.56, 0.05, 0.62), Vector3(0, 0.88, 0.05), dark, d, Vector3(9, 0, 0))
	for i in 26:
		var k := box(Vector3(0.036, 0.014, 0.03), Vector3(-0.62 + (i % 13) * 0.10, 0.915 - (i / 13) * 0.02, -0.02 + (i / 13) * 0.11), panes[i % 3] if rng.randf() < 0.45 else dark, d, Vector3(9, 0, 0))
		_quiet(k)
	ShipKit.prop(self, "cart", "Cart", Vector3(X + 1.62, 0, -0.95), 0.5, Color("9aa8a0"))
	ShipKit.prop(self, "surgery", "Drum", Vector3(X - 1.95, 0, -1.55), 0.4, Color("8d9a92"))
	var term := EnvProps.prop("lab", "Terminal", Color("6d7a72"))
	if term != null:
		add_child(term)
		term.position = Vector3(X - 4.2, 0, -0.4)
		term.rotation_degrees.y = 74
	for i in 4:
		ShipKit.put(self, ["Prop_Cable_1", "Prop_Cable_3"][i % 2], Vector3(X + [-0.95, 0.75, -2.2, 2.4][i], 0.03, [-2.3, -2.6, -3.7, -3.5][i]), i * 1.7, Vector3.ONE * 0.8, "engine")
	cable([Vector3(X + 1.9, 0.06, -2.4), Vector3(X + 1.1, 0.05, -2.9), Vector3(X + 0.55, 0.05, -1.7), Vector3(X + 0.35, 0.08, -0.6)], 0.032)
	cable([Vector3(X - 2.6, 0.06, -2.9), Vector3(X - 1.7, 0.05, -2.2), Vector3(X - 0.75, 0.05, -1.9), Vector3(X - 0.40, 0.08, -0.7)], 0.038)
	cable([Vector3(X - 2.6, 0.06, -4.5), Vector3(X - 1.2, 0.05, -4.0), Vector3(X + 0.5, 0.05, -4.2), Vector3(X + 1.9, 0.06, -2.9)], 0.03)
	# the light that reads you
	var im := ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for v in [[Vector3.ZERO, Vector2(0.5, 0)], [Vector3(-0.30, -1, 0), Vector2(0, 1)], [Vector3(0.30, -1, 0), Vector2(1, 1)]]:
		im.surface_set_uv(v[1])
		im.surface_add_vertex(v[0])
	im.surface_end()
	_scan = MeshInstance3D.new()
	_scan.mesh = im
	_scan.material_override = CineKit.shader_mat("shader_type spatial; render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled; void fragment() { float a = smoothstep(0.0, 0.35, UV.y); ALBEDO = vec3(0.25, 1.0, 0.55) * (0.35 - 0.2 * a) * (0.8 + 0.2 * sin(TIME * 80.0)); }")
	_scan.visible = false
	add_child(_quiet(_scan))


## The wet floor: what glows in here lies in it upside down, broken up by the
## water. (Worked out for each of them, as nothing else can do it so cheaply.)
const WET := "
shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, shadows_disabled;
uniform sampler2D ice : repeat_enable, filter_linear_mipmap;
uniform vec4 at[9];      // where it stands, and how strong it is
uniform vec4 size[9];    // half as wide, half as high, how soft
uniform vec3 col[9];
varying vec3 w;
varying vec3 eye;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; eye = CAMERA_POSITION_WORLD; }
void fragment() {
	float pool = smoothstep(0.40, 0.60, texture(ice, w.xz * 0.13).r * 0.7 + texture(ice, w.xz * 0.41 + 0.3).r * 0.3);
	float film = 0.28 + 0.72 * pool;
	vec2 rip = vec2(texture(ice, w.xz * 0.9 + vec2(TIME * 0.012, 0.0)).r, texture(ice, w.xz * 0.9 + vec2(0.4, TIME * 0.014)).r) - 0.5;
	vec2 grit = vec2(texture(ice, w.xz * 4.3).r, texture(ice, w.xz * 4.3 + 0.5).r) - 0.5;
	vec3 n = normalize(vec3((rip * 0.10 + grit * mix(0.34, 0.05, pool)), 1.0).xzy);
	vec3 v = normalize(w - eye);
	vec3 r = reflect(v, n);
	r.y = max(r.y, 0.02);
	float f = 0.05 + 0.95 * pow(1.0 - clamp(dot(-v, n), 0.0, 1.0), 4.0);
	vec3 sum = vec3(0.0);
	for (int i = 0; i < 9; i++) {
		vec3 p = at[i].xyz;
		vec2 to = normalize(eye.xz - p.xz);
		float d = dot(r.xz, to);
		float k = dot(p.xz - w.xz, to) / (abs(d) < 0.0001 ? 0.0001 : d);
		if (k <= 0.0 || k > 14.0) { continue; }
		vec3 hit = w + r * k;
		vec2 o = vec2(dot(hit.xz - p.xz, vec2(to.y, -to.x)), hit.y - p.y);
		float b = size[i].z + k * mix(0.10, 0.02, pool);
		vec2 in_ = smoothstep(size[i].xy + b, max(size[i].xy - b, vec2(0.0)), abs(o));
		sum += col[i] * in_.x * in_.y * at[i].w;
	}
	ALBEDO = sum * f * film * 1.5;
}"

func _floor() -> void:
	_wet = CineKit.shader_mat(WET, {"ice": _ice(0)})
	var q := PlaneMesh.new()
	q.size = Vector2(10.1, 9.7)
	var n := MeshInstance3D.new()
	n.mesh = q
	n.position = Vector3(X, WET_Y, -2.55)
	n.material_override = _wet
	add_child(_quiet(n))
	_glows()


## What there is to see in the water just now.
func _glows() -> void:
	var red := Vector3(1.0, 0.22, 0.12)
	var green := Vector3(0.12, 0.95, 0.46)
	var list := [[Vector3(X - 1.5, 1.38, ZF), Vector3(1.05, 1.2, 0.05), red, 0.34 if (_shields[0] as Node3D).visible else 0.0],
		[Vector3(X + 1.1, 1.38, ZF), Vector3(1.05, 1.2, 0.05), red, 0.34], [Vector3(X + 3.7, 1.38, ZF), Vector3(1.05, 1.2, 0.05), red, 0.34],
		[Vector3(X - 3.35, 1.75, -2.75), Vector3(0.62, 1.15, 0.08), green, 1.0], [Vector3(X - 3.75, 1.75, -5.0), Vector3(0.62, 1.15, 0.08), green, 0.9],
		[Vector3(X + 4.1, 1.75, -2.6), Vector3(0.62, 1.15, 0.08), green, 1.0],
		[_lamp_a.transform * Vector3(0, -1.25, 0), Vector3(0.14, 0.05, 0.16), Vector3(0.85, 1.0, 0.92), 7.0 * _lit],
		[Vector3(X + 1.92, 2.05, -2.72), Vector3(0.45, 0.62, 0.05), green.lerp(red, _hurt), 0.35 + 0.35 * _fill],
		[Vector3(X - 4.6, 2.55, -1.55), Vector3(0.45, 0.2, 0.08), Vector3(0.7, 0.85, 1.0), 2.4 * _zap]]
	var at := []
	var size := []
	var col := []
	for e in list:
		at.append(Vector4(e[0].x, e[0].y, e[0].z, e[3]))
		size.append(Vector4(e[1].x, e[1].y, e[1].z, 0))
		col.append(e[2])
	_wet.set_shader_parameter("at", at)
	_wet.set_shader_parameter("size", size)
	_wet.set_shader_parameter("col", col)


# ---------------------------------------------------------------- what's done to you

## Your eyes shut for a moment, and what's changed meanwhile has changed.
func _blink(then: Callable, shut := 0.16, dark := 0.22, open := 0.34) -> void:
	goes("lids", 1.0, shut)
	later(shut + 0.04, then)
	later(shut + dark, func(): goes("lids", 0.0, open))


func _wake() -> void:
	noise("med_monitor", Vector3(X + 1.9, 1.7, -2.7), -8.0)
	goes("lids", 0.55, 0.9)
	later(0.9, func(): goes("lids", 1.0, 0.35))
	later(1.45, func(): goes("lids", 0.0, 0.8))
	goes("soft", 0.0, 4.4)
	goes("dizzy", 0.3, 6.0)
	later(2.1, func():
		head_quick = 1.7
		head_roll = -0.03
		_look_at("droid"))


## The same questions, day after day: each time you open your eyes they stand
## somewhere else.
func _days() -> void:
	later(0.9, _blink.bind(func():
		stage.put("droid", "ask2")
		_swing_v = Vector2(0.6, -0.2)
		head_roll = 0.10
		_look_at("droid")
		head_cut()
		_patrol_at(0.75)))
	later(3.1, _blink.bind(func():
		stage.put("droid", "ask3")
		if stage.men.has("prof"):
			stage.run("pose", ["prof", "off"])
			stage.put("prof", "watch")
		# (the one in the first cell is gone)
		_middle.visible = false
		(_shields[0] as Node3D).visible = false
		_swing_v = Vector2(-0.4, 0.5)
		head_roll = -0.07
		_look_at("droid")
		head_cut()
		_patrol_at(0.2), 0.2, 0.3))


func _hold_up() -> void:
	head_quick = 2.6
	head_roll = 0.0
	var e := _eye()
	var f := Vector3(0, -0.02, -1)
	_arms[0].face = Vector3(0.12, 0.25, 1)
	_arm_to(0, e + f * 0.62 + Vector3(0.16, 0.20, 0), Vector3(-0.42, -0.86, 0.12), 3.4)
	later(0.75, func():
		_see_chip = true
		_arm_to(0, e + f * 0.30, Vector3(-0.30, -0.92, 0.10), 3.6, false))
	later(1.3, func():
		goes("zoom", 0.27, 1.7)
		goes("soft", 0.016, 1.2)
		keen_r = 0.17
		keen = func() -> Vector3: return _chip.global_position + Vector3(0, -0.008, 0))
	later(2.0, func(): noise("scanner_open", null, -8.0))


func _reads() -> void:
	goes("zoom", 1.0, 1.1)
	goes("soft", 0.0, 0.9)
	keen = Callable()
	_see_chip = false
	var e := _eye()
	_arm_to(0, e + Vector3(0.42, 0.26, -0.72), Vector3(-0.35, -0.9, 0.1), 2.0)
	_arm_to(1, e + Vector3(-0.10, 0.10, -0.62), Vector3(0.25, -0.42, 0.85), 2.4)
	head_see = e + Vector3(-0.1, 0.05, -2)
	later(1.1, func():
		_scan_t = 0.0
		noise("scan_sweep", null, -12.0))
	later(2.5, func():
		head_quick = 2.2
		head_see = Vector3(X + 1.75, 1.95, -2.7)
		goes("_fill", 1.0, 5.5)
		noise("cockpit_on", Vector3(X + 1.9, 1.8, -2.7), -6.0, 1.2))
	later(3.2, func(): goes("zoom", 0.72, 3.0))


func _tips() -> void:
	goes("zoom", 1.0, 1.4)
	_tilt_to = 58.0
	noise("ramp_move", null, -3.0, 1.2)
	_over_to = 1.0
	later(0.8, func(): noise("cockpit_on", null, -6.0, 0.8))
	head_quick = 1.8
	head_see = Vector3(X + 0.10, 2.72, -1.05)
	breath_every = 1.9
	breath_deep = 2.0
	dizzy = 0.35
	later(1.0, func(): _jaw_to = 1.0)
	_arm_to(1, Vector3(X - 0.42, 2.20, -0.32), Vector3(0.35, -0.75, 0.55), 1.7, false)
	_arm_to(0, Vector3(X + 0.42, 2.25, -0.40), Vector3(-0.35, -0.75, 0.55), 1.7, false)
	later(3.0, func():
		_arm_to(0, _eye() + Vector3(0.05, 0.36, -0.20), Vector3(-0.15, -0.75, 0.65), 1.5))
	later(4.6, func(): _arm_to(1, _eye() + Vector3(-0.13, 0.25, -0.10), Vector3(0.10, -0.80, 0.60), 1.6))


func _hurts() -> void:
	_hurt = 1.0
	goes("_hurt", 0.25, 5.0)
	twice = 1.0
	goes("twice", 0.12, 5.0)
	soft = 0.03
	goes("soft", 0.0, 4.0)
	edge = 0.9
	goes("edge", 0.2, 5.0)
	dizzy = 2.2
	goes("dizzy", 0.7, 5.0)
	_jolt = 1.0
	_dip = 1.0
	breath_every = 1.1
	breath_deep = 2.6
	head_roll = -0.16
	later(0.5, func():
		_jolt = 0.8
		head_roll = 0.10)
	later(3.0, func():
		breath_every = 2.2
		head_roll = 0.0)


## Before it was you: the first cell's empty, and it comes through the wall.
func _through_wall() -> void:
	(_shields[0] as Node3D).visible = false
	_middle.visible = false
	_jaw_to = 0.0
	_arm_to(0, Vector3(X + 0.55, 2.35, -0.55), Vector3(-0.35, -0.8, 0.45), 1.8)
	_arm_to(1, Vector3(X - 0.75, 2.45, -0.75), Vector3(0.35, -0.8, 0.45), 1.8, false)
	_over_to = 0.25
	_tilt_to = 34.0
	head_quick = 1.7
	head_see = Vector3(X - 4.2, 2.3, -2.2)
	head_roll = 0.05
	for s in [[0.9, 1.0], [1.15, 0.6], [2.2, 1.0], [2.5, 0.8], [2.62, 0.5], [3.9, 1.0], [4.05, 0.7], [4.4, 0.9]]:
		later(s[0], func():
			_zap = s[1]
			_dip = maxf(_dip, 0.8 * s[1])
			noise("chip_pain" if s[1] >= 1.0 else "sparks", Vector3(X - 5.5, 2.5, -1.5), -5.0, 0.62, 5.0))
	later(2.9, func():
		head_see = Vector3(X - 1.5, 1.0, ZF)
		goes("zoom", 0.7, 2.0))
	later(4.8, func():
		head_see = _eye() + Vector3(0.1, 0.1, -3.0)
		goes("zoom", 1.0, 1.2))


func _goes_in() -> void:
	_tilt_to = 60.0
	_over_to = 1.0
	_jaw_to = 1.0
	noise("ramp_move", null, -4.0, 1.25)
	head_quick = 2.0
	head_see = Vector3(X + 0.12, 2.78, -1.05)
	breath_every = 1.7
	breath_deep = 2.2
	_fill = 0.35
	goes("_fill", 1.0, 9.0)
	later(0.5, func():
		_arm_to(0, _eye() + Vector3(0.10, 0.33, -0.16), Vector3(0.05, -0.80, 0.60), 1.9)
		_arm_to(1, _eye() + Vector3(-0.17, 0.27, -0.17), Vector3(0.05, -0.82, 0.55), 1.8, false))
	later(2.0, func():
		# down to your temple: from there on you only feel it
		_arm_to(0, _eye() + Vector3(0.135, 0.075, -0.075), Vector3(-0.28, -0.80, 0.52), 1.7)
		_arm_to(1, _eye() + Vector3(-0.140, 0.085, -0.070), Vector3(0.28, -0.78, 0.55), 1.5))
	later(3.2, func():
		_work = 1.0
		_arms[0].shiver = 1.0
		_arms[1].shiver = 0.7
		goes("twice", 0.45, 2.0)
		goes("edge", 0.38, 3.0)
		_whine = noise("hull_whine", null, -14.0))
	later(4.4, func(): _jolt = 0.7)
	later(5.6, func():
		_jolt = 0.9
		_hurt = 0.7
		goes("_hurt", 0.0, 2.0)
		noise("chip_pain", null, -9.0, 0.8))
	later(7.6, func(): _work = 0.0)


func _goes_quiet() -> void:
	_work = 0.0
	if _whine != null and is_instance_valid(_whine):
		_whine.create_tween().tween_property(_whine, "volume_db", -60.0, 0.5)
	_jaw_to = 0.0
	_arm_home(0)
	_arm_home(1)
	goes("twice", 0.0, 3.0)
	goes("edge", 0.5, 5.0)
	_hurt = 0.0
	goes("_fill", 0.0, 2.5)
	breath_every = 4.6
	breath_deep = 1.2
	head_quick = 1.2
	head_roll = 0.14
	head_see = Vector3(X + 0.3, 3.0, -1.6)
	later(1.2, func():
		_over_to = 0.0
		noise("armour_swap", null, -6.0, 0.7))
	later(1.8, func(): goes("lids", 0.6, 1.0))
	later(2.9, func(): goes("lids", 0.25, 0.7))
	later(3.8, func(): goes("lids", 1.0, 1.4))


func _patrol_at(k: float) -> void:
	var w: Dictionary = walkers["round"]
	var d: Node3D = w.rig
	d.position.x = lerpf(X - 2.4, X + 2.6, k)


# ---------------------------------------------------------------- a frame

func _life(delta: float) -> void:
	if _calm:
		_walk_life(delta)
		return
	if _taken:
		_deck_life(delta)
		return
	# the table, and you with it
	var was := _tilt
	_tilt = move_toward(_tilt, _tilt_to, delta * 15.0 * clampf(absf(_tilt_to - _tilt) / 6.0, 0.15, 1.0))
	if was != _tilt:
		_tab.rotation_degrees.x = -_tilt
	head_at = _eye()
	_jaw = move_toward(_jaw, _jaw_to, delta * (0.8 if _jaw_to > _jaw else 2.4))
	for j in _jaws:
		var n: Node3D = j[0]
		# (out of the way they're behind you)
		var u := smoothstep(0.0, 1.0, _jaw)
		n.position = Vector3(float(j[1]) * lerpf(0.36, 0.112, u), EYE.y + 0.02, EYE.z + lerpf(-0.42, 0.055, minf(1.0, u * 1.5)))
	for a in _arms:
		_arm_moves(a, delta)
	_chip.rotation.y = 0.45 * sin(t * 0.8)
	if _see_chip:
		head_see = _chip.global_position + Vector3(0, -0.012, 0)
	_chip_l.visible = _see_chip
	_chip_l.position = _pos + Vector3(-0.16, 0.13, -0.08)
	_chip_led.set_shader_parameter("power", 3.0 * float(fmod(t, 0.9) < 0.45))
	# the lamp swings
	_swing_v += (-_swing * 5.2 - _swing_v * 0.05) * delta
	_swing += _swing_v * delta
	if _swing.length() < 0.045:
		_swing_v *= 1.0 + 0.5 * delta
	_lamp_a.rotation = Vector3(_swing.y, 0, _swing.x)
	# the lights: when it's somebody's turn next door, they dip in here
	_dip = move_toward(_dip, 0.0, delta * 1.5)
	_zap = move_toward(_zap, 0.0, delta * 3.2)
	var hum := 0.97 + 0.03 * sin(t * 37.0)
	_lit = hum * (1.0 - 0.75 * _dip * (0.5 + 0.5 * signf(sin(t * 41.0) + sin(t * 27.0))))
	_lamp_l.light_energy = 9.5 * _lit * (1.0 - 0.45 * _over_on)
	_lamp_glass.set_shader_parameter("power", 3.0 * _lit)
	_cone.set_shader_parameter("power", _lit)
	_over_on = move_toward(_over_on, _over_to, delta * 1.8)
	_over.light_energy = 5.5 * _over_on * _lit
	_over.visible = _over_on > 0.01
	_over_glass.set_shader_parameter("power", 0.10 + 2.7 * _over_on * _lit)
	var z := _zap * (0.6 + 0.4 * sin(t * 90.0))
	_zap_l.light_energy = 7.0 * z
	_zap_l.visible = z > 0.01
	_vent.set_shader_parameter("power", 0.03 + 3.2 * z)
	_cell_l.light_energy = 1.7 * lerpf(1.0, _lit, 0.6)
	for m in _screens:
		m.set_shader_parameter("fill", clampf(_fill, 0.0, 1.0))
		m.set_shader_parameter("hurt", _hurt)
		m.set_shader_parameter("power", lerpf(1.0, _lit, 0.7))
	for v in _vats:
		var n: Node3D = v[0]
		var s: float = v[1]
		n.position.y = 0.05 * sin(t * 0.55 + s)
		n.rotation = Vector3(0.03 * sin(t * 0.4 + s), 0.16 * sin(t * 0.23 + s * 2.0), 0.02 * sin(t * 0.5 + s))
	_glows()
	_reads_on(delta)
	_patrol(delta)
	# sparks at your temple
	if _work > 0.0 and int(t * 30.0) % 5 == 0 and rng.randf() < 0.55:
		_spit()
	muffle(dull, dull * 0.4)


func _patrol(delta: float) -> void:
	var w: Dictionary = walkers["round"]
	var d: Node3D = w.rig
	var stop: float = w.get("stop", 0.0)
	if stop > 0.0:
		w["stop"] = stop - delta
	else:
		d.position.x += float(w.way) * 0.85 * delta
		if d.position.x * float(w.way) > (X + 2.2 if float(w.way) > 0.0 else -(X - 2.4)):
			w.way = -float(w.way)
			w["stop"] = 1.6
	d.rotation.y = lerp_angle(d.rotation.y, PI / 2.0 * float(w.way), 1.0 - exp(-3.0 * delta))


## A sheet of green light goes down over your face, and up again.
func _reads_on(delta: float) -> void:
	if _scan_t < 0.0:
		return
	_scan_t += delta
	var from: Vector3 = _arms[1].tip
	var u := sin(minf(_scan_t / 1.5, 1.0) * PI)
	var at := _eye() + Vector3(0, lerpf(0.30, -0.26, u), 0)
	var y := (from - at).normalized()
	var x := Vector3.RIGHT
	_scan.visible = _scan_t < 1.5
	_scan.transform = Transform3D(Basis(x * 1.4, y * from.distance_to(at) * 1.15, x.cross(y).normalized()), from)
	var over := exp(-pow((at.y - _eye().y) / 0.035, 2.0))
	wash = Color(0.18, 0.85, 0.42, 0.62 * over)
	if _scan_t > 1.6:
		_scan_t = -1.0
		_scan.visible = false
		wash.a = 0.0


## Sparks where you can only just see them.
func _spit() -> void:
	var s := 1.0 if rng.randf() < 0.6 else -1.0
	var at := _eye() + Vector3(s * 0.15, 0.10, -0.10)
	if _spitting == null:
		_spitting = BattleFx.new()
		add_child(_spitting)
	_spitting.sparks(at, Vector3(-s * 0.35, 0.65, -0.55), 5, Color("ffdca0"), 0.42)
	_spitting.flash(at, Color("bfe0ff"), 1.4, 0.9, 0.09)
	if rng.randf() < 0.35:
		noise("sparks", null, -9.0, 1.3)

var _spitting: BattleFx


func cue(what: String, args := []) -> bool:
	_find()
	if what in ["days", "chip", "read", "willing", "pain", "wall", "deep", "quiet"]:
		_settle()
	match what:
		"taken":
			_find_you()
		"walk":
			# (as long as it takes to say it)
			if stage != null and stage.me != null:
				stage.me.pace = PACE
		"door":
			_door_open()
		"wake":
			_wake()
		"days":
			_days()
		"chip":
			_hold_up()
		"read":
			_reads()
		"willing":
			_tips()
		"pain":
			_hurts()
		"wall":
			_through_wall()
		"deep":
			_goes_in()
		"quiet":
			_goes_quiet()
		_:
			return super(what, args)
	return true


func _look_at(word: String) -> void:
	if word == "":
		head_see = _eye() + Vector3(0, -0.02, -3)
	else:
		super(word)


# ---------------------------------------------------------------- before it: your own deck

var _alarm_l: OmniLight3D
var _alarm_m: ShaderMaterial
var _by: Array = []               # the droids that go past you: [rig's name in walkers, points, speed]
var _back_l: SpotLight3D
var _hangs: Array = []


## The corvette's own corridor after they've shot their way in: you're on the
## floor, and it's all on its side.
func _deck() -> void:
	sound = "room_hangar"
	sound_db = -14.0
	env.ambient_light_color = Color("4a5870")
	env.ambient_light_energy = 0.75
	env.background_color = Color("030407")
	env.fog_enabled = true
	env.fog_light_color = Color("2a2f3a")
	env.fog_density = 0.035
	rim = 0.55
	rim_col = Color("cfe4ff")
	var paint := Color("bcc4cc")
	hall("Hall_Door_End", Vector3(0, 0, -2.2), 0.0, paint, 0)
	hall("Hall_Light", Vector3(0, 0, -2.2 + M), 0.0, paint, 1)
	hall("Hall_NoLight", Vector3(0, 0, -5.3 - M * 0.5), 0.0, Color("8d959e"), 2)
	# (the deck, and the ledge the walls stand on, along both its sides)
	level(Vector2(-0.98, -14), Vector2(0.98, 18), 0.03)
	for x in [-1.0, 1.0]:
		level(Vector2(x * 0.98, -3.95), Vector2(x * 1.75, 18), 0.154)
	if _calm:
		_corvette(paint)
		return
	hall("Hall_End", Vector3(0, 0, -5.3 - M * 1.5), 0.0, Color("8d959e"), 2)
	hall("Hall_End", Vector3(0, 0, -2.2 + 2.0 * M), 180.0, paint, 1)
	for i in panes.size():
		panes[i].set_shader_parameter("power", [0.10, 0.25, 0.6][i])
	ShipKit.deck(self, "Platform_Metal2", Vector2(-2.4, -5.2), Vector2(2.4, 5.0), 0.03, "engine_deck")
	var dark := worn(Color("1b2024"), 1.2, 0.8, 0.5, 0.35, 0.0)
	var white := worn(Color("a9b0b6"), 1.6, 0.95, 0.55, 0.25, 0.2)
	# what's left of the door
	for e in [[Vector3(-1.70, 0.72, -3.5), Vector3(30, -88, 0)], [Vector3(1.22, 0.42, -4.35), Vector3(-66, 20, 8)], [Vector3(1.70, 0.72, -2.9), Vector3(30, 86, 0)]]:
		var b := box(Vector3(0.75, 1.3, 0.09), e[0], white, null, e[1])
		box(Vector3(0.55, 0.16, 0.10), Vector3(0, 0.2, 0), worn(Color("8a2418"), 1.0, 0.9, 0.6, 0.2, 0.0), b)
	for i in 16:
		# (it lies along the walls, on the ledges: they walk down the middle)
		var on := -1.0 if rng.randf() < 0.5 else 1.0
		var at := Vector3(on * rng.randf_range(1.08, 1.62), 0.175, rng.randf_range(-3.8, -0.3))
		box(Vector3(rng.randf_range(0.05, 0.28), rng.randf_range(0.02, 0.07), rng.randf_range(0.05, 0.2)), at, [white, dark][i % 2], null, Vector3(rng.randf_range(-14, 14), rng.randf_range(0, 180), rng.randf_range(-14, 14)))
	# a ceiling panel hanging by its cables
	var hang := Node3D.new()
	hang.position = Vector3(0.95, 3.5, -1.9)
	add_child(hang)
	box(Vector3(1.3, 0.06, 0.8), Vector3(0.1, -0.75, 0), white, hang, Vector3(8, 14, 38))
	cable([Vector3(0.5, 0, 0.2), Vector3(0.62, -0.2, 0.22), Vector3(0.48, -0.42, 0.2)], 0.014, dark, hang)
	cable([Vector3(-0.35, 0, -0.1), Vector3(-0.55, -0.7, -0.15), Vector3(-0.3, -1.3, 0.0), Vector3(-0.42, -1.75, 0.05)], 0.018, dark, hang)
	cable([Vector3(-0.5, 0, 0.2), Vector3(-0.35, -0.6, 0.3), Vector3(-0.62, -1.4, 0.25)], 0.012, dark, hang)
	_hangs.append(hang)
	sparks(Vector3(0.45, 2.1, -1.8), Vector3(-0.2, -1, 0.3), 1.6)
	fire(Vector3(-1.75, 0.05, -2.7), 0.75, 4.2, 2.6)
	fire(Vector3(1.6, 0.05, -4.3), 0.5, 3.0, 1.6)
	# light through the hole they've made, and the smoke it lies in
	_back_l = ShipKit.spot(self, Vector3(0.25, 2.9, -11.5), Vector3(-0.05, 0.4, -1.0), Color("cfe2ff"), 16.0, 26, 15, true)
	_back_l.spot_attenuation = 0.4
	_back_l.distance_fade_shadow = 30.0
	ShipKit.lamp(self, Vector3(0, 2.7, -8.2), Color("a9c8ff"), 2.6, 6.0, false)
	# (something's burning behind you, too)
	fire(Vector3(-1.55, 0.05, 1.7), 0.6, 4.6, 2.4)
	smoke(Vector3(0, 1.3, -6.0), 2.2, Color(0.62, 0.72, 0.86, 0.42), 18, Vector3(0.05, 0.08, 0.25), Vector3(1.0, 1.1, 1.2), 6.0)
	smoke(Vector3(0, 0.35, -3.0), 1.6, Color(0.5, 0.52, 0.58, 0.18), 10, Vector3(0.1, 0.05, 0.2), Vector3(1.8, 0.2, 1.8), 6.0)
	smoke(Vector3(0, 3.1, -2.0), 2.4, Color(0.20, 0.20, 0.23, 0.35), 10, Vector3(0.12, 0.02, 0.1), Vector3(1.8, 0.3, 2.6), 8.0)
	# the alarm
	_alarm_l = ShipKit.lamp(self, Vector3(-1.9, 2.9, -0.4), Color("ff2a14"), 0.0, 6.5, false)
	_alarm_m = CineKit.shader_mat(PANE, {"glow": Vector3(1.0, 0.13, 0.06), "power": 0.1})
	_quiet(box(Vector3(0.10, 0.14, 0.42), Vector3(-2.18, 2.95, -0.4), _alarm_m))
	# they come in through the smoke
	for e in [["one", Vector3(0.40, 0, -6.4), 0.0, "security"], ["two", Vector3(-0.48, 0, -7.4), 0.0, "security"], ["three", Vector3(0.45, 0, -8.6), 0.0, "security"]]:
		var d := droid("", "b1", Transform3D(Basis.IDENTITY, e[1]), e[3])
		walkers[e[0]] = {"rig": d, "was": d.position, "yaw": 0.0, "speed": 0.0, "turn": 0.0, "steps": 0.0, "kind": "b1"}
	droid("droid", "tactical", mark("far", Vector3(-0.05, 0, -10.0), 0.0))
	mark("near", Vector3(0.10, 0, -2.6), 0.0)
	mark("over", Vector3(-0.12, 0, -1.28), -3.0)
	mark("you", Vector3(-0.35, 0, 0.72), 180.0)
	mark("eyes", Vector3(-0.35, 0.24, 0.72), 180.0)
	start = "you"
	head_at = Vector3(-0.35, 0.215, 0.72)
	head_see = Vector3(-0.05, 0.62, -5.0)
	head_roll = 0.52
	lids = 1.0
	soft = 0.020
	twice = 0.5
	edge = 0.7
	dull = 0.75
	dizzy = 1.4
	breath_every = 2.0
	breath_deep = 1.6
	camera("room", Vector3(1.6, 2.7, 1.6), Vector3(-0.3, 0.7, -3.0), 60.0)


func _find_you() -> void:
	goes("lids", 0.35, 0.7)
	later(0.7, func(): goes("lids", 0.9, 0.3))
	later(1.1, func(): goes("lids", 0.12, 0.6))
	goes("soft", 0.0, 4.0)
	goes("twice", 0.0, 3.6)
	goes("edge", 0.35, 4.5)
	goes("dull", 0.12, 4.2)
	_by = [["one", [Vector3(0.52, 0, -2.6), Vector3(0.42, 0, 0.3), Vector3(0.5, 0, 3.4)], 1.7], ["two", [Vector3(-0.52, 0, -4.4), Vector3(-0.72, 0, -2.7)], 1.45], ["three", [Vector3(0.50, 0, -4.4), Vector3(0.74, 0, -2.2)], 1.45]]
	later(0.8, func(): stage.walk("droid", ["near", "over"]))
	# a boot goes down next to your face
	later(3.0, func(): _jolt = 0.35)
	later(3.6, func():
		head_quick = 1.6
		head_see = Vector3(-0.10, 1.45, -1.3)
		head_roll = 0.34)
	later(6.2, func(): done.emit("taken"))


func _deck_life(delta: float) -> void:
	burn(delta)
	for e in _by.duplicate():
		var w: Dictionary = walkers[e[0]]
		var d: Node3D = w.rig
		var pts: Array = e[1]
		var to: Vector3 = pts[0] - d.position
		to.y = 0.0
		if to.length() < 0.12:
			pts.pop_front()
			if pts.is_empty():
				_by.erase(e)
				w["aims"] = true
				w["clip"] = "idle_aiming"
				if d.body != null:
					d.body.aim_at = head_at
			continue
		d.position += to.normalized() * float(e[2]) * delta
		d.rotation.y = lerp_angle(d.rotation.y, atan2(to.x, to.z), 1.0 - exp(-5.0 * delta))
	for w in ["two", "three"]:
		if walkers[w].get("aims", false):
			var d: Node3D = walkers[w].rig
			d.rotation.y = lerp_angle(d.rotation.y, atan2(head_at.x - d.position.x, head_at.z - d.position.z), 1.0 - exp(-4.0 * delta))
	var b := pow(maxf(0.0, sin(t * 4.4)), 2.0)
	_alarm_l.light_energy = 4.2 * b
	_alarm_l.visible = b > 0.01
	_alarm_m.set_shader_parameter("power", 0.1 + 3.0 * b)
	for h in _hangs:
		(h as Node3D).rotation = Vector3(sin(t * 1.3) * 0.02, 0, cos(t * 1.1) * 0.03)
	_back_l.light_energy = 16.0 * (0.94 + 0.06 * sin(t * 17.0))
	muffle(dull, dull * 0.4)


# ---------------------------------------------------------------- and before that: two stars on your collar

const START_Z := 11.6
const STOP_Z := -1.95
const PACE := 1.08                # m/s: an officer who isn't in a hurry

var _leaves: Array = []           # [the leaf, where it goes]
var _open := -1.0
var _bridge_l: OmniLight3D


func _corvette(paint: Color) -> void:
	sound = "room_hangar"
	sound_db = -10.0
	env.ambient_light_color = Color("6f86ad")
	env.ambient_light_energy = 0.55
	env.fog_light_color = Color("3d4c66")
	env.fog_density = 0.014
	hall("Hall_NoLight_Window", Vector3(0, 0, -2.2 + 2.0 * M), 0.0, paint, 1)
	hall("Hall_Light", Vector3(0, 0, -2.2 + 3.0 * M), 0.0, paint, 1)
	hall("Hall_End", Vector3(0, 0, -2.2 + 4.0 * M), 180.0, paint, 1)
	for i in panes.size():
		panes[i].set_shader_parameter("glow", Vector3(0.86, 0.94, 1.0))
		panes[i].set_shader_parameter("power", [1.5, 2.2, 0.7][i])
	ShipKit.deck(self, "Platform_Metal2", Vector2(-2.4, -5.2), Vector2(2.4, 14.8), 0.03, "engine_deck")
	var red := worn(Color("7d1f18"), 1.4, 0.6, 0.5, 0.15, 0.1)
	var grey := worn(Color("68727d"), 1.2, 0.7, 0.5, 0.3, 0.2)
	# her red stripe, all the way down both sides
	for k in [0, 1, 3]:
		for x in [-1.0, 1.0]:
			box(Vector3(0.03, 0.17, M - 0.5), Vector3(x * 2.27, 1.62, -2.2 + k * M + (0.3 if k == 0 else 0.0)), red)
	box(Vector3(0.03, 0.17, M - 0.5), Vector3(-2.27, 1.62, -2.2 + 2.0 * M), red)
	# the door to the bridge
	for e in [["Door_Small_Top", 5.9], ["Door_Small_Bottom", -1.0]]:
		_leaves.append([hall(e[0], Vector3(0, 0, -2.2 - 4.5 * K), 0.0, Color("8f99a4"), 0), float(e[1]) * K])
	# light from above, two metres apart, and what comes in through the window
	for i in 4:
		var l := ShipKit.spot(self, Vector3(0, 3.55, -2.6 + i * 4.4), Vector3(0, 0, -2.7 + i * 4.4), Color("eef4ff"), 6.0, 56, 6.5, i == 1 or i == 0)
		l.spot_attenuation = 0.7
	ShipKit.lamp(self, Vector3(2.5, 2.4, -2.2 + 2.0 * M), Color("5f9cff"), 4.2, 5.5, false)
	_bridge_l = ShipKit.lamp(self, Vector3(0, 2.2, -9.4), Color("7fb2ff"), 5.0, 7.5, false)
	_bridge()
	var q := QuadMesh.new()
	q.size = Vector2(9.0, 5.0)
	var sky := MeshInstance3D.new()
	sky.mesh = q
	sky.position = Vector3(4.6, 2.6, -2.2 + 2.0 * M)
	sky.rotation_degrees.y = -90
	sky.material_override = CineKit.shader_mat("
shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
uniform sampler2D ice : repeat_enable, filter_linear_mipmap;
float h(float n) { return fract(sin(n * 91.345) * 47453.5453); }
void fragment() {
	// a jump, seen from the side: it all goes by in lines
	vec3 c = vec3(0.02, 0.07, 0.22);
	c += vec3(0.05, 0.16, 0.42) * texture(ice, vec2(UV.x * 0.35 - TIME * 0.9, UV.y * 1.1)).r;
	for (int i = 0; i < 3; i++) {
		float fi = float(i);
		float n = 34.0 + fi * 27.0;
		float row = floor(UV.y * n + fi * 0.37);
		float along = fract(UV.x * (0.35 + 0.3 * h(row + fi * 9.0)) - TIME * (1.6 + 1.7 * h(row * 1.7 + fi)) + h(row * 3.1));
		float on = step(0.45, h(row * 5.3 + fi * 2.0));
		float across = 1.0 - abs(fract(UV.y * n + fi * 0.37) * 2.0 - 1.0);
		c += vec3(0.45, 0.68, 1.0) * on * smoothstep(0.35, 1.0, along) * smoothstep(1.0, 0.985, along) * across * across * (0.9 - 0.2 * fi);
	}
	ALBEDO = c;
}", {"ice": _ice(0)})
	add_child(_quiet(sky))
	# a rail under the window, boxes on the other side, pipes along the ceiling
	# (as high and as far from him as the forearms he leans on it with)
	rod(Vector3(1.80, 1.065, 5.9), Vector3(1.80, 1.065, 9.6), 0.028, grey)
	for z in [5.95, 7.7, 9.55]:
		rod(Vector3(1.80, 1.065, z), Vector3(2.06, 0.90, z), 0.02, grey)
	for x in [-1.75, 1.75]:
		rod(Vector3(x, 3.42, 14.8), Vector3(x, 3.42, -4.7), 0.05, grey)
	ShipKit.prop(self, "crate", "Crate", Vector3(-1.36, 0.154, 3.1), 0.05, Color("aeb6be"), 0.62)
	ShipKit.prop(self, "case", "Case", Vector3(-1.36, 0.154, 4.1), 1.62, Color("aeb6be"), 0.72)
	ShipKit.control(self, Vector3(1.28, 1.35, -4.55), 0.0, Color("6d7680"), Color("7fd0ff"), 0, 2.0)
	mark("door_l", Vector3(-1.36, 0, -3.3), 16.0)
	mark("door_r", Vector3(1.36, 0, -3.3), -16.0)
	mark("window", Vector3(1.38, 0, 6.9), 90.0)
	mark("pads", Vector3(-0.35, 0, -2.4), 0.0)
	mark("round", Vector3(0.36, 0, 1.4), 0.0)          # (past the man at the crates and by you on the other side:
	mark("aside", Vector3(0.88, 0, 4.3), 0.0)          # on his side the two of them looked like one with two heads)
	mark("past", Vector3(0.12, 0, 14.0), 0.0)
	mark("crates", Vector3(-0.74, 0, 2.25), 40.0)
	mark("you", Vector3(0.42, 0, START_Z), 180.0)
	mark("bridge", Vector3(0.05, 0, STOP_Z), 180.0)
	start = "you"
	var was := LiveStage.dressed("hc_you", VnBust.look_of("hc_you"))      # (in your own armour, still)
	add_child(was)
	men["you"] = was
	# On your own two feet, from your own eyes or from the corner (V works here:
	# it's where you learn that it does).
	walls = [[Vector2(1, 0), 1.62], [Vector2(-1, 0), 1.62], [Vector2(0, 1), START_Z + 0.6], [Vector2(0, -1), -STOP_Z + 0.28]]
	solid(Vector3(-1.36, 0, 3.1), Vector3(0.7, 1.0, 0.7))
	solid(Vector3(-1.36, 0, 4.1), Vector3(0.6, 1.0, 0.9))
	camera("aft", Vector3(-1.72, 2.95, 4.9), "you", 62.0, AABB(Vector3(-3, -1, 6.3), Vector3(6, 6, 9)))
	camera("fore", Vector3(1.72, 2.95, 7.3), "you", 58.0, AABB(Vector3(-3, -1, -6), Vector3(6, 6, 12.3)))


## Her bridge, as far as you see it through the door: two men at the controls,
## and where she's going.
func _bridge() -> void:
	var dark := worn(Color("20272f"), 1.2, 0.6, 0.5, 0.4, 0.1)
	var q := QuadMesh.new()
	q.size = Vector2(7.0, 5.0)
	var ahead := MeshInstance3D.new()
	ahead.mesh = q
	ahead.position = Vector3(0, 2.3, -11.6)
	ahead.material_override = CineKit.shader_mat("
shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
uniform sampler2D ice : repeat_enable, filter_linear_mipmap;
float h(float n) { return fract(sin(n * 91.345) * 47453.5453); }
void fragment() {
	// the same jump, seen from the front: a throat of light
	vec2 p = (UV - 0.5) * vec2(1.4, 1.0);
	float r = length(p) + 0.0001;
	float a = atan(p.y, p.x) / 6.2832 + 0.5;
	float deep = 0.09 / r;
	vec3 c = vec3(0.02, 0.08, 0.26) + vec3(0.06, 0.20, 0.55) * texture(ice, vec2(a * 2.0 + deep * 0.2, deep - TIME * 0.8)).r;
	for (int i = 0; i < 2; i++) {
		float n = 70.0 + float(i) * 47.0;
		float row = floor(a * n);
		float across = 1.0 - abs(fract(a * n) * 2.0 - 1.0);
		float along = fract(deep * 0.35 + TIME * (1.3 + h(row)) + h(row * 3.1));
		c += vec3(0.5, 0.72, 1.0) * step(0.4, h(row * 5.3)) * smoothstep(0.5, 1.0, along) * across * across * smoothstep(0.02, 0.2, r);
	}
	c += vec3(0.65, 0.85, 1.0) * exp(-r * 13.0) * 1.6;
	ALBEDO = c;
}", {"ice": _ice(0)})
	add_child(_quiet(ahead))
	for x in [-1.05, 1.05]:
		box(Vector3(0.14, 4.4, 0.2), Vector3(x, 2.0, -10.35), dark, null, Vector3(0, 0, x * 9.0))
	box(Vector3(5.2, 1.0, 0.5), Vector3(0, 0.45, -10.2), dark, null, Vector3(-14, 0, 0))
	box(Vector3(5.2, 0.7, 0.3), Vector3(0, 3.85, -10.3), dark)
	var keys := CineKit.shader_mat(PANE, {"glow": Vector3(1.0, 0.66, 0.32), "power": 1.1})
	for i in 14:
		_quiet(box(Vector3(0.07, 0.03, 0.02), Vector3(-1.5 + (i % 7) * 0.5, 0.92 + (i / 7) * 0.07, -9.93 - (i / 7) * 0.02), keys))
	for x in [-0.74, 0.74]:
		# (turned in a little to each other: from the door you see more of them than two headrests)
		var seat := Node3D.new()
		seat.position = Vector3(x, 0, -8.75)
		seat.rotation.y = PI + signf(x) * 0.42
		add_child(seat)
		ShipKit.prop(seat, "seat", "Seat", Vector3(0, -0.10, 0), 0.0, Color("8a929a"))
		var look := TrooperRig.look_for(LiveStage.nobody("pilot%d" % int(x > 0.0), ["trooper", "unassigned"]))
		var man := TrooperRig.create(1.8, Color.WHITE, look, false)
		man.anim_set = "hub"
		man.anim = "shuttle/pilot_idle" if x > 0.0 else "shuttle/pilot_switches"
		seat.add_child(man)
		man.position = Vector3(0, 0.02, -0.35)      # (his back against the seat's)
		LiveStage.show_up(man)


func _door_open() -> void:
	_open = 0.0
	noise("door_ram", Vector3(0, 1.5, -5.0), -5.0, 1.1)


func _walk_life(delta: float) -> void:
	if _open >= 0.0:
		_open += delta
		var u := smoothstep(0.0, 1.0, _open / 0.9)
		for e in _leaves:
			(e[0] as Node3D).position.y = float(e[1]) * u
		_bridge_l.light_energy = 5.0 + 4.0 * u
	muffle(0.0, 0.0)
