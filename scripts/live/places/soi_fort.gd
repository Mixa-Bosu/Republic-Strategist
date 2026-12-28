extends SoiLand
## The Separatist relay fort on Mygeeto, at night in the snow (Soi's story,
## Team A). From the south to the north: the wall with its gate and, further
## west, the hole somebody blew in it; a wide yard with tanks parked in it; in
## the middle of the fort the hall where droids hang charging, with open ground
## on both sides of it; and the yard of the tower whose top is above the
## clouds, with their command hub off to the west.
## (Wide on purpose. Casper, Dec 28: "the sneaking bit needs to be easier and
## less clanky, the map needs to be more open". No lane under 4 metres.)
##
## [place soi_fort]
## The droids on watch, the search lamp and the rules are SoiSneak's: it reads
## `tanks`, `racks`, the marks ... from here.

const HALF := Vector2(30.0, 0.0)            # its walls, from x = -30 to 30 ...
const SOUTH := 28.0                         # ... and from here
const NORTH := -44.0                        # to there
const MID := 2.0                            # the hall's south face
const BACK := -18.0                         # and its north one
const HIGH := 5.0
const DRY := "coruscant"                    # whose paint has no snow on it
const HALL := 11.0                          # half its width
const HALL_HIGH := 5.4
const BREACH := Vector2(-10.5, SOUTH)       # the hole in the wall
const BREACH_WIDE := 9.0
const GATE := 11.0                          # x of the gate
const GATE_WIDE := 5.0
const DOOR_S := 0.0                         # the hall's doors
const DOOR_N := -6.0
const DOOR_WIDE := 2.3
const DOOR_HIGH := 2.9
const TOWER := Vector2(8.0, -35.0)
const LADDER := Vector3(8.0, 0.0, -32.05)   # where he stands to climb it (he looks north)
const HUB := Vector2(-22.2, -33.5)          # the middle of their command hub
## Where a charge can go on a tank (its own x, height, z), and which way he
## comes to it: low on its sides, at its nose, and behind its skirt.
const SPOTS := [[Vector3(4.0, 0.31, 0.75), Vector3(-1, 0, 0)], [Vector3(-4.0, 0.31, 0.75), Vector3(1, 0, 0)], [Vector3(0.35, 0.31, 5.0), Vector3(0, 0, -1)],
	[Vector3(1.6, 0.40, -2.0), Vector3(0, 0, 1)], [Vector3(-1.6, 0.40, -2.0), Vector3(0, 0, 1)]]

var tanks: Array = []                       ## [{node, spots: [{at, out, by}], done}]
var racks: Array = []                       ## [Vector3]: middles of the rows where they sleep
var hall_lamps: Array = []
var hall_red := 0.0                         ## 0 to 1: they are waking up
var _hall_was := -1.0
var _tower_lamps: Array = []
var _hull: TriangleMesh                     # a tank's skin, to put things on


func build(_args: Array) -> void:
	noise.set_meta("pads", [{"c": Vector2(0, -8), "half": Vector2(31.5, 37.5), "level": 0.0, "ease": 7.0}, {"c": Vector2(0, 34), "half": Vector2(22, 7), "level": 0.0, "ease": 8.0}])
	flat = Vector2(38.0, 52.0)
	road = PackedVector2Array([Vector2(16, 45), Vector2(11, 36), Vector2(11, 16), Vector2(19.5, 4), Vector2(20.5, -17), Vector2(12, -25), Vector2(8, -31)])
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
	country(r, Vector2(36, 46), _outside)
	_outer()
	_approach()
	_yard()
	_hall()
	_sides()
	_tower_yard()
	_marks()
	scars._tex.update(scars._img)
	snowing("night_snow", 0.8)
	settled()


func _outside(p: Vector3, r := 0.0) -> bool:
	return not (absf(p.x) < 33.0 + r and p.z < 47.0 + r and p.z > -46.0 - r)


