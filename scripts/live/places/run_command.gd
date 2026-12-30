class_name RunCommand
extends RunLand
## Command, at the end of Rook's run: one low room dug into the ground behind
## the plain, with logs and earth over it. A door in the back wall with steps up
## into the light, a slit in the front one that looks out over the plain, and in
## between a table with the map on it. Everything in here is where RunReport
## finds it: `marks` for places, and the things themselves (map, tray, chair).
##
## x runs along the slit, the plain lies towards -z.

const LEVEL := 0.35              ## the ground it is dug into, over the plain
const SUNK_IN := 1.25            ## metres its floor lies under that
const FLOOR := LEVEL - SUNK_IN + 0.03     ## what one stands on in there
const ROOF := 2.15               ## from the floor to the planks overhead
const EARTH := 1.28              ## the earth on the roof, over the ground round it
const WEST := -3.4
const EAST := 3.4
const NORTH := -3.4
const SOUTH := 1.7
const SLIT := {"half": 1.35, "low": 1.40, "high": 1.74}
const DOOR := {"x": 0.85, "half": 0.49, "high": 1.84}
const STAIR := {"from": 2.75, "steps": 6, "deep": 0.31}
const BOARD := 0.225             # how high one board of a wall is
const BEAMS := [-2.75, -1.55, -0.35, 0.85, 2.05, 3.1]

const AIR := {"look": "dark", "fog_look": "grey", "yaw": 24.0, "pitch": -36.0, "sun_e": 0.95, "ambient": 0.62, "exposure": 1.35, "sun": "c4ccd2", "fill": "6c767e", "haze": "7c8488",
	"tint": "a2a9ae", "gain": 0.62, "fog": [6.0, 60.0, 1.0], "thick": 0.13, "tall": 2.8, "shade": "646d72", "bright": "a4abac", "glow_yaw": 200.0, "near_clear": 1.6}
const LAMP := Color("ffcf98")
const TIMBER := 1 << 18          ## the layer of the walls, for a light that has no shadows and stands outside

var timber: RunTimber
var lanterns: Array[Dictionary] = []    ## as RidgeKit.lantern() has them
var chart: MeshInstance3D               ## the map on the table
var tray: Node3D
var chair: Node3D
var sets: Array[Dictionary] = []        ## the two dead radios (RidgeKit.radio_set)
var phone := {}                         ## the line to the guns (RidgeKit.field_phone)
var eye := Vector3(0, 9, 9)             ## where one looks from: the part says it every frame
var inside := 0.0                       ## 1: your eyes are in the room, and used to it
var white := 0.0                        ## how bright it is out on the plain just now, by shells
var veil := 1.0                         ## 1: the fog lies so thick on the plain that one can't see what goes on in it. The guns tear it up
var _door_light: SpotLight3D
var _slit_light: SpotLight3D
var _burst: OmniLight3D
var _bounce: OmniLight3D
var _glares: Array[MeshInstance3D] = []
var _glare_v: Array[Vector2] = []       # how bright each of them is, and how quickly it goes
var _dust: Array[CPUParticles3D] = []
var _dust_i := 0
var _swings := 0.0
var _swing_t := 0.0


## The hole in the ground, and the heap the room makes in it from outside.
class Pit extends Trenches:
	func delta(x: float, z: float) -> float:
		var c := tile(x, z)
		if cells.has(c):
			return -deep
		var out := super(x, z)
		var near := out_of(x, z, c)
		var here := RunCommand.heap(x, z)
		if near < CUT_OUT:
			return lerpf(-deep, here, smoothstep(CUT_IN, CUT_OUT, near))
		if near < BANK_FAR:
			# (no bank round it as along a trench: the heap is that)
			var bank := out
			for h: Dictionary in holes:
				if Vector2(x, z).distance_to(h.at) < float(h.r) * 1.5:
					return out + here
			out = bank * 0.12
		return out + here


## How high the earth lies there over the ground: the roof's own, running out
## on all sides, cut away before the slit and beside the steps.
static func heap(x: float, z: float) -> float:
	var out := Vector2(maxf(maxf(WEST - x, x - EAST), 0.0), maxf(maxf(NORTH - z, z - SOUTH), 0.0))
	var far := out.length()
	if far > 3.2:
		return 0.0
	var h := EARTH * (1.0 - smoothstep(0.1, 2.9, far + 0.22 * sin(x * 2.3 + z) + 0.16 * sin(z * 3.1 - x * 1.7)))
	if z < NORTH:
		h = lerpf(-0.06 * smoothstep(0.0, 0.4, NORTH - z), h, smoothstep(1.56, 1.84, absf(x)))
	elif z > SOUTH:
		var beside := absf(x - float(DOOR.x))
		h = lerpf(h * (1.0 - smoothstep(0.1, 1.9, z - SOUTH)) + 0.10, h, smoothstep(1.3, 2.6, beside))
		h *= 1.0 - smoothstep(2.3, 3.2, z - SOUTH)
	return h


func _init() -> void:
	super()
	noise.seed = 1977
	noise.set_meta("hills", 0.4)
	noise.set_meta("pads", [{"c": Vector2(0, 1.0), "half": Vector2(5.5, 7.5), "level": LEVEL, "ease": 6.0}])
	flat = Vector2(60, 60)
	wind = Vector3(-0.5, 0.0, 0.2)
	wall = 0.15
	var g := []
	for j in 34 + Trenches.PAST * 2:
		g.append(" ".repeat(52))
	for j in range(15, 18):
		g[j + Trenches.PAST] = " ".repeat(24) + "cccc" + " ".repeat(24)
	for j in [18, 19]:
		g[j + Trenches.PAST] = " ".repeat(26) + "s" + " ".repeat(25)
	plan = g


func build(_words := []) -> void:
	_pit()
	night_air(AIR)
	env.fog_enabled = true
	_ground()
	timber = RunTimber.new()
	add_child(timber)
	timber.rng.seed = 5
	_shell()
	_steps()
	_table()
	_bench()
	_bunks()
	timber.stands()
	for n: GeometryInstance3D in timber.get_children():
		n.layers = TIMBER
	_roof_earth()
	_bags()
	_outside()
	_lights()
	_shells()
	_room()
	for c: Vector2i in dug.cells:
		if letter(c) == "c":
			roofs[c] = [FLOOR + ROOF, LEVEL + EARTH]
	settled()


