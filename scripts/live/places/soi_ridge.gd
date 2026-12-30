extends SoiLand
## [place soi_ridge]: the ledge over Jygat where the Republic's cannons stand,
## late in the morning, with the valley in front of it and the droids' fortress
## on the plateau across, 340 metres off: the wall, the barracks, the command
## hub and what is left of the tower. SoiGunner shoots at it from here.
##
## North is -z, as everywhere. The gun is at the middle of the ledge.
## [place soi_ridge after]: the hub is a heap already (the last scene).
##   hub_hit()     one more shell into the hub: 1 to HUB_HITS, then it's down
##   route         the road from their gate down into the valley (points on the ground)

const GUN := Vector3(0.0, 1.15, 0.0)
const SIZE := 1.6                    ## of the cannon's model
const FAR := Vector3(0.0, -66.0, -344.0)     ## the middle of their yard
const HUB := Vector3(-20.0, 0.0, -10.0)       ## and the hub in it
const HUB_SIZE := Vector3(34.0, 17.0, 24.0)
const HUB_HITS := 3
const TOWER := Vector3(12.0, 0.0, -4.0)     ## where the tower stood
const LEDGE := 4.5
const PLINTH := 1.15                 ## how high the gun stands over the snow: they have to see into the valley

var turn: Node3D                     ## the cannon: round, and its barrel up and down
var barrel: MeshInstance3D
var tip := Vector3.ZERO              ## where a shell leaves it, in the barrel's space
var level_ := 0.0                    ## rotation.x that has the barrel level
var home := Vector3.ZERO
var other: Node3D                    ## the second cannon, a bit further along
var hub: Node3D
var hub_left := HUB_HITS
var route := PackedVector3Array()
var blocks: Array = []               ## [AABB]: what a shell goes off against over there
var smokes: Array = []
var stump: Node3D                    ## what is left of the tower, but for its foot
var fx: BattleFx
var _lit := false
var _rough := FastNoiseLite.new()
var _parts: Array = []               # the hub's, in the order they go
var _beacon: Array = []


func build(args: Array) -> void:
	bright = 0.86
	flat = Vector2(15.0, 15.0)
	road_wide = 3.4
	_rough.seed = 5
	_rough.frequency = 0.0042
	_rough.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	_rough.fractal_octaves = 5
	_rough.fractal_gain = 0.5
	sky(WORLD, "day", {"sun": "ffe3c0", "sun_e": 2.5, "pitch": -24.0, "yaw": 118.0, "ambient": 0.95, "exposure": 1.0, "glow": 0.4}, 60.0)
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_density = 0.00085
	env.fog_light_color = Color("b9c6dc")
	env.fog_sky_affect = 0.0
	sound = "wind_snow"
	sound_db = -9.0
	_road()
	_ground()
	_ledge()
	_cannon()
	_fortress()
	snowing("snow", 0.18)
	settled()
	start = "gun"
	mark("gun", GUN + Vector3(1.05, 0.44, 0.9), 180.0)
	mark("spotter", Vector3(-4.3, 0, -1.6), 180.0)
	mark("left", Vector3(-5.0, 0, 0.6), 170.0)
	mark("right", Vector3(4.6, 0, -1.2), 190.0)
	mark("back", Vector3(1.9, 0, 5.4), 185.0)
	mark("back2", Vector3(-1.2, 0, 6.2), 172.0)
	mark("path", Vector3(3.0, 0, 12.0), 180.0)
	mark("path2", Vector3(1.6, 0, 12.9), 180.0)
	if "after" in args:
		_after()