func lie(x: float, z: float) -> float:
	var h := land(x, z)
	if absf(x) < HALL and z < MID and z > BACK:
		h = 0.05
	return h


## Under a roof there?
func inside(p: Vector3) -> bool:
	return absf(p.x) < HALL and p.z < MID and p.z > BACK


# ================================================================ the wall round it

func _outer() -> void:
	var l := BREACH.x - BREACH_WIDE * 0.5
	var r := BREACH.x + BREACH_WIDE * 0.5
	var k := CompoundKit.Kit.new()
	rampart_high(k, Vector2(-HALF.x, SOUTH), Vector2(l - 1.6, SOUTH), HIGH)
	rampart_high(k, Vector2(r + 1.6, SOUTH), Vector2(GATE - GATE_WIDE * 0.5, SOUTH), HIGH)
	rampart_high(k, Vector2(GATE + GATE_WIDE * 0.5, SOUTH), Vector2(HALF.x, SOUTH), HIGH)
	rampart_high(k, Vector2(-HALF.x, NORTH), Vector2(-HALF.x, SOUTH), HIGH)
	rampart_high(k, Vector2(HALF.x, NORTH), Vector2(HALF.x, SOUTH), HIGH)
	rampart_high(k, Vector2(-HALF.x, NORTH), Vector2(HALF.x, NORTH), HIGH)
	k.commit(self)
	k = CompoundKit.Kit.new()
	_breach(k)
	_gate(k)
	k.commit(self)
	for e in [[-30.0, l - 1.8, 0.7], [r + 1.8, 8.0, 0.6], [14.0, 30.0, 0.6]]:
		drift(Vector2(e[0], SOUTH + 0.65), Vector2(e[1], SOUTH + 0.65), Vector2(0, 1), e[2], 1.7)
		drift(Vector2(e[0], SOUTH - 0.65), Vector2(e[1], SOUTH - 0.65), Vector2(0, -1), e[2] * 0.7, 1.1)
	drift(Vector2(-29.3, 27.0), Vector2(-29.3, -43.0), Vector2(1, 0), 0.7, 1.5)
	drift(Vector2(29.3, 27.0), Vector2(29.3, -43.0), Vector2(-1, 0), 0.6, 1.3)
	drift(Vector2(-29.3, -43.0), Vector2(29.3, -43.0), Vector2(0, 1), 0.7, 1.3)
	# (nobody walks off into the hills)
	walls = [[Vector2(-1, 0), 29.4], [Vector2(1, 0), 29.4], [Vector2(0, -1), 43.4], [Vector2(0, 1), 44.0]]


