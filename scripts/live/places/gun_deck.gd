extends LiveSet
## Number four gun, port side, aboard a Venator: where Hunker was a corporal when
## she was hit and the guns caught fire.
##
##   [place gun_deck]          years ago, before and after the hit (story/side/hunker_fire.txt)
##   [place gun_deck later]    today: a new gun, new paint, nobody aboard (emberwake_won.txt)
##
##   [do alarm on|off]         the deck goes red
##   [do fire]                 the gun speaks and jumps back
##   [do shields flicker|off]  the blue over the ports blinks; dies
##   [do hit]                  what comes in
##   [do blaze]                from then on: the gun burns, the lamps are out, the rack is down
##   [do roll]                 four fuel cells roll for the fire; [do stop] the bar in the deck comes up and holds them
##   [do burn ID on|off]       he's on fire
##   [do limp ID]              he lies where he is, and can't get up
##   [do hold ID ID]           the first takes the second under the arms
##   [do drag ID ID]           and pulls him out through the door   [wait_cue drag]
##   [do hose on|off]          whoever is called gun4 has the hose, on the two of them
##   [do moustache ID on|off]  Handlebar.   [do burnt ID]  what's left of it
##   [do sits ID]              on the deck, his arms on his knees, and he stays like that
##   [do feel ID on|off]       his fingers go to where it was
##   [do tin]                  a tin on the loading tray.   [do panel] a hatch in the wall, open
##
## The bow is -z and port is -x: the guns look out to the left, the corridor is
## on the right, behind the wall. Three guns stand in a row; the middle one is
## number four.

const Bridge := preload("res://scripts/live/places/venator_bridge.gd")

const OUT := -4.6                       # the hull's side
const IN := 4.2                         # the wall to the corridor
const FAR := 7.3                        # the corridor's own far wall
const LONG := 9.6                       # half as long as the deck
const HIGH := 4.7
const HALL := 2.95                      # the corridor's ceiling
const GUNS := [-6.5, 0.0, 6.5]
const PORT := [1.95, 0.55, 3.55]         # a gun port: half as wide, its sill, its top
const BORE := 1.62                      # the barrel's middle
const DOOR := [-5.2, 0.95, 2.45]          # the door: where, half as wide, how high
const RACK_Z := 3.9
const CELL_R := 0.17
const BAR_X := -0.35                    # the bar that comes up out of the deck

const FIELD := "
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float power = 1.0;
uniform float wide = 3.9;
uniform float high = 3.0;
void fragment() {
	vec2 u = UV - 0.5;
	vec2 m = u * vec2(wide, high);
	float edge = max(abs(u.x), abs(u.y)) * 2.0;
	float rip = sin(length(m - vec2(0.6, 0.2)) * 7.0 - TIME * 2.6) * 0.5 + 0.5;
	float hex = smoothstep(0.86, 1.0, abs(sin(m.x * 9.0 + m.y * 5.2)) * abs(sin(m.x * 9.0 - m.y * 5.2)));
	float k = 0.10 + 0.55 * pow(edge, 7.0) + 0.05 * rip + 0.10 * hex;
	ALBEDO = vec3(0.16, 0.50, 1.0) * k * power;
}"

const SITS := "life/on_floor"

var later := false
var blazing := false
var _stage: LiveStage
var _slides: Array = []                 # each gun's barrel and breech, that jump back
var _kick := -1.0
var _bolts: Array = []                  # [node, seconds]
var _flash: OmniLight3D
var _fields: Array[ShaderMaterial] = []
var _board: Array                        # the row of lamps over each port: the shields
var _shield := 1.0                      # how much of them there is
var _shield_how := "on"
var _shield_t := 0.0
var _glow: OmniLight3D                  # what they throw into the room
var _day := 1.0
var _red := 0.0
var _want_day := 1.0
var _want_red := 0.0
var _wreck: Node3D
var _whole: Node3D
var _gun4: Node3D
var _cells: Array = []                  # {n, x, z, v, stop}
var _rolling := false
var _bar: Node3D
var _bar_k := 0.0
var _barred := false
var _burning := {}                      # id -> [the man, two holders with their fires, how much]
var _drag: LiveDrag
var _sits: LiveMan                       # who sits on the deck after it
var _hose: CPUParticles3D
var _nozzle: Node3D
var _spray := false
var _tin: Node3D
var _hatch: Node3D
var _hatch_open := false
var _enemy: Node3D
var _shots := 1.5
var _far: Array = []


func _enter_tree() -> void:
	_stage = get_parent().get_parent() as LiveStage if get_parent() != null else null


func build(args: Array) -> void:
	later = "later" in args
	rng.seed = 4
	env.tonemap_exposure = 1.12 if not later else 1.3
	if not later:
		# (or the white armour under the lamps burns out)
		env.glow_hdr_threshold = 1.25
		env.glow_bloom = 0.0
	env.ambient_light_color = Color("52647e") if not later else Color("3c4a60")
	env.ambient_light_energy = 0.85 if not later else 0.7
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_light_color = Color("0b1018")
	env.fog_density = 0.008
	env.fog_sky_affect = 0.0
	rim = 0.45 if not later else 0.6
	sound = "room_reactor" if not later else "room_hall"
	sound_db = -12.0 if not later else -15.0
	_day = 1.0 if not later else 0.42
	_want_day = _day
	_outside()
	_shell()
	for i in GUNS.size():
		_gun(i)
	_rack()
	_lever()
	_corridor()
	_things()
	_lights()
	_wreckage()
	_plan()
	light_up(_day, _red)


# ---------------------------------------------------------------- outside

func _outside() -> void:
	CineKit.space_sky(env, "embers", 0.8, 60.0)
	env.ambient_light_color = Color("52647e") if not later else Color("3c4a60")
	var sun := DirectionalLight3D.new()
	add_child(sun)
	sun.look_at_from_position(Vector3(-0.4, 0.5, 0.8), Vector3.ZERO)
	sun.light_energy = 1.5
	sun.light_cull_mask = 1 << 18
	if later:
		return
	_enemy = CineKit.ship("recusant", 78.0, true, true)
	add_child(_enemy)
	_enemy.position = Vector3(-118, 9, -14)
	_enemy.rotation_degrees = Vector3(0, 168, 4)
	for m: MeshInstance3D in _enemy.find_children("*", "MeshInstance3D", true, false):
		m.layers = 1 << 18


# ---------------------------------------------------------------- the room

