class_name ColdCells
extends RefCounted
## The last cell block of Cold Store Nine ([place cold_store cells]): a short
## corridor, a cell across the end of it and one on either side, bars of bright
## steel that go up into the ceiling, a form beside each. Everything is wiped
## and squared up, down to the bowls of soup. In is +z.
##
##   [do hold hatch]    both his hands on the bars, until they go up
##   [do unlock]        the lock's lamp turns, and the bars go up ([wait_cue unlock])
##   [do sits ID]       he sits on the edge of a bunk (his mark is one)
##   [do point gauge]   he points at a pair of legs ([do hands gauge]: enough)
##   [do line ID ID..]  who comes out behind whom
##   [do eyes ID WHO]   whom one of them looks at, once they're off ("off": where he's going)
##   [do out]           they set off, a hand on the shoulder in front ([wait_cue out]
##                      once they're past you)
##   [do speaker on|off] his loudspeaker over the way out: "Renn: ..." comes from there

const ColdPoint := preload("res://scripts/cold/cold_rooms_point.gd")
const HALF := 2.0                 # half the corridor
const HIGH := 3.3
const BACK := -3.4                # the door you came by
const FRONT := 7.6                # the bars across the end
const DEEP := 3.0
const SIDE := Vector2(3.4, 6.2)   # the bars at the sides, from z to z
const STEP := 0.13                # from one bar to the next
const SEAT := 0.43
const KEYS := [Vector2(1.27, 6.97), Vector2(1.32, 6.88), Vector2(1.23, 6.92), Vector2(1.39, 6.92)]     # on the lock: how high, and z

var p                             # the place (cold_store.gd)
var steel := ColdRooms.Steel.new()
var chain: ColdChain
var _speaker := {}
var _glow: ShaderMaterial
var _locks: ShaderMaterial        # the lamps over the cells
var _gates: Array = []            # [node, how far up it goes, seconds late, its box]
var _opens := -1.0
var _lamps: Array = []
var _dust: Array = []
var _dip := 0.0
var _forms: ShaderMaterial
var _shiver := 0.0
var _seats: Array = []            # who sits (LiveMan)
var _line: Array = []
var _past := false
var _clear := false
var _shook := 0.0


func _init(place: LiveSet) -> void:
	p = place


func build() -> void:
	for s: float in [-1.0, 1.0]:
		steel.line(Vector3(s * (HALF - 0.05), HIGH - 0.10, BACK), Vector3(s * (HALF - 0.05), HIGH - 0.10, FRONT), 1.0, 0.03)
		steel.line(Vector3(s * (HALF + 0.3), 2.60, SIDE.x), Vector3(s * (HALF + 0.3), 2.60, SIDE.y), 0.8, 0.03)
	steel.line(Vector3(-HALF, 2.62, FRONT + 0.25), Vector3(HALF, 2.62, FRONT + 0.25), 1.0, 0.03)
	steel.line(Vector3(-1.2, 2.75, FRONT + DEEP - 0.1), Vector3(1.2, 2.75, FRONT + DEEP - 0.1), 1.2, 0.05)
	_glow = ColdRooms.pane(ColdRooms.COLD, 1.3)
	_locks = ColdRooms.pane(Color("ff4a30"), 1.7)
	_forms = ColdRooms.paper()
	_corridor()
	_cell_end()
	_cell_side(1.0)
	_cell_side(-1.0)
	_lights()
	_where()
	chain = ColdChain.new(p)
	chain.sees = true
	chain.arm = 0.70
	chain.in_the_way = func() -> Vector2: return p.stage.you_at() if p.stage != null else Vector2(99, 99)


# ================================================================ steel