## The last scene plays along the front of the ledge, left of the cannon.
func _after() -> void:
	start = "back"
	mark("scope", on(-4.75, -2.75), 176.0)
	mark("beside", on(-5.85, -2.55), 168.0)
	mark("talk_p", on(-4.35, -0.55), -148.0)
	mark("talk_a", on(-6.75, -0.95), 128.0)
	mark("talk_b", on(-5.55, 0.55), 176.0)
	mark("talk_c", on(-7.35, 0.75), 140.0)
	mark("talk_d", on(-3.95, 1.05), -150.0)
	mark("far_a", on(4.7, -1.3), 186.0)
	mark("far_b", on(5.6, 0.3), 172.0)
	mark("far_c", on(4.6, 1.2), 232.0)
	mark("far_d", on(6.3, -1.4), 178.0)
	mark("sit", on(-7.95, 2.7), 152.0)
	mark("up1", on(-3.4, 8.6), 180.0)
	mark("up2", on(-5.0, 9.4), 180.0)
	mark("up3", on(-6.4, 8.8), 180.0)
	camera("wide", Vector3(1.4, 3.6, 8.2), Vector3(-3.0, 0.6, -9.0), 58.0)
	camera("valley", Vector3(-4.6, 2.35, 3.3), Vector3(-5.6, 0.0, -9.0), 54.0)
	camera("far", Vector3(-6.0, 3.0, -3.0), FAR + HUB + Vector3(18, 8, 0), 15.0)
	(cams.far as Dictionary)["thing"] = true
	camera("talk", Vector3(-8.7, 1.85, 1.9), Vector3(-5.1, 1.25, -1.0), 50.0)
	camera("pair", Vector3(-7.8, 1.95, -5.0), Vector3(-5.2, 1.12, -1.9), 42.0)
	camera("back", Vector3(-6.6, 1.5, 0.9), Vector3(-5.0, 0.85, -4.6), 46.0)
	camera("right", Vector3(7.6, 1.9, 2.9), Vector3(4.6, 1.2, -1.2), 48.0)
	for i in HUB_HITS:
		hub_hit(hub_at())


# ================================================================ the land

## How far you have gone down off the ledge, the valley, and up again.
func land(x: float, z: float) -> float:
	var out := maxf(absf(x) - 16.0, 0.0)
	var d := -z - LEDGE + out * 0.25
	var y := 0.0
	var rough := _rough.get_noise_2d(x, z) * 0.5 + 0.5
	# The slope in front, and the ground behind that climbs a little.
	y -= 88.0 * smoothstep(-1.5, 118.0, d) * (0.9 + 0.2 * rough)
	y += (88.0 + FAR.y) * smoothstep(210.0, 280.0, d)
	# Round their yard it is level; behind it and to the sides the mountains go up.
	var off := Vector2(maxf(absf(x - FAR.x) - 74.0, 0.0), maxf(absf(z - FAR.z) - 52.0, 0.0)).length()
	var yard := smoothstep(0.0, 34.0, off)
	var sides := smoothstep(70.0, 330.0, absf(x)) * smoothstep(20.0, 90.0, d)
	var back := smoothstep(66.0, 330.0, -z + FAR.z)
	y += (rough * rough * 175.0) * maxf(back, sides) * yard
	y += (rough - 0.4) * 13.0 * smoothstep(20.0, 80.0, d) * (1.0 - smoothstep(200.0, 262.0, d) * (1.0 - yard))
	y += 9.0 * smoothstep(14.0, 60.0, z) * (0.5 + rough) + maxf(0.0, out - 6.0) * 0.12 * smoothstep(40.0, 0.0, d) * rough
	return y + _slow.get_noise_2d(x * 1.4, z * 1.4) * 0.16 * smoothstep(9.0, 16.0, Vector2(x, z).length())


func _road() -> void:
	for p in [Vector2(6.0, -332.0), Vector2(6.0, -308.0), Vector2(24.0, -292.0), Vector2(60.0, -286.0), Vector2(80.0, -274.0), Vector2(66.0, -258.0), Vector2(26.0, -254.0), Vector2(-28.0, -256.0), Vector2(-74.0, -250.0), Vector2(-90.0, -236.0), Vector2(-70.0, -222.0), Vector2(-20.0, -218.0), Vector2(24.0, -206.0), Vector2(60.0, -186.0)]:
		road.append(p)
	# (smooth, a point every few metres)
	var c := Curve2D.new()
	for i in road.size():
		var a := road[maxi(i - 1, 0)]
		var b := road[mini(i + 1, road.size() - 1)]
		var h := (b - a) / 6.0
		c.add_point(road[i], -h, h)
	road = PackedVector2Array()
	var long := c.get_baked_length()
	var s := 0.0
	while s < long:
		var p := c.sample_baked(s)
		road.append(p)
		s += 5.0
	for p in road:
		route.append(Vector3(p.x, land(p.x, p.y), p.y))