func _shell() -> void:
	var paint := Color("77828f") if not later else Color("828d99")
	var wall := HullPaint.room(paint, 9.0, 0.55, 0.6, 0.25, true)       # (bare slabs: plates and bolts on them)
	var dark := worn(Color("2a313a"), 1.8, 0.7, 0.5, 0.4, 0.1)
	var rib := worn(Color("4a5461"), 2.2, 0.8, 0.5, 0.35, 0.3)
	var deck := worn(Color("39424d"), 1.7, 0.85, 0.45, 0.45, 0.0)
	var plate := worn(Color("465160"), 1.3, 0.85, 0.42, 0.5, 0.0)
	# The deck and the ceiling, a piece for each gun: eight lamps reach a mesh.
	for i in 3:
		var z: float = GUNS[i]
		var h := Bridge.Heap.new()
		h.box(Vector3(IN - OUT, 0.2, 6.5), Vector3((IN + OUT) / 2.0, -0.1, z), deck)
		h.box(Vector3(2.1, 0.012, 6.44), Vector3(2.3, 0.004, z), plate)
		for k in 5:
			h.box(Vector3(IN - OUT - 0.5, 0.006, 0.02), Vector3(0, 0.004, z - 2.6 + k * 1.3), dark)
		h.box(Vector3(IN - OUT, 0.2, 6.5), Vector3((IN + OUT) / 2.0, HIGH + 0.1, z), dark)
		# beams overhead, across, and the rail the cells hang from when they come up
		for k in [-1.0, 1.0]:
			h.box(Vector3(IN - OUT, 0.34, 0.30), Vector3((IN + OUT) / 2.0, HIGH - 0.17, z + k * 2.7), rib)
			h.box(Vector3(0.42, HIGH, 0.34), Vector3(OUT + 0.2, HIGH / 2.0, z + k * 2.78), rib)
			h.box(Vector3(0.28, HIGH, 0.30), Vector3(IN - 0.12, HIGH / 2.0, z + k * 2.78), rib)
			h.box(Vector3(0.9, 0.24, 0.26), Vector3(OUT + 0.75, HIGH - 0.72, z + k * 2.78), rib, Vector3(0, 0, 42))
		for k in 3:
			h.pipe(Vector3(IN - 0.32 - k * 0.17, HIGH - 0.42 - 0.1 * (k % 2), z - 3.25), Vector3(IN - 0.32 - k * 0.17, HIGH - 0.42 - 0.1 * (k % 2), z + 3.25), 0.055 + 0.02 * (k % 2), rib if k != 1 else worn(Color("8a5a2a"), 0.8, 0.7, 0.55, 0.3, 0.0))
		h.lay(self)
		# the hull's side, round the port
		var o := Bridge.Heap.new()
		var side: float = (6.5 - 2.0 * PORT[0]) / 2.0
		for k in [-1.0, 1.0]:
			o.box(Vector3(0.5, HIGH, side), Vector3(OUT - 0.25, HIGH / 2.0, z + k * (PORT[0] + side / 2.0)), wall)
			o.box(Vector3(0.62, PORT[2] - PORT[1] + 0.3, 0.16), Vector3(OUT - 0.22, (PORT[2] + PORT[1]) / 2.0, z + k * (PORT[0] + 0.02)), dark)
			o.box(Vector3(0.05, 0.9, 0.7), Vector3(OUT + 0.02, 1.0, z + k * 2.42), dark)
		o.box(Vector3(0.5, PORT[1], 2.0 * PORT[0]), Vector3(OUT - 0.25, PORT[1] / 2.0, z), wall)
		o.box(Vector3(0.5, HIGH - PORT[2], 2.0 * PORT[0]), Vector3(OUT - 0.25, (HIGH + PORT[2]) / 2.0, z), wall)
		o.box(Vector3(0.62, 0.14, 2.0 * PORT[0] + 0.3), Vector3(OUT - 0.22, PORT[1], z), dark)
		o.box(Vector3(0.62, 0.14, 2.0 * PORT[0] + 0.3), Vector3(OUT - 0.22, PORT[2], z), dark)
		o.lay(self)
		box(Vector3(0.03, 0.12, 2.0 * PORT[0]), Vector3(OUT + 0.03, PORT[1] - 0.12, z), hazard(0.22))
		_port(z)
	# The wall to the corridor, in three pieces, with the door in it.
	var spans := [[-LONG, DOOR[0] - DOOR[1]], [DOOR[0] + DOOR[1], -0.9], [-0.9, 3.0], [3.0, LONG]]
	for s in spans:
		var w := Bridge.Heap.new()
		var long: float = s[1] - s[0]
		w.box(Vector3(0.3, HIGH, long), Vector3(IN + 0.15, HIGH / 2.0, (s[0] + s[1]) / 2.0), wall)
		w.box(Vector3(0.06, 0.34, long), Vector3(IN - 0.02, 0.17, (s[0] + s[1]) / 2.0), dark)
		var n := maxi(1, int(long / 1.6))
		for k in n:
			w.box(Vector3(0.05, 1.5, long / n - 0.24), Vector3(IN - 0.01, 2.75, s[0] + (k + 0.5) * long / n), rib)
		w.lay(self)
	var d := Bridge.Heap.new()
	d.box(Vector3(0.3, HIGH - DOOR[2], 2.0 * DOOR[1]), Vector3(IN + 0.15, (HIGH + DOOR[2]) / 2.0, DOOR[0]), wall)
	for k in [-1.0, 1.0]:
		d.box(Vector3(0.44, DOOR[2] + 0.12, 0.14), Vector3(IN + 0.15, (DOOR[2] + 0.12) / 2.0, DOOR[0] + k * (DOOR[1] + 0.03)), dark)
	d.box(Vector3(0.44, 0.16, 2.0 * DOOR[1] + 0.2), Vector3(IN + 0.15, DOOR[2] + 0.05, DOOR[0]), dark)
	# (and a sill: the two decks end at the wall, and you saw the stars between them)
	d.box(Vector3(0.46, 0.2, 2.0 * DOOR[1]), Vector3(IN + 0.15, -0.09, DOOR[0]), plate)
	d.box(Vector3(0.03, 0.07, 2.0 * DOOR[1]), Vector3(IN - 0.09, DOOR[2] + 0.05, DOOR[0]), hazard(0.18))
	# both ends
	for k in [-1.0, 1.0]:
		d.box(Vector3(IN - OUT + 0.8, HIGH, 0.3), Vector3((IN + OUT) / 2.0, HIGH / 2.0, k * (LONG + 0.15)), wall)
		var e := Bridge.Heap.new()
		_shut(e, Vector3(1.9, 0, k * LONG), -k, dark, rib, plate)
		e.lay(self)
	d.lay(self)
	sign_("4", Vector3(OUT + 0.02, 3.98, 0), 90.0, Color(0.72, 0.78, 0.86) * 0.8, 0.44)
	sign_("3", Vector3(OUT + 0.02, 3.98, GUNS[0]), 90.0, Color(0.72, 0.78, 0.86) * 0.8, 0.44)
	sign_("5", Vector3(OUT + 0.02, 3.98, GUNS[2]), 90.0, Color(0.72, 0.78, 0.86) * 0.8, 0.44)


## The way to the next deck, shut: two leaves in a frame. `on` = which way it faces along z.
func _shut(h: Bridge.Heap, at: Vector3, on: float, dark: Material, rib: Material, leaf: Material) -> void:
	h.box(Vector3(2.0, 2.5, 0.08), at + Vector3(0, 1.25, 0.02 * on), dark)
	for k in [-1.0, 1.0]:
		h.box(Vector3(0.2, 2.72, 0.24), at + Vector3(k * 1.1, 1.36, 0.1 * on), rib)
		h.box(Vector3(0.32, 0.26, 0.3), at + Vector3(k * 1.1, 0.13, 0.1 * on), dark)
		h.box(Vector3(0.972, 2.42, 0.06), at + Vector3(k * 0.499, 1.23, 0.08 * on), leaf)
		# (pressed panels, and a bar across that the bolts of the lock run in)
		for e in [[0.5, 0.62], [1.87, 0.74]]:
			h.box(Vector3(0.7, e[1], 0.03), at + Vector3(k * 0.52, e[0], 0.12 * on), leaf)
			h.box(Vector3(0.56, 0.035, 0.02), at + Vector3(k * 0.52, e[0], 0.14 * on), dark)
		h.box(Vector3(0.93, 0.22, 0.05), at + Vector3(k * 0.5, 1.16, 0.125 * on), rib)
		h.box(Vector3(0.05, 2.3, 0.012), at + Vector3(k * 0.045, 1.23, 0.112 * on), hazard(0.16))
	h.box(Vector3(2.4, 0.24, 0.26), at + Vector3(0, 2.62, 0.11 * on), rib)
	h.box(Vector3(1.5, 0.07, 0.03), at + Vector3(0, 2.56, 0.24 * on), hazard(0.18))
	h.box(Vector3(0.26, 0.14, 0.09), at + Vector3(0, 1.16, 0.16 * on), dark)
	h.box(Vector3(0.24, 0.36, 0.08), at + Vector3(1.42, 1.32, 0.05 * on), dark)
	shiny(Vector3(0.15, 0.09, 0.012), at + Vector3(1.42, 1.41, 0.095 * on), Vector3(0, 0, on), Color(1.0, 0.36, 0.18), 1.5)
	shiny(Vector3(0.3, 0.035, 0.02), at + Vector3(0, 2.68, 0.245 * on), Vector3(0, 0, on), Color(1.0, 0.36, 0.18), 1.7)


## The field over a gun port, and the row of lamps that says it's there.
func _port(z: float) -> void:
	var q := QuadMesh.new()
	q.size = Vector2(2.0 * PORT[0], PORT[2] - PORT[1])
	var n := MeshInstance3D.new()
	n.mesh = q
	n.position = Vector3(OUT - 0.32, (PORT[2] + PORT[1]) / 2.0, z)
	n.rotation_degrees.y = 90.0
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := CineKit.shader_mat(FIELD, {"power": 1.0})
	n.material_override = m
	add_child(n)
	_fields.append(m)
	if _board.is_empty():
		_board = own_paint(Vector3(0.25, 0.6, 1.0), 1.0)
	for k in 7:
		own_lamp(Vector3(0.05, 0.075, 0.28), Vector3(OUT + 0.02, PORT[2] + 0.17, z - 1.2 + k * 0.4), Vector3.RIGHT, _board)


