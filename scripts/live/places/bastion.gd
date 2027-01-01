extends VenatorSet
## The Bastion as she dies (story/chip/sabotage.txt): the aft corridor of deck
## six, the bunk rooms the men pour out of, the junction with its fire, the bay
## with the last three escape pods, and Bulkhead 7, which comes down between
## you and Capt. Uro.
##
##   [do alarm on]     the beacons turn, by the ship's ordinary light
##   [do blast]        the reactor's first blow: the lights die and come back red
##   [do quake 0.6]    a smaller one
##   [do hatches]      the bunk rooms open
##   [do fall]         the junction's left arm comes down, and burns (red: it has)
##   [do door]         Bulkhead 7 comes down         [wait_cue door]
##   [do pod shut]     the last pod's hatch shuts    [wait_cue pod]
##   [do pod away]     and she's gone
##
## Three corners of it are only for the camera ([cam nine], [cam cushions],
## [cam signals]): deck nine with the Admiral, the pod Crowe picked, and
## Starrs's switch.
##
## The corridor runs down -z, two and a half metres to either side of its middle
## (VenatorSet.HALF); M and K are only what distances along it are counted in.

const AFT := 2.48                       # where it begins: a shut gate
const BUNKS := -9.966                   # the middle of the bunk rooms' doors
const CROSS := -3.0 * M                 # the middle of the junction
const BAY := -24.758                    # the middle of the pod bay's door
const DOOR_Z := -6.0 * M - 4.5 * K      # the bulkhead's own line
const LAST := -41.17                    # the hangar's gate
const DROP := 3.24                      # how far up the bulkhead hangs
const SLOT := 1.66                      # the middle of its slot of glass
const BACK := HALF + 2.0 * DEEP         # the far side of the corridor's walls: two door frames, back to back
const POD_X := -M - 2.6 * K             # the pod bay's outer wall
const NINE := Vector3(-46.0, 0, 0)      # deck nine, by its lift
const SIGNALS := Vector3(34.0, 0, 0)    # and Starrs's room
const LEVER := Vector3(-0.32, 0.935, 0.69)       # the knob of Starrs's switch, in his room
const SIT := 0.85                       # how far from the middle of a pod a man sits in it
const PODS := [-5.0 * M - 0.4 * K, -5.0 * M - 4.6 * K, -5.0 * M - 8.8 * K]      # and where its hatches are

var day := 1.0            # the ship's own light
var red := 0.0            # the alarm's
var want_day := 1.0
var want_red := 0.0
var _dark := 0.0          # seconds of black left
var turns := 0.0          # the beacons
var _beams: Array = []    # the arm that comes down: [node, where it lies, how it's turned, seconds it takes, where it was before (null: out of sight)]
var _loose_ends: Array = []
var _down := -1.0
var _flames: Array = []
var _leaves: Array = []   # the bunk rooms' doors: [node, k]
var _open := false
var _slab: Node3D
var _fall := -1.0         # seconds since it let go
var _beacons: Array = []
var _hatch: Array = []    # the last pod's: [node, shut, light]
var _pod_t := -1.0
var _away := -1.0


func build(args: Array) -> void:
	sound = "room_hall"
	sound_db = -10.0
	env.fog_enabled = true
	env.fog_light_color = Color("2a1c20")
	env.fog_density = 0.012
	_corridor()
	_bunk_rooms()
	_junction()
	_pod_bay()
	_bulkhead()
	_beyond()
	_signals()
	_deck_nine()
	laid()
	_plan()
	_cameras()
	floor_at = _floor
	start = "start"
	if "red" in args:
		want_day = 0.0
		want_red = 1.0
		day = 0.0
		red = 1.0
		turns = 1.0
		_down = 9.0
	_arm_down()
	light_up(day, red)


# ---------------------------------------------------------------- the ship

func _corridor() -> void:
	end(Vector3(0, 0, AFT + 0.172), 180.0, "gates", 1)
	corridor(Vector3(0, 0, AFT), Vector3(0, 0, CROSS + 3.42), "plsvcpp|lvpsD", "lpsvclp|vlpsD", "--o----|o----o-", "aft", [1, 2])
	corridor(Vector3(0, 0, CROSS - 3.42), Vector3(0, 0, DOOR_Z + 0.34), "pvlpsD|spvlps", "lpsvplcp|svplps", "-o----o-|---o--", "fore", [1, 2])
	for e in [[1.0, -11.2, "aft1_r"], [-1.0, -11.2, "aft1_l"]]:
		lay("Pipe", Transform3D(Basis.IDENTITY, Vector3(float(e[0]) * 2.58, 0, float(e[1]))), e[2], 1)
	for j in 7:
		lamp_pair(Vector3(0, 3.25, -j * M), 3.1, 2.4 if j % 2 == 1 else 1.5, [1, 2, 2, 0, 1, 1, 2][j], Color("ff2614") if j % 2 == 1 else Color("ff7a4a"))
	# red beacons high on the wall, one side and then the other
	for e in [[1.0, -7.0], [-1.0, -21.4], [1.0, -22.8], [-1.0, -28.8]]:
		_beacon(Vector3(float(e[0]) * 2.70, 2.78, float(e[1])), float(e[0]))
	# what hangs out of the ceiling
	for e in [[0.9, -3.72, 0.0], [-0.8, -6.7, 1.7], [0.45, -20.34, 0.6], [-0.95, -22.57, 2.9], [0.7, -28.52, 4.0]]:
		var x := float(e[0])
		var z := float(e[1])
		var a := float(e[2])
		cable([Vector3(x, 3.56, z), Vector3(x + 0.07 * cos(a), 3.25, z + 0.08 * sin(a)), Vector3(x + 0.26 * cos(a), 2.98, z + 0.22 * sin(a)),
				Vector3(x + 0.16 * cos(a + 1.3), 2.70, z + 0.26 * sin(a + 1.3)), Vector3(x + 0.05, 2.5, z + 0.1)], 0.021, null, null, 0.05)
	cable([Vector3(-1.4, 3.56, -18.9), Vector3(-0.5, 2.95, -19.3), Vector3(0.6, 2.98, -20.0), Vector3(1.5, 3.56, -20.6)], 0.03)
	sparks(Vector3(0.75, 2.5, -4.55 * M), Vector3(0, -0.4, 0.3), 3.4)
	sparks(Vector3(-0.75, 2.6, -1.33 * M), Vector3(0.2, -0.5, 0.2), 4.2)
	for z in [-1.7, -3.2, -4.7, -6.1]:
		smoke(Vector3(rng.randf_range(-0.9, 0.9), 2.85, z * M), 2.1, Color(0.42, 0.36, 0.35, 0.16), 6, Vector3(0.05, 0.02, 0.12), Vector3(1.6, 0.35, 1.8), 9.0)
	sign_("DECK 6  AFT", Vector3(0, 2.05, AFT + 0.186), 180.0, Color("262b38"), 0.34, null, false)


func _beacon(at: Vector3, side: float) -> void:
	var hold := Node3D.new()
	hold.position = at
	add_child(hold)
	lathe([[0.0, 0.0], [0.075, 0.0], [0.075, 0.03], [0.055, 0.05]], worn(Color("23282e"), 0.6, 0.6, 0.5, 0.4, 0.0), Vector3.ZERO, 0, 360, 20, hold)
	var glass := CineKit.shader_mat(PANE, {"glow": Vector3(1.0, 0.13, 0.06), "power": 0.0})
	lathe([[0.05, 0.05], [0.052, 0.12], [0.035, 0.155], [0.0, 0.165]], glass, Vector3.ZERO, 0, 360, 20, hold)
	hold.rotation_degrees.z = side * 90.0
	var l := ShipKit.spot(self, at + Vector3(-side * 0.14, 0.02, 0), at + Vector3(-side * 3.4, -2.0, -2.2), Color("ff2a14"), 0.0, 40.0, 7.5, false)
	l.spot_angle_attenuation = 0.6
	_beacons.append({"light": l, "glass": glass, "phase": rng.randf() * TAU, "side": side})


func _bunk_rooms() -> void:
	for s in [-1.0, 1.0]:
		var lot := "bunks_r" if s > 0.0 else "bunks_l"
		var near: float = s * BACK
		var far: float = s * (BACK + 5.0 * U)
		var z0 := -12.05
		var z1 := -7.09
		# the wall with the door in it, and the three others
		var parts := [[z1, -8.478, "vl"], [-8.478, -11.454, "D"], [-11.454, z0, "p"]]
		for e in parts:
			var a := Vector3(near, 0, e[0])
			var b := Vector3(near, 0, e[1])
			wall(a if s > 0.0 else b, b if s > 0.0 else a, e[2], lot, 1)
		room(Vector3(near, 0, z0), Vector3(far, 0, z1), ["plsvp", "pvslp", "plvlp" if s > 0.0 else "", "" if s > 0.0 else "plvlp"], lot, 1)
		roof(Vector3(near, 0, (z0 + z1) / 2.0), Vector3(far, 0, (z0 + z1) / 2.0), "--o--", lot, 1, z1 - z0)
		deck(Vector3(near, 0, (z0 + z1) / 2.0), Vector3(far, 0, (z0 + z1) / 2.0), "", "", "--o--", 1, z1 - z0)
		var hold := Node3D.new()
		hold.position = Vector3(s * HALF, 0, BUNKS)
		hold.rotation_degrees.y = -s * 90.0
		add_child(hold)
		_leaves.append([loose("Door_Leaf", hold, Vector3(0, -0.03, 0), 1), 0.0])
		var at := Vector3(s * 6.2, 0, -9.75)
		var l := ShipKit.lamp(self, at + Vector3(0, 2.9, 0), Color("ffe2b8"), 2.6, 5.0, false)
		lamps.append({"light": l, "cold": 2.6, "red": 1.6, "col": Color("ff5a30"), "group": 1})
		# their beds, and what they left on them
		for z in [-1.45, 1.45]:
			for y in [0.42, 1.55]:
				box(Vector3(2.0, 0.1, 0.8), at + Vector3(s * 0.2, y, z), worn(Color("59636e"), 1.2, 0.7, 0.5, 0.3, 0.2))
				box(Vector3(1.86, 0.1, 0.7), at + Vector3(s * 0.2, y + 0.09, z), worn(Color("8d8674"), 0.8, 0.6, 0.9, 0.0, 0.0))
				box(Vector3(0.34, 0.09, 0.5), at + Vector3(s * 0.94, y + 0.18, z), worn(Color("b9b5a8"), 0.6, 0.4, 0.95, 0.0, 0.0))
			for x in [-0.827, 1.227]:
				for e in [-0.34, 0.2]:
					rod(at + Vector3(s * x, 0, z + signf(z) * e), at + Vector3(s * x, 2.0, z + signf(z) * e), 0.025, worn(Color("3a424b"), 0.8, 0.6, 0.5, 0.4, 0.2))


