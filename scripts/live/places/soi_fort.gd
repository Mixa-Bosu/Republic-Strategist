extends SoiLand
## The Separatist relay fort on Mygeeto, at night in the snow (Soi's story,
## Team A). From the south to the north: the wall with its gate and, further
## west, a drain under it; a yard full of tanks; then either straight through
## the hall where droids hang charging, or round it by the alley; and the yard
## of the tower whose top is above the clouds, with their command hub beside it.
##
## [place soi_fort]
## The droids on watch, the search lamps and the rules are SoiSneak's: it reads
## `rounds`, `lamps_at`, `tanks`, `racks`, `drain` ... from here.

const HALF := Vector2(18.0, 0.0)            # its walls, from x = -18 to 18 ...
const SOUTH := 28.0                         # ... and from here
const NORTH := -44.0                        # to there
const MID := 2.0                            # where the yard ends and the hall begins
const BACK := -18.0                         # and where the hall ends
const HIGH := 5.0
const DRY := "coruscant"                    # whose paint has no snow on it
const HALL := 11.0                          # half its width
const HALL_HIGH := 5.4
const DRAIN := Vector2(-12.0, SOUTH)
const DRAIN_WIDE := 1.5
const DRAIN_HIGH := 1.34
const GATE := 11.0                          # x of the gate
const GATE_WIDE := 5.0
const DOOR_S := 0.0                         # the hall's doors
const DOOR_N := -6.0
const DOOR_WIDE := 2.3
const DOOR_HIGH := 2.9
const LANE := [12.3, 16.7]                  # the way into the alley
const TOWER := Vector2(8.0, -35.0)
const LADDER := Vector3(8.0, 0.0, -32.05)   # where he stands to climb it (he looks north)

var grate: Node3D
var tanks: Array = []                       ## [{node, at: Vector3 (its hatch), out, done}]
var racks: Array = []                       ## [Vector3]: middles of the rows where they sleep
var hall_lamps: Array = []
var hall_red := 0.0                         ## 0 to 1: they are waking up
var _eyes: Array = []
var _hall_was := -1.0
var _tower_lamps: Array = []


func build(_args: Array) -> void:
	noise.set_meta("pads", [{"c": Vector2(0, -8), "half": Vector2(19.5, 37.5), "level": 0.0, "ease": 7.0}, {"c": Vector2(0, 34), "half": Vector2(16, 7), "level": 0.0, "ease": 8.0}])
	flat = Vector2(26.0, 52.0)
	road = PackedVector2Array([Vector2(16, 45), Vector2(11, 36), Vector2(11, 14), Vector2(14.4, 4), Vector2(14.4, -18), Vector2(6, -25), Vector2(8, -31)])
	# (heavy cloud, low enough to swallow the tower)
	sky(WORLD, "night_snow", {"sky": "snowcloud", "tint": "6c8cd0", "gain": 0.34, "sat": 0.7, "curve": 1.3, "haze": "38465f", "haze_high": 0.4, "haze_most": 0.95,
		"sun_e": 0.9, "pitch": -34.0, "yaw": 142.0, "ambient": 0.62, "fog": [16.0, 105.0, 0.92]}, 44.0)
	env.fog_height = 15.0
	env.fog_height_density = -0.075
	rim = 0.35
	rim_col = Color("a8c4ff")
	sound = "wind_snow"
	sound_db = -9.0
	snowfield()
	scarred(ground_mat)
	var r := RandomNumberGenerator.new()
	r.seed = 12
	country(r, Vector2(24, 44), _outside)
	_outer()
	_approach()
	_yard()
	_hall()
	_alley()
	_tower_yard()
	_marks()
	snowing("night_snow", 0.8)
	settled()


func _outside(p: Vector3, r := 0.0) -> bool:
	return not (absf(p.x) < 21.0 + r and p.z < 47.0 + r and p.z > -46.0 - r)


func lie(x: float, z: float) -> float:
	var h := land(x, z)
	if absf(x) < HALL and z < MID and z > BACK:
		h = 0.05
	return h


## So low that a man has to go on his heels.
func low_at(p: Vector3) -> bool:
	return absf(p.x - DRAIN.x) < DRAIN_WIDE and absf(p.z - DRAIN.y) < 1.9


## Under a roof there?
func inside(p: Vector3) -> bool:
	return absf(p.x) < HALL and p.z < MID and p.z > BACK