func _enter_tree() -> void:
	for what: String in ["log", "plank"]:
		(RunTimber.skin(what) as ShaderMaterial).set_shader_parameter("dark", 0.07)
		(RunTimber.skin(what) as ShaderMaterial).set_shader_parameter("desat", 0.72)


## (The mine's timber has the dark of the mine on it.)
func _exit_tree() -> void:
	for what: String in ["log", "plank"]:
		(RunTimber.skin(what) as ShaderMaterial).set_shader_parameter("dark", RunMine.LAMP_ON[2])
		(RunTimber.skin(what) as ShaderMaterial).set_shader_parameter("desat", 0.5 if what == "log" else 0.35)


# ================================================================ the hole

func _pit() -> void:
	dug = Pit.new((plan[0] as String).length(), plan.size() - Trenches.PAST * 2, 19)
	dug.deep = SUNK_IN
	for j in plan.size():
		for i in (plan[j] as String).length():
			if is_trench((plan[j] as String)[i]):
				dug.cells[Vector2i(i, j - Trenches.PAST)] = "ours"
	var r := RandomNumberGenerator.new()
	r.seed = 7
	for i in 70:
		var p := Vector2(r.randf_range(-40, 40), r.randf_range(-43, -7))
		var k := r.randf_range(0.9, 2.5)
		if p.length() > 8.0 + k:
			dug.holes.append({"at": p, "r": k, "deep": k * 0.28, "tile": dug.tile(p.x, p.y)})


func _ground() -> void:
	dug.settle()
	noise.set_meta("trenches", dug)
	_survey()
	var ground := Terrain.build_ground(noise, flat, Terrain.biome("mimban"), "mimban")
	ground_mat = (ground.material_override as ShaderMaterial).duplicate()
	_ground_in_pieces(ground)
	scarred(ground_mat)


## The room is level, and the steps go up out of it.
func deck(_x: float, z: float) -> float:
	var n := clampf(floorf((z - float(STAIR.from)) / float(STAIR.deep)) + 1.0, 0.0, float(STAIR.steps))
	return FLOOR + (LEVEL + 0.03 - FLOOR) * n / float(STAIR.steps)


func in_room(p: Vector3) -> bool:
	return p.z < SOUTH + 0.1 and p.z > NORTH and absf(p.x) < EAST and p.y < LEVEL


# ================================================================ timber

## A board so long, with its middle at the origin, along x.
func _board(long: float, at: Vector3, turn: Basis, dirt := 0.3, high := BOARD, thick := 0.036) -> void:
	var of := 0.85
	for l: float in [0.85, 1.7, 2.6, 3.4]:
		if absf(l - long) < absf(of - long):
			of = l
	timber.put(RunTimber.plank(Vector3(of, high - 0.012, thick), 1 + rng.randi() % 5, dirt), Transform3D(turn * Basis.from_scale(Vector3(long / of, 1, 1)), at))


## Boards one over the other between two points of a wall, from y0 to y1 over
## the floor. `out`: the way into the room.
func _boards(a: Vector2, b: Vector2, y0: float, y1: float, out: Vector2, dirt := 0.3) -> void:
	var way := (b - a).normalized()
	var turn := Basis(Vector3.UP, atan2(-way.y, way.x))
	var long := a.distance_to(b)
	var n := maxi(1, roundi((y1 - y0) / BOARD))
	var high := (y1 - y0) / n
	for i in n:
		var cuts := [0.0, long]
		if long > 3.6:
			cuts = [0.0, long * (0.5 if i % 2 == 0 else 0.5 + rng.randf_range(-0.14, 0.14)), long]
		for k in cuts.size() - 1:
			var m := a + way * (float(cuts[k]) + float(cuts[k + 1])) * 0.5 + out * rng.randf_range(0.022, 0.034)
			var y := FLOOR + y0 + (i + 0.5) * high
			_board(float(cuts[k + 1]) - float(cuts[k]) - rng.randf_range(0.003, 0.02), Vector3(m.x, y, m.y), turn * Basis(Vector3.BACK, rng.randf_range(-0.004, 0.004)) * Basis(Vector3.RIGHT, rng.randf_range(-0.03, 0.03)), clampf(dirt + 0.45 - y0 - i * 0.12, 0.15, 0.8), high)


func _post(x: float, z: float, y0: float, y1: float, r := 0.085, lean := 0.02) -> void:
	timber.put(RunTimber.log_(2.4, r, 1 + rng.randi() % 5), Transform3D(Basis.from_euler(Vector3(rng.randf_range(-lean, lean), 0, rng.randf_range(-lean, lean))) * Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(1, (y1 - y0) / 2.4, 1)), Vector3(x, FLOOR + y0, z)))


## A round timber lying from a to b.
func _beam(a: Vector3, b: Vector3, r := 0.105) -> void:
	var y := (b - a).normalized()
	var x := y.cross(Vector3.UP).normalized() if absf(y.y) < 0.9 else Vector3.RIGHT
	var long := a.distance_to(b)
	var of := 5.4 if long > 4.0 else 2.4
	timber.put(RunTimber.log_(of, r, 11 + rng.randi() % 4), Transform3D(Basis(x, y, x.cross(y)) * Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(1, long / of, 1)), a))