func _ground() -> void:
	ground_mat = Terrain.ground_material(Terrain.ground_spec(WORLD)).duplicate()
	# The road is the ground's own dark stone, trodden and driven bare.
	var g: Dictionary = Terrain.ground_spec(WORLD)
	ground_mat.set_shader_parameter("path_albedo", load("%s%s_albedo.jpg" % [Terrain.GROUND_DIR, g.slope[0]]))
	ground_mat.set_shader_parameter("path_normal", load("%s%s_normal.jpg" % [Terrain.GROUND_DIR, g.slope[0]]))
	ground_mat.set_shader_parameter("path_tint", Vector3(0.34, 0.35, 0.39))
	ground_mat.set_shader_parameter("path_wide", road_wide)
	ground_mat.set_shader_parameter("albedo_scale", bright)
	# Near the gun in short steps, further off in long ones: [from x, to x, from z, to z, step]
	for e in [[-30.0, 30.0, -30.0, 30.0, 1.5], [-150.0, 150.0, -340.0, -30.0, 5.0], [-150.0, -30.0, -30.0, 90.0, 7.5], [30.0, 150.0, -30.0, 90.0, 7.5], [-30.0, 30.0, 30.0, 90.0, 7.5],
			[-450.0, -150.0, -800.0, 90.0, 11.0], [150.0, 450.0, -800.0, 90.0, 11.0], [-150.0, 150.0, -800.0, -340.0, 10.0]]:
		_sheet(e)


func _sheet(e: Array) -> void:
	var nx := roundi((e[1] - e[0]) / e[4])
	var nz := roundi((e[3] - e[2]) / e[4])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ys := PackedFloat32Array()
	for i in range(-1, nz + 2):
		for j in range(-1, nx + 2):
			ys.append(land(lerpf(e[0], e[1], float(j) / nx), lerpf(e[2], e[3], float(i) / nz)))
	var w := nx + 3
	var dx: float = (e[1] - e[0]) / nx
	var dz: float = (e[3] - e[2]) / nz
	for i in nz + 1:
		for j in nx + 1:
			var q := (i + 1) * w + j + 1
			_point(st, e[0] + j * dx, e[2] + i * dz, ys[q], Vector3((ys[q - 1] - ys[q + 1]) / (2.0 * dx), 1.0, (ys[q - w] - ys[q + w]) / (2.0 * dz)).normalized())
	for i in nz:
		for j in nx:
			var p := i * (nx + 1) + j
			for q in [p, p + 1, p + nx + 1, p + 1, p + nx + 2, p + nx + 1]:
				st.add_index(q)
	# (a skirt, where two sheets of different steps meet)
	_snow_mesh(st)
	if float(e[4]) > 1.6:
		var under := MeshInstance3D.new()
		under.mesh = (get_child(get_child_count() - 1) as MeshInstance3D).mesh
		under.material_override = ground_mat
		under.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		under.position.y = -0.6
		var mid := Vector3((e[0] + e[1]) * 0.5, 0, (e[2] + e[3]) * 0.5)
		under.scale = Vector3(1.0 + 2.0 * e[4] / (e[1] - e[0]), 1.0, 1.0 + 2.0 * e[4] / (e[3] - e[2]))
		under.position -= Vector3(mid.x * (under.scale.x - 1.0), 0, mid.z * (under.scale.z - 1.0))
		add_child(under)