func _corridor() -> void:
	var here := Node3D.new()
	p.add_child(here)
	var wall := steel.mat("wall")
	var trim := steel.mat("trim")
	var dark := steel.mat("dark")
	var l := FRONT - BACK
	for i in 2:
		ColdRooms.quiet(VetKit.box(here, Vector3(HALF * 2.0, 0.1, l * 0.5), Vector3(0, -0.05, BACK + l * (0.25 + 0.5 * i)), steel.mat("floor")))
	VetKit.box(here, Vector3(HALF * 2.0, 0.14, l), Vector3(0, HIGH + 0.07, BACK + l * 0.5), dark)
	for s: float in [-1.0, 1.0]:
		VetKit.box(here, Vector3(0.3, HIGH, SIDE.x - BACK), Vector3(s * (HALF + 0.15), HIGH * 0.5, (BACK + SIDE.x) * 0.5), wall)
		VetKit.box(here, Vector3(0.3, HIGH, FRONT - SIDE.y), Vector3(s * (HALF + 0.15), HIGH * 0.5, (FRONT + SIDE.y) * 0.5), wall)
		VetKit.box(here, Vector3(0.3, HIGH - 2.72, SIDE.y - SIDE.x), Vector3(s * (HALF + 0.15), (HIGH + 2.72) * 0.5, (SIDE.y + SIDE.x) * 0.5), wall)
		# ribs, a skirting, the line of light along the ceiling
		for z: float in [BACK + 0.12, -1.0, 1.3, SIDE.x - 0.12, SIDE.y + 0.12, FRONT - 0.12]:
			VetKit.box(here, Vector3(0.10, HIGH, 0.24), Vector3(s * (HALF - 0.03), HIGH * 0.5, z), trim)
		for e: Vector2 in [Vector2(BACK, SIDE.x), Vector2(SIDE.y, FRONT)]:
			VetKit.box(here, Vector3(0.05, 0.14, e.y - e.x), Vector3(s * (HALF - 0.02), 0.07, (e.x + e.y) * 0.5), trim)
		VetKit.box(here, Vector3(0.18, 0.07, l), Vector3(s * (HALF - 0.09), HIGH - 0.035, BACK + l * 0.5), trim)
		ColdRooms.quiet(VetKit.box(here, Vector3(0.035, 0.02, l - 0.4), Vector3(s * (HALF - 0.09), HIGH - 0.08, BACK + l * 0.5), _glow))
		p.wall_between(Vector2(s * (HALF + 0.15), BACK - 3.0), Vector2(s * (HALF + 0.15), SIDE.x), 0.3)
		p.wall_between(Vector2(s * (HALF + 0.15), SIDE.y), Vector2(s * (HALF + 0.15), FRONT + DEEP), 0.3)
	# the way you came: a doorway, and the dark corridor behind it
	for s: float in [-1.0, 1.0]:
		VetKit.box(here, Vector3(HALF - 1.15, HIGH, 0.24), Vector3(s * (HALF + 1.15) * 0.5, HIGH * 0.5, BACK), wall)
		VetKit.box(here, Vector3(0.12, 2.6, 0.34), Vector3(s * 1.21, 1.3, BACK), trim)
		VetKit.box(here, Vector3(0.2, HIGH, 5.0), Vector3(s * 1.9, HIGH * 0.5, BACK - 2.6), wall)
		p.wall_between(Vector2(s * 1.15, BACK), Vector2(s * 2.2, BACK), 0.24)
		p.wall_between(Vector2(s * 1.9, BACK), Vector2(s * 1.9, BACK - 5.0), 0.2)
	VetKit.box(here, Vector3(2.3, HIGH - 2.5, 0.24), Vector3(0, (HIGH + 2.5) * 0.5, BACK), wall)
	VetKit.box(here, Vector3(2.7, 0.14, 0.36), Vector3(0, 2.55, BACK), trim)
	ColdRooms.quiet(VetKit.box(here, Vector3(1.6, 0.03, 0.03), Vector3(0, 2.66, BACK + 0.14), _glow))
	VetKit.box(here, Vector3(4.0, 0.1, 5.0), Vector3(0, -0.05, BACK - 2.6), steel.mat("floor"))
	VetKit.box(here, Vector3(4.0, 0.1, 5.0), Vector3(0, HIGH, BACK - 2.6), dark)
	VetKit.box(here, Vector3(4.0, HIGH, 0.2), Vector3(0, HIGH * 0.5, BACK - 5.1), wall)
	p.solid(Vector3(0, 0, BACK - 5.0), Vector3(4, 1, 0.3))
	VetKit.weld(here)
	# the lock: a box on the pier between the cells at your right, with the
	# lamp that matters
	var lock := Node3D.new()
	p.add_child(lock)
	lock.position = Vector3(-HALF + 0.02, 1.32, 6.92)
	lock.rotation_degrees.y = 90
	VetKit.box(lock, Vector3(0.36, 0.56, 0.10), Vector3(0, 0, 0.05), trim)
	VetKit.box(lock, Vector3(0.28, 0.46, 0.03), Vector3(0, 0, 0.11), dark)
	for i in 9:
		VetKit.box(lock, Vector3(0.050, 0.040, 0.014), Vector3((i % 3 - 1) * 0.066, 0.02 - (i / 3) * 0.056, 0.128), trim)
	VetKit.weld(lock)
	ColdRooms.quiet(VetKit.box(lock, Vector3(0.20, 0.045, 0.01), Vector3(0, 0.15, 0.128), _locks))
	var over := Vector3(0, 2.97, BACK + 0.12)
	_speaker = ColdRooms.speaker(p, over, 0, steel, 0.95)
	p.men["renn"] = ColdRooms.voice_at(over + Vector3(0, 0, 0.12))
	p.add_child(p.men["renn"])
	p.on_air = ["renn"]
	p.mark("speaker", over)
	VetKit.words(p, "BLOCK %d" % int(Cold.state().get("block", 3)), Vector3(HALF - 0.012, 2.0, 1.95), -90, 0.0030, Color("6d86a6"), 72, 1.0)
	VetKit.words(p, "9-C", Vector3(-HALF + 0.012, 2.0, 1.95), 90, 0.0034, Color("6d86a6"), 72, 1.0)