# ================================================================ the wall round it

func _outer() -> void:
	var k := CompoundKit.Kit.new()
	rampart_high(k, Vector2(-HALF.x, SOUTH), Vector2(DRAIN.x - 1.9, SOUTH), HIGH)
	rampart_high(k, Vector2(DRAIN.x + 1.9, SOUTH), Vector2(GATE - GATE_WIDE * 0.5, SOUTH), HIGH)
	rampart_high(k, Vector2(GATE + GATE_WIDE * 0.5, SOUTH), Vector2(HALF.x, SOUTH), HIGH)
	rampart_high(k, Vector2(-HALF.x, NORTH), Vector2(-HALF.x, SOUTH), HIGH)
	rampart_high(k, Vector2(HALF.x, NORTH), Vector2(HALF.x, SOUTH), HIGH)
	rampart_high(k, Vector2(-HALF.x, NORTH), Vector2(HALF.x, NORTH), HIGH)
	k.commit(self)
	k = CompoundKit.Kit.new()
	_drain(k)
	_gate(k)
	k.commit(self)
	for e in [[-18.0, -14.6, 0.7], [-9.6, 8.0, 0.6], [14.0, 18.0, 0.6]]:
		drift(Vector2(e[0], SOUTH + 0.65), Vector2(e[1], SOUTH + 0.65), Vector2(0, 1), e[2], 1.7)
		drift(Vector2(e[0], SOUTH - 0.65), Vector2(e[1], SOUTH - 0.65), Vector2(0, -1), e[2] * 0.7, 1.1)
	drift(Vector2(-17.3, 27.0), Vector2(-17.3, 3.0), Vector2(1, 0), 0.7, 1.3)
	drift(Vector2(17.3, 27.0), Vector2(17.3, -20.0), Vector2(-1, 0), 0.5, 0.9)
	drift(Vector2(-17.3, -43.0), Vector2(17.3, -43.0), Vector2(0, 1), 0.7, 1.3)
	# (nobody walks off into the hills)
	walls = [[Vector2(-1, 0), 17.4], [Vector2(1, 0), 17.4], [Vector2(0, -1), 43.4], [Vector2(0, 1), 44.0]]


## A drain under the wall, big enough for a man on his heels, and its grate.
func _drain(k: CompoundKit.Kit) -> void:
	var wall := steel("wall")
	var trim := steel("trim")
	var c := Vector3(DRAIN.x, 0, DRAIN.y)
	var deep := 2.5
	k.level(0.0, HIGH)
	for s in [-1.0, 1.0]:
		k.box(wall, c + Vector3(s * (DRAIN_WIDE * 0.5 + 0.6), HIGH * 0.5 - 0.15, 0), Vector3(1.2, HIGH - 0.3, deep))
		k.box(trim, c + Vector3(s * (DRAIN_WIDE * 0.5 + 0.08), DRAIN_HIGH * 0.5, 0), Vector3(0.16, DRAIN_HIGH, deep + 0.1), 0.2)
		solids.add(c + Vector3(s * (DRAIN_WIDE * 0.5 + 0.6), HIGH * 0.5, 0), Vector3(1.2, HIGH, deep), 0.0, "wall")
	k.box(wall, c + Vector3(0, (HIGH + DRAIN_HIGH) * 0.5 - 0.15, 0), Vector3(DRAIN_WIDE + 0.1, HIGH - DRAIN_HIGH - 0.3, deep - 0.06))
	k.box(trim, c + Vector3(0, DRAIN_HIGH + 0.08, 0), Vector3(DRAIN_WIDE + 0.32, 0.2, deep + 0.12), 0.3)
	k.box(trim, c + Vector3(0, HIGH - 0.2, 0), Vector3(DRAIN_WIDE + 2.7, 0.3, deep + 0.2), 0.8)
	k.box(trim, c + Vector3(0, 0.0, 0), Vector3(DRAIN_WIDE, 0.06, deep), 0.9)
	solids.add(c + Vector3(0, (HIGH + DRAIN_HIGH) * 0.5, 0), Vector3(DRAIN_WIDE, HIGH - DRAIN_HIGH, deep), 0.0, "wall", false)
	# The grate on its south side: bars in a frame.
	grate = Node3D.new()
	grate.position = c + Vector3(0, 0, deep * 0.5 + 0.06)
	add_child(grate)
	var bars := worn(Color("5c6066"), 1.0, 0.9, 0.55, 0.5, 0.0)
	for i in 7:
		rod(Vector3(-0.66 + i * 0.22, 0.03, 0), Vector3(-0.66 + i * 0.22, DRAIN_HIGH - 0.03, 0), 0.022, bars, grate)
	for y in [0.06, 0.66, DRAIN_HIGH - 0.06]:
		box(Vector3(DRAIN_WIDE, 0.07, 0.05), Vector3(0, y, 0), bars, grate)
	solids.add(grate.position + Vector3(0, 0.67, 0), Vector3(DRAIN_WIDE, DRAIN_HIGH, 0.12), 0.0, "grate", true, false)
	# A little warm water still runs out of it.
	box(Vector3(1.1, 0.012, 3.4), Vector3(DRAIN.x + 0.05, 0.035, SOUTH + 1.6), Models.mat(Color(0.10, 0.13, 0.17), 0.2, 0.12))
	smoke(Vector3(DRAIN.x, 0.3, SOUTH + 1.5), 1.0, Color(0.7, 0.78, 0.9, 0.12), 8, Vector3(-0.25, 0.35, 0.1), Vector3(0.5, 0.1, 0.5), 4.0)