# ---------------------------------------------------------------- the guns

func _gun(i: int) -> void:
	var z: float = GUNS[i]
	var up := Node3D.new()
	up.position = Vector3(-2.55, 0, z)
	add_child(up)
	if i == 1:
		_gun4 = up
	var steel := worn(Color("5d6874") if not later else Color("747f8b"), 1.6, 0.8, 0.42, 0.55, 0.0)
	var dark := worn(Color("23292f"), 1.2, 0.7, 0.4, 0.6, 0.0)
	var red := worn(Color("7c2f28"), 1.4, 0.8, 0.55, 0.2, 0.0)
	# the ring it turns on
	lathe([[1.62, 0.0], [1.62, 0.05], [1.5, 0.09], [0.0, 0.09]], dark, Vector3.ZERO, 0, 360, 48, up)
	lathe([[1.84, 0.005], [1.84, 0.012], [1.64, 0.012]], hazard(0.3), Vector3.ZERO, 0, 360, 48, up)
	var h := Bridge.Heap.new()
	for k in [-1.0, 1.0]:
		h.box(Vector3(1.9, 0.5, 0.2), Vector3(-0.1, 0.34, k * 0.86), steel)
		h.box(Vector3(1.05, 1.35, 0.17), Vector3(-0.15, 1.1, k * 0.86), steel)
		h.box(Vector3(0.5, 0.6, 0.24), Vector3(-0.15, BORE, k * 0.88), red)
		h.pipe(Vector3(0.7, 0.45, k * 0.72), Vector3(0.05, 1.18, k * 0.62), 0.075, dark, 10)
		h.pipe(Vector3(-1.0, 0.45, k * 0.72), Vector3(-0.5, 1.18, k * 0.62), 0.075, dark, 10)
	h.box(Vector3(0.6, 0.42, 1.5), Vector3(-0.75, 0.3, 0), dark)
	h.lay(up, true)
	# what jumps back: the breech, the barrel, the tray it is fed from
	var slide := Node3D.new()
	up.add_child(slide)
	_slides.append(slide)
	var tube := Node3D.new()
	tube.position = Vector3(1.0, BORE, 0)
	tube.rotation_degrees.z = 90.0        # (a lathe's up is the way out)
	slide.add_child(tube)
	lathe([[0.0, 0.0], [0.34, 0.0], [0.36, 0.03], [0.36, 0.1], [0.56, 0.12], [0.6, 0.16], [0.6, 0.5], [0.52, 0.54], [0.52, 0.62], [0.62, 0.66], [0.62, 1.5], [0.56, 1.56],
		[0.46, 1.6], [0.46, 1.9], [0.5, 1.92], [0.5, 2.02], [0.43, 2.04], [0.43, 2.3], [0.47, 2.32], [0.47, 2.42], [0.4, 2.44], [0.36, 3.4], [0.33, 5.2], [0.4, 5.24], [0.4, 5.9], [0.3, 5.92], [0.3, 5.4]], steel, Vector3.ZERO, 0, 360, 36, tube)
	for k in 6:
		var a := TAU * k / 6.0
		rod(Vector3(sin(a) * 0.61, 0.7, cos(a) * 0.61), Vector3(sin(a) * 0.61, 1.45, cos(a) * 0.61), 0.035, dark, tube)
	var door := lathe([[0.0, -0.05], [0.2, -0.05], [0.22, -0.03], [0.22, 0.0]], red, Vector3.ZERO, 0, 360, 24, tube)
	door.name = "Door"
	box(Vector3(0.05, 0.05, 0.5), Vector3(0, -0.075, 0), dark, tube)
	# the loading tray behind it, and its two legs
	var t := Bridge.Heap.new()
	t.box(Vector3(0.62, 0.05, 0.5), Vector3(1.36, 1.06, 0), dark)
	for k in [-1.0, 1.0]:
		t.box(Vector3(0.62, 0.09, 0.03), Vector3(1.36, 1.09, k * 0.25), steel)
		t.box(Vector3(0.05, 1.0, 0.05), Vector3(1.6, 0.53, k * 0.2), dark)
	t.lay(up, true)
	# the layer's place, on its forward side: a stand, a screen
	var s := Bridge.Heap.new()
	s.box(Vector3(0.5, 0.95, 0.34), Vector3(0.55, 0.475, -1.55), dark)
	s.box(Vector3(0.62, 0.06, 0.5), Vector3(0.55, 0.98, -1.55), steel, Vector3(0, 0, 14))
	s.lay(up, true)
	var pane := QuadMesh.new()
	pane.size = Vector2(0.4, 0.3)
	var scr := MeshInstance3D.new()
	scr.mesh = pane
	scr.position = Vector3(0.60, 1.05, -1.55)
	scr.rotation_degrees = Vector3(-76, 90, 0)
	scr.material_override = CineKit.shader_mat(SCREEN, {"seed": float(i), "col": Vector3(0.35, 0.75, 1.0) * (1.0 if not later else 0.25)})
	up.add_child(scr)
	# what feeds it, from overhead
	for k in 3:
		cable([Vector3(0.2 + k * 0.22, HIGH - 0.1, -0.5 + k * 0.5), Vector3(0.35 + k * 0.1, 3.4, -0.4 + k * 0.4), Vector3(0.1, 2.6 + k * 0.1, -0.3 + k * 0.3), Vector3(-0.1 + k * 0.05, BORE + 0.55, -0.2 + k * 0.2)], 0.045, null, up)


## The rack the fuel cells lie in, by the inner wall.
func _rack() -> void:
	_whole = Node3D.new()
	add_child(_whole)
	var dark := worn(Color("262c34"), 1.2, 0.7, 0.45, 0.5, 0.0)
	var h := Bridge.Heap.new()
	for k in [-1.0, 1.0]:
		h.box(Vector3(0.7, 1.75, 0.07), Vector3(IN - 0.4, 0.875, RACK_Z + k * 1.55), dark)
	for y in [0.32, 0.86, 1.4]:
		h.box(Vector3(0.72, 0.045, 3.1), Vector3(IN - 0.4, y, RACK_Z), dark, Vector3(0, 0, -4))
		h.box(Vector3(0.03, 0.1, 3.1), Vector3(IN - 0.75, y + 0.05, RACK_Z), dark)
	h.lay(_whole, true)
	for y in [0.32, 0.86, 1.4]:
		for k in 4:
			for e in 2:
				if later and (k + e + int(y * 10.0)) % 3 == 0:
					continue
				var c := _cell(_whole)
				c.position = Vector3(IN - 0.57 + e * 0.35, y + 0.03 + CELL_R, RACK_Z - 1.14 + k * 0.76)
	solid(Vector3(IN - 0.4, 0.9, RACK_Z), Vector3(0.8, 1.8, 3.2))


## A turbolaser's fuel cell: a grey can, two amber rings, along z.
func _cell(up: Node3D) -> Node3D:
	var n := Node3D.new()
	up.add_child(n)
	var can := lathe([[0.0, -0.31], [CELL_R * 0.8, -0.31], [CELL_R, -0.28], [CELL_R, -0.2], [CELL_R * 0.9, -0.19], [CELL_R * 0.9, 0.19], [CELL_R, 0.2], [CELL_R, 0.28], [CELL_R * 0.8, 0.31], [0.0, 0.31]],
		worn(Color("4d565f"), 0.7, 0.8, 0.4, 0.5, 0.0), Vector3.ZERO, 0, 360, 20, n)
	can.rotation_degrees.x = 90.0
	var ring := lathe([[CELL_R * 0.915, -0.13], [CELL_R * 0.925, -0.12], [CELL_R * 0.925, 0.12], [CELL_R * 0.915, 0.13]], _amber(), Vector3.ZERO, 0, 360, 20, n)
	ring.rotation_degrees.x = 90.0
	# (a handle across each end, so you can see it turn)
	for k in [-1.0, 1.0]:
		box(Vector3(CELL_R * 1.5, 0.03, 0.03), Vector3(0, 0, k * 0.315), hazard(0.05), n)
	return n


