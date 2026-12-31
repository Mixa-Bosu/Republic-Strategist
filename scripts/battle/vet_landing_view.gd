class_name VetLandingView
extends Node3D
## What the top floor of Prism Court looks like while you fight your way over
## it (VetLanding has the rules): the landing with its runner and its front
## doors, other people's furniture, the stairs the droids come up, the
## neighbour and her kitchen, the lift with its lamp on, and the crystal city
## all round, a hundred metres down.
##
## Built by BattleView.build when the fight is this one. The walls towards the
## street are cut low so that you can look in. The rules call watched(),
## sniper(), let_in(), step_back() and lift_off(); each says how long it takes.

const CELL := BattleView.CELL
const HIGH := 2.75             # the walls, cut off here
const FOOT := -122.0           # the street
const LEFT := -20.4            # where the stairs begin
const RIGHT := 17.0            # the lift's wall
const FRONT := 8.5             # the window side
const FALL := 0.18 / 0.34      # how steep the stairs are
const DEEP := -4.14            # the landing below
const CAR := 3.4               # the lift, both ways
const SILL := 0.47             # the top of a window's

const WARM := Color("ffc983")
const MOON := Color("8fbcff")
const SIGNS := Color("d8c48c")  # the numbers of the house
const OUTSIDE := 2             # the render layer of the house below, where no lamp from the stairs gets to

## A light red floor: here he can see you.
const RED := "shader_type spatial; render_mode blend_add, unshaded, depth_draw_never, fog_disabled; uniform vec2 half = vec2(2.5, 4.2); uniform float k = 0.0; varying vec3 p; void vertex() { p = VERTEX; } void fragment() { vec2 e = half - abs(p.xz); float r = smoothstep(0.10, 0.05, min(e.x, e.y)) * smoothstep(-0.01, 0.01, min(e.x, e.y)); float s = smoothstep(0.42, 0.5, abs(fract((p.x + p.z) * 1.2 - TIME * 0.18) - 0.5)); float glow = 0.85 + 0.15 * sin(TIME * 3.0); ALBEDO = vec3(1.0, 0.16, 0.07) * k * glow * (0.10 + 0.75 * r + 0.14 * s); }"

var v: BattleView
var rng := RandomNumberGenerator.new()
var her: Dictionary = {}       # the neighbour, as something that can speak (KillTalk)
var _paint := {}
var _red: MeshInstance3D
var _red_mat: ShaderMaterial
var _glint: MeshInstance3D
var _glint_big := Vector3.ONE
var _glass := {}               # window -> its panes
var _leaves := {}              # which door -> the hinge
var _roof: Node3D
var _roof_mat: StandardMaterial3D
var _kitchen: Array = []       # [lamp, how bright]
var _behind: Array[Node3D] = []    # her furniture
var _car: Node3D
var _car_y := 0.0
var _car_leaves: Array = []
var _car_lamp: OmniLight3D
var _steam: Array = []
var _steam_big := Vector3.ONE
var _stairs_lamp: OmniLight3D
var _t := 0.0
var _far := 400.0
var _flying: Array = []        # glass in the air
var _seen := -1                # the window he watches


static func build(view: BattleView, grid: Array, units: Array) -> void:
	view._clear()
	view.cols = grid.size()
	view.rows = grid[0].size()
	view._world = Terrain.biome_key("christophsis")
	view._planet = "christophsis"
	view._noise = null
	view._flat = Vector2(view.cols * CELL * 0.6, view.rows * CELL * 0.6)
	view._grid = grid
	view.lay_fx(func(_at: Vector3) -> bool: return true)      # (floors and carpets: no earth to throw up)
	view._scenery = Node3D.new()
	view.add_child(view._scenery)
	var me := VetLandingView.new()
	me.v = view
	view._scenery.add_child(me)
	view.prism = me
	me._build(units)


## The battle's camera and moon go back to what every other fight has
## (BattleView._clear).
func give_back() -> void:
	v.camera.far = _far
	v._sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	v._sun.directional_shadow_max_distance = 100.0


## How high the floor is there: the stairs go down on the left, and the lift
## when it leaves.
func height(x: float) -> float:
	if x < LEFT:
		return maxf(DEEP, (x - LEFT) * FALL)
	return _car_y if x > RIGHT + 0.1 else 0.0


## The floor under a boot: on the stairs that is one step or the next.
func _floor_under(at: Vector3) -> float:
	if at.x >= LEFT:
		return height(at.x)
	return maxf(DEEP, -(floorf((LEFT - at.x) / 0.34) + 0.5) * 0.18)


## Is the wall on that tile one of those towards the street?
func cut_low(c: Vector2i) -> bool:
	return c.y == 11 or c == Vector2i(12, 10)


## Is there anything on that side of a tile for a man to stand or kneel by? (Not
## in the kitchen, whose wall is a step away from the tiles along it, and a droid
## not in a doorway: that one stands in the middle of it.)
func stands_by(c: Vector2i, d: Vector2i, man := true) -> bool:
	if not man and c.y == VetLanding.DOOR.y:
		return false
	if v._cover.has(c + d):
		return true
	for up in [0.3, 0.9]:
		var from := v.cell_pos(c) + Vector3(0, up, 0)
		if not v.solid.between(from, from + Vector3(d.x, 0, d.y) * 1.25).is_empty():
			return true
	return false


## The left edge of a column and the back edge of a row, in metres.
static func ex(c: float) -> float:
	return (c - 13.0) * CELL


static func ez(r: float) -> float:
	return (r - 6.0) * CELL


# ================================================================ building it

func _build(units: Array) -> void:
	rng.seed = 40
	_paint = {
		"wall": VetKit.worn(Color("8a7a62"), 4.0, 0.45, 0.7, 0.05, 0.2), "low": VetKit.worn(Color("5f5140"), 3.0, 0.5, 0.6, 0.05, 0.2),
		"floor": VetKit.worn(Color("4a4038"), 2.4, 0.6, 0.45, 0.1, 0.0), "wood": VetKit.worn(Color("6a452a"), 1.0, 0.7, 0.5, 0.05, 0.1),
		"dark": VetKit.worn(Color("22252b"), 2.0, 0.6, 0.5, 0.3, 0.1), "steel": VetKit.worn(Color("6e747c"), 2.0, 0.5, 0.4, 0.5, 0.1),
		"brass": VetKit.worn(Color("9a7638"), 2.0, 0.5, 0.3, 0.7, 0.1), "cream": VetKit.worn(Color("7d705c"), 5.2, 0.3, 0.5, 0.2, 0.2),
		"runner": VetKit.worn(Color("54382f"), 0.9, 0.7, 0.95, 0.0, 0.0), "hem": VetKit.worn(Color("3a221d"), 0.9, 0.7, 0.95, 0.0, 0.0),
		"tiles": VetKit.worn(Color("5b5f5a"), 1.2, 0.7, 0.5, 0.1, 0.0), "green": VetKit.worn(Color("6a5f58"), 3.4, 0.5, 0.75, 0.0, 0.2),
		"stone": VetKit.worn(Color("4b4d55"), 3.0, 0.7, 0.8, 0.05, 0.2), "frame": VetKit.worn(Color("5b3a22"), 1.2, 0.6, 0.5, 0.05, 0.1),
	}
	_sky()
	_floors()
	_back_wall()
	_window_side()
	_piers()
	_stairs()
	_lift()
	_her_kitchen()
	_things()
	_red_floor()
	v.goals = MissionView.new()
	v.goals.view = v
	v.goals.mission = v.rules.mission if v.rules != null else null
	v.add_child(v.goals)
	v._lay_solid()
	_slope()
	v._cut_soon()
	for n in _behind:
		n.visible = false          # (under its roof nobody sees it)
	for d in _leaves:
		v.solid.add(_leaves[d])
	v.solid.settle()
	for u in units:
		v._add_unit(u)
	for u in units:
		if v.fighter(u) != null:
			v.fighter(u).snap()
		if v._units[u.t.uid].rig is DroidRig:
			DroidWreck.cut(v._units[u.t.uid].rig)
	_neighbour()
	Sfx.loop("city_far", self, -17.0)
	Sfx.loop_at("gen_hum", _car, -16.0, 3.0, 22.0)
	v._flyby_timer = -1.0
	v._pan = Vector2(19.0, 8.0)
	v._cam_target = Vector3(-6.5, 0, 3.4)
	v._cam_yaw = 0.12
	v._cam_pitch = 47.0
	v._cam_dist = 18.5
	v._update_camera()
	v.camera.make_current()
	if v.rising():
		return                       # (the breach brings its camera along: VetRise)
	v._tw().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT).tween_method(func(d: float):
		v._cam_dist = d
		v._update_camera(), 30.0, 18.5, 1.8)


## A chunk of things that never move: put together into a few meshes.
func _chunk(ground := false) -> Node3D:
	var n := Node3D.new()
	v._scenery.add_child(n)
	if ground:
		n.add_to_group("vet_ground")
	return n


func _weld(n: Node3D) -> void:
	VetKit.weld(n)
	if n.is_in_group("vet_ground"):
		for m in n.find_children("*", "MeshInstance3D", true, false):
			m.set_meta("ground", true)
		n.set_meta("ground", true)