## As SoiLand._snow_point, but the road goes on however far off it is.
func _point(st: SurfaceTool, x: float, z: float, y: float, normal: Vector3) -> void:
	var d := Vector2(absf(x) / flat.x, absf(z) / flat.y).length()
	var way := _on_road(Vector2(x, z)) if z < -90.0 and absf(x) < 170.0 else Vector2(99, 0)
	var rock := clampf(smoothstep(1.05, 2.0, d) * 0.9, 0.0, 1.0) * smoothstep(road_wide + 1.0, road_wide + 7.0, absf(way.x))
	st.set_color(Color(lerpf(0.86, 1.08, _slow.get_noise_2d(x, z) * 0.5 + 0.5), smoothstep(0.64, 0.88, _patch.get_noise_2d(x, z) * 0.5 + 0.5) * smoothstep(3.0, 9.0, absf(way.x)), rock))
	st.set_uv(Vector2(x, z) * 0.1)
	st.set_uv2(way)
	st.set_normal(normal)
	st.add_vertex(Vector3(x, y, z))


# ================================================================ the ledge

func _ledge() -> void:
	var cold := Color("ccd4de")
	# Sandbags in front of the gun, and what the crew left lying about.
	for e in [[-7.0, -2.4, 48.0], [-5.2, -4.0, 24.0], [5.4, -3.8, -24.0], [7.1, -2.0, -48.0]]:
		thing("half_sandbags_2t", e[0], e[1], e[2], 0.86, 1.0, cold)
	thing("half_supply_cases", 4.9, 1.8, 74.0, 0.9, 1.0, cold)
	thing("half_cargo_crate", -5.2, 3.0, 20.0, 0.9, 1.0, cold)
	thing("half_drums", 6.4, 4.4, 10.0, 0.9, 1.0, cold)
	thing("full_crate_stack", -7.6, 5.6, -14.0, 0.9, 1.0, cold)
	var r := RandomNumberGenerator.new()
	r.seed = 31
	var w: Dictionary = MapLand.WORLDS[WORLD]
	MapLand._crystals(self, w, noise, flat, Vector2(9, 9), r, func(p: Vector3, rr := 0.0) -> bool: return absf(p.x) > 9.0 + rr and p.z > -6.0 or p.z > 9.0 + rr,
		# (none between the gun and their fort)
		func(x: float, z: float) -> float: return NAN if z < 0.0 and absf(x) < 18.0 - 0.55 * z else land(x, z))


func _cannon() -> void:
	var k := CompoundKit.Kit.new()
	k.level(0.0, PLINTH)
	for e in [[GUN, 3.5], [Vector3(17.0, land(17.0, 2.0) + PLINTH, 2.0), 3.5]]:
		k.post((e[0] as Vector3) - Vector3(0, PLINTH + 0.6, 0), [[e[1] + 0.25, e[1] + 0.25, 0.0, steel("trim"), 0.3, 0.0], [e[1] + 0.1, e[1] + 0.1, 0.9, steel("wall"), 0.2, 0.0], [e[1], e[1], PLINTH + 0.35, steel("trim"), 0.8, 0.0], [e[1] - 0.1, e[1] - 0.1, PLINTH + 0.6, steel("trim"), 1.0, 0.0]], 1.3)
	k.commit(self)
	stand(FieldProps.model("half_supply_cases", "", Color("ccd4de")), 2.6, 4.1, 0.0, 0.7, 0.0)
	var a := _one_gun(GUN, 0.0)
	turn = a[0]
	barrel = a[1]
	home = barrel.position
	for p in barrel.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		if (p as Vector3).dot(Vector3(0, 0.7, 0.7)) > tip.dot(Vector3(0, 0.7, 0.7)):
			tip = p
	level_ = atan2(tip.y, tip.z)
	barrel.rotation.x = level_
	other = _one_gun(Vector3(17.0, land(17.0, 2.0) + PLINTH, 2.0), 0.35)[2]
	solids.add(Vector3(0, 0.9, 0), Vector3(7.0, 1.8, 7.0), 0.0, "gun")


func _one_gun(at: Vector3, yaw: float) -> Array:
	var big := EnvProps.scene_part("field/big_gun.glb", "big_gun")
	var n := Node3D.new()
	n.position = at
	n.rotation.y = PI + yaw           # (its model points along +z)
	add_child(n)
	big.scale = Vector3.ONE * SIZE
	n.add_child(big)
	snowed(big, 0.25)
	return [big.find_child("Turn", true, false), big.find_child("Barrel", true, false), n]


# ================================================================ over there