func _shell() -> void:
	var s: float = SLIT.half
	var dx: float = DOOR.x
	var dh: float = DOOR.half
	# the walls: left, right, the one with the slit, the one with the door
	_boards(Vector2(WEST, SOUTH), Vector2(WEST, NORTH), 0.0, ROOF, Vector2(1, 0))
	_boards(Vector2(EAST, NORTH), Vector2(EAST, SOUTH), 0.0, ROOF, Vector2(-1, 0))
	_boards(Vector2(-s, NORTH), Vector2(s, NORTH), 0.0, float(SLIT.low), Vector2(0, 1))
	for k: float in [-1.0, 1.0]:
		var a := Vector2(k * s, NORTH)
		var b := Vector2(k * EAST, NORTH)
		_boards(a if k > 0.0 else b, b if k > 0.0 else a, 0.0, ROOF, Vector2(0, 1))
	_boards(Vector2(dx + dh, SOUTH), Vector2(EAST, SOUTH), 0.0, ROOF, Vector2(0, -1))
	_boards(Vector2(WEST, SOUTH), Vector2(dx - dh, SOUTH), 0.0, ROOF, Vector2(0, -1))
	_boards(Vector2(dx - dh, SOUTH), Vector2(dx + dh, SOUTH), float(DOOR.high), ROOF, Vector2(0, -1))
	_boards(Vector2(-s, NORTH), Vector2(s, NORTH), float(SLIT.high) + 0.06, ROOF, Vector2(0, 1))
	# posts along them, and the timber they carry
	for x: float in [-3.22, -s - 0.10, s + 0.10, 3.22]:
		_post(x, NORTH + 0.12, 0.0, 1.88)
	for x: float in [-3.22, -1.2, dx - dh - 0.09, dx + dh + 0.09, 3.22]:
		_post(x, SOUTH - 0.12, 0.0, 1.88)
	for z: float in [-1.75, 0.0]:
		for x: float in [WEST + 0.12, EAST - 0.12]:
			_post(x, z, 0.0, 2.0)
	for z: float in [NORTH + 0.12, SOUTH - 0.12]:
		_beam(Vector3(WEST + 0.02, FLOOR + 1.93, z), Vector3(0.12, FLOOR + 1.94, z), 0.095)
		_beam(Vector3(EAST - 0.02, FLOOR + 1.93, z), Vector3(-0.08, FLOOR + 1.93, z), 0.095)
	for x: float in BEAMS:
		_beam(Vector3(x + rng.randf_range(-0.03, 0.03), FLOOR + 2.045, NORTH), Vector3(x + rng.randf_range(-0.03, 0.03), FLOOR + 2.045, SOUTH + 0.02), 0.108)
	# the frame of the slit, and the shelf under it
	for y: float in [float(SLIT.low) - 0.02, float(SLIT.high) + 0.025]:
		_board(s * 2.0 + 0.06, Vector3(0, FLOOR + y, NORTH + 0.03), Basis(Vector3.RIGHT, PI * 0.5), 0.15, 0.30, 0.05)
	_board(s * 2.0 + 0.3, Vector3(0, FLOOR + float(SLIT.low) - 0.05, NORTH + 0.17), Basis(Vector3.RIGHT, PI * 0.5), 0.1, 0.2, 0.034)
	for k: float in [-1.0, 1.0]:
		_board(0.36, Vector3(k * (s + 0.01), FLOOR + (float(SLIT.low) + float(SLIT.high)) * 0.5, NORTH + 0.02), Basis(Vector3.BACK, PI * 0.5) * Basis(Vector3.RIGHT, PI * 0.5), 0.15, 0.28, 0.045)
	# and the back of it: what the bags lean on
	for y: float in [1.86, 2.08]:
		_board(3.4, Vector3(0, FLOOR + y, NORTH - 0.09), Basis.IDENTITY, 0.6)
	# overhead
	var z := NORTH + 0.10
	while z < SOUTH:
		var cut := rng.randf_range(-0.5, 0.5)
		for e: Array in [[WEST, cut], [cut, EAST]]:
			var long: float = float(e[1]) - float(e[0])
			_board(long + 0.03, Vector3((float(e[0]) + float(e[1])) * 0.5, FLOOR + ROOF + 0.018 + rng.randf_range(-0.004, 0.008), z), Basis(Vector3.UP, rng.randf_range(-0.004, 0.004)) * Basis(Vector3.RIGHT, PI * 0.5), 0.45, 0.232)
		z += 0.232
	# underfoot
	z = NORTH + 0.14
	while z < SOUTH + 1.0:
		var past := z > SOUTH - 0.02
		var spans := [[dx - 0.73, dx + 0.73]] if past else [[WEST + 0.05, rng.randf_range(-1.1, 0.7)], [0, EAST - 0.05]]
		if not past:
			spans[1][0] = spans[0][1]
		for e: Array in spans:
			_board(float(e[1]) - float(e[0]) - 0.01, Vector3((float(e[0]) + float(e[1])) * 0.5, FLOOR - 0.018 + rng.randf_range(-0.005, 0.004), z), Basis(Vector3.UP, rng.randf_range(-0.006, 0.006)) * Basis(Vector3.RIGHT, -PI * 0.5), 0.75, 0.26)
		z += 0.262


## Six steps cut into the earth, a board before each, planks holding back both sides.
func _steps() -> void:
	var x: float = DOOR.x
	var up := (LEVEL + 0.03 - FLOOR) / float(STAIR.steps)
	for i in int(STAIR.steps):
		var z := float(STAIR.from) + i * float(STAIR.deep)
		_board(1.50, Vector3(x, FLOOR + (i + 0.5) * up - 0.02, z + 0.02), Basis(Vector3.BACK, rng.randf_range(-0.006, 0.006)), 0.7, up, 0.045)
		_board(1.50, Vector3(x, FLOOR + (i + 1) * up - 0.022, z + float(STAIR.deep) * 0.5), Basis(Vector3.UP, rng.randf_range(-0.01, 0.01)) * Basis(Vector3.RIGHT, -PI * 0.5), 0.8, float(STAIR.deep) + 0.03, 0.045)
	for i in 2:
		_board(1.50, Vector3(x, LEVEL + 0.012, 4.75 + i * 0.262), Basis(Vector3.RIGHT, -PI * 0.5), 0.8, 0.26, 0.04)
	for s: float in [-1.0, 1.0]:
		var at := x + s * 0.83
		var y := 0.0
		while y < SUNK_IN + EARTH + 0.1:
			# (each row as far out as the earth behind it is that high)
			var z := 5.05
			while z > SOUTH + 0.2 and heap(at + s * 0.25, z) + LEVEL + 0.08 < FLOOR + y + BOARD * 0.5:
				z -= 0.1
			if z > SOUTH + 0.3:
				_boards(Vector2(at, SOUTH - 0.02), Vector2(at, z), y, y + BOARD, Vector2(-s, 0), 0.5)
			y += BOARD
		for z: float in [SOUTH + 0.14, 3.0, 4.4]:
			_post(at - s * 0.07, z, -0.05, SUNK_IN + heap(at + s * 0.25, z) + 0.14, 0.07, 0.03)