## A box from corner to corner. (Plaster and floors are square to their edges, so
## that no line shows where two pieces of them meet.)
const FLUSH := ["wall", "low", "floor", "green", "cream", "tiles", "runner", "hem"]

func _slab(up: Node3D, a: Vector3, b: Vector3, paint: String) -> MeshInstance3D:
	var m := VetKit.box(up, (b - a).abs(), (a + b) * 0.5, _paint[paint])
	if paint in FLUSH:
		_square(m, (b - a).abs())
	return m


func _square(m: MeshInstance3D, size: Vector3) -> void:
	var plain := BoxMesh.new()
	plain.size = size
	m.mesh = plain


## Night over the city. The towers are one mesh.
func _sky() -> void:
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("5d6a86")
	env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.25
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_light_color = Color("264673")
	env.fog_density = 0.0019
	env.fog_sky_affect = 0.0
	var sky := VetKit.night(self, env, FOOT, Color("101a2e"), true, 0.0)
	var night := {"low": Vector3(0.105, 0.205, 0.36), "band": Vector3(0.20, 0.13, 0.11)}
	for k in night:
		(sky.material_override as ShaderMaterial).set_shader_parameter(k, night[k])
	# (mist between the towers, the streets shine up through it, and the plains go over into the sky)
	env.fog_height = FOOT + 34.0
	env.fog_height_density = 0.05
	VetFlatKit.streets(self, -FOOT, night, true)
	v.camera.environment = env
	_far = v.camera.far
	v.camera.far = 2400
	v._sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	v._sun.directional_shadow_max_distance = 48.0
	v._sun.light_color = MOON
	v._sun.light_energy = 0.35
	v._sun.rotation_degrees = Vector3(-42, 24, 0)
	var city := Node3D.new()
	add_child(city)
	var rows := []
	for i in 74:
		var a := rng.randf_range(-PI, PI)
		var d := lerpf(74, 560, pow(rng.randf(), 1.1))
		rows.append([sin(a) * d, -cos(a) * d, rng.randf_range(5.5, 10.5) * (1.0 + d / 700.0), rng.randf_range(60, 118) if rng.randf() < 0.72 else rng.randf_range(128, 205)])
	# (Where the camera flies nothing is higher than our own floor.)
	for r in rows:
		if float(r[1]) > 0.0 and Vector2(r[0], r[1]).length() < 130.0:
			r[3] = minf(r[3], 104.0)
	rows.append([-14, 78, 9.0, 142.0])          # (his window is in this one)
	rows.append([26, 96, 11.0, 150.0])
	VetKit.towers(city, rng, FOOT, rows)
	VetKit.weld(city)
	# (Seen through the battle's own lens the towers have to be darker than the
	# street has them.)
	var far := CineKit.shader_mat(VetKit.CITY, {"deep": Vector3(0.012, 0.055, 0.13), "bright": Vector3(0.19, 0.42, 0.62), "lit": 0.8})
	var wall := CineKit.shader_mat(VetKit.CITY, {"deep": Vector3(0.012, 0.016, 0.028), "bright": Vector3(0.03, 0.05, 0.09), "lit": 0.6})
	for m in city.find_children("*", "MeshInstance3D", true, false):
		m.material_override = far
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Our own house below us.
	var under := Node3D.new()
	add_child(under)
	# (not in the lift's shaft: the car goes down there, with three men in it)
	for r in [[Vector3(-20.6, FOOT, -0.2), Vector3(RIGHT, -0.32, 8.75)],
			[Vector3(RIGHT, FOOT, -0.2), Vector3(20.6, -0.32, ez(7) - 0.2)],
			[Vector3(RIGHT, FOOT, ez(9) + 0.2), Vector3(20.6, -0.32, 8.75)],
			[Vector3(RIGHT, FOOT, ez(7) - 0.2), Vector3(20.6, -7.0, ez(9) + 0.2)],
			[Vector3(-1.95, FOOT, -8.75), Vector3(15.55, -0.32, -0.2)], [Vector3(-31.4, FOOT, 1.4), Vector3(-20.6, DEEP - 0.3, 7.1)]]:
		var m := VetKit.box(under, (r[1] - r[0]).abs(), (r[0] + r[1]) * 0.5, wall)
		_square(m, (r[1] - r[0]).abs())      # (a rounded edge would glitter along the foot of the wall)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.layers = OUTSIDE


## The landing's floor in four pieces (a mesh knows eight lamps, no more), the
## runner down the middle of it, and mats before the doors.
func _floors() -> void:
	var ends := [LEFT, -9.35, 0.0, 8.5, RIGHT]
	for i in 4:
		var n := _chunk(true)
		_slab(n, Vector3(ends[i], -0.3, 0.0), Vector3(ends[i + 1], 0.0, FRONT + 0.2), "floor")
		var from := maxf(ends[i], LEFT + 0.5)
		var to := minf(ends[i + 1], RIGHT - 0.4)
		_slab(n, Vector3(from, 0.0, 3.22), Vector3(to, 0.006, 5.28), "runner")
		for z in [3.05, 5.28]:
			_slab(n, Vector3(from, 0.0, z), Vector3(to, 0.005, z + 0.17), "hem")
		for x in [-16.15, -9.35, 0.85]:
			if x > ends[i] and x <= ends[i + 1]:
				VetProps.put(n, "doormat", Vector3(x, 0.0, 0.42), rng.randf_range(-6, 6))
		_weld(n)


## The back wall with the front doors in it. Ours stands open, the flat behind
## it is dark; hers is shut, for now.
func _back_wall() -> void:
	var gaps := [-16.15, -9.35, 0.85, 14.45]
	var ends := [ex(2), -15.53, -8.73, 0.23, 13.83, RIGHT]     # (the seams are behind door frames)
	for i in 5:
		var n := _chunk()
		var a: float = ends[i]
		var b: float = ends[i + 1]
		var at := a
		for g in gaps + [INF]:
			if g < a:
				continue
			var to: float = minf(g - 0.56, b)
			_slab(n, Vector3(at, 0, -0.2), Vector3(to, HIGH, 0), "wall")
			_slab(n, Vector3(at, 0, 0), Vector3(to, 1.0, 0.03), "low")
			_slab(n, Vector3(at, 0.99, 0), Vector3(to, 1.06, 0.05), "frame")
			_slab(n, Vector3(at, 0, 0), Vector3(to, 0.14, 0.05), "frame")
			if g > b:
				break
			_slab(n, Vector3(g - 0.56, 2.16, -0.2), Vector3(g + 0.56, HIGH, 0), "wall")
			at = g + 0.56
		_slab(n, Vector3(a, HIGH, -0.24), Vector3(b, HIGH + 0.05, 0.04), "dark")
		for d in [[-16.15, "4001", "5e6244", false], [-9.35, "4002", "6a3f3a", true], [0.85, "4003", "4b5459", true], [14.45, "", "6e4a35", true]]:
			if d[0] - 0.63 > a - 0.01 and d[0] - 0.63 < b - 0.01:
				_door(n, d[0], d[1], Color(d[2]), d[3])
		_weld(n)
	# Lamps on the wall, and what people hang there.
	for x in [-13.0, -5.1, 5.4, 11.2]:
		_wall_lamp(Vector3(x, 1.95, 0.0))
	var hung := _chunk()
	VetProps.put(hung, "frame_wide", Vector3(-6.75, 1.72, 0.0))
	VetProps.put(hung, "frame_small", Vector3(-3.4, 1.74, 0.0))
	VetProps.put(hung, "frame_tall", Vector3(8.0, 1.72, 0.0))
	VetProps.put(hung, "power_box", Vector3(-17.9, 1.6, 0.0))
	VetProps.put(hung, "frame_small", Vector3(12.6, 1.66, 0.0), 0.0)
	_weld(hung)
	# The hall of the flat behind 4002: dark, but for the night in it.
	var hall := _chunk()
	_slab(hall, Vector3(-10.35, -0.3, -1.75), Vector3(-8.35, 0.0, 0.0), "floor")
	_slab(hall, Vector3(-10.35, 0, -1.75), Vector3(-10.2, HIGH, -0.2), "green")
	_slab(hall, Vector3(-8.5, 0, -1.75), Vector3(-8.35, HIGH, -0.2), "green")
	_slab(hall, Vector3(-10.35, 0, -1.9), Vector3(-8.35, HIGH, -1.7), "green")
	_slab(hall, Vector3(-10.4, HIGH, -1.94), Vector3(-8.3, HIGH + 0.05, -0.2), "dark")
	_weld(hall)
	ShipKit.lamp(self, Vector3(-9.35, 1.7, -0.9), Color("7fb0ff"), 1.1, 3.4, false)