func _amber() -> ShaderMaterial:
	if not _own.has("amber"):
		_own["amber"] = CineKit.shader_mat(PANE, {"glow": Vector3(1.0, 0.5, 0.12), "power": 0.42})
	return _own["amber"]


## The handle that brings the bar up out of the deck, and the bar.
func _lever() -> void:
	var dark := worn(Color("2a3038"), 1.2, 0.7, 0.45, 0.5, 0.0)
	var h := Bridge.Heap.new()
	h.box(Vector3(0.26, 1.02, 0.3), Vector3(0.25, 0.51, -0.9), dark)
	h.box(Vector3(0.34, 0.07, 0.4), Vector3(0.25, 1.05, -0.9), dark)
	h.lay(self, true)
	box(Vector3(0.345, 0.05, 0.405), Vector3(0.25, 0.98, -0.9), hazard(0.1))
	rod(Vector3(0.25, 1.05, -0.9), Vector3(0.30, 1.3, -0.9), 0.022, worn(Color("8d2f26"), 0.6, 0.6, 0.5, 0.2, 0.0))
	box(Vector3(0.05, 0.05, 0.2), Vector3(0.305, 1.31, -0.9), worn(Color("8d2f26"), 0.6, 0.6, 0.5, 0.2, 0.0))
	post(Vector3(0.25, 0, -0.9), 0.26)
	_bar = Node3D.new()
	add_child(_bar)
	box(Vector3(0.14, 0.3, 3.5), Vector3(BAR_X, -0.03, 2.75), hazard(0.24), _bar)
	_bar.position.y = -0.24
	if later:
		_bar.visible = false


func _corridor() -> void:
	var wall := HullPaint.room(Color("6c7784"), 9.0, 0.55, 0.6, 0.25, true)
	var dark := worn(Color("262d36"), 1.8, 0.7, 0.5, 0.4, 0.1)
	var deck := worn(Color("323b46"), 1.6, 0.85, 0.45, 0.45, 0.0)
	var wide := FAR - IN - 0.3
	for e in [[-LONG, -3.6], [-3.6, 2.2]]:
		var h := Bridge.Heap.new()
		var long: float = e[1] - e[0]
		var mid: float = (e[0] + e[1]) / 2.0
		h.box(Vector3(wide, 0.2, long), Vector3(IN + 0.3 + wide / 2.0, -0.1, mid), deck)
		h.box(Vector3(wide, 0.2, long), Vector3(IN + 0.3 + wide / 2.0, HALL + 0.1, mid), dark)
		h.box(Vector3(0.3, HALL, long), Vector3(FAR + 0.15, HALL / 2.0, mid), wall)
		for k in int(long / 2.0) + 1:
			var z: float = e[0] + 0.3 + k * 2.0
			h.box(Vector3(0.2, HALL, 0.24), Vector3(FAR - 0.08, HALL / 2.0, z), dark)
			h.box(Vector3(wide, 0.16, 0.22), Vector3(IN + 0.3 + wide / 2.0, HALL - 0.06, z), dark)
			h.box(Vector3(0.05, 1.1, 1.3), Vector3(FAR - 0.01, 1.5, z + 1.0), dark)
		h.pipe(Vector3(FAR - 0.2, HALL - 0.3, e[0]), Vector3(FAR - 0.2, HALL - 0.3, e[1]), 0.06, wall)
		h.lay(self)
	for k in [-LONG, 2.2]:
		box(Vector3(wide, HALL, 0.2), Vector3(IN + 0.3 + wide / 2.0, HALL / 2.0, k), dark)
	# the hose's reel on the far wall
	var red := worn(Color("8d2f26"), 1.0, 0.7, 0.5, 0.2, 0.0)
	var reel := lathe([[0.0, 0.0], [0.34, 0.0], [0.34, 0.03], [0.2, 0.04], [0.2, 0.15], [0.34, 0.16], [0.34, 0.19], [0.0, 0.19]], red, Vector3(FAR - 0.03, 1.35, -2.2), 0, 360, 28)
	reel.rotation_degrees.z = 90.0


## What stands about: a few crates, cans on a trolley, a caf mug.
func _things() -> void:
	var h := Bridge.Heap.new()
	var grey := worn(Color("5c6671"), 1.2, 0.8, 0.6, 0.2, 0.2)
	var dark := worn(Color("2c333b"), 1.2, 0.8, 0.6, 0.2, 0.2)
	for e in [[Vector3(3.55, 0, 7.4), Vector3(0.9, 0.7, 1.2)], [Vector3(3.5, 0.7, 7.25), Vector3(0.7, 0.5, 0.8)], [Vector3(3.6, 0, 8.7), Vector3(0.8, 0.9, 0.8)], [Vector3(3.6, 0, -8.4), Vector3(0.8, 0.8, 1.0)]]:
		h.box(e[1], e[0] + Vector3(0, e[1].y / 2.0, 0), grey)
		h.box(Vector3(e[1].x + 0.02, 0.05, e[1].z + 0.02), e[0] + Vector3(0, e[1].y * 0.72, 0), dark)
		solid(e[0], e[1])
	h.lay(self, true)
	# the hatch in the wall by number four: the port shields' own relays
	_hatch = Node3D.new()
	_hatch.position = Vector3(IN - 0.05, 1.32, -2.05)
	add_child(_hatch)
	box(Vector3(0.035, 0.8, 0.7), Vector3(0, 0, 0.35), worn(Color("6d7883"), 1.0, 0.8, 0.5, 0.3, 0.0), _hatch)
	box(Vector3(0.05, 0.12, 0.05), Vector3(-0.03, 0, 0.62), dark, _hatch)
	var hole := Bridge.Heap.new()
	hole.box(Vector3(0.02, 0.76, 0.66), Vector3(IN - 0.028, 1.32, -1.7), worn(Color("0d1014"), 1.0, 0.5, 0.8, 0.0, 0.0))
	for k in 5:
		hole.pipe(Vector3(IN - 0.05, 0.98, -1.98 + k * 0.05), Vector3(IN - 0.05, 1.66, -1.94 + k * 0.05), 0.012, [grey, worn(Color("9a4a22"), 0.5, 0.6, 0.6, 0.0, 0.0), dark][k % 3])
	hole.box(Vector3(0.05, 0.2, 0.16), Vector3(IN - 0.05, 1.15, -1.82), grey)
	hole.lay(self)
	if later:
		var note := sign_("Third test not run.\nThey wouldn't\nlet me.\nSorry.", Vector3(IN - 0.042, 1.42, -1.705), -90.0, Color(0.92, 0.90, 0.82), 0.036)
		note.rotation_degrees.z = 5.0
		note.font = UITheme.font(400)
		note.outline_size = 0
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		note.line_spacing = 12.0
	_hatch.rotation_degrees.y = 0.0
	# the tin
	_tin = Node3D.new()
	_tin.position = Vector3(-1.28, 1.085, -0.10)
	add_child(_tin)
	lathe([[0.0, 0.0], [0.04, 0.0], [0.042, 0.003], [0.042, 0.016], [0.0425, 0.018], [0.0425, 0.028], [0.039, 0.031], [0.0, 0.031]], worn(Color("b39a4a"), 0.25, 0.8, 0.35, 0.7, 0.0), Vector3.ZERO, 0, 360, 28, _tin)
	lathe([[0.0, 0.0315], [0.027, 0.0318], [0.027, 0.031]], worn(Color("5a2a1c"), 0.2, 0.8, 0.5, 0.2, 0.0), Vector3.ZERO, 0, 360, 24, _tin)
	_tin.visible = false
	if later:
		_scar()


## Where she burnt: the old mark on the deck and up the wall, and new plates
## over the middle of it.
func _scar() -> void:
	for e in [[Vector3(-0.42, 0.012, -2.72), 20.0, 0.0, Vector2(5.6, 4.6), 0.85], [Vector3(0.75, 0.012, 1.95), -50.0, 0.0, Vector2(3.7, 3.5), 0.6], [Vector3(OUT + 0.012, 2.1, -2.5), 0.0, 90.0, Vector2(2.6, 4.4), 0.7]]:
		_soot(e[0], e[1], e[2], e[3], e[4])
	_patch(Transform3D(Basis(Vector3.UP, 0.035), Vector3(-0.35, 0.0, -2.75)), Vector2(2.5, 1.7), 2, 2)
	_patch(Transform3D(Basis(Vector3.UP, -0.026), Vector3(0.9, 0.01, 2.0)), Vector2(1.5, 1.5), 1, 2)
	_patch(Transform3D(Basis(Vector3(0, 0, 1), -PI / 2.0), Vector3(OUT, 2.0, -2.45)), Vector2(1.9, 0.9), 2, 1)
	# (it comes through the new paint)
	_soot(Vector3(-0.6, 0.024, -2.6), -35.0, 0.0, Vector2(3.0, 2.4), 0.3)