func _gate(k: CompoundKit.Kit) -> void:
	var trim := steel("trim")
	var dark := Models.mat(Color("22252a"), 0.3, 0.7)
	var lamp := CompoundKit._lamp(Color("ff4a2e"), 1.2)
	var c := Vector3(GATE, 0, SOUTH)
	k.level(0.0, HIGH + 1.0)
	for s in [-1.0, 1.0]:
		k.post(c + Vector3(s * (GATE_WIDE * 0.5 + 0.3), 0, 0), [[0.7, 0.95, 0.0, trim, 0.6, 0.0], [0.7, 0.95, 0.5, trim, 1.0, 0.0], [0.55, 0.8, 0.7, steel("wall"), 0.0, 0.0], [0.5, 0.72, HIGH + 0.2, trim, 0.6, 0.0], [0.58, 0.8, HIGH + 0.3, trim, 1.0, 0.0], [0.58, 0.8, HIGH + 0.9, trim, 0.0, 0.0]], 0.12)
		k.box(lamp, c + Vector3(s * (GATE_WIDE * 0.5 + 0.3), 2.6, 0.82), Vector3(0.12, 1.3, 0.06))
	k.box(trim, c + Vector3(0, HIGH + 0.45, 0), Vector3(GATE_WIDE + 0.4, 0.8, 1.3), 0.15)
	# Two leaves, ribbed, hazard stripes at the foot.
	for s in [-1.0, 1.0]:
		var at := c + Vector3(s * GATE_WIDE * 0.25, HIGH * 0.5, 0)
		k.box(trim, at, Vector3(GATE_WIDE * 0.5 - 0.04, HIGH, 0.34), 0.0)
		for i in 5:
			k.box(trim, at + Vector3(0, -HIGH * 0.5 + 0.7 + i * 0.95, 0), Vector3(GATE_WIDE * 0.5 - 0.24, 0.14, 0.5), 0.5)
		k.box(dark, at + Vector3(-s * (GATE_WIDE * 0.25 - 0.03), 0, 0), Vector3(0.05, HIGH, 0.4))
	box(Vector3(GATE_WIDE - 0.1, 0.42, 0.52), c + Vector3(0, 0.24, 0), hazard(0.32, Color("a87a24")))
	solids.add(c + Vector3(0, HIGH * 0.5, 0), Vector3(GATE_WIDE + 1.6, HIGH, 0.9), 0.0, "gate")


# ================================================================ outside