## A front door in its frame: a number, a knob, a spy hole. hinged: it can open.
func _door(up: Node3D, x: float, number: String, col: Color, hinged: bool) -> void:
	for s in [-1.0, 1.0]:
		VetKit.box(up, Vector3(0.12, 2.2, 0.26), Vector3(x + s * 0.56, 1.1, -0.09), _paint.frame)
	VetKit.box(up, Vector3(1.24, 0.12, 0.26), Vector3(x, 2.24, -0.09), _paint.frame)
	var paint := VetKit.worn(col, 2.2, 0.5, 0.5, 0.1, 0.2)
	var leaf := up
	var at := Vector3(x, 0, -0.04)
	if hinged:
		leaf = Node3D.new()
		v._scenery.add_child(leaf)
		leaf.position = Vector3(x - 0.5, 0, -0.12)
		at = Vector3(0.5, 0, 0)
		_leaves[number if number != "" else "back"] = leaf
	VetKit.box(leaf, Vector3(1.0, 2.14, 0.06), at + Vector3(0, 1.07, 0), paint)
	for y in [0.55, 1.5]:
		VetKit.box(leaf, Vector3(0.72, 0.66, 0.02), at + Vector3(0, y, 0.035), paint)
	for s in [-1.0, 1.0]:
		VetKit.ball(leaf, at + Vector3(0.4, 1.02, 0.06 * s), 0.035, _paint.brass, 10)
	if hinged:
		VetKit.weld(leaf)
		VetKit.ride(leaf)
	else:
		_slab(up, Vector3(x - 0.51, -0.3, -0.2), Vector3(x + 0.51, 0.0, 0.0), "stone")      # (its threshold)
	if number != "":
		SignKit.paint(leaf, number, at + Vector3(0, 1.66, 0.049), 0, 0.12, SIGNS)
	if number == "4002":
		leaf.rotation_degrees.y = 97.0


func _wall_lamp(at: Vector3) -> void:
	LampKit.put(self, Transform3D(Basis.IDENTITY, at), LampKit.slot(Vector2(0.1, 0.25), Color("ffd296"), 1.7, {"paint": Color("6b5330"), "high": 0.06, "bars": 0.085, "throw": 0.55}))
	ShipKit.lamp(self, at + Vector3(0, 0, 0.85), WARM, 1.9, 6.6, false)


## The side to the street, cut low: walls, and three great windows between them.
func _window_side() -> void:
	var from := LEFT + 1.7
	for i in 3:
		var r: Rect2i = VetLanding.WINDOWS[i]
		var a := ex(r.position.x)
		var b := ex(r.end.x)
		var n := _chunk()
		_low_wall(n, from, a)
		_slab(n, Vector3(a, 0, FRONT), Vector3(b, 0.42, FRONT + 0.24), "low")
		_slab(n, Vector3(a, 0.42, FRONT - 0.1), Vector3(b, 0.47, FRONT + 0.26), "stone")
		for k in 4:
			var x := lerpf(a, b, k / 3.0)
			_slab(n, Vector3(x - 0.05, 0.47, FRONT + 0.06), Vector3(x + 0.05, 1.22, FRONT + 0.16), "steel")
		_weld(n)
		var panes := []
		for k in 3:
			var g := VetKit.box(self, Vector3((b - a) / 3.0 - 0.12, 0.72, 0.02), Vector3(lerpf(a, b, (k + 0.5) / 3.0), 0.83, FRONT + 0.11), VetKit.glass(0.10, Color(0.7, 0.85, 1.0)))
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			panes.append(g)
		_glass[i] = panes
		# (The street's light comes in through each of them.)
		var mid := (a + b) * 0.5
		var l := ShipKit.spot(self, Vector3(mid, 4.6, FRONT + 5.0), Vector3(mid, 0, 3.4), MOON, 6.0, 27, 15, false)
		l.light_specular = 0.4
		from = b
	var last := _chunk()
	_low_wall(last, from, RIGHT + 0.45)
	_weld(last)


## The two piers in the middle of it: one at the back wall, and the other cut
## low, as all of that side is.
func _piers() -> void:
	var a := ex(12) + 0.16
	var b := ex(13) - 0.14
	var n := _chunk()
	_slab(n, Vector3(a, 0, 0), Vector3(b, HIGH, 1.4), "wall")
	_slab(n, Vector3(a - 0.04, HIGH, 0.04), Vector3(b + 0.04, HIGH + 0.05, 1.44), "dark")
	for r in [[0.0, 1.0, 0.03, "low"], [0.99, 1.06, 0.05, "frame"], [0.0, 0.14, 0.05, "frame"]]:
		var out: float = r[2]
		_slab(n, Vector3(a - out, r[0], out), Vector3(b + out, r[1], 1.4 + out), r[3])
	_weld(n)
	var low := _chunk()
	var from := ez(10) + 0.2
	_slab(low, Vector3(a, 0, from), Vector3(b, 0.95, FRONT), "wall")
	_slab(low, Vector3(a - 0.03, 0.95, from - 0.03), Vector3(b + 0.03, 1.0, FRONT - 0.03), "dark")
	_slab(low, Vector3(a - 0.03, 0, from - 0.03), Vector3(b + 0.03, 0.14, FRONT - 0.03), "frame")
	_weld(low)


func _low_wall(up: Node3D, a: float, b: float) -> void:
	_slab(up, Vector3(a, 0, FRONT), Vector3(b, 0.95, FRONT + 0.24), "wall")
	_slab(up, Vector3(a, 0.95, FRONT - 0.03), Vector3(b, 1.0, FRONT + 0.27), "dark")
	_slab(up, Vector3(a, 0, FRONT - 0.03), Vector3(b, 0.14, FRONT), "frame")


## The great stairs, down to the left into the dark.
func _stairs() -> void:
	var a := ez(7)
	var b := ez(10)
	var n := _chunk(true)
	var steps := 23
	for i in steps:
		_slab(n, Vector3(LEFT - (i + 1) * 0.34, DEEP - 0.3, a), Vector3(LEFT - i * 0.34, -(i + 0.5) * 0.18, b), "stone")
		_slab(n, Vector3(LEFT - (i + 1) * 0.34 - 0.03, -(i + 0.5) * 0.18, a + 0.9), Vector3(LEFT - i * 0.34, -(i + 0.5) * 0.18 + 0.006, b - 0.9), "hem")
	_slab(n, Vector3(LEFT - 11.0, DEEP - 0.3, a), Vector3(LEFT - steps * 0.34, DEEP, b), "stone")
	VetKit.weld(n)
	for m in n.find_children("*", "MeshInstance3D", true, false):
		m.set_meta("ground", true)
	n.set_meta("ground", true)
	var w := _chunk()
	# The wall behind them goes down with them; the one towards us is a rail.
	_slab(w, Vector3(LEFT - 11.0, DEEP, a - 0.2), Vector3(LEFT, HIGH, a), "wall")
	_slab(w, Vector3(LEFT - 11.0, HIGH, a - 0.24), Vector3(LEFT, HIGH + 0.05, a + 0.04), "dark")
	_slab(w, Vector3(LEFT - 11.0, DEEP, a), Vector3(LEFT - 10.8, HIGH, b), "wall")
	_slab(w, Vector3(LEFT - 11.0, HIGH, a), Vector3(LEFT - 10.76, HIGH + 0.05, b), "dark")
	_slab(w, Vector3(LEFT, 0, -0.2), Vector3(ex(2), HIGH, a), "wall")
	_slab(w, Vector3(LEFT, HIGH, -0.24), Vector3(ex(2) + 0.04, HIGH + 0.05, a + 0.04), "dark")
	_slab(w, Vector3(ex(2), 0, 0), Vector3(ex(2) + 0.03, 1.0, a), "low")
	_slab(w, Vector3(LEFT, 0, b), Vector3(ex(2), 0.95, FRONT + 0.24), "wall")
	_slab(w, Vector3(LEFT - 0.03, 0.95, b - 0.03), Vector3(ex(2) + 0.03, 1.0, FRONT + 0.27), "dark")
	_slab(w, Vector3(LEFT - 11.0, DEEP - 0.3, b), Vector3(LEFT, -0.3, b + 0.2), "stone")
	for z in [a + 0.12, b + 0.08]:
		var top := Vector3(LEFT, 0.98, z)
		var end := Vector3(LEFT - 23 * 0.34, 0.98 + DEEP, z)
		VetKit.rod(w, top, end, 0.035, _paint.brass)
		VetKit.rod(w, end, end + Vector3(-2.6, 0, 0), 0.035, _paint.brass)
		for i in 12:
			var p := top.lerp(end, i / 11.0)
			VetKit.rod(w, p, p - Vector3(0, 0.95, 0), 0.018, _paint.dark)
	VetKit.weld(w)
	# The number of the floor, cut through a plate with a light behind it.
	var floor_no := LampKit.put(self, Transform3D(Basis.IDENTITY, Vector3(LEFT + 0.85, 1.95, a)), LampKit.plate(Vector2(1.02, 0.7), {"paint": Color("2b333d"), "high": 0.04}))
	var figures := SignKit.digits("40", 0.42, Color("ffcf90"), 1.5)
	figures.position.z = 0.047
	floor_no.add_child(figures)
	_stairs_lamp = ShipKit.lamp(self, Vector3(LEFT - 6.0, 0.6, (a + b) * 0.5), Color("ff4a2a"), 1.6, 9.0, false)
	_stairs_lamp.light_cull_mask &= ~OUTSIDE