## A burn mark: flat on the deck, or with `wall` turned that far to stand on one.
func _soot(at: Vector3, turn: float, wall: float, size: Vector2, much: float) -> void:
	var q := QuadMesh.new()
	q.size = size
	var n := MeshInstance3D.new()
	n.mesh = q
	var m := BattleFx.paint("smoke_b", Color(0.02, 0.018, 0.016, much), false, false)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	m.render_priority = 1
	n.material_override = m
	n.position = at
	n.rotation_degrees = Vector3(0, wall, turn) if wall != 0.0 else Vector3(-90, turn, 0)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)


## Plates welded on side by side, `across` by `down` of them, bolted at the corners.
func _patch(at: Transform3D, size: Vector2, across: int, down: int) -> void:
	var up := Node3D.new()
	up.transform = at
	add_child(up)
	var weld := worn(Color("181c21"), 0.8, 0.7, 0.55, 0.3, 0.0)
	var paints := [worn(Color("4d5865"), 1.5, 0.75, 0.45, 0.42, 0.0), worn(Color("55616e"), 1.3, 0.6, 0.45, 0.42, 0.0)]
	var h := Bridge.Heap.new()
	h.box(Vector3(size.x + 0.07, 0.014, size.y + 0.07), Vector3(0, 0.007, 0), weld)
	var one := Vector2(size.x / across, size.y / down)
	var bolts: Array[Transform3D] = []
	for i in across:
		for k in down:
			var mid := Vector3((i + 0.5) * one.x - size.x / 2.0, 0.011, (k + 0.5) * one.y - size.y / 2.0)
			h.box(Vector3(one.x - 0.022, 0.018, one.y - 0.022), mid, paints[(i + k) % 2])
			for a: float in [-1.0, 0.0, 1.0]:
				for b: float in [-1.0, 1.0]:
					bolts.append(Transform3D(Basis(Vector3.UP, a * 0.7 + b), mid + Vector3(a * (one.x / 2.0 - 0.07), 0.012, b * (one.y / 2.0 - 0.07))))
	h.lay(up)
	var c := CylinderMesh.new()
	c.top_radius = 0.015
	c.bottom_radius = 0.019
	c.height = 0.008
	c.radial_segments = 6
	c.rings = 0
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = c
	mm.instance_count = bolts.size()
	for i in bolts.size():
		mm.set_instance_transform(i, bolts[i])
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = worn(Color("2c333b"), 0.5, 0.5, 0.45, 0.6, 0.0)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	up.add_child(n)


# ---------------------------------------------------------------- light

func _lights() -> void:
	for e in [[-6.4, 0], [-2.1, 1], [2.3, 2], [6.6, 0]]:
		var at := Vector3(1.7, HIGH - 0.42, e[0])
		lamp_pair(at, 3.4 if not later else 5.2, 2.6, e[1], Color("ff2614"), 7.4)     # (white armour burns out under more)
		grid_lamp(Vector3(1.24, 0.07, 0.24), at + Vector3(0, 0.12, 0), Vector3.DOWN, e[1], 1.5, null, {"throw": 0.0})
		box(Vector3(1.4, 0.1, 0.4), at + Vector3(0, 0.19, 0), worn(Color("262c34"), 1.2, 0.6, 0.5, 0.4, 0.0))
	for z in [-7.3, -4.6, -1.2]:
		var at := Vector3(5.9, HALL - 0.2, z)
		lamp_pair(at, 3.0, 1.9, 1, Color("ff2614"), 5.0, z == -4.6)
		grid_lamp(Vector3(0.9, 0.05, 0.2), at + Vector3(0, 0.06, 0), Vector3.DOWN, 1)
	_flash = ShipKit.lamp(self, Vector3(OUT - 1.0, BORE + 0.3, 0), Color("7fb6ff"), 0.0, 9.0, false)
	_flash.visible = false
	_glow = ShipKit.lamp(self, Vector3(OUT + 0.7, 2.4, 0), Color("4a9cff"), 1.1, 5.0, false)
	if later:
		# A work lamp somebody left on the deck.
		var l := ShipKit.spot(self, Vector3(1.6, 0.35, 1.9), Vector3(-1.9, 1.5, -0.4), Color("ffd9a6"), 5.5, 44.0, 9.0, true)
		l.light_specular = 0.4
		box(Vector3(0.16, 0.22, 0.26), Vector3(1.68, 0.3, 1.96), worn(Color("b8841e"), 0.6, 0.7, 0.6, 0.2, 0.0), null, Vector3(0, -30, 14))
		shiny(Vector3(0.02, 0.16, 0.20), Vector3(1.585, 0.32, 1.92), Vector3.LEFT, Color("fff0d2"), 2.4, null, {"throw": 0.0}).rotation_degrees = Vector3(0, -30, 14)


func _flick(group: int) -> float:
	if blazing:
		return 0.55 + 0.45 * float(sin(t * (9.0 + group * 3.7)) + sin(t * 23.0 + group) > -0.9)
	return 1.0


# ---------------------------------------------------------------- after the hit

## Everything that's only there once she has been hit. Built with the rest, and
## put on in one go ([do blaze]).
func _wreckage() -> void:
	_wreck = Node3D.new()
	add_child(_wreck)
	if later:
		return
	var black := worn(Color("15171a"), 1.0, 0.9, 0.8, 0.3, 0.0)
	var bent := worn(Color("363d45"), 1.4, 0.9, 0.7, 0.3, 0.0)
	var h := Bridge.Heap.new()
	h.box(Vector3(5.4, 0.3, 0.28), Vector3(-1.4, 1.5, -3.7), bent, Vector3(0, 12, 31))
	h.box(Vector3(2.0, 0.06, 1.1), Vector3(-0.9, 0.35, -4.2), black, Vector3(14, 30, 8))
	h.box(Vector3(1.4, 0.05, 0.8), Vector3(0.4, 0.05, 4.6), black, Vector3(3, -24, 2))
	h.box(Vector3(0.9, 0.05, 1.3), Vector3(1.0, 0.04, -6.8), black, Vector3(0, 40, 0))
	h.box(Vector3(0.72, 0.05, 2.2), Vector3(IN - 0.95, 0.35, RACK_Z - 0.3), bent, Vector3(0, 6, 38))
	for i in 26:
		h.box(Vector3(rng.randf_range(0.05, 0.3), rng.randf_range(0.02, 0.08), rng.randf_range(0.05, 0.25)), Vector3(rng.randf_range(-3.6, 2.6), 0.03, rng.randf_range(-7.0, 6.0)), black if i % 2 else bent, Vector3(rng.randf_range(-20, 20), rng.randf_range(0, 180), 0))
	h.lay(_wreck, true)
	# scorched paint
	for e in [[Vector3(-1.6, 0.012, -0.2), Vector3(-90, 0, 0), Vector2(6.5, 6.5), 0.95], [Vector3(OUT + 0.02, 2.4, -2.2), Vector3(0, 90, 0), Vector2(3.0, 4.6), 0.95], [Vector3(OUT + 0.02, 2.4, 2.4), Vector3(0, 90, 0), Vector2(2.6, 4.4), 0.9]]:
		var q := QuadMesh.new()
		q.size = e[2]
		var n := MeshInstance3D.new()
		n.mesh = q
		var m := BattleFx.paint("smoke_b", Color(0.012, 0.011, 0.010, e[3]), false, false)
		m.render_priority = 1
		n.material_override = m
		n.position = e[0]
		n.rotation_degrees = e[1]
		_wreck.add_child(n)
	_wreck.visible = false


