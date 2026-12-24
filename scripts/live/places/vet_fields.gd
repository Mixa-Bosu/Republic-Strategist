extends VetPlace
## Scene 20: the crystal plain outside Chaleydonia, in the middle of the
## night. The shuttle lies with her nose in the ground, one engine smoking, a
## torch on a box shines on what you've been trying to mend for an hour. Far
## behind stands the city, under a pale haze that drifts this way; and out of
## the haze come four men of the 83rd, who aren't in a hurry.
##
## Metres, y up. The city and the haze lie at -z. She came down from there, so
## her nose points at +z and her right-hand side, with the open intake, is
## where you stand.
##
## Cues: come · tap · scrape · lay · kick · engine · leave · bear. `bear` cuts to
## the corner cameras by itself, and back to your own eyes: you're one of the two
## who carry him.

const MIASMA := ["acrid", "hex", "litmus", "creed"]
const PALE := Color("b9c4a2")            # the gas, by the light there is
const SHIP_AT := Vector3(8.3, 0.0, -4.4)
const SHIP_YAW := 174.0
const PITCH := -3.4                      # her nose down
const ROLL := 2.6                        # and over to the wing that touched first
const HINGE := Vector3(0, 0.94, -9.29)   # of the hatch, in her own space
const INTAKE := Vector3(5.74, 1.22, -0.9) # the middle of it, in her right flank

signal ticked(delta: float)

var ship: Node3D
var crew := {}                           # id -> VetFieldsMan
var lost: TrooperRig
var haze: VetHaze
var far_haze: VetHaze
var _bits: Array = []                    # every bank of haze and smoke
var _smoke: VetHaze
var _lie := {}                           # bone -> rotation: how the lost one lies
var _borne := ""                         # who has him in his arms: "creed", "mate" (with you) or nobody
var _down := 0.0                         # 0 in Creed's arms, 1 on the ground
var _limp := {"legs": 1.0, "back": 1.0, "arm": 1.0, "head": 1.0}   # how much of him still hangs
var _tip := Vector3(0, 0, 14)            # how his helmet sits: straight is nothing
var _at := Vector3.ZERO                  # where Creed's arms have him now (they give a little)
var _at_v := Vector3.ZERO
var _ground_at := Transform3D.IDENTITY   # where he's put down
var _swing := Vector2.ZERO               # the arm that hangs, and how fast it swings
var _swing_v := Vector2.ZERO
var _fan: Node3D
var _fan_v := 0.0
var _runs := 0.0                         # how far the engine is up
var _chunk: Node3D
var _glow: Array = []                    # the lamps of the engine
var _rough := FastNoiseLite.new()
var _hills := FastNoiseLite.new()
var _to_ship := Transform3D.IDENTITY
var _shake := 0.0
var _t := 0.0
var _jolt := 0.0


func build(_args: Array) -> void:
	_rough.seed = 11
	_rough.frequency = 0.055
	_rough.fractal_octaves = 3
	_hills.seed = 5
	_hills.frequency = 0.011
	var t0 := Time.get_ticks_msec()
	for f in [_put_ship, _sky, _land, _crystals, _wreckage, _marks, _people, _air_]:
		f.call()
		if OS.get_environment("TIMES") != "":
			print("  ", f.get_method(), " ", Time.get_ticks_msec() - t0)
			t0 = Time.get_ticks_msec()
	_cams()
	_solids()
	floor_at = floor_y
	Sfx.loop_at("wind_light", self, -9.0, 30.0, 200.0)


# ================================================================ the ground

## How high the ground is. Nearly flat where they walk; behind her the furrow
## she ploughed, and the earth she pushed up in front of her.
func _ground(x: float, z: float) -> float:
	var out := Vector2((x + 1.0) / 8.0, (z + 5.0) / 14.0).length()
	var y := _rough.get_noise_2d(x, z) * lerpf(0.03, 0.75, smoothstep(0.75, 2.6, out))
	var far := Vector2(x, z).length()
	y += smoothstep(38.0, 110.0, far) * (1.0 - absf(_hills.get_noise_2d(x, z)) * 2.2) * 7.0
	var p := _to_ship * Vector3(x, 0, z)
	if p.z > 5.0 and p.z < 80.0 and absf(p.x) < 9.0:
		var along := smoothstep(5.0, 11.0, p.z) * (1.0 - smoothstep(40.0, 78.0, p.z)) * (0.8 + 0.5 * _rough.get_noise_2d(p.z * 3.0, 7.0))
		var ax := absf(p.x + 0.5 * _rough.get_noise_2d(p.z * 2.0, 90.0))
		y += along * (0.5 * exp(-pow((ax - 3.1) / 1.1, 2.0)) - 0.75 * exp(-pow(ax / 1.9, 2.0)))
	if p.z < -1.0 and p.z > -14.0 and absf(p.x) < 8.0:
		var lane := smoothstep(1.15, 2.1, absf(p.x)) if p.z < -8.6 else 1.0
		for h in [[-2.5, -8.8, 0.85, 1.35], [2.4, -9.0, 0.62, 1.2], [-4.6, -4.4, 0.8, 1.5], [4.7, -3.9, 0.25, 0.9], [-1.9, -11.4, 0.4, 1.2], [2.0, -11.6, 0.3, 1.1]]:
			y += float(h[2]) * exp(-(pow(p.x - float(h[0]), 2.0) + pow(p.z - float(h[1]), 2.0)) / pow(float(h[3]), 2.0)) * lane * (1.0 + 0.6 * _rough.get_noise_2d(x * 5.0, z * 5.0))
	return y


## Where you and they walk: the ground, her ramp, the floor of her bay.
func floor_y(p: Vector2) -> float:
	var low := _ground(p.x, p.y)
	var q := _to_ship * Vector3(p.x, low, p.y)
	if absf(q.x) > 1.05 or q.z < -12.8 or q.z > -2.7:
		return low
	var deck := low
	for i in 2:                          # (she leans: which spot of her is over it depends on how high it is)
		q = _to_ship * Vector3(p.x, deck, p.y)
		deck = (ship.transform * Vector3(q.x, _deck(q.z), q.z)).y
	if q.z < HINGE.z:
		return lerpf(low, maxf(deck, low), smoothstep(-12.75, -12.35, q.z))
	return deck


## The same in her own space: the ramp lies flat on the ground, tip and all.
func _deck(z: float) -> float:
	# (over the sill he has his foot up a little before it)
	return lerpf(HINGE.y + maxf(0.0, HINGE.z - z) * 0.0490, AttackShuttle.FLOOR, smoothstep(HINGE.z - 0.25, -9.08, z))


func _land() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Fine squares near you, wide ones towards the hills.
	var line: Array[float] = []
	var x := 0.0
	var step := 0.42
	while x < 260.0:
		line.append(x)
		x += step
		if x > 13.0:
			step *= 1.13
	var ax: Array[float] = []
	for i in range(line.size() - 1, 0, -1):
		ax.append(-line[i])
	ax.append_array(line)
	var n := ax.size()
	for z in ax:
		for xx in ax:
			var p := Vector3(xx + 1.0, 0, z - 4.0)
			p.y = _ground(p.x, p.z)
			st.set_uv(Vector2(p.x, p.z) / 6.0)
			st.add_vertex(p)
	for i in n - 1:
		for j in n - 1:
			var a := i * n + j
			for v in [a, a + 1, a + n, a + 1, a + n + 1, a + n]:
				st.add_index(v)
	st.generate_normals()
	st.generate_tangents()
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/ground/rock058_albedo.jpg")
	m.albedo_color = Color("6b7a96")
	m.roughness = 0.72
	for e in ["normal", "nor"]:
		var f := "res://assets/ground/rock058_%s.jpg" % e
		if ResourceLoader.exists(f):
			m.normal_enabled = true
			m.normal_texture = load(f)
			m.normal_scale = 1.2
			break
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE / 6.0
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var mi := MeshInstance3D.new()
	mi.name = "Ground"
	mi.mesh = st.commit()
	mi.material_override = m
	add_child(mi)


func _free(p: Vector3, r: float) -> bool:
	if Vector2((p.x + 1.0) / (6.5 + r), (p.z + 7.0) / (13.0 + r)).length() < 1.0:
		return false
	var q := _to_ship * p
	return absf(q.x) > 7.0 + r or q.z > 13.0 + r or q.z < -15.0 - r


# ================================================================ crystals, stones, the city