## Whoever falls on the stairs lies on the edges of the steps, not in between: a
## smooth slope over them that nobody sees.
func _slope() -> void:
	var a := ez(7)
	var b := ez(10)
	var foot := LEFT - (0.5 * 0.18 - DEEP) / FALL
	var pts := []
	for x in [LEFT - 0.17, foot]:
		for z in [a, b]:
			pts.append(Vector3(x, (x - LEFT) * FALL + 0.5 * 0.18 + 0.006, z))
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(PackedVector3Array([pts[0], pts[1], pts[2], pts[1], pts[3], pts[2]]))
	var cs := CollisionShape3D.new()
	cs.shape = shape
	var body := StaticBody3D.new()
	body.collision_layer = Solid.FLOOR
	body.collision_mask = 0
	body.add_child(cs)
	body.set_meta("steps", 0.19)
	v.solid.add_child(body)
	# (the bits of a droid or a chair that is blown up lie on the steps themselves, and none of
	# them flies out over the walls towards the street, which are only drawn low)
	var boxes := [AABB(Vector3(LEFT, 0.4, FRONT + 0.02), Vector3(RIGHT - LEFT + 0.5, 3.6, 0.5)), AABB(Vector3(LEFT - 11.0, DEEP, b), Vector3(11.0, 4.0 - DEEP, 0.5))]
	for i in 23:
		boxes.append(AABB(Vector3(LEFT - (i + 1) * 0.34, -(i + 0.5) * 0.18 + 0.006 - 0.6, a), Vector3(0.34, 0.6, b - a)))
	var bits := StaticBody3D.new()
	bits.collision_layer = DroidWreck.HOLDS
	bits.collision_mask = 0
	for room: AABB in boxes:
		var box := BoxShape3D.new()
		box.size = room.size
		var one := CollisionShape3D.new()
		one.shape = box
		one.position = room.get_center()
		bits.add_child(one)
	v.solid.add_child(bits)


## The lift, standing there with its doors open and its lamp on.
func _lift() -> void:
	var a := ez(7)
	var b := ez(9)
	var w := _chunk()
	for r in [[0.0, a], [b, FRONT + 0.24]]:
		_slab(w, Vector3(RIGHT, 0, r[0] if r[0] > 0.0 else -0.2), Vector3(RIGHT + 0.14, HIGH, r[1]), "wall")
		_slab(w, Vector3(RIGHT + 0.36, 0, r[0]), Vector3(RIGHT + 0.46, HIGH, r[1]), "wall")
		_slab(w, Vector3(RIGHT - 0.03, 0, r[0]), Vector3(RIGHT, 1.0, r[1]), "low")
		_slab(w, Vector3(RIGHT - 0.05, 0.99, r[0]), Vector3(RIGHT, 1.06, r[1]), "frame")
		_slab(w, Vector3(RIGHT - 0.04, HIGH, r[0]), Vector3(RIGHT + 0.5, HIGH + 0.05, r[1]), "dark")
	_slab(w, Vector3(RIGHT + 0.14, 0.95, FRONT + 0.1), Vector3(RIGHT + 0.36, HIGH, FRONT + 0.24), "wall")
	# (the roofs on either side of the shaft)
	_slab(w, Vector3(RIGHT + 0.46, -0.32, b + 0.2), Vector3(20.6, -0.28, FRONT + 0.25), "stone")
	_slab(w, Vector3(RIGHT + 0.46, -0.32, -0.2), Vector3(20.6, -0.28, a - 0.2), "stone")
	for z in [a + 0.05, b - 0.05]:
		VetKit.box(w, Vector3(0.62, 2.42, 0.14), Vector3(RIGHT + 0.22, 1.21, z), _paint.brass)
	_slab(w, Vector3(RIGHT, 2.4, a), Vector3(RIGHT + 0.46, HIGH, b), "wall")
	_slab(w, Vector3(RIGHT - 0.04, HIGH, a), Vector3(RIGHT + 0.5, HIGH + 0.05, b), "dark")
	_slab(w, Vector3(RIGHT - 0.03, 2.3, a), Vector3(RIGHT + 0.5, 2.44, b), "brass")
	VetKit.box(w, Vector3(0.05, 0.24, 0.12), Vector3(RIGHT - 0.03, 1.2, b + 0.4), _paint.brass)
	# The shaft round it, dark.
	_slab(w, Vector3(RIGHT + 0.46, -7.0, a - 0.2), Vector3(RIGHT + CAR + 0.3, HIGH, a - 0.02), "stone")
	_slab(w, Vector3(RIGHT + CAR + 0.12, -7.0, a - 0.2), Vector3(RIGHT + CAR + 0.3, HIGH, b + 0.2), "stone")
	_slab(w, Vector3(RIGHT + 0.46, -7.0, b + 0.02), Vector3(RIGHT + CAR + 0.3, 0.95, b + 0.2), "stone")
	_slab(w, Vector3(RIGHT + 0.46, HIGH, a - 0.24), Vector3(RIGHT + CAR + 0.34, HIGH + 0.05, a + 0.02), "dark")
	_slab(w, Vector3(RIGHT + CAR + 0.08, HIGH, a), Vector3(RIGHT + CAR + 0.34, HIGH + 0.05, b + 0.2), "dark")
	_slab(w, Vector3(RIGHT + 0.46, 0.95, b), Vector3(RIGHT + CAR + 0.1, 1.0, b + 0.24), "dark")
	VetKit.weld(w)
	VetKit.box(self, Vector3(0.04, 0.26, 0.62), Vector3(RIGHT - 0.02, 2.59, (a + b) * 0.5), _paint.dark)
	var board := DotBoard.make(Vector2(0.56, 0.2), Vector2i(28, 10))
	board.write([["40", 1, 1, Color("ffb45a")]])
	board.position = Vector3(RIGHT - 0.042, 2.59, (a + b) * 0.5)
	board.rotation_degrees.y = -90.0
	add_child(board)
	VetKit.star(self, Vector3(RIGHT - 0.1, 1.24, b + 0.4), 0.18, Color("ffcf80"), false)
	# The other door on this wall.
	_door_right(6.75)
	# The car itself.
	_car = Node3D.new()
	v._scenery.add_child(_car)
	var x0 := RIGHT + 0.46
	var x1 := RIGHT + CAR + 0.06
	_slab(_car, Vector3(RIGHT + 0.02, -0.12, a + 0.04), Vector3(x1, 0.0, b - 0.04), "dark")
	_slab(_car, Vector3(x0, 0, a + 0.02), Vector3(x1, 2.5, a + 0.08), "cream")
	_slab(_car, Vector3(x1 - 0.06, 0, a + 0.02), Vector3(x1, 2.5, b - 0.02), "cream")
	_slab(_car, Vector3(x0, 0, b - 0.08), Vector3(x1, 0.95, b - 0.02), "cream")
	for z in [a + 0.14, b - 0.14]:
		VetKit.rod(_car, Vector3(x0 + 0.1, 0.9, z), Vector3(x1 - 0.12, 0.9, z), 0.022, _paint.brass)
	VetKit.rod(_car, Vector3(x1 - 0.12, 0.9, a + 0.14), Vector3(x1 - 0.12, 0.9, b - 0.14), 0.022, _paint.brass)
	VetKit.weld(_car)
	VetKit.ride(_car)
	LampKit.on(_car, Vector3(0.05, 0.12, 1.1), Vector3(x1 - 0.063, 2.3, (a + b) * 0.5), Color("ffe4b8"), 1.8, {"out": Vector3.LEFT, "paint": Color("6b5330")})
	_car_lamp = ShipKit.lamp(_car, Vector3(x0 + 1.2, 2.2, (a + b) * 0.5), Color("ffe4b8"), 4.4, 8.0, true)
	# (Two leaves to a side: the outer one goes half as far as the inner one.)
	for s in [-1.0, 1.0]:
		for i in 2:
			var leaf := Node3D.new()
			v._scenery.add_child(leaf)
			var d := VetProps.put(leaf, "lift_door_l" if s < 0.0 else "lift_door_r", Vector3.ZERO, -90)
			d.scale *= Vector3(CAR * 0.25 / 0.799 + 0.012, 1.02, 1.0)
			leaf.position = Vector3(RIGHT + 0.2 + i * 0.075, 0, (a + b) * 0.5 + s * (CAR * 0.625 + 0.03 + i * 0.03))
			_car_leaves.append([leaf, s, 0.125 + i * 0.25])


## 4004: on the lift's own wall.
func _door_right(z: float) -> void:
	var n := _chunk()
	for s in [-1.0, 1.0]:
		VetKit.box(n, Vector3(0.2, 2.2, 0.12), Vector3(RIGHT - 0.02, 1.1, z + s * 0.56), _paint.frame)
	VetKit.box(n, Vector3(0.2, 0.12, 1.24), Vector3(RIGHT - 0.02, 2.24, z), _paint.frame)
	var paint := VetKit.worn(Color("6e4a35"), 2.2, 0.5, 0.5, 0.1, 0.2)
	VetKit.box(n, Vector3(0.08, 2.14, 1.0), Vector3(RIGHT - 0.02, 1.07, z), paint)
	VetKit.ball(n, Vector3(RIGHT - 0.1, 1.02, z - 0.4), 0.035, _paint.brass, 10)
	VetKit.weld(n)
	SignKit.paint(n, "4004", Vector3(RIGHT - 0.066, 1.66, z), -90, 0.12, SIGNS)