# ================================================================ earth and bags

## The earth on the roof: as the ground is (it lies on in from the heap).
func _roof_earth() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx := 30
	var nz := 22
	var x0 := WEST - 0.16
	var x1 := EAST + 0.16
	var z0 := NORTH - 0.20
	var z1 := SOUTH + 0.18
	for j in nz + 1:
		for i in nx + 1:
			var x := lerpf(x0, x1, float(i) / nx)
			var z := lerpf(z0, z1, float(j) / nz)
			var edge := minf(minf(x - x0, x1 - x), minf(z - z0, z1 - z))
			var y := LEVEL + EARTH - 0.06 + 0.24 * smoothstep(0.0, 1.6, edge) + 0.05 * sin(x * 1.7 + z * 2.2) + 0.03 * sin(z * 4.1 - x * 3.0)
			st.set_color(Color(0.95, 0.3, 0.0))
			st.set_uv(Vector2(x, z) * 0.1)
			st.set_uv2(Vector2(30, x))
			st.add_vertex(Vector3(x, y, z))
	for j in nz:
		for i in nx:
			var p := j * (nx + 1) + i
			for q: int in [p, p + 1, p + nx + 1, p + 1, p + nx + 2, p + nx + 1]:
				st.add_index(q)
	st.generate_normals()
	st.generate_tangents()
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = ground_mat
	add_child(m)
	# (no light comes in between the roof and that)
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color("15110d")
	dark.roughness = 1.0
	for e: Array in [[Vector3(EAST - WEST + 0.2, 0.10, SOUTH - NORTH + 0.1), Vector3(0, FLOOR + ROOF + 0.13, (SOUTH + NORTH) * 0.5)], [Vector3(3.5, 0.62, 0.10), Vector3(0, FLOOR + 2.18, NORTH - 0.16)],
			[Vector3(3.5, 0.42, 0.10), Vector3(0, FLOOR + 1.14, NORTH - 0.10)], [Vector3(1.9, 0.6, 0.10), Vector3(DOOR.x, FLOOR + 2.24, SOUTH + 0.04)]]:
		var b := MeshInstance3D.new()
		var box_ := BoxMesh.new()
		box_.size = e[0]
		b.mesh = box_
		b.material_override = dark
		b.position = e[1]
		add_child(b)


func _bag(kind: String, at: Vector3, deg := 0.0, tilt := 0.0) -> void:
	var m := TrenchView.one(kind)
	m.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(deg)) * Basis(Vector3.RIGHT, tilt), at)
	add_child(m)


## Sandbags: over and under the slit, on both sides of it, over the door and on
## the edge of the steps.
func _bags() -> void:
	var over := FLOOR + 1.80
	for e: Array in [["bags_a", -0.88, 0.0], ["bags_b", 0.88, 0.02], ["bags_d", -0.05, 0.27], ["bags_a", -1.75, 0.29], ["bags_b", 1.72, 0.29]]:
		_bag(e[0], Vector3(float(e[1]), over + float(e[2]) - 0.02, NORTH - 0.12), 180.0 + rng.randf_range(-3, 3))
	for e: Array in [["bags_c", -0.86], ["bags_c", 0.88]]:
		_bag(e[0], Vector3(float(e[1]), LEVEL - 0.05, NORTH - 0.08), 180.0 + rng.randf_range(-2, 2))
	for s: float in [-1.0, 1.0]:
		for i in 3:
			_bag(["bags_a", "bags_b", "bags_d"][i], Vector3(s * 1.52, LEVEL + 0.02 + i * 0.27, NORTH - 0.98 + i * 0.10), 90.0 * s + rng.randf_range(-4, 4))
	var dx: float = DOOR.x
	_bag("bags_b", Vector3(dx, FLOOR + 1.98, SOUTH + 0.02), 0.0)
	_bag("bags_a", Vector3(dx - 0.05, FLOOR + 2.25, SOUTH - 0.02), 2.0)
	for s: float in [-1.0, 1.0]:
		var x := dx + s * 0.86
		_bag("bags_d", Vector3(x, LEVEL + heap(x + s * 0.3, 2.6) - 0.10, 2.65), 90.0 * s, 0.0)
		_bag("bags_a", Vector3(x, LEVEL + heap(x + s * 0.3, 4.2) - 0.02, 4.25), 90.0 * s + 3.0)


## Up there: the boards one comes along, a wall of bags that keeps splinters
## from the door, and the wire beyond.
func _outside() -> void:
	var x: float = DOOR.x
	for e: Array in [["duck_a", x, 5.75, 90.0], ["duck_b", x - 1.25, 6.35, 4.0], ["duck_a", x - 2.95, 6.45, -5.0], ["duck_c", x - 4.6, 6.75, 12.0]]:
		var m := TrenchView.one(e[0])
		m.position = Vector3(float(e[1]), top(float(e[1]), float(e[2])) - 0.03, float(e[2]))
		m.rotation_degrees.y = e[3]
		add_child(m)
	for e: Array in [[-0.35, 7.75, 2.0], [1.29, 7.66, -3.0], [2.84, 7.24, 28.0], [3.55, 5.8, 86.0], [-1.0, 5.15, -4.0]]:
		var b := EnvProps.piece("field/half_sandbags_1t.glb", -1, rng)
		b.position = Vector3(float(e[0]), top(float(e[0]), float(e[1])) - 0.08, float(e[1]))
		b.rotation_degrees.y = e[2]
		add_child(b)
		solids.add(b.position + Vector3.UP * 0.6, Vector3(1.8, 1.2, 0.5), float(e[2]), "bags")
	# (nobody goes back the way he came)
	solids.add(Vector3(-2.2, LEVEL + 0.8, 6.4), Vector3(0.3, 1.6, 3.4), 0.0, "way")
	for s: float in [-1.0, 1.0]:
		solids.add(Vector3(x + s * 1.02, LEVEL + 0.6, 4.2), Vector3(0.36, 1.2, 1.9), 0.0, "bags")
	solids.add(Vector3(2.9, LEVEL + 0.6, 4.95), Vector3(2.2, 1.2, 0.3), 0.0, "bags")