func _fortress() -> void:
	var c := Node3D.new()
	c.position = FAR
	add_child(c)
	var k := CompoundKit.Kit.new()
	var glow := CompoundKit.AMBER
	var h := 8.0
	var hx := 58.0
	var hz := 38.0
	for e in [[Vector2(-hx, hz), Vector2(-4.0, hz)], [Vector2(16.0, hz), Vector2(hx, hz)], [Vector2(-hx, -hz), Vector2(hx, -hz)], [Vector2(-hx, -hz), Vector2(-hx, hz)], [Vector2(hx, -hz), Vector2(hx, hz)]]:
		rampart_high(k, e[0], e[1], h, 2.2, glow, 0.0, false)
	var trim := steel("trim")
	var wall := steel("wall")
	for p in [Vector2(-hx, hz), Vector2(hx, hz), Vector2(-hx, -hz), Vector2(hx, -hz), Vector2(-4.6, hz), Vector2(16.6, hz)]:
		k.level(0.0, h + 4.0)
		k.post(Vector3(p.x, -1.0, p.y), [[4.2, 4.2, 0.0, trim, 0.3, 0.0], [4.0, 4.0, 1.4, wall, 0.2, 0.0], [3.2, 3.2, h + 1.5, wall, 0.0, 0.0], [3.7, 3.7, h + 2.2, trim, 0.4, 0.0], [3.7, 3.7, h + 4.4, trim, 1.0, 0.0], [3.2, 3.2, h + 5.0, trim, 0.0, 0.0]], 0.9)
	k.commit(c)
	# Barracks and stores.
	k = CompoundKit.Kit.new()
	for e in [[30.0, -20.0, 34.0, 15.0, 9.0], [36.0, 10.0, 24.0, 13.0, 7.5], [-44.0, 20.0, 18.0, 16.0, 8.0], [4.0, -26.0, 13.0, 11.0, 7.0]]:
		_block(k, Vector3(e[0], 0, e[1]), Vector3(e[2], e[4], e[3]))
		blocks.append(AABB(FAR + Vector3(e[0] - e[2] * 0.5, -1.0, e[1] - e[3] * 0.5), Vector3(e[2], e[4] + 1.0, e[3])))
	k.commit(c)
	blocks.append(AABB(FAR + Vector3(-hx, -1.0, hz - 1.6), Vector3(54.0, h + 1.0, 3.2)))
	blocks.append(AABB(FAR + Vector3(16.0, -1.0, hz - 1.6), Vector3(42.0, h + 1.0, 3.2)))
	_hub(c)
	_stump(c)
	for m: MeshInstance3D in c.find_children("*", "MeshInstance3D", true, false):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _block(k: CompoundKit.Kit, at: Vector3, s: Vector3) -> void:
	var trim := steel("trim")
	var x := s.x * 0.5
	var z := s.z * 0.5
	facade(k, Vector2(at.x - x, at.z + z), Vector2(at.x + x, at.z + z), s.y, 0.6, 0.0, false)
	facade(k, Vector2(at.x - x, at.z - z), Vector2(at.x + x, at.z - z), s.y, 0.6, 0.0, false)
	facade(k, Vector2(at.x - x, at.z - z), Vector2(at.x - x, at.z + z), s.y, 0.6, 0.0, false)
	facade(k, Vector2(at.x + x, at.z - z), Vector2(at.x + x, at.z + z), s.y, 0.6, 0.0, false)
	k.box(trim, at + Vector3(0, s.y + 0.1, 0), Vector3(s.x + 0.6, 0.5, s.z + 0.6), 0.8)
	for i in int(s.x / 5.0):
		k.lamp(CompoundKit.WINDOW, at + Vector3(-x + 2.6 + i * 5.0, s.y * 0.62, z + 0.36), Vector3(2.0, 0.8, 0.06), Vector3.BACK, 1.0, {"bars": 0.7, "throw": 0.0})