func _set_ablaze() -> void:
	if blazing or later:
		return
	blazing = true
	_wreck.visible = true
	_shield = 0.0
	_shield_how = "off"
	_want_day = 0.0
	_day = 0.12
	_red = 1.0
	env.tonemap_exposure = 1.3
	env.glow_hdr_threshold = 1.0
	env.glow_bloom = 0.05
	rim = 0.75
	_want_red = 1.0
	env.fog_light_color = Color("35160a")
	env.fog_density = 0.03
	env.ambient_light_color = Color("5c3a30")
	env.ambient_light_energy = 0.7
	rim_col = Color("ff9a5a")
	for e in [[Vector3(-1.75, 0.95, -0.1), 1.9, 8.0, 5.0], [Vector3(-2.7, 0.1, -1.7), 1.7, 6.0, 3.0], [Vector3(-2.4, 0.1, 1.8), 1.6, 6.0, 3.0], [Vector3(-1.1, 0.05, -3.3), 1.1, 4.5, 2.4], [Vector3(-3.3, 0.1, -4.4), 1.4, 0.0, 0.0], [Vector3(-1.35, 0.05, 1.5), 1.0, 0.0, 0.0], [Vector3(-3.4, 0.1, 4.2), 1.3, 5.0, 2.4]]:
		fire(e[0], e[1], maxf(0.1, e[2]), e[3])
	for e in [[Vector3(-1.8, 3.2, -0.4), 2.6, 12], [Vector3(-1.0, 3.6, -4.0), 2.4, 10], [Vector3(0.2, 3.8, 3.4), 2.2, 9], [Vector3(2.0, 3.9, -3.0), 2.0, 8]]:
		smoke(e[0], e[1], Color(0.035, 0.03, 0.028, 0.62), e[2], Vector3(0.12, 0.12, -0.1), Vector3(1.6, 0.5, 1.6), 6.0)
	sparks(Vector3(0.2, HIGH - 0.4, -2.4), Vector3(0.2, -1, 0), 2.2)
	sparks(Vector3(IN - 0.4, 2.6, 1.2), Vector3(-1, 0.2, 0), 3.1)
	# the gun itself, burnt black
	for n: MeshInstance3D in _gun4.find_children("*", "MeshInstance3D", true, false):
		if n.material_override is ShaderMaterial and (n.material_override as ShaderMaterial).get_shader_parameter("col") != null:
			n.material_override = worn(Color("1a1c1f"), 1.0, 0.95, 0.75, 0.4, 0.0)
	(_slides[1] as Node3D).position.x = 0.35
	(_slides[1] as Node3D).rotation_degrees = Vector3(0, 5, 7)
	for i in 4:
		var c := _cell(self)
		c.position = Vector3(IN - 1.35 - 0.2 * (i % 2), CELL_R, 1.55 + i * 0.9)
		_cells.append({"n": c, "v": 0.0, "wait": [0.0, 0.7, 0.3, 1.1][i], "pace": [0.62, 0.5, 0.56, 0.68][i], "held": false, "yaw": [9.0, -13.0, 5.0, -8.0][i]})
		c.rotation_degrees.y = _cells[i].yaw


# ---------------------------------------------------------------- where people go

func _plan() -> void:
	walls = [[Vector2(1, 0), OUT + 0.3], [Vector2(-1, 0), -FAR + 0.25], [Vector2(0, 1), -LONG + 0.2], [Vector2(0, -1), -LONG + 0.2]]
	var w := IN + 0.15
	wall_between(Vector2(w, -LONG), Vector2(w, DOOR[0] - DOOR[1] - 0.05), 0.4)
	wall_between(Vector2(w, DOOR[0] + DOOR[1] + 0.05), Vector2(w, LONG), 0.4)
	solid(Vector3(IN + 1.7, 0, 6.0), Vector3(3.6, 1, 7.6))
	for z: float in GUNS:
		solid(Vector3(-2.95, 0, z), Vector3(3.2, 2, 2.1))
		solid(Vector3(-1.2, 0, z), Vector3(0.72, 2, 0.62))
		post(Vector3(-2.0, 0, z - 1.55), 0.34)
	# the line they stand in for the lieutenant
	for i in 6:
		mark("line_%d" % (i + 1), Vector3(1.25, 0, -3.95 + i * 0.95), 90.0)
	mark("front_1", Vector3(2.5, 0, -4.3), -90.0)
	mark("front_2", Vector3(2.38, 0, -3.0), -90.0)
	mark("by_wick", Vector3(2.35, 0, -0.35), -100.0)
	mark("in_1", Vector3(IN + 0.15, 0, DOOR[0]), -90.0)
	mark("in_2", Vector3(3.2, 0, DOOR[0]), -60.0)
	mark("in_3", Vector3(2.75, 0, -5.05), 140.0)
	mark("calls", Vector3(3.12, 0, -3.98), 138.0)         # (seen through the door, clear of the way out)
	mark("turn", Vector3(5.0, 0, -3.95), 0.0)
	mark("by_scar", Vector3(0.95, 0, -2.2), -70.0)
	mark("scar", Vector3(-0.7, 0.05, -2.6), 0.0)
	mark("hall_1", Vector3(5.8, 0, -8.6), 0.0)
	mark("hall_2", Vector3(5.7, 0, -0.9), 180.0)
	mark("hall_3", Vector3(6.5, 0, -2.7), 215.0)
	mark("hall_4", Vector3(5.0, 0, -7.0), 20.0)
	mark("hall_5", Vector3(4.88, 0, -2.1), 160.0)
	mark("out", Vector3(5.6, 0, -4.6), -90.0)
	mark("order", Vector3(0.95, 0, -2.0), -65.0)
	mark("seat", Vector3(-1.45, 0, -1.55), -90.0)
	mark("side_l", Vector3(-0.78, 0, -0.86), -35.0)
	mark("side_r", Vector3(-1.0, 0, 1.35), -130.0)
	mark("cell_a", Vector3(2.75, 0, 3.0), 90.0)
	mark("cell_b", Vector3(2.75, 0, 4.4), 90.0)
	mark("rack", Vector3(2.75, 0, 4.9), 90.0)
	mark("feed", Vector3(-0.5, 0, 0.25), -90.0)
	mark("lever", Vector3(0.80, 0, -0.95), -90.0)
	mark("lies", Vector3(-0.55, 0, -2.75), 60.0)
	mark("at_wick", Vector3(0.62, 0, -3.15), -70.0)
	mark("deck_1", Vector3(1.9, 0, -0.9), 160.0)
	mark("deck_2", Vector3(1.6, 0, -3.0), 120.0)
	mark("deck_3", Vector3(0.9, 0, -1.7), 150.0)
	mark("hose", Vector3(6.1, 0, -1.3), 185.0)
	mark("saved", Vector3(6.4, 0, -6.3), 90.0)
	mark("knee", Vector3(4.98, 0, -7.35), 55.0)
	mark("before", Vector3(6.2, 0.45, -6.55), 0.0)          # (what he looks at sitting there: nothing)
	mark("over", Vector3(5.68, 0, -5.42), 95.0)
	mark("hose_2", Vector3(6.45, 0, -8.35), -35.0)
	mark("by_1", Vector3(5.6, 0, -8.75), -10.0)
	mark("by_2", Vector3(6.75, 0, -4.35), 215.0)
	mark("panel", Vector3(3.42, 0, -1.02), 140.0)
	mark("by_panel", Vector3(2.65, 0, -0.45), 150.0)
	mark("gun", Vector3(-3.6, 1.6, 0.0), -90.0)
	mark("port", Vector3(OUT, 2.4, 0.3), -90.0)
	mark("breech", Vector3(-1.4, 1.1, 0.0), -90.0)
	mark("away", Vector3(5.8, 0, 1.4), 180.0)
	start = "away"
	var deck := AABB(Vector3(OUT - 1.0, -1, -LONG), Vector3(IN - OUT + 1.15, 8, 2.0 * LONG))
	var hallway := AABB(Vector3(IN + 0.15, -1, -LONG), Vector3(4, 8, 2.0 * LONG))
	camera("gallery", Vector3(3.45, 2.95, 1.75), Vector3(0.1, 1.05, -3.6), 56.0, deck)
	camera("line", Vector3(3.55, 1.95, 0.55), Vector3(1.55, 1.32, -3.1), 44.0)
	camera("grill", Vector3(2.95, 1.78, -1.95), Vector3(1.45, 1.50, -3.0), 40.0)
	camera("laugh", Vector3(3.35, 1.62, -1.72), Vector3(1.25, 1.36, -2.10), 42.0)
	camera("wick", Vector3(2.55, 1.78, 1.75), Vector3(1.75, 1.42, -0.4), 44.0)
	camera("order", Vector3(-0.35, 1.95, -4.75), Vector3(0.2, 1.25, -1.2), 52.0)
	camera("breech", Vector3(1.75, 1.85, 2.0), Vector3(-1.6, 1.30, -0.1), 50.0)
	camera("port", Vector3(0.2, 2.75, 2.7), Vector3(-5.0, 2.15, -0.5), 52.0)
	camera("blaze", Vector3(2.75, 2.8, 2.0), Vector3(0.6, 0.85, -3.4), 58.0)
	camera("hall", Vector3(6.3, 2.5, 0.9), Vector3(5.55, 1.05, -4.7), 50.0, hallway)
	camera("cells", Vector3(-1.35, 0.62, 4.75), Vector3(1.55, 0.18, 2.55), 46.0)
	camera("lever", Vector3(2.65, 1.75, -2.75), Vector3(0.35, 1.05, -0.35), 48.0)
	camera("lies", Vector3(2.5, 1.55, -1.05), Vector3(-0.35, 0.55, -2.95), 48.0)
	camera("smoke", Vector3(6.85, 2.05, -7.7), Vector3(4.35, 0.95, -4.95), 52.0)
	camera("hosed", Vector3(6.55, 1.85, -8.3), Vector3(5.65, 0.75, -4.0), 48.0)
	camera("after", Vector3(5.06, 2.1, -3.0), Vector3(5.62, 0.72, -6.8), 48.0)
	camera("after_close", Vector3(6.35, 0.98, -6.45), Vector3(5.16, 0.63, -7.22), 30.0)
	camera("scar", Vector3(3.3, 2.15, -4.3), Vector3(-0.9, 0.75, -1.7), 46.0)
	camera("breech_two", Vector3(1.75, 1.75, -2.5), Vector3(-1.05, 1.25, 0.05), 48.0)
	camera("tin", Vector3(-0.72, 1.36, 0.22), Vector3(-1.28, 1.09, -0.10), 34.0)
	camera("panel", Vector3(2.15, 1.75, -3.2), Vector3(3.75, 1.28, -1.45), 48.0)
	camera("note", Vector3(3.28, 1.52, -1.98), Vector3(IN, 1.36, -1.58), 36.0)
	cams["tin"].thing = true
	cams["note"].thing = true
	cams["port"].thing = true
	cams["cells"].thing = true