func _approach() -> void:
	var ice := Color("d8e6f6")
	for e in [["snow_tall", -13.4, 40.6, 20.0, 1.1], ["snow_block", -9.0, 40.2, 70.0, 0.95], ["snow_low", -6.4, 40.9, 10.0, 1.15], ["snow_low", -11.4, 39.4, 60.0, 0.8], ["tall_ice", 0.4, 38.8, 40.0, 0.9],
			["snow_block", -4.2, 34.2, 10.0, 0.8], ["snow_low", -15.6, 33.2, 0.0, 1.3], ["low_ice", 2.6, 33.4, 30.0, 1.1], ["snow_tall", 6.6, 42.0, 0.0, 1.2]]:
		thing(e[0], e[1], e[2], e[3], e[4], 0.8, ice)
	for e in [[-20.0, 37.0, 5.0], [20.5, 40.0, 6.5], [-17.5, 45.5, 4.0], [3.0, 47.0, 5.5]]:
		var n := MapLand.crystal(WORLD, e[2], rng)
		n.position = on(e[0], e[1], -0.4)
		add_child(n)
	# The road up to the gate, and what stands along it.
	thing("half_road_barrier", 7.2, 31.6, 12.0, 0.95, 1.0, Color("c4ccd8"))
	thing("half_road_barrier", 15.2, 31.2, -8.0, 0.95, 1.0, Color("c4ccd8"))
	lamp_post(6.6, 29.9, 0.0, Color("ffc890"), 5.0)
	lamp_post(15.6, 29.9, 0.0, Color("ffc890"), 5.0)
	thing("beacon/Beacon", 17.0, 35.0, 0.0, 0.9, 0.5, ice)


# ================================================================ the tank yard

func _yard() -> void:
	var cold := Color("c2ccd8")
	for e in [[-11.0, 18.4], [-4.0, 18.4], [3.0, 18.4], [-11.0, 8.6], [3.0, 8.6]]:
		var n := EnvProps.scene_part("field/aat.glb", "aat")
		if n == null:
			continue
		n.position = on(e[0], e[1], 0.05)
		n.rotation_degrees.y = rng.randf_range(-3.0, 3.0)
		add_child(n)
		EnvProps.tint(n, Color("b4bccc"))
		snowed(n, 0.55)
		solids.add(n.position + Vector3(0, 0.72, 0), Vector3(5.0, 1.5, 6.3), n.rotation_degrees.y, "tank")
		solids.add(n.position + Vector3(0, 1.7, -0.6), Vector3(2.4, 1.1, 2.6), n.rotation_degrees.y, "tank", false)
		for q in 3:
			scars.stamp(Vector3(e[0], 0, e[1] + 4.0 + q * 2.6), 3.4, "treads", 1, false)
		tanks.append({"node": n, "at": n.to_global(Vector3(-1.05, 1.0, -3.0)), "done": false})
	for i in 6:
		scars.stamp(Vector3(-15.0 + i * 3.0, 0, 24.4), 3.6, "treads", 0, false)
		scars.stamp(Vector3(11.0, 0, 25.0 - i * 3.0), 3.6, "treads", 1, false)
	scars._tex.update(scars._img)
	snowed(thing("full_container", -15.3, 23.4, 90.0, 0.95, 1.0, Color("9aa8bc")), 0.8)
	thing("half_cargo_crate", -9.4, 24.2, 0.0, 0.9, 1.0, cold)
	thing("full_crate_stack", -4.0, 9.8, 0.0, 0.95, 1.0, cold)
	thing("half_ammo_crates", -4.2, 6.8, 90.0, 0.95, 1.0, cold)
	thing("half_supply_cases", -7.4, 13.5, 20.0, 0.9, 1.0, cold)
	thing("half_drums", 7.4, 13.0, 80.0, 0.95, 1.0, cold)
	thing("full_fuel_tank", 7.6, 23.4, 90.0, 0.95, 1.0, cold)
	thing("half_pipes", -0.4, 24.8, 0.0, 0.95, 1.0, cold)
	thing("full_generator", -15.8, 5.2, 90.0, 0.95, 1.0, cold)
	thing("workshop/ToolCart", -14.2, 12.6, 40.0, 1.0, 1.0, cold)
	thing("full_container_short", 8.6, 4.6, 0.0, 0.95, 1.0, Color("a89c8c"))
	var crane := thing("gantry_crane", 11.0, 13.4, 0.0, 0.92, 0.0, Color("c4b890"))
	if crane != null:
		for s in [-1.0, 1.0]:
			solids.add(on(11.0 + s * 5.3, 13.4, 2.0), Vector3(0.7, 4.0, 3.0), 0.0, "crane")
	var tower := thing("watchtower", 15.2, 24.6, 180.0, 0.92, 0.0, cold)
	if tower != null:
		for s in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			solids.add(on(15.2 + s.x * 1.6, 24.6 + s.y * 1.6, 2.0), Vector3(0.4, 4.0, 0.4), 0.0, "leg")
	lamp_post(-7.6, 22.9, 180.0, Color("ffd09c"), 4.4)
	lamp_post(-0.6, 13.6, 90.0, Color("ffd09c"), 4.4)
	lamp_post(8.4, 9.4, 270.0, Color("ffd09c"), 4.4)
	lamp_at(Vector3(DOOR_S, 3.6, MID + 0.9), Color("ffa27a"), 1.9, 6.5, 3.2)
	lamp_at(Vector3(14.4, 4.0, MID + 1.0), Color("ffd09c"), 2.6, 7.0, 3.6)