## A grate of bars from x a to b, standing in z 0: it goes up all in one.
func _bars(at: Transform3D, a: float, b: float, late: float) -> void:
	var n := Node3D.new()
	p.add_child(n)
	n.transform = at
	var bright := VetKit.worn(Color("8496aa"), 1.0, 0.12, 0.24, 0.75, 0.0)
	var i := 0
	var x := a + STEP * 0.5
	while x < b:
		VetKit.rod(n, Vector3(x, 0.02, 0), Vector3(x, 2.74, 0), 0.0165, bright)
		x += STEP
		i += 1
	for y: float in [0.10, 0.92, 1.86, 2.60]:
		VetKit.box(n, Vector3(b - a, 0.055, 0.020), Vector3((a + b) * 0.5, y, -0.014), steel.mat("trim"))
	VetKit.weld(n)
	var box_ := [Transform2D(-at.basis.get_euler().y, Vector2(at.origin.x, at.origin.z)) * Transform2D(0.0, Vector2((a + b) * 0.5, 0)), Vector2((b - a) * 0.5, 0.08)]
	p.boxes.append(box_)
	_gates.append([n, 2.62, late, box_, at.origin.y])


func _bunk(up: Node3D, at: Vector3, yaw: float, long := 2.0, neat := false) -> void:
	var n := Node3D.new()
	up.add_child(n)
	n.position = at
	n.rotation_degrees.y = yaw
	var trim := steel.mat("trim")
	VetKit.box(n, Vector3(long, 0.07, 0.72), Vector3(0, SEAT - 0.09, 0), trim)
	VetKit.box(n, Vector3(long, 0.05, 0.05), Vector3(0, SEAT - 0.11, 0.35), steel.mat("dark"))
	for x: float in [-long * 0.5 + 0.12, long * 0.5 - 0.12]:
		VetKit.box(n, Vector3(0.06, SEAT - 0.10, 0.60), Vector3(x, (SEAT - 0.10) * 0.5, -0.03), steel.mat("dark"))
	VetKit.box(n, Vector3(long - 0.06, 0.055, 0.68), Vector3(0, SEAT - 0.028, 0), VetKit.worn(Color("3c4754"), 0.8, 0.25, 0.95, 0.0, 0.0))
	var wool := VetKit.worn(Color("59636f"), 0.6, 0.3, 1.0, 0.0, 0.0)
	# a blanket, folded to a hand's breadth, square to the edge
	var side := long * 0.5 - 0.30
	for i in 3:
		VetKit.box(n, Vector3(0.42, 0.022, 0.50), Vector3(side, SEAT + 0.011 + i * 0.023, -0.04), wool)
	if neat:
		VetKit.box(n, Vector3(0.36, 0.06, 0.40), Vector3(-side, SEAT + 0.03, -0.04), VetKit.worn(Color("8f99a3"), 0.6, 0.2, 1.0, 0.0, 0.0))


