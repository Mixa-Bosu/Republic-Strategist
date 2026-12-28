class_name ColdHall
extends RefCounted
## The loading hall of Cold Store Nine ([place cold_store door]): the black
## wall from outside with the loading door in it, and behind it the hall, 21 m
## long and five shelves high. On every shelf stand empty stasis tubes with
## the form still hanging on them. At the far end the inner door, his speaker
## over it, and behind that the dark corridor. In is +z.
##
## The place (cold_store.gd) calls build(), tick() and cue().

const LONG := 20.7               ## from the outer wall to the inner door (12 bays)
const HALF := 2.35               ## half the aisle: here the shelves begin
const DEEP := 1.45               ## a shelf
const FLOORS := 5
const HIGH := 14.0
const DOOR := Vector2(4.4, 3.4)  ## the loading door
const GATE := Vector2(3.2, 2.9)  ## the inner one
const THICK := 0.9               ## the wall out there
const KEYS := [Vector2(0.02, 0.03), Vector2(-0.05, 0.0), Vector2(0.05, 0.03), Vector2(0.0, -0.03), Vector2(0.0, 0.05), Vector2(0.02, 0.07)]     # which ones he presses, on the panel

var p                            # the place (cold_store.gd)
var steel := ColdRooms.Steel.new()
var speaker := {}
var sheets: ShaderMaterial           # the forms
var _pads: ShaderMaterial
var _glow: ShaderMaterial
var _lamps: Array = []               # [light, how bright]
var _leaves: Array = []              # the loading door: [node, shut x, open x]
var _gates: Array = []               # the inner door
var _open := 0.0
var _opens := -1.0                   # seconds since it began to, or -1
var _gate := -1.0
var _goes_dark := -1.0               # seconds since the picture began to, or -1
var _cold: VetHaze                   # the cold that lies on the floor and rolls out
var _mist: VetHaze
var _spill: SpotLight3D
var _burst: Array = []               # dust
var _shiver := 0.0                   # how much everything stirs
var _dip := 0.0                      # the lamps, when it hits
var _sky: ShaderMaterial
var _flash := 0.0
var _way_out: Array                  # the doorway's box until it's open
var _gate_box: Array


func _init(place: LiveSet) -> void:
	p = place


func build() -> void:
	# the lamp lines, first: all the steel shows them
	for s: float in [-1.0, 1.0]:
		for i in range(1, FLOORS):
			steel.line(Vector3(s * (HALF - 0.02), i * ColdRooms.PITCH - 0.02, THICK + 0.3), Vector3(s * (HALF - 0.02), i * ColdRooms.PITCH - 0.02, LONG), 1.0 - i * 0.12, 0.03)
	steel.line(Vector3(-0.9, HIGH - 0.2, 2), Vector3(-0.9, HIGH - 0.2, LONG - 1), 1.5, 0.10)
	steel.line(Vector3(0.9, HIGH - 0.2, 2), Vector3(0.9, HIGH - 0.2, LONG - 1), 1.5, 0.10)
	steel.line(Vector3(-GATE.x * 0.5 - 0.22, 0.1, LONG - 0.05), Vector3(-GATE.x * 0.5 - 0.22, GATE.y + 0.2, LONG - 0.05), 1.0, 0.04)
	steel.line(Vector3(GATE.x * 0.5 + 0.22, 0.1, LONG - 0.05), Vector3(GATE.x * 0.5 + 0.22, GATE.y + 0.2, LONG - 0.05), 1.0, 0.04)
	sheets = ColdRooms.paper()
	_pads = CineKit.shader_mat(ColdRooms.PAD, {"power": 0.62, "tall": 2.2})
	_glow = ColdRooms.pane(ColdRooms.COLD, 1.25)
	_shelves()
	_room()
	_end()
	_outside()
	_lights()
	_where()


# ================================================================ the shelves

func _shelves() -> void:
	var bays := 12
	var papers := []
	var z0 := THICK
	var way := (LONG - THICK) / bays
	var clear := CineKit.shader_mat(ColdRooms.GLASS, {"power": 0.75})
	for s: float in [-1.0, 1.0]:
		var yaw := -90.0 * s                      # (they face the aisle)
		for lot in 3:
			var here := Node3D.new()
			p.add_child(here)
			var low := []
			var high := []
			for b in range(lot * 4, lot * 4 + 4):
				var z := z0 + (b + 0.5) * way
				for f in FLOORS:
					var at := Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), Vector3(s * (HALF + 0.74), f * ColdRooms.PITCH + 0.10, z))
					(low if f < 2 else high).append(at)
					var hook := at * Transform3D(Basis.IDENTITY, ColdRooms.HOOK + Vector3(0, 0, 0.012))
					# (nobody can read the upper ones: any of them will do)
					papers.append([hook, (b * 3 + f + (2 if s > 0.0 else 0)) % 5, [0.62, 0.50, 0.40, 0.31, 0.24][f] * (0.94 + 0.12 * p.rng.randf())])
			ColdRooms.tubes(here, low, steel, _pads, _glow, clear, true)
			ColdRooms.tubes(here, high, steel, _pads, _glow, clear)
			_rack(here, s, z0 + lot * 4 * way, z0 + (lot * 4 + 4) * way, way)
			VetKit.weld(here)
		p.wall_between(Vector2(s * (HALF + DEEP * 0.5), THICK), Vector2(s * (HALF + DEEP * 0.5), LONG), DEEP)
	ColdRooms.forms(p, papers, sheets)