# ---------------------------------------------------------------- what it does

func cue(what: String, args := []) -> bool:
	var a := String(args[0]).to_lower() if args.size() > 0 else ""
	var on: bool = String(args[args.size() - 1]).to_lower() != "off" if args.size() > 0 else true
	match what:
		"alarm":
			_want_red = 1.0 if a != "off" else (0.0 if not blazing else 0.35)
			_want_day = 0.25 if a != "off" else (0.9 if not blazing else 0.55)
		"fire":
			_kick = 0.0
			Sfx.play("turbolaser", 2.0)
			_shoot(1)
		"shields":
			_shield_how = a
			_shield_t = 0.0
			if a == "off":
				Sfx.play("ship_shield_break", -2.0)
			else:
				Sfx.play("ion_crackle", -8.0)
		"hit":
			_shield_how = "off"
			_flash.light_color = Color("ffb070")
			_flash.light_energy = 40.0
			_flash.visible = true
		"blaze":
			_set_ablaze()
		"roll":
			_rolling = true
		"stop":
			_barred = true
		"burn":
			_burn(a, on)
		"burnt":
			var m := _man(a)
			if m != null:
				Handlebar.burnt(m.man)
		"moustache":
			var m := _man(a)
			if m != null:
				Handlebar.wear(m.man, on)
		"sits":
			_sits = _man(a)
			if _sits != null and _sits.man != null:
				_sits.holds(SITS)
				_sits.man.clip_speed(0.0)
		"feel":
			var m := _man(a)
			if m != null and on and m.feels == null:
				m.feels = LipTouch.new(m)
			elif m != null and not on and m.feels != null:
				m.feels.off()
		"limp":
			_lay(_man(a))
		"lies":
			_flat(_man(a))
		"hold", "drag":
			_pull(a, String(args[1]).to_lower(), what == "hold")
		"hose":
			_hosing(on)
		"tin":
			_tin.visible = true
		"panel":
			_hatch_open = true
			Sfx.play_at("locker_open", _hatch, -4.0)
		_:
			return false
	return true


func _man(id: String) -> LiveMan:
	return _stage._man(id) if _stage != null else null


## A blue bolt out of gun i.
func _shoot(i: int) -> void:
	var n := MeshInstance3D.new()
	var c := CapsuleMesh.new()
	c.radius = 0.22
	c.height = 7.0
	n.mesh = c
	n.rotation_degrees.z = 90.0
	n.material_override = CineKit.shader_mat(PANE, {"glow": Vector3(0.45, 0.72, 1.0), "power": 4.0})
	n.position = Vector3(OUT - 5.0, BORE + 0.02, GUNS[i])
	add_child(n)
	_bolts.append([n, 0.0])
	_flash.light_color = Color("7fb6ff")
	_flash.light_energy = 26.0
	_flash.visible = true


## Flames on a man: two small fires that go where his back and his hips go.
func _burn(id: String, on: bool) -> void:
	var m := _man(id)
	if m == null:
		return
	if not on:
		if _burning.has(id):
			for f in _burning[id][1]:
				((f.at as Node3D).get_child(0) as CPUParticles3D).emitting = false
			_burning[id][2] = -1.0
		return
	if _burning.has(id):
		return
	var fires := []
	for e in [["chest", 0.62], ["pelvis", 0.5], ["r_fore", 0.36]]:
		var f := fire(Vector3.ZERO, e[1], 3.0, 2.2 if e[0] == "chest" else 0.0)
		((f.at as Node3D).get_child(0) as CPUParticles3D).amount = 10
		f.bone = e[0]
		fires.append(f)
	_burning[id] = [m, fires, 1.0]
	Sfx.play_at("fire_loop", m.rig, -8.0)


func _lay(m: LiveMan) -> void:
	if m == null or m.man == null:
		return
	var from: Vector3 = m.rig.position
	_drag = LiveDrag.lay(self, m, [from, from + Vector3(1.0, 0, -0.75), Vector3(2.3, 0, -4.9), Vector3(IN + 0.2, 0, DOOR[0]), Vector3(5.45, 0, -4.95), Vector3(5.75, 0, -4.2)])
	_drag.over.connect(func(): done.emit("drag"))


## Flat on his back, and he stays there (the end of the clip that gets a man
## into his bunk, a hand lower: this is the floor).
func _flat(m: LiveMan) -> void:
	if m == null or m.man == null:
		return
	m.pose = "life/lie_down"
	m.clip = m.pose
	if m.body != null:
		m.body.reset()
	m.man.play_anim(m.pose, 0.0, CrewRest.LIES_AT)
	m.man.clip_speed(0.0)
	m.man.lies_down(1.8)
	m.rig.position.y = -0.11


func _pull(first: String, second: String, waits: bool) -> void:
	var a := _man(first)
	var b := _man(second)
	if a == null or b == null or a.man == null or b.man == null:
		done.emit("drag")
		return
	if not is_instance_valid(_drag):
		_lay(b)
	_drag.by(a)
	_drag.waits = waits


func _hosing(on: bool) -> void:
	_spray = on
	var m := _man("gun4")
	if m == null:
		return
	if on and _nozzle == null:
		m.holds("pistol/idle")
		var n := Node3D.new()
		var g := rod(Vector3(0, 0, -0.12), Vector3(0, 0, 0.3), 0.032, worn(Color("8d2f26"), 0.4, 0.6, 0.4, 0.4, 0.0), n)
		g.name = "Nozzle"
		_nozzle = n
		add_child(n)
		_hose = _jet()
	elif not on:
		m.holds("")
		if _nozzle != null:
			_nozzle.queue_free()
			_nozzle = null
	if _hose != null:
		_hose.emitting = on
	if on:
		Sfx.play("gas_burst", -4.0)
		# (It takes the water that long to reach him, and it shoves him.)
		create_tween().tween_callback(func():
			if is_instance_valid(_drag) and m.rig != null:
				_drag.wet(m.rig.global_position)).set_delay(0.35)
		return
	if is_instance_valid(_drag):
		_drag.finish()
		# (Let go of at once: it's only gone at the end of the frame, and one
		# more step of it put them back the way they were in the corridor.)
		_drag = null
	# (Whatever still burned is out, also when you click through the water.)
	for id in _burning:
		for f in _burning[id][1]:
			_fires.erase(f)
			(f.at as Node).queue_free()
	_burning.clear()