## A bowl of his soup: grey, full, a spoon laid straight across.
func _bowl(up: Node3D, at: Vector3) -> void:
	var grey := VetKit.worn(Color("aab4bd"), 1.0, 0.08, 0.35, 0.3, 0.0)
	VetKit.lathe(up, [[0.0, 0.0], [0.040, 0.0], [0.046, 0.012], [0.080, 0.050], [0.088, 0.062], [0.083, 0.062], [0.074, 0.050], [0.0, 0.040]], grey, at, 24)
	var soup := StandardMaterial3D.new()
	soup.albedo_color = Color("4a4a2a")
	soup.roughness = 0.12
	VetKit.lathe(up, [[0.078, 0.052], [0.0, 0.052]], soup, at, 24)
	VetKit.box(up, Vector3(0.20, 0.004, 0.012), at + Vector3(0.02, 0.066, 0.0), grey)
	VetKit.box(up, Vector3(0.036, 0.006, 0.026), at + Vector3(-0.086, 0.066, 0.0), grey)


func _cell_end() -> void:
	var here := Node3D.new()
	p.add_child(here)
	var wall := steel.mat("wall")
	var trim := steel.mat("trim")
	var mid := FRONT + DEEP * 0.5
	ColdRooms.quiet(VetKit.box(here, Vector3(HALF * 2.0, 0.1, DEEP), Vector3(0, -0.05, mid), steel.mat("floor")))
	VetKit.box(here, Vector3(HALF * 2.0, 0.12, DEEP), Vector3(0, 2.86, mid), steel.mat("dark"))
	VetKit.box(here, Vector3(HALF * 2.0, 2.9, 0.2), Vector3(0, 1.45, FRONT + DEEP + 0.1), wall)
	for s: float in [-1.0, 1.0]:
		VetKit.box(here, Vector3(0.3, 2.9, DEEP), Vector3(s * (HALF + 0.15), 1.45, mid), wall)
		VetKit.box(here, Vector3(0.16, 2.74, 0.20), Vector3(s * (HALF - 0.08), 1.37, FRONT), trim)
		_bunk(here, Vector3(s * (HALF - 0.38), 0, FRONT + 1.72), -90.0 * s, 2.2)
		p.solid(Vector3(s * (HALF - 0.36), 0, FRONT + 1.72), Vector3(0.74, 1, 2.2))
	# the beam the bars go up into, in two halves with the slot between
	for z: float in [-0.10, 0.10]:
		VetKit.box(here, Vector3(HALF * 2.0, 0.62, 0.12), Vector3(0, 3.01, FRONT + z), trim)
	VetKit.box(here, Vector3(HALF * 2.0, 0.03, 0.26), Vector3(0, 0.005, FRONT), trim)
	ColdRooms.quiet(VetKit.box(here, Vector3(HALF * 2.0 - 0.4, 0.022, 0.03), Vector3(0, 2.71, FRONT + 0.18), _glow))
	ColdRooms.quiet(VetKit.box(here, Vector3(2.4, 0.05, 0.05), Vector3(0, 2.74, FRONT + DEEP - 0.06), _glow))
	ColdRooms.quiet(VetKit.box(here, Vector3(0.62, 0.05, 0.02), Vector3(0, 2.94, FRONT - 0.17), _locks))
	# where the soup comes in, and the soup
	for i in 4:
		_bowl(here, Vector3(1.14 - i * 0.0, 0.0, FRONT + 0.36 + i * 0.26))
	VetKit.weld(here)
	_bars(Transform3D(Basis.IDENTITY, Vector3(0, 0, FRONT)), -HALF + 0.16, HALF - 0.16, 0.25)
	p.wall_between(Vector2(-HALF, FRONT + DEEP + 0.1), Vector2(HALF, FRONT + DEEP + 0.1), 0.2)
	ColdRooms.forms(p, [[Transform3D(Basis(Vector3.UP, deg_to_rad(-90)), Vector3(HALF - 0.022, 1.66, 6.92)), 5, 0.72], [Transform3D(Basis(Vector3.UP, deg_to_rad(-90)), Vector3(HALF - 0.022, 1.66, 3.02)), 6, 0.66]], _forms)