## Their command hub: in pieces, so that it can go piece by piece.
func _hub(c: Node3D) -> void:
	hub = Node3D.new()
	hub.position = HUB
	c.add_child(hub)
	var s := HUB_SIZE
	for e in [["left", Vector3(-s.x * 0.27, 0, 0), Vector3(s.x * 0.44, s.y * 0.7, s.z)], ["right", Vector3(s.x * 0.23, 0, 0), Vector3(s.x * 0.52, s.y * 0.62, s.z * 0.86)], ["top", Vector3(-2.0, s.y * 0.7, -1.0), Vector3(s.x * 0.42, s.y * 0.42, s.z * 0.5)]]:
		var n := Node3D.new()
		n.name = e[0]
		n.position = e[1]
		hub.add_child(n)
		var k := CompoundKit.Kit.new()
		_block(k, Vector3.ZERO, e[2])
		k.commit(n)
		_parts.append(n)
	# On its roof: masts, dishes, a red light.
	var iron := worn(Color("4c535c"), 2.0, 0.9, 0.6, 0.35, 0.0)
	var mast := Node3D.new()
	mast.name = "mast"
	mast.position = Vector3(-2.0, s.y * 1.12, -1.0)
	hub.add_child(mast)
	for e in [[Vector3(0, 6.5, 0), Vector3(0.5, 13.0, 0.5)], [Vector3(0, 9.0, 0), Vector3(5.0, 0.3, 0.3)], [Vector3(0, 11.0, 0), Vector3(3.4, 0.3, 0.3)], [Vector3(3.6, 2.0, 1.0), Vector3(0.3, 4.0, 0.3)], [Vector3(-3.8, 2.6, -1.0), Vector3(0.3, 5.2, 0.3)]]:
		var m := MeshInstance3D.new()
		m.mesh = ShipKit.box(e[1])
		m.position = e[0]
		m.material_override = iron
		mast.add_child(m)
	var red := MeshInstance3D.new()
	red.mesh = ShipKit.box(Vector3.ONE * 0.9)
	red.position = Vector3(0, 13.2, 0)
	red.material_override = Models.glow(Color("ff3a24"), 2.5)
	mast.add_child(red)
	_beacon.append(red)
	_parts.append(mast)
	var at := FAR + HUB
	blocks.append(AABB(at + Vector3(-s.x * 0.5, -1.0, -s.z * 0.5), Vector3(s.x, s.y + 1.0, s.z)))


