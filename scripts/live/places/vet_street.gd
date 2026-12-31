extends VetPlace
## The same way as this evening (VetPortTown), at night and straight through:
## the pad, the gate, the main street, the square, and the court up to where
## the dash begins. The droids have shut it: their blocks are in the road.
## Nobody lives here now, they are all behind their shutters. The pilot fights
## his way down it (VetMain).
##
## covers: what one can get behind (VetDashCover), his and theirs alike.
## solids: what stops a bolt and the camera, each as high as it is.

const AMBIENT := 0.86 * 1.3
## The blocks of the curfew: [x, z, yaw]. Two and a half metres long, 1.05 high.
const BLOCKS := [[-2.7, -30.4, 8.0], [2.6, -32.6, -6.0], [-2.1, -49.4, 4.0], [-2.3, -59.4, -5.0], [1.7, -65.4, 6.0], [-2.2, -69.6, -3.0], [2.3, -76.9, 3.0], [-1.9, -86.2, 5.0], [1.1, -95.4, -4.0], [-2.4, -101.2, 4.0],
	[2.6, -108.6, 10.0], [-4.4, -110.4, -12.0], [6.6, -116.6, 82.0], [15.4, -115.6, 88.0], [21.8, -112.6, 93.0], [36.6, -114.6, 90.0], [44.6, -112.2, 92.0]]
## What stood there already: [mid of its foot, size, yaw, low].
const THERE := {
	"crates": [Vector3(0.1, 0, -20.75), Vector3(3.9, 1.04, 1.1), 0.0, true],
	"box_l": [Vector3(-4.9, 0, -20.3), Vector3(2.5, 2.52, 6.2), 88.0, false],
	"box_r": [Vector3(5.05, 0, -20.2), Vector3(2.5, 2.52, 6.2), 91.5, false],
	"wall_l": [Vector3(-7.8, 0, -42.0), Vector3(2.7, 3.2, 8.6), 0.0, false],
	"wall_r": [Vector3(7.8, 0, -42.0), Vector3(2.7, 3.2, 8.6), 0.0, false],
	"speeder1": [Vector3(2.55, 0, -53.6), Vector3(1.34, 1.06, 3.5), 1.0, true],
	"speeder2": [Vector3(-2.1, 0, -76.6), Vector3(2.1, 1.1, 3.5), 0.0, true],
	"speeder3": [Vector3(2.5, 0, -89.7), Vector3(1.34, 1.06, 3.5), -1.0, true],
	"speeder4": [Vector3(10.2, 0, -112.7), Vector3(2.1, 1.1, 3.5), -119.0, true],
	"speeder5": [Vector3(29.6, 0, -117.05), Vector3(2.5, 1.0, 3.3), 91.0, true],
	"cart": [Vector3(9.3, 0, -107.1), Vector3(2.15, 1.1, 1.0), 208.0, true],
}
## What stands out further than what is solid of it, or is thin: [x, z, across, along, yaw].
const STICKS_OUT := [
	[-4.2, -2.8, 3.1, 1.5, 0.0], [4.2, -2.8, 3.1, 1.5, 0.0], [-4.75, -4.3, 0.3, 1.8, 0.0], [4.75, -4.3, 0.3, 1.8, 0.0],      # the shuttle's wings, and its guns
	[-4.85, -43.6, 0.18, 0.7, 0.0], [4.85, -43.6, 0.18, 0.7, 0.0], [-4.85, -40.35, 0.18, 0.75, 0.0], [4.85, -40.35, 0.18, 0.75, 0.0],      # the mast's struts
	[-5.95, -41.93, 0.9, 0.45, -5.0], [-5.4, -40.25, 0.5, 0.35, 0.0],
	[-14.33, -39.02, 1.8, 0.62, 2.0], [-15.95, -38.36, 0.6, 0.4, 0.0], [-16.8, -37.7, 0.7, 0.35, 0.0],
	[72.3, -116.9, 0.7, 2.4, 0.0], [72.67, -114.2, 0.7, 2.1, 5.0], [72.3, -111.9, 0.7, 2.4, 10.0],      # the bars at the end of the court
	[36.3, -125.8, 39.4, 2.0, 0.0], [73.3, -125.8, 10.0, 2.0, 0.0],      # (no way in between the shops)
]
const CONES := [Vector2(-7.89, -32.59), Vector2(7.91, -32.59), Vector2(9.41, -29.49), Vector2(-10.59, -25.79)]

var town: VetPortTown
var solids := VetDashSolids.new()
var covers: Array[VetDashCover] = []
var ship: Node3D
var _sky: ShaderMaterial
var _alarm: Array = []
var _haze: Array = []
var _sounds: Array = []
var _look := 0.0
var _t := 0.0