func _cell_side(s: float) -> void:
	var here := Node3D.new()
	p.add_child(here)
	var wall := steel.mat("wall")
	var trim := steel.mat("trim")
	var l := SIDE.y - SIDE.x
	var z := (SIDE.x + SIDE.y) * 0.5
	var deep := 2.5
	var x := s * (HALF + deep * 0.5 + 0.3)
	ColdRooms.quiet(VetKit.box(here, Vector3(deep + 0.6, 0.1, l), Vector3(x - s * 0.3, -0.05, z), steel.mat("floor")))
	VetKit.box(here, Vector3(deep, 0.12, l), Vector3(x, 2.86, z), steel.mat("dark"))
	VetKit.box(here, Vector3(0.2, 2.9, l), Vector3(s * (HALF + deep + 0.4), 1.45, z), wall)
	for e: float in [SIDE.x - 0.1, SIDE.y + 0.1]:
		VetKit.box(here, Vector3(deep + 0.3, 2.9, 0.2), Vector3(x, 1.45, e), wall)
	for e: float in [SIDE.x + 0.06, SIDE.y - 0.06]:
		VetKit.box(here, Vector3(0.20, 2.74, 0.12), Vector3(s * (HALF + 0.12), 1.37, e), trim)
	for d: float in [0.02, 0.22]:
		VetKit.box(here, Vector3(0.12, 0.30, l), Vector3(s * (HALF + d), 2.86, z), trim)
	ColdRooms.quiet(VetKit.box(here, Vector3(0.03, 0.022, l - 0.3), Vector3(s * (HALF + 0.30), 2.70, z), _glow))
	ColdRooms.quiet(VetKit.box(here, Vector3(0.02, 0.05, 0.62), Vector3(s * (HALF - 0.05), 2.88, z), _locks))
	_bunk(here, Vector3(s * (HALF + deep - 0.10), 0, z), -90.0 * s, 2.3, s < 0.0)
	p.solid(Vector3(s * (HALF + deep - 0.10), 0, z), Vector3(0.74, 1, 2.3))
	if s > 0.0:
		for i in 3:
			_bowl(here, Vector3(HALF + 0.42 + i * 0.26, 0.0, SIDE.x + 0.24))
	VetKit.weld(here)
	_bars(Transform3D(Basis(Vector3.UP, deg_to_rad(90)), Vector3(s * (HALF + 0.12), 0, z)), -l * 0.5 + 0.12, l * 0.5 - 0.12, 0.85 if s > 0.0 else 1.25)
	p.wall_between(Vector2(s * (HALF + deep + 0.4), SIDE.x), Vector2(s * (HALF + deep + 0.4), SIDE.y), 0.2)
	for e: float in [SIDE.x - 0.1, SIDE.y + 0.1]:
		p.wall_between(Vector2(s * (HALF + 0.3), e), Vector2(s * (HALF + deep + 0.4), e), 0.2)


# ================================================================ light

func _lamp(l: Light3D) -> Light3D:
	_lamps.append([l, l.light_energy])
	return l


func _lights() -> void:
	# high at the back of the cell across the end: the bars and the men in it
	# throw their shadows down the corridor, to your feet
	var s := ShipKit.spot(p, Vector3(0.0, 2.70, FRONT + DEEP - 0.35), Vector3(0, 0.25, 3.4), ColdRooms.COLD, 6.5, 47, 11.5, true)
	s.spot_attenuation = 0.45
	s.shadow_blur = 0.8
	s.light_specular = 0.3
	s.distance_fade_shadow = 30.0
	_lamp(s)
	_lamp(ShipKit.lamp(p, Vector3(0, 2.3, FRONT + 1.0), Color("bcd2f4"), 2.6, 4.2, false))
	var r := ShipKit.spot(p, Vector3(HALF + 2.3, 2.66, 4.8), Vector3(HALF - 1.0, 0.2, 4.8), ColdRooms.COLD, 4.2, 52, 6.0, true)
	r.spot_attenuation = 0.5
	r.shadow_blur = 0.8
	_lamp(r)
	_lamp(ShipKit.lamp(p, Vector3(HALF + 1.2, 2.3, 4.5), Color("bcd2f4"), 2.0, 3.8, false))
	_lamp(ShipKit.lamp(p, Vector3(-HALF - 1.3, 2.3, 4.8), Color("9db8e4"), 0.9, 3.4, false))
	# the corridor, from its ceiling
	for z: float in [-1.4, 2.6]:
		_lamp(ShipKit.lamp(p, Vector3(0, HIGH - 0.4, z), Color("a9c4ee"), 1.05, 4.8, false))
	_lamp(ShipKit.lamp(p, Vector3(0.0, 2.5, 6.1), Color("b4cbf2"), 1.5, 4.2, false))
	ShipKit.lamp(p, Vector3(0.6, 2.2, BACK - 3.6), Color("ff6a48"), 0.8, 4.2, false)
	ColdRooms.motes(p, AABB(Vector3(-1.8, 0.3, 0), Vector3(3.6, 2.8, 10)), 70)
	for z: float in [0.0, 4.6]:
		_dust.append(ColdRooms.dust(p, Vector3(0, HIGH - 0.15, z), Vector3(1.6, 0.05, 2.2), 16, 3.6))
		_dust.append(ColdRooms.grit(p, Vector3(0, HIGH - 0.15, z), Vector3(1.6, 0.05, 2.2), 26, HIGH))