func _rack(up: Node3D, s: float, a: float, b: float, way: float) -> void:
	var trim := steel.mat("trim")
	var dark := steel.mat("dark")
	var mid := (a + b) * 0.5
	var l := b - a
	for f in FLOORS + 1:
		var y := f * ColdRooms.PITCH
		if f < FLOORS:
			# the board they stand on, its lip, the line of light under the next one
			VetKit.box(up, Vector3(DEEP, 0.10, l), Vector3(s * (HALF + DEEP * 0.5), y + 0.05, mid), dark)
		VetKit.box(up, Vector3(0.06, 0.18, l), Vector3(s * (HALF + 0.0), y + 0.02 if f > 0 else 0.06, mid), trim)
		if f > 0 and f < FLOORS + 1:
			ColdRooms.quiet(VetKit.box(up, Vector3(0.03, 0.022, l - 0.10), Vector3(s * (HALF + 0.045), y - 0.075, mid), _glow))
	for i in 5:
		var z := a + i * way
		if i == 4 and b < LONG - 0.1:
			continue
		VetKit.box(up, Vector3(0.10, HIGH, 0.09), Vector3(s * (HALF + 0.05), HIGH * 0.5, z), trim)
		VetKit.box(up, Vector3(0.09, HIGH, 0.09), Vector3(s * (HALF + DEEP - 0.05), HIGH * 0.5, z), dark)
	# the back of it
	VetKit.box(up, Vector3(0.12, HIGH, l), Vector3(s * (HALF + DEEP + 0.06), HIGH * 0.5, mid), steel.mat("wall"))
	# a rail for the ladder, and a number plate on every second bay
	VetKit.box(up, Vector3(0.05, 0.05, l), Vector3(s * (HALF - 0.06), ColdRooms.PITCH * 2.0 + 0.26, mid), trim)


# ================================================================ the rest of the hall

func _room() -> void:
	var here := Node3D.new()
	p.add_child(here)
	for i in 4:
		var l := LONG / 4.0
		VetKit.box(here, Vector3(HALF * 2.0 + 0.1, 0.10, l), Vector3(0, -0.05, (i + 0.5) * l), steel.mat("floor")).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	VetKit.box(here, Vector3((HALF + DEEP) * 2.0, 0.2, LONG), Vector3(0, HIGH + 0.1, LONG * 0.5), steel.mat("dark"))
	var trim := steel.mat("trim")
	for z: float in [3.0, 7.4, 11.8, 16.2, 20.4]:
		VetKit.box(here, Vector3((HALF + DEEP) * 2.0, 0.30, 0.22), Vector3(0, HIGH - 0.12, z), trim)
	var glow := ColdRooms.pane(ColdRooms.COLD, 2.1)
	for x: float in [-0.9, 0.9]:
		VetKit.box(here, Vector3(0.30, 0.10, LONG - 3.0), Vector3(x, HIGH - 0.16, LONG * 0.5 + 0.5), trim)
		ColdRooms.quiet(VetKit.box(here, Vector3(0.16, 0.03, LONG - 3.2), Vector3(x, HIGH - 0.22, LONG * 0.5 + 0.5), glow))
	# a line down the middle of the floor, as thin as a hair, and a yard of it
	# across where a trolley stops
	var hair := ColdRooms.pane(ColdRooms.COLD, 0.34)
	for x: float in [-1.72, 1.72]:
		ColdRooms.quiet(VetKit.box(here, Vector3(0.028, 0.004, LONG - 2.0), Vector3(x, 0.002, LONG * 0.5 + 0.4), hair))
	VetKit.weld(here)
	_glows = [glow, hair]
	_ladder()
	_trolley()


var _glows: Array = []

## The ladder that runs along the shelves, parked at the end of its rail.
func _ladder() -> void:
	var n := Node3D.new()
	p.add_child(n)
	n.position = Vector3(-HALF + 0.10, 0, 15.9)
	var trim := steel.mat("trim")
	var top := ColdRooms.PITCH * 2.0 + 0.30
	for z: float in [-0.24, 0.24]:
		VetKit.rod(n, Vector3(0.52, 0.06, z), Vector3(0.0, top, z), 0.021, trim)
		VetKit.ball(n, Vector3(0.53, 0.055, z), 0.05, steel.mat("dark"), 12)
	for i in 17:
		var u := (i + 0.8) / 17.6
		VetKit.rod(n, Vector3(lerpf(0.52, 0.0, u), lerpf(0.06, top, u), -0.24), Vector3(lerpf(0.52, 0.0, u), lerpf(0.06, top, u), 0.24), 0.013, trim)
	VetKit.weld(n)
	p.solid(Vector3(-HALF + 0.42, 0, 15.9), Vector3(0.55, 1, 0.62))