## Team A's work: the tower went straight down, floor on floor. What is left:
## its foot, four legs broken off at different heights, and the heap between them.
func _stump(yard: Node3D) -> void:
	var at := TOWER
	var k := CompoundKit.Kit.new()
	k.level(0.0, 4.0)
	k.post(at, [[7.0, 7.0, -1.0, steel("trim"), 0.6, 0.0], [6.4, 6.4, 2.0, steel("wall"), 0.2, 0.0], [5.0, 5.0, 6.0, steel("wall"), 0.0, 0.0], [5.4, 5.4, 7.0, steel("trim"), 1.0, 0.0], [5.4, 5.4, 8.0, steel("trim"), 0.0, 0.0]], 1.2)
	k.commit(yard)
	stump = Node3D.new()
	yard.add_child(stump)
	var c := stump
	var iron := worn(Color("4c535c"), 2.6, 0.9, 0.6, 0.35, 0.0)
	var legs := [[-1.0, 1.0, 15.0, Vector3(-0.9, 0, 0.7)], [1.0, 1.0, 20.5, Vector3(1.6, 0, 0.4)], [1.0, -1.0, 13.0, Vector3(0.6, 0, -1.4)], [-1.0, -1.0, 26.0, Vector3(1.2, 0, 0.6)]]
	for e in legs:
		# (up to where it buckled, and from there the way it was pushed)
		var foot := at + Vector3(e[0] * 4.4, 7.0, e[1] * 4.4)
		var bend := foot + Vector3(-e[0] * 0.2, (float(e[2]) - 7.0) * 0.6, -e[1] * 0.2)
		_beam(c, foot, bend, 0.8, iron)
		_beam(c, bend, bend + Vector3(0, (float(e[2]) - 7.0) * 0.4, 0) + (e[3] as Vector3) * 1.8, 0.75, iron)
	for e in [[Vector3(-4.3, 7.4, 4.3), Vector3(4.2, 12.4, 4.2)], [Vector3(4.3, 7.4, 4.3), Vector3(4.4, 12.0, -4.2)], [Vector3(-4.3, 7.4, -4.3), Vector3(-4.2, 11.6, 4.2)], [Vector3(-4.2, 11.8, 4.2), Vector3(3.4, 9.0, 5.2)]]:
		_beam(c, at + e[0], at + e[1], 0.35, iron)
	# Its floors, one on the other, and beams out of them every way.
	var r := RandomNumberGenerator.new()
	r.seed = 8
	for i in 7:
		var floor_ := MeshInstance3D.new()
		floor_.mesh = ShipKit.box(Vector3(9.4 - i * 0.7, 0.55, 9.0 - i * 0.6))
		floor_.material_override = iron
		floor_.position = at + Vector3(r.randf_range(-1.2, 1.2), 7.5 + i * 0.85, r.randf_range(-0.8, 1.6))
		floor_.rotation = Vector3(r.randf_range(-0.2, 0.2), r.randf_range(-0.5, 0.5), r.randf_range(-0.22, 0.22))
		c.add_child(floor_)
	for i in 14:
		var a := i * TAU / 14.0 + r.randf_range(-0.2, 0.2)
		var from := at + Vector3(sin(a) * 2.0, 8.0 + r.randf() * 4.0, cos(a) * 2.0)
		var out := Vector3(sin(a), 0, cos(a)) * r.randf_range(6.0, 11.0)
		_beam(c, from, Vector3(at.x, 0, at.z) + out + Vector3(0, r.randf_range(0.4, 9.0) if i % 3 > 0 else 12.0 + r.randf() * 3.0, 0), 0.42, iron)
	smokes.append(FAR + at + Vector3(0.0, 11.0, 1.0))
	# The dish, where it came down: half through the wall.
	var wreck := Node3D.new()
	wreck.position = Vector3(6.0, 2.0, 34.0) + Vector3(-34.0, 0, -6.0)
	wreck.rotation = Vector3(0.5, 0.7, 0.9)
	c.add_child(wreck)
	for e in [[Vector3(0, 0, 0), Vector3(13.0, 0.6, 10.0)], [Vector3(2.0, 2.2, 1.0), Vector3(9.0, 0.5, 8.0)], [Vector3(-4.0, 3.0, 0.0), Vector3(0.6, 7.0, 0.6)]]:
		var m := MeshInstance3D.new()
		m.mesh = ShipKit.box(e[1])
		m.position = e[0]
		m.rotation = Vector3(0.1, 0, 0.12)
		m.material_override = iron
		wreck.add_child(m)
	smokes.append(FAR + wreck.position + Vector3(0, 2.0, 0))


func _beam(up: Node3D, a: Vector3, b: Vector3, wide: float, m: Material) -> void:
	var i := MeshInstance3D.new()
	i.mesh = ShipKit.box(Vector3(wide, a.distance_to(b), wide))
	i.material_override = m
	i.transform = Transform3D(Basis(Quaternion(Vector3.UP, (b - a).normalized())), (a + b) * 0.5)
	up.add_child(i)


# ================================================================ what happens to it

func hub_at() -> Vector3:
	return FAR + HUB + Vector3(0, HUB_SIZE.y * 0.45, HUB_SIZE.z * 0.3)


## One more into the hub. How many it still takes.
func hub_hit(at: Vector3) -> int:
	hub_left = maxi(0, hub_left - 1)
	match hub_left:
		2:
			_falls(_parts[3], Vector3(0.5, 0, 1.25), 11.0, 2.2)
			_sinks(_parts[2], Vector3(0.1, 0.06, -0.16), 1.6, 1.0)
		1:
			_sinks(_parts[1], Vector3(-0.12, 0.05, -0.20), 5.0, 1.3)
			_sinks(_parts[2], Vector3(0.24, 0.1, -0.34), 4.4, 1.2)
			_rubble(FAR + HUB + Vector3(8.0, 0, 9.0), 16)
		0:
			_sinks(_parts[0], Vector3(0.16, -0.04, 0.22), 8.0, 1.7)
			_sinks(_parts[2], Vector3(0.6, 0.2, -0.6), 11.0, 1.4)
			_sinks(_parts[1], Vector3(-0.2, 0.08, -0.3), 7.4, 1.6)
			_rubble(FAR + HUB + Vector3(-6.0, 0, 9.5), 24)
			for b in _beacon:
				(b as Node3D).visible = false
	burning(at.lerp(FAR + HUB + Vector3(0, 7.0, 4.0), 0.5), 2.2)
	return hub_left