## A hole blown through it: what is left of the wall leans at both sides, its
## steel bent out, and the rest of it lies about in the snow.
func _breach(k: CompoundKit.Kit) -> void:
	var wall := steel("wall")
	var trim := steel("trim")
	var bars := worn(Color("4a3a30"), 0.8, 0.8, 0.8, 0.4, 0.0)
	var bits := worn(Color("5c6472"), 0.95, 0.0, 0.7, 0.5, 0.0)
	var r := RandomNumberGenerator.new()
	r.seed = 77
	k.level(0.0, HIGH)
	for s in [-1.0, 1.0]:
		var x: float = BREACH.x + s * BREACH_WIDE * 0.5
		# (broken off in steps, no two of them at one height)
		for e in [[1.35, HIGH - 0.35, 0.72, 0.0], [0.72, 3.3, 0.68, 0.04], [0.28, 2.15, 0.6, -0.05], [-0.12, 1.15, 0.56, 0.08]]:
			k.box(wall, Vector3(x + s * float(e[0]), float(e[1]) * 0.5 - 0.1, SOUTH + r.randf_range(-0.04, 0.04)), Vector3(0.62, float(e[1]), float(e[2])), 0.15, Basis(Vector3.FORWARD, r.randf_range(-0.05, 0.05)))
		k.box(trim, Vector3(x + s * 1.3, 0.2, SOUTH), Vector3(0.9, 0.5, 1.15), 0.3)
		for i in 7:
			var y := 0.9 + i * 0.52
			var a := Vector3(x + s * (0.1 + 0.19 * i), y, SOUTH + r.randf_range(-0.2, 0.2))
			var b := a + Vector3(-s * r.randf_range(0.25, 0.6), r.randf_range(-0.14, 0.2), r.randf_range(-0.12, 0.12))
			rod(a, b, 0.014, bars)
			rod(b, b + Vector3(-s * r.randf_range(0.05, 0.2), -r.randf_range(0.1, 0.35), r.randf_range(-0.15, 0.15)), 0.014, bars)
		solids.add(Vector3(x + s * 0.75, HIGH * 0.5, SOUTH), Vector3(1.9, HIGH, 1.1), 0.0, "wall")
	# Pieces of it, thrown inwards.
	for e in [[-15.3, 25.6, 0.9, 25.0], [-6.0, 25.2, 1.1, 60.0], [-5.6, 29.9, 0.8, 10.0], [-15.6, 30.1, 0.8, 70.0]]:
		snowed(thing("rubble/RubbleHeap", e[0], e[1], e[3], e[2], 1.0, Color("8e98a8")), 0.7)
	for e in [[-12.9, 26.6, 0.8, 0.0], [-8.4, 26.9, 0.7, 130.0], [-11.4, 29.6, 0.7, 60.0]]:
		snowed(thing("rubble/RubbleLow", e[0], e[1], e[3], e[2], 0.0, Color("8e98a8")), 0.7)
	for i in 16:
		var p := Vector3(BREACH.x + r.randf_range(-5.4, 5.4), 0.05, SOUTH + r.randf_range(-3.8, 2.2))
		var d := r.randf_range(0.12, 0.34)
		var m := box(Vector3(d * 1.5, d, d * 1.2), p, bits)
		m.rotation = Vector3(r.randf() * TAU, r.randf() * TAU, r.randf() * 0.6)
	scars.stamp(Vector3(BREACH.x, 0, SOUTH - 0.6), 7.5, "scorch", 1, false)
	scars.stamp(Vector3(BREACH.x - 1.0, 0, SOUTH - 2.4), 5.0, "scorch", 2, false)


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
	for e in [["snow_tall", -15.4, 40.6, 20.0, 1.1], ["snow_block", -9.4, 39.6, 70.0, 0.95], ["snow_low", -6.4, 40.9, 10.0, 1.15], ["tall_ice", 0.4, 39.8, 40.0, 0.9],
			["snow_low", -16.4, 34.4, 0.0, 1.3], ["snow_low", -10.0, 34.6, 80.0, 1.0], ["low_ice", 2.6, 36.4, 30.0, 1.1], ["snow_tall", 6.6, 42.0, 0.0, 1.2], ["snow_block", -21.0, 35.0, 30.0, 1.0]]:
		thing(e[0], e[1], e[2], e[3], e[4], 0.8, ice)
	for e in [[-25.0, 39.0, 5.0], [20.5, 40.0, 6.5], [-17.5, 45.5, 4.0], [3.0, 47.0, 5.5]]:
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
	for e in [[-21.0, 19.6], [-1.0, 19.6], [-23.5, 8.8], [-13.0, 8.8], [-2.5, 8.8]]:
		var n := EnvProps.scene_part("field/aat.glb", "aat")
		if n == null:
			continue
		n.position = on(e[0], e[1], 0.05)
		n.rotation_degrees.y = rng.randf_range(-3.0, 3.0)
		add_child(n)
		_spots(n)
		EnvProps.tint(n, Color("b4bccc"))
		snowed(n, 0.55)
		var yaw := n.rotation_degrees.y
		var b := n.transform.basis
		# (its skirt round the front, knee-high; its hull; the turret over it)
		solids.add(n.position + b * Vector3(0, 0.34, 1.78), Vector3(5.2, 0.7, 3.1), yaw, "tank")
		solids.add(n.position + b * Vector3(0, 1.1, -0.55), Vector3(2.0, 2.2, 5.2), yaw, "tank")
		solids.add(n.position + b * Vector3(0, 2.3, -2.1), Vector3(1.7, 0.8, 2.4), yaw, "tank", false)
		for q in 3:
			scars.stamp(Vector3(e[0], 0, e[1] + 4.0 + q * 2.6), 3.4, "treads", 1, false)
	for i in 7:
		scars.stamp(Vector3(-15.0 + i * 3.0, 0, 24.8), 3.6, "treads", 0, false)
		scars.stamp(Vector3(11.0, 0, 25.0 - i * 3.0), 3.6, "treads", 1, false)
	# Things to go behind, one every few steps, right from the hole on.
	for e in [["half_cargo_crate", -13.6, 21.6, 0.0, 0.9], ["half_supply_cases", -7.6, 21.8, 80.0, 0.9], ["half_ammo_crates", -10.8, 16.8, 0.0, 0.95], ["half_drums", -17.4, 17.0, 20.0, 0.95],
			["half_cargo_crate", -6.2, 16.8, 90.0, 0.85], ["half_pipes", 4.4, 14.0, 90.0, 0.95], ["half_supply_cases", 3.6, 5.6, 10.0, 0.9], ["half_ammo_crates", -7.8, 4.6, 0.0, 0.95],
			["half_cargo_crate", 9.6, 9.4, 0.0, 0.9], ["half_tarp_cargo", 14.8, 6.6, 0.0, 0.9], ["half_drums", 27.4, 8.4, 60.0, 0.95], ["half_wood_crates", -18.4, 4.0, 90.0, 0.9]]:
		thing(e[0], e[1], e[2], e[3], e[4], 1.0, cold)
	snowed(thing("full_container", -27.2, 14.6, 90.0, 0.95, 1.0, Color("9aa8bc")), 0.8)
	thing("full_fuel_tank", 20.0, 25.0, 0.0, 0.95, 1.0, cold)
	thing("full_generator", -27.6, 4.6, 90.0, 0.95, 1.0, cold)
	thing("workshop/ToolCart", -7.4, 10.4, 40.0, 1.0, 1.0, cold)
	snowed(thing("full_container_short", 20.6, 13.6, 90.0, 0.95, 1.0, Color("a89c8c")), 0.7)
	snowed(thing("full_container", 26.6, 18.6, 90.0, 0.95, 1.0, Color("8c9cb0")), 0.8)
	var crane := thing("gantry_crane", 20.6, 13.6, 0.0, 0.92, 0.0, Color("c4b890"))
	if crane != null:
		for s in [-1.0, 1.0]:
			solids.add(on(20.6 + s * 5.3, 13.6, 2.0), Vector3(0.7, 4.0, 3.0), 0.0, "crane")
	var tower := thing("watchtower", 4.4, 24.9, 180.0, 0.92, 0.0, cold)
	if tower != null:
		for s in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			solids.add(on(4.4 + s.x * 1.6, 24.9 + s.y * 1.6, 2.0), Vector3(0.4, 4.0, 0.4), 0.0, "leg")
	lamp_post(-17.4, 23.6, 180.0, Color("ffd09c"), 3.6)
	lamp_post(3.4, 9.6, 90.0, Color("ffd09c"), 3.8)
	lamp_post(15.6, 21.0, 270.0, Color("ffd09c"), 4.4)
	lamp_at(Vector3(DOOR_S, 3.6, MID + 0.9), Color("ffa27a"), 1.9, 6.5, 2.8)