## His trolley, squared up to the shelf: a board, a tray of blank forms, a
## stamp on its pad and a pen lying straight.
func _trolley() -> void:
	var at := Vector3(HALF - 0.42, 0, 12.45)
	var n := Node3D.new()
	p.add_child(n)
	n.position = at
	var trim := steel.mat("trim")
	var dark := steel.mat("dark")
	for y: float in [0.30, 0.86]:
		VetKit.box(n, Vector3(0.48, 0.03, 0.86), Vector3(0, y, 0), trim)
	for x: float in [-0.21, 0.21]:
		for z: float in [-0.40, 0.40]:
			VetKit.rod(n, Vector3(x, 0.09, z), Vector3(x, 0.94, z), 0.014, trim)
			VetKit.ball(n, Vector3(x, 0.05, z), 0.05, dark, 12)
	VetKit.rod(n, Vector3(-0.21, 0.94, -0.40), Vector3(0.21, 0.94, -0.40), 0.014, trim)
	VetKit.rod(n, Vector3(-0.21, 0.94, 0.40), Vector3(0.21, 0.94, 0.40), 0.014, trim)
	VetKit.box(n, Vector3(0.40, 0.10, 0.30), Vector3(0, 0.365, 0.2), dark)
	VetKit.box(n, Vector3(0.40, 0.10, 0.30), Vector3(0, 0.365, -0.2), dark)
	ColdRooms.stamp(n, Vector3(-0.08, 0.875, -0.20), steel)
	ColdRooms.pen(n, Vector3(-0.10, 0.882, 0.13), 0.0)
	var white := VetKit.worn(Color("c3c8c8"), 1.0, 0.1, 0.9, 0.0, 0.0)
	VetKit.box(n, Vector3(ColdRooms.FORM.x * 0.72, 0.05, ColdRooms.FORM.y * 0.72), Vector3(0.09, 0.90, 0.17), white)
	VetKit.weld(n)
	var sheet := ColdRooms.forms(n, [[Transform3D(Basis(Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, 1, 0)).orthonormalized(), Vector3(0.09, 0.9265, 0.17)), 4, 0.62]], ColdRooms.paper(), ColdRooms.FORM * 0.72)
	sheet.position = Vector3.ZERO
	p.solid(at, Vector3(0.56, 1, 0.95))


# ================================================================ the far end

func _end() -> void:
	var here := Node3D.new()
	p.add_child(here)
	var wall := steel.mat("wall")
	var trim := steel.mat("trim")
	var w := (HALF + DEEP) * 2.0
	var side := (w - GATE.x) * 0.5
	for s: float in [-1.0, 1.0]:
		VetKit.box(here, Vector3(side, HIGH, 0.5), Vector3(s * (GATE.x + side) * 0.5, HIGH * 0.5, LONG + 0.25), wall)
		VetKit.box(here, Vector3(0.14, GATE.y + 0.3, 0.62), Vector3(s * (GATE.x * 0.5 + 0.07), (GATE.y + 0.3) * 0.5, LONG + 0.22), trim)
		ColdRooms.quiet(VetKit.box(here, Vector3(0.05, GATE.y + 0.1, 0.03), Vector3(s * (GATE.x * 0.5 + 0.22), (GATE.y + 0.3) * 0.5, LONG - 0.01), _glow))
		p.wall_between(Vector2(s * GATE.x * 0.5, LONG + 0.25), Vector2(s * w * 0.5, LONG + 0.25), 0.5)
	VetKit.box(here, Vector3(GATE.x, HIGH - GATE.y, 0.5), Vector3(0, (HIGH + GATE.y) * 0.5, LONG + 0.25), wall)
	VetKit.box(here, Vector3(GATE.x + 0.7, 0.16, 0.66), Vector3(0, GATE.y + 0.22, LONG + 0.2), trim)
	# the corridor behind it: a floor line and a lamp a long way off
	var dark := steel.mat("dark")
	VetKit.box(here, Vector3(GATE.x + 0.4, 0.1, 12), Vector3(0, -0.05, LONG + 6.4), steel.mat("floor"))
	VetKit.box(here, Vector3(GATE.x + 0.4, 0.1, 12), Vector3(0, GATE.y + 0.2, LONG + 6.4), dark)
	for s: float in [-1.0, 1.0]:
		VetKit.box(here, Vector3(0.2, GATE.y + 0.2, 12), Vector3(s * (GATE.x * 0.5 + 0.1), GATE.y * 0.5, LONG + 6.4), wall)
		for i in 4:
			VetKit.box(here, Vector3(0.16, GATE.y, 0.2), Vector3(s * (GATE.x * 0.5 - 0.04), GATE.y * 0.5, LONG + 2.0 + i * 3.0), trim)
	VetKit.box(here, Vector3(GATE.x + 0.4, GATE.y + 0.2, 0.2), Vector3(0, GATE.y * 0.5, LONG + 12.4), wall)
	var red := ColdRooms.pane(Color("ff4a30"), 1.5)
	ColdRooms.quiet(VetKit.box(here, Vector3(0.7, 0.05, 0.04), Vector3(0, GATE.y - 0.35, LONG + 12.28), red))
	VetKit.weld(here)
	var far := ShipKit.lamp(p, Vector3(0, GATE.y - 0.5, LONG + 11.6), Color("ff5136"), 1.3, 6.0, false)
	far.light_specular = 0.8
	p.solid(Vector3(0, 0, LONG + 12.3), Vector3(GATE.x, 1, 0.3))
	for s: float in [-1.0, 1.0]:
		p.wall_between(Vector2(s * (GATE.x * 0.5 + 0.1), LONG + 0.4), Vector2(s * (GATE.x * 0.5 + 0.1), LONG + 12.4), 0.2)
	_gates = _pair(GATE, Vector3(0, 0, LONG + 0.25), 0.16)
	_gate_box = [Transform2D(0.0, Vector2(0, LONG + 0.25)), Vector2(GATE.x * 0.5, 0.2)]
	p.boxes.append(_gate_box)
	# his number over it, taller than a man, and his voice
	VetKit.words(p, "9", Vector3(0, 7.6, LONG - 0.015), 180, 0.0155, Color("41536a"), 256, 1.0)
	VetKit.words(p, "COLD STORE", Vector3(0, 5.35, LONG - 0.015), 180, 0.0062, Color("5a708c"), 96, 1.0)
	speaker = ColdRooms.speaker(p, Vector3(0, GATE.y + 0.92, LONG), 180, steel, 1.7)
	p.men["renn"] = ColdRooms.voice_at(Vector3(0, GATE.y + 0.92, LONG - 0.1))
	p.add_child(p.men["renn"])
	p.on_air = ["renn"]