# ================================================================ the hall

func _hall() -> void:
	var k := CompoundKit.Kit.new()
	var trim := steel("trim")
	var plate := CompoundKit.mat(DRY, "floor")
	var iron := CompoundKit.mat(DRY, "trim")
	var dark := Models.mat(Color("1c1e22"), 0.3, 0.8)
	var h := HALL_HIGH
	var half := DOOR_WIDE * 0.5
	facade(k, Vector2(-HALL, MID), Vector2(DOOR_S - half, MID), h)
	facade(k, Vector2(DOOR_S + half, MID), Vector2(HALL, MID), h)
	facade(k, Vector2(-HALL, BACK), Vector2(DOOR_N - half, BACK), h)
	facade(k, Vector2(DOOR_N + half, BACK), Vector2(HALL, BACK), h)
	facade(k, Vector2(-HALL, BACK), Vector2(-HALL, MID), h)
	facade(k, Vector2(HALL, BACK), Vector2(HALL, MID), h)
	for e in [[DOOR_S, MID, 1.0], [DOOR_N, BACK, -1.0]]:
		var c := Vector3(e[0], 0, e[1])
		k.box(steel("wall"), c + Vector3(0, (h + DOOR_HIGH) * 0.5, 0), Vector3(DOOR_WIDE, h - DOOR_HIGH, 0.4))
		k.box(trim, c + Vector3(0, DOOR_HIGH + 0.12, 0), Vector3(DOOR_WIDE + 0.6, 0.34, 0.8), 0.35)
		for s in [-1.0, 1.0]:
			k.box(trim, c + Vector3(s * (half + 0.12), DOOR_HIGH * 0.5, 0), Vector3(0.3, DOOR_HIGH, 0.72), 0.25)
		k.box(CompoundKit._lamp(Color("ff4a2e"), 1.2), c + Vector3(0, DOOR_HIGH + 0.14, e[2] * 0.42), Vector3(1.4, 0.07, 0.03))
		solids.add(c + Vector3(0, (h + DOOR_HIGH) * 0.5, 0), Vector3(DOOR_WIDE, h - DOOR_HIGH, 0.5), 0.0, "wall", false)
	# The floor in plates (each small enough for its lamps), the roof and its beams.
	k.commit(self)
	_lining(h)
	var w := HALL * 2.0
	var d := MID - BACK
	for i in 3:
		for j in 3:
			var f := CompoundKit.Kit.new()
			f.level(0.0, 3.0)
			var at := Vector3(-HALL + w * (i + 0.5) / 3.0, 0.02, BACK + d * (j + 0.5) / 3.0)
			f.box(plate, at, Vector3(w / 3.0, 0.08, d / 3.0))
			f.level(0.0, HALL_HIGH)
			f.box(dark, at + Vector3(0, h - 0.12, 0), Vector3(w / 3.0, 0.16, d / 3.0))
			f.commit(self)
	var roof := CompoundKit.Kit.new()
	roof.level(h - 1.0, h + 1.0)
	roof.box(trim, Vector3(0, h + 0.12, (MID + BACK) * 0.5), Vector3(w + 0.9, 0.24, d + 0.9), 0.1)
	for z in [-2.0, -8.0, -14.0]:
		roof.box(iron, Vector3(0, h - 0.42, z), Vector3(w - 0.4, 0.34, 0.3), 0.1)
	for x in [-7.0, 0.0, 7.0]:
		roof.box(iron, Vector3(x, h - 0.7, (MID + BACK) * 0.5), Vector3(0.12, 0.12, d - 0.5), 0.2)
	roof.commit(self)
	solids.add(Vector3(0, h, (MID + BACK) * 0.5), Vector3(w, 0.4, d), 0.0, "roof", false)
	# Rows of them, charging. The way through goes left and right.
	var rows := [[-2.9, [-8.6, -4.6, 4.6, 8.6]], [-7.0, [-6.4, -2.4, 1.6, 5.6]], [-11.1, [-8.6, -4.6, 4.6, 8.6]], [-15.2, [-1.4, 2.6, 6.6]]]
	for i in rows.size():
		for x in rows[i][1]:
			var yaw := 180.0 if i == 1 else 0.0
			_rack(Vector3(x, 0.05, rows[i][0]), yaw)
	for e in [[-7.4, -4.9, 0], [0.0, -4.9, 1], [7.4, -4.9, 0], [-7.4, -9.1, 1], [0.0, -9.1, 0], [7.4, -9.1, 1], [-6.0, -15.6, 0], [4.0, -13.2, 1]]:
		var l := ShipKit.lamp(self, Vector3(e[0], 3.9, e[1]), Color("ff7a50"), 1.7, 7.5, false)
		hall_lamps.append(l)
		var g := box(Vector3(1.5, 0.07, 0.16), Vector3(e[0], 4.62, e[1]), Models.glow(Color("ff8a5c"), 1.0))
		hall_lamps.append(g)
	thing("cabinets/CabinetWide", -9.9, 0.4, 0.0, 1.1, 1.0, Color("9aa4b0"))
	thing("full_generator", 9.0, 0.2, 0.0, 0.85, 1.0, Color("9aa4b0"))