## Her kitchen, under its roof until she opens up.
func _her_kitchen() -> void:
	var x0 := ex(12)
	var x1 := ex(22)
	var z0 := ez(1)
	for i in 2:
		var f := _chunk(true)
		var a := lerpf(x0, x1, i * 0.5)
		var b := lerpf(x0, x1, (i + 1) * 0.5)
		_slab(f, Vector3(a - (0.1 if i == 0 else 0.0), -0.3, z0 - 0.1), Vector3(b + (0.1 if i == 1 else 0.0), 0.0, 0.0), "tiles")
		VetProps.put(f, "rug", Vector3(2.6 if i == 0 else 8.2, 0.0, -4.6 if i == 0 else -4.6), 4.0 if i == 0 else -2.0, 1.25)
		VetProps.put(f, "rug_long", Vector3(2.4 if i == 0 else 13.0, 0.0, -2.5), 0.0, 1.2)
		_weld(f)
		var n := _chunk()
		_slab(n, Vector3(a, 0, z0 - 0.2), Vector3(b, HIGH, z0), "green")
		_slab(n, Vector3(a, HIGH, z0 - 0.24), Vector3(b, HIGH + 0.05, z0 + 0.04), "dark")
		var side := x0 if i == 0 else x1
		var s := -1.0 if i == 0 else 1.0
		_slab(n, Vector3(side, 0, z0 - 0.2), Vector3(side + s * 0.2, HIGH, -0.2), "green")
		_slab(n, Vector3(side - s * 0.04, HIGH, z0 - 0.24), Vector3(side + s * 0.24, HIGH + 0.05, -0.24), "dark")
		if i == 0:
			var stove := VetProps.put(n, "stove", Vector3(1.0, 0, z0 + 0.4))
			VetProps.put_on(n, "pot", stove, "stove", Vector2(-0.1, 0.12))
			VetProps.put(n, "cabinet_kitchen", Vector3(2.0, 0, z0 + 0.3))
			VetProps.put(n, "cabinet_kitchen", Vector3(3.0, 0, z0 + 0.3))
			VetProps.put(n, "board", Vector3(2.0, 0.934, z0 + 0.32), 8)
			VetProps.put(n, "jug", Vector3(3.2, 0.934, z0 + 0.25))
			VetProps.put(n, "pot_sugar", Vector3(2.85, 0.934, z0 + 0.3))
			VetProps.put(n, "cabinet_blue", Vector3(-0.6, 0, z0 + 0.35))
			VetProps.put(n, "shelf_small", Vector3(2.5, 1.7, z0))
			VetProps.put(n, "table_low", Vector3(4.6, 0, z0 + 0.6))
			VetProps.put(n, "lamp_lantern", Vector3(4.6, 0.5, z0 + 0.6))
			VetProps.put(n, "coat_stand", Vector3(-1.2, 0, -0.75))
			VetProps.put(n, "sideboard", Vector3(4.6, 0, -0.5), 180)
			VetProps.put(n, "books_row", Vector3(4.2, 0.626, -0.5), 180)
			VetProps.put(n, "plant_small", Vector3(5.2, 0.626, -0.5))
		else:
			VetProps.put(n, "shelf_worn", Vector3(9.0, 0, z0 + 0.24))
			VetProps.put(n, "sideboard", Vector3(11.0, 0, z0 + 0.3))
			VetProps.put(n, "radio", Vector3(10.6, 0.626, z0 + 0.3))
			VetProps.put(n, "frame_stand", Vector3(11.4, 0.626, z0 + 0.3), -12)
			VetProps.put(n, "sofa_leather", Vector3(7.2, 0, z0 + 0.6), 0)
			VetProps.put(n, "plant_tall", Vector3(12.3, 0, z0 + 0.6))
			VetProps.put(n, "frame_tall", Vector3(7.2, 1.7, z0))
			VetProps.put(n, "shelf_metal", Vector3(13.4, 0, z0 + 0.3))
			VetProps.put(n, "churn", Vector3(14.6, 0, z0 + 0.4))
			VetProps.put(n, "broom", Vector3(15.1, 0, -7.35), 90)
			VetProps.put(n, "boxes_card", Vector3(11.0, 0, -0.6), 180)
			VetProps.put(n, "drawers", Vector3(8.6, 0, -0.5), 180)
			VetProps.put(n, "frame_wide", Vector3(11.0, 1.75, z0))
		_weld(n)
		_behind.append(n)
	# The table in the middle, with somebody's supper on it.
	var t := _chunk()
	var tx := (ex(17) + ex(19)) * 0.5
	var tz := ez(3.5)
	VetProps.put(t, "table_long", Vector3(tx, 0, tz), 0, 1.15)
	for e in [[-0.6, 0.1, "bowl_fruit"], [0.1, -0.2, "plate"], [0.55, 0.15, "plate"], [0.5, -0.25, "cup_blue"], [-0.1, 0.2, "teapot"]]:
		VetProps.put(t, e[2], Vector3(tx + e[0], 0.748 * 1.15, tz + e[1]), rng.randf_range(0, 360))
	VetProps.put(t, "chair_wood", Vector3(tx - 0.5, 0, tz - 0.62), 8)
	VetProps.put(t, "chair_wood", Vector3(tx + 0.62, 0, tz + 0.62), 172)
	_weld(t)
	_behind.append(t)
	for l in [[Vector3(0.9, 2.2, -5.4), 2.8], [Vector3(tx, 2.4, tz), 3.0], [Vector3(13.8, 2.2, -4.6), 2.2]]:
		var lamp := ShipKit.lamp(self, l[0], WARM, 0.0, 7.0, false)
		lamp.visible = false
		_kitchen.append([lamp, l[1]])
	for i in 3:
		var p := VetKit.puff(self, Vector3(0.9, 1.3, z0 + 0.5), 0.5, Color(0.9, 0.92, 1.0, 0.0), i * 1.9)
		p.visible = false
		_steam_big = p.scale
		_steam.append(p)
	_roof_mat = StandardMaterial3D.new()
	_roof_mat.albedo_color = Color("20252e")
	_roof_mat.roughness = 0.85
	_roof = Node3D.new()
	add_child(_roof)
	var top := HIGH + 0.06
	VetKit.box(_roof, Vector3(x1 - x0 + 0.3, 0.06, -z0 + 0.1), Vector3((x0 + x1) * 0.5, top, z0 * 0.5 - 0.1), _roof_mat)
	for i in 9:
		VetKit.box(_roof, Vector3(0.12, 0.16, -z0 - 0.4), Vector3(x0 + 0.9 + i * 1.9, top + 0.1, z0 * 0.5 - 0.1), _roof_mat)
	for r in [[Vector3(2.4, 0.7, 1.6), Vector3(3.4, 0.4, -5.6)], [Vector3(1.2, 0.5, 1.2), Vector3(10.2, 0.3, -3.0)], [Vector3(0.5, 0.4, 6.4), Vector3(7.0, 0.26, -4.4)], [Vector3(5.2, 0.34, 0.5), Vector3(9.8, 0.24, -7.0)]]:
		VetKit.box(_roof, r[0], Vector3(r[1].x, top + r[1].y, r[1].z), _roof_mat)
	VetKit.weld(_roof)


## Somebody's furniture, dragged out to hide behind: one piece on a tile, so
## that each of them can be blown to bits on its own.
func _things() -> void:
	for y in VetLanding.PLAN.size():
		for x in (VetLanding.PLAN[y] as String).length():
			var k: String = VetLanding.PLAN[y][x]
			if not VetLanding.PIECES.has(k):
				continue
			var c := Vector2i(x, y)
			var n := Node3D.new()
			v._scenery.add_child(n)
			n.position = v.cell_pos(c)
			_piece(n, String(VetLanding.PIECES[k]), c)
			v._cover[c] = n
	# What fell out of them (where nobody walks).
	var n := _chunk()
	VetProps.put(n, "books_pile", Vector3(-11.75, 0, 6.55), 20)
	VetProps.put(n, "books_few", Vector3(-10.5, -0.02, 6.5), 70)
	VetProps.put(n, "sign_wet", Vector3(16.74, 0, 8.25), -20)
	VetProps.put(n, "boots", Vector3(-15.3, 0, 0.24), 12)
	VetKit.weld(n)