## Four gates round a square. The one on the right is shut; behind the one on the
## left the roof comes down.
func _junction() -> void:
	var at := Vector3(0, 0, CROSS)
	gate(at + Vector3(0, 0, 3.08), 0.0, "cross_n")
	gate(at + Vector3(0, 0, -3.08), 0.0, "cross_s")
	gate(at + Vector3(3.08, 0, 0), 90.0, "cross_e", true)
	gate(at + Vector3(-3.08, 0, 0), 90.0, "cross_w")
	deck(at + Vector3(0, 0, HALF), at - Vector3(0, 0, HALF), "", "", "", 0)
	roof(at - Vector3(HALF, 0, 0), at + Vector3(HALF, 0, 0), "o-o-o", "cross_o", 0)
	# the arm: two of its four rows of roof are what comes down first
	var a := at - Vector3(HALF + THICK, 0, 0)
	var b := a - Vector3(4.0 * U, 0, 0)
	wall(a + Vector3(0, 0, HALF), b + Vector3(0, 0, HALF), "pvlp", "arm", 3)
	wall(b - Vector3(0, 0, HALF), a - Vector3(0, 0, HALF), "plvp", "arm", 3)
	deck(a, b, "plvp", "pvlp", "", 3)
	end(b - Vector3(0.172, 0, 0), 90.0, "arm", 3)
	roof(a, b, "-..-", "arm", 3)
	var steel := worn(Color("3c404b"), 1.6, 0.9, 0.55, 0.4, 0.2)
	for e in [[1, Vector3(-4.72, 1.02, 0.05), Vector3(19.5, 2.0, 1.5), 0.62], [2, Vector3(-6.05, 1.24, 0.0), Vector3(-25.0, -3.0, 2.0), 0.80]]:
		var hold := Node3D.new()
		add_child(hold)
		var was := a - Vector3((int(e[0]) + 0.5) * U, -3.47, 0)
		loose("Roof", hold, Vector3(0, -3.47, 0), 3)
		_beams.append([hold, at + (e[1] as Vector3), e[2], e[3], was])
	# (from where one end stands to where the other leans)
	for e in [[Vector3(-3.78, 0.10, 1.35), Vector3(-4.02, 2.05, -2.45)], [Vector3(-3.72, 0.07, 2.3), Vector3(-4.05, 0.13, -0.9)], [Vector3(-6.95, 0.06, -1.9), Vector3(-6.75, 2.7, 2.2)]]:
		var way: Vector3 = (e[1] as Vector3) - (e[0] as Vector3)
		var x := Vector3.UP.cross(way).normalized()
		var turn := Basis(x, way.cross(x).normalized(), way.normalized()).get_euler() * (180.0 / PI)
		var mid := at + ((e[0] as Vector3) + (e[1] as Vector3)) / 2.0
		var g := ShipKit.put(self, "Column_MetalSupport", mid, 0.0, Vector3(0.75, 0.95, way.length() / 4.0), "engine")
		if g != null:
			_beams.append([g, mid, turn, 0.62 + 0.13 * _beams.size(), null])
	# a heap of plate and pipe under them, in six loads that don't land together.
	# (heap: how high it is there, from the middle of the arm)
	var heap := func(x: float, z: float) -> float:
		return 1.45 * exp(-pow((x + 5.5) / 1.1, 2.0) - pow((z + 0.5) / 1.5, 2.0)) + 0.9 * exp(-pow((x + 5.0) / 0.8, 2.0) - pow((z - 1.6) / 0.9, 2.0))
	var plates := [steel, _paints[3]["wall"], worn(Color("2b2e36"), 1.3, 1.0, 0.6, 0.45, 0.1)]
	for load_ in 6:
		var parts := []
		for i in 15:
			var k := rng.randf()
			var size := Vector3(lerpf(0.16, 1.05, k * k), rng.randf_range(0.03, 0.2), rng.randf_range(0.14, 0.62))
			if i % 5 == 4:
				size = Vector3(rng.randf_range(0.7, 1.5), 0.07, 0.07)
			var x := rng.randf_range(-6.9, -3.75)
			var z := rng.randf_range(-2.3, 2.3)
			var high: float = heap.call(x, z)
			var lean := 6.0 + 34.0 * minf(high, 1.0)
			var turn := Vector3(rng.randf_range(-lean, lean), rng.randf_range(0, 180), rng.randf_range(-lean, lean))
			var q := Basis.from_euler(turn * (PI / 180.0))
			var tall := absf(q.x.y) * size.x + absf(q.y.y) * size.y + absf(q.z.y) * size.z
			parts.append([size, Vector3(x, maxf(high - 0.05, tall / 2.0 - 0.012), z), turn])
		_beams.append([lump(parts, plates[load_ % 3]), at, Vector3.ZERO, 0.55 + 0.09 * load_, null])
	# (one lies in the gate, the other leans on the far one)
	for e in [[Vector3(-3.85, 0.14, -1.85), Vector3(-3.72, 0.14, 1.5), 0.9], [Vector3(-5.9, 0.35, 1.5), Vector3(-7.22, 2.75, -0.45), 0.75]]:
		var y := ((e[1] as Vector3) - (e[0] as Vector3)).normalized()
		var x := y.cross(Vector3.RIGHT).normalized()
		var hold := Node3D.new()
		add_child(hold)
		loose("Pipe", hold, Vector3.ZERO, 3)
		_beams.append([hold, at + (e[0] as Vector3), Basis(x, y, x.cross(y)).get_euler() * (180.0 / PI), e[2], null])
	# what hangs out of the hole
	for e in [[-4.6, -1.3, 1.4], [-5.2, 0.7, 1.0], [-5.6, -0.3, 1.9], [-4.9, 1.9, 0.8]]:
		var x := float(e[0])
		var z := float(e[1])
		var low := float(e[2])
		_loose_ends.append(cable([at + Vector3(x, 3.75, z), at + Vector3(x + 0.05, 3.3, z + 0.06), at + Vector3(x - 0.12, 2.6 + low * 0.1, z + 0.16), at + Vector3(x + 0.03, 2.2, z + 0.05), at + Vector3(x + 0.1, 1.2 + low * 0.35, z - 0.05)], 0.02, null, null, 0.05))
	lamp_pair(at + Vector3(-5.4, 3.25, 0), 2.2, 0.0, 3, Color("ff2614"), 5.0, false)
	_flames.append(fire(at + Vector3(-4.1, 0.12, -0.9), 1.5, 7.5, 5.0))
	_flames.append(fire(at + Vector3(-5.4, 0.1, 1.0), 1.3, 5.0, 2.6))
	smoke(at + Vector3(-3.4, 2.3, 0), 2.3, Color(0.2, 0.16, 0.15, 0.4), 10, Vector3(0.28, 0.14, 0), Vector3(0.9, 0.4, 1.6), 6.0)
	sparks(at + Vector3(-2.3, 2.9, -0.9), Vector3(0.6, -0.2, 0.3), 2.6)


## The arm before it falls, as it falls, and where it lies.
func _arm_down() -> void:
	for e in _beams:
		var n: Node3D = e[0]
		var u := clampf(_down / float(e[3]), 0.0, 1.0)
		var after := maxf(0.0, _down - float(e[3]))
		var bump := Vector3(0, 0.09 * exp(-after * 8.0) * absf(sin(after * 21.0)) if after > 0.0 else 0.0, 0)
		if e[4] == null:
			n.visible = _down > 0.0
			n.position = (e[1] as Vector3) + Vector3(0, 3.4 * (1.0 - u * u), 0) + bump
			n.rotation_degrees = (e[2] as Vector3) * lerpf(0.35, 1.0, u)
		else:
			n.position = (e[4] as Vector3).lerp(e[1], u * u) + bump
			n.rotation_degrees = (e[2] as Vector3) * u
	for n: Node3D in _loose_ends:
		n.visible = _down > 0.35
	for f in _flames:
		f.on = smoothstep(0.25, 1.6, _down)
		((f.at as Node3D).get_child(0) as CPUParticles3D).emitting = _down > 0.2


## Deck nine, for the Admiral. The lift that brought him down is behind him; the
## corridor runs from it to where the reactor burns, round a corner to the left,
## and that's the way he and his men go, until the corner hides them.
func _deck_nine() -> void:
	var turn := NINE + Vector3(0, 0, -2.0 * M)        # (where it goes round the corner)
	end(NINE + Vector3(0, 0, AFT + 0.172), 180.0, "nine_s", 1)
	corridor(NINE + Vector3(0, 0, AFT), turn + Vector3(0, 0, 3.42), "pvpslvpsp", "lpsvplpsv", "--o----o-", "nine", [1])
	gate(turn + Vector3(0, 0, 3.08), 0.0, "nine_n", false, 2)
	gate(turn + Vector3(-3.08, 0, 0), 90.0, "nine_n", false, 2)
	room(turn + Vector3(-HALF, 0, -HALF), turn + Vector3(HALF, 0, HALF), ["", "psvlsp", "pvslvp", ""], "nine_n", 2)
	roof(turn - Vector3(HALF, 0, 0), turn + Vector3(HALF, 0, 0), "o-o-o", "nine_n", 2)
	deck(turn + Vector3(0, 0, HALF), turn - Vector3(0, 0, HALF), "", "pvslvp", "", 2)
	var a := turn - Vector3(HALF + THICK, 0, 0)
	var b := a - Vector3(7.0 * U, 0, 0)
	corridor(a, b, "plvpslp", "pvlpslv", "-------", "nine_w", [3])
	end(b - Vector3(0.172, 0, 0), 90.0, "nine_w", 3)
	lamp_pair(NINE + Vector3(0, 3.25, -0.4), 3.2, 2.5, 1, Color("ff6a48"))
	lamp_pair(NINE + Vector3(0, 3.25, -M), 3.0, 1.7, 2, Color("ff2614"), 6.2, false)
	_beacon(NINE + Vector3(2.70, 2.78, -5.7), 1.0)
	_beacon(NINE + Vector3(-2.70, 2.78, -2.0), -1.0)
	# what burns, out of sight: its light on the far wall, and its smoke
	fire(turn + Vector3(-8.0, 0.1, 0.9), 1.5, 7.0, 5.5)
	fire(turn + Vector3(-9.3, 0.1, -1.0), 1.2, 5.0, 3.0)
	ShipKit.spot(self, turn + Vector3(-5.6, 1.3, 0.2), turn + Vector3(2.7, 1.7, -0.3), Color("ff7a30"), 17.0, 50.0, 11.0, false)
	smoke(turn + Vector3(-3.0, 2.3, 0), 2.4, Color(0.22, 0.17, 0.15, 0.42), 12, Vector3(0.34, 0.08, 0.12), Vector3(1.0, 0.4, 1.4), 6.0)
	smoke(NINE + Vector3(0, 2.9, -1.3 * M), 2.1, Color(0.42, 0.36, 0.35, 0.18), 7, Vector3(0.02, 0.02, 0.2), Vector3(1.4, 0.3, 2.0), 9.0)
	sparks(NINE + Vector3(-0.8, 2.75, -1.25 * M), Vector3(0.2, -0.5, 0.3), 1.9)
	cable([NINE + Vector3(-0.8, 3.56, -1.25 * M), NINE + Vector3(-0.7, 3.3, -1.24 * M), NINE + Vector3(-0.95, 3.0, -1.23 * M), NINE + Vector3(-0.8, 2.75, -1.25 * M)], 0.021)
	# where he is, and which way it is
	var plate := worn(Color("23282e"), 1.0, 0.5, 0.5, 0.4, 0.2)
	var wall_ := turn.z - HALF + 0.05
	box(Vector3(1.8, 0.58, 0.05), NINE + Vector3(0.0, 2.40, wall_ - 0.025), plate)
	for y in [2.645, 2.155]:
		box(Vector3(1.7, 0.045, 0.006), NINE + Vector3(0.0, y, wall_ + 0.002), hazard(0.1))
	sign_("REACTOR", NINE + Vector3(0.24, 2.40, wall_ + 0.006), 0.0, Color("ffb46a"), 0.30)
	for i in 2:
		for e in [1.0, -1.0]:
			shiny(Vector3(0.18, 0.030, 0.006), NINE + Vector3(-0.68 + i * 0.16, 2.40 + e * 0.065, wall_ + 0.004), Vector3.BACK, Color("ffb46a"), 1.4, null, {"throw": 0.10}).rotation_degrees.z = e * 45.0
	box(Vector3(0.05, 0.42, 1.15), NINE + Vector3(-HALF + 0.045, 2.42, -3.07), plate)
	sign_("DECK 9", NINE + Vector3(-HALF + 0.076, 2.42, -3.07), 90.0, Color("cfe6ff"), 0.26)