func _crystals() -> void:
	var sets := [[], [], [], []]
	# The ones that stand round the place: x, z, how tall.
	for e in [[-11.5, -7.5, 5.6], [-13.5, 0.5, 7.5], [-10.4, 5.6, 3.6], [-8.6, 10.2, 5.2], [-15.0, -14.0, 9.0], [-9.4, -17.5, 4.4], [-2.0, 14.5, 4.0], [2.6, 17.5, 7.0],
			[-19.0, 8.0, 12.0], [-6.8, 13.4, 2.2], [-12.4, -3.4, 2.4], [-10.6, 2.9, 1.7], [15.5, -7.0, 8.0], [17.0, 4.0, 10.0], [13.8, 12.0, 6.0]]:
		sets[rng.randi() % 4].append(MapLand._stand(Vector3(e[0], _ground(e[0], e[1]) - float(e[2]) * 0.03, e[1]), e[2], rng, 0.14))
	for i in 70:
		var a := rng.randf() * TAU
		var d := rng.randf_range(24.0, 110.0)
		var p := Vector3(sin(a) * d, 0, cos(a) * d)
		if not _free(p, 3.0) or (absf(p.x) < 9.0 and p.z < -20.0 and p.z > -46.0):
			continue
		var h := rng.randf_range(4.0, 15.0) * (0.55 + d / 110.0)
		if absf(p.x / maxf(-p.z, 1.0)) < 0.34 and p.z < 0.0:
			h *= 0.42                     # (the city shows over these)
		p.y = _ground(p.x, p.z) - h * 0.03
		sets[i % 4].append(MapLand._stand(p, h, rng, 0.2))
	for i in 90:
		var a := rng.randf() * TAU
		var d := rng.randf_range(7.0, 32.0)
		var p := Vector3(sin(a) * d - 1.0, 0, cos(a) * d - 4.0)
		if not _free(p, 0.2):
			continue
		p.y = _ground(p.x, p.z) - 0.02
		sets[i % 4].append(MapLand._stand(p, rng.randf_range(0.3, 1.5), rng, 0.4))
	# What she broke on her way: lying in the furrow and round her nose.
	for i in 120:
		var q := Vector3(rng.randf_range(-6.0, 6.0), 0, rng.randf_range(10.0, 42.0))
		if i % 3 == 0:
			q = Vector3([-2.4, 2.5, -4.7, 4.9][i % 4] + rng.randfn() * 0.8, 0, [-9.2, -9.4, -4.8, -4.4][i % 4] + rng.randfn() * 0.8)
		if absf(q.x) < 1.35 and q.z < 0.0:
			continue
		var p := _to_ship.affine_inverse() * q
		p.y = _ground(p.x, p.z) - 0.03
		sets[i % 4].append(MapLand._stand(p, rng.randf_range(0.18, 0.8), rng, 1.5))
	for k in 4:
		MapLand._many(self, MapLand.crystal_mesh(k), MapLand.crystal_mat("christophsis"), sets[k], true)
	var stones := []
	var kinds: Array = MapLand._pieces("stones")
	for k in kinds:
		stones.append([])
	if not kinds.is_empty():
		for i in 230:
			var a := rng.randf() * TAU
			var d := sqrt(rng.randf()) * 24.0
			var p := Vector3(sin(a) * d - 1.0, 0, cos(a) * d - 4.0)
			var s := rng.randf_range(0.8, 3.0) * (1.0 if _free(p, 0.0) else 0.45)
			p.y = _ground(p.x, p.z) - 0.015 * s
			stones[i % kinds.size()].append(MapLand._stand(p, s, rng, 0.14))
		for k in kinds.size():
			MapLand._many(self, kinds[k], MapLand._clutter_mat("stones", kinds[k], "7f90b4", 1.0), stones[k], false)
	# Chaleydonia, behind it all.
	var city := Node3D.new()
	add_child(city)
	var rows := []
	for i in 26:
		var x := (i - 12.5) * 8.5 + rng.randf_range(-4, 4)
		var mid := exp(-pow(x / 62.0, 2.0))
		rows.append([x, -205.0 + rng.randf_range(-34, 26), rng.randf_range(5, 10), rng.randf_range(16, 34) + 62.0 * mid * rng.randf_range(0.45, 1.0)])
	VetKit.towers(city, rng, -2.0, rows)
	VetKit.weld(city)


# ================================================================ sky, light, haze

func _sky() -> void:
	var sky := VetKit.night(self, env, 0.0, Color("16233c"), false)
	var sm := sky.material_override as ShaderMaterial
	sm.set_shader_parameter("low", Vector3(0.11, 0.17, 0.20))
	sm.set_shader_parameter("high", Vector3(0.018, 0.032, 0.050))
	sm.set_shader_parameter("band", Vector3(0.17, 0.20, 0.13))
	env.fog_enabled = true
	env.fog_light_color = Color("46574a")
	env.fog_density = 0.011
	env.fog_sky_affect = 0.55
	env.ambient_light_color = Color("3c5074")
	env.ambient_light_energy = 0.75
	light = Node3D.new()
	add_child(light)
	var moon := DirectionalLight3D.new()
	moon.light_color = Color("9db8e8")
	moon.light_energy = 0.8
	moon.rotation_degrees = Vector3(-34, -115, 0)
	moon.shadow_enabled = true
	moon.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	moon.directional_shadow_max_distance = 34.0
	moon.shadow_blur = 1.4
	light.add_child(moon)


func _air_() -> void:
	# The bank they come out of, and the one over the city.
	haze = VetHaze.make(self, AABB(Vector3(-30, -0.5, -40), Vector3(56, 17.0, 26)), 560, 8.8, PALE.darkened(0.26), 0.34)
	haze.flow = Vector3(0.12, 0, 0.5)
	haze.heavy = 0.8
	haze.near = Vector2(2.0, 8.0)
	haze.edge = Vector3(5, 7.0, 7)
	far_haze = VetHaze.make(self, AABB(Vector3(-130, -4, -215), Vector3(260, 34, 120)), 150, 46.0, PALE.darkened(0.55), 0.13)
	far_haze.flow = Vector3(0.5, 0, 1.2)
	far_haze.heavy = 0.8
	# Thin rags of it that are here already, low over the ground.
	var rags := VetHaze.make(self, AABB(Vector3(-13, -0.05, -17), Vector3(20, 0.9, 20)), 60, 2.2, PALE.darkened(0.5), 0.05)
	rags.flow = Vector3(0.1, 0, 0.35)
	rags.near = Vector2(0.8, 3.0)
	_bits = [haze, far_haze, rags]
	# Light behind them, in the haze.
	ShipKit.spot(light, Vector3(-4, 7, -22), Vector3(-0.6, 0.6, -6), Color("c9dca8"), 9.0, 38, 34, false)
	haze.lamp(0, Vector3(-3, 3.0, -21), Color("9db184"), 15.0, 0.42)
	# And her own work lamp, high on her flank behind you: whoever comes up to you has a face.
	ShipKit.spot(light, Vector3(3.6, 4.6, 7.2), Vector3(-0.6, 0.9, -1.6), Color("e2e6cc"), 3.4, 40, 22, false)
	# One engine smokes.
	var from: Vector3 = ship.transform * Vector3(3.5, 2.6, 7.6)
	_smoke = VetHaze.make(self, AABB(Vector3(from.x - 0.35, from.y, from.z - 0.35), Vector3(0.7, 9.0, 0.7)), 80, 1.5, Color("0f1114"), 0.4)
	_smoke.flow = Vector3(0, 1.1, 0)
	_smoke.spread = 3.4
	_smoke.edge = Vector3(0, 1.6, 0)
	_smoke.rotation = Vector3(0.10, 0, -0.16)
	_smoke.lamp(0, from + Vector3(0, 0.2, 0), Color("ff7a30"), 2.2, 0.7)
	_bits.append(_smoke)
	var ember := ShipKit.lamp(light, from + Vector3(-0.2, 0.3, 0.6), Color("ff7a34"), 1.6, 5.0, false)
	# (and what shows in the intake once she runs)
	_glow = [ember, ShipKit.lamp(light, ship.transform * (INTAKE + Vector3(0.55, 0.0, 0.0)), Color("8fc4ff"), 0.0, 3.4, false)]


# ================================================================ the shuttle

func _put_ship() -> void:
	ship = AttackShuttle.create()
	ship.name = "Shuttle"
	add_child(ship)
	var b := Basis(Vector3.UP, deg_to_rad(SHIP_YAW)) * Basis(Vector3.RIGHT, deg_to_rad(PITCH)) * Basis(Vector3.BACK, deg_to_rad(ROLL))
	ship.transform = Transform3D(b, SHIP_AT)
	ship.position.y = 0.09 - (b * HINGE).y      # (the sill of her hatch is level with the ground)
	_to_ship = Transform3D(Basis(Vector3.UP, deg_to_rad(SHIP_YAW)), Vector3(SHIP_AT.x, 0, SHIP_AT.z)).affine_inverse()
	AttackShuttle.legs(ship, 0.0)
	AttackShuttle.wings(ship, 1.0)
	AttackShuttle.hatch(ship, 1.0)
	AttackShuttle.part(ship, "Ramp").rotation.x = deg_to_rad(AttackShuttle.RAMP + 16.0 + 3.2)
	# The left wing touched first: it lies broken beside her.
	AttackShuttle.part(ship, "WingL").rotation.z = deg_to_rad(-34.0)
	AttackShuttle.part(ship, "WingTipL").rotation.z = deg_to_rad(-24.0)