## No snow in here: its walls again, a hand's width further in, in dry paint.
func _lining(h: float) -> void:
	var wall := CompoundKit.mat(DRY, "wall")
	var iron := CompoundKit.mat(DRY, "trim")
	var half := DOOR_WIDE * 0.5 + 0.3
	var x := HALL - 0.34
	for e in [[Vector2(-x, MID - 0.34), Vector2(DOOR_S - half, MID - 0.34)], [Vector2(DOOR_S + half, MID - 0.34), Vector2(x, MID - 0.34)],
			[Vector2(-x, BACK + 0.34), Vector2(DOOR_N - half, BACK + 0.34)], [Vector2(DOOR_N + half, BACK + 0.34), Vector2(x, BACK + 0.34)],
			[Vector2(-x, BACK + 0.34), Vector2(-x, MID - 0.34)], [Vector2(x, BACK + 0.34), Vector2(x, MID - 0.34)]]:
		var a: Vector2 = e[0]
		var b: Vector2 = e[1]
		var parts := ceili(a.distance_to(b) / 7.0)
		for i in parts:
			var k := CompoundKit.Kit.new()
			k.level(0.0, h)
			var p := a.lerp(b, (i + 0.5) / parts)
			var long := a.distance_to(b) / parts
			var way := Vector3(b.x - a.x, 0, b.y - a.y).normalized()
			k.run(Vector3(p.x, 0, p.y), way, long, [[0.09, 0.0, iron, 0.3, 0.0], [0.09, 0.3, iron, 0.4, 0.0], [0.05, 0.34, wall, 0.0, 0.0], [0.05, 1.5, iron, 0.2, 0.0], [0.05, 1.62, wall, 0.0, 0.0], [0.05, h, wall, 0.0, 0.0]])
			k.box(iron, Vector3(p.x, h * 0.5, p.y) + way * long * 0.5, Vector3(0.22, h, 0.22), 0.1)
			k.commit(self)


## Where they hang: the rack, and a droid folded up in every place of it.
func _rack(at: Vector3, yaw: float) -> void:
	var n := FieldProps.model("droid_rack", "DroidRack", Color("aab4c0"))
	if n == null:
		return
	n.position = at
	n.rotation_degrees.y = yaw
	add_child(n)
	solids.add(at + Vector3(0, 1.25, 0), Vector3(3.9, 2.5, 1.1), yaw, "rack")
	var mesh := SoiKit.sleeper(self)
	if mesh != null:
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = mesh
		var places := [-1.2, -0.4, 0.4, 1.2]
		if racks.size() % 4 == 2:
			places.remove_at(1)               # (one of them is out on its round)
		many.instance_count = places.size()
		for i in places.size():
			many.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf_range(-0.05, 0.05)), Vector3(places[i], 0.2, 0.04)))
		var m := MultiMeshInstance3D.new()
		m.multimesh = many
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(m)
	racks.append(n)