## Where on this one a charge sits flat against its skin, and where he kneels
## for it. (Measured on the mesh: they used to hang in the air before it.)
func _spots(n: Node3D) -> void:
	if _hull == null:
		var tris := PackedVector3Array()
		for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			var xf := m.transform
			var p := m.get_parent()
			while p != n and p is Node3D:
				xf = (p as Node3D).transform * xf
				p = p.get_parent()
			for v in m.mesh.get_faces():
				tris.append(xf * v)
		_hull = TriangleMesh.new()
		_hull.create_from_faces(tris)
	var spots := []
	for e in SPOTS:
		var hit := _hull.intersect_ray(e[0], e[1])
		if hit.is_empty():
			continue
		var at: Vector3 = n.transform * (hit.position as Vector3)
		var out: Vector3 = (n.transform.basis * (hit.normal as Vector3)).normalized()
		if out.dot(n.transform.basis * (e[1] as Vector3)) > 0.0:
			out = -out
		var way := Vector3(out.x, 0, out.z).normalized()
		spots.append({"at": at - out * 0.004, "out": out, "by": Vector3(at.x, 0, at.z) + way * 0.62})
	tanks.append({"node": n, "spots": spots, "done": false})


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


# ================================================================ round it, on both sides

func _sides() -> void:
	var cold := Color("c2ccd8")
	# (the west: crates and what the snow has made of them; the east: the road,
	# and most of their stores)
	for e in [["full_crate_stack", -15.0, -2.6, 0.0, 0.95], ["half_tarp_cargo", -24.4, -4.6, 90.0, 0.9], ["half_wood_crates", -15.4, -8.6, 0.0, 0.9], ["half_cargo_crate", -23.6, -11.4, 20.0, 0.9],
			["half_drums", -15.0, -14.8, 80.0, 0.95], ["half_supply_cases", -20.8, -20.4, 0.0, 0.9],
			["half_wood_crates", 15.2, -3.4, 0.0, 0.9], ["half_cargo_crate", 25.4, -7.6, 90.0, 0.9], ["half_power_cabinets", 12.3, -9.2, 90.0, 0.9], ["half_drums", 15.6, -12.6, 40.0, 0.95],
			["half_tarp_cargo", 25.2, -15.8, 90.0, 0.9], ["half_ammo_crates", 16.0, -19.2, 0.0, 0.95]]:
		thing(e[0], e[1], e[2], e[3], e[4], 1.0, cold)
	snowed(thing("full_container", -27.0, -13.4, 90.0, 0.95, 1.0, Color("a89c8c")), 0.8)
	snowed(thing("full_container_short", 26.4, -1.8, 90.0, 0.9, 1.0, Color("8c9cb0")), 0.8)
	thing("full_silo", 27.2, -11.6, 0.0, 1.0, 1.0, cold)
	thing("pipes/Bank", 11.9, -14.6, 270.0, 0.8, 0.9, cold)
	var ice := Color("d8e6f6")
	for e in [["snow_low", -27.4, -3.0, 30.0, 1.2], ["snow_low", -16.4, -5.8, 100.0, 0.8], ["snow_block", -28.0, -20.6, 0.0, 0.9]]:
		thing(e[0], e[1], e[2], e[3], e[4], 0.8, ice)
	for s in [-1.0, 1.0]:
		lamp_at(Vector3(s * 11.6, 3.9, -6.0), Color("ffd09c"), 2.8, 7.5, 3.4)
		box(Vector3(0.2, 0.2, 0.5), Vector3(s * 11.35, 3.95, -6.0), Models.glow(Color("ffd09a"), 1.4))