# ================================================================ light

func _lights() -> void:
	sun.light_cull_mask = 0xFFFFF
	# what comes down the steps, and what comes in through the slit
	_door_light = _shaft(Vector3(1.15, LEVEL + 3.1, 6.4), Vector3(0.62, FLOOR + 0.2, 0.7), 24.0, 9.0, 4.2)
	_slit_light = _shaft(Vector3(0.35, LEVEL + 2.0, NORTH - 3.4), Vector3(-0.1, FLOOR + 0.7, -0.9), 30.0, 10.0, 2.3)
	_burst = OmniLight3D.new()
	_burst.position = Vector3(0, LEVEL + 1.2, NORTH - 1.4)
	_burst.omni_range = 9.0
	_burst.light_color = Color(0.93, 0.96, 1.0)
	_burst.light_energy = 0.0
	_burst.light_cull_mask = 0xFFFFF & ~TIMBER
	add_child(_burst)
	# (what comes back up from the sill, on whoever stands there)
	_bounce = OmniLight3D.new()
	_bounce.position = Vector3(0, FLOOR + float(SLIT.low) + 0.14, NORTH + 0.10)
	_bounce.omni_range = 1.9
	_bounce.light_color = Color("aebccb")
	_bounce.light_specular = 0.0
	add_child(_bounce)
	for e: Array in [[Vector3(0.05, FLOOR + 1.95, -1.02), 1.5, 5.2, true], [Vector3(-2.75, FLOOR + 1.93, -0.72), 0.8, 3.4, false], [Vector3(2.45, FLOOR + 1.93, 0.55), 0.7, 3.2, false]]:
		var l := RidgeKit.lantern(self, self, e[1], e[2], e[3])
		(l.node as Node3D).position = e[0]
		(l.light as OmniLight3D).light_color = LAMP
		lanterns.append(l)


func _shaft(at: Vector3, to: Vector3, wide: float, reach: float, energy: float) -> SpotLight3D:
	var l := SpotLight3D.new()
	add_child(l)
	l.look_at_from_position(at, to)
	l.spot_angle = wide
	l.spot_angle_attenuation = 0.6
	l.spot_range = reach
	l.spot_attenuation = 0.5
	l.light_color = Color("aebccb")
	l.light_energy = energy
	l.shadow_enabled = true
	l.set_meta("energy", energy)
	return l


# ================================================================ what is in the room

## Four planks on two trestles, under the lantern.
const TABLE := {"at": Vector2(0.0, -1.0), "size": Vector2(1.9, 0.96), "high": 0.80}

func _table() -> void:
	var t: Vector2 = TABLE.at
	var size: Vector2 = TABLE.size
	var y := FLOOR + float(TABLE.high)
	for i in 4:
		_board(size.x + rng.randf_range(-0.03, 0.03), Vector3(t.x + rng.randf_range(-0.01, 0.01), y - 0.02, t.y + (i - 1.5) * size.y * 0.25), Basis(Vector3.RIGHT, -PI * 0.5) if i % 2 else Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, -PI * 0.5), 0.1, size.y * 0.25, 0.04)
	for s: float in [-0.68, 0.68]:
		_board(size.y - 0.08, Vector3(t.x + s, y - 0.085, t.y), Basis(Vector3.UP, PI * 0.5), 0.2, 0.09, 0.05)
		_board(size.y - 0.22, Vector3(t.x + s, FLOOR + 0.24, t.y), Basis(Vector3.UP, PI * 0.5), 0.4, 0.09, 0.03)
		for k: float in [-1.0, 1.0]:
			_board(0.76, Vector3(t.x + s, FLOOR + 0.375, t.y + k * (size.y * 0.5 - 0.12)), Basis(Vector3.RIGHT, k * -0.12) * Basis(Vector3.BACK, PI * 0.5), 0.4, 0.09, 0.05)
	solids.add(Vector3(t.x, FLOOR + 0.4, t.y), Vector3(size.x, 0.8, size.y), 0.0, "wood")


## Along the left wall, for the two sets.
const BENCH := {"x": -2.92, "from": -2.95, "to": -0.55, "deep": 0.52, "high": 0.76}

func _bench() -> void:
	var y := FLOOR + float(BENCH.high)
	var mid := (float(BENCH.from) + float(BENCH.to)) * 0.5
	var long := float(BENCH.to) - float(BENCH.from)
	for i in 2:
		_board(long, Vector3(float(BENCH.x) + (i - 0.5) * 0.26, y - 0.02, mid), Basis(Vector3.UP, PI * 0.5) * Basis(Vector3.RIGHT, -PI * 0.5), 0.1, 0.262, 0.04)
	for z: float in [float(BENCH.from) + 0.14, mid + 0.06, float(BENCH.to) - 0.10]:
		for x: float in [float(BENCH.x) - 0.2, float(BENCH.x) + 0.2]:
			_board(0.72, Vector3(x, FLOOR + 0.36, z), Basis(Vector3.UP, PI * 0.5) * Basis(Vector3.BACK, PI * 0.5), 0.4, 0.09, 0.045)
	solids.add(Vector3(float(BENCH.x), FLOOR + 0.4, mid), Vector3(0.56, 0.8, long), 0.0, "wood")


## Two bunks, one over the other, in the far corner on the right.
const BUNK := {"x": 2.90, "z": -2.60, "low": 0.34, "high": 1.22}