func _wreckage() -> void:
	# The intake in her flank, open, and what's stuck in it. (Its z is into her.)
	var hub := Node3D.new()
	hub.name = "Intake"
	ship.add_child(hub)
	hub.position = INTAKE
	hub.rotation_degrees.y = -90
	var steel := VetKit.worn(Color("5a6068"), 0.5, 0.8, 0.35, 0.7, 0.0)
	var dark := VetKit.worn(Color("101317"), 0.5, 0.6, 0.6, 0.3, 0.0)
	var red := VetKit.worn(Color("6e1f1b"), 0.6, 0.8, 0.5, 0.2, 0.0)
	for e in [[[[0.47, -0.02], [0.50, 0.15], [0.56, 0.17], [0.60, 0.13], [0.62, 0.0]], red], [[[0.0, 0.012], [0.475, 0.012]], dark], [[[0.475, 0.015], [0.47, 0.155]], steel]]:
		var r := VetKit.lathe(hub, e[0], e[1], Vector3.ZERO, 40, true)
		r.rotation_degrees.x = -90
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0
		VetKit.box(hub, Vector3(0.05, 0.05, 0.03), Vector3(sin(a) * 0.57, cos(a) * 0.57, -0.16), steel, Vector3(0, 0, -rad_to_deg(a)))
	_fan = Node3D.new()
	_fan.add_to_group("loose")
	hub.add_child(_fan)
	_fan.position.z = -0.075
	for i in 11:
		var arm := Node3D.new()
		_fan.add_child(arm)
		arm.rotation.z = TAU * i / 11.0
		VetKit.box(arm, Vector3(0.13, 0.37, 0.010), Vector3(0, 0.27, 0), steel, Vector3(0, 38, 0))
	var nose := VetKit.lathe(_fan, [[0.0, 0.12], [0.05, 0.10], [0.085, 0.04], [0.095, -0.02]], steel, Vector3.ZERO, 20)
	nose.rotation_degrees.x = -90
	VetKit.weld(_fan)
	_fan.rotation.z = 0.3
	_chunk = Node3D.new()
	add_child(_chunk)
	var c := MeshInstance3D.new()
	c.mesh = _shard()
	c.material_override = MapLand.crystal_mat("christophsis")
	_chunk.add_child(c)
	_chunk.global_transform = Transform3D(hub.global_basis * Basis.from_euler(Vector3(0.7, 0.4, 0.5)), hub.global_transform * Vector3(0.12, 0.16, -0.10))
	# The torch on its box, the tools, a plate taken off her side.
	var things := Node3D.new()
	add_child(things)
	var by := Vector3(1.55, 0, 1.0)
	by.y = _ground(by.x, by.z)
	var box := VetKit.worn(Color("5b3a2c"), 0.6, 0.8, 0.6, 0.3, 0.0)
	VetKit.box(things, Vector3(0.52, 0.24, 0.30), by + Vector3(0, 0.12, 0), box, Vector3(0, 24, 0))
	VetKit.box(things, Vector3(0.54, 0.05, 0.32), by + Vector3(0, 0.235, 0), dark, Vector3(0, 24, 0))
	VetKit.box(things, Vector3(0.18, 0.03, 0.04), by + Vector3(0, 0.29, 0), steel, Vector3(0, 24, 0))
	for e in [[0.5, 0.34, 40.0, 0.26], [0.62, 0.16, 10.0, 0.20], [0.42, 0.55, 75.0, 0.31]]:
		var at: Vector3 = by + Vector3(-float(e[0]), 0, float(e[1]))
		VetKit.box(things, Vector3(0.022, 0.018, float(e[3])), Vector3(at.x, _ground(at.x, at.z) + 0.014, at.z), steel, Vector3(0, e[2], 0))
	var off: Vector3 = _intake() + Vector3(-0.5, 0, 1.3)
	VetKit.box(things, Vector3(0.62, 0.02, 0.44), Vector3(off.x, _ground(off.x, off.z) + 0.05, off.z), VetKit.worn(Color("b9b4a6"), 0.7, 0.9, 0.5, 0.3, 0.0), Vector3(6, 33, 4))
	VetKit.cable(things, [ship.transform * (INTAKE + Vector3(0.1, -0.3, -0.75)), _intake() + Vector3(-0.3, -_intake().y + 0.05, 1.0), Vector3(by.x + 0.5, by.y + 0.04, by.z - 0.6), Vector3(by.x + 0.12, by.y + 0.16, by.z + 0.05)], 0.013)
	VetKit.weld(things)
	_torch(by + Vector3(-0.05, 0.31, -0.04))
	# Her own lamps still work: one in the bay.
	ShipKit.lamp(light, ship.transform * Vector3(0, 2.7, -6.2), Color("ff9a6a"), 0.9, 4.2, false)


## A lump the size of a fist.
func _shard() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var r := RandomNumberGenerator.new()
	r.seed = 3
	var top := []
	var low := []
	for i in 6:
		var a := TAU * i / 6.0
		top.append(Vector3(cos(a), 0, sin(a)) * r.randf_range(0.045, 0.07) + Vector3(0, r.randf_range(0.02, 0.05), 0))
		low.append(Vector3(cos(a), 0, sin(a)) * r.randf_range(0.04, 0.065) - Vector3(0, r.randf_range(0.02, 0.05), 0))
	var a := Vector3(0.01, 0.10, 0.0)
	var b := Vector3(-0.01, -0.09, 0.015)
	for i in 6:
		var j := (i + 1) % 6
		for v in [[top[i], 0.7], [top[j], 0.7], [a, 1.0], [low[i], 0.2], [b, 0.0], [low[j], 0.2], [top[i], 0.7], [low[i], 0.2], [top[j], 0.7], [top[j], 0.7], [low[i], 0.2], [low[j], 0.2]]:
			st.set_color(Color(v[1], 0.6, 0))
			st.add_vertex(v[0])
	st.generate_normals()
	return st.commit()


## Your torch: the only warm light out here.
func _torch(at: Vector3) -> void:
	var n := Node3D.new()
	add_child(n)
	n.position = at
	var to := Vector3(-1.1, 1.0, -3.6)
	n.look_at_from_position(at, to)
	var skin := VetKit.worn(Color("2b3036"), 0.3, 0.6, 0.5, 0.4, 0.0)
	VetKit.rod(n, Vector3(0, 0, 0.12), Vector3(0, 0, -0.05), 0.021, skin)
	VetKit.rod(n, Vector3(0, 0, -0.05), Vector3(0, 0, -0.10), 0.034, skin)
	var glass := VetKit.rod(n, Vector3(0, 0, -0.100), Vector3(0, 0, -0.103), 0.030, VetKit.lit(Color("ffe3b4"), 5.0))
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ray := at + (to - at).normalized() * 0.12
	ShipKit.spot(light, ray, to, Color("ffdfae"), 7.5, 33, 19, true)
	ShipKit.lamp(light, ray + Vector3(0, 0.25, 0.1), Color("ffcf94"), 0.55, 3.2, false)
	VetKit.star(self, ray, 0.55, Color(1.0, 0.82, 0.55) * 0.7, false)


# ================================================================ where, and who

func _intake() -> Vector3:
	return ship.transform * INTAKE


func _marks() -> void:
	var at := func(called: String, x: float, z: float, yaw: float) -> void:
		mark(called, Vector3(x, floor_y(Vector2(x, z)), z), yaw)
	at.call("start", 0.15, 1.7, 182.0)
	at.call("mate", -1.25, 1.05, 176.0)
	at.call("acrid", -2.45, -2.15, 32.0)
	at.call("hex", -1.15, -2.55, 14.0)
	at.call("litmus", 1.45, -2.2, -20.0)
	at.call("creed", 0.25, -3.6, 0.0)
	at.call("lay", 0.25, -2.2, 90.0)
	at.call("hex_near", -1.75, -0.7, 38.0)       # where they stay once they've been up to you
	at.call("litmus_near", 1.62, -0.85, -28.0)
	at.call("haze_acrid", -3.6, -19.0, 6.0)
	at.call("haze_hex", -1.9, -20.5, 3.0)
	at.call("haze_litmus", 0.6, -20.0, 0.0)
	at.call("haze_creed", -0.7, -23.0, 3.0)
	var i := _intake()
	at.call("intake", i.x - 1.0, i.z + 0.07, 88.0)
	at.call("engine", i.x - 0.8, i.z + 0.9, 118.0)
	var ramp: Vector3 = ship.transform * Vector3(0, 1.0, -13.2)
	at.call("ramp", ramp.x, ramp.z, SHIP_YAW + 180.0)
	var bay: Vector3 = ship.transform * Vector3(0.1, 1.0, -5.6)
	at.call("bay", bay.x, bay.z, SHIP_YAW)
	at.call("back", -0.6, -0.4, 172.0)
	start = "start"


func _miasma(id: String) -> TrooperRig:
	var b: Dictionary = Bodygroups.decode(Cast.look_of(id, true).trim_prefix("clone_unassigned:"))
	b.helmet = true
	b.back = "radio"
	b.poncho = true
	b = Bodygroups.comms_rule(b)
	var r := TrooperRig.create(VetMen.TALL, Color.WHITE, "clone_unassigned:" + Bodygroups.encode(b), false)
	r.anim_set = "hub"
	r.anim = "gest/idle_neutral"
	add_child(r)
	r.transform = marks["haze_" + id]
	men[id] = r
	for c in r.get_children():
		if c is PonchoCloth:
			(c as PonchoCloth).wind = Vector3(0.35, 0, 0.7)
	return r


func _people() -> void:
	var gaits := {"acrid": ["heavy", 1.10], "hex": ["easy", 1.16], "litmus": ["bounce", 1.12], "creed": ["carry", 0.98]}
	var stands := {"acrid": "walk/belt", "hex": "gest/idle_happy2", "litmus": "gest/idle_neutral", "creed": "gest/idle_neutral"}
	for id: String in MIASMA:
		var m := VetFieldsMan.new(_miasma(id), floor_y)
		m.gait = gaits[id][0]
		m.pace = gaits[id][1]
		m.stand = stands[id]
		m.careful = true
		crew[id] = m
	var mate := person("mate", "mate", {"pack": true, "gun": true, "flour": 0.5})
	mate.anim = "gest/idle_neutral"
	crew.mate = VetFieldsMan.new(mate, floor_y)
	crew.mate.pace = 1.0
	crew.mate.careful = true
	crew.mate.play("gest/idle_neutral", 0.0)
	mate.slung = 1.0
	# The one who stayed in the lift, in Creed's arms.
	lost = VetMen.make(self, "lost", {"flour": 0.6})
	lost.anim = "life/sleeping"
	lost.hinged = {"l": true, "r": true}
	men["lost"] = lost
	crew.creed.over = _creed_holds
	_borne = "creed"
	crew.creed.hand("r", _under_back, 0.01)
	crew.creed.hand("l", _under_knees, 0.01)
	# And the pilot, in the back of her.
	var p := VetMen.make(self, "pilot", {"flour": 0.0})
	p.anim = "life/sleeping"
	p.transform = ship.transform * Transform3D(Basis.IDENTITY, Vector3(-0.55, 0.98, -4.9))
	p.set_meta("still", true)
	men["pilot"] = p
	for r: TrooperRig in men.values():
		_thin_shadow(r, r == p)