## Two door leaves that slide apart: [node, x when it's shut, x when it's open].
func _pair(size: Vector2, at: Vector3, thick: float) -> Array:
	var out := []
	for s: float in [-1.0, 1.0]:
		var n := Node3D.new()
		p.add_child(n)
		var w := size.x * 0.5
		VetKit.box(n, Vector3(w, size.y, thick), Vector3(0, size.y * 0.5, 0), steel.mat("door"))
		for z: float in [-1.0, 1.0]:
			VetKit.box(n, Vector3(0.07, size.y - 0.02, 0.02), Vector3(-s * (w * 0.5 - 0.035), size.y * 0.5, z * (thick * 0.5 + 0.01)), steel.mat("trim"))
			for y: float in [size.y * 0.22, size.y * 0.78]:
				VetKit.box(n, Vector3(w - 0.20, 0.10, 0.03), Vector3(s * 0.04, y, z * (thick * 0.5 + 0.012)), steel.mat("trim"))
		VetKit.weld(n)
		n.position = at + Vector3(s * w * 0.5, 0, 0)
		out.append([n, s * w * 0.5, s * (w * 1.5 - 0.06)])
	return out


# ================================================================ outside

const SKY := "
shader_type spatial;
render_mode unshaded, cull_front, fog_disabled, shadows_disabled;
uniform float flash = 0.0;
varying vec3 d;
float h(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 45758.5); }
float n(vec2 p) { vec2 i = floor(p); vec2 f = smoothstep(0.0, 1.0, fract(p)); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void vertex() { d = VERTEX; }
void fragment() {
	vec3 v = normalize(d);
	float up = clamp(v.y, 0.0, 1.0);
	vec2 q = v.xz / (up + 0.28);
	float c = n(q * 1.6 + TIME * 0.01) * 0.6 + n(q * 4.1) * 0.3 + n(q * 9.0) * 0.1;
	vec3 low = vec3(0.150, 0.108, 0.250);
	vec3 high = vec3(0.016, 0.016, 0.040);
	vec3 s = mix(low, high, smoothstep(0.0, 0.55, up)) * (0.55 + 0.9 * c);
	// over there the guns light the cloud from below
	float over = smoothstep(-0.1, 0.9, v.z) * exp(-up * 3.0);
	s += vec3(1.0, 0.55, 0.28) * flash * over * (0.35 + 0.9 * c) * 0.5;
	ALBEDO = s;
}
"

func _outside() -> void:
	var here := Node3D.new()
	p.add_child(here)
	var wall := steel.mat("dark")
	var trim := steel.mat("trim")
	# the wall: smooth, black, no windows, wider than you can see
	for s: float in [-1.0, 1.0]:
		VetKit.box(here, Vector3(90, HIGH + 0.6, THICK), Vector3(s * (45.0 + DOOR.x * 0.5), HIGH * 0.5 - 0.3, THICK * 0.5), steel.mat("wall"))
		VetKit.box(here, Vector3(0.22, DOOR.y + 0.2, THICK + 0.24), Vector3(s * (DOOR.x * 0.5 + 0.11), (DOOR.y + 0.2) * 0.5, THICK * 0.5), trim)
		p.wall_between(Vector2(s * DOOR.x * 0.5, THICK * 0.5), Vector2(s * 14.0, THICK * 0.5), THICK)
	VetKit.box(here, Vector3(DOOR.x, HIGH - DOOR.y, THICK), Vector3(0, (HIGH + DOOR.y) * 0.5, THICK * 0.5), steel.mat("wall"))
	VetKit.box(here, Vector3(DOOR.x + 0.66, 0.24, THICK + 0.24), Vector3(0, DOOR.y + 0.12, THICK * 0.5), trim)
	# a hood over the door with a line of light under it
	VetKit.box(here, Vector3(DOOR.x + 1.4, 0.12, 0.9), Vector3(0, DOOR.y + 0.72, -0.40), trim)
	ColdRooms.quiet(VetKit.box(here, Vector3(DOOR.x + 0.9, 0.025, 0.06), Vector3(0, DOOR.y + 0.645, -0.62), _dim_glow()))
	# the panel beside it
	VetKit.box(here, Vector3(0.34, 0.52, 0.12), Vector3(-DOOR.x * 0.5 - 0.72, 1.32, -0.06), trim)
	VetKit.box(here, Vector3(0.26, 0.42, 0.03), Vector3(-DOOR.x * 0.5 - 0.72, 1.32, -0.13), wall)
	# the sill, and the slab you stand on
	VetKit.box(here, Vector3(DOOR.x + 0.4, 0.10, 1.3), Vector3(0, -0.05, 0.2), trim)
	VetKit.box(here, Vector3(11, 0.4, 7.4), Vector3(0, -0.204, -3.7), _slab())      # (a hair under the sill: they stand on it, not over it)
	VetKit.weld(here)
	_panel = ColdRooms.pane(Color("ff5136"), 1.2)
	ColdRooms.quiet(VetKit.box(p, Vector3(0.20, 0.035, 0.01), Vector3(-DOOR.x * 0.5 - 0.72, 1.47, -0.148), _panel))
	for i in 12:
		ColdRooms.quiet(VetKit.box(p, Vector3(0.040, 0.026, 0.012), Vector3(-DOOR.x * 0.5 - 0.72 + (i % 4 - 1.5) * 0.052, 1.39 - (i / 4) * 0.042, -0.148), _key_mat()))
	VetKit.words(p, "9", Vector3(DOOR.x * 0.5 + 1.45, 2.3, -0.015), 180, 0.0062, Color("6d86a6"), 160, 1.0)
	VetKit.words(p, "LOADING", Vector3(DOOR.x * 0.5 + 1.45, 1.55, -0.015), 180, 0.0030, Color("6d86a6"), 72, 1.0)
	VetKit.words(p, "COLD STORE NINE", Vector3(0, DOOR.y + 0.42, -0.135), 180, 0.0024, Color("8fa8c8"), 72, 1.0)
	_leaves = _pair(DOOR, Vector3(0, 0, THICK * 0.55), 0.2)
	_way_out = [Transform2D(0.0, Vector2(0, THICK * 0.55)), Vector2(DOOR.x * 0.5, 0.2)]
	p.boxes.append(_way_out)
	# the ground, the sky, a few needles of rock
	# (flat round the slab and rougher further out: no mud comes up through it)
	var ground := VetKit.ground(p, "brown_mud_03", Color("2a2734"), 130.0, 3.4, 0.9, 0.08)
	ground.position = Vector3(0, -0.25, -3.7)
	var dome := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 160.0
	ball.height = 320.0
	ball.radial_segments = 24
	ball.rings = 12
	dome.mesh = ball
	_sky = CineKit.shader_mat(SKY, {})
	dome.material_override = _sky
	ColdRooms.quiet(dome)
	p.add_child(dome)
	var rocks := Node3D.new()
	p.add_child(rocks)
	var rock := VetKit.worn(Color("17151f"), 3.0, 0.8, 0.75, 0.0, 0.0)
	var r := RandomNumberGenerator.new()
	r.seed = 24
	for i in 16:
		var a := deg_to_rad(r.randf_range(98, 262))
		var d := r.randf_range(20, 60)
		var tall := r.randf_range(4, 17)
		var n := VetKit.lathe(rocks, [[tall * 0.16, 0.0], [tall * 0.13, tall * 0.24], [tall * 0.085, tall * 0.5], [tall * 0.05, tall * 0.78], [0.0, tall]], rock, Vector3(sin(a) * d, -0.6, cos(a) * d), 6)
		n.rotation_degrees = Vector3(r.randf_range(-9, 9), r.randf_range(0, 360), r.randf_range(-9, 9))
	VetKit.weld(rocks)
	_mist = VetHaze.make(p, AABB(Vector3(-16, -0.2, -26), Vector3(32, 1.7, 25)), 90, 4.6, Color("5a5280"), 0.075)
	_mist.flow = Vector3(0.22, 0, 0.05)
	p.wall_between(Vector2(-5.6, -8), Vector2(-5.6, 0.4), 0.2)
	p.wall_between(Vector2(5.6, -8), Vector2(5.6, 0.4), 0.2)
	p.wall_between(Vector2(-5.6, -7.4), Vector2(5.6, -7.4), 0.2)


var _panel: ShaderMaterial
var _hood: ShaderMaterial

func _dim_glow() -> ShaderMaterial:
	_hood = ColdRooms.pane(ColdRooms.COLD, 1.5)
	return _hood


func _key_mat() -> ShaderMaterial:
	if _keys == null:
		_keys = ColdRooms.pane(Color("9db4d2"), 0.30)
	return _keys

var _keys: ShaderMaterial


func _slab() -> Material:
	return VetKit.worn(Color("23252d"), 2.0, 0.9, 0.35, 0.1, 0.0)


# ================================================================ light

func _lamp(l: Light3D) -> Light3D:
	_lamps.append([l, l.light_energy])
	return l


func _lights() -> void:
	# from the ceiling, straight down: they throw the men's shadows
	for i in 3:
		var z := 3.8 + i * 6.8
		var s := ShipKit.spot(p, Vector3(0, HIGH - 0.6, z), Vector3(0, 0, z + 0.4), ColdRooms.COLD, 5.2, 27, 17.0, true)
		s.spot_attenuation = 0.35
		s.spot_angle_attenuation = 0.7
		s.light_specular = 0.7
		s.distance_fade_begin = 60.0
		s.distance_fade_shadow = 24.0
		s.shadow_blur = 2.0
		_lamp(s)
	# and what the shelves' own lines give
	for i in 4:
		_lamp(ShipKit.lamp(p, Vector3(0, 3.1, 3.0 + i * 5.2), Color("a9c4ee"), 1.15, 6.8, false))
	for i in 3:
		_lamp(ShipKit.lamp(p, Vector3(0, 8.6, 4.0 + i * 6.6), Color("8fb0e6"), 1.5, 8.5, false))
	var gate := _lamp(ShipKit.lamp(p, Vector3(0, 3.3, LONG - 1.1), ColdRooms.COLD, 1.1, 4.4, false))
	gate.light_specular = 0.6
	# outside: the line under the hood, and what the night gives
	var hood := ShipKit.spot(p, Vector3(0, DOOR.y + 0.5, -0.8), Vector3(0, 0, -2.6), ColdRooms.COLD, 4.2, 62, 8.5, true)
	hood.spot_attenuation = 0.6
	# (and what comes back off the ground: the door and the wall round it are there to be seen)
	for e in [[0.0, 0.5, -3.1, 1.5, 7.0], [-3.4, 2.7, -1.7, 1.1, 5.0], [3.4, 2.7, -1.7, 1.1, 5.0]]:
		ShipKit.lamp(p, Vector3(e[0], e[1], e[2]), Color("9db8e6"), e[3], e[4], false).light_specular = 0.35
	var violet := ShipKit.lamp(p, Vector3(-5.5, 2.2, -8.5), Color("8a6cff"), 2.6, 15.0, false)
	violet.light_specular = 0.6
	var teal := ShipKit.lamp(p, Vector3(6.5, 0.9, -6.5), Color("3fd0c8"), 1.5, 11.0, false)
	teal.light_specular = 0.6
	# the light that falls out once it's open
	_spill = ShipKit.spot(p, Vector3(0, 6.4, 7.5), Vector3(0, 0.0, -2.6), ColdRooms.COLD, 0.0, 26, 20.0, true)
	_spill.spot_attenuation = 0.2
	_spill.distance_fade_begin = 60.0
	_spill.distance_fade_shadow = 40.0
	_cold = VetHaze.make(p, AABB(Vector3(-HALF, -0.05, -4.0), Vector3(HALF * 2.0, 0.85, LONG + 3.0)), 90, 2.0, Color("b9cdec"), 0.055)
	_cold.flow = Vector3(0, 0, -0.10)
	ColdRooms.motes(p, AABB(Vector3(-2.2, 0.4, 2), Vector3(4.4, 7, 18)), 110)
	for z: float in [3.6, 8.4, 13.2, 18.0]:
		_burst.append([ColdRooms.dust(p, Vector3(0, HIGH - 0.7, z), Vector3(2.0, 0.1, 2.6), 26, 6.0), ColdRooms.dust(p, Vector3(0, 6.4, z), Vector3(2.2, 0.8, 2.6), 12, 4.6, Color(0.62, 0.70, 0.82, 0.10)), ColdRooms.grit(p, Vector3(0, 7.5, z), Vector3(2.2, 0.3, 2.6), 44, 7.5)])


# ================================================================ where everybody is

func _where() -> void:
	p.start = "out"
	# out in the dark, before the door
	p.mark("out", Vector3(0.35, 0, -4.7), 0.0)
	p.mark("panel", Vector3(-DOOR.x * 0.5 - 0.72, 0, -0.62), 0.0)
	p.mark("jamb", Vector3(DOOR.x * 0.5 + 0.75, 0, -0.95), -62.0)
	p.mark("wait1", Vector3(-1.75, 0, -3.2), 14.0)
	p.mark("wait2", Vector3(2.2, 0, -3.5), -20.0)
	p.mark("wait3", Vector3(-1.15, 0, -5.7), 176.0)
	p.mark("wait4", Vector3(-3.5, 0, -4.5), 152.0)
	p.mark("wait5", Vector3(3.9, 0, -4.9), -165.0)
	p.mark("wait6", Vector3(1.6, 0, -6.1), 200.0)
	# between the shelves
	p.mark("sill_l", Vector3(-0.95, 0, 1.6), 0.0)
	p.mark("sill_r", Vector3(0.95, 0, 1.6), 0.0)
	# (before the doorway: round its corner, not through it with half a rifle)
	p.mark("step_l", Vector3(-1.30, 0, -1.05), 0.0)
	p.mark("step_r", Vector3(1.25, 0, -1.10), 0.0)
	p.mark("in", Vector3(0.05, 0, 2.6), 0.0)
	p.mark("mid", Vector3(0.1, 0, 10.4), 0.0)
	p.mark("lead", Vector3(-1.05, 0, 13.2), 6.0)
	p.mark("cover", Vector3(1.25, 0, 14.6), -5.0)
	p.mark("read", Vector3(HALF - 0.43, 0, 6.32), 90.0)
	p.mark("feel", Vector3(-HALF + 0.36, 0, 8.75), -90.0)
	p.mark("back", Vector3(-0.75, 0, 4.3), 183.0)
	p.mark("side1", Vector3(1.35, 0, 11.0), 24.0)
	p.mark("side2", Vector3(-1.5, 0, 11.0), -34.0)
	p.mark("side3", Vector3(1.0, 0, 8.3), 12.0)
	p.mark("door", Vector3(0, 0, LONG - 2.6), 0.0)
	# things to look at
	p.mark("form", Vector3(HALF, 1.62, 6.1))
	p.mark("shelf_l", Vector3(-HALF, 3.9, 7.6))
	p.mark("tops", Vector3(1.5, 11.5, 13.5))
	p.mark("tops2", Vector3(-2.6, 9.6, 14.0))
	p.mark("tops3", Vector3(2.8, 8.2, 11.0))
	p.mark("speaker", Vector3(0, GATE.y + 0.92, LONG))
	p.mark("dark", Vector3(0, 1.5, LONG + 9.0))
	p.mark("ajar", Vector3(0, 1.7, THICK))
	# the corner cameras
	var all := AABB(Vector3(-5, -1, 0.6), Vector3(10, 16, LONG + 12))
	p.camera("out", Vector3(4.7, 2.3, -6.6), "lead", 58, AABB(Vector3(-6, -1, -9), Vector3(12, 6, 9.7)))
	p.camera("low", Vector3(-1.75, 0.55, 17.6), Vector3(0.25, 3.3, 5.0), 74, AABB(Vector3(-4, -1, 0.6), Vector3(8, 6, 6.4)))
	p.camera("gate", Vector3(1.9, 2.9, 5.6), "lead", 62, all)
	p.camera("high", Vector3(-1.8, 7.4, 2.4), "lead", 62)
	p.camera("voice", Vector3(-1.5, 1.7, LONG - 5.0), Vector3(0.2, GATE.y + 0.45, LONG), 52)


# ================================================================ a frame

func tick(dt: float) -> void:
	if _goes_dark >= 0.0 and _goes_dark < 0.8:
		_goes_dark += dt
		p.env.tonemap_exposure = 1.35 * (1.0 - smoothstep(0.0, 0.8, _goes_dark))
		if _goes_dark >= 0.8:
			p.done.emit("up")
	_cold.tick(dt)
	_mist.tick(dt)
	if _opens >= 0.0:
		_opens += dt
		_open = ColdRooms.eased((_opens - 0.25) / 2.6)
		for e in _leaves:
			(e[0] as Node3D).position.x = lerpf(e[1], e[2], _open)
		if _open > 0.55 and _way_out in p.boxes:
			p.boxes.erase(_way_out)
			p.done.emit("open")
		_cold.flow = Vector3(0, 0, -0.10 - 0.55 * exp(-maxf(0.0, _opens - 1.0) * 0.35) * clampf(_opens - 0.4, 0.0, 1.0))
	_spill.light_energy = 6.5 * _open
	if _gate >= 0.0:
		_gate += dt
		var k := ColdRooms.eased((_gate - 0.15) / 1.7)
		for e in _gates:
			(e[0] as Node3D).position.x = lerpf(e[1], e[2], k)
		if k > 0.7 and _gate_box in p.boxes:
			p.boxes.erase(_gate_box)
			p.done.emit("gate")
	# a draught, or the guns: the forms stir, the lamps dip
	var draught := 0.0
	if _opens >= 0.0:
		draught = 0.75 * smoothstep(0.4, 1.4, _opens) * exp(-maxf(0.0, _opens - 1.6) * 0.42)
	_shiver = maxf(0.0, _shiver - dt * 0.45)
	sheets.set_shader_parameter("stir", clampf(draught + _shiver, 0.0, 1.0))
	_dip = maxf(0.0, _dip - dt * 1.8)
	var burn := 1.0 - _dip * (0.45 + 0.35 * sin(p.t * 61.0) * sin(p.t * 23.0))
	for e in _lamps:
		(e[0] as Light3D).light_energy = float(e[1]) * burn
	steel.burn(burn)
	_glow.set_shader_parameter("power", 1.25 * burn)
	_pads.set_shader_parameter("power", 0.62 * burn)
	(_glows[0] as ShaderMaterial).set_shader_parameter("power", 2.1 * burn)
	sheets.set_shader_parameter("light", burn)
	_flash = maxf(0.0, _flash - dt * 2.4)
	_sky.set_shader_parameter("flash", _flash)
	ColdRooms.speaks(speaker, p, dt)


## One of Bulwark's: `k` how near it is, 0 to 1.
func hit(k: float) -> void:
	_flash = 0.5 + 0.5 * k
	_shiver = maxf(_shiver, 0.30 + 0.5 * k)
	_dip = maxf(_dip, k * 0.8)
	for i in _burst.size():
		if k > 0.35 or i % 2 == p.rng.randi() % 2:
			for x: CPUParticles3D in _burst[i]:
				x.restart()


func cue(what: String, args: Array) -> bool:
	match what:
		"open":
			_opens = 0.0
			_panel.set_shader_parameter("glow", Vector3(0.75, 1.0, 0.9))
			Sfx.play_from("ramp_move", p, Vector3(0, 2, 0), -6.0, 0.02, 0.8, -2.0)
			return true
		"wide":
			# (it stands open already: a scene that begins inside)
			_opens = 9.0
			return true
		"gate":
			_gate = 0.0
			Sfx.play_from("field_door", p, Vector3(0, 1.6, LONG), -4.0, 0.0, 0.85, -1.0)
			return true
		"up":
			_up()
			return true
		"press":
			_press(String(args[0]))
			return true
		"reads":
			_reads(String(args[0]))
			return true
		"feels":
			_feels(String(args[0]))
			return true
		"hands":
			# (back to what his clip does with them)
			var h := p.hands_of(String(args[0])) as ShipHands
			if h != null:
				h.free_up()
			return true
		"speaker":
			ColdRooms.talks(speaker, p, args.is_empty() or String(args[0]) != "off")
			return true
	return false


## The view leaves your eyes and goes up into the fight (ColdRise). Without one
## that waits for it the picture goes dark.
func _up() -> void:
	var rise := VetRise.waits as ColdRise
	if rise == null or p.stage == null:
		_goes_dark = 0.0
		return
	rise.up.connect(func(): p.done.emit("up"), CONNECT_ONE_SHOT)
	rise.go(p.stage)


# ================================================================ hands on things

## The keys beside the loading door: his left hand, a finger at a time.
func _press(id: String) -> void:
	var h := p.hands_of(id) as ShipHands
	if h == null:
		return
	var began: float = p.t
	h.to("l", "keys", func() -> Array:
		var u: float = maxf(0.0, (p.t - began - 0.5) / 0.42)
		var i := clampi(floori(u), 0, 5)
		var f := u - i
		# (over to the next one, and only then down on it; the last one he keeps down)
		var over: Vector2 = (KEYS[maxi(i - 1, 0)] as Vector2).lerp(KEYS[i], TrooperRig.ease(clampf(f / 0.5, 0.0, 1.0)))
		var on := smoothstep(0.45, 0.65, f) * (1.0 - (smoothstep(0.75, 1.0, f) if i < 5 else 0.0)) if u > 0.0 else 0.0
		var key := Vector3(-DOOR.x * 0.5 - 0.72 + over.x, 1.30 + over.y, -0.215 + 0.045 * on)
		# (and then his hand comes away from the wall: let go there it falls into it)
		key += Vector3(0.04, -0.07, -0.20) * smoothstep(5.8, 6.7, u)
		return p.his_way(h.rig, key, Vector3(0.12, 0.86, 0.5), Vector3(0, -0.35, 1.0), 0.32), 0.7, Vector3(0.75, -0.7, -0.1))


## He takes the form that hangs there by its edge, and turns it to the light.
func _reads(id: String) -> void:
	var h := p.hands_of(id) as ShipHands
	if h == null:
		return
	# (from below, by its left corner: his fingers behind it, his thumb before it, his arm past the post)
	h.to("l", "form", func() -> Array:
		return p.his_way(h.rig, Vector3(HALF + 0.136, 1.405, 6.10), Vector3(0.15, 0.85, 0.45), Vector3(-1.0, 0.05, 0.0), 0.30) + [0.5], 0.9, Vector3(0.45, -0.85, -0.2))
	h.lean = 7.0


## His palm on the empty tube, at the edge of the pane.
func _feels(id: String) -> void:
	var h := p.hands_of(id) as ShipHands
	if h == null:
		return
	h.to("l", "pane", func() -> Array:
		return p.his_way(h.rig, Vector3(-HALF - 0.04, 1.42, 8.92), Vector3(-0.35, 0.94, 0.1), Vector3(-1.0, 0.0, 0.0), 0.12), 1.0, Vector3(0.75, -0.7, -0.2))