## One of them, on its tile. (All as high as a man's belt, or somewhat more.)
func _piece(n: Node3D, what: String, c: Vector2i) -> void:
	var turn := rng.randf_range(-7.0, 7.0)
	match what:
		"planter":
			var side := 90.0 if c.x < 13 else 0.0
			VetProps.put(n, "planter", Vector3.ZERO, side + turn, 1.05)
			for k in [-0.36, 0.34]:
				var r := MapLand.crystal("christophsis", rng.randf_range(0.8, 0.95), rng)
				n.add_child(r)
				r.position = Vector3(0, 0.34, k).rotated(Vector3.UP, deg_to_rad(side + turn - 90.0))
				r.rotation.y = rng.randf() * TAU
				_planted(r.get_child(0), Transform3D(Basis(Vector3.UP, deg_to_rad(side + turn)), Vector3.ZERO).affine_inverse() * r.transform)
		"drawers":
			VetProps.put(n, "drawers", Vector3.ZERO, 90 + turn, 1.12)
			VetProps.put(n, "frame_stand", Vector3(0, 1.051, 0.3), 80)
			VetProps.put(n, "books_pile", Vector3(0.02, 1.051, -0.3), 100)
		"sofa":
			VetProps.put(n, "sofa_day", Vector3.ZERO, 90 + turn * 0.5, 1.0)
			VetProps.put(n, "cushion", Vector3(0, 0.42, 0.45), 60)
			n.set_meta("made", "sofa")
		"washer":
			VetProps.put(n, "cabinet_kitchen", Vector3(0, 0, -0.2), 90 + turn, 1.12)
			VetProps.put(n, "stove", Vector3(0.02, 0, 0.65), 92, 1.1)
		"crate":
			VetProps.put(n, "crate_long", Vector3.ZERO, 90 + turn, 1.12)
			VetProps.put(n, "crate_long", Vector3(0.03, 0.521, 0.04), 86 - turn, 1.08)
		"trunks":
			VetProps.put(n, "crate_old", Vector3(0.05, 0, 0), 90 + turn, 1.35)
			VetProps.put(n, "suitcase", Vector3(-0.05, 0.447, 0.26), 90 - turn, 1.15)
			VetProps.put(n, "suitcase", Vector3(0.12, 0.447, -0.3), 84, 1.0)
		"table":
			# On its side, the legs towards the stairs.
			var h := Node3D.new()
			n.add_child(h)
			VetProps.put(h, "table_long", Vector3(0, -0.36, 0), 0, 0.92)
			h.rotation_degrees = Vector3(90, 90 + turn, 0)
			h.position.y = 0.41
		"armchair":
			VetProps.put(n, "chair_arm", Vector3.ZERO, 90 + turn * 3.0, 1.12)
			VetProps.put(n, "box_card", Vector3(0.1, 0, 0.68), 30)
		"bookcase":
			# Fallen on its long side, its back to the stairs.
			var h := Node3D.new()
			n.add_child(h)
			VetProps.put(h, "shelf_worn", Vector3(0, -0.85, 0), 0, 0.85)
			h.rotation_degrees = Vector3(0, 90 + turn, 90)
			h.position.y = 0.52
	VetKit.weld(n)


## The crystals of a cluster that would stick out through the boards stand
## further in. in_box: from the cluster to the planter as it stands.
const BOX_IN := Vector2(0.69, 0.215)          # from its middle to its boards, along it and across
const BOX_RIM := 0.485

func _planted(m: MeshInstance3D, in_box: Transform3D) -> void:
	var to := in_box * m.transform
	var a := m.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var col: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var order: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
	# (each of them has a shade of its own)
	var out := {}
	for i in range(0, order.size(), 3):
		for j in 3:
			var p := to * v[order[i + j]]
			var q := to * v[order[i + (j + 1) % 3]]
			if p.y > BOX_RIM:
				continue
			if q.y > BOX_RIM:
				q = p.lerp(q, (BOX_RIM - p.y) / (q.y - p.y))
			var of := snappedf(col[order[i]].g, 0.002)
			var by: Rect2 = out.get(of, Rect2(p.x, p.z, 0, 0))
			out[of] = by.expand(Vector2(p.x, p.z)).expand(Vector2(q.x, q.z))
	var back := to.basis.inverse()
	for i in v.size():
		var by: Rect2 = out.get(snappedf(col[i].g, 0.002), Rect2())
		var way := Vector3(maxf(0.0, -BOX_IN.x - by.position.x) - maxf(0.0, by.end.x - BOX_IN.x), 0, maxf(0.0, -BOX_IN.y - by.position.y) - maxf(0.0, by.end.y - BOX_IN.y))
		v[i] += back * way
	a[Mesh.ARRAY_VERTEX] = v
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	m.mesh = mesh


## The camera goes and looks there; if it is still out at a shot, as soon as it is back.
func _see(at: Vector3, near: float, steep: float, tries := 10) -> void:
	if v.aim.active() and tries > 0:
		v.after(0.15, _see.bind(at, near, steep, tries - 1))
	else:
		v.look_at_place(at, near, steep)


## One more of them up the stairs, at a trot: it stands at the foot of them,
## where nobody sees it, and is up in so many seconds (as BattleView.arrive).
const TROT := 0.7

func come_up(u: Dictionary, delay: float) -> float:
	v._add_unit(u)
	var f := v.fighter(u)
	if f == null:
		return 0.0
	f.node.position = v.cell_pos(Vector2i(-4, 8))
	if delay <= 0.4:
		_see(v.cell_pos(u.cell), 19.0, 44.0)
	f.place()
	f._yaw = PI * 0.5
	f.node.rotation.y = PI * 0.5
	f.stance.yaw = PI * 0.5
	f.pace = TROT
	var way := []
	for x in range(-3, u.cell.x):
		way.append(Vector2i(x, 8))
	way.append(u.cell)
	var t := delay + f.move(way, delay)
	v.after(t, func(): f.pace = 1.0)
	return t


# ================================================================ the woman next door

const PEEPS := Vector3(1.28, 0, -1.02)        # where she stands behind her door: beside its handle, out of its way
const DOORSTEP := Vector3(0.9, 0, -0.1)       # where she comes out to, and by way of where she goes back in (round the open door)
const ROUND_IT := Vector3(1.0, 0, -1.6)
const GAIT := ["walk/easy", 1.28]             # how she walks, and metres a second of that clip
const HASTE := 1.35
const HURRY := 1.9             # (somebody is on his way in)

var _she := {}                 # her walk: {doing, yaw, spin, speed, t, ...}

func _neighbour() -> void:
	var node := Node3D.new()
	v.add_child(node)
	node.position = PEEPS
	node.rotation.y = -0.35
	var rig := VetFolk.make(node, Vector3.ZERO, 0.0, VetFolk.NEIGHBOUR)
	rig.play_anim("gest/idle_neutral", 0.0)
	var body := CrewBody.on_rig(rig)
	VetPortAfter.in_order(rig.skeleton())
	node.visible = false
	var label := Node3D.new()
	node.add_child(label)
	var ring := MeshInstance3D.new()
	node.add_child(ring)
	her = {"t": {"uid": -9500, "name": "Neighbour", "rank": "private"}, "hp": 1, "max_hp": 1, "side": Game.REPUBLIC, "cell": VetLanding.HERS}
	v._units[-9500] = {"node": node, "rig": rig, "label": label, "ring": ring, "team": Color.WHITE}
	# (what falls out of her door, on her and on the floor in front of it)
	var out := ShipKit.lamp(self, Vector3(1.0, 1.95, 1.15), WARM, 1.5, 3.4, false)
	out.visible = false
	_kitchen.append([out, 1.5])
	_she = {"doing": "", "node": node, "rig": rig, "body": body, "yaw": node.rotation.y, "spin": 0.0, "speed": 0.0, "turn": {}}