## What throws no shadow of its own: what lies under his plates or his cloth,
## and the thin things. (Seven men are a lot of triangles to draw twice more.)
func _thin_shadow(r: TrooperRig, none := false) -> void:
	for x in r.find_children("*", "MeshInstance3D", true, false):
		var n := String(x.name)
		if none or n.begins_with("body_smd") or n.begins_with("radio_hoses") or n.begins_with("poncho_scarf") or n.contains("visor") \
				or (n.begins_with("radio_pack") and men.values().has(r) and r.outfit.contains("poncho=1")):
			(x as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _cams() -> void:
	var all := AABB(Vector3(-14, -2, -30), Vector3(20, 8, 46))
	camera("haze", Vector3(0.35, 1.38, 3.9), Vector3(-0.55, 1.22, -5.0), 42, null)
	camera("wide", Vector3(-6.6, 2.7, 4.6), Vector3(0.6, 0.9, -2.6), 58, all)
	camera("beside", Vector3(2.05, 1.55, -0.35), Vector3(-0.35, 1.32, 1.25), 52, null)     # (you and whoever is with you, from the side)
	camera("engine", _intake() + Vector3(-2.5, 0.75, 1.9), _intake() + Vector3(-0.45, -0.25, 0.0), 50, null)
	camera("lift", Vector3(-1.0, 1.30, 0.75), Vector3(0.28, 0.62, -2.2), 40, null)
	camera("hatch", ship.transform * Vector3(3.4, 3.6, -14.8), ship.transform * Vector3(-0.2, 1.4, -9.8), 58, AABB(Vector3(2.4, -2, 4.4), Vector3(9, 6, 10)))
	camera("laid", ship.transform * Vector3(-0.50, 2.70, -7.5), ship.transform * Vector3(0.10, 1.20, -4.9), 60, null)
	camera("bay", ship.transform * Vector3(0.72, 3.0, -3.1), ship.transform * Vector3(-0.25, 1.4, -8.2), 72, AABB(ship.transform * Vector3(0, 1, -6.0) - Vector3(1.6, 1.5, 3.3), Vector3(3.2, 4, 6.6)))


func _solids() -> void:
	for w in [[Vector2(-1, 0), 9.0], [Vector2(0, -1), 14.5], [Vector2(0, 1), 12.5], [Vector2(1, 0), 11.5]]:
		walls.append(w)
	var put := func(x0: float, x1: float, z0: float, z1: float) -> void:
		solid(ship.transform * Vector3((x0 + x1) * 0.5, 0, (z0 + z1) * 0.5) * Vector3(1, 0, 1), Vector3(x1 - x0, 1, z1 - z0), SHIP_YAW)
	put.call(-5.3, 5.3, -2.75, 9.2)
	put.call(3.6, 5.9, -3.7, 9.2)
	put.call(4.6, 5.0, -5.2, -3.6)
	put.call(1.05, 2.6, -9.9, -2.7)
	put.call(-2.6, -1.05, -9.9, -2.7)
	put.call(-14.0, -2.6, -4.0, 9.0)
	post(Vector3(1.55, 0, 1.0), 0.34)


# ================================================================ every frame

func tick(delta: float) -> void:
	super(delta)
	if delta <= 0.0:
		for h: VetHaze in _bits:
			h.tick(0.0)
		return
	_t += delta
	for h: VetHaze in _bits:
		h.tick(delta)
	_with_stage()
	for m: VetFieldsMan in crew.values():
		m.tick(delta)
	if _borne == "pair":
		_between(delta)
	_still()
	ticked.emit(delta)
	if _borne == "":
		_pose_lost(delta)
	_engine(delta)


## The scene player that shows this place (none in a test).
func _stage() -> LiveStage:
	return get_parent().get_parent() as LiveStage if get_parent() != null else null


var _met := false
var _own := {}                           # who is this place's own just now

## The scene player's men have boots and a back of their own: the same ones go
## on here. Whoever a cue has isn't given another way of standing meanwhile;
## where he looks is still the story's, unless the cue has him look at something.
func _with_stage() -> void:
	var stage := _stage()
	if stage == null:
		return
	if not _met:
		_met = true
		for id in ["lost", "pilot"]:
			var lies: LiveMan = stage.men.get(id)
			if lies != null:
				lies.free = true
				if lies.body != null:
					lies.body.queue_free()
					lies.body = null
		for id: String in crew:
			_share(id, stage.men.get(id))
	for id: String in _own:
		var lm: LiveMan = stage.men.get(id)
		if lm == null:
			continue
		lm.stood = maxf(lm.stood, 2.5)
		lm.yaw = lm.rig.rotation.y
		if not _eyes.has(id):
			lm._mind(0.0)
			(crew[id] as VetFieldsMan).look(lm.looks)


func _share(id: String, lm: LiveMan) -> void:
	if lm == null or lm.body == null:
		return
	var m: VetFieldsMan = crew[id]
	m.body = lm.body
	m.body.after = m._after


var _eyes := {}

## A cue has him, or has done with him.
func _mine(id: String, yes: bool) -> void:
	var m: VetFieldsMan = crew[id]
	if yes:
		_own[id] = true
	else:
		_own.erase(id)
		_eyes.erase(id)
	var stage := _stage()
	var lm: LiveMan = stage.men.get(id) if stage != null else null
	if lm == null:
		return
	if yes and lm.body != null:
		m.body = lm.body
		m.body.after = m._after
		m.body.upright = true
		m.body.loose = true
		lm.body = null
		if lm.rig.flow != null:
			lm.rig.flow.minds = false
	elif not yes and lm.body == null and is_instance_valid(m.body):
		lm.body = m.body
		lm.yaw = lm.rig.rotation.y
		lm.clip = lm.rig.playing()
		lm.stood = maxf(lm.stood, 4.0)


func _look_at(id: String, p: Vector3) -> void:
	_eyes[id] = true
	(crew[id] as VetFieldsMan).look(p)


func _look_free(id: String) -> void:
	_eyes.erase(id)
	(crew[id] as VetFieldsMan).look(Vector3.INF)


## Those who don't move any more.
func _still() -> void:
	for id in ["pilot", "lost"]:
		var r: TrooperRig = men[id]
		if r._player != null and r._player.active and r._player.speed_scale != 0.0:
			r.play_anim("life/sleeping", 0.0, 0.5)
			r._player.speed_scale = 0.0
		elif id == "lost" and _lie.is_empty() and r._player != null:
			_learn_lost()


func _engine(delta: float) -> void:
	_fan_v = move_toward(_fan_v, _runs * 26.0, delta * 7.0)
	_fan.rotation.z += _fan_v * delta
	(_glow[0] as OmniLight3D).light_energy = (1.3 + 0.5 * sin(_t * 11.0) * sin(_t * 7.3)) * (1.0 - 0.7 * _runs)
	# (a boot against her side: all of it shivers a little, and is still again)
	_jolt = maxf(0.0, _jolt - delta * 3.4)
	_fan.position = Vector3(sin(_t * 91.0), cos(_t * 77.0), 0) * 0.006 * _jolt * _jolt + Vector3(0, 0, -0.075)
	if _glow.size() > 1:
		(_glow[1] as OmniLight3D).light_energy = 1.5 * smoothstep(3.0, 24.0, _fan_v) * (1.0 + 0.08 * sin(_t * 31.0))


# ================================================================ the one who stayed in the lift

## The middle of what holds him: between his shoulder blades and his knees, in
## his own space as he lies on his back, his head at +z.
const MIDDLE := Vector3(0.0, 0.20, 0.13)

func _learn_lost() -> void:
	var sk := lost.skeleton()
	for i in sk.get_bone_count():
		_lie[i] = sk.get_bone_pose_rotation(i)
	lost.set_process(false)
	lost._player.active = false


## All of him, by how much of him still hangs. Called after whoever carries him
## has moved, or by himself.
func _pose_lost(delta: float) -> void:
	if _lie.is_empty():
		return
	var sk := lost.skeleton()
	for i: int in _lie:
		sk.set_bone_pose_rotation(i, _lie[i])
	var legs := float(_limp.legs)
	var back := float(_limp.back)
	var head := float(_limp.head)
	lost.nudge("l_thigh", -46.0 * legs)
	lost.nudge("r_thigh", -38.0 * legs, 0.0, 0.0)
	lost.nudge("l_calf", 74.0 * legs)
	lost.nudge("r_calf", 66.0 * legs)
	lost.nudge("chest", -7.0 * back)
	lost.nudge("head", -14.0 * head + _tip.x, _tip.y, _tip.z + 10.0 * head)
	# The arm on the far side hangs, and swings with his steps.
	var arm := float(_limp.arm)
	var b := lost.global_basis.orthonormalized()
	var up := lost.bone_pos("r_upper")
	var push := (up - _swing_at) / maxf(delta, 0.001)
	_swing_at = up
	push = push.limit_length(3.0)
	var g := global_basis.inverse() * push
	_swing_v += (-Vector2(g.x, g.z) * 3.2 - _swing * 30.0 - _swing_v * 2.2) * minf(delta, 0.05)
	_swing += _swing_v * minf(delta, 0.05)
	_swing = _swing.limit_length(0.22)
	# (in the bay there's a wall beside him: along him, then)
	var in_bay := smoothstep(HINGE.z - 0.6, HINGE.z + 0.6, (_to_ship * up).z) if _borne != "creed" and absf((_to_ship * up).x) < 1.2 else 0.0
	# (and once his shoulder is near the ground, the hand lies further out)
	var ground := floor_y(Vector2(up.x, up.z)) + 0.09
	var drop := clampf(up.y - ground, 0.05, 0.44)
	var hangs := up + Vector3(_swing.x, -drop, _swing.y) + _flat(b.x * (1.0 - 0.95 * in_bay) - b.z * maxf(0.9 * (1.0 - drop / 0.44), in_bay)) * sqrt(maxf(0.0, 0.56 * 0.56 - drop * drop))
	var lies := lost.global_transform * Vector3(lerpf(0.33, 0.26, in_bay), 0.085, 0.02)
	var down := clampf(drop / 0.44, 0.0, 1.0)
	_lay_lost("r", lies.lerp(hangs, arm), _way(-b.z, _way(b.x, Vector3.DOWN, down), arm), _way(-b.y, _way(-b.y, -b.x, down), arm), Vector3(0.35, -0.6, 0.0).lerp(Vector3(-0.2, -0.2, 0.6), arm * down), 0.35)
	# The other one lies on him.
	_lay_lost("l", lost.bone_moved("chest") * Vector3(0.02, 1.13, 0.19), (b.x - b.z * 0.25).normalized(), -b.y, Vector3(0.7, -0.2, 0.0), 0.3)


func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0, v.z).normalized()