# ================================================================ the yard of the tower

func _tower_yard() -> void:
	var cold := Color("c2ccd8")
	var k := CompoundKit.Kit.new()
	var trim := steel("trim")
	var dark := Models.mat(Color("22252a"), 0.3, 0.7)
	var glow := CompoundKit._lamp(Color("ffb066"), 1.3)
	# Their command hub.
	var h := 6.6
	var x := HUB.x
	facade(k, Vector2(x - 5.7, -25.0), Vector2(x + 5.7, -25.0), h, 0.5)
	facade(k, Vector2(x + 5.7, -42.0), Vector2(x + 5.7, -25.0), h, 0.5)
	facade(k, Vector2(x - 5.7, -42.0), Vector2(x - 5.7, -25.0), h, 0.5)
	facade(k, Vector2(x - 5.7, -42.0), Vector2(x + 5.7, -42.0), h, 0.5)
	k.box(trim, Vector3(x, h + 0.1, -33.5), Vector3(12.0, 0.3, 17.6), 0.8)
	k.box(steel("wall"), Vector3(x - 0.8, h + 1.2, -36.0), Vector3(6.0, 2.2, 7.0))
	k.box(trim, Vector3(x - 0.8, h + 2.4, -36.0), Vector3(6.4, 0.24, 7.4), 0.9)
	for i in 5:
		k.box(glow, Vector3(x + 5.98, 3.9, -27.4 - i * 2.9), Vector3(0.03, 0.55, 1.7))
		k.box(dark, Vector3(x + 5.98, 3.9, -27.4 - i * 2.9), Vector3(0.05, 0.62, 0.06))
	k.box(trim, Vector3(x + 6.1, 2.9, -33.6), Vector3(0.9, 0.16, 3.0), 1.0)
	k.box(dark, Vector3(x + 5.96, 1.3, -33.6), Vector3(0.12, 2.6, 2.0))
	solids.add(Vector3(x, h * 0.5, -33.5), Vector3(11.6, h, 17.2), 0.0, "hub")
	k.commit(self)
	for e in [[2.7, -29.0, 0.8], [-3.3, -29.0, 1.0]]:
		var a := EnvProps.prop("pylon", "Tower")
		if a != null:
			EnvProps.fit_width(a, float(e[2]))
			a.position = Vector3(x + float(e[0]), h + 0.2, e[1])
			add_child(a)
	# The tower: a concrete foot, legs up into the cloud, a ladder in a cage.
	_tower()
	for e in [["full_generator", -2.4, -31.6, 90.0, 0.95], ["full_generator", 19.4, -31.8, 90.0, 0.95], ["generator", 20.4, -39.6, 40.0, 0.9], ["half_cargo_crate", 1.6, -23.6, 8.0, 0.9],
			["full_crate_stack", 13.6, -23.0, -6.0, 0.9], ["half_supply_cases", -6.0, -24.6, 74.0, 0.9], ["half_pipes", -4.0, -38.4, 90.0, 0.9], ["half_drums", 8.6, -25.6, 10.0, 0.9],
			["ducts/Cooler", -12.6, -40.6, 0.0, 1.2], ["half_tarp_cargo", -11.6, -27.6, 90.0, 0.9], ["half_ammo_crates", 21.6, -25.4, 0.0, 0.95]]:
		thing(e[0], e[1], e[2], e[3], e[4], 1.0, cold)
	snowed(thing("full_container", 26.4, -35.0, 90.0, 0.95, 1.0, Color("9aa8bc")), 0.8)
	lamp_post(-9.0, -20.4, 0.0, Color("ffd09c"), 4.0)
	lamp_at(Vector3(HUB.x + 6.5, 3.2, -33.6), Color("ffa860"), 2.8, 7.5, 4.2)
	lamp_at(Vector3(TOWER.x - 1.9, 4.4, TOWER.y + 3.4), Color("ff9a72"), 2.0, 8.0, 3.8)
	var c := worn(Color("1a1c20"), 0.8, 0.5, 0.7, 0.1, 0.0)
	for i in 3:
		cable([Vector3(HUB.x + 5.8, 5.9 - i * 0.3, -36.0), Vector3(-5.2, 3.9 - i * 0.3, -36.4), Vector3(TOWER.x - 2.3, 4.9 - i * 0.3, TOWER.y)], 0.045, c)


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
	mark("from", on(-12.6, 41.4), 180.0)
	mark("from2", on(-11.4, 42.6), 180.0)
	mark("breach", on(BREACH.x, SOUTH + 1.6), 180.0)
	mark("in", on(BREACH.x, SOUTH - 3.6), 180.0)
	mark("hall", on(DOOR_S, MID + 1.0), 180.0)
	mark("west", on(-19.0, MID - 1.0), 180.0)
	mark("east", on(20.0, MID - 1.0), 180.0)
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