func _jet() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 0.34
	p.mesh = q
	var mat := BattleFx.paint("smoke_a", Color(1, 1, 1, 1), false)
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	p.material_override = mat
	p.amount = 90
	p.lifetime = 0.75
	p.spread = 5.0
	p.gravity = Vector3(0, -3.0, 0)
	p.initial_velocity_min = 4.6
	p.initial_velocity_max = 5.6
	p.damping_min = 2.0
	p.damping_max = 4.0
	p.angle_max = 360.0
	var grow := Curve.new()
	grow.max_value = 3.0
	grow.add_point(Vector2(0, 0.25))
	grow.add_point(Vector2(0.6, 1.4))
	grow.add_point(Vector2(1, 2.6))
	p.scale_amount_curve = grow
	var fade := Gradient.new()
	fade.set_color(0, Color(0.9, 0.95, 1.0, 0.75))
	fade.set_color(1, Color(0.8, 0.85, 0.9, 0.0))
	p.color_ramp = fade
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.emitting = false
	add_child(p)
	return p


func tick(delta: float) -> void:
	super(delta)
	_day = move_toward(_day, _want_day, delta * 1.6)
	_red = move_toward(_red, _want_red, delta * 1.8)
	var beat := 0.78 + 0.22 * sin(t * 3.4)
	light_up(_day, _red * (beat if _want_red > 0.0 else 1.0))
	_shields(delta)
	if _kick >= 0.0:
		_kick += delta
		var k := smoothstep(0.0, 0.05, _kick) - smoothstep(0.12, 0.75, _kick)
		(_slides[1] as Node3D).position.x = 0.42 * k
		if _kick > 0.8:
			_kick = -1.0
	for b in _bolts.duplicate():
		b[1] += delta
		(b[0] as Node3D).position.x -= 170.0 * delta
		if b[1] > 0.65:
			(b[0] as Node).queue_free()
			_bolts.erase(b)
	if _flash.visible:
		_flash.light_energy *= exp(-9.0 * delta)
		_flash.visible = _flash.light_energy > 0.05
	_battle(delta)
	_roll(delta)
	_on_fire(delta)
	if is_instance_valid(_drag):
		_drag.step(delta)
	_aim_hose()
	if _sits != null and _sits.man != null and _sits.man.playing() == SITS:
		# (the part of it with both arms on his knees, to and fro: the rest is a hand about his face)
		_sits.man._player.seek(11.0 + 0.35 * sin(t * 0.8), true)
	if _hatch_open:
		_hatch.rotation_degrees.y = lerpf(_hatch.rotation_degrees.y, 118.0, 1.0 - exp(-4.0 * delta))


func _shields(delta: float) -> void:
	_shield_t += delta
	var want := 1.0
	match _shield_how:
		"flicker":
			# off, on, off, on: a bad lamp
			want = 0.0 if fmod(_shield_t, 0.62) > 0.33 or absf(fmod(_shield_t, 1.9) - 0.9) < 0.12 else 1.0
		"off":
			want = 0.0
	if later:
		want = 0.0
	_shield = move_toward(_shield, want, delta * 14.0)
	for f in _fields:
		f.set_shader_parameter("power", _shield)
	_glow.light_energy = 1.1 * _shield
	var blue := Vector3(0.25, 0.6, 1.0) * 1.2
	var out := Vector3(1.0, 0.16, 0.08) * (1.1 if fmod(t, 0.7) < 0.4 else 0.25)
	if later:
		out = Vector3(0.05, 0.06, 0.07)
	paint_glow(_board, out.lerp(blue, _shield))


## The other ship keeps shooting, somewhere out there.
func _battle(delta: float) -> void:
	if later or _want_red <= 0.0 or _enemy == null:
		return
	_shots -= delta
	if _shots <= 0.0 and not blazing:
		_shots = rng.randf_range(0.5, 1.3)
		var n := MeshInstance3D.new()
		var c := CapsuleMesh.new()
		c.radius = 0.5
		c.height = 12.0
		n.mesh = c
		n.rotation_degrees.z = 90.0
		n.material_override = CineKit.shader_mat(PANE, {"glow": Vector3(1.0, 0.22, 0.12), "power": 4.0})
		n.position = _enemy.position + Vector3(4, rng.randf_range(-4, 3), rng.randf_range(-24, 24))
		add_child(n)
		_far.append([n, Vector3(1, rng.randf_range(-0.16, 0.10), rng.randf_range(-0.3, 0.3)).normalized()])
	for f in _far.duplicate():
		(f[0] as Node3D).position += (f[1] as Vector3) * 95.0 * delta
		if (f[0] as Node3D).position.x > -12.0:
			(f[0] as Node).queue_free()
			_far.erase(f)


func _roll(delta: float) -> void:
	if _barred:
		if _bar_k < 1.0:
			_bar_k = move_toward(_bar_k, 1.0, delta / 0.16)
			_bar.position.y = -0.24 + 0.24 * _bar_k
	if not _rolling:
		return
	for c in _cells:
		c.wait -= delta
		if c.wait > 0.0 or c.held:
			continue
		var n: Node3D = c.n
		var x := n.position.x
		# They take their time until somebody's at the handle, or the story would have to hurry.
		var want: float = c.pace if x > 0.9 else (0.10 if not _barred else 1.3)
		c.v = move_toward(float(c.v), want, delta * 0.8)
		x -= float(c.v) * delta
		var wall := BAR_X + 0.07 + CELL_R
		if x <= wall and _barred:
			x = wall
			c.held = true
			Sfx.play_at("hit_metal", n, 0.0)
		n.position.x = maxf(x, wall)
		n.rotation = Vector3(0, deg_to_rad(c.yaw), (n.position.x) / -CELL_R)


func _on_fire(delta: float) -> void:
	for id in _burning.keys():
		var e: Array = _burning[id]
		var m: LiveMan = e[0]
		if not is_instance_valid(m.rig):
			continue
		if float(e[2]) < 1.0:
			e[2] = float(e[2]) + delta
		var down: Array = _drag.laid(m) if is_instance_valid(_drag) else []
		for f in e[1]:
			var p := m.man.bone_pos(String(f.bone))
			if not down.is_empty():
				# (he's limp: his bones only lie down while he's drawn)
				p = (down[1] as Vector3).lerp(down[0], {"chest": 1.0, "pelvis": 0.0}.get(f.bone, 0.5)) + Vector3(0, 0.1, 0)
			(f.at as Node3D).global_position = p + Vector3(0, -0.12, 0)
			if float(e[2]) < 1.0:
				f.on = clampf(-float(e[2]), 0.0, 1.0)
		if float(e[2]) >= 0.0 and float(e[2]) < 1.0:
			for f in e[1]:
				_fires.erase(f)
				(f.at as Node).queue_free()
			_burning.erase(id)
			Sfx.play_at("gas_burst", m.rig, -10.0)


func _aim_hose() -> void:
	if _nozzle == null or not _spray:
		return
	var m := _man("gun4")
	if m == null or m.man == null:
		return
	var a := m.man.bone_pos("r_hand")
	var b := m.man.bone_pos("l_hand")
	var at := (a + b) * 0.5
	var to := marks["out"].origin + Vector3(0.1, 0.8, -0.7) as Vector3
	if is_instance_valid(_drag) and _drag.his != null:
		to = _drag.his.rig.position.lerp(_drag.him.rig.position, 0.3) + Vector3(0, 0.75, 0)
	to = to_global(to)
	_nozzle.global_transform = Transform3D(Basis.looking_at((at - to).normalized(), Vector3.UP), at)
	_hose.global_position = _nozzle.global_transform * Vector3(0, 0, 0.32)
	_hose.direction = (to - _hose.global_position).normalized() + Vector3(0, 0.12, 0)