## 4003 opens a hand's width, she says it, and then it is open: hers, the one
## by the lift, and you can see in.
func let_in() -> void:
	var b: Node = v.rules
	_see(Vector3(1.6, 0, 0.4), 18.0, 48.0)
	Sfx.play_from("locker_open", self, Vector3(0.85, 1, 0), -6.0)
	_she.node.visible = true
	var front: Node3D = _leaves["4003"]
	var back: Node3D = _leaves["back"]
	v._gaps.clear()
	for l in [front, back]:
		v.solid.let_through(l, true)
	for k in _kitchen:
		(k[0] as Light3D).visible = true
	for n in _behind:
		n.visible = true
	Sfx.loop_at("pot_boil", _steam[0], -12.0, 3.0, 16.0)
	var tw := v._tw()
	tw.tween_property(front, "rotation_degrees:y", 16.0, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_method(_kitchen_light, 0.0, 0.5, 0.45)
	tw.tween_callback(func():
		var talk: KillTalk = b.hud.talk if b != null and b.hud != null else null
		if talk != null:
			talk._stop()
			talk._speak(her, "neighbour", "In. In! Through the kitchen, it comes out by the lift. And tell Ferris he still owes me sugar.")
			talk._name.text = "Neighbour"
			VetFolk.face(_she.rig).speak(talk._line.total)
			b.mission.thank_her())
	tw.tween_interval(0.15)
	tw.tween_callback(func():
		Sfx.play_from("door_open", self, Vector3(0.85, 1, 0), -4.0)
		_step_aside())
	tw.tween_property(front, "rotation_degrees:y", 100.0, 0.85).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.parallel().tween_property(back, "rotation_degrees:y", 98.0, 0.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.parallel().tween_method(_kitchen_light, 0.5, 1.0, 0.8)
	_roof_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for m in _roof.get_children():
		(m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tw.parallel().tween_property(_roof_mat, "albedo_color:a", 0.0, 0.8).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func(): _roof.visible = false)


func _kitchen_light(k: float) -> void:
	for l in _kitchen:
		(l[0] as Light3D).light_energy = float(l[1]) * k


## Her door is open: she comes out on the step, waves them in and goes back into
## the room to let them by.
func _step_aside() -> void:
	v.after(0.62, func():
		if not _she.get("in", false):
			_she_goes([DOORSTEP], 0.0))
	v.after(1.75, func():
		if not _she.get("in", false):
			(_she.rig as TrooperRig).gesture("gest/hands_forward"))
	v.after(4.6, _she_goes_in)


func _she_goes_in() -> void:
	if not _she.get("in", false):
		_she.in = true
		_she_goes([ROUND_IT, v.cell_pos(VetLanding.HERS)], 0.7)


## A man goes along these tiles: if that is in through her door she is out of it
## first. Returns how much longer he waits before he sets off (seconds).
func lets_in(way: Array, delay: float) -> float:
	var at := way.find(VetLanding.DOOR)
	if at < 0 or not _she.get("node", self).visible or _she.doing in ["round", "stands"] and _she.get("in", false):
		return 0.0
	_she_goes_in()
	_she.hurry = true
	# (far enough in that he doesn't run into her)
	var from: Vector3 = _she.node.position
	var left := -1.9
	for p: Vector3 in _she.way:
		left += from.distance_to(p)
		from = p
	return maxf(0.0, (1.9 if _she.doing == "turn" else 0.3) + maxf(0.0, left) / HURRY - delay - float(at) * CELL / 4.5)


## Off along these points, and round to face that way when she's there.
func _she_goes(points: Array, face: float) -> void:
	_she.way = points
	_she.face = face
	_she.turn = {}
	_she.doing = "turn"


## Round on her own feet, there, and round again: a step of it each frame, with
## a beginning and an end to everything.
func _she_walks(delta: float) -> void:
	var node: Node3D = _she.node
	var rig: TrooperRig = _she.rig
	var body: CrewBody = _she.body
	if not node.visible:
		return
	var points: Array = _she.get("way", [])
	var to: Vector3 = points[0] if not points.is_empty() else node.position
	var way := (to - node.position) * Vector3(1, 0, 1)
	match String(_she.doing):
		"turn":
			var off := angle_difference(float(_she.yaw), atan2(way.x, way.z))
			if absf(off) < 0.45 and _she.turn.is_empty() or _she_turns(atan2(way.x, way.z), delta):
				_she.doing = "walk"
				rig.play_anim(GAIT[0], 0.4, 0.6 if body.left_first() else 0.1)
				body.walking = true
		"walk":
			var left := way.length()
			if points.size() > 1 and left < 0.45:
				points.pop_front()
				return
			var rest := left + (0.0 if points.size() < 2 else to.distance_to(points[1]))
			var want := minf(HURRY if _she.get("hurry", false) else HASTE, sqrt(2.0 * 1.1 * maxf(0.0, rest - 0.02)))
			_she.speed = move_toward(float(_she.speed), want, 2.2 * delta)
			var off := angle_difference(float(_she.yaw), atan2(way.x, way.z)) if left > 0.3 else 0.0
			_she.spin = lerpf(float(_she.spin), clampf(off * 5.0, -2.8, 2.8), 1.0 - exp(-9.0 * delta))
			_she.yaw = float(_she.yaw) + float(_she.spin) * delta
			node.rotation.y = float(_she.yaw)
			var ahead := Vector3(sin(float(_she.yaw)), 0, cos(float(_she.yaw))) if left > 0.3 else way.normalized()
			node.position += ahead * minf(left, float(_she.speed) * delta)
			var k := maxf(float(_she.speed), 0.12) / float(GAIT[1])
			var stride := clampf(sqrt(k), 0.35, 1.12)
			body.stride = stride
			rig.clip_speed(clampf(k / stride, 0.5, 1.5))
			if points.size() < 2 and left < 0.05:
				_she.doing = "round"
				_she.speed = 0.0
				_she.spin = 0.0
				body.walking = false
				body.stride = 1.0
				rig.clip_speed(1.0)
				rig.play_anim("gest/idle_neutral", 0.5)
		"round":
			if _she_turns(float(_she.face), delta):
				_she.doing = "stands"
	# She looks where she is going before she turns there, else at whoever is
	# nearest; and if somebody is at her door already she doesn't stand in it.
	var best := 7.0
	var eyes := Vector3.INF
	for u in v._units.values():
		var n: Node3D = u.node
		if n == node or not u.rig is TrooperRig or not n.is_visible_in_tree():
			continue
		var far := n.position.distance_to(node.position)
		if far < best:
			best = far
			eyes = n.global_position + Vector3.UP * 1.62
		if far < 1.5 and _she.doing == "stands" and node.position.z > -1.0:
			_she_goes_in()
	if _she.doing in ["turn", "walk"] and way.length() > 0.6:
		eyes = to + way.normalized() * 1.5 + Vector3.UP * 1.35
	body.gaze = eyes


## A turn on the spot, her boots taking the steps for it. True once she's round.
func _she_turns(want: float, delta: float) -> bool:
	var t: Dictionary = _she.turn
	if t.is_empty():
		var by := angle_difference(float(_she.yaw), want)
		if absf(by) < 0.05:
			return true
		var secs := 0.5 + 0.55 * absf(by) / (PI / 2.0)
		t = {"from": _she.yaw, "by": by, "secs": secs, "t": 0.0}
		_she.turn = t
		(_she.body as CrewBody).turn(by, secs)
	t.t = minf(1.0, float(t.t) + delta / float(t.secs))
	_she.yaw = float(t.from) + float(t.by) * smoothstep(0.0, 1.0, float(t.t))
	_she.node.rotation.y = float(_she.yaw)
	if float(t.t) < 1.0:
		return false
	_she.turn = {}
	return true


# ================================================================ the one across the street

func _red_floor() -> void:
	_red_mat = CineKit.shader_mat(RED)
	var half := Vector2(CELL * 1.5 - 0.04, CELL * 2.5 - 0.04)
	_red_mat.set_shader_parameter("half", half)
	_red = VetKit.box(self, Vector3(half.x * 2.0, 0.004, half.y * 2.0), Vector3(0, 0.03, FRONT * 0.5), _red_mat)
	_red.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_red.visible = false
	_glint = VetKit.star(self, Vector3.ZERO, 1.6, Color("ff8a60"), true)
	_glint_big = _glint.scale
	_glint.visible = false


func _his_window(i: int) -> Vector3:
	return Vector3(_mid(i) * 0.45 - 6.0, 14.0, 66.0)


func _mid(i: int) -> float:
	var r: Rect2i = VetLanding.WINDOWS[i]
	return (ex(r.position.x) + ex(r.end.x)) * 0.5


## He looks in at this window now (-1: nowhere). A glint in its glass, and the
## floor he can see turns red.
func watched(i: int) -> void:
	if i == _seen:
		return
	var tw := v._tw()
	if _seen >= 0:
		tw.tween_method(_red_k, 1.0, 0.0, 0.3)
	_seen = i
	if i < 0:
		tw.tween_callback(func(): _red.visible = false)
		return
	tw.tween_callback(func():
		_red.position.x = _mid(i)
		_red.visible = true
		_glint.position = Vector3(_mid(i) + 0.8, 1.05, FRONT + 0.2)
		_glint.visible = true
		Sfx.play_from("aim_in", self, _glint.position, 2.0, 0.0, 1.25))
	tw.tween_method(_red_k, 0.0, 1.0, 0.55).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(_glint, "scale", _glint_big * 1.5, 0.28).from(_glint_big * 0.1).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_glint, "scale", _glint_big * 0.05, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_callback(func(): _glint.visible = false)


func _red_k(k: float) -> void:
	_red_mat.set_shader_parameter("k", k)


## One shot out of the dark, at this man. Returns how long it takes.
func sniper(i: int, m: Dictionary, hit: bool, dmg: int, dead: bool) -> float:
	var from := _his_window(i)
	var place: Vector3 = v.hit_place(m)
	var to := place
	if not hit:
		# Past him, into the floor or the wall behind.
		to = place + Vector3([-0.55, 0.55].pick_random(), 0, 0)
		var way := (to - from).normalized()
		var stop: Dictionary = v.solid.between(to, to + way * 9.0)
		to = stop.position if not stop.is_empty() else to + way * (to.y / maxf(0.05, -way.y))
	var at_glass := from.lerp(to, (from.z - FRONT - 0.1) / maxf(0.1, from.z - to.z))
	_see(v.cell_pos(m.cell), 17.0, 42.0)
	Sfx.play_from("charge_beep", self, Vector3(_mid(i), 1, FRONT), -2.0, 0.0, 1.5)
	var fire := 0.75
	var near := from.lerp(to, 0.45)
	v.after(fire, func():
		Sfx.play_from("blaster_sniper", self, Vector3(at_glass.x, 3.0, FRONT + 8.0), 5.0, 0.03)
		_flash_at(from)
		v.after(near.distance_to(at_glass) / BattleFx.SPEED, _glass_out.bind(i, at_glass))
		var t := v.fx.bolt(near, to, Color("ff5038"), "body" if hit else "cover", 1.9)
		v.fx.shake = maxf(v.fx.shake, 0.5)
		v.after(t, func():
			v.fx.flash(to + (from - to).normalized() * 0.3, Color("ff7048"), 5.0, 5.0, 0.18)
			if not hit:
				v.fx.sparks(to, (from - to).normalized(), 16, Color("ffc48a"), 1.3)
				v.fx.puff(to, 5, Color(0.6, 0.55, 0.5, 0.6), 0.6, 0.8, 0.9)
				v._float_text(place + Vector3(0, 0.7, 0), "Missed", Color("cfd8e0"))
				return
			v._float_text(place + Vector3(0, 0.7, 0), "-%d" % dmg, Color("ff6a50"), 1.2)
			var push := (to - from) * Vector3(1, 0, 1)
			if dead:
				v.die(m, push.normalized() * 2.6 + Vector3(0, 0.8, 0))
			else:
				v.flinch(m, from)
				if v.fighter(m) != null:
					v.fighter(m).rock(push.normalized(), 2.2)
			v.update_unit(m, false)))
	v.after(fire + 0.5, func():
		Sfx.play("boom_far", -14.0)
		watched(-1))
	return fire + (2.2 if dead else 1.3)


## His muzzle, far off: a star that is gone at once.
func _flash_at(at: Vector3) -> void:
	var s := VetKit.star(self, at, 9.0, Color("ff7a50"), false)
	var tw := v._tw()
	tw.tween_property(s, "scale", s.scale * 0.05, 0.16)
	tw.tween_callback(s.queue_free)


## The first shot through a window takes its glass along.
func _glass_out(i: int, at: Vector3) -> void:
	var panes: Array = _glass.get(i, [])
	if panes.is_empty():
		return
	_glass[i] = []
	Sfx.play_from("lamp_break", self, at, 4.0)
	Sfx.play_from("lamp_break", self, at + Vector3(1, 0, 0), 1.0, 0.1, 0.8)
	for p in panes:
		var g := p as MeshInstance3D
		var size: Vector3 = (g.mesh as BoxMesh).size
		_shards(g.position, size)
		g.queue_free()


## Splinters that fly in, turn over, fall, slide on and lie there: the ones
## you see fly are the ones that lie on the floor afterwards.
func _shards(at: Vector3, size: Vector3) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p in [[-0.04, -0.05], [0.05, -0.03], [0.012, 0.07]]:
		st.set_normal(Vector3.BACK)
		st.add_vertex(Vector3(p[0], p[1], 0))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = st.commit()
	mm.instance_count = 60
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	var mat := VetKit.glass(0.34, Color(0.72, 0.88, 1.0))
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(at - Vector3(4, 2, 7), Vector3(8, 5, 8))
	add_child(mi)
	var all := []
	for k in mm.instance_count:
		var p := at + Vector3(rng.randf_range(-0.5, 0.5) * size.x, rng.randf_range(-0.5, 0.5) * size.y, 0)
		all.append({"p": p, "v": Vector3(rng.randf_range(-0.9, 0.9), rng.randf_range(-0.2, 2.0), -rng.randf_range(0.6, 5.6)),
			"b": Basis(Vector3.BACK, rng.randf() * TAU), "axis": Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)).normalized(),
			"spin": rng.randf_range(4.0, 17.0), "k": rng.randf_range(0.35, 1.5) * (1.0 if rng.randf() < 0.85 else 1.8), "flat": rng.randf() * TAU, "down": false})
		mm.set_instance_transform(k, Transform3D(all[k].b.scaled(Vector3.ONE * all[k].k), p))
	_flying.append({"mm": mm, "all": all, "t": 0.0})