func _lay_lost(s: String, at: Vector3, fingers: Vector3, palm: Vector3, elbow: Vector3, grip: float) -> void:
	var can: Array = VetFieldsMan.Wrist.within(lost, s, [at, fingers, palm, grip, elbow])
	lost.lay_hand(s, can[0], can[1], can[2], can[4], can[3])


var _swing_at := Vector3.ZERO

func _way(a: Vector3, b: Vector3, k: float) -> Vector3:
	return a.normalized().slerp(b.normalized(), k) if absf(a.normalized().dot(b.normalized())) < 0.98 else a.lerp(b, k).normalized()


## Creed, once he's posed for this frame: the other one goes where his chest
## takes him, and his hands go under him.
func _creed_holds(delta: float) -> void:
	if _borne != "creed" or _lie.is_empty():
		return
	var r: TrooperRig = men.creed
	var c := r.chest().origin
	var want := Vector3(0.02, c.y - 0.13, maxf(0.38, c.z + 0.33))
	if _at == Vector3.ZERO:
		_at = want
	var dt := minf(delta, 0.04)
	_at_v += ((want - _at) * 420.0 - _at_v * 34.0) * dt
	_at += _at_v * dt
	var lean := Basis(Vector3.UP, -PI / 2) * Basis(Vector3.RIGHT, deg_to_rad(-13.0))
	var held := r.global_transform.orthonormalized() * Transform3D(lean, _at) * Transform3D(Basis.IDENTITY, -MIDDLE)
	var k := TrooperRig.ease(_down)
	var now := held.interpolate_with(_ground_at, k)
	lost.global_transform = now
	_pose_lost(delta)


## Where Creed's hands go: under his shoulder blades, and under his knees.
func _under_back() -> Array:
	var r: TrooperRig = men.creed
	var t := lost.global_transform
	var b := t.basis.orthonormalized()
	var z := r.global_basis.z.normalized()
	return [t * Vector3(lerpf(0.05, -0.08, TrooperRig.ease(_down)), lerpf(0.02, 0.05, _down), 0.38), (z + b.z * 0.25 + Vector3.UP * 0.15).normalized(), Vector3.UP, Vector3(-0.7, -0.75, -0.2), 0.45]


func _under_knees() -> Array:
	var r: TrooperRig = men.creed
	var knees := (lost.bone_pos("l_calf") + lost.bone_pos("r_calf")) * 0.5
	var z := r.global_basis.z.normalized()
	var under := lost.global_basis.y.normalized() * -0.055 + Vector3.DOWN * 0.035
	return [knees + under + z * 0.05, (z + Vector3.UP * 0.25).normalized(), Vector3.UP, Vector3(0.7, -0.75, -0.2), 0.45]


# ================================================================ cues

func cue(what: String, args := []) -> bool:
	if super(what, args):
		return true
	match what:
		"come": _come()
		"tap": _tap()
		"scrape": _scrape()
		"lay": _lay()
		"kick": _kick()
		"engine": _start()
		"leave": _leave()
		"bear": _bear()
		_: return false
	return true


## So many seconds of the place's own time.
func _secs(t: float) -> void:
	while t > 0.0:
		t -= await ticked


## fn.call(0 to 1) over so many seconds.
func _during(secs: float, fn: Callable) -> void:
	var t := 0.0
	while t < secs:
		t += await ticked
		fn.call(clampf(t / secs, 0.0, 1.0))


func _come() -> void:
	for id: String in MIASMA:
		var m: VetFieldsMan = crew[id]
		var to: Transform3D = marks[id]
		_mine(id, true)
		m.go([to.origin], to.basis.get_euler().y)
	while MIASMA.any(func(id): return crew[id].busy()):
		await ticked
	for id: String in ["acrid", "hex", "litmus"]:
		_mine(id, false)
	done.emit("come")


## Up to somebody, wherever he is by the time he gets there. near: how far from
## him he stops, side: how far to the other one's left.
func _up_to(id: String, whom: Callable, near: float, side := 0.0) -> void:
	var m: VetFieldsMan = crew[id]
	for i in 3:
		var w: Transform3D = whom.call()
		var f := Vector3(w.basis.z.x, 0, w.basis.z.z).normalized()
		var to := w.origin + f * near + f.cross(Vector3.UP) * -side
		if Vector2(to.x - m.at().x, to.z - m.at().z).length() < (0.10 if i == 0 else 0.30):
			break
		var d := w.origin - to
		m.go([to], atan2(d.x, d.z))
		while m.busy():
			await ticked
	var now := (whom.call() as Transform3D).origin - m.at()
	if absf(angle_difference(m.yaw, atan2(now.x, now.z))) > 0.12:
		m.face(atan2(now.x, now.z))
		while m.busy():
			await ticked


## Where you stand, and which way you look (+z).
func _you_stand() -> Transform3D:
	var e := _you()
	return Transform3D(Basis(Vector3.UP, atan2(-e.basis.z.x, -e.basis.z.z)), Vector3(e.origin.x, floor_y(Vector2(e.origin.x, e.origin.z)), e.origin.z))


## Two knocks with the flat of his fingers on somebody's helmet. top: the spot,
## each frame. hit: what happens at each.
func _knock(m: VetFieldsMan, top: Callable, hit: Callable) -> void:
	var up := [0.0]
	var at := func() -> Array:
		var t: Vector3 = top.call()
		var back := (m.at() - t) * Vector3(1, 0, 1)
		back = back.normalized()
		var tilt := deg_to_rad(4.0 + 26.0 * float(up[0]))
		var lies := (-back * cos(tilt) + Vector3.UP * sin(tilt)).normalized()
		return [t + back * 0.075 + Vector3.UP * (0.012 + 0.085 * float(up[0])), lies, (Vector3.DOWN * cos(tilt) - back * sin(tilt)).normalized(), Vector3(-0.75, -0.55, 0.1), 0.12]
	up[0] = 1.0
	m.hand("r", at, 1.15, Vector3(0, 0.0, 0.03))
	await _secs(1.2)
	for i in 2:
		await _during(0.13, func(u: float) -> void: up[0] = 1.0 - u * u)
		hit.call()
		await _during(0.20, func(u: float) -> void: up[0] = 0.8 * TrooperRig.ease(u))
		await _secs(0.05)
	await _secs(0.15)
	m.let_go("r", 1.0)


## Hex, for luck: the one with the shaking rifle first, then you.
func _tap() -> void:
	var h: VetFieldsMan = crew.hex
	var mate: VetFieldsMan = crew.mate
	_mine("hex", true)
	var crown := func() -> Vector3: return mate.rig.bone_moved("head") * Vector3(0.0, 1.862, 0.050)
	_look_at("hex", mate.at() + Vector3(0, 1.62, 0))
	await _up_to("hex", func() -> Transform3D: return mate.rig.transform, 0.66, -0.10)
	await _knock(h, crown, func() -> void:
		Sfx.play_at("hit_armour_2", mate.rig, -21.0)
		mate.turn_bone("head", Vector3(5, 0, 0), 0.07)
		_later(0.09, func() -> void: mate.turn_bone("head", Vector3.ZERO, 0.24)))
	await _secs(0.55)
	_look_at("hex", _you().origin)
	await _up_to("hex", _you_stand, 0.74, 0.12)
	_look_at("hex", _you().origin)
	var over_eyes := func() -> Vector3:
		var e := _you()
		var f := Vector3(-e.basis.z.x, 0, -e.basis.z.z).normalized()
		return e.origin + f * 0.085 + Vector3(0, 0.135, 0)
	await _knock(h, over_eyes, func() -> void:
		Sfx.play_at("hit_armour_3", h.rig, -17.0)
		var stage := _stage()
		if stage != null:
			stage.shake(2.2, 0.22))
	done.emit("tap")
	await _secs(1.1)
	_look_free("hex")
	var to: Transform3D = marks.hex_near
	h.go([to.origin], to.basis.get_euler().y)
	while h.busy():
		await ticked
	_mine("hex", false)