func _bunks() -> void:
	var x: float = BUNK.x
	var z0 := float(BUNK.z) - 0.62
	var z1 := float(BUNK.z) + 1.06
	for z: float in [z0, z1]:
		for k: float in [-0.36, 0.33]:
			_post(x + k, z, 0.0, 1.62, 0.036, 0.008)
	for y: float in [float(BUNK.low), float(BUNK.high)]:
		for i in 4:
			_board(z1 - z0, Vector3(x + (i - 1.5) * 0.178, FLOOR + y - 0.02, (z0 + z1) * 0.5), Basis(Vector3.UP, PI * 0.5) * Basis(Vector3.RIGHT, -PI * 0.5), 0.2, 0.18, 0.03)
		_board(z1 - z0 + 0.08, Vector3(x - 0.385, FLOOR + y + 0.02, (z0 + z1) * 0.5), Basis(Vector3.UP, PI * 0.5), 0.2, 0.13, 0.026)
	solids.add(Vector3(x, FLOOR + 0.8, (z0 + z1) * 0.5), Vector3(0.80, 1.6, z1 - z0 + 0.1), 0.0, "wood")


func _room() -> void:
	_on_the_table()
	_radios()
	_guns_line()
	_beds()
	_medics()
	_chair()
	_pegs()
	_corners()


func on_table(x: float, z: float) -> Vector3:
	return Vector3(x, FLOOR + float(TABLE.high) + 0.002, z)


func _on_the_table() -> void:
	chart = RunDesk.chart(self)
	chart.position = on_table(-0.10, -1.03)
	chart.rotation_degrees.y = 180.0 - 2.0
	var tr := RunDesk.tray(self, self)
	tray = tr[0]
	tray.position = on_table(0.755, -1.25)
	tray.rotation_degrees.y = 180.0 + 4.0
	tray.set_meta("pile", tr[1])
	var mug := MessHall.mug()
	add_child(mug)
	mug.position = on_table(-0.80, -1.18)
	mug.rotation_degrees.y = 40.0
	mug = MessHall.mug()
	add_child(mug)
	mug.position = on_table(0.60, -0.66)
	# what holds its corners down, and a rule
	VetProps.put(self, "tin", on_table(-0.70, -0.745), 20.0)
	var brass := LiveSet.worn(Color("8a7a4c"), 0.4, 0.7, 0.45, 0.6, 0.0)
	box(Vector3(0.30, 0.004, 0.032), on_table(0.22, -0.78) + Vector3.UP * 0.008, brass, null, Vector3(0, 14, 0))
	for e: Array in [[-0.30, -0.60, 24.0, 1.0], [-0.22, -0.63, -9.0, 4.0], [0.33, -0.60, 6.0, 7.0]]:
		RunDesk.sheet(self, RunDesk.PAGE * 0.86, on_table(e[0], e[1]) + Vector3.UP * 0.001 * float(e[3]), e[2], Color("cfc7af"), e[3])


## Two sets that nobody answers on any more, their wires pulled out.
func _radios() -> void:
	var top := FLOOR + float(BENCH.high)
	for e: Array in [[-2.32, 84.0], [-1.36, 95.0]]:
		var s := RidgeKit.radio_set(self, self)
		var n := s.node as Node3D
		n.position = Vector3(float(BENCH.x) - 0.04, top, e[0])
		n.rotation_degrees.y = e[1]
		sets.append(s)
	var black := LiveSet.worn(Color("15181c"), 0.8, 0.5, 0.6, 0.1, 0.0)
	var copper := LiveSet.worn(Color("a8683c"), 0.4, 0.5, 0.4, 0.7, 0.0)
	var r := RandomNumberGenerator.new()
	r.seed = 4
	# (they come in under the roof and hang there, bare at their ends)
	for i in 7:
		var z := -2.75 + i * 0.30
		var from := Vector3(WEST + 0.05, FLOOR + 1.98, z + r.randf_range(-0.05, 0.05))
		var end := from + Vector3(0.10 + r.randf() * 0.14, -r.randf_range(0.55, 0.98), r.randf_range(-0.12, 0.12))
		cable([from + Vector3(-0.1, 0.02, 0), from, from + Vector3(0.05, -0.25, 0.02 * i - 0.05), end], 0.0042, black, null, 0.06)
		rod(end + Vector3(0, 0.004, 0), end + Vector3(0.006, -0.024, 0.004), 0.0016, copper)
	for e: Array in [[-2.52, -0.62], [-1.62, 0.5]]:
		# one that lies on the bench, pulled out of its set
		var a := Vector3(float(BENCH.x) - 0.16, top + 0.05, e[0])
		cable([a, a + Vector3(-0.05, -0.03, 0.06), Vector3(float(BENCH.x) + 0.02, top + 0.006, float(e[0]) + 0.26), Vector3(float(BENCH.x) + 0.16, top + 0.006, float(e[0]) + 0.40)], 0.0045, black, null, 0.05)
	RunDesk.sheet(self, RunDesk.PAGE * 0.8, Vector3(float(BENCH.x) + 0.10, top + 0.002, -1.84), 80.0, Color("cfc7af"), 2.0)
	VetProps.put(self, "thermos", Vector3(float(BENCH.x) - 0.08, top, -0.72), 30.0)
	var stool := EnvProps.named("field/camp.glb", "Stool")
	stool.position = Vector3(-2.20, FLOOR, -1.46)
	stool.rotation_degrees.y = 82.0
	EnvProps.tint(stool, Color("8a6f55"))
	add_child(stool)
	VetProps.put(self, "crate_old", Vector3(float(BENCH.x), FLOOR, -2.35), 92.0)
	mark("set", Vector3(-2.20, FLOOR, -1.46), -90.0)


## The line to the guns, on a stack of cases by the wall with the door.
const LINE := Vector3(-1.42, 0.0, 1.10)