# ================================================================ the alley past it

func _alley() -> void:
	var k := CompoundKit.Kit.new()
	rampart_high(k, Vector2(-HALF.x, MID), Vector2(-HALL, MID), HIGH, 0.6)
	rampart_high(k, Vector2(-HALF.x, BACK), Vector2(-HALL, BACK), HIGH, 0.6)
	# (it is only a gap in the wall: no gate, a bar over it)
	facade(k, Vector2(HALL, MID), Vector2(LANE[0], MID), HIGH, 0.5)
	facade(k, Vector2(LANE[1], MID), Vector2(HALF.x, MID), HIGH, 0.5)
	k.box(steel("trim"), Vector3((LANE[0] + LANE[1]) * 0.5, HIGH - 0.3, MID), Vector3(LANE[1] - LANE[0] + 0.4, 0.6, 0.7), 0.9)
	k.commit(self)
	var cold := Color("c2ccd8")
	thing("full_container_short", 16.0, -3.4, 90.0, 0.9, 1.0, Color("8c9cb0"))
	thing("half_wood_crates", 12.4, -5.0, 0.0, 0.9, 1.0, cold)
	thing("half_cargo_crate", 12.6, -7.6, 90.0, 0.8, 1.0, cold)
	thing("full_silo", 16.6, -10.0, 0.0, 1.0, 1.0, cold)
	thing("half_power_cabinets", 12.1, -13.6, 90.0, 0.9, 1.0, cold)
	thing("half_tarp_cargo", 16.0, -15.6, 90.0, 0.9, 1.0, cold)
	thing("pipes/Bank", 17.0, -6.4, 90.0, 0.8, 0.9, cold)
	lamp_at(Vector3(11.6, 3.9, -9.8), Color("ffd09c"), 2.8, 7.5, 4.0)
	box(Vector3(0.2, 0.2, 0.5), Vector3(11.35, 3.95, -9.8), Models.glow(Color("ffd09a"), 1.4))


# ================================================================ the yard of the tower

func _tower_yard() -> void:
	var cold := Color("c2ccd8")
	var k := CompoundKit.Kit.new()
	var trim := steel("trim")
	var dark := Models.mat(Color("22252a"), 0.3, 0.7)
	var glow := CompoundKit._lamp(Color("ffb066"), 1.3)
	# Their command hub.
	var h := 6.6
	facade(k, Vector2(-17.4, -25.0), Vector2(-6.0, -25.0), h, 0.5)
	facade(k, Vector2(-6.0, -42.0), Vector2(-6.0, -25.0), h, 0.5)
	facade(k, Vector2(-17.4, -42.0), Vector2(-6.0, -42.0), h, 0.5)
	k.box(trim, Vector3(-11.7, h + 0.1, -33.5), Vector3(12.0, 0.3, 17.6), 0.8)
	k.box(steel("wall"), Vector3(-12.5, h + 1.2, -36.0), Vector3(6.0, 2.2, 7.0))
	k.box(trim, Vector3(-12.5, h + 2.4, -36.0), Vector3(6.4, 0.24, 7.4), 0.9)
	for i in 5:
		k.box(glow, Vector3(-5.72, 3.9, -27.4 - i * 2.9), Vector3(0.03, 0.55, 1.7))
		k.box(dark, Vector3(-5.72, 3.9, -27.4 - i * 2.9), Vector3(0.05, 0.62, 0.06))
	k.box(trim, Vector3(-5.6, 2.9, -33.6), Vector3(0.9, 0.16, 3.0), 1.0)
	k.box(dark, Vector3(-5.74, 1.3, -33.6), Vector3(0.12, 2.6, 2.0))
	solids.add(Vector3(-11.7, h * 0.5, -33.5), Vector3(11.6, h, 17.2), 0.0, "hub")
	k.commit(self)
	for e in [[-9.0, -29.0, 0.8], [-15.0, -29.0, 1.0]]:
		var a := EnvProps.prop("pylon", "Tower")
		if a != null:
			EnvProps.fit_width(a, float(e[2]))
			a.position = Vector3(e[0], h + 0.2, e[1])
			add_child(a)
	# The tower: a concrete foot, legs up into the cloud, a ladder in a cage.
	_tower()
	thing("full_generator", 0.8, -29.4, 0.0, 0.95, 1.0, cold)
	thing("full_generator", 13.8, -30.8, 90.0, 0.95, 1.0, cold)
	thing("generator", 14.4, -39.4, 40.0, 0.9, 0.9, cold)
	thing("half_cargo_crate", 3.6, -23.4, 8.0, 0.9, 1.0, cold)
	thing("full_crate_stack", 10.6, -22.4, -6.0, 0.9, 1.0, cold)
	thing("half_supply_cases", -2.6, -24.6, 74.0, 0.9, 1.0, cold)
	thing("half_pipes", 1.0, -36.6, 90.0, 0.9, 1.0, cold)
	thing("half_drums", 12.6, -26.0, 10.0, 0.9, 1.0, cold)
	thing("ducts/Cooler", -3.6, -39.6, 0.0, 1.2, 1.0, cold)
	lamp_post(-2.6, -20.4, 0.0, Color("ffd09c"), 4.4)
	lamp_at(Vector3(-5.2, 3.2, -33.6), Color("ffa860"), 2.8, 7.5, 4.2)
	lamp_at(Vector3(TOWER.x - 1.9, 4.4, TOWER.y + 3.4), Color("ff9a72"), 2.0, 8.0, 3.8)
	var c := worn(Color("1a1c20"), 0.8, 0.5, 0.7, 0.1, 0.0)
	for i in 3:
		cable([Vector3(-5.9, 5.6 - i * 0.3, -36.0), Vector3(0.0, 4.4 - i * 0.3, -36.4), Vector3(TOWER.x - 2.3, 4.8 - i * 0.3, TOWER.y)], 0.045, c)