func _later(secs: float, fn: Callable) -> void:
	await _secs(secs)
	fn.call()


# ---------------------------------------------------------------- Litmus and his jar

var _jar: Node3D
var _dust: Node3D
var _blade: Node3D

func _make_jar() -> void:
	var rig: TrooperRig = men.litmus
	_jar = Node3D.new()
	var n := Node3D.new()
	_jar.add_child(n)
	n.rotation.z = -PI / 2                 # (its lid on the side of his thumb)
	n.position.y = 0.030
	var glass := VetKit.glass(0.16, Color(0.80, 0.92, 0.95))
	VetKit.lathe(n, [[0.0, -0.040], [0.027, -0.040], [0.030, -0.036], [0.030, 0.026], [0.024, 0.036], [0.024, 0.046]], glass, Vector3.ZERO, 18, true)
	VetKit.lathe(n, [[0.0255, 0.040], [0.0265, 0.043], [0.0255, 0.046]], VetKit.worn(Color("8a8f94"), 0.3, 0.6, 0.4, 0.6, 0.0), Vector3.ZERO, 18, true)
	_dust = VetKit.lathe(n, [[0.0, 0.0], [0.0265, 0.0], [0.0265, 0.022], [0.012, 0.027], [0.0, 0.028]], VetKit.worn(Color("d9d6c0"), 0.2, 0.4, 0.95, 0.0, 0.0), Vector3(0, -0.038, 0), 18)
	_dust.scale = Vector3(1, 0.05, 1)
	rig.hand_prop(_jar, "l", 0.0)
	_blade = Node3D.new()
	var steel := VetKit.worn(Color("a9afb4"), 0.3, 0.5, 0.3, 0.8, 0.0)
	VetKit.box(_blade, Vector3(0.016, 0.0014, 0.070), Vector3(0.012, 0.020, 0.105), steel)
	VetKit.box(_blade, Vector3(0.013, 0.010, 0.095), Vector3(0.012, 0.020, 0.022), VetKit.worn(Color("2b3036"), 0.3, 0.6, 0.6, 0.1, 0.0))
	rig.hand_prop(_blade, "r", 0.0)
	_jar.visible = false
	_blade.visible = false


## He's already at your shoulder plate with it.
func _scrape() -> void:
	var m: VetFieldsMan = crew.litmus
	_mine("litmus", true)
	if _jar == null:
		_make_jar()
	_look_at("litmus", _you().origin + Vector3(0, -0.2, 0))
	# (out of his pocket as he comes)
	var mine := func(p: Vector3) -> Vector3: return m.rig.global_transform.orthonormalized() * p
	var way := func(p: Vector3) -> Vector3: return (m.rig.global_basis.orthonormalized() * p).normalized()
	m.hand("l", func() -> Array: return [mine.call(Vector3(0.17, 1.0, 0.10)), way.call(Vector3(-0.35, -0.55, 0.75)), way.call(Vector3(-0.9, 0.1, -0.35)), Vector3(0.6, -0.6, -0.5), 0.6], 0.55)
	m.hand("r", func() -> Array: return [mine.call(Vector3(-0.17, 1.0, 0.10)), way.call(Vector3(0.35, -0.55, 0.75)), way.call(Vector3(0.9, 0.1, -0.35)), Vector3(-0.6, -0.6, -0.5), 0.6], 0.6)
	_later(0.55, func() -> void:
		_jar.visible = true
		_blade.visible = true
		m.hand("l", func() -> Array: return [mine.call(Vector3(0.10, 1.17, 0.31)), way.call(Vector3(-0.72, 0.10, 0.60)), way.call(Vector3(-0.55, 0.05, -0.80)), Vector3(0.6, -0.8, -0.2), 0.62], 0.7)
		m.hand("r", func() -> Array: return [mine.call(Vector3(-0.13, 1.13, 0.30)), way.call(Vector3(0.45, 0.25, 0.85)), way.call(Vector3(0.75, -0.55, -0.20)), Vector3(-0.6, -0.8, -0.2), 0.62], 0.7))
	await _up_to("litmus", _you_stand, 0.78, -0.27)
	# The edge of the plate on your right shoulder, as your own eyes have it.
	var plate := func() -> Transform3D:
		var y := _you_stand()
		return Transform3D(y.basis, y.origin + Vector3(0, _you().origin.y - y.origin.y, 0)) * Transform3D(Basis.IDENTITY, Vector3(-0.215, -0.205, 0.235))
	var stroke := [0.0]
	var to_you := func() -> Vector3: return (_you_stand().origin - m.at()).normalized()
	m.bow(9.0, 0.8)
	m.hand("l", func() -> Array:
		var p: Transform3D = plate.call()
		return [p.origin + p.basis * Vector3(-0.012, -0.082, 0.055), way.call(Vector3(-0.62, 0.14, 0.77)), way.call(Vector3(-0.76, 0.08, -0.62)), Vector3(0.6, -0.85, -0.1), 0.62], 0.7)
	m.hand("r", func() -> Array:
		var p: Transform3D = plate.call()
		var k := float(stroke[0])
		var fwd: Vector3 = to_you.call()
		return [p.origin + p.basis * Vector3(-0.055 + 0.012 * k, 0.045 - 0.050 * k, 0.110), (fwd * 0.62 + p.basis.x * 0.55 + Vector3.DOWN * 0.55).normalized(), (p.basis.x * 0.35 + Vector3.DOWN * 0.80 - fwd * 0.30).normalized(), Vector3(-0.8, -0.35, 0.0), 0.6], 0.75)
	await _secs(0.8)
	for i in 4:
		Sfx.play_at("broom_sweep_%d" % (1 + i % 3), m.rig, -21.0)
		await _during(0.30, func(u: float) -> void:
			stroke[0] = TrooperRig.ease(u)
			_dust.scale.y = maxf(_dust.scale.y, 0.05 + 0.24 * (i + u)))
		await _during(0.20, func(u: float) -> void: stroke[0] = 1.0 - TrooperRig.ease(u))
	done.emit("scrape")
	# He holds it up between you, and has eyes for nothing else.
	m.bow(0.0, 0.9)
	var held := func() -> Vector3: return mine.call(Vector3(0.05, 1.42, 0.36))
	m.hand("l", func() -> Array: return [held.call(), way.call(Vector3(-0.55, 0.45, 0.70)), way.call(Vector3(-0.70, 0.10, -0.70)), Vector3(0.7, -0.8, 0.0), 0.62], 0.9)
	m.hand("r", func() -> Array: return [mine.call(Vector3(-0.16, 1.05, 0.26)), way.call(Vector3(0.55, 0.10, 0.80)), way.call(Vector3(0.75, -0.45, -0.35)), Vector3(-0.6, -0.8, -0.2), 0.62], 0.9)
	_look_at("litmus", held.call())
	await _secs(2.6)
	_look_free("litmus")
	await _secs(1.2)
	var to: Transform3D = marks.litmus_near
	m.hand("l", func() -> Array: return [mine.call(Vector3(0.10, 1.14, 0.30)), way.call(Vector3(-0.72, 0.10, 0.60)), way.call(Vector3(-0.55, 0.05, -0.80)), Vector3(0.6, -0.8, -0.2), 0.62], 0.9)
	m.go([to.origin], to.basis.get_euler().y)
	await _secs(0.4)
	_blade.visible = false                  # (in his belt again)
	m.let_go("r", 0.7)
	while m.busy():
		await ticked
	_mine("litmus", false)


const PICKS := "rescue/pick_up"          # down on his heels, his hands at the ground: from here to standing
const PICK_LOW := 0.85
const PICK_UP := 2.2

func _lay() -> void:
	var c: VetFieldsMan = crew.creed
	_mine("creed", true)
	var lie: Transform3D = marks.lay
	var spot := lie.origin
	# Up to the place, and down on his heels with him.
	c.go([spot + Vector3(0, 0, -0.56)], 0.0)
	while c.busy():
		await ticked
	await _secs(0.35)
	_ground_at = _laid(spot)
	_look_at("creed", spot + Vector3(-0.35, 0.1, 0.45))
	c.rig.play_part(PICKS, PICK_LOW, PICK_UP, 0.5, -0.52)
	c.bow(48.0, 2.8)
	await _during(3.0, func(u: float) -> void:
		_down = clampf((u - 0.18) / 0.74, 0.0, 1.0)
		_limp.legs = 1.0 - TrooperRig.ease(u, 0.50, 0.97)
		_limp.back = 1.0 - TrooperRig.ease(u, 0.45, 0.95)
		_limp.head = 1.0 - TrooperRig.ease(u, 0.62, 1.0)
		_limp.arm = 1.0 - TrooperRig.ease(u, 0.55, 0.92))
	_borne = ""
	Sfx.play_at("armour_move_1", lost, -10.0)
	# His hands out from under him, round to his head; then his helmet, straight.
	c.hand("l", _on_chest, 1.3, Vector3(0, 0.14, -0.10))
	await _secs(0.2)
	c.face(-0.38)
	c.bow(52.0, 1.4)
	c.hand("r", _by_helmet.bind("r"), 1.3, Vector3(0, 0.12, -0.10))
	await _secs(1.55)
	var was := _tip
	Sfx.play_at("armour_move_2", lost, -12.0)
	await _during(1.3, func(u: float) -> void: _tip = was * (1.0 - TrooperRig.ease(u)))
	await _secs(1.5)
	c.let_go("r", 1.2)
	await _secs(0.25)
	c.let_go("l", 1.2)
	c.bow(0.0, 1.7)
	_look_at("creed", _you().origin)
	c.play("gest/idle_neutral", 1.5)
	await _secs(1.9)
	_mine("creed", false)
	done.emit("lay")