## Signals: a small room with a switch in it, and a pod behind the chair.
func _signals() -> void:
	var at := SIGNALS
	var lo := at + Vector3(-2.5 * U, 0, -1.72)
	var hi := at + Vector3(2.5 * U, 0, 1.52)
	room(lo, hi, ["pvlvp", "", "lps", "spl"], "signals", 2)
	wall(lo, Vector3(at.x - 0.56, 0, lo.z), "pl", "signals", 2)        # (either side of the pod's hatch)
	wall(Vector3(at.x + 1.16, 0, lo.z), Vector3(hi.x, 0, lo.z), "vp", "signals", 2)
	box(Vector3(1.74, TALL - 2.46, 0.06), Vector3(at.x + 0.3, (TALL + 2.46) / 2.0, lo.z - 0.02), worn(Color("3a3d47"), 1.4, 0.5, 0.5, 0.3, 0.1))
	roof(Vector3(lo.x, 0, -0.1), Vector3(hi.x, 0, -0.1), "-o-o-", "signals", 2, hi.z - lo.z)
	deck(Vector3(lo.x, 0, -0.1), Vector3(hi.x, 0, -0.1), "", "", "-o-o-", 2, hi.z - lo.z)
	var steel := worn(Color("6b747d"), 1.4, 0.5, 0.5, 0.45, 0.25)
	var dark := worn(Color("20262d"), 1.2, 0.5, 0.5, 0.35, 0.1)
	# his desk: a console between two cheeks, three screens, a sloped board of keys
	box(Vector3(2.3, 0.08, 0.72), at + Vector3(0, 0.78, 1.0), dark)
	box(Vector3(2.2, 0.76, 0.36), at + Vector3(0, 0.38, 1.17), dark)        # (room for his boots under it)
	box(Vector3(2.2, 0.5, 0.06), at + Vector3(0, 1.06, 1.32), dark, null, Vector3(12, 0, 0))
	for s in [-1.0, 1.0]:
		lump([[Vector3(0.05, 0.88, 0.74), Vector3(s * 1.17, 0.44, 1.01)], [Vector3(0.05, 0.44, 0.30), Vector3(s * 1.17, 1.08, 1.25), Vector3(12, 0, 0)]], steel).position = at
	_pad(Vector3(2.28, 0.06, 0.085), 0.026, at + Vector3(0, 0.80, 0.635), worn(Color(0.035, 0.036, 0.04), 0.6, 0.5, 0.6, 0.0, 0.0), self)
	for i in 3:
		var s := box(Vector3(0.6, 0.34, 0.012), at + Vector3(-0.72 + i * 0.72, 1.07, 1.283), CineKit.shader_mat(SCREEN, {"seed": float(i) * 3.7, "col": Vector3(0.35, 0.75, 1.0) if i != 1 else Vector3(1.0, 0.45, 0.2)}), null, Vector3(12, 0, 0))
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_board(at + Vector3(0, 0.855, 1.045))
	# the switch: a lever as long as his hand, and it wants to go back, so his
	# right hand stays on it (_holds_it). It stands in a gate of its own, on stripes
	var top := at + LEVER
	var foot := Vector3(top.x, 0.82, top.z + 0.05)
	box(Vector3(0.235, 0.008, 0.20), foot + Vector3(0, 0.004, 0.01), hazard(0.055))
	box(Vector3(0.15, 0.034, 0.17), foot + Vector3(0, 0.017, 0.01), dark)
	box(Vector3(0.022, 0.004, 0.14), foot + Vector3(0, 0.036, 0.01), Models.mat(Color("020203"), 0.0, 1.0))
	for s in [-1.0, 1.0]:
		cable([foot + Vector3(s * 0.052, 0.03, -0.055), foot + Vector3(s * 0.052, 0.072, -0.045), foot + Vector3(s * 0.052, 0.078, 0.01), foot + Vector3(s * 0.052, 0.072, 0.065), foot + Vector3(s * 0.052, 0.03, 0.075)], 0.006, steel)
	rod(foot + Vector3(0, 0.03, 0), top, 0.011, steel)
	lathe([[0.0, -0.026], [0.013, -0.0225], [0.0225, -0.013], [0.026, 0.0], [0.0225, 0.013], [0.013, 0.0225], [0.0, 0.026]], worn(Color("7a2018"), 0.5, 0.4, 0.5, 0.1, 0.0), top, 0, 360, 20)
	# what else is on his desk: where the lines come in, two of them plugged
	# through, and the watch's log with a pencil on it
	var sockets := []
	var rims := []
	for i in 14:
		var hole := at + Vector3(-1.02 + (i % 7) * 0.07, 0.822, 0.70 + int(i / 7.0) * 0.062)
		rims.append([Vector3(0.036, 0.006, 0.036), hole])
		sockets.append([Vector3(0.018, 0.008, 0.018), hole])
	lump([[Vector3(0.52, 0.006, 0.14), at + Vector3(-0.81, 0.821, 0.731)]], worn(Color("3a434c"), 1.0, 0.6, 0.45, 0.4, 0.0), null, false)
	lump(rims, steel, null, false)
	lump(sockets, Models.mat(Color("020203"), 0.0, 1.0), null, false)
	for e in [[0, 9, Color("8a2a1c")], [3, 5, Color("20242a")]]:
		var a := at + Vector3(-1.02 + (int(e[0]) % 7) * 0.07, 0.826, 0.70 + int(int(e[0]) / 7.0) * 0.062)
		var b := at + Vector3(-1.02 + (int(e[1]) % 7) * 0.07, 0.826, 0.70 + int(int(e[1]) / 7.0) * 0.062)
		cable([a, a + Vector3(0.004, 0.045, -0.004), (a + b) / 2.0 + Vector3(0, 0.062, -0.03), b + Vector3(-0.004, 0.045, -0.004), b], 0.0065, worn(e[2], 0.5, 0.4, 0.6, 0.0, 0.0))
	var book := Node3D.new()
	book.position = at + Vector3(0.36, 0.82, 0.735)
	book.rotation_degrees.y = 174.0
	add_child(book)
	box(Vector3(0.30, 0.012, 0.17), Vector3(0, 0.006, 0), worn(Color("4a3326"), 0.5, 0.6, 0.8, 0.0, 0.0), book)
	var lines := []
	for s in [-1.0, 1.0]:
		box(Vector3(0.138, 0.006, 0.155), Vector3(s * 0.071, 0.014, 0), worn(Color("a79f8c"), 0.5, 0.5, 0.95, 0.0, 0.0), book, Vector3(0, 0, s * 1.6))
		for i in 7:
			lines.append([Vector3(0.10 - 0.03 * fposmod(sin(i * 3.7 + s) * 4.0, 1.0), 0.0006, 0.0022), Vector3(s * 0.069 - 0.006, 0.0186, -0.055 + i * 0.018), Vector3(0, 0, s * 1.6)])
	lump(lines, Models.mat(Color("3a3630"), 0.0, 1.0), book, false)
	rod(Vector3(0.03, 0.022, 0.05), Vector3(0.15, 0.022, -0.04), 0.0035, worn(Color("a5781f"), 0.4, 0.4, 0.6, 0.0, 0.0), book)
	_chair(at + Vector3(0, 0, 0.2), steel, dark)
	# the pod's hatch right behind it, with its green lamps: the same as in the bay
	var n := Node3D.new()
	n.position = at + Vector3(0.3, 0, -1.56)
	add_child(n)
	_hatch_frame(n, "POD", true)
	_hatch_leaf(n)
	_night_behind(n)
	lamp_pair(at + Vector3(0, 3.25, 0.2), 2.6, 1.7, 2, Color("ff3a1c"), 5.0, true)
	ShipKit.lamp(self, at + Vector3(0, 1.35, 0.95), Color("8fd0ff"), 1.1, 2.2, false)
	smoke(at + Vector3(0, 2.6, 0), 1.6, Color(0.42, 0.36, 0.35, 0.14), 5, Vector3(0.06, 0.02, 0.05), Vector3(1.0, 0.3, 1.0), 9.0)