# ================================================================ where everybody is

func _where() -> void:
	p.start = "you_in"
	p.mark("you_in", Vector3(-0.98, 0, 3.55), 8.0)
	# your men
	p.mark("lock", Vector3(-HALF + 0.62, 0, 6.78), -90.0)
	p.mark("lock_back", Vector3(-HALF + 0.55, 0, 6.35), 60.0)
	p.mark("door", Vector3(-1.05, 0, BACK + 1.1), 176.0)
	p.mark("by_side", Vector3(1.42, 0, 2.72), 22.0)
	p.mark("pier", Vector3(HALF - 0.55, 0, 6.85), -24.0)
	
	p.mark("wall_r", Vector3(1.55, 0, 0.6), 166.0)
	p.mark("wall_l", Vector3(-1.5, 0, 0.35), 20.0)
	p.mark("hall", Vector3(1.0, 0, BACK - 1.6), 178.0)
	p.mark("empty", Vector3(-HALF + 0.55, 0, 2.05), 40.0)
	# the crews
	p.mark("bars", Vector3(-0.20, 0, FRONT + 0.40), 178.0)
	p.mark("bars_l", Vector3(0.62, 0, FRONT + 0.46), 196.0)
	p.mark("bars_r", Vector3(-1.0, 0, FRONT + 0.52), 160.0)
	p.mark("bunk_l", Vector3(HALF - 0.54, 0, FRONT + 1.45), -90.0)
	p.mark("bunk_r", Vector3(-HALF + 0.54, 0, FRONT + 2.05), 90.0)
	p.mark("lean", Vector3(-0.72, 0, FRONT + DEEP - 0.32), 172.0)
	p.mark("side_bars", Vector3(HALF + 0.52, 0, 4.15), -92.0)
	p.mark("side_bunk", Vector3(HALF + 2.21, 0, 5.15), -90.0)
	p.mark("side_mid", Vector3(HALF + 1.05, 0, 5.72), -120.0)
	# what there is to look at
	p.mark("legs", Vector3(-0.95, 0.55, 6.0))
	p.mark("soup", Vector3(1.14, 0.35, FRONT + 0.6))
	p.mark("lamp_lock", Vector3(0, 2.94, FRONT))
	p.mark("up", Vector3(0.3, 3.2, 3.0))
	p.mark("way_out", Vector3(0, 1.5, BACK - 3.0))
	var all := AABB(Vector3(-5, -1, BACK - 6), Vector3(10, 6, 20))
	p.camera("block", Vector3(1.05, 2.55, 1.9), Vector3(-0.42, 1.0, 7.6), 62, all)
	p.camera("gauge", Vector3(0.40, 1.60, 8.55), Vector3(-0.60, 1.34, 10.3), 48)
	p.camera("tread", Vector3(0.62, 1.5, 7.05), Vector3(1.22, 0.86, 9.1), 48)
	p.camera("out", Vector3(-0.55, 2.35, -2.5), Vector3(0.35, 0.85, 5.0), 60)
	p.camera("inside", Vector3(1.55, 2.35, FRONT + DEEP - 0.3), Vector3(-0.4, 1.0, 5.2), 70)
	p.camera("low", Vector3(-1.45, 0.42, 2.9), Vector3(0.5, 1.25, 8.0), 64)
	p.camera("hatch", Vector3(-0.75, 1.55, 5.75), Vector3(-0.12, 1.42, FRONT + 0.4), 40)


# ================================================================ a frame