## How he lies on the ground, the middle of him at that spot.
func _laid(spot: Vector3) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, -PI / 2), spot) * Transform3D(Basis.IDENTITY, -MIDDLE * Vector3(1, 0, 1))


func _by_helmet(s: String) -> Array:
	var h := lost.bone_moved("head")
	var side := 1.0 if s == "r" else -1.0          # (he kneels at his left: his right hand is nearer the crown)
	var b := h.basis.orthonormalized()
	var at := h * Vector3(0.0, 1.66, 0.02)
	var across: Vector3 = b.x * side
	return [at + across * 0.128 + b.z * 0.02, (b.y * 0.55 + -b.z * 0.4 + across * 0.05).normalized(), -across, Vector3(-0.7 if s == "r" else 0.7, -0.4, -0.2), 0.3]


func _on_chest() -> Array:
	var h := lost.bone_moved("chest")
	var b := h.basis.orthonormalized()
	return [h * Vector3(0.04, 1.27, 0.19), (-b.x + b.y * 0.55).normalized(), -b.z, Vector3(0.8, -0.3, -0.3), 0.2]


## Where your head is and which way you look: the camera, if it's a man's eyes
## near here; else the place you begin at.
func _you() -> Transform3D:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam != null:
		var p := global_transform.affine_inverse() * cam.global_transform
		var up := p.origin.y - floor_y(Vector2(p.origin.x, p.origin.z))
		if up > 1.1 and up < 1.95 and Vector2(p.origin.x, p.origin.z).distance_to(Vector2(marks.start.origin.x, marks.start.origin.z)) < 6.0 and _eyes_ok(p.origin):
			return p
	var m: Transform3D = marks.start
	return Transform3D(Basis(Vector3.UP, mark_yaw("start")), m.origin + Vector3(0, HubWalk.EYE, 0))


## (a corner camera at a man's height is nobody's eyes)
func _eyes_ok(at: Vector3) -> bool:
	for c in cams.values():
		if (c.at as Vector3).distance_to(at) < 0.25:
			return false
	return true


## Acrid mends it: his boot, twice.
func _kick() -> void:
	var m: VetFieldsMan = crew.acrid
	_mine("acrid", true)
	var at: Transform3D = marks.intake
	if m.at().distance_to(at.origin) > 0.12 or absf(angle_difference(m.yaw, at.basis.get_euler().y)) > 0.15:
		m.go([at.origin], at.basis.get_euler().y)
		while m.busy():
			await ticked
	_look_at("acrid", _intake())
	await _secs(0.7)
	for i in 2:
		m.play("rescue/kick_door", 0.22, 0.0, 1.08)
		if m.body != null and is_instance_valid(m.body):
			m.body.upright = false
		await _secs(0.36)
		_afloor(m, true)
		await _secs(0.38)
		Sfx.play_at("hull_hit_%d" % (1 + i), _fan, -9.0)
		Sfx.play_at("hit_metal_%d" % (2 + i), _fan, -8.0)
		_jolt = 1.0
		if i == 1:
			_fall()
		await _secs(0.42)
		_afloor(m, false)
		await _secs(0.52)
	if m.body != null and is_instance_valid(m.body):
		m.body.upright = true
	m.play(m.stand, 0.5)
	_look_at("acrid", _chunk.position)
	await _secs(1.1)
	_look_free("acrid")
	_mine("acrid", false)
	done.emit("kick")


func _afloor(m: VetFieldsMan, yes: bool) -> void:
	if m.body != null and is_instance_valid(m.body):
		m.body.afloor = yes


## The piece that was stuck in it: out over the lip, down, and it lies there.
func _fall() -> void:
	var v := Vector3(-1.15, 0.35, 0.55)
	var spin := Vector3(2.0, -5.0, 7.0)
	_chunk.position += Vector3(-0.12, 0.0, 0.0)
	var hits := 0
	var t := 0.0
	while t < 4.0:
		var d: float = await ticked
		t += d
		v.y -= 9.8 * d
		_chunk.position += v * d
		_chunk.basis = Basis(spin.normalized(), spin.length() * d) * _chunk.basis
		var low := _ground(_chunk.position.x, _chunk.position.z) + 0.05
		if _chunk.position.y < low:
			_chunk.position.y = low
			if v.y < -0.5:
				Sfx.play_at("hit_ground_%d" % (1 + hits), _chunk, -12.0 - hits * 6.0)
			hits += 1
			v = Vector3(v.x * 0.55, -v.y * 0.32 if v.y < -0.5 else 0.0, v.z * 0.55)
			spin *= 0.5
			if v.length() < 0.12:
				return


## It catches: a cough, another, and then it runs.
func _start() -> void:
	Sfx.play_at("shuttle_start", _fan, -4.0)
	_runs = 0.18
	await _secs(0.5)
	_runs = 0.05
	await _secs(0.35)
	_runs = 1.0
	await _secs(2.2)
	done.emit("engine")
	Sfx.loop_at("engine_deep", _fan, -16.0, 6.0, 40.0)


## Back into it: Acrid in front, the other three one step behind him.
func _leave() -> void:
	var a: Transform3D = marks.haze_acrid
	var goal := Vector3(-1.6, 0, a.origin.z - 3.0)
	var paces := {"acrid": 1.14, "hex": 1.14, "creed": 1.12, "litmus": 1.15}
	for id: String in MIASMA:
		_look_free(id)
		_mine(id, true)
		(crew[id] as VetFieldsMan).pace = paces[id]
	crew.creed.gait = "tired"
	crew.creed.gait = "plain"
	var lead: VetFieldsMan = crew.acrid
	lead.go([Vector3(-0.3, 0, -8.2), goal])
	var step := {"hex": Vector2(-1.35, 1.15), "creed": Vector2(0.10, 1.45), "litmus": Vector2(1.45, 1.05)}
	for id: String in ["creed", "hex", "litmus"]:
		var by: Vector2 = step[id]
		_later(rng.randf_range(0.5, 1.6), func() -> void:
			var m: VetFieldsMan = crew[id]
			# (nobody walks beside him: whoever is ahead waits for him to pass)
			while lead.at().z > m.at().z - 0.9 and lead.busy():
				await ticked
			m.go([Vector3(-0.3 + by.x, 0, -8.2 + by.y), goal + Vector3(by.x, 0, by.y)]))
	while lead.busy() and lead.at().z > -15.5:
		await ticked
	done.emit("leave")


# ---------------------------------------------------------------- the two of you carry him in

const APART := {"pits": 0.44, "legs": 0.44}    # from who carries to where his hands are on him
var _lifted := 0.0
var _cut_to := ""