## What he works with, on a slope towards him: keys in blocks with their
## letters on, a row of lamps over them, sliders, two dials; nearer to him a row
## of switches, a strip that reads out the channel and buttons under it. Thin
## lines round what belongs together. All of one colour is one mesh.
func _board(at: Vector3) -> void:
	var p := Node3D.new()
	p.position = at
	p.rotation_degrees.x = -11.0
	add_child(p)
	lump([[Vector3(2.16, 0.03, 0.44), Vector3.ZERO]], worn(Color("2f373f"), 1.2, 0.6, 0.45, 0.4, 0.0), p)
	const FACE := 0.0152                          # (the top of that plate)
	var well := []
	var black := []
	var pale := []
	var ink := []
	var metal := []
	var lit := [[], [], []]
	var caps := []
	var white := []
	for i in 32:
		var x := -1.0 + i * 0.0625 + (0.02 if i % 8 >= 4 else -0.02)
		# (one lamp to every other key: most of them steady green, amber, a red one)
		if i % 2 == 0:
			lit[2 if i % 14 == 4 else (1 if i % 6 == 2 else 0)].append([Vector3(0.026, 0.008, 0.012), Vector3(x + 0.03, 0.018, 0.172)])
		ink.append([Vector3(0.046, 0.001, 0.0025), Vector3(x, FACE + 0.0003, 0.150)])
		if i in range(6, 11) or i in range(22, 26):
			continue        # (sliders and dials)
		for j in 4:
			var key := Vector3(x, FACE, 0.118 - j * 0.042)
			(white if (i * 7 + j * 5) % 11 == 0 else caps).append(key)
			# what stands on it: a short line, or two
			var long := 0.007 + 0.003 * ((i * 5 + j * 3) % 4)
			var to: Array = black if (i * 7 + j * 5) % 11 == 0 else ink
			to.append([Vector3(long, 0.0006, 0.0028), key + Vector3(-0.006 + long * 0.5 - 0.004, 0.0142, 0.004)])
			if (i + j * 3) % 5 < 2:
				to.append([Vector3(0.007, 0.0006, 0.0028), key + Vector3(-0.006, 0.0142, -0.003)])
	# (each block of keys sits in a well of its own)
	for e in [[-0.844, 0.40], [0.0, 0.715], [0.781, 0.40]]:
		well.append([Vector3(float(e[1]), 0.0012, 0.186), Vector3(float(e[0]), FACE, 0.055)])
	for i in 5:
		var x := -0.63 + i * 0.066
		black.append([Vector3(0.008, 0.0015, 0.14), Vector3(x, FACE + 0.0003, 0.055)])
		for k in 5:
			ink.append([Vector3(0.010, 0.0008, 0.0016), Vector3(x + 0.013, FACE + 0.0003, 0.0 + k * 0.0275)])
		pale.append([Vector3(0.032, 0.018, 0.016), Vector3(x, 0.022, 0.02 + 0.09 * absf(sin(i * 2.1)))])
	# nearer to him: switches in a row, most of them up
	var z := -0.085
	for i in 8:
		var x := -0.97 + i * 0.077
		var up_ := (i * 5) % 7 != 3
		black.append([Vector3(0.030, 0.003, 0.040), Vector3(x, FACE + 0.001, z)])
		metal.append([Vector3(0.013, 0.004, 0.013), Vector3(x, FACE + 0.003, z), Vector3(0, 45, 0)])
		metal.append([Vector3(0.007, 0.026, 0.007), Vector3(x, FACE + 0.013, z + (0.006 if up_ else -0.006)), Vector3(26.0 if up_ else -26.0, 0, 0)])
		ink.append([Vector3(0.026, 0.0008, 0.003), Vector3(x, FACE + 0.0003, z + 0.030)])
		if i % 2 == 0:
			lit[1 if i % 4 == 0 else 0].append([Vector3(0.008, 0.004, 0.008), Vector3(x, FACE + 0.001, z - 0.032)])
	# a strip that reads out what he listens to, and the buttons that belong to it
	black.append([Vector3(0.52, 0.010, 0.078), Vector3(0.33, FACE + 0.003, -0.068)])
	for e in [["CH 04", 0.525, Color("ffb45a")], ["MIXOO-1", 0.36, Color("ffb45a")], ["DOORS OPEN", 0.16, Color("7fe0b4")]]:
		sign_(e[0], Vector3(e[1], FACE + 0.0088, -0.068), 180.0, e[2], 0.030, p).rotation_degrees.x = -90.0
	for i in 9:
		var x := 0.098 + i * 0.058
		(lit[1] if i in [2, 3, 7] else pale).append([Vector3(0.036, 0.008, 0.020), Vector3(x, FACE + 0.004, -0.140)])
		ink.append([Vector3(0.022, 0.0008, 0.0025), Vector3(x, FACE + 0.0003, -0.160)])
	# lines round each lot of them
	for e in [[-0.70, 0.62, -0.090, 0.112], [0.33, 0.57, -0.100, 0.148], [0.855, 0.40, -0.100, 0.148]]:
		for s in [-1.0, 1.0]:
			ink.append([Vector3(float(e[1]), 0.0008, 0.0022), Vector3(float(e[0]), FACE + 0.0002, float(e[2]) + s * float(e[3]) * 0.5)])
			ink.append([Vector3(0.0022, 0.0008, float(e[3])), Vector3(float(e[0]) + s * float(e[1]) * 0.5, FACE + 0.0002, float(e[2]))])
	lump(well, worn(Color(0.012, 0.013, 0.015), 0.5, 0.4, 0.7, 0.0, 0.0), p, false)
	_caps(caps, worn(Color(0.050, 0.054, 0.062), 0.5, 0.4, 0.5, 0.0, 0.0), p)
	_caps(white, worn(Color("7d858c"), 0.5, 0.4, 0.5, 0.0, 0.0), p)
	lump(black, worn(Color(0.022, 0.024, 0.028), 0.5, 0.4, 0.45, 0.0, 0.0), p, false)
	lump(pale, worn(Color("7d858c"), 0.5, 0.4, 0.5, 0.0, 0.0), p, false)
	lump(ink, worn(Color("a9b1b8"), 0.5, 0.3, 0.7, 0.0, 0.0), p, false)
	lump(metal, worn(Color("8d959c"), 0.5, 0.4, 0.35, 0.6, 0.0), p, false)
	for i in 3:
		var lamps := RangeKit.Heap.new([])
		for e in lit[i]:
			LampKit.strip(lamps, Transform3D.IDENTITY, e[0], e[1], [Color("4fc4a0"), Color("ffae3c"), Color("ff3a22")][i], 1.1, {"out": Vector3.UP, "throw": 0.0})
		lamps.done(p)
	# dials: two by the keys, three to tune with by his left hand
	for e in [[0.44, 0.06, 1.0, 30.0], [0.57, 0.06, 1.0, 100.0], [0.735, -0.092, 0.82, -40.0], [0.855, -0.092, 0.82, 65.0], [0.975, -0.092, 0.82, 10.0]]:
		var knob := Vector3(e[0], 0.014, e[1])
		var k := float(e[2])
		lathe([[0.046 * k, 0.0], [0.046 * k, 0.006], [0.034 * k, 0.008], [0.031 * k, 0.026], [0.026 * k, 0.030], [0.0, 0.030]], worn(Color("59626b"), 0.5, 0.5, 0.4, 0.5, 0.0), knob, 0, 360, 24, p)
		box(Vector3(0.004, 0.002, 0.024 * k), knob + Vector3(0.008, 0.031, 0.012), worn(Color("d3dde6"), 0.5, 0.2, 0.6, 0.0, 0.0), p, Vector3(0, float(e[3]), 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Keycaps as one mesh: narrower at the top, their top a little lower in front,
## the way a cap on a real board is.
func _caps(list: Array, mat: Material, up: Node3D) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var low := Vector2(0.0235, 0.0170)
	var top := Vector2(0.0180, 0.0125)
	for at: Vector3 in list:
		var a := []
		var b := []
		for e in [[-1.0, -1.0], [1.0, -1.0], [1.0, 1.0], [-1.0, 1.0]]:
			a.append(at + Vector3(e[0] * low.x, 0.0, e[1] * low.y))
			b.append(at + Vector3(e[0] * top.x, 0.0132 + 0.0008 * float(e[1]), e[1] * top.y))
		for i in 4:
			var j := (i + 1) % 4
			for v in [a[i], a[j], b[i], a[j], b[j], b[i]]:
				st.add_vertex(v)
		for v in [b[0], b[1], b[3], b[1], b[2], b[3]]:
			st.add_vertex(v)
	st.generate_normals()
	var n := MeshInstance3D.new()
	n.mesh = st.commit()
	n.material_override = mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	up.add_child(n)


## His chair, made to a man who sits in "sitting_idle" with his mark at `at`:
## the lowest of his thighs is 0.41 up and 0.18 ahead of that, his hips are at
## 0.03 behind it and his shoulders at 0.12.
func _chair(at: Vector3, steel: Material, dark: Material) -> void:
	var n := Node3D.new()
	n.position = at
	add_child(n)
	var pad := worn(Color("6d5140"), 0.7, 0.5, 0.7, 0.0, 0.1)
	lathe([[0.25, 0.0], [0.25, 0.022], [0.22, 0.035], [0.06, 0.055], [0.055, 0.16], [0.036, 0.165], [0.036, 0.30]], steel, Vector3(0, 0, 0.13), 0, 360, 28, n)
	_pad(Vector3(0.44, 0.045, 0.40), 0.02, Vector3(0, 0.312, 0.14), dark, n)
	# the seat: higher at the back and under his knees than between
	_pad(Vector3(0.45, 0.115, 0.19), 0.045, Vector3(0, 0.392, 0.01), pad, n, Vector3(13, 0, 0))
	_pad(Vector3(0.45, 0.10, 0.17), 0.045, Vector3(0, 0.364, 0.165), pad, n)
	_pad(Vector3(0.45, 0.105, 0.13), 0.05, Vector3(0, 0.374, 0.295), pad, n, Vector3(-6, 0, 0))
	for s in [-1.0, 1.0]:
		_pad(Vector3(0.075, 0.12, 0.42), 0.036, Vector3(s * 0.252, 0.395, 0.135), pad, n)
	# the back: four pads on a shell, one arm up to it from under the seat
	for e in [[0.515, -0.073, 4.0], [0.655, -0.100, -11.0], [0.795, -0.138, -14.0], [0.93, -0.155, -2.0]]:
		_pad(Vector3(0.42, 0.146, 0.085), 0.036, Vector3(0, e[0], e[1]), pad, n, Vector3(float(e[2]), 0, 0))
	_pad(Vector3(0.46, 0.60, 0.05), 0.024, Vector3(0, 0.725, -0.166), dark, n, Vector3(-12, 0, 0))
	_pad(Vector3(0.10, 0.05, 0.26), 0.02, Vector3(0, 0.315, -0.11), steel, n)
	_pad(Vector3(0.10, 0.36, 0.04), 0.018, Vector3(0, 0.47, -0.195), steel, n, Vector3(-4, 0, 0))


## A stuffed pad: a box with round edges.
func _pad(size: Vector3, r: float, at: Vector3, mat: Material, up: Node3D, rot := Vector3.ZERO) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = _pad_mesh(size, r)
	n.material_override = mat
	n.position = at
	n.rotation_degrees = rot
	up.add_child(n)
	return n


static func _pad_mesh(size: Vector3, r: float) -> ArrayMesh:
	const ROUND := 24
	const TALL := 12
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half := size * 0.5 - Vector3.ONE * r
	for i in TALL + 1:
		var a := PI * i / TALL
		for j in ROUND:
			var b := TAU * (j + 0.5) / ROUND
			var d := Vector3(sin(a) * cos(b), cos(a), sin(a) * sin(b))
			var out := 0.0 if i == 0 or i == TALL else 1.0        # (the middle of its top and its bottom)
			st.set_normal(d)
			st.add_vertex(d * r + Vector3(signf(d.x) * out, 1.0 if i < TALL / 2 else -1.0, signf(d.z) * out) * half)
	for i in TALL:
		for j in ROUND:
			var p := i * ROUND + j
			var q := i * ROUND + (j + 1) % ROUND
			for k in [p, p + ROUND, q, q, p + ROUND, q + ROUND]:
				st.add_index(k)
	return st.commit()


## Many pads of one stuff as one mesh: [size, how round, where, how it is turned].
func _pads(list: Array, mat: Material, up: Node3D) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p in list:
		st.append_from(_pad_mesh(p[0], p[1]), 0, Transform3D(Basis.from_euler((p[3] as Vector3) * (PI / 180.0)), p[2]))
	var n := MeshInstance3D.new()
	n.mesh = st.commit()
	n.material_override = mat
	up.add_child(n)
	return n


## Belts of webbing, flat and soft: each lies along its points, [where, which
## way is out], and all of them are one mesh.
func _belts(list: Array, wide: float, mat: Material, up: Node3D) -> void:
	const THICK := 0.005
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for pts: Array in list:
		var c := Curve3D.new()
		c.bake_interval = 0.02
		for i in pts.size():
			var d: Vector3 = ((pts[mini(i + 1, pts.size() - 1)][0] as Vector3) - (pts[maxi(i - 1, 0)][0] as Vector3)) * 0.17
			c.add_point(pts[i][0], -d, d)
		var long := c.get_baked_length()
		var n := maxi(4, int(long / 0.025))
		var rows := []
		for i in n + 1:
			var at := c.sample_baked(long * i / n)
			var on := (c.sample_baked(minf(long, long * i / n + 0.012)) - c.sample_baked(maxf(0.0, long * i / n - 0.012))).normalized()
			var u := float(i) / n * (pts.size() - 1)
			var k := mini(int(u), pts.size() - 2)
			var out: Vector3 = ((pts[k][1] as Vector3).normalized()).lerp((pts[k + 1][1] as Vector3).normalized(), u - k)
			var side := on.cross(out).normalized()
			out = side.cross(on).normalized()
			rows.append([at + side * wide * 0.5, at - side * wide * 0.5, out * THICK, side])
		for i in n:
			var a: Array = rows[i]
			var b: Array = rows[i + 1]
			for q in [[a[0] + a[2], a[1] + a[2], b[0] + b[2], b[1] + b[2], a[2].normalized()], [a[0], a[0] + a[2], b[0], b[0] + b[2], a[3]], [a[1] + a[2], a[1], b[1] + b[2], b[1], -a[3]]]:
				for v in [0, 1, 2, 1, 3, 2]:
					st.set_normal(q[4])
					st.add_vertex(q[v])
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	up.add_child(m)


## Whoever sits at the switch has his right hand on it, all the time.
func _holds_it() -> void:
	if stage == null:
		return
	var seat: Transform3D = marks["switch"]
	for m: LiveMan in stage.men.values():
		if m.man == null or not is_instance_valid(m.rig) or m.free:
			continue
		if m.pose == "sitting_idle" and m.rig.position.distance_to(seat.origin) < 0.05:
			var me := m.rig.transform.affine_inverse()
			m._arms.on("r", "lever", [me * (SIGNALS + LEVER + Vector3(0, 0.026, -0.01)), Vector3(0.30, -0.20, 0.93), Vector3(0.05, -1.0, -0.18), 0.7], 0.4)
		elif m._arms.holds("r") == "lever":
			m._arms.free_up(["r"])


# ---------------------------------------------------------------- the pods

func _pod_bay() -> void:
	var z0 := DOOR_Z + 0.35
	var z1 := z0 + 9.0 * U
	var mid_x := (POD_X + 0.1 - BACK) / 2.0
	var across := -BACK - POD_X - 0.1
	wall(Vector3(-BACK, 0, z0), Vector3(-BACK, 0, z1), "psvlpsD", "bay", 1)
	room(Vector3(POD_X + 0.1, 0, z0), Vector3(-BACK, 0, z1), ["plp", "lvl", "", ""], "bay", 1)
	roof(Vector3(mid_x, 0, z1), Vector3(mid_x, 0, z0), "-o--o-o--", "bay_o", 1, across)
	deck(Vector3(mid_x, 0, z1), Vector3(mid_x, 0, z0), "Dsplvsp", "", "-o--o-o--", 1, across)
	for j in 3:
		lamp_pair(Vector3(-M + 0.1, 3.25, float(PODS[j]) + 0.3), 2.6, 1.7, j, Color("ff4a26"), 5.6, j == 2)
	# the pods' own wall: the hatches run behind it
	var steel := worn(Color("3a3d47"), 1.8, 0.5, 0.5, 0.35, 0.2)
	var dark := worn(Color("22252c"), 1.4, 0.6, 0.55, 0.35, 0.2)
	var from := z1
	var top := TALL + 0.02
	for j in 4:
		var to: float = PODS[j] + 0.71 if j < 3 else z0
		box(Vector3(0.1, top, from - to), Vector3(POD_X + 0.05, top / 2.0, (from + to) / 2.0), steel)
		if j < 3:
			from = PODS[j] - 0.71
			box(Vector3(0.1, top - 2.17, 1.42), Vector3(POD_X + 0.05, (top + 2.17) / 2.0, PODS[j]), steel)
	var mid := (z0 + z1) / 2.0
	var long := z1 - z0
	box(Vector3(0.05, 0.16, long), Vector3(POD_X + 0.115, 0.1, mid), dark)
	for e in [2.62, 2.98]:
		cable([Vector3(POD_X + 0.13, float(e), mid - long / 2.0), Vector3(POD_X + 0.13, float(e), mid + long / 2.0)], 0.028, dark)
	for j in 3:
		_pod(j, j == 2)
	sign_("ESCAPE PODS", Vector3(-BACK - 0.05, 2.9, -28.5), -90.0, Color("ffb46a"), 0.2)
	# what's written over the way in
	box(Vector3(0.07, 0.44, 1.72), Vector3(-HALF + 0.02, 3.13, BAY), dark)
	for e in [2.935, 3.325]:
		box(Vector3(0.006, 0.03, 1.62), Vector3(-HALF + 0.057, float(e), BAY), hazard(0.1))
	sign_("ESCAPE PODS", Vector3(-HALF + 0.061, 3.13, BAY), 90.0, Color("ffb46a"), 0.17)


## The frame round a way into a pod, its stripes, what it's called and its two
## lamps (green: there's one behind it). It looks along its own +z.
func _hatch_frame(n: Node3D, called: String, here: bool) -> Array:
	var steel := worn(Color("858e97"), 1.4, 0.5, 0.45, 0.45, 0.25)
	var dark := worn(Color("23282e"), 1.4, 0.7, 0.55, 0.35, 0.2)
	for s in [-1.0, 1.0]:
		box(Vector3(0.17, 2.3, 0.62), Vector3(s * 0.775, 1.15, -0.17), steel, n)
		box(Vector3(0.05, 2.1, 0.05), Vector3(s * 0.71, 1.12, 0.12), dark, n)
		box(Vector3(0.07, 1.7, 0.006), Vector3(s * 0.8, 1.25, 0.142), hazard(0.13), n)
	box(Vector3(1.72, 0.32, 0.62), Vector3(0, 2.31, -0.17), steel, n)
	box(Vector3(1.38, 0.05, 0.9), Vector3(0, 0.03, -0.3), dark, n)
	sign_(called, Vector3(0, 2.32, 0.146), 0.0, Color("d8ecff"), 0.13, n)
	var lamp := own_paint(Vector3(0.3, 1.0, 0.45) if here else Vector3(1.0, 0.16, 0.08), 1.4)
	for s in [-1.0, 1.0]:
		own_lamp(Vector3(0.16, 0.05, 0.03), Vector3(s * 0.52, 2.32, 0.15), Vector3.BACK, lamp, n)
	return lamp


## The hatch in it: it runs sideways, behind the wall, with a small round port in it.
func _hatch_leaf(n: Node3D) -> Node3D:
	var steel := worn(Color("858e97"), 1.4, 0.5, 0.45, 0.45, 0.25)
	var dark := worn(Color("23282e"), 1.4, 0.7, 0.55, 0.35, 0.2)
	var hatch := Node3D.new()
	n.add_child(hatch)
	box(Vector3(1.42, 0.98, 0.1), Vector3(0, 0.49, -0.12), steel, hatch)
	box(Vector3(1.42, 0.62, 0.1), Vector3(0, 1.94, -0.12), steel, hatch)
	for s in [-1.0, 1.0]:
		box(Vector3(0.46, 0.66, 0.1), Vector3(s * 0.48, 1.31, -0.12), steel, hatch)
	var ring := lathe([[0.43, -0.03], [0.43, 0.035], [0.27, 0.055], [0.25, 0.04], [0.25, -0.03]], dark, Vector3(0, 1.31, -0.07), 0, 360, 28, hatch)
	ring.rotation_degrees.x = 90.0
	for y in [0.72, 1.85]:
		box(Vector3(1.1, 0.055, 0.03), Vector3(0, y, -0.06), hazard(0.13), hatch)
	# bolts round the port, plates pressed into the leaf, a bar to pull it by
	var bits := []
	for i in 10:
		var a := TAU * (i + 0.5) / 10.0
		bits.append([Vector3(0.026, 0.026, 0.016), Vector3(cos(a) * 0.35, 1.31 + sin(a) * 0.35, -0.018), Vector3(0, 0, rad_to_deg(a))])
	lump(bits, worn(Color("5f6871"), 0.6, 0.6, 0.4, 0.5, 0.0), hatch, false)
	lump([[Vector3(1.16, 0.40, 0.02), Vector3(0, 0.38, -0.062)], [Vector3(0.94, 0.2, 0.02), Vector3(0, 2.02, -0.062)]], steel, hatch)
	for y in [1.16, 1.46]:
		box(Vector3(0.03, 0.03, 0.07), Vector3(-0.56, y, -0.04), dark, hatch)
	rod(Vector3(-0.56, 1.11, -0.005), Vector3(-0.56, 1.51, -0.005), 0.014, steel, hatch)
	var pane := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.26
	disc.bottom_radius = 0.26
	disc.height = 0.012
	pane.mesh = disc
	pane.rotation_degrees.x = 90.0
	pane.position = Vector3(0, 1.31, -0.12)
	pane.material_override = _glass()
	hatch.add_child(pane)
	return hatch


## Nothing behind its port but the dark.
func _night_behind(n: Node3D) -> void:
	box(Vector3(1.6, 2.5, 0.05), Vector3(0, 1.15, -0.5), Models.mat(Color("020306"), 0.0, 1.0), n).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## A pod behind its hatch: a round little room with seats along both sides, a
## port at the far end, and a frame round the way in. Two have gone already.
func _pod(j: int, here: bool) -> void:
	var z := float(PODS[j])
	var n := Node3D.new()
	n.position = Vector3(POD_X + 0.1, 0, z)
	n.rotation_degrees.y = 90.0          # (its own +z looks into the bay)
	add_child(n)
	var steel := worn(Color("858e97"), 1.4, 0.5, 0.45, 0.45, 0.25)
	var dark := worn(Color("23282e"), 1.4, 0.7, 0.55, 0.35, 0.2)
	var lamp := _hatch_frame(n, "POD %d" % (j + 1), here)
	var hatch := _hatch_leaf(n)
	hatch.position.x = 1.44 if here else 0.0
	hatch.visible = not here
	if not here:
		_night_behind(n)
		return
	# inside
	var hull := Node3D.new()
	hull.position = Vector3(0, 0, -0.42)
	n.add_child(hull)
	var pad := worn(Color(0.150, 0.072, 0.045), 0.7, 0.6, 0.5, 0.0, 0.1)
	var strap := worn(Color(0.045, 0.047, 0.052), 0.6, 0.5, 0.8, 0.0, 0.0)
	var shell := worn(Color("545c66"), 1.6, 0.6, 0.6, 0.25, 0.4)
	# (turned inside out: it's only ever seen from in here. Its round bottom is
	# left out, a flat deck lies there from bench to bench)
	lathe([[0.3, 3.05], [0.95, 2.95], [1.135, 2.46]], shell, Vector3(0, 1.18, 0), 0, 360, 32, hull).rotation_degrees.x = -90.0
	lathe([[1.12, 2.58], [1.12, 0.0]], shell, Vector3(0, 1.18, 0), -147, 147, 28, hull).rotation_degrees.x = -90.0
	box(Vector3(1.7, 0.08, 2.9), Vector3(0, 0.04, -1.45), dark, hull)
	# her frames, round and along: she's a hull of thin plate, and shows it
	var rib := worn(Color("7a838c"), 1.2, 0.6, 0.5, 0.35, 0.0)
	for i in 4:
		lathe([[1.13, 0.08], [1.06, 0.075], [1.05, 0.065], [1.05, 0.015], [1.06, 0.005], [1.13, 0.0]], rib, Vector3(0, 1.18, -0.26 - i * 0.72), -147, 147, 36, hull).rotation_degrees.x = -90.0
	var along := []
	for a in [-80.0, -66.0, -52.0, -40.0, -14.0, 0.0, 14.0, 40.0, 52.0, 66.0, 80.0]:
		var r := deg_to_rad(a)
		along.append([Vector3(0.028, 0.03, 2.5), Vector3(sin(r) * 1.107, 1.18 + cos(r) * 1.107, -1.3), Vector3(0, 0, -a)])
	lump(along, rib, hull, false)
	# something to hold on to overhead
	rod(Vector3(0, 2.115, -0.25), Vector3(0, 2.115, -2.45), 0.016, steel, hull)
	for e in [-0.35, -1.07, -1.79, -2.38]:
		rod(Vector3(0, 2.115, e), Vector3(0, 2.28, e), 0.010, steel, hull)
	# (a flat ring round its mouth: no looking past the round of it)
	lathe([[1.11, -0.02], [1.5, -0.02], [1.5, 0.02], [1.11, 0.02]], dark, Vector3(0, 1.18, 0), -147, 147, 28, hull).rotation_degrees.x = -90.0
	for s in [-1.0, 1.0]:
		# (from the hatch's frame to the round of it)
		box(Vector3(0.36, 2.4, 0.05), Vector3(s * 1.02, 1.2, -0.03), dark, hull)
		box(Vector3(0.54, 0.4, 0.05), Vector3(s * 0.93, 0.2, -0.03), dark, hull)
		box(Vector3(0.5, 0.32, 2.3), Vector3(s * 0.75, 0.20, -1.35), steel, hull)
	# the good seats: Crowe picked this one for them. Stuffed leather, two halves
	# to a seat with a seam between, a roll down each side; they lie the way a
	# man's thighs and back do who sits at SIT. Belts lie on the empty ones.
	var pads := []
	var edges := []
	var belts := []
	var buckles := []
	for s in [-1.0, 1.0]:
		for i in 3:
			var z0 := -0.65 - i * 0.72
			for k in [-0.137, 0.137]:
				pads.append([Vector3(0.20, 0.13, 0.272), 0.05, Vector3(s * 0.585, 0.448, z0 + k), Vector3(0, 0, -s * 5.0)])
				pads.append([Vector3(0.275, 0.13, 0.272), 0.05, Vector3(s * 0.795, 0.460, z0 + k), Vector3(0, 0, s * 16.0)])
				pads.append([Vector3(0.10, 0.25, 0.272), 0.04, Vector3(s * 0.940, 0.690, z0 + k), Vector3(0, 0, -s * 11.0)])
				pads.append([Vector3(0.10, 0.215, 0.272), 0.04, Vector3(s * 0.980, 0.915, z0 + k), Vector3(0, 0, -s * 7.0)])
				pads.append([Vector3(0.10, 0.20, 0.272), 0.04, Vector3(s * 1.000, 1.118, z0 + k), Vector3(0, 0, -s * 2.0)])
			for k in [-0.296, 0.296]:
				edges.append([Vector3(0.40, 0.125, 0.055), 0.026, Vector3(s * 0.70, 0.462, z0 + k), Vector3(0, 0, s * 7.0)])
				edges.append([Vector3(0.115, 0.70, 0.055), 0.026, Vector3(s * 0.965, 0.880, z0 + k), Vector3(0, 0, -s * 7.0)])
			if s < 0.0 and i == 1:
				continue        # (Crowe's)
			var in_ := Vector3(-s, 0.12, 0)
			var up_ := Vector3(-s * 0.25, 1, 0)
			for k in [-1.0, 1.0]:
				belts.append([[Vector3(s * 1.03, 1.222, z0 + k * 0.10), Vector3(0, 1, 0)], [Vector3(s * 0.975, 1.224, z0 + k * 0.10), up_], [Vector3(s * 0.944, 1.17, z0 + k * 0.10), in_], [Vector3(s * 0.942, 1.05, z0 + k * 0.11), in_],
						[Vector3(s * 0.922, 0.90, z0 + k * 0.115), in_], [Vector3(s * 0.886, 0.72, z0 + k * 0.10), in_], [Vector3(s * 0.862, 0.605, z0 + k * 0.075), Vector3(-s, 0.7, 0)], [Vector3(s * 0.805, 0.537, z0 + k * 0.035), up_], [Vector3(s * 0.745, 0.520, z0 + k * 0.012), up_]])
				belts.append([[Vector3(s * 0.90, 0.56, z0 + k * 0.265), up_], [Vector3(s * 0.83, 0.552, z0 + k * 0.19), up_], [Vector3(s * 0.775, 0.533, z0 + k * 0.10), up_], [Vector3(s * 0.735, 0.519, z0 + k * 0.02), up_]])
			buckles.append([Vector3(0.066, 0.016, 0.058), Vector3(s * 0.742, 0.528, z0), Vector3(0, 12, s * 14.0)])
	_pads(pads, pad, hull)
	_pads(edges, worn(Color(0.085, 0.042, 0.028), 0.7, 0.6, 0.5, 0.0, 0.1), hull)
	_belts(belts, 0.042, strap, hull)
	lump(buckles, worn(Color("8a939b"), 0.5, 0.5, 0.4, 0.5, 0.0), hull, false)
	for s in [-1.0, 1.0]:
		shiny(Vector3(0.05, 0.03, 2.2), Vector3(s * 0.5, 2.14, -1.35), Vector3.DOWN, Color("fff0d8"), 1.3, hull, {"each": 0.74})
	var port := lathe([[0.0, 0.0], [0.34, 0.0]], CineKit.shader_mat(PANE, {"glow": Vector3(0.05, 0.08, 0.16), "power": 1.0}), Vector3(0, 1.18, -3.0), 0, 360, 24, hull)
	port.rotation_degrees.x = -90.0
	lathe([[0.43, 0.0], [0.42, 0.05], [0.36, 0.06], [0.33, 0.0]], dark, Vector3(0, 1.18, -3.04), 0, 360, 28, hull).rotation_degrees.x = 90.0
	var l := ShipKit.lamp(hull, Vector3(0, 1.85, -1.3), Color("ffd9a8"), 1.5, 3.2, false)
	# (one low down as well: their knees shaded everything under them)
	ShipKit.lamp(hull, Vector3(0, 0.9, -2.3), Color("ffd9a8"), 0.5, 2.2, false)
	_hatch = [hatch, lamp, l, hull]


# ---------------------------------------------------------------- Bulkhead 7

## Both leaves of a gate in one, with a slot of glass let into it in a collar of
## its own (its face looks -z, at whoever got through).
func _bulkhead() -> void:
	gate(Vector3(0, 0, DOOR_Z), 0.0, "seven", false, 2)
	_slab = Node3D.new()
	_slab.name = "Bulkhead7"
	_slab.position = Vector3(0, DROP, DOOR_Z)
	_slab.rotation_degrees.y = 180.0
	add_child(_slab)
	for e in ["Gate_Leaf_L", "Gate_Leaf_R"]:
		loose(e, _slab, Vector3(0, -0.085, 0), 2)
	var y := SLOT
	var sw := 0.60
	var sh := 0.25
	var cw := 1.10           # the collar
	var ch := 0.62
	cut(_slab, Transform3D(Basis.IDENTITY, Vector3(0, DROP + y, DOOR_Z)), Vector3(cw, ch, 0.8))
	var steel := worn(Color("3a3d47"), 1.9, 0.6, 0.5, 0.35, 0.0)
	var pale := worn(Color("4b505c"), 1.7, 0.55, 0.55, 0.3, 0.0)
	var dark := worn(Color("1c2127"), 2.4, 0.6, 0.45, 0.4, 0.0)
	var stripe := hazard(0.1)
	# (the slot is lined with a black seal: bare plate there caught the fire's light and was all you saw)
	var seal := StandardMaterial3D.new()
	seal.albedo_color = Color("17191c")
	seal.roughness = 1.0
	seal.metallic_specular = 0.08
	for s in [-1.0, 1.0]:
		box(Vector3((cw - sw) / 2.0, ch, 0.2), Vector3(s * (cw + sw) / 4.0, y, 0), steel, _slab)
		box(Vector3(sw, (ch - sh) / 2.0, 0.2), Vector3(0, y + s * (ch + sh) / 4.0, 0), steel, _slab)
		box(Vector3(sw, 0.014, 0.215), Vector3(0, y + s * (sh / 2.0 - 0.006), 0), seal, _slab)
		box(Vector3(0.014, sh, 0.215), Vector3(s * (sw / 2.0 - 0.006), y, 0), seal, _slab)
		# the collar itself, out past both faces
		box(Vector3(0.07, ch + 0.14, 0.37), Vector3(s * (cw / 2.0 + 0.035), y, 0), pale, _slab)
		box(Vector3(cw, 0.07, 0.37), Vector3(0, y + s * (ch / 2.0 + 0.035), 0), pale, _slab)
	for back in [1.0, -1.0]:
		var face := Node3D.new()
		face.rotation_degrees.y = 0.0 if back > 0.0 else 180.0
		_slab.add_child(face)
		for s in [-1.0, 1.0]:
			box(Vector3(0.055, sh + 0.11, 0.05), Vector3(s * (sw / 2.0 + 0.0275), y, 0.115), seal, face)
			box(Vector3(sw + 0.11, 0.055, 0.05), Vector3(0, y + s * (sh / 2.0 + 0.0275), 0.115), seal, face)
			rod(Vector3(s * 0.455, y - 0.20, 0.155), Vector3(s * 0.455, y + 0.20, 0.155), 0.013, pale, face)
			for yy in [-0.18, 0.18]:
				rod(Vector3(s * 0.455, y + yy, 0.09), Vector3(s * 0.455, y + yy, 0.155), 0.011, dark, face)
			box(Vector3(cw + 0.14, 0.07, 0.006), Vector3(0, y + s * (ch / 2.0 + 0.12), 0.155), stripe, face)
			for i in 7:
				lathe([[0.0, 0.012], [0.012, 0.01], [0.015, 0.0]], dark, Vector3(-0.48 + i * 0.16, y + s * (ch / 2.0 + 0.035), 0.185), 0, 360, 8, face).rotation_degrees.x = 90
		box(Vector3(0.74, 0.15, 0.02), Vector3(0, y + 0.56, 0.155), dark, face)
		sign_("BULKHEAD 7", Vector3(-0.06, y + 0.56, 0.167), 0.0, Color("ffc48f"), 0.07, face)
		shiny(Vector3(0.035, 0.035, 0.01), Vector3(0.315, y + 0.56, 0.165), Vector3.BACK, Color("ff3418"), 3.0, face, {"throw": 0.10})
	var g := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(sw, sh)
	g.mesh = q
	g.position = Vector3(0, y, 0.04)
	g.material_override = CineKit.shader_mat("
shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, cull_disabled;
uniform sampler2D t : source_color, repeat_enable, filter_linear_mipmap;
void fragment() {
	vec2 e = min(UV, 1.0 - UV) * vec2(3.0, 1.0);
	float r = exp(-min(e.x, e.y) * 16.0);
	float s = texture(t, UV * vec2(1.6, 0.5)).r;
	float sweep = smoothstep(0.05, 0.0, abs(UV.x + UV.y * 0.3 - 0.33)) + 0.6 * smoothstep(0.03, 0.0, abs(UV.x + UV.y * 0.3 - 0.43));
	ALBEDO = vec3(0.55, 0.62, 0.7) * (0.12 * r + 0.05 * s + 0.055 * sweep);
}", {"t": load(GRIME)})
	_slab.add_child(g)
	# painted on the deck, so that nobody stands under it
	for e in [-0.46, 0.46]:
		box(Vector3(3.9, 0.006, 0.17), Vector3(0, 0.002, DOOR_Z + e), hazard(0.17)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sign_("BULKHEAD 7", Vector3(0, 3.245, DOOR_Z + 0.352), 0.0, Color("ffb46a"), 0.14)
	# a hot light on their side: it's burning back there
	var l := ShipKit.lamp(self, Vector3(0.55, 2.55, DOOR_Z + 1.9), Color("ff8a4a"), 0.0, 3.4, false)
	lamps.append({"light": l, "cold": 0.0, "red": 2.2, "col": Color("ff8a4a"), "group": 2})


## The way on to the hangar, on your side of it.
func _beyond() -> void:
	corridor(Vector3(0, 0, DOOR_Z - 0.34), Vector3(0, 0, LAST + 0.34), "psvplcsp", "plsvpcsl", "-o----o-", "five", [1])
	gate(Vector3(0, 0, LAST), 0.0, "last", true, 1)
	for j in [-7, -8]:
		lamp_pair(Vector3(0, 3.25, j * M), 3.0, 2.3 if j == -7 else 1.5, 1, Color("ff2614") if j == -7 else Color("ff7a4a"))
	_beacon(Vector3(2.70, 2.78, -36.4), 1.0)
	smoke(Vector3(0, 2.9, -7.4 * M), 2.0, Color(0.42, 0.36, 0.35, 0.14), 5, Vector3(0.05, 0.02, 0.1), Vector3(1.4, 0.3, 2.2), 9.0)
	sign_("HANGAR", Vector3(0, 3.245, LAST + 0.352), 0.0, Color("cfe6ff"), 0.15)


# ---------------------------------------------------------------- the floor plan

func _plan() -> void:
	# a wall from corner to corner
	var bar := func(x0: float, x1: float, z0: float, z1: float, at := Vector3.ZERO) -> void:
		solid(at + Vector3((x0 + x1) / 2.0, 1.0, (z0 + z1) / 2.0), Vector3(absf(x1 - x0), 2.0, absf(z1 - z0)))
	var near := HALF - 0.08        # (room for a man's elbows)
	var thick := BACK + 0.08
	for s: float in [-1.0, 1.0]:
		bar.call(s * near, s * thick, AFT + 0.3, BUNKS + 0.90)
		bar.call(s * near, s * thick, BUNKS - 0.90, CROSS + 3.0)
		# the gates: their corners are cut, low down as well
		for z: float in [CROSS + 3.08, CROSS - 3.08, DOOR_Z]:
			bar.call(s * 2.0, s * thick, z - 0.38, z + 0.38)
		# nobody walks into either arm of the junction
		bar.call(s * (HALF - 0.1), s * thick, CROSS - 3.0, CROSS + 3.0)
		bar.call(s * near, s * thick, DOOR_Z, LAST)
		# the bunk rooms, and the beds in them
		bar.call(s * 8.3, s * 9.0, -12.3, -6.9)
		bar.call(s * HALF, s * 9.0, -7.17, -6.7)
		bar.call(s * HALF, s * 9.0, -12.4, -11.97)
		for e: float in [-1.0, 1.0]:
			solid(Vector3(s * 6.2, 1.0, -9.75 + e * 1.72), Vector3(4.2, 2.0, 1.1))
	bar.call(near, thick, CROSS - 3.0, DOOR_Z)
	bar.call(-near, -thick, CROSS - 3.0, BAY + 0.90)
	bar.call(-near, -thick, BAY - 0.90, DOOR_Z)
	bar.call(-3.5, 3.5, AFT - 0.05, AFT + 0.6)
	bar.call(-3.5, 3.5, LAST + 0.28, LAST - 0.4)
	# the round columns, and the pipes by the gates
	for e in columns:
		var out: Vector3 = e[1]
		solid((e[0] as Vector3) + out * 0.2 + Vector3(0, 1.0, 0), Vector3(0.95, 2.0, 0.5), rad_to_deg(atan2(out.x, out.z)))
	for e in [[1.0, -11.2], [-1.0, -11.2]]:
		solid(Vector3(float(e[0]) * 2.6, 1.0, float(e[1])), Vector3(0.34, 2.0, 0.3))
	# the pod bay
	bar.call(POD_X - 0.3, -thick, DOOR_Z + 9.0 * U + 0.28, DOOR_Z + 9.0 * U + 0.9)
	bar.call(POD_X - 0.3, -thick, DOOR_Z + 0.42, DOOR_Z - 0.2)
	var from := -5.0 * M + 4.0 * K
	for j in 4:
		var to := float(PODS[j]) + 0.72 if j < 3 else -5.0 * M - 12.5 * K
		solid(Vector3(POD_X - 0.1, 1.0, (from + to) / 2.0), Vector3(0.6, 2.0, from - to))
		if j < 3:
			from = float(PODS[j]) - 0.72
			if j < 2:
				solid(Vector3(POD_X - 0.1, 1.0, float(PODS[j])), Vector3(0.6, 2.0, 1.5))
	for s in [-1.0, 1.0]:
		solid(Vector3(POD_X - 1.75, 1.0, float(PODS[2]) + s * 0.95), Vector3(2.9, 2.0, 0.85))
	solid(Vector3(POD_X - 3.4, 1.0, float(PODS[2])), Vector3(0.5, 2.0, 2.0))
	# deck nine: its two walls, and round the corner
	bar.call(near, thick, AFT, -3.0 * M, NINE)
	bar.call(-near, -thick, AFT, -2.0 * M + 3.0, NINE)
	bar.call(-2.0, -thick, -2.0 * M + 2.7, -2.0 * M + 3.46, NINE)
	bar.call(2.0, thick, -2.0 * M + 2.7, -2.0 * M + 3.46, NINE)
	for e: float in [-1.0, 1.0]:
		bar.call(-HALF, -11.0, -2.0 * M + e * near, -2.0 * M + e * (near + 0.7), NINE)
		bar.call(-2.7, -3.46, -2.0 * M + e * 2.0, -2.0 * M + e * 3.0, NINE)
	bar.call(-HALF, HALF, -2.0 * M - near, -2.0 * M - near - 0.7, NINE)


func _floor(p: Vector2) -> float:
	if p.x < POD_X + 0.4 and p.x > POD_X - 4.0:
		# (the pods' floors, and the sills of their hatches)
		if p.x < POD_X - 0.35:
			return 0.08
		if PODS.any(func(z: float) -> bool: return absf(p.y - z) < 0.71):
			return 0.055 if p.x < POD_X + 0.25 else 0.0
	return 0.0


func _cameras() -> void:
	var span := func(z0: float, z1: float, x0 := -2.75, x1 := 2.75) -> AABB:
		return AABB(Vector3(x0, -1, z1), Vector3(x1 - x0, 6, z0 - z1))
	camera("start", Vector3(2.25, 2.85, -1.3 * M), "lead", 52.0, span.call(3.2, -0.95 * M))
	camera("hatches", Vector3(-2.2, 2.85, -2.86 * M), "lead", 50.0, [span.call(-0.95 * M, -2.4 * M), AABB(Vector3(-11, -1, -2.6 * M), Vector3(8.3, 6, 1.2 * M)), AABB(Vector3(2.7, -1, -2.6 * M), Vector3(8.3, 6, 1.2 * M))])
	camera("cross", Vector3(2.2, 2.85, -4.0 * M), "lead", 54.0, [span.call(-2.4 * M, -3.5 * M), AABB(Vector3(-13, -1, -3.5 * M), Vector3(26, 6, M))])
	camera("bag", Vector3(-1.4, 1.72, -15.9), Vector3(0.1, 1.36, -13.2), 40.0)
	camera("hall", Vector3(2.25, 2.85, -5.0 * M), "lead", 52.0, span.call(-3.5 * M, -4.4 * M))
	camera("tee", Vector3(2.25, 2.9, -4.2 * M), "lead", 54.0, span.call(-4.4 * M, DOOR_Z))
	camera("beyond", Vector3(2.1, 2.7, -7.35 * M), Vector3(-0.1, 1.35, DOOR_Z), 52.0, span.call(DOOR_Z, -7.3 * M))
	camera("on", Vector3(-2.2, 2.9, -7.0 * M), "lead", 54.0, span.call(-7.3 * M, -8.6 * M))
	camera("slot", Vector3(0.34, 1.76, DOOR_Z - 1.10), Vector3(-0.02, SLOT - 0.02, DOOR_Z), 46.0)
	camera("slot_near", Vector3(0.05, 1.77, DOOR_Z - 0.60), Vector3(-0.01, SLOT - 0.06, DOOR_Z + 0.3), 40.0)
	camera("theirs", Vector3(-1.5, 2.2, DOOR_Z + 4.6), Vector3(0.1, 1.3, DOOR_Z + 0.4), 46.0)
	camera("behind", Vector3(2.1, 2.85, -5.65 * M), Vector3(-0.2, 1.2, DOOR_Z + 0.6), 54.0)
	camera("pods", Vector3(-M - 0.3, 2.95, -5.0 * M - 10.6 * K), Vector3(-M + 0.25, 1.0, -5.0 * M - 1.5 * K), 60.0, AABB(Vector3(-M - 6, -1, -5.0 * M - 12.4 * K), Vector3(8.0, 6, 16.6 * K)))
	camera("pod", Vector3(-M + 1.3, 1.9, float(PODS[2]) + 1.9), Vector3(POD_X - 0.4, 1.25, float(PODS[2])), 52.0)
	# only for the camera
	camera("nine", NINE + Vector3(1.5, 2.35, 1.75), NINE + Vector3(-0.35, 1.35, -3.2), 52.0)
	camera("cushions", Vector3(POD_X - 3.05, 1.72, float(PODS[2]) + 0.12), Vector3(POD_X - 0.6, 1.0, float(PODS[2])), 68.0)
	camera("signals", SIGNALS + Vector3(1.5, 1.75, 1.05), SIGNALS + Vector3(-0.1, 1.15, -0.2), 58.0)
	# where they stand and run
	mark("walk_in", Vector3(-0.35, 0, 0.32 * M), 180.0)
	mark("walk_in2", Vector3(0.5, 0, 0.26 * M), 180.0)
	mark("nine", NINE + Vector3(0.15, 0, -1.55), -20.0)
	mark("nine2", NINE + Vector3(-0.75, 0, -3.3), 180.0)
	mark("nine3", NINE + Vector3(1.05, 0, -3.0), 175.0)
	mark("nine4", NINE + Vector3(-1.2, 0, -0.75), 20.0)
	mark("nine_ahead", NINE + Vector3(-0.66, 0, -6.6), -165.0)      # to the corner
	mark("nine_by", NINE + Vector3(0.70, 0, -5.4), -170.0)
	mark("nine_on", NINE + Vector3(-6.7, 0, -2.0 * M - 0.35), -90.0)
	mark("nine_on2", NINE + Vector3(-5.9, 0, -2.0 * M + 0.7), -90.0)
	mark("nine_on3", NINE + Vector3(-5.2, 0, -2.0 * M - 0.6), -90.0)
	mark("nine_on4", NINE + Vector3(-4.7, 0, -2.0 * M + 0.35), -90.0)
	mark("cushion", Vector3(POD_X - 1.69, 0.08, float(PODS[2]) + SIT), 180.0)
	mark("cushion2", Vector3(POD_X - 0.95, 0.08, float(PODS[2]) - 0.1), -90.0)
	mark("switch", SIGNALS + Vector3(0, 0, 0.2), 0.0)
	mark("start", Vector3(-0.25, 0, -0.35 * M), 200.0)
	mark("start2", Vector3(0.55, 0, -0.62 * M), -18.0)
	mark("run1", Vector3(0.1, 0, -1.6 * M), 180.0)
	mark("run2", Vector3(-0.1, 0, -2.6 * M), 180.0)
	mark("cross", Vector3(0.2, 0, -3.15 * M), 180.0)
	mark("cross_b", Vector3(1.0, 0, -3.42 * M), 185.0)
	mark("cross2", Vector3(1.35, 0, -2.85 * M), -110.0)
	mark("cross3", Vector3(-0.85, 0, -2.8 * M), 120.0)
	mark("run4", Vector3(0.1, 0, -4.1 * M), 180.0)
	mark("tee", Vector3(0.05, 0, -5.1 * M), 180.0)
	mark("tee2", Vector3(0.9, 0, -4.9 * M), 200.0)
	mark("under", Vector3(0.62, 0, DOOR_Z + 1.45), 20.0)
	# (a step back and to the side: Cider and Rook have places of their own up front, whoever finds his taken is sent
	# to stand somewhere else, and from here you still see the slot past Cider's helmet)
	mark("through", Vector3(0.36, 0, DOOR_Z - 2.53), -8.0)
	mark("through2", Vector3(-1.45, 0, DOOR_Z - 2.05), 25.0)
	mark("through3", Vector3(0.95, 0, DOOR_Z - 2.2), -20.0)
	mark("on", Vector3(0, 0, -7.6 * M), 180.0)
	mark("hangar", Vector3(0, 0, -7.95 * M), 180.0)
	# (not up against it: from the glass you see a man's neck and his shoulders too)
	mark("slot", Vector3(0.02, 0, DOOR_Z + 1.06), 180.0)
	mark("slot_bag", Vector3(-0.13, 0, DOOR_Z + 1.12), 180.0)
	mark("slot2", Vector3(-0.62, 0, DOOR_Z + 1.95), 160.0)
	mark("slot3", Vector3(0.62, 0, DOOR_Z + 2.2), 200.0)
	mark("bunk_l", Vector3(-10.4 * K, 0, -9.82), 90.0)
	mark("bunk_r", Vector3(10.4 * K, 0, -9.80), -90.0)
	mark("bay", Vector3(-M + 0.3, 0, -5.0 * M - 0.2), 200.0)
	mark("pod", Vector3(POD_X + 1.15, 0, float(PODS[2])), -90.0)
	mark("pod_side", Vector3(POD_X + 1.0, 0, float(PODS[2]) + 1.45), 150.0)
	# (the first one in goes to the far end)
	mark("pod_in", Vector3(POD_X - 0.62, 0.08, float(PODS[2]) - 0.28), 90.0)      # (his back in the hatch's window)
	mark("pod_in2", Vector3(POD_X - 2.65, 0.08, float(PODS[2]) + 0.12), 90.0)
	mark("pod_in3", Vector3(POD_X - 2.05, 0.08, float(PODS[2]) - 0.14), 80.0)
	mark("pod_in4", Vector3(POD_X - 1.44, 0.08, float(PODS[2]) + 0.14), 100.0)


# ---------------------------------------------------------------- what happens

func cue(what: String, args := []) -> bool:
	var a := String(args[0]) if args.size() > 0 else ""
	match what:
		"alarm":
			turns = 0.0 if a == "off" else 1.0
		"fall":
			_down = 0.0
			Sfx.play_at("hit_metal", _beams[0][0], 5.0)
			_quake(0.6)
			for i in 2:
				var p := smoke(Vector3(-3.2 - i, 0.4, CROSS), 1.8, Color(0.42, 0.36, 0.32, 0.5), 12, Vector3(0.8, 0.35, 0), Vector3(0.5, 0.3, 1.8), 2.6)
				p.preprocess = 0.0
				p.one_shot = true
				p.explosiveness = 0.9
				p.finished.connect(p.queue_free)
		"blast":
			turns = 1.0
			want_day = 0.0
			want_red = 1.0
			day = 0.0
			_dark = 0.9
			_quake(1.0)
		"quake":
			_quake(float(a) if a.is_valid_float() else 0.5)
		"red":
			want_day = 0.0 if a != "off" else 1.0
			want_red = 1.0 if a != "off" else 0.0
		"hatches":
			_open = true
			for p in _leaves:
				Sfx.play_at("door_open", p[0], 0.0)
		"door":
			_held = 0.0
		"pod":
			if a == "shut":
				_pod_t = 0.0
			elif a == "away":
				_away = 0.0
		_:
			return false
	return true


func _quake(k: float) -> void:
	jolt_wires(0.5, k)
	# dust off the ceiling
	for i in int(2 + 4 * k):
		var p := smoke(Vector3(rng.randf_range(-1.8, 1.8), 3.3, -rng.randf_range(0.2, 6.2) * M), 0.7, Color(0.5, 0.45, 0.4, 0.3), 7, Vector3(0, -0.9, 0), Vector3(0.5, 0.05, 0.4), 1.8)
		p.preprocess = 0.0
		p.one_shot = true
		p.explosiveness = 0.8
		p.finished.connect(p.queue_free)


func _flick(group: int) -> float:
	if red < 0.5:
		return 1.0
	# (the old lamps don't like it: now one row dips, now another)
	var x := t * 1.7 + group * 13.7
	var dip := smoothstep(0.86, 0.98, sin(x) * sin(x * 0.37 + 2.0)) * (0.5 + 0.5 * sin(t * 31.0 + group))
	return 1.0 - 0.75 * dip


func tick(delta: float) -> void:
	super(delta)
	if _dark > 0.0:
		_dark -= delta
	else:
		day = move_toward(day, want_day, delta / 0.6)
		red = move_toward(red, want_red, delta / 0.9)
	light_up(day, red)
	for b in _beacons:
		# (a slow pulse, well under one a second)
		var k := turns * (0.35 + 0.65 * red) * pow(0.5 + 0.5 * sin(t * 3.4 + float(b.phase)), 2.0)
		(b.light as Light3D).light_energy = 9.0 * k
		(b.light as Light3D).visible = k > 0.01
		(b.glass as ShaderMaterial).set_shader_parameter("power", 0.15 + 1.5 * k)
	for p in _leaves:
		p[1] = move_toward(float(p[1]), 1.0 if _open else 0.0, delta / 0.55)
		(p[0] as Node3D).position.y = -0.03 + 2.88 * smoothstep(0.0, 1.0, float(p[1]))
	if _down >= 0.0 and _down < 6.0:
		_down += delta
		_arm_down()
	_fall_on(delta)
	_holds_it()
	if _pod_t >= 0.0:
		var was := _pod_t
		_pod_t += delta
		(_hatch[0] as Node3D).visible = true
		(_hatch[0] as Node3D).position.x = 1.44 * (1.0 - clampf(_pod_t / 0.7, 0.0, 1.0) ** 2.0)
		if was == 0.0:
			Sfx.play_at("field_door", _hatch[0], 0.0)
		if was < 0.7 and _pod_t >= 0.7:
			paint_glow(_hatch[1], Vector3(1.0, 0.16, 0.08))
			done.emit("pod")
	if _away >= 0.0:
		_away += delta
		(_hatch[3] as Node3D).position.z = -0.42 - 14.0 * _away * _away
		(_hatch[2] as Light3D).light_energy = 2.2 * maxf(0.0, 1.0 - _away)


## Is somebody under the door, or still on his way through it? The door waits for
## him, or he'd go right through it.
func _in_the_way() -> bool:
	var stage := get_parent().get_parent() as LiveStage
	if stage == null:
		return false
	for m: LiveMan in stage.men.values():
		if not m.rig.visible or absf(m.pos().x) > 2.5 or (m == stage.me and (stage.view != "room" or m.led > 0.0)):
			continue
		var z := m.pos().y - DOOR_Z
		if absf(z) < 0.72 or (z > 0.0 and z < 6.0 and m.to.get("at") != null and (m.to.at as Vector3).z < DOOR_Z):
			return true
	return false


var _held := -1.0         # seconds she has waited for them

## Four tons of door: it lets go, falls, lands and sits down.
func _fall_on(delta: float) -> void:
	if _held >= 0.0 and _fall < 0.0:
		_held += delta
		if _held < 5.0 and _in_the_way():
			return
		_held = -1.0
		_fall = 0.0
	if _fall < 0.0:
		return
	var was := _fall
	_fall += delta
	if was == 0.0:
		Sfx.play_at("field_door", _slab, 4.0)
	var y := DROP - 0.5 * 62.0 * _fall * _fall if _fall < 0.7 else 0.0
	var lands := sqrt(2.0 * DROP / 62.0)
	if _fall >= lands:
		var after := _fall - lands
		y = 0.045 * exp(-after * 9.0) * absf(sin(after * 26.0))
		if was < lands:
			# (you may have run back on your own legs: the story goes on on the far side)
			var stage := get_parent().get_parent() as LiveStage
			if stage != null and stage.me != null and stage.you_at().y > DOOR_Z - 0.5:
				stage.put("you", "through")
			solid(Vector3(0, 1.0, DOOR_Z), Vector3(5.6, 2.0, 0.42))
			Sfx.play_at("hit_metal", _slab, 6.0)
			var p := smoke(Vector3(0, 0.15, DOOR_Z - 0.4), 0.9, Color(0.5, 0.45, 0.42, 0.45), 22, Vector3(0, 0.15, -0.7), Vector3(2.0, 0.08, 0.05), 1.6)
			p.preprocess = 0.0
			p.one_shot = true
			p.explosiveness = 0.95
			p.finished.connect(p.queue_free)
			done.emit("door")
	_slab.position.y = maxf(0.0, y)