func build(_args: Array) -> void:
	town = VetPortTown.new(self, true)
	town.pad()
	town.cargo()
	town.gate()
	town.street()
	town.square()
	town.court()
	town.barricade()
	_blocks()
	town.finish()
	light = town.root
	VetPortKit.city(self, 1140, Vector2(12, -70), 235.0, VetPortTown.clear())
	_sky = VetPortKit.sky(self, Vector3(-0.35, 0, -1).normalized(), 0.12)
	VetPortKit.motes(self, 260)
	var lanes := [[Vector3(-160, 42, -70), Vector3(170, 50, -84), 3], [Vector3(60, 64, 120), Vector3(38, 58, -300), 3]]
	VetPortKit.traffic(self, lanes)
	Flyby.lanes(self, lanes, 11.0)
	_weather()
	VetPortKit.airy(self, env, _sky, [Vector3(0.055, 0.110, 0.24), Vector3(0.024, 0.052, 0.135), Vector3(0.006, 0.015, 0.048)])
	_ship()
	_floor()
	mark("start", Vector3(0.0, 0, -13.9), 180.0)
	start = "start"
	Sfx.loop_at("klaxon", _node(Vector3(5.5, 3.2, -38)), -15.0, 9.0, 80.0)
	_sounds = [Sfx.loop("engine_deep", self, -20.0), Sfx.loop("sky_traffic", self, -11.0)]
	RenderingServer.frame_pre_draw.connect(_lamps)


func _exit_tree() -> void:
	if RenderingServer.frame_pre_draw.is_connected(_lamps):
		RenderingServer.frame_pre_draw.disconnect(_lamps)
	for p in _sounds:
		if is_instance_valid(p):
			(p as Node).queue_free()


func _node(at: Vector3) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	n.position = at
	return n


func _blocks() -> void:
	var plots := {}
	var lamps := {}
	for i in BLOCKS.size():
		var e: Array = BLOCKS[i]
		var k := int(float(e[1]) / 24.0) * 10 + int(float(e[0]) / 24.0)
		if not plots.has(k):
			plots[k] = town._plot("Blocks", Vector3(e[0], 0.5, e[1]))
			lamps[k] = []
		VetWayCourt._block((plots[k] as VetPortKit.Plot).solid, VetPortKit.put(Vector3(e[0], 0, e[1]), e[2]))
		# (a lamp on every one of them, or one would run into them)
		for s: float in [-1.0, 1.0]:
			var foot := VetPortKit.put(Vector3(e[0], 0, e[1]), e[2]) * Transform3D(Basis.IDENTITY, Vector3(s * 1.13, 1.05, 0))
			lamps[k].append(foot)
			town.glows.append([foot * Vector3(0, 0.083, 0), 0.5, Color("ffb040")])
	for k: int in plots:
		VetWayCourt.beacons(plots[k], lamps[k])


# ================================================================ the night

func _weather() -> void:
	env.background_color = Color("0a1426")
	env.ambient_light_color = Color("4a648f")
	env.ambient_light_energy = AMBIENT
	env.fog_enabled = true
	env.fog_light_color = Color("1f3c66")
	env.fog_light_energy = 1.0
	env.fog_density = 0.0058
	env.fog_sky_affect = 0.0
	env.glow_bloom = 0.05
	env.tonemap_exposure = 1.55
	# (a moon over the roofs, so that what runs about has an edge)
	var moon := DirectionalLight3D.new()
	add_child(moon)
	moon.look_at_from_position(Vector3(0.45, 0.9, -0.5), Vector3.ZERO)
	moon.light_color = Color("8fb0ea")
	moon.light_energy = 0.46
	moon.shadow_enabled = false
	for e in [[AABB(Vector3(-9, 0, -104), Vector3(18, 5, 58)), 60, 6.5, Color("6f9ccc"), 0.030], [AABB(Vector3(-20, 0, -40), Vector3(40, 3, 40)), 40, 6.0, Color("7f98b8"), 0.024],
		[AABB(Vector3(-12, 0, -128), Vector3(64, 5, 26)), 50, 6.5, Color("6f9ccc"), 0.028]]:
		var h := VetHaze.make(self, e[0], e[1], e[2], e[3], e[4])
		h.flow = Vector3(0.12, 0, 0.34)
		_haze.append(h)
	# The alarm: red lamps that go round, at the gate and over the square. They
	# don't reach far: a man washed red down the street looks as if he's been hit.
	var red := []
	for at: Vector3 in [Vector3(5.5, 3.1, -38.0), Vector3(-6.6, 3.6, -39.0), Vector3(-9.6, 4.6, -115.4)]:
		var l := VetPortKit.beam(self, at, at + Vector3(0, -0.25, 1), Color("ff2a14"), 4.6, 34, 17, false, 60)
		l.light_specular = 0.3
		_alarm.append([l, _alarm.size() * 2.1])
		VetPortKit.light(self, at + Vector3(0, 0.1, 0.0), Color("ff2a14"), 1.5, 4.5, false, 50)
		VetKit.ball(self, at + Vector3(0, 0.02, 0), 0.10, VetKit.lit(Color("ff3a20"), 3.0), 10)
		red.append([at + Vector3(0, 0.02, 0), 1.6, Color("ff3018")])
	VetPortKit.glows(self, red)