func _guns_line() -> void:
	var c := EnvProps.piece("field/half_supply_cases.glb", -1, rng)
	c.position = Vector3(-2.06, FLOOR, 1.12)
	c.rotation_degrees.y = 180.0
	EnvProps.tint(c, Color("a39c88"))
	add_child(c)
	solids.add(c.position + Vector3.UP * 0.53, Vector3(2.32, 1.06, 0.76), 0.0, "crate")
	phone = RidgeKit.field_phone(self, self)
	(phone.node as Node3D).position = Vector3(LINE.x, FLOOR + CASES, LINE.z)
	(phone.node as Node3D).rotation_degrees.y = 180.0 + 6.0
	var black := LiveSet.worn(Color("15181c"), 0.8, 0.5, 0.6, 0.1, 0.0)
	cable([Vector3(LINE.x - 0.04, FLOOR + CASES + 0.10, LINE.z + 0.09), Vector3(LINE.x - 0.10, FLOOR + CASES + 0.02, LINE.z + 0.22), Vector3(LINE.x - 0.30, FLOOR + CASES + 0.25, SOUTH - 0.07), Vector3(LINE.x - 0.36, FLOOR + 1.80, SOUTH - 0.06), Vector3(LINE.x + 1.4, FLOOR + 1.86, SOUTH - 0.05), Vector3(float(DOOR.x) - 0.56, FLOOR + 1.80, SOUTH + 0.10)], 0.0045, black, null, 0.06)
	mark("line", Vector3(LINE.x + 0.06, FLOOR, 0.46), 0.0)


const CASES := 1.055

func _beds() -> void:
	for e: Array in [[float(BUNK.low), 0], [float(BUNK.high), 1]]:
		var n := Node3D.new()
		n.position = Vector3(float(BUNK.x) + 0.02, FLOOR + float(e[0]) - 0.158, float(BUNK.z))
		n.rotation_degrees.y = -90.0
		add_child(n)
		RoomDressing._bedding(n, "MattressUp", Vector3.ZERO)
		RoomDressing._bedding(n, "BlanketUp%d" % (int(e[1]) + 1), Vector3.ZERO, 0.0)
		RoomDressing._bedding(n, "Pillow%d" % int(e[1]), Vector3(0.80, 0.27, 0.02), 0.2 * int(e[1]))
		for m: MeshInstance3D in n.get_children():
			m.material_override = _army(m)


## A dugout's bedding: the ship's, but brown and never washed.
func _army(m: MeshInstance3D) -> Material:
	var own := (m.material_override as StandardMaterial3D).duplicate() as StandardMaterial3D
	own.albedo_color = Color(0.34, 0.33, 0.25) if String(m.name).begins_with("Blanket") or own.uv1_scale.x == 1.0 else Color(0.40, 0.37, 0.31)
	return own


## Where the medic sleeps, sitting up: on a crate by the wall, the lamp over
## him, and what he works with by the door.
func _medics() -> void:
	VetProps.put(self, "crate_long", Vector3(3.02, FLOOR, 0.10), 90.0)
	solids.add(Vector3(3.02, FLOOR + 0.25, 0.10), Vector3(0.56, 0.5, 1.26), 0.0, "crate")
	mark("medic", Vector3(2.99, FLOOR, 0.02), -90.0)
	var cart := EnvProps.named("field/camp.glb", "AidCart")
	cart.position = Vector3(2.40, FLOOR, 1.12)
	cart.rotation_degrees.y = 180.0
	EnvProps.tint(cart, Color("b5ad9c"))
	add_child(cart)
	solids.add(cart.position + Vector3.UP * 0.5, Vector3(1.30, 1.1, 0.78), 0.0, "crate")


## The captain's: the only thing in here one can sit in.
func _chair() -> void:
	chair = VetProps.put(self, "chair_arm", Vector3(2.00, FLOOR, -0.92), -62.0)
	# (a little less of it, or one couldn't get past)
	solids.add(chair.position + Vector3.UP * 0.4, Vector3(0.58, 0.8, 0.64), -62.0, "wood")
	mark("chair", chair.position, -62.0)


func _pegs() -> void:
	var z := SOUTH - 0.055
	var steel := LiveSet.worn(Color("4a4c4c"), 0.4, 0.9, 0.5, 0.6, 0.0)
	box(Vector3(0.95, 0.09, 0.028), Vector3(-0.42, FLOOR + 1.66, z - 0.012), RunTimber.skin("plank"))
	for i in 4:
		var x := -0.80 + i * 0.255
		rod(Vector3(x, FLOOR + 1.66, z), Vector3(x, FLOOR + 1.685, z - 0.085), 0.0065, steel)
	RunDesk.coat(self, Vector3(-0.80, FLOOR + 1.66, z - 0.02), 180.0, Color("5d5a44"), 1.02, 1.0)
	RunDesk.coat(self, Vector3(-0.29, FLOOR + 1.655, z - 0.02), 180.0, Color("5b5751"), 0.98, 4.2)


func _corners() -> void:
	VetProps.put(self, "barrel_rust", Vector3(2.98, FLOOR, 1.18), 40.0)
	var mug := MessHall.mug()
	add_child(mug)
	mug.position = Vector3(1.10, FLOOR + float(SLIT.low) + 0.006, NORTH + 0.09)
	mug.rotation_degrees.y = 130.0
	var wood := EnvProps.piece("field/half_wood_crates.glb", -1, rng)
	wood.position = Vector3(1.86, FLOOR, -2.93)
	wood.rotation_degrees.y = 3.0
	wood.scale = Vector3.ONE * 0.62
	add_child(wood)
	solids.add(wood.position + Vector3.UP * 0.35, Vector3(1.0, 0.7, 0.42), 3.0, "crate")


# ================================================================ every frame, and the shells

const CLEAR := Vector2(1.6, 15.0)        # metres before your eyes that the fog leaves free: out there, and in here
const LIT := Vector2(1.3, 2.1)          # how much of the light your eyes take in, out there and in here
const CLOSED := 0.55                     # how thick it is on the plain before the guns fire on it
const GLARES := 6