func tick(dt: float) -> void:
	if _opens >= 0.0:
		_opens += dt
		var done := true
		for g in _gates:
			var u := clampf((_opens - float(g[2])) / 1.9, 0.0, 1.0)
			(g[0] as Node3D).position.y = float(g[4]) + float(g[1]) * ColdRooms.eased(u)
			if u > 0.80 and g[3] in p.boxes:
				p.boxes.erase(g[3])
			done = done and u >= 1.0
		if _opens > 2.3 and not _clear:
			_clear = true
			p.done.emit("unlock")
	_shiver = maxf(0.0, _shiver - dt * 0.6)
	_forms.set_shader_parameter("stir", _shiver)
	_dip = maxf(0.0, _dip - dt * 1.9)
	var burn := 1.0 - _dip * (0.45 + 0.35 * sin(p.t * 57.0) * sin(p.t * 21.0))
	for e in _lamps:
		(e[0] as Light3D).light_energy = float(e[1]) * burn
	steel.burn(burn)
	_glow.set_shader_parameter("power", 1.3 * burn)
	for m: LiveMan in _seats:
		m.seated = true
	chain.tick(dt)
	ColdRooms.speaks(_speaker, p, dt)
	# (you bump into them, and they into you)
	p.movers = []
	if chain.go:
		for l in chain.links:
			p.movers.append([l.m.pos(), 0.28])
		if not _past and chain.links.size() > 0 and p.stage != null:
			var n := mini(3, chain.links.size()) - 1
			if chain.links[n].m.pos().y < p.stage.you_at().y - 0.6 or chain.t > 14.0:
				_past = true
				p.done.emit("out")


func hit(k: float) -> void:
	_shiver = maxf(_shiver, 0.25 + 0.4 * k)
	_dip = maxf(_dip, k * 0.7)
	for x: CPUParticles3D in _dust:
		x.restart()


func cue(what: String, args: Array) -> bool:
	match what:
		"hold":
			_hold(String(args[0]))
			return true
		"unlock":
			_opens = 0.0
			_locks.set_shader_parameter("glow", Vector3(0.62, 1.0, 0.86))
			Sfx.play_from("door_ram_2", p, Vector3(0, 2.6, FRONT), -10.0, 0.0, 0.8, -4.0)
			for i in _gates.size():
				p.later(float(_gates[i][2]), func() -> void: Sfx.play_from("ramp_move", p, (_gates[i][0] as Node3D).position + Vector3(0, 2.6, 0), -11.0 - i, 0.02, 1.15, -6.0))
			return true
		"press":
			_press(String(args[0]))
			return true
		"sits":
			_sits(String(args[0]))
			return true
		"point":
			_point(String(args[0]))
			return true
		"hands":
			var h = p.hands_of(String(args[0]))
			if h != null:
				h.free_up()
				h.head = Vector2.ZERO
			return true
		"eyes":
			# (once he's in the line: [look] would take him out of it)
			_looks(String(args[0]), String(args[1]))
			return true
		"line":
			_line = args.duplicate()
			return true
		"out":
			_out()
			return true
		"speaker":
			ColdRooms.talks(_speaker, p, args.is_empty() or String(args[0]) != "off")
			return true
	return false


# ================================================================ hands

## Hands round two of the bars, until those go.
func _hold(id: String) -> void:
	var h: ShipHands = p.hands_of(id)
	if h == null:
		return
	var at := h.rig.position
	var side := absf(at.x) > HALF                      # (a cell at the side: its bars run the other way)
	var to_it := Vector3(-signf(at.x), 0, 0) if side else Vector3(0, 0, -1)
	var left := Vector3.UP.cross(to_it)
	for s: String in ["l", "r"]:
		var k := 1.0 if s == "l" else -1.0
		var on := at + left * k * 0.21
		var bar: Vector3
		if side:
			var z := (SIDE.x + SIDE.y) * 0.5
			var first := -(SIDE.y - SIDE.x) * 0.5 + 0.12 + STEP * 0.5
			bar = Vector3(signf(at.x) * (HALF + 0.12), 0, z - first - STEP * roundf((z - on.z - first) / STEP))
		else:
			var first := -HALF + 0.16 + STEP * 0.5
			bar = Vector3(first + STEP * roundf((on.x - first) / STEP), 0, FRONT)
		# (from beside it: his palm on the outer side of the bar, his wrist straight)
		bar += left * k * 0.016
		bar.y = 1.37 if s == "l" else 1.22
		h.to(s, "bar", func() -> Array:
			return p.his_way(h.rig, bar, to_it * 0.90 - left * k * 0.10 + Vector3.UP * 0.30, left * -k, 0.95),
			0.01 if p.t < 0.5 else 0.7, Vector3(0.62, -0.78, -0.1))
	h.lean = 3.0