func _ship() -> void:
	ship = AttackShuttle.create()
	add_child(ship)
	AttackShuttle.legs(ship, 1.0)
	AttackShuttle.wings(ship, 1.0)
	AttackShuttle.hatch(ship, 1.0)
	AttackShuttle.hatch_button(ship, 0.0, 1.0)
	VetPortKit.light(ship, Vector3(0, 2.75, -7.2), Color("ffb27a"), 1.2, 4.8, false, 40)
	VetPortKit.beam(ship, Vector3(0, 2.8, -8.6), Vector3(0, 0, -14.0), Color("ffb884"), 2.0, 46, 9.0, true, 40)


# ================================================================ what is solid

func _floor() -> void:
	floor_at = town.floor_at
	tread_at = Callable(town, "tread_at") if town.has_method("tread_at") else floor_at
	for i in town.solids.size():
		if i == town.gate_box:
			continue
		var at: Vector3 = town.solids[i][0]
		var size: Vector3 = town.solids[i][1]
		var yaw: float = town.solids[i][2]
		solid(at, size, yaw)
		solids.add(Vector3(at.x, 0.5, at.z), Vector3(size.x, 1, size.z), yaw, "", true, false)
		var wide := maxf(size.x, size.z)
		if wide > 7.0 and minf(size.x, size.z) < 0.5 or absf(at.z - VetPortTown.GATE_Z) < 0.3:
			continue                             # (the fence, and the kerbs of the gate: a bolt goes through)
		var high := 7.0 if wide > 5.9 or absf(size.z - 3.5) < 0.01 else (size.y if size.y < 1.2 else (1.9 if wide > 3.9 else 0.85))
		if not _known(at):
			solids.add(Vector3(at.x, high / 2.0, at.z), Vector3(size.x, high, size.z), yaw, "", false, true)
	for b in town.blinds.list:
		if not _known(b.xf.origin):
			var c := solids.add(b.xf.origin, b.half * 2.0, 0.0, "", false, true)
			c.xf = b.xf
			c.inv = b.inv
	for e in town.posts:
		post(e[0], e[1])
		if float(e[1]) > 2.0:
			solids.add((e[0] as Vector3) + Vector3(0, 0.25, 0), Vector3(float(e[1]) * 1.7, 0.5, float(e[1]) * 1.7), 0.0, "", false, true)
	for id: String in THERE:
		var e: Array = THERE[id]
		_cover(id, e[0], e[1], e[2], e[3])
	for i in BLOCKS.size():
		var e: Array = BLOCKS[i]
		var size := Vector3(2.5, 1.06, 0.62)
		_cover("block%d" % i, Vector3(e[0], 0, e[1]), size, e[2], true)
		solid(Vector3(e[0], 0.5, e[1]), size, e[2])
	# The shuttle.
	solid(Vector3(0, 0, -1.7), Vector3(4.9, 3, 16.6))
	solid(Vector3(0, 0, 3.5), Vector3(13.4, 3, 10.6))
	solid(Vector3(0, 0, -11.0), Vector3(1.9, 3, 2.6))
	solids.add(Vector3(0, 2.2, -1.7), Vector3(4.9, 4.4, 16.6), 0.0, "", false, true)
	for e: Array in STICKS_OUT:
		solid(Vector3(e[0], 1, e[1]), Vector3(e[2], 2, e[3]), e[4])
	for c: Vector2 in CONES:
		post(Vector3(c.x, 0, c.y), 0.12)
	walls.append([Vector2(0, 1), 14.6])
	walls.append([Vector2(-1, 0), 18.6])
	walls.append([Vector2(0, -1), 126.9])
	walls.append([Vector2(1, 0), 76.0])


func _known(at: Vector3) -> bool:
	for id: String in THERE:
		var p: Vector3 = THERE[id][0]
		if Vector2(p.x - at.x, p.z - at.z).length() < 0.35:
			return true
	return false


func _cover(id: String, at: Vector3, size: Vector3, yaw: float, low: bool) -> void:
	var c := VetDashCover.new().setup(id, "block" if id.begins_with("block") else id.rstrip("0123456789"), at, size, yaw, 999, low)
	covers.append(c)
	solids.add(at + Vector3(0, size.y / 2.0, 0), size, yaw, id, false, true)


# ================================================================ a frame

func tick(delta: float) -> void:
	super(delta)
	_t += delta
	for e in _alarm:
		var a := _t * 3.3 + float(e[1])
		(e[0] as Node3D).global_basis = Basis.looking_at(Vector3(sin(a), -0.28, cos(a)).normalized())
	for h in _haze:
		(h as VetHaze).tick(delta)


func _lamps() -> void:
	if _t < _look and _t > 0.1:
		return
	_look = _t + 0.2
	var c := get_viewport().get_camera_3d()
	if c != null:
		town.lamps_near(c.global_position)