func _tower() -> void:
	var k := CompoundKit.Kit.new()
	var trim := steel("trim")
	var c := Vector3(TOWER.x, 0, TOWER.y)
	k.level(0.0, 3.0)
	k.post(c, [[3.0, 2.9, 0.0, trim, 0.6, 0.0], [3.0, 2.9, 0.5, steel("wall"), 0.2, 0.0], [2.5, 2.4, 1.3, steel("wall"), 0.0, 0.0], [2.4, 2.3, 2.8, trim, 0.6, 0.0], [2.6, 2.5, 2.95, trim, 1.0, 0.0], [2.6, 2.5, 3.3, trim, 0.0, 0.0]], 0.5)
	k.commit(self)
	solids.add(c + Vector3(0, 1.6, 0), Vector3(5.4, 3.3, 5.2), 0.0, "tower")
	var t := EnvProps.prop("pylon", "Tower")
	if t != null:
		t.position = c + Vector3(0, 3.0, 0)
		EnvProps.fit_width(t, 4.2)
		t.scale.y *= 1.5
		add_child(t)
	SoiKit.ladder(self, LADDER + Vector3(0, 0.1, -0.42), 30.0, true, null, 1.35)
	for y in [12.0, 24.0, 36.0]:
		var l := box(Vector3.ONE * 0.22, c + Vector3(2.0, y, 1.9), Models.glow(Color("ff3a24"), 2.0))
		_tower_lamps.append(l)


# ================================================================ where

func _marks() -> void:
	start = "from"
	mark("from", on(-11.2, 41.8), 180.0)
	mark("from2", on(-10.0, 42.9), 180.0)
	mark("grate", on(DRAIN.x, SOUTH + 1.95), 180.0)
	mark("in", on(DRAIN.x, SOUTH - 2.1), 180.0)
	mark("hall", on(DOOR_S, MID - 0.9), 180.0)
	mark("lane", on(14.4, MID - 0.8), 180.0)
	mark("tower_yard", on(3.0, BACK - 1.6), 180.0)
	mark("ladder", LADDER, 180.0)


func tick(delta: float) -> void:
	super(delta)
	if snow != null and is_inside_tree():
		var c := get_viewport().get_camera_3d()
		snow.visible = c == null or not inside(c.global_position)
	if absf(hall_red - _hall_was) > 0.01:
		_hall_was = hall_red
		for l in hall_lamps:
			if l is OmniLight3D:
				l.light_color = Color("ff7a50").lerp(Color("ff1e10"), hall_red)
				l.light_energy = lerpf(1.7, 3.4, hall_red)
	var on_ := fposmod(t, 1.8) < 0.9
	for l in _tower_lamps:
		(l as Node3D).visible = on_