func _bear() -> void:
	var stage := _stage()
	var you := _your_man()
	var mate: VetFieldsMan = crew.mate
	_mine("mate", true)
	_mine("you", true)
	if _borne == "creed":                  # (nobody has laid him down: a test)
		(crew.creed as VetFieldsMan).let_go("l", 0.1)
		(crew.creed as VetFieldsMan).let_go("r", 0.1)
		_borne = ""
		_ground_at = _laid((marks.lay as Transform3D).origin)
		lost.global_transform = _ground_at
		for k in _limp:
			_limp[k] = 0.0
		_tip = Vector3.ZERO
	var was: String = stage.view if stage != null else ""
	mate.gait = "plain"
	you.gait = "plain"
	# One at his head, one at his feet, and down to him.
	var b := _ground_at.basis.orthonormalized()
	var head_end := _ground_at * Vector3(0, 0, 0.50) + b.z * 0.44
	var foot_end := _ground_at * Vector3(0, 0, -0.66) - b.z * 0.44
	# (Litmus out of your way, if he's still where he stopped)
	var l: VetFieldsMan = crew.litmus
	if l.at().distance_to(foot_end) < 1.3:
		_mine("litmus", true)
		_stand_at(l, (marks.litmus_near as Transform3D).origin, (marks.litmus_near as Transform3D).basis.get_euler().y)
		_mine("litmus", false)
	_stand_at(mate, head_end + b.z * 0.75 + b.x * 0.40, atan2(-b.z.x, -b.z.z))
	_stand_at(you, foot_end - b.z * 0.85 + b.x * 0.35, atan2(b.z.x, b.z.z))
	_shot(stage, "lift", true)
	mate.go([head_end], atan2(-b.z.x, -b.z.z))
	await _secs(0.25)
	you.go([foot_end], atan2(b.z.x, b.z.z))
	while mate.busy() or you.busy():
		await ticked
	await _down_to_him(mate, you)
	_from = lost.global_transform
	_lifted = 0.0
	_borne = "pair"
	mate.rig.play_part(PICKS, PICK_LOW, PICK_UP, 0.25, 0.62)
	_later(0.08, func() -> void: you.rig.play_part(PICKS, PICK_LOW, PICK_UP, 0.25, 0.62))
	mate.bow(13.0, 2.0)
	you.bow(11.0, 2.0)
	Sfx.play_at("armour_move_1", lost, -10.0)
	await _during(2.2, func(u: float) -> void:
		_lifted = TrooperRig.ease(u, 0.0, 0.88)
		_hangs(_lifted))
	mate.gait = "carry"
	you.gait = "carry"
	mate.pace = 0.95                       # (in step, or the one between them is pulled apart)
	you.pace = 0.95
	mate.back_first = true
	mate.go([mate.at() + b.z * 1.9])
	await _secs(0.12)                      # (he first: his head hangs clear of him then)
	you.go([you.at() + b.z * 1.9])
	await _secs(0.45)
	_shot(stage, "wide")
	await _secs(1.9)
	# Up her ramp, he first, with his back to it.
	var deck := func(x: float, z: float) -> Vector3:
		var p := ship.transform * Vector3(x, 1.0, z)
		return Vector3(p.x, floor_y(Vector2(p.x, p.z)), p.z)
	var in_ := deg_to_rad(SHIP_YAW)
	var long := mate.at().distance_to(you.at())
	_stand_at(mate, deck.call(0.40, -11.6), in_ + PI)
	_stand_at(you, deck.call(0.40, -11.6 - long), in_)
	_shot(stage, "hatch")
	mate.go([deck.call(0.40, -7.0)])
	you.go([deck.call(0.40, -7.0 - long)])
	await _secs(4.3)
	# And down, beside the pilot.
	var lie := Vector3(0.48, 0.985, -4.98)
	_stand_at(mate, deck.call(0.42, lie.z + 0.50 + 0.44 - 0.75), in_ + PI)
	_stand_at(you, deck.call(0.42, lie.z + 0.50 + 0.44 - 0.75 - long), in_)
	_shot(stage, "laid")
	mate.go([deck.call(0.42, lie.z + 0.50 + 0.44)])
	you.go([deck.call(0.42, lie.z + 0.50 + 0.44 - long)])
	while mate.busy() or you.busy():
		await ticked
	mate.back_first = false
	await _secs(0.3)
	_from = Transform3D(ship.basis.orthonormalized(), ship.transform * lie)
	_look_at("mate", _from * Vector3(0, 0.1, -0.35))
	_look_at("you", _from * Vector3(0, 0.1, 0.45))
	mate.rig.play_part(PICKS, PICK_LOW, PICK_UP, 0.45, -0.58)
	mate.bow(50.0, 2.5)
	_later(0.1, func() -> void:
		you.rig.play_part(PICKS, PICK_LOW, PICK_UP, 0.45, -0.58)
		you.bow(50.0, 2.5))
	await _during(2.6, func(u: float) -> void:
		_lifted = 1.0 - TrooperRig.ease(u, 0.0, 0.94)
		_hangs(_lifted))
	_borne = ""
	lost.global_transform = _from
	Sfx.play_at("armour_move_2", lost, -12.0)
	for m: VetFieldsMan in [mate, you]:
		m.let_go("l", 0.8)
		m.let_go("r", 0.9)
	await _secs(1.9)
	# Outside again: you on your own feet, him beside you.
	for m: VetFieldsMan in [mate, you]:
		m.bow(0.0, 0.01)
		m.play("gest/idle_neutral", 0.0)
	mate.gait = "plain"
	mate.pace = 1.0
	_stand_at(mate, (marks.back as Transform3D).origin + Vector3(1.0, 0, 0.15), deg_to_rad(188.0))
	_stand_at(you, (marks.back as Transform3D).origin, (marks.back as Transform3D).basis.get_euler().y)
	_mine("mate", false)
	_mine("you", false)
	if stage != null:
		stage.camera("")
		stage.set_view(was if was != "" else "free")
	else:
		you.rig.visible = false
	done.emit("bear")


## Both down on a knee, their hands under him.
func _down_to_him(mate: VetFieldsMan, you: VetFieldsMan) -> void:
	_look_at("mate", lost.global_transform * Vector3(0, 0.1, -0.35))
	_look_at("you", lost.global_transform * Vector3(0, 0.1, 0.45))
	mate.rig.play_part(PICKS, 0.0, PICK_LOW, 0.45, 0.72)
	mate.bow(50.0, 1.7)
	_later(0.15, func() -> void:
		you.rig.play_part(PICKS, 0.0, PICK_LOW, 0.45, 0.70)
		you.bow(50.0, 1.7))
	await _secs(0.55)
	for s in ["l", "r"]:
		mate.hand(s, _under_arms.bind(s), 1.1 if s == "l" else 1.2, Vector3(0, 0.05, 0))
		you.hand(s, _under_calves.bind(s), 1.2 if s == "l" else 1.05, Vector3(0, 0.05, 0))
	await _secs(1.5)


## How much of him hangs between the two of them.
func _hangs(k: float) -> void:
	_limp.legs = 0.14 * k
	_limp.back = -0.9 * k
	_limp.head = -2.4 * k                  # (forward, on his own chest: behind it stands who carries him)
	_limp.arm = k


var _from := Transform3D.IDENTITY          # how he lies, before and after

## He hangs from the hands of the one and lies over the hands of the other.
func _between(delta: float) -> void:
	var a := (crew.mate as VetFieldsMan).at()
	var b := (crew.you as VetFieldsMan).at()
	var way := (a - b) * Vector3(1, 0, 1)
	way = way.normalized()
	var pits := a - way * (float(APART.pits) + 0.07 * _lifted) + Vector3(0, 0.95, 0)
	var knees := b + way * float(APART.legs) + Vector3(0, 0.79, 0)
	var z := (pits - knees).normalized()
	var x := Vector3.UP.cross(z).normalized()
	var held := Transform3D(Basis(x, z.cross(x), z), pits)
	held.origin -= held.basis * Vector3(0, 0.09, 0.50)
	lost.global_transform = _from.interpolate_with(held, _lifted)
	_pose_lost(delta)


func _under_arms(s: String) -> Array:
	var t := lost.global_transform.orthonormalized()
	# (he's behind his head: his left hand is at the other one's right shoulder)
	var side := -1.0 if s == "l" else 1.0
	var up := lost.bone_pos("r_upper" if s == "l" else "l_upper")
	var m: TrooperRig = men.mate
	var f := m.global_basis.z.normalized()
	# (at his sides while he lies on the ground, under him once he's off it)
	var under := smoothstep(0.05, 0.5, _lifted)
	return [up - t.basis.z * lerpf(0.08, 0.02, under) - t.basis.y * lerpf(0.04, 0.145, under) - t.basis.x * side * lerpf(0.05, 0.015, under), (f + Vector3.UP * 0.12 - t.basis.x * side * 0.22).normalized(), (Vector3.UP * 0.9 - t.basis.x * side * 0.45).normalized(), Vector3(0.7 if s == "l" else -0.7, -0.6, -0.3), 0.45]


func _under_calves(s: String) -> Array:
	var side := 1.0 if s == "l" else -1.0
	var t := lost.global_transform.orthonormalized()
	var k := lost.bone_pos("l_calf" if s == "l" else "r_calf")
	var foot := lost.bone_pos("l_foot" if s == "l" else "r_foot")
	var y: TrooperRig = (crew.you as VetFieldsMan).rig
	var f := y.global_basis.z.normalized()
	return [k.lerp(foot, lerpf(0.84, 0.98, _lifted)) - t.basis.y * lerpf(0.01, 0.075, smoothstep(0.05, 0.5, _lifted)) + t.basis.x * side * 0.03, (f + Vector3.UP * 0.12 - t.basis.x * side * 0.25).normalized(), (Vector3.UP * 0.85 - t.basis.x * side * 0.5).normalized(), Vector3(0.7 if s == "l" else -0.7, -0.6, -0.3), 0.5]


## Stand somebody somewhere at once (the picture cuts in the same moment).
func _stand_at(m: VetFieldsMan, at: Vector3, yaw: float) -> void:
	var y := floor_y(Vector2(at.x, at.z))
	m.rig.position = Vector3(at.x, y, at.z)
	m.rig.rotation = Vector3(0, yaw, 0)
	m.yaw = yaw
	m.speed = 0.0
	m._low = 0.0
	m._low_v = 0.0
	m._knee = 0.0
	m._knee_v = 0.0
	m.doing = VetFieldsMan.STAY
	m._last = m.rig.transform
	m._spin = 0.0
	if m.body != null and is_instance_valid(m.body):
		m.body._fresh = true


func _shot(stage: LiveStage, called: String, first := false) -> void:
	_cut_to = called
	if stage == null:
		return
	if first:
		stage.set_view("room", true)
	stage.camera(called)


## You, as others see you: the scene player's own figure of you, or one for a test.
func _your_man() -> VetFieldsMan:
	var stage := _stage()
	var rig: TrooperRig = stage.me.rig as TrooperRig if stage != null and stage.me != null else null
	if rig == null:
		rig = men.get("you")
	if rig == null:
		rig = TrooperRig.create(VetMen.TALL, Color.WHITE, LiveLooks.you(), false)
		rig.anim_set = "hub"
		rig.anim = "gest/idle_neutral"
		add_child(rig)
		men["you"] = rig
	rig.visible = true
	if not crew.has("you") or (crew.you as VetFieldsMan).rig != rig:
		var m := VetFieldsMan.new(rig, floor_y)
		m.careful = true
		m.stand = "gest/idle_neutral"
		crew["you"] = m
		if stage != null:
			_share("you", stage.me)
	return crew.you