func _press(id: String) -> void:
	var h: ShipHands = p.hands_of(id)
	if h == null:
		return
	var began: float = p.t
	h.to("l", "keys", func() -> Array:
		var u: float = maxf(0.0, (p.t - began - 0.35) / 0.40)
		var i := clampi(floori(u), 0, 3)
		var f := u - i
		# (over to the next one, and only then down on it; the last one he keeps down)
		var over: Vector2 = (KEYS[maxi(i - 1, 0)] as Vector2).lerp(KEYS[i], TrooperRig.ease(clampf(f / 0.5, 0.0, 1.0)))
		var on := smoothstep(0.45, 0.65, f) * (1.0 - (smoothstep(0.75, 1.0, f) if i < 3 else 0.0)) if u > 0.0 else 0.0
		var key := Vector3(-HALF + 0.205 - 0.04 * on, over.x, over.y)
		return p.his_way(h.rig, key, Vector3(-0.5, 0.86, 0.1), Vector3(-1.0, -0.35, 0.0), 0.32), 0.55, Vector3(0.75, -0.7, -0.1))


func _looks(id: String, at: String) -> void:
	if p.stage == null or p.stage.out(id) or not p.stage.has_man(id):
		return
	var m: LiveMan = p.stage.men[p.stage.key(id)]
	m.look = null
	m.next_look = Vector3.INF
	m.looks = Vector3.INF
	if p.stage.has_man(at):
		m.look = p.stage.men[p.stage.key(at)]
	elif p.marks.has(at):
		m.look = (p.marks[at] as Transform3D).origin


## On the edge of his bunk (the mark is his seat's).
func _sits(id: String) -> void:
	if p.stage == null or p.stage.out(id) or not p.stage.has_man(id):
		return
	_seats.append(p.stage.men[p.stage.key(id)])


## Look: legs.
func _point(id: String) -> void:
	var h: ShipHands = p.hands_of(id)
	if h == null:
		return
	h.to("r", "legs", func() -> Array:
		var sh := Vector3(-0.18, 1.40, 0.02)
		var way: Vector3 = (h.rig.global_transform.affine_inverse() * (p.global_transform * (p.marks["legs"] as Transform3D).origin) - sh).normalized()
		return [sh + way * 0.605, way + Vector3(0.0, 0.16, 0.0), Vector3(0.80, -0.55, 0.05), 0.4], 0.55, Vector3(0.8, -0.7, -0.3))
	ColdPoint.on(h, "r", "legs")


# ================================================================ and out they come

func _out() -> void:
	var trunk := [Vector2(0.35, 6.3), Vector2(0.46, 4.6), Vector2(0.50, 2.6), Vector2(0.45, 1.0), Vector2(0.20, BACK + 0.9), Vector2(0.0, BACK - 0.6), Vector2(0.0, BACK - 4.0)]
	for i in _line.size():
		var id := String(_line[i])
		if p.stage == null or p.stage.out(id) or not p.stage.has_man(id):
			continue
		var m: LiveMan = p.stage.men[p.stage.key(id)]
		var at := m.pos()
		var way := trunk.duplicate()
		if at.x > HALF:
			way = [Vector2(HALF + 0.35, 4.85), Vector2(1.45, 4.75), Vector2(0.80, 4.0)] + trunk.slice(2)
		elif at.y > FRONT + 0.9:
			way.push_front(Vector2(0.05, FRONT + 0.75))
		var h := ShipHands.of(m)
		if h != null and i == 0:
			h.free_up()
		if h != null:
			h.lean = 0.0
			h.head = Vector2.ZERO
		chain.add(m, way, "r" if i % 3 != 2 else "l", m in _seats, 0.15 + 0.5 * i, [0.0, -0.05, 0.05, -0.04, 0.06, 0.0, -0.05][i % 7])
		m.pose = ""
	_seats.clear()
	chain.go = true