func _falls(n: Node3D, to: Vector3, down: float, secs: float) -> void:
	var tw := n.create_tween().set_parallel()
	tw.tween_property(n, "rotation", to, secs).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.tween_property(n, "position:y", n.position.y - down, secs * 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN).set_delay(secs * 0.5)


func _sinks(n: Node3D, to: Vector3, down: float, secs: float) -> void:
	var tw := n.create_tween().set_parallel()
	tw.tween_property(n, "rotation", to, secs).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(n, "position:y", n.position.y - down, secs).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


func _rubble(at: Vector3, n: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = n
	for i in n:
		var m := MeshInstance3D.new()
		m.mesh = ShipKit.box(Vector3(r.randf_range(0.8, 4.2), r.randf_range(0.5, 1.8), r.randf_range(0.8, 3.4)))
		m.material_override = _concrete()
		m.position = at + Vector3(r.randfn() * 6.0, r.randf_range(-0.3, 1.3), r.randfn() * 3.0)
		m.rotation = Vector3(r.randf_range(-0.7, 0.7), r.randf() * TAU, r.randf_range(-0.7, 0.7))
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		var y := m.position.y
		m.position.y += 5.0
		m.create_tween().tween_property(m, "position:y", y, r.randf_range(0.5, 1.1)).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


func _concrete() -> Material:
	return worn(Color("8b9099"), 3.0, 0.7, 0.85, 0.0, 0.0)


## A column of smoke that keeps going up, big enough to see from here.
func burning(at: Vector3, size := 1.0) -> void:
	var p := CPUParticles3D.new()
	p.amount = 34
	p.lifetime = 9.0
	p.preprocess = 0.0 if _lit else 9.0
	p.mesh = CineKit.quad()
	p.material_override = _smoke_mat()
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 1.2 * size
	p.direction = Vector3(-0.35, 1.0, 0.1)
	p.spread = 9.0
	p.initial_velocity_min = 3.2 * sqrt(size)
	p.initial_velocity_max = 5.0 * sqrt(size)
	p.gravity = Vector3(-0.5, 0.1, 0.15)
	p.angle_min = -180.0
	p.angle_max = 180.0
	p.angular_velocity_min = -12.0
	p.angular_velocity_max = 12.0
	p.scale_amount_min = 6.0 * size
	p.scale_amount_max = 9.0 * size
	var c := Curve.new()
	c.add_point(Vector2(0, 0.3))
	c.add_point(Vector2(0.5, 0.8))
	c.add_point(Vector2(1, 1.3))
	p.scale_amount_curve = c
	var g := Gradient.new()
	g.set_color(0, Color(0.10, 0.09, 0.09, 0.0))
	g.set_color(1, Color(0.42, 0.43, 0.47, 0.0))
	g.add_point(0.08, Color(0.10, 0.09, 0.09, 0.85))
	g.add_point(0.5, Color(0.23, 0.23, 0.25, 0.5))
	p.color_ramp = g
	p.position = at
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)


static var _smoky: StandardMaterial3D

static func _smoke_mat() -> Material:
	if _smoky == null:
		_smoky = BattleFx.paint("smoke_a", Color.WHITE, false)
		_smoky = _smoky.duplicate()
		_smoky.vertex_color_use_as_albedo = true
		_smoky.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	return _smoky


func tick(delta: float) -> void:
	super(delta)
	if not _lit:
		for s in smokes:
			burning(s, 1.5)
		_lit = true
	for b in _beacon:
		if hub_left > 0:
			(b as Node3D).visible = fposmod(t, 1.6) < 0.8