func tick(delta: float) -> void:
	super(delta)
	var to := 1.0 - smoothstep(float(STAIR.from) - 0.9, float(STAIR.from) + 0.9, eye.z) if absf(eye.x) < EAST else 0.0
	inside = lerpf(inside, to, 1.0 - exp(-2.2 * delta))
	var clear := lerpf(CLEAR.x, CLEAR.y, inside)
	mist.mat.set_shader_parameter("near_clear", lerpf(clear, minf(clear, maxf(eye.z - NORTH, 0.0) + 2.0), inside * veil))
	mist.mat.set_shader_parameter("thick", lerpf(float(AIR.thick), CLOSED, inside * veil))
	env.ambient_light_energy = float(AIR.ambient) * lerpf(LIT.x, LIT.y, inside)
	white *= exp(-4.6 * delta)
	_burst.visible = white > 0.01
	_burst.light_energy = 2.6 * white
	_bounce.light_energy = 0.28 * (1.0 + 2.2 * white)
	_slit_light.light_energy = float(_slit_light.get_meta("energy")) * (1.0 + 1.6 * white)
	_door_light.light_energy = float(_door_light.get_meta("energy")) * (1.0 + 0.35 * white)
	for i in _glares.size():
		var v := _glare_v[i]
		v.x *= exp(-v.y * delta)
		_glare_v[i] = v
		_glares[i].visible = v.x > 0.004
		(_glares[i].material_override as StandardMaterial3D).albedo_color.a = v.x
	_swing_t += delta
	_swings = lerpf(_swings, 0.0, 1.0 - exp(-0.9 * delta))
	for i in lanterns.size():
		var l := lanterns[i]
		(l.node as Node3D).rotation = Vector3(0.16 * _swings * sin(_swing_t * 4.6 + i), 0.0, (0.010 + 0.22 * _swings) * sin(_swing_t * 4.1 + i * 1.9))
		var burns := 1.0 + 0.035 * sin(_swing_t * 9.7 + i * 2.0) + 0.030 * sin(_swing_t * 23.0 + i) - 0.30 * minf(_swings, 1.0) * maxf(0.0, sin(_swing_t * 17.0 + i * 3.0))
		(l.light as OmniLight3D).light_energy = float(l.energy) * burns


## A shell goes off out there: the fog round it goes white, and whatever stands
## before it is black. power: 1 for one that's near.
func shell(at: Vector3, power := 1.0) -> void:
	mist.flash(at + Vector3.UP * 1.2, 2.4 * power, 0.95, Color(0.95, 0.97, 1.0))
	white = minf(white + 0.75 * power, 1.7)
	_burst.position.x = clampf(at.x * 0.12, -1.2, 1.2)
	var i := 0
	for k in _glares.size():
		if _glare_v[k].x < _glare_v[i].x:
			i = k
	var away := (at - Vector3(0, at.y, NORTH)).normalized()
	_glares[i].position = at + away * 1.5 + Vector3.UP * 2.0
	_glares[i].scale = Vector3.ONE * (11.0 + 8.0 * power)
	_glare_v[i] = Vector2(0.85 * power, 3.2)


## The room shakes: the lamps swing and dust comes down from between the planks.
func shaken(_at: Vector3) -> void:
	jolt(1.0)


func jolt(power: float) -> void:
	_swings = minf(_swings + 0.55 * power, 1.3)
	for i in ceili(power * 3.0):
		dust(Vector3(rng.randf_range(WEST + 0.4, EAST - 0.4), 0.0, rng.randf_range(NORTH + 0.4, SOUTH - 0.3)))


## Dust and grit out of a crack in the roof, there.
func dust(at: Vector3, near := 0.75) -> void:
	var p := _dust[_dust_i]
	_dust_i = (_dust_i + 1) % _dust.size()
	# (between two planks, and not into the face of whoever looks up)
	var z := NORTH + 0.10 + 0.116 + roundf((at.z - NORTH - 0.216) / 0.232) * 0.232
	var x := at.x
	if Vector2(x - eye.x, z - eye.z).length() < near:
		x += near * 1.5
	for q: CPUParticles3D in [p, p.get_child(0)]:
		q.position = Vector3(x, FLOOR + ROOF - 0.01, z) if q == p else Vector3.ZERO
		q.restart()


func _shells() -> void:
	for i in GLARES:
		var m := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(1.5, 1.0)
		m.mesh = q
		m.material_override = RidgeTrenchDroid.glare(Color(0.93, 0.96, 1.0))
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.extra_cull_margin = 30.0
		m.visible = false
		add_child(m)
		_glares.append(m)
		_glare_v.append(Vector2.ZERO)
	for i in 9:
		_dust.append(_falls_from())


## A crumb of the earth on the roof.
static func _crumb() -> Mesh:
	var m := SphereMesh.new()
	m.radius = 0.0040
	m.height = 0.0062
	m.radial_segments = 5
	m.rings = 2
	var earth := StandardMaterial3D.new()
	earth.albedo_color = Color("30271e")
	earth.roughness = 1.0
	m.material = earth
	return m


func _falls_from() -> CPUParticles3D:
	var out: CPUParticles3D = null
	for fine: bool in [true, false]:
		var p := CPUParticles3D.new()
		if fine:
			p.mesh = _crumb()
		else:
			var q := QuadMesh.new()
			q.size = Vector2.ONE * 0.24
			p.mesh = q
			p.material_override = BattleFx.paint("smoke_a", Color(0.42, 0.37, 0.30, 0.20), false)
			var g := Gradient.new()
			g.set_color(0, Color(1, 1, 1, 0))
			g.set_color(1, Color(1, 1, 1, 0))
			g.add_point(0.12, Color.WHITE)
			p.color_ramp = g
		p.amount = 34 if fine else 9
		p.lifetime = 0.95 if fine else 2.8
		p.one_shot = true
		p.emitting = false
		p.explosiveness = 0.25 if fine else 0.45
		p.direction = Vector3.DOWN
		p.spread = 9.0
		p.initial_velocity_min = 0.1
		p.initial_velocity_max = 0.7 if fine else 0.45
		p.gravity = Vector3(0, -7.0 if fine else -0.35, 0)
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		p.emission_box_extents = Vector3(0.26, 0.004, 0.006)
		p.angle_max = 360.0
		p.scale_amount_min = 0.35
		p.scale_amount_max = 1.4
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if out == null:
			out = p
			add_child(p)
		else:
			out.add_child(p)
	return out