## One frame of all the glass in the air.
func _fly_glass(delta: float) -> void:
	for f in _flying.duplicate():
		f.t += delta
		var mm: MultiMesh = f.mm
		for k in f.all.size():
			var s: Dictionary = f.all[k]
			if not s.down:
				s.v.y -= 9.8 * delta
				s.p += s.v * delta
				s.b = Basis(s.axis, s.spin * delta) * s.b
				var under := 0.024 if s.p.z < FRONT - 0.1 else SILL + 0.004
				if s.p.y <= under and s.p.y > under - 0.3:
					s.p.y = under + 0.004 * (k % 4)
					s.down = true
					s.v.y = 0.0
			elif s.v.length_squared() > 0.0004:
				# (It slides on a little, and is flat at once.)
				s.v *= exp(-7.0 * delta)
				s.p += s.v * delta
				if s.p.y > 0.3:
					s.p.z = maxf(s.p.z, FRONT - 0.06)
			else:
				continue
			var turn: Basis = s.b
			if s.down:
				turn = Basis(Vector3.UP, s.flat) * Basis(Vector3.RIGHT, PI * 0.5)
			mm.set_instance_transform(k, Transform3D(turn.scaled(Vector3.ONE * s.k), s.p))
		if f.t > 2.5:
			_flying.erase(f)


# ================================================================ a man down

# ================================================================ the lift

## He makes room for the next one in the lift.
func step_back(u: Dictionary) -> void:
	v.move_unit(u, [u.cell])


## Everybody is in. It shuts, and it goes down. Returns how long that takes.
func lift_off() -> float:
	var mid := Vector3(RIGHT + 1.4, 0, ez(8))
	v.watch(func(_k: float) -> Vector3: return mid, 11.5, 40.0, Vector2(-0.75, -0.35), 1.6)
	watched(-1)
	# (The last of them may still be on his way through the doors.)
	var wait := 0.0
	for f in _riders():
		wait = maxf(wait, f.arrives_in())
	if wait > 0.0:
		v.after(wait, _make_room)
	else:
		_make_room()
	v.after(wait + 0.8, func(): Sfx.play_from("lift_doors", self, mid, 2.0))
	for l in _car_leaves:
		var leaf: Node3D = l[0]
		v._tw().tween_property(leaf, "position:z", ez(8) + float(l[1]) * CAR * float(l[2]), 1.3).set_delay(wait + 0.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	v.after(wait + 2.3, func(): Sfx.play_from("lift_ride", self, mid, -2.0))
	v.after(wait + 0.9, func():
		if v.goals != null:
			v.goals.visible = false)
	var riding := []
	for u in v._units.values():
		var f: Fighter = u.get("fighter")
		if maxf((u.node as Node3D).position.x, f._plan.x if f != null and not f.done else -INF) > RIGHT:
			riding.append([u.node, (u.node as Node3D).position.y])
	v._tw().tween_method(func(y: float):
		_car_y = y
		_car.position.y = y
		for r in riding:
			if is_instance_valid(r[0]):
				(r[0] as Node3D).position.y = float(r[1]) + y, 0.0, -5.4, 2.4).set_delay(wait + 2.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	return wait + 4.7


## Those who are in the lift, or on their way into it.
func _riders() -> Array[Fighter]:
	var out: Array[Fighter] = []
	for u in v.rules.units if v.rules != null else []:
		var f := v.fighter(u)
		if f != null and int(u.hp) > 0 and not f.done and maxf(f.node.position.x, f._plan.x) > RIGHT:
			out.append(f)
	return out


## Everybody in the lift faces its doors, and whoever stands right behind them
## goes a step further in, so that no rifle is in their way.
func _make_room() -> void:
	var time := 0.8              # (one after the other, so that no two of them stand there breathing in step)
	for f in _riders():
		var p := f.node.position
		p.x = maxf(p.x, RIGHT + 1.45)
		f.target = {}
		f.watch_dir = null
		f._plan = p
		f.stance = {"kind": Fighter.OPEN, "dir": Vector2i.ZERO, "side": 0, "pos": p, "yaw": -PI * 0.5, "wall": false}
		f._shift(p, -PI * 0.5, time, false)
		time += 0.3


func _process(delta: float) -> void:
	if v == null or not v.is_visible_in_tree():
		return
	_t += delta
	_she_walks(delta)
	for u in v._units.values():
		if u.rig is DroidRig and not u.has("boots"):
			u.boots = VetLandingBoots.on(u.rig, _floor_under)
	if not _flying.is_empty():
		_fly_glass(minf(delta, 0.05))
	if _stairs_lamp != null:
		_stairs_lamp.light_energy = 1.3 + 0.7 * sin(_t * 2.1)
	var steaming := _roof != null and not _roof.visible
	for i in _steam.size():
		var s := _steam[i] as MeshInstance3D
		s.visible = steaming
		if steaming:
			var k := fposmod(_t * 0.35 + i / 3.0, 1.0)
			s.position.y = 1.2 + k * 1.1
			s.scale = _steam_big * (0.6 + k * 0.9)
			(s.material_override as ShaderMaterial).set_shader_parameter("c", Color(0.9, 0.92, 1.0, sin(k * PI) * 0.16))
